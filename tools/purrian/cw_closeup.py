import json,sys
from PIL import Image, ImageDraw
import preview as P
sd,out=sys.argv[1],sys.argv[2]
ids=sys.argv[3].split(",")
tiles=[]
for rid in ids:
    spec=json.load(open("%s/%s.json"%(sd,rid),encoding="utf-8"))
    colors=P.resolve_palette(spec,spec["palettes"][0]["id"])
    rig=P.Rig(spec)
    boxes=P.boxes_from_spec(spec,colors,rig)
    res=spec.get("grid_res",1); top=spec["landmarks_vu"]["ear_top"]
    for yaw,lbl in ((0,"front"),(35,"3/4")):
        im=P.render(boxes,size=(300,420),yaw=yaw,pitch=8,zoom=13.0,
                    center=[0,top/(2.0*res),0],bg=(34,39,46),res=res)
        ImageDraw.Draw(im).text((8,400),"%s %s"%(spec["race_name"],lbl),fill=(230,236,242))
        tiles.append(im)
sh=Image.new("RGB",(300*len(tiles),420),(34,39,46))
for i,im in enumerate(tiles): sh.paste(im,(300*i,0))
sh.save(out+"/cw_closeup.png"); print("ok")
