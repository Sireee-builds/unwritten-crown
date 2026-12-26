# The Adventurers Guild: plan for a future update

**Done:** the portraits, the figures (design A for all eight, Edda in the slim build of the heroes), their movements and the effects of their 24 skills, and step 2 below. The frames are in `hero_source/guild/frames/`, the effects in `hero_source/guild/effects/`. **Not built yet:** steps 3 to 5, planned anew below with the owner's rules. The prices and numbers are first suggestions.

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

## In the guild hall

Samples: `docs/samples/guild/attendants.png` (three designs for each), `docs/samples/guild/attendants_in_the_hall.png`. **Chosen: A for quests and ranks, B for recruiting.** Codex paints their portraits, the desks, the board, the class icons and more: `docs/CODEX_ASSETS_PROMPT_10.md`.

| Who | Where | For what |
|---|---|---|
| Marshal Bronwen Ashdown, Guild Master | in the middle, as now | the story, the trials for silver and gold |
| **Elspeth Marlow**, attendant (new) | behind the left table | takes and pays guild quests, guild ranks |
| **Ravenna Pryce**, attendant (new) | behind the right table | recruiting the eight |

The two are drawn in the style of the citizens, with different faces and different voices.

## What the eight do all day

- **They walk around in the guild hall** and in the city, alone, in twos or in threes. They stand at the board and by the tables and talk to each other.
- **They take quests from the board.** Then they leave through a gate, walk to that land and hunt there with their own skills.
- **Low on health, they go home:** back through the gate into the city, to the guild, rest, and out again with a new quest.
- **They do not take your reward.** Monsters you hit first still give you everything.
- **They help at the gates** when they are in the city during an attack.

## The quests on the board

- **Every quest has a rank, from F (for beginners) to S (the hardest).** The player can always look through **all sheets of all ranks**, also those that are still too hard: they show what is missing.
- **84 different quests**, 12 for each rank, each with its own name and its own words. They are repeatable: the same quest comes back on another day.
- **28 sheets a day:** 21 in the morning (three of each rank) and 7 more at noon (one of each rank).
- **First come, first served.** When one of the eight takes a sheet, it says "Taken by Halla" and you cannot have it. If they come home beaten, the sheet hangs there again. At least two sheets of every rank are always left for the player.
- **Kinds, each with its own icon:** hunt, great hunt, gather, deliver, lost item, patrol, rescue, clear a camp, defend, trial.
- You take them from Elspeth or at the board. Elspeth pays, and raises your rank.

| Quest rank | For level | Where | Rank in the guild it needs | Rank points |
|---|---|---|---|---|
| F | 30 to 36 | Royal Fields | Iron | 5 |
| E | 37 to 43 | Royal Fields, Ironridge | Iron | 7 |
| D | 44 to 50 | Ironridge | Iron | 10 |
| C | 51 to 57 | Shadowfen | Bronze | 13 |
| B | 58 to 64 | Shadowfen, the Scorchlands | Silver | 17 |
| A | 65 to 72 | the Scorchlands, the Forgotten Crownlands | Silver | 22 |
| S | 73 to 80 | the Forgotten Crownlands, and the great ones | Gold | 30 |

The rule for all quests holds here too: nothing that is more than 5 levels above the hero.

## Recruiting them

- **Open as soon as the player has reached the kingdom.** No quest and no rank is needed.
- **Two at the most.** Their portraits with health bars are at the bottom left of the screen.
- They go wherever you go, through gates and portals too, and fight at your side with their skills and ultimates.
- **You pay once.** They stay until they fall, or until you send them home. No gold back.
- **When they fall they are gone from your party.** They are carried to the guild, rest for one day in the game, and must be paid again.
- Their strength follows your level. Bosses get more health for each one you bring. They wait outside in story scenes.
- Whoever is out hunting or resting cannot be recruited at that moment.
- **Not enough gold: the button stays grey** and shows how much is missing.

**The recruiting page:** a list of the eight on the left with portrait, class, rank badge and price; on the right the chosen one in full, with health, attack, defense, the three skills, the ultimate, where they are now, and the button with the price.

### Prices and strength (approved)

The price depends on the level the player **has reached** and goes up only twice, at level 50 and at level 70. Health, attack and defense are in percent of the hero's own.

| Who | Class | Rank | Health | Attack | Defense | Until level 49 | From level 50 | From level 70 |
|---|---|---|---|---|---|---|---|---|
| Garrick | Warrior | Gold | 120% | 100% | 110% | 3,900 | 6,500 | 10,400 |
| Liora | Healer | Gold | 90% | 60% | 80% | 3,900 | 6,500 | 10,400 |
| Torren | Shield knight | Gold | 150% | 60% | 150% | 3,600 | 6,000 | 9,600 |
| Nyra | Assassin | Silver | 80% | 120% | 70% | 3,000 | 5,000 | 8,000 |
| Corvin | Storm caller | Silver | 75% | 115% | 65% | 3,000 | 5,000 | 8,000 |
| Kestrel | Archer | Silver | 80% | 105% | 70% | 2,700 | 4,500 | 7,200 |
| Halla | Spear dancer | Bronze | 95% | 95% | 85% | 2,250 | 3,750 | 6,000 |
| Edda | Alchemist | Bronze | 80% | 85% | 75% | 2,100 | 3,500 | 5,600 |

For comparison: all quests of levels 30 to 39 together pay 11,910 gold, those of levels 50 to 59 pay 14,940, and the best staff costs 10,565.

Guild rank makes it cheaper: bronze 5%, silver 10%, gold 15%.

## Credits for this part

| PixelLab | Credits |
|---|---|
| Two attendants: all directions, standing, walking, working at the desk, talking (18 each) | 36 |
| 10 quest icons and 3 marks (open, taken, done) | 16 |
| Drawing again what does not come out well | 13 |
| **Together** | **about 65, at most 70** |

Before, it was 95: the desks, the class icons and the frames are on Codex's list now, and the recruiting page is put together from frames the game has.

The six samples cost 6 credits. The eight need nothing new: portraits, walking, skills and ultimates are finished.

| VARCO | Credits |
|---|---|
| Elspeth Marlow: 12 lines | 70 |
| Ravenna Pryce: 12 lines | 65 |
| For lines that must be spoken again | 15 |
| **Together** | **150** |

### Elspeth Marlow, quests and ranks

Voice: Mia, soft and friendly (nobody has it yet).

- Welcome to the guild! Quests are on the board, ranks are with me.
- Good morning! Fresh sheets, the ink is still wet.
- Oh, you're back! And in one piece. I'll write that down.
- This one is yours, then. Please read the small print.
- Somebody was faster, I'm afraid. That sheet is taken.
- All done? Wonderful. Here is your pay, please count it.
- That is a lot of blood. None of it yours, I hope?
- You have enough points! Shall we talk about your rank?
- Congratulations! I sewed the new badge myself.
- Not yet, I'm sorry. A few more quests and it's yours.
- The others went out at dawn. Halla ran. Halla always runs.
- Come home safe. I mean it.

### Ravenna Pryce, hiring

Voice: Ruby, relaxed and sure of herself (so far only one fish seller says one line with it).

- Swords, spells, or somebody to carry you home?
- My people are the best. That is why they cost so much.
- Look all you like. Looking is free.
- Good choice. Bring them back in one piece.
- Two is the limit. More than that, and it's a war.
- That purse is too light. Come back when it rattles.
- They're out hunting. Try again this evening.
- So, they fell. They will live. Your gold will not.
- Resting. Even heroes need a bed and a hot soup.
- Done with them already? They speak well of you.
- Garrick snores. I don't give money back for that.
- Off you go, then. Make me proud, and make me rich.

## Your rank in the guild

Ashbrook has no ranks. They begin when the Guild Master writes your name into the book (main quest at level 33). Contracts and defending the gates give **rank points**.

| Rank | Badge | How you get it | Extra health, mana, attack and defense | Also |
|---|---|---|---|---|
| Iron | iron shield | join the guild | +2% | daily contracts |
| Bronze | bronze shield | 100 points | +4% | harder contracts, recruiting is 5% cheaper |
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
4. The two attendants, the big board, recruiting up to two.
5. Friendship and their own small quests.
