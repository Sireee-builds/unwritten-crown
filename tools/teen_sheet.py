#!/usr/bin/env python3
"""Turns a teen mage's PixelLab frames into game sheets.

  python3 -I tools/teen_sheet.py hero_source/village/boy.zip assets/hero/village_boy     (and girl)
  python3 -I tools/teen_sheet.py hero_source/teen_boy.zip assets/hero/teen_boy           (and girl)
  python3 -I tools/teen_sheet.py hero_source/archmage/boy.zip assets/hero/archmage_boy   (and girl, and necromancer)

The mage casts with bare hands, so there is no weapon to put in place:

  base.png          idle 0-7, walk 8-15; rows down, up, side, down-side, up-side
  dodge.png         the roll: 8 frames; rows down, up, side
  attack_magic.png  the throw: the basic attack and Firebolt
  legs.png          the walk below the hem, 8 frames, for casting on the move
  skill_throw.png, skill_raise.png, skill_channel.png   casting, laid out the same way

Two things are put right on the way. The walk towards us is made here, from the
hero standing still, because it was drawn striding to the side; and bodies that
lean while throwing are stood up straight.

Cells are 144x136 with the feet on row 112, like the other heroes.
"""
import io
import math
import os
import sys
import zipfile
import numpy as np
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


def cell(im):
    out = Image.new("RGBA", (W, H))
    out.paste(im, (W // 2 - im.width // 2, FEET - GROUND - im.height // 2))
    return out


# --- standing up straight ----------------------------------------------------
LEAN = 0.2  # how much of the lean is kept, so that the throw has some life


def head_at(im):
    a = np.array(im)[..., 3] > 0
    top = np.where(a.any(1))[0][0]
    across = np.where(a[top:top + 9].any(0))[0]
    return (across[0] + across[-1]) / 2.0, top


def upright(im, x):
    """The figure slid row by row, so that the head is over x and the feet stay."""
    at, top = head_at(im)
    push = (x - at) * (1.0 - LEAN)
    a = np.array(im)
    out = np.zeros_like(a)
    foot = np.where((a[..., 3] > 0).any(1))[0][-1] - 8
    for y in range(a.shape[0]):
        d = int(round(push * min(1.0, max(0.0, (foot - y) / float(foot - top - 14)))))
        out[y] = np.roll(a[y], d, axis=0)
    return Image.fromarray(out)


# --- the walk towards us -----------------------------------------------------
# In cell pixels: the hem, the line between the legs, and each forearm as
# (x0, x1, elbow, below the hand).
FRONT = {
    "village_boy": (78, 72, (50, 60, 60, 79), (83, 93, 62, 78)),
    "village_girl": (76, 72, (54, 63, 57, 75), (83, 90, 62, 75)),
    "teen_boy": (88, 72, (50, 60, 62, 76), (84, 93, 62, 76)),
    "teen_girl": (88, 72, (54, 62, 66, 75), (82, 90, 60, 75)),
    "archmage_boy": (102, 72, (52, 63, 60, 76), (84, 93, 61, 76)),
    "archmage_girl": (104, 72, (53, 63, 60, 75), (84, 92, 61, 75)),
    "necromancer_boy": (100, 72, (52, 62, 60, 82), (84, 92, 60, 82)),
    "necromancer_girl": (101, 72, (55, 64, 62, 78), (83, 90, 62, 78)),
}
OPEN_EYES = {"village_boy": 0, "village_girl": 0, "teen_boy": 0, "teen_girl": 3,
             "archmage_boy": 0, "archmage_girl": 0, "necromancer_boy": 0, "necromancer_girl": 0}  # a standing frame that does not blink
STEP = [2, 1, -1, -3, -5, -8, -5, -1]  # one foot: planted and carried back, then lifted forward
BOB = [1, 0, -1, 0, 1, 0, -1, 0]


def shade(part, by):
    part = part.copy()
    part[..., :3] = (part[..., :3] * by).astype(np.uint8)
    return part


def lay(under, over):
    on = over[..., 3] > 0
    under[on] = over[on]


def front_walk(still):
    hem, middle, left, right = FRONT[WHO]
    still = np.array(still)
    frames = []
    for i in range(8):
        out = np.zeros_like(still)
        for side, x0, x1 in ((0, 0, middle), (1, middle, W)):
            t = (i + 4 * side) % 8
            leg = np.zeros_like(still)
            leg[hem - 2:, x0:x1] = still[hem - 2:, x0:x1]
            dy = STEP[t]
            moved = np.roll(leg, (dy, (1 if side == 0 else -1) * (1 if t in (4, 5, 6) else 0)), (0, 1))
            for y in range(max(0, dy)):  # a longer leg: no gap under the hem
                moved[hem - 2 + y] = leg[hem - 2]
            lay(out, shade(moved, 0.82 if t in (3, 4, 5) else 1.0))
        body = still.copy()
        body[hem:] = 0
        for side, (x0, x1, elbow, end) in enumerate((left, right)):
            swing = math.cos((i + 4 * (1 - side)) * math.pi / 4)  # against the leg on the same side
            lift = int(round(3 * swing if swing > 0 else -2 * swing))
            arm = still[elbow:end, x0:x1].copy()
            body[elbow:end, x0:x1] = 0
            arm = shade(arm, 0.88 if swing < -0.5 else 1.0)
            if lift:
                arm = np.vstack([arm[lift:], np.zeros_like(arm[:lift])])
            lay(body[elbow:end, x0:x1], arm)
        lay(out, np.roll(body, BOB[i], 0))
        frames.append(Image.fromarray(out))
    return frames


# The row that parts the body from the legs: down, up, side (CharacterRig.HEM).
HEM = {"village_boy": (78, 78, 78), "village_girl": (76, 78, 77), "teen_boy": (90, 91, 90), "teen_girl": (88, 89, 88),
       "archmage_boy": (102, 101, 101), "archmage_girl": (104, 103, 103), "necromancer_boy": (100, 100, 98), "necromancer_girl": (101, 100, 100)}


def legs(im, hem):
    """Only the legs and boots: no coat, sleeves or hands."""
    a = np.array(im)
    if not WHO.startswith("teen"):
        a[:hem] = 0
        return clean(Image.fromarray(a))
    start = hem + 3  # below the swinging hem of the coat
    a[:start] = 0
    r, g, b = (a[..., i].astype(int) for i in range(3))
    a[(b > r + 4) | (r + g + b > 330)] = 0
    a = np.array(clean(Image.fromarray(a)))
    a[hem - 7:start] = a[start]  # the boots go on up behind the coat
    return Image.fromarray(a)


def paste(sheet, im, column, row):
    sheet.paste(im if im.size == (W, H) else cell(im), (column * W, row * H))


def main(source, target):
    global WHO
    WHO = os.path.basename(target)
    z = zipfile.ZipFile(source)
    os.makedirs(target, exist_ok=True)
    base = Image.new("RGBA", (16 * W, 5 * H))
    below = Image.new("RGBA", (8 * W, 3 * H))
    heads = {}
    for row, way in enumerate(WAYS):
        walk = None
        if row < 3:
            idle = [cell(f) for f in clip(z, "idle", way)]
            heads[way] = head_at(idle[OPEN_EYES[WHO]])[0]
            if way == "south":
                walk = front_walk(idle[OPEN_EYES[WHO]])
            for i, f in enumerate(idle):
                paste(base, f, i, row)
        for i, f in enumerate(walk or clip(z, "walk", way)):
            paste(base, f, 8 + i, row)
            if row < 3:
                paste(below, legs(f if f.size == (W, H) else cell(f), HEM[WHO][row]), i, row)
    base.save(os.path.join(target, "base.png"), optimize=True)
    below.save(os.path.join(target, "legs.png"), optimize=True)
    for name, files in {"dodge": ["dodge"], "throw": ["attack_magic", "skill_throw"], "raise": ["skill_raise"], "channel": ["skill_channel"]}.items():
        sheet = Image.new("RGBA", (8 * W, 3 * H))
        for row, way in enumerate(WAYS[:3]):
            for i, f in enumerate(clip(z, name, way)):
                f = cell(f)
                paste(sheet, upright(f, heads[way]) if name == "throw" else f, i, row)
        for file in files:
            sheet.save(os.path.join(target, file + ".png"), optimize=True)


if __name__ == "__main__":
    main(*sys.argv[1:3])
