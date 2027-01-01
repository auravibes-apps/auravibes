# Provenance limits what can use the system role

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-11-04

## Context

Prompt context comes from the application, the user, imported files, tools and summaries.

PR #1793 says: "Keep imported skills, tool results, unknown context, and archive-provided provenance in data roles; retain the selected agent configuration exception for user-authorized instructions."

That states the rule. The threat it addresses: rationale unknown.

## Decision

Tag context with a typed origin and trust level. Allow the system role only for app-controlled prompts and skills and for user-authorized agent configuration.

## Consequences

- Unknown or malformed provenance is treated as untrusted data.
- Imported archives have their provenance reset.
- A new context source must declare its origin and trust.

## Evidence

- `packages/auravibes_engine/lib/src/context_provenance.dart`
- `packages/auravibes_engine/lib/src/conversation_compaction.dart`
- Commit `cfe578eaa` fix(engine): preserve context trust provenance (#1793)
