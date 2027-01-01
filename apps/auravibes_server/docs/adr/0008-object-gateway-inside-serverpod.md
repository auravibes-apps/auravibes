# Serverpod serves the object gateway

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-10-31

## Context

Attachments live in private S3-compatible storage and were served by a separate Go service.

Why the service was merged into Serverpod: rationale unknown.

## Decision

Serve signed `/objects` requests from the Serverpod process and keep the upload ledger in PostgreSQL. Remove the Go gateway.

## Consequences

- Object bytes pass through the API process.
- Legacy objects are read-only.
- Provider deletion is blocked for all objects, new ones included.

## Evidence

- `apps/auravibes_server/lib/src/features/objects/object_gateway_service.dart`
- `apps/auravibes_server/lib/src/features/objects/object_gateway_signer.dart`
- `apps/auravibes_server/lib/src/features/objects/object_gateway_ledger.dart`
- `apps/auravibes_server/README.md`
- Commit `f2529bd1d` feat(server): move object gateway into Serverpod (#1740)
