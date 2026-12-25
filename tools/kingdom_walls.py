"""Cuts the city walls of Valedorn out of their PixelLab drawings.

    python3 -I tools/kingdom_walls.py

Writes the props city_gate, city_tower, city_tower_low (at the west and east
gates, so that one sees the road and its doors), city_wall_h and city_wall_h2 (repeat
sideways), city_wall_v (the wall running away from us, repeats downwards) and
the doors that shut at night (village_gates.gd): city_leaf_l and city_leaf_r for
the gatehouses, city_leaf_open and city_leaf_shut for the west and east gates.
Their sizes go to data/maps/kingdom_sizes.json. Then run tools/build_kingdom.py.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source", "kingdom_walls")
OUT = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
GREEN = os.path.join(ROOT, "assets", "environments", "greenfield", "props")
PX = 1.5  # drawn pixels for one of the game's
GREY = np.array([0.3, 0.59, 0.11])


def cut(name, seeds=()):
    """The drawing without its reddish backdrop: all of it that reaches the edge, or a seed."""
    a = np.array(Image.open(os.path.join(SRC, name + ".png")).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lab, _ = nd.label((r - g > 28) & (b - g > 4) & (r > 70))
    ids = set(lab[0]) | set(lab[-1]) | set(lab[:, 0]) | set(lab[:, -1]) | {lab[y, x] for x, y in seeds}
    back = np.isin(lab, [i for i in ids if i])
    solid, _ = nd.label(~back)
    back |= solid != np.argmax(np.bincount(solid.ravel())[1:]) + 1  # and nothing that flies about
    return np.dstack([a, np.where(back, 0, 255)]).astype(np.uint8)


def stone(p):
    q = p[..., :3].astype(int)
    return (p[..., 3] > 0) & (q.max(-1) - q.min(-1) < 48)


def like(p, ref):
    """Gives the stone of `p` the colours that the stone of `ref` has at the same place in the row from dark to light."""
    m, n = stone(p), stone(ref)
    cols = ref[n][:, :3].astype(float)
    cols = cols[np.argsort(cols @ GREY)]
    smooth = nd.uniform_filter1d(cols, max(3, len(cols) // 60), axis=0, mode="nearest")
    lum = p[m][:, :3].astype(float) @ GREY
    rank = (np.searchsorted(np.sort(lum), lum) / len(lum) * (len(smooth) - 1)).astype(int)
    out = p.copy()
    out[m, :3] = (smooth[rank] * 0.9 + p[m][:, :3] * 0.1).clip(0, 255)
    return out


def repeat(p, low, high, lap):
    """A piece of `p` whose right end goes on in its left end: joined along the line where the two differ least."""
    best = None
    q = np.where(p[..., 3:] > 0, p, 0).astype(float)
    for at in range(low, high + 1):
        if at + lap > p.shape[1]:
            break
        d = np.abs(q[:, :lap] - q[:, at:at + lap]).sum(-1)
        cost = d.copy()
        for y in range(1, len(d)):
            up = cost[y - 1]
            cost[y] += np.minimum(up, np.minimum(np.append(up[1:], 1e9), np.append(1e9, up[:-1])))
        if best is None or cost[-1].min() < best[0]:
            best = (cost[-1].min(), at, cost)
    _, at, cost = best
    out = p[:, :at].copy()
    x = int(np.argmin(cost[-1]))
    for y in range(len(cost) - 1, -1, -1):
        out[y, :x] = p[y, at:at + x]
        if y:
            x = max(0, x - 1) + int(np.argmin(cost[y - 1][max(0, x - 1):x + 2]))
    return out


def save(a, name, sizes=None, px=PX):
    Image.fromarray(a).save(os.path.join(OUT, name + ".png"))
    if sizes is not None:
        sizes[name] = {"w": round(a.shape[1] / px, 1), "h": round(a.shape[0] / px, 1)}
    print(name, a.shape[1], a.shape[0])


def main():
    whole = cut("gatehouse", [(249, 300), (249, 360)])
    half = whole[5:386, 63:249]
    # the tower alone: what is right of it is its own left side, the other way round
    tower = half[:, :119].copy()
    m = tower[..., 3] > 0
    for y in range(68, tower.shape[0]):
        tower[y, 118 - np.arange(119)[~m[y]], 3] = 0
    gate = np.concatenate([half, half[:, ::-1]], 1)
    gate[:34, 186:] = 0
    gate[:34, 255:365] = half[:34, :110]  # both pennants in the same wind

    # the wall: bright and even in the middle of its drawing
    lit = tower[150:, 30:88]
    wall = cut("wall")
    run = like(wall[34:, 172:448], lit)
    run = repeat(run, 190, 236, 40)
    run[-1][run[-1][:, 3] > 0, :3] = (20, 22, 30)
    slit = half[262:284, 54:66].copy()
    second = run.copy()
    for x in (run.shape[1] // 4, run.shape[1] * 3 // 4):
        second[74:96, x - 6:x + 6] = slit
    # ivy, from the end of the drawing where it grows
    ivy = wall[34:, 420:488]
    leaf = (ivy[..., 1].astype(int) - ivy[..., 2] > 26) & (ivy[..., 3] > 0) & (ivy[..., 1] > 60)
    leaf = nd.binary_dilation(leaf, iterations=1)
    at = run.shape[1] - 74
    second[:, at:at + 68][leaf] = ivy[leaf]
    side = cut("walk")
    side = side[8:250, 34:95]
    side = like(side, lit)
    side = np.swapaxes(repeat(np.swapaxes(side, 0, 1), 95, 190, 24), 0, 1)

    # the doors fill the arch, behind its stones
    x0, x1, top, low = 134, 237, 233, 364
    J, I = np.meshgrid(np.arange(x0, x1 + 1), np.arange(top, low))
    arch = (I >= top + 52) | (np.hypot(J - 185.5, I - top - 52) < 52.5)
    door = cut("door")
    ys, _ = np.nonzero(door[..., 3])
    door = door[ys.min():ys.max() + 1, 17:176]  # the bands end with the wood
    wood = door[..., :3].astype(float) * np.array([1.5, 1.36, 1.22]) + 6
    iron = door[..., 2] >= door[..., 0]
    wood[iron] = door[..., :3][iron] * 1.15 + 4
    door[..., :3] = wood.clip(0, 255)
    solid = Image.fromarray(np.dstack([door[..., :3], np.full(door.shape[:2], 255, np.uint8)]))
    deep = solid.crop((0, 60, door.shape[1], door.shape[0])).resize((x1 - x0 + 1, low - top - 36), Image.LANCZOS)
    planks = solid.crop((0, 12, door.shape[1], 52)).resize((x1 - x0 + 1, 36), Image.LANCZOS)
    shut = np.concatenate([np.array(planks), np.array(deep)])
    shut[..., 3] = arch * 255
    near = arch & ~nd.binary_erosion(arch, iterations=5, border_value=0)
    near[-1] = False
    shut[near, :3] = shut[near, :3] * 0.55  # in the shade of the arch
    print("doors", (x0, top), "in", gate.shape)
    sizes_path = os.path.join(ROOT, "data", "maps", "kingdom_sizes.json")
    sizes = json.load(open(sizes_path))
    save(gate, "city_gate", sizes)
    save(tower, "city_tower", sizes)
    low = np.array(Image.open(os.path.join(SRC, "low_tower.png")).convert("RGBA"))
    ys, xs = np.nonzero(low[..., 3] > 128)
    low = low[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    low[..., 3] = np.where(low[..., 3] > 128, 255, 0)
    save(low, "city_tower_low", sizes)
    save(run, "city_wall_h", sizes)
    save(second, "city_wall_h2", sizes)
    save(side, "city_wall_v", sizes)
    with open(sizes_path, "w") as f:
        json.dump(sizes, f, indent=1)
    save(shut[:, :52], "city_leaf_l")
    save(shut[:, 52:], "city_leaf_r")
    # the long leaves of the west and east gates: Ashbrook's, longer and in this door's colours
    def oak(p):
        want, have = shut[60:, :][shut[60:, :, 3] > 0][:, :3].astype(float), p[p[..., 3] > 0][:, :3].astype(float)
        out = p.copy()
        out[..., :3] = ((p[..., :3] - have.mean(0)) * (want.std(0) / have.std(0)) + want.mean(0) * 1.08).clip(0, 255)
        return out
    long = np.array(Image.open(os.path.join(GREEN, "wall_leaf_shut.png")).convert("RGBA"))
    more = np.concatenate([long[:312], long[208:312], long[312:560], long[560:664], long[560:]])
    trim = (more.shape[0] - 1020) // 2
    save(oak(more[trim:trim + 1020]), "city_leaf_shut")
    leaf = np.array(Image.open(os.path.join(GREEN, "wall_leaf_open.png")).convert("RGBA"))
    save(oak(leaf), "city_leaf_open")


main()
