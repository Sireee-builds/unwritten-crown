"""The wheat of all fields, built from the painted sheaf props/wheat_clump.png.

    python3 tools/make_wheat.py

assets/environments/greenfield/props/wheat_rows.png   seven rows of standing wheat, one above the other
                                                      (4 pixels to a game pixel), for scripts/world/wheat_fields.gd
assets/codex/ground/wheat_floor.png                   what lies between the stalks: dark earth, straw and shade
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROPS = os.path.join(ROOT, "assets", "environments", "greenfield", "props")
PX = 4
LONG = (272, 272, 272, 224, 224, 160, 160)  # game pixels from end to end; every row has whole sheaves at its ends
EDGE, TALL = 10, 42  # free space beside a row, so that it can sway; how high a row's picture is


def shade(im, light, warm):
    a = np.asarray(im, np.float32).copy()
    a[..., 0] *= light * warm
    a[..., 1] *= light
    a[..., 2] *= light / warm
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def ears(clump, rng):
    """The sheaf with some of its stalks moved: a new sheaf every time."""
    w, h = clump.size
    im = clump.transpose(Image.FLIP_LEFT_RIGHT) if rng.random() < 0.5 else clump
    lean = rng.uniform(-0.16, 0.16)
    k = rng.uniform(1.12, 1.34)
    im = im.transform((w + 40, h), Image.AFFINE, (1, lean, -20 - lean * h, 0, 1, 0), Image.BICUBIC)
    im = im.resize((round(im.width * rng.uniform(0.9, 1.08) * k), round(h * k)), Image.LANCZOS)
    return shade(im, rng.uniform(0.84, 1.06), rng.uniform(0.97, 1.05))


def rows():
    clump = Image.open(os.path.join(PROPS, "wheat_clump.png")).convert("RGBA")
    a = np.asarray(clump).copy()
    a[a[..., 3] < 90] = 0  # specks left over from cutting it out
    clump = Image.fromarray(a, "RGBA")
    wide, high = (max(LONG) + 2 * EDGE) * PX, TALL * PX
    sheet = Image.new("RGBA", (wide, high * len(LONG)))
    for r, long in enumerate(LONG):
        rng = random.Random(40 + r)
        row = Image.new("RGBA", (wide, high))
        for back in (True, False):
            n = round(long / (13 if back else 15))
            xs = [EDGE * PX + (i + 0.5) * long * PX / n + rng.uniform(-9, 9) for i in range(n)]
            rng.shuffle(xs)
            for x in xs:
                im = ears(clump, rng)
                if back:
                    im = ImageEnhance.Brightness(im).enhance(0.62)
                y = high - im.height - (rng.randint(6, 13) if back else rng.randint(0, 6))
                left = round(min(max(x - im.width / 2, 8), (long + 2 * EDGE) * PX - 8 - im.width))
                part = Image.new("RGBA", (wide, high))
                part.paste(im, (left, max(0, y)))
                row = Image.alpha_composite(row, part)
        b = np.asarray(row, np.float32).copy()  # darker towards the ground
        b[..., :3] *= np.interp(np.arange(high), (0, high * 0.45, high), (1.06, 1.0, 0.42))[:, None, None]
        sheet.paste(Image.fromarray(np.clip(b, 0, 255).astype(np.uint8), "RGBA"), (0, r * high))
    sheet.save(os.path.join(PROPS, "wheat_rows.png"))
    return sheet


def floor():
    soil = Image.open(os.path.join(ROOT, "assets", "codex", "ground", "camp_dirt.png")).convert("RGB")
    im = ImageEnhance.Brightness(ImageEnhance.Color(soil).enhance(0.8)).enhance(0.62)
    size = im.width
    draw = ImageDraw.Draw(im)
    rng = random.Random(3)
    for _ in range(1500):
        x, y, far = rng.randrange(size), rng.randrange(size), rng.randint(14, 46)
        lean = rng.uniform(-0.5, 0.5)
        k = rng.uniform(0.45, 0.95)
        c = tuple(round(v * k) for v in (176, 134, 70))
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                draw.line((x + dx, y + dy, x + dx + far * lean, y + dy + far * 0.7), fill=c, width=4)
    im.filter(ImageFilter.GaussianBlur(0.6)).save(os.path.join(ROOT, "assets", "codex", "ground", "wheat_floor.png"))


if __name__ == "__main__":
    print(rows().size)
    floor()
