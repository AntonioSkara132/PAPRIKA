class_name KudStipki
extends KudFighter

## Štipki, Level 14, in the council-room fight: Bow 34, Armor 3, 560 health.
## An Admin with no hacker powers except Glitching. He keeps his distance and
## fires arrows. His moves:
##
## - Arrow: a thin red line shows where it will fly for ARROW_WARN seconds, then
##   the arrow flies along it (a Projectile, so walls stop it).
## - Bottled Bura: he uncorks a bottle (BURA_UNCORK seconds) and for BURA_SECONDS
##   (3 s) a wind blows from him across the room: it pushes the MC along at
##   BURA_PUSH and his arrows fly BURA_ARROW_SPEED_UP times as fast.
## - Goat step: when the MC comes close he leaps (HOP_SECONDS) onto the council
##   table or the strongbox, whichever is nearer, and stands there for PERCH_SECONDS,
##   out of reach of a sword: blows from a sword or a Combo do nothing to him
##   (a bow reaches). A Ground Wave or a Ground Wall under him knocks him down
##   (knocked_by_ground); he is stunned for STUN_SECONDS where he lands.
## - Pinning Arrow: a red ring shows where it will land for PIN_WARN seconds;
##   then the arrow lands, the floor glitches and everyone in the ring is held
##   in place for PIN_HOLD (1.5) seconds. Evade at the moment it lands slips
##   out of it.

const ART := "res://assets/art/phoenix/"
const ARROW_WARN := 0.55
const ARROW_EVERY := 1.9
const ARROW_LENGTH := 260.0
const ARROW_SPEED := 190.0
const ARROW_HALF_WIDTH := 6.0
const KEEP_MIN := 70.0
const KEEP_MAX := 150.0
const BURA_UNCORK := 0.5
const BURA_SECONDS := 3.0
const BURA_EVERY := 11.0
const BURA_PUSH := 38.0
const BURA_ARROW_SPEED_UP := 1.6
const HOP_SECONDS := 0.7
const HOP_HEIGHT := 28.0
const PERCH_SECONDS := 5.0
const PERCH_EVERY := 12.0
const PERCH_WHEN := 60.0
const PERCH_LIFT := 14.0
const STUN_SECONDS := 1.5
const PIN_WARN := 0.9
const PIN_RADIUS := 20.0
const PIN_HOLD := 1.5
const PIN_EVERY := 10.0

var perched := false
var perch_spot := Vector2.ZERO
var bura_left := 0.0
var wind := Vector2.ZERO
var _arrow_wait := 1.0
var _bura_wait := 6.0
var _perch_wait := 4.0
var _perch_left := 0.0
var _pin_wait := 5.0
var _gust := 0.0
var _hop_from := Vector2.ZERO
var _hop_to := Vector2.ZERO

static func create(at: Vector2) -> KudStipki:
	var body := KudStipki.new()
	body.name = "KudStipki"
	body.setup("kud_stipki", ART + "stipki.png", at)
	return body

func _build_gear() -> void:
	_weapon_visual = Line2D.new()
	_weapon_visual.width = 2.0
	_weapon_visual.z_index = 2
	_weapon_visual.points = PackedVector2Array([Vector2(9, -19), Vector2(13, -16), Vector2(15, -12), Vector2(13, -8), Vector2(9, -6), Vector2(9, -19)])
	_weapon_visual.default_color = Color("ba8953")
	add_child(_weapon_visual)

func _tick(delta: float) -> void:
	var rate := delta * tempo()
	_arrow_wait = maxf(0.0, _arrow_wait - rate)
	_bura_wait = maxf(0.0, _bura_wait - rate)
	_perch_wait = maxf(0.0, _perch_wait - rate)
	_pin_wait = maxf(0.0, _pin_wait - rate)
	_wind(delta)

## The wind: pushes the party along `wind` and drifts gusts across the room.
func _wind(delta: float) -> void:
	if bura_left <= 0.0:
		return
	bura_left -= delta
	for node in _targets():
		if node is CharacterBody2D:
			(node as CharacterBody2D).move_and_collide(wind * BURA_PUSH * delta)
	_gust -= delta
	if _gust <= 0.0:
		_gust = 0.12
		_spawn_gust()

func _spawn_gust() -> void:
	var target := _nearest_target()
	if target == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + "bura_gust.png") as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.rotation = wind.angle()
	sprite.z_index = 940
	get_parent().add_child(sprite)
	var start := target.global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-40.0, 10.0)) - wind * 50.0
	sprite.global_position = start
	var tween := sprite.create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "global_position", start + wind * 110.0, 0.6)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(sprite.queue_free)

func _choose(target: Node2D, offset: Vector2) -> bool:
	var distance := offset.length()
	if perched:
		_perch_left -= get_physics_process_delta_time()
		velocity = Vector2.ZERO
		if _perch_left <= 0.0:
			_come_down(false)
			return true
		if _arrow_wait <= 0.0:
			start_arrow(target.global_position)
		return true
	if _perch_wait <= 0.0 and distance <= PERCH_WHEN and _nearest_perch(target.global_position).is_finite():
		start_hop(target.global_position)
		return true
	if _pin_wait <= 0.0 and distance <= 220.0:
		start_pin(target.global_position)
		return true
	if _bura_wait <= 0.0 and bura_left <= 0.0 and distance >= 60.0:
		start_bura(target.global_position)
		return true
	if _arrow_wait <= 0.0 and distance >= 40.0 and distance <= 220.0:
		start_arrow(target.global_position)
		return true
	return false

## He keeps between KEEP_MIN and KEEP_MAX from the MC.
func _fight_on(target: Node2D, offset: Vector2) -> void:
	var speed := float(definition.get("speed", 55.0)) * tempo()
	if offset.length() < KEEP_MIN:
		_move_toward(global_position - offset.normalized() * 40.0, speed)
	elif offset.length() > KEEP_MAX:
		_move_toward(target.global_position, speed)
	else:
		velocity = Vector2.ZERO

# ---------- Arrow ----------

func start_arrow(at: Vector2) -> void:
	var spot := aim_spot(at)
	_begin("arrow", ARROW_WARN, spot - global_position)
	_arrow_wait = ARROW_EVERY
	aim_point = global_position + Vector2(0, -8)
	_show_warning(_band(aim_point, aim_point + aim * ARROW_LENGTH, ARROW_HALF_WIDTH * 2.0), Vector2.ZERO)

func _arrow_speed() -> float:
	return ARROW_SPEED * (BURA_ARROW_SPEED_UP if bura_left > 0.0 else 1.0)

func special_hits(point: Vector2) -> bool:
	match special:
		"arrow":
			return Geometry2D.get_closest_point_to_segment(point + Vector2(0, -4), aim_point, aim_point + aim * ARROW_LENGTH).distance_to(point + Vector2(0, -4)) <= ARROW_HALF_WIDTH + 4.0
		"pin":
			return _in_ring(point, aim_point, PIN_RADIUS)
		"bura", "hop":
			return false
	return super.special_hits(point)

func _hit_time(target: Node2D) -> float:
	if special == "arrow" and special_hits(target.global_position):
		return special_left + global_position.distance_to(target.global_position) / _arrow_speed()
	return super._hit_time(target)

func _release_kind(kind: String) -> bool:
	match kind:
		"arrow":
			_loose_arrow()
		"bura":
			bura_left = BURA_SECONDS
			_gust = 0.0
		"hop":
			_land_on_perch()
		"pin":
			PinHold.land(get_parent(), aim_point, self, _stat("pin_damage", 10))
	return true

func _loose_arrow() -> void:
	var arrow := Projectile.new()
	get_parent().add_child(arrow)
	arrow.configure(aim_point, aim, _stat("damage", 14), _arrow_speed(), ARROW_LENGTH, false)

# ---------- Bottled Bura ----------

func start_bura(at: Vector2) -> void:
	var away := at - global_position
	wind = away.normalized() if away.length() > 1.0 else Vector2.RIGHT
	_begin("bura", BURA_UNCORK, wind)
	_bura_wait = BURA_EVERY
	var bottle := Sprite2D.new()
	bottle.name = "BuraBottle"
	bottle.texture = load(ART + "bura_bottle.png") as Texture2D
	bottle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bottle.position = Vector2(9, -24)
	bottle.z_index = 3
	add_child(bottle)
	var tween := bottle.create_tween()
	tween.tween_interval(BURA_UNCORK + 0.2)
	tween.tween_callback(bottle.queue_free)

# ---------- Goat step ----------

## The council table or the strongbox, whichever is nearer to him and at least
## 40 px from `from`; Vector2.INF when there is none.
func _nearest_perch(from: Vector2) -> Vector2:
	var world := get_parent().get_parent()
	if world == null or not world.has_method("marker"):
		return Vector2.INF
	var best := Vector2.INF
	for id in ["council_table", "strongbox"]:
		var spot: Vector2 = world.marker(id)
		if spot.distance_to(from) < 40.0 or spot.distance_to(global_position) > 260.0:
			continue
		if not best.is_finite() or spot.distance_to(global_position) < best.distance_to(global_position):
			best = spot
	return best

func start_hop(from: Vector2) -> void:
	_hop_to = _nearest_perch(from)
	_hop_from = global_position
	_begin("hop", HOP_SECONDS, _hop_to - global_position)
	_perch_wait = PERCH_EVERY
	_layer_before_jump = collision_layer
	collision_layer = 0

func _step_special(delta: float) -> void:
	# The wind keeps blowing while he readies an arrow or hops.
	_wind(delta)
	if special == "hop":
		var t := clampf(1.0 - special_left / HOP_SECONDS, 0.0, 1.0)
		global_position = _hop_from.lerp(_hop_to, t)
		_sprite.position.y = _rest_sprite_y() - sin(t * PI) * HOP_HEIGHT - PERCH_LIFT * t
	else:
		super._step_special(delta)

func _land_on_perch() -> void:
	global_position = _hop_to
	perched = true
	_perch_left = PERCH_SECONDS
	collision_layer = _layer_before_jump
	_sprite.position.y = _rest_sprite_y() - PERCH_LIFT

func _finish_special() -> void:
	super._finish_special()
	if perched:
		_sprite.position.y = _rest_sprite_y() - PERCH_LIFT
		_recover = 0.0

## Down from the perch: onto the floor in front of it. Knocked down he is
## stunned there.
func _come_down(stunned: bool) -> void:
	perched = false
	var world := get_parent().get_parent()
	var ground := _hop_to + Vector2(0, 22)
	if world != null and world.has_method("_walkable"):
		ground = world._walkable(ground)
	global_position = ground
	_sprite.position.y = _rest_sprite_y()
	_perch_wait = PERCH_EVERY
	if stunned:
		_recover = STUN_SECONDS
		_sprite.modulate = Color(0.8, 0.8, 1.0)
		create_tween().tween_property(_sprite, "modulate", _base_modulate(), STUN_SECONDS)

## A Ground Wave, snake or wall that touches him brings him down.
func knocked_by_ground() -> void:
	if perched:
		_come_down(true)

## A sword cannot reach a perched Štipki, so hits do nothing to him unless
## the MC carries a bow, or the ground glitch just brought him down.
func can_be_hit() -> bool:
	if perched and not bool(GameState.weapon_definition().get("ranged", false)):
		return false
	return super.can_be_hit()

# ---------- Pinning Arrow ----------

func start_pin(at: Vector2) -> void:
	var spot := aim_spot(at)
	var world := get_parent().get_parent()
	if world != null and world.has_method("_walkable"):
		spot = world._walkable(spot)
	_begin("pin", PIN_WARN, spot - global_position)
	_pin_wait = PIN_EVERY
	aim_point = spot
	var ring := Polygon2D.new()
	ring.polygon = _ellipse(PIN_RADIUS)
	ring.color = WARN_COLOR
	_show_warning(ring, spot)

func cancel_special() -> void:
	if special == "hop":
		global_position = _hop_to
		collision_layer = _layer_before_jump
	super.cancel_special()

func _on_cancelled() -> void:
	bura_left = 0.0
	if perched:
		perched = false
		_sprite.position.y = _rest_sprite_y()


## The Pinning Arrow after it lands: stuck in the floor in a patch of glitched
## ground that holds everyone in it where they stand for PIN_HOLD seconds.
## It runs after every actor's own step, so a held body's move is undone.
class PinHold extends Node2D:
	var _left := KudStipki.PIN_HOLD
	var _held := {}
	var _flicker := 0.0

	static func land(parent: Node, at: Vector2, from: KudStipki, damage: int) -> PinHold:
		var fx := PinHold.new()
		fx.name = "PinningArrow"
		fx.process_physics_priority = 100
		fx.z_index = 60
		parent.add_child(fx)
		fx.global_position = at
		fx.add_to_group("pin_hold")
		var arrow := Sprite2D.new()
		arrow.texture = load(KudStipki.ART + "pinning_arrow.png") as Texture2D
		arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		arrow.position = Vector2(0, -6)
		fx.add_child(arrow)
		var candidates: Array = parent.get_tree().get_nodes_in_group("party_target")
		for node in candidates:
			if not node is Node2D or not (node as Node2D).visible:
				continue
			var body := node as Node2D
			if body is Player and (body as Player).is_phasing():
				continue
			var offset := body.global_position - at
			if Vector2(offset.x / KudStipki.PIN_RADIUS, offset.y / (KudStipki.PIN_RADIUS * 0.7)).length() <= 1.0:
				fx._held[body.get_instance_id()] = {"body": body, "at": body.global_position}
				if body.has_method("take_damage"):
					body.take_damage(damage, at)
		return fx

	func held(body: Node) -> bool:
		return body != null and _held.has(body.get_instance_id())

	static func holding(body: Node) -> bool:
		if body == null or not body.is_inside_tree():
			return false
		for fx in body.get_tree().get_nodes_in_group("pin_hold"):
			if (fx as PinHold).held(body):
				return true
		return false

	func _physics_process(delta: float) -> void:
		_left -= delta
		_hold()
		if _left <= 0.0:
			_held.clear()
			remove_from_group("pin_hold")
			queue_free()

	func _process(delta: float) -> void:
		_hold()
		_flicker -= delta
		if _flicker <= 0.0:
			_flicker = 0.06
			queue_redraw()

	func _hold() -> void:
		for id in _held:
			var entry: Dictionary = _held[id]
			var body := entry["body"] as Node2D
			if not is_instance_valid(body):
				continue
			body.global_position = entry["at"]
			if body is CharacterBody2D:
				(body as CharacterBody2D).velocity = Vector2.ZERO

	func _draw() -> void:
		var fade := clampf(_left / 0.4, 0.0, 1.0)
		var radius := KudStipki.PIN_RADIUS
		var points := PackedVector2Array()
		for k in 20:
			points.append(Vector2(cos(TAU * k / 20.0) * radius, sin(TAU * k / 20.0) * radius * 0.7))
		draw_colored_polygon(points, Color(GroundGlitch.BLUE, 0.28 * fade))
		for k in 22:
			var angle := randf() * TAU
			var spread := sqrt(randf())
			var at := Vector2(cos(angle) * radius, sin(angle) * radius * 0.7) * spread
			draw_rect(Rect2(at.round(), Vector2(randi_range(2, 4), 2)), Color(GroundGlitch.BLUE if k % 3 else GroundGlitch.YELLOW, 0.9 * fade))
