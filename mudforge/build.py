#!/usr/bin/env python3
"""Baut das MudForge-Paket und das serverseitige GMCP-Angebot."""

import hashlib
import json
import pathlib
import re
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent
NAME = "Efferdland"
PLUGIN_ID = "efferdland"
DESCRIPTION = "Status und Ebenen fuer Efferdland"


def main():
    version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise SystemExit("VERSION muss aus drei durch Punkte getrennten Zahlen bestehen.")

    script = (ROOT / "efferdland.lua").read_text(encoding="utf-8")
    if not re.search(r'^\s*version\s*=\s*"' + re.escape(version) + r'"\s*,', script, re.M):
        raise SystemExit("Die Plugin-Version in efferdland.lua stimmt nicht mit VERSION ueberein.")

    package = {
        "formatVersion": 1,
        "packageId": "pkg:efferdland",
        "name": NAME,
        "version": version,
        "description": DESCRIPTION,
        "author": NAME,
        "homepage": "https://www.efferdland.de",
        "contents": ["plugins"],
        "plugins": [PLUGIN_ID],
    }
    manifest = [{
        "id": PLUGIN_ID,
        "name": NAME,
        "version": version,
        "author": NAME,
        "description": DESCRIPTION,
        "files": [],
    }]
    entries = {
        "package.json": json.dumps(package, ensure_ascii=False, indent=2) + "\n",
        "plugins/manifest.json": json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        f"plugins/{PLUGIN_ID}.lua": script,
    }
    path = ROOT / f"{NAME}.mfp"
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as bundle:
        for name, text in sorted(entries.items()):
            info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            bundle.writestr(info, text.encode("utf-8"))

    offer = {
        "client": "MudForge",
        "name": NAME,
        "version": version,
        "url": f"https://raw.githubusercontent.com/Efferdland/EL_clients/"
               f"paket-mudforge-v{version}/mudforge/{NAME}.mfp",
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "description": DESCRIPTION,
    }
    (ROOT / "offer.json").write_text(
        json.dumps(offer, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"{path.name} gebaut, Version {version}, SHA-256 {offer['sha256']}")


if __name__ == "__main__":
    main()
