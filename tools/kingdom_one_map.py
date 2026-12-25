"""A sample of the kingdom as ONE map: the city in the middle, the five lands around it
and growing into each other. Only pictures, nothing of it is in the game.

    python3 tools/kingdom_one_map.py

Writes docs/samples/kingdom_one_map.jpg (all of it) and kingdom_one_map_close.jpg (six
places at about the size they have while playing). Every thing is drawn at the size it
has in the game, so one unit here is one pixel of the game's world.
"""
import json
import math
import multiprocessing
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

import gen_kingdom as gk
from gen_world import fbm2, seg_dist, vnoise

ROOT = gk.ROOT
OUT = os.path.join(ROOT, "docs", "samples")
MW, MH = 7360, 5040
FIELDS, ASHES, RIDGE, FEN, CROWN = range(5)
SITES = [(300, 500, 0), (700, 1500, 0), (700, 2600, 0), (700, 3600, 0), (400, 4600, 0), (1500, 1700, 0), (1600, 2700, 0), (1250, 4300, 0), (1500, 3500, 0), (1300, 300, 0),
         (2500, 300, 1), (3300, 300, 1), (4300, 300, 1), (3000, 1200, 1), (4200, 1200, 1), (2450, 1050, 1), (4900, 700, 1),
         (5900, 300, 2), (6900, 500, 2), (6000, 1300, 2), (7000, 1500, 2), (5650, 2000, 2), (6800, 2350, 2), (5500, 2650, 2), (6300, 2400, 2),
         (2500, 3900, 3), (3500, 3900, 3), (4400, 3900, 3), (2400, 4700, 3), (3500, 4700, 3), (4400, 4700, 3), (2700, 3500, 3), (4700, 3500, 3),
         (5700, 3600, 4), (6700, 3500, 4), (5700, 4600, 4), (6700, 4500, 4), (7200, 3300, 4), (6200, 3150, 4)]
CX0, CX1, CY0, CY1 = 2460, 4900, 1660, 3380
AVE, SOUTH, NORTH = 2580, 3680, 4560
KX0, KX1, KY = 3060, 4300, 2320
RIVER = gk.bend([(1500, -40), (1560, 300), (1470, 700), (1640, 1150), (1900, 1600), (1960, 2100), (1950, 2480), (1950, 2680), (1980, 3050), (1930, 3500), (1930, 3700), (2060, 3950), (2300, 4160)])
LAVA = [gk.bend(p) for p in ([(3180, -40), (3230, 160), (3100, 330), (2960, 560), (2760, 760), (2660, 960), (2480, 1120), (2380, 1330)], [(4260, -40), (4330, 200), (4560, 420), (4740, 640), (4760, 900)],
                             [(2380, -40), (2430, 200), (2560, 380), (2540, 620), (2700, 800)])]
LAVA_LAKES = [(3080, 350, 190, 100), (4650, 440, 210, 110), (4770, 930, 170, 90), (2540, 420, 130, 80), (2380, 1340, 90, 50), (3900, 1420, 100, 46)]
LAKES = [(2380, 4200, 330, 160), (3220, 4130, 210, 100), (4120, 4520, 290, 130), (4760, 3800, 220, 110), (3480, 4800, 270, 100), (2860, 4860, 180, 80), (4950, 4600, 200, 110), (2700, 3560, 130, 60), (4330, 3640, 150, 60)]
CLEAR = [(420, 1190, 130, 66), (6950, 2120, 170, 74), (7050, 3950, 180, 90), (5350, 4300, 150, 80), (300, 4330, 150, 70)]  # lakes of clean water
ROADS = [gk.bend(p) for p in (
    [(-40, 2620), (400, 2570), (1000, 2620), (1500, 2590), (1780, AVE), (2120, AVE), (2300, AVE), (CX0, AVE)],
    [(1000, 2620), (930, 2250), (1010, 1850), (930, 1400), (1010, 950), (900, 500), (960, 240)], [(1000, 2620), (1060, 3000), (960, 3450), (1030, 3950), (900, 4400), (960, 4700)],
    [(960, 3450), (1400, 3610), (1760, 3600), (2110, 3600), (2500, 3700), (2950, 3640), (3540, 3800)],
    [(NORTH, CY0), (4540, 1480), (4260, 1240), (3860, 1100), (3700, 800), (3760, 520), (3700, 290)], [(3860, 1100), (3400, 1180), (3020, 1130), (2860, 1240)], [(4260, 1240), (4700, 1260), (4960, 1340)],
    [(CX1, AVE), (5250, 2570), (5650, 2470), (5980, 2260), (6050, 1990), (6050, 1600), (6200, 1440), (6500, 1370), (6560, 1260), (6560, 960), (6380, 800), (6300, 720), (6300, 440), (6500, 330), (6800, 310)],
    [(6050, 1600), (5850, 1480), (5640, 1400)], [(6500, 1370), (6700, 1480), (6860, 1500)],
    [(5650, 2470), (5900, 2620), (6100, 2740), (6100, 3060), (6160, 3400), (6120, 3850), (6240, 4180), (6540, 4400), (6800, 4480)], [(6160, 3400), (6420, 3620), (6720, 3640)], [(6120, 3850), (5920, 4240), (5700, 4500)],
    [(SOUTH, CY1), (3690, 3560), (3540, 3800), (3680, 4090), (4150, 4240), (4650, 4180), (5100, 4060), (5600, 4020), (6120, 3850)], [(3680, 4090), (3400, 4380), (3000, 4500), (2660, 4640)], [(4150, 4240), (4520, 4500), (4620, 4720)],
    [(3540, 3800), (3240, 3860), (2980, 3850)])]
STREETS_Y = [1960, 2160, 2370, AVE, 2800, 3000, 3200]
CLIFFS = [(5230, MW, 640, [6300]), (5420, MW, 1190, [6560]), (5330, 7100, 1900, [6050]), (5560, MW, 2980, [6100])]
FARMS = [(560, 560), (620, 2100), (1330, 2180), (600, 3180), (1370, 3080), (520, 4060)]


def near_lines(X, Y, lines):
    d = np.full(X.shape, 1e9)
    x0, x1, y0, y1 = X.min() - 260, X.max() + 260, Y.min() - 260, Y.max() + 260
    for pts in lines:
        for a, b in zip(pts, pts[1:]):
            if max(a[0], b[0]) > x0 and min(a[0], b[0]) < x1 and max(a[1], b[1]) > y0 and min(a[1], b[1]) < y1:
                d = np.minimum(d, seg_dist(X, Y, a[0], a[1], b[0], b[1]))
    return d


def land_at(X, Y):
    """Which land, and how close the next one is: near a border they lie in patches of each other."""
    wx = X + (fbm2(X, Y, 420, 5) - 0.5) * 620 + (fbm2(X, Y, 90, 6, 2) - 0.5) * 150
    wy = Y + (fbm2(X, Y, 420, 8) - 0.5) * 620 + (fbm2(X, Y, 90, 9, 2) - 0.5) * 150
    best = np.full((5, *X.shape), 1e9)
    for x, y, k in SITES:
        best[k] = np.minimum(best[k], np.hypot(wx - x, wy - y))
    order = np.argsort(best, axis=0)
    a, b = order[0], order[1]
    gap = np.take_along_axis(best, b[None], 0)[0] - np.take_along_axis(best, a[None], 0)[0]
    mix = fbm2(X, Y, 46, 77, 2)
    other = (gap < 230) & (mix > 0.5 + gap / 230 * 0.32)
    return np.where(other, b, a), gap, a


def fields_list():
    """The patchwork of the Royal Fields."""
    rng = random.Random(7)
    out = []
    for x0, x1 in ((50, 330), (350, 610), (630, 860), (1110, 1350), (1370, 1600), (1620, 1830)):
        y = 90
        while y < MH - 200:
            h = rng.choice((170, 200, 230))
            r = (x0 + rng.randint(0, 14), y, x1 - rng.randint(0, 14), y + h)
            cx, cy = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
            pts = [(u, v) for u in np.linspace(r[0], r[2], 7) for v in np.linspace(r[1], r[3], 5)]
            P = np.array(pts, float)
            clear = near_lines(P[:, 0], P[:, 1], ROADS).min() > 56 and near_lines(P[:, 0], P[:, 1], [RIVER]).min() > 96 and (land_at(P[:, 0], P[:, 1])[2] == 0).all()
            clear = clear and not any(r[0] < fx + 190 and r[2] > fx - 190 and r[1] < fy + 70 and r[3] + 20 > fy - 180 for fx, fy in FARMS)
            clear = clear and all(math.hypot((cx - a) / (c + 150), (cy - b) / (d + 110)) > 1 for a, b, c, d in CLEAR) and not (y > 4350 and x1 > 540)
            if clear and rng.random() < 0.96:
                out.append((*r, rng.choice(("wheat", "wheat", "wheat", "wheat", "cabbage", "turnip", "orchard", "sunflowers", "hay"))))
            y += h + rng.choice((44, 60, 76))
    return out


FIELDLIST = fields_list()


def texture(name, zoom, cache={}):
    k = (name, zoom)
    if k not in cache:
        side = round((256 if name in gk.LAID else 200) * zoom)
        cache[k] = np.asarray(gk.texture(name).resize((side, side), Image.LANCZOS), np.float32)
    return cache[k]


def ground(args):
    """One strip of the ground: colours and light."""
    wx, wy, w, h, zoom, top = args
    J, I = np.mgrid[top:min(top + 200, h), 0:w]
    X, Y = wx + I / zoom, wy + J / zoom
    PI, PJ = (I + round(wx * zoom)).astype(int), (J + round(wy * zoom)).astype(int)
    out = np.zeros((*X.shape, 3), np.float32)
    broad, fine, patch = fbm2(X, Y, 330, 13), (fbm2(X, Y, 26, 11, 2) - 0.5) * 2, fbm2(X, Y, 78, 57, 2)
    land, gap, _ = land_at(X, Y)

    def lay(m, name):
        t = texture(name, zoom)
        s = t.shape[0]
        shift = 0 if name in gk.WHOLE else np.where(patch[m] > 0.52, s // 2 + 7, 0)
        out[m] = t[(PJ[m] + shift) % s, (PI[m] + shift) % s]

    snow = np.clip((1500 - Y) / 900, 0, 1) * np.clip((X - 5100) / 500, 0, 1)
    F, A, R, S, C = (land == k for k in range(5))
    lay(F, "meadow"), lay(F & (broad + fine * 0.03 > 0.53), "grass"), lay(F & (fbm2(X, Y, 260, 88) > 0.64), "forest")
    lay(A, "ash"), lay(A & (broad + fine * 0.04 > 0.5), "cinder")
    light0 = np.where(A, 1.22, 1.0)
    lay(R, "pinewood"), lay(R & (broad + fine * 0.05 > 0.47), "stone"), lay(R & (broad * 0.6 + snow * 0.75 + fine * 0.04 > 0.72), "snow")
    lay(S, "fen"), lay(S & (broad + fine * 0.04 > 0.5), "mud"), lay(S & (fbm2(X, Y, 260, 88) > 0.58), "fenwood")
    lay(C, "pale"), lay(C & (broad + fine * 0.05 > 0.5), "paleflags"), lay(C & (fbm2(X, Y, 260, 88) > 0.62), "palewood")
    light = light0 * (1 + (fbm2(X, Y, 300, 21) - 0.5) * 0.4)
    # fields
    for x0, y0, x1, y1, kind in FIELDLIST:
        m = (X > x0 + fine * 5) & (X < x1 + fine * 5) & (Y > y0 + fine * 5) & (Y < y1 + fine * 5)
        if m.any():
            lay(m, {"wheat": "wheat", "cabbage": "soil", "turnip": "soil", "sunflowers": "soil", "hay": "meadow", "orchard": "grass"}[kind])
            if kind == "hay":
                out[m] = out[m] * 0.5 + np.array((150, 128, 62)) * 0.5
            rim = np.minimum.reduce([X - x0, x1 - X, Y - y0, y1 - Y])
            light[m] *= 0.82 + 0.18 * np.clip(rim[m] / 14, 0, 1)
    # worn earth under the farms and camps, marble under the old halls
    for x, y, rx, ry, name in ([(fx, fy, 190, 84, "earth") for fx, fy in FARMS] + [(1520, 2530, 150, 70, "cobble"), (6870, 1500, 330, 180, "earth"), (5640, 1330, 260, 100, "gravel"), (5560, 2260, 250, 110, "gravel"), (6820, 260, 230, 100, "cave"),
                               (6720, 3620, 440, 170, "marble"), (6800, 4490, 330, 190, "marble"), (5700, 4490, 230, 120, "paleflags"), (5840, 3480, 300, 140, "earth"), (3700, 270, 280, 130, "crust"), (3300, 880, 270, 120, "crust"),
                               (4980, 1290, 230, 130, "flags"), (2830, 1220, 190, 80, "cave"), (4430, 4380, 1, 1, "flags"), (4640, 4720, 240, 110, "mossflags"), (4420, 4020, 250, 80, "mossflags"), (2640, 4650, 210, 100, "earth"), (2860, 3830, 240, 130, "earth")]):
        m = np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.10 + (patch - 0.5) * 0.5 < 1
        if m.any():
            lay(m, name)
    # water
    d = near_lines(X, Y, [RIVER]) + fine * 6 + (patch - 0.5) * 26
    deep = 52 - d
    dirty = np.zeros(X.shape, bool)
    for lakes, foul in ((CLEAR, False), (LAKES, True)):
        for x, y, rx, ry in lakes:
            v = (1 - np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.05 + (patch - 0.5) * 0.45) * min(rx, ry)
            dirty |= foul & (v > -30) & (v > deep)
            deep = np.maximum(deep, v)
    foul = dirty | (S & (Y > 3500))
    for m, tail in ((~foul, ("shore", "shallow", "deep")), (foul, ("mud", "bogedge", "bog"))):
        lay(m & (deep > -16) & (deep <= 0), tail[0]), lay(m & (deep > 0), tail[1]), lay(m & (deep > 17), tail[2])
    foam = (deep > 0) & (deep < 4) & (vnoise(X, Y, 3, 210) > 0.42)
    out[foam] = np.where(foul[foam][:, None], (86, 112, 74), (150, 176, 168))
    light[deep > -4] = 1
    # fire: glowing in the middle, a dark crust at its banks
    hot = near_lines(X, Y, LAVA) + fine * 7 + (patch - 0.5) * 30
    v = 27 - hot
    for x, y, rx, ry in LAVA_LAKES:
        v = np.maximum(v, (1 - np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.05 + (patch - 0.5) * 0.5) * min(rx, ry))
    # cracks that open toward the fire
    crack = np.abs(fbm2(X, Y, 150, 31, 2) - 0.5) * 2
    lay(A & (v > -40), "crust")
    slope = np.hypot(*np.gradient(crack)) * zoom + 1e-6
    small = A & (crack / slope < 2.0 * np.clip((1560 - Y) / 500, 0, 1)) & (patch > 0.4) & (v < -20) & (near_lines(X, Y, ROADS) > 60)
    lay(v > 0, "lava")
    out[(v > 0) & (v < 4)] = (255, 206, 104)
    out[small] = (236, 104, 30)
    light[(v > 0) | small] = 1.08
    glow = np.clip(1 + v / 130, 0, 1) ** 2 * (v <= 0)
    # roads
    road = near_lines(X, Y, ROADS) + fine * 5
    inside = (X > CX0) & (X < CX1) & (Y > CY0 - 40) & (Y < CY1)
    dry = (deep < -2) & (v < 0) & ~inside & (road < 27)
    for k, name in enumerate(("road", "ashroad", "gravel", "fenpath", "paleroad")):
        lay(dry & (land == k), name)
    light[dry] *= 1.04 - 0.16 * (np.abs(np.abs(road[dry] - 1) - 11) < 3)  # the wheels' tracks
    light[(road >= 27) & (road < 33) & ~inside] *= 0.86
    # the city
    lay(inside, "grass")
    if inside.any():
        st = np.full(X.shape, 1e9)
        for y in STREETS_Y:
            r = 40 if y == AVE else 27
            blocked = (X > KX0 - 20) & (X < KX1 + 20) & (y < KY + 40)
            st = np.where(blocked | (X < CX0 + 60) & (y != AVE) | (X > CX1 - 60) & (y != AVE), st, np.minimum(st, np.abs(Y - y) - r))
        for x, a, b, r in ((SOUTH, KY, CY1, 46), (NORTH, CY0 - 40, 3200, 30), (2540, 1960, 3200, 26), (3010, 1960, 3200, 26), (4350, 1960, 3200, 26), (4820, 1960, 3200, 26), (3310, AVE, 3200, 24), (4050, AVE, 3200, 24)):
            st = np.where((Y > a) & (Y < b + 24), np.minimum(st, np.abs(X - x) - r), st)
        lay(inside & (st < fine * 1.5), "paving")
        light[inside & (st > 0) & (st < 7)] *= 0.72
        plaza = inside & (X > 3330) & (X < 4030) & (Y > 2610) & (Y < 2990)
        lay(plaza, "cobble")
        yard = (X > SOUTH - 330) & (X < SOUTH + 330) & (Y > 2020) & (Y < KY) | (np.abs(X - SOUTH) < 560) & (np.abs(Y - 2090) < 30)
        lay(yard & inside, "tiles")
        lawn = inside & ~plaza & ~yard & (st >= 0)
        light[lawn] *= 1.08
        edge = np.minimum.reduce([X - CX0, CX1 - X, Y - CY0, CY1 - Y])
        light[inside] *= 1 - 0.4 * np.clip(1 - edge[inside] / 34, 0, 1)
    rim = np.maximum.reduce([CX0 - X, X - CX1, Y - CY1])
    light *= 1 - 0.4 * np.clip(1 - np.abs(rim - 14) / 26, 0, 1) * (Y > CY0 - 60) * ~inside * (rim > 0)
    # far from every land's heart it stays its own; light of the lands
    out *= light[..., None]
    out += glow[..., None] * np.array((150, 50, 8), np.float32)
    return top, out, land.astype(np.uint8), np.where(inside, -99, np.minimum.reduce([road - 27, -deep - 6, -v - 8])).astype(np.float32)


# ------------------------------------------------------------------ things
ASH, SNOW, WILT, PALE = (0.55, 0.48, 0.5), (1.1, 1.13, 1.22), (0.66, 0.85, 0.66), (1.2, 1.14, 1.34)
TINT = [(1, 1, 1), ASH, SNOW, WILT, PALE]
FLATS = ("stone_bridge", "rune_circle", "stone_steps", "marble_stairs", "cliff_stairs", "rail_", "lily", "dock", "crop_", "blooms", "tuft")


class Things:
    def __init__(self):
        self.all, self.taken, self.glow = [], [], []
        self.grid = {}

    def put(self, name, x, y, tint=None, flip=False, r=None, k=1.0, keep=True):
        own = name in gk.NEW
        self.all.append((-1 if name.startswith(FLATS) else 0, y, x, name, tuple(tint) if tint else (1, 1, 1), flip, k))
        if keep:
            w = gk.size_of(name)[0]
            self.block(x, y - 8, r if r else w * 0.46)
        if name in ("lamp", "brazier", "campfire", "fire_cauldron", "demon_portal", "city_forge"):
            self.glow.append((x, y - (46 if name in ("lamp", "brazier") else 20), 90 if name in ("lamp", "brazier") else 150, (255, 160, 70) if name != "demon_portal" else (255, 50, 30)))
        if name in ("crystals",) or name == "corrupted_castle":
            self.glow.append((x, y - 40, 110, (150, 110, 255)))

    def block(self, x, y, r):
        self.taken.append((x, y, r))
        for i in range(int((x - r) // 200), int((x + r) // 200) + 1):
            for j in range(int((y - r) // 200), int((y + r) // 200) + 1):
                self.grid.setdefault((i, j), []).append((x, y, r))

    def free(self, x, y, r):
        for i in range(int((x - r) // 200), int((x + r) // 200) + 1):
            for j in range(int((y - r) // 200), int((y + r) // 200) + 1):
                for a, b, c in self.grid.get((i, j), ()):
                    if (x - a) ** 2 + (y - b) ** 2 < (r + c) ** 2:
                        return False
        return True


def person(t, who, x, y, row=0, flip=False):
    t.all.append((0, y, x, "@%s:%d" % (who, row), (1, 1, 1), flip, 1.0))
    t.block(x, y, 12)


def city(t, rng):
    def wall(a, b, y):
        n = max(1, math.ceil((b - a) / 236))
        for i in range(n):
            t.put("city_wall_h", a + 118 + (b - a - 236) * (i / (n - 1) if n > 1 else 0.5), y, keep=False)

    def side(x, a, b):
        y = a + 69
        while y < b + 40:
            t.put("city_wall_v", x, min(y, b), keep=False)
            y += 69
    for y, gate in ((CY0, NORTH), (CY1, SOUTH)):
        wall(CX0, gate - 100, y), wall(gate + 100, CX1, y)
        t.put("city_gate", gate, y + 1, keep=False)
        for x in range(CX0 + 480, CX1 - 200, 480):
            if abs(x - gate) > 220:
                t.put("city_tower", x, y + 3, keep=False)
    for x in (CX0, CX1):
        side(x, CY0, AVE - 70), side(x, AVE + 190, CY1)
        for y in (CY0 + 6, 2120, AVE - 70, AVE + 190, 3080, CY1 + 6):
            t.put("city_tower", x, y, keep=False)
    # the castle in its own walls
    wall(KX0, SOUTH - 100, KY), wall(SOUTH + 100, KX1, KY)
    t.put("city_gate", SOUTH, KY + 1, keep=False)
    for x in (KX0, KX1):
        side(x, CY0, KY)
        t.put("city_tower", x, KY + 6, keep=False)
    for s in (-1, 1):
        t.put("castle_wing", SOUTH + s * 300, 2032, flip=s > 0), t.put("castle_wing", SOUTH + s * 470, 2016, flip=s > 0)
        t.put("royal_banner", SOUTH + s * 90, 2070), t.put("royal_banner", SOUTH + s * 140, KY + 30), t.put("brazier", SOUTH + s * 58, 2080), t.put("brazier", SOUTH + s * 92, KY + 36)
        t.put("fountain", SOUTH + s * 210, 2170), t.put("king_statue", SOUTH + s * 120, 2260), t.put("lamp", SOUTH + s * 300, 2130), t.put("lamp", SOUTH + s * 300, 2240)
        for row, y in enumerate((2140, 2200, 2260)):
            for i in range(2):
                t.put("hedge", SOUTH + s * (400 + i * 84), y, keep=False)
            for i in range(8):
                t.put("blooms_%d" % ((i + row) % 4), SOUTH + s * (368 + i * 24), y + 22 + i % 2 * 5, keep=False)
        for i in range(5):
            t.put(("oak_0", "oak_olive", "oak_2")[i % 3], SOUTH + s * (90 + i * 105), 1764 - i % 2 * 26, keep=False)
        person(t, "gate_guard_west", SOUTH + s * 40, 2096), person(t, "gate_guard_west", SOUTH + s * 70, KY + 60)
    t.put("castle_front", SOUTH, 2050), t.put("stone_steps", SOUTH, 2094)
    person(t, "king", SOUTH, 2190), person(t, "advisor", SOUTH + 34, 2196), person(t, "guard_captain", SOUTH - 34, 2200)
    # the market
    t.put("fountain", SOUTH, 2820)
    t.put("fountain", SOUTH, 2820, k=1.0) if False else None
    for s in (-1, 1):
        for i, x in enumerate((130, 262)):
            t.put("market_stall_%d" % (1 + i % 2), SOUTH + s * x, 2740, flip=s > 0), t.put("market_stall_%d" % (2 - i % 2), SOUTH + s * x, 2920, flip=s < 0)
            t.put("crate", SOUTH + s * (x + 62), 2742, keep=False), t.put("barrel", SOUTH + s * (x + 62), 2922, keep=False)
        t.put("lamp", SOUTH + s * 70, 2650), t.put("lamp", SOUTH + s * 70, 2976), t.put("bench", SOUTH + s * 78, 2850), t.put("royal_banner", SOUTH + s * 330, 2660), t.put("flower_box", SOUTH + s * 60, 2770)
    # the shops look onto the avenue and the square
    front = AVE - 46
    for n, x in (("guild_hall", 3190), ("potion_shop", 3372), ("robe_maker", 3528), ("jeweller", 3850), ("spellbook_shop", 4000), ("tavern", 4172)):
        t.put(n, x, front)
    t.put("city_forge", 4450, 2766), t.put("anvil", 4456, 2770, keep=False)
    # rows of houses
    town = ["town_house_red", "town_house_straw", "city_house_red", "city_house_blue", "town_house_small", "city_house_red"]
    blocks = []
    for y in (1960, 2160, 2370):
        blocks += [(y, 2574, 2980), (y, 4384, 4526), (y, 4596, 4790)]
    blocks += [(AVE - 14, 2574, 2980), (AVE - 14, 4384, 4526), (AVE - 14, 4596, 4790), (2800, 2574, 2980), (2800, 3040, 3282), (2800, 4596, 4790), (2800, 4084, 4320),
               (3000, 3040, 3282), (3000, 4084, 4320), (3000, 4384, 4526), (3000, 4596, 4790), (3200, 3040, 3282), (3200, 3340, 3624), (3200, 3740, 4020), (3200, 4084, 4320), (3200, 4384, 4526), (3200, 4596, 4790)]
    for y, a, b in blocks:
        x, foot = a, y - 32
        rich = y < 2100
        while True:
            if (y, a) == (3200, 3040):
                name = "hall"
            elif rich and b - x > 226:
                name = "mansion"
            else:
                name = rng.choice(town)
            w = gk.size_of(name)[0]
            if x + w > b + 4:
                name = next((n for n in ("town_house_small", "city_house_blue") if x + gk.size_of(n)[0] <= b + 4), "")
                if name == "":
                    break
                w = gk.size_of(name)[0]
            t.put(name, x + w / 2, foot, flip=rng.random() < 0.5)
            x += w
            if b - x > 26:
                t.put(rng.choice(("lamp", "flower_box", "barrel", "crate", "bush")), x + 10, foot + 2, keep=False)
            x += rng.choice((14, 22, 30))
        if b - x > 40:
            t.put(rng.choice(("oak_0", "oak_2", "autumn_oak")), x + (b - x) / 2, foot - 30)
    # the park, with a pond of its own
    for n, x, y in (("willow", 2610, 2930), ("great_oak", 2900, 2990), ("autumn_oak", 2700, 3140), ("oak_0", 2950, 3140), ("fountain", 2780, 3040), ("bench", 2720, 3060), ("bench", 2840, 3060), ("king_statue", 2780, 2940), ("oak_2", 2600, 3110), ("lamp", 2700, 2990), ("lamp", 2860, 3140)):
        t.put(n, x, y)
    for i in range(26):
        t.put("blooms_%d" % (i % 4), rng.uniform(2580, 2980), rng.uniform(2890, 3160), keep=False)
    for x in range(2520, 4860, 92):  # along the south wall and behind the first houses
        if abs(x - SOUTH) > 110:
            t.put(rng.choice(("oak_0", "oak_1", "oak_2", "oak_olive", "autumn_oak")), x + rng.uniform(-14, 14), 3300 + rng.uniform(-8, 8), k=0.86, keep=False)
    for y in range(2430, 3380, 150):
        for s in (-1, 1):
            if not 2600 < y < 3000:
                t.put("lamp", SOUTH + s * 58, y, keep=False)
    for x in list(range(2600, 3300, 170)) + list(range(4100, 4860, 170)):
        t.put("lamp", x, AVE + 54, keep=False)
    # everybody who is out today
    folk = ["city_man", "city_woman", "market_woman", "old_city_man", "noble_man", "noble_woman", "city_man_b", "city_woman_b", "market_woman_b", "noble_woman_b"]
    for _ in range(420):
        if rng.random() < 0.4:
            x, y = rng.uniform(3350, 4010), rng.uniform(2640, 2985)
        else:
            y = rng.choice(STREETS_Y) + rng.uniform(-12, 26)
            x = rng.uniform(CX0 + 110, CX1 - 110)
            if KX0 - 30 < x < KX1 + 30 and y < KY + 60:
                continue
        if t.free(x, y + 6, 17):
            person(t, rng.choice(folk), x, y, rng.choice((0, 2)), rng.random() < 0.5)


def cliffs(t):
    for x0, x1, y, stairs in CLIFFS:
        edges = [x0] + [e for c in stairs for e in (c - 56, c + 56)] + [x1]
        for i in range(0, len(edges), 2):
            a, b = edges[i], edges[i + 1]
            if i == 0:
                t.put("cliff_corner", a + 52, y, flip=True, keep=False)
                a += 100
            if i == len(edges) - 2 and x1 < MW:
                t.put("cliff_corner", b - 52, y, keep=False)
                b -= 100
            n = max(1, math.ceil((b - a) / 190))
            for k in range(n):
                t.put("cliff_wall", a + 96 + (b - a - 192) * (k / (n - 1) if n > 1 else 0.5), y, flip=(k + i) % 2 == 1, keep=False)
        for c in stairs:
            t.put("cliff_stairs", c, y, keep=False)
        for x in range(x0, x1, 60):
            t.block(x, y - 50, 62), t.block(x, y - 120, 50)


def places(t, rng):
    def many(tint, *things):
        for n, x, y, *more in things:
            t.put(n, x, y, tint=None if n in gk.NEW else tint, **(more[0] if more else {}))
    # Royal Fields
    for i, (x, y) in enumerate(FARMS):
        s = 1 if i % 2 else -1
        many(None, (("farmhouse", "town_house_straw", "cottage")[i % 3], x - 50 * s, y - 40), ("red_barn", x + 92 * s, y - 34), ("haystack", x + 20 * s, y + 6), ("haystack", x + 60 * s, y + 20), ("well", x - 120 * s, y + 10), ("cart", x - 30 * s, y + 40), ("beehives", x - 130 * s, y - 60), ("log_pile", x + 150 * s, y + 24))
        person(t, "city_man", x, y + 20), person(t, "market_woman", x - 80 * s, y + 24, 2)
    many(None, ("windmill", 740, 960), ("windmill", 1200, 820), ("windmill", 720, 1640), ("windmill", 1240, 3420), ("windmill", 700, 3420), ("watermill", 1800, 1700, {"flip": True}), ("toll_gate", 1700, AVE - 34), ("lamp", 1770, AVE - 40), ("lamp", 2130, AVE - 40), ("royal_banner", 1800, AVE - 44), ("royal_banner", 2100, AVE - 44),
         ("signpost", 1060, 2560), ("shrine", 300, 2520), ("milestone", 120, 2560), ("market_stall_1", 2250, AVE - 46), ("town_house_red", 2330, 2430), ("town_house_small", 2220, 2420), ("town_house_straw", 2300, 2790), ("town_house_small", 2190, 2800), ("well", 2380, 2700), ("trader_wagon_shop", 1420, 2560), ("trader_horse_stands", 1366, 2560))
    person(t, "trader", 1450, 2590), person(t, "city_woman", 1480, 2596, 2, True), person(t, "gate_guard_west", 1760, 2630)
    t.put("stone_bridge", 1950, AVE + 62, keep=False), t.put("stone_bridge", 1935, 3600 + 62, keep=False)
    # the bandits' hold
    for x in range(620, 1200, 128):
        t.put("camp_wall_h", x + 40, 4520, keep=False)
    many(None, ("tent_0", 700, 4620), ("tent_1", 1180, 4620), ("campfire", 900, 4720), ("hunter_shelter", 760, 4760), ("camp_loot", 1090, 4740), ("bandit_banner", 860, 4560), ("bandit_banner", 1010, 4560), ("spikes", 680, 4820), ("spikes", 1160, 4820), ("camp_watch", 560, 4530), ("camp_watch", 1260, 4530), ("cook_pot", 980, 4760), ("broken_wagon", 1280, 4740))
    # the burnt farm, where the ash begins
    many((0.7, 0.62, 0.6), ("hut_ruin_0", 2060, 1180), ("hut_ruin_1", 2200, 1240), ("dead_tree", 2140, 1300), ("cart", 2060, 1300), ("dead_tree", 1990, 1080))
    # Ashenfall
    many(ASH, ("flame_throne", 3700, 230), ("fire_cauldron", 3560, 250), ("fire_cauldron", 3840, 250), ("rock_spire", 3480, 210), ("rock_spire", 3920, 215), ("brazier", 3640, 330), ("brazier", 3760, 330), ("stone_hand", 3900, 330), ("rock_spire", 3420, 330),
         ("demon_portal", 3300, 850), ("giant_ribcage", 3120, 900), ("weapon_heap", 3400, 930), ("broken_catapult", 3480, 860), ("bones", 3260, 960), ("weapon_heap", 3170, 980), ("rock_spire", 3560, 790), ("broken_wagon", 3040, 1000),
         ("cave", 2800, 1190), ("crystals", 2690, 1210, {}), ("stalagmites", 2940, 1200), ("stalagmites", 2700, 1290),
         ("ruin_tower", 4860, 1250), ("ruin_wall", 4960, 1230), ("ruin_wall", 5040, 1230), ("ruin_tower", 5130, 1260), ("ruin_arch", 5000, 1400), ("broken_catapult", 5100, 1360), ("weapon_heap", 4880, 1330), ("bones", 5040, 1300), ("ruin_wall", 4880, 1410), ("ruin_wall", 5120, 1420),
         ("tent_0", 4400, 1440, {}), ("tent_1", 4700, 1460), ("campfire", 4660, 1500), ("royal_banner", 4480, 1500), ("royal_banner", 4620, 1420), ("spikes", 4350, 1370), ("spikes", 4430, 1360))
    for x in (4500, 4590):
        person(t, "gate_guard_north", x, 1560 + (x % 7))
    for x, y in ((3850, 700), (3620, 640), (4050, 620), (4420, 760), (4500, 1050), (2900, 760), (3350, 560), (2300, 700), (2750, 300), (4100, 300), (4900, 260), (2250, 260), (3250, 1350)):
        t.put("rock_spire", x, y)
    # Ironridge
    many(SNOW, ("mine_entrance", 5640, 1330), ("mine_cart", 5760, 1370), ("mine_cart", 5480, 1400), ("crate", 5550, 1360), ("barrel", 5530, 1366), ("lamp", 5580, 1350), ("log_pile", 5420, 1360),
         ("camp_great_hut", 6880, 1440), ("camp_hut_a", 6680, 1450), ("camp_hut_b", 7080, 1460), ("camp_drum", 6780, 1480), ("campfire", 6880, 1540), ("orc_totem", 6740, 1560), ("orc_totem", 7020, 1560), ("camp_cage", 7130, 1560), ("camp_loot", 6960, 1590), ("orc_banner", 6620, 1540), ("orc_banner", 6800, 1620), ("orc_banner", 6980, 1640), ("camp_skulls", 6700, 1630), ("camp_hut_a", 7220, 1450), ("goblin_rack", 7080, 1630),
         ("cave", 6840, 230), ("crystals", 6700, 240), ("crystals", 6990, 250), ("stalagmites", 6640, 300), ("stalagmites", 7060, 330), ("crystals", 6600, 180),
         ("town_house_red", 5460, 2220, {}), ("town_house_small", 5590, 2200, {}), ("city_house_red", 5720, 2230, {}), ("well", 5560, 2290), ("campfire", 5650, 2310), ("log_pile", 5400, 2290), ("cart", 5480, 2330),
         ("ore_mythril", 5900, 1010), ("ore_mythril", 6900, 1010), ("ore_mythril", 7180, 760), ("crystals", 5700, 400), ("crystals", 7100, 1040), ("signpost", 6120, 2130), ("milestone", 5180, 2510), ("lamp", 5000, 2530), ("lamp", 5000, 2640))
    for i in range(4):
        t.put("rail_straight", 5830 + i * 62, 1400, keep=False)
    person(t, "master_smith", 5690, 1390), person(t, "city_man", 5600, 2300), person(t, "city_woman", 5530, 2320, 2), person(t, "gate_guard_east", 4960, 2560), person(t, "gate_guard_east", 4960, 2640)
    # Shadowfen
    many(WILT, ("witch_hut", 3920, 3760), ("cook_pot", 3830, 3780), ("giant_mushrooms", 4030, 3770), ("giant_mushrooms", 3790, 3720), ("cemetery_gate", 2980, 3930), ("crypt", 2840, 3770), ("graves", 2720, 3820), ("graves", 2960, 3800), ("graves", 2760, 3890), ("graves", 2870, 3900), ("hooded_statue", 2700, 3740), ("hooded_statue", 3040, 3780), ("iron_fence", 2700, 3930), ("iron_fence", 2796, 3930), ("iron_fence", 2880, 3930),
         ("temple_front", 4420, 3980), ("hooded_statue", 4270, 4010), ("hooded_statue", 4570, 4010), ("brazier", 4320, 4050), ("brazier", 4520, 4050), ("pillar", 4220, 4060), ("pillar_short", 4620, 4060), ("ruin_wall", 4680, 3980),
         ("tent_0", 2560, 4600), ("tent_1", 2740, 4600), ("campfire", 2640, 4690), ("camp_loot", 2740, 4710), ("bandit_banner", 2640, 4580), ("hunter_shelter", 2520, 4710), ("spikes", 2820, 4660),
         ("altar", 4640, 4660), ("hooded_statue", 4500, 4690), ("hooded_statue", 4790, 4690), ("ruin_arch", 4660, 4840), ("fishing_hut", 3480, 4100, {}), ("dock", 3400, 4140, {"keep": False}), ("signpost", 3620, 3800), ("lamp", 3620, 3480, {}), ("lamp", 3750, 3480, {}), ("swamp_tree", 3300, 3700), ("swamp_tree", 4100, 4000), ("swamp_tree", 3000, 4300), ("swamp_tree", 4350, 4760), ("swamp_tree", 2300, 3760), ("swamp_tree", 3800, 4430), ("swamp_tree", 5050, 4350))
    t.put("rune_circle", 4640, 4780, keep=False)
    person(t, "gate_guard_south", 3620, 3450), person(t, "gate_guard_south", 3745, 3440), person(t, "old_city_man", 3520, 4130)
    for x, y, rx, ry in LAKES:
        for _ in range(int(rx / 14)):
            a, r = rng.uniform(0, 6.283), rng.uniform(0.2, 0.66)
            t.put("lily_flower" if rng.random() < 0.3 else "lily_pad", x + math.cos(a) * rx * r, y + math.sin(a) * ry * r, keep=False)
    # The Forgotten Crownlands
    many(PALE, ("corrupted_castle", 6720, 3560), ("broken_king_statue", 6480, 3680), ("king_statue", 6960, 3680, {}), ("ruin_tower", 6420, 3540), ("ruin_tower", 7040, 3560), ("pillar", 6560, 3730), ("pillar", 6880, 3740), ("pillar_short", 6620, 3760), ("ruin_wall", 6980, 3780), ("brazier", 6640, 3620), ("brazier", 6800, 3620),
         ("broken_catapult", 5720, 3430), ("broken_catapult", 5960, 3560), ("weapon_heap", 5820, 3500), ("weapon_heap", 5640, 3540), ("giant_ribcage", 5860, 3400), ("graves", 5700, 3600), ("graves", 5790, 3610), ("bones", 5900, 3490), ("weapon_heap", 5990, 3440), ("broken_wagon", 5580, 3440),
         ("dungeon_door", 5700, 4450), ("ruin_wall", 5620, 4446), ("ruin_wall", 5780, 4446), ("hooded_statue", 5580, 4540), ("hooded_statue", 5820, 4540), ("sarcophagus", 5600, 4610), ("sarcophagus", 5800, 4610), ("standing_stone", 5520, 4470), ("standing_stone", 5880, 4470),
         ("forgotten_throne", 6800, 4430), ("pillar", 6640, 4400), ("pillar", 6960, 4400), ("pillar", 6640, 4520), ("pillar", 6960, 4520), ("pillar_short", 6640, 4620), ("pillar_short", 6960, 4620), ("brazier", 6700, 4480), ("brazier", 6900, 4480), ("altar", 6800, 4640), ("stone_hand", 7080, 4560), ("broken_king_statue", 6540, 4600), ("relic_pile", 6880, 4640), ("relic_pile", 6300, 3300), ("ruin_arch", 6100, 3200), ("ruin_wall", 6010, 3210), ("ruin_wall", 6200, 3210))
    t.put("marble_stairs", 6800, 4490, keep=False)
    person(t, "prisoner_knight", 6160, 3300)


def grow(t, rng, land, clear, gap):
    """Woods, single trees and everything small, by the land they stand on."""
    H8, W8 = land.shape

    def at(m, x, y):
        return m[min(H8 - 1, max(0, int(y // 8))), min(W8 - 1, max(0, int(x // 8)))]
    for x0, y0, x1, y1, kind in FIELDLIST:
        t.block((x0 + x1) / 2, (y0 + y1) / 2, 1)
        if kind in ("cabbage", "turnip", "sunflowers"):
            for y in np.arange(y0 + 26, y1 - 2, 24 if kind != "sunflowers" else 34):
                for x in np.arange(x0 + 18, x1 - 10, 25 if kind != "sunflowers" else 40):
                    t.put("sunflowers" if kind == "sunflowers" else "crop_" + kind, x + rng.uniform(-2, 2), y, keep=False)
        elif kind == "orchard":
            for y in np.arange(y0 + 90, y1 + 4, 70):
                for x in np.arange(x0 + 40, x1 - 30, 78):
                    t.put("oak_olive" if rng.random() < 0.7 else "autumn_oak", x, y, k=0.8, keep=False)
        elif kind == "hay":
            for _ in range(6):
                t.put("haystack", rng.uniform(x0 + 30, x1 - 30), rng.uniform(y0 + 40, y1 - 6), keep=False)
        elif rng.random() < 0.5:
            t.put("scarecrow", (x0 + x1) / 2, (y0 + y1) / 2, keep=False)
        if kind != "hay":
            x = x0
            hedge = rng.random() < 0.35
            while x < x1 - 20:
                t.put("fence_h", x + 16, y1 + 14, keep=False) if not hedge else (t.put("hedge", x + 40, y1 + 16, keep=False) if x < x1 - 60 else None)
                x += 80 if hedge else 32
    farmed = np.zeros(land.shape, bool)
    for x0, y0, x1, y1, _ in FIELDLIST:
        farmed[max(0, (y0 - 20) // 8):(y1 + 30) // 8, max(0, (x0 - 12) // 8):(x1 + 12) // 8] = True
    trees = [{"oak_0": 3, "oak_1": 3, "oak_2": 3, "oak_olive": 2, "autumn_oak": 1.6, "great_oak": 0.1}, {"dead_tree": 5, "rock_spire": 0.6, "boulders": 1.6, "cliff_rock": 0.9, "thorns": 1},
             {"snow_pine": 5, "pine_0": 2, "pine_2": 2, "snow_rocks": 1, "boulders": 0.8, "cliff_rock": 0.8}, {"willow": 4, "dead_tree": 3, "oak_1": 1.4, "pine_1": 1.4, "giant_mushrooms": 0.9, "swamp_tree": 0.5},
             {"dead_tree": 4, "oak_2": 1.4, "pine_1": 1.6, "willow": 0.8, "pillar": 1, "pillar_short": 1.2, "standing_stone": 0.7, "ruin_wall": 0.8, "ruin_arch": 0.12}]
    small = [{"tuft": 5, "tuft_b": 5, "blooms_0": 2, "blooms_1": 2, "blooms_2": 2, "blooms_3": 2, "bush": 1.6, "bush_berry": 1, "rock_small": 0.8, "foxgloves": 0.8, "mushrooms": 0.3, "herb": 0.4}, {"rock_small": 4, "rock": 2, "bones": 1, "thorns": 1, "stump": 0.6, "ash_root": 0.8},
             {"rock_small": 3, "rock": 1.2, "tuft": 2, "snow_rocks": 0.6, "stump": 0.6, "ore_iron": 0.5, "fallen_log": 0.4}, {"tuft": 3, "ferns": 3, "mushrooms": 3, "reeds": 2, "swamp_flower": 1, "thorns": 0.8, "fallen_log": 0.4, "bush": 1, "bones": 0.3},
             {"tuft": 5, "tuft_b": 4, "rock_small": 2, "pillar_short": 0.5, "blooms_1": 1.4, "blooms_2": 1.4, "bones": 0.5, "relic_pile": 0.25, "rock": 0.8, "graves": 0.2}]
    base, spread = [0.05, 0.22, 0.24, 0.30, 0.18], [0.7, 0.7, 0.8, 0.85, 0.7]
    gy, gx = np.mgrid[0:MH:8, 0:MW:8]
    wood = fbm2(gx.astype(float), gy.astype(float), 300, 88)
    step = 46
    for y in range(20, MH + step, step):
        for x in range(0, MW + step, step):
            u, v = x + rng.uniform(-17, 17), y + rng.uniform(-17, 17)
            if not (0 < u < MW and 30 < v < MH) or at(farmed, u, v) or at(clear, u, v) < 24 or CX0 - 60 < u < CX1 + 60 and CY0 - 110 < v < CY1 + 40:
                continue
            k = int(at(land, u, v))
            thick = spread[k] if at(wood, u, v) > 0.57 else base[k]
            if min(u, MW - u, v, MH - v) < 60:
                thick = 0.9
            if rng.random() > thick:
                continue
            name = gk.pick(rng, trees[k])
            if k == RIDGE and v > 1700 and name.startswith("snow"):
                name = "pine_0" if name == "snow_pine" else "boulders"
            r = 16 if gk.size_of(name)[0] < 110 else 40
            tall = gk.size_of(name)[1]
            if any(at(clear, u, v - up) < 14 for up in range(20, int(tall) + 10, 24)):
                continue  # its crown would hide a road or the water
            if t.free(u, v, r) and (r < 20 or at(clear, u, v) > 60):
                t.put(name, u, v, tint=None if name in gk.NEW else TINT[k], flip=rng.random() < 0.5, r=r)
    for _ in range(26000):
        u, v = rng.uniform(4, MW - 4), rng.uniform(20, MH - 2)
        if at(farmed, u, v) or at(clear, u, v) < 5 or CX0 - 40 < u < CX1 + 40 and CY0 - 90 < v < CY1 + 6:
            continue
        k = int(at(land, u, v))
        name = gk.pick(rng, small[k])
        r = 8 if gk.size_of(name)[0] < 34 else 20
        if t.free(u, v, r):
            t.put(name, u, v, tint=None if name in gk.NEW else TINT[k], flip=rng.random() < 0.5, r=r)
    # reeds and stones at the water
    for _ in range(9000):
        u, v = rng.uniform(4, MW - 4), rng.uniform(20, MH - 2)
        c = at(clear, u, v)
        if -14 < c < 10 and near_lines(np.array([u]), np.array([v]), ROADS)[0] > 70 and int(at(land, u, v)) in (0, 3, 4, 2) and not (CX0 - 40 < u < CX1 + 40 and CY0 - 90 < v < CY1 + 6):
            t.put("reeds" if rng.random() < 0.75 else "rock_small", u, v, tint=TINT[int(at(land, u, v))], keep=False)


SHEETS = json.load(open(os.path.join(ROOT, "data", "npcs", "kingdom_sheets.json")))


def art(key, zoom, cache={}):
    name, tint, flip, k = key
    full = (key, zoom)
    if full in cache:
        return cache[full]
    if name[0] == "@":
        who, row = name[1:].split(":")
        s = SHEETS.get(who) or SHEETS[who[:-2]]
        w, h = s["frame"]
        im = Image.open(os.path.join(ROOT, "assets", "kingdom_people", who + ".png")).convert("RGBA").crop((0, int(row) * h, w, int(row) * h + h)).crop((0, 0, w, s["foot"]))
        size = (w * 44 / s["tall"], s["foot"] * 44 / s["tall"])
    else:
        own = name in gk.NEW
        im = Image.open(os.path.join(ROOT, "assets", "environments", "kingdom" if own else "greenfield", "props", name + ".png")).convert("RGBA")
        if own and "strip" in gk.NEW[name]:
            c, r = gk.NEW[name]["strip"][:2]
            im = im.crop((0, 0, im.width // c, im.height // r))
        size = gk.size_of(name)
    im = im.resize((max(1, round(size[0] * zoom * k)), max(1, round(size[1] * zoom * k))), Image.LANCZOS)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if tint != (1, 1, 1):
        a = np.asarray(im, np.float32).copy()
        a[..., :3] = np.clip(a[..., :3] * np.array(tint, np.float32), 0, 255)
        im = Image.fromarray(a.astype(np.uint8), "RGBA")
    cache[full] = im
    return im


def draw(t, wx, wy, w, h, zoom, pool):
    """The part of the map from (wx, wy), w x h pixels of picture."""
    strips = pool.map(ground, [(wx, wy, w, h, zoom, y) for y in range(0, h, 200)])
    base = np.concatenate([s[1] for s in strips])
    land = np.concatenate([s[2] for s in strips])
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    seen = []
    for layer, y, x, name, tint, flip, k in t.all:
        px, py = (x - wx) * zoom, (y - wy) * zoom
        if -300 * zoom < px < w + 300 * zoom and -20 < py < h + 330 * zoom:
            seen.append((layer, py, px, art((name, tint, flip, k), zoom), name))
    seen.sort(key=lambda s: (s[0], s[1]))
    shade = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(shade)
    for layer, y, x, im, name in seen:
        if layer < 0 or name.startswith(("city_wall_v",)):
            continue
        a, b = im.width * 0.46, max(2.0, min(im.width * 0.13, 16 * zoom))
        d.ellipse((x - a + 4 * zoom, y - b * 1.3, x + a + 7 * zoom, y + b * 0.9), fill=150)
    img.paste((10, 10, 18), (0, 0), shade.filter(ImageFilter.GaussianBlur(3.2 * zoom)))
    for _, y, x, im, _n in seen:
        img.paste(im, (round(x - im.width / 2), round(y - im.height + 2 * zoom)), im)
    a = np.asarray(img, np.float32).copy()
    # lights
    lamp = np.zeros((h // 4 + 1, w // 4 + 1, 3), np.float32)
    for x, y, r, colour in t.glow:
        px, py, pr = (x - wx) * zoom / 4, (y - wy) * zoom / 4, r * zoom / 4
        x0, x1, y0, y1 = max(0, int(px - pr)), min(lamp.shape[1], int(px + pr) + 1), max(0, int(py - pr)), min(lamp.shape[0], int(py + pr) + 1)
        if x0 < x1 and y0 < y1:
            Y, X = np.mgrid[y0:y1, x0:x1]
            lamp[y0:y1, x0:x1] += (np.clip(1 - np.hypot(X - px, Y - py) / pr, 0, 1) ** 2)[..., None] * np.array(colour, np.float32) * 0.30
    lamp = np.stack([np.asarray(Image.fromarray(lamp[..., c]).resize((w, h), Image.BILINEAR)) for c in range(3)], -1)
    a = a + lamp * (0.35 + a / 255)
    # the air of each land, soft across the borders
    Y, X = np.mgrid[0:h:8, 0:w:8]
    cloud = np.clip(fbm2(wx + X / zoom, wy + Y / zoom, 420, 41) * 2.0 - 0.72, 0, 1)
    for k, colour, thick in ((FEN, (112, 164, 118), 0.30), (CROWN, (168, 130, 214), 0.20), (ASHES, (150, 70, 40), 0.16), (RIDGE, (190, 206, 230), 0.12), (FIELDS, (255, 214, 120), 0.09)):
        m = Image.fromarray(((land[::8, ::8] == k) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9 * zoom))
        m = np.asarray(m, np.float32) / 255 * (0.3 + 0.7 * cloud[:m.height, :m.width])
        gx, gy = wx + X / zoom, wy + Y / zoom
        out = np.clip(np.maximum.reduce([CX0 - gx, gx - CX1, CY0 - 80 - gy, gy - CY1]) / 60, 0, 1)
        m = np.asarray(Image.fromarray((m * out * thick).astype(np.float32)).resize((w, h), Image.BILINEAR))[..., None]
        a = a * (1 - m) + np.array(colour, np.float32) * m
    return ImageEnhance.Contrast(ImageEnhance.Brightness(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")).enhance(1.2)).enhance(1.05)


FONT = os.path.join(ROOT, "assets", "fonts")


def write(d, x, y, words, size, colour=(243, 217, 158), stroke=6, font="Cinzel-Bold.woff2"):
    d.text((x, y), words, font=ImageFont.truetype(os.path.join(FONT, font), size), fill=colour, anchor="mm", stroke_width=stroke, stroke_fill=(16, 14, 18))


NAMES = [("Royal Fields", "Level 30 - 34", 640, 2820), ("Ashenfall", "Level 42 - 46", 3500, 1290), ("Ironridge", "Level 34 - 38", 6600, 2160), ("Shadowfen", "Level 38 - 42", 3130, 4660), ("Forgotten Crownlands", "Level 46 - 50", 6270, 3990), ("Valedorn", "The city", SOUTH, 2470)]
SPOTS = [("Toll Bridge", 1950, 2470), ("Golden Acres", 620, 1900), ("Three Mills", 960, 700), ("The Burnt Farm", 2130, 1030), ("Bandits' Hold", 930, 4430), ("Flame Tyrant's Throne", 3700, 60), ("Demon Battlefield", 3300, 660), ("Fire Caverns", 2820, 1050), ("Ruined Fortress", 5000, 1040),
         ("Abandoned Mine", 5640, 1470), ("Orc Camp", 6880, 1240), ("Ironridge Cavern", 6840, 90), ("Frostpeak", 5850, 330), ("Poisoned Marsh", 3930, 3570), ("Forgotten Cemetery", 2860, 3990), ("Ruined Temple", 4420, 4110), ("Shadow Hideout", 2640, 4500), ("Wraith Sanctuary", 4650, 4900),
         ("Corrupted Castle", 6720, 3240), ("Ancient Battlefield", 5790, 3270), ("Abyssal Dungeon", 5700, 4330), ("Throne of the Forgotten King", 6800, 4240), ("Rocky Pass", 5250, 2470), ("To Ashbrook", 180, 2690)]
CLOSE = [("The city's west gate and the toll bridge", 1720, 2230), ("Market square, with the castle's gate behind it", 3190, 2290), ("Where the Royal Fields turn to ash", 1700, 930), ("The city's north gate and Ashenfall", 4100, 1020), ("Ironridge above, the Crownlands below", 5640, 2660), ("Shadowfen, south of the city", 3300, 3400)]


def main():
    rng = random.Random(41)
    t = Things()
    with multiprocessing.Pool(4) as pool:
        # a small view of the whole ground says what may grow where
        rough = pool.map(ground, [(4, 4, MW // 8, MH // 8, 0.125, y) for y in range(0, MH // 8, 200)])
        land, clear = np.concatenate([r[2] for r in rough]), np.concatenate([r[3] for r in rough])
        city(t, rng), cliffs(t), places(t, rng)
        grow(t, rng, land, clear, None)
        print(len(t.all), "things", flush=True)
        zoom = 0.7
        img = draw(t, 0, 0, round(MW * zoom), round(MH * zoom), zoom, pool)
        d = ImageDraw.Draw(img)
        for words, x, y in SPOTS:
            write(d, x * zoom, y * zoom, words, 34, (240, 234, 220), 5)
        for name, level, x, y in NAMES:
            write(d, x * zoom, y * zoom, name, 96, stroke=9), write(d, x * zoom, y * zoom + 78, level, 46, (240, 234, 220))
        img.save(os.path.join(OUT, "kingdom_one_map.jpg"), quality=91, subsampling=0)
        w, h, z = 1280, 800, 1.35
        sheet = Image.new("RGB", (w * 2 + 60, (h + 80) * 3 + 20), (18, 17, 22))
        d = ImageDraw.Draw(sheet)
        for i, (words, x, y) in enumerate(CLOSE):
            px, py = 20 + i % 2 * (w + 20), 80 + i // 2 * (h + 80)
            sheet.paste(draw(t, x, y, w, h, z, pool), (px, py))
            write(d, px + w / 2, py - 34, words, 38, stroke=0)
        sheet.save(os.path.join(OUT, "kingdom_one_map_close.jpg"), quality=91, subsampling=0)


if __name__ == "__main__":
    main()
