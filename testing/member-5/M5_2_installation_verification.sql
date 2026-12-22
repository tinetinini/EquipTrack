-- Run as postgres in equiptrack_team after installation.
BEGIN READ ONLY;
SET LOCAL search_path = pg_catalog, public;
WITH checks(id, test, passed) AS (VALUES
(1, 'Target database and timezone', (current_database()='equiptrack_team' AND current_setting('TimeZone')='Asia/Manila')),
(2, 'departments count', ((SELECT count(*) FROM equiptrack.departments)=4)),
(3, 'borrowers count', ((SELECT count(*) FROM equiptrack.borrowers)=12)),
(4, 'custodians count', ((SELECT count(*) FROM equiptrack.custodians)=3)),
(5, 'categories count', ((SELECT count(*) FROM equiptrack.categories)=5)),
(6, 'equipment count', ((SELECT count(*) FROM equiptrack.equipment)=25)),
(7, 'borrow_requests count', ((SELECT count(*) FROM equiptrack.borrow_requests)=20)),
(8, 'borrow_items count', ((SELECT count(*) FROM equiptrack.borrow_items)=40)),
(9, 'return_records count', ((SELECT count(*) FROM equiptrack.return_records)=20)),
(10, 'borrower_accounts count', ((SELECT count(*) FROM equiptrack.borrower_accounts)=2)),
(11, 'equip_admin safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='equip_admin' AND rolcanlogin=false AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(12, 'equip_custodian safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='equip_custodian' AND rolcanlogin=false AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(13, 'equip_borrower safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='equip_borrower' AND rolcanlogin=false AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(14, 'admin_demo safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='admin_demo' AND rolcanlogin=true AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(15, 'custodian_demo safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='custodian_demo' AND rolcanlogin=true AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(16, 'custodian_demo_2 safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='custodian_demo_2' AND rolcanlogin=true AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(17, 'borrower_demo safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='borrower_demo' AND rolcanlogin=true AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(18, 'borrower_demo_2 safe attributes', (EXISTS (SELECT 1 FROM pg_roles WHERE rolname='borrower_demo_2' AND rolcanlogin=true AND rolinherit AND NOT (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)))),
(19, 'admin_demo membership', ((SELECT count(*)=1 AND bool_and(g.rolname='equip_admin' AND a.inherit_option AND NOT a.set_option AND NOT a.admin_option) FROM pg_auth_members a JOIN pg_roles g ON g.oid=a.roleid JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='admin_demo'))),
(20, 'custodian_demo membership', ((SELECT count(*)=1 AND bool_and(g.rolname='equip_custodian' AND a.inherit_option AND NOT a.set_option AND NOT a.admin_option) FROM pg_auth_members a JOIN pg_roles g ON g.oid=a.roleid JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='custodian_demo'))),
(21, 'custodian_demo_2 membership', ((SELECT count(*)=1 AND bool_and(g.rolname='equip_custodian' AND a.inherit_option AND NOT a.set_option AND NOT a.admin_option) FROM pg_auth_members a JOIN pg_roles g ON g.oid=a.roleid JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='custodian_demo_2'))),
(22, 'borrower_demo membership', ((SELECT count(*)=1 AND bool_and(g.rolname='equip_borrower' AND a.inherit_option AND NOT a.set_option AND NOT a.admin_option) FROM pg_auth_members a JOIN pg_roles g ON g.oid=a.roleid JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='borrower_demo'))),
(23, 'borrower_demo_2 membership', ((SELECT count(*)=1 AND bool_and(g.rolname='equip_borrower' AND a.inherit_option AND NOT a.set_option AND NOT a.admin_option) FROM pg_auth_members a JOIN pg_roles g ON g.oid=a.roleid JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='borrower_demo_2'))),
(24, 'equip_admin no parent membership', (NOT EXISTS (SELECT 1 FROM pg_auth_members a JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='equip_admin'))),
(25, 'equip_custodian no parent membership', (NOT EXISTS (SELECT 1 FROM pg_auth_members a JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='equip_custodian'))),
(26, 'equip_borrower no parent membership', (NOT EXISTS (SELECT 1 FROM pg_auth_members a JOIN pg_roles m ON m.oid=a.member WHERE m.rolname='equip_borrower'))),
(27, 'admin_demo database and schema access', (has_database_privilege('admin_demo',current_database(),'CONNECT') AND NOT has_database_privilege('admin_demo',current_database(),'TEMP') AND NOT has_database_privilege('admin_demo',current_database(),'CREATE') AND has_schema_privilege('admin_demo','equiptrack','USAGE') AND NOT has_schema_privilege('admin_demo','equiptrack','CREATE') AND NOT has_schema_privilege('admin_demo','public','CREATE'))),
(28, 'admin_demo / departments ACL', (has_table_privilege('admin_demo','equiptrack.departments','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.departments','INSERT')=true AND has_table_privilege('admin_demo','equiptrack.departments','UPDATE')=true AND has_table_privilege('admin_demo','equiptrack.departments','DELETE')=true AND has_table_privilege('admin_demo','equiptrack.departments','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.departments','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.departments','REFERENCES')=false)),
(29, 'admin_demo / borrowers ACL', (has_table_privilege('admin_demo','equiptrack.borrowers','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.borrowers','INSERT')=true AND has_table_privilege('admin_demo','equiptrack.borrowers','UPDATE')=true AND has_table_privilege('admin_demo','equiptrack.borrowers','DELETE')=true AND has_table_privilege('admin_demo','equiptrack.borrowers','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.borrowers','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.borrowers','REFERENCES')=false)),
(30, 'admin_demo / custodians ACL', (has_table_privilege('admin_demo','equiptrack.custodians','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.custodians','INSERT')=true AND has_table_privilege('admin_demo','equiptrack.custodians','UPDATE')=true AND has_table_privilege('admin_demo','equiptrack.custodians','DELETE')=true AND has_table_privilege('admin_demo','equiptrack.custodians','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.custodians','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.custodians','REFERENCES')=false)),
(31, 'admin_demo / categories ACL', (has_table_privilege('admin_demo','equiptrack.categories','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.categories','INSERT')=true AND has_table_privilege('admin_demo','equiptrack.categories','UPDATE')=true AND has_table_privilege('admin_demo','equiptrack.categories','DELETE')=true AND has_table_privilege('admin_demo','equiptrack.categories','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.categories','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.categories','REFERENCES')=false)),
(32, 'admin_demo / equipment ACL', (has_table_privilege('admin_demo','equiptrack.equipment','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.equipment','INSERT')=true AND has_table_privilege('admin_demo','equiptrack.equipment','UPDATE')=true AND has_table_privilege('admin_demo','equiptrack.equipment','DELETE')=true AND has_table_privilege('admin_demo','equiptrack.equipment','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.equipment','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.equipment','REFERENCES')=false)),
(33, 'admin_demo / borrow_requests ACL', (has_table_privilege('admin_demo','equiptrack.borrow_requests','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.borrow_requests','INSERT')=false AND has_table_privilege('admin_demo','equiptrack.borrow_requests','UPDATE')=false AND has_table_privilege('admin_demo','equiptrack.borrow_requests','DELETE')=false AND has_table_privilege('admin_demo','equiptrack.borrow_requests','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.borrow_requests','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.borrow_requests','REFERENCES')=false)),
(34, 'admin_demo / borrow_items ACL', (has_table_privilege('admin_demo','equiptrack.borrow_items','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.borrow_items','INSERT')=false AND has_table_privilege('admin_demo','equiptrack.borrow_items','UPDATE')=false AND has_table_privilege('admin_demo','equiptrack.borrow_items','DELETE')=false AND has_table_privilege('admin_demo','equiptrack.borrow_items','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.borrow_items','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.borrow_items','REFERENCES')=false)),
(35, 'admin_demo / return_records ACL', (has_table_privilege('admin_demo','equiptrack.return_records','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.return_records','INSERT')=false AND has_table_privilege('admin_demo','equiptrack.return_records','UPDATE')=false AND has_table_privilege('admin_demo','equiptrack.return_records','DELETE')=false AND has_table_privilege('admin_demo','equiptrack.return_records','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.return_records','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.return_records','REFERENCES')=false)),
(36, 'admin_demo / borrower_accounts ACL', (has_table_privilege('admin_demo','equiptrack.borrower_accounts','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.borrower_accounts','INSERT')=true AND has_table_privilege('admin_demo','equiptrack.borrower_accounts','UPDATE')=true AND has_table_privilege('admin_demo','equiptrack.borrower_accounts','DELETE')=true AND has_table_privilege('admin_demo','equiptrack.borrower_accounts','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.borrower_accounts','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.borrower_accounts','REFERENCES')=false)),
(37, 'admin_demo / v_available_equipment ACL', (has_table_privilege('admin_demo','equiptrack.v_available_equipment','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.v_available_equipment','INSERT')=false AND has_table_privilege('admin_demo','equiptrack.v_available_equipment','UPDATE')=false AND has_table_privilege('admin_demo','equiptrack.v_available_equipment','DELETE')=false AND has_table_privilege('admin_demo','equiptrack.v_available_equipment','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.v_available_equipment','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.v_available_equipment','REFERENCES')=false)),
(38, 'admin_demo / v_active_borrowings ACL', (has_table_privilege('admin_demo','equiptrack.v_active_borrowings','SELECT')=true AND has_table_privilege('admin_demo','equiptrack.v_active_borrowings','INSERT')=false AND has_table_privilege('admin_demo','equiptrack.v_active_borrowings','UPDATE')=false AND has_table_privilege('admin_demo','equiptrack.v_active_borrowings','DELETE')=false AND has_table_privilege('admin_demo','equiptrack.v_active_borrowings','TRUNCATE')=false AND has_table_privilege('admin_demo','equiptrack.v_active_borrowings','TRIGGER')=false AND has_table_privilege('admin_demo','equiptrack.v_active_borrowings','REFERENCES')=false)),
(39, 'admin_demo / fn_borrowing_duration(timestamptz,timestamptz)', (has_function_privilege('admin_demo','equiptrack.fn_borrowing_duration(timestamptz,timestamptz)','EXECUTE')=true)),
(40, 'admin_demo / fn_current_borrower_id()', (has_function_privilege('admin_demo','equiptrack.fn_current_borrower_id()','EXECUTE')=false)),
(41, 'admin_demo / fn_current_custodian_id()', (has_function_privilege('admin_demo','equiptrack.fn_current_custodian_id()','EXECUTE')=true)),
(42, 'admin_demo / fn_overdue_days(timestamptz,timestamptz)', (has_function_privilege('admin_demo','equiptrack.fn_overdue_days(timestamptz,timestamptz)','EXECUTE')=true)),
(43, 'admin_demo / sp_release_equipment(bigint)', (has_function_privilege('admin_demo','equiptrack.sp_release_equipment(bigint)','EXECUTE')=true)),
(44, 'admin_demo / sp_return_equipment(bigint,jsonb)', (has_function_privilege('admin_demo','equiptrack.sp_return_equipment(bigint,jsonb)','EXECUTE')=true)),
(45, 'admin_demo / sp_review_request(bigint,text,text)', (has_function_privilege('admin_demo','equiptrack.sp_review_request(bigint,text,text)','EXECUTE')=true)),
(46, 'admin_demo / sp_submit_request(text,timestamptz,bigint[])', (has_function_privilege('admin_demo','equiptrack.sp_submit_request(text,timestamptz,bigint[])','EXECUTE')=false)),
(47, 'admin_demo / tf_distinct_login()', (has_function_privilege('admin_demo','equiptrack.tf_distinct_login()','EXECUTE')=false)),
(48, 'admin_demo / tf_validate_request_transition()', (has_function_privilege('admin_demo','equiptrack.tf_validate_request_transition()','EXECUTE')=false)),
(49, 'admin_demo / tf_validate_return_record()', (has_function_privilege('admin_demo','equiptrack.tf_validate_return_record()','EXECUTE')=false)),
(50, 'custodian_demo database and schema access', (has_database_privilege('custodian_demo',current_database(),'CONNECT') AND NOT has_database_privilege('custodian_demo',current_database(),'TEMP') AND NOT has_database_privilege('custodian_demo',current_database(),'CREATE') AND has_schema_privilege('custodian_demo','equiptrack','USAGE') AND NOT has_schema_privilege('custodian_demo','equiptrack','CREATE') AND NOT has_schema_privilege('custodian_demo','public','CREATE'))),
(51, 'custodian_demo / departments ACL', (has_table_privilege('custodian_demo','equiptrack.departments','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.departments','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.departments','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.departments','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.departments','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.departments','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.departments','REFERENCES')=false)),
(52, 'custodian_demo / borrowers ACL', (has_table_privilege('custodian_demo','equiptrack.borrowers','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.borrowers','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.borrowers','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrowers','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.borrowers','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrowers','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.borrowers','REFERENCES')=false)),
(53, 'custodian_demo / custodians ACL', (has_table_privilege('custodian_demo','equiptrack.custodians','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.custodians','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.custodians','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.custodians','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.custodians','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.custodians','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.custodians','REFERENCES')=false)),
(54, 'custodian_demo / categories ACL', (has_table_privilege('custodian_demo','equiptrack.categories','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.categories','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.categories','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.categories','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.categories','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.categories','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.categories','REFERENCES')=false)),
(55, 'custodian_demo / equipment ACL', (has_table_privilege('custodian_demo','equiptrack.equipment','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.equipment','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.equipment','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.equipment','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.equipment','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.equipment','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.equipment','REFERENCES')=false)),
(56, 'custodian_demo / borrow_requests ACL', (has_table_privilege('custodian_demo','equiptrack.borrow_requests','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.borrow_requests','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_requests','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_requests','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_requests','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_requests','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_requests','REFERENCES')=false)),
(57, 'custodian_demo / borrow_items ACL', (has_table_privilege('custodian_demo','equiptrack.borrow_items','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.borrow_items','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_items','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_items','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_items','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_items','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.borrow_items','REFERENCES')=false)),
(58, 'custodian_demo / return_records ACL', (has_table_privilege('custodian_demo','equiptrack.return_records','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.return_records','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.return_records','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.return_records','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.return_records','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.return_records','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.return_records','REFERENCES')=false)),
(59, 'custodian_demo / borrower_accounts ACL', (has_table_privilege('custodian_demo','equiptrack.borrower_accounts','SELECT')=false AND has_table_privilege('custodian_demo','equiptrack.borrower_accounts','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.borrower_accounts','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrower_accounts','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.borrower_accounts','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.borrower_accounts','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.borrower_accounts','REFERENCES')=false)),
(60, 'custodian_demo / v_available_equipment ACL', (has_table_privilege('custodian_demo','equiptrack.v_available_equipment','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.v_available_equipment','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.v_available_equipment','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.v_available_equipment','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.v_available_equipment','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.v_available_equipment','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.v_available_equipment','REFERENCES')=false)),
(61, 'custodian_demo / v_active_borrowings ACL', (has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','SELECT')=true AND has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','INSERT')=false AND has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','UPDATE')=false AND has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','DELETE')=false AND has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','TRUNCATE')=false AND has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','TRIGGER')=false AND has_table_privilege('custodian_demo','equiptrack.v_active_borrowings','REFERENCES')=false)),
(62, 'custodian_demo / fn_borrowing_duration(timestamptz,timestamptz)', (has_function_privilege('custodian_demo','equiptrack.fn_borrowing_duration(timestamptz,timestamptz)','EXECUTE')=true)),
(63, 'custodian_demo / fn_current_borrower_id()', (has_function_privilege('custodian_demo','equiptrack.fn_current_borrower_id()','EXECUTE')=false)),
(64, 'custodian_demo / fn_current_custodian_id()', (has_function_privilege('custodian_demo','equiptrack.fn_current_custodian_id()','EXECUTE')=true)),
(65, 'custodian_demo / fn_overdue_days(timestamptz,timestamptz)', (has_function_privilege('custodian_demo','equiptrack.fn_overdue_days(timestamptz,timestamptz)','EXECUTE')=true)),
(66, 'custodian_demo / sp_release_equipment(bigint)', (has_function_privilege('custodian_demo','equiptrack.sp_release_equipment(bigint)','EXECUTE')=true)),
(67, 'custodian_demo / sp_return_equipment(bigint,jsonb)', (has_function_privilege('custodian_demo','equiptrack.sp_return_equipment(bigint,jsonb)','EXECUTE')=true)),
(68, 'custodian_demo / sp_review_request(bigint,text,text)', (has_function_privilege('custodian_demo','equiptrack.sp_review_request(bigint,text,text)','EXECUTE')=true)),
(69, 'custodian_demo / sp_submit_request(text,timestamptz,bigint[])', (has_function_privilege('custodian_demo','equiptrack.sp_submit_request(text,timestamptz,bigint[])','EXECUTE')=false)),
(70, 'custodian_demo / tf_distinct_login()', (has_function_privilege('custodian_demo','equiptrack.tf_distinct_login()','EXECUTE')=false)),
(71, 'custodian_demo / tf_validate_request_transition()', (has_function_privilege('custodian_demo','equiptrack.tf_validate_request_transition()','EXECUTE')=false)),
(72, 'custodian_demo / tf_validate_return_record()', (has_function_privilege('custodian_demo','equiptrack.tf_validate_return_record()','EXECUTE')=false)),
(73, 'custodian_demo_2 database and schema access', (has_database_privilege('custodian_demo_2',current_database(),'CONNECT') AND NOT has_database_privilege('custodian_demo_2',current_database(),'TEMP') AND NOT has_database_privilege('custodian_demo_2',current_database(),'CREATE') AND has_schema_privilege('custodian_demo_2','equiptrack','USAGE') AND NOT has_schema_privilege('custodian_demo_2','equiptrack','CREATE') AND NOT has_schema_privilege('custodian_demo_2','public','CREATE'))),
(74, 'custodian_demo_2 / departments ACL', (has_table_privilege('custodian_demo_2','equiptrack.departments','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.departments','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.departments','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.departments','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.departments','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.departments','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.departments','REFERENCES')=false)),
(75, 'custodian_demo_2 / borrowers ACL', (has_table_privilege('custodian_demo_2','equiptrack.borrowers','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.borrowers','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrowers','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrowers','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrowers','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrowers','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrowers','REFERENCES')=false)),
(76, 'custodian_demo_2 / custodians ACL', (has_table_privilege('custodian_demo_2','equiptrack.custodians','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.custodians','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.custodians','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.custodians','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.custodians','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.custodians','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.custodians','REFERENCES')=false)),
(77, 'custodian_demo_2 / categories ACL', (has_table_privilege('custodian_demo_2','equiptrack.categories','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.categories','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.categories','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.categories','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.categories','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.categories','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.categories','REFERENCES')=false)),
(78, 'custodian_demo_2 / equipment ACL', (has_table_privilege('custodian_demo_2','equiptrack.equipment','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.equipment','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.equipment','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.equipment','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.equipment','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.equipment','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.equipment','REFERENCES')=false)),
(79, 'custodian_demo_2 / borrow_requests ACL', (has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_requests','REFERENCES')=false)),
(80, 'custodian_demo_2 / borrow_items ACL', (has_table_privilege('custodian_demo_2','equiptrack.borrow_items','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.borrow_items','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_items','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_items','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_items','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_items','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrow_items','REFERENCES')=false)),
(81, 'custodian_demo_2 / return_records ACL', (has_table_privilege('custodian_demo_2','equiptrack.return_records','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.return_records','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.return_records','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.return_records','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.return_records','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.return_records','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.return_records','REFERENCES')=false)),
(82, 'custodian_demo_2 / borrower_accounts ACL', (has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','SELECT')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.borrower_accounts','REFERENCES')=false)),
(83, 'custodian_demo_2 / v_available_equipment ACL', (has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_available_equipment','REFERENCES')=false)),
(84, 'custodian_demo_2 / v_active_borrowings ACL', (has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','SELECT')=true AND has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','INSERT')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','UPDATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','DELETE')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','TRUNCATE')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','TRIGGER')=false AND has_table_privilege('custodian_demo_2','equiptrack.v_active_borrowings','REFERENCES')=false)),
(85, 'custodian_demo_2 / fn_borrowing_duration(timestamptz,timestamptz)', (has_function_privilege('custodian_demo_2','equiptrack.fn_borrowing_duration(timestamptz,timestamptz)','EXECUTE')=true)),
(86, 'custodian_demo_2 / fn_current_borrower_id()', (has_function_privilege('custodian_demo_2','equiptrack.fn_current_borrower_id()','EXECUTE')=false)),
(87, 'custodian_demo_2 / fn_current_custodian_id()', (has_function_privilege('custodian_demo_2','equiptrack.fn_current_custodian_id()','EXECUTE')=true)),
(88, 'custodian_demo_2 / fn_overdue_days(timestamptz,timestamptz)', (has_function_privilege('custodian_demo_2','equiptrack.fn_overdue_days(timestamptz,timestamptz)','EXECUTE')=true)),
(89, 'custodian_demo_2 / sp_release_equipment(bigint)', (has_function_privilege('custodian_demo_2','equiptrack.sp_release_equipment(bigint)','EXECUTE')=true)),
(90, 'custodian_demo_2 / sp_return_equipment(bigint,jsonb)', (has_function_privilege('custodian_demo_2','equiptrack.sp_return_equipment(bigint,jsonb)','EXECUTE')=true)),
(91, 'custodian_demo_2 / sp_review_request(bigint,text,text)', (has_function_privilege('custodian_demo_2','equiptrack.sp_review_request(bigint,text,text)','EXECUTE')=true)),
(92, 'custodian_demo_2 / sp_submit_request(text,timestamptz,bigint[])', (has_function_privilege('custodian_demo_2','equiptrack.sp_submit_request(text,timestamptz,bigint[])','EXECUTE')=false)),
(93, 'custodian_demo_2 / tf_distinct_login()', (has_function_privilege('custodian_demo_2','equiptrack.tf_distinct_login()','EXECUTE')=false)),
(94, 'custodian_demo_2 / tf_validate_request_transition()', (has_function_privilege('custodian_demo_2','equiptrack.tf_validate_request_transition()','EXECUTE')=false)),
(95, 'custodian_demo_2 / tf_validate_return_record()', (has_function_privilege('custodian_demo_2','equiptrack.tf_validate_return_record()','EXECUTE')=false)),
(96, 'borrower_demo database and schema access', (has_database_privilege('borrower_demo',current_database(),'CONNECT') AND NOT has_database_privilege('borrower_demo',current_database(),'TEMP') AND NOT has_database_privilege('borrower_demo',current_database(),'CREATE') AND has_schema_privilege('borrower_demo','equiptrack','USAGE') AND NOT has_schema_privilege('borrower_demo','equiptrack','CREATE') AND NOT has_schema_privilege('borrower_demo','public','CREATE'))),
(97, 'borrower_demo / departments ACL', (has_table_privilege('borrower_demo','equiptrack.departments','SELECT')=false AND has_table_privilege('borrower_demo','equiptrack.departments','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.departments','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.departments','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.departments','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.departments','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.departments','REFERENCES')=false)),
(98, 'borrower_demo / borrowers ACL', (has_table_privilege('borrower_demo','equiptrack.borrowers','SELECT')=true AND has_table_privilege('borrower_demo','equiptrack.borrowers','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.borrowers','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrowers','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.borrowers','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrowers','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.borrowers','REFERENCES')=false)),
(99, 'borrower_demo / custodians ACL', (has_table_privilege('borrower_demo','equiptrack.custodians','SELECT')=false AND has_table_privilege('borrower_demo','equiptrack.custodians','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.custodians','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.custodians','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.custodians','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.custodians','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.custodians','REFERENCES')=false)),
(100, 'borrower_demo / categories ACL', (has_table_privilege('borrower_demo','equiptrack.categories','SELECT')=false AND has_table_privilege('borrower_demo','equiptrack.categories','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.categories','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.categories','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.categories','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.categories','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.categories','REFERENCES')=false)),
(101, 'borrower_demo / equipment ACL', (has_table_privilege('borrower_demo','equiptrack.equipment','SELECT')=false AND has_table_privilege('borrower_demo','equiptrack.equipment','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.equipment','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.equipment','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.equipment','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.equipment','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.equipment','REFERENCES')=false)),
(102, 'borrower_demo / borrow_requests ACL', (has_table_privilege('borrower_demo','equiptrack.borrow_requests','SELECT')=true AND has_table_privilege('borrower_demo','equiptrack.borrow_requests','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_requests','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_requests','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_requests','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_requests','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_requests','REFERENCES')=false)),
(103, 'borrower_demo / borrow_items ACL', (has_table_privilege('borrower_demo','equiptrack.borrow_items','SELECT')=true AND has_table_privilege('borrower_demo','equiptrack.borrow_items','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_items','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_items','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_items','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_items','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.borrow_items','REFERENCES')=false)),
(104, 'borrower_demo / return_records ACL', (has_table_privilege('borrower_demo','equiptrack.return_records','SELECT')=true AND has_table_privilege('borrower_demo','equiptrack.return_records','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.return_records','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.return_records','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.return_records','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.return_records','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.return_records','REFERENCES')=false)),
(105, 'borrower_demo / borrower_accounts ACL', (has_table_privilege('borrower_demo','equiptrack.borrower_accounts','SELECT')=false AND has_table_privilege('borrower_demo','equiptrack.borrower_accounts','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.borrower_accounts','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrower_accounts','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.borrower_accounts','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.borrower_accounts','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.borrower_accounts','REFERENCES')=false)),
(106, 'borrower_demo / v_available_equipment ACL', (has_table_privilege('borrower_demo','equiptrack.v_available_equipment','SELECT')=true AND has_table_privilege('borrower_demo','equiptrack.v_available_equipment','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.v_available_equipment','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.v_available_equipment','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.v_available_equipment','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.v_available_equipment','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.v_available_equipment','REFERENCES')=false)),
(107, 'borrower_demo / v_active_borrowings ACL', (has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','SELECT')=false AND has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','INSERT')=false AND has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','UPDATE')=false AND has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','DELETE')=false AND has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','TRUNCATE')=false AND has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','TRIGGER')=false AND has_table_privilege('borrower_demo','equiptrack.v_active_borrowings','REFERENCES')=false)),
(108, 'borrower_demo / fn_borrowing_duration(timestamptz,timestamptz)', (has_function_privilege('borrower_demo','equiptrack.fn_borrowing_duration(timestamptz,timestamptz)','EXECUTE')=false)),
(109, 'borrower_demo / fn_current_borrower_id()', (has_function_privilege('borrower_demo','equiptrack.fn_current_borrower_id()','EXECUTE')=true)),
(110, 'borrower_demo / fn_current_custodian_id()', (has_function_privilege('borrower_demo','equiptrack.fn_current_custodian_id()','EXECUTE')=false)),
(111, 'borrower_demo / fn_overdue_days(timestamptz,timestamptz)', (has_function_privilege('borrower_demo','equiptrack.fn_overdue_days(timestamptz,timestamptz)','EXECUTE')=false)),
(112, 'borrower_demo / sp_release_equipment(bigint)', (has_function_privilege('borrower_demo','equiptrack.sp_release_equipment(bigint)','EXECUTE')=false)),
(113, 'borrower_demo / sp_return_equipment(bigint,jsonb)', (has_function_privilege('borrower_demo','equiptrack.sp_return_equipment(bigint,jsonb)','EXECUTE')=false)),
(114, 'borrower_demo / sp_review_request(bigint,text,text)', (has_function_privilege('borrower_demo','equiptrack.sp_review_request(bigint,text,text)','EXECUTE')=false)),
(115, 'borrower_demo / sp_submit_request(text,timestamptz,bigint[])', (has_function_privilege('borrower_demo','equiptrack.sp_submit_request(text,timestamptz,bigint[])','EXECUTE')=true)),
(116, 'borrower_demo / tf_distinct_login()', (has_function_privilege('borrower_demo','equiptrack.tf_distinct_login()','EXECUTE')=false)),
(117, 'borrower_demo / tf_validate_request_transition()', (has_function_privilege('borrower_demo','equiptrack.tf_validate_request_transition()','EXECUTE')=false)),
(118, 'borrower_demo / tf_validate_return_record()', (has_function_privilege('borrower_demo','equiptrack.tf_validate_return_record()','EXECUTE')=false)),
(119, 'borrower_demo_2 database and schema access', (has_database_privilege('borrower_demo_2',current_database(),'CONNECT') AND NOT has_database_privilege('borrower_demo_2',current_database(),'TEMP') AND NOT has_database_privilege('borrower_demo_2',current_database(),'CREATE') AND has_schema_privilege('borrower_demo_2','equiptrack','USAGE') AND NOT has_schema_privilege('borrower_demo_2','equiptrack','CREATE') AND NOT has_schema_privilege('borrower_demo_2','public','CREATE'))),
(120, 'borrower_demo_2 / departments ACL', (has_table_privilege('borrower_demo_2','equiptrack.departments','SELECT')=false AND has_table_privilege('borrower_demo_2','equiptrack.departments','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.departments','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.departments','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.departments','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.departments','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.departments','REFERENCES')=false)),
(121, 'borrower_demo_2 / borrowers ACL', (has_table_privilege('borrower_demo_2','equiptrack.borrowers','SELECT')=true AND has_table_privilege('borrower_demo_2','equiptrack.borrowers','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrowers','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrowers','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrowers','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrowers','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrowers','REFERENCES')=false)),
(122, 'borrower_demo_2 / custodians ACL', (has_table_privilege('borrower_demo_2','equiptrack.custodians','SELECT')=false AND has_table_privilege('borrower_demo_2','equiptrack.custodians','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.custodians','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.custodians','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.custodians','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.custodians','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.custodians','REFERENCES')=false)),
(123, 'borrower_demo_2 / categories ACL', (has_table_privilege('borrower_demo_2','equiptrack.categories','SELECT')=false AND has_table_privilege('borrower_demo_2','equiptrack.categories','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.categories','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.categories','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.categories','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.categories','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.categories','REFERENCES')=false)),
(124, 'borrower_demo_2 / equipment ACL', (has_table_privilege('borrower_demo_2','equiptrack.equipment','SELECT')=false AND has_table_privilege('borrower_demo_2','equiptrack.equipment','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.equipment','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.equipment','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.equipment','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.equipment','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.equipment','REFERENCES')=false)),
(125, 'borrower_demo_2 / borrow_requests ACL', (has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','SELECT')=true AND has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_requests','REFERENCES')=false)),
(126, 'borrower_demo_2 / borrow_items ACL', (has_table_privilege('borrower_demo_2','equiptrack.borrow_items','SELECT')=true AND has_table_privilege('borrower_demo_2','equiptrack.borrow_items','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_items','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_items','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_items','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_items','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrow_items','REFERENCES')=false)),
(127, 'borrower_demo_2 / return_records ACL', (has_table_privilege('borrower_demo_2','equiptrack.return_records','SELECT')=true AND has_table_privilege('borrower_demo_2','equiptrack.return_records','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.return_records','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.return_records','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.return_records','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.return_records','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.return_records','REFERENCES')=false)),
(128, 'borrower_demo_2 / borrower_accounts ACL', (has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','SELECT')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.borrower_accounts','REFERENCES')=false)),
(129, 'borrower_demo_2 / v_available_equipment ACL', (has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','SELECT')=true AND has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_available_equipment','REFERENCES')=false)),
(130, 'borrower_demo_2 / v_active_borrowings ACL', (has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','SELECT')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','INSERT')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','UPDATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','DELETE')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','TRUNCATE')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','TRIGGER')=false AND has_table_privilege('borrower_demo_2','equiptrack.v_active_borrowings','REFERENCES')=false)),
(131, 'borrower_demo_2 / fn_borrowing_duration(timestamptz,timestamptz)', (has_function_privilege('borrower_demo_2','equiptrack.fn_borrowing_duration(timestamptz,timestamptz)','EXECUTE')=false)),
(132, 'borrower_demo_2 / fn_current_borrower_id()', (has_function_privilege('borrower_demo_2','equiptrack.fn_current_borrower_id()','EXECUTE')=true)),
(133, 'borrower_demo_2 / fn_current_custodian_id()', (has_function_privilege('borrower_demo_2','equiptrack.fn_current_custodian_id()','EXECUTE')=false)),
(134, 'borrower_demo_2 / fn_overdue_days(timestamptz,timestamptz)', (has_function_privilege('borrower_demo_2','equiptrack.fn_overdue_days(timestamptz,timestamptz)','EXECUTE')=false)),
(135, 'borrower_demo_2 / sp_release_equipment(bigint)', (has_function_privilege('borrower_demo_2','equiptrack.sp_release_equipment(bigint)','EXECUTE')=false)),
(136, 'borrower_demo_2 / sp_return_equipment(bigint,jsonb)', (has_function_privilege('borrower_demo_2','equiptrack.sp_return_equipment(bigint,jsonb)','EXECUTE')=false)),
(137, 'borrower_demo_2 / sp_review_request(bigint,text,text)', (has_function_privilege('borrower_demo_2','equiptrack.sp_review_request(bigint,text,text)','EXECUTE')=false)),
(138, 'borrower_demo_2 / sp_submit_request(text,timestamptz,bigint[])', (has_function_privilege('borrower_demo_2','equiptrack.sp_submit_request(text,timestamptz,bigint[])','EXECUTE')=true)),
(139, 'borrower_demo_2 / tf_distinct_login()', (has_function_privilege('borrower_demo_2','equiptrack.tf_distinct_login()','EXECUTE')=false)),
(140, 'borrower_demo_2 / tf_validate_request_transition()', (has_function_privilege('borrower_demo_2','equiptrack.tf_validate_request_transition()','EXECUTE')=false)),
(141, 'borrower_demo_2 / tf_validate_return_record()', (has_function_privilege('borrower_demo_2','equiptrack.tf_validate_return_record()','EXECUTE')=false)),
(142, 'borrowers RLS', (EXISTS (SELECT 1 FROM pg_class WHERE oid='equiptrack.borrowers'::regclass AND relrowsecurity AND NOT relforcerowsecurity) AND (SELECT count(*) FROM pg_policies WHERE schemaname='equiptrack' AND tablename='borrowers')=3)),
(143, 'borrow_requests RLS', (EXISTS (SELECT 1 FROM pg_class WHERE oid='equiptrack.borrow_requests'::regclass AND relrowsecurity AND NOT relforcerowsecurity) AND (SELECT count(*) FROM pg_policies WHERE schemaname='equiptrack' AND tablename='borrow_requests')=2)),
(144, 'borrow_items RLS', (EXISTS (SELECT 1 FROM pg_class WHERE oid='equiptrack.borrow_items'::regclass AND relrowsecurity AND NOT relforcerowsecurity) AND (SELECT count(*) FROM pg_policies WHERE schemaname='equiptrack' AND tablename='borrow_items')=2)),
(145, 'return_records RLS', (EXISTS (SELECT 1 FROM pg_class WHERE oid='equiptrack.return_records'::regclass AND relrowsecurity AND NOT relforcerowsecurity) AND (SELECT count(*) FROM pg_policies WHERE schemaname='equiptrack' AND tablename='return_records')=2)),
(146, 'No PUBLIC routine execution', (NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace CROSS JOIN LATERAL aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) a WHERE n.nspname='equiptrack' AND a.grantee=0 AND a.privilege_type='EXECUTE'))),
(147, 'Four enabled triggers', ((SELECT count(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='equiptrack' AND NOT t.tgisinternal AND t.tgenabled='O')=4)),
(148, 'fn_current_borrower_id definition unchanged', (pg_get_functiondef('equiptrack.fn_current_borrower_id()'::regprocedure) = $baseline$CREATE OR REPLACE FUNCTION equiptrack.fn_current_borrower_id()
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'equiptrack', 'pg_temp'
AS $function$ SELECT b.borrower_id FROM equiptrack.borrower_accounts a
      JOIN equiptrack.borrowers b USING (borrower_id)
      WHERE a.db_username = session_user AND b.is_active
      AND NOT EXISTS (SELECT 1 FROM equiptrack.custodians WHERE db_username = session_user) $function$
$baseline$)),
(149, 'fn_current_custodian_id definition unchanged', (pg_get_functiondef('equiptrack.fn_current_custodian_id()'::regprocedure) = $baseline$CREATE OR REPLACE FUNCTION equiptrack.fn_current_custodian_id()
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'equiptrack', 'pg_temp'
AS $function$ SELECT custodian_id FROM equiptrack.custodians
      WHERE db_username = session_user AND is_active
      AND NOT EXISTS (SELECT 1 FROM equiptrack.borrower_accounts WHERE db_username = session_user) $function$
$baseline$)),
(150, 'sp_release_equipment definition unchanged', (pg_get_functiondef('equiptrack.sp_release_equipment(bigint)'::regprocedure) = $baseline$CREATE OR REPLACE PROCEDURE equiptrack.sp_release_equipment(IN p_request_id bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'equiptrack', 'pg_temp'
AS $procedure$
DECLARE
    v_custodian bigint := fn_current_custodian_id();
    v_req       borrow_requests%ROWTYPE;
    v_bad       text;
    v_count     integer;
BEGIN
    IF v_custodian IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active custodian', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    SELECT * INTO v_req FROM borrow_requests WHERE request_id = p_request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id USING ERRCODE = 'no_data_found';
    END IF;
    IF v_req.status <> 'approved' THEN
        RAISE EXCEPTION 'Request % is "%", only approved requests can be released', p_request_id, v_req.status
            USING ERRCODE = 'check_violation';
    END IF;
    IF v_req.due_at <= now() THEN
        RAISE EXCEPTION 'Request % cannot be released: its due date has already passed', p_request_id
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM borrow_items WHERE request_id = p_request_id) THEN
        RAISE EXCEPTION 'Request has no items' USING ERRCODE = 'check_violation';
    END IF;
    -- Lock every equipment unit of the request, in a fixed order.
    PERFORM 1
    FROM equipment e
    WHERE e.equipment_id IN (SELECT equipment_id FROM borrow_items WHERE request_id = p_request_id)
    ORDER BY e.equipment_id
    FOR UPDATE;

    -- Recheck availability after the locks are held.
    SELECT string_agg(e.asset_code || ' (' ||
             CASE WHEN e.service_status <> 'active' THEN 'service status ' || e.service_status
                  WHEN e.condition_status = 'damaged' THEN 'damaged'
                  ELSE 'already on loan' END || ')', ', ' ORDER BY e.asset_code)
      INTO v_bad
    FROM borrow_items bi
    JOIN equipment e ON e.equipment_id = bi.equipment_id
    WHERE bi.request_id = p_request_id
      AND (e.service_status <> 'active'
           OR e.condition_status = 'damaged'
           OR EXISTS (SELECT 1
                      FROM borrow_items o
                      JOIN borrow_requests orq ON orq.request_id = o.request_id
                      WHERE o.equipment_id = e.equipment_id
                        AND o.request_id <> p_request_id
                        AND orq.status = 'released'));
    IF v_bad IS NOT NULL THEN
        RAISE EXCEPTION 'Request % cannot be released. Unavailable: %', p_request_id, v_bad
            USING ERRCODE = 'check_violation';
    END IF;

    -- Snapshot the condition of each unit at release time.
    UPDATE borrow_items bi
       SET condition_at_release = e.condition_status
      FROM equipment e
     WHERE bi.request_id = p_request_id AND e.equipment_id = bi.equipment_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;

    UPDATE borrow_requests
       SET status = 'released', released_by = v_custodian, released_at = now()
     WHERE request_id = p_request_id;

    RAISE NOTICE 'Request % released: % item(s)', p_request_id, v_count;
END
$procedure$
$baseline$)),
(151, 'sp_return_equipment definition unchanged', (pg_get_functiondef('equiptrack.sp_return_equipment(bigint,jsonb)'::regprocedure) = $baseline$CREATE OR REPLACE PROCEDURE equiptrack.sp_return_equipment(IN p_request_id bigint, IN p_inspections jsonb)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'equiptrack', 'pg_temp'
AS $procedure$
DECLARE
    v_custodian bigint := fn_current_custodian_id();
    v_req       borrow_requests%ROWTYPE;
    v_expected  bigint[];
    v_given     bigint[];
    v_count     integer;
BEGIN
    IF v_custodian IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active custodian', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    SELECT * INTO v_req FROM borrow_requests WHERE request_id = p_request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id USING ERRCODE = 'no_data_found';
    END IF;
    IF v_req.status <> 'released' THEN
        RAISE EXCEPTION 'Request % is "%", only released requests can be returned', p_request_id, v_req.status
            USING ERRCODE = 'check_violation';
    END IF;

    IF p_inspections IS NULL OR jsonb_typeof(p_inspections) <> 'array' OR jsonb_array_length(p_inspections) = 0 THEN
        RAISE EXCEPTION 'Inspections must be a non-empty JSON array' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_array_elements(p_inspections) j
               WHERE jsonb_typeof(j) <> 'object'
                  OR NOT (j ? 'borrow_item_id') OR NOT (j ? 'condition_at_return')
                  OR jsonb_typeof(j -> 'borrow_item_id') <> 'number'
                  OR jsonb_typeof(j -> 'condition_at_return') <> 'string') THEN
        RAISE EXCEPTION 'Each inspection needs a numeric borrow_item_id and a text condition_at_return'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF EXISTS (SELECT 1 FROM jsonb_array_elements(p_inspections) j
               WHERE j ->> 'condition_at_return' NOT IN ('good', 'fair', 'damaged')) THEN
        RAISE EXCEPTION 'condition_at_return must be good, fair or damaged' USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Every item must be inspected exactly once: compare sorted id lists.
    SELECT array_agg(borrow_item_id ORDER BY borrow_item_id) INTO v_expected
    FROM borrow_items WHERE request_id = p_request_id;
    SELECT array_agg((j ->> 'borrow_item_id')::bigint ORDER BY (j ->> 'borrow_item_id')::bigint) INTO v_given
    FROM jsonb_array_elements(p_inspections) j;
    IF v_given IS DISTINCT FROM v_expected THEN
        RAISE EXCEPTION 'Inspections must list each item of request % exactly once. Expected item ids: %',
            p_request_id, v_expected USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Lock the units, then write everything.
    PERFORM 1 FROM equipment
    WHERE equipment_id IN (SELECT equipment_id FROM borrow_items WHERE request_id = p_request_id)
    ORDER BY equipment_id FOR UPDATE;

    INSERT INTO return_records (borrow_item_id, received_by, returned_at, condition_at_return, remarks)
    SELECT (j ->> 'borrow_item_id')::bigint, v_custodian, now(),
           j ->> 'condition_at_return', NULLIF(btrim(j ->> 'remarks'), '')
    FROM jsonb_array_elements(p_inspections) j;
    GET DIAGNOSTICS v_count = ROW_COUNT;

    UPDATE equipment e
       SET condition_status = (j ->> 'condition_at_return')
      FROM jsonb_array_elements(p_inspections) j
      JOIN borrow_items bi ON bi.borrow_item_id = (j ->> 'borrow_item_id')::bigint
     WHERE e.equipment_id = bi.equipment_id;

    UPDATE borrow_requests SET status = 'returned', completed_at = now()
     WHERE request_id = p_request_id;

    RAISE NOTICE 'Request % returned: % item(s) inspected', p_request_id, v_count;
END
$procedure$
$baseline$)),
(152, 'sp_review_request definition unchanged', (pg_get_functiondef('equiptrack.sp_review_request(bigint,text,text)'::regprocedure) = $baseline$CREATE OR REPLACE PROCEDURE equiptrack.sp_review_request(IN p_request_id bigint, IN p_decision text, IN p_rejection_reason text DEFAULT NULL::text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'equiptrack', 'pg_temp'
AS $procedure$
DECLARE
    v_custodian bigint := fn_current_custodian_id();
    v_req       borrow_requests%ROWTYPE;
BEGIN
    IF v_custodian IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active custodian', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF p_decision IS NULL OR lower(p_decision) NOT IN ('approve', 'reject') THEN
        RAISE EXCEPTION 'Decision must be ''approve'' or ''reject''' USING ERRCODE = 'invalid_parameter_value';
    END IF;

    SELECT * INTO v_req FROM borrow_requests WHERE request_id = p_request_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request % does not exist', p_request_id USING ERRCODE = 'no_data_found';
    END IF;
    IF v_req.status <> 'pending' THEN
        RAISE EXCEPTION 'Request % is "%", only pending requests can be reviewed', p_request_id, v_req.status
            USING ERRCODE = 'check_violation';
    END IF;

    IF lower(p_decision) = 'approve' THEN
        IF v_req.due_at <= now() THEN
            RAISE EXCEPTION 'Request % cannot be approved: its due date has passed', p_request_id
                USING ERRCODE = 'check_violation';
        END IF;
        UPDATE borrow_requests
           SET status = 'approved', reviewed_by = v_custodian, reviewed_at = now()
         WHERE request_id = p_request_id;
    ELSE
        IF p_rejection_reason IS NULL OR p_rejection_reason !~ '\S' THEN
            RAISE EXCEPTION 'A rejection reason is required' USING ERRCODE = 'invalid_parameter_value';
        END IF;
        UPDATE borrow_requests
           SET status = 'rejected', reviewed_by = v_custodian, reviewed_at = now(),
               rejection_reason = p_rejection_reason
         WHERE request_id = p_request_id;
    END IF;
END
$procedure$
$baseline$)),
(153, 'sp_submit_request definition unchanged', (pg_get_functiondef('equiptrack.sp_submit_request(text,timestamptz,bigint[])'::regprocedure) = $baseline$CREATE OR REPLACE PROCEDURE equiptrack.sp_submit_request(IN p_purpose text, IN p_due_at timestamp with time zone, IN p_equipment_ids bigint[])
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'equiptrack', 'pg_temp'
AS $procedure$
DECLARE
    v_borrower bigint := fn_current_borrower_id();
    v_request  bigint;
BEGIN
    IF v_borrower IS NULL THEN
        RAISE EXCEPTION 'Login "%" is not mapped to an active borrower', session_user
            USING ERRCODE = 'insufficient_privilege';
    END IF;
    IF p_purpose IS NULL OR p_purpose !~ '\S' THEN
        RAISE EXCEPTION 'A purpose is required' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF p_due_at IS NULL OR p_due_at <= now() THEN
        RAISE EXCEPTION 'The due date must be in the future' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF p_equipment_ids IS NULL OR cardinality(p_equipment_ids) = 0 THEN
        RAISE EXCEPTION 'A request needs at least one equipment item' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF array_position(p_equipment_ids, NULL) IS NOT NULL
       OR (SELECT count(DISTINCT x) FROM unnest(p_equipment_ids) x) <> cardinality(p_equipment_ids) THEN
        RAISE EXCEPTION 'The equipment list has empty or duplicate entries' USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF EXISTS (SELECT 1 FROM unnest(p_equipment_ids) x
               WHERE NOT EXISTS (SELECT 1 FROM equipment e WHERE e.equipment_id = x)) THEN
        RAISE EXCEPTION 'The equipment list contains an unknown equipment id' USING ERRCODE = 'foreign_key_violation';
    END IF;

    INSERT INTO borrow_requests (borrower_id, purpose, due_at)
    VALUES (v_borrower, p_purpose, p_due_at)
    RETURNING request_id INTO v_request;

    INSERT INTO borrow_items (request_id, equipment_id)
    SELECT v_request, x FROM unnest(p_equipment_ids) x;

    RAISE NOTICE 'Request % submitted with % item(s)', v_request, cardinality(p_equipment_ids);
END
$procedure$
$baseline$)),
(154, 'v_active_borrowings definition unchanged', (pg_get_viewdef('equiptrack.v_active_borrowings'::regclass,true) = $baseline$ SELECT br.request_id,
    br.borrower_id,
    b.borrower_number,
    concat(b.first_name, ' ', b.last_name) AS borrower_name,
    d.department_name,
    bi.borrow_item_id,
    e.equipment_id,
    e.asset_code,
    e.equipment_name,
    br.released_at,
    br.due_at,
        CASE
            WHEN (br.due_at AT TIME ZONE 'Asia/Manila'::text)::date < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila'::text)::date THEN (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila'::text)::date - (br.due_at AT TIME ZONE 'Asia/Manila'::text)::date
            ELSE 0
        END AS overdue_days,
        CASE
            WHEN (br.due_at AT TIME ZONE 'Asia/Manila'::text)::date < (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Manila'::text)::date THEN 'overdue'::text
            ELSE 'not overdue'::text
        END AS overdue_status
   FROM equiptrack.borrow_requests br
     JOIN equiptrack.borrowers b ON b.borrower_id = br.borrower_id
     JOIN equiptrack.departments d ON d.department_id = b.department_id
     JOIN equiptrack.borrow_items bi ON bi.request_id = br.request_id
     JOIN equiptrack.equipment e ON e.equipment_id = bi.equipment_id
     LEFT JOIN equiptrack.return_records rr ON rr.borrow_item_id = bi.borrow_item_id
  WHERE br.status::text = 'released'::text AND rr.return_id IS NULL;$baseline$ AND EXISTS (SELECT 1 FROM pg_class WHERE oid='equiptrack.v_active_borrowings'::regclass AND reloptions IS NULL AND pg_get_userbyid(relowner)='postgres'))),
(155, 'v_available_equipment definition unchanged', (pg_get_viewdef('equiptrack.v_available_equipment'::regclass,true) = $baseline$ SELECT e.equipment_id,
    e.asset_code,
    e.equipment_name,
    e.category_id,
    c.category_name,
    e.condition_status,
    e.service_status,
    e.description
   FROM equiptrack.equipment e
     JOIN equiptrack.categories c ON c.category_id = e.category_id
  WHERE e.service_status::text = 'active'::text AND e.condition_status::text <> 'damaged'::text AND NOT (EXISTS ( SELECT 1
           FROM equiptrack.borrow_items bi
             JOIN equiptrack.borrow_requests br ON br.request_id = bi.request_id
             LEFT JOIN equiptrack.return_records rr ON rr.borrow_item_id = bi.borrow_item_id
          WHERE bi.equipment_id = e.equipment_id AND br.status::text = 'released'::text AND rr.return_id IS NULL));$baseline$ AND EXISTS (SELECT 1 FROM pg_class WHERE oid='equiptrack.v_available_equipment'::regclass AND reloptions IS NULL AND pg_get_userbyid(relowner)='postgres'))),
(156, 'Two required indexes', ((SELECT count(*) FROM pg_indexes WHERE schemaname='equiptrack' AND indexname IN ('idx_requests_status_due','idx_equipment_category'))=2)),
(157, 'Five original active mappings', ((SELECT count(*) FROM equiptrack.borrower_accounts a JOIN equiptrack.borrowers b USING(borrower_id) WHERE b.is_active AND (a.db_username::text,a.borrower_id) IN (('borrower_demo',1),('borrower_demo_2',2)))=2 AND (SELECT count(*) FROM equiptrack.custodians WHERE is_active AND (db_username::text,custodian_id) IN (('custodian_demo',1),('admin_demo',2),('custodian_demo_2',3)))=3))
), results AS (SELECT id,test,CASE WHEN passed IS TRUE THEN 'PASS' ELSE 'FAIL' END AS result FROM checks)
SELECT * FROM results UNION ALL SELECT 999,'SUMMARY',count(*) FILTER (WHERE result='PASS')::text || '/' || count(*)::text FROM results ORDER BY id;
-- Export result before running ROLLBACK separately if pgAdmin hides it.
ROLLBACK;
