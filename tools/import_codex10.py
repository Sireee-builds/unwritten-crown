"""Brings Codex's batch 10 (the guild, the hero's stats, 14 more faces) into the game, cleaned.

    python3 -I tools/import_codex10.py <folder with batch10>

Then import, run tools/set_import.py and import again. What each picture is for:
docs/CODEX_ASSETS_PROMPT_10.md. The 16 things of its section 7 ("items") are left out: the
owner keeps the quest icons of assets/ui/guild/quests.png, which all have one style.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(sys.argv[1], "batch10")
STATS = {"health": "hp", "mana": "mp", "defense": "defence", "experience": "exp", "critical_chance": "critical", "critical_damage": "crit_hit"}
CLASSES = {"warrior": "garrick", "assassin": "nyra", "healer": "liora", "archer": "kestrel", "shield_knight": "torren", "spear_dancer": "halla", "storm_caller": "corvin", "alchemist": "edda"}
FACES = {"guild_attendant_quests": "guild_quests", "guild_attendant_recruiting": "guild_hiring"}


def clean(img):
    """What is almost solid becomes solid, haze goes, and the clear parts take the colour beside them."""
    a = np.array(img.convert("RGBA"))
    solid = a[..., 3] >= 128
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    return Image.fromarray(np.dstack([a[..., :3][near[0], near[1]], np.where(solid, 255, 0).astype(np.uint8)]), "RGBA")


def small(img, size):
    if img.size == size:
        return img
    rgb = img.convert("RGB").resize(size, Image.LANCZOS)
    return rgb if img.mode != "RGBA" else Image.merge("RGBA", (*rgb.split(), img.getchannel("A").resize(size, Image.BOX)))


def each(folder):
    for f in sorted(os.listdir(os.path.join(SRC, folder))):
        yield f[:-4], Image.open(os.path.join(SRC, folder, f))


def main():
    done = 0

    def save(img, to):
        nonlocal done
        path = os.path.join(ROOT, "assets", to)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path, optimize=True)
        done += 1

    for name, img in each("portraits"):
        save(small(img.convert("RGB"), (512, 512)), "codex/portraits/%s.png" % FACES.get(name, name))
    for name, img in each("furniture"):
        save(clean(img), "codex/furniture/%s.png" % name)
    for name, img in each("icons"):
        if name == "menu_character":
            save(small(clean(img), (128, 128)), "codex/hud/character.png")
        elif name.startswith("stat_"):
            name = name[5:]
            save(small(clean(img), (96, 96)), "codex/kit/icons/%s.png" % STATS.get(name, name))
        else:
            save(small(clean(img), (96, 96)), "ui/guild/class_%s.png" % CLASSES[name[6:]])
    for name, img in each("ui"):
        if name in ("companion_frame", "mark_fallen"):  # also seen in Ashbrook, beside whoever is hired
            save(clean(img) if name == "companion_frame" else small(clean(img), (96, 96)), "guild/ui/%s.png" % name)
        elif name == "quest_sheet":
            save(clean(img), "ui/guild/quest_sheet.png")
        else:
            save(small(clean(img), (96, 96)), "ui/guild/%s.png" % name)
    print(done, "pictures")


main()
