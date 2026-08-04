#!/usr/bin/env python3
"""Generuje specyfikacje wszystkich ras + manifest.

    python gen_all.py <katalog_wyjsciowy>

Kazda rasa laduje w <katalog>/<race_id>.json, a lista w races_manifest.json.
"""

import json
import os
import sys

from race_lib import assemble, write_spec, VOXEL_SIZE
from races import RACES


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(outdir, exist_ok=True)
    manifest = []
    total = 0
    print("%-14s %7s %7s %8s  %s" % ("rasa", "bryl", "slotow", "wzrost", "sylwetka"))
    print("-" * 92)
    for r in RACES:
        from races import build_body
        doc = assemble(r, build_body(r))
        path = os.path.join(outdir, "%s.json" % r.id)
        n = write_spec(doc, path)
        total += n
        h = doc["landmarks_vu"]["body_top"] * VOXEL_SIZE
        manifest.append({
            "id": r.id,
            "name": r.name,
            "spec": "res://data/races/%s.json" % r.id,
            "height_m": round(h, 3),
            "body_parts": n,
            "note": r.note,
            "palettes": [p["id"] for p in r.palettes],
        })
        print("%-14s %7d %7d %7.2fm  %s"
              % (r.name, n, len(doc["equipment_slots"]), h, r.note[:44]))
    print("-" * 92)
    print("%-14s %7d" % ("RAZEM", total))

    mpath = os.path.join(outdir, "races_manifest.json")
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump({"schema": "cubeforge.race-manifest.v1",
                   "default_race": "purrianie",
                   "races": manifest}, f, indent=2, ensure_ascii=False)
    print("manifest:", mpath)


if __name__ == "__main__":
    main()
