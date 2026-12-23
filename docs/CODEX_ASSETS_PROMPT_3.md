# Codex art request 3: the Greenfield world, house interiors and the title screen

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. This file lists **192 images**.

## Rules (read first)

1. **Save locally only.** Work in the local clone of `unwritten-crown` on this computer and save everything under `codex_assets/batch3/`. **Do not commit. Do not push. Do not open a pull request.** The owner will check the images and push them.
2. **Do not change anything outside `codex_assets/batch3/`.** No game code, no existing images.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Look at the game first**, so your art matches: `docs/screenshots/` shows the game, and `tools/pixellab/` holds the characters and enemies. Your art stands next to them.
5. **Style:** detailed dark fantasy **pixel art**: hard edges, clean dark outline, no blur, no soft gradients, light from the upper left. Muted rich colours: obsidian `#17191E`, ashen `#55565B`, silver `#AEB2B7`, antique gold `#C5A36A` (sparingly), ember `#8E3935`, bone `#E8E2D6`, deep forest `#283D32`.
6. **View:** top-down three-quarter, like a classic 16-bit RPG. Buildings and furniture face the viewer **straight on** (front wall flat toward the camera, roof seen from slightly above). No angled or isometric buildings.
7. **Sprites:** transparent background, one object per file, no ground, no cast shadow, no words or letters (except the logo). The object's base sits at the bottom centre. Trim empty space.
8. **Size:** "in-game size" is the final pixel size. Paint large, keeping **the same width-to-height ratio**, with pixel blocks that survive shrinking (for example 6× or 8× the in-game size, each art pixel a solid square). Do not shrink them yourself.
9. When finished, make `codex_assets/batch3/preview.png`, a labelled sheet of everything, and report any file you could not make.

---

## 1. Buildings — `batch3/buildings/`
| File | In-game size | Draws |
|---|---|---|
| `cottage.png` | 136×132 | the player's family home: thatched roof, timber and plaster, chimney, door in the middle |
| `lodge.png` | 148×124 | hunter's log lodge, slate roof, antlers over the door, hides by the walls, door in the middle |
| `hall.png` | 184×148 | elder's stone hall, the grandest building, red banners, four windows, door in the middle |
| `farmhouse.png` | 136×124 | farmer's wooden house, thatched roof, door in the middle |
| `shop.png` | 144×128 | village shop: tiled roof, plaster walls, hanging sign with a coin pouch (no words), flower boxes, door in the middle |
| `forge.png` | 140×124 | blacksmith's stone forge, slate roof, smoking chimney, open work yard; **door left of centre** (about a quarter from the left) |
| `house_stone.png` | 120×120 | plain stone cottage, thatched roof, door in the middle |
| `house_tile.png` | 120×120 | plain plaster cottage, red tiled roof, door in the middle |

## 2. Village — `batch3/village/`
| File | In-game size | Draws |
|---|---|---|
| `well.png` | 60×72 | stone well with a little roof |
| `stall_red.png` | 76×68 | market stall, red and white awning |
| `stall_slate.png` | 76×68 | market stall, blue-grey awning |
| `lamp.png` | 20×60 | iron street lamp, warm glass |
| `signpost.png` | 32×46 | wooden signpost, blank boards |
| `barrel.png` | 22×26 | barrel |
| `crate.png` | 24×24 | wooden crate |
| `haystack.png` | 48×38 | haystack |
| `cart.png` | 64×44 | hay cart |
| `fence_h.png` | 32×24 | fence piece running left to right; must repeat edge to edge |
| `fence_v.png` | 12×40 | fence piece running up and down; must stack end to end |
| `anvil.png` | 40×34 | anvil on a stump |
| `furnace.png` | 64×92 | tall stone furnace, glowing mouth |
| `bench.png` | 40×24 | NEW: wooden bench |
| `notice_board.png` | 40×48 | NEW: village notice board, blank papers |
| `flower_box.png` | 32×16 | NEW: box of flowers |

## 3. Nature — `batch3/nature/`
| File | In-game size | Draws |
|---|---|---|
| `oak_0.png` | 96×116 | broad oak |
| `oak_1.png` | 96×116 | oak, different shape |
| `oak_2.png` | 96×116 | oak, different shape |
| `oak_olive.png` | 96×116 | olive-green oak |
| `pine_0.png` | 64×120 | tall pine |
| `pine_1.png` | 64×120 | pine, different shape |
| `pine_2.png` | 64×120 | pine, different shape |
| `bush.png` | 40×30 | round bush |
| `bush_berry.png` | 40×30 | bush with red berries |
| `rock.png` | 44×32 | large grey boulder, some moss |
| `rock_small.png` | 24×18 | small stones |
| `stump.png` | 28×22 | tree stump |
| `fallen_log.png` | 66×28 | fallen log |
| `tuft.png` | 18×14 | grass tuft |
| `tuft_b.png` | 18×14 | grass tuft, different |
| `reeds.png` | 18×28 | water reeds |
| `blooms_0.png` | 30×20 | patch of white flowers |
| `blooms_1.png` | 30×20 | patch of red flowers |
| `blooms_2.png` | 30×20 | patch of violet flowers |
| `blooms_3.png` | 30×20 | patch of yellow flowers |
| `mushrooms.png` | 26×20 | cluster of mushrooms |

## 4. Water and shore — `batch3/water/`
| File | In-game size | Draws |
|---|---|---|
| `bridge.png` | 176×72 | NEW: wooden plank bridge seen from above, runs left to right, rails along top and bottom |
| `lily_pad.png` | 20×14 | NEW: lily pad |
| `lily_flower.png` | 20×18 | NEW: lily pad with a white flower |
| `shore_rocks.png` | 48×20 | NEW: wet stones for the water's edge |
| `dock.png` | 64×48 | NEW: small wooden jetty for the lake |

## 5. Farm — `batch3/farm/`
| File | In-game size | Draws |
|---|---|---|
| `wheat_clump.png` | 24×30 | NEW: clump of ripe wheat |
| `crop_cabbage.png` | 20×16 | NEW: cabbage plant |
| `crop_turnip.png` | 20×18 | NEW: turnip plant |
| `scarecrow.png` | 36×60 | NEW: scarecrow |

## 6. Things to gather and open — `batch3/gather/`
The "empty" or "open" picture must be the **same object** in the same position.

| File | In-game size | Draws |
|---|---|---|
| `herb.png` | 24×24 | medicinal herb plant, soft glow |
| `herb_empty.png` | 24×24 | the same plant after picking |
| `log_pile.png` | 44×28 | stacked firewood |
| `log_pile_empty.png` | 44×28 | a few chips where the wood was |
| `ore_copper.png` | 40×34 | rock with copper veins |
| `ore_copper_empty.png` | 40×34 | the same rock mined out |
| `ore_iron.png` | 40×34 | rock with iron veins |
| `ore_iron_empty.png` | 40×34 | the same rock mined out |
| `chest.png` | 36×34 | closed treasure chest |
| `chest_open.png` | 36×34 | the same chest, open |

## 7. Goblin camp — `batch3/camp/`
| File | In-game size | Draws |
|---|---|---|
| `tent_0.png` | 84×72 | **goblin tent**: patched hides on crooked poles |
| `tent_1.png` | 84×72 | goblin tent, different patches |
| `campfire.png` | 36×40 | campfire stones and logs (flames separate, see Effects) |
| `totem.png` | 32×76 | goblin totem pole with a skull |
| `spikes.png` | 34×44 | row of sharpened stakes |
| `bones.png` | 40×22 | scattered bones and a skull |
| `goblin_banner.png` | 32×64 | NEW: ragged goblin banner |
| `goblin_rack.png` | 56×44 | NEW: rack of crude weapons |
| `cook_pot.png` | 36×36 | NEW: iron pot on a tripod |

## 8. Ruins, caves and dens — `batch3/wild/`
| File | In-game size | Draws |
|---|---|---|
| `cave.png` | 152×108 | large rocky cave mouth |
| `den.png` | 128×84 | the bear's den: rocks, claw marks, bones at the mouth |
| `pillar.png` | 28×64 | tall broken stone pillar |
| `pillar_short.png` | 28×64 | short broken pillar |
| `ruin_wall.png` | 76×50 | crumbling stone wall |
| `hut_ruin_0.png` | 118×92 | burnt, collapsed house |
| `hut_ruin_1.png` | 118×92 | collapsed house, different |

## 9. Ground textures — `batch3/ground/`
Flat ground seen from **directly above**. Square, 1024×1024, **fully opaque**, and **seamless**: the left edge must continue into the right, and top into bottom. Each image covers 256×256 game pixels (one art pixel = 4×4). Keep them even, with no single large feature that would be noticed when repeated.

| File | Draws |
|---|---|
| `grass_meadow.png` | bright meadow grass (village, grasslands) |
| `grass_forest.png` | dark forest floor, moss and fallen needles |
| `grass_grove.png` | soft mossy grass with faint glowing flecks (guardian grove) |
| `dirt_road.png` | packed dirt road with small pebbles |
| `cobble.png` | village square cobblestones |
| `camp_dirt.png` | trampled dark earth of the goblin camp |
| `rocky_ground.png` | rocky copper-hill ground |
| `farm_soil.png` | ploughed soil with furrows running left to right |
| `wheat_field.png` | dense ripe wheat seen from above |
| `sand_shore.png` | damp sand and pebbles at the water's edge |
| `flagstone_ruin.png` | cracked ancient flagstones with grass in the gaps |
| `water_deep.png` | **lake and river water**, deep blue-green with soft ripples |
| `water_shallow.png` | shallow water, lighter, stones visible |

## 10. House interiors — `batch3/interiors/`
One empty room per file, in-game size **448×288** (paint 1792×1152 or the same ratio). Show the floor, the back wall (top third, facing the viewer) and thin side walls. Leave a **doorway gap in the middle of the bottom edge**, about 64 game pixels wide. Outside the room is transparent. **No furniture** in the room picture, so the player can walk around the pieces.

| File | Room |
|---|---|
| `room_home.png` | family home: warm, humble, stone hearth on the back wall, one window |
| `room_lodge.png` | hunter's lodge: log walls, fur, trophies |
| `room_hall.png` | elder's hall: stone floor, red runner, two banners, tall windows |
| `room_farmhouse.png` | farmhouse kitchen: wooden floor, sacks, hanging herbs |
| `room_shop.png` | shop: shelves along the back wall, wooden floor |
| `room_forge.png` | smithy: dark stone floor, soot, tool wall |
| `room_house_stone.png` | simple stone cottage |
| `room_house_tile.png` | simple plaster cottage |

## 11. Furniture — `batch3/furniture/`
| File | In-game size | Draws |
|---|---|---|
| `bed.png` | 48×72 | single bed |
| `bed_double.png` | 72×76 | larger bed |
| `table.png` | 64×44 | wooden table |
| `long_table.png` | 128×48 | long hall table |
| `chair.png` | 24×36 | chair |
| `stool.png` | 20×20 | stool |
| `elder_chair.png` | 40×60 | carved high-backed chair |
| `hearth.png` | 72×80 | stone fireplace without flames |
| `cupboard.png` | 48×64 | cupboard |
| `wardrobe.png` | 48×72 | wardrobe |
| `bookshelf.png` | 56×64 | shelf of books and scrolls |
| `shop_shelf.png` | 72×64 | shelf of jars, bread and potions |
| `shop_counter.png` | 112×44 | shop counter with scales |
| `sacks.png` | 40×36 | grain sacks |
| `cooking_pot.png` | 32×36 | cauldron |
| `bucket.png` | 20×24 | water bucket |
| `loom.png` | 64×60 | weaving loom |
| `workbench.png` | 80×48 | workbench with tools |
| `weapon_rack.png` | 56×52 | rack of swords and bows |
| `armor_stand.png` | 32×56 | armour on a stand |
| `quench_tub.png` | 40×32 | water tub for hot metal |
| `rug_red.png` | 96×56 | red woven rug, seen from above |
| `rug_green.png` | 96×56 | green woven rug |
| `pelt_rug.png` | 72×56 | bear-pelt rug |
| `trophy_antlers.png` | 48×32 | antlers to hang on a wall |
| `wall_banner.png` | 28×56 | cloth banner |
| `candle_stand.png` | 16×40 | standing candle |
| `plant_pot.png` | 20×28 | potted plant |
| `map_table.png` | 72×48 | table with a map |

## 12. Effects and moving things — `batch3/effects/`
Animated files are **one horizontal strip** of equal square-aligned cells, first frame on the left, the object in the same place in every cell. Transparent.

| File | Frames | Frame size in game | Draws |
|---|---|---|---|
| `fire_campfire.png` | 4 | 32×32 | campfire flames |
| `fire_furnace.png` | 4 | 32×32 | furnace / hearth flames |
| `smoke.png` | 4 | 32×48 | chimney smoke puffs |
| `water_sparkle.png` | 4 | 16×16 | glint on water |
| `slash.png` | 4 | 72×72 | white sword swing arc |
| `spark.png` | 4 | 24×24 | hit sparks |
| `puff.png` | 5 | 16×16 | dust puff |
| `ice_burst.png` | 4 | 56×56 | ice shattering |
| `firebolt.png` | 4 | 16×16 | flying fireball, moving right |
| `arcane_bolt.png` | 4 | 12×12 | purple magic bolt, moving right |
| `arrow.png` | 1 | 22×5 | arrow pointing right |
| `stone.png` | 1 | 12×12 | thrown stone |
| `ring_gold.png` | 1 | 64×64 | golden holy ring on the ground |
| `ring_arcane.png` | 1 | 64×64 | purple magic ring |

## 13. Title screen background — `batch3/menu/`
The landing page scene, in five layers that move separately. Paint each at **1536×864** (16:9). All share the same horizon and line up when stacked. All except the sky are transparent where empty. Keep the **centre** of the picture calm: the logo and buttons will sit there.

| File | Layer (back to front) |
|---|---|
| `sky.png` | evening sky with soft clouds; fully opaque |
| `mountains.png` | distant mountains |
| `castle.png` | the royal castle on its hill |
| `village.png` | Ashbrook village, windows lit |
| `trees.png` | dark foreground trees framing left and right; the middle stays open |

## 14. Title screen animation — `batch3/menu_anim/`
Transparent. Strips follow the rule in section 12. Paint large.

| File | Frames | Draws |
|---|---|---|
| `cloud_0.png` | 1 | drifting cloud |
| `cloud_1.png` | 1 | drifting cloud |
| `cloud_2.png` | 1 | drifting cloud |
| `birds.png` | 4 | small flock flapping |
| `castle_flag.png` | 4 | banner waving in the wind |
| `menu_smoke.png` | 4 | chimney smoke |
| `window_glow.png` | 1 | soft warm glow for windows |
| `firefly.png` | 1 | single firefly glow |
| `leaf.png` | 4 | leaf turning as it falls |
| `torch_flame.png` | 4 | torch flame |

## 15. Logo and title lettering — `batch3/logo/`
The text must be spelled exactly **THE UNWRITTEN CROWN**. Check every letter before saving. Style: engraved fantasy serif, weathered silver with a thin antique-gold edge, on transparency.

| File | Size | Draws |
|---|---|---|
| `emblem.png` | 1024×1024 | the logo mark: a broken or unfinished crown with a quill, no text |
| `wordmark.png` | 1536×512 | the words THE UNWRITTEN CROWN, on two lines ("THE UNWRITTEN" small above a large "CROWN") |
| `logo_full.png` | 1536×1024 | emblem above the wordmark, centred |
| `wordmark_line.png` | 1536×256 | the same lettering on a single line, for the website header |
| `app_icon.png` | 1024×1024 | the emblem on a dark obsidian square, readable when tiny |
| `web_cover.png` | 1536×864 | opaque cover picture: the castle at dusk with the full logo centred |

## 16. Title screen buttons and settings controls — `batch3/menu_ui/`
**No words on any of these**; the game writes the text.

| File | Size | Draws |
|---|---|---|
| `menu_button.png` | 1024×192 | wide ornate button plate, stretches in the middle |
| `menu_button_hover.png` | 1024×192 | the same, gold lit |
| `menu_button_pressed.png` | 1024×192 | the same, pushed in |
| `menu_button_disabled.png` | 1024×192 | the same, dull grey |
| `icon_new_game.png` | 256×256 | quill and blank page |
| `icon_continue.png` | 256×256 | open road arrow |
| `icon_load.png` | 256×256 | open chest with scrolls |
| `icon_settings.png` | 256×256 | gear |
| `icon_credits.png` | 256×256 | laurel wreath |
| `icon_exit.png` | 256×256 | open door |
| `save_slot.png` | 1024×256 | frame for one saved game |
| `slider_track.png` | 1024×96 | volume slider groove |
| `slider_knob.png` | 128×128 | slider handle, a round gem |
| `check_off.png` | 128×128 | empty tick box |
| `check_on.png` | 128×128 | ticked box |
| `credits_frame.png` | 1024×1024 | tall parchment frame, empty |
| `loading_emblem.png` | 512×512 (4 frames in a row, so 2048×512) | small crown glowing brighter, for loading |
| `menu_divider.png` | 1024×64 | ornamental line |

## 17. Villager portraits — `batch3/portraits/`
Painted busts in the **same style and framing** as `codex_assets/portraits/blacksmith.png`, 1024×1024, opaque background that fits the person.

| File | Who |
|---|---|
| `mother.png` | Mira, the player's mother: woman, dark brown braid, fair skin, farm clothes, gentle face |
| `hunter.png` | Bram, village hunter: man, short black hair, tan skin, sharp eyes, travelling leathers |
| `elder.png` | Elder Osric: old man, shaved white head, olive skin, calm, long robe |
| `farmer.png` | Hale, farmer: messy ash-blonde hair, olive skin, cheerful, work clothes |
| `villager_1.png` | Wenna, weaver: woman, silver braid, very pale skin, calm |
| `villager_2.png` | Corin, carter: man, messy auburn hair, brown skin, patched tunic |
| `villager_3.png` | Pell, apprentice smith: copper ponytail, deep brown skin, leather apron |

## 18. Boss art that must now be a bear — `batch3/boss/`
The boss is a **huge brown bear with patches of moss** (see `tools/pixellab/bear/`). **No antlers.**

| File | Size | Draws |
|---|---|---|
| `ancient_forest_beast.png` | 1024×1024 | painted boss portrait, same style as the other portraits |
| `boss_marker.png` | 512×512 | snarling bear head icon for the map, transparent |
