-- EquipTrack | Member 2 (Cabriana) | schema.sql | tested on PostgreSQL 16
-- Run on a FRESH database:  createdb equiptrack_db
--                           psql -v ON_ERROR_STOP=1 -d equiptrack_db -f schema.sql
BEGIN;

CREATE SCHEMA equiptrack;
SET LOCAL search_path TO equiptrack;

CREATE TABLE departments (
    department_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_code VARCHAR(20)  NOT NULL UNIQUE CHECK (department_code ~ '\S'),
    department_name VARCHAR(150) NOT NULL UNIQUE CHECK (department_name ~ '\S')
);

CREATE TABLE borrowers (
    borrower_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_id   BIGINT       NOT NULL REFERENCES departments ON DELETE RESTRICT,
    borrower_number VARCHAR(30)  NOT NULL UNIQUE CHECK (borrower_number ~ '\S'),
    first_name      VARCHAR(80)  NOT NULL CHECK (first_name ~ '\S'),
    last_name       VARCHAR(80)  NOT NULL CHECK (last_name ~ '\S'),
    email           VARCHAR(254) NOT NULL UNIQUE CHECK (email ~ '\S'),
    borrower_type   VARCHAR(10)  NOT NULL CHECK (borrower_type IN ('student', 'faculty')),
    is_active       BOOLEAN      NOT NULL DEFAULT true
);

CREATE TABLE custodians (
    custodian_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_number VARCHAR(30)  NOT NULL UNIQUE CHECK (employee_number ~ '\S'),
    full_name       VARCHAR(160) NOT NULL CHECK (full_name ~ '\S'),
    email           VARCHAR(254) NOT NULL UNIQUE CHECK (email ~ '\S'),
    db_username     NAME         NOT NULL UNIQUE CHECK (db_username::text ~ '\S'),
    is_active       BOOLEAN      NOT NULL DEFAULT true
);

CREATE TABLE categories (
    category_id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE CHECK (category_name ~ '\S'),
    description   TEXT
);

CREATE TABLE equipment (
    equipment_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id      BIGINT       NOT NULL REFERENCES categories ON DELETE RESTRICT,
    asset_code       VARCHAR(30)  NOT NULL UNIQUE CHECK (asset_code ~ '\S'),
    equipment_name   VARCHAR(150) NOT NULL CHECK (equipment_name ~ '\S'),
    condition_status VARCHAR(15)  NOT NULL DEFAULT 'good'
                     CHECK (condition_status IN ('good', 'fair', 'damaged')),
    service_status   VARCHAR(20)  NOT NULL DEFAULT 'active'
                     CHECK (service_status IN ('active', 'maintenance', 'retired')),
    description      TEXT
);

CREATE TABLE borrow_requests (
    request_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    borrower_id      BIGINT      NOT NULL REFERENCES borrowers ON DELETE RESTRICT,
    reviewed_by      BIGINT      REFERENCES custodians ON DELETE RESTRICT,
    released_by      BIGINT      REFERENCES custodians ON DELETE RESTRICT,
    requested_at     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    purpose          TEXT        NOT NULL CHECK (purpose ~ '\S'),
    status           VARCHAR(15) NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending', 'approved', 'rejected', 'released', 'returned')),
    reviewed_at      TIMESTAMPTZ,
    rejection_reason TEXT,
    released_at      TIMESTAMPTZ,
    due_at           TIMESTAMPTZ NOT NULL,
    completed_at     TIMESTAMPTZ,

    CONSTRAINT ck_request_due CHECK (due_at > requested_at),
    -- Which lifecycle columns must be filled or empty for each status
    CONSTRAINT ck_request_review CHECK (
        (status = 'pending'  AND reviewed_by IS NULL     AND reviewed_at IS NULL) OR
        (status <> 'pending' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)),
    CONSTRAINT ck_request_rejection CHECK (
        (status = 'rejected'  AND rejection_reason IS NOT NULL AND rejection_reason ~ '\S') OR
        (status <> 'rejected' AND rejection_reason IS NULL)),
    CONSTRAINT ck_request_release CHECK (
        (status IN ('released', 'returned')
            AND released_by IS NOT NULL AND released_at IS NOT NULL) OR
        (status NOT IN ('released', 'returned')
            AND released_by IS NULL AND released_at IS NULL)),
    CONSTRAINT ck_request_completion CHECK ((status = 'returned') = (completed_at IS NOT NULL)),
    -- Time order (a comparison with NULL passes a CHECK)
    CONSTRAINT ck_request_time_order CHECK (
        reviewed_at >= requested_at AND released_at >= reviewed_at
        AND released_at < due_at AND completed_at >= released_at)
);

CREATE TABLE borrow_items (
    borrow_item_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id           BIGINT NOT NULL REFERENCES borrow_requests ON DELETE RESTRICT,
    equipment_id         BIGINT NOT NULL REFERENCES equipment ON DELETE RESTRICT,
    condition_at_release VARCHAR(15)
                         CHECK (condition_at_release IN ('good', 'fair', 'damaged')),
    CONSTRAINT uq_borrow_items_request_equipment UNIQUE (request_id, equipment_id)
);

CREATE TABLE return_records (
    return_id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    borrow_item_id      BIGINT      NOT NULL UNIQUE REFERENCES borrow_items ON DELETE RESTRICT,
    received_by         BIGINT      NOT NULL REFERENCES custodians ON DELETE RESTRICT,
    returned_at         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    condition_at_return VARCHAR(15) NOT NULL
                        CHECK (condition_at_return IN ('good', 'fair', 'damaged')),
    remarks             TEXT
);

CREATE TABLE borrower_accounts (
    db_username NAME   PRIMARY KEY CHECK (db_username::text ~ '\S'),
    borrower_id BIGINT NOT NULL UNIQUE REFERENCES borrowers ON DELETE RESTRICT
);

COMMIT;
