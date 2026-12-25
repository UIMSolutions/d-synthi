#!/usr/bin/env python3
"""Erzeugt dub-sources.json (Quellen für flatpak-builder) aus ../dub.selections.json.

flatpak-builder baut ohne Netzwerk. Jede dub-Abhängigkeit wird deshalb vorab als Archiv geladen
und beim Bauen mit `dub add-local` angemeldet. Nach jeder Änderung an dub.selections.json ausführen.
"""
import hashlib, json, pathlib, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
selections = sorted(json.loads((HERE.parent / "dub.selections.json").read_text())["versions"].items())

def source(item):
    name, version = item
    if isinstance(version, dict):
        raise SystemExit(f"{name}: path/repository selections are not supported")
    url = f"https://code.dlang.org/packages/{name}/{urllib.parse.quote(version, safe='')}.zip"
    request = urllib.request.Request(url, headers={"User-Agent": "flatpak-dub-sources/1.0"})
    with urllib.request.urlopen(request, timeout=60) as response:
        sha = hashlib.sha256(response.read()).hexdigest()
    return {"type": "archive", "url": url, "sha256": sha,
            "dest": f"dub-packages/{name}-{version}", "archive-type": "zip"}

with ThreadPoolExecutor(4) as pool:
    sources = list(pool.map(source, selections))
commands = ["set -e"] + [f"dub add-local dub-packages/{n}-{v} {v}" for n, v in selections]
sources.append({"type": "script", "dest-filename": "dub-add-local.sh", "commands": commands})
(HERE / "dub-sources.json").write_text(json.dumps(sources, indent=2) + "\n")
print(f"dub-sources.json: {len(selections)} packages")
