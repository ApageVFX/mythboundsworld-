#!/usr/bin/env python3
"""Generuje purrian_body_spec.json - jedyne zrodlo prawdy o proporcjach rasy Purrian.

Wszystkie wymiary sa w VU (voxel units). 1 VU = voxel_size metra.
Uklad: +X w prawo, +Y w gore, +Z do przodu (jak w reszcie projektu).
Pozycje bryl podajemy jako min-corner + size, zeby wszystko lezalo na siatce.
"""

import json
from collections import OrderedDict

# Rozdzielczosc siatki. RES=2 oznacza dwa razy gestszy voxel niz w v3.0:
# model ma ten sam rozmiar w metrach, ale dwa razy wiecej bryl na ten sam
# odcinek. Dzieki temu schodki na krawedziach sa drobniejsze i sylwetka
# przestaje czytac sie jak klocek - to nie osobny mechanizm, tylko po prostu
# wiecej detalu, przeskalowanego w dol.
RES = 2
VOXEL_SIZE = 0.0625 / RES            # 1/32 m
AUTHOR_GRID = 0.125                  # krok autorski; w VU wychodzi 0.25

# ---------------------------------------------------------------- proporcje
# Pion (VU od ziemi):
#   0..3   stopa / but
#   3..6   golen
#   6..10  udo
#  10..18  tors
#  18..19  szyja
#  19..28  glowa       -> 9 VU = 32% wzrostu (chibi Cube World)
#  28..33  uszy
BODY_TOP = 28
EAR_TOP = 33
EYE_LINE = 23.8

# ------------------------------------------------------------------- kosci
# offset jest LOKALNY wzgledem rodzica, rot w stopniach.
BONES = [
    ("Root",      "",          [0, 0, 0],        [0, 0, 0]),
    ("Hips",      "Root",      [0, 10, 0],       [0, 0, 0]),
    ("Spine",     "Hips",      [0, 0, 0],        [0, 0, 0]),
    ("Chest",     "Spine",     [0, 6, 0],        [0, 0, 0]),
    ("Neck",      "Chest",     [0, 2, 0],        [0, 0, 0]),
    ("Head",      "Neck",      [0, 1, 0],        [0, 0, 0]),
    ("EarL",      "Head",      [-2.75, 9, -0.5], [0, 0, 10]),
    ("EarR",      "Head",      [2.75, 9, -0.5],  [0, 0, -10]),
    ("ShoulderL", "Chest",     [-4, 1, 0],       [0, 0, 0]),
    ("ShoulderR", "Chest",     [4, 1, 0],        [0, 0, 0]),
    ("UpperArmL", "ShoulderL", [-2.0, 0, 0],     [0, 0, 4]),
    ("UpperArmR", "ShoulderR", [2.0, 0, 0],      [0, 0, -4]),
    ("ForearmL",  "UpperArmL", [0, -5, 0],       [0, 0, 0]),
    ("ForearmR",  "UpperArmR", [0, -5, 0],       [0, 0, 0]),
    ("HandL",     "ForearmL",  [0, -4, 0],       [0, 0, 0]),
    ("HandR",     "ForearmR",  [0, -4, 0],       [0, 0, 0]),
    ("ThighL",    "Hips",      [-2.25, 0, 0],    [0, 0, 0]),
    ("ThighR",    "Hips",      [2.25, 0, 0],     [0, 0, 0]),
    ("ShinL",     "ThighL",    [0, -4, 0],       [0, 0, 0]),
    ("ShinR",     "ThighR",    [0, -4, 0],       [0, 0, 0]),
    ("FootL",     "ShinL",     [0, -3, 0],       [0, 0, 0]),
    ("FootR",     "ShinR",     [0, -3, 0],       [0, 0, 0]),
    ("Tail01",    "Hips",      [0, -1, -3],      [26, 0, 0]),
    ("Tail02",    "Tail01",    [0, 0, -2.4],     [22, 0, 0]),
    ("Tail03",    "Tail02",    [0, 0, -2.2],     [22, 0, 0]),
    ("Tail04",    "Tail03",    [0, 0, -2.0],     [20, 0, 0]),
    ("Tail05",    "Tail04",    [0, 0, -1.8],     [18, 0, 0]),
]

# ---------------------------------------------------------------- sockety
# Punkty zaczepienia. Kazdy slot ekwipunku wiesza sie na sockecie,
# nigdy bezposrednio na bryle ciala.
SOCKETS = [
    ("SOCKET_Head",      "Head",      [0, 4.5, 0]),
    ("SOCKET_Face",      "Head",      [0, 4.5, 4.5]),
    ("SOCKET_Chest",     "Spine",     [0, 4, 0]),
    ("SOCKET_Back",      "Chest",     [0, 0, -3]),
    ("SOCKET_Belt",      "Hips",      [0, 0, 0]),
    ("SOCKET_ShoulderL", "ShoulderL", [-2.0, 0, 0]),
    ("SOCKET_ShoulderR", "ShoulderR", [2.0, 0, 0]),
    ("SOCKET_ForearmL",  "ForearmL",  [0, -2, 0]),
    ("SOCKET_ForearmR",  "ForearmR",  [0, -2, 0]),
    ("SOCKET_HandL",     "HandL",     [0, -2, 0]),
    ("SOCKET_HandR",     "HandR",     [0, -2, 0]),
    ("SOCKET_RingL",     "HandL",     [0, -3.5, 1.6]),
    ("SOCKET_RingR",     "HandR",     [0, -3.5, 1.6]),
    ("SOCKET_GripR",     "HandR",     [0, -2, 1.2]),
    ("SOCKET_GripL",     "HandL",     [0, -2, 1.2]),
    ("SOCKET_ThighL",    "ThighL",    [0, -2, 0]),
    ("SOCKET_ThighR",    "ThighR",    [0, -2, 0]),
    ("SOCKET_ShinL",     "ShinL",     [0, -1.5, 0]),
    ("SOCKET_ShinR",     "ShinR",     [0, -1.5, 0]),
    ("SOCKET_FootL",     "FootL",     [0, -1.5, 0]),
    ("SOCKET_FootR",     "FootR",     [0, -1.5, 0]),
    ("SOCKET_Tail",      "Tail03",    [0, 0, -1]),
]

GRID = AUTHOR_GRID  # krok autorski


def snap(v, minimum=0.0):
    """Kwantyzacja do siatki i przeliczenie na docelowe VU.

    Wymiary w tym pliku podajemy w jednostkach autorskich (te same liczby co
    w v3.0), a snap() mnozy je przez RES. Dzieki temu zageszczenie siatki to
    zmiana JEDNEJ stalej, a nie przepisywanie kazdej bryly.

    Kwantyzacja likwiduje z-fighting: w v2 wymiary typu 0.0125 czy 0.084 nie
    lezaly na zadnej wspolnej siatce, przez co scianki sasiednich bryl migotaly.
    """
    q = round(float(v) / GRID) * GRID
    if minimum and abs(q) < minimum:
        q = minimum if v >= 0 else -minimum
    return round(q * RES, 4)


# --------------------------------------------------------- sloty ekwipunku
# fit  = kanoniczna bryla ciala, ktora slot ma pokryc (lokalnie wzgledem socketu)
# shell= o ile VU zbroja rosnie na kazdej scianie ponad fit
# hides= czesci ciala do ukrycia po zalozeniu (zeby nic nie przebijalo)
def slot(socket, fit_min, fit_size, shell, hides=None, mirror_of=None, kind="armor"):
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


SLOTS = OrderedDict([
    # glowa
    ("helmet",     slot("SOCKET_Head",  [-5.5, -4.5, -4.5], [11, 9, 9], 0.5,
                        ["Hair.*"])),
    ("mask",       slot("SOCKET_Face",  [-5.5, -1, -0.5], [11, 3.5, 1.0], 0.25, [])),
    ("earrings",   slot("SOCKET_Head",  [-5.5, 3.5, -1.4], [11, 3, 2.8], 0.0, [], kind="jewelry")),
    # tulow
    ("chest",      slot("SOCKET_Chest", [-4, -4, -3],   [8, 8, 6],    0.5,
                        ["Torso.ChestFur*"])),
    ("shoulder_l", slot("SOCKET_ShoulderL", [-2.25, -2, -2], [4.5, 3.5, 4], 0.25, [])),
    ("shoulder_r", slot("SOCKET_ShoulderR", [-2.25, -2, -2], [4.5, 3.5, 4], 0.25, [],
                        mirror_of="shoulder_l")),
    ("back",       slot("SOCKET_Back",  [-5, -13, -0.5], [10, 14, 0.5], 0.0, [])),
    ("belt",       slot("SOCKET_Belt",  [-4.25, -1, -3.25], [8.5, 2, 6.5], 0.0, [])),
    # rece
    ("bracer_l",   slot("SOCKET_ForearmL", [-1.5, -2, -1.5], [3, 4, 3], 0.25, [])),
    ("bracer_r",   slot("SOCKET_ForearmR", [-1.5, -2, -1.5], [3, 4, 3], 0.25, [],
                        mirror_of="bracer_l")),
    ("glove_l",    slot("SOCKET_HandL", [-2, -2, -2],   [4, 4, 4],    0.25,
                        ["HandL.Hand*", "HandL.PawPad*", "HandL.Claw*"])),
    ("glove_r",    slot("SOCKET_HandR", [-2, -2, -2],   [4, 4, 4],    0.25,
                        ["HandR.Hand*", "HandR.PawPad*", "HandR.Claw*"],
                        mirror_of="glove_l")),
    ("ring_l",     slot("SOCKET_RingL", [-0.6, -0.6, -0.6], [1.2, 1.2, 1.2], 0.0, [],
                        kind="jewelry")),
    ("ring_r",     slot("SOCKET_RingR", [-0.6, -0.6, -0.6], [1.2, 1.2, 1.2], 0.0, [],
                        kind="jewelry", mirror_of="ring_l")),
    # nogi
    ("legs_l",     slot("SOCKET_ThighL", [-2, -2, -2],  [4, 4, 4],    0.25, [])),
    ("legs_r",     slot("SOCKET_ThighR", [-2, -2, -2],  [4, 4, 4],    0.25, [],
                        mirror_of="legs_l")),
    ("boot_l",     slot("SOCKET_ShinL", [-2, -4.5, -2.25], [4, 6, 6], 0.25,
                        ["FootL.*", "ShinL.Shin*", "ShinL.Ankle*"])),
    ("boot_r",     slot("SOCKET_ShinR", [-2, -4.5, -2.25], [4, 6, 6], 0.25,
                        ["FootR.*", "ShinR.Shin*", "ShinR.Ankle*"], mirror_of="boot_l")),
    # bron / ogon
    ("weapon_main", slot("SOCKET_GripR", [-1, -1, -1],  [2, 2, 2],    0.0, [], kind="weapon")),
    ("weapon_off",  slot("SOCKET_GripL", [-1, -1, -1],  [2, 2, 2],    0.0, [], kind="weapon")),
    ("tail_charm",  slot("SOCKET_Tail",  [-1.2, -1.2, -1.2], [2.4, 2.4, 2.4], 0.0, [],
                         kind="jewelry")),
])

# --------------------------------------------------------------- role koloru
COLOR_ROLES = [
    "fur", "fur_light", "fur_dark", "belly",
    "eye", "eye_dark", "eye_glint",
    "nose", "whisker", "ear_inner", "paw_pad", "claw",
    "scarf", "scarf_light", "scarf_dark",
    "cloth", "leather", "metal", "metal_dark", "accent", "gem",
]

EMISSIVE_ROLES = {"eye": 1.6, "eye_glint": 2.2, "gem": 1.8}



# ---------------------------------------------------------------- bryly ciala
def part(name, bone, mn, size, color, group=None):
    return OrderedDict([
        ("name", name), ("bone", bone), ("group", group or bone),
        ("min", [snap(v) for v in mn]),
        ("size", [snap(v, GRID) for v in size]),
        ("color", color),
    ])


# --------------------------------------------------------------- sciecia
def _ring(name, bone, mn, size, cut, steps, color, g):
    """Poziomy pierscien o scietych naroznikach: 2*steps+1 SASIADUJACYCH plyt.

    steps=1 -> przekroj osmiokata (jeden schodek na naroznik)
    steps=2 -> na kazdej krawedzi stoja DWA elementy, nie jeden; sylwetka
               przestaje czytac sie jak klocek

    Plyty sasiaduja, nie nachodza na siebie - inaczej wspolplaszczyznowe
    scianki zaczynaja migotac (z-fighting).
    """
    x0, y0, z0 = mn
    xs, ys, zs = size
    inset = cut * steps
    out = [part(name, bone, [x0 + inset, y0, z0], [xs - 2 * inset, ys, zs], color, g)]
    for k in range(steps):
        zi = cut * (steps - k)
        out.append(part("%s_l%d" % (name, k + 1), bone,
                        [x0 + k * cut, y0, z0 + zi], [cut, ys, zs - 2 * zi], color, g))
        out.append(part("%s_r%d" % (name, k + 1), bone,
                        [x0 + xs - (k + 1) * cut, y0, z0 + zi], [cut, ys, zs - 2 * zi], color, g))
    return out


def chamfer(name, bone, mn, size, color, group=None, cut=0.5, steps=2, round_y=False):
    """Rozbija JEDNA logiczna bryle na kilka klockow ze scietymi naroznikami.

    To jest odpowiedz na "modele maja byc mniej kwadratowe": zamiast pudelka
    z ostrym katem 90 stopni na krawedzi stoi schodek z `steps` stopni.

      round_y=False -> sciete 4 krawedzie pionowe        (2*steps+1 klockow)
      round_y=True  -> sciete rowniez gora i dol         (+2*steps klockow)

    Laczny scios na naroznik to cut*steps i musi byc mniejszy niz polowa
    najkrotszego boku - inaczej funkcja oddaje zwykly klocek.
    """
    g = group or bone
    mn = [float(v) for v in mn]
    size = [float(v) for v in size]
    total = cut * steps
    while steps > 0 and min(size) <= 2 * cut * steps:
        steps -= 1
        total = cut * steps
    if steps == 0:
        return [part(name, bone, mn, size, color, g)]
    if not round_y:
        return _ring(name, bone, mn, size, cut, steps, color, g)
    out = _ring(name, bone, [mn[0], mn[1] + total, mn[2]],
                [size[0], size[1] - 2 * total, size[2]], cut, steps, color, g)
    for k in range(steps):
        ins = cut * (steps - k)
        cap = [size[0] - 2 * ins, cut, size[2] - 2 * ins]
        out.append(part("%s_yb%d" % (name, k + 1), bone,
                        [mn[0] + ins, mn[1] + k * cut, mn[2] + ins], cap, color, g))
        out.append(part("%s_yt%d" % (name, k + 1), bone,
                        [mn[0] + ins, mn[1] + size[1] - (k + 1) * cut, mn[2] + ins],
                        cap, color, g))
    return out



# ------------------------------------------------------- woksowanie bryl
def voxelize(fn, bounds, step=0.5):
    """Probkuje bryle opisana funkcja fn(x, y, z) -> bool na siatce.

    Sciecie krawedzi (chamfer) potrafi zaokraglic naroza, ale sciana miedzy
    nimi zostaje plaska - dlatego tyl czaszki dalej czytal sie jak pudelko.
    Tutaj ksztalt opisujemy wzorem, a siatka po prostu go probkuje, wiec
    zaokraglenie jest prawdziwe w kazdym kierunku.
    """
    (x0, x1), (y0, y1), (z0, z1) = bounds
    nx = int(round((x1 - x0) / step))
    ny = int(round((y1 - y0) / step))
    nz = int(round((z1 - z0) / step))
    grid = [[[False] * nz for _ in range(ny)] for _ in range(nx)]
    for i in range(nx):
        cx = x0 + (i + 0.5) * step
        for j in range(ny):
            cy = y0 + (j + 0.5) * step
            for k in range(nz):
                cz = z0 + (k + 0.5) * step
                grid[i][j][k] = bool(fn(cx, cy, cz))
    return grid, (x0, y0, z0), (nx, ny, nz)


def greedy_boxes(grid, origin, dims, step):
    """Scala wypelnione komorki w jak najmniej prostopadloscianow.

    Bez tego oble bryly mialyby tysiace jednostkowych szescianow. Rozrost
    idzie kolejno w X, potem Z, potem Y - zachlannie, ale w praktyce daje
    kilkadziesiat brył zamiast tysiecy.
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


def solid(name, bone, fn, bounds, color, group=None, step=0.5):
    """Bryla opisana wzorem -> lista prostopadloscianow gotowych do speca."""
    grid, origin, dims = voxelize(fn, bounds, step)
    boxes = greedy_boxes(grid, origin, dims, step)
    g = group or bone
    return [part("%s%02d" % (name, i + 1), bone, mn, sz, color, g)
            for i, (mn, sz) in enumerate(boxes)]



def mirrored(p, new_name, new_bone=None):
    """Lustro w osi X. min.x -> -(min.x + size.x)."""
    q = OrderedDict(p)
    q["name"] = new_name
    if new_bone:
        q["bone"] = new_bone
        q["group"] = new_bone
    m = list(p["min"])
    s = p["size"]
    m[0] = -(m[0] + s[0])
    q["min"] = m
    return q


parts = []

# --- GLOWA: bryla opisana wzorem, woksowana i scalona -----------------------
# Czaszka to superelipsoida (wykladnik 2.8 - oble narozniki, ale nadal
# rozpoznawalnie "voxelowa"), zwezona ku szczece i lekko ku czubkowi.
# Przod jest scinany plaszczyzna z = 4.5, zeby twarz miala rowna powierzchnie
# pod oczy; tyl i boki pozostaja zaokraglone w kazdym kierunku.
HEAD_CY = 4.5
HEAD_RX = 5.5          # rowno z fit-boxem helmu
HEAD_RY = 4.75
HEAD_RZ_BACK = 4.5      # tyl czaszki - kopula
HEAD_RZ_FRONT = 7.0     # przod celowo "za duzy": scinany plaszczyzna twarzy
FACE_PLANE = 4.5


def _head_solid(x, y, z):
    """Superelipsoida o ROZNYCH promieniach w przod i w tyl.

    Jeden promien nie wystarczy: albo tyl jest plaski, albo twarz robi sie
    wypukla i oczy odstaja od niej na krawedziach. Duzy promien z przodu daje
    plaska sciane pod oczy (scinana przez FACE_PLANE), maly z tylu - kopule.

    Wykladnik dla Y jest wyzszy, dzieki czemu czubek czaszki jest plaski
    i uszy maja na czym siedziec.
    """
    if z > FACE_PLANE:
        return False
    t = (y - HEAD_CY) / HEAD_RY               # -1 (podbrodek) .. 1 (czubek)
    if abs(t) > 1.0:
        return False
    if t < 0:
        k = 1.0 - 0.34 * (abs(t) ** 1.5)      # zwezona szczeka
    else:
        k = 1.0 - 0.10 * (t ** 2.0)           # lekko zwezony czubek
    rx = HEAD_RX * k
    rz = (HEAD_RZ_FRONT if z >= 0.0 else HEAD_RZ_BACK) * k
    n, m = 2.8, 3.6
    return (abs(x / rx) ** n + abs(t) ** m + abs(z / rz) ** n) <= 1.0


parts += solid("Skull", "Head", _head_solid,
               ((-6.0, 6.0), (-0.5, 9.5), (-5.0, 4.5)), "fur", "Head")

# --- PYSK: stozkowy klin zaokraglony w przekroju, nie dwa placki ------------
MUZZLE_Z0, MUZZLE_Z1 = 4.25, 6.5


def _muzzle_solid(x, y, z):
    t = (z - MUZZLE_Z0) / (MUZZLE_Z1 - MUZZLE_Z0)   # 0 przy twarzy, 1 na nosie
    if t < 0.0 or t > 1.0:
        return False
    rx = 2.9 * (1.0 - 0.42 * t) * (1.0 - 0.25 * t * t)
    ry = 1.7 * (1.0 - 0.30 * t)
    cy = 3.3 - 0.25 * t
    n = 2.4
    return (abs(x / rx) ** n + abs((y - cy) / ry) ** n) <= 1.0


parts += solid("Muzzle", "Head", _muzzle_solid,
               ((-3.0, 3.0), (1.0, 5.25), (MUZZLE_Z0, MUZZLE_Z1)), "belly", "Head")

parts += [
    # Kepki futra przy policzkach - odstaja na boki i lamia zarys.
    part("CheekTuftL",  "Head", [-6.25, 2.5, -1.0], [1.25, 2.25, 3.5], "fur_light", "Head"),
    part("CheekTuftR",  "Head", [5.0, 2.5, -1.0],   [1.25, 2.25, 3.5], "fur_light", "Head"),
    part("BrowRidgeL",  "Head", [-5.0, 6.5, -3.5],  [2.25, 0.75, 7.5], "fur_dark", "Head"),
    part("BrowRidgeR",  "Head", [2.75, 6.5, -3.5],  [2.25, 0.75, 7.5], "fur_dark", "Head"),
    part("CrownStripe", "Head", [-1.0, 8.5, -3.5],  [2.0, 0.75, 6.5], "fur_dark", "Head"),
    part("ChinPatch",   "Head", [-1.5, 1.25, 3.75], [3.0, 1.0, 0.75], "fur_light", "Head"),
    part("Nose",        "Head", [-0.75, 3.25, 6.25], [1.5, 0.75, 0.5], "nose", "Head"),
    part("NoseTop",     "Head", [-0.5, 4.0, 6.0],   [1.0, 0.5, 0.5], "nose", "Head"),
    part("MouthStem",   "Head", [-0.25, 2.5, 6.0],  [0.5, 0.75, 0.25], "nose", "Head"),
    part("MouthCurveL", "Head", [-1.5, 2.25, 5.75], [1.25, 0.25, 0.25], "nose", "Head"),
    part("MouthCurveR", "Head", [0.25, 2.25, 5.75], [1.25, 0.25, 0.25], "nose", "Head"),
    # Wasy wyrastaja z boku pyska.
    part("WhiskerL1",   "Head", [-4.5, 3.25, 5.0],  [2.75, 0.25, 0.25], "whisker", "Head"),
    part("WhiskerL2",   "Head", [-4.0, 2.5, 5.0],   [2.25, 0.25, 0.25], "whisker", "Head"),
    part("WhiskerR1",   "Head", [1.75, 3.25, 5.0],  [2.75, 0.25, 0.25], "whisker", "Head"),
    part("WhiskerR2",   "Head", [1.75, 2.5, 5.0],   [2.25, 0.25, 0.25], "whisker", "Head"),
]

# --- OCZY: pelne swiecace krazki, bez zrenicy --------------------------------
# Kolor pochodzi z roli "eye" i jest w pelni wymienny w kreatorze postaci
# (PurrianAvatarV3.set_eye_color). Zadna inna bryla go nie uzywa, wiec zmiana
# koloru oczu nie rusza niczego poza oczami.
for side, sx in (("L", -1.0), ("R", 1.0)):
    cx = sx * 2.75
    # Krzyz z dwoch prostokatow daje zaokraglony krazek zamiast kwadratu,
    # a ciemna obwodka pod spodem odcina go od futra.
    parts += [
        part("EyeRim%s" % side,   "Head", [cx - 1.50, 4.00, 4.25], [3.0, 3.25, 0.25], "eye_dark", "Eyes"),
        part("EyeWide%s" % side,  "Head", [cx - 1.25, 4.50, 4.50], [2.5, 2.25, 0.25], "eye", "Eyes"),
        part("EyeTall%s" % side,  "Head", [cx - 1.00, 4.25, 4.50], [2.0, 2.75, 0.25], "eye", "Eyes"),
    ]

# --- USZY: trzystopniowy zbieg = koci trojkat, nie kroliczy prostokat -----
ear_parts = [
    *chamfer("EarBase", "EarL", [-2.0, 0, -1.5],  [4.0, 1.5, 3.0], "fur", "EarL", cut=0.125, steps=2),
    *chamfer("EarMid",  "EarL", [-1.5, 1.5, -1.25], [3.0, 1.5, 2.5], "fur", "EarL", cut=0.125, steps=2),
    part("EarTip",   "EarL", [-1.0, 3.0, -0.75], [2.0, 1.5, 1.75], "fur"),
    part("EarCap",   "EarL", [-0.5, 4.5, -0.5], [1.0, 1.0, 1.0], "fur_dark"),
    part("EarInnerA", "EarL", [-1.2, 0.3, 1.2], [2.4, 1.5, 0.35], "ear_inner"),
    part("EarInnerB", "EarL", [-0.8, 1.7, 0.9], [1.6, 1.4, 0.35], "ear_inner"),
]
for p in ear_parts:
    parts.append(p)
    parts.append(mirrored(p, p["name"], "EarR"))

# --- SZYJA ---------------------------------------------------------------
parts += chamfer("Neck", "Neck", [-2.5, -1.25, -2], [5, 2.5, 4], "fur_dark", cut=0.125, steps=3)

# --- TORS (bone Spine, y=10) ---------------------------------------------
# Ten sam zabieg co przy glowie: bryla opisana wzorem zamiast pudelka ze
# scietymi krawedziami. Inaczej oble glowa i kanciasty tulow gryzlyby sie
# stylistycznie.
def _torso_solid(x, y, z):
    t = (y - 4.0) / 4.0
    if abs(t) > 1.0:
        return False
    k = 1.0 - 0.12 * (t ** 2)
    rx, rz = 4.0 * k, 3.0 * k
    n, m = 2.6, 3.8
    return (abs(x / rx) ** n + abs(t) ** m + abs(z / rz) ** n) <= 1.0


TORSO_PARTS = solid("Torso", "Spine", _torso_solid,
                    ((-4.0, 4.0), (0.0, 8.0), (-3.0, 3.0)), "fur", "Torso")

parts += [
    *TORSO_PARTS,
    part("ChestFur",  "Spine", [-2.6, 0.6, 2.9], [5.2, 6.2, 0.7], "belly",    "Torso"),
    part("ShoulderLineL", "Spine", [-4.1, 6.4, -3.1], [1.4, 1.8, 6.2], "fur_dark", "Torso"),
    part("ShoulderLineR", "Spine", [2.7, 6.4, -3.1], [1.4, 1.8, 6.2], "fur_dark", "Torso"),
    part("HipBand",   "Spine", [-4.1, 0, -3.1], [8.2, 1.2, 6.2], "fur_dark", "Torso"),
]

# --- SZAL: znak rozpoznawczy rasy, siedzi na Chest, nie na zbroi ----------
parts += [
    part("ScarfWrap",  "Chest", [-4.6, -0.6, -3.6], [9.2, 2.6, 7.2], "scarf",       "Scarf"),
    part("ScarfKnot",  "Chest", [-1.6, -1.6, 3.0],  [3.2, 2.2, 1.4], "scarf_light", "Scarf"),
    part("ScarfTail1", "Chest", [-4.9, -4.6, 2.4],  [2.2, 4.0, 1.0], "scarf_dark",  "Scarf"),
    part("ScarfTail2", "Chest", [-5.3, -7.8, 1.9],  [1.8, 3.4, 0.9], "scarf_dark",  "Scarf"),
    part("ScarfTail3", "Chest", [-5.6, -10.6, 1.5], [1.5, 2.8, 0.8], "scarf_dark", "Scarf"),
]

# --- RECE ----------------------------------------------------------------
arm_defs = [
    ("ShoulderCap", "ShoulderL", [-2, -1.2, -2],   [4, 2.4, 4],  "fur"),
    ("UpperArm",    "UpperArmL", [-1.5, -5, -1.5], [3, 5, 3],    "fur"),
    ("Forearm",     "ForearmL",  [-1.5, -4, -1.5], [3, 4, 3],    "fur"),
    ("ArmCuff",     "ForearmL",  [-1.6, -4.1, -1.6], [3.2, 0.8, 3.2], "fur_dark"),
    ("Cuff",        "ForearmL",  [-1.7, -1, -1.7], [3.4, 1, 3.4], "leather"),
    ("Hand",        "HandL",     [-2, -4, -2],     [4, 4, 4],    "belly"),
    ("PawPad",      "HandL",     [-1.5, -4.2, -1], [3, 0.4, 3],  "paw_pad"),
]
for base, bone, mn, size, color in arm_defs:
    l = part(base + "L", bone, mn, size, color)
    parts.append(l)
    parts.append(mirrored(l, base + "R", bone[:-1] + "R"))
for i in range(3):
    cl = part("ClawL%02d" % (i + 1), "HandL",
              [-1.6 + i * 1.1, -3.8, 1.9], [0.8, 0.8, 0.6], "claw")
    parts.append(cl)
    parts.append(mirrored(cl, "ClawR%02d" % (i + 1), "HandR"))

# --- NOGI ----------------------------------------------------------------
leg_defs = [
    ("Thigh", "ThighL", [-2, -4, -2],       [4, 4, 4],       "fur",       0.75, False),
    ("Shin",  "ShinL",  [-2, -3, -2],       [4, 3, 4],       "fur",       0.75, False),
    ("Foot",  "FootL",  [-2, -3, -2],       [4, 2.5, 5],     "fur_light", 0.5,  False),
    ("Sole",  "FootL",  [-2, -3.25, -2],    [4, 0.75, 5.25], "fur_dark",  0.5,  False),
    ("Ankle", "ShinL",  [-2.25, -3.25, -2.25], [4.5, 0.75, 4.5], "fur_dark", 0.75, False),
]
for base, bone, mn, size, color, cut, oble in leg_defs:
    for piece in chamfer(base + "L", bone, mn, size, color, cut=0.125,
                         steps=int(round(cut / 0.125)), round_y=oble):
        parts.append(piece)
        parts.append(mirrored(piece, piece["name"].replace(base + "L", base + "R", 1),
                              bone[:-1] + "R"))
for i in range(3):
    t = part("ToeL%02d" % (i + 1), "FootL",
             [-1.6 + i * 1.15, -2.5, 2.85], [0.9, 0.7, 0.45], "fur_dark")
    parts.append(t)
    parts.append(mirrored(t, "ToeR%02d" % (i + 1), "FootR"))

# --- OGON ----------------------------------------------------------------
tail_sizes = [3.0, 2.6, 2.2, 1.9, 1.6]
for i, ts in enumerate(tail_sizes):
    parts += chamfer("TailSeg%02d" % (i + 1), "Tail%02d" % (i + 1),
                     [-ts / 2, -ts / 2, -ts], [ts, ts, ts * 1.05],
                     "fur" if i % 2 == 0 else "fur_light", "Tail",
                     cut=0.125, steps=(3 if ts >= 2.0 else 2), round_y=True)
parts.append(part("TailTipMark", "Tail05", [-0.85, -0.85, -1.75],
                  [1.7, 1.7, 0.5], "fur_dark", "Tail"))


# ------------------------------------------------------------------ palety
PALETTES = [
    {"id": "ocean", "name": "Oceaniczny", "fur": "#2b4f5c", "fur_light": "#3f6d78",
     "fur_dark": "#1d3a44", "belly": "#5b8d94", "eye": "#ffd84a", "scarf": "#a94752"},
    {"id": "moon", "name": "Ksiezycowy", "fur": "#4b5163", "fur_light": "#6d7488",
     "fur_dark": "#343949", "belly": "#8d94a6", "eye": "#b9f4dc", "scarf": "#72536f"},
    {"id": "forest", "name": "Lesny", "fur": "#334f46", "fur_light": "#4e6f63",
     "fur_dark": "#22362f", "belly": "#7c9a8a", "eye": "#f0cc64", "scarf": "#934b3c"},
    {"id": "ember", "name": "Zar", "fur": "#4f3a37", "fur_light": "#6f524a",
     "fur_dark": "#332524", "belly": "#997a6c", "eye": "#ffd98a", "scarf": "#a73f3f"},
    {"id": "snow", "name": "Sniezny", "fur": "#8e9aa4", "fur_light": "#b3bec6",
     "fur_dark": "#697580", "belly": "#dbe3e8", "eye": "#ffe582", "scarf": "#9a495c"},
    {"id": "ash", "name": "Popiolowy", "fur": "#23272e", "fur_light": "#3a3f48",
     "fur_dark": "#15181d", "belly": "#4d545e", "eye": "#ffe27a", "scarf": "#b05055"},
]

# Presety do kreatora postaci. Kolor oczu jest CELOWO odciety od palety
# futra - gracz miesza je niezaleznie.
EYE_COLORS = [
    {"id": "amber",   "name": "Bursztyn",   "color": "#ffd23d"},
    {"id": "gold",    "name": "Zloto",      "color": "#ffb02e"},
    {"id": "lime",    "name": "Limonka",    "color": "#c6f24a"},
    {"id": "jade",    "name": "Jadeit",     "color": "#5ce0a8"},
    {"id": "ice",     "name": "Lod",        "color": "#8fd8f5"},
    {"id": "violet",  "name": "Fiolet",     "color": "#c48bf0"},
    {"id": "ember",   "name": "Zar",        "color": "#ff7a4a"},
    {"id": "blood",   "name": "Krew",       "color": "#f0505a"},
    {"id": "moon",    "name": "Ksiezyc",    "color": "#eef2f5"},
    {"id": "void",    "name": "Pustka",     "color": "#7f6ff0"},
]

FIXED_COLORS = {
    "eye_dark": "#101a20", "eye_glint": "#fffbe0", "nose": "#12181d",
    "whisker": "#e9e2d2", "ear_inner": "#c88a90", "paw_pad": "#b9757c",
    "claw": "#e8e2d4", "cloth": "#6a5f52", "leather": "#5d4432",
    "metal": "#c8d2d6", "metal_dark": "#8b979d", "accent": "#d8b25e",
    "gem": "#5ad9c7",
}

spec = OrderedDict([
    ("schema", "cubeforge.purrian-body-spec.v3"),
    ("race_id", "purrianie"),
    ("voxel_size", VOXEL_SIZE),
    ("grid_res", RES),
    ("landmarks_vu", OrderedDict([
        ("ground", 0), ("knee", 6 * RES), ("hip", 10 * RES), ("chest", 16 * RES),
        ("neck", 18 * RES), ("chin", 21 * RES), ("eye_line", EYE_LINE * RES),
        ("body_top", BODY_TOP * RES), ("ear_top", EAR_TOP * RES),
    ])),
    ("proportions_note",
     "Glowa = 10 VU z 29 VU wzrostu (34%). Rozstaw barkow 14 VU. "
     "Kanon chibi: glowa szeroka, tors krotki, dlonie i stopy przewymiarowane."),
    ("bones", [OrderedDict([("id", b), ("parent", p),
                            ("offset_vu", [snap(v) for v in o]),
                            ("rotation_deg", r)]) for b, p, o, r in BONES]),
    ("sockets", [OrderedDict([("id", s), ("bone", b),
                          ("offset_vu", [snap(v) for v in o])])
                 for s, b, o in SOCKETS]),
    ("equipment_slots", SLOTS),
    ("color_roles", COLOR_ROLES),
    ("emissive_roles", EMISSIVE_ROLES),
    ("fixed_colors", FIXED_COLORS),
    ("palettes", PALETTES),
    ("eye_colors", EYE_COLORS),
    ("body_parts", parts),
])

if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "purrian_body_spec.json"
    with open(out, "w", encoding="utf-8") as f:
        json.dump(spec, f, indent=2, ensure_ascii=False)
    print("zapisano %s  (%d bryl, %d kosci, %d socketow, %d slotow)"
          % (out, len(parts), len(BONES), len(SOCKETS), len(SLOTS)))
