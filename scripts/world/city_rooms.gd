class_name CityRooms
extends RefCounted
## The rooms one can go into in Valedorn: seven shops and halls, and the castle around
## its long hallway. Written like Interiors.ROOMS. New here:
##   size, top    a room that is larger than the others, and where its back wall ends
##   ways         other rooms one walks on to: where the opening is, and where one stands
##                on coming back out of it
##                The first five stand right against it (JOIN), so one sees into them and
##                walks over; behind the last two are stairs
##   back         the room that the door in the bottom wall leads to, instead of outside
##   folk         who is there when the hero comes in, if they are at home: [place, facing]
##   guests       places for whoever is visiting

const HALL := Vector2(320, 640)
## Where the first five rooms stand, seen from the corner of the hallway: ahead, and two on each side.
const JOIN := [Vector2(-64, -288), Vector2(-448, 27), Vector2(320, 27), Vector2(-448, 315), Vector2(320, 315)]
const OPENINGS := [Vector2(262, 293), Vector2(463, 494)]  # in both side walls, from y to y
const HALL_WAYS := [Rect2(118, 60, 84, 54), Rect2(-20, 262, 34, 31), Rect2(306, 262, 34, 31), Rect2(-20, 463, 34, 31), Rect2(306, 463, 34, 31), Rect2(26, 60, 44, 54), Rect2(250, 60, 44, 54)]
const HALL_BACK := [Vector2(160, 142), Vector2(44, 282), Vector2(276, 282), Vector2(44, 484), Vector2(276, 484), Vector2(48, 142), Vector2(272, 142)]

const ROOMS := {
	"forge": {"title": "The Great Forge", "art": "forge", "hearth": Vector2(144, 86), "fire": ["forge_fire", 144, 93, 2.0], "items": [
		["workbench", 340, 158], ["quench_tub", 214, 146], ["weapon_rack", 410, 230], ["armor_stand", 30, 186], ["armor_stand", 30, 246],
		["workbench", 104, 236], ["sacks", 408, 274], ["bucket", 84, 134]],
		"folk": {"master_smith": [Vector2(270, 172), "down"]}, "spots": [["forge", Vector2(340, 170)]]},
	"potions": {"title": "Fenwick's Potions", "art": "shop", "hearth": Vector2.ZERO, "items": [
		["rug_green", 224, 236], ["shop_counter", 224, 178], ["alchemy_table", 62, 166], ["alchemy_table", 386, 166], ["cooking_pot", 398, 262],
		["cooking_pot", 350, 270], ["plant_pot", 28, 262], ["plant_pot", 58, 270], ["candle_stand", 136, 130], ["candle_stand", 312, 130]],
		"folk": {"potion_seller": [Vector2(224, 148), "down"]}, "spots": [["potions", Vector2(224, 190)]]},
	"robes": {"title": "Duvall's Robes", "art": "house_tile", "hearth": Vector2.ZERO, "items": [
		["rug_red", 224, 236], ["shop_counter", 224, 178], ["cloth_rolls", 50, 138], ["loom", 398, 142], ["wardrobe", 122, 132], ["wardrobe", 326, 132],
		["robe_stand", 34, 222], ["robe_stand", 84, 254], ["robe_stand", 414, 222], ["robe_stand", 364, 254]],
		"folk": {"robe_maker": [Vector2(224, 148), "down"]}, "spots": [["robes", Vector2(224, 190)]]},
	"jewels": {"title": "Bellandi's Jewels", "art": "gallery", "hearth": Vector2.ZERO, "items": [
		["painting_queen", 139, 78, "wall"], ["painting_king", 310, 78, "wall"], ["shop_counter", 224, 178], ["jewel_case", 66, 172], ["jewel_case", 382, 172], ["jewel_case", 84, 254],
		["jewel_case", 364, 254], ["candle_stand", 24, 132], ["candle_stand", 424, 132], ["candle_stand", 156, 134], ["candle_stand", 292, 134]],
		"folk": {"jeweller": [Vector2(224, 148), "down"]}, "spots": [["jewels", Vector2(224, 190)]]},
	"books": {"title": "Quill's Spellbooks", "art": "books", "hearth": Vector2.ZERO, "items": [
		["shop_counter", 224, 178], ["bookshelf", 40, 164], ["bookshelf", 408, 164], ["book_stand", 100, 206], ["book_stand", 348, 206],
		["map_table", 78, 266], ["bookshelf", 412, 254], ["candle_stand", 146, 134], ["candle_stand", 302, 134], ["stool", 132, 266]],
		"folk": {"spellbook_keeper": [Vector2(224, 148), "down"]}, "spots": [["books", Vector2(224, 190)]]},
	"tavern": {"title": "The Gilded Goose", "art": "tavern", "hearth": Vector2(227, 96), "fire": ["log_fire", 227, 107, 1.5], "items": [
		["tavern_bar", 352, 178], ["table", 72, 184], ["stool", 26, 188], ["stool", 118, 188], ["table", 150, 246], ["stool", 104, 250],
		["stool", 196, 250], ["table", 370, 252], ["stool", 324, 256], ["stool", 416, 256], ["sacks", 34, 268]],
		"folk": {"tavern_keeper": [Vector2(256, 160), "down"], "prisoner_knight": [Vector2(118, 206), "down"], "prisoner_thief": [Vector2(312, 160), "down"]}, "guests": [[Vector2(72, 200), "up"], [Vector2(150, 262), "up"], [Vector2(290, 206), "right"], [Vector2(370, 268), "up"], [Vector2(196, 150), "up"], [Vector2(44, 230), "right"]],
		"spots": [["tavern", Vector2(352, 192)], ["inn", Vector2(256, 180)]]},
	"guild": {"title": "The Adventurers Guild", "art": "guild", "hearth": Vector2.ZERO, "items": [
		["long_table", 100, 214], ["long_table", 348, 214], ["chair", 62, 172], ["chair", 104, 172], ["chair", 146, 172], ["chair", 306, 172], ["chair", 390, 172],
		["map_table", 80, 272], ["weapon_rack", 398, 274], ["armor_stand", 26, 142], ["armor_stand", 422, 142], ["candle_stand", 178, 134], ["candle_stand", 272, 134]],
		"spots": [["board", Vector2(300, 246)]], "folk": {"guild_master": [Vector2(224, 152), "down"], "guild_quests": [Vector2(100, 186), "down"], "guild_hiring": [Vector2(348, 186), "down"]}, "guests": [[Vector2(60, 236), "up"], [Vector2(348, 236), "up"]]},
	# --- the hero's own house: as it was bought, repaired, and made fine (OwnHouse)
	"own_1": {"title": "Your House", "art": "own_1", "hearth": Vector2.ZERO, "items": [
		["bed", 46, 190], ["storage_trunk", 398, 150], ["table", 324, 186], ["stool", 276, 190], ["bucket", 160, 136], ["sacks", 40, 268]],
		"spots": [["own_bed", Vector2(84, 180)], ["trunk", Vector2(398, 160)], ["desk", Vector2(324, 194)]]},
	"own_2": {"title": "Your House", "art": "own_2", "hearth": Vector2(225, 82), "fire": ["log_fire", 225, 87, 1.0], "items": [
		["rug_green", 224, 230], ["bed_fine", 54, 208], ["bookshelf", 126, 134], ["arm_chair", 166, 170], ["mage_desk", 316, 166], ["storage_trunk", 404, 150], ["table", 372, 254],
		["stool", 320, 258], ["plant_pot", 30, 266]],
		"spots": [["own_bed", Vector2(98, 196)], ["trunk", Vector2(404, 160)], ["desk", Vector2(316, 176)]]},
	"own_3": {"title": "Your House", "art": "own_3", "hearth": Vector2(225, 82), "fire": ["log_fire", 225, 87, 1.0], "items": [
		["rug_red", 224, 230], ["trophy_shelf", 358, 83, "wall"], ["bed_fine", 54, 208], ["bookshelf", 126, 134], ["arm_chair", 166, 170], ["arm_chair", 284, 170], ["mage_desk", 384, 206], ["storage_trunk", 372, 146],
		["candle_stand", 316, 138], ["candle_stand", 426, 138], ["long_table", 352, 270], ["plant_pot", 26, 268], ["plant_pot", 86, 272]],
		"spots": [["own_bed", Vector2(98, 196)], ["trunk", Vector2(372, 156)], ["desk", Vector2(384, 216)], ["trophies", Vector2(336, 122)]]},
	# --- the castle
	"castle": {"title": "The Royal Castle", "art": "", "picture": "castle_hall", "hearth": Vector2.ZERO, "size": HALL, "top": 118.0, "items": [],
		"ways": ["throne", "war", "chapel", "barracks", "treasury", "upstairs", "cells"], "folk": {"royal_guard_a": [Vector2(108, 150), "down"], "royal_guard_b": [Vector2(212, 150), "down"], "castle_maid": [Vector2(238, 380), "left"],
		"royal_guard_c": [Vector2(108, 600), "down"], "royal_guard_d": [Vector2(212, 600), "down"]}},
	"upstairs": {"title": "The Upper Hallway", "art": "", "picture": "castle_hall_upper", "hearth": Vector2.ZERO, "size": HALL, "top": 118.0, "items": [["plant_pot", 40, 400], ["plant_pot", 280, 400], ["plant_pot", 40, 600], ["plant_pot", 280, 600]],
		"ways": ["royal_bed", "dining", "gallery", "library", "council", "castle", "castle"], "back": "castle"},
	"throne": {"title": "The Throne Room", "art": "throne", "hearth": Vector2.ZERO, "back": "castle", "items": [
		["kings_throne", 224, 138], ["candle_stand", 128, 160], ["candle_stand", 320, 160], ["armor_stand", 28, 138], ["armor_stand", 420, 138]],
		"folk": {"king": [Vector2(224, 150), "down"], "advisor": [Vector2(292, 176), "left"], "guard_captain": [Vector2(156, 176), "right"]}},
	"war": {"title": "The War Room", "art": "war", "hearth": Vector2.ZERO, "back": "castle", "items": [
		["war_table", 224, 210], ["chair", 130, 206], ["chair", 318, 206], ["weapon_rack", 44, 160], ["weapon_rack", 404, 160], ["candle_stand", 106, 144], ["candle_stand", 342, 144]]},
	"barracks": {"title": "The Guards' Room", "art": "barracks", "hearth": Vector2(224, 90), "back": "castle", "items": [
		["bunk_bed", 40, 190], ["bunk_bed", 40, 272], ["bunk_bed", 104, 190], ["bunk_bed", 408, 272], ["table", 224, 210], ["stool", 176, 214], ["stool", 272, 214], ["weapon_rack", 288, 152], ["armor_stand", 342, 150]]},
	"chapel": {"title": "The Royal Chapel", "art": "chapel", "hearth": Vector2.ZERO, "back": "castle", "items": [
		["chapel_altar", 224, 158], ["chapel_bench", 104, 194], ["chapel_bench", 344, 194], ["chapel_bench", 104, 234], ["chapel_bench", 344, 234], ["candle_stand", 154, 146], ["candle_stand", 294, 146]],
		"folk": {"castle_priest": [Vector2(224, 178), "down"]}},
	"treasury": {"title": "The Treasury", "art": "treasury", "hearth": Vector2.ZERO, "back": "castle", "items": [
		["crown_stand", 224, 192], ["gold_pile", 128, 276], ["gold_pile", 382, 160], ["gold_pile", 56, 236], ["gold_pile", 388, 250], ["jewel_case", 130, 150], ["jewel_case", 318, 150]]},
	"dining": {"title": "The Dining Hall", "art": "dining", "hearth": Vector2(224, 84), "fire": ["log_fire", 224, 92, 1.7], "back": "upstairs", "items": [
		["royal_table", 224, 212], ["elder_chair", 118, 210], ["elder_chair", 330, 210], ["cupboard", 40, 140], ["cupboard", 408, 140], ["plant_pot", 30, 264], ["plant_pot", 424, 216]],
		"folk": {"castle_cook": [Vector2(280, 156), "down"]}},
	"gallery": {"title": "The Long Gallery", "art": "gallery", "hearth": Vector2.ZERO, "back": "upstairs", "items": [
		["painting_king", 139, 78, "wall"], ["painting_turned", 310, 78, "wall"], ["armor_stand", 60, 150], ["armor_stand", 388, 150], ["crown_stand", 90, 236], ["chair", 366, 236], ["plant_pot", 26, 214], ["plant_pot", 418, 270]]},
	"royal_bed": {"title": "The King's Chamber", "art": "royal_bed", "hearth": Vector2(224, 100), "fire": ["log_fire", 224, 105, 0.9], "back": "upstairs", "items": [
		["royal_bed", 74, 214], ["wardrobe", 408, 146], ["map_table", 366, 232], ["chair", 312, 236], ["rug_red", 74, 268], ["candle_stand", 140, 142], ["bookshelf", 340, 136]]},
	"library": {"title": "The Royal Library", "art": "books", "hearth": Vector2.ZERO, "back": "upstairs", "items": [
		["long_table", 100, 212], ["long_table", 322, 264], ["chair", 100, 168], ["chair", 322, 222], ["book_stand", 224, 156], ["bookshelf", 36, 276], ["bookshelf", 414, 276], ["candle_stand", 160, 134], ["candle_stand", 288, 134]]},
	"council": {"title": "The Council Chamber", "art": "hall", "hearth": Vector2.ZERO, "back": "upstairs", "items": [
		["elder_chair", 224, 140], ["long_table", 110, 264], ["long_table", 344, 208], ["chair", 90, 220], ["chair", 130, 220], ["chair", 322, 164], ["chair", 362, 164], ["candle_stand", 168, 136], ["candle_stand", 280, 136], ["map_table", 372, 276]]},
	"cells": {"title": "The Castle Cells", "art": "cells", "hearth": Vector2.ZERO, "back": "castle", "items": [
		["cell_bars", 68, 176], ["cell_bars", 380, 176], ["straw_bed", 62, 138], ["straw_bed", 386, 138], ["bucket", 38, 150], ["table", 352, 254], ["stool", 302, 258]],
		"folk": {"prisoner_knight": [Vector2(97, 164), "down"], "prisoner_thief": [Vector2(351, 164), "down"], "advisor": [Vector2(351, 164), "down"]}},
}
