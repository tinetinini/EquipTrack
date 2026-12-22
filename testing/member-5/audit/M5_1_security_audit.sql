-- ============================================================
-- EquipTrack | Member 5
-- M5.1 - Consolidated Security and RBAC Audit
-- Database: equiptrack_team
-- Schema: equiptrack v1.0
-- READ-ONLY AUDIT
-- ============================================================

BEGIN TRANSACTION READ ONLY;

DO $$
BEGIN
    IF current_database() <> 'equiptrack_team' THEN
        RAISE EXCEPTION
            'Wrong database. Connect to equiptrack_team.';
    END IF;
END;
$$;

WITH audit AS (

    -- ========================================================
    -- A. ENVIRONMENT
    -- ========================================================

    SELECT
        'A01' AS audit_id,
        'Database environment' AS component,
        jsonb_build_object(
            'database', current_database(),
            'session_user', session_user,
            'current_user', current_user,
            'version', current_setting('server_version'),
            'timezone', current_setting('TimeZone')
        ) AS findings

    UNION ALL

    SELECT
        'A02',
        'Database and schema ownership',
        jsonb_build_object(
            'database_owner', pg_get_userbyid(d.datdba),
            'database_acl', d.datacl,
            'schema_owner', pg_get_userbyid(n.nspowner),
            'schema_acl', n.nspacl
        )
    FROM pg_database d
    CROSS JOIN pg_namespace n
    WHERE d.datname = current_database()
      AND n.nspname = 'equiptrack'

    UNION ALL

    SELECT
        'A03',
        'Sample record counts',
        jsonb_build_object(
            'departments',
                (SELECT COUNT(*) FROM equiptrack.departments),
            'borrowers',
                (SELECT COUNT(*) FROM equiptrack.borrowers),
            'custodians',
                (SELECT COUNT(*) FROM equiptrack.custodians),
            'categories',
                (SELECT COUNT(*) FROM equiptrack.categories),
            'equipment',
                (SELECT COUNT(*) FROM equiptrack.equipment),
            'borrow_requests',
                (SELECT COUNT(*) FROM equiptrack.borrow_requests),
            'borrow_items',
                (SELECT COUNT(*) FROM equiptrack.borrow_items),
            'return_records',
                (SELECT COUNT(*) FROM equiptrack.return_records),
            'borrower_accounts',
                (SELECT COUNT(*) FROM equiptrack.borrower_accounts),
            'total',
                (SELECT COUNT(*) FROM equiptrack.departments) +
                (SELECT COUNT(*) FROM equiptrack.borrowers) +
                (SELECT COUNT(*) FROM equiptrack.custodians) +
                (SELECT COUNT(*) FROM equiptrack.categories) +
                (SELECT COUNT(*) FROM equiptrack.equipment) +
                (SELECT COUNT(*) FROM equiptrack.borrow_requests) +
                (SELECT COUNT(*) FROM equiptrack.borrow_items) +
                (SELECT COUNT(*) FROM equiptrack.return_records) +
                (SELECT COUNT(*) FROM equiptrack.borrower_accounts)
        )

    -- ========================================================
    -- B. ROLES AND MEMBERSHIP
    -- ========================================================

    UNION ALL

    SELECT
        'B01',
        'Expected application roles and logins',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'role', e.role_name,
                'exists', r.oid IS NOT NULL,
                'can_login', r.rolcanlogin,
                'superuser', r.rolsuper,
                'create_database', r.rolcreatedb,
                'create_role', r.rolcreaterole,
                'inherit', r.rolinherit,
                'bypass_rls', r.rolbypassrls,
                'replication', r.rolreplication
            ) ORDER BY e.role_name
        ), '[]'::jsonb)
    FROM (
        VALUES
            ('equip_admin'),
            ('equip_custodian'),
            ('equip_borrower'),
            ('admin_demo'),
            ('custodian_demo'),
            ('borrower_demo'),
            ('borrower_demo_2')
    ) AS e(role_name)
    LEFT JOIN pg_roles r
        ON r.rolname = e.role_name

    UNION ALL

    SELECT
        'B02',
        'Existing role memberships',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'group_role', g.rolname,
                'member', m.rolname,
                'admin_option', a.admin_option,
                'inherit_option', a.inherit_option,
                'set_option', a.set_option
            )
        ), '[]'::jsonb)
    FROM pg_auth_members a
    JOIN pg_roles g ON g.oid = a.roleid
    JOIN pg_roles m ON m.oid = a.member
    WHERE g.rolname IN (
        'equip_admin',
        'equip_custodian',
        'equip_borrower'
    )
    OR m.rolname IN (
        'equip_admin',
        'equip_custodian',
        'equip_borrower',
        'admin_demo',
        'custodian_demo',
        'borrower_demo',
        'borrower_demo_2'
    )

    UNION ALL

    SELECT
        'B03',
        'Temporary testing roles',
        COALESCE(jsonb_agg(rolname), '[]'::jsonb)
    FROM pg_roles
    WHERE rolname LIKE 'm4test%'
       OR rolname LIKE 'm4txlab%'

    -- ========================================================
    -- C. IDENTITY MAPPINGS
    -- ========================================================

    UNION ALL

    SELECT
        'C01',
        'Borrower login mappings',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'username', ba.db_username,
                'borrower_id', ba.borrower_id,
                'borrower_number', b.borrower_number,
                'active', b.is_active,
                'postgres_role_exists', r.oid IS NOT NULL,
                'can_login', r.rolcanlogin
            ) ORDER BY ba.db_username
        ), '[]'::jsonb)
    FROM equiptrack.borrower_accounts ba
    JOIN equiptrack.borrowers b
        ON b.borrower_id = ba.borrower_id
    LEFT JOIN pg_roles r
        ON r.rolname = ba.db_username

    UNION ALL

    SELECT
        'C02',
        'Custodian login mappings',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'custodian_id', c.custodian_id,
                'employee_number', c.employee_number,
                'username', c.db_username,
                'active', c.is_active,
                'postgres_role_exists', r.oid IS NOT NULL,
                'can_login', r.rolcanlogin
            ) ORDER BY c.custodian_id
        ), '[]'::jsonb)
    FROM equiptrack.custodians c
    LEFT JOIN pg_roles r
        ON r.rolname = c.db_username

    UNION ALL

    SELECT
        'C03',
        'Overlapping actor identities',
        jsonb_build_object('count', COUNT(*))
    FROM equiptrack.custodians c
    JOIN equiptrack.borrower_accounts ba
        ON c.db_username = ba.db_username

    -- ========================================================
    -- D. TABLE AND SCHEMA PRIVILEGES
    -- ========================================================

    UNION ALL

    SELECT
        'D01',
        'Table and view ownership and ACL',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'object', c.relname,
                'type', c.relkind,
                'owner', pg_get_userbyid(c.relowner),
                'acl', c.relacl
            ) ORDER BY c.relname
        ), '[]'::jsonb)
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND c.relkind IN ('r', 'p', 'v', 'S')

    UNION ALL

    SELECT
        'D02',
        'Explicit and default PUBLIC object privileges',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'object', c.relname,
                'privilege', a.privilege_type,
                'grantable', a.is_grantable
            )
        ), '[]'::jsonb)
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    CROSS JOIN LATERAL aclexplode(
        COALESCE(
            c.relacl,
            acldefault(
                CASE WHEN c.relkind = 'S'
                     THEN 's'::"char"
                     ELSE 'r'::"char"
                END,
                c.relowner
            )
        )
    ) a
    WHERE n.nspname = 'equiptrack'
      AND c.relkind IN ('r', 'p', 'v', 'S')
      AND a.grantee = 0

    UNION ALL

    SELECT
        'D03',
        'Effective application table privileges',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'role', r.rolname,
                'object', c.relname,
                'select', has_table_privilege(
                    r.oid, c.oid, 'SELECT'),
                'insert', has_table_privilege(
                    r.oid, c.oid, 'INSERT'),
                'update', has_table_privilege(
                    r.oid, c.oid, 'UPDATE'),
                'delete', has_table_privilege(
                    r.oid, c.oid, 'DELETE'),
                'truncate', has_table_privilege(
                    r.oid, c.oid, 'TRUNCATE')
            )
        ), '[]'::jsonb)
    FROM pg_roles r
    CROSS JOIN pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND c.relkind IN ('r', 'p', 'v')
      AND r.rolname IN (
          'equip_admin',
          'equip_custodian',
          'equip_borrower',
          'admin_demo',
          'custodian_demo',
          'borrower_demo',
          'borrower_demo_2'
      )

    UNION ALL

    SELECT
        'D04',
        'Effective schema and database access',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'role', r.rolname,
                'schema', n.nspname,
                'usage', has_schema_privilege(
                    r.oid, n.oid, 'USAGE'),
                'create', has_schema_privilege(
                    r.oid, n.oid, 'CREATE'),
                'database_connect', has_database_privilege(
                    r.rolname, current_database(), 'CONNECT')
            )
        ), '[]'::jsonb)
    FROM pg_roles r
    CROSS JOIN pg_namespace n
    WHERE n.nspname IN ('equiptrack', 'public')
      AND r.rolname IN (
          'equip_admin',
          'equip_custodian',
          'equip_borrower',
          'admin_demo',
          'custodian_demo',
          'borrower_demo',
          'borrower_demo_2'
      )

    UNION ALL

    SELECT
        'D05',
        'Default privileges',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'owner', pg_get_userbyid(d.defaclrole),
                'schema', COALESCE(n.nspname, 'GLOBAL'),
                'object_type', d.defaclobjtype,
                'acl', d.defaclacl
            )
        ), '[]'::jsonb)
    FROM pg_default_acl d
    LEFT JOIN pg_namespace n
        ON n.oid = d.defaclnamespace
    WHERE d.defaclnamespace = 0
       OR n.nspname = 'equiptrack'

    UNION ALL

    SELECT
        'D06',
        'Explicit column privileges',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'table', c.relname,
                'column', a.attname,
                'acl', a.attacl
            )
        ), '[]'::jsonb)
    FROM pg_attribute a
    JOIN pg_class c ON c.oid = a.attrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND a.attnum > 0
      AND NOT a.attisdropped
      AND a.attacl IS NOT NULL

    UNION ALL

    SELECT
        'D07',
        'Effective sequence privileges',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'role', r.rolname,
                'sequence', c.relname,
                'usage', has_sequence_privilege(
                    r.oid, c.oid, 'USAGE'),
                'select', has_sequence_privilege(
                    r.oid, c.oid, 'SELECT'),
                'update', has_sequence_privilege(
                    r.oid, c.oid, 'UPDATE')
            )
        ), '[]'::jsonb)
    FROM pg_roles r
    CROSS JOIN pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND c.relkind = 'S'
      AND r.rolname IN (
          'equip_admin',
          'equip_custodian',
          'equip_borrower',
          'admin_demo',
          'custodian_demo',
          'borrower_demo',
          'borrower_demo_2'
      )

    -- ========================================================
    -- E. ROW-LEVEL SECURITY
    -- ========================================================

    UNION ALL

    SELECT
        'E01',
        'RLS status of all core tables',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'table', c.relname,
                'rls_enabled', c.relrowsecurity,
                'force_rls', c.relforcerowsecurity,
                'owner', pg_get_userbyid(c.relowner)
            ) ORDER BY c.relname
        ), '[]'::jsonb)
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND c.relkind IN ('r', 'p')

    UNION ALL

    SELECT
        'E02',
        'Existing RLS policies',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'table', tablename,
                'policy', policyname,
                'permissive', permissive,
                'roles', roles,
                'command', cmd,
                'using', qual,
                'with_check', with_check
            )
        ), '[]'::jsonb)
    FROM pg_policies
    WHERE schemaname = 'equiptrack'

    -- ========================================================
    -- F. VIEWS
    -- ========================================================

    UNION ALL

    SELECT
        'F01',
        'View definitions and security options',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'view', c.relname,
                'owner', pg_get_userbyid(c.relowner),
                'options', c.reloptions,
                'definition', pg_get_viewdef(c.oid, true)
            ) ORDER BY c.relname
        ), '[]'::jsonb)
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND c.relkind = 'v'

    -- ========================================================
    -- G. FUNCTIONS AND STORED PROCEDURES
    -- ========================================================

    UNION ALL

    SELECT
        'G01',
        'Routine ownership and security configuration',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'routine', p.proname,
                'arguments',
                    pg_get_function_identity_arguments(p.oid),
                'kind', p.prokind,
                'owner', pg_get_userbyid(p.proowner),
                'security_definer', p.prosecdef,
                'configuration', p.proconfig,
                'acl', p.proacl
            ) ORDER BY p.proname
        ), '[]'::jsonb)
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'equiptrack'
      AND p.prokind IN ('f', 'p')

    UNION ALL

    SELECT
        'G02',
        'Routines executable by PUBLIC',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'routine', p.proname,
                'arguments',
                    pg_get_function_identity_arguments(p.oid),
                'security_definer', p.prosecdef
            )
        ), '[]'::jsonb)
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    CROSS JOIN LATERAL aclexplode(
        COALESCE(
            p.proacl,
            acldefault('f', p.proowner)
        )
    ) a
    WHERE n.nspname = 'equiptrack'
      AND p.prokind IN ('f', 'p')
      AND a.grantee = 0
      AND a.privilege_type = 'EXECUTE'

    UNION ALL

    SELECT
        'G03',
        'Effective routine execution privileges',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'role', r.rolname,
                'routine', p.proname,
                'arguments',
                    pg_get_function_identity_arguments(p.oid),
                'execute', has_function_privilege(
                    r.oid, p.oid, 'EXECUTE')
            )
        ), '[]'::jsonb)
    FROM pg_roles r
    CROSS JOIN pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'equiptrack'
      AND p.prokind IN ('f', 'p')
      AND r.rolname IN (
          'equip_admin',
          'equip_custodian',
          'equip_borrower',
          'admin_demo',
          'custodian_demo',
          'borrower_demo',
          'borrower_demo_2'
      )

    UNION ALL

    SELECT
        'G04',
        'Identity and privileged routine definitions',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'routine', p.proname,
                'definition', pg_get_functiondef(p.oid)
            ) ORDER BY p.proname
        ), '[]'::jsonb)
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'equiptrack'
      AND p.prokind IN ('f', 'p')
      AND (
          p.prosecdef
          OR p.proname IN (
              'fn_current_borrower_id',
              'fn_current_custodian_id'
          )
      )

    -- ========================================================
    -- H. EXISTING SECURITY-RELATED TRIGGERS
    -- ========================================================

    UNION ALL

    SELECT
        'H01',
        'Trigger definitions and enabled status',
        COALESCE(jsonb_agg(
            jsonb_build_object(
                'trigger', t.tgname,
                'table', c.relname,
                'enabled', t.tgenabled,
                'definition', pg_get_triggerdef(t.oid, true)
            ) ORDER BY t.tgname
        ), '[]'::jsonb)
    FROM pg_trigger t
    JOIN pg_class c ON c.oid = t.tgrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'equiptrack'
      AND NOT t.tgisinternal

)
SELECT audit_id, component, findings
FROM audit
ORDER BY audit_id;