-- EquipTrack M5.2 | run as postgres in equiptrack_team
BEGIN;
SET LOCAL search_path = pg_catalog, equiptrack, pg_temp;
DO $$ BEGIN
 IF current_database() <> 'equiptrack_team' OR session_user <> 'postgres' OR current_user <> 'postgres' THEN
  RAISE EXCEPTION 'Use postgres in equiptrack_team';
 END IF;
END $$;
DO $$ BEGIN
 IF (SELECT count(*) FROM equiptrack.departments) <> 4 THEN RAISE EXCEPTION 'Baseline mismatch: departments'; END IF;
 IF (SELECT count(*) FROM equiptrack.borrowers) <> 12 THEN RAISE EXCEPTION 'Baseline mismatch: borrowers'; END IF;
 IF (SELECT count(*) FROM equiptrack.custodians) <> 3 THEN RAISE EXCEPTION 'Baseline mismatch: custodians'; END IF;
 IF (SELECT count(*) FROM equiptrack.categories) <> 5 THEN RAISE EXCEPTION 'Baseline mismatch: categories'; END IF;
 IF (SELECT count(*) FROM equiptrack.equipment) <> 25 THEN RAISE EXCEPTION 'Baseline mismatch: equipment'; END IF;
 IF (SELECT count(*) FROM equiptrack.borrow_requests) <> 20 THEN RAISE EXCEPTION 'Baseline mismatch: borrow_requests'; END IF;
 IF (SELECT count(*) FROM equiptrack.borrow_items) <> 40 THEN RAISE EXCEPTION 'Baseline mismatch: borrow_items'; END IF;
 IF (SELECT count(*) FROM equiptrack.return_records) <> 20 THEN RAISE EXCEPTION 'Baseline mismatch: return_records'; END IF;
 IF (SELECT count(*) FROM equiptrack.borrower_accounts) <> 2 THEN RAISE EXCEPTION 'Baseline mismatch: borrower_accounts'; END IF;
END $$;
-- 13_roles_users.sql | one-time installation; existing names cause rollback
CREATE ROLE equip_admin NOLOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
CREATE ROLE equip_custodian NOLOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
CREATE ROLE equip_borrower NOLOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
CREATE ROLE admin_demo LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
CREATE ROLE custodian_demo LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
CREATE ROLE custodian_demo_2 LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
CREATE ROLE borrower_demo LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
CREATE ROLE borrower_demo_2 LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD NULL;
GRANT equip_admin TO admin_demo WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;
GRANT equip_custodian TO custodian_demo WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;
GRANT equip_custodian TO custodian_demo_2 WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;
GRANT equip_borrower TO borrower_demo WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;
GRANT equip_borrower TO borrower_demo_2 WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;
-- 14_privileges.sql
REVOKE ALL ON DATABASE equiptrack_team FROM PUBLIC;
GRANT CONNECT ON DATABASE equiptrack_team TO equip_admin, equip_custodian, equip_borrower;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA equiptrack FROM PUBLIC, equip_admin, equip_custodian, equip_borrower, admin_demo, custodian_demo, custodian_demo_2, borrower_demo, borrower_demo_2;
GRANT USAGE ON SCHEMA equiptrack TO equip_admin, equip_custodian, equip_borrower;
REVOKE ALL ON ALL TABLES IN SCHEMA equiptrack FROM PUBLIC, equip_admin, equip_custodian, equip_borrower, admin_demo, custodian_demo, custodian_demo_2, borrower_demo, borrower_demo_2;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA equiptrack FROM PUBLIC, equip_admin, equip_custodian, equip_borrower, admin_demo, custodian_demo, custodian_demo_2, borrower_demo, borrower_demo_2;
REVOKE ALL ON ALL ROUTINES IN SCHEMA equiptrack FROM PUBLIC, equip_admin, equip_custodian, equip_borrower, admin_demo, custodian_demo, custodian_demo_2, borrower_demo, borrower_demo_2;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
GRANT SELECT ON ALL TABLES IN SCHEMA equiptrack TO equip_admin;
GRANT SELECT ON equiptrack.departments, equiptrack.borrowers, equiptrack.custodians, equiptrack.categories, equiptrack.equipment, equiptrack.borrow_requests, equiptrack.borrow_items, equiptrack.return_records TO equip_custodian;
GRANT SELECT ON equiptrack.v_active_borrowings TO equip_custodian;
GRANT SELECT ON equiptrack.v_available_equipment TO equip_custodian, equip_borrower;
GRANT SELECT ON equiptrack.borrowers, equiptrack.borrow_requests, equiptrack.borrow_items, equiptrack.return_records TO equip_borrower;
GRANT INSERT, UPDATE, DELETE ON equiptrack.departments, equiptrack.borrowers, equiptrack.custodians, equiptrack.categories, equiptrack.equipment, equiptrack.borrower_accounts TO equip_admin;
GRANT USAGE ON SEQUENCE equiptrack.departments_department_id_seq TO equip_admin;
GRANT USAGE ON SEQUENCE equiptrack.borrowers_borrower_id_seq TO equip_admin;
GRANT USAGE ON SEQUENCE equiptrack.custodians_custodian_id_seq TO equip_admin;
GRANT USAGE ON SEQUENCE equiptrack.categories_category_id_seq TO equip_admin;
GRANT USAGE ON SEQUENCE equiptrack.equipment_equipment_id_seq TO equip_admin;
GRANT EXECUTE ON FUNCTION equiptrack.fn_borrowing_duration(timestamptz,timestamptz) TO equip_admin, equip_custodian;
GRANT EXECUTE ON FUNCTION equiptrack.fn_current_borrower_id() TO equip_borrower;
GRANT EXECUTE ON FUNCTION equiptrack.fn_current_custodian_id() TO equip_admin, equip_custodian;
GRANT EXECUTE ON FUNCTION equiptrack.fn_overdue_days(timestamptz,timestamptz) TO equip_admin, equip_custodian;
GRANT EXECUTE ON PROCEDURE equiptrack.sp_release_equipment(bigint) TO equip_admin, equip_custodian;
GRANT EXECUTE ON PROCEDURE equiptrack.sp_return_equipment(bigint,jsonb) TO equip_admin, equip_custodian;
GRANT EXECUTE ON PROCEDURE equiptrack.sp_review_request(bigint,text,text) TO equip_admin, equip_custodian;
GRANT EXECUTE ON PROCEDURE equiptrack.sp_submit_request(text,timestamptz,bigint[]) TO equip_borrower;
-- 15_rls_policies.sql
ALTER TABLE equiptrack.borrowers ENABLE ROW LEVEL SECURITY;
CREATE POLICY staff_read ON equiptrack.borrowers FOR SELECT TO equip_admin, equip_custodian USING (true);
CREATE POLICY borrower_own_read ON equiptrack.borrowers FOR SELECT TO equip_borrower USING (borrower_id = equiptrack.fn_current_borrower_id());
ALTER TABLE equiptrack.borrow_requests ENABLE ROW LEVEL SECURITY;
CREATE POLICY staff_read ON equiptrack.borrow_requests FOR SELECT TO equip_admin, equip_custodian USING (true);
CREATE POLICY borrower_own_read ON equiptrack.borrow_requests FOR SELECT TO equip_borrower USING (borrower_id = equiptrack.fn_current_borrower_id());
ALTER TABLE equiptrack.borrow_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY staff_read ON equiptrack.borrow_items FOR SELECT TO equip_admin, equip_custodian USING (true);
CREATE POLICY borrower_own_read ON equiptrack.borrow_items FOR SELECT TO equip_borrower USING (EXISTS (SELECT 1 FROM equiptrack.borrow_requests r WHERE r.request_id = borrow_items.request_id AND r.borrower_id = equiptrack.fn_current_borrower_id()));
ALTER TABLE equiptrack.return_records ENABLE ROW LEVEL SECURITY;
CREATE POLICY staff_read ON equiptrack.return_records FOR SELECT TO equip_admin, equip_custodian USING (true);
CREATE POLICY borrower_own_read ON equiptrack.return_records FOR SELECT TO equip_borrower USING (EXISTS (SELECT 1 FROM equiptrack.borrow_items i JOIN equiptrack.borrow_requests r ON r.request_id=i.request_id WHERE i.borrow_item_id=return_records.borrow_item_id AND r.borrower_id=equiptrack.fn_current_borrower_id()));
CREATE POLICY admin_manage_borrowers ON equiptrack.borrowers FOR ALL TO equip_admin USING (true) WITH CHECK (true);
COMMIT;
