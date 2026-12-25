# Codex art request 8: everything still to paint, 60 pictures

**Status: waiting.** Nothing below is painted yet, and this is the whole list. All pictures of requests 1 to 7 are finished and in the game. The sections stand in the order in which the game needs them, so if there is only room for a few pictures, start at the top.

| Section | Pictures | What it is for |
|---|---|---|
| 1. The portals | 3 | fast travel between the parts of the world, for gold |
| 2. The hero's own house | 20 | a house in the city to buy and improve twice |
| 3. The four festivals | 12 | decorations for spring, summer, autumn and winter |
| 4. Medals, seasons and the collection book | 13 | the achievements tab, the festivals, the book |
| 5. The loading picture | 1 | now the game shows the picture from the character creator |
| 6. The three endings | 3 | now the game shows the ending as text on a dark page |
| 7. The eight adventurers | 8 | portraits for the Adventurers Guild (`GUILD_PLAN.md`); the walking people are drawn from them later |
| **All together** | **60** | |

---

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your pictures from the earlier requests are finished: thank you, do not paint or change them again. This file lists **60 new images**.

## Rules (read first)

1. **Do not commit and do not push anything yet.** The owner looks at every picture first. Only save the files. Commit and push **only after the owner writes that they are approved**, and then only the approved ones (rule 10).
2. Get the newest `main` first: `git fetch origin`, `git switch -c codex-assets-batch8 origin/main`. Save everything under `codex_assets/batch8/` and **change nothing outside that folder**. No game code.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is there.** Before painting, open these and work as the same painter:
   - props and buildings: `assets/environments/kingdom/props/` (for example `town_house_red.png`, `market_stall_1.png`, `marble_stairs.png`) and `assets/environments/greenfield/props/` (`ruin_arch.png`, `standing_stone.png`)
   - rooms and furniture: `assets/codex/interiors/room_house_stone.png`, `assets/codex/furniture/`
   - medals: `assets/ui/kingdom/guild_4_gold.png`
   - portraits: `assets/codex/portraits/`, above all `king.png` and `guild_master.png`
   - large pictures: `assets/codex/backgrounds/creation.png`; for the city also `docs/samples/kingdom_big_layout.png`, `castle_front.png` and `city_gate.png` in the kingdom's props
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
6. **Props, furniture, houses and medals:** transparent background, one object per image, seen from the front and slightly above, nothing cut off at the edges, standing on the bottom edge (medals: in the middle). No ground, no grass and no shadow under them: the game adds those. Where an in-game size is listed, paint at **4 times** that size, keeping the exact width-to-height ratio. For scale: the hero is about 48 pixels tall in the game.
7. **No words, letters, numbers, watermark, frame or border** on any image.
8. **The hero can be a boy or a girl** with any hair. In the endings show the hero only from behind or far away, in a long dark blue hooded cloak, so that the picture fits both.
9. **Preview:** after each section make one sheet with all its new images, `codex_assets/batch8/preview_8_<section>.png`, **and show it to the owner in the chat**. Then go on with the next section without waiting. If the owner asks for a change, paint only that picture again under the same name.
10. **After the owner's yes:** commit only `codex_assets/batch8/` and push the branch `codex-assets-batch8` to `origin`, with the owner's GitHub account (**Sireee-builds**), no other author and no "Co-authored-by" line. Do not push to `main`, do not merge into `main` and do not open a pull request.

## 1. The portals, 3 images: `batch8/portal/`

Seven of these stand in the world: in the village, in the city and one in each of the five lands. It is one drawing for all; the game puts the light into the ring, gives it the colour of the place and turns it.

| No. | File | Size | Draws |
|---|---|---|---|
| FT-01 | `portal.png` | **448x480** | an ancient upright **ring of weathered pale grey stone** on a low round step, with worn carved signs (no letters), a crack or two and a little moss, two short broken pillars at its sides. It must fit a village, a city, snow, a swamp and burnt land, so no colours of its own. The opening is a **perfect circle, 256 pixels across, its centre 224 from the left and 200 from the top, and it is empty: transparent** |
| FT-02 | `portal_light.png` | **256x256** | the light for the opening: a **round** whirl of magic seen straight from the front, three or four curved arms around a bright centre, filling the circle to its edge, transparent outside it. **Only white and light grey**: the game colours it and turns it around its middle, so it must look right from every side |
| FT-03 | `portal_marker.png` | **256x256** | a sign for the map: the stone ring with a simple white whirl inside, large and clear, because it is shown very small. Like `assets/codex/markers/chest.png` |

## 2. The hero's own house in Valedorn, 20 images: `batch8/house/`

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

## 3. The four festivals, 12 images: `batch8/festival/`

They stand in the village square and on the city market for one day. The game makes the fire, the glow of the lanterns, falling petals, leaves and snow.

| No. | File | In-game size | Draws |
|---|---|---|---|
| FE-01 | `flower_arch.png` | 96x88 | spring: a wooden arch one can walk through, covered in white, pink and yellow flowers and green leaves. The way through is empty: transparent |
| FE-02 | `maypole.png` | 96x144 | spring: a tall pole with a flower wreath on top and eight long ribbons in red, cream, green and blue hanging down and outward |
| FE-03 | `bonfire_wood.png` | 72x56 | summer: a big stack of logs for a festival fire, stones around it. **No flames**: the game adds them |
| FE-04 | `flag_string.png` | 160x64 | summer: two poles with a rope between them and small three-cornered flags in dark red, gold and cream. Empty between the poles below the flags |
| FE-05 | `pumpkins.png` | 56x36 | autumn: a heap of orange and pale green pumpkins with some ears of corn |
| FE-06 | `feast_table.png` | 160x56 | autumn: a long table with a cream cloth, full of bread, a roast, pies, apples, jugs and candles |
| FE-07 | `straw_king.png` | 56x88 | autumn: a big figure of straw on a pole with a crown of twigs and an old red cloak, a little funny, a little eerie |
| FE-08 | `apple_tub.png` | 44x36 | autumn: a wooden tub of water with red apples swimming in it |
| FE-09 | `lantern_string.png` | 160x64 | winter: two poles with a rope between them and six paper and iron lanterns with a warm light inside. Empty between the poles below the lanterns |
| FE-10 | `winter_tree.png` | 88x128 | winter: a fir tree with snow on it, small candles, red ribbons and a golden star |
| FE-11 | `snowman.png` | 36x48 | winter: a snowman with a dented knight's helmet, coal eyes and a stick for a sword |
| FE-12 | `gift_stall.png` | 96x88 | for all four: a market stall with a striped cream and dark green roof, full of small wrapped gifts, toys, sweets and candles. Its shape like `market_stall_1.png`, nobody in it |

## 4. Medals, seasons and the collection book, 13 images: `batch8/medals/`

Final size **256x256** each (not times 4), transparent, the object in the middle and filling about 90%. They are shown small, so one clear shape each.

**Medals**, all the same round shape with a dark iron and gold rim and a short dark red ribbon below, only the picture in the middle changes. The game shows a medal in dark grey until it is earned.

| No. | File | In the middle |
|---|---|---|
| AC-01 | `medal_level.png` | a rising star |
| AC-02 | `medal_hunt.png` | a wolf's head with two crossed claws |
| AC-03 | `medal_boss.png` | a horned skull with a crown |
| AC-04 | `medal_quest.png` | an open scroll with a wax seal |
| AC-05 | `medal_gear.png` | a ring and a glowing spellbook |
| AC-06 | `medal_gather.png` | a pickaxe and a leaf |
| AC-07 | `medal_city.png` | a city gate with the golden tree |
| AC-08 | `medal_guild.png` | a shield with a sword and a staff crossed behind it |

**Seasons**, all the same round wooden disc with a carved, painted picture.

| No. | File | In the middle |
|---|---|---|
| AC-09 | `season_spring.png` | a pink blossom with green leaves |
| AC-10 | `season_summer.png` | a golden sun |
| AC-11 | `season_autumn.png` | an orange oak leaf and an ear of wheat |
| AC-12 | `season_winter.png` | a white snow crystal on dark blue |

**The book**

| No. | File | Draws |
|---|---|---|
| AC-13 | `collection_book.png` | a thick old book of dark green leather, closed, seen a little from the side, with brass corners, a claw and a coin set into the cover |

## 5. The loading picture, 1 image: `batch8/story/`

Final size **1920x1080**. Keep the lower quarter quiet and dark: the loading bar stands there. On a phone the left and right edges are cut off a little, so nothing important goes there.

| No. | File | Draws |
|---|---|---|
| UI-P-03 | `loading_valedorn.png` | the city of Valedorn seen from the king's road in the early morning: golden wheat on both sides, the long white-grey city wall with its towers and the great west gate, red and gold banners with the golden tree, behind it the roofs and the castle, a snowy mountain far on the right, a dark red glow of fire far on the left |

## 6. The three endings, 3 images: `batch8/story/`

Final size **1920x1080**, the lower third quiet and dark: the text of the ending stands there. All three show the same throne room as `assets/codex/interiors/room_throne.png`, seen from the door.

| No. | File | Draws |
|---|---|---|
| UI-P-04 | `ending_wear.png` | **Wear the crown.** The hero sits on the throne, far away and small, with the crown on the hood. The whole court kneels on both sides. Warm gold light from the high windows. Old King Edric stands beside the throne without a crown, with a hand on the back of it, proud and relieved |
| UI-P-05 | `ending_share.png` | **Share the crown.** The throne is empty and the crown lies on a round table in the middle of the hall. Around it stand people of all kinds as equals: a farmer, a smith, a guild fighter, a guard, a noble, the king, and the hero from behind. Bright, simple daylight |
| UI-P-06 | `ending_break.png` | **Break the crown.** The crown lies in two pieces on the steps of the empty throne, a last thread of violet light leaves it and fades. The hero walks away toward the open door, from behind, into the morning. Dust in the light, no other people |

## 7. The eight adventurers, 8 images: `batch8/portraits/`

The walking people are drawn from these portraits later. Final size **1024x1024**. Head and shoulders, the face large and in the middle with all headgear and hair inside the picture, a dark, quiet background, like your other portraits. Eight clearly different faces, ages and colours: one must tell them apart at a small size.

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

## The prompt to give Codex

> Read `docs/CODEX_ASSETS_PROMPT_8.md` on the newest `main` of this repository and paint all 60 images it lists, in the order it gives, following its rules exactly. Save them under `codex_assets/batch8/`. **Do not commit and do not push anything: I will check the pictures first.** After each section make its preview sheet, show it to me here, and go on with the next section without waiting. When you are done, tell me which files you could not make. Commit and push only after I write that the pictures are approved.
