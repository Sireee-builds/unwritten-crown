"""Night windows: for each house, a picture of only its window panes and
lanterns, warmly lit. The game lays it over the house after dark.

    python3 -I tools/lit_windows.py
"""
import os

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROPS = os.path.join(ROOT, "assets", "environments", "greenfield", "props")
PANES = {  # texture px: x0, y0, x1, y1
    "cottage": [(95, 382, 144, 451), (402, 382, 451, 451), (255, 236, 289, 286), (186, 386, 206, 426), (338, 386, 358, 426)],
    "lodge": [(94, 280, 141, 329), (450, 280, 495, 329), (270, 156, 317, 206)],
    "hall": [(97, 298, 141, 393), (97, 436, 141, 529), (598, 298, 642, 393), (598, 436, 642, 529)],
    "house_tile": [(85, 296, 138, 370), (338, 296, 392, 370)],
    "house_stone": [(86, 322, 131, 382), (345, 322, 391, 382)],
    "farmhouse": [(94, 322, 145, 377), (397, 322, 447, 377)],
    "shop": [(98, 325, 151, 398), (378, 325, 427, 398), (257, 138, 318, 192), (188, 318, 211, 362), (346, 318, 369, 362)],
    "wall_gate": [(172, 340, 200, 398), (442, 340, 470, 398)],
    "forge": [(138, 247, 164, 286), (364, 312, 436, 402)],
}


def lit(name):
    a = np.array(Image.open(os.path.join(PROPS, name + ".png")).convert("RGBA")).astype(float)
    out = np.zeros_like(a)
    for x0, y0, x1, y1 in PANES[name]:
        p = a[y0:y1, x0:x1]
        r, g, b = p[..., 0], p[..., 1], p[..., 2]
        light = p[..., :3] @ [0.3, 0.59, 0.11]
        glass = (b >= r - 2) & (light < 105) & (light > 14)
        flame = (r > 140) & (g > 78) & (r > b * 1.25) & (r - g < 130)
        cream = (light > 185) & (r >= b)
        yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
        d = np.hypot((yy / (y1 - y0) - 0.55) * 1.5, (xx / (x1 - x0) - 0.5) * 1.5).clip(0, 1)[..., None]
        warm = np.array([255, 206, 112]) * (1 - d) + np.array([206, 112, 40]) * d
        px = np.zeros_like(p)
        grain = (0.88 + 0.24 * (light / max(light[glass].max(), 1)))[..., None] if glass.any() else 1.0
        px[..., :3] = np.where(glass[..., None], warm * grain, np.where(cream[..., None], warm * (0.8 + light[..., None] / 255 * 0.25), p[..., :3] * 1.08))
        px[..., 3] = np.where((glass | flame | cream) & (p[..., 3] > 0), 255, 0)
        out[y0:y1, x0:x1] = px
    im = Image.fromarray(out.clip(0, 255).astype(np.uint8))
    # a little light spills over the frame
    halo = im.getchannel("A").filter(ImageFilter.GaussianBlur(13)).point(lambda v: int(v * 0.55))
    glow = Image.merge("RGBA", (*Image.new("RGB", im.size, (255, 168, 76)).split(), halo))
    glow.alpha_composite(im)
    glow.save(os.path.join(PROPS, "lit_%s.png" % name))


for n in PANES:
    lit(n)
print("lit windows for", ", ".join(PANES))
