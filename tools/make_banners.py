"""Makes the banners that announce places, quests, levels, honours, achievements and
attacks: assets/ui/banners/<style>.png. Each land has its own material: oak, wheat-gold
cloth, snowy stone, mossy wood, cracked ember rock, torn violet cloth, the city's red.

    python3 tools/make_banners.py [sheet.png]

A banner is a left end, a piece that repeats and a right end, so it grows with its words
(scripts/ui/announcement.gd). The materials are painted here, on a coarse grid like the
rest of the art; what decorates the ends is cut from the game's own painted props.
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "assets/ui/banners")
END, MID, HIGH = 88, 128, 104  # on the coarse grid; every step is two pixels
WIDE = END * 2 + MID
TOP, LOW = 38, 80  # the body
PROPS = {"g": "assets/environments/greenfield/props/", "k": "assets/environments/kingdom/props/"}
X, Y = np.meshgrid(np.arange(WIDE), np.arange(HIGH))
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def noise(seed, sx, sy):
    """Soft noise from 0 to 1 that repeats after MID."""
    n = nd.gaussian_filter(np.random.default_rng(seed).random((HIGH, MID)), (sy, sx), mode="wrap")
    n = (n - n.min()) / (n.max() - n.min())
    return n[:, (np.arange(WIDE) - END) % MID]


def ramp(v, colours):
    """Flat steps of colour, as painted by hand, from dark to light."""
    c = np.array([rgb(h) for h in colours])
    return c[np.clip((v * len(c)).astype(int), 0, len(c) - 1)]


def cloth(seed, colours):
    fold = np.sin((X - END) * 2 * np.pi / MID * 3 + noise(seed, 9, 6) * 7 + Y * 0.10)
    return ramp(0.46 + fold * 0.17 + (noise(seed + 1, 3, 1) - 0.5) * 0.35 - (Y - TOP) / (LOW - TOP) * 0.22 + 0.1, colours)


def wood(seed, colours, boards=3):
    tall = (LOW - TOP) / boards
    board = np.clip(((Y - TOP) / tall).astype(int), 0, boards - 1)
    grain = noise(seed, 14, 0.7) * 0.75 + noise(seed + 1, 4, 0.5) * 0.3
    shift = np.array([0.0, 0.07, -0.05, 0.03])[board]
    v = grain * 0.9 + shift
    into = (Y - TOP) - board * tall
    v = np.where(into < 1, v + 0.2, v)
    c = ramp(v, colours)
    c[(into > tall - 1.5)] = rgb(colours[0]) * 0.55
    return c


def stone(seed, colours, cracks=None, many=26):
    dice = np.random.default_rng(seed)
    px, py = dice.random(many) * MID, TOP + dice.random(many) * (LOW - TOP)
    far = np.stack([np.hypot(np.minimum(abs((X - END) % MID - a), MID - abs((X - END) % MID - a)) * 0.75, (Y - b) * 1.25) for a, b in zip(px, py)])
    order = np.sort(far, 0)
    edge = order[1] - order[0] + (noise(seed + 2, 1, 1) - 0.5) * 1.3
    tone = dice.random(many)[far.argmin(0)]
    c = ramp(tone * 0.4 + noise(seed + 1, 2, 2) * 0.55, colours)
    if cracks is None:
        c[edge < 1.0] = rgb(colours[0]) * 0.7
    else:
        heat = noise(seed + 3, 10, 8) * np.clip(abs((Y - (TOP + LOW) / 2) / (LOW - TOP) * 2) ** 2 * 1.6 - 0.35, -0.35, 1)  # dark where the words are
        for wide, colour in zip((2.6, 1.7, 0.9), cracks):
            c[edge < wide * (0.35 + heat)] = rgb(colour)
    return c


def ends(shape, seed):
    """Where the body is: how far it reaches to the left on each line (the right is its mirror)."""
    y = np.arange(HIGH)
    half = (y - (TOP + LOW - 1) / 2) / ((LOW - TOP) / 2)
    rough = nd.gaussian_filter1d(np.random.default_rng(seed).random(HIGH), 0.7)
    if shape == "tail":
        return 20 + 14 * (1 - abs(half))
    if shape == "point":
        return 20 + 14 * abs(half) ** 1.4
    if shape == "broken":
        return 24 + np.repeat(np.random.default_rng(seed).integers(-6, 6, HIGH // 3 + 1), 3)[:HIGH] * 0.8 + rough * 5
    if shape == "slab":
        return 24 + 7 * np.clip(abs(half) * 3 - 2, 0, 1) + rough * 3
    return np.full(HIGH, 26.0)


def body(paint, shape, seed, trim, ragged=0.0, thick=3):
    left = ends(shape, seed)
    mask = (Y >= TOP) & (Y < LOW) & (X >= left[:, None]) & (X <= WIDE - 1 - left[:, None])
    if ragged:
        mask &= Y < LOW - (noise(seed + 9, 1.6, 40)[TOP] ** 2 * ragged)[None, :]
    out = np.zeros((HIGH, WIDE, 4))
    out[..., :3] = paint
    deep = nd.distance_transform_cdt(mask, "taxicab")
    if trim:
        light, middle, dark = (rgb(h) for h in trim)
        up = np.zeros_like(mask)
        up[thick:] = mask[thick:] & ~mask[:-thick]
        ring = mask & (deep >= 2) & (deep < 2 + thick)
        out[ring, :3] = middle
        out[mask & (deep == 2), :3] = np.where(up[mask & (deep == 2)][:, None], light, middle)
        out[mask & (deep == 1 + thick), :3] = dark
        glint = ring & (deep == 2) & ((X - END) % 16 < 5) & (Y < (TOP + LOW) / 2)
        out[glint, :3] = np.minimum(255, light * 1.18)
        out[mask & (deep == 1), :3] = dark * 0.6
        out[mask & (deep == 2 + thick), :3] *= 0.55
        out[mask & (deep == 3 + thick), :3] *= 0.8
    else:
        out[mask & (deep == 1), :3] *= 0.45
        out[mask & (deep == 2) & (Y < TOP + 4), :3] = np.minimum(255, out[mask & (deep == 2) & (Y < TOP + 4), :3] * 1.35)
        out[mask & (deep == 2) & (Y > LOW - 5), :3] *= 0.7
    out[mask, 3] = 255
    around = nd.binary_dilation(mask) & ~mask
    out[around] = [10, 9, 12, 255]
    return out


def cap(out, seed, colours, most=9.0, up=2):
    """Snow or moss that lies on the upper edge and hangs over it."""
    solid = out[..., 3] > 0
    first = np.where(solid.any(0), solid.argmax(0), HIGH)
    hang = (noise(seed, 2.2, 40)[TOP] ** 1.6) * most + 1.5
    lift = noise(seed + 1, 3, 40)[TOP] * up
    on = (Y >= first[None, :] - lift[None, :]) & (Y < (first + hang)[None, :]) & (first < HIGH)[None, :]
    light, middle, dark = (rgb(h) for h in colours)
    into = (Y - first[None, :] + lift[None, :]) / (hang + lift)[None, :]
    c = np.where((into < 0.45)[..., None], light, np.where((into < 0.8)[..., None], middle, dark))
    out[on, :3] = c[on]
    out[on, 3] = 255
    edge = nd.binary_dilation(on) & ~on & (Y > first[None, :])
    out[edge, :3] *= 0.5
    rim = nd.binary_dilation(on) & ~on & (out[..., 3] == 0)
    out[rim] = [10, 9, 12, 255]
    return out


def big(out):
    return Image.fromarray(out.clip(0, 255).astype("uint8"), "RGBA").resize((WIDE * 2, HIGH * 2), Image.NEAREST)


def prop(name, high, tint=None, cell=None, dark=1.0):
    where, file = name.split(":")
    p = Image.open(os.path.join(HERE, PROPS[where], file + ".png")).convert("RGBA")
    if cell:
        p = p.crop((0, 0, p.width // cell, p.height))
    p = p.crop(p.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())
    p = p.resize((round(p.width * high / p.height), high), Image.LANCZOS)
    if tint or dark != 1.0:
        a = np.asarray(p).astype(float)
        a[..., :3] = np.clip(a[..., :3] * (np.array(tint or (1, 1, 1)) * dark), 0, 255)
        p = Image.fromarray(a.astype("uint8"), "RGBA")
    return p


def deck(img, p, x, y, both=True):
    """Puts a prop with its foot at x, y (in pixels) on the left end, and its mirror on the right."""
    img.alpha_composite(p, (max(0, round(x - p.width / 2)), max(0, round(y - p.height))))
    if both:
        q = p.transpose(Image.FLIP_LEFT_RIGHT)
        img.alpha_composite(q, (min(img.width - q.width, round(img.width - x - q.width / 2)), max(0, round(y - q.height))))


GOLD, BRONZE = ("f3d58a", "c08f3c", "6d4519"), ("d9a066", "9a6233", "4c2c17")
STEEL, BONE = ("c6cdd6", "7f8a98", "3b434f"), ("e6dcc3", "a89877", "57492f")
IRON = ("8d8f98", "555761", "26272e")
FOOT = LOW * 2


def greenfield():
    img = big(body(wood(3, ["3f2614", "55341b", "6a4423", "7d532c", "8f6336"]), "broken", 5, None))
    deck(img, prop("g:ferns", 84), 46, FOOT + 14)
    deck(img, prop("g:blooms_0", 56), 82, FOOT + 16)
    return img


def fields():
    img = big(body(cloth(11, ["6b3f0d", "85530f", "a06a16", "b98022", "cf9a38"]), "tail", 1, ("fff0bd", "e2b95a", "7a4c12")))
    deck(img, prop("g:wheat_clump", 134), 58, FOOT + 16)
    return img


def ironridge():
    img = big(cap(body(stone(21, ["2f3946", "3f4b5a", "4f5d6e", "5f6e80"]), "slab", 2, None), 23, ("f4faff", "cfe2f3", "93b1cc"), 11, 3))
    deck(img, prop("k:crystals", 124, (0.62, 0.86, 1.12)), 50, FOOT + 12)
    deck(img, prop("k:snow_rocks", 50), 84, FOOT + 16)
    return img


def shadowfen():
    img = big(cap(body(wood(31, ["161d19", "1f2a23", "29382d", "334637"]), "broken", 8, None), 33, ("8fae4a", "5f7f33", "33501f"), 8, 2))
    deck(img, prop("g:reeds", 132, (0.8, 0.95, 0.8)), 40, FOOT + 14)
    deck(img, prop("k:swamp_flower", 74, (0.75, 0.9, 0.85)), 78, FOOT + 16)
    return img


def scorchlands():
    img = big(body(stone(41, ["17110f", "211815", "2c1f1a", "372620"], ("7a1c08", "e2560f", "ffc04a"), 22), "slab", 4, None))
    deck(img, prop("k:ash_root", 124), 54, FOOT + 14)
    return img


def crownlands():
    img = big(body(cloth(51, ["20122e", "2d1940", "3c2354", "4c2f69", "5d3d7d"]), "tail", 6, BONE, 9.0))
    deck(img, prop("g:bones", 62), 56, FOOT + 14)
    return img


def valedorn():
    img = big(body(cloth(61, ["4d0a10", "680d14", "82131a", "9c1a20", "b52528"]), "tail", 7, GOLD, thick=4))
    deck(img, prop("k:royal_banner", 176, cell=8), 52, FOOT + 24)
    return img


def laurel():
    """Only the golden leaves of the level-up ribbon."""
    a = np.asarray(Image.open(os.path.join(HERE, "assets/codex/kit/ui/level_up_banner.png")).convert("RGBA").crop((0, 0, 145, 146))).astype(int).copy()
    leaf = (a[..., 0] <= a[..., 1] * 2.1) & (a[..., 3] > 40)
    leaf[100:] = False
    lab, n = nd.label(leaf)
    leaf = lab == 1 + np.argmax(nd.sum(leaf, lab, range(1, n + 1)))
    leaf[:, 142:] = False
    a[~leaf] = 0
    img = Image.fromarray(a.astype("uint8"), "RGBA")
    return img.crop(img.getbbox())


def achievement():
    night = np.zeros((HIGH, WIDE, 3))
    night[:] = ramp(0.75 - (Y - TOP) / (LOW - TOP) * 0.7 + (noise(71, 5, 2) - 0.5) * 0.25, ["0b1026", "101838", "16214a", "1d2c5e"])
    dice = np.random.default_rng(5)
    for a, b in zip(dice.integers(0, MID, 22), dice.integers(TOP + 7, LOW - 7, 22)):
        night[b, END + a] = rgb("7488c4")
    front = big(body(night, "point", 9, GOLD, thick=4))
    img = Image.new("RGBA", front.size)
    deck(img, laurel(), 108, LOW * 2 - 42)  # the leaves grow from behind it
    img.alpha_composite(front)
    return img


def level():
    img = big(body(cloth(81, ["0b2f3a", "10404b", "165259", "1d6467"]), "point", 7, GOLD, thick=4))
    star = Image.open(os.path.join(HERE, "assets/codex/kit/icons/exp.png")).convert("RGBA")
    star = star.crop(star.getbbox())
    star = star.resize((round(star.width * 104 / star.height), 104), Image.LANCZOS)
    deck(img, star, 60, TOP + LOW + 52)
    return img


def scroll(seal):
    paper = Image.open(os.path.join(HERE, "assets/codex/ui/map_background.png")).convert("RGB").crop((70, 110, 330, 250)).resize((MID, LOW - TOP), Image.LANCZOS)
    p = np.asarray(paper).astype(float)
    p = (p + p[:, ::-1]) / 2  # so that it repeats
    c = np.zeros((HIGH, WIDE, 3))
    c[TOP:LOW] = p[:, (np.arange(WIDE) - END) % MID] // 9 * 9 * np.array([1.0, 0.95, 0.84])
    out = body(c, "flat", 1, None)
    for x0 in (14, WIDE - 14 - 16):  # the rolled ends
        for i in range(16):
            v = np.sin((i + 0.5) / 16 * np.pi)
            tone = rgb("e8d3a2") * (0.42 + 0.58 * v)
            out[TOP - 5:LOW + 5, x0 + i, :3] = tone // 12 * 12
            out[TOP - 5:LOW + 5, x0 + i, 3] = 255
        out[TOP - 5:LOW + 5, [x0, x0 + 15], :3] = 14
        out[[TOP - 6, LOW + 5], x0:x0 + 16] = [14, 12, 12, 255]
        for y0, h in ((TOP - 12, 6), (LOW + 6, 6)):  # and the knobs of the staff they are rolled on
            out[y0:y0 + h, x0 + 4:x0 + 12, :3] = rgb("7a4a22")
            out[y0:y0 + h, x0 + 5:x0 + 7, :3] = rgb("b07a42")
            out[y0:y0 + h, x0 + 4:x0 + 12, 3] = 255
            ring = np.zeros((HIGH, WIDE), bool)
            ring[y0:y0 + h, x0 + 4:x0 + 12] = True
            out[nd.binary_dilation(ring) & (out[..., 3] == 0)] = [14, 12, 12, 255]
    img = big(out)
    if seal:
        s = Image.open(os.path.join(HERE, "assets/codex/kit/ui/quest_done_banner.png")).convert("RGBA").crop((36, 26, 168, 192))
        a = np.asarray(s).astype(int).copy()
        yy, xx = np.mgrid[:s.height, :s.width]
        away = np.hypot(xx - 67, yy - 61) > 58
        a[away & (yy < 112)] = 0
        a[(yy >= 112) & ((xx < 12) | (xx > 96))] = 0
        s = Image.fromarray(a.astype("uint8"), "RGBA")
        s = s.crop(s.getbbox())
        s = s.resize((round(s.width * 0.86), round(s.height * 0.86)), Image.LANCZOS)
        deck(img, s, 78, FOOT + 34, False)
    return img


def alarm():
    img = big(body(ramp(0.7 - (Y - TOP) / (LOW - TOP) * 0.5 + (noise(91, 3, 2) - 0.5) * 0.6, ["1a0c0c", "3a0d0c", "5c110e", "7c1812"]), "point", 3, IRON, thick=4))
    deck(img, prop("k:orc_banner", 172, cell=8), 54, FOOT + 24)
    return img


STYLES = {"greenfield": greenfield, "fields": fields, "ironridge": ironridge, "shadowfen": shadowfen, "scorchlands": scorchlands, "crownlands": crownlands, "valedorn": valedorn,
          "achievement": achievement, "level": level, "quest": lambda: scroll(False), "done": lambda: scroll(True), "alarm": alarm}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    made = {}
    for name, make in STYLES.items():
        made[name] = make()
        made[name].save(os.path.join(OUT, name + ".png"), optimize=True)
    if len(sys.argv) > 1:
        sheet = Image.new("RGBA", (WIDE * 4 + 30, (HIGH * 2 + 10) * 6), (66, 92, 58, 255))
        for i, img in enumerate(made.values()):
            sheet.alpha_composite(img, ((WIDE * 2 + 30) * (i % 2), (HIGH * 2 + 10) * (i // 2)))
        sheet.save(sys.argv[1])
    print(len(made), sum(os.path.getsize(os.path.join(OUT, n + ".png")) for n in made) // 1024, "KB")
