"""The effects of the guild's ultimates, put together from what PixelLab drew (hero_source/guild/ultimates).

    python3 tools/make_guild_ultimates.py

Writes hero_source/guild/effects/<ultimate>.png. The others are made by tools/polish_guild.py and tools/polish_guild_2.py."""
import os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

G = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "hero_source", "guild")
RAW = os.path.join(G, "ultimates")


def raw(name):
    s = Image.open(os.path.join(RAW, name + ".png")).convert("RGBA")
    w = s.width // 9
    return [s.crop((i * w, 0, i * w + w, s.height)) for i in range(9)]


def fade(im, k):
    a = np.asarray(im).copy()
    a[..., 3] = (a[..., 3] * k).astype("uint8")
    return Image.fromarray(a)


def on(size, *things):
    o = Image.new("RGBA", size)
    for im, x, y in things:
        layer = Image.new("RGBA", size)
        layer.paste(im, (int(x), int(y)))
        o.alpha_composite(layer)
    return o


def save(name, frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    s.save(os.path.join(G, "effects", name + ".png"), optimize=True)
    print("%-18s %d frames of %d x %d" % (name, len(frames), w, h))


def dawnlight():
    f = raw("dawnlight")
    f[5] = f[4]
    out = []
    for i, k in enumerate((.35, .7, 1, 1, 1, 1, 1, 1, 1, 1, .7, .35)):
        a = np.asarray(f[i % 8]).astype(float)
        h, w = a.shape[:2]
        light = np.clip((a[..., :3].max(2) - 112) / 118, 0, 1)  # the dark behind the rays goes
        yy, xx = np.mgrid[0:h, 0:w]
        soft = np.clip(yy / 90, 0, 1) * np.clip(np.minimum(xx, w - 1 - xx) / 14, 0, 1)
        a[..., 3] = 255 * light * soft * k * .85
        out.append(Image.fromarray(a.astype("uint8")))
    save("dawnlight", out)


def lions_bastion():
    """A dome of golden light, wide enough for four, drawn here; the lion on it comes from the drawing."""
    lion = raw("lions_bastion")[0].crop((92, 58, 164, 142))
    l = np.asarray(lion).copy()
    d = np.hypot((np.arange(l.shape[1]) - 36) / 36, 0)[None, :] * 0
    lum = l[..., :3].max(2).astype(int)
    seen = Image.new("L", lion.size)
    ImageDraw.Draw(seen).polygon([(11, 15), (36, 9), (61, 15), (63, 46), (54, 64), (36, 78), (18, 64), (9, 46)], fill=255)
    l[..., 3] = np.minimum(np.asarray(seen.filter(ImageFilter.GaussianBlur(1))), 255) * np.clip(lum / 200, .35, 1) + d
    lion = Image.fromarray(l.astype("uint8")).resize((98, 114), Image.LANCZOS)
    w, h, foot, rx, ry = 600, 420, 372, 268, 340
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    x, y = (xx - w / 2) / rx, (yy - foot) / ry
    r = np.sqrt(x * x + y * y)
    under = np.sqrt(x * x + ((yy - foot) / 40) ** 2)
    inside = ((r <= 1) & (yy <= foot)) | ((under <= 1) & (yy > foot))
    edge = np.where(yy <= foot, r, under)
    out = []
    for i, k in enumerate((.3, .75, 1, 1, 1, 1, 1, 1, 1, 1, .65, .3)):
        pulse = .5 + .5 * np.sin(i / 12 * 2 * np.pi * 2)
        a = .10 + .42 * np.clip(edge, 0, 1) ** 5 + .05 * pulse
        sweep = np.exp(-(((xx * .8 + yy * .5) - (-60 + i * 62)) / 26) ** 2) * .34
        web = np.zeros((h, w))
        for n in range(-6, 7):  # fine lines run over the glass like the lines of a globe
            line = np.sin(n * .26) * np.sqrt(np.clip(1 - y * y, 0, 1))
            web = np.maximum(web, np.exp(-((x - line) * rx / 1.3) ** 2))
        for n in range(1, 6):
            web = np.maximum(web, np.exp(-((yy - (foot - ry * np.sin(n * .26) + 34 * np.sqrt(np.clip(1 - x * x, 0, 1)) * np.cos(n * .26))) / 1.2) ** 2))
        a = (a + sweep + web * .16) * inside
        rim = np.exp(-((np.where(yy <= foot, r, 9) - .992) * 300 / 4.5) ** 2) + .8 * np.exp(-((under - 1) * 40 / 3) ** 2 * (1 + 2 * (yy < foot)))
        halo = np.exp(-np.clip(np.where(yy <= foot, r, under) - 1, 0, 9) * 26) * .22 * ~inside
        white = np.clip(rim * .75 + sweep * 1.3, 0, 1)
        rgb = np.stack([255 * np.ones((h, w)), 205 + 45 * white, 92 + 140 * white], 2)
        full = np.dstack([rgb, np.clip(a + rim * .85 + halo, 0, .95) * 255 * k])
        im = Image.fromarray(full.astype("uint8"))
        out.append(on((w, h), (im, 0, 0), (fade(lion, k * (.7 + .3 * pulse)), w / 2 - 49, 42)))
    save("lions_bastion", out)


def the_big_one():
    f = raw("the_big_one")
    big = [x.resize((int(x.width * 1.5), int(x.height * 1.5)), Image.NEAREST) for x in f]
    burst = Image.open(os.path.join(os.path.dirname(os.path.dirname(G)), "hero_source", "contests", "burst.png")).convert("RGBA")
    burst = [burst.crop((i * 256, 0, i * 256 + 256, 256)) for i in range(9)]  # the firework of the festival
    size, dice, out = (460, 460), random.Random(2), []
    stars = [(110, 120, (255, 96, 160), 2, .62), (345, 105, (70, 226, 200), 3, .7), (228, 78, (176, 120, 255), 4, .85), (70, 215, (120, 230, 90), 5, .5), (392, 220, (255, 170, 60), 5, .52)]
    for t in range(13):
        things = []
        for x, y, c, born, s in stars:
            j = t - born
            if 0 <= j <= 6:
                b = burst[(0, 1, 2, 3, 4, 6, 7)[j]]
                grey = np.asarray(b.convert("L")).astype(float) / 255
                a = np.zeros((*grey.shape, 4))
                for q in range(3):
                    a[..., q] = np.clip(c[q] * (.45 + grey * .9) + 90 * grey ** 4, 0, 255)
                a[..., 3] = np.asarray(b)[..., 3] * (1, 1, 1, 1, .9, .7, .4)[j]
                r = int(256 * s)
                things.append((Image.fromarray(a.astype("uint8")).resize((r, r), Image.LANCZOS), x - r / 2, y - r / 2 + j * 3))
        if t < 9:
            g = big[t]
            things.append((g, 230 - g.width / 2, 455 - g.height))
        out.append(on(size, *things))
    save("the_big_one", out)


if __name__ == "__main__":
    for make in (dawnlight, lions_bastion, the_big_one):
        make()
