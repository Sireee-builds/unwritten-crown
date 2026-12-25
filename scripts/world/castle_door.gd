class_name CastleDoor
extends Sprite2D
## A door at the far end of a castle hallway. It swings open when the hero comes near
## and shuts behind them. Pictures: tools/make_castle_doors.py.

const FRAMES := 8
const NEAR := 58.0
const TIME := 0.3

var world: Node
var foot := Vector2.ZERO  # where one walks through
var open := 0.0


static func create(w: Node, picture: Texture2D, at: Vector2, step: Vector2) -> CastleDoor:
	var d := CastleDoor.new()
	d.world = w
	d.texture = picture
	d.hframes = FRAMES
	d.centered = false
	d.position = at
	d.foot = step
	d.z_index = -10
	Hd.fit(d)
	return d


func _process(delta: float) -> void:
	if world.indoors == "" or world.player == null:
		open = 0.0
		return
	var near: bool = world.player.position.distance_to(foot) < NEAR
	if near and open == 0.0:
		AudioManager.play_sfx(&"gate", 0.05)
	open = move_toward(open, 1.0 if near else 0.0, delta / TIME)
	frame = roundi(open * (FRAMES - 1))
