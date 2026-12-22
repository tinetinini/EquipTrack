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
