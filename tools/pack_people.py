"""Packs the people of Valedorn for the game: every picture of a sheet cut to what is
painted, laid closely together, at 3.2 pixels for a game pixel. Drawn as they
come, the 29 sheets would take 400 MB of a phone's memory; like this it is about 107.

    python3 -I tools/pack_people.py

reads   assets/kingdom_people/LOOK.png and data/npcs/kingdom_sheets.json (not in the game)
writes  assets/kingdom_folk/LOOK.png, faces/LOOK.png (head and shoulders, for the
        talk window) and data/npcs/kingdom_folk.json:
        {LOOK: {"rows": [[[x, y, w, h, left, up], ...28], ...5], "own": how many}}
"""
import glob
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC, OUT = os.path.join(ROOT, "assets", "kingdom_people"), os.path.join(ROOT, "assets", "kingdom_folk")
DOTS, TALL = 3.2, 45.0  # texture pixels for a game pixel; how tall the villagers and the hero are
WIDE = 1024
HIGHER = {"king": 1.03, "guard_captain": 1.04, "gate_guard_north": 1.05, "gate_guard_west": 1.05, "gate_guard_east": 1.04, "gate_guard_south": 1.02,
          "master_smith": 1.05, "old_city_man": 0.97, "old_city_man_b": 0.97, "jeweller": 0.98}


def small(cell, k):
    """Shrinks a picture without dark or bright rims: colours count by how opaque they are."""
    a = np.array(cell).astype(np.float32) / 255.0
    a[..., :3] *= a[..., 3:]
    size = (max(1, round(cell.width * k)), max(1, round(cell.height * k)))
    parts = [np.array(Image.fromarray(a[..., c]).resize(size, Image.LANCZOS)) for c in range(4)]
    alpha = np.clip(parts[3], 0, 1)
    rgb = np.stack([np.clip(p / np.maximum(alpha, 1e-3), 0, 1) for p in parts[:3]], -1)
    out = np.concatenate([rgb, alpha[..., None]], -1)
    out[alpha < 0.02] = 0
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8))


def main():
    specs = json.load(open(os.path.join(ROOT, "data", "npcs", "kingdom_sheets.json")))
    os.makedirs(os.path.join(OUT, "faces"), exist_ok=True)
    book, dots = {}, 0
    for path in sorted(glob.glob(os.path.join(SRC, "*.png"))):
        look = os.path.basename(path)[:-4]
        spec = specs[look[:-2] if look.endswith("_b") else look]
        w, h = spec["frame"]
        sheet = Image.open(path).convert("RGBA")
        first = np.array(sheet.crop((0, 0, w, h)))[..., 3] > 40
        ys, xs = np.nonzero(first)
        k = TALL * HIGHER.get(look, 1.0) * DOTS / (ys.max() - ys.min() + 1)
        clips = spec["clips"]
        cells = []
        for row in range(sheet.height // h):
            for name, (at, n) in clips.items():
                if name in ("fight", "kneel", "two") or (row > 2 and name != "walk"):
                    continue  # the fights come with the monsters; aslant they only walk
                for i in range(n):
                    cell = sheet.crop(((at + i) * w, row * h, (at + i + 1) * w, (row + 1) * h))
                    box = cell.getchannel("A").point(lambda q: 255 if q > 8 else 0).getbbox()
                    if box is None and name == "own":
                        continue  # their habit is not painted from every side
                    if box is None:
                        raise SystemExit("%s: nothing painted in row %d, picture %d" % (look, row, at + i))
                    if box[0] == 0 or box[2] == w or box[1] == 0:
                        print("  cut off at the edge of its cell?", look, row, at + i, box)
                    part = small(cell.crop(box), k)
                    to = {"stand": 0, "walk": 8, "own": 16}[name] + i
                    cells.append([row, to, part, (box[0] - w / 2) * k, (box[1] - spec["foot"]) * k])
        rows = [[None] * 28 for _ in range(5)]
        x = y = line = 0
        for row, to, part, left, up in sorted(cells, key=lambda c: -c[2].height):
            if x + part.width + 2 > WIDE:
                x, y, line = 0, y + line + 2, 0
            rows[row][to] = [x + 1, y + 1, part.width, part.height, round(left / DOTS, 2), round(up / DOTS, 2)]
            x, line = x + part.width + 2, max(line, part.height)
        atlas = Image.new("RGBA", (WIDE, (y + line + 2 + 3) // 4 * 4))
        for row, to, part, _l, _u in cells:
            atlas.paste(part, tuple(rows[row][to][:2]))
        atlas.save(os.path.join(OUT, look + ".png"), optimize=True)
        book[look] = {"rows": [r for r in rows if any(r)], "own": clips["own"][1] if "own" in clips else 0}
        dots += atlas.width * atlas.height
        # the face: a square of head and shoulders, around the middle of the head
        head = first[ys.min():ys.min() + 34]
        mid = int(np.nonzero(head)[1].mean()) + (26 if look == "gate_guard_west" else 0)  # not his spear
        side = 76
        top = max(0, ys.min() - 7)
        face = Image.new("RGBA", (side, side))
        face.paste(sheet.crop((max(0, mid - side // 2), top, min(w, mid + side // 2), top + side)), (max(0, side // 2 - mid), 0))
        back = Image.new("RGBA", face.size, (30, 26, 32, 255))
        glow = np.array(back).astype(np.float32)
        yy, xx = np.mgrid[0:side, 0:side]
        glow[..., :3] += (np.clip(1 - np.hypot(xx - side / 2, yy - side * 0.42) / (side * 0.62), 0, 1) ** 1.2)[..., None] * np.array([54, 40, 34])
        back = Image.fromarray(np.clip(glow, 0, 255).astype(np.uint8))
        back.alpha_composite(face)
        back.convert("RGB").resize((side * 4, side * 4), Image.NEAREST).save(os.path.join(OUT, "faces", look + ".png"), optimize=True)
    with open(os.path.join(ROOT, "data", "npcs", "kingdom_folk.json"), "w") as f:
        json.dump(book, f, separators=(",", ":"))
    print(len(book), "looks, %.0f MB in memory" % (dots * 4 / 1e6))


if __name__ == "__main__":
    main()
