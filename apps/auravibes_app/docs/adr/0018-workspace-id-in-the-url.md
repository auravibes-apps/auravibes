# The URL holds the active workspace

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-04-12

## Context

The active workspace was implicit selected-workspace state.

The commit body says: "Move workspace context into the URL so navigation and data loading no longer depend on implicit selected-workspace state."

## Decision

Scope workspace routes by workspace ID and keep legacy deep links working.

## Consequences

- Workspace providers take `workspaceId` as a parameter.
- New workspace screens need a scoped route.

## Evidence

- `apps/auravibes_app/lib/router/workspace_route.dart`
- `apps/auravibes_app/lib/router/workspace_route_normalizer.dart`
- Commit `060e8c648` feat(router): scope app by workspace id (#212)
