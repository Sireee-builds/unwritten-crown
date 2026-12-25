# The Kingdom of Valedorn: plan for the next map

The map, its people, shops, monsters and all 51 quests are in the game (`KINGDOM_QUESTS.md`). So are the attacks on the gates, the travelling trader, the visitors in Ashbrook, the name in the city and the guild's daily contracts. Still to come: the loading and ending pictures (`CODEX_ASSETS_PROMPT_8.md`) and the eight adventurers (`GUILD_PLAN.md`). The highest level is 80 now (`LEVEL_80_PLAN.md`). Greenfield carries the hero from level 1 to 30. Valedorn takes over from 30 to 80, on one big map: the city in the middle, a different land on every side.

## The story

| Level | What happens | What the player knows |
|---|---|---|
| 1–30 | Ashbrook. The king's men ask about a person of the hero's age. | Something is hidden. Nobody says what. |
| 30 | The east road opens and a letter comes from the king. | The mother says: "Look at the paintings." |
| 33–45 | The hero makes a name in the city, dines with the king, finds a painting turned to the wall. | The woman in it holds a child, wrapped in the blanket from the box. |
| 50 | Arrested at night. Escape from the cell before sunrise. | Someone at court knows who the hero is. |
| 55 | Home again. The mother tells the truth. | **The hero is the lost heir, and the child in the painting.** Queen Elowen was the mother and King Edric is the father. Mira was the queen's maid. She carried the child out in the winter of the long snow and raised it as her own. The king was told that the child had died. |
| 60–69 | The lands around the city have to be won over. | A name alone is worth nothing. |
| 72–75 | The purple gate opens for one family only. The old stones tell of the first crown. | The crown was once given by the people, not inherited. |
| 79 | The Forgotten King, who took the first crown and still wears it. | |
| 80 | **The last quest is for King Edric.** The hero brings him the first crown. He turns the painting round with his own hands, stands beside the hero in the long gallery, and opens the doors to everyone the hero ever helped. Then the player chooses: wear the crown, share it, or break it. | |

This changes one line of the first design document, which said the hero is *not* of royal blood. The question at its heart stays: does somebody deserve to rule because of their family, or because of what they do?

Clues already in the game: the red cloth in the cart, the nameless grave, the captain's log, the box by the river, the empty grave, and the gold thread in Wenna's cloak.

## The map

The city stands in the middle, and each of the five lands around it is several times larger than the city. Its west edge joins the east edge of Greenfield: the king's road runs from Ashbrook's east gate to the border, and the tax collectors walk it. **The way is open at any level**: nobody is turned back, but the beasts there start at level 30, and everything in the shops costs more. The hero walks from one land into the next without a loading screen; on the web the far lands are fetched in the background. **It is one single map: the city in the middle, and the lands touch and grow into each other.** The newest sample: `docs/samples/kingdom_one_map.jpg`, up close in `kingdom_one_map_close.jpg` (drawn by `tools/kingdom_one_map.py`). What moves there: `docs/samples/kingdom_moving.gif`. The lands are about two and a half times larger than on the first sample, so that monsters stand far apart: roaming ones at least 440 game pixels from each other, in camps about 330 or more, while the screen shows 640. **Paths** exist in the city, on the king's road and on the farm lanes only. **Ironridge** is a mountain with rock faces all around and four steps up to the peak, climbed by stairs cut into the rock (`docs/samples/kingdom_stairs.jpg`). **Around the city** lies about 780 game pixels of green country on every side, with farms, a road out of each gate and a last guard post where the next land begins (`docs/samples/kingdom_gates.jpg`); the map is 12020 x 9360. Lava, rivers and waterfalls move (`assets/environments/kingdom/flow`, packed by `tools/pack_kingdom_flow.py`). What everybody says: `docs/KINGDOM_DIALOGUE.md` (from `data/npcs/kingdom.json`). An older sample of the layout: `docs/samples/kingdom_big_layout.png` (drawn by `tools/kingdom_sample.py`; not in the game).

```
                 SCORCHLANDS (60-70)
              volcanoes, ash, lava rivers
                         |
 ROYAL FIELDS (30-40) --- VALEDORN --- IRONRIDGE (40-50)
 farms, mills, the        the city     mountains, mines
 road from Ashbrook      |                    .
                         |                    .
                 SHADOWFEN (50-60)     THE FORGOTTEN CROWNLANDS (70-80)
                 swamp, dead trees     ruins, opened late by a story quest
```

### Lands and monsters

Every land has five places, five kinds of monsters, a mini-boss and a boss; the last land has only its boss, the Forgotten King. The full list, with each monster's level, health and strength and every prop to be drawn, is in `docs/KINGDOM_ART_LIST.md` (written by `tools/kingdom_list.py`); the chosen designs with all their animations are in `docs/KINGDOM_MONSTERS.md`.

| Land | Level | Looks like | Boss |
|---|---|---|---|
| Royal Fields | 30–40 | Gold wheat, stone bridges, windmills | Bandit Captain (40) |
| Ironridge | 40–50 | Grey cliffs, snow on top, mine rails | Ironhide Troll Chief (50) |
| Shadowfen | 50–60 | Green fog, black water, sunken temples | The Swamp Wraith (60) |
| The Scorchlands (was Ashenfall) | 60–70 | Black rock, lava, burnt fortresses | The Flame Tyrant (70) |
| Forgotten Crownlands | 70–80 | White ruins, broken statues, purple light | The Forgotten King (80) |

There are monsters for every level from 30 to 80. A land keeps its level; it does not grow with the hero.


## Going inside (built)

Eight doors open in the city: the Great Forge, Fenwick's Potions, Duvall's Robes, Bellandi's Jewels, Quill's Spellbooks, the Gilded Goose, the Adventurers Guild and the castle (`scripts/world/city_rooms.gd`; what the shops sell: `Shop.CITY`).

- The keeper is behind the counter whenever the hero comes in, and goes back to their own day afterwards.
- Plain pieces are bought, better ones are made from what the monsters drop: three sets around the hero's level. The forge has all eight kinds and improves them; robes, jewels and books are also sold by their own shops. What Ashbrook sells too costs half as much again.
- At the Goose one eats and can sleep for 40 gold.
- **The rooms of a castle floor lie open to each other**: from the hallway one sees into the rooms on both sides and walks in without the screen going dark; the camera glides over. The throne room and both stairs are behind doors that open when the hero comes near (`tools/make_castle_doors.py`, `scripts/world/castle_door.gd`).
- The castle has thirteen rooms: a long hallway leads to the throne room, war room, guards' room, chapel, treasury and cells; the stairs go up to a second hallway with the king's chamber, dining hall, gallery, library and council chamber. The king and his people are inside only while they are not out in the city.
- Ordinary houses cannot be entered.

## The city

Stone walls and gates like Ashbrook's, only much larger. They close in the evening and open in the morning, like Ashbrook's.

| Place | You can go inside | What it is for |
|---|---|---|
| The castle | Ten rooms, see below | Main story, royal quests, the king and his court |
| Market square | Open air, stalls | Sell loot, buy food, hear rumours |
| Robe maker | Yes | Robes and cloaks for the mage |
| Spellbook shop | Yes | Spellbooks |
| Jeweller | Yes | Rings and charms |
| Potion shop | Yes | Stronger potions, antidotes |
| Great forge | Yes | Everything above level 30: plain pieces to buy, better ones made from what the monsters drop. Brannoc in Ashbrook stops at level 30. Prices are half as high again |
| Adventurers Guild | Yes | Hunting contracts, guild rank; later eight adventurers to hire (`GUILD_PLAN.md`) |
| The tavern | Yes | A bed for the night, evening quests, gossip |
| Houses | Some | Villagers with small quests, later a home of your own |

### Inside the castle

A picture of it: `docs/samples/castle_layout.png` (drawn by `tools/castle_plan.py`).

- The front door leads into a long **hallway**. Straight ahead is the **throne room**, the main room.
- Two rooms on the left: the **war room** and the **guards' room**. Two on the right: the **royal chapel** and the **treasury**.
- Stairs beside the throne room's door go up to the dining hall, the long gallery and the king's bedroom, and down to the prison cells. The upper floor uses the hallway again, with a blue carpet.
- **Guards**, with the royal guard we already have: two at the front door, two at the throne room's door, two beside the throne, two walking up and down the hallway, one each at the treasury, the gallery and the cells. They stand, look around, walk their rounds and change places. They stop anyone who goes where they may not: some rooms open only with a quest or a higher name in the city.

**The two prisoners** in the cells, for the quest "The Cell Below" (50):

- **The old knight** was in the queen's guard and has been locked up since the winter of the long snow. He knows the hero's face at once: he helped Mira carry the child out. He gives the first real hint of the truth.
- **The young thief** was caught in the treasury. She opens the hero's cell with a hairpin and knows the way out, and wants to come along. Free her or leave her: later she stands in the tavern, or she does not.

## Life in the city

Everyone in the city behaves like the people of Ashbrook: a round of places to go in the day, their own house, walking around each other, stopping to talk with each other, shopping, sitting in the tavern in the evening, going home at night. Each has a standing animation, walks in every direction and has one habit of their own.

- **Who is there now.** 83 people: 34 in uniform and 49 others. No drawing is worn by more than two citizens, and those two have different clothes, hair and skin and live far apart, one in the city and one in the country (`tools/people_dress.py`). The guards of a gate wear the same uniform on purpose. 28 more people are written, with their words and quests, but stay away until there are drawings for them: Wilmot, Annis, Philippa Marsh, Barnaby Stitch, Gareth Pike, Lord Percival Vance, Rosalind Ferrow, Sir Eustace Pell, Clemence, Yusra, Barnabus Bell, Miss Adeline Prewitt, Wick, Rafe Mortar, Nell Suds, Doctor Emeric Lowe, Crispin, Tamsin Reed, Joan Harper, Ned Barrow, Silas Moor, Hamo Staves, Felix Arden, Pip, Grandmother Odile, Brother Tam, Vesna Rook, Gaffer Tull.
- **They talk.** `data/npcs/kingdom_talk.json`: chats that fit the hour and the place, buying at the stalls with the goods shown, greetings in passing with an answer, stall keepers who call out, a bard who sings while people stop to listen, and a word for the hero that changes with the level. The last 24 chats do not come back soon.
- **The monsters are in.** All 34 kinds live in their lands, 259 of them in 92 places (`tools/kingdom_zones.py`). They wake when the hero comes near and never appear in sight. Scarecrows walk by night only. On the web their pictures are a download of their own, after the kingdom's.
- **No small rocks.** `rock_small` and `rock` are left out of the whole kingdom, because one kept bumping into them (`UNDERFOOT` in `tools/build_kingdom.py`); boulders, cliffs and ore stay.
- **The king leaves his castle.** Once a day he walks from the throne room through the hallway to the castle garden and the market square, with two guards beside him. People step aside and bow, and he says a few words to some of them. Then he goes back. On story days he stays where the story needs him.
- **Visitors in Ashbrook.** Some days two or three city people come down the king's road in the morning, look around, buy at the shop, talk with the villagers and leave before the gates close.

## Attacks on the gates

The city has a gate on each side, and each side looks toward one land. From time to time that land's monsters attack its gate. Whoever helps the guards is rewarded.

| Gate | Monsters from | Its guard | Weapon |
|---|---|---|---|
| West | Royal Fields | young, blond beard, kettle hat, wheat gold and green | spear and round shield |
| North | The Scorchlands | tall woman, soot-black plate with glowing edges | tower shield and axe |
| East | Ironridge | broad, long brown beard, wolf fur, blue-grey plate | two-handed axe |
| South | Shadowfen | hooded woman, silver hair, green cloak and lantern | crossbow |

The drawings: `docs/samples/kingdom_gate_guards.png`, moving: `docs/samples/kingdom_guards_moving.gif`. Four guards of the same kind stand at each gate; at quiet times they stand watch, walk along the wall and talk.

- **When:** at random, about every 15 to 25 minutes of play, on one random side, in the morning or around noon (at night the gates are shut). Never during a story scene, a boss fight or inside a building, and only from lands the hero is already strong enough for: west from level 30, east 42, south 52, north 62. The monsters are as strong as the hero. The first one comes at the west gate, soon after the hero reaches the city.
- **Warning:** a horn sounds, the message "The north gate is under attack!" appears, and the gate is marked on the map. There are two minutes to get there.
- **The fight:** three waves; from the second visit on, sometimes a mini-boss leads the last one. The guards fight beside the hero, each with their own weapon.
- **Guards do not die for good.** A beaten guard kneels down and gets up again after the fight.
- **Reward for helping:** gold, experience and a better name in the city, more for every guard still standing. A chest with a potion, a drop of that land or, seldom, a piece of equipment. Every fifth defence of the same gate brings a special gift from its guards.
- **If nobody helps,** the guards win on their own after a while. Nothing is lost, but there is no reward.

## The travelling trader

- Every few days a trader comes down the king's road to Ashbrook with his **horse and wagon**, a **royal soldier in front and one behind** as bodyguards. The two fight any beast that attacks on the way.
- He stops by the market, opens the side of his wagon and trades until the afternoon. Villagers and visitors come to buy as well. Then he closes it and drives back; he can be followed.
- **You can buy** things the village does not have, different on every visit, and **sell** him your monster drops for a better price than in the shop.
- On other days he stands in the market of Valedorn.
- Ashbrook and the king's road already exist, so he and the visitors can come to the village before the kingdom's map is ready.

## New things to do

1. **Travel** between Ashbrook and Valedorn by the king's road at the east edge of Greenfield, and by signposts you have already visited.
2. **Your name in the city.** Each quest of the kingdom raises it (main story 30 points, others 15), each contract (5) and each gate you defend (8 to 12, and 10 more every fifth time). It stands in the character window.

   | Name | Points | The city's shops ask | Gift |
   |---|---|---|---|
   | Stranger | 0 | the full price | |
   | Known | 100 | 3% less | potions, 1500 gold |
   | Trusted | 300 | 6% less | potions, 2 lucky coins, 3000 gold |
   | Friend of the Crown | 600 | 10% less | potions, 2 phoenix feathers, 4500 gold |
   | Hero of Valedorn | 900 | 15% less | potions, 3 phoenix feathers, 3 star shards, 6000 gold |

   People in the street also greet you differently. No quest, shop or room is locked behind a name.
3. **Guild contracts.** Three hunting contracts for your level, new every day, from the guild master or the board in the guild hall. They begin after "A Name in the Guild Book" (33). One you have taken stays until it is done.
4. **Evening quests**, as in Ashbrook: some people only talk in the tavern after dark, some monsters only come at night.
5. **Who you really are.** From level 55, people in the city treat you differently, and the royal guards do too.
6. **The ending**, with three choices.

## Quests

All 51 quests of the kingdom can be played; `KINGDOM_QUESTS.md` lists what to do in each and what it pays. 16 of them are one line that starts where the village ends, with "A Letter with a Crown" (30): The Gates of Valedorn (30), A Name in the Guild Book (33), The King's Harvest (36), The Captain's Price (39), The King's Table (40), The Long Gallery (45), The Chief under the Ridge (49), The Cell Below (50), The Unwritten Name (55), What the Swamp Kept (59), Five Banners (65), The Tyrant's Throne (69), The Purple Gate (72), The First Crown (75), The Forgotten King (79), The Unwritten Crown (80). The other 35 hang on that line, and 10 quests of the whole kingdom are for the evening. How the last quest ends is hidden in the list until the hero knows who they are. Guild contracts come on top. The full table is in `LEVEL_80_PLAN.md`.

## Building it, step by step

Each step ends with a version you can play and check. Codex has painted all 199 pictures on its list; 60 more wait in `docs/CODEX_ASSETS_PROMPT_8.md`. Much of Greenfield's art is used again. PixelLab makes the monsters, the effects for all their attacks, the people, the prisoners, the props that move, the trader's wagon and horse, and the map, boss bar and story pictures. The credit numbers are rough guesses for PixelLab, added up from the art list. You get an exact number, and samples, before each step.

| Step | What you get | Credits, roughly |
|---|---|---|
| 1. Samples | Codex's 15 samples and the designs of all 34 monsters (**drawn**; their 73 credits are part of the lands below) | |
| 2. Trader and visitors | The trader with his wagon, horse and two bodyguards in Ashbrook, two or three visitors from the city | 80 |
| 3. Royal Fields | The first big land, seven monsters with its boss, their effects and drops, quests from 30 | 110 |
| 4. The city, outside | The four gates with their guards and the attacks on them, streets, castle front, market, houses, fountain, banners, new people walking about, the map | 155 |
| 5. Inside | The castle's ten rooms and its guards, the king and his walk, the two prisoners, shops, guild, tavern | 185 |
| 6. Ironridge | One land, seven monsters with its boss | 110 |
| 7. Shadowfen and the escape | One land, seven monsters with its boss, the truth | 105 |
| 8. The Scorchlands | One land, seven monsters with its boss, the portal and the cauldron | 115 |
| 9. The Forgotten Crownlands and the ending | One land, six monsters with the last boss, the three endings | 110 |
| **All together** | | **about 970, at most 1220** |

## To decide before step 1

1. Decided: the woman who raised the hero is Mira, the queen's maid.
2. Decided: King Edric is the hero's father.
3. Is the city built in the same dark wood and stone as Ashbrook, or in brighter white stone?
