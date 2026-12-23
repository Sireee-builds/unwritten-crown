"""Brings the images Codex painted (codex_assets/) into the game (assets/codex/),
resized for their use. Missing files are skipped: the code-drawn art stays.

Run:  python3 -I tools/import_codex.py [source_folder]
"""
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ["warrior", "archer", "mage", "assassin", "paladin"]
# folder -> (size, crop to the drawing first)
SPECS = {"backgrounds": ((1280, 720), False), "portraits": ((256, 256), False),
         "emblems": ((96, 96), True), "ui": ((192, 192), True), "icons": ((64, 64), True)}
FRAME_SIZES = {"slot": (96, 96)}  # small on screen, so a smaller source keeps its edge thin


def wanted():
    import json
    with open(os.path.join(ROOT, "data", "items", "items.json")) as f:
        items = json.load(f)["items"]
    ids = [i["id"] for i in items] if isinstance(items, list) else list(items)
    return {"backgrounds": ["creation"], "portraits": ["shopkeeper", "blacksmith", "ancient_forest_beast"],
            "emblems": CLASSES, "ui": ["panel", "slot", "card"], "icons": ids}


def fit(img, size, crop, stretch=False):
    if crop:
        img = img.convert("RGBA")
        box = img.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
        if box:
            img = img.crop(box)
        if stretch:  # frames are stretched, so fill the square
            return img.resize(size, Image.LANCZOS)
        img.thumbnail(size, Image.LANCZOS)
        out = Image.new("RGBA", size, (0, 0, 0, 0))
        out.alpha_composite(img, ((size[0] - img.width) // 2, (size[1] - img.height) // 2))
        return out
    img = img.convert("RGB")
    k = max(size[0] / img.width, size[1] / img.height)
    img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
    x, y = (img.width - size[0]) // 2, (img.height - size[1]) // 2
    return img.crop((x, y, x + size[0], y + size[1]))


def main():
    source = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "codex_assets")
    done, missing = 0, []
    for folder, names in wanted().items():
        size, crop = SPECS[folder]
        for name in names:  # only the names the game asked for are read
            path = os.path.join(source, folder, name + ".png")
            if not os.path.isfile(path) or os.path.islink(path):
                missing.append(folder + "/" + name)
                continue
            out = os.path.join(ROOT, "assets", "codex", folder, name + ".png")
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with Image.open(path) as img:
                target = FRAME_SIZES.get(name, size) if folder == "ui" else size
                fit(img, target, crop, folder == "ui").save(out)
            done += 1
    print("imported %d, missing %d" % (done, len(missing)))
    for m in missing:
        print("  missing", m)


if __name__ == "__main__":
    main()
