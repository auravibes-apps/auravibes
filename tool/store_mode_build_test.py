import json
import os
from pathlib import Path
import shlex
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parent.parent
WRAPPER = ROOT / "tool/store_mode_build.py"


class StoreModeBuildTest(unittest.TestCase):
    def test_build_and_upload_only_after_valid_arguments(self):
        cases = [
            (["--dart-define=STORE_MODE=true"], True),
            (["--dart-define", "STORE_MODE=true"], True),
            ([], False),
            (["--dart-define=STORE_MODE=false"], False),
            (["--dart-define=STORE_MODE=True"], False),
            (["--dart-define=STORE_MODE"], False),
            (["--dart-define=STORE_MODE=true", "--dart-define=STORE_MODE=true"], False),
            (["--dart-define=STORE_MODE=true", "--dart-define=STORE_MODE=false"], False),
            (["--dart-define=STORE_MODE=true", "-DSTORE_MODE=false"], False),
            (["--dart-define=STORE_MODE=true", "--dart-defines=STORE_MODE=false"], False),
            (["--dart-define=STORE_MODE=true", "--DartDefines=STORE_MODE=false"], False),
            (["-DSTORE_MODE=true"], True),
            (["--dart-defines=STORE_MODE=true"], True),
            (["--dart-define=STORE_MODE=true", "--"], False),
        ]
        with tempfile.TemporaryDirectory() as temp:
            directory = Path(temp)
            flutter = directory / "flutter"
            flutter.write_text('#!/bin/sh\nprintf built > "$MARKER"\n')
            flutter.chmod(0o755)
            env = {**os.environ, "PATH": f"{temp}:{os.environ['PATH']}", "MARKER": str(directory / "marker")}
            for arguments, valid in cases:
                with self.subTest(arguments=arguments):
                    marker = directory / "marker"
                    marker.unlink(missing_ok=True)
                    result = subprocess.run(
                        ["sh", "-c", 'python3 "$1" build ipa "${@:2}" && printf uploaded >> "$MARKER"', "sh", str(WRAPPER), *arguments],
                        env=env,
                        executable="/bin/bash",
                        capture_output=True,
                        text=True,
                    )
                    self.assertEqual(result.returncode == 0, valid, result.stderr)
                    self.assertEqual(marker.read_text() if marker.exists() else "", "builtuploaded" if valid else "")

    def test_define_files(self):
        cases = [
            ('{"STORE_MODE": true, "OTHER": "secret"}', [], True),
            ('{"STORE_MODE": "true"}', [], True),
            ('STORE_MODE="true" # comment\nOTHER=value', [], True),
            ('OTHER=value', ["--dart-define=STORE_MODE=true"], True),
            ('{"STORE_MODE": false}', [], False),
            ('{"STORE_MODE": true, "STORE_MODE": true}', [], False),
            ('STORE_MODE=true\nSTORE_MODE=false', [], False),
            ('{"STORE_MODE": true}', ["--dart-define=STORE_MODE=true"], False),
            ('{"STORE_MODE": true', [], False),
            ('STORE_MODE=true\ninvalid', [], False),
        ]
        with tempfile.TemporaryDirectory() as temp:
            directory = Path(temp)
            flutter = directory / "flutter"
            flutter.write_text('#!/bin/sh\nprintf built > "$MARKER"\n')
            flutter.chmod(0o755)
            env = {**os.environ, "PATH": f"{temp}:{os.environ['PATH']}", "MARKER": str(directory / "marker")}
            for contents, extra, valid in cases:
                with self.subTest(contents=contents):
                    marker = directory / "marker"
                    marker.unlink(missing_ok=True)
                    define_file = directory / "defines"
                    define_file.write_text(contents)
                    result = subprocess.run(
                        ["python3", str(WRAPPER), "build", "ipa", "--dart-define-from-file", str(define_file), *extra],
                        env=env, capture_output=True, text=True,
                    )
                    self.assertEqual(result.returncode == 0, valid, result.stderr)
                    self.assertEqual(marker.exists(), valid)
                    self.assertNotIn("secret", result.stderr)

    def assert_workflow_builds_use_gate(self, source):
        parsed = subprocess.run(
            ["ruby", "-rpsych", "-rjson", "-e", "puts JSON.generate(Psych.safe_load(STDIN.read, aliases: true))"],
            input=source, capture_output=True, text=True, check=True,
        )
        workflows = json.loads(parsed.stdout)["workflows"]

        def scripts(value):
            if isinstance(value, dict):
                for key, child in value.items():
                    if key == "script" and isinstance(child, str):
                        yield child
                    elif key == "scripts" and isinstance(child, list):
                        for item in child:
                            if isinstance(item, str):
                                yield item
                            else:
                                yield from scripts(item)
                    else:
                        yield from scripts(child)
            elif isinstance(value, list):
                for child in value:
                    yield from scripts(child)

        found = set()

        def commands(script):
            lexer = shlex.shlex(script.replace("\\\n", ""), posix=True, punctuation_chars=";&|()\n")
            lexer.whitespace = " \t\r"
            command = []
            for token in list(lexer) + ["\n"]:
                if all(char in ";&|()\n" for char in token):
                    if command:
                        yield command
                    command = []
                else:
                    command.append(token)

        def check_commands(script, workflow):
            # Static check: dynamic shell expansion, sourced scripts and indirect commands are outside its scope.
            value_options = {
                "-d", "--device-id", "--wrap-column", "--packages",
                "--local-engine-src-path", "--local-engine", "--local-engine-host",
                "--local-web-sdk", "--debug-logs-dir",
            }
            for command in commands(script):
                executable = Path(command[0]).name
                if executable in ("sh", "bash", "zsh"):
                    for index, argument in enumerate(command[1:], 1):
                        if argument.startswith("-") and not argument.startswith("--") and "c" in argument[1:] and index + 1 < len(command):
                            check_commands(command[index + 1], workflow)
                            break
                flutter = command[1:] if executable == "fvm" else command
                if flutter and Path(flutter[0]).name == "flutter":
                    arguments = flutter[1:]
                    while arguments and arguments[0].startswith("-"):
                        arguments = arguments[2:] if arguments[0] in value_options else arguments[1:]
                    self.assertNotIn(arguments[:2], (["build", "ipa"], ["build", "appbundle"]), f"Ungated build in {workflow}: {command}")
                if "../../tool/store_mode_build.py" in command:
                    self.assertEqual(command[:3], ["python3", "../../tool/store_mode_build.py", "build"])
                    self.assertGreaterEqual(len(command), 4)
                    self.assertIn(command[3], ("ipa", "appbundle"))
                    self.assertEqual(command.count("--dart-define=STORE_MODE=true"), 1)
                    found.add((workflow, command[3]))

        for workflow, definition in workflows.items():
            for script in scripts(definition):
                check_commands(script, workflow)
        self.assertLessEqual({("release-ios", "ipa"), ("release-android", "appbundle")}, found)

    def test_checked_in_store_builds_use_the_gate(self):
        self.assert_workflow_builds_use_gate((ROOT / "codemagic.yaml").read_text())

    def test_workflow_check_rejects_ungated_builds_and_commented_gate(self):
        source = (ROOT / "codemagic.yaml").read_text()
        for changed in (
            source.replace('          echo "Building iOS IPA..."', '          flutter build ipa --release\n          echo "Building iOS IPA..."'),
            source.replace('          echo "Building Android AAB..."', '          flutter build appbundle --release\n          echo "Building Android AAB..."'),
            source.replace('script: dart run tool/generate_marketing_screenshots.dart --flutter=flutter', 'script: flutter build ipa'),
            source.replace('          echo "Building iOS IPA..."', '          true && flutter build ipa\n          echo "Building iOS IPA..."'),
            source.replace('          echo "Building iOS IPA..."', "          bash -c 'flutter build ipa'\n          echo \"Building iOS IPA...\""),
            source.replace('          echo "Building iOS IPA..."', "          bash -lc 'fvm flutter build appbundle'\n          echo \"Building iOS IPA...\""),
            source.replace('          echo "Building iOS IPA..."', '          flutter --no-version-check build ipa\n          echo "Building iOS IPA..."'),
            source.replace('      - *script_setup_environment', '      - flutter build ipa\n      - *script_setup_environment', 1),
            source.replace('          python3 ../../tool/store_mode_build.py build ipa', '          # python3 ../../tool/store_mode_build.py build ipa'),
            source.replace('--dart-define=STORE_MODE=true', '--dart-define=STORE_MODE=false', 1),
        ):
            with self.subTest(changed=changed[:80]), self.assertRaises(AssertionError):
                self.assert_workflow_builds_use_gate(changed)

    def test_workflow_check_accepts_comments_and_quoted_yaml_scripts(self):
        source = (ROOT / "codemagic.yaml").read_text()
        source = source.replace(
            'script: dart run tool/generate_marketing_screenshots.dart --flutter=flutter',
            'script: "dart run tool/generate_marketing_screenshots.dart --flutter=flutter"',
        )
        source = source.replace(
            '          echo "Building iOS IPA..."',
            '          # flutter build ipa\n          echo "Building iOS IPA..."',
        )
        source = source.replace('          echo "Building iOS IPA..."', '          echo flutter build ipa\n          echo "Building iOS IPA..."')
        self.assert_workflow_builds_use_gate(source)

    def test_workflow_check_handles_flutter_global_option_values(self):
        source = (ROOT / "codemagic.yaml").read_text()
        marker = '          echo "Building iOS IPA..."'
        for option in (
            "-d", "--device-id", "--wrap-column", "--packages",
            "--local-engine-src-path", "--local-engine", "--local-engine-host",
            "--local-web-sdk", "--debug-logs-dir",
        ):
            with self.subTest(option=option):
                ungated = source.replace(marker, f"          fvm flutter {option} ios build ipa\n{marker}")
                with self.assertRaises(AssertionError):
                    self.assert_workflow_builds_use_gate(ungated)
                non_build = source.replace(marker, f"          flutter {option} build ipa\n{marker}")
                self.assert_workflow_builds_use_gate(non_build)
        for option in ("--device-id=ios", "-dios", "--no-version-check --device-id ios"):
            with self.subTest(option=option):
                ungated = source.replace(marker, f"          flutter {option} build appbundle\n{marker}")
                with self.assertRaises(AssertionError):
                    self.assert_workflow_builds_use_gate(ungated)

    def test_multiple_define_files_and_missing_file(self):
        with tempfile.TemporaryDirectory() as temp:
            directory = Path(temp)
            flutter = directory / "flutter"
            flutter.write_text("#!/bin/sh\nexit 0\n")
            flutter.chmod(0o755)
            first = directory / "first"
            second = directory / "second"
            first.write_text('STORE_MODE=true')
            second.write_text('OTHER=value')
            env = {**os.environ, "PATH": f"{temp}:{os.environ['PATH']}"}
            command = ["python3", str(WRAPPER), "build", "ipa", f"--dart-define-from-file={first},{second}"]
            self.assertEqual(subprocess.run(command, env=env, capture_output=True).returncode, 0)
            second.write_text('STORE_MODE=false')
            self.assertNotEqual(subprocess.run(command, env=env, capture_output=True).returncode, 0)
            second.unlink()
            self.assertNotEqual(subprocess.run(command, env=env, capture_output=True).returncode, 0)


if __name__ == "__main__":
    unittest.main()
