# Codex art request 8: loading picture, endings, the eight adventurers and the hero's own house

**Status: waiting.** Nothing below is painted yet. This is everything that Codex still has to do: **32 pictures**. All pictures of requests 1 to 7 are finished and in the game.

| Section | Pictures | What the game does until then |
|---|---|---|
| 1. The city, for the loading screen | 1 | shows the picture from the character creator |
| 2. The three endings | 3 | shows the ending as text on a dark page |
| 3. Portraits of the eight adventurers | 8 | nothing: they come with the Adventurers Guild (`GUILD_PLAN.md`). PixelLab draws the walking people **from these portraits**, so they must come first |
| 4. The hero's own house in the city | 20 | nothing: the house can be bought when these are painted |

Sections 1, 2 and 4 can go into the game as soon as they are painted. If there is only room for a few pictures, paint them in this order.

---

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your pictures from the earlier requests are finished: thank you, do not paint or change them again. This file lists **32 new images**.

## Rules (read first)

1. Bring the newest `main` into a new branch: `git fetch origin`, `git switch -c codex-assets-batch8 origin/main`. Save everything under `codex_assets/batch8/`.
2. **Do not change anything outside `codex_assets/batch8/`.** No game code.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is there.** Before painting, open these and work as the same painter: `assets/codex/backgrounds/creation.png`, the portraits in `assets/codex/portraits/` (above all `king.png` and `guild_master.png`), and for the city `docs/samples/kingdom_big_layout.png`, `assets/environments/kingdom/props/castle_front.png` and `assets/environments/kingdom/props/city_gate.png`.
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, no blur. Light comes from the upper left.
6. **No words, letters, numbers, watermark, frame or border** on any image.
7. **The hero can be a boy or a girl** with any hair. In the endings show the hero only from behind or far away, in a long dark blue hooded cloak, so that the picture fits both.
8. **Preview:** `codex_assets/batch8/preview_8_<section>.png`, a sheet of all new images of the section.
9. **Put it on GitHub after every section:** commit only `codex_assets/batch8/` and push the branch `codex-assets-batch8` to `origin`. Commit the same way as before (the owner's GitHub account, **Sireee-builds**), with no other author and no "Co-authored-by" line. Do not push to `main`, do not merge into `main` and do not open a pull request.

## 1. The loading picture, 1 image: `batch8/story/`

Final size **1920x1080**. Keep the lower quarter quiet and dark: the loading bar stands there. On a phone the left and right edges are cut off a little, so nothing important goes there.

| No. | File | Draws |
|---|---|---|
| UI-P-03 | `loading_valedorn.png` | the city of Valedorn seen from the king's road in the early morning: golden wheat on both sides, the long white-grey city wall with its towers and the great west gate, red and gold banners with the golden tree, behind it the roofs and the castle, a snowy mountain far on the right, a dark red glow of fire far on the left |

## 2. The three endings, 3 images: `batch8/story/`

Final size **1920x1080**, the lower third quiet and dark: the text of the ending stands there. All three show the same throne room as `assets/codex/interiors/room_throne.png`, seen from the door.

| No. | File | Draws |
|---|---|---|
| UI-P-04 | `ending_wear.png` | **Wear the crown.** The hero sits on the throne, far away and small, with the crown on the hood. The whole court kneels on both sides. Warm gold light from the high windows. Old King Edric stands beside the throne without a crown, with a hand on the back of it, proud and relieved |
| UI-P-05 | `ending_share.png` | **Share the crown.** The throne is empty and the crown lies on a round table in the middle of the hall. Around it stand people of all kinds as equals: a farmer, a smith, a guild fighter, a guard, a noble, the king, and the hero from behind. Bright, simple daylight |
| UI-P-06 | `ending_break.png` | **Break the crown.** The crown lies in two pieces on the steps of the empty throne, a last thread of violet light leaves it and fades. The hero walks away toward the open door, from behind, into the morning. Dust in the light, no other people |

## 3. The eight adventurers, 8 images: `batch8/portraits/`

Final size **1024x1024**. Head and shoulders, the face large and in the middle with all headgear and hair inside the picture, a dark, quiet background, like your other portraits. Eight clearly different faces, ages and colours: one must tell them apart at a small size.

| No. | File | Draws |
|---|---|---|
| PO-16 | `garrick.png` | warrior: a big man of forty, scarred, short black beard, dented steel shoulder plates, a red scarf, the grip of a long two-handed sword over his shoulder |
| PO-17 | `nyra.png` | assassin: a slim young woman with short white hair and a dark half mask over nose and mouth, dark violet leather, cool grey eyes |
| PO-18 | `liora.png` | healer: a gentle woman of thirty with brown skin and a long golden braid, a cream and green robe, the small golden sun of her staff beside her face |
| PO-19 | `kestrel.png` | archer: a lean man of twenty-five with copper hair and freckles, a cloak with feathers on the shoulders, leather armour, a longbow behind him |
| PO-20 | `torren.png` | shield knight: a very tall man of fifty with a grey beard, heavy blue plate, the edge of a wide shield in front of his chest |
| PO-21 | `halla.png` | spear dancer: a quick woman of twenty-eight with dark skin and shaved sides, a bright yellow sash over one shoulder, a confident smile, a spear behind her |
| PO-22 | `corvin.png` | storm caller: a thin, serious man of thirty-five with long black hair, a grey coat with silver thread, a small blue spark from a short wand lighting his face from below |
| PO-23 | `edda.png` | alchemist: a short, cheerful woman of sixty with round goggles pushed up into curly grey hair, a stained apron, small colourful bottles on a belt over her shoulder |

## 4. The hero's own house in Valedorn, 20 images: `batch8/house/`

The hero can buy a run-down house in the city and improve it twice. It is the same house each time: the same size, the same shape and the door in the same place, so that the game can change one picture for the next.

**The house from outside**, 3 images. Final size **448x512** each, transparent, seen from the front like `assets/environments/kingdom/props/town_house_red.png`, which is also the style to match. No ground, no plants standing in front, no shadow under it.

| No. | File | Draws |
|---|---|---|
| HO-01 | `own_house_1.png` | a narrow two-storey town house that nobody has lived in for years: stone below, timber and stained plaster above, a dark green slate roof with missing tiles, one shutter hanging loose, boards over a window, a plain old door |
| HO-02 | `own_house_2.png` | **the same house repaired**: whole roof, clean plaster, green shutters, a new oak door, a lamp beside it |
| HO-03 | `own_house_3.png` | **the same house, now a fine one**: carved and painted beams, a small balcony with flowers, coloured glass in the upper window, brass on the door, two lamps, a small red banner with the golden tree |

**The room inside**, 3 images. Final size **1792x1152** each, with **exactly the same layout as `assets/codex/interiors/room_house_stone.png`**: same wall height, same outer wall, the fireplace in the middle of the back wall at the same place and size **without a fire in it**, same gap for the door in the bottom edge. Empty: no furniture, no carpet, no people.

| No. | File | Draws |
|---|---|---|
| HO-04 | `room_own_1.png` | bare and old: cracked plaster, worn floor boards with gaps, cobwebs in the corners, dull windows |
| HO-05 | `room_own_2.png` | **the same room repaired**: clean cream plaster, whole warm floor boards, bright windows |
| HO-06 | `room_own_3.png` | **the same room, now a fine one**: dark carved panels, deep green wall cloth with a thin gold pattern, polished floor, coloured glass in the windows, a carved stone fireplace |

**Furniture**, 6 images. Transparent, painted at 4 times the in-game size listed, standing on the bottom edge, no shadow. Match `assets/codex/furniture/`.

| No. | File | In-game size | Draws |
|---|---|---|---|
| HO-07 | `storage_trunk.png` | 64x48 | a large iron-bound oak trunk, closed: here the hero stores things |
| HO-08 | `storage_trunk_open.png` | 64x64 | **the same trunk with its lid up**, cloth, bottles and a book inside. The box part has the same size and place, only the lid stands above it |
| HO-09 | `trophy_shelf.png` | 112x72 | a wide dark wood wall shelf with two boards, **empty**, with room for four small things on each board |
| HO-10 | `mage_desk.png` | 80x60 | a writing desk with open books, a candle, a quill and a small blue crystal. No readable words |
| HO-11 | `bed_fine.png` | 72x84 | a comfortable carved bed with a dark green blanket and white pillows, seen like `bed_double.png` |
| HO-12 | `arm_chair.png` | 40x52 | a deep, soft chair of dark red leather, for beside the fire |

**Boss trophies**, 7 images, and the sign, 1 image. Transparent, 4 times the in-game size listed. Each trophy stands on its own small dark wood foot. They stand on the shelf HO-09.

| No. | File | In-game size | Draws |
|---|---|---|---|
| HO-13 | `trophy_goblin_lord.png` | 24x28 | the Goblin Lord's crude crown of iron and bone |
| HO-14 | `trophy_forest_beast.png` | 24x28 | one huge curved fang with moss on it |
| HO-15 | `trophy_bandit_captain.png` | 24x28 | two crossed daggers with a torn black cloth |
| HO-16 | `trophy_troll_chief.png` | 24x28 | a broken troll tusk with iron rings |
| HO-17 | `trophy_swamp_wraith.png` | 24x28 | a small lantern of black iron with a pale green light inside |
| HO-18 | `trophy_flame_tyrant.png` | 24x28 | a cracked black horn, glowing red in the cracks |
| HO-19 | `trophy_forgotten_king.png` | 24x28 | a piece of an old golden crown with a violet stone |
| HO-20 | `house_for_sale.png` | 32x40 | a wooden board on a post with a carved **picture** of a house and a key, no words. It stands in front of the house until it is bought |

## The prompt to give Codex

> Read `docs/CODEX_ASSETS_PROMPT_8.md` in this repository and paint all 32 images it lists, in the order it gives, following its rules exactly. After each section make its preview sheet, commit only `codex_assets/batch8/` with the owner's GitHub account and push the branch `codex-assets-batch8`. Do not wait for an answer between the sections. Tell me when everything is pushed, and name any file you could not make.
