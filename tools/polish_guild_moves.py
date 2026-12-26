"""The guild's polished movements, from the drawings in hero_source/guild/polish.

    python3 tools/polish_guild_moves.py

Halla's flurry (pictures 384 wide, the spear reaches far), Kestrel's shot, and the grey smears of Garrick's cleave and of
Nyra's ultimate turned into light. Writes hero_source/guild/frames and hero_source/guild/timing.json: which picture shows
at every fifteenth of a second."""
import json, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

G = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "hero_source", "guild")
WAYS = ("south", "east", "north")


def cells(path):
    s = Image.open(os.path.join(G, path + ".png")).convert("RGBA")
    return [s.crop((i, 0, i + 256, 256)) for i in range(0, s.width, 256)]


def clean(im, least=90):
    """what flies about on its own goes"""
    a = np.asarray(im).copy()
    a[a[..., 3] < 60] = 0
    l, n = nd.label(a[..., 3] > 0, np.ones((3, 3)))
    size = np.bincount(l.ravel())
    size[0] = 0
    a[(size[l] < least) & (l > 0)] = 0
    return Image.fromarray(a)


def save(who, clip, way, pictures):
    w, h = pictures[0].size
    s = Image.new("RGBA", (w * len(pictures), h))
    for i, p in enumerate(pictures):
        s.paste(p, (i * w, 0))
    s.quantize(255, method=Image.Quantize.FASTOCTREE).save(os.path.join(G, "frames", who, "%s_%s.png" % (clip, way)), optimize=True)
    print(who, clip, way, len(pictures), "pictures", w, "wide")


def flurry():
    """ready, drawn back, thrust, thrust, coming back, ready"""
    def wide(im, dx=0):
        o = Image.new("RGBA", (384, 256))
        o.paste(im, (64 + dx, 0))
        return o

    def add(im, piece, x, y):
        l = Image.new("RGBA", im.size)
        l.paste(piece, (x, y))
        return Image.alpha_composite(im, l)

    for way in WAYS:
        new, old = cells("polish/halla_flurry_" + way), cells("polish/halla_flurry_%s_before" % way)
        dx = {"south": -30, "east": -34, "north": 30}[way]
        new = [clean(p, 60) for p in new]
        ready = wide(clean(old[1], 60), dx)
        if way == "east":
            head = new[1].crop((156, 104, 256, 150))
            thrust = add(wide(new[3]), head, 64 + 246, 104 + 9)
            back = add(wide(new[2]), new[1].crop((2, 112, 24, 136)), 64 - 20, 112 + 5)
            o = [ready, back, thrust, thrust, wide(new[5]), ready]
        elif way == "south":
            o = [ready, wide(clean(old[2], 60), dx - 8), wide(new[1]), wide(new[3]), wide(new[4]), ready]
        else:
            butt = clean(old[1], 60).crop((236, 0, 256, 256))
            o = [ready, wide(clean(old[2], 60), dx + 8), wide(new[1]), wide(new[2]), wide(new[7]), ready]
        save("halla", "flurry", way, o)


def shot():
    for way in WAYS:
        new = [clean(p, 400) for p in cells("polish/kestrel_attack_" + way)]
        stand = cells("frames/kestrel/stand_" + way)[0]
        save("kestrel", "attack", way, [stand] + new)


def light(im, dark, bright, least):
    """the great grey smears of a blade become light: clear at their dark end"""
    a = np.asarray(im).astype(np.float32).copy()
    rgb = a[..., :3]
    lum, sat = rgb.max(2), rgb.max(2) - rgb.min(2)
    m = (lum > 92) & (sat < 34) & (a[..., 3] > 100)
    solid = nd.binary_opening(m, np.ones((3, 3)))
    l, n = nd.label(solid, np.ones((3, 3)))
    size = np.bincount(l.ravel())
    size[0] = 0
    big = nd.binary_dilation(size[l] >= least, np.ones((3, 3)), 3) & (sat < 60) & (lum > 60) & (a[..., 3] > 60)
    if not big.any():
        return im, 0
    u = np.clip((lum - 110) / 130, 0, 1)[..., None]
    c = np.asarray(dark) * (1 - u) + np.asarray(bright) * u
    a[..., :3] = np.where(big[..., None], c, rgb)
    a[..., 3] = np.where(big, 255 * np.clip(.24 + .76 * u[..., 0], 0, 1), a[..., 3])
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8")), int(big.sum())


def smears():
    for who, clip, dark, bright, at in (("garrick", "cleave", (246, 142, 44), (255, 244, 206), {"east": (3, 4), "south": (2, 3), "north": (2, 3)}),
                                        ("nyra", "ultimate", (104, 48, 190), (246, 232, 255), {"east": (2, 3, 4, 5), "south": (2, 3, 4)})):
        for way in WAYS:
            o = cells("polish/%s_%s_%s_before" % (who, clip, way))
            seen = []
            for i in at.get(way, ()):
                o[i], n = light(o[i], dark, bright, 330 if who == "garrick" else 1000)
                seen.append(n)
            save(who, clip, way, o)
            print("   light on", seen)


TIMING = {
    "about": "pictures: which picture of the strip shows at every 1/15 second. effect_at: when the effect begins; it shows one picture every 1/15 second.",
    "halla/flurry": {"wide": 384, "pictures": [0, 1, 2, 3, 1, 2, 3, 1, 2, 3, 1, 2, 3, 1, 2, 2, 3, 3, 4, 4, 5], "effect_at": 0, "effect_middle": [104, -98]},
    "kestrel/attack": {"pictures": {"east": [0, 1, 3, 4, 5, 6, 6, 7, 8, 8, 9, 10, 11, 12, 13, 0], "south": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 13, 0], "north": [0, 1, 2, 3, 4, 5, 6, 6, 7, 7, 9, 10, 11, 12, 13, 0]}, "arrow_at": 10},
    "garrick/cleave": {"pictures": [0, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 5, 6, 6, 7, 7, 8], "effect_at": 3, "effect_middle": [0, -92]},
    "garrick/ultimate": {"pictures": [0, 1, 2, 2, 3, 3, 4, 4, 5, 5, 5, 6, 7, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 10, 10, 10, 11, 11, 12, 12], "effect_at": 4, "lands_at": 13},
    "nyra/ultimate": {"pictures": [1, 1, 1, 1, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 7, 7, 8, 8, 8, 8], "effect_at": 2, "gone_until": 20, "stands_then": 185, "opens_at": 25},
    "torren/shield_wall": {"pictures": [0, 0, 1, 1, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 6, 6, 6, 7, 7, 8], "effect_at": 3, "effect_foot": [118, 8]},
}

if __name__ == "__main__":
    flurry()
    shot()
    smears()
    json.dump(TIMING, open(os.path.join(G, "timing.json"), "w"), indent=1)
