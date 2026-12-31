# The server runs the agent loop for cloud workspaces

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-07-16

## Context

Local and cloud conversations share the same engine package.

Reason: rationale unknown.

## Decision

Run cloud turns on the server as durable queued jobs. Run local turns in the app. Both hosts use `auravibes_engine`.

## Consequences

- Two hosts must keep agent behavior in step.
- A change to engine contracts affects both the app and the server.

## Evidence

- `apps/auravibes_server/lib/src/features/conversations/engine/conversation_engine_host.dart`
- `apps/auravibes_server/lib/src/features/conversations/workers/conversation_worker.dart`
- `apps/auravibes_app/lib/features/chats/providers/aura_agent_service_provider.dart`
- `packages/auravibes_engine/lib/src/aura_agent_service.dart`
- Commit `99127c69d` feat(server): add cloud workspaces (#649)
