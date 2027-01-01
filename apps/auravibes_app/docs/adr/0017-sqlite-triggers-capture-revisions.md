# SQLite triggers capture revision history

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-10-28

## Context

Local workspace tables and records keep a revision history.

A code comment says: "Capture authoritative stored revisions in the writer's transaction." Why triggers instead of repository code: rationale unknown.

## Decision

Capture revisions with SQLite triggers, reinstalled when the database opens.

## Consequences

- Inserts and updates to tables and records are captured whichever DAO writes them, provided the revision changes.
- The trigger SQL lists columns by hand, so schema changes must update it.

## Evidence

- `apps/auravibes_app/lib/data/database/drift/workspace_revision_capture.dart`
- `apps/auravibes_app/lib/data/database/drift/app_database.dart`
- Commit `b339e1e44` feat(workspaces): add relational items and persistent views (#1693)
