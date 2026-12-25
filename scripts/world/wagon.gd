class_name Wagon
extends Node2D
## A covered wagon with its horse in front, seen from the side. It rolls along a road
## to the right or to the left, stands, or opens its side as a shop.

const ART := "res://assets/environments/kingdom/props/trader_"
const CART := 1.85  # how much larger than one sixty-fourth of its picture
const HORSE := 1.55

var rolling := false:
	set(v):
		if v != rolling:
			rolling = v
			_show()
var is_shop := false:
	set(v):
		is_shop = v
		_show()
var harnessed := true:  # the horse is before the wagon
	set(v):
		harnessed = v
		_horse.visible = v
var _cart := Sprite2D.new()
var _horse := Sprite2D.new()
var _t := 0.0


func _init() -> void:
	for s: Sprite2D in [_cart, _horse]:
		s.centered = false
		Hd.fit(s)
		add_child(s)
	_cart.scale *= CART
	_horse.scale *= HORSE
	_show()


func _show() -> void:
	_cart.texture = load(ART + ("wagon_shop" if is_shop else "wagon_rolls" if rolling else "wagon_stands") + ".png")
	_cart.hframes = 8 if rolling and not is_shop else 1
	_cart.frame = 0
	_foot(_cart, -34.0, 24.0 if rolling and not is_shop else 0.0)
	_horse.texture = load(ART + ("horse_walks" if rolling else "horse_stands") + ".png")
	_horse.hframes = 8
	_horse.frame = 0
	_foot(_horse, 56.0, 0.0)


## Puts the picture with its feet on the ground, `x` before or behind the middle.
func _foot(s: Sprite2D, x: float, under: float) -> void:
	var used := Rect2i(0, 0, s.texture.get_width() / s.hframes, s.texture.get_height())
	s.offset = Vector2(x / s.scale.x - used.size.x / 2.0, -used.size.y + under)


## 1 to the right, -1 to the left.
func face(way: float) -> void:
	scale.x = signf(way) if way != 0.0 else scale.x


func _process(delta: float) -> void:
	_t += delta
	_horse.frame = int(_t * (9.0 if rolling else 6.0)) % 8 if rolling or fmod(_t, 7.0) > 5.6 else 0
	if _cart.hframes == 8:
		_cart.frame = int(_t * 9.0) % 8
