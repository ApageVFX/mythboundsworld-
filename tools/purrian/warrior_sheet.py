#!/usr/bin/env python3
"""Arkusz podgladu modelu bazowego (sylwetka Rayman).

    python warrior_sheet.py <spec.json> <katalog_wyjsciowy>
"""

import json
import sys
import numpy as np
from PIL import Image

from preview import Rig, resolve_palette, boxes_from_spec, render, SCENE_GAME

VIEWS = [("front", 0), ("tq", 34), ("side", 88), ("back", 168)]

# Lekki idle: dlonie odchylone od tulowia, glowa minimalnie w bok.
POSE = {"HandL": [0, 0, 0], "HandR": [0, 0, 0], "Head": [0, 6, 0]}


def sheet(spec, palette_id, out):
    colors = resolve_palette(spec, palette_id)
    rig = Rig(spec, POSE)
    boxes = boxes_from_spec(spec, colors, rig)
    tiles = []
    for _, yaw in VIEWS:
        tiles.append(render(boxes, size=(440, 640), yaw=yaw, pitch=10, zoom=11.0,
                            center=np.array([0, 25.0, 0]),
                            res=spec.get("grid_res", 1), scene=SCENE_GAME))
    w, h = tiles[0].size
    img = Image.new("RGB", (w * len(tiles), h), SCENE_GAME["sky_top"])
    for i, t in enumerate(tiles):
        img.paste(t, (w * i, 0))
    img.save(out)
    print("zapisano", out)


def main():
    spec = json.load(open(sys.argv[1], encoding="utf-8"))
    outdir = sys.argv[2]
    for pal in spec["palettes"]:
        sheet(spec, pal["id"], "%s/warrior_%s.png" % (outdir, pal["id"]))


if __name__ == "__main__":
    main()
