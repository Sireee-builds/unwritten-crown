"""The streets of Valedorn: dressed stones in rows, four pixels to one of the game like the
houses beside them, each stone small enough for a street. Also tells which stone every
spot belongs to, so that a street can end between two stones and never cut one.

    python3 tools/make_paving.py   ->  hero_source/ground/street_paving.png (a look at it)
"""
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIDE = 1024  # one picture covers 256 of the game's pixels
HALF = SIDE // 2  # painted at half size: its grain is that of the painted walls
MORTAR = np.array((104, 97, 90), float)
STONES = np.array([(142, 138, 140), (131, 128, 133), (150, 144, 140), (122, 119, 126), (138, 131, 126), (146, 143, 147)], float)


def noise(rng, size, soft):
    q = gaussian_filter(rng.random((size, size)), soft, mode="wrap")
    return q.argsort(axis=None).argsort().reshape(q.shape) / q.size


def rows(rng):
    """The stones: [left, top, width, height] in half pixels. Every row and every
    row's end runs on into the next picture."""
    heights = []
    while sum(heights) < HALF:
        heights.append(int(rng.integers(24, 31)))
    heights[-1] -= sum(heights) - HALF
    if heights[-1] < 20:
        spare = heights.pop()
        for i in range(spare):
            heights[i % len(heights)] += 1
    out, y, before = [], 0, []
    for h in heights:
        best = None
        for _ in range(60):  # no joint above another
            cuts, x = [], int(rng.integers(0, 40))
            first = x
            while x < first + HALF:
                cuts.append(x)
                x += int(rng.choice((30, 36, 40, 44, 50, 56, 64)))
            if first + HALF - cuts[-1] < 26:
                cuts.pop()
            worst = min([min(abs((c - b + HALF // 2) % HALF - HALF // 2) for b in before) for c in cuts], default=99) if before else 99
            if best is None or worst > best[0]:
                best = (worst, cuts)
        cuts = best[1]
        for a, b in zip(cuts, cuts[1:] + [cuts[0] + HALF]):
            out.append((a, y, b - a, h))
        before, y = cuts, y + h
    return out


def paint(seed=12):
    rng = np.random.default_rng(seed)
    grain, blot, fine = noise(rng, HALF, 0.8), noise(rng, HALF, 7), noise(rng, HALF, 2.2)
    chisel = gaussian_filter(rng.random((HALF, HALF)), (0.7, 3.5), mode="wrap")
    chisel = chisel.argsort(axis=None).argsort().reshape(chisel.shape) / chisel.size
    damp = noise(rng, HALF, 20)
    y, x = np.mgrid[0:HALF, 0:HALF]
    rgb = np.empty((HALF, HALF, 3))
    rgb[:] = MORTAR * (0.88 + 0.22 * grain[..., None])
    moss = (damp > 0.62) & (fine > 0.45)
    rgb[moss] = np.array((82, 94, 58)) * (0.8 + 0.4 * grain[moss][:, None])
    who = np.zeros((HALF, HALF, 3), np.int16)  # from each spot to the middle of its stone; and 1 in the joints
    who[..., 2] = 1
    for left, top, w, h in rows(rng):
        px, py = (x - left) % HALF, y - top
        mine = (px < w) & (py >= 0) & (py < h)
        who[mine, :2] = np.stack([w / 2 - px[mine], h / 2 - py[mine]], -1)
        # a rounded box with an uneven edge
        r = rng.uniform(4, 7)
        gap = 1.2
        cx, cy = np.abs(px + 0.5 - w / 2) - (w / 2 - gap - r), np.abs(py + 0.5 - h / 2) - (h / 2 - gap - r)
        d = np.hypot(np.maximum(cx, 0), np.maximum(cy, 0)) + np.minimum(np.maximum(cx, cy), 0) - r + (fine - 0.5) * 2.4
        on = mine & (d < 0)
        base = STONES[rng.integers(len(STONES))] * rng.uniform(0.90, 1.08)
        tone = np.full((HALF, HALF), 1.0)
        tone += np.select([blot + (grain - 0.5) * 0.3 > 0.72, blot + (grain - 0.5) * 0.3 < 0.3], [0.07, -0.07], 0.0)
        tone += np.where(chisel > 0.86, 0.06, np.where(chisel < 0.12, -0.08, 0.0)) + (grain - 0.5) * 0.06
        # worn hollow in the middle, light from the top left
        tone += 0.05 * np.clip((h / 2 - py) / h, -0.5, 0.5) * 2
        lit = (px + 0.5 - w / 2) / w + (py + 0.5 - h / 2) / h * 1.4
        near = -d
        tone = np.where(near < 1.6, np.where(lit < -0.05, 1.12, 0.80), tone)
        tone = np.where((near >= 1.6) & (near < 3.2), np.where(lit < -0.05, 1.16 + (grain - 0.5) * 0.1, 0.89), tone)
        colour = base[None, None, :] * tone[..., None]
        if rng.random() < 0.22:  # a crack from one edge into the stone
            a, b = rng.uniform(0.25, 0.75) * w, rng.uniform(-0.9, 0.9)
            line = px - a - (py - h * 0.1) * b - (fine - 0.5) * 9
            deep = py < h * rng.uniform(0.45, 1.0)
            colour[(np.abs(line) < 0.8) & deep] *= 0.72
            colour[(line > 0.8) & (line < 2.0) & deep] *= 1.12
        elif rng.random() < 0.25:  # a chipped corner
            sx, sy = rng.choice((0, 1)), rng.choice((0, 1))
            chip = (np.abs(px - sx * w) + np.abs(py - sy * h) + (fine - 0.5) * 8) < rng.uniform(9, 14)
            colour[chip & (near > 1)] *= 0.74
        rgb[on] = colour[on]
        who[on, 2] = 0
    # the joint is darkest where it lies in the shadow of the stone above it
    rgb = np.clip(rgb, 0, 255)
    steps = 5.0  # few tones, like the paintings
    rgb = np.round(rgb / steps) * steps
    big = rgb.repeat(2, 0).repeat(2, 1)
    return Image.fromarray(np.clip(big, 0, 255).astype(np.uint8), "RGB"), who


def stones():
    """For a map of two game pixels a step: how many steps to the middle of the stone, [right, down],
    and whether it is a joint."""
    _im, who = paint()
    k = HALF // 128
    at = who[k // 2::k, k // 2::k]
    joint = who[..., 2].reshape(HALF // k, k, HALF // k, k).mean((1, 3)) > 0.4
    return np.dstack([np.round(at[..., :2] / k).astype(int), joint])


if __name__ == "__main__":
    out = os.path.join(ROOT, "hero_source", "ground")
    os.makedirs(out, exist_ok=True)
    paint()[0].save(os.path.join(out, "street_paving.png"), optimize=True)
