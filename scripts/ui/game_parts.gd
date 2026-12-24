class_name GameParts
extends Object
## On the web the game comes in two downloads: the title and the making of a hero
## first, then the world, while the player is busy with those (tools/pack_vercel.py,
## the page's restOfGame). Everywhere else the whole game is there from the start.

const FILE := "/world.pck"

static var _whole := false


static func _page() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("restOfGame") if OS.has_feature("web") else null


## True until the world is there and opened.
static func missing() -> bool:
	if _whole:
		return false
	var page := _page()
	if page != null and not (page.ready and ProjectSettings.load_resource_pack(FILE, false)):
		return true
	_whole = true
	return false


## Bytes that have come in, and all there are.
static func progress() -> Vector2:
	var page := _page()
	return Vector2(page.got, page.total) if page != null else Vector2.ONE


static func failed() -> bool:
	var page := _page()
	return page != null and page.failed


static func try_again() -> void:
	_page().start()
