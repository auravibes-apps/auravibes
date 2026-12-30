"""Verify the platform matrix preserves requested Apple builds."""

import json
import os
from pathlib import Path
import subprocess
import unittest


class AppleBuildMatrixTest(unittest.TestCase):
    def test_release_owns_platform_builds_on_release_push(self):
        root = Path(__file__).resolve().parent.parent
        ci = (root / '.github/workflows/ci.yml').read_text()
        release = (root / '.github/workflows/release.yml').read_text()
        platform_job = ci.split('  platform-builds:\n', 1)[1].split('\n\n  test-plan:', 1)[0]
        release_build = release.split('  build-platforms:\n', 1)[1].split('\n  release:', 1)[0]
        release_job = release.split('  release:\n', 1)[1]
        self.assertIn(
            "!(github.event_name == 'push' && github.ref == 'refs/heads/main' && "
            "contains(github.event.head_commit.message, 'chore(release)'))",
            platform_job,
        )
        self.assertIn("contains(github.event.head_commit.message, 'chore(release)')", release_build)
        self.assertIn('uses: ./.github/workflows/build-matrix.yml', release_build)
        self.assertIn('needs: build-platforms', release_job)

    def test_macos_failure_does_not_skip_ios_and_still_fails_job(self):
        workflow = (Path(__file__).resolve().parent.parent / '.github/workflows/build-matrix.yml').read_text()
        configure = workflow.split('      - name: 🏗️ Configure macOS Build\n', 1)[1].split('\n      - name:', 1)[0]
        build = workflow.split('      - name: 🏗️ Build macOS (No Codesign)\n', 1)[1].split('\n      - name:', 1)[0]
        ios = workflow.split('      - name: 🏗️ Build iOS (No Codesign)\n', 1)[1].split('\n      - name:', 1)[0]
        result = workflow.split('      - name: Check macOS build result\n', 1)[1].split('\n      - name:', 1)[0]
        self.assertIn('continue-on-error: true', configure)
        self.assertIn('continue-on-error: true', build)
        self.assertIn("steps.macos_configure.outcome == 'success'", build)
        self.assertIn("matrix.platform == 'apple'", ios)
        self.assertIn("steps.macos_configure.outcome == 'failure'", result)
        self.assertIn("steps.macos_build.outcome == 'failure'", result)
        self.assertIn('run: exit 1', result)

    def test_platform_selection(self):
        workflow = (Path(__file__).resolve().parent.parent / '.github/workflows/build-matrix.yml').read_text()
        script = workflow.split('        run: |\n', 1)[1].split('\n\n  build:', 1)[0]
        script = '\n'.join(line[10:] for line in script.splitlines())
        for platforms, expected in [
            (['ios', 'macos', 'web'], ['apple', 'web']),
            (['ios', 'web'], ['ios', 'web']),
            (['macos'], ['macos']),
            (['web'], ['web']),
        ]:
            with self.subTest(platforms=platforms):
                result = subprocess.run(
                    ['bash', '-c', script.replace(' >> "$GITHUB_OUTPUT"', '')],
                    env={**os.environ, 'PLATFORMS': json.dumps(platforms)},
                    check=True,
                    capture_output=True,
                    text=True,
                )
                self.assertEqual(json.loads(result.stdout.removeprefix('platforms=')), expected)


if __name__ == '__main__':
    unittest.main()
