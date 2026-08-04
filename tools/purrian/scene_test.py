import json,sys
from PIL import Image, ImageDraw
import preview as P
sd,out=sys.argv[1],sys.argv[2]
tiles=[]
for rid in sys.argv[3].split(","):
    spec=json.load(open("%s/%s.json"%(sd,rid),encoding="utf-8"))
    colors=P.resolve_palette(spec,spec["palettes"][0]["id"])
    rig=P.Rig(spec); boxes=P.boxes_from_spec(spec,colors,rig)
    res=spec.get("grid_res",1); top=spec["landmarks_vu"]["ear_top"]
    im=P.render(boxes,size=(340,440),yaw=32,pitch=14,zoom=12.5,
                center=[0,top/(2.0*res),0],res=res,scene=P.SCENE_GAME)
    ImageDraw.Draw(im).text((8,420),spec["race_name"],fill=(255,255,255))
    tiles.append(im)
sh=Image.new("RGB",(340*len(tiles),440))
for i,im in enumerate(tiles): sh.paste(im,(340*i,0))
sh.save(out+"/cw_ingame.png"); print("ok")
