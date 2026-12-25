class_name WorldLoader
extends Object
## Loads what the world needs (data/loading.json, by tools/loading_lists.py) one
## thing at a time: a little whenever the player is quiet on the title or making
## a hero, and whatever is left behind the loading screen.

const LIST := "res://data/loading.json"

static var _paths := []
static var _done := 0
static var _kingdom := false  # which map this is for
static var _held := []  # keeps what is loaded until the world has taken it


static func portion() -> float:
	return float(_done) / (_paths.size() + _paintings()) if not _paths.is_empty() else 0.0


static func _paintings() -> int:
	return int(GameData.world_map("kingdom").sources) + int(GameData.world_map("kingdom").fine) + 1 if _kingdom else Ground.LAYERS


## Loads the next thing. True when there is nothing left to load.
static func step() -> bool:
	var kingdom: bool = GameManager.character.get("map", "") == "kingdom"
	if _paths.is_empty() or kingdom != _kingdom:
		_kingdom = kingdom
		_done = 0
		_paths = JSON.parse_string(FileAccess.get_file_as_string(LIST)).world
		var left := "/greenfield/" if kingdom else "/kingdom/"
		_held = _held.filter(func(r: Resource) -> bool: return not r.resource_path.contains(left))
		if kingdom:
			Ground.drop()
			_paths = _paths.filter(func(p: String) -> bool: return not p.contains("/greenfield/"))
			var sprites: Dictionary = GameData.world_map("kingdom").sprites
			for name: String in sprites:
				_paths.append((KingdomThings.KING if sprites[name].king else KingdomThings.GREEN) + name + ".png")
	if _done < _paths.size():
		if ResourceLoader.exists(_paths[_done]):
			_held.append(load(_paths[_done]))
	elif _done < _paths.size() + _paintings():
		if _kingdom:
			KingdomGround.prepare(int(GameData.world_map("kingdom").sources), int(GameData.world_map("kingdom").fine))
		else:
			Ground.prepare()
	else:
		return true
	_done += 1
	return false


## The world holds its own things now. Next time begins anew.
static func let_go() -> void:
	_held.clear()
	_done = 0
