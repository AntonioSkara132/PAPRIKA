class_name KudBojko
extends KudFighter

## Bojko, Level 16, in the council-room fight: Lance 46, Armor 7, 860 health.
## An Admin with no hacker powers except Glitching. His moves:
##
## - Lance: the ordinary red half circle, with a long reach.
## - Heavy Lance: he drives the lance into the floor. A red ring shows for
##   PLANT_WARN seconds; then the lance stands (HeavyLance) for 5 s and in its
##   gold ring the MC moves at half speed and cannot Evade.
## - Hussar Wings: a long glide. A red band shows his path for WINGS_WARN
##   seconds: from him over the MC's place and WINGS_PAST beyond it. He glides
##   over a Ground Wall and over the council table, wings on his back, and
##   hits everyone along the path once.
## - Glitching Dash (as Donat's): when the glide is WINGS_DASH_BEFORE from the
##   MC he bursts forward unhurt (nothing hits him) through the MC and comes
##   out behind them at the end of the band, and turns round to them.

const ART := "res://assets/art/phoenix/"
const PLANT_WARN := 0.7
const PLANT_FROM := 60.0
const PLANT_EVERY := 12.0
const WINGS_WARN := 0.8
const WINGS_EVERY := 8.0
const WINGS_FROM := 70.0
const WINGS_TO := 230.0
const WINGS_PAST := 40.0
const WINGS_DASH_BEFORE := 44.0
const GLIDE_SPEED := 150.0
const DASH_SPEED := 380.0
const WINGS_HALF_WIDTH := 12.0

var _plant_wait := 5.0
var _wings_wait := 3.0
var _path_from := Vector2.ZERO
var _path_to := Vector2.ZERO
var _path_dash := Vector2.ZERO
var _path_pos := Vector2.ZERO
var _dashing := false
var _wings_hit := {}
var _wings: Sprite2D
var _after := 0.0
var lance: HeavyLance

static func create(at: Vector2) -> KudBojko:
	var body := KudBojko.new()
	body.name = "KudBojko"
	body.setup("kud_bojko", ART + "bojko.png", at)
	return body

func _build_gear() -> void:
	_weapon_visual = Line2D.new()
	_weapon_visual.width = 2.0
	_weapon_visual.z_index = 2
	_weapon_visual.points = PackedVector2Array([Vector2(8, -3), Vector2(10, -20), Vector2(10, -34)])
	_weapon_visual.default_color = Color("dfd9b8")
	add_child(_weapon_visual)

func _tick(delta: float) -> void:
	var rate := delta * tempo()
	_plant_wait = maxf(0.0, _plant_wait - rate)
	_wings_wait = maxf(0.0, _wings_wait - rate)

func _choose(target: Node2D, offset: Vector2) -> bool:
	var distance := offset.length()
	if _plant_wait <= 0.0 and distance <= PLANT_FROM and not is_instance_valid(lance):
		start_plant()
		return true
	if _wings_wait <= 0.0 and distance >= WINGS_FROM and distance <= WINGS_TO:
		start_wings(target.global_position)
		return true
	return false

# ---------- Heavy Lance ----------

func start_plant() -> void:
	_begin("plant", PLANT_WARN, Vector2.DOWN)
	_plant_wait = PLANT_EVERY
	var ring := Polygon2D.new()
	ring.polygon = _ellipse_xy(HeavyLance.RING_X, HeavyLance.RING_Y)
	ring.color = WARN_COLOR
	_show_warning(ring, global_position)
	_weapon_visual.points = PackedVector2Array([Vector2(8, -30), Vector2(8, -14), Vector2(8, 0)])

func _ellipse_xy(rx: float, ry: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 32:
		points.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(rx, ry))
	return points

func special_hits(point: Vector2) -> bool:
	match special:
		"plant":
			var offset := point - global_position
			return Vector2(offset.x / HeavyLance.RING_X, offset.y / HeavyLance.RING_Y).length() <= 1.0
		"wings_warn", "wings":
			return Geometry2D.get_closest_point_to_segment(point + Vector2(0, -4), _path_from, _path_to).distance_to(point + Vector2(0, -4)) <= WINGS_HALF_WIDTH
	return super.special_hits(point)

# ---------- Hussar Wings ----------

## A red band from him over `at` and past it, then the glide.
func start_wings(at: Vector2) -> void:
	var spot := aim_spot(at)
	var offset := spot - global_position
	var direction := offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT
	_begin("wings_warn", WINGS_WARN, direction)
	_wings_wait = WINGS_EVERY
	_path_from = global_position
	var end := spot + direction * WINGS_PAST
	var world := get_parent().get_parent()
	if world != null and world.has_method("_walkable"):
		end = world._walkable(end)
	_path_to = end
	var length := _path_from.distance_to(_path_to)
	_path_dash = _path_from.lerp(_path_to, clampf((_path_from.distance_to(spot) - WINGS_DASH_BEFORE) / maxf(1.0, length), 0.0, 1.0))
	_show_warning(_band(_path_from, _path_to, WINGS_HALF_WIDTH * 2.0), Vector2.ZERO)

func _release_kind(kind: String) -> bool:
	match kind:
		"plant":
			lance = HeavyLance.place(get_parent(), global_position, self)
			_weapon_visual.points = PackedVector2Array([Vector2(8, -4), Vector2(10, -20), Vector2(10, -34)])
			return true
		"wings_warn":
			_start_glide()
			return false
		"wings":
			_end_glide()
			return true
	return true

func _start_glide() -> void:
	special = "wings"
	_path_pos = global_position
	_dashing = false
	_wings_hit.clear()
	special_left = 99.0
	_clear_warning()
	_show_warning(_band(_path_from, _path_to, WINGS_HALF_WIDTH * 2.0), Vector2.ZERO)
	_wings = Sprite2D.new()
	_wings.texture = load(ART + "hussar_wings.png") as Texture2D
	_wings.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wings.position = Vector2(-12, -34)
	_wings.z_index = -1
	add_child(_wings)

func _step_special(delta: float) -> void:
	match special:
		"air":
			_step_air()
		"wings":
			_step_glide(delta)

func _step_glide(delta: float) -> void:
	var goal := _path_to
	if not _dashing and _path_pos.distance_to(_path_dash) <= 2.0:
		_dashing = true
		untouchable = true
		GlitchFx.phase(self, _sprite, _path_pos.distance_to(_path_to) / DASH_SPEED + 0.05)
	var speed := DASH_SPEED if _dashing else GLIDE_SPEED
	if not _dashing:
		goal = _path_dash
	var before := _path_pos
	_path_pos = _path_pos.move_toward(goal, speed * delta * (1.0 if _dashing else tempo()))
	global_position = _path_pos
	_sprite.position.y = _rest_sprite_y() - (4.0 if _dashing else 7.0)
	if _dashing:
		_after -= delta
		if _after <= 0.0:
			_after = 0.04
			GlitchFx.afterimage(_sprite)
	for node in _targets():
		if _wings_hit.has(node.get_instance_id()):
			continue
		var body := (node as Node2D).global_position + Vector2(0, -4)
		if Geometry2D.get_closest_point_to_segment(body, before, _path_pos).distance_to(body) <= WINGS_HALF_WIDTH:
			_wings_hit[node.get_instance_id()] = true
			node.take_damage(_stat("charge_damage", 24), before)
	if _path_pos.distance_to(_path_to) <= 1.0:
		special_left = 0.0

func _end_glide() -> void:
	untouchable = false
	if is_instance_valid(_wings):
		_wings.queue_free()
	_wings = null
	_dashing = false
	# He comes out behind the MC and turns to face them.
	aim = (_path_from - _path_to).normalized()
	_melee_wait = 0.0

func _recover_after() -> float:
	return 0.5 / tempo()

## Seconds until the glide reaches `target`'s place.
func _hit_time(target: Node2D) -> float:
	if special == "wings_warn":
		if not special_hits(target.global_position):
			return INF
		return special_left + _glide_time(_path_from, target.global_position)
	if special == "wings":
		if _wings_hit.has(target.get_instance_id()) or not special_hits(target.global_position):
			return INF
		var ahead := (target.global_position - _path_pos).dot((_path_to - _path_from).normalized())
		return maxf(0.0, ahead) / (DASH_SPEED if _dashing else GLIDE_SPEED) if ahead >= -WINGS_HALF_WIDTH else INF
	return super._hit_time(target)

func _glide_time(from: Vector2, to: Vector2) -> float:
	var glide := minf(from.distance_to(to), from.distance_to(_path_dash))
	return glide / GLIDE_SPEED + maxf(0.0, from.distance_to(to) - glide) / DASH_SPEED

func _on_cancelled() -> void:
	untouchable = false
	if is_instance_valid(_wings):
		_wings.queue_free()
	_wings = null
	if is_instance_valid(lance):
		lance.queue_free()
	lance = null
