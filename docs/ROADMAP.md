# Development roadmap

From the game design document, Part XVIII. Each phase ends with a playable build, a branch named after it, and a check by the project owner before the next phase starts.

| Phase | Scope | Status |
|---|---|---|
| 1 | Project foundation: project settings, folders, input actions, main menu, scene transitions, global managers | **Done** (`phase-1`) |
| 2 | Character creation: name, appearance, searchable class selection, class information, traits, starting character data | Next |
| 3 | Player movement and combat: 8-direction movement, collision, attack, dodge, HP and MP, damage, targeting, enemy AI, combat animations | |
| 4 | Progression: EXP, levelling, attributes and allocation, class growth, skill unlocks and cooldowns | |
| 5 | Map 1, Greenfield Forest: environment, tilesets, sub-areas, enemies, farming, gathering, treasure, quests, boss | |
| 6 | Inventory and equipment: item database, slots, weapons, armour, accessories, loot, rarity, blacksmith, merchants | |
| 7 | Quests and dialogue: quest database, objectives, tracking, NPCs, dialogue choices, rewards, story flags | |
| 8 | The kingdom: hub map, shops, blacksmith, potion shop, guild, tavern, castle, NPC schedules, reputation | |
| 9 | Day/night and the royal story: clock, NPC schedules, royal invitation and missions, prison escape, political choices | |
| 10 | Maps 2–5 | |
| 11 | Additional systems: crafting, housing, achievements, collections, fast travel, relationships | |
| 12 | Saving and polish: save slots, autosave, settings, audio, UI, balancing, optimisation, full playthrough | |

The first playable release (MVP, GDD section 70) is reached at the end of Phase 7 plus basic saving.

## Phase 1 notes

- **Engine:** Godot 4.4, GL Compatibility renderer (runs on the widest range of Windows PCs), 1280×720 base resolution that scales to any window, nearest-neighbour filtering for crisp pixel art.
- **Managers already in place:** SettingsManager, InputManager, AudioManager, SceneManager, TimeManager, EventManager, InventoryManager, QuestManager, SaveManager and GameManager. Time, inventory, quests and saving already work at a basic level and are covered by tests; later phases build on them instead of replacing them.
- **Saves:** versioned JSON with validation. Damaged files, files from other games and saves from newer versions are rejected with a clear message.
- **Main theme:** introduces the recurring motif (D–A–F–E–D) that later themes will build on.
