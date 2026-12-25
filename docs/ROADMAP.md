# Development roadmap

From the game design document, Part XVIII. Each phase ends with a playable build on `main` and a check by the project owner before the next phase starts.

| Phase | Scope | Status |
|---|---|---|
| 1 | Project foundation: project settings, folders, input actions, main menu, scene transitions, global managers | **Done** (`phase-1`) |
| 2 | Character creation: name, appearance, searchable class selection, class information, traits, starting character data | **Done** (`phase-2`) |
| 3 | Player movement and combat: 8-direction movement, collision, attack, dodge, HP and MP, damage, targeting, enemy AI, combat animations | **Done** (`phase-3`) |
| 4 | Progression: EXP, levelling, attributes and allocation, class growth, skill unlocks and cooldowns | **Done** (`phase-4`), then rebuilt as one skill tree for attributes and skills (`docs/SKILL_PLAN.md`) |
| 5 | Map 1, Greenfield Forest: environment, tilesets, sub-areas, enemies, farming, gathering, treasure, quests, boss | **Done** (`phase-5`): larger map, goblins and guardians, ore, chests, nine quests and the Ancient Forest Beast |
| 6 | Inventory and equipment: item database, slots, weapons, armour, accessories, loot, rarity, blacksmith, merchants | Mostly brought forward into Phase 5: bag, slots, visible gear, shop, forge |
| 7 | Quests and dialogue: quest database, objectives, tracking, NPCs, dialogue choices, rewards, story flags | Greenfield's part done: 35 quests from level 1 to 30, five of them only after dark |
| 8 | The kingdom of Valedorn: one big map for levels 30 to 80 with the city, the castle and five lands around it. Planned in `docs/KINGDOM_PLAN.md` | Planned |
| 9 | Day/night and the royal story: clock, NPC schedules, royal invitation and missions, prison escape, political choices | |
| 10 | Maps 2–5 | Now part of the kingdom map (phase 8) |
| 11 | Additional systems: crafting, housing, achievements, collections, fast travel, relationships | |
| 12 | Saving and polish: save slots, autosave, settings, audio, UI, balancing, optimisation, full playthrough | |

The first playable release (MVP, GDD section 70) is reached at the end of Phase 7 plus basic saving.

**The hero's origin.** The project owner has decided that the hero is the lost heir of Valedorn and does not know it: the mother hid it. This replaces the line in the design document that says the hero is not of royal blood. In Greenfield there are only hints; the truth comes at level 40.

## Phase 1 notes

- **Engine:** Godot 4.4, GL Compatibility renderer (runs on the widest range of Windows PCs), 1280×720 base resolution that scales to any window, nearest-neighbour filtering for crisp pixel art.
- **Managers already in place:** SettingsManager, InputManager, AudioManager, SceneManager, TimeManager, EventManager, InventoryManager, QuestManager, SaveManager and GameManager. Time, inventory, quests and saving already work at a basic level and are covered by tests; later phases build on them instead of replacing them.
- **Saves:** versioned JSON with validation. Damaged files, files from other games and saves from newer versions are rejected with a clear message.
- **Main theme:** introduces the recurring motif (D–A–F–E–D) that later themes will build on.

## Phase 2 notes

- **Character art:** two sizes from the same layers and colour keys: the 32×48 in-game sprite (with a two-frame idle) and a 96×144 illustration used in the creator and on class cards. Three presentations, six hairstyles, eight hair colours, six skin tones, four faces, four starting outfits and five class looks; every combination is covered by a test.
- **Classes:** the five classes from the design document, with level-1 attributes, per-level growth, movement speed, strengths, weaknesses, starting weapon, three starting abilities, playstyle and a 1–5 difficulty. Search matches names, roles, tags, weapons, abilities and descriptions, best match first.
- **Traits:** each is a small, situational bonus stored as named modifiers (for example `evasion: 0.05`). Later phases read these when the matching system arrives: combat in Phase 3, quests in Phase 7, shops in Phase 8.
- **Starting character:** name, appearance, class, traits, level 1, attributes, HP and MP, modifiers, weapon and abilities, plus 15 gold, 3 bread and 2 minor health potions.
- **The hometown:** a placeholder for the world. It shows the HUD, plays the opening narration once, lets the player walk along the path, and saves from the pause menu. Continue and Load Game now return there. Phase 3 replaces it with the real tile map, collision and combat.

## Phase 3 notes

Asked for after Phase 2: better movement, a better overall look, and a big scrolling map instead of a static scene, with enemies and quests to try. Character creation is unchanged.

- **Movement:** `CharacterBody2D` with acceleration and friction, eight directions, a dodge roll with invulnerability frames, and walking sheets in three views (front, back, side) with idle and walk cycles. The camera follows smoothly with a slight lead in the direction of travel and stops at the map's edges.
- **The map:** Greenfield, 112 × 80 tiles (3584 × 2560 px), drawn in 1024 px chunks: Ashbrook's cobbled square, cottages, the hall, a farm with cabbage and wheat fields, the River Wend with a bridge and a pond, grasslands, the forest, the Old Forest Ruins and Wolf Territory. 40 kinds of prop, 1825 placed; every tree, house, fence and rock has a collider, and the river blocks walking (but not arrows). Props, people and enemies are Y-sorted, and tall ones fade when you pass behind them.
- **Look:** a time-of-day tint, street lamps that light at dusk, drifting pollen by day and fireflies at night, hit sparks, slashes, projectiles, damage numbers, enemy health bars, and a framed HUD with a live minimap.
- **Enemies:** one state machine (idle, patrol, chase, wind-up, attack, recover, return, dead and respawn) driven by `data/enemies/enemies.json`. Each attack is telegraphed. Slimes hop, boars charge in a line, wolves lunge. Levels scale HP, attack and EXP. The village is a safe zone.
- **Combat:** class basic attacks, all 15 class abilities with MP costs and cooldowns, burn, slow, stun and knockback, shields and buffs, critical hits, and the trait effects (Brave, Determined, Agile, Disciplined, Greedy, Intelligent and Resourceful now do what they say).
- **Quests:** a quest giver offers, tracks, and pays out through dialogue. Objectives are kill, gather and visit, and rewards are EXP, gold, items and attributes. Progress is saved.
- **Built with** the Godot skills from GitHub (alexmeckes/godot-claude-skills and Randroids-Dojo/Godot-Claude-Skills): typed GDScript, signals between systems, a collision-layer table (world, player, enemies, water), groups for enemies and interactables, an enemy state machine, a HUD on its own CanvasLayer, Y-sorting, and headless tests.

## Phase 4 notes

- **Growth:** level cap 80; attribute points into STR, AGI, INT, VIT; an advanced ability at level 5; a specialisation at level 10; a skill point every second level (two upgrades per skill); mastery from use (Disciplined is 10% faster). The later milestones (15 to 50) come with the regions that need them.
- **Voices:** 23 lines in two voices from VARCO Sound text-to-speech (230 credits), later 61 more for the villagers, soldiers, Goblin Lord and gate watch (755 credits, listed in VOICE_LINES.md), on their own bus with a volume slider; music ducks under skill callouts.
- **Polish:** screen shake and a short impact pause (both can be turned off), squash on hit, four sword-swing takes, and enemy attack raised about a quarter after checking hits-to-kill with `tests/balance.tscn`.
- **Skills used:** game-feel, audio-design, godot-audio, rpg and game-ui-ux from gamedev-skills/awesome-gamedev-agent-skills (Apache-2.0).
