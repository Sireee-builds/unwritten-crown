# Codex art request 10: the Adventurers Guild and the hero's stats, 70 pictures

**Status: painted, and in the game since December 2026, except the 16 things of section 7: the quest icons there already have one style.** This is the second edition of this list: it grew from 41 to 70 pictures. What you may have painted from the first edition keeps its folder and its file name and stays as it is.

| Section | Pictures | What it is for |
|---|---|---|
| 1. The two guild attendants | 2 | portraits for talking: quests and ranks, recruiting |
| 2. Things in the guild hall | 3 | their two desks and the big quest board |
| 3. The eight classes | 8 | icons for the recruiting page |
| 4. The hero's stats | 15 | one icon for every attribute and stat, and one for the character button |
| 5. Beside the portraits of the hired | 4 | the frame at the bottom left of the screen, three marks |
| 6. Quest ranks, F to S | 8 | seven seals, and the sheet a quest is written on |
| 7. Things for guild quests | 16 | what is carried, lost, stolen or brought back |
| 8. People without a portrait | 14 | citizens and country people who talk already |
| **All together** | **70** | |

---

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your pictures from the earlier requests are finished and in the game: thank you, do not paint, move, change or delete them. This file lists **70 new images**. The walking figures of the two attendants and the icons of the quest kinds (hunt, gather, deliver and so on) are **not** yours: they are made elsewhere.

## Rules (read first)

1. Get the newest `main` first: `git fetch origin`, `git switch -c codex-assets-batch10 origin/main`. Save everything new under `codex_assets/batch10/` and **change nothing outside that folder**. No game code.
2. Use exactly the folder and file names below, all lowercase PNG.
3. **Match what is there.** Before painting, open these and work as the same painter:
   - portraits: `assets/codex/portraits/`, above all `guild_master.png`, `jeweller.png` and `tavern_keeper.png`
   - furniture: `assets/codex/furniture/`, above all `long_table.png`, `map_table.png` and `weapon_rack.png`, and the room they stand in: `assets/codex/interiors/room_guild.png`
   - icons: `assets/ui/icons/item/` and the guild badges `assets/ui/kingdom/guild_1_iron.png` to `guild_4_gold.png`
   - frames: `assets/codex/ui/status_frame.png` and `boss_portrait_frame.png`
4. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
5. **No words, letters, numbers or watermark** on any image. The only exception is the one capital letter on each seal of section 6. Nothing cut off at the edges. Where a sheet or a book shows writing, use thin wavy lines that cannot be read.
6. **Transparent background** for everything except the portraits: really clear, not a painted chequered pattern, with no crumbs and no haze around the object.
7. **Preview:** after each section make one sheet with all its new images, `codex_assets/batch10/preview_10_<section>.png`, show it to the owner in the chat, and go on without waiting. If the owner asks for a change, paint only that picture again under the same name.
8. **Put it on GitHub yourself when all is painted.** Commit only `codex_assets/batch10/` and push the branch `codex-assets-batch10` to `origin`, with the owner's GitHub account (**Sireee-builds**), no other author and no "Co-authored-by" line. Do not push to `main`, do not merge into `main` and do not open a pull request. It is fetched from that branch and put into the game.

## 1. The two guild attendants, 2 images: `batch10/portraits/`

**Open the reference of the same name in `docs/samples/portraits_10/` first**: on the left the face, on the right the whole figure. Paint **that very woman**, with the same face, hair, skin and clothes in the same colours. Add detail, do not redesign her. Final size **1024x1024**, opaque. Head and shoulders, the face large and in the middle, all hair inside the picture, a dark, quiet background, like your other portraits.

| No. | File | Who | What to keep | Behind her, dark and quiet |
|---|---|---|---|---|
| GA-01 | `guild_attendant_quests.png` | Elspeth Marlow, attendant for quests and ranks: friendly, tidy, a little shy | young woman, chestnut brown hair in a bun, round glasses, blue eyes, dark green waistcoat with a small round badge, cream blouse, a brown ledger in her arm; a warm smile | shelves full of ledgers and rolled sheets, one candle |
| GA-02 | `guild_attendant_recruiting.png` | Ravenna Pryce, attendant for recruiting: elegant, sure of herself, good with money | young woman, pale skin, long wavy silver blond hair over one shoulder, deep wine red dress with golden edges, black laced corset, long black gloves; one eyebrow a little raised, a small smile. Modest neckline | a dark wall with crossed swords and a red banner |

## 2. Things in the guild hall, 3 images: `batch10/furniture/`

Painted at **4 times** the in-game size listed, keeping the exact width-to-height ratio. Seen from the front and slightly above, standing on the bottom edge, no shadow and no ground. For scale: the people are about 48 pixels tall in the game. How the hall looks: `docs/samples/guild/attendants_in_the_hall.png`. The attendants stand **behind** the desks, so nothing on them may be taller than about 14 pixels in the game, except at the two ends.

| No. | File | In the game | Draws |
|---|---|---|---|
| GH-01 | `guild_desk_quests.png` | 112x56 | a heavy oak counter with dark iron corners like `long_table.png`, its front closed with carved panels and a small green cloth hanging in the middle; on it an open ledger, a neat stack of quest sheets, a red wax seal with a stamp, an inkwell with a quill, a small brass bell; rolled sheets in a basket at the left end |
| GH-02 | `guild_desk_recruiting.png` | 112x56 | the same counter, so that the two are clearly a pair, but with a wine red cloth with golden edge; on it a small pair of scales, three low stacks of gold coins, one unrolled contract with a ribbon, a small iron-bound money box at the right end |
| GH-03 | `quest_board.png` | 104x84 | a big, wide board of dark oak on two carved posts with a narrow shingled roof and a small lantern at each side, **full of quest sheets**: about fourteen of different sizes and yellowed colours, held by nails and small daggers, some with a red seal, some with a tiny drawing (a wolf's head, a tower, a flask). No words |

## 3. The eight classes, 8 images: `batch10/icons/`

Final size **256x256** each (not times 4), transparent, **one clear thing in the middle, filling about 90%**, without a rim, a disc or a background. They are shown only 24 to 40 pixels high, so use a bold shape and few small parts, and make each look different from all the others.

| No. | File | Stands for | Draws |
|---|---|---|---|
| CI-01 | `class_warrior.png` | Garrick, warrior | a broad two-handed sword standing upright with a torn red scarf tied to its grip |
| CI-02 | `class_assassin.png` | Nyra, assassin | two crossed curved daggers, a drop of green poison on one tip |
| CI-03 | `class_healer.png` | Liora, healer | the head of a staff: a small golden sun held by two green leaves |
| CI-04 | `class_archer.png` | Kestrel, archer | a drawn longbow with one arrow, a falcon's feather hanging from it |
| CI-05 | `class_shield_knight.png` | Torren, shield knight | a tall steel shield with a golden lion's head in the middle, a mace behind it |
| CI-06 | `class_spear_dancer.png` | Halla, spear dancer | a leaf-shaped spear head with a bright yellow sash flying from it |
| CI-07 | `class_storm_caller.png` | Corvin, storm caller | a short dark wand with a blue crystal, one thick jagged flash of lightning around it |
| CI-08 | `class_alchemist.png` | Edda, alchemist | a round flask with bubbling orange liquid and a cork, a small flame at its neck |

## 4. The hero's stats, 15 images: `batch10/icons/`

**Open `docs/samples/stats_10/stats_now.png` first.** It shows the pictures the character window has now, and where they stand. There are only seven for fourteen values, they are only 48 pixels large, and several values borrow the picture of another: Ward has the shield of Defence, Critical and Strength have the sword of Attack, Crit hit has the star of experience. Now **every value gets a picture of its own**. The same set is used in the character window, the bag, the shops, the bars at the top left and on the recruiting page.

The rules of section 3, and two more: they are shown only **17 to 24 pixels high** on dark grey, so nothing may be thin (the sword of today is one grey line at that size), and **no two may look alike**, neither in shape nor in main colour. Keep the heart, the blue crystal, the winged boot and the golden star as ideas: players know them already.

| No. | File | Stands for | Main colour | Draws |
|---|---|---|---|---|
| SI-01 | `stat_health.png` | HP | red | a strong cut-gem heart with one highlight |
| SI-02 | `stat_attack.png` | attack | steel | one short **broad** sword with a golden guard, pointing to the upper right |
| SI-03 | `stat_defense.png` | defence, against blows | grey steel | a heavy knight's shield with a boss and rivets |
| SI-04 | `stat_speed.png` | speed | brown and white | a leather boot with a white wing at its heel |
| SI-05 | `stat_ward.png` | ward, the defence against magic | violet | a shield made of violet light with a bright rune-like star in its middle, a thin silver rim. It must not look like a steel shield |
| SI-06 | `stat_mana.png` | MP | blue | a tall blue crystal |
| SI-07 | `stat_magic.png` | magic, the strength of spells | purple and gold | a golden staff head holding a glowing purple orb |
| SI-08 | `stat_critical_chance.png` | critical, how often a blow hits hard | orange | an eye with an orange iris and a small cross-hair in it |
| SI-09 | `stat_critical_damage.png` | crit hit, how hard it hits then | bright red and yellow | a jagged burst with a short blade breaking through its middle |
| SI-10 | `stat_experience.png` | experience | gold | the four-pointed golden star, thicker than now |
| SI-11 | `stat_strength.png` | strength | skin and red | a clenched fist in a red leather wristband |
| SI-12 | `stat_agility.png` | agility | green | a green feather with three short lines of wind |
| SI-13 | `stat_intelligence.png` | intelligence | warm yellow | an open book with a small lit candle flame above it |
| SI-14 | `stat_vitality.png` | vitality | leaf green and red | a young green sprout growing out of a small red heart |
| SI-15 | `menu_character.png` | the button that opens the character window | blue | the head and shoulders of a **young mage**: hooded dark blue robe with a golden edge, the face in half shadow, a small staff light beside it. Now it is a knight in a closed helmet, but the hero is a mage |

## 5. Beside the portraits of the hired, 4 images: `batch10/ui/`

The hero can hire two of the eight. Their portraits stand at the bottom left of the screen, one above the other, each with a health bar.

| No. | File | Final size | Draws |
|---|---|---|---|
| GU-01 | `companion_frame.png` | 480x144 | a slim frame of dark oak and iron with small golden corners, as in `status_frame.png`. **Left:** a square opening for the portrait, 104x104 pixels, its upper left corner at (20, 20). **Lower right:** an opening for the health bar, 312x28 pixels, its upper left corner at (148, 92). Both openings are **completely clear and exactly in these places**. The rest to the right of the portrait is plain dark wood: the name is written there by the game |
| GU-02 | `mark_fallen.png` | 256x256 | for somebody who fell: a broken sword stuck in a small mound of earth, a torn red ribbon on its grip |
| GU-03 | `mark_resting.png` | 256x256 | for somebody who rests: a pillow with a blue blanket and a small crescent moon above it |
| GU-04 | `mark_hunting.png` | 256x256 | for somebody who is out on a quest: a leather boot in front of a rolled sheet with a red seal |

The three marks are shown about 32 pixels high: the same rules as in section 3.

## 6. Quest ranks, F to S, 8 images: `batch10/ui/`

Every quest of the guild has a rank: F is for beginners, then E, D, C, B, A, and S is the hardest there is. Each rank has a seal. It stands on the quest sheet and in the list of quests: one look must be enough to know the rank. Final size **256x256**, transparent, filling about 95%, with **one capital letter** in the middle: upright, large (about half of the height), plain and bold with small serifs, exactly the letter named and nothing else. **The same letter style on all seven**, light on a dark field, so that it can still be read when the seal is 24 pixels high. From F to S they become richer, but all seven are clearly one family.

| No. | File | Letter | Draws |
|---|---|---|---|
| QR-01 | `rank_f.png` | F | a round disc of plain wood with a burnt edge |
| QR-02 | `rank_e.png` | E | a round disc of dark leather with stitches |
| QR-03 | `rank_d.png` | D | a round disc of dull copper with four rivets |
| QR-04 | `rank_c.png` | C | a round bronze disc on a small green ribbon |
| QR-05 | `rank_b.png` | B | a round silver disc with a wreath, on a blue ribbon |
| QR-06 | `rank_a.png` | A | a golden disc with a wreath and two crossed swords behind it, on a red ribbon |
| QR-07 | `rank_s.png` | S | a black and gold disc with a small crown on top, two dark wings, violet gems and a violet ribbon |

| No. | File | Final size | Draws |
|---|---|---|---|
| QR-08 | `quest_sheet.png` | 960x640 | an empty quest sheet: one large piece of old yellowed parchment seen straight from the front, with worn edges, one small tear at the lower right, slightly darker towards the rim, held by an iron nail at the top in the middle. The inside (80 pixels from every edge) is even and quiet, because the game writes on it in dark letters. Transparent around it |

## 7. Things for guild quests, 16 images: `batch10/items/`

Final size **256x256** each (not times 4), transparent, one clear thing in the middle, filling about 90%, no rim and no background. Same painter as the item pictures in `assets/ui/icons/item/`.

| No. | File | What for | Draws |
|---|---|---|---|
| GQ-01 | `sealed_parcel.png` | carry it to somebody | a square parcel in brown cloth, tied with string, a red wax seal |
| GQ-02 | `medicine_chest.png` | carry it to somebody | a small open wooden box with four little bottles and a bundle of herbs |
| GQ-03 | `letter_bundle.png` | carry it to somebody | a thick bundle of yellowed letters tied with a blue ribbon |
| GQ-04 | `lost_doll.png` | somebody has lost it | a worn rag doll with button eyes and one arm in a bandage |
| GQ-05 | `music_box.png` | somebody has lost it | a small open music box of dark wood with a tiny golden dancer on it |
| GQ-06 | `old_lute.png` | somebody has lost it | an old lute with a scratched belly and one broken string |
| GQ-07 | `wine_crate.png` | carry it to somebody | a small open wooden crate with three wine bottles in straw |
| GQ-08 | `wrapped_sword.png` | carry it to somebody | a long sword wrapped in grey cloth and rope, only its golden hilt showing |
| GQ-09 | `spice_box.png` | carry it to somebody | a flat box with six little compartments of red, yellow and brown powder |
| GQ-10 | `war_medal.png` | somebody has lost it | a tarnished silver medal in the form of a star on a faded blue ribbon |
| GQ-11 | `wedding_ring.png` | somebody has lost it | a thick golden ring with a tiny red stone, lying on a scrap of white cloth |
| GQ-12 | `carved_horse.png` | somebody has lost it | a small wooden toy horse with a worn red saddle |
| GQ-13 | `stolen_chalice.png` | stolen by bandits, bring it back | a golden chapel chalice with blue enamel and one dent |
| GQ-14 | `rune_tablet.png` | found in ruins, for the scholars | a cracked grey stone tablet with glowing blue scratches that are not letters |
| GQ-15 | `cursed_idol.png` | must be taken away before it does harm | a small squat idol of black stone with two violet eyes |
| GQ-16 | `dragon_egg.png` | for the hardest quests | a large dark red egg with thick scales, cracks of ember light, on a bed of ash |

## 8. People without a portrait, 14 images: `batch10/portraits/`

They stand in the city and the country already, but when you talk to them only a small face cut out of the walking figure is shown. The same rules as in section 1: open the reference in `docs/samples/portraits_10/` first and paint **that person**. All of them together: `docs/samples/portraits_10/all.png`. Some wear the same cut of clothes as others who have a portrait already: give each a face of their own in age and expression, but keep hair, skin and colours as in the reference. Final size **1024x1024**, opaque.

| No. | File | Who | What to keep | Behind them, dark and quiet |
|---|---|---|---|---|
| PC-01 | `castle_cook.png` | Bertram Oakes, royal cook: gruff, always busy | heavy old man, short white beard, red cheeks, wide pale hat, grey-blue shirt, white apron | copper pots over a hearth |
| PC-02 | `home_noble.png` | Lady Honoria Vance: proud | woman with a dark braid and a pearl hairband, burgundy court dress with gold, pearl necklace | a painted hall with a tall window |
| PC-03 | `market_baker.png` | Hester Crumb, baker: loud and kind | round woman, yellow headscarf, green dress, small red neck cloth | loaves on a shelf |
| PC-04 | `market_fish.png` | Dorrit, fish seller: cheeky | woman with dark skin, short curly black hair, orange hair band, cream blouse | hanging nets and barrels |
| PC-05 | `market_flowers.png` | Linnet, flower seller: dreamy | young woman, long blond hair with a braid, sage green dress, laced brown bodice | buckets of flowers in the shade |
| PC-06 | `market_butcher.png` | Bartholomew Cleave, butcher: jolly | huge bald man, full red beard, dark green shirt | sausages and hams on hooks |
| PC-07 | `market_toys.png` | Old Fennimore, toy maker: gentle | bent old man, long white beard, wine red cap, patched blue-green coat | little wooden animals on a shelf |
| PC-08 | `city_scribe.png` | Tobias Inkwell, scribe: clever, a bit vain | young man, blond hair, brown beret, blue coat, red scarf; ink on his fingers if they show | a desk with paper and quills |
| PC-09 | `city_midwife.png` | Goody Marrable, midwife: calm, has seen everything | thin old woman, grey hair in a high bun, dark red cloak, blue dress, leather apron | a small room with drying linen |
| PC-10 | `fields_wife.png` | Marian Barley, farmer: tired and friendly | young woman, long light brown hair, sand yellow dress, blue-grey bodice | a farmhouse kitchen |
| PC-11 | `fields_miller_wife.png` | Greta Grist, baker: laughs a lot | round woman, patterned orange and white headscarf, blue bodice, cream blouse; flour on her cheek | sacks of flour |
| PC-12 | `fields_watermiller.png` | Edwin Sluice, water miller: quiet, dry humour | young man, brown hair, blue-grey beret, olive green coat, pale scarf | a big wooden water wheel |
| PC-13 | `fields_trader_woman.png` | Sabine, market farmer: knows all the gossip | thin old woman, grey bun, green cloak, pale apron. She and Goody Marrable must look like two different women | baskets of eggs |
| PC-14 | `ore_miner.png` | Davin Cutter, miner: strong and worn out | huge bald man, dark full beard, brown-grey shirt, coal dust on his face. He and Bartholomew must look like two different men | a mine tunnel with a lantern |

## The prompt to give Codex

> Read `docs/CODEX_ASSETS_PROMPT_10.md` on the newest `main` of this repository and paint all 70 images it lists, in the order it gives, following its rules exactly. Everything from the earlier lists is finished: do not paint, move, change or delete those pictures. If you have already painted pictures from the first edition of this list, keep them under the same names and paint only what is missing. For sections 1 and 8 open the reference picture of each person in `docs/samples/portraits_10/` first and paint exactly that person. For section 4 open `docs/samples/stats_10/stats_now.png` first: every stat gets its own picture. Save the new pictures under `codex_assets/batch10/`. After each section make its preview sheet, show it to me here, and go on without waiting. When all 70 are painted, commit only `codex_assets/batch10/` and push the branch `codex-assets-batch10` to GitHub with my account Sireee-builds, with no other author and no co-author line. Do not push to `main`, do not merge and do not open a pull request. At the end tell me which files you could not make.
