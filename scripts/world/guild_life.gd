class_name GuildLife
extends Node
## The eight adventurers of the guild.

const PATH := "res://data/npcs/guild.json"


static func people() -> Dictionary:
	return GameData.load_json(PATH).people


static func name_of(id: String) -> String:
	return str(people().get(id, {}).get("name", id.capitalize()))
