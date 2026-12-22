-- EquipTrack | Member 4 (Alvar) | triggers.sql | PostgreSQL
-- Run after schema.sql (and sample_data.sql); order relative to procedures.sql does not matter.
--   psql -v ON_ERROR_STOP=1 -d equiptrack_db -f triggers.sql
BEGIN;
SET LOCAL search_path TO equiptrack, pg_catalog, pg_temp;

-- =====================================================================
-- TRIGGER 1: trg_validate_request_transition  (BEFORE UPDATE on borrow_requests)
-- Allowed: pending->approved, pending->rejected, approved->released, released->returned.
-- The CHECK constraints already say which columns are filled for each status; this
-- trigger covers what a CHECK cannot see: the previous row, and other tables.
-- It is BEFORE UPDATE only, so sample_data.sql can still load requests directly.
-- =====================================================================
CREATE OR REPLACE FUNCTION tf_validate_request_transition() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, equiptrack, pg_temp AS $$
DECLARE
    v_items integer;
    v_missing integer;
BEGIN
    IF OLD.status IN ('rejected', 'returned') THEN
        RAISE EXCEPTION 'Request % is % (a final state) and cannot be changed', OLD.request_id, OLD.status
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.borrower_id <> OLD.borrower_id OR NEW.requested_at <> OLD.requested_at THEN
        RAISE EXCEPTION 'The borrower and request time of request % cannot be changed', OLD.request_id
            USING ERRCODE = 'check_violation';
    END IF;
    IF OLD.status <> 'pending' AND NEW.due_at <> OLD.due_at THEN
        RAISE EXCEPTION 'The due date of request % cannot be changed after review', OLD.request_id
            USING ERRCODE = 'check_violation';
    END IF;

    -- Without a status change, no lifecycle column may move.
    IF NEW.status = OLD.status THEN
        IF (OLD.reviewed_by, OLD.reviewed_at, OLD.released_by, OLD.released_at, OLD.completed_at)
           IS DISTINCT FROM
           (NEW.reviewed_by, NEW.reviewed_at, NEW.released_by, NEW.released_at, NEW.completed_at) THEN
            RAISE EXCEPTION 'Lifecycle fields of request % can change only together with its status', OLD.request_id
                USING ERRCODE = 'check_violation';
        END IF;
        RETURN NEW;
    END IF;

    IF (OLD.status, NEW.status) NOT IN
       (('pending','approved'), ('pending','rejected'), ('approved','released'), ('released','returned')) THEN
        RAISE EXCEPTION 'Invalid status change for request %: % -> %', OLD.request_id, OLD.status, NEW.status
            USING ERRCODE = 'check_violation';
    END IF;

    -- Earlier lifecycle facts must be kept when later ones are added.
    IF OLD.status <> 'pending'
       AND (OLD.reviewed_by, OLD.reviewed_at) IS DISTINCT FROM (NEW.reviewed_by, NEW.reviewed_at) THEN
        RAISE EXCEPTION 'The review details of request % cannot be changed', OLD.request_id
            USING ERRCODE = 'check_violation';
    END IF;
    IF OLD.status = 'released'
       AND (OLD.released_by, OLD.released_at) IS DISTINCT FROM (NEW.released_by, NEW.released_at) THEN
        RAISE EXCEPTION 'The release details of request % cannot be changed', OLD.request_id
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT count(*) INTO v_items FROM borrow_items WHERE request_id = NEW.request_id;

    -- BR-02: at least one item before the request can move forward.
    IF NEW.status IN ('approved', 'released') AND v_items = 0 THEN
        RAISE EXCEPTION 'Request % has no items and cannot become %', NEW.request_id, NEW.status
            USING ERRCODE = 'check_violation';
    END IF;

    -- Release must have captured the condition of every item.
    IF NEW.status = 'released' THEN
        PERFORM 1 FROM equipment e JOIN borrow_items bi USING (equipment_id)
        WHERE bi.request_id = NEW.request_id ORDER BY e.equipment_id FOR UPDATE OF e;
        IF EXISTS (SELECT 1 FROM borrow_items bi JOIN equipment e USING (equipment_id)
          WHERE bi.request_id = NEW.request_id AND (e.service_status <> 'active'
          OR e.condition_status = 'damaged' OR bi.condition_at_release IS DISTINCT FROM e.condition_status
          OR EXISTS (SELECT 1 FROM borrow_items other JOIN borrow_requests r USING (request_id)
          WHERE other.equipment_id = e.equipment_id AND r.request_id <> NEW.request_id AND r.status = 'released'))) THEN
          RAISE EXCEPTION 'Unavailable equipment or invalid release condition' USING ERRCODE = 'check_violation';
        END IF;
        SELECT count(*) INTO v_missing FROM borrow_items
        WHERE request_id = NEW.request_id AND condition_at_release IS NULL;
        IF v_missing > 0 THEN
            RAISE EXCEPTION 'Request % cannot be released: % item(s) have no condition_at_release',
                NEW.request_id, v_missing USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    -- BR-09: every item needs its return inspection before the request is completed.
    IF NEW.status = 'returned' THEN
        SELECT count(*) INTO v_missing
        FROM borrow_items bi
        WHERE bi.request_id = NEW.request_id
          AND NOT EXISTS (SELECT 1 FROM return_records rr WHERE rr.borrow_item_id = bi.borrow_item_id);
        IF v_missing > 0 THEN
            RAISE EXCEPTION 'Request % cannot be completed: % item(s) have no return record',
                NEW.request_id, v_missing USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    RETURN NEW;
END
$$;

DROP TRIGGER IF EXISTS trg_validate_request_transition ON borrow_requests;
CREATE TRIGGER trg_validate_request_transition
    BEFORE UPDATE ON borrow_requests
    FOR EACH ROW EXECUTE FUNCTION tf_validate_request_transition();

-- =====================================================================
-- TRIGGER 2: trg_validate_return_record  (BEFORE INSERT OR UPDATE on return_records)
-- BR-08: only released equipment can be returned. A return cannot happen before the
-- release or in the future, and must be received by an active custodian.
-- The request may be 'released' (normal case) or 'returned' (history/sample data).
-- =====================================================================
CREATE OR REPLACE FUNCTION tf_validate_return_record() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, equiptrack, pg_temp AS $$
DECLARE
    v_status       varchar(15);
    v_released_at  timestamptz;
    v_request_id   bigint;
    v_active       boolean;
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.borrow_item_id <> OLD.borrow_item_id THEN
        RAISE EXCEPTION 'A return record cannot be moved to another borrowed item'
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT r.request_id, r.status, r.released_at
      INTO v_request_id, v_status, v_released_at
    FROM borrow_items bi
    JOIN borrow_requests r ON r.request_id = bi.request_id
    WHERE bi.borrow_item_id = NEW.borrow_item_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Borrowed item % does not exist', NEW.borrow_item_id
            USING ERRCODE = 'foreign_key_violation';
    END IF;
    IF v_status NOT IN ('released', 'returned') OR v_released_at IS NULL THEN
        RAISE EXCEPTION 'Item % cannot be returned: request % is "%" and has not been released',
            NEW.borrow_item_id, v_request_id, v_status USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.returned_at < v_released_at THEN
        RAISE EXCEPTION 'Return time % is earlier than the release time %', NEW.returned_at, v_released_at
            USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.returned_at > now() THEN
        RAISE EXCEPTION 'Return time cannot be in the future' USING ERRCODE = 'check_violation';
    END IF;

    SELECT is_active INTO v_active FROM custodians WHERE custodian_id = NEW.received_by;
    IF v_active IS DISTINCT FROM true THEN
        RAISE EXCEPTION 'Custodian % is not an active custodian', NEW.received_by
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END
$$;

DROP TRIGGER IF EXISTS trg_validate_return_record ON return_records;
CREATE TRIGGER trg_validate_return_record
    BEFORE INSERT OR UPDATE ON return_records
    FOR EACH ROW EXECUTE FUNCTION tf_validate_return_record();

-- Prevent overlapping identity mappings (administrative writes must be serialized).
CREATE OR REPLACE FUNCTION tf_distinct_login() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, equiptrack, pg_temp AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(hashtextextended(NEW.db_username::text, 0));
    IF (TG_TABLE_NAME = 'custodians' AND EXISTS (SELECT 1 FROM borrower_accounts WHERE db_username = NEW.db_username))
       OR (TG_TABLE_NAME = 'borrower_accounts' AND EXISTS (SELECT 1 FROM custodians WHERE db_username = NEW.db_username)) THEN
        RAISE EXCEPTION 'Login already mapped to another actor type' USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS trg_distinct_custodian_login ON custodians;
CREATE TRIGGER trg_distinct_custodian_login BEFORE INSERT OR UPDATE OF db_username ON custodians
FOR EACH ROW EXECUTE FUNCTION tf_distinct_login();
DROP TRIGGER IF EXISTS trg_distinct_borrower_login ON borrower_accounts;
CREATE TRIGGER trg_distinct_borrower_login BEFORE INSERT OR UPDATE OF db_username ON borrower_accounts
FOR EACH ROW EXECUTE FUNCTION tf_distinct_login();
COMMIT;
