# The Kingdom of Valedorn: everything still to be made

Nothing here is drawn or in the game yet, and no credits are spent. Every line has a number, so you can answer like this: "remove RF-05, change IR-M2 to a bear, add a circus to the city".

Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.

## The size

| | Greenfield now | Old kingdom plan | **New kingdom** |
|---|---|---|---|
| Size | 1 | about 2 | **about 10** |
| Each land | – | about a third of Greenfield | **about 2 Greenfields** |
| The city | – | about a third of Greenfield | **1 Greenfield** |
| Walking straight across | 1 min 20 s | about 2 min | **about 4 min** |

Signposts take you between places you have already visited. Each land is its own download, fetched when you first walk there, so the game does not start any slower.

## Levels

| Land | Level | Mini-boss | Boss |
|---|---|---|---|
| Royal Fields | 30–34 | The Toll Master (33) | **Bandit Captain (34)** |
| Ironridge | 34–38 | Ironridge Captain (37) | **Ironhide Troll Chief (38)** |
| Shadowfen | 38–42 | Cursed Guardian (41) | **The Swamp Wraith (42)** |
| Ashenfall | 42–46 | Flame Demon (45) | **The Flame Tyrant (46)** |
| The Forgotten Crownlands | 46–50 | Forgotten Sentinel (49) | **The Forgotten King (50)** |

There are monsters for every level from 30 to 50, with no gap. A land does not grow with you: go in too early and it is hard, come back later and it is easy.

**How strong they are.** Measured from your hero's real numbers in the game at levels 30 to 50, in gear of that level:

| Kind | Basic attacks to beat it (skills are much quicker) | One hit takes, of your health |
|---|---|---|
| Quick, weak | about 6 | 7% |
| Normal | about 9 | 9% |
| Slow, strong | about 13 | 12% |
| From afar | about 7 | 11% |
| Mini-boss | about 45 | 15% |
| BOSS | about 160 | 20% |

The rule Greenfield uses cannot simply go on: at level 40 its Goblin Warrior would take about 13 basic attacks to beat (8 at level 8) and one hit would take only 3% of your health (11% at level 8). That is slow and harmless. The numbers below fix that. They are a start and get tuned when you play it.

## How much there is, and who draws it

**Codex** paints everything that stands still, as it did for Greenfield's houses, rooms, grounds and portraits. **PixelLab** draws what moves: monsters, people walking about and attack effects.

| Where | What | Drawn by | PixelLab credits, roughly |
|---|---|---|---|
| Royal Fields | 7 monsters | PixelLab | 88 |
| Royal Fields | 23 grounds and props | Codex | 0 |
| Ironridge | 7 monsters | PixelLab | 88 |
| Ironridge | 29 grounds and props | Codex | 0 |
| Shadowfen | 7 monsters | PixelLab | 88 |
| Shadowfen | 27 grounds and props | Codex | 0 |
| Ashenfall | 7 monsters | PixelLab | 88 |
| Ashenfall | 27 grounds and props | Codex | 0 |
| The Forgotten Crownlands | 7 monsters | PixelLab | 88 |
| The Forgotten Crownlands | 29 grounds and props | Codex | 0 |
| City | 43: city, outside | Codex | 0 |
| City | 17: rooms you can enter | Codex | 0 |
| City | 39: furniture | Codex | 0 |
| City | 20 people | PixelLab | 340 |
| City | 12 portraits | Codex | 0 |
| Everywhere | 9: things to gather and open | Codex | 0 |
| Everywhere | 40: item pictures (loot, materials, quest items) | Codex | 0 |
| Everywhere | 20: attack effects of monsters and bosses | PixelLab | 40 |
| Everywhere | 17: menus, map and story pictures | Codex | 0 |
| **All together** | **387 things to make, 35 of them monsters** | **Codex 312, PixelLab 75** | **about 820** |

The credits are counted from what earlier art cost (a villager about 17), with more for monsters than in Greenfield, because these are larger and have more attacks. You get an exact number and samples before each part.

**Already there, so not in the list:** city wall, gate and towers; soldiers and riders; windmill, farmhouse, haystack, scarecrow, wheat, pines, oaks, willows, dead trees, cliffs, caves, graves, tents, carts, fences and about 60 more props from Greenfield; all 96 pieces of gear up to level 50; all skills and outfits.

**Sound is separate** (VARCO credits): about 500 for monster voices and about 600 for six pieces of music (city, castle, lands, bosses). Older sounds can stand in until then.

## Royal Fields, level 30–34

*Gold wheat, stone bridges, windmills. Bandits rob the king's harvest. Lies west, on the road from Ashbrook.*

**Places in it:** Toll Bridge, Golden Acres, Three Mills, The Burnt Farm, The Bandits' Hold (boss).

### Monsters

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| RF-M1 | Field Hound | 30–31 | Quick, weak | 770–790 | 44–45 | Runs in packs |
| RF-M2 | Bandit | 30–32 | Normal | 1,150–1,210 | 57–59 | Sword |
| RF-M3 | Bandit Archer | 31–33 | From afar | 920–970 | 71–74 | Keeps its distance |
| RF-M4 | Bandit Brute | 32–34 | Slow, strong | 1,750–1,840 | 79–82 | Big hammer |
| RF-M5 | Cursed Scarecrow | 32–34 | Normal | 1,210–1,280 | 59–62 | Only at night |
| RF-M6 | **The Toll Master** | 33 | Mini-boss | 6,220 | 101 | At the bridge |
| RF-M7 | **Bandit Captain** | 34 | BOSS | 22,700 | 137 | Blade rush, fan of knives, calls his men, fights faster when hurt |

### Ground and props

| No. | What |
|---|---|
| RF-01 | Ground: Dry golden grass |
| RF-02 | Ground: Pale farm road |
| RF-03 | Stone bridge, wide |
| RF-04 | Watermill with its wheel |
| RF-05 | Big red barn |
| RF-06 | Grain silo |
| RF-07 | Burnt farmhouse |
| RF-08 | Bandit hold: wooden gate |
| RF-09 | Bandit hold: palisade |
| RF-10 | Bandit hold: watchtower |
| RF-11 | Bandit tent, large |
| RF-12 | Bandit banner |
| RF-13 | Toll gate with its hut |
| RF-14 | Loaded harvest wagon |
| RF-15 | Apple tree |
| RF-16 | Tall poplar tree |
| RF-17 | Grape vines on poles |
| RF-18 | Stone field wall |
| RF-19 | Wheat sheaves |
| RF-20 | Pumpkin patch |
| RF-21 | Stolen goods pile |
| RF-22 | Gallows post |
| RF-23 | Captain's war table |

## Ironridge, level 34–38

*Grey cliffs, old mines, and snow at the top. Lies east.*

**Places in it:** Rocky Pass, The Abandoned Mine, The Orc Camp, Frostpeak, Ironridge Cavern (boss).

### Monsters

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| IR-M1 | Rock Beetle | 34–35 | Slow, strong | 1,840–1,890 | 82–84 | Hard shell |
| IR-M2 | Mountain Wolf | 34–36 | Quick, weak | 850–890 | 48–50 | Runs in packs |
| IR-M3 | Orc Fighter | 35–37 | Normal | 1,310–1,370 | 63–65 | Axe |
| IR-M4 | Orc Shaman | 36–37 | From afar | 1,040–1,070 | 78–79 | Heals other orcs |
| IR-M5 | Mountain Troll | 36–38 | Slow, strong | 1,940–2,030 | 85–88 | Throws rocks |
| IR-M6 | **Ironridge Captain** | 37 | Mini-boss | 6,870 | 108 | In the orc camp |
| IR-M7 | **Ironhide Troll Chief** | 38 | BOSS | 24,980 | 147 | Heavy smash, rock throw, ground quake, enrage |

### Ground and props

| No. | What |
|---|---|
| IR-01 | Ground: Grey mountain stone |
| IR-02 | Ground: Snow |
| IR-03 | Ground: Cave floor |
| IR-04 | Ground: Cave wall |
| IR-05 | Tall cliff wall, straight |
| IR-06 | Tall cliff wall, corner |
| IR-07 | Cliff stairs |
| IR-08 | Snowy peak rock |
| IR-09 | Snowy pine, large |
| IR-10 | Snowy pine, small |
| IR-11 | Snowy rocks |
| IR-12 | Frozen pond edge |
| IR-13 | Icicles |
| IR-14 | Mine entrance with beams |
| IR-15 | Mine rails, straight |
| IR-16 | Mine rails, bend |
| IR-17 | Mine cart, full |
| IR-18 | Mine crane |
| IR-19 | Miner's shack |
| IR-20 | Rope bridge |
| IR-21 | Orc hut, large |
| IR-22 | Orc hut, small |
| IR-23 | Orc war totem |
| IR-24 | Orc spike wall |
| IR-25 | Orc weapon rack |
| IR-26 | Troll's bone pile |
| IR-27 | Cave stalagmites |
| IR-28 | Cave crystals, blue |
| IR-29 | Troll Chief's rock throne |

## Shadowfen, level 38–42

*Green fog, black water, graves and sunken temples. Lies south.*

**Places in it:** Poisoned Marsh, The Forgotten Cemetery, The Ruined Temple, Shadow Hideout, Wraith Sanctuary (boss).

### Monsters

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| SF-M1 | Swamp Leech | 38–39 | Quick, weak | 940–960 | 51–52 | Poison bite |
| SF-M2 | Cursed Crow | 38–40 | Quick, weak | 940–980 | 51–53 | Dives from above |
| SF-M3 | Skeleton Warrior | 39–41 | Normal | 1,440–1,500 | 67–70 | Different from your own skeletons |
| SF-M4 | Undead Knight | 40–42 | Slow, strong | 2,120–2,220 | 91–94 | Shield and sword |
| SF-M5 | Shadow Assassin | 41–42 | From afar | 1,170–1,190 | 85–86 | Vanishes, strikes from behind |
| SF-M6 | **Cursed Guardian** | 41 | Mini-boss | 7,510 | 116 | Before the temple |
| SF-M7 | **The Swamp Wraith** | 42 | BOSS | 27,260 | 157 | Spectral slash, dark blast, raises the dead, teleports, curse field |

### Ground and props

| No. | What |
|---|---|
| SF-01 | Ground: Black mud |
| SF-02 | Ground: Swamp moss |
| SF-03 | Ground: Poison water |
| SF-04 | Ground: Temple floor |
| SF-05 | Giant swamp tree with roots |
| SF-06 | Hanging moss tree |
| SF-07 | Rotten stump |
| SF-08 | Swamp reeds, dark |
| SF-09 | Glowing mushrooms, green |
| SF-10 | Poison bubbles |
| SF-11 | Wooden walkway, straight |
| SF-12 | Wooden walkway, corner |
| SF-13 | Sunken rowing boat |
| SF-14 | Witch's hut on stilts |
| SF-15 | Cemetery gate |
| SF-16 | Iron cemetery fence |
| SF-17 | Gravestone, cross |
| SF-18 | Gravestone, angel |
| SF-19 | Open grave |
| SF-20 | Stone crypt |
| SF-21 | Temple front, sunken |
| SF-22 | Temple column, broken |
| SF-23 | Temple statue, hooded |
| SF-24 | Brazier with green fire |
| SF-25 | Assassins' tent |
| SF-26 | Hanging cage |
| SF-27 | Wraith's altar |

## Ashenfall, level 42–46

*Black rock, rivers of lava and burnt fortresses. Lies north.*

**Places in it:** Ashen Valley, Fire Caverns, The Ruined Fortress, Demon Battlefield, The Flame Tyrant's Throne (boss).

### Monsters

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| AF-M1 | Ember Slime | 42–43 | Quick, weak | 1,020–1,040 | 55–56 | Bursts when it dies |
| AF-M2 | Fire Wolf | 42–44 | Quick, weak | 1,020–1,070 | 55–57 | Leaves fire behind |
| AF-M3 | Ashen Bandit | 43–45 | Normal | 1,570–1,630 | 72–74 | Burning blade |
| AF-M4 | Lava Golem | 44–46 | Slow, strong | 2,310–2,400 | 97–100 | Very tough |
| AF-M5 | Infernal Knight | 45–46 | Slow, strong | 2,350–2,400 | 99–100 | Greatsword |
| AF-M6 | **Flame Demon** | 45 | Mini-boss | 8,150 | 124 | On the battlefield |
| AF-M7 | **The Flame Tyrant** | 46 | BOSS | 29,550 | 167 | Flame burst, lava wave, meteors, calls demons, three stages |

### Ground and props

| No. | What |
|---|---|
| AF-01 | Ground: Ash ground |
| AF-02 | Ground: Cracked black rock |
| AF-03 | Ground: Lava, moving |
| AF-04 | Ground: Burnt stone floor |
| AF-05 | Volcano, far view |
| AF-06 | Black rock spire, tall |
| AF-07 | Black rock spire, small |
| AF-08 | Obsidian boulders |
| AF-09 | Burnt tree, glowing |
| AF-10 | Ash heap |
| AF-11 | Steaming vent |
| AF-12 | Lava fall |
| AF-13 | Stone bridge over lava |
| AF-14 | Fire cavern entrance |
| AF-15 | Fortress wall, broken |
| AF-16 | Fortress gate, broken |
| AF-17 | Fortress tower, burnt |
| AF-18 | Burnt siege tower |
| AF-19 | Broken catapult |
| AF-20 | Old war banners, burnt |
| AF-21 | Heap of swords and shields |
| AF-22 | Giant ribcage |
| AF-23 | Demon portal |
| AF-24 | Demon tent of hide |
| AF-25 | Chained fire brazier |
| AF-26 | Red fire crystals |
| AF-27 | Flame Tyrant's throne |

## The Forgotten Crownlands, level 46–50

*White ruins, broken statues and purple light. Lies south-east, opened by the story.*

**Places in it:** Forgotten Plains, The Ancient Battlefield, The Corrupted Castle, The Abyssal Dungeon, Throne of the Forgotten King (boss).

### Monsters

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| FC-M1 | Ancient Guardian | 46–47 | Slow, strong | 2,400–2,450 | 100–102 | Living statue |
| FC-M2 | Corrupted Knight | 46–48 | Normal | 1,660–1,730 | 75–78 | Spear |
| FC-M3 | Abyssal Beast | 47–49 | Slow, strong | 2,450–2,540 | 102–105 | Leaps |
| FC-M4 | Fallen Champion | 48–50 | Normal | 1,730–1,790 | 78–80 | Uses your own tricks: dodges and blocks |
| FC-M5 | Royal Executioner | 49–50 | Slow, strong | 2,540–2,590 | 105–107 | Huge axe |
| FC-M6 | **Forgotten Sentinel** | 49 | Mini-boss | 8,790 | 131 | Guards the throne |
| FC-M7 | **The Forgotten King** | 50 | BOSS | 31,830 | 178 | Royal execution, shockwave, calls shadows, King's Judgment, three stages |

### Ground and props

| No. | What |
|---|---|
| FC-01 | Ground: Pale dead grass |
| FC-02 | Ground: White marble floor |
| FC-03 | Ground: Dungeon floor |
| FC-04 | Ground: Dungeon wall |
| FC-05 | White dead tree |
| FC-06 | Purple crystals, large |
| FC-07 | Purple crystals, small |
| FC-08 | Marble column, whole |
| FC-09 | Marble column, fallen |
| FC-10 | Marble stairs |
| FC-11 | Marble arch, broken |
| FC-12 | Statue of a king, broken |
| FC-13 | Statue of a queen |
| FC-14 | Giant stone hand |
| FC-15 | Giant stone crown |
| FC-16 | Battlefield: rusted swords |
| FC-17 | Battlefield: skeleton in armour |
| FC-18 | Battlefield: torn banners |
| FC-19 | Corrupted castle, front |
| FC-20 | Corrupted castle wall |
| FC-21 | Corrupted castle tower |
| FC-22 | Dungeon door |
| FC-23 | Dungeon bars |
| FC-24 | Dungeon torch, purple |
| FC-25 | Sarcophagus |
| FC-26 | Floating rocks |
| FC-27 | Rune circle on the floor |
| FC-28 | Crown altar |
| FC-29 | Forgotten King's throne |

## The city of Valedorn

*Safe, no monsters. Its walls, gate and towers are already drawn and waiting in the project.*

### City, outside

| No. | What |
|---|---|
| CW-01 | Street stone, light |
| CW-02 | Castle courtyard stone |
| CW-03 | The royal castle, front |
| CW-04 | Castle side wing |
| CW-05 | Castle tower, tall |
| CW-06 | Castle bridge over the moat |
| CW-07 | Moat edge |
| CW-08 | City house, tall, blue roof |
| CW-09 | City house, tall, red roof |
| CW-10 | City house, narrow |
| CW-11 | City house, with balcony |
| CW-12 | Noble's mansion |
| CW-13 | Row houses |
| CW-14 | Robe maker's shop |
| CW-15 | Jeweller's shop |
| CW-16 | Potion shop |
| CW-17 | Spellbook shop |
| CW-18 | The great forge |
| CW-19 | Adventurers Guild |
| CW-20 | The tavern |
| CW-21 | Church with bell tower |
| CW-22 | Bank |
| CW-23 | Stables |
| CW-24 | Soldiers' barracks |
| CW-25 | Market stall: fruit |
| CW-26 | Market stall: fish |
| CW-27 | Market stall: cloth |
| CW-28 | Market stall: weapons |
| CW-29 | Fountain with statue |
| CW-30 | King's statue |
| CW-31 | Street lamp, iron |
| CW-32 | Royal banner, long |
| CW-33 | Hedge, trimmed |
| CW-34 | Rose garden bed |
| CW-35 | City tree in a stone ring |
| CW-36 | Park bench, iron |
| CW-37 | Stone stairs |
| CW-38 | City well |
| CW-39 | Horse carriage |
| CW-40 | Guard post |
| CW-41 | Hanging shop signs |
| CW-42 | Flower balcony boxes |
| CW-43 | Notice board, large |

### Rooms you can enter

| No. | What |
|---|---|
| RM-01 | Throne room |
| RM-02 | Royal dining hall |
| RM-03 | Long gallery |
| RM-04 | Royal bedroom |
| RM-05 | Castle library |
| RM-06 | Prison cells |
| RM-07 | Secret passage |
| RM-08 | Robe maker, inside |
| RM-09 | Jeweller, inside |
| RM-10 | Potion shop, inside |
| RM-11 | Spellbook shop, inside |
| RM-12 | Great forge, inside |
| RM-13 | Guild hall, inside |
| RM-14 | Tavern, inside |
| RM-15 | Tavern bedroom |
| RM-16 | Church, inside |
| RM-17 | City house, inside |

### Furniture

| No. | What |
|---|---|
| FU-01 | The king's throne |
| FU-02 | The queen's empty throne |
| FU-03 | Long royal carpet |
| FU-04 | Royal banner for walls |
| FU-05 | Chandelier |
| FU-06 | Suit of armour |
| FU-07 | Marble pillar |
| FU-08 | Royal dining table, laid |
| FU-09 | Royal chair |
| FU-10 | Painting: the king |
| FU-11 | Painting: landscape |
| FU-12 | Painting turned to the wall |
| FU-13 | Painting: the queen and child |
| FU-14 | Royal bed |
| FU-15 | Large mirror |
| FU-16 | Tall library shelf |
| FU-17 | Globe |
| FU-18 | Prison bed |
| FU-19 | Prison bars and door |
| FU-20 | Chains on the wall |
| FU-21 | Tailor's dummy with robe |
| FU-22 | Rolls of cloth |
| FU-23 | Jewel display case |
| FU-24 | Potion shelf |
| FU-25 | Alchemist's table with flasks |
| FU-26 | Big cauldron |
| FU-27 | Spellbook on a stand |
| FU-28 | Floating candles |
| FU-29 | Great furnace |
| FU-30 | Guild counter |
| FU-31 | Guild contract board |
| FU-32 | Guild trophy: troll head |
| FU-33 | Tavern bar |
| FU-34 | Beer barrels |
| FU-35 | Tavern table with mugs |
| FU-36 | Musicians' corner |
| FU-37 | Church altar |
| FU-38 | Church bench |
| FU-39 | Stained glass window |

### People

Each one stands, walks and turns like the villagers of Ashbrook. The ones who talk in the story also get a large portrait.

| No. | What |
|---|---|
| PE-01 | The King + portrait |
| PE-02 | Royal Advisor + portrait |
| PE-03 | Captain of the Guard + portrait |
| PE-04 | The Queen (in the painting and memories) + portrait |
| PE-05 | Guild Master + portrait |
| PE-06 | Robe maker + portrait |
| PE-07 | Jeweller + portrait |
| PE-08 | Potion seller + portrait |
| PE-09 | Spellbook keeper + portrait |
| PE-10 | Master smith + portrait |
| PE-11 | Tavern keeper + portrait |
| PE-12 | Priest + portrait |
| PE-13 | Royal guard with spear |
| PE-14 | Castle maid |
| PE-15 | Noble man |
| PE-16 | Noble woman |
| PE-17 | City man |
| PE-18 | City woman |
| PE-19 | City child |
| PE-20 | Stable boy |

## Used everywhere

### Things to gather and open

| No. | What |
|---|---|
| GA-01 | Mountain herb |
| GA-02 | Swamp flower |
| GA-03 | Ash root |
| GA-04 | Mythril ore |
| GA-05 | Dark crystal |
| GA-06 | Flame crystal |
| GA-07 | Ancient relic pile |
| GA-08 | Kingdom treasure chest, closed |
| GA-09 | Kingdom treasure chest, open |

### Item pictures (loot, materials, quest items)

| No. | What |
|---|---|
| LO-01 | Hound fang |
| LO-02 | Bandit's coin purse |
| LO-03 | Stolen royal seal |
| LO-04 | Cursed straw |
| LO-05 | Beetle shell |
| LO-06 | Thick pelt |
| LO-07 | Orc tooth |
| LO-08 | Troll hide |
| LO-09 | Captain's emblem |
| LO-10 | Leech extract |
| LO-11 | Dark feather |
| LO-12 | Bone fragment |
| LO-13 | Rusted armour piece |
| LO-14 | Shadow essence |
| LO-15 | Ancient seal |
| LO-16 | Wraith essence |
| LO-17 | Ember core |
| LO-18 | Flame pelt |
| LO-19 | Lava stone |
| LO-20 | Infernal plate |
| LO-21 | Demon core |
| LO-22 | Flame Tyrant's core |
| LO-23 | Ancient shard |
| LO-24 | Corrupted steel |
| LO-25 | Abyssal hide |
| LO-26 | Champion's relic |
| LO-27 | Executioner's seal |
| LO-28 | Sentinel's core |
| LO-29 | Forgotten King's fragment |
| LO-30 | Mythril ore |
| LO-31 | Mountain herb |
| LO-32 | Swamp flower |
| LO-33 | Ash root |
| LO-34 | Dark crystal |
| LO-35 | Flame crystal |
| LO-36 | Antidote |
| LO-37 | Royal letter |
| LO-38 | Prison key |
| LO-39 | Guild badge |
| LO-40 | The queen's portrait |

### Attack effects of monsters and bosses

| No. | What |
|---|---|
| FX-01 | Arrow in flight |
| FX-02 | Thrown knife |
| FX-03 | Thrown rock |
| FX-04 | Troll ground quake |
| FX-05 | Orc healing magic |
| FX-06 | Poison splash |
| FX-07 | Poison cloud |
| FX-08 | Dark blast |
| FX-09 | Wraith slash |
| FX-10 | Curse field |
| FX-11 | Smoke puff (vanishing) |
| FX-12 | Ember burst |
| FX-13 | Fire trail |
| FX-14 | Lava wave |
| FX-15 | Falling meteor, enemy |
| FX-16 | Demon portal opening |
| FX-17 | Execution axe wave |
| FX-18 | Purple shockwave |
| FX-19 | Shadow rising |
| FX-20 | King's Judgment light |

### Menus, map and story pictures

| No. | What |
|---|---|
| UI-01 | Kingdom map picture |
| UI-02 | Land crest: Royal Fields |
| UI-03 | Land crest: Ironridge |
| UI-04 | Land crest: Shadowfen |
| UI-05 | Land crest: Ashenfall |
| UI-06 | Land crest: Crownlands |
| UI-07 | Valedorn city crest |
| UI-08 | Boss health bar frame |
| UI-09 | Poison mark |
| UI-10 | Curse mark |
| UI-11 | Burning mark |
| UI-12 | Reputation badges (5 ranks) |
| UI-13 | Guild rank badges (4 ranks) |
| UI-14 | Loading picture: the city |
| UI-15 | Ending picture: wear the crown |
| UI-16 | Ending picture: share the crown |
| UI-17 | Ending picture: break the crown |
