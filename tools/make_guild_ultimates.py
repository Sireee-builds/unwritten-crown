"""The effects of the guild's ultimates, put together from what PixelLab drew (hero_source/guild/ultimates).

    python3 tools/make_guild_ultimates.py

Writes hero_source/guild/effects/<ultimate>.png, a strip of frames as wide as the number in SIZE says, and cleans the
movements of the eight (hero_source/guild/frames/*/ultimate_*.png) of what still flies about them."""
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


def crownbreaker():
    f = raw("crownbreaker")
    blade, size = f[4], (224, 430)
    at = 430 - 256
    down = [on(size, (fade(blade, .5), 0, at - d + 60), (fade(blade, .25), 0, at - d - 40), (blade, 0, at - d)) if d < 300 else on(size, (blade, 0, at - d)) for d in (330, 230, 110)]
    stand = [on(size, (x, 0, at)) for x in (f[0], f[0], f[1], f[2], f[3], f[4])]
    save("crownbreaker", down + stand + [on(size, (fade(blade, k), 0, at)) for k in (.8, .5, .2)])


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


def great_hunt():
    save("great_hunt", raw("great_hunt")[:5])  # it beats its wings; the game lets it fly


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


def sun_spear():
    f = raw("sun_spear")
    box = f[0].getbbox()
    f = [x.crop((box[0] - 10, box[1] - 2, box[2] + 10, box[3])) for x in f[:5]]
    w, h = f[0].size
    size = (240, 460)
    cx, foot = 120, 430
    leap = Image.open(os.path.join(G, "effects", "leap.png")).convert("RGBA")
    lw = leap.width // 9
    ring = [leap.crop((i * lw, 0, i * lw + lw, leap.height)) for i in range(9)]

    def beam(k, wide):
        yy, xx = np.mgrid[0:size[1], 0:size[0]]
        away = np.abs(xx - cx) / wide
        a = np.zeros((size[1], size[0], 4))
        a[..., 0], a[..., 1], a[..., 2] = 255, np.clip(250 - away * 90, 150, 250), np.clip(215 - away * 190, 40, 215)
        a[..., 3] = 235 * k * np.clip(1.15 - away, 0, 1) ** 1.3 * np.clip(yy / 120, 0, 1) * (yy < foot) * (1 - .25 * np.clip((yy - foot + 60) / 60, 0, 1))
        return Image.fromarray((a // 12 * 12).astype("uint8"))

    out = [on(size, (f[0], cx - w / 2, foot - h - d)) for d in (260, 130, 0)]
    for i, (k, wide) in enumerate(((.95, 26), (1, 40), (1, 36), (.9, 30), (.7, 22), (.45, 14), (.2, 8), (0, 4))):
        o = beam(k, wide)
        r = ring[min(i, 8)]
        o = Image.alpha_composite(o, on(size, (r, cx - r.width / 2, foot - r.height * .62), (fade(f[i % 5], 1 if i < 4 else max(0, 1 - (i - 3) * .3)), cx - w / 2, foot - h)))
        out.append(o)
    save("sun_spear", out)


def thousand_cuts():
    """Drawn here: thin curved cuts, white with a violet edge, from every side."""
    dice, size, out, cuts = random.Random(4), 260, [], []
    big = 3
    for i in range(14):
        if i < 11:
            for _ in range(2 if i < 8 else 3):
                turn = dice.uniform(0, 180)
                cuts.append((i, turn, dice.uniform(-34, 34), dice.uniform(-26, 26), dice.uniform(150, 236), dice.uniform(14, 34)))
        o = Image.new("RGBA", (size * big, size * big))
        for born, turn, dx, dy, long, bend in cuts:
            age = i - born
            if age > 3:
                continue
            thick = (9, 7, 4, 2)[age]
            one = Image.new("RGBA", o.size)
            d = ImageDraw.Draw(one)
            c, n = size * big / 2, 40
            for colour, t in (((112, 52, 196, (230, 200, 130, 70)[age]), thick + 5), ((190, 130, 255, (255, 230, 160, 90)[age]), thick + 2), ((255, 252, 255, (255, 235, 150, 60)[age]), thick - 1)):
                up, low = [], []
                for q in range(n + 1):
                    u = q / n * 2 - 1
                    x, y, half = c + u * long / 2 * big, c + bend * (u * u - .5) * big, t / 2 * big * (1 - u * u) ** .7
                    up.append((x, y - half))
                    low.append((x, y + half))
                d.polygon(up + low[::-1], fill=colour)
            one = one.rotate(turn, Image.BICUBIC, center=(c, c), translate=(dx * big, dy * big))
            o.alpha_composite(one)
        o = o.resize((size, size), Image.LANCZOS)
        d = ImageDraw.Draw(o)
        for _ in range(16 if i < 12 else 5):
            r, w = dice.uniform(30, 122), dice.uniform(0, 6.28)
            x, y = size / 2 + r * np.cos(w), size / 2 + r * np.sin(w)
            d.rectangle((x, y, x + dice.choice((1, 2)), y + dice.choice((1, 2))), fill=dice.choice(((214, 160, 255, 230), (255, 255, 255, 230), (130, 70, 210, 230))))
        out.append(o)
    save("thousand_cuts", out)


def eye_of_the_storm():
    """Corvin's own thunderbolts in a ring, one after the other, under a turning dark sky."""
    s = Image.open(os.path.join(G, "effects", "storm_cloud.png")).convert("RGBA")
    w = s.width // 9
    bolt = [s.crop((i * w, 0, i * w + w, s.height)) for i in range(9)]
    size, many, out = (620, 400), 8, []
    order = (0, 5, 2, 7, 4, 1, 6, 3)
    for t in range(16):
        things = []
        for n in range(many):
            a = 6.2832 * n / many - .35
            j = t - order[n]
            if 0 <= j <= 8:
                things.append((np.sin(a), bolt[j], 310 + np.cos(a) * 205 - w / 2, 305 + np.sin(a) * 78 - s.height))
        out.append(on(size, *[x[1:] for x in sorted(things, key=lambda x: x[0])]))
    save("eye_of_the_storm", out)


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
    for make in (crownbreaker, dawnlight, great_hunt, lions_bastion, sun_spear, thousand_cuts, eye_of_the_storm, the_big_one):
        make()
