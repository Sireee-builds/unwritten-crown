#!/usr/bin/env python3
"""The mage's spells as game sheets.

  python3 -I tools/mage_fx.py

Firebolt, its blast, the ice and the blink are painted (hero_source/mage_fx);
the ball of light, its hit, the glow in the hands and the shield are drawn here.
One dot is half a game pixel, like the painted heroes, stored doubled.
"""
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source/mage_fx")
OUT = os.path.join(ROOT, "assets/fx")


def art(name, i):
    return Image.open(os.path.join(SRC, "%s_%d.png" % (name, i))).convert("RGBA")


def save(name, cells):
    w, h = cells[0].size
    sheet = Image.new("RGBA", (w * 2 * len(cells), h * 2))
    for i, c in enumerate(cells):
        sheet.paste(c.resize((w * 2, h * 2), Image.NEAREST), (i * w * 2, 0))
    sheet.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, len(cells), (w, h))


def small(im, size):
    out = np.array(im.resize((size, size), Image.LANCZOS))
    out[..., 3] = np.where(out[..., 3] > 110, 255, 0)
    return Image.fromarray(out)


def fade(im, amount):
    a = np.array(im).astype(np.float32)
    a[..., 3] *= amount
    return Image.fromarray(a.astype(np.uint8))


def firebolt():
    """The ball in the middle of the cell, its tail thinning out behind."""
    cells = []
    for i in range(8):
        a = np.array(art("fire", i + 1)).astype(np.float32)[4:60, 34:126]
        a[..., 3] *= np.clip((np.arange(a.shape[1]) - 2) / 34.0, 0, 1)
        cell = Image.new("RGBA", (152, 56))
        cell.paste(Image.fromarray(a.astype(np.uint8)), (0, 0))
        cells.append(cell)
    save("mage_firebolt", cells)


def blast():
    save("mage_blast", [small(art("boom", i), 96) for i in range(7)])


def ice():
    """Out of the ground, a moment standing, then white, cracked and gone."""
    whole = art("ice", 0)
    cells = []
    for up in (0.3, 0.72, 1.0):
        cell = Image.new("RGBA", whole.size)
        foot = 118
        rows = int(foot * up)
        cell.paste(whole.crop((0, 0, 128, rows)), (0, foot - rows))
        cells.append(cell)
    glint = np.array(whole).astype(np.float32)
    lit = glint[..., 3] > 0
    glint[lit, :3] = np.minimum(255, glint[lit, :3] * 1.18 + 14)
    cells += [Image.fromarray(glint.astype(np.uint8)), whole, whole, whole]
    cells += [fade(art("ice", 1), 0.85), art("ice", 2), art("ice", 3), art("ice", 4), art("ice", 5)]
    save("mage_ice", cells)


def blink():
    save("mage_blink", [art("blink", i) for i in range(6)])


BLUE = [(38, 60, 150), (62, 108, 214), (104, 170, 246), (176, 222, 255), (246, 252, 255)]


def shade(heat, ramp, soft=None):
    """Bands of flat colour from a heat map; `soft` is a faint light underneath."""
    out = np.zeros(heat.shape + (4,), np.float32)
    if soft is not None:
        out[..., :3] = ramp[2]
        out[..., 3] = np.clip(soft, 0, 1) * 255
    for n, c in enumerate(ramp):
        on = heat > n + 0.5
        out[on, :3] = c
        out[on, 3] = 255
    return Image.fromarray(out.astype(np.uint8))


def grid(w, h):
    y, x = np.mgrid[0:h, 0:w]
    return x - (w - 1) / 2.0, y - (h - 1) / 2.0


def star(heat, x, y, cx, cy, size):
    """A four-pointed sparkle."""
    dx, dy = np.abs(x - cx), np.abs(y - cy)
    return np.maximum(heat, np.where((dx + dy < size) & ((dx < 0.6) | (dy < 0.6)), 4.0 * (1 - (dx + dy) / (size + 1)) + 1, 0))


def ball():
    """The mage's basic attack: a small round light, with a few sparks behind it."""
    x, y = grid(56, 32)
    cells = []
    for i in range(6):
        t = i * math.tau / 6
        d = np.hypot(x, y)
        r = 6.4 + 0.5 * math.sin(t)
        heat = np.clip((r - d) / r * 6.2, 0, 5) + (d < r) * 0.6
        for k in range(4):
            go = ((i + k * 1.5) % 6) / 6.0
            heat = star(heat, x, y, round(-8 - 16 * go) + 0.5, round(4.5 * math.sin(k * 2.2 + go * 2)) + 0.5, 3.2 * (1 - go) + 0.4)
        heat = star(heat, x, y, 0.5, 0.5, 9.5 + 1.5 * math.cos(t * 2))
        cells.append(shade(heat, BLUE, 0.42 * np.clip(1 - d / 15.0, 0, 1) ** 1.3))
    save("light_ball", cells)


def ball_hit():
    x, y = grid(64, 64)
    d, a = np.hypot(x, y), np.arctan2(y, x)
    cells = []
    for i, r in enumerate((9, 15, 20, 24, 27)):
        left = 1 - i / 5.0
        heat = np.where(np.abs(d - r) < 2.6 * left + 0.4, 1.4 + 3 * left * (1 - np.abs(d - r) / 4), 0)
        heat = np.where(np.cos(a * 5 + i) > 1.5 * left - 0.6, heat, heat * (left > 0.5))  # the ring breaks up
        if i < 3:
            heat = np.maximum(heat, np.clip((11 - 3 * i - d) * 0.7, 0, 5.4))
        for k in range(8):
            q = k * math.tau / 8 + 0.3
            go = r * (1.05 if k % 2 else 0.75)
            heat = star(heat, x, y, round(math.cos(q) * go) + 0.5, round(math.sin(q) * go) + 0.5, 4.6 * left)
        cells.append(shade(heat, BLUE, 0.4 * left * np.clip(1 - d / 30.0, 0, 1)))
    save("light_hit", cells)


def glow():
    """Light gathering in a hand: pale, so the spell gives it its colour."""
    ramp = [(120, 120, 120), (170, 170, 170), (210, 210, 210), (240, 240, 240), (255, 255, 255)]
    x, y = grid(44, 44)
    d = np.hypot(x, y)
    cells = []
    for i, r in enumerate((3.0, 4.2, 5.4, 6.4, 5.0, 2.6)):
        heat = np.clip((r - d) / r * 6, 0, 5) + (d < r) * 0.6
        for k in range(6):
            q = k * math.tau / 6 + i * 0.35
            go = max(0.0, 19 - i * 4.2)
            heat = star(heat, x, y, round(math.cos(q) * go) + 0.5, round(math.sin(q) * go) + 0.5, 3.0)
        cells.append(shade(heat, ramp, 0.45 * np.clip(1 - d / (r * 2.6 + 2), 0, 1)))
    save("cast_glow", cells)


RUNES = ["10101", "11011", "01110", "10111", "11101", "01010", "11100", "00111"]


def shield():
    """A clear bubble: bright at the rim, runes going round it, a shine at the top."""
    w, h = 124, 124
    x, y = grid(w, h)
    rx, ry = 57.0, 57.0
    r = np.hypot(x / rx, y / ry)
    inside = r <= 1
    z = np.sqrt(np.clip(1 - r * r, 0, 1))
    ramp = np.array([(46, 78, 190), (70, 128, 232), (120, 194, 255), (190, 234, 255), (250, 254, 255)], np.float32)
    cells = []
    for i in range(8):
        turn = i / 8.0
        out = np.zeros((h, w, 4), np.float32)
        out[inside] = (*ramp[1], 34)
        level = np.where(inside, r ** 7 * 4.6, 0)
        for n, (edge, alpha) in enumerate(((0.55, 58), (1.2, 98), (2.1, 150), (3.1, 215), (4.1, 255))):
            on = inside & (level > edge)
            out[on, :3] = ramp[n]
            out[on, 3] = alpha
        # the runes sit on a band seen a little from above, on the near side
        lat = y / ry + z * 0.16
        lon = np.arctan2(x / rx, z) / math.tau * 48 + turn * 6
        cell_x, row = np.floor(lon).astype(int), np.floor((lat - 0.12) * 26).astype(int)
        sub = np.floor((lon - np.floor(lon)) * 5).astype(int)
        mark = np.zeros_like(inside)
        for yy, xx in zip(*np.where(inside & (row >= 0) & (row < 5) & (r < 0.93))):
            if sub[yy, xx] < 4 and cell_x[yy, xx] % 2 == 0:
                mark[yy, xx] = RUNES[(cell_x[yy, xx] // 2 * 3 + row[yy, xx]) % 3 + (cell_x[yy, xx] // 2 % 6)][sub[yy, xx]] == "1"
        out[mark, :3] = ramp[3]
        out[mark, 3] = 175
        for q in (0.06, 0.36):
            line = inside & (np.abs(lat - q) < 0.011) & (r < 0.96)
            out[line, :3] = ramp[2]
            out[line, 3] = 150
        a = np.arctan2(y, x)
        shine = (np.abs(r - 0.84) < 0.035 * np.clip(1 - np.abs(a + 2.25) / 0.45, 0, 1) ** 0.5)
        out[shine, :3] = ramp[4]
        out[shine, 3] = 190
        # a light runs round the rim
        a = (np.arctan2(y, x) / math.tau - turn) % 1.0
        run = inside & (r > 0.93) & (a < 0.12)
        out[run, :3] = ramp[4]
        out[run, 3] = 255
        cells.append(Image.fromarray(out.astype(np.uint8)))
    save("mage_shield", cells)


def ball_icon():
    """The ball of light on the skill bar."""
    x, y = grid(64, 64)
    d = np.hypot(x, y)
    heat = np.clip((17 - d) / 17 * 6.4, 0, 5) + (d < 17) * 0.6
    for cx, cy, size in ((0.5, 0.5, 29), (-17.5, 14.5, 6), (-23.5, 21.5, 4), (15.5, -18.5, 5), (20.5, 13.5, 4), (-13.5, -20.5, 4)):
        heat = star(heat, x, y, cx, cy, size)
    im = shade(heat, BLUE, 0.6 * np.clip(1 - d / 36.0, 0, 1) ** 1.2)
    back = Image.new("RGBA", (64, 64), (12, 16, 34, 255))
    back.alpha_composite(im)
    back.resize((128, 128), Image.NEAREST).save(os.path.join(ROOT, "assets/codex/skills/light_ball.png"), optimize=True)


for make in (firebolt, blast, ice, blink, ball, ball_hit, glow, shield, ball_icon):
    make()
