#!/usr/bin/env python3
"""Turns the frames of a grown hero (level 20, 30 and 50) into game sheets, and
notes where the hands are, so that every spell starts at them.

  python3 -I tools/grown_sheet.py hero_source/grown assets/hero data/casting_hands.json [picture]

hero_source/grown/<look>_<boy or girl>.zip are PixelLab characters in 256x256
frames, twice as fine as the young mages. Out comes, for each:

  base.png          idle 0-7, walk 8-15; rows down, up, side, down-side, up-side (cells 160x256)
  dodge.png, skill_throw/raise/channel/ultimate.png    8 frames; rows down, up, side (256x256)
  legs.png          the walk below the hem, for casting on the move

The feet stand on row 244 (CharacterRig.GROWN_FEET). A hand is the end of an
outstretched arm; grown_fixes.json holds what that gets wrong. The picture shows every casting
frame with its hands marked, and the frame in which the spell leaves them.
"""
import glob
import io
import json
import os
import sys
import zipfile
import numpy as np
from PIL import Image, ImageDraw

SIZE, WIDE, FEET, DOTS = 256, 160, 244, 4.16
WAYS = ["south", "north", "east", "south-east", "north-east"]
MOVES = {"throw": "throw", "raise": "raise", "channel": "channel", "cast": "ultimate"}
# Frames drawn wrong, and the ones shown in their place: a back roll that ends face forward.
ROLL_BACK = {4: 2, 5: 1, 6: 1, 7: 0}
INSTEAD = {}
FIX = {}  # {"look_who": {"move/way": {"go": n, frame: [[x, y], ...]}}}, in pixels of the cell
HEM = {}
UNUSED = {}
_here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "grown_fixes.json")
if os.path.exists(_here):
    _all = json.load(open(_here))
    INSTEAD, FIX, HEM, UNUSED = _all["instead"], _all["hands"], _all["hem"], _all["unused"]


def parts(on):
    """The separate pieces of a mask, as lists of (x, y), the largest first."""
    left = {(int(x), int(y)) for y, x in zip(*np.where(on))}
    out = []
    while left:
        todo = [left.pop()]
        part = list(todo)
        while todo:
            x, y = todo.pop()
            for q in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if q in left:
                    left.remove(q)
                    part.append(q)
                    todo.append(q)
        out.append(part)
    return sorted(out, key=len, reverse=True)


def clean(im, burns):
    """Hard edges, and no stray sparks away from the figure."""
    a = np.array(im.convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] >= 90, 255, 0)
    all_ = parts(a[..., 3] > 0)
    for p in all_[1:]:
        xs, ys = zip(*p)
        r, g, b = (a[ys, xs, i].astype(int).mean() for i in range(3))
        flame = burns and g > r + 30 and g > b + 20 and len(p) >= 6
        if len(p) < 0.2 * len(all_[0]) and not flame:
            a[ys, xs] = 0
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a)


def moved(im, dx, dy):
    out = Image.new("RGBA", im.size)
    out.paste(im, (dx, dy))
    return out


GILD = ("archmage20_boy",)  # the back of this collar was drawn white in some clips


def gild(im):
    """White on the shoulders becomes the gold of the rest of the collar."""
    a = np.array(im)
    c = a[..., :3].astype(int)
    on = (a[..., 3] > 0) & (c.max(-1) - c.min(-1) < 48) & (c.min(-1) > 118)
    on[int(np.where(a[..., 3] > 0)[0].min()) + 75:] = False
    ramp = np.array([[150, 86, 30], [206, 132, 38], [242, 172, 52], [255, 206, 92]])
    a[on, :3] = ramp[np.clip((c[on].mean(-1) - 118) // 34, 0, 3).astype(int)]
    return Image.fromarray(a)


def calm(im):
    """The loud purple some clips have becomes the dark violet of the others."""
    a = np.array(im)
    c = a[..., :3].astype(float)
    top = c.max(-1)
    on = (a[..., 3] > 0) & (top >= 60) & (c.min(-1) < top * 0.08) & (c.argmin(-1) == 1) & (c[..., 0] > top * 0.4) & (c[..., 2] > top * 0.6)
    ramp = np.array([[53, 17, 63], [66, 24, 78], [92, 38, 106]])
    a[on, :3] = ramp[np.digitize(top[on], (75, 140))]
    return Image.fromarray(a)


def lined(im):
    """The lining of a cloak that turned orange, in its own violet again."""
    a = np.array(im)
    c = a[..., :3].astype(float)
    red = np.maximum(c[..., 0], 1)
    on = (a[..., 3] > 0) & (red >= 70) & (c[..., 1] < red * 0.4) & (c[..., 2] < red * 0.15)
    ramp = np.array([[51, 8, 76], [74, 20, 100], [105, 45, 125]])
    a[on, :3] = ramp[np.digitize(red[on], (100, 180))]
    return Image.fromarray(a)


CLOAK = {(109, 101, 107): (34, 40, 92), (51, 43, 58): (12, 19, 63), (80, 65, 74): (29, 35, 82), (23, 21, 34): (8, 13, 53)}
HAIR = {(139, 78, 31): (57, 31, 37), (160, 94, 38): (81, 46, 45), (185, 113, 46): (100, 64, 63), (68, 28, 10): (26, 12, 15), (93, 35, 12): (40, 20, 24),
        (251, 210, 125): (143, 98, 81), (252, 194, 96): (126, 79, 64), (232, 154, 48): (100, 64, 63), (228, 181, 116): (126, 79, 64), (248, 223, 169): (165, 110, 81), (255, 209, 169): (143, 98, 81)}


def nightly(im, rolls=False):
    """The back of this sage was drawn grey with brown hair; from the side her
    cloak is the night sky and her hair is dark."""
    a = np.array(im)
    on = a[..., 3] > 0
    top = int(np.where(on[:, SIZE // 2 - 40:SIZE // 2 + 40].sum(1) > 24)[0].min())
    old = a.copy()
    rows, cols = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    mid = np.where(on[top:top + 20])[1].mean()
    for was, now in CLOAK.items():
        a[(old[..., :3] == was).all(-1) & on & (rows > top + (0 if rolls else 48))] = (*now, 255)
    brown = (old[..., :3] == (139, 78, 31)).all(-1).sum() > 300
    for was, now in HAIR.items() if brown else ():
        far = 24 if was[0] < 200 else 15  # farther out the gold is armour
        a[(old[..., :3] == was).all(-1) & on & (rows < top + 82) & (np.abs(cols - mid) < far)] = (*now, 255)
    return Image.fromarray(a)


def head_x(im):
    a = np.array(im)[..., 3] > 0
    top = np.where(a.any(1))[0][0]
    xs = np.where(a[top + 6:top + 34].any(0))[0]
    return (xs[0] + xs[-1]) / 2.0


def bottom(im):
    return int(np.where((np.array(im)[..., 3] > 0).any(1))[0][-1]) + 1


class Hero:
    def __init__(self, path):
        self.name = os.path.basename(path)[:-4]
        self.z = zipfile.ZipFile(path)
        self.burns = self.name.startswith("sovereign")
        self.shift = {}
        for way in WAYS[:3]:
            f = self.raw("idle", way)
            a = np.array(f[0])[..., 3] > 0
            low = bottom(f[0])
            xs = np.where(a[low - 16:low].any(0))[0]
            self.shift[way] = (int(round(SIZE / 2 - (xs[0] + xs[-1]) / 2.0)), FEET - int(np.median([bottom(i) for i in f])))
        self.tops = {way: min(np.where((np.array(f)[..., 3] > 0).any(1))[0][0] for f in self.clip("idle", way)) for way in WAYS[:3]}
        self.heads = {way: head_x(moved(self.raw("idle", way)[0], *self.shift[way])) for way in WAYS[:3]}

    def raw(self, name, way):
        names = [n for n in self.z.namelist() if n.endswith(".png")]
        for tag in ("%s2_%s/%s" % (name, way, way), "%s_%s/%s" % (name, way, way), "%s/%s" % (name, way)):
            found = sorted(n for n in names if "/animations/%s/" % tag in n and tag.split("/")[0] not in UNUSED.get(self.name, []))
            if found:
                break
        assert len(found) == 8, (self.name, name, way, len(found))
        fs = [clean(Image.open(io.BytesIO(self.z.read(n))), self.burns) for n in found]
        swap = dict(ROLL_BACK) if (name, way) == ("dodge", "north") else {}
        swap.update({int(k): v for k, v in INSTEAD.get(self.name, {}).get("%s/%s" % (name, way), {}).items()})
        if way == "north" and self.name in GILD:
            fs = [gild(f) for f in fs]
        if way == "north" and self.name == "sage_girl":
            fs = [nightly(f, name == "dodge") for f in fs]
        if self.name.startswith("sovereign50"):
            fs = [calm(f) for f in fs]
        if (self.name, name) == ("sovereign50_girl", "walk"):
            fs = [lined(f) for f in fs]
        out = []
        for i in range(8):
            n = swap.get(i, i)  # "raise:5" is a frame of another move
            out.append(self.raw(n.split(":")[0], way)[int(n.split(":")[1])] if isinstance(n, str) else fs[n])
        return out

    def clip(self, name, way):
        return [moved(f, *self.shift[way]) for f in self.raw(name, way)]

    def walk(self, way):
        fs = self.raw("front", "south") if way == "south" else self.raw("walk", way)
        goal = self.heads["south" if way == "south" else "north" if way == "north" else "east"] if way in self.heads else SIZE / 2
        dx = int(round(goal - np.mean([head_x(f) for f in fs])))
        dy = FEET - int(np.median([bottom(f) for f in fs]))
        return [moved(f, dx, dy) for f in fs]


def skin(im):
    a = np.array(im).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    r1 = np.maximum(r, 1)
    return (a[..., 3] > 0) & (r > 135) & (g / r1 > 0.52) & (g / r1 < 0.86) & (b / r1 > 0.40) & (b / r1 < 0.78) & (r - b > 38)


def reach(on, cx, cy, side=0, low=140, top=0):
    """The end of an outstretched arm: the part of the figure farthest from the
    chest, above the cloak and away from the head; on one side of it or on any."""
    ys, xs = np.where(on[:low])
    keep = (np.abs(xs - cx) > 20) | (ys < top)  # above the head there are only hands
    if side:
        keep &= (xs - cx) * side > 0
    xs, ys = xs[keep], ys[keep]
    if len(xs) == 0:
        return None, 0.0
    far = np.hypot(xs - cx, (ys - cy) * 1.0)
    n = far.argmax()
    d = float(far[n])
    near = np.hypot(xs - xs[n], ys - ys[n]) < 15  # the hand itself, not its fingertip
    return [float(xs[near].mean()), float(ys[near].mean())], d


REST = {"south": [[94.0, 146.0], [170.0, 146.0]], "north": [[88.0, 146.0], [166.0, 146.0]], "east": [[166.0, 148.0]]}
CHEST = {"south": [[122.0, 104.0], [134.0, 104.0]], "north": [[122.0, 104.0], [134.0, 104.0]], "east": [[148.0, 104.0]]}


GROUND = {"south": [[136.0, 236.0]], "north": [[102.0, 234.0]], "east": [[162.0, 234.0]]}  # a hand laid on it


def find_hands(fs, way, move, head, top, kneels, known=None):
    """[[x, y], ...] for each frame, and the frame in which the spell leaves."""
    on = [np.array(f)[..., 3] > 0 for f in fs]
    cy = 92.0
    if move == "throw" and way == "south":  # the palm comes at us: the largest piece of skin before the chest
        out = []
        for f in fs:
            spots = [(np.mean([q[0] for q in p]), np.mean([q[1] for q in p]), len(p)) for p in parts(skin(f)) if len(p) > 30]
            front = [q for q in spots if q[1] > 74 and q[1] < 125 and q[2] > 200]
            back = [q for q in spots if q[0] < head - 14 and q[1] < 125]
            out.append((max(front, key=lambda q: q[2]), 1) if front else (min(back, key=lambda q: q[1]), 0) if back else ((104.0, 84.0, 0), 0))
        go = next((i for i in range(2, 6) if out[i][1]), 3)
        return [[[float(q[0]), float(q[1])]] for q, _ in out], go
    sides = (-1, 1) if way != "east" else (1,) if move in ("throw", "channel") else (0,)
    ends = [[reach(o, head, cy, k, 140, top if way == "east" or move == "throw" else 0) for k in sides] for o in on]
    if move == "throw":
        out = [[max(e, key=lambda q: q[1])] for e in ends]
        size = [o[0][1] for o in out]
        first = out[0][0][0] or [104.0, 84.0]
        size = [n if way == "east" or o[0][0] is None else n + 0.4 * abs(o[0][0][0] - first[0]) for n, o in zip(size, out)]
        before = [75.0, 76.0] if way == "east" else None
    else:
        out = ends
        size = [min(q[1] for q in o) if move == "channel" and way != "east" else max(q[1] for q in o) for o in out]
        if move in ("raise", "ultimate"):  # how high, not how far
            size = [cy - min([q[0][1] for q in o if q[0]] or [cy]) for o in out]
        before = None
    goal = min(size[:3]) + 0.82 * (max(size) - min(size[:3]))
    go = known if known is not None else next((i for i in range(1, 7) if size[i] >= goal), 3)
    hands = []
    for i, o in enumerate(out):
        got = [q[0] for q in o if q[0]]
        if i < go:
            got = [before if i else [100.0, 86.0]] if before else got if move == "throw" and got else (GROUND if kneels else CHEST if move in ("channel", "ultimate") else REST)[way]
        elif not got:
            got = REST[way]
        hands.append(got)
    return hands, go


def hem(f):
    """The row where the clothes end and only the boots are left."""
    a = np.array(f)[..., 3] > 0
    wide = np.array([np.where(r)[0][-1] - np.where(r)[0][0] if r.any() else 0 for r in a[170:FEET]])
    return int(170 + np.where(wide > 0.62 * wide.max())[0].max()) - 2


def spread(on, by):
    """Each dot grown by so many to every side."""
    for _ in range(by):
        p = np.pad(on, 1)
        on = np.logical_or.reduce([p[1 + y:p.shape[0] - 1 + y, 1 + x:p.shape[1] - 1 + x] for y in (-1, 0, 1) for x in (-1, 0, 1)])
    return on


def boots(a, cut):
    """Only the boots below the hem. The casting body has its own clothes above
    them, so the walk's hem would hang loose between the feet. Where cloth
    hung over a boot, the boot goes on up to the hem."""
    a[:cut] = 0
    c = a[..., :3].astype(int)
    seen = a[..., 3] > 0
    top, low = c.max(2), c.min(2)
    cloth = seen & ((top > 105) | ((top - low > 34) & (top > 58)) | (c[..., 2] - c[..., 0] > 32))
    dark = seen & ~cloth
    thick = spread(~spread(~dark, 1), 1)
    boot = spread(thick, 1) & dark
    for lump in parts(boot):  # small bits right under the hem are folds of the robe
        if len(lump) < 30 or (len(lump) < 70 and max(y for x, y in lump) < cut + 9):
            for x, y in lump:
                boot[y, x] = False
    boot |= seen & ~spread(~spread(boot, 2), 2)  # the light spots on the leather
    sole = cloth & spread(boot, 2)
    sole[:FEET - 6] = False
    out = np.where((boot | sole)[..., None], a, 0)
    for x in np.where(boot.any(0))[0]:
        y = np.where(boot[:, x])[0].min()
        up = y
        while up > cut and cloth[up - 1, max(0, x - 1):x + 2].any() | (up < y and seen[up - 1, x]):
            up -= 1
        if up < y:
            out[up:y, x] = a[min(y + 2, 255) if boot[min(y + 2, 255), x] else y, x]
    return out


def game(p):
    return [round((p[0] - SIZE / 2.0) / DOTS, 1), round((p[1] - FEET) / DOTS, 1)]


def make(path, target):
    h = Hero(path)
    folder = os.path.join(target, h.name)
    os.makedirs(folder, exist_ok=True)
    cut = HEM.get(h.name) or [hem(h.clip("idle", way)[0]) for way in WAYS[:3]]
    note = {"hem": cut}
    base = Image.new("RGBA", (16 * WIDE, 5 * SIZE))
    below = Image.new("RGBA", (8 * SIZE, 3 * SIZE))
    lost = 0
    for row, way in enumerate(WAYS):
        fs = (h.clip("idle", way) if row < 3 else [None] * 8) + h.walk(way)
        for i, f in enumerate(fs):
            if f is None:
                continue
            c = f.crop(((SIZE - WIDE) // 2, 0, (SIZE + WIDE) // 2, SIZE))
            lost = max(lost, int((np.array(f)[..., 3] > 0).sum() - (np.array(c)[..., 3] > 0).sum()))
            base.paste(c, (i * WIDE, row * SIZE))
            if row < 3 and i > 7:
                a = boots(np.array(f), cut[row])
                below.paste(Image.fromarray(a), ((i - 8) * SIZE, row * SIZE))
    base.save(os.path.join(folder, "base.png"), optimize=True)
    below.save(os.path.join(folder, "legs.png"), optimize=True)
    rows = []
    for name in ("dodge", "throw", "raise", "channel", "cast"):
        sheet = Image.new("RGBA", (8 * SIZE, 3 * SIZE))
        move = MOVES.get(name)
        if move:
            note[move] = {"go": [], "hands": []}
        for row, way in enumerate(WAYS[:3]):
            fs = h.clip(name, way)
            for i, f in enumerate(fs):
                sheet.paste(f, (i * SIZE, row * SIZE))
            if not move:
                continue
            hands, go = find_hands(fs, way, move, h.heads[way], h.tops[way] - 9, name == "cast" and h.name[0] in "ns" and not h.name.startswith("sage"), FIX.get(h.name, {}).get("%s/%s" % (name, way), {}).get("go"))
            for k, v in FIX.get(h.name, {}).get("%s/%s" % (name, way), {}).items():
                if k == "go":
                    go = v
                else:
                    hands[int(k)] = v
            note[move]["go"].append(go)
            note[move]["hands"].append([[game(p) for p in o] for o in hands])
            strip = Image.new("RGB", (8 * SIZE, SIZE), (70, 100, 60))
            d = ImageDraw.Draw(strip)
            for i, f in enumerate(fs):
                strip.paste(f, (i * SIZE, 0), f)
                if i == go:
                    d.rectangle((i * SIZE + 2, 2, (i + 1) * SIZE - 3, SIZE - 3), outline=(255, 230, 80), width=5)
                for x, y in hands[i]:
                    d.ellipse((i * SIZE + x - 11, y - 11, i * SIZE + x + 11, y + 11), outline=(255, 0, 200), width=4)
            d.text((4, 4), "%s %s/%s" % (h.name, name, way), fill=(255, 255, 255))
            rows.append(strip)
        files = {"dodge": ["dodge"], "cast": ["skill_ultimate"]}.get(name, ["skill_" + name])
        for file in files:
            sheet.save(os.path.join(folder, file + ".png"), optimize=True)
    print(h.name, "shift", h.shift, "hem", cut, "cut off", lost, {m: note[m]["go"] for m in MOVES.values()}, flush=True)
    return h.name, note, rows


def main(source, target, data, picture=""):
    known = json.load(open(data)) if os.path.exists(data) else {}
    for path in sorted(glob.glob(os.path.join(source, "*.zip"))) if os.path.isdir(source) else [source]:
        name, note, rows = make(path, target)
        known[name] = note
        if picture:
            o = Image.new("RGB", (8 * SIZE, SIZE * len(rows)))
            for i, r in enumerate(rows):
                o.paste(r, (0, i * SIZE))
            o.resize((o.width * 5 // 8, o.height * 5 // 8), Image.LANCZOS).save(picture % name if "%s" in picture else picture)
    json.dump(known, open(data, "w"), separators=(",", ":"), sort_keys=True)


if __name__ == "__main__":
    main(*sys.argv[1:])
