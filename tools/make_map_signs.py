"""The signs of the map and its legend. The pictures and the two frames were painted
with PixelLab (docs/samples/signs); here they are put together: every place in the
round frame, everything one gathers or opens in the square one, each on its colour.

    python3 tools/make_map_signs.py

assets/ui/map/<sign>.png   128 x 128
"""
import os

import numpy as np
from PIL import Image, ImageEnhance
from scipy.ndimage import distance_transform_edt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(ROOT, "docs", "samples", "signs")
OUT = os.path.join(ROOT, "assets", "ui", "map")
SIZE = 128
# frame, colour of the field, how large the picture is, how far down it is moved
FRAMED = {
    "portal": ("round", (96, 62, 158), 88, -2), "shop": ("round", (36, 84, 156), 90, 0), "smith": ("round", (150, 92, 44), 92, 0),
    "boss": ("round", (142, 26, 30), 90, 0), "villager": ("round", (54, 112, 112), 78, 3), "attack": ("round", (176, 42, 22), 92, 0),
    "door": ("square", (62, 104, 138), 92, 0), "copper": ("square", (74, 60, 56), 78, 0), "iron": ("square", (92, 116, 150), 78, 0),
    "wood": ("square", (60, 96, 52), 88, 0), "herb": ("square", (44, 70, 40), 90, 0), "chest": ("square", (92, 52, 40), 88, 0),
}
BARE = ["player", "quest", "turnin", "goal", "royal", "enemy"]


def cut(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 * (v > 90)).getbbox())


def picture(name):
    item = os.path.join(ROOT, "assets", "ui", "icons", "item", name + "_ore.png")
    return cut(Image.open(os.path.join(FROM, name + ".png") if name not in ("copper", "iron") else item).convert("RGBA"))


def alight(im):
    """The light in the open portal, bright enough to be seen on the map."""
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w] / [[[h]], [[w]]]
    red, green, blue = a[..., 0], a[..., 1], a[..., 2]
    in_it = (abs(x - 0.5) < 0.17) & (y > 0.22) & (y < 0.80) & ((blue > green * 1.35) | (a[..., :3].max(2) < 60))
    glow = np.exp(-(((x - 0.5) / 0.13) ** 2 + ((y - 0.54) / 0.24) ** 2))[..., None]
    a[..., :3][in_it] = (np.array([150, 92, 255]) * (0.85 + 0.2 * glow) + 95 * glow)[in_it]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def fit(im, side):
    k = side / max(im.size)
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def lay(im, side=SIZE, down=0, edge=3):
    """The picture in the middle of an empty sign, with a dark line around it."""
    full = Image.new("RGBA", (SIZE, SIZE))
    im = fit(im, side)
    full.alpha_composite(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2 + down))
    a = np.asarray(full.getchannel("A"))
    near = np.clip(edge + 0.5 - distance_transform_edt(a < 128), 0, 1)
    line = Image.new("RGBA", (SIZE, SIZE), (16, 12, 14, 255))
    line.putalpha(Image.fromarray((near * 255).astype(np.uint8)))
    line.alpha_composite(full)
    return line


def frame(shape, color):
    im = lay(cut(Image.open(os.path.join(FROM, "frame_%s.png" % shape)).convert("RGBA")), 124 if shape == "round" else 118, 0, 2)
    a = np.asarray(im).astype(np.float32)
    y, x = np.mgrid[0:SIZE, 0:SIZE] - (SIZE - 1) / 2
    inside = np.clip((49.5 - np.hypot(x, y)) if shape == "round" else 47.5 - np.maximum(abs(x), abs(y)), 0, 1)
    light = 1.18 - 0.5 * (y / SIZE + 0.5) + 0.25 * np.exp(-((x + 18) ** 2 + (y + 24) ** 2) / 700)
    grain = a[..., :3].mean(2) / 52  # the brush strokes of the field stay
    field = np.array(color, np.float32) * (light * (0.72 + 0.28 * np.clip(grain, 0, 1.3)))[..., None]
    rim = np.clip(1 - ((49.5 - np.hypot(x, y)) if shape == "round" else 47.5 - np.maximum(abs(x), abs(y))) / 7, 0, 1)
    field *= (1 - 0.55 * rim)[..., None]
    a[..., :3] = a[..., :3] * (1 - inside[..., None]) + np.clip(field, 0, 255) * inside[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in BARE:
        lay(picture(name), 122).save(os.path.join(OUT, name + ".png"))
    for name, (shape, color, side, down) in FRAMED.items():
        im = frame(shape, color)
        what = ImageEnhance.Brightness(picture(name)).enhance(1.12)
        if name == "portal":  # one that sleeps: no light, no colour
            grey = im.copy()
            grey.alpha_composite(lay(what, side, down))
            ImageEnhance.Brightness(ImageEnhance.Color(grey).enhance(0.06)).enhance(0.62).save(os.path.join(OUT, "portal_asleep.png"))
            what = alight(what)
        im.alpha_composite(lay(what, side, down))
        im.save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    main()
