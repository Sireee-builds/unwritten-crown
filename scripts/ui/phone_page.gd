class_name PhonePage
extends Object
## What the game asks of the web page around it on a phone (web/shell.html):
## to say when the player leaves, and to lend its keyboard. Does nothing elsewhere.

static var _away: JavaScriptObject  # kept, or the page's callbacks go dead
static var _typed: JavaScriptObject


static func _page() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("phonePage") if OS.has_feature("web") else null


## Calls `what` when the page is hidden or the phone is turned upright.
static func on_away(what: Callable) -> void:
	var page := _page()
	if page != null:
		_away = JavaScriptBridge.create_callback(func(_args: Array) -> void:
			if what.is_valid():
				what.call()
				JavaScriptBridge.force_fs_sync())
		page.onAway(_away)


## Phones open their keyboard only for a real field on the page that is tapped
## itself. So one lies, unseen, exactly over `edit`, and passes on what is typed.
static func lend_keyboard(edit: LineEdit) -> void:
	var page := _page()
	if page == null:
		return
	_typed = JavaScriptBridge.create_callback(func(args: Array) -> void:
		if is_instance_valid(edit):
			edit.text = str(args[0]).left(edit.max_length)
			edit.text_changed.emit(edit.text))
	page.onTyped(_typed)
	edit.tree_exiting.connect(func() -> void: page.hideField())
	var follow := Timer.new()
	follow.wait_time = 0.2
	follow.autostart = true
	follow.timeout.connect(func() -> void:
		if not InputManager.touch or not edit.is_visible_in_tree():
			page.hideField()
			return
		var at := edit.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, edit.size)
		var all := edit.get_viewport_rect().size
		page.showField(at.position.x / all.x, at.position.y / all.y, at.size.x / all.x, at.size.y / all.y, edit.text, edit.max_length))
	edit.add_child(follow)
