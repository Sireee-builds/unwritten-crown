# Codex art request 7: monster drops, castle rooms, crests and more

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your 112 pictures for the Kingdom of Valedorn (request 6) are finished: thank you, do not paint or change them again. This file lists **88 new images** for the same kingdom.

No monsters, no walking people, no attack effects and nothing that moves: those are made elsewhere.

## What to do

1. Paint all 88 images below, one section after the other, in the same style as your finished ones.
2. After each section, make its preview sheet and push (rule 11). Do not wait for an answer: go on with the next section until everything is done.
3. If a file from the list is already in `codex_assets/batch6/`, keep it and go on with the next one.

## Rules (read first)

1. Stay on the branch you already have, `codex-assets-batch6`, and first bring the newest `main` into it: `git fetch origin`, `git switch codex-assets-batch6`, `git merge origin/main`. Save everything under `codex_assets/batch6/`, next to your finished pictures.
2. **Do not change anything outside `codex_assets/batch6/`** and no picture that is already in it. No game code.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is there.** Before painting, open these and work as the same painter:
   - your own finished pictures in `codex_assets/batch6/`: rooms in `interiors/` (above all `room_throne.png`), `furniture/`, `portraits/`, `props/`
   - items: `assets/codex/icons/` (for example `wolf_pelt.png`, `ancient_beast_fang.png`, `iron_ore.png`)
   - things to gather: `herb.png`, `herb_empty.png`, `ore_iron.png` and `ore_iron_empty.png` in `assets/environments/greenfield/props/`
   - crests and badges: `assets/codex/emblems/`; the royal gold tree: `hero_source/kingdom_walls/p_gate.png`
   - how the castle hangs together: `docs/samples/castle_layout.png`; the exact plan of its hallway: `docs/samples/castle_hall_plan.png`
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
6. **View:** props and furniture as before: seen from the front and slightly above, standing upright. The wagon is the only one seen from the side.
7. **Size:** paint props and furniture at **4 times** the in-game size listed, keeping the exact width-to-height ratio. For scale: the hero is about 48 pixels tall in the game. The other sections say their final size.
8. **Everything except rooms and portraits:** transparent background, one object per image, nothing cut off at the edges. Props and furniture stand on the bottom edge. No ground, no grass patch and no shadow under them: the game adds those.
9. **No words, letters, numbers, watermark, frame or border** on any image.
10. **Preview:** `codex_assets/batch6/preview_7_<section>.png`, for example `preview_7_drops.png`: a sheet of all new images of the section. Report any file you could not make.
11. **Put it on GitHub after every section:** commit only `codex_assets/batch6/` and push the branch `codex-assets-batch6` to `origin`. Commit the same way as before (the owner's GitHub account, **Sireee-builds**), with no other author and no "Co-authored-by" line. Do not push to `main`, do not merge into `main` and do not open a pull request. When all sections are pushed, tell the owner.

## 1. Street props, 3 images: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| CS-08 | `trader_wagon.png` | 152×104 | the travelling trader's covered wagon seen **from the side, driving to the right**: a sturdy wooden wagon, patched cream and dark green cloth roof on hoops, crates, barrels and rolled carpets tied on, pots and a lantern hanging from the side, a driver's bench at the right end and two wooden shafts reaching to the right for the horse. **Without wheels**: leave the two places for them empty and transparent, both axles visible. No horse, no people |
| CS-09 | `trader_wagon_open.png` | 152×104 | **the same wagon standing as a shop**, exactly the same size and place in the picture, also without wheels: its side flap is folded up as a small roof, behind it shelves with bottles, cloth, jewellery and blades, a carpet hanging from the counter. No horse, no people |
| CS-10 | `wagon_wheel.png` | 36×36 | one wheel for that wagon, seen exactly from the side: a perfect circle in the middle of the picture, eight wooden spokes, iron rim. The game puts it on the wagon twice and turns it |

## 2. Rooms you can enter, 5 images: `batch6/interiors/`

Final size **1792×1152**, except the hallway (not times 4). The four rooms have **exactly the same layout as your `room_throne.png`**: same wall height, same outer wall, same gap for the door in the middle of the bottom edge. Empty rooms: no furniture and no people, except what is part of the wall or floor. The game adds the rest.

| No. | File | Draws |
|---|---|---|
| RM-09 | `castle_hall.png` | **Final size 1280×2560, tall instead of wide.** Its plan is `docs/samples/castle_hall_plan.png`: put every wall and opening exactly where that picture has it. The plan shows only the places, not the look: paint it as richly as `room_throne.png`. Same back wall height, same outer wall and same door gap at the bottom as the other rooms. Polished pale stone floor, a long gold-edged dark red carpet from the bottom door straight up to the back wall. In the middle of the back wall a grand open double door with a carved crown above it (it leads to the throne room), left of it a smaller arch with stairs going up, right of it a smaller arch with dark stairs going down. In the left and in the right side wall two openings each, a carved stone post on both sides of each and a narrow red carpet leading to it from the long one. Pillars and iron wall lamps along the side walls. No doors that are closed, no furniture, no people |
| RM-10 | `room_war.png` | dark oak floor with a large worn carpet, stone walls with a **huge painted map of a kingdom with five lands** on the back wall, crossed swords, shields with the gold tree, two narrow windows. No readable words on the map |
| RM-11 | `room_barracks.png` | plain worn stone floor, strong timber beams, wall racks with spears and shields, hooks with red cloaks and helmets, a small iron stove built into the back wall, two small windows |
| RM-12 | `room_chapel.png` | pale marble floor with a long white and gold carpet, a tall round stained glass window with a golden crown and a tree in the middle of the back wall, coloured light falling on the floor, rows of candles in wall niches, slim marble pillars |
| RM-13 | `room_treasury.png` | dark square stone tiles, no windows, thick stone walls with iron bars and heavy riveted steel plates, deep wall shelves full of gold cups, coins and small boxes, two burning torches, a gold tree set into the middle of the floor |

## 3. Furniture, 6 images: `batch6/furniture/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| FU-16 | `war_table.png` | 112×64 | a big heavy oak table with a map of the kingdom on it, small carved soldiers and horses, candles, daggers holding the corners. No readable words |
| FU-17 | `bunk_bed.png` | 60×76 | a simple wooden bunk bed, grey blankets, a red cloak hanging over the rail, boots under it |
| FU-18 | `chapel_altar.png` | 96×72 | a white marble altar with gold edges, a white cloth, candles and an empty red cushion where a crown could lie |
| FU-19 | `chapel_bench.png` | 84×36 | a long carved dark wood prayer bench, seen from the front |
| FU-20 | `gold_pile.png` | 72×48 | a heap of gold coins, cups, jewels and a small open chest |
| FU-21 | `crown_stand.png` | 36×68 | an old golden crown on a red cushion under a glass cover, on a carved stone foot |

## 4. Portraits, 1 image: `batch6/portraits/`

Final size 1024×1024 (not times 4). Head and shoulders, the face large and in the middle with all headgear inside the picture, a dark, quiet background, like your other portraits.

| No. | File | Draws |
|---|---|---|
| PO-13 | `trader.png` | a broad, friendly man of about fifty with a curly dark beard and laughing eyes, a wide dark green hat with a feather, a mustard yellow coat with many pockets, a scarf, one gold earring. Behind him the shelves of his wagon and a lantern |

## 5. Things to gather, each full and taken, 10 images: `batch6/props/`

| No. | File | In-game size | Draws |
|---|---|---|---|
| GA-01 | `swamp_flower.png` | 28×28 | a swamp flower with three large pale violet petals, a white middle and dark green leaves in a bit of moss. Like `herb.png` and `ore_iron.png` in the props folder |
| GA-02 | `swamp_flower_empty.png` | 28×28 | **the same picture after the hero took it**: only the cut stems and leaves are left. Exactly the same size and place |
| GA-03 | `ash_root.png` | 32×28 | a thick twisted grey-red root growing out of cracked black earth, small ember-orange tips. Like `herb.png` and `ore_iron.png` in the props folder |
| GA-04 | `ash_root_empty.png` | 32×28 | **the same picture after the hero took it**: only the torn earth with a small hole is left. Exactly the same size and place |
| GA-05 | `ore_mythril.png` | 40×34 | a grey rock with bright silver-blue mythril veins, the same rock shape as `ore_iron.png`. Like `herb.png` and `ore_iron.png` in the props folder |
| GA-06 | `ore_mythril_empty.png` | 40×34 | **the same picture after the hero took it**: the same rock broken open, no silver left. Exactly the same size and place |
| GA-07 | `crystal_node.png` | 40×40 | a small rock with five short crystals, **plain light grey-white**: the game colours them dark violet or flame orange. Like `herb.png` and `ore_iron.png` in the props folder |
| GA-08 | `crystal_node_empty.png` | 40×40 | **the same picture after the hero took it**: the same rock with only broken stumps of crystal. Exactly the same size and place |
| GA-09 | `relic_pile.png` | 44×34 | a small heap of old white marble pieces, a cracked golden cup, a broken mask and an old coin. Like `herb.png` and `ore_iron.png` in the props folder |
| GA-10 | `relic_pile_empty.png` | 44×34 | **the same picture after the hero took it**: the same heap searched through: only marble pieces are left. Exactly the same size and place |

## 6. Monster drops and other items, 45 images: `batch6/icons/`

Final size **256×256** (not times 4), transparent. One item filling about 85% of the picture, seen slightly from above, turned a little like the items in `assets/codex/icons/`, with a strong clear outline: in the bag it is shown small, so its shape must be easy to recognise. Items that look alike must differ clearly in shape and colour.

| No. | File | Draws |
|---|---|---|
| LO-01 | `hound_fang.png` | a long yellowed dog's fang with a bit of torn brown leather collar |
| LO-02 | `bandit_purse.png` | a small worn leather purse tied with a red cord, two coins falling out |
| LO-03 | `bent_arrowheads.png` | three iron arrowheads with red feathers, bound together with string |
| LO-04 | `hammer_head.png` | the cracked iron head of a giant hammer with a splinter of its handle |
| LO-05 | `cursed_straw.png` | a bundle of dark golden straw bound with black cord, faint red sparks between the stalks |
| LO-06 | `royal_seal.png` | a round golden seal stamp with the royal tree and a red ribbon |
| LO-07 | `captains_blade.png` | the broken-off upper half of a curved black and silver blade with a wolf engraved on it |
| LO-08 | `beetle_shell.png` | a curved plate of dark grey beetle shell with small blue crystals on it |
| LO-09 | `thick_pelt.png` | a rolled thick white and grey winter wolf pelt, tied with a cord |
| LO-10 | `orc_tooth.png` | a big curved orc tusk with an iron ring around it |
| LO-11 | `shaman_charm.png` | a small ram skull on a cord with green beads and feathers |
| LO-12 | `troll_hide.png` | a folded piece of thick blue-grey troll skin with moss on it |
| LO-13 | `captains_emblem.png` | a heavy black iron badge with a tusked skull and a red cloth strip |
| LO-14 | `chief_tusk.png` | a huge broken troll tusk with a gold ring around it |
| LO-15 | `leech_extract.png` | a small round glass flask with thick dark red liquid and a cork |
| LO-16 | `dark_feather.png` | a long black feather with a green shimmer at its edge |
| LO-17 | `bone_fragment.png` | two old brown pieces of bone with moss on them |
| LO-18 | `rusted_armor.png` | a dented rusty shoulder plate with a torn green strap |
| LO-19 | `shadow_essence.png` | a small black glass bottle with violet smoke turning inside |
| LO-20 | `ancient_seal.png` | a round dark green stone seal with a carved snake |
| LO-21 | `wraith_essence.png` | a tall bottle with a ghostly green flame inside, silver top |
| LO-22 | `ember_core.png` | a round glowing orange core inside cracked black crust |
| LO-23 | `flame_pelt.png` | a rolled black pelt with glowing orange hair tips |
| LO-24 | `ashen_mask.png` | a burnt grey iron breathing mask with straps, ash on it |
| LO-25 | `lava_stone.png` | a rough black stone with bright lava cracks |
| LO-26 | `infernal_plate.png` | a jagged black and dark red armour plate with a glowing red edge |
| LO-27 | `demon_core.png` | a dark red crystal heart held by small black claws |
| LO-28 | `tyrant_core.png` | a large white-hot burning core in a broken black iron crown |
| LO-29 | `ancient_shard.png` | a sharp piece of white marble with gold lines and a violet glow in its cracks |
| LO-30 | `corrupted_steel.png` | a bent silver steel bar with violet crystals growing out of it |
| LO-31 | `abyssal_hide.png` | a folded black scaly hide with pale bone spikes |
| LO-32 | `champions_relic.png` | a broken golden laurel wreath on a blue ribbon |
| LO-33 | `executioners_seal.png` | a dark iron coin with a crescent axe on it, on a short chain |
| LO-34 | `king_fragment.png` | a broken piece of a golden crown with a violet stone |
| LO-35 | `mythril_ore.png` | a lump of grey rock with bright silver-blue metal |
| LO-36 | `mountain_herb.png` | a small bundle of silver-green herbs with tiny white flowers |
| LO-37 | `swamp_flower.png` | a cut pale violet swamp flower with two leaves |
| LO-38 | `ash_root.png` | a twisted grey-red root with ember-orange tips |
| LO-39 | `dark_crystal.png` | one sharp dark violet crystal |
| LO-40 | `flame_crystal.png` | one sharp orange-red crystal with a bright middle |
| LO-41 | `antidote.png` | a slim bottle of clear light green medicine with a leaf tied to its neck |
| LO-42 | `royal_letter.png` | a folded letter of fine paper with a red wax seal of the gold tree. No readable words |
| LO-43 | `prison_key.png` | a big old rusty iron key on a ring |
| LO-44 | `guild_badge.png` | a bronze badge with a crossed sword and staff |
| LO-45 | `queens_portrait.png` | a tiny painted portrait of a young queen in an oval golden locket |

## 7. Crests, status marks and badges, 18 images: `batch6/menu/`

Final size **256×256** (not times 4), transparent, the object in the middle and filling about 90%. **Crests** are all the same shield shape with a dark iron and gold rim, so that they are clearly one set. **Status marks** are shown only about 20 pixels large beside a health bar: one bold simple shape, few colours, thick dark outline, no shield. **City badges** are one set and **guild badges** another: inside a set keep the same size and place, and make every rank clearly richer than the one before.

| No. | File | Draws |
|---|---|---|
| UI-01 | `crest_fields.png` | a wheat sheaf and a windmill on gold and green |
| UI-02 | `crest_ironridge.png` | a snowy mountain with a crossed pickaxe and axe on steel grey and blue |
| UI-03 | `crest_shadowfen.png` | a coiled snake around a dead tree on dark green and black |
| UI-04 | `crest_ashenfall.png` | a horned flame over a black volcano on dark red and black |
| UI-05 | `crest_crownlands.png` | a broken crown with violet crystals on white marble and purple |
| UI-06 | `crest_valedorn.png` | the gold tree of `p_gate.png` under a crown on dark red, the richest of the six |
| UI-07 | `mark_poison.png` | a green drop with a small skull in it |
| UI-08 | `mark_curse.png` | a violet eye with a slit, surrounded by thorns |
| UI-09 | `mark_burning.png` | an orange-red flame with a yellow middle |
| UI-10 | `rep_1_stranger.png` | a plain round grey iron badge with an empty shield |
| UI-11 | `rep_2_known.png` | a bronze badge, a shield with a small tree |
| UI-12 | `rep_3_trusted.png` | a silver badge, a shield with the tree and two leaves |
| UI-13 | `rep_4_friend.png` | a golden badge, the tree on a red shield, a laurel wreath |
| UI-14 | `rep_5_hero.png` | a large golden badge, the tree under a jewelled crown, a wreath, red ribbons |
| UI-15 | `guild_1_iron.png` | a crossed sword and staff on a rough iron shield |
| UI-16 | `guild_2_bronze.png` | the same crossed sword and staff on a bronze shield with rivets |
| UI-17 | `guild_3_silver.png` | the same on a silver shield with small wings |
| UI-18 | `guild_4_gold.png` | the same on a golden shield with large wings and a red stone |
