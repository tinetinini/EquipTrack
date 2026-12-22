DO $$ BEGIN IF current_database() <> 'equiptrack_txlab' OR session_user <> 'postgres' THEN RAISE EXCEPTION 'Use equiptrack_txlab as postgres'; END IF; END $$;
BEGIN;
SET LOCAL lock_timeout='120s';
SET LOCAL SESSION AUTHORIZATION m4txlab_custodian;
SELECT m4txlab.check_test('TX05','Concurrent release rejected', $q$CALL equiptrack.sp_release_equipment(m4txlab.request('TX-RACE-B'))$q$,'23514');
COMMIT;
SELECT * FROM m4txlab.results WHERE id='TX05';
