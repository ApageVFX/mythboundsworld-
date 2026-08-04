#!/usr/bin/env python3
"""Silnik generatora ras CubeForge.

Wszystko, co wspolne dla kazdej rasy: woksowanie bryl, scalanie zachlanne,
scinanie krawedzi, uklad kosci, sockety i fit-boxy ekwipunku.

Kluczowa zasada: fit-boxy slotow sa WYLICZANE z proporcji rasy, nie wpisywane
recznie. Dzieki temu ta sama definicja zbroi (opisana w przestrzeni
znormalizowanej 0..1) siada na kazdej rasie bez zadnej zmiany - od gnoma po
ogra. To jest cala rzecz, ktora ten system ma dowozic.

Jednostki autorskie: 1 = 1/16 metra. snap() mnozy je przez RES.
"""

import json
from collections import OrderedDict

# NISKA ROZDZIELCZOSC JEST CELEM, NIE OGRANICZENIEM.
#
# W Cube World na szerokosc glowy przypada ~8 voxeli i kazdy jest widoczny.
# Wczesniejsze podejscie (gesta siatka + gladkie elipsoidy) dawalo bryly, ktore
# czytaly sie jak plastikowe kluchy, a nie jak model voxelowy. Tutaj jednostka
# autorska = JEDEN voxel, a postac ma 20 voxeli wzrostu.
RES = 1
VOXEL_SIZE = 0.0875                  # 1.75 m / 20 voxeli
GRID = 0.5                           # pol voxela wystarcza na oczy i detale


def snap(v, minimum=0.0):
    q = round(float(v) / GRID) * GRID
    if minimum and abs(q) < minimum:
        q = minimum if v >= 0 else -minimum
    return round(q * RES, 4)


def part(name, bone, mn, size, color, group=None):
    return OrderedDict([
        ("name", name), ("bone", bone), ("group", group or bone),
        ("min", [snap(v) for v in mn]),
        ("size", [snap(v, GRID) for v in size]),
        ("color", color),
    ])


def mirrored(p, new_name, new_bone=None):
    """Lustro w osi X."""
    q = OrderedDict(p)
    q["name"] = new_name
    if new_bone:
        q["bone"] = new_bone
        q["group"] = new_bone
    m = list(p["min"])
    m[0] = -(m[0] + p["size"][0])
    q["min"] = m
    return q


# ------------------------------------------------------------ woksowanie
def voxelize(fn, bounds, step=0.5):
    """Probkuje bryle opisana funkcja fn(x, y, z) -> bool na siatce."""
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


def greedy_boxes(grid, origin, dims, step):
    """Scala wypelnione komorki w jak najmniej prostopadloscianow.

    Rozrost idzie X -> Z -> Y. Kazda komorka trafia do dokladnie jednego
    pudelka, wiec bryly nigdy sie nie przenikaja (przenikanie = z-fighting).
    """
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


def grown(fn, center, radii, grow):
    """Bryla `fn` rozdmuchana o `grow` na kazdej scianie.

    Uzywane do ubran: strój MUSI miec ten sam profil co cialo pod spodem,
    tylko wiekszy. Gdy ubranie budowalo sie z wlasnego, innego wzoru, cialo
    przebijalo przez nie na krawedziach i model wygladal na dziurawy.
    Dla superelipsoid skalowanie wspolrzednych jest dokladne.
    """
    cx, cy, cz = center
    rx, ry, rz = radii

    def g(x, y, z):
        return fn(cx + (x - cx) * rx / (rx + grow),
                  cy + (y - cy) * ry / (ry + grow),
                  cz + (z - cz) * rz / (rz + grow))

    return g


def clip_y(fn, y0, y1):
    """Ogranicza bryle do pasa wysokosci - np. tunika na fragmencie torsu."""
    def g(x, y, z):
        return (y0 <= y <= y1) and fn(x, y, z)
    return g


def solid(name, bone, fn, bounds, color, group=None, step=0.5):
    """Bryla opisana wzorem -> lista prostopadloscianow gotowych do speca."""
    grid, origin, dims = voxelize(fn, bounds, step)
    boxes = greedy_boxes(grid, origin, dims, step)
    g = group or bone
    return [part("%s%02d" % (name, i + 1), bone, mn, sz, color, g)
            for i, (mn, sz) in enumerate(boxes)]


def boxel(name, bone, mn, size, color, group=None, corner=0.0):
    """Prostopadloscian z opcjonalnie SCIETYMI OSMIOMA NAROZNIKAMI.

    To jest podstawowy element w tym stylu. Przy 8 voxelach na szerokosc glowy
    "zaokraglenie" to dokladnie tyle: pelny box minus narozne komorki. Wiecej
    finezji tylko rozmywa sylwetke.
    """
    if corner <= 0.0:
        return [part(name, bone, mn, size, color, group)]
    x0, y0, z0 = mn
    sx, sy, sz = size

    def fn(x, y, z):
        ex = x < x0 + corner or x > x0 + sx - corner
        ey = y < y0 + corner or y > y0 + sy - corner
        ez = z < z0 + corner or z > z0 + sz - corner
        return not (ex and ey and ez)

    return solid(name, bone, fn, ((x0, x0 + sx), (y0, y0 + sy), (z0, z0 + sz)),
                 color, group, step=corner)


def capsule(name, bone, mn, size, color, group=None, n=2.6, m=4.0, step=0.5,
            taper=0.0):
    """Wygodny skrot: superelipsoida wpisana w zadany prostopadloscian.

    Uzywana do konczyn - daje oble ramie/udo bez recznego pisania wzoru.
    `taper` > 0 zweza bryle ku dolowi (np. przedramie, lydka).
    """
    cx = mn[0] + size[0] / 2.0
    cy = mn[1] + size[1] / 2.0
    cz = mn[2] + size[2] / 2.0
    rx, ry, rz = size[0] / 2.0, size[1] / 2.0, size[2] / 2.0

    def fn(x, y, z):
        t = (y - cy) / ry
        if abs(t) > 1.0:
            return False
        k = 1.0 - taper * (0.5 - 0.5 * t)
        return (abs((x - cx) / (rx * k)) ** n + abs(t) ** m
                + abs((z - cz) / (rz * k)) ** n) <= 1.0

    return solid(name, bone, fn, ((mn[0], mn[0] + size[0]),
                                  (mn[1], mn[1] + size[1]),
                                  (mn[2], mn[2] + size[2])), color, group, step)


# -------------------------------------------------------- kosci i sockety
def build_skeleton(r):
    """Uklad kosci wyliczony z proporcji rasy.

    Pion (od ziemi): stopa -> golen -> udo -> tors -> szyja -> glowa -> uszy.
    """
    hip = r.foot + r.shin + r.thigh
    chest_up = r.torso * 0.75
    bones = [
        ("Root", "", [0, 0, 0], [0, 0, 0]),
        ("Hips", "Root", [0, hip, 0], [0, 0, 0]),
        ("Spine", "Hips", [0, 0, 0], [0, 0, 0]),
        ("Chest", "Spine", [0, chest_up, 0], [0, 0, 0]),
        ("Neck", "Chest", [0, r.torso - chest_up, 0], [0, 0, 0]),
        ("Head", "Neck", [0, r.neck, 0], [0, 0, 0]),
        ("ShoulderL", "Chest", [-r.shoulder_x, r.shoulder_y, 0], [0, 0, 0]),
        ("ShoulderR", "Chest", [r.shoulder_x, r.shoulder_y, 0], [0, 0, 0]),
        ("UpperArmL", "ShoulderL", [-r.arm_out, 0, 0], [0, 0, r.arm_flare]),
        ("UpperArmR", "ShoulderR", [r.arm_out, 0, 0], [0, 0, -r.arm_flare]),
        ("ForearmL", "UpperArmL", [0, -r.upper_arm, 0], [0, 0, 0]),
        ("ForearmR", "UpperArmR", [0, -r.upper_arm, 0], [0, 0, 0]),
        ("HandL", "ForearmL", [0, -r.forearm, 0], [0, 0, 0]),
        ("HandR", "ForearmR", [0, -r.forearm, 0], [0, 0, 0]),
        ("ThighL", "Hips", [-r.leg_x, 0, 0], [0, 0, 0]),
        ("ThighR", "Hips", [r.leg_x, 0, 0], [0, 0, 0]),
        ("ShinL", "ThighL", [0, -r.thigh, 0], [0, 0, 0]),
        ("ShinR", "ThighR", [0, -r.thigh, 0], [0, 0, 0]),
        ("FootL", "ShinL", [0, -r.shin, 0], [0, 0, 0]),
        ("FootR", "ShinR", [0, -r.shin, 0], [0, 0, 0]),
    ]
    if r.ears:
        bones += [
            ("EarL", "Head", [-r.ears.x, r.ears.y, r.ears.z], list(r.ears.rot_l)),
            ("EarR", "Head", [r.ears.x, r.ears.y, r.ears.z],
             [r.ears.rot_l[0], -r.ears.rot_l[1], -r.ears.rot_l[2]]),
        ]
    if r.tail:
        prev = "Hips"
        for i in range(r.tail.segments):
            off = [0, -1, -r.tail.back] if i == 0 else [0, 0, -r.tail.step]
            bones.append(("Tail%02d" % (i + 1), prev, off, [r.tail.curl, 0, 0]))
            prev = "Tail%02d" % (i + 1)
    return bones


def build_sockets(r):
    """Punkty zaczepienia ekwipunku. Kazdy wyliczony z proporcji."""
    s = [
        ("SOCKET_Head", "Head", [0, r.head / 2.0, 0]),
        ("SOCKET_Face", "Head", [0, r.head / 2.0, r.face_plane]),
        ("SOCKET_Chest", "Spine", [0, r.torso / 2.0, 0]),
        ("SOCKET_Back", "Chest", [0, 0, -r.torso_d / 2.0]),
        ("SOCKET_Belt", "Hips", [0, 0, 0]),
        ("SOCKET_ShoulderL", "ShoulderL", [-r.arm_out, 0, 0]),
        ("SOCKET_ShoulderR", "ShoulderR", [r.arm_out, 0, 0]),
        ("SOCKET_ForearmL", "ForearmL", [0, -r.forearm / 2.0, 0]),
        ("SOCKET_ForearmR", "ForearmR", [0, -r.forearm / 2.0, 0]),
        ("SOCKET_HandL", "HandL", [0, -r.hand / 2.0, 0]),
        ("SOCKET_HandR", "HandR", [0, -r.hand / 2.0, 0]),
        ("SOCKET_RingL", "HandL", [0, -r.hand * 0.85, r.hand * 0.4]),
        ("SOCKET_RingR", "HandR", [0, -r.hand * 0.85, r.hand * 0.4]),
        ("SOCKET_GripL", "HandL", [0, -r.hand / 2.0, r.hand * 0.3]),
        ("SOCKET_GripR", "HandR", [0, -r.hand / 2.0, r.hand * 0.3]),
        ("SOCKET_ThighL", "ThighL", [0, -r.thigh / 2.0, 0]),
        ("SOCKET_ThighR", "ThighR", [0, -r.thigh / 2.0, 0]),
        ("SOCKET_ShinL", "ShinL", [0, -r.shin / 2.0, 0]),
        ("SOCKET_ShinR", "ShinR", [0, -r.shin / 2.0, 0]),
        ("SOCKET_FootL", "FootL", [0, -r.foot / 2.0, 0]),
        ("SOCKET_FootR", "FootR", [0, -r.foot / 2.0, 0]),
    ]
    if r.tail and r.tail.segments >= 3:
        s.append(("SOCKET_Tail", "Tail03", [0, 0, -r.tail.step / 2.0]))
    return s


def _slot(socket, fit_min, fit_size, shell, hides=None, kind="armor", mirror_of=None):
    d = OrderedDict()
    d["socket"] = socket
    d["kind"] = kind
    d["fit_min"] = [snap(v) for v in fit_min]
    d["fit_size"] = [snap(v, GRID) for v in fit_size]
    d["shell"] = snap(shell)
    d["hides"] = hides or []
    if mirror_of:
        d["mirror_of"] = mirror_of
    return d


def build_slots(r):
    """Fit-boxy WYLICZONE z proporcji rasy.

    To jest miejsce, w ktorym rasa spotyka sie z ekwipunkiem. Zbroja zna tylko
    ulamki 0..1 tej skorupy, wiec zmiana rasy nie wymaga zadnej zmiany zbroi.
    """
    hw = r.head_rx                      # polowa szerokosci glowy
    hd = r.head_rz_back                 # glebokosc tylu czaszki
    aw = r.arm_w / 2.0
    lw = r.leg_w / 2.0
    hnd = r.hand / 2.0
    boot_h = r.foot + r.shin
    return OrderedDict([
        ("helmet", _slot("SOCKET_Head", [-hw, -r.head / 2.0, -hd],
                         [hw * 2, r.head, hd + r.face_plane], 0.5, ["Hair.*"])),
        ("mask", _slot("SOCKET_Face", [-hw, -r.head * 0.2, -0.5],
                       [hw * 2, r.head * 0.4, 1.0], 0.25)),
        ("earrings", _slot("SOCKET_Head", [-hw, r.head * 0.35, -1.5],
                           [hw * 2, r.head * 0.35, 3.0], 0.0, kind="jewelry")),
        ("chest", _slot("SOCKET_Chest", [-r.torso_w / 2.0, -r.torso / 2.0, -r.torso_d / 2.0],
                        [r.torso_w, r.torso, r.torso_d], 0.5, ["Torso.ChestFur*"])),
        ("shoulder_l", _slot("SOCKET_ShoulderL", [-aw - 0.75, -r.upper_arm * 0.4, -aw - 0.75],
                             [r.arm_w + 1.5, r.upper_arm * 0.8, r.arm_w + 1.5], 0.25)),
        ("shoulder_r", _slot("SOCKET_ShoulderR", [-aw - 0.75, -r.upper_arm * 0.4, -aw - 0.75],
                             [r.arm_w + 1.5, r.upper_arm * 0.8, r.arm_w + 1.5], 0.25,
                             mirror_of="shoulder_l")),
        ("back", _slot("SOCKET_Back", [-r.torso_w * 0.62, -r.torso * 1.6, -0.5],
                       [r.torso_w * 1.24, r.torso * 1.75, 0.5], 0.0)),
        ("belt", _slot("SOCKET_Belt", [-r.torso_w / 2.0 - 0.25, -0.75, -r.torso_d / 2.0 - 0.25],
                       [r.torso_w + 0.5, 1.75, r.torso_d + 0.5], 0.0)),
        ("bracer_l", _slot("SOCKET_ForearmL", [-aw, -r.forearm / 2.0, -aw],
                           [r.arm_w, r.forearm, r.arm_w], 0.25)),
        ("bracer_r", _slot("SOCKET_ForearmR", [-aw, -r.forearm / 2.0, -aw],
                           [r.arm_w, r.forearm, r.arm_w], 0.25, mirror_of="bracer_l")),
        ("glove_l", _slot("SOCKET_HandL", [-hnd, -hnd, -hnd], [r.hand] * 3, 0.25,
                          ["HandL.Hand*", "HandL.PawPad*", "HandL.Claw*"])),
        ("glove_r", _slot("SOCKET_HandR", [-hnd, -hnd, -hnd], [r.hand] * 3, 0.25,
                          ["HandR.Hand*", "HandR.PawPad*", "HandR.Claw*"],
                          mirror_of="glove_l")),
        ("ring_l", _slot("SOCKET_RingL", [-0.625] * 3, [1.25] * 3, 0.0, kind="jewelry")),
        ("ring_r", _slot("SOCKET_RingR", [-0.625] * 3, [1.25] * 3, 0.0,
                         kind="jewelry", mirror_of="ring_l")),
        ("legs_l", _slot("SOCKET_ThighL", [-lw, -r.thigh / 2.0, -lw],
                         [r.leg_w, r.thigh, r.leg_w], 0.25)),
        ("legs_r", _slot("SOCKET_ThighR", [-lw, -r.thigh / 2.0, -lw],
                         [r.leg_w, r.thigh, r.leg_w], 0.25, mirror_of="legs_l")),
        ("boot_l", _slot("SOCKET_ShinL", [-lw, -r.shin / 2.0 - r.foot, -lw - 0.25],
                         [r.leg_w, boot_h, r.foot_d], 0.25,
                         ["FootL.*", "ShinL.Shin*", "ShinL.Ankle*"])),
        ("boot_r", _slot("SOCKET_ShinR", [-lw, -r.shin / 2.0 - r.foot, -lw - 0.25],
                         [r.leg_w, boot_h, r.foot_d], 0.25,
                         ["FootR.*", "ShinR.Shin*", "ShinR.Ankle*"], mirror_of="boot_l")),
        ("weapon_main", _slot("SOCKET_GripR", [-1, -1, -1], [2, 2, 2], 0.0, kind="weapon")),
        ("weapon_off", _slot("SOCKET_GripL", [-1, -1, -1], [2, 2, 2], 0.0, kind="weapon")),
    ] + ([("tail_charm", _slot("SOCKET_Tail", [-1.25] * 3, [2.5] * 3, 0.0, kind="jewelry"))]
         if r.tail and r.tail.segments >= 3 else []))


EMISSIVE_ROLES = {"eye": 1.6, "eye_glint": 2.2, "gem": 1.8, "rune": 2.0}

FIXED_COLORS = {
    "eye_dark": "#101a20", "eye_glint": "#fffbe0", "nose": "#12181d",
    "whisker": "#e9e2d2", "ear_inner": "#c88a90", "paw_pad": "#b9757c",
    "claw": "#e8e2d4", "cloth": "#6a5f52", "leather": "#5d4432",
    "metal": "#c8d2d6", "metal_dark": "#8b979d", "accent": "#d8b25e",
    "gem": "#5ad9c7", "bone": "#d9d3c0", "rune": "#7fe3c8",
}

EYE_COLORS = [
    {"id": "amber", "name": "Bursztyn", "color": "#ffd23d"},
    {"id": "gold", "name": "Zloto", "color": "#ffb02e"},
    {"id": "lime", "name": "Limonka", "color": "#c6f24a"},
    {"id": "jade", "name": "Jadeit", "color": "#5ce0a8"},
    {"id": "ice", "name": "Lod", "color": "#8fd8f5"},
    {"id": "violet", "name": "Fiolet", "color": "#c48bf0"},
    {"id": "ember", "name": "Zar", "color": "#ff7a4a"},
    {"id": "blood", "name": "Krew", "color": "#f0505a"},
    {"id": "moon", "name": "Ksiezyc", "color": "#eef2f5"},
    {"id": "void", "name": "Pustka", "color": "#7f6ff0"},
]


def assemble(r, parts):
    """Sklada gotowy dokument specyfikacji rasy."""
    hip = r.foot + r.shin + r.thigh
    head_y = hip + r.torso + r.neck
    return OrderedDict([
        ("schema", "cubeforge.race-body-spec.v4"),
        ("race_id", r.id),
        ("race_name", r.name),
        ("voxel_size", VOXEL_SIZE),
        ("grid_res", RES),
        ("landmarks_vu", OrderedDict([
            ("ground", 0), ("knee", snap(r.foot + r.shin)), ("hip", snap(hip)),
            ("chest", snap(hip + r.torso * 0.75)), ("neck", snap(hip + r.torso)),
            ("eye_line", snap(head_y + r.head * r.eye_h)),
            ("body_top", snap(head_y + r.head)),
            ("ear_top", snap(head_y + r.head + (r.ears.height if r.ears else 0))),
        ])),
        ("silhouette_note", r.note),
        ("bones", [OrderedDict([("id", b), ("parent", p),
                                ("offset_vu", [snap(v) for v in o]),
                                ("rotation_deg", rot)])
                   for b, p, o, rot in build_skeleton(r)]),
        ("sockets", [OrderedDict([("id", s), ("bone", b),
                                  ("offset_vu", [snap(v) for v in o])])
                     for s, b, o in build_sockets(r)]),
        ("equipment_slots", build_slots(r)),
        ("emissive_roles", EMISSIVE_ROLES),
        ("fixed_colors", FIXED_COLORS),
        ("palettes", r.palettes),
        ("eye_colors", EYE_COLORS),
        ("body_parts", parts),
    ])


def write_spec(doc, path):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(doc, f, indent=2, ensure_ascii=False)
    return len(doc["body_parts"])
