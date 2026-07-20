#!/usr/bin/env python3
"""Voxelowe bronie sygnaturowe klas Mythbounds (D-055).

Rasa daje cialo, bron i pancerz sugeruja klase (wzorzec Cube World).
Kazda bron: siatka 16x16x32, skala 0.1, pionowa sylwetka z gradientem.
Wyjscie pasuje do scripts/import_model_asset.mjs oraz importera Pythona.
"""
import json
import os
import sys

GRID = 16
MAX_Y = 32
SCALE = 0.1
CX = GRID // 2


def column(vox, x, z, y0, y1, color):
    for y in range(y0, y1 + 1):
        vox[(x, y, z)] = color


def blade_gradient(vox, y0, y1, colors, width=1):
    span = max(1, y1 - y0)
    for y in range(y0, y1 + 1):
        color = colors[min(len(colors) - 1, (y - y0) * len(colors) // (span + 1))]
        for dx in range(-width + 1, width):
            vox[(CX + dx, y, CX)] = color


def sword():
    v = {}
    column(v, CX, CX, 0, 3, "#5b3d24")            # rekojesc
    for dx in (-2, -1, 0, 1, 2):                   # jelec
        v[(CX + dx, 4, CX)] = "#8a6a3c"
    blade_gradient(v, 5, 26, ["#8f9aa6", "#b7c2cc", "#dfe8f0"], 2)
    v[(CX, 27, CX)] = "#f4fbff"                    # sztych
    return v


def staff():
    v = {}
    for y in range(0, 24):
        v[(CX, y, CX)] = "#6e4a2f" if y % 4 else "#7c5636"
    for (dx, dy, dz) in [(0, 25, 0), (1, 25, 0), (-1, 25, 0), (0, 25, 1), (0, 25, -1), (0, 26, 0), (0, 24, 0)]:
        v[(CX + dx, dy, CX + dz)] = "#59e0c4"      # orb Ducha
    v[(CX, 25, CX)] = "#a9fff0"
    return v


def bow():
    v = {}
    arc = [(0, 0), (1, 2), (2, 4), (3, 7), (3, 10), (3, 13), (3, 16), (2, 19), (1, 21), (0, 23)]
    for dx, y in arc:
        v[(CX + dx, y, CX)] = "#7a4a26" if y % 2 else "#8f5a2e"
    for y in range(6, 18):                          # owijka w rdzawej palecie lisa
        if (CX + 3, y, CX) in v:
            v[(CX + 3, y, CX)] = "#c26a24"
    for y in range(1, 23):                          # cieciwa
        v[(CX - 1, y, CX)] = "#e8e2d0"
    return v


def dagger():
    v = {}
    column(v, CX, CX, 0, 2, "#2c2c34")
    v[(CX, 3, CX)] = "#4a4a58"
    blade_gradient(v, 4, 12, ["#3d4750", "#5a6a76", "#8fa3b0"])
    return v


def scepter():
    v = {}
    for y in range(0, 18):
        v[(CX, y, CX)] = "#caa64a" if y % 3 else "#e2c26a"
    for (dx, dz) in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
        v[(CX + dx, 19, CX + dz)] = "#fff3c4"      # swietlisty diadem
    v[(CX, 20, CX)] = "#ffffff"
    return v


def wand():
    v = {}
    column(v, CX, CX, 0, 10, "#4a3a5e")
    v[(CX, 11, CX)] = "#8f6cb8"
    v[(CX, 12, CX)] = "#c9a6ff"                    # krysztal
    v[(CX, 13, CX)] = "#ecdcff"
    return v


def lute():
    v = {}
    for dx in range(-2, 3):                         # pudlo
        for dy in range(0, 6):
            if abs(dx) + (0 if 1 <= dy <= 4 else 1) <= 2:
                v[(CX + dx, dy, CX)] = "#8a5a30" if (dx + dy) % 2 else "#a06a38"
    column(v, CX, CX, 6, 14, "#6e4a2f")             # gryf
    for y in range(1, 14):                          # struny
        v[(CX + 1, y, CX)] = "#e8e2d0" if y % 2 else "#d8d2c0"
    return v


WEAPONS = {
    "weapon_sword_warrior": ("Warrior Signature Sword", sword),
    "weapon_staff_shaman": ("Shaman Spirit Staff", staff),
    "weapon_bow_vulpin": ("Vulpin Fox Bow", bow),
    "weapon_dagger_ninja": ("Ninja Shadow Dagger", dagger),
    "weapon_scepter_priest": ("Priest Light Scepter", scepter),
    "weapon_wand_mage": ("Mage Crystal Wand", wand),
    "weapon_lute_wanderer": ("Wanderer Trail Lute", lute),
}


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "../../04_Assets/weapons"
    os.makedirs(out_dir, exist_ok=True)
    for model_id, (name, builder) in WEAPONS.items():
        voxels = builder()
        model = {
            "format": "cubeforge-model", "version": 5, "id": model_id, "name": name,
            "category": "item", "race_id": "", "part_type": "complete", "gender": "all",
            "body_type": "all", "variant": 1, "grid_size": GRID, "max_y": MAX_Y,
            "voxel_scale": SCALE, "layers": [],
            "voxels": [{"position": [x, y, z], "color": c} for (x, y, z), c in sorted(voxels.items())],
        }
        path = os.path.join(out_dir, model_id + ".cubeforge-model.json")
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(model, handle, ensure_ascii=False)
        print(model_id, len(voxels), "voxeli")


if __name__ == "__main__":
    main()
