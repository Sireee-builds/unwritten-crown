"""What the guild's eight adventurers say, how they fight, and what their voices cost.

    python3 tools/guild_words.py

Writes data/npcs/guild.json and docs/GUILD_WORDS.md.
"""
import json, math, os

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WALK, START, SKILLS, HURT, HELP, WON = "walk", "start", "skills", "hurt", "kneel", "won"
PEOPLE = {
    "garrick": dict(name="Garrick", voice="Victor", sounds="rough and deep", ultimate=("Crownbreaker", "He lifts his sword, a huge sword of light falls from the sky with it and shakes the ground"),
        walk=["I've broken three swords. This one broke me.", "Keep up. The road won't wait.", "My knees say rain. My knees are never wrong.",
              "Once I guarded a king. I like monsters better.", "You hold yourself well. Eat more.", "Quiet out here. I don't trust quiet."],
        start=["Behind me! I'll take the first one.", "Come on, then. Who wants to be first?"],
        skills={"cleave": "Give me room!", "war_cry": "Stand and fight! All of you!", "ground_breaker": "Down you go!"}, shout="For every crown that fell!",
        hurt="Just a scratch. A deep one.", kneel="Go on... I'll catch up.", won=["Done. Clean your blades.", "Not bad. Not bad at all."]),
    "nyra": dict(name="Nyra", voice="Clara", sounds="clear, cool and quick", ultimate=("Thousand Cuts", "She vanishes, and violet cuts strike one monster from every side at once"),
        walk=["You're loud. Even your boots are loud.", "I counted the exits. I always do.", "If you hear me, I wanted you to.",
              "People lock the door and leave the window open.", "Garrick snores. The whole forest knows.", "I don't steal any more. Mostly."],
        start=["They haven't seen me. Good.", "I'll take the one at the back."],
        skills={"shadow_step": "Look behind you.", "poisoned_blades": "This will sting. For a while.", "smoke": "Now you see us."}, shout="Too slow. Far too slow.",
        hurt="Lucky hit. Your last one.", kneel="Tell nobody you saw this.", won=["They never looked up.", "Check their pockets. What? I'm only asking."]),
    "liora": dict(name="Liora", voice="Emma", sounds="soft and warm", ultimate=("Dawnlight", "The sun rises over the whole party: all wounds close and the fallen stand up"),
        walk=["Drink some water. Yes, you.", "The light is lovely this morning, isn't it?", "I know a herb for that. I know a herb for most things.",
              "Every scar has a story. I prefer the short ones.", "Listen. Even the wind is resting.", "My staff was my mother's. It still scolds me."],
        start=["Stay where I can see you.", "Careful, everyone. Please."],
        skills={"mend": "Hold still. There.", "circle_of_light": "Into the light, quickly!", "second_breath": "Not today. Up you get."}, shout="Let the morning come!",
        hurt="Oh! I'm all right.", kneel="I only need... a moment.", won=["Is anybody hurt? Be honest.", "Rest now. We earned it."]),
    "kestrel": dict(name="Kestrel", voice="Ryan", sounds="young, dry and relaxed", ultimate=("The Great Hunt", "A giant falcon of green light dives out of the sky across the whole field"),
        walk=["Tracks. Two hours old. Heavy fellow.", "I never miss. I sometimes aim badly.", "See that bird? It has seen us too.",
              "Cities smell of too many people.", "Walk on the grass. It keeps secrets.", "One day I'll name all my arrows."],
        start=["I see them. More than I'd like.", "First arrow is mine."],
        skills={"split_arrow": "Three for the price of one.", "pinning_shot": "You stay right there.", "arrow_rain": "Heads down! It's going to rain."}, shout="Fly, old friend. Hunt!",
        hurt="Too close. Much too close.", kneel="Mind my bow, would you?", won=["Help me find my arrows.", "Easy. Don't tell Garrick I said so."]),
    "torren": dict(name="Torren", voice="David", sounds="calm, firm and a little lower than recorded", ultimate=("Lion's Bastion", "A golden dome with the lion on it stands over the party: for five seconds nothing gets through"),
        walk=["A shield is a promise. I keep mine.", "Take your time. We'll all get there.", "I had a small farm once. I miss the goats.",
              "Stand straight. It scares half of them.", "Halla is late again. Good. She is safe, then.", "The wall holds because every stone does."],
        start=["Get behind the shield.", "Steady. Let them come to us."],
        skills={"shield_wall": "They will not pass!", "challenge": "Here! Fight me!", "shield_bash": "Move!"}, shout="Lion, stand with us!",
        hurt="Still standing.", kneel="Hold the line... without me.", won=["Everyone here? Good. Then we won.", "Well fought. Now count the bandages."]),
    "halla": dict(name="Halla", voice="Zoe", sounds="bright and full of energy", ultimate=("Sun Spear", "She throws her spear into the sky, and it comes down as a beam of the sun"),
        walk=["Race you to that tree!", "I dance before breakfast. You should try it.", "My grandmother fought better than this. In sandals.",
              "Corvin smiled today. I have witnesses.", "Too much road, too little trouble!", "This sash? I won it. Twice."],
        start=["Finally! I was getting bored!", "Mind your heads!"],
        skills={"whirl": "Round and round!", "leap": "Look up!", "flurry": "One, two, three, four, five!"}, shout="Catch the sun!",
        hurt="Ow! Rude!", kneel="Don't you dare win without me.", won=["Again! Can we go again?", "Did you see that? Tell me you saw that!"]),
    "corvin": dict(name="Corvin", voice="Eric", sounds="clear, serious and quiet", ultimate=("Eye of the Storm", "The sky goes dark, and a ring of lightning strikes everything around him"),
        walk=["A storm is coming. No, I'm not doing it.", "I prefer books. Books don't bite. Most of them.", "Please don't touch the wand.",
              "Halla talks. I have learned to nod.", "Count the seconds after the flash. Always.", "The sky remembers more than we do."],
        start=["Stand back. Further than that.", "Do not touch anything made of iron."],
        skills={"chain_spark": "From one to the next.", "storm_cloud": "Stay there. Precisely there.", "gust": "Out of my sight."}, shout="Now you will hear the sky!",
        hurt="That was my good coat.", kneel="How... inconvenient.", won=["As I calculated. Roughly.", "The air is clean again."]),
    "edda": dict(name="Edda", voice="Lily", sounds="cheerful and bright", ultimate=("The Big One", "She rolls out a barrel that was never meant to be lit. Everybody runs, and the sky turns every colour"),
        walk=["Don't shake my bag. Really. Don't.", "This one is soup. Or that one is.", "My eyebrows grew back! Look!",
              "Every good recipe starts with a mistake.", "Do you smell burning? Good, so do I.", "Torren carries my crates. He's a treasure."],
        start=["Oh good, I have something new to test!", "Goggles on, everyone!"],
        skills={"fire_bottle": "Hot, hot, hot!", "frost_bottle": "Cool down, dears!", "brave_brew": "Drink up! It's mostly safe!"}, shout="Everybody run! I mean it!",
        hurt="Not the bottles!", kneel="I'll just sit here... and mix.", won=["Write that down! What did I throw?", "And nobody lost an eyebrow!"]),
}
CRIES = 3  # two short cries for a blow and one of pain, spoken by the same voice

# what they weigh before they act: the first rule that fits is taken, and only one skill at a time
RULES = {
    "garrick": [("war_cry", "when a real fight begins (three or more monsters, or a strong one), once, before the others strike"), ("ground_breaker", "to stop a monster that is just about to hit a friend"), ("cleave", "only when at least two monsters stand close to him")],
    "nyra": [("smoke", "when a friend is badly hurt or three monsters are on one person"), ("shadow_step", "to reach an archer or a caster at the back"), ("poisoned_blades", "on a monster with much health left, never on one that is nearly beaten")],
    "liora": [("second_breath", "as soon as a friend is down and no monster stands next to them"), ("circle_of_light", "when two or more friends are below 60% health"), ("mend", "for the one who is hurt most, below 65%")],
    "kestrel": [("pinning_shot", "on a monster that runs at Liora, Corvin or Edda, or that wants to flee"), ("arrow_rain", "when three or more monsters stand together"), ("split_arrow", "when two or more stand in front of him")],
    "torren": [("challenge", "when a monster goes for somebody weaker than him"), ("shield_wall", "when a heavy blow is coming (the red ring on the ground)"), ("shield_bash", "to break off what a monster is preparing")],
    "halla": [("leap", "to begin a fight, or to get to a friend who needs her"), ("whirl", "when two or more monsters surround her"), ("flurry", "on a single monster that is pinned, frozen or stunned")],
    "corvin": [("gust", "when a monster gets too close to him"), ("storm_cloud", "on a place where monsters are held: frozen, pinned or challenged by Torren"), ("chain_spark", "when two or more stand near each other")],
    "edda": [("frost_bottle", "on the fastest monster, or on a group that is still running up"), ("fire_bottle", "on a group that stands still"), ("brave_brew", "at the beginning of a hard fight, not for two wolves")],
}
ULTIMATE = {
    "garrick": "four or more monsters around him, or a boss below half its health", "nyra": "one strong monster with more than half its health", "liora": "two friends down, or the whole party below 40%",
    "kestrel": "five or more monsters in the field", "torren": "a boss prepares its heaviest blow, or two friends are below 30%", "halla": "a strong monster that is held in place",
    "corvin": "four or more monsters near each other", "edda": "five or more monsters, and no friend stands in the way",
}


def price(words):
    return 5 * math.ceil(len(words) / 50)


def takes(lines):
    """Several lines spoken in one go and cut apart afterwards: only the letters count then."""
    return price(" ... ".join(lines))


book = {"_comment": "Written by tools/guild_words.py.", "people": {}}
doc, sums, longest = [], {"walk": 0, "battle": 0, "cries": 0}, 0
count = {"walk": 0, "battle": 0}
single = 0
for k, p in PEOPLE.items():
    battle = [("a fight begins", w) for w in p["start"]] + [(s.replace("_", " ").title(), w) for s, w in p["skills"].items()] + [("ultimate, " + p["ultimate"][0], p["shout"]), ("hurt", p["hurt"]), ("beaten, on one knee", p["kneel"])] + [("won", w) for w in p["won"]]
    sums["walk"] += takes(p["walk"])
    sums["battle"] += takes([w for _, w in battle])
    sums["cries"] += 5
    single += sum(map(price, p["walk"])) + sum(price(w) for _, w in battle) + CRIES * 5
    count["walk"] += len(p["walk"])
    count["battle"] += len(battle)
    book["people"][k] = {"name": p["name"], "voice": p["voice"], "ultimate": {"name": p["ultimate"][0], "text": p["ultimate"][1], "when": ULTIMATE[k]},
                         "rules": [list(r) for r in RULES[k]], **{x: p[x] for x in ("walk", "start", "skills", "shout", "hurt", "kneel", "won")}}
    doc += ["", "## %s" % p["name"], "", "Voice: **%s**, %s." % (p["voice"], p["sounds"]), "", "**Ultimate: %s.** %s." % p["ultimate"], "",
            "| When | What is said |", "|---|---|"]
    doc += ["| walking or standing | %s |" % w for w in p["walk"]] + ["| %s | %s |" % l for l in battle]
    doc += ["", "How %s fights, the first that fits:" % p["name"], ""] + ["%d. **%s** %s." % (i + 1, s.replace("_", " ").title(), w) for i, (s, w) in enumerate(RULES[k])]
    doc += ["%d. **%s** (ultimate): %s." % (4, p["ultimate"][0], ULTIMATE[k]), "5. Otherwise the normal attack."]
assert len({p["voice"] for p in PEOPLE.values()}) == 8
json.dump(book, open(os.path.join(HERE, "data/npcs/guild.json"), "w"), indent=1, ensure_ascii=False)

SOUNDS = [("Daggers: quick cuts", "Nyra, and her ultimate Thousand Cuts"), ("A blow on a great shield", "Torren"), ("A bottle breaks and bursts", "Edda, fire and frost")]
GREAT = [("A warm choir as the sun rises", "Liora, Dawnlight"), ("A giant falcon cries and dives", "Kestrel, The Great Hunt"), ("A golden dome closes with a lion's roar", "Torren, Lion's Bastion"),
         ("A barrel hisses, a huge bang, then crackling colours", "Edda, The Big One")]
HAVE = [("Garrick", "heavy axe, stone slam; Crownbreaker: the huge star blast"), ("Nyra", "dark magic for Shadow Step and Smoke"), ("Liora", "the healing sound"), ("Kestrel", "the bow"),
        ("Halla", "the four sword swings; Sun Spear: the humming beam and the star blast"), ("Corvin", "the lightning crack; Eye of the Storm: the same, many times"), ("Edda", "fire and ice")]
people = sum(sums.values())
total = people + 50 * len(SOUNDS + GREAT)
head = ["# The guild's adventurers: words, voices and how they fight", "", "Written by `tools/guild_words.py`. A proposal: nothing here is recorded yet.", "",
        "## What it costs at VARCO", "", "Speech costs 5 credits for every 50 letters, a short line as much as a long one. So each person speaks their lines in one take, which is cut apart afterwards; line by line it would be %d. A sound costs 50 credits and comes in up to 5 versions." % single, "",
        "| Part | How much | Credits |", "|---|---|---|",
        "| 1. Words in battle | %d lines | %d |" % (count["battle"], sums["battle"]), "| 2. Cries in battle, by the same voices | %d, two for blows and one of pain for each | %d |" % (8 * CRIES, sums["cries"]),
        "| 3. Words while walking or standing | %d lines | %d |" % (count["walk"], sums["walk"]), "| 4. Sounds of weapons and skills | %d sounds | %d |" % (len(SOUNDS), 50 * len(SOUNDS)),
        "| 5. Sounds of the ultimates | %d sounds | %d |" % (len(GREAT), 50 * len(GREAT)), "| **All of it** | | **%d** |" % total, "",
        "| New sound for parts 4 and 5 | Who uses it |", "|---|---|"] + ["| %s | %s |" % s for s in SOUNDS + GREAT] + ["", "Taken from the game as it is, for nothing:", "", "| Who | Sounds |", "|---|---|"] + ["| %s | %s |" % s for s in HAVE] + ["",
        "## How they fight, all of them", "",
        "- **One skill at a time.** After a skill they fight on with the normal attack for a while (3 to 5 seconds), and each skill has its own time to rest.",
        "- **Only when it is worth it.** Two weak wolves get plain blows. Skills are for groups, strong monsters and friends in need.",
        "- **They share the work.** When one of them has decided to do something, nobody else does the same: never two heals for one wound, never two ultimates together.",
        "- **They work together.** Torren draws the monsters, then Garrick's Cleave falls. Edda freezes, then Halla's Flurry. Kestrel pins, then Nyra's poison.",
        "- **They keep their places.** Torren, Garrick and Halla in front, Nyra at the monster's back, Kestrel, Corvin, Liora and Edda at a distance. Whoever is badly hurt steps back.",
        "- **The ultimate** needs a long rest (90 seconds) and the right moment. It is announced with a shout.",
        "- **They do not all talk at once.** One line at a time, not the same one twice in a row, and never over a story scene."]
open(os.path.join(HERE, "docs/GUILD_WORDS.md"), "w").write("\n".join(head + doc) + "\n")
print("line by line", single, count, sums, "people", people, "total", total, "longest", max(len(w) for p in PEOPLE.values() for w in p["walk"]))
