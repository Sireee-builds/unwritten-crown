"""The mage's level 1 bolt: a plain ball of light with a short tail, and the
small pop where it hits.

    python3 -I tools/bolt_fx.py

hero_source/fx/arcane_strong keeps a bigger bolt and burst for a later look.
Writes assets/fx/arcane_bolt.png (4 frames, the ball in the middle of its cell)
and assets/fx/arcane_hit.png (5 frames), four texture pixels to a game pixel.
"""
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, OUT = os.path.join(ROOT, "hero_source/fx"), os.path.join(ROOT, "assets/fx")


SHADES = [(38, 92, 190), (62, 146, 232), (110, 204, 250), (190, 240, 255), (255, 255, 255)]


def bolt():
    """Drawn on a grid of 2 px dots, the hero's own pixel size."""
    w, h, r = 160, 56, 11.0
    sheet = Image.new("RGBA", (w * 4 * 2, h * 2))
    yy, xx = np.mgrid[0:h, 0:w]
    x, y = xx - w / 2 + 0.5, yy - h / 2 + 0.5
    for i in range(4):
        d = np.hypot(x, y)
        heat = np.clip((r - d) / r, 0, 1) * 5.2 + (d < r) * 0.9
        long = 46 + 5 * math.sin(i * math.pi / 2)
        back = np.clip(-x / long, 0, 1)
        lick = y - np.sin(-x / 7.0 + i * math.pi / 2) * 2.2 * back  # the tail flickers
        half = (r - 1) * (1 - back) ** 1.25
        tail = np.where((x < 0) & (back < 1) & (np.abs(lick) < half), (1 - np.abs(lick) / np.maximum(half, 0.1)) * 2.4 * (1 - back * 0.7) + 0.6, 0)
        heat = np.maximum(heat, tail)
        out = np.zeros((h, w, 4), np.float32)
        out[..., :3] = (90, 180, 255)  # a soft light around the ball
        out[..., 3] = 120 * np.clip(1 - d / (r * (2.1 + 0.15 * (i % 2))), 0, 1) ** 1.6
        for n, shade in enumerate(SHADES):
            on = heat > n + 0.5
            out[on, :3] = shade
            out[on, 3] = 255
        thin = (heat > 0.5) & (d > r)
        out[thin, 3] = 255 * (1 - back[thin] * 0.75)
        cell = Image.fromarray(out.astype(np.uint8)).resize((w * 2, h * 2), Image.NEAREST)
        sheet.paste(cell, (i * w * 2, 0))
    sheet.save(os.path.join(OUT, "arcane_bolt.png"))


def hit():
    sheet = Image.new("RGBA", (128 * 5, 128))
    for i in range(5):
        f = Image.open(os.path.join(SRC, "arcane_strong/burst_%d.png" % i)).convert("RGBA")
        if i == 0:  # only a small flash
            f = f.resize((64, 64), Image.LANCZOS)
        sheet.paste(f, (i * 128 + 64 - f.width // 2, 64 - f.height // 2))
    sheet.save(os.path.join(OUT, "arcane_hit.png"))


bolt()
hit()
