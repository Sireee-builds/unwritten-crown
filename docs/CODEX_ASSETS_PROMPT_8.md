# Codex art request 8: everything still to paint, 152 pictures

**Status: waiting.** Nothing below is painted yet, and this is the whole list. All pictures of requests 1 to 7 are finished and in the game. The sections stand in the order in which the game needs them, so if there is only room for a few pictures, start at the top.

| Section | Pictures | What it is for |
|---|---|---|
| 1. The hero's own house | 20 | a house in the city to buy and improve twice |
| 2. Medals and the collection book | 9 | the eight groups of achievements, and the book |
| 3. The achievement icons | 54 | one for each achievement |
| 4. The loading picture | 1 | now the game shows the picture from the character creator |
| 5. The three endings | 3 | now the game shows the ending as text on a dark page |
| 6. The eight adventurers | 8 | portraits for the Adventurers Guild (`GUILD_PLAN.md`); the walking people are drawn from them later |
| 7. The nine bosses of the kingdom | 9 | painted faces for their health bars; now they show a small cut-out of the game figure |
| 8. Guards and people who give quests | 27 | painted faces for their conversations; now they show a small cut-out of the game figure |
| 9. The festivals | 21 | things sold and won on the four feast days, their opening pictures and the face of the Straw King |
| **All together** | **152** | |

**New since the first version of this list (126 pictures):** AI-50 to AI-54 at the end of section 3, and the whole of section 9. Nothing else has changed.

---

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your pictures from the earlier requests are finished: thank you, do not paint or change them again. This file lists **152 new images**. The portals for fast travel and what stands on the square at the festivals are **not** yours: they are made elsewhere, because they move. Neither are the banners of the announcements and the icons for Greenfield and Trophies.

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

## 1. The hero's own house in Valedorn, 20 images: `batch8/house/`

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

## 2. Medals and the collection book, 9 images: `batch8/medals/`

Final size **256x256** each (not times 4), transparent, the object in the middle and filling about 90%. They are shown small, so one clear shape each.

**Medals**, all the same round shape with a dark iron and gold rim and a short dark red ribbon below, only the picture in the middle changes. The game shows a medal in dark grey until it is earned.

| No. | File | In the middle |
|---|---|---|
| AC-01 | `medal_level.png` | a rising star |
| AC-02 | `medal_hunt.png` | a wolf's head with two crossed claws |
| AC-03 | `medal_boss.png` | a horned skull with a crown |
| AC-04 | `medal_quest.png` | an open scroll with a wax seal |
| AC-05 | `medal_gear.png` | a ring and a glowing spellbook |
| AC-06 | `medal_secret.png` | a closed eye over a small keyhole |
| AC-07 | `medal_city.png` | a city gate with the golden tree |
| AC-08 | `medal_guild.png` | a shield with a sword and a staff crossed behind it |

**The book**

| No. | File | Draws |
|---|---|---|
| AC-09 | `collection_book.png` | a thick old book of dark green leather, closed, seen a little from the side, with brass corners, a claw and a coin set into the cover |

## 3. The achievement icons, 54 images: `batch8/achievements/`

One icon for each achievement. Final size **256x256** each (not times 4), transparent, **one clear thing in the middle, filling about 90%**, without a rim, a disc or a background: only the medals of section 2 are round. They are shown about 40 pixels high, so use a bold shape and few small parts, and make every one look different from the others. Same painter as the item pictures in `assets/ui/icons/item/`. The secret ones are shown as a black shape until they are earned.

**The Hero**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-01 | `feat_level_10.png` | A Path of Your Own (reach level 10) | a small silver star over an open road |
| AI-02 | `feat_level_30.png` | The Edge of the Map (reach level 30) | a silver star with a torn map behind it |
| AI-03 | `feat_level_50.png` | Older Than the Songs (reach level 50) | a golden star with a harp in front of it |
| AI-04 | `feat_level_80.png` | Nothing Left to Learn (reach level 80) | a large golden star with rays, a small crown on top |
| AI-05 | `feat_path.png` | Light or Bone (choose your path: Archmage or Necromancer) | a staff split down the middle: one half white wood with a sun, the other half bone with a violet flame |
| AI-06 | `feat_ultimate.png` | The Last Word (learn an ultimate skill) | an open book with a beam of blue and gold light shooting up from its pages |

**The Hunt**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-07 | `feat_kills_1.png` | The First One (defeat a monster) | a short plain dagger stuck in a tuft of grass |
| AI-08 | `feat_kills_100.png` | A Name among Wolves (defeat 100 monsters) | a grey wolf's head seen from the side |
| AI-09 | `feat_kills_1000.png` | They Have Heard of You (defeat 1,000 monsters) | a notched sword with many small cuts in the blade |
| AI-10 | `feat_kills_3000.png` | Quiet Roads (defeat 3,000 monsters) | an old milestone with a sword leaning on it and a white flower |
| AI-11 | `feat_kinds_greenfield.png` | Everything That Bites (defeat one of every kind of monster in Greenfield) | a green slime with a wolf's fang and a goblin's ear beside it |
| AI-12 | `feat_kinds_kingdom.png` | Everything That Remembers (defeat one of every kind of monster in the kingdom) | a necklace of five different fangs, claws and shards |

**Bosses**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-13 | `feat_boss_goblin_lord.png` | The Camp Has No Lord (defeat the Goblin Lord) | the Goblin Lord's crown of iron and bone, tipped over |
| AI-14 | `feat_boss_ancient_beast.png` | Older Than the Oaks (defeat the Ancient Forest Beast) | a huge bear's paw with moss on it |
| AI-15 | `feat_boss_bandit_captain.png` | Mutiny (defeat the Bandit Captain) | a black hat pinned to a board by a dagger |
| AI-16 | `feat_boss_troll_chief.png` | The Mountain Is Quieter (defeat the Ironhide Troll Chief) | a broken troll tusk with iron rings |
| AI-17 | `feat_boss_swamp_wraith.png` | Rest Now (defeat the Swamp Wraith) | a scythe with a pale green flame going out |
| AI-18 | `feat_boss_flame_tyrant.png` | The Throne Is Cold (defeat the Flame Tyrant) | a black throne with cold blue ash on it |
| AI-19 | `feat_boss_forgotten_king.png` | Remembered (defeat the Forgotten King) | a dark golden crown lying on a tombstone |

**Quests**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-20 | `feat_quests_1.png` | Somebody Had to Do It (finish a quest) | a small rolled note with a red ribbon |
| AI-21 | `feat_quests_greenfield.png` | Ashbrook Will Miss You (finish every quest of Ashbrook and Greenfield) | a cottage with smoke from its chimney and a waving hand of cloth on a pole |
| AI-22 | `feat_letter.png` | Sealed in Red Wax (get a letter with a crown on it) | a cream letter with a red wax seal, a small crown pressed into the wax |
| AI-23 | `feat_crown.png` | The Unwritten Crown (decide what becomes of the crown) | a golden crown with a violet stone, floating between two open hands |
| AI-24 | `feat_quests_all.png` | Every Last One (finish all 86 quests) | a high stack of quest scrolls with a golden seal on top |

**Gear**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-25 | `feat_worn.png` | Dressed for It (wear something in all 8 places) | a hooded robe, a ring and a book laid out together |
| AI-26 | `feat_craft.png` | Made to Measure (have a piece of gear made) | a hammer on a small anvil with sparks |
| AI-27 | `feat_finished.png` | As Good as It Gets (wear a piece improved to +3) | a ring with three small bright stones |
| AI-28 | `feat_legend.png` | It Has a Name (own a legendary piece) | a gauntlet glowing orange-gold |
| AI-29 | `feat_all_legendary.png` | People Kneel (wear a legendary piece in all 8 places) | a full set of golden-edged mage clothes on a stand |

**The World**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-30 | `feat_greenfield.png` | Every Stone of Greenfield (visit all 24 places in Greenfield) | a flat stone with a compass rose and moss |
| AI-31 | `feat_chests.png` | Nothing Stays Hidden (open all 15 treasure chests of Greenfield) | an open treasure chest full of coins |
| AI-32 | `feat_valedorn.png` | So Many Roofs (walk into the city of Valedorn) | many red and blue roofs with one tall tower |
| AI-33 | `feat_castle.png` | Who Let You In? (see every room of the royal castle) | an ornate key in front of a castle door left ajar |
| AI-34 | `feat_kingdom.png` | The Map Is Finished (visit all 32 places in the kingdom) | an open map with five coloured marks |
| AI-35 | `feat_renown.png` | They Name Children after You (be called "Hero of Valedorn") | a baby's cradle with a small red banner with the golden tree |

**Guild and Gates**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-36 | `feat_member.png` | Written in the Book (join the Adventurers Guild) | an open guild book with a quill in it |
| AI-37 | `feat_contracts.png` | Three before Breakfast (finish 30 guild contracts) | three small sheets on a board, a dagger through all of them |
| AI-38 | `feat_gates_1.png` | Hold the Gate (defend a gate of Valedorn) | a closed city gate with one arrow stuck in it |
| AI-39 | `feat_gates_20.png` | As Good as a Wall (defend the city's gates 20 times) | a wide stone wall with a shield on it, both full of dents |
| AI-40 | `feat_nobody.png` | Everybody Goes Home (defend a gate with all four guards standing) | four spears leaning together, a red cloth tied around them |

**Secret**

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-41 | `feat_fall.png` | It Happens to Everyone (fall in battle, and get up again) | a broken staff with a green sprout growing out of it |
| AI-42 | `feat_above.png` | Bigger Than You (defeat a monster at least 4 levels above yours) | a very small dagger beside a very large footprint |
| AI-43 | `feat_tax.png` | No Taxation (beat the tax collectors on the king's road) | a torn tax paper and a split purse with coins falling out |
| AI-44 | `feat_goose.png` | One Feather in the Pillow (spend a night at the Gilded Goose) | a single white feather on a pillow |
| AI-45 | `feat_elixirs.png` | Do Not Mix (drink every kind of elixir) | seven small bottles in seven colours, one of them foaming over |
| AI-46 | `feat_purse.png` | Richer Than the Taxman (carry 50,000 gold at once) | a bulging money bag that has burst its string |
| AI-47 | `feat_gallery.png` | The Wall Has a Face (turn the painting around) | an oval portrait turned to the wall, a pale face looking around its edge |
| AI-48 | `feat_cell.png` | Not Locked for Long (get out of the castle's cells) | an open cell door with a bent bar |
| AI-49 | `feat_name.png` | The Unwritten Name (learn who you are) | a stone plate with a name scratched out and golden light behind it |

**The festivals** (new)

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-50 | `feat_fest_spring.png` | Eight Ribbons (be there for the Flower Dance) | the top of a maypole: a flower wreath with ribbons in red, white, yellow and green flying to both sides |
| AI-51 | `feat_fest_summer.png` | Fire on the Square (be there on Crown Night) | a tall bonfire whose flames form a crown |
| AI-52 | `feat_fest_autumn.png` | Long Live the Straw King (be there for the Harvest Feast) | a crown woven of wheat ears lying on an orange pumpkin |
| AI-53 | `feat_fest_winter.png` | A Light for the Long Snow (be there on the Night of Lanterns) | one glowing orange paper lantern with snow on its top |
| AI-54 | `feat_fest_all.png` | Once Around the Sun (be there for all four festivals) | a golden wheel with four spokes; in its four parts a pink blossom, a sun, an oak leaf and a snowflake |

## 4. The loading picture, 1 image: `batch8/story/`

Final size **1920x1080**. Keep the lower quarter quiet and dark: the loading bar stands there. On a phone the left and right edges are cut off a little, so nothing important goes there.

| No. | File | Draws |
|---|---|---|
| UI-P-03 | `loading_valedorn.png` | the city of Valedorn seen from the king's road in the early morning: golden wheat on both sides, the long white-grey city wall with its towers and the great west gate, red and gold banners with the golden tree, behind it the roofs and the castle, a snowy mountain far on the right, a dark red glow of fire far on the left |

## 5. The three endings, 3 images: `batch8/story/`

Final size **1920x1080**, the lower third quiet and dark: the text of the ending stands there. All three show the same throne room as `assets/codex/interiors/room_throne.png`, seen from the door.

| No. | File | Draws |
|---|---|---|
| UI-P-04 | `ending_wear.png` | **Wear the crown.** The hero sits on the throne, far away and small, with the crown on the hood. The whole court kneels on both sides. Warm gold light from the high windows. Old King Edric stands beside the throne without a crown, with a hand on the back of it, proud and relieved |
| UI-P-05 | `ending_share.png` | **Share the crown.** The throne is empty and the crown lies on a round table in the middle of the hall. Around it stand people of all kinds as equals: a farmer, a smith, a guild fighter, a guard, a noble, the king, and the hero from behind. Bright, simple daylight |
| UI-P-06 | `ending_break.png` | **Break the crown.** The crown lies in two pieces on the steps of the empty throne, a last thread of violet light leaves it and fades. The hero walks away toward the open door, from behind, into the morning. Dust in the light, no other people |

## 6. The eight adventurers, 8 images: `batch8/portraits/`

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

## 7. The nine bosses of the kingdom, 9 images: `batch8/portraits/`

These fighters are finished and move in the game. The portrait must show **the very same one**, painted at the quality of `assets/codex/portraits/goblin_lord.png` and `ancient_forest_beast.png`, which are the style to match.

**Before each picture open its reference, `docs/samples/portraits_8/<same file name>`.** On the left is the face as the game shows it now, on the right the whole figure. Keep its face, colours, headgear, armour, marks and which side things are on. Add detail, but do not redesign it. All of them together: `docs/samples/portraits_8/all.png`. If a word below and the reference disagree, the reference is right.

Final size **1024x1024**, opaque. Head and shoulders, turned as in the reference, the face large and in the middle, horns, hat, crown and flames inside the picture. It is shown only 80 pixels wide beside the health bar, so the face must be lighter or stronger in colour than what is behind it.

| No. | File | Who | Behind them, dark and quiet |
|---|---|---|---|
| PB-01 | `toll_master.png` | **The Toll Master**: a stout, red-faced officer who likes his gold: brown beard, black and gold three-cornered hat with two long feathers, wine-red coat with gold buttons, coin chains round his neck, the spiked mace at his shoulder | his toll bridge at dusk |
| PB-02 | `bandit_captain.png` | **Bandit Captain**: a man of forty, long black hair and a short beard, a cold smile; a grey steel wolf head on his right shoulder, black leather, a dark red collar | a camp fire behind a wooden wall |
| PB-03 | `ironridge_captain.png` | **Ironridge Captain**: a green-skinned orc commander: black steel helmet with two great curved horns, black plate with spikes, a red war flag behind his shoulder | snow and dark rock |
| PB-04 | `troll_chief.png` | **Ironhide Troll Chief**: a grey-blue troll with large tusks and small angry eyes, a crude crown of broken blades, brown fur over the shoulders, skulls on his belt | a mountain cave with snow light |
| PB-05 | `cursed_guardian.png` | **Cursed Guardian**: a snake-headed warrior: green scales, one glowing green eye in shadow, a hood and heavy armour of the same dark green metal | a drowned temple in green mist |
| PB-06 | `swamp_wraith.png` | **The Swamp Wraith**: a dead thing in a ragged black hood with branches growing from it, a skull face with glowing green eyes, bone arms, small skulls floating beside it | a black swamp at night |
| PB-07 | `flame_demon.png` | **Flame Demon**: a black horned demon whose skin cracks with fire, burning eyes, great wings with burning edges spread behind it. **Make the face easy to see**: in the game figure it is very dark | smoke and embers |
| PB-08 | `flame_tyrant.png` | **The Flame Tyrant**: a giant king of black stone plates with fire in the cracks, a beard of flames and a black crown that burns | a hall of black rock and lava |
| PB-09 | `forgotten_king.png` | **The Forgotten King**: a dead king in blackened gold armour, the face hidden in the dark of the crowned helmet with two purple eyes, purple flames on his shoulders, a large golden sun ring behind his head. The whole ring stays inside the picture | a ruined throne room |

## 8. Guards and people who give quests, 27 images: `batch8/portraits/`

The same rules as in section 7: open the reference of the same name in `docs/samples/portraits_8/` first and paint **that person**, with the same face, skin, hair and clothes in the same colours. Style and framing as `guard_captain.png`, `tavern_keeper.png` and `jeweller.png` in `assets/codex/portraits/`. Final size **1024x1024**, opaque. Some of them wear the same cut of clothes as somebody else in the city: give each an own face, so that nobody takes them for the same person.

The first four stand for all the guards who wear that armour.

| No. | File | Who | What to keep | Behind them, dark and quiet |
|---|---|---|---|---|
| PP-01 | `gate_guard_west.png` | guards of the west gate, the bridge and the city watch | young man, blond beard, wide steel hat, yellow and green coat with the golden tree, spear | the city gate by day |
| PP-02 | `gate_guard_north.png` | guards of the north gate and the Ash Camp | woman with brown skin, long black braid, dark plate with the golden tree, sand-coloured scarf | a dark stone gate |
| PP-03 | `gate_guard_east.png` | guards of the east gate and the Rocky Pass | big man, red-brown braided beard, blue steel helmet with a nose guard, grey fur over the shoulders, blue plate | snow on a mountain gate |
| PP-04 | `gate_guard_south.png` | guards of the south gate and the Fen Watch | woman with silver hair and green eyes, dark green hood and cloak, silver plate with the golden tree, quiver | reeds and mist |
| PP-05 | `castle_maid.png` | Elsbeth, castle maid | young woman, white headscarf, blue dress, linen apron | a castle corridor |
| PP-06 | `castle_priest.png` | Father Anselm, royal chaplain | man with a short black beard, purple hat with a white feather, purple coat with silver | candles in the chapel |
| PP-07 | `city_bard.png` | Lark Merriweather, bard | man with dark hair and a short beard, dark red waistcoat, white shirt, leather strap; a lute may show behind him | a tavern corner |
| PP-08 | `city_astronomer.png` | Professor Ignatia Voss, star reader | woman with black hair, wine-red hood and shoulder cape, grey dress | a tower room with a brass telescope |
| PP-09 | `fields_farmer.png` | Oswin Barley, farmer | man with fair hair and stubble, green waistcoat, leather strap | golden wheat |
| PP-10 | `fields_miller.png` | Aldous Grist, miller | heavy old man, white beard, red cheeks, straw hat, green shirt, white apron | flour sacks in a mill |
| PP-11 | `fields_pilgrim.png` | Sister Maren, pilgrim | young woman with dark skin, white headscarf, lilac dress | a small shrine at the roadside |
| PP-12 | `toll_keeper.png` | Humphrey Gage, bridge keeper | thin old man, bald, long white beard, brown knitted shirt, braces | a stone bridge |
| PP-13 | `burnt_farmer.png` | Cuthbert Ember, farmer without a farm | young man, wild brown hair, sand-coloured shirt, blue work apron with burn marks; he smiles, but he is tired | burnt fields |
| PP-14 | `millbrook_woman.png` | Avice, innkeeper's daughter | young woman with dark skin, black curly hair with a white band, lilac blouse | a village inn |
| PP-15 | `mine_foreman.png` | Dougal Pickering, foreman of the mine | man of fifty, grey hair, moustache, round glasses, brown coat, yellow waistcoat | a mine entrance with a lantern |
| PP-16 | `oreham_woman.png` | Hilde, miner's wife | woman with black hair, blue-grey hood and shoulder cape | a snowy village |
| PP-17 | `oreham_old.png` | Grandfather Torvald, oldest man in Oreham | very old man, bald, long white beard, dark blue knitted shirt, braces. He and Humphrey must look like two different men | a fireplace in a log house |
| PP-18 | `oreham_smith.png` | Ingrid Cole, village smith | strong woman, red-brown headscarf with a gold edge, grey dress, soot on her cheek | a glowing forge |
| PP-19 | `peak_hunter.png` | Eirik Frost, mountain hunter | man with a full brown beard, wide brown hat with a feather, light blue scarf, blue-grey coat | pines in the snow |
| PP-20 | `fen_witch.png` | Old Nan Tarn, marsh witch | old woman, grey hair in a bun with a pin, green patterned shawl, round silver clasp; clever and kind, not evil | a hut with hanging herbs |
| PP-21 | `fen_fisher.png` | Mungo, fisherman | old man, white beard, dark blue cap, patched blue-grey coat | nets and still, dark water |
| PP-22 | `fen_gravekeeper.png` | Mortimer Sedge, gravekeeper | man with a black beard, dark green hat with a white feather, dark green coat with gold | old gravestones in the mist |
| PP-23 | `fen_scholar.png` | Leopold Finch, scholar | bald, thin man, high dark green collar with silver patterns, a green stone on his chest | books and glass jars |
| PP-24 | `ash_smith.png` | Corwin Slag, camp smith | huge bald man, black beard with braids, torn rust-brown leather, dark apron with a crossed-hammers badge | a camp forge under a red sky |
| PP-25 | `ash_wanderer.png` | The Grey Wanderer | old man in a grey hood with silver edges, long white beard, the eyes in shadow | falling ash |
| PP-26 | `crown_scholar.png` | Dame Ysolde Marchmain, keeper of ruins | woman of fifty, short copper hair, olive coat with a pale fur collar and a silver star badge | broken columns |
| PP-27 | `crown_ghost.png` | A Pale Voice, lady of the ruins | a ghost: a young lady with white skin and white hair in braids, a pale blue gown, faint cold light on her face; sad, not frightening. Opaque like the others | a moonlit ruined hall |

## 9. The festivals, 21 images: `batch8/festivals/` (new)

Four feasts are held in Ashbrook, one at the end of each season. How their square looks in the game: `docs/samples/festival_spring.jpg`, `festival_summer.jpg`, `festival_autumn.jpg` and `festival_winter.jpg`.

**Things to buy, find and win**, 16 images. Final size **256x256** each (not times 4), transparent, one clear thing in the middle, filling about 90%, no rim and no background. Same painter as the item pictures in `assets/ui/icons/item/`.

| No. | File | Feast | Draws |
|---|---|---|---|
| FE-01 | `spring_blossom.png` | The Flower Dance | a small bunch of fresh wild flowers, white, pink and yellow: what one collects for the maypole |
| FE-02 | `honey_cake.png` | The Flower Dance | a round golden honey cake with an almond flower on top, one piece cut out |
| FE-03 | `elderflower_drink.png` | The Flower Dance | a clay cup of pale yellow drink with small white flowers floating in it |
| FE-04 | `flower_wreath.png` | The Flower Dance | a wreath of flowers to wear on the head, two ribbons hanging from it: the prize |
| FE-05 | `firework_rocket.png` | Crown Night | a paper rocket with red and gold stripes on a thin stick, a short fuse |
| FE-06 | `fire_sausage.png` | Crown Night | two grilled sausages on a wooden stick |
| FE-07 | `berry_punch.png` | Crown Night | a pewter mug of dark red punch with berries and a mint leaf |
| FE-08 | `sun_brooch.png` | Crown Night | a golden brooch in the shape of a sun with a calm face and an amber in the middle: the prize |
| FE-09 | `harvest_basket.png` | The Harvest Feast | a wicker basket full of apples, corn, bread and grapes: what one brings to the long table |
| FE-10 | `pumpkin_pie.png` | The Harvest Feast | a pumpkin pie with a leaf pattern in the crust, one piece cut out |
| FE-11 | `apple_cider.png` | The Harvest Feast | a stoneware jug and a small cup of golden cider, an apple beside them |
| FE-12 | `straw_crown.png` | The Harvest Feast | the Straw King's own crown: wheat ears standing up from a woven straw band. As in the reference of FE-21 |
| FE-13 | `unlit_lantern.png` | The Night of Lanterns | a folded paper lantern on a short stick, not lit, plain cream paper |
| FE-14 | `gingerbread.png` | The Night of Lanterns | a gingerbread man in a knight's helmet, white icing |
| FE-15 | `spiced_milk.png` | The Night of Lanterns | a steaming wooden mug of milk with a cinnamon stick |
| FE-16 | `star_lantern.png` | The Night of Lanterns | a small lantern in the shape of a star, gold and glass, warm light inside: the prize |

**The opening pictures**, 4 images. Final size **1920x1080**. Each is shown for a few seconds when the feast begins. Keep the lower quarter quiet and dark: the name of the feast stands there. Same village as in the samples: grey cobbled square with a roofed well, half-timbered houses with red and yellow roofs, a grey stone hall with red banners, a palisade around it. People only small or from behind, never the hero.

| No. | File | Draws |
|---|---|---|
| FE-17 | `open_spring.png` | morning light, villagers dancing in a ring around the tall maypole with its coloured ribbons, a flower arch in front, petals in the air |
| FE-18 | `open_summer.png` | night, a great bonfire on the square with dark figures around it, fireworks in red, gold and blue above the roofs |
| FE-19 | `open_autumn.png` | late golden afternoon, a long table full of food, pumpkins, the huge straw king with his wheat crown and red cloak standing behind it, leaves blowing |
| FE-20 | `open_winter.png` | blue night, deep snow, a tall fir tree with candles and a golden star, paper lanterns glowing on their posts, one lantern rising into the sky |

**The Straw King**, 1 image. The rules of section 7, final size **1024x1024**, opaque.

| No. | File | Who | Behind him, dark and quiet |
|---|---|---|---|
| FE-21 | `straw_king.png` | **The Straw King**: a harvest scarecrow that comes to life on the feast. Reference: `docs/samples/portraits_8/straw_king.png`. A pale carved turnip face with a crooked smile and dark hollow eyes, straw hair, a crown of wheat ears, a dark red cloak with two clasps | a wheat field at dusk |

## The prompt to give Codex

> Read `docs/CODEX_ASSETS_PROMPT_8.md` on the newest `main` of this repository and paint all 152 images it lists, in the order it gives, following its rules exactly. For sections 7 and 8 open the reference picture of each person in `docs/samples/portraits_8/` first and paint exactly that person. Save them under `codex_assets/batch8/`. **Do not commit and do not push anything: I will check the pictures first.** After each section make its preview sheet, show it to me here, and go on with the next section without waiting. When you are done, tell me which files you could not make. Commit and push only after I write that the pictures are approved.

## The prompt if Codex has already begun with the shorter list

> The list has grown by 26 pictures. Keep everything you have painted so far. First get the new list without losing anything: run `git fetch origin` and then `git merge --ff-only origin/main` on your branch `codex-assets-batch8`; your new files are not committed, so they stay where they are. If that is refused, change nothing and only read the new files with `git show origin/main:docs/CODEX_ASSETS_PROMPT_8.md`. Then read `docs/CODEX_ASSETS_PROMPT_8.md` again. New are AI-50 to AI-54 at the end of section 3 (`codex_assets/batch8/achievements/`) and the whole of section 9, the festivals (`codex_assets/batch8/festivals/`): 16 item icons, 4 opening pictures and the portrait of the Straw King. Look at `docs/samples/festival_spring.jpg`, `festival_summer.jpg`, `festival_autumn.jpg`, `festival_winter.jpg` and `docs/samples/portraits_8/straw_king.png` before you paint them. Finish the section you are working on, then paint these 26, then go on with the rest of the list. The same rules as before: **do not commit and do not push anything, I will check the pictures first.** Show me one preview sheet for the five new achievement icons and one for the festivals here in the chat.
