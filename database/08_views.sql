-- ============================================================
-- EquipTrack | Member 3: Database Views
-- File: 08_views.sql
-- Database: PostgreSQL | Schema: equiptrack
-- Run after 01_schema.sql and 02_sample_data.sql.
-- ============================================================

SET search_path TO equiptrack, public;

-- ------------------------------------------------------------
-- VIEW 1: v_available_equipment
-- Lists equipment that is active, not damaged, and has no
-- outstanding released loan. Availability is calculated rather
-- than stored as a separate column.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_available_equipment AS
SELECT
    e.equipment_id,
    e.asset_code,
    e.equipment_name,
    e.category_id,
    c.category_name,
    e.condition_status,
    e.service_status,
    e.description
FROM equipment AS e
INNER JOIN categories AS c
    ON c.category_id = e.category_id
WHERE e.service_status = 'active'
  AND e.condition_status <> 'damaged'
  AND NOT EXISTS (
      SELECT 1
      FROM borrow_items AS bi
      INNER JOIN borrow_requests AS br
          ON br.request_id = bi.request_id
      LEFT JOIN return_records AS rr
          ON rr.borrow_item_id = bi.borrow_item_id
      WHERE bi.equipment_id = e.equipment_id
        AND br.status = 'released'
        AND rr.return_id IS NULL
  );

COMMENT ON VIEW v_available_equipment IS
'Equipment eligible for borrowing: active, not damaged, and without an outstanding released loan.';

-- ------------------------------------------------------------
-- VIEW 2: v_active_borrowings
-- Shows released requests, borrower and department information,
-- equipment details, due date, and Philippine-calendar overdue
-- information. Intended for custodian/administrator access.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_active_borrowings AS
SELECT
    br.request_id,
    br.borrower_id,
    b.borrower_number,
    CONCAT(b.first_name, ' ', b.last_name) AS borrower_name,
    d.department_name,
    bi.borrow_item_id,
    e.equipment_id,
    e.asset_code,
    e.equipment_name,
    br.released_at,
    br.due_at,
    CASE
        WHEN (br.due_at AT TIME ZONE 'Asia/Manila')::date
             < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
        THEN (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
             - (br.due_at AT TIME ZONE 'Asia/Manila')::date
        ELSE 0
    END AS overdue_days,
    CASE
        WHEN (br.due_at AT TIME ZONE 'Asia/Manila')::date
             < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
        THEN 'overdue'
        ELSE 'not overdue'
    END AS overdue_status
FROM borrow_requests AS br
INNER JOIN borrowers AS b
    ON b.borrower_id = br.borrower_id
INNER JOIN departments AS d
    ON d.department_id = b.department_id
INNER JOIN borrow_items AS bi
    ON bi.request_id = br.request_id
INNER JOIN equipment AS e
    ON e.equipment_id = bi.equipment_id
LEFT JOIN return_records AS rr
    ON rr.borrow_item_id = bi.borrow_item_id
WHERE br.status = 'released'
  AND rr.return_id IS NULL;

COMMENT ON VIEW v_active_borrowings IS
'Outstanding released equipment items with borrower details and calculated overdue status. Restrict access to authorized custodians and administrators.';

-- Optional verification:
SELECT * FROM v_available_equipment ORDER BY category_name, equipment_name;
SELECT * FROM v_active_borrowings ORDER BY due_at;
SELECT * FROM equiptrack.v_available_equipment ORDER BY asset_code;
SELECT * FROM equiptrack.v_active_borrowings ORDER BY due_at;
