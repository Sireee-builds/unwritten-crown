"""Greenfield: Ashbrook village and the land around it, drawn entirely in code.

Run from the repository root:  python3 tools/gen_world.py
Requires: Pillow, numpy

The map is 168 x 108 tiles of 32 px (5376 x 3456 px). Every terrain shape is
an analytic function of the pixel position (river, pond, roads, plaza,
forest edge, fields), so the ground can be painted per pixel with organic
edges and the same shapes drive collision and prop placement.

Outputs
  assets/environments/greenfield/ground_<col>_<row>.png  ground in 1024 px chunks
  assets/environments/greenfield/minimap.png              1/8 scale overview
  assets/environments/greenfield/props/*.png              trees, houses, fences ...
  data/maps/greenfield.json                               layout the game reads
"""
import json
import math
import os
import random

import numpy as np
from PIL import Image

from gen_art import BAYER, OUTLINE, Layer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "environments", "greenfield")
P = 32
TW, TH = 168, 108
W, H = TW * P, TH * P
CHUNK = 1024

# ---------------------------------------------------------------------------
# palettes (muted, so the dark-fantasy UI sits comfortably on top)
# ---------------------------------------------------------------------------
GRASS = [(30, 44, 34), (38, 58, 42), (48, 72, 50), (60, 86, 56), (76, 102, 64), (94, 118, 74)]
MEADOW = [(40, 56, 38), (52, 72, 44), (66, 88, 52), (82, 104, 60), (102, 120, 70), (126, 136, 82)]
FLOOR = [(18, 26, 22), (26, 36, 28), (34, 48, 36), (44, 60, 42), (56, 72, 48)]
DIRT = [(56, 44, 34), (76, 60, 44), (96, 78, 56), (116, 96, 70), (138, 116, 86), (160, 138, 104)]
MUD = [(40, 38, 30), (58, 54, 40), (78, 72, 52), (100, 92, 66)]
STONE = [(42, 42, 46), (66, 66, 70), (88, 88, 92), (112, 110, 112), (136, 134, 134), (164, 160, 154)]
SOIL = [(36, 26, 20), (54, 38, 28), (74, 52, 36), (94, 68, 46), (112, 84, 58)]
WATER = [(16, 28, 40), (22, 40, 54), (30, 54, 66), (40, 70, 78), (54, 88, 90), (76, 110, 106)]
WOODP = [(34, 22, 14), (62, 42, 26), (86, 60, 36), (110, 80, 50), (136, 102, 66)]
CABBAGE = [(26, 48, 34), (44, 76, 48), (70, 108, 62), (108, 140, 82)]
WHEAT = [(90, 70, 34), (132, 104, 50), (172, 140, 70), (204, 176, 98), (228, 206, 132)]
FLOWERS = [(232, 226, 214), (176, 72, 64), (150, 128, 180), (197, 163, 106)]

# terrain codes
GRASS_T, MEADOW_T, FOREST_T, PATH_T, WATER_T, BANK_T, PLAZA_T, FARM_T, BRIDGE_T, WHEAT_T, ROCKY_T, CAMP_T = range(12)

# ---------------------------------------------------------------------------
# layout, in tile units unless noted
# ---------------------------------------------------------------------------
ROADS = [  # (points, half width in tiles)
    ([(56, 58), (56, 48), (55, 40), (53, 33), (51, 27), (45, 20), (37, 15), (31, 13)], 0.95),
    ([(53, 33), (62, 30), (72, 26), (80, 20), (86, 15)], 0.8),
    ([(56, 58), (48, 59.5), (38, 60.5), (28, 60.5), (10, 60), (-2, 60)], 0.95),
    ([(56, 58), (66, 57.5), (78, 57), (92, 57.5), (96.5, 55.6)], 0.85),
    ([(52, 60.5), (47, 64), (44.5, 67.5), (43, 69.8)], 0.55),
    ([(53, 57), (48, 56.4), (45, 56.2)], 0.5),
    ([(60, 60), (64, 63.5), (67, 66.8)], 0.5),
    ([(58, 61), (60, 65), (61, 68.8)], 0.45),
    ([(57, 55), (57, 53.2)], 0.6),
    ([(62, 57.6), (66, 55)], 0.45),
    ([(82, 57), (82, 60.5)], 0.6),
    ([(92, 57.5), (94.5, 63.8)], 0.5),
    # the eastern road, past the boars to the goblin camp and the old beast's den
    ([(96.5, 55.6), (108, 52), (118, 46), (128, 38), (134, 31), (140, 24), (146, 17), (150, 13)], 0.8),
    # the southern road to the broken hamlet and the copper hills
    ([(61, 68.8), (62, 74), (66, 80), (74, 88), (86, 93), (98, 92), (104, 89)], 0.8),
    ([(66, 80), (56, 86), (44, 90), (36, 92)], 0.7),
    ([(118, 46), (130, 56), (146, 62), (158, 64)], 0.6),
    ([(128, 38), (118, 24), (116, 14)], 0.55),
    # the smith's and the shop's doorsteps
    ([(70.5, 57.5), (71.2, 55.4)], 0.6),
    ([(52, 60.5), (52.4, 66), (51.5, 69.4)], 0.5),
]
PLAZA = (56, 58, 4.2)
FIELDS = [  # (x0, y0, x1, y1, kind)
    (74, 60.5, 82, 70, FARM_T),
    (83, 60.5, 90, 70, WHEAT_T),
    (36.6, 66.4, 39.8, 69.6, FARM_T),  # the family's vegetable patch
]
POND = (98.5, 51.5, 4.2, 2.8)
CLEARINGS = [(30, 12, 6.5), (88, 13, 8.5), (58, 9, 4.5), (116, 13, 8.0), (135, 30, 11.0), (151, 12, 11.5),
             (104, 91, 6.0), (159, 64, 5.5)]
GROVES = [(30, 100, 9), (48, 104, 8), (20, 86, 7), (122, 96, 12), (142, 86, 10), (160, 96, 11), (143, 49, 7),
          (164, 30, 9), (112, 72, 6), (110, 100, 8)]
LAKE = (128, 70, 7.0, 4.6)
ROCKY = [(82, 95, 16.0), (102, 91, 11.0)]   # bare stony ground of the copper hills
CAMPS = [(135, 30, 7.5), (151, 12, 8.0)]    # trampled earth: goblin camp and the beast's arena
VILLAGE = (57, 61, 15.0)  # few trees inside this circle


def river_center(y):
    """River centre x (px) for a pixel row y (array or float)."""
    t = y / P
    return (16 + 4 * np.sin(t / 8.5) + 1.5 * np.sin(t / 3.1 + 1.0)) * P


def river_half(y):
    t = y / P
    return (1.25 + 0.35 * np.sin(t / 5 + 2) + 0.4 * (t / 80)) * P


def forest_edge(x):
    t = x / P
    return (25 + 3 * np.sin(t / 6.3) + 2 * np.sin(t / 2.7 + 1)) * P


# The western road crosses the river on a plank bridge.
BRIDGE_Y = 60.5 * P
_bx = float(river_center(BRIDGE_Y))
_bh = float(river_half(BRIDGE_Y))
BRIDGE = (_bx - _bh - 0.8 * P, BRIDGE_Y - 1.05 * P, 2 * _bh + 1.6 * P, 2.1 * P)  # x, y, w, h px


# ---------------------------------------------------------------------------
# noise on coordinates (so chunks join seamlessly)
# ---------------------------------------------------------------------------
def hash2(x, y, seed=0):
    x = np.asarray(x, np.int64)
    y = np.asarray(y, np.int64)
    h = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def vnoise(X, Y, cell, seed):
    gx, gy = X / cell, Y / cell
    x0, y0 = np.floor(gx).astype(np.int64), np.floor(gy).astype(np.int64)
    fx, fy = gx - x0, gy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = hash2(x0, y0, seed), hash2(x0 + 1, y0, seed)
    c, d = hash2(x0, y0 + 1, seed), hash2(x0 + 1, y0 + 1, seed)
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def fbm2(X, Y, cell, seed, octaves=3):
    out, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        out = out + vnoise(X, Y, max(1.0, cell / (2 ** o)), seed + o * 17) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def seg_dist(X, Y, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(X - ax - t * dx, Y - ay - t * dy)


def road_field(X, Y):
    """Signed distance (px) to the nearest road edge: < 0 is on a road."""
    best = np.full(X.shape, 1e9)
    for pts, hw in ROADS:
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            d = seg_dist(X, Y, ax * P, ay * P, bx * P, by * P) - hw * P
            best = np.minimum(best, d)
    return best


def water_depth(X, Y, wobble):
    """Depth in tiles (> 0 is water) for the river and the pond."""
    river = (river_half(Y) - np.abs(X - river_center(Y)) + wobble * 5) / P
    cx, cy, rx, ry = POND
    e = np.hypot((X / P - cx) / rx, (Y / P - cy) / ry)
    pond = (1 - e + wobble * 0.05) * min(rx, ry)
    cx, cy, rx, ry = LAKE
    e = np.hypot((X / P - cx) / rx, (Y / P - cy) / ry)
    lake = (1 - e + wobble * 0.08) * min(rx, ry)
    return np.maximum(np.maximum(river, pond), lake)


def in_bridge(X, Y):
    x, y, w, h = BRIDGE
    return (X >= x) & (X < x + w) & (Y >= y) & (Y < y + h)


def forest_amount(X, Y, wobble):
    """> 0 inside forest (tiles past the edge)."""
    edge = (forest_edge(X) - Y + wobble * 28) / P
    border = np.minimum.reduce([X / P - 2.5, (W - X) / P - 2.5, (H - Y) / P - 3.2, Y / P - 1.5]) + wobble * 0.7
    f = np.maximum(edge, -border)
    for cx, cy, r in GROVES:
        f = np.maximum(f, r - np.hypot(X / P - cx, Y / P - cy) + wobble * 2.0)
    for cx, cy, r in CLEARINGS:
        inside = r - np.hypot(X / P - cx, Y / P - cy) + wobble * 1.2
        f = np.where(inside > 0, np.minimum(f, -inside), f)
    return f


def terrain(X, Y):
    """Terrain codes and the fields the painter needs, for pixel arrays X, Y."""
    wob = (fbm2(X, Y, 96, 3) - 0.5) * 2
    wob2 = (fbm2(X, Y, 24, 9, 2) - 0.5) * 2
    T = np.full(X.shape, GRASS_T, np.int8)
    fa = forest_amount(X, Y, wob)
    meadow = (Y < 47 * P + wob * 40) & (fa < -1.5)
    T[meadow] = MEADOW_T
    T[fa > 0] = FOREST_T
    for cx, cy, r in ROCKY:
        T[(np.hypot(X / P - cx, (Y / P - cy) * 1.4) - r + wob * 2.5 < 0) & (fa <= 0)] = ROCKY_T
    for cx, cy, r in CAMPS:
        T[np.hypot(X / P - cx, (Y / P - cy) * 1.2) - r + wob * 1.6 < 0] = CAMP_T
    for x0, y0, x1, y1, kind in FIELDS:
        m = (X > x0 * P + wob2 * 3) & (X < x1 * P + wob2 * 3) & (Y > y0 * P + wob2 * 3) & (Y < y1 * P + wob2 * 3)
        T[m] = kind
    rd = road_field(X, Y) + wob2 * 5
    T[rd < 0] = PATH_T
    px, py, pr = PLAZA
    pd = np.hypot(X / P - px, Y / P - py) - pr + wob2 * 0.12
    T[pd < 0] = PLAZA_T
    depth = water_depth(X, Y, wob)
    T[(depth > -0.35) & (depth <= 0) & (T != PLAZA_T)] = BANK_T
    T[depth > 0] = WATER_T
    br = in_bridge(X, Y)
    T[br] = BRIDGE_T
    return T, dict(depth=depth, road=rd, forest=fa, plaza=pd, wob=wob)


# ---------------------------------------------------------------------------
# ground painter
# ---------------------------------------------------------------------------
def dither(v, colors, X, Y):
    n = len(colors)
    t = np.clip(v, 0, 0.9999) * (n - 1)
    i = np.floor(t).astype(int)
    f = t - i
    b = BAYER[(Y % 4).astype(int), (X % 4).astype(int)]
    idx = np.clip(i + (f > b), 0, n - 1)
    return np.array(colors, np.uint8)[idx]


def blades(X, Y, seed):
    """Short vertical strokes: reads as grass at pixel scale."""
    off = (hash2(X, 0, seed) * 4).astype(np.int64)
    return hash2(X, (Y + off) // 4, seed + 1)


def paint_chunk(x0, y0, w, h):
    M = 3  # margin for edge effects
    Y, X = np.mgrid[y0 - M:y0 + h + M, x0 - M:x0 + w + M]
    Xf, Yf = X.astype(np.float64), Y.astype(np.float64)
    T, f = terrain(Xf, Yf)
    img = np.zeros(X.shape + (3,), np.uint8)
    large = fbm2(Xf, Yf, 160, 21)
    mid = fbm2(Xf, Yf, 20, 33, 2)

    def put(mask, colors):
        img[mask] = colors[mask] if colors.ndim == 3 else colors

    # grass and meadow
    g = blades(X, Y, 5)
    v = 0.42 + (large - 0.5) * 0.55 + (mid - 0.5) * 0.25 + (g - 0.5) * 0.34
    put(T == GRASS_T, dither(v, GRASS, X, Y))
    put(T == MEADOW_T, dither(v + 0.04, MEADOW, X, Y))
    # forest floor: darker, with leaf litter and moss
    litter = vnoise(Xf, Yf, 5, 77)
    fv = 0.45 + (large - 0.5) * 0.5 + (g - 0.5) * 0.3 - np.clip(f["forest"], 0, 3) * 0.06
    fc = dither(fv, FLOOR, X, Y)
    leaf = (litter > 0.78) & (hash2(X, Y, 8) > 0.35)
    fc[leaf] = dither(fv[leaf] * 0.8 + 0.2, [(44, 36, 26), (62, 50, 32), (84, 66, 40)], X[leaf], Y[leaf])
    put(T == FOREST_T, fc)
    # dirt roads with pebbles and darker ruts toward the middle
    rd = f["road"]
    dv = 0.5 + (mid - 0.5) * 0.4 + (hash2(X // 2, Y // 2, 4) - 0.5) * 0.25 + np.clip(-rd / 40, 0, 0.5) * -0.25
    dc = dither(dv, DIRT, X, Y)
    peb = hash2(X // 3, Y // 3, 41) > 0.965
    dc[peb] = DIRT[5]
    under = np.roll(peb, 1, axis=0)
    dc[under & ~peb] = DIRT[1]
    put(T == PATH_T, dc)
    # stony hill ground and the trampled earth of camps
    rk = 0.45 + (large - 0.5) * 0.6 + (mid - 0.5) * 0.35 + (hash2(X // 3, Y // 3, 55) - 0.5) * 0.25
    rc = dither(rk, [(52, 48, 42), (70, 66, 56), (88, 82, 70), (106, 100, 86), (128, 122, 106)], X, Y)
    scrub = (vnoise(Xf, Yf, 18, 58) > 0.66) & (g > 0.45)
    rc[scrub] = dither(v[scrub], GRASS, X[scrub], Y[scrub])
    pebble = hash2(X // 3, Y // 2, 59) > 0.975
    rc[pebble] = (150, 144, 130)
    rc[np.roll(pebble, 1, axis=0) & ~pebble] = (46, 42, 38)
    put(T == ROCKY_T, rc)
    cp = 0.4 + (large - 0.5) * 0.5 + (mid - 0.5) * 0.45
    cc = dither(cp, [(40, 30, 24), (58, 44, 34), (76, 58, 44), (94, 74, 54), (112, 90, 66)], X, Y)
    bits = hash2(X // 2, Y // 2, 63) > 0.985
    cc[bits] = (180, 170, 146)
    put(T == CAMP_T, cc)
    # plaza: offset cobbles with dark mortar
    row = Y // 9
    col = (X + (row % 2) * 7) // 14
    lx, ly = (X + (row % 2) * 7) % 14, Y % 9
    stone_v = 0.35 + hash2(col, row, 61) * 0.45 + (mid - 0.5) * 0.2 - (ly / 9) * 0.12 + ((lx < 3) & (ly < 3)) * 0.15
    sc = dither(stone_v, STONE, X, Y)
    mortar = (lx == 0) | (ly == 0)
    sc[mortar] = STONE[0]
    sc[(ly == 1) & ~mortar] = dither(stone_v[(ly == 1) & ~mortar] + 0.15, STONE, X[(ly == 1) & ~mortar], Y[(ly == 1) & ~mortar])
    plaza_edge = (f["plaza"] > -0.25) & (T == PLAZA_T)
    sc[plaza_edge] = dither(stone_v[plaza_edge] - 0.15, STONE, X[plaza_edge], Y[plaza_edge])
    put(T == PLAZA_T, sc)
    # fields: tilled furrows; cabbages in one, wheat in the other
    fur = Y % 16
    sv = 0.55 + (mid - 0.5) * 0.3 - (fur < 4) * 0.35 + (fur == 6) * 0.15
    soil = dither(sv, SOIL, X, Y)
    cab_cx, cab_cy = (X // 12) * 12 + 6, (Y // 16) * 16 + 9
    cd = np.hypot(X - cab_cx, (Y - cab_cy) * 1.25)
    cab = (cd < 4.2) & (hash2(X // 12, Y // 16, 7) > 0.15)
    cv = 0.8 - cd / 6 + ((X - cab_cx) < 0) * 0.15 - ((Y - cab_cy) > 1) * 0.3
    soil[cab] = dither(cv[cab], CABBAGE, X[cab], Y[cab])
    soil[(cd >= 4.2) & (cd < 5.0) & (hash2(X // 12, Y // 16, 7) > 0.15) & (Y > cab_cy)] = SOIL[0]
    put(T == FARM_T, soil)
    wv = 0.55 + (blades(X, Y, 12) - 0.5) * 0.6 + (large - 0.5) * 0.3 - (fur < 3) * 0.4
    put(T == WHEAT_T, dither(wv, WHEAT, X, Y))
    # banks: mud and gravel at the water's edge
    bv = 0.6 + f["depth"] * 1.2 + (hash2(X // 2, Y // 2, 91) - 0.5) * 0.3
    put(T == BANK_T, dither(bv, MUD, X, Y))
    # water: deeper toward the middle, rippled highlights, foam at the shore
    d = f["depth"]
    wv = 0.75 - np.clip(d / 2.2, 0, 1) * 0.65 + (mid - 0.5) * 0.12
    wc = dither(wv, WATER, X, Y)
    ripple = (np.sin(Xf * 0.045 + Yf * 0.31 + f["wob"] * 6 + large * 9) > 0.965) & (d > 0.3)
    wc[ripple] = WATER[5]
    wc[(d > 0) & (d < 0.1) & (BAYER[(Y % 4), (X % 4)] < 0.7)] = (150, 168, 160)
    put(T == WATER_T, wc)
    # bridge planks running across the river, with rails at both edges
    bx, by, bw, bh = BRIDGE
    lx = (X - int(bx)) % 9
    plank = 0.4 + hash2((X - int(bx)) // 9, 0, 5) * 0.35 + (hash2(X, Y // 3, 6) - 0.5) * 0.2
    bc = dither(plank, WOODP, X, Y)
    bc[lx == 0] = WOODP[0]
    ry = Y - int(by)
    rail = (ry < 6) | (ry >= int(bh) - 6)
    bc[rail] = dither(0.6 + ((ry % (int(bh) - 6)) < 2) * 0.3, WOODP, X, Y)[rail]
    bc[(ry == 6) | (ry == int(bh) - 7)] = WOODP[0]
    post = rail & (((X - int(bx)) % 36) < 4)
    bc[post] = WOODP[1]
    put(T == BRIDGE_T, bc)

    # grass darkens where it meets roads, plaza and fields (a 1-2 px lip)
    soft = np.isin(T, (GRASS_T, MEADOW_T, FOREST_T))
    hard = np.isin(T, (PATH_T, PLAZA_T, FARM_T, WHEAT_T))
    near = np.zeros_like(hard)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (0, 2)):
        near |= np.roll(np.roll(hard, dy, 0), dx, 1)
    lip = soft & near
    img[lip] = (img[lip].astype(int) * 0.72).astype(np.uint8)
    # flowers scattered through meadow and village grass
    cell = 7
    cx_, cy_ = X // cell, Y // cell
    fh = hash2(cx_, cy_, 101)
    ox = (hash2(cx_, cy_, 102) * 4).astype(int) + 1
    oy = (hash2(cx_, cy_, 103) * 4).astype(int) + 1
    lxp, lyp = X - cx_ * cell - ox, Y - cy_ * cell - oy
    plus = (np.abs(lxp) + np.abs(lyp)) == 1
    centre = (lxp == 0) & (lyp == 0)
    # flowers grow in patches, not evenly: gate them with a slow noise field
    patch = vnoise(cx_ * cell, cy_ * cell, 160, 106)
    rate = np.where(T == MEADOW_T, 0.16, np.where(T == GRASS_T, 0.075, 0.0)) * np.clip((patch - 0.56) * 4.0, 0.0, 1.0)
    has = fh < rate
    kind = (hash2(cx_, cy_, 104) * 3.999).astype(int)
    kind = np.where(hash2(cx_, cy_, 105) < 0.06, 3, np.minimum(kind, 2))
    petal = np.array(FLOWERS, np.uint8)[kind]
    img[has & plus] = petal[has & plus]
    img[has & centre] = (220, 190, 110)
    return img[M:-M, M:-M], T[M:-M, M:-M]


def paint_ground():
    os.makedirs(OUT, exist_ok=True)
    full = np.zeros((H, W, 3), np.uint8)
    types = np.zeros((H, W), np.int8)
    for y0 in range(0, H, CHUNK):
        for x0 in range(0, W, CHUNK):
            w, h = min(CHUNK, W - x0), min(CHUNK, H - y0)
            img, T = paint_chunk(x0, y0, w, h)
            full[y0:y0 + h, x0:x0 + w] = img
            types[y0:y0 + h, x0:x0 + w] = T
            Image.fromarray(img, "RGB").save(os.path.join(OUT, f"ground_{x0 // CHUNK}_{y0 // CHUNK}.png"), optimize=True)
    return full, types


# ---------------------------------------------------------------------------
# props: drawn on their own layers, origin at the base (where they meet the ground)
# ---------------------------------------------------------------------------
LIGHT = np.array([-0.55, -0.6, 0.58])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
LEAF = [(14, 24, 20), (22, 38, 28), (32, 54, 36), (46, 72, 46), (64, 92, 56), (88, 114, 68)]
LEAF_OLIVE = [(20, 24, 16), (34, 42, 24), (52, 60, 32), (72, 80, 40), (96, 102, 52), (126, 124, 66)]
PINE = [(10, 20, 20), (16, 32, 30), (24, 46, 40), (34, 62, 50), (48, 80, 60), (66, 98, 70)]
BARK = [(26, 18, 14), (46, 32, 24), (64, 46, 32), (84, 62, 42), (106, 80, 56)]
ROCK = [(30, 30, 34), (58, 58, 62), (82, 82, 86), (108, 106, 108), (136, 132, 130), (164, 158, 150)]
MOSS = [(30, 46, 30), (46, 66, 40), (66, 88, 50)]
THATCH = [(54, 40, 24), (88, 68, 38), (120, 96, 54), (148, 122, 72), (176, 150, 96)]
SLATE = [(24, 28, 36), (40, 46, 58), (56, 64, 78), (74, 82, 98), (96, 104, 118)]
TILE = [(46, 22, 20), (82, 40, 34), (110, 56, 46), (134, 74, 58), (160, 98, 76)]
PLASTER = [(70, 64, 56), (140, 130, 114), (178, 168, 150), (204, 196, 178), (226, 220, 204)]
BEAM = [(24, 16, 12), (44, 30, 22), (62, 44, 30), (80, 58, 40)]
LOGS = [(36, 24, 16), (66, 44, 28), (92, 64, 40), (118, 86, 56), (146, 112, 76)]
IRON = [(20, 20, 24), (40, 42, 48), (62, 64, 72), (90, 92, 100)]
CLOTH_R = [(52, 20, 20), (96, 36, 34), (128, 50, 46), (152, 68, 60), (184, 98, 86)]
CLOTH_W = [(90, 86, 80), (170, 164, 150), (206, 200, 186), (230, 224, 212), (246, 242, 234)]
GLOW = [(120, 84, 40), (197, 163, 106), (236, 206, 140), (252, 236, 190)]
SHADOW_A = (8, 10, 12, 90)


def tone(nx, ny, bias=0.0):
    nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
    return float(np.dot(LIGHT, [nx, ny, nz])) * 0.5 + 0.5 + bias


def pick(colors, v, x, y):
    t = min(max(v, 0.0), 0.9999) * (len(colors) - 1)
    i = int(t)
    return colors[min(len(colors) - 1, i + (1 if t - i > BAYER[y % 4][x % 4] else 0))]


def sphere_fn(colors, cx, cy, rx, ry, bias=0.0, tex=0.0, seed=0):
    def f(x, y):
        nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
        r = math.hypot(nx, ny)
        if r > 0.99:
            nx, ny = nx / r * 0.99, ny / r * 0.99
        v = tone(nx, ny, bias) + (float(hash2(x, y, seed)) - 0.5) * tex
        return pick(colors, v, x, y)
    return f


class Prop(Layer):
    def __init__(self, w, h, ox=None, oy=None):
        super().__init__(w, h)
        self.ox = w // 2 if ox is None else ox
        self.oy = h - 2 if oy is None else oy

    def shadow(self, rx, ry, dx=0, dy=0):
        m = self.mask_ellipse(self.ox + dx, self.oy + dy, rx, ry)
        self.a[m & (self.a[:, :, 3] == 0)] = SHADOW_A

    def solid(self):
        return self.a[:, :, 3] == 255

    def outline_solid(self, color=OUTLINE):
        """Outline only around opaque pixels, leaving the soft shadow alone."""
        f = self.solid()
        pad = np.pad(f, 1)
        grow = np.zeros_like(f)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            grow |= pad[1 + dy:1 + dy + self.h, 1 + dx:1 + dx + self.w]
        edge = grow & ~f
        self.a[edge] = (*color, 255)


def canopy(L, blobs, colors, seed, lit_bias=0.0):
    """Blobs are (cx, cy, r); lower blobs sit in front. Leaves are clumped and dithered."""
    order = sorted(blobs, key=lambda b: b[1])
    owner = np.full((L.h, L.w), -1)
    for i, (cx, cy, r) in enumerate(order):
        owner[L.mask_ellipse(cx, cy, r, r * 0.9)] = i
    cxs = [b[0] for b in blobs]
    ccx = sum(cxs) / len(cxs)
    top = min(b[1] - b[2] for b in blobs)
    bottom = max(b[1] + b[2] for b in blobs)
    for y, x in zip(*np.nonzero(owner >= 0)):
        cx, cy, r = order[owner[y, x]]
        nx, ny = (x + 0.5 - cx) / r, (y + 0.5 - cy) / (r * 0.9)
        rr = math.hypot(nx, ny)
        if rr > 0.99:
            nx, ny = nx / rr * 0.99, ny / rr * 0.99
        v = tone(nx, ny, lit_bias) * 0.75 + 0.25 * (1 - (y - top) / max(1, bottom - top))
        clump = float(vnoise(np.float64(x), np.float64(y), 3.0, seed))
        v += (clump - 0.5) * 0.45
        if rr > 0.86:  # each blob's rim sits in the shadow of the one above
            v -= 0.18
        L.a[y, x] = (*pick(colors, v, x, y), 255)


def oak(seed, colors=LEAF, w=96, h=116):
    rng = random.Random(seed)
    L = Prop(w, h)
    cx = w / 2
    L.shadow(30, 9, 2, -1)
    # trunk with root flare
    trunk = L.mask_poly([(cx - 6, h - 46), (cx + 5, h - 46), (cx + 7, h - 8), (cx + 12, h - 3), (cx - 12, h - 3), (cx - 8, h - 8)])
    L.fill(trunk, lambda x, y: pick(BARK, 0.35 + (cx - x) / 14 + (float(hash2(x, y // 3, seed)) - 0.5) * 0.4, x, y))
    for bx, by, r in ((cx - 10, h - 52, 11), (cx + 10, h - 54, 10)):  # boughs
        m = L.mask_ellipse(bx, by, r * 0.35, r)
        L.fill(m, lambda x, y: pick(BARK, 0.4, x, y))
    blobs = [(cx, h - 74, 28)]
    for _ in range(8):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(10, 22)
        blobs.append((cx + math.cos(a) * d * 1.1, h - 76 + math.sin(a) * d * 0.75, rng.uniform(12, 18)))
    blobs += [(cx - 20, h - 58, 15), (cx + 18, h - 57, 14), (cx, h - 54, 16)]
    canopy(L, blobs, colors, seed)
    L.outline_solid()
    return L


def pine(seed, w=64, h=120):
    rng = random.Random(seed)
    L = Prop(w, h)
    cx = w / 2
    L.shadow(20, 7, 2, -1)
    trunk = L.mask_poly([(cx - 3, h - 22), (cx + 3, h - 22), (cx + 4, h - 3), (cx - 4, h - 3)])
    L.fill(trunk, lambda x, y: pick(BARK, 0.3 + (cx - x) / 8, x, y))
    tiers = 5
    for i in range(tiers):  # top tier last so it sits in front of the lower ones' tips
        k = tiers - 1 - i
        top = 6 + k * 17
        bot = top + 34
        half = 9 + k * 4.6 + rng.uniform(-1, 1)
        pts = [(cx, top)]
        n = 7
        for j in range(n + 1):
            t = j / n
            x = cx - half + 2 * half * t
            pts.append((x, bot - (3 if j % 2 else 0) - abs(t - 0.5) * 6))
        m = L.mask_poly(pts)

        def f(x, y, top=top, bot=bot, half=half):
            nx = (x + 0.5 - cx) / (half + 1)
            v = 0.62 - nx * 0.45 - (y - top) / (bot - top) * 0.28 + (float(hash2(x // 2, y, seed + k)) - 0.5) * 0.3
            return pick(PINE, v, x, y)
        L.fill(m, f)
    L.outline_solid()
    return L


def bush(seed, berries=False):
    rng = random.Random(seed)
    L = Prop(40, 30)
    L.shadow(16, 5)
    blobs = [(20, 18, 11), (12, 20, 8), (28, 20, 8), (16, 13, 8), (25, 13, 7)]
    blobs = [(x + rng.uniform(-1, 1), y + rng.uniform(-1, 1), r) for x, y, r in blobs]
    canopy(L, blobs, LEAF, seed, 0.05)
    if berries:
        for _ in range(9):
            x, y = rng.randrange(8, 32), rng.randrange(9, 26)
            if L.a[y, x, 3] == 255:
                L.put(x, y, CLOTH_R[3])
                L.put(x - 1, y + 1, CLOTH_R[1]) if L.a[y + 1, x - 1, 3] == 255 else None
    L.outline_solid()
    return L


def rock(seed, w=44, h=32, big=True):
    rng = random.Random(seed)
    L = Prop(w, h)
    L.shadow(w * 0.42, 5)
    cx, base = w / 2, h - 3
    pts = []
    n = 9
    for i in range(n):
        a = math.pi + i / (n - 1) * math.pi
        r = rng.uniform(0.8, 1.0)
        pts.append((cx + math.cos(a) * (w * 0.44) * r, base + math.sin(a) * (h * 0.78) * r))
    m = L.mask_poly(pts + [(cx + w * 0.44, base), (cx - w * 0.44, base)])
    facets = [(rng.uniform(4, w - 4), rng.uniform(4, h - 4)) for _ in range(5)]

    def f(x, y):
        k = min(range(len(facets)), key=lambda i: (x - facets[i][0]) ** 2 + (y - facets[i][1]) ** 2)
        v = 0.65 - (x - cx) / w * 0.6 - (y - base + h * 0.6) / h * 0.4 + (k % 3 - 1) * 0.1
        return pick(ROCK, v, x, y)
    L.fill(m, f)
    for y in range(h):  # moss on the upper faces
        for x in range(w):
            if L.a[y, x, 3] == 255 and (y == 0 or L.a[y - 1, x, 3] < 255) and hash2(x, 0, seed) > 0.35:
                for dy in range(int(1 + hash2(x, 1, seed) * 3)):
                    if y + dy < h and L.a[y + dy, x, 3] == 255:
                        L.a[y + dy, x] = (*MOSS[min(2, dy)], 255)
    L.outline_solid()
    return L


def stump(seed):
    L = Prop(28, 22)
    L.shadow(12, 4)
    m = L.mask_poly([(6, 8), (22, 8), (24, 19), (4, 19)])
    L.fill(m, lambda x, y: pick(BARK, 0.3 + (14 - x) / 20, x, y))
    top = L.mask_ellipse(14, 8, 8.5, 3.5)
    L.fill(top, lambda x, y: pick(LOGS, 0.75 - math.hypot(x - 14, (y - 8) * 2) / 18 + (0.2 if int(math.hypot(x - 14, (y - 8) * 2)) % 3 == 0 else 0), x, y))
    L.outline_solid()
    return L


def tuft(seed):
    rng = random.Random(seed)
    L = Prop(18, 14)
    for _ in range(9):
        x = rng.uniform(3, 15)
        hgt = rng.uniform(5, 11)
        lean = rng.uniform(-3, 3)
        for i in range(int(hgt)):
            t = i / hgt
            L.put(x + lean * t * t, 12 - i, GRASS[2 + int(t * 3)] if t < 0.99 else GRASS[5])
    return L


def reeds(seed):
    rng = random.Random(seed)
    L = Prop(18, 28)
    for _ in range(6):
        x = rng.uniform(4, 14)
        hgt = rng.uniform(14, 24)
        for i in range(int(hgt)):
            L.put(x + (i / hgt) * rng.uniform(-1, 1), 26 - i, (70, 86, 52) if i % 3 else (52, 66, 40))
        L.put(x, 26 - hgt, (96, 70, 40))
        L.put(x, 27 - hgt, (96, 70, 40))
    return L


def log_pile(depleted=False):
    L = Prop(44, 28)
    L.shadow(19, 5)
    if depleted:
        for (x0, y0, x1, y1) in ((10, 22, 22, 20), (24, 23, 34, 24), (16, 25, 26, 24)):
            for i in range(12):
                t = i / 11
                L.put(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, LOGS[2])
        L.outline_solid()
        return L
    for (cx, cy) in ((12, 20), (22, 20), (32, 20), (17, 12), (27, 12)):
        body = L.mask_poly([(cx - 4, cy - 4), (cx + 4, cy - 4), (cx + 4, cy + 4), (cx - 4, cy + 4)])
        end = L.mask_ellipse(cx, cy, 4.6, 4.6)
        L.fill(end | body, lambda x, y, cx=cx, cy=cy: pick(LOGS, 0.85 - math.hypot(x - cx, y - cy) / 7 + (0.18 if int(math.hypot(x - cx, y - cy)) == 2 else 0), x, y))
    L.outline_solid()
    return L


def herb(depleted=False):
    L = Prop(24, 24)
    L.shadow(9, 3)
    rng = random.Random(4)
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.42
        ln = 6 if depleted else rng.uniform(8, 12)
        for k in range(int(ln)):
            x = 12 + math.cos(a) * k * 0.9
            y = 21 + math.sin(a) * k
            L.put(x, y, (60, 92, 54) if not depleted else (84, 74, 50))
            if not depleted and k > 3 and k % 2:
                L.put(x + 1, y, (88, 126, 70))
                L.put(x - 1, y, (46, 74, 46))
        if not depleted:
            fx, fy = 12 + math.cos(a) * ln * 0.9, 21 + math.sin(a) * ln
            L.put(fx, fy, (232, 226, 214))
            L.put(fx + 1, fy, (200, 210, 230))
            L.put(fx, fy - 1, (220, 226, 240))
    L.outline_solid((22, 30, 22))
    return L


def fence_h():
    L = Prop(32, 24, 16, 21)
    for py in (8, 14):
        for x in range(0, 32):
            L.put(x, py, WOODP[3])
            L.put(x, py + 1, WOODP[2])
            L.put(x, py + 2, WOODP[1])
    for px in (2, 29):
        for y in range(4, 22):
            for dx in (0, 1, 2):
                L.put(px + dx - 1, y, WOODP[3 if dx == 0 else 2 if dx == 1 else 1])
        L.put(px - 1, 3, WOODP[4])
        L.put(px, 3, WOODP[4])
    L.outline_solid()
    return L


def fence_v():
    L = Prop(12, 40, 6, 37)
    for y in range(2, 38):
        L.put(4, y, WOODP[3])
        L.put(5, y, WOODP[2])
        L.put(7, y, WOODP[2])
    for py in (6, 22):
        for y in range(py, py + 14):
            for dx in (3, 4, 5, 6, 7):
                L.put(dx, y, WOODP[3 if dx < 5 else 2])
    L.outline_solid()
    return L


def well():
    L = Prop(60, 72, 30, 66)
    L.shadow(26, 7)
    cx = 30
    ring = L.mask_poly([(cx - 20, 44), (cx + 20, 44), (cx + 20, 64), (cx - 20, 64)]) | L.mask_ellipse(cx, 64, 20, 5)
    L.fill(ring, lambda x, y: pick(ROCK, 0.55 - (x - cx) / 40 + (0.22 if (y // 5 + (x + (y // 5) * 4) // 8) % 2 else 0) - (0.4 if y % 5 == 0 else 0), x, y))
    top = L.mask_ellipse(cx, 44, 20, 6)
    L.fill(top, lambda x, y: pick(ROCK, 0.85, x, y))
    inner = L.mask_ellipse(cx, 44, 15, 4)
    L.fill(inner, lambda x, y: WATER[0] if y > 42 else (10, 14, 18))
    for px in (cx - 17, cx + 15):  # posts
        for y in range(14, 46):
            L.put(px, y, BEAM[3])
            L.put(px + 1, y, BEAM[2])
            L.put(px + 2, y, BEAM[1])
    roof = L.mask_poly([(cx, 2), (cx + 26, 18), (cx + 22, 20), (cx - 22, 20), (cx - 26, 18)])
    L.fill(roof, lambda x, y: pick(THATCH, 0.8 - (y - 2) / 30 + (0.15 if (x + y // 2) % 4 == 0 else 0) - (x - cx) / 80, x, y))
    for x in range(cx - 14, cx + 15):  # windlass and rope
        L.put(x, 24, WOODP[2])
    for y in range(25, 36):
        L.put(cx + 2, y, (150, 130, 96))
    bucket = L.mask_poly([(cx - 1, 36), (cx + 6, 36), (cx + 5, 42), (cx, 42)])
    L.fill(bucket, lambda x, y: pick(WOODP, 0.6 - (x - cx) / 10, x, y))
    L.outline_solid()
    return L


def stall(cloth):
    L = Prop(76, 68, 38, 64)
    L.shadow(32, 6)
    counter = L.mask_poly([(6, 40), (70, 40), (70, 62), (6, 62)])
    L.fill(counter, lambda x, y: pick(WOODP, 0.65 - (y - 40) / 40 + (0.12 if x % 8 == 0 else 0) - (0.3 if y == 41 else 0), x, y))
    for px in (8, 66):
        for y in range(10, 62):
            L.put(px, y, BEAM[3])
            L.put(px + 1, y, BEAM[2])
    awn = L.mask_poly([(2, 6), (74, 6), (76, 22), (0, 22)])
    L.fill(awn, lambda x, y: pick(cloth if (x // 9) % 2 == 0 else CLOTH_W, 0.75 - (y - 6) / 30, x, y))
    for x in range(0, 76):  # scalloped hem
        if (x // 4) % 2 == 0:
            c = cloth[1] if (x // 9) % 2 == 0 else CLOTH_W[1]
            L.put(x, 22, c)
            L.put(x, 23, c)
    rng = random.Random(len(cloth))
    for i in range(7):  # goods: apples, loaves, jars
        gx = 12 + i * 8
        kind = rng.randrange(3)
        col = [(150, 52, 44), (176, 132, 74), (110, 130, 150)][kind]
        m = L.mask_ellipse(gx, 37, 3.4, 3)
        L.fill(m, lambda x, y, col=col: tuple(min(255, int(c * (1.25 if x < gx else 0.9))) for c in col))
    L.outline_solid()
    return L


def signpost():
    L = Prop(32, 46, 16, 43)
    L.shadow(9, 3)
    for y in range(10, 44):
        L.put(15, y, WOODP[3])
        L.put(16, y, WOODP[2])
    for (x0, y0, x1, dirn) in ((3, 8, 28, 1), (4, 19, 27, -1)):
        m = L.mask_poly([(x0, y0), (x1 - 3 * (dirn > 0), y0), (x1 + 2 * (dirn > 0), y0 + 4), (x1 - 3 * (dirn > 0), y0 + 8), (x0 - 3 * (dirn < 0), y0 + 8), (x0 - 5 * (dirn < 0), y0 + 4) if dirn < 0 else (x0, y0 + 8)])
        L.fill(m, lambda x, y, y0=y0: pick(WOODP, 0.75 - (y - y0) / 14, x, y))
        for x in range(x0 + 4, x1 - 4, 3):
            L.put(x, y0 + 4, WOODP[0])
    L.outline_solid()
    return L


def lamp():
    L = Prop(20, 60, 10, 57)
    L.shadow(6, 2)
    for y in range(16, 58):
        L.put(9, y, IRON[2])
        L.put(10, y, IRON[1])
    for x in range(7, 14):
        L.put(x, 57, IRON[1])
    lantern = L.mask_poly([(5, 4), (15, 4), (14, 16), (6, 16)])
    L.fill(lantern, lambda x, y: GLOW[2] if 7 <= x <= 13 and 6 <= y <= 14 else IRON[1])
    for x in range(4, 17):
        L.put(x, 3, IRON[2])
    L.put(10, 1, IRON[2])
    L.put(10, 2, IRON[2])
    for y in range(6, 15):
        L.put(10, y, IRON[1])
    L.put(8, 8, GLOW[3])
    L.outline_solid()
    return L


def barrel():
    L = Prop(22, 26)
    L.shadow(9, 3)
    m = L.mask_ellipse(11, 13, 9, 11) & L.mask_poly([(0, 3), (22, 3), (22, 24), (0, 24)])
    L.fill(m, lambda x, y: (IRON[1] if y in (7, 18) else pick(WOODP, 0.7 - (x - 11) / 14 + (0.15 if x % 4 == 0 else 0), x, y)))
    top = L.mask_ellipse(11, 4, 8, 2.5)
    L.fill(top, lambda x, y: pick(WOODP, 0.85, x, y))
    L.outline_solid()
    return L


def crate():
    L = Prop(24, 24)
    L.shadow(10, 3)
    m = L.mask_poly([(2, 4), (22, 4), (22, 22), (2, 22)])
    L.fill(m, lambda x, y: WOODP[1] if x in (2, 3, 20, 21) or y in (4, 5, 20, 21) or abs((x - 2) - (y - 4)) < 1.5 else pick(WOODP, 0.7 - (x - 12) / 30, x, y))
    L.outline_solid()
    return L


def haystack():
    L = Prop(48, 38)
    L.shadow(21, 5)
    m = L.mask_ellipse(24, 26, 21, 14) & L.mask_poly([(0, 0), (48, 0), (48, 35), (0, 35)])
    L.fill(m, lambda x, y: pick(WHEAT, 0.8 - (x - 24) / 50 - (y - 12) / 50 + (float(hash2(x, y // 2, 2)) - 0.5) * 0.5, x, y))
    L.outline_solid()
    return L


def cart():
    L = Prop(64, 44, 32, 40)
    L.shadow(28, 5)
    bed = L.mask_poly([(4, 14), (58, 14), (56, 28), (6, 28)])
    L.fill(bed, lambda x, y: pick(WOODP, 0.7 - (y - 14) / 30 + (0.15 if y % 5 == 0 else 0), x, y))
    load = L.mask_ellipse(30, 14, 22, 8) & L.mask_poly([(0, 0), (64, 0), (64, 15), (0, 15)])
    L.fill(load, lambda x, y: pick(WHEAT, 0.75 - (x - 30) / 60, x, y))
    for wx in (16, 46):
        wheel = L.mask_ellipse(wx, 32, 8, 8)
        L.fill(wheel, lambda x, y, wx=wx: WOODP[1] if math.hypot(x - wx, y - 32) > 6 or abs(x - wx) < 1 or abs(y - 32) < 1 else (0, 0, 0, 0))
    for x in range(58, 64):
        L.put(x, 22, WOODP[2])
    L.outline_solid()
    return L


def pillar(broken_at):
    L = Prop(28, 64, 14, 60)
    L.shadow(12, 4)
    top = 60 - broken_at
    m = L.mask_poly([(6, top), (22, top + 3), (22, 58), (6, 58)])
    L.fill(m, lambda x, y: pick(ROCK, 0.7 - (x - 14) / 18 + (0.15 if x in (10, 14, 18) else 0) - (0.25 if y % 13 == 0 else 0), x, y))
    base = L.mask_poly([(3, 54), (25, 54), (25, 60), (3, 60)])
    L.fill(base, lambda x, y: pick(ROCK, 0.6 - (x - 14) / 26, x, y))
    for x in range(6, 23):  # moss at the break
        for dy in range(int(hash2(x, 3, broken_at) * 4)):
            L.put(x, top + dy + (x - 6) * 3 / 16, MOSS[1])
    L.outline_solid()
    return L


def ruin_wall():
    L = Prop(76, 50, 38, 46)
    L.shadow(34, 5)
    rng = random.Random(9)
    tops = [rng.uniform(4, 24) for _ in range(10)]
    for x in range(4, 72):
        t = tops[min(9, (x - 4) // 7)]
        for y in range(int(t), 46):
            row = y // 7
            col = (x + (row % 2) * 6) // 12
            mortar = y % 7 == 0 or (x + (row % 2) * 6) % 12 == 0
            v = 0.45 + float(hash2(col, row, 3)) * 0.35 - (x - 38) / 140
            L.a[y, x] = (*((ROCK[0]) if mortar else pick(ROCK, v, x, y)), 255)
        for dy in range(3):
            if hash2(x, dy, 8) > 0.4:
                L.a[int(t) + dy, x] = (*MOSS[2 - dy], 255)
    L.outline_solid()
    return L


def den():
    L = Prop(128, 84, 64, 80)
    L.shadow(58, 8)
    rng = random.Random(21)
    blobs = []
    for i in range(9):
        blobs.append((rng.uniform(14, 114), rng.uniform(34, 66), rng.uniform(16, 26)))
    for cx, cy, r in sorted(blobs, key=lambda b: b[1]):
        m = L.mask_ellipse(cx, cy, r, r * 0.8) & L.mask_poly([(0, 0), (128, 0), (128, 80), (0, 80)])
        L.fill(m, sphere_fn(ROCK, cx, cy, r, r * 0.8, -0.05, 0.25, int(cx)))
    mouth = L.mask_ellipse(64, 68, 18, 15) & L.mask_poly([(0, 0), (128, 0), (128, 80), (0, 80)])
    L.fill(mouth, lambda x, y: (8, 8, 10) if math.hypot(x - 64, (y - 68) * 1.2) < 14 else (22, 22, 26))
    for bx in (50, 58, 72, 78):  # bones by the entrance
        L.put(bx, 78, (214, 206, 186))
        L.put(bx + 1, 78, (214, 206, 186))
        L.put(bx + 2, 77, (180, 172, 150))
    L.outline_solid()
    return L


def house(w, h, wall_top, roof, walls, door_x, windows, chimney=None, extras=(), seed=1):
    """A cottage seen from the front and above: walls, door, lit windows, roof."""
    L = Prop(w, h, w // 2, h - 3)
    base = h - 4
    m = 10
    L.shadow(w * 0.48, 9, 0, -2)
    wall = L.mask_poly([(m, wall_top), (w - m, wall_top), (w - m, base), (m, base)])

    def wall_px(x, y):
        lx = x - m
        if walls == "plaster":
            beam = lx % 30 < 3 or x >= w - m - 3 or y < wall_top + 3 or abs(y - (wall_top + base) / 2) < 1.5
            brace = (lx % 30) > 3 and abs(((lx % 30) - 3) - (y - wall_top - 3) * 0.9) < 1.5 and y < (wall_top + base) / 2
            if beam or brace:
                return pick(BEAM, 0.55 - (x - w / 2) / w * 0.5, x, y)
            return pick(PLASTER, 0.62 - (x - w / 2) / w * 0.4 + (float(hash2(x // 2, y // 2, seed)) - 0.5) * 0.25, x, y)
        if walls == "logs":
            row = (y - wall_top) // 7
            ly = (y - wall_top) % 7
            v = 0.75 - abs(ly - 3) / 6 - (x - w / 2) / w * 0.4 + (float(hash2(row, x // 9, seed)) - 0.5) * 0.15
            return LOGS[0] if ly == 6 else pick(LOGS, v, x, y)
        if walls == "stone":
            row = (y - wall_top) // 8
            col = (x + (row % 2) * 7) // 14
            mortar = (y - wall_top) % 8 == 0 or (x + (row % 2) * 7) % 14 == 0
            return ROCK[0] if mortar else pick(ROCK, 0.45 + float(hash2(col, row, seed)) * 0.4 - (x - w / 2) / w * 0.4, x, y)
        # planks
        return WOODP[0] if lx % 8 == 0 else pick(WOODP, 0.6 - (x - w / 2) / w * 0.4 + (float(hash2(lx // 8, y // 4, seed)) - 0.5) * 0.2, x, y)
    L.fill(wall, wall_px)
    found = L.mask_poly([(m - 2, base - 6), (w - m + 2, base - 6), (w - m + 2, base + 1), (m - 2, base + 1)])
    L.fill(found, lambda x, y: ROCK[0] if (x // 9 + (y > base - 3)) % 2 == 0 and x % 9 == 0 else pick(ROCK, 0.5 - (x - w / 2) / w * 0.5, x, y))
    # windows: shutters, a warm glow behind a cross mullion, a flower box
    for wx, wy in windows:
        for y in range(wy, wy + 14):
            for x in range(wx, wx + 14):
                edge = x in (wx, wx + 13) or y in (wy, wy + 13)
                mull = x in (wx + 6, wx + 7) or y in (wy + 6, wy + 7)
                L.put(x, y, BEAM[1] if edge else BEAM[2] if mull else GLOW[1] if y > wy + 7 else GLOW[2])
        for y in range(wy, wy + 14):
            for sx in (wx - 4, wx + 14):
                for x in range(sx, sx + 4):
                    L.put(x, y, pick(WOODP if walls != "logs" else BEAM, 0.55 - (y - wy) / 30, x, y))
        for x in range(wx - 2, wx + 16):
            L.put(x, wy + 14, WOODP[1])
            L.put(x, wy + 15, WOODP[2])
            if x % 3 == 0:
                L.put(x, wy + 13, [CLOTH_R[3], (220, 210, 196), (150, 128, 180)][x % 3 if False else (x // 3) % 3])
    # door with a stone step
    dw, dh = 18, 28
    for y in range(base - dh, base):
        for x in range(door_x, door_x + dw):
            frame = x in (door_x, door_x + dw - 1) or y == base - dh
            arch = y < base - dh + 3 and (x < door_x + 3 or x > door_x + dw - 4)
            if arch:
                continue
            L.put(x, y, BEAM[0] if frame else pick(WOODP, 0.5 - (x - door_x) / 40 + (0.2 if (x - door_x) % 5 == 0 else 0), x, y))
    L.put(door_x + dw - 5, base - dh // 2, IRON[3])
    L.put(door_x + dw - 5, base - dh // 2 + 1, IRON[1])
    for x in range(door_x - 3, door_x + dw + 3):
        L.put(x, base, ROCK[3])
        L.put(x, base + 1, ROCK[2])
    # roof
    eave = wall_top + 6
    ov = 8
    ridge = 6
    pts = [(m - ov, eave), (m + 16, ridge), (w - m - 16, ridge), (w - m + ov, eave)]
    rm = L.mask_poly(pts + [(w - m + ov, eave + 4), (m - ov, eave + 4)])

    def roof_px(x, y):
        t = (y - ridge) / max(1, eave - ridge)
        if roof is THATCH:
            row = int((y - ridge) / 5)
            jag = (x + row * 3) % 6 < 2
            v = 0.82 - t * 0.45 - (x - w / 2) / w * 0.35 + (0.12 if jag else 0) + (float(hash2(x // 2, y, seed)) - 0.5) * 0.25
            if (y - ridge) % 5 == 4 and not jag:
                v -= 0.3
        else:
            row = (y - ridge) // 6
            col = (x + (row % 2) * 6) // 12
            v = 0.8 - t * 0.4 - (x - w / 2) / w * 0.35 + (float(hash2(col, row, seed)) - 0.5) * 0.2
            if (y - ridge) % 6 == 5 or (x + (row % 2) * 6) % 12 == 0:
                v -= 0.35
        if y >= eave + 1:
            v -= 0.4
        return pick(roof, v, x, y)
    L.fill(rm, roof_px)
    for x in range(m + 16, w - m - 16):  # ridge cap
        L.put(x, ridge, roof[1])
        L.put(x, ridge + 1, roof[3])
    if chimney:
        cxm = chimney
        cm = L.mask_poly([(cxm, 0), (cxm + 12, 0), (cxm + 12, ridge + 14), (cxm, ridge + 14)])
        L.fill(cm, lambda x, y: ROCK[0] if y % 5 == 0 or (x + (y // 5) * 3) % 6 == 0 else pick(ROCK, 0.6 - (x - cxm) / 16, x, y))
        for x in range(cxm - 1, cxm + 13):
            L.put(x, 0, ROCK[1])
    for e in extras:
        e(L, base)
    L.outline_solid()
    return L


def antlers(x0, y0):
    def draw(L, base):
        for side in (-1, 1):
            for i in range(10):
                L.put(x0 + side * i, y0 - i // 2, (214, 202, 176))
            for i in range(4):
                L.put(x0 + side * 4, y0 - 2 - i, (214, 202, 176))
                L.put(x0 + side * 8, y0 - 4 - i, (214, 202, 176))
        L.put(x0, y0 + 1, (110, 80, 56))
    return draw


def pelt(x0, y0):
    def draw(L, base):
        m = L.mask_poly([(x0, y0), (x0 + 14, y0), (x0 + 16, y0 + 18), (x0 + 7, y0 + 22), (x0 - 2, y0 + 18)])
        L.fill(m, lambda x, y: pick([(48, 36, 28), (84, 64, 46), (112, 88, 62), (138, 112, 82)], 0.7 - (y - y0) / 40 + (float(hash2(x, y, 3)) - 0.5) * 0.3, x, y))
    return draw


def banner(x0, y0):
    def draw(L, base):
        m = L.mask_poly([(x0, y0), (x0 + 14, y0), (x0 + 14, y0 + 30), (x0 + 7, y0 + 25), (x0, y0 + 30)])
        L.fill(m, lambda x, y: pick(CLOTH_R, 0.7 - (x - x0) / 30 - (y - y0) / 80, x, y))
        for (dx, dy) in ((7, 8), (6, 9), (8, 9), (7, 10), (7, 12), (5, 11), (9, 11)):
            L.put(x0 + dx, y0 + dy, GLOW[1])
        for x in range(x0 - 2, x0 + 17):
            L.put(x, y0 - 1, IRON[2])
    return draw


def flowerbed(x0, x1):
    def draw(L, base):
        for x in range(x0, x1):
            for y in (base - 2, base - 1):
                L.put(x, y, LEAF[3] if (x + y) % 3 else LEAF[2])
            if x % 3 == 0:
                L.put(x, base - 3, [CLOTH_R[3], (226, 220, 206), (150, 128, 180)][(x // 3) % 3])
    return draw


def tent(seed):
    L = Prop(84, 72, 42, 68)
    L.shadow(38, 8)
    hide = [(46, 30, 20), (84, 58, 36), (112, 80, 50), (138, 104, 68)]
    body = L.mask_poly([(6, 68), (40, 10), (46, 10), (78, 68)])
    L.fill(body, lambda x, y: hide[0] if (x + y // 2) % 17 == 0 else pick(hide, 0.7 - (x - 42) / 70 + (float(hash2(x // 6, y // 6, seed)) - 0.5) * 0.35, x, y))
    door = L.mask_poly([(32, 68), (43, 34), (54, 68)])
    L.fill(door, lambda x, y: (14, 10, 10) if x < 46 else (30, 22, 18))
    for dx, dy in ((-5, -8), (5, -9), (0, -10)):
        for k in range(9):
            L.put(43 + dx * k / 9, 11 + dy * k / 9, BARK[3])
    for x in range(14, 30):
        L.put(x, 46 + (x % 3), (122, 40, 34))
    L.outline_solid()
    return L


def campfire():
    L = Prop(36, 40, 18, 34)
    L.shadow(15, 5)
    for k in range(8):
        a = k * math.tau / 8
        m = L.mask_ellipse(18 + math.cos(a) * 12, 33 + math.sin(a) * 4, 4, 3)
        L.fill(m, lambda x, y: pick(ROCK, 0.55 - (x - 18) / 40, x, y))
    for x in range(9, 28):
        L.put(x, 31, BARK[3])
        L.put(x, 32, BARK[1])
    for y in range(12, 31):
        half = (y - 12) * 0.42 if y < 26 else (31 - y) * 1.2
        for x in range(int(18 - half), int(18 + half) + 1):
            d = abs(x - 18) / max(1.0, half)
            L.put(x, y, (252, 220, 120) if d < 0.3 and y > 20 else (240, 150, 60) if d < 0.65 else (178, 70, 40))
    L.outline_solid()
    return L


def totem():
    L = Prop(32, 76, 16, 72)
    L.shadow(12, 4)
    post = L.mask_poly([(11, 14), (21, 14), (22, 72), (10, 72)])
    L.fill(post, lambda x, y: pick(BARK, 0.6 - (x - 16) / 14, x, y))
    skull = L.mask_ellipse(16, 14, 8, 8)
    L.fill(skull, lambda x, y: (214, 206, 186) if x < 17 else (170, 160, 140))
    for x, y in ((13, 13), (19, 13), (16, 17)):
        L.put(x, y, (20, 14, 12))
        L.put(x, y + 1, (20, 14, 12))
    for x in range(5, 28):
        L.put(x, 30 + abs(x - 16) // 4, BARK[2])
    for x in (7, 9, 23, 25):
        for y in range(33, 42):
            L.put(x, y, CLOTH_R[2] if y % 3 else CLOTH_R[3])
    L.outline_solid()
    return L


def spikes():
    L = Prop(34, 44, 17, 40)
    L.shadow(16, 4)
    for x0, top in ((3, 8), (13, 3), (23, 10)):
        m = L.mask_poly([(x0, 40), (x0, top + 9), (x0 + 4, top), (x0 + 8, top + 9), (x0 + 8, 40)])
        L.fill(m, lambda x, y, x0=x0: pick(LOGS, 0.7 - (x - x0) / 12, x, y))
    for x in range(2, 32):
        L.put(x, 28, BARK[0])
        L.put(x, 29, THATCH[2])
    L.outline_solid()
    return L


def anvil():
    L = Prop(40, 34, 20, 30)
    L.shadow(16, 4)
    stump_m = L.mask_poly([(13, 18), (27, 18), (29, 30), (11, 30)])
    L.fill(stump_m, lambda x, y: pick(LOGS, 0.6 - (x - 20) / 24, x, y))
    top = L.mask_poly([(4, 7), (32, 7), (36, 10), (30, 13), (26, 13), (25, 18), (15, 18), (14, 13), (10, 13)])
    L.fill(top, lambda x, y: IRON[3] if y < 9 else pick(IRON, 0.6 - (x - 20) / 40, x, y))
    L.outline_solid()
    return L


def furnace():
    L = Prop(64, 92, 32, 88)
    L.shadow(28, 7)
    body = L.mask_poly([(8, 88), (10, 40), (22, 30), (22, 6), (42, 6), (42, 30), (54, 40), (56, 88)])
    L.fill(body, lambda x, y: ROCK[0] if y % 8 == 0 or (x + (y // 8 % 2) * 6) % 13 == 0 else pick(ROCK, 0.55 - (x - 32) / 60, x, y))
    mouth = L.mask_ellipse(32, 70, 13, 15) & L.mask_poly([(0, 0), (64, 0), (64, 80), (0, 80)])
    L.fill(mouth, lambda x, y: (252, 220, 130) if math.hypot(x - 32, y - 76) < 6 else (238, 138, 52) if math.hypot(x - 32, y - 74) < 11 else (96, 30, 20))
    L.outline_solid()
    return L


def ore(kind, depleted=False):
    L = Prop(40, 34, 20, 30)
    L.shadow(16, 5)
    if depleted:
        for cx, cy, rx in ((13, 26, 8), (25, 27, 9), (19, 24, 7)):
            m = L.mask_ellipse(cx, cy, rx, rx * 0.55)
            L.fill(m, sphere_fn(ROCK, cx, cy, rx, rx * 0.55, -0.1, 0.25, cx))
    else:
        for cx, cy, r in ((14, 20, 11), (26, 22, 10), (20, 14, 9)):
            m = L.mask_ellipse(cx, cy, r, r * 0.85)
            L.fill(m, sphere_fn(ROCK, cx, cy, r, r * 0.85, 0.0, 0.3, cx + cy))
        vein = [(150, 74, 40), (214, 124, 70), (250, 190, 130)] if kind == "copper" else [(100, 116, 150), (168, 186, 220), (240, 246, 255)]
        for x, y in ((9, 19), (15, 11), (21, 20), (28, 18), (24, 27), (19, 15)):
            for dx, dy, c in ((0, 0, 1), (1, 0, 1), (1, -1, 2), (2, -1, 0), (0, 1, 0)):
                L.put(x + dx, y + dy, vein[c])
    L.outline_solid()
    return L


def chest(opened=False):
    L = Prop(36, 34, 18, 30)
    L.shadow(16, 5)
    box = L.mask_poly([(4, 16), (32, 16), (32, 30), (4, 30)])
    L.fill(box, lambda x, y: pick(WOODP, 0.65 - (x - 18) / 44 - (0.2 if y % 5 == 0 else 0), x, y))
    if opened:
        lid = L.mask_poly([(4, 16), (7, 4), (29, 4), (32, 16)])
        L.fill(lid, lambda x, y: pick(WOODP, 0.35, x, y))
        for x in range(7, 30):
            L.put(x, 17, (16, 10, 8))
            L.put(x, 18, (16, 10, 8))
    else:
        lid = L.mask_poly([(4, 16), (6, 9), (12, 6), (24, 6), (30, 9), (32, 16)])
        L.fill(lid, lambda x, y: pick(WOODP, 0.85 - (x - 18) / 36, x, y))
        for x, y in ((17, 16), (18, 16), (17, 17), (18, 17), (17, 18), (18, 18)):
            L.put(x, y, GLOW[2])
    for bx in (9, 26):
        for y in range(7, 30):
            if L.a[y, bx, 3] == 255:
                L.put(bx, y, IRON[3])
                L.put(bx + 1, y, IRON[1])
    for x in range(4, 32):
        L.put(x, 15 if not opened else 16, GLOW[1])
    L.outline_solid()
    return L


def cave():
    L = Prop(152, 108, 76, 102)
    L.shadow(70, 9)
    rng = random.Random(33)
    for cx, cy, r in sorted([(rng.uniform(22, 130), rng.uniform(30, 80), rng.uniform(20, 32)) for _ in range(13)], key=lambda b: b[1]):
        m = L.mask_ellipse(cx, cy, r, r * 0.82) & L.mask_poly([(0, 0), (152, 0), (152, 101), (0, 101)])
        L.fill(m, sphere_fn(ROCK, cx, cy, r, r * 0.82, -0.04, 0.3, int(cx)))
    mouth = L.mask_ellipse(76, 88, 22, 30) & L.mask_poly([(0, 0), (152, 0), (152, 101), (0, 101)])
    L.fill(mouth, lambda x, y: (6, 6, 8) if math.hypot(x - 76, (y - 92) * 0.8) < 17 else (20, 20, 24))
    for x in range(34, 120):
        if hash2(x, 1, 5) > 0.55:
            for k in range(int(hash2(x, 2, 5) * 9)):
                L.put(x, 24 + int(abs(x - 76) * 0.35) + k, MOSS[k % 3])
    L.outline_solid()
    return L


def ruined_hut(seed):
    L = Prop(118, 92, 59, 88)
    L.shadow(54, 8)
    rng = random.Random(seed)
    for x in range(10, 108):
        top = 40 + int(14 * math.sin(x / 9 + seed)) + int(rng.random() * 4)
        if 46 < x < 66:
            top = 80
        for y in range(top, 88):
            row = (y // 8)
            mortar = y % 8 == 0 or (x + (row % 2) * 7) % 15 == 0
            L.a[y, x] = (*(ROCK[0] if mortar else pick(ROCK, 0.42 + float(hash2((x + (row % 2) * 7) // 15, row, seed)) * 0.4 - (x - 59) / 220, x, y)), 255)
        if hash2(x, 3, seed) > 0.5:
            L.put(x, top, MOSS[2])
            L.put(x, top + 1, MOSS[1])
    for x0, y0, x1, y1 in ((12, 46, 56, 14), (38, 60, 92, 30), (100, 50, 78, 18)):  # fallen rafters
        for k in range(60):
            x, y = x0 + (x1 - x0) * k / 59, y0 + (y1 - y0) * k / 59
            for d in range(4):
                L.put(x, y + d, BEAM[3] if d == 0 else BEAM[1])
    L.outline_solid()
    return L


def fallen_log():
    L = Prop(66, 28, 33, 24)
    L.shadow(31, 4)
    body = L.mask_poly([(4, 10), (56, 8), (62, 16), (56, 24), (4, 23)])
    L.fill(body, lambda x, y: BARK[0] if (x // 2 + y * 3) % 13 == 0 else pick(BARK, 0.85 - (y - 8) / 18, x, y))
    end = L.mask_ellipse(57, 16, 5, 8)
    L.fill(end, lambda x, y: LOGS[4] if math.hypot(x - 57, (y - 16) * 0.6) % 3 < 1.5 else LOGS[2])
    for x in range(10, 50, 3):
        L.put(x, 9, MOSS[2])
        L.put(x + 1, 9, MOSS[1])
    L.outline_solid()
    return L


def mushrooms(seed):
    L = Prop(26, 20, 13, 18)
    for x, y, r in ((7, 13, 5), (17, 15, 4), (13, 8, 4)):
        for yy in range(y, y + 5):
            L.put(x, yy, PLASTER[3])
            L.put(x + 1, yy, PLASTER[1])
        m = L.mask_ellipse(x + 0.5, y, r, r * 0.6)
        L.fill(m, lambda px, py, x=x: CLOTH_R[4] if px < x else CLOTH_R[2])
        L.put(x - 1, y - 1, PLASTER[4])
    L.outline_solid()
    return L


def blooms(seed):
    L = Prop(30, 20, 15, 18)
    rng = random.Random(seed)
    petals = [(232, 226, 214), (176, 72, 64), (150, 128, 180), (197, 163, 106)][seed % 4]
    for _ in range(9):
        x, y = rng.randrange(3, 27), rng.randrange(4, 14)
        for yy in range(y, 18):
            L.put(x, yy, LEAF[3 if yy % 2 else 4])
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            L.put(x + dx, y + dy, petals)
        L.put(x, y, (240, 206, 110))
    return L


def bones():
    L = Prop(40, 22, 20, 18)
    bone, dark = (214, 206, 186), (150, 138, 116)
    for x0, y0, x1, y1 in ((4, 16, 20, 11), (14, 18, 32, 16), (24, 8, 34, 15)):
        for k in range(30):
            x, y = x0 + (x1 - x0) * k / 29, y0 + (y1 - y0) * k / 29
            L.put(x, y, bone)
            L.put(x, y + 1, dark)
    m = L.mask_ellipse(12, 8, 6, 5)
    L.fill(m, lambda x, y: bone if x < 13 else dark)
    for x in (10, 14):
        L.put(x, 8, (24, 18, 16))
    L.outline_solid()
    return L


def build_props():
    """name -> Prop. Several tree variants so the forest does not repeat."""
    props = {}
    for i in range(3):
        props[f"oak_{i}"] = oak(10 + i)
    props["oak_olive"] = oak(40, LEAF_OLIVE)
    for i in range(3):
        props[f"pine_{i}"] = pine(20 + i)
    props["bush"] = bush(1)
    props["bush_berry"] = bush(2, True)
    props["rock"] = rock(3)
    props["rock_small"] = rock(4, 24, 18)
    props["stump"] = stump(5)
    props["tuft"] = tuft(6)
    props["tuft_b"] = tuft(7)
    props["reeds"] = reeds(8)
    props["log_pile"] = log_pile()
    props["log_pile_empty"] = log_pile(True)
    props["herb"] = herb()
    props["herb_empty"] = herb(True)
    props["fence_h"] = fence_h()
    props["fence_v"] = fence_v()
    props["well"] = well()
    props["stall_red"] = stall(CLOTH_R)
    props["stall_slate"] = stall([(24, 28, 40), (44, 54, 76), (60, 72, 98), (78, 92, 120), (102, 116, 144)])
    props["signpost"] = signpost()
    props["lamp"] = lamp()
    props["barrel"] = barrel()
    props["crate"] = crate()
    props["haystack"] = haystack()
    props["cart"] = cart()
    props["pillar"] = pillar(40)
    props["pillar_short"] = pillar(22)
    props["ruin_wall"] = ruin_wall()
    props["den"] = den()
    for i in range(2):
        props[f"tent_{i}"] = tent(40 + i)
        props[f"hut_ruin_{i}"] = ruined_hut(50 + i)
    props["campfire"] = campfire()
    props["totem"] = totem()
    props["spikes"] = spikes()
    props["anvil"] = anvil()
    props["furnace"] = furnace()
    for k in ("copper", "iron"):
        props[f"ore_{k}"] = ore(k)
        props[f"ore_{k}_empty"] = ore(k, True)
    props["chest"] = chest()
    props["chest_open"] = chest(True)
    props["cave"] = cave()
    props["fallen_log"] = fallen_log()
    props["mushrooms"] = mushrooms(1)
    for i in range(4):
        props[f"blooms_{i}"] = blooms(i)
    props["bones"] = bones()
    props["shop"] = house(144, 128, 62, TILE, "plaster", 62, [(26, 80), (104, 80)], chimney=108,
                          extras=[banner(44, 72), flowerbed(92, 128)], seed=11)
    props["forge"] = house(140, 124, 62, SLATE, "stone", 30, [(66, 78), (102, 78)], chimney=104, seed=12)
    props["cottage"] = house(136, 132, 66, THATCH, "plaster", 52, [(28, 80), (92, 80)], chimney=96,
                             extras=[flowerbed(14, 46), flowerbed(76, 122)], seed=3)
    props["lodge"] = house(148, 124, 62, SLATE, "logs", 64, [(26, 76), (104, 76)], chimney=30,
                           extras=[antlers(73, 52), pelt(110, 98), pelt(16, 98)], seed=4)
    props["hall"] = house(184, 148, 70, SLATE, "stone", 83, [(28, 84), (56, 84), (114, 84), (142, 84)], chimney=150,
                          extras=[banner(64, 76), banner(106, 76)], seed=5)
    props["house_tile"] = house(120, 120, 60, TILE, "plaster", 50, [(24, 74), (82, 74)], chimney=82, seed=6)
    props["house_stone"] = house(120, 120, 60, THATCH, "stone", 30, [(66, 74)], chimney=20, extras=[flowerbed(60, 100)], seed=7)
    props["farmhouse"] = house(136, 124, 62, THATCH, "planks", 58, [(26, 76), (98, 76)], chimney=24, seed=8)
    return props


# ---------------------------------------------------------------------------
# placement (pixel positions are prop bases)
# ---------------------------------------------------------------------------
def tp(x, y):
    return [round(x * P), round(y * P)]


BUILDINGS = [  # sprite, base (tiles), id
    ("cottage", (43.1, 69.9), "home"),
    ("lodge", (44.6, 55.9), "lodge"),
    ("hall", (57.0, 53.4), "hall"),
    ("house_tile", (66.8, 55.0), None),
    ("house_stone", (67.4, 67.4), None),
    ("house_tile", (61.0, 69.2), None),
    ("house_stone", (50.2, 52.6), None),
    ("farmhouse", (95.0, 64.2), "farm"),
    ("shop", (51.5, 68.6), "shop"),
    ("forge", (72.0, 54.3), "forge"),
]
STATIC = [  # sprite, base (tiles)
    ("well", (56, 58.4)), ("stall_red", (52.9, 61.0)), ("stall_slate", (59.2, 61.2)),
    ("lamp", (52.2, 55.1)), ("lamp", (59.8, 55.3)), ("lamp", (51.3, 62.6)), ("lamp", (60.8, 62.8)),
    ("lamp", (43.0, 60.2)), ("lamp", (70.0, 58.9)),
    ("signpost", (57.8, 46.5)), ("signpost", (27.0, 59.0)), ("signpost", (76.0, 55.8)),
    ("barrel", (47.4, 56.6)), ("barrel", (48.0, 57.0)), ("crate", (41.4, 56.7)), ("crate", (63.5, 55.6)),
    ("barrel", (69.6, 55.4)), ("crate", (64.4, 68.0)), ("barrel", (58.6, 69.6)),
    ("haystack", (91.0, 59.4)), ("cart", (98.6, 60.0)), ("haystack", (99.4, 65.2)), ("crate", (90.4, 64.6)),
    ("barrel", (46.6, 70.0)), ("crate", (39.0, 70.6)),
    ("den", (90.0, 8.6)),
    ("pillar", (27.2, 9.4)), ("pillar_short", (33.4, 9.8)), ("pillar", (34.0, 15.2)), ("ruin_wall", (29.0, 16.6)),
    ("pillar_short", (25.6, 14.0)), ("rock", (31.6, 7.4)),
    # the smith's yard and the shop's doorstep
    ("furnace", (75.0, 55.2)), ("anvil", (73.4, 56.6)), ("barrel", (68.9, 54.8)),
    ("crate", (53.9, 69.3)), ("barrel", (49.3, 69.2)), ("lamp", (54.4, 69.6)),
    # goblin camp
    ("tent_0", (129.5, 27.0)), ("tent_1", (140.5, 26.5)), ("tent_0", (141.5, 35.0)), ("tent_1", (129.0, 34.5)),
    ("campfire", (135.0, 30.5)), ("totem", (132.0, 23.5)), ("totem", (138.5, 37.5)),
    ("spikes", (124.8, 27.0)), ("spikes", (124.8, 28.2)), ("spikes", (124.8, 33.2)), ("spikes", (124.8, 34.4)),
    ("spikes", (145.8, 27.0)), ("spikes", (145.8, 28.2)), ("spikes", (145.8, 31.6)), ("spikes", (145.8, 32.8)),
    ("crate", (133.0, 25.4)), ("barrel", (137.6, 25.0)), ("bones", (137.0, 34.4)),
    # the Ancient Beast Den
    ("cave", (151.0, 6.4)), ("totem", (143.6, 9.0)), ("totem", (158.6, 9.0)), ("bones", (146.0, 8.6)),
    ("bones", (156.4, 10.4)), ("bones", (147.6, 16.4)), ("rock", (142.4, 14.6)), ("rock", (160.0, 15.0)),
    # caves, the broken hamlet and the hills
    ("cave", (104.0, 87.6)), ("cave", (159.0, 61.0)), ("campfire", (101.0, 90.5)),
    ("hut_ruin_0", (33.0, 88.0)), ("hut_ruin_1", (43.5, 85.5)), ("hut_ruin_1", (28.0, 96.0)), ("hut_ruin_0", (41.0, 97.5)),
    ("ruin_wall", (37.0, 93.6)), ("pillar_short", (46.0, 93.0)), ("cart", (38.0, 84.0)), ("fallen_log", (47.0, 99.0)),
    ("hut_ruin_0", (60.0, 33.0)), ("stall_slate", (147.0, 66.0)),
]
NPCS = {  # id -> standing spot (tiles)
    "mother": (45.6, 70.9), "hunter": (47.4, 57.4), "elder": (56.2, 54.6), "farmer": (80.6, 59.6),
    "villager_1": (60.2, 63.8), "villager_2": (55.2, 64.4), "villager_3": (68.6, 57.0),
    "shopkeeper": (51.6, 70.3), "blacksmith": (71.4, 56.6),
}
PLAYER_START = (42.6, 71.0)
CHESTS = [  # id, tiles
    ("ruins", 24.8, 9.6), ("den_of_wolves", 93.6, 9.6), ("hamlet", 34.6, 90.6), ("hills_cave", 106.6, 89.6),
    ("lake_cave", 162.0, 63.0), ("goblin_hoard", 138.6, 28.4), ("pond", 102.6, 48.6), ("hills", 68.0, 101.5),
    ("grove", 113.0, 9.0),
]
ENEMY_ZONES = [  # enemy, rect (tiles x0, y0, x1, y1), count, level range
    ("green_slime", (34, 33, 50, 45), 7, (1, 2)),
    ("green_slime", (58, 37, 72, 46), 5, (1, 3)),
    ("green_slime", (24, 20, 34, 27), 3, (2, 3)),
    ("wild_boar", (76, 36, 100, 47), 5, (2, 4)),
    ("wild_boar", (100, 44, 106, 58), 2, (3, 4)),
    ("forest_wolf", (80, 6, 98, 21), 5, (3, 5)),
    ("forest_wolf", (64, 12, 78, 22), 3, (3, 4)),
    ("goblin_scout", (110, 36, 126, 46), 3, (4, 5)),
    ("goblin_scout", (126, 22, 145, 38), 4, (4, 6)),
    ("goblin_warrior", (128, 24, 143, 37), 4, (6, 8)),
    ("forest_guardian", (110, 7, 123, 19), 3, (8, 9)),
    ("ancient_beast", (146, 11, 156, 16), 1, (8, 8)),
    ("green_slime", (56, 80, 72, 92), 4, (2, 3)),
    ("wild_boar", (112, 56, 122, 68), 4, (3, 4)),
    ("forest_wolf", (136, 74, 156, 86), 4, (4, 5)),
    ("goblin_scout", (96, 90, 108, 99), 3, (4, 6)),
    ("goblin_warrior", (148, 66, 162, 72), 2, (6, 7)),
    ("wild_boar", (72, 90, 90, 100), 3, (3, 4)),
    ("green_slime", (26, 86, 46, 100), 4, (2, 4)),
]
AREAS = [  # name, rect (tiles); first match wins
    ("Ashbrook", (36, 49, 72, 76)),
    ("Hale Farm", (72, 52, 104, 74)),
    ("Ancient Beast Den", (139, 0, 165, 20)),
    ("Goblin Camp", (122, 20, 148, 42)),
    ("Guardian Grove", (105, 4, 127, 22)),
    ("Copper Hills", (60, 83, 114, 106)),
    ("Broken Hamlet", (22, 80, 52, 104)),
    ("Mirror Lake", (116, 62, 142, 78)),
    ("Eastern Wilds", (106, 24, 168, 108)),
    ("Old Forest Ruins", (22, 4, 38, 20)),
    ("Wolf Territory", (76, 2, 106, 24)),
    ("The River Wend", (10, 26, 26, 78)),
    ("Southern Grasslands", (20, 26, 108, 52)),
    ("Greenfield Forest", (0, 0, TW, TH)),
]

# collision footprints relative to each prop's base: ("rect", x, y, w, h) or ("circle", r, dy)
FOOTPRINTS = {
    "oak": ("circle", 9, -3), "pine": ("circle", 7, -3), "bush": ("circle", 10, -6), "bush_berry": ("circle", 10, -6),
    "rock": ("rect", -18, -14, 36, 13), "rock_small": ("circle", 8, -5), "stump": ("circle", 9, -5),
    "fence_h": ("rect", -16, -8, 32, 7), "fence_v": ("rect", -4, -34, 8, 34),
    "well": ("circle", 21, -8), "stall_red": ("rect", -34, -22, 68, 20), "stall_slate": ("rect", -34, -22, 68, 20),
    "signpost": ("circle", 4, -2), "lamp": ("circle", 4, -2), "barrel": ("circle", 8, -4), "crate": ("rect", -10, -16, 20, 15),
    "haystack": ("rect", -20, -18, 40, 16), "cart": ("rect", -28, -20, 56, 16), "pillar": ("rect", -10, -14, 20, 12),
    "pillar_short": ("rect", -10, -14, 20, 12), "ruin_wall": ("rect", -34, -16, 68, 14), "den": ("rect", -60, -40, 120, 36),
    "tent": ("rect", -30, -26, 60, 24), "campfire": ("circle", 12, -6), "totem": ("circle", 6, -3), "spikes": ("rect", -16, -14, 32, 12),
    "anvil": ("rect", -13, -12, 26, 10), "furnace": ("rect", -24, -34, 48, 32), "cave": ("rect", -70, -56, 140, 52),
    "hut": ("rect", -48, -40, 96, 36), "fallen_log": ("rect", -30, -12, 60, 10), "mushrooms": None, "blooms": None, "bones": None,
    "log_pile": ("rect", -18, -12, 36, 10), "herb": None, "tuft": None, "tuft_b": None, "reeds": None,
}
TALL = ("oak", "pine", "cottage", "lodge", "hall", "house", "farmhouse", "den", "well", "stall", "shop", "forge", "cave", "furnace", "tent", "totem")


def footprint(name, props):
    key = name.split("_")[0] if name.startswith(("oak", "pine", "tent", "hut", "blooms")) else name
    if key in FOOTPRINTS:
        return FOOTPRINTS[key]
    p = props[name]  # buildings: walls plus the depth under the roof
    return ("rect", -p.w // 2 + 12, -(p.h - 52), p.w - 24, p.h - 56)


def place_world(props, types):
    rng = random.Random(1234)
    items = []  # (sprite, x, y, extra)
    blocked = []  # circles (x, y, r) px kept clear of decoration

    def add(name, x, y, **extra):
        items.append(dict(s=name, x=int(round(x)), y=int(round(y)), **extra))

    for name, (bx, by), bid in BUILDINGS:
        add(name, bx * P, by * P, **({"id": bid} if bid else {}))
        blocked.append((bx * P, by * P - 40, props[name].w * 0.62))
    for name, (x, y) in STATIC:
        add(name, x * P, y * P)
        blocked.append((x * P, y * P, max(28, props[name].w * 0.6)))
    for x, y in list(NPCS.values()) + [PLAYER_START]:
        blocked.append((x * P, y * P, 34))
    # fences around the fields, with a gate where the farm lane enters
    for x0, y0, x1, y1 in ((73.6, 60.1, 90.4, 70.4), (36.2, 66.0, 40.2, 70.0)):
        x = x0 * P + 16
        while x < x1 * P - 8:
            gate = abs(x - 82 * P) < 34 and y0 > 60
            if not gate:
                add("fence_h", x, y0 * P)
            add("fence_h", x, y1 * P)
            x += 32
        y = y0 * P + 36
        while y < y1 * P + 6:
            add("fence_v", x0 * P, y)
            add("fence_v", x1 * P, y)
            y += 34
        blocked.append(((x0 + x1) / 2 * P, (y0 + y1) / 2 * P, (x1 - x0) / 2 * P + 30))
    # gathering spots: firewood along the forest edge, herbs in clearings and by the river
    gather = []
    for gx in (30, 37, 44, 50, 61, 66, 72, 79, 98, 104):
        ey = float(forest_edge(gx * P)) + 40
        gather.append(("wood", gx * P + rng.uniform(-30, 30), ey + rng.uniform(0, 40)))
    for hx, hy in ((28.4, 11.0), (31.6, 13.6), (26.6, 12.4), (32.4, 10.6), (24.0, 34.0), (25.2, 41.6),
                   (24.4, 48.4), (40.5, 37.5), (63.0, 41.0), (58.0, 10.0), (60.0, 8.0)):
        gather.append(("herb", hx * P, hy * P))
    for gx, gy in ((30, 84), (50, 96), (22, 92), (120, 58), (150, 78), (138, 92), (96, 80), (113, 30), (108, 14), (120, 20)):
        gather.append(("wood", gx * P, gy * P))
    for hx, hy in ((36.0, 96.0), (44.0, 101.0), (124.0, 64.0), (134.0, 75.0), (110.0, 9.0), (121.0, 16.0), (154.0, 70.0), (100.0, 46.0)):
        gather.append(("herb", hx * P, hy * P))
    for ox_, oy_ in ((72, 92), (76, 97), (81, 90), (85, 99), (89, 92), (94, 96), (78, 102), (68, 97), (92, 88), (84, 95)):
        gather.append(("copper", ox_ * P, oy_ * P))
    for ox_, oy_ in ((99, 86.5), (108.5, 93), (101, 96), (155, 66.5), (164, 67), (127, 41)):
        gather.append(("iron", ox_ * P, oy_ * P))
    for _, x, y in CHESTS:
        blocked.append((x * P, y * P, 36))
    for kind, x, y in gather:
        blocked.append((x, y, 30))

    def free(x, y, r):
        for bx, by, br in blocked:
            if (x - bx) ** 2 + (y - by) ** 2 < (br + r) ** 2:
                return False
        return True

    def at(x, y):
        xi, yi = int(min(W - 1, max(0, x))), int(min(H - 1, max(0, y)))
        return types[yi, xi]

    def clear_of_ground(x, y, r):
        for dx, dy in ((0, 0), (r, 0), (-r, 0), (0, -r), (0, r * 0.5)):
            if at(x + dx, y + dy) in (PATH_T, WATER_T, BANK_T, PLAZA_T, FARM_T, WHEAT_T, BRIDGE_T):
                return False
        return True

    vx, vy, vr = VILLAGE
    step = 44
    for gy in range(0, H + step, step):
        for gx in range(0, W + step, step):
            x = gx + rng.uniform(-14, 14) + (step / 2 if (gy // step) % 2 else 0)
            y = gy + rng.uniform(-14, 14)
            if not (0 <= x < W and 0 <= y < H):
                continue
            t = at(x, y)
            edge_band = min(x, W - x, y, H - y) < 2.6 * P
            in_village = math.hypot(x / P - vx, y / P - vy) < vr
            if t == FOREST_T:
                chance = 1.0 if edge_band else 0.62
            elif t == MEADOW_T:
                chance = 0.025
            elif t == GRASS_T:
                chance = 0.012 if in_village else 0.045
            else:
                continue
            if rng.random() > chance or not clear_of_ground(x, y, 22) or not free(x, y, 22):
                continue
            if t == FOREST_T and rng.random() < 0.55:
                name = f"pine_{rng.randrange(3)}"
            else:
                name = "oak_olive" if rng.random() < 0.18 else f"oak_{rng.randrange(3)}"
            add(name, x, y)
            blocked.append((x, y, 14))
    # undergrowth: bushes, rocks, stumps, grass tufts, reeds by the water
    for _ in range(3000):
        x, y = rng.uniform(64, W - 64), rng.uniform(64, H - 64)
        t = at(x, y)
        r = rng.random()
        if t == BANK_T and r < 0.5:
            if free(x, y, 6):
                add("reeds", x, y)
            continue
        if t not in (GRASS_T, MEADOW_T, FOREST_T):
            continue
        if r < 0.45:
            name = "tuft" if rng.random() < 0.5 else "tuft_b"
            if free(x, y, 4) and clear_of_ground(x, y, 8):
                add(name, x, y)
            continue
        if r > 0.82:
            small = "mushrooms" if t == FOREST_T else f"blooms_{rng.randrange(4)}"
            if free(x, y, 8) and clear_of_ground(x, y, 12):
                add(small, x, y)
            continue
        name = rng.choice(["bush", "bush", "bush_berry", "rock", "rock_small", "rock_small", "stump", "fallen_log"])
        if math.hypot(x / P - vx, y / P - vy) < vr - 3 and name.startswith("rock"):
            continue
        if free(x, y, 20) and clear_of_ground(x, y, 18):
            add(name, x, y)
            blocked.append((x, y, 16))
    return items, gather


def water_colliders(types):
    """Water as rectangles on a 16 px grid (the bridge is not water)."""
    cell = 16
    gw, gh = W // cell, H // cell
    wet = types[cell // 2::cell, cell // 2::cell][:gh, :gw] == WATER_T
    rects, open_runs = [], {}
    for gy in range(gh):
        runs, x = [], 0
        while x < gw:
            if wet[gy, x]:
                s = x
                while x < gw and wet[gy, x]:
                    x += 1
                runs.append((s, x))
            else:
                x += 1
        nxt = {}
        for run in runs:
            if run in open_runs:
                nxt[run] = open_runs.pop(run)
            else:
                nxt[run] = gy
        for (s, e), y0 in open_runs.items():
            rects.append([s * cell, y0 * cell, (e - s) * cell, (gy - y0) * cell])
        open_runs = nxt
    for (s, e), y0 in open_runs.items():
        rects.append([s * cell, y0 * cell, (e - s) * cell, (gh - y0) * cell])
    return rects


def minimap(full, items, props):
    s = 8
    img = Image.fromarray(full, "RGB").resize((W // s, H // s), Image.BOX).convert("RGBA")
    px = img.load()
    for it in items:
        n = it["s"]
        x, y = it["x"] // s, it["y"] // s
        if n.startswith(("oak", "pine")):
            col = (22, 36, 28, 255) if n.startswith("pine") else (30, 48, 34, 255)
            for dx, dy in ((0, -1), (-1, -1), (1, -1), (0, -2), (0, 0)):
                if 0 <= x + dx < img.width and 0 <= y + dy < img.height:
                    px[x + dx, y + dy] = col
        elif n in ("cottage", "lodge", "hall", "house_tile", "house_stone", "farmhouse", "shop", "forge", "cave", "tent_0", "tent_1"):
            w = props[n].w // s
            for yy in range(y - 6, y):
                for xx in range(x - w // 2, x + w // 2):
                    roof = (124, 98, 60, 255) if n in ("cottage", "house_stone", "farmhouse") else (60, 68, 84, 255)
                    if n == "house_tile":
                        roof = (118, 62, 50, 255)
                    px[xx, yy] = roof if yy > y - 6 else (24, 18, 24, 255)
    img.save(os.path.join(OUT, "minimap.png"))


def main():
    full, types = paint_ground()
    props = build_props()
    pdir = os.path.join(OUT, "props")
    os.makedirs(pdir, exist_ok=True)
    sprites = {}
    for name, p in props.items():
        p.image().save(os.path.join(pdir, f"{name}.png"))
        sprites[name] = {"w": p.w, "h": p.h, "ox": p.ox, "oy": p.oy,
                         "tall": name.startswith(TALL)}
    items, gather = place_world(props, types)
    for it in items:
        fp = footprint(it["s"], props)
        if fp:
            it["c"] = list(fp)
    data = {
        "_comment": "Generated by tools/gen_world.py. Do not edit by hand.",
        "name": "Greenfield",
        "tile": P, "size": [W, H], "chunk": CHUNK,
        "chunks": [[x // CHUNK, y // CHUNK] for y in range(0, H, CHUNK) for x in range(0, W, CHUNK)],
        "player_start": tp(*PLAYER_START),
        "npcs": {k: tp(*v) for k, v in NPCS.items()},
        "sprites": sprites,
        "props": items,
        "gather": [{"kind": k, "x": round(x), "y": round(y)} for k, x, y in gather],
        "chests": [{"id": i, "x": round(x * P), "y": round(y * P)} for i, x, y in CHESTS],
        "water": water_colliders(types),
        "bridge_rails": [[round(BRIDGE[0]), round(BRIDGE[1]), round(BRIDGE[2]), 7],
                         [round(BRIDGE[0]), round(BRIDGE[1] + BRIDGE[3] - 7), round(BRIDGE[2]), 7]],
        "enemy_zones": [{"enemy": e, "rect": [x0 * P, y0 * P, (x1 - x0) * P, (y1 - y0) * P], "count": c, "level": list(lv)}
                        for e, (x0, y0, x1, y1), c, lv in ENEMY_ZONES],
        "areas": [{"name": n, "rect": [x0 * P, y0 * P, (x1 - x0) * P, (y1 - y0) * P]} for n, (x0, y0, x1, y1) in AREAS],
        "safe_zone": [36 * P, 49 * P, 70 * P, 28 * P],
    }
    path = os.path.join(ROOT, "data", "maps", "greenfield.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, separators=(",", ":"))
    minimap(full, items, props)
    # a composited preview for the docs (not used by the game)
    prev = Image.fromarray(full, "RGB").convert("RGBA")
    for it in sorted(items, key=lambda i: i["y"]):
        p = props[it["s"]]
        prev.alpha_composite(p.image(), (it["x"] - p.ox, it["y"] - p.oy)) if it["x"] - p.ox >= 0 and it["y"] - p.oy >= 0 else None
    # half size, 256 colours: small enough to keep in the repository
    prev = prev.convert("RGB").resize((W // 2, H // 2), Image.LANCZOS).quantize(256, dither=Image.Dither.NONE)
    prev.save(os.path.join(ROOT, "docs", "samples", "greenfield_full.png"), optimize=True)
    print("wrote ground, %d props (%d placed), %d gather spots, %d water rects" % (len(props), len(items), len(gather), len(data["water"])))


if __name__ == "__main__":
    main()
