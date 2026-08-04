#!/usr/bin/env python3
"""Rysuje wszystkie rasy obok siebie we WSPOLNEJ skali.

Wspolna skala jest tu istotna: proporcje miedzy rasami to polowa projektu,
a kazda rasa wyrenderowana osobno wyglada tak samo duza.

    python lineup.py <katalog_ze_specami> <katalog_wyjsciowy> [yaw]
"""

import json
import os
import sys
import numpy as np
from PIL import Image, ImageDraw

import preview as P

TILE_W, TILE_H = 300, 620
BG = (34, 39, 46)


def main():
    specdir, outdir = sys.argv[1], sys.argv[2]
    yaw = float(sys.argv[3]) if len(sys.argv) > 3 else 24.0
    manifest = json.load(open(os.path.join(specdir, "races_manifest.json"), encoding="utf-8"))
    entries = manifest["races"]

    tallest = max(e["height_m"] for e in entries)
    tiles = []
    for e in entries:
        spec = json.load(open(os.path.join(specdir, "%s.json" % e["id"]), encoding="utf-8"))
        colors = P.resolve_palette(spec, spec["palettes"][0]["id"])
        rig = P.Rig(spec, {"UpperArmL": [3, 0, 5], "UpperArmR": [3, 0, -5],
                           "ForearmL": [-7, 0, 2], "ForearmR": [-7, 0, -2]})
        boxes = P.boxes_from_spec(spec, colors, rig)
        res = spec.get("grid_res", 1)
        top = spec["landmarks_vu"]["ear_top"]
        # Wspolna skala: najwyzsza rasa wypelnia kafelek, reszta proporcjonalnie.
        zoom = 9.6 * (tallest / 2.25)
        im = P.render(boxes, size=(TILE_W, TILE_H), yaw=yaw, pitch=10,
                      zoom=zoom, center=[0, top / (2.0 * res), 0], bg=BG, res=res)
        d = ImageDraw.Draw(im)
        d.text((8, TILE_H - 30), e["name"], fill=(238, 242, 246))
        d.text((8, TILE_H - 16), "%.2f m   %d bryl" % (e["height_m"], e["body_parts"]),
               fill=(150, 162, 174))
        tiles.append(im)

    cols = 5
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (TILE_W * cols, TILE_H * rows), BG)
    for i, im in enumerate(tiles):
        sheet.paste(im, (TILE_W * (i % cols), TILE_H * (i // cols)))
    path = os.path.join(outdir, "races_lineup.png")
    sheet.save(path)
    print("zapisano", path)


if __name__ == "__main__":
    main()
