"""Exercise dependency repair with isolated local repositories."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parent.parent
WORKFLOW = ROOT / '.github/workflows/lockfiles.yml'


def command(*args, cwd, env=None, check=True):
    return subprocess.run(args, cwd=cwd, env=env, check=check, text=True, capture_output=True)


def run_block(marker, end):
    source = WORKFLOW.read_text().split(marker, 1)[1].split(end, 1)[0]
    return '\n'.join(line[10:] for line in source.splitlines())


class DependencyRepairWorkflowTest(unittest.TestCase):
    def test_repair_push_and_incompatible_resolution(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            remote = root / 'remote.git'
            work = root / 'work'
            command('git', 'init', '--bare', str(remote), cwd=root)
            command('git', 'clone', str(remote), str(work), cwd=root)
            command('git', 'config', 'user.name', 'Fixture', cwd=work)
            command('git', 'config', 'user.email', 'fixture@example.invalid', cwd=work)
            (work / '.vscode').mkdir()
            (work / '.vscode/settings.json').write_text('{}\n')
            (work / 'pubspec.lock').write_text('packages: {}\n')
            command('git', 'add', '.', cwd=work)
            command('git', 'commit', '-m', 'fixture', cwd=work)
            command('git', 'push', 'origin', 'HEAD:refs/heads/fixture', cwd=work)
            output = root / 'output'
            env = {**os.environ, 'GITHUB_OUTPUT': str(output), 'PR_HEAD_REF': 'fixture'}
            script = run_block('          PR_HEAD_REF: ${{ github.event.pull_request.head.ref }}\n        run: |\n', '\n\n  dispatch-ci:')

            (work / 'pubspec.lock').write_text('packages: {}\nsdks: {}\n')
            command('bash', '-e', '-c', script, cwd=work, env=env)
            self.assertIn('changed=true', output.read_text())
            pushed = command('git', '--git-dir', str(remote), 'show', 'fixture:pubspec.lock', cwd=root)
            self.assertEqual(pushed.stdout, 'packages: {}\nsdks: {}\n')
            self.assertIn("needs.repair.outputs.changed == 'true'", WORKFLOW.read_text())
            fake_bin = root / 'bin'
            fake_bin.mkdir()
            fake_gh = fake_bin / 'gh'
            fake_gh.write_text('#!/bin/sh\nprintf "%s\\n" "$*" > "$DISPATCH_RECORD"\n')
            fake_gh.chmod(0o755)
            dispatch = WORKFLOW.read_text().split('        run: gh workflow run ', 1)[1].splitlines()[0]
            dispatch_env = {**env, 'PATH': f'{fake_bin}{os.pathsep}{os.environ["PATH"]}',
                            'GITHUB_REPOSITORY': 'fixture/repo', 'DISPATCH_RECORD': str(root / 'dispatch')}
            command('bash', '-e', '-c', 'gh workflow run ' + dispatch, cwd=work, env=dispatch_env)
            self.assertIn('--repo fixture/repo --ref fixture', (root / 'dispatch').read_text())

            output.write_text('')
            command('bash', '-e', '-c', script, cwd=work, env=env)
            self.assertIn('changed=false', output.read_text())

            # The workflow runs bootstrap before this block, so resolution errors stop the repair.
            self.assertLess(WORKFLOW.read_text().index('Melos Bootstrap'), WORKFLOW.read_text().index('Commit dependency repair'))
            package = work / 'package'
            package.mkdir()
            (package / 'pubspec.yaml').write_text(
                "name: dependency_fixture\nenvironment:\n  sdk: '>=3.0.0 <4.0.0'\n"
                "dependencies:\n  collection: '<1.0.0'\n"
            )
            (work / 'pubspec.yaml').write_text(
                "name: fixture\nenvironment:\n  sdk: '>=3.0.0 <4.0.0'\n"
                "dependencies:\n  collection: ^1.19.0\n"
                "  dependency_fixture:\n    path: package\n"
            )
            dart = ROOT / '.fvm/flutter_sdk/bin/dart'
            env['DART_PATH'] = str(dart)
            failed = command('bash', '-e', '-c', '"$DART_PATH" pub get --offline\n' + script,
                             cwd=work, env=env, check=False)
            self.assertNotEqual(failed.returncode, 0)
            self.assertIn('version solving failed', failed.stderr)
            self.assertEqual(command('git', '--git-dir', str(remote), 'show', 'fixture:pubspec.lock', cwd=root).stdout, 'packages: {}\nsdks: {}\n')


if __name__ == '__main__':
    unittest.main()
