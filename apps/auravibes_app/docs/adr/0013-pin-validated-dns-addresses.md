# URL requests are pinned to validated addresses

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-09-08

## Context

Tools request URLs that may be untrusted.

The policy says: "Callers that make HTTP requests must keep validation connected to the transport so a later DNS lookup cannot change the destination" (`docs/security/outbound-url-policy.md`).

## Decision

Validate every DNS answer, pin the connection to a validated address and do not follow redirects automatically. Reject mixed public and private answers.

## Consequences

- A request that needs pinning fails when the HTTP adapter cannot pin.
- On web, DNS validation itself is unavailable, so guarded hostname requests are expected to fail (read from code, not run).
- MCP server connections do not use this guard.
- Model-provider and OAuth token requests validate the URL but do not use this pinned path.

## Evidence

- `docs/security/outbound-url-policy.md`
- `apps/auravibes_app/lib/services/url/public_url_guard.dart`
- `apps/auravibes_app/lib/services/url/url_service.dart`
- `apps/auravibes_app/lib/services/url/pinned_http_client_adapter_web.dart`
- Commit `9fcf0175f` fix(security): pin validated app URL addresses (#755)
