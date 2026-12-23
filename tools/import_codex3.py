"""Brings Codex's third batch (codex_assets/batch3) into the game . World art keeps four
pixels for every game pixel (HD below) and is drawn scaled down, so the detail
of the paintings survives at any window size. Ground textures, rooms, logo and
title-screen layers keep their original resolution.

Run:  python3 -I tools/import_codex3.py [source_folder]
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = os.path.join(ROOT, "assets", "environments", "greenfield")
OUT = os.path.join(ROOT, "assets", "codex")
HD = 4  # texture pixels per game pixel
# things that stand on the ground are shaded toward their foot, so they sit in it
GROUNDED = ("cottage lodge hall farmhouse shop forge house_stone house_tile well stall_red stall_slate furnace tent_0 tent_1 "
            "hut_ruin_0 hut_ruin_1 cave den ruin_wall pillar pillar_short haystack barrel crate notice_board goblin_rack").split()
SIZES = os.path.join(ROOT, "data", "maps", "prop_sizes.json")

PROPS = {  # folder -> {name: size}; None keeps the size of the prop it replaces
    "buildings": dict.fromkeys("cottage lodge hall farmhouse shop forge house_stone house_tile".split()),
    "village": dict(dict.fromkeys("well stall_red stall_slate lamp signpost barrel crate haystack cart fence_h fence_v anvil furnace".split()),
                    bench=(40, 24), notice_board=(40, 48), flower_box=(32, 16)),
    "nature": dict.fromkeys("oak_0 oak_1 oak_2 oak_olive pine_0 pine_1 pine_2 bush bush_berry rock rock_small stump fallen_log tuft tuft_b reeds "
                            "blooms_0 blooms_1 blooms_2 blooms_3 mushrooms".split()),
    "water": {"bridge": (176, 72), "lily_pad": (20, 14), "lily_flower": (20, 18), "shore_rocks": (48, 20), "dock": (64, 48)},
    "farm": {"wheat_clump": (24, 30), "crop_cabbage": (20, 16), "crop_turnip": (20, 18), "scarecrow": (36, 60)},
    "gather": dict.fromkeys("herb herb_empty log_pile log_pile_empty ore_copper ore_copper_empty ore_iron ore_iron_empty chest chest_open".split()),
    "camp": dict(dict.fromkeys("tent_0 tent_1 campfire totem spikes bones".split()), goblin_banner=(32, 64), goblin_rack=(56, 44), cook_pot=(36, 36)),
    "wild": dict.fromkeys("cave den pillar pillar_short ruin_wall hut_ruin_0 hut_ruin_1".split()),
}
FURNITURE = {"bed": (48, 72), "bed_double": (72, 76), "table": (64, 44), "long_table": (128, 48), "chair": (24, 36), "stool": (20, 20),
             "elder_chair": (40, 60), "hearth": (72, 80), "cupboard": (48, 64), "wardrobe": (48, 72), "bookshelf": (56, 64),
             "shop_shelf": (72, 64), "shop_counter": (112, 44), "sacks": (40, 36), "cooking_pot": (32, 36), "bucket": (20, 24),
             "loom": (64, 60), "workbench": (80, 48), "weapon_rack": (56, 52), "armor_stand": (32, 56), "quench_tub": (40, 32),
             "rug_red": (96, 56), "rug_green": (96, 56), "pelt_rug": (72, 56), "trophy_antlers": (48, 32), "wall_banner": (28, 56),
             "candle_stand": (16, 40), "plant_pot": (20, 28), "map_table": (72, 48)}
ROOMS = "home lodge hall farmhouse shop forge house_stone house_tile".split()
GROUND = "grass_meadow grass_forest grass_grove dirt_road cobble camp_dirt rocky_ground farm_soil wheat_field sand_shore flagstone_ruin water_deep water_shallow".split()
FX = {  # name: (frames, frame width, frame height)
    "fire_campfire": (4, 32, 32), "fire_furnace": (4, 32, 32), "smoke": (4, 32, 48), "water_sparkle": (4, 16, 16), "slash": (4, 72, 72),
    "spark": (4, 24, 24), "puff": (5, 16, 16), "ice_burst": (4, 56, 56), "firebolt": (4, 16, 16), "arcane_bolt": (4, 12, 12),
    "arrow": (1, 22, 5), "stone": (1, 12, 12), "ring_gold": (1, 64, 64), "ring_arcane": (1, 64, 64)}
# title screen: shown large, so kept near screen size
BIG = {"menu": {n: (1536, 864) for n in "sky mountains castle village trees".split()},
       "menu_anim": {"cloud_0": (320, 128), "cloud_1": (320, 128), "cloud_2": (320, 128), "birds": (256, 64), "castle_flag": (192, 48),
                     "menu_smoke": (256, 64), "window_glow": (64, 64), "firefly": (16, 16), "leaf": (96, 24), "torch_flame": (192, 48)},
       "logo": {"emblem": (512, 512), "wordmark": (768, 256), "logo_full": (768, 512), "wordmark_line": (768, 128),
                "app_icon": (256, 256), "web_cover": (1536, 864)},
       "menu_ui": {"menu_button": (320, 60), "menu_button_hover": (320, 60), "menu_button_pressed": (320, 60),
                   "menu_button_disabled": (320, 60), "icon_new_game": (64, 64), "icon_continue": (64, 64), "icon_load": (64, 64),
                   "icon_settings": (64, 64), "icon_credits": (64, 64), "icon_exit": (64, 64), "save_slot": (640, 160),
                   "slider_track": (256, 24), "slider_knob": (28, 28), "check_off": (28, 28), "check_on": (28, 28),
                   "credits_frame": (640, 640), "loading_emblem": (512, 128), "menu_divider": (512, 32)}}


def load(source, folder, name):
    path = os.path.join(source, folder, name + ".png")
    if not os.path.isfile(path) or os.path.islink(path):
        sys.exit("missing " + folder + "/" + name)
    return Image.open(path).convert("RGBA")


def save(img, *parts):
    path = os.path.join(*parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)


def fit(img, size, factor=HD):
    """To `factor` times the game size, never larger than the painting."""
    target = (size[0] * factor, size[1] * factor)
    if target[0] > img.width:
        target = img.size
    out = img.resize(target, Image.LANCZOS)
    return out


def ground_shade(img):
    """Darken the last few rows: the soft occlusion where a wall meets earth."""
    a = np.asarray(img, np.float32).copy()
    band = max(8, img.height // 11)
    k = np.linspace(0.0, 1.0, band) ** 1.6
    a[-band:, :, :3] *= (1.0 - 0.55 * k)[:, None, None]
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def main():
    source = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "codex_assets", "batch3")
    n = 0
    with open(SIZES) as f:
        sizes = json.load(f)  # game size of each prop that replaced code-drawn art
    for folder, names in PROPS.items():
        for name, size in names.items():
            img = fit(load(source, folder, name), size or sizes[name])
            if name in GROUNDED:
                img = ground_shade(img)
            save(img, ENV, "props", name + ".png")
            n += 1
    for name, size in FURNITURE.items():
        save(fit(load(source, "furniture", name), size), OUT, "furniture", name + ".png")
    for name in ROOMS:
        save(fit(load(source, "interiors", "room_" + name), (448, 288)), OUT, "interiors", "room_" + name + ".png")
    for name in GROUND:
        save(load(source, "ground", name).convert("RGB"), OUT, "ground", name + ".png")
    for name, (frames, w, h) in FX.items():
        save(fit(load(source, "effects", name), (frames * w, h)), ROOT, "assets", "fx", name + ".png")
    for folder, names in BIG.items():
        for name, size in names.items():
            img = load(source, folder, name)
            if folder == "menu_ui":  # drawn at their own size by the interface
                out = img.resize(size, Image.LANCZOS)
            elif folder == "menu_anim":
                out = img.resize((size[0] * 2, size[1] * 2), Image.LANCZOS)
            else:  # backdrop layers and the logo keep the painted resolution
                out = img
            if name in ("sky", "web_cover", "app_icon"):
                out = out.convert("RGB")
            save(out, OUT, folder, name + ".png")
    for name in "mother hunter elder farmer villager_1 villager_2 villager_3".split():
        save(load(source, "portraits", name).convert("RGB").resize((512, 512), Image.LANCZOS), OUT, "portraits", name + ".png")
    save(load(source, "boss", "ancient_forest_beast").convert("RGB").resize((512, 512), Image.LANCZOS), OUT, "portraits", "ancient_forest_beast.png")
    marker = load(source, "boss", "boss_marker")
    save(marker.crop(marker.getchannel("A").getbbox()).resize((32, 32), Image.LANCZOS), OUT, "markers", "boss.png")
    n += len(FURNITURE) + len(ROOMS) + len(GROUND) + len(FX) + sum(map(len, BIG.values())) + 9
    print("imported %d images" % n)


if __name__ == "__main__":
    main()
