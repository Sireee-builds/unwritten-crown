"""Makes the small web version for Vercel out of a Godot web export.

    godot --headless --export-release Web build/web/index.html
    python3 tools/pack_vercel.py build/web build/vercel

The plain export is over 100 MB, all of which a phone would have to fetch before
it sees anything. Here everything travels compressed and in lots:
  1. the engine and what the title and the making of a hero need (the "menu" list
     in data/loading.json, see loading_lists.py): the page waits only for this;
  2. the world, fetched while the player is busy there (scripts/ui/game_parts.gd);
  3. the clothes of grown heroes (level 20 and on) and the guests from the kingdom, fetched during the game;
  4. the kingdom, when the hero nears the border, and then its monsters;
  5. the eight adventurers of the guild, last of all;
  6. the music, which the browser itself unpacks and plays.
File names carry a fingerprint of what is inside, so a browser keeps them for good
and only fetches again what has changed. Needs ffmpeg for the music.
"""
import gzip, hashlib, json, os, re, shutil, struct, subprocess, sys
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = "https://unwrittencrown.sirebuilds.com/"
TITLE = "The Unwritten Crown"
ABOUT = ("A 2D dark fantasy action RPG in your browser, on a computer or a phone. "
         "Rise from a poor villager of Ashbrook to a mage of Greenfield.")

SHIM = open(os.path.join(HERE, "web", "parts.js")).read()
GROWN = re.compile(r"assets/hero/(archmage20|necromancer20|sage|sovereign|sage50|sovereign50)_(boy|girl)/")
# the trader and the visitors, who also come to Ashbrook (data/npcs/guests.json)
GUESTS = re.compile(r"assets/(kingdom_folk/(faces/)?(%s)(_parts)?|environments/kingdom/props/trader_\w+)\.png" % "|".join(sorted(
    {name for who in json.load(open(os.path.join(HERE, "data", "npcs", "guests.json")))["guests"]
     for name in (who, json.load(open(os.path.join(HERE, "data", "npcs", "kingdom.json")))["npcs"][who]["look"])})))
KINGDOM = re.compile(r"assets/(environments/kingdom|kingdom_folk)/")
# the people of Ashbrook, drawn like those of the city, come with the world
VILLAGE = {"assets/kingdom_folk/%s.png" % who["look"] for who in json.load(open(os.path.join(HERE, "data", "npcs", "npcs.json")))["npcs"].values() if "look" in who}
# the Straw King fights in Ashbrook, long before anybody has seen the kingdom
FOES = re.compile(r"assets/foes/(?!straw_king\.png|fx/(slash|straw|feather|dust|spark|smoke)\.png|sounds/crow_)")
GUILD = re.compile(r"assets/(guild|audio/guild)/")
WORLD_PART = 8 * 1024 * 1024  # each is unpacked by itself, so a lost one is cheap to fetch again


def read_pck(data):
    """The files in a Godot 4 pack: [(path, bytes, flags)], and its header."""
    assert data[:4] == b"GDPC" and struct.unpack("<I", data[4:8])[0] == 2
    flags, base = struct.unpack("<IQ", data[20:32])
    assert flags & 1 == 0, "encrypted"
    at = 96
    count, = struct.unpack("<I", data[at:at + 4])
    at += 4
    files = []
    for _ in range(count):
        n, = struct.unpack("<I", data[at:at + 4])
        path = data[at + 4:at + 4 + n].rstrip(b"\0").decode()
        at += 4 + n
        where, size = struct.unpack("<QQ", data[at:at + 16])
        kind, = struct.unpack("<I", data[at + 32:at + 36])
        at += 36
        body = data[base + where:base + where + size]
        assert hashlib.md5(body).digest() == data[at - 20:at - 4], path
        files.append((path, body, kind))
    return files, data[:20]


def write_pck(files, head):
    index, body = b"", b""
    parts = []
    where = 0
    for path, data, kind in files:
        name = path.encode()
        name += b"\0" * (-len(name) % 4)
        index += struct.pack("<I", len(name)) + name + struct.pack("<QQ", where, len(data)) + hashlib.md5(data).digest() + struct.pack("<I", kind)
        pad = b"\0" * (-len(data) % 32)
        parts += [data, pad]
        where += len(data) + len(pad)
    body = b"".join(parts)
    base = 100 + len(index)
    base += -base % 32
    top = head + struct.pack("<IQ", 0, base) + b"\0" * 64 + struct.pack("<I", len(files)) + index
    return top + b"\0" * (base - len(top)) + body


def rooms(script):
    """The pictures that the rooms in this script are made of."""
    text = open(os.path.join(HERE, "scripts", "world", script)).read()
    text = text[text.index("const ROOMS"):]
    text = re.sub(r'"fire": \[[^\]]*\]', "", text[:text.index("\n}\n")])
    return {"assets/codex/furniture/%s.png" % n for n in re.findall(r'\["([a-z_]+)", \d+, \d+', text)} \
        | {"assets/codex/interiors/room_%s.png" % n for n in re.findall(r'"art": "(\w+)"', text)} \
        | {"assets/codex/interiors/%s.png" % n for n in re.findall(r'"picture": "(\w+)"', text)}


def festivals(place):
    """The pictures for the festivals of "greenfield" or "kingdom"."""
    return {"assets/environments/festivals/%s.png" % n for f in json.load(open(os.path.join(HERE, "data", "festivals.json")))["festivals"] if f["place"] == place
            for n in [p[0] for p in f["pieces"]] + ["dance_" + c[0] for c in f["couples"]] + ["dance_solo_" + s[1] for s in f["solos"]]}


def of_the_city():
    """What else only the kingdom shows: portraits, the hero's house, the endings, the paintings of its festivals."""
    people = json.load(open(os.path.join(HERE, "data", "npcs", "kingdom.json")))["npcs"]
    names = {n for who, d in people.items() if who != "trader" for n in (who, d.get("portrait", ""), d.get("look", ""))}
    art = os.path.join(HERE, "assets", "codex")
    out = {"portraits/%s.png" % n for n in names if n and os.path.exists(os.path.join(art, "portraits", n + ".png"))}
    out |= {"furniture/" + f for f in os.listdir(os.path.join(art, "furniture")) if f.startswith(("trophy_", "storage_trunk")) and f.endswith(".png") and f != "trophy_antlers.png"}
    out |= {"story/" + f for f in os.listdir(os.path.join(art, "story")) if f.endswith(".png")}
    out |= {"festivals/%s.png" % f["id"] for f in json.load(open(os.path.join(HERE, "data", "festivals.json")))["festivals"] if f["place"] == "kingdom"}
    return {"assets/codex/" + f for f in out}


def split(data):
    """Six packs: all that is small or needed before the world, the rest, the clothes of grown heroes, the kingdom, its monsters, and the adventurers of the guild."""
    menu = set(json.load(open(os.path.join(HERE, "data", "loading.json")))["menu"])
    files, head = read_pck(data)
    city, village = rooms("city_rooms.gd") | of_the_city(), rooms("interiors.gd")
    lost = (city | village) - {f[0].replace("res://", "")[:-7] for f in files}
    assert len(city) > 50 and not lost, "left out by exclude_filter in export_presets.cfg: %s" % sorted(lost)
    city |= festivals("kingdom") - festivals("greenfield")
    first, grown, kingdom, foes, guild = set(), set(), set(), set(), set()
    for path, body, _ in files:
        if path.endswith(".import") and path[:-7].replace("res://", "") in {m[6:] for m in menu}:
            first |= set(re.findall(r"res://(\.godot/imported/[^\"\]]+)", body.decode()))
        elif path.endswith(".import") and (GROWN.match(path.replace("res://", "")) or GUESTS.match(path.replace("res://", ""))):
            grown |= set(re.findall(r"res://(\.godot/imported/[^\"\]]+)", body.decode()))
        elif path.endswith(".import") and ((KINGDOM.match(path.replace("res://", "")) and path.replace("res://", "")[:-7] not in VILLAGE) or path.replace("res://", "")[:-7] in city - village):
            kingdom |= set(re.findall(r"res://(\.godot/imported/[^\"\]]+)", body.decode()))
        elif path.endswith(".import") and FOES.match(path.replace("res://", "")):
            foes |= set(re.findall(r"res://(\.godot/imported/[^\"\]]+)", body.decode()))
        elif path.endswith(".import") and GUILD.match(path.replace("res://", "")):
            guild |= set(re.findall(r"res://(\.godot/imported/[^\"\]]+)", body.decode()))
    one, two, three, four, five, six = [], [], [], [], [], []
    for f in files:
        name = f[0].replace("res://", "")
        if name.endswith(".oggvorbisstr") and re.search("theme_|festival_", name):
            continue  # the page plays these
        assert not name.startswith("build/"), name
        late = name.endswith(".dat") or (name.startswith(".godot/imported/") and name not in first)
        (six if name in guild else five if name in foes else four if name in kingdom or (late and KINGDOM.match(name)) or name == "data/maps/kingdom.json" else three if name in grown else two if late else one).append(f)
    assert len(first) > 80 and len(two) > 300 and len(three) >= 12 and len(four) > 300 and len(five) > 80 and len(six) > 150, (len(first), len(two), len(three), len(four), len(five), len(six))
    here = "".join(f[0] for f in two)
    assert VILLAGE and all("/%s-" % os.path.basename(p) in here for p in VILLAGE | festivals("greenfield")), "Ashbrook would open without its people"
    return tuple(write_pck(lot, head) for lot in (one, two, three, four, five, six))


def song(path):
    """The loop as an mp3 with a piece of itself before and after, so that it can
    be looped inside, clear of the silence that mp3 adds at both ends."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", "44100", "-f", "s16le", "-"], capture_output=True, check=True).stdout
    side = 44100 // 2 * 4
    mp3 = subprocess.run(["ffmpeg", "-v", "error", "-f", "s16le", "-ar", "44100", "-ac", "2", "-i", "-", "-map_metadata", "-1", "-c:a", "libmp3lame",
                          "-b:a", "128k", "-f", "mp3", "-"], input=raw[-side:] + raw + raw[:side], capture_output=True, check=True).stdout
    return mp3, len(raw) / 4 / 44100


def main(src, out):
    shutil.rmtree(out, ignore_errors=True)
    open(os.path.join(os.path.dirname(out.rstrip("/")), ".gdignore"), "w").close()  # or Godot takes it for part of the game
    os.makedirs(os.path.join(out, "data"))

    def put(data, kind):
        to = "data/%s.%s" % (hashlib.sha256(data).hexdigest()[:20], kind)
        open(os.path.join(out, to), "wb").write(data)
        return to
    first, world, grown, kingdom, foes, guild = split(open(os.path.join(src, "index.pck"), "rb").read())
    for name, data in (("first.pck", first), ("world.pck", world), ("grown.pck", grown), ("kingdom.pck", kingdom), ("foes.pck", foes), ("guild.pck", guild)):  # to try them out: see tests/menu_tour.gd
        open(os.path.join(os.path.dirname(out.rstrip("/")), name), "wb").write(data)
    plan = {"first": {}, "world": {"size": len(world), "parts": []}, "grown": {"size": len(grown), "parts": []},
            "kingdom": {"size": len(kingdom), "parts": []}, "foes": {"size": len(foes), "parts": []}, "guild": {"size": len(guild), "parts": []}, "music": {}}
    for name, data in (("index.wasm", open(os.path.join(src, "index.wasm"), "rb").read()), ("index.pck", first)):
        tight = gzip.compress(data, 9, mtime=0)
        plan["first"][name] = {"file": put(tight, "bin"), "size": len(tight)}
    for lot, data, at in [(lot, data, at) for lot, data in (("world", world), ("grown", grown), ("kingdom", kingdom), ("foes", foes), ("guild", guild)) for at in range(0, len(data), WORLD_PART)]:
        tight = gzip.compress(data[at:at + WORLD_PART], 9, mtime=0)
        plan[lot]["parts"].append({"file": put(tight, "bin"), "size": len(tight), "at": at})
    for n in ("theme_1", "theme_2", "festival_1", "festival_2"):
        mp3, length = song(os.path.join(HERE, "assets/audio/music", n + ".ogg"))
        plan["music"][n] = {"file": put(mp3, "mp3"), "length": length}
    for name in sorted(os.listdir(src)):
        if name.endswith((".js", ".png")):
            shutil.copy(os.path.join(src, name), out)
    cover = Image.open(os.path.join(HERE, "assets/codex/logo/web_cover.png")).convert("RGB")
    cover.resize((1200, 675), Image.LANCZOS).save(os.path.join(out, "cover.jpg"), quality=86)

    html = open(os.path.join(src, "index.html")).read()
    script = '\t\t<script src="index.js"></script>'
    assert html.count(script) == 1 and html.count("</title>\n") == 1 and "claude:search" not in html
    head = "".join('\t\t<meta %s content="%s">\n' % m for m in (
        ('name="description"', ABOUT), ('property="og:title"', TITLE), ('property="og:description"', ABOUT),
        ('property="og:type"', "website"), ('property="og:url"', SITE), ('property="og:image"', SITE + "cover.jpg"),
        ('name="twitter:card"', "summary_large_image")))
    sizes = re.search(r'"fileSizes":\{[^}]*\}', html).group(0)
    html = html.replace(sizes, re.sub(r'("index\.pck":)\d+', r"\g<1>%d" % len(first), sizes))
    shim = "\t\t<script>\n" + SHIM.replace("$PLAN", json.dumps(plan)) + "\t\t</script>\n"
    html = html.replace("</title>\n", "</title>\n" + head).replace(script, shim + script)
    open(os.path.join(out, "index.html"), "w").write(html)
    json.dump({"$schema": "https://openapi.vercel.sh/vercel.json", "framework": None, "buildCommand": None,
               "installCommand": None, "outputDirectory": ".",
               "headers": [{"source": "/data/(.*)", "headers": [
                   {"key": "Cache-Control", "value": "public, max-age=31536000, immutable"}]}]},
              open(os.path.join(out, "vercel.json"), "w"), indent=2)
    total = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(out) for f in fs)
    print("%.1f MB in %s: %.1f to the title, then %.1f for the world, %.1f for grown heroes, %.1f for the kingdom, %.1f for its monsters and %.1f for the guild" % (total / 1e6, out,
          sum(f["size"] for f in plan["first"].values()) / 1e6, *(sum(p["size"] for p in plan[lot]["parts"]) / 1e6 for lot in ("world", "grown", "kingdom", "foes", "guild"))))


main(*sys.argv[1:3])
