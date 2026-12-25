"""Brings the kingdom's art into the game: Codex's batch 6 and the pieces that PixelLab drew.

    python3 -I tools/import_codex7.py <folder of codex_assets/batch6>

Writes assets/environments/kingdom/props/*.png with their sizes on the map in
data/maps/kingdom_sizes.json, the grounds, rooms, furniture and portraits under
assets/codex, and the people under assets/kingdom_people. Then import, run
tools/set_import.py, import again, and run tools/gen_kingdom.py.
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1]
OUT = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
HERO = os.path.join(ROOT, "hero_source")
WALL = 1.6  # the drawing's pixels for every game pixel
STRIPS = {  # name: file, frame, columns, rows, frames a second, size it is kept at
    "fountain": ("fountain_256x256", (256, 256), 8, 1, 8, 1.0), "brazier": ("brazier_128x188", (128, 188), 8, 1, 9, 1.0),
    "royal_banner": ("royal_banner_128x256", (128, 256), 8, 1, 7, 1.0), "orc_banner": ("orc_banner_136x252", (136, 252), 8, 1, 7, 1.0),
    "bandit_banner": ("bandit_banner_128x220", (128, 220), 8, 1, 7, 1.0), "demon_portal": ("demon_portal_528x624", (528, 624), 7, 5, 12, 0.75),
    "fire_cauldron": ("fire_cauldron_486x517", (486, 517), 4, 4, 10, 1.0),
    "trader_horse_stands": ("trader_horse_stands_256x256", (256, 256), 8, 1, 6, 1.0), "trader_horse_walks": ("trader_horse_walks_256x256", (256, 256), 8, 1, 9, 1.0),
    "trader_wagon_rolls": ("trader_wagon_rolls_256x240", (256, 240), 8, 1, 9, 1.0)}
sizes = {}


def save(img, name, k=4.0):
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    sizes[name] = {"w": round(img.width / k, 1), "h": round(img.height / k, 1)}


def main():
    if "--coats" in sys.argv:
        return recolour(os.path.join(ROOT, "assets", "kingdom_people"))
    os.makedirs(OUT, exist_ok=True)
    for f in sorted(os.listdir(os.path.join(SRC, "props"))):
        if f.endswith(".png") and f[:-4] not in ("demon_portal", "fire_cauldron"):  # those two move
            save(Image.open(os.path.join(SRC, "props", f)).convert("RGBA"), f[:-4])
    for folder, to in (("ground", "ground"), ("interiors", "interiors"), ("furniture", "furniture"), ("portraits", "portraits")):
        for f in sorted(os.listdir(os.path.join(SRC, folder))):
            if f.endswith(".png"):
                shutil.copy(os.path.join(SRC, folder, f), os.path.join(ROOT, "assets", "codex", to, f))
    # the stone wall: one stretch that repeats sideways, one that repeats downwards
    wall = lambda n: Image.open(os.path.join(HERO, "kingdom_walls", n + ".png")).convert("RGBA")
    save(wall("p_wallall").crop((0, 34, 378, 162)), "city_wall_h", WALL)
    save(wall("p_side").crop((14, 72, 114, 183)), "city_wall_v", WALL)
    save(wall("p_gate").crop((0, 20, 348, 320)), "city_gate", WALL)
    save(wall("p_tower").crop((1, 20, 94, 320)), "city_tower", WALL)
    for name, (file, (w, h), cols, rows, fps, k) in STRIPS.items():
        art = Image.open(os.path.join(HERO, "kingdom_moving", file + ".png")).convert("RGBA")
        count = sum(1 for i in range(cols * rows) if art.crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h)).getbbox())
        assert art.size == (w * cols, h * rows), (name, art.size)
        if k != 1.0:
            art = art.resize((round(art.width * k), round(art.height * k)), Image.LANCZOS)
        art.save(os.path.join(OUT, name + ".png"), optimize=True)
        sizes[name] = {"w": w / 4, "h": h / 4, "strip": [cols, rows, count, fps]}
    for name in ("trader_wagon_stands", "trader_wagon_shop"):
        save(Image.open(os.path.join(HERO, "kingdom_moving", name + ".png")).convert("RGBA"), name)
    with open(os.path.join(ROOT, "data", "maps", "kingdom_sizes.json"), "w") as f:
        json.dump(sizes, f, indent=0, sort_keys=True)
    people = os.path.join(ROOT, "assets", "kingdom_people")
    os.makedirs(people, exist_ok=True)
    sheets = os.path.join(HERO, "kingdom_people", "sheets")
    for f in sorted(os.listdir(sheets)):
        if f.endswith(".png"):
            shutil.copy(os.path.join(sheets, f), people)
    shutil.copy(os.path.join(sheets, "sheets.json"), os.path.join(ROOT, "data", "npcs", "kingdom_sheets.json"))
    recolour(people)
    print(len(sizes), "props")


# The six kinds of citizens again in other clothes: how far each colour turns.
COATS = {"city_man_b": ("city_man", 0.0, 0.62, (0.72, 0.86, 1.18)), "city_woman_b": ("city_woman", 0.0, 1.0, None), "market_woman_b": ("market_woman", 0.0, 1.0, None),
         "noble_man_b": ("noble_man", 0.0, 1.0, None), "noble_woman_b": ("noble_woman", 0.0, 1.0, None), "old_city_man_b": ("old_city_man", 0.0, 0.7, (0.8, 0.95, 0.9))}
TURNS = {"city_woman_b": [((190, 235), 135)], "market_woman_b": [((95, 175), 105)], "noble_man_b": [((205, 262), 118)],
         "noble_woman_b": [((315, 361), -115), ((0, 6), -115)]}
LEAST = {"noble_man_b": 45}  # how strong a colour must be to turn


def recolour(folder):
    for name, (base, _, sat, tone) in COATS.items():
        im = Image.open(os.path.join(folder, base + ".png")).convert("RGBA")
        a = np.asarray(im).copy()
        hsv = np.asarray(im.convert("RGB").convert("HSV")).astype(np.float32)
        hue = hsv[..., 0] * 360 / 255
        new = hsv.copy()
        for (lo, hi), by in TURNS.get(name, []):
            on = (hue >= lo) & (hue < hi) & (hsv[..., 1] > LEAST.get(name, 95))
            new[..., 0][on] = ((hue[on] + by) % 360) * 255 / 360
        rgb = np.asarray(Image.fromarray(new.astype(np.uint8), "HSV").convert("RGB")).astype(np.float32)
        if tone:  # brown cloth, below the neck
            rows = np.tile(np.arange(a.shape[0]) % (a.shape[0] // 5), (a.shape[1], 1)).T / (a.shape[0] // 5)
            cloth = (rows > 0.2) & (hsv[..., 2] < 150)
            grey = rgb.mean(-1, keepdims=True)
            rgb = np.where(cloth[..., None], (grey + (rgb - grey) * sat) * np.array(tone, np.float32), rgb)
        a[..., :3] = np.clip(rgb, 0, 255)
        Image.fromarray(a, "RGBA").save(os.path.join(folder, name + ".png"), optimize=True)


main()
