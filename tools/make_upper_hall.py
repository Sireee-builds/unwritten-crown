"""The upper hallway of the castle: the same painting with a blue carpet.

    python3 tools/make_upper_hall.py   ->  assets/codex/interiors/castle_hall_upper.png
"""
import os

import numpy as np
from PIL import Image

A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "codex", "interiors")


def blue(picture):
    """The red cloth turned blue, its gold left alone."""
    im = np.asarray(picture).astype(np.float32)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    red = np.clip((r - np.maximum(g, b) * 1.55) / 24, 0, 1)[..., None] * (np.abs(g - b) < 34)[..., None]
    cloth = np.stack([g * 0.9 + 6, g * 0.8 + r * 0.22, r * 0.86 + 10], -1)
    out = im.copy()
    out[..., :3] = np.clip(im[..., :3] * (1 - red) + cloth * red, 0, 255)
    return Image.fromarray(out.astype(np.uint8))


if __name__ == "__main__":
    blue(Image.open(os.path.join(A, "castle_hall.png")).convert("RGB")).save(os.path.join(A, "castle_hall_upper.png"), optimize=True)
