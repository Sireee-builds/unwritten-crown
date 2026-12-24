class_name WorldLoader
extends Object
## Loads what the world needs (data/loading.json, by tools/loading_lists.py) one
## thing at a time: a little whenever the player is quiet on the title or making
## a hero, and whatever is left behind the loading screen.

const LIST := "res://data/loading.json"

static var _paths := []
static var _done := 0
static var _held := []  # keeps what is loaded until the world has taken it


static func portion() -> float:
	return float(_done) / (_paths.size() + Ground.LAYERS) if not _paths.is_empty() else 0.0


## Loads the next thing. True when there is nothing left to load.
static func step() -> bool:
	if _paths.is_empty():
		_paths = JSON.parse_string(FileAccess.get_file_as_string(LIST)).world
	if _done < _paths.size():
		if ResourceLoader.exists(_paths[_done]):
			_held.append(load(_paths[_done]))
	elif _done < _paths.size() + Ground.LAYERS:
		Ground.prepare()
	else:
		return true
	_done += 1
	return false


## The world holds its own things now. Next time begins anew.
static func let_go() -> void:
	_held.clear()
	_done = 0
