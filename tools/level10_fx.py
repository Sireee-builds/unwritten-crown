#!/usr/bin/env python3
"""The level 10 skills as game sheets: Meteor, Raise Skeleton and the spellbook.

  python3 -I tools/level10_fx.py OUTPUT_FOLDER

Painted parts come from hero_source/level10_skills; the two magic circles are
drawn here. One dot is half a game pixel, like the heroes.

  star_circle, soul_circle   6 frames drawing themselves, then 16 turning (they loop)
  meteor        8 frames, loops, falls to the lower right
  meteor_blast  12 frames         meteor_crater  1 frame       meteor_fire  8, loops
  spellbook     8 opening, 8 burning (loop); shut it by playing the first 8 backwards
  grave         8 opening, 8 burning (loop); the same way back
  skeleton      8 frames a row: idle, walk, attack (down, up, side each), rise, fall
"""
import glob
import math
import os
import sys

from PIL import Image, ImageDraw

SRC = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "hero_source/level10_skills")
FLAT = 0.62   # how flat a circle looks on the ground
FINE = 4      # circles are drawn this much larger, then brought down to dots
RUNES = [  # strokes on a 4 x 6 grid
    [(0, 0, 0, 6), (0, 0, 4, 3), (4, 3, 0, 4)], [(2, 0, 2, 6), (0, 2, 2, 0), (2, 0, 4, 2)],
    [(0, 0, 4, 6), (4, 0, 0, 6)], [(0, 6, 0, 0), (0, 0, 4, 2), (0, 3, 4, 5)],
    [(0, 0, 0, 6), (4, 0, 4, 6), (0, 2, 4, 4)], [(2, 0, 4, 3), (4, 3, 2, 6), (2, 6, 0, 3), (0, 3, 2, 0)],
]


def art(name):
    return [Image.open(f).convert("RGBA") for f in sorted(glob.glob(os.path.join(SRC, name + "_[0-9][0-9].png")))]


def save(out, name, rows):
    w, h = rows[0][0].size
    sheet = Image.new("RGBA", (w * max(len(r) for r in rows), h * len(rows)))
    for y, row in enumerate(rows):
        for x, im in enumerate(row):
            sheet.paste(im, (x * w, y * h))
    sheet.save(os.path.join(out, name + ".png"), optimize=True)
    print(name, sheet.size, "cell", (w, h))


class Circle:
    """A magic circle lying on the ground. Everything on it repeats every quarter turn."""

    def __init__(self, r):
        self.r, self.w, self.h = r, 2 * r + 12, int(2 * r * FLAT) + 12
        self.layers = []

    def at(self, a, d):
        return ((self.w / 2 + math.cos(a) * d) * FINE, (self.h / 2 + math.sin(a) * d * FLAT) * FINE)

    def draw(self, tones, shown=1.0):
        """tones: [(colour, alpha, [strokes])]; a stroke is (points, width in dots)."""
        out = Image.new("RGBA", (self.w, self.h))
        for colour, alpha, strokes in tones:
            mask = Image.new("L", (self.w * FINE, self.h * FINE))
            pen = ImageDraw.Draw(mask)
            for points, width in strokes:
                part = points[: max(2, int(math.ceil(len(points) * shown)))]
                pen.line([self.at(a, d) for a, d in part], fill=255, width=max(1, int(width * FINE)), joint="curve")
            mask = mask.resize((self.w, self.h), Image.BOX).point(lambda v: alpha if v > 105 else 0)
            out.paste(Image.new("RGBA", out.size, colour + (255,)), (0, 0), mask)
        return out


def ring(d, turn=0.0, n=120):
    return [(turn + math.tau * i / n, d) for i in range(n + 1)]


def straight(a, b, n=14):
    """A straight line between two points given as (angle, distance)."""
    x0, y0, x1, y1 = math.cos(a[0]) * a[1], math.sin(a[0]) * a[1], math.cos(b[0]) * b[1], math.sin(b[0]) * b[1]
    pts = [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n + 1)]
    return [(math.atan2(y, x), math.hypot(x, y)) for x, y in pts]


def star(d, points, skip, turn):
    return [straight((turn + math.tau * i / points, d), (turn + math.tau * (i + skip) / points, d)) for i in range(points)]


def runes(d, size, count, turn, first=0):
    out = []
    for i in range(count):
        mid = turn + math.tau * i / count
        for x0, y0, x1, y1 in RUNES[(first + i % (count // 4)) % len(RUNES)]:
            pts = [(mid + (x - 2) * size / d, d + (3 - y) * size) for x, y in ((x0, y0), (x1, y1))]
            out.append((pts, 1.5))
    return out


def ticks(d0, d1, count, turn):
    return [([(turn + math.tau * i / count, d0), (turn + math.tau * i / count, d1)], 1.4) for i in range(count)]


def star_circle(t, shown=1.0):
    """Gold rings and running letters, with a blue star chart turning the other way."""
    r, c = 140, Circle(140)
    go, back = t * math.tau / 4, -t * math.tau / 4
    chart = star(r * 0.70, 8, 3, back)
    small = [ring(7, 0, 16)]
    nodes = [([(back + math.tau * i / 8 + dx / 98.0, r * 0.70 + dy) for dx, dy in ((-4, 0), (0, 4), (4, 0), (0, -4), (-4, 0))], 2.2) for i in range(8)]
    return c.draw([
        ((92, 44, 12), 210, [(ring(r - 1), 5.0), (ring(r * 0.79), 4.0)]),
        ((26, 70, 158), 200, [(s, 3.6) for s in chart] + [(ring(r * 0.36), 4.0)]),
        ((255, 178, 54), 255, [(ring(r - 1), 2.4), (ring(r * 0.79), 1.8)] + runes(r * 0.885, 2.3, 24, go)),
        ((94, 190, 255), 255, [(s, 1.6) for s in chart] + [(ring(r * 0.36), 1.8)] + ticks(r * 0.36, r * 0.43, 24, back)),
        ((255, 244, 200), 255, ticks(r * 0.985, r * 1.03, 8, go) + [(s, 2.2) for s in small]),
        ((226, 248, 255), 255, nodes + [(s, 1.5) for s in star(r * 0.30, 4, 1, go * 1.0)]),
    ], shown)


def soul_circle(t, shown=1.0):
    """Violet rings and pale green letters around two crossed squares."""
    r, c = 84, Circle(84)
    go, back = t * math.tau / 4, -t * math.tau / 4
    squares = star(r * 0.72, 8, 2, back)
    return c.draw([
        ((40, 12, 70), 220, [(ring(r - 1), 5.0), (ring(r * 0.74), 4.0)] + [(s, 3.4) for s in squares]),
        ((170, 76, 255), 255, [(ring(r - 1), 2.2), (ring(r * 0.74), 1.8)] + [(s, 1.5) for s in squares]),
        ((190, 255, 176), 255, runes(r * 0.865, 1.7, 16, go, 2) + [(ring(r * 0.34), 1.6)]),
        ((244, 226, 255), 255, ticks(r * 0.97, r * 1.05, 8, go) + ticks(r * 0.34, r * 0.46, 8, go)),
    ], shown)


def main(out):
    os.makedirs(out, exist_ok=True)
    for name, make in (("star_circle", star_circle), ("soul_circle", soul_circle)):
        save(out, name, [[make(0.0, (i + 1) / 6.0) for i in range(6)] + [make(i / 16.0) for i in range(16)]])
    save(out, "meteor", [art("meteor")[1:]])
    save(out, "meteor_blast", [art("blast")[:12]])
    save(out, "meteor_crater", [[Image.open(os.path.join(SRC, "crater.png")).convert("RGBA")]])
    save(out, "meteor_fire", [art("fire")[1:]])
    save(out, "spellbook", [art("book_shut")[8:0:-1] + art("book_open")[1:]])
    save(out, "grave", [art("grave_shut")[8:0:-1] + art("grave_burn")[1:]])
    rows = [art("skeleton/%s_%s" % (a, w))[1:] for a in ("idle", "walk", "attack") for w in ("down", "up", "side")]
    save(out, "skeleton", rows + [art("skeleton/sink_down")[8:0:-1], art("skeleton/death_side")[1:]])


if __name__ == "__main__":
    main(sys.argv[1])
