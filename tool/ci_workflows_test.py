"""Checks the boundaries between the pull request, full, and release workflows."""

import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORKFLOWS = ROOT / '.github/workflows'


def read(name):
    return (WORKFLOWS / name).read_text()


def jobs(name):
    source = read(name).split('\njobs:\n', 1)[1]
    parts = re.split(r'(?m)^  ([A-Za-z0-9_-]+):\n', source)
    return dict(zip(parts[1::2], parts[2::2]))


def needs(body):
    match = re.search(r'(?m)^    needs:\s*(.*)$', body)
    return set(re.findall(r'[A-Za-z0-9_-]+', match.group(1))) if match else set()


class CiWorkflowsTest(unittest.TestCase):
    def assert_gate_covers_every_job(self, workflow, gate):
        bodies = jobs(workflow)
        # test-timings only records history and may fail.
        expected = set(bodies) - {gate, 'test-timings'}
        self.assertEqual(needs(bodies[gate]), expected)
        for result in ('failure', 'cancelled'):
            self.assertIn(f"contains(needs.*.result, '{result}')", bodies[gate])

    def test_pull_request_gate_covers_every_job_without_secrets(self):
        self.assert_gate_covers_every_job('pr.yml', 'ci-success')
        workflow = read('pr.yml')
        # The main ruleset requires this check name.
        self.assertIn('    name: ci success\n', workflow)
        self.assertNotIn('secrets.', workflow)
        self.assertNotIn('pull_request_target', workflow)

    def test_pull_request_tool_routing_includes_codemagic(self):
        workflow = read('pr.yml')
        condition = next(line.strip() for line in workflow.splitlines()
                         if line.strip().startswith('if grep') and 'tools=true' in line)
        for path, expected in (
            ('codemagic.yaml', 'true'),
            ('tool/example.py', 'true'),
            ('.github/workflows/example.yml', 'true'),
            ('codemagic.yaml.bak', 'false'),
            ('docs/example.md', 'false'),
        ):
            with self.subTest(path=path):
                result = subprocess.run(
                    ['bash', '-c', f'tools=false\npaths=$1\n{condition}\nprintf %s "$tools"', 'bash', path],
                    capture_output=True, text=True, check=True,
                )
                self.assertEqual(result.stdout, expected)

    def test_full_validation_never_skips_by_event_or_path(self):
        self.assert_gate_covers_every_job('ci.yml', 'full-validation-success')
        workflow = read('ci.yml')
        self.assertIn("contains(needs.*.result, 'skipped')", workflow)
        # A called workflow keeps its caller's event, so neither may matter.
        for text in ('pull_request', 'merge_group', 'github.event.'):
            self.assertNotIn(text, workflow)
        self.assertIn("steps.check-sonar-token.outputs.token_available == 'true'", workflow)

    def test_schedule_and_release_run_full_validation(self):
        call = 'uses: ./.github/workflows/ci.yml\n    secrets: inherit'
        self.assertIn(call, jobs('scheduled-validation.yml')['full'])
        release = jobs('release.yml')
        self.assertIn(call, release['full-validation'])
        self.assertEqual(needs(release['release']), {'full-validation'})

    def test_lockfile_repair_dispatches_the_required_check(self):
        self.assertIn('gh workflow run .github/workflows/pr.yml', read('lockfiles.yml'))
        self.assertIn('\n  workflow_dispatch:\n', read('pr.yml'))


if __name__ == '__main__':
    unittest.main()
