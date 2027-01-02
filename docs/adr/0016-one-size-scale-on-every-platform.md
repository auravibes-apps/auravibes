# One size scale is used on every platform

- Status: Accepted
- Date: 2027-01-02

## Context

Controls and text looked larger than in comparable desktop and iOS apps. A
48px minimum added for accessibility applied to every platform (#1114). A first
fix sized controls by platform (#2015), which left two sets of sizes to design
and check.

## Decision

Controls draw at 32px and body text is 14px on every platform. Only the
invisible tap area follows the platform: 32px on desktop, 44px on iOS and 48px
on Android.

Rejected:

- Drawn sizes per platform: every screen would need two designs.
- Moving each platform down one step from its own size: sizes stay tied to the
  platform.

## Consequences

- Controls on phones look smaller than native ones. Do not enlarge the drawn
  control to fix this. The tap area is already the platform size.
- A layout that depends on width, not platform, also applies to wide tablets.
- `tool/check_hardcoded_sizes.py` fails CI when a file gains a hard-coded size.

## Evidence

- `packages/auravibes_ui/lib/src/tokens/aura_theme.dart`, `AuraInteractionSizeScale`
- Commit `46e417723` feat(ui): Add theme-configurable interaction targets (#1114)
- Commit `9acb77f8d` fix(ui): size controls by platform and fix UI audit bugs (#2015)
- Commit `f0671899f` fix(ui): use one size scale on every platform
