#!/usr/bin/env python3
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from update_utils import require_hash, run, update_release

PACKAGE_DIR = Path(__file__).resolve().parent


def prepare(_pins, source):
    npm_hash = run(
        "nix",
        "shell",
        "--inputs-from",
        "path:.",
        "nixpkgs#prefetch-npm-deps",
        "--command",
        "prefetch-npm-deps",
        str(source / "package-lock.json"),
        env=dict(os.environ, NPM_FETCHER_VERSION="1"),
    )
    return {"npmDepsHash": require_hash(npm_hash)}


if __name__ == "__main__":
    update_release(PACKAGE_DIR, "microsoft", "playwright-cli", prepare)
