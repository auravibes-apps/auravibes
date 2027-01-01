# Lifecycle hook trust stays on the device

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-11-02

## Context

Workspaces can run lifecycle hooks from a configuration file, and workspace data can be imported.

A code comment says these settings "are intentionally excluded from workspace archives and cloud synchronization so importing project data cannot opt into code."

## Decision

Keep hook enablement and trust in a local table. Default to disabled and pin trust to a source path and digest.

## Consequences

- Users must trust hooks again on each device.
- A changed configuration file no longer matches the trusted digest.

## Evidence

- `apps/auravibes_app/lib/data/database/drift/tables/workspace_agent_hook_settings.dart`
- Commit `6137bbf60` feat(agent): support trusted workspace lifecycle hooks (#1786)
