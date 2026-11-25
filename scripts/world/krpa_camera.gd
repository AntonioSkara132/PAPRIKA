class_name DockCamera
extends StaticBody2D

## A dock camera on Krpa: a camera box on a pole, with a faint red cone on the
## ground showing what it sees. Sevina aims through these (SevinaBarrage).
##
## The node's position is the foot of the pole. The cone starts there and
## points at `look_point`, `view_length` long and `view_angle` wide (radians);
## sees(point) is true for a point inside it while the camera works.
##
## The party can break it, the way a TrainingDummy is hit: the camera is in
## "damageable" and on the enemies' collision layer (8), so the MC's sword
## (Player.nearest_damageable), arrows (Projectile), companions' blows and
## Opto's rings reach it. It is not an Enemy, so companions never pick it as a
## target on their own (GameWorld.nearest_hostile looks only for Enemy). Any
## hit breaks it. It is also in "interactable" with the prompt "Smash the
## camera" (Player._update_nearest_interactable / interact). A broken camera
## hangs crooked, sparks now and then, shows no cone and sees nothing.
##
## Saving: the world keeps the ids of broken cameras (broken_ids) and passes
## them back to restore() after a load; restore breaks them without emitting
## `broken`.

signal broken(camera_id: String)

const POLE_HEIGHT := 26.0
const CONE_Z := 40
const CONE_COLOR := Color(0.95, 0.2, 0.18, 0.13)
const CONE_EDGE := Color(0.95, 0.25, 0.2, 0.3)
const LED := Color(1.0, 0.18, 0.15)
const METAL := Color(0.42, 0.45, 0.52)
const METAL_DARK := Color(0.2, 0.21, 0.27)
const INK := Color(0.11, 0.09, 0.19)

var camera_id := ""
var look_point := Vector2.ZERO
var view_length := 170.0
var view_angle := deg_to_rad(46.0)
var interaction_text := "Smash the camera"
var working := true

var _cone: Node2D
var _elapsed := 0.0
var _next_spark := 0.0

## Places the camera with its pole foot at `at`, looking toward `look`.
## `angle_degrees` is the full width of the cone.
func setup(id: String, at: Vector2, look: Vector2, length: float = 170.0, angle_degrees: float = 46.0) -> void:
	camera_id = id
	name = "DockCamera_" + id
	global_position = at
	look_point = look
	view_length = length
	view_angle = deg_to_rad(angle_degrees)
	z_as_relative = false
	z_index = 100 + int(at.y)
	queue_redraw()
	if _cone != null:
		_cone.queue_redraw()

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(6, 14)
	shape.shape = box
	shape.position = Vector2(0, -7)
	add_child(shape)
	z_as_relative = false
	z_index = 100 + int(global_position.y)
	_cone = Cone.new()
	_cone.camera = self
	_cone.z_as_relative = false
	_cone.z_index = CONE_Z
	add_child(_cone)
	_sync_groups()

## The direction the camera looks, on the ground.
func view_direction() -> Vector2:
	var direction := look_point - global_position
	return direction.normalized() if direction.length() > 0.5 else Vector2.DOWN

## True when the camera works and `point` is inside its cone.
func sees(point: Vector2) -> bool:
	if not working:
		return false
	var offset := point - global_position
	var distance := offset.length()
	if distance > view_length:
		return false
	if distance < 4.0:
		return true
	return absf(view_direction().angle_to(offset)) <= view_angle * 0.5

## Any blow breaks it.
func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if amount > 0:
		break_camera()

func interact(_actor: Node = null) -> void:
	break_camera()

func get_interaction_text() -> String:
	return interaction_text if working else ""

func get_interaction_position() -> Vector2:
	return global_position

## Breaks the camera. `silent` skips the signal and the burst of sparks (used
## by restore after a load).
func break_camera(silent: bool = false) -> void:
	if not working:
		return
	working = false
	_sync_groups()
	_cone.visible = false
	queue_redraw()
	if silent:
		return
	_burst(14)
	broken.emit(camera_id)

func is_broken() -> bool:
	return not working

## Breaks the camera without the signal when its id is in `broken_camera_ids`.
func restore(broken_camera_ids: Array) -> void:
	if broken_camera_ids.has(camera_id):
		break_camera(true)

## The ids of the broken cameras among `cameras`, for the save.
static func broken_ids(cameras: Array) -> Array[String]:
	var ids: Array[String] = []
	for camera in cameras:
		if camera is DockCamera and is_instance_valid(camera) and not (camera as DockCamera).working:
			ids.append((camera as DockCamera).camera_id)
	return ids

func _sync_groups() -> void:
	if working:
		add_to_group("damageable")
		add_to_group("interactable")
		collision_layer = 8
	else:
		remove_from_group("damageable")
		remove_from_group("interactable")
		collision_layer = 0

func _process(delta: float) -> void:
	_elapsed += delta
	if working:
		# The red light blinks.
		if int(_elapsed * 2.0) != int((_elapsed - delta) * 2.0):
			queue_redraw()
		return
	_next_spark -= delta
	if _next_spark <= 0.0:
		_next_spark = randf_range(0.6, 2.2)
		_burst(4)

## A few sparks falling from the camera box.
func _burst(count: int) -> void:
	var head := _head()
	for i in count:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		spark.color = Color(1.0, randf_range(0.7, 0.95), 0.4)
		spark.position = head
		add_child(spark)
		var tween := spark.create_tween()
		var goal := head + Vector2(randf_range(-9, 9), randf_range(2, POLE_HEIGHT - 2))
		tween.tween_property(spark, "position", goal, randf_range(0.25, 0.5)).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.5)
		tween.tween_callback(spark.queue_free)

## Where the camera box sits, relative to the pole foot.
func _head() -> Vector2:
	return Vector2(0, -POLE_HEIGHT)

func _draw() -> void:
	# The pole and its foot plate.
	draw_rect(Rect2(-3, -1, 6, 2), METAL_DARK)
	draw_rect(Rect2(-1, -POLE_HEIGHT, 2, POLE_HEIGHT), METAL)
	draw_rect(Rect2(0, -POLE_HEIGHT, 1, POLE_HEIGHT), METAL_DARK)
	var facing := 1.0 if view_direction().x >= 0.0 else -1.0
	var head := _head()
	if working:
		var box := PackedVector2Array([head + Vector2(-3 * facing, -4), head + Vector2(5 * facing, -3), head + Vector2(5 * facing, 2), head + Vector2(-3 * facing, 2)])
		draw_colored_polygon(box, Color(0.78, 0.78, 0.74))
		draw_polyline(box + PackedVector2Array([box[0]]), INK, 1.0)
		draw_rect(Rect2(head + Vector2(5 * facing - (1 if facing > 0 else 0), -2), Vector2(1, 2)), INK)
		if int(_elapsed * 2.0) % 2 == 0:
			draw_rect(Rect2(head + Vector2(-2 * facing, -3), Vector2(1, 1)), LED)
	else:
		# Hanging crooked off the pole, lens cracked.
		var box := PackedVector2Array([head + Vector2(-2, 0), head + Vector2(4, 4), head + Vector2(2, 9), head + Vector2(-4, 5)])
		draw_colored_polygon(box, Color(0.45, 0.43, 0.42))
		draw_polyline(box + PackedVector2Array([box[0]]), INK, 1.0)
		draw_line(head + Vector2(0, 2), head + Vector2(2, 7), INK, 1.0)

## The faint red cone on the ground.
class Cone extends Node2D:
	var camera: DockCamera

	func _draw() -> void:
		if camera == null:
			return
		var direction := camera.view_direction()
		var half := camera.view_angle * 0.5
		var points := PackedVector2Array([Vector2.ZERO])
		var steps := 10
		for i in steps + 1:
			var angle := -half + camera.view_angle * float(i) / float(steps)
			points.append(direction.rotated(angle) * camera.view_length)
		draw_colored_polygon(points, DockCamera.CONE_COLOR)
		draw_line(Vector2.ZERO, points[1], DockCamera.CONE_EDGE, 1.0)
		draw_line(Vector2.ZERO, points[points.size() - 1], DockCamera.CONE_EDGE, 1.0)
