"""Brings Codex's fourth batch (codex_assets/batch4: buttons, icons, map markers
and interface pieces) into assets/codex/kit at twice the size they are drawn,
so they stay sharp on large screens.

Run:  python3 tools/import_codex4.py [source]
"""
import glob
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    source = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "codex_assets", "batch4")
    n = 0
    for path in sorted(glob.glob(os.path.join(source, "*", "*.png"))):
        out = os.path.join(ROOT, "assets", "codex", "kit", os.path.relpath(path, source))
        os.makedirs(os.path.dirname(out), exist_ok=True)
        im = Image.open(path).convert("RGBA").convert("RGBa")  # premultiplied: no dark fringes
        im.resize((im.width // 2, im.height // 2), Image.LANCZOS).convert("RGBA").save(out, optimize=True)
        n += 1
    print("imported", n)


if __name__ == "__main__":
    main()
