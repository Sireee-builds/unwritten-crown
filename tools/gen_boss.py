"""Assembles the Ancient Forest Beast's sheet from the frames drawn with PixelLab
(tools/pixellab/bear/). Frame 0 of walk, roar and swipe repeats the still pose,
so it is left out.  Run: python3 tools/gen_boss.py
Order: idle 0-4, walk 5-12, roar 13-20, swipe 21-28."""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "tools", "pixellab", "bear")


def main():
    names = ["idle_%02d" % i for i in range(5)] + ["%s_%02d" % (c, i) for c in ("walk", "roar", "swipe") for i in range(1, 9)]
    frames = [Image.open(os.path.join(SOURCE, n + ".png")).convert("RGBA") for n in names]
    boxes = [f.getbbox() for f in frames]
    w = frames[0].width
    half = max(max(w / 2 - b[0], b[2] - w / 2) for b in boxes)
    box = (int(w / 2 - half), min(b[1] for b in boxes), int(w / 2 + half), max(b[3] for b in boxes))
    frames = [f.crop(box) for f in frames]
    fw, fh = frames[0].size
    sheet = Image.new("RGBA", (fw * len(frames), fh))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * fw, 0))
    sheet.save(os.path.join(ROOT, "assets", "bosses", "ancient_beast.png"))
    path = os.path.join(ROOT, "data", "enemies", "enemies.json")
    data = json.load(open(path))
    for e in data["enemies"]:
        if e["id"] == "ancient_beast":
            e["frame"], e["frames"] = [fw, fh], len(frames)
    json.dump(data, open(path, "w"), indent=1)
    print("boss sheet: %d frames of %dx%d" % (len(frames), fw, fh))


if __name__ == "__main__":
    main()
