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

About ten times the size of Greenfield: the city alone is as big as Greenfield, and each of the five lands is about twice as big. Its west edge joins the east edge of Greenfield: the king's road runs from Ashbrook's east gate to the border, and the tax collectors walk it. Each land is its own download, fetched when the hero first walks there. A sample of the layout: `docs/samples/kingdom_big_layout.png` (drawn by `tools/kingdom_sample.py`; not in the game).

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

Every land has five places, five kinds of monsters, a mini-boss and a boss; the last land has only its boss, the Forgotten King. The full list, with each monster's level, health and strength and every prop to be drawn, is in `docs/KINGDOM_ART_LIST.md` (written by `tools/kingdom_list.py`).

| Land | Level | Looks like | Boss |
|---|---|---|---|
| Royal Fields | 30–34 | Gold wheat, stone bridges, windmills | Bandit Captain (34) |
| Ironridge | 34–38 | Grey cliffs, snow on top, mine rails | Ironhide Troll Chief (38) |
| Shadowfen | 38–42 | Green fog, black water, sunken temples | The Swamp Wraith (42) |
| Ashenfall | 42–46 | Black rock, lava, burnt fortresses | The Flame Tyrant (46) |
| Forgotten Crownlands | 46–50 | White ruins, broken statues, purple light | The Forgotten King (50) |

There are monsters for every level from 30 to 50. A land keeps its level; it does not grow with the hero.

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

Each step ends with a version you can play and check. Codex paints 112 props, chests, grounds, buildings, rooms, furniture and portraits that are missing (`docs/CODEX_ASSETS_PROMPT_6.md`); much of Greenfield's art is used again. PixelLab makes the monsters, people, the seven props that move (portal, cauldron, brazier, fountain, three banners), attack effects, item pictures, menus and things to gather. The credit numbers are rough guesses for PixelLab, added up from the art list. You get an exact number, and samples, before each step.

| Step | What you get | Credits, roughly |
|---|---|---|
| 1. Samples | Fifteen paintings by Codex (**done and approved**), then one monster per land | 10 |
| 2. Royal Fields | The first big land, seven monsters with its boss, quests from 30 | 115 |
| 3. The city, outside | Streets, castle front, market, houses, fountain, banners, new people walking about | 115 |
| 4. Inside | Castle rooms, shops, guild, tavern, cells, the king and the shopkeepers | 170 |
| 5. Ironridge | One land, seven monsters with its boss | 110 |
| 6. Shadowfen and the escape | One land, seven monsters with its boss, the truth | 115 |
| 7. Ashenfall | One land, seven monsters with its boss, the portal and the cauldron | 120 |
| 8. The Forgotten Crownlands and the ending | One land, six monsters with the last boss, the three endings | 95 |
| **All together** | | **about 850, at most 1060** |

## To decide before step 1

1. Is the hero's mother the queen's maid, as above, or the queen herself in hiding?
2. Is the king the hero's father, or an uncle who took the throne?
3. Is the city built in the same dark wood and stone as Ashbrook, or in brighter white stone?
