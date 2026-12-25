# The Kingdom of Valedorn: plan for the next map

Nothing here is built yet. **A plan to stretch it from level 50 to level 80 waits for approval: `LEVEL_80_PLAN.md`.** The levels below are still the old ones. Greenfield carries the hero from level 1 to 30. Valedorn takes over from 30 to 50, on one big map: the city in the middle, a different land on every side.

## The story

| Level | What happens | What the player knows |
|---|---|---|
| 1–30 | Ashbrook. The king's men ask about a person of the hero's age. | Something is hidden. Nobody says what. |
| 30 | The east road opens and a letter comes from the king. | The mother says: "Look at the paintings." |
| 31–37 | The hero makes a name in the city, dines with the king, finds a painting turned to the wall. | The woman in it holds a child, wrapped in the blanket from the box. |
| 38 | Arrested at night. Escape from the cell before sunrise. | Someone at court knows who the hero is. |
| 40 | Home again. The mother tells the truth. | **The hero is the lost heir.** Mira was the queen's maid. She carried the child out in the winter of the long snow and raised it as her own. |
| 41–47 | The lands around the city have to be won over. | A name alone is worth nothing. |
| 48 | The Forgotten King, who took the first crown from its altar. | The crown was once given by the people, not inherited. |
| 50 | The ending, chosen by the player: wear the crown, share it, or break it. | |

This changes one line of the first design document, which said the hero is *not* of royal blood. The question at its heart stays: does somebody deserve to rule because of their family, or because of what they do?

Clues already in the game: the red cloth in the cart, the nameless grave, the captain's log, the box by the river, the empty grave, and the gold thread in Wenna's cloak.

## The map

The city stands in the middle, and each of the five lands around it is several times larger than the city. Its west edge joins the east edge of Greenfield: the king's road runs from Ashbrook's east gate to the border, and the tax collectors walk it. The hero walks from one land into the next without a loading screen; on the web the far lands are fetched in the background. **It is one single map: the city in the middle, and the lands touch and grow into each other.** The newest sample: `docs/samples/kingdom_one_map.jpg`, up close in `kingdom_one_map_close.jpg` (drawn by `tools/kingdom_one_map.py`). What moves there: `docs/samples/kingdom_moving.gif`. The lands are about two and a half times larger than on the first sample, so that monsters stand far apart: roaming ones at least 440 game pixels from each other, in camps about 330 or more, while the screen shows 640. **Paths** exist in the city, on the king's road and on the farm lanes only. **Ironridge** is a mountain with rock faces all around and four steps up to the peak, climbed by stairs cut into the rock (`docs/samples/kingdom_stairs.jpg`). **Around the city** lies about 780 game pixels of green country on every side, with farms, a road out of each gate and a last guard post where the next land begins (`docs/samples/kingdom_gates.jpg`); the map is 12020 x 9360. Lava, rivers and waterfalls move (`assets/environments/kingdom/flow`, packed by `tools/pack_kingdom_flow.py`). What everybody says: `docs/KINGDOM_DIALOGUE.md` (from `data/npcs/kingdom.json`). An older sample of the layout: `docs/samples/kingdom_big_layout.png` (drawn by `tools/kingdom_sample.py`; not in the game).

```
                 ASHENFALL (42-46)
              volcanoes, ash, lava rivers
                         |
 ROYAL FIELDS (30-34) --- VALEDORN --- IRONRIDGE (34-38)
 farms, mills, the        the city     mountains, mines
 road from Ashbrook      |                    .
                         |                    .
                 SHADOWFEN (38-42)     THE FORGOTTEN CROWNLANDS (46-50)
                 swamp, dead trees     ruins, opened late by a story quest
```

### Lands and monsters

Every land has five places, five kinds of monsters, a mini-boss and a boss; the last land has only its boss, the Forgotten King. The full list, with each monster's level, health and strength and every prop to be drawn, is in `docs/KINGDOM_ART_LIST.md` (written by `tools/kingdom_list.py`); the chosen designs with all their animations are in `docs/KINGDOM_MONSTERS.md`.

| Land | Level | Looks like | Boss |
|---|---|---|---|
| Royal Fields | 30–34 | Gold wheat, stone bridges, windmills | Bandit Captain (34) |
| Ironridge | 34–38 | Grey cliffs, snow on top, mine rails | Ironhide Troll Chief (38) |
| Shadowfen | 38–42 | Green fog, black water, sunken temples | The Swamp Wraith (42) |
| The Scorchlands (was Ashenfall) | 42–46 | Black rock, lava, burnt fortresses | The Flame Tyrant (46) |
| Forgotten Crownlands | 46–50 | White ruins, broken statues, purple light | The Forgotten King (50) |

There are monsters for every level from 30 to 50. A land keeps its level; it does not grow with the hero.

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
| Great forge | Yes | Improve gear up to a higher level |
| Adventurers Guild | Yes | Hunting contracts, guild rank; later eight adventurers to hire (`GUILD_PLAN.md`) |
| The tavern | Yes | A bed for the night, evening quests, gossip |
| Houses | Some | Villagers with small quests, later a home of your own |

### Inside the castle

A picture of it: `docs/samples/castle_layout.png` (drawn by `tools/castle_plan.py`).

- The front door leads into a long **hallway**. Straight ahead is the **throne room**, the main room.
- Two rooms on the left: the **war room** and the **guards' room**. Two on the right: the **royal chapel** and the **treasury**.
- Stairs beside the throne room's door go up to the dining hall, the long gallery and the king's bedroom, and down to the prison cells. The upper floor uses the hallway again, with a blue carpet.
- **Guards**, with the royal guard we already have: two at the front door, two at the throne room's door, two beside the throne, two walking up and down the hallway, one each at the treasury, the gallery and the cells. They stand, look around, walk their rounds and change places. They stop anyone who goes where they may not: some rooms open only with a quest or a higher name in the city.

**The two prisoners** in the cells, for the quest "The Cell Below" (38):

- **The old knight** was in the queen's guard and has been locked up since the winter of the long snow. He knows the hero's face at once: he helped Mira carry the child out. He gives the first real hint of the truth.
- **The young thief** was caught in the treasury. She opens the hero's cell with a hairpin and knows the way out, and wants to come along. Free her or leave her: later she stands in the tavern, or she does not.

## Life in the city

Everyone in the city behaves like the people of Ashbrook: a round of places to go in the day, their own house, walking around each other, stopping to talk with each other, shopping, sitting in the tavern in the evening, going home at night. Each has a standing animation, walks in every direction and has one habit of their own.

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

- **When:** at random, about every 15 to 25 minutes of play, on one random side. Never during a story scene, a boss fight or inside a building, and only from lands the hero is already strong enough for. The first one comes at the west gate, soon after the hero reaches the city.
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
2. **Reputation.** Quests raise your name in the city: Stranger, Known, Trusted, Friend of the Crown, Hero of Valedorn. Higher names open shops, rooms and quests.
3. **Guild contracts.** Small hunting quests that change every day.
4. **Evening quests**, as in Ashbrook: some people only talk in the tavern after dark, some monsters only come at night.
5. **Who you really are.** From level 40, people in the city treat you differently, and the royal guards do too.
6. **The ending**, with three choices.

## Quests

Nine main quests are already listed in the game under Quests, Upcoming, and open with this map: The Gates of Valedorn (30), A Name in the Guild Book (31), The King's Table (34), The Long Gallery (36), The Cell Below (38), The Unwritten Name (40), Five Banners (44), The Forgotten King (48), The Unwritten Crown (50). Around them come about 20 smaller ones: four in each land, and guild contracts.

## Building it, step by step

Each step ends with a version you can play and check. Codex has painted 112 pictures and has 87 to go: monster drops, things to gather, crests, marks and badges, the castle's hallway and four more rooms, their furniture, and the portraits of the trader and two prisoners (`docs/CODEX_ASSETS_PROMPT_7.md`). Much of Greenfield's art is used again. PixelLab makes the monsters, the effects for all their attacks, the people, the prisoners, the props that move, the trader's wagon and horse, and the map, boss bar and story pictures. The credit numbers are rough guesses for PixelLab, added up from the art list. You get an exact number, and samples, before each step.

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

1. Is the hero's mother the queen's maid, as above, or the queen herself in hiding?
2. Is the king the hero's father, or an uncle who took the throne?
3. Is the city built in the same dark wood and stone as Ashbrook, or in brighter white stone?
