#!/usr/bin/env python3
"""Packs the kingdom's people and gate guards into sheets, ready for the game.

  python3 -I tools/kingdom_people.py FRAMES_FOLDER [NAME ...]

FRAMES_FOLDER holds NAME/CLIP/DIRECTION/00.png and so on. Writes
hero_source/kingdom_people/sheets/NAME.png and sheets.json, which says for each
sheet how big one frame is, where the feet are, and the column each clip starts
at. Rows: down, up, side, down-side, up-side. A clip that was only drawn from
some sides stays empty on the other rows.
"""
import glob
import json
import os
import statistics
import sys
from collections import deque

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "hero_source", "kingdom_people", "sheets")
WAYS = ["south", "north", "east", "south-east", "north-east"]
CLIPS = [("stand", 8), ("walk", 8), ("own", 12), ("two", 12), ("fight", 8), ("kneel", 8), ("talk", 12)]


def tidy(im):
    """Makes the edge crisp and drops loose specks that are not joined to the figure."""
    a = im.getchannel("A").point(lambda v: 255 if v > 100 else 0)
    im.putalpha(a)
    p, w, h = a.load(), im.width, im.height
    seen, parts = set(), []
    for y in range(h):
        for x in range(w):
            if not p[x, y] or (x, y) in seen:
                continue
            part, todo = [(x, y)], deque([(x, y)])
            seen.add((x, y))
            while todo:
                cx, cy = todo.popleft()
                for q in ((cx + i, cy + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                    if 0 <= q[0] < w and 0 <= q[1] < h and q not in seen and p[q]:
                        seen.add(q)
                        part.append(q)
                        todo.append(q)
            parts.append(part)
    for part in sorted(parts, key=len)[:-1]:
        if len(part) < 60:
            for q in part:
                im.putpixel(q, (0, 0, 0, 0))
    return im


def pack(src, who):
    got, tall = {}, {}
    for clip, count in CLIPS:
        for way in WAYS:
            files = sorted(glob.glob(os.path.join(src, who, clip, way, "*.png")))
            if files:
                files = files[-count:]  # one frame more was stored: the still it started from
                got[clip, way] = [tidy(Image.open(f).convert("RGBA")) for f in files]
    places = {}
    for (clip, way), frames in got.items():
        head = statistics.median(f.getbbox()[1] for f in frames)
        feet = statistics.mode(f.getbbox()[3] for f in frames)
        if clip == "stand":
            tall[way] = feet - head
        elif clip == "walk":  # the head keeps its height, so nobody jumps when they set off
            near = {"south-east": "south", "north-east": "north"}.get(way, way)
            feet = head + tall.get(near, tall.get("south", feet - head))
        places[clip, way] = int(round(feet))
    left = max(f.width // 2 - f.getbbox()[0] for v in got.values() for f in v)
    right = max(f.getbbox()[2] - f.width // 2 for v in got.values() for f in v)
    up = max(places[k] - f.getbbox()[1] for k, v in got.items() for f in v)
    down = max(f.getbbox()[3] - places[k] for k, v in got.items() for f in v)
    half = max(left, right) + 1
    w, h, foot = half * 2, up + down + 2, up + 1
    start, at = {}, 0
    for clip, count in CLIPS:
        if any(k[0] == clip for k in got):
            start[clip] = [at, count]
            at += count
    rows = max(WAYS.index(way) for _, way in got) + 1
    sheet = Image.new("RGBA", (w * at, h * rows))
    for (clip, way), frames in got.items():
        for i, f in enumerate(frames):
            cell = Image.new("RGBA", (w, h))
            cell.paste(f, (half - f.width // 2, foot - places[clip, way]))
            sheet.paste(cell, ((start[clip][0] + i) * w, WAYS.index(way) * h))
    sheet.save(os.path.join(OUT, who + ".png"), optimize=True)
    about = {"frame": [w, h], "foot": foot, "tall": int(tall.get("south", up)), "clips": start}
    return about


def main():
    src = os.path.abspath(sys.argv[1])
    os.makedirs(OUT, exist_ok=True)
    note = os.path.join(OUT, "sheets.json")
    about = json.load(open(note)) if os.path.exists(note) else {}
    for who in sys.argv[2:] or sorted(os.listdir(src)):
        about[who] = pack(src, who)
        print(who, about[who])
    with open(note, "w") as f:
        json.dump(dict(sorted(about.items())), f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
