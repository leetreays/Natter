#!/usr/bin/env python3
"""Stage only the installed, validated V5 export. Never stage old trials or ZIPs."""
import subprocess
import sys
from pathlib import Path

from install_avatar_collection import ROOT, validate


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def main():
    if len(sys.argv) != 2:
        print("Usage: python3 tools/stage_avatar_collection.py <approved-v5-zip>")
        return 2
    try:
        if git("diff", "--cached", "--name-only", "-z"):
            raise ValueError("There are already staged changes. Review those before staging the collection.")
        files = validate(Path(sys.argv[1]))
        for name, data in files.items():
            path = ROOT / name
            if path.is_symlink() or not path.is_file() or path.read_bytes() != data:
                raise ValueError(f"Installed file differs from approved ZIP: {name}")
        git("add", "--", *sorted(files))
        staged = set(git("diff", "--cached", "--name-only", "-z").decode().split("\0")) - {""}
        if not staged.issubset(files):
            raise ValueError("Unexpected staged paths. Review git status before committing.")
        print(f"PASS: {len(staged)} approved files staged; unrelated files excluded.")
        print("Review git diff --cached --stat before committing.")
        return 0
    except (OSError, ValueError, KeyError, TypeError, subprocess.CalledProcessError) as exc:
        print(f"STOP: {exc}")
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
