# The Kingdom of Valedorn: what still has to be made

Only what is really missing; everything we can use again is listed at the end. Nothing here is drawn or in the game yet, and no credits are spent. Every line has a number, so you can answer like this: "remove RF-05, change IR-M2 to a bear".

Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.

## How much

| Drawn by | What | How many |
|---|---|---|
| Codex | Props for the five lands | 37 |
| Codex | Pathways and grounds, for the city and the lands | 9 |
| Codex | City buildings | 11 |
| Codex | Street props | 5 |
| Codex | Rooms you can enter | 8 |
| Codex | Furniture | 13 |
| Codex | Portraits, with the Goblin Lord and the Tax Collector | 12 |
| **Codex** | **All together** | **95** |
| PixelLab | Monsters, with 4 mini-bosses and 5 bosses | 34 |
| PixelLab | People who walk and talk | 12 |
| PixelLab | Attack effects | 20 |
| PixelLab | Item pictures | 39 |
| PixelLab | Menus, map and story pictures | 17 |
| PixelLab | Things to gather | 5 |
| **PixelLab** | **All together** | **127** |

## PixelLab credits

### All monsters and bosses

| Land | Normal monsters | Mini-boss | Boss | Credits |
|---|---|---|---|---|
| Royal Fields | 5 × 9 = 45 | 15 | 28 | 88 |
| Ironridge | 5 × 9 = 45 | 15 | 28 | 88 |
| Shadowfen | 5 × 9 = 45 | 15 | 28 | 88 |
| Ashenfall | 5 × 9 = 45 | 15 | 28 | 88 |
| The Forgotten Crownlands | 5 × 9 = 45 | none | 28 | 73 |
| **All 34** | **225** | **60** | **140** | **about 425, at most 530** |

Greenfield's monsters cost 4 to 7 credits each. These are counted at 9 because they are larger and have better attacks. A boss has four or five attacks of its own, so it is counted at 28. "At most" leaves room for drawing one in four again.

### Everything PixelLab makes

| What | Credits |
|---|---|
| Monsters and bosses | 425 |
| People who walk and talk | 204 |
| Attack effects | 40 |
| Item pictures | 39 |
| Menus, map and story pictures | 34 |
| Things to gather | 8 |
| **All together** | **about 750, at most 940** |

You get samples and an exact number before each part. Sound is separate (VARCO credits): about 500 for monster voices and about 600 for six pieces of music.

## The size

About **ten times** Greenfield: each land is about two Greenfields, and the city is as big as one. Walking straight across takes about 4 minutes. Signposts take you between places you have already visited, and each land is its own download, fetched when you first walk there.

## Monsters

| Land | Level | Mini-boss | Boss |
|---|---|---|---|
| Royal Fields | 30–34 | The Toll Master (33) | **Bandit Captain (34)** |
| Ironridge | 34–38 | Ironridge Captain (37) | **Ironhide Troll Chief (38)** |
| Shadowfen | 38–42 | Cursed Guardian (41) | **The Swamp Wraith (42)** |
| Ashenfall | 42–46 | Flame Demon (45) | **The Flame Tyrant (46)** |
| The Forgotten Crownlands | 46–50 | none, only the boss | **The Forgotten King (50)** |

There are monsters for every level from 30 to 50, with no gap. A land does not grow with you: go in too early and it is hard, come back later and it is easy.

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

### Royal Fields, level 30–34

Gold wheat, stone bridges, windmills. Bandits rob the king's harvest. Lies west, on the road from Ashbrook.

**Places in it:** Toll Bridge, Golden Acres, Three Mills, The Burnt Farm, The Bandits' Hold (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| RF-M1 | Field Hound | 30–31 | Quick, weak | 770–790 | 44–45 | Runs in packs |
| RF-M2 | Bandit | 30–32 | Normal | 1,150–1,210 | 57–59 | Sword |
| RF-M3 | Bandit Archer | 31–33 | From afar | 920–970 | 71–74 | Keeps its distance |
| RF-M4 | Bandit Brute | 32–34 | Slow, strong | 1,750–1,840 | 79–82 | Big hammer |
| RF-M5 | Cursed Scarecrow | 32–34 | Normal | 1,210–1,280 | 59–62 | Only at night |
| RF-M6 | **The Toll Master** | 33 | Mini-boss | 6,220 | 101 | At the bridge |
| RF-M7 | **Bandit Captain** | 34 | BOSS | 22,700 | 137 | Blade rush, fan of knives, calls his men, fights faster when hurt |

### Ironridge, level 34–38

Grey cliffs, old mines, and snow at the top. Lies east.

**Places in it:** Rocky Pass, The Abandoned Mine, The Orc Camp, Frostpeak, Ironridge Cavern (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| IR-M1 | Rock Beetle | 34–35 | Slow, strong | 1,840–1,890 | 82–84 | Hard shell |
| IR-M2 | Mountain Wolf | 34–36 | Quick, weak | 850–890 | 48–50 | Runs in packs |
| IR-M3 | Orc Fighter | 35–37 | Normal | 1,310–1,370 | 63–65 | Axe |
| IR-M4 | Orc Shaman | 36–37 | From afar | 1,040–1,070 | 78–79 | Heals other orcs |
| IR-M5 | Mountain Troll | 36–38 | Slow, strong | 1,940–2,030 | 85–88 | Throws rocks |
| IR-M6 | **Ironridge Captain** | 37 | Mini-boss | 6,870 | 108 | In the orc camp |
| IR-M7 | **Ironhide Troll Chief** | 38 | BOSS | 24,980 | 147 | Heavy smash, rock throw, ground quake, enrage |

### Shadowfen, level 38–42

Green fog, black water, graves and sunken temples. Lies south.

**Places in it:** Poisoned Marsh, The Forgotten Cemetery, The Ruined Temple, Shadow Hideout, Wraith Sanctuary (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| SF-M1 | Swamp Leech | 38–39 | Quick, weak | 940–960 | 51–52 | Poison bite |
| SF-M2 | Cursed Crow | 38–40 | Quick, weak | 940–980 | 51–53 | Dives from above |
| SF-M3 | Skeleton Warrior | 39–41 | Normal | 1,440–1,500 | 67–70 | Different from your own skeletons |
| SF-M4 | Undead Knight | 40–42 | Slow, strong | 2,120–2,220 | 91–94 | Shield and sword |
| SF-M5 | Shadow Assassin | 41–42 | From afar | 1,170–1,190 | 85–86 | Vanishes, strikes from behind |
| SF-M6 | **Cursed Guardian** | 41 | Mini-boss | 7,510 | 116 | Before the temple |
| SF-M7 | **The Swamp Wraith** | 42 | BOSS | 27,260 | 157 | Spectral slash, dark blast, raises the dead, teleports, curse field |

### Ashenfall, level 42–46

Black rock, rivers of lava and burnt fortresses. Lies north.

**Places in it:** Ashen Valley, Fire Caverns, The Ruined Fortress, Demon Battlefield, The Flame Tyrant's Throne (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| AF-M1 | Ember Slime | 42–43 | Quick, weak | 1,020–1,040 | 55–56 | Bursts when it dies |
| AF-M2 | Fire Wolf | 42–44 | Quick, weak | 1,020–1,070 | 55–57 | Leaves fire behind |
| AF-M3 | Ashen Bandit | 43–45 | Normal | 1,570–1,630 | 72–74 | Burning blade |
| AF-M4 | Lava Golem | 44–46 | Slow, strong | 2,310–2,400 | 97–100 | Very tough |
| AF-M5 | Infernal Knight | 45–46 | Slow, strong | 2,350–2,400 | 99–100 | Greatsword |
| AF-M6 | **Flame Demon** | 45 | Mini-boss | 8,150 | 124 | On the battlefield |
| AF-M7 | **The Flame Tyrant** | 46 | BOSS | 29,550 | 167 | Flame burst, lava wave, meteors, calls demons, three stages |

### The Forgotten Crownlands, level 46–50

White ruins, broken statues and purple light. Lies south-east, opened by the story.

**Places in it:** Forgotten Plains, The Ancient Battlefield, The Corrupted Castle, The Abyssal Dungeon, Throne of the Forgotten King (boss).

| No. | Monster | Level | Kind | Health | One hit takes | What it does |
|---|---|---|---|---|---|---|
| FC-M1 | Ancient Guardian | 46–47 | Slow, strong | 2,400–2,450 | 100–102 | Living statue |
| FC-M2 | Corrupted Knight | 46–48 | Normal | 1,660–1,730 | 75–78 | Spear |
| FC-M3 | Abyssal Beast | 47–49 | Slow, strong | 2,450–2,540 | 102–105 | Leaps |
| FC-M4 | Fallen Champion | 48–50 | Normal | 1,730–1,790 | 78–80 | Uses your own tricks: dodges and blocks |
| FC-M5 | Royal Executioner | 49–50 | Slow, strong | 2,540–2,590 | 105–107 | Huge axe |
| FC-M6 | **The Forgotten King** | 50 | BOSS | 31,830 | 178 | Royal execution, shockwave, calls shadows, King's Judgment, three stages |

## Painted by Codex: 95

What each picture shows and its size is in `docs/CODEX_ASSETS_PROMPT_6.md`.

### Props for Royal Fields: 5

| No. | What |
|---|---|
| RF-01 | Stone bridge |
| RF-02 | Watermill |
| RF-03 | Big red barn |
| RF-04 | Toll gate |
| RF-05 | Bandits' banner |

### Props for Ironridge: 11

| No. | What |
|---|---|
| IR-01 | Cliff wall, straight |
| IR-02 | Cliff wall, corner |
| IR-03 | Cliff stairs |
| IR-04 | Snowy pine |
| IR-05 | Snowy rocks |
| IR-06 | Mine entrance |
| IR-07 | Mine rails, straight |
| IR-08 | Mine rails, bend |
| IR-09 | Mine cart |
| IR-10 | Crystals |
| IR-11 | Stalagmites |

### Props for Shadowfen: 7

| No. | What |
|---|---|
| SF-01 | Giant swamp tree |
| SF-02 | Cemetery gate |
| SF-03 | Iron fence |
| SF-04 | Stone crypt |
| SF-05 | Sunken temple |
| SF-06 | Hooded statue |
| SF-07 | Brazier |

### Props for Ashenfall: 6

| No. | What |
|---|---|
| AF-01 | Black rock spire |
| AF-02 | Demon portal |
| AF-03 | Broken catapult |
| AF-04 | Giant ribcage |
| AF-05 | Heap of old weapons |
| AF-06 | The Flame Tyrant's throne |

### Props for Forgotten Crownlands: 8

| No. | What |
|---|---|
| FC-01 | Broken statue of a king |
| FC-02 | Marble stairs |
| FC-03 | Giant stone hand |
| FC-04 | Corrupted castle |
| FC-05 | Dungeon door |
| FC-06 | Stone coffin |
| FC-07 | Rune circle |
| FC-08 | The Forgotten King's throne |

### Pathways and grounds: 9

| No. | What |
|---|---|
| GR-01 | City pathway |
| GR-02 | Castle tiles |
| GR-03 | Mountain stone |
| GR-04 | Snow |
| GR-05 | Cave floor |
| GR-06 | Swamp mud |
| GR-07 | Volcanic rock |
| GR-08 | Lava |
| GR-09 | White marble floor |

### City buildings: 11

| No. | What |
|---|---|
| CB-01 | The royal castle, front |
| CB-02 | Castle side wing |
| CB-03 | Tall town house, blue roof |
| CB-04 | Tall town house, red roof |
| CB-05 | Noble's mansion |
| CB-06 | Robe maker |
| CB-07 | Jeweller |
| CB-08 | Potion shop |
| CB-09 | Spellbook shop |
| CB-10 | Adventurers Guild |
| CB-11 | Tavern |

### Street props: 5

| No. | What |
|---|---|
| CS-01 | Fountain |
| CS-02 | Statue of the king |
| CS-03 | Royal banner on a pole |
| CS-04 | Trimmed hedge |
| CS-05 | Castle steps |

### Rooms you can enter: 8

| No. | What |
|---|---|
| RM-01 | Throne room |
| RM-02 | Royal dining hall |
| RM-03 | Long gallery |
| RM-04 | Royal bedroom |
| RM-05 | Prison cells |
| RM-06 | Tavern, inside |
| RM-07 | Guild hall, inside |
| RM-08 | Spellbook shop, inside |

### Furniture: 13

| No. | What |
|---|---|
| FU-01 | The king's throne |
| FU-02 | Royal dining table, laid |
| FU-03 | Painting of the king |
| FU-04 | Painting turned to the wall |
| FU-05 | Painting of the queen and child |
| FU-06 | Prison bars and door |
| FU-07 | Prison bed |
| FU-08 | Robe on a stand |
| FU-09 | Rolls of cloth |
| FU-10 | Jewel case |
| FU-11 | Potion maker's table |
| FU-12 | Spellbook on a stand |
| FU-13 | Tavern bar |

### Portraits: 12

| No. | What |
|---|---|
| PO-01 | Goblin Lord (Greenfield) |
| PO-02 | Tax Collector (Greenfield) |
| PO-03 | The King |
| PO-04 | Royal Advisor |
| PO-05 | Captain of the Guard |
| PO-06 | Guild Master |
| PO-07 | Robe maker |
| PO-08 | Jeweller |
| PO-09 | Potion seller |
| PO-10 | Spellbook keeper |
| PO-11 | Master smith |
| PO-12 | Tavern keeper |

## Made with PixelLab, besides the monsters

### People who walk and talk: 12

| No. | What |
|---|---|
| PE-01 | The King |
| PE-02 | Royal Advisor |
| PE-03 | Captain of the Guard |
| PE-04 | Guild Master |
| PE-05 | Robe maker |
| PE-06 | Jeweller |
| PE-07 | Potion seller |
| PE-08 | Spellbook keeper |
| PE-09 | Master smith |
| PE-10 | Tavern keeper |
| PE-11 | Noble man |
| PE-12 | Noble woman |

### Attack effects of monsters and bosses: 20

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

### Things to gather: 5

| No. | What |
|---|---|
| GA-01 | Swamp flower |
| GA-02 | Ash root |
| GA-03 | Mythril ore |
| GA-04 | Crystal to mine (dark, flame) |
| GA-05 | Ancient relic pile |

### Item pictures: 39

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
| LO-28 | Forgotten King's fragment |
| LO-29 | Mythril ore |
| LO-30 | Mountain herb |
| LO-31 | Swamp flower |
| LO-32 | Ash root |
| LO-33 | Dark crystal |
| LO-34 | Flame crystal |
| LO-35 | Antidote |
| LO-36 | Royal letter |
| LO-37 | Prison key |
| LO-38 | Guild badge |
| LO-39 | The queen's portrait |

### Menus, map and story pictures: 17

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

## Used again, so not drawn

| For | What we already have |
|---|---|
| Royal Fields | windmill, farmhouse, cottage, haystack, scarecrow, wheat, sunflowers, beehives, loaded cart, fences, oaks. Burnt farm: the two ruined houses. Bandits' hold: Ashbrook's wooden wall, gate and tower, tents, loot, campfire |
| Ironridge | cliff rocks, boulders, three pines, caves, broken wagon, crates. Orc camp: the whole goblin camp (great hut, huts, black walls, gate, watchtower, cage, drum, totem, throne) |
| Shadowfen | willows, dead trees, reeds, lily pads, giant mushrooms, graves, fishing hut on stilts, wooden walkway, altar, ruined arch |
| Ashenfall | dead trees, boulders, caves, bones and the ruined tower, walls and arch, darkened by the game |
| Forgotten Crownlands | pillars, standing stones, ruined arch, walls and tower, altar, dead trees and bones, made pale by the game |
| Pathways and grounds | cobbles, dirt road, wheat field, farm soil, three grasses, ruin floor (temple and dungeon), camp dirt, sand, deep and shallow water (coloured green for the swamp) |
| City | **walls, gate and towers already drawn**, houses with red and straw roofs, the forge, the hall as the church, market stalls, street lamps, well, benches, flower boxes, notice board, signpost, barrels, crates |
| Rooms | the forge as the great forge; the shop for the robe maker, the jeweller and the potion seller, with different furniture; the four house rooms for homes and the tavern's bedroom |
| Furniture | beds, chairs, tables, bookshelves, shop counter and shelf, cupboards, hearth, armour stand, weapon rack, candles, rugs, map table, antlers and 10 more |
| People | the soldiers and riders as royal guards, and Ashbrook's villagers' bodies for people in the street |

All 96 pieces of gear up to level 50, all skills and all outfits are done as well.
