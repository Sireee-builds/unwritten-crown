"""Packs the dances of the festivals: every picture of a couple, or of one who dances alone, in a cell
of the same size, 16 to a row, at 3.2 pixels for a game pixel.

    python3 -I tools/pack_dances.py [FOLDER WITH THE SINGLE PICTURES]

With a folder it first joins the single pictures to strips in hero_source/festival_dances/. Writes
assets/environments/festivals/dance_NAME.png and data/festival_dances.json:
    {NAME: {"who": the people, "at": how far left or right of the middle each stands, "cell": [w, h],
            "foot": how far under the top the feet are, "rows": {"take": 0, DANCE: row, ...}}}
"take" is how a couple takes hands, 9 pictures; backwards they let go.
"""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack_people import DOTS, small  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE, OUT = os.path.join(ROOT, "hero_source", "festival_dances"), os.path.join(ROOT, "assets", "environments", "festivals")
DRAWN = 4.2  # pixels of the couples' drawings for a game pixel
COUPLES = {  # who, and where they stand in the first picture
    "corin_tansy": (["villager_2", "shopkeeper"], [-9.65, 4.78]), "bram_wenna": (["hunter", "villager_1"], [-6.01, 11.5]), "hale_pell": (["farmer", "villager_3"], [-8.87, 3.44]),
    "robe_honoria": (["robe_maker", "home_noble"], [-10.53, 5.18]), "potion_ignatia": (["potion_seller", "city_astronomer"], [-7.77, 5.64]), "smith_tavern": (["master_smith", "tavern_keeper"], [-10.82, 10.92])}
ALONE = {"solo_green": "market_baker", "solo_smith": "market_butcher", "solo_coat": "city_scribe", "solo_blonde": "market_flowers"}


def join(folder):
    os.makedirs(SOURCE, exist_ok=True)
    for first in glob.glob(os.path.join(folder, "*.*_00.png")):
        name = os.path.basename(first)[:-7]
        if name.startswith("old_"):
            continue
        files = sorted(glob.glob(first[:-6] + "[0-9][0-9].png"))
        frames = [Image.open(f).convert("RGBA") for f in (files if name.endswith(".take") else files[:16])]
        strip = Image.new("RGBA", (frames[0].width * len(frames), frames[0].height))
        for i, f in enumerate(frames):
            strip.paste(f, (i * f.width, 0))
        strip.save(os.path.join(SOURCE, name + ".png"), optimize=True)


def main():
    if len(sys.argv) > 1:
        join(sys.argv[1])
    book, dots = {}, 0
    for name in list(COUPLES) + list(ALONE):
        k = DOTS / DRAWN if name in COUPLES else 1.0
        clips = {}
        for path in sorted(glob.glob(os.path.join(SOURCE, name + ".*.png"))):
            strip = Image.open(path).convert("RGBA")
            strip.putalpha(strip.getchannel("A").point(lambda v: v if v > 90 else 0))
            side = strip.height
            clips[os.path.basename(path)[len(name) + 1:-4]] = [strip.crop((i * side, 0, (i + 1) * side, side)) for i in range(strip.width // side)]
        if not clips:
            print("nothing for", name)
            continue
        everything = [f for c in clips.values() for f in c]
        boxes = [f.getbbox() for f in everything]
        side = everything[0].width
        feet = max(f.getbbox()[3] for f in (clips["take"][:1] if "take" in clips else [c[0] for c in clips.values()]))
        half = max(max(side // 2 - b[0], b[2] - side // 2) for b in boxes) + 2
        top, low = min(b[1] for b in boxes) - 1, max(b[3] for b in boxes) + 1
        cut = [n for n, c in clips.items() if any(f.getbbox()[0] == 0 or f.getbbox()[2] == side or f.getbbox()[1] == 0 for f in c)]
        rows = {}
        w = h = 0
        order = ["take"] * ("take" in clips) + sorted(n for n in clips if n != "take")
        sheet = None
        for row, clip in enumerate(order):
            rows[clip] = row
            for i, f in enumerate(clips[clip]):
                canvas = Image.new("RGBA", (half * 2, low - top))
                canvas.paste(f, (half - side // 2, -top))
                part = small(canvas, k) if k != 1.0 else canvas
                if sheet is None:
                    w, h = part.size
                    sheet = Image.new("RGBA", (w * 16, h * len(order)))
                sheet.paste(part, (i * w, row * h))
        sheet.save(os.path.join(OUT, "dance_%s.png" % name), optimize=True)
        dots += sheet.width * sheet.height
        book[name] = {"who": COUPLES[name][0] if name in COUPLES else [ALONE[name]], "at": COUPLES[name][1] if name in COUPLES else [0.0],
                      "cell": [w, h], "foot": round((feet - top) * k, 1), "rows": rows}
        print(name, sheet.size, rows, "cut at the edge: %s" % cut if cut else "")
    with open(os.path.join(ROOT, "data", "festival_dances.json"), "w") as f:
        json.dump(book, f, indent=1)
    print("%.0f MB in memory" % (dots * 4 / 1e6))


if __name__ == "__main__":
    main()
