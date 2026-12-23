# Codex art request 4: buttons, resource icons and interface pieces

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. This file lists **50 images**. No characters and no villagers.

## Rules (read first)

1. **Save locally only.** Work in the local clone of `unwritten-crown` on this computer and save everything under `codex_assets/batch4/`. **Do not commit. Do not push. Do not open a pull request.** The owner checks the images and pushes them.
2. **Do not change anything outside `codex_assets/batch4/`.**
3. Use exactly the folder and file names below, all lowercase PNG, transparent background.
4. **Match what is already in the game:** look at `codex_assets/batch3/menu_ui/menu_button.png`, `codex_assets/batch3/menu_ui/` and `assets/codex/ui/`. Same dark stone, antique gold, silver and red-banner look.
5. **Style:** detailed dark fantasy pixel art: hard edges, clean dark outline, no blur, no soft glow baked in. Obsidian `#17191E`, ashen `#55565B`, silver `#AEB2B7`, antique gold `#C5A36A`, ember `#8E3935`, bone `#E8E2D6`.
6. **No words or letters** on any image. The game writes the text itself.
7. **Size:** paint each image at **4 times** the in-game size listed, keeping the exact width-to-height ratio.
8. **These stretch in the game:** `primary*`, `secondary*`, `prompt_plate` and `input_field*`. On them, keep all ornament inside the outer 14 pixels (in-game size) at the left and right ends, put nothing in the centre of the top or bottom edge, and leave the middle plain and dark so text stays readable. Everything else is drawn at its own size.
9. **All states of one button have the same outline and size**, so nothing jumps when the mouse moves over it.
10. When finished, make `codex_assets/batch4/preview.png`, a labelled sheet of everything, and report any file you could not make.

## 1. Buttons: `batch4/buttons/`

| Files | In-game size | Draws |
|---|---|---|
| `primary.png`, `primary_hover.png`, `primary_pressed.png`, `primary_disabled.png` | 160×48 | the main choice: **Continue**, Accept, Begin, Hand in. Gold rim; hover brighter, pressed sunken, disabled grey |
| `secondary.png`, `secondary_hover.png`, `secondary_pressed.png`, `secondary_disabled.png` | 160×48 | the quieter choice: Back, Farewell, Not now. Silver rim |
| `close.png`, `close_hover.png`, `close_pressed.png` | 36×36 | round **X** button for closing windows: dark red stone, gold ring, a carved cross |
| `arrow_left.png`, `arrow_left_hover.png`, `arrow_right.png`, `arrow_right_hover.png` | 36×36 | carved arrows for choosing hair, face and colours |
| `plus.png`, `minus.png` | 28×28 | small square buttons for buying more or fewer |

## 2. Resource icons: `batch4/icons/`

Each must read clearly at the in-game size: one bold shape.

| Files | In-game size | Draws |
|---|---|---|
| `hp.png` | 24×24 | red heart gem |
| `mp.png` | 24×24 | blue mana crystal |
| `exp.png` | 24×24 | gold four-point star |
| `gold.png` | 24×24 | small stack of gold coins |
| `bag_space.png` | 24×24 | tied leather pouch |
| `attack.png`, `defence.png`, `speed.png`, `magic.png` | 24×24 | sword, shield, winged boot, rune orb |
| `morning.png`, `day.png`, `evening.png`, `night.png` | 24×24 | sunrise, full sun, sunset, crescent moon |

## 3. Map markers: `batch4/markers/`

Small round badges with a gold rim, readable on a green map.

| Files | In-game size | Draws |
|---|---|---|
| `wood.png`, `herb.png`, `copper.png`, `iron.png` | 20×20 | log, leaf, orange ore, grey ore |
| `villager.png` | 14×14 | bone-white dot badge (a plain badge, no person) |
| `enemy.png` | 12×12 | red diamond |
| `door.png` | 18×18 | little arched door |
| `player_arrow.png` | 18×18 | bone-white arrowhead pointing **up** |

## 4. Interface pieces: `batch4/ui/`

| File | In-game size | Draws |
|---|---|---|
| `key_cap.png` | 28×28 | blank stone keyboard key (for "E", "Q" prompts) |
| `prompt_plate.png` | 200×40 | small plate behind "Enter the cottage" prompts |
| `input_field.png`, `input_field_focus.png` | 260×44 | frame for typing your name or searching |
| `scroll_track.png` | 14×160 | thin vertical groove |
| `scroll_grabber.png` | 14×40 | the handle that slides in it |
| `progress_frame.png`, `progress_fill.png` | 200×16 | quest progress bar: empty frame, and the gold filling |
| `slot_selected.png` | 56×56 | gold glowing corners laid over a chosen item slot (middle fully clear) |
| `level_up_banner.png` | 360×96 | ribbon and laurel announcing a new level |
| `quest_done_banner.png` | 360×96 | ribbon and seal announcing a finished quest |
| `death_emblem.png` | 160×160 | fallen crown and broken sword, for the "You have fallen" screen |
