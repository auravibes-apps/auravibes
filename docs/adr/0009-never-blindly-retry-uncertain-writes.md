# Uncertain connector writes are never blindly retried

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-10-28

## Context

A failed request does not show whether the provider applied a write.

Code comments say: "Transport failure cannot prove that the provider did not apply a write" and "Claim is durable; failed final persistence must not invite a retry."

## Decision

Claim each write in a durable journal before sending it. Treat an unclear result as uncertain. Block the same request, even under a new operation ID, until it is reconciled.

## Consequences

- Local and cloud hosts each need a journal.
- Some writes that did not happen stay blocked. No app or server code supplies a reconciler yet.
- Receipts report `retryBlocked` and offer no undo.

## Evidence

- `packages/auravibes_engine/lib/src/connectors/execution/connector_write_executor.dart`
- `apps/auravibes_server/lib/src/features/conversations/repositories/cloud_connector_write_journal.dart`
- Commit `b339e1e44` feat(workspaces): add relational items and persistent views (#1693)
