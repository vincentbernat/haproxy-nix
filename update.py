#!/usr/bin/env python3
"""Update versions.json with the latest release of each supported branch."""

import base64
import json
import pathlib
import re
import urllib.request

SITE = "https://www.haproxy.org"
OUTPUT = pathlib.Path(__file__).resolve().parent / "versions.json"


def fetch(path):
    with urllib.request.urlopen(f"{SITE}{path}", timeout=30) as response:
        return response.read().decode("utf-8", errors="replace")


def supported_branches():
    """Return the supported stable branches listed on the home page."""
    branches = []
    for row in re.findall(r"<tr\b.*?</tr>", fetch("/"), re.DOTALL):
        # The branch name of the development version ends with "-dev".
        branch = re.search(r'\?p=haproxy-[\d.]+\.git">(\d+\.\d+)</a>', row)
        if branch and "(unmaintained)" not in row:
            branches.append(branch[1])
    if not branches:
        raise SystemExit("no supported branch found on the home page")
    return branches


def latest_release(branch):
    data = json.loads(fetch(f"/download/{branch}/src/releases.json"))
    version = data["latest_release"]
    digest = bytes.fromhex(data["releases"][version]["sha256"])
    return {
        "version": version,
        "hash": "sha256-" + base64.b64encode(digest).decode(),
    }


def main():
    versions = {
        branch: latest_release(branch) for branch in supported_branches()
    }
    OUTPUT.write_text(json.dumps(versions, indent=2) + "\n")
    for branch, release in versions.items():
        print(f"{branch}: {release['version']}")


if __name__ == "__main__":
    main()
