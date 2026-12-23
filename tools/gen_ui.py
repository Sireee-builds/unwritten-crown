"""HUD button icons, map markers and the painted world map.

Run after gen_world.py:  python3 tools/gen_ui.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = os.path.join(ROOT, "assets", "environments", "greenfield")
INK = (16, 14, 18, 255)
GOLD = (197, 163, 106, 255)
GOLD_D = (128, 100, 62, 255)
BONE = (232, 226, 214, 255)
SILVER = (174, 178, 183, 255)
STEEL = (96, 100, 110, 255)
LEATHER = (138, 94, 58, 255)
LEATHER_D = (92, 60, 38, 255)
RED = (168, 67, 60, 255)


def icon(draw, size=32):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw(ImageDraw.Draw(img))
    # dark outline, one pixel
    alpha = np.array(img)[:, :, 3] > 0
    pad = np.pad(alpha, 1)
    grow = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    out = np.array(img)
    out[grow & ~alpha] = INK
    return Image.fromarray(out, "RGBA")


def bag(d):
    d.arc([10, 3, 21, 14], 180, 360, fill=LEATHER_D, width=2)
    d.rounded_rectangle([5, 9, 26, 28], 6, fill=LEATHER)
    d.rectangle([5, 9, 26, 17], fill=LEATHER_D)
    d.rounded_rectangle([9, 19, 22, 26], 2, fill=LEATHER_D)
    d.rectangle([14, 15, 17, 20], fill=GOLD)


def character(d):
    d.pieslice([7, 4, 24, 24], 180, 360, fill=SILVER)
    d.rectangle([7, 14, 24, 23], fill=SILVER)
    d.rectangle([10, 15, 21, 18], fill=INK)
    d.line([15, 14, 15, 24], fill=STEEL, width=2)
    d.polygon([(4, 29), (9, 23), (22, 23), (27, 29)], fill=STEEL)
    d.polygon([(13, 4), (16, 1), (19, 4)], fill=RED)


def skills(d):
    d.polygon([(3, 8), (15, 11), (15, 27), (3, 23)], fill=BONE)
    d.polygon([(28, 8), (16, 11), (16, 27), (28, 23)], fill=(206, 196, 176, 255))
    for y in (13, 17, 21):
        d.line([6, y - 1, 12, y], fill=GOLD_D)
        d.line([19, y, 25, y - 1], fill=GOLD_D)
    d.polygon([(15, 1), (17, 5), (21, 6), (17, 7), (15, 11), (14, 7), (10, 6), (14, 5)], fill=GOLD)


def journal(d):
    d.rounded_rectangle([6, 3, 25, 28], 2, fill=(92, 44, 40, 255))
    d.rectangle([9, 3, 11, 28], fill=(62, 28, 28, 255))
    d.rectangle([23, 6, 25, 25], fill=BONE)
    d.polygon([(17, 3), (21, 3), (21, 16), (19, 13), (17, 16)], fill=GOLD)


def map_icon(d):
    d.polygon([(3, 7), (11, 4), (20, 8), (28, 5), (28, 25), (20, 28), (11, 24), (3, 27)], fill=(206, 188, 150, 255))
    d.line([11, 4, 11, 24], fill=GOLD_D)
    d.line([20, 8, 20, 28], fill=GOLD_D)
    d.line([6, 20, 10, 16, 14, 17, 18, 13], fill=(110, 80, 52, 255), width=1)
    d.line([21, 11, 26, 16], fill=RED, width=2)
    d.line([26, 11, 21, 16], fill=RED, width=2)


def menu(d):
    import math
    for i in range(8):
        a = i * math.pi / 4
        x, y = 15.5 + 11 * math.cos(a), 15.5 + 11 * math.sin(a)
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=SILVER)
    d.ellipse([6, 6, 25, 25], fill=SILVER)
    d.ellipse([11, 11, 20, 20], fill=STEEL)
    d.ellipse([13, 13, 18, 18], fill=INK)


def shop(d):
    d.ellipse([3, 6, 13, 15], fill=GOLD)
    d.polygon([(6, 4), (10, 4), (9, 7), (7, 7)], fill=LEATHER)
    d.ellipse([3, 6, 13, 15], fill=LEATHER)
    d.ellipse([6, 8, 10, 12], fill=GOLD)


def smith(d):
    d.polygon([(2, 5), (13, 5), (13, 8), (10, 9), (10, 11), (12, 13), (4, 13), (6, 11), (6, 9), (2, 7)], fill=SILVER)


def boss(d):
    d.ellipse([3, 4, 12, 12], fill=RED)
    d.rectangle([5, 10, 10, 14], fill=RED)
    d.polygon([(3, 6), (1, 1), (6, 4)], fill=BONE)
    d.polygon([(12, 6), (14, 1), (9, 4)], fill=BONE)
    d.rectangle([5, 7, 6, 9], fill=INK)
    d.rectangle([9, 7, 10, 9], fill=INK)


def chest(d):
    d.rectangle([2, 7, 13, 13], fill=LEATHER)
    d.pieslice([2, 2, 13, 12], 180, 360, fill=LEATHER_D)
    d.rectangle([7, 6, 8, 9], fill=GOLD)


def world_map():
    """The whole region at quarter scale, with the real trees and buildings."""
    data = json.load(open(os.path.join(ROOT, "data", "maps", "greenfield.json")))
    w, h = data["size"]
    full = Image.new("RGBA", (w, h))
    step = data["chunk"]
    for c in range((w + step - 1) // step):
        for r in range((h + step - 1) // step):
            path = os.path.join(ENV, "ground_%d_%d.png" % (c, r))
            if os.path.exists(path):
                full.paste(Image.open(path).convert("RGBA"), (c * step, r * step))
    sprites = data["sprites"]
    cache = {}
    for p in sorted(data["props"], key=lambda p: p["y"]):
        name = p["s"]
        if name not in cache:
            cache[name] = Image.open(os.path.join(ENV, "props", name + ".png")).convert("RGBA")
        s = sprites[name]
        x, y = int(p["x"] - s["ox"]), int(p["y"] - s["oy"])
        full.alpha_composite(cache[name], (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    small = full.convert("RGB").resize((w // 4, h // 4), Image.LANCZOS)
    small = small.filter(ImageFilter.UnsharpMask(1.2, 80, 2))
    small = ImageEnhance.Brightness(ImageEnhance.Color(small).enhance(0.92)).enhance(1.22)
    # warm the paper a little and darken toward the edges
    a = np.array(small).astype(float)
    a = a * np.array([1.06, 1.0, 0.9])
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    edge = np.minimum.reduce([xx, yy, a.shape[1] - 1 - xx, a.shape[0] - 1 - yy]).astype(float)
    a *= (0.62 + 0.38 * np.clip(edge / 60.0, 0, 1))[:, :, None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB").save(os.path.join(ENV, "worldmap.png"))


def main():
    for folder, size, items in (("hud", 32, {"bag": bag, "character": character, "skills": skills, "journal": journal, "map": map_icon, "menu": menu}),
                                ("markers", 16, {"shop": shop, "smith": smith, "boss": boss, "chest": chest})):
        out = os.path.join(ROOT, "assets", "ui", folder)
        os.makedirs(out, exist_ok=True)
        for name, fn in items.items():
            icon(fn, size).save(os.path.join(out, name + ".png"))
    world_map()
    print("wrote hud icons, markers and the world map")


if __name__ == "__main__":
    main()
