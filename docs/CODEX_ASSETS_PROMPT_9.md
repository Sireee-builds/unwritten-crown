# Codex art request 9: the festivals, 34 pictures

**Status: painted by Codex, cleaned and in the game** (`tools/import_codex8.py`). Kept for the next update in `hero_source/codex_waiting/`: the face of the Straw King and what the contests need.

| Section | Pictures | What it is for |
|---|---|---|
| 1. Achievement icons | 7 | one for each of the six festivals, and one for all six |
| 2. The festivals | 27 | 20 things sold and won at the six festivals, 6 opening pictures, the face of the Straw King |
| **All together** | **34** | |

---

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. Your pictures from the earlier requests are finished: thank you, do not paint, move, change or delete them. This file lists **34 new images**. What stands on the square at the festivals is **not** yours: it is made elsewhere, because some of it moves.

## Rules (read first)

1. **Do not commit and do not push anything yet.** The owner looks at every picture first. Only save the files. Commit and push **only after the owner writes that they are approved**, and then only the approved ones (rule 8).
2. Get the newest `main` first: `git fetch origin`, `git switch -c codex-assets-batch9 origin/main`. Pictures of request 8 that are not committed yet stay in `codex_assets/batch8/`: leave them alone. Save everything new under `codex_assets/batch9/` and **change nothing outside that folder**. No game code.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is there.** Before painting, open these and work as the same painter: the item pictures in `assets/ui/icons/item/`, the portraits in `assets/codex/portraits/`, the large picture `assets/codex/backgrounds/creation.png`, and the six samples of the festivals named in section 2.
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
6. **No words, letters, numbers, watermark, frame or border** on any image. Nothing cut off at the edges.
7. **Preview:** after each section make one sheet with all its new images, `codex_assets/batch9/preview_9_<section>.png`, **and show it to the owner in the chat**. Then go on without waiting. If the owner asks for a change, paint only that picture again under the same name.
8. **After the owner's yes:** commit only `codex_assets/batch9/` and push the branch `codex-assets-batch9` to `origin`, with the owner's GitHub account (**Sireee-builds**), no other author and no "Co-authored-by" line. Do not push to `main`, do not merge into `main` and do not open a pull request.

## 1. Achievement icons, 7 images: `batch9/achievements/`

The same kind as the 49 icons you have painted already. Final size **256x256** each, transparent, **one clear thing in the middle, filling about 90%**, without a rim, a disc or a background. They are shown about 40 pixels high, so use a bold shape and few small parts, and make each look different from all the others.

| No. | File | Achievement | Draws |
|---|---|---|---|
| AI-50 | `feat_fest_spring.png` | Eight Ribbons (be there for the Flower Dance) | the top of a maypole: a flower wreath with ribbons in red, white, yellow and green flying to both sides |
| AI-51 | `feat_fest_summer.png` | Fire on the Square (be there on Crown Night) | a tall bonfire whose flames form a crown |
| AI-52 | `feat_fest_autumn.png` | Long Live the Straw King (be there for the Harvest Feast) | a crown woven of wheat ears lying on an orange pumpkin |
| AI-53 | `feat_fest_winter.png` | A Light for the Long Snow (be there on the Night of Lanterns) | one glowing orange paper lantern with snow on its top |
| AI-54 | `feat_fest_all.png` | Once Around the Sun (be there for all six festivals) | a golden wheel with six spokes; in its six parts a pink blossom, a wheat ear, a rose, a flame, a red apple and a snowflake |
| AI-55 | `feat_fest_ball.png` | May I Have This Dance (be there for the Blossom Ball) | a woman's hand in a long white glove resting in a man's hand with a dark sleeve, a small pink rose between them |
| AI-56 | `feat_fest_apple.png` | Hands Behind Your Back (be there for the Apple Fair) | a red apple with one bite taken out, dripping water, two drops flying off |

## 2. The festivals, 27 images: `batch9/festivals/`

There are six festivals. **Two in the village of Ashbrook:** the Flower Dance and the Harvest Feast. **Four in the city of Valedorn**, on its paved town square with a round fountain in the middle: the Blossom Ball, Crown Night, the Apple Fair and the Night of Lanterns. How each looks in the game: `docs/samples/festival_flower.jpg`, `festival_harvest.jpg`, `festival_ball.jpg`, `festival_crown.jpg`, `festival_apple.jpg` and `festival_lantern.jpg`.

**Things to buy, find and win**, 20 images. Final size **256x256** each (not times 4), transparent, one clear thing in the middle, filling about 90%, no rim and no background. Same painter as the item pictures in `assets/ui/icons/item/`.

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

| FE-22 | `rose_candy.png` | The Blossom Ball | a small silver bowl of pink sugared rose petals |
| FE-23 | `silver_mask.png` | The Blossom Ball | a silver half mask for the eyes with fine blossoms along its edge, two ribbons: the prize |
| FE-24 | `candied_apple.png` | The Apple Fair | a red candied apple on a wooden stick, shining sugar running down |
| FE-25 | `golden_apple.png` | The Apple Fair | an apple of beaten gold with one green enamel leaf: the prize |

**The opening pictures**, 6 images. Final size **1920x1080**. Each is shown for a few seconds when the feast begins. Keep the lower quarter quiet and dark: the name of the feast stands there. **Ashbrook** as in its two samples: grey cobbled square with a roofed well, half-timbered houses with red and yellow roofs, a grey stone hall with red banners, a palisade around it. **Valedorn** as in its four samples: a wide paved square with a star laid in the stones, a round stone fountain in the middle, market stalls with red and blue cloth on both sides, tall houses and the towers of the castle behind. People only small or from behind, never the hero.

| No. | File | Draws |
|---|---|---|
| FE-17 | `open_spring.png` | Ashbrook, morning light, villagers dancing in a ring around the tall maypole with its coloured ribbons, a flower arch in front, petals in the air |
| FE-18 | `open_summer.png` | Valedorn at night, a great bonfire on the square with dark figures dancing around it, fireworks in red, gold and blue above the castle |
| FE-19 | `open_autumn.png` | Ashbrook, late golden afternoon, a long table full of food, pumpkins, the huge straw king with his wheat crown and red cloak standing behind it, leaves blowing |
| FE-20 | `open_winter.png` | Valedorn, blue night, deep snow, a tall fir tree with candles and a golden star, paper lanterns glowing on their posts, one lantern rising into the sky |
| FE-26 | `open_ball.png` | Valedorn, soft evening light, couples in fine clothes turning around the fountain, tall arches covered in flowers, petals in the air |
| FE-27 | `open_apple.png` | Valedorn, a golden windy afternoon, wooden tubs full of apples and heaps of pumpkins on the square, people laughing around them, leaves blowing |

**The Straw King**, 1 image. The style to match: `assets/codex/portraits/goblin_lord.png` and `ancient_forest_beast.png`. Final size **1024x1024**, opaque. Open the reference first: on the left the face, on the right the whole figure as it stands in the game. Paint **the very same one**: keep its face, colours, crown and cloak, add detail, do not redesign it. Head and shoulders, the face large and in the middle, the crown inside the picture. It is shown only 80 pixels wide beside the health bar, so the face must be lighter or stronger in colour than what is behind it.

| No. | File | Who | Behind him, dark and quiet |
|---|---|---|---|
| FE-21 | `straw_king.png` | **The Straw King**: a harvest scarecrow that comes to life on the feast. Reference: `docs/samples/portraits_8/straw_king.png`. A pale carved turnip face with a crooked smile and dark hollow eyes, straw hair, a crown of wheat ears, a dark red cloak with two clasps | a wheat field at dusk |

## The prompt to give Codex

> Read `docs/CODEX_ASSETS_PROMPT_9.md` on the newest `main` of this repository and paint all 34 images it lists, in the order it gives, following its rules exactly. Everything from the earlier lists is finished: do not paint, move, change or delete those pictures. Before you paint, open the six pictures `docs/samples/festival_*.jpg` and `docs/samples/portraits_8/straw_king.png`. Save the new pictures under `codex_assets/batch9/`. **Do not commit and do not push anything: I will check the pictures first.** After each section make its preview sheet, show it to me here, and go on without waiting. When you are done, tell me which files you could not make. Commit and push only after I write that the pictures are approved.
