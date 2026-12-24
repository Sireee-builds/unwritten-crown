"""Cuts the wooden village wall out of its PixelLab drawing.

    python3 -I tools/village_walls.py

Writes the props wall_gate, wall_tower, wall_h (repeats sideways) and wall_v
(the wall running away from us, repeats downwards) at the 4 texture px per
game px that every prop has, and their sizes in data/maps/prop_sizes.json.
Also writes the doors that close the ways in at night (village_gates.gd):
wall_leaf_l and wall_leaf_r for the gatehouses, wall_leaf_open (a leaf of the
west and east gates standing open) and wall_leaf_side, _strap and _bar (the same
leaves shut, seen along their edge: they repeat downwards).
Then run tools/gen_world.py.
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source", "village_wall", "front.png")
FOOT = 298  # the stone footing is kept two courses high


def key(path):
    """The drawing without its flat reddish backdrop."""
    a = np.array(Image.open(path).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    back = (r > 118) & (r - g > 48) & (abs(g - b) < 16)
    near = np.zeros_like(back)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near |= np.roll(back, (dy, dx), (0, 1))
    fringe = near & ~back & (r - g > 28) & (abs(g - b) < 14) & (r > 70)
    out = np.dstack([a, np.where(back, 0, 255)]).astype(np.uint8)
    out[fringe] = (26, 18, 16, 255)
    return out


def pieces():
    s = key(SRC)[:FOOT]
    s[-1][s[-1][:, 3] > 0] = (18, 18, 22, 255)
    tower = s[:, 399:491].copy()
    # beside the tower the wall and a lantern are drawn too: they do not belong to it
    tower[80:, :5] = tower[80:, 86:] = 0
    # one stretch of logs, from between two logs to the same place later
    wall = s[:, 224:395].copy()
    wall[:140] = 0
    gate = s[:, 399:722].copy()
    # the doors stand open: an empty way through, a door's edge on each side
    x0, x1 = 517 - 399, 603 - 399
    leaf = s[176:276, 114:140].copy()
    gate[177:, x0:x1] = 0
    gate[276:, x0 - 10:x1 + 13] = 0
    for i, col in enumerate(np.linspace(0, leaf.shape[1] - 1, 13).astype(int)):
        for x in (x0 + i, x1 - 1 - i):
            px = leaf[:, col]
            keep = px[:, 3] > 0
            gate[177:277, x][keep] = px[keep]
    # the footing reaches in under the gate posts
    stone = gate[276:].copy()
    gate[276:, x0 - 36:x0 + 12] = stone[:, x0 - 60:x0 - 12]
    gate[276:, x1 - 12:x1 + 36] = stone[:, x1 + 14:x1 + 62]
    # the wall running away from us: log behind log, each a step lower
    step, rows, xs = 17, 2, (0, 15, 30)
    side = np.zeros((298 + step + 6, 48, 4), np.uint8)
    for i in range(rows):
        for j, x in enumerate(xs):
            at = 0 if (i + j) % 2 == 0 else 17  # a spiked log, then a sawn one
            log = wall[:, at:at + 18].copy()
            y = step * i + (6 if j == 1 else 0)
            h = min(298, side.shape[0] - y)
            log[176:, :, :3] = (log[176:, :, :3] * 0.7).astype(np.uint8)
            log[:, :, :3] = (log[:, :, :3] * (0.82 if j == 2 else 1.0)).astype(np.uint8)
            part = side[y:y + h, x:x + 18]
            on = log[:h, :, 3] > 0
            part[on] = log[:h][on]
    return {"wall_gate": gate, "wall_tower": tower, "wall_h": np.hstack([wall, wall])[140:], "wall_v": side[140:]}


def fit(a, w):
    return a[:, np.linspace(0, a.shape[1] - 1, w).round().astype(int)]


def doors():
    s = key(SRC)[:, 399:722]
    left, right = s[177:273, 119:160].copy(), s[177:273, 169:204].copy()
    banner = lambda a: (a[..., 0].astype(int) > a[..., 1] * 2 + 20) & (a[..., 2] > 25)
    for a in (left, right):  # the tips of the banners stay on the gatehouse
        a[:9][banner(a[:9])] = 0
    solid = lambda a: a[:, np.where((a[20:80, :, 3] > 0).all(0))[0]]
    left, right = fit(solid(left), 43), fit(solid(right), 43)
    left, right = (np.vstack([a[:56], a[44:56], a[56:]]) for a in (left, right))  # down to the ground
    # a long leaf: the same planks, the ring at the free end
    planks = left[:, 8:29]
    wide = np.hstack([left[:, :8]] + [planks] * 6 + [left[:, 29:]])
    wide = np.vstack([wide[4:60], wide[24:60], wide[60:]])
    wide[-1][wide[-1][:, 3] > 0] = (18, 18, 22, 255)
    wide[0:2] = (18, 14, 14, 255)
    # shut across the road: the same boards standing on end, iron all the way
    # down and a bar over the place where the two leaves meet
    w, h = 68, 442
    boards = np.hstack([left[26:60, 8:29]] * 4)[:, :w - 8]
    shut = np.zeros((h, w, 4), np.uint8)
    shut[..., 3] = 255
    shut[..., :3] = (18, 14, 14)
    body = np.vstack([boards, boards[::-1]] * 8)[:h - 4]
    shut[2:h - 2, 4:w - 4] = body
    shut[2:h - 2, 4:7, :3] = np.minimum(255, shut[2:h - 2, 4:7, :3] * 1.35).astype(np.uint8)
    shut[2:h - 2, w - 9:w - 4, :3] = (shut[2:h - 2, w - 9:w - 4, :3] * 0.62).astype(np.uint8)
    strap = np.hstack([left[14:25, 8:29]] * 4)[:, :w]
    strap[..., 3] = 255
    middle = 170  # half way down the part that the lower tower leaves to be seen
    for y in (22, 74, 126, 214, 266, 318, 370):
        shut[y:y + 11] = strap
        shut[y + 11, 4:w - 4, :3] = (shut[y + 11, 4:w - 4, :3] * 0.5).astype(np.uint8)
    shut[middle - 1:middle + 1] = (18, 14, 14, 255)
    for x, r in ((18, left[45:78, 30:43]), (38, right[45:78, 0:13])):
        on = (r[..., 3] > 0) & (r[..., :3].astype(int).max(2) - r[..., :3].astype(int).min(2) < 26)
        part = shut[middle - 16:middle - 16 + r.shape[0], x:x + r.shape[1]]
        part[on] = r[on]
    return {"wall_leaf_l": left, "wall_leaf_r": right, "wall_leaf_open": wide, "wall_leaf_shut": shut}


if __name__ == "__main__":
    for name, a in doors().items():
        im = Image.fromarray(a)
        im.resize((im.width * 2, im.height * 2), Image.NEAREST).save(
            os.path.join(ROOT, "assets", "environments", "greenfield", "props", name + ".png"), optimize=True)
        print(name, im.width / 2, im.height / 2)
    book = os.path.join(ROOT, "data", "maps", "prop_sizes.json")
    with open(book) as f:
        sizes = json.load(f)
    for name, a in pieces().items():
        h, w = a.shape[:2]  # whole game pixels: empty rows on top, a column at the side
        a = np.pad(a, ((h % 2, 0), (0, w % 2), (0, 0)))
        im = Image.fromarray(a)
        im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        im.save(os.path.join(ROOT, "assets", "environments", "greenfield", "props", name + ".png"), optimize=True)
        sizes[name] = [im.width // 4, im.height // 4]
        print(name, sizes[name])
    with open(book, "w") as f:
        json.dump(dict(sorted(sizes.items())), f, indent=0)
