-- D1 schema for bug reports

CREATE TABLE IF NOT EXISTS bug_reports (
  id TEXT PRIMARY KEY,
  created_at TEXT NOT NULL,
  app_version TEXT,
  platform TEXT,
  report TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_bug_reports_created_at
  ON bug_reports(created_at);

CREATE TABLE IF NOT EXISTS support_messages (
  id TEXT PRIMARY KEY,
  created_at TEXT NOT NULL,
  app_version TEXT,
  platform TEXT,
  locale TEXT,
  message TEXT NOT NULL,
  attachment_kind TEXT,
  attachment_file_name TEXT,
  attachment_mime_type TEXT,
  attachment_size_bytes INTEGER,
  attachment_base64 TEXT
);

CREATE INDEX IF NOT EXISTS idx_support_messages_created_at
  ON support_messages(created_at);

