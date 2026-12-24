# Codex art request 6: the Kingdom of Valedorn

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. The next map is a kingdom: a royal city with five lands around it. This file lists **118 images**: only what the game does not have yet. No monsters, no walking people, no attack effects, no item pictures and no menus: those are made elsewhere.

## Two steps

**Step 1: 15 samples, marked ★ below.** Paint only these, make the preview sheet, and **stop**. The owner approves the look first.

**Step 2: the other 103.** Start only when the owner says "go on with step 2". Work through the sections in order and make a preview sheet after each one.

## Rules (read first)

1. Run `git pull` on `main` first, then work on a branch called `codex-assets-batch6` (make it from `main`; if it is already there, continue on it). Save everything under `codex_assets/batch6/`.
2. **Do not change anything outside `codex_assets/batch6/`.** No game code, no existing images.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is already in the game.** Before painting, open these and work as the same painter:
   - buildings and nature: `assets/environments/greenfield/props/` (above all `cottage.png`, `windmill.png`, `hall.png`, `great_oak.png`, `ruin_tower.png`, `cliff_rock.png`)
   - the city's stone: `hero_source/kingdom_walls/p_gate.png`, `p_tower.png` and `p_wallall.png` (grey stone, dark red banners with a gold tree). These walls are finished: do not paint them again
   - rooms: `assets/codex/interiors/`; furniture: `assets/codex/furniture/`; ground: `assets/codex/ground/`; portraits: `assets/codex/portraits/`
   - when a line says "not a copy of", open that picture for its quality and scale, and design something clearly different: players know the old one from the village
   - where it all goes: `docs/samples/kingdom_big_layout.png` (layout only, put together from old art)
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
6. **View:** the same as `cottage.png`: seen from the front and slightly above, standing upright, front side facing the viewer. Not isometric, not turned to the side.
7. **Size:** paint props and furniture at **4 times** the in-game size listed, keeping the exact width-to-height ratio. For scale: the hero is about 48 pixels tall in the game and `cottage.png` is 136×132.
8. **Props and furniture:** transparent background, one object per image, nothing cut off at the edges, the object standing on the bottom edge. No ground, no grass patch and no shadow under it: the game adds those.
9. **No words, letters, watermark, frame or border** on any image. A shop shows what it sells by a carved picture on its sign.
10. **Preview:** `codex_assets/batch6/preview_<section>.png` (for step 1: `preview_step1.png`), a sheet of the new images next to `cottage.png` and `windmill.png` at the same scale. Report any file you could not make.
11. **Put it on GitHub when a step is finished:** commit only `codex_assets/batch6/` and push the branch `codex-assets-batch6` to `origin`. Commit with the owner's GitHub account, **Sireee-builds**, with no other author and no "Co-authored-by" line. Do not push to `main`, do not merge and do not open a pull request. Then tell the owner that it is pushed.

## 1. Royal Fields: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| RF-01 ★ | `stone_bridge.png` | 256×104 | a wide old stone bridge crossing a river from left to right, seen like `bridge.png` in the props folder: flat paved walkway, low walls on both sides, moss. No water |
| RF-02 ★ | `watermill.png` | 168×168 | a mill of stone and timber with a thatched roof and a large wooden water wheel on its right side. No water |
| RF-03 | `red_barn.png` | 168×144 | a large farm barn of weathered dark red boards on a stone base, thatched roof, big double door, hay loft window with a hoist |
| RF-04 | `toll_gate.png` | 176×112 | a small guard hut of timber with a striped wooden barrier across the road to its right, a coin box and a lantern |
| RF-05 | `bandit_banner.png` | 36×72 | a torn black cloth on a rough pole, painted with two crossed daggers in dark red |

## 2. Ironridge: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| IR-01 | `cliff_wall.png` | 192×168 | a straight piece of tall grey mountain cliff with a flat top edge. **Its left and right sides fit together** when several stand side by side |
| IR-02 | `cliff_corner.png` | 104×168 | the outer end of `cliff_wall`: the same rock, its left side joins the straight piece, its right side is a rounded rocky corner |
| IR-03 | `cliff_stairs.png` | 112×168 | a steep flight of worn stone steps cut into the same cliff, from the bottom to the top edge, rock on both sides |
| IR-04 | `snow_pine.png` | 80×136 | the pine of `pine_2.png` heavy with snow |
| IR-05 | `snow_rocks.png` | 88×64 | a group of grey boulders with thick snow on top and small icicles |
| IR-06 ★ | `mine_entrance.png` | 168×132 | a mine opening in a grey cliff with snow on top: heavy timber beams, a lantern on each side, dark inside |
| IR-07 | `rail_straight.png` | 64×40 | a piece of iron rails on wooden sleepers running left to right, seen from above like a floor. Its left and right ends fit together |
| IR-08 | `rail_bend.png` | 64×64 | the same rails turning from the left edge to the bottom edge, fitting `rail_straight` |
| IR-09 | `mine_cart.png` | 56×48 | a small iron-bound wooden cart full of grey ore, seen from the side |
| IR-10 | `crystals.png` | 72×80 | a cluster of tall sharp crystals growing out of rock, **plain light grey-white**: the game colours them blue, red or purple |
| IR-11 | `stalagmites.png` | 88×80 | a group of dark grey pointed cave rocks, wet and shiny |
| IR-12 | `orc_totem.png` | 48×116 | a tall carved war totem: a broad orc face with heavy jaw and big lower tusks, a ram skull with horns on top, iron bands, dark red war paint. Not a goblin: no long ears, no green cloth |
| IR-13 | `orc_banner.png` | 56×112 | a torn dark red war banner on a rough spear, painted in black with an orc's tusked skull above two crossed axes, iron chains at the ends of the crossbar |

## 3. Shadowfen: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| SF-01 ★ | `swamp_tree.png` | 160×196 | a giant dead swamp tree with thick arched roots, hanging moss and a hollow in the trunk, dark green and grey |
| SF-02 | `cemetery_gate.png` | 136×128 | an open rusty iron gate between two mossy stone posts with stone skulls on top |
| SF-03 | `iron_fence.png` | 96×52 | rusty iron cemetery fence with spikes on a low mossy stone base. Its left and right ends fit together |
| SF-04 | `crypt.png` | 136×132 | a small old stone tomb house with a heavy cracked door, moss, two dead candles |
| SF-05 | `temple_front.png` | 232×196 | the front of a half-sunken ancient temple: cracked dark green stone, four columns, a dark doorway with steps, carvings of snakes, hanging roots |
| SF-06 | `hooded_statue.png` | 56×112 | a tall weathered statue of a hooded figure holding a bowl in both hands, moss on the shoulders |
| SF-07 | `brazier.png` | 40×64 | a black iron fire bowl on three legs with **pale white-grey flames**: the game colours them green, red or purple |
| SF-08 | `witch_hut.png` | 152×156 | a crooked old hut on stilts of twisted roots, mossy sagging roof, one round window with a sickly green light, dried herbs, bone charms and small bottles hanging from the eaves, a black pot by the door |

## 4. Ashenfall: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| AF-01 | `rock_spire.png` | 96×176 | a tall sharp spire of black volcanic rock with thin glowing orange cracks near its foot |
| AF-02 ★ | `demon_portal.png` | 132×156 | a ring of black volcanic rock with chains and carved horns, filled with dark red fire |
| AF-03 | `broken_catapult.png` | 120×92 | a burnt wooden war catapult, one wheel broken, arm snapped |
| AF-04 | `giant_ribcage.png` | 176×112 | the huge old ribs and spine of a dragon-like beast, half sunk in the ground |
| AF-05 | `weapon_heap.png` | 80×56 | rusted swords, broken shields, helmets and a torn flag piled up after a battle |
| AF-06 | `flame_throne.png` | 120×152 | a huge throne of black rock and iron spikes with glowing lava cracks and chains |

## 5. Forgotten Crownlands: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| FC-01 ★ | `broken_king_statue.png` | 96×144 | an ancient white marble statue of a crowned king on a square base: one arm and half of the face broken off, cracks, a few faint purple crystals |
| FC-02 | `marble_stairs.png` | 176×88 | wide cracked white marble steps leading up, with low side walls |
| FC-03 | `stone_hand.png` | 112×120 | the hand of a colossal broken marble statue reaching out of the ground |
| FC-04 | `corrupted_castle.png` | 360×288 | the front of a dead king's castle: pale cracked stone, broken towers, black roots and purple crystals growing through it, a tall dark doorway |
| FC-05 | `dungeon_door.png` | 80×104 | a heavy iron door in a stone arch with a crown-shaped lock |
| FC-06 | `sarcophagus.png` | 96×64 | a royal stone coffin with a knight carved on its lid, seen slightly from above |
| FC-07 | `rune_circle.png` | 192×120 | a ring of worn carved signs lying flat on the floor, seen at the game's angle so it looks like a wide oval, pale stone colour. No readable letters |
| FC-08 | `forgotten_throne.png` | 120×168 | a tall throne of cracked white marble and dull gold, a broken crown carved above it, purple crystals at its foot |

## 6. Pathways and grounds: `batch6/ground/`

Final size 1024×1024 (not times 4). Seen from straight above, **seamless on all four sides**, evenly lit, no large single object that would repeat visibly.

| No. | File | Draws |
|---|---|---|
| GR-01 | `city_paving.png` | the streets of the royal city: neat light grey paving stones, slightly worn, a little moss between them |
| GR-02 | `castle_tiles.png` | the castle's courtyard: large square pale stone tiles, some with a small carved tree in the middle, thin dark joints |
| GR-03 | `mountain_stone.png` | bare grey mountain rock with gravel and thin cracks |
| GR-04 ★ | `snow.png` | trodden mountain snow with small stones and blades of dead grass showing through |
| GR-05 | `cave_floor.png` | dark, damp, uneven cave rock with small pebbles |
| GR-06 | `swamp_mud.png` | black-green swamp mud with small puddles, dead leaves and moss |
| GR-07 | `volcanic_rock.png` | cracked black volcanic rock with grey ash in the cracks. No glow |
| GR-08 | `lava.png` | slow glowing orange lava with darker crusts floating on it: the game makes it move |
| GR-09 | `marble_floor.png` | old white marble slabs, cracked and dusty, with thin grey veins and some gaps |

## 7. City buildings: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| CB-01 ★ | `castle_front.png` | 384×288 | the middle part of the royal castle: a tall grey stone keep with a great arched door, stained glass windows, slate-blue pointed roofs, two round towers, long dark red banners with the same gold tree as on `p_gate.png`. Its left and right sides end in plain wall, because side wings are joined on |
| CB-02 | `castle_wing.png` | 240×208 | a side wing that joins the **right** side of `castle_front.png`: same stone, slate-blue roof, tall windows, one corner tower at its right end. The game mirrors it for the left side |
| CB-03 ★ | `city_house_blue.png` | 112×156 | a tall, narrow town house: three floors, grey stone and dark timber, steep slate-blue roof, one chimney, lit windows, a small door with a step |
| CB-04 | `city_house_red.png` | 128×152 | a second, wider town house: two floors and an attic, pale plaster with dark timber, dark red tiles, a small wooden balcony with flowers |
| CB-05 | `mansion.png` | 224×184 | a rich family's stone house: wide front, pillars beside the door, slate-blue roof with four small windows, ivy, two stone lions |
| CB-06 ★ | `robe_maker.png` | 148×144 | the robe maker's shop: stone ground floor, timber upper floor, blue tiled roof, a show window with a robe on a stand, a hanging sign with a carved robe |
| CB-07 | `jeweller.png` | 140×144 | the jeweller's shop: pale stone, narrow barred windows with a glint of gold, dark green roof, a hanging sign with a carved ring |
| CB-08 | `potion_shop.png` | 140×148 | the potion shop: crooked timber house, purple-grey roof, round window with coloured bottles, dried herbs by the door, a hanging sign with a carved flask |
| CB-09 | `spellbook_shop.png` | 144×156 | the spellbook shop: old dark stone with a round corner tower and star-shaped window, midnight blue roof, a hanging sign with a carved open book |
| CB-10 | `guild_hall.png` | 208×172 | a strong hall of stone and heavy timber, crossed sword and staff above a wide double door, shields on the wall, two torches |
| CB-11 | `tavern.png` | 176×156 | a big friendly inn: two timber floors, warm lit windows, beer barrels beside the door, a hanging sign with a carved mug |
| CB-12 ★ | `city_forge.png` | 184×152 | the royal city's great forge, much bigger and richer than `forge.png`: thick grey stone walls, slate-blue roof, two tall chimneys, an open front with a roaring furnace, a huge iron hammer and anvil inside, racks of finished swords, a hanging sign with a carved hammer and anvil |
| CB-13 | `town_house_red.png` | 124×140 | a neat city home with a new design, not a copy of `house_tile.png`: grey stone ground floor, white plaster and dark timber above, red tiled roof with one small roof window, blue shutters, an iron lantern by the door |
| CB-14 | `town_house_straw.png` | 128×136 | a well-kept older city home with a new design, not a copy of `house_stone.png`: round stone corner, thick trimmed straw roof with a patterned ridge, a green round-topped door, ivy on one side |
| CB-15 | `town_house_small.png` | 104×120 | a small, narrow craftsman's home with a new design, not a copy of `cottage.png`: brick and timber, steep brown shingle roof, one chimney, a wooden bench under the window, a washing line hook on the wall |

## 8. Street props: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| CS-01 | `fountain.png` | 112×104 | a round stone fountain for the market square, two bowls, a carved tree on top, clear water |
| CS-02 | `king_statue.png` | 72×136 | a bronze statue of a crowned king with a sword, point down, on a stone base with wreaths |
| CS-03 | `royal_banner.png` | 40×104 | a long dark red banner with the gold tree of `p_gate.png` on an iron pole |
| CS-04 | `hedge.png` | 80×40 | a neat square-cut green hedge for the castle garden. Its left and right ends fit together |
| CS-05 | `stone_steps.png` | 144×64 | broad pale stone steps leading up to the castle door, a low wall on each side |
| CS-06 | `market_stall_1.png` | 120×100 | a rich city market stall with a new design, not a copy of `stall_red.png`: carved dark wood posts, a dark red and gold cloth roof with a scalloped edge, neat trays of fruit, bread and cheese, a brass scale |
| CS-07 | `market_stall_2.png` | 120×100 | a foreign trader's stall with a new design, not a copy of `stall_slate.png`: a deep blue and silver cloth roof, folded silks, spice bowls, small carpets, hanging brass lamps |

## 9. Treasure chests, one kind for each region: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| CH-01 | `chest_fields.png` | 36×34 | a sturdy farm chest of honey-coloured oak with iron bands, a carved wheat sheaf on the lock plate, a bit of straw caught in the hinges. Closed |
| CH-02 | `chest_fields_open.png` | 36×34 | **the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png` |
| CH-03 | `chest_mountain.png` | 36×34 | a heavy miner's chest of dark steel plates and thick rivets, frost on the edges, blue-white crystals set in the corners. Closed |
| CH-04 | `chest_mountain_open.png` | 36×34 | **the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png` |
| CH-05 | `chest_swamp.png` | 36×34 | an old chest of black-green swollen wood with moss and small mushrooms, tarnished bronze bands shaped like snakes, a snake-head lock. Closed |
| CH-06 | `chest_swamp_open.png` | 36×34 | **the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png` |
| CH-07 | `chest_ash.png` | 36×34 | a chest of black volcanic rock and scorched iron, short horns on the corners, thin glowing orange cracks, a demon-face lock. Closed |
| CH-08 | `chest_ash_open.png` | 36×34 | **the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png` |
| CH-09 | `chest_crown.png` | 36×34 | a chest of cracked white marble and dull gold, a broken crown on the lock, small purple crystals growing from one corner. Closed |
| CH-10 | `chest_crown_open.png` | 36×34 | **the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png` |
| CH-11 ★ | `chest_city.png` | 36×34 | a royal chest of polished dark red wood and bright gold, the gold tree of `p_gate.png` on the front, a crown-shaped lock. Closed |
| CH-12 ★ | `chest_city_open.png` | 36×34 | **the same chest with its lid open**, dark and empty inside, exactly the same size and place in the picture as the closed one, like `chest.png` and `chest_open.png` |

## 10. Rooms you can enter: `batch6/interiors/`

Final size 1792×1152 (not times 4). **Exactly the same layout as `assets/codex/interiors/room_hall.png`**: same wall height, same outer wall, same gap for the door in the middle of the bottom edge. Empty rooms: no furniture and no people, except what is part of the wall. The game adds the rest.

| No. | File | Draws |
|---|---|---|
| RM-01 ★ | `room_throne.png` | marble floor, gold-edged dark red carpet from the door to a raised platform at the back wall, marble pillars, tall stained glass windows, dark red banners with the gold tree |
| RM-02 | `room_dining.png` | dark polished wood floor, a grand fireplace in the back wall, tapestries, tall windows, two iron candle rings |
| RM-03 | `room_gallery.png` | patterned tile floor with a long blue carpet, wood panels, **a row of empty places on the wall** where paintings are hung by the game, tall windows between them |
| RM-04 | `room_royal_bed.png` | thick carpet over pale wood, blue and gold wall cloth, a small fireplace, curtained windows |
| RM-05 | `room_cells.png` | damp dark stone, drains in the floor, rusty rings and chains on the wall, two torches, one tiny barred window high up |
| RM-06 | `room_tavern.png` | worn wooden floor, big stone fireplace, timber beams, mugs on wall shelves, warm light |
| RM-07 | `room_guild.png` | stone floor, weapons and hunting trophies on the back wall, a large faded map, shields, two torches |
| RM-08 | `room_books.png` | dark blue-green floor tiles with a star pattern, the back wall full of old books up to the ceiling, blue candles. Also used as the castle library |

## 11. Furniture: `batch6/furniture/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| FU-01 | `kings_throne.png` | 64×104 | a tall carved throne of dark wood and gold, red velvet, the gold tree on its back |
| FU-02 | `royal_table.png` | 168×72 | a long table with a white and red cloth, silver plates, candles, roast and fruit |
| FU-03 | `painting_king.png` | 56×64 | a gold-framed oil painting of a stern crowned king with a grey beard |
| FU-04 | `painting_turned.png` | 56×64 | the plain back of a framed painting: bare wood, cloth and nails, dust |
| FU-05 | `painting_queen.png` | 56×64 | the same frame: a gentle young queen holding a baby wrapped in a red blanket with gold thread |
| FU-06 | `cell_bars.png` | 96×88 | a wall of rusty iron bars with a barred door in the middle, closed. Its left and right ends fit together |
| FU-07 | `straw_bed.png` | 64×40 | a poor bed of straw on boards with a torn blanket |
| FU-08 | `robe_stand.png` | 40×76 | a tailor's wooden dummy wearing an unfinished deep blue robe with pins and a measuring tape |
| FU-09 | `cloth_rolls.png` | 72×60 | a wooden rack with rolls of coloured cloth |
| FU-10 | `jewel_case.png` | 80×56 | a glass-topped wooden show case with rings and necklaces on dark velvet |
| FU-11 | `alchemy_table.png` | 88×68 | a table with glass flasks, coloured liquids, a small burner, herbs and a mortar |
| FU-12 | `book_stand.png` | 40×60 | a carved stand with a large open spellbook, faint blue signs on the pages. No readable letters |
| FU-13 | `tavern_bar.png` | 152×72 | a long wooden bar with mugs, a beer tap and small barrels behind it |
| FU-14 | `royal_bed.png` | 96×116 | a grand four-poster bed: carved dark wood and gold, tied-back dark red velvet curtains, white fur blanket, the gold tree on the headboard |
| FU-15 | `royal_wall_banner.png` | 40×80 | a dark red wall banner with gold fringe and the gold tree of `p_gate.png`, on a gold-tipped rod. No pole below it |

## 12. Portraits: `batch6/portraits/`

Final size 1024×1024 (not times 4). Head and shoulders, the face large and in the middle with all headgear inside the picture, a dark, quiet background, like the portraits already in the game.

| No. | File | Draws |
|---|---|---|
| PO-01 | `goblin_lord.png` | boss of the goblin camp: heavy green face, tusks, small angry orange eyes, long ears with a gold ring, spiked iron crown, grey-white fur collar, large animal skull on his shoulder, crossed leather straps with a gold buckle. Brutal and proud, not funny. **Look at `docs/samples/codex5/goblin_lord_game_art.png`**: same clothes, colours and face |
| PO-02 | `tax_captain.png` | a captain of the king: open-faced steel helmet with a big black feather plume, hard cold eyes, polished steel armour with gold edges, dark red cloak with a gold clasp, the king's dark red flag with a gold crown behind him. On foot, no horse. **Look at `docs/samples/codex5/tax_collector_game_art.png`**: same clothes and colours |
| PO-03 | `king.png` | a tired, proud ruler of about fifty-five: short grey beard, heavy gold crown, dark red robe with white fur, eyes that hide something, the throne room dim behind him |
| PO-04 | `royal_advisor.png` | a thin, clever man of about sixty: shaved head, narrow smile, black and dark blue robe, silver chain of office, a dark corridor behind him |
| PO-05 | `guard_captain.png` | a strong woman of about forty: dark skin, short black braids, steel armour with a dark red sash and the gold tree, castle wall behind her |
| PO-06 ★ | `guild_master.png` | the master of the Adventurers Guild: a woman of about fifty, short grey hair, a scar across one eyebrow, calm and sharp eyes, dark leather coat with a fur collar and a silver guild badge, a hall with hunting trophies dim behind her |
| PO-07 | `robe_maker.png` | an elegant man of about forty-five: neat dark moustache, small round glasses, deep blue waistcoat, pins in his collar, rolls of cloth behind him |
| PO-08 | `jeweller.png` | a small old woman: white hair in a bun, a magnifying glass on a chain, many fine rings, a warm lamp and jewels behind her |
| PO-09 | `potion_seller.png` | a cheerful young man: messy red hair, stained green apron, one singed eyebrow, shelves of glowing bottles behind him |
| PO-10 | `book_keeper.png` | a very old man: long white beard, blind pale eyes, midnight blue hood with silver stars, walls of old books behind him |
| PO-11 | `master_smith.png` | a huge bald man: soot on his face, thick black beard in two braids, leather apron, the great forge glowing behind him |
| PO-12 | `tavern_keeper.png` | a round, laughing woman of about fifty: rosy cheeks, brown curls under a cloth, rolled-up sleeves, the warm tavern behind her |
