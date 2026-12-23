"""Assembles enemy sheets from the frames drawn with PixelLab (tools/pixellab/).
Frame 0 of an animated clip repeats the still pose, so it is left out.
Run: python3 tools/gen_pixellab.py
  slime, wolf, boar, guardian, goblins: idle 0-4, move 5-12, attack 13-20
  bear:        idle 0-4, walk 5-12, roar 13-20, swipe 21-28"""
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = {  # enemy id: (frame folder, output, clips after idle)
    "green_slime": ("slime", "assets/enemies/green_slime.png", ("move", "attack")),
    "forest_wolf": ("wolf", "assets/enemies/forest_wolf.png", ("move", "attack")),
    "wild_boar": ("boar", "assets/enemies/wild_boar.png", ("move", "attack")),
    "forest_guardian": ("guardian", "assets/enemies/forest_guardian.png", ("move", "attack")),
    "goblin_scout": ("scout", "assets/enemies/goblin_scout.png", ("move", "attack")),
    "goblin_warrior": ("warrior", "assets/enemies/goblin_warrior.png", ("move", "attack")),
    "ancient_beast": ("bear", "assets/bosses/ancient_beast.png", ("walk", "roar", "swipe")),
}


def build(folder, output, clips):
    names = ["idle_%02d" % i for i in range(5)] + ["%s_%02d" % (c, i) for c in clips for i in range(1, 9)]
    frames = []
    for n in names:
        path = os.path.join(ROOT, "tools", "pixellab", folder, "%s_%s.png" % (folder, n))
        if folder == "bear":
            path = os.path.join(ROOT, "tools", "pixellab", folder, n + ".png")
        frames.append(Image.open(path).convert("RGBA"))
    boxes = [f.getbbox() for f in frames]
    w = frames[0].width
    half = max(max(w / 2 - b[0], b[2] - w / 2) for b in boxes)  # keep it centred so flipping doesn't shift it
    ground = max(b[3] for b in boxes[:5]) + 1  # the feet when standing; flying debris below is cut
    box = (int(w / 2 - half), min(b[1] for b in boxes), int(w / 2 + half), min(ground, max(b[3] for b in boxes)))
    frames = [f.crop(box) for f in frames]
    fw, fh = frames[0].size
    sheet = Image.new("RGBA", (fw * len(frames), fh))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * fw, 0))
    sheet.save(os.path.join(ROOT, output))
    return [fw, fh], len(frames)


def main():
    path = os.path.join(ROOT, "data", "enemies", "enemies.json")
    data = json.load(open(path))
    for e in data["enemies"]:
        if e["id"] in SHEETS:
            e["frame"], e["frames"] = build(*SHEETS[e["id"]])
            print("%s: %d frames of %dx%d" % (e["id"], e["frames"], *e["frame"]))
    json.dump(data, open(path, "w"), indent=1)


if __name__ == "__main__":
    main()
