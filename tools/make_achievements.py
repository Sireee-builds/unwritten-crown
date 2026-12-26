"""Writes data/progression/achievements.json and docs/ACHIEVEMENTS.md.

    python3 tools/make_achievements.py

Only what matters, and some secrets. Each has: id, group, name, text, gold, need,
and one way of counting (autoload/AchievementManager.gd):
  count   a counter, such as "kill:goblin_lord"
  of      a list of counters: how many of them are more than nothing
  quests  a list of quests: how many are done
  fact    something the game knows anyway, such as the level
Those of the group "secret" show neither name nor text until they are earned.
"""
import json, os

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
load = lambda p: json.load(open(os.path.join(HERE, "data", p)))
QUESTS = load("quests/quests.json")["quests"]
ITEMS = load("items/items.json")["items"]
FIELD, KING = load("maps/greenfield.json"), load("maps/kingdom.json")
KINDS = {f: [e["id"] for e in load("enemies/%s.json" % f)["enemies"] if e.get("kind", "") not in ("elite", "boss") and e["id"] not in ("goblin_lord", "ancient_beast")] for f in ("enemies", "kingdom")}
GEAR = {k: v for k, v in ITEMS.items() if v["type"] == "gear"}
GROUPS = [["hero", "The Hero", "achievements/medal_level"], ["hunt", "The Hunt", "achievements/medal_hunt"], ["boss", "Bosses", "achievements/medal_boss"], ["quest", "Quests", "achievements/medal_quest"],
          ["gear", "Gear", "achievements/medal_gear"], ["world", "The World", "achievements/medal_city"], ["guild", "Guild and Gates", "achievements/medal_guild"], ["secret", "Secret", "achievements/medal_secret"]]
out = []


def pay(gold):
    """Half as much again as is written here, in round numbers."""
    step = 5 if gold < 60 else 25 if gold < 600 else 100
    return int(gold * 1.5 / step + 0.5) * step


def add(group, id, name, text, gold, need=1, **how):
    assert len(how) == 1, id
    assert all(q in QUESTS for q in how.get("quests", [])), id
    out.append(dict({"id": id, "group": group, "name": name, "text": text, "gold": pay(gold), "icon": "achievements/" + id, "need": need}, **how))


add("hero", "level_10", "A Path of Your Own", "Reach level 10", 100, 10, fact="level")
add("hero", "level_30", "The Edge of the Map", "Reach level 30", 500, 30, fact="level")
add("hero", "level_50", "Older Than the Songs", "Reach level 50", 1000, 50, fact="level")
add("hero", "level_80", "Nothing Left to Learn", "Reach level 80", 2500, 80, fact="level")
add("hero", "path", "Light or Bone", "Choose your path: Archmage or Necromancer", 100, fact="path")
add("hero", "ultimate", "The Last Word", "Learn an ultimate skill", 1000, fact="ultimate")

add("hunt", "kills_1", "The First One", "Defeat a monster", 10, count="kill")
add("hunt", "kills_100", "A Name among Wolves", "Defeat 100 monsters", 150, 100, count="kill")
add("hunt", "kills_1000", "They Have Heard of You", "Defeat 1,000 monsters", 750, 1000, count="kill")
add("hunt", "kills_3000", "Quiet Roads", "Defeat 3,000 monsters", 2500, 3000, count="kill")
add("hunt", "kinds_greenfield", "Everything That Bites", "Defeat one of every kind of monster in Greenfield", 250, len(KINDS["enemies"]), of=["kill:" + k for k in KINDS["enemies"]])
add("hunt", "kinds_kingdom", "Everything That Remembers", "Defeat one of every kind of monster in the kingdom", 2000, len(KINDS["kingdom"]), of=["kill:" + k for k in KINDS["kingdom"]])

for id, name, text, gold in [
        ("goblin_lord", "The Camp Has No Lord", "Defeat the Goblin Lord", 150), ("ancient_beast", "Older Than the Oaks", "Defeat the Ancient Forest Beast", 200),
        ("bandit_captain", "Mutiny", "Defeat the Bandit Captain", 750), ("troll_chief", "The Mountain Is Quieter", "Defeat the Ironhide Troll Chief", 1000), ("swamp_wraith", "Rest Now", "Defeat the Swamp Wraith", 1250),
        ("flame_tyrant", "The Throne Is Cold", "Defeat the Flame Tyrant", 1500), ("forgotten_king", "Remembered", "Defeat the Forgotten King", 2500)]:
    add("boss", "boss_" + id, name, text, gold, count="kill:" + id)

home = [q for q in QUESTS if "land" not in QUESTS[q]]
add("quest", "quests_1", "Somebody Had to Do It", "Finish a quest", 10, quests=list(QUESTS))
add("quest", "quests_greenfield", "Ashbrook Will Miss You", "Finish every quest of Ashbrook and Greenfield", 750, len(home), quests=home)
add("quest", "letter", "Sealed in Red Wax", "Get a letter with a crown on it", 500, quests=["q030_a_letter_with_a_crown"])
add("quest", "crown", "The Unwritten Crown", "Decide what becomes of the crown", 3000, quests=["k09_the_unwritten_crown"])
add("quest", "quests_all", "Every Last One", "Finish all %d quests" % len(QUESTS), 3000, len(QUESTS), quests=list(QUESTS))

add("gear", "worn", "Dressed for It", "Wear something in all 8 places", 100, 8, fact="worn")
add("gear", "craft", "Made to Measure", "Have a piece of gear made", 100, count="craft")
add("gear", "finished", "As Good as It Gets", "Wear a piece improved to +3", 250, fact="finished")
add("gear", "legend", "It Has a Name", "Own a legendary piece", 1000, of=["own:" + k for k, v in GEAR.items() if v["rarity"] == "legendary"])
add("gear", "all_legendary", "People Kneel", "Wear a legendary piece in all 8 places", 3000, 8, fact="worn_legendary")

field = ["visit:" + a["name"] for a in FIELD["areas"]]
king = ["visit:" + a["name"] for a in KING["areas"]] + ["visit:" + l for l in KING["lands"]]
chests = ["chest:" + k for k in load("items/chests.json")["chests"]]
castle = ["castle", "upstairs", "throne", "war", "barracks", "chapel", "treasury", "dining", "gallery", "royal_bed", "library", "council", "cells"]
add("world", "greenfield", "Every Stone of Greenfield", "Visit all %d places in Greenfield" % len(field), 300, len(field), of=field)
add("world", "chests", "Nothing Stays Hidden", "Open all %d treasure chests of Greenfield" % len(chests), 400, len(chests), of=chests)
add("world", "valedorn", "So Many Roofs", "Walk into the city of Valedorn", 300, count="visit:Valedorn")
add("world", "castle", "Who Let You In?", "See every room of the royal castle", 1000, len(castle), of=["room:%s@kingdom" % r for r in castle])
add("world", "kingdom", "The Map Is Finished", "Visit all %d places in the kingdom" % len(king), 2500, len(king), of=king)
add("world", "renown", "They Name Children after You", "Be called \"Hero of Valedorn\"", 2500, 4, fact="renown")

for name, title, where in (("flower", "Eight Ribbons", "in Ashbrook at the Flower Dance"), ("harvest", "Long Live the Straw King", "in Ashbrook at the Harvest Feast"),
                                ("ball", "May I Have This Dance", "in Valedorn at the Blossom Ball"), ("crown", "Fire on the Square", "in Valedorn on Crown Night"),
                                ("apple", "Hands Behind Your Back", "in Valedorn at the Apple Fair"), ("lantern", "A Light for the Long Snow", "in Valedorn on the Night of Lanterns")):
    add("world", "fest_" + name, title, "Be on the square %s, while they dance" % where, 300, count="fest:" + name)
add("world", "fest_all", "Once Around the Sun", "Be there for all six festivals", 1500, 6, of=["fest:" + f["id"] for f in load("festivals.json")["festivals"]])

add("guild", "member", "Written in the Book", "Join the Adventurers Guild", 400, quests=["k02_a_name_in_the_guild_book"])
add("guild", "contracts", "Three before Breakfast", "Finish 30 guild contracts", 1500, 30, count="contract")
add("guild", "gates_1", "Hold the Gate", "Defend a gate of Valedorn", 400, count="gate")
add("guild", "gates_20", "As Good as a Wall", "Defend the city's gates 20 times", 2000, 20, count="gate")
add("guild", "nobody", "Everybody Goes Home", "Defend a gate with all four guards standing", 1000, count="gate_all")

elixirs = [k for k, v in ITEMS.items() if v["type"] == "elixir"]
add("secret", "fall", "It Happens to Everyone", "Fall in battle, and get up again", 25, count="fall")
add("secret", "above", "Bigger Than You", "Defeat a monster at least 4 levels above yours", 150, count="kill_above")
add("secret", "tax", "No Taxation", "Beat the tax collectors on the king's road", 500, count="kill:tax_collectors")
add("secret", "goose", "One Feather in the Pillow", "Spend a night at the Gilded Goose", 300, count="inn")
add("secret", "elixirs", "Do Not Mix", "Drink every kind of elixir", 1000, len(elixirs), of=["use:" + k for k in elixirs])
add("secret", "purse", "Richer Than the Taxman", "Carry 50,000 gold at once", 1000, 50000, fact="gold")
add("secret", "gallery", "The Wall Has a Face", "Turn the painting around", 750, quests=["k04_the_long_gallery"])
add("secret", "cell", "Not Locked for Long", "Get out of the castle's cells", 1000, quests=["k05_the_cell_below"])
add("secret", "name", "The Unwritten Name", "Learn who you are", 1500, quests=["k06_the_unwritten_name"])

assert all(os.path.exists(os.path.join(HERE, "assets/codex", icon + ".png")) for icon in [a["icon"] for a in out] + [g[2] for g in GROUPS])
for what in ("id", "name"):
    assert len({a[what] for a in out}) == len(out), what
assert all(a["need"] <= len(a.get("of", a.get("quests", [0] * 10 ** 5))) for a in out)
json.dump({"_comment": "Written by tools/make_achievements.py.", "groups": [dict(zip(("id", "name", "icon"), g)) for g in GROUPS], "achievements": out}, open(os.path.join(HERE, "data/progression/achievements.json"), "w"), indent=1, ensure_ascii=False)
doc = ["# Achievements: %d" % len(out), "", "Written by `tools/make_achievements.py`. They stand in the character window (C), in the tab \"Achievements\". Each pays its gold once, by itself. No credits were used."]
for g in GROUPS:
    doc += ["", "## %s: %d" % (g[1], sum(a["group"] == g[0] for a in out)), ""] + (["Their names and what to do stay hidden until they are earned.", ""] if g[0] == "secret" else []) + ["| Name | What to do | Gold |", "|---|---|---|"] + ["| %s | %s | %s |" % (a["name"], a["text"], f"{a['gold']:,}") for a in out if a["group"] == g[0]]
open(os.path.join(HERE, "docs/ACHIEVEMENTS.md"), "w").write("\n".join(doc) + "\n")
print(len(out), {g[0]: sum(a["group"] == g[0] for a in out) for g in GROUPS}, sum(a["gold"] for a in out))
