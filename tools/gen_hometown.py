"""Dawn over the hometown: background for character creation and the prologue.

Run from the repository root:  python3 tools/gen_hometown.py
Requires: Pillow, numpy

Three 640x360 parallax layers in assets/environments/hometown/:
  sky.png   dawn gradient, low sun, streaked clouds, last stars
  far.png   hills and the distant royal castle on its ridge
  near.png  the family cottage, garden, fence, path and foreground grass
The sun rises on the right, so light comes from the right in these layers.
"""
import math
import random

import numpy as np

from gen_art import BAYER, FOREST, GOLD, GOLDR, OUTLINE, Layer, fbm, mix, ramp, ridge_line, save

W, H = 640, 360
SUN = (528, 216)
HORIZON = 250

SKY = [(20, 22, 34), (34, 36, 54), (58, 56, 76), (96, 78, 92), (142, 96, 94), (186, 126, 98), (222, 170, 120), (240, 212, 164)]


def sky():
    L = Layer(W, H)
    n = fbm(W, H, 64, 5, 3)
    for y in range(H):
        for x in range(W):
            d = math.hypot((x - SUN[0]) * 0.55, (y - SUN[1]) * 1.4)
            t = 1 - y / HORIZON * 0.75  # higher = darker
            glow = max(0.0, 1 - d / 330)
            v = (1 - t) * 0.62 + glow * 0.5 + (n[y, x] - 0.5) * 0.06
            L.put(x, y, ramp(SKY, v, x, y))
    # sun disc with a soft ring
    for y in range(SUN[1] - 26, SUN[1] + 26):
        for x in range(SUN[0] - 26, SUN[0] + 26):
            d = math.hypot(x - SUN[0], y - SUN[1])
            if d < 13:
                L.put(x, y, (252, 240, 206) if d < 10 else (246, 222, 170))
            elif d < 24 and BAYER[y % 4][x % 4] < (24 - d) / 22:
                L.put(x, y, mix(L.get(x, y), (248, 226, 176), 0.45))
    # long streaked clouds, lit from below on the sun side
    rng = random.Random(11)
    for _ in range(26):
        cy = rng.uniform(40, 210)
        cx = rng.uniform(-60, W + 60)
        length = rng.uniform(80, 220)
        thick = rng.uniform(2, 6) * (0.6 + cy / 260)
        for x in range(int(cx - length / 2), int(cx + length / 2)):
            if not 0 <= x < W:
                continue
            p = (x - cx) / (length / 2)
            half = thick * (1 - p * p) * (0.75 + 0.25 * math.sin(x * 0.09 + cy))
            for y in range(int(cy - half), int(cy + half) + 1):
                if not 0 <= y < H:
                    continue
                under = (y - (cy - half)) / max(1, 2 * half)
                near_sun = max(0.0, 1 - math.hypot(x - SUN[0], y - SUN[1]) / 360)
                dark = (52, 44, 60) if cy < 120 else (82, 64, 76)
                lit = mix((150, 98, 90), (240, 196, 140), near_sun)
                c = mix(dark, lit, max(0.0, min(1.0, under * 0.6 + near_sun * 0.8)))
                if under > 0.75 and near_sun > 0.2:
                    c = mix(c, (252, 226, 170), 0.6)
                if BAYER[y % 4][x % 4] < 0.92:
                    L.put(x, y, c)
    # last stars in the dark top-left
    for _ in range(70):
        x, y = rng.randrange(0, 330), rng.randrange(0, 110)
        if rng.random() < (1 - y / 110) * (1 - x / 330):
            L.put(x, y, (196, 196, 210) if rng.random() < 0.3 else (120, 120, 140))
    # birds
    for bx, by in ((380, 140), (392, 134), (402, 142), (300, 120)):
        L.put(bx - 1, by - 1, (40, 34, 44))
        L.put(bx, by, (40, 34, 44))
        L.put(bx + 1, by - 1, (40, 34, 44))
    return L


def hill_band(L, line, top_col, bot_col, lit_col, y_end, seed, light_side=1):
    n = fbm(W, H, 16, seed, 3)
    for x in range(W):
        top = int(line[x])
        slope = line[min(W - 1, x + 1)] - line[max(0, x - 1)]
        for y in range(max(0, top), y_end):
            t = (y - top) / max(1, y_end - top)
            c = mix(top_col, bot_col, min(1.0, t * 1.6))
            if slope * light_side < -0.4 and y - top < 8 and n[y, x] > 0.4:
                c = mix(c, lit_col, 0.7)
            elif y - top < 2:
                c = mix(c, lit_col, 0.5)
            L.put(x, y, c)


def castle(L, cx, base):
    """The distant royal castle: towers and a keep, silhouetted against dawn."""
    stone, stone_lit, roof = (52, 44, 58), (124, 92, 92), (40, 34, 48)

    def block(x0, x1, top, crenel=True):
        for x in range(x0, x1):
            for y in range(top, base):
                c = stone_lit if x >= x1 - 2 else stone
                L.put(x, y, c)
            if crenel and (x - x0) % 4 < 2:
                L.put(x, top - 1, stone_lit if x >= x1 - 2 else stone)
                L.put(x, top - 2, stone_lit if x >= x1 - 2 else stone)

    def tower(x0, w, top, cone_h):
        block(x0, x0 + w, top, crenel=False)
        for i in range(cone_h):
            span = (w / 2 + 1) * (1 - i / cone_h)
            for x in range(int(x0 + w / 2 - span), int(x0 + w / 2 + span) + 1):
                L.put(x, top - i, (88, 64, 72) if x > x0 + w / 2 else roof)
        L.put(x0 + w // 2, top - cone_h - 1, roof)
        L.put(x0 + w // 2, top - cone_h - 2, (150, 70, 60))  # banner
        L.put(x0 + w // 2 + 1, top - cone_h - 2, (150, 70, 60))

    block(cx - 34, cx + 34, base - 16)
    block(cx - 14, cx + 14, base - 32)
    tower(cx - 40, 9, base - 28, 12)
    tower(cx + 31, 9, base - 30, 12)
    tower(cx - 6, 12, base - 50, 16)
    tower(cx + 16, 7, base - 40, 10)
    for wx, wy in ((cx - 2, base - 40), (cx + 2, base - 40), (cx - 22, base - 10), (cx + 22, base - 10), (cx + 34, base - 22)):
        L.put(wx, wy, GOLDR[3])
        L.put(wx, wy + 1, GOLDR[1])
    # wall down the ridge
    for x in range(cx + 34, cx + 70):
        y = base + (x - cx - 34) * 0.35
        for yy in range(int(y) - 5, int(y) + 1):
            L.put(x, yy, stone if x % 7 else stone_lit)
        if x % 4 < 2:
            L.put(x, int(y) - 6, stone)


def far():
    L = Layer(W, H)
    # distant range, hazy violet
    line1 = ridge_line(W, 236, 22, 0.009, 21)
    hill_band(L, line1, (92, 72, 90), (84, 68, 86), (168, 112, 104), 300, 1)
    # the castle ridge on the right, rising toward the sun
    ridge = [248 - 34 * math.exp(-((x - 440) / 90) ** 2) + 3 * math.sin(x * 0.05) for x in range(W)]
    hill_band(L, ridge, (66, 54, 70), (56, 48, 62), (150, 98, 92), 310, 2)
    castle(L, 440, int(ridge[440]) + 2)
    # rolling middle hills with field strips and hedgerows
    mid = [276 + 12 * math.sin(x * 0.011 + 0.6) + 5 * math.sin(x * 0.037) for x in range(W)]
    n = fbm(W, H, 24, 8, 3)
    for x in range(W):
        top = int(mid[x])
        for y in range(top, H):
            band = int((y - top + x * 0.12) / 7) % 3
            c = [(52, 58, 50), (60, 64, 52), (46, 52, 46)][band]
            if n[y, x] > 0.62:
                c = mix(c, (78, 74, 58), 0.5)
            if y - top < 2:
                c = (118, 96, 80)
            L.put(x, y, c)
    rng = random.Random(4)
    for _ in range(40):  # hedge-row bushes and lone trees
        x = rng.randrange(0, W)
        y = int(mid[x]) + rng.randrange(2, 30)
        r = rng.uniform(1.5, 4)
        for yy in range(int(y - r * 1.4), int(y + 1)):
            for xx in range(int(x - r), int(x + r) + 1):
                if (xx - x) ** 2 + ((yy - y) / 1.4) ** 2 <= r * r:
                    L.put(xx, yy, (40, 52, 44) if xx < x + r * 0.3 else (86, 84, 64))
    # morning mist between the layers, thicker toward the sun
    fog = fbm(W, H, 40, 31, 3)
    for y in range(240, 310):
        for x in range(W):
            a = max(0.0, 1 - abs(y - 274) / 26) * (fog[y, x] * 1.3 - 0.25) * (0.6 + 0.4 * x / W)
            if a > BAYER[y % 4][x % 4] and L.get(x, y):
                L.put(x, y, mix(L.get(x, y), (190, 146, 130), 0.35))
    return L


_LEAF = fbm(W * 3, H * 3, 6, 44, 3)


def leaves_n(x, y):
    return _LEAF[int(y) % (H * 3), int(x) % (W * 3)]


def near():
    """The family cottage at the left, the garden, a fence and the path to the road."""
    L = Layer(W, H)
    ground = [318 - 14 * math.exp(-((x - 120) / 160) ** 2) + 2 * math.sin(x * 0.03) for x in range(W)]
    n = fbm(W, H, 8, 12, 3)
    for x in range(W):
        for y in range(int(ground[x]), H):
            t = (y - ground[x]) / 40
            c = mix((54, 66, 50), (28, 36, 30), min(1.0, t))
            if n[y, x] > 0.6:
                c = mix(c, FOREST, 0.6)
            if y - ground[x] < 1.5:
                c = (132, 112, 84)
            L.put(x, y, c)
    # dirt path winding from the door toward the lower right
    for y in range(306, H):
        t = (y - 306) / (H - 306)
        cx = 160 + t * t * 260
        half = 6 + t * 30
        for x in range(int(cx - half), int(cx + half)):
            edge = abs(x - cx) > half - 2
            c = (92, 74, 58) if not edge else (70, 58, 46)
            if (x * 7 + y * 13) % 23 == 0:
                c = (120, 100, 78)  # pebbles
            if x > cx + half * 0.3:
                c = mix(c, (150, 112, 84), 0.25)  # sunward side
            L.put(x, y, c)

    # cottage
    x0, x1, base = 50, 180, 312
    wall_top = 262
    plaster = [(58, 48, 44), (96, 82, 72), (126, 108, 92), (158, 134, 108)]
    for y in range(wall_top, base):
        for x in range(x0, x1):
            v = 0.35 + (x - x0) / (x1 - x0) * 0.5 + (n[y, x] - 0.5) * 0.25
            c = ramp(plaster, v, x, y)
            L.put(x, y, c)
    timber = [(30, 22, 18), (52, 38, 28), (74, 54, 38)]
    for bx in (x0, x0 + 42, x0 + 86, x1 - 4):  # posts
        for y in range(wall_top, base):
            for k in range(4):
                L.put(bx + k, y, timber[1] if k < 3 else timber[2])
    for y in (wall_top, wall_top + 1, wall_top + 2, base - 3, base - 2):  # beams
        for x in range(x0, x1):
            L.put(x, y, timber[1] if y % 3 else timber[0])
    for k in range(30):  # braces
        L.put(x0 + 4 + k * 1.3, wall_top + 3 + k, timber[1])
        L.put(x0 + 5 + k * 1.3, wall_top + 3 + k, timber[0])
    # door with planks and a latch
    for y in range(282, base - 3):
        for x in range(104, 122):
            c = timber[2] if (x - 104) % 5 else timber[0]
            if y in (288, 302):
                c = timber[0]
            L.put(x, y, c)
    L.put(118, 294, (150, 140, 120))
    for x in range(102, 124):
        L.put(x, 281, timber[0])
    # windows with warm light and shutters
    for wx in (66, 146):
        for y in range(276, 292):
            for x in range(wx, wx + 16):
                c = GOLD if (x - wx) % 8 and (y - 276) % 8 else timber[0]
                if c == GOLD and (x - wx + y) % 5 == 0:
                    c = GOLDR[3]
                L.put(x, y, c)
        for y in range(275, 293):
            for x in list(range(wx - 7, wx - 1)) + list(range(wx + 17, wx + 23)):
                L.put(x, y, (52, 70, 62) if (x % 3) else (36, 50, 44))
        for x in range(wx - 2, wx + 18):  # sill and flower box
            L.put(x, 293, timber[2])
            L.put(x, 294, timber[0])
            if x % 3 == 0:
                L.put(x, 292, (168, 72, 64) if x % 2 else (200, 170, 96))
    # thatched roof, overhanging, sun from the right
    thatch = [(44, 34, 26), (72, 58, 40), (104, 84, 56), (142, 114, 74), (186, 150, 98)]
    peak_x, peak_y = (x0 + x1) / 2, 196
    for y in range(peak_y, wall_top + 8):
        p = (y - peak_y) / (wall_top + 8 - peak_y)
        half = 16 + p * ((x1 - x0) / 2 + 2)
        for x in range(int(peak_x - half), int(peak_x + half)):
            rel = (x - peak_x) / half
            v = 0.35 + rel * 0.35 + (n[y, x] - 0.5) * 0.5
            if (x * 3 + y * 7) % 11 == 0:
                v -= 0.25  # straw strands
            if y - peak_y < 6:
                v += 0.15  # ridge cap
            c = ramp(thatch, v, x, y)
            if y > wall_top + 4 and (x + y) % 3:
                c = thatch[0]  # ragged eave edge
            L.put(x, y, c)
    for x in range(int(peak_x - 16), int(peak_x + 16)):  # ridge binding
        L.put(x, peak_y + 4, thatch[1])
    # stone chimney with smoke drifting right
    for y in range(184, 226):
        for x in range(140, 152):
            c = (88, 80, 80) if (x // 4 + y // 3) % 2 else (64, 58, 60)
            if x > 148:
                c = mix(c, (170, 124, 100), 0.4)
            if y % 3 == 0:
                c = (44, 40, 42)
            L.put(x, y, c)
    for i in range(110):
        sx = 146 + i * 0.9 + 6 * math.sin(i * 0.12)
        sy = 182 - i * 0.8
        a = max(0.0, 1 - i / 110)
        for k in range(1 + i // 14):
            if BAYER[int(sy) % 4][int(sx + k) % 4] < a * 0.7:
                L.put(sx + k, sy, (172, 150, 150), 140)
    # woodpile, barrel and a bench by the door
    for row in range(4):
        for i in range(6 - row):
            cx, cy = 26 + i * 7 + row * 3.5, 308 - row * 6
            for y in range(int(cy - 3), int(cy + 3)):
                for x in range(int(cx - 3), int(cx + 3)):
                    d = math.hypot(x - cx, y - cy)
                    if d < 3:
                        L.put(x, y, (146, 112, 72) if d < 1.5 else (82, 56, 36))
    for y in range(292, 312):
        for x in range(186, 200):
            c = (96, 68, 44) if x < 196 else (128, 92, 58)
            if y in (295, 308):
                c = (60, 60, 64)
            L.put(x, y, c)
    # garden: rows of cabbages and bean poles
    rng = random.Random(9)
    for row in range(3):
        for i in range(9):
            gx, gy = 214 + i * 12 + row * 4, 318 + row * 9
            for y in range(gy - 3, gy + 2):
                for x in range(gx - 4, gx + 5):
                    if (x - gx) ** 2 + ((y - gy) * 1.6) ** 2 < 16:
                        L.put(x, y, (70, 106, 70) if x > gx else (44, 72, 50))
            L.put(gx + 1, gy - 2, (128, 150, 96))
    for px in range(338, 360, 7):
        for y in range(286, 322):
            L.put(px, y, (90, 66, 44))
        for y in range(288, 318, 3):
            L.put(px + rng.choice((-1, 1)), y, (66, 110, 64))
    # fence along the garden
    for x in range(206, 390, 12):
        y0 = int(ground[x]) + 4
        for y in range(y0 - 22, y0):
            L.put(x, y, (78, 58, 40))
            L.put(x + 1, y, (112, 84, 56))
        L.put(x, y0 - 23, (112, 84, 56))
    for rail in (12, 4):
        for x in range(206, 390):
            y = int(ground[x]) + 4 - rail - 6
            L.put(x, y, (96, 72, 48) if x % 9 else (62, 46, 32))
            L.put(x, y + 1, (62, 46, 32))
    # a lone oak on the right framing the scene
    tx, tb = 592, 326
    bark = [(26, 20, 18), (44, 32, 26), (70, 50, 38), (112, 80, 58)]
    for y in range(176, tb):
        flare = max(0.0, (y - (tb - 14)) / 14) * 10
        w = 11 + (y - 176) * 0.03 + flare
        for x in range(int(tx - w / 2), int(tx + w / 2) + 1):
            rel = (x - tx) / (w / 2)
            v = 0.25 + rel * 0.45 + (n[y, x] - 0.5) * 0.3
            if (x * 5 + y) % 9 == 0:
                v -= 0.25  # bark furrows
            L.put(x, y, ramp(bark, v, x, y))
    for (bx, by, ex, ey, wd) in ((tx - 2, 214, tx - 44, 168, 4), (tx + 2, 206, tx + 40, 160, 4), (tx, 190, tx - 12, 140, 3), (tx + 1, 196, tx + 22, 132, 3)):
        for k in range(60):
            t = k / 59
            x, y = bx + (ex - bx) * t, by + (ey - by) * t - math.sin(t * math.pi) * 6
            r = wd * (1 - t * 0.6)
            for xx in range(int(x - r), int(x + r) + 1):
                L.put(xx, y, bark[1] if xx < x else bark[2])
    canopy = [(14, 22, 20), (24, 40, 32), (40, 62, 44), (70, 88, 54), (128, 126, 72), (186, 162, 96)]
    blobs = [(tx - 46, 168, 26), (tx - 16, 140, 30), (tx + 24, 132, 30), (tx + 48, 166, 26), (tx + 4, 172, 26),
             (tx - 34, 136, 20), (tx + 44, 140, 22), (tx - 2, 116, 24), (tx - 60, 186, 16), (tx + 62, 188, 16)]
    blobs.sort(key=lambda b: b[1])
    for (bx, by, r) in blobs:
        for y in range(int(by - r), int(by + r * 0.8)):
            for x in range(int(bx - r), int(bx + r) + 1):
                d = math.hypot((x - bx) / r, (y - by) / (r * 0.85))
                edge = 0.86 + leaves_n(x, y) * 0.28
                if d < edge and 0 <= x < W:
                    nx, ny = (x - bx) / r, (y - by) / r
                    v = 0.38 + nx * 0.32 - ny * 0.28 - d * 0.1 + (leaves_n(x * 3, y * 3) - 0.5) * 0.5
                    L.put(x, y, ramp(canopy, v, x, y))
        for k in range(int(r)):  # leaf clumps catching the sun
            ang = rng.uniform(-1.3, 0.4)
            dd = rng.uniform(0.4, 0.85) * r
            L.put(bx + math.cos(ang) * dd, by + math.sin(ang) * dd, canopy[5])
    # foreground grass tufts and wildflowers
    for x in range(W):
        if rng.random() < 0.6:
            h = rng.randint(2, 7)
            for k in range(h):
                L.put(x, H - 1 - k - rng.randint(0, 6), (30, 42, 32) if k < h - 2 else (88, 104, 62))
        if rng.random() < 0.03:
            L.put(x, H - 12 - rng.randint(0, 20), rng.choice(((200, 170, 96), (186, 86, 78), (220, 214, 200))))
    return L


def main():
    for name, fn in (("sky", sky), ("far", far), ("near", near)):
        save(fn().image(), "assets", "environments", "hometown", name + ".png")


if __name__ == "__main__":
    main()
