"""Which part of a painted citizen is hair, skin, coat, skirt and so on, so that everyone
can have clothes of their own colours. Used by tools/pack_people.py.

Each part is found by its colour and height in the figure: hue 0-360, saturation and
brightness 0-100, height 0 (top of the head) to 1 (feet).
"""
import numpy as np
from PIL import Image

ANY = (0, 360)
SKIN = [((5, 35), (28, 70), (66, 101), (0, 1))]
ZONES = {
    "city_man": {"hair": [((14, 36), (40, 101), (18, 62), (0, .135))], "vest": [((20.5, 40), (45, 101), (15, 57), (.15, .53))],
                 "shirt": [(ANY, (0, 16), (30, 101), (.12, .37))], "legs": [(ANY, (0, 26), (12, 42), (.47, .95))], "skin": SKIN},
    "old_city_man": {"coat": [((21, 40), (52, 101), (17, 80), (.12, .76))], "cap": [((15, 60), (15, 80), (12, 62), (0, .115))],
                     "patch": [((190, 225), (12, 101), (28, 101), (.2, .75))], "legs": [((0, 360), (10, 45), (12, 36), (.68, .95))]},
    "city_woman": {"scarf": [((190, 235), (30, 101), (14, 101), (0, .4))], "top": [((26, 42), (74, 101), (40, 101), (.18, .42))],
                   "skirt": [((0, 40), (50, 101), (16, 52), (.44, .93))], "apron": [((20, 60), (0, 24), (50, 101), (.36, .82))], "skin": SKIN},
    "market_woman": {"scarf": [((26, 52), (58, 101), (45, 101), (0, .47))], "top": [((90, 170), (28, 101), (12, 101), (.25, .9))],
                     "apron": [((0, 360), (0, 32), (36, 101), (.4, .82)), ((335, 360), (30, 70), (35, 80), (.42, .82))], "knot": [((345, 360), (70, 101), (35, 101), (.25, .42)), ((0, 10), (70, 101), (35, 101), (.25, .42))], "skin": [((0, 32), (30, 62), (68, 101), (0, 1))]},
    "noble_man": {"coat": [((200, 250), (22, 101), (12, 60), (0, .85))], "trim": [((24, 46), (62, 101), (48, 101), (.13, .85))],
                  "legs": [((8, 30), (30, 80), (15, 50), (.72, 1))], "skin": SKIN},
    "noble_woman": {"coat": [((322, 360), (58, 101), (12, 101), (.15, 1)), ((0, 4), (70, 101), (12, 101), (.2, 1))], "trim": [((26, 50), (60, 101), (50, 101), (.15, 1))],
                    "hair": [((0, 34), (25, 75), (13, 46), (0, .45)), ((340, 360), (20, 55), (13, 40), (0, .4))], "skin": SKIN},
    "potion_seller": {"hair": [((0, 24), (66, 101), (30, 101), (0, .16))], "vest": [((60, 160), (12, 101), (14, 70), (.2, .72))],
                      "shirt": [((25, 65), (0, 34), (52, 101), (.17, .47))], "legs": [((18, 60), (20, 80), (12, 45), (.5, .85))]},
    "trader": {"coat": [((26, 46), (68, 101), (28, 101), (.13, .8))], "cap": [((50, 170), (5, 60), (12, 50), (0, .15))], "scarf": [((30, 60), (25, 67), (25, 70), (.12, .32))], "legs": [((200, 330), (5, 50), (12, 45), (.6, .97))]},
    "guild_master": {"coat": [((0, 34), (24, 80), (13, 55), (.17, .88))], "hair": [(ANY, (0, 18), (38, 101), (0, .15))], "fur": [((20, 60), (5, 30), (25, 70), (.13, .28))]},
    "tavern_keeper": {"top": [((335, 360), (55, 101), (18, 101), (.2, .5)), ((0, 8), (55, 101), (18, 101), (.2, .5))], "skirt": [((45, 110), (25, 101), (12, 55), (.42, .97))],
                      "apron": [((0, 32), (24, 66), (17, 50), (.45, .96))], "scarf": [((25, 60), (5, 40), (62, 101), (0, .13))], "shirt": [((25, 60), (5, 45), (62, 101), (.18, .46))]},
    "robe_maker": {"coat": [((0, 45), (10, 55), (12, 45), (.12, .8))], "vest": [((200, 224), (20, 101), (15, 70), (.13, .48))], "legs": [((225, 270), (15, 101), (12, 50), (.4, .97))]},
    "jeweller": {"coat": [((315, 360), (32, 101), (12, 75), (.12, 1))], "trim": [((22, 50), (50, 101), (38, 101), (.13, 1))], "hair": [(ANY, (0, 16), (45, 101), (0, .17))]},
    "advisor": {"coat": [(ANY, (0, 15), (9, 33), (.14, .9))], "trim": [((200, 245), (22, 101), (12, 101), (.03, .95))]},
    "spellbook_keeper": {"coat": [((192, 222), (34, 101), (14, 75), (0, 1))], "skirt": [((222, 260), (10, 50), (15, 60), (.3, 1))]},
    "master_smith": {"shirt": [((22, 42), (55, 101), (22, 70), (.08, .36))], "vest": [((0, 35), (18, 60), (12, 36), (.15, .82))], "legs": [((40, 200), (0, 30), (10, 40), (.6, .92))]},
}


def _in(v, lo_hi):
    return (v >= lo_hi[0]) & (v < lo_hi[1])


def mark(look, frame, foot, tall):
    """For one picture: 0 where nothing changes, else the number of the part, from 1."""
    a = np.array(frame.convert("RGBA"))
    hsv = np.array(Image.fromarray(a[..., :3]).convert("HSV")).astype(np.float32)
    h, s, v = hsv[..., 0] * 360 / 256, hsv[..., 1] * 100 / 255, hsv[..., 2] * 100 / 255
    down = 1 - (foot - np.arange(a.shape[0])[:, None]) / tall
    out = np.zeros(a.shape[:2], np.uint8)
    solid = a[..., 3] > 60
    for n, rules in enumerate(ZONES[look].values(), 1):
        for hh, ss, vv, yy in rules:
            out[(out == 0) & solid & _in(h, hh) & _in(s, ss) & _in(v, vv) & _in(down, yy)] = n
    # single specks go with what is around them
    pad = np.pad(out, 1)
    around = np.stack([pad[1 + dy:pad.shape[0] - 1 + dy, 1 + dx:pad.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
    votes = np.stack([(around == n).sum(0) for n in range(len(ZONES[look]) + 1)])
    best = votes.argmax(0)
    swap = solid & (votes.max(0) >= 6)
    return np.where(swap, best, out).astype(np.uint8)


def light(rgb):
    return rgb[..., 0] * 0.3 + rgb[..., 1] * 0.59 + rgb[..., 2] * 0.11


def dye(rgb, part, means, colours):
    """The same sum as scripts/world/folk.gdshader: a new colour, the old light and shade."""
    out = rgb.astype(np.float32) / 255
    lum = light(out)
    for n, c in colours.items():
        m = part == n
        c = np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
        k = (lum[m] / means[n - 1])[:, None]
        out[m] = np.where(k < 1, c * k, c + (1 - c) * np.clip((k - 1) * 0.35, 0, 1))
    return (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)
