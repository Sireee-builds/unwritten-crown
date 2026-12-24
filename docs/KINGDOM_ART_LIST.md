# The Kingdom of Valedorn: what still has to be made

Only what is really missing; everything we can use again is listed at the end. Nothing here is drawn or in the game yet, and no credits are spent. Every line has a number, so you can answer like this: "remove RF-05, change IR-M2 to a bear, draw 14 new".

Written by `tools/kingdom_list.py`. The story and the quests are in `docs/KINGDOM_PLAN.md`; a picture of the layout is `docs/samples/kingdom_big_layout.png`.

## How much

| Drawn by | What | How many |
|---|---|---|
| Codex | Props for the five lands | 36 |
| Codex | Pathways and grounds, for the city and the lands | 9 |
| Codex | City buildings | 15 |
| Codex | Street props | 5 |
| Codex | Treasure chests: six kinds, each closed and open | 12 |
| Codex | Rooms you can enter | 8 |
| Codex | Furniture | 15 |
| Codex | Portraits, with the Goblin Lord and the Tax Collector | 12 |
| **Codex** | **All together: 14 painted, 98 to go** | **112** |
| PixelLab | Monsters, with 4 mini-bosses and 5 bosses | 34 |
| PixelLab | People who walk and talk | 16 |
| PixelLab | Props that move | 7 |
| PixelLab | Attack effects | 20 |
| PixelLab | Item pictures | 39 |
| PixelLab | Menus, map and story pictures | 17 |
| PixelLab | Things to gather | 5 |
| **PixelLab** | **All together** | **138** |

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
| People who walk and talk | 272 |
| Props that move | 28 |
| Attack effects | 40 |
| Item pictures | 39 |
| Menus, map and story pictures | 34 |
| Things to gather | 8 |
| **All together** | **about 850, at most 1060** |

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

## Painted by Codex: 112

What each picture shows and its size is in `docs/CODEX_ASSETS_PROMPT_6.md`. ✓ = painted and approved; they are on the branch `codex-assets-batch6`. A number that is missing moves in the game, so PixelLab makes it.

### Props for Royal Fields: 4

| No. | What |
|---|---|
| RF-01 | Stone bridge ✓ |
| RF-02 | Watermill ✓ |
| RF-03 | Big red barn |
| RF-04 | Toll gate |

### Props for Ironridge: 12

| No. | What |
|---|---|
| IR-01 | Cliff wall, straight |
| IR-02 | Cliff wall, corner |
| IR-03 | Cliff stairs |
| IR-04 | Snowy pine |
| IR-05 | Snowy rocks |
| IR-06 | Mine entrance ✓ |
| IR-07 | Mine rails, straight |
| IR-08 | Mine rails, bend |
| IR-09 | Mine cart |
| IR-10 | Crystals |
| IR-11 | Stalagmites |
| IR-12 | Orc totem |

### Props for Shadowfen: 7

| No. | What |
|---|---|
| SF-01 | Giant swamp tree ✓ |
| SF-02 | Cemetery gate |
| SF-03 | Iron fence |
| SF-04 | Stone crypt |
| SF-05 | Sunken temple |
| SF-06 | Hooded statue |
| SF-08 | Witch's hut |

### Props for Ashenfall: 5

| No. | What |
|---|---|
| AF-01 | Black rock spire |
| AF-03 | Broken catapult |
| AF-04 | Giant ribcage |
| AF-05 | Heap of old weapons |
| AF-06 | The Flame Tyrant's throne |

### Props for Forgotten Crownlands: 8

| No. | What |
|---|---|
| FC-01 | Broken statue of a king ✓ |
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
| GR-04 | Snow ✓ |
| GR-05 | Cave floor |
| GR-06 | Swamp mud |
| GR-07 | Volcanic rock |
| GR-08 | Lava |
| GR-09 | White marble floor |

### City buildings: 15

| No. | What |
|---|---|
| CB-01 | The royal castle, front ✓ |
| CB-02 | Castle side wing |
| CB-03 | Tall town house, blue roof ✓ |
| CB-04 | Tall town house, red roof |
| CB-05 | Noble's mansion |
| CB-06 | Robe maker ✓ |
| CB-07 | Jeweller |
| CB-08 | Potion shop |
| CB-09 | Spellbook shop |
| CB-10 | Adventurers Guild |
| CB-11 | Tavern |
| CB-12 | The Great Forge ✓ |
| CB-13 | House, red roof |
| CB-14 | House, straw roof |
| CB-15 | Small house |

### Street props: 5

| No. | What |
|---|---|
| CS-02 | Statue of the king |
| CS-04 | Trimmed hedge |
| CS-05 | Castle steps |
| CS-06 | Market stall 1 |
| CS-07 | Market stall 2 |

### Treasure chests, one kind for each region: 12

| No. | What |
|---|---|
| CH-01 | Royal Fields: chest, closed |
| CH-02 | Royal Fields: chest, open |
| CH-03 | Ironridge: chest, closed |
| CH-04 | Ironridge: chest, open |
| CH-05 | Shadowfen: chest, closed |
| CH-06 | Shadowfen: chest, open |
| CH-07 | Ashenfall: chest, closed |
| CH-08 | Ashenfall: chest, open |
| CH-09 | Forgotten Crownlands: chest, closed |
| CH-10 | Forgotten Crownlands: chest, open |
| CH-11 | Valedorn, the city: chest, closed ✓ |
| CH-12 | Valedorn, the city: chest, open ✓ |

### Rooms you can enter: 8

| No. | What |
|---|---|
| RM-01 | Throne room ✓ |
| RM-02 | Royal dining hall |
| RM-03 | Long gallery |
| RM-04 | Royal bedroom |
| RM-05 | Prison cells |
| RM-06 | Tavern, inside |
| RM-07 | Guild hall, inside |
| RM-08 | Spellbook shop, inside |

### Furniture: 15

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
| FU-14 | Royal bed |
| FU-15 | Royal wall banner |

### Portraits: 12

| No. | What |
|---|---|
| PO-01 | Goblin Lord (Greenfield) |
| PO-02 | Tax Collector (Greenfield) |
| PO-03 | The King |
| PO-04 | Royal Advisor |
| PO-05 | Captain of the Guard |
| PO-06 | Guild Master ✓ |
| PO-07 | Robe maker |
| PO-08 | Jeweller |
| PO-09 | Potion seller |
| PO-10 | Spellbook keeper |
| PO-11 | Master smith |
| PO-12 | Tavern keeper |

## Made with PixelLab, besides the monsters

### Props that move: 7

| No. | What | How it moves |
|---|---|---|
| MV-01 | Demon portal | the red fire turns inside the ring. **Drawn** ✓ |
| MV-02 | Fire cauldron | a horned black rock bowl with chains, for Ashenfall; the red fire burns. **Drawn** ✓ |
| MV-03 | Brazier | an iron fire bowl; the flames burn. Coloured green, red or purple by the game |
| MV-04 | Fountain | the market's fountain; the water runs and splashes |
| MV-05 | Royal banner on a pole | dark red with the gold tree; waves in the wind |
| MV-06 | Bandits' banner | torn black cloth with two daggers; waves in the wind |
| MV-07 | Orc war banner | torn dark red cloth with a tusked skull; waves in the wind |

The two that are drawn cost 13 credits, tries included; their frames are in `hero_source/kingdom_moving/`.

The game moves these by itself, for no credits: the lava, the watermill's wheel, the forge's fire and smoke, and everything that glows (crystals, rune circle, thrones, windows).

### People who walk and talk: 16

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
| PE-13 | City man |
| PE-14 | City woman |
| PE-15 | Old city man |
| PE-16 | Market woman |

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

### Ashenfall: 9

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

All 96 pieces of gear up to level 50, all skills and all outfits are done as well.
