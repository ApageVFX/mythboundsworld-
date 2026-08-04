"""Siatka 4x2 w ukladzie referencyjnego zrzutu: podpis w lewym gornym rogu,
niebo, trawa, ta sama kamera dla kazdego archetypu."""
import json, sys, os
from PIL import Image, ImageDraw
import preview as P

sd, out = sys.argv[1], sys.argv[2]
man = json.load(open(sd + "/races_manifest.json", encoding="utf-8"))["races"]
TW, TH = 300, 235
tiles = []
for e in man:
    spec = json.load(open("%s/%s.json" % (sd, e["id"]), encoding="utf-8"))
    colors = P.resolve_palette(spec, spec["palettes"][0]["id"])
    rig = P.Rig(spec)
    boxes = P.boxes_from_spec(spec, colors, rig)
    res = spec.get("grid_res", 1)
    top = spec["landmarks_vu"]["ear_top"]
    im = P.render(boxes, size=(TW, TH), yaw=18, pitch=10, zoom=6.0,
                  center=[0, top / (2.0 * res), 0], res=res, scene=P.SCENE_GAME)
    d = ImageDraw.Draw(im)
    d.text((6, 4), e["name"], fill=(255, 255, 255))
    tiles.append(im)

cols = 4
rows = (len(tiles) + cols - 1) // cols
sh = Image.new("RGB", (TW * cols, TH * rows))
for i, im in enumerate(tiles):
    sh.paste(im, (TW * (i % cols), TH * (i // cols)))
sh = sh.resize((TW * cols, TH * rows), Image.LANCZOS)
sh.save(os.path.join(out, "cw_style_study.png"))
print("ok", sh.size)
