class_name KudBojko
extends KudFighter

## Bojko, Level 15, in the council-room fight: Lance 46, Armor 7, 780 health.
## An Admin with no hacker powers except Glitching. His moves:
##
## - Lance: the ordinary blow, with a long reach. With "melee_arc" in his
##   stats (kud_bojko: 90) it is a narrow wedge, not a half circle.
## - Heavy Lance: he drives the lance into the floor. A red ring shows for
##   PLANT_WARN seconds; then the lance stands (HeavyLance) for 5 s and in its
##   gold ring the MC moves at half speed and cannot Evade.
## - Hussar Wings: a long glide. A red band shows his path for WINGS_WARN
##   seconds: from him over the MC's place and WINGS_PAST beyond it. He glides
##   over a Ground Wall and over the council table, wings on his back, and
##   hits everyone along the path once. With "close_wings" in his stats
##   (kud_bojko only) he uses it at any range up to WINGS_TO:
##   - from WINGS_FROM away, as described;
##   - closer, when there is floor behind the target, the band runs through
##     them to at least WINGS_CLOSE_LENGTH from him;
##   - closer, when the target has their back to a wall (less than
##     WINGS_CLOSE_PAST of floor behind them), he first makes a glitched leap
##     back (WINGS_HOP_SECONDS, up to WINGS_HOP_LENGTH away from them) and then
##     shows the band from where he lands. He can be hit during the leap.
## - Glitching Dash (as Donat's): when the glide is WINGS_DASH_BEFORE from the
##   MC he bursts forward unhurt (nothing hits him) through the MC and comes
##   out behind them at the end of the band, and turns round to them.
## - Echo Glide (with "echo_damage" in his stats, kud_bojko only): when the
##   glide ends, the band flashes red and white for ECHO_WARN seconds, then a
##   glitched copy of him glides back along it at GLIDE_SPEED and hits everyone
##   on it once more for echo_damage. Nothing can hit the copy. Bojko stands at
##   the end of the band until it arrives, and can be hit there.
## - Glitching, Evade (with "evade" in his stats, kud_bojko only; user
##   2026-11-30, with his health down to 780): Olgra's Evade, the first blow
##   in EVADE_EVERY seconds goes through him (EVADE_SECONDS of glitching, no
##   damage).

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
const WINGS_CLOSE_LENGTH := 140.0
const WINGS_CLOSE_PAST := 30.0
const WINGS_HOP_LENGTH := 110.0
const WINGS_HOP_MIN := 50.0
const WINGS_HOP_SECONDS := 0.45
const WINGS_HOP_HEIGHT := 10.0
const ECHO_WARN := 0.5
const ECHO_TINT := Color(1.0, 0.45, 0.4, 0.75)
const EVADE_SECONDS := KudOlgra.EVADE_SECONDS
const EVADE_EVERY := KudOlgra.EVADE_EVERY

var _plant_wait := 5.0
var _evade_wait := 0.0
var _evade_left := 0.0
var evades := 0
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
var _hop_from := Vector2.ZERO
var _hop_to := Vector2.ZERO
var _hop_target: Node2D
## The glitched copy of the Echo Glide, while it flies.
var echo: Node2D
var _echo_pos := Vector2.ZERO
var _echo_hit := {}
var _echo_after := 0.0

## Points he still has to glide through when he escapes (escape), and what to call after.
var _escape: Array = []
var _escape_done := Callable()

## `kind` picks the stats: "kud_bojko" in the council room, "storm_bojko"
## (the same, but he stops at half health and escapes) in his duel with Olgra
## on the dormitory floor of the Kinder Youth school (KyDormsNight).
static func create(at: Vector2, kind := "kud_bojko") -> KudBojko:
	var body := KudBojko.new()
	body.name = "KudBojko"
	body.setup(kind, ART + "bojko.png", at)
	return body

func _physics_process(delta: float) -> void:
	_evade_wait = maxf(0.0, _evade_wait - delta)
	if _evade_left > 0.0:
		_evade_left -= delta
		if _evade_left <= 0.0:
			untouchable = false
	if not _escape.is_empty():
		_step_escape(delta)
		return
	super._physics_process(delta)

# ---------- the escape ----------

## Drops what he is doing, spreads the Hussar Wings and glides through `path`
## (world points) at GLIDE_SPEED, out of reach: nothing hits him and he hits
## nobody. `done` is called when he reaches the last point. Not used in the
## council room.
func escape(path: Array, done: Callable = Callable()) -> void:
	cancel_special()
	_escape = path.duplicate()
	_escape_done = done
	untouchable = true
	velocity = Vector2.ZERO
	if not is_instance_valid(_wings):
		_wings = Sprite2D.new()
		_wings.texture = load(ART + "hussar_wings.png") as Texture2D
		_wings.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_wings.position = Vector2(-12, -34)
		_wings.z_index = -1
		add_child(_wings)

func escaping() -> bool:
	return not _escape.is_empty()

func _step_escape(delta: float) -> void:
	var goal: Vector2 = _escape[0]
	global_position = global_position.move_toward(goal, GLIDE_SPEED * delta)
	if _sprite != null:
		_sprite.position.y = _rest_sprite_y() - 7.0
	z_index = 200 + int(global_position.y)
	if global_position.distance_to(goal) <= 1.0:
		_escape.pop_front()
		if _escape.is_empty():
			if _escape_done.is_valid():
				_escape_done.call()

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
	if _wings_wait <= 0.0 and distance <= WINGS_TO:
		if distance >= WINGS_FROM:
			start_wings(target.global_position)
			return true
		if _stat("close_wings", 0) > 0:
			return _close_wings(target, offset)
	return false

## The Wings from close range: through the target when there is floor behind
## them, otherwise a leap back first. False (and a short wait) when there is
## no room either way.
func _close_wings(target: Node2D, offset: Vector2) -> bool:
	var direction := offset.normalized() if offset.length() > 1.0 else aim
	var distance := offset.length()
	var room := _room_along(global_position, direction, maxf(WINGS_CLOSE_LENGTH, distance + WINGS_PAST))
	if room >= distance + WINGS_CLOSE_PAST:
		start_wings(target.global_position, global_position + direction * room)
		return true
	var back := _room_along(global_position, -direction, WINGS_HOP_LENGTH)
	if back >= WINGS_HOP_MIN:
		start_wings_hop(global_position - direction * back, target)
		return true
	_wings_wait = 1.0
	return false

## How far from `from` along `direction` (up to `length`) the floor goes on,
## in 8 px steps; `length` in a world with no tile map.
func _room_along(from: Vector2, direction: Vector2, length: float) -> float:
	var world: Node = get_parent()
	while world != null and not ("tiled_loader" in world):
		world = world.get_parent()
	if world == null or world.get("tiled_loader") == null:
		return length
	var deck: Variant = world.get("deck")
	var room := 0.0
	var step := 8.0
	while room + step <= length:
		var spot := from + direction * (room + step)
		if deck is Rect2 and (deck as Rect2).has_area() and not (deck as Rect2).grow(-12.0).has_point(spot):
			break
		if not world.tiled_loader.is_walkable_position(spot):
			break
		room += step
	return room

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
		"wings_warn", "wings", "echo_warn", "echo":
			return Geometry2D.get_closest_point_to_segment(point + Vector2(0, -4), _path_from, _path_to).distance_to(point + Vector2(0, -4)) <= WINGS_HALF_WIDTH
	return super.special_hits(point)

# ---------- Hussar Wings ----------

## A red band from him over `at` and past it, then the glide. `end`, when
## given, is where the band ends (the close-range Wings).
func start_wings(at: Vector2, end := Vector2.INF) -> void:
	var spot := aim_spot(at)
	var offset := spot - global_position
	var direction := offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT
	_begin("wings_warn", WINGS_WARN, direction)
	_wings_wait = WINGS_EVERY
	_path_from = global_position
	if not end.is_finite():
		end = spot + direction * WINGS_PAST
		var world := get_parent().get_parent()
		if world != null and world.has_method("_walkable"):
			end = world._walkable(end)
	_path_to = end
	var length := _path_from.distance_to(_path_to)
	_path_dash = _path_from.lerp(_path_to, clampf((_path_from.distance_to(spot) - WINGS_DASH_BEFORE) / maxf(1.0, length), 0.0, 1.0))
	_show_warning(_band(_path_from, _path_to, WINGS_HALF_WIDTH * 2.0), Vector2.ZERO)

## The glitched leap back before a close-range Wings: from here to `to`,
## then the band towards `target`.
func start_wings_hop(to: Vector2, target: Node2D) -> void:
	_begin("wings_hop", WINGS_HOP_SECONDS, to - global_position)
	_wings_wait = WINGS_EVERY
	_hop_from = global_position
	_hop_to = to
	_hop_target = target
	_show_wings()

func _step_hop() -> void:
	var t := clampf(1.0 - special_left / WINGS_HOP_SECONDS, 0.0, 1.0)
	global_position = _hop_from.lerp(_hop_to, t)
	_sprite.position.y = _rest_sprite_y() - sin(t * PI) * WINGS_HOP_HEIGHT
	_after -= get_physics_process_delta_time()
	if _after <= 0.0:
		_after = 0.04
		GlitchFx.afterimage(_sprite, GlitchFx.BREECIA_DASH)

func _show_wings() -> void:
	if is_instance_valid(_wings):
		_wings.queue_free()
	_wings = Sprite2D.new()
	_wings.texture = load(ART + "hussar_wings.png") as Texture2D
	_wings.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wings.position = Vector2(-12, -34)
	_wings.z_index = -1
	add_child(_wings)

func _release_kind(kind: String) -> bool:
	match kind:
		"wings_hop":
			global_position = _hop_to
			_sprite.position.y = _rest_sprite_y()
			if is_instance_valid(_hop_target) and _hop_target.visible:
				start_wings(_hop_target.global_position)
				return false
			if is_instance_valid(_wings):
				_wings.queue_free()
			_wings = null
			return true
		"plant":
			lance = HeavyLance.place(get_parent(), global_position, self)
			_weapon_visual.points = PackedVector2Array([Vector2(8, -4), Vector2(10, -20), Vector2(10, -34)])
			return true
		"wings_warn":
			_start_glide()
			return false
		"wings":
			_end_glide()
			if _stat("echo_damage", 0) > 0:
				start_echo()
				return false
			return true
		"echo_warn":
			_start_echo_glide()
			return false
		"echo":
			_remove_echo()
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
	_show_wings()

func _step_special(delta: float) -> void:
	match special:
		"air":
			_step_air()
		"wings":
			_step_glide(delta)
		"wings_hop":
			_step_hop()
		"echo":
			_step_echo(delta)

func _step_glide(delta: float) -> void:
	var goal := _path_to
	if not _dashing and _path_pos.distance_to(_path_dash) <= 2.0:
		_dashing = true
		untouchable = true
		GlitchFx.phase(self, _sprite, _path_pos.distance_to(_path_to) / DASH_SPEED + 0.05, GlitchFx.BREECIA)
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
			GlitchFx.afterimage(_sprite, GlitchFx.BREECIA_DASH)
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

# ---------- Echo Glide ----------

## The band he just glided along flashes red and white: the copy is coming back.
func start_echo() -> void:
	special = "echo_warn"
	special_left = ECHO_WARN
	var band := _band(_path_from, _path_to, WINGS_HALF_WIDTH * 2.0)
	_show_warning(band, Vector2.ZERO)
	var flash := band.create_tween().set_loops()
	flash.tween_property(band, "color", Color(GlitchFx.WHITE, 0.6), 0.08)
	flash.tween_property(band, "color", WARN_COLOR, 0.08)

func _start_echo_glide() -> void:
	special = "echo"
	special_left = 99.0
	_echo_hit.clear()
	_echo_pos = _path_to
	_echo_after = 0.0
	_remove_echo()
	echo = Node2D.new()
	echo.name = "BojkoEcho"
	var copy := Sprite2D.new()
	copy.texture = _sprite.texture
	copy.centered = _sprite.centered
	copy.offset = _sprite.offset
	copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	copy.position = Vector2(_sprite.position.x, _rest_sprite_y() - 7.0)
	copy.flip_h = _path_from.x < _path_to.x
	copy.modulate = ECHO_TINT
	echo.add_child(copy)
	var wings := Sprite2D.new()
	wings.texture = load(ART + "hussar_wings.png") as Texture2D
	wings.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wings.position = Vector2(12 if copy.flip_h else -12, -34)
	wings.flip_h = copy.flip_h
	wings.modulate = ECHO_TINT
	wings.z_index = -1
	echo.add_child(wings)
	get_parent().add_child(echo)
	echo.global_position = _echo_pos

func _step_echo(delta: float) -> void:
	if not is_instance_valid(echo):
		special_left = 0.0
		return
	var before := _echo_pos
	_echo_pos = _echo_pos.move_toward(_path_from, GLIDE_SPEED * delta * tempo())
	echo.global_position = _echo_pos
	echo.z_index = 200 + int(_echo_pos.y)
	_echo_after -= delta
	if _echo_after <= 0.0:
		_echo_after = 0.05
		GlitchFx.afterimage(echo.get_child(0) as Sprite2D, GlitchFx.RED if randf() < 0.6 else GlitchFx.WHITE)
	for node in _targets():
		if _echo_hit.has(node.get_instance_id()):
			continue
		var body := (node as Node2D).global_position + Vector2(0, -4)
		if Geometry2D.get_closest_point_to_segment(body, before, _echo_pos).distance_to(body) <= WINGS_HALF_WIDTH:
			_echo_hit[node.get_instance_id()] = true
			node.take_damage(_stat("echo_damage", 40), before)
	if _echo_pos.distance_to(_path_from) <= 1.0:
		special_left = 0.0

func _remove_echo() -> void:
	if is_instance_valid(echo):
		echo.queue_free()
	echo = null

func _recover_after() -> float:
	return 0.5 / tempo()

## Seconds until the glide reaches `target`'s place.
func _hit_time(target: Node2D) -> float:
	if special == "wings_warn":
		if not special_hits(target.global_position):
			return INF
		return special_left + _glide_time(_path_from, target.global_position)
	if special == "echo_warn":
		if not special_hits(target.global_position):
			return INF
		return special_left + _path_to.distance_to(target.global_position) / GLIDE_SPEED
	if special == "echo":
		if _echo_hit.has(target.get_instance_id()) or not special_hits(target.global_position):
			return INF
		var back := (target.global_position - _echo_pos).dot((_path_from - _path_to).normalized())
		return maxf(0.0, back) / GLIDE_SPEED if back >= -WINGS_HALF_WIDTH else INF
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
	_remove_echo()
	if is_instance_valid(_wings):
		_wings.queue_free()
	_wings = null
	if is_instance_valid(lance):
		lance.queue_free()
	lance = null

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if not can_be_hit():
		return
	if _stat("evade", 0) > 0 and _evade_wait <= 0.0:
		_evade()
		return
	super.take_damage(amount, source_position)

## Glitches and lets the blow go through him.
func _evade() -> void:
	evades += 1
	_evade_wait = EVADE_EVERY
	_evade_left = EVADE_SECONDS
	untouchable = true
	GlitchFx.phase(self, _sprite, EVADE_SECONDS, GlitchFx.BREECIA)
