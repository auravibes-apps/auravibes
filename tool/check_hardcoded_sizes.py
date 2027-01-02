"""Fail when a UI file gains a hard-coded size instead of a design token.

A ratchet: existing literals are recorded per file in the baseline, and a file
may only keep or lower its count. Run with --update after removing literals, or
when a new literal is intentional (the baseline diff then shows it in review).
"""

import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tool" / "hardcoded_sizes_baseline.json"
SOURCES = ("apps/auravibes_app/lib", "packages/auravibes_ui/lib", "widgetbook/lib")

# A non-zero number literal. Zero is not a size choice.
_N = r"(?:[1-9]\d*(?:\.\d+)?|0\.\d*[1-9]\d*)"
_END = r"(?=\s*[,)\];])"
PATTERNS = tuple(
    re.compile(pattern)
    for pattern in (
        # Named size arguments: width: 12, fontSize: 13, blurRadius: 4.
        r"\b(?:fontSize|size|iconSize|width|height|minWidth|minHeight|maxWidth"
        rf"|maxHeight|dimension|spacing|runSpacing|blurRadius)\s*:\s*{_N}{_END}",
        # EdgeInsets.all(8), .symmetric(horizontal: 12), Radius.circular(6).
        r"(?:\b(?:EdgeInsets(?:Directional)?|Radius|BorderRadius)\.\w+"
        r"|\b(?:padding|margin)\s*:\s*(?:const\s+)?\.\w+)"
        rf"\([^()]*?\b{_N}{_END}",
        # Private size constants, which hide literals from lint rules.
        r"\bconst\s+(?:double\s+|int\s+)?_\w*(?:Size|Width|Height|Padding"
        rf"|Radius|Spacing|Gap|Extent)\w*\s*=\s*{_N}\b",
    )
)


def count(source: str) -> int:
    """Number of hard-coded sizes in one Dart source."""
    code = re.sub(r"//[^\n]*", "", source)
    return sum(len(pattern.findall(code)) for pattern in PATTERNS)


def regressions(current: dict, baseline: dict) -> dict:
    """Files whose count is above the baseline, as {file: (allowed, found)}."""
    return {
        path: (baseline.get(path, 0), found)
        for path, found in sorted(current.items())
        if found > baseline.get(path, 0)
    }


def scan() -> dict:
    files = subprocess.check_output(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", *SOURCES],
        cwd=ROOT,
        text=True,
    ).splitlines()
    counts = {}
    for path in files:
        # Token files are where sizes are meant to be defined.
        if not path.endswith(".dart") or "/tokens/" in path:
            continue
        if path.endswith((".g.dart", ".freezed.dart", "locale_keys.dart")):
            continue
        file = ROOT / path
        if file.is_file() and (found := count(file.read_text())):
            counts[path] = found
    return counts


def main(args: list) -> int:
    current = scan()
    if "--update" in args:
        BASELINE.write_text(json.dumps(current, indent=2, sort_keys=True) + "\n")
        print(f"Recorded {sum(current.values())} hard-coded sizes.")
        return 0

    failed = regressions(current, json.loads(BASELINE.read_text()))
    for path, (allowed, found) in failed.items():
        print(f"{path}: {found} hard-coded sizes, baseline allows {allowed}.")
    if failed:
        print(
            "Use a design token (context.auraTheme.spacing, typography, "
            "interactionSizes) or AuraSpacing/AuraIconSize enums. If the literal "
            "is intentional, run: python3 tool/check_hardcoded_sizes.py --update"
        )
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
