"""Everything the kingdom takes over from Greenfield, numbered in one row, and a
picture of it in the colours it would have there: docs/samples/kingdom_reuse_*.png.

    python3 tools/kingdom_reuse.py
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P, F, R, G, W, S, V = ("assets/environments/greenfield/props/", "assets/codex/furniture/", "assets/codex/interiors/", "assets/codex/ground/", "hero_source/kingdom_walls/", "assets/soldiers/", "hero_source/villagers_before/")
VILLAGER = (144, 122)  # one picture of a villager's sheet
PLAIN, ASH, SNOW, FEN, PALE = (1, 1, 1), (0.55, 0.48, 0.5), (1.1, 1.13, 1.22), (0.66, 0.85, 0.66), (1.2, 1.14, 1.34)

# title, colour the game gives it, folder, [(file, what it is there)]
REUSE = [
    ("Royal Fields", PLAIN, P, [
        ("windmill", "Windmill"), ("farmhouse", "Farmhouse"), ("cottage", "Farm cottage"), ("haystack", "Haystack"), ("scarecrow", "Scarecrow"), ("wheat_clump", "Wheat"), ("sunflowers", "Sunflowers"), ("beehives", "Beehives"),
        ("cart", "Harvest cart"), ("fence_h", "Fence"), ("fence_v", "Fence, side"), ("crop_cabbage", "Cabbages"), ("crop_turnip", "Turnips"), ("oak_0", "Oak"), ("oak_1", "Crooked oak"), ("oak_2", "Pale oak"), ("oak_olive", "Golden oak"),
        ("autumn_oak", "Red oak"), ("great_oak", "Great oak"), ("bush", "Bush"), ("bush_berry", "Berry bush"), ("log_pile", "Log pile"), ("signpost", "Signpost"), ("milestone", "Milestone"), ("shrine", "Roadside shrine"),
        ("hut_ruin_0", "Burnt farm, house 1"), ("hut_ruin_1", "Burnt farm, house 2"), ("wall_gate", "Bandits' hold: gate"), ("wall_h", "Bandits' hold: wall"), ("wall_v", "Bandits' hold: side wall"), ("wall_tower", "Bandits' hold: tower"),
        ("tent_0", "Bandit tent 1"), ("tent_1", "Bandit tent 2"), ("hunter_shelter", "Bandit lookout"), ("campfire", "Campfire"), ("cook_pot", "Cooking pot"), ("camp_loot", "Stolen goods")]),
    ("Ironridge", SNOW, P, [
        ("cliff_rock", "Mountain crag"), ("boulders", "Boulders"), ("rock", "Rock"), ("pine_0", "Green pine"), ("pine_1", "Bare pine"), ("pine_2", "Blue pine"), ("cave", "Cave"), ("den", "Wolf den"), ("fallen_log", "Fallen log"), ("stump", "Stump"),
        ("broken_wagon", "Broken wagon"), ("crate", "Crate"), ("barrel", "Barrel"), ("camp_gate", "Orc camp: gate"), ("camp_great_hut", "Orc camp: great hut"), ("camp_hut_a", "Orc camp: hut 1"), ("camp_hut_b", "Orc camp: hut 2"),
        ("camp_wall_h", "Orc camp: wall 1"), ("camp_wall_h2", "Orc camp: wall 2"), ("camp_wall_v", "Orc camp: side wall"), ("camp_watch", "Orc camp: watchtower"), ("camp_cage", "Orc camp: cage"), ("camp_drum", "Orc camp: war drum"),
        ("camp_skulls", "Orc camp: skulls"), ("totem", "Orc camp: totem"), ("spikes", "Orc camp: spikes"), ("goblin_rack", "Orc camp: weapons"), ("goblin_banner", "Orc camp: banner"), ("camp_throne", "Troll Chief's throne")]),
    ("Shadowfen", FEN, P, [
        ("willow", "Willow"), ("dead_tree", "Dead tree"), ("reeds", "Reeds"), ("lily_pad", "Lily pad"), ("lily_flower", "Lily flower"), ("giant_mushrooms", "Giant mushrooms"), ("mushrooms", "Mushrooms"), ("ferns", "Ferns"), ("thorns", "Thorns"),
        ("giant_log", "Rotten log"), ("graves", "Graves"), ("fishing_hut", "Witch's hut"), ("dock", "Wooden walkway"), ("altar", "Wraith's altar"), ("ruin_arch", "Temple arch"), ("pillar", "Temple column"), ("shore_rocks", "Shore rocks")]),
    ("The Scorchlands", ASH, P, [
        ("dead_tree", "Burnt tree"), ("boulders", "Black boulders"), ("rock", "Black rock"), ("cave", "Fire cavern"), ("bones", "Bones"), ("ruin_tower", "Fortress tower"), ("ruin_wall", "Fortress wall"), ("ruin_arch", "Fortress gate"), ("thorns", "Burnt thorns")]),
    ("Forgotten Crownlands", PALE, P, [
        ("pillar", "White column"), ("pillar_short", "Broken column"), ("standing_stone", "Standing stone"), ("ruin_arch", "White arch"), ("ruin_wall", "White ruined wall"), ("ruin_tower", "White ruined tower"), ("altar", "Crown altar"),
        ("dead_tree", "Pale dead tree"), ("bones", "Old bones"), ("graves", "Soldiers' graves"), ("broken_wagon", "Battlefield wagon")]),
    ("The city", PLAIN, W, [("p_gate", "City gate"), ("p_wallall", "City wall"), ("p_side", "City wall, side"), ("p_tower", "City tower")]),
    ("The city", PLAIN, P, [
        ("house_tile", "House, red roof"), ("house_stone", "House, straw roof"), ("cottage", "Small house"), ("forge", "The great forge"), ("hall", "The church"), ("stall_red", "Market stall 1"), ("stall_slate", "Market stall 2"), ("lamp", "Street lamp"),
        ("well", "Well"), ("bench", "Bench"), ("flower_box", "Flower box"), ("notice_board", "Notice board"), ("signpost", "Signpost"), ("barrel", "Barrel"), ("crate", "Crate"), ("anvil", "Anvil"), ("furnace", "Furnace"),
        ("blooms_0", "Flowers 1"), ("blooms_1", "Flowers 2"), ("blooms_2", "Flowers 3"), ("blooms_3", "Flowers 4"), ("foxgloves", "Foxgloves"), ("chest", "Treasure chest")]),
    ("People in the city", PLAIN, S, [("sword", "Royal swordsman"), ("guard", "Royal guard"), ("rider", "Royal rider")]),
    ("People in the city", PLAIN, V, [("villager_1", "Townswoman 1"), ("villager_2", "Townsman"), ("villager_3", "Townswoman 2")]),
    ("Rooms", PLAIN, R, [
        ("room_forge", "The great forge"), ("room_shop", "Robe maker, jeweller, potions"), ("room_home", "House 1"), ("room_farmhouse", "House 2"), ("room_house_stone", "House 3"), ("room_house_tile", "Tavern bedroom"), ("room_hall", "Church"), ("room_lodge", "Hunter's house")]),
    ("Furniture", PLAIN, F, [
        ("bed", "Bed"), ("bed_double", "Double bed"), ("elder_chair", "Royal chair"), ("chair", "Chair"), ("stool", "Stool"), ("table", "Table"), ("long_table", "Long table"), ("map_table", "Map table"), ("bookshelf", "Bookshelf"), ("shop_shelf", "Shop shelf"),
        ("shop_counter", "Shop counter"), ("cupboard", "Cupboard"), ("wardrobe", "Wardrobe"), ("hearth", "Fireplace"), ("cooking_pot", "Big pot"), ("bucket", "Bucket"), ("quench_tub", "Water tub"), ("sacks", "Sacks"), ("workbench", "Workbench"),
        ("weapon_rack", "Weapon rack"), ("armor_stand", "Suit of armour"), ("loom", "Loom"), ("candle_stand", "Candle"), ("plant_pot", "Plant"), ("rug_red", "Red rug"), ("rug_green", "Green rug"), ("pelt_rug", "Bear rug"), ("trophy_antlers", "Antlers"),
        ("wall_banner", "Wall banner")]),
    ("Grounds", PLAIN, G, [
        ("cobble", "Old streets"), ("dirt_road", "Country roads"), ("wheat_field", "Wheat fields"), ("farm_soil", "Ploughed fields"), ("grass_meadow", "Fields' grass"), ("grass_forest", "Mountain forest floor"), ("grass_grove", "Swamp grass"),
        ("flagstone_ruin", "Temple and dungeon floor"), ("camp_dirt", "Orc camp"), ("rocky_ground", "Mountain paths"), ("sand_shore", "River bank"), ("water_deep", "Deep water"), ("water_shallow", "Shallow water")]),
]


# Numbers that get a new design instead; the others keep theirs.
GONE = {62, 65, 78, 108, 109, 110, 111, 113, 114, 130, 134, 135, 136, 173}


def numbered():
    """(title, [(number, file, what, folder, colour)]), the parts of one title together."""
    out, n = [], 0
    for title, colour, folder, things in REUSE:
        if not out or out[-1][0] != title:
            out.append((title, []))
        for name, what in things:
            n += 1
            if n in GONE:
                continue
            out[-1][1].append((n, name, what, folder, colour))
    return out


def picture(folder, name, colour):
    import numpy as np
    from PIL import Image
    im = Image.open(os.path.join(ROOT, folder, name + ".png")).convert("RGBA")
    if folder == S:
        im = im.crop((0, 0, *json.load(open(os.path.join(ROOT, "data/npcs/soldiers.json")))[name]["frame"]))
    elif folder == V:
        im = im.crop((0, 0, VILLAGER[0], VILLAGER[1]))
    elif folder == G:
        im = im.crop((0, 0, 512, 512))
    if im.getbbox():
        im = im.crop(im.getbbox())
    if colour != PLAIN:
        a = np.asarray(im, np.float32).copy()
        a[..., :3] = np.clip(a[..., :3] * np.array(colour, np.float32), 0, 255)
        im = Image.fromarray(a.astype("uint8"), "RGBA")
    return im


def main():
    from PIL import Image, ImageDraw, ImageFont
    font = lambda f, n: ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", f + ".woff2"), n)
    head, body, num = font("Cinzel-Bold", 44), font("Inter-SemiBold", 19), font("Inter-SemiBold", 20)
    COLS, C, H = 7, 224, 236
    pages = [("lands_1", ("Royal Fields", "Ironridge")), ("lands_2", ("Shadowfen", "The Scorchlands", "Forgotten Crownlands")), ("city", ("The city", "People in the city", "Rooms", "Grounds")), ("furniture", ("Furniture",))]
    groups = dict(numbered())
    for page, titles in pages:
        rows = sum(-(-len(groups[t]) // COLS) for t in titles)
        o = Image.new("RGB", (C * COLS + 40, rows * H + len(titles) * 84 + 20), (43, 45, 52))
        d = ImageDraw.Draw(o)
        y = 14
        for t in titles:
            d.text((26, y + 10), "%s: %d" % (t, len(groups[t])), font=head, fill=(226, 192, 124))
            y += 80
            for i, (n, name, what, folder, colour) in enumerate(groups[t]):
                x, top = 20 + i % COLS * C, y + i // COLS * H
                d.rounded_rectangle((x + 4, top + 2, x + C - 4, top + H - 6), 8, fill=(62, 65, 74))
                im = picture(folder, name, colour)
                k = min((C - 28) / im.width, (H - 66) / im.height, 2.0 if folder in (S, V) else 1.0)
                im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.NEAREST if k > 1 else Image.LANCZOS)
                o.paste(im, (x + (C - im.width) // 2, top + H - 40 - im.height), im)
                size = body
                while d.textlength(what, font=size) > C - 18:
                    size = font("Inter-SemiBold", size.size - 1)
                d.text((x + C // 2, top + H - 23), what, font=size, fill=(240, 238, 230), anchor="mm")
                d.rounded_rectangle((x + 8, top + 6, x + 48, top + 32), 6, fill=(24, 25, 30))
                d.text((x + 28, top + 19), str(n), font=num, fill=(226, 192, 124), anchor="mm")
            y += -(-len(groups[t]) // COLS) * H + 4
        o.save(os.path.join(ROOT, "docs", "samples", "kingdom_reuse_%s.png" % page), optimize=True)
        print(page, o.size)


if __name__ == "__main__":
    main()
