"""Draws the little iron padlock of a locked slot in the bag, dot by dot.

    python3 tools/make_lock.py
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOTS = """
................
.....oooooo.....
....oLLssddo....
...oLsoooosdo...
...oLo....odo...
...oLo....odo...
...oso....odo...
..oooooooooooo..
.oHGGGGGGGGGgdo.
.oGrggggggggrdo.
.oGgggKKKKgggdo.
.oGgggKKKKgggdo.
.oGggggKKggggdo.
.oGrgggKKgggrdo.
.ogddddddddddDo.
..oooooooooooo..
"""
COLOURS = {"o": "120e0c", "L": "d5dae0", "s": "8f979f", "d": "5a4326", "H": "ffe6a2", "G": "d9a94e", "g": "b07f35", "r": "f3cf7c", "K": "1a120d", "D": "41301c"}
IRON = {"d": "555c64"}  # the bow is of iron, the body of brass


def main():
    rows = DOTS.strip().splitlines()
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, dot in enumerate(row):
            if dot != ".":
                img.putpixel((x, y), tuple(bytes.fromhex((IRON if y < 7 else {}).get(dot, COLOURS[dot]))) + (255,))
    img.resize((96, 96), Image.NEAREST).save(os.path.join(ROOT, "assets/codex/kit/icons/lock.png"), optimize=True)


main()
