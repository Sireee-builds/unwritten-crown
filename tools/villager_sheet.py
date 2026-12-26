#!/usr/bin/env python3
"""Packs a PixelLab character download into one villager sheet.

  python3 -I tools/villager_sheet.py download.zip hero_source/villagers_before/NAME.png [idle/south=idle2]

Rows: down, up, side, then the slanting walks down-side and up-side (from a
clip called "slant"). Columns: idle 0-7, walk 8-15, their own habit 16-27
(from a 12-frame clip called "own"). Each frame is 144x122 with
the feet on row 112. A trailing CLIP/DIRECTION=OTHER uses a redone clip.
"""
import io
import statistics
import sys
import zipfile
from PIL import Image

W, H, FEET = 144, 122, 112


def tidy(im):
    """Drops loose specks that are not joined to the figure."""
    a = im.getchannel("A").load()
    seen, parts = set(), []
    for y in range(im.height):
        for x in range(im.width):
            if a[x, y] < 128 or (x, y) in seen:
                continue
            part, todo = [], [(x, y)]
            seen.add((x, y))
            while todo:
                p = todo.pop()
                part.append(p)
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (p[0] + dx, p[1] + dy)
                        if 0 <= q[0] < im.width and 0 <= q[1] < im.height and q not in seen and a[q] >= 128:
                            seen.add(q)
                            todo.append(q)
            parts.append(part)
    parts.sort(key=len, reverse=True)
    for part in parts[1:]:
        if len(part) < 12:
            for p in part:
                im.putpixel(p, (0, 0, 0, 0))
    return im


def main():
    z = zipfile.ZipFile(sys.argv[1])
    swap = dict(a.split("=") for a in sys.argv[3:])
    tall = {}
    sheet = Image.new("RGBA", (W * 28, H * 5))
    for row, way in enumerate(["south", "north", "east", "south-east", "north-east"]):
        for start, clip in ((0, "idle"), (8, "walk"), (16, "own")):
            if row > 2:
                if start != 8:
                    continue
                clip = "slant"
            use = swap.get("%s/%s" % (clip, way), clip)
            names = sorted(n for n in z.namelist() if "/animations/%s/%s/" % (use, way) in n)
            if not names and use in ("walk", "slant"):  # PixelLab keeps all five walks under one name
                use = "slant" if use == "walk" else "walk"
                names = sorted(n for n in z.namelist() if "/animations/%s/%s/" % (use, way) in n)
            assert len(names) == (12 if clip == "own" else 8), (use, way, len(names))
            frames = [tidy(Image.open(io.BytesIO(z.read(n))).convert("RGBA")) for n in names]
            # Standing feet are on the ground line; a walk keeps the head at the
            # same height, so nobody jumps when they set off.
            head = statistics.median(f.getbbox()[1] for f in frames)
            if clip in ("idle", "own"):
                ground = statistics.mode(f.getbbox()[3] for f in frames)
                if clip == "idle":
                    tall[way] = ground - head
            else:
                ground = head + tall[{"south-east": "south", "north-east": "north"}.get(way, way)]
            ground = int(round(ground))
            for f in frames:
                x0, y0, x1, _ = f.getbbox()
                if min(x0 - f.width // 2, -(x1 - f.width // 2)) < -W // 2 or ground - y0 > FEET:
                    print("cut off:", use, way, f.getbbox(), f.size)
            for i, f in enumerate(frames):
                cell = Image.new("RGBA", (W, H))
                cell.paste(f, (W // 2 - f.width // 2, FEET - ground))
                sheet.paste(cell, ((start + i) * W, row * H))
    sheet.save(sys.argv[2])


main()
