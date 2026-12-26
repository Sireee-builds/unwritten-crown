"""The Straw King who climbs from his pole at the Harvest Feast (PixelLab drew him and moved him).

    python3 tools/make_straw_king.py

Reads hero_source/contests/straw_king/*.png, nine drawings of 256x256 side by side, writes
assets/foes/straw_king.png and data/enemies/straw_king.json, and the figure on the square,
assets/environments/festivals/straw_king.png. How strong he is depends on the hero:
scripts/enemies/straw_king.gd.
"""
import json, math, os, random
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(HERE, "hero_source/contests/straw_king")
SIDE, FOOT, MIDDLE, OUT = 256, 240, 122, 2  # his feet stand on row 240; edge between drawings
# which drawings each movement uses: without the one a drawn swing hides, and the torn last one
CLIPS = {"stand": range(8), "walk": range(8), "attack1": [0, 1, 2, 4, 5, 6, 7, 8], "slam": [0, 1, 2, 3, 4, 5, 6, 7, 0],
         "leap": [0, 1, 2, 3, 4, 6, 7, 8], "cast": range(9), "death": range(8)}
NAMES = {"attack1": "cut"}
SCALE = 0.51
foe = [e for e in json.load(open(os.path.join(HERE, "data/enemies/kingdom.json")))["enemies"] if e["id"] == "cursed_scarecrow"][0]


def clean(im):
    """Without the crumbs that float around him."""
    a = np.asarray(im).copy()
    a[a[..., 3] < 40] = 0
    parts, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    size = np.bincount(parts.ravel())
    a[size[parts] < 40] = 0
    return Image.fromarray(a)


cells, seen = [], {}
clips = {}
x = y = OUT
row = 0
for clip, which in CLIPS.items():
    strip = Image.open(os.path.join(FROM, NAMES.get(clip, clip) + ".png")).convert("RGBA")
    for i in which:
        if (clip, i) not in seen:
            im = clean(strip.crop((i * SIDE, 0, (i + 1) * SIDE, SIDE)))
            box = im.getbbox()
            im = im.crop(box)
            if x + im.width + OUT > 1600:
                x, y, row = OUT, y + row + OUT, 0
            cells.append((im, x, y))
            seen[clip, i] = [x, y, im.width, im.height, box[0] - MIDDLE, box[1] - FOOT]
            x += im.width + OUT
            row = max(row, im.height)
        clips.setdefault(clip, []).append(seen[clip, i])
big = Image.new("RGBA", (1600, y + row + OUT))
for im, x, y in cells:
    big.paste(im, (x, y))
big.save(os.path.join(HERE, "assets/foes/straw_king.png"), optimize=True)
king = {k: v for k, v in foe.items() if k not in ("land", "ends")}
king.update(_comment="Written by tools/make_straw_king.py.", id="straw_king", name="The Straw King", title="The Straw King", sheet="res://assets/foes/straw_king.png", clips=clips,
            stood=-clips["stand"][0][5], scale=SCALE, tall=round(-clips["stand"][0][5] * SCALE), radius=15, level=[1, 80], chase_speed=74, detect=900, leash=2000, attack_range=190, cooldown=0.9, voice_pitch=0.62, loot=[],
            moves=[
                {"clip": "attack1", "hit": 3, "kind": "cut", "reach": 62, "range": [0, 56], "fx": "slash", "power": 1.0, "arc": 130, "windup": 0.55},
                {"clip": "slam", "hit": 4, "kind": "slam", "radius": 74, "range": [0, 84], "fx": "straw", "power": 1.2, "windup": 0.85, "rest": 5.0},
                {"clip": "leap", "hit": 5, "kind": "leap", "speed": 330, "seconds": 0.4, "lands": 50, "after": "straw", "fx": "dust", "power": 1.1, "range": [70, 190], "windup": 0.6, "rest": 3.0},
                {"clip": "cast", "hit": 5, "kind": "shot", "count": 5, "spread": 0.26, "speed": 165, "fx": "feather", "power": 0.7, "range": [60, 190], "windup": 0.6, "rest": 4.0},
                {"clip": "cast", "hit": 5, "kind": "rain", "count": 5, "radius": 34, "fx": "straw", "power": 0.9, "range": [0, 190], "windup": 0.8, "rest": 7.0, "stage": 1}])
json.dump(king, open(os.path.join(HERE, "data/enemies/straw_king.json"), "w"), separators=(",", ":"))
print(big.size, os.path.getsize(os.path.join(HERE, "assets/foes/straw_king.png")) // 1024, "KB", {k: len(v) for k, v in clips.items()})

# the figure on the square and its empty pole, both cut alike, four times as fine as the ground
def twice(a):
    """Scale2x: twice the size with clean slants instead of stairs."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
    up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    same = lambda x, y: (x == y).all(-1, keepdims=True)
    out = np.repeat(np.repeat(a, 2, 0), 2, 1)
    out[::2, ::2] = np.where(same(up, left) & ~same(up, right) & ~same(left, down), up, a)
    out[::2, 1::2] = np.where(same(up, right) & ~same(up, left) & ~same(right, down), up, a)
    out[1::2, ::2] = np.where(same(down, left) & ~same(down, right) & ~same(left, up), down, a)
    out[1::2, 1::2] = np.where(same(down, right) & ~same(down, left) & ~same(right, up), down, a)
    return out


def bedded(im):
    """The heap he was drawn on goes: the post stands in the ground, loose straw lies around it."""
    a = np.asarray(im).copy()
    high, wide = a.shape[:2]
    top = high - 62  # above this row there is only the post
    post = np.where(a[top - 12, :, 3] > 128)[0]
    left, right = post.min(), post.max()
    foot = high - 30
    yy, xx = np.mgrid[0:high, 0:wide]
    a[(yy > top - 14) & ((xx < left) | (xx > right))] = 0
    a[yy > foot] = 0
    wood = a[top - 60:top - 14, left:right + 1]  # its lower end was hidden by the heap
    for y in range(top - 14, foot + 1):
        a[y, left:right + 1] = wood[(y - top + 14) % wood.shape[0]]
        a[y, left:right + 1, :3] = (a[y, left:right + 1, :3] * (1.0 - 0.45 * (y - top + 14) / (foot - top + 14))).astype("uint8")
    middle = (left + right) / 2.0
    out = Image.new("RGBA", im.size)
    far = np.sqrt(((xx - middle) / 88.0) ** 2 + ((yy - foot + 2) / 25.0) ** 2)
    shade = np.zeros_like(a)
    shade[..., :3] = (12, 9, 7)
    shade[..., 3] = (np.clip(1.0 - far, 0, 1) ** 0.8 * 225).astype("uint8")
    out.alpha_composite(Image.fromarray(shade))
    dice = random.Random(8)
    colours = [(92, 72, 38), (120, 95, 50), (146, 117, 62), (170, 140, 80), (74, 57, 32)]

    def straw(d, x, y, long):
        lean = dice.uniform(-0.45, 0.45) + (0.0 if dice.random() < 0.8 else 0.7)
        x2, y2 = x + long * math.cos(lean), y + long * 0.5 * math.sin(lean)
        d.line((x, y + 2, x2, y2 + 2), fill=(14, 10, 8, 120), width=2)
        d.line((x, y, x2, y2), fill=dice.choice(colours) + (235,), width=2)

    for behind in (True, False):
        layer = Image.new("RGBA", im.size)
        d = ImageDraw.Draw(layer)
        for _ in range(70 if behind else 95):
            r = abs(dice.gauss(0, 0.52))
            w = dice.uniform(0, 2 * math.pi)
            x, y = middle + math.cos(w) * r * 120, foot - 2 + math.sin(w) * r * 26
            if (y < foot - 2) == behind and y < high - 5:
                straw(d, x - 8, y, dice.uniform(10, 24))
        if not behind:  # a few lean against the post and hide where it goes in
            for _ in range(16):
                x = dice.uniform(left - 6, right + 2)
                straw(d, x - 5, foot + dice.uniform(-5, 5), dice.uniform(10, 18))
        if behind:
            out.alpha_composite(layer)
            out.alpha_composite(Image.fromarray(a))
        else:
            out.alpha_composite(layer)
    return out


statue = Image.open(os.path.join(FROM, "statue.png")).convert("RGBA")
box = statue.getbbox()
for name, out in (("statue", "straw_king"), ("pole", "straw_king_pole")):
    im = Image.open(os.path.join(FROM, name + ".png")).convert("RGBA").crop(box)
    im = Image.fromarray(twice(twice(np.asarray(im)))).resize((round(im.width * 2.3), round(im.height * 2.3)), Image.LANCZOS)
    im = bedded(im)
    im.save(os.path.join(HERE, "assets/environments/festivals", out + ".png"), optimize=True)
    print(out, im.size)
