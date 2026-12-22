-- EquipTrack | Member 2 (Cabriana) | sample_data.sql  (all data is fictional)
-- Run once, right after schema.sql:
--   psql -v ON_ERROR_STOP=1 -d equiptrack_db -f sample_data.sql
-- Dates are relative to the day you run it, so overdue and future loans stay valid for demos.
BEGIN;
SET LOCAL search_path TO equiptrack;
SET LOCAL TIME ZONE 'Asia/Manila';

INSERT INTO departments (department_code, department_name) VALUES
 ('CCIS', 'College of Computing and Information Sciences'),
 ('COE',  'College of Engineering'),
 ('CAS',  'College of Arts and Sciences'),
 ('CED',  'College of Education');

INSERT INTO borrowers (department_id, borrower_number, first_name, last_name, email, borrower_type, is_active)
SELECT d.department_id, v.num, v.fn, v.ln, lower(v.fn || '.' || v.ln) || '@example.edu', v.typ, v.active
FROM (VALUES
 (1,'CCIS','STU-0001','Andrea','Santos','student',true),
 (2,'CCIS','STU-0002','Bryan','Reyes','student',true),
 (3,'CCIS','FAC-0001','Carla','Mendoza','faculty',true),
 (4,'COE', 'STU-0003','Daniel','Cruz','student',true),
 (5,'COE', 'STU-0004','Elaine','Garcia','student',true),
 (6,'COE', 'FAC-0002','Francis','Lim','faculty',true),
 (7,'CAS', 'STU-0005','Grace','Torres','student',true),
 (8,'CAS', 'STU-0006','Harold','Ramos','student',true),
 (9,'CAS', 'FAC-0003','Irene','Flores','faculty',true),
 (10,'CED','STU-0007','Jerome','Aquino','student',true),
 (11,'CED','STU-0008','Katrina','Navarro','student',false),
 (12,'CED','FAC-0004','Leo','Bautista','faculty',false)
) v(n, dept, num, fn, ln, typ, active)
JOIN departments d ON d.department_code = v.dept
ORDER BY v.n;

INSERT INTO custodians (employee_number, full_name, email, db_username) VALUES
 ('EMP-001', 'Maria Villanueva', 'maria.villanueva@example.edu', 'custodian_demo'),
 ('EMP-002', 'Ramon Castillo',   'ramon.castillo@example.edu',   'admin_demo'),
 ('EMP-003', 'Liza Domingo',     'liza.domingo@example.edu',     'custodian_demo_2');

INSERT INTO categories (category_name, description) VALUES
 ('Audiovisual Equipment',  'Projectors, cameras and audio devices'),
 ('Computing Devices',      'Laptops, tablets and microcontroller kits'),
 ('Laboratory Instruments', 'Measuring and testing instruments'),
 ('Networking Equipment',   'Routers, switches and cabling tools'),
 ('Accessories',            'Cables, adapters and peripherals');

-- condition_status is the CURRENT condition, after the latest return
INSERT INTO equipment (category_id, asset_code, equipment_name, condition_status, service_status)
SELECT c.category_id, 'EQ-' || lpad(v.n::text, 3, '0'), v.name, v.cond, v.svc
FROM (VALUES
 (1,'Audiovisual Equipment','Epson Projector A','good','active'),
 (2,'Accessories','HDMI Cable 3m A','good','active'),
 (3,'Computing Devices','Laptop A','good','active'),
 (4,'Accessories','Wireless Mouse A','good','active'),
 (5,'Audiovisual Equipment','DSLR Camera A','damaged','maintenance'),
 (6,'Audiovisual Equipment','Camera Tripod A','good','active'),
 (7,'Laboratory Instruments','Digital Multimeter A','good','active'),
 (8,'Laboratory Instruments','Digital Multimeter B','good','active'),
 (9,'Audiovisual Equipment','Portable Speaker A','good','active'),
 (10,'Computing Devices','Tablet A','fair','active'),
 (11,'Computing Devices','Arduino Starter Kit A','good','active'),
 (12,'Laboratory Instruments','Oscilloscope A','damaged','active'),
 (13,'Laboratory Instruments','Bench Power Supply A','fair','active'),
 (14,'Networking Equipment','Wireless Router A','good','active'),
 (15,'Networking Equipment','Network Switch A','good','active'),
 (16,'Networking Equipment','LAN Cable Tester A','good','active'),
 (17,'Accessories','Laptop Charger A','good','active'),
 (18,'Computing Devices','Raspberry Pi Kit A','good','active'),
 (19,'Accessories','USB Keyboard A','good','active'),
 (20,'Audiovisual Equipment','Wireless Microphone A','good','active'),
 (21,'Networking Equipment','Crimping Tool A','good','active'),
 (22,'Computing Devices','Laptop B','good','active'),
 (23,'Laboratory Instruments','Soldering Station A','good','active'),
 (24,'Audiovisual Equipment','Epson Projector B','good','maintenance'),
 (25,'Computing Devices','Laptop C','fair','retired')
) v(n, cat, name, cond, svc)
JOIN categories c ON c.category_name = v.cat
ORDER BY v.n;

-- Offsets: ago = days since the request; loan = days from release to due;
-- used = days from release to return (returned requests only)
CREATE TEMP TABLE seed_requests (
    n int, borrower text, status text, ago int, loan int, used int,
    purpose text, items int[], reason text
) ON COMMIT DROP;

INSERT INTO seed_requests VALUES
 (1,'STU-0001','returned',90,3,2,'Capstone presentation rehearsal',   '{1,2}',NULL),
 (2,'STU-0002','returned',84,3,3,'Programming laboratory activity',   '{3,4}',NULL),
 (3,'FAC-0001','returned',78,3,4,'Departmental seminar documentation','{5,6}',NULL),
 (4,'STU-0008','returned',72,3,2,'Circuit measurement exercise',      '{7,8}',NULL),
 (5,'STU-0003','returned',66,3,3,'Organization orientation program',  '{1,9}',NULL),
 (6,'STU-0004','returned',60,3,5,'Mobile application field testing',  '{10,11}',NULL),
 (7,'FAC-0002','returned',54,3,2,'Engineering lecture demonstration', '{2,3}',NULL),
 (8,'STU-0005','returned',48,3,3,'Physics laboratory experiment',     '{12,13}',NULL),
 (9,'STU-0006','returned',42,3,4,'Short film class project',          '{6,1}',NULL),
 (10,'FAC-0003','returned',36,3,2,'Research data collection',         '{7,10}',NULL),
 (11,'STU-0001','released',20,7,NULL,'Network configuration practice','{14,15}',NULL),
 (12,'STU-0007','released',12,5,NULL,'Cabling assessment review',     '{16,1}',NULL),
 (13,'STU-0002','released',3,14,NULL,'Thesis prototype development',  '{3,17}',NULL),
 (14,'FAC-0001','released',2,10,NULL,'IoT class preparation',         '{18,19}',NULL),
 (15,'STU-0003','approved',1,6,NULL,'Project defense presentation',   '{2,20}',NULL),
 (16,'STU-0004','approved',1,6,NULL,'Router setup workshop',          '{14,21}',NULL),
 (17,'STU-0001','pending',0,5,NULL,'Electronics practice session',    '{7,22}',NULL),
 (18,'STU-0005','pending',0,5,NULL,'Soldering and measurement task',  '{8,23}',NULL),
 (19,'STU-0006','rejected',10,3,NULL,'Personal event sound system',   '{9,16}','Equipment is for academic use only.'),
 (20,'STU-0007','rejected',8,3,NULL,'Weekend gaming activity',        '{4,11}','Purpose is not an approved academic activity.');

-- released_at = requested_at + 1 day
CREATE TEMP TABLE seed_times ON COMMIT DROP AS
SELECT n,
       now() - make_interval(days => ago, hours => CASE WHEN ago = 0 THEN 2 ELSE 0 END) AS req
FROM seed_requests;

INSERT INTO borrow_requests (borrower_id, reviewed_by, released_by, requested_at, purpose, status,
                             reviewed_at, rejection_reason, released_at, due_at, completed_at)
SELECT b.borrower_id,
       CASE WHEN s.status <> 'pending' THEN c1.custodian_id END,
       CASE WHEN s.status IN ('released','returned') THEN c3.custodian_id END,
       t.req, s.purpose, s.status,
       CASE WHEN s.status <> 'pending' THEN t.req + interval '1 hour' END,
       s.reason,
       CASE WHEN s.status IN ('released','returned') THEN t.req + interval '1 day' END,
       t.req + make_interval(days => s.loan + CASE WHEN s.status IN ('released','returned') THEN 1 ELSE 0 END),
       CASE WHEN s.status = 'returned' THEN t.req + make_interval(days => 1 + s.used) END
FROM seed_requests s
JOIN seed_times t USING (n)
JOIN borrowers b  ON b.borrower_number = s.borrower
JOIN custodians c1 ON c1.employee_number = 'EMP-001'
JOIN custodians c3 ON c3.employee_number = 'EMP-003'
ORDER BY s.n;

-- Release condition is recorded only for released and returned requests.
-- Tablet A (EQ-010) was good on request 6 and fair from then on.
INSERT INTO borrow_items (request_id, equipment_id, condition_at_release)
SELECT r.request_id, e.equipment_id,
       CASE WHEN s.status IN ('released','returned') THEN
            CASE WHEN e.asset_code = 'EQ-010' AND s.n = 10 THEN 'fair' ELSE 'good' END
       END
FROM seed_requests s
JOIN borrow_requests r ON r.purpose = s.purpose
CROSS JOIN LATERAL unnest(s.items) AS i(no)
JOIN equipment e ON e.asset_code = 'EQ-' || lpad(i.no::text, 3, '0')
ORDER BY s.n, i.no;

INSERT INTO return_records (borrow_item_id, received_by, returned_at, condition_at_return, remarks)
SELECT bi.borrow_item_id, c.custodian_id, r.completed_at,
       CASE WHEN e.asset_code IN ('EQ-005','EQ-012') THEN 'damaged'
            WHEN e.asset_code IN ('EQ-010','EQ-013') THEN 'fair'
            ELSE 'good' END,
       CASE e.asset_code WHEN 'EQ-005' THEN 'Cracked lens; sent for repair.'
                         WHEN 'EQ-012' THEN 'Display does not power on.'
                         WHEN 'EQ-010' THEN 'Minor screen scratches.'
                         WHEN 'EQ-013' THEN 'Worn output terminals.' END
FROM borrow_items bi
JOIN borrow_requests r ON r.request_id = bi.request_id AND r.status = 'returned'
JOIN equipment e ON e.equipment_id = bi.equipment_id
JOIN custodians c ON c.employee_number = 'EMP-001'
ORDER BY bi.borrow_item_id;

INSERT INTO borrower_accounts (db_username, borrower_id)
SELECT v.login, b.borrower_id
FROM (VALUES ('borrower_demo','STU-0001'), ('borrower_demo_2','STU-0002')) v(login, num)
JOIN borrowers b ON b.borrower_number = v.num;

COMMIT;
