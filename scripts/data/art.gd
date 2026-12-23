class_name Art
extends RefCounted
## Art lookups. Painted images imported from Codex (assets/codex/, see
## tools/import_codex.py) are used when they exist; the code-drawn art otherwise.

const CODEX := "res://assets/codex/"


## The Codex image at `path` (for example "backgrounds/creation.png"), or null.
static func codex(path: String) -> Texture2D:
	return load(CODEX + path) as Texture2D if ResourceLoader.exists(CODEX + path) else null


static func item_icon(id: String) -> Texture2D:
	var painted := codex("icons/%s.png" % id)
	return painted if painted != null else load("res://assets/ui/icons/item/%s.png" % id) as Texture2D


## Painted art is shrunk smoothly; code-drawn pixel art stays crisp.
static func filter_for(tex: Texture2D) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR if tex != null and tex.resource_path.begins_with(CODEX) else CanvasItem.TEXTURE_FILTER_NEAREST


## The painted image for `path` if there is one, else the code-drawn assets/ui one.
static func ui(path: String) -> Texture2D:
	var painted := codex(path)
	return painted if painted != null else load("res://assets/ui/" + path) as Texture2D


## A stretchable frame from Codex ("panel", "slot", "card"), or null.
static func frame(name: String, margin := 14.0, pad := 14.0) -> StyleBoxTexture:
	var tex := codex("ui/%s.png" % name)
	if tex == null:
		return null
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.set_texture_margin_all(margin)
	box.set_content_margin_all(pad)
	return box
