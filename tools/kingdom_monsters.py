"""The designs of the kingdom's monsters to choose from, one sheet for each land:
docs/samples/kingdom_monsters_*.png. The drawings are in hero_source/kingdom_monsters/.

    python3 tools/kingdom_monsters.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = "assets/codex/ground/"
# land, sheet, ground, its colour, [(file, name, level, suggested version, versions with a part cut off)]
LANDS = [
    ("Royal Fields", "1_royal_fields", G + "grass_meadow.png", (.62, .6, .5), [
        ("field_hound", "Field Hound", "30–31", "B", ""), ("bandit", "Bandit", "30–32", "A", ""), ("bandit_archer", "Bandit Archer", "31–33", "A", ""), ("bandit_brute", "Bandit Brute", "32–34", "B", ""),
        ("cursed_scarecrow", "Cursed Scarecrow", "32–34", "B", ""), ("toll_master", "The Toll Master", "33, mini-boss", "A", ""), ("bandit_captain", "Bandit Captain", "34, BOSS", "A", "B")]),
    ("Ironridge", "2_ironridge", "hero_source/kingdom_monsters/snow.png", (.62, .62, .64), [
        ("rock_beetle", "Rock Beetle", "34–35", "B", ""), ("mountain_wolf", "Mountain Wolf", "34–36", "A", ""), ("orc_fighter", "Orc Fighter", "35–37", "B", ""), ("orc_shaman", "Orc Shaman", "36–37", "A", ""),
        ("mountain_troll", "Mountain Troll", "36–38", "A", ""), ("ironridge_captain", "Ironridge Captain", "37, mini-boss", "B", "A"), ("troll_chief", "Ironhide Troll Chief", "38, BOSS", "A", "")]),
    ("Shadowfen", "3_shadowfen", G + "grass_grove.png", (.85, 1.0, .8), [
        ("swamp_leech", "Swamp Leech", "38–39", "B", ""), ("cursed_crow", "Cursed Crow", "38–40", "A", ""), ("skeleton_warrior", "Skeleton Warrior", "39–41", "B", ""), ("undead_knight", "Undead Knight", "40–42", "A", ""),
        ("shadow_assassin", "Shadow Assassin", "41–42", "A", ""), ("cursed_guardian", "Cursed Guardian", "41, mini-boss", "A", ""), ("swamp_wraith", "The Swamp Wraith", "42, BOSS", "C", "")]),
    ("The Scorchlands", "4_ashenfall", G + "rocky_ground.png", (.8, .66, .68), [
        ("ember_slime", "Ember Slime", "42–43", "B", ""), ("fire_wolf", "Fire Wolf", "42–44", "A", ""), ("ashen_bandit", "Ashen Bandit", "43–45", "A", ""), ("lava_golem", "Lava Golem", "44–46", "B", ""),
        ("infernal_knight", "Infernal Knight", "45–46", "B", ""), ("flame_demon", "Flame Demon", "45, mini-boss", "A", "B"), ("flame_tyrant", "The Flame Tyrant", "46, BOSS", "A", "")]),
    ("Forgotten Crownlands", "5_crownlands", G + "flagstone_ruin.png", (.95, .9, 1.1), [
        ("ancient_guardian", "Ancient Guardian", "46–47", "B", "A"), ("corrupted_knight", "Corrupted Knight", "46–48", "A", ""), ("abyssal_beast", "Abyssal Beast", "47–49", "A", ""), ("fallen_champion", "Fallen Champion", "48–50", "A", ""),
        ("royal_executioner", "Royal Executioner", "49–50", "B", "A"), ("forgotten_king", "The Forgotten King", "50, BOSS", "A", "")]),
]
GOLD, PALE, DARK = (226, 192, 124), (236, 233, 224), (24, 25, 30)


def main():
    font = lambda f, n: ImageFont.truetype(os.path.join(ROOT, "assets/fonts/%s.woff2" % f), n)
    big, name_f, small, tag = font("Cinzel-Bold", 60), font("Cinzel-Bold", 32), font("Inter-SemiBold", 21), font("Inter-SemiBold", 30)
    W, n = 1640, 0
    for land, sheet, ground, colour, foes in LANDS:
        g = Image.open(os.path.join(ROOT, ground)).convert("RGB")
        g = Image.fromarray((np.asarray(g) * np.array(colour)).clip(0, 255).astype("uint8"))
        few, boss = foes[:-1], foes[-1]
        rows = -(-len(few) // 2)
        o = Image.new("RGB", (W, 110 + rows * 470 + 620), (30, 31, 37))
        d = ImageDraw.Draw(o)
        d.text((W // 2, 56), land, font=big, fill=GOLD, anchor="mm")

        def card(foe, x, y, w, h, z):
            f, name, level, mine, cut = foe
            d.text((x + 12, y + 28), "%d. %s" % (n, name), font=name_f, fill=GOLD, anchor="lm")
            d.text((x + w - 12, y + 30), "Level " + level, font=small, fill=PALE, anchor="rm")
            versions = [v for v in "ABC" if os.path.exists(os.path.join(ROOT, "hero_source/kingdom_monsters", "%s_%s.png" % (f, v)))]
            c = w // len(versions)
            for i, v in enumerate(versions):
                b = g.crop((i * 120, 0, i * 120 + c - 8, h - 62))
                im = Image.open(os.path.join(ROOT, "hero_source/kingdom_monsters", "%s_%s.png" % (f, v))).convert("RGBA")
                im = im.crop(im.getbbox())
                k = min(z, (b.width - 16) / im.width, (b.height - 26) / im.height)
                im = im.resize((round(im.width * k), round(im.height * k)), Image.NEAREST if k == int(k) else Image.LANCZOS)
                shade = Image.new("L", b.size, 0)
                q = int(im.width * .36)
                ImageDraw.Draw(shade).ellipse((b.width // 2 - q, b.height - 18 - q // 4, b.width // 2 + q, b.height - 18 + q // 4), fill=105)
                b.paste((8, 8, 12), (0, 0), shade)
                b.paste(im, ((b.width - im.width) // 2, b.height - 14 - im.height), im)
                bd = ImageDraw.Draw(b)
                bd.rounded_rectangle((8, 8, 84, 52), 8, fill=GOLD if v == mine else DARK)
                bd.text((46, 30), "%d%s" % (n, v), font=tag, fill=DARK if v == mine else GOLD, anchor="mm")
                if v in cut:
                    bd.rounded_rectangle((b.width - 158, 12, b.width - 8, 46), 8, fill=(120, 34, 30))
                    bd.text((b.width - 83, 29), "part cut off", font=small, fill=PALE, anchor="mm")
                o.paste(b, (x + i * c + 4, y + 54))

        for i, foe in enumerate(few):
            n += 1
            card(foe, 20 + i % 2 * 800, 110 + i // 2 * 470, 800, 466, 2)
        n += 1
        card(boss, 20, 110 + rows * 470, 1600, 610, 2)
        o.save(os.path.join(ROOT, "docs/samples/kingdom_monsters_%s.png" % sheet), optimize=True)
        print(land, o.size, n)


if __name__ == "__main__":
    main()
