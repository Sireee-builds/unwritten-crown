"""Sets how Godot imports the high-resolution art: mipmaps (so it stays clean
when drawn small) and high-quality lossy compression (so the download stays
reasonable). Run after a first import, then import again.

Run:  python3 tools/set_import.py
"""
import glob
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ["assets/environments/greenfield", "assets/environments/birds", "assets/environments/festivals", "assets/ui/map", "assets/environments/greenfield/props", "assets/environments/kingdom", "assets/environments/kingdom/props", "assets/environments/kingdom/flow",
           "assets/codex/furniture", "assets/codex/achievements", "assets/codex/story", "assets/codex/festivals", "assets/codex/contests",
           "assets/codex/interiors", "assets/codex/menu", "assets/codex/menu_anim", "assets/codex/logo", "assets/codex/portraits", "assets/fx", "assets/ui/touch", "assets/ui/kingdom", "assets/kingdom_folk", "assets/kingdom_folk/faces", "assets/foes", "assets/foes/fx", "assets/foes/faces", "assets/collection", "assets/ui/banners", "assets/ui/guild", "assets/guild/ui", "assets/guild", "assets/guild/fx", "assets/guild/faces"]
QUALITY = {"assets/guild": 0.78, "assets/guild/fx": 0.7}  # much of it, and none of it is looked at closely
KEEP = ("dot.png", "shadow.png", "loading.png")


def main():
    n = 0
    for folder in FOLDERS:
        for path in glob.glob(os.path.join(ROOT, folder, "*map.png.import" if folder.endswith(("greenfield", "kingdom")) else "*.png.import")):
            if os.path.basename(path)[:-7] in KEEP or path.endswith("_parts.png.import"):
                continue
            text = open(path).read()
            new = re.sub(r"compress/mode=\d", "compress/mode=1", text)
            new = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=%s" % QUALITY.get(folder, 0.9), new)
            new = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", new)
            if new != text:
                open(path, "w").write(new)
                n += 1
    lossless = glob.glob(os.path.join(ROOT, "assets/hero/portrait_*", "*.png.import"))
    for look in ("archmage20", "necromancer20", "sage", "sovereign", "sage50", "sovereign50"):
        lossless += glob.glob(os.path.join(ROOT, "assets/hero", look + "_*", "*.png.import"))
    for folder in ("enemies", "bosses", "soldiers"):
        lossless += glob.glob(os.path.join(ROOT, "assets", folder, "*.png.import"))
    for path in lossless:
        text = open(path).read()
        new = re.sub(r"compress/mode=\d", "compress/mode=0", text)
        new = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", new)
        if new != text:
            open(path, "w").write(new)
            n += 1
    # interface pieces are drawn at many sizes: sharp, with mipmaps
    for path in glob.glob(os.path.join(ROOT, "assets/codex/kit", "*", "*.png.import")):
        text = open(path).read()
        new = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", text)
        if new != text:
            open(path, "w").write(new)
            n += 1
    for path in glob.glob(os.path.join(ROOT, "assets/audio/music", "*.ogg.import")):
        text = open(path).read()
        new = re.sub(r"loop=\w+", "loop=true", text)
        if new != text:
            open(path, "w").write(new)
            n += 1
    print("changed", n)


if __name__ == "__main__":
    main()
