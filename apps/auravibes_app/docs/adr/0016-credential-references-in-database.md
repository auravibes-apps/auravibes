# The database holds references to credentials

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-10-28

## Context

Local connections need stored credentials.

The plan says "Local credentials use the platform secure credential store" (`docs/concepts/workspace-elements-plan.md`). Why references replaced encrypted values in the database: rationale unknown.

## Decision

Store new secrets in platform secure storage. Store only a `service-credential:<uuid>` reference in the database.

## Consequences

- Older formats must still be read and migrated.
- The column is still named `encryptedAuthValue`, although it can hold a reference.
- A database copy alone does not contain newly stored secrets, only a short key suffix.

## Evidence

- `apps/auravibes_app/lib/services/encryption_service.dart`
- `apps/auravibes_app/lib/data/repositories/service_connection_repository.dart`
- `docs/concepts/workspace-elements-plan.md`
- Commit `70f41d1f8` fix: migrate legacy API key references (#1039)
- Commit `b339e1e44` feat(workspaces): add relational items and persistent views (#1693)
