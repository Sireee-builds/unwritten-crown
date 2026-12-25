"""Writes the two lists for the kingdom's art, so that they always agree:
docs/KINGDOM_ART_LIST.md (everything, with the monsters' levels and strength) and
docs/CODEX_ASSETS_PROMPT_7.md (what Codex still paints). Nothing of it is in the game.

    python3 tools/kingdom_list.py
"""
import os

from kingdom_reuse import numbered

DOCS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")

# The hero at each level in gear of about that level (measured in the game): health, magic, defence.
# (godot --headless --path . res://tests/balance.tscn -- --kingdom)
HERO = {30: (592, 152, 68), 35: (630, 168, 81), 40: (737, 189, 96), 45: (861, 217, 98), 50: (860, 235, 112), 55: (993, 290, 128), 60: (1200, 314, 152),
        65: (1289, 328, 167), 70: (1419, 357, 168), 75: (1404, 375, 192), 80: (1515, 406, 197)}
# kind: basic attacks to beat it, share of the hero's health one hit takes
KIND = {"light": (6, 0.07), "normal": (9, 0.09), "strong": (13, 0.12), "caster": (7, 0.11), "elite": (45, 0.15), "boss": (160, 0.20)}
SAY = {"light": "Quick, weak", "normal": "Normal", "strong": "Slow, strong", "caster": "From afar", "elite": "Mini-boss", "boss": "BOSS"}

LANDS = [
    ("RF", "Royal Fields", "30–40", "west, on the road from Ashbrook", "Gold wheat, stone bridges, windmills. Bandits rob the king's harvest.",
     ["Toll Bridge", "Golden Acres", "Three Mills", "The Burnt Farm", "The Bandits' Hold (boss)"],
     [("Field Hound", 30, 33, "light", "Runs in packs"),
      ("Bandit", 30, 35, "normal", "Sword"),
      ("Bandit Archer", 33, 38, "caster", "Keeps its distance"),
      ("Bandit Brute", 35, 40, "strong", "Big hammer"),
      ("Cursed Scarecrow", 35, 40, "normal", "Only at night"),
      ("The Toll Master", 38, 38, "elite", "At the bridge"),
      ("Bandit Captain", 40, 40, "boss", "Blade rush, fan of knives, calls his men, fights faster when hurt")]),
    ("IR", "Ironridge", "40–50", "east", "Grey cliffs, old mines, and snow at the top.",
     ["Rocky Pass", "The Abandoned Mine", "The Orc Camp", "Frostpeak", "Ironridge Cavern (boss)"],
     [("Rock Beetle", 40, 43, "strong", "Hard shell"),
      ("Mountain Wolf", 40, 45, "light", "Runs in packs"),
      ("Orc Fighter", 43, 48, "normal", "Axe"),
      ("Orc Shaman", 45, 48, "caster", "Heals other orcs"),
      ("Mountain Troll", 45, 50, "strong", "Throws rocks"),
      ("Ironridge Captain", 48, 48, "elite", "In the orc camp"),
      ("Ironhide Troll Chief", 50, 50, "boss", "Heavy smash, rock throw, ground quake, enrage")]),
    ("SF", "Shadowfen", "50–60", "south", "Green fog, black water, graves and sunken temples.",
     ["Poisoned Marsh", "The Forgotten Cemetery", "The Ruined Temple", "Shadow Hideout", "Wraith Sanctuary (boss)"],
     [("Swamp Leech", 50, 53, "light", "Poison bite"),
      ("Cursed Crow", 50, 55, "light", "Dives from above"),
      ("Skeleton Warrior", 53, 58, "normal", "Different from your own skeletons"),
      ("Undead Knight", 55, 60, "strong", "Shield and sword"),
      ("Shadow Assassin", 58, 60, "caster", "Vanishes, strikes from behind"),
      ("Cursed Guardian", 58, 58, "elite", "Before the temple"),
      ("The Swamp Wraith", 60, 60, "boss", "Spectral slash, dark blast, raises the dead, teleports, curse field")]),
    ("AF", "The Scorchlands", "60–70", "north", "Black rock, rivers of lava and burnt fortresses.",
     ["Ashen Valley", "Fire Caverns", "The Ruined Fortress", "Demon Battlefield", "The Flame Tyrant's Throne (boss)"],
     [("Ember Slime", 60, 63, "light", "Bursts when it dies"),
      ("Fire Wolf", 60, 65, "light", "Leaves fire behind"),
      ("Ashen Bandit", 63, 68, "normal", "Burning blade"),
      ("Lava Golem", 65, 70, "strong", "Very tough"),
      ("Infernal Knight", 68, 70, "strong", "Greatsword"),
      ("Flame Demon", 68, 68, "elite", "On the battlefield"),
      ("The Flame Tyrant", 70, 70, "boss", "Flame burst, lava wave, meteors, calls demons, three stages")]),
    ("FC", "The Forgotten Crownlands", "70–80", "south-east, opened by the story", "White ruins, broken statues and purple light.",
     ["Forgotten Plains", "The Ancient Battlefield", "The Corrupted Castle", "The Abyssal Dungeon", "Throne of the Forgotten King (boss)"],
     [("Ancient Guardian", 70, 73, "strong", "Living statue"),
      ("Corrupted Knight", 70, 75, "normal", "Spear"),
      ("Abyssal Beast", 73, 78, "strong", "Leaps"),
      ("Fallen Champion", 75, 80, "normal", "Uses your own tricks: dodges and blocks"),
      ("Royal Executioner", 78, 80, "strong", "Huge axe"),
      ("The Forgotten King", 80, 80, "boss", "Royal execution, shockwave, calls shadows, King's Judgment, three stages")]),
]

# What Codex paints: file, in-game size (it paints four times that), short name, what it draws. "*" = already painted.
CODEX = [
    ("RF", "Royal Fields", "props", [
        ("stone_bridge*", (256, 104), "Stone bridge", "a wide old stone bridge crossing a river from left to right, seen like `bridge.png` in the props folder: flat paved walkway, low walls on both sides, moss. No water"),
        ("watermill*", (168, 168), "Watermill", "a mill of stone and timber with a thatched roof and a large wooden water wheel on its right side. No water"),
        ("red_barn*", (168, 144), "Big red barn", "a large farm barn of weathered dark red boards on a stone base, thatched roof, big double door, hay loft window with a hoist"),
        ("toll_gate*", (176, 112), "Toll gate", "a small guard hut of timber with a striped wooden barrier across the road to its right, a coin box and a lantern"),
        ("bandit_banner*", (36, 72), "Bandits' banner", "a torn black cloth on a rough pole, painted with two crossed daggers in dark red"),
    ]),
    ("IR", "Ironridge", "props", [
        ("cliff_wall*", (192, 168), "Cliff wall, straight", "a straight piece of tall grey mountain cliff with a flat top edge. **Its left and right sides fit together** when several stand side by side"),
        ("cliff_corner*", (104, 168), "Cliff wall, corner", "the outer end of `cliff_wall`: the same rock, its left side joins the straight piece, its right side is a rounded rocky corner"),
        ("cliff_stairs*", (112, 168), "Cliff stairs", "a steep flight of worn stone steps cut into the same cliff, from the bottom to the top edge, rock on both sides"),
        ("snow_pine*", (80, 136), "Snowy pine", "the pine of `pine_2.png` heavy with snow"),
        ("snow_rocks*", (88, 64), "Snowy rocks", "a group of grey boulders with thick snow on top and small icicles"),
        ("mine_entrance*", (168, 132), "Mine entrance", "a mine opening in a grey cliff with snow on top: heavy timber beams, a lantern on each side, dark inside"),
        ("rail_straight*", (64, 40), "Mine rails, straight", "a piece of iron rails on wooden sleepers running left to right, seen from above like a floor. Its left and right ends fit together"),
        ("rail_bend*", (64, 64), "Mine rails, bend", "the same rails turning from the left edge to the bottom edge, fitting `rail_straight`"),
        ("mine_cart*", (56, 48), "Mine cart", "a small iron-bound wooden cart full of grey ore, seen from the side"),
        ("crystals*", (72, 80), "Crystals", "a cluster of tall sharp crystals growing out of rock, **plain light grey-white**: the game colours them blue, red or purple"),
        ("stalagmites*", (88, 80), "Stalagmites", "a group of dark grey pointed cave rocks, wet and shiny"),
        ("orc_totem*", (48, 116), "Orc totem", "a tall carved war totem: a broad orc face with heavy jaw and big lower tusks, a ram skull with horns on top, iron bands, dark red war paint. Not a goblin: no long ears, no green cloth"),
        ("orc_banner*", (56, 112), "Orc war banner", "a torn dark red war banner on a rough spear, painted in black with an orc's tusked skull above two crossed axes, iron chains at the ends of the crossbar"),
    ]),
    ("SF", "Shadowfen", "props", [
        ("swamp_tree*", (160, 196), "Giant swamp tree", "a giant dead swamp tree with thick arched roots, hanging moss and a hollow in the trunk, dark green and grey"),
        ("cemetery_gate*", (136, 128), "Cemetery gate", "an open rusty iron gate between two mossy stone posts with stone skulls on top"),
        ("iron_fence*", (96, 52), "Iron fence", "rusty iron cemetery fence with spikes on a low mossy stone base. Its left and right ends fit together"),
        ("crypt*", (136, 132), "Stone crypt", "a small old stone tomb house with a heavy cracked door, moss, two dead candles"),
        ("temple_front*", (232, 196), "Sunken temple", "the front of a half-sunken ancient temple: cracked dark green stone, four columns, a dark doorway with steps, carvings of snakes, hanging roots"),
        ("hooded_statue*", (56, 112), "Hooded statue", "a tall weathered statue of a hooded figure holding a bowl in both hands, moss on the shoulders"),
        ("brazier*", (40, 64), "Brazier", "a black iron fire bowl on three legs with **pale white-grey flames**: the game colours them green, red or purple"),
        ("witch_hut*", (152, 156), "Witch's hut", "a crooked old hut on stilts of twisted roots, mossy sagging roof, one round window with a sickly green light, dried herbs, bone charms and small bottles hanging from the eaves, a black pot by the door"),
    ]),
    ("AF", "The Scorchlands", "props", [
        ("rock_spire*", (96, 176), "Black rock spire", "a tall sharp spire of black volcanic rock with thin glowing orange cracks near its foot"),
        ("demon_portal*", (132, 156), "Demon portal", "a ring of black volcanic rock with chains and carved horns, filled with dark red fire"),
        ("broken_catapult*", (120, 92), "Broken catapult", "a burnt wooden war catapult, one wheel broken, arm snapped"),
        ("giant_ribcage*", (176, 112), "Giant ribcage", "the huge old ribs and spine of a dragon-like beast, half sunk in the ground"),
        ("weapon_heap*", (80, 56), "Heap of old weapons", "rusted swords, broken shields, helmets and a torn flag piled up after a battle"),
        ("flame_throne*", (120, 152), "The Flame Tyrant's throne", "a huge throne of black rock and iron spikes with glowing lava cracks and chains"),
    ]),
    ("FC", "Forgotten Crownlands", "props", [
        ("broken_king_statue*", (96, 144), "Broken statue of a king", "an ancient white marble statue of a crowned king on a square base: one arm and half of the face broken off, cracks, a few faint purple crystals"),
        ("marble_stairs*", (176, 88), "Marble stairs", "wide cracked white marble steps leading up, with low side walls"),
        ("stone_hand*", (112, 120), "Giant stone hand", "the hand of a colossal broken marble statue reaching out of the ground"),
        ("corrupted_castle*", (360, 288), "Corrupted castle", "the front of a dead king's castle: pale cracked stone, broken towers, black roots and purple crystals growing through it, a tall dark doorway"),
        ("dungeon_door*", (80, 104), "Dungeon door", "a heavy iron door in a stone arch with a crown-shaped lock"),
        ("sarcophagus*", (96, 64), "Stone coffin", "a royal stone coffin with a knight carved on its lid, seen slightly from above"),
        ("rune_circle*", (192, 120), "Rune circle", "a ring of worn carved signs lying flat on the floor, seen at the game's angle so it looks like a wide oval, pale stone colour. No readable letters"),
        ("forgotten_throne*", (120, 168), "The Forgotten King's throne", "a tall throne of cracked white marble and dull gold, a broken crown carved above it, purple crystals at its foot"),
    ]),
    ("GR", "Pathways and grounds", "ground", [
        ("city_paving*", None, "City pathway", "the streets of the royal city: neat light grey paving stones, slightly worn, a little moss between them"),
        ("castle_tiles*", None, "Castle tiles", "the castle's courtyard: large square pale stone tiles, some with a small carved tree in the middle, thin dark joints"),
        ("mountain_stone*", None, "Mountain stone", "bare grey mountain rock with gravel and thin cracks"),
        ("snow*", None, "Snow", "trodden mountain snow with small stones and blades of dead grass showing through"),
        ("cave_floor*", None, "Cave floor", "dark, damp, uneven cave rock with small pebbles"),
        ("swamp_mud*", None, "Swamp mud", "black-green swamp mud with small puddles, dead leaves and moss"),
        ("volcanic_rock*", None, "Volcanic rock", "cracked black volcanic rock with grey ash in the cracks. No glow"),
        ("lava*", None, "Lava", "slow glowing orange lava with darker crusts floating on it: the game makes it move"),
        ("marble_floor*", None, "White marble floor", "old white marble slabs, cracked and dusty, with thin grey veins and some gaps"),
    ]),
    ("CB", "City buildings", "props", [
        ("castle_front*", (384, 288), "The royal castle, front", "the middle part of the royal castle: a tall grey stone keep with a great arched door, stained glass windows, slate-blue pointed roofs, two round towers, long dark red banners with the same gold tree as on `p_gate.png`. Its left and right sides end in plain wall, because side wings are joined on"),
        ("castle_wing*", (240, 208), "Castle side wing", "a side wing that joins the **right** side of `castle_front.png`: same stone, slate-blue roof, tall windows, one corner tower at its right end. The game mirrors it for the left side"),
        ("city_house_blue*", (112, 156), "Tall town house, blue roof", "a tall, narrow town house: three floors, grey stone and dark timber, steep slate-blue roof, one chimney, lit windows, a small door with a step"),
        ("city_house_red*", (128, 152), "Tall town house, red roof", "a second, wider town house: two floors and an attic, pale plaster with dark timber, dark red tiles, a small wooden balcony with flowers"),
        ("mansion*", (224, 184), "Noble's mansion", "a rich family's stone house: wide front, pillars beside the door, slate-blue roof with four small windows, ivy, two stone lions"),
        ("robe_maker*", (148, 144), "Robe maker", "the robe maker's shop: stone ground floor, timber upper floor, blue tiled roof, a show window with a robe on a stand, a hanging sign with a carved robe"),
        ("jeweller*", (140, 144), "Jeweller", "the jeweller's shop: pale stone, narrow barred windows with a glint of gold, dark green roof, a hanging sign with a carved ring"),
        ("potion_shop*", (140, 148), "Potion shop", "the potion shop: crooked timber house, purple-grey roof, round window with coloured bottles, dried herbs by the door, a hanging sign with a carved flask"),
        ("spellbook_shop*", (144, 156), "Spellbook shop", "the spellbook shop: old dark stone with a round corner tower and star-shaped window, midnight blue roof, a hanging sign with a carved open book"),
        ("guild_hall*", (208, 172), "Adventurers Guild", "a strong hall of stone and heavy timber, crossed sword and staff above a wide double door, shields on the wall, two torches"),
        ("tavern*", (176, 156), "Tavern", "a big friendly inn: two timber floors, warm lit windows, beer barrels beside the door, a hanging sign with a carved mug"),
        ("city_forge*", (184, 152), "The Great Forge", "the royal city's great forge, much bigger and richer than `forge.png`: thick grey stone walls, slate-blue roof, two tall chimneys, an open front with a roaring furnace, a huge iron hammer and anvil inside, racks of finished swords, a hanging sign with a carved hammer and anvil"),
        ("town_house_red*", (124, 140), "House, red roof", "a neat city home with a new design, not a copy of `house_tile.png`: grey stone ground floor, white plaster and dark timber above, red tiled roof with one small roof window, blue shutters, an iron lantern by the door"),
        ("town_house_straw*", (128, 136), "House, straw roof", "a well-kept older city home with a new design, not a copy of `house_stone.png`: round stone corner, thick trimmed straw roof with a patterned ridge, a green round-topped door, ivy on one side"),
        ("town_house_small*", (104, 120), "Small house", "a small, narrow craftsman's home with a new design, not a copy of `cottage.png`: brick and timber, steep brown shingle roof, one chimney, a wooden bench under the window, a washing line hook on the wall"),
    ]),
    ("CS", "Street props", "props", [
        ("fountain*", (112, 104), "Fountain", "a round stone fountain for the market square, two bowls, a carved tree on top, clear water"),
        ("king_statue*", (72, 136), "Statue of the king", "a bronze statue of a crowned king with a sword, point down, on a stone base with wreaths"),
        ("royal_banner*", (40, 104), "Royal banner on a pole", "a long dark red banner with the gold tree of `p_gate.png` on an iron pole"),
        ("hedge*", (80, 40), "Trimmed hedge", "a neat square-cut green hedge for the castle garden. Its left and right ends fit together"),
        ("stone_steps*", (144, 64), "Castle steps", "broad pale stone steps leading up to the castle door, a low wall on each side"),
        ("market_stall_1*", (120, 100), "Market stall 1", "a rich city market stall with a new design, not a copy of `stall_red.png`: carved dark wood posts, a dark red and gold cloth roof with a scalloped edge, neat trays of fruit, bread and cheese, a brass scale"),
        ("market_stall_2*", (120, 100), "Market stall 2", "a foreign trader's stall with a new design, not a copy of `stall_slate.png`: a deep blue and silver cloth roof, folded silks, spice bowls, small carpets, hanging brass lamps"),
    ]),
    ("CH", "Treasure chests, one kind for each region", "props", [
        ("chest_fields*", (36, 34), "Royal Fields: chest, closed", "a sturdy farm chest of honey-coloured oak with iron bands, a carved wheat sheaf on the lock plate, a bit of straw caught in the hinges. Closed"),
        ("chest_fields_open*", (36, 34), "Royal Fields: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_mountain*", (36, 34), "Ironridge: chest, closed", "a heavy miner's chest of dark steel plates and thick rivets, frost on the edges, blue-white crystals set in the corners. Closed"),
        ("chest_mountain_open*", (36, 34), "Ironridge: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_swamp*", (36, 34), "Shadowfen: chest, closed", "an old chest of black-green swollen wood with moss and small mushrooms, tarnished bronze bands shaped like snakes, a snake-head lock. Closed"),
        ("chest_swamp_open*", (36, 34), "Shadowfen: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_ash*", (36, 34), "The Scorchlands: chest, closed", "a chest of black volcanic rock and scorched iron, short horns on the corners, thin glowing orange cracks, a demon-face lock. Closed"),
        ("chest_ash_open*", (36, 34), "The Scorchlands: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_crown*", (36, 34), "Forgotten Crownlands: chest, closed", "a chest of cracked white marble and dull gold, a broken crown on the lock, small purple crystals growing from one corner. Closed"),
        ("chest_crown_open*", (36, 34), "Forgotten Crownlands: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
        ("chest_city*", (36, 34), "Valedorn, the city: chest, closed", "a royal chest of polished dark red wood and bright gold, the gold tree of `p_gate.png` on the front, a crown-shaped lock. Closed"),
        ("chest_city_open*", (36, 34), "Valedorn, the city: chest, open", "**the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png`"),
    ]),
    ("RM", "Rooms you can enter", "interiors", [
        ("room_throne*", None, "Throne room", "marble floor, gold-edged dark red carpet from the door to a raised platform at the back wall, marble pillars, tall stained glass windows, dark red banners with the gold tree"),
        ("room_dining*", None, "Royal dining hall", "dark polished wood floor, a grand fireplace in the back wall, tapestries, tall windows, two iron candle rings"),
        ("room_gallery*", None, "Long gallery", "patterned tile floor with a long blue carpet, wood panels, **a row of empty places on the wall** where paintings are hung by the game, tall windows between them"),
        ("room_royal_bed*", None, "Royal bedroom", "thick carpet over pale wood, blue and gold wall cloth, a small fireplace, curtained windows"),
        ("room_cells*", None, "Prison cells", "damp dark stone, drains in the floor, rusty rings and chains on the wall, two torches, one tiny barred window high up"),
        ("room_tavern*", None, "Tavern, inside", "worn wooden floor, big stone fireplace, timber beams, mugs on wall shelves, warm light"),
        ("room_guild*", None, "Guild hall, inside", "stone floor, weapons and hunting trophies on the back wall, a large faded map, shields, two torches"),
        ("room_books*", None, "Spellbook shop, inside", "dark blue-green floor tiles with a star pattern, the back wall full of old books up to the ceiling, blue candles. Also used as the castle library"),
        ("castle_hall", None, "Castle hallway", "**Final size 1280×2560, tall instead of wide.** Its plan is `docs/samples/castle_hall_plan.png`: put every wall and opening exactly where that picture has it. The plan shows only the places, not the look: paint it as richly as `room_throne.png`. Same back wall height, same outer wall and same door gap at the bottom as the other rooms. Polished pale stone floor, a long gold-edged dark red carpet from the bottom door straight up to the back wall. In the middle of the back wall a grand open double door with a carved crown above it (it leads to the throne room), left of it a smaller arch with stairs going up, right of it a smaller arch with dark stairs going down. In the left and in the right side wall two openings each, a carved stone post on both sides of each and a narrow red carpet leading to it from the long one. Pillars and iron wall lamps along the side walls. No doors that are closed, no furniture, no people"),
        ("room_war", None, "Castle: war room", "dark oak floor with a large worn carpet, stone walls with a **huge painted map of a kingdom with five lands** on the back wall, crossed swords, shields with the gold tree, two narrow windows. No readable words on the map"),
        ("room_barracks", None, "Castle: guards' room", "plain worn stone floor, strong timber beams, wall racks with spears and shields, hooks with red cloaks and helmets, a small iron stove built into the back wall, two small windows"),
        ("room_chapel", None, "Castle: royal chapel", "pale marble floor with a long white and gold carpet, a tall round stained glass window with a golden crown and a tree in the middle of the back wall, coloured light falling on the floor, rows of candles in wall niches, slim marble pillars"),
        ("room_treasury", None, "Castle: treasury", "dark square stone tiles, no windows, thick stone walls with iron bars and heavy riveted steel plates, deep wall shelves full of gold cups, coins and small boxes, two burning torches, a gold tree set into the middle of the floor"),
    ]),
    ("FU", "Furniture", "furniture", [
        ("kings_throne*", (64, 104), "The king's throne", "a tall carved throne of dark wood and gold, red velvet, the gold tree on its back"),
        ("royal_table*", (168, 72), "Royal dining table, laid", "a long table with a white and red cloth, silver plates, candles, roast and fruit"),
        ("painting_king*", (56, 64), "Painting of the king", "a gold-framed oil painting of a stern crowned king with a grey beard"),
        ("painting_turned*", (56, 64), "Painting turned to the wall", "the plain back of a framed painting: bare wood, cloth and nails, dust"),
        ("painting_queen*", (56, 64), "Painting of the queen and child", "the same frame: a gentle young queen holding a baby wrapped in a red blanket with gold thread"),
        ("cell_bars*", (96, 88), "Prison bars and door", "a wall of rusty iron bars with a barred door in the middle, closed. Its left and right ends fit together"),
        ("straw_bed*", (64, 40), "Prison bed", "a poor bed of straw on boards with a torn blanket"),
        ("robe_stand*", (40, 76), "Robe on a stand", "a tailor's wooden dummy wearing an unfinished deep blue robe with pins and a measuring tape"),
        ("cloth_rolls*", (72, 60), "Rolls of cloth", "a wooden rack with rolls of coloured cloth"),
        ("jewel_case*", (80, 56), "Jewel case", "a glass-topped wooden show case with rings and necklaces on dark velvet"),
        ("alchemy_table*", (88, 68), "Potion maker's table", "a table with glass flasks, coloured liquids, a small burner, herbs and a mortar"),
        ("book_stand*", (40, 60), "Spellbook on a stand", "a carved stand with a large open spellbook, faint blue signs on the pages. No readable letters"),
        ("tavern_bar*", (152, 72), "Tavern bar", "a long wooden bar with mugs, a beer tap and small barrels behind it"),
        ("royal_bed*", (96, 116), "Royal bed", "a grand four-poster bed: carved dark wood and gold, tied-back dark red velvet curtains, white fur blanket, the gold tree on the headboard"),
        ("royal_wall_banner*", (40, 80), "Royal wall banner", "a dark red wall banner with gold fringe and the gold tree of `p_gate.png`, on a gold-tipped rod. No pole below it"),
        ("war_table", (112, 64), "War table", "a big heavy oak table with a map of the kingdom on it, small carved soldiers and horses, candles, daggers holding the corners. No readable words"),
        ("bunk_bed", (60, 76), "Guards' bunk bed", "a simple wooden bunk bed, grey blankets, a red cloak hanging over the rail, boots under it"),
        ("chapel_altar", (96, 72), "Chapel altar", "a white marble altar with gold edges, a white cloth, candles and an empty red cushion where a crown could lie"),
        ("chapel_bench", (84, 36), "Chapel bench", "a long carved dark wood prayer bench, seen from the front"),
        ("gold_pile", (72, 48), "Heap of gold", "a heap of gold coins, cups, jewels and a small open chest"),
        ("crown_stand", (36, 68), "Crown on a stand", "an old golden crown on a red cushion under a glass cover, on a carved stone foot"),
    ]),
    ("PO", "Portraits", "portraits", [
        ("goblin_lord*", None, "Goblin Lord (Greenfield)", "boss of the goblin camp: heavy green face, tusks, small angry orange eyes, long ears with a gold ring, spiked iron crown, grey-white fur collar, large animal skull on his shoulder, crossed leather straps with a gold buckle. Brutal and proud, not funny. **Look at `docs/samples/codex5/goblin_lord_game_art.png`**: same clothes, colours and face"),
        ("tax_captain*", None, "Tax Collector (Greenfield)", "a captain of the king: open-faced steel helmet with a big black feather plume, hard cold eyes, polished steel armour with gold edges, dark red cloak with a gold clasp, the king's dark red flag with a gold crown behind him. On foot, no horse. **Look at `docs/samples/codex5/tax_collector_game_art.png`**: same clothes and colours"),
        ("king*", None, "The King", "a tired, proud ruler of about fifty-five: short grey beard, heavy gold crown, dark red robe with white fur, eyes that hide something, the throne room dim behind him"),
        ("royal_advisor*", None, "Royal Advisor", "a thin, clever man of about sixty: shaved head, narrow smile, black and dark blue robe, silver chain of office, a dark corridor behind him"),
        ("guard_captain*", None, "Captain of the Guard", "a strong woman of about forty: dark skin, short black braids, steel armour with a dark red sash and the gold tree, castle wall behind her"),
        ("guild_master*", None, "Guild Master", "the master of the Adventurers Guild: a woman of about fifty, short grey hair, a scar across one eyebrow, calm and sharp eyes, dark leather coat with a fur collar and a silver guild badge, a hall with hunting trophies dim behind her"),
        ("robe_maker*", None, "Robe maker", "an elegant man of about forty-five: neat dark moustache, small round glasses, deep blue waistcoat, pins in his collar, rolls of cloth behind him"),
        ("jeweller*", None, "Jeweller", "a small old woman: white hair in a bun, a magnifying glass on a chain, many fine rings, a warm lamp and jewels behind her"),
        ("potion_seller*", None, "Potion seller", "a cheerful young man: messy red hair, stained green apron, one singed eyebrow, shelves of glowing bottles behind him"),
        ("book_keeper*", None, "Spellbook keeper", "a very old man: long white beard, blind pale eyes, midnight blue hood with silver stars, walls of old books behind him"),
        ("master_smith*", None, "Master smith", "a huge bald man: soot on his face, thick black beard in two braids, leather apron, the great forge glowing behind him"),
        ("tavern_keeper*", None, "Tavern keeper", "a round, laughing woman of about fifty: rosy cheeks, brown curls under a cloth, rolled-up sleeves, the warm tavern behind her"),
        ("trader", None, "Travelling trader", "a broad, friendly man of about fifty with a curly dark beard and laughing eyes, a wide dark green hat with a feather, a mustard yellow coat with many pockets, a scarf, one gold earring. Behind him the shelves of his wagon and a lantern"),
        ("prisoner_knight", None, "Prisoner 1: the old knight", "a gaunt old man of about seventy who has been locked up for almost twenty years: long tangled white beard and hair, tired but proud and kind eyes, an old scar over one eyebrow, a torn grey prison shirt with the faded gold tree of the royal guard still on a rag over his shoulder, an iron ring with a chain around his neck. Behind him the dark cell wall and a little light from a small barred window"),
        ("prisoner_thief", None, "Prisoner 2: the young thief", "a clever young woman of about twenty-five: short messy black hair, sharp green eyes, a crooked half smile, a bruise on one cheek, a dirty dark hood and a torn leather vest, turning a bent hairpin like a lock pick between her fingers. Behind her rusty cell bars and warm torch light"),
    ]),
    ("GA", "Things to gather, each full and taken", "props", [
        ("swamp_flower", (28, 28), "Swamp flower", "a swamp flower with three large pale violet petals, a white middle and dark green leaves in a bit of moss. Like `herb.png` and `ore_iron.png` in the props folder"),
        ("swamp_flower_empty", (28, 28), "Swamp flower, taken", "**the same picture after the hero took it**: only the cut stems and leaves are left. Exactly the same size and place"),
        ("ash_root", (32, 28), "Ash root", "a thick twisted grey-red root growing out of cracked black earth, small ember-orange tips. Like `herb.png` and `ore_iron.png` in the props folder"),
        ("ash_root_empty", (32, 28), "Ash root, taken", "**the same picture after the hero took it**: only the torn earth with a small hole is left. Exactly the same size and place"),
        ("ore_mythril", (40, 34), "Mythril ore", "a grey rock with bright silver-blue mythril veins, the same rock shape as `ore_iron.png`. Like `herb.png` and `ore_iron.png` in the props folder"),
        ("ore_mythril_empty", (40, 34), "Mythril ore, taken", "**the same picture after the hero took it**: the same rock broken open, no silver left. Exactly the same size and place"),
        ("crystal_node", (40, 40), "Crystal to mine", "a small rock with five short crystals, **plain light grey-white**: the game colours them dark violet or flame orange. Like `herb.png` and `ore_iron.png` in the props folder"),
        ("crystal_node_empty", (40, 40), "Crystal to mine, taken", "**the same picture after the hero took it**: the same rock with only broken stumps of crystal. Exactly the same size and place"),
        ("relic_pile", (44, 34), "Ancient relic pile", "a small heap of old white marble pieces, a cracked golden cup, a broken mask and an old coin. Like `herb.png` and `ore_iron.png` in the props folder"),
        ("relic_pile_empty", (44, 34), "Ancient relic pile, taken", "**the same picture after the hero took it**: the same heap searched through: only marble pieces are left. Exactly the same size and place"),
    ]),
    ("LO", "Monster drops and other items", "icons", [
        ("hound_fang", None, "Hound fang", "a long yellowed dog's fang with a bit of torn brown leather collar"),
        ("bandit_purse", None, "Bandit's coin purse", "a small worn leather purse tied with a red cord, two coins falling out"),
        ("bent_arrowheads", None, "Bandit's arrowheads", "three iron arrowheads with red feathers, bound together with string"),
        ("hammer_head", None, "Broken hammer head", "the cracked iron head of a giant hammer with a splinter of its handle"),
        ("cursed_straw", None, "Cursed straw", "a bundle of dark golden straw bound with black cord, faint red sparks between the stalks"),
        ("royal_seal", None, "Stolen royal seal", "a round golden seal stamp with the royal tree and a red ribbon"),
        ("captains_blade", None, "Bandit Captain's blade", "the broken-off upper half of a curved black and silver blade with a wolf engraved on it"),
        ("beetle_shell", None, "Beetle shell", "a curved plate of dark grey beetle shell with small blue crystals on it"),
        ("thick_pelt", None, "Thick pelt", "a rolled thick white and grey winter wolf pelt, tied with a cord"),
        ("orc_tooth", None, "Orc tooth", "a big curved orc tusk with an iron ring around it"),
        ("shaman_charm", None, "Shaman's charm", "a small ram skull on a cord with green beads and feathers"),
        ("troll_hide", None, "Troll hide", "a folded piece of thick blue-grey troll skin with moss on it"),
        ("captains_emblem", None, "Captain's emblem", "a heavy black iron badge with a tusked skull and a red cloth strip"),
        ("chief_tusk", None, "Troll Chief's tusk", "a huge broken troll tusk with a gold ring around it"),
        ("leech_extract", None, "Leech extract", "a small round glass flask with thick dark red liquid and a cork"),
        ("dark_feather", None, "Dark feather", "a long black feather with a green shimmer at its edge"),
        ("bone_fragment", None, "Bone fragment", "two old brown pieces of bone with moss on them"),
        ("rusted_armor", None, "Rusted armour piece", "a dented rusty shoulder plate with a torn green strap"),
        ("shadow_essence", None, "Shadow essence", "a small black glass bottle with violet smoke turning inside"),
        ("ancient_seal", None, "Ancient seal", "a round dark green stone seal with a carved snake"),
        ("wraith_essence", None, "Wraith essence", "a tall bottle with a ghostly green flame inside, silver top"),
        ("ember_core", None, "Ember core", "a round glowing orange core inside cracked black crust"),
        ("flame_pelt", None, "Flame pelt", "a rolled black pelt with glowing orange hair tips"),
        ("ashen_mask", None, "Ashen mask", "a burnt grey iron breathing mask with straps, ash on it"),
        ("lava_stone", None, "Lava stone", "a rough black stone with bright lava cracks"),
        ("infernal_plate", None, "Infernal plate", "a jagged black and dark red armour plate with a glowing red edge"),
        ("demon_core", None, "Demon core", "a dark red crystal heart held by small black claws"),
        ("tyrant_core", None, "Flame Tyrant's core", "a large white-hot burning core in a broken black iron crown"),
        ("ancient_shard", None, "Ancient shard", "a sharp piece of white marble with gold lines and a violet glow in its cracks"),
        ("corrupted_steel", None, "Corrupted steel", "a bent silver steel bar with violet crystals growing out of it"),
        ("abyssal_hide", None, "Abyssal hide", "a folded black scaly hide with pale bone spikes"),
        ("champions_relic", None, "Champion's relic", "a broken golden laurel wreath on a blue ribbon"),
        ("executioners_seal", None, "Executioner's seal", "a dark iron coin with a crescent axe on it, on a short chain"),
        ("king_fragment", None, "Forgotten King's fragment", "a broken piece of a golden crown with a violet stone"),
        ("mythril_ore", None, "Mythril ore", "a lump of grey rock with bright silver-blue metal"),
        ("mountain_herb", None, "Mountain herb", "a small bundle of silver-green herbs with tiny white flowers"),
        ("swamp_flower", None, "Swamp flower", "a cut pale violet swamp flower with two leaves"),
        ("ash_root", None, "Ash root", "a twisted grey-red root with ember-orange tips"),
        ("dark_crystal", None, "Dark crystal", "one sharp dark violet crystal"),
        ("flame_crystal", None, "Flame crystal", "one sharp orange-red crystal with a bright middle"),
        ("antidote", None, "Antidote", "a slim bottle of clear light green medicine with a leaf tied to its neck"),
        ("royal_letter", None, "Royal letter", "a folded letter of fine paper with a red wax seal of the gold tree. No readable words"),
        ("prison_key", None, "Prison key", "a big old rusty iron key on a ring"),
        ("guild_badge", None, "Guild badge", "a bronze badge with a crossed sword and staff"),
        ("queens_portrait", None, "The queen's portrait", "a tiny painted portrait of a young queen in an oval golden locket"),
    ]),
    ("UI", "Crests, status marks and badges", "menu", [
        ("crest_fields", None, "Land crest: Royal Fields", "a wheat sheaf and a windmill on gold and green"),
        ("crest_ironridge", None, "Land crest: Ironridge", "a snowy mountain with a crossed pickaxe and axe on steel grey and blue"),
        ("crest_shadowfen", None, "Land crest: Shadowfen", "a coiled snake around a dead tree on dark green and black"),
        ("crest_ashenfall", None, "Land crest: The Scorchlands", "a horned flame over a black volcano on dark red and black"),
        ("crest_crownlands", None, "Land crest: Forgotten Crownlands", "a broken crown with violet crystals on white marble and purple"),
        ("crest_valedorn", None, "City crest: Valedorn", "the gold tree of `p_gate.png` under a crown on dark red, the richest of the six"),
        ("mark_poison", None, "Status mark: poisoned", "a green drop with a small skull in it"),
        ("mark_curse", None, "Status mark: cursed", "a violet eye with a slit, surrounded by thorns"),
        ("mark_burning", None, "Status mark: burning", "an orange-red flame with a yellow middle"),
        ("rep_1_stranger", None, "City badge 1: Stranger", "a plain round grey iron badge with an empty shield"),
        ("rep_2_known", None, "City badge 2: Known", "a bronze badge, a shield with a small tree"),
        ("rep_3_trusted", None, "City badge 3: Trusted", "a silver badge, a shield with the tree and two leaves"),
        ("rep_4_friend", None, "City badge 4: Friend of the Crown", "a golden badge, the tree on a red shield, a laurel wreath"),
        ("rep_5_hero", None, "City badge 5: Hero of Valedorn", "a large golden badge, the tree under a jewelled crown, a wreath, red ribbons"),
        ("guild_1_iron", None, "Guild badge 1: Iron", "a crossed sword and staff on a rough iron shield"),
        ("guild_2_bronze", None, "Guild badge 2: Bronze", "the same crossed sword and staff on a bronze shield with rivets"),
        ("guild_3_silver", None, "Guild badge 3: Silver", "the same on a silver shield with small wings"),
        ("guild_4_gold", None, "Guild badge 4: Gold", "the same on a golden shield with large wings and a red stone"),
    ]),
]

# Everything here behaves like the villagers in Ashbrook. Name, own habit (12 pictures, played now and then).
# One for each side of the city. They walk, fight and kneel down when beaten.
GUARDS = [("Guard of the west gate", "spear and round shield, kettle hat, wheat gold and green. **Drawn** ✓"), ("Guard of the north gate", "tower shield and axe, soot-black plate with glowing edges. **Drawn** ✓"),
          ("Guard of the east gate", "two-handed axe, wolf fur, long braided beard. **Drawn** ✓"), ("Guard of the south gate", "crossbow, green hood and lantern. **Drawn** ✓")]
PEOPLE = [("The King", "straightens his cloak and looks over his people"), ("Royal Advisor", "reads a small scroll"), ("Captain of the Guard", "rests a hand on the sword and looks around"), ("Guild Master", "crosses arms and nods"),
          ("Robe maker", "measures with a tape"), ("Jeweller", "looks at a ring through a magnifying glass"), ("Potion seller", "shakes a bottle"), ("Spellbook keeper", "opens the book and feels along a page"), ("Master smith", "wipes the forehead, hammer in hand"),
          ("Tavern keeper", "holds her belly and laughs"), ("Noble man", "takes off his hat and bows"), ("Noble woman", "opens a fan"), ("City man", "eats an apple"), ("City woman", "sorts a shopping basket"), ("Old city man", "leans on a stick and coughs"),
          ("Market woman", "calls out and waves"), ("Travelling trader", "polishes a small lamp and holds it up")]
# What each monster leaves behind; every monster has its own.
DROPS = {"Field Hound": "hound_fang", "Bandit": "bandit_purse", "Bandit Archer": "bent_arrowheads", "Bandit Brute": "hammer_head", "Cursed Scarecrow": "cursed_straw", "The Toll Master": "royal_seal", "Bandit Captain": "captains_blade",
         "Rock Beetle": "beetle_shell", "Mountain Wolf": "thick_pelt", "Orc Fighter": "orc_tooth", "Orc Shaman": "shaman_charm", "Mountain Troll": "troll_hide", "Ironridge Captain": "captains_emblem", "Ironhide Troll Chief": "chief_tusk",
         "Swamp Leech": "leech_extract", "Cursed Crow": "dark_feather", "Skeleton Warrior": "bone_fragment", "Undead Knight": "rusted_armor", "Shadow Assassin": "shadow_essence", "Cursed Guardian": "ancient_seal", "The Swamp Wraith": "wraith_essence",
         "Ember Slime": "ember_core", "Fire Wolf": "flame_pelt", "Ashen Bandit": "ashen_mask", "Lava Golem": "lava_stone", "Infernal Knight": "infernal_plate", "Flame Demon": "demon_core", "The Flame Tyrant": "tyrant_core",
         "Ancient Guardian": "ancient_shard", "Corrupted Knight": "corrupted_steel", "Abyssal Beast": "abyssal_hide", "Fallen Champion": "champions_relic", "Royal Executioner": "executioners_seal", "The Forgotten King": "king_fragment"}
# Everything each monster does besides standing, walking and dying: (movement, the effect drawn for it). Made for the
# designs the owner picked. "*" = no movement of its own: it happens while the monster walks or dies.
ATTACKS = {
    "Field Hound": [("Bite", "Bite snap"), ("Leap", "Charge dust")],
    "Bandit": [("Sword cut", "Blade slash"), ("Dagger stab", "Blade slash")],
    "Bandit Archer": [("Draws the bow and shoots", "Arrow in flight")],
    "Bandit Brute": [("Hammer from above", "Heavy blow, dust and stones"), ("Wide hammer swing", "Heavy weapon sweep")],
    "Cursed Scarecrow": [("Cuts with both sickles", "Blade slash"), ("*Bursts into cursed straw when it dies", "Cursed straw burst")],
    "The Toll Master": [("Wide mace swing", "Heavy weapon sweep"), ("Smashes the ground", "Heavy blow, dust and stones"), ("Shouts for his men", "War cry")],
    "Bandit Captain": [("Double blade cut", "Blade slash"), ("Blade rush", "Blade rush"), ("Fan of knives", "Thrown knife"), ("Calls his men", "War cry"), ("New stage: rage", "Rage glow")],
    "Rock Beetle": [("Horn charge", "Charge dust"), ("Tosses you with the horn", "Heavy blow, dust and stones")],
    "Mountain Wolf": [("Bite", "Bite snap"), ("Leap", "Charge dust")],
    "Orc Fighter": [("Axe cut", "Blade slash"), ("Shield blow", "Heavy blow, dust and stones")],
    "Orc Shaman": [("Green bolt", "Shaman's bolt"), ("Heals other orcs", "Orc healing magic")],
    "Mountain Troll": [("Club blow", "Heavy blow, dust and stones"), ("Throws a rock", "Thrown rock")],
    "Ironridge Captain": [("Axe from above", "Heavy blow, dust and stones"), ("Spins with the axe", "Heavy weapon sweep"), ("Charge", "Charge dust"), ("Battle roar", "War cry")],
    "Ironhide Troll Chief": [("Heavy smash", "Heavy blow, dust and stones"), ("Wide swing", "Heavy weapon sweep"), ("Rock throw", "Thrown rock"), ("Ground quake", "Troll ground quake"), ("New stage: rage", "Rage glow")],
    "Swamp Leech": [("Poison bite", "Bite snap"), ("Spits poison", "Poison splash")],
    "Cursed Crow": [("Dives from above", "Diving feathers")],
    "Skeleton Warrior": [("Sword cut", "Blade slash"), ("Blocks with the shield", "Blocked blow spark")],
    "Undead Knight": [("Sword cut", "Blade slash"), ("Shield blow", "Heavy blow, dust and stones")],
    "Shadow Assassin": [("Vanishes and comes back", "Smoke puff"), ("Strikes from behind", "Shadow cut")],
    "Cursed Guardian": [("Cuts with both swords", "Blade slash"), ("Cursed seal", "Cursed seal burst"), ("Poison breath", "Poison cloud")],
    "The Swamp Wraith": [("Scythe slash", "Wraith slash"), ("Dark blast", "Dark blast"), ("Raises the dead", "Dead hands rising"), ("Teleports", "Smoke puff"), ("Curse field", "Curse field"), ("New stage: rage", "Rage glow")],
    "Ember Slime": [("Jumps at you", "Heavy blow, dust and stones"), ("*Bursts when it dies", "Ember burst")],
    "Fire Wolf": [("Burning bite", "Bite snap"), ("Leap", "Charge dust"), ("*Leaves fire behind while it runs", "Fire trail")],
    "Ashen Bandit": [("Burning cut", "Burning slash"), ("Burning thrust", "Spear thrust")],
    "Lava Golem": [("Lava fist", "Lava splash"), ("Both fists on the ground", "Heavy blow, dust and stones")],
    "Infernal Knight": [("Greatsword swing", "Burning slash"), ("Sword into the ground, fire runs out", "Fire trail")],
    "Flame Demon": [("Trident thrust", "Spear thrust"), ("Wing beat of fire", "Fire wing wave"), ("Breathes flames", "Flame burst")],
    "The Flame Tyrant": [("Burning sword", "Burning slash"), ("Flame burst", "Flame burst"), ("Lava wave", "Lava wave"), ("Calls meteors", "Falling meteor"), ("Calls demons", "Demon portal opening"), ("New stage: rage", "Rage glow")],
    "Ancient Guardian": [("Halberd blow", "Heavy blow, dust and stones"), ("Violet stone fist", "Purple shockwave")],
    "Corrupted Knight": [("Spear thrust", "Spear thrust"), ("Shield blow", "Heavy blow, dust and stones")],
    "Abyssal Beast": [("Claw swipe", "Claw marks"), ("Leaps and lands", "Purple shockwave")],
    "Fallen Champion": [("Fast sword cuts", "Blade slash"), ("Blocks", "Blocked blow spark"), ("Dodges", "Smoke puff")],
    "Royal Executioner": [("Axe from above", "Heavy blow, dust and stones"), ("Axe wave", "Execution axe wave")],
    "The Forgotten King": [("Fast sword cuts", "Blade slash"), ("Royal execution", "Execution axe wave"), ("Shockwave", "Purple shockwave"), ("Calls shadows", "Shadow rising"), ("King's Judgment", "King's Judgment light"), ("New stage: rage", "Rage glow")],
}
FX = list(dict.fromkeys(e for l in LANDS for m in l[6] for _, e in ATTACKS[m[0]]))
UI = ["Kingdom map picture", "Boss health bar frame", "Loading picture: the city", "Ending picture: wear the crown", "Ending picture: share the crown", "Ending picture: break the crown"]
# These move in the game, so PixelLab draws them; their numbers on Codex's list stay empty.
MOVING = [("demon_portal", "Demon portal", "the red fire turns inside the ring. **Drawn** ✓"),
          ("fire_cauldron", "Fire cauldron", "a horned black rock bowl with chains, for the Scorchlands; the red fire burns. **Drawn** ✓"),
          ("brazier", "Brazier", "an iron fire bowl; the flames burn. Coloured green, red or purple by the game. **Drawn** ✓"),
          ("fountain", "Fountain", "the market's fountain; the water runs and splashes. **Drawn** ✓"),
          ("royal_banner", "Royal banner on a pole", "dark red with the gold tree; waves in the wind. **Drawn** ✓"),
          ("bandit_banner", "Bandits' banner", "torn black cloth with two daggers; waves in the wind. **Drawn** ✓"),
          ("orc_banner", "Orc war banner", "torn dark red cloth with a tusked skull; waves in the wind. **Drawn** ✓"),
          ("trader_wagon", "The trader's wagon", "a covered wagon from the side, full of goods: rolls with turning wheels and swinging pots and lantern, stands, and its side folds up into a shop. **Drawn** ✓"),
          ("trader_horse", "The trader's horse", "a strong brown draught horse in harness, from the side: pulls the wagon at a walk, and stands breathing and shaking its head. **Drawn** ✓")]
# Seen only in their cells, from the front: no walking, so they cost about half.
PRISONERS = [("Prisoner 1: the old knight", "sits, stands up when you come, holds the bars and talks"), ("Prisoner 2: the young thief", "leans on the wall, plays with a bent hairpin, picks a lock")]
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
    hits, share = KIND[kind]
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
    from kingdom_moves import costs  # it needs this file first
    credit = costs()
    mobs = sum(sum(c) for c in credit.values())
    rest = [("People who walk and talk", len(PEOPLE), 17 * len(PEOPLE)), ("Prisoners in their cells", len(PRISONERS), 8 * len(PRISONERS)), ("Guards of the four gates, who walk and fight", len(GUARDS), 20 * len(GUARDS)), ("Props that move, with the trader's wagon and horse", len(MOVING), 4 * len(MOVING) + 4), ("Attack effects, for all monsters", len(FX), 2 * len(FX)),
            ("Map, boss bar and story pictures", len(UI), 2 * len(UI))]
    lab = len(beasts) + sum(r[1] for r in rest)
    credits = mobs + sum(r[2] for r in rest)
    o = ["# The Kingdom of Valedorn: what still has to be made", "",
         "Only what is really missing; everything we can use again is listed at the end. Nothing of it is in the game yet. ✓ = painted. Every line has a number, so you can answer like this: \"remove RF-05, change IR-M2 to a bear, draw 14 new\".", "",
         "Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.", "",
         "## How much", "", "| Drawn by | What | How many |", "|---|---|---|"]
    groups = [("Props for the five lands", ("RF", "IR", "SF", "AF", "FC")), ("Pathways and grounds, for the city and the lands", ("GR",)), ("City buildings", ("CB",)), ("Street props", ("CS",)), ("Treasure chests: six kinds, each closed and open", ("CH",)),
              ("Rooms you can enter", ("RM",)), ("Furniture", ("FU",)), ("Portraits, with the Goblin Lord and the Tax Collector", ("PO",)),
              ("Things to gather, each full and taken", ("GA",)), ("Monster drops and other items", ("LO",)), ("Crests, status marks and badges", ("UI",))]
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
        c = credit[l[1]]
        o.append("| %s | %d: %d | %s | %d | %d |" % (l[1], n, c[0], c[1] or "none", c[2], sum(c)))
    o += ["| **All %d** | **%d** | **%d** | **%d** | **about %d, at most %d** |" % (len(beasts), *[sum(c[i] for c in credit.values()) for i in range(3)], mobs, round(mobs * SPARE, -1)), "",
          "The owner has picked the designs. Every animation of every monster (standing, walking, each attack, dying, a boss's roar and rage) and its price: `docs/KINGDOM_MONSTERS.md`. \"At most\" leaves room for drawing one in four again.", "",
          "### Everything PixelLab makes", "", "| What | Credits |", "|---|---|", "| Monsters and bosses | %d |" % mobs]
    o += ["| %s | %d |" % (r[0], r[2]) for r in rest] + ["| **All together** | **about %d, at most %d** |" % (round(credits, -1), round(credits * SPARE, -1)), "",
          "You get samples and an exact number before each part. Sound is separate (VARCO credits): about 600 for six pieces of music (the monster voices are made, see SOUND_PLAN.md).", ""]
    o += ["## The size", "", "About **ten times** Greenfield: each land is about two Greenfields, and the city is as big as one. Walking straight across takes about 4 minutes. Signposts take you between places you have already visited, and each land is its own download, fetched when you first walk there.", "",
          "## Monsters", "", "| Land | Level | Mini-boss | Boss |", "|---|---|---|---|"]
    for l in LANDS:
        e = next(("%s (%d)" % (m[0], m[1]) for m in l[6] if m[3] == "elite"), "none, only the boss")
        o.append("| %s | %s | %s | **%s (%d)** |" % (l[1], l[2], e, l[6][-1][0], l[6][-1][1]))
    o += ["", "There are monsters for every level from 30 to 80, with no gap. A land does not grow with you: go in too early and it is hard, come back later and it is easy.", "",
          "Their strength is measured from your hero's real numbers in the game at those levels:", "", "| Kind | Basic attacks to beat it (skills are much quicker) | One hit takes, of your health |", "|---|---|---|"]
    o += ["| %s | about %d | %d%% |" % (SAY[k], h, round(sh * 100)) for k, (h, sh) in KIND.items()] + ["", "These numbers are a start and get tuned when you play it."]
    for code, name, levels, where, look, places, foes in LANDS:
        o += ["", "### %s, level %s" % (name, levels), "", "%s Lies %s." % (look, where), "", "**Places in it:** " + ", ".join(places) + ".", "",
              "| No. | Monster | Level | Kind | Health | One hit takes | What it does |", "|---|---|---|---|---|---|---|"]
        for i, (n, a, b, kind, does) in enumerate(foes):
            hp, hit = strength(kind, a, b)
            o.append("| %s-M%d | %s | %s | %s | %s | %s | %s |" % (code, i + 1, "**%s**" % n if kind in ("elite", "boss") else n, a if a == b else "%d–%d" % (a, b), SAY[kind], hp, hit, does))
    o += ["", "## Painted by Codex: %d" % painted, "", "What the pictures still to paint show is in `docs/CODEX_ASSETS_PROMPT_7.md`. ✓ = painted; they are on the branch `codex-assets-batch6`. A number that is missing moves in the game, so PixelLab makes it."]
    for code, name, _, things in CODEX:
        o += ["", "### %s: %d" % (name if code not in ("RF", "IR", "SF", "AF", "FC") else "Props for " + name, len(still(things))), "", "| No. | What |", "|---|---|"]
        o += ["| %s-%02d | %s%s |" % (code, i + 1, t[2], " ✓" if t[0].endswith("*") else "") for i, t in still(things)]
    o += ["", "## Made with PixelLab, besides the monsters"]
    o += ["", "### Props that move: %d" % len(MOVING), "", "| No. | What | How it moves |", "|---|---|---|"]
    o += ["| MV-%02d | %s | %s |" % (i + 1, m[1], m[2]) for i, m in enumerate(MOVING)]
    o += ["", "All nine are drawn and move; their frames are in `hero_source/kingdom_moving/`, a moving preview is `docs/samples/kingdom_props.gif`.", "", "The game moves these by itself, for no credits: the lava, the watermill's wheel, the forge's fire and smoke, and everything that glows (crystals, rune circle, thrones, windows)."]
    o += ["", "### People who walk and talk: %d, %d prisoners and %d gate guards" % (len(PEOPLE), len(PRISONERS), len(GUARDS)), "",
          "Each is drawn like the villagers in Ashbrook: standing and breathing, walking in every direction, and one habit of their own. In the game they get the same behaviour too: a round of places to go, their own house, they stop and talk with each other, shop, go indoors and go home at night. The plan for their days is in `docs/KINGDOM_PLAN.md`.", "",
          "| No. | Who | Own habit |", "|---|---|---|"]
    o += ["| PE-%02d | %s | %s |" % (i + 1, *p) for i, p in enumerate(PEOPLE)]
    o += ["| PE-%02d | %s | %s |" % (len(PEOPLE) + i + 1, *p) for i, p in enumerate(PRISONERS)]
    o += ["| PE-%02d | %s | %s |" % (len(PEOPLE) + len(PRISONERS) + i + 1, *p) for i, p in enumerate(GUARDS)]
    o += ["", "The two prisoners stay in their cells, so they are drawn from the front only and do not walk.", "",
          "**All %d are drawn and move.** Their sheets, ready for the game, are in `hero_source/kingdom_people/sheets/` (`sheets.json` says where each movement starts); moving previews are `docs/samples/kingdom_people_moving.gif` and `docs/samples/kingdom_guards_moving.gif`." % (len(PEOPLE) + len(PRISONERS) + len(GUARDS))]
    o += ["", "The castle guards, the trader's two bodyguards and the city watch use the royal soldiers we already have (standing, walking, fighting), so they cost nothing."]
    o += ["", "### Every monster's attacks and drop", "", "Each attack has its effect in the list below. The monsters' own movements for them (swing, bite, throw, cast) are drawn with the monster. Where one effect serves several monsters, the game changes its colour and size: green in Shadowfen, fire in the Scorchlands, purple in the Crownlands.", "",
          "| No. | Monster | Attacks → effect | Drops |", "|---|---|---|---|"]
    items = {t[0].rstrip("*"): t[2] for g in CODEX if g[0] == "LO" for t in g[3]}
    for l in LANDS:
        for i, m in enumerate(l[6]):
            o.append("| %s-M%d | %s | %s | %s |" % (l[0], i + 1, m[0], "; ".join("%s → *%s*" % (a.lstrip("*"), e) for a, e in ATTACKS[m[0]]), items[DROPS[m[0]]]))
    users = {e: [m[0] for l in LANDS for m in l[6] if e in [x for _, x in ATTACKS[m[0]]]] for e in FX}
    o += ["", "### Attack effects: %d" % len(FX), "", "| No. | Effect | Used by |", "|---|---|---|"]
    o += ["| FX-%02d | %s | %s |" % (i + 1, e, ", ".join(users[e])) for i, e in enumerate(FX)]
    for code, name, things in (("UI", "Map, boss bar and story pictures", UI),):
        o += ["", "### %s: %d" % (name, len(things)), "", "| No. | What |", "|---|---|"]
        o += ["| %s-%02d | %s |" % (code + "-P" if code == "UI" else code, i + 1, t) for i, t in enumerate(things)]
    again = numbered()
    o += ["", "## Used again, so not drawn: %d" % sum(len(t) for _, t in again), "",
          "The same picture can serve in more than one land; then it is counted in each. A number that is missing gets a new design instead. Pictures of all of it, in the colours it gets there: `docs/samples/kingdom_reuse_lands_1.png`, `_lands_2.png`, `_city.png` and `_furniture.png` (drawn by `tools/kingdom_reuse.py`)."]
    for name, things in again:
        o += ["", "### %s: %d" % (name, len(things)), "", "| No. | Used as | Picture we have |", "|---|---|---|"]
        o += ["| %d | %s | `%s` |" % (n, what, f) for n, f, what, _, _ in things]
    o += ["", "All 96 pieces of gear we have, all skills and all outfits are done as well."]
    print("Codex %d, PixelLab %d; monsters %d for %d credits, all %d" % (painted, lab, len(beasts), mobs, credits))
    return o


def codex_prompt():
    painted = sum(len(still(g[3])) for g in CODEX)
    done = [(g[2], t[0][:-1]) for g in CODEX for _, t in still(g[3]) if t[0].endswith("*")]
    todo = painted - len(done)
    o = ["# Codex art request 7: monster drops, castle rooms, crests and more", "",
         "You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your %d pictures for the Kingdom of Valedorn (request 6) are finished: thank you, do not paint or change them again. This file lists **%d new images** for the same kingdom." % (len(done), todo), "",
         "No monsters, no walking people, no attack effects and nothing that moves (the trader's wagon too): those are made elsewhere.", "",
         "## What to do", "",
         "1. Paint all %d images below, one section after the other, in the same style as your finished ones." % todo,
         "2. After each section, make its preview sheet and push (rule 11). Do not wait for an answer: go on with the next section until everything is done.",
         "3. If a file from the list is already in `codex_assets/batch6/`, keep it and go on with the next one.", "",
         "## Rules (read first)", "",
         "1. Stay on the branch you already have, `codex-assets-batch6`, and first bring the newest `main` into it: `git fetch origin`, `git switch codex-assets-batch6`, `git merge origin/main`. Save everything under `codex_assets/batch6/`, next to your finished pictures.",
         "2. **Do not change anything outside `codex_assets/batch6/`** and no picture that is already in it. No game code.",
         "3. Use exactly the folder and file names below, all lowercase PNG.",
         "4. **Match what is there.** Before painting, open these and work as the same painter:",
         "   - your own finished pictures in `codex_assets/batch6/`: rooms in `interiors/` (above all `room_throne.png`), `furniture/`, `portraits/`, `props/`",
         "   - items: `assets/codex/icons/` (for example `wolf_pelt.png`, `ancient_beast_fang.png`, `iron_ore.png`)",
         "   - things to gather: `herb.png`, `herb_empty.png`, `ore_iron.png` and `ore_iron_empty.png` in `assets/environments/greenfield/props/`",
         "   - crests and badges: `assets/codex/emblems/`; the royal gold tree: `hero_source/kingdom_walls/p_gate.png`",
         "   - how the castle hangs together: `docs/samples/castle_layout.png`; the exact plan of its hallway: `docs/samples/castle_hall_plan.png`",
         "5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.",
         "6. **View:** props and furniture as before: seen from the front and slightly above, standing upright.",
         "7. **Size:** paint props and furniture at **4 times** the in-game size listed, keeping the exact width-to-height ratio. For scale: the hero is about 48 pixels tall in the game. The other sections say their final size.",
         "8. **Everything except rooms and portraits:** transparent background, one object per image, nothing cut off at the edges. Props and furniture stand on the bottom edge. No ground, no grass patch and no shadow under them: the game adds those.",
         "9. **No words, letters, numbers, watermark, frame or border** on any image.",
         "10. **Preview:** `codex_assets/batch6/preview_7_<section>.png`, for example `preview_7_drops.png`: a sheet of all new images of the section. Report any file you could not make.",
         "11. **Put it on GitHub after every section:** commit only `codex_assets/batch6/` and push the branch `codex-assets-batch6` to `origin`. Commit the same way as before (the owner's GitHub account, **Sireee-builds**), with no other author and no \"Co-authored-by\" line. Do not push to `main`, do not merge into `main` and do not open a pull request. When all sections are pushed, tell the owner."]
    notes = {"interiors": "Final size **1792×1152**, except the hallway (not times 4). The four rooms have **exactly the same layout as your `room_throne.png`**: same wall height, same outer wall, same gap for the door in the middle of the bottom edge. Empty rooms: no furniture and no people, except what is part of the wall or floor. The game adds the rest.",
             "portraits": "Final size 1024×1024 (not times 4). Head and shoulders, the face large and in the middle with all headgear inside the picture, a dark, quiet background, like your other portraits.",
             "icons": "Final size **256×256** (not times 4), transparent. One item filling about 85% of the picture, seen slightly from above, turned a little like the items in `assets/codex/icons/`, with a strong clear outline: in the bag it is shown small, so its shape must be easy to recognise. Items that look alike must differ clearly in shape and colour.",
             "menu": "Final size **256×256** (not times 4), transparent, the object in the middle and filling about 90%. **Crests** are all the same shield shape with a dark iron and gold rim, so that they are clearly one set. **Status marks** are shown only about 20 pixels large beside a health bar: one bold simple shape, few colours, thick dark outline, no shield. **City badges** are one set and **guild badges** another: inside a set keep the same size and place, and make every rank clearly richer than the one before."}
    n = 0
    for code, name, folder, things in CODEX:
        left = [(i, t) for i, t in still(things) if not t[0].endswith("*")]
        if not left:
            continue
        n += 1
        o += ["", "## %d. %s, %d image%s: `batch6/%s/`" % (n, name, len(left), "s" * (len(left) > 1), folder), ""]
        if folder in notes:
            o += [notes[folder], "", "| No. | File | Draws |", "|---|---|---|"]
        else:
            o += ["| No. | File | In-game size | Draws |", "|---|---|---|---|"]
        for i, (f, size, _, draws) in left:
            o.append("| " + " | ".join(["%s-%02d" % (code, i + 1), "`%s.png`" % f] + (["%d×%d" % size] if size else []) + [draws]) + " |")
    print("prompt: %d to paint, %d painted" % (todo, len(done)))
    return o


def main():
    foes = {m[0] for l in LANDS for m in l[6]}
    items = {t[0].rstrip("*") for g in CODEX if g[0] == "LO" for t in g[3]}
    assert foes == set(ATTACKS) == set(DROPS), "a monster without attacks or a drop"
    assert set(DROPS.values()) <= items and len(set(DROPS.values())) == len(foes), "a drop that nobody paints"
    names = [(g[2], t[0].rstrip("*")) for g in CODEX for t in g[3]]
    assert len(names) == len(set(names)), "a file is listed twice"
    for name, lines in (("KINGDOM_ART_LIST.md", art_list()), ("CODEX_ASSETS_PROMPT_7.md", codex_prompt())):
        with open(os.path.join(DOCS, name), "w") as f:
            f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
