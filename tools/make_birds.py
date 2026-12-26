"""Birds in flight, drawn in code: a small body in three dimensions whose wings
beat, seen from above and a little from behind like everything else.

    python3 tools/make_birds.py

assets/environments/birds/<name>.png   eight pictures side by side: one beat of the wings, flying to the right.
The last one is the glide. Four pixels to a game pixel.
assets/environments/birds/<name>_sit.png   four pictures from the side: standing, looking back, pecking, about to fly;
the feet stand 8 pixels above the lower edge.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "environments", "birds")
BIG = 6  # drawn so much larger first
FRAMES = 8

# span and length in texture pixels; wing = how deep the wing is, sweep = how far back the tips point,
# fingers = spread feathers at the tips, tail: how long, how wide, forked or not; beak and neck lengths
KINDS = {
    "swallow": dict(span=76, long=34, body=7.5, wing=13, sweep=20, fingers=0, tail=(20, 9, 1), beak=3, neck=2,
                    back=(44, 62, 104), wings=(34, 44, 74), tips=(20, 24, 40), belly=(232, 214, 190), head=(40, 58, 104), throat=(176, 74, 44), bill=(30, 28, 30)),
    "finch": dict(span=60, long=30, body=9, wing=15, sweep=8, fingers=0, tail=(13, 8, 0.4), beak=4, neck=1,
                  back=(150, 104, 62), wings=(98, 70, 48), tips=(48, 38, 34), belly=(216, 184, 142), head=(190, 84, 56), throat=(206, 100, 66), bill=(96, 84, 72)),
    "dove": dict(span=94, long=46, body=12, wing=22, sweep=10, fingers=0, tail=(20, 19, 0), beak=5, neck=4,
                 back=(222, 222, 226), wings=(206, 208, 218), tips=(164, 170, 188), belly=(244, 242, 238), head=(236, 236, 238), throat=(214, 206, 214), bill=(202, 142, 122)),
    "raven": dict(span=124, long=60, body=13.5, wing=27, sweep=12, fingers=5, tail=(26, 18, -0.6), beak=11, neck=6,
                  back=(48, 48, 60), wings=(38, 38, 50), tips=(22, 22, 31), belly=(42, 42, 54), head=(46, 46, 60), throat=(54, 54, 70), bill=(26, 26, 30)),
    "hawk": dict(span=152, long=64, body=15, wing=33, sweep=6, fingers=6, tail=(28, 26, -0.3), beak=6, neck=3,
                 back=(134, 86, 50), wings=(116, 74, 46), tips=(56, 40, 34), belly=(222, 190, 146), head=(160, 108, 66), throat=(222, 194, 154), bill=(214, 170, 70), bars=True),
    "heron": dict(span=176, long=76, body=14, wing=36, sweep=8, fingers=5, tail=(17, 14, 0), beak=19, neck=17,
                  back=(140, 156, 168), wings=(126, 142, 156), tips=(50, 58, 74), belly=(206, 212, 212), head=(228, 230, 226), throat=(214, 218, 214), bill=(208, 160, 74), legs=(150, 126, 74)),
    "ember": dict(span=112, long=54, body=12, wing=25, sweep=16, fingers=5, tail=(30, 16, 0.7), beak=7, neck=4,
                  back=(64, 36, 34), wings=(58, 32, 32), tips=(232, 104, 32), belly=(120, 48, 30), head=(76, 38, 34), throat=(236, 140, 46), bill=(40, 30, 28), glow=True),
}
TILT = math.radians(52)  # how steeply one looks down


def flat(p):
    x, y, z = p
    return np.array([x, y * math.sin(TILT) - z * math.cos(TILT)])


def mix(a, b, k):
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def lit(c, k):
    return tuple(int(min(255, max(0, v * k))) for v in c) + (255,)


class Sheet:
    def __init__(self, side):
        self.im = Image.new("RGBA", (side * BIG, side * BIG))
        self.d = ImageDraw.Draw(self.im)
        self.mid = side * BIG / 2

    def shape(self, pts, c):
        q = [tuple(self.mid + v * BIG for v in flat(p)) for p in pts]
        self.d.polygon(q, fill=c)

    def ball(self, p, rx, ry, c):
        x, y = self.mid + flat(p) * BIG
        self.d.ellipse((x - rx * BIG, y - ry * BIG, x + rx * BIG, y + ry * BIG), fill=c)


def wing(s, k, side, up, bend, lift):
    """One wing: arm feathers, hand feathers, and the small ones that cover them."""
    half = k["span"] / 2
    a, b = up, up + bend  # how high the arm and the hand are held
    root = np.array([k["long"] * 0.10, side * k["body"] * 0.42, lift + 2])
    arm = half * 0.44
    hand = half - arm
    elbow = root + np.array([k["wing"] * 0.16, side * arm * math.cos(a), arm * math.sin(a)])
    tip = elbow + np.array([-k["sweep"], side * hand * math.cos(b), hand * math.sin(b)])
    light = 1.0 + 0.24 * math.sin(a) * (1 if side > 0 else -1) + (0.05 if side < 0 else -0.05)
    n_arm, n_hand = 8, 9
    feathers = []
    for i in range(n_arm + n_hand):
        if i < n_arm:
            t = i / n_arm
            at, far = root + (elbow - root) * t, k["wing"] * (1.0 - 0.06 * t)
            away = np.array([-1.0, side * 0.06 * t, 0])
            c = mix(k["wings"], k["tips"], 0.16)
        else:
            t = (i - n_arm) / (n_hand - 1)
            at = elbow + (tip - elbow) * t * (0.80 if k["fingers"] else 0.9)
            far = k["wing"] * (0.94 - 0.12 * t) + (half * 0.16 * t if k["fingers"] else half * 0.10 * t)
            turn = t ** 1.3 * (1.18 if k["fingers"] else 1.02)
            out = (tip - elbow) / np.linalg.norm(tip - elbow)
            away = np.array([-math.cos(turn), 0, 0]) + out * math.sin(turn)
            c = mix(k["wings"], k["tips"], 0.3 + 0.7 * t ** 0.8)
        feathers.append((at, away / np.linalg.norm(away), far, c, i))
    across = (tip - root) / np.linalg.norm(tip - root)
    for at, away, far, c, i in feathers:
        w = (half / (n_arm + n_hand)) * (0.72 if k["fingers"] and i > n_arm + 3 else 1.05)
        end = at + away * far
        pts = [at - across * w, at + across * w, end + across * w * 0.55 - away * far * 0.10, end, end - across * w * 0.7 - away * far * 0.12]
        s.shape(pts, lit(c, light * (0.90 if i % 2 else 1.04)))
        if k.get("bars"):
            for q in (0.55, 0.75):
                m = at + away * far * q
                s.shape([m - across * w, m + across * w, m + across * w - away * 1.6, m - across * w - away * 1.6], lit(c, light * 0.72))
    for j, (q, bright) in enumerate(((0.56, 1.12), (0.34, 1.26))):  # coverts, brighter towards the front
        pts = [root, elbow, elbow + (tip - elbow) * 0.72, elbow + (tip - elbow) * 0.62 + np.array([-k["wing"] * q * 0.7, 0, 0]),
               elbow + np.array([-k["wing"] * q * 1.05, 0, 0]), root + np.array([-k["wing"] * q, 0, 0])]
        s.shape(pts, lit(k["wings"], light * bright))
    for line, (q, bright) in enumerate(((0.50, 0.80), (0.30, 1.44))):  # rows of small rounded feathers
        n = round(half / 5)
        for i in range(n):
            t = (i + 0.5 * (line % 2)) / n
            p = root + (elbow - root) * (t / 0.44) if t < 0.44 else elbow + (tip - elbow) * ((t - 0.44) / 0.56 * 0.7)
            s.shape([p + (-k["wing"] * q + 1.5, -1.6, 0), p + (-k["wing"] * q + 1.5, 1.6, 0), p + (-k["wing"] * q - 1.4, 0.4, 0)], lit(k["wings"], light * bright))
    s.shape([root, elbow, tip, elbow + np.array([-1.6, 0, 0]), root + np.array([-1.8, 0, 0])], lit(k["wings"], light * 1.48))


def bird(k, frame):
    side = 4 * math.ceil((max(k["span"] * 1.6, k["long"] * 1.9) + 14) / 4)
    k = {**k, "body": k["body"] * 1.42}
    s = Sheet(side)
    ph = frame / (FRAMES - 1) * math.tau
    glide = frame == FRAMES - 1
    up = 0.16 if glide else 0.12 + 0.82 * math.cos(ph)
    bend = -0.10 if glide else -0.62 * math.cos(ph + 0.9) * 0.8 - 0.1
    lift = 0 if glide else -3.0 * math.cos(ph)
    L, B = k["long"], k["body"]
    wing(s, k, -1, up, bend, lift)
    tl, tw, fork = k["tail"]
    base = -L * 0.36
    for i in range(7):  # the tail, a fan of feathers
        t = i / 6 * 2 - 1
        far = tl * (1 + fork * (abs(t) - 0.5) * 0.9)
        e = np.array([base - far, t * tw * 0.62, lift])
        s.shape([(base + 5, t * 2, lift), (base - far * 0.5, t * tw * 0.42 - 1.8, lift), e + (0.6, -1.5, 0), e + (0.6, 1.5, 0), (base - far * 0.5, t * tw * 0.42 + 1.8, lift)], lit(mix(k["wings"], k["tips"], 0.45), 0.92 if i % 2 else 1.08))
    if "legs" in k:
        for o in (-1.6, 1.6):
            s.shape([(base, o - 0.9, lift), (base, o + 0.9, lift), (base - tl - 17, o + 0.9, lift), (base - tl - 17, o - 0.9, lift)], lit(k["legs"], 1))
    steps = 46
    for ring, c, k2 in ((1.0, k["belly"], 0.82), (0.86, k["back"], 0.96), (0.52, k["back"], 1.22)):  # the body, belly first
        for i in range(steps + 1):
            t = i / steps
            r = B / 2 * math.sin(math.pi * min(1, 0.10 + 0.86 * t)) ** 0.62 * ring
            x = -L * 0.42 + L * 0.78 * t
            s.ball((x, 0, lift + (3.0 if ring < 1 else -0.6) * (1.2 if ring < 0.6 else 0.8)), r, r * 0.92, lit(c, k2))
    neck, hr = k["neck"], B * 0.36
    hx = L * 0.36 + neck
    for i in range(9):
        t = i / 8
        s.ball((L * 0.26 + (hx - L * 0.26) * t, 0, lift + 1), B * (0.40 - 0.10 * t), B * (0.38 - 0.10 * t), lit(mix(k["back"], k["throat"], t), 1.02))
    s.shape([(hx + hr * 0.5, -hr * 0.42, lift + 1), (hx + hr + k["beak"], 0, lift), (hx + hr * 0.5, hr * 0.5, lift + 1)], lit(k["bill"], 1.05))
    s.ball((hx, 0, lift + 0.4), hr * 1.12, hr, lit(k["throat"], 0.94))
    s.ball((hx, 0, lift + 2.0), hr * 1.02, hr * 0.8, lit(k["head"], 1.14))
    s.ball((hx + hr * 0.42, 0, lift + 0.2), 1.25, 1.25, (14, 12, 14, 255))
    wing(s, k, 1, up, bend, lift)
    return finish(s.im, side)


def finish(big, side):
    small = big.resize((side, side), Image.BOX)
    a = np.asarray(small, np.float32)
    solid = a[..., 3] > 110
    rgb = a[..., :3]
    rgb = np.round(rgb / 7) * 7  # few colours, like the painted sprites
    out = np.zeros_like(a)
    out[..., :3], out[..., 3] = rgb, solid * 255
    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
    grown = im.getchannel("A").filter(ImageFilter.MaxFilter(3))
    rim = Image.new("RGBA", im.size, (18, 15, 20, 255))
    rim.putalpha(grown)
    return Image.alpha_composite(rim, im)


# from the side: how long the body, how thick, how long the legs and the neck, how large the head, how upright
SITTING = {"swallow": (30, 11, 3, 1, 9, 0.5), "finch": (25, 14, 5, 0, 11, 0.5), "dove": (40, 20, 7, 4, 12, 0.35), "raven": (54, 24, 11, 5, 17, 0.35),
           "hawk": (56, 27, 9, 2, 18, 0.95), "heron": (58, 22, 40, 34, 13, 0.3), "ember": (48, 21, 10, 4, 15, 0.4)}


def sit(name, pose):
    k = KINDS[name]
    long, thick, legs, neck, head, up = SITTING[name]
    side = 4 * math.ceil((long * 1.9 + legs + neck + 24) / 4)
    im = Image.new("RGBA", (side * BIG, side * BIG))
    d = ImageDraw.Draw(im)

    def at(x, y):
        return ((side / 2 + x) * BIG, (side - 9 + y) * BIG)

    def poly(pts, c):
        d.polygon([at(*p) for p in pts], fill=c)

    def ball(x, y, r, c, ry=None):
        (x0, y0), (x1, y1) = at(x - r, y - (ry or r)), at(x + r, y + (ry or r))
        d.ellipse((x0, y0, x1, y1), fill=c)
    if pose == 2:
        up = -0.45 if name != "heron" else 0.0
    if pose == 3:
        legs, up = legs * 0.6, up * 0.6
    ax, ay = math.cos(up), -math.sin(up)  # along the body, towards the chest
    nx, ny = ay, -ax  # towards the back
    if ny > 0:
        nx, ny = -nx, -ny
    cx, cy = 0.0, -legs - thick * 0.42

    def on(a, b):
        """a along the body, b towards the back"""
        return cx + ax * a + nx * b, cy + ay * a + ny * b
    leg = k.get("legs", mix(k["bill"], (120, 92, 70), 0.5))
    for o, shade in ((3.2, 0.7), (-1.2, 1.0)):
        w = 1.0 if thick < 18 else 1.6
        knee = legs * 0.5
        poly([(o - w, -legs - thick * 0.2), (o + w, -legs - thick * 0.2), (o + w * 0.8 - legs * 0.05, -knee), (o + w * 0.8, 0), (o - w * 0.8, 0), (o - w * 0.8 - legs * 0.05, -knee)], lit(leg, shade))
        poly([(o - 2.4 * w, 0.6), (o + 4.2 * w, 0.6), (o + w, -1.6)], lit(leg, shade))
    tl, tw, fork = k["tail"]
    for i, q in enumerate((0.9, 1.0)):  # tail
        far = tl * (1 + max(0, fork) * 0.3) * q
        b = thick * (0.10 - 0.18 * i)
        poly([on(-long * 0.30, b + thick * 0.14), on(-long * 0.42 - far, b + tw * 0.10 - thick * 0.05), on(-long * 0.42 - far, b - tw * 0.16 - thick * 0.05), on(-long * 0.30, b - thick * 0.14)], lit(mix(k["wings"], k["tips"], 0.6), 0.85 + 0.25 * i))
    n = 40
    for c, bright, size, off in ((k["belly"], 0.80, 1.0, 0.0), (k["belly"], 1.0, 0.86, 0.03), (k["back"], 1.0, 0.80, 0.17)):
        for i in range(n + 1):
            t = i / n
            r = thick / 2 * math.sin(math.pi * (0.10 + 0.80 * t)) ** 0.7 * size
            x, y = on(long * (t * 0.80 - 0.42), off * thick)
            ball(x, y, r, lit(c, bright))
    hx, hy = on(long * 0.36, thick * 0.30)
    if pose == 2:
        tx, ty = hx + head * 0.35 + neck * 0.55, min(-head * 0.5 - k["beak"] * 0.4, hy + head * 0.5 + neck * 0.8)
    else:
        tx, ty = hx + (0.10 + 0.25 * (neck > 10)) * neck + head * 0.06, hy - neck * 0.95 - head * 0.30 + (2 if pose == 3 else 0)
    for i in range(15):  # the neck, bent like an S when it is long
        t = i / 14
        bow = math.sin(t * math.tau) * neck * 0.12
        x, y = hx + (tx - hx) * t - bow, hy + (ty - hy) * t
        ball(x, y, (thick * 0.36 if neck < 10 else thick * 0.20) * (1 - t) + head * (0.46 if neck < 10 else 0.32) * t, lit(mix(k["belly"], k["throat"], min(1, t * 1.6)), 1.0))
    look = -1 if pose == 1 else 1
    drop = 0.75 if pose == 2 else 0.0
    bx, by = math.cos(drop) * look, math.sin(drop) + 0.06
    px, py = -by, bx
    r = head / 2
    poly([(tx + bx * r * 0.6 + px * r * 0.42, ty + by * r * 0.6 + py * r * 0.42), (tx + bx * (r + k["beak"] * 0.95), ty + by * (r + k["beak"] * 0.95) + 0.6), (tx + bx * r * 0.6 - px * r * 0.42, ty + by * r * 0.6 - py * r * 0.42)], lit(k["bill"], 1.1))
    ball(tx, ty, r, lit(k["throat"], 0.95))
    ball(tx - bx * r * 0.10, ty - r * 0.20, r * 0.93, lit(k["head"], 1.10), r * 0.80)
    ball(tx + bx * r * 0.42, ty - r * 0.12 + by * r * 0.3, max(1.2, r * 0.17), (12, 10, 12, 255))
    if thick > 13:
        ball(tx + bx * r * 0.42 + 0.5, ty - r * 0.12 + by * r * 0.3 - 0.6, 0.6, (240, 236, 220, 255))
    lift = thick * 0.35 if pose == 3 else 0.0  # the folded wing, feather over feather
    for i in range(7):
        t = i / 6
        c = mix(k["tips"], k["wings"], t ** 0.8)
        far = -long * (0.62 - 0.36 * t) - (4 if k["fingers"] else 6) * (1 - t)
        poly([on(long * 0.22, thick * (0.30 - 0.1 * t) + lift), on(far, thick * (0.05 - 0.10 * t) + lift * 1.7), on(far + long * 0.10, thick * (-0.10 - 0.10 * t) + lift * 1.2), on(long * 0.20, thick * (0.02 - 0.05 * t) + lift * 0.4)], lit(c, 0.92 + (0.16 if i % 2 else 0) + 0.1 * t))
    for i in range(round(long / 5)):
        x, y = on(long * (0.17 - 0.44 * i / round(long / 5)), thick * 0.13 + lift * 0.6)
        ball(x, y, 1.5, lit(k["wings"], 1.4))
    return finish(im, side)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or KINDS:
        pics = [bird(KINDS[name], i) for i in range(FRAMES)]
        half = 0  # as small as the widest beat allows, with the body in the middle
        for p in pics:
            x0, y0, x1, y1 = p.getbbox()
            half = max(half, *(abs(v - p.width / 2) for v in (x0, y0, x1, y1)))
        cut = p.width // 2 - math.ceil((half + 2) / 2) * 2
        pics = [p.crop((cut, cut, p.width - cut, p.width - cut)) for p in pics]
        w = pics[0].width
        strip = Image.new("RGBA", (w * FRAMES, w))
        for i, p in enumerate(pics):
            strip.paste(p, (i * w, 0))
        strip.save(os.path.join(OUT, name + ".png"))
        pics = [sit(name, i) for i in range(4)]
        boxes = [p.getbbox() for p in pics]
        wide = max(max(abs(b[0] - p.width / 2), abs(b[2] - p.width / 2)) for b, p in zip(boxes, pics))
        half = math.ceil((wide + 2) / 2) * 2
        high = math.ceil((pics[0].height - min(b[1] for b in boxes) + 2) / 2) * 2
        strip = Image.new("RGBA", (half * 8, high))
        for i, p in enumerate(pics):
            assert min(b[1] for b in boxes) > 0
            strip.paste(p.crop((p.width // 2 - half, p.height - high, p.width // 2 + half, p.height)), (i * half * 2, 0))
        strip.save(os.path.join(OUT, name + "_sit.png"))


if __name__ == "__main__":
    main()
