"""Writes data/loading.json: what the screens before the world load ("menu"; the
first web download holds these) and what the world loads on top of that when it
opens ("world"; the loading screen goes through it with a moving bar).
Run it again after adding art or scripts:

    python3 tools/loading_lists.py <godot>
"""
import json, os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = "res://scenes/maps/greenfield/greenfield.tscn"


def trace(godot, *args):
    with tempfile.TemporaryDirectory() as home:
        out = subprocess.run([godot, "--headless", "--verbose", "--path", ROOT, *args], capture_output=True, text=True,
                             env={**os.environ, "XDG_DATA_HOME": home}, timeout=50).stdout
    return [p for p in dict.fromkeys(re.findall(r"Loading resource: (res://\S+)", out)) if not p.startswith(("res://tests/", "res://.godot/"))]


def scripts():
    """The world's scripts, those that need the fewest others first, so that
    no single one brings all the rest with it."""
    text = {}
    for top in ("scripts", "scenes/maps"):
        for folder, _, names in os.walk(os.path.join(ROOT, top)):
            for n in names:
                if n.endswith(".gd"):
                    path = os.path.join(folder, n)
                    text["res://" + os.path.relpath(path, ROOT)] = open(path).read()
    named = {m.group(1): p for p, t in text.items() if (m := re.search(r"^class_name (\w+)", t, re.M))}
    needs = {p: {named[w] for w in set(re.findall(r"\b[A-Z]\w+", t)) if w in named} - {p} for p, t in text.items()}

    def reach(p):
        seen, todo = set(), [p]
        while todo:
            for q in needs[todo.pop()] - seen:
                seen.add(q)
                todo.append(q)
        return len(seen)
    return sorted(text, key=lambda p: (reach(p), len(text[p])))


def main(godot):
    menu = trace(godot, "res://tests/menu_tour.tscn")
    world = trace(godot, "res://tests/menu_tour.tscn", "--", "--world")
    assert len(menu) > 100 and len(world) > 300, (len(menu), len(world))
    world = [p for p in world if p not in menu and p != WORLD and "/hero/" not in p]
    world = scripts() + [p for p in world if not p.endswith(".gd")]
    with open(os.path.join(ROOT, "data", "loading.json"), "w") as f:
        json.dump({"menu": sorted(menu), "world": world}, f, indent=0)
    print(len(menu), "before the world,", len(world), "for it")


main(sys.argv[1])
