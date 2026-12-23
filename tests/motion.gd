extends Node
## Walks the hero and reports what each frame costs and how evenly the picture
## moves. Run with a window: godot --path . res://tests/motion.tscn


func _ready() -> void:
	var stand_in := Node.new()
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	GameManager.reset_state()
	GameManager.character = CharacterFactory.create("Walk", GameData.default_appearance(), "warrior", ["brave", "determined"])
	CharacterFactory.grant_starting_kit()
	EventManager.set_flag(&"prologue_intro_seen")
	await SceneManager.change_scene(SceneManager.WORLD, 0.01)
	var world := get_tree().current_scene
	var p: Player = world.player
	p.position = Vector2(1500, 1290) if world.size.x > 1600 else p.position
	p.use_test_input = true
	p.test_input = Vector2.RIGHT
	for i in 90:
		await _frame()
	var script := 0.0
	var draws := 0.0
	var steps: Array[float] = []
	var offsets: Array[float] = []
	var last := 0.0
	var clock := Time.get_ticks_usec()
	for i in 240:
		if i == 120:
			p.test_input = Vector2.LEFT
		await _frame()
		var now := Time.get_ticks_usec()
		var x: float = world.camera.get_screen_center_position().x
		if i > 0 and (i < 115 or i > 160):
			steps.append(absf(x - last) / (float(now - clock) / 1000000.0))
		offsets.append(absf(x - p.position.x))
		last = x
		clock = now
		script += Performance.get_monitor(Performance.TIME_PROCESS)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var mean := 0.0
	for s in steps:
		mean += s / steps.size()
	var spread := 0.0
	for s in steps:
		spread += (s - mean) * (s - mean) / steps.size()
	print("MOTION fps %d  process %.2f ms  draws %d  speed %.0f +- %.0f px/s  farthest from hero %.1f px" % [
		Engine.get_frames_per_second(), script / 240 * 1000, draws / 240, mean, sqrt(spread), offsets.max()])
	get_tree().quit()


func _frame() -> void:
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
