# Next update: seven new things

Asked for by the owner. **Built: autosave, fast travel, guild rank, achievements, collection book with its two icons, the new announcements, the new wheat, birds, and a new set of map signs.** The festivals are being made, the house waits for Codex.

PixelLab credits spent: 7 on the portal and the two icons, 19 on the map signs (18 pictures, one of them drawn twice; up to 22 were approved).

**Birds** (no credits): seven kinds, each living in its own lands, flying over, sitting in trees or on the ground, with their own calls. They take off before anyone comes near and never fly across the hero. `tools/make_birds.py`, `tools/gen_birds_sfx.py`, `scripts/world/birds.gd`.

**Map signs**: painted by PixelLab (`docs/samples/signs`), put together by `tools/make_map_signs.py`. A portal's sign moves aside when a name stands in its place.

| What | PixelLab | VARCO Sound | Codex |
|---|---|---|---|
| Autosave | 0 | 0 | |
| Fast travel: the portals | 3 spent | 0 | |
| Your guild rank | 0 | 0 | |
| Achievements | 0 | 0 | 62 pictures: 8 medals and 54 icons |
| Collection book: icons for Greenfield and Trophies | 4 spent | 0 | 1 picture |
| Festivals and seasonal events | **approved: up to 46**, 20 spent on the decorations and season signs | 200, spent: the song is made | 21 pictures |
| Your own house | 0 | 0 | 20 pictures |
| New announcements, one design for each land and each kind | 0 | 0 | |
| Birds, wheat | 0 | 0 | |
| New map signs | 19 spent | 0 | |
| **All together, without the festivals** | **26 spent** | **50 spent** (the portals' whoosh) | **104 pictures** (`CODEX_ASSETS_PROMPT_8.md`, sections 1 to 3, painted; `CODEX_ASSETS_PROMPT_9.md`) |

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

A new tab in the character window, with a picture, what to do, how far you are and a small reward. Codex paints eight medals, one for each kind, and an icon for each achievement. 54: the important ones, and nine secrets that stay hidden until they are earned (`ACHIEVEMENTS.md`).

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

**How long.** A day and a night in the game last about 21 minutes (16 of day, 5 of night). A festival goes on from 8 in the morning until midnight, which is about 15 minutes of play, and comes at the end of every week of the game, about every two and a half hours; sleeping brings it sooner. The same festival returns after four weeks, about ten hours of play. The clock stands still in menus and conversations.

**Achievements.** One for each festival (300 gold), and one for all four (1,500 gold). They are written, but hidden together with everything else until `Festival.OPEN` is true.

**Made so far** (`docs/samples/festival_*.jpg`, `scripts/world/festival.gd`, `data/festivals.json`): the 12 decorations and four season signs by PixelLab for 20 credits; petals, fireworks, leaves, snow in the air and on the ground, and the lights, in code. The maypole's ribbons move in code (no credits). Four people of the city dance alone (8 credits) and three pairs of villagers with each other (9 credits): Corin and Tansy, Bram and Wenna, Hale and Pell. 37 of the 46 credits are spent. **Still to come:** the contests, the stall, the fight with the straw king (the Cursed Scarecrow's moves), Valedorn's market, the two songs in turns (`docs/samples/music/`), and Codex's 26 pictures.

**A dance of its own for each festival** (asked for; waits for the owner's yes, nothing of it is drawn):

| Festival | The four who dance alone | The three pairs |
|---|---|---|
| The Flower Dance | the Ribbon Dance: each holds a ribbon of the maypole and skips around it | hand in hand in a circle, flowers in their hair |
| Crown Night | the Fire Leap: high jumps, turns and a tambourine around the fire | fast spins, arms linked, clapping over their heads |
| The Harvest Feast | the Straw Stomp: the four dances that exist now (kicks, claps, skirts) | arm in arm in a reel, stamping their boots |
| The Night of Lanterns | the Lantern Waltz: slow steps, a glowing lantern held up | a slow, close waltz with a long turn |

Three new sets for four people, 2 credits a dance: 24. Three pairs in four dances, 2 credits a dance and 1 for taking hold: 36. **Together about 60, at most 80 credits.**

## 7. The villagers of Ashbrook in the look of the city

The nine villagers (Mira, Bram, Elder Osric, Hale, Wenna, Corin, Pell, Tansy, Brannoc) are drawn smaller and coarser than the people of Valedorn: 2 picture dots for each dot of the game, the city 3.2. They are to be drawn again like the city's people, with the same face, hair and clothes as on their portraits, so that everybody still knows them. Two drawings of each to choose from: 18 credits. Standing, walking and their own habit from every side: about 14 credits each, as for the last people of the city. **Together about 145, at most 180 credits.** Waits for the owner's yes. The pairs dance in the new look, so the villagers come first.

## 7. Your own house

A run-down house in the city to buy with gold and improve twice: a storage trunk, a bed, a work table, a shelf for the boss trophies. Waits for Codex.
