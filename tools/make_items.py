"""Writes data/items/items.json (the item database) and docs/CODEX_ASSETS_PROMPT.md,
so the game and the art request always use the same ids."""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
items = {}


def add(id, name, type, price, description, art, **extra):
    items[id] = dict(name=name, type=type, price=price, description=description, **extra)
    items[id]["_art"] = art


def gear(id, name, slot, price, art, description, stats, look, level=1, rarity="common", cls=None):
    extra = dict(slot=slot, stats=stats, look=look, level=level, rarity=rarity)
    if cls:
        extra["class"] = cls
    add(id, name, "gear", price, description, art, **extra)


add("bread", "Bread", "food", 4, "A heel of yesterday's loaf. Restores 15 HP.", "a small round loaf of rustic bread", heal=15)
add("minor_health_potion", "Minor Health Potion", "potion", 20, "A bitter red draught. Restores 40 HP.", "a small round flask of red liquid with a cork", heal=40)
add("health_potion", "Health Potion", "potion", 55, "A thick red draught. Restores 110 HP.", "a larger ornate flask of deep red liquid", heal=110)
add("mana_potion", "Mana Potion", "potion", 30, "Cool and faintly sweet. Restores 35 MP.", "a slim flask of glowing blue liquid", mana=35)

for id, name, price, desc, art in (
    ("wood", "Wood", 3, "Sound timber from the forest.", "two cut logs tied with cord"),
    ("medicinal_herb", "Medicinal Herb", 5, "Bitter leaves that close small wounds.", "a bundle of green healing leaves"),
    ("copper_ore", "Copper Ore", 8, "Soft ore, the start of any smith's work.", "a rough rock veined with orange copper"),
    ("iron_ore", "Iron Ore", 14, "Heavy dark ore.", "a rough dark rock with silver-grey iron flecks"),
    ("slime_gel", "Slime Gel", 3, "It still wobbles.", "a blob of translucent green gel"),
    ("boar_hide", "Boar Hide", 9, "Thick, coarse and useful.", "a folded brown bristly animal hide"),
    ("wolf_pelt", "Wolf Pelt", 14, "A grey forest pelt.", "a folded grey wolf fur pelt"),
    ("goblin_coin", "Goblin Coin", 8, "Badly stamped, still metal.", "a crooked dull gold coin with a crude fang stamp"),
    ("iron_scrap", "Iron Scrap", 12, "Broken blades and buckles.", "a pile of rusty iron fragments and a buckle"),
    ("guardian_fragment", "Guardian Fragment", 40, "Living wood that hums faintly.", "a shard of ancient bark with a glowing green rune"),
    ("ancient_beast_fang", "Ancient Beast Fang", 200, "Proof that the old beast is gone.", "a huge curved ivory fang bound with a dark leather cord"),
):
    add(id, name, "material", price, desc, art)

add("ashwood_grip", "Ashwood Grip", "key", 0, "A well-made weapon grip, a reward from a grateful neighbour.", "a polished ash wood weapon grip wrapped in leather")

WEAPONS = {
    "warrior": [("iron_sword", "Iron Sword", "a plain iron longsword"), ("steel_sword", "Steel Sword", "a polished steel longsword with a leather grip"), ("knight_blade", "Knight's Blade", "a fine silver sword with a gold crossguard and a red gem")],
    "archer": [("ash_bow", "Ash Bow", "a simple wooden short bow"), ("hunter_bow", "Hunter's Bow", "a sturdy recurve bow with leather wrapping"), ("warden_bow", "Warden Bow", "an elegant dark longbow with gold tips")],
    "mage": [("oak_staff", "Oak Staff", "a gnarled wooden staff with a small blue crystal"), ("rune_staff", "Rune Staff", "a carved staff with a glowing violet crystal"), ("star_staff", "Star Staff", "a silver staff holding a bright white-blue orb")],
    "assassin": [("iron_daggers", "Iron Daggers", "a crossed pair of plain iron daggers"), ("shadow_daggers", "Shadow Daggers", "a crossed pair of black curved daggers"), ("night_fangs", "Night Fangs", "a crossed pair of violet-edged daggers with gold guards")],
    "paladin": [("iron_mace", "Iron Mace", "a flanged iron mace"), ("temple_hammer", "Temple Hammer", "a silver war hammer with a sun symbol"), ("dawn_hammer", "Dawn Hammer", "a golden war hammer radiating soft light")],
}
for cls, tiers in WEAPONS.items():
    stat = "magic_attack" if cls == "mage" else "attack"
    for i, (id, name, art) in enumerate(tiers):
        gear(id, name, "weapon", [30, 120, 340][i], art, "A weapon for the %s." % cls,
             {stat: [2, 6, 12][i]}, ["iron", "steel", "gold"][i], level=[1, 4, 8][i],
             rarity=["common", "uncommon", "rare"][i], cls=cls)

gear("leather_cap", "Leather Cap", "helmet", 25, "a simple brown leather cap", "Better than hair.", {"defense": 1, "hp": 5}, "leather")
gear("iron_helm", "Iron Helm", "helmet", 110, "an iron helmet with a nose guard", "Rings like a bell when struck.", {"defense": 3, "hp": 12}, "iron", 4, "uncommon")
gear("guardian_helm", "Guardian Helm", "helmet", 300, "a helmet of dark bark and bronze with small antlers", "Grown as much as forged.", {"defense": 5, "hp": 25, "magic_defense": 2}, "guardian", 8, "rare")
gear("padded_vest", "Padded Vest", "armor", 40, "a quilted tan padded vest", "Layers of stitched linen.", {"defense": 2, "hp": 10}, "leather")
gear("iron_mail", "Iron Mail", "armor", 180, "a shirt of iron chain mail", "Heavy, honest protection.", {"defense": 5, "hp": 25}, "iron", 4, "uncommon")
gear("guardian_armor", "Guardian Armor", "armor", 520, "a breastplate of living bark trimmed with bronze and a green rune", "Taken from the Ancient Forest Beast's den.", {"defense": 9, "hp": 60, "magic_defense": 4}, "guardian", 8, "epic")
gear("worn_boots", "Worn Boots", "boots", 18, "a pair of scuffed brown boots", "They know the road.", {"defense": 1}, "leather")
gear("hide_boots", "Hide Boots", "boots", 90, "a pair of thick boar-hide boots", "Light and tough.", {"defense": 2, "agility": 2}, "hide", 3, "uncommon")
gear("iron_greaves", "Iron Greaves", "boots", 220, "a pair of iron armoured boots", "Plant your feet.", {"defense": 4, "hp": 10}, "iron", 6, "uncommon")
gear("tusk_charm", "Tusk Charm", "accessory", 90, "a boar tusk on a red cord necklace", "For courage.", {"strength": 2, "hp": 10}, "", 2, "uncommon")
gear("beast_eye_ring", "Beast Eye Ring", "accessory", 400, "a bronze ring set with a glowing amber eye stone", "It seems to watch.", {"strength": 3, "agility": 3, "intelligence": 3, "vitality": 3}, "", 8, "epic")

art = {k: v.pop("_art") for k, v in items.items()}
with open(os.path.join(ROOT, "data", "items", "items.json"), "w") as f:
    json.dump({"_comment": "Generated by tools/make_items.py.", "items": items}, f, indent=1)
    f.write("\n")

icons = "\n".join("- `icons/%s.png`: %s" % (k, art[k]) for k in items)
prompt = """# Art request for "The Unwritten Crown"

You are helping make art for a 2D dark fantasy action RPG (Godot). Generate the images listed below with your image generation tool, save them with **exactly** these file names, then commit and push them. Do not change any game code.

## Repository and delivery

1. Clone or open https://github.com/Sireee-builds/unwritten-crown
2. Create a branch named `codex-assets`.
3. Save every image under `codex_assets/` with the paths below.
4. Commit and push the branch: `git push -u origin codex-assets`
5. When finished, list any image you could not make.

If you cannot generate images in this setup, stop and say so. Do not draw substitutes with code.

## Art style (all images)

- Hand-painted pixel art, dark fantasy, grounded medieval look. Consistent light from the upper left.
- Palette: obsidian #17191E, ashen grey #55565B, silver #AEB2B7, antique gold #C5A36A (use sparingly), ember red #8E3935, bone #E8E2D6, deep forest green #283D32.
- Original designs only. No text, letters, logos or watermarks in any image.

## Backgrounds (landscape, 1536x1024, opaque)

- `backgrounds/creation.png`: the background of the character selection screen. A great stone guild hall at dusk: tall arched windows, hanging banners without symbols, braziers with warm light, a mountain kingdom visible outside. Keep the middle and both sides calm and darker, because menus sit on top. No people.

## Portraits (square, 1024x1024, opaque, head and shoulders)

- `portraits/shopkeeper.png`: a friendly middle-aged village merchant with an apron, shelves of goods behind.
- `portraits/blacksmith.png`: a broad, soot-marked village blacksmith with a leather apron, forge glow behind.
- `portraits/ancient_forest_beast.png`: a colossal ancient beast of the forest, part bear and part stag, moss and roots on its back, glowing green eyes. Fierce, not gory.

## Class emblems (1024x1024, transparent background)

Round heraldic medallions in silver and antique gold, readable when small:
- `emblems/warrior.png` (sword and shield)
- `emblems/archer.png` (bow and arrow)
- `emblems/mage.png` (staff and arcane star)
- `emblems/assassin.png` (crossed daggers and a hood)
- `emblems/paladin.png` (hammer and sunburst)

## Interface frames (1024x1024, transparent background)

Square frames with identical borders on all four sides, plain corners ornaments that do not stick out past the edge, so they can be stretched by 9-slicing. Nothing drawn across the middle of an edge.
- `ui/panel.png`: a window frame, dark iron with thin gold inlay, the inside a flat very dark charcoal (not transparent).
- `ui/slot.png`: an empty inventory slot, recessed dark stone with a thin silver rim.
- `ui/card.png`: a class selection card frame, ornate but restrained, the inside flat dark charcoal.

## Item icons (1024x1024, transparent background)

One object per image, centred, filling about 80 percent of the square, no frame, no ground shadow, bold silhouette that still reads at 32x32 pixels:

""" + icons + "\n"
with open(os.path.join(ROOT, "docs", "CODEX_ASSETS_PROMPT.md"), "w") as f:
    f.write(prompt)
print(len(items), "items")
