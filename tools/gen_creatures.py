"""Enemies, combat effects and ability icons, drawn entirely in code.

Run from the repository root:  python3 tools/gen_creatures.py
Requires: Pillow, numpy

Enemy sheets face right (the game mirrors them) and are one row of frames:
  green_slime.png   32x32  x8  idle 0-1, move 2-5, attack 6-7
  wild_boar.png     52x40  x8  idle 0-1, run 2-5, wind-up 6, charge 7
  forest_wolf.png   56x40  x8  idle 0-1, run 2-5, crouch 6, lunge 7
Effects in assets/fx/ and 32x32 ability icons in assets/ui/icons/ability/.
"""
import math
import os
import random

import numpy as np
from PIL import Image

from gen_art import BAYER, OUTLINE, Layer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIGHT = np.array([-0.55, -0.65, 0.52])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

SLIME = [(12, 34, 20), (26, 72, 36), (48, 116, 52), (86, 160, 74), (150, 206, 120)]
BOAR = [(22, 16, 14), (48, 34, 28), (72, 52, 40), (98, 72, 54), (126, 98, 72)]
BRISTLE = [(18, 12, 10), (34, 24, 20), (52, 38, 30)]
WOLF = [(20, 22, 26), (46, 50, 56), (72, 76, 84), (102, 104, 112), (140, 142, 148)]
BELLY = [(120, 118, 114), (162, 158, 150), (196, 192, 182)]
BONE = (226, 218, 198)
EYE_RED = (214, 76, 52)
EMBER = [(60, 18, 14), (142, 57, 53), (196, 92, 56), (240, 150, 70), (252, 220, 140)]
FROST = [(30, 54, 80), (80, 130, 170), (150, 196, 226), (210, 236, 248), (250, 254, 255)]
ARCANE = [(40, 40, 90), (90, 100, 180), (150, 170, 230), (210, 220, 252)]
HOLY = [(120, 92, 50), (197, 163, 106), (236, 210, 150), (252, 242, 210)]
SILVER = [(80, 84, 92), (174, 178, 183), (222, 224, 228), (250, 250, 252)]


def tone(nx, ny, bias=0.0):
    nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
    return float(np.dot(LIGHT, [nx, ny, nz])) * 0.5 + 0.5 + bias


def pick(colors, v, x, y):
    t = min(max(v, 0.0), 0.9999) * (len(colors) - 1)
    i = int(t)
    return colors[min(len(colors) - 1, i + (1 if t - i > BAYER[y % 4][x % 4] else 0))]


def blob(L, cx, cy, rx, ry, colors, bias=0.0):
    m = L.mask_ellipse(cx, cy, rx, ry)

    def f(x, y):
        nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
        r = math.hypot(nx, ny)
        if r > 0.99:
            nx, ny = nx / r * 0.99, ny / r * 0.99
        return pick(colors, tone(nx, ny, bias), x, y)
    L.fill(m, f)


def limb(L, x0, y0, x1, y1, w, color):
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(n + 1):
        t = i / n
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        for dx in range(w):
            L.put(x + dx - w // 2, y, color)


def outline_solid(L, color=OUTLINE):
    f = L.a[:, :, 3] == 255
    pad = np.pad(f, 1)
    grow = np.zeros_like(f)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        grow |= pad[1 + dy:1 + dy + L.h, 1 + dx:1 + dx + L.w]
    L.a[grow & ~f] = (*color, 255)


def strip(frames):
    w, h = frames[0].w, frames[0].h
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f.image(), (i * w, 0))
    return img


def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


# ---------------------------------------------------------------------------
# enemies
# ---------------------------------------------------------------------------
def slime_frame(squash, lift, mouth=False):
    L = Layer(32, 32)
    base = 29 - lift
    ry = 9.5 * squash
    rx = 12.5 / math.sqrt(squash)
    cx, cy = 16, base - ry
    blob(L, cx, cy, rx, ry, SLIME, 0.05)
    for y in range(L.h):  # a darker core seen through the jelly
        for x in range(L.w):
            if L.a[y, x, 3] and math.hypot((x - cx + 2) / rx, (y - cy - 2) / ry) < 0.45 and (x + y) % 2 == 0:
                L.a[y, x, :3] = SLIME[1]
    for (dx, dy) in ((-5, -4), (-4, -5), (-6, -3)):  # wet highlight
        L.put(cx + dx, cy + dy, SLIME[4])
    L.put(cx - 3, cy - 6, (230, 250, 220))
    ey = cy - ry * 0.15
    for ex in (cx - 4, cx + 3):
        L.put(ex, ey, (12, 20, 14))
        L.put(ex + 1, ey, (12, 20, 14))
        L.put(ex, ey + 1, (12, 20, 14))
        L.put(ex + 1, ey + 1, (12, 20, 14))
        L.put(ex, ey, (220, 240, 210))
    if mouth:
        for x in range(cx - 3, cx + 4):
            L.put(x, ey + 4, (12, 20, 14))
        L.put(cx - 1, ey + 5, (12, 20, 14))
        L.put(cx, ey + 5, (12, 20, 14))
    outline_solid(L, (10, 24, 14))
    return L


def green_slime():
    frames = [slime_frame(1.0, 0), slime_frame(0.92, 0),
              slime_frame(0.75, 0), slime_frame(1.18, 4), slime_frame(1.05, 6), slime_frame(0.82, 1),
              slime_frame(0.7, 0, True), slime_frame(1.25, 5, True)]
    return strip(frames)


def boar_frame(phase=None, stance="stand"):
    L = Layer(52, 40)
    ground = 37
    lean = {"stand": 0, "windup": -2, "charge": 3}[stance]
    bob = 0 if phase is None else (1 if phase % 2 else 0)
    bx, by = 22 + lean, 21 - bob
    # legs: far pair first (darker), then near pair
    swing = [0, 0] if phase is None else [[4, -4], [1, -1], [-4, 4], [-1, 1]][phase]
    if stance == "charge":
        swing = [6, -6]
    for far in (True, False):
        col = BOAR[1] if far else BOAR[2]
        off = -1 if far else 1
        hipf, hipb = bx + 9, bx - 9
        sf, sb = (swing[0], swing[1]) if not far else (-swing[0], -swing[1])
        limb(L, hipf + off, by + 5, hipf + off + sf, ground, 3, col)
        limb(L, hipb + off, by + 5, hipb + off + sb, ground, 3, col)
        L.put(hipf + off + sf, ground, BRISTLE[0])
        L.put(hipb + off + sb, ground, BRISTLE[0])
    blob(L, bx, by, 15, 10, BOAR)
    for x in range(bx - 13, bx + 10):  # bristled mane along the back
        h = 2 + int(abs(math.sin(x * 1.7)) * 2) + (2 if x > bx + 2 else 0)
        for k in range(h):
            L.put(x, by - 9 - k + abs(x - bx) // 5, BRISTLE[min(2, k)])
    hx, hy = bx + 15, by + 2 + (1 if stance == "windup" else 0)
    head = L.mask_poly([(hx - 6, hy - 8), (hx + 4, hy - 5), (hx + 11, hy - 1), (hx + 12, hy + 4), (hx + 2, hy + 6), (hx - 6, hy + 6)])
    L.fill(head, lambda x, y: pick(BOAR, 0.72 - (y - hy + 6) / 18 - (x - hx) / 40, x, y))
    for y in range(hy - 1, hy + 4):  # snout disc
        L.put(hx + 12, y, (150, 110, 96))
        L.put(hx + 11, y, (120, 86, 74))
    L.put(hx + 12, hy + 1, (60, 36, 30))
    for i in range(4):  # tusk
        L.put(hx + 7 + i, hy + 4 - i // 2, BONE)
    L.put(hx + 2, hy - 3, EYE_RED if stance != "stand" else (20, 14, 12))
    ear = L.mask_poly([(hx - 4, hy - 7), (hx - 1, hy - 13), (hx + 1, hy - 6)])
    L.fill(ear, lambda x, y: BOAR[2])
    for i in range(4):  # tail
        L.put(bx - 15 - i, by - 2 - (i % 2), BRISTLE[1])
    outline_solid(L)
    return L


def wild_boar():
    return strip([boar_frame(), boar_frame(None) if False else boar_lift(), *[boar_frame(i) for i in range(4)],
                  boar_frame(None, "windup"), boar_frame(0, "charge")])


def boar_lift():
    L = boar_frame()
    keep = L.a[29].copy()
    L.a[:29] = L.a[1:30].copy()  # breathing: the body rises a pixel
    L.a[29] = keep
    return L


def wolf_frame(phase=None, stance="stand"):
    L = Layer(56, 40)
    ground = 37
    bx, by = 24, 20
    if stance == "crouch":
        by += 3
    if stance == "lunge":
        bx += 4
        by -= 3
    gallop = None if phase is None else [(5, -5, 0), (2, 3, -2), (-5, 5, 0), (-2, -3, -1)][phase]
    for far in (True, False):
        col = WOLF[1] if far else WOLF[2]
        off = -1 if far else 1
        if stance == "lunge":
            front, back = (9, -2) if not far else (7, -1), (-9, 3) if not far else (-7, 2)
            limb(L, bx + 9 + off, by + 3, bx + 9 + off + front[0], by + 12 + front[1], 2, col)
            limb(L, bx - 9 + off, by + 3, bx - 9 + off + back[0], ground - 2 + back[1], 2, col)
            continue
        if gallop is None:
            ff, fb = (1, -1) if far else (0, 0)
        else:
            ff, fb = (gallop[0], gallop[1]) if not far else (gallop[0] - 2, gallop[1] + 2)
        lift = 0 if gallop is None else gallop[2]
        limb(L, bx + 9 + off, by + 4, bx + 10 + off + ff, ground + lift, 2, col)
        limb(L, bx - 10 + off, by + 3, bx - 11 + off + fb, ground + lift, 2, col)
        L.put(bx + 10 + off + ff + 1, ground + lift, col)
        L.put(bx - 11 + off + fb + 1, ground + lift, col)
    # tail, then body, chest and head
    tail_lift = 0 if stance != "crouch" else 3
    for i in range(11):
        t = i / 10
        tx = bx - 13 - i
        ty = by - 3 + t * t * 6 - tail_lift * t
        for k in range(-1, 2 + int((1 - abs(t - 0.5)) * 2)):
            L.put(tx, ty + k, WOLF[1] if k > 0 else WOLF[3])
    blob(L, bx, by, 14, 7, WOLF)
    for x in range(bx - 8, bx + 10):  # pale belly
        L.put(x, by + 6, BELLY[0])
    blob(L, bx + 10, by + 1, 6, 7.5, WOLF, 0.08)  # deep chest
    hx, hy = bx + 16, by - 6 + (3 if stance == "crouch" else 0)
    head = L.mask_poly([(hx - 5, hy - 4), (hx + 3, hy - 5), (hx + 7, hy - 1), (hx + 13, hy + 1), (hx + 13, hy + 4), (hx + 4, hy + 5), (hx - 4, hy + 6)])
    L.fill(head, lambda x, y: pick(WOLF, 0.78 - (y - hy + 5) / 22 - (x - hx) / 60, x, y))
    for x in range(hx + 4, hx + 13):  # jaw line
        L.put(x, hy + 4, BELLY[1] if stance != "lunge" else (140, 40, 36))
    if stance == "lunge":
        for x in range(hx + 6, hx + 13, 2):
            L.put(x, hy + 3, BONE)
    L.put(hx + 13, hy + 1, (16, 14, 16))
    for ex in (hx - 3, hx + 1):  # ears
        ear = L.mask_poly([(ex, hy - 3), (ex + 2, hy - 10), (ex + 4, hy - 4)])
        L.fill(ear, lambda x, y: WOLF[2] if x < ex + 2 else WOLF[1])
    L.put(hx + 4, hy - 1, EYE_RED)
    L.put(hx + 5, hy - 1, (250, 170, 120) if stance != "stand" else EYE_RED)
    outline_solid(L)
    return L


def forest_wolf():
    idle2 = wolf_frame()
    a = np.roll(idle2.a[:28], 1, axis=0)
    idle2.a[:28] = a
    return strip([wolf_frame(), idle2, *[wolf_frame(i) for i in range(4)], wolf_frame(None, "crouch"), wolf_frame(None, "lunge")])


# ---------------------------------------------------------------------------
# effects
# ---------------------------------------------------------------------------
def slash_frames():
    frames = []
    for k in range(4):
        L = Layer(72, 72)
        cx, cy = 20, 36
        start, end = -75, -75 + 150 * (k + 1) / 4
        tail = max(-75, end - 110)
        for y in range(72):
            for x in range(72):
                r = math.hypot(x - cx, y - cy)
                a = math.degrees(math.atan2(y - cy, x - cx))
                if tail <= a <= end and 30 < r < 46:
                    t = (a - tail) / max(1, end - tail)
                    width = 2 + t * 12
                    if abs(r - 42) < width / 2:
                        fade = 0.25 + 0.75 * t
                        c = SILVER[3] if abs(r - 42) < width / 5 and t > 0.6 else SILVER[2] if t > 0.4 else SILVER[1]
                        if BAYER[y % 4][x % 4] < fade:
                            L.a[y, x] = (*c, int(255 * fade))
        frames.append(L)
    return strip(frames)


def orb_frames(colors, size=16, n=4):
    frames = []
    for k in range(n):
        L = Layer(size, size)
        c = size / 2
        for y in range(size):
            for x in range(size):
                d = math.hypot(x + 0.5 - c, y + 0.5 - c) / (size / 2)
                d += math.sin(math.atan2(y - c, x - c) * 5 + k * 1.6) * 0.08
                if d < 0.9:
                    v = 1 - d
                    idx = min(len(colors) - 1, int(v * len(colors) * 1.2))
                    if d < 0.62 or BAYER[y % 4][x % 4] < (0.9 - d) * 3:
                        L.a[y, x] = (*colors[idx], 255 if d < 0.6 else 180)
        frames.append(L)
    return strip(frames)


def arrow():
    L = Layer(22, 5)
    for x in range(2, 18):
        L.put(x, 2, (132, 94, 58))
    for (x, y) in ((18, 2), (19, 2), (20, 2), (18, 1), (18, 3), (19, 1), (19, 3)):
        L.put(x, y, SILVER[2] if x > 18 else SILVER[1])
    for x in range(0, 4):
        L.put(x, 1, (220, 214, 200))
        L.put(x, 3, (176, 72, 64))
    return L.image()


def spark_frames():
    frames = []
    for k in range(4):
        L = Layer(24, 24)
        r = 3 + k * 3
        for i in range(8):
            a = i * math.pi / 4 + k * 0.2
            for s in range(int(r * 0.5), r):
                if s > r - 4:
                    L.put(12 + math.cos(a) * s, 12 + math.sin(a) * s, (250, 244, 220) if k < 2 else (230, 200, 150))
        if k < 2:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    L.put(12 + dx, 12 + dy, (255, 255, 240))
        frames.append(L)
    return strip(frames)


def puff_frames():
    frames = []
    rng = random.Random(3)
    blobs = [(rng.uniform(-4, 4), rng.uniform(-2, 2), rng.uniform(2.5, 4)) for _ in range(5)]
    for k in range(4):
        L = Layer(20, 16)
        for (dx, dy, r) in blobs:
            rr = r * (0.7 + k * 0.35)
            cx, cy = 10 + dx * (1 + k * 0.4), 10 + dy - k
            m = L.mask_ellipse(cx, cy, rr, rr * 0.8)
            alpha = int(200 * (1 - k / 4))
            L.a[m] = (150, 136, 112, alpha)
        frames.append(L)
    return strip(frames)


def ice_frames():
    frames = []
    rng = random.Random(5)
    shards = [(rng.uniform(0, math.tau), rng.uniform(10, 20), rng.uniform(5, 9)) for _ in range(9)]
    for k in range(4):
        L = Layer(56, 56)
        grow = [0.4, 0.85, 1.0, 1.0][k]
        for a, dist, ln in shards:
            d = dist * grow
            bx, by = 28 + math.cos(a) * d * 0.5, 30 + math.sin(a) * d * 0.35
            for i in range(int(ln * grow) + 2):
                w = max(1, int((ln - i) / 3))
                for dx in range(-w, w + 1):
                    c = FROST[4] if dx < 0 else FROST[2] if dx > 0 else FROST[3]
                    if k == 3 and (i + dx) % 2:
                        continue
                    L.put(bx + dx, by - i, c)
        frames.append(L)
    return strip(frames)


def ring(colors, size=64):
    L = Layer(size, size)
    c = size / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x + 0.5 - c, (y + 0.5 - c))
            if c - 6 < d < c - 1:
                t = 1 - abs(d - (c - 3.5)) / 2.5
                L.a[y, x] = (*colors[min(len(colors) - 1, int(t * len(colors)))], int(255 * max(0.2, t)))
    return L.image()


def soft_shadow():
    L = Layer(32, 10)
    for y in range(10):
        for x in range(32):
            d = math.hypot((x + 0.5 - 16) / 15, (y + 0.5 - 5) / 4.5)
            if d < 1:
                L.a[y, x] = (6, 8, 10, int(110 * (1 - d * d)))
    return L.image()


def dot():
    L = Layer(4, 4)
    for (x, y) in ((1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (3, 1), (0, 2), (1, 2), (2, 2), (3, 2), (1, 3), (2, 3)):
        L.a[y, x] = (255, 255, 255, 255)
    return L.image()


# ---------------------------------------------------------------------------
# ability icons: a glyph on a dark bevelled tile
# ---------------------------------------------------------------------------
def icon_base(accent):
    L = Layer(32, 32)
    for y in range(32):
        for x in range(32):
            edge = x in (0, 31) or y in (0, 31)
            inner = x in (1, 30) or y in (1, 30)
            v = 0.12 + (32 - x - y) / 64 * 0.08
            c = (23, 25, 30) if edge else tuple(int(a * 0.35 + 30) for a in accent) if inner else (int(26 + v * 30), int(28 + v * 30), int(34 + v * 30))
            L.a[y, x] = (*c, 255)
    return L


def line(L, x0, y0, x1, y1, c, w=1):
    limb(L, x0, y0, x1, y1, w, c)


def icon(glyph):
    accent = {"blade": SILVER[2], "fire": EMBER[3], "ice": FROST[2], "holy": HOLY[2], "shadow": (120, 110, 150),
              "nature": (120, 160, 90), "guard": SILVER[1]}[glyph[0]]
    L = icon_base(accent)
    kind = glyph[1]
    S, D, G = SILVER[2], SILVER[0], HOLY[1]
    if kind == "heavy":  # broad sword striking down with impact lines
        line(L, 16, 5, 16, 22, S, 3)
        line(L, 10, 21, 22, 21, G, 1)
        line(L, 16, 23, 16, 27, (110, 80, 56), 2)
        for a in (0.4, 1.2, 1.9, 2.7):
            line(L, 16 + math.cos(a) * 9, 7 + math.sin(a) * 5, 16 + math.cos(a) * 12, 7 + math.sin(a) * 7, EMBER[3])
    elif kind == "shield":
        m = L.mask_poly([(8, 7), (24, 7), (24, 16), (16, 27), (8, 16)])
        L.fill(m, lambda x, y: SILVER[1] if x in (8, 9) or y == 7 else pick([(70, 50, 34), (104, 74, 46), (134, 98, 62)], 0.7 - (x - 8) / 20, x, y))
        line(L, 16, 9, 16, 24, G)
        line(L, 10, 14, 22, 14, G)
    elif kind == "rush":
        for i, x in enumerate((7, 13, 19)):
            for k in range(6):
                L.put(x + k, 10 + k, S if i == 2 else SILVER[1])
                L.put(x + k, 22 - k, S if i == 2 else SILVER[1])
    elif kind == "double":
        for oy in (-4, 4):
            line(L, 6, 16 + oy - 3, 24, 16 + oy - 9, (132, 94, 58))
            L.put(25, 16 + oy - 10, S)
            L.put(26, 16 + oy - 10, S)
            L.put(25, 16 + oy - 9, S)
    elif kind == "pierce":
        line(L, 4, 16, 26, 16, (132, 94, 58))
        for d in (0, 1, 2):
            L.put(26 + d, 16, S)
            L.put(26, 15, S)
            L.put(26, 17, S)
        for x in (10, 17):
            line(L, x, 9, x, 23, (120, 160, 90))
    elif kind == "leap":
        for i in range(10):
            a = math.pi * i / 9
            L.put(22 - i * 1.6, 22 - math.sin(a) * 12, (120, 160, 90))
            L.put(22 - i * 1.6, 23 - math.sin(a) * 12, (80, 120, 60))
        line(L, 5, 25, 11, 25, S)
    elif kind == "fire":
        for y in range(6, 27):
            w = (y - 6) / 21
            half = 7 * math.sin(w * math.pi * 0.9) + 0.5
            for x in range(int(16 - half), int(16 + half) + 1):
                d = abs(x - 16) / max(1, half)
                L.put(x, y, EMBER[4] if d < 0.3 and y > 14 else EMBER[3] if d < 0.6 else EMBER[2])
    elif kind == "ice":
        for a in range(6):
            ang = a * math.pi / 3
            line(L, 16, 16, 16 + math.cos(ang) * 11, 16 + math.sin(ang) * 11, FROST[3])
            line(L, 16 + math.cos(ang) * 6, 16 + math.sin(ang) * 6, 16 + math.cos(ang + 0.5) * 9, 16 + math.sin(ang + 0.5) * 9, FROST[2])
        L.put(16, 16, FROST[4])
    elif kind == "bubble":
        for y in range(32):
            for x in range(32):
                d = math.hypot(x - 16, y - 16)
                if 9 < d < 11.5:
                    L.put(x, y, ARCANE[2] if x + y < 32 else ARCANE[1])
        L.put(11, 11, ARCANE[3])
        L.put(12, 10, ARCANE[3])
    elif kind == "dagger":
        line(L, 9, 23, 22, 10, S, 2)
        line(L, 7, 19, 13, 25, G)
        line(L, 6, 26, 9, 23, (110, 80, 56), 2)
        for i in range(3):
            line(L, 22 + i * 2, 18 + i * 2, 26 + i * 2, 18 + i * 2, (120, 110, 150))
    elif kind == "dash":
        for y, ln in ((10, 12), (16, 18), (22, 10)):
            line(L, 26 - ln, y, 26, y, (150, 140, 190) if ln > 12 else (110, 100, 150))
        L.put(27, 16, (220, 214, 240))
    elif kind == "backstab":
        for y in range(32):
            for x in range(32):
                d = math.hypot(x - 18, y - 16)
                if 8 < d < 11 and x > 14:
                    L.put(x, y, (120, 110, 150))
        line(L, 8, 24, 20, 8, S, 2)
        L.put(21, 7, (250, 250, 255))
    elif kind == "holy":
        for a in range(8):
            ang = a * math.pi / 4
            r = 12 if a % 2 == 0 else 8
            line(L, 16, 16, 16 + math.cos(ang) * r, 16 + math.sin(ang) * r, HOLY[2] if a % 2 == 0 else HOLY[1])
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                L.put(16 + dx, 16 + dy, HOLY[3])
    elif kind == "heal":
        for y in range(8, 25):
            for x in range(13, 20):
                L.put(x, y, (120, 190, 110) if x < 17 else (80, 150, 80))
        for y in range(13, 20):
            for x in range(8, 25):
                L.put(x, y, (120, 190, 110) if y < 17 else (80, 150, 80))
    elif kind == "divine":
        m = L.mask_poly([(9, 10), (23, 10), (23, 18), (16, 27), (9, 18)])
        L.fill(m, lambda x, y: pick(HOLY, 0.8 - (x - 9) / 18, x, y))
        for x in range(10, 23):
            L.put(x, 6, HOLY[3] if x % 2 else HOLY[2])
    elif kind == "spin":  # three blades chasing each other round
        for k in range(3):
            start = k * math.tau / 3
            for i in range(9):
                a = start + i * 0.17
                L.put(int(16 + math.cos(a) * 10), int(16 + math.sin(a) * 10), SILVER[1] if i < 6 else SILVER[2])
                L.put(int(16 + math.cos(a) * 9), int(16 + math.sin(a) * 9), SILVER[0])
        line(L, 13, 19, 19, 13, G, 2)
    elif kind == "rain":
        for x, y in ((8, 8), (16, 5), (23, 9), (12, 16), (20, 17)):
            line(L, x + 2, y - 2, x - 1, y + 6, (132, 94, 58))
            L.put(x - 1, y + 7, S)
            L.put(x - 2, y + 6, S)
    elif kind == "meteor":
        for i in range(12):
            line(L, 25 - i, 5 + i, 27 - i, 7 + i, EMBER[2] if i < 6 else EMBER[3])
        for y in range(32):
            for x in range(32):
                d = math.hypot(x - 12, y - 20)
                if d < 6:
                    L.put(x, y, EMBER[4] if d < 2.5 else EMBER[3] if d < 4.5 else EMBER[1])
    elif kind == "ground":
        for x in range(6, 27):
            y = int(23 + math.sin((x - 16) / 11 * 1.4) ** 2 * 3)
            L.put(x, y, HOLY[2])
            L.put(x, y + 1, HOLY[1])
        for x, h in ((9, 6), (13, 11), (16, 15), (19, 11), (23, 6)):
            line(L, x, 22, x, 22 - h, HOLY[3] if x == 16 else HOLY[2])
    return L.image()


ICONS = {
    "heavy_strike": ("blade", "heavy"), "shield_guard": ("guard", "shield"), "combat_rush": ("blade", "rush"),
    "quick_shot": ("nature", "double"), "piercing_arrow": ("nature", "pierce"), "evasive_step": ("nature", "leap"),
    "firebolt": ("fire", "fire"), "ice_shard": ("ice", "ice"), "mana_shield": ("ice", "bubble"),
    "shadow_strike": ("shadow", "dagger"), "quickstep": ("shadow", "dash"), "backstab": ("shadow", "backstab"),
    "holy_strike": ("holy", "holy"), "minor_heal": ("holy", "heal"), "divine_guard": ("holy", "divine"),
    "whirlwind": ("blade", "spin"), "arrow_rain": ("nature", "rain"), "meteor": ("fire", "meteor"),
    "blade_dance": ("shadow", "spin"), "consecration": ("holy", "ground"),
}


def potion_icon():
    """A red health potion in a round flask, for the quick-heal slot."""
    L = icon_base(EMBER[3])
    glass = L.mask_poly([(13, 6), (19, 6), (19, 12), (24, 16), (25, 22), (21, 27), (11, 27), (7, 22), (8, 16), (13, 12)])
    L.fill(glass, lambda x, y: (70, 74, 84) if y < 15 else pick([(96, 24, 26), (150, 40, 38), (196, 70, 60)], 0.75 - (x - 7) / 22 - (y - 15) / 40, x, y))
    line(L, 12, 5, 20, 5, (120, 86, 56), 2)  # cork
    line(L, 10, 18, 10, 23, (240, 190, 180))  # glint
    line(L, 12, 15, 20, 15, (214, 120, 104))  # surface
    outline_solid(L)
    return L.image()


GOBLIN = [(20, 30, 14), (46, 70, 30), (72, 102, 42), (104, 136, 58), (146, 176, 88)]
RAG = [(30, 20, 14), (64, 42, 28), (92, 62, 40), (120, 86, 56)]
METALG = [(32, 34, 40), (84, 88, 98), (128, 132, 142), (176, 182, 192)]
BARKS = [(24, 18, 12), (52, 38, 24), (78, 58, 36), (104, 82, 50), (136, 112, 72)]
LEAFS = [(18, 34, 20), (34, 62, 34), (54, 92, 46), (82, 122, 62), (118, 156, 84)]
RUNE = (140, 240, 150)


def goblin_frame(kind, phase=None, stance="stand"):
    L = Layer(40, 40)
    ground = 37
    bob = 0 if phase is None else phase % 2
    lean = {"stand": 0, "windup": -2, "attack": 3}[stance]
    cx = 18 + lean
    step = [0, 0] if phase is None else [[4, -4], [1, -1], [-4, 4], [-1, 1]][phase]
    for off, sw, col in ((-2, step[0], GOBLIN[1]), (2, step[1], GOBLIN[2])):
        limb(L, cx + off, 29 - bob, cx + off + sw, ground, 3, col)
        limb(L, cx + off + sw, ground, cx + off + sw + 2, ground, 2, RAG[1])
    blob(L, cx, 25 - bob, 7, 8, RAG if kind == "scout" else METALG)
    for x in range(cx - 6, cx + 7):
        L.put(x, 29 - bob, RAG[0])
        L.put(x, 30 - bob, RAG[2] if x % 3 else RAG[1])
    hx, hy = cx + 2, 13 - bob
    for side, tip in ((-1, -12), (1, 11)):  # long ears
        for k in range(8):
            t = k / 7
            for w in range(int(4 * (1 - t)) + 1):
                L.put(hx + side * 5 + (tip - side * 5) * t, hy - 1 - t * 3 + w, GOBLIN[2 if side > 0 else 1])
    blob(L, hx, hy, 7, 7, GOBLIN, 0.05)
    for x in (hx + 1, hx + 5):
        L.put(x, hy - 1, (240, 210, 70))
        L.put(x, hy, (40, 20, 10))
    for x in range(hx + 1, hx + 7):
        L.put(x, hy + 3, (30, 16, 12))
    L.put(hx + 2, hy + 4, BONE)
    L.put(hx + 5, hy + 4, BONE)
    if kind == "warrior":  # a dented iron cap
        for y in range(hy - 7, hy - 2):
            for x in range(hx - 6, hx + 7):
                if ((x - hx) / 7) ** 2 + ((y - hy + 2) / 5) ** 2 <= 1:
                    L.put(x, y, METALG[3] if x < hx - 1 else METALG[2])
        limb(L, hx - 6, hy - 3, hx + 6, hy - 3, 2, METALG[1])
    ax, ay = cx + 5, 24 - bob
    if kind == "scout":  # a sling stone, wound back then thrown
        hand = {"stand": (6, 3), "windup": (-13, -8), "attack": (12, -3)}[stance]
        limb(L, ax - 2, ay, ax + hand[0], ay + hand[1], 3, GOBLIN[3])
        if stance != "attack":
            blob(L, ax + hand[0] + 1, ay + hand[1], 2.6, 2.6, METALG)
    else:  # a notched cleaver
        hand = {"stand": (7, 3), "windup": (-3, -9), "attack": (10, 6)}[stance]
        limb(L, ax - 2, ay, ax + hand[0], ay + hand[1], 3, GOBLIN[3])
        bx, by = ax + hand[0], ay + hand[1]
        ex, ey = {"stand": (4, -11), "windup": (-9, -9), "attack": (10, 3)}[stance]
        limb(L, bx, by, bx + ex, by + ey, 4, METALG[2])
        limb(L, bx + 1, by, bx + ex + 1, by + ey, 1, METALG[3])
        blob(L, ax - 8, ay + 3, 5, 6, RAG, 0.1)  # hide shield
        L.put(ax - 8, ay + 3, METALG[3])
    outline_solid(L)
    return L


def goblin(kind):
    return strip([goblin_frame(kind), goblin_frame(kind, 1)] + [goblin_frame(kind, i) for i in range(4)]
                 + [goblin_frame(kind, stance="windup"), goblin_frame(kind, stance="attack")])


def guardian_frame(phase=None, stance="stand"):
    L = Layer(60, 68)
    ground = 64
    bob = 0 if phase is None else phase % 2
    cx = 30 + {"stand": 0, "windup": -3, "attack": 5}[stance]
    step = [0, 0] if phase is None else [[4, -4], [1, -1], [-4, 4], [-1, 1]][phase]
    for off, sw, col in ((-8, step[0], BARKS[1]), (8, step[1], BARKS[2])):
        limb(L, cx + off, 46 - bob, cx + off + sw, ground, 7, col)
        limb(L, cx + off + sw - 3, ground, cx + off + sw + 6, ground, 3, BARKS[1])
    blob(L, cx, 36 - bob, 14, 16, BARKS)
    for x, y in ((-6, -4), (-2, 6), (6, -8), (8, 4), (-9, 7)):
        limb(L, cx + x, 36 + y - bob, cx + x + 2, 42 + y - bob, 1, BARKS[0])
    for x, y, r in ((-13, 22, 9), (13, 22, 9), (0, 10, 10), (-7, 14, 7), (8, 13, 7)):
        blob(L, cx + x, y - bob, r, r * 0.75, LEAFS)
    blob(L, cx + 2, 22 - bob, 8, 8, BARKS, 0.1)
    for x in (cx, cx + 6):
        for dx in (0, 1):
            L.put(x + dx, 21 - bob, RUNE)
            L.put(x + dx, 22 - bob, (60, 170, 90))
    arm = {"stand": ((14, 14), (-13, 16)), "windup": ((8, -22), (-16, -18)), "attack": ((19, 22), (6, 24))}[stance]
    for (dx, dy), sx in zip(arm, (11, -11)):
        limb(L, cx + sx, 30 - bob, cx + sx + dx, 30 + dy - bob, 6, BARKS[3] if sx > 0 else BARKS[1])
        blob(L, cx + sx + dx, 30 + dy - bob, 5.5, 5.5, BARKS)
    for x, y in ((-1, 34), (0, 35), (1, 34), (0, 33), (0, 37)):
        L.put(cx + x + 2, y - bob, RUNE)
    outline_solid(L)
    return L


def forest_guardian():
    return strip([guardian_frame(), guardian_frame(1)] + [guardian_frame(i) for i in range(4)]
                 + [guardian_frame(stance="windup"), guardian_frame(stance="attack")])


def beast_frame(phase=None, stance="stand"):
    """A bear the size of a cart, with antlers and moss on its back."""
    fur = [(18, 14, 14), (38, 28, 26), (58, 44, 36), (82, 64, 50), (112, 92, 72)]
    L = Layer(112, 92)
    ground = 87
    bob = 0 if phase is None else phase % 2
    rear = stance == "windup"
    lean = {"stand": 0, "windup": -8, "attack": 9}[stance]
    bx, by = 46 + lean, 50 - bob - (8 if rear else 0)
    step = [0, 0] if phase is None else [[7, -7], [2, -2], [-7, 7], [-2, 2]][phase]
    if stance == "attack":
        step = [10, -10]
    for far in (True, False):
        col = fur[1] if far else fur[2]
        off = -5 if far else 4
        sf, sb = (step[0], step[1]) if not far else (-step[0], -step[1])
        front_foot = ground - (20 if rear and not far else 12 if rear else 0)
        limb(L, bx + 20 + off, by + 8, bx + 22 + off + sf, front_foot, 11, col)
        limb(L, bx - 22 + off, by + 10, bx - 22 + off + sb, ground, 12, col)
        for x, y in ((bx + 22 + off + sf, front_foot), (bx - 22 + off + sb, ground)):
            for k in (-2, 2, 6):
                L.put(x + k, y + 1, BONE)
                L.put(x + k + 1, y + 2, BONE)
    blob(L, bx - 4, by, 34, 24, fur)
    blob(L, bx + 10, by - 8 - (5 if rear else 0), 22, 20, fur, 0.06)
    rng = random.Random(4)
    for _ in range(170):  # shaggy strokes
        x, y = bx + rng.randrange(-34, 30), by + rng.randrange(-24, 20)
        if 0 <= x < L.w and 0 <= y < L.h - 3 and L.a[y, x, 3]:
            limb(L, x, y, x - 1, y + 3, 1, fur[rng.choice((1, 1, 3))])
    for x, y, r in ((-22, -18, 9), (-10, -24, 10), (3, -26, 9), (-30, -9, 7)):
        blob(L, bx + x, by + y, r, r * 0.55, LEAFS)
    for x, y in ((-16, -28), (-3, -31), (-26, -20)):  # roots
        limb(L, bx + x, by + y + 6, bx + x - 3, by + y - 3, 2, BARKS[3])
    hx, hy = bx + 36, by - (20 if rear else 2) + (8 if stance == "attack" else 0)
    for side, shade in ((-1, BARKS[2]), (1, BARKS[4])):  # antlers
        base = hx + side * 6
        for x0, y0, x1, y1 in ((0, -10, side * 12, -26), (side * 6, -18, side * 3, -31), (side * 10, -23, side * 19, -27)):
            limb(L, base + x0, hy + y0, base + x1, hy + y1, 3, shade)
    blob(L, hx, hy, 15, 14, fur, 0.1)
    blob(L, hx + 11, hy + 4, 9, 7, fur, 0.2)
    blob(L, hx - 9, hy - 11, 4.5, 5, fur)
    for x in (hx + 1, hx + 9):
        for dx in (0, 1, 2):
            L.put(x + dx, hy - 4, RUNE)
            L.put(x + dx, hy - 3, (50, 160, 80))
    for dx in (17, 18, 19):
        for dy in (1, 2):
            L.put(hx + dx, hy + dy, (16, 10, 10))
    if stance != "stand":  # open jaws
        for x in range(hx + 5, hx + 18):
            for y in range(hy + 7, hy + 12):
                L.put(x, y, (96, 26, 24))
        for x in (hx + 6, hx + 10, hx + 15):
            L.put(x, hy + 7, BONE)
            L.put(x, hy + 8, BONE)
            L.put(x + 1, hy + 11, BONE)
    outline_solid(L)
    return L


def ancient_beast():
    return strip([beast_frame(), beast_frame(1)] + [beast_frame(i) for i in range(4)]
                 + [beast_frame(stance="windup"), beast_frame(stance="attack")])


def main():
    save(goblin("scout"), "assets", "enemies", "goblin_scout.png")
    save(goblin("warrior"), "assets", "enemies", "goblin_warrior.png")
    save(forest_guardian(), "assets", "enemies", "forest_guardian.png")
    save(ancient_beast(), "assets", "bosses", "ancient_beast.png")
    rock = Layer(12, 12)
    blob(rock, 6, 6, 4.5, 4.5, METALG)
    outline_solid(rock)
    save(rock.image(), "assets", "fx", "stone.png")
    save(green_slime(), "assets", "enemies", "green_slime.png")
    save(wild_boar(), "assets", "enemies", "wild_boar.png")
    save(forest_wolf(), "assets", "enemies", "forest_wolf.png")
    save(slash_frames(), "assets", "fx", "slash.png")
    save(orb_frames(EMBER), "assets", "fx", "firebolt.png")
    save(orb_frames(ARCANE, 12), "assets", "fx", "arcane_bolt.png")
    save(arrow(), "assets", "fx", "arrow.png")
    save(spark_frames(), "assets", "fx", "spark.png")
    save(puff_frames(), "assets", "fx", "puff.png")
    save(ice_frames(), "assets", "fx", "ice_burst.png")
    save(ring(HOLY), "assets", "fx", "ring_gold.png")
    save(ring(ARCANE), "assets", "fx", "ring_arcane.png")
    save(soft_shadow(), "assets", "fx", "shadow.png")
    save(dot(), "assets", "fx", "dot.png")
    save(potion_icon(), "assets", "ui", "icons", "item", "potion.png")
    for aid, g in ICONS.items():
        save(icon(g), "assets", "ui", "icons", "ability", f"{aid}.png")
    print("wrote enemies, effects and", len(ICONS), "ability icons")


if __name__ == "__main__":
    main()
