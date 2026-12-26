"""The guild's second round of polished movements, from hero_source/guild/polish/<who>_<clip>_<way>.png.

    python3 tools/polish_guild_moves_2.py

Writes hero_source/guild/frames and adds to timing.json (run tools/polish_guild_moves.py before it)."""
import json, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from polish_guild_moves import G, WAYS, cells, clean, light, save

STAND = [0]
MOVES = {
    # new clip in frames/: (the drawings, what to do, pictures for each way, more facts)
    "halla/ultimate": ("halla_sun", {
        "east": [0, 1, 2, 2, 3, 3, 4, 4, 5, 6, 6, 7] + [8] * 10 + [9, 9] + [10] * 18 + [11, 11, 11, 12],
        "south": [0, 1, 2, 2, 3, 3, 4, 4, 5, 6, 6, 7] + [8] * 10 + [9] * 20 + [10, 10, 11, 12],
        "north": [0, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 3] + [4, 4, 5, 5, 6, 6, 6, 6, 6, 6, 7, 7] + [8] * 18 + [9, 10, 11, 12]},
        {"throws_at": 11, "effect_at": 13, "lands_at": 24}),
    "kestrel/split_arrow": ("kestrel_split", {
        "east": [0, 1, 1, 2, 2, 3, 3, 4, 5, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12],
        "south": [0, 1, 1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12],
        "north": [0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 6, 6, 7, 8, 9, 10, 12]}, {"arrow_at": 12, "effect_at": 12, "feet": 10}),
    "kestrel/pinning_shot": ("kestrel_pin", [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 8, 9, 9, 9, 10, 10, 10, 11, 11, 12], {"arrow_at": 15, "effect_at": 18, "feet": 10}),
    "kestrel/arrow_rain": ("kestrel_rain", [0, 1, 2, 3, 4, 5, 6, 6, 7, 7, 3, 4, 6, 7, 7, 3, 4, 6, 7, 7] + [8] * 20 + [9, 9, 10, 10, 11, 11, 12], {"arrow_at": [8, 13, 18], "effect_at": 13, "feet": 10}),
    "kestrel/ultimate": ("kestrel_hunt", [0, 1, 1, 2, 2, 3, 3, 3, 3, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8, 8, 8, 9, 9, 9] + [7, 7, 8, 8, 9, 9] * 3 + [10, 10, 11, 11, 12], {"effect_at": 14, "feet": 10}),
    "nyra/poisoned_blades": ("nyra_poison", {
        "east": [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12],
        "south": [0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 10, 12],
        "north": [0, 11, 11, 9, 9, 9, 9, 9, 8, 8, 8, 8, 8, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12]}, {"effect_at": 13}),
    "edda/attack": ("edda_throw", {
        "east": [0, 1, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 10, 11, 12],
        "south": [0, 1, 2, 2, 3, 3, 4, 4, 5, 6, 6, 7, 7, 8, 8, 9, 10, 11, 12],
        "north": [0, 9, 8, 8, 7, 7, 7, 7, 7, 6, 6, 6, 7, 7, 8, 9, 10, 11, 12]}, {"arrow_at": 9}),
}


# movements that stay as they are drawn, only held as long as their new effect needs
HELD = {
    "garrick/war_cry": ([0, 1, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 4, 4, 3, 3, 4, 4, 5, 5, 4, 4, 5, 5, 6, 6, 7, 7, 8], {"effect_at": 3, "effect_behind": True}),
    "garrick/ground_breaker": ([0, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 4, 4, 5, 5, 4, 4, 5, 5, 6, 6, 6, 7, 7, 8], {"effect_at": 6}),
    "corvin/attack": ([0, 1, 1, 1, 2, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8], {"arrow_at": 7}),
    "corvin/chain_spark": ([0, 1, 1, 1, 2, 2, 2, 3, 3, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 7, 7, 8], {"effect_at": 7}),
    "corvin/storm_cloud": ([0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5] + [3, 3, 4, 4, 5, 5] * 4 + [6, 6, 7, 7, 8], {"effect_at": 3}),
    "corvin/gust": ([0, 1, 1, 1, 2, 2, 2, 3, 3, 4, 4, 3, 3, 4, 4, 3, 3, 4, 4, 3, 3, 5, 5, 6, 6, 7, 7, 8], {"effect_at": 7}),
    "corvin/ultimate": ([0, 1, 1, 1, 2, 2, 2] + [3, 3, 4, 4, 5, 5, 6, 6, 5, 5, 4, 4] * 3 + [6, 6, 7, 7, 8], {"effect_at": 4}),
    "liora/second_breath": ([0, 1, 1, 2, 2, 2] + [3, 3, 3, 4, 4, 4] * 4 + [5, 5, 5, 5, 6, 6, 6, 7, 7, 8], {"effect_at": 4, "behind_after": 15}),
}


def venom(im, blue=False):
    """the flat green (or blue) cuts of the drawings become light: white in the middle, clear at the edge"""
    a = np.asarray(im).astype(np.float32).copy()
    r, g, b, k = [a[..., i] for i in range(4)]
    m = (k > 60) & (g > 130) & (g - np.maximum(r, b) > 40)
    m |= (k > 60) & (g > 225) & (r > 170) & (b > 150) & (g > b + 6)
    if blue:
        m = (k > 60) & (b > 150) & (b - r > 60)
        m |= (k > 60) & (b > 240) & (g > 225) & nd.binary_dilation(m, iterations=3)
    l, n = nd.label(nd.binary_closing(m, np.ones((3, 3))), np.ones((3, 3)))
    size = np.bincount(l.ravel())
    size[0] = 0
    big = size[l] > 260
    if not big.any():
        return im
    u = np.clip(nd.distance_transform_edt(big) / 5, 0, 1)[..., None]
    c = np.array([50, 130, 240] if blue else [70, 214, 50]) * (1 - u) + np.array([226, 244, 255] if blue else [236, 255, 196]) * u
    a[..., :3] = np.where(big[..., None], c, a[..., :3])
    a[..., 3] = np.where(big, 255 * (.45 + .55 * u[..., 0]), a[..., 3])
    return Image.fromarray(a.astype("uint8"))


if __name__ == "__main__":
    path = os.path.join(G, "timing.json")
    timing = json.load(open(path))
    for clip, (drawings, pictures, facts) in MOVES.items():
        who, name = clip.split("/")
        for way in WAYS:
            o = [clean(p, {"kestrel": 400, "edda": 700, "halla": 60}.get(who, 60)) for p in cells("polish/%s_%s" % (drawings, way))]
            if who == "nyra":
                o = [venom(p) for p in o]
            if who == "halla":
                o = [light(p, (240, 150, 44), (255, 246, 208), 420)[0] if i in (7, 10) and way != "north" else p for i, p in enumerate(o)]
            save(who, name, way, o)
        timing[clip] = dict(pictures=pictures, **facts)
    for clip, (pictures, facts) in HELD.items():
        timing[clip] = dict(pictures=pictures, **facts)
    for clip in ("attack", "chain_spark"):
        for way in WAYS:
            save("corvin", clip, way, [venom(p, True) for p in cells("polish/corvin_%s_%s_before" % (clip, way))])
    json.dump(timing, open(path, "w"), indent=1)
