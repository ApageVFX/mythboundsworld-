#!/usr/bin/env python3
"""Podglad modelu Purrianina wprost ze specyfikacji JSON.

Rasteryzuje bryly algorytmem malarza (sortowanie scian po glebokosci),
plaskie cieniowanie per sciana. Zero zaleznosci poza PIL/numpy.
"""

import json
import math
import sys
import numpy as np
from PIL import Image, ImageDraw

SS = 3  # supersampling


def rotx(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def roty(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rotz(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def euler(rx, ry, rz):
    return rotz(rz) @ roty(ry) @ rotx(rx)


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


class Rig:
    """Buduje macierze swiata dla kazdej kosci i socketu."""

    def __init__(self, spec, pose=None):
        self.spec = spec
        self.world = {}
        pose = pose or {}
        for b in spec["bones"]:
            bid, par = b["id"], b["parent"]
            off = np.array(b["offset_vu"], dtype=float)
            r = [math.radians(v) for v in b["rotation_deg"]]
            if bid in pose:
                r = [r[i] + math.radians(pose[bid][i]) for i in range(3)]
            R = euler(*r)
            if par:
                pR, pT = self.world[par]
                self.world[bid] = (pR @ R, pT + pR @ off)
            else:
                self.world[bid] = (R, off)
        self.socket = {}
        for s in spec["sockets"]:
            R, T = self.world[s["bone"]]
            self.socket[s["id"]] = (R, T + R @ np.array(s["offset_vu"], dtype=float))


def resolve_palette(spec, palette_id):
    pal = next(p for p in spec["palettes"] if p["id"] == palette_id)
    col = dict(spec["fixed_colors"])
    col.update({k: v for k, v in pal.items() if k not in ("id", "name")})
    base = hex2rgb(col["scarf"])
    col.setdefault("scarf_light", "#%02x%02x%02x" % mix(base, 1.25))
    col.setdefault("scarf_dark", "#%02x%02x%02x" % mix(base, 0.72))
    return {k: hex2rgb(v) for k, v in col.items()}


def boxes_from_spec(spec, colors, rig, hidden=()):
    out = []
    for p in spec["body_parts"]:
        if p["name"] in hidden or p["group"] in hidden:
            continue
        R, T = rig.world[p["bone"]]
        mn = np.array(p["min"], dtype=float)
        sz = np.array(p["size"], dtype=float)
        out.append((R, T + R @ (mn + sz / 2), sz, colors.get(p["color"], (255, 0, 255)),
                    p["color"] in spec["emissive_roles"]))
    return out


def shell_box(spec, rig, slot_id, grow=None, color=(200, 210, 214), inset=0.0):
    s = spec["equipment_slots"][slot_id]
    R, T = rig.socket[s["socket"]]
    g = s["shell"] if grow is None else grow
    mn = np.array(s["fit_min"], dtype=float) - g + inset
    sz = np.array(s["fit_size"], dtype=float) + 2 * g - 2 * inset
    return (R, T + R @ (mn + sz / 2), sz, color, False)


FACES = [
    ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
    ((0, 0, -1), [(1, 0, 0), (0, 0, 0), (0, 1, 0), (1, 1, 0)]),
    ((1, 0, 0), [(1, 0, 1), (1, 0, 0), (1, 1, 0), (1, 1, 1)]),
    ((-1, 0, 0), [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)]),
    ((0, 1, 0), [(0, 1, 1), (1, 1, 1), (1, 1, 0), (0, 1, 0)]),
    ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
]

LIGHT = np.array([-0.45, 0.78, 0.44])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

# Cube World oglada sie w slonecznym swiecie na trawie, a nie na czarnym tle.
# Plaskie cieniowanie na ciemnym tle splaszcza kazdy model - stad presety
# prezentacji, zeby porownanie bylo uczciwe.
SCENE_GAME = dict(sky_top=(126, 190, 236), sky_bottom=(186, 222, 246),
                  ground=(108, 178, 74), ground_dark=(84, 148, 58),
                  key=1.18, fill=0.52, shadow=True)
SCENE_STUDIO = dict(sky_top=(38, 44, 52), sky_bottom=(38, 44, 52),
                    ground=None, ground_dark=None, key=1.0, fill=0.42, shadow=False)


def render(boxes, size=(520, 700), yaw=28, pitch=12, zoom=17.0,
           center=np.array([0, 17.0, 0]), bg=(38, 44, 52), res=1, outline=False,
           scene=None):
    sc = dict(SCENE_STUDIO)
    if scene:
        sc.update(scene)
    zoom = zoom / res
    center = np.array(center, dtype=float) * res
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGB", (W, H), sc["sky_top"])
    dr = ImageDraw.Draw(img, "RGBA")
    # niebo: pionowy gradient
    if sc["sky_top"] != sc["sky_bottom"]:
        for yy in range(H):
            t = yy / float(H)
            c = tuple(int(sc["sky_top"][i] * (1 - t) + sc["sky_bottom"][i] * t) for i in range(3))
            dr.line([(0, yy), (W, yy)], fill=c)
    ground_y = None
    if sc["ground"]:
        ground_y = H * 0.53 + center[1] * zoom * SS
        dr.rectangle([0, ground_y, W, H], fill=sc["ground"])
        for i in range(6):
            yy = ground_y + i * (H - ground_y) / 6.0
            dr.line([(0, yy), (W, yy)], fill=sc["ground_dark"], width=SS)
    if sc["shadow"] and ground_y is not None:
        rw = 5.5 * zoom * SS
        dr.ellipse([W / 2 - rw, ground_y - rw * 0.28, W / 2 + rw, ground_y + rw * 0.28],
                   fill=(60, 118, 46))
    V = rotx(math.radians(pitch)) @ roty(math.radians(yaw))
    quads = []
    for R, C, S, col, emis in boxes:
        for n, corners in FACES:
            wn = R @ np.array(n, dtype=float)
            pts = []
            for cx, cy, cz in corners:
                lp = (np.array([cx, cy, cz], dtype=float) - 0.5) * S
                pts.append(V @ (R @ lp + C - center))
            vn = V @ wn
            if vn[2] <= 0.02:
                continue
            lam = float(np.dot(wn, LIGHT))
            sh = sc["fill"] + (sc["key"] - sc["fill"]) * max(0.0, lam) + 0.10 * max(0.0, wn[1])
            if emis:
                sh = max(sh, 1.15)
            c = mix(col, sh)
            depth = float(np.mean([p[2] for p in pts]))
            scr = [(W / 2 + p[0] * zoom * SS, H * 0.53 - p[1] * zoom * SS) for p in pts]
            quads.append((depth, scr, c))
    quads.sort(key=lambda q: q[0])
    for _, scr, c in quads:
        # Obrys per bryla to tylko pomoc przy debugowaniu. Przy setkach klockow
        # tworzy szum, ktorego w Godocie nie ma - domyslnie wylaczony.
        edge = (mix(c, 0.80) + (255,)) if outline else (c + (255,))
        dr.polygon(scr, fill=c + (255,), outline=edge)
    return img.resize(size, Image.LANCZOS)


# --------------------------------------------------------- demo ekwipunku
def demo_equipment(spec, rig, colors):
    """Zestaw startowy 'Straz Purrian'.

    Kazdy element wychodzi z fit-boxa slotu i jest tylko CIETY na segmenty.
    Dzieki temu nic nie przenika ciala i wszystko trafia w kosc bez recznego
    dobierania wspolrzednych - to jest cala idea tego systemu.
    """
    metal, dark = colors["metal"], colors["metal_dark"]
    leath, gem, acc = colors["leather"], colors["gem"], colors["accent"]
    b = []

    def fit(slot_id):
        s = spec["equipment_slots"][slot_id]
        mn = np.array(s["fit_min"], float) - s["shell"]
        mx = mn + np.array(s["fit_size"], float) + 2 * s["shell"]
        return s["socket"], mn, mx

    def seg(socket, x, y, z, color, emis=False):
        """Segment podany ZAKRESAMI (x0,x1),(y0,y1),(z0,z1) w ukladzie socketu."""
        R, T = rig.socket[socket]
        c = np.array([(x[0] + x[1]) / 2, (y[0] + y[1]) / 2, (z[0] + z[1]) / 2])
        s = np.array([x[1] - x[0], y[1] - y[0], z[1] - z[0]])
        return (R, T + R @ c, s, color, emis)

    # ---- HELM ---------------------------------------------------------
    # Fit-box glowy to -5.5..5.5 x -5..4 x -5..5 wzgledem SOCKET_Head.
    # Oczy siedza w pasie y -0.3..2.1, pysk w -2.9..-0.3 -> te pasy zostaja puste.
    sk, mn, mx = fit("helmet")
    b += [
        seg(sk, (mn[0], mx[0]), (2.6, mx[1]), (mn[2], mx[2]), metal),          # czasza
        seg(sk, (mn[0], mx[0]), (2.1, 2.7), (3.2, mx[2]), dark),               # rondo nad oczami
        seg(sk, (mn[0], mx[0]), (-2.2, 2.6), (mn[2], mn[2] + 2.2), metal),     # tyl
        seg(sk, (-0.8, 0.8), (-1.6, 2.4), (mx[2] - 0.9, mx[2] + 0.3), dark),   # nosal
        seg(sk, (-1.0, 1.0), (mx[1], mx[1] + 1.6), (mn[2] + 1.5, mx[2] - 1.5), acc),  # grzebien
    ]
    for s0, s1 in ((mn[0], mn[0] + 1.8), (mx[0] - 1.8, mx[0])):               # policzki
        b += [seg(sk, (s0, s1), (-2.6, 2.6), (mn[2] + 1.0, mx[2] - 0.6), metal),
              seg(sk, (s0 - 0.2, s1 + 0.2), (-2.6, -1.8), (mn[2] + 1.0, mx[2] - 0.6), acc)]

    # ---- NAPIERSNIK ----------------------------------------------------
    sk, mn, mx = fit("chest")
    b += [
        seg(sk, (mn[0], mx[0]), (mn[1], mx[1]), (mx[2] - 1.8, mx[2]), metal),       # przod
        seg(sk, (mn[0] + 0.4, mx[0] - 0.4), (mn[1] + 0.4, mx[1]), (mn[2], mn[2] + 1.6), dark),
        seg(sk, (mn[0], mx[0]), (mx[1] - 1.0, mx[1]), (mn[2], mx[2]), dark),        # kolnierz
        seg(sk, (mn[0], mx[0]), (mn[1], mn[1] + 0.9), (mx[2] - 2.2, mx[2] + 0.1), acc),
        seg(sk, (-1.2, 1.2), (mn[1] + 1.2, mx[1] - 1.4), (mx[2], mx[2] + 0.7), dark),
        seg(sk, (-0.7, 0.7), (mx[1] - 3.0, mx[1] - 1.6), (mx[2] + 0.4, mx[2] + 1.0), gem, True),
    ]

    # ---- PAS -----------------------------------------------------------
    sk, mn, mx = fit("belt")
    b += [seg(sk, (mn[0], mx[0]), (mn[1], mx[1]), (mn[2], mx[2]), leath),
          seg(sk, (-1.1, 1.1), (mn[1] - 0.3, mx[1] + 0.3), (mx[2], mx[2] + 0.5), acc)]

    # ---- NARAMIENNIKI ---------------------------------------------------
    for s in ("shoulder_l", "shoulder_r"):
        sk, mn, mx = fit(s)
        b += [seg(sk, (mn[0], mx[0]), (mx[1] - 1.8, mx[1]), (mn[2], mx[2]), metal),
              seg(sk, (mn[0] + 0.5, mx[0] - 0.5), (mx[1] - 3.2, mx[1] - 1.7), (mn[2] + 0.5, mx[2] - 0.5), metal),
              seg(sk, (mn[0] + 0.9, mx[0] - 0.9), (mx[1], mx[1] + 0.7), (mn[2] + 0.9, mx[2] - 0.9), acc)]

    # ---- KARWASZE / REKAWICE / PIERSCIENIE ------------------------------
    for s in ("bracer_l", "bracer_r"):
        sk, mn, mx = fit(s)
        b += [seg(sk, (mn[0], mx[0]), (mn[1], mx[1]), (mn[2], mx[2]), dark),
              seg(sk, (mn[0] - 0.15, mx[0] + 0.15), (mx[1] - 0.7, mx[1]), (mn[2] - 0.15, mx[2] + 0.15), acc)]
    for s in ("glove_l", "glove_r"):
        sk, mn, mx = fit(s)
        b += [seg(sk, (mn[0], mx[0]), (mn[1], mx[1]), (mn[2], mx[2]), leath),
              seg(sk, (mn[0] - 0.15, mx[0] + 0.15), (mx[1] - 0.9, mx[1]), (mn[2] - 0.15, mx[2] + 0.15), dark)]
    for s in ("ring_l", "ring_r"):
        b.append(shell_box(spec, rig, s, color=acc))

    # ---- BUTY -----------------------------------------------------------
    for s in ("boot_l", "boot_r"):
        sk, mn, mx = fit(s)
        b += [seg(sk, (mn[0], mx[0]), (mn[1] + 1.1, mx[1] - 0.9), (mn[2] + 0.6, mx[2] - 0.9), leath),
              seg(sk, (mn[0], mx[0]), (mn[1], mn[1] + 1.1), (mn[2], mx[2]), dark),        # podeszwa
              seg(sk, (mn[0] + 0.3, mx[0] - 0.3), (mn[1] + 1.1, mn[1] + 2.6), (mx[2] - 1.6, mx[2]), dark),
              seg(sk, (mn[0] - 0.2, mx[0] + 0.2), (mx[1] - 0.9, mx[1]), (mn[2] + 0.4, mx[2] - 0.7), acc)]

    # ---- PLASZCZ ---------------------------------------------------------
    sk, mn, mx = fit("back")
    b += [seg(sk, (mn[0], mx[0]), (mn[1], mx[1]), (mn[2], mx[2]), colors["scarf_dark"]),
          seg(sk, (mn[0] - 0.4, mx[0] + 0.4), (mx[1] - 1.0, mx[1]), (mn[2] - 0.4, mx[2] + 0.2), colors["scarf"])]
    return b


def hidden_for(spec, slots):
    out = set()
    for s in slots:
        for h in spec["equipment_slots"][s]["hides"]:
            grp, _, name = h.partition(".")
            if name in ("*", ""):
                out.add(grp)
            elif name.endswith("*"):
                pref = name[:-1]
                for p in spec["body_parts"]:
                    if p["name"].startswith(pref):
                        out.add(p["name"])
            else:
                out.add(name)
    return out


def main():
    spec = json.load(open(sys.argv[1], encoding="utf-8"))
    outdir = sys.argv[2]
    colors = resolve_palette(spec, "ocean")

    pose_idle = {
        "UpperArmL": [4, 0, 6], "UpperArmR": [4, 0, -6],
        "ForearmL": [-8, 0, 2], "ForearmR": [-8, 0, -2],
    }
    rig = Rig(spec, pose_idle)

    naked = boxes_from_spec(spec, colors, rig)
    gear_slots = ["helmet", "chest", "belt", "shoulder_l", "shoulder_r",
                  "bracer_l", "bracer_r", "glove_l", "glove_r",
                  "boot_l", "boot_r", "ring_l", "ring_r", "back"]
    hid = hidden_for(spec, gear_slots)
    # helm zaslania czubek glowy, ale twarz musi zostac
    hid.discard("Head")
    body_g = boxes_from_spec(spec, colors, rig, hidden=hid)
    geared = body_g + demo_equipment(spec, rig, colors)

    res = spec.get("grid_res", 1)
    views = [("front", 0), ("three_quarter", 32), ("side", 82), ("back", 160)]
    for tag, boxes in (("base", naked), ("geared", geared)):
        tiles = []
        for name, yaw in views:
            im = render(boxes, yaw=yaw, res=res)
            im.save("%s/purrian_%s_%s.png" % (outdir, tag, name))
            tiles.append(im)
        sheet = Image.new("RGB", (520 * len(tiles), 700), (38, 44, 52))
        for i, im in enumerate(tiles):
            sheet.paste(im, (520 * i, 0))
        sheet.save("%s/purrian_%s_sheet.png" % (outdir, tag))
    print("render ok")


if __name__ == "__main__":
    main()
