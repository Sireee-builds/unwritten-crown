"""Lays the title screen's still layers over one another, so the game draws one
picture in front of the sky instead of four.

Run:  python3 tools/flatten_menu.py
"""
import os

from PIL import Image

MENU = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "codex", "menu")

front = None
for name in ("mountains", "castle", "village", "trees"):
    layer = Image.open(os.path.join(MENU, "layers", name + ".png")).convert("RGBA")
    front = layer if front is None else Image.alpha_composite(front, layer)
front.save(os.path.join(MENU, "front.png"), optimize=True)
print("front.png", front.size)
