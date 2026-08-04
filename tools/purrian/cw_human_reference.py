#!/usr/bin/env python3
"""Jednoujeciowe studium czlowieka z referencji voxelowego RPG.

To NIE jest asset Mythbounds i nie trafia do manifestu gry. Skrypt tworzy
osobny spec JSON oraz plansze z widokiem z przodu, 3/4, boku i tylu. Widok
tylny jest swiadoma rekonstrukcja, bo material zrodlowy pokazuje tylko przod.

    python cw_human_reference.py <katalog_wyjsciowy>
"""

import json
import os
import sys

from PIL import Image, ImageDraw

from race_lib import assemble, boxel, part, write_spec
from races import Race, Outfit
import preview as P


HUMAN = Race(
    id="study_human_exact",
    name="Human reference study",
    note="Jednoujeciowe studium proporcji: wielka kwadratowa glowa, duze dlonie, krotkie nogi.",
    foot=1.0,
    shin=0.5,
    thigh=0.5,
    torso=5.0,
    neck=0.0,
    head=8.0,
    torso_w=6.5,
    torso_d=3.5,
    shoulder_x=3.25,
    shoulder_y=2.25,
    arm_out=0.5,
    arm_flare=0.0,
    arm_w=2.0,
    upper_arm=0.5,
    forearm=0.5,
    hand=3.0,
    leg_x=1.75,
    leg_w=3.0,
    foot_d=3.5,
    head_rx=3.5,
    head_ry=4.0,
    head_rz_back=3.5,
    head_rz_front=3.5,
    face_plane=3.5,
    eye_h=0.43,
    eye_w=1.5,
    eye_gap=1.75,
    eye_style="pupil",
    outfit=Outfit(),
    palettes=[{
        "id": "reference",
        "name": "Reference",
        "skin": "#edb59d",
        "skin_light": "#f7c5b0",
        "skin_dark": "#c78772",
        "belly": "#f7c5b0",
        "fur": "#edb59d",
        "fur_light": "#f7c5b0",
        "hair": "#efd12f",
        "eye": "#345bd3",
        "iris": "#345bd3",
        "eye_white": "#f6f1df",
        "line": "#2a2427",
        "cloth": "#34323e",
        "cloth_alt": "#242834",
        "cloth_skirt": "#454154",
        "cloth_light": "#c9c5bd",
        "boot": "#3b4048",
        "leather": "#1e232a",
        "accent": "#b8b4ad",
        "scarf": "#34323e",
    }],
)


def build_reference_body():
    """Bryly odczytane z jedynego widocznego ujecia referencji."""
    out = []

    # Kwadratowa glowa. Wlosy zaslaniaja krawedzie, dlatego sama twarz jest
    # nieco wezsza od zoltej sylwetki fryzury.
    out.append(part("HeadBlock", "Head", [-3.5, 0.0, -3.5], [7.0, 8.0, 7.0],
                    "skin", "Head"))

    # Pionowe oczy 1.5 x 3 voxele; niebieska zrenica siedzi blizej srodka.
    for side, sx in (("L", -1.0), ("R", 1.0)):
        x0 = sx * HUMAN.eye_gap - 0.75
        out.append(part("EyeWhite" + side, "Head", [x0, 3.25, 3.5],
                        [1.5, 3.0, 0.5], "eye_white", "Eyes"))
        pupil_x = x0 + (0.5 if side == "L" else 0.0)
        out.append(part("EyeIris" + side, "Head", [pupil_x, 3.75, 4.0],
                        [1.0, 2.0, 0.5], "iris", "Eyes"))
    out.append(part("NosePixel", "Head", [-0.25, 2.75, 3.5],
                    [0.5, 0.5, 0.5], "skin_dark", "Head"))

    # Blond czupryna: plaska czapka, wyzszy czubek, asymetryczna grzywka oraz
    # duze boczne pasma. Male schodki daja charakterystyczny pixelowy obrys.
    out += [
        *boxel("HairCap", "Head", [-4.0, 6.5, -3.5], [8.0, 1.5, 7.0],
                "hair", "Hair", corner=0.5),
        part("HairCrown", "Head", [-2.0, 8.0, -2.0], [4.0, 0.75, 4.5], "hair", "Hair"),
        part("HairTuftL", "Head", [-3.5, 8.25, -1.0], [1.75, 1.25, 3.5], "hair", "Hair"),
        part("HairTuftR", "Head", [1.5, 7.75, -1.5], [1.75, 1.0, 4.0], "hair", "Hair"),
        part("HairSideL", "Head", [-4.5, 3.5, -2.25], [2.0, 4.0, 5.75], "hair", "Hair"),
        part("HairSideR", "Head", [2.5, 3.0, -2.25], [2.0, 4.5, 5.75], "hair", "Hair"),
        part("HairFringeL", "Head", [-3.0, 5.75, 3.5], [2.25, 1.25, 0.5], "hair", "Hair"),
        part("HairFringeR", "Head", [1.25, 6.0, 3.5], [1.75, 1.0, 0.5], "hair", "Hair"),
        part("HairBack", "Head", [-4.0, 3.5, -4.0], [8.0, 4.5, 1.0], "hair", "Hair"),
    ]

    # Tunika jest jedna prosta bryla. Szary kolnierz i pas rozbijaja ciemna
    # mase dokladnie tam, gdzie widac jasne pasy na materiale zrodlowym.
    out += [
        part("Tunic", "Spine", [-3.25, 0.0, -1.75], [6.5, 5.0, 3.5], "cloth", "Outfit"),
        part("Collar", "Spine", [-1.5, 4.15, 1.75], [3.0, 0.85, 0.5],
             "cloth_light", "Outfit"),
        part("WaistBand", "Spine", [-3.25, 1.5, -1.8], [6.5, 1.1, 3.6],
             "cloth_light", "Outfit"),
        part("WaistFront", "Spine", [-2.25, 1.45, 1.8], [4.5, 1.2, 0.5],
             "accent", "Outfit"),
        part("TunicSkirt", "Spine", [-3.0, 0.0, 1.8], [6.0, 1.5, 0.5],
             "cloth_skirt", "Outfit"),
    ]

    # W referencji nie widac dlugiego ramienia: rekaw i ogromna dlon tworza
    # jeden zwarty blok zaczynajacy sie niemal na gornej krawedzi torsu.
    for side in ("L", "R"):
        out.append(part("Sleeve" + side, "UpperArm" + side,
                        [-1.0, -1.5, -1.0], [2.0, 1.5, 2.0], "cloth", "Outfit"))
        out += boxel("Hand" + side, "Hand" + side,
                     [-1.5, -3.0, -1.5], [3.0, 3.0, 3.0],
                     "skin_light", "Hands", corner=0.5)

    # Bardzo krotkie spodnie i szerokie, ciemne buty.
    for side in ("L", "R"):
        out.append(part("Pants" + side, "Thigh" + side,
                        [-1.5, -0.5, -1.5], [3.0, 0.5, 3.0],
                        "cloth_alt", "Outfit"))
        out.append(part("Leg" + side, "Shin" + side,
                        [-1.5, -0.5, -1.5], [3.0, 0.5, 3.0],
                        "cloth_alt", "Outfit"))
        out.append(part("BootUpper" + side, "Foot" + side,
                        [-1.5, -0.5, -1.5], [3.0, 0.5, 3.5],
                        "boot", "Outfit"))
        out.append(part("BootSole" + side, "Foot" + side,
                        [-1.5, -1.0, -1.5], [3.0, 0.5, 3.5],
                        "leather", "Outfit"))
    return out


def render_sheet(spec, outdir):
    colors = P.resolve_palette(spec, "reference")
    rig = P.Rig(spec)
    boxes = P.boxes_from_spec(spec, colors, rig)
    top = spec["landmarks_vu"]["body_top"] + 1.5
    views = (("front", 0), ("three_quarter", 32), ("side", 82), ("back", 180))
    tiles = []
    for label, yaw in views:
        image = P.render(boxes, size=(360, 440), yaw=yaw, pitch=8, zoom=15.0,
                         center=[0, top / 2.0, 0], scene=P.SCENE_GAME)
        ImageDraw.Draw(image).text((10, 416), label, fill=(255, 255, 255))
        image.save(os.path.join(outdir, "human_reference_%s.png" % label))
        tiles.append(image)
    sheet = Image.new("RGB", (360 * len(tiles), 440), P.SCENE_GAME["sky_top"])
    for index, image in enumerate(tiles):
        sheet.paste(image, (360 * index, 0))
    sheet.save(os.path.join(outdir, "human_reference_sheet.png"))
    return tiles[0]


def render_comparison(source_path, rendered_front, outdir):
    """Wycina pierwsze pole 4x2 z dostarczonej planszy i stawia obok modelu."""
    source = Image.open(source_path).convert("RGB")
    cell = source.crop((0, 0, source.width // 4, source.height // 2))
    cell = cell.crop((int(cell.width * 0.10), int(cell.height * 0.06),
                      int(cell.width * 0.90), int(cell.height * 0.99)))
    cell = cell.resize((360, int(cell.height * 360 / cell.width)), Image.Resampling.LANCZOS)
    canvas = Image.new("RGB", (720, 440), (126, 190, 236))
    canvas.paste(cell, ((360 - cell.width) // 2, (440 - cell.height) // 2))
    canvas.paste(rendered_front, (360, 0))
    draw = ImageDraw.Draw(canvas)
    draw.text((12, 12), "dostarczona referencja", fill=(255, 255, 255))
    draw.text((372, 12), "rekonstrukcja voxelowa", fill=(255, 255, 255))
    canvas.save(os.path.join(outdir, "human_reference_comparison.png"))


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(outdir, exist_ok=True)
    spec = assemble(HUMAN, build_reference_body())
    bone_ids = {bone["id"] for bone in spec["bones"]}
    orphan_parts = [body_part["name"] for body_part in spec["body_parts"]
                    if body_part["bone"] not in bone_ids]
    if orphan_parts:
        raise ValueError("Bryly bez kosci: %s" % orphan_parts)
    path = os.path.join(outdir, "study_human_exact.json")
    write_spec(spec, path)
    spec_only = "--spec-only" in sys.argv[2:]
    if not spec_only:
        front = render_sheet(spec, outdir)
        source_path = next((arg for arg in sys.argv[2:]
                            if arg != "--spec-only" and os.path.isfile(arg)), None)
        if source_path:
            render_comparison(source_path, front, outdir)
    print(json.dumps({
        "spec": path,
        "body_parts": len(spec["body_parts"]),
        "bones": len(spec["bones"]),
        "orphan_parts": len(orphan_parts),
        "body_height_vu": spec["landmarks_vu"]["body_top"],
        "note": "back view reconstructed from the single front reference",
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
