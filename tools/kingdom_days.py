"""Where the people of Valedorn live and where they go, for data/npcs/kingdom_days.json.

    python3 tools/kingdom_days.py

Reads the map (data/maps/kingdom.json, walk.dat) and the people (data/npcs/kingdom.json).
Every place is moved to the nearest spot where a person can stand and that can be
reached on foot from their door; the program stops if there is none close by. Run
it again after the city has been built anew.

  doors    the front door of every building one can visit
  parts    the pieces of the map in which people find their way: [x, y, w, h]
  people   door, day, evening, night: places as [x, y, facing], ["home"] or ["in", building]
           walk: {from, to, stops}: once a day, in this order
"""
import json
import os
import random
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_kingdom import HOUSES  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAP = json.load(open(os.path.join(ROOT, "data", "maps", "kingdom.json")))
FOLK = json.load(open(os.path.join(ROOT, "data", "npcs", "kingdom.json")))["npcs"]
FOLK = {k: v for k, v in FOLK.items() if not v.get("away")}
C = 16
W, H = MAP["size"][0] // C, MAP["size"][1] // C
SHUT = np.frombuffer(zlib.decompress(open(os.path.join(ROOT, "assets/environments/kingdom/walk.dat"), "rb").read()), np.uint8).reshape(H, W) > 0
NAMES = list(MAP["sprites"])
PROPS = [(NAMES[t[0]], t[1], t[2], t[4]) for q in MAP["squares"].values() for t in q.get("t", []) if not isinstance(t[0], str)]
X, Y, CW, CH = MAP["city"]
CITY = [X - 460, Y - 420, CW + 920, CH + 900]  # and the ground in front of its gates
VISIT = {"tavern": "tavern", "guild": "guild_hall", "potions": "potion_shop", "robes": "robe_maker", "jewels": "jeweller", "books": "spellbook_shop", "forge": "great_forge", "castle": "castle_front", "own": "own_house_1"}
STREETS = [4128, 4328, 4538, 4748, 4968, 5168, 5368]
D, U, L, R = "down", "up", "left", "right"


def reach(part, seeds):
    """All squares of this part of the map one can walk to from the most of these places."""
    x0, y0, x1, y1 = part[0] // C, part[1] // C, (part[0] + part[2]) // C, (part[1] + part[3]) // C
    x0, y0, x1, y1 = max(3, x0), max(3, y0), min(W - 3, x1), min(H - 3, y1)
    seen, best = np.zeros((H, W), np.int32), (0, None)
    votes = {}
    n = 0
    for sx, sy in seeds:
        near = sorted(((i - sx / C) ** 2 + (j - sy / C) ** 2, j, i) for j in range(int(sy // C) - 4, int(sy // C) + 5) for i in range(int(sx // C) - 4, int(sx // C) + 5) if x0 <= i < x1 and y0 <= j < y1 and not SHUT[j, i])
        if not near:
            continue
        _d, j, i = near[0]
        if seen[j, i] == 0:
            n += 1
            stack = [(j, i)]
            seen[j, i] = n
            while stack:
                a, b = stack.pop()
                for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if y0 <= c < y1 and x0 <= d < x1 and not SHUT[c, d] and seen[c, d] == 0:
                        seen[c, d] = n
                        stack.append((c, d))
        votes[seen[j, i]] = votes.get(seen[j, i], 0) + 1
    k = max(votes, key=votes.get)
    return seen == k


STEPS = []  # in front of every door: nobody stands about there


def free(ground, x, y, far, room=1, below=False):
    """The nearest spot to stand on, with room around it."""
    best = None
    for j in range(int((y - far) // C), int((y + far) // C) + 1):
        for i in range(int((x - far) // C), int((x + far) // C) + 1):
            if not (1 < i < W - 2 and 1 < j < H - 2) or not ground[j, i] or (below and j * C + 8 < y - 6):
                continue
            if room and not ground[j - room:j + room + 1, i - room:i + room + 1].all():
                continue
            if not below and any(abs(i * C + 8 - a) < 34 and abs(j * C + 8 - b) < 34 for a, b in STEPS):
                continue
            d = ((i * C + 8 - x) ** 2 + (j * C + 8 - y) ** 2) ** 0.5
            if d <= far and (best is None or d < best[0]):
                best = (d, i * C + 8, j * C + 8)
    return best


def door_of(p):
    name, x, y, flip = p
    return x + HOUSES.get(name, 0) * (-1 if flip else 1), y + 4


def doorstep(ground, x, y, who):
    spot = free(ground, x, y + 10, 60, 0, True) or free(ground, x, y + 10, 90, 0)
    if spot is None:
        raise SystemExit("nobody can walk to the door of %s at %d, %d" % (who, x, y))
    return [round(spot[1]), round(spot[2]) - 8]


# --- the city -------------------------------------------------------------------
rng = random.Random(30)
POOL = [(5480, 4950, D), (5720, 4950, D), (5450, 5170, D), (5750, 5170, D), (5510, 5110, D), (5690, 5110, D), (5520, 5060, R), (5680, 5060, L), (5600, 5120, U), (5480, 5260, D), (5720, 5260, D),
        (4700, 5150, D), (4640, 5236, D), (4760, 5236, D), (4620, 5150, R), (4790, 5150, L), (5110, 4716, U), (5260, 4716, U), (5430, 4716, U), (5790, 4716, U), (5950, 4716, U), (6110, 4716, U)]
for y in STREETS:
    for x in range(4470, 6780, 118):
        if not (4930 < x < 6270 and y < 4700) and not (5240 < x < 5960 and 4790 < y < 5336):
            POOL.append((x + rng.randint(-30, 30), y + rng.randint(-8, 10), rng.choice((D, D, D, L, R, U))))
STALLS = {"market_baker": (5318, 4898), "market_fruit": (5318, 5032), "market_flowers": (5318, 5166), "market_butcher": (5318, 5300),
          "market_fish": (5882, 4898), "market_cloth": (5882, 5032), "market_toys": (5882, 5166), "trader": (5882, 5300)}
SHOPS = {"guild_master": "guild", "tavern_keeper": "tavern", "potion_seller": "potions", "robe_maker": "robes", "jeweller": "jewels", "spellbook_keeper": "books", "master_smith": "forge"}
DESKS = ("guild_quests", "guild_hiring")  # they stand behind the tables of the guild hall all day
OWN = {  # where these go besides, or instead
    "town_crier": [(5560, 5110, D), (5640, 5110, D), (5600, 4740, D), (5110, 4730, D), (6100, 4760, D), (5600, 5200, D)],
    "city_scribe": [(5418, 5086, D), (5418, 5086, D), (5200, 4740, U), (5920, 4740, U)], "city_teacher": [(4700, 5150, D), (4640, 5236, D), (5782, 5086, D), (5920, 4740, U)],
    "city_beggar": [(5540, 4990, D), (5660, 4990, D), (5440, 4740, D)], "city_bard": [(6050, 4730, D), (6140, 4730, D), (5640, 5110, D), (5560, 5110, D)],
    "city_student": [(5920, 4720, U), (5960, 4730, D), (5880, 4740, U), (4700, 5150, D)], "city_pilgrim": [(5600, 4560, U), (4700, 5150, U), (5480, 4560, U), (5600, 5200, D)],
    "home_soldier": [(5782, 5086, D), (5782, 5086, D), (6300, 5168, D)], "city_gardener": [(4700, 5150, U), (4620, 5150, R), (4790, 5150, L), (4780, 5290, D), (4600, 5290, D)],
    "city_mason": [(4470, 5000, L), (4470, 4600, L), (6400, 3900, U), (6560, 3900, U)], "city_hunter": [(4470, 4760, D), (5318, 5342, U), (4560, 4968, D)],
    "city_washer": [(4700, 5150, D), (5600, 5120, U), (5368, 5168, D)], "city_carter": [(4470, 4790, R), (6700, 4790, L), (5440, 4960, D), (5600, 5250, U), (6480, 4000, D)],
    "city_cooper": [(6150, 4740, U), (6060, 4968, D), (5760, 4960, D)], "city_apothecary": [(5290, 4730, U), (4640, 5290, U), (5318, 5206, U)],
    "city_astronomer": [(5960, 4730, D), (6640, 4128, U), (6480, 4128, U)], "city_physician": [(5290, 4740, U), (4700, 4328, D), (5100, 5168, D)],
    "noble_heiress": [(5540, 5110, D), (5770, 4730, U), (4700, 4128, D)], "noble_collector": [(5770, 4740, U), (5882, 5342, U), (4760, 4128, D)],
    "home_noble": [(5450, 4730, U), (5770, 4730, U), (4620, 4128, D)], "noble_lord": [(4660, 4128, D), (5110, 4740, U), (5690, 4740, D)],
    "home_weaver": [(5882, 5072, U), (4560, 4538, D)], "home_tailor": [(5450, 4740, D), (5882, 5072, U)], "city_midwife": [(5150, 5168, D), (5300, 5368, D)],
    "city_mother": [(4700, 5150, D), (5318, 5206, U), (5150, 5368, D)], "city_grandmother": [(5418, 5086, D), (4760, 5236, D)], "home_widow": [(5600, 5368, D), (5318, 5342, U)]}
DISTRICT = {"west": (4650, 4600), "low": (5300, 5250), "noble": (4700, 4150), "centre": (6200, 5000), "streets": (6450, 4400), "castle": (6450, 4250)}
TAVERN = ["city_bard", "home_soldier", "city_mason", "city_carter", "city_cooper", "city_hunter", "market_butcher", "home_tailor", "trader", "city_scribe", "city_student", "market_fish", "noble_heiress", "city_astronomer"]
GATES = {  # each gate's ground by day, before the wall and just behind it, and by night inside
    "west gate": ([(4250, 4680, L), (4250, 4910, L), (4180, 4740, L), (4180, 4860, L), (4310, 4740, L), (4310, 4870, L), (4130, 4800, L), (4450, 4730, L), (4450, 4870, L), (4230, 4800, L)],
                  [(4450, 4720, L), (4450, 4880, L), (4500, 4760, L), (4500, 4850, L), (4560, 4740, R), (4560, 4800, D)]),
    "east gate": ([(6950, 4680, R), (6950, 4910, R), (7020, 4740, R), (7020, 4860, R), (6890, 4740, R), (6890, 4870, R), (7070, 4800, R), (6750, 4730, R), (6750, 4870, R), (6970, 4800, R)],
                  [(6750, 4720, R), (6750, 4880, R), (6700, 4760, R), (6700, 4850, R), (6640, 4740, L), (6640, 4800, D)]),
    "north gate": ([(6320, 3680, U), (6640, 3680, U), (6440, 3540, U), (6520, 3540, U), (6330, 3590, U), (6630, 3590, U), (6480, 3480, U), (6440, 3880, D), (6520, 3880, D)],
                   [(6430, 3880, U), (6530, 3880, U), (6420, 3950, D), (6540, 3950, D), (6480, 3920, U), (6480, 4000, D)]),
    "south gate": ([(5510, 5610, D), (5690, 5610, D), (5560, 5660, D), (5640, 5660, D), (5470, 5670, D), (5730, 5670, D), (5600, 5720, D), (5520, 5740, D), (5690, 5740, D)],
                   [(5550, 5250, D), (5650, 5250, D), (5540, 5200, D), (5660, 5200, D), (5600, 5270, D), (5600, 5180, U)])}
YARD = [(5368, 4350, D), (5832, 4350, D), (5300, 4300, D), (5900, 4300, D), (5440, 4270, D), (5760, 4270, D), (5250, 4380, D), (5950, 4380, D)]
CASTLE = {
    "king": {"day": [(5440, 4270, D), (5368, 4360, D), (5832, 4360, D), ["home"]], "evening": [["home"]],
             "walk": {"from": 570, "to": 700, "stops": [(5600, 4560, D), (5600, 4740, D), (5450, 4800, D), (5450, 4980, D), (5450, 5150, D), (5600, 5170, D), (5750, 5150, U), (5750, 4980, U), (5770, 4760, U), (5600, 4740, U), (5600, 4560, U), (5760, 4270, D)]}},
    "advisor": {"day": [(5760, 4270, D), (5900, 4300, D), (5700, 4560, D), (5920, 4740, U), ["home"]], "evening": [["home"]]},
    "guard_captain": {"day": [(5600, 4560, D), (5440, 4270, D), (4500, 4800, L), (6480, 3950, U), (6700, 4800, R), (5600, 5250, D)], "evening": [(5600, 4560, D), (5440, 4270, D)]},
    "royal_guard_a": {"day": [(5530, 4540, D), (5530, 4540, D), (5490, 4560, D)], "night": [(5530, 4540, D), (5500, 4600, D)]},
    "royal_guard_b": {"day": [(5670, 4540, D), (5670, 4540, D), (5710, 4560, D)], "night": [(5670, 4540, D), (5700, 4600, D)]},
    "royal_guard_c": {"day": [(5440, 4260, D), (5368, 4370, D), (5250, 4300, D)], "night": [(5440, 4260, D), (5300, 4380, D)], "follow": ["king", -1]},
    "royal_guard_d": {"day": [(5760, 4260, D), (5832, 4370, D), (5950, 4300, D)], "night": [(5760, 4260, D), (5900, 4380, D)], "follow": ["king", 1]},
    "castle_maid": {"day": [(5368, 4350, U), (5300, 4270, D), (5318, 5342, U), ["home"]], "evening": [(5300, 4270, D), ["home"]]},
    "castle_cook": {"day": [(5318, 5072, U), (5318, 4940, U), (5900, 4270, D), ["home"]], "evening": [["home"]]},
    "castle_gardener": {"day": [(5250, 4330, U), (5250, 4400, U), (5950, 4330, U), (5950, 4400, U), (5320, 4400, L)], "evening": [(5320, 4400, L), ["home"]]},
    "castle_priest": {"day": [(5900, 4270, D), (5600, 4560, D), (4700, 5150, D), (5540, 5110, D), ["home"]], "evening": [["home"]]}}
ROUNDS = {"patrol_a": [(5600, 5250, D), (5150, 5168, L), (4470, 5168, L), (4470, 4748, U), (5110, 4748, R), (5600, 4748, D)],
          "patrol_b": [(5450, 4960, D), (5450, 5240, D), (5750, 5240, D), (5750, 4960, D), (5600, 4740, D)],
          "patrol_c": [(6100, 4748, R), (6700, 4748, R), (6700, 5168, D), (6200, 5168, L), (6200, 5368, D), (5970, 5200, U)],
          "patrol_d": [(6480, 4000, U), (6480, 4328, D), (6700, 4538, D), (6300, 4328, U), (6300, 4128, U), (6480, 4748, D)],
          "city_lamplighter": [(5600, 4748, D), (5000, 4748, D), (4500, 4538, D), (4600, 5168, D), (5300, 5368, D), (6200, 5368, D), (6500, 4968, D), (6300, 4748, D)]}

# --- the country: where they are about, where they live (the nearest house to a place) or where they sit at night
COUNTRY = {
    "toll_keeper": ([(3200, 4790, D), (3140, 4810, D), (3240, 4760, R), (3680, 4790, L)], (3860, 4530), None),
    "bridge_guard_a": ([(3270, 4790, L), (3220, 4700, L), (3180, 4830, L), (3280, 4840, D)], None, [(3270, 4790, L), (3220, 4830, L)]),
    "bridge_guard_b": ([(3660, 4790, R), (3700, 4690, R), (3740, 4800, R), (3660, 4850, D)], None, [(3660, 4790, R), (3720, 4830, R)]),
    "fields_trader_woman": ([(3960, 4710, D), (3920, 4710, D), (4040, 4910, U), (3900, 5010, D)], (3900, 4980), None),
    "fields_farmer": ([(520, 3850, D), (450, 3870, D), (640, 3880, D), (560, 3800, D)], (370, 3790), None),
    "fields_wife": ([(360, 3830, D), (430, 3820, D), (270, 3850, D), (600, 3850, L)], (370, 3790), None),
    "fields_miller": ([(1130, 1160, D), (1060, 1180, D), (1240, 1150, D), (1180, 1230, D)], (970, 590), None),
    "fields_miller_wife": ([(1800, 1220, D), (1880, 1200, L), (1720, 1230, D), (1900, 760, D)], (1900, 710), None),
    "fields_watermiller": ([(3140, 2470, D), (3080, 2480, D), (3120, 2540, D), (3040, 2520, D)], (3196, 2440), None),
    "fields_watchman": ([(2300, 3860, D), (2450, 3870, D), (2380, 3930, D), (2540, 3850, D)], (2390, 3790), None),
    "fields_pilgrim": ([(420, 4730, U), (470, 4740, U), (360, 4750, U), (610, 4310, D)], (610, 4270), None),
    "burnt_farmer": ([(3720, 2460, U), (3780, 2520, D), (3860, 2590, U), (3680, 2540, D)], None, [(3720, 2460, U), (3780, 2520, D)]),
    "millbrook_old": ([(1950, 4640, D), (2050, 4570, D), (1900, 4660, D), (1980, 4720, D)], (1760, 4650), None),
    "millbrook_woman": ([(2060, 4500, D), (1980, 4600, U), (1860, 4530, D), (2100, 4560, D)], (2060, 4460), None),
    "pass_guard_a": ([(8700, 4300, L), (8760, 4360, L), (8650, 4260, L), (8800, 4260, D)], None, [(8900, 4230, L), (8800, 4260, D)]),
    "pass_guard_b": ([(8720, 4440, L), (8820, 4430, D), (8660, 4400, L), (8860, 4260, U)], None, [(8860, 4240, R), (8820, 4300, D)]),
    "mine_foreman": ([(9160, 2070, D), (9240, 2080, D), (9100, 2110, D), (9020, 2330, U)], (8900, 2360), None),
    "ore_miner": ([(9280, 2090, U), (9060, 2170, D), (8960, 2300, R), (9180, 2140, D)], (8900, 2360), None),
    "oreham_woman": ([(9010, 4070, D), (9020, 4210, U), (8930, 4110, D), (9080, 4120, D)], (9000, 4030), None),
    "oreham_old": ([(8820, 4090, D), (8900, 4230, L), (8780, 4130, D)], (8810, 4050), None),
    "oreham_smith": ([(9220, 4090, D), (9160, 4110, D), (9280, 4110, D), (9060, 4200, U)], (9220, 4050), None),
    "peak_hunter": ([(9620, 700, D), (9560, 760, D), (9700, 760, D), (9640, 820, D)], None, [(9620, 700, D), (9560, 760, D)]),
    "fen_guard_a": ([(5560, 6290, D), (5520, 6340, D), (5640, 6340, D)], None, [(5560, 6290, D), (5600, 6250, U)]),
    "fen_guard_b": ([(5650, 6290, D), (5700, 6330, D), (5600, 6380, D)], None, [(5650, 6290, D), (5610, 6380, D)]),
    "fen_witch": ([(6230, 6960, D), (6350, 6970, D), (6290, 7010, D), (6400, 6960, D)], (6300, 6920), None),
    "fen_fisher": ([(5610, 8200, D), (5540, 8210, D), (5490, 8230, D)], (5560, 8160), None),
    "fen_gravekeeper": ([(4660, 7520, D), (4760, 7560, D), (4560, 7580, D), (4800, 7650, D)], None, [(4660, 7520, D), (4760, 7560, D)]),
    "fen_scholar": ([(6950, 7230, U), (6900, 7280, D), (7020, 7280, D), (6860, 7330, D)], None, [(6950, 7230, U), (6900, 7280, D)]),
    "ash_captain": ([(6480, 2920, D), (6540, 2960, D), (6420, 2990, D), (6640, 3000, U)], (6260, 2900), None),
    "ash_guard_a": ([(6340, 2790, U), (6400, 2830, U), (6300, 2830, U), (6340, 3010, D)], None, [(6600, 2980, R), (6400, 2830, U)]),
    "ash_guard_b": ([(6560, 2790, U), (6640, 2830, U), (6500, 2800, U), (6620, 3020, D)], None, [(6680, 2980, L), (6560, 2800, U)]),
    "ash_smith": ([(6240, 2970, D), (6310, 2960, D), (6200, 3010, D)], (6260, 2900), None),
    "ash_wanderer": ([(5480, 2760, D), (5560, 2800, D), (5400, 2810, D), (5520, 2690, U)], None, [(5480, 2760, D), (5560, 2800, D)]),
    "crown_scholar": ([(9680, 6900, U), (9760, 6910, U), (9640, 6970, D), (9800, 6980, D)], None, [(9680, 6900, U), (9760, 6910, U)]),
    "crown_guard": ([(9840, 6890, D)], None, [(9840, 6890, D)]),
    "crown_ghost": ([(11070, 7400, D), (10950, 7440, D), (11190, 7440, D), (11070, 7500, U)], None, [(11070, 7400, D), (10950, 7440, D)])}


def main():
    ground = reach(CITY, [(5600, 5168), (5300, 4968), (6480, 4128)])
    out, moved = {}, []

    def spot(land, q, who, far=70):
        if isinstance(q, list):
            return q
        for room in (1, 0):
            at = free(land, q[0], q[1], far, room)
            if at:
                if at[0] > 40:
                    moved.append((who, q, round(at[0])))
                return [at[1], at[2], q[2]]
        raise SystemExit("%s cannot stand near %s" % (who, q))
    doors = {}
    for key, name in VISIT.items():
        p = [q for q in PROPS if q[0] == name][0]
        doors[key] = doorstep(ground, *door_of(p), name)
    homes = [p for p in PROPS if X < p[1] < X + CW and Y < p[2] < Y + CH and p[0].startswith(("mansion", "city_house", "town_house", "hall"))]
    STEPS.extend((q[0], q[1] + 8) for q in doors.values())
    STEPS.extend((q[0], q[1] + 8) for q in [doorstep(ground, *door_of(h), h[0]) for h in homes])
    used = {}

    def home(where, who, rich):
        kind = [h for h in homes if (h[0] == "mansion") == (rich and used.get("mansion", 0) < 2)] or homes
        h = min(kind, key=lambda h: used.get(h, 0) * 900 + ((h[1] - where[0]) ** 2 + (h[2] - where[1]) ** 2) ** 0.5)
        used[h] = used.get(h, 0) + 1
        if h[0] == "mansion":
            used["mansion"] = used.get("mansion", 0) + 1
        return doorstep(ground, *door_of(h), who)
    pool = []
    for q in POOL:
        at = free(ground, q[0], q[1], 40)
        if at and all((at[1] - p[0]) ** 2 + (at[2] - p[1]) ** 2 > 44 ** 2 for p in pool):
            pool.append([at[1], at[2], q[2]])

    def round_of(at, n, far=700):
        near = [p for p in pool if ((p[0] - at[0]) ** 2 + (p[1] - at[1]) ** 2) ** 0.5 < far]
        return rng.sample(near, min(n, len(near)))
    for who, v in FOLK.items():
        where = v["where"]
        if where in GATES:
            day, night = GATES[where]
            n = "abcd".index(who[-1])
            night = [spot(ground, q, who) for q in night]
            out[who] = {"door": night[n][:2], "day": [spot(ground, q, who) for q in day], "night": night, "guard": True, "part": 0}
        elif where == "castle":
            e = {k: [spot(ground, q, who) for q in CASTLE[who][k]] for k in ("day", "evening", "night") if k in CASTLE[who]}
            e.update({k: CASTLE[who][k] for k in ("follow",) if k in CASTLE[who]})
            if "walk" in CASTLE[who]:
                e["walk"] = dict(CASTLE[who]["walk"], stops=[spot(ground, q, who) for q in CASTLE[who]["walk"]["stops"]])
            out[who] = dict(e, door=doors["castle"], part=0)
        elif who in ROUNDS:
            stops = [spot(ground, q, who) for q in ROUNDS[who]]
            out[who] = {"door": stops[0][:2], "day": stops, "night": stops, "rounds": True, "part": 0}
        elif who in SHOPS:
            x, y = doors[SHOPS[who]]
            front = [spot(ground, (x + dx, y + 26, D), who) for dx in (-50, 46)]
            out[who] = {"door": doors[SHOPS[who]], "house": SHOPS[who], "day": front + front + [["home"]], "evening": front + [["home"]], "part": 0}
        elif who in DESKS:
            out[who] = {"door": doors["guild"], "house": "guild", "day": [["home"]], "evening": [["home"]], "part": 0}
        elif who in STALLS:
            x, y = STALLS[who]
            front = [spot(ground, (x + dx, y + 22, D), who, 50) for dx in (-22, 26)]
            out[who] = {"door": home(DISTRICT["centre"], who, False), "day": front * 2 + round_of((5600, 5060), 1, 300), "evening": round_of((5600, 5060), 3, 900), "part": 0}
        elif who in COUNTRY:
            continue
        elif where == "cells":
            out[who] = {"door": doors["castle"], "house": "cells", "day": [["home"]], "part": 0}
        else:
            at = home(DISTRICT[where], who, where == "noble")
            own = [spot(ground, q, who) for q in OWN.get(who, [])]
            day = own + round_of(at, 3 if own else 5) + round_of((5600, 5060), 2, 420) + [["home"], ["in", rng.choice(("potions", "robes", "jewels", "books", "guild", "tavern"))]]
            out[who] = {"door": at, "day": day, "evening": round_of(at, 3) + [["home"]], "part": 0}
        if who in TAVERN:
            out[who]["evening"] = [["in", "tavern"], ["in", "tavern"]] + out[who]["evening"][:2]
        if who == "city_orphan":
            out[who].update(size=0.8, day=rng.sample(pool, 12))
    parts, lands = [CITY], [ground]
    for who, (day, house, night) in COUNTRY.items():
        if who not in FOLK:
            continue
        spots = [(q[0], q[1]) for q in day + (night or [])] + ([house] if house else [])
        x0, y0, x1, y1 = min(q[0] for q in spots) - 260, min(q[1] for q in spots) - 260, max(q[0] for q in spots) + 260, max(q[1] for q in spots) + 260
        part = [int(x0 // C * C), int(y0 // C * C), int((x1 - x0) // C * C), int((y1 - y0) // C * C)]
        land = reach(part, spots)
        e = {"day": [spot(land, q, who, 110) for q in day], "part": len(parts)}
        if house:
            p = min((q for q in PROPS if q[0].startswith(("house", "town_house", "city_house", "cottage", "farmhouse", "watermill", "tent", "witch_hut", "fishing_hut"))), key=lambda q: (q[1] - house[0]) ** 2 + (q[2] - house[1]) ** 2)
            e["door"] = doorstep(land, *door_of(p), who)
            e["evening"] = e["day"][:2] + [["home"]]
        else:
            e["night"] = [spot(land, q, who, 110) for q in night]
            e["door"] = e["night"][0][:2]
        if len(day) == 1:
            e["still"] = True
        parts.append(part), lands.append(land)
        out[who] = e
    # a quest changes where some of them live: [quest, answer or "", what is different from then on]
    k = "k05_the_cell_below", "k14_the_tyrants_throne", "k09_the_unwritten_crown"
    table = {"door": doors["tavern"], "house": "tavern", "day": [["home"]], "night": [["home"]], "part": 0}
    ghost = lands[out["crown_ghost"]["part"]]
    gate = [spot(ghost, (10950, 7330, R), "prisoner_knight")]
    out["prisoner_knight"]["after"] = [[k[0], "", table], [k[1], "", {"door": gate[0][:2], "house": "house", "day": gate, "night": gate, "part": out["crown_ghost"]["part"]}], [k[2], "", table]]
    out["prisoner_thief"]["after"] = [[k[0], "", table]]
    out["advisor"]["after"] = [[k[2], "", {"house": "cells", "day": [["home"]], "evening": [["home"]]}]]
    missing = [w for w, v in FOLK.items() if w not in out and v["where"] != "cells"]
    if missing:
        raise SystemExit("without a place: %s" % missing)
    for who, e in out.items():  # what the game relies on
        land = lands[e["part"]]
        for q in e["day"] + e.get("evening", []) + e.get("night", []) + e.get("walk", {}).get("stops", []):
            if not isinstance(q[0], str):
                assert land[int(q[1] // C), int(q[0] // C)], (who, q)
        assert land[int((e["door"][1] + 8) // C), int(e["door"][0] // C)], (who, "door")
    with open(os.path.join(ROOT, "data", "npcs", "kingdom_days.json"), "w") as f:
        json.dump({"_comment": "Written by tools/kingdom_days.py.", "doors": doors, "parts": parts, "people": out}, f, separators=(",", ":"))
    print(len(out), "people,", len(pool), "places in the city,", len(set(tuple(e["door"]) for e in out.values())), "doors; moved more than 40:", moved)


if __name__ == "__main__":
    main()
