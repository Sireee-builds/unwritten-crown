#!/usr/bin/env python3
"""Packs a PixelLab character download into one villager sheet.

  python3 -I tools/villager_sheet.py download.zip assets/villagers/NAME.png [idle/south=idle2]

Rows: down, up, side. Columns: idle 0-7, walk 8-15, their own habit 16-27
(from a 12-frame clip called "own"). Each frame is 96x104 with
the feet on row 100. A trailing CLIP/DIRECTION=OTHER uses a redone clip.
"""
import io
import sys
import zipfile
from PIL import Image

W, H, FEET = 96, 104, 100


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
    sheet = Image.new("RGBA", (W * 28, H * 3))
    for row, way in enumerate(["south", "north", "east"]):
        for start, clip in ((0, "idle"), (8, "walk"), (16, "own")):
            use = swap.get("%s/%s" % (clip, way), clip)
            names = sorted(n for n in z.namelist() if "/animations/%s/%s/" % (use, way) in n)
            assert len(names) == (12 if clip == "own" else 8), (use, way, len(names))
            frames = [tidy(Image.open(io.BytesIO(z.read(n))).convert("RGBA")) for n in names]
            ground = max(f.getbbox()[3] for f in frames)
            for i, f in enumerate(frames):
                cell = Image.new("RGBA", (W, H))
                cell.paste(f, (W // 2 - f.width // 2, FEET - ground))
                sheet.paste(cell, ((start + i) * W, row * H))
    sheet.save(sys.argv[2])


main()
