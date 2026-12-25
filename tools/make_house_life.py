"""What moves on a house: chimney smoke, the fire of the great forge, the flame of a
fire bowl. Every strip is one round that ends where it begins.

    python3 tools/make_house_life.py   ->  assets/fx/chimney_smoke.png, forge_fire.png, beacon_fire.png, log_fire.png, bowl_flame.png
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fx")
SMOKE = [(58, 54, 64), (92, 88, 98), (128, 124, 132), (166, 162, 168), (202, 198, 200)]
FIRE = [(92, 20, 14), (168, 38, 14), (228, 84, 20), (252, 144, 34), (255, 204, 78), (255, 243, 176)]


def bands(v, colours, edges):
    out = np.zeros(v.shape + (3,), np.uint8)
    for c, e in zip(colours, edges):
        out[v >= e] = c
    return out


def smoke(frames=24, w=88, h=120):
    """One billowing plume: puffs leave the chimney small and thick, swell, drift to the
    right, melt into each other and thin out. Drawn at half size: its grain is as coarse
    as that of the painted roofs."""
    rng = np.random.default_rng(3)
    n = 13
    lobes = [[(rng.uniform(0, 6.28), rng.uniform(0.4, 0.75), rng.uniform(0.5, 0.75)) for _ in range(4)] for _ in range(n)]
    sway = rng.uniform(-1, 1, n)
    y, x = np.mgrid[0:h, 0:w] + 0.5
    grain = gaussian_filter(rng.random((h, w)), 1.6, mode="wrap")
    grain = grain.argsort(axis=None).argsort().reshape(grain.shape) / grain.size
    cells = []
    for f in range(frames):
        soft, weight, solid_at = np.zeros((h, w)), np.zeros((h, w)), np.zeros((h, w))
        for i in range(n):
            age = (i / n + f / frames) % 1.0
            r = 5.0 + 11.5 * age ** 0.75
            cx = 18 + 42 * age ** 1.4 + sway[i] * 4 * age + 2.0 * np.sin(6.283 * age * 1.4 + i)
            cy = h - 6 - (h - 30) * age ** 0.88
            solid = min(1.0, (1 - age) / 0.6) * min(1.0, 0.3 + age / 0.06)
            for turn, far, size in [(0, 0, 0.85)] + lobes[i]:
                lx, ly, lr = cx + np.cos(turn + age) * far * r, cy + np.sin(turn + age) * far * r * 0.8, r * size
                q = 1 - ((x - lx) ** 2 + (y - ly) ** 2) / lr ** 2
                dome = np.sqrt(np.clip(q, 0, 1)) * lr
                e = np.exp(dome / 2.2) - 1
                soft += e
                weight += e
                solid_at += e * solid
        body = 2.2 * np.log1p(soft)  # the domes run into each other
        solid = np.where(weight > 0, solid_at / np.maximum(weight, 1e-9), 0)
        gy, gx = np.gradient(gaussian_filter(body, 0.7))
        light = 0.52 + (gx * 0.45 + gy * 0.85) * 0.26 + (grain - 0.5) * 0.10
        here = body > 0.8 + (1 - solid) * 6.5 * grain
        inner = gaussian_filter(here.astype(float), 0.8) > 0.72
        light = np.where(inner, light, np.minimum(light, 0.30))
        rgb = bands(light, SMOKE, (-9, 0.16, 0.36, 0.54, 0.74))
        cells.append(np.dstack([rgb, np.where(here, 255 * (0.18 + 0.72 * solid), 0).astype(np.uint8)]))
    return cells


def fire(w, h, frames, tongues, seed, tall=0.86, wide=1.0):
    """Flames that lick up from the whole width of their foot."""
    rng = np.random.default_rng(seed)
    noise = []
    for sx, sy in ((3.2, 5.0), (1.7, 2.6)):  # taller than the picture, and without a seam
        q = gaussian_filter(rng.random((h * 2, w)), (sy, sx), mode="wrap")
        noise.append((q.argsort(axis=None).argsort().reshape(q.shape)) / q.size)
    y, x = np.mgrid[0:h, 0:w]
    up = (h - 1 - y) / (h - 1.0)
    across = (x + 0.5) / w * 2 - 1
    cells = []
    for f in range(frames):
        t = f / frames
        climb = [np.roll(noise[0], -int(round(t * h * 2)), 0)[:h], np.roll(noise[1], -int(round(t * h * 4)), 0)[:h]]
        crown = np.zeros(w)
        for c, high, broad, turn in tongues:
            lean = 0.05 * np.sin(6.283 * (t + turn))
            crown = np.maximum(crown, high * (0.86 + 0.14 * np.sin(6.283 * (t * (1 + int(turn * 7) % 2) + turn))) * np.clip(1 - ((across[0] - c - lean) / broad) ** 2, 0, 1))
        heat = crown[None, :] * tall - up + (climb[0] - 0.5) * (0.24 + 0.55 * up) + (climb[1] - 0.5) * (0.10 + 0.42 * up)
        heat *= np.clip((1 - np.abs(across) ** 6 * wide) * 1.5, 0, 1)
        rgb = bands(heat, FIRE, (0.0, 0.07, 0.17, 0.30, 0.46, 0.66))
        cells.append(np.dstack([rgb, np.where(heat > 0.0, 255, 0).astype(np.uint8)]))
    return cells


def hearth(cells):
    """Only what the arch of the hearth leaves to be seen."""
    h, w = cells[0].shape[:2]
    y, x = np.mgrid[0:h, 0:w] + 0.5
    out = ((x - w / 2) / (w / 2)) ** 2 + (np.maximum(0, h * 0.8 - y) / (h * 0.8)) ** 2 >= 1
    for c in cells:
        c[out, 3] = 0
    return cells


def save(name, cells):
    sheet = np.concatenate(cells, 1).repeat(2, 0).repeat(2, 1)
    Image.fromarray(sheet, "RGBA").save(os.path.join(OUT, name), optimize=True)
    print(name, sheet.shape[1], "x", sheet.shape[0], len(cells), "pictures")


if __name__ == "__main__":
    save("chimney_smoke.png", smoke())
    save("forge_fire.png", hearth(fire(52, 25, 16, [(-0.7, 0.6, 0.3, 0.1), (-0.35, 0.85, 0.34, 0.45), (0.02, 1.0, 0.4, 0.8), (0.4, 0.85, 0.34, 0.25), (0.72, 0.6, 0.3, 0.6)], 5)))
    save("beacon_fire.png", fire(64, 48, 16, [(-0.72, 0.42, 0.3, 0.1), (-0.38, 0.72, 0.34, 0.45), (0.02, 1.0, 0.4, 0.8), (0.42, 0.78, 0.34, 0.25), (0.74, 0.4, 0.3, 0.6)], 7))
    save("log_fire.png", fire(20, 26, 16, [(-0.45, 0.62, 0.5, 0.1), (0.0, 1.0, 0.6, 0.5), (0.45, 0.66, 0.5, 0.8)], 9, 0.76))
    save("bowl_flame.png", fire(14, 24, 12, [(0.0, 1.0, 0.8, 0.3)], 11, 0.72))
