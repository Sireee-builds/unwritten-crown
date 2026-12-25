class_name GameParts
extends Object
## On the web the game comes in three downloads: the title and the making of a hero
## first; then the world, while the player is busy with those; and last, during the
## game, the clothes of grown heroes, which only heroes near level 20 wait for
## (tools/pack_vercel.py, web/parts.js). Everywhere else all is there from the start.

const WORLD := ["restOfGame", "/world.pck"]
const GROWN := ["grownLooks", "/grown.pck"]
const NEARLY_GROWN := 18  # from this level on nobody enters the world without them

static var _there := {}


static func _page(lot: Array) -> JavaScriptObject:
	return JavaScriptBridge.get_interface(lot[0]) if OS.has_feature("web") else null


## Whether this lot has come, and opens it the first time.
static func _has(lot: Array) -> bool:
	if not _there.get(lot[0], false):
		var page := _page(lot)
		_there[lot[0]] = page == null or (page.ready and ProjectSettings.load_resource_pack(lot[1], false))
	return _there[lot[0]]


static func grown_there() -> bool:
	if _has(GROWN):
		return true
	if _page(GROWN).failed:
		_page(GROWN).start()
	return false


## What has to be there before the world opens for this hero.
static func _wanted() -> Array:
	return [WORLD, GROWN] if int(GameManager.character.get("level", 1)) >= NEARLY_GROWN else [WORLD]


## True until all that is wanted is there and opened.
static func missing() -> bool:
	return not _wanted().all(_has)


## Bytes that have come in, and all there are.
static func progress() -> Vector2:
	var sum := Vector2.ZERO
	for lot in _wanted():
		var page := _page(lot)
		sum += Vector2(page.got, page.total) if page != null else Vector2.ONE
	return sum


static func failed() -> bool:
	return _wanted().any(func(lot: Array) -> bool: return _page(lot) != null and _page(lot).failed)


## The game was updated after this page was opened, and only a fresh page has the new one.
static func outdated() -> bool:
	return _wanted().any(func(lot: Array) -> bool: return _page(lot) != null and _page(lot).outdated)


static func try_again() -> void:
	if outdated():
		JavaScriptBridge.eval("window.location.reload()", true)
		return
	for lot in _wanted():
		if _page(lot).failed:
			_page(lot).start()
