"""Writes docs/SOUND_PLAN.md: the sounds and spoken lines of Valedorn, with their
price in VARCO credits (a sound 50 with up to 5 versions, speech 5 for every 50 letters).

    python3 tools/sound_plan.py
"""
import math
import os

CALLS = [
    ("Bandits and fallen knights", "Bandits, archer, captain, toll master, ashen bandit, corrupted knight, champion, executioner", ["rough war shouts of a man"]),
    ("Orcs", "Orc fighter, orc shaman, Ironridge captain", ["deep orc war cries"]),
    ("Trolls", "Mountain troll, troll chief, abyssal beast", ["huge troll bellow"]),
    ("The undead", "Skeleton warrior, undead knight, infernal knight", ["hollow growl with rattling bones"]),
    ("Demons", "Flame demon, Flame Tyrant", ["burning demon snarl"]),
    ("Spirits", "Swamp wraith, shadow assassin, Forgotten King", ["cold ghostly wail and whisper"]),
    ("Crow and scarecrow", "Cursed crow, cursed scarecrow", ["harsh crow caws and dry straw rustling"]),
    ("Crawlers", "Rock beetle, swamp leech", ["clicking beetle and wet slither"]),
    ("Living stone", "Lava golem, ancient guardian, cursed guardian", ["grinding stone giant waking"]),
]
ROARS = [("Swamp Wraith", "her scream when she rises"), ("Forgotten King", "the voice of an old throne room")]
BLOWS = [("Fire breath", "Fire wolf, demon, Flame Tyrant"), ("Stone slam", "Golem, trolls, guardians"), ("Poison spit", "Leech, wraith, shaman"), ("Heavy axe and iron", "Brute, orcs, executioner"),
         ("Dark magic", "Shaman, assassin, corrupted knight"), ("Lava bursting from the ground", "Lava golem, Flame Tyrant")]
SKILLS_1 = [("Lightning crack", "Chain Lightning"), ("Ice forming and breaking", "Frozen Ring"), ("Crystal star hitting the ground", "Starfall, Astral Sage"), ("Huge star blast", "the last star of Starfall"),
            ("Humming beam", "Arcane Beam"), ("Draining life", "Life Drain"), ("Bones cracking", "Bone Spear, Corpse Explosion, the bone giant"), ("Ghostly whisper", "Wraith Form, Curse of Decay, Soul Sovereign, the liches")]
# Left out to stay below MOST, and what is heard in their place.
WITHOUT = [("Cries of pain of men, orcs, trolls, the undead and demons", "other versions of the same voice, pitched higher or cut short"), ("Roars of the Troll Chief and the Flame Tyrant", "the troll and demon voices, slower and deeper"),
           ("A second layer for seven skills", "made later for 350 credits, and in the game: Starfall, Frozen Ring, Wall of Fire, Arcane Surge, Curse of Decay, Corpse Explosion, Army of the Dead")]
MOST = 1600
VOICES = [
    ("King Edric", "Henry, firm and calm", ["Stand easy. I am only out for a walk.", "So. You are the one Ashbrook sent me.", "A crown is heavy. Nobody tells you how it hums at night.", "Good day to you. How is the family?",
                                            "Bring me the truth, even if it is ugly.", "Go well, child of Ashbrook. The gates are open to you."]),
    ("The king's own guards", "Jack, rough; Diana, firm", ["Make way for the king!", "Not a step closer.", "Eyes open. The king is walking.", "You may speak to him. Slowly."]),
    ("Gate guards", "Frank and Mark; Diana for the women", ["Halt! State your business.", "Move along. Keep the road clear.", "The gates close at six. Do not be late.", "Closing the gates!", "Open the gates!", "Monsters at the gate! To arms!",
                                                            "Quiet night. I do not trust it.", "Welcome to Valedorn. Behave."]),
    ("Captain Strand", "Diana, firm and rough", ["You there. You hold that staff like you mean it.", "My guards need rest. You will do.", "Well fought. Do not let it go to your head."]),
    ("Lord Vane", "Adam, smooth and soft", ["Ah. The village talent. How charming.", "The king is tired. Do be brief."]),
    ("Halvard, the master smith", "Victor, husky and rough", ["Do not lean on that. Or that. Just do not lean.", "Good steel is honest. People are not.", "Bring me ore and I will bring you a legend."]),
    ("Isidor, potions", "Paul, clear and calm", ["Do not touch the green one.", "Drink it fast. Do not smell it."]),
    ("Serafin, robes", "Tom, warm", ["Oh, those sleeves. Come in, quickly.", "Turn around. Yes. It loves you."]),
    ("Cosima, jewels", "Helen, warm and soft", ["Look closely. It is looking back.", "Every stone has a story. This one lies."]),
    ("Ottomar, spellbooks", "David, firm and calm", ["Hush. The books are sleeping.", "That one bites. Take the blue one."]),
    ("The tavern", "Grace, warm", ["Sit down, you look frozen!", "Soup is hot, beds are nearly clean."]),
    ("Market sellers", "Amy, Leo, Jake and Ruby", ["Fresh bread! Rolls, still warm!", "Fish! Fresh fish! It winked at me!", "Sausages! Finest cuts in the city!", "Flowers! Roses and lilies!", "Dragons, knights and ducks!"]),
    ("People in the street", "eight different voices", ["Good day to you.", "Hello, hello!", "Good evening.", "Look, that is the one from Ashbrook!", "Did you see the king? He waved at me!", "Careful in the dark.", "Lovely weather. For Valedorn.", "Long live the king!"]),
]
SOUND, LETTERS, SPEECH = 50, 50, 5


def main():
    out, parts = [], []

    def section(title, rows, head, cost):
        parts.append((title, cost))
        out.append("\n## %s: %d credits\n\n%s\n|%s\n" % (title, cost, head, "---|" * (head.count("|") - 1)))
        out.extend(rows)
    n = sum(len(c[2]) for c in CALLS)
    section("Monster voices", ["| %s | %s | %s | %d |\n" % (a, b, "; ".join(c), len(c) * SOUND) for a, b, c in CALLS], "| Voice | Who | Sounds (up to 5 versions each) | Credits |", n * SOUND)
    section("Boss roars", ["| %s | %s | %d |\n" % (a, b, SOUND) for a, b in ROARS], "| Boss | Sound | Credits |", len(ROARS) * SOUND)
    section("Monster attacks", ["| %s | %s | %d |\n" % (a, b, SOUND) for a, b in BLOWS], "| Sound | Used by | Credits |", len(BLOWS) * SOUND)
    section("Your skills", ["| %s | %s | %d |\n" % (a, b, SOUND) for a, b in SKILLS_1], "| Sound | Used by | Credits |", len(SKILLS_1) * SOUND)
    rows, total, count = [], 0, 0
    for who, voice, lines in VOICES:
        for i, line in enumerate(lines):
            cost = math.ceil(len(line) / LETTERS) * SPEECH
            total, count = total + cost, count + 1
            rows.append("| %s | %s | %s | %d |\n" % (who if i == 0 else "", voice if i == 0 else "", line, cost))
    section("Spoken lines: king, guards, citizens (%d lines)" % count, rows, "| Who | Voice | Line | Credits |", total)
    whole = sum(c for _t, c in parts)
    top = ["# The sounds and voices of Valedorn\n\nWritten by `tools/sound_plan.py`. All of it has been made, for 1,505 credits, with no retakes. The clips are cut by `tools/process_valedorn.py`; the lines stand in `data/npcs/kingdom_spoken.json`. VARCO's prices: a sound costs 50 credits and comes in up to 5 versions to pick from; speech costs 5 credits for every 50 letters.\n\n| Part | Credits |\n|---|---|\n"]
    top += ["| %s | %d |\n" % p for p in parts]
    assert whole <= MOST
    top.append("| **Everything** | **%d** |\n| Kept for retakes, not used | %d |\n| **Never more than** | **%d** |\n" % (whole, MOST - whole, MOST))
    out.append("\n## Left out to save credits\n\n| Left out | Heard instead |\n|---|---|\n")
    out.extend("| %s | %s |\n" % w for w in WITHOUT)
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs", "SOUND_PLAN.md"), "w") as f:
        f.write("".join(top + out))
    print(parts, whole)


if __name__ == "__main__":
    main()
