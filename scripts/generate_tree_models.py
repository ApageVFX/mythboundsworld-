#!/usr/bin/env python3
"""Generator voxelowych drzew Mythbounds — 6 wariantów na biom.

Kazdy wariant ma inna sylwetke (kula, stozek, parasol, kolumna, wierzba,
grzyb) oraz pionowy GRADIENT kolorow korony wlasciwy dla biomu:
- verdant  — zielenie od ciemnej do jasnej;
- gloamwood — mroczne fiolety i turkusowe poswiaty;
- ashen    — spalone braze przechodzace w zar i popiol.

Wyjscie: pliki cubeforge-model v-source do 04_Assets/trees/, gotowe pod
scripts/import_model_asset.mjs (ktory sam liczy greedy_quads i bounds).
"""
import json
import math
import os
import random
import sys

GRID = 48
MAX_Y = 96
SCALE = 0.08

PALETTES = {
    "verdant": {
        "trunk": ["#6e4a2f", "#7a5334"],
        "canopy": ["#1f6b33", "#2f8a42", "#43a854", "#5fc768", "#83de85"],
        "accent": "#e8f5a6",
    },
    "gloamwood": {
        "trunk": ["#3a2f45", "#463a54"],
        "canopy": ["#2b1f4a", "#3d2b66", "#54397f", "#6d4d99", "#8f6cb8"],
        "accent": "#63e0c8",
    },
    "ashen": {
        "trunk": ["#33261f", "#402e24"],
        "canopy": ["#4a2c1c", "#6b3a1e", "#8f4a1e", "#c26a24", "#e89740"],
        "accent": "#ffd35c",
    },
}

SHAPES = ["sphere", "cone", "umbrella", "column", "willow", "mushroom"]


def canopy_color(palette, y, y_min, y_max, rng):
    """Pionowy gradient z lekkim szumem, akcent na szczycie."""
    t = 0.0 if y_max == y_min else (y - y_min) / float(y_max - y_min)
    colors = palette["canopy"]
    index = min(len(colors) - 1, int(t * len(colors)))
    if rng.random() < 0.06 and t > 0.55:
        return palette["accent"]
    if rng.random() < 0.18:
        index = max(0, min(len(colors) - 1, index + rng.choice((-1, 1))))
    return colors[index]


def in_shape(shape, dx, dy_norm, dz, radius):
    d = math.sqrt(dx * dx + dz * dz)
    if shape == "sphere":
        return d * d + (dy_norm * radius) ** 2 * 1.15 <= radius * radius
    if shape == "cone":
        return d <= radius * (1.0 - (dy_norm + 1.0) / 2.0) + 0.6
    if shape == "umbrella":
        return dy_norm > 0.15 and d <= radius * (1.0 - dy_norm * 0.55)
    if shape == "column":
        return d <= radius * 0.62
    if shape == "willow":
        return d <= radius * (0.55 + 0.45 * ((dy_norm + 1.0) / 2.0))
    if shape == "mushroom":
        return dy_norm > 0.0 and d <= radius * (1.0 - dy_norm * dy_norm * 0.8)
    return d <= radius


def build_tree(biome, shape, variant, seed):
    rng = random.Random(seed)
    palette = PALETTES[biome]
    center = GRID // 2
    trunk_h = rng.randint(20, 26)
    trunk_r = rng.randint(2, 3)
    canopy_r = rng.randint(11, 14)
    canopy_h = rng.randint(18, 24)
    voxels = {}

    # pien z lekkim zwezaniem
    for y in range(trunk_h):
        r = max(1, trunk_r - (1 if y > trunk_h * 0.6 else 0))
        for dx in range(-r, r + 1):
            for dz in range(-r, r + 1):
                if dx * dx + dz * dz <= r * r + 0.5:
                    color = palette["trunk"][(y // 4 + dx + dz) % len(palette["trunk"])]
                    voxels[(center + dx, y, center + dz)] = color
    # korzenie
    for _ in range(4):
        angle = rng.uniform(0, math.tau)
        for step in range(rng.randint(2, 4)):
            x = center + int(round(math.cos(angle) * (trunk_r + step)))
            z = center + int(round(math.sin(angle) * (trunk_r + step)))
            voxels[(x, max(0, 1 - step), z)] = palette["trunk"][0]

    # korona z gradientem
    y0 = trunk_h - 3
    y1 = min(MAX_Y - 2, y0 + canopy_h)
    for y in range(y0, y1 + 1):
        dy_norm = ((y - y0) / max(1, (y1 - y0))) * 2.0 - 1.0
        for dx in range(-canopy_r, canopy_r + 1):
            for dz in range(-canopy_r, canopy_r + 1):
                if not in_shape(shape, dx, dy_norm, dz, canopy_r):
                    continue
                # rzadsze brzegi dla naturalnej sylwetki
                edge = math.sqrt(dx * dx + dz * dz) / max(1.0, canopy_r)
                if edge > 0.86 and rng.random() < 0.42:
                    continue
                voxels[(center + dx, y, center + dz)] = canopy_color(palette, y, y0, y1, rng)
    # zwisajace pasma dla wierzby
    if shape == "willow":
        for _ in range(canopy_r * 3):
            angle = rng.uniform(0, math.tau)
            x = center + int(round(math.cos(angle) * (canopy_r - 1)))
            z = center + int(round(math.sin(angle) * (canopy_r - 1)))
            for drop in range(rng.randint(4, 9)):
                y = y0 + 2 - drop
                if y > 2:
                    voxels[(x, y, z)] = palette["canopy"][1]

    model_id = "tree_%s_%02d" % (biome, variant)
    return {
        "format": "cubeforge-model",
        "version": 5,
        "id": model_id,
        "name": "Tree %s %d (%s)" % (biome.capitalize(), variant, shape),
        "category": "tree",
        "race_id": "",
        "part_type": "complete",
        "gender": "all",
        "body_type": "all",
        "variant": variant,
        "grid_size": GRID,
        "max_y": MAX_Y,
        "voxel_scale": SCALE,
        "layers": [],
        "voxels": [{"position": [x, y, z], "color": c} for (x, y, z), c in sorted(voxels.items())],
    }


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "../../04_Assets/trees"
    os.makedirs(out_dir, exist_ok=True)
    written = []
    for biome in PALETTES:
        for index, shape in enumerate(SHAPES, start=1):
            model = build_tree(biome, shape, index, seed=hash((biome, shape, index)) & 0xFFFF)
            path = os.path.join(out_dir, model["id"] + ".cubeforge-model.json")
            with open(path, "w", encoding="utf-8") as handle:
                json.dump(model, handle, ensure_ascii=False)
            written.append("%s (%d voxeli)" % (model["id"], len(model["voxels"])))
    print("\n".join(written))


if __name__ == "__main__":
    main()
