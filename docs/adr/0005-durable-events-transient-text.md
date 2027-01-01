# Live turns use durable events and transient text

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-07-25

## Context

Clients can reconnect during a turn, and production runs more than one server instance.

The commit says it will "Replace live-turn fanout with durable conversation events, snapshots, projections, and resumable streams". Why assistant text is excluded from the event log: rationale unknown.

## Decision

Append semantic changes to an ordered event log in the same transaction as their projections. Send assistant text as transient deltas and checkpoint the message periodically. Use Redis for best-effort wakes and transient deltas, never as the source of truth.

## Consequences

- A reconnecting client recovers from a snapshot plus a cursor.
- Text since the last checkpoint is not replayed.
- A missed job wake or a Redis outage falls back to PostgreSQL polling. Missed text is recovered from the checkpointed snapshot.

## Evidence

- `doc/architecture/live-turn-delivery.md`
- `apps/auravibes_server/lib/src/features/conversations/conversation_event_writer.dart`
- `apps/auravibes_server/lib/src/features/sync/stream/sync_wakeups.dart`
- Commit `c318e1d3a` feat(server): persist conversation state
