#!/usr/bin/env python3
"""Definicje ras CubeForge.

Kazda rasa to zestaw proporcji + kilka funkcji ksztaltu. Cala reszta - rig,
sockety, fit-boxy ekwipunku - wylicza sie z tych liczb w race_lib.

Ton: bajkowy i przyjazny (blizej Cube World). Zadnych kosci na wierzchu,
zadnych wylamanych klow - cechy ras czytaja sie przez sylwetke i kolor.

Ubranie jest WTOPIONE w model rasy: kazda rasa ma wlasny strój bazowy, zeby
kreator postaci i ekran ekwipunku nigdy nie pokazywaly nagiej bryly. Strój
miesci sie wewnatrz fit-boxow, wiec zbroja zaklada sie na niego bez przenikania.

Wymiary w jednostkach autorskich: 1 = 1/16 metra.
"""

from dataclasses import dataclass, field
from race_lib import part, mirrored, solid, capsule, grown, clip_y, boxel


# ------------------------------------------------------------- podzespoly
@dataclass
class Ears:
    kind: str = "point"        # point | round | long | fin
    x: float = 2.75
    y: float = 9.0
    z: float = -0.5
    rot_l: tuple = (0, 0, 10)
    height: float = 5.0
    width: float = 4.0
    depth: float = 3.0


@dataclass
class Tail:
    segments: int = 5
    back: float = 3.0
    step: float = 2.2
    curl: float = 22.0
    size: float = 3.0
    taper: float = 0.82
    bushy: bool = False


@dataclass
class Muzzle:
    length: float = 2.25
    width: float = 2.9
    height: float = 1.7
    cy: float = 3.3
    narrow: float = 0.42
    n: float = 2.4


@dataclass
class Outfit:
    """Strój bazowy rasy. Wszystkie wartosci to ulamki odpowiednich kosci,
    wiec ten sam opis dziala na gnomie i na ogrze."""
    top: float = 0.88          # dokad siega tunika w gore (ulamek torsu)
    bottom: float = 0.02
    skirt: float = 0.0         # ile zwisa ponizej bioder (ulamek uda)
    sleeve: float = 0.0        # ulamek ramienia zakryty rekawem
    pants: float = 0.95        # ulamek uda zakryty nogawka
    shin: float = 0.0          # ulamek lydki zakryty nogawka
    boots: float = 0.55        # ulamek lydki w cholewce buta
    collar: bool = True
    grow: float = 0.5          # pol voxela; skorupa slotu ma 0.5 wiecej


@dataclass
class Race:
    id: str
    name: str
    note: str
    foot: float = 3.0
    shin: float = 3.0
    thigh: float = 4.0
    torso: float = 8.0
    neck: float = 1.0
    head: float = 9.0
    torso_w: float = 8.0
    torso_d: float = 6.0
    shoulder_x: float = 4.0
    shoulder_y: float = 1.0
    arm_out: float = 2.0
    arm_flare: float = 4.0
    arm_w: float = 3.0
    upper_arm: float = 5.0
    forearm: float = 4.0
    hand: float = 4.0
    leg_x: float = 2.25
    leg_w: float = 4.0
    foot_d: float = 6.0
    head_rx: float = 5.5
    head_ry: float = 4.75
    head_rz_back: float = 4.5
    head_rz_front: float = 7.0
    head_n: float = 2.8
    head_m: float = 3.6
    head_corner: float = 1.0
    jaw_taper: float = 0.34
    crown_taper: float = 0.10
    face_plane: float = 4.5
    eye_h: float = 0.58
    eye_w: float = 2.5
    eye_gap: float = 2.75
    eye_style: str = "orb"     # orb | round_glow | pupil | hollow | bulge
    ears: Ears = None
    tail: Tail = None
    muzzle: Muzzle = None
    outfit: Outfit = field(default_factory=Outfit)
    extras: str = ""
    palettes: list = field(default_factory=list)


# --------------------------------------------------------------- ksztalty
# Wszystko jest tu budowane z PELNYCH VOXELI. Zadnych elipsoid - przy 9
# voxelach na szerokosc glowy gladkie bryly czytaja sie jak plastik, a nie
# jak model voxelowy. Zaokraglenie = sciecie osmiu naroznych komorek.

def build_head(r):
    hw, hd = r.head_rx * 2.0, r.head_rz_back + r.head_rz_front
    mn = [-hw / 2, 0, -r.head_rz_back]
    if r.head_corner > 1.0:
        x0, y0, z0 = mn
        c = r.head_corner

        def rounded_skull(x, y, z):
            edge_x = x < x0 + c or x > x0 + hw - c
            edge_y = y < y0 + c or y > y0 + r.head - c
            edge_z = z < z0 + c or z > z0 + hd - c
            return not (edge_x and edge_y and edge_z)

        out = solid("Skull", "Head", rounded_skull,
                    ((x0, x0 + hw), (y0, y0 + r.head), (z0, z0 + hd)),
                    "skin", "Head", step=0.5)
    else:
        out = boxel("Skull", "Head", mn, [hw, r.head, hd],
                    "skin", "Head", corner=r.head_corner)
    return out


def build_face(r):
    """Twarz to kilka voxeli na przedniej scianie. W Cube World to dokladnie
    tyle: dwa oczy, kreska ust, czasem nos."""
    out = []
    zf = r.face_plane
    ey = r.head * r.eye_h
    w = r.eye_w
    h = w * 1.5                    # oko jest WYZSZE niz szersze - tak jest w referencie
    for side, sx in (("L", -1.0), ("R", 1.0)):
        cx = sx * r.eye_gap - w / 2.0
        if r.eye_style == "pupil":
            out += [
                part("EyeWhite" + side, "Head", [cx, ey, zf], [w, h, 0.5], "eye_glint", "Eyes"),
                part("EyeIris" + side, "Head", [cx + (w - 1.0) * (0.5 + 0.35 * sx), ey + 0.5, zf + 0.5],
                     [1.0, h - 1.0, 0.5], "eye", "Eyes"),
            ]
        elif r.eye_style == "round_glow":
            # Plaskie, schodkowe kolo 3x4. Kazdy element lezy na plaszczyznie
            # twarzy; "okraglosc" bierze sie z wycietych rogow, nie z kuli.
            # Dzieki temu oczy sa duze i przyjazne, ale nigdy nie wygladaja
            # jak doczepione lampy albo owadzie galki.
            center_x = sx * r.eye_gap
            rim_w = max(3.5, w)
            rim_h = 4.0
            out += [
                part("EyeRim%sTop" % side, "Head",
                     [center_x - rim_w / 2 + 0.5, ey, zf],
                     [rim_w - 1.0, 0.5, 0.5], "eye_dark", "Eyes"),
                part("EyeRim%s" % side, "Head",
                     [center_x - rim_w / 2, ey + 0.5, zf],
                     [rim_w, rim_h - 1.0, 0.5], "eye_dark", "Eyes"),
                part("EyeRim%sBottom" % side, "Head",
                     [center_x - rim_w / 2 + 0.5, ey + rim_h - 0.5, zf],
                     [rim_w - 1.0, 0.5, 0.5], "eye_dark", "Eyes"),
                part("Eye%sTop" % side, "Head",
                     [center_x - 0.75, ey + 0.5, zf + 0.5],
                     [1.5, 0.5, 0.5], "eye", "Eyes"),
                part("Eye%s" % side, "Head",
                     [center_x - 1.25, ey + 1.0, zf + 0.5],
                     [2.5, 2.0, 0.5], "eye", "Eyes"),
                part("Eye%sBottom" % side, "Head",
                     [center_x - 0.75, ey + 3.0, zf + 0.5],
                     [1.5, 0.5, 0.5], "eye", "Eyes"),
            ]
        elif r.eye_style == "orb":
            out += [
                part("EyeRim" + side, "Head", [cx - 0.5, ey - 0.5, zf], [w + 1.0, h + 1.0, 0.5],
                     "eye_dark", "Eyes"),
                part("Eye" + side, "Head", [cx, ey, zf + 0.5], [w, h, 0.5], "eye", "Eyes"),
            ]
        elif r.eye_style == "hollow":
            out += [
                part("EyeSocket" + side, "Head", [cx - 0.5, ey - 0.5, zf - 0.5],
                     [w + 1.0, h + 1.0, 0.5], "eye_dark", "Eyes"),
                part("EyeSpark" + side, "Head", [cx, ey, zf - 0.25], [w, h, 0.5], "eye", "Eyes"),
            ]
        else:  # bulge - kule wystajace na wierzchu czaszki
            out += boxel("EyeBall" + side, "Head",
                         [sx * r.eye_gap - w, r.head - w * 0.9, zf - w * 0.9],
                         [w * 2, w * 1.6, w * 1.6], "eye", "Eyes", corner=1.0)
            out.append(part("EyePupil" + side, "Head",
                            [sx * r.eye_gap - 0.5, r.head - w * 0.4, zf + w * 0.6],
                            [1.0, 1.0, 0.5], "eye_dark", "Eyes"))
    if r.eye_style != "bulge" and r.muzzle is None:
        out.append(part("Nose", "Head", [-0.5, ey - 1.0, zf], [1.0, 1.0, 0.5], "skin_dark", "Head"))
    if r.muzzle is None:
        out.append(part("Mouth", "Head", [-1.0, r.head * 0.30, zf], [2.0, 0.5, 0.5], "eye_dark", "Head"))
    return out


def build_ears(r):
    e = r.ears
    if e is None:
        return []
    made = []
    if e.kind == "point":                       # koci / lisi: schodkowy trojkat
        # Cztery zwarte stopnie. Cala baza zaczyna sie tuz nad czaszka, zeby
        # ucho bylo osobna trojkatna sylwetka, a nie malym kolcem we wlosach.
        widths = [1.0, 0.70, 0.40]
        heights = [0.40, 0.35, 0.25]
        depths = [1.0, 0.78, 0.56]
        y = 0.0
        for i in range(3):
            width = e.width * widths[i]
            height = e.height * heights[i]
            depth = e.depth * depths[i]
            made.append(part("EarOuter%02d" % i, "EarL",
                             [-width / 2, y, -depth / 2],
                             [width, height, depth], "fur", "EarL"))
            y += height
        # Dwa plaskie piksele wewnetrznej malzowiny. To jedyny detal ucha;
        # pozostaje czytelny przy malej postaci i nie zmienia jej bryly.
        made += [
            part("EarInner01", "EarL",
                 [-e.width * 0.25, e.height * 0.16, e.depth * 0.50],
                 [e.width * 0.50, e.height * 0.22, 0.5], "fur_light", "EarL"),
            part("EarInner02", "EarL",
                 [-e.width * 0.13, e.height * 0.39, e.depth * 0.39],
                 [e.width * 0.26, e.height * 0.18, 0.5], "fur_light", "EarL"),
        ]
    elif e.kind == "long":                      # elfie / gnomie: schodkowy klin
        steps = 3
        for i in range(steps):
            f = 1.0 - i / float(steps)
            made.append(part("EarStep%02d" % (i + 1), "EarL",
                             [-(i + 1) * e.height / steps, i * 0.5, -e.width * f / 2],
                             [e.height / steps, max(1.0, f * 1.5), e.width * f],
                             "skin", "EarL"))
    elif e.kind == "fin":
        made.append(part("EarFin", "EarL", [-0.5, -e.height / 2, -e.depth / 2],
                         [1.0, e.height, e.depth], "skin_dark", "EarL"))
    else:                                       # round
        made.append(part("EarShell", "EarL", [-0.5, -e.height / 2, -e.depth / 2],
                         [1.0, e.height, e.depth], "skin", "EarL"))
    out = []
    for pp in made:
        out.append(pp)
        # Kosci uszu sa juz rozmieszczone symetrycznie. Drugie lustro
        # przesuwalo geometrie lokalnie i dawalo efekt anten.
        right = pp.copy()
        right["bone"] = "EarR"
        right["group"] = "EarR"
        out.append(right)
    return out


def build_muzzle(r):
    m = r.muzzle
    if m is None:
        return []
    # Pyszczek jest pixel-artem na twarzy, nie osobna bryla. Dwa jasne pola
    # policzkow + maly nos i rozdzielone kaciki ust czytaja sie jak kot nawet
    # z kamery gry. Zwarty czarny krzyzyk wygladal jak oczodoly czaszki.
    z = r.face_plane + 0.5
    pad_w = max(1.0, m.width)
    out = [
        part("MuzzlePadL", "Head", [-pad_w, m.cy - m.height, z],
             [pad_w, m.height * 1.5, 0.5], "belly", "Head"),
        part("MuzzlePadR", "Head", [0, m.cy - m.height, z],
             [pad_w, m.height * 1.5, 0.5], "belly", "Head"),
        part("MuzzleNose", "Head", [-0.75, m.cy + m.height * 0.10, z + 0.5],
             [1.5, 0.75, 0.5], "nose", "Head"),
        part("MuzzleMouthStem", "Head", [-0.25, m.cy - m.height * 0.50, z + 0.5],
             [0.5, 0.75, 0.5], "nose", "Head"),
        part("MuzzleMouthL", "Head", [-1.25, m.cy - m.height * 0.70, z + 0.5],
             [1.0, 0.5, 0.5], "nose", "Head"),
        part("MuzzleMouthR", "Head", [0.25, m.cy - m.height * 0.70, z + 0.5],
             [1.0, 0.5, 0.5], "nose", "Head"),
    ]
    return out


def build_tail(r):
    t = r.tail
    if t is None:
        return []
    out = []
    for i in range(t.segments):
        sz = max(1.0, round(t.size * (t.taper ** i) * 2) / 2.0)
        if t.bushy:
            sz = max(1.0, round(t.size * (1.0 + 0.25 * i / max(1, t.segments - 1)) * 2) / 2.0)
        out += boxel("TailSeg%02d" % (i + 1), "Tail%02d" % (i + 1),
                     [-sz / 2, -sz / 2, -sz], [sz, sz, sz],
                     "fur" if i % 2 == 0 else "fur_light", "Tail")
    return out


def build_outfit(r):
    """Strój to kilka pudelek naciagnietych na cialo. `grow` = pol voxela,
    czyli mniej niz skorupa slotu - zbroja zawsze zmiesci sie NA ubraniu."""
    o = r.outfit
    g = o.grow
    out = []
    y0, y1 = r.torso * o.bottom, r.torso * o.top
    out += boxel("Tunic", "Spine", [-r.torso_w / 2 - g, y0, -r.torso_d / 2 - g],
                  [r.torso_w + 2 * g, y1 - y0, r.torso_d + 2 * g],
                  "cloth", "Outfit", corner=0.5)
    out.append(part("Belt", "Spine", [-r.torso_w / 2 - g, 0.5, -r.torso_d / 2 - g],
                    [r.torso_w + 2 * g, 1.0, r.torso_d + 2 * g], "leather", "Outfit"))
    out.append(part("Buckle", "Spine", [-0.5, 0.5, r.torso_d / 2 + g],
                    [1.0, 1.0, 0.5], "accent", "Outfit"))
    if o.skirt > 0.0:
        out.append(part("Skirt", "Hips", [-r.torso_w / 2 - g, -r.thigh * o.skirt, -r.torso_d / 2 - g],
                        [r.torso_w + 2 * g, r.thigh * o.skirt, r.torso_d + 2 * g], "cloth", "Outfit"))
    for side in ("L", "R"):
        if o.sleeve > 0.0:
            out.append(part("Sleeve" + side, "UpperArm" + side,
                            [-r.arm_w / 2 - g, -r.upper_arm * o.sleeve, -r.arm_w / 2 - g],
                            [r.arm_w + 2 * g, r.upper_arm * o.sleeve, r.arm_w + 2 * g],
                            "cloth", "Outfit"))
        if o.pants > 0.0:
            out.append(part("Pants" + side, "Thigh" + side,
                            [-r.leg_w / 2 - g, -r.thigh * o.pants, -r.leg_w / 2 - g],
                            [r.leg_w + 2 * g, r.thigh * o.pants, r.leg_w + 2 * g],
                            "cloth_alt", "Outfit"))
        # Podeszwa lezy NA ziemi, nie pol voxela pod nia. Stary pojedynczy box
        # tworzyl brazowe podstawki pod stopami i wygladal jak blad modelu.
        shoe_min = [-r.leg_w / 2 - g, -r.foot, -r.leg_w / 2 - g]
        shoe_size = [r.leg_w + 2 * g, r.foot, r.foot_d + g]
        out.append(part("ShoeUpper" + side, "Foot" + side,
                        [shoe_min[0], shoe_min[1] + 0.5, shoe_min[2]],
                        [shoe_size[0], max(0.5, shoe_size[1] - 0.5), shoe_size[2]],
                        "cloth_alt", "Outfit"))
        out.append(part("ShoeSole" + side, "Foot" + side,
                        shoe_min, [shoe_size[0], 0.5, shoe_size[2]], "leather", "Outfit"))
    return out


def build_extras(r):
    out = []
    hx, hy = r.head_rx, r.head
    if "hair" in r.extras:
        # W referencie wlosy OPLATAJA czaszke: czapka na czubku, panele po bokach
        # schodzace ponizej linii oczu, tyl i grzywka nad czolem. Sama plyta na
        # czubku czytala sie jak beret.
        hd = r.head_rz_back + r.face_plane
        drop = hy * 0.45                      # jak nisko schodza boki
        out += boxel("HairCap", "Head", [-hx, hy - 2.0, -r.head_rz_back],
                     [hx * 2, 2.0, hd], "hair", "Hair", corner=1.0)
        for sx in (-1.0, 1.0):
            x0 = sx * hx - (1.0 if sx < 0 else 0.0)
            out.append(part("HairSide%s" % ("L" if sx < 0 else "R"), "Head",
                            [x0, hy - 2.0 - drop, -r.head_rz_back],
                            [1.0, drop, hd - 0.5], "hair", "Hair"))
        out.append(part("HairBack", "Head", [-hx, hy - 2.0 - drop * 0.8, -r.head_rz_back],
                        [hx * 2, drop * 0.8, 1.0], "hair", "Hair"))
        out.append(part("HairFringe", "Head", [-hx + 1.0, hy - 2.5, r.face_plane - 0.5],
                        [hx * 2 - 2.0, 0.5, 1.0], "hair", "Hair"))
    if "beard" in r.extras:
        # Broda zakrywa dolna polowe twarzy - jak u krasnoluda w Cube World.
        out.append(part("Beard", "Head", [-hx + 0.5, 0.0, -1.0],
                        [hx * 2 - 1.0, hy * 0.45, r.face_plane + 1.5], "hair", "Beard"))
        out.append(part("BeardChin", "Head", [-hx + 1.5, -1.5, r.face_plane - 1.0],
                        [hx * 2 - 3.0, 1.5, 2.0], "hair", "Beard"))
        out.append(part("Moustache", "Head", [-1.5, hy * 0.45, r.face_plane],
                        [3.0, 1.0, 1.0], "hair", "Beard"))
    if "tusks" in r.extras:
        for side, sx in (("L", -1.0), ("R", 1.0)):
            out.append(part("Tusk" + side, "Head", [sx * 1.5 - 0.5, r.head * 0.26, r.face_plane],
                            [1.0, 2.0, 1.0], "bone", "Head"))
    if "bignose" in r.extras:
        out.append(part("BigNose", "Head", [-1.0, r.head * r.eye_h - 2.0, r.face_plane],
                        [2.0, 2.0, 2.0], "skin_light", "Head"))
    if "throat" in r.extras:
        out.append(part("Throat", "Spine", [-r.torso_w * 0.3, r.torso * 0.55, r.torso_d / 2],
                        [r.torso_w * 0.6, r.torso * 0.4, 1.0], "belly", "Throat"))
    if "hood" in r.extras:
        out += boxel("Hood", "Head", [-hx - 0.5, hy * 0.35, -r.head_rz_back - 0.5],
                     [hx * 2 + 1.0, hy * 0.7, r.head_rz_back + r.face_plane * 0.6],
                     "cloth", "Hair", corner=1.0)
    if "whiskers" in r.extras:
        for side, sx in (("L", -1.0), ("R", 1.0)):
            x0 = sx * (r.muzzle.width + 1.5)
            out.append(part("Whisker" + side, "Head",
                            [min(x0, x0 - sx * 1.5), r.muzzle.cy, r.face_plane + 0.5],
                            [1.5, 0.5, 0.5], "whisker", "Head"))
    if "cheeks" in r.extras:
        # Dwa male stopnie rozszerzaja dol twarzy i lamia kwadrat czaszki.
        for side, sx in (("L", -1.0), ("R", 1.0)):
            out.append(part("CheekTuft" + side, "Head",
                            [(-r.head_rx if sx < 0 else r.head_rx - 1.0),
                             r.head * 0.25, r.face_plane - 1.5],
                            [1.0, 1.5, 1.5], "fur_light", "Head"))
    return out


def build_body(r):
    """Cale cialo z pelnych voxeli. Kilkadziesiat bryl zamiast tysiaca -
    to jest ta sama roznica, co miedzy Cube World a gladkim modelem 3D."""
    parts = []
    parts += build_head(r)
    parts += build_muzzle(r)
    parts += build_face(r)
    parts += build_ears(r)

    parts += boxel("Torso", "Spine", [-r.torso_w / 2, 0, -r.torso_d / 2],
                    [r.torso_w, r.torso, r.torso_d], "skin", "Torso", corner=0.5)

    aw = r.arm_w
    for side in ("L", "R"):
        parts.append(part("UpperArm" + side, "UpperArm" + side,
                          [-aw / 2, -r.upper_arm, -aw / 2], [aw, r.upper_arm, aw], "skin"))
        parts.append(part("Forearm" + side, "Forearm" + side,
                          [-aw / 2, -r.forearm, -aw / 2], [aw, r.forearm, aw], "skin"))
        parts += boxel("Hand" + side, "Hand" + side,
                       [-r.hand / 2, -r.hand, -r.hand / 2], [r.hand, r.hand, r.hand],
                       "skin_light", corner=0.5)
    lw = r.leg_w
    for side in ("L", "R"):
        parts.append(part("Thigh" + side, "Thigh" + side,
                          [-lw / 2, -r.thigh, -lw / 2], [lw, r.thigh, lw], "skin"))
        parts.append(part("Shin" + side, "Shin" + side,
                          [-lw / 2, -r.shin, -lw / 2], [lw, r.shin, lw], "skin"))
        parts += boxel("Foot" + side, "Foot" + side,
                       [-lw / 2, -r.foot, -lw / 2], [lw, r.foot, r.foot_d],
                       "skin_light", corner=0.5)

    parts += build_tail(r)
    parts += build_outfit(r)
    parts += build_extras(r)
    return parts


# ---------------------------------------------------- kanon proporcji CW
# Cube World trzyma JEDNO cialo i zmienia glowy. Wszystkie rasy maja niemal
# identyczna sylwetke: ogromna glowa (~42% wzrostu), maly tors, krotkie
# konczyny. Roznice robi ksztalt czaszki, cechy i kolor - nie proporcje.
#
# To upraszcza wszystko: zbroja pasuje trywialnie, a roznorodnosc bierze sie
# stamtad, gdzie gracz patrzy - z twarzy.
#
# Zostawiamy lagodna drabinke wzrostu (mnoznik `scale`), zeby gnom i ogr
# nadal czytaly sie z dystansu, ale rozstrzal jest duzo mniejszy niz wczesniej.
# Baza jest juz w docelowej skali swiata: czlowiek (scale 1.04) wychodzi na
# 1.75 m, czyli dokladnie tyle co dotychczas - kolizja i kamera zostaja.
# 20 voxeli wzrostu: nogi 4.5 + tors 5 + glowa 10.5. Glowa zajmuje nieco
# ponad polowe postaci, jak w referencyjnej sylwetce starej voxelowej gry.
# Dlonie sa celowo niemal tak duze jak cale przedramiona i koncza sie przy
# biodrach. To proporcje czytelne z kamery izometrycznej, nie anatomia.
CW_BASE = dict(
    foot=1.5, shin=1.5, thigh=1.5, torso=5.0, neck=0.0, head=10.5,
    torso_w=6.5, torso_d=4.0,
    shoulder_x=3.25, shoulder_y=0.75, arm_out=1.0, arm_flare=0.0, arm_w=2.5,
    upper_arm=1.5, forearm=0.5, hand=3.0,
    leg_x=1.6, leg_w=2.5, foot_d=4.0,
    head_rx=5.0, head_ry=5.0, head_rz_back=4.0, head_rz_front=4.0,
    head_n=2.8, head_m=3.6, jaw_taper=0.0, crown_taper=0.0, face_plane=3.5,
    eye_h=0.40, eye_w=2.0, eye_gap=2.0,
)

# Pola, ktore skaluja sie razem z rasa (dlugosci). Katy, wykladniki i ulamki
# musza zostac nietkniete - stad jawna lista zamiast "przemnoz wszystko".
LINEAR = (
    "foot shin thigh torso neck head torso_w torso_d shoulder_x shoulder_y "
    "arm_out arm_w upper_arm forearm hand leg_x leg_w foot_d "
    "head_rx head_ry head_rz_back head_rz_front face_plane eye_w eye_gap"
).split()

LINEAR_SUB = {
    "ears": "x y z height width depth".split(),
    "tail": "back step size".split(),
    "muzzle": "length width height cy".split(),
}


def cw_race(rid, name, note, scale=1.0, **over):
    """Rasa zbudowana na kanonie Cube World: baza + kilka odchylen + mnoznik."""
    d = dict(CW_BASE)
    sub = {k: over.pop(k) for k in ("ears", "tail", "muzzle", "outfit", "extras",
                                    "palettes", "eye_style") if k in over}
    d.update(over)
    for k in LINEAR:
        d[k] = round(d[k] * scale, 4)
    for key, fields in LINEAR_SUB.items():
        obj = sub.get(key)
        if obj is None:
            continue
        for f in fields:
            setattr(obj, f, round(getattr(obj, f) * scale, 4))
    d.update(sub)
    return Race(id=rid, name=name, note=note, **d)


def P(pid, name, **kw):
    return dict(id=pid, name=name, **kw)


# ================================================================== RASY ===
# Drabinka wzrostu jest celowo szeroka i czytelna z dystansu:
#   gnom 1.22 < krasnolud 1.47 < zaboludz 1.59 < purrianin 1.72 < lisoludz 1.75
#   < czlowiek 1.81 < nieumarly 1.88 < elf 1.95 < ogr 2.38
# Strój w duchu Cube World: prosta ciemna koszula i spodnie, buty ledwo
# zaznaczone. Kolor robi rasa, nie kroj.
def CW_OUTFIT(**kw):
    d = dict(top=0.88, sleeve=0.6, pants=1.0, boots=0.35, skirt=0.0, collar=False)
    d.update(kw)
    return Outfit(**d)


# Rasa = kanon + kilka odchylen + mnoznik wzrostu. Wszystko w VOXELACH.
ALL_RACES = [
    cw_race("czlowiek", "Czlowiek", "Kanon Mythbounds: duza glowa, krotki tulow, plaska twarz.",
            scale=1.00, eye_style="pupil",
            ears=Ears(kind="round", x=4.0, y=4.5, height=2.0, depth=2.0),
            outfit=CW_OUTFIT(), extras="hair",
            palettes=[
                P("fair", "Jasna", skin="#eab98f", skin_light="#f6d0ae", skin_dark="#bd8a63",
                  belly="#f6d0ae", fur="#eab98f", fur_light="#f6d0ae", hair="#f0cf5a",
                  eye="#3f7ad2", cloth="#2f3540", cloth_alt="#232830", scarf="#7a5c8f"),
                P("olive", "Oliwkowa", skin="#b98a58", skin_light="#cfa77c", skin_dark="#8d663d",
                  belly="#cfa77c", fur="#b98a58", fur_light="#cfa77c", hair="#332619",
                  eye="#6b4a2a", cloth="#3a3f4a", cloth_alt="#2a2f38", scarf="#8f5a3c"),
                P("dark", "Ciemna", skin="#82563a", skin_light="#a0704c", skin_dark="#5b3b26",
                  belly="#a0704c", fur="#82563a", fur_light="#a0704c", hair="#1b1410",
                  eye="#4a2f1a", cloth="#2f3a44", cloth_alt="#232b33", scarf="#4a6f8f"),
            ]),

    cw_race("elf", "Elf", "Smuklejsza czaszka i dlugie, czytelne uszy.",
            scale=1.04, eye_style="pupil", head_rx=4.0, head_rz_back=3.25, head_rz_front=3.25,
            face_plane=3.25,
            ears=Ears(kind="long", x=3.5, y=4.5, height=3.5, width=2.0),
            outfit=CW_OUTFIT(sleeve=0.9, skirt=0.4), extras="hair",
            palettes=[
                P("moonlit", "Ksiezycowa", skin="#f0e0cc", skin_light="#fbf3e7", skin_dark="#c7b19c",
                  belly="#fbf3e7", fur="#f0e0cc", fur_light="#fbf3e7", hair="#f5e58f",
                  eye="#6fc8ee", cloth="#3a5a4d", cloth_alt="#2a4239", scarf="#4f7f6a"),
                P("sylvan", "Lesna", skin="#d3c1a0", skin_light="#e7d8bb", skin_dark="#a69474",
                  belly="#e7d8bb", fur="#d3c1a0", fur_light="#e7d8bb", hair="#4a5c33",
                  eye="#7fc84a", cloth="#3f4a2a", cloth_alt="#2e3720", scarf="#6b7a3a"),
                P("dusk", "Zmierzchowa", skin="#b6a9c3", skin_light="#d0c8da", skin_dark="#89809b",
                  belly="#d0c8da", fur="#b6a9c3", fur_light="#d0c8da", hair="#f2ecf8",
                  eye="#b478ec", cloth="#332b48", cloth_alt="#262034", scarf="#3f3550"),
            ]),

    cw_race("krasnolud", "Krasnolud", "Zwarta sylwetka, szeroki tulow i broda na pol twarzy.",
            scale=0.82, eye_style="pupil",
            torso_w=7.5, torso_d=4.5, shoulder_x=3.75, arm_w=2.5, eye_h=0.50,
            ears=Ears(kind="round", x=4.0, y=4.5, height=2.0, depth=2.0),
            outfit=CW_OUTFIT(sleeve=0.7, boots=0.5), extras="beard hair",
            palettes=[
                P("ruddy", "Rumiana", skin="#dda072", skin_light="#f0bb90", skin_dark="#ae784e",
                  belly="#f0bb90", fur="#dda072", fur_light="#f0bb90", hair="#c2551f",
                  eye="#3f6fb5", cloth="#4a3320", cloth_alt="#362514", scarf="#6b4a2a"),
                P("iron", "Zelazna", skin="#c6956a", skin_light="#dbb087", skin_dark="#966d48",
                  belly="#dbb087", fur="#c6956a", fur_light="#dbb087", hair="#5f5f68",
                  eye="#8a6a3a", cloth="#2f3742", cloth_alt="#232a33", scarf="#3f4a5a"),
                P("ember", "Zarowa", skin="#c98a60", skin_light="#e0a87e", skin_dark="#9a6641",
                  belly="#e0a87e", fur="#c98a60", fur_light="#e0a87e", hair="#cc5a26",
                  eye="#e0913a", cloth="#52231b", cloth_alt="#3c1913", scarf="#7a3226"),
            ]),

    cw_race("gnomy", "Gnomy", "Glowa jeszcze wieksza, dlugie uszy, wielki nos.",
            scale=0.70, eye_style="pupil",
            head=9.0, head_rx=4.5, head_ry=4.5, eye_w=2.5, eye_h=0.42,
            ears=Ears(kind="long", x=4.0, y=4.0, height=2.5, width=2.0),
            outfit=CW_OUTFIT(sleeve=0.75, boots=0.5), extras="bignose hair",
            palettes=[
                P("clay", "Glinana", skin="#e3b48c", skin_light="#f3cda8", skin_dark="#b48c65",
                  belly="#f3cda8", fur="#e3b48c", fur_light="#f3cda8", hair="#d2ccb8",
                  eye="#6fb04a", cloth="#3a4f63", cloth_alt="#2b3b4a", scarf="#4a6f8f"),
                P("copper", "Miedziana", skin="#d5996b", skin_light="#ecb58c", skin_dark="#a37049",
                  belly="#ecb58c", fur="#d5996b", fur_light="#ecb58c", hair="#d2652a",
                  eye="#e0b03a", cloth="#3f5228", cloth_alt="#2e3c1e", scarf="#5a7a3a"),
                P("frost", "Szronowa", skin="#d9d3e0", skin_light="#eeebf2", skin_dark="#a9a3b5",
                  belly="#eeebf2", fur="#d9d3e0", fur_light="#eeebf2", hair="#f7fafc",
                  eye="#6fc8ee", cloth="#3f4f63", cloth_alt="#2f3b4a", scarf="#5a6f8f"),
            ]),

    cw_race("ork", "Ork", "Mocna, szeroka sylwetka, zielona skora i male kly.",
            scale=1.06, eye_style="pupil",
            head=8.5, head_rx=4.5, head_ry=4.0, head_rz_back=3.5, head_rz_front=3.5,
            face_plane=3.5, torso=6.0, torso_w=7.5, torso_d=4.5, shoulder_x=3.75,
            arm_w=2.5, upper_arm=2.75, forearm=2.25, eye_h=0.46,
            ears=Ears(kind="round", x=4.5, y=4.5, height=2.0, depth=2.0),
            outfit=CW_OUTFIT(top=0.55, sleeve=0.0, skirt=0.4, boots=0.0),
            extras="tusks hair",
            palettes=[
                P("swamp", "Bagienna", skin="#7fa055", skin_light="#9dbd72", skin_dark="#5c763c",
                  belly="#b8d089", fur="#7fa055", fur_light="#9dbd72", hair="#3a3020",
                  eye="#e0c03a", cloth="#5a3a22", cloth_alt="#432b19", scarf="#7a4a2a"),
                P("stone", "Kamienna", skin="#8f897c", skin_light="#aca592", skin_dark="#6a6458",
                  belly="#bcb49f", fur="#8f897c", fur_light="#aca592", hair="#3a352c",
                  eye="#c9a03a", cloth="#423024", cloth_alt="#31241b", scarf="#5a4030"),
                P("moss", "Mszysta", skin="#5f8f52", skin_light="#7cab6d", skin_dark="#44693b",
                  belly="#9fc78a", fur="#5f8f52", fur_light="#7cab6d", hair="#2a1a14",
                  eye="#f0a83a", cloth="#36424e", cloth_alt="#28313a", scarf="#3f2a24"),
            ]),

    cw_race("zaboludzie", "Zaboludzie", "Plaska szeroka czaszka, oczy na wierzchu.",
            scale=0.82, eye_style="bulge",
            head=6.0, head_rx=5.0, head_ry=3.0, head_rz_back=3.0, head_rz_front=3.0,
            face_plane=3.0, eye_w=2.0, eye_gap=2.5,
            ears=Ears(kind="fin", x=5.0, y=2.5, height=2.5, depth=2.0),
            outfit=CW_OUTFIT(top=0.55, sleeve=0.0, boots=0.0), extras="throat",
            palettes=[
                P("marsh", "Moczarowa", skin="#5f9152", skin_light="#7cb26c", skin_dark="#42683a",
                  belly="#d2df85", fur="#5f9152", fur_light="#7cb26c", hair="#42683a",
                  eye="#f0d84a", cloth="#5a4220", cloth_alt="#423118", scarf="#7a5a2a"),
                P("reed", "Trzcinowa", skin="#90a555", skin_light="#afc372", skin_dark="#66773e",
                  belly="#e0ec97", fur="#90a555", fur_light="#afc372", hair="#66773e",
                  eye="#f0a83a", cloth="#42522a", cloth_alt="#313d20", scarf="#5a6f3a"),
                P("azure", "Lazurowa", skin="#4a80a8", skin_light="#67a2c8", skin_dark="#325a76",
                  belly="#a8e1ee", fur="#4a80a8", fur_light="#67a2c8", hair="#325a76",
                  eye="#ffe27a", cloth="#582a42", cloth_alt="#411f31", scarf="#7a3a5a"),
            ]),

    cw_race("purrianie", "Purrianie", "Plaski koci pyszczek, swietliste oczy, uszy i ogon.",
            scale=0.95, eye_style="round_glow", eye_w=3.5, eye_gap=2.25, eye_h=0.40,
            head_corner=2.0, torso_w=7.0, torso_d=4.0,
            shoulder_x=3.5, arm_out=0.75, arm_w=2.5, hand=3.0,
            leg_x=1.8, leg_w=3.0, foot_d=4.0,
            ears=Ears(kind="point", x=3.0, y=10.3, height=4.0, width=4.0, depth=3.0,
                      rot_l=(0, 0, 5)),
            tail=Tail(segments=5, size=2.0, back=2.0, step=2.0, taper=0.85),
            muzzle=Muzzle(length=0.5, width=1.75, height=1.0, cy=2.9),
            outfit=CW_OUTFIT(sleeve=0.7, skirt=0.25), extras="cheeks",
            palettes=[
                P("ocean", "Oceaniczny", skin="#35606f", skin_light="#4b808c", skin_dark="#244752",
                  belly="#74a6ad", fur="#35606f", fur_light="#4b808c", hair="#244752",
                  eye="#ffd84a", cloth="#6e4048", cloth_alt="#2b3a40", scarf="#a94752"),
                P("ash", "Popiolowy", skin="#333a44", skin_light="#4e5663", skin_dark="#20242b",
                  belly="#68727e", fur="#333a44", fur_light="#4e5663", hair="#20242b",
                  eye="#ffe27a", cloth="#4f383f", cloth_alt="#282e36", scarf="#b05055"),
                P("snow", "Sniezny", skin="#a0acb6", skin_light="#c2ccd4", skin_dark="#7a8691",
                  belly="#e6eef3", fur="#a0acb6", fur_light="#c2ccd4", hair="#7a8691",
                  eye="#ffe582", cloth="#5a4c62", cloth_alt="#3b434d", scarf="#9a495c"),
            ]),

    cw_race("lisoludzie", "Lisoludzie", "Dluzszy pysk, wieksze uszy, puszysty ogon.",
            scale=0.93, eye_style="orb", eye_w=2.0, eye_gap=2.5, eye_h=0.50,
            ears=Ears(kind="point", x=2.0, y=8.0, height=4.5, width=2.5, depth=2.5),
            tail=Tail(segments=5, size=2.0, back=2.0, step=2.0, bushy=True),
            muzzle=Muzzle(length=2.5, width=1.0, height=0.75, cy=3.5),
            outfit=CW_OUTFIT(sleeve=0.6, skirt=0.3), extras="whiskers",
            palettes=[
                P("rust", "Rdzawa", skin="#c9743f", skin_light="#e29a63", skin_dark="#9b532b",
                  belly="#f5ead9", fur="#c9743f", fur_light="#e29a63", hair="#9b532b",
                  eye="#ffc23a", cloth="#2e4350", cloth_alt="#22323c", scarf="#3f5a6a"),
                P("arctic", "Polarna", skin="#dbe2e8", skin_light="#f2f5f8", skin_dark="#aab5bf",
                  belly="#fbfdfe", fur="#dbe2e8", fur_light="#f2f5f8", hair="#aab5bf",
                  eye="#6fc8ee", cloth="#42365a", cloth_alt="#312842", scarf="#5a4a7a"),
                P("night", "Nocna", skin="#433c52", skin_light="#605670", skin_dark="#2c2739",
                  belly="#978ea3", fur="#433c52", fur_light="#605670", hair="#2c2739",
                  eye="#c6f24a", cloth="#561e2a", cloth_alt="#3e161f", scarf="#7a2a3a"),
            ]),

    cw_race("nieumarli", "Nieumarli", "Blada skora, swiecace oczodoly, kaptur.",
            scale=1.02, eye_style="hollow", head_rx=3.75, head_rz_back=3.25,
            head_rz_front=3.25, face_plane=3.25, eye_w=2.0, eye_h=0.46,
            ears=Ears(kind="round", x=3.75, y=4.5, height=2.0, depth=1.5),
            outfit=CW_OUTFIT(sleeve=1.0, skirt=0.5, boots=0.3), extras="hood",
            palettes=[
                P("grave", "Grobowa", skin="#aab5a2", skin_light="#c3ccbc", skin_dark="#818b79",
                  belly="#d4dbcd", fur="#aab5a2", fur_light="#c3ccbc", hair="#3a4038",
                  eye="#7fe3c8", cloth="#2b2f38", cloth_alt="#20242b", scarf="#3a3f4a"),
                P("bone", "Kostna", skin="#ded6bf", skin_light="#efe9d7", skin_dark="#b0a893",
                  belly="#efe9d7", fur="#ded6bf", fur_light="#efe9d7", hair="#5a5344",
                  eye="#ffe27a", cloth="#362a2a", cloth_alt="#281f1f", scarf="#4a3a3a"),
                P("wraith", "Widmowa", skin="#8e98a5", skin_light="#aab3bf", skin_dark="#6a727e",
                  belly="#bec7d1", fur="#8e98a5", fur_light="#aab3bf", hair="#2a3038",
                  eye="#7f6ff0", cloth="#232830", cloth_alt="#1a1e24", scarf="#2f3540"),
            ]),
]

# Pierwsze demo i kreator korzystaja z dokladnie tych samych pieciu ID co
# cubeforge_game_data.json. Pozostale definicje zostaja jako szkice przyszlych
# ras, ale nie trafiaja jeszcze do manifestu ani menu gracza.
CORE_RACE_IDS = ("purrianie", "czlowiek", "elf", "krasnolud", "ork")
RACES = [next(r for r in ALL_RACES if r.id == rid) for rid in CORE_RACE_IDS]
RACES_BY_ID = {r.id: r for r in RACES}
