"""Resolve the latest stable cloudflared tag to immutable build inputs."""
import hashlib
import json
import os
import re
import subprocess
from pathlib import Path


def api(path):
    return json.loads(subprocess.check_output(["gh", "api", "repos/" + path]))


def fetch(url):
    return subprocess.check_output(["curl", "-fsSL", "--proto", "=https", "--retry", "3", url])


def number(tag):
    if not re.fullmatch(r"[0-9]{4}\.[0-9]{1,2}\.[0-9]+", tag):
        raise ValueError(f"Unexpected version: {tag!r}")
    return tuple(map(int, tag.split(".")))


def resolve(release):
    version = release["tag_name"]
    number(version)
    ref = api("cloudflare/cloudflared/git/ref/tags/" + version)["object"]
    timestamp = release["published_at"]
    if ref["type"] == "tag":
        tag = api("cloudflare/cloudflared/git/tags/" + ref["sha"])
        timestamp = tag["tagger"]["date"]
        ref = tag["object"]
    commit = ref["sha"]
    if ref["type"] != "commit" or not re.fullmatch("[0-9a-f]{40}", commit):
        raise ValueError("Invalid source commit")
    mod = fetch(f"https://raw.githubusercontent.com/cloudflare/cloudflared/{commit}/go.mod")
    go = re.search(rb"^go ([0-9]+\.[0-9]+\.[0-9]+)$", mod, re.M).group(1).decode()
    versions = json.loads(fetch("https://go.dev/dl/?mode=json&include=all"))
    digest, = [f["sha256"] for v in versions if v["version"] == "go" + go and v["stable"]
               for f in v["files"] if f["filename"] == f"go{go}.linux-amd64.tar.gz"]
    src = fetch(f"https://codeload.github.com/cloudflare/cloudflared/tar.gz/{commit}")
    return dict(version=version, commit=commit, time=timestamp, go=go, go_sha256=digest,
                source_sha256=hashlib.sha256(src).hexdigest())


def main():
    release = api("cloudflare/cloudflared/releases/latest")
    version = release["tag_name"]
    if release["draft"] or release["prerelease"]:
        raise ValueError("Expected a stable release")
    baseline = json.loads(Path("baseline.json").read_text())
    if number(version) < number(baseline["version"]):
        raise ValueError("Upstream older than baseline")
    existing = api(os.environ["GITHUB_REPOSITORY"] + "/releases?per_page=100")
    for item in existing:
        tag = item["tag_name"]
        if tag == "2026.12.2" or item["draft"]:
            continue  # Original MIPS32-only release.
        if tag == "2026.12.2-r2":
            tag = "2026.12.2"
        if re.fullmatch(r"[0-9]{4}\.[0-9]{1,2}\.[0-9]+", tag) and number(tag) >= number(version):
            print(f"Already published {tag}, skipping {version}")
            return
    lock = resolve(release)
    if version == baseline["version"] and lock != baseline:
        raise ValueError("Upstream inputs differ from baseline")
    print(lock)
    with open(os.environ["GITHUB_OUTPUT"], "a") as output:
        print("lock=" + json.dumps(lock, separators=(",", ":")), file=output)
        print("version=" + version, file=output)


if __name__ == "__main__":
    main()
