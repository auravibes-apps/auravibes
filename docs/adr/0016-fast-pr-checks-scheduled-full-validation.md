# Fast pull request checks and scheduled full validation

- Status: Accepted

## Context

The project has one maintainer. Pull request feedback should arrive quickly enough to support frequent merges.

## Decision

The PR workflow runs static checks, affected tests, and generated artifact checks when their inputs change. Keep database integration, platform builds, and full coverage in the shared full validation workflow. Scheduled validation runs that workflow on main. Release validation also uses it. The full workflow can be dispatched on a branch when a change needs earlier evidence from a check outside the PR workflow.

## Consequences

Some regressions first appear after merge. Scheduled validation tracks failures on main in a single issue so they can be fixed forward. Generator changes can still fail the PR before merge because generated artifact drift is checked there.

## References

- [PR checks](../../.github/workflows/pr.yml)
- [Scheduled validation](../../.github/workflows/scheduled-validation.yml)
- [Full validation](../../.github/workflows/ci.yml)
