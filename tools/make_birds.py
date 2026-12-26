"""Birds in flight, drawn in code: a small body in three dimensions whose wings
beat, seen from above and a little from behind like everything else.

    python3 tools/make_birds.py

docs/samples/birds/<name>.png   eight pictures side by side: one beat of the wings, flying to the right.
The last one is the glide. Four pixels to a game pixel.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "samples", "birds")  # designs only, until they are chosen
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
    small = s.im.resize((side, side), Image.BOX)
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


if __name__ == "__main__":
    main()
