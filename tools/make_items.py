"""Writes data/items/items.json, the item database, and docs/ITEMS.md, the list
for people. The icons are assets/ui/icons/item/<id>.png; what is on each one is
the "art" text here (python3 tools/make_items.py --art prints them as JSON).

Equipment comes in five tiers. Three sources, from weak to strong:
  smith   sold by Brannoc, above level 30 in Valedorn: plain, about 60% of the strength
  craft   made by Brannoc (above level 30 in Valedorn) from materials, or found: full strength and a trait
  boss    dropped by one named creature: a little stronger still
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
items = {}
SLOTS = {"book": "Spellbook", "hood": "Hood", "robe": "Robe", "gloves": "Gloves", "boots": "Boots", "ring": "Ring", "necklace": "Necklace", "bracelet": "Bracelet"}
KINGDOM_PRICE = 1.5  # everything costs more in Valedorn, where pieces above level 30 are sold and made
QUALITY = {"smith": 0.6, "craft": 1.0, "boss": 1.1}
WORTH = {"book": 1.5, "robe": 1.3, "ring": 1.0, "necklace": 1.0}  # others 0.9


def add(id, name, type, price, description, art, **extra):
    assert id not in items, id
    items[id] = dict(name=name, type=type, price=price, description=description, _art=art, **extra)


def strength(slot, level, q):
    """The plain numbers of a piece."""
    n = lambda base, step: max(1, int(round((base + step * level) * q)))
    return {
        "book": lambda: {"magic_attack": n(2, 1.1)},
        "hood": lambda: {"magic_defense": n(1, 0.35), "mp": n(3, 1.2)},
        "robe": lambda: {"defense": n(1, 0.35), "hp": n(8, 2.6)},
        "gloves": lambda: {"magic_attack": n(1, 0.3), "defense": n(0.5, 0.08)},
        "boots": lambda: {"defense": n(1, 0.2), "agility": n(0.5, 0.15)},
        "ring": lambda: {"magic_attack": n(1, 0.25), "intelligence": n(0.5, 0.12)},
        "necklace": lambda: {"hp": n(5, 1.6), "vitality": n(0.5, 0.08)},
        "bracelet": lambda: {"defense": n(1, 0.15), "mp": n(3, 1.0)},
    }[slot]()


def level80(level):
    """Kingdom pieces were first planned for levels 30 to 50; the kingdom goes to 80."""
    return level if level <= 30 else int(30 + 2.5 * (level - 30) + 0.5)


def gear(id, name, slot, level, rarity, source, description, art, trait="", mods=None, stats=None, path=None, boss=None, later=False, spread=True):
    level = level80(level) if spread else level
    base = strength(slot, level, QUALITY[source])
    for k, v in (stats or {}).items():
        base[k] = base.get(k, 0) + v
    price = (15 + 0.48 * level * level) * WORTH.get(slot, 0.9) * (1.0 if source == "smith" else 1.6)
    if level > 30:
        price *= KINGDOM_PRICE
    price = int(round(price / 5.0) * 5) if price > 40 else int(round(price))
    extra = dict(slot=slot, level=level, rarity=rarity, source=source, stats=base)
    if trait:
        extra["trait"] = trait
    if mods:
        extra["modifiers"] = mods
    if path:
        extra["path"] = path
    if boss:
        extra["boss"] = boss
    if level > 30 and not boss:
        extra["where"] = "valedorn"
    if later:
        extra["later"] = True  # the trait waits for a skill still to come
    if source == "craft" and rarity != "common":
        extra["recipe"] = recipe(slot, level, rarity, price)
    add(id, name, "gear", price, description, art, **extra)


def recipe(slot, level, rarity, price):
    soft = slot in ("hood", "robe", "gloves", "boots")
    m = {
        "uncommon": {"arcane_dust": 2, ("wolf_pelt" if soft else "silver_ore"): 3, "iron_scrap": 2},
        "rare": {"arcane_dust": 4, "silver_ore": 3, "moonstone": 2, ("boar_hide" if soft else "guardian_fragment"): 3},
        "epic": {"arcane_dust": 8, "silver_ore": 5, "moonstone": 4, "soul_ember": 1},
        "legendary": {"arcane_dust": 15, "moonstone": 8, "soul_ember": 3, "star_shard": 2},
    }[rarity]
    return {"gold": int(round(price * 0.5 / 5.0) * 5), "items": m}


# --- food, potions, materials ---------------------------------------------------
add("bread", "Bread", "food", 4, "A heel of yesterday's loaf.", "a small round loaf of rustic bread with a cut crust", over={"hp": 40, "seconds": 10})
add("apple", "Apple", "food", 3, "Red, crisp, and only a little bruised.", "a red apple with one green leaf", over={"hp": 30, "seconds": 10})
add("meat_pie", "Meat Pie", "food", 24, "Better not to ask which meat.", "a round golden crusted meat pie with a slice cut out", level=8, over={"hp": 120, "seconds": 15})
add("hunters_stew", "Hunter's Stew", "food", 60, "Thick enough to stand a spoon in.", "a wooden bowl of steaming brown stew with meat and carrots and a wooden spoon", level=16, over={"hp": 250, "seconds": 15})
add("honey_cake", "Honey Cake", "food", 55, "Sweet, sticky, good for the mind.", "a small golden cake dripping with honey on a small plate", level=16, over={"mp": 80, "seconds": 15})
add("minor_health_potion", "Minor Health Potion", "potion", 20, "A bitter red draught.", "a small round glass flask of red liquid with a cork", heal=40)
add("health_potion", "Health Potion", "potion", 55, "A thick red draught.", "a medium pear shaped glass flask of deep red liquid with a cork and a leather cord", heal=110)
add("greater_health_potion", "Greater Health Potion", "potion", 110, "Warm to the touch.", "", heal=220, level=12)
add("supreme_health_potion", "Supreme Health Potion", "potion", 240, "The healers' guild keeps the recipe under lock.", "a tall ornate crystal flask of glowing crimson liquid with golden wings on the neck and a gold stopper", heal=450, level=28)
add("mana_potion", "Mana Potion", "potion", 30, "Cool and faintly sweet.", "a slim glass flask of bright blue liquid with a cork", mana=35)
add("greater_mana_potion", "Greater Mana Potion", "potion", 75, "It tastes of cold mornings.", "a large round glass flask of bright blue liquid with a cork and silver wire", mana=80, level=12)
add("supreme_mana_potion", "Supreme Mana Potion", "potion", 170, "Starlight, bottled. So they say.", "a tall ornate crystal flask of glowing sapphire blue liquid with silver wings on the neck and a silver stopper", mana=170, level=28)
add("elixir_of_power", "Elixir of Power", "elixir", 90, "The heart beats like a drum.", "a small square glass bottle of orange fiery liquid with a flame shaped stopper", level=10, buff={"id": "power", "seconds": 180, "text": "+12% damage", "modifiers": {"damage_bonus": 0.12}})
add("stoneskin_elixir", "Stoneskin Elixir", "elixir", 90, "Gritty. Do not chew.", "a small squat stone bottle filled with grey shimmering liquid, stone stopper", level=10, buff={"id": "stoneskin", "seconds": 180, "text": "take 12% less damage", "modifiers": {"damage_reduction": 0.12}})
add("swift_elixir", "Swift Elixir", "elixir", 100, "Your feet arrive before you do.", "a small slim curved glass bottle of bright green liquid with a feather tied to the neck", level=15, buff={"id": "swift", "seconds": 180, "text": "move 12% faster", "modifiers": {"speed_bonus": 0.12}})
add("scholars_elixir", "Scholar's Elixir", "elixir", 120, "Every scratch becomes a lesson.", "a small glass bottle of golden yellow liquid with a tiny scroll tied to the neck", level=15, buff={"id": "scholar", "seconds": 180, "text": "+15% experience", "modifiers": {"exp_gain": 0.15}})
add("scroll_of_return", "Scroll of Return", "special", 40, "Read it aloud and think of your own door.", "a rolled parchment scroll with a blue wax seal showing a small house", level=5, use="return")
add("phoenix_feather", "Phoenix Feather", "special", 600, "Keep it in the bag. When you would fall, it burns instead of you.", "a single glowing orange and red phoenix feather with small flames", level=20, use="keep")
add("lucky_coin", "Lucky Coin", "special", 70, "Heads on both sides.", "a shiny gold coin with a four leaf clover on it", level=10, buff={"id": "luck", "seconds": 300, "text": "better finds", "modifiers": {"luck": 0.5}})
add("grand_health_potion", "Grand Health Potion", "potion", 620, "What the city's healers drink themselves.", "a large faceted crystal flask of glowing crimson liquid in a silver cage with a lion head stopper", level=50, where="valedorn", heal=800)
add("royal_health_potion", "Royal Health Potion", "potion", 1200, "It is poured for kings, and for people who hit them.", "a magnificent crown shaped crystal flask of radiant red liquid with gold bands and a ruby stopper", level=68, where="valedorn", heal=1200)
add("grand_mana_potion", "Grand Mana Potion", "potion", 440, "The owl on the stopper blinks. Do not mind it.", "a large faceted crystal flask of glowing blue liquid in a silver cage with an owl head stopper", level=50, where="valedorn", mana=300)
add("royal_mana_potion", "Royal Mana Potion", "potion", 860, "A whole clear night in one glass.", "a magnificent crown shaped crystal flask of radiant blue liquid with silver bands and a sapphire stopper", level=68, where="valedorn", mana=450)
add("elixir_of_wrath", "Elixir of Wrath", "elixir", 380, "Count to ten. Then do not.", "a black glass bottle of glowing dark orange liquid with a snarling dragon stopper", level=45, where="valedorn", buff={"id": "power", "seconds": 180, "text": "+18% damage", "modifiers": {"damage_bonus": 0.18}})
add("ironblood_elixir", "Ironblood Elixir", "elixir", 380, "It tastes of nails.", "a heavy iron bound bottle of dark metallic red liquid with rivets", level=45, where="valedorn", buff={"id": "stoneskin", "seconds": 180, "text": "take 18% less damage", "modifiers": {"damage_reduction": 0.18}})
add("quicksilver_elixir", "Quicksilver Elixir", "elixir", 450, "Do not spill it. It comes back.", "a thin spiral glass bottle of liquid silver with a small wing on each side", level=55, where="valedorn", buff={"id": "swift", "seconds": 180, "text": "attacks and skills 10% quicker", "modifiers": {"haste": 0.1}})
add("harvest_pie", "Harvest Pie", "food", 150, "The first of the harvest goes into it, every year.", "a golden round pie with a wheat ear pattern on the crust and one slice cut out", level=32, where="valedorn", over={"hp": 450, "seconds": 15})
add("fen_soup", "Fen Fish Soup", "food", 260, "Ask for the spoon first, and for the fish later.", "a dark clay bowl of green fish soup with herbs and steam", level=50, where="valedorn", over={"hp": 750, "seconds": 15})
add("ember_skewer", "Ember Skewer", "food", 320, "It is hot in both ways.", "a grilled meat and red pepper skewer with glowing charred edges", level=60, where="valedorn", over={"mp": 420, "seconds": 15})
add("royal_roast", "Royal Roast", "food", 520, "Left over from the king's table. There is always something left over.", "a glazed roast on a silver plate with grapes and herbs", level=70, where="valedorn", over={"hp": 1100, "mp": 300, "seconds": 20})
# at the tables of the festivals only ("feast": which ones). They give back a part of what the hero has.
for id, name, price, desc, over, feast in (
    ("elderflower_drink", "Elderflower Drink", 45, "Cold, sweet, and it smells like the first warm evening.", {"mp": 0.5}, ["flower", "ball"]),
    ("pumpkin_pie", "Pumpkin Pie", 60, "The biggest pumpkin of the year is in it. It did not fit through the door.", {"hp": 0.5}, ["harvest"]),
    ("apple_cider", "Hot Apple Cider", 45, "Careful, it is hot. Careful, it is also strong.", {"mp": 0.5}, ["harvest", "apple"]),
    ("rose_candy", "Candied Roses", 60, "One is not supposed to eat the whole bowl. Everybody does.", {"hp": 0.5}, ["ball"]),
    ("fire_sausage", "Fire Sausage", 60, "Held into the bonfire on a stick, until somebody shouts.", {"hp": 0.5}, ["crown"]),
    ("berry_punch", "Berry Punch", 45, "It turns the tongue blue until morning.", {"mp": 0.5}, ["crown"]),
    ("candied_apple", "Candied Apple", 60, "It sticks to teeth, gloves and beards.", {"hp": 0.5}, ["apple"]),
    ("gingerbread", "Gingerbread Knight", 60, "Everybody begins with the head.", {"hp": 0.5}, ["lantern"]),
    ("spiced_milk", "Spiced Milk", 45, "It warms the hands first, and then all the rest.", {"mp": 0.5}, ["lantern"])):
    add(id, name, "food", price, desc, "", over=dict(over, seconds=12, part=True), feast=feast)
items["honey_cake"]["feast"] = ["flower"]
for id, name, price, desc, art in (
    ("wood", "Wood", 3, "Sound timber from the forest.", "two short cut logs tied together with cord"),
    ("medicinal_herb", "Medicinal Herb", 5, "Bitter leaves that close small wounds.", "a bundle of fresh green healing leaves tied with string"),
    ("copper_ore", "Copper Ore", 8, "Soft ore, the start of any smith's work.", "a rough brown rock with bright orange copper veins"),
    ("iron_ore", "Iron Ore", 14, "Heavy dark ore.", "a rough dark grey rock with rusty iron flecks"),
    ("silver_ore", "Silver Ore", 26, "Bright veins in dull stone. Found beside iron.", "a rough grey rock with bright shining silver veins"),
    ("slime_gel", "Slime Gel", 3, "It still wobbles.", "a blob of translucent green slime"),
    ("boar_hide", "Boar Hide", 9, "Thick, coarse and useful.", "a folded brown bristly animal hide"),
    ("wolf_pelt", "Wolf Pelt", 14, "A grey forest pelt.", "a folded grey wolf fur pelt"),
    ("goblin_coin", "Goblin Coin", 8, "Badly stamped, still metal.", "a crooked dull bronze coin with a crude fang stamped on it"),
    ("iron_scrap", "Iron Scrap", 12, "Broken blades and buckles.", "a small pile of rusty broken blades and an iron buckle"),
    ("arcane_dust", "Arcane Dust", 15, "What is left when a good piece is taken apart.", "a small open leather pouch spilling glowing violet dust"),
    ("moonstone", "Moonstone", 45, "It holds a little of the night.", "a smooth pale blue white glowing moonstone gem"),
    ("guardian_fragment", "Guardian Fragment", 40, "Living wood that hums faintly.", "a jagged shard of old bark with a glowing green rune"),
    ("soul_ember", "Soul Ember", 180, "Only the great beasts leave one behind.", "a glowing red ember with a faint ghostly flame around it"),
    ("star_shard", "Star Shard", 400, "It fell over the kingdom, a long time ago.", "a sharp golden white crystal shard glowing like a star"),
    ("ancient_beast_fang", "Ancient Beast Fang", 200, "Proof that the old beast is gone.", "a huge curved ivory fang bound with a dark leather cord"),
):
    add(id, name, "material", price, desc, art)
# What the creatures of the kingdom drop, land by land, and what grows and lies there.
# Painted by Codex (codex-assets-batch6, icons/); "art" is only for those from PixelLab.
for id, name, price, desc in (
    # Royal Fields
    ("hound_fang", "Hound Fang", 30, "The collar says he was called Biscuit."),
    ("bandit_purse", "Bandit's Purse", 36, "Somebody else's money, twice over."),
    ("bent_arrowheads", "Bent Arrowheads", 32, "They hit something harder than they were."),
    ("hammer_head", "Cracked Hammer Head", 40, "It broke on the last door but one."),
    ("cursed_straw", "Cursed Straw", 38, "Put it down, and it is a little closer in the morning."),
    ("royal_seal", "Stolen Royal Seal", 220, "With this, anybody's toll was the king's toll."),
    ("captains_blade", "The Captain's Broken Blade", 260, "The wolf on it is still looking for the other half."),
    # Ironridge
    ("beetle_shell", "Crystal Beetle Shell", 46, "Smiths pay for it. Jewellers pay more."),
    ("thick_pelt", "Thick Winter Pelt", 48, "Two winters thick."),
    ("orc_tooth", "Orc Tusk", 52, "The ring means that he had won before."),
    ("shaman_charm", "Shaman's Charm", 58, "It hums when snow is coming."),
    ("troll_hide", "Troll Hide", 60, "Still growing moss. Still growing."),
    ("captains_emblem", "Ironridge Emblem", 300, "Only one orc in a hundred carries it, and he does not lend it."),
    ("chief_tusk", "The Chief's Tusk", 340, "Three men to carry it, and one to be sorry."),
    ("mythril_ore", "Mythril Ore", 85, "Lighter than it should be."),
    ("mountain_herb", "Mountain Herb", 24, "It flowers under the snow, out of spite."),
    # Shadowfen
    ("leech_extract", "Leech Extract", 62, "Healers want it. Nobody asks how one gets it."),
    ("dark_feather", "Dark Feather", 60, "It falls more slowly than other feathers."),
    ("bone_fragment", "Old Bones", 56, "They have been buried twice already."),
    ("rusted_armor", "Rusted Armour", 58, "Whoever wore it was very sure of himself."),
    ("shadow_essence", "Shadow Essence", 74, "Do not open it to see what is inside. It is dark inside."),
    ("ancient_seal", "Temple Seal", 380, "It kept something in. Or something out."),
    ("wraith_essence", "Wraith Essence", 400, "It burns, and the glass stays cold."),
    ("swamp_flower", "Swamp Flower", 34, "The only thing in the fen that smells nice."),
    # The Scorchlands
    ("ember_core", "Ember Core", 82, "Hold it with something you do not need."),
    ("flame_pelt", "Flame Pelt", 86, "Warm in winter. Too warm in summer."),
    ("ashen_mask", "Ashen Mask", 84, "Made for breathing where nobody should."),
    ("lava_stone", "Lava Stone", 80, "It has been cooling for a hundred years."),
    ("infernal_plate", "Infernal Plate", 95, "Hammered in a place without water."),
    ("demon_core", "Demon Heart", 460, "It did not stop. It only waits."),
    ("tyrant_core", "Core of the Tyrant", 520, "A crown that burned its king."),
    ("ash_root", "Ash Root", 42, "It drinks fire the way others drink rain."),
    ("flame_crystal", "Flame Crystal", 98, "There is a small noon inside."),
    # Forgotten Crownlands
    ("ancient_shard", "Ancient Shard", 104, "A piece of a wall that remembers the whole house."),
    ("corrupted_steel", "Corrupted Steel", 108, "The violet part is growing."),
    ("abyssal_hide", "Abyssal Hide", 112, "Nothing up here has scales on that side."),
    ("champions_relic", "Champion's Laurel", 480, "He won everything but the last one."),
    ("executioners_seal", "Executioner's Seal", 500, "Every notch on the edge had a name."),
    ("king_fragment", "Fragment of the First Crown", 640, "It is warm where a brow has touched it."),
    ("dark_crystal", "Dark Crystal", 120, "It takes a little light, and gives none back."),
):
    add(id, name, "material", price, desc, "")
add("antidote", "Antidote", "potion", 130, "No healer of the fen leaves home without it.", "", level=40, where="valedorn", heal=150)
add("royal_letter", "The King's Letter", "key", 0, "Fine paper, a red seal, and your name on it.", "")
add("prison_key", "Prison Key", "key", 0, "It has not been turned for almost twenty years.", "")
add("guild_badge", "Guild Badge", "key", 0, "It opens one door in the city, and that is enough.", "")
add("queens_portrait", "The Queen's Portrait", "key", 0, "She looks at you as if she had been waiting.", "")
add("ashwood_grip", "Ashwood Grip", "key", 0, "A well-made grip, a gift from a grateful neighbour.", "a polished pale wood tool handle wrapped in brown leather")

# --- what everyone starts with (common, level 1 to 6) ----------------------------
C = "common"
gear("worn_primer", "Worn Primer", "book", 1, C, "smith", "Half the pages are missing. The good half is left.", "")
gear("patched_robe", "Patched Robe", "robe", 1, C, "smith", "More patch than robe.", "a folded patched brown linen robe with a rope belt")
gear("worn_boots", "Worn Boots", "boots", 1, C, "smith", "They know the road.", "")
gear("linen_hood", "Linen Hood", "hood", 2, C, "smith", "Keeps the rain out. Mostly.", "a plain beige linen hood, empty, no person")
gear("wool_wraps", "Wool Wraps", "gloves", 3, C, "smith", "Warm hands cast better.", "a pair of grey wool fingerless gloves")
gear("tusk_charm", "Tusk Charm", "necklace", 4, C, "smith", "For courage.", "a necklace with a single white boar tusk on a red cord")
gear("copper_ring", "Copper Ring", "ring", 5, C, "smith", "It turns the finger green.", "")
gear("braided_cord", "Braided Cord", "bracelet", 6, C, "smith", "Somebody's sister made it.", "a braided red and brown cord bracelet with a wooden bead")

# --- Brannoc's own work: plain, bought with gold ----------------------------------
LINE = [
    (C, [("copper_primer", "Copper-Bound Primer", 5, "a brown leather spellbook with copper corners"), ("leather_cap", "Leather Cowl", 5, "a brown stitched leather hood, empty, no person"),
         ("padded_robe", "Padded Robe", 6, "a folded quilted tan robe with leather belt"), ("leather_gloves", "Leather Gloves", 7, "a pair of brown leather gloves"),
         ("hide_boots", "Hide Boots", 6, "a pair of boots made of thick bristly boar hide"), ("iron_ring", "Iron Ring", 8, "a plain dark iron finger ring"),
         ("bone_charm", "Bone Charm", 9, "a necklace with a small carved bone disc on a leather cord"), ("leather_cuff", "Leather Cuff", 9, "a wide brown leather bracelet with iron studs")], [""] * 8),
    (C, [("iron_book", "Iron-Clasped Book", 14, "a dark green leather spellbook with iron clasps and corners"), ("travellers_cowl", "Traveller's Cowl", 14, "a dark green wool hood, empty, no person"),
         ("quilted_robe", "Quilted Robe", 15, "a folded dark green quilted robe with an iron buckle belt"), ("riding_gloves", "Riding Gloves", 16, "a pair of long dark leather riding gloves with green cuffs"),
         ("studded_boots", "Studded Boots", 15, "a pair of dark leather boots with iron studs"), ("brass_ring", "Brass Ring", 17, "a brass finger ring with a small green glass stone"),
         ("glass_pendant", "Glass Pendant", 18, "a necklace with a green glass drop pendant on a thin iron chain"), ("copper_bangle", "Copper Bangle", 18, "a hammered copper bangle bracelet")], [""] * 8),
    ("uncommon", [("steel_book", "Steel-Bound Book", 24, "a dark blue spellbook bound with polished steel bands"), ("steelthread_cowl", "Steelthread Cowl", 24, "a grey blue hood with fine steel thread trim, empty, no person"),
         ("steelthread_robe", "Steelthread Robe", 25, "a folded grey blue robe with steel thread trim and steel clasp"), ("banded_gloves", "Banded Gloves", 26, "a pair of dark gloves with steel bands over the back of the hand"),
         ("irontoe_boots", "Iron-Toed Boots", 25, "a pair of black boots with steel toe caps"), ("garnet_ring", "Garnet Ring", 27, "a steel finger ring with a dark red garnet"),
         ("silver_pendant", "Silver Pendant", 28, "a necklace with a round engraved silver pendant on a silver chain"), ("steel_cuff", "Steel Cuff", 28, "a polished steel cuff bracelet with simple engraving")],
     [("+2% skill damage", {"skill_damage": 0.02}), ("+2% critical chance", {"crit_bonus": 0.02}), ("Take 2% less damage", {"damage_reduction": 0.02}), ("Attacks and skills 2% quicker", {"haste": 0.02}),
      ("Move 3% faster", {"speed_bonus": 0.03}), ("+6% critical damage", {"crit_damage_bonus": 0.06}), ("Slowly restores health outside of fights", {"regen": 0.004}), ("Skills cost 3% less mana", {"mana_cost": 0.03})]),
    ("rare", [("silver_tome", "Silver-Clasped Tome", 34, "a thick black spellbook with ornate silver clasps and a sapphire"), ("silverthread_cowl", "Silverthread Cowl", 34, "a black hood with silver embroidery, empty, no person"),
         ("silverthread_robe", "Silverthread Robe", 35, "a folded black robe with rich silver embroidery and silver clasp"), ("silverstitch_gloves", "Silver-Stitched Gloves", 36, "a pair of black gloves with silver embroidery"),
         ("silverheel_boots", "Silverheel Boots", 35, "a pair of black boots with silver heels and buckles"), ("sapphire_ring", "Sapphire Ring", 37, "a silver finger ring with a square blue sapphire"),
         ("sapphire_pendant", "Sapphire Pendant", 38, "a silver necklace with a blue sapphire drop pendant"), ("silver_cuff", "Silver Cuff", 38, "a wide silver cuff bracelet with small sapphires")],
     [("+4% skill damage", {"skill_damage": 0.04}), ("+3% critical chance", {"crit_bonus": 0.03}), ("Take 3% less damage", {"damage_reduction": 0.03}), ("Attacks and skills 4% quicker", {"haste": 0.04}),
      ("Move 4% faster", {"speed_bonus": 0.04}), ("+12% critical damage", {"crit_damage_bonus": 0.12}), ("Slowly restores health outside of fights", {"regen": 0.006}), ("Skills cost 5% less mana", {"mana_cost": 0.05})]),
    ("epic", [("gold_tome", "Gold-Bound Tome", 44, "a thick crimson spellbook bound in ornate gold with a ruby in the middle"), ("goldthread_cowl", "Goldthread Cowl", 44, "a crimson hood with gold embroidery, empty, no person"),
         ("goldthread_robe", "Goldthread Robe", 45, "a folded crimson robe with rich gold embroidery and gold clasp"), ("goldstitch_gloves", "Gold-Stitched Gloves", 46, "a pair of crimson gloves with gold embroidery"),
         ("goldheel_boots", "Goldheel Boots", 45, "a pair of dark crimson boots with gold heels and buckles"), ("ruby_ring", "Ruby Ring", 47, "a gold finger ring with a big square red ruby"),
         ("ruby_pendant", "Ruby Pendant", 48, "a gold necklace with a big red ruby pendant"), ("golden_cuff", "Golden Cuff", 48, "a wide engraved gold cuff bracelet with small rubies")],
     [("+6% skill damage", {"skill_damage": 0.06}), ("+4% critical chance", {"crit_bonus": 0.04}), ("Take 4% less damage", {"damage_reduction": 0.04}), ("Attacks and skills 6% quicker", {"haste": 0.06}),
      ("Move 5% faster", {"speed_bonus": 0.05}), ("+18% critical damage", {"crit_damage_bonus": 0.18}), ("Slowly restores health outside of fights", {"regen": 0.008}), ("Skills cost 7% less mana", {"mana_cost": 0.07})]),
]
SAY = ["Brannoc's own work: plain, sound, and paid for.", "Brannoc's own work. It will not let you down, and it will not surprise you.", "Brannoc's better work. He knocks on the steel twice for luck.",
       "Made in Valedorn, and stamped with the city's tree.", "Made for the court of Valedorn. The price was made for the court, too."]
for step, (rarity, pieces, traits) in enumerate(LINE):
    for slot, (id, name, level, art), t in zip(SLOTS, pieces, traits):
        gear(id, name, slot, level, rarity, "smith", SAY[step], art, *(t or ("", None)))

# --- found or crafted: the sets with traits ------------------------------------------
A, N = "archmage", "necromancer"
U, R, E, L = "uncommon", "rare", "epic", "legendary"
for row in (
    ("book_of_embers", "Book of Embers", "book", 10, U, "The pages are warm.", "a dark red spellbook with a glowing ember flame symbol on the cover", "Fire skills +8% damage", {"fire_damage": 0.08}, None, A),
    ("gravediggers_notes", "Gravedigger's Notes", "book", 10, U, "Dirt between the pages. Names, dates, depths.", "a ragged black notebook spellbook with a small bone skull clasp and dirt stains", "Raised skeletons have 10% more health", {"summon_health": 0.1}, None, N),
    ("bluethread_robe", "Bluethread Robe", "robe", 11, U, "One blue thread runs through all of it.", "a folded midnight blue robe with thin pale gold trim", "+20 mana", None, {"mp": 20}, A),
    ("mourning_robe", "Mourning Robe", "robe", 11, U, "Worn once. Not by you.", "a folded black robe with violet trim and a ragged hem", "+25 health", None, {"hp": 25}, N),
    ("wayfarer_boots", "Wayfarer Boots", "boots", 12, U, "The soles have been replaced nine times.", "a pair of soft green leather travel boots with laces", "Move 4% faster", {"speed_bonus": 0.04}),
    ("scholars_hood", "Scholar's Hood", "hood", 13, U, "It smells of candles.", "a dark blue scholar hood with a small silver book pin, empty, no person", "+5% experience from quests", {"quest_exp": 0.05}),
    ("stitched_gloves", "Stitched Gloves", "gloves", 14, U, "Every stitch is a small spell.", "a pair of light brown gloves with glowing green stitches", "+3% critical chance", {"crit_bonus": 0.03}),
    ("silver_band", "Silver Band", "ring", 15, U, "Plain, until you cast.", "a slim silver finger ring with a thin glowing green line", "Skills cost 5% less mana", {"mana_cost": 0.05}),
    ("moonpetal_locket", "Moonpetal Locket", "necklace", 16, U, "A white petal under glass.", "a silver necklace with an oval glass locket holding a white flower petal", "Slowly restores health outside of fights", {"regen": 0.008}),
    ("iron_bangle", "Iron Bangle", "bracelet", 18, U, "It has stopped a knife before.", "a dark iron bangle bracelet with a green rune", "Take 3% less damage", {"damage_reduction": 0.03}),
    ("codex_of_storms", "Codex of Storms", "book", 20, R, "Do not open it near a tree.", "a blue spellbook with crackling lightning and a silver storm symbol", "Chain Lightning jumps to 1 more enemy", {"lightning_jumps": 1}, None, A),
    ("book_of_quiet_bones", "Book of Quiet Bones", "book", 20, R, "It is written in a very small hand.", "a pale bone covered spellbook with a violet gem and finger bones as clasps", "Every enemy you defeat gives back 3% health", {"kill_heal": 0.03}, None, N),
    ("starwoven_robe", "Starwoven Robe", "robe", 21, R, "Hold it to the sky and count.", "a folded deep blue robe covered in small shining silver stars", "Mana Shield holds 15% more", {"shield_bonus": 0.15}, None, A),
    ("gravecloth_robe", "Gravecloth Robe", "robe", 21, R, "Older than the church it was found in.", "a folded tattered grey violet robe with bone clasps", "Life Drain heals 15% more", {"drain_bonus": 0.15}, None, N),
    ("windstep_boots", "Windstep Boots", "boots", 22, R, "They never leave a print.", "a pair of light blue boots with small white feather wings on the ankles", "Blink is ready 15% sooner", {"blink_haste": 0.15}),
    ("seers_hood", "Seer's Hood", "hood", 23, R, "Stitched with an open eye.", "a dark teal hood with a silver open eye embroidered on the front, empty, no person", "+5% critical chance", {"crit_bonus": 0.05}),
    ("frostbitten_gloves", "Frostbitten Gloves", "gloves", 24, R, "They never quite thaw.", "a pair of pale blue gloves covered in frost and small ice crystals", "Ice slows enemies for 1 second longer", {"slow_bonus": 1.0}),
    ("moonstone_ring", "Moonstone Ring", "ring", 25, R, "Brightest on the darkest nights.", "a silver finger ring with a glowing round moonstone", "+20% critical damage", {"crit_damage_bonus": 0.2}),
    ("wardens_pendant", "Warden's Pendant", "necklace", 26, R, "Every warden wore one. Few came home.", "a necklace with a silver shield shaped pendant and a blue gem", "Below 30% health: take 15% less damage", {"low_hp_guard": 0.15}),
    ("runed_bracelet", "Runed Bracelet", "bracelet", 28, R, "The runes move when nobody looks.", "a dark metal bracelet engraved with glowing blue runes", "Skills are ready 5% sooner", {"cooldown_reduction": 0.05}),
    ("astral_codex", "Astral Codex", "book", 30, E, "Its last page is always blank.", "an ornate dark purple spellbook with a glowing galaxy and golden stars on the cover", "+10% skill damage. Every fifth skill costs no mana", {"skill_damage": 0.1, "free_cast": 5}, None, A),
    ("tome_of_hollow_kings", "Tome of Hollow Kings", "book", 30, E, "Nine crowns on the cover, all of them empty.", "an ornate black spellbook with a crowned skull on the cover and violet glowing eyes", "1 more skeleton, and they hit 10% harder", {"summon_count": 1, "summon_damage": 0.1}, None, N),
    ("robe_of_the_ninth_star", "Robe of the Ninth Star", "robe", 31, E, "Eight stars are known. This is the other one.", "a folded royal purple and dark blue robe with a big golden star and gold trim", "+60 mana. Mana comes back 15% faster", {"mana_regen": 0.15}, {"mp": 60}, A),
    ("soulbinder_robe", "Soulbinder Robe", "robe", 31, E, "It breathes when you do.", "a folded black robe with glowing violet ghostly chains and bone trim", "+80 health. 5% of skill damage comes back as health", {"lifesteal": 0.05}, {"hp": 80}, N),
    ("emberstride_boots", "Emberstride Boots", "boots", 32, E, "The grass remembers them.", "a pair of dark boots with glowing orange ember cracks and small flames on the soles", "Move 7% faster. Dodging leaves fire behind", {"speed_bonus": 0.07, "dodge_fire": 1}),
    ("crownless_hood", "Crownless Hood", "hood", 33, E, "For heads that never asked for one.", "a dark purple hood with a broken golden crown embroidered on the brow, empty, no person", "+7% critical chance. +10% experience from quests", {"crit_bonus": 0.07, "quest_exp": 0.1}),
    ("hands_of_the_magister", "Hands of the Magister", "gloves", 34, E, "He is still looking for them.", "a pair of elegant purple gloves with golden rune circles glowing on the back", "Attacks and skills 8% quicker. +4% critical chance", {"haste": 0.08, "crit_bonus": 0.04}),
    ("bloodstone_ring", "Bloodstone Ring", "ring", 35, E, "Warm. Always warm.", "a dark gold finger ring with a glowing dark red bloodstone held by claws", "+30% critical damage. Critical hits give back 2% health", {"crit_damage_bonus": 0.3, "crit_heal": 0.02}),
    ("heart_of_the_grove", "Heart of the Grove", "necklace", 36, E, "You can feel it beat.", "a necklace with a glowing green heart shaped wooden amulet with tiny leaves", "+60 health. Heals slowly, also in fights", {"regen_fight": 0.004}, {"hp": 60}),
    ("oathkeeper", "Oathkeeper", "bracelet", 38, E, "It closes once and opens for no one else.", "a heavy golden purple bracelet with interlocking hands and an amethyst", "Take 6% less damage. Skills are ready 6% sooner", {"damage_reduction": 0.06, "cooldown_reduction": 0.06}),
    ("the_first_spell", "The First Spell", "book", 40, L, "Before this there was only silence.", "a legendary radiant white and gold spellbook with a burning golden sun and rays of light", "+18% skill damage. Meteor falls twice", {"skill_damage": 0.18, "meteor_twice": 1}, None, A),
    ("the_book_without_a_name", "The Book Without a Name", "book", 40, L, "You forget its cover as soon as you look away.", "a legendary pitch black spellbook chained shut with golden chains, violet ghostly flames around it", "2 more skeletons. An enemy killed by a skill may rise for you", {"summon_count": 2, "raise_on_kill": 0.2}, None, N),
    ("mantle_of_the_falling_sky", "Mantle of the Falling Sky", "robe", 41, L, "The stars on it are slowly moving.", "a legendary folded night sky robe with glowing golden falling stars and a radiant gold collar", "+120 mana. A broken Mana Shield bursts and hurts everything near", {"shield_burst": 1}, {"mp": 120}, A),
    ("shroud_of_the_sovereign", "Shroud of the Soul Sovereign", "robe", 41, L, "Death has already asked for it back.", "a legendary folded black and gold robe with a golden skull clasp and glowing violet souls", "+150 health. Once every 3 minutes, death leaves you at 25% health instead", {"cheat_death": 0.25}, {"hp": 150}, N),
    ("steps_of_the_unseen", "Steps of the Unseen", "boots", 42, L, "Two footprints, then none.", "a legendary pair of white and gold boots fading into glowing golden mist", "Move 10% faster. Blink can be used twice in a row", {"speed_bonus": 0.1, "blink_twice": 1}),
    ("hands_of_the_maker", "Hands of the Maker", "gloves", 44, L, "The world has his fingerprints.", "a legendary pair of golden gauntlet gloves with glowing white fingertips and sun engravings", "Attacks and skills 14% quicker. Every fourth basic attack fires three bolts", {"haste": 0.14, "triple_bolt": 4}),
    ("ring_of_the_last_queen", "Ring of the Last Queen", "ring", 45, L, "She took it off only once.", "a legendary golden finger ring shaped like a small crown with a radiant white diamond", "+45% critical damage. +6% critical chance", {"crit_damage_bonus": 0.45, "crit_bonus": 0.06}),
    ("dawnkeeper", "Dawnkeeper", "necklace", 46, L, "It has never seen a night.", "a legendary golden necklace with a radiant glowing sunrise pendant", "Heals slowly, also in fights. Below 30% health it shields you, once a minute", {"regen_fight": 0.006, "low_shield": 0.25}),
    ("bond_of_two_worlds", "Bond of Two Worlds", "bracelet", 48, L, "One half is warm and one half is cold.", "a legendary bracelet, one half glowing gold and one half black with violet light, joined together", "Skills are ready 12% sooner. Take 8% less damage", {"cooldown_reduction": 0.12, "damage_reduction": 0.08}),
    ("the_unwritten_crown", "The Unwritten Crown", "hood", 50, L, "It was never given to a name. Only to a deed.", "a legendary radiant golden crown with blank smooth plates, white glowing gems and a feather quill ornament", "+12% to all damage. +10% critical chance", {"damage_bonus": 0.12, "crit_bonus": 0.1}),
):
    id, name, slot, level, rarity, text, art, trait, mods = row[:9]
    later = bool(mods) and any(k.startswith("drain") for k in mods)
    gear(id, name, slot, level, rarity, "craft", text, art, trait, mods, row[9] if len(row) > 9 else None, row[10] if len(row) > 10 else None, later=later)

# --- one piece each, from one named creature --------------------------------------------
for id, name, slot, level, rarity, boss, text, art, trait, mods, stats in (
    ("beast_eye_ring", "Beast Eye Ring", "ring", 8, R, "The Ancient Forest Beast", "It seems to watch.", "a bronze finger ring with a glowing amber animal eye stone", "+3 to strength, agility, intelligence and vitality", None, {"strength": 3, "agility": 3, "intelligence": 3, "vitality": 3}),
    ("lords_stolen_seal", "Lord's Stolen Seal", "necklace", 10, U, "The Goblin Lord", "A noble's seal on a goblin's string.", "a necklace with a scratched golden royal seal medallion on a crude rope with goblin teeth", "+10% gold", {"gold_gain": 0.1}, None),
    ("ironhide_boots", "Ironhide Boots", "boots", 13, R, "The Ploughbreaker", "The hide broke three knives.", "a pair of heavy boots of dark iron grey boar hide with tusks on the front", "Take 5% less damage", {"damage_reduction": 0.05}, None),
    ("sporecap_hood", "Sporecap Hood", "hood", 15, R, "The Mushroom Mother", "Soft, spotted, and still growing.", "a hood made of a big red spotted mushroom cap with moss, empty, no person", "Fire burns enemies for 1 second longer", {"burn_bonus": 1.0}, None),
    ("howlers_claws", "Howler's Claws", "gloves", 19, R, "The Black Howler", "They twitch at night.", "a pair of black wolf fur gloves with long sharp claws", "Attacks and skills 6% quicker", {"haste": 0.06}, None),
    ("living_heartwood", "Living Heartwood", "bracelet", 20, R, "The Heartwood Warden", "It put out a leaf this morning.", "a bracelet of living twisted wood with green leaves and a glowing green rune", "Heals slowly, also in fights", {"regen_fight": 0.003}, None),
    ("warlords_knuckle", "Warlord's Knuckle", "ring", 22, R, "The Red Warlord", "Far too big. It fits anyway.", "a brutal thick red iron ring with a small spike and goblin runes", "+8% damage to enemies of a higher level", {"damage_vs_stronger": 0.08}, None),
    ("pale_hide_mantle", "Pale Hide Mantle", "robe", 26, E, "The Pale Beast", "Snow does not melt on it.", "a folded robe of thick white bear fur with a dark leather belt and a claw clasp", "+70 health. Take 4% less damage", {"damage_reduction": 0.04}, {"hp": 70}),
):
    gear(id, name, slot, level, rarity, "boss", text, art, trait, mods, stats, boss=boss)

# --- the kingdom of Valedorn, level 32 to 80 (these levels are the real ones) -----------
for source, pieces in (
    # Sold in the city: Valedorn set
    ("smith", [
        ("valedorn_primer", "Valedorn Primer", "book", 32, "rare", "Every pupil of the city gets one, and loses it.", "a white leather spellbook with blue corners and a small silver tree on the cover", "+3% skill damage", {"skill_damage": 0.03}, None, None, None),
        ("valedorn_cowl", "Valedorn Cowl", "hood", 32, "rare", "White, so that everybody sees who has been in the mud.", "a white linen hood with a wide royal blue border, empty, no person", "+2% critical chance", {"crit_bonus": 0.02}, None, None, None),
        ("valedorn_robe", "Valedorn Robe", "robe", 33, "rare", "The tree on the clasp has seven roots. Nobody knows why.", "a folded white robe with royal blue trim and a silver tree clasp", "Take 2% less damage", {"damage_reduction": 0.02}, None, None, None),
        ("valedorn_gloves", "Valedorn Gloves", "gloves", 34, "rare", "Made for shaking hands with people one does not like.", "a pair of white leather gloves with royal blue cuffs", "Attacks and skills 3% quicker", {"haste": 0.03}, None, None, None),
        ("valedorn_boots", "Valedorn Boots", "boots", 33, "rare", "Blue as the flags over the west gate.", "a pair of royal blue leather boots with white laces and silver buckles", "Move 3% faster", {"speed_bonus": 0.03}, None, None, None),
        ("aquamarine_ring", "Aquamarine Ring", "ring", 35, "rare", "A drop of the sea, very far from home.", "a silver finger ring with an oval pale blue aquamarine", "+9% critical damage", {"crit_damage_bonus": 0.09}, None, None, None),
        ("tree_pendant", "City Tree Pendant", "necklace", 36, "rare", "Mothers in Valedorn give it to children who travel.", "a silver necklace with a round pendant showing a small tree on blue enamel", "Slowly restores health outside of fights", {"regen": 0.005}, None, None, None),
        ("enamel_cuff", "Enamel Cuff", "bracelet", 36, "rare", "It took the jeweller nine days and three tempers.", "a silver cuff bracelet with bands of royal blue enamel", "Skills cost 4% less mana", {"mana_cost": 0.04}, None, None, None),
    ]),
    # Sold in the city: Moonsteel set
    ("smith", [
        ("moonsteel_tome", "Moonsteel Tome", "book", 54, "epic", "It opens more easily at night.", "a thick violet spellbook bound in pale shining steel with a crescent moon on the cover", "+5% skill damage", {"skill_damage": 0.05}, None, None, None),
        ("moonthread_cowl", "Moonthread Cowl", "hood", 54, "epic", "Woven by lamplight, worn by moonlight.", "a violet hood with pale silver crescent moon embroidery, empty, no person", "+3% critical chance", {"crit_bonus": 0.03}, None, None, None),
        ("moonthread_robe", "Moonthread Robe", "robe", 55, "epic", "The steel in it weighs less than the silk.", "a folded violet robe with pale steel shoulder plates and a crescent moon clasp", "Take 3% less damage", {"damage_reduction": 0.03}, None, None, None),
        ("moonsteel_gloves", "Moonsteel Gloves", "gloves", 57, "epic", "The fingers are quicker than the eye, and colder.", "a pair of violet gloves with pale steel plates on the fingers", "Attacks and skills 5% quicker", {"haste": 0.05}, None, None, None),
        ("moonsteel_boots", "Moonsteel Boots", "boots", 55, "epic", "They ring very softly on stone.", "a pair of dark violet boots with pale steel shin plates", "Move 4% faster", {"speed_bonus": 0.04}, None, None, None),
        ("amethyst_ring", "Amethyst Ring", "ring", 58, "epic", "It is said to keep a clear head. It has never been tried on a lord.", "a pale steel finger ring with a big hexagonal violet amethyst", "+15% critical damage", {"crit_damage_bonus": 0.15}, None, None, None),
        ("amethyst_pendant", "Amethyst Pendant", "necklace", 60, "epic", "The moon in it is always the same one.", "a pale steel necklace with a violet amethyst in a crescent moon pendant", "Slowly restores health outside of fights", {"regen": 0.007}, None, None, None),
        ("moonsteel_cuff", "Moonsteel Cuff", "bracelet", 60, "epic", "Count the moons, and you know the day.", "a wide pale steel cuff bracelet engraved with moon phases and small amethysts", "Skills cost 6% less mana", {"mana_cost": 0.06}, None, None, None),
    ]),
    # Sold in the city: Court set
    ("smith", [
        ("court_grimoire", "Court Grimoire", "book", 77, "epic", "Its owner has never had to look for a pen.", "a thick ivory white spellbook bound in white gold with a large diamond and purple ribbon", "+7% skill damage", {"skill_damage": 0.07}, None, None, None),
        ("court_cowl", "Court Cowl", "hood", 77, "epic", "One does not wear it. One appears in it.", "an ivory white hood with rich purple lining and white gold embroidery, empty, no person", "+5% critical chance", {"crit_bonus": 0.05}, None, None, None),
        ("court_robe", "Court Robe", "robe", 78, "epic", "The fur is real, and so is the bill.", "a folded ivory white robe with purple lining, white fur collar and white gold clasp", "Take 5% less damage", {"damage_reduction": 0.05}, None, None, None),
        ("court_gloves", "Court Gloves", "gloves", 78, "epic", "They have never touched a door handle.", "a pair of ivory white silk gloves with purple cuffs and white gold embroidery", "Attacks and skills 7% quicker", {"haste": 0.07}, None, None, None),
        ("court_boots", "Court Boots", "boots", 78, "epic", "Made for floors that somebody else cleans.", "a pair of ivory white boots with purple lining and white gold heels", "Move 6% faster", {"speed_bonus": 0.06}, None, None, None),
        ("diamond_ring", "Diamond Ring", "ring", 79, "epic", "People stop talking when it comes into the room.", "a white gold finger ring with a big square cut sparkling diamond", "+21% critical damage", {"crit_damage_bonus": 0.21}, None, None, None),
        ("diamond_pendant", "Diamond Pendant", "necklace", 80, "epic", "One tear, and it was not a sad one.", "a white gold necklace with a large teardrop diamond pendant", "Slowly restores health outside of fights", {"regen": 0.01}, None, None, None),
        ("court_cuff", "Court Cuff", "bracelet", 80, "epic", "The guards look at it before they look at you.", "a wide white gold cuff bracelet with a row of diamonds and purple enamel", "Skills cost 8% less mana", {"mana_cost": 0.08}, None, None, None),
    ]),
    # Made in the city from what monsters drop
    ("craft", [
        ("codex_of_the_ninth_hour", "Codex of the Ninth Hour", "book", 43, "epic", "The clock on it is right once in a lifetime.", "an ornate deep blue spellbook with a golden clock face and star hands on the cover", "+13% skill damage", {"skill_damage": 0.13}, None, "archmage", None),
        ("litany_of_the_drowned", "Litany of the Drowned", "book", 43, "epic", "The pages are still wet. They always will be.", "an ornate dark green waterlogged spellbook with a drowned skull, seaweed and bone clasps", "1 more skeleton, and they hit 15% harder", {"summon_count": 1, "summon_damage": 0.15}, None, "necromancer", None),
        ("comet_robe", "Robe of the Comet", "robe", 46, "epic", "It has been seen three times, and each time something ended.", "a folded dark blue robe with a glowing golden white comet across the back and gold trim", "+90 mana. Mana comes back 18% faster", {"mana_regen": 0.18}, {"mp": 90}, "archmage", None),
        ("graveward_robe", "Graveward Robe", "robe", 46, "epic", "Whoever wore it did not leave the graves alone at night.", "a folded charcoal black robe with rib bone clasps and glowing pale green stitching", "+110 health. 6% of skill damage comes back as health", {"lifesteal": 0.06}, {"hp": 110}, "necromancer", None),
        ("frostpeak_boots", "Frostpeak Boots", "boots", 48, "epic", "Snow makes no sound under them.", "a pair of thick white wolf fur boots with ice crystals and blue leather straps", "Move 8% faster. Ice slows for 1 second longer", {"speed_bonus": 0.08, "slow_bonus": 1.0}, None, None, None),
        ("trollhide_gloves", "Trollhide Gloves", "gloves", 52, "epic", "They grow back when they are cut.", "a pair of rough mossy grey green troll hide gloves with bone knuckles", "Attacks and skills 11% quicker", {"haste": 0.11}, None, None, None),
        ("fenlight_ring", "Fenlight Ring", "ring", 55, "epic", "Do not follow it. Wear it.", "a dark twisted iron finger ring with a glowing green swamp light in a glass bead", "+37% critical damage", {"crit_damage_bonus": 0.37}, None, None, None),
        ("raven_cowl", "Raven Cowl", "hood", 58, "epic", "The ravens gave the feathers themselves, for a price.", "a black hood covered in glossy raven feathers with a small silver beak on the brow, empty, no person", "+9% critical chance", {"crit_bonus": 0.09}, None, None, None),
        ("emberheart_amulet", "Emberheart Amulet", "necklace", 60, "epic", "It beats when a fire is near.", "a black iron necklace with a cracked lava stone pendant glowing orange inside", "+100 health. Fire burns 1 second longer", {"burn_bonus": 1.0}, {"hp": 100}, None, None),
        ("ashforged_bracer", "Ashforged Bracer", "bracelet", 63, "epic", "It was made in a mountain that did not want to give it.", "a heavy black iron bracelet with glowing orange lava cracks and ash grey rivets", "Take 7% less damage. Skills are ready 9% sooner", {"damage_reduction": 0.07, "cooldown_reduction": 0.09}, None, None, None),
    ]),
    # Made in the city: the last legendary pieces
    ("craft", [
        ("the_last_page", "The Last Page", "book", 78, "legendary", "Everything before it was only the way here.", "a legendary open golden spellbook with one glowing blank white page and floating golden letters", "+24% skill damage. Starfall calls 2 more stars", {"skill_damage": 0.24, "starfall_stars": 2}, None, "archmage", None),
        ("the_silent_choir", "The Silent Choir", "book", 78, "legendary", "Four voices. You hear them when nobody speaks.", "a legendary black spellbook with four small golden skulls on the cover and violet flames", "3 more skeletons, and they hit 20% harder", {"summon_count": 3, "summon_damage": 0.2}, None, "necromancer", None),
        ("robe_of_first_light", "Robe of First Light", "robe", 79, "legendary", "It was morning once, for the very first time.", "a legendary folded white and gold robe glowing like a sunrise with a radiant sun clasp", "+180 mana. Mana Shield holds 20% more", {"shield_bonus": 0.2}, {"mp": 180}, "archmage", None),
        ("robe_of_the_long_night", "Robe of the Long Night", "robe", 79, "legendary", "Whoever wears it has stopped waiting for the sun.", "a legendary folded black robe with golden crescent trim and glowing violet ghost flames at the hem", "+220 health. 8% of skill damage comes back as health", {"lifesteal": 0.08}, {"hp": 220}, "necromancer", None),
        ("crownless_kings_boots", "Boots of the Crownless King", "boots", 77, "legendary", "He walked out of the castle in them, and never said why.", "a legendary pair of old cracked golden armoured boots with purple cloth and white glowing cracks", "Move 12% faster. Blink is ready 25% sooner", {"speed_bonus": 0.12, "blink_haste": 0.25}, None, None, None),
        ("unwritten_gloves", "The Unwritten Hands", "gloves", 78, "legendary", "The writing changes with what you do.", "a legendary pair of white gloves covered in glowing golden handwriting", "Attacks and skills 17% quicker. +6% critical chance", {"haste": 0.17, "crit_bonus": 0.06}, None, None, None),
        ("five_stone_ring", "Ring of the Five Stones", "ring", 79, "legendary", "One stone from every land. The rivers still remember them.", "a legendary golden finger ring set with five small river stones, yellow, grey, green, red and violet", "+55% critical damage. +8% critical chance", {"crit_damage_bonus": 0.55, "crit_bonus": 0.08}, None, None, None),
    ]),
    # From one boss only
    ("boss", [
        ("toll_ring", "The Toll Ring", "ring", 38, "epic", "He made it out of the first coin that he took.", "a heavy brass finger ring made of a bent old coin with a hole in it", "+15% gold. +20% critical damage", {"gold_gain": 0.15, "crit_damage_bonus": 0.2}, None, None, "The Toll Master"),
        ("captains_red_gloves", "The Captain's Red Gloves", "gloves", 40, "epic", "They were white when he was still a soldier.", "a pair of worn dark red leather gloves with small throwing knives in the cuffs", "Attacks and skills 9% quicker", {"haste": 0.09}, None, None, "The Bandit Captain"),
        ("ridge_shackle", "Ridge Shackle", "bracelet", 48, "epic", "The other end is still on the ridge.", "a thick rough iron shackle bracelet with a broken chain and orc runes", "+10% damage to enemies of a higher level", {"damage_vs_stronger": 0.1}, None, None, "The Ironridge Captain"),
        ("troll_treads", "Troll Treads", "boots", 50, "epic", "One size. Troll.", "a pair of huge boots of grey stony troll hide with tusks and iron plates", "Take 7% less damage", {"damage_reduction": 0.07}, None, None, "The Ironhide Troll Chief"),
        ("temple_eye", "Eye of the Temple", "necklace", 58, "epic", "It has watched one door for six hundred years.", "a tarnished bronze necklace with a green stone eye pendant and small temple carvings", "Skills are ready 8% sooner", {"cooldown_reduction": 0.08}, None, None, "The Cursed Guardian"),
        ("wraiths_red_hood", "The Wraith's Red Hood", "hood", 60, "epic", "She was called Ysmay, and she kept her promise.", "a torn dark red hood with a gold edge and pale ghostly mist inside, empty, no person", "Once every 3 minutes, death leaves you at 25% health", {"cheat_death": 0.25}, None, None, "The Swamp Wraith"),
        ("demon_horn_ring", "Demon Horn Ring", "ring", 68, "epic", "He has another one. He is still angry about this one.", "a finger ring carved from a curled black demon horn with a glowing ember inside", "Fire burns 2 seconds longer. +30% critical damage", {"burn_bonus": 2.0, "crit_damage_bonus": 0.3}, None, None, "The Flame Demon"),
        ("tyrants_mantle", "The Tyrant's Mantle", "robe", 70, "legendary", "It cools a little every hundred years.", "a legendary folded mantle of black volcanic plates and glowing lava seams with a flame clasp", "+200 health. Take 7% less damage", {"damage_reduction": 0.07}, {"hp": 200}, None, "The Flame Tyrant"),
        ("the_first_crowns_shard", "Shard of the First Crown", "necklace", 80, "legendary", "It belongs to whoever gives it away.", "a legendary necklace with a broken piece of an ancient golden crown as pendant, glowing white at the break", "+10% to all damage. Heals slowly, also in fights", {"damage_bonus": 0.1, "regen_fight": 0.004}, None, None, "The Forgotten King"),
    ]),
):
    for id, name, slot, level, rarity, text, art, trait, mods, stats, path, boss in pieces:
        gear(id, name, slot, level, rarity, source, text, art, trait, mods, stats, path, boss, spread=False)

art = {k: v.pop("_art") for k, v in items.items()}
if "--art" in sys.argv:
    print(json.dumps({k: v for k, v in art.items() if v}))
    sys.exit()

with open(os.path.join(ROOT, "data", "items", "items.json"), "w") as f:
    json.dump({"_comment": "Generated by tools/make_items.py.", "items": items}, f, indent=1)
    f.write("\n")

NAMES = {"magic_attack": "magic", "defense": "defence", "magic_defense": "magic defence", "hp": "health", "mp": "mana"}
def numbers(i):
    return ", ".join("+%d %s" % (v, NAMES.get(k, k)) for k, v in i["stats"].items())
out = ["# Equipment and items", "", "Made by `tools/make_items.py`. %d pieces of equipment and %d items." % (sum(i["type"] == "gear" for i in items.values()), sum(i["type"] != "gear" for i in items.values())), "",
       "A piece cannot be worn below its level. Brannoc works up to level 30; everything above it is sold and made in Valedorn, for half as much again. What a smith sells is bought with gold and is about 60% as strong as what is found, crafted or dropped at the same level.", ""]
KIN = lambda i: i.get("where") == "valedorn"
for title, source, there in (("Sold by Brannoc", "smith", False), ("Found, or crafted by Brannoc", "craft", False), ("Sold in Valedorn", "smith", True),
                             ("Found, or crafted in Valedorn", "craft", True), ("From one creature only", "boss", False)):
    out += ["## " + title, "", "| Level | Tier | Kind | Name | Strength | Trait | Price |", "|---|---|---|---|---|---|---|"]
    for i in sorted((i for i in items.values() if i.get("source") == source and KIN(i) == there), key=lambda i: i["level"]):
        who = " (%s)" % i["path"].capitalize() if "path" in i else " (%s)" % i["boss"] if "boss" in i else ""
        out.append("| %d | %s | %s | %s%s | %s | %s%s | %s |" % (i["level"], i["rarity"].capitalize(), SLOTS[i["slot"]], i["name"], who, numbers(i), i.get("trait", "–"), " *(waits for that skill)*" if i.get("later") else "", i["price"]))
    out.append("")
out += ["## Other items", "", "| Name | Kind | From level | Price |", "|---|---|---|---|"] + ["| %s | %s | %d | %d |" % (i["name"], i["type"], i.get("level", 1), i["price"]) for i in items.values() if i["type"] != "gear"] + [""]
with open(os.path.join(ROOT, "docs", "ITEMS.md"), "w") as f:
    f.write("\n".join(out))
