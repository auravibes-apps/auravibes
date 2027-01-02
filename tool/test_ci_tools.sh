#!/usr/bin/env bash
# Runs the tests for CI and validation tooling. Shared by pr.yml and ci.yml.
set -uo pipefail

status=0
dart test \
  tool/changed_test_selector_test.dart \
  tool/check_fast_test.dart \
  tool/local_preflight_test.dart \
  tool/merge_lcov_test.dart \
  tool/marionette_run_test.dart \
  tool/check_test_credentials_test.dart || status=1

for name in \
  classify_ci_changes \
  apple_build_matrix \
  dependency_repair_workflow \
  ci_summary \
  ci_workflows \
  sync_object_gateway_schema \
  store_mode_build \
  plan_test_shards \
  validation_evidence \
  ux_capture \
  test_server \
  agent_worktree \
  check_hardcoded_sizes; do
  python3 "tool/${name}_test.py" || status=1
done

exit "$status"
