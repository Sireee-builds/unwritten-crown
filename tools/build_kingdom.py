"""Writes the kingdom of Valedorn for the game, from the layout in kingdom_one_map.py.

    python3 tools/build_kingdom.py [ground] [cliffs] [things] [maps]

data/maps/kingdom.json                    size, places, lands, what stands where (by squares of 512)
assets/environments/kingdom/ground/       the ground: two bytes for every 2 x 2 game pixels (which texture, how lit)
assets/environments/kingdom/tex/          the seamless textures, and the lava's 16 pictures
assets/environments/kingdom/cliffs/       Ironridge's rock and stairs as pictures of 256 x 256 game pixels
assets/environments/kingdom/walk.dat      one byte for every 16 x 16: 1 where nobody can go
assets/environments/kingdom/worldmap.png  and minimap.png
"""
import io
import json
import math
import multiprocessing
import os
import random
import sys
import zlib

import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import binary_dilation, distance_transform_edt, gaussian_filter, label

import gen_kingdom as gk
import kingdom_one_map as km
import make_paving
from gen_world import fbm2, vnoise
from kingdom_one_map import (AVE, CLEAR, CX0, CX1, CY0, CY1, FALLS, FIELDLIST, GATEWAYS, KX0, KX1, KY, LAKES, LAVA, LAVA_LAKES, MESAS, MH, MW, NORTH, OUTSKIRTS,
                             PATHS, RIVER, SOUTH, SQUARE_N, SQUARE_S, SQUARE_Y, STREAMS, STREETS_Y, SX, SY, TRODDEN, WAY, WORN, X0, X1, Y0, Y1, heights, land_at, near_lines, outside, road_field)

OUT = gk.OUT
STEP, CHUNK, TILE, SQUARE, CELL = 2, 1024, 256, 512, 8
W, H = MW // 16 * 16, MH // 16 * 16
WEST = 34  # so far from the west edge the hero comes in
BRIDGES = [(km.away(3450, km.OLD_WAY + 62)), (km.away(3370, 5460 + 62))]

# mode: 0 loose ground, 1 laid stones, 2 laid and never shifted, 3 flowing water, 4 a lake, 5 fire, 6 one plain colour
UNDERFOOT = ("rock_small", "rock")  # one kept bumping into them; boulders and cliffs stay
LAYERS = [(n, 0) for n in ("meadow", "grass", "forest", "ash", "cinder", "crust", "pinewood", "stone", "snow", "gravel", "fen", "fenwood", "mud", "fenpath", "pale", "palewood", "paleroad",
                           "road", "ashroad", "earth", "shore", "cave")]
LAYERS += [(n, 2 if n in gk.WHOLE else 1) for n in ("soil", "wheat", "cobble", "paving", "tiles", "flags", "mossflags", "marble", "paleflags")]
LAYERS += [("shallow", 3), ("deep", 3), ("bogedge", 4), ("bog", 4), ("lava", 5), ("foam", 6), ("bogfoam", 6), ("spark", 6), ("lakedge", 4), ("lake", 4)]
SAME = {"lakedge": "shallow", "lake": "deep"}
PLAIN = {"foam": (150, 176, 168), "bogfoam": (86, 112, 74), "spark": (255, 196, 96)}
NUMBER = {n: i for i, (n, _m) in enumerate(LAYERS)}

PAVED = [NUMBER[n] for n in ("cobble", "paving", "tiles", "flags", "marble")]
STANDING = set(gk.HOUSES) | {"temple_front", "crypt", "witch_hut", "corrupted_castle", "windmill", "watermill", "mine_entrance", "fishing_hut", "ruin_tower", "toll_gate", "castle_front", "fountain", "king_statue",
                             "broken_king_statue", "hooded_statue", "market_stall_1", "market_stall_2", "well", "camp_great_hut", "camp_hut_a", "camp_hut_b", "hut_ruin_0", "hut_ruin_1", "shrine", "ruin_arch",
                             "cemetery_gate", "flame_throne", "forgotten_throne"}
WATERS = [NUMBER[n] for n in ("deep", "lake", "bog")]


def square(X, Y, plaza, lay, light):
    """The town square: pale slabs with a dark edge, and round the fountain a star in a ring of laid stones."""
    lay(plaza, "tiles")
    rim = np.minimum.reduce([X - 3330, 4030 - X, Y - SQUARE_N, SQUARE_S - Y])
    lay(plaza & (rim < 12), "cobble"), lay(plaza & (rim > 20) & (rim < 24), "cobble")
    dx, dy = X - SOUTH, (Y - SQUARE_Y) / 0.86  # seen a little from the side
    far, way = np.hypot(dx, dy), np.arctan2(dy, dx)
    lay(plaza & (far < 212), "paving")
    for points, reach, turn in ((4, 178, np.pi / 4), (4, 196, 0)):  # eight points, the four towards the streets longer
        a = np.abs((way - turn + np.pi / points) % (2 * np.pi / points) - np.pi / points)
        m = plaza & (far * (np.cos(a) + np.sin(a) * 3.1) < reach)
        lay(m, "cobble"), lay(plaza & (far * (np.cos(a) + np.sin(a) * 3.1) < reach - 9), "tiles")
        light[m & ((way - turn + np.pi / points) % (2 * np.pi / points) > np.pi / points)] *= 0.84  # each point has a dark half
    for a, b in ((82, 90), (196, 201), (206, 213)):
        lay(plaza & (far > a) & (far < b), "cobble")
    lay(plaza & (far < 82), "paving")
    light[plaza & (far < 82)] *= 0.92


def ground(args):
    """kingdom_one_map.ground, but what lies there and how lit it is instead of a picture. Also what stops one."""
    x0, y0, w, h = args
    J, I = np.mgrid[0:h, 0:w]
    X, Y = x0 + I * STEP + 1.0, y0 + J * STEP + 1.0
    out = np.zeros(X.shape, np.uint8)
    broad, fine, patch = fbm2(X, Y, 330, 13), (fbm2(X, Y, 26, 11, 2) - 0.5) * 2, fbm2(X, Y, 78, 57, 2)
    grain = np.clip(vnoise(X, Y, 5, 611) * 0.55 + vnoise(X, Y, 2.3, 612) * 0.45, 0, 1) * 0.8 + 0.1
    land, _gap, _ = land_at(X, Y)
    high = heights(X, Y)
    if high is not None:
        level, face, tall, near, _turn, side = high
        land = np.where((level > 0) | (face >= 0), 2, np.where((land == 2) & (Y > 5260), 4, np.where((land == 2) & (Y < 3000), 1, land)))

    def lay(m, name):
        out[m] = NUMBER[name]

    def soak(a, name):
        lay(a > grain, name)
    snow = np.zeros(X.shape)
    if high is not None:
        snow = np.array((0, 0.12, 0.42, 0.8, 1.15, 1.3))[np.where(face >= 0, np.where(face < 44, level + 1, 0), level)]
        snow = np.where(level == 5, snow * np.clip((3300 - Y) / 1500, 0.1, 1), snow)
    F, A, R, S, C = (land == k for k in range(5))

    def patches(where, value, name):
        soak(np.where(where, np.clip(value * 22 + fine * 0.8 + 0.5, 0, 1), 0), name)
    wood = fbm2(X, Y, 260, 88)
    for m, name in ((F, "meadow"), (A, "ash"), (R, "pinewood"), (S, "fen"), (C, "pale")):
        lay(m, name)
    patches(F, broad - 0.53, "grass"), patches(F, (wood - 0.66) * 0.7, "forest"), patches(A, broad - 0.5, "cinder"), patches(R, broad - 0.47, "stone"), patches(R, broad * 0.6 + snow * 0.75 - 0.72, "snow")
    patches(S, broad - 0.5, "mud"), patches(S, wood - 0.58, "fenwood"), patches(C, broad - 0.5, "paleflags"), patches(C, wood - 0.62, "palewood")
    light = np.where(A, 1.32, 1.0) * (1 + (fbm2(X, Y, 300, 21) - 0.5) * 0.4)
    for fx0, fy0, fx1, fy1, kind in FIELDLIST:
        m = (X > fx0 + fine * 5) & (X < fx1 + fine * 5) & (Y > fy0 + fine * 5) & (Y < fy1 + fine * 5)
        if m.any():
            lay(m, {"wheat": "wheat", "cabbage": "soil", "turnip": "soil", "sunflowers": "soil", "hay": "meadow", "orchard": "grass"}[kind])
            rim = np.minimum.reduce([X - fx0, fx1 - X, Y - fy0, fy1 - Y])
            light[m] *= 0.82 + 0.18 * np.clip(rim[m] / 14, 0, 1)
    for x, y, rx, ry, name in WORN:
        if x + rx * 1.7 > X.min() and x - rx * 1.7 < X.max() and y + ry * 1.9 > Y.min() and y - ry * 1.9 < Y.max():
            e = np.hypot((X - x) / rx, (Y - y) / ry) + (broad - 0.5) * 1.5 + (patch - 0.5) * 2.0 + fine * 0.12
            soak((1.0 - e) * 5 + 0.5, name)
    # water
    d = near_lines(X, Y, [RIVER]) + fine * 6 + (patch - 0.5) * 26
    deep = np.maximum(52 - d, 27 - near_lines(X, Y, STREAMS) - fine * 4 - (patch - 0.5) * 18)
    still, dirty = np.zeros(X.shape, bool), np.zeros(X.shape, bool)
    for lakes, foul in ((CLEAR, False), (LAKES, True)):
        for x, y, rx, ry in lakes:
            v = (1 - np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.05 + (patch - 0.5) * 0.45) * min(rx, ry)
            dirty |= foul & (v > -30) & (v > deep)
            still |= v > deep
            deep = np.maximum(deep, v)
    for x, y, half in FALLS:  # the pool that falling water digs for itself
        v = (1 - np.hypot((X - x) / (half + 22), (Y - y - 18) / 36) + fine * 0.05 + (patch - 0.5) * 0.3) * 40
        if any(np.hypot((x - a) / rx, (y + 60 - b) / ry) < 1.3 for a, b, rx, ry in CLEAR):
            still |= v > deep
        deep = np.maximum(deep, v)
    foul = dirty | (S & (Y > 6800))
    for m, bank, name in ((~foul & ~still, "shore", "deep"), (~foul & still, "shore", "lake"), (foul, "mud", "bog")):
        soak(np.where(m & (deep <= 0), np.clip((deep + 15) / 6, 0, 1), 0), bank), lay(m & (deep > 0), name)
    light = np.where(deep > -9, np.clip(0.98 - np.clip(deep + 8, 0, 8) * 0.045, 0, 1), light)  # wet sand
    # fire
    v = 27 - near_lines(X, Y, LAVA) - fine * 7 - (patch - 0.5) * 30
    for x, y, rx, ry in LAVA_LAKES:
        v = np.maximum(v, (1 - np.hypot((X - x) / rx, (Y - y) / ry) + fine * 0.05 + (patch - 0.5) * 0.5) * min(rx, ry))
    lay(A & (v > -40), "crust"), lay(v > 0, "lava"), lay((v > 0) & (v < 1 + patch * 4), "spark")
    light = np.where(v > 0, 0.72 + 0.3 * np.clip(v / 34, 0, 1), np.where(v > -46, light * (0.42 + 0.5 * np.clip(-v / 46, 0, 1)), light))
    light = np.where((v > 0) & (v < 1 + patch * 4), 1, light)
    # roads
    road, faint = road_field(X, Y, fine, patch, TRODDEN)
    start, start_faint = road_field(X, Y, fine, patch, GATEWAYS)
    gone = np.clip((outside(X, Y) - OUTSKIRTS + 130) / 260 + (patch - 0.5) * 0.9, 0, 1)
    use = (start < road) & (gone < 0.98)
    road, faint = np.where(use, start, road), np.where(use, np.maximum(gone, start_faint), faint)
    inside = (X > X0) & (X < X1) & (Y > Y0 - 40) & (Y < Y1)
    dry = np.where((deep < -2) & (v < 0) & ~inside, np.clip(0.5 - road / (9 + 16 * faint), 0, 1) * (1 - faint) ** 0.8, 0)
    for k, name in enumerate(PATHS):
        soak(np.where(land == k, dry, 0), name)
    light[dry > 0.9] *= 1.04
    light[(road >= 0) & (road < 7) & ~inside & (faint < 0.1)] *= 0.9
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
        square(X, Y, plaza, lay, light)
        yard = (X > SOUTH - 330) & (X < SOUTH + 330) & (Y > 2020) & (Y < KY) | (np.abs(X - SOUTH) < 560) & (np.abs(Y - 2090) < 30)
        lay(yard & inside, "tiles")
        light[inside & ~plaza & ~yard & (st >= 0)] *= 1.08
        edge = np.minimum.reduce([X - CX0, CX1 - X, Y - CY0, CY1 - Y])
        light[inside] *= 1 - 0.4 * np.clip(1 - edge[inside] / 34, 0, 1)
    rim = np.maximum.reduce([CX0 - X, X - CX1, Y - CY1])
    light *= 1 - 0.4 * np.clip(1 - np.abs(rim - 14) / 26, 0, 1) * (Y > CY0 - 60) * ~inside * (rim > 0)
    X, Y = MX, MY
    # on water the light tells how deep it is; the rest is drawn by the shader
    light = np.where(np.isin(out, WATERS), np.clip(deep, 0, 62) / 64, light)
    stop = np.where(deep > 3, 2, 0)
    stop = np.where(v > 0, 3, stop)
    stop[inside] = 0
    if high is not None:
        wall, wet = face >= 0, deep > -14
        bare = np.clip(0.95 + (patch - 0.5) * 2.4 + fine * 0.35 - near / 30, 0, 1) * ((near >= 0) & (near < 60)) * ~wall * ~wet
        soak(bare, "stone")
        rock = (side > -34 - patch * 30) & ~wall & (Y > -60) & ~wet
        lay(wall | rock, "stone")
        light = np.where(wall, 0.9, np.where(rock, np.clip(1.02 + side / 90, 0.45, 1), light))
        light = np.where(~wall & ~rock & (side > -90) & (side < 0), light * (0.62 + 0.38 * np.clip(-side / 90, 0, 1)), light)
        lip = (near > 0) & (near < 9 + fine * 4) & ~wet
        hard = wall | rock | lip
        for _p, height, stairs in MESAS:
            for x, y in stairs:  # the steps, and what lies before and behind them
                up = np.clip((y - Y) / height, 0, 1)
                hard &= ~((np.abs(X - x) < 36 - 17 * up) & (Y > y - height - 26) & (Y < y + 40))
        stop = np.where(hard, 1, stop)
    shift = (patch > 0.52) & np.isin(out, [i for i, (_n, m) in enumerate(LAYERS) if m == 1])
    return out + shift.astype(np.uint8) * 128, light.astype(np.float32), land.astype(np.uint8), stop.astype(np.uint8)


def whole_ground(pool):
    jobs = [(x, y, CHUNK // STEP, min(256, (H - y) // STEP)) for y in range(0, H, 512) for x in range(0, W, CHUNK)]
    jobs = [(x, y, min(w, (W - x) // STEP), h) for x, y, w, h in jobs]
    out = [np.zeros((H // STEP, W // STEP), t) for t in (np.uint8, np.float32, np.uint8, np.uint8)]
    for (x, y, w, h), got in zip(jobs, pool.imap(ground, jobs, 2)):
        for a, b in zip(out, got):
            a[y // STEP:y // STEP + h, x // STEP:x // STEP + w] = b
    return out


# ------------------------------------------------------------------ rock
def cliff(args):
    """One picture of the mountain: its walls, stairs and edges as in the sample, melting into the ground around them."""
    x, y = args
    pad, z = 72, 2
    side = (TILE + 2 * pad) * z
    parts = [km.ground((x - pad, y - pad, side, side, z, top, 0)) for top in range(0, side, 200)]
    colour, solid = np.concatenate([p[1] for p in parts]), np.concatenate([p[3] for p in parts])
    hard = solid == -60
    for _p, height, stairs in MESAS:
        for sx, sy in stairs:
            J, I = np.mgrid[0:side, 0:side]
            X, Y = x - pad + I / z, y - pad + J / z
            hard |= (np.abs(X - sx) < 46) & (Y > sy - height - 26) & (Y < sy + 26)
    if not hard.any():
        return None
    far = distance_transform_edt(~hard) / z
    a = np.clip((44 - far) / 26, 0, 1)
    J, I = np.mgrid[0:side, 0:side]
    X, Y = x - pad + I / z, y - pad + J / z
    wet = 27 - near_lines(X, Y, STREAMS)
    for fx, fy, half in FALLS:
        wet = np.maximum(wet, (1.25 - np.hypot((X - fx) / (half + 22), (Y - fy - 18) / 36)) * 40)
    for lx, ly, rx, ry in CLEAR:
        wet = np.maximum(wet, (1.2 - np.hypot((X - lx) / rx, (Y - ly) / ry)) * min(rx, ry))
    a = np.where(hard, a, a * np.clip((-6 - wet) / 12, 0, 1))  # the water runs in the ground's own picture
    a = (a * a * (3 - 2 * a) * 255)[pad * z:-pad * z, pad * z:-pad * z]
    if a.max() < 6:
        return None
    im = Image.fromarray(np.dstack([np.clip(colour[pad * z:-pad * z, pad * z:-pad * z], 0, 255), a]).astype(np.uint8), "RGBA")
    f = io.BytesIO()
    im.save(f, "WEBP", quality=80, alpha_quality=70, method=5)
    with open(os.path.join(OUT, "cliffs", "%d_%d.dat" % (x // TILE, y // TILE)), "wb") as o:
        o.write(f.getvalue())
    return [x // TILE, y // TILE], len(f.getvalue())


def rock_tiles(stop):
    full = stop.repeat(1, 0)
    out = []
    s = TILE // STEP
    reach = 48 // STEP
    for y in range(0, H, TILE):
        for x in range(0, W, TILE):
            if x + TILE < km.RX or y > 6160:
                continue
            j, i = y // STEP, x // STEP
            if (full[max(0, j - reach):j + s + reach, max(0, i - reach):i + s + reach] == 1).any():
                out.append((x, y))
    return out


# ------------------------------------------------------------------ things
def everything(land, clear):
    """The same things at the same places as in the sample, without its people and monsters."""
    rng = random.Random(41)
    t = km.Things()
    t.dx, t.dy = SX, SY
    km.city(t, rng)
    for i, q in enumerate(t.all):  # the hero's own house, where nobody lives: west of the town square
        if q[3] == "city_house_blue" and abs(q[2] - 5016) < 2 and abs(q[1] - 5128) < 2:
            t.all[i] = q[:3] + ("own_house_1",) + q[4:]
    assert sum(q[3] == "own_house_1" for q in t.all) == 1
    rng = random.Random(41)
    rng.getrandbits(32 * 3929)  # so many the city took when the lands were laid out: whatever changes in it, they stay as they are
    t.dx = t.dy = 0
    km.cliffs(t, rng), km.places(t, rng), km.fire_and_water(t, rng)
    for _, y, x, *_r in km.monsters(t, rng, land, clear):
        t.block(x, y - 10, 44)
    km.grow(t, rng, land, clear, None)
    km.settle(t, rng, land)
    return t


def city_walls():
    """What of the city's walls stops one: x, y, w, h."""
    out = []
    for y, gate in ((Y0, NORTH + SX), (Y1, SOUTH + SX)):
        out += [(X0 - 28, y - 22, gate - 76 - X0 + 28, 24), (gate + 76, y - 22, X1 + 28 - gate - 76, 24)]
    out += [(KX0 + SX, KY + SY - 22, SOUTH - KX0 - 76, 24), (SOUTH + SX + 76, KY + SY - 22, KX1 - SOUTH - 76, 24)]
    for x in (X0, X1):
        out += [(x - 14, Y0, 28, WAY - 70 - Y0), (x - 14, WAY + 190 - 20, 28, Y1 - WAY - 170)]
    out += [(x + SX - 14, Y0, 28, KY - CY0) for x in (KX0, KX1)]
    return out


def main():
    want = sys.argv[1:] or ["ground", "cliffs", "things", "maps"]
    for d in ("ground", "cliffs", "tex"):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
    kept = os.environ.get("KEEP", "/tmp/kingdom_ground.npz")
    with multiprocessing.Pool(4) as pool:
        if "ground" in want or not os.path.exists(kept):
            index, light, land, stop = whole_ground(pool)
            np.savez(kept, index=index, light=light, land=land, stop=stop)
            print("ground", index.shape, flush=True)
        else:
            q = np.load(kept)
            index, light, land, stop = (q[k] for k in ("index", "light", "land", "stop"))
        tiles = os.path.join(OUT, "cliffs")
        if "cliffs" in want:
            for f in os.listdir(tiles):
                os.remove(os.path.join(tiles, f))
            got = [g for g in pool.imap(cliff, rock_tiles(stop), 2) if g]
            print(len(got), "pictures of rock, %.1f MB" % (sum(g[1] for g in got) / 1e6), flush=True)
        if "things" in want or "maps" in want:
            rough = pool.map(km.ground, [(4, 4, MW // 8, MH // 8, 0.125, y) for y in range(0, MH // 8, 200)])
            t = everything(np.concatenate([r[2] for r in rough]), np.concatenate([r[3] for r in rough]))
        if "things" in want:
            whole_stones(index)
            write_things(t, index, light, land, stop)
        if "maps" in want:
            t.all = [q for q in t.all if q[3][0] not in "@%"]
            img = km.draw(t, 0, 0, round(W / 4), round(H / 4), 0.25, pool)
            img.resize((round(W / 8), round(H / 8)), Image.LANCZOS).save(os.path.join(OUT, "minimap.png"))
            a = np.asarray(img.resize((1444, round(1444 * H / W)), Image.LANCZOS), np.float32)
            J, I = np.mgrid[0:a.shape[0], 0:a.shape[1]]
            edge = np.minimum.reduce([I, J, a.shape[1] - 1 - I, a.shape[0] - 1 - J]).astype(np.float32)
            a = a * (0.66 + 0.34 * np.clip(edge / 60.0, 0, 1))[..., None]
            Image.fromarray(a.astype(np.uint8), "RGB").save(os.path.join(OUT, "worldmap.png"))
            print("maps", flush=True)


FINE = ("street_paving", "castle_tiles", "cobble", "dirt_road", "flagstone_ruin")  # what one walks on is as sharp as the houses


def whole_stones(index):
    """A street ends between two stones: a stone lies there whole or not at all."""
    y0, y1, x0, x1 = (int(q) // STEP for q in (Y0 - 60, Y1 + 60, X0 - 60, X1 + 60))
    part = index[y0:y1, x0:x1].copy()
    street = part == NUMBER["paving"]
    who = make_paving.stones()
    J, I = np.mgrid[y0:y1, x0:x1]
    off = who[J % who.shape[0], I % who.shape[1]]
    there = street[np.clip(J - y0 + off[..., 1], 0, y1 - y0 - 1), np.clip(I - x0 + off[..., 0], 0, x1 - x0 - 1)]
    # the joints end with the stones: grass comes right up to them
    joint = who[J % who.shape[0], I % who.shape[1], 2] == 1
    there &= ~(joint & binary_dilation(~there, iterations=3))
    free = np.isin(part % 128, [NUMBER[n] for n in ("grass", "mossflags", "earth", "meadow")])
    _far, (nj, ni) = distance_transform_edt(~free, return_indices=True)
    index[y0:y1, x0:x1] = np.where(there & (free | street), NUMBER["paving"], np.where(street, part[nj, ni], part))


def painting(src):
    if src == "street_paving":
        return make_paving.paint()[0]
    return Image.open(os.path.join(gk.gw.ART, src + ".png")).convert("RGB")


def save_textures():
    """Each painted texture once; the colours of every ground made from it go to the shader."""
    sources, looks = [], []
    for name, mode in LAYERS:
        if name in PLAIN:
            looks.append({"mode": mode, "src": 0, "tint": [round(c / 255, 4) for c in PLAIN[name]], "sat": 1, "mean": [0, 0, 0], "contrast": 1})
            continue
        src, (bright, sat, contrast), tint = gk.TEXTURES[SAME.get(name, name)]
        src = {"paving": "street_paving", "wheat": "wheat_floor"}.get(name, src)  # the wheat itself stands on it: scripts/world/wheat_fields.gd
        if name == "wheat":
            bright, sat, contrast, tint = 1.0, 1.0, 1.0, (1, 1, 1)
        if name != "lava" and src not in sources and src not in FINE:
            sources.append(src)
        im = painting(src)
        mean = np.asarray(im, np.float32).reshape(-1, 3).mean(0) / 255
        looks.append({"mode": mode, "src": 0 if name == "lava" else 100 + FINE.index(src) if src in FINE else sources.index(src), "tint": [round(bright * c, 4) for c in tint], "sat": sat, "mean": [round(float(c), 4) for c in mean], "contrast": contrast})
    for f in os.listdir(os.path.join(OUT, "tex")):
        if f[0].isdigit() or f.startswith("fine"):
            os.remove(os.path.join(OUT, "tex", f))
    for i, src in enumerate(FINE):
        im = painting(src)
        if src == "cobble":
            half = im.width // 2
            small = im.resize((half, half), Image.LANCZOS)
            for at in ((0, 0), (half, 0), (0, half), (half, half)):
                im.paste(small, at)
        im.filter(ImageFilter.UnsharpMask(radius=1, percent=40, threshold=2)).save(os.path.join(OUT, "tex", "fine%d.dat" % i), "WEBP", quality=90, method=6)
    for i, src in enumerate(sources):
        im = painting(src)
        im = im.resize((512, 512), Image.LANCZOS).filter(ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=2))
        im.save(os.path.join(OUT, "tex", "%02d.dat" % i), "WEBP", quality=90, method=6)
    # the current: long streaks at two sizes (red, green) and slow swirls (blue), without a seam
    rng = np.random.default_rng(5)
    flow = []
    for sx, sy in ((1.5, 15), (2.6, 26), (13, 13)):
        q = gaussian_filter(rng.random((256, 256)), (sy, sx), mode="wrap")
        flow.append(np.clip((q.argsort(axis=None).argsort().reshape(q.shape)) / q.size * 255, 0, 255))  # every height equally often
    Image.fromarray(np.stack(flow, -1).astype(np.uint8), "RGB").save(os.path.join(OUT, "tex", "flow.dat"), "WEBP", quality=95, method=6)
    Image.open(os.path.join(km.FLOW, "lava.png")).convert("RGB").save(os.path.join(OUT, "tex", "lava.dat"), "WEBP", quality=88, method=6)
    return len(sources), looks


def write_things(t, index, light, land, stop):
    names, tints, squares, glow = {}, [], {}, []
    walk = np.zeros((H // CELL, W // CELL), np.uint8)
    k = CELL // STEP
    for kind in (3, 2, 1):  # a quarter of a cell is enough
        part = (stop == kind).reshape(H // CELL, k, W // CELL, k).mean((1, 3))
        walk[(part >= 0.3) & (walk == 0)] = kind

    def block(x, y, w, h, kind=1):
        walk[max(0, int(round(y / CELL))):max(0, int(round((y + h) / CELL))), max(0, int(round(x / CELL))):max(0, int(round((x + w) / CELL)))] = kind
    for x, y in BRIDGES:
        way = y - 62  # the middle of the road
        block(x - 146, way - 28, 292, 56, 0), block(x - 138, way - 52, 276, 24), block(x - 138, way + 28, 276, 16), block(x - 86, way + 40, 172, 44, 2)
    walls = city_walls()
    for r in walls:
        block(*r)
    dark = np.ones(light.shape, np.float32)

    def shade(cx, cy, rx, ry, strength):
        x0, x1, y0, y1 = (max(0, int(q)) for q in ((cx - rx) / STEP, (cx + rx) / STEP + 1, (cy - ry) / STEP, (cy + ry) / STEP + 1))
        if x0 < min(x1, dark.shape[1]) and y0 < min(y1, dark.shape[0]):
            J, I = np.mgrid[y0:min(y1, dark.shape[0]), x0:min(x1, dark.shape[1])]
            q = 1 - np.clip((1 - np.hypot((I * STEP + 1 - cx) / rx, (J * STEP + 1 - cy) / ry)) * 2.2, 0, 1) * strength
            dark[J, I] = np.minimum(dark[J, I], q)
    def stand(x, y, w, h, city):
        """A building stands in the ground: worn stones around its foot, darkness right where
        the wall meets them, its shadow to the right, and grass against its corners."""
        x0, x1, y0, y1 = max(0, int((x - w / 2 - 34) / STEP)), int((x + w / 2 + 60) / STEP), max(0, int((y - h * 0.34) / STEP)), int((y + 26) / STEP)
        J, I = np.mgrid[y0:min(y1, dark.shape[0]), x0:min(x1, dark.shape[1])]
        X, Y = I * STEP + 1.0, J * STEP + 1.0
        rough = (km.vnoise(X, Y, 9, 77) - 0.5) * 9 + (km.vnoise(X, Y, 3, 78) - 0.5) * 5
        side, below = np.abs(X - x) - w / 2 + 5, Y - y
        out = np.maximum(side, below)  # how far from the foot
        skirt = (out + rough < 8) & (below > -h * 0.2) & ~np.isin(index[J, I] % 128, PAVED)
        part = index[J, I]
        part[skirt] = NUMBER["mossflags" if city else "earth"]
        index[J, I] = part
        foot = 1 - 0.62 * np.clip(1 - np.maximum(out - 1, 0) / 6, 0, 1) ** 1.4
        cast = np.clip(1 - (X - x - w / 2 + 5) / (min(30, h * 0.22) + 1e-3), 0, 1) * (X > x + w / 2 - 5) * np.clip((below + h * 0.3) / 12, 0, 1) * np.clip((4 - below) / 5, 0, 1)
        dark[J, I] = np.minimum(dark[J, I], np.minimum(foot, 1 - 0.42 * np.clip(cast * 1.6, 0, 1)))
        for way in (-1, 1):
            for far in range(rng.randint(2, 3)):
                grass.append((0, y + rng.uniform(0.5, 2.5), x + way * (w / 2 - 4 - far * rng.uniform(5, 9)), rng.choice(("tuft", "tuft_b")), (1, 1, 1), rng.random() < 0.5, rng.uniform(0.55, 0.85)))
    rng, grass = random.Random(9), []
    for layer, y, x, name, tint, flip, size in t.all:
        if layer == 0 and name in STANDING:
            w, h = gk.size_of(name)
            stand(x, y, w * size, h * size, X0 < x < X1 and Y0 - 60 < y < Y1)
    t.all = [q for q in t.all if q[3] not in UNDERFOOT]
    t.all = [q for q in t.all if not any(abs(q[2] - x) < 150 and -100 < q[1] - y < 46 and q[3] != "stone_bridge" for x, y in BRIDGES)] + grass
    for x, y in BRIDGES:
        t.all.append((-1, y - 62 + 98, x, "toll_bridge", (1, 1, 1), False, 1.0)), t.all.append((0, y - 62 + 43, x, "bridge_rail", (1, 1, 1), False, 1.0))
        shade(x, y - 62 + 52, 150, 16, 0.5)
    count = 0
    for layer, y, x, name, tint, flip, size in sorted(t.all, key=lambda q: (q[0], q[1])):
        if name[0] in "@%" or name == "stone_bridge":
            continue
        if name[0] == "~":
            name = name[1:].split(":")
            extra = int(name[1])
            name = "~" + name[0]
        else:
            extra = 0
            if name not in names:
                w, h = gk.size_of(name)
                spec = {"w": round(w, 2), "h": round(h, 2), "king": name in gk.NEW}
                if "foot" in gk.NEW.get(name, {}):
                    spec["foot"] = gk.NEW[name]["foot"]
                if name in gk.NEW and "strip" in gk.NEW[name]:
                    spec["strip"] = gk.NEW[name]["strip"]
                names[name] = spec
            for r in gk.solids(name, flip):
                if r[0] == "rect":
                    box = [x + r[1] * size, y + r[2] * size, r[3] * size, r[4] * size]
                else:
                    box = [x - r[1] * size, y + (r[2] - r[1]) * size, 2 * r[1] * size, 2 * r[1] * size]
                squares.setdefault((int(x // SQUARE), int(y // SQUARE)), {"t": [], "c": []})["c"].append([round(q) for q in box])
            if layer == 0 and name not in STANDING and not name.startswith(("city_wall_v", "~", "bridge_rail")):
                w = names[name]["w"] * size
                deep = max(4.0, min(w * 0.16, 18))
                shade(x + 3, y - deep * 0.45, w * 0.5, deep, 0.5)
        if list(tint) not in tints:
            tints.append(list(tint))
        square = squares.setdefault((int(x // SQUARE), int(max(0, y) // SQUARE)), {"t": [], "c": []})
        key = name if name[0] == "~" else list(names).index(name)
        square["t"].append([key, round(x, 1), round(y, 1), tints.index(list(tint)), int(flip), round(size, 2), layer, extra])
        count += 1
    for line in LAVA:
        far = 0
        for (ax, ay), (bx, by) in zip(line, line[1:]):
            far += math.hypot(bx - ax, by - ay)
            if far > 90:
                far = 0
                glow.append([round(bx), round(by), 150])
    for x, y, rx, ry in LAVA_LAKES:
        glow += [[round(x + i * rx * 0.55), round(y + j * ry * 0.5), 210] for i in (-1, 0, 1) for j in (-0.6, 0.6)]
    # the ground itself
    wet = np.isin(index, WATERS)
    light = np.where(wet, light, light * dark)
    for f in os.listdir(os.path.join(OUT, "ground")):
        os.remove(os.path.join(OUT, "ground", f))
    n, total = CHUNK // STEP, 0
    both = np.stack([index, np.clip(np.where(wet, np.round(light * 128), np.round(light * 32) * 4), 0, 255).astype(np.uint8)], -1)
    for y in range(0, index.shape[0], n):
        for x in range(0, index.shape[1], n):
            data = zlib.compress(both[y:y + n, x:x + n].tobytes(), 9)
            total += len(data)
            with open(os.path.join(OUT, "ground", "%d_%d.dat" % (x // n, y // n)), "wb") as f:
                f.write(data)
    # what stops one, by squares: solid things, and water or fire that only spells cross
    n = SQUARE // CELL
    for y in range(0, walk.shape[0], n):
        for x in range(0, walk.shape[1], n):
            part = walk[y:y + n, x:x + n]
            for key, m in (("c", part == 1), ("l", part > 1)):
                if m.any():
                    q = squares.setdefault((x // n, y // n), {"t": [], "c": []})
                    q[key] = q.get(key, []) + [[(x + a) * CELL, (y + b) * CELL, w * CELL, h * CELL] for a, b, w, h in rects(m)]
    # and once more for finding a way: one byte for every 16 x 16
    shut = np.zeros((H // 16, W // 16), np.uint8)
    for q in squares.values():
        for x, y, w, h in q["c"] + q.get("l", []):
            shut[max(0, int((y + 3) // 16)):max(0, int(-(-(y + h - 3) // 16))), max(0, int((x + 3) // 16)):max(0, int(-(-(x + w - 3) // 16)))] = 1
    with open(os.path.join(OUT, "walk.dat"), "wb") as f:
        f.write(zlib.compress(shut.tobytes(), 9))
    sources, looks = save_textures()
    lands = land[32 // STEP::64 // STEP, 32 // STEP::64 // STEP]
    areas = [{"name": "Valedorn Castle", "rect": [KX0 + SX, Y0, KX1 - KX0, KY - CY0]}, {"name": "Market Square", "rect": [3330 + SX, SQUARE_N + SY, 700, SQUARE_S - SQUARE_N]}, {"name": "Valedorn", "rect": [X0, Y0, X1 - X0, Y1 - Y0]}]
    for name, x, y in km.SPOTS:
        w, h = (900, 520) if name not in ("Bandits' Hold", "Orc Camp") else (1400, 1100)
        areas.append({"name": name, "rect": [round(x - w / 2), round(y + 40), w, h]})
    data = {"_comment": "Written by tools/build_kingdom.py.", "name": "Valedorn", "id": "kingdom", "size": [W, H], "chunk": CHUNK, "square": SQUARE, "cell": CELL, "player_start": [WEST + 40, round(near_road(WEST + 40))],
            "west": round(near_road(0)), "sources": sources, "fine": len(FINE), "looks": looks, "bed": NUMBER["shallow"], "wheat": [list(f[:4]) + next(([round(q[2]), round(q[1])] for q in t.all if q[3] == "scarecrow" and f[0] < q[2] < f[2] and f[1] < q[1] < f[3]), []) for f in FIELDLIST if f[4] == "wheat"], "sprites": names, "tints": tints, "glow": glow, "gates": {"front": [[NORTH + SX, Y0 + 1], [SOUTH + SX, Y1 + 1]], "side": [[X0, WAY - 70, WAY + 190], [X1, WAY - 70, WAY + 190]]},
            "city": [X0, Y0, X1 - X0, Y1 - Y0], "lands": ["Royal Fields", "The Scorchlands", "Ironridge", "Shadowfen", "Forgotten Crownlands"], "land": ["".join(str(int(q)) for q in row) for row in lands], "areas": areas,
            "names": [[n, l, round(x), round(y)] for n, l, x, y in km.NAMES], "spots": [[n, round(x), round(y)] for n, x, y in km.SPOTS],
            "cliffs": sorted([int(q) for q in f[:-4].split("_")] for f in os.listdir(os.path.join(OUT, "cliffs"))), "walls": [[round(q) for q in r] for r in walls],
            "squares": {"%d,%d" % key: q for key, q in sorted(squares.items())}}
    with open(os.path.join(gk.ROOT, "data", "maps", "kingdom.json"), "w") as f:
        json.dump(data, f, separators=(",", ":"), default=lambda o: o.item())
    print(count, "things of", len(names), "kinds; ground %.1f MB" % (total / 1e6), flush=True)
    check(walk, squares)


def rects(part):
    """Few boxes that together cover what is set, in cells."""
    part, out = part.copy(), []
    for j in range(part.shape[0]):
        i = 0
        while i < part.shape[1]:
            if not part[j, i]:
                i += 1
                continue
            w = 1
            while i + w < part.shape[1] and part[j, i + w]:
                w += 1
            h = 1
            while j + h < part.shape[0] and part[j + h, i:i + w].all():
                h += 1
            part[j:j + h, i:i + w] = False
            out.append((i, j, w, h))
            i += w
    return out


def near_road(x):
    (ax, ay), (bx, by) = next((a, b) for a, b in zip(km.ROADS[0], km.ROADS[0][1:]) if a[0] <= x <= b[0])
    return ay + (by - ay) * (x - ax) / (bx - ax)


def check(walk, squares):
    """Can one walk along every road, and to every place?"""
    free = walk == 0
    for q in squares.values():
        for x, y, w, h in q["c"]:
            free[max(0, int(y // CELL)):max(0, int(-(-(y + h) // CELL))), max(0, int(x // CELL)):max(0, int(-(-(x + w) // CELL)))] = False
    # as wide as the hero
    from scipy.ndimage import binary_erosion
    wide = binary_erosion(free, np.ones((2, 2)))
    lots, _ = label(wide, np.ones((3, 3)))
    home = lots[int(near_road(200) // CELL), 200 // CELL]
    print("start", home, "free %.2f, reached %.3f of it" % (free.mean(), (lots == home).sum() / wide.sum()))
    for n, line in enumerate(km.ROADS):
        bad, far = [], 0
        for (ax, ay), (bx, by) in zip(line, line[1:]):
            for k in range(max(1, int(math.hypot(bx - ax, by - ay) / 16))):
                x, y = ax + (bx - ax) * k * 16 / max(1, math.hypot(bx - ax, by - ay)), ay + (by - ay) * k * 16 / max(1, math.hypot(bx - ax, by - ay))
                j, i = int(y // CELL), int(x // CELL)
                if 0 <= j < lots.shape[0] and 0 <= i < lots.shape[1] and not (lots[max(0, j - 3):j + 4, max(0, i - 3):i + 4] == home).any():
                    bad.append((round(x), round(y)))
        if bad:
            print("road", n, "is shut at", len(bad), "steps:", bad[:4], bad[-1])
    for name, x, y in km.SPOTS:
        j, i = int((y + 180) // CELL), int(x // CELL)
        if not (lots[max(0, j - 20):j + 20, max(0, i - 20):i + 20] == home).any():
            print("nobody gets to", name)


if __name__ == "__main__":
    main()
