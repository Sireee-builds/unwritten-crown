# Next update: seven new things

Asked for by the owner. **Built: autosave, fast travel, guild rank, achievements, collection book with its two icons, the new announcements, the new wheat, birds, and a new set of map signs.** The festivals wait for a new estimate, the house waits for Codex.

PixelLab credits spent: 7 on the portal and the two icons, 19 on the map signs (18 pictures, one of them drawn twice; up to 22 were approved).

**Birds** (no credits): seven kinds, each living in its own lands, flying over, sitting in trees or on the ground, with their own calls. They take off before anyone comes near and never fly across the hero. `tools/make_birds.py`, `tools/gen_birds_sfx.py`, `scripts/world/birds.gd`.

**Map signs**: painted by PixelLab (`docs/samples/signs`), put together by `tools/make_map_signs.py`. A portal's sign moves aside when a name stands in its place.

| What | PixelLab | VARCO Sound | Codex |
|---|---|---|---|
| Autosave | 0 | 0 | |
| Fast travel: the portals | 3 spent | 0 | |
| Your guild rank | 0 | 0 | |
| Achievements | 0 | 0 | 57 pictures: 8 medals and 49 icons |
| Collection book: icons for Greenfield and Trophies | 4 spent | 0 | 1 picture |
| Festivals and seasonal events | later: a new estimate, with the decorations | 200, spent: the song is made | none |
| Your own house | 0 | 0 | 20 pictures |
| New announcements, one design for each land and each kind | 0 | 0 | |
| Birds, wheat | 0 | 0 | |
| New map signs | 19 spent | 0 | |
| **All together, without the festivals** | **26 spent** | **50 spent** (the portals' whoosh) | **78 pictures** (`CODEX_ASSETS_PROMPT_8.md`, sections 1 to 3) |

## 1. Autosave

Saves to the game's own slot after a quest, a new level, a boss, a new map, sleeping and every few minutes, never in the middle of a fight. A small sign shows it.

## 2. Fast travel: the portals

An old stone portal stands in each part of the world, seven in all. It sleeps until the hero goes there and activates it; from then on one can step from any open portal to any other, for gold. Not during a fight, a gate attack, an escort or a story scene. Walking stays free.

| Portal | Colour of its light | Price to go there  |
|---|---|---|
| Ashbrook | green | 50 gold |
| Valedorn, the city | gold | 50 gold |
| Royal Fields | yellow | 100 gold |
| Ironridge | ice blue | 150 gold |
| Shadowfen | dark green | 200 gold |
| The Scorchlands | red | 250 gold |
| The Forgotten Crownlands | violet | 300 gold |

For comparison: the first quest of the kingdom pays 1,200 gold.

All seven are one drawing by PixelLab (the pointed arch with roots, the owner's choice). The turning light, the flash and the sounds are made in code. Where they stand and what they cost: `data/portals.json`. They are kept off the roads, between trees or stones, and glow only faintly until the hero stands before them. Stepping in sounds different at each: a flute, bells, a harp, ice, bubbles, fire, voices, made in code, over a whoosh by VARCO Sound (50 credits; `tools/gen_portal_sfx.py`).

## 3. Your guild rank

Iron, Bronze, Silver, Gold as in `GUILD_PLAN.md`, with the four badges already painted. Points come from contracts (10, a great one 25) and gate defences (15, and 10 more if no guard falls): Bronze 100, Silver 300, Gold 700. A rank adds 2, 4, 7 or 10% to health, mana, attack and defence. Until the adventurers are drawn, the test for Silver is a strong monster to beat alone instead of the fight against Garrick, and the board shows only your own rank.

## 4. Achievements

A new tab in the character window, with a picture, what to do, how far you are and a small reward. Codex paints eight medals, one for each kind, and an icon for each achievement. 49: the important ones, and nine secrets that stay hidden until they are earned (`ACHIEVEMENTS.md`).

## 5. Collection book

The last tab of the character window: 51 monsters by land with picture, a line about them, how many were beaten and what they leave behind; 17 boss trophies; 11 treasures. Written by `tools/make_collection.py`, which also cuts the pictures out of the monsters' drawings.

## 6. Festivals and seasonal events

A season lasts seven days in the game, and its last day is a festival in Ashbrook and in the market of Valedorn, with stalls that sell things only on that day, a small contest and people who dance.

| Season | Festival | To do |
|---|---|---|
| Spring | The Flower Dance | collect flowers for the maypole |
| Summer | Crown Night | a big fire and fireworks after dark |
| Autumn | The Harvest Feast | bring food to the long table; hunt the straw king |
| Winter | The Night of Lanterns | light the lanterns, remember the winter of the long snow |

**Later, and only after the owner has approved it.** Codex does not paint anything for it: some of it has to move, so all of it is made together. It gets its own estimate then: 12 decorations (flower arch, maypole, fire, flags, pumpkins, long table, straw king, apple tub, lanterns, fir tree, snowman, gift stall), four season signs, the maypole's ribbons waving, 4 citizens who dance, and the festival song from VARCO Sound, which is already made (200 credits, `docs/samples/music/`): two versions that take turns, another one at each festival. The fireworks, falling leaves, petals and snow are made in code, for nothing.

## 7. Your own house

A run-down house in the city to buy with gold and improve twice: a storage trunk, a bed, a work table, a shelf for the boss trophies. Waits for Codex.
