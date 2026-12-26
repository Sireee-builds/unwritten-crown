# The Unwritten Crown

*No bloodline defines you. No throne awaits you. Your legacy is yours to write.*

A 2D dark fantasy action RPG made in **Godot 4** with **GDScript**. You begin as a poor villager of Ashbrook, in the kingdom of Valedorn, and rise to change its fate.

**Play it in the browser, on a computer or a phone: https://unwrittencrown.sirebuilds.com**

![Title screen](docs/screenshots/title.png)

| | |
|---|---|
| ![The city of Valedorn](docs/screenshots/valedorn.jpg) | ![The hall of the Adventurers Guild](docs/screenshots/guild-hall.jpg) |
| ![The guild board](docs/screenshots/guild-board.jpg) | ![The Blossom Ball](docs/screenshots/blossom-ball.jpg) |
| ![Hired companions, on a phone](docs/screenshots/companions-phone.jpg) | ![The bag](docs/screenshots/bag.jpg) |
| ![Creating a character](docs/screenshots/create-character.jpg) | ![The credits](docs/screenshots/credits.jpg) |
| ![The pause menu](docs/screenshots/pause-menu.jpg) | ![The settings](docs/screenshots/settings.jpg) |

## The game

- **A young mage, a boy or a girl,** who casts with bare hands: worn-out clothes at first, a blue robe at level 5, and at level 10 the path of the **Archmage** or the **Necromancer**, each with its own outfits up to level 70.
- **Two lands.** *Greenfield* (levels 1 to 30): the walled village of Ashbrook, a farm, river, lake, hills, forest, ruins and a goblin camp. *Valedorn* (levels 30 to 80): one big map with the city, the castle and the lands around it, from the Royal Fields and Ironridge to the Forgotten Crownlands. Portals bring you back to places you know.
- **Real-time fighting** with one big skill tree, beasts that show what they are about to do, and bosses with their own attacks.
- **86 story and side quests,** with a main story in Valedorn that has three endings.
- **A living world:** people who keep their own day, gates that shut at night, houses to walk into, a travelling trader, visitors from the city, and attacks on the city gates that need your help.
- **146 pieces of gear** in five tiers, gathering, a shop and forges, your own house, 56 achievements and a collection of everything you have beaten.

### The Adventurers Guild

- **84 guild quests** in seven ranks, F to S, on the board in the guild hall in Valedorn, with new ones pinned up every day.
- **Eight adventurers for hire,** each with their own fighting style: a swordsman, a healer, a shield bearer, a storm mage, a rogue, an archer, a spear fighter and an alchemist. Two can walk with you at a time. You pay once, and they stay until they fall in battle or you send them home.
- They also have lives of their own: they go out on quests in parties, and can be met on the road.
- **Your guild rank** climbs from Iron to Bronze, Silver and Gold. It makes you stronger and opens better quests.

### Festivals

The Flower Dance and the Harvest Feast in Ashbrook, and the Blossom Ball, Crown Night, the Apple Fair and the Night of Lanterns in Valedorn, each with its own contests and prizes.

### The bag

Sixteen slots are open from the start. The other sixteen are unlocked with gold: from 10 for the first to 5,000 for the last. Nothing is lost when the bag is full: what does not fit waits behind the locks.

## Controls

All controls can be remapped in Settings → Controls.

On a phone or tablet the game is played in landscape with two thumbs: a free
joystick that appears wherever the left thumb lands, and on the right the attack
(hold it), the skills (tap to aim at the nearest foe, or pull and let go to aim
by hand), dodge, potion and a button for whatever is close by. The game saves
and pauses when the phone goes to another app.

| Input | Action |
|---|---|
| W A S D | Move |
| Mouse | Aim |
| Left mouse | Basic attack |
| Space | Dodge or roll |
| E | Interact: talk, gather, rest |
| Q / R / F | Skills 1, 2 and 3 |
| V | Advanced skill (from level 5) |
| I | Bag and gear |
| C / K | Character screen, skills |
| 1 | Drink a potion |
| J | Quests |
| M | World map |
| X | Walk to the quest by yourself (or click the quest on screen) |
| Esc | Pause menu |

Good to know:

- Villagers with a gold **!** have a quest, and **?** means you can hand one in. **X**, or a press on the quest on screen, makes your hero walk there.
- Enemies show a warning shape before they strike: step aside, or dodge.
- If you fall, you wake at home with full health, minus a tenth of your gold.
- The game saves itself after quests, new levels, a night's sleep, on reaching another map and every four minutes. There are three save slots.
- The first lesson can be repeated under **Tutorial** in the pause menu.

## Running it from the source

1. Install **Godot 4.4 or newer** (the standard build, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Clone this repository:
   ```bash
   git clone https://github.com/Sireee-builds/unwritten-crown
   ```
3. Open Godot, choose **Import**, and select `project.godot` in the cloned folder.
4. Press **F5** (or the Play button) to run.

The first time you open the project, Godot imports the art, which can take several minutes.

## Putting a new version online

```bash
python3 tools/loading_lists.py godot   # after adding art or scripts, before the export
godot --headless --export-release Web build/web/index.html
python3 tools/pack_vercel.py build/web build/vercel
python3 tools/deploy_vercel.py build/vercel unwrittencrown
```

The test link, where every new hero starts at level 80 with every item, is the same
game with one switch in the page (its saves are its own):

```bash
python3 tools/test_link.py build/vercel build/vercel_test
python3 tools/deploy_vercel.py build/vercel_test unwrittencrown-test
```

The web version comes in parts: the title loads first, and the kingdom, its monsters and the guild follow while you play.

## Running the tests

From the project folder (with `godot` on your PATH, or the full path to the Godot executable):

```bash
godot --headless --path . res://tests/test_runner.tscn
```

It prints each check and exits with code 0 when all pass. `-- --new --guild` runs only the guild's checks (`tools/session/check_bg.sh` shows all the groups). `res://tests/soak.tscn` is a longer run in which each class fights live enemies with every ability, to catch runtime errors. The tests use their own settings and save files, so they never touch your real ones.

## Project layout

```
autoload/     Global managers (Game, Save, Quest, Time, Inventory, Audio, Event,
              plus Scene, Input and Settings)
assets/       Art, audio and fonts
scenes/       Scenes, grouped by area (main_menu, character_creation, ui, …)
scripts/      Reusable scripts grouped by system (ui, combat, quests, …)
data/         Data definitions: classes, traits, appearance, enemies, items, quests, NPCs, the map
shaders/      Shaders (the character palette swap)
tests/        Automated checks and a screenshot helper
tools/        Python scripts that generate the game's art and audio
docs/         Plans, word lists and screenshots
codex_assets/ The original paintings (not part of the build)
web/          The page around the browser version
```

Each manager owns one system and talks to the others through signals; there is no single giant manager.

### Where to read more

| | |
|---|---|
| [ROADMAP.md](docs/ROADMAP.md) | How the game was built, phase by phase |
| [FUTURE_UPDATES.md](docs/FUTURE_UPDATES.md) | What is planned next |
| [KINGDOM_PLAN.md](docs/KINGDOM_PLAN.md), [KINGDOM_QUESTS.md](docs/KINGDOM_QUESTS.md) | Valedorn and its story (spoilers) |
| [GUILD_PLAN.md](docs/GUILD_PLAN.md), [GUILD_QUESTS.md](docs/GUILD_QUESTS.md) | The Adventurers Guild |
| [ITEMS.md](docs/ITEMS.md), [ACHIEVEMENTS.md](docs/ACHIEVEMENTS.md) | Every item and achievement |

## Assets

The world (ground textures, buildings, scenery, house interiors, effects), the title screen and logo, the character creator backdrop, icons, portraits and frames were painted with OpenAI Codex image generation (`assets/codex/`, `assets/environments/greenfield/props/`). Heroes, many people, the monsters and bosses, and the buttons of the menus were drawn and animated with **PixelLab** (`tools/pixellab/`). The characters and most sounds are generated by the scripts in `tools/`. The music, voice lines, creature sounds and sword swings were generated with **VARCO Sound** (NC AI) and prepared with `tools/process_music.py`, `tools/process_creatures.py`, `tools/process_voice.py` and, for the kingdom of Valedorn, `tools/process_valedorn.py`. To rebuild:

```bash
python3 -I tools/hero_sheet.py hero_source/boy_1.zip assets/hero/boy_1 # the painted hero with each weapon
python3 -I tools/hero_portrait.py hero_source/portrait_boy_1 assets/hero/portrait_boy_1 # the large hero on the choose screen
python3 -I tools/import_codex10.py # the guild: portraits, desks, seals, stat icons, from codex_assets/batch10 (branch codex-assets-batch10)
python3 -I tools/import_codex4.py # buttons, icons, map markers and interface pieces, from codex_assets/batch4
python3 -I tools/import_codex3.py # world, interiors, effects and title art, from codex_assets/batch3
python3 tools/gen_audio.py       # main theme and interface sounds
python3 tools/gen_characters.py  # 32x48 character layers, class and trait icons, data/appearance.json
python3 tools/gen_portraits.py   # 96x144 character illustrations
python3 tools/gen_hometown.py    # the dawn backdrop behind the character creator
python3 tools/gen_world.py       # the Greenfield map: ground maps, placement, data/maps/greenfield.json
python3 tools/gen_creatures.py   # ground shadow, particle dot and ability icons
python3 tools/gen_pixellab.py    # enemy and boss sheets, from the PixelLab frames
python3 tools/gen_ui.py          # HUD button icons, map markers, the painted world map
python3 tools/gen_sfx.py         # combat and quest sounds
python3 tools/gen_items.py       # item icons and class medallions
python3 tools/gen_creation_bg.py # the hall behind the character creator
python3 -I tools/import_codex.py # earlier painted art from codex_assets/, when present
python3 tools/set_import.py      # import settings for the large art (import in Godot before and after)
```

They need Python 3 with `numpy` and `Pillow`. Change the numbers in them and re-run to change the art or sound.

The character art is drawn in layers (body, outfit or class gear, face, hair, weapon) with skin and hair painted in placeholder key colours. A shader (`shaders/palette_swap.gdshader`) swaps those keys for the chosen skin tone and hair colour, so every combination works without drawing each one.

`gen_characters.py` also draws the walking sheets: every layer in three views (front, back and side) with a two-frame idle and a four-frame walk, recoloured by the same shader.

The world map is laid out in code (river course, roads, fields, forest edge, clearings). For every game pixel `gen_world.py` records which ground texture shows and how lit it is, and `scripts/world/ground.gdshader` draws the textures at full resolution; scenery is then placed on top, and `data/maps/greenfield.json` lists where everything is, the colliders, the enemy territories and the named areas. Codex's sprites are kept at four texture pixels per game pixel and drawn scaled down (`scripts/world/hd.gd`).

The houses of Ashbrook can be entered (E at the door, walk out through the bottom doorway); their rooms and furniture are set out in `scripts/world/interiors.gd`.

Game data lives in `data/` and can be edited to rebalance: classes and traits, `enemies/enemies.json` (HP, attack, speeds, ranges, wind-up times, EXP, loot), `quests/quests.json`, `npcs/npcs.json` and `items/items.json`.

Fonts are Cinzel and Inter, both under the SIL Open Font License (licence texts in `assets/fonts/`).
