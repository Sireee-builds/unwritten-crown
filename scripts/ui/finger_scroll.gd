class_name FingerScroll
extends Node
## Lists follow a finger that is drawn over them, and glide on when it lifts.
## Godot does this only where no button is in the way, and our lists are all
## buttons. A press that turns into a scroll does not choose anything.

const FROM := 12.0  # a finger never quite holds still
const SLOWS := 5.0  # how soon the glide dies away

var _finger := -1
var _start := Vector2.ZERO
var _list: ScrollContainer
var _moving := false
var _at := 0.0  # exact place: the list itself counts in whole pixels
var _speed := 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
			_start = event.position
			_list = _list_at(get_tree().root, event.position)
			_moving = false
			_speed = 0.0
		elif not event.pressed and event.index == _finger:
			_finger = -1
	elif event is InputEventScreenDrag and event.index == _finger and is_instance_valid(_list):
		if not _moving and absf(event.position.y - _start.y) > FROM:
			_moving = true
			_at = _list.scroll_vertical
			_list.scroll_deadzone = 1 << 20  # it must not scroll by itself as well
			_forget_press(_list)
		if _moving:
			_at -= event.relative.y
			_speed = -event.velocity.y
			_put()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _finger != -1 or not _moving:
		return
	if not is_instance_valid(_list) or absf(_speed) < 20.0:
		_moving = false
		return
	_at += _speed * delta
	_speed *= exp(-SLOWS * delta)
	_put()


func _put() -> void:
	var bar := _list.get_v_scroll_bar()
	_at = clampf(_at, 0.0, maxf(0.0, bar.max_value - bar.page))
	_list.scroll_vertical = roundi(_at)


## The list under a finger: the one drawn last, on top of the others.
func _list_at(from: Node, at: Vector2) -> ScrollContainer:
	for i in range(from.get_child_count() - 1, -1, -1):
		var c := from.get_child(i)
		if c is CanvasItem and not c.visible:
			continue
		var found := _list_at(c, at)
		if found != null:
			return found
	if from is ScrollContainer and from.is_visible_in_tree() and from.get_global_rect().has_point(at):
		return from
	return null


## Lets go of the button under the finger without pressing it.
func _forget_press(from: Node) -> void:
	for c in from.get_children():
		if c is BaseButton and c.is_visible_in_tree() and not c.disabled and c.get_global_rect().has_point(_start):
			c.disabled = true
			c.set_deferred("disabled", false)
		_forget_press(c)
