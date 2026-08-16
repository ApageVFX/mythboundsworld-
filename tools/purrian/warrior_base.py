#!/usr/bin/env python3
"""Model bazowy Mythbounds - sylwetka typu Rayman.

Zalozenia z briefu:
  * DUZO drobnych voxeli, ale sama postac jest MALA (1.55 m, voxel 1/24 m),
  * dlonie, stopy i glowa NIE sa polaczone z tulowiem - plywaja swobodnie,
  * glowa okragla (voxelowa kula), oczy okragle,
  * czerwona szarfa, czarne ubranie, srebrne buty,
  * to jednoczesnie klasa Warrior i baza pod Purriana.

Dlaczego to upraszcza wszystko: nie ma ramion ani nog, wiec nie ma stawow,
przenikania bryl przy zginaniu ani dopasowywania rekawow. Animacja to
przesuwanie czterech niezaleznych brył i glowy.

Rig zostaje PELNY (ShoulderL, UpperArmL, ...), mimo ze na tych kosciach nie
ma geometrii. Dzieki temu sockety ekwipunku i caly system fit-boxow dzialaja
bez zmian - zbroja z biblioteki nadal ma sie na czym zawiesic.

    python warrior_base.py <katalog_wyjsciowy>
"""

import json
import os
import sys
from collections import OrderedDict

VOXEL = 1.0 / 32.0          # 3.1 cm - drobna kratka, duzo kwadracikow
GRID = 0.5                  # pol voxela wystarcza na oczy

# ------------------------------------------------------- uklad pionowy (voxele)
# Przerwy sa CELOWO male - 3 do 5 voxeli. Przy wiekszych sylwetka rozpada sie
# na piec niezwiazanych bryl i przestaje czytac sie jak postac.
BOOT_TOP = 7                # buty: 0..7
TORSO_BOTTOM = 12           # przerwa 7..12  <- to ona robi "Raymana"
TORSO_TOP = 29
HEAD_BOTTOM = 32            # przerwa 29..32
HEAD_TOP = 46               # 46 voxeli = 1.44 m

HEAD_R = 7.0
TORSO_HALF_W = 6.6
TORSO_HALF_D = 5.2
HAND_R = 3.6
HAND_X = 10.2
HAND_Y = 20.0
BOOT_X = 5.4
BOOT_PIVOT_Y = BOOT_TOP - 3.4    # srodek buta: wokol niego obraca sie stopa


def snap(v):
    return round(round(float(v) / GRID) * GRID, 4)


def part(name, bone, mn, size, color, group=None):
    return OrderedDict([
        ("name", name), ("bone", bone), ("group", group or bone),
        ("min", [snap(v) for v in mn]),
        ("size", [max(GRID, snap(v)) for v in size]),
        ("color", color),
    ])


# ------------------------------------------------------------ woksowanie
def voxelize(fn, bounds, step=1.0):
    (x0, x1), (y0, y1), (z0, z1) = bounds
    nx = max(1, int(round((x1 - x0) / step)))
    ny = max(1, int(round((y1 - y0) / step)))
    nz = max(1, int(round((z1 - z0) / step)))
    grid = [[[False] * nz for _ in range(ny)] for _ in range(nx)]
    for i in range(nx):
        cx = x0 + (i + 0.5) * step
        for j in range(ny):
            cy = y0 + (j + 0.5) * step
            for k in range(nz):
                grid[i][j][k] = bool(fn(cx, cy, z0 + (k + 0.5) * step))
    return grid, (x0, y0, z0), (nx, ny, nz)


def greedy(grid, origin, dims, step):
    """Scala wypelnione komorki w jak najmniej prostopadloscianow.
    Kazda komorka trafia do dokladnie jednego pudelka, wiec bryly nigdy
    sie nie przenikaja."""
    x0, y0, z0 = origin
    nx, ny, nz = dims
    used = [[[False] * nz for _ in range(ny)] for _ in range(nx)]
    out = []
    for j in range(ny):
        for k in range(nz):
            for i in range(nx):
                if not grid[i][j][k] or used[i][j][k]:
                    continue
                wi = 1
                while i + wi < nx and grid[i + wi][j][k] and not used[i + wi][j][k]:
                    wi += 1
                wk = 1
                while k + wk < nz and all(
                        grid[i + a][j][k + wk] and not used[i + a][j][k + wk]
                        for a in range(wi)):
                    wk += 1
                wj = 1
                while j + wj < ny and all(
                        grid[i + a][j + wj][k + b] and not used[i + a][j + wj][k + b]
                        for a in range(wi) for b in range(wk)):
                    wj += 1
                for a in range(wi):
                    for b in range(wj):
                        for c in range(wk):
                            used[i + a][j + b][k + c] = True
                out.append(([x0 + i * step, y0 + j * step, z0 + k * step],
                            [wi * step, wj * step, wk * step]))
    return out


def solid(name, bone, fn, bounds, color, group=None, step=1.0):
    grid, origin, dims = voxelize(fn, bounds, step)
    return [part("%s%02d" % (name, i + 1), bone, mn, sz, color, group)
            for i, (mn, sz) in enumerate(greedy(grid, origin, dims, step))]


def ball(cx, cy, cz, r, squash=1.0, n=2.0):
    """Kula (n=2) albo zaokraglony szescian (n>2). `squash` splaszcza w Y."""
    return blob(cx, cy, cz, r, r * squash, r, n)


def blob(cx, cy, cz, rx, ry, rz, n=2.0):
    """Superelipsoida. n=2 kula, n->inf szescian."""
    def fn(x, y, z):
        return (abs((x - cx) / rx) ** n + abs((y - cy) / ry) ** n
                + abs((z - cz) / rz) ** n) <= 1.0
    return fn


# ================================================================= model ===
def build_parts():
    parts = []

    # --- GLOWA: prawdziwa kula w voxelach, nie zaokraglony szescian --------
    hy = (HEAD_BOTTOM + HEAD_TOP) / 2.0
    parts += solid("Skull", "Head", ball(0, hy, 0, HEAD_R),
                   ((-HEAD_R - 1, HEAD_R + 1), (hy - HEAD_R - 1, hy + HEAD_R + 1),
                    (-HEAD_R - 1, HEAD_R + 1)), "fur", "Head")

    # --- OCZY: okragle, trzy warstwy ---------------------------------------
    # Ciemna obwodka -> teczowka w kolorze gracza -> maly bialy blik.
    # Sam ciemny krazek gubi sie na kazdej ciemnej palecie, a bez obwodki
    # teczowka rozplywa sie w kolorze skory. Krok 0.5 voxela, zeby kolo bylo
    # naprawde okragle, a nie osmiokatne.
    for side, sx in (("L", -1.0), ("R", 1.0)):
        ex = sx * 3.0
        ey = hy + 1.4
        ez = HEAD_R - 1.4
        parts += solid("EyeRim" + side, "Head", ball(ex, ey, ez, 2.9),
                       ((ex - 3.4, ex + 3.4), (ey - 3.4, ey + 3.4), (ez - 0.5, ez + 3.4)),
                       "eye_dark", "Eyes", step=0.5)
        parts += solid("Eye" + side, "Head", ball(ex, ey, ez + 0.9, 1.9),
                       ((ex - 2.4, ex + 2.4), (ey - 2.4, ey + 2.4), (ez + 0.4, ez + 3.2)),
                       "eye", "Eyes", step=0.5)
        parts += solid("Glint" + side, "Head",
                       ball(ex - sx * 0.8, ey + 0.9, ez + 1.6, 0.9),
                       ((ex - 2.4, ex + 2.4), (ey - 0.2, ey + 2.4), (ez + 1.0, ez + 3.2)),
                       "eye_glint", "Eyes", step=0.5)

    # --- TULOW: czarne ubranie, zaokraglony bochenek -----------------------
    ty = (TORSO_BOTTOM + TORSO_TOP) / 2.0
    th = (TORSO_TOP - TORSO_BOTTOM) / 2.0

    def torso(x, y, z):
        return (abs(x / TORSO_HALF_W) ** 2.4 + abs((y - ty) / th) ** 2.8
                + abs(z / TORSO_HALF_D) ** 2.4) <= 1.0

    parts += solid("Torso", "Spine", torso,
                   ((-TORSO_HALF_W - 1, TORSO_HALF_W + 1),
                    (TORSO_BOTTOM - 1, TORSO_TOP + 1),
                    (-TORSO_HALF_D - 1, TORSO_HALF_D + 1)), "cloth", "Torso")

    # --- SZARFA: czerwony pas ukosnie przez tulow --------------------------
    # Ukos zamiast poziomego paska - czytelniejszy z gory, a to najczestszy
    # kat kamery w tej grze.
    def sash(x, y, z):
        if not torso(x * 0.94, y, z * 0.94):
            return False
        band = (y - ty) - x * 0.55
        return -1.6 <= band <= 1.6

    parts += solid("Sash", "Spine", sash,
                   ((-TORSO_HALF_W - 1, TORSO_HALF_W + 1),
                    (TORSO_BOTTOM - 1, TORSO_TOP + 1),
                    (-TORSO_HALF_D - 1, TORSO_HALF_D + 1)), "scarf", "Sash")

    # --- DLONIE: plywajace kule, bez ramion --------------------------------
    for side, sx in (("L", -1.0), ("R", 1.0)):
        bone = "Hand" + side
        hx = sx * HAND_X
        parts += solid("Hand" + side, bone, ball(hx, HAND_Y, 0, HAND_R, squash=1.15),
                       ((hx - HAND_R - 1, hx + HAND_R + 1),
                        (HAND_Y - HAND_R - 1, HAND_Y + HAND_R + 1),
                        (-HAND_R - 1, HAND_R + 1)), "skin_light", bone)

    # --- BUTY: srebrne, plywajace ------------------------------------------
    # But to cholewka + stopa wysunieta do przodu + ciemniejsza podeszwa.
    # Sama splaszczona kula wygladala jak kamien, a nie jak obuwie - dopiero
    # wysuniety nosek daje kierunek, w ktora strone postac patrzy.
    for side, sx in (("L", -1.0), ("R", 1.0)):
        bone = "Foot" + side
        bx = sx * BOOT_X
        by = BOOT_PIVOT_Y
        parts += solid("BootShaft" + side, bone,
                       blob(bx, by + 2.4, -0.2, 3.3, 2.6, 3.1, 3.0),
                       ((bx - 4.0, bx + 4.0), (by - 0.5, by + 5.5), (-4.0, 4.0)),
                       "metal", bone)
        parts += solid("BootFoot" + side, bone,
                       blob(bx, by + 0.2, 1.4, 3.4, 1.9, 4.6, 2.6),
                       ((bx - 4.0, bx + 4.0), (by - 2.0, by + 2.5), (-3.8, 6.4)),
                       "metal", bone)
        parts += solid("BootSole" + side, bone,
                       blob(bx, by - 1.4, 1.4, 3.5, 1.0, 4.7, 3.0),
                       ((bx - 4.0, bx + 4.0), (by - 2.6, by - 0.4), (-3.8, 6.4)),
                       "metal_dark", bone)
    return localize(parts)


# --------------------------------------------------------------- rig
# Bryly wyzej sa opisane w przestrzeni MODELU (0 = ziemia). Kosci maja
# przesuniecia wzgledem rodzica, wiec przed zapisem trzeba odjac od kazdej
# bryly bezwzgledny pivot jej kosci - inaczej tulow wjezdza w glowe.
HEAD_Y = (HEAD_BOTTOM + HEAD_TOP) / 2.0
CHEST_Y = TORSO_BOTTOM + (TORSO_TOP - TORSO_BOTTOM) * 0.7
NECK_Y = TORSO_TOP

# (id, rodzic, pivot BEZWZGLEDNY)
BONES = [
    ("Root", "", [0.0, 0.0, 0.0]),
    ("Hips", "Root", [0.0, float(TORSO_BOTTOM), 0.0]),
    ("Spine", "Hips", [0.0, float(TORSO_BOTTOM), 0.0]),
    ("Chest", "Spine", [0.0, CHEST_Y, 0.0]),
    ("Neck", "Chest", [0.0, NECK_Y, 0.0]),
    ("Head", "Neck", [0.0, NECK_Y, 0.0]),
    ("ShoulderL", "Chest", [-TORSO_HALF_W, CHEST_Y, 0.0]),
    ("ShoulderR", "Chest", [TORSO_HALF_W, CHEST_Y, 0.0]),
    ("UpperArmL", "ShoulderL", [-TORSO_HALF_W - 1, CHEST_Y, 0.0]),
    ("UpperArmR", "ShoulderR", [TORSO_HALF_W + 1, CHEST_Y, 0.0]),
    ("ForearmL", "UpperArmL", [-TORSO_HALF_W - 1, CHEST_Y - 3, 0.0]),
    ("ForearmR", "UpperArmR", [TORSO_HALF_W + 1, CHEST_Y - 3, 0.0]),
    # Dlon wisi tam, gdzie ma PLYWAC. Rodzicem jest Chest, nie koniec
    # lancucha ramienia - dzieki temu dlonie jada z pochyleniem tulowia,
    # ale nie sa do niego przyklejone.
    ("HandL", "Chest", [-HAND_X, HAND_Y, 0.0]),
    ("HandR", "Chest", [HAND_X, HAND_Y, 0.0]),
    ("ThighL", "Hips", [-BOOT_X, float(TORSO_BOTTOM), 0.0]),
    ("ThighR", "Hips", [BOOT_X, float(TORSO_BOTTOM), 0.0]),
    ("ShinL", "ThighL", [-BOOT_X, float(TORSO_BOTTOM) - 4, 0.0]),
    ("ShinR", "ThighR", [BOOT_X, float(TORSO_BOTTOM) - 4, 0.0]),
    # Stopy wisza przy ziemi i nie zaleza od bioder.
    ("FootL", "Root", [-BOOT_X, BOOT_PIVOT_Y, 0.0]),
    ("FootR", "Root", [BOOT_X, BOOT_PIVOT_Y, 0.0]),
]

PIVOT = {b: p for b, _, p in BONES}
PARENT = {b: par for b, par, _ in BONES}


def build_bones():
    """Rig jest PELNY, choc ramiona i nogi nie maja geometrii - dzieki temu
    sockety ekwipunku i fit-boxy dzialaja bez zmian."""
    out = []
    for bid, par, piv in BONES:
        base = PIVOT[par] if par else [0.0, 0.0, 0.0]
        out.append((bid, par, [piv[i] - base[i] for i in range(3)]))
    return out


# Sockety tez podajemy bezwzglednie i przeliczamy na lokalne.
SOCKETS_ABS = [
    ("SOCKET_Head", "Head", [0.0, HEAD_Y, 0.0]),
    ("SOCKET_Face", "Head", [0.0, HEAD_Y, HEAD_R]),
    ("SOCKET_Chest", "Spine", [0.0, (TORSO_BOTTOM + TORSO_TOP) / 2.0, 0.0]),
    ("SOCKET_Back", "Spine", [0.0, (TORSO_BOTTOM + TORSO_TOP) / 2.0, -TORSO_HALF_D]),
    ("SOCKET_Belt", "Hips", [0.0, TORSO_BOTTOM + 1.5, 0.0]),
    ("SOCKET_ShoulderL", "ShoulderL", [-TORSO_HALF_W, CHEST_Y, 0.0]),
    ("SOCKET_ShoulderR", "ShoulderR", [TORSO_HALF_W, CHEST_Y, 0.0]),
    ("SOCKET_HandL", "HandL", [-HAND_X, HAND_Y, 0.0]),
    ("SOCKET_HandR", "HandR", [HAND_X, HAND_Y, 0.0]),
    ("SOCKET_GripL", "HandL", [-HAND_X, HAND_Y, HAND_R]),
    ("SOCKET_GripR", "HandR", [HAND_X, HAND_Y, HAND_R]),
    ("SOCKET_FootL", "FootL", [-BOOT_X, BOOT_PIVOT_Y, 0.0]),
    ("SOCKET_FootR", "FootR", [BOOT_X, BOOT_PIVOT_Y, 0.0]),
]


def build_sockets():
    return [(sid, bone, [pos[i] - PIVOT[bone][i] for i in range(3)])
            for sid, bone, pos in SOCKETS_ABS]


def localize(parts):
    """Przenosi bryly z przestrzeni modelu do przestrzeni ich kosci."""
    for p in parts:
        piv = PIVOT[p["bone"]]
        p["min"] = [snap(p["min"][i] - piv[i]) for i in range(3)]
    return parts


def slot(socket, mn, size, shell, hides=None, kind="armor"):
    return OrderedDict([("socket", socket), ("kind", kind),
                        ("fit_min", [snap(v) for v in mn]),
                        ("fit_size", [max(GRID, snap(v)) for v in size]),
                        ("shell", snap(shell)), ("hides", hides or [])])


def build_slots():
    hr = HEAD_R
    return OrderedDict([
        ("helmet", slot("SOCKET_Head", [-hr, -hr, -hr], [hr * 2, hr * 2, hr * 2], 1.0)),
        ("chest", slot("SOCKET_Chest",
                       [-TORSO_HALF_W, -(TORSO_TOP - TORSO_BOTTOM) / 2.0, -TORSO_HALF_D],
                       [TORSO_HALF_W * 2, TORSO_TOP - TORSO_BOTTOM, TORSO_HALF_D * 2], 1.0)),
        ("back", slot("SOCKET_Back", [-TORSO_HALF_W, -8, -1], [TORSO_HALF_W * 2, 16, 1], 0.0)),
        ("belt", slot("SOCKET_Belt", [-TORSO_HALF_W - 0.5, -1.5, -TORSO_HALF_D - 0.5],
                      [TORSO_HALF_W * 2 + 1, 3, TORSO_HALF_D * 2 + 1], 0.0)),
        ("glove_l", slot("SOCKET_HandL", [-HAND_R] * 3, [HAND_R * 2] * 3, 0.5,
                         ["HandL.*"])),
        ("glove_r", slot("SOCKET_HandR", [-HAND_R] * 3, [HAND_R * 2] * 3, 0.5,
                         ["HandR.*"])),
        ("boot_l", slot("SOCKET_FootL", [-4, -3, -4], [8, 6, 9], 0.5, ["FootL.*"])),
        ("boot_r", slot("SOCKET_FootR", [-4, -3, -4], [8, 6, 9], 0.5, ["FootR.*"])),
        ("weapon_main", slot("SOCKET_GripR", [-1.5] * 3, [3] * 3, 0.0, kind="weapon")),
        ("weapon_off", slot("SOCKET_GripL", [-1.5] * 3, [3] * 3, 0.0, kind="weapon")),
    ])


FIXED_COLORS = {
    "eye_dark": "#14181e", "eye_glint": "#fdfbf2", "nose": "#12181d",
    "leather": "#4a382a", "metal": "#c6ccd4", "metal_dark": "#8d949c",
    "accent": "#d8b25e", "gem": "#5ad9c7", "bone": "#d9d3c0",
}

PALETTES = [
    # Warrior: czarne ubranie, czerwona szarfa, srebrne buty.
    {"id": "warrior", "name": "Wojownik",
     "fur": "#e8b88c", "skin_light": "#f2cba4", "cloth": "#22242b",
     "cloth_alt": "#191b21", "scarf": "#c0323c", "eye": "#5b8fb9"},
    # Purrian na tej samej bryle - inna paleta i swiecace oczy.
    {"id": "purrian", "name": "Purrianin",
     "fur": "#35606f", "skin_light": "#4b808c", "cloth": "#22242b",
     "cloth_alt": "#191b21", "scarf": "#b8323a", "eye": "#ffd84a"},
]

EYE_COLORS = [
    {"id": "amber", "name": "Bursztyn", "color": "#ffd23d"},
    {"id": "jade", "name": "Jadeit", "color": "#5ce0a8"},
    {"id": "ice", "name": "Lod", "color": "#8fd8f5"},
    {"id": "violet", "name": "Fiolet", "color": "#c48bf0"},
    {"id": "steel", "name": "Stal", "color": "#2f3742"},
]


def build_spec():
    parts = build_parts()
    return OrderedDict([
        ("schema", "cubeforge.race-body-spec.v4"),
        ("race_id", "warrior_base"),
        ("race_name", "Warrior (baza)"),
        ("voxel_size", VOXEL),
        ("grid_res", 1),
        ("landmarks_vu", OrderedDict([
            ("ground", 0), ("boot_top", BOOT_TOP), ("hip", TORSO_BOTTOM),
            ("chest", (TORSO_BOTTOM + TORSO_TOP) // 2), ("neck", TORSO_TOP),
            ("eye_line", (HEAD_BOTTOM + HEAD_TOP) // 2 + 1),
            ("body_top", HEAD_TOP), ("ear_top", HEAD_TOP),
        ])),
        ("silhouette_note",
         "Sylwetka Rayman: dlonie, stopy i glowa plywaja osobno. Brak ramion "
         "i nog oznacza brak stawow - animacja to przesuwanie pieciu bryl."),
        ("bones", [OrderedDict([("id", b), ("parent", p),
                                ("offset_vu", [snap(v) for v in o]),
                                ("rotation_deg", [0, 0, 0])])
                   for b, p, o in build_bones()]),
        ("sockets", [OrderedDict([("id", s), ("bone", b),
                                  ("offset_vu", [snap(v) for v in o])])
                     for s, b, o in build_sockets()]),
        ("equipment_slots", build_slots()),
        ("emissive_roles", {"eye": 1.4, "gem": 1.8}),
        ("fixed_colors", FIXED_COLORS),
        ("palettes", PALETTES),
        ("eye_colors", EYE_COLORS),
        ("body_parts", parts),
    ])


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(outdir, exist_ok=True)
    spec = build_spec()
    path = os.path.join(outdir, "warrior_base.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(spec, f, indent=2, ensure_ascii=False)
    groups = {}
    for p in spec["body_parts"]:
        groups[p["group"]] = groups.get(p["group"], 0) + 1
    print("zapisano %s" % path)
    print("  wzrost: %d voxeli = %.2f m" % (HEAD_TOP, HEAD_TOP * VOXEL))
    print("  bryl razem: %d" % len(spec["body_parts"]))
    for g in sorted(groups):
        print("    %-10s %d" % (g, groups[g]))
    manifest = {"schema": "cubeforge.race-manifest.v1",
                "default_race": "warrior_base",
                "races": [{"id": "warrior_base", "name": "Warrior (baza)",
                           "spec": "res://data/races/warrior_base.json",
                           "height_m": round(HEAD_TOP * VOXEL, 3),
                           "body_parts": len(spec["body_parts"]),
                           "note": spec["silhouette_note"],
                           "palettes": [p["id"] for p in PALETTES]}]}
    with open(os.path.join(outdir, "races_manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)


if __name__ == "__main__":
    main()
