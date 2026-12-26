#!/usr/bin/env python3
"""Asks osv.dev whether a package in one of our lock files has a known security problem.

Only names and versions of public packages are sent. Ends with 1 when something is found.
"""
import json
import pathlib
import re
import sys
import urllib.request

root = pathlib.Path(__file__).resolve().parent.parent
skip = {"node_modules", "build", ".dart_tool"}
found = {}


def add(kind, name, version, file):
    found.setdefault((kind, name, version), set()).add(str(file.relative_to(root)))


def files(name):
    return [f for f in root.rglob(name) if not skip & set(f.parts)]


for file in files("pubspec.lock"):
    for name, body in re.findall(r"^  (\w+):\n((?:    .*\n)+)", file.read_text(), re.M):
        if "source: hosted" in body:
            add("Pub", name, re.search(r'version: "(.+)"', body)[1], file)
for file in files("deno.lock"):
    for key in json.loads(file.read_text()).get("npm", {}):
        name, version = re.match(r"(@?[^@]+)@([^_]+)", key).groups()
        add("npm", name, version, file)
for file in files("package-lock.json"):
    for path, package in json.loads(file.read_text()).get("packages", {}).items():
        if path and "version" in package:
            add("npm", path.split("node_modules/")[-1], package["version"], file)

packages = sorted(found)
bad = 0
for start in range(0, len(packages), 500):
    part = packages[start : start + 500]
    body = {"queries": [{"package": {"ecosystem": k, "name": n}, "version": v} for k, n, v in part]}
    request = urllib.request.Request("https://api.osv.dev/v1/querybatch", json.dumps(body).encode(), {"content-type": "application/json"})
    with urllib.request.urlopen(request, timeout=60) as answer:
        for package, result in zip(part, json.load(answer)["results"]):
            for problem in result.get("vulns", []):
                bad += 1
                print(*package, problem["id"], *sorted(found[package]))
print(f"{len(packages)} packages looked up, {bad} known problems")
sys.exit(1 if bad else 0)
