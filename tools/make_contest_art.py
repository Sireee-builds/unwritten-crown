"""Pictures for the festival contests (scripts/world/contests.gd), cut from what is already painted.

    python3 tools/make_contest_art.py

Writes assets/codex/contests/ (prizes, medals, apples, blossom, rocket) and
assets/environments/festivals/lantern_dark.png.
"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(HERE, "hero_source/codex_waiting")
OUT = os.path.join(HERE, "assets/codex/contests")
os.makedirs(OUT, exist_ok=True)


def tidy(im, side):
    """Without faint dirt, cut to what is there, a clear edge all round, `side` pixels square."""
    a = np.asarray(im.convert("RGBA")).copy()
    a[a[..., 3] < 20] = 0
    im = Image.fromarray(a)
    im = im.crop(im.getchannel("A").getbbox())
    k = (side - 6) / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (side, side))
    out.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    return out


def hsv(im, change):
    rgba = np.asarray(im.convert("RGBA"))
    h = np.asarray(im.convert("RGB").convert("HSV")).astype(float)
    h = change(h)
    rgb = Image.fromarray(np.clip(h, 0, 255).astype("uint8"), "HSV").convert("RGB")
    return Image.fromarray(np.dstack([np.asarray(rgb), rgba[..., 3]]).astype("uint8"))


for n in ("flower_wreath", "straw_crown", "silver_mask", "sun_brooch", "golden_apple", "star_lantern"):
    tidy(Image.open(os.path.join(FROM, n + ".png")), 200).save(os.path.join(OUT, n + ".png"), optimize=True)
tidy(Image.open(os.path.join(FROM, "spring_blossom.png")), 128).save(os.path.join(OUT, "blossom.png"), optimize=True)

# medals: the star of the achievements in three metals
star = Image.open(os.path.join(HERE, "assets/codex/achievements/medal_level.png")).convert("RGBA")


def metal(hue, sat, val):
    def change(h):
        gold = (h[..., 0] > 14) & (h[..., 0] < 60)
        h[..., 0] = np.where(gold, hue, h[..., 0])
        h[..., 1] = np.where(gold, h[..., 1] * sat, h[..., 1])
        h[..., 2] = np.where(gold, h[..., 2] * val, h[..., 2])
        return h
    return hsv(star, change)


star.save(os.path.join(OUT, "medal_3.png"), optimize=True)
metal(150, 0.16, 1.02).save(os.path.join(OUT, "medal_2.png"), optimize=True)
metal(15, 0.95, 0.78).save(os.path.join(OUT, "medal_1.png"), optimize=True)

apple = Image.open(os.path.join(HERE, "assets/ui/icons/item/apple.png")).convert("RGBA")
apple.save(os.path.join(OUT, "apple_red.png"), optimize=True)


def green(h):
    red = (h[..., 0] < 24) | (h[..., 0] > 232)
    h[..., 0] = np.where(red, 62, h[..., 0])
    h[..., 1] = np.where(red, h[..., 1] * 0.86, h[..., 1])
    h[..., 2] = np.where(red, h[..., 2] * 0.92, h[..., 2])
    return h


hsv(apple, green).save(os.path.join(OUT, "apple_green.png"), optimize=True)

# the lantern on its pole, before anybody has lit it
pole = Image.open(os.path.join(HERE, "assets/environments/festivals/lantern.png")).convert("RGBA")


def cold(h):
    glow = (h[..., 0] < 45) & (h[..., 1] > 120) & (h[..., 2] > 130)
    h[..., 1] = np.where(glow, h[..., 1] * 0.22, h[..., 1] * 0.9)
    h[..., 0] = np.where(glow, 26, h[..., 0])
    h[..., 2] = np.where(glow, h[..., 2] * 0.62, h[..., 2])
    return h


pole = hsv(pole, cold)
a = np.asarray(pole).astype(float)
bright = a[..., :3].max(-1)
inside = (bright > 150) & (np.arange(a.shape[1]) < 46) & (np.arange(a.shape[0]) > 58)[:, None] & (np.arange(a.shape[0]) < 146)[:, None]
a[..., :3] = np.where(inside[..., None], a[..., :3] * 0.0 + np.array([132, 124, 104]), a[..., :3])
Image.fromarray(a.astype("uint8")).save(os.path.join(HERE, "assets/environments/festivals/lantern_dark.png"), optimize=True)
print({f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in sorted(os.listdir(OUT)) if f.endswith(".png")})
