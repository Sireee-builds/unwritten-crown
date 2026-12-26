"""Makes the pictures from which the missing portraits are painted: docs/samples/portraits_8/<file>.png,
and those of request 10: docs/samples/portraits_10/<file>.png.
On the left the face as the game shows it now, on the right the whole figure as it walks or fights.

    python3 tools/make_portrait_refs.py 8|10
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from pack_people import DRESS, ZONES, ROOT, SRC, dye, light, mark

BOSSES = ["toll_master", "bandit_captain", "ironridge_captain", "troll_chief", "cursed_guardian", "swamp_wraith", "flame_demon", "flame_tyrant", "forgotten_king"]
GUARDS = ["gate_guard_west", "gate_guard_north", "gate_guard_east", "gate_guard_south"]
PEOPLE = ["castle_maid", "castle_priest", "city_bard", "city_astronomer", "fields_farmer", "fields_miller", "fields_pilgrim", "toll_keeper", "burnt_farmer", "millbrook_woman",
          "mine_foreman", "oreham_woman", "oreham_old", "oreham_smith", "peak_hunter", "fen_witch", "fen_fisher", "fen_gravekeeper", "fen_scholar", "ash_smith", "ash_wanderer", "crown_scholar", "crown_ghost"]
ATTENDANTS = {"guild_attendant_quests": "quests_a", "guild_attendant_recruiting": "hiring_b"}  # docs/samples/guild/attendants
CITIZENS = ["castle_cook", "home_noble", "market_baker", "market_fish", "market_flowers", "market_butcher", "market_toys", "city_scribe", "city_midwife",
            "fields_wife", "fields_miller_wife", "fields_watermiller", "fields_trader_woman", "ore_miner"]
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


def attendant(name):
    img = Image.open(os.path.join(ROOT, "docs/samples/guild/attendants", name + ".png")).convert("RGBA")
    img = img.crop(img.getbbox())
    head = img.crop((0, 0, img.width, 62))  # head and shoulders
    row = np.array(head.getchannel("A"))[8:40].max(0).nonzero()[0]
    x = (int(row[0]) + int(row[-1])) // 2
    face = Image.new("RGBA", (66, 66))
    face.paste(img.crop((x - 33, 0, x + 33, 62)), (0, 4))
    return img, face


def write(cards, folder, wide):
    out = os.path.join(ROOT, "docs", "samples", folder)
    os.makedirs(out, exist_ok=True)
    sheet = Image.new("RGB", (wide * 320, -(-len(cards) // wide) * 190), BACK)
    d = ImageDraw.Draw(sheet)
    for i, (name, img) in enumerate(cards.items()):
        img.quantize(128, dither=Image.Dither.NONE).save(os.path.join(out, name + ".png"), optimize=True)
        sheet.paste(img.resize((310, 160)), (i % wide * 320 + 5, i // wide * 190 + 22))
        d.text((i % wide * 320 + 8, i // wide * 190 + 6), name + ".png", fill=(240, 220, 170))
    sheet.save(os.path.join(out, "all.png"), optimize=True)
    print(folder, len(cards), sum(os.path.getsize(os.path.join(out, f)) for f in os.listdir(out)) // 1024, "KB")


if __name__ == "__main__":
    people = json.load(open(os.path.join(ROOT, "data/npcs/kingdom.json")))["npcs"]
    if "8" in sys.argv[1:]:
        cards = {n: card(*foe(n)) for n in BOSSES}
        cards.update({n: card(*person(n, n)) for n in GUARDS})
        cards.update({n: card(*person(people[n]["look"], n)) for n in PEOPLE})
        write(cards, "portraits_8", 6)
    if "10" in sys.argv[1:]:
        cards = {n: card(*attendant(a)) for n, a in ATTENDANTS.items()}
        cards.update({n: card(*person(people[n]["look"], n)) for n in CITIZENS})
        write(cards, "portraits_10", 4)
