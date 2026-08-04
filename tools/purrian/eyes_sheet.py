"""Dowod, ze kolor oczu jest w pelni wymienny: ta sama glowa, 5 presetow."""
import json, sys
from PIL import Image, ImageDraw
import preview as P

spec = json.load(open(sys.argv[1], encoding="utf-8"))
outdir = sys.argv[2]
presets = [e for e in spec["eye_colors"] if e["id"] in ("amber","jade","ice","violet","ember")]
tiles = []
for e in presets:
    colors = P.resolve_palette(spec, "ocean")
    colors["eye"] = P.hex2rgb(e["color"])
    rig = P.Rig(spec)
    boxes = P.boxes_from_spec(spec, colors, rig)
    im = P.render(boxes, size=(400, 400), yaw=14, pitch=8, zoom=15.5,
                  center=[0, 23.0, 0], res=spec.get("grid_res", 1))
    d = ImageDraw.Draw(im)
    d.text((10, 378), "%s  %s" % (e["name"], e["color"]), fill=(220, 228, 234))
    tiles.append(im)
sheet = Image.new("RGB", (400*len(tiles), 400), (38, 44, 52))
for i, im in enumerate(tiles):
    sheet.paste(im, (400*i, 0))
sheet.save("%s/purrian_eye_colors.png" % outdir)
print("ok, %d presetow" % len(tiles))
