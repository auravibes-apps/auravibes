# Validation speed plan

Goal: many PRs per hour and frequent releases. PRs get fast checks only. Full validation never blocks a merge; it runs on a schedule and blocks releases.

## Tiers

| Tier | When | Runs |
|---|---|---|
| Local | before a push, never blocking | `check:fast`, focused tests or `test:affected` |
| PR (`pr.yml`) | each push | format, imports, analysis, DCL, localization, dependencies, affected tests and goldens, generated drift when inputs change, the full app suite when `pubspec.lock` or `.fvmrc` changes |
| Scheduled (`scheduled-validation.yml`) | every 4 hours when `main` moved | everything in `ci.yml` |
| Release (`release.yml`) | each `chore(release)` merge | everything in `ci.yml`; no tag unless it passes |

`ci.yml` has no path or event conditions, so it cannot skip a check silently. A scheduled failure opens one issue with the failed jobs and the commits since the last green run. The next green run closes it.

## Accepted tradeoffs

- `main` can be broken for about one schedule interval plus the run time.
- PRs do not catch platform build, server integration, unused-code, or Sonar failures, or tests that reach a change only indirectly. Run `ci.yml` on the branch for risky changes.
- DCL rules no longer cover tests or the server. `dcl:analyze` scans only the app, engine, UI, and Widgetbook `lib` folders; the removed plugin also covered the rest. Adding the server, engine tests, and UI tests reported 467 issues, 400 of them `no-magic-number`, so widening it needs separate rules for tests first.
- There is no local validation lock and no free-disk check. Heavy checks in several worktrees can overload the machine, tests with short time limits can then time out, and two heavy commands in one worktree can overwrite the same generated or build files.
- PRs that change `pubspec.lock` or `.fvmrc` also run the full app test suite in six shards, so they take longer. Other packages' suites wait for the scheduled run.
- Two PRs that pass alone can break `main` together once "require branches to be up to date" is off.

## Remaining

1. Merge this, then confirm one PR run, one scheduled run, and one release run on GitHub. None has run there yet.
2. Turn off "Require branches to be up to date before merging" in the `main` ruleset. Keep `ci success` required.
3. Close or rebase the `renovate/genkit` and `renovate/genui` PRs.
4. After two weeks, compare against the numbers below and check how often scheduled runs fail. If most fail, move the most frequent failing check into `pr.yml`.
5. Optional: let an agent open fix PRs from the failure issue.

## Evidence (measured 2027-01-01)

Sources: shell calls in Codex, Claude Code, opencode and pi transcripts for this repo and its worktrees, and GitHub Actions runs. 181 sessions since November (nearly all December) ran validation. The analysis is scripted totals and output matching, not a read of each transcript. Hours are summed command durations: they overlap across parallel sessions and include lock waits.

### Local: 161 shell hours in total

| Command | Runs | Hours | Median | p90 | Non-zero exit |
|---|---|---|---|---|---|
| `preflight:changed` | 432 | 49.6 | 53 s | 1007 s | 53% |
| tests | 996 | 23.7 | 24 s | 139 s | 18% |
| analyze | 385 | 20.1 | 66 s | 449 s | 52% |
| `validate:changed` | 45 | 5.3 | 351 s | 1083 s | 11% |

- 158 of 159 readable preflight selections were "full". Of the classified failures, 128 were format and 36 import order.
- 269 runs in 68 sessions waited on the validation lease.
- `dart analyze` on one file took 393 to 449 s with the DCL analyzer plugin and 10 to 11 s with no plugins. The app took 469 s with both plugins and 60 s with Riverpod only. The DCL plugin is removed; its rules run in `dcl:analyze` (77 s).

### Remote: last 500 runs, 2026-12-21 to 2027-01-01

- Green PR run: median 20.5 min, p90 42.2 min. PR open to merge: median 2.8 h, p90 9 h (60 PRs).
- PR runs: 130 green, 153 failed, 97 cancelled. 22 of 70 sampled runs failed more than 8 jobs at once; `renovate/genkit` and `renovate/genui` were 21 of the last 40 failed PR runs.
- A green run with tests used 16 shards and about 117 job-minutes.
- Push runs on `main`: 75 of 118 cancelled, so `main` was often not verified after a merge.
- Test selection replayed on 30 commits of `main` after the rewrite: 19 subsets, 11 nothing, 0 full. Before it, 13 of 15 were full.
