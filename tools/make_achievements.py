"""Writes data/progression/achievements.json and docs/ACHIEVEMENTS.md.

    python3 tools/make_achievements.py

Only what matters, and some secrets. Each has: id, group, name, text, gold, icon, need,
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
GROUPS = [["hero", "The Hero", "kit/icons/exp"], ["hunt", "The Hunt", "kit/icons/attack"], ["boss", "Bosses", "markers/boss"], ["quest", "Quests", "markers/quest_available"],
          ["gear", "Gear", "kit/icons/defence"], ["world", "The World", "kit/markers/goal"], ["guild", "Guild and Gates", "kingdom/guild_4_gold"], ["secret", "Secret", "kit/icons/night"]]
out = []


def pay(gold):
    """Half as much again as is written here, in round numbers."""
    step = 5 if gold < 60 else 25 if gold < 600 else 100
    return int(gold * 1.5 / step + 0.5) * step


def add(group, id, name, text, gold, icon, need=1, **how):
    assert len(how) == 1, id
    assert all(q in QUESTS for q in how.get("quests", [])), id
    out.append(dict({"id": id, "group": group, "name": name, "text": text, "gold": pay(gold), "icon": "item:" + icon if icon in ITEMS else icon, "need": need}, **how))


add("hero", "level_10", "A Path of Your Own", "Reach level 10", 100, "kit/icons/exp", 10, fact="level")
add("hero", "level_30", "The Edge of the Map", "Reach level 30", 500, "kit/icons/exp", 30, fact="level")
add("hero", "level_50", "Older Than the Songs", "Reach level 50", 1000, "kit/icons/exp", 50, fact="level")
add("hero", "level_80", "Nothing Left to Learn", "Reach level 80", 2500, "kit/icons/exp", 80, fact="level")
add("hero", "path", "Light or Bone", "Choose your path: Archmage or Necromancer", 100, "emblems/mage", fact="path")
add("hero", "ultimate", "The Last Word", "Learn an ultimate skill", 1000, "kit/icons/magic", fact="ultimate")

add("hunt", "kills_1", "The First One", "Defeat a monster", 10, "kit/icons/attack", count="kill")
add("hunt", "kills_100", "A Name among Wolves", "Defeat 100 monsters", 150, "kit/icons/attack", 100, count="kill")
add("hunt", "kills_1000", "They Have Heard of You", "Defeat 1,000 monsters", 750, "kit/icons/attack", 1000, count="kill")
add("hunt", "kills_3000", "Quiet Roads", "Defeat 3,000 monsters", 2500, "kit/icons/attack", 3000, count="kill")
add("hunt", "kinds_greenfield", "Everything That Bites", "Defeat one of every kind of monster in Greenfield", 250, "wolf_pelt", len(KINDS["enemies"]), of=["kill:" + k for k in KINDS["enemies"]])
add("hunt", "kinds_kingdom", "Everything That Remembers", "Defeat one of every kind of monster in the kingdom", 2000, "kingdom/crest_valedorn", len(KINDS["kingdom"]), of=["kill:" + k for k in KINDS["kingdom"]])

for id, name, text, gold, icon in [
        ("goblin_lord", "The Camp Has No Lord", "Defeat the Goblin Lord", 150, "goblin_coin"), ("ancient_beast", "Older Than the Oaks", "Defeat the Ancient Forest Beast", 200, "ancient_beast_fang"),
        ("bandit_captain", "Mutiny", "Defeat the Bandit Captain", 750, "captains_red_gloves"), ("troll_chief", "The Mountain Is Quieter", "Defeat the Ironhide Troll Chief", 1000, "troll_treads"), ("swamp_wraith", "Rest Now", "Defeat the Swamp Wraith", 1250, "wraiths_red_hood"),
        ("flame_tyrant", "The Throne Is Cold", "Defeat the Flame Tyrant", 1500, "tyrants_mantle"), ("forgotten_king", "Remembered", "Defeat the Forgotten King", 2500, "the_first_crowns_shard")]:
    add("boss", "boss_" + id, name, text, gold, icon, count="kill:" + id)

home = [q for q in QUESTS if "land" not in QUESTS[q]]
add("quest", "quests_1", "Somebody Had to Do It", "Finish a quest", 10, "markers/quest_turn_in", quests=list(QUESTS))
add("quest", "quests_greenfield", "Ashbrook Will Miss You", "Finish every quest of Ashbrook and Greenfield", 750, "kit/markers/villager", len(home), quests=home)
add("quest", "letter", "Sealed in Red Wax", "Get a letter with a crown on it", 500, "royal_letter", quests=["q030_a_letter_with_a_crown"])
add("quest", "crown", "The Unwritten Crown", "Decide what becomes of the crown", 3000, "the_unwritten_crown", quests=["k09_the_unwritten_crown"])
add("quest", "quests_all", "Every Last One", "Finish all %d quests" % len(QUESTS), 3000, "markers/quest_turn_in", len(QUESTS), quests=list(QUESTS))

add("gear", "worn", "Dressed for It", "Wear something in all 8 places", 100, "kit/icons/defence", 8, fact="worn")
add("gear", "craft", "Made to Measure", "Have a piece of gear made", 100, "ashwood_grip", count="craft")
add("gear", "finished", "As Good as It Gets", "Wear a piece improved to +3", 250, "arcane_dust", fact="finished")
add("gear", "legend", "It Has a Name", "Own a legendary piece", 1000, "the_first_spell", of=["own:" + k for k, v in GEAR.items() if v["rarity"] == "legendary"])
add("gear", "all_legendary", "People Kneel", "Wear a legendary piece in all 8 places", 3000, "ring_of_the_last_queen", 8, fact="worn_legendary")

field = ["visit:" + a["name"] for a in FIELD["areas"]]
king = ["visit:" + a["name"] for a in KING["areas"]] + ["visit:" + l for l in KING["lands"]]
chests = ["chest:" + k for k in load("items/chests.json")["chests"]]
castle = ["castle", "upstairs", "throne", "war", "barracks", "chapel", "treasury", "dining", "gallery", "royal_bed", "library", "council", "cells"]
add("world", "greenfield", "Every Stone of Greenfield", "Visit all %d places in Greenfield" % len(field), 300, "kit/markers/goal", len(field), of=field)
add("world", "chests", "Nothing Stays Hidden", "Open all %d treasure chests of Greenfield" % len(chests), 400, "markers/chest", len(chests), of=chests)
add("world", "valedorn", "So Many Roofs", "Walk into the city of Valedorn", 300, "kingdom/crest_valedorn", count="visit:Valedorn")
add("world", "castle", "Who Let You In?", "See every room of the royal castle", 1000, "kit/markers/door", len(castle), of=["room:%s@kingdom" % r for r in castle])
add("world", "kingdom", "The Map Is Finished", "Visit all %d places in the kingdom" % len(king), 2500, "kit/markers/goal", len(king), of=king)
add("world", "renown", "They Name Children after You", "Be called \"Hero of Valedorn\"", 2500, "kingdom/rep_5_hero", 4, fact="renown")

for name, title, where, icon in (("flower", "Eight Ribbons", "in Ashbrook at the Flower Dance", "medicinal_herb"), ("harvest", "Long Live the Straw King", "in Ashbrook at the Harvest Feast", "kit/icons/gold"),
                                ("ball", "May I Have This Dance", "in Valedorn at the Blossom Ball", "swamp_flower"), ("crown", "Fire on the Square", "in Valedorn on Crown Night", "kit/icons/night"),
                                ("apple", "Hands Behind Your Back", "in Valedorn at the Apple Fair", "kit/icons/gold"), ("lantern", "A Light for the Long Snow", "in Valedorn on the Night of Lanterns", "kit/icons/night")):
    add("world", "fest_" + name, title, "Be on the square %s, while they dance" % where, 300, icon, count="fest:" + name)
add("world", "fest_all", "Once Around the Sun", "Be there for all six festivals", 1500, "kit/markers/goal", 6, of=["fest:" + f["id"] for f in load("festivals.json")["festivals"]])

add("guild", "member", "Written in the Book", "Join the Adventurers Guild", 400, "guild_badge", quests=["k02_a_name_in_the_guild_book"])
add("guild", "contracts", "Three before Breakfast", "Finish 30 guild contracts", 1500, "kingdom/guild_2_bronze", 30, count="contract")
add("guild", "gates_1", "Hold the Gate", "Defend a gate of Valedorn", 400, "kingdom/crest_fields", count="gate")
add("guild", "gates_20", "As Good as a Wall", "Defend the city's gates 20 times", 2000, "kingdom/crest_valedorn", 20, count="gate")
add("guild", "nobody", "Everybody Goes Home", "Defend a gate with all four guards standing", 1000, "kit/icons/hp", count="gate_all")

elixirs = [k for k, v in ITEMS.items() if v["type"] == "elixir"]
add("secret", "fall", "It Happens to Everyone", "Fall in battle, and get up again", 25, "phoenix_feather", count="fall")
add("secret", "above", "Bigger Than You", "Defeat a monster at least 4 levels above yours", 150, "kit/icons/hp", count="kill_above")
add("secret", "tax", "No Taxation", "Beat the tax collectors on the king's road", 500, "royal_seal", count="kill:tax_collectors")
add("secret", "goose", "One Feather in the Pillow", "Spend a night at the Gilded Goose", 300, "kit/icons/night", count="inn")
add("secret", "elixirs", "Do Not Mix", "Drink every kind of elixir", 1000, elixirs[0], len(elixirs), of=["use:" + k for k in elixirs])
add("secret", "purse", "Richer Than the Taxman", "Carry 50,000 gold at once", 1000, "kit/icons/gold", 50000, fact="gold")
add("secret", "gallery", "The Wall Has a Face", "Turn the painting around", 750, "queens_portrait", quests=["k04_the_long_gallery"])
add("secret", "cell", "Not Locked for Long", "Get out of the castle's cells", 1000, "prison_key", quests=["k05_the_cell_below"])
add("secret", "name", "The Unwritten Name", "Learn who you are", 1500, "kingdom/crest_valedorn", quests=["k06_the_unwritten_name"])

for what in ("id", "name"):
    assert len({a[what] for a in out}) == len(out), what
assert all(a["need"] <= len(a.get("of", a.get("quests", [0] * 10 ** 5))) for a in out)
json.dump({"_comment": "Written by tools/make_achievements.py.", "groups": [dict(zip(("id", "name", "icon"), g)) for g in GROUPS], "achievements": out}, open(os.path.join(HERE, "data/progression/achievements.json"), "w"), indent=1, ensure_ascii=False)
doc = ["# Achievements: %d" % len(out), "", "Written by `tools/make_achievements.py`. They stand in the character window (C), in the tab \"Achievements\". Each pays its gold once, by itself. No credits were used."]
for g in GROUPS:
    doc += ["", "## %s: %d" % (g[1], sum(a["group"] == g[0] for a in out)), ""] + (["Their names and what to do stay hidden until they are earned.", ""] if g[0] == "secret" else []) + ["| Name | What to do | Gold |", "|---|---|---|"] + ["| %s | %s | %s |" % (a["name"], a["text"], f"{a['gold']:,}") for a in out if a["group"] == g[0]]
open(os.path.join(HERE, "docs/ACHIEVEMENTS.md"), "w").write("\n".join(doc) + "\n")
print(len(out), {g[0]: sum(a["group"] == g[0] for a in out) for g in GROUPS}, sum(a["gold"] for a in out))
