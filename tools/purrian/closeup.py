import json, sys
from PIL import Image, ImageDraw
import preview as P
spec = json.load(open(sys.argv[1], encoding="utf-8"))
colors = P.resolve_palette(spec, sys.argv[3] if len(sys.argv) > 3 else "ocean")
rig = P.Rig(spec)
boxes = P.boxes_from_spec(spec, colors, rig)
views = [("front", 0, 4), ("3/4", 35, 18), ("gora-bok", 55, 38), ("tyl", 155, 20)]
tiles=[]
for lbl, yaw, pitch in views:
    im = P.render(boxes, size=(430, 430), yaw=yaw, pitch=pitch, zoom=17.5,
                  center=[0, 23.5, 0], res=spec.get("grid_res", 1))
    ImageDraw.Draw(im).text((10, 408), lbl, fill=(230,236,240))
    tiles.append(im)
sh = Image.new("RGB", (430*len(tiles), 430), (38,44,52))
for i,im in enumerate(tiles): sh.paste(im, (430*i,0))
sh.save(sys.argv[2]+"/purrian_head_closeup.png"); print("ok")
