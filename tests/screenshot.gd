extends Node
## Opens a scene, waits, and saves a screenshot. Needs a real display
## (not --headless). Example:
##   godot --path . res://tests/screenshot.tscn -- \
##       --scene=res://scenes/main_menu/main_menu.tscn --out=/tmp/menu.png --wait=2.5
## Optional: --focus=<unique node name> to focus a control before capture.


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	var scene_path: String = args.get("scene", SceneManager.MAIN_MENU)
	var out: String = args.get("out", "user://screenshot.png")
	var wait := float(args.get("wait", "2.0"))
	var stand_in := Node.new()
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	await SceneManager.change_scene(scene_path, 0.01)
	if args.has("focus"):
		var target := get_tree().current_scene.get_node_or_null("%" + args.focus) as Control
		if target:
			target.grab_focus()
	await get_tree().create_timer(wait).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("saved ", out, " ", img.get_size())
	get_tree().quit()
