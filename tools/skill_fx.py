"""The light and dust of the Warrior's three starting skills.

    python3 -I tools/skill_fx.py

Everything is drawn on a grid of dots the size of the hero's own pixels (two
texture pixels each, two dots to a game pixel). Writes to assets/fx:
  quake.png       8 frames: Heavy Strike breaks the ground, seen from above
  quake_dust.png  8 frames: the stones and dust it throws up, over the figures
  charge.png      6 frames: light drawn into the raised sword
  ward.png        8 frames x 3 rows (facing down, up, right): the wall of light before the shield
  ward_break.png  5 frames: the flash where the wall stops a blow
  rush_wind.png   4 frames: the wave pushed ahead of a charge, facing right
  crash.png       6 frames: the charge hits
"""
import math
import os
import random

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/fx")
GOLD = [(120, 52, 18), (206, 104, 28), (246, 172, 58), (255, 226, 130), (255, 252, 232)]
BLUE = [(34, 74, 150), (58, 128, 214), (112, 190, 246), (190, 232, 255), (255, 255, 255)]
DUST = [(74, 58, 46), (112, 90, 70), (152, 128, 102), (190, 168, 140)]
CRACK = (30, 20, 16)


class Dots:
    def __init__(self, w, h):
        self.w, self.h, self.a = w, h, np.zeros((h, w, 4), np.uint8)

    def dot(self, x, y, c, alpha=255):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < self.w and 0 <= y < self.h and alpha >= self.a[y, x, 3]:
            self.a[y, x] = (*c, int(alpha))

    def blob(self, x, y, r, c, alpha=255, flat=1.0):
        n = int(r) + 1
        for j in range(-n, n + 1):
            for i in range(-n, n + 1):
                if i * i + (j / flat) ** 2 <= r * r:
                    self.dot(x + i, y + j, c, alpha)

    def line(self, x0, y0, x1, y1, c, width=1, alpha=255):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for k in range(n + 1):
            t = k / n
            w = width(t) if callable(width) else width
            if w > 0:
                self.blob(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, max(0.0, w - 1), c, alpha)


def save(name, rows):
    h, w = rows[0][0].h, rows[0][0].w
    sheet = Image.new("RGBA", (len(rows[0]) * w * 2, len(rows) * h * 2))
    for r, row in enumerate(rows):
        for i, d in enumerate(row):
            sheet.paste(Image.fromarray(d.a).resize((w * 2, h * 2), Image.NEAREST), (i * w * 2, r * h * 2))
    sheet.save(os.path.join(OUT, name + ".png"))


def star(d, x, y, r, ramp, points=8, turn=0.2, flat=1.0, thick=3.0):
    """A sharp burst of light."""
    for layer, (size, c) in enumerate(((1.0, ramp[2]), (0.78, ramp[3]), (0.55, ramp[4]))):
        for k in range(points):
            a = turn + k * math.tau / points
            long = r * size * (1.0 if k % 2 == 0 else 0.6)
            d.line(x, y, x + math.cos(a) * long, y + math.sin(a) * long * flat, c, lambda t: (thick - layer * 0.7) * (1 - t) + 0.6)


def cracks(seed):
    """Branching cracks out from the middle: lists of points, flattened to the ground."""
    rng = random.Random(seed)
    out = []
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.2, 0.2)
        x = y = 0.0
        pts, long = [(0, 0)], rng.uniform(26, 40)
        while math.hypot(x, y) < long:
            a += rng.uniform(-0.45, 0.45)
            x, y = x + math.cos(a) * 5, y + math.sin(a) * 5
            pts.append((x, y))
            if rng.random() < 0.3:
                b = a + rng.choice((-0.9, 0.9))
                out.append([(x, y), (x + math.cos(b) * 6, y + math.sin(b) * 6), (x + math.cos(b + 0.3) * 10, y + math.sin(b + 0.3) * 10)])
        out.append(pts)
    return out


def quake():
    w, h, n = 112, 64, 8
    lines, rows = cracks(4), []
    for i in range(n):
        d = Dots(w, h)
        grow, fade = min(1.0, 0.45 + i * 0.3), max(0.0, 1 - max(0, i - 3) / 4.5)
        for pts in lines:
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                if math.hypot(x1, y1) > 42 * grow:
                    break
                near = 1 - math.hypot(x1, y1) / 46
                p = (w / 2 + x0, h / 2 + y0 * 0.55, w / 2 + x1, h / 2 + y1 * 0.55)
                d.line(p[0], p[1] + 1, p[2], p[3] + 1, CRACK, 1.5 + near * 1.3, 235 * fade)
                heat = near * 4.6 - i * 0.62 + 1.2
                if heat > 0:  # it glows, then cools
                    d.line(*p, GOLD[min(4, int(heat))], 1 + (near > 0.55 and i < 4), 255)
        if i < 5:  # the wave running out over the ground
            r = 14 + i * 9.5
            for k in range(260):
                a = k * math.tau / 260
                gap = math.sin(a * 5 + 1) * 0.5 + math.sin(a * 11) * 0.3
                if gap > -0.45 + i * 0.16:
                    for t in range(5 - i):
                        d.dot(w / 2 + math.cos(a) * (r - t), h / 2 + math.sin(a) * (r - t) * 0.55, GOLD[max(1, 4 - i - t // 2)], 255 - i * 34)
        rows.append(d)
    save("quake", [rows])


def quake_dust():
    w, h, rng = 112, 88, random.Random(11)
    base = 62
    stones = [(rng.uniform(0, math.tau), rng.uniform(3.5, 8.5), rng.uniform(9, 17), rng.choice((1.2, 1.7, 2.3))) for _ in range(20)]
    puffs = [(k * math.tau / 17 + rng.uniform(-0.25, 0.25), rng.uniform(3.0, 6.0), rng.uniform(4, 9.5)) for k in range(17)]
    rows = []
    for i in range(8):
        d = Dots(w, h)
        for a, v, r in puffs:
            out = 10 + v * 6 * (1 - math.exp(-i / 2.2))
            size = r * (0.6 + 0.4 * min(1, i / 2)) * max(0, 1 - max(0, i - 2) / 5.5)
            x, y = w / 2 + math.cos(a) * out, base + math.sin(a) * out * 0.5 - i * 0.9
            for c, (dx, dy, k) in enumerate(((0, 1, 1.0), (0, 0, 0.85), (-1, -1, 0.6), (-1, -2, 0.3))):
                if size * k > 0.5:
                    d.blob(x + dx, y + dy, size * k, DUST[c], 205 - i * 14, 0.85)
        for a, v, up, size in stones:
            x, y = w / 2 + math.cos(a) * v * i * 1.15, base + math.sin(a) * v * i * 0.55
            z = up * i - 2.55 * i * i
            if i and z > -1:
                d.blob(x, y - z, size, (46, 36, 32))
                d.blob(x - 0.5, y - z - 0.5, size * 0.55, DUST[2])
        if i < 3:
            star(d, w / 2, base - 5, (30, 23, 12)[i], GOLD, 10, 0.3, 0.8, (4.5, 3, 1.5)[i])
        rows.append(d)
    save("quake_dust", [rows])


def charge():
    w, rng, rows = 64, random.Random(3), []
    marks = [(rng.uniform(0, math.tau), rng.uniform(0, 1), rng.uniform(20, 30)) for _ in range(16)]
    for i in range(6):
        d = Dots(w, w)
        for a, late, far in marks:
            t = i / 5 * 1.5 - late * 0.5
            if 0 <= t < 1:
                r = far * (1 - t) ** 1.4 + 3
                x, y = w / 2 + math.cos(a + t) * r, w / 2 + math.sin(a + t) * r
                d.line(x, y, x + math.cos(a + t) * 6 * (1 - t), y + math.sin(a + t) * 6 * (1 - t), GOLD[2 + (i + int(late * 9)) % 2], 1)
                d.blob(x, y, 0.8, GOLD[4])
        star(d, w / 2, w / 2, 3 + i * 2.4, GOLD, 4, 0, 1, 1.2 + i * 0.25)
        rows.append(d)
    save("charge", [rows])


def ward():
    """A great shield of light, bowed a little towards the foe. The hero's feet are 14 dots above the cell's foot."""
    w, h, wide, tall = 96, 112, 27.0, 62

    def half(v):  # how wide the shield is, v = 0 at the point and 1 at the top
        return wide * (min(1.0, (v / 0.55)) ** 0.62) * (1 - 0.05 * max(0, v - 0.55))

    rows = []
    for way in ("down", "up", "side"):
        row = []
        for i in range(8):
            d = Dots(w, h)
            pulse = 0.5 + 0.5 * math.sin(i * math.tau / 8)
            low = h - 14 - 8 - tall
            for y in range(tall):
                v = 1 - y / tall
                r = half(v)
                for k in range(-60, 61):
                    s = k / 60
                    u = s * r
                    dip = 3.5 * (1 - (abs(u) / wide - 0.5) ** 2 * 4) if v > 0.8 else 0  # two shallow arcs along the top
                    if y < 4 - dip:
                        continue
                    edge = min((r - abs(u)) * (0.8 if v > 0.55 else 0.62), y - 4 + dip)
                    c, alpha = BLUE[1], 44 + 26 * v + 14 * pulse
                    if abs(u) < 1.5 or abs(v - 0.62) * tall < 1.4:
                        c, alpha = BLUE[2], 112  # the cross on its face
                    boss = math.hypot(u, (v - 0.62) * tall)
                    if boss < 7:
                        c, alpha = (BLUE[3], 210) if boss > 4.6 else (BLUE[4], 200 + 50 * pulse) if boss < 2.6 else (BLUE[1], 170)
                    shine = (v * 0.75 + s * 0.22 - i / 8 + 2) % 1
                    if shine < 0.14:
                        c, alpha = BLUE[3], min(230, alpha + 70)
                    if edge < 1.3:
                        c, alpha = BLUE[4], 255
                    elif edge < 2.6:
                        c, alpha = BLUE[3], 235
                    elif edge < 4.0:
                        c, alpha = BLUE[1], 200
                    if way == "side":  # seen nearly edge on
                        x = w / 2 + 25 + u * 0.36 + 5 * (1 - s * s) * (0.5 + 0.5 * v)
                    else:
                        x = w / 2 + u
                    d.dot(x, low + y + (0 if way != "side" else u * 0.16) + (6 * (1 - s * s) if way == "down" else 0), c, alpha)
            rng = random.Random(7)
            for _ in range(10):  # sparks of light rising around it
                u, t = rng.uniform(-1, 1), (rng.random() + i / 8) % 1
                x = w / 2 + 28 + u * 13 if way == "side" else w / 2 + u * 34
                y = h - 18 - t * tall
                d.line(x, y, x, y + 3 * (1 - t), BLUE[4 if t < 0.5 else 3], 1, 255 * (1 - t * 0.5))
            row.append(d)
        rows.append(row)
    save("ward", rows)


def ward_break():
    rows = []
    for i in range(5):
        d = Dots(72, 72)
        if i < 3:
            star(d, 36, 36, (24, 30, 20)[i], BLUE, 8, 0.39, 1, (5, 3.4, 1.6)[i])
        for k in range(200):
            a = k * math.tau / 200
            if math.sin(a * 6) > -0.6 + i * 0.32:
                for t in range(max(1, 3 - i // 2)):
                    r = 12 + i * 5.5 - t
                    d.dot(36 + math.cos(a) * r, 36 + math.sin(a) * r, BLUE[max(1, 4 - i)], 255 - i * 36)
        rows.append(d)
    save("ward_break", [rows])


def rush_wind():
    w, h, rows = 128, 88, []
    for i in range(4):
        d, rng = Dots(w, h), random.Random(20 + i)
        cy = h / 2
        for k in range(-300, 301):  # the wave ahead
            s = k / 300
            for t in range(9):
                x = 114 - 40 * (1 - math.sqrt(1 - 0.94 * s * s)) - t
                thick = (8 + i % 2) * (1 - s * s) ** 0.7
                if t < thick:
                    heat = 4 - t / max(thick, 1) * 3.4
                    d.dot(x, cy + s * 37, GOLD[int(heat)], 235 - t * 19)
        for _ in range(11):  # and the air torn past
            y, x, long = rng.uniform(6, h - 6), rng.uniform(4, 60), rng.uniform(18, 44)
            d.line(x, y, x + long, y, GOLD[3 if rng.random() < 0.5 else 4], lambda t: 1 if t > 0.15 else 0, 190)
        rows.append(d)
    save("rush_wind", [rows])


def crash():
    w, rows, rng = 104, [], random.Random(5)
    chips = [(rng.uniform(0, math.tau), rng.uniform(5, 10)) for _ in range(18)]
    for i in range(6):
        d = Dots(w, w)
        r = 14 + 30 * (1 - math.exp(-i / 1.8))
        for k in range(320):
            a = k * math.tau / 320
            if math.sin(a * 7 + 2) + math.sin(a * 3) * 0.5 > -1.2 + i * 0.36:
                for t in range(max(1, 5 - i)):
                    d.dot(w / 2 + math.cos(a) * (r - t), w / 2 + math.sin(a) * (r - t), GOLD[max(1, 4 - i // 2 - t // 2)], 255 - i * 30)
        if i < 4:
            star(d, w / 2, w / 2, (30, 42, 32, 16)[i], GOLD, 12, 0.15, 1, (7, 5, 3, 1.4)[i])
        for a, v in chips:
            x, y = w / 2 + math.cos(a) * v * (i + 0.6), w / 2 + math.sin(a) * v * (i + 0.6)
            d.blob(x, y, 1.5 - i * 0.22, GOLD[3 if i < 3 else 2])
        rows.append(d)
    save("crash", [rows])


for draw in (quake, quake_dust, charge, ward, ward_break, rush_wind, crash):
    draw()
