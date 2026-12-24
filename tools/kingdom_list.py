"""Writes the two lists for the kingdom's art, so that they always agree:
docs/KINGDOM_ART_LIST.md (everything, with the monsters' levels and strength) and
docs/CODEX_ASSETS_PROMPT_6.md (what Codex paints). Nothing of it is in the game.

    python3 tools/kingdom_list.py
"""
import os

from kingdom_reuse import numbered

DOCS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")

# The hero at each level in gear of about that level (measured in the game): health, magic, defence.
HERO = {30: (642, 147, 73), 32: (656, 177, 75), 34: (680, 181, 85), 36: (695, 180, 88), 38: (737, 185, 83), 40: (751, 195, 97),
        42: (765, 231, 99), 44: (850, 235, 112), 46: (870, 230, 116), 48: (871, 235, 109), 50: (851, 235, 112)}
# kind: basic attacks to beat it, share of the hero's health one hit takes, PixelLab credits
KIND = {"light": (6, 0.07, 9), "normal": (9, 0.09, 9), "strong": (13, 0.12, 9), "caster": (7, 0.11, 9), "elite": (45, 0.15, 15), "boss": (160, 0.20, 28)}
SAY = {"light": "Quick, weak", "normal": "Normal", "strong": "Slow, strong", "caster": "From afar", "elite": "Mini-boss", "boss": "BOSS"}

LANDS = [
    ("RF", "Royal Fields", "30–34", "west, on the road from Ashbrook", "Gold wheat, stone bridges, windmills. Bandits rob the king's harvest.",
     ["Toll Bridge", "Golden Acres", "Three Mills", "The Burnt Farm", "The Bandits' Hold (boss)"],
     [("Field Hound", 30, 31, "light", "Runs in packs"),
      ("Bandit", 30, 32, "normal", "Sword"),
      ("Bandit Archer", 31, 33, "caster", "Keeps its distance"),
      ("Bandit Brute", 32, 34, "strong", "Big hammer"),
      ("Cursed Scarecrow", 32, 34, "normal", "Only at night"),
      ("The Toll Master", 33, 33, "elite", "At the bridge"),
      ("Bandit Captain", 34, 34, "boss", "Blade rush, fan of knives, calls his men, fights faster when hurt")]),
    ("IR", "Ironridge", "34–38", "east", "Grey cliffs, old mines, and snow at the top.",
     ["Rocky Pass", "The Abandoned Mine", "The Orc Camp", "Frostpeak", "Ironridge Cavern (boss)"],
     [("Rock Beetle", 34, 35, "strong", "Hard shell"),
      ("Mountain Wolf", 34, 36, "light", "Runs in packs"),
      ("Orc Fighter", 35, 37, "normal", "Axe"),
      ("Orc Shaman", 36, 37, "caster", "Heals other orcs"),
      ("Mountain Troll", 36, 38, "strong", "Throws rocks"),
      ("Ironridge Captain", 37, 37, "elite", "In the orc camp"),
      ("Ironhide Troll Chief", 38, 38, "boss", "Heavy smash, rock throw, ground quake, enrage")]),
    ("SF", "Shadowfen", "38–42", "south", "Green fog, black water, graves and sunken temples.",
     ["Poisoned Marsh", "The Forgotten Cemetery", "The Ruined Temple", "Shadow Hideout", "Wraith Sanctuary (boss)"],
     [("Swamp Leech", 38, 39, "light", "Poison bite"),
      ("Cursed Crow", 38, 40, "light", "Dives from above"),
      ("Skeleton Warrior", 39, 41, "normal", "Different from your own skeletons"),
      ("Undead Knight", 40, 42, "strong", "Shield and sword"),
      ("Shadow Assassin", 41, 42, "caster", "Vanishes, strikes from behind"),
      ("Cursed Guardian", 41, 41, "elite", "Before the temple"),
      ("The Swamp Wraith", 42, 42, "boss", "Spectral slash, dark blast, raises the dead, teleports, curse field")]),
    ("AF", "Ashenfall", "42–46", "north", "Black rock, rivers of lava and burnt fortresses.",
     ["Ashen Valley", "Fire Caverns", "The Ruined Fortress", "Demon Battlefield", "The Flame Tyrant's Throne (boss)"],
     [("Ember Slime", 42, 43, "light", "Bursts when it dies"),
      ("Fire Wolf", 42, 44, "light", "Leaves fire behind"),
      ("Ashen Bandit", 43, 45, "normal", "Burning blade"),
      ("Lava Golem", 44, 46, "strong", "Very tough"),
      ("Infernal Knight", 45, 46, "strong", "Greatsword"),
      ("Flame Demon", 45, 45, "elite", "On the battlefield"),
      ("The Flame Tyrant", 46, 46, "boss", "Flame burst, lava wave, meteors, calls demons, three stages")]),
    ("FC", "The Forgotten Crownlands", "46–50", "south-east, opened by the story", "White ruins, broken statues and purple light.",
     ["Forgotten Plains", "The Ancient Battlefield", "The Corrupted Castle", "The Abyssal Dungeon", "Throne of the Forgotten King (boss)"],
     [("Ancient Guardian", 46, 47, "strong", "Living statue"),
      ("Corrupted Knight", 46, 48, "normal", "Spear"),
      ("Abyssal Beast", 47, 49, "strong", "Leaps"),
      ("Fallen Champion", 48, 50, "normal", "Uses your own tricks: dodges and blocks"),
      ("Royal Executioner", 49, 50, "strong", "Huge axe"),
      ("The Forgotten King", 50, 50, "boss", "Royal execution, shockwave, calls shadows, King's Judgment, three stages")]),
]

# What Codex paints: file, in-game size (it paints four times that), short name, what it draws. "*" = already painted.
CODEX = [
    ("RF", "Royal Fields", "props", [
        ("stone_bridge*", (256, 104), "Stone bridge", "a wide old stone bridge crossing a river from left to right, seen like `bridge.png` in the props folder: flat paved walkway, low walls on both sides, moss. No water"),
        ("watermill*", (168, 168), "Watermill", "a mill of stone and timber with a thatched roof and a large wooden water wheel on its right side. No water"),
        ("red_barn", (168, 144), "Big red barn", "a large farm barn of weathered dark red boards on a stone base, thatched roof, big double door, hay loft window with a hoist"),
        ("toll_gate", (176, 112), "Toll gate", "a small guard hut of timber with a striped wooden barrier across the road to its right, a coin box and a lantern"),
        ("bandit_banner", (36, 72), "Bandits' banner", "a torn black cloth on a rough pole, painted with two crossed daggers in dark red"),
    ]),
    ("IR", "Ironridge", "props", [
        ("cliff_wall", (192, 168), "Cliff wall, straight", "a straight piece of tall grey mountain cliff with a flat top edge. **Its left and right sides fit together** when several stand side by side"),
        ("cliff_corner", (104, 168), "Cliff wall, corner", "the outer end of `cliff_wall`: the same rock, its left side joins the straight piece, its right side is a rounded rocky corner"),
        ("cliff_stairs", (112, 168), "Cliff stairs", "a steep flight of worn stone steps cut into the same cliff, from the bottom to the top edge, rock on both sides"),
        ("snow_pine", (80, 136), "Snowy pine", "the pine of `pine_2.png` heavy with snow"),
        ("snow_rocks", (88, 64), "Snowy rocks", "a group of grey boulders with thick snow on top and small icicles"),
        ("mine_entrance*", (168, 132), "Mine entrance", "a mine opening in a grey cliff with snow on top: heavy timber beams, a lantern on each side, dark inside"),
        ("rail_straight", (64, 40), "Mine rails, straight", "a piece of iron rails on wooden sleepers running left to right, seen from above like a floor. Its left and right ends fit together"),
        ("rail_bend", (64, 64), "Mine rails, bend", "the same rails turning from the left edge to the bottom edge, fitting `rail_straight`"),
        ("mine_cart", (56, 48), "Mine cart", "a small iron-bound wooden cart full of grey ore, seen from the side"),
        ("crystals", (72, 80), "Crystals", "a cluster of tall sharp crystals growing out of rock, **plain light grey-white**: the game colours them blue, red or purple"),
        ("stalagmites", (88, 80), "Stalagmites", "a group of dark grey pointed cave rocks, wet and shiny"),
        ("orc_totem", (48, 116), "Orc totem", "a tall carved war totem: a broad orc face with heavy jaw and big lower tusks, a ram skull with horns on top, iron bands, dark red war paint. Not a goblin: no long ears, no green cloth"),
        ("orc_banner", (56, 112), "Orc war banner", "a torn dark red war banner on a rough spear, painted in black with an orc's tusked skull above two crossed axes, iron chains at the ends of the crossbar"),
    ]),
    ("SF", "Shadowfen", "props", [
        ("swamp_tree*", (160, 196), "Giant swamp tree", "a giant dead swamp tree with thick arched roots, hanging moss and a hollow in the trunk, dark green and grey"),
        ("cemetery_gate", (136, 128), "Cemetery gate", "an open rusty iron gate between two mossy stone posts with stone skulls on top"),
        ("iron_fence", (96, 52), "Iron fence", "rusty iron cemetery fence with spikes on a low mossy stone base. Its left and right ends fit together"),
        ("crypt", (136, 132), "Stone crypt", "a small old stone tomb house with a heavy cracked door, moss, two dead candles"),
        ("temple_front", (232, 196), "Sunken temple", "the front of a half-sunken ancient temple: cracked dark green stone, four columns, a dark doorway with steps, carvings of snakes, hanging roots"),
        ("hooded_statue", (56, 112), "Hooded statue", "a tall weathered statue of a hooded figure holding a bowl in both hands, moss on the shoulders"),
        ("brazier", (40, 64), "Brazier", "a black iron fire bowl on three legs with **pale white-grey flames**: the game colours them green, red or purple"),
        ("witch_hut", (152, 156), "Witch's hut", "a crooked old hut on stilts of twisted roots, mossy sagging roof, one round window with a sickly green light, dried herbs, bone charms and small bottles hanging from the eaves, a black pot by the door"),
    ]),
    ("AF", "Ashenfall", "props", [
        ("rock_spire", (96, 176), "Black rock spire", "a tall sharp spire of black volcanic rock with thin glowing orange cracks near its foot"),
        ("demon_portal*", (132, 156), "Demon portal", "a ring of black volcanic rock with chains and carved horns, filled with dark red fire"),
        ("broken_catapult", (120, 92), "Broken catapult", "a burnt wooden war catapult, one wheel broken, arm snapped"),
        ("giant_ribcage", (176, 112), "Giant ribcage", "the huge old ribs and spine of a dragon-like beast, half sunk in the ground"),
        ("weapon_heap", (80, 56), "Heap of old weapons", "rusted swords, broken shields, helmets and a torn flag piled up after a battle"),
        ("flame_throne", (120, 152), "The Flame Tyrant's throne", "a huge throne of black rock and iron spikes with glowing lava cracks and chains"),
    ]),
    ("FC", "Forgotten Crownlands", "props", [
        ("broken_king_statue*", (96, 144), "Broken statue of a king", "an ancient white marble statue of a crowned king on a square base: one arm and half of the face broken off, cracks, a few faint purple crystals"),
        ("marble_stairs", (176, 88), "Marble stairs", "wide cracked white marble steps leading up, with low side walls"),
        ("stone_hand", (112, 120), "Giant stone hand", "the hand of a colossal broken marble statue reaching out of the ground"),
        ("corrupted_castle", (360, 288), "Corrupted castle", "the front of a dead king's castle: pale cracked stone, broken towers, black roots and purple crystals growing through it, a tall dark doorway"),
        ("dungeon_door", (80, 104), "Dungeon door", "a heavy iron door in a stone arch with a crown-shaped lock"),
        ("sarcophagus", (96, 64), "Stone coffin", "a royal stone coffin with a knight carved on its lid, seen slightly from above"),
        ("rune_circle", (192, 120), "Rune circle", "a ring of worn carved signs lying flat on the floor, seen at the game's angle so it looks like a wide oval, pale stone colour. No readable letters"),
        ("forgotten_throne", (120, 168), "The Forgotten King's throne", "a tall throne of cracked white marble and dull gold, a broken crown carved above it, purple crystals at its foot"),
    ]),
    ("GR", "Pathways and grounds", "ground", [
        ("city_paving", None, "City pathway", "the streets of the royal city: neat light grey paving stones, slightly worn, a little moss between them"),
        ("castle_tiles", None, "Castle tiles", "the castle's courtyard: large square pale stone tiles, some with a small carved tree in the middle, thin dark joints"),
        ("mountain_stone", None, "Mountain stone", "bare grey mountain rock with gravel and thin cracks"),
        ("snow*", None, "Snow", "trodden mountain snow with small stones and blades of dead grass showing through"),
        ("cave_floor", None, "Cave floor", "dark, damp, uneven cave rock with small pebbles"),
        ("swamp_mud", None, "Swamp mud", "black-green swamp mud with small puddles, dead leaves and moss"),
        ("volcanic_rock", None, "Volcanic rock", "cracked black volcanic rock with grey ash in the cracks. No glow"),
        ("lava", None, "Lava", "slow glowing orange lava with darker crusts floating on it: the game makes it move"),
        ("marble_floor", None, "White marble floor", "old white marble slabs, cracked and dusty, with thin grey veins and some gaps"),
    ]),
    ("CB", "City buildings", "props", [
        ("castle_front*", (384, 288), "The royal castle, front", "the middle part of the royal castle: a tall grey stone keep with a great arched door, stained glass windows, slate-blue pointed roofs, two round towers, long dark red banners with the same gold tree as on `p_gate.png`. Its left and right sides end in plain wall, because side wings are joined on"),
        ("castle_wing", (240, 208), "Castle side wing", "a side wing that joins the **right** side of `castle_front.png`: same stone, slate-blue roof, tall windows, one corner tower at its right end. The game mirrors it for the left side"),
        ("city_house_blue*", (112, 156), "Tall town house, blue roof", "a tall, narrow town house: three floors, grey stone and dark timber, steep slate-blue roof, one chimney, lit windows, a small door with a step"),
        ("city_house_red", (128, 152), "Tall town house, red roof", "a second, wider town house: two floors and an attic, pale plaster with dark timber, dark red tiles, a small wooden balcony with flowers"),
        ("mansion", (224, 184), "Noble's mansion", "a rich family's stone house: wide front, pillars beside the door, slate-blue roof with four small windows, ivy, two stone lions"),
        ("robe_maker*", (148, 144), "Robe maker", "the robe maker's shop: stone ground floor, timber upper floor, blue tiled roof, a show window with a robe on a stand, a hanging sign with a carved robe"),
        ("jeweller", (140, 144), "Jeweller", "the jeweller's shop: pale stone, narrow barred windows with a glint of gold, dark green roof, a hanging sign with a carved ring"),
        ("potion_shop", (140, 148), "Potion shop", "the potion shop: crooked timber house, purple-grey roof, round window with coloured bottles, dried herbs by the door, a hanging sign with a carved flask"),
        ("spellbook_shop", (144, 156), "Spellbook shop", "the spellbook shop: old dark stone with a round corner tower and star-shaped window, midnight blue roof, a hanging sign with a carved open book"),
        ("guild_hall", (208, 172), "Adventurers Guild", "a strong hall of stone and heavy timber, crossed sword and staff above a wide double door, shields on the wall, two torches"),
        ("tavern", (176, 156), "Tavern", "a big friendly inn: two timber floors, warm lit windows, beer barrels beside the door, a hanging sign with a carved mug"),
        ("city_forge*", (184, 152), "The Great Forge", "the royal city's great forge, much bigger and richer than `forge.png`: thick grey stone walls, slate-blue roof, two tall chimneys, an open front with a roaring furnace, a huge iron hammer and anvil inside, racks of finished swords, a hanging sign with a carved hammer and anvil"),
        ("town_house_red", (124, 140), "House, red roof", "a neat city home with a new design, not a copy of `house_tile.png`: grey stone ground floor, white plaster and dark timber above, red tiled roof with one small roof window, blue shutters, an iron lantern by the door"),
        ("town_house_straw", (128, 136), "House, straw roof", "a well-kept older city home with a new design, not a copy of `house_stone.png`: round stone corner, thick trimmed straw roof with a patterned ridge, a green round-topped door, ivy on one side"),
        ("town_house_small", (104, 120), "Small house", "a small, narrow craftsman's home with a new design, not a copy of `cottage.png`: brick and timber, steep brown shingle roof, one chimney, a wooden bench under the window, a washing line hook on the wall"),
    ]),
    ("CS", "Street props", "props", [
        ("fountain", (112, 104), "Fountain", "a round stone fountain for the market square, two bowls, a carved tree on top, clear water"),
        ("king_statue", (72, 136), "Statue of the king", "a bronze statue of a crowned king with a sword, point down, on a stone base with wreaths"),
        ("royal_banner", (40, 104), "Royal banner on a pole", "a long dark red banner with the gold tree of `p_gate.png` on an iron pole"),
        ("hedge", (80, 40), "Trimmed hedge", "a neat square-cut green hedge for the castle garden. Its left and right ends fit together"),
        ("stone_steps", (144, 64), "Castle steps", "broad pale stone steps leading up to the castle door, a low wall on each side"),
        ("market_stall_1", (120, 100), "Market stall 1", "a rich city market stall with a new design, not a copy of `stall_red.png`: carved dark wood posts, a dark red and gold cloth roof with a scalloped edge, neat trays of fruit, bread and cheese, a brass scale"),
        ("market_stall_2", (120, 100), "Market stall 2", "a foreign trader's stall with a new design, not a copy of `stall_slate.png`: a deep blue and silver cloth roof, folded silks, spice bowls, small carpets, hanging brass lamps"),
    ]),
    ("CH", "Treasure chests, one kind for each region", "props", [
        ("chest_fields", (36, 34), "Royal Fields: chest, closed", "a sturdy farm chest of honey-coloured oak with iron bands, a carved wheat sheaf on the lock plate, a bit of straw caught in the hinges. Closed"),
        ("chest_fields_open", (36, 34), "Royal Fields: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_mountain", (36, 34), "Ironridge: chest, closed", "a heavy miner's chest of dark steel plates and thick rivets, frost on the edges, blue-white crystals set in the corners. Closed"),
        ("chest_mountain_open", (36, 34), "Ironridge: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_swamp", (36, 34), "Shadowfen: chest, closed", "an old chest of black-green swollen wood with moss and small mushrooms, tarnished bronze bands shaped like snakes, a snake-head lock. Closed"),
        ("chest_swamp_open", (36, 34), "Shadowfen: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_ash", (36, 34), "Ashenfall: chest, closed", "a chest of black volcanic rock and scorched iron, short horns on the corners, thin glowing orange cracks, a demon-face lock. Closed"),
        ("chest_ash_open", (36, 34), "Ashenfall: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_crown", (36, 34), "Forgotten Crownlands: chest, closed", "a chest of cracked white marble and dull gold, a broken crown on the lock, small purple crystals growing from one corner. Closed"),
        ("chest_crown_open", (36, 34), "Forgotten Crownlands: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_city*", (36, 34), "Valedorn, the city: chest, closed", "a royal chest of polished dark red wood and bright gold, the gold tree of `p_gate.png` on the front, a crown-shaped lock. Closed"),
        ("chest_city_open*", (36, 34), "Valedorn, the city: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
    ]),
    ("RM", "Rooms you can enter", "interiors", [
        ("room_throne*", None, "Throne room", "marble floor, gold-edged dark red carpet from the door to a raised platform at the back wall, marble pillars, tall stained glass windows, dark red banners with the gold tree"),
        ("room_dining", None, "Royal dining hall", "dark polished wood floor, a grand fireplace in the back wall, tapestries, tall windows, two iron candle rings"),
        ("room_gallery", None, "Long gallery", "patterned tile floor with a long blue carpet, wood panels, **a row of empty places on the wall** where paintings are hung by the game, tall windows between them"),
        ("room_royal_bed", None, "Royal bedroom", "thick carpet over pale wood, blue and gold wall cloth, a small fireplace, curtained windows"),
        ("room_cells", None, "Prison cells", "damp dark stone, drains in the floor, rusty rings and chains on the wall, two torches, one tiny barred window high up"),
        ("room_tavern", None, "Tavern, inside", "worn wooden floor, big stone fireplace, timber beams, mugs on wall shelves, warm light"),
        ("room_guild", None, "Guild hall, inside", "stone floor, weapons and hunting trophies on the back wall, a large faded map, shields, two torches"),
        ("room_books", None, "Spellbook shop, inside", "dark blue-green floor tiles with a star pattern, the back wall full of old books up to the ceiling, blue candles. Also used as the castle library"),
    ]),
    ("FU", "Furniture", "furniture", [
        ("kings_throne", (64, 104), "The king's throne", "a tall carved throne of dark wood and gold, red velvet, the gold tree on its back"),
        ("royal_table", (168, 72), "Royal dining table, laid", "a long table with a white and red cloth, silver plates, candles, roast and fruit"),
        ("painting_king", (56, 64), "Painting of the king", "a gold-framed oil painting of a stern crowned king with a grey beard"),
        ("painting_turned", (56, 64), "Painting turned to the wall", "the plain back of a framed painting: bare wood, cloth and nails, dust"),
        ("painting_queen", (56, 64), "Painting of the queen and child", "the same frame: a gentle young queen holding a baby wrapped in a red blanket with gold thread"),
        ("cell_bars", (96, 88), "Prison bars and door", "a wall of rusty iron bars with a barred door in the middle, closed. Its left and right ends fit together"),
        ("straw_bed", (64, 40), "Prison bed", "a poor bed of straw on boards with a torn blanket"),
        ("robe_stand", (40, 76), "Robe on a stand", "a tailor's wooden dummy wearing an unfinished deep blue robe with pins and a measuring tape"),
        ("cloth_rolls", (72, 60), "Rolls of cloth", "a wooden rack with rolls of coloured cloth"),
        ("jewel_case", (80, 56), "Jewel case", "a glass-topped wooden show case with rings and necklaces on dark velvet"),
        ("alchemy_table", (88, 68), "Potion maker's table", "a table with glass flasks, coloured liquids, a small burner, herbs and a mortar"),
        ("book_stand", (40, 60), "Spellbook on a stand", "a carved stand with a large open spellbook, faint blue signs on the pages. No readable letters"),
        ("tavern_bar", (152, 72), "Tavern bar", "a long wooden bar with mugs, a beer tap and small barrels behind it"),
        ("royal_bed", (96, 116), "Royal bed", "a grand four-poster bed: carved dark wood and gold, tied-back dark red velvet curtains, white fur blanket, the gold tree on the headboard"),
        ("royal_wall_banner", (40, 80), "Royal wall banner", "a dark red wall banner with gold fringe and the gold tree of `p_gate.png`, on a gold-tipped rod. No pole below it"),
    ]),
    ("PO", "Portraits", "portraits", [
        ("goblin_lord", None, "Goblin Lord (Greenfield)", "boss of the goblin camp: heavy green face, tusks, small angry orange eyes, long ears with a gold ring, spiked iron crown, grey-white fur collar, large animal skull on his shoulder, crossed leather straps with a gold buckle. Brutal and proud, not funny. **Look at `docs/samples/codex5/goblin_lord_game_art.png`**: same clothes, colours and face"),
        ("tax_captain", None, "Tax Collector (Greenfield)", "a captain of the king: open-faced steel helmet with a big black feather plume, hard cold eyes, polished steel armour with gold edges, dark red cloak with a gold clasp, the king's dark red flag with a gold crown behind him. On foot, no horse. **Look at `docs/samples/codex5/tax_collector_game_art.png`**: same clothes and colours"),
        ("king", None, "The King", "a tired, proud ruler of about fifty-five: short grey beard, heavy gold crown, dark red robe with white fur, eyes that hide something, the throne room dim behind him"),
        ("royal_advisor", None, "Royal Advisor", "a thin, clever man of about sixty: shaved head, narrow smile, black and dark blue robe, silver chain of office, a dark corridor behind him"),
        ("guard_captain", None, "Captain of the Guard", "a strong woman of about forty: dark skin, short black braids, steel armour with a dark red sash and the gold tree, castle wall behind her"),
        ("guild_master*", None, "Guild Master", "the master of the Adventurers Guild: a woman of about fifty, short grey hair, a scar across one eyebrow, calm and sharp eyes, dark leather coat with a fur collar and a silver guild badge, a hall with hunting trophies dim behind her"),
        ("robe_maker", None, "Robe maker", "an elegant man of about forty-five: neat dark moustache, small round glasses, deep blue waistcoat, pins in his collar, rolls of cloth behind him"),
        ("jeweller", None, "Jeweller", "a small old woman: white hair in a bun, a magnifying glass on a chain, many fine rings, a warm lamp and jewels behind her"),
        ("potion_seller", None, "Potion seller", "a cheerful young man: messy red hair, stained green apron, one singed eyebrow, shelves of glowing bottles behind him"),
        ("book_keeper", None, "Spellbook keeper", "a very old man: long white beard, blind pale eyes, midnight blue hood with silver stars, walls of old books behind him"),
        ("master_smith", None, "Master smith", "a huge bald man: soot on his face, thick black beard in two braids, leather apron, the great forge glowing behind him"),
        ("tavern_keeper", None, "Tavern keeper", "a round, laughing woman of about fifty: rosy cheeks, brown curls under a cloth, rolled-up sleeves, the warm tavern behind her"),
    ]),
]

PEOPLE = ["The King", "Royal Advisor", "Captain of the Guard", "Guild Master", "Robe maker", "Jeweller", "Potion seller", "Spellbook keeper", "Master smith", "Tavern keeper", "Noble man", "Noble woman",
          "City man", "City woman", "Old city man", "Market woman"]
GATHER = ["Swamp flower", "Ash root", "Mythril ore", "Crystal to mine (dark, flame)", "Ancient relic pile"]
LOOT = ["Hound fang", "Bandit's coin purse", "Stolen royal seal", "Cursed straw", "Beetle shell", "Thick pelt", "Orc tooth", "Troll hide", "Captain's emblem", "Leech extract", "Dark feather", "Bone fragment", "Rusted armour piece", "Shadow essence",
        "Ancient seal", "Wraith essence", "Ember core", "Flame pelt", "Lava stone", "Infernal plate", "Demon core", "Flame Tyrant's core", "Ancient shard", "Corrupted steel", "Abyssal hide", "Champion's relic", "Executioner's seal",
        "Forgotten King's fragment", "Mythril ore", "Mountain herb", "Swamp flower", "Ash root", "Dark crystal", "Flame crystal", "Antidote", "Royal letter", "Prison key", "Guild badge", "The queen's portrait"]
FX = ["Arrow in flight", "Thrown knife", "Thrown rock", "Troll ground quake", "Orc healing magic", "Poison splash", "Poison cloud", "Dark blast", "Wraith slash", "Curse field", "Smoke puff (vanishing)", "Ember burst", "Fire trail", "Lava wave",
      "Falling meteor, enemy", "Demon portal opening", "Execution axe wave", "Purple shockwave", "Shadow rising", "King's Judgment light"]
UI = ["Kingdom map picture", "Land crest: Royal Fields", "Land crest: Ironridge", "Land crest: Shadowfen", "Land crest: Ashenfall", "Land crest: Crownlands", "Valedorn city crest", "Boss health bar frame", "Poison mark", "Curse mark", "Burning mark",
      "Reputation badges (5 ranks)", "Guild rank badges (4 ranks)", "Loading picture: the city", "Ending picture: wear the crown", "Ending picture: share the crown", "Ending picture: break the crown"]
# These move in the game, so PixelLab draws them; their numbers on Codex's list stay empty.
MOVING = [("demon_portal", "Demon portal", "the red fire turns inside the ring. Codex's picture is the first frame"),
          ("fire_cauldron", "Fire cauldron", "a horned black rock bowl with chains, for Ashenfall; the red fire burns. After `docs/samples/kingdom_fire_cauldron.png`"),
          ("brazier", "Brazier", "an iron fire bowl; the flames burn. Coloured green, red or purple by the game"),
          ("fountain", "Fountain", "the market's fountain; the water runs and splashes"),
          ("royal_banner", "Royal banner on a pole", "dark red with the gold tree; waves in the wind"),
          ("bandit_banner", "Bandits' banner", "torn black cloth with two daggers; waves in the wind"),
          ("orc_banner", "Orc war banner", "torn dark red cloth with a tusked skull; waves in the wind")]
SPARE = 1.25  # room for pictures that have to be drawn again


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


def still(things):
    """(place in the list, thing) for what Codex paints, without what moves."""
    return [(i, t) for i, t in enumerate(things) if t[0].rstrip("*") not in {m[0] for m in MOVING}]


def art_list():
    painted = sum(len(still(g[3])) for g in CODEX)
    beasts = [m for l in LANDS for m in l[6]]
    elites, bosses = (sum(m[3] == k for m in beasts) for k in ("elite", "boss"))
    mobs = sum(KIND[m[3]][2] for m in beasts)
    rest = [("People who walk and talk", len(PEOPLE), 17 * len(PEOPLE)), ("Props that move", len(MOVING), 4 * len(MOVING)), ("Attack effects", len(FX), 2 * len(FX)), ("Item pictures", len(LOOT), len(LOOT)),
            ("Menus, map and story pictures", len(UI), 2 * len(UI)), ("Things to gather", len(GATHER), round(1.5 * len(GATHER)))]
    lab = len(beasts) + sum(r[1] for r in rest)
    credits = mobs + sum(r[2] for r in rest)
    o = ["# The Kingdom of Valedorn: what still has to be made", "",
         "Only what is really missing; everything we can use again is listed at the end. Nothing here is drawn or in the game yet, and no credits are spent. Every line has a number, so you can answer like this: \"remove RF-05, change IR-M2 to a bear, draw 14 new\".", "",
         "Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.", "",
         "## How much", "", "| Drawn by | What | How many |", "|---|---|---|"]
    groups = [("Props for the five lands", ("RF", "IR", "SF", "AF", "FC")), ("Pathways and grounds, for the city and the lands", ("GR",)), ("City buildings", ("CB",)), ("Street props", ("CS",)), ("Treasure chests: six kinds, each closed and open", ("CH",)),
              ("Rooms you can enter", ("RM",)), ("Furniture", ("FU",)), ("Portraits, with the Goblin Lord and the Tax Collector", ("PO",))]
    for name, codes in groups:
        o.append("| Codex | %s | %d |" % (name, sum(len(still(g[3])) for g in CODEX if g[0] in codes)))
    done = sum(t[0].endswith("*") for g in CODEX for _, t in still(g[3]))
    o.append("| **Codex** | **All together: %d painted, %d to go** | **%d** |" % (done, painted - done, painted))
    o.append("| PixelLab | Monsters, with %d mini-bosses and %d bosses | %d |" % (elites, bosses, len(beasts)))
    o += ["| PixelLab | %s | %d |" % r[:2] for r in rest] + ["| **PixelLab** | **All together** | **%d** |" % lab, ""]
    o += ["## PixelLab credits", "", "### All monsters and bosses", "", "| Land | Normal monsters | Mini-boss | Boss | Credits |", "|---|---|---|---|---|"]
    for l in LANDS:
        k = [m[3] for m in l[6]]
        n = len(k) - k.count("elite") - 1
        o.append("| %s | %d × 9 = %d | %s | 28 | %d |" % (l[1], n, n * 9, "15" if "elite" in k else "none", sum(KIND[x][2] for x in k)))
    o += ["| **All %d** | **%d** | **%d** | **%d** | **about %d, at most %d** |" % (len(beasts), 9 * (len(beasts) - elites - bosses), 15 * elites, 28 * bosses, mobs, round(mobs * SPARE, -1)), "",
          "Greenfield's monsters cost 4 to 7 credits each. These are counted at 9 because they are larger and have better attacks. A boss has four or five attacks of its own, so it is counted at 28. \"At most\" leaves room for drawing one in four again.", "",
          "### Everything PixelLab makes", "", "| What | Credits |", "|---|---|", "| Monsters and bosses | %d |" % mobs]
    o += ["| %s | %d |" % (r[0], r[2]) for r in rest] + ["| **All together** | **about %d, at most %d** |" % (round(credits, -1), round(credits * SPARE, -1)), "",
          "You get samples and an exact number before each part. Sound is separate (VARCO credits): about 500 for monster voices and about 600 for six pieces of music.", ""]
    o += ["## The size", "", "About **ten times** Greenfield: each land is about two Greenfields, and the city is as big as one. Walking straight across takes about 4 minutes. Signposts take you between places you have already visited, and each land is its own download, fetched when you first walk there.", "",
          "## Monsters", "", "| Land | Level | Mini-boss | Boss |", "|---|---|---|---|"]
    for l in LANDS:
        e = next(("%s (%d)" % (m[0], m[1]) for m in l[6] if m[3] == "elite"), "none, only the boss")
        o.append("| %s | %s | %s | **%s (%d)** |" % (l[1], l[2], e, l[6][-1][0], l[6][-1][1]))
    o += ["", "There are monsters for every level from 30 to 50, with no gap. A land does not grow with you: go in too early and it is hard, come back later and it is easy.", "",
          "Their strength is measured from your hero's real numbers in the game at those levels:", "", "| Kind | Basic attacks to beat it (skills are much quicker) | One hit takes, of your health |", "|---|---|---|"]
    o += ["| %s | about %d | %d%% |" % (SAY[k], h, round(sh * 100)) for k, (h, sh, _) in KIND.items()] + ["", "These numbers are a start and get tuned when you play it."]
    for code, name, levels, where, look, places, foes in LANDS:
        o += ["", "### %s, level %s" % (name, levels), "", "%s Lies %s." % (look, where), "", "**Places in it:** " + ", ".join(places) + ".", "",
              "| No. | Monster | Level | Kind | Health | One hit takes | What it does |", "|---|---|---|---|---|---|---|"]
        for i, (n, a, b, kind, does) in enumerate(foes):
            hp, hit = strength(kind, a, b)
            o.append("| %s-M%d | %s | %s | %s | %s | %s | %s |" % (code, i + 1, "**%s**" % n if kind in ("elite", "boss") else n, a if a == b else "%d–%d" % (a, b), SAY[kind], hp, hit, does))
    o += ["", "## Painted by Codex: %d" % painted, "", "What each picture shows and its size is in `docs/CODEX_ASSETS_PROMPT_6.md`. ✓ = painted and approved; they are on the branch `codex-assets-batch6`. A number that is missing moves in the game, so PixelLab makes it."]
    for code, name, _, things in CODEX:
        o += ["", "### %s: %d" % (name if code not in ("RF", "IR", "SF", "AF", "FC") else "Props for " + name, len(still(things))), "", "| No. | What |", "|---|---|"]
        o += ["| %s-%02d | %s%s |" % (code, i + 1, t[2], " ✓" if t[0].endswith("*") else "") for i, t in still(things)]
    o += ["", "## Made with PixelLab, besides the monsters"]
    o += ["", "### Props that move: %d" % len(MOVING), "", "| No. | What | How it moves |", "|---|---|---|"]
    o += ["| MV-%02d | %s | %s |" % (i + 1, m[1], m[2]) for i, m in enumerate(MOVING)]
    o += ["", "The game moves these by itself, for no credits: the lava, the watermill's wheel, the forge's fire and smoke, and everything that glows (crystals, rune circle, thrones, windows)."]
    for code, name, things in (("PE", "People who walk and talk", PEOPLE), ("FX", "Attack effects of monsters and bosses", FX), ("GA", "Things to gather", GATHER), ("LO", "Item pictures", LOOT), ("UI", "Menus, map and story pictures", UI)):
        o += ["", "### %s: %d" % (name, len(things)), "", "| No. | What |", "|---|---|"]
        o += ["| %s-%02d | %s |" % (code, i + 1, t) for i, t in enumerate(things)]
    again = numbered()
    o += ["", "## Used again, so not drawn: %d" % sum(len(t) for _, t in again), "",
          "The same picture can serve in more than one land; then it is counted in each. A number that is missing gets a new design instead. Pictures of all of it, in the colours it gets there: `docs/samples/kingdom_reuse_lands_1.png`, `_lands_2.png`, `_city.png` and `_furniture.png` (drawn by `tools/kingdom_reuse.py`)."]
    for name, things in again:
        o += ["", "### %s: %d" % (name, len(things)), "", "| No. | Used as | Picture we have |", "|---|---|---|"]
        o += ["| %d | %s | `%s` |" % (n, what, f) for n, f, what, _, _ in things]
    o += ["", "All 96 pieces of gear up to level 50, all skills and all outfits are done as well."]
    print("Codex %d, PixelLab %d; monsters %d for %d credits, all %d" % (painted, lab, len(beasts), mobs, credits))
    return o


def codex_prompt():
    painted = sum(len(still(g[3])) for g in CODEX)
    done = [(g[2], t[0][:-1]) for g in CODEX for _, t in still(g[3]) if t[0].endswith("*")]
    todo = painted - len(done)
    o = ["# Codex art request 6: the Kingdom of Valedorn", "",
         "You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. The next map is a kingdom: a royal city with five lands around it. Your samples are **approved**. This file lists the **%d images still to paint**. No monsters, no walking people, no attack effects, no item pictures, no menus and nothing that moves (portal, fires, fountain, flags): those are made elsewhere." % todo, "",
         "## What to do", "",
         "1. Paint all %d images below, one section after the other, in the same style as your approved samples." % todo,
         "2. After each section, make its preview sheet and push (rule 11). Do not wait for an answer: go on with the next section until everything is done.",
         "3. If a file from the list is already in `codex_assets/batch6/`, keep it and go on with the next one.", "",
         "**Already painted and approved, do not paint again:** " + ", ".join("`%s/%s.png`" % d for d in done) + ".", "",
         "**Also keep `props/demon_portal.png` as it is.** It will be animated elsewhere. If you still have the picture of the **fire cauldron** (a round bowl of black rock with horns, chains and red fire), save it as `props/fire_cauldron.png` with a transparent background. Do not paint a new one.", "",
         "## Rules (read first)", "",
         "1. Work on the branch you already have, `codex-assets-batch6`, and first bring the newest `main` into it: `git fetch origin`, `git switch codex-assets-batch6`, `git merge origin/main`. Save everything under `codex_assets/batch6/`.",
         "2. **Do not change anything outside `codex_assets/batch6/`.** No game code, no existing images.",
         "3. Use exactly the folder and file names below, all lowercase PNG.",
         "4. **Match what is already in the game.** Before painting, open these and work as the same painter:",
         "   - buildings and nature: `assets/environments/greenfield/props/` (above all `cottage.png`, `windmill.png`, `hall.png`, `great_oak.png`, `ruin_tower.png`, `cliff_rock.png`)",
         "   - the city's stone: `hero_source/kingdom_walls/p_gate.png`, `p_tower.png` and `p_wallall.png` (grey stone, dark red banners with a gold tree). These walls are finished: do not paint them again",
         "   - rooms: `assets/codex/interiors/`; furniture: `assets/codex/furniture/`; ground: `assets/codex/ground/`; portraits: `assets/codex/portraits/`",
         "   - your approved samples in `codex_assets/batch6/`: this is the look for everything that is left",
         "   - **every building needs its own shape.** `watermill.png` and `robe_maker.png` have the same roof, front gable and left chimney as `cottage.png`. For the buildings that are left, change the outline, the roof, the chimney and where the door is, so that a street does not look like one house in many colours",
         "   - when a line says \"not a copy of\", open that picture for its quality and scale, and design something clearly different: players know the old one from the village",
         "   - where it all goes: `docs/samples/kingdom_big_layout.png` (layout only, put together from old art)",
         "5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.",
         "6. **View:** the same as `cottage.png`: seen from the front and slightly above, standing upright, front side facing the viewer. Not isometric, not turned to the side.",
         "7. **Size:** paint props and furniture at **4 times** the in-game size listed, keeping the exact width-to-height ratio. For scale: the hero is about 48 pixels tall in the game and `cottage.png` is 136×132.",
         "8. **Props and furniture:** transparent background, one object per image, nothing cut off at the edges, the object standing on the bottom edge. No ground, no grass patch and no shadow under it: the game adds those.",
         "9. **No words, letters, watermark, frame or border** on any image. A shop shows what it sells by a carved picture on its sign.",
         "10. **Preview:** `codex_assets/batch6/preview_<section>.png`, for example `preview_ironridge.png`: a sheet of the new images next to `cottage.png` and `windmill.png` at the same scale. Report any file you could not make.",
         "11. **Put it on GitHub after every section:** commit only `codex_assets/batch6/` and push the branch `codex-assets-batch6` to `origin`. Commit the same way as your samples (the owner's GitHub account, **Sireee-builds**), with no other author and no \"Co-authored-by\" line. Do not push to `main`, do not merge into `main` and do not open a pull request. When all sections are pushed, tell the owner."]
    notes = {"ground": "Final size 1024×1024 (not times 4). Seen from straight above, **seamless on all four sides**, evenly lit, no large single object that would repeat visibly.",
             "interiors": "Final size 1792×1152 (not times 4). **Exactly the same layout as `assets/codex/interiors/room_hall.png`**: same wall height, same outer wall, same gap for the door in the middle of the bottom edge. Empty rooms: no furniture and no people, except what is part of the wall. The game adds the rest.",
             "portraits": "Final size 1024×1024 (not times 4). Head and shoulders, the face large and in the middle with all headgear inside the picture, a dark, quiet background, like the portraits already in the game."}
    n = 0
    for code, name, folder, things in CODEX:
        left = [(i, t) for i, t in still(things) if not t[0].endswith("*")]
        n += 1
        o += ["", "## %d. %s, %d images: `batch6/%s/`" % (n, name, len(left), folder), ""]
        if folder in notes:
            o += [notes[folder], "", "| No. | File | Draws |", "|---|---|---|"]
        else:
            o += ["| No. | File | In-game size | Draws |", "|---|---|---|---|"]
        for i, (f, size, _, draws) in left:
            o.append("| " + " | ".join(["%s-%02d" % (code, i + 1), "`%s.png`" % f] + (["%d×%d" % size] if size else []) + [draws]) + " |")
    print("prompt: %d to paint, %d painted" % (todo, len(done)))
    return o


def main():
    names = [(g[2], t[0].rstrip("*")) for g in CODEX for t in g[3]]
    assert len(names) == len(set(names)), "a file is listed twice"
    for name, lines in (("KINGDOM_ART_LIST.md", art_list()), ("CODEX_ASSETS_PROMPT_6.md", codex_prompt())):
        with open(os.path.join(DOCS, name), "w") as f:
            f.write("\n".join(lines) + "\n")


main()
