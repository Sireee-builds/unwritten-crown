#!/usr/bin/env python3
"""The skills of level 15 to 50 as game sheets, from hero_source/skills_15_50.

  python3 -I tools/level15_50_fx.py        writes into assets/

One dot is half a game pixel. Which columns of a sheet are its opening is said
in scripts/combat/great_fx.gd. Heroes get skill_ultimate.png (rows down, up,
side), the movement of Starfall and Army of the Dead.
"""
import glob
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source/skills_15_50")
FX, FOES, ICONS = (os.path.join(ROOT, "assets", p) for p in ("fx", "enemies", "codex/skills"))
WAYS = ("south", "north", "east")
ICON = {
    "chain3": "chain_lightning", "frozen2": "frozen_ring", "surge": "arcane_surge", "sage": "astral_sage", "wall": "wall_of_fire",
    "beam": "arcane_beam", "starfall": "starfall", "drain": "life_drain", "spear3": "bone_spear", "curse": "curse_of_decay",
    "sovereign": "soul_sovereign", "burst": "corpse_explosion", "wraith": "wraith_form", "army": "army_of_the_dead",
}


def art(name, first=0):
    return [Image.open(f).convert("RGBA") for f in sorted(glob.glob(os.path.join(SRC, name, "[0-9][0-9].png")))][first:]


def still(name):
    return Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")


def small(im, k):
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def uncut(im, soft=26):
    """Lets what runs into the edge of the picture thin out dot by dot before
    it gets there, so that no flat cut shows."""
    im = im.copy()
    px = im.load()
    order = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    for y in range(im.height):
        for x in range(im.width):
            near = min(x, y, im.width - 1 - x, im.height - 1 - y)
            if near < soft and near / soft <= order[(y % 4) * 4 + x % 4] / 16:
                px[x, y] = (0, 0, 0, 0)
    return im


def save(folder, name, rows):
    w, h = rows[0][0].size
    sheet = Image.new("RGBA", (w * max(len(r) for r in rows), h * len(rows)))
    for y, row in enumerate(rows):
        for x, im in enumerate(row):
            sheet.paste(im, (x * w, y * h))
    path = os.path.join(folder, name + ".png")
    sheet.save(path, optimize=True)
    print("%-16s %-14s cell %-11s %d KB" % (name, sheet.size, (w, h), os.path.getsize(path) // 1024))


def calm(im, share):
    """Less colour."""
    grey = im.convert("L").convert("RGBA")
    grey.putalpha(im.getchannel("A"))
    return Image.blend(im, grey, share)


def mirrored(im):
    """The left half on both sides, so that the two dragons match."""
    half = im.crop((0, 0, im.width // 2, im.height))
    im.paste(half.transpose(Image.FLIP_LEFT_RIGHT), (im.width // 2, 0))
    return im


def pale(im):
    """The lich's yellow fire becomes the pale green of every other soul."""
    dots = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = dots[x, y]
            if r > 120 and g > 190 and b < 140:
                dots[x, y] = (int(r * 0.62), g, 150, a)
    return im


def fighter(name, code, change=lambda im: im):
    rows = []
    for act in ("idle", "walk", "attack"):
        for way in WAYS:
            row = art("%s_%s_%s" % (code, act, way), 1)
            if (code, act, way) == ("co", "walk", "east"):
                row = row[1:] + row[-1:]  # its first drawing does not belong to the walk
            rows.append([change(im) if act == "attack" else im for im in row])
    save(FOES, name, rows + [art(code + "_sink")[8:0:-1], art(code + "_death", 1)])


def main():
    # --- the Archmage
    save(FX, "zap", [art("zap")])
    save(FX, "ice_spire", [art("spire_melt")[::-1] + art("spire_break", 1)])
    save(FX, "frost", [[still("frost_3")]])
    save(FX, "surge_aura", [art("aura", 1)])
    save(FX, "fire_wall", [[mirrored(im) for im in art("wall_sink")[8:0:-1] + art("wall_loop", 1)]])
    lens = still("ring_5")
    save(FX, "beam_lens", [[lens.crop(lens.getbbox())]])
    save(FX, "nova", [art("nova")])
    gate = art("gate_loop")
    save(FX, "sky_gate", [[gate[i] for i in (0, 1, 5, 6, 7, 8)]])
    save(FX, "star_spin", [art("star_spin")[:8]])
    save(FX, "star_shot", [[small(im, 0.5) for im in art("star_spin")[:8]]])
    save(FX, "star_big", [art("star_big", 1)])
    save(FX, "star_tail", [art("star_tail", 1)])
    save(FX, "star_hit", [[uncut(f) for f in art("star_hit")[:4]]])
    hole = art("cosmo_loop")
    save(FX, "star_crater", [[hole[i] for i in (0, 1, 2, 3, 6, 7, 8)]])
    save(FX, "star_blast", [art("blast")])
    # --- the Necromancer
    save(FX, "drain", [art("drain", 1)])
    save(FX, "vortex", [art("vortex", 1)])
    save(FX, "bone_spear", [art("spear", 1)])
    save(FX, "bone_shards", [art("shards")])
    save(FX, "reaper", [art("reap_sink")[::-1] + art("reap_strike", 1)])
    save(FX, "rot", [[calm(still("rot2"), 0.6)]])
    soul = art("burst")
    save(FX, "soul_burst", [soul])
    save(FX, "soul_skull", [[small(soul[8], 0.28)]])
    save(FX, "stain", [[still("stain_3")]])
    save(FX, "crypt", [art("crypt_sink")])
    save(FX, "wraith", [art("wr_%s_%s" % (act, way), 1) for act in ("fly", "attack") for way in WAYS])
    fighter("bone_colossus", "co")
    fighter("lich", "li", pale)
    # --- the heroes and the pictures of the skills
    for path in ("archmage", "necromancer"):
        for who in ("boy", "girl"):
            save(os.path.join(ROOT, "assets/hero", "%s_%s" % (path, who)), "skill_ultimate", [art("cast_%s_%s_%s" % (path, who, way), 1) for way in WAYS])
    for source, skill in ICON.items():
        still("icons/ic_" + source).save(os.path.join(ICONS, skill + ".png"), optimize=True)


main()
