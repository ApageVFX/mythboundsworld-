#!/usr/bin/env python3
"""Podglad terenu bez uruchamiania Godota.

Rysuje wycinek krainy w rzucie izometrycznym: gorna sciana kazdej komorki
plus sciany boczne tam, gdzie sasiad jest nizej. Kolejnosc rysowania idzie
od najdalszej komorki do najblizszej, wiec nie trzeba sortowac scian.

    python terrain_preview.py <katalog_wyjsciowy> [seed]
"""

import os
import sys
import numpy as np
from PIL import Image, ImageDraw

from terrain_gen import ForestRegion, STEP, CELL, WALK_STEPS, CLIMB_STEPS, fbm

SS = 2                      # supersampling
YAW = np.deg2rad(45.0)
PITCH = np.deg2rad(34.0)

SKY_TOP = (128, 190, 238)
SKY_BOT = (196, 226, 246)


def project(x, y, z, zoom):
    """Rzut izometryczny. Zwraca (sx, sy, glebokosc)."""
    cx, sx_ = np.cos(YAW), np.sin(YAW)
    rx = x * cx - z * sx_
    rz = x * sx_ + z * cx
    cy, sy_ = np.cos(PITCH), np.sin(PITCH)
    ry = y * cy - rz * sy_
    depth = y * sy_ + rz * cy
    return rx * zoom, -ry * zoom, depth


def shade(color, f):
    return tuple(max(0, min(255, int(c * f))) for c in color)


# --------------------------------------------------------------- palety
GRASS_LOW = (74, 132, 58)
GRASS = (102, 168, 72)
GRASS_HI = (132, 186, 92)
ROCK = (128, 126, 120)
ROCK_DARK = (96, 94, 90)
DIRT = (122, 92, 62)
SNOW = (232, 238, 244)


LITTER = (78, 68, 42)          # sciolka pod koronami drzew


def _mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] * (1.0 - t) + b[i] * t) for i in range(3))


def surface_color(h, slope, tint=0.5, litter=0.0):
    """Kolor wierzchu.

    Progi liczymy w METRACH uskoku, nie w stopniach tarasu - inaczej zmiana
    wysokosci kroku wywraca cala kolorystyke swiata.

    `tint`   - powolny szum lamiacy jednolita zielen na plamy
    `litter` - ile sciolki: pod gestymi koronami ziemia jest ciemna i brunatna
    """
    drop_m = slope * STEP
    if h > 34.0:
        return SNOW
    if drop_m > 5.0:
        return ROCK_DARK
    if drop_m > 2.5 or h > 26.0:
        return ROCK
    base = GRASS_HI if h > 16.0 else (GRASS_LOW if h < 1.0 else GRASS)
    # Plamy jasniejszej i ciemniejszej trawy - bez tego laka jest jednolita
    # plama koloru i teren wyglada plasko mimo rzezby.
    base = shade(base, 0.86 + 0.28 * tint)
    return _mix(base, LITTER, litter)


GRASS_SIDE = (72, 122, 54)


def side_color(h, drop_steps, tint=0.5):
    """Sciana boczna zalezy od WYSOKOSCI USKOKU, nie od nachylenia okolicy.

    Male uskoki dostaja ciemniejsza trawe - inaczej kazdy taras obrysowuje sie
    brazowa kreska i teren wyglada jak mapa poziomicowa. Ziemia i skala
    pojawiaja sie dopiero przy uskokach, na ktore trzeba sie wspiac.
    """
    if h > 30.0:
        return ROCK_DARK
    if drop_steps >= 3:
        return ROCK_DARK
    if drop_steps >= 2:
        return DIRT
    return GRASS_SIDE


# ------------------------------------------------------------- roslinnosc
def tree_boxes(kind, x, z, y, scale):
    """Drzewo z kilku pudelek. Trzy rozmiary: maly krzew, srednie, duze."""
    # Drzewa gorujace nad postacia (1.75 m): male 3 m, srednie 8 m, duze 15 m.
    if kind == "tree_small":
        th, tw, ch, cw = 2.6 * scale, 0.5, 2.6 * scale, 2.6 * scale
        trunk_c, leaf_c = (94, 68, 44), (86, 148, 62)
    elif kind == "tree_mid":
        th, tw, ch, cw = 5.4 * scale, 0.9, 5.0 * scale, 4.6 * scale
        trunk_c, leaf_c = (88, 62, 40), (72, 134, 56)
    else:
        th, tw, ch, cw = 9.5 * scale, 1.5, 7.6 * scale, 7.0 * scale
        trunk_c, leaf_c = (78, 54, 34), (58, 116, 48)
    out = [((x - tw / 2, y, z - tw / 2), (tw, th, tw), trunk_c)]
    # korona: dwa pietra, gorne wezsze - czytelna sylwetka z dystansu
    out.append(((x - cw / 2, y + th * 0.75, z - cw / 2), (cw, ch * 0.62, cw), leaf_c))
    out.append(((x - cw * 0.34, y + th * 0.75 + ch * 0.58, z - cw * 0.34),
                (cw * 0.68, ch * 0.5, cw * 0.68), shade(leaf_c, 1.12)))
    return out


def rock_boxes(x, z, y, scale):
    s = 0.8 + scale
    return [((x - s / 2, y - 0.3, z - s / 2), (s, s * 0.8, s * 0.9), (118, 116, 112)),
            ((x - s * 0.3, y + s * 0.4, z - s * 0.25),
             (s * 0.6, s * 0.45, s * 0.55), (140, 138, 132))]


# ------------------------------------------------------------------ render
def render_patch(region, cx, cz, span=110, size=(1100, 700), zoom=7.0,
                 draw_props=True):
    W, H = size[0] * SS, size[1] * SS
    img = Image.new("RGB", (W, H), SKY_TOP)
    dr = ImageDraw.Draw(img)
    for yy in range(H):
        t = yy / float(H)
        dr.line([(0, yy), (W, yy)],
                fill=tuple(int(SKY_TOP[i] * (1 - t) + SKY_BOT[i] * t) for i in range(3)))

    x0, z0 = cx - span // 2, cz - span // 2
    hg, wx, wz = region.grid(x0, z0, span, span)
    slope = region.slope_steps(hg)
    tint = fbm(wx, wz, region.seed + 401, 0.03, octaves=2)
    litter = np.clip((fbm(wx, wz, region.seed + 211, 0.006, octaves=2) - 0.34) * 2.4,
                     0.0, 0.55)
    zoom_px = zoom * SS
    # Kamera musi sledzic wysokosc wycinka - inaczej gory wyjezdzaja poza kadr,
    # a doliny zostaja pod dolna krawedzia.
    mid_h = float(np.median(hg))
    mid_x = (x0 + span * 0.5) * CELL
    mid_z = (z0 + span * 0.5) * CELL
    px0, py0, _ = project(mid_x, mid_h, mid_z, zoom_px)
    ox, oy = W * 0.5 - px0, H * 0.56 - py0

    def put(px, py):
        return (ox + px, oy + py)

    # Kolejnosc od tylu do przodu: rosnace (i + j) w ukladzie izometrycznym.
    props = region.scatter(x0, z0, span, span, hg) if draw_props else []
    prop_at = {}
    for kind, px, pz, py, sc in props:
        prop_at.setdefault((int(px / CELL) - x0, int(pz / CELL) - z0), []).append(
            (kind, px, pz, py, sc))

    for diag in range(2 * span):
        for j in range(max(0, diag - span + 1), min(span, diag + 1)):
            i = diag - j
            if i < 0 or i >= span:
                continue
            h = hg[j, i]
            x, z = wx[j, i], wz[j, i]
            sl = slope[j, i]
            # gorna sciana
            pts = []
            for dx, dz in ((0, 0), (CELL, 0), (CELL, CELL), (0, CELL)):
                sx_, sy_, _ = project(x + dx, h, z + dz, zoom_px)
                pts.append(put(sx_, sy_))
            dr.polygon(pts, fill=surface_color(h, sl, tint[j, i], litter[j, i]))
            # sciany boczne tam, gdzie sasiad jest nizej (tylko dwie widoczne)
            for (di, dj, corner) in ((1, 0, "x"), (0, 1, "z")):
                ni, nj = i + di, j + dj
                nh = hg[nj, ni] if (0 <= ni < span and 0 <= nj < span) else h
                if nh >= h:
                    continue
                if corner == "x":
                    quad = [(x + CELL, h, z), (x + CELL, h, z + CELL),
                            (x + CELL, nh, z + CELL), (x + CELL, nh, z)]
                    f = 0.72
                else:
                    quad = [(x, h, z + CELL), (x + CELL, h, z + CELL),
                            (x + CELL, nh, z + CELL), (x, nh, z + CELL)]
                    f = 0.86
                sp = []
                for (qx, qy, qz) in quad:
                    sx_, sy_, _ = project(qx, qy, qz, zoom_px)
                    sp.append(put(sx_, sy_))
                drop = int(round((h - nh) / STEP))
                dr.polygon(sp, fill=shade(side_color(h, drop, tint[j, i]), f))
            # rekwizyty stojace na tej komorce
            for kind, px, pz, py, sc in prop_at.get((i, j), []):
                boxes = rock_boxes(px, pz, py, sc) if kind == "rock" \
                    else tree_boxes(kind, px, pz, py, sc)
                for (bx, by, bz), (sxx, syy, szz), col in boxes:
                    _draw_box(dr, put, bx, by, bz, sxx, syy, szz, col, zoom_px)

    return img.resize(size, Image.LANCZOS)


BOX_FACES = (
    ((0, 1, 0), [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)], 1.00),
    ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)], 0.82),
    ((1, 0, 0), [(1, 0, 0), (1, 0, 1), (1, 1, 1), (1, 1, 0)], 0.68),
)


def _draw_box(dr, put, x, y, z, sx, sy, sz, color, zoom_px):
    for _n, corners, f in BOX_FACES:
        pts = []
        for (a, b, c) in corners:
            px, py, _ = project(x + a * sx, y + b * sy, z + c * sz, zoom_px)
            pts.append(put(px, py))
        dr.polygon(pts, fill=shade(color, f))


# ------------------------------------------------------------ mapa z gory
def render_map(region, span=1024, size=512):
    """Mapa krainy z lotu ptaka - do oceny rozkladu gor i kolumn."""
    step = max(1, span // size)
    hg, _, _ = region.grid(-span // 2, -span // 2, span // step, span // step)
    # przeskalowane probkowanie
    xs = (np.arange(size) - size // 2) * step * CELL
    zs = (np.arange(size) - size // 2) * step * CELL
    wx, wz = np.meshgrid(xs, zs)
    h = region.height(wx, wz)
    sl = region.slope_steps(h)

    img = np.zeros((size, size, 3), dtype=np.uint8)
    for cond, col in (
        (h < 1.0, GRASS_LOW), (h >= 1.0, GRASS), (h > 16.0, GRASS_HI),
        (h > 26.0, ROCK), (h > 34.0, SNOW),
    ):
        img[cond] = col
    img[sl > CLIMB_STEPS] = ROCK_DARK
    # cieniowanie zboczem, zeby bylo widac rzezbe
    shade_f = np.clip(1.0 + (np.roll(h, 1, 0) - h) * 0.06, 0.6, 1.4)
    img = np.clip(img * shade_f[..., None], 0, 255).astype(np.uint8)
    return Image.fromarray(img)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    seed = int(sys.argv[2]) if len(sys.argv) > 2 else 70421
    os.makedirs(out, exist_ok=True)
    r = ForestRegion(seed)

    render_map(r).resize((640, 640), Image.NEAREST).save(
        os.path.join(out, "teren_mapa.png"))
    print("mapa ok")

    # span jest w KOMORKACH; przy CELL=2 m wycinek 90 komorek to 180 m terenu
    for name, (cx, cz), span, zoom in (
        ("las", (0, 0), 90, 6.2),
        ("gory", (-112, -212), 90, 6.2),
        ("kolumny", (-60, -30), 70, 8.0),
        ("panorama", (0, 0), 160, 3.4),
    ):
        render_patch(r, cx, cz, span=span, zoom=zoom).save(
            os.path.join(out, "teren_%s.png" % name))
        print(name, "ok")


if __name__ == "__main__":
    main()
