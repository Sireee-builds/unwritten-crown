"""Cuts the goblin camp and the wider land's landmarks out of their drawings.

    python3 -I tools/wild_props.py

Reads hero_source/camp and hero_source/land, writes the props at the 4 texture
px per game px that every prop has, and their sizes in
data/maps/prop_sizes.json. Then run tools/gen_world.py.
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source")
OUT = os.path.join(ROOT, "assets", "environments", "greenfield", "props")
HD = 4

PIECES = {  # prop: (drawing, game px per drawn px, brightness, saturation)
    "camp_wall_h": ("camp/e_wall_1", 0.5, 1.0, 0.9),
    "camp_gate": ("camp/e_gate_1", 0.72, 0.95, 0.9),
    "camp_watch": ("camp/e_watch", 0.75, 0.95, 0.85),
    "camp_hut_a": ("camp/e_hut_a", 0.66, 0.82, 0.8),
    "camp_hut_b": ("camp/e_hut_b", 0.6, 0.82, 0.75),
    "camp_great_hut": ("camp/e_great_hut", 0.82, 0.88, 0.85),
    "camp_throne": ("camp/e_throne", 0.62, 0.95, 0.9),
    "camp_cage": ("camp/e_cage", 0.6, 0.85, 0.85),
    "camp_drum": ("camp/e_drum", 0.5, 0.9, 0.9),
    "camp_loot": ("camp/e_loot", 0.5, 0.86, 0.85),
    "camp_skulls": ("camp/e_skulls", 0.42, 0.85, 0.9),
    "altar": ("land/e_altar", 0.7, 1.0, 0.9),
    "autumn_oak": ("land/e_autumn_oak", 0.52, 0.74, 0.72),
    "beehives": ("land/e_beehives", 0.55, 0.85, 0.85),
    "boulders": ("land/e_boulders", 0.5, 0.88, 0.9),
    "broken_wagon": ("land/e_broken_wagon", 0.52, 0.82, 0.85),
    "cliff_rock": ("land/e_cliff_rock", 0.62, 0.88, 0.9),
    "dead_tree": ("land/e_dead_tree", 0.52, 1.0, 0.9),
    "ferns": ("land/e_ferns", 0.42, 0.78, 0.8),
    "fishing_hut": ("land/e_fishing_hut", 0.66, 0.84, 0.8),
    "foxgloves": ("land/e_foxgloves", 0.38, 0.88, 0.8),
    "giant_log": ("land/e_giant_log", 0.55, 0.95, 0.9),
    "giant_mushrooms": ("land/e_giant_mushrooms", 0.6, 0.85, 0.85),
    "graves": ("land/e_graves", 0.5, 0.85, 0.9),
    "great_oak": ("land/e_great_oak", 0.85, 0.9, 0.9),
    "hunter_shelter": ("land/e_hunter_shelter", 0.56, 0.88, 0.85),
    "milestone": ("land/e_milestone", 0.42, 0.85, 0.9),
    "ruin_arch": ("land/e_ruin_arch", 0.66, 0.9, 0.9),
    "ruin_tower": ("land/e_ruin_tower", 0.8, 0.9, 0.9),
    "shrine": ("land/e_shrine", 0.58, 0.92, 0.9),
    "standing_stone": ("land/e_standing_stone", 0.62, 0.86, 0.9),
    "sunflowers": ("land/e_sunflowers", 0.42, 0.8, 0.82),
    "thorns": ("land/e_thorns", 0.42, 0.9, 0.85),
    "willow": ("land/e_willow", 0.56, 0.72, 0.72),
    "windmill": ("land/e_windmill", 0.86, 0.84, 0.82),
}


def double(a):
    """Twice the size, with corners rounded instead of doubled (Scale2x)."""
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge").astype(np.int64)
    key = (p[..., 0] << 24) | (p[..., 1] << 16) | (p[..., 2] << 8) | p[..., 3]
    up, down, left, right = key[:-2, 1:-1], key[2:, 1:-1], key[1:-1, :-2], key[1:-1, 2:]
    out = a.repeat(2, 0).repeat(2, 1)
    pix = {"u": p[:-2, 1:-1], "d": p[2:, 1:-1]}
    for (dy, dx, one, two, away, src) in ((0, 0, left, up, (right, down), "u"), (0, 1, up, right, (left, down), "u"),
                                          (1, 0, left, down, (right, up), "d"), (1, 1, down, right, (left, up), "d")):
        m = (one == two) & (one != away[0]) & (two != away[1])
        out[dy::2, dx::2][m] = pix[src][m].astype(np.uint8)
    return out


def cut(path, scale, bright, sat):
    im = Image.open(os.path.join(SRC, path + ".png")).convert("RGBA")
    im = im.crop(im.getbbox())
    a = np.array(im)
    a[a[..., 3] == 0] = 0
    big = double(double(a))
    w, h = round(im.width * scale / 2) * 2, round(im.height * scale / 2) * 2
    f = big.astype(np.float32)
    rgb = f[..., :3]
    grey = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    f[..., :3] = np.clip((grey[..., None] + (rgb - grey[..., None]) * sat) * bright, 0, 255)
    out = Image.fromarray(f.astype(np.uint8), "RGBA").convert("RGBa").resize((w * HD, h * HD), Image.LANCZOS).convert("RGBA")
    return ground_shade(out), (w, h)


def ground_shade(img):
    """Darker toward the foot, so that it sits in the ground."""
    a = np.asarray(img, np.float32).copy()
    band = max(8, img.height // 11)
    a[-band:, :, :3] *= (1.0 - 0.5 * np.linspace(0.0, 1.0, band) ** 1.6)[:, None, None]
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def side_wall():
    """The camp's wall running away from us: stake behind stake, a step lower each."""
    front = np.array(Image.open(os.path.join(SRC, "camp", "e_wall_1.png")).convert("RGBA"))[8:152]
    stakes = [front[:, x:x + 17].copy() for x in STAKES]
    step, rows = 17, 2
    side = np.zeros((144 + step + 6, 48, 4), np.uint8)
    for i in range(rows):
        for j, x in enumerate((0, 15, 30)):
            log = stakes[(i * 2 + j) % len(stakes)].copy()
            log[:, :, :3] = (log[:, :, :3] * (0.8 if j == 2 else 1.0)).astype(np.uint8)
            log[60:, :, :3] = (log[60:, :, :3] * 0.8).astype(np.uint8)
            y = step * i + (6 if j == 1 else 0)
            part = side[y:y + 144, x:x + 17]
            on = log[:part.shape[0], :, 3] > 0
            part[on] = log[:part.shape[0]][on]
    side = np.pad(side, ((side.shape[0] % 2, 0), (0, 0), (0, 0)))
    im = Image.fromarray(side)
    return im.resize((im.width * 2, im.height * 2), Image.NEAREST), (im.width // 2, im.height // 2)


STAKES = (102, 119, 170, 70)  # plain stakes: no skulls, no cloth

if __name__ == "__main__":
    book = os.path.join(ROOT, "data", "maps", "prop_sizes.json")
    with open(book) as f:
        sizes = json.load(f)
    made = {n: cut(*spec) for n, spec in PIECES.items()}
    made["camp_wall_v"] = side_wall()
    im, size = made["camp_wall_h"]  # a mirrored stretch, so the skulls do not march in step
    made["camp_wall_h2"] = im.transpose(Image.FLIP_LEFT_RIGHT), size
    for name, (im, size) in made.items():
        im.save(os.path.join(OUT, name + ".png"), optimize=True)
        sizes[name] = list(size)
        print(name, size)
    with open(book, "w") as f:
        json.dump(dict(sorted(sizes.items())), f, indent=0)
