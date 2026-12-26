# The Kingdom of Valedorn: what still has to be made

Only what is really missing; everything we can use again is listed at the end. Nothing of it is in the game yet. ✓ = painted. Every line has a number, so you can answer like this: "remove RF-05, change IR-M2 to a bear, draw 14 new".

Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.

## How much

| Drawn by | What | How many |
|---|---|---|
| Codex | Props for the five lands | 36 |
| Codex | Pathways and grounds, for the city and the lands | 9 |
| Codex | City buildings | 15 |
| Codex | Street props | 5 |
| Codex | Treasure chests: six kinds, each closed and open | 12 |
| Codex | Rooms you can enter | 13 |
| Codex | Furniture | 21 |
| Codex | Portraits, with the Goblin Lord and the Tax Collector | 15 |
| Codex | Things to gather, each full and taken | 10 |
| Codex | Monster drops and other items | 45 |
| Codex | Crests, status marks and badges | 18 |
| **Codex** | **All together: 112 painted, 87 to go** | **199** |
| PixelLab | Monsters, with 4 mini-bosses and 5 bosses | 34 |
| PixelLab | People who walk and talk | 17 |
| PixelLab | Prisoners in their cells | 2 |
| PixelLab | Guards of the four gates, who walk and fight | 4 |
| PixelLab | Props that move, with the trader's wagon and horse | 9 |
| PixelLab | Attack effects, for all monsters | 41 |
| PixelLab | Map, boss bar and story pictures | 6 |
| **PixelLab** | **All together** | **113** |

## PixelLab credits

### All monsters and bosses

| Land | Normal monsters | Mini-boss | Boss | Credits |
|---|---|---|---|---|
| Royal Fields | 5: 44 | 15 | 26 | 85 |
| Ironridge | 5: 49 | 21 | 26 | 96 |
| Shadowfen | 5: 42 | 15 | 28 | 85 |
| The Scorchlands | 5: 46 | 20 | 28 | 94 |
| The Forgotten Crownlands | 5: 58 | none | 36 | 94 |
| **All 34** | **239** | **71** | **144** | **about 454, at most 570** |

The owner has picked the designs. Every animation of every monster (standing, walking, each attack, dying, a boss's roar and rage) and its price: `docs/KINGDOM_MONSTERS.md`. "At most" leaves room for drawing one in four again.

### Everything PixelLab makes

| What | Credits |
|---|---|
| Monsters and bosses | 454 |
| People who walk and talk | 289 |
| Prisoners in their cells | 16 |
| Guards of the four gates, who walk and fight | 80 |
| Props that move, with the trader's wagon and horse | 40 |
| Attack effects, for all monsters | 82 |
| Map, boss bar and story pictures | 12 |
| **All together** | **about 970, at most 1220** |

You get samples and an exact number before each part. Sound is separate (VARCO credits): about 1,200 for six pieces of music, 200 each (the monster voices are made, see SOUND_PLAN.md).

## The size

About **ten times** Greenfield: each land is about two Greenfields, and the city is as big as one. Walking straight across takes about 4 minutes. Signposts take you between places you have already visited, and each land is its own download, fetched when you first walk there.

## Monsters

| Land | Level | Mini-boss | Boss |
|---|---|---|---|
| Royal Fields | 30–40 | The Toll Master (38) | **Bandit Captain (40)** |
| Ironridge | 40–50 | Ironridge Captain (48) | **Ironhide Troll Chief (50)** |
| Shadowfen | 50–60 | Cursed Guardian (58) | **The Swamp Wraith (60)** |
| The Scorchlands | 60–70 | Flame Demon (68) | **The Flame Tyrant (70)** |
| The Forgotten Crownlands | 70–80 | none, only the boss | **The Forgotten King (80)** |

There are monsters for every level from 30 to 80, with no gap. A land does not grow with you: go in too early and it is hard, come back later and it is easy.

Their strength is measured from your hero's real numbers in the game at those levels:

| Kind | Basic attacks to beat it (skills are much quicker) | One hit takes, of your health |
|---|---|---|
| Quick, weak | about 6 | 7% |
| Normal | about 9 | 9% |
| Slow, strong | about 13 | 12% |
| From afar | about 7 | 11% |
| Mini-boss | about 45 | 15% |
| BOSS | about 160 | 20% |

These numbers are a start and get tuned when you play it.

### Royal Fields, level 30–40

Gold wheat, stone bridges, windmills. Bandits rob the king's harvest. Lies west, on the road from Ashbrook.

**Places in it:** Toll Bridge, Golden Acres, Three Mills, The Burnt Farm, The Bandits' Hold (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| RF-M1 | Field Hound | 30–33 | Quick, weak | 690–770 | 38–43 | Runs in packs |
| RF-M2 | Bandit | 30–35 | Normal | 1,040–1,230 | 49–58 | Sword |
| RF-M3 | Bandit Archer | 33–38 | From afar | 900–1,050 | 67–78 | Keeps its distance |
| RF-M4 | Bandit Brute | 35–40 | Slow, strong | 1,780–2,060 | 78–90 | Big hammer |
| RF-M5 | Cursed Scarecrow | 35–40 | Normal | 1,230–1,420 | 58–67 | Only at night |
| RF-M6 | **The Toll Master** | 38 | Mini-boss | 6,730 | 106 | At the bridge |
| RF-M7 | **Bandit Captain** | 40 | BOSS | 25,290 | 149 | Blade rush, fan of knives, calls his men, fights faster when hurt |

### Ironridge, level 40–50

Grey cliffs, old mines, and snow at the top. Lies east.

**Places in it:** Rocky Pass, The Abandoned Mine, The Orc Camp, Frostpeak, Ironridge Cavern (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| IR-M1 | Rock Beetle | 40–43 | Slow, strong | 2,060–2,220 | 90–97 | Hard shell |
| IR-M2 | Mountain Wolf | 40–45 | Quick, weak | 950–1,080 | 52–59 | Runs in packs |
| IR-M3 | Orc Fighter | 43–48 | Normal | 1,540–1,730 | 73–82 | Axe |
| IR-M4 | Orc Shaman | 45–48 | From afar | 1,260–1,340 | 93–100 | Heals other orcs |
| IR-M5 | Mountain Troll | 45–50 | Slow, strong | 2,330–2,610 | 102–114 | Throws rocks |
| IR-M6 | **Ironridge Captain** | 48 | Mini-boss | 8,640 | 136 | In the orc camp |
| IR-M7 | **Ironhide Troll Chief** | 50 | BOSS | 32,090 | 189 | Heavy smash, rock throw, ground quake, enrage |

### Shadowfen, level 50–60

Green fog, black water, graves and sunken temples. Lies south.

**Places in it:** Poisoned Marsh, The Forgotten Cemetery, The Ruined Temple, Shadow Hideout, Wraith Sanctuary (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| SF-M1 | Swamp Leech | 50–53 | Quick, weak | 1,200–1,280 | 66–70 | Poison bite |
| SF-M2 | Cursed Crow | 50–55 | Quick, weak | 1,200–1,330 | 66–73 | Dives from above |
| SF-M3 | Skeleton Warrior | 53–58 | Normal | 1,920–2,110 | 91–99 | Different from your own skeletons |
| SF-M4 | Undead Knight | 55–60 | Slow, strong | 2,880–3,160 | 125–137 | Shield and sword |
| SF-M5 | Shadow Assassin | 58–60 | From afar | 1,640–1,700 | 122–126 | Vanishes, strikes from behind |
| SF-M6 | **Cursed Guardian** | 58 | Mini-boss | 10,560 | 166 | Before the temple |
| SF-M7 | **The Swamp Wraith** | 60 | BOSS | 38,890 | 229 | Spectral slash, dark blast, raises the dead, teleports, curse field |

### The Scorchlands, level 60–70

Black rock, rivers of lava and burnt fortresses. Lies north.

**Places in it:** Ashen Valley, Fire Caverns, The Ruined Fortress, Demon Battlefield, The Flame Tyrant's Throne (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| AF-M1 | Ember Slime | 60–63 | Quick, weak | 1,460–1,530 | 80–84 | Bursts when it dies |
| AF-M2 | Fire Wolf | 60–65 | Quick, weak | 1,460–1,590 | 80–87 | Leaves fire behind |
| AF-M3 | Ashen Bandit | 63–68 | Normal | 2,300–2,490 | 108–117 | Burning blade |
| AF-M4 | Lava Golem | 65–70 | Slow, strong | 3,440–3,710 | 149–161 | Very tough |
| AF-M5 | Infernal Knight | 68–70 | Slow, strong | 3,600–3,710 | 157–161 | Greatsword |
| AF-M6 | **Flame Demon** | 68 | Mini-boss | 12,470 | 196 | On the battlefield |
| AF-M7 | **The Flame Tyrant** | 70 | BOSS | 45,690 | 269 | Flame burst, lava wave, meteors, calls demons, three stages |

### The Forgotten Crownlands, level 70–80

White ruins, broken statues and purple light. Lies south-east, opened by the story.

**Places in it:** Forgotten Plains, The Ancient Battlefield, The Corrupted Castle, The Abyssal Dungeon, Throne of the Forgotten King (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| FC-M1 | Ancient Guardian | 70–73 | Slow, strong | 3,710–3,880 | 161–168 | Living statue |
| FC-M2 | Corrupted Knight | 70–75 | Normal | 2,570–2,760 | 121–130 | Spear |
| FC-M3 | Abyssal Beast | 73–78 | Slow, strong | 3,880–4,150 | 168–180 | Leaps |
| FC-M4 | Fallen Champion | 75–80 | Normal | 2,760–2,950 | 130–139 | Uses your own tricks: dodges and blocks |
| FC-M5 | Royal Executioner | 78–80 | Slow, strong | 4,150–4,260 | 180–185 | Huge axe |
| FC-M6 | **The Forgotten King** | 80 | BOSS | 52,490 | 309 | Royal execution, shockwave, calls shadows, King's Judgment, three stages |

## Painted by Codex: 199

What the pictures still to paint show is in `docs/CODEX_ASSETS_PROMPT_7.md`. ✓ = painted; they are on the branch `codex-assets-batch6`. A number that is missing moves in the game, so PixelLab makes it.

### Props for Royal Fields: 4

| No. | What |
|---|---|
| RF-01 | Stone bridge ✓ |
| RF-02 | Watermill ✓ |
| RF-03 | Big red barn ✓ |
| RF-04 | Toll gate ✓ |

### Props for Ironridge: 12

| No. | What |
|---|---|
| IR-01 | Cliff wall, straight ✓ |
| IR-02 | Cliff wall, corner ✓ |
| IR-03 | Cliff stairs ✓ |
| IR-04 | Snowy pine ✓ |
| IR-05 | Snowy rocks ✓ |
| IR-06 | Mine entrance ✓ |
| IR-07 | Mine rails, straight ✓ |
| IR-08 | Mine rails, bend ✓ |
| IR-09 | Mine cart ✓ |
| IR-10 | Crystals ✓ |
| IR-11 | Stalagmites ✓ |
| IR-12 | Orc totem ✓ |

### Props for Shadowfen: 7

| No. | What |
|---|---|
| SF-01 | Giant swamp tree ✓ |
| SF-02 | Cemetery gate ✓ |
| SF-03 | Iron fence ✓ |
| SF-04 | Stone crypt ✓ |
| SF-05 | Sunken temple ✓ |
| SF-06 | Hooded statue ✓ |
| SF-08 | Witch's hut ✓ |

### Props for The Scorchlands: 5

| No. | What |
|---|---|
| AF-01 | Black rock spire ✓ |
| AF-03 | Broken catapult ✓ |
| AF-04 | Giant ribcage ✓ |
| AF-05 | Heap of old weapons ✓ |
| AF-06 | The Flame Tyrant's throne ✓ |

### Props for Forgotten Crownlands: 8

| No. | What |
|---|---|
| FC-01 | Broken statue of a king ✓ |
| FC-02 | Marble stairs ✓ |
| FC-03 | Giant stone hand ✓ |
| FC-04 | Corrupted castle ✓ |
| FC-05 | Dungeon door ✓ |
| FC-06 | Stone coffin ✓ |
| FC-07 | Rune circle ✓ |
| FC-08 | The Forgotten King's throne ✓ |

### Pathways and grounds: 9

| No. | What |
|---|---|
| GR-01 | City pathway ✓ |
| GR-02 | Castle tiles ✓ |
| GR-03 | Mountain stone ✓ |
| GR-04 | Snow ✓ |
| GR-05 | Cave floor ✓ |
| GR-06 | Swamp mud ✓ |
| GR-07 | Volcanic rock ✓ |
| GR-08 | Lava ✓ |
| GR-09 | White marble floor ✓ |

### City buildings: 15

| No. | What |
|---|---|
| CB-01 | The royal castle, front ✓ |
| CB-02 | Castle side wing ✓ |
| CB-03 | Tall town house, blue roof ✓ |
| CB-04 | Tall town house, red roof ✓ |
| CB-05 | Noble's mansion ✓ |
| CB-06 | Robe maker ✓ |
| CB-07 | Jeweller ✓ |
| CB-08 | Potion shop ✓ |
| CB-09 | Spellbook shop ✓ |
| CB-10 | Adventurers Guild ✓ |
| CB-11 | Tavern ✓ |
| CB-12 | The Great Forge ✓ |
| CB-13 | House, red roof ✓ |
| CB-14 | House, straw roof ✓ |
| CB-15 | Small house ✓ |

### Street props: 5

| No. | What |
|---|---|
| CS-02 | Statue of the king ✓ |
| CS-04 | Trimmed hedge ✓ |
| CS-05 | Castle steps ✓ |
| CS-06 | Market stall 1 ✓ |
| CS-07 | Market stall 2 ✓ |

### Treasure chests, one kind for each region: 12

| No. | What |
|---|---|
| CH-01 | Royal Fields: chest, closed ✓ |
| CH-02 | Royal Fields: chest, open ✓ |
| CH-03 | Ironridge: chest, closed ✓ |
| CH-04 | Ironridge: chest, open ✓ |
| CH-05 | Shadowfen: chest, closed ✓ |
| CH-06 | Shadowfen: chest, open ✓ |
| CH-07 | The Scorchlands: chest, closed ✓ |
| CH-08 | The Scorchlands: chest, open ✓ |
| CH-09 | Forgotten Crownlands: chest, closed ✓ |
| CH-10 | Forgotten Crownlands: chest, open ✓ |
| CH-11 | Valedorn, the city: chest, closed ✓ |
| CH-12 | Valedorn, the city: chest, open ✓ |

### Rooms you can enter: 13

| No. | What |
|---|---|
| RM-01 | Throne room ✓ |
| RM-02 | Royal dining hall ✓ |
| RM-03 | Long gallery ✓ |
| RM-04 | Royal bedroom ✓ |
| RM-05 | Prison cells ✓ |
| RM-06 | Tavern, inside ✓ |
| RM-07 | Guild hall, inside ✓ |
| RM-08 | Spellbook shop, inside ✓ |
| RM-09 | Castle hallway |
| RM-10 | Castle: war room |
| RM-11 | Castle: guards' room |
| RM-12 | Castle: royal chapel |
| RM-13 | Castle: treasury |

### Furniture: 21

| No. | What |
|---|---|
| FU-01 | The king's throne ✓ |
| FU-02 | Royal dining table, laid ✓ |
| FU-03 | Painting of the king ✓ |
| FU-04 | Painting turned to the wall ✓ |
| FU-05 | Painting of the queen and child ✓ |
| FU-06 | Prison bars and door ✓ |
| FU-07 | Prison bed ✓ |
| FU-08 | Robe on a stand ✓ |
| FU-09 | Rolls of cloth ✓ |
| FU-10 | Jewel case ✓ |
| FU-11 | Potion maker's table ✓ |
| FU-12 | Spellbook on a stand ✓ |
| FU-13 | Tavern bar ✓ |
| FU-14 | Royal bed ✓ |
| FU-15 | Royal wall banner ✓ |
| FU-16 | War table |
| FU-17 | Guards' bunk bed |
| FU-18 | Chapel altar |
| FU-19 | Chapel bench |
| FU-20 | Heap of gold |
| FU-21 | Crown on a stand |

### Portraits: 15

| No. | What |
|---|---|
| PO-01 | Goblin Lord (Greenfield) ✓ |
| PO-02 | Tax Collector (Greenfield) ✓ |
| PO-03 | The King ✓ |
| PO-04 | Royal Advisor ✓ |
| PO-05 | Captain of the Guard ✓ |
| PO-06 | Guild Master ✓ |
| PO-07 | Robe maker ✓ |
| PO-08 | Jeweller ✓ |
| PO-09 | Potion seller ✓ |
| PO-10 | Spellbook keeper ✓ |
| PO-11 | Master smith ✓ |
| PO-12 | Tavern keeper ✓ |
| PO-13 | Travelling trader |
| PO-14 | Prisoner 1: the old knight |
| PO-15 | Prisoner 2: the young thief |

### Things to gather, each full and taken: 10

| No. | What |
|---|---|
| GA-01 | Swamp flower |
| GA-02 | Swamp flower, taken |
| GA-03 | Ash root |
| GA-04 | Ash root, taken |
| GA-05 | Mythril ore |
| GA-06 | Mythril ore, taken |
| GA-07 | Crystal to mine |
| GA-08 | Crystal to mine, taken |
| GA-09 | Ancient relic pile |
| GA-10 | Ancient relic pile, taken |

### Monster drops and other items: 45

| No. | What |
|---|---|
| LO-01 | Hound fang |
| LO-02 | Bandit's coin purse |
| LO-03 | Bandit's arrowheads |
| LO-04 | Broken hammer head |
| LO-05 | Cursed straw |
| LO-06 | Stolen royal seal |
| LO-07 | Bandit Captain's blade |
| LO-08 | Beetle shell |
| LO-09 | Thick pelt |
| LO-10 | Orc tooth |
| LO-11 | Shaman's charm |
| LO-12 | Troll hide |
| LO-13 | Captain's emblem |
| LO-14 | Troll Chief's tusk |
| LO-15 | Leech extract |
| LO-16 | Dark feather |
| LO-17 | Bone fragment |
| LO-18 | Rusted armour piece |
| LO-19 | Shadow essence |
| LO-20 | Ancient seal |
| LO-21 | Wraith essence |
| LO-22 | Ember core |
| LO-23 | Flame pelt |
| LO-24 | Ashen mask |
| LO-25 | Lava stone |
| LO-26 | Infernal plate |
| LO-27 | Demon core |
| LO-28 | Flame Tyrant's core |
| LO-29 | Ancient shard |
| LO-30 | Corrupted steel |
| LO-31 | Abyssal hide |
| LO-32 | Champion's relic |
| LO-33 | Executioner's seal |
| LO-34 | Forgotten King's fragment |
| LO-35 | Mythril ore |
| LO-36 | Mountain herb |
| LO-37 | Swamp flower |
| LO-38 | Ash root |
| LO-39 | Dark crystal |
| LO-40 | Flame crystal |
| LO-41 | Antidote |
| LO-42 | Royal letter |
| LO-43 | Prison key |
| LO-44 | Guild badge |
| LO-45 | The queen's portrait |

### Crests, status marks and badges: 18

| No. | What |
|---|---|
| UI-01 | Land crest: Royal Fields |
| UI-02 | Land crest: Ironridge |
| UI-03 | Land crest: Shadowfen |
| UI-04 | Land crest: The Scorchlands |
| UI-05 | Land crest: Forgotten Crownlands |
| UI-06 | City crest: Valedorn |
| UI-07 | Status mark: poisoned |
| UI-08 | Status mark: cursed |
| UI-09 | Status mark: burning |
| UI-10 | City badge 1: Stranger |
| UI-11 | City badge 2: Known |
| UI-12 | City badge 3: Trusted |
| UI-13 | City badge 4: Friend of the Crown |
| UI-14 | City badge 5: Hero of Valedorn |
| UI-15 | Guild badge 1: Iron |
| UI-16 | Guild badge 2: Bronze |
| UI-17 | Guild badge 3: Silver |
| UI-18 | Guild badge 4: Gold |

## Made with PixelLab, besides the monsters

### Props that move: 9

| No. | What | How it moves |
|---|---|---|
| MV-01 | Demon portal | the red fire turns inside the ring. **Drawn** ✓ |
| MV-02 | Fire cauldron | a horned black rock bowl with chains, for the Scorchlands; the red fire burns. **Drawn** ✓ |
| MV-03 | Brazier | an iron fire bowl; the flames burn. Coloured green, red or purple by the game. **Drawn** ✓ |
| MV-04 | Fountain | the market's fountain; the water runs and splashes. **Drawn** ✓ |
| MV-05 | Royal banner on a pole | dark red with the gold tree; waves in the wind. **Drawn** ✓ |
| MV-06 | Bandits' banner | torn black cloth with two daggers; waves in the wind. **Drawn** ✓ |
| MV-07 | Orc war banner | torn dark red cloth with a tusked skull; waves in the wind. **Drawn** ✓ |
| MV-08 | The trader's wagon | a covered wagon from the side, full of goods: rolls with turning wheels and swinging pots and lantern, stands, and its side folds up into a shop. **Drawn** ✓ |
| MV-09 | The trader's horse | a strong brown draught horse in harness, from the side: pulls the wagon at a walk, and stands breathing and shaking its head. **Drawn** ✓ |

All nine are drawn and move; their frames are in `hero_source/kingdom_moving/`, a moving preview is `docs/samples/kingdom_props.gif`.

The game moves these by itself, for no credits: the lava, the watermill's wheel, the forge's fire and smoke, and everything that glows (crystals, rune circle, thrones, windows).

### People who walk and talk: 17, 2 prisoners and 4 gate guards

Each is drawn like the villagers in Ashbrook: standing and breathing, walking in every direction, and one habit of their own. In the game they get the same behaviour too: a round of places to go, their own house, they stop and talk with each other, shop, go indoors and go home at night. The plan for their days is in `docs/KINGDOM_PLAN.md`.

| No. | Who | Own habit |
|---|---|---|
| PE-01 | The King | straightens his cloak and looks over his people |
| PE-02 | Royal Advisor | reads a small scroll |
| PE-03 | Captain of the Guard | rests a hand on the sword and looks around |
| PE-04 | Guild Master | crosses arms and nods |
| PE-05 | Robe maker | measures with a tape |
| PE-06 | Jeweller | looks at a ring through a magnifying glass |
| PE-07 | Potion seller | shakes a bottle |
| PE-08 | Spellbook keeper | opens the book and feels along a page |
| PE-09 | Master smith | wipes the forehead, hammer in hand |
| PE-10 | Tavern keeper | holds her belly and laughs |
| PE-11 | Noble man | takes off his hat and bows |
| PE-12 | Noble woman | opens a fan |
| PE-13 | City man | eats an apple |
| PE-14 | City woman | sorts a shopping basket |
| PE-15 | Old city man | leans on a stick and coughs |
| PE-16 | Market woman | calls out and waves |
| PE-17 | Travelling trader | polishes a small lamp and holds it up |
| PE-18 | Prisoner 1: the old knight | sits, stands up when you come, holds the bars and talks |
| PE-19 | Prisoner 2: the young thief | leans on the wall, plays with a bent hairpin, picks a lock |
| PE-20 | Guard of the west gate | spear and round shield, kettle hat, wheat gold and green. **Drawn** ✓ |
| PE-21 | Guard of the north gate | tower shield and axe, soot-black plate with glowing edges. **Drawn** ✓ |
| PE-22 | Guard of the east gate | two-handed axe, wolf fur, long braided beard. **Drawn** ✓ |
| PE-23 | Guard of the south gate | crossbow, green hood and lantern. **Drawn** ✓ |

The two prisoners stay in their cells, so they are drawn from the front only and do not walk.

**All 23 are drawn and move.** Their sheets, ready for the game, are in `hero_source/kingdom_people/sheets/` (`sheets.json` says where each movement starts); moving previews are `docs/samples/kingdom_people_moving.gif` and `docs/samples/kingdom_guards_moving.gif`.

The castle guards, the trader's two bodyguards and the city watch use the royal soldiers we already have (standing, walking, fighting), so they cost nothing.

### Every monster's attacks and drop

Each attack has its effect in the list below. The monsters' own movements for them (swing, bite, throw, cast) are drawn with the monster. Where one effect serves several monsters, the game changes its colour and size: green in Shadowfen, fire in the Scorchlands, purple in the Crownlands.

| No. | Monster | Attacks → effect | Drops |
|---|---|---|---|
| RF-M1 | Field Hound | Bite → *Bite snap*; Leap → *Charge dust* | Hound fang |
| RF-M2 | Bandit | Sword cut → *Blade slash*; Dagger stab → *Blade slash* | Bandit's coin purse |
| RF-M3 | Bandit Archer | Draws the bow and shoots → *Arrow in flight* | Bandit's arrowheads |
| RF-M4 | Bandit Brute | Hammer from above → *Heavy blow, dust and stones*; Wide hammer swing → *Heavy weapon sweep* | Broken hammer head |
| RF-M5 | Cursed Scarecrow | Cuts with both sickles → *Blade slash*; Bursts into cursed straw when it dies → *Cursed straw burst* | Cursed straw |
| RF-M6 | The Toll Master | Wide mace swing → *Heavy weapon sweep*; Smashes the ground → *Heavy blow, dust and stones*; Shouts for his men → *War cry* | Stolen royal seal |
| RF-M7 | Bandit Captain | Double blade cut → *Blade slash*; Blade rush → *Blade rush*; Fan of knives → *Thrown knife*; Calls his men → *War cry*; New stage: rage → *Rage glow* | Bandit Captain's blade |
| IR-M1 | Rock Beetle | Horn charge → *Charge dust*; Tosses you with the horn → *Heavy blow, dust and stones* | Beetle shell |
| IR-M2 | Mountain Wolf | Bite → *Bite snap*; Leap → *Charge dust* | Thick pelt |
| IR-M3 | Orc Fighter | Axe cut → *Blade slash*; Shield blow → *Heavy blow, dust and stones* | Orc tooth |
| IR-M4 | Orc Shaman | Green bolt → *Shaman's bolt*; Heals other orcs → *Orc healing magic* | Shaman's charm |
| IR-M5 | Mountain Troll | Club blow → *Heavy blow, dust and stones*; Throws a rock → *Thrown rock* | Troll hide |
| IR-M6 | Ironridge Captain | Axe from above → *Heavy blow, dust and stones*; Spins with the axe → *Heavy weapon sweep*; Charge → *Charge dust*; Battle roar → *War cry* | Captain's emblem |
| IR-M7 | Ironhide Troll Chief | Heavy smash → *Heavy blow, dust and stones*; Wide swing → *Heavy weapon sweep*; Rock throw → *Thrown rock*; Ground quake → *Troll ground quake*; New stage: rage → *Rage glow* | Troll Chief's tusk |
| SF-M1 | Swamp Leech | Poison bite → *Bite snap*; Spits poison → *Poison splash* | Leech extract |
| SF-M2 | Cursed Crow | Dives from above → *Diving feathers* | Dark feather |
| SF-M3 | Skeleton Warrior | Sword cut → *Blade slash*; Blocks with the shield → *Blocked blow spark* | Bone fragment |
| SF-M4 | Undead Knight | Sword cut → *Blade slash*; Shield blow → *Heavy blow, dust and stones* | Rusted armour piece |
| SF-M5 | Shadow Assassin | Vanishes and comes back → *Smoke puff*; Strikes from behind → *Shadow cut* | Shadow essence |
| SF-M6 | Cursed Guardian | Cuts with both swords → *Blade slash*; Cursed seal → *Cursed seal burst*; Poison breath → *Poison cloud* | Ancient seal |
| SF-M7 | The Swamp Wraith | Scythe slash → *Wraith slash*; Dark blast → *Dark blast*; Raises the dead → *Dead hands rising*; Teleports → *Smoke puff*; Curse field → *Curse field*; New stage: rage → *Rage glow* | Wraith essence |
| AF-M1 | Ember Slime | Jumps at you → *Heavy blow, dust and stones*; Bursts when it dies → *Ember burst* | Ember core |
| AF-M2 | Fire Wolf | Burning bite → *Bite snap*; Leap → *Charge dust*; Leaves fire behind while it runs → *Fire trail* | Flame pelt |
| AF-M3 | Ashen Bandit | Burning cut → *Burning slash*; Burning thrust → *Spear thrust* | Ashen mask |
| AF-M4 | Lava Golem | Lava fist → *Lava splash*; Both fists on the ground → *Heavy blow, dust and stones* | Lava stone |
| AF-M5 | Infernal Knight | Greatsword swing → *Burning slash*; Sword into the ground, fire runs out → *Fire trail* | Infernal plate |
| AF-M6 | Flame Demon | Trident thrust → *Spear thrust*; Wing beat of fire → *Fire wing wave*; Breathes flames → *Flame burst* | Demon core |
| AF-M7 | The Flame Tyrant | Burning sword → *Burning slash*; Flame burst → *Flame burst*; Lava wave → *Lava wave*; Calls meteors → *Falling meteor*; Calls demons → *Demon portal opening*; New stage: rage → *Rage glow* | Flame Tyrant's core |
| FC-M1 | Ancient Guardian | Halberd blow → *Heavy blow, dust and stones*; Violet stone fist → *Purple shockwave* | Ancient shard |
| FC-M2 | Corrupted Knight | Spear thrust → *Spear thrust*; Shield blow → *Heavy blow, dust and stones* | Corrupted steel |
| FC-M3 | Abyssal Beast | Claw swipe → *Claw marks*; Leaps and lands → *Purple shockwave* | Abyssal hide |
| FC-M4 | Fallen Champion | Fast sword cuts → *Blade slash*; Blocks → *Blocked blow spark*; Dodges → *Smoke puff* | Champion's relic |
| FC-M5 | Royal Executioner | Axe from above → *Heavy blow, dust and stones*; Axe wave → *Execution axe wave* | Executioner's seal |
| FC-M6 | The Forgotten King | Fast sword cuts → *Blade slash*; Royal execution → *Execution axe wave*; Shockwave → *Purple shockwave*; Calls shadows → *Shadow rising*; King's Judgment → *King's Judgment light*; New stage: rage → *Rage glow* | Forgotten King's fragment |

### Attack effects: 41

| No. | Effect | Used by |
|---|---|---|
| FX-01 | Bite snap | Field Hound, Mountain Wolf, Swamp Leech, Fire Wolf |
| FX-02 | Charge dust | Field Hound, Rock Beetle, Mountain Wolf, Ironridge Captain, Fire Wolf |
| FX-03 | Blade slash | Bandit, Cursed Scarecrow, Bandit Captain, Orc Fighter, Skeleton Warrior, Undead Knight, Cursed Guardian, Fallen Champion, The Forgotten King |
| FX-04 | Arrow in flight | Bandit Archer |
| FX-05 | Heavy blow, dust and stones | Bandit Brute, The Toll Master, Rock Beetle, Orc Fighter, Mountain Troll, Ironridge Captain, Ironhide Troll Chief, Undead Knight, Ember Slime, Lava Golem, Ancient Guardian, Corrupted Knight, Royal Executioner |
| FX-06 | Heavy weapon sweep | Bandit Brute, The Toll Master, Ironridge Captain, Ironhide Troll Chief |
| FX-07 | Cursed straw burst | Cursed Scarecrow |
| FX-08 | War cry | The Toll Master, Bandit Captain, Ironridge Captain |
| FX-09 | Blade rush | Bandit Captain |
| FX-10 | Thrown knife | Bandit Captain |
| FX-11 | Rage glow | Bandit Captain, Ironhide Troll Chief, The Swamp Wraith, The Flame Tyrant, The Forgotten King |
| FX-12 | Shaman's bolt | Orc Shaman |
| FX-13 | Orc healing magic | Orc Shaman |
| FX-14 | Thrown rock | Mountain Troll, Ironhide Troll Chief |
| FX-15 | Troll ground quake | Ironhide Troll Chief |
| FX-16 | Poison splash | Swamp Leech |
| FX-17 | Diving feathers | Cursed Crow |
| FX-18 | Blocked blow spark | Skeleton Warrior, Fallen Champion |
| FX-19 | Smoke puff | Shadow Assassin, The Swamp Wraith, Fallen Champion |
| FX-20 | Shadow cut | Shadow Assassin |
| FX-21 | Cursed seal burst | Cursed Guardian |
| FX-22 | Poison cloud | Cursed Guardian |
| FX-23 | Wraith slash | The Swamp Wraith |
| FX-24 | Dark blast | The Swamp Wraith |
| FX-25 | Dead hands rising | The Swamp Wraith |
| FX-26 | Curse field | The Swamp Wraith |
| FX-27 | Ember burst | Ember Slime |
| FX-28 | Fire trail | Fire Wolf, Infernal Knight |
| FX-29 | Burning slash | Ashen Bandit, Infernal Knight, The Flame Tyrant |
| FX-30 | Spear thrust | Ashen Bandit, Flame Demon, Corrupted Knight |
| FX-31 | Lava splash | Lava Golem |
| FX-32 | Fire wing wave | Flame Demon |
| FX-33 | Flame burst | Flame Demon, The Flame Tyrant |
| FX-34 | Lava wave | The Flame Tyrant |
| FX-35 | Falling meteor | The Flame Tyrant |
| FX-36 | Demon portal opening | The Flame Tyrant |
| FX-37 | Purple shockwave | Ancient Guardian, Abyssal Beast, The Forgotten King |
| FX-38 | Claw marks | Abyssal Beast |
| FX-39 | Execution axe wave | Royal Executioner, The Forgotten King |
| FX-40 | Shadow rising | The Forgotten King |
| FX-41 | King's Judgment light | The Forgotten King |

### Map, boss bar and story pictures: 6

| No. | What |
|---|---|
| UI-P-01 | Kingdom map picture |
| UI-P-02 | Boss health bar frame |
| UI-P-03 | Loading picture: the city |
| UI-P-04 | Ending picture: wear the crown |
| UI-P-05 | Ending picture: share the crown |
| UI-P-06 | Ending picture: break the crown |

## Used again, so not drawn: 172

The same picture can serve in more than one land; then it is counted in each. A number that is missing gets a new design instead. Pictures of all of it, in the colours it gets there: `docs/samples/kingdom_reuse_lands_1.png`, `_lands_2.png`, `_city.png` and `_furniture.png` (drawn by `tools/kingdom_reuse.py`).

### Royal Fields: 37

| No. | Used as | Picture we have |
|---|---|---|
| 1 | Windmill | `windmill` |
| 2 | Farmhouse | `farmhouse` |
| 3 | Farm cottage | `cottage` |
| 4 | Haystack | `haystack` |
| 5 | Scarecrow | `scarecrow` |
| 6 | Wheat | `wheat_clump` |
| 7 | Sunflowers | `sunflowers` |
| 8 | Beehives | `beehives` |
| 9 | Harvest cart | `cart` |
| 10 | Fence | `fence_h` |
| 11 | Fence, side | `fence_v` |
| 12 | Cabbages | `crop_cabbage` |
| 13 | Turnips | `crop_turnip` |
| 14 | Oak | `oak_0` |
| 15 | Crooked oak | `oak_1` |
| 16 | Pale oak | `oak_2` |
| 17 | Golden oak | `oak_olive` |
| 18 | Red oak | `autumn_oak` |
| 19 | Great oak | `great_oak` |
| 20 | Bush | `bush` |
| 21 | Berry bush | `bush_berry` |
| 22 | Log pile | `log_pile` |
| 23 | Signpost | `signpost` |
| 24 | Milestone | `milestone` |
| 25 | Roadside shrine | `shrine` |
| 26 | Burnt farm, house 1 | `hut_ruin_0` |
| 27 | Burnt farm, house 2 | `hut_ruin_1` |
| 28 | Bandits' hold: gate | `wall_gate` |
| 29 | Bandits' hold: wall | `wall_h` |
| 30 | Bandits' hold: side wall | `wall_v` |
| 31 | Bandits' hold: tower | `wall_tower` |
| 32 | Bandit tent 1 | `tent_0` |
| 33 | Bandit tent 2 | `tent_1` |
| 34 | Bandit lookout | `hunter_shelter` |
| 35 | Campfire | `campfire` |
| 36 | Cooking pot | `cook_pot` |
| 37 | Stolen goods | `camp_loot` |

### Ironridge: 27

| No. | Used as | Picture we have |
|---|---|---|
| 38 | Mountain crag | `cliff_rock` |
| 39 | Boulders | `boulders` |
| 40 | Rock | `rock` |
| 41 | Green pine | `pine_0` |
| 42 | Bare pine | `pine_1` |
| 43 | Blue pine | `pine_2` |
| 44 | Cave | `cave` |
| 45 | Wolf den | `den` |
| 46 | Fallen log | `fallen_log` |
| 47 | Stump | `stump` |
| 48 | Broken wagon | `broken_wagon` |
| 49 | Crate | `crate` |
| 50 | Barrel | `barrel` |
| 51 | Orc camp: gate | `camp_gate` |
| 52 | Orc camp: great hut | `camp_great_hut` |
| 53 | Orc camp: hut 1 | `camp_hut_a` |
| 54 | Orc camp: hut 2 | `camp_hut_b` |
| 55 | Orc camp: wall 1 | `camp_wall_h` |
| 56 | Orc camp: wall 2 | `camp_wall_h2` |
| 57 | Orc camp: side wall | `camp_wall_v` |
| 58 | Orc camp: watchtower | `camp_watch` |
| 59 | Orc camp: cage | `camp_cage` |
| 60 | Orc camp: war drum | `camp_drum` |
| 61 | Orc camp: skulls | `camp_skulls` |
| 63 | Orc camp: spikes | `spikes` |
| 64 | Orc camp: weapons | `goblin_rack` |
| 66 | Troll Chief's throne | `camp_throne` |

### Shadowfen: 16

| No. | Used as | Picture we have |
|---|---|---|
| 67 | Willow | `willow` |
| 68 | Dead tree | `dead_tree` |
| 69 | Reeds | `reeds` |
| 70 | Lily pad | `lily_pad` |
| 71 | Lily flower | `lily_flower` |
| 72 | Giant mushrooms | `giant_mushrooms` |
| 73 | Mushrooms | `mushrooms` |
| 74 | Ferns | `ferns` |
| 75 | Thorns | `thorns` |
| 76 | Rotten log | `giant_log` |
| 77 | Graves | `graves` |
| 79 | Wooden walkway | `dock` |
| 80 | Wraith's altar | `altar` |
| 81 | Temple arch | `ruin_arch` |
| 82 | Temple column | `pillar` |
| 83 | Shore rocks | `shore_rocks` |

### The Scorchlands: 9

| No. | Used as | Picture we have |
|---|---|---|
| 84 | Burnt tree | `dead_tree` |
| 85 | Black boulders | `boulders` |
| 86 | Black rock | `rock` |
| 87 | Fire cavern | `cave` |
| 88 | Bones | `bones` |
| 89 | Fortress tower | `ruin_tower` |
| 90 | Fortress wall | `ruin_wall` |
| 91 | Fortress gate | `ruin_arch` |
| 92 | Burnt thorns | `thorns` |

### Forgotten Crownlands: 11

| No. | Used as | Picture we have |
|---|---|---|
| 93 | White column | `pillar` |
| 94 | Broken column | `pillar_short` |
| 95 | Standing stone | `standing_stone` |
| 96 | White arch | `ruin_arch` |
| 97 | White ruined wall | `ruin_wall` |
| 98 | White ruined tower | `ruin_tower` |
| 99 | Crown altar | `altar` |
| 100 | Pale dead tree | `dead_tree` |
| 101 | Old bones | `bones` |
| 102 | Soldiers' graves | `graves` |
| 103 | Battlefield wagon | `broken_wagon` |

### The city: 20

| No. | Used as | Picture we have |
|---|---|---|
| 104 | City gate | `p_gate` |
| 105 | City wall | `p_wallall` |
| 106 | City wall, side | `p_side` |
| 107 | City tower | `p_tower` |
| 112 | The church | `hall` |
| 115 | Street lamp | `lamp` |
| 116 | Well | `well` |
| 117 | Bench | `bench` |
| 118 | Flower box | `flower_box` |
| 119 | Notice board | `notice_board` |
| 120 | Signpost | `signpost` |
| 121 | Barrel | `barrel` |
| 122 | Crate | `crate` |
| 123 | Anvil | `anvil` |
| 124 | Furnace | `furnace` |
| 125 | Flowers 1 | `blooms_0` |
| 126 | Flowers 2 | `blooms_1` |
| 127 | Flowers 3 | `blooms_2` |
| 128 | Flowers 4 | `blooms_3` |
| 129 | Foxgloves | `foxgloves` |

### People in the city: 3

| No. | Used as | Picture we have |
|---|---|---|
| 131 | Royal swordsman | `sword` |
| 132 | Royal guard | `guard` |
| 133 | Royal rider | `rider` |

### Rooms: 8

| No. | Used as | Picture we have |
|---|---|---|
| 137 | The great forge | `room_forge` |
| 138 | Robe maker, jeweller, potions | `room_shop` |
| 139 | House 1 | `room_home` |
| 140 | House 2 | `room_farmhouse` |
| 141 | House 3 | `room_house_stone` |
| 142 | Tavern bedroom | `room_house_tile` |
| 143 | Church | `room_hall` |
| 144 | Hunter's house | `room_lodge` |

### Furniture: 28

| No. | Used as | Picture we have |
|---|---|---|
| 145 | Bed | `bed` |
| 146 | Double bed | `bed_double` |
| 147 | Royal chair | `elder_chair` |
| 148 | Chair | `chair` |
| 149 | Stool | `stool` |
| 150 | Table | `table` |
| 151 | Long table | `long_table` |
| 152 | Map table | `map_table` |
| 153 | Bookshelf | `bookshelf` |
| 154 | Shop shelf | `shop_shelf` |
| 155 | Shop counter | `shop_counter` |
| 156 | Cupboard | `cupboard` |
| 157 | Wardrobe | `wardrobe` |
| 158 | Fireplace | `hearth` |
| 159 | Big pot | `cooking_pot` |
| 160 | Bucket | `bucket` |
| 161 | Water tub | `quench_tub` |
| 162 | Sacks | `sacks` |
| 163 | Workbench | `workbench` |
| 164 | Weapon rack | `weapon_rack` |
| 165 | Suit of armour | `armor_stand` |
| 166 | Loom | `loom` |
| 167 | Candle | `candle_stand` |
| 168 | Plant | `plant_pot` |
| 169 | Red rug | `rug_red` |
| 170 | Green rug | `rug_green` |
| 171 | Bear rug | `pelt_rug` |
| 172 | Antlers | `trophy_antlers` |

### Grounds: 13

| No. | Used as | Picture we have |
|---|---|---|
| 174 | Old streets | `cobble` |
| 175 | Country roads | `dirt_road` |
| 176 | Wheat fields | `wheat_field` |
| 177 | Ploughed fields | `farm_soil` |
| 178 | Fields' grass | `grass_meadow` |
| 179 | Mountain forest floor | `grass_forest` |
| 180 | Swamp grass | `grass_grove` |
| 181 | Temple and dungeon floor | `flagstone_ruin` |
| 182 | Orc camp | `camp_dirt` |
| 183 | Mountain paths | `rocky_ground` |
| 184 | River bank | `sand_shore` |
| 185 | Deep water | `water_deep` |
| 186 | Shallow water | `water_shallow` |

All 96 pieces of gear we have, all skills and all outfits are done as well.
