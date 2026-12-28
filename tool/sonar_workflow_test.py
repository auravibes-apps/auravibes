"""Checks the trusted PR and no-coverage Sonar workflow boundaries."""

import re
import unittest
from pathlib import Path


class SonarWorkflowTest(unittest.TestCase):
    def test_pull_request_scans_only_trusted_heads_and_fails_without_token(self):
        workflow = (Path(__file__).resolve().parent.parent / '.github/workflows/ci.yml').read_text()
        coverage = workflow.split('\n  coverage:\n', 1)[1].split('\n  sonar-without-coverage:', 1)[0]
        fallback = workflow.split('\n  sonar-without-coverage:\n', 1)[1].split('\n  server-compose:', 1)[0]
        self.assertNotIn('pull_request_target', workflow)
        for job in (coverage, fallback):
            self.assertIn('github.event.pull_request.head.repo.full_name == github.repository', job)
            self.assertIn('SONAR_TOKEN is required for same-repository pull requests.', job)
            self.assertIn('exit 1', job)
            self.assertRegex(
                job,
                r'(?m)^\s*uses: SonarSource/sonarqube-scan-action@[0-9a-f]{40} # v\d+\.\d+\.\d+$',
            )
            self.assertIn("java-version: '25'", job)
        self.assertIn("steps.check-sonar-token.outputs.token_available == 'true'", coverage)
        self.assertIn("needs.coverage.result == 'skipped'", fallback)
        self.assertIn("needs.change.outputs.run_code_checks != 'true' ||", fallback)
        self.assertIn("needs.test-plan.outputs.mode == 'none'", fallback)
        self.assertIn('sonar-without-coverage, platform-builds', workflow)

    def test_dependency_preflight_runs_in_parallel_and_gates_ci(self):
        workflow = (Path(__file__).resolve().parent.parent / '.github/workflows/ci.yml').read_text()
        change = workflow.split('\n  change:\n', 1)[1].split('\n  dependency-preflight:', 1)[0]
        preflight = workflow.split('\n  dependency-preflight:\n', 1)[1].split('\n  renovate-validation:', 1)[0]
        aggregate = workflow.split('\n  ci-success:\n', 1)[1]

        self.assertIn(
            'run_dependency_preflight: ${{ steps.platforms.outputs.run_dependency_preflight }}',
            change,
        )
        self.assertIn('run_dependency_preflight=true', change)
        self.assertIn('run_dependency_preflight="$(jq -r', change)
        self.assertNotIn('uses: ./.github/actions/setup-workspace', change)
        self.assertIn('needs: change', preflight)
        self.assertIn(
            'if: ${{ needs.change.outputs.run_dependency_preflight == \'true\' }}',
            preflight,
        )
        self.assertIn('uses: ./.github/actions/setup-workspace', preflight)
        self.assertRegex(aggregate, r'needs: \[[^\n]*\bdependency-preflight\b')
        self.assertIn("contains(needs.*.result, 'failure')", aggregate)
        self.assertIn("contains(needs.*.result, 'cancelled')", aggregate)
        self.assertIn('python3 tool/sonar_workflow_test.py', workflow)

    def test_every_ci_job_depends_on_change_job(self):
        workflow = (Path(__file__).resolve().parent.parent / '.github/workflows/ci.yml').read_text()
        job_source = workflow.split('\njobs:\n', 1)[1]
        job_parts = re.split(r'(?m)^  ([A-Za-z0-9_-]+):\n', job_source)
        job_bodies = dict(zip(job_parts[1::2], job_parts[2::2]))
        self.assertIn('change', job_bodies)

        dependencies = {}
        for job_name, body in job_bodies.items():
            match = re.search(r'(?m)^    needs:\s*(.*)$', body)
            raw_dependencies = match.group(1).strip() if match else ''
            dependencies[job_name] = tuple(
                re.findall(r'[A-Za-z0-9_-]+', raw_dependencies)
            )

        for gate in ('coverage', 'ci-success'):
            self.assertTrue({'analysis', 'lint-and-tools'}.issubset(dependencies[gate]))
        self.assertIn("needs.lint-and-tools.result == 'success'", job_bodies['coverage'])

        def depends_on_change(job_name, ancestors=()):
            if job_name == 'change':
                return True
            if job_name not in dependencies or job_name in ancestors:
                return False
            return any(
                depends_on_change(dependency, ancestors + (job_name,))
                for dependency in dependencies[job_name]
            )

        for job_name in job_bodies:
            with self.subTest(job=job_name):
                self.assertTrue(
                    depends_on_change(job_name),
                    f'{job_name} can bypass the change job',
                )


if __name__ == '__main__':
    unittest.main()
