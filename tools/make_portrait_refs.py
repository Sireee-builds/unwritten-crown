"""Makes the pictures from which the missing portraits are painted: docs/samples/portraits_8/<file>.png.
On the left the face as the game shows it now, on the right the whole figure as it walks or fights.

    python3 tools/make_portrait_refs.py
"""
import json, os
import numpy as np
from PIL import Image, ImageDraw
from pack_people import DRESS, ZONES, ROOT, SRC, dye, light, mark

OUT = os.path.join(ROOT, "docs", "samples", "portraits_8")
BOSSES = ["toll_master", "bandit_captain", "ironridge_captain", "troll_chief", "cursed_guardian", "swamp_wraith", "flame_demon", "flame_tyrant", "forgotten_king"]
GUARDS = ["gate_guard_west", "gate_guard_north", "gate_guard_east", "gate_guard_south"]
PEOPLE = ["castle_maid", "castle_priest", "city_bard", "city_astronomer", "fields_farmer", "fields_miller", "fields_pilgrim", "toll_keeper", "burnt_farmer", "millbrook_woman",
          "mine_foreman", "oreham_woman", "oreham_old", "oreham_smith", "peak_hunter", "fen_witch", "fen_fisher", "fen_gravekeeper", "fen_scholar", "ash_smith", "ash_wanderer", "crown_scholar", "crown_ghost"]
BACK = (46, 42, 50)


def person(look, who):
    spec = json.load(open(os.path.join(ROOT, "data/npcs/kingdom_sheets.json")))[look]
    w, h = spec["frame"]
    plain = np.array(Image.open(os.path.join(SRC, look + ".png")).convert("RGBA").crop((0, 0, w, h)))
    if who in DRESS:
        part = mark(look, Image.fromarray(plain), spec["foot"], spec["tall"])
        lum = light(plain[..., :3].astype(np.float32) / 255)
        names = list(ZONES[look])
        means = [float(lum[part == n].mean()) if (part == n).any() else 0.0 for n in range(1, len(names) + 1)]
        plain[..., :3] = dye(plain[..., :3], part, means, {n + 1: DRESS[who][z] for n, z in enumerate(names) if DRESS[who].get(z)})
    img = Image.fromarray(plain)
    faces = os.path.join(ROOT, "assets/kingdom_folk/faces/%s.png")
    return img.crop(img.getbbox()), Image.open(faces % who if os.path.exists(faces % who) else faces % look).convert("RGBA")


def _foes():
    d = json.load(open(os.path.join(ROOT, "data/enemies/kingdom.json")))
    return d["enemies"] if isinstance(d, dict) else d


def foe(name):
    book = {f["id"]: f for f in _foes()}
    x, y, w, h = book[name]["clips"]["stand"][0][:4]
    sheet = Image.open(os.path.join(ROOT, "assets/foes", name + ".png")).convert("RGBA")
    return sheet.crop((x, y, x + w, y + h)), Image.open(os.path.join(ROOT, "assets/foes/faces", name + ".png")).convert("RGBA")


def card(figure, face):
    img = Image.new("RGB", (1240, 640), BACK)
    face = face.resize((600, 600), Image.NEAREST)
    img.paste(face, (20, 20), face)
    k = min(580 / figure.width, 600 / figure.height)
    figure = figure.resize((round(figure.width * k), round(figure.height * k)), Image.NEAREST)
    img.paste(figure, (930 - figure.width // 2, 620 - figure.height), figure)
    return img


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    people = json.load(open(os.path.join(ROOT, "data/npcs/kingdom.json")))["npcs"]
    cards = {n: card(*foe(n)) for n in BOSSES}
    cards.update({n: card(*person(n, n)) for n in GUARDS})
    cards.update({n: card(*person(people[n]["look"], n)) for n in PEOPLE})
    sheet = Image.new("RGB", (6 * 320, 6 * 190), BACK)
    d = ImageDraw.Draw(sheet)
    for i, (name, img) in enumerate(cards.items()):
        img.quantize(128, dither=Image.Dither.NONE).save(os.path.join(OUT, name + ".png"), optimize=True)
        sheet.paste(img.resize((310, 160)), (i % 6 * 320 + 5, i // 6 * 190 + 22))
        d.text((i % 6 * 320 + 8, i // 6 * 190 + 6), name + ".png", fill=(240, 220, 170))
    sheet.save(os.path.join(OUT, "all.png"), optimize=True)
    print(len(cards), sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, "KB")
