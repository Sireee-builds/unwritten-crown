"""Cuts the wooden village wall out of its PixelLab drawing.

    python3 -I tools/village_walls.py [out folder]

Pieces, at 2 texture px per game px: gate, tower, wall (repeats sideways) and
side (the wall seen running away from us, repeats downwards).
"""
import os
import sys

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
    step, rows, xs = 17, 20, (0, 15, 30)
    side = np.zeros((298 + step * (rows - 1), 48, 4), np.uint8)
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
    return {"gate": gate, "tower": tower, "wall": wall, "side": side}


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "hero_source", "village_wall")
    for name, a in pieces().items():
        Image.fromarray(a).save(os.path.join(out, name + ".png"))
        print(name, a.shape[1], a.shape[0])
