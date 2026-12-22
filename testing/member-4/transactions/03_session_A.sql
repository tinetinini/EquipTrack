DO $$ BEGIN IF current_database() <> 'equiptrack_txlab' OR session_user <> 'postgres' THEN RAISE EXCEPTION 'Use equiptrack_txlab as postgres'; END IF; END $$;
BEGIN;
SET LOCAL SESSION AUTHORIZATION m4txlab_custodian;
CALL equiptrack.sp_release_equipment(m4txlab.request('TX-RACE-A'));
SELECT pg_backend_pid() AS session_a_pid, 'A holds lock; do not commit yet' AS state;
