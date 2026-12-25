"""Greenfield: Ashbrook village and the land around it, laid out in code and
painted with Codex's textures and sprites.

Run from the repository root:  python3 tools/gen_world.py
Requires: Pillow, numpy

The map is 216 x 139 tiles of 32 px (6912 x 4448 px). Every terrain shape is
an analytic function of the pixel position (river, pond, roads, plaza,
forest edge, fields), so the ground can be painted per pixel with organic
edges and the same shapes drive collision and prop placement.

Outputs
  assets/environments/greenfield/ground_<col>_<row>.dat  ground in 1024 px chunks (scripts/world/ground.gd)
  assets/environments/greenfield/minimap.png              1/8 scale overview
  assets/environments/greenfield/props/*.png              trees, houses, fences ...
  data/maps/greenfield.json                               layout the game reads
"""
import io
import json
import math
import multiprocessing
import os
import random
import zlib

import numpy as np
from PIL import ImageFilter, ImageEnhance, Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "environments", "greenfield")
P = 32
TW, TH = 216, 139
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
    # north: from the square, west of the hall, out by the north gate
    ([(56, 58), (51.2, 57.4), (50.0, 54.5), (50, 47), (52, 42), (54, 37), (53, 33), (51, 27), (45, 20), (37, 15), (31, 13)], 0.95),
    ([(53, 33), (62, 30), (72, 26), (80, 20), (86, 15)], 0.8),
    ([(56, 58), (48, 59.5), (38, 60.5), (28, 60.5), (10, 60), (-2, 60)], 0.95),
    ([(56, 58), (66, 57.5), (78, 57), (92, 57.5), (96.5, 55.6)], 0.85),
    # every door in Ashbrook has its own path to the square
    ([(52, 60.5), (48.4, 64), (47.0, 67.6), (46.4, 70.4), (43.1, 70.6)], 0.55),        # home
    ([(39.4, 56.9), (39.7, 58.6), (40.6, 60.5)], 0.55),                                # the lodge
    ([(45.5, 53.4), (45.8, 56.0), (47.6, 58.6), (50.6, 59.0)], 0.55),                   # the stone house
    ([(57, 55), (57, 53.8)], 0.8),                                                     # the hall
    ([(65.4, 54.8), (65.2, 56.2), (63.6, 57.6)], 0.6),                                 # the forge
    ([(68.2, 64.9), (67.2, 66.0), (63.6, 64.6), (60.0, 61.4)], 0.55),                  # east house
    ([(51.4, 69.2), (54.4, 69.8), (55.4, 67.0), (55.6, 62.0)], 0.6),                   # the shop
    ([(64.5, 71.9), (64.2, 72.8), (59.5, 71.8)], 0.55),                                # south houses
    ([(70, 71.9), (69.4, 73.0), (64.2, 72.8)], 0.55),
    ([(82, 57), (82, 60.5)], 0.6),
    ([(91.4, 57.5), (91.5, 63.6), (92.4, 65.2), (95, 65.0)], 0.5),
    # the eastern road, past the boars to the goblin camp and the old beast's den
    ([(96.5, 55.6), (108, 52), (118, 46), (128, 38), (134, 31), (140, 24), (146, 17), (150, 13)], 0.8),
    # the southern road to the broken hamlet and the copper hills
    ([(57, 61), (58.6, 66), (59.4, 71), (60.4, 75.5), (66, 80), (74, 88), (86, 93), (98, 92), (104, 89)], 0.8),
    ([(66, 80), (56, 86), (44, 90), (36, 92)], 0.7),
    ([(118, 46), (130, 56), (146, 62), (158, 64)], 0.6),
    ([(128, 38), (118, 24), (116, 14)], 0.55),
    # to the gate of the goblin camp: from the outpost, and from the lake road
    ([(134, 31), (146, 38), (158, 48), (168, 57.5), (180, 58.5), (189, 56), (189, 46)], 0.75),
    ([(158, 64), (164, 61.5), (168, 57.5)], 0.6),
    ([(146, 38), (156, 29), (166, 20), (176, 13), (185, 11.5)], 0.5),                  # the hunter's track
    ([(180, 58.5), (189, 66), (198, 73), (200.4, 81), (198.6, 91), (195, 101), (195.6, 112)], 0.6),     # the stones and the old watch
    ([(195.6, 112), (186, 117), (172, 121), (160, 122), (150, 122), (138, 118), (126, 109), (114, 98), (104, 92)], 0.55),
    ([(86, 93), (88, 103), (87, 112), (85.5, 119.6)], 0.65),                           # the mill
    ([(85.5, 119.6), (72, 121), (60, 119), (51, 117)], 0.55),
    ([(36, 92), (38, 103), (43, 112), (51, 117), (51, 123)], 0.6),                     # the graveyard
    ([(43, 112), (36, 118), (30, 121.4)], 0.55),                                       # the fishers' hut
]
# The king's road, from the village's east gate to the edge of the map, where the
# kingdom lies: the tax collectors ride along it. The part up to (118, 46) is the
# eastern road above. It was laid when everything else stood already, so the land is
# still sown as if it were not there, and cleared afterwards: nothing else moves.
KINGS_ROAD = [(71, 57.3), (78, 57), (92, 57.5), (96.5, 55.6), (108, 52), (118, 46), (130, 56), (146, 62), (158, 64), (164, 61.5), (168, 57.5),
              (180, 58.5), (189, 66), (197, 63.6), (206, 65), (218, 65)]
LATER_ROADS = [(KINGS_ROAD[5:], 0.78)]
LATER_CLEARINGS = [(209, 66, 5.0)]
BORDER = (209 * P, 65 * P)  # two watchtowers where the king's own land begins
sown = False  # True while asking what the land was like before the king's road
PLAZA = (56, 58, 5.3)
FIELDS = [  # (x0, y0, x1, y1, kind)
    (74, 60.5, 82, 70, FARM_T),
    (83, 60.5, 90, 70, WHEAT_T),
    (36.6, 66.4, 39.8, 69.6, FARM_T),  # the family's vegetable patch
    (91, 112, 100, 119, WHEAT_T),      # the mill's own wheat
]
POND = (98.5, 51.5, 4.2, 2.8)
CLEARINGS = [(30, 12, 6.5), (88, 13, 8.5), (58, 9, 4.5), (116, 13, 8.0), (135, 30, 11.0), (151, 12, 11.5),
             (104, 91, 6.0), (159, 64, 5.5),
             (189, 38, 23.0), (186, 11, 6.5), (190, 81, 9.5), (196, 112, 11.0), (150, 122, 10.0), (88, 117, 14.0),
             (51, 122, 11.0), (30, 120, 7.0)]
GROVES = [(30, 100, 9), (48, 104, 8), (20, 86, 7), (122, 96, 12), (142, 86, 10), (160, 96, 11), (143, 49, 7),
          (164, 30, 7), (112, 72, 6), (110, 100, 8),
          (150, 122, 21), (176, 98, 9), (208, 92, 9), (207, 66, 7), (172, 76, 6), (118, 128, 9), (68, 129, 8), (70, 110, 6),
          (24, 108, 7), (181, 131, 9), (208, 126, 8), (104, 128, 6)]
LAKE = (128, 70, 7.0, 4.6)
ROCKY = [(82, 95, 16.0), (102, 91, 11.0), (196, 112, 9.0)]   # the copper hills and the old watch
CAMPS = [(135, 30, 6.5), (151, 12, 8.0), (189, 38, 15.0), (189, 47, 6.0)]    # trampled earth: outpost, beast, goblin camp
# the goblins' stockade and its gate, in pixels
CAMP_X, CAMP_Y, CAMP_GATE = (5504, 6592), (832, 1632), 6048
STONES = (190, 81, 6.0)   # the ring of standing stones
HOLLOW = (150, 122, 9.0)  # where the great mushrooms grow
GRAVES = (51, 122, 8.0)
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
    for pts, hw in ROADS if sown else ROADS + LATER_ROADS:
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
    for cx, cy, r in CLEARINGS if sown else CLEARINGS + LATER_CLEARINGS:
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
    off = np.maximum(np.maximum(CAMP_X[0] - X, X - CAMP_X[1]), np.maximum(CAMP_Y[0] - Y, Y - CAMP_Y[1]))
    T[off + 6 + wob * 26 < 0] = CAMP_T  # trodden bare right up to the stockade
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
# ground painter: Codex's seamless textures, blended into one another
# ---------------------------------------------------------------------------
ART = os.path.join(ROOT, "assets", "codex", "ground")
PROPS = os.path.join(OUT, "props")
# how each texture is tinted so they sit together: (brightness, saturation, contrast)
GRADE = {"grass_meadow": (0.78, 0.76, 0.94), "grass_common": (0.70, 0.72, 0.94), "grass_forest": (0.97, 0.90, 0.98),
         "grass_grove": (1.02, 0.95, 0.98), "dirt_road": (1.0, 0.9, 0.98), "cobble": (0.9, 0.85, 0.96), "camp_dirt": (1.02, 0.9, 0.98),
         "rocky_ground": (0.97, 0.72, 0.9), "farm_soil": (1.02, 0.85, 0.95), "wheat_field": (0.84, 0.82, 0.94), "sand_shore": (0.55, 0.8, 0.92),
         "flagstone_ruin": (0.84, 0.85, 0.96), "water_deep": (1.05, 0.95, 1.0), "water_shallow": (0.68, 0.92, 0.8)}


def texture(name):
    src = "grass_meadow" if name == "grass_common" else name
    img = Image.open(os.path.join(ART, src + ".png")).convert("RGB")
    if name == "cobble":  # smaller stones, to suit the size of the people
        half = img.width // 2
        small = img.resize((half, half), Image.LANCZOS)
        for dx in (0, half):
            for dy in (0, half):
                img.paste(small, (dx, dy))
    a = np.asarray(img, np.float32)
    bright, sat, contrast = GRADE[name]
    mean = a.reshape(-1, 3).mean(0)
    a = mean + (a - mean) * contrast
    grey = a @ np.array([0.3, 0.59, 0.11], np.float32)
    a = grey[..., None] + (a - grey[..., None]) * sat
    out = Image.fromarray(np.clip(a * bright, 0, 255).astype(np.uint8), "RGB")
    out = out.filter(ImageFilter.UnsharpMask(radius=1.6, percent=90, threshold=2))  # crisp blades and pebbles
    return np.asarray(out, np.float32)


TEX = {}


def sample(name, X, Y, patch):
    """A texture over world pixels. A second, shifted copy takes over in noisy
    patches so the 256 px repeat is not visible."""
    if name not in TEX:
        TEX[name] = texture(name)
    t = TEX[name]
    out = t[Y % 256, X % 256]
    other = t[(Y + 101) % 256, (X + 147) % 256]
    if name != "farm_soil":  # furrows must stay in line
        out = np.where((patch > 0.52)[..., None], other, out)
    return out


# layer numbers in the ground maps; the shader reads the textures in this order
LAYERS = ["grass_common", "grass_meadow", "grass_forest", "grass_grove", "flagstone_ruin", "rocky_ground", "camp_dirt",
          "dirt_road", "cobble", "farm_soil", "wheat_field", "sand_shore", "water_deep", "water_shallow"]
FOAM = len(LAYERS)
L = {name: i for i, name in enumerate(LAYERS)}
HD = 4


class Ground:
    """For every game pixel: which texture, which copy of it, and how lit."""

    def __init__(self):
        self.index = np.zeros((H, W), np.uint8)
        self.patch = np.zeros((H, W), bool)
        self.light = np.ones((H, W), np.float32)


def _paint_at(corner):
    x0, y0 = corner
    Y, X = np.mgrid[y0:min(y0 + CHUNK, H), x0:min(x0 + CHUNK, W)].astype(np.int32)
    return paint_block(X, Y)


def build_ground():
    g = Ground()
    types = np.zeros((H, W), np.int8)
    corners = [(x0, y0) for y0 in range(0, H, CHUNK) for x0 in range(0, W, CHUNK)]
    with multiprocessing.Pool() as pool:  # each block knows nothing of the others
        for (x0, y0), block in zip(corners, pool.imap(_paint_at, corners)):
            sl = (slice(y0, min(y0 + CHUNK, H)), slice(x0, min(x0 + CHUNK, W)))
            g.index[sl], g.patch[sl], g.light[sl], types[sl] = block
    return g, types


def _sow_at(corner):
    global sown
    sown = True
    x0, y0 = corner
    Y, X = np.mgrid[y0:min(y0 + CHUNK, H), x0:min(x0 + CHUNK, W)].astype(np.float64)
    return terrain(X, Y)[0]


def before_the_road(types):
    """The land as it was sown, without the king's road."""
    old = types.copy()
    corners = [(x0, y0) for y0 in range(0, H, CHUNK) for x0 in range(3 * CHUNK, W, CHUNK)]
    with multiprocessing.Pool() as pool:
        for (x0, y0), block in zip(corners, pool.imap(_sow_at, corners)):
            old[y0:y0 + CHUNK, x0:x0 + CHUNK] = block
    return old


def paint_block(X, Y):
    Xf, Yf = X.astype(np.float64), Y.astype(np.float64)
    T, f = terrain(Xf, Yf)
    large = fbm2(Xf, Yf, 190, 21)
    patch = fbm2(Xf, Yf, 72, 57, 2)
    # ragged edges: look the terrain up a few pixels away from where we paint
    jx = (vnoise(Xf, Yf, 7, 201) - 0.5) * 9 + (vnoise(Xf, Yf, 29, 202) - 0.5) * 14
    jy = (vnoise(Xf, Yf, 7, 203) - 0.5) * 9 + (vnoise(Xf, Yf, 29, 204) - 0.5) * 14
    J, jf = terrain(Xf + jx, Yf + jy)
    hard = (T == BRIDGE_T)
    J = np.where(hard, WATER_T, J).astype(np.int8)
    J = np.where((J == BRIDGE_T) & ~hard, WATER_T, J).astype(np.int8)

    idx = np.full(X.shape, L["grass_common"], np.uint8)
    idx[J == MEADOW_T] = L["grass_meadow"]
    idx[J == FOREST_T] = L["grass_forest"]
    grass = idx.copy()
    green = np.isin(J, (GRASS_T, MEADOW_T, FOREST_T))
    # the guardian grove and the old ruins have their own floor
    gx, gy, gr = CLEARINGS[3]
    idx[(np.hypot(Xf + jx - gx * P, (Yf + jy - gy * P) * 1.2) < (gr + 1.5) * P) & green] = L["grass_grove"]
    for gx, gy, gr in (STONES, HOLLOW):
        idx[(np.hypot(Xf + jx - gx * P, (Yf + jy - gy * P) * 1.2) < (gr + 1.5) * P) & green] = L["grass_grove"]
    gx, gy, gr = GRAVES
    idx[(np.hypot(Xf + jx - gx * P, (Yf + jy - gy * P) * 1.2) < (gr + 1.5) * P) & green] = L["grass_forest"]
    rx, ry, rr = STONES[0], STONES[1], 4.6
    idx[(np.hypot(Xf + jx * 3 - rx * P, (Yf + jy * 3 - ry * P) * 1.25) < (rr - 1.6) * P) & green] = L["flagstone_ruin"]
    rx, ry, rr = CLEARINGS[0]
    idx[(np.hypot(Xf + jx * 3 - rx * P, (Yf + jy * 3 - ry * P) * 1.25) < (rr - 1.6) * P) & green] = L["flagstone_ruin"]
    for code, name in ((ROCKY_T, "rocky_ground"), (CAMP_T, "camp_dirt"), (PATH_T, "dirt_road"), (PLAZA_T, "cobble"),
                       (FARM_T, "farm_soil"), (WHEAT_T, "wheat_field"), (BANK_T, "sand_shore"), (WATER_T, "water_deep")):
        idx[J == code] = L[name]
    d = jf["depth"]
    wet = J == WATER_T
    idx[wet & (d + (patch - 0.5) * 0.5 < 0.42)] = L["water_shallow"]
    idx[wet & (d < 0.1) & (vnoise(Xf, Yf, 3, 210) > 0.42)] = FOAM

    light = 1.0 + (large - 0.5) * 0.34  # slow light and shade over the whole land
    # wheel ruts: the middle of a road is worn a little darker
    light[J == PATH_T] *= 1.0 - 0.12 * np.clip(-jf["road"][J == PATH_T] / 26, 0, 1)
    # tufts of grass lean over the edges of roads and fields, and shade them
    built = np.isin(J, (PATH_T, PLAZA_T, FARM_T, WHEAT_T, CAMP_T, BANK_T, ROCKY_T))
    near = np.zeros_like(green)
    for r in (2, 4, 6):
        for dy, dx in ((r, 0), (-r, 0), (0, r), (0, -r)):
            near |= np.roll(np.roll(green, dy, 0), dx, 1)
    tuft = (vnoise(Xf, Yf, 3, 207) * 0.6 + vnoise(Xf, Yf * 0.45, 2, 208) * 0.4) > 0.6
    creep = built & near & tuft
    idx[creep] = grass[creep]
    above = np.roll(green | creep, 2, 0) | np.roll(green | creep, 1, 1)
    light[built & above & ~creep] *= 0.78
    return idx, patch > 0.52, light, T


def decal(out, name, x, y, w=0, h=0):
    """A flat thing lying on the ground, bottom centre at (x, y)."""
    if not w:
        w, h = SIZES[name]
    if 0 <= x - w / 2 and x + w / 2 < W and h <= y < H:
        out.append([name, int(round(x)), int(round(y)), int(w), int(h)])


def soft_ellipse(g, cx, cy, rx, ry, strength):
    x0, x1 = max(0, int(cx - rx)), min(W, int(cx + rx) + 1)
    y0, y1 = max(0, int(cy - ry)), min(H, int(cy + ry) + 1)
    if x0 >= x1 or y0 >= y1:
        return
    Y, X = np.mgrid[y0:y1, x0:x1]
    r = np.hypot((X - cx) / rx, (Y - cy) / ry)
    g.light[y0:y1, x0:x1] *= 1.0 - np.clip((1.0 - r) * 2.2, 0, 1) * strength


def apron(g, cx, cy, rx, ry, name="dirt_road"):
    """Trampled earth with a ragged rim, for doorsteps and the foot of walls."""
    x0, x1 = max(0, int(cx - rx - 8)), min(W, int(cx + rx + 8))
    y0, y1 = max(0, int(cy - ry - 8)), min(H, int(cy + ry + 8))
    Y, X = np.mgrid[y0:y1, x0:x1].astype(np.int32)
    Xf, Yf = X.astype(np.float64), Y.astype(np.float64)
    r = np.hypot((X - cx) / rx, (Y - cy) / ry) + (vnoise(Xf, Yf, 5, 220) - 0.5) * 0.55 + (vnoise(Xf, Yf, 15, 221) - 0.5) * 0.4
    mask = (r < 0.82) & (g.index[y0:y1, x0:x1] != L["cobble"])
    g.index[y0:y1, x0:x1][mask] = L[name]


def bridge_span():
    """The bridge painting stretched to the river's width, saved as a decal."""
    bx, by, bw, bh = (int(round(v)) for v in BRIDGE)
    art = Image.open(os.path.join(PROPS_DIR, "bridge.png")).convert("RGBA")
    cap = 34 * HD  # the end posts keep their shape; the planks between them stretch
    wide = bw * HD
    total = Image.new("RGBA", (wide, art.height), (0, 0, 0, 0))
    total.paste(art.crop((0, 0, cap, art.height)), (0, 0))
    total.paste(art.crop((cap, 0, art.width - cap, art.height)).resize((wide - 2 * cap, art.height), Image.LANCZOS), (cap, 0))
    total.paste(art.crop((art.width - cap, 0, art.width, art.height)), (wide - cap, 0))
    total.save(os.path.join(PROPS_DIR, "bridge_span.png"))
    h = art.height // HD
    return ["bridge_span", bx + bw // 2, by + bh // 2 + h // 2, bw, h]


def shade_walls(g):
    """One even band of shade along the foot of the palisade."""
    dark = np.zeros((H, W), np.float32)
    for x, y, w, h in wall_solids() + camp_solids() + border_solids():
        x0, y0, x1, y1 = int(x - 24), int(y - 20), int(x + w + 30), int(y + h + 26)
        Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        out = np.hypot(np.maximum(np.maximum(x - X, X - (x + w + 4)), 0), np.maximum(np.maximum(y - Y, Y - (y + h + 3)), 0))
        band = 0.55 * np.clip(1 - out / 18, 0, 1) ** 1.4
        dark[y0:y1, x0:x1] = np.maximum(dark[y0:y1, x0:x1], band)
    g.light *= 1 - dark


def dress_ground(g, types, items, props):
    """The shadows that seat standing things, and everything that lies flat."""
    rng = random.Random(77)
    decals = []
    for it in items:  # trampled earth first, then shade on top of it
        n, x, y = it["s"], it["x"], it["y"]
        if n in BUILDING_NAMES:
            apron(g, x, y - 1, props[n].w * 0.5, 14)
            apron(g, x + DOOR_X.get(n, 0), y + 9, 17, 17)
        elif n.startswith("tent"):
            apron(g, x, y - 3, 48, 17, "camp_dirt")
        elif n.startswith(("camp_hut", "camp_great")) or n in ("windmill", "fishing_hut", "ruin_tower"):
            apron(g, x, y - 3, props[n].w * 0.5, 18, "camp_dirt" if n.startswith("camp") else "dirt_road")
        elif n in ("well", "stall_red", "stall_slate", "furnace", "anvil"):
            apron(g, x, y - 3, props[n].w * 0.55, 13)
    for it in items:
        n, x, y = it["s"], it["x"], it["y"]
        w = props[n].w
        if n in BUILDING_NAMES:
            soft_ellipse(g, x + 5, y - 5, w * 0.62, 18, 0.45)  # the cast shadow
            soft_ellipse(g, x, y, w * 0.56, 7, 0.65)  # and the dark line of contact
        elif n in WILD_HOUSES:
            soft_ellipse(g, x + 5, y - 5, w * 0.56, 16, 0.45)
            soft_ellipse(g, x, y, w * 0.46, 7, 0.6)
        elif n in ("camp_gate", "ruin_arch"):  # two feet, and light between them
            for side in (-1, 1):
                soft_ellipse(g, x + side * w * 0.36, y - 2, w * 0.17, 8, 0.55)
        elif n.startswith(("oak", "pine")) or n in WILD_TREES:
            soft_ellipse(g, x + 4, y - 2, w * 0.40, 13, 0.45)
            soft_ellipse(g, x, y, w * 0.20, 5, 0.55)
        elif n.startswith(("fence", "spikes")):
            soft_ellipse(g, x + 1, y, max(8, w * 0.6), 4, 0.40)
        elif n.startswith(("wall_", "camp_wall")):
            continue
        elif not n.startswith(("tuft", "blooms", "reeds", "bones", "foxgloves")):
            soft_ellipse(g, x + 1, y - 1, w * 0.54, max(4, w * 0.14), 0.55)
    shade_walls(g)
    decals.append(bridge_span())
    soft_ellipse(g, decals[0][1], decals[0][2] - 4, decals[0][3] * 0.6, 20, 0.4)
    # crops in their rows, ripe clumps at the edge of the wheat
    for x0, y0, x1, y1, kind in FIELDS:
        if kind == FARM_T:
            for row, y in enumerate(range(int(y0 * P) + 24, int(y1 * P) - 2, 22)):
                for x in range(int(x0 * P) + 18, int(x1 * P) - 10, 24):
                    if rng.random() > 0.12:
                        decal(decals, "crop_cabbage" if row % 3 else "crop_turnip", x + rng.randint(-2, 2), y + rng.randint(-1, 1))
        else:
            for y in range(int(y0 * P) + 26, int(y1 * P) + 6, 15):
                for x in range(int(x0 * P) + 10, int(x1 * P) - 6, 17):
                    edge = x < x0 * P + 40 or x > x1 * P - 40 or y > y1 * P - 24 or y < y0 * P + 40
                    if edge and rng.random() > 0.2:
                        decal(decals, "wheat_clump", x + rng.randint(-4, 4), y + rng.randint(-3, 3))
    # lilies on still water, stones along the shores, a jetty on the lake
    for cx, cy, rx, ry, count in ((POND[0], POND[1], POND[2], POND[3], 9), (LAKE[0], LAKE[1], LAKE[2], LAKE[3], 22)):
        for _ in range(count):
            a, r = rng.uniform(0, 6.283), rng.uniform(0.3, 0.72)
            x, y = (cx + math.cos(a) * rx * r) * P, (cy + math.sin(a) * ry * r) * P
            if types[int(y), int(x)] == WATER_T:
                decal(decals, "lily_flower" if rng.random() < 0.3 else "lily_pad", x, y)
        for _ in range(int(rx * 2)):
            a = rng.uniform(0, 6.283)
            x, y = (cx + math.cos(a) * (rx + 0.1)) * P, (cy + math.sin(a) * (ry + 0.1)) * P
            if types[int(y), int(x)] in (BANK_T, WATER_T):
                decal(decals, "shore_rocks", x, y + 6)
    decal(decals, "dock", (float(river_center(121.6 * P)) + float(river_half(121.6 * P))) + 14, 122.6 * P, 96, 72)
    decal(decals, "dock", (LAKE[0] - 1.5) * P, (LAKE[1] + LAKE[3] + 0.6) * P, 96, 72)
    for _ in range(560):  # stones at the river's edge
        x, y = rng.randrange(8 * P, 26 * P), rng.randrange(28 * P, H - 40)
        if types[y, x] == BANK_T and abs(y - BRIDGE_Y) > 60:
            decal(decals, "shore_rocks", x, y + 6, 32, 13)
    return decals


def save_ground(g):
    """Ground maps (grey: layer, + 128 for the other copy, alpha: light), the graded
    textures, and a flat picture of the result for the small maps."""
    os.makedirs(os.path.join(OUT, "tex"), exist_ok=True)
    maps = np.stack([g.index.astype(np.uint8) + (g.patch > 0.5).astype(np.uint8) * 128,
                    (np.clip(np.round(g.light * 32) * 4, 0, 255)).astype(np.uint8)], axis=-1)
    for y0 in range(0, H, CHUNK):
        for x0 in range(0, W, CHUNK):
            with open(os.path.join(OUT, f"ground_{x0 // CHUNK}_{y0 // CHUNK}.dat"), "wb") as f:
                f.write(zlib.compress(maps[y0:y0 + CHUNK, x0:x0 + CHUNK].tobytes(), 9))
    flat = np.zeros((H, W, 3), np.float32)
    Y, X = np.mgrid[0:H, 0:W].astype(np.int32)
    for i, name in enumerate(LAYERS):
        tex = texture(name)
        packed = io.BytesIO()
        Image.fromarray(tex.astype(np.uint8), "RGB").save(packed, "WEBP", lossless=True, quality=100, method=6)
        with open(os.path.join(OUT, "tex", f"{i:02d}.dat"), "wb") as f:
            f.write(packed.getvalue())
        small = np.asarray(Image.fromarray(tex.astype(np.uint8), "RGB").resize((256, 256), Image.BOX), np.float32)
        here = g.index == i
        x, y = X[here], Y[here]
        second = g.patch[here] & (name != "farm_soil")
        flat[here] = np.where(second[:, None], small[(y + 101) % 256, (x + 147) % 256], small[y % 256, x % 256])
    flat[g.index == FOAM] = (132, 156, 150)
    return np.clip(flat * g.light[..., None], 0, 255).astype(np.uint8)


# ---------------------------------------------------------------------------
# props: Codex's sprites (tools/import_codex3.py), four texture pixels to one
# ---------------------------------------------------------------------------
PROPS_DIR = os.path.join(OUT, "props")
ORIGINS = {"fence_h": (16, 21), "fence_v": (6, 37), "well": (30, 66), "stall_red": (54, 91), "stall_slate": (54, 91)}
FLAT = ("bridge", "bridge_span", "dock", "lily_pad", "lily_flower", "shore_rocks", "wheat_clump", "crop_cabbage", "crop_turnip")
SIZES = {}


class Prop:
    def __init__(self, name):
        self.full = Image.open(os.path.join(PROPS_DIR, name + ".png")).convert("RGBA")
        self.w, self.h = SIZES[name]
        self.ox, self.oy = ORIGINS.get(name, (self.w // 2, self.h - 2))

    def image(self):
        return self.full.resize((self.w, self.h), Image.LANCZOS)


def build_props():
    with open(os.path.join(ROOT, "data", "maps", "prop_sizes.json")) as f:
        SIZES.update(json.load(f))
    return {n: Prop(n) for n in sorted(SIZES) if n not in FLAT and os.path.isfile(os.path.join(PROPS_DIR, n + ".png"))}


def foliage(items, props):
    """Grass growing up against walls, so no house stands on a ruled line."""
    rng = random.Random(9)
    for it in [i for i in items if i["s"] in BUILDING_NAMES]:
        half = props[it["s"]].w / 2 - 4
        door = DOOR_X.get(it["s"], 0)
        x = -half
        while x <= half:
            if abs(x - door) > 20 and rng.random() > 0.18:
                name = rng.choice(["tuft", "tuft_b", "tuft", "tuft_b", "blooms_0", "blooms_3"])
                items.append(dict(s=name, x=int(it["x"] + x + rng.uniform(-3, 3)), y=int(it["y"] + rng.uniform(1, 4))))
            x += 13
    across, down = wall_runs()
    for x0, x1, y in across:
        for x in range(x0 + 20, x1 - 10, 11):
            if rng.random() < 0.6:
                items.append(dict(s=rng.choice(["tuft", "tuft_b", "tuft", "tuft_b", "blooms_1"]), x=int(x + rng.uniform(-4, 4)), y=int(y + rng.uniform(2, 6))))
    for x, y0, y1 in down:
        for y in range(y0 + 22, y1 - 20, 13):
            for side in (-17, 17):
                if rng.random() < 0.5:
                    items.append(dict(s=rng.choice(["tuft", "tuft_b"]), x=int(x + side + rng.uniform(-3, 3)), y=int(y + rng.uniform(-4, 4))))


# ---------------------------------------------------------------------------
# placement (pixel positions are prop bases)
# ---------------------------------------------------------------------------
def tp(x, y):
    return [round(x * P), round(y * P)]


BUILDINGS = [  # sprite, base (tiles), id
    ("cottage", (43.1, 69.9), "home"),
    ("lodge", (39.5, 56.4), "lodge"),
    ("hall", (57.0, 53.4), "hall"),
    ("house_tile", (70.0, 71.4), None),
    ("house_stone", (64.6, 71.4), None),
    ("house_tile", (68.2, 64.4), None),
    ("house_stone", (45.6, 52.9), None),
    ("farmhouse", (95.0, 64.2), "farm"),
    ("shop", (51.5, 68.6), "shop"),
    ("forge", (66.5, 54.3), "forge"),
]
STATIC = [  # sprite, base (tiles)
    ("well", (56, 59.0)),
    # the market: both stalls stand on the cobbles, either side of the elder's door
    ("stall_red", (52.7, 56.6)), ("stall_slate", (59.3, 56.6)),
    ("lamp", (48.6, 56.6)), ("lamp", (62.0, 55.8)), ("lamp", (51.0, 62.8)), ("lamp", (61.0, 62.8)),
    ("lamp", (43.0, 59.2)), ("lamp", (70.0, 58.9)), ("lamp", (61.4, 70.2)),
    ("signpost", (53.6, 42.2)), ("signpost", (27.0, 59.0)), ("signpost", (76.0, 55.8)),
    ("barrel", (42.6, 56.3)), ("barrel", (43.2, 56.7)), ("crate", (36.4, 56.8)), ("crate", (63.3, 54.6)),
    ("barrel", (47.9, 53.2)), ("crate", (70.8, 64.8)), ("barrel", (62.4, 71.6)),
    ("haystack", (91.0, 59.4)), ("cart", (98.6, 60.0)), ("haystack", (99.4, 65.2)), ("crate", (90.4, 64.6)),
    ("barrel", (45.6, 69.4)), ("crate", (39.0, 70.6)),
    ("den", (90.0, 8.6)),
    ("pillar", (27.2, 9.4)), ("pillar_short", (33.4, 9.8)), ("pillar", (34.0, 15.2)), ("ruin_wall", (29.0, 16.6)),
    ("pillar_short", (25.6, 14.0)), ("rock", (31.6, 7.4)),
    # the smith's yard and the shop's doorstep
    ("furnace", (70.2, 55.2)), ("anvil", (68.4, 56.3)), ("barrel", (63.3, 55.3)),
    ("crate", (54.0, 68.9)), ("barrel", (49.0, 69.2)), ("lamp", (56.6, 68.4)),
    # the goblins' outpost, where the eastern roads meet
    ("tent_0", (130.6, 27.6)), ("tent_1", (128.8, 33.8)), ("campfire", (134.6, 29.0)), ("totem", (131.6, 24.6)),
    ("camp_watch", (142.6, 27.4)), ("spikes", (126.4, 31.2)), ("spikes", (126.4, 32.4)), ("spikes", (143.2, 29.6)), ("spikes", (143.2, 30.8)),
    ("crate", (133.0, 26.2)), ("barrel", (137.6, 26.4)), ("bones", (132.4, 34.4)),
    # the goblin camp, behind its own wall: the lord's hut at the back, his throne before it
    ("camp_great_hut", (189.0, 31.8)), ("camp_throne", (189.0, 34.9)), ("camp_drum", (186.2, 34.9)), ("camp_drum", (191.8, 34.9)),
    ("camp_hut_a", (178.6, 31.6)), ("camp_hut_b", (199.4, 31.8)), ("camp_hut_b", (176.8, 38.6)), ("camp_hut_a", (201.4, 38.8)),
    ("camp_hut_a", (178.4, 45.8)), ("camp_hut_b", (201.4, 45.8)), ("tent_0", (175.6, 34.6)), ("tent_1", (203.2, 34.4)),
    ("tent_1", (183.4, 29.6)), ("tent_0", (194.8, 29.4)), ("tent_0", (198.8, 42.4)), ("tent_1", (175.4, 42.0)),
    ("campfire", (183.6, 37.6)), ("campfire", (194.4, 37.6)), ("campfire", (196.4, 46.4)), ("cook_pot", (198.0, 47.6)),
    ("camp_cage", (182.4, 48.6)), ("camp_cage", (184.4, 48.7)), ("camp_loot", (195.0, 31.9)), ("camp_loot", (181.4, 45.0)),
    ("goblin_rack", (194.4, 48.4)), ("goblin_rack", (183.2, 32.2)), ("goblin_banner", (185.4, 32.4)), ("goblin_banner", (192.6, 32.4)),
    ("totem", (182.0, 41.8)), ("totem", (196.0, 41.8)), ("bones", (186.4, 43.6)), ("bones", (192.8, 36.6)), ("bones", (180.6, 35.2)),
    ("camp_skulls", (185.4, 53.0)), ("camp_skulls", (192.6, 53.0)), ("spikes", (182.4, 53.8)), ("spikes", (195.6, 53.8)),
    ("spikes", (181.2, 53.8)), ("spikes", (196.8, 53.8)), ("barrel", (203.6, 40.0)), ("crate", (176.2, 47.2)),
    ("thorns", (169.4, 34.0)), ("thorns", (169.0, 43.6)), ("thorns", (208.8, 37.4)), ("thorns", (209.0, 47.0)),
    ("dead_tree", (167.4, 39.0)), ("dead_tree", (176.4, 55.2)), ("dead_tree", (202.4, 55.4)), ("dead_tree", (209.6, 31.0)),
    ("broken_wagon", (172.4, 60.8)), ("milestone", (166.2, 59.6)), ("milestone", (143.8, 38.8)), ("milestone", (119.6, 45.0)),
    # the hunter's shelter in the autumn wood
    ("hunter_shelter", (187.0, 9.6)), ("campfire", (184.6, 12.4)), ("fallen_log", (188.4, 13.6)), ("autumn_oak", (181.2, 8.0)),
    ("autumn_oak", (192.0, 10.6)), ("stump", (182.6, 14.0)),
    # the standing stones
    ("altar", (190.0, 80.6)), ("standing_stone", (190.0, 76.0)), ("standing_stone", (195.0, 77.6)), ("standing_stone", (185.0, 77.6)),
    ("standing_stone", (196.8, 81.6)), ("standing_stone", (183.2, 81.6)), ("standing_stone", (194.8, 85.4)), ("standing_stone", (185.2, 85.4)),
    # the fallen watch
    ("ruin_tower", (200.8, 109.0)), ("ruin_arch", (190.6, 114.6)), ("cliff_rock", (206.6, 111.4)), ("boulders", (189.0, 107.4)),
    ("boulders", (203.0, 117.8)), ("ruin_wall", (202.0, 115.6)), ("ruin_wall", (193.6, 119.4)), ("camp_loot", (192.2, 109.8)), ("campfire", (198.8, 113.6)),
    ("cliff_rock", (187.4, 121.0)),
    # the hollow of the great mushrooms
    ("great_oak", (150.6, 117.4)), ("giant_mushrooms", (145.4, 118.6)), ("giant_mushrooms", (155.8, 119.2)), ("giant_mushrooms", (153.4, 127.2)),
    ("giant_mushrooms", (143.6, 125.4)), ("giant_log", (148.0, 126.6)), ("giant_log", (157.4, 124.6)), ("foxgloves", (147.2, 119.2)),
    ("foxgloves", (153.2, 118.4)), ("foxgloves", (145.0, 122.4)), ("foxgloves", (156.6, 121.0)), ("foxgloves", (151.4, 125.8)),
    # Hale mill
    ("windmill", (85.0, 118.6)), ("beehives", (79.0, 116.8)), ("beehives", (79.2, 119.2)), ("cart", (89.0, 118.8)), ("haystack", (90.0, 121.4)),
    ("crate", (82.0, 118.8)), ("barrel", (81.2, 118.6)), ("signpost", (84.4, 104.6)), ("scarecrow", (95.4, 115.4)), ("shrine", (90.6, 104.4)),
    # the old graveyard
    ("ruin_arch", (51.0, 116.8)), ("altar", (51.0, 126.4)), ("dead_tree", (43.6, 121.0)), ("dead_tree", (58.6, 124.6)), ("dead_tree", (45.4, 127.6)),
    ("graves", (46.4, 119.8)), ("graves", (46.0, 122.4)), ("graves", (46.8, 125.0)), ("graves", (55.8, 119.6)), ("graves", (56.2, 122.2)),
    ("graves", (55.4, 125.2)), ("pillar_short", (48.4, 126.6)), ("pillar", (53.6, 126.6)), ("shrine", (39.8, 104.4)), ("lamp", (49.0, 118.2)),
    # the fishers' hut on the Wend
    ("fishing_hut", (31.0, 119.6)), ("willow", (26.4, 114.6)), ("willow", (27.0, 128.4)), ("barrel", (28.2, 120.0)), ("crate", (33.8, 120.0)),
    ("fallen_log", (33.4, 123.6)),
    # willows and landmarks about the older land
    ("willow", (22.8, 45.6)), ("willow", (24.8, 72.0)), ("willow", (93.4, 53.4)), ("willow", (103.6, 53.2)), ("willow", (119.4, 72.2)),
    ("willow", (136.8, 73.4)), ("boulders", (148.0, 57.0)), ("boulders", (112.0, 62.0)), ("shrine", (110.6, 49.4)), ("cliff_rock", (164.6, 60.4)),
    # the Ancient Beast Den
    ("cave", (151.0, 6.4)), ("totem", (143.6, 9.0)), ("totem", (158.6, 9.0)), ("bones", (146.0, 8.6)),
    ("bones", (156.4, 10.4)), ("bones", (147.6, 16.4)), ("rock", (142.4, 14.6)), ("rock", (160.0, 15.0)),
    # caves, the broken hamlet and the hills
    ("cave", (104.0, 87.6)), ("cave", (159.0, 61.0)), ("campfire", (101.0, 90.5)),
    ("hut_ruin_0", (33.0, 88.0)), ("hut_ruin_1", (43.5, 85.5)), ("hut_ruin_1", (28.0, 96.0)), ("hut_ruin_0", (41.0, 97.5)),
    ("ruin_wall", (37.0, 93.6)), ("pillar_short", (46.0, 93.0)), ("cart", (38.0, 84.0)), ("fallen_log", (47.0, 99.0)),
    ("hut_ruin_0", (60.0, 33.0)),
    # village comforts, the farm and the goblins' things
    ("bench", (53.2, 61.9)), ("bench", (58.8, 61.9)), ("notice_board", (52.4, 54.0)),
    ("flower_box", (59.9, 53.5)), ("flower_box", (54.1, 53.5)), ("scarecrow", (77.6, 65.4)),
    ("goblin_banner", (133.2, 24.6)), ("goblin_rack", (141.6, 32.0)), ("cook_pot", (132.4, 30.4)),
]
# The palisade round Ashbrook, in pixels. The north and south roads go through
# gatehouses; the west and east roads pass between two towers.
WALL_X, WALL_Y = (1092, 2338), (1530, 2436)
GATES = ((1600, 1530), (1950, 2436))
GAPS = ((1092, 1938), (2338, 1838))
GAP_UP, GAP_DOWN = 36, 186  # from the road to the towers' feet: the near one must not hide the road


def wall_runs():
    """The straight stretches: (x0, x1, y) across and (x, y0, y1) down."""
    across, down = [], []
    for gx, y in GATES:
        across += [(WALL_X[0], gx - 74, y), (gx + 74, WALL_X[1], y)]
    for x, road in GAPS:
        down += [(x, WALL_Y[0], road - GAP_UP), (x, road + GAP_DOWN, WALL_Y[1])]
    return across, down


def wall_solids():
    """What nobody can walk through: x, y, w, h."""
    across, down = wall_runs()
    out = [[x0, y - 14, x1 - x0, 13] for x0, x1, y in across] + [[x - 11, y0 - 10, 22, y1 - y0 + 10] for x, y0, y1 in down]
    for gx, y in GATES:
        out += [[gx - 80, y - 18, 58, 17], [gx + 22, y - 18, 58, 17]]
    towers = [(x, y) for x in WALL_X for y in WALL_Y] + [(x, road + d) for x, road in GAPS for d in (-GAP_UP, GAP_DOWN)]
    return out + [[x - 22, y - 20, 44, 19] for x, y in towers]


# The goblins' stockade has one gate, to the south.

def camp_runs():
    """The straight stretches: (x0, x1, y) across and (x, y0, y1) down."""
    return ([(CAMP_X[0], CAMP_X[1], CAMP_Y[0]), (CAMP_X[0], CAMP_GATE - 60, CAMP_Y[1]), (CAMP_GATE + 60, CAMP_X[1], CAMP_Y[1])],
            [(x, CAMP_Y[0], CAMP_Y[1]) for x in CAMP_X])


def camp_solids():
    across, down = camp_runs()
    out = [[x0, y - 14, x1 - x0, 13] for x0, x1, y in across] + [[x - 11, y0 - 10, 22, y1 - y0 + 10] for x, y0, y1 in down]
    return out + [[CAMP_GATE + side * 52 - 19, CAMP_Y[1] - 14, 38, 16] for side in (-1, 1)]


def by_camp(x, y, room):
    return CAMP_X[0] - room < x < CAMP_X[1] + room and CAMP_Y[0] - room < y < CAMP_Y[1] + room * 1.7


def wall_wards():
    """Across every way in, for monsters only: x, y, w, h."""
    return [[gx - 24, y - 16, 48, 14] for gx, y in GATES] + [[x - 10, road - GAP_UP - 10, 20, GAP_UP + GAP_DOWN + 10] for x, road in GAPS]


def border_runs():
    """The palisade on either side of the king's road: (x, y0, y1)."""
    x, road = BORDER
    return [(x, road - 260, road - GAP_UP), (x, road + GAP_DOWN, road + 400)]


def border_solids():
    x, road = BORDER
    return [[x - 11, y0 - 10, 22, y1 - y0 + 10] for x, y0, y1 in border_runs()] + [[x - 22, road + d - 20, 44, 19] for d in (-GAP_UP, GAP_DOWN)]


BORDER_THINGS = [  # sprite, tiles
    ("lamp", (207.4, 63.4)), ("lamp", (211.4, 63.4)), ("signpost", (205.6, 63.2)), ("milestone", (213.6, 63.4)), ("crate", (207.6, 69.6)),
    ("barrel", (206.7, 69.9)), ("campfire", (205.2, 68.6)), ("bench", (205.2, 67.4)),
]


def lay_the_kings_road(items, gather):
    """Takes away what grew where the road runs now, and sets up the border."""
    def off(x, y):
        return min(float(seg_dist(np.array(float(x)), np.array(float(y)), a * P, b * P, c * P, d * P))
                   for (a, b), (c, d) in zip(KINGS_ROAD[5:], KINGS_ROAD[6:])) - LATER_ROADS[0][1] * P

    named = {(n, round(x * P), round(y * P)) for n, (x, y) in STATIC}
    bx, by = BORDER

    def there(it):
        n, x, y = it["s"], it["x"], it["y"]
        if x < KINGS_ROAD[5][0] * P or (n, x, y) in named:
            return False
        if x > bx - 150 and by - 90 < y < by + 260 and n.startswith(TREES_IN_WAY):
            return True
        if any(abs(x - wx) < 34 and y0 - 30 < y < y1 + 30 for wx, y0, y1 in border_runs()):
            return True
        if any(math.hypot(x - sx * P, y - sy * P) < 44 for _, (sx, sy) in BORDER_THINGS):
            return True
        far = off(x, y)
        if not n.startswith(TREES_IN_WAY):
            return far < 8
        south = off(x, y - 60) < far  # a crown there would hide the road
        return far < (104 if south and x > 180 * P else 26)
    gone = [it for it in items if there(it)]
    print("cleared for the king's road: %d things; gather spots on it: %s" % (len(gone), [g for g in gather if off(g[1], g[2]) < 14]))
    items[:] = [it for it in items if not there(it)]
    print("landmarks close to it:", [(n, x, y) for n, x, y in named if off(x, y) < 16])
    for x, y0, y1 in border_runs():
        items.extend(dict(s="wall_v", x=x, y=y) for y in range(y0 + 17, y1 - 4 if y1 < by else y1 + 2, 17))
    items.extend(dict(s="wall_tower", x=bx, y=by + d) for d in (-GAP_UP, GAP_DOWN))
    items.extend(dict(s=n, x=round(x * P), y=round(y * P)) for n, (x, y) in BORDER_THINGS)


def clear_ways_in(items):
    """Nothing grows where the gates close, or where their doors stand open."""
    def there(it):
        solid = it["s"].startswith(TREES_IN_WAY) and not it["s"].startswith("wall")
        side = any(abs(it["x"] - x) < 118 and road - GAP_UP - 14 < it["y"] < road + GAP_DOWN + 14 for x, road in GAPS)
        front = any(abs(it["x"] - gx) < 40 and abs(it["y"] - y) < 60 for gx, y in GATES)
        return solid and (side or front)
    gone = [it for it in items if there(it)]
    print("cleared from the gateways:", [(it["s"], it["x"], it["y"]) for it in gone])
    items[:] = [it for it in items if not there(it)]


TREES_IN_WAY = ("oak", "pine", "birch", "autumn", "dead_tree", "willow", "great_oak", "tree", "bush", "rock", "boulder", "stump", "log")
BUILDING_NAMES = ("cottage", "lodge", "hall", "house_tile", "house_stone", "farmhouse", "shop", "forge")
WILD_HOUSES = ("camp_hut_a", "camp_hut_b", "camp_great_hut", "windmill", "fishing_hut", "ruin_tower", "cliff_rock")
WILD_TREES = ("autumn_oak", "dead_tree", "great_oak", "willow")
# where each door stands, in pixels from the middle of the building
DOOR_X = {"cottage": 0, "lodge": -2, "hall": 0, "house_tile": 0, "house_stone": -3, "farmhouse": 0, "shop": -2, "forge": -34,
          }
NPCS = {  # id -> standing spot (tiles)
    "mother": (45.6, 70.9), "hunter": (42.4, 58.0), "elder": (56.2, 54.6), "farmer": (80.5, 59.375),
    "villager_1": (60.2, 63.8), "villager_2": (55.2, 64.4), "villager_3": (67.8, 58.3),
    "shopkeeper": (51.6, 70.3), "blacksmith": (65.9, 56.4),
}
PLAYER_START = (42.6, 71.0)
CHESTS = [  # id, tiles
    ("ruins", 24.8, 9.6), ("den_of_wolves", 93.6, 9.6), ("hamlet", 34.6, 90.6), ("hills_cave", 106.6, 89.6),
    ("lake_cave", 162.0, 63.0), ("goblin_hoard", 197.0, 32.8), ("pond", 102.6, 48.6), ("hills", 68.0, 101.5),
    ("grove", 113.0, 9.0), ("outpost", 129.6, 30.2), ("hunter", 190.0, 8.4), ("stones", 187.6, 82.4), ("watch", 203.6, 111.6),
    ("hollow", 148.2, 114.6), ("graveyard", 53.4, 124.6),
]
ENEMY_ZONES = [  # enemy, rect (tiles x0, y0, x1, y1), count, level range
    ("green_slime", (34, 33, 50, 45), 7, (1, 2)),
    ("green_slime", (58, 37, 72, 46), 5, (1, 3)),
    ("green_slime", (24, 20, 34, 27), 3, (2, 3)),
    ("wild_boar", (76, 36, 100, 47), 5, (2, 4)),
    ("wild_boar", (100, 44, 106, 58), 2, (3, 4)),
    ("forest_wolf", (80, 6, 98, 21), 5, (3, 4)),
    ("forest_wolf", (64, 12, 78, 22), 3, (1, 2)),  # young ones, for First Blood
    ("goblin_scout", (110, 36, 126, 46), 3, (4, 5)),
    ("goblin_scout", (126, 22, 145, 38), 4, (4, 6)),
    ("goblin_warrior", (130, 25, 141, 34), 2, (5, 6)),
    ("forest_guardian", (110, 7, 123, 19), 3, (8, 9)),
    ("ancient_beast", (146, 11, 156, 16), 1, (8, 8)),
    ("green_slime", (56, 80, 72, 92), 4, (2, 3)),
    ("wild_boar", (112, 56, 122, 68), 4, (3, 4)),
    ("forest_wolf", (136, 74, 156, 86), 4, (4, 5)),
    ("goblin_scout", (96, 90, 108, 99), 3, (4, 6)),
    ("goblin_warrior", (148, 66, 162, 72), 2, (6, 7)),
    ("wild_boar", (72, 90, 90, 100), 3, (3, 4)),
    ("green_slime", (26, 86, 46, 100), 4, (2, 4)),
    # the goblin camp: guards at the gate, more round the fires, the lord by his throne
    ("goblin_scout", (178, 53, 200, 60), 3, (5, 7)),
    ("goblin_warrior", (183, 42, 195, 49), 3, (6, 8)),
    ("goblin_scout", (175, 36, 185, 48), 3, (6, 8)),
    ("goblin_scout", (193, 36, 204, 48), 3, (6, 8)),
    ("goblin_warrior", (176, 33, 202, 41), 4, (7, 8)),
    ("goblin_lord", (184, 36, 194, 42), 1, (8, 8)),
    # the wider land
    ("forest_wolf", (176, 6, 197, 16), 5, (6, 8)),
    ("forest_wolf", (150, 40, 168, 56), 4, (5, 6)),
    ("wild_boar", (174, 62, 186, 74), 4, (6, 7)),
    ("forest_guardian", (184, 74, 197, 88), 3, (9, 10)),
    ("goblin_warrior", (188, 106, 204, 119), 4, (8, 10)),
    ("goblin_scout", (188, 106, 204, 119), 3, (8, 9)),
    ("green_slime", (142, 114, 159, 130), 7, (6, 8)),
    ("forest_guardian", (143, 116, 158, 128), 1, (9, 9)),
    ("wild_boar", (88, 104, 106, 126), 4, (4, 6)),
    ("forest_wolf", (43, 116, 60, 130), 5, (5, 7)),
    ("green_slime", (26, 104, 42, 130), 5, (3, 5)),
    ("forest_wolf", (124, 100, 136, 114), 3, (5, 7)),
]
AREAS = [  # name, rect (tiles); first match wins
    ("Ashbrook", (34, 47, 73.2, 76.5)),
    ("Hale Farm", (73.2, 52, 104, 74)),
    ("Ancient Beast Den", (139, 0, 165, 20)),
    ("Goblin Outpost", (122, 20, 148, 42)),
    ("Goblin Camp", (170, 22, 209, 60)),
    ("The King's Border", (203, 60, 216, 73)),
    ("Autumn Wood", (168, 2, 212, 22)),
    ("Standing Stones", (180, 71, 201, 91)),
    ("The Fallen Watch", (185, 100, 209, 123)),
    ("Mushroom Hollow", (138, 110, 163, 134)),
    ("Hale Mill", (74, 107, 104, 127)),
    ("Old Graveyard", (41, 114, 62, 131)),
    ("Fishers' Bank", (18, 110, 40, 131)),
    ("Guardian Grove", (105, 4, 127, 22)),
    ("Copper Hills", (60, 83, 114, 106)),
    ("Broken Hamlet", (22, 80, 52, 104)),
    ("Mirror Lake", (116, 62, 142, 78)),
    ("Eastern Wilds", (106, 24, TW, 104)),
    ("Old Forest Ruins", (22, 4, 38, 20)),
    ("Wolf Territory", (76, 2, 106, 24)),
    ("The River Wend", (10, 26, 26, 78)),
    ("Southern Reaches", (0, 104, TW, TH)),
    ("Southern Grasslands", (20, 26, 108, 52)),
    ("Greenfield Forest", (0, 0, TW, TH)),
]

# collision footprints relative to each prop's base: ("rect", x, y, w, h) or ("circle", r, dy)
FOOTPRINTS = {
    "oak": ("circle", 9, -3), "pine": ("circle", 7, -3), "bush": ("circle", 10, -6), "bush_berry": ("circle", 10, -6),
    "rock": ("rect", -18, -14, 36, 13), "rock_small": ("circle", 8, -5),  # no "stump": they are stepped over
    "fence_h": ("rect", -16, -8, 32, 7), "fence_v": ("rect", -4, -34, 8, 34),
    "well": ("circle", 21, -8), "stall_red": ("rect", -49, -30, 98, 28), "stall_slate": ("rect", -49, -30, 98, 28),
    "signpost": ("circle", 4, -2), "lamp": ("circle", 4, -2), "barrel": ("circle", 8, -4), "crate": ("rect", -10, -16, 20, 15),
    "haystack": ("rect", -20, -18, 40, 16), "cart": ("rect", -28, -20, 56, 16), "pillar": ("rect", -10, -14, 20, 12),
    "pillar_short": ("rect", -10, -14, 20, 12), "ruin_wall": ("rect", -34, -16, 68, 14), "den": ("rect", -60, -40, 120, 36),
    "tent": ("rect", -30, -26, 60, 24), "campfire": ("circle", 12, -6), "totem": ("circle", 6, -3), "spikes": ("rect", -16, -14, 32, 12),
    "anvil": ("rect", -13, -12, 26, 10), "furnace": ("rect", -24, -34, 48, 32), "cave": ("rect", -70, -56, 140, 52),
    "hut": ("rect", -48, -40, 96, 36), "fallen_log": ("rect", -30, -12, 60, 10), "mushrooms": None, "blooms": None, "bones": None,
    "bench": ("rect", -26, -14, 52, 12), "notice_board": ("rect", -14, -8, 28, 7), "flower_box": ("rect", -15, -7, 30, 6),
    "scarecrow": ("circle", 5, -3), "goblin": ("rect", -14, -8, 28, 7), "cook": ("circle", 12, -6),
    "camp_wall_h": None, "camp_wall_h2": None, "camp_wall_v": None, "camp_gate": None,  # see camp_solids()
    "camp_watch": ("rect", -30, -26, 60, 24), "camp_hut_a": ("rect", -46, -44, 92, 40), "camp_hut_b": ("rect", -48, -42, 96, 38),
    "camp_great_hut": ("rect", -88, -64, 176, 58), "camp_throne": ("rect", -31, -22, 62, 20), "camp_cage": ("rect", -25, -20, 50, 18),
    "camp_drum": ("circle", 13, -8), "camp_loot": ("rect", -28, -18, 56, 16), "camp_skulls": ("rect", -18, -12, 36, 10),
    "altar": ("rect", -41, -20, 82, 18), "autumn_oak": ("circle", 10, -3), "dead_tree": ("circle", 10, -3), "great_oak": ("rect", -34, -26, 68, 24),
    "willow": ("circle", 11, -5), "beehives": ("rect", -36, -16, 72, 14), "boulders": ("rect", -38, -26, 76, 24),
    "broken_wagon": ("rect", -44, -24, 88, 21), "cliff_rock": ("rect", -58, -44, 116, 41), "ferns": None, "foxgloves": None, "sunflowers": None,
    "fishing_hut": ("rect", -58, -48, 116, 44), "giant_log": ("rect", -60, -20, 120, 17), "giant_mushrooms": ("rect", -20, -12, 40, 10),
    "graves": ("rect", -32, -11, 64, 9), "hunter_shelter": ("rect", -36, -26, 72, 23), "milestone": ("rect", -9, -8, 18, 7),
    "ruin_tower": ("rect", -70, -52, 140, 49), "shrine": ("rect", -19, -14, 38, 12), "standing_stone": ("rect", -18, -14, 36, 12),
    "thorns": ("circle", 14, -8), "windmill": ("rect", -52, -44, 104, 41),
    "wall_h": None, "wall_v": None, "wall_gate": None, "wall_tower": None,  # see wall_solids()
    "log_pile": ("rect", -18, -12, 36, 10), "herb": None, "tuft": None, "tuft_b": None, "reeds": None,
}
TALL = ("camp_wall", "camp_watch", "camp_hut", "camp_great", "camp_throne", "camp_cage", "autumn", "dead_tree", "great_oak", "willow", "broken_wagon", "cliff",
        "fishing", "ruin_", "shrine", "standing", "windmill", "hunter", "boulders", "scarecrow", "goblin", "notice", "oak", "pine", "cottage", "lodge", "hall", "house", "farmhouse", "den", "well", "stall", "shop", "forge", "cave", "furnace", "tent", "totem", "wall_h", "wall_v", "wall_tower")


def footprint(name, props):
    if name == "ruin_arch":  # its two legs, added as walls in main()
        return None
    key = name.split("_")[0] if name.startswith(("oak", "pine", "tent", "hut", "blooms", "goblin", "cook")) else name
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
    # the palisade
    across, down = wall_runs()
    for x0, x1, y in across:
        length = props["wall_h"].w
        x = x0
        while x < x1:
            add("wall_h", min(x, x1 - length) + length / 2, y - 1)
            x += length
        blocked.extend((x, y - 10, 46) for x in range(x0, x1, 40))
    for x, y0, y1 in down:
        for y in range(y0 + 17, y1 - 4, 17):
            add("wall_v", x, y)
        blocked.extend((x, y, 40) for y in range(y0, y1, 36))
    for x, y in GATES:
        add("wall_gate", x, y)
        blocked.extend([(x, y + 60, 110), (x, y - 60, 90)])
    for x in WALL_X:
        for y in WALL_Y:
            add("wall_tower", x, y + 3)
            blocked.append((x, y, 60))
    for x, road in GAPS:
        for y in (road - GAP_UP, road + GAP_DOWN):
            add("wall_tower", x, y)
            blocked.append((x, y, 60))
    # the goblins' stockade: its skulls look outward on every side
    across, down = camp_runs()
    for x0, x1, y in across:
        length, turn = props["camp_wall_h"].w, 0
        x = x0
        while x < x1:
            add("camp_wall_h2" if turn % 2 else "camp_wall_h", min(x, x1 - length) + length / 2, y - 1)
            x += length
            turn += 1
    for x, y0, y1 in down:
        for y in range(y0 + 17, y1 + 2, 17):
            add("camp_wall_v", x, y)
    add("camp_gate", CAMP_GATE, CAMP_Y[1] + 2)
    for x in CAMP_X:
        for y in CAMP_Y:
            add("camp_watch", x, y + 6)
    # sunflowers in rows beside the mill
    for row in range(7):
        for col in range(13):
            add("sunflowers", (75.0 + col * 0.92 + (row % 2) * 0.4) * P + rng.uniform(-4, 4), (122.6 + row * 0.62) * P + rng.uniform(-3, 3))
    blocked.extend(((75 + i) * P, (122.6 + j) * P, 40) for i in range(0, 13, 2) for j in range(0, 5, 2))
    # fences around the fields, with a gate where the farm lane enters
    for x0, y0, x1, y1 in ((73.6, 60.1, 90.4, 70.4), (36.2, 66.0, 40.2, 70.0), (90.6, 111.6, 100.4, 119.4)):
        x = x0 * P + 16
        while x < x1 * P - 8:
            gate = abs(x - 82 * P) < 34 and y0 > 60
            if not gate:
                add("fence_h", x, y0 * P)
            add("fence_h", x, y1 * P)
            x += 32
        y = y0 * P + 36
        while y < y1 * P + 6:
            if x0 < 73:  # the farm's west side is the palisade itself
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
    for gx, gy in ((172, 24), (178, 17), (62, 124), (110, 118), (134, 128), (166, 112), (180, 96), (40, 126), (206, 86), (76, 108)):
        gather.append(("wood", gx * P, gy * P))
    for hx, hy in ((187.0, 78.4), (193.4, 83.6), (146.6, 123.8), (154.6, 122.8), (151.6, 129.0), (48.8, 121.0), (53.4, 121.4), (32.0, 126.0),
                   (182.8, 11.4), (28.6, 117.6)):
        gather.append(("herb", hx * P, hy * P))
    for ox_, oy_ in ((191.6, 105.6), (203.8, 112.6), (199.4, 119.0), (190.0, 118.0), (205.6, 115.0), (171, 62.8)):
        gather.append(("iron", ox_ * P, oy_ * P))
    for ox_, oy_ in ((99, 86.5), (108.5, 93), (101, 96), (155, 66.5), (164, 67), (127, 41)):
        gather.append(("iron", ox_ * P, oy_ * P))
    for _, x, y in CHESTS:
        blocked.append((x * P, y * P, 36))
    for kind, x, y in gather:
        blocked.append((x, y, 30))
    blocked.append(((LAKE[0] - 1.5) * P, (LAKE[1] + LAKE[3] + 1.2) * P, 90))  # the jetty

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

    def hides_a_door(x, y):
        """Would a tree's crown cover a doorstep, a villager or the player's start?"""
        return any(abs(x - bx * P) < 120 and 0 < y - by * P < 200 for _, (bx, by), _ in BUILDINGS) or \
            any(abs(x - nx * P) < 64 and 0 < y - ny * P < 140 for nx, ny in list(NPCS.values()) + [PLAYER_START])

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
            if by_camp(x, y, 70):
                continue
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
            if hides_a_door(x, y):
                continue
            autumn = x > 164 * P and y < 24 * P
            if autumn and rng.random() < 0.38 or not autumn and not in_village and t != FOREST_T and rng.random() < 0.07:
                name = "autumn_oak"
            elif math.hypot(x / P - GRAVES[0], y / P - GRAVES[1]) < 13 and rng.random() < 0.6:
                name = "dead_tree"
            add(name, x, y)
            blocked.append((x, y, 14))
    # undergrowth: bushes, rocks, stumps, grass tufts, reeds by the water
    for _ in range(4950):
        x, y = rng.uniform(64, W - 64), rng.uniform(64, H - 64)
        t = at(x, y)
        r = rng.random()
        if by_camp(x, y, 26):
            continue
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
            small = rng.choice(["mushrooms", "ferns"]) if t == FOREST_T else f"blooms_{rng.randrange(4)}"
            if t != FOREST_T and x > 60 * P and rng.random() < 0.12:
                small = "foxgloves"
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


def maps(full, index, items, decals, props):
    """The world map and the corner map: the real ground with the real trees and
    buildings on it, shrunk."""
    # single blades and pebbles turn to noise when shrunk: calm them first, and
    # lift the roads so they can be followed at a glance
    calm = np.asarray(Image.fromarray(full, "RGB").filter(ImageFilter.GaussianBlur(5)), np.float32)
    road = Image.fromarray((np.isin(index, (LAYERS.index("dirt_road"),)) * 150).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))
    k = np.asarray(road, np.float32)[..., None] / 255
    calm = calm * (1 - k) + np.array([168, 128, 82], np.float32) * k
    img = Image.fromarray(np.clip(calm, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    for name, cx, bottom, w, h in decals:
        d = Image.open(os.path.join(PROPS_DIR, name + ".png")).convert("RGBA").resize((w, h), Image.LANCZOS)
        x, y = int(cx - w / 2), int(bottom - h)
        img.alpha_composite(d, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    cache = {}
    for it in sorted(items, key=lambda i: i["y"]):
        p = props[it["s"]]
        if it["s"] not in cache:
            cache[it["s"]] = p.image()
        x, y = it["x"] - p.ox, it["y"] - p.oy
        img.alpha_composite(cache[it["s"]], (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    img = ImageEnhance.Brightness(img.convert("RGB")).enhance(1.3)
    big = img.resize((W // 3, H // 3), Image.LANCZOS)
    a = np.asarray(big, np.float32)  # darken toward the edges, like an old chart
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    edge = np.minimum.reduce([xx, yy, a.shape[1] - 1 - xx, a.shape[0] - 1 - yy]).astype(np.float32)
    a = a * (0.66 + 0.34 * np.clip(edge / 80.0, 0, 1))[:, :, None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT, "worldmap.png"))
    img.resize((W // 4, H // 4), Image.LANCZOS).save(os.path.join(OUT, "minimap.png"))


def arch_legs(items):
    return [[it["x"] + dx, it["y"] - 14, 34, 12] for it in items if it["s"] == "ruin_arch" for dx in (-58, 24)]


def main():
    ground, types = build_ground()
    props = build_props()
    sprites = {}
    for name, p in props.items():
        sprites[name] = {"w": p.w, "h": p.h, "ox": p.ox, "oy": p.oy,
                         "tall": name.startswith(TALL)}
    items, gather = place_world(props, before_the_road(types))
    foliage(items, props)
    clear_ways_in(items)
    lay_the_kings_road(items, gather)
    decals = dress_ground(ground, types, items, props)
    full = save_ground(ground)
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
        "decals": decals,
        "gather": [{"kind": k, "x": round(x), "y": round(y)} for k, x, y in gather],
        "chests": [{"id": i, "x": round(x * P), "y": round(y * P)} for i, x, y in CHESTS],
        "water": water_colliders(types),
        "bridge_rails": [[round(BRIDGE[0]), round(BRIDGE[1]), round(BRIDGE[2]), 7],
                         [round(BRIDGE[0]), round(BRIDGE[1] + BRIDGE[3] - 7), round(BRIDGE[2]), 7]],
        "enemy_zones": [{"enemy": e, "rect": [x0 * P, y0 * P, (x1 - x0) * P, (y1 - y0) * P], "count": c, "level": list(lv)}
                        for e, (x0, y0, x1, y1), c, lv in ENEMY_ZONES],
        "areas": [{"name": n, "rect": [x0 * P, y0 * P, (x1 - x0) * P, (y1 - y0) * P]} for n, (x0, y0, x1, y1) in AREAS],
        "walls": wall_solids() + camp_solids() + border_solids() + arch_legs(items), "wards": wall_wards(),
        "gates": {"front": [list(g) for g in GATES], "side": [[x, road - GAP_UP, road + GAP_DOWN] for x, road in GAPS]},
        "kings_road": [tp(*p) for p in KINGS_ROAD], "border": list(BORDER),
        "safe_zone": [33 * P, 45 * P, 73 * P, 32.5 * P],
    }
    path = os.path.join(ROOT, "data", "maps", "greenfield.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, separators=(",", ":"))
    maps(full, ground.index, items, decals, props)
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
