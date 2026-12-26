class_name Art
extends RefCounted
## Art lookups. Painted images imported from Codex (assets/codex/, see
## tools/import_codex.py) are used when they exist; the code-drawn art otherwise.

const CODEX := "res://assets/codex/"


## The Codex image at `path` (for example "backgrounds/creation.png"), or null.
static func codex(path: String) -> Texture2D:
	return load(CODEX + path) as Texture2D if ResourceLoader.exists(CODEX + path) else null


static var _crests := {}
static var _signs := {}

const DRAWN := 96  # the item pictures from this size on are painted ones


static func item_icon(id: String) -> Texture2D:
	var path := "res://assets/ui/icons/item/%s.png" % id
	var own := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if own != null and own.get_width() >= DRAWN:
		return own
	var painted := codex("icons/%s.png" % id)
	return painted if painted != null else own


## Crests of the kingdom's lands, marks of what ails one, badges of the city and the guild.
## A sign of the map and its legend (tools/make_map_signs.py). Kept: see crest.
static func sign(id: String) -> Texture2D:
	if not _signs.has(id):
		_signs[id] = load("res://assets/ui/map/%s.png" % id)
	return _signs[id]


static func crest(id: String) -> Texture2D:
	if not _crests.has(id):  # kept, or it is gone before the map is painted
		_crests[id] = load("res://assets/ui/kingdom/crest_%s.png" % id)
	return _crests[id]


## Painted art is shrunk smoothly; code-drawn pixel art stays crisp.
static func filter_for(tex: Texture2D) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR if tex != null and (tex.resource_path.begins_with(CODEX) or tex.resource_path.contains("/ui/kingdom/") or tex.get_width() >= DRAWN) else CanvasItem.TEXTURE_FILTER_NEAREST


## The painted image for `path` if there is one, else the code-drawn assets/ui one.
static func ui(path: String) -> Texture2D:
	var painted := codex(path)
	return painted if painted != null else load("res://assets/ui/" + path) as Texture2D


static func skill_icon(id: String) -> Texture2D:
	var painted := codex("skills/%s.png" % id)
	return painted if painted != null else load("res://assets/ui/icons/ability/%s.png" % id) as Texture2D


static func trait_icon(id: String) -> Texture2D:
	var painted := codex("traits/%s.png" % id)
	return painted if painted != null else load("res://assets/ui/icons/trait/%s.png" % id) as Texture2D


## A stretchable Codex frame ("window", "button", ...), or null. `margin` is the
## border kept unstretched and `pad` the room left for content; `pad_y` and
## `margin_y` default to the same on both axes.
static func frame(name: String, margin := 14.0, pad := 14.0, pad_y := -1.0, margin_y := -1.0) -> StyleBoxTexture:
	var tex := codex("ui/%s.png" % name)
	if tex == null:
		return null
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.set_texture_margin_all(margin)
	box.set_content_margin_all(pad)
	if pad_y >= 0.0:
		box.content_margin_top = pad_y
		box.content_margin_bottom = pad_y
	if margin_y >= 0.0:
		box.texture_margin_top = margin_y
		box.texture_margin_bottom = margin_y
	return box
