"""Doors for the castle's hallways, and what one sees through the one at the far end.

    python3 tools/make_castle_doors.py   ->  assets/environments/kingdom/props/castle_*.png

The doors are built from the boards, bands and rings of the castle's painted front
gate (castle_front.png) and stand back inside the painted arches: nothing of them
lies on the stone, the arch throws its shadow on them, and the sill runs in front.
They are strips of FRAMES pictures, from shut to open.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

from make_castle_hall import blue

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOMS = os.path.join(ROOT, "assets", "codex", "interiors")
THINGS = os.path.join(ROOT, "assets", "codex", "furniture")
OUT = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
FRAMES = 8
# the doorways, in pixels of the hallway's painting: left, top, right, bottom
THRONE = (456, 160, 824, 440)
STAIRS = (108, 204, 282, 416)
FLOOR = 411  # where the doors stand, behind the sill


class Gate:
    """The parts of the painted front gate, all from its left half."""

    def __init__(self):
        self.im = Image.open(os.path.join(OUT, "castle_front.png")).convert("RGB")
        self.edge = self.cut(318, 640, 336, 690)
        rows = np.concatenate([np.asarray(self.cut(372, y, 462, y + 40)) for y in (648, 716, 895)]).astype(np.float32)
        self.boards = np.median(rows, 0)  # two of them, seen from above: the same all the way down
        self.stile = self.cut(497, 420, 516, 1200)
        self.band = [self.gold(330, 574, 372, 642), self.gold(372, 574, 462, 642), self.gold(462, 574, 496, 642)]
        self.ring = self.gold(398, 764, 492, 890)

    def gold(self, *box):
        """Only what is golden there, with its dark outline."""
        ring = np.asarray(self.cut(*box)).astype(int)
        gold = (ring[..., 0] - ring[..., 2] > 70) & (ring[..., 1] > 62)
        lab, n = ndimage.label(gold)
        size = ndimage.sum(gold, lab, range(1, n + 1))
        gold = ndimage.binary_closing(np.isin(lab, 1 + np.nonzero(size > 24)[0]), iterations=1)
        return Image.fromarray(np.dstack([ring, ndimage.binary_dilation(gold, iterations=2) * 255]).astype(np.uint8))

    def cut(self, x0, y0, x1, y1):
        return self.im.crop((508 + x0 // 2, 532 + y0 // 2, 508 + x1 // 2, 532 + y1 // 2))

    def leaf(self, w, h, bands, ring):
        """The left half of a door; its hinges are on the left."""
        out = Image.new("RGB", (w, h))
        inner = w - self.stile.width
        grain = np.random.default_rng(3).normal(0, 1, (h, inner))
        grain = ndimage.gaussian_filter(grain, (5, 0.5)) * 26 + ndimage.gaussian_filter(np.random.default_rng(4).normal(0, 1, (h, inner)), 0.7) * 5
        wood = np.tile(self.boards, (inner // len(self.boards) + 1, 1))[None, :inner]
        wood = wood * (1 + grain[..., None] / 100)
        for y in bands:  # the shadow under each band
            wood[y + 24:y + 32] *= np.linspace(0.62, 1, 8)[:, None, None]
        out.paste(Image.fromarray(wood.clip(0, 255).astype(np.uint8)), (0, 0))
        for n, y in enumerate(range(0, h, self.edge.height)):
            out.paste(self.edge if n % 2 == 0 else self.edge.transpose(Image.FLIP_TOP_BOTTOM), (0, y))
        a, bar, b = self.band
        for y in bands:
            for x in range(6 + a.width, inner - b.width, bar.width):
                out.paste(bar, (x, y), bar)
            out.paste(a, (6, y), a)
            out.paste(b, (inner - b.width, y), b)
        out.paste(self.stile.crop((0, 0, self.stile.width, h)), (inner, 0))
        out.paste(self.ring, (inner - self.ring.width - 4, ring), self.ring)
        return out.convert("RGBA")


def warp(im, quad, size):
    """The picture with its four corners (from the top left, clockwise) at `quad`."""
    w, h = im.size
    rows, want = [], []
    for (X, Y), (x, y) in zip(quad, ((0, 0), (w, 0), (w, h), (0, h))):
        rows += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]
        want += [x, y]
    return im.transform(size, Image.PERSPECTIVE, np.linalg.solve(np.array(rows, float), np.array(want, float)), Image.BICUBIC)


def shaded(hole):
    """How much light reaches what stands back in this opening: the arch above and
    the posts beside it throw a shadow."""
    ys = np.arange(hole.shape[0])[:, None]
    top = np.where(hole.any(0), hole.argmax(0), 0)[None]
    under = np.clip((ys - top) / 34, 0, 1)
    xs = np.nonzero(hole.any(0))[0]
    x = np.arange(hole.shape[1])[None]
    side = np.clip(np.minimum(x - xs[0], xs[-1] - x) / 16, 0, 1)
    rim = ndimage.distance_transform_edt(hole) <= 2.0
    return np.where(rim, 0.1, (0.36 + 0.64 * under ** 0.8) * (0.55 + 0.45 * side))


def door(leaf, hole, least, rise):
    """Both halves, swinging inwards inside the opening. `least`: what is left of
    their width when open; `rise`: how far the free edge moves up, being further off."""
    h, w = hole.shape
    x = np.nonzero(hole.any(0))[0]
    y = np.nonzero(hole.any(1))[0]
    foot, half = y[-1] + 1, leaf.width
    light = shaded(hole)
    strip = Image.new("RGBA", (w * FRAMES, h))
    for f in range(FRAMES):
        t = f / (FRAMES - 1)
        t = t * t * (3 - 2 * t)
        across = half * (1 - (1 - least) * t)
        one = warp(leaf, ((0, 0), (across, rise * t * 0.6), (across, leaf.height - rise * t), (0, leaf.height)), leaf.size)
        both = Image.new("RGBA", (w, h))
        both.alpha_composite(one, (int(x[0]), int(foot - leaf.height)))
        both = Image.alpha_composite(both, both.transpose(Image.FLIP_LEFT_RIGHT)) if (x[0] + x[-1]) == w - 1 else both
        a = np.asarray(both).astype(np.float32)
        a[..., :3] *= (light * (1 - 0.45 * t))[..., None] * 0.94
        low = np.clip((foot - np.arange(h)) / 7, 0.35, 1)[:, None, None]  # where it meets the floor
        a[..., :3] *= low
        if f == 0:
            a[:, w // 2 - 1:w // 2 + 1, :3] *= 0.3
        a[..., 3] = np.where(hole, a[..., 3], 0)
        strip.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (f * w, 0))
    return strip


def throne_hole(hall):
    """The doorway at the far end: its black, and what the painted leaves covered."""
    x0, y0, x1, y1 = THRONE
    part = np.asarray(hall.crop(THRONE).convert("L"))
    lab, _n = ndimage.label(part < 24)
    hole = lab == lab[140, (x1 - x0) // 2]
    hole = ndimage.binary_opening(ndimage.binary_fill_holes(hole), iterations=2)
    hole[:, :60] = hole[:, -60:] = False
    hole[199 - y0:, 10:86] = True
    hole |= hole[:, ::-1]
    hole[FLOOR - y0:] = False
    return hole


def stair_hole():
    x0, y0, x1, y1 = STAIRS
    ys, xs = np.mgrid[y0:y1, x0:x1]
    dx = np.clip(np.abs(xs - (x0 + x1 - 1) / 2) / 82.0, 0, 1)
    return (np.abs(xs - (x0 + x1 - 1) / 2) < 82) & (ys >= 266 - 57 * np.sqrt(1 - dx ** 2)) & (ys < FLOOR)


def doorway(hall, hole, room, things):
    """The far doorway without its painted leaves: the next room shows in it, and the
    sill runs from post to post."""
    x0, y0, x1, y1 = THRONE
    w, h = x1 - x0, y1 - y0
    far = room.convert("RGBA")
    for name, x, y in things:
        im = Image.open(os.path.join(THINGS, name + ".png")).convert("RGBA")
        far.alpha_composite(im, (x * 4 - im.width // 2, y * 4 - im.height))
    far = far.crop((896 - w, 330, 896 + w, 330 + 2 * (FLOOR - y0))).resize((w, FLOOR - y0), Image.LANCZOS).convert("RGB")
    a = np.zeros((h, w, 4), np.float32)
    ys, xs = np.mgrid[0:FLOOR - y0, 0:w]
    gloom = np.clip(0.36 + 0.5 * ys / (FLOOR - y0), 0, 1) * np.clip(1.2 - np.abs(xs - w / 2) / 190, 0.3, 1)
    a[:FLOOR - y0, :, :3] = np.asarray(far) * gloom[..., None]
    a[..., :3] *= shaded(hole)[..., None]
    a[..., 3] = hole * 255
    sill = np.asarray(hall.crop((556, FLOOR, 636, 434))).astype(np.float32)
    for x, piece in ((10, sill), (w - 10 - 80, sill[:, ::-1])):
        a[FLOOR - y0:434 - y0, x:x + 80, :3] = piece
        a[FLOOR - y0:434 - y0, x:x + 80, 3] = 255
    a[FLOOR - y0:FLOOR - y0 + 5, 10:w - 10, :3] *= np.linspace(0.45, 1, 5)[:, None, None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def main():
    hall = Image.open(os.path.join(ROOT, "hero_source", "castle", "castle_hall.png")).convert("RGB")
    gate = Gate()
    hole = throne_hole(hall)
    wide = int(np.count_nonzero(hole.any(0)))
    great = door(gate.leaf(wide // 2, FLOOR - 162, (52, 176), 88), hole, 0.3, 22)
    arch = stair_hole()
    wide = int(np.count_nonzero(arch.any(0)))
    small = door(gate.leaf(wide // 2, FLOOR - 208, (50, 146), 76), arch, 0.24, 13)
    throne = doorway(hall, hole, Image.open(os.path.join(ROOMS, "room_throne.png")), [("kings_throne", 224, 138)])
    bed = doorway(hall, hole, Image.open(os.path.join(ROOMS, "room_royal_bed.png")), [])
    for name, im in {"castle_door": great, "castle_door_upper": blue(great), "castle_stair_door": small, "castle_stair_door_upper": blue(small),
                     "castle_view": throne, "castle_view_upper": bed}.items():
        im.save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
