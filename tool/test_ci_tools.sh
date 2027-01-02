#!/usr/bin/env bash
# Runs the tests for CI and validation tooling. Shared by pr.yml and ci.yml.
set -uo pipefail

status=0
dart test \
  tool/apple_build_matrix_test.dart \
  tool/changed_test_selector_test.dart \
  tool/check_fast_test.dart \
  tool/ci_summary_test.dart \
  tool/ci_workflows_test.dart \
  tool/classify_ci_changes_test.dart \
  tool/dependency_repair_workflow_test.dart \
  tool/local_preflight_test.dart \
  tool/merge_lcov_test.dart \
  tool/marionette_run_test.dart \
  tool/plan_test_shards_test.dart \
  tool/sync_object_gateway_schema_test.dart \
  tool/test_server_test.dart \
  tool/ux_capture_test.dart \
  tool/validation_evidence_test.dart \
  .agents/skills/dart-coverage-audit/bin/coverage_audit_test.dart \
  tool/check_test_credentials_test.dart || status=1

for name in agent_worktree embedded_workflow_tools flutter_pin ui_evidence; do
  dart --packages=tool/standalone_package_config.json "tool/${name}_test.dart" || status=1
done

for name in contrast_math measure; do
  dart "docs/research/ui-color-contrast/${name}_test.dart" || status=1
done

exit "$status"
