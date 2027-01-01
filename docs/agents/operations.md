# Agent operations

Read only the section relevant to PR base freshness, PR delivery and review, PR check monitoring, GitHub CLI merge preflight, CI failure diagnosis, Codemagic release triage, local macOS signing, database queries, or native Flutter driver control.

## PR base freshness

Before pushing a PR branch, fetch its base and compare it with the branch. Resolve conflicts and rerun affected checks when needed.

## CI failure triage

### PR check monitoring

- For a batch of PRs, record each PR's head, requested change, action taken,
  checks, and remaining blocker. Mark pending and cancelled checks separately
  from passed checks, and account for every PR before reporting completion.
- Before polling, compare `gh pr view <number> --json headRefOid` with local `git rev-parse HEAD` to avoid watching stale runs. Record the tested base and recheck the base and merge state after checks complete; report a moved base separately from passing checks.
- For a compact check snapshot, show only pending, failed, or cancelled checks:

```sh
gh pr checks <number> --json name,bucket \
  --jq '.[] | select(.bucket == "pending" or .bucket == "fail" or .bucket == "cancel") | "\(.bucket): \(.name)"'
```

- Repeat every 60 seconds while rows remain. Exit code 8 means checks are pending; empty output means no checks need attention. Use `--watch` only when full live output is useful.
- For one long workflow on the confirmed head, `gh run watch <run_id> --compact --exit-status --interval 60` can reduce repeated snapshots. Run it in a resumable session and inspect failures promptly. It watches only that run: separately check the PR head, other checks, and base/merge state.
- After a watch interruption, query current status before restarting; follow [validation policy](task-policies.md#validation).
- If job diagnostics are truncated or unavailable, retrieve the selected job's logs with `gh api repos/auravibes-apps/auravibes/actions/jobs/<job-id>/logs`. Confirm the job belongs to the PR's recorded head before using its output.
- Fetch job-level details when a check changes, fails, or needs stall diagnosis, not on every unchanged poll. With `run_id` set to the relevant run, project unfinished jobs instead of printing full job objects:
  ```sh
  gh run view "$run_id" --json jobs --jq \
    '[.jobs[] | select(.status != "completed") | {name, status, activeStep: ([.steps[]? | select(.status == "in_progress") | .name][0])}]'
  ```
- Inspect job annotations for runner allocation failures and inspect the first
  causal error in job logs before deciding whether a failure is infrastructure,
  dependency resolution, a product regression, or another cause.
- For failed app test shards, inspect `test-report-*` artifacts before fetching full runner logs:
  ```sh
  artifact_dir="$(mktemp -d)"
  gh run download "$run_id" --repo auravibes-apps/auravibes --pattern 'test-report-*' --dir "$artifact_dir"
  find "$artifact_dir" -type f -name '*.json' -exec jq -r '
    select(
      .type == "error"
      or (
        .type == "print"
        and ((.message // "") | contains("EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK"))
      )
    )
    | [.type, (.error // .message // ""), (.stackTrace // "")] | @tsv
  ' {} +
  ```
  If no cause appears, inspect `test-command.txt` and `test-plan/` for selected cases, then read the failed job logs.

- `ci success` only summarizes fan-out; inspect first failed job. When a failed
  check needs a code or workflow fix, push it promptly instead of waiting for
  unrelated jobs on the old head. New pushes cancel in-flight PR runs, so
  old-head results do not validate the new revision.
- "Scheduled validation is failing on main" issue: open the linked run, read the first failed job, and use the compare link to find the commits since the last green run. Fix forward in a normal PR, then confirm with `gh workflow run scheduled-validation.yml`; a green run closes the issue. To run the same checks on a branch first, use `gh workflow run ci.yml --ref <branch>`.
- `generated code` (PR) or `integrity` (full validation) generated drift: run `python3 tool/validation_lease.py -- fvm dart run melos run validate:generated` from a clean worktree; inspect and commit generated diff. Never hand-edit output.
- `static checks` (PR) or `integrity` (full validation) FVM drift: run `fvm use` after `.fvmrc` changes; it selects the SDK and runs `flutter pub get` by default when switching SDKs (`--skip-pub-get` skips it). CI's setup action runs Melos bootstrap before checking dependency artifact drift; do not infer bootstrap is redundant from the Pub workspace declaration. Commit `.vscode/settings.json` sync.
- Workspace setup failures are dependency/version issues; inspect pub solver output before changing Dart code.
- DCL unused-code scans production `lib`, not tests. Remove true dead code; test-only contracts or generated/route reachability need narrow, reasoned excludes only after reference review.

## PR delivery and review

Immediately before updating an existing PR branch from its base, fetch the base
and head. Compare the PR's current head and base SHAs from
`gh api repos/OWNER/REPO/pulls/NUMBER --jq '{head: .head.sha, base: .base.sha}'`
with local `HEAD` and both fetched refs. If the PR head moved, inspect and sync
it before merging. Recheck before pushing, and handle a non-fast-forward
rejection without forcing; another update can race either check.

For PR images outside Git, inspect `gh pr create --help` or `gh pr edit --help`
for `--attach`. Preview the PR body and validate local files first; `--attach`
cannot be combined with `--dry-run`. Verify the resulting PR body and hosted
images because a partial upload can still create or update the PR.

Local diff review is the default. A request to review code before creating a Draft PR authorizes review work; by itself, it does not authorize sharing the diff with an external reviewer. Do not infer consent from an installed integration or from a general request to review.

Before invoking a third-party review service, tell the user which service will receive the material and exactly what it will receive: the full diff or selected files, repository and branch, commit identifiers, and any additional comments or context. Get explicit consent for that provider and scope before sending it. If the user already named the service and explicitly authorized the exact material and scope, proceed without asking again.

Keep local and external review results separate. Report local findings independently from provider findings. If an external review is declined, skipped, or unavailable, state that status and its reason; do not count it as a completed review.

## Local validation evidence

`tool/validation_evidence.py` records a command against its Git commit and a
fingerprint of tracked changes, untracked files, renames, and deletions. The
fingerprint is a digest; source contents and command output are not stored.
Command arguments are saved in redacted form, and inherited environment
variables are never recorded. Evidence lives in the user's local state
directory, outside tracked source.

Reuse the latest matching successful result when the command, toolchain, and
source snapshot are unchanged.

Use `--toolchain-version` when the tool cannot be identified safely from its
standard version switch. Use `--redact-arg INDEX` for a command argument that
must be omitted from the saved command; indexes start at zero after `--`.
Redacted commands are not eligible for evidence reuse because their arguments
cannot be compared safely.

To gate a push on a specific local check, record it and require the latest
matching success for the current source snapshot. Run these commands
sequentially; a pending, failed, skipped, cancelled, or stale run is not a pass.
For a command wrapped by the validation lease, specify the Flutter and Dart
versions so the wrapper's Python version is not mistaken for the toolchain:

```sh
toolchain="$(fvm flutter --version --machine | python3 -c 'import json,sys; v=json.load(sys.stdin); print("Flutter " + v["frameworkVersion"] + "; Dart " + v["dartSdkVersion"])')"
python3 tool/validation_evidence.py run --reuse --toolchain-version "$toolchain" -- \
  python3 tool/validation_lease.py --label validate:quick -- fvm dart run melos run validate:quick
python3 tool/validation_evidence.py require --toolchain-version "$toolchain" -- \
  python3 tool/validation_lease.py --label validate:quick -- fvm dart run melos run validate:quick
```

`require` checks one named command; it does not select the required checks or
authorize a push. On a clean committed branch, `validate:changed` has no files
to check; choose a command that covers the committed changes. `require` rejects
redacted commands and successful runs whose source snapshots differ between the
start and end of execution. It trusts the wrapped command's exit status. If a
stopped child is hidden by a successful wrapper exit, record the same command as
skipped before requiring it.

Record an intentional skip without claiming validation, then inspect evidence
in human or machine-readable form:

```sh
cd apps/auravibes_app
python3 ../../tool/validation_evidence.py skip --reason "not applicable" -- \
  fvm dart analyze lib --fatal-infos --fatal-warnings
python3 ../../tool/validation_evidence.py list
python3 ../../tool/validation_evidence.py list --json
```

An interrupted or timed out command remains `incomplete` without a known exit
code. `cancelled` and `skipped` are separate states. `list` marks successful
results `stale` when HEAD or the source fingerprint no longer matches.

## GitHub CLI merge preflight

- `gh pr merge` has no dry-run; treat it as a remote write. Before invoking it, inspect the current head and merge requirements:
  ```sh
  gh pr view <number> --json headRefOid,mergeStateStatus,reviewDecision,reviewRequests
  ```
- Compare `headRefOid` with the reviewed commit and guard the merge with that SHA:
  ```sh
  gh pr merge <number> --match-head-commit <reviewed-head-sha>
  ```
- Stop and report when `mergeStateStatus` is `BLOCKED`, `reviewDecision` is `REVIEW_REQUIRED`, required checks are pending or failing, or required approval is absent. Requested review is not approval.
- On merge-queue branches, omit strategy flags and never use `--admin`; use the normal merge command so GitHub can queue the PR. A request to merge does not authorize bypassing the queue. When requirements remain unmet, `gh pr merge` may enable auto-merge; do not use it to probe readiness.
- Outside merge queues, use `--admin` only when the user explicitly authorizes bypassing repository requirements.

## Codemagic release triage

- Merging a `chore(release)` commit starts [the GitHub release workflow](../../.github/workflows/release.yml). Its `release` job waits for [full validation](../../.github/workflows/ci.yml), which includes all six [platform builds](../../.github/workflows/build-matrix.yml), then creates the `auravibes_app-v<version>` tag and release. Codemagic's [iOS and Android workflows](../../codemagic.yaml) listen for tags matching `auravibes_app-v*`.
- If full validation fails on the release commit, no tag is created. Rerun the failed jobs for a flake. For a real failure, fix `main`, then prepare the next patch release; the untagged version is skipped.
- Check GitHub's release run before expecting a tag or Codemagic build:

  ```sh
  gh run list --repo auravibes-apps/auravibes --workflow release.yml --limit 5
  # Set run_id to the selected run's ID from the list.
  gh run view "$run_id" --repo auravibes-apps/auravibes --json status,conclusion,url,jobs \
    --jq '{status, conclusion, url, jobs: [.jobs[] | {name, status, conclusion}]}'
  ```

- After the release job succeeds, check the tag and uploaded assets with `gh release view "$tag" --repo auravibes-apps/auravibes --json tagName,url,assets --jq '{tagName, url, assets: [.assets[].name]}'`.
- If Codemagic skips a tag, inspect the GitHub webhook delivery record first. A `202` response means Codemagic accepted the event; compare the tag's `codemagic.yaml` trigger and tag pattern before changing webhook configuration. Do not add a duplicate webhook for an event Codemagic already accepted.
- If Codemagic builds but release assets are missing, inspect the `gh release upload` step. Verify `GH_TOKEN` exists in the `github` group as a secret and has `Contents: write` for this repository. Never print or read the token value.

### Scoped database queries

- From repo root, run `fvm dart run tool/db_query.dart "SELECT ..."` to query the dev database scoped by VS Code's `DB_HASH_SOURCE`, which defaults to the current repo path. Use `--hash-source PATH` for another workspace.
- Use `--database-directory PATH` when the platform documents directory needs an override. Results print as JSON lines; a missing scoped database fails without creating a file.

## Local macOS signing

Run the macOS app locally from `apps/auravibes_app` with an Apple Development identity from your own team. If the app fails to sign with `Provisioning profile "Mac Team Provisioning Profile: me.auravibes.*" doesn't include signing certificate "Apple Development: <name> (<team>)"`, or if an unsigned build fails at runtime with `A required entitlement is not present` / `-34018` from `flutter_secure_storage`, configure a local signing override instead of editing the tracked Xcode project.

Create the gitignored `apps/auravibes_app/macos/Runner/Configs/Local.xcconfig` and set your team and identity from `security find-identity -v -p codesigning`:

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
CODE_SIGN_IDENTITY[sdk=macosx*] = Apple Development
```

`Signing.xcconfig` includes `Local.xcconfig` when present and otherwise keeps the default `DEVELOPMENT_TEAM = D2J7V42XTN`. Do not commit `Local.xcconfig` or change `project.pbxproj` for a personal team.

Unsigned or `--no-codesign` builds (`CODE_SIGNING_ALLOWED=NO` too) do not get the keychain entitlement, so keychain-backed features such as `flutter_secure_storage` and SIWC fail with `A required entitlement is not present` (`-34018`). Use a real development signing identity to test those features.

To confirm the resolved settings:

```sh
xcodebuild -project apps/auravibes_app/macos/Runner.xcodeproj -scheme dev -configuration Debug-dev -showBuildSettings | grep -E 'DEVELOPMENT_TEAM|CODE_SIGN_IDENTITY'
```

## Flutter MCP Control

- Use `dev Debug` for manual testing with the native keyboard. Use the `dev Driver` VS Code launch profile, or run from `apps/auravibes_app`: `fvm flutter run --flavor dev --dart-define=AURAVIBES_SERVER_URL=http://localhost:8080/ --dart-define=ENABLE_FLUTTER_DRIVER=true`.
- Driver mode emulates text entry; the native keyboard is unavailable. Through `mcp__dart_mcp_server__flutter_driver_command`, call `get_health`, focus and `tap` a finder, `enter_text`, then verify with `get_text` or `screenshot`. Set `appUri` when multiple apps are connected.
- Do not use driver mode to verify real iOS keyboard behavior.
