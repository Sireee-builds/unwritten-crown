"""Writes docs/KINGDOM_ART_LIST.md: everything still to be drawn for the kingdom,
numbered, with the monsters' levels and strength. Nothing of it is in the game.

    python3 tools/kingdom_list.py
"""
import os

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs", "KINGDOM_ART_LIST.md")

# The hero at each level in gear of about that level (measured in the game): health, magic, defence.
HERO = {30: (642, 147, 73), 32: (656, 177, 75), 34: (680, 181, 85), 36: (695, 180, 88), 38: (737, 185, 83), 40: (751, 195, 97),
        42: (765, 231, 99), 44: (850, 235, 112), 46: (870, 230, 116), 48: (871, 235, 109), 50: (851, 235, 112)}
# kind: basic attacks to beat it, share of the hero's health one hit takes, PixelLab credits
KIND = {"light": (6, 0.07, 9), "normal": (9, 0.09, 9), "strong": (13, 0.12, 9), "caster": (7, 0.11, 9), "elite": (45, 0.15, 15), "boss": (160, 0.20, 28)}
SAY = {"light": "Quick, weak", "normal": "Normal", "strong": "Slow, strong", "caster": "From afar", "elite": "Mini-boss", "boss": "BOSS"}

LANDS = [
    ("RF", "Royal Fields", "30–34", "west, on the road from Ashbrook", "Gold wheat, stone bridges, windmills. Bandits rob the king's harvest.",
     ["Toll Bridge", "Golden Acres", "Three Mills", "The Burnt Farm", "The Bandits' Hold (boss)"],
     [("Field Hound", 30, 31, "light", "Runs in packs"), ("Bandit", 30, 32, "normal", "Sword"), ("Bandit Archer", 31, 33, "caster", "Keeps its distance"),
      ("Bandit Brute", 32, 34, "strong", "Big hammer"), ("Cursed Scarecrow", 32, 34, "normal", "Only at night"),
      ("The Toll Master", 33, 33, "elite", "At the bridge"), ("Bandit Captain", 34, 34, "boss", "Blade rush, fan of knives, calls his men, fights faster when hurt")],
     ["Dry golden grass", "Pale farm road"],
     ["Stone bridge, wide", "Watermill with its wheel", "Big red barn", "Grain silo", "Burnt farmhouse", "Bandit hold: wooden gate", "Bandit hold: palisade", "Bandit hold: watchtower", "Bandit tent, large",
      "Bandit banner", "Toll gate with its hut", "Loaded harvest wagon", "Apple tree", "Tall poplar tree", "Grape vines on poles", "Stone field wall", "Wheat sheaves", "Pumpkin patch",
      "Stolen goods pile", "Gallows post", "Captain's war table"]),
    ("IR", "Ironridge", "34–38", "east", "Grey cliffs, old mines, and snow at the top.",
     ["Rocky Pass", "The Abandoned Mine", "The Orc Camp", "Frostpeak", "Ironridge Cavern (boss)"],
     [("Rock Beetle", 34, 35, "strong", "Hard shell"), ("Mountain Wolf", 34, 36, "light", "Runs in packs"), ("Orc Fighter", 35, 37, "normal", "Axe"),
      ("Orc Shaman", 36, 37, "caster", "Heals other orcs"), ("Mountain Troll", 36, 38, "strong", "Throws rocks"),
      ("Ironridge Captain", 37, 37, "elite", "In the orc camp"), ("Ironhide Troll Chief", 38, 38, "boss", "Heavy smash, rock throw, ground quake, enrage")],
     ["Grey mountain stone", "Snow", "Cave floor", "Cave wall"],
     ["Tall cliff wall, straight", "Tall cliff wall, corner", "Cliff stairs", "Snowy peak rock", "Snowy pine, large", "Snowy pine, small", "Snowy rocks", "Frozen pond edge", "Icicles",
      "Mine entrance with beams", "Mine rails, straight", "Mine rails, bend", "Mine cart, full", "Mine crane", "Miner's shack", "Rope bridge", "Orc hut, large", "Orc hut, small", "Orc war totem",
      "Orc spike wall", "Orc weapon rack", "Troll's bone pile", "Cave stalagmites", "Cave crystals, blue", "Troll Chief's rock throne"]),
    ("SF", "Shadowfen", "38–42", "south", "Green fog, black water, graves and sunken temples.",
     ["Poisoned Marsh", "The Forgotten Cemetery", "The Ruined Temple", "Shadow Hideout", "Wraith Sanctuary (boss)"],
     [("Swamp Leech", 38, 39, "light", "Poison bite"), ("Cursed Crow", 38, 40, "light", "Dives from above"), ("Skeleton Warrior", 39, 41, "normal", "Different from your own skeletons"),
      ("Undead Knight", 40, 42, "strong", "Shield and sword"), ("Shadow Assassin", 41, 42, "caster", "Vanishes, strikes from behind"),
      ("Cursed Guardian", 41, 41, "elite", "Before the temple"), ("The Swamp Wraith", 42, 42, "boss", "Spectral slash, dark blast, raises the dead, teleports, curse field")],
     ["Black mud", "Swamp moss", "Poison water", "Temple floor"],
     ["Giant swamp tree with roots", "Hanging moss tree", "Rotten stump", "Swamp reeds, dark", "Glowing mushrooms, green", "Poison bubbles", "Wooden walkway, straight", "Wooden walkway, corner",
      "Sunken rowing boat", "Witch's hut on stilts", "Cemetery gate", "Iron cemetery fence", "Gravestone, cross", "Gravestone, angel", "Open grave", "Stone crypt", "Temple front, sunken",
      "Temple column, broken", "Temple statue, hooded", "Brazier with green fire", "Assassins' tent", "Hanging cage", "Wraith's altar"]),
    ("AF", "Ashenfall", "42–46", "north", "Black rock, rivers of lava and burnt fortresses.",
     ["Ashen Valley", "Fire Caverns", "The Ruined Fortress", "Demon Battlefield", "The Flame Tyrant's Throne (boss)"],
     [("Ember Slime", 42, 43, "light", "Bursts when it dies"), ("Fire Wolf", 42, 44, "light", "Leaves fire behind"), ("Ashen Bandit", 43, 45, "normal", "Burning blade"),
      ("Lava Golem", 44, 46, "strong", "Very tough"), ("Infernal Knight", 45, 46, "strong", "Greatsword"),
      ("Flame Demon", 45, 45, "elite", "On the battlefield"), ("The Flame Tyrant", 46, 46, "boss", "Flame burst, lava wave, meteors, calls demons, three stages")],
     ["Ash ground", "Cracked black rock", "Lava, moving", "Burnt stone floor"],
     ["Volcano, far view", "Black rock spire, tall", "Black rock spire, small", "Obsidian boulders", "Burnt tree, glowing", "Ash heap", "Steaming vent", "Lava fall", "Stone bridge over lava", "Fire cavern entrance",
      "Fortress wall, broken", "Fortress gate, broken", "Fortress tower, burnt", "Burnt siege tower", "Broken catapult", "Old war banners, burnt", "Heap of swords and shields", "Giant ribcage", "Demon portal",
      "Demon tent of hide", "Chained fire brazier", "Red fire crystals", "Flame Tyrant's throne"]),
    ("FC", "The Forgotten Crownlands", "46–50", "south-east, opened by the story", "White ruins, broken statues and purple light.",
     ["Forgotten Plains", "The Ancient Battlefield", "The Corrupted Castle", "The Abyssal Dungeon", "Throne of the Forgotten King (boss)"],
     [("Ancient Guardian", 46, 47, "strong", "Living statue"), ("Corrupted Knight", 46, 48, "normal", "Spear"), ("Abyssal Beast", 47, 49, "strong", "Leaps"),
      ("Fallen Champion", 48, 50, "normal", "Uses your own tricks: dodges and blocks"), ("Royal Executioner", 49, 50, "strong", "Huge axe"),
      ("Forgotten Sentinel", 49, 49, "elite", "Guards the throne"), ("The Forgotten King", 50, 50, "boss", "Royal execution, shockwave, calls shadows, King's Judgment, three stages")],
     ["Pale dead grass", "White marble floor", "Dungeon floor", "Dungeon wall"],
     ["White dead tree", "Purple crystals, large", "Purple crystals, small", "Marble column, whole", "Marble column, fallen", "Marble stairs", "Marble arch, broken", "Statue of a king, broken", "Statue of a queen",
      "Giant stone hand", "Giant stone crown", "Battlefield: rusted swords", "Battlefield: skeleton in armour", "Battlefield: torn banners", "Corrupted castle, front", "Corrupted castle wall", "Corrupted castle tower",
      "Dungeon door", "Dungeon bars", "Dungeon torch, purple", "Sarcophagus", "Floating rocks", "Rune circle on the floor", "Crown altar", "Forgotten King's throne"]),
]

CITY = [
    ("CW", "City, outside", 1.5, ["Street stone, light", "Castle courtyard stone", "The royal castle, front", "Castle side wing", "Castle tower, tall", "Castle bridge over the moat", "Moat edge", "City house, tall, blue roof", "City house, tall, red roof",
     "City house, narrow", "City house, with balcony", "Noble's mansion", "Row houses", "Robe maker's shop", "Jeweller's shop", "Potion shop", "Spellbook shop", "The great forge", "Adventurers Guild", "The tavern",
     "Church with bell tower", "Bank", "Stables", "Soldiers' barracks", "Market stall: fruit", "Market stall: fish", "Market stall: cloth", "Market stall: weapons", "Fountain with statue", "King's statue", "Street lamp, iron",
     "Royal banner, long", "Hedge, trimmed", "Rose garden bed", "City tree in a stone ring", "Park bench, iron", "Stone stairs", "City well", "Horse carriage", "Guard post", "Hanging shop signs", "Flower balcony boxes", "Notice board, large"]),
    ("RM", "Rooms you can enter", 3, ["Throne room", "Royal dining hall", "Long gallery", "Royal bedroom", "Castle library", "Prison cells", "Secret passage", "Robe maker, inside", "Jeweller, inside", "Potion shop, inside", "Spellbook shop, inside",
     "Great forge, inside", "Guild hall, inside", "Tavern, inside", "Tavern bedroom", "Church, inside", "City house, inside"]),
    ("FU", "Furniture", 1.2, ["The king's throne", "The queen's empty throne", "Long royal carpet", "Royal banner for walls", "Chandelier", "Suit of armour", "Marble pillar", "Royal dining table, laid", "Royal chair", "Painting: the king", "Painting: landscape",
     "Painting turned to the wall", "Painting: the queen and child", "Royal bed", "Large mirror", "Tall library shelf", "Globe", "Prison bed", "Prison bars and door", "Chains on the wall", "Tailor's dummy with robe", "Rolls of cloth",
     "Jewel display case", "Potion shelf", "Alchemist's table with flasks", "Big cauldron", "Spellbook on a stand", "Floating candles", "Great furnace", "Guild counter", "Guild contract board", "Guild trophy: troll head",
     "Tavern bar", "Beer barrels", "Tavern table with mugs", "Musicians' corner", "Church altar", "Church bench", "Stained glass window"]),
]
PEOPLE = [("The King", 1), ("Royal Advisor", 1), ("Captain of the Guard", 1), ("The Queen (in the painting and memories)", 1), ("Guild Master", 1), ("Robe maker", 1), ("Jeweller", 1), ("Potion seller", 1), ("Spellbook keeper", 1),
          ("Master smith", 1), ("Tavern keeper", 1), ("Priest", 1), ("Royal guard with spear", 0), ("Castle maid", 0), ("Noble man", 0), ("Noble woman", 0), ("City man", 0), ("City woman", 0), ("City child", 0), ("Stable boy", 0)]
GATHER = ["Mountain herb", "Swamp flower", "Ash root", "Mythril ore", "Dark crystal", "Flame crystal", "Ancient relic pile", "Kingdom treasure chest, closed", "Kingdom treasure chest, open"]
LOOT = ["Hound fang", "Bandit's coin purse", "Stolen royal seal", "Cursed straw", "Beetle shell", "Thick pelt", "Orc tooth", "Troll hide", "Captain's emblem", "Leech extract", "Dark feather", "Bone fragment", "Rusted armour piece", "Shadow essence",
        "Ancient seal", "Wraith essence", "Ember core", "Flame pelt", "Lava stone", "Infernal plate", "Demon core", "Flame Tyrant's core", "Ancient shard", "Corrupted steel", "Abyssal hide", "Champion's relic", "Executioner's seal", "Sentinel's core",
        "Forgotten King's fragment", "Mythril ore", "Mountain herb", "Swamp flower", "Ash root", "Dark crystal", "Flame crystal", "Antidote", "Royal letter", "Prison key", "Guild badge", "The queen's portrait"]
FX = ["Arrow in flight", "Thrown knife", "Thrown rock", "Troll ground quake", "Orc healing magic", "Poison splash", "Poison cloud", "Dark blast", "Wraith slash", "Curse field", "Smoke puff (vanishing)", "Ember burst", "Fire trail", "Lava wave",
      "Falling meteor, enemy", "Demon portal opening", "Execution axe wave", "Purple shockwave", "Shadow rising", "King's Judgment light"]
UI = ["Kingdom map picture", "Land crest: Royal Fields", "Land crest: Ironridge", "Land crest: Shadowfen", "Land crest: Ashenfall", "Land crest: Crownlands", "Valedorn city crest", "Boss health bar frame", "Poison mark", "Curse mark", "Burning mark",
      "Reputation badges (5 ranks)", "Guild rank badges (4 ranks)", "Loading picture: the city", "Ending picture: wear the crown", "Ending picture: share the crown", "Ending picture: break the crown"]


def moves(what):
    """Drawn by PixelLab, because it is animated; the rest is painted by Codex."""
    return any(w in what for w in ("monsters", "people", "attack effects")) and "props" not in what


def hero(level):
    """The straight line through those numbers, so that every level is a little harder than the last."""
    k = sorted(HERO)
    mean = sum(k) / len(k)
    out = []
    for i in range(3):
        m = sum(HERO[l][i] for l in k) / len(k)
        slope = sum((l - mean) * (HERO[l][i] - m) for l in k) / sum((l - mean) ** 2 for l in k)
        out.append(m + slope * (level - mean))
    return tuple(out)


def strength(kind, a, b):
    hits, share, _ = KIND[kind]
    # a basic attack is 161% magic, and these monsters block half of it
    hp = [int(round(hero(l)[1] * 1.61 * 0.5 * hits, -1)) for l in (a, b)]
    hit = [int(round(hero(l)[0] * share)) for l in (a, b)]
    span = lambda v: "{:,}".format(v[0]) if v[0] == v[1] else "{:,}–{:,}".format(*sorted(v))
    return span(hp), span(hit)


def main():
    out, sums = [], []

    def rows(code, names, start=1):
        for i, n in enumerate(names):
            out.append("| %s%02d | %s |" % (code, start + i, n))

    def table(code, names, start=1):
        out.extend(["", "| No. | What |", "|---|---|"])
        rows(code, names, start)

    beasts = sum(len(l[6]) for l in LANDS)
    for code, name, levels, where, look, places, mobs, floors, props in LANDS:
        out += ["", "## %s, level %s" % (name, levels), "", "*%s. Lies %s.*" % (look.rstrip("."), where), "", "**Places in it:** " + ", ".join(places) + ".", "", "### Monsters", "",
                "| No. | Monster | Level | Kind | Health | One hit takes | What it does |", "|---|---|---|---|---|---|---|"]
        for i, (n, a, b, kind, does) in enumerate(mobs):
            hp, hit = strength(kind, a, b)
            who = "**%s**" % n if kind in ("elite", "boss") else n
            out.append("| %s-M%d | %s | %s | %s | %s | %s | %s |" % (code, i + 1, who, a if a == b else "%d–%d" % (a, b), SAY[kind], hp, hit, does))
        out += ["", "### Ground and props"]
        table(code + "-", ["Ground: " + f for f in floors] + props)
        sums.append((name, "%d monsters" % len(mobs), sum(KIND[m[3]][2] for m in mobs)))
        sums.append((name, "%d grounds and props" % (len(floors) + len(props)), len(floors) * 2 + len(props) * 1.5))
    out += ["", "## The city of Valedorn", "", "*Safe, no monsters. Its walls, gate and towers are already drawn and waiting in the project.*"]
    for code, name, each, names in CITY:
        out += ["", "### " + name]
        table(code + "-", names)
        sums.append(("City", "%d: %s" % (len(names), name.lower()), len(names) * each))
    out += ["", "### People", "", "Each one stands, walks and turns like the villagers of Ashbrook. The ones who talk in the story also get a large portrait."]
    table("PE-", [n + (" + portrait" if p else "") for n, p in PEOPLE])
    sums.append(("City", "%d people" % len(PEOPLE), len(PEOPLE) * 17))
    sums.append(("City", "%d portraits" % sum(p for _, p in PEOPLE), 0))
    out += ["", "## Used everywhere"]
    for code, name, each, names in (("GA", "Things to gather and open", 1.5, GATHER), ("LO", "Item pictures (loot, materials, quest items)", 1, LOOT), ("FX", "Attack effects of monsters and bosses", 2, FX), ("UI", "Menus, map and story pictures", 2, UI)):
        out += ["", "### " + name]
        table(code + "-", names)
        sums.append(("Everywhere", "%d: %s" % (len(names), name.lower()), len(names) * each))
    drawings = sum(int(w.split()[0].rstrip(":")) for _, w, _ in sums)
    total = sum(c for _, w, c in sums if moves(w))
    still = sum(int(w.split()[0].rstrip(":")) for _, w, _ in sums if not moves(w))
    head = ["# The Kingdom of Valedorn: everything still to be made", "",
            "Nothing here is drawn or in the game yet, and no credits are spent. Every line has a number, so you can answer like this: \"remove RF-05, change IR-M2 to a bear, add a circus to the city\".", "",
            "Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.", "",
            "## The size", "", "| | Greenfield now | Old kingdom plan | **New kingdom** |", "|---|---|---|---|", "| Size | 1 | about 2 | **about 10** |", "| Each land | – | about a third of Greenfield | **about 2 Greenfields** |",
            "| The city | – | about a third of Greenfield | **1 Greenfield** |", "| Walking straight across | 1 min 20 s | about 2 min | **about 4 min** |", "",
            "Signposts take you between places you have already visited. Each land is its own download, fetched when you first walk there, so the game does not start any slower.", "",
            "## Levels", "", "| Land | Level | Mini-boss | Boss |", "|---|---|---|---|"]
    for l in LANDS:
        e, b = l[6][-2], l[6][-1]
        head.append("| %s | %s | %s (%d) | **%s (%d)** |" % (l[1], l[2], e[0], e[1], b[0], b[1]))
    head += ["", "There are monsters for every level from 30 to 50, with no gap. A land does not grow with you: go in too early and it is hard, come back later and it is easy.", "",
             "**How strong they are.** Measured from your hero's real numbers in the game at levels 30 to 50, in gear of that level:", "",
             "| Kind | Basic attacks to beat it (skills are much quicker) | One hit takes, of your health |", "|---|---|---|"]
    for k, (hits, share, _) in KIND.items():
        head.append("| %s | about %d | %d%% |" % (SAY[k], hits, round(share * 100)))
    head += ["", "The rule Greenfield uses cannot simply go on: at level 40 its Goblin Warrior would take about 13 basic attacks to beat (8 at level 8) and one hit would take only 3% of your health (11% at level 8). That is slow and harmless. The numbers below fix that. They are a start and get tuned when you play it.",
             "", "## How much there is, and who draws it", "", "**Codex** paints everything that stands still, as it did for Greenfield's houses, rooms, grounds and portraits. **PixelLab** draws what moves: monsters, people walking about and attack effects.", "",
             "| Where | What | Drawn by | PixelLab credits, roughly |", "|---|---|---|---|"]
    for a, b, c in sums:
        head.append("| %s | %s | %s | %s |" % (a, b, "PixelLab" if moves(b) else "Codex", round(c) if moves(b) else "0"))
    head += ["| **All together** | **%d things to make, %d of them monsters** | **Codex %d, PixelLab %d** | **about %s** |" % (drawings, beasts, still, drawings - still, "{:,}".format(int(round(total, -1)))), "",
             "The credits are counted from what earlier art cost (a villager about 17), with more for monsters than in Greenfield, because these are larger and have more attacks. You get an exact number and samples before each part.", "",
             "**Already there, so not in the list:** city wall, gate and towers; soldiers and riders; windmill, farmhouse, haystack, scarecrow, wheat, pines, oaks, willows, dead trees, cliffs, caves, graves, tents, carts, fences and about 60 more props from Greenfield; all 96 pieces of gear up to level 50; all skills and outfits.", "",
             "**Sound is separate** (VARCO credits): about 500 for monster voices and about 600 for six pieces of music (city, castle, lands, bosses). Older sounds can stand in until then."]
    open(OUT, "w").write("\n".join(head + out) + "\n")
    print(drawings, "things,", beasts, "monsters, credits", round(total))
    for s in sums:
        print(s)


main()
