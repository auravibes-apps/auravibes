# Local and cloud workspaces are independent stores

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-07-11

## Context

The app supports workspaces kept on the device and workspaces kept on a server.

Stated reason: "I want independent local/cloud workspaces without automatic synchronization, so that storage ownership is understandable" and "so that the cloud remains the authoritative content store" (stories 54 and 53, `docs/specs/workspace-elements.md`). The spec was written after the first implementation.

## Decision

Do not synchronize local and cloud workspaces. The app keeps a local mirror row for each cloud workspace, plus device-local OpenAI sign-in credentials ([ADR 0002](0002-openai-siwc-local-credentials.md)). Cloud content has no persistent offline cache.

## Consequences

- Cloud content needs a network connection.
- The app has separate `cloud_workspace_*` repositories beside the local ones.
- Moving data between the two needs an explicit feature.

## Evidence

- `docs/specs/workspace-elements.md`
- `apps/auravibes_app/lib/data/database/drift/tables/workspaces.dart`
- `apps/auravibes_app/lib/data/repositories/workspace_repository.dart`
- Commit `23ccfe655` feat(workspaces): add cloud workspaces (#645)
- Commit `b339e1e44` feat(workspaces): add relational items and persistent views (#1693)
