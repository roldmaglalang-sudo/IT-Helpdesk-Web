-- Sample records for demonstration / testing ONLY. Run AFTER 01_schema.sql.
-- WARNING: the application makes the first person who signs in the administrator
-- (only when the users table is empty). Sign in with your real admin account first,
-- or load this file on a separate test database.
-- cognito_sub values are placeholders; real accounts are created by Cognito sign-up.

INSERT INTO users (id, cognito_sub, email, full_name, role, specialization) VALUES
 ('11111111-1111-1111-1111-111111111111','sample-sub-admin','admin@example.com','Alex Admin','admin',NULL),
 ('22222222-2222-2222-2222-222222222221','sample-sub-it1','hardware.support@example.com','Hana Hardware','it_support','Hardware'),
 ('22222222-2222-2222-2222-222222222222','sample-sub-it2','network.support@example.com','Nico Network','it_support','Network'),
 ('33333333-3333-3333-3333-333333333331','sample-sub-emp1','employee1@example.com','Eli Employee','employee',NULL),
 ('33333333-3333-3333-3333-333333333332','sample-sub-emp2','employee2@example.com','Mia Employee','employee',NULL)
ON CONFLICT DO NOTHING;

INSERT INTO tickets (id, subject, description, category_id, priority, status, created_by, assigned_to, resolved_at)
SELECT 'aaaaaaaa-0000-0000-0000-000000000001','Mouse replacement','The left click on my mouse no longer works.',
       c.id,'Low','Resolved','33333333-3333-3333-3333-333333333331','22222222-2222-2222-2222-222222222221', now()
FROM ticket_categories c WHERE c.name='Hardware' ON CONFLICT DO NOTHING;
INSERT INTO tickets (id, subject, description, category_id, priority, status, created_by, assigned_to)
SELECT 'aaaaaaaa-0000-0000-0000-000000000002','Wi-Fi keeps disconnecting','Connection drops every few minutes in the 3rd floor office.',
       c.id,'High','In Progress','33333333-3333-3333-3333-333333333332','22222222-2222-2222-2222-222222222222'
FROM ticket_categories c WHERE c.name='Network' ON CONFLICT DO NOTHING;
INSERT INTO tickets (id, subject, description, category_id, priority, status, created_by)
SELECT 'aaaaaaaa-0000-0000-0000-000000000003','Install VS Code','Please install Visual Studio Code on my workstation.',
       c.id,'Medium','Open','33333333-3333-3333-3333-333333333331'
FROM ticket_categories c WHERE c.name='Software' ON CONFLICT DO NOTHING;

INSERT INTO ticket_assignments (ticket_id, assigned_to, assigned_by) VALUES
 ('aaaaaaaa-0000-0000-0000-000000000001','22222222-2222-2222-2222-222222222221','11111111-1111-1111-1111-111111111111'),
 ('aaaaaaaa-0000-0000-0000-000000000002','22222222-2222-2222-2222-222222222222','11111111-1111-1111-1111-111111111111');

INSERT INTO ticket_messages (ticket_id, sender_id, body, is_internal) VALUES
 ('aaaaaaaa-0000-0000-0000-000000000001','33333333-3333-3333-3333-333333333331','My mouse stopped working this morning.',FALSE),
 ('aaaaaaaa-0000-0000-0000-000000000001','22222222-2222-2222-2222-222222222221','A replacement is ready at the IT desk.',FALSE),
 ('aaaaaaaa-0000-0000-0000-000000000002','22222222-2222-2222-2222-222222222222','Checking the access point on the 3rd floor.',FALSE),
 ('aaaaaaaa-0000-0000-0000-000000000002','22222222-2222-2222-2222-222222222222','Firmware looks outdated, will update tonight.',TRUE);

INSERT INTO ticket_attachments (ticket_id, uploaded_by, s3_key, file_name, content_type, size_bytes) VALUES
 ('aaaaaaaa-0000-0000-0000-000000000002','33333333-3333-3333-3333-333333333332',
  'tickets/aaaaaaaa-0000-0000-0000-000000000002/sample-wifi-report.pdf','wifi-report.pdf','application/pdf',48211);

INSERT INTO ticket_activity_logs (ticket_id, actor_id, action, details, is_internal) VALUES
 ('aaaaaaaa-0000-0000-0000-000000000001','33333333-3333-3333-3333-333333333331','created','Ticket created',FALSE),
 ('aaaaaaaa-0000-0000-0000-000000000001','22222222-2222-2222-2222-222222222221','status','Status changed to Resolved',FALSE),
 ('aaaaaaaa-0000-0000-0000-000000000002','22222222-2222-2222-2222-222222222222','status','Status changed to In Progress',FALSE);

INSERT INTO notifications (user_id, ticket_id, message) VALUES
 ('33333333-3333-3333-3333-333333333331','aaaaaaaa-0000-0000-0000-000000000001','TKT-AAAAAAAA: ticket marked as Resolved'),
 ('22222222-2222-2222-2222-222222222222','aaaaaaaa-0000-0000-0000-000000000002','TKT-AAAAAAAA: new ticket from Mia Employee');

-- Handy demo queries
-- SELECT status, COUNT(*) FROM tickets GROUP BY status;
-- SELECT t.subject, u.full_name AS created_by, a.full_name AS assigned_to FROM tickets t
--   JOIN users u ON u.id=t.created_by LEFT JOIN users a ON a.id=t.assigned_to;
