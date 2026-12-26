"""The guild's polished effects, drawn here with light: Halla's flurry, Garrick's cleave and Crownbreaker, Torren's shield
wall, Nyra's Thousand Cuts and Kestrel's arrow.

    python3 tools/polish_guild.py [name ...]

Writes hero_source/guild/effects/<name>.png, strips that play at 15 pictures a second. How long each picture of the body
stays is in hero_source/guild/timing.json, so that blade and light meet."""
import os, random, sys
import numpy as np
from PIL import Image, ImageFilter

G = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "hero_source", "guild")


class Light:
    """A picture made of light: every layer lies over the one before."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.y, self.x = np.mgrid[0:h, 0:w].astype(np.float32)
        self.rgb = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)

    def over(self, colour, a):
        a = np.clip(a, 0, 1)
        self.rgb[...] = self.rgb * (1 - a[..., None]) + np.asarray(colour, np.float32) * a[..., None]
        self.a[...] = self.a * (1 - a) + a

    def part(self, x0, y0, x1, y1):
        """a window into the same picture, so that small things are quick to draw; None if it lies outside"""
        x0, y0, x1, y1 = max(0, int(x0)), max(0, int(y0)), min(self.w, int(x1) + 1), min(self.h, int(y1) + 1)
        if x0 >= x1 or y0 >= y1:
            return None
        o = Light.__new__(Light)
        at = np.s_[y0:y1, x0:x1]
        o.w, o.h, o.x, o.y, o.rgb, o.a = x1 - x0, y1 - y0, self.x[at], self.y[at], self.rgb[at], self.a[at]
        return o

    def glow(self, core, wide, edge, mid, k=1.0):
        """core and wide: how bright the heart and the shine around it are at every point"""
        core, wide = np.clip(core, 0, 1)[..., None], np.clip(wide, 0, 1)[..., None]
        c = np.asarray(edge, np.float32) * (1 - wide) + np.asarray(mid, np.float32) * wide
        c = c * (1 - core) + np.array([255, 253, 244], np.float32) * core
        self.over(c, np.maximum(core, wide * .8)[..., 0] * k)

    def picture(self, im, x, y, k=1.0):
        o = Image.new("RGBA", (self.w, self.h))
        o.paste(im, (int(round(x)), int(round(y))))
        a = np.asarray(o).astype(np.float32)
        self.over(a[..., :3], a[..., 3] / 255 * k)

    def done(self):
        rgb = self.rgb / np.maximum(self.a, 1e-4)[..., None]
        a = np.round(self.a * 16) / 16  # few steps, as in the painted effects
        return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a * 255]).astype("uint8"))


def strip(name):
    s = Image.open(os.path.join(G, name + ".png")).convert("RGBA")
    return s


def cells(name, many=0, wide=256):
    s = strip(name)
    w = s.width // many if many else wide
    return [s.crop((i * w, 0, i * w + w, s.height)) for i in range(s.width // w)]


def save(name, frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    a = np.asarray(s)[..., 3]
    assert not (a[0].any() or a[-1].any()), name + " is cut off at the top or at the foot"
    s.save(os.path.join(G, "effects", name + ".png"), optimize=True)
    print("%-20s %2d pictures of %d x %d" % (name, len(frames), w, h))


def ease(u):
    return 1 - (1 - np.clip(u, 0, 1)) ** 3


def spark(l, x, y, r, edge, mid, k=1.0):
    """a star with four points"""
    dx, dy = np.abs(l.x - x), np.abs(l.y - y)
    s = np.exp(-dx / r * 2.2 - dy / 1.6) + np.exp(-dy / r * 2.6 - dx / 1.6)
    l.glow(s * 1.3, s * 2 + np.exp(-(dx ** 2 + dy ** 2) / (r * .5) ** 2) * .7, edge, mid, k)


def motes(l, things, edge, mid):
    for x, y, r, k in things:
        q = l.part(x - r * 6, y - r * 6, x + r * 6, y + r * 6)
        if q:
            d = (q.x - x) ** 2 + (q.y - y) ** 2
            q.glow(np.exp(-d / r ** 2), np.exp(-d / (r * 2.4) ** 2), edge, mid, k)


def stab(l, x0, y0, x1, y1, thick, edge, mid, k=1.0):
    """the trace of one thrust: thin behind, full and sharp in front"""
    dx, dy = x1 - x0, y1 - y0
    long = np.hypot(dx, dy)
    u = ((l.x - x0) * dx + (l.y - y0) * dy) / long ** 2
    v = ((l.y - y0) * dx - (l.x - x0) * dy) / long
    c = np.clip(u, 0, 1)
    half = thick * c ** 1.1 * np.clip((1 - c) * 6, 0, 1) ** .7 + .3
    on = (u > 0) & (u < 1)
    l.glow(np.exp(-(v / half) ** 2 * 2.2) * on * np.clip(c * 1.6, 0, 1), np.exp(-(v / (half * 2.1 + 2)) ** 2) * on * np.clip(c * 1.3, 0, 1), edge, mid, k)


def cut(l, cx, cy, turn, long, bend, thick, edge, mid, k=1.0, till=1.0):
    """a curved cut of a blade; till: how far it has come"""
    a = np.radians(turn)
    x, y = l.x - cx, l.y - cy
    u, v = (x * np.cos(a) + y * np.sin(a)) / (long / 2), -x * np.sin(a) + y * np.cos(a)
    c = np.clip(u, -1, 1)
    v = v - bend * (c * c - .5)
    half = thick * (1 - c * c) ** .8 + .25
    on = (np.abs(u) < 1) * np.clip((till * 2 - 1 - u) * 5, 0, 1) if till < 1 else np.abs(u) < 1
    l.glow(np.exp(-(v / half) ** 2 * 1.8) * on, np.exp(-(v / (half * 2.2 + 2.5)) ** 2) * on * (1 - c * c) ** .4, edge, mid, k)


def ring(l, cx, cy, rx, ry, thick, edge, mid, k=1.0):
    r = np.hypot((l.x - cx) / rx, (l.y - cy) / ry)
    d = (r - 1) * np.sqrt(((l.x - cx) / np.maximum(r, .01)) ** 2 + ((l.y - cy) / np.maximum(r, .01)) ** 2)
    l.glow(np.exp(-(d / thick) ** 2 * 2), np.exp(-(d / (thick * 2.6 + 1)) ** 2) * .8, edge, mid, k)


GOLD, AMBER, EMBER = (255, 214, 96), (255, 150, 40), (196, 52, 28)
VIOLET, DEEP = (186, 118, 255), (84, 34, 160)


def flurry():
    """Six thrusts, each with its own streak and its star; the last one is the strongest. It points to the right."""
    dice, out = random.Random(7), []
    # when, up or down at the tip, where it begins, how strong
    hits = [(2, -10, 4, .8), (5, 13, -5, .85), (8, -20, 6, .9), (11, 8, -3, .95), (14, 0, 0, 1.5)]
    for t in range(20):
        l = Light(420, 220)
        for when, dy, y0, k in hits:
            age = t - when
            if not 0 <= age <= 4:
                continue
            fade = (1, .85, .5, .25, .08)[age]
            tip = 300 + (54 if k > 1 else 0) + age * 6
            stab(l, 26 + age * 34, 110 + y0, tip, 110 + dy, 13 * k * (1, .8, .55, .4, .3)[age], EMBER, GOLD, fade)
            for side in (-1, 1):  # two thin ones beside it
                stab(l, 90 + age * 40, 110 + y0 + side * 13 * k, tip - 34, 110 + dy + side * 15 * k, 2.6 * k, EMBER, AMBER, fade * .55)
            if age < 3:
                spark(l, tip - 4, 110 + dy, (30, 22, 12)[age] * k, AMBER, GOLD, fade)
            if k > 1:  # the air bursts open around the last one
                ring(l, tip - 60 + age * 9, 110, 9 + age * 5, 34 + age * 15, 3.2 - age * .5, EMBER, GOLD, fade * .9)
            rnd = random.Random(when)
            motes(l, [(tip - 8 + rnd.uniform(4, 13) * (age + 1) * k, 110 + dy + rnd.uniform(-9, 9) * (age + 1) * k, rnd.uniform(.9, 1.9), fade) for _ in range(9)], AMBER, GOLD)
        out.append(l.done())
    save("flurry", out)


def cleave():
    """One and a half turns of the blade. What is behind him and what is before him are two strips."""
    before, behind = [], []
    w, h, cx, cy, rx, ry = 460, 260, 230, 130, 180, 64
    for t in range(18):
        one = [Light(w, h), Light(w, h)]
        u = np.clip((t - 1) / 8, 0, 1)
        gone = np.clip((t - 9) / 6, 0, 1)
        head = 3 * np.pi * (u * u * (3 - 2 * u) * .6 + u * .4)
        for l, front in zip(one, (True, False)):
            x, y = (l.x - cx) / rx, (l.y - cy) / ry
            r = np.hypot(x, y)
            a = (np.pi - np.arctan2(y, x)) % (2 * np.pi)  # begins in the west and goes round by the front
            side = (y >= 0) if front else (y < 0)
            for n in range(2):
                way = a + 2 * np.pi * n
                back = head - way  # how long ago the blade was here, in turns of the arm
                on = (back >= 0) & (way <= 3 * np.pi) & side
                k = np.clip(1 - back / 3.6, 0, 1) * (t >= 1) * (1 - gone) ** 1.3
                # thick near the blade, thin at the end; many fine lines like brushed steel
                band = .08 + .38 * k
                d = (1.0 - r) / band
                body = np.where(d < 0, np.exp(-(d * 3.4) ** 2), np.exp(-(d * .85) ** 2)) * on
                lines = .74 + .26 * np.sin(r * 150 + 2 * np.sin(way * 1.5))
                core = np.exp(-(d * 2.3) ** 2) * on * k ** .8
                l.glow(core * 1.05, body * lines * k, EMBER, AMBER, np.where(k > 0, .3 + .7 * k, 0) * (1 - gone))
            if 1 <= t <= 10:
                hx, hy = cx - np.cos(head) * rx * .99, cy + np.sin(head) * ry * .99
                if (hy >= cy) == front:
                    spark(l, hx, hy, 34 * (1 - gone), AMBER, GOLD)
            rnd = random.Random(5)
            for n in range(46):  # sparks leave the edge where the blade has been
                born, out_, up = rnd.uniform(0, 3 * np.pi), rnd.uniform(10, 46), rnd.uniform(-16, 8)
                age = (head - born) * .5 + gone * 5
                if head < born or age > 3.4 or (np.sin(born) >= 0) != front:
                    continue
                q = 1 + out_ / 176 * ease(age / 3)
                motes(l, [(cx - np.cos(born) * rx * q, cy + np.sin(born) * ry * q + up * age * .5, 1.5, 1 - age / 3.4)], EMBER, GOLD)
        # dust on the ground runs outwards when the turn is over
        before.append(one[0].done())
        behind.append(one[1].done())
    save("cleave", before)
    save("cleave_behind", behind)


def shield_wall():
    """Three great shields of light, side by side: `shield_wall` stands to his right, `shield_wall_front` before him."""
    art = cells("effects/shield_wall_drawn", 9)
    box = art[0].getbbox()
    art = [a.crop(box) for a in art]
    h0 = 232
    wide = int(art[0].width * h0 / art[0].height)

    def shield(i, k, high, narrow=1.0, light=0.0):
        a = art[i % 9].resize((max(2, int(wide * high * narrow)), int(h0 * high)), Image.LANCZOS)
        q = np.asarray(a).astype(np.float32).copy()
        lum = q[..., :3].max(2)
        see = np.clip(.52 + (lum - 150) / 260, .46, .95)  # the blue is glass, the rim and the lion are bright
        q[..., :3] = q[..., :3] * (1 - light) + 255 * light
        q[..., 3] *= see * k
        return Image.fromarray(np.clip(q, 0, 255).astype("uint8"))

    for name, size, spots, narrow in (("shield_wall", (360, 560), ((-42, -106), (0, -8), (42, 90)), .78), ("shield_wall_front", (620, 360), ((-150, -10), (150, -10), (0, 12)), 1.0)):
        out = []
        for t in range(24):
            l = Light(*size)
            foot = size[1] - (150 if narrow < 1 else 60)
            gone = np.clip((t - 19) / 4, 0, 1)
            # a line of light on the ground that carries the wall
            for sx, sy in spots:
                r = ((l.x - size[0] / 2 - sx) / (wide * .62)) ** 2 + ((l.y - foot - sy) / 15) ** 2
                l.over((70, 190, 255), np.exp(-r * 1.4) * .55 * ease(t / 4) * (1 - gone))
            order = sorted(range(3), key=lambda n: spots[n][1])
            for n in order:
                sx, sy = spots[n]
                start = {0: 2, 1: 0, 2: 2}[n] if narrow < 1 else {0: 2, 1: 2, 2: 0}[n]
                u = (t - start) / 3
                if u < 0:
                    continue
                high = .55 + .45 * ease(u) + .07 * np.exp(-((u - 1) * 2.2) ** 2)
                im = shield(max(0, t - start - 3) // 2 + n, ease(u) * (1 - gone), high, narrow, .75 * max(0, 1 - u) + .2 * (t in (12, 13)))
                x, y = size[0] / 2 + sx - im.width / 2, foot + sy - im.height + 6 - gone * 12
                halo = Image.new("RGBA", size)
                halo.paste(im, (int(x), int(y)))
                q = np.asarray(halo.getchannel("A").filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255
                l.over((92, 206, 255), q * .5)
                l.picture(im, x, y)
            out.append(l.done())
        save(name, out)


def crown(l, cx, cy, s, k):
    """a crown of light, seen a little from above"""
    a = np.arctan2((l.y - cy) / .34, l.x - cx)
    r = np.hypot(l.x - cx, (l.y - cy) / .34) / s
    band = np.exp(-((r - 1) * s / 4.5) ** 2 * (.34 + .66 * np.abs(np.cos(a))) ** 2)
    l.glow(band * .7, band, AMBER, GOLD, k)
    for n in range(7):
        w = 2 * np.pi * n / 7 + .22
        x, y = cx + np.cos(w) * s, cy + np.sin(w) * s * .34
        high = s * (.86 if n % 2 == 0 else .62)
        u = np.clip((y - l.y) / high, 0, 1)
        half = s * .2 * (1 - u) + .8
        on = (l.y <= y + 2) & (l.y > y - high)
        d = np.abs(l.x - x) / half
        l.glow(np.exp(-((d - .85) * 3.2) ** 2) * on * .9, (d < 1.1) * on * .62, AMBER, GOLD, k * (.95 if y >= cy else .6))
        motes(l, [(x, y - high - 2, 3.0, k)], AMBER, GOLD)


def cracks(seed, many, reach):
    rnd, o = random.Random(seed), []
    for n in range(many):
        a = 2 * np.pi * (n + rnd.uniform(-.25, .25)) / many
        p, line, far = (0.0, 0.0), [(0.0, 0.0)], rnd.uniform(.6, 1) * reach
        steps = 6
        for i in range(steps):
            a2 = a + rnd.uniform(-.5, .5)
            p = (p[0] + np.cos(a2) * far / steps, p[1] + np.sin(a2) * far / steps * .36)
            line.append(p)
            if i == 2:
                b = a + rnd.choice((-.8, .8))
                o.append([p, (p[0] + np.cos(b) * far * .3, p[1] + np.sin(b) * far * .3 * .36)])
        o.append(line)
    return o


def crownbreaker():
    """A crown of light hangs in the air, a great sword falls through it and breaks it. The foot is 90 above the lower edge."""
    drawn = Image.open(os.path.join(G, "ultimates", "crownbreaker.png")).convert("RGBA")
    blade = drawn.crop((4 * 224, 0, 5 * 224, 256))
    blade = blade.crop(blade.getbbox())
    blade = blade.resize((int(blade.width * 1.35), int(blade.height * 1.35)), Image.LANCZOS)
    w, h = 480, 600
    cx, foot, hang = 240, 510, 250
    lines = cracks(3, 11, 190)
    land, out = 9, []
    rnd = random.Random(11)
    shards = [(rnd.uniform(0, 6.28), rnd.uniform(5, 15), rnd.uniform(-9, 2), rnd.uniform(5, 11), rnd.uniform(0, 180)) for _ in range(22)]
    stones = [(rnd.choice((-1, 1)) * rnd.uniform(4, 17), rnd.uniform(-17, -7), rnd.uniform(2.4, 5)) for _ in range(18)]
    glims = [(rnd.uniform(-46, 46), rnd.uniform(-190, 0), rnd.uniform(1.2, 2.4), rnd.uniform(0, 5)) for _ in range(34)]
    for t in range(32):
        l = Light(w, h)
        after = t - land
        gone = np.clip((t - 25) / 6, 0, 1)
        # 1. the sign on the ground
        k = ease(t / 5) * (1 - np.clip(after / 7, 0, 1))
        if k > 0:
            turn = t * .12
            ring(l, cx, foot, 128 * ease(t / 4 + .3), 45 * ease(t / 4 + .3), 2.6, EMBER, GOLD, k)
            ring(l, cx, foot, 92, 32, 1.6, EMBER, AMBER, k * ease((t - 1) / 4))
            for n in range(12):
                a = 2 * np.pi * n / 12 + turn
                motes(l, [(cx + np.cos(a) * 110, foot + np.sin(a) * 38.5, 2.6 if n % 3 else 4.2, k * ease((t - 2) / 3))], EMBER, GOLD)
        # 2. what the blow leaves in the ground
        if after >= 0:
            reach = ease((after + 1) / 3)
            heat = (1 - gone) * (.72 + .28 * np.cos(after * .9))
            for line in lines:
                for (x0, y0), (x1, y1) in zip(line, line[1:]):
                    if np.hypot(x0, y0 / .36) > reach * 200:
                        continue
                    dx, dy = x1 - x0, y1 - y0
                    q = l.part(cx + min(x0, x1) - 16, foot + min(y0, y1) - 16, cx + max(x0, x1) + 16, foot + max(y0, y1) + 16)
                    if not q:
                        continue
                    u = np.clip(((q.x - cx - x0) * dx + (q.y - foot - y0) * dy) / (dx * dx + dy * dy), 0, 1)
                    d = np.hypot(q.x - cx - x0 - u * dx, q.y - foot - y0 - u * dy)
                    thick = 2.7 * (1 - np.hypot(x0, y0 / .36) / 230)
                    q.over((58, 22, 14), np.exp(-(d / (thick + 2.4)) ** 2) * .8 * (1 - gone))
                    q.glow(np.exp(-(d / thick) ** 2 * 1.6) * heat, np.exp(-(d / (thick * 2.1)) ** 2) * heat, EMBER, AMBER, heat)
            for lag, big in ((0, 215), (2, 170)):
                q = (after - lag) / 7
                if 0 <= q < 1:
                    ring(l, cx, foot, 30 + big * ease(q), (30 + big * ease(q)) * .35, 9 * (1 - q) + 1, EMBER, GOLD, (1 - q) ** 1.2)
        # 3. a shaft of light, broad when the sword lands
        beam = .5 * ease((t - 4) / 4) if after < 0 else max(0, 1 - after / 7)
        wide = 20 + 12 * ease((t - 4) / 4) if after < 0 else 78 * np.exp(-after / 3) + 14
        if beam > 0:
            d = np.abs(l.x - cx) / wide
            top = np.clip(l.y / 130, 0, 1) * np.where(l.y < foot, 1, np.exp(-((l.y - foot) / 14) ** 2))
            l.glow(np.exp(-(d * 1.9) ** 2) * top * beam * .75, np.exp(-d ** 2) * top * beam * .75, AMBER, GOLD)
        # 4. the crown, until it breaks
        if t < land - 1:
            crown(l, cx, foot - hang + 4 * np.sin(t * .8), 58 * (.7 + .3 * ease(t / 4)), ease((t - 1) / 4))
        else:
            age = t - land + 1
            for a, fast, up, big, spin in shards:
                k = 1 - age / 13
                if k <= 0:
                    continue
                x = cx + np.cos(a) * (50 + fast * age * .9)
                y = min(foot - 6 + 40 * np.sin(a) * .5, foot - hang + np.sin(a) * 18 + up * age + 1.35 * age * age)
                th = np.radians(spin + age * 38)
                q = l.part(x - 22, y - 22, x + 22, y + 22)
                if not q:
                    continue
                u, v = (q.x - x) * np.cos(th) + (q.y - y) * np.sin(th), -(q.x - x) * np.sin(th) + (q.y - y) * np.cos(th)
                d = np.abs(u) / (big * 1.5) + np.abs(v) / (big * .6)
                q.glow((d < .55) * 1.0, np.clip(1.5 - d, 0, 1), EMBER, GOLD, k)
        # 5. the sword
        fall = {land - 3: 430, land - 2: 265, land - 1: 110}
        if t in fall:
            for n, k in ((3, .12), (2, .22), (1, .4)):
                l.picture(blade, cx - blade.width / 2, foot + 12 - blade.height - fall[t] - n * 40, k)
        if t >= land - 3:
            down = fall.get(t, 0)
            q = np.asarray(blade).astype(np.float32).copy()
            white = max(0, 1 - after / 4) * .7 if after >= 0 else .3
            q[..., :3] = q[..., :3] * (1 - white) + np.array([255, 250, 226]) * white
            high = np.arange(q.shape[0])[:, None] / q.shape[0]
            q[..., 3] *= np.clip((1 - gone * 1.5) * 1.6 - (1 - high) * gone, 0, 1)
            sway = (2 if after % 2 else -2) if 0 <= after < 4 else 0
            im = Image.fromarray(np.clip(q, 0, 255).astype("uint8"))
            x, y = cx - blade.width / 2 + sway, foot + 12 - blade.height - down
            halo = Image.new("RGBA", (w, h))
            halo.paste(im, (int(x), int(y)))
            l.over((255, 190, 70), np.asarray(halo.getchannel("A").filter(ImageFilter.GaussianBlur(11))).astype(np.float32) / 255 * .75)
            l.picture(im, x, y)
        # 6. the blow itself, stones and dust, then sparks that rise
        if 0 <= after < 5:
            r = np.hypot((l.x - cx) / (120 - after * 8), (l.y - foot) / (44 - after * 3))
            l.glow(np.exp(-(r * 1.5) ** 2) * (1 - after / 5), np.exp(-r ** 2 * 1.2) * (1 - after / 5), EMBER, AMBER)
            if after < 3:
                spark(l, cx, foot - 4, 150 - after * 40, AMBER, GOLD, 1 - after / 3)
        if after >= 0:
            for vx, vy, r in stones:
                y = vy * after + 1.7 * after * after
                if y > 14 or after > 12 or after < 1:
                    continue
                q = l.part(cx + vx * after - 9, foot + y - 9, cx + vx * after + 9, foot + y + 9)
                if not q:
                    continue
                d = np.abs(q.x - cx - vx * after) + np.abs(q.y - foot - y)
                q.over((74, 52, 40), np.clip(r + 1.5 - d, 0, 1))
                q.over((255, 176, 84), np.clip(r - 1.2 - d, 0, 1) * max(0, 1 - after / 6))
            things = []
            for x, y, r, late in glims:
                age = after - 2 - late
                if 0 <= age < 17:
                    things.append((cx + x + 5 * np.sin(age * .5 + x), foot - 10 + y * .7 - age * 7, r, min(1, age / 2) * (1 - age / 17)))
            motes(l, things, EMBER, GOLD)
        # nothing touches the upper and the lower edge
        soft = np.clip(l.y / 24, 0, 1) * np.clip((h - 1 - l.y) / 16, 0, 1)
        l.rgb *= soft[..., None]
        l.a *= soft
        out.append(l.done())
    save("crownbreaker", out)


def tint(im, k):
    """a shadow of her: violet light in her shape"""
    q = np.asarray(im).astype(np.float32).copy()
    lum = q[..., :3].mean(2, keepdims=True) / 255
    q[..., :3] = np.array([70, 26, 140]) + lum * np.array([210, 190, 200])
    q[..., 3] *= k
    return Image.fromarray(np.clip(q, 0, 255).astype("uint8"))


def thousand_cuts():
    """Her shadows strike from every side, the cuts hang in the air for a moment, then all of them open at once.
    The middle of the monster is the middle of the picture; its feet are 90 below."""
    w, h, cx, cy = 560, 420, 280, 210
    rnd, out = random.Random(9), []
    her = cells("frames/nyra/ultimate_east")
    first, last, pause, burst = 4, 18, 22, 23
    cuts, t = [], float(first)
    n = 0
    while t < last:  # faster and faster
        turn = (n * 67 + rnd.uniform(-14, 14)) % 180
        cuts.append((int(t), turn, rnd.uniform(-26, 26), rnd.uniform(-34, 30), rnd.uniform(210, 320), rnd.choice((-1, 1)) * rnd.uniform(12, 34)))
        t += 1.5 - 1.1 * (t - first) / (last - first)
        n += 1
    ghosts = [(3, -150, 6, 2, 0), (6, 142, -14, 3, 1), (9, -128, 34, 4, 0), (12, 132, 30, 2, 1), (14, -60, -34, 5, 0), (16, 74, 44, 3, 1)]
    bits = [(rnd.uniform(0, 6.28), rnd.uniform(7, 21), rnd.uniform(2.4, 6)) for _ in range(40)]
    for t in range(34):
        l = Light(w, h)
        gone = np.clip((t - burst) / 9, 0, 1)
        # the dark she comes from, and a sign on the ground
        dark = ease(t / 5) * (1 - gone) ** 1.5
        r = np.hypot((l.x - cx) / 215, (l.y - cy) / 150)
        smoke = .8 + .2 * np.sin(l.x / 23 + t * .5) * np.sin(l.y / 17 - t * .4)
        l.over((22, 8, 44), np.exp(-(r * 1.35) ** 4) * .52 * dark * smoke)
        ring(l, cx, cy + 90, 118 * ease(t / 5 + .2), 38 * ease(t / 5 + .2), 2.4, DEEP, VIOLET, dark * .9)
        ring(l, cx, cy + 90, 88, 28, 1.3, DEEP, VIOLET, dark * .7)
        for born, x, y, pose, left in ghosts:
            age = t - born
            if 0 <= age < 5:
                im = her[pose].transpose(Image.FLIP_LEFT_RIGHT) if left else her[pose]
                for lag, k in ((22, .25), (0, .85)):
                    slide = (1 if x < 0 else -1) * (age * 11 - lag)
                    l.picture(tint(im, k * (1, .8, .55, .3, .12)[age]), cx + x + slide - 128, cy + 90 + y - 230)
        # the cuts
        for born, turn, dx, dy, long, bend in cuts:
            age = t - born
            if age < 0 or t >= burst + 3:
                continue
            if t >= burst:
                q = t - burst
                cut(l, cx + dx, cy + dy, turn, long * (1.1 + q * .1), bend, 8 - q * 2.4, DEEP, VIOLET, (1, .7, .3)[q])
            elif age < 3:
                cut(l, cx + dx, cy + dy, turn, long, bend, (8.5, 6, 3)[age], DEEP, VIOLET, 1, (.75, 1, 1)[age])
                if age == 1:
                    e = np.radians(turn)
                    spark(l, cx + dx + np.cos(e) * long * .42, cy + dy + np.sin(e) * long * .42 + bend * .3, 20, VIOLET, VIOLET)
            else:  # a thin line stays
                cut(l, cx + dx, cy + dy, turn, long * .96, bend, 1.3, DEEP, VIOLET, .8 if t < last else 1)
        # one breath later everything opens: a great cross
        q = t - burst
        if 0 <= q < 7:
            k = (1, 1, .85, .6, .4, .2, .08)[q]
            for turn in (-33, 33):
                cut(l, cx, cy, turn, 470 + q * 8, 10, (19, 15, 11, 7, 4, 2.5, 1.5)[q], DEEP, VIOLET, k)
            ring(l, cx, cy, 40 + 205 * ease(q / 6), 28 + 150 * ease(q / 6), 7 - q, DEEP, VIOLET, k * .9)
            if q < 3:
                r = np.hypot(l.x - cx, l.y - cy)
                l.glow(np.exp(-(r / (74 - q * 18)) ** 2) * k, np.exp(-(r / (128 - q * 24)) ** 2) * k, DEEP, VIOLET)
        if q >= 0:
            for a, fast, big in bits:
                k = 1 - q / 11
                far = fast * 9.5 * ease((q + 1) / 9)
                x, y = cx + np.cos(a) * far * 1.25, cy + np.sin(a) * far * .9 + .5 * q * q
                th = a + q * .5
                p = l.part(x - 34, y - 34, x + 34, y + 34)
                if not p:
                    continue
                u, v = (p.x - x) * np.cos(th) + (p.y - y) * np.sin(th), -(p.x - x) * np.sin(th) + (p.y - y) * np.cos(th)
                d = np.abs(u) / (big * 3) + np.abs(v) / big
                p.glow(d < .5, np.clip(1.5 - d, 0, 1), DEEP, VIOLET, max(0, k))
        soft = np.clip(np.minimum(np.minimum(l.x, w - 1 - l.x) / 20, np.minimum(l.y, h - 1 - l.y) / 20), 0, 1)
        l.rgb *= soft[..., None]
        l.a *= soft
        out.append(l.done())
    save("thousand_cuts", out)


def arrow():
    """Kestrel's arrow as it flies to the right, with a thin green trace; four pictures that take turns."""
    out = []
    for t in range(4):
        l = Light(150, 40)
        stab(l, 4 + t * 5, 20 + (t % 2) * .8, 138, 20, 4.2, (32, 110, 60), (120, 232, 130), .75)
        x, y = l.x, np.abs(l.y - 20)
        l.over((52, 32, 20), (x > 84) & (x < 134) & (y <= 1.9))
        l.over((158, 110, 66), (x > 85) & (x < 133) & (y <= .9))
        feather = (x > 80) & (x < 96) & (y < 5.6 - np.abs(x - 87) * .45)
        l.over((44, 42, 40), feather)
        l.over((216, 210, 196), (x > 81) & (x < 95) & (y < 4.4 - np.abs(x - 87) * .45) & (y > .8))
        l.over((30, 32, 38), (x > 129) & (x < 147) & (y < (147 - x) * .42))
        l.over((222, 230, 238), (x > 131) & (x < 145) & (y < (145 - x) * .32))
        out.append(l.done())
    save("arrow", out)


ALL = dict(flurry=flurry, cleave=cleave, shield_wall=shield_wall, crownbreaker=crownbreaker, thousand_cuts=thousand_cuts, arrow=arrow)
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        ALL[name]()
