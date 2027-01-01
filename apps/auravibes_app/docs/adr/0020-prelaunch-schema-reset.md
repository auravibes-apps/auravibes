# The local schema history was reset before launch

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-06-26

## Context

The Drift database was at schema version 12.

Reason: rationale unknown. One commit subject says "prelaunch", and neither commit has a body.

## Decision

Delete the old migrations and restart `schemaVersion` at 1.

## Consequences

- Databases created before the reset have no upgrade path.
- Old and new version numbers overlap.
- Versions have since climbed again through chained constants.

## Evidence

- `apps/auravibes_app/lib/data/database/drift/app_database.dart`
- Commit `8dc9bcbbe` Remove legacy migration setup
- Commit `4d752b6be` refactor(db): clean prelaunch schema
