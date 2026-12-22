-- EquipTrack M4.3 | Run entire file as authenticated postgres in equiptrack_team.
-- Test roles/schema/data/grants are transactional. No permanent application grants.
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'equiptrack_team' OR session_user <> 'postgres' OR current_user <> 'postgres' THEN
 RAISE EXCEPTION 'Connect to equiptrack_team as postgres'; END IF;
END $$;
CREATE ROLE m4test_borrower NOLOGIN;
CREATE ROLE m4test_custodian NOLOGIN;
CREATE ROLE m4test_unmapped NOLOGIN;
CREATE SCHEMA m4test;
CREATE TABLE m4test.results (id text PRIMARY KEY, test text, result text, detail text);
CREATE TABLE m4test.ids (key text PRIMARY KEY, val bigint);
GRANT USAGE ON SCHEMA m4test, equiptrack TO m4test_borrower, m4test_custodian, m4test_unmapped;
GRANT SELECT, INSERT ON m4test.results TO m4test_borrower, m4test_custodian, m4test_unmapped;
GRANT SELECT ON m4test.ids TO m4test_borrower, m4test_custodian, m4test_unmapped;
GRANT SELECT ON ALL TABLES IN SCHEMA equiptrack TO m4test_borrower, m4test_custodian, m4test_unmapped;
GRANT EXECUTE ON ALL ROUTINES IN SCHEMA equiptrack TO m4test_borrower, m4test_custodian, m4test_unmapped;
-- Invoker-rights lookup helpers: evaluate subqueries outside CALL arguments.
CREATE FUNCTION m4test.asset(k text) RETURNS bigint LANGUAGE sql STABLE AS $$
 SELECT val FROM m4test.ids WHERE key=k
$$;
CREATE FUNCTION m4test.request(k text) RETURNS bigint LANGUAGE plpgsql STABLE AS $$
DECLARE v bigint;
BEGIN SELECT request_id INTO STRICT v FROM equiptrack.borrow_requests WHERE purpose=k; RETURN v; END $$;
CREATE FUNCTION m4test.inspections(k text, partial boolean) RETURNS jsonb LANGUAGE sql STABLE AS $$
 SELECT CASE WHEN partial THEN jsonb_build_array(jsonb_build_object('borrow_item_id',min(borrow_item_id),'condition_at_return','good'))
 ELSE jsonb_agg(jsonb_build_object('borrow_item_id',borrow_item_id,'condition_at_return',CASE WHEN equipment_id=m4test.asset('M4TEST-A') THEN 'damaged' ELSE 'fair' END)) END
 FROM equiptrack.borrow_items WHERE request_id=m4test.request(k)
$$;
-- Invoker-rights harness: negative tests always undo their attempted statement.
CREATE FUNCTION m4test.check_test(i text, n text, q text, expected text DEFAULT NULL, assertion text DEFAULT NULL) RETURNS void LANGUAGE plpgsql AS $$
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
 INSERT INTO m4test.results VALUES(i,n,CASE WHEN ok IS TRUE THEN 'PASS' ELSE 'FAIL' END,detail);
END $$;
-- Dedicated fixtures, independent of sample IDs.
INSERT INTO equiptrack.borrowers(department_id,borrower_number,first_name,last_name,email,borrower_type)
SELECT min(department_id),'M4TEST-B','Test','Borrower','m4test-b@example.invalid','student' FROM equiptrack.departments;
INSERT INTO equiptrack.borrower_accounts SELECT 'm4test_borrower',borrower_id FROM equiptrack.borrowers WHERE borrower_number='M4TEST-B';
INSERT INTO equiptrack.custodians(employee_number,full_name,email,db_username) VALUES ('M4TEST-C','Test Custodian','m4test-c@example.invalid','m4test_custodian');
INSERT INTO equiptrack.equipment(category_id,asset_code,equipment_name,service_status)
SELECT c.category_id,v.code,v.code,v.status FROM (SELECT min(category_id) category_id FROM equiptrack.categories)c CROSS JOIN (VALUES ('M4TEST-A','active'),('M4TEST-B','active'),('M4TEST-X','maintenance'))v(code,status);
INSERT INTO m4test.ids SELECT asset_code,equipment_id FROM equiptrack.equipment WHERE asset_code IN ('M4TEST-A','M4TEST-B','M4TEST-X');
SELECT m4test.check_test('F01', 'Overdue across midnight', $t$SELECT 1$t$, NULL, $t$SELECT equiptrack.fn_overdue_days('2026-01-01 23:59+08','2026-01-02 00:01+08')=1$t$);
SELECT m4test.check_test('F02', 'Future due date', $t$SELECT 1$t$, NULL, $t$SELECT equiptrack.fn_overdue_days('2026-01-03 00:00+08','2026-01-02 00:00+08')=0$t$);
SELECT m4test.check_test('F03', 'Same day overdue', $t$SELECT 1$t$, NULL, $t$SELECT equiptrack.fn_overdue_days('2026-01-02 08:00+08','2026-01-02 09:00+08')=0$t$);
SELECT m4test.check_test('F04', 'Duration across midnight', $t$SELECT 1$t$, NULL, $t$SELECT equiptrack.fn_borrowing_duration('2026-01-01 23:59+08','2026-01-02 00:01+08')=1$t$);
SELECT m4test.check_test('F05', 'NULL inputs', $t$SELECT 1$t$, NULL, $t$SELECT equiptrack.fn_overdue_days(NULL,now()) IS NULL AND equiptrack.fn_borrowing_duration(now(),NULL) IS NULL$t$);
SELECT m4test.check_test('F06', 'Same day duration', $t$SELECT 1$t$, NULL, $t$SELECT equiptrack.fn_borrowing_duration('2026-01-02 08:00+08','2026-01-02 09:00+08')=0$t$);
SELECT m4test.check_test('F07', 'Reversed duration', $t$SELECT equiptrack.fn_borrowing_duration(now(),now()-interval '1 day')$t$, $t$22023$t$, NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION m4test_borrower;
SELECT m4test.check_test('I01', 'Borrower identity', $t$SELECT 1$t$, NULL, $t$SELECT session_user='m4test_borrower' AND equiptrack.fn_current_borrower_id() IS NOT NULL AND equiptrack.fn_current_custodian_id() IS NULL$t$);
SELECT m4test.check_test('P01', 'Submit MAIN', $t$CALL equiptrack.sp_submit_request('M4TEST-MAIN',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-A'),m4test.asset('M4TEST-B')]::bigint[])$t$, NULL, $t$SELECT status='pending' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$);
SELECT m4test.check_test('P02', 'Submit CONFLICT', $t$CALL equiptrack.sp_submit_request('M4TEST-CONFLICT',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-A')]::bigint[])$t$, NULL, $t$SELECT status='pending' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-CONFLICT')$t$);
SELECT m4test.check_test('P03', 'Submit BAD', $t$CALL equiptrack.sp_submit_request('M4TEST-BAD',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-X')]::bigint[])$t$, NULL, $t$SELECT status='pending' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-BAD')$t$);
SELECT m4test.check_test('P04', 'Submit REJECT', $t$CALL equiptrack.sp_submit_request('M4TEST-REJECT',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-B')]::bigint[])$t$, NULL, $t$SELECT status='pending' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-REJECT')$t$);
SELECT m4test.check_test('P05', 'Empty items', $t$CALL equiptrack.sp_submit_request('M4TEST-empty',now()+interval '1 day',ARRAY[]::bigint[])$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('P06', 'Duplicate items', $t$CALL equiptrack.sp_submit_request('M4TEST-DUP',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-A'),m4test.asset('M4TEST-A')]::bigint[])$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('P07', 'Past due', $t$CALL equiptrack.sp_submit_request('M4TEST-past',now()-interval '1 day',ARRAY[m4test.asset('M4TEST-A')])$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('P08', 'Blank purpose', $t$CALL equiptrack.sp_submit_request(' ',now()+interval '1 day',ARRAY[m4test.asset('M4TEST-A')])$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('I02', 'Borrower cannot review', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-MAIN'),'approve',NULL)$t$, $t$42501$t$, NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION m4test_unmapped;
SELECT m4test.check_test('I03', 'Unmapped cannot submit', $t$CALL equiptrack.sp_submit_request('M4TEST-UNMAPPED',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-A')]::bigint[])$t$, $t$42501$t$, NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION m4test_custodian;
SELECT m4test.check_test('I04', 'Custodian identity', $t$SELECT 1$t$, NULL, $t$SELECT session_user='m4test_custodian' AND equiptrack.fn_current_custodian_id() IS NOT NULL AND equiptrack.fn_current_borrower_id() IS NULL$t$);
SELECT m4test.check_test('I05', 'Custodian cannot submit', $t$CALL equiptrack.sp_submit_request('M4TEST-WRONG',now()+interval '2 days',ARRAY[m4test.asset('M4TEST-A')]::bigint[])$t$, $t$42501$t$, NULL);
SELECT m4test.check_test('P09', 'Pending release rejected', $t$CALL equiptrack.sp_release_equipment(m4test.request('M4TEST-MAIN'))$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('P10', 'NULL decision', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-MAIN'),NULL,NULL)$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('P11', 'Missing rejection reason', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-REJECT'),'reject',NULL)$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('P12', 'Reject request', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-REJECT'),'reject','Test reason')$t$, NULL, $t$SELECT status='rejected' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-REJECT')$t$);
SELECT m4test.check_test('P13', 'Approve MAIN', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-MAIN'),'approve',NULL)$t$, NULL, $t$SELECT status='approved' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$);
SELECT m4test.check_test('P14', 'Approve CONFLICT', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-CONFLICT'),'approve',NULL)$t$, NULL, $t$SELECT status='approved' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-CONFLICT')$t$);
SELECT m4test.check_test('P15', 'Approve BAD', $t$CALL equiptrack.sp_review_request(m4test.request('M4TEST-BAD'),'approve',NULL)$t$, NULL, $t$SELECT status='approved' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-BAD')$t$);
RESET SESSION AUTHORIZATION;
SELECT m4test.check_test('T01', 'Missing release snapshots', $t$UPDATE equiptrack.borrow_requests SET status='released',released_by=reviewed_by,released_at=now() WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('T02', 'Invalid status transition', $t$UPDATE equiptrack.borrow_requests SET status='pending' WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('T03', 'Overlapping borrower login', $t$UPDATE equiptrack.borrower_accounts SET db_username='m4test_custodian' WHERE db_username='m4test_borrower'$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('T04', 'Overlapping custodian login', $t$UPDATE equiptrack.custodians SET db_username='m4test_borrower' WHERE db_username='m4test_custodian'$t$, $t$23514$t$, NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION m4test_custodian;
SELECT m4test.check_test('P16', 'Release whole request', $t$CALL equiptrack.sp_release_equipment(m4test.request('M4TEST-MAIN'))$t$, NULL, $t$SELECT (SELECT status='released' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')) AND (SELECT count(*)=2 AND bool_and(condition_at_release='good') FROM equiptrack.borrow_items WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN'))$t$);
SELECT m4test.check_test('P17', 'Double loan blocked', $t$CALL equiptrack.sp_release_equipment(m4test.request('M4TEST-CONFLICT'))$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('P18', 'Maintenance release blocked', $t$CALL equiptrack.sp_release_equipment(m4test.request('M4TEST-BAD'))$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('P19', 'Empty return inspections', $t$CALL equiptrack.sp_return_equipment(m4test.request('M4TEST-MAIN'),'[]'::jsonb)$t$, $t$22023$t$, NULL);
SELECT m4test.check_test('P20', 'Incomplete return', $t$CALL equiptrack.sp_return_equipment(m4test.request('M4TEST-MAIN'),m4test.inspections('M4TEST-MAIN',true))$t$, $t$22023$t$, NULL);
RESET SESSION AUTHORIZATION;
SELECT m4test.check_test('T05', 'Premature completion', $t$UPDATE equiptrack.borrow_requests SET status='returned',completed_at=now() WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('T06', 'Return before release', $t$INSERT INTO equiptrack.return_records(borrow_item_id,received_by,returned_at,condition_at_return) SELECT min(borrow_item_id),(SELECT custodian_id FROM equiptrack.custodians WHERE db_username='m4test_custodian'),now()-interval '1 day','good' FROM equiptrack.borrow_items WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('T07', 'Future return', $t$INSERT INTO equiptrack.return_records(borrow_item_id,received_by,returned_at,condition_at_return) SELECT min(borrow_item_id),(SELECT custodian_id FROM equiptrack.custodians WHERE db_username='m4test_custodian'),now()+interval '1 day','good' FROM equiptrack.borrow_items WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$, $t$23514$t$, NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION m4test_custodian;
SELECT m4test.check_test('P21', 'Whole request return', $t$CALL equiptrack.sp_return_equipment(m4test.request('M4TEST-MAIN'),m4test.inspections('M4TEST-MAIN',false))$t$, NULL, $t$SELECT (SELECT status='returned' FROM equiptrack.borrow_requests WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')) AND (SELECT count(*)=2 FROM equiptrack.return_records JOIN equiptrack.borrow_items USING(borrow_item_id) WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')) AND (SELECT condition_status='damaged' FROM equiptrack.equipment WHERE equipment_id=(SELECT val FROM m4test.ids WHERE key='M4TEST-A')) AND (SELECT condition_status='fair' FROM equiptrack.equipment WHERE equipment_id=(SELECT val FROM m4test.ids WHERE key='M4TEST-B'))$t$);
SELECT m4test.check_test('P22', 'Damaged equipment blocked', $t$CALL equiptrack.sp_release_equipment(m4test.request('M4TEST-CONFLICT'))$t$, $t$23514$t$, NULL);
SELECT m4test.check_test('P23', 'Repeated return blocked', $t$CALL equiptrack.sp_return_equipment(m4test.request('M4TEST-MAIN'),m4test.inspections('M4TEST-MAIN',false))$t$, $t$23514$t$, NULL);
RESET SESSION AUTHORIZATION;
SELECT m4test.check_test('T08', 'Final request immutable', $t$UPDATE equiptrack.borrow_requests SET purpose='changed' WHERE request_id=(SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M4TEST-MAIN')$t$, $t$23514$t$, NULL);
-- Show individual results in Messages, since pgAdmin may display only final SELECT.
DO $$ DECLARE r record; BEGIN FOR r IN SELECT * FROM m4test.results ORDER BY id LOOP RAISE NOTICE '% | % | % | %',r.id,r.result,r.test,r.detail; END LOOP; RAISE NOTICE 'SUMMARY: % passed / % total',(SELECT count(*) FROM m4test.results WHERE result='PASS'),(SELECT count(*) FROM m4test.results); END $$;
SELECT * FROM m4test.results ORDER BY id;
ROLLBACK;
SELECT current_database() AS database_name,
 (SELECT count(*) FROM equiptrack.departments)+(SELECT count(*) FROM equiptrack.borrowers)+(SELECT count(*) FROM equiptrack.custodians)+(SELECT count(*) FROM equiptrack.categories)+(SELECT count(*) FROM equiptrack.equipment)+(SELECT count(*) FROM equiptrack.borrow_requests)+(SELECT count(*) FROM equiptrack.borrow_items)+(SELECT count(*) FROM equiptrack.return_records)+(SELECT count(*) FROM equiptrack.borrower_accounts) AS total_records,
 (SELECT count(*) FROM pg_roles WHERE rolname IN ('m4test_borrower','m4test_custodian','m4test_unmapped')) AS leftover_test_roles,
 (SELECT count(*) FROM pg_namespace WHERE nspname='m4test') AS leftover_test_schema;
