class_name ZeravicaBoss
extends SokolEnemy

## Žeravica of BugBeard's crew, who fights Opto at the burning farm on Touch. Everything she
## does is shown on the floor first. Her glitches and her fire are green, BugBeard's colour.
##
## - fireball: thrown in an arc at her target; a ring marks where it lands. It hits
##   "fireball_damage" there and leaves a Fire.
## - spin: a ring round her for SPIN_WARN, then she spins once with two fire whips and hits
##   everyone within WHIP_REACH ("spin_damage").
## - scorch: she glitches the floor green and a wave of fire spreads from her, faster in some
##   directions than in others (a random speed for each of SCORCH_RAYS directions). The green
##   outline runs SCORCH_LEAD seconds ahead of the burning edge, which hits "scorch_damage"
##   once and leaves Fires behind.
## - lash: when her target is close, a short red line in front of her, then one lash along it
##   ("whip_damage").
##
## Fires (Fire) burn until Opto's Hammer puts them out (OptoShapes.cast) and hurt whoever stands
## in them ("fire_damage" every FIRE_TICK). At most MAX_FIRES of hers burn at once.
##
## At FIRE_GIRL_SHARE of her health she becomes Fire Girl (`fire_girl`): a short pause, new
## art, the fireball splits in three on landing, the whips spin twice, the scorch spreads
## faster, she leaves Fire where she walks, she can fly to another spot (a shadow shows where;
## nothing touches her in the air, and she lands in a ring of fire), and Hot Air round her
## hurts more the longer somebody stays in it. Her Fires go when she is beaten.

signal fire_girl

const ATTACK_EVERY := Vector2(1.5, 2.3)
const GIRL_ART := "res://assets/art/bugbeard/zeravica_fire_girl.png"
const GREEN := Color("5dff6a")
const PALE := Color("e6ffb0")
const DARK := Color("1f8a3a")
const RED := Color(1.0, 0.3, 0.3, 0.6)
const WARN := Color(0.4, 1.0, 0.45, 0.6)
const GREEN_GLITCH := [Color("5dff6a"), Color("e6ffb0")]

const BALL_FLIGHT := 0.95
const BALL_RADIUS := 16.0
const BALL_RANGE := 150.0
const SPLIT_STEP := 30.0
const SPLIT_FLIGHT := 0.5
const SPIN_WARN := 0.7
const SPIN_SECONDS := 0.45
const WHIP_REACH := 58.0
const LASH_RANGE := 42.0
const LASH_LENGTH := 52.0
const LASH_WIDTH := 8.0
const LASH_WARN := 0.4
const SCORCH_WARN := 0.6
const SCORCH_LEAD := 0.5
const SCORCH_RAYS := 24
const SCORCH_SPEED := Vector2(45.0, 120.0)
const SCORCH_REACH := 130.0
const SCORCH_FIRE_STEP := 30.0
const MAX_FIRES := 40
const FIRE_RADIUS := 11.0
const FIRE_TICK := 0.5
const FIRE_GIRL_SHARE := 0.25
const CHANGE_SECONDS := 1.3
const GIRL_SPEED := 1.5
const TRAIL_STEP := 26.0
const FLY_SECONDS := 1.2
const FLY_DISTANCE := Vector2(80.0, 150.0)
const FLY_HEIGHT := 34.0
const LANDING_RADIUS := 26.0
const LANDING_FIRES := 6
const HOT_AIR_RADIUS := 44.0
const HOT_AIR_TICK := 0.5
const FIRE_GROUP := "hammer_puts_out"
const FIRES_OF := "zeravica_fire"

## The move she is in ("" between moves).
var attack := ""
var is_fire_girl := false
var flying := false
var _attack_in := 1.4
var _warn_left := 0.0
var _warn_nodes: Array[Node2D] = []
var _aim := Vector2.ZERO
var _spins_left := 0
var _spin_left := 0.0
var _change_left := 0.0
var _fly_from := Vector2.ZERO
var _fly_to := Vector2.ZERO
var _fly_left := 0.0
var _rest_y := 0.0
var _last_trail := Vector2.INF
var _hot_tick := 0.0
## Seconds each fighter (by instance id) has been in her Hot Air without leaving.
var _hot_seconds: Dictionary = {}
var _hot_air: HotAir
## Her collision while she is in the air (none) is put back from these when she lands.
var _layer := 8
var _mask := 0

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.0
	_rest_y = _sprite.position.y if _sprite != null else 0.0

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if flying or health <= 0:
		return
	super.take_damage(amount, source_position)
	if health > 0 and not is_fire_girl and health <= max_health * FIRE_GIRL_SHARE:
		_become_fire_girl()

func _die() -> void:
	_cancel_attack()
	clear_fires()
	if is_instance_valid(_hot_air):
		_hot_air.queue_free()
	super._die()

func _become_fire_girl() -> void:
	_cancel_attack()
	is_fire_girl = true
	_change_left = CHANGE_SECONDS
	velocity = Vector2.ZERO
	shout("Now I really burn!")
	GlitchFx.phase(self, _sprite, CHANGE_SECONDS, GREEN_GLITCH)
	_sprite.texture = load(GIRL_ART)
	definition = definition.duplicate()
	definition["speed"] = float(definition.get("speed", 56.0)) * 1.15
	_hot_air = HotAir.new()
	add_child(_hot_air)
	_attack_in = CHANGE_SECONDS + 0.6
	fire_girl.emit()

func _physics_process(delta: float) -> void:
	z_index = 100 + int(global_position.y)
	if health <= 0:
		velocity = Vector2.ZERO
		return
	if is_fire_girl:
		_step_hot_air(delta)
	if _change_left > 0.0:
		_change_left -= delta
		velocity = Vector2.ZERO
		return
	if flying:
		_step_flight(delta)
		return
	if _spins_left > 0:
		_step_spin(delta)
		return
	if _warn_left > 0.0:
		_warn_left -= delta
		velocity = Vector2.ZERO
		if _warn_left <= 0.0:
			_release()
		return
	_attack_in -= delta
	var target := _target()
	if target != null and _attack_in <= 0.0:
		begin_attack(_choose(target), target)
		return
	super._physics_process(delta)
	if is_fire_girl:
		_leave_trail()

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

func _choose(target: Node2D) -> String:
	var distance := global_position.distance_to(target.global_position)
	var roll := _rng.randf()
	if is_fire_girl and roll < 0.22:
		return "fly"
	if distance < LASH_RANGE:
		return "lash" if roll < 0.55 else "spin"
	if distance < WHIP_REACH + 10.0:
		return "spin" if roll < 0.6 else "scorch"
	return "fireball" if roll < 0.6 else "scorch"

## Starts `which` (fireball, spin, scorch, lash or fly) against `target`, warning first.
func begin_attack(which: String, target: Node2D) -> void:
	_cancel_attack()
	attack = which
	_aim = target.global_position
	velocity = Vector2.ZERO
	_attack_in = _rng.randf_range(ATTACK_EVERY.x, ATTACK_EVERY.y)
	match which:
		"fireball":
			var way := _aim - global_position
			if way.length() > BALL_RANGE:
				_aim = global_position + way.normalized() * BALL_RANGE
			_aim = _walkable_or(_aim, target.global_position)
			shout("Catch!" if _rng.randf() < 0.5 else "Hot one!")
			_fx(Ball.new(self, global_position, _aim, BALL_FLIGHT, is_fire_girl))
			attack = ""
		"spin":
			_warn_left = SPIN_WARN
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(global_position, WHIP_REACH, WARN, self)))
			shout("Whips out!")
		"scorch":
			_warn_left = SCORCH_WARN
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(global_position, 18.0, WARN, self)))
			GlitchFx.afterimage(_sprite, GREEN)
			shout("Burn, burn!")
		"lash":
			_warn_left = LASH_WARN
			var line := Line2D.new()
			line.width = LASH_WIDTH * 2.0
			line.default_color = Color(RED, 0.35)
			line.points = PackedVector2Array([global_position, lash_end()])
			line.z_index = 60
			_warn_nodes.append(_fx(line))
		"fly":
			_fly_to = _flight_spot(target)
			_fly_from = global_position
			_fly_left = FLY_SECONDS
			flying = true
			_layer = collision_layer
			_mask = collision_mask
			collision_layer = 0
			collision_mask = 0
			_warn_nodes.append(_fx(Shadow.new(_fly_to, self)))
			shout("Up I go!")

func lash_end() -> Vector2:
	var way := _aim - global_position
	if way.length() < 1.0:
		way = Vector2.RIGHT
	return global_position + way.normalized() * LASH_LENGTH

func _release() -> void:
	_clear_warning()
	match attack:
		"spin":
			_spins_left = 2 if is_fire_girl else 1
			_start_spin()
			return
		"scorch":
			_fx(Scorch.new(self, global_position, _scorch_speeds()))
		"lash":
			var end := lash_end()
			SlashArc.swing(get_parent(), global_position, (end - global_position).normalized(), LASH_LENGTH, _rng.randf() < 0.5)
			for node in _hostiles():
				if Geometry2D.get_closest_point_to_segment(node.global_position, global_position, end).distance_to(node.global_position) <= LASH_WIDTH:
					node.take_damage(int(definition.get("whip_damage", 24)), global_position)
			GameAudio.play("swing")
	attack = ""

func _scorch_speeds() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in SCORCH_RAYS:
		out.append(_rng.randf_range(SCORCH_SPEED.x, SCORCH_SPEED.y) * (GIRL_SPEED if is_fire_girl else 1.0))
	return out

func _start_spin() -> void:
	_spin_left = SPIN_SECONDS
	_fx(Whips.new(self))
	hit_around(global_position, WHIP_REACH, int(definition.get("spin_damage", 26)))
	GameAudio.play("swing")

func _step_spin(delta: float) -> void:
	velocity = Vector2.ZERO
	_spin_left -= delta
	if _spin_left <= 0.0:
		_spins_left -= 1
		if _spins_left > 0:
			_start_spin()
		else:
			attack = ""

func _step_flight(delta: float) -> void:
	_fly_left -= delta
	var share := clampf(1.0 - _fly_left / FLY_SECONDS, 0.0, 1.0)
	global_position = _fly_from.lerp(_fly_to, share)
	_sprite.position.y = _rest_y - sin(share * PI) * FLY_HEIGHT
	velocity = Vector2.ZERO
	if _fly_left <= 0.0:
		_land()

func _land() -> void:
	flying = false
	_sprite.position.y = _rest_y
	collision_layer = _layer
	collision_mask = _mask
	_clear_warning()
	attack = ""
	hit_around(global_position, LANDING_RADIUS, int(definition.get("fireball_damage", 20)))
	var first := _rng.randf_range(0.0, TAU)
	for i in LANDING_FIRES:
		place_fire(global_position + Vector2.from_angle(first + TAU * i / LANDING_FIRES) * LANDING_RADIUS * Vector2(1.0, 0.62))
	_last_trail = global_position
	GameAudio.play("swing")

## A walkable spot FLY_DISTANCE away, on the far side of her target when there is one.
func _flight_spot(target: Node2D) -> Vector2:
	var world := _world()
	for attempt in 12:
		var angle := _rng.randf_range(0.0, TAU)
		if attempt < 6 and target != null:
			angle = (target.global_position - global_position).angle() + _rng.randf_range(-1.2, 1.2)
		var spot := global_position + Vector2.from_angle(angle) * _rng.randf_range(FLY_DISTANCE.x, FLY_DISTANCE.y)
		if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(spot):
			return spot
	return global_position + Vector2(FLY_DISTANCE.x, 0) if world == null else _walkable_or(global_position + Vector2(FLY_DISTANCE.x, 0), global_position)

func _leave_trail() -> void:
	if not _last_trail.is_finite() or global_position.distance_to(_last_trail) >= TRAIL_STEP:
		_last_trail = global_position
		place_fire(global_position + Vector2(0, 4))

func _step_hot_air(delta: float) -> void:
	_hot_tick -= delta
	if _hot_tick > 0.0:
		return
	_hot_tick = HOT_AIR_TICK
	var inside: Dictionary = {}
	for node in _hostiles():
		if node.global_position.distance_to(global_position) > HOT_AIR_RADIUS:
			continue
		var id := node.get_instance_id()
		var seconds := float(_hot_seconds.get(id, 0.0)) + HOT_AIR_TICK
		inside[id] = seconds
		node.take_damage(hot_air_amount(seconds), global_position)
	_hot_seconds = inside

## The Hot Air's hit for somebody who has been inside it for `seconds`.
func hot_air_amount(seconds: float) -> int:
	return int(definition.get("hot_air_damage", 4)) * maxi(1, ceili(seconds))

## How long `node` has been in her Hot Air without leaving.
func hot_air_seconds(node: Node) -> float:
	return float(_hot_seconds.get(node.get_instance_id(), 0.0))

## Lights a Fire at `at` when it is walkable floor and she has fewer than MAX_FIRES burning.
func place_fire(at: Vector2) -> Fire:
	var world := _world()
	if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(at):
		return null
	if fires().size() >= MAX_FIRES or get_parent() == null:
		return null
	for other in fires():
		if other.position.distance_to(at) < FIRE_RADIUS:
			return null
	var fire := Fire.new(self, at)
	get_parent().add_child(fire)
	return fire

## Her Fires still burning.
func fires() -> Array[Fire]:
	var out: Array[Fire] = []
	if not is_inside_tree():
		return out
	for node in get_tree().get_nodes_in_group(FIRES_OF):
		if node is Fire and node.get_meta("zeravica", 0) == get_instance_id() and not node.is_queued_for_deletion():
			out.append(node)
	return out

func clear_fires() -> void:
	for fire in fires():
		fire.queue_free()

func hit_around(at: Vector2, radius: float, amount: int) -> void:
	for node in _hostiles():
		if node.global_position.distance_to(at) <= radius:
			node.take_damage(amount, at)

## The soonest one of her moves lands on `target`, for the AI of Opto and Donat.
func seconds_until_hit(target: Node2D) -> float:
	var soonest := INF
	var p := target.global_position
	if _warn_left > 0.0:
		match attack:
			"spin":
				if p.distance_to(global_position) <= WHIP_REACH:
					soonest = _warn_left
			"lash":
				if Geometry2D.get_closest_point_to_segment(p, global_position, lash_end()).distance_to(p) <= LASH_WIDTH:
					soonest = _warn_left
			"scorch":
				if p.distance_to(global_position) <= SCORCH_REACH:
					soonest = _warn_left + SCORCH_LEAD
	if flying and p.distance_to(_fly_to) <= LANDING_RADIUS:
		soonest = minf(soonest, _fly_left)
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			if node is Ball and (node as Ball).boss == self and (node as Ball).to.distance_to(p) <= BALL_RADIUS + 2.0:
				soonest = minf(soonest, (node as Ball).left)
	return soonest

func _cancel_attack() -> void:
	attack = ""
	_warn_left = 0.0
	_spins_left = 0
	if flying:
		flying = false
		global_position = _fly_to
		collision_layer = _layer
		collision_mask = _mask
	if _sprite != null:
		_sprite.position.y = _rest_y
	velocity = Vector2.ZERO
	_clear_warning()

func _clear_warning() -> void:
	for node in _warn_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_warn_nodes.clear()

func _fx(node: Node2D) -> Node2D:
	node.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(node)
	return node

func _world() -> GameWorld:
	return get_tree().get_first_node_in_group("game_world") as GameWorld if is_inside_tree() else null

func _walkable_or(at: Vector2, fallback: Vector2) -> Vector2:
	var world := _world()
	if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(at):
		return at
	var spot := world.tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else fallback

static func flat_ring(radius: float, count: int = 28) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		points.append(Vector2.from_angle(TAU * i / count) * radius * Vector2(1.0, 0.62))
	return points

## A patch of green fire on the floor. It burns until put_out() (Opto's Hammer) or until she
## is beaten, and hurts whoever stands in it every FIRE_TICK. It waits while the fight is held.
class Fire extends Node2D:
	var boss: ZeravicaBoss
	var age := 0.0
	var _tick := FIRE_TICK
	var _out := -1.0

	func _init(by: ZeravicaBoss, at: Vector2) -> void:
		boss = by
		position = at
		z_index = 55
		set_meta("zeravica", by.get_instance_id())
		add_to_group(FIRE_GROUP)
		add_to_group(FIRES_OF)

	func put_out() -> void:
		if _out >= 0.0:
			return
		_out = 0.0
		remove_from_group(FIRE_GROUP)
		remove_from_group(FIRES_OF)

	func burning() -> bool:
		return _out < 0.0 and not is_queued_for_deletion()

	func _physics_process(delta: float) -> void:
		if _out >= 0.0:
			_out += delta
			queue_redraw()
			if _out > 0.4:
				queue_free()
			return
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		age += delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = FIRE_TICK
			boss.hit_around(position, FIRE_RADIUS, int(boss.definition.get("fire_damage", 8)))
		queue_redraw()

	func _draw() -> void:
		if _out >= 0.0:
			var t := _out / 0.4
			for i in 5:
				var x := (i - 2) * 3.0
				draw_circle(Vector2(x, -4.0 - t * 12.0 - i % 2 * 3.0), 2.5 * (1.0 - t) + 0.5, Color(0.75, 0.8, 0.75, 0.6 * (1.0 - t)))
			return
		draw_colored_polygon(ZeravicaBoss.flat_ring(FIRE_RADIUS, 16), Color(ZeravicaBoss.DARK, 0.35))
		for i in 5:
			var x := (i - 2) * 3.6
			var flicker := sin(age * 9.0 + i * 1.7) * 0.5 + 0.5
			var height := 7.0 + flicker * 6.0 - absf(i - 2) * 1.5
			var base := Vector2(x, 1.0)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-2.4, 0), base + Vector2(0, -height), base + Vector2(2.4, 0)]), Color(ZeravicaBoss.GREEN, 0.85))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-1.1, 0), base + Vector2(0, -height * 0.55), base + Vector2(1.1, 0)]), Color(ZeravicaBoss.PALE, 0.9))

## A fireball flying in an arc; the ring shows where it comes down. Fire Girl's splits in
## three when it lands.
class Ball extends Node2D:
	var boss: ZeravicaBoss
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var left := 0.0
	var whole := 0.0
	var split := false
	var radius := BALL_RADIUS

	func _init(by: ZeravicaBoss, start: Vector2, end: Vector2, seconds: float, splits: bool, ring: float = BALL_RADIUS) -> void:
		boss = by
		from = start
		to = end
		left = seconds
		whole = seconds
		split = splits
		radius = ring
		z_index = 60

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss) or boss.health <= 0:
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		left -= delta
		queue_redraw()
		if left > 0.0:
			return
		boss.hit_around(to, radius, int(boss.definition.get("fireball_damage", 20)))
		boss.place_fire(to)
		if split:
			var first := randf_range(0.0, TAU)
			for i in 3:
				var end := to + Vector2.from_angle(first + TAU * i / 3.0) * SPLIT_STEP * Vector2(1.0, 0.62)
				boss._fx(Ball.new(boss, to, boss._walkable_or(end, to), SPLIT_FLIGHT, false, BALL_RADIUS * 0.75))
		GameAudio.play("swing")
		queue_free()

	func _draw() -> void:
		var share := clampf(1.0 - left / whole, 0.0, 1.0)
		var ring := ZeravicaBoss.flat_ring(radius)
		for i in ring.size():
			ring[i] += to
		draw_colored_polygon(ring, Color(ZeravicaBoss.WARN, 0.12 + 0.3 * share))
		ring.append(ring[0])
		draw_polyline(ring, ZeravicaBoss.WARN, 1.0)
		var p := from.lerp(to, share) + Vector2(0, -sin(share * PI) * 46.0 - 10.0 * (1.0 - share))
		draw_circle(p, 4.5, Color(ZeravicaBoss.GREEN, 0.9))
		draw_circle(p, 2.2, ZeravicaBoss.PALE)

## The two whips going round her once.
class Whips extends Node2D:
	var boss: ZeravicaBoss
	var age := 0.0

	func _init(by: ZeravicaBoss) -> void:
		boss = by
		z_index = 70

	func _process(delta: float) -> void:
		age += delta
		if not is_instance_valid(boss) or age > SPIN_SECONDS:
			queue_free()
			return
		position = boss.global_position
		queue_redraw()

	func _draw() -> void:
		var t := age / SPIN_SECONDS
		# Eases in and out, so the whips crack out fast and slow at the end of the turn.
		var turn := TAU * (t * t * (3.0 - 2.0 * t))
		var fade := 1.0 - t * 0.6
		for side in 2:
			var start := turn + PI * side
			# Two faint copies behind the whip, then the whip itself.
			for ghost in [0.55, 0.28, 0.0]:
				_whip(start - ghost, fade * (1.0 - ghost * 1.4), ghost > 0.0)

	## One whip from her hand to the tip, bending back along the turn and getting thinner.
	func _whip(start: float, alpha: float, ghost: bool) -> void:
		var count := 14
		var points := PackedVector2Array()
		for i in count + 1:
			var k := float(i) / count
			var a := start - k * k * 0.9 + sin(age * 40.0 + k * 6.0) * 0.04 * k
			points.append(Vector2.from_angle(a) * WHIP_REACH * (0.12 + 0.88 * k) * Vector2(1.0, 0.62) + Vector2(0, -6))
		if not ghost:
			draw_polyline(points, Color(ZeravicaBoss.GREEN, alpha * 0.3), 7.0, true)
		for i in count:
			var k := float(i) / count
			var width := lerpf(4.5, 1.0, k)
			draw_line(points[i], points[i + 1], Color(ZeravicaBoss.GREEN, alpha), width)
			draw_line(points[i], points[i + 1], Color(ZeravicaBoss.PALE, alpha), maxf(width * 0.4, 1.0))
		if ghost:
			return
		var tip := points[count]
		draw_circle(tip, 3.0, Color(ZeravicaBoss.PALE, alpha))
		for j in 3:
			var spark := tip + Vector2.from_angle(age * 23.0 + j * 2.1) * (4.0 + 3.0 * sin(age * 31.0 + j))
			draw_circle(spark, 1.2, Color(ZeravicaBoss.GREEN, alpha))

## The scorched ground spreading from where she stood: a green glitch outline that grows
## unevenly, and the burning edge SCORCH_LEAD seconds behind it.
class Scorch extends Node2D:
	var boss: ZeravicaBoss
	var speeds := PackedFloat32Array()
	var age := 0.0
	var _burnt := PackedFloat32Array()
	var _next_fire := PackedFloat32Array()
	var _hit: Array = []

	func _init(by: ZeravicaBoss, at: Vector2, ray_speeds: PackedFloat32Array) -> void:
		boss = by
		position = at
		speeds = ray_speeds
		z_index = 52
		for i in speeds.size():
			_burnt.append(0.0)
			_next_fire.append(SCORCH_FIRE_STEP * 0.6)

	func reach(ray: int, seconds: float) -> float:
		return clampf(speeds[ray] * seconds, 0.0, SCORCH_REACH)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss) or boss.health <= 0:
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		age += delta
		queue_redraw()
		var burn := age - SCORCH_LEAD
		if burn <= 0.0:
			return
		for i in speeds.size():
			_burnt[i] = reach(i, burn)
			if i % 3 == 0 and _burnt[i] >= _next_fire[i]:
				boss.place_fire(position + Vector2.from_angle(TAU * i / speeds.size()) * _next_fire[i] * Vector2(1.0, 0.62))
				_next_fire[i] += SCORCH_FIRE_STEP
		for node in boss._hostiles():
			if node in _hit:
				continue
			var offset: Vector2 = (node.global_position - position) / Vector2(1.0, 0.62)
			var ray := posmod(roundi(offset.angle() / TAU * speeds.size()), speeds.size())
			if offset.length() <= _burnt[ray]:
				_hit.append(node)
				node.take_damage(int(boss.definition.get("scorch_damage", 14)), position)
		var done := true
		for i in speeds.size():
			if _burnt[i] < SCORCH_REACH:
				done = false
		if done:
			queue_free()

	func _draw() -> void:
		var outline := PackedVector2Array()
		var edge := PackedVector2Array()
		for i in speeds.size():
			var way := Vector2.from_angle(TAU * i / speeds.size()) * Vector2(1.0, 0.62)
			outline.append(way * reach(i, age))
			edge.append(way * _burnt[i])
		outline.append(outline[0])
		var flicker := 0.5 + 0.5 * sin(age * 30.0)
		draw_polyline(outline, Color(ZeravicaBoss.GREEN, 0.5 + 0.4 * flicker), 1.5)
		# Glitch stripes on the green floor.
		for i in range(0, speeds.size(), 4):
			var a := outline[i] * (0.3 + 0.5 * fmod(age * 3.0 + i * 0.13, 1.0))
			draw_line(a, a + Vector2(6, 0), Color(ZeravicaBoss.PALE, 0.5), 1.0)
		if age > SCORCH_LEAD:
			draw_colored_polygon(edge, Color(ZeravicaBoss.GREEN, 0.2))
			edge.append(edge[0])
			draw_polyline(edge, Color(ZeravicaBoss.PALE, 0.8), 2.0)

## Where she will land: a shadow that darkens, and a ring for the fire she lands in.
class Shadow extends Node2D:
	var boss: ZeravicaBoss

	func _init(at: Vector2, by: ZeravicaBoss) -> void:
		position = at
		boss = by
		z_index = 58

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var share := 1.0
		if is_instance_valid(boss):
			share = clampf(1.0 - boss._fly_left / FLY_SECONDS, 0.0, 1.0)
		draw_colored_polygon(ZeravicaBoss.flat_ring(6.0 + 6.0 * share, 18), Color(0, 0, 0, 0.2 + 0.35 * share))
		var ring := ZeravicaBoss.flat_ring(LANDING_RADIUS)
		ring.append(ring[0])
		draw_polyline(ring, ZeravicaBoss.WARN, 1.0)

## Fire Girl's Hot Air: a faint ring round her that shimmers.
class HotAir extends Node2D:
	var age := 0.0

	func _init() -> void:
		z_index = -1
		position = Vector2(0, 4)

	func _process(delta: float) -> void:
		age += delta
		queue_redraw()

	func _draw() -> void:
		var points := PackedVector2Array()
		for i in 41:
			var a := TAU * i / 40.0
			var wobble := 1.0 + 0.05 * sin(a * 6.0 + age * 5.0)
			points.append(Vector2.from_angle(a) * HOT_AIR_RADIUS * wobble * Vector2(1.0, 0.62))
		draw_polyline(points, Color(ZeravicaBoss.PALE, 0.16 + 0.08 * sin(age * 7.0)), 1.0)
		draw_colored_polygon(points.slice(0, 40), Color(ZeravicaBoss.GREEN, 0.05))
