import csv, getpass, sys
import psycopg
from psycopg import sql
DB='equiptrack_team'
USERS=['admin_demo','custodian_demo','custodian_demo_2','borrower_demo','borrower_demo_2']
TABLES=['departments','borrowers','custodians','categories','equipment','borrow_requests','borrow_items','return_records','borrower_accounts']
results=[]
def record(name,ok,detail=''):
    results.append((name,'PASS' if ok else 'FAIL',str(detail)))
    print(*results[-1],sep=' | ')
def scalar(c,q,args=()): return c.execute(q,args).fetchone()[0]
def check(c,name,q,expected=True,args=()):
    try:
        with c.transaction():
            actual=scalar(c,q,args)
            record(name,actual==expected,f'actual={actual}; expected={expected}')
    except Exception as e: record(name,False,str(e))
def denied(c,name,q):
    try:
        with c.transaction():
            c.execute(q)
            raise RuntimeError('Unexpected success (rolled back)')
    except psycopg.Error as e: record(name,e.sqlstate=='42501',f'SQLSTATE {e.sqlstate}')
    except Exception as e: record(name,False,str(e))
def snapshot(c):
    return {t:c.execute(sql.SQL('SELECT count(*), md5(coalesce(string_agg(to_jsonb(x)::text, chr(10) ORDER BY to_jsonb(x)::text),\'\')) FROM equiptrack.{} x').format(sql.Identifier(t))).fetchone() for t in TABLES}
def connect(user):
    return psycopg.connect(host=host,port=port,dbname=DB,user=user,password=getpass.getpass(f'{user} password: '),autocommit=True,connect_timeout=10)
host=input('Host [localhost]: ') or 'localhost'; port=input('Port [5432]: ') or '5432'
connections={}
try:
    owner=connect('postgres'); connections['postgres']=owner
    if scalar(owner,'SELECT current_database()')!=DB or not scalar(owner,'SELECT rolsuper FROM pg_roles WHERE rolname=session_user'): raise RuntimeError('Wrong database or owner')
    before=snapshot(owner); record('Baseline 131 rows',sum(v[0] for v in before.values())==131,before)
    if sum(v[0] for v in before.values())!=131: raise RuntimeError('Baseline mismatch')
    avail=scalar(owner,'SELECT count(*) FROM equiptrack.v_available_equipment'); active=scalar(owner,'SELECT count(*) FROM equiptrack.v_active_borrowings')
    for u in USERS:
        try:
            c=connect(u); connections[u]=c
            check(c,u+' actual login','SELECT session_user::text',u)
        except Exception as e: record(u+' actual login',False,str(e))
    if any(u not in connections for u in USERS): raise RuntimeError('Login failure; remaining tests not run')
    for u in USERS:
        c=connections[u]; borrower=u.startswith('borrower'); admin=u=='admin_demo'
        check(c,u+' available view','SELECT count(*) FROM equiptrack.v_available_equipment',avail)
        denied(c,u+' schema creation','CREATE TABLE equiptrack.m5test_forbidden(id int)')
        denied(c,u+' direct lifecycle update','UPDATE equiptrack.borrow_requests SET status=status WHERE false')
        denied(c,u+' direct lifecycle delete','DELETE FROM equiptrack.borrow_items WHERE false')
        denied(c,u+' direct lifecycle insert','INSERT INTO equiptrack.return_records(borrow_item_id) SELECT NULL::bigint WHERE false')
        if borrower:
            bid=scalar(owner,'SELECT borrower_id FROM equiptrack.borrower_accounts WHERE db_username=%s',(u,))
            check(c,u+' identity','SELECT equiptrack.fn_current_borrower_id()',bid)
            filters={'borrowers':'borrower_id=%s','borrow_requests':'borrower_id=%s','borrow_items':'request_id IN (SELECT request_id FROM equiptrack.borrow_requests WHERE borrower_id=%s)','return_records':'borrow_item_id IN (SELECT borrow_item_id FROM equiptrack.borrow_items JOIN equiptrack.borrow_requests USING(request_id) WHERE borrower_id=%s)'}
            for t,f in filters.items():
                expected=owner.execute(f'SELECT to_jsonb(x)::text FROM equiptrack.{t} x WHERE {f} ORDER BY 1',(bid,)).fetchall()
                check(c,u+' exact own rows '+t,f'SELECT coalesce(array_agg(to_jsonb(x)::text ORDER BY to_jsonb(x)::text),ARRAY[]::text[]) FROM equiptrack.{t} x',[r[0] for r in expected])
            denied(c,u+' staff view','SELECT * FROM equiptrack.v_active_borrowings')
            denied(c,u+' identity mapping read','SELECT * FROM equiptrack.borrower_accounts')
            denied(c,u+' review',"CALL equiptrack.sp_review_request(1,'approve',NULL)")
            denied(c,u+' release','CALL equiptrack.sp_release_equipment(1)')
            denied(c,u+' return',"CALL equiptrack.sp_return_equipment(1,'[]'::jsonb)")
        else:
            cid=scalar(owner,'SELECT custodian_id FROM equiptrack.custodians WHERE db_username=%s',(u,))
            check(c,u+' identity','SELECT equiptrack.fn_current_custodian_id()',cid)
            for t in ['borrowers','borrow_requests','borrow_items','return_records']:
                check(c,u+' full read '+t,f'SELECT count(*) FROM equiptrack.{t}',before[t][0])
            check(c,u+' staff view','SELECT count(*) FROM equiptrack.v_active_borrowings',active)
            denied(c,u+' submit',"CALL equiptrack.sp_submit_request('M5TEST',now()+interval '1 day',ARRAY[1]::bigint[])")
        if not admin:
            denied(c,u+' master update','UPDATE equiptrack.categories SET category_name=category_name WHERE false')
            denied(c,u+' role escalation','SET ROLE equip_admin')
        else:
            try:
                c.execute('BEGIN'); c.execute("INSERT INTO equiptrack.categories(category_name) VALUES ('M5TEST-category')"); record('Admin master insert',scalar(c,"SELECT count(*) FROM equiptrack.categories WHERE category_name='M5TEST-category'")==1)
            except Exception as e: record('Admin master insert',False,str(e))
            finally: c.execute('ROLLBACK')
    # Real borrower login: submission and rollback, no committed test rows.
    for u in USERS[-2:]:
        c=connections[u]
        try:
            c.execute('BEGIN'); asset=scalar(c,'SELECT min(equipment_id) FROM equiptrack.v_available_equipment')
            c.execute("CALL equiptrack.sp_submit_request(%s,now()+interval '2 days',%s::bigint[])",('M5TEST-'+u,[asset]))
            record(u+' real submission',scalar(c,"SELECT count(*) FROM equiptrack.borrow_requests WHERE purpose=%s AND status='pending'",('M5TEST-'+u,))==1)
        except Exception as e: record(u+' real submission',False,str(e))
        finally: c.execute('ROLLBACK')
    # Single transaction, session authorization switches for cross-actor lifecycle.
    # This is NOT a separate password-authenticated connection per lifecycle step.
    for staff in USERS[:3]:
        try:
            owner.execute('BEGIN'); asset=scalar(owner,'SELECT min(equipment_id) FROM equiptrack.v_available_equipment')
            owner.execute('SET LOCAL SESSION AUTHORIZATION borrower_demo')
            owner.execute("CALL equiptrack.sp_submit_request('M5TEST-flow',now()+interval '2 days',%s::bigint[])",([asset],))
            rid=scalar(owner,"SELECT request_id FROM equiptrack.borrow_requests WHERE purpose='M5TEST-flow'")
            owner.execute('RESET SESSION AUTHORIZATION'); owner.execute(sql.SQL('SET LOCAL SESSION AUTHORIZATION {}').format(sql.Identifier(staff)))
            owner.execute("CALL equiptrack.sp_review_request(%s,'approve',NULL)",(rid,))
            record(staff+' lifecycle approve',scalar(owner,'SELECT status FROM equiptrack.borrow_requests WHERE request_id=%s',(rid,))=='approved')
            owner.execute('CALL equiptrack.sp_release_equipment(%s)',(rid,))
            record(staff+' lifecycle release',scalar(owner,'SELECT status FROM equiptrack.borrow_requests WHERE request_id=%s',(rid,))=='released')
            inspection=scalar(owner,"SELECT jsonb_agg(jsonb_build_object('borrow_item_id',borrow_item_id,'condition_at_return',condition_at_release))::text FROM equiptrack.borrow_items WHERE request_id=%s",(rid,))
            owner.execute('CALL equiptrack.sp_return_equipment(%s,%s::jsonb)',(rid,inspection))
            record(staff+' lifecycle return',scalar(owner,'SELECT status FROM equiptrack.borrow_requests WHERE request_id=%s',(rid,))=='returned')
            owner.execute('RESET SESSION AUTHORIZATION'); owner.execute('SET LOCAL SESSION AUTHORIZATION borrower_demo_2')
            record(staff+' new request hidden from other borrower',scalar(owner,'SELECT count(*) FROM equiptrack.borrow_requests WHERE request_id=%s',(rid,))==0)
        except Exception as e: record(staff+' lifecycle completion',False,str(e))
        finally: owner.execute('ROLLBACK')
    after=snapshot(owner); record('All nine tables unchanged by row-content fingerprints',before==after,after)
except Exception as e: record('Harness completion',False,str(e))
finally:
    for c in connections.values(): c.close()
    with open('M5_3_results.csv','w',newline='',encoding='utf-8') as f:
        w=csv.writer(f); w.writerow(['test','status','detail']); w.writerows(results)
    print('Passed',sum(r[1]=='PASS' for r in results),'of',len(results),'executed checks. See M5_3_results.csv')
