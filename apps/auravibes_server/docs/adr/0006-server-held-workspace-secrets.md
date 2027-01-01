# The server holds cloud workspace secrets under one key

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-07-16

## Context

Members of a cloud workspace share connections that need credentials.

The spec says "cloud secrets remain backend-held. Members never receive raw credentials through data or views" (`docs/specs/workspace-elements.md`, written after the implementation). Why one application key instead of a key service: rationale unknown.

## Decision

Encrypt cloud secrets with AES-256-GCM using one server key (`workspaceSecretKey`). Bind each ciphertext to its workspace and resource ID. OpenAI plan tokens are the exception and stay on the device ([ADR 0002](../../../../docs/adr/0002-openai-siwc-local-credentials.md)).

## Consequences

- The server can decrypt every workspace secret.
- Only key version 1 is accepted, so this class has no key rotation path.
- Moving a secret to another workspace or resource requires re-encryption.

## Evidence

- `apps/auravibes_server/lib/src/features/workspace_state/workspace_secret_cipher.dart`
- `apps/auravibes_server/lib/src/features/workspace_state/workspace_secret_endpoint.dart`
- `apps/auravibes_server/lib/src/features/workspace_state/workspace_secret_resolver.dart`
- Commit `99127c69d` feat(server): add cloud workspaces (#649)
