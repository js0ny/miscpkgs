#!/usr/bin/env python3
import base64
import json
import os
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from update_utils import read_url_json, require_hash, run, write_pins

PACKAGE_DIR = Path(__file__).resolve().parent
REPOSITORY = "stablyai/orca"
ASSET_NAME = "orca-server-linux-x64.tar.gz"
CHECKSUMS_NAME = "orca-server-sha256sums.txt"


def prefetch_asset(release, name):
    url = f"https://github.com/{REPOSITORY}/releases/download/{release['tag_name']}/{name}"
    assets = [asset for asset in release["assets"] if asset["name"] == name]
    if len(assets) != 1 or assets[0]["browser_download_url"] != url:
        raise ValueError(f"Expected one official asset for {name}")
    digest = assets[0]["digest"]
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest or ""):
        raise ValueError(f"Missing or invalid GitHub SHA-256 digest for {name}")

    expected_hash = "sha256-" + base64.b64encode(bytes.fromhex(digest[7:])).decode()
    result = json.loads(run("nix", "store", "prefetch-file", "--json", url))
    if require_hash(result["hash"]) != expected_hash:
        raise ValueError(f"Downloaded {name} does not match the GitHub SHA-256 digest")
    return result, digest[7:]


def main():
    headers = {}
    if token := os.environ.get("GITHUB_TOKEN"):
        headers["Authorization"] = f"Bearer {token}"
    release = read_url_json(
        f"https://api.github.com/repos/{REPOSITORY}/releases/latest", headers
    )
    tag = release["tag_name"]
    if release["draft"] or release["prerelease"] or not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        raise ValueError(f"Unexpected stable release tag: {tag!r}")

    checksums, _ = prefetch_asset(release, CHECKSUMS_NAME)
    archive, digest = prefetch_asset(release, ASSET_NAME)
    published = re.findall(
        rf"^([0-9a-f]{{64}}) [ *]{re.escape(ASSET_NAME)}$",
        Path(checksums["storePath"]).read_text(),
        re.MULTILINE,
    )
    if published != [digest]:
        raise ValueError(f"Downloaded {ASSET_NAME} does not match the release checksum list")

    pins = {"version": tag[1:], "hash": archive["hash"]}
    write_pins(PACKAGE_DIR / "pins.json", pins)
    print(f"Updated orca-server to {pins['version']}, x86_64-linux hash {pins['hash']}")


if __name__ == "__main__":
    main()
