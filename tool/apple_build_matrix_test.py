"""Verify the platform matrix preserves requested Apple builds."""

import json
import os
from pathlib import Path
import subprocess
import unittest


class AppleBuildMatrixTest(unittest.TestCase):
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
