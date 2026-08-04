#!/usr/bin/env python3
"""Weryfikacja: renderuje zbroje z LICZB, ktore naprawde siedza w
purrian_gear_library.gd - nie z osobnej kopii w Pythonie.

Parsuje wywolania seg(...) z GDScriptu, mapuje je przez fit-boxy ze speca
i rysuje. Jesli obrazek wyglada dobrze, to znaczy ze wartosci wpisane do gry
sa poprawne. Dodatkowo sprawdza, czy zaden segment nie ucieka poza skorupe.
"""

import json
import re
import sys
import numpy as np
from PIL import Image

import preview as P

SEG = re.compile(
    r'seg\(\s*"([^"]+)"\s*,\s*\[([-\d., ]+)\]\s*,\s*\[([-\d., ]+)\]\s*,'
    r'\s*\[([-\d., ]+)\]\s*,\s*"([^"]+)"((?:\s*,\s*[\w.]+)*)\s*\)'
)
FUNC = re.compile(r'static func (\w+)\((.*?)\)\s*->\s*Dictionary:(.*?)(?=\nstatic func |\Z)', re.S)
SLOT = re.compile(r'"slot"\s*:\s*"([^"]+)"')
SLOT_FMT = re.compile(r'"slot"\s*:\s*"([a-z_]+)%s"')
PAL = re.compile(r'"palette"\s*:\s*\{([^}]*)\}')


def parse_library(path):
    src = open(path, encoding="utf-8").read()
    out = {}
    for m_fn in FUNC.finditer(src):
        name, args, body = m_fn.group(1), m_fn.group(2), m_fn.group(3)
        if name in ("seg", "guard_set", "retint"):
            continue
        m = SLOT.search(body)
        fmt = SLOT_FMT.search(body)
        sides = ["l", "r"] if ("side" in args and fmt) else [None]
        palette = {}
        pm = PAL.search(body)
        if pm:
            for k, v in re.findall(r'"(\w+)"\s*:\s*"(\w+)"', pm.group(1)):
                palette[k] = v
        segs = []
        for m_seg in SEG.finditer(body):
            sname, sx, sy, sz, color, extra = m_seg.groups()
            f = lambda t: [float(v) for v in t.split(",")]
            tail = [v.strip() for v in extra.split(",") if v.strip()]
            def arg(i, default):
                if i >= len(tail):
                    return default
                v = tail[i]
                if v == "true":
                    return True
                if v == "false":
                    return False
                return float(v)
            segs.append({"name": sname, "x": f(sx), "y": f(sy), "z": f(sz),
                         "color": color, "emission": arg(0, 0.0),
                         "chamfer": arg(1, 0.0), "steps": int(arg(2, 2)),
                         "round_y": bool(arg(3, False))})
        for side in sides:
            slot_id = (fmt.group(1) + side) if side else m.group(1)
            out[slot_id] = {"palette": palette, "segments": segs}
    return out


def _ring(lo, size, cut, steps):
    out = []
    inset = cut * steps
    out.append((np.array([lo[0]+inset, lo[1], lo[2]]),
                np.array([size[0]-2*inset, size[1], size[2]])))
    for k in range(steps):
        zi = cut * (steps - k)
        slab = np.array([cut, size[1], size[2]-2*zi])
        out.append((np.array([lo[0]+cut*k, lo[1], lo[2]+zi]), slab))
        out.append((np.array([lo[0]+size[0]-cut*(k+1), lo[1], lo[2]+zi]), slab))
    return out


def expand(lo, size, cut, steps, round_y):
    """Ta sama dekompozycja co PurrianEquipment.emit_segment."""
    while steps > 0 and min(size) <= 2 * cut * steps:
        steps -= 1
    if cut <= 0 or steps <= 0:
        return [(lo, size)]
    total = cut * steps
    if not round_y:
        return _ring(lo, size, cut, steps)
    out = _ring([lo[0], lo[1]+total, lo[2]],
                [size[0], size[1]-2*total, size[2]], cut, steps)
    for k in range(steps):
        ins = cut * (steps - k)
        cap = np.array([size[0]-2*ins, cut, size[2]-2*ins])
        out.append((np.array([lo[0]+ins, lo[1]+cut*k, lo[2]+ins]), cap))
        out.append((np.array([lo[0]+ins, lo[1]+size[1]-cut*(k+1), lo[2]+ins]), cap))
    return out


def build(spec, rig, colors, library):
    boxes, problems = [], []
    for slot_id, gear in library.items():
        s = spec["equipment_slots"].get(slot_id)
        if s is None:
            problems.append("%s: slot nie istnieje w specyfikacji" % slot_id)
            continue
        R, T = rig.socket[s["socket"]]
        mn = np.array(s["fit_min"], float) - s["shell"]
        size = np.array(s["fit_size"], float) + 2 * s["shell"]
        for seg in gear["segments"]:
            lo = mn + np.array([seg["x"][0], seg["y"][0], seg["z"][0]]) * size
            hi = mn + np.array([seg["x"][1], seg["y"][1], seg["z"][1]]) * size
            role = gear["palette"].get(seg["color"], seg["color"])
            col = colors.get(role)
            if col is None:
                problems.append("%s/%s: nieznana rola koloru '%s'" % (slot_id, seg["name"], role))
                col = (255, 0, 255)
            over = np.maximum(lo - (mn + size), 0) + np.maximum(mn - hi, 0)
            if over.max() > 1.6:
                problems.append("%s/%s: wychodzi %.2f VU poza skorupe"
                                % (slot_id, seg["name"], over.max()))
            for blo, bsz in expand(lo, hi - lo, seg["chamfer"], seg["steps"],
                                   seg["round_y"]):
                boxes.append((R, T + R @ (np.array(blo) + np.array(bsz) / 2),
                              np.array(bsz), col, seg["emission"] > 0))
    return boxes, problems


def main():
    spec = json.load(open(sys.argv[1], encoding="utf-8"))
    lib = parse_library(sys.argv[2])
    outdir = sys.argv[3]
    colors = P.resolve_palette(spec, spec["palettes"][0]["id"])
    pose = {"UpperArmL": [4, 0, 6], "UpperArmR": [4, 0, -6],
            "ForearmL": [-8, 0, 2], "ForearmR": [-8, 0, -2]}
    rig = P.Rig(spec, pose)

    gear_boxes, problems = build(spec, rig, colors, lib)
    hid = P.hidden_for(spec, [k for k in lib if k in spec["equipment_slots"]])
    hid.discard("Head")
    body = P.boxes_from_spec(spec, colors, rig, hidden=hid)

    print("slotow z biblioteki: %d, segmentow: %d" % (len(lib), len(gear_boxes)))
    if problems:
        print("PROBLEMY:")
        for p in problems:
            print("  -", p)
    else:
        print("OK: kazdy segment mapuje sie na istniejacy slot, kolor i miesci sie w skorupie")

    res = spec.get("grid_res", 1)
    tiles = [P.render(body + gear_boxes, yaw=y, res=res) for y in (0, 32, 82, 160)]
    sheet = Image.new("RGB", (520 * len(tiles), 700), (38, 44, 52))
    for i, im in enumerate(tiles):
        sheet.paste(im, (520 * i, 0))
    sheet.save("%s/gear_%s.png" % (outdir, spec["race_id"]))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
