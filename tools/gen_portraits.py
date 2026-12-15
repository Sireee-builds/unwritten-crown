"""Detailed character illustrations (96x144), drawn entirely in code.

Run from the repository root:  python3 tools/gen_portraits.py
Requires: Pillow, numpy

Same layer order and colour keys as the in-game sprite (see
gen_characters.py), so the illustration follows every appearance choice:
  class_back -> hair_back -> body -> outfit | class -> face -> class_over -> hair_front -> weapon
Single frame per layer. Output: assets/characters/portrait/...
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw

import gen_characters as gc
from gen_characters import (ASHEN, BOOT, BROWN, CAPE, DARK_CLOTH, EMBER, FOREST, GOLD, JERKIN, LEATHER,
                            LINEN, MAIL, METAL, ROBE, SHADOW, SLATE, TABARD, WOOD, hair, skin)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "characters", "portrait")
W, H = 96, 144
CX = 48.0
OUTLINE = (22, 16, 22)
LIGHT = np.array([-0.6, -0.5, 0.62])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
YY, XX = np.mgrid[0:H, 0:W] + 0.5

P = {
    "masculine": dict(sh=20.5, wa=14.0, hip=15.0, arm=4.5, hrx=15.6, jaw=1.0),
    "feminine": dict(sh=17.0, wa=11.2, hip=16.0, arm=3.8, hrx=14.6, jaw=0.0),
    "neutral": dict(sh=18.8, wa=12.8, hip=15.2, arm=4.1, hrx=15.1, jaw=0.5),
}
HEAD_CY, HEAD_RY = 27.0, 18.0
SHOULDER_Y, WAIST_Y, HIP_Y, CROTCH_Y = 50.0, 72.0, 82.0, 86.0
HAND_Y, FOOT_Y = 88.0, 139.0


# ---------------------------------------------------------------------------
# primitives
# ---------------------------------------------------------------------------
def ellipse(cx, cy, rx, ry):
    return ((XX - cx) / rx) ** 2 + ((YY - cy) / ry) ** 2 <= 1


def capsule(x0, y0, x1, y1, r0, r1=None):
    r1 = r0 if r1 is None else r1
    px, py = XX - x0, YY - y0
    dx, dy = x1 - x0, y1 - y0
    t = np.clip((px * dx + py * dy) / (dx * dx + dy * dy), 0, 1)
    r = r0 + (r1 - r0) * t
    return (px - t * dx) ** 2 + (py - t * dy) ** 2 <= r * r


def poly(pts):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon([(float(x), float(y)) for x, y in pts], fill=255)
    return np.array(m) > 0


def level(d, x, y):
    """Light amount to ramp index 1..4, dithered at the boundaries."""
    v = (d + 0.05) * 3.4  # roughly 0..4
    base = int(math.floor(v))
    frac = v - base
    if frac > 0.7 and BAYER[int(y) % 4][int(x) % 4] < (frac - 0.7) * 3:
        base += 1
    return max(1, min(4, base))


def lit(nx, ny, bias=0.0):
    nx, ny = max(-0.99, min(0.99, nx)), max(-0.99, min(0.99, ny))
    nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
    return float(np.dot(LIGHT, [nx, ny, nz])) + bias


class Img:
    def __init__(self):
        self.px = [[None] * W for _ in range(H)]

    def put(self, x, y, c):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < W and 0 <= y < H and c is not None:
            self.px[y][x] = c

    def get(self, x, y):
        return self.px[int(y)][int(x)] if 0 <= x < W and 0 <= y < H else None

    def fill(self, mask, fn):
        for y, x in zip(*np.nonzero(mask)):
            self.put(x, y, fn(x + 0.5, y + 0.5))

    def mask(self, colors=None):
        if colors is None:
            return np.array([[c is not None for c in row] for row in self.px])
        return np.array([[c in colors for c in row] for row in self.px])

    def line(self, pts, c, step=0.35):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
            for i in range(n + 1):
                t = i / n
                self.put(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, c)

    def dashes(self, pts, c, on=2, off=2, only_on=None):
        k = 0
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0)))
            for i in range(n):
                t = i / n
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                if k % (on + off) < on and (only_on is None or self.get(x, y) in only_on):
                    self.put(x, y, c)
                k += 1

    def outline(self, color, protect=None):
        f = self.mask()
        pad = np.pad(f, 1)
        grow = np.zeros_like(f)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            grow |= pad[1 + dy:1 + dy + H, 1 + dx:1 + dx + W]
        edge = grow & ~f
        if protect is not None:
            edge &= ~protect
        for y, x in zip(*np.nonzero(edge)):
            self.px[y][x] = color

    def inner_edges(self, region_colors, color):
        """Darken pixels of one material that border a different material."""
        m = self.mask(region_colors)
        out = []
        for y, x in zip(*np.nonzero(m)):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                c = self.get(x + dx, y + dy)
                if c is not None and c not in region_colors:
                    out.append((x, y))
                    break
        for x, y in out:
            self.px[y][x] = color

    def image(self):
        img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        p = img.load()
        for y in range(H):
            for x in range(W):
                if self.px[y][x] is not None:
                    p[x, y] = (*self.px[y][x], 255)
        return img


def cyl(ramp, cx, half, bias=0.0, ny=-0.15):
    return lambda x, y: ramp[level(lit((x - cx) / max(1.0, half), ny, bias), x, y)]


def sph(ramp, cx, cy, rx, ry, bias=0.0):
    return lambda x, y: ramp[level(lit((x - cx) / rx, (y - cy) / ry, bias), x, y)]


def K(fn):
    """A ramp-like accessor for keyed colours."""
    return [fn(i) for i in range(5)]


SKIN, HAIRK = K(skin), K(hair)


# ---------------------------------------------------------------------------
# body geometry
# ---------------------------------------------------------------------------
def torso_pts(p, grow=0.0, top=SHOULDER_Y - 1, bottom=HIP_Y + 1):
    sh, wa, hip = p["sh"] + grow, p["wa"] + grow, p["hip"] + grow
    return [(CX - sh + 4, top), (CX + sh - 4, top), (CX + sh, top + 5), (CX + sh - 1.5, top + 12),
            (CX + wa, WAIST_Y), (CX + hip, bottom), (CX - hip, bottom), (CX - wa, WAIST_Y),
            (CX - sh + 1.5, top + 12), (CX - sh, top + 5)]


def arm_pts(p, side):
    sx = CX + side * (p["sh"] - 2.2)
    return (sx, SHOULDER_Y + 4, sx + side * 3.2, HAND_Y - 4)


def arm(p, side, grow=0.0, y0=0, y1=999):
    x0, ya, x1, yb = arm_pts(p, side)
    m = capsule(x0, ya, x1, yb, p["arm"] + grow, p["arm"] * 0.8 + grow)
    return m & (YY >= y0) & (YY <= y1)


def leg(p, side, grow=0.0, y0=0, y1=999):
    x = CX + side * 7.2
    m = capsule(x, CROTCH_Y - 4, x + side * 0.8, FOOT_Y - 5, 6.4 + grow, 4.4 + grow)
    return m & (YY >= y0) & (YY <= y1)


def foot(side, grow=0.0):
    return ellipse(CX + side * 8.6, FOOT_Y - 1.5, 6.4 + grow, 3.6 + grow * 0.6)


def head(p):
    return ellipse(CX, HEAD_CY, p["hrx"], HEAD_RY) | (ellipse(CX, HEAD_CY + 8, p["hrx"] - 3 + p["jaw"], 10) & (YY > HEAD_CY))


# ---------------------------------------------------------------------------
# body (skin)
# ---------------------------------------------------------------------------
def body(p):
    s = Img()
    for side in (-1, 1):
        s.fill(leg(p, side), cyl(SKIN, CX + side * 7.6, 6.4))
        s.fill(foot(side), sph(SKIN, CX + side * 8.6, FOOT_Y - 2, 6.4, 3.6))
    s.fill(poly(torso_pts(p)), lambda x, y: SKIN[level(lit((x - CX) / (p["sh"] + 2), -0.1), x, y)])
    neck = poly([(CX - 6, 38), (CX + 6, 38), (CX + 7, SHOULDER_Y + 1), (CX - 7, SHOULDER_Y + 1)])
    s.fill(neck, lambda x, y: SKIN[2 if y < 45 else level(lit((x - CX) / 9, -0.1), x, y)])
    torso_m = s.mask()
    for side in (-1, 1):
        x0, ya, x1, yb = arm_pts(p, side)
        s.fill(arm(p, side), cyl(SKIN, (x0 + x1) / 2, p["arm"] + 1))
        hand(s, x1, HAND_Y - 1, side)
        am = arm(p, side)
        for y, x in zip(*np.nonzero(am)):  # crease where the arm meets the body
            if torso_m[y][x - side] and not am[y][x - side] and y > SHOULDER_Y + 6:
                s.px[y][x] = SKIN[1]
    for side in (-1, 1):  # ears with an inner fold
        ex = CX + side * (p["hrx"] - 0.5)
        s.fill(ellipse(ex, 30, 3.2, 5), sph(SKIN, ex, 30, 3.2, 5, -0.1))
        s.line([(ex + side * 0.5, 28), (ex + side * 0.8, 32)], SKIN[1])
    s.fill(head(p), sph(SKIN, CX, HEAD_CY, p["hrx"], HEAD_RY + 4))
    for x in range(int(CX - 6), int(CX + 6)):  # shadow under the jaw
        s.put(x, 44 + (abs(x - CX) > 4), SKIN[1])
    for side in (-1, 1):  # collarbones
        s.line([(CX + side * 3, SHOULDER_Y + 2), (CX + side * 11, SHOULDER_Y + 0.5)], SKIN[2])
    s.outline(SKIN[0])
    return s


def hand(s, x, y, side):
    m = ellipse(x, y, 4.0, 4.6)
    s.fill(m, sph(SKIN, x, y - 1, 4, 4.6))
    for i in (-1.5, 0, 1.5):  # finger separations
        s.line([(x + i, y + 1.5), (x + i, y + 4)], SKIN[1])
    s.line([(x - side * 3.2, y - 2), (x - side * 3.6, y + 1)], SKIN[2])  # thumb


# ---------------------------------------------------------------------------
# faces
# ---------------------------------------------------------------------------
SCLERA = (236, 230, 222)
IRIS = [(40, 26, 22), (78, 52, 40), (110, 76, 56)]
PUPIL = (14, 10, 12)
GLINT = (255, 255, 255)


def eye(s, cx, cy, side, shape):
    rx, ry = 3.4, {"bright": 2.8, "calm": 2.0, "sharp": 1.7, "gentle": 3.0}[shape]
    m = ellipse(cx, cy, rx, ry)
    if shape == "sharp":  # outer corner lifted
        m &= ~((YY < cy - 0.6 + (XX - cx) * side * 0.35) & (YY < cy))
    s.fill(m, lambda x, y: SCLERA)
    ix = cx + side * -0.4
    s.fill(ellipse(ix, cy + 0.3, 2.0, min(2.4, ry + 0.4)) & m, lambda x, y: IRIS[1] if y > cy else IRIS[0])
    s.put(ix, cy + 0.3, PUPIL)
    s.put(ix - 0.6, cy + 0.6, PUPIL)
    s.put(ix - 1.0, cy - 0.9, GLINT)
    if shape in ("bright", "gentle"):
        s.put(ix + 0.8, cy + 1.2, IRIS[2])
    # upper lid: a dark line over the top of the eye
    top = cy - ry - (0.0 if shape != "calm" else -1.2)
    s.line([(cx - rx, cy - 0.3), (cx - rx * 0.4, top), (cx + rx * 0.4, top), (cx + rx, cy - 0.3)], SKIN[0])
    if shape == "calm":  # heavy lid covers the top of the iris
        s.line([(cx - rx + 0.6, top + 1), (cx + rx - 0.6, top + 1)], SKIN[2])
    if shape == "gentle":  # lashes at the outer corner
        s.put(cx + side * (rx + 0.6), cy - 1.2, SKIN[0])
        s.put(cx + side * (rx + 1.3), cy - 2.0, SKIN[0])
    s.line([(cx - rx * 0.6, cy + ry + 0.8), (cx + rx * 0.6, cy + ry + 0.8)], SKIN[2])  # lower lid


def brow(s, cx, y, side, shape):
    if shape == "bright":
        pts = [(cx - side * 3.6, y + 0.5), (cx, y - 1.2), (cx + side * 3.8, y)]
    elif shape == "calm":
        pts = [(cx - side * 3.6, y), (cx + side * 3.8, y)]
    elif shape == "sharp":
        pts = [(cx - side * 3.4, y + 1.6), (cx + side * 1.0, y - 0.2), (cx + side * 3.8, y - 1.0)]
    else:
        pts = [(cx - side * 3.6, y + 0.8), (cx - side * 0.5, y - 1.4), (cx + side * 3.6, y - 0.4)]
    s.line(pts, HAIRK[1])
    s.line([(a, b + 1) for a, b in pts[:-1]] + [pts[-1]], HAIRK[2])


def face(shape):
    s = Img()
    ey = 31.0
    for side in (-1, 1):
        ex = CX + side * 6.6
        eye(s, ex, ey, side, shape)
        brow(s, CX + side * 6.4, ey - 6.0, -side, shape)
    # nose: shadow down the right side, lit tip, nostrils
    s.line([(CX + 1.2, 31.5), (CX + 1.8, 36.0)], SKIN[2])
    s.put(CX - 0.5, 36.5, SKIN[4])
    s.put(CX - 1.6, 37.5, SKIN[1])
    s.put(CX + 1.6, 37.5, SKIN[1])
    # mouth
    my = 41.0
    corner = {"bright": -1.0, "calm": 0.0, "sharp": 0.4, "gentle": -0.7}[shape]
    s.line([(CX - 4, my + corner), (CX - 2, my), (CX + 2, my), (CX + 4, my + corner)], SKIN[1])
    s.line([(CX - 1.5, my + 1.4), (CX + 1.5, my + 1.4)], SKIN[4])  # lower lip catch-light
    s.line([(CX - 2, my - 1.1), (CX + 2, my - 1.1)], SKIN[2])
    if shape == "gentle":
        for side in (-1, 1):
            for dx in (0, 1, 2):
                s.put(CX + side * (9 + dx), 36 + (dx % 2), SKIN[2])
    return s


# ---------------------------------------------------------------------------
# hair
# ---------------------------------------------------------------------------
def hair_fn(cx=CX, cy=20.0, rx=19.0, ry=19.0, crown=(CX, 6.0), density=34.0):
    def f(x, y):
        d = lit((x - cx) / rx, (y - cy) / ry)
        i = level(d, x, y)
        theta = math.atan2(y - crown[1], x - crown[0])
        dist = math.hypot(x - crown[0], y - crown[1])
        if math.sin(theta * density + dist * 0.15) > 0.72 and i > 1:
            i -= 1  # strand shadows radiating from the crown
        if 9 < dist < 15 and x < cx - 2 and math.sin(theta * density) > -0.2:
            i = 4 if BAYER[int(y) % 4][int(x) % 4] < 0.7 else 3  # sheen
        return HAIRK[i]
    return f


def cap(p, fringe, side_y=33.0, top=6.0, extra=3.6):
    m = ellipse(CX, 24.5, p["hrx"] + extra, 24.5 - top)
    xs = np.abs(XX - CX)
    edge = p["hrx"] - 2.0
    line = np.where(xs < 9, fringe, np.where(xs < edge, fringe + (xs - 9) * 1.8, side_y))
    return m & (YY <= line)


def locks(tips, base_y, width=4.0):
    """Pointed locks hanging from base_y to each (x, tip_y)."""
    m = np.zeros((H, W), bool)
    for x, ty in tips:
        m |= poly([(x - width, base_y), (x + width, base_y), (x + 0.6, ty), (x - 0.6, ty)])
    return m


def hair_style(p, style):
    front, back = Img(), Img()
    hf = hair_fn()
    if style == "short":
        m = cap(p, 20.5, 30) | locks([(CX - 9, 25), (CX - 3.5, 24), (CX + 2, 25.5), (CX + 7.5, 24)], 18)
        front.fill(m, hf)
    elif style == "messy":
        spikes = np.zeros((H, W), bool)
        for x, ty, w in ((CX - 14, 7, 5), (CX - 8, 2, 5), (CX - 1, 0.5, 5), (CX + 6, 1.5, 5), (CX + 12, 5, 5), (CX + 17, 13, 4), (CX - 18, 14, 4)):
            spikes |= poly([(x - w, 14), (x + w, 14), (x + w * 0.2, ty), (x - w * 0.2, ty)])
        m = cap(p, 21.0, 32, top=5) | spikes | locks([(CX - 10, 27), (CX - 4, 25), (CX + 1, 27.5), (CX + 6, 25), (CX + 11, 27)], 18, 3.4)
        front.fill(m, hf)
    elif style == "long":
        m = cap(p, 19.5, 34)
        for side in (-1, 1):
            x_in, x_out = CX + side * (p["hrx"] - 1.0), CX + side * (p["hrx"] + 5.0)
            m |= poly([(x_in, 22), (x_out, 22), (x_out + side * 1.5, 72), (x_in + side * 1.0, 66)])
        m |= locks([(CX - 7, 24), (CX + 6, 23.5)], 17, 4.2)
        front.fill(m, hf)
        mass = poly([(CX - 22, 24), (CX + 22, 24), (CX + 24, 76), (CX + 12, 82), (CX, 78), (CX - 12, 82), (CX - 24, 76)])
        back.fill(mass, hair_fn(CX, 44, 26, 40, (CX, 6), 22))
    elif style == "ponytail":
        m = cap(p, 17.5, 29) | locks([(CX - 6, 21), (CX + 3, 20)], 15, 3)
        front.fill(m, hair_fn(crown=(CX + 14, 14)))
        tail = capsule(CX + 17, 22, CX + 22, 70, 6.5, 2.5) | ellipse(CX + 17, 22, 7, 7)
        back.fill(tail, hair_fn(CX + 20, 44, 8, 26, (CX + 17, 18), 26))
        tie = ellipse(CX + 17.5, 25, 3.2, 2.2)
        back.fill(tie, lambda x, y: EMBER[3] if x < CX + 17 else EMBER[1])
    elif style == "braid":
        m = cap(p, 19.0, 33)
        front.fill(m, hair_fn(crown=(CX - 6, 6)))
        front.line([(CX - 6, 7), (CX - 6.5, 17)], HAIRK[1])  # side part
        for i in range(12):  # braid lobes over the left shoulder
            bx = CX - p["hrx"] - 1 + (2.4 if i % 2 else -2.4) - i * 0.25
            by = 36 + i * 4.2
            front.fill(ellipse(bx, by, 4.4, 3.0), sph(HAIRK, bx - 1, by - 1, 4.4, 3.0))
            front.line([(bx - 3.5, by + 1.5), (bx + 3.5, by - 1.5) if i % 2 else (bx + 3.5, by + 1.5)], HAIRK[1])
        tie_y = 36 + 12 * 4.2
        front.fill(ellipse(CX - p["hrx"] - 4, tie_y - 1, 3, 1.8), lambda x, y: EMBER[3])
        front.fill(poly([(CX - p["hrx"] - 7, tie_y), (CX - p["hrx"] - 1, tie_y), (CX - p["hrx"] - 4, tie_y + 7)]), hf)
    elif style == "shaved":
        m = cap(p, 16.0, 26.0, top=8.5, extra=0.2) & head(p)
        front.fill(m, lambda x, y: HAIRK[2] if BAYER[int(y) % 4][int(x) % 4] < 0.45 else None)
        return front, back
    protect = head(p) & (YY > 22)
    front.outline(HAIRK[0], protect)
    back.outline(HAIRK[0])
    return front, back


# ---------------------------------------------------------------------------
# clothing pieces
# ---------------------------------------------------------------------------
def r_fill(s, mask, ramp, cx, half, bias=0.0):
    s.fill(mask, cyl(ramp, cx, half, bias))


def trousers(s, p, ramp, y0=CROTCH_Y - 8, y1=FOOT_Y - 10):
    for side in (-1, 1):
        r_fill(s, leg(p, side, 1.2, y0, y1), ramp, CX + side * 7.6, 8)
        # knee crease and a fold
        kx = CX + side * 7.6
        s.line([(kx - 3, 110), (kx + 1, 112), (kx + 3, 111)], ramp[1])
        s.line([(kx + side * 4, 96), (kx + side * 2, 101)], ramp[2])
    s.line([(CX, CROTCH_Y - 2), (CX, y1)], ramp[0])


def boots(s, p, ramp, top=118.0, cuff=True, laces=False):
    for side in (-1, 1):
        cx = CX + side * 8.2
        m = leg(p, side, 1.6, top, 999) | foot(side, 1.0)
        r_fill(s, m, ramp, cx, 8)
        if cuff:
            for x in range(int(cx - 8), int(cx + 9)):
                for y in (int(top), int(top) + 1, int(top) + 2):
                    if s.get(x, y) in ramp:
                        s.put(x, y, ramp[4] if y == int(top) else ramp[3])
        if laces:
            for y in range(int(top) + 5, int(FOOT_Y) - 5, 3):
                s.line([(cx - 2, y), (cx + 2, y + 2)], ramp[1])
                s.line([(cx + 2, y), (cx - 2, y + 2)], ramp[1])
        for x in range(int(cx - 7), int(cx + 8)):  # sole
            if s.get(x, FOOT_Y + 1) in ramp:
                s.put(x, FOOT_Y + 1, ramp[0])


def tunic(s, p, ramp, bottom=96.0, flare=3.0, neck="v"):
    pts = torso_pts(p, 1.2)
    pts = pts[:5] + [(CX + p["hip"] + 1.2 + flare, bottom), (CX - p["hip"] - 1.2 - flare, bottom)] + pts[7:]
    m = poly(pts)
    if neck == "v":
        m &= ~poly([(CX - 5, SHOULDER_Y - 2), (CX + 5, SHOULDER_Y - 2), (CX, SHOULDER_Y + 7)])
    s.fill(m, lambda x, y: ramp[level(lit((x - CX) / (p["sh"] + 4), -0.1), x, y)])
    for fx in (-6, 4):  # vertical folds below the belt
        s.line([(CX + fx, 78), (CX + fx * 1.4, bottom - 1)], ramp[2])
    for side in (-1, 1):  # folds pulling toward the armpits
        s.line([(CX + side * (p["sh"] - 6), 56), (CX + side * (p["wa"] - 1), 66)], ramp[2])


def sleeves(s, p, ramp, to_y, cuff=None):
    for side in (-1, 1):
        x0, ya, x1, yb = arm_pts(p, side)
        r_fill(s, arm(p, side, 1.4, 0, to_y), ramp, (x0 + x1) / 2, p["arm"] + 3)
        ey = SHOULDER_Y + 18  # elbow fold
        if to_y > ey:
            s.line([(x0 + side * -2, ey), (x0 + side * 2, ey + 2)], ramp[1])
        if cuff:
            for x in range(int(min(x0, x1) - 7), int(max(x0, x1) + 8)):
                for y in (int(to_y) - 1, int(to_y)):
                    if s.get(x, y) in ramp:
                        s.put(x, y, cuff[3] if y == int(to_y) - 1 else cuff[2])


def belt(s, p, ramp, y=74.0, h=4, buckle=METAL):
    for yy in range(int(y), int(y) + h):
        for x in range(W):
            if s.get(x, yy) is not None and abs(x - CX) < p["hip"] + 6:
                s.put(x, yy, ramp[3] if yy == int(y) else ramp[2] if yy < y + h - 1 else ramp[1])
    if buckle:
        bx = CX - 3
        for yy in range(int(y) - 1, int(y) + h + 1):
            for x in range(int(bx), int(bx) + 6):
                edge = yy in (int(y) - 1, int(y) + h) or x in (int(bx), int(bx) + 5)
                s.put(x, yy, buckle[3 if x < bx + 3 else 2] if edge else ramp[1])
        s.put(bx + 3, y + h / 2, buckle[4])


def stitch_edge(s, ramp, color):
    """Stitches just inside the border of a material."""
    m = s.mask(ramp)
    pts = []
    for y, x in zip(*np.nonzero(m)):
        if ((y + x) % 3 == 0) and any(s.get(x + dx * 2, y + dy * 2) not in ramp
                                      for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            if all(s.get(x + dx, y + dy) in ramp for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                pts.append((x, y))
    for x, y in pts:
        s.put(x, y, color)


def patch(s, x0, y0, w, h, ramp, thread):
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            if s.get(x, y) is not None:
                s.put(x, y, ramp[3] if (x // 2 + y) % 3 else ramp[2])
    for x in range(x0, x0 + w, 2):
        s.put(x, y0, thread)
        s.put(x + 1, y0 + h - 1, thread)
    for y in range(y0, y0 + h, 2):
        s.put(x0, y, thread)
        s.put(x0 + w - 1, y + 1, thread)


def finish(s):
    s.outline(OUTLINE)
    return s


ROPE = [(40, 30, 18), (110, 92, 60), (140, 118, 80), (170, 146, 104), (196, 174, 132)]
SHIRT = [(70, 72, 76), (150, 152, 158), (178, 182, 188), (204, 208, 212), (226, 230, 234)]


def outfit(p, oid):
    s = Img()
    if oid == "patched_tunic":
        trousers(s, p, DARK_CLOTH)
        boots(s, p, BOOT, 118, laces=True)
        tunic(s, p, BROWN, 98, 3.5)
        sleeves(s, p, BROWN, SHOULDER_Y + 22, cuff=BROWN)
        for x in range(int(CX - p["hip"] - 4), int(CX + p["hip"] + 5)):  # frayed hem
            if (x * 7) % 5 == 0 and s.get(x, 97) in BROWN:
                s.put(x, 97, None) if False else s.put(x, 98, BROWN[1])
        for x in range(W):  # twisted rope belt
            for y in (74, 75, 76):
                if s.get(x, y) is not None and abs(x - CX) < p["hip"] + 5:
                    s.put(x, y, ROPE[3] if (x + y) % 3 == 0 else ROPE[2] if (x + y) % 3 == 1 else ROPE[1])
        s.line([(CX + 4, 77), (CX + 5, 86)], ROPE[2])
        s.line([(CX + 6, 77), (CX + 8, 84)], ROPE[1])
        patch(s, int(CX - 12), 58, 7, 6, ASHEN, BROWN[0])
        patch(s, int(CX + 3), 86, 6, 5, [(0,) * 3, (60, 70, 60), (84, 96, 82), (104, 116, 100), (120, 132, 116)], BROWN[0])
        patch(s, int(CX + 4), 108, 6, 6, BROWN, DARK_CLOTH[0])
        stitch_edge(s, BROWN, BROWN[1])
    elif oid == "farmhand":
        trousers(s, p, FOREST)
        boots(s, p, BOOT, 120)
        tunic(s, p, LINEN, 82, 0, neck="v")
        sleeves(s, p, LINEN, SHOULDER_Y + 16, cuff=LINEN)
        bib = poly([(CX - 9, 61), (CX + 9, 61), (CX + p["hip"] + 1.5, 86), (CX - p["hip"] - 1.5, 86)])
        s.fill(bib, lambda x, y: FOREST[level(lit((x - CX) / (p["sh"] + 4), -0.1), x, y)])
        for side in (-1, 1):  # straps with buttons
            sx = CX + side * 7
            s.line([(sx, SHOULDER_Y - 1), (sx, 61)], FOREST[3])
            s.line([(sx + 1, SHOULDER_Y - 1), (sx + 1, 61)], FOREST[2])
            s.put(sx, 62, METAL[4])
            s.put(sx + 1, 62, METAL[2])
        pocket = poly([(CX - 5, 66), (CX + 5, 66), (CX + 5, 73), (CX - 5, 73)])
        s.fill(pocket, lambda x, y: FOREST[2])
        s.dashes([(CX - 5, 66), (CX + 5, 66), (CX + 5, 73), (CX - 5, 73), (CX - 5, 66)], FOREST[4], 1, 1)
        patch(s, int(CX - 11), 108, 6, 6, BROWN, FOREST[0])
    elif oid == "traveler":
        trousers(s, p, LEATHER)
        boots(s, p, BOOT, 114, laces=True)
        tunic(s, p, ASHEN, 94, 2.0)
        sleeves(s, p, ASHEN, HAND_Y - 6, cuff=ASHEN)
        cape = ellipse(CX, 54, p["sh"] + 6, 17) & (YY >= SHOULDER_Y - 3) & ~(np.abs(XX - CX) < 6)
        s.fill(cape, lambda x, y: SLATE[level(lit((x - CX) / (p["sh"] + 8), (y - 56) / 22), x, y)])
        for fx in (-14, -9, 9, 14):  # cape folds
            s.line([(CX + fx, 58), (CX + fx * 1.15, 70)], SLATE[1])
        hood = ellipse(CX, 46, 13, 5) & (YY > 44)
        s.fill(hood, lambda x, y: SLATE[level(lit((x - CX) / 14, 0.3), x, y)])
        for x in range(int(CX - 8), int(CX + 8)):  # scarf
            for y in range(44, 49):
                s.put(x, y, EMBER[3] if (x + y) % 4 else EMBER[2])
        s.fill(poly([(CX + 2, 48), (CX + 6, 48), (CX + 5, 60), (CX + 2, 58)]), lambda x, y: EMBER[2])
        s.fill(ellipse(CX - 7, 52, 2.2, 2.2), sph(GOLD, CX - 7.5, 51.5, 2.2, 2.2))  # clasp
        belt(s, p, LEATHER, 75)
    elif oid == "laborer":
        trousers(s, p, DARK_CLOTH)
        boots(s, p, BOOT, 118)
        tunic(s, p, SHIRT, 84, 0)
        sleeves(s, p, SHIRT, SHOULDER_Y + 24, cuff=SHIRT)
        vest = poly(torso_pts(p, 2.0, SHOULDER_Y - 1, 86)) & (np.abs(XX - CX) > 4.5)
        s.fill(vest, lambda x, y: LEATHER[level(lit((x - CX) / (p["sh"] + 4), -0.1), x, y)])
        for y in range(56, 84, 6):  # buttons on the vest edge
            s.put(CX - 6, y, METAL[3])
        stitch_edge(s, LEATHER, LEATHER[1])
        belt(s, p, DARK_CLOTH, 79, buckle=GOLD)
        s.fill(ellipse(CX + 12, 88, 4, 4), sph(LEATHER, CX + 11, 87, 4, 4))  # pouch
        s.line([(CX + 9, 86), (CX + 15, 86)], LEATHER[1])
    return finish(s)


# ---------------------------------------------------------------------------
# class looks
# ---------------------------------------------------------------------------
def mail(s, mask):
    """Chainmail: rings as a staggered pattern of light and dark pixels."""
    for y, x in zip(*np.nonzero(mask)):
        nx = (x + 0.5 - CX) / 20
        base = level(lit(nx, -0.1), x, y)
        ring = (x + (y // 2) % 2) % 2 == 0
        s.put(x, y, MAIL[min(4, base + 1)] if ring and y % 2 == 0 else MAIL[max(1, base - 1)] if not ring else MAIL[base])


def plate(s, mask, cx, half, ridge=True):
    s.fill(mask, lambda x, y: METAL[min(4, level(lit((x - cx) / half, -0.1), x, y) + (1 if ridge and abs(x - cx) < 1 else 0))])


def rivets(s, pts):
    for x, y in pts:
        s.put(x, y, METAL[4])
        s.put(x + 1, y + 1, METAL[1])


def class_gear(p, cid):
    s, back, over = Img(), Img(), Img()
    if cid == "warrior":
        trousers(s, p, DARK_CLOTH)
        boots(s, p, LEATHER, 116)
        for side in (-1, 1):  # greaves
            gx = CX + side * 8.2
            plate(s, leg(p, side, 1.9, 112, 132), gx, 7)
        skirt = poly([(CX - p["hip"] - 2, 76), (CX + p["hip"] + 2, 76), (CX + p["hip"] + 5, 98), (CX - p["hip"] - 5, 98)])
        mail(s, skirt)
        sleeves(s, p, MAIL, SHOULDER_Y + 26)
        mail(s, s.mask(MAIL))
        chest = poly(torso_pts(p, 1.6, SHOULDER_Y - 1, 78))
        plate(s, chest, CX, p["sh"] + 2)
        s.line([(CX - p["wa"], 66), (CX, 70), (CX + p["wa"], 66)], METAL[1])  # plate edge
        s.line([(CX - p["wa"], 65), (CX, 69), (CX + p["wa"], 65)], METAL[4])
        rivets(s, [(CX - 10, 56), (CX + 9, 56), (CX - 9, 73), (CX + 8, 73)])
        for side in (-1, 1):  # two-plate pauldrons
            px = CX + side * (p["sh"] - 1)
            for k, (py, r) in enumerate(((SHOULDER_Y + 1, 7.5), (SHOULDER_Y + 6, 6.5))):
                m = ellipse(px, py, r + 1, r * 0.7)
                s.fill(m, sph(METAL, px - 2, py - 2, r + 1, r * 0.7))
                s.line([(px - r, py + r * 0.5), (px + r, py + r * 0.5)], METAL[1])
            rivets(s, [(px - 1, SHOULDER_Y)])
        for side in (-1, 1):  # gauntlets
            x0, ya, x1, yb = arm_pts(p, side)
            plate(s, arm(p, side, 1.8, HAND_Y - 14, HAND_Y - 4), (x0 + x1) / 2, 6, False)
        belt(s, p, LEATHER, 76, 4, GOLD)
    elif cid == "archer":
        trousers(s, p, LEATHER)
        boots(s, p, BOOT, 112, laces=True)
        tunic(s, p, JERKIN, 94, 2.0)
        sleeves(s, p, JERKIN, SHOULDER_Y + 20, cuff=JERKIN)
        for side in (-1, 1):  # bracers with straps
            x0, ya, x1, yb = arm_pts(p, side)
            r_fill(s, arm(p, side, 1.8, SHOULDER_Y + 22, HAND_Y - 5), LEATHER, (x0 + x1) / 2, 6)
            for yy in (SHOULDER_Y + 25, SHOULDER_Y + 30):
                s.line([(x1 - 5, yy), (x1 + 5, yy)], LEATHER[1])
        stitch_edge(s, JERKIN, JERKIN[1])
        s.line([(CX - 1, SHOULDER_Y + 2), (CX - 1, 72)], JERKIN[1])  # lacing
        for y in range(int(SHOULDER_Y) + 3, 70, 4):
            s.line([(CX - 3, y), (CX + 1, y + 2)], LEATHER[3])
        hood = ellipse(CX, 48, 16, 7) & (YY > 44)
        s.fill(hood, lambda x, y: FOREST[level(lit((x - CX) / 16, 0.4), x, y)])
        s.line([(CX - 12, 51), (CX, 54), (CX + 12, 51)], FOREST[1])
        for i in range(36):  # quiver strap with buckle
            x, y = CX + 14 - i * 0.8, SHOULDER_Y + i * 0.95
            s.put(x, y, LEATHER[1])
            s.put(x + 1, y, LEATHER[3])
            s.put(x + 2, y, LEATHER[2])
        s.fill(ellipse(CX + 1, 64, 2.4, 2), lambda x, y: METAL[3])
        belt(s, p, LEATHER, 76, 4)
        s.fill(ellipse(CX - 13, 84, 4.5, 4), sph(LEATHER, CX - 14, 83, 4.5, 4))
        q = capsule(CX + 18, 40, CX + 8, 76, 5, 4.5)
        back.fill(q, cyl(LEATHER, CX + 13, 7))
        for i, (ax, ay) in enumerate(((CX + 16, 38), (CX + 20, 35), (CX + 24, 38))):  # fletching above the shoulder
            back.line([(ax - 2, ay + 8), (ax, ay)], WOOD[2])
            back.fill(poly([(ax - 2.5, ay + 1), (ax + 2.5, ay + 1), (ax + 0.5, ay - 6)]),
                      lambda x, y, ax=ax: (232, 228, 218) if x < ax else EMBER[3])
        back.outline(OUTLINE)
    elif cid == "mage":
        boots(s, p, BOOT, 128, cuff=False)
        pts = torso_pts(p, 1.2)
        robe = poly(pts[:5] + [(CX + p["hip"] + 9, FOOT_Y - 4), (CX - p["hip"] - 9, FOOT_Y - 4)] + pts[7:])
        s.fill(robe, lambda x, y: ROBE[level(lit((x - CX) / (p["sh"] + 10), -0.1), x, y)])
        for fx in (-14, -8, 7, 13):  # long vertical folds
            s.line([(CX + fx * 0.8, 84), (CX + fx * 1.3, FOOT_Y - 6)], ROBE[1])
            s.line([(CX + fx * 0.8 + 1, 86), (CX + fx * 1.3 + 1, FOOT_Y - 8)], ROBE[3])
        for side in (-1, 1):  # bell sleeves with lining
            x0, ya, x1, yb = arm_pts(p, side)
            sl = capsule(x0, ya, x1 + side * 4, yb + 1, p["arm"] + 2, p["arm"] + 6.5)
            s.fill(sl, cyl(ROBE, (x0 + x1) / 2 + side * 2, 9))
            s.fill(ellipse(x1 + side * 4, yb + 3, 6, 2.2), lambda x, y: EMBER[1])
        collar = poly([(CX - 11, SHOULDER_Y - 2), (CX + 11, SHOULDER_Y - 2), (CX + 6, SHOULDER_Y + 8), (CX, 62), (CX - 6, SHOULDER_Y + 8)])
        s.fill(collar, lambda x, y: ROBE[4] if x < CX else ROBE[3])
        for y in range(62, int(FOOT_Y) - 4):  # gold trim with a dotted pattern
            s.put(CX - 1, y, GOLD[2])
            s.put(CX, y, GOLD[3] if y % 4 else GOLD[1])
            s.put(CX + 1, y, GOLD[1])
        for x in range(W):
            if s.get(x, FOOT_Y - 6) in ROBE:
                s.put(x, FOOT_Y - 6, GOLD[2] if x % 3 else GOLD[1])
                s.put(x, FOOT_Y - 5, GOLD[1])
        belt(s, p, EMBER, 70, 4, None)
        s.fill(poly([(CX + 3, 74), (CX + 7, 74), (CX + 8, 92), (CX + 4, 90)]), lambda x, y: EMBER[2])  # sash tail
        s.put(CX + 6, 92, GOLD[2])
    elif cid == "assassin":
        trousers(s, p, SHADOW)
        boots(s, p, SHADOW, 108)
        tunic(s, p, SHADOW, 92, 1.5)
        sleeves(s, p, SHADOW, HAND_Y - 5)
        for side in (-1, 1):  # bandage wraps on forearms and shins
            x0, ya, x1, yb = arm_pts(p, side)
            for y in range(int(SHOULDER_Y + 22), int(HAND_Y - 5), 3):
                s.line([(x1 - 5, y), (x1 + 5, y + 1.5)], ASHEN[3])
            for y in range(112, 128, 3):
                s.line([(CX + side * 8 - 5, y), (CX + side * 8 + 5, y + 1.5)], ASHEN[2])
        for i in range(30):  # crossed belts with buckles
            s.line([(CX - 14 + i * 0.95, 54 + i), (CX - 13 + i * 0.95, 54 + i)], LEATHER[2])
            s.line([(CX + 14 - i * 0.95, 54 + i), (CX + 13 - i * 0.95, 54 + i)], LEATHER[1])
        rivets(s, [(CX - 1, 68), (CX - 9, 60), (CX + 8, 60)])
        belt(s, p, LEATHER, 80, 3)
        for k in range(3):  # throwing knives on the belt
            s.line([(CX + 8 + k * 3, 78), (CX + 8 + k * 3, 86)], METAL[3])
        m = head(p) & (YY > 35)
        over.fill(m, lambda x, y: SHADOW[level(lit((x - CX) / 16, 0.15), x, y)])
        over.line([(CX - 12, 36), (CX, 37.5), (CX + 12, 36)], SHADOW[4])
        over.line([(CX - 4, 40), (CX - 2, 44)], SHADOW[1])
        over.line([(CX + 4, 40), (CX + 2, 44)], SHADOW[1])
        over.outline(OUTLINE, head(p) & (YY < 35))
    elif cid == "paladin":
        trousers(s, p, MAIL)
        mail(s, s.mask(MAIL))
        boots(s, p, METAL, 114)
        sleeves(s, p, MAIL, SHOULDER_Y + 24)
        mail(s, s.mask(MAIL))
        tunic(s, p, MAIL, 94, 2)
        mail(s, s.mask(MAIL))
        tab = poly([(CX - 11, SHOULDER_Y + 1), (CX + 11, SHOULDER_Y + 1), (CX + 13, 104), (CX - 13, 104)])
        s.fill(tab, lambda x, y: TABARD[level(lit((x - CX) / 16, -0.1), x, y)])
        for (a, b) in (((CX - 11, SHOULDER_Y + 1), (CX - 13, 104)), ((CX + 11, SHOULDER_Y + 1), (CX + 13, 104))):
            s.line([a, b], GOLD[2])
        s.line([(CX - 13, 103), (CX + 13, 103)], GOLD[2])
        sun = [(math.cos(a) * r, math.sin(a) * r) for a in np.linspace(0, 2 * math.pi, 12, endpoint=False) for r in (5, 7.5)]
        s.fill(ellipse(CX, 64, 4, 4), sph(GOLD, CX - 1, 63, 4, 4))
        for i in range(12):  # sun rays
            ang = i / 12 * 2 * math.pi
            s.line([(CX + math.cos(ang) * 5, 64 + math.sin(ang) * 5), (CX + math.cos(ang) * (8 if i % 2 else 6.5), 64 + math.sin(ang) * (8 if i % 2 else 6.5))], GOLD[2] if i % 2 else GOLD[1])
        for side in (-1, 1):
            px = CX + side * (p["sh"] - 1)
            m = ellipse(px, SHOULDER_Y + 3, 8, 5.5)
            s.fill(m, sph(METAL, px - 2, SHOULDER_Y + 1, 8, 5.5))
            s.line([(px - 7, SHOULDER_Y + 6), (px + 7, SHOULDER_Y + 6)], GOLD[1])
        belt(s, p, LEATHER, 78, 4, GOLD)
        cape = poly([(CX - p["sh"] + 2, SHOULDER_Y), (CX + p["sh"] - 2, SHOULDER_Y), (CX + p["sh"] + 5, 128), (CX - p["sh"] - 5, 128)])
        back.fill(cape, lambda x, y: CAPE[level(lit((x - CX) / (p["sh"] + 8), -0.3), x, y)])
        for fx in (-1, 1):
            back.line([(CX + fx * (p["sh"] + 1), 80), (CX + fx * (p["sh"] + 4), 126)], CAPE[1])
        back.outline(OUTLINE)
    return finish(s), back, over


def weapon(p, cid):
    s = Img()
    lx = arm_pts(p, -1)[2]
    rx = arm_pts(p, 1)[2]
    if cid == "warrior":
        bx = lx - 1
        blade = poly([(bx - 2.5, 94), (bx + 2.5, 94), (bx + 2.5, 134), (bx, 140), (bx - 2.5, 134)])
        s.fill(blade, lambda x, y: METAL[4] if x < bx - 0.5 else METAL[3] if x < bx + 1 else METAL[2])
        s.line([(bx, 96), (bx, 130)], METAL[1])  # fuller
        guard = poly([(bx - 9, 91), (bx + 9, 91), (bx + 7, 94), (bx - 7, 94)])
        s.fill(guard, lambda x, y: GOLD[3] if y < 92.5 else GOLD[1])
        for y in range(82, 91):  # wrapped grip
            s.put(bx - 1, y, LEATHER[3] if y % 2 else LEATHER[1])
            s.put(bx, y, LEATHER[2] if y % 2 else LEATHER[1])
        s.fill(ellipse(bx - 0.5, 80, 2.4, 2.4), sph(EMBER, bx - 1, 79, 2.4, 2.4))
        sx, sy, r = rx + 5, 78, 15
        sm = ellipse(sx, sy, r, r + 1)
        def shield(x, y):
            d = math.hypot((x - sx) / r, (y - sy) / (r + 1))
            if d > 0.84:
                return METAL[level(lit((x - sx) / r, (y - sy) / r), x, y)]
            i = level(lit((x - sx) / r * 0.6, (y - sy) / r * 0.6), x, y)
            if int(x - sx + 20) % 7 == 0:
                i = 1  # planks
            elif (int(y) * 3 + int(x)) % 11 == 0:
                i = max(1, i - 1)  # grain
            return WOOD[i]
        s.fill(sm, shield)
        s.fill(ellipse(sx, sy, 4.4, 4.4), sph(GOLD, sx - 1.5, sy - 1.5, 4.4, 4.4))
        for a in np.linspace(0, 2 * math.pi, 10, endpoint=False):
            rivets(s, [(sx + math.cos(a) * (r - 1.8), sy + math.sin(a) * (r - 1.8))])
    elif cid == "archer":
        bx = rx + 9
        for y in range(36, 132):
            t = (y - 84) / 48
            x = bx + 8 * (1 - t * t) - (2.5 if abs(t) > 0.85 else 0) * (abs(t) - 0.85) * 10
            s.fill(ellipse(x, y, 2.0, 1.0), lambda xx, yy: WOOD[3] if xx < x else WOOD[1])
        s.line([(bx - 1, 37), (bx - 1, 131)], (214, 208, 194))
        for y in range(80, 90):  # grip wrap
            s.line([(bx + 6, y), (bx + 10, y)], LEATHER[3] if y % 2 else LEATHER[1])
    elif cid == "mage":
        sx = lx - 1
        for y in range(18, 142):
            s.put(sx - 1, y, WOOD[3])
            s.put(sx, y, WOOD[2])
            s.put(sx + 1, y, WOOD[1])
            if y % 9 < 2:  # carved spiral
                s.put(sx - 1 + (y % 9), y, WOOD[4])
        s.fill(poly([(sx - 6, 22), (sx - 2, 12), (sx, 22)]), lambda x, y: WOOD[2])  # claws holding the crystal
        s.fill(poly([(sx + 6, 22), (sx + 2, 12), (sx, 22)]), lambda x, y: WOOD[1])
        crystal = [(110, 160, 210), (150, 196, 232), (196, 228, 248), (246, 252, 255)]
        cm = poly([(sx, 2), (sx + 4.5, 10), (sx, 19), (sx - 4.5, 10)])
        s.fill(cm, lambda x, y: crystal[3 if x < sx - 1 and y < 10 else 2 if x < sx else 1 if y < 10 else 0])
        for a in np.linspace(0, 2 * math.pi, 14, endpoint=False):  # soft glow
            gx, gy = sx + math.cos(a) * 7.5, 10 + math.sin(a) * 9.5
            if s.get(gx, gy) is None:
                s.put(gx, gy, crystal[1])
    elif cid == "assassin":
        for hx, side in ((lx, -1), (rx, 1)):
            blade = poly([(hx - 1.6, 94), (hx + 1.6, 94), (hx + side * 2.5, 108), (hx + side * 1.0, 112)])
            s.fill(blade, lambda x, y: METAL[4] if x < hx else METAL[2])
            s.line([(hx - 4, 93), (hx + 4, 93)], LEATHER[1])
            s.put(hx, 92, METAL[3])
    elif cid == "paladin":
        mx = lx - 1
        for y in range(62, 100):
            s.put(mx, y, WOOD[2])
            s.put(mx + 1, y, WOOD[1])
        for y in range(90, 100, 2):
            s.line([(mx - 1, y), (mx + 2, y)], LEATHER[2])
        s.fill(ellipse(mx + 0.5, 56, 6, 7), sph(METAL, mx - 1, 54, 6, 7))
        for a in np.linspace(0, 2 * math.pi, 6, endpoint=False):  # flanges
            fx, fy = mx + 0.5 + math.cos(a) * 7, 56 + math.sin(a) * 8
            s.fill(ellipse(fx, fy, 1.8, 1.8), lambda x, y: METAL[4] if x < mx else METAL[2])
        s.fill(ellipse(mx + 0.5, 101, 2, 2), sph(GOLD, mx, 100, 2, 2))
    s.outline(OUTLINE)
    return s


def save(sprite, *parts):
    path = os.path.join(OUT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sprite.image().save(path)


def main():
    for pid, p in P.items():
        save(body(p), "body", f"{pid}.png")
        for oid in gc.OUTFITS:
            save(outfit(p, oid), "outfit", f"{oid}_{pid}.png")
        for cid in gc.CLASSES:
            m, b, o = class_gear(p, cid)
            save(m, "class", f"{cid}_{pid}.png")
            save(b, "class", f"{cid}_{pid}_back.png")
            save(o, "class", f"{cid}_{pid}_over.png")
            save(weapon(p, cid), "weapon", f"{cid}_{pid}.png")
        for hs in gc.HAIRSTYLES:
            f, b = hair_style(p, hs)
            save(f, "hair", f"{hs}_{pid}_front.png")
            save(b, "hair", f"{hs}_{pid}_back.png")
    for fid in gc.FACES:
        save(face(fid), "face", f"{fid}.png")
    print("wrote portrait layers")


if __name__ == "__main__":
    main()
