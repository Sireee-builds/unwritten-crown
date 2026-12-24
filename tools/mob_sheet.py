#!/usr/bin/env python3
"""Packs the enemies' PixelLab drawings (hero_source/mobs/*.zip) into sheets.

  python3 -I tools/mob_sheet.py [name ...]

One row for each clip, eight frames in a row, drawn at twice the size the game
shows. The figure stands in the middle, 10 pixels above the foot of its drawing.
Writes what the game needs to know about each sheet to data/enemies/enemies.json:
  frame   one frame in the sheet      scale   how large it is drawn
  tall    how tall it stands, in the game      foot   where its feet are
  clips   name -> row
"""
import io
import json
import os
import sys
import zipfile

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLIPS = ["idle", "move", "ready", "charge", "crash", "attack", "swipe", "sweep", "roar", "death"]
MOBS = {  # drawings: (enemy id, sheet, scale)
    "slime": ("green_slime", "enemies/green_slime", 0.55),
    "boar": ("wild_boar", "enemies/wild_boar", 0.5),
    "wolf": ("forest_wolf", "enemies/forest_wolf", 0.5),
    "scout": ("goblin_scout", "enemies/goblin_scout", 0.5),
    "warrior": ("goblin_warrior", "enemies/goblin_warrior", 0.43),
    "guardian": ("forest_guardian", "enemies/forest_guardian", 0.52),
    "bear": ("ancient_beast", "bosses/ancient_beast", 0.62),
    "lord": ("goblin_lord", "bosses/goblin_lord", 0.62),
}
FOOT = 10
INSTEAD = {("bear", "swipe", 5): 6}  # a frame that is only a smear: use this one
ALONE = {("scout", "attack"), ("lord", "crash")}  # only the figure itself, without the drawn motion lines


def tidy(im, alone):
    """Drops loose specks, or everything that is not joined to the figure."""
    a = im.getchannel("A").load()
    seen, parts = set(), []
    for y in range(im.height):
        for x in range(im.width):
            if a[x, y] < 128 or (x, y) in seen:
                continue
            part, todo = [], [(x, y)]
            seen.add((x, y))
            while todo:
                px, py = todo.pop()
                part.append((px, py))
                for n in ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1), (px + 1, py + 1), (px - 1, py - 1), (px + 1, py - 1), (px - 1, py + 1)):
                    if 0 <= n[0] < im.width and 0 <= n[1] < im.height and n not in seen and a[n] >= 128:
                        seen.add(n)
                        todo.append(n)
            parts.append(part)
    most = max(map(len, parts))
    p = im.load()
    for part in parts:
        if len(part) < (most if alone else 7):
            for q in part:
                p[q] = (0, 0, 0, 0)
    return im


def warm(im):
    """The lord's hammer leaves a bright blue trail: make it dusty bone."""
    p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a and b > 180 and b - r > 50:
                p[x, y] = (196, 176, 138, a)
            elif a and min(r, g, b) > 248:
                p[x, y] = (238, 226, 198, a)
    return im


def build(name):
    z = zipfile.ZipFile(os.path.join(ROOT, "hero_source", "mobs", name + ".zip"))
    have = [c for c in CLIPS if c + "_01.png" in z.namelist()]
    rows = []
    for c in have:
        row = []
        for i in range(1, 9):
            i = INSTEAD.get((name, c, i), i)
            im = Image.open(io.BytesIO(z.read("%s_%02d.png" % (c, i)))).convert("RGBA")
            im = tidy(im, (name, c) in ALONE)
            row.append(warm(im) if (name, c) == ("lord", "sweep") else im)
        rows.append(row)
    left = right = up = down = 0
    for im in (i for r in rows for i in r):
        b = im.getbbox()
        left, right = max(left, im.width / 2 - b[0]), max(right, b[2] - im.width / 2)
        up, down = max(up, im.height - FOOT - b[1]), max(down, b[3] - im.height + FOOT)
    half = int(max(left, right)) + 2
    up, down = int(up) + 2, int(down) + 2
    w, h = half * 2, up + down
    sheet = Image.new("RGBA", (w * 8, h * len(rows)))
    for y, row in enumerate(rows):
        for x, im in enumerate(row):
            sheet.paste(im, (x * w + half - im.width // 2, y * h + up - (im.height - FOOT)), im)
    still = rows[0][0]
    return sheet, [w, h], up, still.height - FOOT - still.getbbox()[1], {c: i for i, c in enumerate(have)}


def main():
    path = os.path.join(ROOT, "data", "enemies", "enemies.json")
    data = json.load(open(path))
    for name in sys.argv[1:] or MOBS:
        ident, out, scale = MOBS[name]
        sheet, frame, foot, tall, clips = build(name)
        sheet.save(os.path.join(ROOT, "assets", out + ".png"))
        for e in data["enemies"]:
            if e["id"] == ident:
                e.pop("frames", None)
                e.update(sheet="res://assets/%s.png" % out, frame=frame, foot=foot, scale=scale, tall=round(tall * scale), clips=clips)
        print(name, sheet.size, frame, "tall", round(tall * scale), clips)
    json.dump(data, open(path, "w"), indent=1)


if __name__ == "__main__":
    main()
