#!/usr/bin/env python3
"""STUDIUM STYLU - osiem archetypow z referencyjnego screenshota Cube World.

To NIE sa assety gry. Zestaw stoi obok `races.py` wylacznie po to, zeby
sprawdzic, jak blisko da sie podejsc do referencji tym samym silnikiem.
Rasy Mythbounds generuje `gen_all.py` i one sa niezalezne od tego pliku.

    python cw_study.py <katalog_wyjsciowy>
"""

import json
import os
import sys

from race_lib import (part, mirrored, boxel, assemble, write_spec, VOXEL_SIZE)
import races as R
from races import Race, Ears, Muzzle, Outfit, cw_race, P


# ----------------------------------------------------- dodatkowe cechy
BASE_EXTRAS = R.build_extras          # zlapane PRZED podmiana, inaczej rekurencja


def study_extras(r):
    """Cechy, ktorych nie ma w rasach gry: grzebien jaszczura, zeby.
    Dopinane do wspolnego build_extras."""
    out = BASE_EXTRAS(r)
    hx, hy = r.head_rx, r.head
    zf = r.face_plane

    if "crest" in r.extras:
        # Grzebien: rzad kolcow wzdluz czaszki od czola po tyl.
        for i in range(4):
            h = 1.5 - i * 0.25
            out.append(part("Crest%02d" % (i + 1), "Head",
                            [-0.5, hy, zf - 1.0 - i * 1.5], [1.0, h, 1.0],
                            "accent", "Head"))
    if "teeth" in r.extras:
        # Zeby na dolnej krawedzi pyska - male biale kwadraty.
        m = r.muzzle
        n = 4
        for i in range(n):
            x = -m.width + 0.5 + i * (2.0 * m.width - 1.0) / (n - 1)
            out.append(part("Tooth%02d" % (i + 1), "Head",
                            [x - 0.25, m.cy - m.height - 0.5, zf + m.length - 0.75],
                            [0.5, 0.75, 0.5], "bone", "Head"))
    if "hat" in r.extras:
        out += boxel("HatCrown", "Head", [-hx + 0.5, hy - 1.0, -r.head_rz_back + 0.5],
                     [hx * 2 - 1.0, 2.5, r.head_rz_back + zf - 1.0], "hair", "Hair",
                     corner=1.0)
        out.append(part("HatBrim", "Head", [-hx - 1.0, hy - 1.5, -r.head_rz_back - 1.0],
                        [hx * 2 + 2.0, 0.5, r.head_rz_back + zf + 2.0], "hair", "Hair"))
    if "skulljaw" in r.extras:
        # Bez szczeki i zebow czaszka czyta sie jak puste biale pudlo.
        out.append(part("JawLine", "Head", [-hx + 0.5, hy * 0.22, zf],
                        [hx * 2 - 1.0, 0.5, 0.5], "eye_dark", "Head"))
        for i in range(5):
            x = -hx + 1.0 + i * (hx * 2 - 2.0) / 4.0
            out.append(part("SkullTooth%02d" % (i + 1), "Head",
                            [x - 0.25, hy * 0.22, zf + 0.25], [0.5, 0.75, 0.25],
                            "skin_light", "Head"))
        out.append(part("NoseHole", "Head", [-0.5, hy * 0.34, zf],
                        [1.0, 1.0, 0.5], "eye_dark", "Head"))
    if "browridge" in r.extras:
        out.append(part("Brow", "Head", [-hx + 1.0, hy * R_EYE(r) + 1.5, zf],
                        [hx * 2 - 2.0, 0.5, 0.5], "skin_dark", "Head"))
    return out


def R_EYE(r):
    return r.eye_h


def study_body(r):
    """To samo cialo co w grze, tylko z dodatkowymi cechami."""
    saved = R.build_extras
    R.build_extras = study_extras
    try:
        return R.build_body(r)
    finally:
        R.build_extras = saved


# ============================================================ ARCHETYPY ===
# Kolory zdjete z referencyjnego zrzutu na oko. Sylwetka jest wspolna -
# tak jak w oryginale, gdzie rasy roznia sie glowa i paleta, nie budowa.
SLIM = dict(torso_w=5.0, torso_d=3.0, shoulder_x=2.5, arm_out=2.0, arm_w=2.0)


def pal(pid, **kw):
    base = dict(id=pid, name=pid.capitalize())
    base.update(kw)
    return base


STUDY = [
    cw_race("study_human", "Human", "Blond czupryna, jasna skora, granatowa koszula.",
            scale=1.00, eye_style="pupil", **SLIM,
            ears=Ears(kind="round", x=4.0, y=4.5, height=2.0, depth=2.0),
            outfit=Outfit(top=0.86, sleeve=0.0, pants=1.0, boots=0.4,
                          skirt=0.0, collar=False, grow=0.5),
            extras="hair",
            palettes=[pal("human", skin="#e8b88c", skin_light="#f4cfa9", skin_dark="#b98a63",
                          belly="#f4cfa9", fur="#e8b88c", fur_light="#f4cfa9",
                          hair="#e8c24a", eye="#3f7ad2",
                          cloth="#232a38", cloth_alt="#1b2029", scarf="#232a38")]),

    cw_race("study_elf", "Elf", "Ta sama czupryna, dlugie spiczaste uszy.",
            scale=1.02, eye_style="pupil", head_rx=3.75, **SLIM,
            ears=Ears(kind="long", x=3.5, y=4.5, height=4.0, width=2.0),
            outfit=Outfit(top=0.86, sleeve=0.0, pants=1.0, boots=0.4,
                          skirt=0.0, collar=False, grow=0.5),
            extras="hair",
            palettes=[pal("elf", skin="#f2ddc6", skin_light="#fbeedd", skin_dark="#c4ac95",
                          belly="#fbeedd", fur="#f2ddc6", fur_light="#fbeedd",
                          hair="#e8c24a", eye="#3f7ad2",
                          cloth="#232a38", cloth_alt="#1b2029", scarf="#232a38")]),

    cw_race("study_dwarf", "Dwarf", "Broda zakrywa cala dolna polowe twarzy.",
            scale=0.78, eye_style="pupil", eye_h=0.52,
            torso_w=6.0, torso_d=3.5, shoulder_x=3.0, arm_out=2.0, arm_w=2.0,
            ears=Ears(kind="round", x=4.0, y=4.5, height=2.0, depth=2.0),
            outfit=Outfit(top=0.82, sleeve=0.0, pants=1.0, boots=0.5,
                          skirt=0.0, collar=False, grow=0.5),
            extras="beard hat",
            palettes=[pal("dwarf", skin="#e0a878", skin_light="#f0c096", skin_dark="#b07f52",
                          belly="#f0c096", fur="#e0a878", fur_light="#f0c096",
                          hair="#8a5a2a", eye="#3f7ad2",
                          cloth="#5a4128", cloth_alt="#42301c", scarf="#5a4128")]),

    cw_race("study_orc", "Orc", "Zielona skora, ciemna czupryna, kly.",
            scale=1.06, eye_style="pupil", eye_h=0.44,
            torso_w=5.5, torso_d=3.25, shoulder_x=2.75, arm_out=2.0, arm_w=2.0,
            ears=Ears(kind="long", x=3.75, y=4.0, height=2.5, width=1.5),
            outfit=Outfit(top=0.80, sleeve=0.0, pants=1.0, boots=0.4,
                          skirt=0.0, collar=False, grow=0.5),
            extras="hair tusks",
            palettes=[pal("orc", skin="#6f9c4a", skin_light="#8ab863", skin_dark="#4f7233",
                          belly="#8ab863", fur="#6f9c4a", fur_light="#8ab863",
                          hair="#2e2a22", eye="#e0d24a",
                          cloth="#3a4a2a", cloth_alt="#2a3620", scarf="#3a4a2a")]),

    cw_race("study_goblin", "Goblin", "Jaskrawa zielen, wielkie uszy, duzy nos.",
            scale=0.74, eye_style="pupil", **SLIM,
            head=9.0, head_rx=4.25, eye_w=2.5, eye_h=0.42,
            ears=Ears(kind="long", x=4.0, y=4.0, height=3.5, width=2.0),
            outfit=Outfit(top=0.84, sleeve=0.0, pants=1.0, boots=0.4,
                          skirt=0.0, collar=False, grow=0.5),
            extras="bignose",
            palettes=[pal("goblin", skin="#8ec24a", skin_light="#a8d968", skin_dark="#679437",
                          belly="#a8d968", fur="#8ec24a", fur_light="#a8d968",
                          hair="#4a6b28", eye="#e0d24a",
                          cloth="#4a5a2a", cloth_alt="#374420", scarf="#4a5a2a")]),

    cw_race("study_lizard", "Lizard", "Wysuniety pysk z zebami, grzebien na czaszce.",
            scale=1.00, eye_style="pupil",
            head=7.0, head_rx=3.5, head_rz_back=3.0, head_rz_front=3.0,
            face_plane=3.0, eye_w=1.5, eye_gap=2.25, eye_h=0.60,
            torso_w=5.0, torso_d=3.0, shoulder_x=2.5, arm_out=2.0, arm_w=2.0,
            muzzle=Muzzle(length=4.0, width=2.0, height=1.5, cy=2.5),
            outfit=Outfit(top=0.80, sleeve=0.0, pants=1.0, boots=0.0,
                          skirt=0.0, collar=False, grow=0.5),
            extras="crest teeth",
            palettes=[pal("lizard", skin="#4a9c4a", skin_light="#66b866", skin_dark="#337233",
                          belly="#a8d96a", fur="#4a9c4a", fur_light="#66b866",
                          hair="#337233", eye="#e0d24a",
                          cloth="#3a5a3a", cloth_alt="#2a422a", scarf="#3a5a3a")]),

    cw_race("study_undead", "Undead", "Kosciana czaszka, czarne oczodoly, lachmany.",
            scale=1.00, eye_style="hollow", head_rx=3.75, eye_w=2.0, eye_h=0.46, **SLIM,
            ears=Ears(kind="round", x=3.75, y=4.5, height=1.5, depth=1.5),
            outfit=Outfit(top=0.86, sleeve=0.0, pants=1.0, boots=0.4,
                          skirt=0.0, collar=False, grow=0.5),
            extras="skulljaw",
            palettes=[pal("undead", skin="#e6e2d4", skin_light="#f4f1e8", skin_dark="#b8b3a2",
                          belly="#f4f1e8", fur="#e6e2d4", fur_light="#f4f1e8",
                          hair="#8a8578", eye="#20242a",
                          cloth="#2a2f38", cloth_alt="#1f242b", scarf="#2a2f38")]),

    cw_race("study_frogman", "Frogman", "Plaska czaszka, ogromne oczy na wierzchu.",
            scale=0.88, eye_style="bulge",
            head=6.0, head_rx=4.5, head_ry=3.0, head_rz_back=3.0, head_rz_front=3.0,
            face_plane=3.0, eye_w=2.0, eye_gap=2.25,
            torso_w=5.0, torso_d=3.0, shoulder_x=2.5, arm_out=2.0, arm_w=2.0,
            ears=Ears(kind="fin", x=4.5, y=2.5, height=2.0, depth=1.5),
            outfit=Outfit(top=0.78, sleeve=0.0, pants=1.0, boots=0.0,
                          skirt=0.0, collar=False, grow=0.5),
            extras="",
            palettes=[pal("frogman", skin="#7cb04a", skin_light="#98c968", skin_dark="#5a8433",
                          belly="#d2e08a", fur="#7cb04a", fur_light="#98c968",
                          hair="#5a8433", eye="#f0d040",
                          cloth="#3a4a5a", cloth_alt="#2b3844", scarf="#3a4a5a")]),
]


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(outdir, exist_ok=True)
    manifest = []
    print("%-10s %6s %8s" % ("archetyp", "bryl", "wzrost"))
    print("-" * 30)
    for r in STUDY:
        doc = assemble(r, study_body(r))
        n = write_spec(doc, os.path.join(outdir, "%s.json" % r.id))
        h = doc["landmarks_vu"]["body_top"] * VOXEL_SIZE
        manifest.append({"id": r.id, "name": r.name, "height_m": round(h, 3),
                         "body_parts": n, "note": r.note,
                         "palettes": [p["id"] for p in r.palettes]})
        print("%-10s %6d %7.2fm" % (r.name, n, h))
    with open(os.path.join(outdir, "races_manifest.json"), "w", encoding="utf-8") as f:
        json.dump({"schema": "cubeforge.race-manifest.v1",
                   "default_race": "study_human", "races": manifest},
                  f, indent=2, ensure_ascii=False)


if __name__ == "__main__":
    main()
