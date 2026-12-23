# Art request, part 2, for "The Unwritten Crown"

You are helping make art for a 2D dark fantasy action RPG. Generate the 70 images below with your image generation tool, save them with **exactly** these file names, then commit and push them. Do not change any game code or any existing image except the one named under "Portrait".

## Repository and delivery

1. Open https://github.com/Sireee-builds/unwritten-crown and switch to the existing `codex-assets` branch.
2. Save every image under `codex_assets/` with the paths below.
3. Commit and push: `git push origin codex-assets`
4. When finished, list any image you could not make.

If you cannot generate images in this setup, stop and say so. Do not draw substitutes with code.

## Art style (all images)

- Match the images already in `codex_assets/`: hand-painted pixel art, dark fantasy, grounded medieval, light from the upper left. Look at `ui/panel.png` and `icons/` first.
- Palette: obsidian #17191E, ashen grey #55565B, silver #AEB2B7, antique gold #C5A36A (use sparingly), ember red #8E3935, bone #E8E2D6, deep forest green #283D32.
- Original designs only. No text, letters, logos or watermarks.

## Skill icons (1024x1024, transparent background)

One bold subject filling about 85% of the canvas, readable at 48 pixels, no border or frame (the game adds the frame).

- `skills/heavy_strike.png`: a sword smashing down, impact burst
- `skills/shield_guard.png`: a raised round shield with a silver glint
- `skills/combat_rush.png`: a charging boot with speed streaks and red energy
- `skills/whirlwind.png`: a sword spinning in a circular slash
- `skills/quick_shot.png`: two arrows loosed fast
- `skills/piercing_arrow.png`: one glowing arrow punching through a plate
- `skills/evasive_step.png`: a leaping boot with a curved motion trail
- `skills/arrow_rain.png`: many arrows falling from above
- `skills/firebolt.png`: a small blazing fire bolt
- `skills/ice_shard.png`: a sharp shard of blue ice
- `skills/mana_shield.png`: a translucent blue magic bubble
- `skills/meteor.png`: a burning rock falling
- `skills/shadow_strike.png`: a dagger slashing out of purple shadow
- `skills/quickstep.png`: a shadowy dashing figure with afterimages
- `skills/backstab.png`: a dagger plunging downward
- `skills/blade_dance.png`: a ring of spinning daggers
- `skills/holy_strike.png`: a hammer wreathed in golden light
- `skills/minor_heal.png`: cupped hands holding soft golden-green light
- `skills/divine_guard.png`: a golden winged shield
- `skills/consecration.png`: a circle of holy light on the ground

## Action and menu icons (1024x1024, transparent background)

Same rules as the skill icons.

- `hud/attack_warrior.png`: a sword mid-slash
- `hud/attack_archer.png`: a drawn bow with an arrow
- `hud/attack_mage.png`: a staff firing an arcane bolt
- `hud/attack_assassin.png`: two daggers striking
- `hud/attack_paladin.png`: a mace swinging
- `hud/dodge.png`: a figure rolling, with a motion swirl (the Space key action)
- `hud/potion.png`: a red healing potion, bold and simple
- `hud/interact.png`: an open hand
- `hud/bag.png`: a leather adventurer's backpack
- `hud/character.png`: a knight's helmeted bust
- `hud/skills.png`: an open spell book with a star
- `hud/journal.png`: a closed quest journal with a ribbon
- `hud/map.png`: a rolled parchment map
- `hud/menu.png`: an iron cog
- `hud/gold.png`: a single gold coin, no letters

## Trait icons (1024x1024, transparent background)

- `traits/brave.png`: a lion head
- `traits/agile.png`: a feather in motion
- `traits/charismatic.png`: two clasped hands
- `traits/determined.png`: a flame that will not go out
- `traits/disciplined.png`: an hourglass
- `traits/greedy.png`: a bulging coin pouch
- `traits/intelligent.png`: an owl
- `traits/resourceful.png`: a crossed axe and sickle

## Map markers (1024x1024, transparent background)

Very simple shapes with a dark outline, readable at 16 pixels.

- `markers/quest_available.png`: a golden exclamation mark
- `markers/quest_turn_in.png`: a golden question mark
- `markers/player.png`: a bright bone-white arrowhead pointing up
- `markers/chest.png`: a small treasure chest
- `markers/shop.png`: a small coin sack
- `markers/smith.png`: a small anvil
- `markers/boss.png`: a red beast skull with antlers

## Frames

These are **stretched** by the game, so: transparent outside the frame; decoration only in the corners (and at the ends, for bars); edges straight and even; center flat and calm (dark, unless it says transparent); the frame fills the canvas edge to edge.

### Square frames (1024x1024)

- `ui/skill_slot.png`: square frame for one skill on the action bar; thin border, dark center
- `ui/minimap_frame.png`: square frame around the minimap; **the center must be fully transparent**
- `ui/boss_portrait_frame.png`: ornate square frame for the boss portrait, with antler and claw details; **center fully transparent**
- `ui/window.png`: large window frame for the character, skills, journal and pause screens
- `ui/status_frame.png`: frame for the health, mana and experience box at the top left
- `ui/tracker_frame.png`: plain, quiet frame for the quest tracker
- `ui/tooltip.png`: very thin, simple frame

### Wide frames (1536x1024 canvas, the shape itself about 4 to 8 times wider than tall, centered, transparent around it)

- `ui/dialogue_frame.png`: wide dialogue box for the bottom of the screen
- `ui/name_plate.png`: small wide plaque for a speaker's or area's name
- `ui/button.png`: a wide button, resting
- `ui/button_hover.png`: the same button, lit with an antique gold edge
- `ui/button_pressed.png`: the same button, pushed in and darker
- `ui/tab.png`: a tab button, inactive
- `ui/tab_active.png`: the same tab, selected, gold underline
- `ui/boss_bar_frame.png`: long, narrow frame for the boss health bar, with claw ornaments at both ends; center transparent
- `ui/bar_frame.png`: long, narrow plain frame for health and mana bars; center transparent
- `ui/bar_fill.png`: long, narrow glossy bar fill in **greyscale only** (the game tints it red, blue or gold)
- `ui/banner.png`: a horizontal cloth banner for announcing a new area

## World map background (1536x1024, opaque)

- `ui/map_background.png`: blank aged parchment with a faint compass rose in one corner and a worn border. No geography, no text.

## Portrait (1024x1024, opaque, head and shoulders)

- `portraits/shopkeeper.png` (**replace** the existing one): a friendly middle-aged village merchant **woman**, auburn hair in a ponytail, tan skin, apron over a deep forest green dress, shelves of goods behind. Same style as `portraits/blacksmith.png`.
