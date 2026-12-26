"""Brings Codex's batches 8 and 9 into the game, cleaned.

    python3 -I tools/import_codex8.py <folder with batch8 and batch9>

Every cut-out picture gets a clean edge first: what is almost solid becomes solid, faint
haze goes, crumbs of a few pixels go, and hidden colours under the clear parts are taken
from the picture itself, so that nothing shines through when it is drawn small.
Then import, run tools/set_import.py and import again.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1]
CODEX = "assets/codex"
CRUMB = 12  # pixels: smaller loose pieces are dirt; sparks and wisps are larger
FESTIVALS = {"spring": "flower", "summer": "crown", "autumn": "harvest", "winter": "lantern"}
FOOD = ["elderflower_drink", "fire_sausage", "berry_punch", "pumpkin_pie", "apple_cider", "gingerbread", "spiced_milk", "rose_candy", "candied_apple", "honey_cake"]
WAITING = "hero_source/codex_waiting"  # painted, but for updates still to come
ADVENTURERS = ["garrick", "nyra", "liora", "kestrel", "torren", "halla", "corvin", "edda"]
BOSSES = ["toll_master", "bandit_captain", "ironridge_captain", "troll_chief", "cursed_guardian", "swamp_wraith", "flame_demon", "flame_tyrant", "forgotten_king"]
report = {"pictures": 0, "see-through": 0, "crumbs": 0}


def clean(img, crumbs=True):
    a = np.array(img.convert("RGBA"))
    alpha = a[..., 3]
    report["see-through"] += int(((alpha > 0) & (alpha < 255)).sum())
    solid = alpha >= 128
    if crumbs:
        parts, n = ndimage.label(solid, np.ones((3, 3)))
        sizes = ndimage.sum(solid, parts, range(1, n + 1))
        for i in np.flatnonzero(sizes < CRUMB):
            solid[parts == i + 1] = False
            report["crumbs"] += 1
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    rgb = a[..., :3][near[0], near[1]]  # the clear parts take the colour of the nearest solid one
    return Image.fromarray(np.dstack([rgb, np.where(solid, 255, 0).astype(np.uint8)]), "RGBA")


def small(img, size):
    """Smaller, with a smooth edge and no foreign colour in it."""
    if img.size == size:
        return img
    rgb = img.convert("RGB").resize(size, Image.LANCZOS)
    if img.mode != "RGBA":
        return rgb
    return Image.merge("RGBA", (*rgb.split(), img.getchannel("A").resize(size, Image.BOX)))


def save(img, to):
    path = os.path.join(ROOT, to)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    report["pictures"] += 1


def each(folder):
    where = os.path.join(SRC, folder)
    for f in sorted(os.listdir(where)):
        if f.endswith(".png"):
            yield f[:-4], Image.open(os.path.join(where, f))


def main():
    for batch in ("batch8", "batch9"):
        for name, img in each(batch + "/achievements"):
            name = name.removeprefix("feat_")
            if name.startswith("fest_"):
                name = "fest_" + FESTIVALS.get(name[5:], name[5:])
            save(small(clean(img), (128, 128)), "%s/achievements/%s.png" % (CODEX, name))
    for name, img in each("batch8/medals"):
        save(small(clean(img), (128, 128)), "%s/achievements/%s.png" % (CODEX, name))
    sizes_at = os.path.join(ROOT, "data", "maps", "kingdom_sizes.json")
    sizes = json.load(open(sizes_at))
    for name, img in each("batch8/house"):
        img = clean(img, not name.startswith("room"))
        if name.startswith("own_house") or name == "house_for_sale":
            save(img, "assets/environments/kingdom/props/%s.png" % name)
            sizes[name] = {"w": img.width / 4.0, "h": img.height / 4.0}
        else:
            save(img, "%s/%s/%s.png" % (CODEX, "interiors" if name.startswith("room") else "furniture", name))
    json.dump(sizes, open(sizes_at, "w"), indent=1, sort_keys=True)
    for name, img in each("batch8/portraits"):
        img = img.convert("RGB")
        if name in BOSSES:
            save(small(img, (256, 256)), "assets/foes/faces/%s.png" % name)
        else:
            save(small(img, (512, 512)), ("%s/adventurer_%s.png" % (WAITING, name)) if name in ADVENTURERS else "%s/portraits/%s.png" % (CODEX, name))
    for name, img in each("batch8/story"):
        save(small(img.convert("RGB"), (1280, 720)), "%s/%s/%s.png" % (CODEX, "backgrounds" if name.startswith("loading") else "story", name))
    for name, img in each("batch9/festivals"):
        if name.startswith("open_"):
            save(small(img.convert("RGB"), (1280, 720)), "%s/festivals/%s.png" % (CODEX, FESTIVALS.get(name[5:], name[5:])))
        elif name == "straw_king":
            save(img.convert("RGB"), "%s/%s.png" % (WAITING, name))
        elif name in FOOD:
            save(small(clean(img), (96, 96)), "assets/ui/icons/item/%s.png" % name)
        else:
            save(clean(img), "%s/%s.png" % (WAITING, name))
    print(report)


main()
