"""The kingdom's monsters as the owner picked them, every animation each one gets and what PixelLab
takes for it: docs/KINGDOM_MONSTERS.md and docs/samples/kingdom_monsters_chosen.png.

    python3 tools/kingdom_moves.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import kingdom_list as K
from kingdom_monsters import LANDS as SHEETS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "hero_source/kingdom_monsters")
PICKS = {1: "B", 2: "A", 3: "A", 4: "B", 5: "B", 6: "A", 7: "A", 8: "B", 9: "B", 10: "B", 11: "B", 12: "B", 13: "A", 14: "A", 15: "B", 16: "A", 17: "A", 18: "A", 19: "A", 20: "A", 21: "B",
         22: "B", 23: "A", 24: "A", 25: "B", 26: "A", 27: "B", 28: "A", 29: "B", 30: "B", 31: "B", 32: "B", 33: "B", 34: "B"}
# What has to change in the drawing first, and the credits for it with tries.
FIX = {13: ("the cut-off axe drawn whole", 3), 27: ("the cut-off wings and trident drawn whole, much more fire on the wings", 5),
       34: ("a glowing halo behind the back, a burning cape, a glowing sword, finer details", 8), 31: ("turned round to face right", 0)}
# Pictures in each animation: standing, walking, each attack, dying, and a boss's entrance.
FRAMES = {"elite": (8, 8, 16, 20, 0), "boss": (8, 8, 16, 32, 16)}
FEW = (8, 8, 12, 16, 0)
# PixelLab's price by the longest side of the picture, asked on 25 December 2026.
PRICE = {176: {8: 1, 12: 1, 16: 1, 20: 2, 32: 2}, 208: {8: 1, 12: 1, 16: 2, 20: 2, 32: 3}, 224: {8: 1, 12: 2, 16: 2, 20: 2, 32: 4}, 256: {8: 1, 12: 2, 16: 2, 20: 3, 32: 5}}
ROOM = 1.3  # a swing needs more room than standing still
TRIES, MOST = 1.35, 1.7  # some animations have to be made again


def monsters():
    n = 0
    for (_, land, *_, foes), (_, _, _, _, cards) in zip(K.LANDS, SHEETS):
        for (name, a, b, kind, _), card in zip(foes, cards):
            n += 1
            yield n, land, name, kind, card[0], PICKS[n]


def picture(file, pick):
    final = os.path.join(ART, file + "_final.png")  # changed after the owner picked it
    im = Image.open(final if os.path.exists(final) else os.path.join(ART, "%s_%s.png" % (file, pick or "A"))).convert("RGBA")
    return im.crop(im.getbbox())


def clips(name, kind, file, pick):
    """[(what, pictures, credits)]"""
    side = min(256, max(picture(file, pick).size) * ROOM)
    price = PRICE[next(s for s in PRICE if side <= s)]
    stand, walk, hit, die, enter = FRAMES.get(kind, FEW)
    out = [("Stands", stand), ("Flies" if name == "Cursed Crow" else "Floats" if name == "The Swamp Wraith" else "Walks", walk)]
    out += [("Roars when the fight begins", enter)] if enter else []
    out += [(m, hit) for m, _ in K.ATTACKS[name] if m[0] != "*"] + [("Dies", die)]
    return [(m, f, price[f]) for m, f in out]


def costs():
    """{land: [normal monsters, mini-boss, boss]}, about, with redone animations and changed drawings"""
    out = {}
    for n, land, name, kind, file, pick in monsters():
        i = {"elite": 1, "boss": 2}.get(kind, 0)
        out.setdefault(land, [0, 0, 0])[i] += round(sum(x[2] for x in clips(name, kind, file, pick)) * TRIES) + FIX.get(n, ("", 0))[1]
    return out


def main():
    lands, total, count = {}, 0, 0
    for n, land, name, kind, file, pick in monsters():
        c = clips(name, kind, file, pick)
        cost = sum(x[2] for x in c)
        total, count = total + cost, count + len(c)
        lands.setdefault(land, []).append((n, name, kind, pick, c, cost))
    fix, fx = sum(f[1] for f in FIX.values()), 2 * len(K.FX)
    about = lambda v: round(v * TRIES)
    most = lambda v: round(v * MOST)
    o = ["# The kingdom's monsters: chosen designs, animations and cost", "", "Written by `tools/kingdom_moves.py`. The chosen designs together: `docs/samples/kingdom_monsters_chosen.png`. The 41 effects are drawn (`docs/samples/kingdom_effects.gif`, frames in `hero_source/kingdom_effects/`). All animations are drawn too and in the game (packed by `tools/pack_monsters.py`, which monster does what: `tools/monster_moves.py`, where they live: `tools/kingdom_zones.py`).", "",
         "## Cost in PixelLab credits", "", "| What | Without any redo | About | At most |", "|---|---|---|---|"]
    for land, foes in lands.items():
        v = sum(f[5] for f in foes)
        o.append("| %s: %d monsters, %d animations | %d | %d | %d |" % (land, len(foes), sum(len(f[4]) for f in foes), v, sum(about(f[5]) for f in foes), most(v)))
    allof = (total + fix + fx, sum(about(f[5]) for v in lands.values() for f in v) + fix + fx, sum(most(sum(f[5] for f in v)) for v in lands.values()) + round((fix + fx) * 1.3))
    o += ["| Changes to the drawings of 13A, 27B and 34B | %d | %d | %d |" % (fix, fix, round(fix * 1.3)), "| The %d effects of their attacks | %d | %d | %d |" % (len(K.FX), fx, fx, round(fx * 1.3)), "| **All together** | **%d** | **%d** | **%d** |" % allof, "",
          "\"About\" counts that one animation in three has to be made again. The drawings themselves are paid already (73 credits)."]
    for land, foes in lands.items():
        o += ["", "## " + land, "", "| No. | Monster | Animations (pictures in each) | Credits, about |", "|---|---|---|---|"]
        for n, name, kind, pick, c, cost in foes:
            big = {"elite": " (mini-boss)", "boss": " (**BOSS**)"}.get(kind, "")
            o.append("| %d%s | %s%s%s | %s | %d |" % (n, pick or "?", name, big, "; first: " + FIX[n][0] if n in FIX else "", ", ".join("%s (%d)" % x[:2] for x in c), about(cost)))
        burst = [(f[1], m[1:]) for f in foes for m, _ in K.ATTACKS[f[1]] if m[0] == "*"]
        o += [""] * bool(burst) + ["%s: %s; that is an effect on top of its own movement." % (a, b[0].lower() + b[1:]) for a, b in burst]
    with open(os.path.join(ROOT, "docs/KINGDOM_MONSTERS.md"), "w") as f:
        f.write("\n".join(o) + "\n")
    print("clips", count, "clean", total, "fix", fix, "effects", fx, "all", allof)
    sheet(lands)


def sheet(lands):
    font = lambda f, n: ImageFont.truetype(os.path.join(ROOT, "assets/fonts/%s.woff2" % f), n)
    title, name_f, tag = font("Cinzel-Bold", 40), font("Cinzel-Bold", 21), font("Inter-SemiBold", 24)
    C, H, gold = 290, 330, (226, 192, 124)
    o = Image.new("RGB", (40 + 7 * C, 30 + 5 * (H + 64)), (30, 31, 37))
    d = ImageDraw.Draw(o)
    files = {n: file for n, _, _, _, file, _ in monsters()}
    for r, ((land, foes), (_, _, ground, colour, _)) in enumerate(zip(lands.items(), SHEETS)):
        y = 20 + r * (H + 64)
        d.text((24, y + 28), land, font=title, fill=gold, anchor="lm")
        g = Image.open(os.path.join(ROOT, ground)).convert("RGB")
        g = Image.fromarray((np.asarray(g) * np.array(colour)).clip(0, 255).astype("uint8"))
        for i, (n, name, kind, pick, _, _) in enumerate(foes):
            b = g.crop((i * 90, 0, i * 90 + C - 8, H - 6))
            bd = ImageDraw.Draw(b)
            if pick:
                im = picture(files[n], pick)
                im = im.transpose(Image.FLIP_LEFT_RIGHT) if n == 31 else im
                k = min(1.5, (C - 24) / im.width, (H - 96) / im.height)
                im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
                bd.ellipse((b.width // 2 - im.width // 3, H - 66, b.width // 2 + im.width // 3, H - 44), fill=(16, 17, 20))
                b.paste(im, ((b.width - im.width) // 2, H - 54 - im.height), im)
            else:
                bd.text((b.width // 2, H // 2 - 20), "Not picked yet", font=tag, fill=gold, anchor="mm")
            bd.rounded_rectangle((8, 8, 78, 46), 8, fill=(24, 25, 30))
            bd.text((43, 27), "%d%s" % (n, pick or "?"), font=tag, fill=gold, anchor="mm")
            bd.rectangle((0, H - 42, b.width, H), fill=(24, 25, 30))
            bd.text((b.width // 2, H - 23), name, font=name_f, fill=gold if kind in ("elite", "boss") else (236, 233, 224), anchor="mm")
            o.paste(b, (24 + i * C, y + 56))
    o.save(os.path.join(ROOT, "docs/samples/kingdom_monsters_chosen.png"), optimize=True)


if __name__ == "__main__":
    main()
