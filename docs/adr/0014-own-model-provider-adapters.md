# The repo owns parts of the model provider adapters

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-09-30

## Context

Genkit plugins do not cover every behavior the app needs.

For Anthropic, a design doc says the then-pinned `genkit_anthropic 0.4.0` "takes only the first system message, drops later system messages, and sends all tools in the top-level request". For the OpenAI wrapper, a code comment says the upstream plugin "does not pass Genkit's cancellation token". The app has since upgraded; whether newer versions remove these limits was not checked. Commit `e42af34ee` moved clients, credentials and plugins to app adapters as part of making the engine stateless. Why the adapters are split this way: rationale unknown.

## Decision

Replace the Anthropic model implementation with an app-owned adapter. Wrap upstream OpenAI for cancellation. Keep the OpenAI-compatible, OpenRouter and Codex codecs in `auravibes_engine`; the Anthropic codec stays in the app.

## Consequences

- The repo maintains encoding, streaming and usage mapping.
- Genkit upgrades must be checked against these adapters.
- OpenAI requests have more than one code path.

## Evidence

- `docs/superpowers/specs/2026-09-29-conversation-cache-transcript-usage-archive-design.md`
- `apps/auravibes_app/lib/features/chats/services/chatbot/app_anthropic_plugin.dart`
- `apps/auravibes_app/lib/features/chats/services/chatbot/app_open_ai_plugin.dart`
- `apps/auravibes_app/lib/features/chats/services/chatbot/provider_factory.dart`
- `packages/auravibes_engine/lib/src/genkit_providers`
- Commit `e42af34ee` refactor(engine)!: make engine stateless (#647)
- Commit `76fde24b4` feat(chats): preserve context, cache, usage, and archives (#1285)
- Commit `03a2b5e08` test(engine): add provider adapter fault-injection contract (#1779), which added the OpenAI wrapper
