#!/usr/bin/env python3
"""Run a store build only with an unambiguous STORE_MODE define."""

import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile


def file_values(data):
    if data.startswith((b"\xff\xfe", b"\xfe\xff")):
        content = data.decode("utf-16")
    else:
        content = data.decode("utf-8-sig")
    if content.strip().startswith("{"):
        pairs = json.loads(content, object_pairs_hook=list, parse_constant=reject_constant)
        return ["true" if value is True else value for key, value in pairs if key == "STORE_MODE"]

    values = []
    for line in content.split("\n"):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        match = re.fullmatch(r"([a-zA-Z_]+[a-zA-Z0-9_]*)\s*=\s*(.*)", line)
        if not match or match.group(2).startswith('"""'):
            raise ValueError("Invalid define file")
        key, value = match.groups()
        for quote in ('"', "'", "`"):
            quoted = re.fullmatch(re.escape(quote) + r"(.*)" + re.escape(quote) + r"\s*(?:#\s*.*)?", value)
            if quoted:
                value = quoted.group(1)
                break
        else:
            unquoted = re.fullmatch(r"([^#\s]*)\s*(?:\s*#\s*.*)?", value)
            if unquoted:
                value = unquoted.group(1)
        if key == "STORE_MODE":
            values.append(value)
    return values


def reject_constant(_):
    raise ValueError("Invalid JSON constant")


def main(args, temporary_directory):
    values = []
    index = 0
    file_count = 0
    while index < len(args):
        arg = args[index]
        if arg == "--":
            raise ValueError("Unsupported argument separator")
        file_option = "--dart-define-from-file"
        if arg == file_option or arg.startswith(file_option + "="):
            if arg == file_option:
                index += 1
                if index == len(args):
                    raise ValueError("Missing define file")
                path = args[index]
            else:
                path = arg[len(file_option) + 1:]
            snapshots = []
            for file_path in path.split(","):
                data = Path(file_path).read_bytes()
                values.extend(file_values(data))
                snapshot = Path(temporary_directory) / str(file_count)
                snapshot.write_bytes(data)
                snapshots.append(str(snapshot))
                file_count += 1
            paths = ",".join(snapshots)
            args[index] = paths if arg == file_option else f"{file_option}={paths}"
            index += 1
            continue
        options = ("--dart-define", "--dart-defines", "--DartDefines", "-D")
        if arg in options:
            index += 1
            if index == len(args):
                raise ValueError("Missing Dart define")
            define = args[index]
        else:
            define = next((arg[len(option) + 1:] for option in options[:-1] if arg.startswith(option + "=")), None)
            if define is None and arg.startswith("-D"):
                define = arg[2:]
            if define is None:
                index += 1
                continue
        key, separator, value = define.partition("=")
        if key == "STORE_MODE":
            values.append(value if separator else None)
        index += 1
    if values != ["true"]:
        raise ValueError("Store builds require exactly one STORE_MODE=true define")
    return subprocess.run(["flutter", *args], check=False).returncode


if __name__ == "__main__":
    try:
        with tempfile.TemporaryDirectory(prefix="store-mode-") as temporary_directory:
            sys.exit(main(sys.argv[1:], temporary_directory))
    except (OSError, UnicodeError, ValueError, TypeError):
        print("Store build rejected: invalid build inputs or Flutter unavailable", file=sys.stderr)
        sys.exit(1)
