-- EquipTrack | Member 1: CRUD Demonstration

BEGIN;

-- CREATE: Add a temporary category
INSERT INTO equiptrack.categories
    (category_name, description)
VALUES
    ('Demo Category', 'Temporary category for CRUD demo')
RETURNING *;

-- CREATE: Add a temporary equipment unit
INSERT INTO equiptrack.equipment
    (category_id, asset_code, equipment_name)
SELECT category_id, 'EQ-DEMO-001', 'Demo Projector'
FROM equiptrack.categories
WHERE category_name = 'Demo Category'
RETURNING *;

-- READ: Retrieve equipment with its category
SELECT
    e.asset_code,
    e.equipment_name,
    c.category_name,
    e.condition_status,
    e.service_status
FROM equiptrack.equipment e
JOIN equiptrack.categories c
    ON c.category_id = e.category_id
WHERE e.asset_code = 'EQ-DEMO-001';

-- UPDATE: Send equipment to maintenance
UPDATE equiptrack.equipment
SET service_status = 'maintenance'
WHERE asset_code = 'EQ-DEMO-001'
RETURNING *;

-- DELETE: Remove temporary equipment
DELETE FROM equiptrack.equipment
WHERE asset_code = 'EQ-DEMO-001'
RETURNING *;

-- DELETE: Remove temporary category
DELETE FROM equiptrack.categories
WHERE category_name = 'Demo Category'
RETURNING *;

-- Preserve original baseline records
ROLLBACK;