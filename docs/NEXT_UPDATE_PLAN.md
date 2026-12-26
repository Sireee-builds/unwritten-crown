# Next update: seven new things

Asked for by the owner. **Built: autosave, fast travel, guild rank, achievements, collection book with its two icons, the new announcements, the new wheat, birds, and a new set of map signs, festivals, and your own house.** The festivals are being made, the house waits for Codex.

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
| Your own house | 0 | 0 | 20 pictures, done |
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

Six festivals: **two in Ashbrook**, where only the villagers come, and **four on the town square of Valedorn**, where only the city's own people come. Couples dance at every one of them, and nowhere else.

![The calendar](samples/festival_calendar.png)

The village and the city do not share a calendar: each has its own festivals, on its own days, and nothing of the one shows in the other.

| Where | Day of the game | Festival | What it is about | The couples' dance |
|---|---|---|---|---|
| Ashbrook | 20 to 26 | The Flower Dance | the maypole with its ribbons, petals in the air | hand in hand, turning under each other's arm |
| Ashbrook | 80 to 86 | The Harvest Feast | the straw king, long tables, pumpkins | arm in arm in a reel, stamping their boots |
| Valedorn | 35 to 41 | The Blossom Ball | flower arches around the fountain | a slow, elegant ball dance with a bow |
| Valedorn | 65 to 71 | Crown Night | a big fire, and fireworks after dark | fast spins, clapping over their heads |
| Valedorn | 95 to 101 | The Apple Fair | a tub of apples, pumpkins, falling leaves | a merry hopping dance, kicking their legs |
| Valedorn | 125 to 131 | The Night of Lanterns | the lit tree, lanterns, snow | a slow, close waltz |

**How often.** In Ashbrook one every 60 days, the first on day 20. In Valedorn one every 30 days, the first on day 35. Then they come again in the same order. Sleeping brings the next one sooner.

**How long.** A festival lasts a week, 7 days of the game. They dance every day from noon until half past eleven at night; in the morning shops and quests are as always. The day before, and on the first and the last day, a line at the top of the screen tells about it.

**The timers.** The character window shows for Ashbrook and for Valedorn which festival is next and in how many days and hours of the game, and while one is on, how long it still lasts.

**Nobody pops up.** At noon everybody walks to the square from where they are, on their own, and stands around it. A couple walks to its place, they face each other, take hands and only then begin to dance. Between two dances they let go and rest. At night they walk home. Whoever comes from far away walks into the picture from outside. Hale, whose farm lies outside the wall, sleeps at the forge as long as the festival lasts. No visitors and no trader come to Ashbrook then.

**Achievements.** One for each of the six festivals (450 gold), and one for all six (2,300 gold).

**PixelLab.** The 80 credits approved for the dances are spent: six couples taking hands (6), their 18 dances (36), three dances each for the four who dance alone (24), and the fast dance of Crown Night drawn a second time, because the first had flames painted over the people (14). From the 46 credits approved before: 39 spent, the last 2 for the new bonfire, whose flames now rise out of the logs.

**On the test link** there is a festival every other day, for one day, in both places, so that all six can be seen within a week of the game.

**The songs** take turns: each festival has the other one than the festival before it. **Still to come:** the stall.

### The contests

**Built** (`scripts/world/contests.gd`, `data/contests.json`). While one is played, the map, the hero's panel, the quests and the menu buttons are put away. In the village and on the square, signs at the edge of the screen show the way instead.

One contest for each festival, each played in another way, each about a minute long.

| Festival | Contest | What you do | Gold medal | Prize |
|---|---|---|---|---|
| The Flower Dance | Blossom Hunt | Fresh blossoms lie all over the village. Gather as many as you can and bring them to the maypole before the time is up. | 12 blossoms in 90 seconds | Flower Wreath |
| The Harvest Feast | The Straw King | After dark he climbs down from his pole. Fight him on the square while the villagers step back to the edge. He is as strong as you are. | beat him without falling | Straw Crown |
| The Blossom Ball | The Ball Dance | Arrows come in time with the music. Step the right way at the right moment. | 18 of 20 steps | Silver Mask |
| Crown Night | Fireworks | Rockets climb into the sky. Press when one is inside the ring, and it bursts. | 9 of 10 rockets | Sun Brooch |
| The Apple Fair | Apple Bobbing | Apples bob up and sink again. Grab the red ones, leave the green ones: they cost you time. | 10 red apples in 45 seconds | Golden Apple |
| The Night of Lanterns | Light the Lanterns | Eight dark lanterns stand around the square. Light them all with one candle before it burns down. The wind blows, so do not dawdle. | all 8 before a third of the candle is left | Star Lantern |

- **Where:** somebody on the square who is not dancing runs it. Walk up, press E, read the rules on one page, start. It is open whenever they dance, from noon until half past eleven at night. The Straw King comes only after dark.
- **How often:** as often as one likes. Gold is paid once a day for the best medal of the day. The Straw King comes once in each festival.
- **Gold:** bronze 4, silver 7 and gold 10 times your level, so it is worth it at level 5 and at level 80.
- **The prize:** for the first gold medal in that contest. Nothing to wear, so it never takes the place of better gear: it stands in the collection book and gives a small bonus for good.
- **On a phone:** walking and one button, or four large arrows for the dance. Nothing needs a keyboard.
- **Leaving:** Escape or the X ends it at any time. Nothing is lost.
- **Who runs them:** Mira (Blossom Hunt), the Elder (Straw King), Jory Pennywhistle (Ball Dance), Old Fennimore (Fireworks), Dorrit (Apple Bobbing), Goody Marrable (Lanterns).
- **Drawings:** PixelLab, about 45 credits: tub, arrows, ring, rocket, bursts, splash, candle, and the Straw King as a figure of his own with seven movements (design C, chosen by the owner). `tools/make_contest_play.py`, `tools/make_contest_art.py`, `tools/make_straw_king.py`.

## 7. The villagers of Ashbrook in the look of the city

Approved (at most 180 credits), and the drawings are chosen: Mira B, Bram B, Osric B, Hale B, Wenna A, Corin A, Pell A, Tansy B, Brannoc A. They are drawn from every side and get the same movements as the city's people: standing, walking, and a habit of their own.

## 8. Your own house

**Built** (`scripts/world/own_house.gd`). A run-down house west of the town square, with a board before it. It costs 4,000 gold; repairing it costs 8,000 and making it fine 15,000, both at the desk inside.

| | What is in it |
|---|---|
| Bought | a bed that costs nothing, a storage trunk, a table with the builder's plans |
| Repaired | a fire, a good bed (after a night in it 15% more experience for 10 minutes), a desk, an arm chair, books |
| Fine | carved beams, a stone floor, and the shelf with a trophy of every great boss you have beaten |

The house, its trunk and its shelf are saved with the hero. Things a quest still asks for cannot be put into the trunk.

## 9. Small things of the same update

- **Festival food:** two things to taste at every festival, sold at its tables and stalls only. They give back half of your HP or MP (`tools/make_items.py`).
- **A painting opens every festival** the first time you come to the square while it is held, and every ending of the story has its own.
- **An arrow folds the row of menu buttons away**, on phones and computers. The keys go on working.
- **Skill presets:** four of them on the Character tab. A preset keeps where each skill lies; it does not change what you have learned.
