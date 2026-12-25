# Skill tree

One hero, a boy or a girl. The class decides the weapon and the skill tree.

Every level gives **2 points**, and everything is bought with them in one tree (K): new skills, stronger skills and attributes. There are no separate attribute points.

## Attributes

Seven lines of five steps, three ranks each, one point a rank. The steps open at levels 1, 10, 20, 30 and 40, and each needs a rank in the step before it.

| Line | Each rank gives (step 1 to 5) |
|---|---|
| Attack (magic for mages) | +5, 6, 7, 8, 10 |
| Critical | +1.5%, 1.5%, 2%, 2%, 2% chance |
| Haste | attacks and skills 2% quicker |
| Speed | move 1.5% faster |
| Health | +16, 22, 28, 36, 44 HP |
| Defence | +2, 2, 3, 4, 5 |
| Mana | +8, 10, 14, 18, 24 MP |

## Skills by level

| Level | What opens |
|---|---|
| 1 | Three starting skills, already known (Q, R, F) |
| 5 | Fourth skill (V) |
| 10 | Choose one of two paths, free |
| 15, 20 | New skills |
| 25 | Path skill: which one depends on the path |
| 30 | New skill |
| 35 | Passive: always on, no button |
| 45 | New skill |
| 55 | Signature, free: one skill becomes 30% stronger and ready 20% sooner |
| 65 | The ultimate, in its own fifth slot (G) |
| 60, 75, 80 | Awakening: a last upgrade that makes a skill a quarter stronger and gives it something new (`LEVEL_80_PLAN.md`) |

- Learning a skill costs 1 point, and each of its two upgrades costs 1 more (15% stronger, ready 5% sooner).
- A skill needs the one before it on the tree.
- Any learned skill can go in Q, R, F or V. The ultimate always sits in G.
- The whole tree costs more than a level 80 hero has, so two heroes of one class can differ.
- **Start over** gives every point and the path back for 20 gold a level.
- The numbers for level 15 and up are first guesses, to be tuned when those regions are built.

## Warrior

| Level | Skill | What it does | MP | Cooldown | Movement to draw |
|---|---|---|---|---|---|
| 1 | **Heavy Strike** | A slow overhead blow that deals 180% damage and staggers the target. | 10 | 6 s | Slow overhead blow |
| 1 | **Shield Guard** | Raise your shield to block 60% of incoming damage from the front for 3 seconds. | 8 | 10 s | Braces behind the shield |
| 1 | **Combat Rush** | Charge a short distance, knocking back the first enemy in your path. | 12 | 12 s | Charges shoulder first |
| 5 | **Whirlwind** | Spin with your whole weight, striking everything around you for 160% damage. | 16 | 10 s | Full spin |
| 10 | **Path: Berserker or Guardian** | Berserker: +12% damage. Guardian: Take 12% less damage. | | | |
| 15 | **Ground Slam** | A shockwave runs forward: 170% damage and a 1 second stun. | 18 | 11 s | Drives the sword into the ground |
| 20 | **War Cry** | You deal 25% more damage for 8 seconds, and nearby enemies turn on you. | 14 | 18 s | Raises the sword and roars |
| 25 | **Executioner** (Berserker) | 220% damage, doubled on enemies below 35% health. | 28 | 13 s | One wide, full-body swing |
| 25 | **Iron Will** (Guardian) | Take 40% less damage and stand unmoved by blows for 6 seconds. | 22 | 24 s | Plants the feet behind the shield |
| 30 | **Leaping Cleave** | Jump to the spot you aim at and land for 260% damage. | 26 | 14 s | Leaps with the sword overhead |
| 35 | **Unbroken (passive)** | Once every 3 minutes, a killing blow leaves you at 1 HP instead. | | | |
| 45 | **Sword Wave** | A cut that flies forward as a wave, 230% damage to all it passes. | 28 | 12 s | A rising cut from low to high |
| 55 | **Signature** | Pick your favourite skill. | | | |
| 65 | **Kingbreaker** (ultimate) | Three giant blows, the last splitting the ground: 900% damage in all to everything in front. | 60 | 75 s | Two sweeping blows, then a huge overhead strike |

## Archer

| Level | Skill | What it does | MP | Cooldown | Movement to draw |
|---|---|---|---|---|---|
| 1 | **Quick Shot** | Loose two arrows in rapid succession, each dealing 80% damage. | 6 | 4 s | Two fast draws |
| 1 | **Piercing Arrow** | A charged shot that passes through every enemy in a line for 150% damage. | 12 | 9 s | Long, full draw |
| 1 | **Evasive Step** | Leap backwards out of danger; your next shot within 2 seconds is a guaranteed critical. | 8 | 8 s | Leaps back |
| 5 | **Arrow Rain** | Arrows fall on the spot you aim at, dealing 140% damage and pinning what they hit. | 18 | 12 s | Aims at the sky and looses |
| 10 | **Path: Sharpshooter or Ranger** | Sharpshooter: +8% critical chance. Ranger: Move 8% faster. | | | |
| 15 | **Fan Shot** | Five arrows spread out in front, 90% damage each. | 18 | 9 s | Draws several arrows and looses them sideways |
| 20 | **Snare Trap** | A trap that holds the first enemy for 2.5 seconds and deals 120% damage. | 16 | 14 s | Kneels and sets the trap |
| 25 | **Hawk Eye** (Sharpshooter) | For 8 seconds, +30% critical chance and arrows fly further. | 24 | 24 s | Closes one eye and steadies the bow |
| 25 | **Tumbling Shot** (Ranger) | Roll in any direction, firing three arrows at 90% damage each. | 24 | 10 s | Rolls and shoots while rising |
| 30 | **Bursting Arrow** | Explodes where it lands: 240% damage in an area. | 30 | 13 s | A slow, heavy draw and release |
| 35 | **Steady Hands (passive)** | Stand still for a second and your shots deal 15% more. | | | |
| 45 | **Heartseeker** | One arrow that turns to follow its target: 320% damage. | 34 | 14 s | Holds a long breath, then releases |
| 55 | **Signature** | Pick your favourite skill. | | | |
| 65 | **Storm of Arrows** (ultimate) | For 4 seconds arrows pour over the spot you aim at: 900% damage in all. | 80 | 75 s | Fires skyward again and again |

## Mage

| Level | Skill | What it does | MP | Cooldown | Movement to draw |
|---|---|---|---|---|---|
| 1 | **Firebolt** | Hurl a bolt of fire for 160% magic damage that sets the target burning. | 12 | 3 s | Flicks the staff forward |
| 1 | **Ice Shard** | A burst of ice shards strikes every enemy in a small area and slows them. | 18 | 8 s | Raises the staff and points |
| 1 | **Mana Shield** | For 5 seconds, damage you take drains MP instead of HP. | 15 | 15 s | Holds the staff close |
| 5 | **Blink** | Vanish and reappear a short way off, out of danger. | 22 | 8 s | Folds inward and reappears |
| 10 | **Path: Archmage or Necromancer** | Archmage: +12% damage. Necromancer: Skills cool down 15% faster. | | | |
| 10 | **Meteor** (Archmage) | A burning star falls where you aim: 240% damage, and its crater burns for 3 seconds. | 26 | 12 s | Raises both hands |
| 10 | **Raise Skeleton** (Necromancer) | Two dead knights climb out of the ground, fight at your side for 20 seconds and draw enemies onto themselves. | 28 | 22 s | Raises both hands over the open book |
| 15 | **Chain Lightning** (Archmage) | Lightning holds up to four enemies, then goes off in all of them at once: 150% damage each. | 34 | 9 s | Throws a hand forward |
| 15 | **Life Drain** (Necromancer) | Draw the life out of an enemy for 2.5 seconds: 200% damage, and 40% of it heals you. A roll breaks it off. | 30 | 11 s | Holds both hands out and pulls |
| 20 | **Frozen Ring** (Archmage) | Ice bursts all around you: 180% damage and a 2 second freeze. | 55 | 15 s | Gathers, then lets go |
| 20 | **Bone Spear** (Necromancer) | A spear of bones flies through every enemy in a line: 230% damage. | 40 | 10 s | Throws the spear |
| 25 | **Arcane Surge** (Archmage) | For 8 seconds spells cost half and deal 25% more. | 40 | 28 s | Gathers light close |
| 25 | **Curse of Decay** (Necromancer) | Death rises where you aim: 120% damage. For 6 seconds the cursed are slow, strike 30% weaker and suffer 25% more. | 50 | 18 s | Calls over the open book |
| 30 | **Astral Sage** (Archmage, passive) | Your basic attack becomes a star that bursts. Two different elements in a row: 25% more damage for 6 seconds. |  | | |
| 30 | **Soul Sovereign** (Necromancer, passive) | Your basic attack becomes a soul that bursts. Each kill heals you by 4% and your dead by 10%. |  | | |
| 35 | **Wall of Fire** (Archmage) | Two dragons guard a burning wall for 5 seconds. All who touch it burn: 60% damage every half second. | 60 | 16 s | Raises both hands |
| 35 | **Corpse Explosion** (Necromancer) | Up to five fallen enemies near you burst: 220% damage around each. Those who die of it burst as well. | 55 | 9 s | Raises both hands |
| 45 | **Arcane Beam** (Archmage) | A steady beam for 3 seconds: 300% damage in all. A roll breaks it off. | 80 | 16 s | Braces and holds the beam |
| 45 | **Wraith Form** (Necromancer) | For 5 seconds you are a wraith: quicker, and nothing can hurt you. Enemies you pass through take 80% damage. | 75 | 24 s | Folds into smoke |
| 55 | **Signature** | Pick your favourite skill. | | | |
| 65 | **Starfall** (Archmage, ultimate) | Six crystal stars and one great star fall out of the night sky: 1,000% damage in all. | 180 | 80 s | Gathers, then throws both arms to the sky |
| 65 | **Army of the Dead** (Necromancer, ultimate) | A crypt opens. Four knights, two liches and a giant of bones fight for you for 20 seconds. | 180 | 90 s | A hand on the ground, then the dead are called up |

From level 10 on, each path of the mage has skills of its own: eight for the Archmage, eight for the Necromancer. The numbers are in `data/progression/skills.json`, the play in `scripts/player/path_moves.gd`, and the pictures come from `tools/level15_50_fx.py`. Heroes made before this keep their points: what a Necromancer had spent on Chain Lightning is now in Life Drain, and so on.

## Assassin

| Level | Skill | What it does | MP | Cooldown | Movement to draw |
|---|---|---|---|---|---|
| 1 | **Shadow Strike** | Vanish and reappear beside a target within range, striking for 170% damage. | 12 | 8 s | Vanishes, then stabs |
| 1 | **Quickstep** | A lightning-fast dash that makes you untouchable for an instant. | 6 | 5 s | Low, fast dash |
| 1 | **Backstab** | Strike from behind for 250% damage with doubled critical chance. | 10 | 7 s | Deep double stab |
| 5 | **Blade Dance** | Three cuts all around you in a heartbeat, 70% damage each. | 16 | 10 s | Spins with both blades |
| 10 | **Path: Duelist or Shade** | Duelist: Critical hits deal 25% more. Shade: +8% chance to evade. | | | |
| 15 | **Throwing Knives** | Three knives in a narrow fan, 80% damage each. | 14 | 7 s | A quick throw across the body |
| 20 | **Smoke Bomb** | Enemies lose sight of you for 3 seconds; your next strike is critical. | 20 | 18 s | Drops the bomb and crouches |
| 25 | **Death Mark** (Duelist) | Mark an enemy. After 4 seconds it takes 40% of the damage you dealt again. | 30 | 20 s | Points a dagger, then flicks it |
| 25 | **Phantom Rush** (Shade) | Dash through every enemy in a line for 200% damage. | 28 | 12 s | A low sprint with both blades out |
| 30 | **Poisoned Blades** | For 8 seconds your hits poison enemies. | 24 | 22 s | Draws one blade along the other |
| 35 | **First Blood (passive)** | Deal 30% more to enemies at full health. | | | |
| 45 | **Shadow Double** | For 6 seconds a shadow copies your attacks at 40% strength. | 36 | 26 s | Splits away from their own shadow |
| 55 | **Signature** | Pick your favourite skill. | | | |
| 65 | **Thousand Cuts** (ultimate) | Vanish and strike every enemy nearby from all sides: 950% damage in all. | 80 | 75 s | Fades, slashes in a blur, lands kneeling |

## Paladin

| Level | Skill | What it does | MP | Cooldown | Movement to draw |
|---|---|---|---|---|---|
| 1 | **Holy Strike** | A radiant blow for 140% damage; triple damage against undead. | 10 | 6 s | Glowing overhead blow |
| 1 | **Minor Heal** | Restore 25% of your maximum HP over 3 seconds. | 20 | 14 s | Hand to the chest |
| 1 | **Divine Guard** | A blessing that reduces all damage you take by 30% for 6 seconds. | 16 | 20 s | Raises the free hand |
| 5 | **Consecration** | Holy ground burns your enemies for 130% damage and restores a tenth of your health. | 18 | 14 s | Strikes the ground with the mace |
| 10 | **Path: Crusader or Warden** | Crusader: +12% damage. Warden: Take 12% less damage. | | | |
| 15 | **Hammer of Light** | A glowing hammer flies out and returns, 150% damage each way. | 28 | 10 s | Throws overhand and catches |
| 20 | **Judgement** | Light falls where you aim: 190% damage and a 1 second stun. | 34 | 13 s | Points the mace at the sky, then down |
| 25 | **Blessed Charge** (Crusader) | Charge forward in a wave of light: 220% damage and a strong push. | 45 | 14 s | Runs behind raised light |
| 25 | **Retribution** (Warden) | For 6 seconds, enemies who hit you take half the damage back. | 45 | 24 s | Holds the mace upright, light gathering |
| 30 | **Renewal** | Restores 40% of your health at once. | 60 | 30 s | Kneels in prayer |
| 35 | **Lasting Faith (passive)** | Everything that heals you heals 25% more. | | | |
| 45 | **Sanctuary** | For 5 seconds a dome of light keeps enemies and arrows out. | 60 | 28 s | Kneels behind the raised mace |
| 55 | **Signature** | Pick your favourite skill. | | | |
| 65 | **Verdict of Dawn** (ultimate) | A pillar of light: 800% damage to everything around you, and you heal by 30%. | 140 | 80 s | Raises the mace, then brings it down in a burst |
