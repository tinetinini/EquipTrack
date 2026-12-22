-- ============================================================
-- EquipTrack | Member 3: SQL Queries and Optimization
-- File: 07_queries.sql
-- Database: PostgreSQL
-- Schema: equiptrack
--
-- Run after 01_schema.sql and 02_sample_data.sql.
-- These are read-only SELECT statements. EXPLAIN ANALYZE executes
-- each SELECT to measure its actual execution plan.
-- ============================================================

SET search_path TO equiptrack, public;

-- ------------------------------------------------------------
-- QUERY 1: Active overdue equipment and borrower information
-- Requirement: Show released requests whose due date has passed,
-- together with borrower, department, and equipment details.
-- ------------------------------------------------------------
SELECT
    br.request_id,
    b.borrower_number,
    CONCAT(b.first_name, ' ', b.last_name) AS borrower_name,
    b.email AS borrower_email,
    d.department_name,
    e.asset_code,
    e.equipment_name,
    br.due_at,
    (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
      - (br.due_at AT TIME ZONE 'Asia/Manila')::date AS overdue_days
FROM borrow_requests AS br
INNER JOIN borrowers AS b
    ON b.borrower_id = br.borrower_id
INNER JOIN departments AS d
    ON d.department_id = b.department_id
INNER JOIN borrow_items AS bi
    ON bi.request_id = br.request_id
INNER JOIN equipment AS e
    ON e.equipment_id = bi.equipment_id
WHERE br.status = 'released'
  AND (br.due_at AT TIME ZONE 'Asia/Manila')::date
      < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
  AND NOT EXISTS (
      SELECT 1
      FROM return_records AS rr
      WHERE rr.borrow_item_id = bi.borrow_item_id
  )
ORDER BY br.due_at ASC, br.request_id, e.equipment_name;

-- Execution plan for Query 1
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    br.request_id,
    b.borrower_number,
    CONCAT(b.first_name, ' ', b.last_name) AS borrower_name,
    b.email AS borrower_email,
    d.department_name,
    e.asset_code,
    e.equipment_name,
    br.due_at,
    (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
      - (br.due_at AT TIME ZONE 'Asia/Manila')::date AS overdue_days
FROM borrow_requests AS br
INNER JOIN borrowers AS b ON b.borrower_id = br.borrower_id
INNER JOIN departments AS d ON d.department_id = b.department_id
INNER JOIN borrow_items AS bi ON bi.request_id = br.request_id
INNER JOIN equipment AS e ON e.equipment_id = bi.equipment_id
WHERE br.status = 'released'
  AND (br.due_at AT TIME ZONE 'Asia/Manila')::date
      < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
  AND NOT EXISTS (
      SELECT 1
      FROM return_records AS rr
      WHERE rr.borrow_item_id = bi.borrow_item_id
  )
ORDER BY br.due_at ASC, br.request_id, e.equipment_name;


-- ------------------------------------------------------------
-- QUERY 2: Equipment borrowing frequency and popularity
-- Requirement: Count actual released/returned borrowing records
-- per equipment unit, including equipment with zero borrowings.
-- ------------------------------------------------------------
SELECT
    e.equipment_id,
    e.asset_code,
    e.equipment_name,
    c.category_name,
    COUNT(br.request_id) AS total_borrowings,
    COUNT(DISTINCT br.borrower_id) AS unique_borrowers,
    MAX(br.requested_at) AS most_recent_request
FROM equipment AS e
INNER JOIN categories AS c
    ON c.category_id = e.category_id
LEFT JOIN borrow_items AS bi
    ON bi.equipment_id = e.equipment_id
LEFT JOIN borrow_requests AS br
    ON br.request_id = bi.request_id
   AND br.status IN ('released', 'returned')
GROUP BY
    e.equipment_id,
    e.asset_code,
    e.equipment_name,
    c.category_name
ORDER BY total_borrowings DESC, e.equipment_name ASC;

-- Execution plan for Query 2
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    e.equipment_id,
    e.asset_code,
    e.equipment_name,
    c.category_name,
    COUNT(br.request_id) AS total_borrowings,
    COUNT(DISTINCT br.borrower_id) AS unique_borrowers,
    MAX(br.requested_at) AS most_recent_request
FROM equipment AS e
INNER JOIN categories AS c ON c.category_id = e.category_id
LEFT JOIN borrow_items AS bi ON bi.equipment_id = e.equipment_id
LEFT JOIN borrow_requests AS br
    ON br.request_id = bi.request_id
   AND br.status IN ('released', 'returned')
GROUP BY e.equipment_id, e.asset_code, e.equipment_name, c.category_name
ORDER BY total_borrowings DESC, e.equipment_name ASC;


-- ------------------------------------------------------------
-- QUERY 3: Borrowers with outstanding equipment
-- Requirement: List borrowers who currently have at least one
-- released item without a matching return record.
-- ------------------------------------------------------------
SELECT
    b.borrower_id,
    b.borrower_number,
    CONCAT(b.first_name, ' ', b.last_name) AS borrower_name,
    d.department_name,
    COUNT(bi.borrow_item_id) AS outstanding_item_count,
    MIN(br.due_at) AS earliest_due_at,
    COUNT(*) FILTER (
        WHERE (br.due_at AT TIME ZONE 'Asia/Manila')::date
            < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
    ) AS overdue_item_count
FROM borrowers AS b
INNER JOIN departments AS d
    ON d.department_id = b.department_id
INNER JOIN borrow_requests AS br
    ON br.borrower_id = b.borrower_id
INNER JOIN borrow_items AS bi
    ON bi.request_id = br.request_id
LEFT JOIN return_records AS rr
    ON rr.borrow_item_id = bi.borrow_item_id
WHERE br.status = 'released'
  AND rr.return_id IS NULL
GROUP BY
    b.borrower_id,
    b.borrower_number,
    b.first_name,
    b.last_name,
    d.department_name
HAVING COUNT(bi.borrow_item_id) > 0
ORDER BY outstanding_item_count DESC, borrower_name ASC;

-- Execution plan for Query 3
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    b.borrower_id,
    b.borrower_number,
    CONCAT(b.first_name, ' ', b.last_name) AS borrower_name,
    d.department_name,
    COUNT(bi.borrow_item_id) AS outstanding_item_count,
    MIN(br.due_at) AS earliest_due_at,
    COUNT(*) FILTER (
        WHERE (br.due_at AT TIME ZONE 'Asia/Manila')::date
            < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila')::date
    ) AS overdue_item_count
FROM borrowers AS b
INNER JOIN departments AS d ON d.department_id = b.department_id
INNER JOIN borrow_requests AS br ON br.borrower_id = b.borrower_id
INNER JOIN borrow_items AS bi ON bi.request_id = br.request_id
LEFT JOIN return_records AS rr ON rr.borrow_item_id = bi.borrow_item_id
WHERE br.status = 'released'
  AND rr.return_id IS NULL
GROUP BY b.borrower_id, b.borrower_number, b.first_name, b.last_name,
         d.department_name
HAVING COUNT(bi.borrow_item_id) > 0
ORDER BY outstanding_item_count DESC, borrower_name ASC;


-- ------------------------------------------------------------
-- QUERY 4: Borrowing statistics grouped by department
-- Requirement: Summarize registered borrowers and request activity
-- per department. LEFT JOIN keeps departments with no requests.
-- ------------------------------------------------------------
SELECT
    d.department_id,
    d.department_code,
    d.department_name,
    COUNT(DISTINCT b.borrower_id) AS total_borrowers,
    COUNT(DISTINCT br.request_id) AS total_requests,
    COUNT(DISTINCT br.request_id) FILTER (
        WHERE br.status = 'returned'
    ) AS returned_requests,
    COUNT(DISTINCT br.request_id) FILTER (
        WHERE br.status = 'released'
    ) AS active_released_requests,
    COUNT(DISTINCT br.request_id) FILTER (
        WHERE br.status = 'rejected'
    ) AS rejected_requests
FROM departments AS d
LEFT JOIN borrowers AS b
    ON b.department_id = d.department_id
LEFT JOIN borrow_requests AS br
    ON br.borrower_id = b.borrower_id
GROUP BY d.department_id, d.department_code, d.department_name
ORDER BY total_requests DESC, d.department_name ASC;

-- Execution plan for Query 4
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.department_id,
    d.department_code,
    d.department_name,
    COUNT(DISTINCT b.borrower_id) AS total_borrowers,
    COUNT(DISTINCT br.request_id) AS total_requests,
    COUNT(DISTINCT br.request_id) FILTER (WHERE br.status = 'returned')
        AS returned_requests,
    COUNT(DISTINCT br.request_id) FILTER (WHERE br.status = 'released')
        AS active_released_requests,
    COUNT(DISTINCT br.request_id) FILTER (WHERE br.status = 'rejected')
        AS rejected_requests
FROM departments AS d
LEFT JOIN borrowers AS b ON b.department_id = d.department_id
LEFT JOIN borrow_requests AS br ON br.borrower_id = b.borrower_id
GROUP BY d.department_id, d.department_code, d.department_name
ORDER BY total_requests DESC, d.department_name ASC;


-- ------------------------------------------------------------
-- QUERY 5: Equipment borrowed more frequently than the average
-- Requirement: Compare each equipment unit's actual borrowing
-- count against the average count across ALL equipment units.
-- Equipment with zero borrowings is included in the average.
-- ------------------------------------------------------------
WITH equipment_borrow_counts AS (
    SELECT
        e.equipment_id,
        e.asset_code,
        e.equipment_name,
        COUNT(br.request_id) AS borrowing_count
    FROM equipment AS e
    LEFT JOIN borrow_items AS bi
        ON bi.equipment_id = e.equipment_id
    LEFT JOIN borrow_requests AS br
        ON br.request_id = bi.request_id
       AND br.status IN ('released', 'returned')
    GROUP BY e.equipment_id, e.asset_code, e.equipment_name
),
average_borrowing AS (
    SELECT AVG(borrowing_count::numeric) AS average_count
    FROM equipment_borrow_counts
)
SELECT
    ebc.equipment_id,
    ebc.asset_code,
    ebc.equipment_name,
    ebc.borrowing_count,
    ROUND(ab.average_count, 2) AS average_borrowing_count,
    ROUND(ebc.borrowing_count - ab.average_count, 2) AS above_average_by
FROM equipment_borrow_counts AS ebc
CROSS JOIN average_borrowing AS ab
WHERE ebc.borrowing_count > ab.average_count
ORDER BY ebc.borrowing_count DESC, ebc.equipment_name ASC;

-- Execution plan for Query 5
EXPLAIN (ANALYZE, BUFFERS)
WITH equipment_borrow_counts AS (
    SELECT
        e.equipment_id,
        e.asset_code,
        e.equipment_name,
        COUNT(br.request_id) AS borrowing_count
    FROM equipment AS e
    LEFT JOIN borrow_items AS bi ON bi.equipment_id = e.equipment_id
    LEFT JOIN borrow_requests AS br
        ON br.request_id = bi.request_id
       AND br.status IN ('released', 'returned')
    GROUP BY e.equipment_id, e.asset_code, e.equipment_name
),
average_borrowing AS (
    SELECT AVG(borrowing_count::numeric) AS average_count
    FROM equipment_borrow_counts
)
SELECT
    ebc.equipment_id,
    ebc.asset_code,
    ebc.equipment_name,
    ebc.borrowing_count,
    ROUND(ab.average_count, 2) AS average_borrowing_count,
    ROUND(ebc.borrowing_count - ab.average_count, 2) AS above_average_by
FROM equipment_borrow_counts AS ebc
CROSS JOIN average_borrowing AS ab
WHERE ebc.borrowing_count > ab.average_count
ORDER BY ebc.borrowing_count DESC, ebc.equipment_name ASC;

-- QUERY 6: Departments with above-average borrowing activity

WITH department_activity AS (
    SELECT
        d.department_id,
        d.department_name,
        COUNT(br.request_id) AS total_requests,
        SUM(
            CASE
                WHEN br.status = 'returned' THEN 1
                ELSE 0
            END
        ) AS completed_requests
    FROM equiptrack.departments d
    LEFT JOIN equiptrack.borrowers b
        ON b.department_id = d.department_id
    LEFT JOIN equiptrack.borrow_requests br
        ON br.borrower_id = b.borrower_id
    GROUP BY d.department_id, d.department_name
)
SELECT
    department_name,
    total_requests,
    completed_requests
FROM department_activity
WHERE total_requests > (
    SELECT AVG(total_requests)
    FROM department_activity
)
ORDER BY total_requests DESC;

