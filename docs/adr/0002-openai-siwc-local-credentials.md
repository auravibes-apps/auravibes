# OpenAI plan access through SIWC

- Status: Accepted
- Date: 2026-12-08

## Context

AuraVibes used a private Codex OAuth flow and server-side token exchange for
ChatGPT plan access. OpenAI documents Sign in with ChatGPT (SIWC) for local
applications. Plan credentials must remain on the device.

## Decision

Use OpenAI's SIWC authorization-code flow with dynamic client registration,
PKCE, a loopback callback, state and nonce validation, and signed ID-token
validation. Call the official OpenAI Responses API with the resulting bearer
token.

Store access and refresh tokens in the existing encrypted local credential
store. Cloud workspaces keep their model connection metadata remotely and use
a local credential record with the same connection ID. Do not send OAuth
tokens to the AuraVibes server.

Remove the legacy Codex OAuth endpoint, callback route, and device-code flow.
Keep OpenAI API-key connections unchanged. Web does not offer SIWC.

## Consequences

- Each device authorizes its own OpenAI account and refreshes credentials
  locally.
- Cloud connections require local SIWC authorization on each device.
- Existing unpublished credentials do not migrate.
