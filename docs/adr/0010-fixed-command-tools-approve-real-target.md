# Fixed command tools, approval on the real target

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-08-27

## Context

Tools reached through skills and connectors change from turn to turn.

The design doc says "AuraVibes exposes a stable `call_skill_tool` schema to preserve LLM prompt-cache compatibility" and "Approval attached to `call_skill_tool` is too broad" (`docs/superpowers/specs/2026-08-10-effective-tool-approval-design.md`).

## Decision

For skills and connectors, give the model a small fixed set of command tools and pass the real target in the arguments. Evaluate permission on that target, not on the wrapper.

## Consequences

- Every host must resolve the target before the approval check.
- The command names have changed since the design doc. `call_skill_tool` is gone from non-test code; current names include `execute_connector_tool` and `activate_skill`.
- See [ADR 0001](0001-connector-tools-and-skills.md) for connector and skill ownership.

## Evidence

- `docs/superpowers/specs/2026-08-10-effective-tool-approval-design.md`
- `packages/auravibes_engine/lib/src/skills/skill_command.dart`
- `packages/auravibes_engine/lib/src/connector_command.dart`
- `packages/auravibes_engine/lib/src/agent_tool_approval_policy.dart`
- Commit `bc51922ec` feat(skills): stabilize tool dispatch and approvals (#687)
- Commit `e60f3cac0` feat(connectors): separate tool execution from skills (#1656)
