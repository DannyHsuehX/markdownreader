#!/usr/bin/env python3
"""Surface Swift compiler errors from CI build logs as GitHub check annotations.

Job logs are only readable by authenticated users, while check-run annotations
are readable on public repositories. This keeps a failing macOS build
diagnosable without storing credentials.
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path

ERROR_LINE = re.compile(
    r"^(?P<path>[^:\n]+\.swift):(?P<line>\d+):(?:\d+:)?\s*"
    r"(?:error|fatal error):\s*(?P<message>.+)$"
)


def escape(value: str) -> str:
    """Escape a workflow command message."""
    return value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def relative_path(path: str, workspace: str | None) -> str:
    """Make an absolute compiler path relative to the checked-out repository."""
    if workspace and path.startswith(workspace + os.sep):
        return path[len(workspace) + 1 :]
    return path


def main(log_names: list[str]) -> int:
    workspace = os.environ.get("GITHUB_WORKSPACE")
    emitted = 0

    for log_name in log_names:
        log = Path(log_name)
        if not log.exists():
            continue
        for raw_line in log.read_text(encoding="utf-8", errors="replace").splitlines():
            line = raw_line.strip()
            match = ERROR_LINE.match(line)
            if match:
                print(
                    "::error file={file},line={line}::{message}".format(
                        file=relative_path(match["path"], workspace),
                        line=match["line"],
                        message=escape(match["message"]),
                    )
                )
            elif line.startswith("error:") or line.startswith("fatal error:"):
                print("::error::" + escape(line.removeprefix("fatal error:").removeprefix("error:").strip()))
            else:
                continue
            emitted += 1
            if emitted >= 20:
                return 0

    if emitted == 0:
        print("::warning::No parseable Swift compiler errors were found in the logs.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
