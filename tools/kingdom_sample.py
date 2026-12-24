"""A sample of the next map, the Kingdom of Valedorn (docs/KINGDOM_PLAN.md): how
its lands and its city could lie. Put together from art the game already has, so
it shows the layout, not the finished look.

    python3 tools/kingdom_sample.py

Writes docs/samples/kingdom_plain.png. It is only a picture: nothing of it is in the
game. docs/samples/kingdom_layout.png is the same with the names on it.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

import gen_world as g

W, H = 2592, 1665
WALLS = os.path.join(g.ROOT, "hero_source", "kingdom_walls")
OUT = os.path.join(g.ROOT, "docs", "samples")
CITY = (760, 440, 1840, 1300)  # inside its walls
MID = ((CITY[0] + CITY[2]) // 2, (CITY[1] + CITY[3]) // 2)
FIELDS, ASH, RIDGE, FEN, CROWN = range(5)
SITES = [(330, 800, FIELDS), (420, 300, FIELDS), (380, 1330, FIELDS), (1240, 60, ASH), (760, 60, ASH), (1750, 90, ASH), (2350, 420, RIDGE), (2360, 850, RIDGE),
         (1150, 1600, FEN), (800, 1580, FEN), (1560, 1590, FEN), (2200, 1450, CROWN), (2450, 1560, CROWN)]
ROADS = [  # the king's road comes in from the west, from Ashbrook
    [(-20, 870), (180, 850), (420, 880), (600, 868), (760, 870)],
    [(1300, 440), (1290, 330), (1220, 240), (1260, 120), (1330, 40)],
    [(1840, 870), (1960, 860), (2100, 800), (2240, 830), (2400, 760), (2480, 640)],
    [(1300, 1300), (1310, 1400), (1220, 1470), (1240, 1580)],
    [(2100, 800), (2080, 960), (2150, 1120), (2130, 1260), (2220, 1400)],
    [(420, 880), (400, 700), (430, 520), (400, 330)], [(420, 880), (380, 1060), (420, 1240), (380, 1400)],
]
STREETS = [[(760, 870), (1840, 870)], [(1300, 760), (1300, 1300)], [(960, 700), (960, 1220)], [(1650, 700), (1650, 1220)],
           [(960, 1100), (1650, 1100)], [(960, 700), (1650, 700)]]
WHEAT = [(120, 960, 330, 1100), (90, 620, 330, 770), (130, 380, 320, 500), (140, 1300, 320, 1440)]
SOIL = [(120, 1150, 300, 1240)]
POOLS = [(980, 1500, 120, 46), (1440, 1480, 130, 50), (760, 1560, 110, 44), (1660, 1590, 120, 40), (1130, 1620, 90, 34)]
SCALE = 0.62  # of a prop's size in the game


def near(X, Y, lines):
    d = np.full(X.shape, 1e9)
    for pts in lines:
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            d = np.minimum(d, g.seg_dist(X, Y, ax, ay, bx, by))
    return d


def tex(name):
    return np.asarray(Image.fromarray(g.texture(name).astype(np.uint8)).resize((384, 384), Image.LANCZOS), np.float32)


def ground():
    Y, X = np.mgrid[0:H, 0:W].astype(np.float64)
    wx = X + (g.fbm2(X, Y, 260, 5) - 0.5) * 330 + (g.fbm2(X, Y, 40, 6, 2) - 0.5) * 60
    wy = Y + (g.fbm2(X, Y, 260, 8) - 0.5) * 330 + (g.fbm2(X, Y, 40, 9, 2) - 0.5) * 60
    d = np.stack([np.hypot(wx - x, (wy - y) * 1.1) for x, y, _ in SITES])
    land = np.array([k for _, _, k in SITES])[d.argmin(0)]
    fine = (g.fbm2(X, Y, 22, 11, 2) - 0.5) * 2
    broad = g.fbm2(X, Y, 120, 13)
    yi, xi = Y.astype(int) % 384, X.astype(int) % 384
    out = np.zeros((H, W, 3), np.float32)

    def lay(mask, name, tint=(1, 1, 1)):
        out[mask] = tex(name)[yi[mask], xi[mask]] * np.array(tint, np.float32)

    lay(land == FIELDS, "grass_meadow", (1.18, 1.14, 0.9))
    lay(land == ASH, "camp_dirt", (0.62, 0.52, 0.52))
    lay((land == ASH) & (broad > 0.56), "rocky_ground", (0.5, 0.45, 0.47))
    lay(land == RIDGE, "grass_forest", (1.0, 1.02, 1.05))
    lay((land == RIDGE) & (broad + fine * 0.04 > 0.44), "rocky_ground", (1.08, 1.1, 1.16))
    lay(land == FEN, "grass_grove", (0.72, 0.86, 0.68))
    lay((land == FEN) & (broad > 0.55), "grass_forest", (0.7, 0.85, 0.7))
    lay(land == CROWN, "grass_grove", (1.05, 0.98, 1.2))
    lay((land == CROWN) & (broad + fine * 0.05 > 0.5), "flagstone_ruin", (1.12, 1.06, 1.24))
    for boxes, name in ((WHEAT, "wheat_field"), (SOIL, "farm_soil")):
        for x0, y0, x1, y1 in boxes:
            lay((X > x0 + fine * 5) & (X < x1 + fine * 5) & (Y > y0 + fine * 5) & (Y < y1 + fine * 5), name, (1.15, 1.1, 1.0))
    # rivers of fire, and black water
    fire = np.abs(g.fbm2(X, Y, 170, 31, 2) - 0.5) * 2
    hot = (land == ASH) & (fire < 0.045 * np.clip((CITY[1] - 120 - Y) / 170, 0, 1)) & (near(X, Y, ROADS) > 34) & (X > 700)
    warm = np.asarray(Image.fromarray((hot * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(16)), np.float32) / 255
    for cx, cy, rx, ry in POOLS:
        e = np.hypot((X - cx) / rx, (Y - cy) / ry) + fine * 0.12
        lay(e < 1.12, "sand_shore", (0.6, 0.7, 0.55))
        lay(e < 1.0, "water_deep", (0.62, 0.95, 0.8))
    bank = np.abs(X - (560 + 60 * np.sin(Y / 210) + 24 * np.sin(Y / 77)))  # the River Wend's sister
    west = X < 740
    lay((bank < 30) & west, "sand_shore")
    lay((bank < 22) & west, "water_deep")
    lay((bank < 12) & west, "water_shallow")
    road = near(X, Y, ROADS) + fine * 3
    lay(road < 13, "dirt_road", (1.12, 1.08, 1.0))
    # the city: grass and gardens inside, cobbled streets and the market
    x0, y0, x1, y1 = CITY
    inside = (X > x0) & (X < x1) & (Y > y0) & (Y < y1)
    lay(inside, "grass_meadow", (1.05, 1.08, 1.0))
    street = near(X, Y, STREETS) + fine * 2
    lay(inside & (street < 21), "cobble", (1.08, 1.05, 1.02))
    lay(inside & (np.hypot((X - 1300), (Y - 930) * 1.25) + fine * 3 < 128), "cobble", (1.2, 1.16, 1.1))
    lay(inside & (np.abs(X - 1300) < 250) & (Y < 712), "flagstone_ruin", (1.35, 1.32, 1.28))
    light = 1.0 + (g.fbm2(X, Y, 300, 21) - 0.5) * 0.3
    out *= light[..., None]
    out[hot] = np.array([255, 150, 48], np.float32) * (0.75 + 0.5 * g.vnoise(X, Y, 6, 33)[hot])[:, None]
    out += warm[..., None] * np.array([150, 52, 10], np.float32) * ~hot[..., None]
    moat = np.minimum.reduce([X - x0, x1 - X, Y - y0, y1 - Y])
    out *= (1 - 0.45 * np.clip(1 - np.abs(moat + 6) / 26, 0, 1))[..., None]  # shade along the walls
    return np.clip(out, 0, 255).astype(np.uint8), land, road


class Scene:
    def __init__(self, base):
        self.img = Image.fromarray(base, "RGB").convert("RGBA")
        self.things = []
        self.cache = {}

    def art(self, name, k, tint, folder):
        key = (name, k, tint)
        if key not in self.cache:
            im = Image.open(os.path.join(folder, name + ".png")).convert("RGBA")
            im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
            if tint != (1, 1, 1):
                a = np.asarray(im, np.float32).copy()
                a[..., :3] = np.clip(a[..., :3] * np.array(tint, np.float32), 0, 255)
                im = Image.fromarray(a.astype(np.uint8), "RGBA")
            self.cache[key] = im
        return self.cache[key]

    def put(self, name, x, y, k=1.0, tint=(1, 1, 1), folder=g.PROPS_DIR, crop=None, layer=0):
        im = self.art(name, k * (SCALE / 4 if folder == g.PROPS_DIR else 1.0), tint, folder)
        if crop:
            im = im.crop(crop)
        self.things.append((layer, y, x, im))

    def paint(self):
        shade = Image.new("L", self.img.size, 0)
        for _, y, x, im in self.things:  # one soft shadow under each thing
            w = int(im.width * 0.8)
            if im.width > 14:
                s = Image.new("L", (w, max(4, w // 4)), 0)
                s.paste(110, (0, 0, *s.size))
                shade.paste(s, (int(x - w / 2 + 3), int(y - s.height * 0.6)), s)
        self.img.paste((8, 8, 14), (0, 0), shade.filter(ImageFilter.GaussianBlur(5)))
        for _, y, x, im in sorted(self.things, key=lambda t: (t[0], t[1])):
            self.img.paste(im, (int(x - im.width / 2), int(y - im.height)), im)


def walls(s):
    x0, y0, x1, y1 = CITY
    k = 0.46
    part = s.art("p_wallall", k, (1, 1, 1), WALLS)
    side = s.art("p_side", 0.42, (1, 1, 1), WALLS)
    for y, gx in ((y0, 1300), (y1, 1300)):
        x = x0
        while x < x1:
            w = min(part.width, x1 - x)
            s.put("p_wallall", x + w / 2, y, k, folder=WALLS, crop=(0, 0, int(w), part.height))
            x += w
        s.put("p_gate", gx, y + 5, 0.5, folder=WALLS)
    for x in (x0, x1):
        for a, b in ((y0, 838), (1050, y1)):
            y = a
            while y < b:
                h = min(30, b - y)
                top = 40 + (y - a) % (side.height - 80)
                s.put("p_side", x, y + h, 0.42, folder=WALLS, crop=(0, int(top), side.width, int(top + h)))
                y += h
        for y in (y0 + 6, 838, 1062, y1 + 8):
            s.put("p_tower", x, y, 0.5, folder=WALLS)


def city(s, rng):
    # the castle: its own wall and gate before the great hall, towers behind
    for x, y, k in ((1130, 585, 0.62), (1470, 585, 0.62), (1210, 560, 0.7), (1390, 560, 0.7)):
        s.put("p_tower", x, y, k, folder=WALLS)
    s.put("hall", 1300, 628, 2.35)
    for x in (1120, 1480):
        s.put("p_wallall", x, 690, 0.36, folder=WALLS, crop=(0, 0, 130, 70))
    s.put("p_gate", 1300, 694, 0.46, folder=WALLS)
    for x in (1050, 1550):
        s.put("p_tower", x, 696, 0.56, folder=WALLS)
    # numbered places, then houses along the streets
    for name, x, y, k in (("shop", 1090, 828, 1.15), ("house_tile", 1510, 828, 1.2), ("house_stone", 1090, 1066, 1.2), ("shop", 1500, 1066, 1.15),
                          ("forge", 1745, 1070, 1.3), ("hall", 850, 1075, 0.95), ("lodge", 1450, 1225, 1.35),
                          ("stall_red", 1238, 925, 1.0), ("stall_slate", 1362, 925, 1.0), ("stall_red", 1362, 985, 1.0), ("stall_slate", 1238, 985, 1.0),
                          ("well", 1300, 952, 1.1)):
        s.put(name, x, y, k)
    for x, y in ((845, 575), (930, 575), (1010, 660), (845, 670), (850, 815), (1600, 575), (1700, 575), (1780, 590), (1745, 680), (1750, 815), (845, 1200), (1040, 1215),
                 (1130, 1215), (1200, 1225), (1560, 1205), (1735, 1205), (1770, 960), (840, 950)):
        s.put(rng.choice(("house_tile", "house_stone", "cottage", "house_tile")), x, y, rng.uniform(0.95, 1.08))
    for x, y in ((1190, 860), (1410, 860), (1190, 1040), (1410, 1040), (990, 860), (1620, 860), (990, 1090), (1620, 1090), (1330, 1190), (1270, 1190)):
        s.put("lamp", x, y, 1.0)
    for x, y in ((905, 660), (800, 740), (1075, 1130), (1690, 640), (1800, 740), (900, 1240), (1000, 1000), (1580, 960), (1800, 1240), (1690, 1000), (1120, 940), (1480, 930), (1180, 1120), (1410, 1120)):
        s.put(rng.choice(("oak_0", "oak_1", "autumn_oak")), x, y, 0.8)


def lands(s, land, road, rng):
    x0, y0, x1, y1 = CITY
    taken = [(548, 880, 110), (700, 880, 50)]

    def free(x, y, r):
        if not (10 < x < W - 10 and 30 < y < H - 4) or (x0 - 60 < x < x1 + 60 and y0 - 80 < y < y1 + 90):
            return False
        if road[int(y), int(x)] < 16 + r * 0.6 or road[int(max(0, y - 20)), int(x)] < 16:
            return False
        if any(a - 14 < x < c + 14 and b - 6 < y < d + 26 for a, b, c, d in WHEAT + SOIL):
            return False
        if any(math.hypot((x - cx) / (rx + 12), (y - cy) / (ry + 10)) < 1 for cx, cy, rx, ry in POOLS):
            return False
        if abs(x - (560 + 60 * math.sin(y / 210) + 24 * math.sin(y / 77))) < 34 + r * 0.4 and x < 740:
            return False
        return all((x - a) ** 2 + (y - b) ** 2 > (r + c) ** 2 for a, b, c in taken)

    def set_at(name, x, y, k, r, tint=(1, 1, 1)):
        s.put(name, x, y, k, tint)
        taken.append((x, y, r))

    ash, snow, fen, pale = (0.5, 0.44, 0.46), (1.18, 1.22, 1.3), (0.62, 0.8, 0.62), (1.18, 1.12, 1.3)
    # landmarks
    for name, x, y, k in (("farmhouse", 245, 590, 1.5), ("windmill", 380, 350 - 60, 1.7), ("farmhouse", 180, 930, 1.3), ("windmill", 80, 340, 1.5), ("farmhouse", 660, 1240, 1.2),
                          ("cottage", 260, 1280, 1.2), ("windmill", 470, 1560, 1.6), ("haystack", 350, 1120, 1.3), ("haystack", 90, 800, 1.3), ("scarecrow", 400, 1020, 1.2),
                          ("cart", 230, 830, 1.1), ("signpost", 80, 835, 1.4)):
        set_at(name, x, y, k, 46)
    for name, x, y, k in (("ruin_tower", 1080, 250, 1.6), ("ruin_tower", 1530, 215, 1.5), ("cave", 1360, 200, 1.4), ("ruin_wall", 960, 330, 1.3), ("ruin_arch", 880, 190, 1.3), ("cave", 1840, 210, 1.3)):
        set_at(name, x, y, k, 56, ash)
    for name, x, y, k in (("cave", 2480, 600, 1.8), ("cave", 2230, 620, 1.5), ("cart", 2420, 800, 1.2), ("camp_hut_a", 2330, 960, 1.3), ("camp_hut_b", 2480, 1010, 1.3), ("campfire", 2400, 1010, 1.2)):
        set_at(name, x, y, k, 60)
    for name, x, y, k in (("ruin_arch", 1040, 1440, 1.4), ("hut_ruin_0", 1360, 1610, 1.4), ("hut_ruin_1", 900, 1640, 1.3), ("altar", 1240, 1640 - 20, 1.3), ("giant_mushrooms", 1580, 1500, 1.4),
                          ("giant_mushrooms", 830, 1480, 1.3), ("fishing_hut", 1540, 1640, 1.2)):
        set_at(name, x, y, k, 50, fen)
    for name, x, y, k in (("ruin_arch", 2220, 1390, 2.0), ("ruin_tower", 2430, 1440, 1.7), ("altar", 2330, 1560, 1.8), ("standing_stone", 2250, 1520, 1.6), ("standing_stone", 2410, 1530, 1.6),
                          ("standing_stone", 2270, 1620, 1.6), ("standing_stone", 2400, 1625, 1.6), ("pillar", 2130, 1330, 1.7), ("pillar", 2310, 1340, 1.7), ("pillar_short", 2080, 1450, 1.7),
                          ("ruin_wall", 2520, 1590, 1.6), ("pillar", 2120, 1550, 1.7), ("ruin_wall", 2060, 1610, 1.5)):
        set_at(name, x, y, k, 42, pale)
    # Ironridge: rows of crags, white on top
    for _ in range(240):
        x, y = rng.uniform(1900, W), rng.uniform(150, 1200)
        if land[int(y), int(x)] == RIDGE and free(x, y, 40):
            set_at("cliff_rock", x, y, rng.uniform(1.3, 2.5), 40, snow if y < 760 else (1.05, 1.06, 1.1))
    grown = {FIELDS: (("oak_0", "oak_1", "oak_2", "autumn_oak"), 0.95, (1.1, 1.08, 0.95), 0.10), ASH: (("dead_tree", "dead_tree", "boulders", "rock"), 1.0, ash, 0.30),
             RIDGE: (("pine_0", "pine_1", "pine_2", "boulders"), 1.0, (1.05, 1.1, 1.15), 0.62), FEN: (("dead_tree", "willow", "pine_1", "willow", "mushrooms"), 1.05, fen, 0.62),
             CROWN: (("dead_tree", "pillar_short", "autumn_oak"), 1.0, pale, 0.14)}
    for y in range(40, H, 32):
        for x in range(0, W, 32):
            px, py = x + rng.uniform(-13, 13), y + rng.uniform(-13, 13)
            if not (0 <= px < W and 0 <= py < H):
                continue
            names, k, tint, chance = grown[int(land[int(py), int(px)])]
            if rng.random() < chance and free(px, py, 15):
                set_at(rng.choice(names), px, py, k * rng.uniform(0.85, 1.15), 13, tint)
    s.put("bridge", 548, 902, 1.35, layer=-1)


def mist(img, land):
    a = np.asarray(img.convert("RGB"), np.float32)
    Y, X = np.mgrid[0:H, 0:W].astype(np.float64)
    cloud = np.clip(g.fbm2(X, Y, 210, 41) * 1.9 - 0.7, 0, 1)
    for kind, colour, thick in ((FEN, (120, 168, 120), 0.34), (CROWN, (168, 130, 214), 0.24), (ASH, (120, 60, 40), 0.24)):
        m = np.asarray(Image.fromarray(((land == kind) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(46)), np.float32) / 255
        inside = np.clip(np.minimum.reduce([X - CITY[0] + 40, CITY[2] + 40 - X, Y - CITY[1] + 110, CITY[3] + 20 - Y]) / 30, 0, 1)
        t = (m * (0.25 + 0.75 * cloud) * thick * (1 - inside))[..., None]
        a = a * (1 - t) + np.array(colour, np.float32) * t
    edge = np.minimum.reduce([X, Y, W - 1 - X, H - 1 - Y])
    a *= (0.6 + 0.4 * np.clip(edge / 130, 0, 1))[..., None]  # darker at the rim, like an old chart
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def main():
    rng = random.Random(30)
    base, land, road = ground()
    s = Scene(base)
    lands(s, land, road, rng)
    walls(s)
    city(s, rng)
    s.paint()
    img = ImageEnhance.Brightness(mist(s.img, land)).enhance(1.22)
    os.makedirs(OUT, exist_ok=True)
    img.resize((W * 2 // 3, H * 2 // 3), Image.LANCZOS).save(os.path.join(OUT, "kingdom_plain.png"))
    print("wrote", img.size)


if __name__ == "__main__":
    main()
