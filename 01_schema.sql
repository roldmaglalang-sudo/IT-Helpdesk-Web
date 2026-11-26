-- IT Helpdesk Ticketing System - database creation script
-- Engine: Amazon RDS for PostgreSQL (database name: helpdesk)
-- Safe to run more than once. The application also runs this schema itself on first boot.
-- Run:  psql -h <rds-endpoint> -U postgres -d helpdesk -f database/01_schema.sql
--
-- Relationships:
--   roles 1-N users            users 1-N tickets (created_by / assigned_to)
--   ticket_categories 1-N tickets
--   tickets 1-N ticket_messages, ticket_attachments, ticket_assignments,
--             ticket_activity_logs, notifications
-- Attachment files live in Amazon S3; this database stores only their S3 key.

CREATE TABLE IF NOT EXISTS roles (
  name TEXT PRIMARY KEY,
  description TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cognito_sub TEXT NOT NULL UNIQUE,
  email TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'employee' REFERENCES roles(name),
  specialization TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS ticket_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE TABLE IF NOT EXISTS tickets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  subject TEXT NOT NULL,
  description TEXT NOT NULL,
  category_id UUID REFERENCES ticket_categories(id),
  priority TEXT NOT NULL DEFAULT 'Medium',
  status TEXT NOT NULL DEFAULT 'Open',
  created_by UUID NOT NULL REFERENCES users(id),
  assigned_to UUID REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  resolved_at TIMESTAMPTZ
);
CREATE TABLE IF NOT EXISTS ticket_assignments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  assigned_to UUID REFERENCES users(id),
  assigned_by UUID NOT NULL REFERENCES users(id),
  assigned_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS ticket_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  sender_id UUID NOT NULL REFERENCES users(id),
  body TEXT NOT NULL,
  is_internal BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS ticket_attachments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  uploaded_by UUID NOT NULL REFERENCES users(id),
  s3_key TEXT NOT NULL,
  file_name TEXT NOT NULL,
  content_type TEXT NOT NULL,
  size_bytes BIGINT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS ticket_activity_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  actor_id UUID NOT NULL REFERENCES users(id),
  action TEXT NOT NULL,
  details TEXT NOT NULL,
  is_internal BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  message TEXT NOT NULL,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_tickets_created_by ON tickets (created_by);
CREATE INDEX IF NOT EXISTS idx_tickets_assigned_to ON tickets (assigned_to);
CREATE INDEX IF NOT EXISTS idx_messages_ticket ON ticket_messages (ticket_id);
CREATE INDEX IF NOT EXISTS idx_attachments_ticket ON ticket_attachments (ticket_id);
CREATE INDEX IF NOT EXISTS idx_assignments_ticket ON ticket_assignments (ticket_id);
CREATE INDEX IF NOT EXISTS idx_logs_ticket ON ticket_activity_logs (ticket_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications (user_id);
INSERT INTO roles (name, description) VALUES ('employee', 'Submits and tracks IT support requests') ON CONFLICT (name) DO NOTHING;
INSERT INTO roles (name, description) VALUES ('it_support', 'Handles, assigns and resolves tickets') ON CONFLICT (name) DO NOTHING;
INSERT INTO roles (name, description) VALUES ('admin', 'Manages user roles and monitors the whole system') ON CONFLICT (name) DO NOTHING;
INSERT INTO ticket_categories (name) VALUES ('Hardware') ON CONFLICT (name) DO NOTHING;
INSERT INTO ticket_categories (name) VALUES ('Software') ON CONFLICT (name) DO NOTHING;
INSERT INTO ticket_categories (name) VALUES ('Network') ON CONFLICT (name) DO NOTHING;
DELETE FROM ticket_categories WHERE name NOT IN ('Hardware','Software','Network');
