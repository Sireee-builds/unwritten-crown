# Outfits of the two paths

The project owner's picks, the same for the boy and the girl. The pictures are in `level10` to `level50`, named `<boy or girl>_<arch or necro>_<number>.png`. There is no outfit at level 40.

| Level | Archmage path | Necromancer path | Name in the game |
|---|---|---|---|
| 10 | `level10`, arch 1 | `level10`, necro 2 | Archmage, Necromancer |
| 20 | `level20`, arch 2 | `level20`, necro 2 | High Archmage, Bone Lord / Bone Lady |
| 30 | `level30`, arch 2 | `level40`, necro 1 | Astral Sage, Soul Sovereign |
| 50 | `level50`, arch 3 | `level50`, necro 1 | Celestial King / Queen, Soul Emperor / Empress |

A new outfit is put on when its level is reached. All opened outfits can be changed on the Character screen (C); the others show there with their level.

## How the grown heroes are made

- `grown/<look>_<boy or girl>.zip`: the full-size drawings, about 200 dots tall in frames of 256 by 256.
- `python3 -I tools/grown_sheet.py hero_source/grown assets/hero data/casting_hands.json` turns them into the sheets of the game. It also finds the hands in every casting frame and the frame in which the spell leaves them, so that light and spells start at the open palm.
- `tools/grown_fixes.json`: corrections by hand. `instead` replaces a frame (`"raise:5"` is a frame of another movement), `hands` corrects a hand or the frame the spell leaves (`go`), `unused` lists drawings that went wrong.
- The aura of level 50 is drawn by `scripts/player/look_aura.gd`.
