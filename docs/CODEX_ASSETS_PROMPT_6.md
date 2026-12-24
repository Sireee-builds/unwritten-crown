# Codex art request 6: first pictures of the Kingdom of Valedorn

You are painting art for **The Unwritten Crown**, a 2D dark fantasy action RPG made in Godot. The next map is a kingdom: a royal city with five lands around it. This request is a **sample of 12 images**, a few of each kind, so the owner can approve the look. About 300 more follow after that; do not start on them yet.

## Rules (read first)

1. Run `git pull` on `main` first. Work in the local clone of `unwritten-crown` on this computer and save everything under `codex_assets/batch6/`. **Do not commit. Do not push. Do not open a pull request.** The owner checks the images first.
2. **Do not change anything outside `codex_assets/batch6/`.** No game code, no existing images.
3. Use exactly the folder and file names below, all lowercase PNG.
4. **Match what is already in the game.** Before painting, open these and work as the same painter:
   - buildings and nature: `assets/environments/greenfield/props/` (above all `cottage.png`, `windmill.png`, `hall.png`, `great_oak.png`, `ruin_tower.png`)
   - the city's stone: `hero_source/kingdom_walls/p_gate.png`, `p_tower.png` and `p_wallall.png` (grey stone, dark red banners, antique gold)
   - rooms: `assets/codex/interiors/room_hall.png`; furniture: `assets/codex/furniture/`
   - ground: `assets/codex/ground/`; portraits: `assets/codex/portraits/`
   - where it all goes: `docs/samples/kingdom_big_layout.png` (layout only, put together from old art)
5. **Style:** detailed, grounded medieval dark fantasy pixel art. Hard pixel edges, clean dark outline, no blur, no soft glow around the object. Light comes from the upper left.
6. **View:** the same as `cottage.png`: seen from the front and slightly above, standing upright, front side facing the viewer. Not isometric, not turned to the side.
7. **Size:** paint at **4 times** the in-game size listed, keeping the exact width-to-height ratio. For scale: the hero is about 48 pixels tall in the game and `cottage.png` is 136×132.
8. **Props:** transparent background, one object per image, nothing cut off at the edges, the object standing on the bottom edge. No ground, no grass patch and no shadow under it: the game adds those.
9. **No words, letters, watermark, frame or border** on any image. A shop shows what it sells by a carved picture on its sign.
10. When finished, make `codex_assets/batch6/preview.png`, a sheet with all 12 next to `cottage.png` and `windmill.png` at the same scale, and report any file you could not make.

## 1. Buildings and props: `batch6/props/`

| File | In-game size | Draws |
|---|---|---|
| `castle_front.png` | 384×288 | the middle part of the royal castle: a tall grey stone keep with a great arched door, stained glass windows, slate-blue pointed roofs, two round towers, long dark red banners with the same gold tree as on `p_gate.png`. Its left and right sides end in plain wall, because side wings are joined on later |
| `robe_maker.png` | 148×144 | the robe maker's shop in the city: stone ground floor, timber upper floor, blue tiled roof, a show window with a robe on a stand, a hanging sign with a carved robe |
| `city_house_blue.png` | 112×156 | a tall, narrow town house: three floors, grey stone and dark timber, steep slate-blue roof, one chimney, lit windows, a small door with a step |
| `stone_bridge.png` | 256×104 | a wide old stone bridge crossing a river from left to right, seen like `bridge.png` in the props folder: flat paved walkway, low walls on both sides, moss. No water |
| `watermill.png` | 168×168 | a mill of stone and timber with a thatched roof and a large wooden water wheel on its right side. No water |
| `mine_entrance.png` | 168×132 | a mine opening in a grey cliff with snow on top: heavy timber beams, a lantern on each side, dark inside |
| `swamp_tree.png` | 160×196 | a giant dead swamp tree with thick arched roots, hanging moss and a hollow in the trunk, dark green and grey |
| `demon_portal.png` | 132×156 | a ring of black volcanic rock with chains and carved horns, filled with dark red fire |
| `broken_king_statue.png` | 96×144 | an ancient white marble statue of a crowned king on a square base: one arm and half of the face broken off, cracks, a few faint purple crystals |

## 2. Room: `batch6/interiors/`

| File | Size | Draws |
|---|---|---|
| `room_throne.png` | 1792×1152 (final size, not times 4) | the empty throne room. **Exactly the same layout as `room_hall.png`**: same wall height, same outer wall, same gap for the door in the middle of the bottom edge. Much richer: marble floor, gold-edged dark red carpet from the door to a raised platform at the back wall, marble pillars, tall stained glass windows, dark red banners with the gold tree. No throne, no other furniture, no people: those are added in the game |

## 3. Ground: `batch6/ground/`

| File | Size | Draws |
|---|---|---|
| `snow.png` | 1024×1024 | trodden mountain snow with small stones and blades of dead grass showing through, seen from straight above. **Seamless on all four sides**, evenly lit, no large single object that would repeat visibly |

## 4. Portrait: `batch6/portraits/`

| File | Size | Draws |
|---|---|---|
| `guild_master.png` | 1024×1024 | the master of the Adventurers Guild: a woman of about fifty, short grey hair, a scar across one eyebrow, calm and sharp eyes, dark leather coat with a fur collar and a silver guild badge, a hall with hunting trophies dim behind her. Head and shoulders, the face large and in the middle, like the portraits already in the game |
