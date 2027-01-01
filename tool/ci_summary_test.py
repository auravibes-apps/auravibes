import unittest
import html
import json
import os
from pathlib import Path
import shlex
import subprocess
import tempfile

import ci_summary


class CiSummaryTest(unittest.TestCase):
    def test_affected_lists_packages_paths_and_native_shards(self):
        summary = ci_summary.plan_summary(
            {
                "mode": "affected",
                "reason": "reverse import impact",
                "packages": {
                    "apps/app": ["test/a_test.dart"],
                    "packages/core": ["test/b_test.dart"],
                },
            },
            {
                "include": [
                    {
                        "package": "apps/app",
                        "shardMode": "native",
                        "shardIndex": 0,
                        "totalShards": 3,
                    }
                ]
            },
            "fixed shard fallback",
            "https://example.test/plan",
            "Lookup metrics: duration_ms=1840 main_runs_examined=2 "
            "artifact_list_requests=1 artifact_download_requests=1\n",
        )
        for text in [
            "apps/app",
            "test/a_test.dart",
            "packages/core",
            "test/b_test.dart",
            "native",
            "fixed shard fallback",
            (
                "Historical timing lookup: 1.8 s; 2 main runs examined; "
                + "2 artifact requests (1 listing request, 1 download)."
            ),
            "https://example.test/plan",
        ]:
            self.assertIn(text, html.unescape(summary))

    def test_full_and_none_explain_intent_and_fallback(self):
        for mode, reason, expected in [
            ("full", "non-PR run", "Intentional full run"),
            ("full", "selector failed", "Selector fallback"),
            ("full", "Global input changed: pubspec.yaml", "Selector fallback"),
            ("none", "No executable test input.", "No tests were scheduled"),
        ]:
            with self.subTest(mode=mode, reason=reason):
                summary = ci_summary.plan_summary(
                    {"mode": mode, "reason": reason, "packages": {}},
                    {"include": []},
                    "fixed shard fallback",
                    "",
                )
                self.assertIn(expected, summary)
                self.assertIn(reason, summary)
                if mode == "full":
                    self.assertIn("full applicable test suite", summary)

    def test_paths_are_bounded_and_html_escaped(self):
        paths = ["test/<script>`evil</script>_test.dart"] + [
            f"test/{i}_test.dart" for i in range(60)
        ]
        summary = ci_summary.plan_summary(
            {"mode": "affected", "reason": "<unsafe>", "packages": {"app": paths}},
            {"include": []},
            "fixed",
            "https://example.test/full",
        )
        self.assertNotIn("<script>", summary)
        self.assertIn("&lt;script&gt;", summary)
        self.assertIn("more paths", summary)
        self.assertIn("https://example.test/full", summary)
        self.assertNotIn("test/59_test.dart", summary)

    def test_replay_preserves_exact_arguments_and_quotes_paths(self):
        for arguments in [
            [
                "test",
                "--coverage",
                "--total-shards=3",
                "--shard-index=1",
                "test/a_test.dart",
            ],
            ["test", "--coverage", "test/a test.dart", "test/quote's_test.dart"],
        ]:
            with self.subTest(arguments=arguments):
                command = ci_summary.replay_command(
                    {
                        "package": "apps/app",
                        "tool": "flutter",
                        "arguments": arguments
                        + ["--file-reporter=json:/runner/temp/report.json"],
                    }
                )
                self.assertTrue(command.startswith("(cd apps/app && fvm flutter test "))
                self.assertNotIn("/runner", command)
                self.assertEqual(shlex.split(command[1:-1])[5:], arguments)

    def test_failed_native_and_timed_shards_show_exact_replay(self):
        for mode in ["fixed", "timed"]:
            with self.subTest(mode=mode):
                args = ["test", "--coverage", "test/a_test.dart"]
                if mode == "fixed":
                    args += ["--total-shards=3", "--shard-index=1"]
                command = {"package": "app", "tool": "flutter", "arguments": args}
                summary = ci_summary.shard_summary(
                    {
                        "mode": "affected",
                        "reason": "reverse import impact",
                        "packages": {"app": ["test/a_test.dart"]},
                    },
                    {
                        "package": "app",
                        "shardMode": mode,
                        "shardIndex": 1,
                        "totalShards": 3,
                        "paths": ["test/a_test.dart"],
                    },
                    "main run 123",
                    [command],
                    True,
                    "https://example.test/report",
                )
                self.assertIn(
                    ci_summary.replay_command(command), html.unescape(summary)
                )
                self.assertIn("Failed shard replay", summary)
                self.assertIn("main run 123", summary)
                self.assertIn("https://example.test/report", summary)

    def test_replay_cli_writes_complete_command_without_summary_environment(self):
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory)
            command = {
                "package": "packages/core",
                "tool": "dart",
                "arguments": ["test", "--coverage=coverage", "test/a_test.dart"],
            }
            (report / "command-core.json").write_text(json.dumps(command))
            subprocess.run(
                [
                    "python3",
                    str(Path(ci_summary.__file__)),
                    "replay",
                    "--report-dir",
                    directory,
                ],
                check=True,
            )
            self.assertEqual(
                (report / "local-replay.txt").read_text(),
                ci_summary.replay_command(command) + "\n",
            )


if __name__ == "__main__":
    unittest.main()
