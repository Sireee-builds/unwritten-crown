"""The carpet of the castle's two hallways, woven in one piece: the long one and the
two across are a double plus sign with a single border that turns every corner, and
the arms run on through the side openings into the rooms. Upstairs it is blue.

    python3 tools/make_castle_hall.py
      ->  assets/codex/interiors/castle_hall.png, castle_hall_upper.png   (from hero_source/castle/castle_hall.png)
          assets/environments/kingdom/props/castle_way*.png               (what lies beyond the walls)

Drawn in stitches of 2 x 2 pixels, like the paintings around it.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "codex", "interiors")
PROPS = os.path.join(ROOT, "assets", "environments", "kingdom", "props")
LEFT, TOP, W, H = -116, 432, 1512, 2100  # of the whole carpet, in pixels of the hallway's painting
MIDDLE = 640
LONG = (508, 434, 772, 2532)
ACROSS = [(1036, 1182), (1840, 1986)]  # from y to y
DOOR = (552, 2516, 730, 2560)  # the way out is cut into its end
WAY = 200  # how much of each arm lies beyond the painting, and a little over it
BORDER = 14  # stitches
FINE = 6
GOLDEN = [(122, 62, 16), (196, 122, 34), (232, 162, 52), (255, 212, 108)]


def shape():
    im = Image.new("L", (W, H))
    d = ImageDraw.Draw(im)
    d.rectangle([LONG[0] - LEFT, LONG[1] - TOP, LONG[2] - LEFT - 1, LONG[3] - TOP - 1], fill=1)
    for y0, y1 in ACROSS:
        d.rectangle([0, y0 - TOP, W, y1 - TOP - 1], fill=1)
    d.rectangle([DOOR[0] - LEFT, DOOR[1] - TOP, DOOR[2] - LEFT - 1, H], fill=0)
    return np.asarray(im)[::2, ::2] > 0


def runs(a):
    """For each stitch, how far the cloth reaches to its nearer end along the row."""
    out = np.zeros(a.shape, int)
    n = np.zeros(a.shape[0], int)
    for x in range(a.shape[1]):
        n = np.where(a[:, x], n + 1, 0)
        out[:, x] = n
    n[:] = 0
    for x in range(a.shape[1] - 1, -1, -1):
        n = np.where(a[:, x], n + 1, 0)
        out[:, x] = np.minimum(out[:, x], n)
    return out


class Needle:
    """Draws gold on a sheet that is FINE times finer than the stitches."""

    def __init__(self, w, h):
        self.im = Image.new("L", (w * FINE, h * FINE))
        self.d = ImageDraw.Draw(self.im)

    def dot(self, x, y, r):
        f = FINE
        self.d.ellipse([(x - r) * f, (y - r) * f, (x + r) * f, (y + r) * f], fill=255)

    def scroll(self, x, y, turn, length, bend, curl, thick=1.7, ball=2.4):
        """A tendril that winds up; angles in degrees, 0 to the right, 90 upwards."""
        a, n = math.radians(turn), int(length * 3)
        for i in range(n):
            t = i / n
            a += math.radians(bend + (curl - bend) * t ** 2.2) / 3
            x, y = x + math.cos(a) / 3, y - math.sin(a) / 3
            self.dot(x, y, thick * (1 - 0.55 * t))
        self.dot(x, y, ball)
        return x, y

    def leaf(self, x, y, turn, length, width):
        a = math.radians(turn)
        pts = []
        for side in (1, -1):
            for i in range(13) if side == 1 else range(12, -1, -1):
                t = i / 12
                off = math.sin(math.pi * t ** 0.8) * width / 2 * side
                pts.append(((x + math.cos(a) * length * t - math.sin(a) * off) * FINE, (y - math.sin(a) * length * t - math.cos(a) * off) * FINE))
        self.d.polygon(pts, fill=255)

    def line(self, x0, y0, x1, y1, w):
        self.d.line([(x0 * FINE, y0 * FINE), (x1 * FINE, y1 * FINE)], fill=255, width=int(w * FINE))

    def hole(self, x, y, r):
        f = FINE
        self.d.ellipse([(x - r) * f, (y - r) * f, (x + r) * f, (y + r) * f], fill=0)

    def flower(self, x, y, r, petals=4, first=90):
        for i in range(petals):
            self.leaf(x, y, first + 360 / petals * i, r, r * (0.66 if petals == 4 else 0.44))
        self.dot(x, y, r * 0.34)
        self.hole(x, y, r * 0.24)
        self.dot(x, y, r * 0.13)

    def lily(self, x, y, turn, size):
        self.leaf(x, y, turn, size, size * 0.42)
        for side in (1, -1):
            self.scroll(x, y, turn + side * 34, size * 0.95, side * -1.0, side * 13, size * 0.085, size * 0.12)
        self.line(x + math.cos(math.radians(turn + 90)) * size * 0.25, y - math.sin(math.radians(turn + 90)) * size * 0.25,
                  x - math.cos(math.radians(turn + 90)) * size * 0.25, y + math.sin(math.radians(turn + 90)) * size * 0.25, size * 0.12)


def branch(n, x, y0, y1):
    """One piece of the pattern of the long carpet, growing upwards from y1 to y0."""
    h = y1 - y0
    n.line(x, y1 - 3, x, y0 + 16, 2.6)
    n.flower(x, y0 + 13, 12)
    for s in (1, -1):
        def way(a):
            return a if s == 1 else 180 - a
        n.scroll(x, y1 - h * 0.10, way(52), h * 0.62, 0.5 * s, -21 * s, 2.0, 2.8)
        n.leaf(x + 9 * s, y1 - h * 0.10 - 10, way(12), 27, 8)
        n.leaf(x + 4 * s, y1 - h * 0.10 - 4, way(-22), 16, 6)
        n.scroll(x, y1 - h * 0.46, way(56), h * 0.42, 0.4 * s, -27 * s, 1.7, 2.4)
        n.leaf(x + 4 * s, y1 - h * 0.46 - 4, way(6), 19, 6)
        n.leaf(x, y0 + h * 0.36, way(42), 13, 5)


def emblem(n, x, y):
    """Where the carpets cross."""
    n.dot(x, y, 27)
    n.hole(x, y, 24.6)
    for i in range(16):
        a = math.tau * (i + 0.5) / 16
        n.dot(x + math.cos(a) * 21, y - math.sin(a) * 21, 1.25)
    n.flower(x, y, 18, 8, 22.5)
    n.flower(x, y, 13, 4)
    for turn in (0, 90, 180, 270):
        a = math.radians(turn)
        n.lily(x + math.cos(a) * 28, y - math.sin(a) * 28, turn, 22)
    for turn in (45, 135, 225, 315):
        a = math.radians(turn)
        n.leaf(x + math.cos(a) * 28, y - math.sin(a) * 28, turn, 13, 6)


def garland(n, x, y, half):
    """Along an arm, the same to both sides of its flower."""
    n.flower(x, y, 15)
    for s in (1, -1):
        n.line(x + 16 * s, y, x + (half - 16) * s, y, 2.4)
        n.lily(x + (half - 18) * s, y, 0 if s == 1 else 180, 18)
        for i, at in enumerate((22, 52, 82)):
            if at > half - 34:
                break
            for up in (1, -1):
                turn = 42 * up if s == 1 else 180 - 42 * up
                n.scroll(x + at * s, y, turn, 27, 1.0 * up * s, 17 * up * s, 1.6, 2.2)
                n.leaf(x + (at + 7) * s, y - 4 * up, 12 * up if s == 1 else 180 - 12 * up, 13, 4.5)


def pattern(w, h):
    n = Needle(w, h)
    x = (MIDDLE - LEFT) / 2
    ys = [((a + b) / 2 - TOP) / 2 for a, b in ACROSS]
    arm = (ACROSS[0][1] - ACROSS[0][0]) / 4
    for top, bottom in ((BORDER + 5, ys[0] - arm - 24), (ys[0] + arm + 24, ys[1] - arm - 24), (ys[1] + arm + 24, (DOOR[1] - TOP) / 2 - BORDER - 4)):
        many = max(1, round((bottom - top) / 112))
        for i in range(many):
            step = (bottom - top) / many
            branch(n, x, top + step * i, top + step * (i + 1))
    for y in ys:
        emblem(n, x, y)
        a, b = BORDER + 8, x - 60
        for s in (1, -1):
            garland(n, x + s * (x - (a + b) / 2), y, (b - a) / 2)
    return np.asarray(n.im.resize((w, h), Image.BOX)) > 105


def weave():
    """The whole carpet, one pixel a stitch."""
    on = shape()
    h, w = on.shape
    padded = np.pad(on, 1)
    padded[:, 0], padded[:, -1] = False, False
    d = ndimage.distance_transform_cdt(padded, "chessboard")[1:-1, 1:-1]
    rng = np.random.default_rng(11)
    soft = ndimage.gaussian_filter(rng.normal(0, 1, (h, w)), 9)
    soft /= np.abs(soft).max()
    thread = rng.normal(0, 1, (h, w)) * 0.035 + (np.indices((h, w)).sum(0) % 2 - 0.5) * 0.035
    red = np.array([116.0, 17.0, 24.0])
    a = red * (1 + soft * 0.07 + thread)[..., None]
    gold = pattern(w, h) & (d > BORDER + 1)
    rim = ndimage.binary_dilation(gold, np.ones((3, 3))) & ~gold
    a[rim] *= 0.5
    up = gold & ~np.roll(np.roll(gold, 1, 0), 1, 1)  # lit from the upper left
    low = gold & ~np.roll(np.roll(gold, -1, 0), -1, 1)
    a[gold] = GOLDEN[2]
    a[low] = GOLDEN[1]
    a[up] = GOLDEN[3]
    a[gold] *= (1 + thread[gold] * 1.6)[:, None]
    # the border, counted in stitches from the edge
    bands = {1: (24, 5, 9), 2: (84, 12, 18), 3: (98, 14, 20), 4: GOLDEN[0], 5: GOLDEN[3], 6: GOLDEN[2], 7: GOLDEN[0]}
    bands.update({i: (62, 9, 15) for i in range(8, 12)})
    bands.update({12: GOLDEN[0], 13: GOLDEN[2], 14: (70, 10, 15)})
    for i, c in bands.items():
        a[d == i] = c
    # small golden lozenges between its two lines
    across, along = runs(on), runs(on.T).T
    band = (d >= 8) & (d <= 11)
    ys, xs = np.indices((h, w))
    centre = (ACROSS[0][0] + ACROSS[0][1]) / 2
    period = (ACROSS[1][0] - ACROSS[0][0]) / 2 / 50
    side = band & (across == d) & (along > 11)
    flat = band & (along == d) & (across > 11)
    for where, t in ((side, ys - (centre - TOP) / 2 + 0.5), (flat, xs - (MIDDLE - LEFT) / 2 + 0.5)):
        off = np.abs((t + period / 2) % period - period / 2)
        a[where & (off + np.abs(d - 9.5) < 2.7)] = GOLDEN[2]
        a[where & (off + np.abs(d - 9.5) < 1.2)] = GOLDEN[3]
    corner = band & ~side & ~flat & (d >= 9) & (d <= 10)
    a[corner] = GOLDEN[2]
    a[d <= BORDER] *= (1 + thread[d <= BORDER] * 1.4)[:, None]
    out = np.dstack([a.clip(0, 255), on * 255]).astype(np.uint8)
    return Image.fromarray(out).resize((W, H), Image.NEAREST)


def blue(picture):
    """The red cloth turned blue, its gold left alone."""
    im = np.asarray(picture).astype(np.float32)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    red = np.clip((r - np.maximum(g, b) * 1.55) / 24, 0, 1)[..., None] * (np.abs(g - b) < 34)[..., None]
    dyed = np.stack([g * 0.9 + 6, g * 0.8 + r * 0.22, r * 0.86 + 10], -1)
    out = im.copy()
    out[..., :3] = np.clip(im[..., :3] * (1 - red) + dyed * red, 0, 255)
    return Image.fromarray(out.astype(np.uint8))


def main():
    hall = Image.open(os.path.join(ROOT, "hero_source", "castle", "castle_hall.png")).convert("RGBA")
    carpet = weave()
    inside = carpet.copy()
    edge = 52 - LEFT  # beyond this the walls begin
    inside.paste((0, 0, 0, 0), (0, 0, edge, H))
    inside.paste((0, 0, 0, 0), (W - edge, 0, W, H))
    shade = Image.fromarray((ndimage.gaussian_filter(np.asarray(inside)[..., 3].astype(np.float32), 3) * 0.5).astype(np.uint8))
    hall.paste((8, 7, 12), (LEFT, TOP), shade) if LEFT >= 0 else hall.paste((8, 7, 12), (0, TOP), shade.crop((-LEFT, 0, W, H)))
    hall.alpha_composite(inside.crop((-LEFT, 0, -LEFT + hall.width, H)), (0, TOP))
    hall = hall.convert("RGB")
    hall.save(os.path.join(OUT, "castle_hall.png"), optimize=True)
    blue(hall).save(os.path.join(OUT, "castle_hall_upper.png"), optimize=True)
    y0, y1 = ACROSS[0]
    way = carpet.crop((0, y0 - TOP, WAY, y1 - TOP))
    way.save(os.path.join(PROPS, "castle_way.png"), optimize=True)
    blue(way).save(os.path.join(PROPS, "castle_way_upper.png"), optimize=True)
    return carpet


if __name__ == "__main__":
    main()
