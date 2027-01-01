#!/usr/bin/env python3
"""Write CI summaries from test plan artifacts."""

import argparse
import html
import json
import os
from pathlib import Path
import shlex


def text(value):
    return "".join(
        f"&#{ord(character)};" if character in "`[]*_!|#~\\" else character
        for character in html.escape(str(value)).replace("\n", " ")
    )


def path_list(paths):
    shown = paths[:40]
    lines = ["<ul>"] + [f"<li><code>{text(path)}</code></li>" for path in shown]
    lines.append("</ul>")
    if len(paths) > len(shown):
        lines.append(f"{len(paths) - len(shown)} more paths. See full artifact below.")
    return "\n".join(lines)


def artifact_link(url, label):
    if not url:
        return f"{label}: artifact URL unavailable."
    return f'<a href="{html.escape(url, quote=True)}">{label}</a>'


def timing_lookup_summary(lookup_log):
    prefix = "Lookup metrics:"
    metrics = next(
        (
            line[len(prefix) :].strip()
            for line in lookup_log.splitlines()
            if line.startswith(prefix)
        ),
        None,
    )
    if metrics is None:
        return None

    values = {}
    for part in metrics.split():
        if "=" not in part:
            continue
        key, value = part.split("=", 1)
        try:
            values[key] = int(value)
        except ValueError:
            return None

    required = {
        "duration_ms",
        "main_runs_examined",
        "artifact_list_requests",
        "artifact_download_requests",
    }
    if not required.issubset(values):
        return None

    artifact_requests = (
        values["artifact_list_requests"] + values["artifact_download_requests"]
    )
    list_label = (
        "listing request"
        if values["artifact_list_requests"] == 1
        else "listing requests"
    )
    download_label = (
        "download"
        if values["artifact_download_requests"] == 1
        else "downloads"
    )
    return (
        f"Historical timing lookup: {values['duration_ms'] / 1000:.1f} s; "
        f"{values['main_runs_examined']} main runs examined; "
        f"{artifact_requests} artifact requests "
        f"({values['artifact_list_requests']} {list_label}, "
        f"{values['artifact_download_requests']} {download_label})."
    )


def plan_summary(manifest, matrix, timing_source, artifact_url, timing_lookup=""):
    mode = manifest["mode"]
    reason = manifest.get("reason", "")
    lines = [
        "## Test plan",
        f"Mode: {text(mode)}",
        f"Reason: {text(reason)}",
        f"Timing source: {text(timing_source)}",
    ]
    if timing_summary := timing_lookup_summary(timing_lookup):
        lines.append(timing_summary)
    if mode == "full":
        intent = (
            "Intentional full run" if reason == "non-PR run" else "Selector fallback"
        )
        lines.append(f"{intent}. The full applicable test suite will run.")
    elif mode == "none":
        lines.append("No tests were scheduled.")
    else:
        for package, paths in manifest.get("packages", {}).items():
            lines += [f"### Package: <code>{text(package)}</code>", path_list(paths)]
    for row in matrix["include"]:
        lines.append(
            f'- Package: <code>{text(row["package"])}</code>. '
            f'Shard mode: {text(row["shardMode"])}. '
            f'Shard: {text(row["shardIndex"])}/{text(row["totalShards"])}.'
        )
    lines += ["", artifact_link(artifact_url, "Full test-plan artifact")]
    return "\n".join(lines) + "\n"


def replay_command(command):
    arguments = [
        arg for arg in command["arguments"] if not arg.startswith("--file-reporter=")
    ]
    return f'(cd {shlex.quote(command["package"])} && fvm {shlex.join([command["tool"], *arguments])})'


def shard_summary(manifest, row, timing_source, commands, failed, artifact_url):
    lines = [
        "## Test shard",
        f'Mode: {text(manifest["mode"])}',
        f'Reason: {text(manifest.get("reason", ""))}',
        f"Timing source: {text(timing_source)}",
        f'Package: <code>{text(row["package"])}</code>',
        f'Shard mode: {text(row["shardMode"])}. '
        f'Shard: {text(row["shardIndex"])}/{text(row["totalShards"])}.',
    ]
    paths = (
        row.get("paths", [])
        if row["shardMode"] == "timed"
        else manifest.get("packages", {}).get(row["package"], [])
    )
    if manifest["mode"] == "full" and row["shardMode"] != "timed":
        lines.append("The full applicable package test suite uses native sharding.")
    else:
        label = (
            "Timed shard paths:"
            if row["shardMode"] == "timed"
            else "Selected paths (native sharding divides this selection):"
        )
        lines += [label, path_list(paths)]
    if failed:
        lines += [
            "### Failed shard replay",
            "Run from repository root. Package directory appears in each command.",
            "Runner-only file reporter output is omitted.",
        ]
        for command in commands:
            replay = replay_command(command)
            lines.append("<pre>" + html.escape(replay[:12000]) + "</pre>")
            if len(replay) > 12000:
                lines.append(
                    "Command truncated. Copy full command from shard report artifact."
                )
    lines += ["", artifact_link(artifact_url, "Full shard report artifact")]
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("kind", choices=["plan", "shard", "replay"])
    parser.add_argument("--plan-dir")
    parser.add_argument("--report-dir")
    args = parser.parse_args()
    if args.kind == "replay":
        report_dir = Path(args.report_dir)
        commands = [
            json.loads(path.read_text())
            for path in sorted(report_dir.glob("command-*.json"))
        ]
        (report_dir / "local-replay.txt").write_text(
            "\n".join(replay_command(command) for command in commands) + "\n"
        )
        return
    plan_dir = Path(args.plan_dir)
    manifest = json.loads((plan_dir / "changed-tests.json").read_text())
    timing_source = (plan_dir / "timing-source.txt").read_text().strip()
    if args.kind == "plan":
        timing_lookup = (plan_dir / "timing-lookup.txt").read_text()
        summary = plan_summary(
            manifest,
            json.loads((plan_dir / "matrix.json").read_text()),
            timing_source,
            os.environ.get("ARTIFACT_URL", ""),
            timing_lookup,
        )
    else:
        row = json.loads(os.environ["MATRIX_ROW"])
        report_dir = Path(args.report_dir)
        commands = [
            json.loads(path.read_text())
            for path in sorted(report_dir.glob("command-*.json"))
        ]
        summary = shard_summary(
            manifest,
            row,
            timing_source,
            commands,
            os.environ["TEST_OUTCOME"] == "failure",
            os.environ.get("ARTIFACT_URL", ""),
        )
        summary += (
            artifact_link(
                os.environ.get("PLAN_ARTIFACT_URL", ""), "Full test-plan artifact"
            )
            + "\n"
        )
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as output:
        output.write(summary)


if __name__ == "__main__":
    main()
