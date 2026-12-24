#!/usr/bin/env python3
"""Packs the kingdom's soldiers (hero_source/soldiers/*.zip) into sheets.

  python3 -I tools/soldier_sheet.py

Rows: down, up, side, down-side, up-side. Columns: idle 0-7, walk 8-15,
attack 16-23, death 24-31. A view that was not drawn borrows the side view.
Sizes go to data/npcs/soldiers.json.
"""
import io
import json
import os
import statistics
import zipfile

from PIL import Image

from importlib.util import module_from_spec, spec_from_file_location

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = spec_from_file_location("mob_sheet", os.path.join(ROOT, "tools", "mob_sheet.py"))
mob = module_from_spec(spec)
spec.loader.exec_module(mob)

WAYS = ["south", "north", "east", "south-east", "north-east"]
CLIPS = ["idle", "walk", "attack", "death"]
SIZE = {"sword": 0.5, "guard": 0.5, "rider": 0.5}


def clip(z, name, way):
    for folder in ("%s_%s/%s" % (name, way, way), "%s/%s" % (name, way)):
        names = sorted(n for n in z.namelist() if "/animations/%s/" % folder in n and n.endswith(".png"))
        if len(names) == 8:
            return [mob.tidy(Image.open(io.BytesIO(z.read(n))).convert("RGBA"), False) for n in names]
    return None


def main():
    about = {}
    for who, scale in SIZE.items():
        z = zipfile.ZipFile(os.path.join(ROOT, "hero_source", "soldiers", who + ".zip"))
        cells = []  # row, column, picture, ground line
        for row, way in enumerate(WAYS):
            near = {"south-east": "south", "north-east": "north"}.get(way, way)
            for c, name in enumerate(CLIPS):
                frames = clip(z, name, way)
                view = way
                if frames is None and name in ("idle", "attack") and who != "rider":
                    frames, view = clip(z, name, near), near
                if frames is None and name == "death":
                    frames, view = clip(z, name, "south"), "south"
                if frames is None:
                    frames, view = clip(z, name, "east"), "east"
                if name == "walk":  # the head keeps its height, so nobody jumps when they set off
                    base = {"south-east": "south", "north-east": "north"}.get(view, view)
                    still = clip(z, "idle", base)
                    ground = statistics.median(f.getbbox()[1] for f in frames) + statistics.mode(f.getbbox()[3] for f in still) - statistics.median(f.getbbox()[1] for f in still)
                    if who == "rider":  # the flag flies up and down: go by the hooves
                        ground = max(f.getbbox()[3] for f in frames)
                elif name == "idle":
                    ground = statistics.mode(f.getbbox()[3] for f in frames)
                else:
                    ground = frames[0].getbbox()[3] if name == "death" else frames[-1].getbbox()[3]
                for i, f in enumerate(frames):
                    cells.append((row, c * 8 + i, f, int(round(ground))))
        half = max(max(f.width / 2 - f.getbbox()[0], f.getbbox()[2] - f.width / 2) for _, _, f, _ in cells)
        half = int(half) + 2
        up = max(g - f.getbbox()[1] for _, _, f, g in cells) + 2
        down = max(f.getbbox()[3] - g for _, _, f, g in cells) + 2
        w, h = half * 2, up + down
        sheet = Image.new("RGBA", (w * 32, h * 5))
        for row, col, f, g in cells:
            b = f.getbbox()
            sheet.paste(f.crop(b), (col * w + half - f.width // 2 + b[0], row * h + up - g + b[1]))
        sheet.save(os.path.join(ROOT, "assets", "soldiers", who + ".png"))
        tall = [g - f.getbbox()[1] for r, c, f, g in cells if r == 0 and c == 0][0]
        about[who] = {"sheet": "res://assets/soldiers/%s.png" % who, "frame": [w, h], "foot": up, "scale": scale, "tall": round(tall * scale)}
        print(who, sheet.size, about[who])
    path = os.path.join(ROOT, "data", "npcs", "soldiers.json")
    data = json.load(open(path)) if os.path.exists(path) else {}
    for who in about:
        data.setdefault(who, {}).update(about[who])
    json.dump(data, open(path, "w"), indent=1)


main()
