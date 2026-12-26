# Codex art request 9: the festivals, 26 pictures

**Status: waiting.** Only what is new. Everything of requests 1 to 8 is painted already and is not listed here.

| Section | Pictures | What it is for |
|---|---|---|
| 1. Achievement icons | 5 | one for each festival, and one for all four |
| 2. The festivals | 21 | 16 things sold and won on the four feast days, 4 opening pictures, the face of the Straw King |
| **All together** | **26** | |

---

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your pictures from the earlier requests are finished: thank you, do not paint, move, change or delete them. This file lists **26 new images**. What stands on the square at the festivals is **not** yours: it is made elsewhere, because some of it moves.

## Rules (read first)

1. **Do not commit and do not push anything yet.** The owner looks at every picture first. Only save the files. Commit and push **only after the owner writes that they are approved**, and then only the approved ones (rule 8).
2. Get the newest `main` first: `git fetch origin`, `git switch -c codex-assets-batch9 origin/main`. Pictures of request 8 that are not committed yet stay in `codex_assets/batch8/`: leave them alone. Save everything new under `codex_assets/batch9/` and **change nothing outside that folder**. No game code.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is there.** Before painting, open these and work as the same painter: the item pictures in `assets/ui/icons/item/`, the portraits in `assets/codex/portraits/`, the large picture `assets/codex/backgrounds/creation.png`, and the four samples of the festivals named in section 2.
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
6. **No words, letters, numbers, watermark, frame or border** on any image. Nothing cut off at the edges.
7. **Preview:** after each section make one sheet with all its new images, `codex_assets/batch9/preview_9_<section>.png`, **and show it to the owner in the chat**. Then go on without waiting. If the owner asks for a change, paint only that picture again under the same name.
8. **After the owner's yes:** commit only `codex_assets/batch9/` and push the branch `codex-assets-batch9` to `origin`, with the owner's GitHub account (**Sireee-builds**), no other author and no "Co-authored-by" line. Do not push to `main`, do not merge into `main` and do not open a pull request.

## 1. Achievement icons, 5 images: `batch9/achievements/`

The same kind as the 49 icons you have painted already. Final size **256x256** each, transparent, **one clear thing in the middle, filling about 90%**, without a rim, a disc or a background. They are shown about 40 pixels high, so use a bold shape and few small parts, and make each look different from all the others.

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-50 | `feat_fest_spring.png` | Eight Ribbons (be there for the Flower Dance) | the top of a maypole: a flower wreath with ribbons in red, white, yellow and green flying to both sides |
| AI-51 | `feat_fest_summer.png` | Fire on the Square (be there on Crown Night) | a tall bonfire whose flames form a crown |
| AI-52 | `feat_fest_autumn.png` | Long Live the Straw King (be there for the Harvest Feast) | a crown woven of wheat ears lying on an orange pumpkin |
| AI-53 | `feat_fest_winter.png` | A Light for the Long Snow (be there on the Night of Lanterns) | one glowing orange paper lantern with snow on its top |
| AI-54 | `feat_fest_all.png` | Once Around the Sun (be there for all four festivals) | a golden wheel with four spokes; in its four parts a pink blossom, a sun, an oak leaf and a snowflake |

## 2. The festivals, 21 images: `batch9/festivals/`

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

**The Straw King**, 1 image. The style to match: `assets/codex/portraits/goblin_lord.png` and `ancient_forest_beast.png`. Final size **1024x1024**, opaque. Open the reference first: on the left the face, on the right the whole figure as it stands in the game. Paint **the very same one**: keep its face, colours, crown and cloak, add detail, do not redesign it. Head and shoulders, the face large and in the middle, the crown inside the picture. It is shown only 80 pixels wide beside the health bar, so the face must be lighter or stronger in colour than what is behind it.

| No. | File | Who | Behind him, dark and quiet |
|---|---|---|---|
| FE-21 | `straw_king.png` | **The Straw King**: a harvest scarecrow that comes to life on the feast. Reference: `docs/samples/portraits_8/straw_king.png`. A pale carved turnip face with a crooked smile and dark hollow eyes, straw hair, a crown of wheat ears, a dark red cloak with two clasps | a wheat field at dusk |

## The prompt to give Codex

> Read `docs/CODEX_ASSETS_PROMPT_9.md` on the newest `main` of this repository and paint all 26 images it lists, in the order it gives, following its rules exactly. Everything from the earlier lists is finished: do not paint, move, change or delete those pictures. Before you paint, open `docs/samples/festival_spring.jpg`, `festival_summer.jpg`, `festival_autumn.jpg`, `festival_winter.jpg` and `docs/samples/portraits_8/straw_king.png`. Save the new pictures under `codex_assets/batch9/`. **Do not commit and do not push anything: I will check the pictures first.** After each section make its preview sheet, show it to me here, and go on without waiting. When you are done, tell me which files you could not make. Commit and push only after I write that the pictures are approved.
