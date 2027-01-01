# A custom coordinator runs recurring work

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-07-20

## Context

Recurring jobs ran as Serverpod FutureCall pollers.

The commit body says: "Replace unsafe FutureCall handoff with durable coordinator leasing and fenced schedule execution."

## Decision

Elect one coordinator with a database lease and fence its durable writes. Do not use recurring FutureCalls.

## Consequences

- The project owns leader election, schedule leases and startup recovery.
- Conversation job dispatch depends on the elected coordinator.

## Evidence

- `apps/auravibes_server/lib/src/features/workers/recurring_worker_coordinator.dart`
- `apps/auravibes_server/lib/src/features/workers/worker_coordinator_repository.dart`
- Commit `45f1f95d0` fix(workers): coordinate recurring jobs (#654)
- Commit `a0c5f86e5` refactor(workers): remove legacy cutover
