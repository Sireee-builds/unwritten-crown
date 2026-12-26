"""The second round of polished effects for the guild: what PixelLab drew (hero_source/guild/polish/fx_*.png), set in
motion and in light.

    python3 tools/polish_guild_2.py [name ...]

Writes hero_source/guild/effects/<name>.png, strips that play at 15 pictures a second."""
import os, random, sys
import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from polish_guild import AMBER, EMBER, G, GOLD, Light, cracks, cut, ease, motes, ring, save, spark, stab

LEAF, WOOD = (96, 226, 110), (22, 96, 48)
SKY, DEEP_SKY = (120, 206, 255), (30, 84, 190)
VENOM, DARK_VENOM = (142, 255, 74), (18, 110, 40)


def drawn(name, many=0):
    s = Image.open(os.path.join(G, "polish", "fx_%s.png" % name)).convert("RGBA")
    if not many:
        return s
    w = s.width // many
    return [s.crop((i * w, 0, i * w + w, s.height)) for i in range(many)]


def big(im, k, how=Image.LANCZOS):
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), how)


def slim_arrow(long=92, feathers=13):
    """the drawn arrow with small dark feathers and a longer shaft, its point to the right"""
    a = drawn("arrow")
    tail, shaft, point = a.crop((22, 9, 100, 55)), a.crop((100, 27, 150, 38)), a.crop((150, 9, 190, 55))
    tail = tail.resize((round(long * .27), feathers), Image.LANCZOS)
    q = np.asarray(tail).astype(np.float32).copy()
    q[..., :3] = q[..., :3] * np.array([.62, .74, .52])
    point = point.resize((round(long * .2), round(feathers * .92)), Image.LANCZOS)
    shaft = shaft.resize((long - tail.width - point.width + 6, 4), Image.LANCZOS)
    o = Image.new("RGBA", (long, feathers + 2))
    mid = (feathers + 2) / 2
    o.alpha_composite(shaft, (tail.width - 3, round(mid - 2)))
    o.alpha_composite(Image.fromarray(q.astype("uint8")), (0, round(mid - feathers / 2)))
    o.alpha_composite(point, (long - point.width, round(mid - point.height / 2)))
    return o


def put(l, im, x, y, k=1.0, foot=False, halo=None, wide=9):
    """the middle of the picture (or its foot) comes to x, y; halo: a shine of this colour around it"""
    x0, y0 = x - im.width / 2, y - (im.height if foot else im.height / 2)
    p = l.part(x0 - wide * 3, y0 - wide * 3, x0 + im.width + wide * 3, y0 + im.height + wide * 3)
    if not p or k <= 0:
        return
    ox, oy = int(p.x[0, 0]), int(p.y[0, 0])
    o = Image.new("RGBA", (p.w, p.h))
    o.paste(im, (int(round(x0)) - ox, int(round(y0)) - oy))
    if halo:
        q = np.asarray(o.getchannel("A").filter(ImageFilter.GaussianBlur(wide))).astype(np.float32) / 255
        p.over(halo, q * .6 * k)
    a = np.asarray(o).astype(np.float32)
    p.over(a[..., :3], a[..., 3] / 255 * k)


def bright(im, k):
    q = np.asarray(im).astype(np.float32).copy()
    q[..., :3] = q[..., :3] * (1 - k) + 255 * k
    return Image.fromarray(q.astype("uint8"))


def soften(l, m=18):
    s = np.clip(np.minimum(np.minimum(l.x, l.w - 1 - l.x) / m, np.minimum(l.y, l.h - 1 - l.y) / m), 0, 1)
    l.rgb *= s[..., None]
    l.a *= s
    rgb = np.clip(np.round(l.rgb / np.maximum(l.a, 1e-4)[..., None] / 5) * 5, 0, 255)
    a = np.round(l.a * 60) / 60  # finer than the first round, so that wide glows show no steps
    rgb[a < .016] = 0
    return Image.fromarray(np.dstack([rgb, a * 255]).astype("uint8"))


def jagged(rnd, p, q, rough=.16, steps=5):
    pts = [p, q]
    for _ in range(steps):
        o = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            dx, dy = b[0] - a[0], b[1] - a[1]
            s = rnd.uniform(-rough, rough)
            o += [((a[0] + b[0]) / 2 - dy * s, (a[1] + b[1]) / 2 + dx * s), b]
        pts = o
    return pts


def line(l, pts, thick, edge, mid, k=1.0):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    w = l.part(min(xs) - 22, min(ys) - 22, max(xs) + 22, max(ys) + 22)
    if not w:
        return
    d = np.full((w.h, w.w), 1e4, np.float32)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        x, y = w.x - x0, w.y - y0
        dx, dy = x1 - x0, y1 - y0
        u = np.clip((x * dx + y * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
        d = np.minimum(d, np.hypot(x - u * dx, y - u * dy))
    w.glow(np.exp(-(d / thick) ** 2 * 1.5), np.exp(-(d / (thick * 2.4 + 1.5)) ** 2), edge, mid, k)


def bolt(l, rnd, p, q, thick, k=1.0, forks=3, rough=.16):
    """a flash of lightning with its side arms"""
    pts = jagged(rnd, p, q, rough)
    n = np.hypot(q[0] - p[0], q[1] - p[1])
    for _ in range(forks):
        i = rnd.randrange(len(pts) // 5, len(pts) * 4 // 5)
        a = np.arctan2(q[1] - p[1], q[0] - p[0]) + rnd.choice((-1, 1)) * rnd.uniform(.4, .9)
        far = n * rnd.uniform(.14, .32)
        line(l, jagged(rnd, pts[i], (pts[i][0] + np.cos(a) * far, pts[i][1] + np.sin(a) * far), .2, 3), thick * .45, DEEP_SKY, SKY, k * .8)
    line(l, pts, thick, DEEP_SKY, SKY, k)


def leaves(l, x, y, age, seed, many, far, k=1.0, colours=((120, 226, 96), (60, 160, 70), (220, 240, 150))):
    rnd = random.Random(seed)
    for _ in range(many):
        a, f, r, c = rnd.uniform(0, 6.28), rnd.uniform(.35, 1) * far, rnd.uniform(3, 6), rnd.choice(colours)
        u = ease(age / 9)
        px, py, th = x + np.cos(a) * f * u, y + np.sin(a) * f * u * .7 + age * age * .35, a + age * .6
        p = l.part(px - 14, py - 14, px + 14, py + 14)
        if not p:
            continue
        s, t = (p.x - px) * np.cos(th) + (p.y - py) * np.sin(th), -(p.x - px) * np.sin(th) + (p.y - py) * np.cos(th)
        p.over(c, np.clip((1 - np.abs(s) / (r * 1.5) - np.abs(t) / (r * .6)) * 3, 0, 1) * k)


def dust(l, x, y, age, far, k=1.0, colour=(150, 126, 96)):
    for n in range(9):
        a = 6.28 * n / 9
        u = ease((age + 1) / 7)
        px, py, r = x + np.cos(a) * far * u, y + np.sin(a) * far * .32 * u - 5 * u, 7 + 9 * u
        p = l.part(px - r * 2, py - r * 2, px + r * 2, py + r * 2)
        if p:
            p.over(colour, np.exp(-((p.x - px) ** 2 + ((p.y - py) * 1.4) ** 2) / r ** 2) * .42 * max(0, 1 - age / 7) * k)


# ---------------------------------------------------------------- Halla

def sun_spear():
    """A sun opens in the sky, her spear comes down out of it. The foot is 90 above the lower edge."""
    f = [big(x, 1.42) for x in drawn("sun_spear", 9)]
    w, h, cx, foot, sky, land = 480, 640, 240, 550, 96, 11
    rnd, out = random.Random(5), []
    glims = [(rnd.uniform(-90, 90), rnd.uniform(-60, 10), rnd.uniform(1.3, 2.8), rnd.uniform(0, 12)) for _ in range(46)]
    for t in range(36):
        l = Light(w, h)
        after, gone = t - land, np.clip((t - 27) / 8, 0, 1)
        # the sun in the sky, it turns and closes again
        k = ease(t / 6) * (1 - np.clip((after - 2) / 6, 0, 1))
        if k > 0:
            r, a = np.hypot(l.x - cx, (l.y - sky) / .5), np.arctan2((l.y - sky) / .5, l.x - cx)
            size = 40 + 34 * ease(t / 7)
            rays = np.maximum(np.cos(a * 12 + t * .22), 0) ** 3 * np.exp(-np.clip(r - size, 0, 999) / 34) * (r > size - 3)
            disc = 1 / (1 + np.exp((r - size) / 2.5))
            l.glow(disc * .95, np.clip(disc + rays * .95 + np.exp(-(r / (size * 1.75)) ** 2) * .6, 0, 1), EMBER, GOLD, k)
            ring(l, cx, sky, size * 1.35, size * .675, 2, EMBER, AMBER, k * .9)
        # a sun painted on the ground by the blow: its rays run outwards
        if after >= 0:
            x, y = l.x - cx, (l.y - foot) / .35
            r, a = np.hypot(x, y), np.arctan2(y, x)
            far = 205 * ease((after + 1) / 5)
            heat = (1 - gone) * (.8 + .2 * np.cos(after * 1.1))
            for n, turn, long in ((12, 0, 1.0), (12, .26, .66)):
                beam = np.clip(np.cos(a * n + n * turn) - .55, 0, 1) / .45 * np.clip(1 - r / (far * long), 0, 1) ** .6 * (r > 30)
                l.glow(beam ** 2 * heat * .75, beam * heat, EMBER, AMBER, .95)
            ring(l, cx, foot, 34, 12, 3, EMBER, GOLD, heat)
            ring(l, cx, foot, 122, 43, 2.2, EMBER, AMBER, heat * ease(after / 4))
            for lag in (0, 3):
                q = (after - lag) / 8
                if 0 <= q < 1:
                    ring(l, cx, foot, 30 + 195 * ease(q), 10.5 + 68 * ease(q), 9 * (1 - q) + 1, EMBER, GOLD, (1 - q) ** 1.2)
        # the shaft of light between them
        beam = .35 * ease((t - 5) / 4) if after < 0 else max(0, 1 - after / 12)
        wide = 22 if after < 0 else 20 + 64 * np.exp(-after / 2.5)
        if beam > 0:
            d = np.abs(l.x - cx) / wide
            top = np.clip((l.y - sky) / 60, 0, 1) * np.where(l.y < foot, 1, np.exp(-((l.y - foot) / 13) ** 2))
            l.glow(np.exp(-(d * 1.9) ** 2) * top * beam * .8, np.exp(-d ** 2) * top * beam * .75, AMBER, GOLD)
        # the spear itself
        fall = {land - 3: 400, land - 2: 262, land - 1: 118}
        if t >= land - 3:
            down = fall.get(t, 0)
            im = f[(2, 3, 4, 5)[t % 4]] if after < 13 else f[(0, 1, 7, 8)[t % 4]]
            if down:
                for n, k in ((2, .16), (1, .36)):
                    put(l, im, cx, foot + 16 - down - n * 46, k, foot=True)
            q = np.asarray(im).astype(np.float32).copy()
            white = .3 if after < 0 else max(0, 1 - after / 4) * .65
            q[..., :3] = q[..., :3] * (1 - white) + np.array([255, 250, 224]) * white
            high = np.arange(q.shape[0])[:, None] / q.shape[0]
            q[..., 3] *= np.clip((1 - gone * 1.5) * 1.6 - (1 - high) * gone, 0, 1)
            shake = (3 if after % 2 else -3) if 0 <= after < 5 else 0
            put(l, Image.fromarray(np.clip(q, 0, 255).astype("uint8")), cx + shake, foot + 16 - down, foot=True, halo=(255, 176, 60), wide=11)
        if 0 <= after < 5:
            r = np.hypot((l.x - cx) / (118 - after * 9), (l.y - foot) / (43 - after * 3))
            l.glow(np.exp(-(r * 1.5) ** 2) * (1 - after / 5), np.exp(-r ** 2 * 1.2) * (1 - after / 5), EMBER, AMBER)
            if after < 3:
                spark(l, cx, foot - 4, 150 - after * 40, AMBER, GOLD, 1 - after / 3)
            dust(l, cx, foot, after, 150, .8)
        if after >= 0:
            things = []
            for x, y, r, late in glims:
                age = after - late
                if 0 <= age < 15:
                    things.append((cx + x + 6 * np.sin(age * .5 + x), foot - 6 + y * .5 - age * 9, r, min(1, age / 2) * (1 - age / 15)))
            motes(l, things, EMBER, GOLD)
        out.append(soften(l))
    save("sun_spear", out)


# ---------------------------------------------------------------- Garrick

def war_cry():
    """The lion of light above his head, and the shout that runs over the ground. His feet are 60 above the lower edge."""
    f, out = drawn("war_cry", 9), []
    w, h, cx, foot, high = 460, 516, 230, 456, 124
    order = (0, 0, 1, 1, 2, 3, 4, 5, 4, 5, 6, 5, 4, 5, 6, 6, 7, 7, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8)
    for t in range(28):
        l = Light(w, h)
        gone = np.clip((t - 21) / 6, 0, 1)
        for lag in (5, 8, 11, 14):  # the roar: rings on the ground
            q = (t - lag) / 9
            if 0 <= q < 1:
                ring(l, cx, foot, 34 + 172 * ease(q), 12 + 45 * ease(q), 7 * (1 - q) + 1.2, (150, 20, 26), (255, 120, 52), (1 - q) ** 1.1)
        k = ease(t / 4) * (1 - gone)
        ring(l, cx, foot, 58, 20, 2.4, EMBER, GOLD, k)
        # light rises from him to the lion
        d = np.abs(l.x - cx) / (34 + (foot - l.y) * .1)
        l.glow(np.zeros((h, w)), np.exp(-d ** 2) * np.clip((l.y - high) / 70, 0, 1) * (l.y < foot) * .5 * k, (190, 50, 30), GOLD)
        # rays behind the head
        r, a = np.hypot(l.x - cx, l.y - high), np.arctan2(l.y - high, l.x - cx)
        roar = np.exp(-((t - 8) / 4.5) ** 2)
        rays = np.maximum(np.cos(a * 9 + t * .1), 0) ** 2 * np.exp(-r / (56 + 40 * roar))
        l.glow(np.zeros((h, w)), np.clip(rays * 1.3 + np.exp(-(r / 92) ** 2) * .7, 0, 1), (190, 44, 26), AMBER, k * (.5 + .5 * roar))
        for lag in (5, 8, 11, 14):  # and rings in the air
            q = (t - lag) / 7
            if 0 <= q < 1:
                ring(l, cx, high + 12, 60 + 118 * ease(q), 60 + 118 * ease(q) * .52, 4.5 * (1 - q) + .8, (150, 30, 26), GOLD, (1 - q) ** 1.4 * .85)
        pop = .35 + .65 * ease(t / 5) + .11 * np.exp(-((t - 6) / 1.6) ** 2) + gone * .16
        im = big(f[order[t]], pop * .92)
        put(l, bright(im, .7 * max(0, 1 - t / 4) + .22 * (t in (5, 6))), cx + (2 if 5 <= t < 15 and t % 2 else 0), high + 6 * (1 - ease(t / 6)) - gone * 14, k, halo=(255, 140, 40), wide=10)
        rnd, things = random.Random(3), []
        for _ in range(40):
            a, far, late, r = rnd.uniform(0, 6.28), rnd.uniform(60, 190), rnd.uniform(4, 15), rnd.uniform(1.2, 2.5)
            age = t - late
            if 0 <= age < 10:
                things.append((cx + np.cos(a) * (40 + far * ease(age / 9)), high + 10 + np.sin(a) * (30 + far * .6 * ease(age / 9)) - age, r, 1 - age / 10))
        motes(l, things, EMBER, GOLD)
        out.append(soften(l, 12))
    save("war_cry", out)


def ground_breaker():
    """A glowing crack runs to the right and throws up the ground three times. The sword strikes at 70, 230."""
    f = drawn("ground_breaker", 9)
    w, h, x0, y0 = 740, 350, 70, 270
    rnd, out = random.Random(8), []
    spine = [(0.0, 0.0)]
    while spine[-1][0] < 480:
        spine.append((spine[-1][0] + rnd.uniform(13, 27), rnd.uniform(-13, 13)))
    arms = []
    for i, (x, y) in enumerate(spine[1:-1]):
        for _ in range(rnd.choice((1, 1, 2))):
            a, far = rnd.choice((-1, 1)) * rnd.uniform(.5, 1.2), rnd.uniform(26, 62)
            arms.append((x, jagged(rnd, (x, y), (x + np.cos(a) * far, y + np.sin(a) * far * .5), .2, 3)))
    blows = [(4, 130, .74), (7, 275, .95), (10, 435, 1.22)]
    stones = [(x + rnd.uniform(-34, 34), b, rnd.uniform(-9, 9), rnd.uniform(-17, -8), rnd.uniform(2.5, 6), rnd.uniform(-22, 18)) for b, x, _ in blows for _ in range(11)]
    for t in range(32):
        l = Light(w, h)
        gone = np.clip((t - 22) / 9, 0, 1)
        reach = 500 * np.clip((t + 1) / 10, 0, 1)
        heat = (1 - gone) * (np.clip(1.15 - (t - 10) / 22, .35, 1) + .12 * np.cos(t * 1.3))
        run = [(x + x0, y + y0) for x, y in spine if x <= reach]
        # the ground opens: dark earth first, then the glow in it
        for pts, thick in [(run, 6.5)] + [([(x + x0, y + y0) for x, y in p], 3) for at, p in arms if at <= reach - 10]:
            if len(pts) < 2:
                continue
            m = l.part(min(p[0] for p in pts) - 26, min(p[1] for p in pts) - 26, max(p[0] for p in pts) + 26, max(p[1] for p in pts) + 26)
            d = np.full((m.h, m.w), 1e4, np.float32)
            for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                dx, dy = bx - ax, by - ay
                u = np.clip(((m.x - ax) * dx + (m.y - ay) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
                d = np.minimum(d, np.hypot(m.x - ax - u * dx, (m.y - ay - u * dy) * 1.5))
            m.over((44, 26, 18), np.exp(-(d / (thick * 1.7 + 2)) ** 2) * .92 * (1 - gone))
            m.glow(np.exp(-(d / (thick * .55)) ** 2 * 1.4) * heat, np.exp(-(d / (thick * 1.05)) ** 2) * heat, EMBER, AMBER, np.clip(heat, 0, 1))
        for born, x, s in blows:
            age = t - born
            if age < 0:
                continue
            cx = x0 + x
            if age < 9:
                q = age / 9
                ring(l, cx, y0 + 4, 24 + 104 * s * ease(q), 8 + 34 * s * ease(q), 6 * (1 - q) + 1, EMBER, GOLD, (1 - q) ** 1.3)
                dust(l, cx, y0 + 4, age * .8, 112 * s)
            # the slabs burst up in a white flash, stand for a moment and sink back into the ground
            if age < 3:
                put(l, bright(big(f[1], s * (.62, .92, 1.08)[age]), (.5, .2, 0)[age]), cx, y0 + 26 * s, foot=True, halo=(255, 170, 60), wide=11)
                spark(l, cx, y0 - 34 * s, (92, 66, 40)[age] * s, AMBER, GOLD, 1 - age / 3)
            elif age < 19:
                up = 1 - np.clip((age - 10) / 9, 0, 1) ** 1.5
                q = np.asarray(big(f[0], s)).astype(np.float32).copy()
                hh, ww = q.shape[:2]
                yy, xx = np.mgrid[0:hh, 0:ww]
                floor = .84 * hh * up + 6 * s - 20 * s * (np.abs(xx - ww / 2) / (ww / 2)) ** 2 + (1 - up) * 3 * np.sin(xx * .7)
                if up < 1:
                    q[..., 3] *= np.clip((floor - yy) / 7, 0, 1)
                cool = np.clip((age - 5) / 12, 0, .5)
                q[..., :3] = q[..., :3] * (1 - cool) + q[..., :3].mean(2, keepdims=True) * np.array([.86, .66, .56]) * cool
                put(l, Image.fromarray(q.astype("uint8")), cx, y0 + 26 * s + (hh * .84 * (1 - up)), foot=True, halo=(255, 130, 40) if age < 10 else None, wide=9)
                if age > 9:
                    dust(l, cx, y0 + 2, (age - 9) * .7, 74 * s, .7)
        for x, born, vx, vy, r, floor in stones:
            age = t - born
            if age < 0:
                continue
            y = vy * age + 1.55 * age * age
            if y > floor:
                age = (-vy + np.sqrt(vy * vy + 6.2 * max(0, floor))) / 3.1
                y = floor
            px, py = x0 + x + vx * age, y0 + y
            p = l.part(px - 11, py - 11, px + 11, py + 11)
            if not p:
                continue
            d = np.abs(p.x - px) + np.abs(p.y - py) * 1.2
            p.over((52, 32, 26), np.clip(r + 1.6 - d, 0, 1) * (1 - gone))
            p.over((150, 92, 58), np.clip(r - .6 - d - (p.y - py) * .5, 0, 1) * (1 - gone))
        things, rr = [], random.Random(4)
        for _ in range(46):
            b, x, s = rr.choice(blows)
            dx, up, late, r = rr.uniform(-60, 60) * s, rr.uniform(5, 13), rr.uniform(0, 6), rr.uniform(1.1, 2.4)
            age = t - b - late
            if 0 <= age < 13:
                things.append((x0 + x + dx + 4 * np.sin(age * .7 + dx), y0 - age * up, r, 1 - age / 13))
        motes(l, things, EMBER, GOLD)
        out.append(soften(l, 10))
    save("ground_breaker", out)


# ---------------------------------------------------------------- Nyra

def poisoned_blades():
    """The venom bursts on the monster, a skull rises out of it. The monster's feet are 60 above the lower edge."""
    f, head = drawn("poison", 9), drawn("skull")
    w, h, cx, foot = 360, 420, 180, 360
    rnd, out = random.Random(6), []
    drops = [(rnd.uniform(0, 6.28), rnd.uniform(40, 125), rnd.uniform(3, 6.5), rnd.uniform(-13, -5)) for _ in range(20)]
    bub = [(rnd.uniform(-78, 78), rnd.uniform(-20, 12), rnd.uniform(3, 7.5), rnd.uniform(3, 20), rnd.uniform(4, 8)) for _ in range(26)]
    for t in range(34):
        l = Light(w, h)
        gone = np.clip((t - 25) / 8, 0, 1)
        r = np.hypot((l.x - cx) / (118 * ease((t + 1) / 6)), (l.y - foot) / (38 * ease((t + 1) / 6)))
        l.over((14, 60, 30), np.clip(1.25 - r, 0, 1) * .62 * (1 - gone))
        l.over((70, 200, 60), np.exp(-((r - .93) * 9) ** 2) * .8 * (1 - gone))
        if t < 3:  # two cuts cross on the monster
            for turn in (-42, 42):
                cut(l, cx, foot - 92, turn, 250, 16, (11, 7, 3)[t], DARK_VENOM, VENOM, (1, .8, .45)[t])
            r = np.hypot(l.x - cx, l.y - foot + 92)
            l.glow(np.exp(-(r / (40 - t * 10)) ** 2) * (1 - t / 3), np.exp(-(r / 74) ** 2) * (1 - t / 3), DARK_VENOM, VENOM)
        if t < 16:
            put(l, big(f[min(8, t // 2)], 1.28), cx, foot + 26, 1, foot=True, halo=VENOM if t < 9 else None, wide=8)
        for a, far, r, vy in drops:
            y = vy * t + 1.1 * t * t
            if t > 13 or y > 96:
                continue
            x, y = cx + np.cos(a) * far * t / 9, foot - 92 + y
            p = l.part(x - 14, y - 14, x + 14, y + 14)
            if p:
                d = np.hypot(p.x - x, (p.y - y) * .8)
                p.over((16, 92, 36), np.clip(r + 1.3 - d, 0, 1))
                p.over((104, 236, 66), np.clip(r - .3 - d, 0, 1))
                p.over((236, 255, 190), np.clip(r * .4 - np.hypot(p.x - x + r * .3, p.y - y + r * .3), 0, 1))
        for x, y, r, late, fast in bub:
            age = t - late
            if 0 <= age < 9 and gone < .6:
                px, py, r = cx + x + 3 * np.sin(age + x), foot + y - age * fast, r * ease((age + 1) / 4)
                p = l.part(px - 14, py - 14, px + 14, py + 14)
                if p:
                    d = np.hypot(p.x - px, p.y - py)
                    k = 1 if age < 7 else .5
                    p.over((120, 240, 90), np.clip(r - d, 0, 1) * .4 * k)
                    p.over((206, 255, 150), np.exp(-((d - r) / 1.1) ** 2) * k)
        # the skull
        age = t - 6
        if age >= 0:
            q = np.asarray(big(head, .62 + .24 * ease(age / 9))).astype(np.float32).copy()
            hh, ww = q.shape[:2]
            yy, xx = np.mgrid[0:hh, 0:ww]
            sway = (3.5 * np.sin(yy / 11 + age * .7) * np.clip(yy / hh - .55, 0, 1) * 2).astype(int)
            q = q[yy, np.clip(xx + sway, 0, ww - 1)]
            q[..., 3] *= np.clip(1.2 - (yy / hh) * .55, 0, 1)
            k = min(1, age / 4) * (1 - np.clip((age - 14) / 10, 0, 1)) * .9
            put(l, Image.fromarray(q.astype("uint8")), cx, foot - 150 - 74 * ease(age / 16), k, halo=(90, 230, 80), wide=12)
        out.append(soften(l, 10))
    save("poisoned_blades", out)


# ---------------------------------------------------------------- Kestrel

def magic_arrow():
    """The arrow of split arrow and pinning shot as it flies: its point is 40 from the right edge."""
    a, out = slim_arrow(118, 17), []
    for t in range(6):
        l = Light(330, 90)
        for n, (k, wide) in enumerate(((.55, 11), (.9, 5))):
            stab(l, 8 + n * 40 + t * 4, 45, 268, 45, wide, WOOD, LEAF, k)
        for side in (0, np.pi):  # two threads of light wind around the shaft
            pts = [(30 + i * 6, 45 + np.sin(i * .42 - t * 1.05 + side) * (2 + i * .16)) for i in range(38)]
            line(l, pts, .9, WOOD, LEAF, .5)
        rnd = random.Random(t)
        motes(l, [(rnd.uniform(20, 210), 45 + rnd.uniform(-17, 17), rnd.uniform(1, 2.2), rnd.uniform(.4, 1)) for _ in range(12)], WOOD, LEAF)
        put(l, a, 290 - a.width / 2, 45, halo=(130, 255, 130), wide=6)
        out.append(soften(l, 8))
    save("magic_arrow", out)


def split_arrow():
    """The three arrows leave the bow; and split_arrow_hit where each of them strikes."""
    out = []
    for t in range(8):  # the flash at the bow
        l = Light(240, 240)
        k = 1 - t / 8
        for turn in (-.42, 0, .42):
            far = 40 + 78 * ease(t / 5)
            stab(l, 70 + t * 9, 120 + np.sin(turn) * t * 9, 70 + np.cos(turn) * far + 24, 120 + np.sin(turn) * far, 8 * k + 1, WOOD, LEAF, k)
        ring(l, 74 + t * 5, 120, 9 + t * 4, 26 + t * 10, 4 * k + .7, WOOD, LEAF, k)
        if t < 4:
            spark(l, 72, 120, 60 - t * 12, WOOD, LEAF, 1 - t / 4)
        leaves(l, 80, 120, t, 2, 12, 92, k)
        out.append(soften(l, 8))
    save("split_arrow", out)
    out = []
    for t in range(12):
        l = Light(220, 200)
        k = 1 - t / 12
        if t < 7:
            for n in range(9):
                a = 6.283 * n / 9 + .3
                near, far = 8 + t * 8, 30 + 60 * ease((t + 1) / 6)
                stab(l, 110 + np.cos(a) * near, 95 + np.sin(a) * near, 110 + np.cos(a) * far, 95 + np.sin(a) * far, 6 * (1 - t / 7) + .8, WOOD, LEAF, 1 - t / 7)
            r = np.hypot(l.x - 110, l.y - 95)
            l.glow(np.exp(-(r / (30 - t * 3)) ** 2) * (1 - t / 7), np.exp(-(r / (52 - t * 4)) ** 2) * (1 - t / 7), WOOD, LEAF)
        ring(l, 110, 95, 12 + 40 * ease(t / 7), 10 + 34 * ease(t / 7), 4 * k + .4, WOOD, LEAF, max(0, 1 - t / 7) * .7)
        if t < 5:
            spark(l, 110, 95, 92 - t * 15, WOOD, LEAF, 1 - t / 5)
        leaves(l, 110, 95, t, 7, 16, 88, min(1, k * 1.6))
        out.append(soften(l, 10))
    save("split_arrow_hit", out)


def pinning_shot():
    """Roots shoot out of the ground and hold the monster. Its feet are 60 above the lower edge."""
    f = [big(x, 1.18) for x in drawn("roots", 9)]
    order = [7, 6, 5, 4, 2, 1, 0, 1, 2, 1, 0, 0, 1, 1, 2, 2, 1, 1, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8]
    w, h, cx, foot, out = 400, 330, 200, 270, []
    lines = cracks(12, 9, 150)
    for t, i in enumerate(order):
        l = Light(w, h)
        gone = np.clip((t - 25) / 6, 0, 1)
        far = 150 * ease((t + 1) / 6)
        for pts in lines:
            pts = [(cx + x, foot + y) for x, y in pts if np.hypot(x, y / .36) <= far]
            if len(pts) > 1:
                line(l, pts, 1.7, (24, 34, 18), (62, 120, 44), .9 * (1 - gone))
        ring(l, cx, foot, 116 * ease((t + 1) / 5), 38 * ease((t + 1) / 5), 2.2, WOOD, LEAF, (1 - gone) * (.65 + .35 * np.cos(t * .7)))
        if t < 9:
            q = t / 9
            ring(l, cx, foot, 24 + 140 * ease(q), 8 + 46 * ease(q), 7 * (1 - q) + 1, WOOD, LEAF, (1 - q) ** 1.2)
            dust(l, cx, foot, t * .8, 130, .9, (112, 92, 62))
        put(l, bright(f[i], .4 if t < 3 else 0), cx + (2 if 3 <= t < 7 and t % 2 else 0), foot + 24, 1 - gone * .7, foot=True, halo=(96, 226, 96), wide=8)
        rnd, things = random.Random(8), []
        for _ in range(26):
            x, late, up, r = rnd.uniform(-104, 104), rnd.uniform(3, 22), rnd.uniform(3, 7), rnd.uniform(1.1, 2.3)
            age = t - late
            if 0 <= age < 11:
                things.append((cx + x + 4 * np.sin(age * .6 + x), foot + 8 - age * up, r, (1 - age / 11) * (1 - gone)))
        motes(l, things, WOOD, LEAF)
        if t < 12:
            leaves(l, cx, foot - 60, t, 4, 20, 140, 1 - t / 12)
        out.append(soften(l, 10))
    save("pinning_shot", out)


def arrow_rain():
    """Sixty arrows over a wide field. The middle of the field is 130 above the lower edge."""
    a = slim_arrow(94, 14)
    slope = 72  # they come from the left, steeply
    a = a.rotate(-slope, Image.BICUBIC, expand=True)
    w, h, cx, cy, rx, ry = 720, 620, 360, 490, 300, 100
    rnd, out = random.Random(21), []
    fall = []
    for n in range(64):
        r, th = np.sqrt(rnd.random()) * .96, rnd.uniform(0, 6.283)
        fall.append((4 + n * .36 + rnd.uniform(-1, 1), cx + np.cos(th) * r * rx, cy + np.sin(th) * r * ry, rnd.random()))
    fall.sort(key=lambda q: q[2])
    ux, uy = np.cos(np.radians(slope)), np.sin(np.radians(slope))
    for t in range(44):
        l = Light(w, h)
        gone = np.clip((t - 35) / 8, 0, 1)
        k = ease(t / 6) * (1 - gone)
        # the sign that says where they will fall
        r = np.hypot((l.x - cx) / rx, (l.y - cy) / ry)
        l.over((30, 110, 50), np.clip(1.02 - r, 0, 1) ** .4 * .26 * k)
        grow = .3 + .7 * ease(t / 6)
        ring(l, cx, cy, rx * grow, ry * grow, 3, WOOD, LEAF, k)
        ring(l, cx, cy, rx * .72 * grow, ry * .72 * grow, 1.6, WOOD, LEAF, k * .7)
        for n in range(16):
            q = 6.283 * n / 16 + t * .03
            motes(l, [(cx + np.cos(q) * rx * .86 * grow, cy + np.sin(q) * ry * .86 * grow, 3.4 if n % 4 == 0 else 2.2, k)], WOOD, LEAF)
        for born, x, y, z in fall:
            age = t - born
            if age < -3:
                continue
            if age < 0:  # in the air
                far = -age * 150
                px, py = x - ux * far, y - uy * far
                stab(l, px - ux * 210, py - uy * 210, px - ux * 20, py - uy * 20, 5, WOOD, LEAF, .7)
                put(l, a, px - ux * a.height * .5 + 3, py - a.height * .5 + 4)
            else:
                left = np.clip(1 - (age - 9 - z * 4) / 4, 0, 1)
                if left > 0:
                    shake = 1.6 * np.sin(age * 2.6) * np.exp(-age / 2)
                    cut_ = a.crop((0, 0, a.width, int(a.height * .9)))
                    put(l, cut_, x - ux * a.height * .5 + 3 + shake, y - a.height * .45 + 2, left)
                if age < 6:
                    q = age / 6
                    ring(l, x, y, 6 + 34 * ease(q), 2 + 12 * ease(q), 3.2 * (1 - q) + .7, WOOD, LEAF, 1 - q)
                    dust(l, x, y, age, 26, .7)
                if age < 2.2:
                    spark(l.part(x - 60, y - 60, x + 60, y + 60) or l, x, y - 2, 34 * (1 - age / 2.4), WOOD, LEAF, 1 - age / 2.4)
        soft = np.clip(l.y / 40, 0, 1)
        l.rgb *= soft[..., None]
        l.a *= soft
        out.append(soften(l, 10))
    save("arrow_rain", out)


def great_hunt():
    """The falcon beats its wings (12 pictures in a circle, a trail of light behind it), and the marks of its claws."""
    f, out = [big(x, 1.75) for x in drawn("great_hunt", 13)[:12]], []
    w, h, cx, cy = 720, 440, 430, 220
    for t in range(12):
        l = Light(w, h)
        for n in range(9):  # wind behind it
            rnd = random.Random(n)
            y, long, late = cy + rnd.uniform(-105, 90), rnd.uniform(150, 300), rnd.randrange(12)
            u = ((t + late) % 12) / 12
            x = cx - 20 - u * 190
            stab(l, x - long, y + 14 * np.sin(u * 6), x, y, 3.6 * np.sin(np.pi * u) + .4, WOOD, LEAF, np.sin(np.pi * u) * .75)
        r = np.hypot((l.x - cx) / 230, (l.y - cy) / 165)
        l.over((60, 200, 90), np.exp(-(r * 1.35) ** 2) * .34)
        for lag, k in ((2, .12), (1, .24)):
            q = np.asarray(f[(t - lag) % 12]).astype(np.float32).copy()
            q[..., :3] = q[..., :3] * .25 + np.array([96, 240, 120]) * .75
            put(l, Image.fromarray(q.astype("uint8")), cx - lag * 36, cy, k)
        q = np.asarray(f[t]).astype(np.float32).copy()  # the light of a spirit on its feathers
        q[..., :3] = np.clip(q[..., :3] * 1.16 + np.array([6, 24, 8]), 0, 255)
        put(l, Image.fromarray(q.astype("uint8")), cx, cy, halo=(120, 255, 130), wide=13)
        things = []
        for n in range(26):
            rnd = random.Random(50 + n)
            u = ((t + rnd.randrange(12)) % 12) / 12
            things.append((cx - 70 - u * 300, cy + rnd.uniform(-110, 110) + 26 * u, rnd.uniform(1.4, 3), np.sin(np.pi * u)))
        motes(l, things, WOOD, (230, 250, 130))
        out.append(soften(l, 26))
    save("great_hunt", out)
    out = []
    for t in range(14):
        l = Light(560, 330)
        for n in range(3):  # three claws, two strokes
            for born, turn, side in ((0, 24, 1), (3, 152, -1)):
                age = t - born
                if 0 <= age < 9:
                    k = 1 - age / 9
                    cut(l, 280 + side * (n - 1) * 26, 160 + (n - 1) * 42, turn, 470, side * 40, 15 * k ** 1.4 + 1, WOOD, (196, 255, 120), k ** .7, 1 if age else .7)
        if t < 5:
            r = np.hypot((l.x - 280) / 1.6, l.y - 160)
            l.glow(np.exp(-(r / 60) ** 2) * (1 - t / 5), np.exp(-(r / 104) ** 2) * (1 - t / 5), WOOD, LEAF)
        leaves(l, 280, 160, t, 14, 34, 240, 1 - t / 14, ((40, 130, 70), (90, 210, 100), (240, 214, 110)))
        out.append(soften(l, 14))
    save("great_hunt_claws", out)


# ---------------------------------------------------------------- Edda

def flask():
    """The bottle as it flies, turning; and alchemy_burst where it breaks (the middle is the middle of the monster)."""
    a, out = drawn("flask"), []
    a = big(a.crop(a.getbbox()), .8)
    for t in range(8):
        l = Light(170, 90)
        for n, (k, wide) in enumerate(((.7, 12), (1, 6))):
            stab(l, 10 + n * 30, 45 + 3 * np.sin(t), 124, 45, wide, (200, 60, 30), AMBER, k * .8)
        rnd = random.Random(t)
        motes(l, [(rnd.uniform(14, 110), 45 + rnd.uniform(-15, 15), rnd.uniform(1.3, 2.8), rnd.uniform(.4, 1)) for _ in range(11)], (60, 160, 170), (120, 240, 220))
        put(l, a.rotate(-45 * t, Image.BICUBIC, expand=True), 126, 45, halo=(255, 170, 60), wide=6)
        out.append(soften(l, 8))
    save("flask", out)
    f, out = drawn("burst", 9), []
    rnd = random.Random(3)
    colours = (((190, 40, 60), (255, 120, 170)), ((20, 120, 130), (90, 240, 214)), ((200, 90, 20), (255, 196, 80)), ((90, 40, 170), (190, 130, 255)))
    drops = [(rnd.uniform(0, 6.28), rnd.uniform(60, 145), rnd.uniform(2, 4.4), rnd.choice(colours), rnd.uniform(-9, 0)) for _ in range(34)]
    for t in range(20):
        l = Light(360, 320)
        cx, cy = 180, 160
        k = np.clip(1 - t / 9, 0, 1)
        r = np.hypot(l.x - cx, l.y - cy)
        l.glow(np.exp(-(r / (36 + t * 4)) ** 2) * k, np.exp(-(r / (76 + t * 7)) ** 2) * k, (200, 60, 40), AMBER)
        for n, (edge, mid) in enumerate(colours[:3]):  # coloured rings, one after the other
            q = (t - n * 1.6) / 9
            if 0 <= q < 1:
                ring(l, cx, cy, 22 + (112 - n * 16) * ease(q), 20 + (96 - n * 14) * ease(q), 6 * (1 - q) + .8, edge, mid, (1 - q) ** 1.1)
        if t < 13:
            i = (0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4)[t]
            put(l, bright(big(f[i], .5 + .7 * ease((t + 1) / 6)), (.6, .25)[t] if t < 2 else 0), cx, cy, 1 if t < 9 else 1 - (t - 8) / 5)
        for a, far, size, (edge, mid), up in drops:
            u = ease((t + 1) / 9)
            motes(l, [(cx + np.cos(a) * far * u, cy + np.sin(a) * far * u * .85 + up * u + .32 * t * t, size, np.clip(1.5 - t / 11, 0, 1))], edge, mid)
        for n in range(8):  # what is left is smoke in two colours
            a, age = 6.283 * n / 8 + .4, t - 5
            if 0 <= age < 15:
                px, py, s = cx + np.cos(a) * (30 + age * 4), cy + np.sin(a) * (22 + age * 2) - age * 4, 17 + age * 1.6
                p = l.part(px - s * 2, py - s * 2, px + s * 2, py + s * 2)
                if p:
                    p.over((126, 88, 140) if n % 2 else (84, 130, 134), np.exp(-((p.x - px) ** 2 + (p.y - py) ** 2) / s ** 2) * .5 * (1 - age / 15))
        out.append(soften(l, 12))
    save("alchemy_burst", out)


# ---------------------------------------------------------------- Corvin

def spark_bolt():
    """His normal shot, now a small star of cold light; and the pieces of the chain spark: spark_bolt, a flash 260 long that
    is turned and stretched from one to the next, and spark_node, the ball at each of them."""
    out = []
    for t in range(6):
        l = Light(150, 70)
        stab(l, 6 + t * 3, 35, 116, 35, 9, DEEP_SKY, SKY, .9)
        d = np.hypot(l.x - 112, l.y - 35)
        l.glow(np.exp(-(d / 9) ** 2), np.exp(-(d / 20) ** 2), DEEP_SKY, SKY)
        spark(l, 112, 35, 27 + 5 * (t % 2), DEEP_SKY, SKY)
        rnd = random.Random(t)
        motes(l, [(rnd.uniform(12, 96), 35 + rnd.uniform(-12, 12), rnd.uniform(1, 2.1), rnd.uniform(.4, 1)) for _ in range(10)], DEEP_SKY, SKY)
        out.append(soften(l, 7))
    save("cold_star", out)
    out = []
    for t in range(9):
        l = Light(200, 200)
        k = 1 - t / 9
        r = np.hypot(l.x - 100, l.y - 100)
        l.glow(np.exp(-(r / (24 - t * 1.5)) ** 2) * k, np.exp(-(r / (54 - t * 2)) ** 2) * k, DEEP_SKY, SKY)
        if t < 6:
            spark(l, 100, 100, 80 - t * 11, DEEP_SKY, SKY, 1 - t / 6)
        ring(l, 100, 100, 12 + 56 * ease(t / 8), 11 + 50 * ease(t / 8), 4 * k + .5, DEEP_SKY, SKY, k ** 1.2)
        rnd = random.Random(31)
        motes(l, [(100 + np.cos(a) * f * ease((t + 1) / 8), 100 + np.sin(a) * f * ease((t + 1) / 8) + t * t * .3, rnd.uniform(1.2, 2.8), k) for a, f in [(rnd.uniform(0, 6.28), rnd.uniform(34, 86)) for _ in range(22)]], DEEP_SKY, SKY)
        out.append(soften(l, 10))
    save("cold_star_hit", out)
    out = []
    for t in range(8):
        l, rnd = Light(300, 200), random.Random(100 + t)
        bolt(l, rnd, (20, 100), (280, 100), 2.0, .75, 1, .17)
        bolt(l, rnd, (20, 100), (280, 100), 3.6, 1, 4, .13)
        out.append(soften(l, 6))
    save("spark_bolt", out)
    f, out = drawn("spark", 9), []
    for t in range(14):
        l, rnd = Light(260, 260), random.Random(200 + t)
        k = np.clip(1.3 - t / 11, 0, 1)
        r = np.hypot(l.x - 130, l.y - 130)
        l.glow(np.zeros((260, 260)), np.exp(-(r / (66 + t * 3)) ** 2) * .8 * k, DEEP_SKY, SKY)
        put(l, bright(big(f[(0, 4, 1, 5, 6, 2, 0, 4, 1, 6, 5, 2, 7, 7)[t]], 1.12 * (.6 + .4 * ease((t + 1) / 3)) * (1 - max(0, t - 9) * .09)), .6 if t < 2 else 0), 130, 130, k)
        for _ in range(4 if t < 11 else 2):
            a, far = rnd.uniform(0, 6.28), rnd.uniform(74, 116)
            bolt(l, rnd, (130 + np.cos(a) * 26, 130 + np.sin(a) * 26), (130 + np.cos(a) * far, 130 + np.sin(a) * far), 1.7, k, 1, .24)
        ring(l, 130, 130, 20 + 92 * ease(t / 9), 20 + 92 * ease(t / 9), 4 * k + .4, DEEP_SKY, SKY, max(0, 1 - t / 9))
        out.append(soften(l, 10))
    save("spark_node", out)


def cloud_pictures():
    """the thunder cloud, twice dark and twice lit, in the grey of a storm"""
    f = [big(x, 1.18) for x in drawn("storm_cloud", 9)]
    box = f[0].getbbox()
    o = []
    for i, shine in ((0, 0), (1, 0), (2, 1), (3, 1)):
        q = np.asarray(f[i].crop((box[0], max(0, box[1] - 4), box[2], box[3] + 2))).astype(np.float32).copy()
        grey = q[..., :3].mean(2, keepdims=True)
        light = np.clip((q[..., :3].max(2, keepdims=True) - 170) / 70, 0, 1) if shine else 0
        q[..., :3] = (grey * np.array([.84, .95, 1.2]) * .56 + q[..., :3] * .12 + 2) * (1 - light) + q[..., :3] * light
        o.append(Image.fromarray(np.clip(q, 0, 255).astype("uint8")))
    return o


def strike(l, rnd, top, x, y, age, thick=4.2):
    """one thunderbolt with what it does to the ground"""
    if age < 5:
        k = (1, 1, .75, .45, .2)[age]
        bolt(l, rnd, (top[0], top[1]), (x, y), thick * (1.25, 1, .7, .45, .3)[age], k, 5 if age < 2 else 2, .12)
        r = np.hypot((l.x - x) / 74, (l.y - y) / 27)
        l.glow(np.exp(-(r * 1.6) ** 2) * k, np.exp(-r ** 2) * k, DEEP_SKY, SKY)
        if age < 3:
            spark(l, x, y - 3, 70 - age * 18, DEEP_SKY, SKY, k)
    if age < 9:
        q = age / 9
        ring(l, x, y, 14 + 78 * ease(q), 5 + 27 * ease(q), 5 * (1 - q) + .8, DEEP_SKY, SKY, (1 - q) ** 1.2)
        r2 = random.Random(int(x))
        motes(l, [(x + r2.uniform(-1, 1) * 62 * ease(q), y - r2.uniform(10, 74) * ease(q) + 34 * q * q, r2.uniform(1.2, 2.5), 1 - q) for _ in range(13)], DEEP_SKY, SKY)
    if age < 16:
        for n in range(3):  # small sparks run on over the ground
            if (age + n) % 3 == 0:
                a = rnd.uniform(0, 6.28)
                line(l, jagged(rnd, (x, y), (x + np.cos(a) * 58, y + np.sin(a) * 20), .3, 3), 1.2, DEEP_SKY, SKY, .8 * (1 - age / 16))


def storm_cloud():
    """A thunder cloud draws together and strikes three times. The place it strikes is 70 above the lower edge."""
    f = cloud_pictures()
    w, h, cx, foot, high, out = 480, 520, 240, 450, 104, []
    hits = [(9, -46, 8), (14, 56, -14), (19, 2, 6)]
    parts = [(-66, -16, .84), (70, -20, .8), (-88, 12, .8), (92, 10, .78), (0, 6, 1.24)]
    for t in range(34):
        l, rnd = Light(w, h), random.Random(300 + t)
        k = ease((t + 1) / 7) * (1 - np.clip((t - 26) / 7, 0, 1))
        flash = max([0] + [(1, .8, .4, .15)[t - b] for b, _, _ in hits if 0 <= t - b < 4])
        r = np.hypot((l.x - cx) / 150, (l.y - foot) / 48)
        l.over((10, 16, 34), np.clip(1.2 - r, 0, 1) * .5 * k)  # its shadow
        ring(l, cx, foot, 136, 44, 2, DEEP_SKY, SKY, k * .55)
        for n in range(36):  # rain
            r2 = random.Random(n)
            x, u = cx + r2.uniform(-150, 150), ((t * .16 + r2.random()) % 1)
            y = high + 46 + u * (foot - high - 46)
            p = l.part(x - 8, y - 22, x + 8, y + 22)
            if p and t > 4:
                p.over((170, 206, 240), np.exp(-((p.x - x + (p.y - y) * .16) / .9) ** 2) * (np.abs(p.y - y) < 15) * .5 * k)
        for b, dx, dy in hits:
            if 0 <= t - b < 16:
                strike(l, rnd, (cx + dx * .4, high + 34), cx + dx, foot + dy, t - b)
        for i, (dx, dy, s) in enumerate(parts):
            come = (1 - ease((t + 1) / 8)) * 90 * np.sign(dx or 1)
            lit = flash > .3 or (t > 5 and (t + i * 3) % 7 == 0)
            im = big(f[2 + t % 2] if lit else f[t // 4 % 2], s)
            q = np.asarray(im).astype(np.float32).copy()
            q[..., :3] = np.clip(q[..., :3] * (.74 + .09 * i) + flash * np.array([44, 70, 104]), 0, 255)
            put(l, Image.fromarray(q.astype("uint8")), cx + dx + come + 3 * np.sin(t * .3 + i), high + dy + 2 * np.sin(t * .4 + i * 2), k, halo=(40, 60, 110), wide=9)
        if flash:
            r = np.hypot((l.x - cx) / 180, (l.y - high - 26) / 60)
            l.glow(np.exp(-(r * 2) ** 2) * flash * .5, np.exp(-r ** 2) * flash * .55, DEEP_SKY, SKY)
        out.append(soften(l, 12))
    save("storm_cloud", out)


def eye_of_the_storm():
    """A wheel of thunder clouds turns above him, the lightning strikes all around, in the middle it is still.
    His feet are 130 above the lower edge."""
    f = cloud_pictures()
    w, h, cx, foot, high = 860, 680, 430, 550, 150
    many, out = 15, []
    order = [0, 5, 10, 3, 8, 13, 1, 6, 11, 4, 9, 14, 2, 7, 12]
    hits = []
    for n, o in enumerate(order):
        a = 6.283 * o / 15 + .2
        hits.append((9 + int(n * 1.35), a))
    end = 32
    for t in range(44):
        l, rnd = Light(w, h), random.Random(500 + t)
        k = ease((t + 1) / 8) * (1 - np.clip((t - 36) / 7, 0, 1))
        flash = max([0] + [(1, .7, .3)[t - b] for b, _ in hits if 0 <= t - b < 3]) if t < end else max(0, 1 - (t - end) / 5)
        r = np.hypot((l.x - cx) / 350, (l.y - foot) / 120)
        l.over((8, 12, 30), np.clip(1.25 - r, 0, 1) * .5 * k)
        # the signs on the ground: a still ring around him, a wild one outside
        ring(l, cx, foot, 96, 33, 2.2, DEEP_SKY, SKY, k)
        for n in range(2):
            pts = [(cx + np.cos(a) * (292 + rnd.uniform(-7, 7)), foot + np.sin(a) * (100 + rnd.uniform(-4, 4))) for a in np.linspace(0, 6.283, 46)]
            line(l, pts, 1.6, DEEP_SKY, SKY, k * .55)
        clouds = []
        for n in range(many):
            for lane, (rx, ry, s, speed) in enumerate(((322, 62, .8, .085), (214, 38, .6, .13))):
                a = 6.283 * n / many * (1 if lane == 0 else 1.5) + t * speed + lane * .3
                if lane and n >= 10:
                    continue
                clouds.append((np.sin(a) - lane * .1, cx + np.cos(a) * rx * (1.25 - .25 * ease(t / 8)), high + np.sin(a) * ry + lane * 6, s * (.86 + .16 * np.sin(a)), n + lane * 20, np.sin(a)))
        clouds.sort()

        def draw(some):
            for _, x, y, s, n, depth in some:
                lit = (t + n * 5) % 11 < 1 or flash > .8 and n % 3 == t % 3
                q = np.asarray(big(f[2 + t % 2] if lit else f[(t // 4 + n) % 2], s)).astype(np.float32).copy()
                q[..., :3] = np.clip(q[..., :3] * (.86 + .24 * depth) + flash * np.array([30, 50, 80]), 0, 255)
                put(l, Image.fromarray(q.astype("uint8")), x, y, k, halo=(30, 46, 96), wide=8)

        draw([c for c in clouds if c[5] < 0])
        # light falls through the eye
        d = np.abs(l.x - cx) / (54 + (l.y - high) * .1)
        l.glow(np.exp(-(d * 2) ** 2) * .16 * k * (l.y > high) * (l.y < foot - 235), np.exp(-d ** 2) * .42 * k * np.clip((l.y - high) / 50, 0, 1) * (1 - .82 * np.clip((l.y - foot + 250) / 50, 0, 1)) * np.where(l.y < foot, 1, np.exp(-((l.y - foot) / 16) ** 2)), DEEP_SKY, SKY)
        for b, a in sorted(hits, key=lambda q: np.sin(q[1])):
            if 0 <= t - b < 16:
                x, y = cx + np.cos(a) * 258, foot + np.sin(a) * 88
                strike(l, rnd, (cx + np.cos(a) * 292, high + np.sin(a) * 52 + 18), x, y, t - b, 4.4)
        if t >= end:  # all of them once more, together
            for n in range(9):
                a = 6.283 * n / 9 + .5
                if t - end < 9:
                    strike(l, rnd, (cx + np.cos(a) * 280, high + np.sin(a) * 50 + 18), cx + np.cos(a) * 226, foot + np.sin(a) * 78, t - end, 5.2)
            q = (t - end) / 9
            if q < 1:
                ring(l, cx, foot, 96 + 290 * ease(q), 33 + 92 * ease(q), 11 * (1 - q) + 1, DEEP_SKY, SKY, (1 - q) ** 1.2)
        draw([c for c in clouds if c[5] >= 0])
        out.append(soften(l, 14))
    save("eye_of_the_storm", out)


def gust():
    """The wind rushes to the right in three waves; he stands at the left edge, his hands at half the height."""
    f, out = drawn("gust", 9), []
    w, h, cy = 640, 300, 150
    lanes = [(0, -46, .95, 0), (2, 44, 1.0, 1), (4, -4, 1.5, 0)]
    for t in range(22):
        l = Light(w, h)
        for n in range(24):  # fast thin lines, wider and wider
            rnd = random.Random(n)
            late, y, long = rnd.uniform(0, 9), rnd.uniform(-1, 1), rnd.uniform(90, 210)
            u = (t - late) / 11
            if 0 <= u <= 1:
                x = 20 + u * 560
                stab(l, x - long, cy + y * (18 + (x - long) * .16), x, cy + y * (18 + x * .18), 2.6 * np.sin(np.pi * u) + .3, (70, 120, 170), (196, 230, 250), np.sin(np.pi * u) * .8)
        for born, y, s, turn in lanes:
            age = t - born
            if 0 <= age < 15:
                i, frac = divmod(age / 1.9, 1)
                i = int(i)
                k = min(1, (age + 1) / 2) * (1 - np.clip((age - 10) / 5, 0, 1))
                x = 130 * s + age * 25
                for j, kk in ((i, 1 - frac * .5), (i + 1, frac)):
                    if j < 8:
                        im = big(f[j], s)
                        im = im.transpose(Image.FLIP_TOP_BOTTOM) if turn else im
                        put(l, im, x, cy + y * (1 + age * .03), k * kk * .92, halo=(150, 214, 250), wide=7)
        for n in range(3):  # rings of pressed air
            q = (t - n * 3) / 12
            if 0 <= q < 1:
                ring(l, 70 + 470 * ease(q), cy, 12 + 26 * q, 34 + 92 * ease(q), 5 * (1 - q) + .8, (80, 130, 180), (214, 240, 255), (1 - q) ** 1.1 * .9)
        rnd = random.Random(9)
        for n in range(20):  # torn leaves
            late, y, r, c = rnd.uniform(0, 9), rnd.uniform(-1, 1), rnd.uniform(3.5, 6), rnd.choice(((126, 200, 80), (70, 150, 70), (214, 190, 90)))
            u = (t - late) / 12
            if 0 <= u <= 1:
                px, py, th = 40 + u * 560, cy + y * (24 + u * 108) + 12 * np.sin(u * 9 + n), u * 14 + n
                p = l.part(px - 12, py - 12, px + 12, py + 12)
                if p:
                    a, b = (p.x - px) * np.cos(th) + (p.y - py) * np.sin(th), -(p.x - px) * np.sin(th) + (p.y - py) * np.cos(th)
                    p.over(c, np.clip((1 - np.abs(a) / (r * 1.5) - np.abs(b) / (r * .6)) * 3, 0, 1) * np.clip((1 - u) * 5, 0, 1))
        out.append(soften(l, 16))
    save("gust", out)


# ---------------------------------------------------------------- Liora

def second_breath():
    """Wings of light come down, close around the fallen friend and open again as they stand up.
    The friend's feet are 60 above the lower edge."""
    f, out = drawn("second_breath", 9), []
    w, h, cx, foot = 460, 520, 230, 460
    order = [0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 4, 4, 5, 6, 7, 8, 8, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    rnd = random.Random(2)
    feathers = [(rnd.uniform(-150, 150), rnd.uniform(0, 26), rnd.uniform(5, 9), rnd.uniform(0, 6.28)) for _ in range(26)]
    opened = 16
    for t in range(38):
        l = Light(w, h)
        gone = np.clip((t - 28) / 9, 0, 1)
        k = ease((t + 1) / 6) * (1 - gone)
        d = np.abs(l.x - cx) / (52 + 26 * np.exp(-((t - opened) / 4) ** 2) + (l.y / h) * 26)
        l.glow(np.exp(-(d * 1.8) ** 2) * .3 * k, np.exp(-d ** 2) * .6 * k * np.clip(l.y / 130, 0, 1) * np.where(l.y < foot, 1, np.exp(-((l.y - foot) / 15) ** 2)), AMBER, GOLD)
        ring(l, cx, foot, 104 * ease((t + 1) / 6), 35 * ease((t + 1) / 6), 2.4, AMBER, GOLD, k)
        ring(l, cx, foot, 76 * ease((t + 1) / 6), 25 * ease((t + 1) / 6), 1.4, AMBER, GOLD, k * .8)
        for n in range(10):
            a = 6.283 * n / 10 + t * .06
            motes(l, [(cx + np.cos(a) * 90, foot + np.sin(a) * 30, 2.6, k)], AMBER, GOLD)
        for lag in (0, 3, 6):  # the breath itself
            q = (t - opened - lag) / 10
            if 0 <= q < 1:
                ring(l, cx, foot, 34 + 172 * ease(q), 11 + 44 * ease(q), 7 * (1 - q) + 1, AMBER, GOLD, (1 - q) ** 1.2)
        i = order[min(t, len(order) - 1)]
        y = foot - 178 + 78 * ease(t / 9) - 46 * ease((t - opened + 2) / 14)
        size = 1.36 + .16 * np.exp(-((t - opened - 2) / 3) ** 2)
        im = bright(big(f[i], size), .3 * np.exp(-((t - opened) / 2) ** 2))
        put(l, im, cx, y, min(1, (t + 1) / 6) * (1 - gone) * (.94 if t < 7 else .8), halo=(255, 214, 110), wide=13)
        if 0 <= t - opened < 6:
            r = np.hypot(l.x - cx, l.y - foot + 92)
            q = 1 - (t - opened) / 6
            l.glow(np.exp(-(r / 46) ** 2) * q * .8, np.exp(-(r / 104) ** 2) * q * .8, AMBER, GOLD)
            spark(l, cx, foot - 92, 130 * q, AMBER, GOLD, q)
        for x, late, r, a in feathers:  # white feathers float down
            age = t - late
            if 0 <= age < 24:
                px, py, th = cx + x + 13 * np.sin(age * .35 + a), foot - 330 + age * 13, .7 * np.sin(age * .35 + a) + .5
                p = l.part(px - 20, py - 20, px + 20, py + 20)
                if p:
                    s, q = (p.x - px) * np.cos(th) + (p.y - py) * np.sin(th), -(p.x - px) * np.sin(th) + (p.y - py) * np.cos(th)
                    shape = np.clip((1 - (s / (r * 1.6)) ** 2 - (q / (r * .5)) ** 2) * 3, 0, 1)
                    p.over((226, 176, 90), np.clip((1 - (s / (r * 1.6 + 1.4)) ** 2 - (q / (r * .5 + 1.4)) ** 2) * 3, 0, 1) * (1 - gone) * min(1, age / 3))
                    p.over((255, 252, 238), shape * (1 - gone) * min(1, age / 3))
        r3, things = random.Random(8), []
        for _ in range(38):
            x, late, up, r = r3.uniform(-110, 110), r3.uniform(8, 28), r3.uniform(6, 12), r3.uniform(1.2, 2.8)
            age = t - late
            if 0 <= age < 14:
                things.append((cx + x + 5 * np.sin(age * .5 + x), foot + 6 - age * up, r, 1 - age / 14))
        motes(l, things, AMBER, GOLD)
        out.append(soften(l, 14))
    save("second_breath", out)


ALL = dict(sun_spear=sun_spear, war_cry=war_cry, ground_breaker=ground_breaker, poisoned_blades=poisoned_blades, magic_arrow=magic_arrow, split_arrow=split_arrow,
           pinning_shot=pinning_shot, arrow_rain=arrow_rain, great_hunt=great_hunt, flask=flask, spark=spark_bolt, storm_cloud=storm_cloud,
           eye_of_the_storm=eye_of_the_storm, gust=gust, second_breath=second_breath)
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        ALL[name]()
