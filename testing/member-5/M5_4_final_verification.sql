-- ============================================================
-- EquipTrack | Member 5
-- M5.4 - Final Security Verification
-- Database: equiptrack_team
-- Read-only verification
-- ============================================================

BEGIN TRANSACTION READ ONLY;

WITH checks AS (

    SELECT 1 AS id,
           'Correct database' AS test,
           current_database() = 'equiptrack_team' AS passed

    UNION ALL

    SELECT 2, 'Correct timezone',
           current_setting('TimeZone') = 'Asia/Manila'

    UNION ALL

    SELECT 3, 'Nine core tables',
           COUNT(*) = 9
    FROM information_schema.tables
    WHERE table_schema = 'equiptrack'
      AND table_type = 'BASE TABLE'

    UNION ALL

    SELECT 4, 'Departments: 4 records',
           COUNT(*) = 4
    FROM equiptrack.departments

    UNION ALL

    SELECT 5, 'Borrowers: 12 records',
           COUNT(*) = 12
    FROM equiptrack.borrowers

    UNION ALL

    SELECT 6, 'Custodians: 3 records',
           COUNT(*) = 3
    FROM equiptrack.custodians

    UNION ALL

    SELECT 7, 'Categories: 5 records',
           COUNT(*) = 5
    FROM equiptrack.categories

    UNION ALL

    SELECT 8, 'Equipment: 25 records',
           COUNT(*) = 25
    FROM equiptrack.equipment

    UNION ALL

    SELECT 9, 'Borrow requests: 20 records',
           COUNT(*) = 20
    FROM equiptrack.borrow_requests

    UNION ALL

    SELECT 10, 'Borrow items: 40 records',
           COUNT(*) = 40
    FROM equiptrack.borrow_items

    UNION ALL

    SELECT 11, 'Return records: 20 records',
           COUNT(*) = 20
    FROM equiptrack.return_records

    UNION ALL

    SELECT 12, 'Borrower accounts: 2 records',
           COUNT(*) = 2
    FROM equiptrack.borrower_accounts

    UNION ALL

    SELECT 13, 'Three NOLOGIN group roles',
           COUNT(*) = 3
    FROM pg_roles
    WHERE rolname IN (
        'equip_admin',
        'equip_custodian',
        'equip_borrower'
    )
    AND NOT rolcanlogin

    UNION ALL

    SELECT 14, 'Five application login users',
           COUNT(*) = 5
    FROM pg_roles
    WHERE rolname IN (
        'admin_demo',
        'custodian_demo',
        'custodian_demo_2',
        'borrower_demo',
        'borrower_demo_2'
    )
    AND rolcanlogin

    UNION ALL

    SELECT 15, 'Eight roles without elevated privileges',
           COUNT(*) = 8
    FROM pg_roles
    WHERE rolname IN (
        'equip_admin',
        'equip_custodian',
        'equip_borrower',
        'admin_demo',
        'custodian_demo',
        'custodian_demo_2',
        'borrower_demo',
        'borrower_demo_2'
    )
    AND NOT rolsuper
    AND NOT rolcreaterole
    AND NOT rolcreatedb
    AND NOT rolreplication
    AND NOT rolbypassrls

    UNION ALL

    SELECT 16, 'Five correct inherited memberships',
           COUNT(*) = 5
    FROM pg_auth_members a
    JOIN pg_roles g ON g.oid = a.roleid
    JOIN pg_roles m ON m.oid = a.member
    WHERE (g.rolname::text, m.rolname::text) IN (
        ('equip_admin', 'admin_demo'),
        ('equip_custodian', 'custodian_demo'),
        ('equip_custodian', 'custodian_demo_2'),
        ('equip_borrower', 'borrower_demo'),
        ('equip_borrower', 'borrower_demo_2')
    )
    AND a.inherit_option
    AND NOT a.admin_option

    UNION ALL

    SELECT 17, 'Four required RLS-enabled tables',
           COUNT(*) = 4
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND c.relname IN (
          'borrowers',
          'borrow_requests',
          'borrow_items',
          'return_records'
      )
      AND c.relrowsecurity

    UNION ALL

    SELECT 18, 'Nine installed RLS policies',
           COUNT(*) = 9
    FROM pg_policies
    WHERE schemaname = 'equiptrack'

    UNION ALL

    SELECT 19, 'Four stored procedures retained',
           COUNT(*) = 4
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'equiptrack'
      AND p.prokind = 'p'
      AND p.proname IN (
          'sp_submit_request',
          'sp_review_request',
          'sp_release_equipment',
          'sp_return_equipment'
      )

    UNION ALL

    SELECT 20, 'Four calculation and identity functions',
           COUNT(*) = 4
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'equiptrack'
      AND p.prokind = 'f'
      AND p.proname IN (
          'fn_overdue_days',
          'fn_borrowing_duration',
          'fn_current_borrower_id',
          'fn_current_custodian_id'
      )

    UNION ALL

    SELECT 21, 'Four enabled business triggers',
           COUNT(*) = 4
    FROM pg_trigger t
    JOIN pg_class c ON c.oid = t.tgrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND NOT t.tgisinternal
      AND t.tgenabled IN ('O', 'A')

    UNION ALL

    SELECT 22, 'Two required views retained',
           COUNT(*) = 2
    FROM pg_views
    WHERE schemaname = 'equiptrack'
      AND viewname IN (
          'v_available_equipment',
          'v_active_borrowings'
      )

    UNION ALL

    SELECT 23, 'Two performance indexes retained',
           COUNT(*) = 2
    FROM pg_indexes
    WHERE schemaname = 'equiptrack'
      AND indexname IN (
          'idx_requests_status_due',
          'idx_equipment_category'
      )

    UNION ALL

    SELECT 24, 'No PUBLIC routine execution',
           COUNT(*) = 0
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    CROSS JOIN LATERAL aclexplode(
        COALESCE(
            p.proacl,
            acldefault('f', p.proowner)
        )
    ) a
    WHERE n.nspname = 'equiptrack'
      AND a.grantee = 0
      AND a.privilege_type = 'EXECUTE'

    UNION ALL

    SELECT 25, 'Borrowers cannot read staff view',
           NOT has_table_privilege(
               'borrower_demo',
               'equiptrack.v_active_borrowings',
               'SELECT'
           )
           AND NOT has_table_privilege(
               'borrower_demo_2',
               'equiptrack.v_active_borrowings',
               'SELECT'
           )

    UNION ALL

    SELECT 26, 'Both borrowers can read availability view',
           has_table_privilege(
               'borrower_demo',
               'equiptrack.v_available_equipment',
               'SELECT'
           )
           AND has_table_privilege(
               'borrower_demo_2',
               'equiptrack.v_available_equipment',
               'SELECT'
           )

    UNION ALL

    SELECT 27, 'No direct lifecycle writes by application users',
           NOT EXISTS (
               SELECT 1
               FROM pg_roles r
               CROSS JOIN pg_class c
               JOIN pg_namespace n
                   ON n.oid = c.relnamespace
               WHERE r.rolname IN (
                   'admin_demo',
                   'custodian_demo',
                   'custodian_demo_2',
                   'borrower_demo',
                   'borrower_demo_2'
               )
               AND n.nspname = 'equiptrack'
               AND c.relname IN (
                   'borrow_requests',
                   'borrow_items',
                   'return_records'
               )
               AND (
                   has_table_privilege(r.oid, c.oid, 'INSERT')
                   OR has_table_privilege(r.oid, c.oid, 'UPDATE')
                   OR has_table_privilege(r.oid, c.oid, 'DELETE')
                   OR has_table_privilege(r.oid, c.oid, 'TRUNCATE')
               )
           )

    UNION ALL

    SELECT 28, 'No application schema creation privileges',
           NOT EXISTS (
               SELECT 1
               FROM pg_roles
               WHERE rolname IN (
                   'admin_demo',
                   'custodian_demo',
                   'custodian_demo_2',
                   'borrower_demo',
                   'borrower_demo_2'
               )
               AND has_schema_privilege(
                   oid, 'equiptrack', 'CREATE'
               )
           )

    UNION ALL

    SELECT 29, 'No overlapping actor identities',
           COUNT(*) = 0
    FROM equiptrack.custodians c
    JOIN equiptrack.borrower_accounts b
        ON c.db_username = b.db_username

    UNION ALL

    SELECT 30, 'Five original active identity mappings',
           (
               SELECT COUNT(*)
               FROM equiptrack.borrower_accounts a
               JOIN equiptrack.borrowers b USING (borrower_id)
               WHERE b.is_active
                 AND (a.db_username::text, a.borrower_id) IN (
                     ('borrower_demo', 1),
                     ('borrower_demo_2', 2)
                 )
           ) = 2
           AND
           (
               SELECT COUNT(*)
               FROM equiptrack.custodians
               WHERE is_active
                 AND (db_username::text, custodian_id) IN (
                     ('custodian_demo', 1),
                     ('admin_demo', 2),
                     ('custodian_demo_2', 3)
                 )
           ) = 3

    UNION ALL

    SELECT 31, 'No known temporary testing roles',
           COUNT(*) = 0
    FROM pg_roles
    WHERE rolname LIKE 'm4test%'
       OR rolname LIKE 'm4txlab%'
       OR rolname LIKE 'm5test%'

    UNION ALL

    SELECT 32, 'No known disposable testing databases',
           COUNT(*) = 0
    FROM pg_database
    WHERE datname IN (
        'equiptrack_txlab',
        'equiptrack_m5test'
    )

    UNION ALL

    SELECT 33, 'Total official records: 131',
           (
               (SELECT COUNT(*) FROM equiptrack.departments) +
               (SELECT COUNT(*) FROM equiptrack.borrowers) +
               (SELECT COUNT(*) FROM equiptrack.custodians) +
               (SELECT COUNT(*) FROM equiptrack.categories) +
               (SELECT COUNT(*) FROM equiptrack.equipment) +
               (SELECT COUNT(*) FROM equiptrack.borrow_requests) +
               (SELECT COUNT(*) FROM equiptrack.borrow_items) +
               (SELECT COUNT(*) FROM equiptrack.return_records) +
               (SELECT COUNT(*) FROM equiptrack.borrower_accounts)
           ) = 131

), results AS (
    SELECT id,
           test,
           CASE WHEN passed IS TRUE
                THEN 'PASS'
                ELSE 'FAIL'
           END AS result
    FROM checks
)

SELECT * FROM results

UNION ALL

SELECT 999,
       'FINAL VERIFICATION SUMMARY',
       COUNT(*) FILTER (WHERE result = 'PASS')::text
       || '/' || COUNT(*)::text
FROM results

ORDER BY id;

-- Export the results before executing ROLLBACK separately
-- if pgAdmin hides the result grid.

ROLLBACK;