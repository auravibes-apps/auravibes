# Design imports are restricted by package

- Status: Accepted (recorded retroactively on 2026-12-31)
- Date: 2026-09-26

## Context

The app and Widgetbook moved from Flutter's Material library to `material_ui`.

A design doc notes that `material_ui` is "a Flutter fork with distinct `ThemeExtension`, `ThemeData.extensions`, and Material localization types". Why the fork was adopted, and why the UI package must not depend on it: rationale unknown.

## Decision

The app and Widgetbook import `material_ui` or `cupertino_ui`, not Flutter's libraries. `auravibes_ui` uses Flutter's own libraries and imports neither fork.

## Consequences

- `AuraTheme` is supplied by `AuraThemeScope`, not `ThemeExtension`. This was a breaking change.
- Third-party widgets that use Flutter's libraries need a bridge in the host.
- Lint rules and dependency tests enforce the boundary.

## Evidence

- `doc/architecture/package-boundaries.md`
- `docs/superpowers/specs/2026-09-24-aura-ui-import-boundary-design.md`
- `analysis_options.yaml`
- Commit `0adab56cd` refactor(ui): migrate first-party design imports (#777)
- Commit `b1c28aa20` refactor(ui)!: isolate UI package from host dependencies (#1087)
