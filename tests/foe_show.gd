extends Node
## Lets monsters of the kingdom walk, make each of their moves and fall in the real map, and
## puts pictures of it on one sheet each. For looking at, not a test.
##   xvfb-run godot --fixed-fps 60 --path . res://tests/foe_show.tscn -- --out=DIR NAME…

const SMALL := Vector2i(270, 216)

var world: Node
var out := "user://"
var _row: Array = []


func _ready() -> void:
	var names: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=") + "/"
		else:
			names.append(a)
	ShotSetups.new()._teen()
	GameManager.character["level"] = 60
	EventManager.set_flag(&"seen_valedorn")
	GameManager.character["position"] = [1500, 4830]
	GameManager.character["map"] = "kingdom"
	TimeManager.minute_of_day = 720
	world = load("res://scenes/maps/kingdom/kingdom.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().create_timer(0.5).timeout
	world.foes.process_mode = Node.PROCESS_MODE_DISABLED
	world.hud.visible = false
	world.player.died.disconnect(world._on_player_died)
	for n: String in names:
		await _show_one(n)
	get_tree().quit()


func _hero_stays(at: Vector2) -> void:
	world.player.position = at
	if not world.player.is_alive():
		world.player.revive()
	world.player.heal(99999)


func _show_one(id: String) -> void:
	var rows: Array = []
	var d := GameData.enemy(id)
	var at := Vector2(1500, 4800)
	for i in range(-1, d.moves.size() + 1):
		for e in get_tree().get_nodes_in_group("enemies"):
			e.free()
		for f in world.fx_layer.get_children():
			f.free()
		var far := 90.0
		if i >= 0 and i < d.moves.size():
			far = clampf(float(d.moves[i].range[1]) * 0.75, 30.0, 170.0)
		var left := i % 2 == 1
		_hero_stays(at + Vector2(-far if left else far, 0))
		var e: Enemy = world.spawn_enemy(id, int(d.level[1]), at, Rect2(at - Vector2(200, 200), Vector2(400, 400)))
		e._attack_dir = Vector2.LEFT if left else Vector2.RIGHT
		e._facing = -1.0 if left else 1.0
		_row = []
		if i == -1:  # walks
			_hero_stays(at + Vector2(260, 0))
			world.camera.position = at
			if e is Boss:
				e.engaged = true
			e._set_state(Enemy.State.CHASE)
			await _pictures(8, 0.1, e)
		elif i == d.moves.size():
			e.hp = 1
			e.take_hit(5000, false, at + Vector2(20, 0))
			await _pictures(8, 0.24, e)
		else:
			if e is Boss:
				e.engaged = true
			e.blows.stage = 2
			e.blows.use(i)
			e._set_state(Enemy.State.WINDUP)
			e.blows.begin()
			var time: float = e.blows.windup()
			await _pictures(8, (time + (1.5 if e.blows.now.kind in ["rain", "field"] else 0.75)) / 8.0, e)
		rows.append(_row)
	var sheet := Image.create(SMALL.x * 8, SMALL.y * rows.size(), false, Image.FORMAT_RGB8)
	for y in rows.size():
		for x in rows[y].size():
			sheet.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, SMALL), Vector2i(x, y) * SMALL)
	sheet.save_png(out + id + ".png")
	print(id, " ", rows.size())


func _pictures(count: int, every: float, e: Enemy) -> void:
	var where := e.global_position
	var side := clampf(float(e.data.tall) * 5.0, 270.0, 500.0)
	var CUT := Vector2i(int(side), int(side * 0.8))
	for i in count:
		for f in maxi(1, int(round(every * 60.0))):
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var p: Vector2 = world.get_viewport().get_canvas_transform() * where + Vector2(0, -50)
		var cut := im.get_region(Rect2i(Vector2i(p) - CUT / 2, CUT).intersection(Rect2i(Vector2i.ZERO, im.get_size())))
		cut.convert(Image.FORMAT_RGB8)
		cut.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
		_row.append(cut)
		RenderingServer.render_loop_enabled = false  # only what is kept is drawn
