# The Unwritten Crown

*No bloodline defines you. No throne awaits you. Your legacy is yours to write.*

A 2D dark fantasy action RPG made in **Godot 4** with **GDScript**. You begin as a poor villager of Ashbrook in the kingdom of Valedorn and rise to change its fate.

- You are a young mage, a boy or a girl, who casts with bare hands: worn-out clothes at first, a blue robe at level 5, and at level 10 the path of the **Archmage** or the **Necromancer**, each with its own outfit
- The open region of Greenfield: a walled village whose gates shut at night, a farm, river, lake, hills, forest, ruins and a goblin camp, with villagers who live their own day
- Houses you can walk into, a shop, a forge, and an inn-like bed at home
- Real-time combat with a big skill tree, beasts that find their way around trees and rocks, and bosses such as the Goblin Lord and the Ancient Forest Beast
- Quests up to level 30, gathering, crafting, 96 pieces of gear in five tiers, a world map and a mini map

![Title screen](docs/screenshots/title.png)

![Ashbrook](docs/screenshots/phase-5-village.png)

## Status

The game is built in phases (see [docs/ROADMAP.md](docs/ROADMAP.md)). Everything is on the `main` branch: the game, and in `codex_assets/` the original paintings its art was made from (not part of the build).

**Current: Phase 5, Greenfield complete.** A much larger map with a goblin camp, a guardian grove, hills, a lake and hidden chests; a shop and a forge in Ashbrook; gear in five tiers to buy, make and win; two paths of magic; and the region's boss, the Ancient Forest Beast.

Phase 1 (project foundation) and Phase 2 (character creation) are complete.

## Running the game

1. Install **Godot 4.4 or newer** (the standard build, not .NET) from [godotengine.org](https://godotengine.org/download).
2. Clone this repository:
   ```bash
   git clone https://github.com/Sireee-builds/unwritten-crown
   ```
3. Open Godot, choose **Import**, and select `project.godot` in the cloned folder.
4. Press **F5** (or the Play button) to run.

The first time you open the project, Godot imports the assets, which takes a few seconds.

To get a newer phase later, run `git pull` in the project folder.

### New: a city that needs you

- **The travelling trader** comes down the king's road every third day with his horse, his wagon and two soldiers, and trades by the market of Ashbrook until the afternoon. He pays more for monster drops than anybody else.
- **Visitors from the city** spend some days in Ashbrook, two or three at a time, look around and talk with the villagers.
- **Attacks on the city gates.** A horn sounds, and you have two minutes to help the four guards of that gate against three waves. They pay with gold, experience and a chest.
- **Your name in the city** grows from Stranger to Hero of Valedorn, with gifts, better prices and other greetings.
- **Three guild contracts a day**, for your level, from the guild master or the board in the guild hall.

### The quests of Valedorn

- **51 quests from level 30 to 80**, 16 of them one story: who the hero is, who sits in the king's cells and what happened in the winter of the long snow. Three endings.
- Search rooms, read notes, gather, hunt named monsters, and walk beside a wagon or a traveller who is attacked on the way.

### New in Phase 5

- **Bag (I):** eight gear slots (spellbook, hood, robe, gloves, boots, ring, necklace, bracelet) in five tiers, from common to legendary. Each piece has a level, and many have a trait. The clothes change with the level and the path, not with the gear. The full list is in `docs/ITEMS.md`, made by `tools/make_items.py`.
- **Shop and forge:** Tansy sells food, potions, elixirs and curios. Brannoc sells his own plain gear, makes stronger pieces from materials, improves what you wear and takes gear apart for Arcane Dust. Bosses drop a piece of their own.
- **A bigger Greenfield:** 168 × 108 tiles, with the Goblin Camp, Guardian Grove, Copper Hills, Broken Hamlet, Mirror Lake and nine treasure chests. Mine copper and iron.
- **New enemies:** goblin scouts that throw stones, goblin warriors and forest guardians.
- **The Ancient Forest Beast:** a slam, a charge, a roaring shockwave you can roll through, and a howl that calls wolves. It grows angrier below half health.
- **New quests** from Elder Osric, Bram and Brannoc lead to the boss.

### What to try first

- **Create a character** as before (unchanged), then press **Begin Your Story**. You wake by the family cottage at dawn.
- **Walk around.** Greenfield is large (about 30 screens) and the camera follows you. Movement speeds up and slows down smoothly, you collide with houses, trees, fences, rocks and the river, and you can cross the river by the bridge west of the village. Trees and roofs turn see-through when you walk behind them.
- **Find the areas:** Ashbrook (the village and its square), Hale Farm to the east, the River Wend, the Southern Grasslands, Greenfield Forest, the Old Forest Ruins and Wolf Territory. A banner names each place as you enter it, and the minimap in the corner shows people (gold ones have work for you) and beasts (red).
- **Take quests.** Villagers with a gold **!** have a quest; **?** means you can hand one in. Walk up and press **E**.
  - **Mira, your mother** (by the cottage): gather 5 wood and 3 medicinal herbs.
  - **Bram, the village hunter** (west of the square): defeat 5 green slimes and 2 young forest wolves.
  - **Hale, the farmer** (east, at the farm): drive off 4 wild boars.
  - **Elder Osric** (north of the square, after your mother's quest): scout the Old Forest Ruins and Wolf Territory.
  - Press **J** for the quest window (active and completed quests, objectives, rewards, and which ones show on screen). The tracker under the minimap counts progress as you go.
- **Fight.** Aim with the mouse and **left click** to throw a ball of light with your bare hands. **Q, R and F** are your three first spells (they cost MP and have cooldowns shown on the skill bar). Once you know more skills than fit, they go into two more sets: **Tab**, or the round arrow on a phone, turns to the next one. **Space** dodges, with a moment of invulnerability. **1** drinks a potion (or eats bread).
- **Read the enemies.** Each beast flashes red and shows a warning shape before it strikes: slimes hop at you, boars lower their heads and charge in a straight line (step aside), and wolves crouch, then lunge. They chase you but give up if you run far enough or reach the village. Slimes live in the grasslands, boars in the east fields, wolves in the northern forest. Enemies come back a while after you defeat them.
- **Gather** at the glowing log piles and herb patches (E). Each gather spends ten minutes of game time; the spot grows back later.
- **Level up** with EXP from kills and quests: your HP and MP refill and your stats rise.
- **Rest** at the cottage door to sleep until morning and fully heal. Time passes as you gather and rest; evening and night tint the world and light the street lamps.
- **If you fall,** you wake at home with full health, minus a tenth of your gold.
- **Walk there:** press a quest on screen (or **X**) and your hero walks to its next goal, or to whoever gave it. Any step of your own stops the walk.
- **The first lesson** is offered after the prologue, and again under **Tutorial** in the pause menu.
- **The king's road** runs from the east gate to the right edge of the map. The tax collectors come and go by it, and can be followed.
- **M** opens the painted world map, with places, people, quest markers and a legend.
- **Buttons** down the left side, under your character panel, open the bag, character, skills, map, quests and settings, and every window has an **X** to close it.
- **Esc** opens the pause menu: Save Game (three slots), Main Menu or Quit. Continue on the main menu puts you back where you saved, with your quests intact.
- **Autosave:** the game also saves itself to your slot after quests, new levels, a night's sleep, on reaching another map and every four minutes, never in a fight. Settings → Display turns it off.

### New in Phase 4

- **Character screen (C):** your hero, what they wear and what it adds up to.
- **Achievements:** a tab beside it, 49 of them, nine of them secret. Each pays a little gold. The list: `docs/ACHIEVEMENTS.md`.
- **Skill presets:** on the Character tab. Keep up to four ways of laying out your skills, and change with one press.
- **Fold the buttons:** the arrow at the head of the menu buttons hides them, and brings them back.
- **Your own house:** in Valedorn, west of the town square. Buy it, improve it twice, and keep things in its trunk.
- **Collection:** the last tab: every monster you have beaten, what the bosses left behind, and rare treasures.
- **Guild rank:** from level 33, contracts and gate defences lift you from Iron to Bronze, Silver and Gold. A rank makes you stronger and contracts pay more; Silver and Gold ask for a trial.
- **Skills (K):** one big skill tree. New skills open as you level up.
- **Level 10:** choose your path, Archmage or Necromancer.
- **Music:** two background tunes. Pick **Theme 1** or **Theme 2** in Settings → Audio, or in the pause menu (Esc).
- **Voices:** the villagers speak their everyday lines. Your character shouts when attacking and calls out skills. Masculine characters have one voice, others another. Settings has a voice volume, screen shake, impact pause and **Reduce motion blur** (the view stays locked on your hero, nothing shakes, the title picture stands still).

## Play it in the browser

**https://unwrittencrown.sirebuilds.com** (computer or phone, landscape)

To put a new version there:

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

## Running the tests

From the project folder (with `godot` on your PATH, or the full path to the Godot executable):

```bash
godot --headless --path . res://tests/test_runner.tscn
```

It prints each check and exits with code 0 when all pass. `res://tests/soak.tscn` is a longer run in which each class fights live enemies with every ability, to catch runtime errors. The tests use their own scratch settings and save files, so they never touch your real ones.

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
docs/         Roadmap and screenshots
```

Each manager owns one system and talks to the others through signals; there is no single giant manager.

## Assets

The world (ground textures, buildings, scenery, house interiors, effects), the title screen and logo, the character creator backdrop, icons, portraits and frames were painted with OpenAI Codex image generation (`assets/codex/`, `assets/environments/greenfield/props/`). Enemies and the boss were drawn and animated with **PixelLab** (`tools/pixellab/`). The characters and most sounds are generated by the scripts in `tools/`. The music, voice lines, creature sounds and sword swings were generated with **VARCO Sound** (NC AI) and prepared with `tools/process_music.py`, `tools/process_creatures.py`, `tools/process_voice.py` and, for the kingdom of Valedorn, `tools/process_valedorn.py`. To rebuild:

```bash
python3 -I tools/hero_sheet.py hero_source/boy_1.zip assets/hero/boy_1 # the painted hero with each weapon
python3 -I tools/hero_portrait.py hero_source/portrait_boy_1 assets/hero/portrait_boy_1 # the large hero on the choose screen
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
