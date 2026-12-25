"""The new items for the kingdom, level 30 to 80: writes docs/KINGDOM_ITEMS.md.
They go into tools/make_items.py once their pictures are drawn. "--art" prints
what is on each picture as JSON."""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NONE = ", empty, no person"
# id, name, slot, level, tier, what it does, what is on the picture
GROUPS = [
    ("Sold in the city: Valedorn set", "White and blue city work. It fills the gap between Brannoc's last pieces (28) and the silver set (40).", [
        ("valedorn_primer", "Valedorn Primer", "Spellbook", 32, "Rare", "+3% skill damage", "a white leather spellbook with blue corners and a small silver tree on the cover"),
        ("valedorn_cowl", "Valedorn Cowl", "Hood", 32, "Rare", "+2% critical chance", "a white linen hood with a wide royal blue border" + NONE),
        ("valedorn_robe", "Valedorn Robe", "Robe", 33, "Rare", "Take 2% less damage", "a folded white robe with royal blue trim and a silver tree clasp"),
        ("valedorn_gloves", "Valedorn Gloves", "Gloves", 34, "Rare", "Attacks and skills 3% quicker", "a pair of white leather gloves with royal blue cuffs"),
        ("valedorn_boots", "Valedorn Boots", "Boots", 33, "Rare", "Move 3% faster", "a pair of royal blue leather boots with white laces and silver buckles"),
        ("aquamarine_ring", "Aquamarine Ring", "Ring", 35, "Rare", "+9% critical damage", "a silver finger ring with an oval pale blue aquamarine"),
        ("tree_pendant", "City Tree Pendant", "Necklace", 36, "Rare", "Slowly restores health outside of fights", "a silver necklace with a round pendant showing a small tree on blue enamel"),
        ("enamel_cuff", "Enamel Cuff", "Bracelet", 36, "Rare", "Skills cost 4% less mana", "a silver cuff bracelet with bands of royal blue enamel"),
    ]),
    ("Sold in the city: Moonsteel set", "Pale steel and violet. Between the silver set (40 to 50) and the gold set (65 to 75).", [
        ("moonsteel_tome", "Moonsteel Tome", "Spellbook", 54, "Epic", "+5% skill damage", "a thick violet spellbook bound in pale shining steel with a crescent moon on the cover"),
        ("moonthread_cowl", "Moonthread Cowl", "Hood", 54, "Epic", "+3% critical chance", "a violet hood with pale silver crescent moon embroidery" + NONE),
        ("moonthread_robe", "Moonthread Robe", "Robe", 55, "Epic", "Take 3% less damage", "a folded violet robe with pale steel shoulder plates and a crescent moon clasp"),
        ("moonsteel_gloves", "Moonsteel Gloves", "Gloves", 57, "Epic", "Attacks and skills 5% quicker", "a pair of violet gloves with pale steel plates on the fingers"),
        ("moonsteel_boots", "Moonsteel Boots", "Boots", 55, "Epic", "Move 4% faster", "a pair of dark violet boots with pale steel shin plates"),
        ("amethyst_ring", "Amethyst Ring", "Ring", 58, "Epic", "+15% critical damage", "a pale steel finger ring with a big hexagonal violet amethyst"),
        ("amethyst_pendant", "Amethyst Pendant", "Necklace", 60, "Epic", "Slowly restores health outside of fights", "a pale steel necklace with a violet amethyst in a crescent moon pendant"),
        ("moonsteel_cuff", "Moonsteel Cuff", "Bracelet", 60, "Epic", "Skills cost 6% less mana", "a wide pale steel cuff bracelet engraved with moon phases and small amethysts"),
    ]),
    ("Sold in the city: Court set", "Ivory, purple and white gold, for the last levels. The most expensive things in the kingdom.", [
        ("court_grimoire", "Court Grimoire", "Spellbook", 77, "Epic", "+7% skill damage", "a thick ivory white spellbook bound in white gold with a large diamond and purple ribbon"),
        ("court_cowl", "Court Cowl", "Hood", 77, "Epic", "+5% critical chance", "an ivory white hood with rich purple lining and white gold embroidery" + NONE),
        ("court_robe", "Court Robe", "Robe", 78, "Epic", "Take 5% less damage", "a folded ivory white robe with purple lining, white fur collar and white gold clasp"),
        ("court_gloves", "Court Gloves", "Gloves", 78, "Epic", "Attacks and skills 7% quicker", "a pair of ivory white silk gloves with purple cuffs and white gold embroidery"),
        ("court_boots", "Court Boots", "Boots", 78, "Epic", "Move 6% faster", "a pair of ivory white boots with purple lining and white gold heels"),
        ("diamond_ring", "Diamond Ring", "Ring", 79, "Epic", "+21% critical damage", "a white gold finger ring with a big square cut sparkling diamond"),
        ("diamond_pendant", "Diamond Pendant", "Necklace", 80, "Epic", "Slowly restores health outside of fights", "a white gold necklace with a large teardrop diamond pendant"),
        ("court_cuff", "Court Cuff", "Bracelet", 80, "Epic", "Skills cost 8% less mana", "a wide white gold cuff bracelet with a row of diamonds and purple enamel"),
    ]),
    ("Made in the city from what monsters drop", "Each asks for drops of one land, so there is a reason to hunt there. One for every kind, where nothing was left to make between level 38 and 65.", [
        ("codex_of_the_ninth_hour", "Codex of the Ninth Hour", "Spellbook (Archmage)", 43, "Epic", "+13% skill damage", "an ornate deep blue spellbook with a golden clock face and star hands on the cover"),
        ("litany_of_the_drowned", "Litany of the Drowned", "Spellbook (Necromancer)", 43, "Epic", "1 more skeleton, and they hit 15% harder", "an ornate dark green waterlogged spellbook with a drowned skull, seaweed and bone clasps"),
        ("comet_robe", "Robe of the Comet", "Robe (Archmage)", 46, "Epic", "+90 mana. Mana comes back 18% faster", "a folded dark blue robe with a glowing golden white comet across the back and gold trim"),
        ("graveward_robe", "Graveward Robe", "Robe (Necromancer)", 46, "Epic", "+110 health. 6% of skill damage comes back as health", "a folded charcoal black robe with rib bone clasps and glowing pale green stitching"),
        ("frostpeak_boots", "Frostpeak Boots", "Boots", 48, "Epic", "Move 8% faster. Ice slows for 1 second longer", "a pair of thick white wolf fur boots with ice crystals and blue leather straps"),
        ("trollhide_gloves", "Trollhide Gloves", "Gloves", 52, "Epic", "Attacks and skills 11% quicker", "a pair of rough mossy grey green troll hide gloves with bone knuckles"),
        ("fenlight_ring", "Fenlight Ring", "Ring", 55, "Epic", "+37% critical damage", "a dark twisted iron finger ring with a glowing green swamp light in a glass bead"),
        ("raven_cowl", "Raven Cowl", "Hood", 58, "Epic", "+9% critical chance", "a black hood covered in glossy raven feathers with a small silver beak on the brow" + NONE),
        ("emberheart_amulet", "Emberheart Amulet", "Necklace", 60, "Epic", "+100 health. Fire burns 1 second longer", "a black iron necklace with a cracked lava stone pendant glowing orange inside"),
        ("ashforged_bracer", "Ashforged Bracer", "Bracelet", 63, "Epic", "Take 7% less damage. Skills are ready 9% sooner", "a heavy black iron bracelet with glowing orange lava cracks and ash grey rivets"),
    ]),
    ("Made in the city: the last legendary pieces", "Worth the long way through the Forgotten Crownlands. The Unwritten Crown (80), Dawnkeeper (70) and Bond of Two Worlds (75) stay as they are.", [
        ("the_last_page", "The Last Page", "Spellbook (Archmage)", 78, "Legendary", "+24% skill damage. Starfall calls two more stars", "a legendary open golden spellbook with one glowing blank white page and floating golden letters"),
        ("the_silent_choir", "The Silent Choir", "Spellbook (Necromancer)", 78, "Legendary", "3 more skeletons, and they hit 20% harder", "a legendary black spellbook with four small golden skulls on the cover and violet flames"),
        ("robe_of_first_light", "Robe of First Light", "Robe (Archmage)", 79, "Legendary", "+180 mana. Mana Shield holds 20% more", "a legendary folded white and gold robe glowing like a sunrise with a radiant sun clasp"),
        ("robe_of_the_long_night", "Robe of the Long Night", "Robe (Necromancer)", 79, "Legendary", "+220 health. 8% of skill damage comes back as health", "a legendary folded black robe with golden crescent trim and glowing violet ghost flames at the hem"),
        ("crownless_kings_boots", "Boots of the Crownless King", "Boots", 77, "Legendary", "Move 12% faster. Blink is ready 25% sooner", "a legendary pair of old cracked golden armoured boots with purple cloth and white glowing cracks"),
        ("unwritten_gloves", "The Unwritten Hands", "Gloves", 78, "Legendary", "Attacks and skills 17% quicker. +6% critical chance", "a legendary pair of white gloves covered in glowing golden handwriting"),
        ("five_stone_ring", "Ring of the Five Stones", "Ring", 79, "Legendary", "+55% critical damage. +8% critical chance", "a legendary golden finger ring set with five small river stones, yellow, grey, green, red and violet"),
    ]),
    ("From one boss only", "One piece from every boss and mini-boss of the kingdom.", [
        ("toll_ring", "The Toll Ring", "Ring", 38, "Epic", "+15% gold. +20% critical damage", "a heavy brass finger ring made of a bent old coin with a hole in it"),
        ("captains_red_gloves", "The Captain's Red Gloves", "Gloves", 40, "Epic", "Attacks and skills 9% quicker", "a pair of worn dark red leather gloves with small throwing knives in the cuffs"),
        ("ridge_shackle", "Ridge Shackle", "Bracelet", 48, "Epic", "+10% damage to enemies of a higher level", "a thick rough iron shackle bracelet with a broken chain and orc runes"),
        ("troll_treads", "Troll Treads", "Boots", 50, "Epic", "Take 7% less damage", "a pair of huge boots of grey stony troll hide with tusks and iron plates"),
        ("temple_eye", "Eye of the Temple", "Necklace", 58, "Epic", "Skills are ready 8% sooner", "a tarnished bronze necklace with a green stone eye pendant and small temple carvings"),
        ("wraiths_red_hood", "The Wraith's Red Hood", "Hood", 60, "Epic", "Once every 3 minutes, death leaves you at 25% health", "a torn dark red hood with a gold edge and pale ghostly mist inside" + NONE),
        ("demon_horn_ring", "Demon Horn Ring", "Ring", 68, "Epic", "Fire burns 2 seconds longer. +30% critical damage", "a finger ring carved from a curled black demon horn with a glowing ember inside"),
        ("tyrants_mantle", "The Tyrant's Mantle", "Robe", 70, "Legendary", "+200 health. Take 7% less damage", "a legendary folded mantle of black volcanic plates and glowing lava seams with a flame clasp"),
        ("the_first_crowns_shard", "Shard of the First Crown", "Necklace", 80, "Legendary", "+10% to all damage. Heals slowly, also in fights", "a legendary necklace with a broken piece of an ancient golden crown as pendant, glowing white at the break"),
    ]),
    ("Potions, elixirs and food", "Sold by the alchemist, in the tavern and on the market. Without stronger potions, the ones from the village would heal too little from level 50 on.", [
        ("grand_health_potion", "Grand Health Potion", "Potion", 50, "", "Heals 800", "a large faceted crystal flask of glowing crimson liquid in a silver cage with a lion head stopper"),
        ("royal_health_potion", "Royal Health Potion", "Potion", 68, "", "Heals 1200", "a magnificent crown shaped crystal flask of radiant red liquid with gold bands and a ruby stopper"),
        ("grand_mana_potion", "Grand Mana Potion", "Potion", 50, "", "Gives 300 mana", "a large faceted crystal flask of glowing blue liquid in a silver cage with an owl head stopper"),
        ("royal_mana_potion", "Royal Mana Potion", "Potion", 68, "", "Gives 450 mana", "a magnificent crown shaped crystal flask of radiant blue liquid with silver bands and a sapphire stopper"),
        ("elixir_of_wrath", "Elixir of Wrath", "Elixir", 45, "", "+18% damage for 3 minutes", "a black glass bottle of glowing dark orange liquid with a snarling dragon stopper"),
        ("ironblood_elixir", "Ironblood Elixir", "Elixir", 45, "", "Take 18% less damage for 3 minutes", "a heavy iron bound bottle of dark metallic red liquid with rivets"),
        ("quicksilver_elixir", "Quicksilver Elixir", "Elixir", 55, "", "Attacks and skills 10% quicker for 3 minutes", "a thin spiral glass bottle of liquid silver with a small wing on each side"),
        ("harvest_pie", "Harvest Pie", "Food", 32, "", "Heals slowly", "a golden round pie with a wheat ear pattern on the crust and one slice cut out"),
        ("fen_soup", "Fen Fish Soup", "Food", 50, "", "More health for a while", "a dark clay bowl of green fish soup with herbs and steam"),
        ("ember_skewer", "Ember Skewer", "Food", 60, "", "More damage for a while", "a grilled meat and red pepper skewer with glowing charred edges"),
        ("royal_roast", "Royal Roast", "Food", 70, "", "More health and mana for a while", "a glazed roast on a silver plate with grapes and herbs"),
    ]),
]
rows = [r for g in GROUPS for r in g[2]]
assert len({r[0] for r in rows}) == len(rows)
have = json.load(open(os.path.join(ROOT, "data", "items", "items.json")))["items"]
assert not [r[0] for r in rows if r[0] in have or r[1] in [i["name"] for i in have.values()]]
if "--art" in sys.argv:
    print(json.dumps({r[0]: r[6] for r in rows}))
    sys.exit()

MOST = len(rows) + 9  # of the 132 icons before, about one in twenty was drawn twice
out = ["# New items for the kingdom", "", "Made by `tools/kingdom_items.py`. **%d new items, not drawn yet. PixelLab: %d credits, at most %d.** They wait for the project owner's yes." % (len(rows), len(rows), MOST), "",
       "One picture costs 1 credit. The credits above the count are for pictures that have to be drawn again.", "",
       "**Same look as before:** drawn with the same PixelLab tool, the same size (96 by 96) and the same style sentence as the icons the game has now. The first four are compared with the old ones before the rest are drawn.", "",
       "**Not in this list:** the 45 monster drops and gathered things. Codex paints those; they are what the crafted pieces here are made of. The %d pieces above level 30 the game already has keep their pictures." % sum(i["type"] == "gear" and i["level"] > 30 for i in have.values()), "",
       "| Group | Items |", "|---|---|"] + ["| %s | %d |" % (g[0], len(g[2])) for g in GROUPS] + ["| **All together** | **%d** |" % len(rows), ""]
for title, text, items in GROUPS:
    out += ["## " + title, "", text, "", "| Level | Name | Kind | Tier | What it does | On the picture |", "|---|---|---|---|---|---|"]
    out += ["| %d | **%s** | %s | %s | %s | %s |" % (r[3], r[1], r[2], r[4] or "–", r[5], (r[6][0].upper() + r[6][1:]).replace(NONE, "")) for r in sorted(items, key=lambda r: r[3])] + [""]
open(os.path.join(ROOT, "docs", "KINGDOM_ITEMS.md"), "w").write("\n".join(out))
print(len(rows), "items, at most", MOST)
