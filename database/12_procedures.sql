-- EquipTrack | Member 4 (Alvar) | procedures.sql | PostgreSQL
-- Run after schema.sql and triggers.sql:
--   psql -v ON_ERROR_STOP=1 -d equiptrack_db -f procedures.sql
--
-- Required (Section 9):  sp_release_equipment, sp_return_equipment
-- Supporting (shared with Member 5):  sp_submit_request, sp_review_request
--
-- SECURITY: all four are SECURITY DEFINER with a fixed search_path. The acting person
-- comes from session_user (the real login), never from an argument. The caller needs
-- EXECUTE only, not table privileges. Run this file as the table owner. The owner
-- bypasses Row-Level Security unless FORCE ROW LEVEL SECURITY is set on the tables.
BEGIN;
SET LOCAL search_path TO equiptrack, pg_catalog, pg_temp;

-- ---------- internal helpers: identity from the login ----------
CREATE OR REPLACE FUNCTION fn_current_custodian_id() RETURNS bigint
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, equiptrack, pg_temp
AS $$ SELECT custodian_id FROM equiptrack.custodians
      WHERE db_username = session_user AND is_active
      AND NOT EXISTS (SELECT 1 FROM equiptrack.borrower_accounts WHERE db_username = session_user) $$;

CREATE OR REPLACE FUNCTION fn_current_borrower_id() RETURNS bigint
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, equiptrack, pg_temp
AS $$ SELECT b.borrower_id FROM equiptrack.borrower_accounts a
      JOIN equiptrack.borrowers b USING (borrower_id)
      WHERE a.db_username = session_user AND b.is_active
      AND NOT EXISTS (SELECT 1 FROM equiptrack.custodians WHERE db_username = session_user) $$;

-- =====================================================================
-- sp_submit_request(purpose, due, equipment ids)
-- Creates the request and all its items in one atomic step (BR-01, BR-02).
-- Availability is NOT reserved here; it is rechecked at release.
-- =====================================================================
CREATE OR REPLACE PROCEDURE sp_submit_request(
    p_purpose       text,
    p_due_at        timestamptz,
    p_equipment_ids bigint[]
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, equiptrack, pg_temp
AS $$
DECLARE
    v_borrower bigint := fn_current_borrower_id();
    v_request  bigint;
BEGIN
    IF v_borrower IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active borrower', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF p_purpose IS NULL OR p_purpose !~ '\S' THEN
        RAISE EXCEPTION 'A purpose is required' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF p_due_at IS NULL OR p_due_at <= now() THEN
        RAISE EXCEPTION 'The due date must be in the future' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF p_equipment_ids IS NULL OR cardinality(p_equipment_ids) = 0 THEN
        RAISE EXCEPTION 'A request needs at least one equipment item' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF array_position(p_equipment_ids, NULL) IS NOT NULL
       OR (SELECT count(DISTINCT x) FROM unnest(p_equipment_ids) x) <> cardinality(p_equipment_ids) THEN
        RAISE EXCEPTION 'The equipment list has empty or duplicate entries' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF EXISTS (SELECT 1 FROM unnest(p_equipment_ids) x
               WHERE NOT EXISTS (SELECT 1 FROM equipment e WHERE e.equipment_id = x)) THEN
        RAISE EXCEPTION 'The equipment list contains an unknown equipment id' USING ERRCODE = 'foreign_key_violation';
    END IF;

    INSERT INTO borrow_requests (borrower_id, purpose, due_at)
    VALUES (v_borrower, p_purpose, p_due_at)
    RETURNING request_id INTO v_request;

    INSERT INTO borrow_items (request_id, equipment_id)
    SELECT v_request, x FROM unnest(p_equipment_ids) x;

    RAISE NOTICE 'Request % submitted with % item(s)', v_request, cardinality(p_equipment_ids);
END
$$;

-- =====================================================================
-- sp_review_request(request id, decision, rejection reason)
-- decision = 'approve' or 'reject'. Reviewer is the logged-in custodian (BR-04).
-- Approval does not reserve equipment.
-- =====================================================================
CREATE OR REPLACE PROCEDURE sp_review_request(
    p_request_id       bigint,
    p_decision         text,
    p_rejection_reason text DEFAULT NULL
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, equiptrack, pg_temp
AS $$
DECLARE
    v_custodian bigint := fn_current_custodian_id();
    v_req       borrow_requests%ROWTYPE;
BEGIN
    IF v_custodian IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active custodian', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF p_decision IS NULL OR lower(p_decision) NOT IN ('approve', 'reject') THEN
        RAISE EXCEPTION 'Decision must be ''approve'' or ''reject''' USING ERRCODE = 'invalid_parameter_value';
    END IF;

    SELECT * INTO v_req FROM borrow_requests WHERE request_id = p_request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id USING ERRCODE = 'no_data_found';
    END IF;
    IF v_req.status <> 'pending' THEN
        RAISE EXCEPTION 'Request % is "%", only pending requests can be reviewed', p_request_id, v_req.status
            USING ERRCODE = 'check_violation';
    END IF;

    IF lower(p_decision) = 'approve' THEN
        IF v_req.due_at <= now() THEN
            RAISE EXCEPTION 'Request % cannot be approved: its due date has passed', p_request_id
                USING ERRCODE = 'check_violation';
        END IF;
        UPDATE borrow_requests
           SET status = 'approved', reviewed_by = v_custodian, reviewed_at = now()
         WHERE request_id = p_request_id;
    ELSE
        IF p_rejection_reason IS NULL OR p_rejection_reason !~ '\S' THEN
            RAISE EXCEPTION 'A rejection reason is required' USING ERRCODE = 'invalid_parameter_value';
        END IF;
        UPDATE borrow_requests
           SET status = 'rejected', reviewed_by = v_custodian, reviewed_at = now(),
               rejection_reason = p_rejection_reason
         WHERE request_id = p_request_id;
    END IF;
END
$$;

-- =====================================================================
-- sp_release_equipment(request id)            BR-05, BR-06, BR-07, BR-10
-- Validates approval, LOCKS the equipment rows, rechecks availability, records the
-- condition of each item and releases the whole request. Rows are locked in
-- equipment_id order so two releases cannot deadlock. A second custodian releasing
-- the same unit waits for the first transaction, then sees the unit is taken.
-- =====================================================================
CREATE OR REPLACE PROCEDURE sp_release_equipment(p_request_id bigint)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, equiptrack, pg_temp
AS $$
DECLARE
    v_custodian bigint := fn_current_custodian_id();
    v_req       borrow_requests%ROWTYPE;
    v_bad       text;
    v_count     integer;
BEGIN
    IF v_custodian IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active custodian', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    SELECT * INTO v_req FROM borrow_requests WHERE request_id = p_request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id USING ERRCODE = 'no_data_found';
    END IF;
    IF v_req.status <> 'approved' THEN
        RAISE EXCEPTION 'Request % is "%", only approved requests can be released', p_request_id, v_req.status
            USING ERRCODE = 'check_violation';
    END IF;
    IF v_req.due_at <= now() THEN
        RAISE EXCEPTION 'Request % cannot be released: its due date has already passed', p_request_id
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM borrow_items WHERE request_id = p_request_id) THEN
        RAISE EXCEPTION 'Request has no items' USING ERRCODE = 'check_violation';
    END IF;
    -- Lock every equipment unit of the request, in a fixed order.
    PERFORM 1
    FROM equipment e
    WHERE e.equipment_id IN (SELECT equipment_id FROM borrow_items WHERE request_id = p_request_id)
    ORDER BY e.equipment_id
    FOR UPDATE;

    -- Recheck availability after the locks are held.
    SELECT string_agg(e.asset_code || ' (' ||
             CASE WHEN e.service_status <> 'active' THEN 'service status ' || e.service_status
                  WHEN e.condition_status = 'damaged' THEN 'damaged'
                  ELSE 'already on loan' END || ')', ', ' ORDER BY e.asset_code)
      INTO v_bad
    FROM borrow_items bi
    JOIN equipment e ON e.equipment_id = bi.equipment_id
    WHERE bi.request_id = p_request_id
      AND (e.service_status <> 'active'
           OR e.condition_status = 'damaged'
           OR EXISTS (SELECT 1
                      FROM borrow_items o
                      JOIN borrow_requests orq ON orq.request_id = o.request_id
                      WHERE o.equipment_id = e.equipment_id
                        AND o.request_id <> p_request_id
                        AND orq.status = 'released'));
    IF v_bad IS NOT NULL THEN
        RAISE EXCEPTION 'Request % cannot be released. Unavailable: %', p_request_id, v_bad
            USING ERRCODE = 'check_violation';
    END IF;

    -- Snapshot the condition of each unit at release time.
    UPDATE borrow_items bi
       SET condition_at_release = e.condition_status
      FROM equipment e
     WHERE bi.request_id = p_request_id AND e.equipment_id = bi.equipment_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;

    UPDATE borrow_requests
       SET status = 'released', released_by = v_custodian, released_at = now()
     WHERE request_id = p_request_id;

    RAISE NOTICE 'Request % released: % item(s)', p_request_id, v_count;
END
$$;

-- =====================================================================
-- sp_return_equipment(request id, inspections jsonb)          BR-08, BR-09
-- p_inspections = [{"borrow_item_id": 1, "condition_at_return": "good", "remarks": "..."}, ...]
-- Every item of the request must appear exactly once. Inserts all return records,
-- updates each unit's CURRENT condition and completes the request, all in one step.
-- =====================================================================
CREATE OR REPLACE PROCEDURE sp_return_equipment(p_request_id bigint, p_inspections jsonb)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, equiptrack, pg_temp
AS $$
DECLARE
    v_custodian bigint := fn_current_custodian_id();
    v_req       borrow_requests%ROWTYPE;
    v_expected  bigint[];
    v_given     bigint[];
    v_count     integer;
BEGIN
    IF v_custodian IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active custodian', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    SELECT * INTO v_req FROM borrow_requests WHERE request_id = p_request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id USING ERRCODE = 'no_data_found';
    END IF;
    IF v_req.status <> 'released' THEN
        RAISE EXCEPTION 'Request % is "%", only released requests can be returned', p_request_id, v_req.status
            USING ERRCODE = 'check_violation';
    END IF;

    IF p_inspections IS NULL OR jsonb_typeof(p_inspections) <> 'array' OR jsonb_array_length(p_inspections) = 0 THEN
        RAISE EXCEPTION 'Inspections must be a non-empty JSON array' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_array_elements(p_inspections) j
               WHERE jsonb_typeof(j) <> 'object'
                  OR NOT (j ? 'borrow_item_id') OR NOT (j ? 'condition_at_return')
                  OR jsonb_typeof(j -> 'borrow_item_id') <> 'number'
                  OR jsonb_typeof(j -> 'condition_at_return') <> 'string') THEN
        RAISE EXCEPTION 'Each inspection needs a numeric borrow_item_id and a text condition_at_return'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_array_elements(p_inspections) j
               WHERE j ->> 'condition_at_return' NOT IN ('good', 'fair', 'damaged')) THEN
        RAISE EXCEPTION 'condition_at_return must be good, fair or damaged' USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Every item must be inspected exactly once: compare sorted id lists.
    SELECT array_agg(borrow_item_id ORDER BY borrow_item_id) INTO v_expected
    FROM borrow_items WHERE request_id = p_request_id;
    SELECT array_agg((j ->> 'borrow_item_id')::bigint ORDER BY (j ->> 'borrow_item_id')::bigint) INTO v_given
    FROM jsonb_array_elements(p_inspections) j;
    IF v_given IS DISTINCT FROM v_expected THEN
        RAISE EXCEPTION 'Inspections must list each item of request % exactly once. Expected item ids: %',
            p_request_id, v_expected USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Lock the units, then write everything.
    PERFORM 1 FROM equipment
    WHERE equipment_id IN (SELECT equipment_id FROM borrow_items WHERE request_id = p_request_id)
    ORDER BY equipment_id FOR UPDATE;

    INSERT INTO return_records (borrow_item_id, received_by, returned_at, condition_at_return, remarks)
    SELECT (j ->> 'borrow_item_id')::bigint, v_custodian, now(),
           j ->> 'condition_at_return', NULLIF(btrim(j ->> 'remarks'), '')
    FROM jsonb_array_elements(p_inspections) j;
    GET DIAGNOSTICS v_count = ROW_COUNT;

    UPDATE equipment e
       SET condition_status = (j ->> 'condition_at_return')
      FROM jsonb_array_elements(p_inspections) j
      JOIN borrow_items bi ON bi.borrow_item_id = (j ->> 'borrow_item_id')::bigint
     WHERE e.equipment_id = bi.equipment_id;

    UPDATE borrow_requests SET status = 'returned', completed_at = now()
     WHERE request_id = p_request_id;

    RAISE NOTICE 'Request % returned: % item(s) inspected', p_request_id, v_count;
END
$$;

-- ---------- permissions: nothing is executable by PUBLIC ----------
REVOKE ALL ON FUNCTION fn_current_custodian_id(), fn_current_borrower_id() FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_submit_request(text, timestamptz, bigint[]),
                        sp_review_request(bigint, text, text),
                        sp_release_equipment(bigint),
                        sp_return_equipment(bigint, jsonb) FROM PUBLIC;

-- Application EXECUTE grants are deferred to Member 5.

COMMIT;
