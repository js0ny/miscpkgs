#!/usr/bin/env python3
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from update_utils import read_url_json, write_pins

PACKAGE_DIR = Path(__file__).resolve().parent
MANIFEST_URL = "https://developer-cdn.zhihu.com/zhihu-cli/releases/stable/manifest.json"


def main():
    manifest = read_url_json(MANIFEST_URL)
    cli = manifest["cli"]
    version = cli["latest_version"]
    if not version:
        raise ValueError("Missing Zhihu CLI version")
    for platform in ("linux-amd64", "linux-arm64", "darwin-amd64", "darwin-arm64"):
        artifact = cli["artifacts"][platform]
        if not artifact["url"] or not artifact["sha256"]:
            raise ValueError(f"Incomplete Zhihu CLI artifact for {platform}")
    write_pins(PACKAGE_DIR / "manifest.json", manifest)
    print(f"Updated zhihu-cli {version}")


if __name__ == "__main__":
    main()
