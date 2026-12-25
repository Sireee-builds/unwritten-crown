"""Doors for the castle's hallways, the carpet that runs through the openings at
their sides, and what one sees through the door at the far end. All of it is made
from the painting of the hallway itself, so that it fits.

    python3 tools/make_castle_doors.py   ->  assets/environments/kingdom/props/castle_*.png

The doors are strips of FRAMES pictures, from shut to open.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from make_upper_hall import blue

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOMS = os.path.join(ROOT, "assets", "codex", "interiors")
THINGS = os.path.join(ROOT, "assets", "codex", "furniture")
OUT = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
FRAMES = 8
# where the doors hang, in pixels of the painting: left, top, right, bottom
THRONE = (464, 160, 818, 436)
STAIRS = (110, 204, 282, 416)
GOLD = [(74, 40, 14), (214, 146, 44), (246, 196, 88), (150, 92, 26)]


def framed(im, box, edge=3):
    """A golden border, light on top and dark below."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    for i, c in enumerate(GOLD[:edge + 1]):
        d.rectangle([x0 + i, y0 + i, x1 - i, y1 - i], outline=c + (255,))
    return im


def ring(im, x, y, r):
    d = ImageDraw.Draw(im)
    d.ellipse([x - 5, y - r - 4, x + 5, y - r + 6], fill=GOLD[1], outline=GOLD[0])
    d.ellipse([x - r, y - r, x + r, y + r], outline=GOLD[0], width=5)
    d.ellipse([x - r + 1, y - r + 1, x + r - 1, y + r - 1], outline=GOLD[2], width=3)


def cloth_leaf(hall, w, h):
    """Half of the throne room's door: the red of the carpet with its golden tree."""
    tree = hall.crop((552, 640, 728, 640 + h - 24)).resize((w - 20, h - 24), Image.LANCZOS)
    leaf = Image.new("RGBA", (w, h), GOLD[0] + (255,))
    leaf.paste(tree, (10, 12))
    framed(leaf, (0, 0, w - 1, h - 1))
    return framed(leaf, (7, 9, w - 8, h - 10), 2)


def oak_leaf(planks, w, h):
    """Half of a stair door: oak boards with golden bands."""
    wood = planks.crop((1180, 660, 1180 + h, 660 + w)).rotate(90, expand=True).resize((w, h), Image.LANCZOS).convert("RGB")
    a = np.asarray(wood).astype(np.float32) * np.array([1.0, 0.92, 0.84])
    leaf = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(leaf)
    for y in (int(h * 0.42), int(h * 0.82)):
        d.rectangle([0, y - 7, w, y + 7], fill=GOLD[0] + (255,))
        d.rectangle([0, y - 5, w, y + 5], fill=GOLD[3] + (255,))
        d.rectangle([0, y - 5, w, y - 3], fill=GOLD[2] + (255,))
        for x in range(12, w - 6, 20):
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=GOLD[2] + (255,), outline=GOLD[0] + (255,))
    return framed(leaf, (0, 0, w - 1, h - 1), 2)


def warp(im, quad, size):
    """The picture with its four corners (from the top left, clockwise) at `quad`."""
    w, h = im.size
    rows, want = [], []
    for (X, Y), (x, y) in zip(quad, ((0, 0), (w, 0), (w, h), (0, h))):
        rows += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]
        want += [x, y]
    return im.transform(size, Image.PERSPECTIVE, np.linalg.solve(np.array(rows, float), np.array(want, float)), Image.BICUBIC)


def door(leaf, box, arch, least, rise, handle):
    """Both halves, swinging inwards. `arch`: how much lower the opening is at its
    sides; `least`: what is left of the width when open; `rise`: by how much the
    free edge moves up, being further away."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    half = w // 2
    xs = np.arange(half)
    top = arch(1 - (xs + 0.5) / half) * h  # from the hinge to the middle
    cut = np.asarray(leaf).copy()
    ys = np.arange(h)[:, None]
    cut[..., 3] = np.where(ys >= top[None], 255, 0)
    near = (ys >= top[None]) & (ys < top[None] + 5)  # the border follows the arch
    cut[near] = np.array(GOLD[1] + (255,))
    cut[(ys >= top[None]) & (ys < top[None] + 2)] = np.array(GOLD[0] + (255,))
    left = Image.fromarray(cut)
    ring(left, half - 24, int(h * handle), 11)
    strip = Image.new("RGBA", (w * FRAMES, h))
    for f in range(FRAMES):
        t = f / (FRAMES - 1)
        t = t * t * (3 - 2 * t)
        across = half * (1 - (1 - least) * t)
        up, down = rise * t, rise * t
        one = warp(left, ((0, 0), (across, down * 0.6), (across, h - up), (0, h)), (w, h))
        a = np.asarray(one).astype(np.float32)
        a[..., :3] *= 1 - 0.42 * t  # turning away from the lamps
        one = Image.fromarray(a.astype(np.uint8))
        both = Image.new("RGBA", (w, h))
        both.alpha_composite(one)
        both.alpha_composite(one.transpose(Image.FLIP_LEFT_RIGHT))
        if f == 0:
            ImageDraw.Draw(both).line([(half, 0), (half, h)], fill=(30, 14, 10, 255), width=2)
            whole = np.asarray(both).copy()
            whole[..., 3] = np.where(ys >= np.concatenate([top, top[::-1]])[None], whole[..., 3], 0)
            both = Image.fromarray(whole)
        strip.paste(both, (f * w, 0))
    return strip


def view(hall, room, things):
    """What is behind the open door: the black of the painting shows the next room."""
    dark = np.asarray(hall.crop((520, 150, 760, 420)).convert("L")) < 16
    mask = Image.fromarray((dark * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    far = room.convert("RGBA")
    for name, x, y in things:
        im = Image.open(os.path.join(THINGS, name + ".png")).convert("RGBA")
        far.alpha_composite(im, (x * 4 - im.width // 2, y * 4 - im.height))
    far = far.crop((896 - 240, 330, 896 + 240, 870)).resize((240, 270), Image.LANCZOS)
    a = np.asarray(far.convert("RGB")).astype(np.float32)
    ys, xs = np.mgrid[0:270, 0:240]
    shade = np.clip(0.34 + 0.5 * ys / 270, 0, 1) * np.clip(1.15 - np.abs(xs - 120) / 150, 0.25, 1)
    out = Image.fromarray((a * shade[..., None]).clip(0, 255).astype(np.uint8)).convert("RGBA")
    out.putalpha(mask)
    return out


def way(hall):
    """The carpet of a side opening, carried on through the wall: 44 game pixels of it."""
    piece = hall.crop((56, 1034, 98, 1184))
    out = Image.new("RGBA", (176, 150))
    for x in range(0, 176, 42):
        out.paste(piece if x // 42 % 2 == 0 else piece.transpose(Image.FLIP_LEFT_RIGHT), (x, 0))
    a = np.asarray(out).copy()
    lit = a[..., 0].astype(int) - a[..., 2] > 50  # the cloth and its gold, not the floor beside it
    rows = np.nonzero(lit.mean(1) > 0.6)[0]
    a[:rows[0]] = 0
    a[rows[-1] + 1:] = 0
    out = Image.fromarray(a)
    d = ImageDraw.Draw(out)
    for i, c in enumerate([GOLD[0], GOLD[1], GOLD[2], GOLD[1], GOLD[3], GOLD[0]]):  # its end, in the room
        d.rectangle([i * 2, rows[0], i * 2 + 1, rows[-1]], fill=c + (255,))
    return out


def main():
    hall = Image.open(os.path.join(ROOMS, "castle_hall.png")).convert("RGB")
    planks = Image.open(os.path.join(ROOMS, "room_shop.png")).convert("RGB")
    w, h = (THRONE[2] - THRONE[0]) // 2, THRONE[3] - THRONE[1]
    great = door(cloth_leaf(hall, w, h), THRONE, lambda u: 0.145 * u ** 2, 0.42, 26, 0.6)
    w, h = (STAIRS[2] - STAIRS[0]) // 2, STAIRS[3] - STAIRS[1]
    small = door(oak_leaf(planks, w, h), STAIRS, lambda u: (1 - np.sqrt(np.clip(1 - u ** 2, 0, 1))) * 0.41, 0.2, 14, 0.62)
    throne = view(hall, Image.open(os.path.join(ROOMS, "room_throne.png")), [("kings_throne", 224, 138)])
    bed = view(hall, Image.open(os.path.join(ROOMS, "room_royal_bed.png")), [])
    for name, im in {"castle_door": great, "castle_door_upper": blue(great), "castle_stair_door": small, "castle_view": throne, "castle_view_upper": bed,
                     "castle_way": way(hall), "castle_way_upper": blue(way(hall))}.items():
        im.save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
