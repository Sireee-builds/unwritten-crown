# The kingdom's monsters: chosen designs, animations and cost

Written by `tools/kingdom_moves.py`. The chosen designs together: `docs/samples/kingdom_monsters_chosen.png`. The 41 effects are drawn (`docs/samples/kingdom_effects.gif`, frames in `hero_source/kingdom_effects/`). All animations are drawn too and in the game (packed by `tools/pack_monsters.py`, which monster does what: `tools/monster_moves.py`, where they live: `tools/kingdom_zones.py`).

## Cost in PixelLab credits

| What | Without any redo | About | At most |
|---|---|---|---|
| Royal Fields: 7 monsters, 38 animations | 62 | 85 | 105 |
| Ironridge: 7 monsters, 41 animations | 68 | 93 | 116 |
| Shadowfen: 7 monsters, 40 animations | 63 | 85 | 107 |
| The Scorchlands: 7 monsters, 40 animations | 66 | 89 | 112 |
| The Forgotten Crownlands: 6 monsters, 36 animations | 63 | 86 | 107 |
| Changes to the drawings of 13A, 27B and 34B | 16 | 16 | 21 |
| The 41 effects of their attacks | 82 | 82 | 107 |
| **All together** | **420** | **536** | **674** |

"About" counts that one animation in three has to be made again. The drawings themselves are paid already (73 credits).

## Royal Fields

| No. | Monster | Animations (pictures in each) | Credits, about |
|---|---|---|---|
| 1B | Field Hound | Stands (8), Walks (8), Bite (12), Leap (12), Dies (16) | 11 |
| 2A | Bandit | Stands (8), Walks (8), Sword cut (12), Dagger stab (12), Dies (16) | 8 |
| 3A | Bandit Archer | Stands (8), Walks (8), Draws the bow and shoots (12), Dies (16) | 7 |
| 4B | Bandit Brute | Stands (8), Walks (8), Hammer from above (12), Wide hammer swing (12), Dies (16) | 11 |
| 5B | Cursed Scarecrow | Stands (8), Walks (8), Cuts with both sickles (12), Dies (16) | 7 |
| 6A | The Toll Master (mini-boss) | Stands (8), Walks (8), Wide mace swing (16), Smashes the ground (16), Shouts for his men (16), Dies (20) | 15 |
| 7A | Bandit Captain (**BOSS**) | Stands (8), Walks (8), Roars when the fight begins (16), Double blade cut (16), Blade rush (16), Fan of knives (16), Calls his men (16), New stage: rage (16), Dies (32) | 26 |

Cursed Scarecrow: bursts into cursed straw when it dies; that is an effect on top of its own movement.

## Ironridge

| No. | Monster | Animations (pictures in each) | Credits, about |
|---|---|---|---|
| 8B | Rock Beetle | Stands (8), Walks (8), Horn charge (12), Tosses you with the horn (12), Dies (16) | 8 |
| 9B | Mountain Wolf | Stands (8), Walks (8), Bite (12), Leap (12), Dies (16) | 8 |
| 10B | Orc Fighter | Stands (8), Walks (8), Axe cut (12), Shield blow (12), Dies (16) | 11 |
| 11B | Orc Shaman | Stands (8), Walks (8), Green bolt (12), Heals other orcs (12), Dies (16) | 11 |
| 12B | Mountain Troll | Stands (8), Walks (8), Club blow (12), Throws a rock (12), Dies (16) | 11 |
| 13A | Ironridge Captain (mini-boss); first: the cut-off axe drawn whole | Stands (8), Walks (8), Axe from above (16), Spins with the axe (16), Charge (16), Battle roar (16), Dies (20) | 18 |
| 14A | Ironhide Troll Chief (**BOSS**) | Stands (8), Walks (8), Roars when the fight begins (16), Heavy smash (16), Wide swing (16), Rock throw (16), Ground quake (16), New stage: rage (16), Dies (32) | 26 |

## Shadowfen

| No. | Monster | Animations (pictures in each) | Credits, about |
|---|---|---|---|
| 15B | Swamp Leech | Stands (8), Walks (8), Poison bite (12), Spits poison (12), Dies (16) | 8 |
| 16A | Cursed Crow | Stands (8), Flies (8), Dives from above (12), Dies (16) | 7 |
| 17A | Skeleton Warrior | Stands (8), Walks (8), Sword cut (12), Blocks with the shield (12), Dies (16) | 8 |
| 18A | Undead Knight | Stands (8), Walks (8), Sword cut (12), Shield blow (12), Dies (16) | 11 |
| 19A | Shadow Assassin | Stands (8), Walks (8), Vanishes and comes back (12), Strikes from behind (12), Dies (16) | 8 |
| 20A | Cursed Guardian (mini-boss) | Stands (8), Walks (8), Cuts with both swords (16), Cursed seal (16), Poison breath (16), Dies (20) | 15 |
| 21B | The Swamp Wraith (**BOSS**) | Stands (8), Floats (8), Roars when the fight begins (16), Scythe slash (16), Dark blast (16), Raises the dead (16), Teleports (16), Curse field (16), New stage: rage (16), Dies (32) | 28 |

## The Scorchlands

| No. | Monster | Animations (pictures in each) | Credits, about |
|---|---|---|---|
| 22B | Ember Slime | Stands (8), Walks (8), Jumps at you (12), Dies (16) | 5 |
| 23A | Fire Wolf | Stands (8), Walks (8), Burning bite (12), Leap (12), Dies (16) | 11 |
| 24A | Ashen Bandit | Stands (8), Walks (8), Burning cut (12), Burning thrust (12), Dies (16) | 8 |
| 25B | Lava Golem | Stands (8), Walks (8), Lava fist (12), Both fists on the ground (12), Dies (16) | 11 |
| 26A | Infernal Knight | Stands (8), Walks (8), Greatsword swing (12), Sword into the ground, fire runs out (12), Dies (16) | 11 |
| 27B | Flame Demon (mini-boss); first: the cut-off wings and trident drawn whole, much more fire on the wings | Stands (8), Walks (8), Trident thrust (16), Wing beat of fire (16), Breathes flames (16), Dies (20) | 15 |
| 28A | The Flame Tyrant (**BOSS**) | Stands (8), Walks (8), Roars when the fight begins (16), Burning sword (16), Flame burst (16), Lava wave (16), Calls meteors (16), Calls demons (16), New stage: rage (16), Dies (32) | 28 |

Ember Slime: bursts when it dies; that is an effect on top of its own movement.
Fire Wolf: leaves fire behind while it runs; that is an effect on top of its own movement.

## The Forgotten Crownlands

| No. | Monster | Animations (pictures in each) | Credits, about |
|---|---|---|---|
| 29B | Ancient Guardian | Stands (8), Walks (8), Halberd blow (12), Violet stone fist (12), Dies (16) | 11 |
| 30B | Corrupted Knight | Stands (8), Walks (8), Spear thrust (12), Shield blow (12), Dies (16) | 11 |
| 31B | Abyssal Beast; first: turned round to face right | Stands (8), Walks (8), Claw swipe (12), Leaps and lands (12), Dies (16) | 11 |
| 32B | Fallen Champion | Stands (8), Walks (8), Fast sword cuts (12), Blocks (12), Dodges (12), Dies (16) | 14 |
| 33B | Royal Executioner | Stands (8), Walks (8), Axe from above (12), Axe wave (12), Dies (16) | 11 |
| 34B | The Forgotten King (**BOSS**); first: a glowing halo behind the back, a burning cape, a glowing sword, finer details | Stands (8), Walks (8), Roars when the fight begins (16), Fast sword cuts (16), Royal execution (16), Shockwave (16), Calls shadows (16), King's Judgment (16), New stage: rage (16), Dies (32) | 28 |
