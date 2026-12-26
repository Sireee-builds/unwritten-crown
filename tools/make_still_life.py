"""Cuts what moves on things that used to stand still: sails, water wheel, candle
flame, stew, glasses. Sources: hero_source/still_life. Used by scripts/world/still_life.gd.

Run:  python3 tools/make_still_life.py   (then import, tools/set_import.py, import)
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source/still_life/")
GREEN = os.path.join(ROOT, "assets/environments/greenfield/props/")
KING = os.path.join(ROOT, "assets/environments/kingdom/props/")
FURN = os.path.join(ROOT, "assets/codex/furniture/")
FX = os.path.join(ROOT, "assets/fx/")


def src(name):
    return Image.open(SRC + name + ".png").convert("RGBA")


def cut(im, draw):
    mask = Image.new("L", im.size, 0)
    draw(ImageDraw.Draw(mask))
    out = im.copy()
    out.putalpha(Image.fromarray(np.minimum(np.array(mask), np.array(im)[..., 3])))
    return out


def windmill():
    old = src("windmill_before")
    hub = (317, 306)
    big = Image.new("RGBA", (1300, 1300))
    big.paste(old, (650 - hub[0], 650 - hub[1]))
    r = big.rotate(45, Image.BICUBIC).crop((250, 250, 1050, 1050))  # the hub is at 400, 400
    blade = cut(r, lambda d: (d.rectangle((353, 0, 397, 295), fill=255), d.rectangle((420, 0, 473, 301), fill=255), d.rectangle((397, 0, 420, 400), fill=255)))
    sails = Image.new("RGBA", r.size)
    for i in range(4):
        sails.alpha_composite(blade.rotate(-90 * i, center=(400, 400)))
    sails.alpha_composite(cut(r, lambda d: d.ellipse((378, 378, 422, 422), fill=255)))
    sails.save(GREEN + "windmill_sails.png")
    body = old.copy()
    body.paste(Image.new("RGBA", (640, 632)), (0, 0))
    body.paste(src("mill_0").resize((512, 512), Image.NEAREST), (64, 120))
    body.save(GREEN + "windmill.png")


def watermill():
    old = src("watermill_before")
    box = (416, 384)
    wall = np.array(src("wm_0"))
    wall[..., :3] = (wall[..., :3] * np.array([0.40, 0.38, 0.42])).astype(np.uint8)  # in the shade of the wheel
    wall[wall[..., 3] < 128] = (26, 21, 24, 255)
    wall = Image.fromarray(wall)
    mask = Image.new("L", old.size, 0)
    d = ImageDraw.Draw(mask)
    hub = (box[0] + 121, box[1] + 128)
    d.ellipse((hub[0] - 127, hub[1] - 130, hub[0] + 127, hub[1] + 128), fill=255)
    layer = Image.new("RGBA", old.size)
    layer.paste(wall, box)
    a = np.array(old)[..., 3]
    new = Image.composite(layer, old, Image.fromarray(np.minimum(np.array(mask), a)))
    new.save(KING + "watermill.png")
    cut(old, lambda d: d.polygon([(hub[0] + x, hub[1] + y) for x, y in ((-13, -2), (13, -2), (15, 36), (24, 38), (24, 74), (34, 78), (34, 127), (-34, 127), (-34, 78), (-24, 74), (-24, 38), (-15, 36))], fill=255)
        or d.ellipse((hub[0] - 22, hub[1] - 22, hub[0] + 22, hub[1] + 22), fill=255)).save(KING + "watermill_post.png")
    src("wheel_0").save(KING + "watermill_wheel.png")


def candles():
    cells = []
    for n in range(8):  # the ninth is the first again
        f = np.array(src("candle_%d" % n))
        rgb = f[..., :3].astype(int)
        f[16:, :, 3] = 0
        glow = (rgb[..., 0] - rgb[..., 2] > 22) | (rgb.sum(-1) < 190)
        f[..., 3] = np.where(glow, f[..., 3], 0)
        f[..., :3] = np.clip(rgb * np.array([1.35, 1.35, 1.15]), 0, 255)
        cells.append(Image.fromarray(f).crop((16, 0, 48, 16)))
    strip = Image.new("RGBA", (32 * 8, 16))
    for i, c in enumerate(cells):
        strip.paste(c, (32 * i, 0))
    strip.save(FX + "candle_flame.png")
    r, g, b, a = strip.split()
    Image.merge("RGBA", (b.point(lambda v: v // 2), g, r, a)).save(FX + "candle_flame_blue.png")
    stand = np.array(src("candle_stand_before"))  # the painted flames go
    top = stand[:15]
    glow = (top[..., 0].astype(int) - top[..., 2] > 22) | (top[..., :3].astype(int).sum(-1) < 190)
    top[glow] = 0
    Image.fromarray(stand).save(FURN + "candle_stand.png")
    altar = np.array(src("chapel_altar_before"))
    for x, y in ((77, 18), (305, 18), (42, 82), (342, 83)):
        altar[max(0, y - 22):y, x - 10:x + 11] = 0
    Image.fromarray(altar).save(FURN + "chapel_altar.png")


def strips():
    for name, out in (("stew", "stew"), ("al", "alchemy")):
        first = src(name + "_0")
        strip = Image.new("RGBA", (first.width * 8, first.height))
        for i in range(8):
            strip.paste(src("%s_%d" % (name, i)), (first.width * i, 0))
        strip.save(FX + out + "_boil.png")
    src("pot_0").save(FURN + "cooking_pot.png")


if __name__ == "__main__":
    windmill()
    watermill()
    candles()
    strips()
