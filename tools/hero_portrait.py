"""Pack the large hero for the character creation screen.

    python3 -I tools/hero_portrait.py hero_source/portrait_boy_1 assets/hero/portrait_boy_1

Each source strip holds nine 256 px frames: standing, then eight of the attack.
The output is a 5x2 sheet of 512 px cells: the nine frames and a breath, with
the pixel edges smoothed so the figure stays sharp when it is shown large.
"""
import os
import sys

import numpy as np
from PIL import Image

CELL, WAIST = 256, 150  # rows above the waist sink one pixel in the breath


def smooth(img):
    """Scale2x twice, then half size: clean diagonals instead of stairs."""
    p = np.array(img)
    p[p[..., 3] < 128] = 0
    p[p[..., 3] >= 128, 3] = 255
    for _ in range(2):
        v = p.astype(np.uint32)
        v = v[..., 0] | v[..., 1] << 8 | v[..., 2] << 16 | v[..., 3] << 24
        e = np.pad(v, 1)
        up, down, left, right = e[:-2, 1:-1], e[2:, 1:-1], e[1:-1, :-2], e[1:-1, 2:]
        flat = (up == down) | (left == right)
        out = np.zeros((v.shape[0] * 2, v.shape[1] * 2), np.uint32)
        out[::2, ::2] = np.where(~flat & (left == up), left, v)
        out[::2, 1::2] = np.where(~flat & (up == right), right, v)
        out[1::2, ::2] = np.where(~flat & (left == down), left, v)
        out[1::2, 1::2] = np.where(~flat & (down == right), right, v)
        p = np.stack([(out >> s & 255).astype(np.uint8) for s in (0, 8, 16, 24)], -1)
    f = p.astype(np.float32)
    f[..., :3] *= f[..., 3:] / 255  # average colours without dark fringes
    f = (f[::2, ::2] + f[1::2, ::2] + f[::2, 1::2] + f[1::2, 1::2]) / 4
    f[..., :3] = np.where(f[..., 3:] > 0, f[..., :3] * 255 / np.maximum(f[..., 3:], 1), 0)
    return Image.fromarray(f.round().clip(0, 255).astype(np.uint8))


def breath(still):
    out = still.copy()
    out.paste((0, 0, 0, 0), (0, 0, CELL, WAIST))
    out.paste(still.crop((0, 0, CELL, WAIST - 1)), (0, 1))
    return out


def main(source, target):
    os.makedirs(target, exist_ok=True)
    for name in sorted(os.listdir(source)):
        if not name.endswith(".png"):
            continue
        strip = Image.open(os.path.join(source, name)).convert("RGBA")
        frames = [strip.crop((i * CELL, 0, (i + 1) * CELL, CELL)) for i in range(9)]
        if name == "archer.png":  # the arrow is cut by the edge as it leaves
            frames[8].paste((0, 0, 0, 0), (228, 60, CELL, 110))
        frames.append(breath(frames[0]))
        sheet = Image.new("RGBA", (5 * CELL * 2, 2 * CELL * 2))
        for i, f in enumerate(frames):
            sheet.paste(smooth(f), (i % 5 * CELL * 2, i // 5 * CELL * 2))
        sheet.save(os.path.join(target, name), optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
