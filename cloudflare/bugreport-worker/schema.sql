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

