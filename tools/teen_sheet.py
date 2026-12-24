#!/usr/bin/env python3
"""Turns a teen mage's PixelLab frames into game sheets.

  python3 -I tools/teen_sheet.py hero_source/village/boy.zip assets/hero/village_boy     (and girl)
  python3 -I tools/teen_sheet.py hero_source/teen_boy.zip assets/hero/teen_boy           (and girl)

The mage casts with bare hands, so there is no weapon to put in place:

  base.png          idle 0-7, walk 8-15; rows down, up, side, down-side, up-side
  dodge.png         the roll: 8 frames; rows down, up, side
  attack_magic.png  the throw: the basic attack and Firebolt
  skill_throw.png, skill_raise.png, skill_channel.png   casting, laid out the same way

Cells are 144x136 with the feet on row 112, like the other heroes.
"""
import io
import os
import sys
import zipfile
from PIL import Image

W, H, FEET, GROUND = 144, 136, 112, 45
WAYS = ["south", "north", "east", "south-east", "north-east"]
# Frames drawn wrong, and the ones shown in their place.
INSTEAD = {"teen_boy": {"raise/south": {2: 6}}, "village_boy": {"dodge/north": {7: 0}},
           "village_girl": {"throw/north": {2: 3}, "dodge/north": {3: 2}}, "teen_girl": {"raise/east": {1: 0}}}
# Movements that were drawn again under another name.
AGAIN = {"throw/south": ["throw2"], "dodge/south": ["dodge2"]}
WHO = ""


def glow(p):
    """A spark of light left in by the drawing."""
    return p[0] < 120 and p[1] > 150 and p[2] > 170


def clean(im):
    """Hard edges, and no stray dots away from the figure."""
    im = im.convert("RGBA")
    px = im.load()
    left = {(x, y) for y in range(im.height) for x in range(im.width) if px[x, y][3] >= 60 and not glow(px[x, y])}
    keep = set()
    while left:
        todo = [left.pop()]
        part = set(todo)
        while todo:
            x, y = todo.pop()
            for q in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if q in left:
                    left.remove(q)
                    part.add(q)
                    todo.append(q)
        if len(part) > 25:
            keep |= part
    out = Image.new("RGBA", im.size)
    to = out.load()
    for p in keep:
        to[p] = px[p][:3] + (255,)
    return out


def clip(z, name, way):
    names = z.namelist()
    folders = ["%s_%s/%s" % (n, way, way) for n in AGAIN.get("%s/%s" % (name, way), []) + [name]]
    for folder in folders + ["%s/%s" % (name, way)]:
        found = sorted(n for n in names if "/animations/%s/" % folder in n and n.endswith(".png"))
        if found:
            break
    assert len(found) == 8, (name, way, len(found))
    frames = [clean(Image.open(io.BytesIO(z.read(n)))) for n in found]
    for bad, good in INSTEAD.get(WHO, {}).get("%s/%s" % (name, way), {}).items():
        frames[bad] = frames[good]
    return frames


def paste(sheet, im, column, row):
    cell = Image.new("RGBA", (W, H))
    cell.paste(im, (W // 2 - im.width // 2, FEET - GROUND - im.height // 2))
    sheet.paste(cell, (column * W, row * H))


def main(source, target):
    global WHO
    WHO = os.path.basename(target)
    z = zipfile.ZipFile(source)
    os.makedirs(target, exist_ok=True)
    base = Image.new("RGBA", (16 * W, 5 * H))
    for row, way in enumerate(WAYS):
        if row < 3:
            for i, f in enumerate(clip(z, "idle", way)):
                paste(base, f, i, row)
        for i, f in enumerate(clip(z, "walk", way)):
            paste(base, f, 8 + i, row)
    base.save(os.path.join(target, "base.png"), optimize=True)
    for name, files in {"dodge": ["dodge"], "throw": ["attack_magic", "skill_throw"], "raise": ["skill_raise"], "channel": ["skill_channel"]}.items():
        sheet = Image.new("RGBA", (8 * W, 3 * H))
        for row, way in enumerate(WAYS[:3]):
            for i, f in enumerate(clip(z, name, way)):
                paste(sheet, f, i, row)
        for file in files:
            sheet.save(os.path.join(target, file + ".png"), optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
