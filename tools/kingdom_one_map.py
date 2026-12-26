"""A sample of the kingdom as ONE map: the city in the middle, the five lands around it
and growing into each other. Only pictures, nothing of it is in the game.

    python3 tools/kingdom_one_map.py [map | close | stairs | gates | moving]

Writes docs/samples/kingdom_one_map.jpg (all of it), kingdom_stairs.jpg, kingdom_gates.jpg, kingdom_one_map_close.jpg (eight
places up close) and kingdom_moving.gif and .webp (fire and water as they move). Every thing is drawn at the size it
has in the game, so one unit here is one pixel of the game's world.
"""
import json
import math
import multiprocessing
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

import gen_kingdom as gk
from gen_world import fbm2, seg_dist, vnoise

ROOT = gk.ROOT
OUT = os.path.join(ROOT, "docs", "samples")
MW, MH = 11200, 7840
SX, SY = 1920, 1400  # the city was laid out on a smaller map: this far it has moved
FIELDS, ASHES, RIDGE, FEN, CROWN = range(5)
SITES = [(500, 600, 0), (1800, 600, 0), (2900, 500, 0), (500, 2300, 0), (1900, 2200, 0), (2900, 1700, 0), (3300, 2900, 0), (700, 4000, 0), (2300, 4000, 0), (3700, 3700, 0), (700, 5600, 0), (2200, 5600, 0), (3000, 5000, 0), (600, 7200, 0), (2300, 7000, 0),
         (4300, 500, 1), (5600, 500, 1), (6800, 600, 1), (4300, 1800, 1), (5600, 2000, 1), (6900, 1900, 1), (4300, 2600, 1), (5600, 2800, 1), (6600, 2800, 1),
         (8500, 500, 2), (10200, 500, 2), (8500, 1900, 2), (10200, 1900, 2), (8000, 3100, 2), (9600, 3300, 2), (7600, 4100, 2), (10600, 4200, 2), (8800, 4500, 2),
         (3900, 5700, 3), (5200, 5200, 3), (6600, 5200, 3), (4300, 6900, 3), (5700, 6600, 3), (6900, 6500, 3), (5300, 7600, 3), (6800, 7600, 3), (3500, 7600, 3),
         (8300, 5600, 4), (9700, 5600, 4), (10700, 5700, 4), (8300, 7000, 4), (9700, 7000, 4), (10700, 7200, 4), (8900, 5200, 4)]
CX0, CX1, CY0, CY1 = 2460, 4900, 1660, 3380  # the city's walls, in its own measure
AVE, SOUTH, NORTH = 2580, 3680, 4560
KX0, KX1, KY = 3060, 4300, 2320
X0, X1, Y0, Y1 = CX0 + SX, CX1 + SX, CY0 + SY, CY1 + SY  # and on the map
WAY, GATE_S, GATE_N = AVE + SY, SOUTH + SX, NORTH + SX
RIVER = list([(2650, -40), (2800, 450), (2640, 1050), (2920, 1750), (3330, 2450), (3480, 3200), (3450, WAY - 130), (3450, WAY + 130), (3520, 4700), (3370, 5360), (3370, 5560), (3560, 6050), (3900, 6420)])
LAVA = [list(p) for p in ([(4250, -40), (4330, 260), (4480, 560), (4260, 960), (4060, 1330), (4020, 1600)], [(4980, -40), (5060, 260), (4860, 640), (4780, 900), (4900, 1260), (4700, 1560), (4740, 1800)],
                             [(6420, -40), (6500, 280), (6760, 620), (6900, 900), (6860, 1220), (7060, 1500), (7060, 1720)])]
LAVA_LAKES = [(4470, 580, 210, 120), (4020, 1650, 170, 96), (4810, 900, 260, 140), (4750, 1850, 170, 90), (6780, 700, 270, 150), (7060, 1760, 200, 110), (5080, 2820, 150, 70), (6060, 1880, 120, 66)]
LAKES = [(3960, 6500, 400, 200), (4950, 7180, 340, 150), (5900, 6780, 300, 130), (7330, 5330, 260, 130), (5720, 7520, 380, 130), (7000, 6860, 270, 130), (3620, 7480, 260, 120), (4070, 5180, 170, 80), (6060, 5080, 150, 60), (7200, 7500, 230, 110)]
CLEAR = [(620, 1980, 210, 110), (10700, 2935, 250, 118), (10760, 6330, 230, 120), (7950, 6120, 210, 110), (430, 6700, 210, 110), (2150, 2550, 150, 74), (10800, 1300, 190, 90)]  # lakes of clean water
# every road: its bends, and which of its ends run out into the land ("a" the first, "b" the last)
WAYS = [(list(p), ends) for p, ends in (
    ([(-40, 4040), (700, 3980), (1500, 4040), (2400, 4000), (3100, WAY), (3700, WAY), (4100, WAY), (X0, WAY)], ""),
    ([(1500, 4040), (1400, 3400), (1520, 2750), (1380, 2050), (1500, 1400), (1350, 800), (1450, 330)], "b"), ([(1380, 2050), (1800, 1960), (2300, 2080), (2700, 2380), (3020, 2540)], "b"), ([(1520, 2750), (1100, 2800), (760, 2740), (480, 2860)], "b"),
    ([(1500, 4040), (1600, 4650), (1450, 5300), (1560, 5950), (1430, 6400), (1450, 6700), (1450, 6980)], "b"), ([(1450, 5300), (2100, 5480), (2900, 5460), (3700, 5460), (4300, 5600), (4900, 5560), (5500, 5520)], ""), ([(1600, 4650), (1100, 4720), (700, 4900)], "b"),
    ([(GATE_N, Y0), (6450, 2800), (6150, 2450), (5650, 2250), (5450, 1800), (5560, 1300), (5450, 800), (5500, 480)], "b"), ([(5650, 2250), (5000, 2380), (4560, 2200), (4300, 2260)], "b"), ([(5560, 1300), (5900, 1200), (6200, 1240)], "b"), ([(6150, 2450), (6650, 2440), (7150, 2380), (7300, 2300)], "b"),
    ([(X1, WAY), (7320, 3950), (7580, 3900), (7580, 3480), (8000, 3560), (8600, 3600), (8950, 3250), (9000, 2960), (9000, 2460), (9250, 2100), (9700, 1950), (9800, 1760), (9800, 1330), (9500, 1050), (9400, 880), (9400, 480), (9800, 330), (10300, 350)], "b"),
    ([(9000, 2460), (8700, 2320), (8450, 2260)], "b"), ([(8600, 3600), (8300, 3450), (8100, 3400)], "b"),
    ([(8000, 3560), (8060, 3900), (8500, 4250), (8900, 4560), (8900, 5180), (9000, 5700), (8900, 6250), (9150, 6700), (9700, 6880), (10230, 6960)], "b"), ([(8900, 4560), (9500, 4660), (10250, 4620), (10250, 4260), (10250, 3950)], "b"),
    ([(9000, 5700), (9600, 5760), (10200, 5900)], "b"), ([(8900, 6250), (8560, 6600), (8220, 6900)], "b"),
    ([(GATE_S, Y1), (5620, 5100), (5500, 5520), (5650, 6000), (6300, 6250), (6900, 6300), (7500, 6350), (8200, 6330), (8900, 6250)], ""), ([(5650, 6000), (5250, 6450), (4650, 6700), (4250, 7040)], "b"), ([(6300, 6250), (6400, 6700), (6480, 7060)], "b"),
    ([(5500, 5520), (5900, 5500), (6260, 5470)], "b"), ([(6900, 6300), (6950, 6060), (6950, 5820)], "b"), ([(4880, 6620), (4800, 6480), (4760, 6300)], "b"))]
STREAMS = [list([(10760, 1330), (10700, 1470), (10700, 1660), (10750, 1950), (10650, 2300), (10700, 2560), (10700, 2700)])]  # down the mountain
FALLS = [(10700, 1646, 34), (10700, 2806, 34)]  # waterfalls: x, foot, half as wide
SQUARE_N, SQUARE_S = 2610, 3176  # the town square, from the avenue down to the last street
SQUARE_Y = (SQUARE_N + SQUARE_S) // 2
STALL_ROWS = (2738, 2872, 3006, 3140)
STREETS_Y = [1960, 2160, 2370, AVE, 2800, 3000, 3200]
# Ironridge is a mountain: one plateau on top of the other, each with the outline of its top,
# how high it stands over the one below, and its stairs (x, where they begin)
MESAS = [([(7640, -200), (7540, 420), (7690, 445), (7570, 960), (7720, 985), (7620, 1560), (7740, 1585), (7670, 2080), (7760, 2105), (7670, 2640), (7740, 2665), (7470, 3080), (7600, 3110), (7290, 3490), (7420, 3566), (7580, 3560), (7750, 3576), (7850, 3620), (7800, 3900), (7840, 4170), (7640, 4240), (7430, 4250), (7470, 4420), (7690, 4600), (8150, 4680), (8600, 4770), (8900, 4744), (9300, 4700), (9800, 4790), (10400, 4710), (10900, 4780), (11400, 4730), (11400, -200)], 252, [(8900, 4996), (7580, 3812)]),
         ([(7930, -200), (7840, 250), (7960, 275), (7860, 760), (7990, 785), (7850, 1320), (7970, 1345), (7830, 1900), (7930, 1925), (7850, 2330), (7930, 2470), (8150, 2600), (8500, 2690), (9000, 2652), (9500, 2710), (10100, 2600), (10600, 2660), (11400, 2620), (11400, -200)], 168, [(9000, 2820)]),
         ([(8200, -200), (8110, 420), (8230, 445), (8090, 1040), (8200, 1065), (8080, 1560), (8180, 1790), (8380, 1852), (8640, 1820), (8800, 1600), (9100, 1430), (9500, 1400), (9800, 1472), (10300, 1410), (10800, 1490), (11400, 1420), (11400, -200)], 168, [(9800, 1640)]),
         ([(8330, -200), (8350, 300), (8500, 500), (8900, 620), (9400, 592), (9900, 650), (10400, 590), (10900, 660), (11400, 600), (11400, -200)], 168, [(9400, 760)]),
         ([(8700, -200), (9000, -70), (9600, -40), (10100, 30), (10440, 56), (10800, 40), (11020, 160), (11070, 900), (11040, 1700), (11080, 2400), (11050, 3100), (11090, 3900), (11060, 4420), (11400, 4480), (11400, -200)], 168, [])]
RX, RY, CELL2 = 7820, -100, 2
FLOW = os.path.join(ROOT, "assets", "environments", "kingdom", "flow")
FARMS = [(820, 640), (2050, 760), (2250, 1420), (520, 3080), (2240, 3080), (760, 3560), (560, 5080), (2350, 4640), (700, 5900), (2350, 6100), (2700, 6900)]
HOLD, CAMP = (680, 2240, 6620, 7600, 1450), (9560, 10940, 3240, 4400, 10250)  # x0, x1, y0, y1, and the gate's x
# worn ground: middle, size, what lies there
WORN = [(fx, fy + 10, 330, 120, "earth") for fx, fy in FARMS] + [(3080, 3920, 230, 90, "cobble"), (1460, 7080, 640, 380, "earth"), (10250, 3800, 640, 520, "earth"), (8380, 2130, 480, 190, "gravel"), (8230, 3380, 420, 170, "gravel"), (10420, 300, 380, 150, "cave"),
        (10250, 5760, 640, 230, "marble"), (10260, 6980, 520, 260, "marble"), (8130, 6900, 360, 190, "paleflags"), (8180, 5560, 480, 230, "earth"), (5500, 400, 430, 190, "crust"), (6260, 1210, 420, 190, "crust"), (7330, 2270, 380, 220, "flags"), (4260, 2160, 300, 130, "cave"),
        (6500, 7140, 400, 180, "mossflags"), (6950, 5720, 420, 150, "mossflags"), (4170, 7120, 340, 160, "earth"), (4730, 6060, 420, 200, "earth"), (6480, 2900, 420, 130, "cinder")]
PATHS = ("road", "ashroad", "gravel", "fenpath", "paleroad")

# The lands were first laid out right at the city's walls. Now there is open country in between: every
# place moves outward as a whole, so that camps, lakes and cliffs keep their shape.
NORTHWARD, SOUTHWARD, EASTWARD = 760, 760, 820
OUTSKIRTS = 780  # so far from the walls the land is the city's own


def away(x, y, mountain=False):
    """Where a place of the first layout is now."""
    if y < 3056:
        dx, dy = (x > (7000 if mountain else 7600)), 0
    elif y < (4950 if x < 7300 and not mountain else 5030):
        dx, dy = x > 6960, NORTHWARD
    else:
        dx, dy = x > 7700, NORTHWARD + SOUTHWARD
    return x + dx * EASTWARD, y + dy


def farther(pts):
    """A river or road, with some new bends where it became longer."""
    out = []
    for k, (x, y) in enumerate(pts):
        q = away(x, y)
        if out:
            (ax, ay), far = out[-1], math.hypot(q[0] - out[-1][0], q[1] - out[-1][1])
            if far > math.hypot(x - pts[k - 1][0], y - pts[k - 1][1]) + 200:
                for part, side in ((0.25, 0.03), (0.5, 0.045), (0.78, -0.02)):
                    out.append((ax + (q[0] - ax) * part + (q[1] - ay) * side, ay + (q[1] - ay) * part - (q[0] - ax) * side))
        out.append(q)
    return gk.bend(out)


OLD_WAY, OLD_SY = WAY, SY
HOLD, CAMP = [(*(away(q[0], q[2])[0], away(q[1], q[2])[0]), away(q[0], q[2])[1], away(q[0], q[3])[1], away(q[4], q[2])[0]) for q in (HOLD, CAMP)]
SITES = [(*away(x, y), k) for x, y, k in SITES]
RIVER, LAVA, STREAMS = farther(RIVER), [farther(q) for q in LAVA], [farther(q) for q in STREAMS]
LAKES, CLEAR = [[(*away(x, y), a, b) for x, y, a, b in q] for q in (LAKES, CLEAR)]
WAYS = [(farther(q), ends) for q, ends in WAYS]
FALLS = [(*away(x, y), w) for x, y, w in FALLS]
MESAS = [([away(x, y, True) for x, y in top], high, [away(x, y, True) for x, y in stairs]) for top, high, stairs in MESAS]
FARMS, WORN = [away(*q) for q in FARMS], [(*away(x, y), a, b, what) for x, y, a, b, what in WORN]
MW, MH, SY = MW + EASTWARD, MH + NORTHWARD + SOUTHWARD, SY + NORTHWARD
Y0, Y1, WAY = CY0 + SY, CY1 + SY, AVE + SY
# what is new: farms in front of the gates, and fire and bog where those lands grew wider
NEAR = [(5230, 3440), (4900, 5930), (6380, 5900), (7260, 5290)]
FARMS += NEAR
WORN += [(x, y + 10, 330, 120, "earth") for x, y in NEAR]
LAVA.append(gk.bend([(7740, -40), (7830, 380), (7690, 900), (7880, 1380), (7840, 1800)]))
LAVA_LAKES.append((7850, 1880, 180, 100))
LAKES += [(8060, 8300, 300, 140), (8180, 6900, 200, 100)]
ROADS = [q for q, _ in WAYS]
# Only the king's road and the farm lanes are really trodden; the rest is only kept free of trees.
TRODDEN = [WAYS[0], WAYS[1], WAYS[4], (farther([(1450, 5300), (2100, 5480), (2900, 5460), (3700, 5460)]), "b")]  # to the old bridge, the swamp has no path
GATEWAYS = [w for w in WAYS if w[0][0] in ((GATE_N, Y0), (X1, WAY), (GATE_S, Y1))]


def outside(X, Y):
    """How far a point is from the city's walls."""
    return np.hypot(np.maximum.reduce([X0 - X, X - X1, X * 0]), np.maximum.reduce([Y0 - Y, Y - Y1, X * 0]))


def road_field(X, Y, fine, patch, ways=WAYS):
    """How far outside the nearest road each point is (below 0: on it). A road that runs out
    grows narrow at its end and breaks up into patches, until only the land is left."""
    out, faint = np.full(X.shape, 1e9), np.zeros(X.shape)
    x0, x1, y0, y1 = X.min() - 200, X.max() + 200, Y.min() - 200, Y.max() + 200
    for pts, ends in ways:
        if max(p[0] for p in pts) < x0 or min(p[0] for p in pts) > x1 or max(p[1] for p in pts) < y0 or min(p[1] for p in pts) > y1:
            continue
        d = near_lines(X, Y, [pts])
        lost = np.zeros(X.shape)
        for e in ends:
            ex, ey = pts[0] if e == "a" else pts[-1]
            t = np.clip(np.hypot(X - ex, Y - ey) / 560, 0, 1)
            lost = np.maximum(lost, 1 - t * t * (3 - 2 * t))
        v = d + fine * 5 - 27 * (1 - 0.8 * lost) + lost * ((patch - 0.46) * 150)
        faint = np.where(v < out, lost, faint)
        out = np.minimum(out, v)
    return out, faint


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
    ring = (outside(X + (wx - X) * 0.5, Y + (wy - Y) * 0.5) - OUTSKIRTS) * 2
    best[0] = np.minimum(best[0], best[1:].min(0) + ring)  # around the city lies green country
    order = np.argsort(best, axis=0)
    a, b = order[0], order[1]
    gap = np.take_along_axis(best, b[None], 0)[0] - np.take_along_axis(best, a[None], 0)[0]
    mix = fbm2(X, Y, 46, 77, 2)
    other = (gap < 230) & (mix > 0.5 + gap / 230 * 0.32)
    return np.where(other, b, a), gap, a


def inside_of(poly, X, Y):
    """How deep inside an outline each point lies; below 0 outside it."""
    d, odd = np.full(X.shape, 1e9), np.zeros(X.shape, bool)
    for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]):
        d = np.minimum(d, seg_dist(X, Y, ax, ay, bx, by))
        if ay != by:
            odd ^= ((ay > Y) != (by > Y)) & (X < (bx - ax) * (Y - ay) / (by - ay) + ax)
    return np.where(odd, d, -d)


def raise_mountain():
    """For every plateau: how deep inside its top each point lies, and where the rock face above a point begins."""
    from scipy.ndimage import map_coordinates
    Y, X = np.mgrid[RY:6160:CELL2, RX:MW + 20:CELL2].astype(np.float32)
    Yc, Xc = np.mgrid[RY:6192:16, RX:MW + 52:16].astype(np.float32)
    at = np.stack([(Y - RY) / 16, (X - RX) / 16])
    wild = (fbm2(X, Y, 210, 301) - 0.5) * 190 + (fbm2(X, Y, 58, 302, 2) - 0.5) * 62
    out = []
    for n, (poly, high, stairs) in enumerate(MESAS):
        d = map_coordinates(inside_of(poly, Xc, Yc), at, order=1)
        tame = np.ones(X.shape, np.float32)
        for x, y in stairs:  # straight where the stairs lean on it
            tame = np.minimum(tame, np.clip((np.hypot(X - x, (Y - y + high) * 0.6) - 74) / 110, 0, 1))
        for x, y, _w in FALLS:
            if n in (1, 2) and y == FALLS[2 - n][1]:
                tame = np.minimum(tame, np.clip((np.hypot(X - x, (Y - y + high) * 0.6) - 74) / 110, 0, 1))
                stairs = stairs + [(x, y)]
        sd = d + wild * tame
        for x, y in stairs:
            level = np.clip((150 - np.abs(X - x)) / 95, 0, 1) * np.clip((190 - np.abs(Y - y + high)) / 70, 0, 1)
            level = level * level * (3 - 2 * level)  # level at the stairs, and gently back into the wild edge
            sd = sd * (1 - level) + (y - high - Y) * level
        top = sd > 0
        rows = np.arange(X.shape[0])[:, None]
        last = np.maximum.accumulate(np.where(top, rows, -9999), axis=0)
        # between two rows: where exactly the top ends
        j = np.clip(last, 0, X.shape[0] - 2)
        a, b = np.take_along_axis(sd, j, 0), np.take_along_axis(sd, j + 1, 0)
        edge = np.where(last < 0, -1e6, RY + (j + np.clip(a / (a - b + 1e-6), 0, 1)) * CELL2)
        out.append((sd.astype(np.float32), edge.astype(np.float32), high))
    return out


MOUNTAIN = raise_mountain()


def heights(X, Y):
    """Ironridge at these points: the plateau (0: below them all), how far down its rock face a point is
    (or -1), how high that face stands, how near the edge above, and the slope of the face."""
    if X.max() < RX + 10 or Y.min() > 6140:
        return None
    fx, fy = np.clip((X - RX) / CELL2, 0, MOUNTAIN[0][0].shape[1] - 2.01), np.clip((Y - RY) / CELL2, 0, MOUNTAIN[0][0].shape[0] - 6.01)
    i, j = fx.astype(int), fy.astype(int)
    u, v = fx - i, fy - j
    level, face, tall, near, turn = np.zeros(X.shape, int), np.full(X.shape, -1.0), np.ones(X.shape), np.full(X.shape, -999.0), np.zeros(X.shape)
    side = np.full(X.shape, -999.0)
    for n, (sd, edge, high) in enumerate(MOUNTAIN):
        q = (sd[j, i] * (1 - u) + sd[j, i + 1] * u) * (1 - v) + (sd[j + 1, i] * (1 - u) + sd[j + 1, i + 1] * u) * v
        q = np.where(X < RX + 12, -999, q)
        a, b = edge[j + 2, i], edge[j + 2, i + 1]
        e = np.where(np.abs(a - b) < 14, a * (1 - u) + b * u, np.where(u < 0.5, a, b))
        k = np.clip(i, 4, edge.shape[1] - 5)
        lean = np.clip((edge[j + 2, k + 4] - edge[j + 2, k - 4]) / 16, -2, 2)
        h = np.full(X.shape, float(high))
        down = Y - e
        top, wall = q > 0, (q <= 0) & (down >= 0) & (down < h)
        rock = ~top & ~wall & (q > -999)
        side = np.where(top | wall, -999, np.where(rock, np.maximum(side, q), side))
        level = np.where(top, n + 1, np.where(wall, n, level))
        face = np.where(top, -1, np.where(wall, down, face))
        tall, turn = np.where(wall, h, tall), np.where(wall, lean, turn)
        near = np.where(top, q, near)
    return level, face, tall, near, turn, side


def join(a, b, o):
    """Lays b after a, overlapping by o columns, and cuts where the two look most alike."""
    cost = ((a[:, -o:] - b[:, :o]) ** 2).sum(2)
    way = cost.copy()
    for y in range(1, len(way)):
        up = way[y - 1]
        way[y] += np.minimum(up, np.minimum(np.r_[1e18, up[:-1]], np.r_[up[1:], 1e18]))
    cut = int(way[-1].argmin())
    mid = a[:, -o:].copy()
    for y in range(len(way) - 1, -1, -1):
        mid[y, cut:] = b[y, cut:o]
        if y:
            lo = max(0, cut - 1)
            cut = lo + int(way[y - 1][lo:cut + 2].argmin())
    return np.concatenate([a[:, :-o], mid, b[:, o:]], 1)


def cliff_rock(zoom, k, cache={}):
    """The painted rock as one endless wall, k times its size."""
    if "raw" not in cache:
        im = Image.open(os.path.join(ROOT, "assets", "environments", "kingdom", "props", "cliff_wall.png")).convert("RGB")
        a = np.asarray(im.crop((14, 6, im.width - 14, im.height - 8)), np.float32)
        b = a[:, ::-1][:, 170:-150]  # mirrored, but not at the same place
        o = 120
        row = join(join(join(a, b, o), a, o), b, o)
        side = a.shape[1] + b.shape[1] - 2 * o  # after so many columns it is the same again
        cache["raw"] = row[:, a.shape[1] - o:][:, :side].astype(np.uint8)
    if (zoom, k) not in cache:
        raw = cache["raw"]
        cache[(zoom, k)] = np.asarray(Image.fromarray(raw).resize((round(raw.shape[1] / 4 * zoom * k), max(2, round(raw.shape[0] / 4 * zoom * k))), Image.LANCZOS), np.float32)
    return cache[(zoom, k)]


def carved(zoom, k, x, high, cache={}):
    """The rock wall round the stairs at x, with the steps cut into it: the painted steps, joined to the
    wall's own stone along the cracks where the two look most alike. Also says where the steps are."""
    if (zoom, k, x) not in cache:
        t = cliff_rock(zoom, k)
        im = Image.open(os.path.join(ROOT, "assets", "environments", "kingdom", "props", "cliff_stairs.png")).convert("RGB")
        im = im.crop((14, 6, im.width - 14, im.height - 16))
        g = zoom * 1.5 / 4  # the steps have the same size on every wall
        a = np.asarray(im.resize((round(im.width * g), round(252 * zoom) + 1), Image.LANCZOS), np.float32)
        rows = round(high * zoom) + 1
        n = max(1, round(13 * g))  # no dark line above the topmost step: it goes over into the ground
        a[:n, round(166 * g):round(260 * g)] = a[n:2 * n, round(166 * g):round(260 * g)][::-1]
        full, a = a.shape[0], a[max(0, a.shape[0] - rows):]
        rows, w = a.shape[0], a.shape[1]
        x0 = round(x * zoom) - round(210 * g)
        wall = t[np.minimum(np.arange(rows), t.shape[0] - 1)][:, (x0 + np.arange(w)) % t.shape[1]]
        f = (np.arange(rows) + full - rows) / full
        left, right = (171 - 62 * f) * g, (255 + 43 * f) * g  # the painted steps
        cost = np.sqrt(((a - wall) ** 2).sum(2)) + a.mean(2) * 0.25
        C = np.arange(w)[None, :]
        own = np.ones((rows, w), bool)
        for far, bad in (((left[:, None] - C), C > left[:, None] - 5 * g), ((C - right[:, None]), C < right[:, None] + 5 * g)):
            way = np.where(bad, 1e6, cost + np.maximum(far, 0) / g * 0.35)
            way[:, 0] += 60
            way[:, -1] += 60
            for y in range(1, rows):
                up = way[y - 1]
                way[y] += np.minimum(up, np.minimum(np.r_[1e18, up[:-1]], np.r_[up[1:], 1e18]))
            cut = int(way[-1].argmin())
            for y in range(rows - 1, -1, -1):
                if bad[-1, -1]:
                    own[y, :cut] = False
                else:
                    own[y, cut + 1:] = False
                if y:
                    lo = max(0, cut - 1)
                    cut = lo + int(way[y - 1][lo:cut + 2].argmin())
        steps = np.clip(np.minimum(C - left[:, None], right[:, None] - C) / g / 6, 0, 1)
        cache[(zoom, k, x)] = (x0, np.where(own[..., None], a, wall), steps)
    return cache[(zoom, k, x)]


def fields_list():
    """The patchwork of the Royal Fields: groups of fields, with open meadow between them."""
    rng = random.Random(7)
    out = []
    for x0, x1 in ((90, 380), (450, 730), (800, 1090), (1130, 1300), (1700, 1980), (2050, 2320), (2390, 2640), (2700, 2960), (3020, 3260), (4300, 4560), (4660, 4900), (5760, 6010), (6090, 6330)):
        y = 100
        while y < MH - 260:
            h = rng.choice((200, 230, 260))
            r = (x0 + rng.randint(0, 16), y, x1 - rng.randint(0, 16), y + h)
            cx, cy = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
            P = np.array([(u, v) for u in np.linspace(r[0], r[2], 7) for v in np.linspace(r[1], r[3], 5)], float)
            fine = fbm2(np.array([cx]), np.array([cy]), 620, 4)[0] > 0.41 and near_lines(P[:, 0], P[:, 1], ROADS).min() > 66 and near_lines(P[:, 0], P[:, 1], [RIVER]).min() > 110 and (land_at(P[:, 0], P[:, 1])[2] == 0).all()
            fine = fine and (x0 < 3300 or 150 < outside(P[:, 0], P[:, 1]).min() < OUTSKIRTS)
            fine = fine and not any(r[0] < fx + 380 and r[2] > fx - 380 and r[1] < fy + 110 and r[3] + 20 > fy - 230 for fx, fy in FARMS)
            fine = fine and all(math.hypot((cx - a) / (c + 190), (cy - b) / (d + 160)) > 1 for a, b, c, d in CLEAR) and not (r[3] > HOLD[2] - 160 and HOLD[0] - 160 < cx < HOLD[1] + 160)
            if fine and rng.random() < 0.94:
                out.append((*r, rng.choice(("wheat", "wheat", "wheat", "wheat", "cabbage", "turnip", "orchard", "sunflowers", "hay"))))
            y += h + rng.choice((60, 80, 110))
    return out


FIELDLIST = fields_list()


def lava(zoom, phase, cache={}):
    if (zoom, phase) not in cache:
        im = Image.open(os.path.join(FLOW, "lava.png")).convert("RGB").crop((phase % 4 * 256, phase // 4 * 256, phase % 4 * 256 + 256, phase // 4 * 256 + 256))
        side = max(2, round(200 * zoom))
        cache[(zoom, phase)] = np.asarray(im.resize((side, side), Image.LANCZOS), np.float32)
    return cache[(zoom, phase)]


def texture(name, zoom, cache={}):
    k = (name, zoom)
    if k not in cache:
        side = round((256 if name in gk.LAID else 200) * zoom)
        cache[k] = np.asarray(gk.texture(name).resize((side, side), Image.LANCZOS), np.float32)
    return cache[k]


def ground(args):
    """One strip of the ground: colours and light."""
    wx, wy, w, h, zoom, top, phase = (*args, 0)[:7]  # phase: 0 to 15, one round of everything that moves
    J, I = np.mgrid[top:min(top + 200, h), 0:w]
    X, Y = wx + I / zoom, wy + J / zoom
    PI, PJ = (I + round(wx * zoom)).astype(int), (J + round(wy * zoom)).astype(int)
    out = np.zeros((*X.shape, 3), np.float32)
    broad, fine, patch = fbm2(X, Y, 330, 13), (fbm2(X, Y, 26, 11, 2) - 0.5) * 2, fbm2(X, Y, 78, 57, 2)
    land, gap, _ = land_at(X, Y)
    high = heights(X, Y)
    if high is not None:  # the mountain is Ironridge, and what lies below it is not
        level, face, tall, near, turn, side = high
        land = np.where((level > 0) | (face >= 0), 2, np.where((land == 2) & (Y > 5260), 4, np.where((land == 2) & (Y < 3000), 1, land)))

    def lay(m, name):
        t = texture(name, zoom)
        s = t.shape[0]
        shift = 0 if name in gk.WHOLE else np.where(patch[m] > 0.52, s // 2 + 7, 0)
        out[m] = t[(PJ[m] + shift) % s, (PI[m] + shift) % s]

    def flow(m, name):
        """Water that runs down the picture: two copies slide along, each fades out before it jumps back."""
        if not m.any():
            return
        t = texture(name, zoom)
        n, reach, best = t.shape[0], np.where(running[m] > 0.5, 46, 9) * zoom, 0
        for k in (0, 1):
            at = (phase / 16 + k / 2) % 1
            part = 1 - abs(2 * at - 1)
            y = (PJ[m] - (reach * at).astype(int) + k * 61) % n
            best = best + (t[y, (PI[m] + k * 37) % n] - t.mean((0, 1))) * part
        part = 1 - abs(2 * (phase / 16 % 1) - 1)
        out[m] = np.clip(t.mean((0, 1)) + best / math.hypot(part, 1 - part), 0, 255)
    snow = np.zeros(X.shape)
    if high is not None:
        snow = np.array((0, 0.12, 0.42, 0.8, 1.15, 1.3))[np.where(face >= 0, np.where(face < 44, level + 1, 0), level)]
        snow = np.where(level == 5, snow * np.clip((3300 - Y) / 1500, 0.1, 1), snow)
    F, A, R, S, C = (land == k for k in range(5))

    def soak(a, name):
        """Lays a ground with a soft, ragged edge."""
        m = a > 0.02
        if m.any():
            under = out[m].copy()
            lay(m, name)
            out[m] = under + (out[m] - under) * np.clip(a[m], 0, 1)[:, None]

    def patches(where, value, name):
        soak(np.where(where, np.clip(value * 22 + fine * 0.8 + 0.5, 0, 1), 0), name)
    wood = fbm2(X, Y, 260, 88)
    for m, name in ((F, "meadow"), (A, "ash"), (R, "pinewood"), (S, "fen"), (C, "pale")):
        lay(m, name)
    patches(F, broad - 0.53, "grass"), patches(F, (wood - 0.66) * 0.7, "forest"), patches(A, broad - 0.5, "cinder"), patches(R, broad - 0.47, "stone"), patches(R, broad * 0.6 + snow * 0.75 - 0.72, "snow")
    patches(S, broad - 0.5, "mud"), patches(S, wood - 0.58, "fenwood"), patches(C, broad - 0.5, "paleflags"), patches(C, wood - 0.62, "palewood")
    light0 = np.where(A, 1.32, 1.0)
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
    for x, y, rx, ry, name in WORN:
        if x + rx * 1.7 > X.min() and x - rx * 1.7 < X.max() and y + ry * 1.9 > Y.min() and y - ry * 1.9 < Y.max():
            e = np.hypot((X - x) / rx, (Y - y) / ry) + (broad - 0.5) * 1.5 + (patch - 0.5) * 2.0 + fine * 0.12
            soak((1.0 - e) * 5 + 0.5, name)
    # water
    d = near_lines(X, Y, [RIVER]) + fine * 6 + (patch - 0.5) * 26
    deep = np.maximum(52 - d, 27 - near_lines(X, Y, STREAMS) - fine * 4 - (patch - 0.5) * 18)
    running = np.clip(deep / 10, 0, 1)
    dirty = np.zeros(X.shape, bool)
    for lakes, foul in ((CLEAR, False), (LAKES, True)):
        for x, y, rx, ry in lakes:
            v = (1 - np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.05 + (patch - 0.5) * 0.45) * min(rx, ry)
            dirty |= foul & (v > -30) & (v > deep)
            deep = np.maximum(deep, v)
    foul = dirty | (S & (Y > 6800))
    for m, tail in ((~foul, ("shore", "shallow", "deep")), (foul, ("mud", "bogedge", "bog"))):
        lay(m & (deep > -16) & (deep <= 0), tail[0]), flow(m & (deep > 0), tail[1]), flow(m & (deep > 17), tail[2])
    foam = (deep > 0) & (deep < 4) & (vnoise(X, Y, 3, 210) + 0.16 * np.sin(phase * math.pi / 8 + vnoise(X, Y, 40, 211) * 12) > 0.42)
    out[foam] = np.where(foul[foam][:, None], (86, 112, 74), (150, 176, 168))
    light[deep > -4] = 1
    # fire: glowing in the middle, a dark crust at its banks
    hot = near_lines(X, Y, LAVA) + fine * 7 + (patch - 0.5) * 30
    v = 27 - hot
    for x, y, rx, ry in LAVA_LAKES:
        v = np.maximum(v, (1 - np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.05 + (patch - 0.5) * 0.5) * min(rx, ry))
    lay(A & (v > -40), "crust")
    m = v > 0
    if m.any():
        t = lava(zoom, phase)
        out[m] = t[PJ[m] % t.shape[0], PI[m] % t.shape[1]]
        # the heat wanders through the melt: white hot in the middle, dark red where it cools at the bank
        heat = 0.5 + 0.5 * np.sin(phase * math.pi / 8 + vnoise(X, Y, 90, 401) * 14)
        core = np.clip(v / 34, 0, 1)
        out[m] = out[m] * (0.7 + 0.24 * core + 0.16 * heat * core)[m][:, None] + (np.array((26, 10, 0)) * (core * heat)[m][:, None])
    out[(v > 0) & (v < 1 + patch * 4)] = (255, 196, 96)
    light[v > 0] = 1.0
    light = np.where((v > -46) & (v <= 0), light * (0.42 + 0.5 * np.clip(-v / 46, 0, 1)), light)  # burnt black at the edge
    beat = 0.9 + 0.1 * math.sin(phase * math.pi / 4)
    glow = (np.clip(1 + v / 90, 0, 1) ** 2 * 0.62 + np.clip(1 + v / 260, 0, 1) ** 2 * 0.3) * (v <= 0) * beat
    # roads
    road, faint = road_field(X, Y, fine, patch, TRODDEN)
    start, start_faint = road_field(X, Y, fine, patch, GATEWAYS)
    open_way = road_field(X, Y, fine, patch)[0]
    gone = np.clip((outside(X, Y) - OUTSKIRTS + 130) / 260 + (patch - 0.5) * 0.9, 0, 1)  # where the green land ends, so does the way
    use = (start < road) & (gone < 0.98)
    road, faint = np.where(use, start, road), np.where(use, np.maximum(gone, start_faint), faint)
    inside = (X > X0) & (X < X1) & (Y > Y0 - 40) & (Y < Y1)
    dry = np.where((deep < -2) & (v < 0) & ~inside, np.clip(0.5 - road / (9 + 16 * faint), 0, 1) * (1 - faint) ** 0.8, 0)
    for k, name in enumerate(PATHS):
        soak(np.where(land == k, dry, 0), name)
    light[(dry > 0.9)] *= 1.04
    light[(road >= 0) & (road < 7) & ~inside & (faint < 0.1)] *= 0.9
    # grass and stones of the land creep over every edge of worn ground
    # the city, in its own measure
    MX, MY, X, Y = X, Y, X - SX, Y - SY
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
        plaza = inside & (X > 3330) & (X < 4030) & (Y > SQUARE_N) & (Y < SQUARE_S)
        lay(plaza, "tiles"), lay(plaza & (np.hypot(X - SOUTH, (Y - SQUARE_Y) / 0.86) < 212), "paving")
        yard = (X > SOUTH - 330) & (X < SOUTH + 330) & (Y > 2020) & (Y < KY) | (np.abs(X - SOUTH) < 560) & (np.abs(Y - 2090) < 30)
        lay(yard & inside, "tiles")
        lawn = inside & ~plaza & ~yard & (st >= 0)
        light[lawn] *= 1.08
        edge = np.minimum.reduce([X - CX0, CX1 - X, Y - CY0, CY1 - Y])
        light[inside] *= 1 - 0.4 * np.clip(1 - edge[inside] / 34, 0, 1)
    rim = np.maximum.reduce([CX0 - X, X - CX1, Y - CY1])
    light *= 1 - 0.4 * np.clip(1 - np.abs(rim - 14) / 26, 0, 1) * (Y > CY0 - 60) * ~inside * (rim > 0)
    solid = np.full(X.shape, 999.0)
    X, Y = MX, MY
    if high is not None:
        wall = face >= 0
        wet = deep > -14
        # the light catches the stone lip on top; below a wall and beside the mountain lies its shadow
        k = np.where(tall > 200, 1.5, 1.0)
        # the ground above goes on to the edge and a little over it, with bare stone showing here and there
        edge_ = np.where(wall, 0, near)
        bare = np.clip(0.95 + (patch - 0.5) * 2.4 + fine * 0.35 - edge_ / 30, 0, 1) * 0.8 * ((edge_ >= 0) & (edge_ < 60)) * ~wet
        m = bare > 0.02
        if m.any():
            under = out[m].copy()
            lay(m, "stone")
            out[m] = under + (out[m] * np.array((1.1, 1.06, 1.03)) - under) * bare[m][:, None]
            light[m] = light[m] + (1.16 - light[m]) * bare[m]
        above, above_light = out.copy(), light.copy()
        for size in (1.0, 1.5):
            m = wall & (k == size)
            if m.any():
                t = cliff_rock(zoom, size)
                deep_in = np.minimum(face[m] * zoom, t.shape[0] - 1)
                out[m] = t[deep_in.astype(int), PI[m] % t.shape[1]]
        steps, mouth, foot = np.zeros(X.shape), np.zeros(X.shape), np.zeros(X.shape)
        sunk = np.zeros(X.shape, bool)
        for _poly, height, stairs in MESAS:
            for x, y in stairs:
                if x + 170 < X.min() or x - 170 > X.max() or y + 130 < Y.min() or y - height - 90 > Y.max():
                    continue
                x0, tile, tread = carved(zoom, 1.5 if height > 200 else 1.0, x, height)
                c, d = PI - x0, (face * zoom).astype(int)
                m = wall & (c >= 0) & (c < tile.shape[1]) & (np.abs(Y - y + height / 2) < height / 2 + 30)
                m &= d < tile.shape[0] + 2
                d = np.minimum(d, tile.shape[0] - 1)
                out[m] = tile[d[m], c[m]]
                steps[m] = tread[d[m], c[m]]
                # one more step, broken and half sunk into the ground
                one = round(29 * 1.5 / 4 * zoom)
                rough = vnoise(X, Y, 6, 512)
                down = np.floor((Y - y) * zoom).astype(int)
                deep_ = 1.05 - (Y - y) * zoom / one + (vnoise(X, Y * 0.2, 13, 513) - 0.6) * 1.3 - np.clip(np.abs(X - x) - 30, 0, 99) / 9
                m = ~wall & (face < 0) & (down >= 0) & (down < one) & (np.abs(X - x) < 42) & (deep_ > 0) & (c >= 0) & (c < tile.shape[1])
                if m.any():
                    step = tile[tile.shape[0] - one + down[m], c[m]]
                    a = np.clip(deep_[m] * 5, 0, 1)[:, None]
                    out[m] = out[m] * (1 - a) + step * a
                    light[m], sunk = light[m] * (1 - a[:, 0]) + 0.92 * a[:, 0], sunk | m
                if _poly in (MESAS[2][0], MESAS[3][0]):  # snow lies on the steps, less where people walk
                    lie = np.clip((out.mean(2) - 100) / 24, 0, 1) * ((steps > 0) | m) * np.clip((np.abs(X - x) - 6 + (rough - 0.5) * 26) / 7, 0, 1) * 0.62
                    out = out * (1 - lie[..., None]) + np.array((206, 216, 230)) * lie[..., None]
                # the last step goes over into the ground above, the first one into the ground below
                q = np.hypot((X - x) / (1 if height > 200 else 1.12), np.maximum(y - height - Y, 0) * 0.8) + fine * 5
                mouth = np.maximum(mouth, np.clip((26 - q) / 7, 0, 1) * (np.abs(Y - y + height) < 60) * ~wall)
                q = np.hypot((X - x) / 1.25, np.maximum(Y - y, 0) * 1.1) + fine * 9 + (patch - 0.5) * 34
                foot = np.maximum(foot, np.clip((44 - q) / 26, 0, 1) * (Y > y - 6) * (Y < y + 100) * ~wall)
        low = np.clip(face / tall, 0, 1)
        light = np.where(wall, (1.16 - 0.42 * low ** 1.3) * (1 - 0.2 * np.tanh(turn)) * (0.92 + broad * 0.16), light)
        light = light * (1 + 0.16 * steps)
        # the slabs of the edge come out of that ground one by one: light ones first, their cracks last
        cap = np.where(tall > 200, 27, 18)
        m = wall & (face < cap * 1.8)
        if m.any():
            bright = out[m].mean(1)
            dim = np.minimum(1, 118 / np.maximum(bright, 1))  # nothing white along the edge
            dim = 1 - (1 - dim) * np.clip(1.6 - face[m] / cap[m], 0, 1) * (steps[m] == 0)
            out[m], bright = out[m] * dim[:, None], bright * dim
            grey = np.clip(1.5 - face[m] / cap[m], 0, 1) * 0.55 * (1 - steps[m])
            out[m] = out[m] * (1 - grey[:, None]) + (bright[:, None] * np.array((0.94, 0.95, 0.98))) * grey[:, None]
            begin = 0.12 + 0.95 * np.clip((patch[m] - 0.5) * 1.7 + 0.42 + (vnoise(X, Y, 7, 515)[m] - 0.5) * 0.5, 0, 1) + (125 - bright) / 330
            begin = np.where(steps[m] > 0, begin * 0.35, begin)
            light[m] *= 1 - 0.2 * np.clip(1 - face[m] / 9, 0, 1) * np.clip(np.abs(turn[m]) * 1.6, 0, 1)  # no bright rim on the slopes
            b = np.clip((face[m] / cap[m] - begin) * 3.4, 0, 1)
            out[m] = above[m] * (1 - b[:, None]) + out[m] * b[:, None]
            light[m] = above_light[m] * (1 - b) + light[m] * b
        rock = (side > -34 - patch * 30) & ~wall & (Y > -60) & ~wet & (foot < 0.1) & ~sunk
        t = cliff_rock(zoom, 1.0)
        out[rock] = t[(PJ[rock] % (t.shape[0] - 40)) + 30 if t.shape[0] > 80 else PJ[rock] % t.shape[0], PI[rock] % t.shape[1]]
        light = np.where(rock, np.clip(1.02 + side / 90, 0.45, 1), light)
        lip = (near > 0) & (near < 9 + fine * 4) & ~wet
        for amount in (mouth, foot):  # stone worn by many feet
            m = (amount > 0.02) & ~sunk
            if m.any():
                under, lit = out[m].copy(), light[m].copy()
                lay(m, "stone")
                out[m] = under + (out[m] * 1.06 - under) * amount[m][:, None]
                light[m] = lit + (1.22 - lit) * amount[m]
        ground_ = ~wall & ~rock & ~lip
        light = np.where(ground_ & (side > -90) & (side < 0), light * (0.62 + 0.38 * np.clip(-side / 90, 0, 1)), light)
        glow = np.where(wall | rock | lip, 0, glow)
        solid = np.where(wall | rock | lip, -60.0, np.where(near > 0, near - 6, np.where(side > -999, -side - 34, 999)))
    # far from every land's heart it stays its own; light of the lands
    out *= light[..., None]
    out += glow[..., None] * np.array((150, 50, 8), np.float32)
    return top, out, land.astype(np.uint8), np.where(inside, -99, np.minimum.reduce([open_way, -deep - 6, -v - 8, solid])).astype(np.float32)


# ------------------------------------------------------------------ things
ASH, SNOW, WILT, PALE = (0.55, 0.48, 0.5), (1.1, 1.13, 1.22), (0.66, 0.85, 0.66), (1.2, 1.14, 1.34)
TINT = [(1, 1, 1), ASH, SNOW, WILT, PALE]
FLATS = ("stone_bridge", "rune_circle", "stone_steps", "marble_stairs", "cliff_stairs", "rail_", "lily", "dock", "crop_", "blooms", "tuft")


class Things:
    def __init__(self):
        self.all, self.taken, self.glow = [], [], []
        self.grid = {}
        self.dx = self.dy = 0
        self.embers = []

    def put(self, name, x, y, tint=None, flip=False, r=None, k=1.0, keep=True):
        own = name in gk.NEW
        x, y = x + self.dx, y + self.dy
        self.all.append((-1 if name.startswith(FLATS) else 0, y, x, name, tuple(tint) if tint else (1, 1, 1), flip, k))
        if keep:
            w = gk.size_of(name)[0]
            self.block(x, y - 8, r if r else w * 0.46)
        if name in ("lamp", "brazier", "campfire", "fire_cauldron", "demon_portal", "great_forge"):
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
    x, y = x + t.dx, y + t.dy
    t.all.append((0, y, x, "@%s:%d" % (who, row), (1, 1, 1), flip, 1.0))
    t.block(x, y, 12)


def city(t, rng):
    WIDE, TALL = gk.size_of("city_wall_h")[0], gk.size_of("city_wall_v")[1]

    def wall(gate, end, y):
        """From a gate to the end: each piece goes on where the last one stops, a tower hides where that does not come out."""
        s, i = 1 if end > gate else -1, 0
        x = gate + s * (90 + WIDE / 2)
        while (end - x) * s > WIDE / 2:
            t.put("city_wall_h2" if i % 3 == 1 else "city_wall_h", x, y, keep=False)
            x, i = x + s * WIDE, i + 1
        t.put("city_wall_h", end - s * WIDE / 2, y, keep=False)
        return end - s * WIDE

    def side(x, a, b):
        y = a + TALL
        while y < b + TALL * 0.6:
            t.put("city_wall_v", x, min(y, b), keep=False)
            y += TALL
    for y, gate in ((CY0, NORTH), (CY1, SOUTH)):
        t.put("city_gate", gate, y + 1, keep=False)
        for end in (CX0, CX1):
            seam = wall(gate, end, y)
            t.put("city_tower", seam, y + 3, keep=False)
            n = round(abs(seam - gate) / 460)
            for i in range(1, n):
                t.put("city_tower", gate + (seam - gate) * i / n, y + 3, keep=False)
    for x in (CX0, CX1):
        side(x, CY0, AVE - 70), side(x, AVE + 190, CY1)
        for y in (CY0 + 6, 2120, AVE - 70, AVE + 190, 3080, CY1 + 6):
            t.put("city_tower_low" if y in (AVE - 70, AVE + 190) else "city_tower", x, y, keep=False)
    # the castle in its own walls
    for end in (KX0, KX1):
        t.put("city_tower", wall(SOUTH, end, KY), KY + 3, keep=False)
    t.put("city_gate", SOUTH, KY + 1, keep=False)
    for x in (KX0, KX1):
        side(x, CY0, KY)
        t.put("city_tower", x, KY + 6, keep=False)
    for s in (-1, 1):
        t.put("castle_wing", SOUTH + s * 300, 2032, flip=s > 0), t.put("castle_wing", SOUTH + s * 470, 2016, flip=s > 0)
        t.put("royal_banner", SOUTH + s * 90, 2070), t.put("royal_banner", SOUTH + s * 140, KY + 30), t.put("brazier", SOUTH + s * 58, 2080), t.put("brazier", SOUTH + s * 92, KY + 36)
        t.put("fountain", SOUTH + s * 232, 2170), t.put("king_statue", SOUTH + s * 120, 2260), t.put("lamp", SOUTH + s * 300, 2130), t.put("lamp", SOUTH + s * 300, 2240)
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
    # the town square: the fountain in the middle, two rows of market stalls along the sides, the middle free
    t.put("fountain", SOUTH, SQUARE_Y + 22)
    for s in (-1, 1):
        for i, y in enumerate(STALL_ROWS):
            t.put("market_stall_%d" % (1 + (i + (s > 0)) % 2), SOUTH + s * 282, y, flip=s > 0)
            t.put("crate" if i % 2 else "barrel", SOUTH + s * 343, y + 1, keep=False)
        for y in (SQUARE_Y - 128, SQUARE_Y + 140):
            t.put("lamp", SOUTH + s * 178, y), t.put("flower_box", SOUTH + s * 146, y + 2, keep=False)
        t.put("lamp", SOUTH + s * 70, 2640), t.put("lamp", SOUTH + s * 70, SQUARE_S - 8), t.put("bench", SOUTH + s * 182, SQUARE_Y + 14)
        t.put("royal_banner", SOUTH + s * 104, 2644), t.put("royal_banner", SOUTH + s * 104, SQUARE_S - 6)
    # the shops look onto the avenue and the square
    front = AVE - 46
    for n, x in (("guild_hall", 3190), ("potion_shop", 3372), ("robe_maker", 3528), ("jeweller", 3850), ("spellbook_shop", 4000), ("tavern", 4172)):
        t.put(n, x, front)
    t.put("great_forge", 4466, 2766)
    # rows of houses
    town = ["town_house_red", "town_house_straw", "city_house_red", "city_house_blue", "town_house_small", "city_house_red"]
    blocks = []
    for y in (1960, 2160, 2370):
        blocks += [(y, 2574, 2980), (y, 4384, 4526), (y, 4596, 4790)]
    blocks += [(AVE - 14, 2574, 2980), (AVE - 14, 4384, 4526), (AVE - 14, 4596, 4790), (2800, 2574, 2980), (2800, 3040, 3282), (2800, 4596, 4790), (2800, 4084, 4320),
               (3000, 3040, 3282), (3000, 4084, 4320), (3000, 4384, 4526), (3000, 4596, 4790), (3200, 3040, 3282), (3200, 3340, 3624), (3200, 3740, 4020), (3200, 4084, 4320), (3200, 4384, 4526), (3200, 4596, 4790)]
    for y, a, b in blocks:
        x, foot = a, y - 32
        # the town square took the place of these houses; the dice still roll for them, so that every other house stays what it was
        put = (lambda *_a, **_k: None) if y == 3200 and 3330 < a < 4030 else t.put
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
            put(name, x + w / 2, foot, flip=rng.random() < 0.5)
            x += w
            if b - x > 26:
                put(rng.choice(("lamp", "flower_box", "barrel", "crate", "bush")), x + 10, foot + 2, keep=False)
            x += rng.choice((14, 22, 30))
        if b - x > 40:
            put(rng.choice(("oak_0", "oak_2", "autumn_oak")), x + (b - x) / 2, foot - 30)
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
            if not 2600 < y < SQUARE_S + 20:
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
        if t.free(x + SX, y + SY + 6, 17):
            person(t, rng.choice(folk), x, y, rng.choice((0, 2)), rng.random() < 0.5)


def cliffs(t, rng):
    """The stairs up the mountain, and what has fallen from its walls."""
    for n, (sd, edge, high) in enumerate(MOUNTAIN):
        for x, y in MESAS[n][2]:
            for side in (-1, 1):  # fallen stone at both sides of the first step
                t.put("rock_small", x + side * rng.uniform(58, 66), y + rng.uniform(2, 8), flip=side > 0, k=rng.uniform(0.7, 0.9), keep=False)
                t.put("tuft", x + side * rng.uniform(44, 52), y + rng.uniform(4, 10), keep=False)
                t.put("rock_small", x + side * rng.uniform(52, 62), y - high - rng.uniform(4, 9), flip=side < 0, k=0.55, keep=False)
            t.block(x, y - 80, 70), t.block(x, y - high + 60, 60), t.block(x, y + 50, 90), t.block(x, y - high - 50, 80)  # free to walk
        x = 8120
        while x < MW - 10:
            i = int((x - RX) / CELL2)
            top = sd[:, i] > 0
            for j in np.nonzero(top[:-1] & ~top[1:])[0]:
                e = RY + j * CELL2
                if any(abs(x - a) < 80 for a in [q[0] for q in MESAS[n][2] + FALLS]) or e > 5960:
                    continue
                if n < 4 and any(sd2[min(j + 60, sd.shape[0] - 1), i] > 0 for sd2, _e, _h in MOUNTAIN[n + 1:]):
                    continue
                cold = SNOW if n > 1 else (1, 1, 1)
                if rng.random() < 0.8:
                    t.put(rng.choice(("rock", "rock_small", "rock_small", "boulders", "rock_small")), x + rng.uniform(-14, 14), e + high + rng.uniform(0, 14), tint=cold, flip=rng.random() < 0.5, k=rng.uniform(0.7, 1.05), keep=False)
                if rng.random() < 0.16:
                    t.put(rng.choice(("snow_rocks", "snow_pine", "boulders") if n > 1 else ("boulders", "pine_0", "cliff_rock")), x, e + high + 20, k=rng.uniform(0.8, 1.05))
                if rng.random() < 0.2:
                    t.put(rng.choice(("snow_rocks", "snow_pine", "rock") if n > 1 else ("pine_0", "bush", "tuft", "rock")), x, e - 6, keep=False, k=0.8)
            x += 34


def fire_and_water(t, rng):
    for x, y, half in FALLS:
        t.all.append((-1, y + 1, x, "~fall:%d" % half, (1, 1, 1), False, 1.0))
        for s, a in ((-1, "snow_rocks"), (1, "boulders")):  # wet stones at both sides of the foot
            t.put(a if y < 2000 else "boulders", x + s * (half + 34), y + 16, flip=s > 0, keep=False, k=0.55)
        t.block(x, y - 60, 70), t.block(x, y + 20, 60)
    spots = []
    for x, y, rx, ry in LAVA_LAKES:
        for _ in range(int((rx + ry) / 34)):
            a = rng.uniform(0, 6.283)
            spots.append((x + math.cos(a) * rx * 1.07, y + math.sin(a) * ry * 1.09 + 8))
        spots += [(x + rng.uniform(-0.5, 0.5) * rx, y + rng.uniform(-0.5, 0.5) * ry) for _ in range(2)]
    for line in LAVA:
        far = 0
        for (ax, ay), (bx, by) in zip(line, line[1:]):
            far += math.hypot(bx - ax, by - ay)
            if far > 95:
                far = 0
                spots.append((bx + rng.choice((-1, 1)) * rng.uniform(34, 46), by))
    for x, y in spots:
        k = rng.choice((0.5, 0.7, 0.7, 0.9, 1.25))
        t.all.append((0, y, x, "~flames:%d" % rng.randrange(16), (1, 1, 1), rng.random() < 0.5, k))
        t.glow.append((x, y - 16, 110 * k + 40, (255, 120, 40)))
        t.embers += [(x + rng.uniform(-90, 90), y + rng.uniform(-30, 30), rng.random(), rng.uniform(40, 120)) for _ in range(7)]


def ring(t, box, h, v, corner, tint=None, gate=None, north=False):
    """A palisade round a camp, with its way in."""
    x0, x1, y0, y1, gx = box
    w = gk.size_of(h)[0]
    for y, gap in ((y0, north), (y1, not north)):
        for a, b in (((x0, gx - 74), (gx + 74, x1)) if gap else ((x0, x1),)):
            n = max(1, math.ceil((b - a) / w))
            for i in range(n):
                t.put(h, a + w / 2 + (b - a - w) * (i / (n - 1) if n > 1 else 0.5), y, tint=tint, keep=False)
            for x in range(int(a), int(b), 50):
                t.block(x, y - 20, 44)
    for x in (x0, x1):
        for y in range(int(y0) + 17, int(y1) + 2, 17):
            t.put(v, x, y, tint=tint, keep=False)
        for y in range(int(y0), int(y1), 50):
            t.block(x, y, 40)
        for y in (y0, y1):
            t.put(corner, x, y + 5, tint=tint)
    if gate:
        t.put(gate, gx, (y0 if north else y1) + 2, tint=tint, keep=False)
    else:
        t.put(corner, gx - 90, (y0 if north else y1) + 6, tint=tint), t.put(corner, gx + 90, (y0 if north else y1) + 6, tint=tint)


def places(t, rng):
    WAY = OLD_WAY  # here everything has its place in the first layout; away() says where it is now

    def T(name, x, y, **more):
        t.put(name, *away(x, y), **more)

    def P(who, x, y, *more):
        person(t, who, *away(x, y), *more)

    def many(tint, *things, old=True):
        for n, x, y, *more in things:
            t.put(n, *(away(x, y) if old else (x, y)), tint=None if n in gk.NEW else tint, **(more[0] if more else {}))
    # Royal Fields: the farms, each with room around it
    for i, (x, y) in enumerate(FARMS):
        s = 1 if i % 2 else -1
        many(None, (("farmhouse", "town_house_straw", "cottage")[i % 3], x - 150 * s, y - 50), ("red_barn", x + 130 * s, y - 62), ("haystack", x + 10 * s, y - 36), ("haystack", x + 262 * s, y - 6), ("haystack", x + 236 * s, y + 24), ("well", x - 262 * s, y + 12), ("cart", x + 30 * s, y + 44), ("beehives", x - 276 * s, y - 84), ("log_pile", x + 160 * s, y + 6), ("bush", x - 60 * s, y - 50), ("bush_berry", x + 226 * s, y - 66), ("autumn_oak", x - 340 * s, y - 40), old=False)
        person(t, "city_man", x - 40, y + 26), person(t, "market_woman", x - 190 * s, y + 30, 2)
        for k in range(8):
            t.put("fence_h", x - 128 + k * 32, y + 100, keep=False)
    many(None, ("windmill", 1130, 1120), ("windmill", 1800, 1180), ("windmill", 1160, 1700), ("windmill", 1120, 5560), ("windmill", 1900, 5120), ("watermill", 3196, 2440), ("toll_gate", 3180, WAY - 36), ("lamp", 3270, WAY - 44), ("lamp", 3640, WAY - 44),
         ("signpost", 1590, 3990), ("shrine", 420, 3930), ("milestone", 130, 3990), ("market_stall_1", 3960, WAY - 62), ("town_house_red", 4160, WAY - 190), ("town_house_small", 3860, WAY - 210), ("town_house_straw", 4170, WAY + 230), ("town_house_small", 3900, WAY + 240), ("well", 4040, WAY + 150), ("trader_wagon_shop", 2620, WAY - 50), ("trader_horse_stands", 2556, WAY - 50),
         ("town_house_straw", 1840, 3720), ("town_house_red", 2060, 3700), ("town_house_small", 1760, 3890), ("well", 1950, 3850), ("bench", 2090, 3790))
    P("trader", 2650, WAY - 22), P("city_woman", 2690, WAY - 14, 2, True), P("gate_guard_west", 3240, WAY + 40), P("old_city_man", 1990, 3790), P("city_woman_b", 1890, 3860)
    T("stone_bridge", 3450, WAY + 62, keep=False), T("stone_bridge", 3370, 5460 + 62, keep=False)
    # the bandits' hold: the road comes in from the north
    ring(t, HOLD, "wall_h", "wall_v", "wall_tower", north=True)
    many(None, ("tent_0", 900, 6860), ("tent_1", 1180, 6800), ("tent_0", 2010, 6860), ("tent_1", 1960, 7330), ("tent_0", 900, 7340), ("campfire", 1300, 7180), ("campfire", 1880, 7060), ("hunter_shelter", 1220, 7430), ("camp_loot", 1480, 7390), ("cook_pot", 1230, 7200), ("camp_loot", 2100, 7100), ("bandit_banner", 1360, 6600), ("bandit_banner", 1540, 6600), ("bandit_banner", 1450, 7300), ("spikes", 1200, 6560), ("spikes", 1700, 6560),
         ("broken_wagon", 1080, 7060), ("crate", 1700, 7420), ("barrel", 1730, 7430), ("crate", 820, 7100), ("log_pile", 1720, 6860))
    # the burnt farm, where the ash begins
    many((0.7, 0.62, 0.6), ("hut_ruin_0", 3660, 2420), ("hut_ruin_1", 3900, 2560), ("dead_tree", 3780, 2620), ("cart", 3700, 2560), ("dead_tree", 3560, 2320), ("scarecrow", 3960, 2400))
    # The Scorchlands
    many(ASH, ("flame_throne", 5500, 330), ("fire_cauldron", 5290, 360), ("fire_cauldron", 5710, 360), ("rock_spire", 5160, 300), ("rock_spire", 5850, 310), ("brazier", 5410, 470), ("brazier", 5590, 470), ("stone_hand", 5830, 470), ("rock_spire", 5120, 480), ("giant_ribcage", 5240, 560),
         ("demon_portal", 6260, 1130), ("giant_ribcage", 6010, 1090), ("weapon_heap", 6420, 1260), ("broken_catapult", 6500, 1120), ("bones", 6200, 1320), ("weapon_heap", 6080, 1340), ("rock_spire", 6600, 1220), ("broken_wagon", 5920, 1380), ("weapon_heap", 6380, 1420),
         ("cave", 4260, 2080), ("cave", 4480, 2060), ("crystals", 4120, 2130), ("stalagmites", 4380, 2150), ("stalagmites", 4080, 2230), ("crystals", 4560, 2110),
         ("ruin_tower", 7080, 2160), ("ruin_wall", 7220, 2130), ("ruin_wall", 7320, 2130), ("ruin_wall", 7420, 2130), ("ruin_tower", 7560, 2170), ("ruin_arch", 7300, 2440), ("broken_catapult", 7430, 2330), ("weapon_heap", 7160, 2280), ("bones", 7350, 2240), ("ruin_wall", 7180, 2450), ("ruin_wall", 7420, 2450), ("ruin_tower", 7560, 2470),
         ("tent_0", 6260, 2900), ("tent_1", 6720, 2900), ("campfire", 6640, 2960), ("royal_banner", 6380, 2960), ("royal_banner", 6580, 2830), ("spikes", 6280, 2730), ("spikes", 6600, 2700), ("crate", 6220, 2940), ("barrel", 6200, 2950))
    for x in (6400, 6560):
        P("gate_guard_north", x, 3000)
    for x, y in ((5150, 1500), (5760, 1000), (5260, 1050), (5800, 1560), (6500, 1760), (4500, 1300), (4560, 260), (5300, 1900), (6240, 600), (6000, 300), (7150, 1100), (3900, 700), (3950, 1150), (7300, 700), (6500, 2200), (5300, 2650), (5700, 2640), (4700, 2600)):
        T("rock_spire", x, y)
    # Ironridge: the mine under its cliff, with a yard in front
    many(SNOW, ("mine_entrance", 8380, 2020), ("mine_cart", 8590, 2110), ("mine_cart", 8130, 2170), ("crate", 8240, 2060), ("crate", 8216, 2080), ("barrel", 8200, 2064), ("lamp", 8280, 2050), ("lamp", 8480, 2050), ("log_pile", 8060, 2060), ("broken_wagon", 8010, 2280), ("boulders", 8640, 2010), ("ore_mythril", 8700, 2090), ("campfire", 8180, 2300), ("tent_0", 8080, 2360),
         ("cave", 10440, 250), ("crystals", 10250, 250), ("crystals", 10640, 260), ("stalagmites", 10160, 240), ("stalagmites", 10740, 360), ("crystals", 10080, 230), ("crystals", 10830, 270),
         ("town_house_red", 7990, 3290, {}), ("town_house_small", 8180, 3270, {}), ("city_house_red", 8400, 3290, {}), ("town_house_small", 8480, 3460, {"flip": True}), ("well", 8200, 3420), ("campfire", 8060, 3440), ("log_pile", 7880, 3380), ("cart", 8370, 3560),
         ("ore_mythril", 8640, 1300), ("ore_mythril", 10300, 1400), ("ore_mythril", 10900, 900), ("crystals", 8300, 520), ("crystals", 11000, 1380), ("signpost", 8900, 3050), ("milestone", 7150, 4060), ("lamp", 6930, WAY - 50), ("lamp", 6930, WAY + 50), ("shrine", 9720, 1060), ("den", 8500, 1240), ("den", 8650, 300), ("tent_1", 10300, 2300), ("campfire", 10380, 2360), ("cart", 7720, 4130), ("signpost", 9010, 4600), ("signpost", 8060, 3780))
    for i in range(5):
        T("rail_straight", 8660 + i * 62, 2140, keep=False)
    P("master_smith", 8330, 2100), P("city_man", 8130, 3400), P("city_woman", 8260, 3400, 2), P("gate_guard_east", 6890, WAY - 30), P("gate_guard_east", 6890, WAY + 46)
    # the orcs' stockade: twice as wide as Greenfield's goblin camp
    ring(t, CAMP, "camp_wall_h", "camp_wall_v", "camp_watch", gate="camp_gate")
    many(SNOW, ("camp_great_hut", 10250, 3480), ("camp_throne", 10250, 3570), ("camp_hut_a", 9720, 3440), ("camp_hut_b", 9870, 3390), ("camp_hut_b", 10770, 3500), ("camp_hut_a", 10600, 3400), ("camp_hut_b", 9690, 3900), ("camp_hut_a", 10820, 4030), ("camp_hut_b", 10800, 3850), ("camp_drum", 10090, 3560), ("camp_drum", 10410, 3560), ("campfire", 9830, 3560), ("campfire", 10660, 3930), ("cook_pot", 9790, 3580), ("goblin_rack", 9660, 3560), ("goblin_rack", 10860, 3640), ("camp_loot", 10690, 3560), ("camp_skulls", 9980, 3950), ("camp_skulls", 10540, 3700), ("orc_banner", 9640, 4130), ("orc_banner", 10870, 4190), ("log_pile", 10730, 4070), ("orc_totem", 10120, 4180), ("orc_totem", 10380, 4180), ("camp_cage", 9680, 4260), ("camp_cage", 9770, 4270), ("camp_loot", 10820, 4240),
         ("orc_banner", 10130, 4430), ("orc_banner", 10370, 4430), ("orc_banner", 10140, 3500), ("orc_banner", 10360, 3500), ("camp_skulls", 10020, 4460), ("camp_skulls", 10480, 4460), ("goblin_rack", 10620, 4230), ("spikes", 9860, 4490), ("spikes", 10640, 4490), ("log_pile", 9660, 3700), ("camp_loot", 9900, 3500))
    # Shadowfen
    many(WILT, ("witch_hut", 6300, 5400), ("cook_pot", 6180, 5440), ("giant_mushrooms", 6440, 5420), ("giant_mushrooms", 6130, 5350), ("cemetery_gate", 4760, 6250), ("crypt", 4600, 5950), ("graves", 4440, 5990), ("graves", 4880, 5930), ("graves", 4500, 6100), ("graves", 4640, 6120), ("graves", 4930, 6060), ("graves", 4380, 6130), ("hooded_statue", 4480, 5910), ("hooded_statue", 4740, 5910), ("hooded_statue", 5020, 5980), ("dead_tree", 4340, 5960),
         ("temple_front", 6950, 5640), ("hooded_statue", 6750, 5700), ("hooded_statue", 7150, 5700), ("brazier", 6830, 5720), ("brazier", 7070, 5720), ("pillar", 6660, 5800), ("pillar_short", 7240, 5790), ("ruin_wall", 7300, 5660), ("ruin_wall", 6600, 5660), ("pillar_short", 6700, 5880),
         ("tent_0", 4030, 7030), ("tent_1", 4380, 7060), ("campfire", 4190, 7160), ("camp_loot", 4350, 7210), ("bandit_banner", 4180, 6990), ("hunter_shelter", 3990, 7230), ("spikes", 4480, 7120), ("crate", 4090, 7060),
         ("altar", 6500, 7040), ("hooded_statue", 6290, 7080), ("hooded_statue", 6710, 7080), ("ruin_arch", 6760, 7260), ("ruin_wall", 6260, 7250), ("fishing_hut", 5560, 6640, {}), ("signpost", 5590, 5520), ("lamp", 5540, 4900, {}), ("lamp", 5670, 4900, {}))
    for x in range(4390, 5080, 95):
        if abs(x - 4760) > 100:
            T("iron_fence", x, 6250)
        T("iron_fence", x, 5800)
    for x, y in ((5100, 5350), (6150, 6050), (4500, 6500), (6600, 6550), (3800, 5900), (5400, 6950), (7400, 6050), (5150, 5950), (4700, 7450), (6200, 7450), (7000, 7300), (3400, 7000), (7600, 6700)):
        T("swamp_tree", x, y)
    T("rune_circle", 6500, 7200, keep=False)
    P("gate_guard_south", 5550, 4850), P("gate_guard_south", 5660, 4850), P("old_city_man", 5610, 6680)
    for x, y, rx, ry in LAKES:
        for _ in range(int(rx / 14)):
            a, q = rng.uniform(0, 6.283), rng.uniform(0.2, 0.62)
            t.put("lily_flower" if rng.random() < 0.3 else "lily_pad", x + math.cos(a) * rx * q, y + math.sin(a) * ry * q, keep=False)
    # The Forgotten Crownlands
    many(PALE, ("corrupted_castle", 10250, 5640), ("broken_king_statue", 9900, 5800), ("king_statue", 10600, 5800, {}), ("ruin_tower", 9840, 5620), ("ruin_tower", 10680, 5630), ("pillar", 10020, 5880), ("pillar", 10480, 5880), ("pillar_short", 9940, 5960), ("ruin_wall", 10640, 5960), ("brazier", 10150, 5720), ("brazier", 10350, 5720), ("ruin_wall", 9740, 5700),
         ("broken_catapult", 8000, 5480), ("broken_catapult", 8420, 5660), ("weapon_heap", 8180, 5560), ("weapon_heap", 7860, 5640), ("giant_ribcage", 8260, 5420), ("graves", 7980, 5760), ("graves", 8090, 5780), ("graves", 8200, 5770), ("bones", 8330, 5560), ("weapon_heap", 8520, 5480), ("broken_wagon", 7780, 5520), ("standing_stone", 8620, 5600),
         ("dungeon_door", 8130, 6830), ("ruin_wall", 8030, 6826), ("ruin_wall", 8230, 6826), ("hooded_statue", 7940, 6920), ("hooded_statue", 8330, 6920), ("sarcophagus", 7990, 7060), ("sarcophagus", 8290, 7060), ("standing_stone", 7850, 6850), ("standing_stone", 8420, 6850),
         ("forgotten_throne", 10280, 6880), ("pillar", 10040, 6840), ("pillar", 10520, 6840), ("pillar", 10040, 7010), ("pillar", 10520, 7010), ("pillar_short", 10040, 7180), ("pillar_short", 10520, 7180), ("brazier", 10140, 6940), ("brazier", 10420, 6940), ("altar", 10280, 7140), ("stone_hand", 10700, 7060), ("broken_king_statue", 9880, 7090), ("relic_pile", 10380, 7150), ("ruin_arch", 8906, 5330), ("ruin_wall", 8800, 5340), ("ruin_wall", 9012, 5340))
    T("marble_stairs", 10280, 6950, keep=False)
    P("prisoner_knight", 8960, 5470)

    # the country around the city: a mill or two, and a last post where each way out ends
    many(None, ("windmill", 5890, 3420), ("windmill", 7130, 4330), ("windmill", 5150, 6060), ("well", 6930, 5080), ("shrine", 6720, 3560), ("town_house_straw", 7010, 4560), ("town_house_small", 7170, 4540), ("town_house_red", 7060, 4960), old=False)
    for line, _e in GATEWAYS:
        x, y = min(line, key=lambda q: abs(float(outside(np.array([q[0]]), np.array([q[1]]))[0]) - 640))
        flat = line[0][0] == X1
        for s in (-1, 1):
            a, c = (0, s * 62) if flat else (s * 70, 0)
            t.put("royal_banner", x + a, y + c + (16 if flat and s > 0 else 0)), t.put("lamp", x + a + (40 if flat else s * 26), y + c + 8)
            person(t, "gate_guard_east" if flat else "gate_guard_north" if y < Y0 else "gate_guard_south", x + a * 0.8 - (34 if flat else 0), y + c * 0.8 + (0 if flat else 26))
        t.put("signpost", x + (84 if flat else 120), y - 50)
    for x, y in ((7420, 1300), (8000, 700), (7560, 560), (7980, 2350), (7500, 2750), (8050, 1500)):
        t.put("rock_spire", x, y)
    for x, y in ((7900, 7300), (8300, 7700), (7800, 8700), (8350, 8800)):
        t.put("swamp_tree", x, y)


# what fights where: (kind, height, how many) and the place it keeps to: x0, y0, x1, y1
BEASTS = [
    (HOLD, 370, [("bandit_captain_A", 74, 1, (1450, 7240)), ("bandit_A", 52, 3), ("bandit_archer_A", 50, 2), ("bandit_brute_B", 66, 2)]), (CAMP, 370, [("ironridge_captain_final", 78, 1, (10250, 3680)), ("orc_fighter_B", 62, 4), ("orc_shaman_B", 60, 3)]),
    ((7950, 8800, 1960, 2600, 0), 380, [("rock_beetle_B", 42, 3), ("mountain_troll_B", 80, 1)]), ((10050, 10850, 180, 560, 0), 330, [("troll_chief_A", 104, 1, (10440, 420)), ("mountain_troll_B", 80, 1)]),
    ((4300, 5100, 5800, 6200, 0), 340, [("skeleton_warrior_A", 54, 3), ("undead_knight_A", 58, 1)]), ((6600, 7350, 5600, 6050, 0), 350, [("cursed_guardian_A", 76, 1, (6950, 5760)), ("undead_knight_A", 58, 2)]), ((3900, 4550, 6950, 7350, 0), 340, [("shadow_assassin_A", 52, 3)]),
    ((6150, 6850, 6950, 7400, 0), 340, [("swamp_wraith_B", 96, 1, (6500, 7180)), ("undead_knight_A", 58, 1)]), ((5100, 5900, 300, 700, 0), 340, [("flame_tyrant_A", 104, 1, (5500, 450)), ("infernal_knight_A", 60, 2)]), ((5850, 6700, 1000, 1500, 0), 370, [("flame_demon_final", 88, 1, (6270, 1240)), ("fire_wolf_A", 46, 3)]),
    ((7000, 7650, 2100, 2560, 0), 340, [("infernal_knight_A", 60, 2), ("ashen_bandit_A", 52, 1)]), ((9750, 10800, 5600, 6050, 0), 380, [("royal_executioner_B", 74, 1, (10250, 5780)), ("corrupted_knight_B", 62, 3)]), ((7750, 8700, 5400, 5900, 0), 380, [("fallen_champion_B", 58, 1), ("corrupted_knight_B", 62, 2)]),
    ((7850, 8450, 6800, 7200, 0), 340, [("abyssal_beast_B", 78, 2)]), ((9900, 10700, 6850, 7300, 0), 340, [("forgotten_king_final", 104, 1, (10280, 7060)), ("ancient_guardian_B", 70, 2)])]
BEASTS = [(box if box in (HOLD, CAMP) else (*(q for k in (0, 1) for q in [away(box[k], (box[2] + box[3]) / 2)[0]]), *(away((box[0] + box[1]) / 2, box[k])[1] for k in (2, 3)), 0), apart, [(n, h, c, *(away(*q) for q in spot)) for n, h, c, *spot in kinds]) for box, apart, kinds in BEASTS]
ROAMING = [[("field_hound_B", 42), ("field_hound_B", 42), ("cursed_scarecrow_B", 54), ("bandit_A", 52), ("bandit_archer_A", 50)], [("ember_slime_B", 34), ("fire_wolf_A", 46), ("lava_golem_B", 72), ("ashen_bandit_A", 52)], [("mountain_wolf_B", 46), ("mountain_wolf_B", 46), ("rock_beetle_B", 42), ("mountain_troll_B", 80)],
           [("swamp_leech_B", 30), ("cursed_crow_A", 40), ("skeleton_warrior_A", 54), ("cursed_crow_A", 40)], [("ancient_guardian_B", 70), ("abyssal_beast_B", 78), ("corrupted_knight_B", 62)]]
APART = 440  # between any two that roam; the farthest any monster notices the hero is 210


def monsters(t, rng, land, clear):
    """Only for the pictures: where the chosen monsters could stand, never two together."""
    H8, W8 = land.shape
    out = []

    def fits(x, y, apart):
        i, j = min(H8 - 1, int(y // 8)), min(W8 - 1, int(x // 8))
        return clear[i, j] > 34 and t.free(x, y - 6, 24) and all(math.hypot(x - a, y - b) >= max(apart, 0) for a, b, *_ in out)
    for (x0, x1, y0, y1, _), apart, kinds in BEASTS:
        for name, tall, n, *spot in kinds:
            if spot:
                out.append((*spot[0], name, tall))
                continue
            for _k in range(n):
                for _try in range(500):
                    x, y = rng.uniform(x0 + 90, x1 - 90), rng.uniform(y0 + 90, y1 - 40)
                    if fits(x, y, apart):
                        out.append((x, y, name, tall))
                        break
    camp = len(out)
    for _ in range(9000):
        x, y = rng.uniform(140, MW - 140), rng.uniform(160, MH - 100)
        if X0 - 420 < x < X1 + OUTSKIRTS and Y0 - OUTSKIRTS < y < Y1 + OUTSKIRTS or not fits(x, y, APART) or any(a - 260 < x < b + 260 and c - 260 < y < d + 260 for (a, b, c, d, _), _s, _k in BEASTS):
            continue
        if any(math.hypot(x - fx, y - fy) < 620 for fx, fy in FARMS + [away(8230, 3380), away(1900, 3800), (4030, WAY)]):
            continue
        name, tall = rng.choice(ROAMING[int(land[int(y // 8), int(x // 8)])])
        out.append((x, y, name, tall))
    near = min(math.hypot(a[0] - b[0], a[1] - b[1]) for i, a in enumerate(out) for b in out[i + 1:])
    print("%d monsters, %d of them in camps; the two nearest are %d apart" % (len(out), camp, near), flush=True)
    return [(0, y, x, "%%%s:%d" % (name, tall), (1, 1, 1), rng.random() < 0.5, 1.0) for x, y, name, tall in out]


def settle(t, rng, land):
    """Grass, stones and dirt at the foot of whatever stands outside the city."""
    foot = [("tuft", "tuft_b", "tuft", "blooms_0", "rock_small"), ("rock_small", "rock_small", "thorns", "bones"), ("rock_small", "tuft", "rock_small", "tuft_b"), ("tuft", "ferns", "mushrooms", "tuft_b", "reeds"), ("tuft", "tuft_b", "rock_small", "tuft")]
    for layer, y, x, name, tint, flip, k in list(t.all):
        if layer < 0 or name[0] in "@%~" or name.startswith(("cliff", "camp_wall", "wall_", "city_wall", "fence", "hedge", "tuft", "blooms", "rock_small", "reeds", "sunflowers", "stone_")) or X0 - 40 < x < X1 + 40 and Y0 - 100 < y < Y1 + 40:
            continue
        w = gk.size_of(name)[0] * k
        if w < 40:
            continue
        kind = int(land[min(land.shape[0] - 1, max(0, int(y // 8))), min(land.shape[1] - 1, max(0, int(x // 8)))])
        for _ in range(max(1, int(w / 38))):
            side = rng.choice((-1, 1)) * w * rng.uniform(0.18, 0.5)
            t.all.append((0, y + rng.uniform(1, 5), x + side, rng.choice(foot[kind]), TINT[kind], rng.random() < 0.5, rng.uniform(0.7, 1.0)))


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
            hedge = rng.random() < 0.3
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
    base, spread = [0.05, 0.13, 0.15, 0.17, 0.12], [0.72, 0.6, 0.74, 0.74, 0.6]
    gy, gx = np.mgrid[0:MH:8, 0:MW:8]
    wood = fbm2(gx.astype(float), gy.astype(float), 300, 88)
    step = 46
    for y in range(20, MH + step, step):
        for x in range(0, MW + step, step):
            u, v = x + rng.uniform(-17, 17), y + rng.uniform(-17, 17)
            if not (0 < u < MW and 30 < v < MH) or at(farmed, u, v) or at(clear, u, v) < 24 or X0 - 60 < u < X1 + 60 and Y0 - 110 < v < Y1 + 40:
                continue
            k = int(at(land, u, v))
            thick = spread[k] if at(wood, u, v) > 0.57 else base[k]
            if min(u, MW - u, v, MH - v) < 60:
                thick = 0.9
            if rng.random() > thick:
                continue
            if any(a - 40 < u < b + 40 and c - 130 < v < d + 60 for a, b, c, d, _g in (HOLD, CAMP)):
                continue
            if any(math.hypot((u - a) / b, (v - c - 20) / d) < 1.15 for a, c, b, d, what in WORN if what != "cinder"):
                continue
            name = gk.pick(rng, trees[k])
            if k == RIDGE and v > 2900 and name.startswith("snow"):
                name = "pine_0" if name == "snow_pine" else "boulders"
            r = 16 if gk.size_of(name)[0] < 110 else 40
            tall = gk.size_of(name)[1]
            if any(at(clear, u, v - up) < 14 for up in range(20, int(tall) + 10, 24)):
                continue  # its crown would hide a road or the water
            if t.free(u, v, r) and (r < 20 or at(clear, u, v) > 60):
                t.put(name, u, v, tint=None if name in gk.NEW else TINT[k], flip=rng.random() < 0.5, r=r)
    for _ in range(52000):
        u, v = rng.uniform(4, MW - 4), rng.uniform(20, MH - 2)
        if at(farmed, u, v) or at(clear, u, v) < 5 or X0 - 40 < u < X1 + 40 and Y0 - 90 < v < Y1 + 6:
            continue
        k = int(at(land, u, v))
        name = gk.pick(rng, small[k])
        if name in ("snow_rocks", "stump", "bush", "bush_berry", "rock", "fallen_log", "thorns", "graves", "ore_iron", "foxgloves") and (any(a - 30 < u < b + 30 and c - 60 < v < d + 60 for a, b, c, d, _g in (HOLD, CAMP)) or any(math.hypot((u - a) / b, (v - c) / d) < 1 for a, c, b, d, _w in WORN)):
            name = "rock_small" if rng.random() < 0.4 else "tuft"
        if name == "rock_small" and rng.random() < 0.7 and any(a < u < b and c < v < d for a, b, c, d, _g in (HOLD, CAMP)):
            continue
        r = 8 if gk.size_of(name)[0] < 34 else 20
        if t.free(u, v, r):
            t.put(name, u, v, tint=None if name in gk.NEW else TINT[k], flip=rng.random() < 0.5, r=r)
    # reeds and stones at the water
    for _ in range(16000):
        u, v = rng.uniform(4, MW - 4), rng.uniform(20, MH - 2)
        c = at(clear, u, v)
        if -14 < c < 10 and near_lines(np.array([u]), np.array([v]), ROADS)[0] > 70 and int(at(land, u, v)) in (0, 3, 4, 2) and not (X0 - 40 < u < X1 + 40 and Y0 - 90 < v < Y1 + 6):
            t.put("reeds" if rng.random() < 0.75 else "rock_small", u, v, tint=TINT[int(at(land, u, v))], keep=False)


SHEETS = json.load(open(os.path.join(ROOT, "data", "npcs", "kingdom_sheets.json")))


def art(key, zoom, cache={}):
    name, tint, flip, k = key
    full = (key, zoom)
    if full in cache:
        return cache[full]
    if name.startswith("~flames"):
        n = int(name[8:])
        im = Image.open(os.path.join(FLOW, "flames.png")).crop((n * 112, 0, n * 112 + 112, 120))
        size = (46, 49)
    elif name.startswith("~foam"):
        half, n = map(int, name[6:].split(":"))
        im = Image.open(os.path.join(FLOW, "foam.png")).crop((0, n * 40, 186, n * 40 + 40))
        a = np.asarray(im).copy()
        a[..., 3] = a[..., 3] * np.clip(np.arange(40) / 22, 0, 1)[:, None]  # out of the falling water, not on top of it
        im = Image.fromarray(a, "RGBA")
        size = (half * 2 + 26, 24)
    elif name.startswith("~fall"):
        half, n = map(int, name[6:].split(":"))
        a = np.asarray(Image.open(os.path.join(FLOW, "fall.png")).convert("RGB"))
        rnd = np.random.default_rng(half)
        w, h = half * 4, 372
        Y, X = np.mgrid[0:h, 0:w]
        off = np.repeat(rnd.integers(0, a.shape[0], w), rnd.integers(5, 14, w))[:w]  # every strand at its own height
        c = a[(Y - round(n / 16 * a.shape[0] * 2) + off[X]) % a.shape[0], X % a.shape[1]].astype(float)
        side = np.minimum(X, w - 1 - X) - np.repeat(rnd.integers(0, 7, w * 9), 3)[(Y - n * a.shape[0] // 8) % 200]
        c = c * (0.86 + 0.3 * np.clip(1 - Y / 60, 0, 1) + 0.25 * np.clip((Y - 280) / 90, 0, 1))[..., None]
        alpha = np.where(side > 0, 255, 0) * np.clip(Y / 14, 0, 1)
        im = Image.fromarray(np.dstack([np.clip(c, 0, 255), alpha]).astype(np.uint8), "RGBA")
        size = (half * 2, 186)
    elif name == "@hero:0":
        im = Image.open(os.path.join(ROOT, "assets", "hero", "archmage20_girl", "base.png")).convert("RGBA").crop((0, 512, 128, 768))
        im = im.crop(im.getchannel("A").point(lambda a: 255 * (a > 60)).getbbox())
        size = (im.width * 48 / im.height, 48)
    elif name[0] == "@":
        who, row = name[1:].split(":")
        s = SHEETS.get(who) or SHEETS[who[:-2]]
        w, h = s["frame"]
        im = Image.open(os.path.join(ROOT, "assets", "kingdom_people", who + ".png")).convert("RGBA").crop((0, int(row) * h, w, int(row) * h + h)).crop((0, 0, w, s["foot"]))
        size = (w * 44 / s["tall"], s["foot"] * 44 / s["tall"])
    elif name[0] == "%":
        who, tall = name[1:].split(":")
        im = Image.open(os.path.join(ROOT, "hero_source", "kingdom_monsters", who + ".png")).convert("RGBA")
        im = im.crop(im.getchannel("A").point(lambda a: 255 * (a > 40)).getbbox())
        size = (im.width * int(tall) / im.height, int(tall))
    else:
        own = name in gk.NEW
        im = Image.open(os.path.join(ROOT, "assets", "environments", "kingdom" if own else "greenfield", "props", name + ".png")).convert("RGBA")
        if own and "strip" in gk.NEW[name]:
            c, r = gk.NEW[name]["strip"][:2]
            im = im.crop((0, 0, im.width // c, im.height // r))
        size = gk.size_of(name)
        if name == "cliff_wall":  # without the outline at its sides, so that a row is one rock
            im, size = im.crop((14, 0, im.width - 14, im.height)), (188.6, size[1])
    im = im.resize((max(1, round(size[0] * zoom * k)), max(1, round(size[1] * zoom * k))), Image.LANCZOS)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if tint != (1, 1, 1):
        a = np.asarray(im, np.float32).copy()
        a[..., :3] = np.clip(a[..., :3] * np.array(tint, np.float32), 0, 255)
        im = Image.fromarray(a.astype(np.uint8), "RGBA")
    cache[full] = im
    return im


def draw(t, wx, wy, w, h, zoom, pool, extra=(), phase=0):
    """The part of the map from (wx, wy), w x h pixels of picture."""
    strips = pool.map(ground, [(wx, wy, w, h, zoom, y, phase) for y in range(0, h, 200)])
    base = np.concatenate([s[1] for s in strips])
    land = np.concatenate([s[2] for s in strips])
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    seen = []
    for layer, y, x, name, tint, flip, k in list(t.all) + list(extra):
        px, py = (x - wx) * zoom, (y - wy) * zoom
        if -300 * zoom < px < w + 300 * zoom and -20 < py < h + 330 * zoom:
            if name[0] == "~":  # it moves
                kind, n = name.split(":")
                name = "%s:%d" % (kind, (int(n) + phase) % 16) if kind == "~flames" else "%s:%d" % (name, phase)
            seen.append((layer, py, px, art((name, tint, flip, k), zoom), name))
    seen.sort(key=lambda s: (s[0], s[1]))
    shade = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(shade)
    for layer, y, x, im, name in seen:
        if layer < 0 or name.startswith(("city_wall_v", "~")):
            continue
        a, b = im.width * 0.46, max(2.0, min(im.width * 0.13, 16 * zoom))
        d.ellipse((x - a + 4 * zoom, y - b * 1.3, x + a + 7 * zoom, y + b * 0.9), fill=150)
    img.paste((10, 10, 18), (0, 0), shade.filter(ImageFilter.GaussianBlur(3.2 * zoom)))
    d = ImageDraw.Draw(img)
    for _, y, x, im, name in seen:
        if name[0] == "%":
            q = max(im.width * 0.42, 15 * zoom)
            d.ellipse((x - q, y - q * 0.42, x + q, y + q * 0.42), outline=(232, 62, 48), width=max(2, round(1.6 * zoom)))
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
    for x, y, at, high in t.embers:
        rise = (at + phase / 16) % 1
        px, py, q = (x + math.sin(rise * 9 + at * 40) * 8 - wx) * zoom, (y - rise * high - wy) * zoom, max(1, round((1.5 - rise) * 1.1 * zoom))
        if 0 <= px < w - q and 0 <= py < h - q:
            a[int(py):int(py) + q, int(px):int(px) + q] = np.array((255, 190 - 90 * rise, 70 - 40 * rise)) * (1 - rise * 0.5)
    # the air of each land, soft across the borders
    Y, X = np.mgrid[0:h:8, 0:w:8]
    cloud = np.clip(fbm2(wx + X / zoom, wy + Y / zoom, 560, 41) * 2.0 - 0.72, 0, 1)
    for k, colour, thick in ((FEN, (112, 164, 118), 0.24), (CROWN, (168, 130, 214), 0.17), (ASHES, (150, 70, 40), 0.16), (RIDGE, (190, 206, 230), 0.12), (FIELDS, (255, 214, 120), 0.09)):
        m = Image.fromarray(((land[::8, ::8] == k) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9 * zoom))
        m = np.asarray(m, np.float32) / 255 * (0.3 + 0.7 * cloud[:m.height, :m.width])
        gx, gy = wx + X / zoom, wy + Y / zoom
        out = np.clip(np.maximum.reduce([X0 - gx, gx - X1, Y0 - 80 - gy, gy - Y1]) / 60, 0, 1)
        m = np.asarray(Image.fromarray((m * out * thick).astype(np.float32)).resize((w, h), Image.BILINEAR))[..., None]
        a = a * (1 - m) + np.array(colour, np.float32) * m
    return ImageEnhance.Contrast(ImageEnhance.Brightness(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")).enhance(1.3)).enhance(1.05)


FONT = os.path.join(ROOT, "assets", "fonts")


def write(d, x, y, words, size, colour=(243, 217, 158), stroke=6, font="Cinzel-Bold.woff2"):
    d.text((x, y), words, font=ImageFont.truetype(os.path.join(FONT, font), size), fill=colour, anchor="mm", stroke_width=stroke, stroke_fill=(16, 14, 18))


NAMES = [("Royal Fields", "Level 30 - 40", 960, 4300), ("The Scorchlands", "Level 60 - 70", 5600, 2560), ("Ironridge", "Level 40 - 50", 9600, 2380), ("Shadowfen", "Level 50 - 60", 5450, 6300), ("Forgotten Crownlands", "Level 70 - 80", 9560, 6330), ("Valedorn", "The city", GATE_S, 2470 + OLD_SY)]
SPOTS = [("Toll Bridge", 3450, OLD_WAY - 130), ("Golden Acres", 520, 2620), ("Three Mills", 1500, 960), ("The Burnt Farm", 3760, 2240), ("Bandits' Hold", 1450, 6480), ("Flame Tyrant's Throne", 5500, 130), ("Demon Battlefield", 6260, 930), ("Fire Caverns", 4330, 1930), ("Ruined Fortress", 7320, 1950),
         ("Abandoned Mine", 8380, 1850), ("Orc Camp", 10250, 3130), ("Ironridge Cavern", 10440, 100), ("Frostpeak", 8800, 520), ("Poisoned Marsh", 6300, 5200), ("Forgotten Cemetery", 4730, 5740), ("Ruined Temple", 6950, 5400), ("Shadow Hideout", 4190, 6880), ("Wraith Sanctuary", 6500, 6940),
         ("Corrupted Castle", 10250, 5310), ("Ancient Battlefield", 8180, 5260), ("Abyssal Dungeon", 8130, 6680), ("Throne of the Forgotten King", 10280, 6680), ("Rocky Pass", 7580, 3480), ("To Ashbrook", 330, 3850)]
# (what, middle, how large): 2 is the size on the screen while playing
CLOSE = [("The Orc Camp: each orc has its own part", 10250, 3810, 0.6), ("The Abandoned Mine under its rock face", 8400, 2140, 1.0), ("While playing in the Orc Camp: the next orc is across", 0, 0, 2.0), ("From the city you climb Ironridge by its stairs", 7520, 3880, 1.0), ("Ironridge: the land lies on top of the rock", 8900, 4760, 0.8), ("Water falls from the peak", 10600, 2720, 1.0), ("The Scorchlands burn", 4830, 1010, 1.0), ("While playing: a farm in the Royal Fields", 2290, 3060, 2.0)]
STAIRS = [("The edge of the ridge goes over into the ground", 7580, 3590, 2.5, 3640), ("In the snow: no white edge any more", 9400, 620, 2.5, 668), ("From the city gate up to Ironridge", 7580, 3660, 1.25, 3730), ("Higher up, in the snow", 9400, 670, 1.25, 720)]
# the same places as they move
MOVING = [("The lava burns", 4830, 960), ("The river flows", 3440, OLD_WAY - 30), ("Waterfalls on Ironridge", 10640, 2760), ("Fire in the Scorchlands", 6800, 800)]
NAMES = [(n, level, *away(x, y)) for n, level, x, y in NAMES]
SPOTS = [(n, *away(x, y)) for n, x, y in SPOTS]
CLOSE, MOVING = [[(n, *(away(x, y) if x else (0, 0)), *more) for n, x, y, *more in q] for q in (CLOSE, MOVING)]
STAIRS = [(n, *away(x, y), z, away(x, stand)[1]) for n, x, y, z, stand in STAIRS]
GATES = [("Out of the north gate, toward the Scorchlands", GATE_N - 120, Y0 - 420, 0.8), ("Out of the south gate, toward Shadowfen", GATE_S, Y1 + 440, 0.8), ("Out of the east gate, toward Ironridge", X1 + 680, WAY - 40, 0.8), ("While playing: the last post before the mountain", X1 + 640, WAY + 20, 2.0)]


def main():
    want = sys.argv[1] if len(sys.argv) > 1 else "all"
    rng = random.Random(41)
    t = Things()
    with multiprocessing.Pool(4) as pool:
        # a small view of the whole ground says what may grow where
        rough = pool.map(ground, [(4, 4, MW // 8, MH // 8, 0.125, y) for y in range(0, MH // 8, 200)])
        land, clear = np.concatenate([r[2] for r in rough]), np.concatenate([r[3] for r in rough])
        t.dx, t.dy = SX, SY
        city(t, rng)
        t.dx = t.dy = 0
        cliffs(t, rng), places(t, rng), fire_and_water(t, rng)
        solid = [(n, x, y) for layer, y, x, n, *_r in t.all if layer == 0 and n[0] not in "@%~" and gk.size_of(n)[0] >= 40 and not n.startswith(("city_", "cliff", "camp_gate", "ruin_arch", "cemetery_gate", "camp_wall", "wall_")) and not (X0 < x < X1 and Y0 < y < Y1 + 9)]
        for n, x, y in solid:
            w = gk.size_of(n)[0] * 0.3
            if near_lines(np.array([x - w, x, x + w]), np.array([y - 8.0] * 3), ROADS).min() < 26 and not any(math.hypot(x - q[-1][0], y - q[-1][1]) < 130 for q in ROADS):
                print("on a path:", n, round(x), round(y))
        beasts = monsters(t, rng, land, clear)
        for _, y, x, *_r in beasts:
            t.block(x, y - 10, 44)  # room to fight
        grow(t, rng, land, clear, None)
        settle(t, rng, land)
        print(len(t.all), "things", flush=True)
        if want in ("all", "map"):
            zoom = 0.5
            img = draw(t, 0, 0, round(MW * zoom), round(MH * zoom), zoom, pool)
            d = ImageDraw.Draw(img)
            for words, x, y in SPOTS:
                write(d, x * zoom, y * zoom, words, 42, (240, 234, 220), 6)
            for name, level, x, y in NAMES:
                write(d, x * zoom, y * zoom, name, 116, stroke=10), write(d, x * zoom, y * zoom + 88, level, 52, (240, 234, 220))
            img.save(os.path.join(OUT, "kingdom_one_map.jpg"), quality=90, subsampling=0)
        if want in ("all", "moving"):
            w, h, z = 620, 390, 1.25
            film = [Image.new("RGB", (w * 2 + 30, (h + 46) * 2 + 10), (18, 17, 22)) for _ in range(16)]
            for i, (words, x, y) in enumerate(MOVING):
                px, py = 10 + i % 2 * (w + 10), 46 + i // 2 * (h + 46)
                for n, f in enumerate(film):
                    f.paste(draw(t, x - w / z / 2, y - h / z / 2, w, h, z, pool, phase=n), (px, py))
                    write(ImageDraw.Draw(f), px + w / 2, py - 20, words, 26, stroke=0)
            film[0].save(os.path.join(OUT, "kingdom_moving.webp"), save_all=True, append_images=film[1:], duration=85, loop=0, quality=86, method=4)
            pal = film[0].quantize(255, method=Image.Quantize.MEDIANCUT)
            film = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in film]
            film[0].save(os.path.join(OUT, "kingdom_moving.gif"), save_all=True, append_images=film[1:], duration=80, loop=0, optimize=False)
        for want, shots, file in [q for q in (("close", CLOSE, "kingdom_one_map_close"), ("stairs", STAIRS, "kingdom_stairs"), ("gates", GATES, "kingdom_gates")) if want in ("all", q[0])]:
            w, h = 1280, 800
            sheet = Image.new("RGB", (w * 2 + 60, (h + 80) * -(-len(shots) // 2) + 20), (18, 17, 22))
            d = ImageDraw.Draw(sheet)
            orcs = [b for b in beasts if "%orc_" in b[3]]
            for i, (words, x, y, z, *stand) in enumerate(shots):
                extra = list(beasts)
                if x == 0:  # beside an orc, with the next one just in sight
                    pairs = [(abs(abs(a[2] - b[2]) - 430) + abs(a[1] - b[1]) * 0.5, a, b) for a in orcs for b in orcs if a is not b and abs(a[1] - b[1]) < 230]
                    _, a, b = min(pairs, key=lambda q: q[0])
                    x, y = (a[2] + b[2]) / 2 - (24 if b[2] > a[2] else -24), (a[1] + b[1]) / 2 - 20
                    s = 1 if b[2] > a[2] else -1
                    extra.append((0, a[1] + 8, a[2] - 62 * s, "@hero:0", (1, 1, 1), s < 0, 1.0))
                if stand:  # the hero on the steps, for the size
                    extra.append((0, stand[0], x + 6, "@hero:0", (1, 1, 1), False, 1.0))
                px, py = 20 + i % 2 * (w + 20), 80 + i // 2 * (h + 80)
                sheet.paste(draw(t, x - w / z / 2, y - h / z / 2, w, h, z, pool, extra), (px, py))
                write(d, px + w / 2, py - 34, words, 38, stroke=0)
            sheet.save(os.path.join(OUT, file + ".jpg"), quality=91, subsampling=0)


if __name__ == "__main__":
    main()
