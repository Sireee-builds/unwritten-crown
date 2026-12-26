#!/usr/bin/env python3
"""Packs the eight adventurers of the guild for the game.

    python3 tools/pack_adventurers.py

Reads   hero_source/guild/frames, effects, sounds, timing.json, and the painted portraits
Writes  assets/guild/WHO.png         every picture of a person, trimmed, close together
        assets/guild/fx/NAME.png     an effect, trimmed
        assets/guild/faces/WHO.png   the portrait
        assets/audio/guild/          their voices and weapons
        data/npcs/guild_art.json     where each picture lies: [x, y, wide, high, left, up], the last
                                     two from the feet (or from the point the effect hangs on), and
                                     which picture shows at every 1/15 of a second
"""
import glob
import json
import os
import shutil

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "hero_source", "guild")
SMALL = 0.72        # of the drawn size: 3.2 dots for a pixel of the game
DRAWN = 200 / 45.0  # dots of the drawing for a pixel of the game
FX_DOTS = 1.9       # of an effect, for a pixel of the game
WHO = {"garrick": ["cleave", "war_cry", "ground_breaker"], "nyra": ["shadow_step", "poisoned_blades", "smoke"], "liora": ["mend", "circle_of_light", "second_breath"],
       "kestrel": ["split_arrow", "pinning_shot", "arrow_rain"], "torren": ["shield_wall", "challenge", "shield_bash"], "halla": ["whirl", "leap", "flurry"],
       "corvin": ["chain_spark", "storm_cloud", "gust"], "edda": ["fire_bottle", "frost_bottle", "brave_brew"]}
SIDEWAYS = {"cleave", "flurry", "ground_breaker", "gust", "shield_wall", "shield_bash", "split_arrow"}  # their effect lies to one side
# effect: width of a picture (or -how many), scale, the point it hangs on, ticks for each picture
MID, LOW = "mid", "low"


def at(x, y):
    return lambda w, h: (x, y)


def foot(up, cx=None, dx=0, dy=0):
    """The point stands `up` dots above the lower edge."""
    return lambda w, h: ((w / 2 if cx is None else cx) - dx, h - up - dy)


def old(dx, dy, s, mid=False):
    """Nine pictures, set dx, dy from the feet."""
    return lambda w, h: (w / 2 - dx / s, (h / 2 if mid else h) - dy / s)


FX = {
    "war_cry": (460, 1, foot(60), 1), "ground_breaker": (740, 1, foot(80, 70, 58, 6), 1), "poisoned_blades": (360, 1, foot(60), 1), "pinning_shot": (400, 1, foot(60), 1),
    "arrow_rain": (720, 1, foot(130), 1), "storm_cloud": (480, 1, foot(66), 1), "gust": (640, 1, foot(150, 30, 44, -104), 1), "second_breath": (460, 1, foot(56), 1),
    "split_arrow": (240, 1, foot(120, 70, 66, -142), 1), "magic_arrow": (330, .85, at(290, 45), 1), "arrow": (150, 1, at(140, 20), 1), "split_arrow_hit": (220, 1, at(110, 95), 1),
    "cold_star": (150, 1, at(112, 35), 1), "cold_star_hit": (200, 1, at(100, 100), 1), "flask": (170, 1, at(126, 45), 1), "alchemy_burst": (360, .92, at(180, 160), 1),
    "spark_bolt": (300, 1, at(150, 100), 1), "spark_node": (260, .82, at(130, 130), 1), "flurry": (420, 1, lambda w, h: (w / 2 - 104, h / 2 + 98), 1),
    "cleave": (460, 1, lambda w, h: (w / 2, h / 2 + 92), 1), "cleave_behind": (460, 1, lambda w, h: (w / 2, h / 2 + 92), 1), "shield_wall": (360, 1, lambda w, h: (w / 2 - 150, h - 158), 1),
    "mend": (-9, .85, old(0, 8, .85), 2), "circle_of_light": (-9, 2.2, old(0, -12, 2.2, True), 2), "shadow_step": (-9, .95, old(0, 10, .95), 2), "smoke": (-9, .95, old(8, 10, .95), 2),
    "challenge": (-9, 1, old(0, -150, 1, True), 2), "shield_bash": (-9, .7, old(84, -100, .7, True), 2), "whirl": (-9, 1.15, old(0, -96, 1.15, True), 2), "leap": (-9, .95, old(0, 18, .95, True), 2),
    "fire_bottle": (-9, 1, old(0, 14, 1), 2), "frost_bottle": (-9, 1.05, old(0, 14, 1.05), 2), "brave_brew": (-9, 1, old(0, 10, 1), 2),
    "crownbreaker": (-32, 1, foot(100), 1), "thousand_cuts": (-34, 1, lambda w, h: (w / 2, h / 2 + 90), 1), "dawnlight": (-12, 2, lambda w, h: (w / 2, h - 22), 3), "great_hunt": (-12, .92, at(430, 220), 1),
    "great_hunt_claws": (560, 1, at(280, 238), 1), "lions_bastion": (-12, 1, foot(56), 5), "sun_spear": (-36, 1, at(240, 532), 1), "eye_of_the_storm": (-44, .9, at(430, 550), 1), "the_big_one": (-13, 1, foot(56), 2),
    "sun_spear_flies": (160, .7, at(80, 128), 1),
}


def pack(pictures, wide):
    """Trims [(picture, point)] and lays them in rows. Returns the sheet and the places."""
    cut = []
    for i, (im, p) in enumerate(pictures):
        box = im.getchannel("A").point(lambda a: 255 if a > 5 else 0).getbbox() or (0, 0, 1, 1)
        cut.append((i, im.crop(box), box[0] - p[0], box[1] - p[1]))
    places = [None] * len(cut)
    x = y = row = most = 0
    laid = []
    for i, im, ox, oy in sorted(cut, key=lambda c: -c[1].height):
        if x + im.width + 2 > wide:
            x, y, row = 0, y + row, 0
        places[i] = [x, y, im.width, im.height, round(ox, 1), round(oy, 1)]
        laid.append((im, x, y))
        x += im.width + 2
        most, row = max(most, x), max(row, im.height + 2)
    assert most <= 4096 and y + row <= 4096, (most, y + row)
    sheet = Image.new("RGBA", (most + -most % 4, y + row + -(y + row) % 4))
    for im, x, y in laid:
        sheet.paste(im, (x, y))
    return sheet, places


def strip(path, wide):
    s = Image.open(path).convert("RGBA")
    return [s.crop((i * wide, 0, i * wide + wide, s.height)) for i in range(s.width // wide)]


def smaller(im, k):
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)


def main():
    timing = json.load(open(os.path.join(SRC, "timing.json")))
    out = {"_comment": "Written by tools/pack_adventurers.py.", "dots": 200 * SMALL / 45, "fx_dots": FX_DOTS, "people": {}, "fx": {}}
    art = os.path.join(ROOT, "assets", "guild")
    for d in ("", "fx", "faces"):
        os.makedirs(os.path.join(art, d), exist_ok=True)
    for who, skills in WHO.items():
        pictures, index = [], []
        clips = {}
        for path in sorted(glob.glob(os.path.join(SRC, "frames", who, "*.png"))):
            clip, way = os.path.basename(path)[:-4].rsplit("_", 1)
            if clip in SIDEWAYS and way != "east" or clip == "own":
                continue
            t = timing.get(who + "/" + clip, {})
            low = 230 + t.get("feet", 10 if who == "kestrel" and clip == "attack" else 0)
            cells = strip(path, t.get("wide", 256))
            for i, im in enumerate(cells):
                index.append((clip, way, i))
                pictures.append((smaller(im, SMALL), (im.width / 2 * SMALL, (low + im.height - 256) * SMALL)))
            c = clips.setdefault(clip, {"at": {}, "shows": {}})
            c["at"][way] = [None] * len(cells)
            q = t.get("pictures")
            if q:
                q = q if isinstance(q, list) else q[way]
                if max(q) >= len(cells):  # drawn with fewer pictures from this side
                    q = [i if i < 0 else round(i * (len(cells) - 1) / max(q)) for i in q]
                c["shows"][way] = q
            elif clip in ("stand", "walk", "kneel"):
                c["shows"][way] = [i for i in range(len(cells)) for _ in range({"stand": 4, "walk": 2, "kneel": 2}[clip])]
            else:
                c["shows"][way] = [i for i in range(len(cells)) for _ in range(3 if clip == "ultimate" and len(cells) < 13 else 2)]
            assert max(c["shows"][way]) < len(cells), (who, clip, way)
            for key in ("effect_at", "arrow_at", "throws_at", "lands_at", "gone_until", "stands_then", "opens_at", "behind_after"):
                if key in t:
                    c[key] = t[key]
        assert set(skills) <= set(clips), (who, set(skills) - set(clips))
        sheet, places = pack(pictures, 2040)
        for (clip, way, i), p in zip(index, places):
            clips[clip]["at"][way][i] = p
        sheet.save(os.path.join(art, who + ".png"), optimize=True)
        out["people"][who] = clips
        Image.open(os.path.join(ROOT, "hero_source", "codex_waiting", "adventurer_%s.png" % who)).convert("RGB").resize((256, 256), Image.LANCZOS).save(os.path.join(art, "faces", who + ".png"), optimize=True)
        print(who, sheet.size)
    total = 0
    for name, (cell, s, point, ticks) in FX.items():
        path = os.path.join(SRC, "effects", name + ".png") if name != "sun_spear_flies" else os.path.join(SRC, "polish", "fx_sun_spear.png")
        im = Image.open(path)
        w = cell if cell > 0 else im.width // -cell
        k = min(1.0, s / DRAWN * FX_DOTS)
        cells = strip(path, w)
        p = point(w, im.height)
        sheet, places = pack([(smaller(c, k), (p[0] * k, p[1] * k)) for c in cells], 2040)
        sheet.save(os.path.join(art, "fx", name + ".png"), optimize=True)
        total += sheet.width * sheet.height
        out["fx"][name] = {"at": places, "ticks": ticks, "scale": round(s / DRAWN / k, 4)}
    print("effects:", len(FX), "%.0f million dots" % (total / 1e6))
    voices = os.path.join(ROOT, "assets", "audio", "guild")
    os.makedirs(voices, exist_ok=True)
    for f in glob.glob(os.path.join(SRC, "sounds", "*")):
        if not f.endswith(".import"):
            shutil.copy(f, voices)
    json.dump(out, open(os.path.join(ROOT, "data", "npcs", "guild_art.json"), "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
