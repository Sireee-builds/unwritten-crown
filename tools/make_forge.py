"""The Great Forge of Valedorn, put together from Codex's paintings at their full
sharpness: the smithy with its great arch, and beside it a round furnace tower out of
the castle's wing. The painted fire and smoke are taken out, because fire, smoke and the
hammer move in the game (scripts/world/forge_life.gd).

    python3 tools/make_forge.py

hero_source/forge/city_forge.png and castle_wing.png  ->  assets/environments/kingdom/props/great_forge.png,
assets/environments/kingdom/props/forge_hammer.png
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source", "forge")
OUT = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
W, H = 864, 648  # four pixels to one of the game
AT = (0, H - 608)  # where the smithy lies on the new picture
VILLAGE_RIM = 66
ROOF = (8, 2.0, 1.12)  # red clay


def tiles(im, to, low=205, high=250, least=0.2):
    """The blue slates in another colour; `to`: hue in degrees, how strong, how bright."""
    a = np.asarray(im).astype(np.float32) / 255
    rgb = a[..., :3]
    top, bottom = rgb.max(-1), rgb.min(-1)
    d = np.maximum(top - bottom, 1e-5)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(top == r, (g - b) / d % 6, np.where(top == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    sat = d / np.maximum(top, 1e-5)
    pick = (hue > low) & (hue < high) & (sat > least)
    out = a.copy()
    h6 = to[0] / 60
    s, v = np.clip(sat * to[1], 0, 1), np.clip(top * to[2], 0, 1)
    c = v * s
    x = c * (1 - abs(h6 % 2 - 1))
    m = v - c
    parts = [(c, x, 0 * c), (x, c, 0 * c), (0 * c, c, x), (0 * c, x, c), (x, 0 * c, c), (c, 0 * c, x)][int(h6) % 6]
    for i in range(3):
        out[..., i] = np.where(pick, parts[i] + m, a[..., i])
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")


def smithy():
    a = np.asarray(Image.open(os.path.join(SRC, "city_forge.png")).convert("RGBA")).copy()
    # the smoke above the two chimneys, and what of it stands in their mouths
    for x0, x1, m0, m1 in ((222, 345, 219, 253), (524, 660, 521, 555)):
        a[0:69, x0 - 20:x1] = 0
        a[69:81, x1 - 76:x1] = 0
    for x0 in (203, 505):  # both rims anew, from the left one's own stones
        side = a[69:86, x0:x0 + 16].copy()
        a[69:86, x0 + 65 - 16:x0 + 65] = side[:, ::-1]
        for y in range(69, 84):
            for x in range(x0 + 16, x0 + 49):
                deep = (y - 69) / 15
                a[y, x] = (30 + 40 * deep ** 2, 20 + 12 * deep ** 2, 20, 255) if y > 72 else (118, 112, 114, 255) if y > 70 else (18, 15, 18, 255)
        a[81:84, x0 + 18:x0 + 47] = (232, 110, 34, 255)
        a[83, x0 + 18:x0 + 47] = (150, 58, 24, 255)
    # the painted fire: bricks in the glow of the coals instead
    rng = np.random.default_rng(4)
    for y in range(409, 463):
        for x in range(347, 454):
            r, g, b, _ = a[y, x].astype(int)
            inside = ((x - 400) / 54.0) ** 2 + (max(0, 452 - y) / 42.0) ** 2 < 1
            if not inside or (y > 455 and r < 190):
                continue
            row = (y - 409) // 8
            joint = (y - 409) % 8 == 0 or (x + row % 2 * 9) % 18 == 0
            glow = 0.45 + 0.75 * ((y - 409) / 52.0) ** 1.5 * (1 - 0.35 * abs(x - 400) / 54.0)
            base = np.array((62, 22, 18) if joint else (118, 40, 26))
            a[y, x, :3] = np.clip(base * glow * (1 + 0.1 * (rng.random() - 0.5)), 0, 255)
    return Image.fromarray(a, "RGBA")


def hammer(im):
    """Takes the head of the trip hammer out as a picture of its own."""
    a = np.asarray(im).copy()
    box = (482, 424, 557, 496)
    x0, y0, x1, y1 = box
    head = a[y0:y1, x0:x1].copy()
    keep = np.zeros(head.shape[:2], bool)
    keep[4:43, 1:74] = True  # the block
    keep[43:72, 26:58] = True  # what strikes
    head[~keep] = 0
    # behind it, seen only while it is up: the dark of the smithy
    dark = np.zeros(head.shape[:2], bool)
    dark[23:43, 1:74] = True
    dark[43:72, 26:58] = True
    part = a[y0:y1, x0:x1]
    part[dark] = (40, 27, 24, 255)
    return Image.fromarray(a, "RGBA"), Image.fromarray(head, "RGBA")


def tower():
    """The castle's round tower without its roof: open at the top, a furnace burns in it."""
    wing = Image.open(os.path.join(SRC, "castle_wing.png")).convert("RGBA")
    a = np.asarray(wing.crop((735, 0, 960, 832))).copy()
    v = a[..., :3].astype(int)
    top, low = v.max(-1), v.min(-1)
    light = (top > 96) & (top - low < 34) & (a[..., 3] > 0)
    from scipy.ndimage import binary_dilation, label
    lots, _ = label(light[225:300])
    ring = lots == np.bincount(lots[lots > 0]).argmax()
    ring = binary_dilation(ring, iterations=3)
    keep = np.zeros(a.shape[:2], bool)
    keep[225:300] = ring
    keep[255:] = True
    keep[:, :6] = False
    wall = a[..., 3] > 0
    # what belongs to the wing on the left goes
    for y in range(832):
        edge = 5 if y < 284 else 14 if y < 300 else 31 if y < 330 else 36
        keep[y, :edge] = False
    a[~keep | ~wall] = 0
    return Image.fromarray(a, "RGBA")


def village():
    """Ashbrook's forge without the smoke that was painted over its chimney."""
    at = os.path.join(ROOT, "assets", "environments", "greenfield", "props", "forge.png")
    a = np.asarray(Image.open(os.path.join(SRC, "village_forge.png")).convert("RGBA")).copy()
    a[0:VILLAGE_RIM, 355:480] = 0
    Image.fromarray(a, "RGBA").save(at)


def main():
    body = smithy()
    body, head = hammer(body)
    new = Image.new("RGBA", (W, H))
    t = tower()
    lift = H - 832
    d = ImageDraw.Draw(new)
    cx, cy = W - 225 + 112, 240 + lift  # the opening, seen a little from above
    d.ellipse((cx - 103, cy - 33, cx + 103, cy + 40), fill=(17, 14, 18, 255))
    d.ellipse((cx - 99, cy - 29, cx + 99, cy + 40), fill=(134, 126, 128, 255))
    for i in range(26):  # deeper down the coals light the wall
        f = i / 25
        d.ellipse((cx - 86 + i, cy - 17 + i * 0.8, cx + 86 - i, cy + 40), fill=(int(24 + 226 * f ** 1.5), int(15 + 110 * f ** 1.8), int(16 + 26 * f), 255))
    joints = Image.new("RGBA", (W, H))  # the stones of the far rim
    j = ImageDraw.Draw(joints)
    for q in range(-5, 6):
        x = cx + q * 19 + 5
        j.line((x, cy - 33, x + q * 0.6, cy), fill=(70, 64, 70, 255), width=2)
        j.line((x + 2, cy - 33, x + 2 + q * 0.6, cy), fill=(164, 156, 156, 255), width=1)
    far = Image.new("L", (W, H))
    m = ImageDraw.Draw(far)
    m.ellipse((cx - 99, cy - 29, cx + 99, cy + 40), fill=255)
    m.ellipse((cx - 88, cy - 19, cx + 88, cy + 40), fill=0)
    new.paste(joints, (0, 0), Image.composite(joints.split()[3], Image.new("L", (W, H)), far))
    new.alpha_composite(t, (W - 225, 0), (0, -lift, 225, 832))
    rim = Image.new("RGBA", (W, H))  # stands in front of the beacon's fire
    rim.alpha_composite(t, (W - 225, 0), (0, -lift, 225, 832))
    rim.crop((W - 225, cy - 16, W, cy + 16)).save(os.path.join(OUT, "forge_rim.png"))
    print("rim at", W - 225, cy - 16, "beacon", cx, cy)
    # a shadow of the smithy on the tower
    shade = Image.new("RGBA", (W, H))
    shade.paste((8, 6, 12, 150), AT, body.split()[3].point(lambda q: 150 if q > 120 else 0))
    shade = shade.filter(ImageFilter.GaussianBlur(6))
    s = np.asarray(shade).copy()
    s[..., 3] = np.minimum(s[..., 3], np.asarray(new)[..., 3])
    new.alpha_composite(Image.fromarray(s, "RGBA"))
    new.alpha_composite(tiles(body, ROOF), AT)
    new.save(os.path.join(OUT, "great_forge.png"))
    head.save(os.path.join(OUT, "forge_hammer.png"))
    village()
    print("forge", new.size, "hammer", head.size)


if __name__ == "__main__":
    main()
