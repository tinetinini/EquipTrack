-- ============================================================
-- EquipTrack | Member 3: Indexes and Optimization
-- File: 09_indexes.sql
-- Database: PostgreSQL | Schema: equiptrack
-- ============================================================

SET search_path TO equiptrack, public;

-- Index 1: Supports filtering/sorting request records by status
-- and due date, especially for overdue and active-loan queries.
CREATE INDEX IF NOT EXISTS idx_requests_status_due
    ON borrow_requests (status, due_at);

-- Index 2: Supports category-based equipment joins and filtering.
CREATE INDEX IF NOT EXISTS idx_equipment_category
    ON equipment (category_id);

-- Refresh planner statistics after index creation and data loading.
ANALYZE borrow_requests;
ANALYZE equipment;

-- Verification: inspect the indexes created on the target tables.
SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'equiptrack'
  AND indexname IN (
      'idx_requests_status_due',
      'idx_equipment_category'
  )
ORDER BY indexname;

-- Performance testing:
-- Run the EXPLAIN (ANALYZE, BUFFERS) statements in 07_queries.sql
-- before and after creating indexes, using the same data and
-- database conditions. PostgreSQL may correctly choose a
-- sequential scan for small tables. Do not claim an index improved
-- performance unless measured execution plans support the claim.
