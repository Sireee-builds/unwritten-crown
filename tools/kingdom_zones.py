"""Where the monsters of the kingdom live: writes data/maps/kingdom_foes.json and checks that
every place has room, can be walked to, and leaves the people outside and the road from
Ashbrook alone. Picture: python3 -I tools/kingdom_zones.py OUT.png"""
import glob
import json
import os
import sys
import zlib
from collections import deque

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CELL = 16

# monster, levels, how many, x, y, width, height, more
Z = [
    # the Royal Fields: easy by the road, harder the farther one goes from it
    ("field_hound", 30, 31, 4, 850, 4080, 700, 430), ("field_hound", 30, 32, 4, 1250, 5080, 800, 480), ("field_hound", 31, 33, 4, 250, 5250, 700, 480),
    ("field_hound", 32, 33, 4, 4000, 5880, 800, 330),
    ("bandit", 30, 32, 3, 2200, 5150, 650, 450), ("bandit", 31, 33, 3, 2550, 4000, 600, 420), ("bandit", 32, 34, 4, 1150, 3050, 800, 520), ("bandit", 33, 35, 4, 4500, 3080, 750, 330),
    ("bandit_archer", 33, 35, 2, 1250, 2750, 700, 380), ("bandit_archer", 34, 36, 3, 2150, 3050, 650, 480), ("bandit_archer", 35, 37, 3, 550, 6250, 700, 480), ("bandit", 34, 35, 3, 650, 6150, 700, 500),
    ("bandit_brute", 35, 37, 2, 1900, 6350, 750, 550), ("bandit_brute", 36, 38, 2, 2250, 2050, 600, 520), ("bandit_brute", 37, 39, 2, 700, 7100, 800, 500),
    ("cursed_scarecrow", 35, 37, 4, 120, 2650, 800, 520, {"night": True}), ("cursed_scarecrow", 36, 38, 4, 900, 1500, 800, 520, {"night": True}), ("cursed_scarecrow", 38, 40, 4, 640, 380, 850, 450, {"night": True}),
    ("field_hound", 32, 33, 4, 1700, 200, 700, 480), ("bandit", 34, 35, 3, 300, 1500, 600, 500),
    ("toll_master", 38, 38, 1, 2900, 5400, 380, 340), ("bandit", 34, 35, 2, 2800, 5330, 520, 460),
    ("bandit_captain", 40, 40, 1, 1260, 8420, 380, 340), ("bandit_archer", 36, 38, 3, 850, 8250, 500, 750), ("bandit", 35, 35, 3, 1650, 8250, 420, 750), ("bandit_brute", 38, 40, 2, 1000, 8180, 900, 300),
    # Ironridge
    ("rock_beetle", 40, 42, 2, 7900, 3300, 600, 480), ("rock_beetle", 41, 43, 2, 8750, 3150, 650, 450), ("rock_beetle", 41, 43, 2, 8900, 4750, 700, 480),
    ("mountain_wolf", 40, 42, 4, 9500, 3000, 750, 450), ("mountain_wolf", 42, 44, 4, 9650, 4500, 550, 600), ("mountain_wolf", 43, 45, 4, 9700, 1750, 700, 400), ("mountain_wolf", 43, 45, 4, 9300, 1080, 700, 320),
    ("orc_fighter", 43, 45, 3, 9700, 3650, 600, 500), ("orc_fighter", 44, 46, 3, 10600, 3050, 650, 480), ("orc_shaman", 45, 46, 1, 10650, 3050, 550, 450),
    ("orc_fighter", 46, 48, 4, 10450, 4050, 500, 850), ("orc_fighter", 46, 48, 2, 11250, 4050, 400, 800), ("orc_shaman", 46, 48, 2, 10700, 4650, 750, 300), ("ironridge_captain", 48, 48, 1, 10900, 4250, 360, 320),
    ("mountain_troll", 45, 47, 2, 10250, 2000, 700, 480), ("mountain_troll", 46, 48, 2, 9750, 200, 650, 330), ("mountain_troll", 48, 50, 2, 10700, 900, 700, 420), ("troll_chief", 50, 50, 1, 11060, 220, 400, 320),
    # Shadowfen
    ("swamp_leech", 50, 51, 4, 4600, 6500, 700, 400), ("swamp_leech", 50, 52, 4, 6500, 6400, 550, 380), ("swamp_leech", 51, 53, 4, 5250, 7000, 480, 480), ("swamp_leech", 52, 53, 3, 7000, 7500, 600, 480),
    ("cursed_crow", 50, 52, 4, 3650, 6700, 600, 480), ("cursed_crow", 52, 54, 4, 4850, 7750, 500, 330), ("cursed_crow", 53, 55, 4, 7050, 6200, 550, 420),
    ("skeleton_warrior", 53, 55, 4, 4950, 7150, 350, 450), ("skeleton_warrior", 54, 56, 3, 4500, 7850, 600, 380), ("skeleton_warrior", 56, 58, 4, 6100, 7550, 650, 480),
    ("undead_knight", 55, 57, 2, 3650, 7250, 350, 380), ("undead_knight", 57, 59, 2, 7050, 8150, 600, 400), ("undead_knight", 58, 60, 2, 5450, 8550, 480, 380), ("cursed_guardian", 58, 58, 1, 6780, 7640, 340, 300),
    ("shadow_assassin", 58, 59, 3, 3800, 8420, 700, 420), ("shadow_assassin", 58, 60, 3, 3250, 8650, 500, 500), ("swamp_wraith", 60, 60, 1, 6300, 8570, 400, 340),
    # the Scorchlands
    ("ember_slime", 60, 61, 4, 4400, 2350, 650, 420), ("ember_slime", 60, 62, 4, 7100, 2700, 650, 480), ("ember_slime", 61, 63, 4, 5550, 2150, 600, 330),
    ("fire_wolf", 60, 62, 4, 7850, 1300, 420, 480), ("fire_wolf", 62, 64, 4, 5900, 1850, 700, 360), ("fire_wolf", 63, 65, 4, 3950, 2100, 650, 380),
    ("ashen_bandit", 63, 65, 3, 6950, 2050, 700, 420), ("ashen_bandit", 65, 67, 4, 6100, 250, 480, 480), ("ashen_bandit", 66, 68, 3, 7150, 200, 480, 480),
    ("lava_golem", 65, 67, 2, 5050, 1150, 650, 480), ("lava_golem", 67, 69, 2, 7100, 1050, 550, 480), ("lava_golem", 68, 70, 2, 3900, 700, 420, 500),
    ("infernal_knight", 68, 69, 2, 5780, 780, 420, 380), ("infernal_knight", 68, 70, 2, 5200, 640, 520, 400), ("flame_demon", 68, 68, 1, 6080, 1050, 380, 340), ("flame_tyrant", 70, 70, 1, 5300, 230, 400, 340),
    # the Forgotten Crownlands
    ("ancient_guardian", 70, 72, 2, 8450, 6150, 700, 450), ("ancient_guardian", 71, 73, 2, 9700, 7350, 650, 450), ("ancient_guardian", 71, 73, 2, 10300, 6050, 650, 450),
    ("corrupted_knight", 70, 72, 4, 9350, 6100, 650, 420), ("corrupted_knight", 72, 74, 4, 8450, 7050, 600, 420), ("corrupted_knight", 73, 75, 4, 11150, 6250, 600, 420),
    ("abyssal_beast", 73, 75, 2, 9350, 8000, 600, 450), ("abyssal_beast", 75, 77, 2, 8550, 8300, 750, 450), ("abyssal_beast", 76, 78, 2, 9600, 8750, 650, 420),
    ("fallen_champion", 75, 77, 3, 10250, 7680, 520, 420), ("fallen_champion", 77, 79, 3, 8600, 8850, 700, 380), ("fallen_champion", 78, 80, 3, 11300, 7900, 550, 330),
    ("royal_executioner", 78, 79, 2, 10150, 8250, 420, 480), ("royal_executioner", 79, 80, 2, 10900, 8850, 600, 330), ("forgotten_king", 80, 80, 1, 10900, 8320, 400, 340),
]


def main(out=None):
    m = json.load(open(ROOT + "/data/maps/kingdom.json"))
    w, h = (int(v // CELL) for v in m["size"])
    walk = np.frombuffer(zlib.decompress(open(glob.glob(ROOT + "/assets/environments/kingdom/**/walk.dat", recursive=True)[0], "rb").read()), np.uint8).reshape(h, w)
    broad = walk.copy()  # what a large one cannot pass
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            broad |= np.roll(np.roll(walk, dy, 0), dx, 1)
    seen = np.zeros((h, w), bool)
    start = (int(m["west"] // CELL), 8)
    seen[start] = True
    todo = deque([start])
    while todo:
        y, x = todo.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and not seen[ny, nx] and not walk[ny, nx]:
                seen[ny, nx] = True
                todo.append((ny, nx))
    folk = [v["day"][0][:2] for v in json.load(open(ROOT + "/data/npcs/kingdom_days.json"))["people"].values() if v.get("day")]
    foes = {e["id"]: e for e in json.load(open(ROOT + "/data/enemies/kingdom.json"))["enemies"]}
    c = m["city"]
    zones, bad = [], 0
    for enemy, lo, hi, count, x, y, rw, rh, *more in Z:
        part = (slice(y // CELL, (y + rh) // CELL), slice(x // CELL, (x + rw) // CELL))
        free = float((broad[part] == 0).mean())
        there = float(seen[part][walk[part] == 0].mean())
        away = min(max(max(x - fx, fx - x - rw, 0), max(y - fy, fy - y - rh, 0)) for fx, fy in folk)
        land = m["lands"][int(m["land"][(y + rh // 2) // 64][(x + rw // 2) // 64])]
        ills = []
        some = float((walk[part] == 0).mean())
        if some < 0.55 or free < 0.12: ills.append("little room %.2f %.2f" % (some, free))
        if there < 0.95: ills.append("cannot be reached %.2f" % there)
        if away < 230: ills.append("a citizen %d away" % away)
        if x < 3500 and y < m["west"] + 170 and y + rh > m["west"] - 170: ills.append("on the road")
        if x < c[0] + c[2] + 200 and x + rw > c[0] - 200 and y < c[1] + c[3] + 200 and y + rh > c[1] - 200: ills.append("by the city")
        if land.replace("The ", "").lower() != foes[enemy]["land"].replace("The ", "").replace("the ", "").lower(): ills.append("in " + land)
        if lo < foes[enemy]["level"][0] or hi > foes[enemy]["level"][1]: ills.append("levels")
        if ills:
            bad += 1
            print(enemy, x, y, ", ".join(ills))
        zones.append(dict(enemy=enemy, level=[lo, hi], count=count, rect=[x, y, rw, rh], **(more[0] if more else {})))
    json.dump({"_comment": "Written by tools/kingdom_zones.py.", "zones": zones}, open(ROOT + "/data/maps/kingdom_foes.json", "w"), indent=None, separators=(",", ":"))
    print(len(zones), "places,", sum(z["count"] for z in zones), "monsters,", len({z["enemy"] for z in zones}), "kinds,", bad, "to look at")
    if out:
        from PIL import Image, ImageDraw
        colours = np.array([(170, 150, 60), (140, 60, 40), (130, 130, 140), (60, 110, 70), (120, 90, 150)], np.uint8)
        land = np.kron(np.array([[int(k) for k in r] for r in m["land"]]), np.ones((4, 4), int))[:h, :w]
        land = np.pad(land, ((0, h - land.shape[0]), (0, w - land.shape[1])), "edge")
        im = colours[land]
        im[walk > 0] = im[walk > 0] // 3
        im[~seen & (walk == 0)] = (0, 0, 0)
        im = Image.fromarray(im).resize((w * 2, h * 2), 0)
        d = ImageDraw.Draw(im)
        for a in m["areas"]:
            r = [v / 8 for v in a["rect"]]
            d.rectangle([r[0], r[1], r[0] + r[2], r[1] + r[3]], outline=(255, 230, 0))
        for fx, fy in folk:
            d.ellipse([fx / 8 - 3, fy / 8 - 3, fx / 8 + 3, fy / 8 + 3], fill=(0, 255, 255))
        for z in zones:
            r = [v / 8 for v in z["rect"]]
            d.rectangle([r[0], r[1], r[0] + r[2], r[1] + r[3]], outline=(255, 60, 60), width=2)
            d.text((r[0] + 3, r[1] + 2), "%s %d" % (z["enemy"], z["count"]), fill=(255, 255, 255))
        im.save(out)


main(*sys.argv[1:2])
