"""Regression checks for per-worktree validation lease behavior."""

import fcntl
from contextlib import redirect_stderr
import io
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import unittest

from validation_lease import (
    DEFAULT_WAIT_TIMEOUT_SECONDS,
    LOCK_NAME,
    MINIMUM_AVAILABLE_BYTES,
    _owner_summary,
    _parse_arguments,
    _prepend_pinned_sdk_bin,
    _temp_directory_usage,
    _validation_lock_path,
    _validation_preflight,
    _wait_for_lease,
    _write_owner,
    main,
    read_active_owner,
    try_acquire,
)


class ValidationLeaseTest(unittest.TestCase):
    def test_arguments_accept_safe_label(self):
        self.assertEqual(
            _parse_arguments(
                ["--label", "validate:pr", "--", "fvm", "dart", "run"]
            ),
            (
                "validate:pr",
                DEFAULT_WAIT_TIMEOUT_SECONDS,
                ["fvm", "dart", "run"],
            ),
        )

    def test_arguments_accept_wait_timeout(self):
        self.assertEqual(
            _parse_arguments(["--wait-timeout", "45", "--", "fvm"]),
            (None, 45, ["fvm"]),
        )
        self.assertEqual(
            _parse_arguments(["--wait-timeout", "0", "--", "fvm"]),
            (None, 0, ["fvm"]),
        )

    def test_arguments_reject_unsafe_label(self):
        with self.assertRaises(ValueError):
            _parse_arguments(["--label", "run secret", "--", "fvm"])

    def test_arguments_reject_invalid_wait_timeout(self):
        for value in ("-1", "soon", "1.5"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                _parse_arguments(["--wait-timeout", value, "--", "fvm"])

    def test_arguments_keep_legacy_command_syntax(self):
        self.assertEqual(
            _parse_arguments(["--", "fvm", "dart"]),
            (None, DEFAULT_WAIT_TIMEOUT_SECONDS, ["fvm", "dart"]),
        )

    def test_owner_summary_includes_label(self):
        summary = _owner_summary(
            {
                "label": "validate:pr",
                "pid": 1,
                "host": "host",
                "cwd": "/repo",
                "started_at": "now",
            }
        )

        self.assertTrue(summary.startswith("label=validate:pr pid=1"))

    def test_pinned_sdk_bin_precedes_host_path(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            repository = Path(temp_dir)
            sdk_bin = repository / ".fvm" / "flutter_sdk" / "bin"
            sdk_bin.mkdir(parents=True)
            environment = {"PATH": "/host/dart:/usr/bin"}

            _prepend_pinned_sdk_bin(environment, repository)

            self.assertEqual(
                environment["PATH"],
                f"{sdk_bin.resolve()}{os.pathsep}/host/dart:/usr/bin",
            )

    def test_pinned_sdk_bin_is_found_from_package_directory(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            repository = Path(temp_dir)
            package = repository / "packages" / "example"
            package.mkdir(parents=True)
            sdk_bin = repository / ".fvm" / "flutter_sdk" / "bin"
            sdk_bin.mkdir(parents=True)
            environment = {"PATH": "/usr/bin"}

            _prepend_pinned_sdk_bin(environment, package)

            self.assertTrue(
                environment["PATH"].startswith(
                    f"{sdk_bin.resolve()}{os.pathsep}"
                )
            )

    def test_preflight_allows_volume_at_reserve(self):
        volume = _volume_usage(Path.cwd(), MINIMUM_AVAILABLE_BYTES)
        output = io.StringIO()

        with (
            patch("validation_lease._volume_usage", return_value=volume),
            patch("validation_lease._temp_directory_usage") as scan,
            redirect_stderr(output),
        ):
            self.assertTrue(_validation_preflight())

        self.assertIn("available", output.getvalue())
        scan.assert_not_called()

    def test_preflight_blocks_below_reserve_and_reports_temp_entries(self):
        volume = _volume_usage(Path.cwd(), MINIMUM_AVAILABLE_BYTES - 1)
        temp_usage = {
            "path": "/tmp",
            "used_bytes": 3 * 1024**3,
            "entries": [
                {"path": "/tmp/flutter_tools", "bytes": 2 * 1024**3},
            ],
        }
        output = io.StringIO()

        with (
            patch("validation_lease._volume_usage", return_value=volume),
            patch(
                "validation_lease._temp_directory_usage",
                return_value=temp_usage,
            ),
            redirect_stderr(output),
        ):
            self.assertFalse(_validation_preflight())

        self.assertIn("Validation blocked", output.getvalue())
        self.assertIn("No files were deleted", output.getvalue())
        self.assertIn("largest temp entry: 2.0 GiB flutter_tools", output.getvalue())

    def test_temp_usage_sorts_entries_largest_first(self):
        result = SimpleNamespace(
            returncode=0,
            stdout=(
                "3072\t/tmp\n"
                "1024\t/tmp/smaller\n"
                "2048\t/tmp/larger\n"
            ),
            stderr="",
        )

        with patch("validation_lease.subprocess.run", return_value=result):
            usage = _temp_directory_usage(Path("/tmp"))

        self.assertEqual(usage["used_bytes"], 3072 * 1024)
        self.assertEqual(
            [entry["path"] for entry in usage["entries"]],
            ["/tmp/larger", "/tmp/smaller"],
        )

    def test_lock_is_exclusive_until_released(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            lock_path = Path(temp_dir) / "lease"
            first_fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
            try:
                self.assertTrue(try_acquire(first_fd))
                self.assertFalse(_try_acquire_in_child(lock_path))
                fcntl.flock(first_fd, fcntl.LOCK_UN)
                self.assertTrue(_try_acquire_in_child(lock_path))
            finally:
                fcntl.flock(first_fd, fcntl.LOCK_UN)
                os.close(first_fd)

    def test_linked_worktrees_use_separate_locks(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            main_tree = Path(temp_dir) / "main"
            linked_tree = Path(temp_dir) / "linked"
            identity = ["-c", "user.name=Test", "-c", "user.email=test@example.test"]
            for command in (
                ["init", "-q", str(main_tree)],
                ["-C", str(main_tree), *identity, "commit", "-qm", "base", "--allow-empty"],
                ["-C", str(main_tree), "worktree", "add", "-q", str(linked_tree)],
            ):
                subprocess.run(["git", *command], check=True, capture_output=True)

            paths = []
            original = Path.cwd()
            try:
                for tree in (main_tree, linked_tree):
                    os.chdir(tree)
                    paths.append(_validation_lock_path())
            finally:
                os.chdir(original)

            self.assertEqual({path.name for path in paths}, {LOCK_NAME})
            self.assertNotEqual(*paths)

    def test_main_blocks_before_waiting_for_lease(self):
        with (
            patch("validation_lease._validation_preflight", return_value=False),
            patch("validation_lease._wait_for_lease") as wait,
        ):
            result = main(["--", "true"])

        self.assertEqual(result, 3)
        wait.assert_not_called()

    def test_main_returns_timeout_code_without_running_command(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            lock_path = Path(temp_dir) / "lease"
            output = io.StringIO()
            with (
                patch(
                    "validation_lease._validation_preflight", return_value=True
                ),
                patch(
                    "validation_lease._validation_lock_path",
                    return_value=lock_path,
                ),
                patch("validation_lease._wait_for_lease", return_value=False),
                patch("validation_lease.os.execvpe") as execute,
                redirect_stderr(output),
            ):
                result = main(["--wait-timeout", "0", "--", "true"])

        self.assertEqual(result, 4)
        execute.assert_not_called()

    def test_wait_times_out_without_acquiring_lease(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            lock_path = Path(temp_dir) / "lease"
            fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
            output = io.StringIO()
            try:
                with (
                    patch("validation_lease.try_acquire", return_value=False),
                    patch("validation_lease._read_owner", return_value=None),
                    patch(
                        "validation_lease.time.monotonic",
                        side_effect=[0.0, 0.0, 1.0],
                    ),
                    patch("validation_lease.time.sleep"),
                    redirect_stderr(output),
                ):
                    acquired = _wait_for_lease(fd, timeout_seconds=1)
            finally:
                os.close(fd)

        self.assertFalse(acquired)
        self.assertIn("waiting (elapsed 0s, timeout 1s)", output.getvalue())
        self.assertIn("timed out after 1s", output.getvalue())

    def test_read_active_owner_ignores_stale_metadata(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            lock_path = Path(temp_dir) / "lease"
            fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
            owner = {"pid": 1, "host": "host", "cwd": "/repo", "started_at": "now"}
            try:
                self.assertTrue(try_acquire(fd))
                _write_owner(fd, owner)
                self.assertEqual(read_active_owner(lock_path), owner)
                fcntl.flock(fd, fcntl.LOCK_UN)
                self.assertIsNone(read_active_owner(lock_path))
            finally:
                fcntl.flock(fd, fcntl.LOCK_UN)
                os.close(fd)


def _volume_usage(path, available_bytes):
    return {
        "path": str(path),
        "device": 1,
        "total_bytes": 20 * 1024**3,
        "used_bytes": 20 * 1024**3 - available_bytes,
        "available_bytes": available_bytes,
        "free_inodes": 100,
    }


def _try_acquire_in_child(lock_path):
    tool_dir = Path(__file__).resolve().parent
    code = (
        "import os, sys; "
        "sys.path.insert(0, sys.argv[2]); "
        "from validation_lease import try_acquire; "
        "fd = os.open(sys.argv[1], os.O_RDWR); "
        "print(try_acquire(fd)); "
        "os.close(fd)"
    )
    result = subprocess.run(
        [sys.executable, "-c", code, str(lock_path), str(tool_dir)],
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout.strip() == "True"


if __name__ == "__main__":
    unittest.main()
