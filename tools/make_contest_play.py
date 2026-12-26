#!/usr/bin/env python3
"""What the contests are played with, from the drawings in hero_source/contests (PixelLab).

  python3 -I tools/make_contest_play.py

Writes assets/codex/contests/: tub, step_left/down/up/right, ring, crate, and the strips
rocket_fly, burst, candle, splash (frames side by side).
"""
import colorsys
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM, OUT = os.path.join(HERE, "hero_source", "contests"), os.path.join(HERE, "assets", "codex", "contests")


def load(name):
    return Image.open(os.path.join(FROM, name + ".png")).convert("RGBA")


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, im.size)


def twice(a):
    """Scale2x: twice the size with clean slants instead of stairs."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
    up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    same = lambda x, y: (x == y).all(-1, keepdims=True)
    out = np.repeat(np.repeat(a, 2, 0), 2, 1)
    out[::2, ::2] = np.where(same(up, left) & ~same(up, right) & ~same(left, down), up, a)
    out[::2, 1::2] = np.where(same(up, right) & ~same(up, left) & ~same(right, down), up, a)
    out[1::2, ::2] = np.where(same(down, left) & ~same(down, right) & ~same(left, up), down, a)
    out[1::2, 1::2] = np.where(same(down, right) & ~same(down, left) & ~same(right, up), down, a)
    return out


def bigger(im, k):
    a = twice(twice(np.array(im)))
    big = Image.fromarray(a)
    return big.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


# the tub fills the lower half of the picture
tub = load("tub_b")
save(bigger(tub.crop(tub.getbbox()), 3.1), "tub")

# four steps: the enamel takes the colour of its lane, the gold and the arrow stay as they are
step = np.array(load("arrow_a").crop(load("arrow_a").getbbox())).astype(float)
rgb = step[..., :3] / 255.0
high, low = rgb.max(-1), rgb.min(-1)
red = (rgb[..., 0] == high) & (rgb[..., 1] < 0.42 * rgb[..., 0]) & (high - low > 0.2)
for name, hue, turn in (("left", 0.57, 90), ("down", 0.36, 180), ("up", 0.115, 0), ("right", 0.90, 270)):
    a = step.copy()
    for y, x in zip(*np.where(red)):
        _, s, v = colorsys.rgb_to_hsv(*rgb[y, x])
        a[y, x, :3] = np.array(colorsys.hsv_to_rgb(hue, s * (0.85 if name != "up" else 1.0), min(1.0, v * (1.0 if name != "up" else 1.08)))) * 255
    save(Image.fromarray(a.astype("uint8")).rotate(turn), "step_" + name)

save(load("ring").crop(load("ring").getbbox()), "ring")
save(load("crate").crop(load("crate").getbbox()), "crate")

rocket = load("rocket")  # eight frames and the first once more
save(rocket.crop((0, 0, 8 * 96, 192)), "rocket_fly")
candle = load("candle")
save(candle.crop((0, 0, 8 * 64, 96)), "candle")

# white, so that the game can give each burst its colour
burst = np.array(load("burst").crop((0, 0, 7 * 256, 256))).astype(float)
light = burst[..., :3].max(-1)
light = np.clip(light * 1.12, 0, 255)
burst[..., :3] = light[..., None]
burst[..., 3] *= np.clip(light / 150.0, 0, 1)
save(Image.fromarray(burst.astype("uint8")), "burst")

# only the water that jumps, without the pool it was drawn in
splash = np.array(load("splash")).astype(int)
w = 192
calm = splash[:, 8 * w:9 * w]
frames = []
for i in range(7):
    f = splash[:, i * w:(i + 1) * w].copy()
    moved = (abs(f[..., :3] - calm[..., :3]).sum(-1) > 60) | (calm[..., 3] < 100)
    wet = (f[..., 2] > 130) & (f[..., 2] > f[..., 0] + 20)  # not the stones around it
    f[..., 3] = np.where(moved & wet & (f[..., 3] > 100), 255, 0)
    yy, xx = np.mgrid[0:160, 0:w]
    f[..., 3] = np.where(((xx - 96) / 62.0) ** 2 + ((yy - 98) / 26.0) ** 2 > 1.0, np.where(yy > 84, 0, f[..., 3]), f[..., 3])
    frames.append(f)
save(Image.fromarray(np.concatenate(frames, 1).astype("uint8")), "splash")
