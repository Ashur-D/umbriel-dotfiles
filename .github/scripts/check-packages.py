#!/usr/bin/env python3
"""Fails if any package in modules.toml exists neither in the official repos nor the AUR.

Needs pacman with [multilib] enabled and synced. Warns about AUR packages that
are orphaned or flagged out of date.
"""

import json
import subprocess
import sys
import tomllib
import urllib.parse
import urllib.request

with open("home/.chezmoidata/modules.toml", "rb") as f:
    data = tomllib.load(f)

wanted: dict[str, str] = {}
for name, module in data["modules"].items():
    for pkg in module.get("packages", []):
        wanted.setdefault(pkg, f"modules.{name}")
for vendor, gpu in data["gpu"].items():
    for key in ("packages", "dkms_packages", "hybrid_packages", "multilib_packages"):
        for pkg in gpu.get(key, []):
            wanted.setdefault(pkg, f"gpu.{vendor}")

repo = set(subprocess.run(["pacman", "-Slq"], capture_output=True, text=True, check=True).stdout.split())
aur_needed = sorted(p for p in wanted if p not in repo)

aur: dict[str, dict] = {}
for i in range(0, len(aur_needed), 100):
    chunk = aur_needed[i : i + 100]
    url = "https://aur.archlinux.org/rpc/v5/info?" + urllib.parse.urlencode([("arg[]", p) for p in chunk])
    with urllib.request.urlopen(url, timeout=30) as r:
        for result in json.load(r)["results"]:
            aur[result["Name"]] = result

missing = [p for p in aur_needed if p not in aur]
for pkg in missing:
    print(f"::error::{pkg} ({wanted[pkg]}) is not in the official repos or the AUR")
for pkg, info in sorted(aur.items()):
    if info.get("Maintainer") is None:
        print(f"::warning::AUR package {pkg} ({wanted[pkg]}) is orphaned")
    if info.get("OutOfDate"):
        print(f"::warning::AUR package {pkg} ({wanted[pkg]}) is flagged out of date")

print(f"{len(wanted)} packages: {len(wanted) - len(aur_needed)} official, {len(aur)} AUR, {len(missing)} missing")
sys.exit(1 if missing else 0)
