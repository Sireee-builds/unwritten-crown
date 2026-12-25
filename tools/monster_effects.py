#!/usr/bin/env python3
"""Makes three of the monsters' effects by calculation: the claw marks, and the row of
flames (trail_188x96.png) in green for the Swamp Wraith and in violet for the Forgotten King.

    python3 -I tools/monster_effects.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

FX = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "hero_source", "kingdom_effects")


def flames(name, ramp):
    a = np.asarray(Image.open(os.path.join(FX, "trail_188x96.png")).convert("RGBA")).astype(float).copy()
    seen = a[..., 3] > 40
    light = ((a[..., :3] * [0.25, 0.6, 0.15]).sum(-1) / 225).clip(0, 1)
    for i in range(3):
        a[..., i][seen] = np.interp(light[seen], np.linspace(0, 1, len(ramp)), [c[i] for c in ramp])
    Image.fromarray(a.astype("uint8")).save(os.path.join(FX, name + "_188x96.png"), optimize=True)


def claws():
    """Four long curved cuts: they run across, glow, get thin and are gone."""
    side, big = 168, 4
    looks = [(0.0, 0.45, 1.0, 1), (0.0, 1.0, 1.15, 1), (0.05, 1.0, 1.0, 1), (0.3, 1.0, 0.7, 0.85), (0.6, 1.0, 0.4, 0.5)]  # from, to, thick, strong
    out = Image.new("RGBA", (side * len(looks), side))
    for n, (a, b, thick, strong) in enumerate(looks):
        layers = {}
        for key, wide in (("glow", 10.0), ("edge", 5.6), ("core", 3.0)):
            m = Image.new("L", (side * big, side * big))
            d = ImageDraw.Draw(m)
            for k in range(4):
                t = np.linspace(0, 1, 90)
                off = (k - 1.5) * 25
                long = 1.0 if k in (1, 2) else 0.8
                s = (t - 0.5) * long
                x = 84 + s * 104 + off * 0.62 + 16 * np.cos(np.pi * s)
                y = 84 + s * 118 - off * 0.62 - 16 * np.cos(np.pi * s)
                w = wide * thick * np.sin(np.pi * t) ** 0.7
                for i in range(len(t)):
                    if a <= t[i] <= b and w[i] > 0.3:
                        r = w[i] / 2 * big
                        d.ellipse([x[i] * big - r, y[i] * big - r, x[i] * big + r, y[i] * big + r], fill=255)
            layers[key] = m
        layers["glow"] = layers["glow"].filter(ImageFilter.GaussianBlur(3 * big)).point(lambda v: int(v * 0.6))
        im = Image.new("RGBA", (side * big, side * big))
        for key, colour in (("glow", (112, 48, 190)), ("edge", (138, 78, 226)), ("core", (246, 234, 255))):
            im = Image.alpha_composite(im, Image.merge("RGBA", [Image.new("L", im.size, c) for c in colour] + [layers[key]]))
        im = im.resize((side, side), Image.LANCZOS)
        im.putalpha(im.getchannel("A").point(lambda v: int(v * strong)))
        out.paste(im, (n * side, 0))
    out.save(os.path.join(FX, "claw_168x168.png"), optimize=True)


flames("greenfire", [(6, 30, 16), (18, 92, 44), (88, 206, 92), (232, 255, 206)])
flames("violetfire", [(30, 8, 52), (104, 30, 168), (196, 92, 240), (255, 228, 255)])
claws()
