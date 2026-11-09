class_name TrainingDummy
extends StaticBody2D

## A straw dummy on a post, for the drills on the Lasta (LastaTraining). It is
## in the "damageable" group and on the enemies' collision layer, so swords and
## arrows hit it like an enemy, but it is not an Enemy: companions never attack
## it (GameWorld.nearest_hostile only looks for Enemy nodes) and it never goes
## down. Each hit shows the damage over it and emits `hit`.
##
## For Davor's timing drill it can be "open" (set_open): it glows gold while
## the player is meant to strike.

signal hit(amount: int)

const STRAW := Color("d9b56a")
const STRAW_DARK := Color("a9843f")
const WOOD := Color("7a5438")
const INK := Color("1c1730")
const OPEN_GLOW := Color(1.0, 0.86, 0.35)

var _body: Node2D
var _sack: Polygon2D
var _open := false

func _ready() -> void:
	add_to_group("damageable")
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(10, 8)
	shape.shape = box
	shape.position = Vector2(0, -4)
	add_child(shape)
	_body = Node2D.new()
	add_child(_body)
	# The post, the cross bar for arms, the sack with a rope belt and a head.
	_body.add_child(_poly([Vector2(-1, 0), Vector2(1, 0), Vector2(1, -26), Vector2(-1, -26)], WOOD))
	_body.add_child(_poly([Vector2(-10, -19), Vector2(10, -19), Vector2(10, -17), Vector2(-10, -17)], WOOD))
	_sack = _poly([Vector2(-6, -6), Vector2(6, -6), Vector2(7, -14), Vector2(5, -21), Vector2(-5, -21), Vector2(-7, -14)], STRAW)
	_body.add_child(_sack)
	_body.add_child(_poly([Vector2(-7, -12), Vector2(7, -12), Vector2(7, -11), Vector2(-7, -11)], STRAW_DARK))
	_body.add_child(_poly([Vector2(-4, -21), Vector2(4, -21), Vector2(4, -28), Vector2(-4, -28)], STRAW))
	_body.add_child(_poly([Vector2(-2, -25), Vector2(-1, -25), Vector2(-1, -24), Vector2(-2, -24)], INK))
	_body.add_child(_poly([Vector2(1, -25), Vector2(2, -25), Vector2(2, -24), Vector2(1, -24)], INK))
	z_index = 100 + int(global_position.y)

func _poly(points: Array, color: Color) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.polygon = PackedVector2Array(points)
	polygon.color = color
	return polygon

func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if amount <= 0:
		return
	hit.emit(amount)
	_number(amount)
	# It rocks on its post.
	var tween := create_tween()
	tween.tween_property(_body, "rotation", 0.18 if randf() < 0.5 else -0.18, 0.05)
	tween.tween_property(_body, "rotation", 0.0, 0.18)

## While open, the sack glows gold: the moment to strike in Davor's drill.
func set_open(open: bool) -> void:
	_open = open
	_sack.color = OPEN_GLOW if open else STRAW

func is_open() -> bool:
	return _open

func _number(amount: int) -> void:
	var label := Label.new()
	label.text = str(amount)
	label.position = Vector2(-20, -42)
	label.size = Vector2(40, 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = 60
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("ffe680"))
	label.add_theme_color_override("font_shadow_color", INK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", -54.0, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tween.tween_callback(label.queue_free)
