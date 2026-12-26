"""Writes data/progression/collection.json and cuts the small pictures of the monsters
out of their sheets into assets/collection/.

    python3 tools/make_collection.py

The collection book (scripts/ui/collection_book.gd) has a page for each land, one for
what bosses left behind and one for treasures.
"""
import json, os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
load = lambda p: json.load(open(os.path.join(HERE, "data", p)))
ITEMS = load("items/items.json")["items"]
FOES = {e["id"]: e for f in ("enemies", "kingdom") for e in load("enemies/%s.json" % f)["enemies"]}
SPAWNS = {s["tag"]: s for q in load("quests/quests.json")["quests"].values() for s in q.get("spawns", [])}
OUT = os.path.join(HERE, "assets/collection")
PAGES = [["greenfield", "Greenfield", "kingdom/crest_greenfield"], ["fields", "Royal Fields", "kingdom/crest_fields"], ["ironridge", "Ironridge", "kingdom/crest_ironridge"], ["shadowfen", "Shadowfen", "kingdom/crest_shadowfen"],
         ["scorchlands", "The Scorchlands", "kingdom/crest_scorchlands"], ["crownlands", "The Crownlands", "kingdom/crest_crownlands"], ["trophies", "Trophies", "kingdom/trophies"], ["treasures", "Treasures", "markers/chest"], ["prizes", "Festival prizes", "contests/medal_3"]]
MONSTERS = {
    "greenfield": {
        "green_slime": "Harmless, unless you are a boot. It eats grass, rain and whatever falls into it.",
        "wild_boar": "Short legs, shorter temper. It lowers its head before it runs. That is your moment to step aside.",
        "forest_wolf": "One wolf is a surprise. The second one is already behind you.",
        "goblin_scout": "Small, quick and always out of reach. It throws stones, and it keeps score.",
        "goblin_warrior": "It found a sword once and has been unbearable ever since.",
        "forest_guardian": "The grove grew it to keep people out. Nobody has told it that the people live here now.",
        "goblin_lord": "He calls it a kingdom. It is a camp with a chair in it.",
        "ancient_beast": "Older than the village and the oaks around it. It was asleep. Something woke it.",
        "old_greyfang": "Half the hunters of Ashbrook have a story about him. The other half have a scar.",
        "ploughbreaker": "Three ploughs, two fences and one scarecrow. The farmers stopped counting after that.",
        "mushroom_mother": "She does not chase anybody. She only waits until you are tired.",
        "black_howler": "It hunts when there is no moon. You hear it first, and then you hear nothing.",
        "heartwood_warden": "The oldest guardian of the grove. The rest of them listen to it.",
        "red_warlord": "He united the warbands with one good speech and a very large club.",
        "pale_beast": "White from nose to tail, and cold to the touch. It leaves no tracks in the snow."},
    "fields": {
        "field_hound": "Somebody trained them to guard the wheat. Then somebody stopped feeding them.",
        "bandit": "He was a farmer until the third tax of the year.",
        "bandit_archer": "He never misses a barn. A person who moves is another matter.",
        "bandit_brute": "He carries the hammer because he keeps forgetting the word for door.",
        "cursed_scarecrow": "The crows left first. Then the farmer. The scarecrow stayed, and got bored.",
        "toll_master": "It is not his road, and the toll has no upper limit.",
        "bandit_captain": "He still wears the coat of the king's army, with the badge cut off.",
        "fifth_scarecrow": "There are four scarecrows in that field. Everybody agrees on four."},
    "ironridge": {
        "rock_beetle": "Hit it on the shell and only one of you will be hurt.",
        "mountain_wolf": "Bigger than its cousins in the forest, and it has not had a warm meal since autumn.",
        "orc_fighter": "It respects a good fight. It respects a fast one less.",
        "orc_shaman": "The spirits tell him where you are. They do not tell him to duck.",
        "mountain_troll": "It sleeps for a week, eats for a day and is in a bad mood for all of it.",
        "ironridge_captain": "He closed the mine, kept the keys and put the miners behind the door.",
        "troll_chief": "The other trolls carry his food. None of them has asked why."},
    "shadowfen": {
        "swamp_leech": "It only wants a little. There are a great many of them.",
        "cursed_crow": "It follows travellers for days and remembers every face.",
        "skeleton_warrior": "It has forgotten who it fought for. It has not forgotten how.",
        "undead_knight": "His last order was to hold the road. Nobody came back to tell him to stop.",
        "shadow_assassin": "If you can see it, it has already decided that you may.",
        "cursed_guardian": "It was built to keep something in, not to keep you out.",
        "swamp_wraith": "She hums a cradle song. The fishermen know the words, and none of them will say why."},
    "scorchlands": {
        "ember_slime": "Like the green ones at home, except for the smell of burnt boot.",
        "fire_wolf": "It does not bark. It crackles.",
        "ashen_bandit": "He came for the gold under the ash. There was no gold.",
        "lava_golem": "It is slow. The ground around it is faster.",
        "infernal_knight": "The armour is empty. The anger inside it is not.",
        "flame_demon": "It was called once, by mistake, and has never found the way back.",
        "flame_tyrant": "He asked the fire for a throne, and it gave him one.",
        "old_cinder": "The first of the fire wolves. The others keep warm beside it."},
    "crownlands": {
        "ancient_guardian": "It still bows to the crown on your coin. Then it attacks you.",
        "corrupted_knight": "There were three hundred of them, sworn to stay for ever. They stayed.",
        "abyssal_beast": "Nobody has a name for it that was not made up while running.",
        "fallen_champion": "Songs were written about them. Nobody remembers the tunes.",
        "royal_executioner": "The last king gave no more orders. He goes on with the old ones.",
        "forgotten_king": "His name was cut out of every stone in the kingdom. He has been looking for it."}}
BOSSES = {"The Ancient Forest Beast": "ancient_beast", "The Ironhide Troll Chief": "troll_chief"}
TREASURES = ["ashwood_grip", "royal_letter", "guild_badge", "queens_portrait", "prison_key", "moonstone", "soul_ember", "star_shard", "lucky_coin", "phoenix_feather", "the_unwritten_crown"]


def picture(id):
    spawn = SPAWNS.get(id, {})
    foe = FOES.get(id) or FOES[spawn["enemy"]]
    sheet = Image.open(os.path.join(HERE, foe["sheet"].replace("res://", ""))).convert("RGBA")
    if "frame" in foe:
        w, h = foe["frame"]
        cut = sheet.crop((0, foe["clips"]["idle"] * h, w, (foe["clips"]["idle"] + 1) * h))
    else:
        x, y, w, h = foe["clips"]["stand"][0][:4]
        cut = sheet.crop((x, y, x + w, y + h))
    if spawn and id not in FOES:
        a = np.asarray(cut).astype(float) / 255
        pale = spawn.get("pale", 0)
        bone = (a[..., :3].max(-1, keepdims=True) ** 0.62) * [1.0, 0.985, 0.94]
        a[..., :3] = np.clip((a[..., :3] * (1 - pale) + bone * pale) * spawn.get("tint", [1, 1, 1]), 0, 1)
        cut = Image.fromarray((a * 255).round().astype("uint8"))
    cut = cut.crop(cut.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())
    if max(cut.size) > 200:
        cut.thumbnail((200, 200), Image.LANCZOS)
    framed = Image.new("RGBA", (cut.width + 4, cut.height + 4))  # nothing touches the edge
    framed.paste(cut, (2, 2))
    framed.save(os.path.join(OUT, id + ".png"), optimize=True)


os.makedirs(OUT, exist_ok=True)
entries = []
for page, there in MONSTERS.items():
    for id, text in there.items():
        spawn = SPAWNS.get(id, {})
        foe = FOES.get(id) or FOES[spawn["enemy"]]
        picture(id)
        e = {"id": id, "page": page, "name": foe["name"] if id in FOES else spawn["name"], "text": text, "key": "kill:" + id, "icon": "collection/" + id}
        great = id not in FOES or foe.get("kind") in ("elite", "boss") or id in ("goblin_lord", "ancient_beast")
        if great:
            e["great"] = True
        if id not in FOES:
            e["level"] = spawn["level"]
        elif isinstance(foe.get("level"), list):
            e["level"] = foe["level"]
        e["drops"] = [l["item"] for l in foe["loot"] if ITEMS[l["item"]]["type"] == "material"] if id in FOES else []
        entries.append(e)
who = {e["name"].removeprefix("The "): e["id"] for e in entries}
for id, item in ITEMS.items():
    if item.get("boss"):
        boss = who[item["boss"].removeprefix("The ")]
        entries.append({"id": id, "page": "trophies", "name": item["name"], "text": item["description"], "key": "own:" + id, "icon": "item:" + id, "from": boss, "whose": item["boss"]})
for id in TREASURES:
    entries.append({"id": id, "page": "treasures", "name": ITEMS[id]["name"], "text": ITEMS[id]["description"], "key": "own:" + id, "icon": "item:" + id})
for s in json.load(open(os.path.join(HERE, "data/contests.json")))["contests"].values():
    entries.append({"id": s["prize"]["id"], "page": "prizes", "name": s["prize"]["name"], "text": s["prize"]["text"], "key": "own:" + s["prize"]["id"], "icon": "contests/" + s["prize"]["id"], "contest": s["name"], "words": s["prize"]["words"]})
missing = set(FOES) - {e["id"] for e in entries}
assert not missing, missing
json.dump({"_comment": "Written by tools/make_collection.py.", "groups": [dict(zip(("id", "name", "icon"), p)) for p in PAGES], "entries": entries}, open(os.path.join(HERE, "data/progression/collection.json"), "w"), indent=1, ensure_ascii=False)
print(len(entries), {p[0]: sum(e["page"] == p[0] for e in entries) for p in PAGES}, sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".png")) // 1024, "KB")
