#!/usr/bin/env python3
"""Packs the kingdom's monsters for the game and writes down who they are.

    python3 -I tools/pack_monsters.py FRAMES_FOLDER [NAME ...]

FRAMES_FOLDER holds NAME/CLIP/00.png and so on, as PixelLab drew them, and
foot.json: where the feet stand in the pictures of each clip. Only the pictures
listed in MONSTERS are used: some of the others have a flash or a trail drawn into
them, which the game draws itself. Writes assets/foes/NAME.png (all pictures of a
monster, cut close), assets/foes/fx/EFFECT.png and data/enemies/kingdom.json.
"""
import json
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import kingdom_list as K  # noqa: E402
from monster_moves import DEFENCE, MONSTERS  # noqa: E402

OUT = os.path.join(ROOT, "assets", "foes")
WIDE = 2048


def tidy(im):
    """Drops loose specks and hard-edges what is nearly invisible."""
    im = im.convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < 40 else v))
    return im


def alone(im):
    """Only the figure itself, without what flies beside it."""
    a = im.getchannel("A").load()
    w, h = im.size
    seen, best = set(), []
    for y0 in range(0, h, 3):
        for x0 in range(0, w, 3):
            if not a[x0, y0] or (x0, y0) in seen:
                continue
            part, todo = [], [(x0, y0)]
            seen.add((x0, y0))
            while todo:
                x, y = todo.pop()
                part.append((x, y))
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= q[0] < w and 0 <= q[1] < h and a[q] and q not in seen:
                        seen.add(q)
                        todo.append(q)
            if len(part) > len(best):
                best = part
    out = Image.new("RGBA", im.size)
    p, q = im.load(), out.load()
    for at in best:
        q[at] = p[at]
    return out


def shelves(sizes):
    """Places for pictures of these sizes in one sheet: [(x, y)], height."""
    order = sorted(range(len(sizes)), key=lambda i: -sizes[i][1])
    at, x, y, row = [None] * len(sizes), 0, 0, 0
    for i in order:
        w, h = sizes[i]
        if x + w + 2 > WIDE:
            x, y, row = 0, y + row + 2, 0
        at[i] = (x, y)
        x += w + 2
        row = max(row, h)
    return at, y + row


def pack(src, name, m, feet):
    pictures, clips, stood = [], {}, 0
    for clip, use in m["clips"].items():
        drawn = clip.split("-")[0]  # "attack1-back" is a second piece of attack1
        fx, fy = feet["%s/%s" % (name, drawn)]
        clips[clip] = []
        if m.get("flies"):  # it lies on the ground at the end, below the feet of the first picture
            fy += m["flies"]
        for i in use:
            im = tidy(Image.open(os.path.join(src, name, drawn, "%02d.png" % abs(i))))
            if i < 0:
                im = alone(im)
            box = im.getbbox()
            clips[clip].append([len(pictures), box[0] - fx, box[1] - fy])
            pictures.append(im.crop(box))
            if clip == "stand" and not stood:
                stood = fy - box[1]
    at, high = shelves([p.size for p in pictures])
    sheet = Image.new("RGBA", (max(a[0] + p.width for a, p in zip(at, pictures)), high))
    for a, p in zip(at, pictures):
        sheet.paste(p, a)
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, name + ".png"), optimize=True)
    for frames in clips.values():
        for f in frames:
            i = f[0]
            f[:1] = [at[i][0], at[i][1], pictures[i].width, pictures[i].height]
    return clips, stood, sheet.size


def face(name, clips, stood):
    """A great one's face for its health bar, cut from the way it stands."""
    x, y, w, h, _, _ = clips["stand"][0]
    im = Image.open(os.path.join(OUT, name + ".png")).crop((x, y, x + w, y + h))
    side = int(stood * 0.5)
    top = im.crop((0, 0, w, int(stood * 0.32))).getchannel("A")
    row = [sum(top.crop((c, 0, c + 1, top.height)).getdata()) for c in range(w)]
    middle = sum(c * v for c, v in enumerate(row)) / max(1, sum(row))
    out = Image.new("RGBA", (side, side), (26, 20, 24, 255))
    out.paste(im, (int(side / 2 - middle), int(side * 0.08)), im)
    os.makedirs(os.path.join(OUT, "faces"), exist_ok=True)
    out.resize((160, 160), Image.LANCZOS).save(os.path.join(OUT, "faces", name + ".png"), optimize=True)


def numbers(kind, a, b, power=1.0):
    """Health and attack at its lowest and highest level, from the hero's real numbers (kingdom_list.py)."""
    hits, share = K.KIND[kind]
    hp = [int(round(K.hero(l)[1] * 1.61 * 100 / (100 + 4 * DEFENCE) * hits, -1)) for l in (a, b)]
    hit = [round(K.hero(l)[0] * share * power * (100 + 3 * K.hero(l)[2]) / 100) for l in (a, b)]  # as Combat.roll takes the hero's defence off again
    return hp, hit


def main(src, only):
    path = os.path.join(ROOT, "data", "enemies", "kingdom.json")
    old = {e["id"]: e for e in json.load(open(path))["enemies"]} if os.path.exists(path) else {}
    feet = json.load(open(os.path.join(src, "foot.json")))
    foes = {f[0]: (land, f) for land in K.LANDS for f in land[6]}
    out = []
    for name, m in MONSTERS.items():
        land, (title, a, b, kind, _) = foes[m["name"]]
        if (only and name not in only) and name in old:
            clips, stood = old[name]["clips"], old[name]["stood"]
        elif only and name not in only:
            continue
        else:
            clips, stood, size = pack(src, name, m, feet)
            print(name, size, sum(len(c) for c in clips.values()))
        hp, hit = numbers(kind, a, b)
        e = {"id": name, "name": title.replace("The ", "") if kind not in ("elite", "boss") else title, "title": title, "land": land[1], "kind": kind,
             "sheet": "res://assets/foes/%s.png" % name, "clips": clips, "stood": stood, "scale": round(m["tall"] / stood, 4), "tall": m["tall"],
             "radius": m["radius"], "level": [a, b], "hp": hp, "attack": hit, "defense": DEFENCE, "behaviour": "foe",
             "speed": m["speed"][0], "chase_speed": m["speed"][1], "detect": m.get("detect", 190), "leash": m.get("leash", 420),
             "attack_range": max(v["range"][1] for v in m["moves"]), "windup": 0.5, "cooldown": m.get("cooldown", 1.2),
             "voice": m["voice"][0], "voice_pitch": m["voice"][1], "loot": [{"item": K.DROPS[title], "chance": 1 if kind in ("elite", "boss") else 0.4}],
             "exp": 0, "gold": [0, 0], "moves": m["moves"]}
        for key in ("tint", "ends", "minion", "stages", "keeps", "pace", "trail", "roar"):
            if key in m:
                e[key] = m[key]
        if kind in ("elite", "boss"):
            face(name, clips, stood)
            e.update({"pattern": [], "portrait": "foe_" + name, "flag": "", "fallen": m["fallen"]})
        out.append(e)
    json.dump({"_comment": "The kingdom's monsters. Written by tools/pack_monsters.py from tools/monster_moves.py.", "enemies": out}, open(path, "w"), separators=(",", ":"))
    fx = os.path.join(ROOT, "hero_source", "kingdom_effects")
    os.makedirs(os.path.join(OUT, "fx"), exist_ok=True)
    for f in sorted(os.listdir(fx)):
        if f.endswith(".png"):
            Image.open(os.path.join(fx, f)).save(os.path.join(OUT, "fx", f.rsplit("_", 1)[0] + ".png"), optimize=True)
    print(len(out), "monsters")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
