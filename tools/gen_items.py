import os
"""Item icons (32x32) drawn in code: python3 tools/gen_items.py
Painted art in assets/codex/icons/ replaces these in the game when present."""
import json, math, os

from gen_art import OUTLINE, Layer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui", "icons", "item")

IRON = [(70, 74, 86), (128, 134, 146), (190, 196, 206)]
STEEL = [(96, 110, 134), (164, 178, 200), (236, 242, 252)]
GOLD = [(138, 104, 58), (197, 163, 106), (246, 226, 182)]
WOOD = [(70, 44, 26), (104, 70, 40), (148, 112, 76)]
LEATHER = [(80, 52, 30), (122, 82, 50), (168, 126, 82)]
BARK = [(44, 54, 32), (76, 94, 56), (120, 140, 84)]
HIDE = [(86, 56, 34), (132, 92, 58), (182, 142, 96)]
RED = [(110, 30, 30), (168, 48, 42), (226, 108, 92)]
BLUE = [(30, 56, 120), (58, 104, 190), (140, 190, 240)]
GREEN = [(36, 90, 46), (70, 140, 70), (150, 206, 120)]
VIOLET = [(62, 40, 110), (112, 80, 176), (196, 170, 240)]
BONE = [(150, 138, 112), (206, 196, 170), (244, 238, 220)]
GREY = [(52, 54, 60), (92, 96, 104), (140, 144, 152)]


def line(L, x0, y0, x1, y1, c, w=2):
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(n + 1):
        x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
        for dx in range(w):
            for dy in range(w):
                L.put(x + dx - w // 2, y + dy - w // 2, c)


def shape(L, pts, ramp):
    """A polygon shaded from the upper left."""
    L.fill(L.mask_poly(pts), lambda x, y: ramp[2 if x + y < 24 else 1 if x + y < 38 else 0])


def ball(L, cx, cy, rx, ry, ramp):
    def f(x, y):
        v = (x - cx) / rx + (y - cy) / ry
        return ramp[2 if v < -0.6 else 1 if v < 0.6 else 0]
    L.fill(L.mask_ellipse(cx, cy, rx, ry), f)


def sword(L, m, guard):
    line(L, 11, 21, 25, 7, m[1], 3)
    line(L, 11, 20, 24, 7, m[2], 1)
    line(L, 8, 17, 15, 24, guard[1], 2)
    line(L, 6, 26, 10, 22, LEATHER[1], 3)
    ball(L, 5.5, 26.5, 2, 2, guard)


def bow(L, m, tip):
    for i in range(41):
        a = -1.25 + i / 40 * 2.5
        x, y = 8 + math.cos(a) * 15, 16 + math.sin(a) * 14
        L.put(x, y, m[1])
        L.put(x - 1, y, m[2])
        L.put(x + 1, y, m[0])
    line(L, 13, 3, 13, 29, (220, 214, 200), 1)
    for y in (3, 4, 28, 29):
        L.put(13, y, tip[2])
        L.put(12, y, tip[1])


def staff(L, gem, shaft):
    line(L, 7, 28, 20, 11, shaft[1], 2)
    ball(L, 22.5, 8.5, 5, 5, gem)
    L.put(20, 6, (255, 255, 255))
    line(L, 18, 9, 20, 4, shaft[2], 1)
    line(L, 23, 14, 27, 11, shaft[2], 1)


def daggers(L, m, guard):
    for x0, x1, s in ((8, 24, 1), (24, 8, -1)):
        line(L, x0 + s * 4, 20, x1, 6, m[1], 3)
        line(L, x0 + s * 4, 19, x1, 6, m[2], 1)
        line(L, x0 + s * 1, 19, x0 + s * 8, 25, guard[1], 2)
        line(L, x0, 27, x0 + s * 3, 23, LEATHER[1], 2)


def hammer(L, m, gem):
    line(L, 8, 28, 19, 13, WOOD[1], 3)
    shape(L, [(13, 8), (19, 3), (29, 13), (23, 19)], m)
    ball(L, 21, 11, 2, 2, gem)


def helmet(L, m, kind):
    ball(L, 16, 16, 10, 11, m)
    L.a[20:, :] = 0
    shape(L, [(6, 17), (10, 17), (11, 25), (7, 23)], m)
    shape(L, [(22, 17), (26, 17), (25, 23), (21, 25)], m)
    line(L, 6, 18, 26, 18, m[2], 1)
    if kind == "iron":
        line(L, 16, 6, 16, 25, m[2], 2)
    if kind == "guardian":
        for s in (-1, 1):
            line(L, 16 + s * 9, 12, 16 + s * 13, 4, GOLD[1], 2)
            line(L, 16 + s * 12, 7, 16 + s * 9, 3, GOLD[2], 1)
        ball(L, 16, 11, 2, 2, GREEN)


def armor(L, m, kind):
    shape(L, [(9, 6), (13, 5), (16, 8), (19, 5), (23, 6), (29, 12), (25, 16), (23, 14), (24, 27), (8, 27), (9, 14), (7, 16), (3, 12)], m)
    if kind == "leather":
        for y in range(12, 27, 4):
            line(L, 10, y, 22, y, m[0], 1)
    elif kind == "iron":
        for y in range(16, 27):
            for x in range(10, 23):
                if (x + y) % 2 == 0:
                    L.put(x, y, m[0])
        line(L, 16, 9, 16, 15, m[2], 1)
    else:
        line(L, 16, 9, 16, 26, GOLD[1], 2)
        ball(L, 16, 15, 3, 3, GREEN)
    line(L, 8, 23, 24, 23, GOLD[1] if kind != "leather" else m[0], 2)


def boots(L, m, kind):
    for ox in (0, 13):
        shape(L, [(4 + ox, 7), (11 + ox, 7), (11 + ox, 20), (16 + ox, 23), (16 + ox, 27), (4 + ox, 27)], m)
        line(L, 4 + ox, 9, 11 + ox, 9, BONE[1] if kind == "hide" else m[2], 2)
        line(L, 4 + ox, 27, 15 + ox, 27, m[0], 1)
        if kind == "iron":
            line(L, 5 + ox, 15, 10 + ox, 15, m[2], 1)


def flask(L, ramp, big=False):
    r = 9 if big else 7
    ball(L, 16, 27 - r, r, r, ramp)
    shape(L, [(13, 6), (19, 6), (19, 27 - 2 * r + 2), (13, 27 - 2 * r + 2)], IRON)
    line(L, 12, 6, 20, 6, WOOD[2], 3)
    line(L, 16 - r + 3, 25 - r, 16 - r + 3, 27 - r, (250, 240, 240), 1)


def draw(L, id):
    if id.endswith("_sword") or id == "knight_blade":
        m, g = {"iron_sword": (IRON, IRON), "steel_sword": (STEEL, IRON), "knight_blade": (STEEL, GOLD)}[id]
        sword(L, m, g)
        if id == "knight_blade":
            ball(L, 11.5, 20.5, 2, 2, RED)
    elif id.endswith("_bow"):
        m, t = {"ash_bow": (WOOD, BONE), "hunter_bow": (LEATHER, IRON), "warden_bow": (BARK, GOLD)}[id]
        bow(L, m, t)
    elif id.endswith("_staff"):
        g, sh = {"oak_staff": (BLUE, WOOD), "rune_staff": (VIOLET, LEATHER), "star_staff": (STEEL, IRON)}[id]
        staff(L, g, sh)
    elif id in ("iron_daggers", "shadow_daggers", "night_fangs"):
        m, g = {"iron_daggers": (IRON, IRON), "shadow_daggers": (GREY, IRON), "night_fangs": (VIOLET, GOLD)}[id]
        daggers(L, m, g)
    elif id in ("iron_mace", "temple_hammer", "dawn_hammer"):
        m, g = {"iron_mace": (IRON, IRON), "temple_hammer": (STEEL, GOLD), "dawn_hammer": (GOLD, BONE)}[id]
        hammer(L, m, g)
    elif id in ("leather_cap", "iron_helm", "guardian_helm"):
        kind = id.split("_")[0]
        helmet(L, {"leather": HIDE, "iron": IRON, "guardian": BARK}[kind], kind)
    elif id in ("padded_vest", "iron_mail", "guardian_armor"):
        kind = {"padded_vest": "leather", "iron_mail": "iron", "guardian_armor": "guardian"}[id]
        armor(L, {"leather": HIDE, "iron": IRON, "guardian": BARK}[kind], kind)
    elif id in ("worn_boots", "hide_boots", "iron_greaves"):
        kind = {"worn_boots": "leather", "hide_boots": "hide", "iron_greaves": "iron"}[id]
        boots(L, {"leather": LEATHER, "hide": HIDE, "iron": IRON}[kind], kind)
    elif id in ("minor_health_potion", "health_potion", "mana_potion"):
        flask(L, BLUE if id == "mana_potion" else RED, id == "health_potion")
    elif id == "bread":
        ball(L, 16, 18, 12, 8, [(130, 84, 40), (184, 130, 66), (232, 190, 118)])
        for x in (11, 16, 21):
            line(L, x - 2, 14, x + 1, 18, (130, 84, 40), 1)
    elif id == "wood":
        for y in (12, 21):
            shape(L, [(4, y - 4), (24, y - 4), (24, y + 4), (4, y + 4)], WOOD)
            ball(L, 25, y, 4, 4, BONE)
            L.put(25, y, WOOD[0])
    elif id == "medicinal_herb":
        line(L, 16, 28, 16, 14, GREEN[0], 2)
        for cx, cy in ((10, 13), (22, 12), (16, 7), (11, 21), (21, 20)):
            ball(L, cx, cy, 5, 3.5, GREEN)
    elif id.endswith("_ore"):
        shape(L, [(4, 22), (8, 11), (17, 6), (27, 13), (28, 24), (18, 28), (8, 27)], GREY)
        vein = [(198, 110, 60), (240, 164, 104)] if id == "copper_ore" else [(150, 164, 190), (228, 236, 250)]
        for x, y in ((11, 15), (17, 12), (22, 18), (14, 22), (19, 23)):
            line(L, x, y, x + 3, y - 2, vein[0], 2)
            L.put(x + 1, y - 2, vein[1])
    elif id == "slime_gel":
        ball(L, 16, 20, 11, 8, GREEN)
        ball(L, 13, 10, 4, 4, GREEN)
        L.put(11, 17, (235, 255, 225))
    elif id in ("boar_hide", "wolf_pelt"):
        m = HIDE if id == "boar_hide" else GREY
        shape(L, [(6, 6), (12, 9), (20, 9), (26, 6), (24, 14), (29, 24), (22, 23), (16, 28), (10, 23), (3, 24), (8, 14)], m)
        for x in range(9, 24, 3):
            line(L, x, 13, x, 20, m[0], 1)
    elif id == "goblin_coin":
        ball(L, 16, 16, 10, 10, [(110, 84, 36), (170, 134, 58), (222, 190, 100)])
        line(L, 13, 11, 16, 21, (90, 66, 28), 2)
        line(L, 19, 11, 16, 21, (90, 66, 28), 2)
    elif id == "iron_scrap":
        shape(L, [(4, 24), (12, 12), (16, 22)], IRON)
        shape(L, [(12, 27), (22, 9), (26, 26)], GREY)
        line(L, 6, 27, 27, 21, (140, 76, 46), 2)
    elif id == "guardian_fragment":
        shape(L, [(10, 4), (22, 8), (25, 22), (15, 29), (7, 18)], BARK)
        line(L, 16, 10, 13, 22, (132, 226, 140), 2)
        line(L, 12, 14, 20, 18, (132, 226, 140), 1)
    elif id == "ancient_beast_fang":
        shape(L, [(8, 5), (20, 7), (26, 15), (27, 29), (19, 18), (9, 13)], BONE)
        line(L, 8, 9, 17, 6, LEATHER[0], 3)
    elif id == "ashwood_grip":
        line(L, 8, 25, 24, 7, WOOD[1], 6)
        for k in range(4):
            line(L, 10 + k * 3, 19 - k * 3, 14 + k * 3, 23 - k * 3, LEATHER[0], 1)
    elif id == "tusk_charm":
        line(L, 6, 4, 16, 14, RED[1], 1)
        line(L, 26, 4, 16, 14, RED[1], 1)
        shape(L, [(13, 13), (20, 14), (22, 22), (16, 29), (17, 22)], BONE)
    elif id == "beast_eye_ring":
        ball(L, 16, 19, 10, 9, GOLD)
        hole = L.mask_ellipse(16, 19, 6, 5.5)
        L.a[hole] = 0
        ball(L, 16, 10, 5, 4.5, [(150, 80, 20), (226, 140, 40), (255, 210, 110)])
        line(L, 16, 8, 16, 12, (20, 10, 6), 1)
    else:
        raise SystemExit("no drawing for " + id)


def main():
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(ROOT, "data", "items", "items.json")) as f:
        items = json.load(f)["items"]
    for id in items:
        L = Layer(32, 32)
        draw(L, id)
        L.outline(OUTLINE)
        L.image().save(os.path.join(OUT, id + ".png"))
    print(len(items), "item icons")



# --- class medallions, shown until painted emblems are imported ----------------
def emblems():
    from PIL import Image, ImageDraw
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "assets", "ui", "emblem")
    os.makedirs(out, exist_ok=True)
    classes = {"warrior": ("iron_sword", (110, 48, 44)), "archer": ("ash_bow", (44, 76, 56)), "mage": ("oak_staff", (52, 58, 108)),
               "assassin": ("iron_daggers", (62, 48, 78)), "paladin": ("iron_mace", (132, 104, 52))}
    for cls, (item, colour) in classes.items():
        img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.ellipse([0, 0, 47, 47], fill=(20, 18, 24, 255))
        d.ellipse([2, 2, 45, 45], fill=(197, 163, 106, 255))
        d.ellipse([5, 5, 42, 42], fill=(70, 58, 44, 255))
        d.ellipse([6, 6, 41, 41], fill=colour + (255,))
        d.arc([9, 9, 38, 38], 150, 300, fill=tuple(min(255, c + 45) for c in colour) + (255,), width=2)
        icon = Image.open(os.path.join(root, "assets", "ui", "icons", "item", item + ".png")).convert("RGBA")
        icon = icon.crop(icon.getbbox())
        k = 34 / max(icon.size)
        icon = icon.resize((max(1, round(icon.width * k)), max(1, round(icon.height * k))), Image.NEAREST)
        img.alpha_composite(icon, ((48 - icon.width) // 2, (48 - icon.height) // 2))
        img.save(os.path.join(out, cls + ".png"))


if __name__ == "__main__":
    main()
    emblems()
