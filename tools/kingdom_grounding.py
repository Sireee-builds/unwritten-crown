"""Pictures of the kingdom that stand firmly on its ground (run once after changing the sources):

    python3 tools/kingdom_grounding.py

- the city's fountain, 16 frames (PixelLab), only its water moves
- the toll bridge: one arch over the water, both ends open to the road; the rail in front is
  a picture of its own (bridge_rail), so that the hero walks behind it
- moving things whose picture had empty rows below its foot lose them, or they would float
"""
import json
import os

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, gaussian_filter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROPS = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
SOURCE = os.path.join(ROOT, "hero_source", "kingdom_moving")
SIZES = os.path.join(ROOT, "data", "maps", "kingdom_sizes.json")
sizes = json.load(open(SIZES))


def fountain():
    a = np.array(Image.open(os.path.join(SOURCE, "city_fountain_192x192.png")).convert("RGBA"))
    frames = [a[:, i * 192:i * 192 + 192] for i in range(16)]
    first = frames[0]
    c = first[..., :3].astype(int)
    wet = binary_dilation((first[..., 3] > 100) & (c[..., 2] > c[..., 0] + 30), iterations=2)
    wet[150:] = False
    sheet = Image.new("RGBA", (4 * 192, 4 * 185))
    for i, f in enumerate(frames):
        c = f[..., :3].astype(int)
        spark = binary_dilation((c[..., 0] > c[..., 2] + 60) & (c[..., 1] > 130), iterations=1)
        out = np.where((wet & ~spark)[..., None], f, first)
        sheet.paste(Image.fromarray(out[:185]), (i % 4 * 192, i // 4 * 185))
    sheet.save(os.path.join(PROPS, "fountain.png"), optimize=True)
    sizes["fountain"] = {"h": 113.7, "strip": [4, 4, 16, 11], "w": 118.0}


def bridge():
    a = np.array(Image.open(os.path.join(SOURCE, "stone_bridge.png")).convert("RGBA")).astype(float)
    # a wider roadway: 50 more rows of its stones, joined where they look most alike
    cut, more, lap = 176, 50, 34
    top, bottom = a[:cut + lap // 2], a[cut - more - lap // 2:]
    m = ((top[-lap:, :, :3] - bottom[:lap, :, :3]) ** 2).sum(2)
    way = m.copy()
    for x in range(1, way.shape[1]):
        p = way[:, x - 1]
        way[:, x] += np.minimum(p, np.minimum(np.r_[1e18, p[:-1]], np.r_[p[1:], 1e18]))
    seam = top[-lap:].copy()
    at = int(way[:, -1].argmin())
    for x in range(way.shape[1] - 1, -1, -1):
        seam[at:, x] = bottom[at:lap, x]
        if x:
            lo = max(0, at - 1)
            at = lo + int(way[lo:at + 2, x - 1].argmin())
    a = np.concatenate([top[:-lap], seam, bottom[lap:]])
    a = np.concatenate([a[:, :130], a[:, 255:770], a[:, 894:]], 1)
    h, w = a.shape[:2]
    grow = h - 416
    Y, X = np.mgrid[0:h, 0:w]
    end = np.minimum(X, w - 1 - X)
    rng = np.random.default_rng(4)
    rough = gaussian_filter(rng.random((h, w)), 5)
    rough = (rough - rough.min()) / (rough.max() - rough.min())
    # on land the side arches are under the earth
    base = 262 + grow
    under = (end < 145) & (Y > np.where(end < 76, 326 + grow, base + 6 * rough))
    a[under] = 0
    # the road comes in over the first stones
    deck = (Y > 122) & (Y < 212 + grow) & (end < 120) & ~((Y > 190 + grow) & (end > 14) & (end < 62))
    keep = np.clip((end - 14 + (rough - 0.5) * 95) / 16, 0, 1)
    a[..., 3] = np.where(deck, a[..., 3] * keep, a[..., 3])
    # under the arch the water lies in the shadow
    hole = (a[..., 3] < 20) & (Y > base) & (X > 200) & (X < w - 200)
    dark = np.clip(1 - (Y - base) / (h - base), 0, 1) ** 0.7 * 170
    a[hole] = 0
    a[..., 3] = np.where(hole, dark, a[..., 3])
    out = a.astype(np.uint8)
    Image.fromarray(out).save(os.path.join(PROPS, "toll_bridge.png"), optimize=True)
    rail = out.copy()
    mid = (np.abs(X - 170) < 21) | (np.abs(X - 387) < 21) | (np.abs(X - 604) < 21)
    top = np.where((end > 17) & (end < 58), 192, np.where(end < 74, 213, np.where(mid, 207, 224))) + grow
    rail[Y < top] = 0  # the stones of the roadway stay on the ground
    rail[hole] = 0
    Image.fromarray(rail).save(os.path.join(PROPS, "bridge_rail.png"), optimize=True)
    u = 0.36
    sizes["toll_bridge"] = {"h": round(h * u, 1), "w": round(w * u, 1)}
    sizes["bridge_rail"] = {"h": round(h * u, 1), "w": round(w * u, 1), "foot": round((h - base) * u, 1)}
    print("bridge", w, h, sizes["toll_bridge"], "roadway from %.1f to %.1f" % (113 * u, (222 + grow) * u))


def trim():
    for name in ("brazier", "royal_banner", "orc_banner", "bandit_banner", "trader_horse_stands"):
        path = os.path.join(PROPS, name + ".png")
        im = Image.open(path).convert("RGBA")
        assert sizes[name]["strip"][1] == 1
        last = im.getchannel("A").point(lambda p: 255 * (p > 60)).getbbox()[3]
        if im.height - last > 1:
            sizes[name]["h"] = round(sizes[name]["h"] * (last + 1) / im.height, 2)
            im.crop((0, 0, im.width, last + 1)).save(path, optimize=True)
            print(name, "stands", im.height - last - 1, "rows lower")


fountain(), bridge(), trim()
json.dump(sizes, open(SIZES, "w"), indent=0, sort_keys=True)
