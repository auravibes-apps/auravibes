# Compaction keeps history and selects a checkpoint

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-09-28

## Context

Users need to inspect and restore compaction checkpoints.

The design doc says: "Rejected alternatives: creating a new conversation for every restore changes restore semantics; toggling metadata on every summary rewrites history and adds synchronization races."

## Decision

Keep all source messages and summaries. Store one active checkpoint ID per conversation; restore changes only that ID.

## Consequences

- A new compaction makes its own summary the active checkpoint.
- Storage keeps growing after compaction.
- Local and cloud schemas and prompt assembly must apply the same selection rule.

## Evidence

- `docs/superpowers/specs/2026-09-25-compaction-budgets-checkpoint-history-design.md`
- `apps/auravibes_app/lib/features/chats/usecases/restore_compaction_checkpoint_usecase.dart`
- `apps/auravibes_server/lib/src/features/conversations/engine/conversation_engine_host.dart`
- Commit `47ef9e021` feat(chats): Add compaction budgets and checkpoint history (#1088)
