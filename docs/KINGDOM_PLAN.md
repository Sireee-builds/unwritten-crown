# The Kingdom of Valedorn: plan for the next map

Nothing here is built yet. Greenfield carries the hero from level 1 to 30. Valedorn takes over from 30 to 50, on one big map: the city in the middle, a different land on every side.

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

About twice the size of Greenfield. Its west edge joins the east edge of Greenfield: the king's road runs from Ashbrook's east gate to the border, and the tax collectors walk it. A sample of the layout: `docs/samples/kingdom_layout.png` (drawn by `tools/kingdom_sample.py`; not in the game).

```
                 ASHENFALL (43-47)
              volcanoes, ash, lava rivers
                         |
 ROYAL FIELDS (30-33) --- VALEDORN --- IRONRIDGE (33-37)
 farms, mills, the        the city     mountains, mines
 road from Ashbrook      |                    .
                         |                    .
                 SHADOWFEN (37-41)     THE FORGOTTEN CROWNLANDS (47-50)
                 swamp, dead trees     ruins, opened late by a story quest
```

### Lands and monsters

| Land | Level | Looks like | Monsters | Boss |
|---|---|---|---|---|
| Royal Fields | 30–33 | Gold wheat, stone bridges, windmills | Bandit, Bandit Archer, Field Hound | Bandit Captain |
| Ironridge | 33–37 | Grey cliffs, snow on top, mine rails | Rock Beetle, Mountain Wolf, Orc Fighter, Mountain Troll | Ironhide Troll Chief |
| Shadowfen | 37–41 | Green fog, black water, sunken temples | Swamp Leech, Skeleton Warrior, Undead Knight, Shadow Assassin | The Swamp Wraith |
| Ashenfall | 43–47 | Black rock, lava, burnt fortresses | Ember Slime, Fire Wolf, Lava Golem, Infernal Knight | The Flame Tyrant |
| Forgotten Crownlands | 47–50 | White ruins, broken statues, purple light | Ancient Guardian, Corrupted Knight, Fallen Champion | The Forgotten King |

Levels 41 to 43 are played in the city and at home, after the truth comes out.

## The city

Stone walls and gates like Ashbrook's, only much larger. They stay open at night, because a city has a watch.

| Place | You can go inside | What it is for |
|---|---|---|
| The castle | Throne room, dining hall, long gallery, royal chambers, cells | Main story, royal quests, the king and his court |
| Market square | Open air, stalls | Sell loot, buy food, hear rumours |
| Robe maker | Yes | Robes and cloaks for the mage |
| Spellbook shop | Yes | Spellbooks |
| Jeweller | Yes | Rings and charms |
| Potion shop | Yes | Stronger potions, antidotes |
| Great forge | Yes | Improve gear up to a higher level |
| Adventurers Guild | Yes | Hunting contracts, guild rank |
| The tavern | Yes | A bed for the night, evening quests, gossip |
| Houses | Some | Villagers with small quests, later a home of your own |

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

Each step ends with a version you can play and check. The credit numbers are rough guesses for PixelLab. You get an exact number, and samples, before each step.

| Step | What you get | Credits, roughly |
|---|---|---|
| 1. Samples | One picture each of the city wall, the castle, a shop and one monster per land | 15 |
| 2. The city, outside | Walls, gates, streets, castle front, market, houses, people walking about | 150 |
| 3. Inside | Castle rooms, shops, guild, tavern, cells, the king and the shopkeepers | 200 |
| 4. Royal Fields and Ironridge | Two lands, seven monsters, two bosses, quests 30–37 | 250 |
| 5. Shadowfen and the escape | One land, four monsters, one boss, quests 37–41, the truth | 160 |
| 6. Ashenfall | One land, four monsters, one boss, quests 43–47 | 160 |
| 7. The Forgotten Crownlands and the ending | One land, three monsters, the last boss, the three endings | 170 |
| **All together** | | **about 1,100** |

The level 10 outfits and the later spells of the Archmage and the Necromancer are separate, and are better done before step 4, because the monsters there expect them.

## To decide before step 1

1. Is the hero's mother the queen's maid, as above, or the queen herself in hiding?
2. Is the king the hero's father, or an uncle who took the throne?
3. Is the city built in the same dark wood and stone as Ashbrook, or in brighter white stone?
