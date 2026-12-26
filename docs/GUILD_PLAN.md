# The Adventurers Guild: plan for a future update

**Done:** the portraits, the figures (design A for all eight, Edda in the slim build of the heroes), their movements and the effects of their 24 skills, and step 2 below. The frames are in `hero_source/guild/frames/`, the effects in `hero_source/guild/effects/`. **Not built yet:** steps 3 to 5. The prices and numbers are first suggestions.

**Also done:** an ultimate for each of the eight (movements in `hero_source/guild/frames`, effects by `tools/make_guild_ultimates.py` and `tools/polish_guild.py` and `tools/polish_guild_2.py`; when each picture shows is in `hero_source/guild/timing.json`), eight different voices with 48 lines and 24 cries. **Written down:** how they fight (one skill at a time, only when it is worth it) and 80 lines for battle, not recorded yet: `docs/GUILD_WORDS.md`.

## The eight adventurers

Eight different people, each with their own class, look and skills. They form two teams of four, but they also go out alone or in pairs.

**Team 1: The Crownless**, a famous team that takes the hard contracts

| No. | Name | Class | Looks like | Attack | Three skills |
|---|---|---|---|---|---|
| 1 | Garrick | Warrior | big man of forty, scarred, short black beard, dented steel and a red scarf | long two-handed sword | **Cleave**: a wide cut around him. **War Cry**: the party hits harder. **Ground Breaker**: a crack in the ground that knocks monsters down |
| 2 | Nyra | Assassin | slim young woman, half mask, short white hair, dark violet leather | two daggers | **Shadow Step**: appears behind a monster. **Poisoned Blades**: damage over time. **Smoke**: monsters lose sight of the party |
| 3 | Liora | Healer | gentle woman of thirty, brown skin, long golden braid, cream and green robe | staff with a small sun | **Mend**: heals one person. **Circle of Light**: heals everybody standing in it. **Second Breath**: gets a fallen friend up again |
| 4 | Kestrel | Archer | lean man of twenty-five, copper hair, feathered cloak, leather armour | longbow | **Split Arrow**: three arrows at once. **Pinning Shot**: holds a monster in place. **Arrow Rain**: arrows over a wide area |

**Team 2: The Lantern Company**, four friends who hunt outside the city and do their own thing

| No. | Name | Class | Looks like | Attack | Three skills |
|---|---|---|---|---|---|
| 5 | Torren | Shield knight | very tall man of fifty, grey beard, heavy blue plate | mace and wide shield | **Shield Wall**: protects the people behind him. **Challenge**: monsters attack him instead. **Shield Bash**: stuns one monster |
| 6 | Halla | Spear dancer | quick woman of twenty-eight, dark skin, shaved sides, bright yellow sash | long spear | **Whirl**: spins the spear around her. **Leap**: jumps down onto a monster. **Flurry**: many fast stabs |
| 7 | Corvin | Storm caller | thin, serious man of thirty-five, long black hair, grey coat with silver thread | lightning from a short wand | **Chain Spark**: jumps from monster to monster. **Storm Cloud**: strikes one place again and again. **Gust**: pushes monsters away |
| 8 | Edda | Alchemist | cheerful red-haired woman with goggles, long wine red coat, a belt full of bottles | throws bottles | **Fire Bottle**: burning ground. **Frost Bottle**: slows monsters. **Brave Brew**: the party moves and attacks faster |

## What they do all day

- **They live in the city.** In the morning they stand at the guild's board and choose a contract. Then they walk out of a gate, alone, as a pair or as a team of four.
- **They really hunt.** You meet them in the lands outside the city, fighting monsters with their own skills. In the evening they come back and sit in the guild hall or the tavern.
- **They mix.** Mostly each team goes together, but Nyra also goes out with Halla, and Torren with Liora.
- **You can help them** when you meet them in a fight. They thank you with a little gold, and that person likes you more.
- **They do not take your reward.** Monsters you hit first still give you everything.
- **They help at the gates** when they are in the city during an attack.
- **They do not die.** A beaten adventurer kneels down and gets up after the fight.

## Hiring them

You talk to them in the guild hall or ask the Guild Master. You can hire **one, two or all four of a team**, depending on what you can pay.

| Party | Price for one day in the game |
|---|---|
| One adventurer | 250 gold |
| Two | 450 gold |
| Four | 800 gold |

- For comparison: the last big quest of Greenfield pays 1,000 gold.
- You may mix people from both teams.
- They follow you, fight on their own and use their skills when it makes sense: Liora heals when somebody is hurt, Torren stands in front.
- Their strength follows your level, a little below your own, so you stay the hero of the fight.
- The day ends at nightfall, or when you send them home. They cannot come into story scenes. Bosses get more health for each person you bring.
- Somebody who is out hunting or already hired cannot be hired until they are back.
- Whoever likes you a lot asks for less, and has a small quest of their own.

## Your rank in the guild

Ashbrook has no ranks. They begin when the Guild Master writes your name into the book (main quest at level 33). Contracts and defending the gates give **rank points**.

| Rank | Badge | How you get it | Extra health, mana, attack and defense | Also |
|---|---|---|---|---|
| Iron | iron shield | join the guild | +2% | daily contracts |
| Bronze | bronze shield | 100 points | +4% | harder contracts, hiring is 5% cheaper |
| Silver | silver shield, small wings | 300 points and a test: a fight against Garrick | +7% | rare contracts, 10% cheaper |
| Gold | golden shield, large wings | 700 points and a test: a mini-boss, alone | +10% | the hardest contracts, 15% cheaper, a room in the guild |

The percent is for your present rank, it does not add up. The four badges are already on Codex's list (`UI-15` to `UI-18`).

**The board in the guild hall** shows the ranking of all nine: the eight adventurers and you. You start in ninth place and climb past them. They say something about it when you pass them.

## What has to be made

| What | By | How much |
|---|---|---|
| 8 portraits | Codex | 8 pictures, 1024x1024, like the other portraits. The descriptions are in the tables above |
| 8 people: drawing, all directions, standing, walking, attack, three skills, kneeling, one habit | PixelLab | about 28 credits each, 225 together |
| Effects for the 24 skills, using the ones already drawn where they fit | PixelLab | about 50 credits |
| **All together** | | **about 275 credits, at most 350** |

This is **not** part of the kingdom's 970 to 1220 credits.

To keep the faces the same, **Codex paints the portraits first** and PixelLab draws the people from them.

## Building it, step by step

1. Codex's 8 portraits, then samples of the 8 people for you to check.
2. The guild ranks, the board and the daily contracts.
3. The eight people living in the city and hunting outside.
4. Hiring one, two or four, with their skills.
5. Friendship and their own small quests.
