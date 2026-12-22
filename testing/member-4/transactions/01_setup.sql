BEGIN;
DO $$ BEGIN
 IF current_database() <> 'equiptrack_txlab' OR session_user <> 'postgres' OR current_user <> 'postgres' THEN
 RAISE EXCEPTION 'Connect to equiptrack_txlab as postgres'; END IF;
END $$;
CREATE ROLE m4txlab_borrower NOLOGIN;
CREATE ROLE m4txlab_custodian NOLOGIN;
CREATE ROLE m4txlab_unmapped NOLOGIN;
CREATE SCHEMA m4txlab;
CREATE TABLE m4txlab.results (id text PRIMARY KEY, test text, result text, detail text);
CREATE TABLE m4txlab.ids (key text PRIMARY KEY, val bigint);
GRANT USAGE ON SCHEMA m4txlab, equiptrack TO m4txlab_borrower, m4txlab_custodian, m4txlab_unmapped;
GRANT SELECT, INSERT ON m4txlab.results TO m4txlab_borrower, m4txlab_custodian, m4txlab_unmapped;
GRANT SELECT ON m4txlab.ids TO m4txlab_borrower, m4txlab_custodian, m4txlab_unmapped;
GRANT SELECT ON ALL TABLES IN SCHEMA equiptrack TO m4txlab_borrower, m4txlab_custodian, m4txlab_unmapped;
GRANT EXECUTE ON ALL ROUTINES IN SCHEMA equiptrack TO m4txlab_borrower, m4txlab_custodian, m4txlab_unmapped;
-- Invoker-rights lookup helpers: evaluate subqueries outside CALL arguments.
CREATE FUNCTION m4txlab.asset(k text) RETURNS bigint LANGUAGE sql STABLE AS $$
 SELECT val FROM m4txlab.ids WHERE key=k
$$;
CREATE FUNCTION m4txlab.request(k text) RETURNS bigint LANGUAGE plpgsql STABLE AS $$
DECLARE v bigint;
BEGIN SELECT request_id INTO STRICT v FROM equiptrack.borrow_requests WHERE purpose=k; RETURN v; END $$;
CREATE FUNCTION m4txlab.inspections(k text, partial boolean) RETURNS jsonb LANGUAGE sql STABLE AS $$
 SELECT CASE WHEN partial THEN jsonb_build_array(jsonb_build_object('borrow_item_id',min(borrow_item_id),'condition_at_return','good'))
 ELSE jsonb_agg(jsonb_build_object('borrow_item_id',borrow_item_id,'condition_at_return',CASE WHEN equipment_id=m4txlab.asset('M4TXLAB-A') THEN 'damaged' ELSE 'fair' END)) END
 FROM equiptrack.borrow_items WHERE request_id=m4txlab.request(k)
$$;
-- Invoker-rights harness: negative tests always undo their attempted statement.
CREATE FUNCTION m4txlab.check_test(i text, n text, q text, expected text DEFAULT NULL, assertion text DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
DECLARE ok boolean; detail text; state text; affected bigint;
BEGIN
 BEGIN
   EXECUTE q;
   GET DIAGNOSTICS affected = ROW_COUNT;
   IF q ~* '^(UPDATE|DELETE|INSERT)' AND affected = 0 THEN
     RAISE EXCEPTION USING ERRCODE='ZX002', MESSAGE='No fixture rows affected; check prerequisite tests';
   END IF;
   IF expected IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='ZX001', MESSAGE='Unexpected success'; END IF;
   IF assertion IS NOT NULL THEN EXECUTE assertion INTO ok; ELSE ok := true; END IF;
   detail := CASE WHEN ok IS TRUE THEN 'Expected condition met' ELSE 'Assertion false or NULL' END;
 EXCEPTION WHEN OTHERS THEN
   GET STACKED DIAGNOSTICS state = RETURNED_SQLSTATE, detail = MESSAGE_TEXT;
   ok := expected IS NOT NULL AND state = expected;
   detail := state || ': ' || detail;
 END;
 INSERT INTO m4txlab.results VALUES(i,n,CASE WHEN ok IS TRUE THEN 'PASS' ELSE 'FAIL' END,detail);
END $$;
-- Dedicated fixtures, independent of sample IDs.
INSERT INTO equiptrack.borrowers(department_id,borrower_number,first_name,last_name,email,borrower_type)
SELECT min(department_id),'M4TXLAB-B','Test','Borrower','m4txlab-b@example.invalid','student' FROM equiptrack.departments;
INSERT INTO equiptrack.borrower_accounts SELECT 'm4txlab_borrower',borrower_id FROM equiptrack.borrowers WHERE borrower_number='M4TXLAB-B';
INSERT INTO equiptrack.custodians(employee_number,full_name,email,db_username) VALUES ('M4TXLAB-C','Test Custodian','m4txlab-c@example.invalid','m4txlab_custodian');
INSERT INTO equiptrack.equipment(category_id,asset_code,equipment_name,service_status)
SELECT c.category_id,v.code,v.code,v.status FROM (SELECT min(category_id) category_id FROM equiptrack.categories)c CROSS JOIN (VALUES ('M4TXLAB-A','active'),('M4TXLAB-B','active'),('M4TXLAB-X','maintenance'))v(code,status);
INSERT INTO m4txlab.ids SELECT asset_code,equipment_id FROM equiptrack.equipment WHERE asset_code IN ('M4TXLAB-A','M4TXLAB-B','M4TXLAB-X');

SET LOCAL SESSION AUTHORIZATION m4txlab_borrower;
CALL equiptrack.sp_submit_request('TX-MAIN',now()+interval '2 days',ARRAY[m4txlab.asset('M4TXLAB-A'),m4txlab.asset('M4TXLAB-B')]);
CALL equiptrack.sp_submit_request('TX-RACE-A',now()+interval '2 days',ARRAY[m4txlab.asset('M4TXLAB-A')]);
CALL equiptrack.sp_submit_request('TX-RACE-B',now()+interval '2 days',ARRAY[m4txlab.asset('M4TXLAB-A')]);
CALL equiptrack.sp_submit_request('TX-BAD',now()+interval '2 days',ARRAY[m4txlab.asset('M4TXLAB-B'),m4txlab.asset('M4TXLAB-X')]);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION m4txlab_custodian;
CALL equiptrack.sp_review_request(m4txlab.request('TX-MAIN'),'approve',NULL);
CALL equiptrack.sp_review_request(m4txlab.request('TX-RACE-A'),'approve',NULL);
CALL equiptrack.sp_review_request(m4txlab.request('TX-RACE-B'),'approve',NULL);
CALL equiptrack.sp_review_request(m4txlab.request('TX-BAD'),'approve',NULL);
RESET SESSION AUTHORIZATION;
COMMIT;
SELECT purpose,status FROM equiptrack.borrow_requests WHERE purpose IN ('TX-MAIN','TX-RACE-A','TX-RACE-B','TX-BAD') ORDER BY purpose;
