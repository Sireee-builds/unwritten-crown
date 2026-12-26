class_name GameParts
extends Object
## On the web the game comes in three downloads: the title and the making of a hero
## first; then the world, while the player is busy with those; and last, during the
## game, the clothes of grown heroes, which only heroes near level 20 wait for, and
## the kingdom of Valedorn, for whoever travels there, with its monsters after it
## and then the adventurers of the guild
## (tools/pack_vercel.py, web/parts.js). Everywhere else all is there from the start.

const WORLD := ["restOfGame", "/world.pck"]
const GROWN := ["grownLooks", "/grown.pck"]
const KINGDOM := ["kingdom", "/kingdom.pck"]
const FOES := ["kingdomFoes", "/foes.pck"]
const GUILD := ["kingdomGuild", "/guild.pck"]
const NEARLY_GROWN := 18  # from this level on nobody enters the world without them

static var _there := {}


static func _page(lot: Array) -> JavaScriptObject:
	return JavaScriptBridge.get_interface(lot[0]) if OS.has_feature("web") else null


## Whether this lot has come, and opens it the first time.
static func _has(lot: Array) -> bool:
	if not _there.get(lot[0], false):
		var page := _page(lot)
		_there[lot[0]] = page == null or (page.ready and ProjectSettings.load_resource_pack(lot[1], false))
		if page != null and lot == KINGDOM:
			fetch_kingdom()
	return _there[lot[0]]


## The kingdom comes only when somebody goes there; it begins on the way to the border.
static func fetch_kingdom() -> void:
	var page := _page(KINGDOM)
	if page != null and not page.busy and not page.ready and not page.failed and not page.outdated:
		page.start()


static func grown_there() -> bool:
	return _come_later(GROWN)


## Whether pictures of the kingdom can be shown already; it fetches nothing.
static func kingdom_there() -> bool:
	return _there.get(KINGDOM[0], false) or _page(KINGDOM) == null


## The kingdom opens without its monsters; they wake when their pictures have come.
static func foes_there() -> bool:
	return _come_later(FOES)


## The eight adventurers come last. In Ashbrook only somebody who has hired one asks for them.
static func guild_there() -> bool:
	var page := _page(GUILD)
	if page != null and not page.busy and not page.ready and not page.failed and not page.outdated:
		page.start()
	return _come_later(GUILD)


static func _come_later(lot: Array) -> bool:
	if _has(lot):
		return true
	if _page(lot).failed:
		_page(lot).start()
	return false


## What has to be there before the world opens for this hero.
static func _wanted() -> Array:
	var out := [WORLD, GROWN] if int(GameManager.character.get("level", 1)) >= NEARLY_GROWN else [WORLD]
	if GameManager.character.get("map", "") == "kingdom":
		if GROWN not in out:  # with the people who also come to Ashbrook
			out.append(GROWN)
		out.append(KINGDOM)
	return out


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
