"""Building blocks for the kingdom's ground and things: its textures, what is solid, bent
roads, sowing, and the checks that every road and door can be reached. The kingdom is ONE
map with the city in the middle; docs/samples/kingdom_one_map.jpg shows the plan and
tools/kingdom_one_map.py draws it. The layout file for the real map is not written yet.
"""
import io
import json
import math
import multiprocessing
import os
import random
import sys
import time
import zlib
from collections import deque

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_world as gw
from gen_world import fbm2, seg_dist, vnoise

ROOT = gw.ROOT
OUT = os.path.join(ROOT, "assets", "environments", "kingdom")
GREEN = "res://assets/environments/greenfield/props/"
KING = "res://assets/environments/kingdom/props/"
P, CHUNK, CELL = 32, 1024, 16
OPEN, WOOD, ROAD, WET, BANK, PAVED, FIELD, BRIDGE, BARE = range(9)

# name: the picture, (brightness, saturation, contrast), and a colour over it
TEXTURES = {
    "meadow": ("grass_meadow", (0.80, 0.80, 0.94), (1.04, 1.0, 0.86)), "grass": ("grass_meadow", (0.70, 0.72, 0.94), (1, 1, 1)),
    "forest": ("grass_forest", (0.97, 0.90, 0.98), (1, 1, 1)), "road": ("dirt_road", (1.0, 0.9, 0.98), (1, 1, 1)),
    "soil": ("farm_soil", (1.02, 0.85, 0.95), (1, 1, 1)), "wheat": ("wheat_field", (0.90, 0.92, 0.96), (1.03, 1, 0.92)),
    "shore": ("sand_shore", (0.55, 0.8, 0.92), (1, 1, 1)), "deep": ("water_deep", (1.05, 0.95, 1.0), (1, 1, 1)),
    "shallow": ("water_shallow", (0.68, 0.92, 0.8), (1, 1, 1)), "earth": ("camp_dirt", (1.02, 0.9, 0.98), (1, 1, 1)),
    "cobble": ("cobble", (0.9, 0.85, 0.96), (1, 1, 1)),
    "paving": ("city_paving", (0.80, 0.85, 0.86), (1, 1, 1)), "tiles": ("castle_tiles", (0.82, 0.85, 0.86), (1, 1, 1)),
    "stone": ("mountain_stone", (0.86, 0.85, 0.80), (1, 1, 1)), "snow": ("snow", (0.80, 0.9, 0.92), (1, 1, 1)),
    "gravel": ("rocky_ground", (0.97, 0.72, 0.9), (1, 1, 1)), "pinewood": ("grass_forest", (0.94, 0.62, 0.95), (0.96, 1.02, 1.12)),
    "cave": ("cave_floor", (0.95, 0.85, 0.95), (1, 1, 1)),
    "mud": ("swamp_mud", (0.86, 0.85, 0.92), (1, 1, 1)), "fen": ("grass_grove", (0.86, 0.85, 0.96), (0.8, 1, 0.82)),
    "fenwood": ("grass_forest", (0.86, 0.85, 0.96), (0.8, 1.05, 0.86)), "fenpath": ("dirt_road", (0.78, 0.7, 0.95), (0.95, 1, 0.9)),
    "bog": ("water_deep", (0.72, 0.75, 1.0), (0.85, 1.12, 0.72)), "bogedge": ("water_shallow", (0.46, 0.7, 0.8), (0.9, 1.08, 0.66)),
    "flags": ("flagstone_ruin", (0.80, 0.85, 0.96), (1, 1, 1)), "mossflags": ("flagstone_ruin", (0.70, 0.9, 0.96), (0.86, 1.04, 0.86)),
    "ash": ("volcanic_rock", (0.95, 0.85, 0.95), (1, 1, 1)), "cinder": ("camp_dirt", (0.52, 0.5, 0.95), (1.05, 0.95, 0.95)),
    "ashroad": ("dirt_road", (0.62, 0.45, 0.9), (1.06, 0.98, 0.96)), "lava": ("lava", (0.96, 0.98, 1.0), (1, 1, 1)),
    "crust": ("volcanic_rock", (0.62, 0.9, 1.0), (1.18, 0.86, 0.8)),
    "pale": ("grass_grove", (1.12, 0.42, 0.9), (0.98, 0.96, 1.12)), "palewood": ("grass_forest", (1.05, 0.42, 0.9), (0.94, 0.93, 1.14)),
    "marble": ("marble_floor", (0.74, 0.85, 0.86), (1, 0.99, 1.05)), "paleflags": ("flagstone_ruin", (1.02, 0.6, 0.9), (1.02, 1, 1.12)),
    "paleroad": ("rocky_ground", (1.02, 0.4, 0.84), (1.04, 1.0, 1.06)),
}
LAID = {"soil", "wheat", "cobble", "paving", "tiles", "flags", "mossflags", "marble", "paleflags"}  # keep their pattern
WHOLE = {"soil", "wheat", "paving", "tiles", "marble"}  # and are never shifted against themselves
GREENS = {"meadow", "grass", "forest", "pinewood", "fen", "fenwood", "pale", "palewood"}

with open(os.path.join(ROOT, "data", "maps", "kingdom_sizes.json")) as _f:
    NEW = json.load(_f)
with open(os.path.join(ROOT, "data", "maps", "prop_sizes.json")) as _f:
    OLD = json.load(_f)

# What nobody can walk through, from the middle of the base: like gen_world.FOOTPRINTS.
SOLID = {
    "castle_front": [("rect", -186, -120, 372, 114)], "castle_wing": [("rect", -114, -96, 228, 92)], "corrupted_castle": [("rect", -170, -120, 340, 112)],
    "temple_front": [("rect", -110, -78, 220, 72)], "king_statue": [("rect", -30, -24, 60, 22)], "broken_king_statue": [("rect", -44, -30, 88, 27)],
    "hedge": [("rect", -39, -16, 78, 15)], "stone_steps": [], "marble_stairs": [], "iron_fence": [("rect", -47, -9, 94, 8)],
    "market_stall_1": [("rect", -54, -34, 108, 31)], "market_stall_2": [("rect", -54, -34, 108, 31)],
    "toll_gate": [("rect", -80, -52, 88, 48)], "snow_pine": [("circle", 9, -4)], "snow_rocks": [("rect", -38, -26, 76, 23)],
    "mine_entrance": [("rect", -78, -60, 156, 54)], "mine_cart": [("rect", -22, -18, 44, 15)], "crystals": [("rect", -30, -20, 60, 17)],
    "stalagmites": [("rect", -38, -22, 76, 19)], "orc_totem": [("circle", 14, -9)], "swamp_tree": [("rect", -34, -26, 68, 22)],
    "cemetery_gate": [("rect", -66, -14, 40, 12), ("rect", 26, -14, 40, 12)], "crypt": [("rect", -60, -56, 120, 51)], "hooded_statue": [("rect", -22, -20, 44, 17)],
    "witch_hut": [("rect", -52, -48, 104, 43)], "rock_spire": [("rect", -40, -30, 80, 26)], "broken_catapult": [("rect", -52, -32, 104, 28)],
    "giant_ribcage": [("rect", -80, -34, 160, 28)], "weapon_heap": [("rect", -34, -20, 68, 17)], "flame_throne": [("rect", -52, -40, 104, 36)],
    "stone_hand": [("rect", -46, -30, 92, 26)], "dungeon_door": [("rect", -36, -26, 72, 22)], "sarcophagus": [("rect", -42, -26, 84, 22)],
    "forgotten_throne": [("rect", -48, -38, 96, 34)], "demon_portal": [("rect", -52, -30, 104, 26)], "fire_cauldron": [("rect", -44, -34, 88, 30)],
    "fountain": [("rect", -50, -46, 100, 42)], "brazier": [("circle", 9, -6)], "royal_banner": [("circle", 5, -3)], "orc_banner": [("circle", 5, -3)],
    "bandit_banner": [("circle", 5, -3)], "city_tower": [("rect", -37, -26, 74, 25)], "city_tower_low": [("rect", -36, -26, 72, 25)], "watermill": [("rect", -66, -64, 120, 58)],
    "cliff_wall": [("rect", -96, -158, 192, 154)], "cliff_corner": [("rect", -52, -150, 90, 146)],
    "city_wall_h": [], "city_wall_h2": [], "city_wall_v": [], "city_gate": [("rect", -122, -26, 89, 25), ("rect", 33, -26, 89, 25)],
    "camp_wall_h": [("rect", -62, -14, 124, 13)], "camp_wall_h2": [("rect", -62, -14, 124, 13)], "camp_wall_v": [("rect", -11, -18, 22, 18)],
    "camp_gate": [("rect", -71, -14, 38, 16), ("rect", 33, -14, 38, 16)], "wall_h": [("rect", -85, -14, 170, 13)], "wall_v": [("rect", -11, -18, 22, 18)],
    "wall_gate": [("rect", -80, -18, 58, 17), ("rect", 22, -18, 58, 17)], "wall_tower": [("rect", -22, -20, 44, 19)],
    "ruin_arch": [("rect", -58, -14, 34, 12), ("rect", 24, -14, 34, 12)], "crop_cabbage": [], "crop_turnip": [], "wheat_clump": [], "trader_wagon_stands": [("rect", -32, -20, 64, 17)],
}
FLAT = {"stone_bridge", "bridge_span", "bridge", "rail_straight", "rail_bend", "rune_circle", "stone_steps", "marble_stairs", "cliff_stairs", "dock", "lily_pad", "lily_flower",
        "shore_rocks", "wheat_clump", "crop_cabbage", "crop_turnip"}
LOW = ("hedge", "bush", "rock", "crate", "barrel", "bench", "flower", "blooms", "tuft", "iron_fence", "log", "stump", "mushrooms", "ferns", "bones", "herb", "fence", "graves", "rail", "reeds", "foxgloves",
       "ash_root", "swamp_flower", "crystal_node", "ore_", "relic", "chest", "mine_cart", "weapon", "sarcophagus", "milestone", "sunflowers", "thorns", "spikes", "haystack", "snow_rocks", "camp_loot", "camp_skulls", "fallen", "cook")
HOUSES = {"own_house_1": -33, "mansion": 0, "guild_hall": 0, "great_forge": -77, "city_house_blue": 0, "city_house_red": 36, "town_house_red": -37, "town_house_small": -31, "town_house_straw": 35, "jeweller": -34,
          "potion_shop": 31, "robe_maker": 15, "spellbook_shop": 29, "tavern": -18, "watermill": -13, "red_barn": 0, "castle_front": 0, "castle_wing": 0,
          "hall": 0, "cottage": 0, "farmhouse": 0, "house_tile": 0, "house_stone": -3}


def size_of(name):
    if name not in NEW and name not in OLD:  # drawn at four pixels to one
        with Image.open(os.path.join(ROOT, "assets", "environments", "greenfield", "props", name + ".png")) as im:
            OLD[name] = [im.width // 4, im.height // 4]
    s = NEW.get(name) or OLD[name]
    return (s["w"], s["h"]) if isinstance(s, dict) else s


def solids(name, flip=False):
    base = name
    if name in SOLID:
        out = SOLID[name]
    else:
        key = name.split("_")[0] if name.startswith(("oak", "pine", "tent", "hut", "blooms", "goblin", "cook")) else name
        if key in gw.FOOTPRINTS:
            out = [gw.FOOTPRINTS[key]] if gw.FOOTPRINTS[key] else []
        elif base in HOUSES:
            w, h = size_of(name)
            deep = min(84, h * 0.5)
            out = [("rect", -w / 2 + 8, -deep, w - 16, deep - 4)]
        else:
            out = []
    if flip:
        out = [("rect", -r[1] - r[3], r[2], r[3], r[4]) if r[0] == "rect" else r for r in out]
    return out


def bend(pts, turns=3):
    """The same way with its corners rounded; long straight stretches stay straight."""
    pts = [tuple(p) for p in pts]
    for i in range(turns):
        out = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            far = math.hypot(b[0] - a[0], b[1] - a[1])
            cut = min(0.25, (2.0 if i == 0 else 1.0) / max(far, 0.01))
            out += [(a[0] + (b[0] - a[0]) * cut, a[1] + (b[1] - a[1]) * cut), (b[0] - (b[0] - a[0]) * cut, b[1] - (b[1] - a[1]) * cut)]
        pts = out + [pts[-1]]
    return pts


class Land:
    """One map. Places are given in tiles of 32 px; `rng` makes it the same every time."""

    def __init__(self, id, name, tw, th, layers, liquid=("deep", "shallow", "shore"), foam=(132, 156, 150), tint=(1, 1, 1), calm=1.0):
        self.id, self.name, self.tw, self.th, self.w, self.h = id, name, tw, th, tw * P, th * P
        self.layers, self.liquid, self.foam, self.tint, self.calm = layers, liquid, foam, tint, calm
        self.L = {n: i for i, n in enumerate(layers)}
        self.rng = random.Random(id)
        self.base = None        # f(land, X, Y, wob) -> layer numbers
        self.wild = lambda X, Y, wob: np.full(X.shape, -9.0)  # > 0 where the woods are
        self.border = 2.6       # tiles of wood along the edge
        self.roads, self.zones, self.rects, self.rivers, self.lakes, self.bridges, self.clearings = [], [], [], [], [], [], []
        self.props, self.decals, self.sprites, self.walls, self.gather, self.chests, self.areas = [], [], {}, [], [], [], []
        self.exits, self.people, self.doors, self.lamps, self.marks, self.targets = [], [], [], [], [], []
        self.extra, self.data = {}, {}
        self.before_sowing = self.after = None
        self.trees, self.lone, self.litter, self.shore = {}, {}, {}, {}
        self.thick, self.thin = 0.6, 0.045
        self.safe = [0, 0, self.w, self.h]
        self.occ = None

    # --- what the lands file calls ---
    def road(self, *pts, w=0.8, layer=None):
        self.roads.append((bend(pts), w, layer or self.path))

    def zone(self, x, y, rx, ry, layer, kind=BARE):
        self.zones.append((x, y, rx, ry, layer, kind))

    def rect(self, x0, y0, x1, y1, layer, kind=PAVED):
        self.rects.append((x0, y0, x1, y1, layer, kind))

    def spec(self, name, flip=False, tint=None):
        """The key of a sprite; its own entry says where the picture is and how it is coloured."""
        own = name in NEW
        colour = tint if tint is not None else (1, 1, 1) if own else self.tint
        key = name + ("~" if flip else "") + ("" if tuple(colour) == (1, 1, 1) else "#%02x%02x%02x" % tuple(min(255, int(round(c * 128))) for c in colour))
        if key not in self.sprites:
            w, h = size_of(name)
            ox, oy = gw.ORIGINS.get(name, (w / 2, h - 2))
            s = {"w": w, "h": h, "ox": w - ox if flip else ox, "oy": oy, "tall": not name.startswith(LOW) and h > 44, "file": (KING if own else GREEN) + name + ".png"}
            if tuple(colour) != (1, 1, 1):
                s["tint"] = [round(c, 3) for c in colour]
            if flip:
                s["flip"] = True
            if own and "strip" in NEW[name]:
                s["strip"] = NEW[name]["strip"]
            if own and name.startswith("city_"):
                if name in ("city_gate", "city_tower", "city_tower_low", "city_wall_h", "city_wall_h2", "city_wall_v"):
                    s["px"] = 1.5
            self.sprites[key] = s
        return key

    def put(self, name, x, y, flip=False, tint=None, px=False, solid=True, loose=False, **more):
        """Stands a thing with the middle of its foot at (x, y) tiles (px: pixels)."""
        if not px:
            x, y = x * P, y * P
        x, y = int(round(x)), int(round(y))
        key = self.spec(name, flip, tint)
        if name in FLAT:
            w, h = size_of(name)
            self.decals.append([key, x, y, w, h])
            return None
        it = dict(s=key, x=x, y=y, **more)
        c = solids(name, flip) if solid else []
        if c:
            it["c"] = [list(r) for r in c]
        it["_n"], it["_loose"] = name, loose
        self.props.append(it)
        return it

    def house(self, name, x, y, flip=False, room=None, title="", px=False, tint=None, **more):
        """A building with its front door; `room` makes it one that can be entered."""
        it = self.put(name, x, y, flip, tint, px, **more)
        dx = HOUSES[name] * (-1 if flip else 1)
        door = [it["x"] + dx, it["y"] + 4]
        if room:
            self.doors.append({"room": room, "title": title, "x": door[0], "y": door[1]})
        self.targets.append((door[0], door[1] + 8, "the door of %s" % (room or name)))
        return door

    def bridge(self, x, y, name="stone_bridge", tint=None):
        """A bridge from west to east whose way is at height y (tiles)."""
        w, h = size_of(name)
        cx = x * P
        # the way over it is three squares of 16 px high, in line with the grid the game walks on
        top = int(round((y * P - 24) / CELL)) * CELL
        up = 18 if name == "stone_bridge" else 12
        key = self.spec(name, False, tint)
        self.decals.append([key, int(cx), int(top - up + h), w, h])
        self.bridges.append((cx - w / 2 + 6, top, w - 12, 48))
        self.walls += [[int(cx - w / 2 + 2), top - 9, int(w - 4), 8], [int(cx - w / 2 + 2), top + 49, int(w - 4), 8]]
        return top + 24

    def area(self, name, x0, y0, x1, y1):
        self.areas.append({"name": name, "rect": [int(x0 * P), int(y0 * P), int((x1 - x0) * P), int((y1 - y0) * P)]})

    def way_out(self, to, name, side, at, reach=2.2):
        """The end of a road at the edge of the map, and where those who come in stand."""
        k = at * P
        far = 190
        rect = {"west": [0, k - reach * P, 46, reach * 2 * P], "east": [self.w - 46, k - reach * P, 46, reach * 2 * P],
                "north": [k - reach * P, 0, reach * 2 * P, 50], "south": [k - reach * P, self.h - 46, reach * 2 * P, 46]}[side]
        entry = {"west": [far, k], "east": [self.w - far, k], "north": [k, far + 30], "south": [k, self.h - far]}[side]
        self.exits.append({"to": to, "name": name, "side": side, "rect": [int(v) for v in rect], "entry": [int(v) for v in entry]})
        self.targets.append((entry[0], entry[1], "the way to " + name))

    # --- the ground ---
    def wood(self, X, Y, wob):
        b = self.border
        edge = b - np.minimum.reduce([X / P, (self.w - X) / P, (self.h - Y) / P - 0.6, Y / P]) + wob * 0.9
        f = np.maximum(edge if b > 0 else -9.0, self.wild(X, Y, wob))
        for cx, cy, r in self.clearings:
            inside = r - np.hypot(X / P - cx, Y / P - cy) + wob * 1.2
            f = np.where(inside > 0, np.minimum(f, -inside), f)
        return f

    def near(self, X, Y, room=4.0):
        """Only the roads and rivers that come near this block."""
        x0, x1, y0, y1 = X[0, 0] / P - room, X[-1, -1] / P + room, Y[0, 0] / P - room, Y[-1, -1] / P + room
        def of(lines):
            out = []
            for pts, w, *rest in lines:
                for a, b in zip(pts, pts[1:]):
                    if max(a[0], b[0]) + w > x0 and min(a[0], b[0]) - w < x1 and max(a[1], b[1]) + w > y0 and min(a[1], b[1]) - w < y1:
                        out.append((a, b, w, *rest))
            return out
        return of(self.roads), of(self.rivers)

    def terrain(self, X, Y, roads, rivers):
        L, calm = self.L, self.calm
        wob = (fbm2(X, Y, 96, 3) - 0.5) * 2
        wob2 = (fbm2(X, Y, 24, 9, 2) - 0.5) * 2 * calm
        idx = self.base(self, X, Y, wob)
        kind = np.full(X.shape, OPEN, np.uint8)
        f = self.wood(X, Y, wob)
        idx[f > 0] = L[self.woods]
        kind[f > 0] = WOOD
        for cx, cy, rx, ry, layer, k in self.zones:
            m = np.hypot((X / P - cx) / rx, (Y / P - cy) / ry) + wob * 0.16 + wob2 * 0.05 < 1
            idx[m], kind[m] = L[layer], k
        rd = np.full(X.shape, 1e9)
        for x0, y0, x1, y1, layer, k in self.rects:
            if k != FIELD:
                continue
            m = (X > x0 * P + wob2 * 3) & (X < x1 * P + wob2 * 3) & (Y > y0 * P + wob2 * 3) & (Y < y1 * P + wob2 * 3)
            idx[m], kind[m] = L[layer], k
        for a, b, hw, layer in roads:
            d = seg_dist(X, Y, a[0] * P, a[1] * P, b[0] * P, b[1] * P) - hw * P + wob2 * 5
            m = d < 0
            idx[m], kind[m] = L[layer], ROAD
            rd = np.minimum(rd, d)
        kind[(rd >= 0) & (rd < 1.1 * P) & (kind == WOOD)] = BARE  # the trees leave the road its room
        for x0, y0, x1, y1, layer, k in self.rects:
            if k == FIELD:
                continue
            m = (X >= x0 * P + wob2 * 2) & (X < x1 * P + wob2 * 2) & (Y >= y0 * P + wob2 * 2) & (Y < y1 * P + wob2 * 2)
            idx[m], kind[m] = L[layer], k
        depth = np.full(X.shape, -9.0)
        for a, b, hw in rivers:
            depth = np.maximum(depth, hw - seg_dist(X, Y, a[0] * P, a[1] * P, b[0] * P, b[1] * P) / P + wob * 0.22)
        for cx, cy, rx, ry in self.lakes:
            depth = np.maximum(depth, (1 - np.hypot((X / P - cx) / rx, (Y / P - cy) / ry) + wob * 0.12) * min(rx, ry))
        bank = (depth > -0.4) & (depth <= 0) & (kind != PAVED)
        idx[bank], kind[bank] = L[self.liquid[2]], BANK
        wet = depth > 0
        idx[wet], kind[wet] = L[self.liquid[0]], WET
        return idx, kind, rd, depth

    def paint(self, X, Y):
        Xf, Yf = X.astype(np.float64), Y.astype(np.float64)
        L = self.L
        roads, rivers = self.near(Xf, Yf)
        _, kind, _, _ = self.terrain(Xf, Yf, roads, rivers)
        k = self.calm
        jx = ((vnoise(Xf, Yf, 7, 201) - 0.5) * 9 + (vnoise(Xf, Yf, 29, 202) - 0.5) * 14) * k
        jy = ((vnoise(Xf, Yf, 7, 203) - 0.5) * 9 + (vnoise(Xf, Yf, 29, 204) - 0.5) * 14) * k
        idx, jk, rd, depth = self.terrain(Xf + jx, Yf + jy, roads, rivers)
        large, patch = fbm2(Xf, Yf, 190, 21), fbm2(Xf, Yf, 72, 57, 2)
        plain = idx.copy()
        wet = jk == WET
        idx[wet & (depth + (patch - 0.5) * 0.5 < 0.42)] = L[self.liquid[1]]
        idx[wet & (depth < 0.1) & (vnoise(Xf, Yf, 3, 210) > 0.42)] = len(self.layers)  # foam
        light = 1.0 + (large - 0.5) * (0.34 if k > 0.5 else 0.2)
        on = jk == ROAD
        light[on] *= 1.0 - 0.12 * np.clip(-rd[on] / 26, 0, 1)
        greens = np.array([n in GREENS for n in self.layers] + [False])
        green = greens[plain] & ~wet
        built = ~green & ~wet
        near = np.zeros_like(green)
        copy = np.zeros_like(idx)
        for r in (2, 4, 6):
            for ax, s in ((0, r), (0, -r), (1, r), (1, -r)):
                rolled = np.roll(green, s, ax)
                copy = np.where(rolled & ~near, np.roll(plain, s, ax), copy)
                near |= rolled
        tuft = (vnoise(Xf, Yf, 3, 207) * 0.6 + vnoise(Xf, Yf * 0.45, 2, 208) * 0.4) > (0.6 if k > 0.5 else 0.68)
        creep = built & near & tuft & (jk != BRIDGE)
        idx[creep] = copy[creep]
        above = np.roll(green | creep, 2, 0) | np.roll(green | creep, 1, 1)
        light[built & above & ~creep] *= 0.78
        whole = np.array([n in WHOLE for n in self.layers] + [True])
        return idx, (patch > 0.52) & ~whole[idx], light.astype(np.float32), kind

    def blocks(self):
        return [(x, y) for y in range(0, self.h, CHUNK) for x in range(0, self.w, CHUNK)]


LAND = None


def _paint(corner):
    x0, y0 = corner
    Y, X = np.mgrid[y0:min(y0 + CHUNK, LAND.h), x0:min(x0 + CHUNK, LAND.w)].astype(np.int32)
    return LAND.paint(X, Y)


def _pack(corner):
    x0, y0 = corner
    s = (slice(y0, y0 + CHUNK), slice(x0, x0 + CHUNK))
    both = np.stack([LAND.index[s] + LAND.patch[s].astype(np.uint8) * 128, np.clip(np.round(LAND.light[s] * 32) * 4, 0, 255).astype(np.uint8)], axis=-1)
    with open(os.path.join(OUT, LAND.id, "ground_%d_%d.dat" % (x0 // CHUNK, y0 // CHUNK)), "wb") as f:
        f.write(zlib.compress(both.tobytes(), 9))


def texture(name):
    src, (bright, sat, contrast), tint = TEXTURES[name]
    img = Image.open(os.path.join(gw.ART, src + ".png")).convert("RGB")
    if src == "cobble":
        half = img.width // 2
        small = img.resize((half, half), Image.LANCZOS)
        for at in ((0, 0), (half, 0), (0, half), (half, half)):
            img.paste(small, at)
    a = np.asarray(img, np.float32)
    mean = a.reshape(-1, 3).mean(0)
    a = mean + (a - mean) * contrast
    grey = (a @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
    a = (grey + (a - grey) * sat) * bright * np.array(tint, np.float32)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB").filter(ImageFilter.UnsharpMask(radius=1.6, percent=80, threshold=2))


def save_textures(names):
    os.makedirs(os.path.join(OUT, "tex"), exist_ok=True)
    for n in names:
        packed = io.BytesIO()
        texture(n).save(packed, "WEBP", quality=88, method=6)
        with open(os.path.join(OUT, "tex", n + ".dat"), "wb") as f:
            f.write(packed.getvalue())


def shade(land, cx, cy, rx, ry, strength):
    x0, x1 = max(0, int(cx - rx)), min(land.w, int(cx + rx) + 1)
    y0, y1 = max(0, int(cy - ry)), min(land.h, int(cy + ry) + 1)
    if x0 < x1 and y0 < y1:
        Y, X = np.mgrid[y0:y1, x0:x1]
        land.light[y0:y1, x0:x1] *= 1.0 - np.clip((1.0 - np.hypot((X - cx) / rx, (Y - cy) / ry)) * 2.2, 0, 1) * strength


def seat(land):
    """The shadows on which everything stands."""
    dark = {}
    for it in land.props:
        n, x, y = it["_n"], it["x"], it["y"]
        w = land.sprites[it["s"]]["w"]
        if n in HOUSES or n in ("temple_front", "crypt", "witch_hut", "corrupted_castle", "windmill", "mine_entrance", "fishing_hut", "ruin_tower", "toll_gate"):
            shade(land, x + 4, y - 5, w * 0.56, 18, 0.42)
            shade(land, x, y, w * 0.5, 7, 0.55)
        elif n in ("city_wall_h", "cliff_wall", "wall_h", "camp_wall_h", "camp_wall_h2"):
            y0 = int(max(0, y - 2))
            for i in range(20):
                if y0 + i < land.h:
                    land.light[y0 + i, max(0, int(x - w / 2)):int(x + w / 2)] *= 1 - 0.5 * (1 - i / 20) ** 1.4
        elif n in ("city_wall_v", "wall_v", "camp_wall_v"):
            h = int(land.sprites[it["s"]]["h"]) if n == "city_wall_v" else 17
            for i in range(18):
                for side in (int(x + w / 2 + i), int(x - w / 2 - i)):
                    if 0 <= side < land.w:
                        land.light[max(0, y - h):y, side] *= 1 - (0.5 if side > x else 0.3) * (1 - i / 18) ** 1.4
        elif n in ("city_gate", "ruin_arch", "camp_gate", "wall_gate", "cemetery_gate"):
            for s in (-1, 1):
                shade(land, x + s * w * 0.34, y - 2, w * 0.2, 9, 0.5)
        elif n.startswith(("oak", "pine", "autumn", "willow", "dead_tree", "great_oak", "snow_pine", "swamp_tree")):
            shade(land, x + 4, y - 2, w * 0.40, 13, 0.42)
            shade(land, x, y, w * 0.20, 5, 0.5)
        elif not n.startswith(("tuft", "blooms", "reeds", "bones", "foxgloves", "fence")):
            shade(land, x + 1, y - 1, w * 0.54, max(4, w * 0.13), 0.5)
    for key, x, y, w, h in land.decals:
        if key.startswith("stone_bridge") or key.startswith("bridge_span"):
            shade(land, x, y - 6, w * 0.5, 22, 0.35)


class Room:
    """Which 8 px squares are taken, for sowing."""

    def __init__(self, land):
        self.land = land
        self.taken = np.zeros((land.h // 8 + 2, land.w // 8 + 2), bool)
        k = land.kind[4::8, 4::8]
        self.kind = k
        no = np.isin(k, (ROAD, WET, BANK, PAVED, FIELD, BRIDGE))
        for _ in range(1):
            no = no | np.roll(no, 1, 0) | np.roll(no, -1, 0) | np.roll(no, 1, 1) | np.roll(no, -1, 1)
        self.taken[:k.shape[0], :k.shape[1]] |= no
        self.trees = self.taken.copy()  # a crown needs more room than a foot
        for it in land.props:
            self.block(it)
        for x, y in [(d["x"], d["y"]) for d in land.doors] + [(p[1] * P, p[2] * P) for p in land.people] + [(e["entry"][0], e["entry"][1]) for e in land.exits]:
            self.mark(self.trees, x - 60, y - 20, x + 60, y + 130)
            self.mark(self.taken, x - 34, y - 24, x + 34, y + 30)
        for key, x, y, w, h in land.decals:
            self.mark(self.taken, x - w / 2 - 6, y - h, x + w / 2 + 6, y + 4)
            self.mark(self.trees, x - w / 2 - 14, y - h - 8, x + w / 2 + 14, y + 60)
        for g in land.gather + land.chests:
            self.mark(self.taken, g["x"] - 26, g["y"] - 26, g["x"] + 26, g["y"] + 26)
            self.mark(self.trees, g["x"] - 44, g["y"] - 26, g["x"] + 44, g["y"] + 110)

    def mark(self, m, x0, y0, x1, y1):
        m[max(0, int(y0 // 8)):max(0, int(y1 // 8) + 1), max(0, int(x0 // 8)):max(0, int(x1 // 8) + 1)] = True

    def block(self, it):
        s = self.land.sprites[it["s"]]
        w, h, x, y = s["w"], s["h"], it["x"], it["y"]
        deep = min(h, max(14, h * 0.55))
        self.mark(self.taken, x - w / 2 - 4, y - deep, x + w / 2 + 4, y + 8)
        self.mark(self.trees, x - w / 2 - 16, y - deep - 6, x + w / 2 + 16, y + (100 if h > 70 else 46))

    def free(self, m, x, y, r):
        return not m[max(0, int((y - r) // 8)):int((y + r) // 8) + 1, max(0, int((x - r) // 8)):int((x + r) // 8) + 1].any()


def pick(rng, table):
    names = list(table)
    return rng.choices(names, [table[n] for n in names])[0]


def sow(land):
    """Woods, single trees, and what grows or lies on the ground."""
    room, rng = Room(land), land.rng
    step = land.extra.get("step", 46)
    H8, W8 = room.kind.shape
    for gy in range(0, land.h + step, step):
        for gx in range(0, land.w + step, step):
            x = gx + rng.uniform(-15, 15) + (step / 2 if (gy // step) % 2 else 0)
            y = gy + rng.uniform(-15, 15)
            if not (4 <= x < land.w - 4 and 4 <= y < land.h):
                continue
            k = room.kind[min(H8 - 1, int(y // 8)), min(W8 - 1, int(x // 8))]
            edge = min(x, land.w - x, y, land.h - y) < 2.4 * P
            if k == WOOD:
                chance, table = (1.0 if edge else land.thick), land.trees
            elif k == OPEN:
                chance, table = land.thin, land.lone
            else:
                continue
            if callable(table):
                table = table(x / P, y / P)
            if rng.random() > chance or not table or not room.free(room.trees, x, y, 18):
                continue
            name = pick(rng, table)
            wide = size_of(name)[0]
            if wide > 70 and any(c[0] == "rect" for c in solids(name)) and not room.free(room.trees, x, y - 14, wide * 0.5 + 14):
                continue
            it = land.put(name, x, y, px=True, flip=rng.random() < 0.5 and not name.startswith("cave"), loose=True)
            w = size_of(name)[0]
            r = 13 if w < 110 else w * 0.32
            room.mark(room.trees, x - r, y - r, x + r, y + r)
            room.mark(room.taken, x - 14, y - 14, x + 14, y + 8)
    names = {i: n for n, i in land.L.items()}
    for _ in range(land.extra.get("litter", 3200)):
        x, y = rng.uniform(50, land.w - 50), rng.uniform(60, land.h - 40)
        layer = names.get(int(land.index[int(y), int(x)]))
        k = room.kind[int(y // 8), int(x // 8)]
        if k == BANK and land.shore and rng.random() < 0.6:
            land.put(pick(rng, land.shore), x, y, px=True, loose=True)
            continue
        if k not in (OPEN, WOOD, BARE) or layer not in land.litter:
            continue
        name = pick(rng, land.litter[layer])
        w = size_of(name)[0]
        if not room.free(room.taken, x, y, max(5, w * 0.36)) or (w > 60 and not room.free(room.trees, x, y, 16)):
            continue
        land.put(name, x, y, px=True, flip=rng.random() < 0.5, loose=True)
        if solids(name):
            room.mark(room.taken, x - w * 0.4, y - 14, x + w * 0.4, y + 8)


def water_rects(land):
    gh, gw_ = land.h // CELL, land.w // CELL
    wet = land.kind[CELL // 2::CELL, CELL // 2::CELL][:gh, :gw_] == WET
    for x, y, w, h in land.bridges:
        wet[int(y // CELL):int((y + h) // CELL), int(x // CELL):int(math.ceil((x + w) / CELL))] = False
    rects, open_ = [], {}
    for gy in range(gh + 1):
        runs, x = [], 0
        while gy < gh and x < gw_:
            if wet[gy, x]:
                s = x
                while x < gw_ and wet[gy, x]:
                    x += 1
                runs.append((s, x))
            else:
                x += 1
        nxt = {r: open_.pop(r, gy) for r in runs}
        rects += [[s * CELL, y0 * CELL, (e - s) * CELL, (gy - y0) * CELL] for (s, e), y0 in open_.items()]
        open_ = nxt
    return rects


def check(land, water):
    """Walks the map as the game does. Returns what is wrong with it."""
    gw_, gh = land.w // CELL, land.h // CELL
    blocked = np.zeros((gh, gw_), bool)

    def mark(x, y, w, h):
        x0, y0 = max(0, int(x // CELL)), max(0, int(y // CELL))
        blocked[y0:max(0, int((y + h) // CELL)) + 1, x0:max(0, int((x + w) // CELL)) + 1] = True
    wrong = []
    for r in water:
        mark(r[0], r[1], r[2] - 1, r[3] - 1)
    for r in land.walls:
        mark(*r)
    on_road = land.kind == ROAD
    for it in land.props:
        for c in it.get("c", []):
            x, y, w, h = (it["x"] + c[1], it["y"] + c[2], c[3], c[4]) if c[0] == "rect" else (it["x"] - c[1], it["y"] + c[2] - c[1], c[1] * 2, c[1] * 2)
            mark(x, y, w, h)
            under = on_road[max(0, int(y)):int(y + h), max(0, int(x)):int(x + w)]
            if under.size and under.mean() > 0.12 and it["_n"] not in ("city_gate", "city_tower", "ruin_arch", "camp_gate", "wall_gate", "cemetery_gate", "wall_tower"):
                wrong.append("%s stands on a road at (%.1f, %.1f)" % (it["_n"], it["x"] / P, it["y"] / P))
    for pts, hw, _ in land.roads:
        bad = 0
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) * P / 8))
            for i in range(n + 1):
                x, y = (a[0] + (b[0] - a[0]) * i / n) * P, (a[1] + (b[1] - a[1]) * i / n) * P
                if 24 < x < land.w - 24 and 24 < y < land.h - 24 and blocked[int(y // CELL), int(x // CELL)] and not bad:
                    bad = 1
                    wrong.append("a road is blocked at (%.1f, %.1f)" % (x / P, y / P))
    start = land.exits[0]["entry"]
    seen = np.zeros_like(blocked)
    todo = deque([(int(start[1] // CELL), int(start[0] // CELL))])
    if blocked[todo[0]]:
        wrong.append("the first way in is blocked")
    seen[todo[0]] = True
    while todo:
        y, x = todo.popleft()
        for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 2 <= v < gh - 2 and 2 <= u < gw_ - 2 and not seen[v, u] and not blocked[v, u]:
                seen[v, u] = True
                todo.append((v, u))
    goals = land.targets + [(p[1] * P, p[2] * P, p[0]) for p in land.people] + [(g["x"], g["y"], "a chest") for g in land.chests] + [(g["x"], g["y"], g["kind"]) for g in land.gather]
    for x, y, what in goals:
        r = 1
        gy, gx = int(y // CELL), int(x // CELL)
        if not seen[max(0, gy - r):gy + r + 1, max(0, gx - r):gx + r + 1].any():
            wrong.append("%s cannot be reached at (%.1f, %.1f)" % (what, x / P, y / P))
        elif what in [p[0] for p in land.people] and blocked[gy, gx]:
            wrong.append("%s stands inside something at (%.1f, %.1f)" % (what, x / P, y / P))
    land.free = seen
    return wrong


def picture(land):
    """The land from above at a quarter of its size, for the map and the corner map."""
    k = 4
    idx, patch, light = (a[k // 2::k, k // 2::k] for a in (land.index, land.patch, land.light))
    Y, X = np.mgrid[k // 2:land.h:k, k // 2:land.w:k]
    flat = np.zeros((*idx.shape, 3), np.float32)
    for i, n in enumerate(land.layers):
        small = np.asarray(texture(n).resize((64, 64), Image.BOX).filter(ImageFilter.GaussianBlur(0.7)), np.float32)
        here = idx == i
        flat[here] = small[(Y[here] // 4) % 64, (X[here] // 4) % 64]
        if n in ("road", "fenpath", "ashroad", "paleroad", "gravel") and n == land.path:
            flat[here] = flat[here] * 0.45 + np.array((176, 138, 94) if n != "ashroad" else (150, 122, 110), np.float32) * 0.55
    flat[idx == len(land.layers)] = land.foam
    im = Image.fromarray(np.clip(flat * light[..., None], 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)).convert("RGBA")
    cache = {}

    def art(key):
        if key not in cache:
            s = land.sprites[key]
            a = Image.open(os.path.join(ROOT, s["file"][6:])).convert("RGBA")
            if "strip" in s:
                a = a.crop((0, 0, a.width // s["strip"][0], a.height // s["strip"][1]))
            a = a.resize((max(1, round(s["w"] / k)), max(1, round(s["h"] / k))), Image.LANCZOS)
            if s.get("flip"):
                a = a.transpose(Image.FLIP_LEFT_RIGHT)
            if "tint" in s:
                b = np.asarray(a, np.float32).copy()
                b[..., :3] = np.clip(b[..., :3] * np.array(s["tint"], np.float32), 0, 255)
                a = Image.fromarray(b.astype(np.uint8), "RGBA")
            cache[key] = a
        return cache[key]

    def lay(a, x, y):
        x, y = int(round(x)), int(round(y))
        if x + a.width > 0 and y + a.height > 0 and x < im.width and y < im.height:
            im.alpha_composite(a, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    for key, x, y, w, h in land.decals:
        a = art(key)
        lay(a, (x - w / 2) / k, (y - h) / k)
    for it in sorted(land.props, key=lambda i: i["y"]):
        s = land.sprites[it["s"]]
        lay(art(it["s"]), (it["x"] - s["ox"]) / k, (it["y"] - s["oy"]) / k)
    im = ImageEnhance.Brightness(im.convert("RGB")).enhance(1.22)
    im.save(os.path.join(OUT, land.id, "map.png"))
    return im


def build(land):
    global LAND
    LAND = land
    began = time.time()
    os.makedirs(os.path.join(OUT, land.id), exist_ok=True)
    land.rivers = [(bend(pts), w) for pts, w in land.rivers]
    land.index = np.zeros((land.h, land.w), np.uint8)
    land.patch = np.zeros((land.h, land.w), bool)
    land.light = np.ones((land.h, land.w), np.float32)
    land.kind = np.zeros((land.h, land.w), np.uint8)
    with multiprocessing.Pool() as pool:
        for (x, y), (i, p, l, k) in zip(land.blocks(), pool.imap(_paint, land.blocks())):
            s = (slice(y, y + CHUNK), slice(x, x + CHUNK))
            land.index[s], land.patch[s], land.light[s], land.kind[s] = i, p, l, k
    if land.before_sowing:
        land.before_sowing(land)
    sow(land)
    water = water_rects(land)
    wrong = check(land, water)
    if land.after:
        wrong += land.after(land) or []
    seat(land)
    with multiprocessing.Pool() as pool:
        pool.map(_pack, land.blocks())
    picture(land)
    props = [{k: v for k, v in it.items() if k[0] != "_"} for it in land.props]
    data = {"_comment": "Generated by tools/gen_kingdom.py. Do not edit by hand.", "id": land.id, "name": land.name, "tile": P, "size": [land.w, land.h], "chunk": CHUNK,
            "chunks": [[x // CHUNK, y // CHUNK] for x, y in land.blocks()],
            "ground": {"folder": "res://assets/environments/kingdom/%s/" % land.id, "tex": "res://assets/environments/kingdom/tex/", "layers": land.layers,
                       "laid": sum(1 << i for i, n in enumerate(land.layers) if n in LAID), "foam": [round(c / 255, 3) for c in land.foam]},
            "picture": "res://assets/environments/kingdom/%s/map.png" % land.id,
            "player_start": land.exits[0]["entry"], "sprites": land.sprites, "props": props, "decals": land.decals, "gather": land.gather, "chests": land.chests, "water": water,
            "bridge_rails": [], "walls": land.walls, "wards": [], "enemy_zones": [], "areas": land.areas, "exits": land.exits, "doors": land.doors,
            "npcs": {p[0]: [round(p[1] * P), round(p[2] * P)] for p in land.people}, "safe_zone": land.safe, **land.data}
    with open(os.path.join(ROOT, "data", "maps", land.id + ".json"), "w") as f:
        json.dump(data, f, separators=(",", ":"))
    print("%-13s %4d things, %4d flat, %3d water, %3d people, %.0f s" % (land.id, len(props), len(land.decals), len(water), len(land.people), time.time() - began), flush=True)
    for w in wrong[:40]:
        print("   WRONG:", w)
    return not wrong


def main():
    import kingdom_lands
    wanted = [a for a in sys.argv[1:] if not a.startswith("-")] or list(kingdom_lands.LANDS)
    fine = True
    used = set()
    for id in wanted:
        land = kingdom_lands.LANDS[id]()
        used |= set(land.layers)
        fine = build(land) and fine
    save_textures(sorted(used))
    sys.exit(0 if fine else 1)


if __name__ == "__main__":
    main()
