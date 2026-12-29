class_name RajaTiger
extends SokolEnemy

## Raja of BugBeard's crew, turned into a tiger standing up like a man (art:
## tools/create_raja_tiger_concept.py), in the galley of Greblo's cruiser (CruiserEscape). He
## hates water: at half his health (escape_share) Žeravica's fire sets off the sprinklers and
## he runs (`escaped`, CruiserEscape plays it). Between his moves he walks up and claws like any
## fighter (Enemy); every SPECIAL_EVERY seconds one of three moves, each shown first in red:
##
## - pounce: a red line POUNCE_LENGTH long towards his target for POUNCE_WARN, then he leaps
##   along it; whoever is on it takes "pounce_damage". Stepping off the line dodges it.
## - swipes: a red ring round him for SWIPE_WARN, then SWIPES claw swipes, SWIPE_GAP apart,
##   "claw_damage" each to whoever is within SWIPE_RADIUS.
## - roar: a wide ring for ROAR_WARN, then "roar_damage" to everyone in it.
##
## On Touch (`touch`, set after configure) he fights the MC at the duck pond and can be beaten
## (escape_share 0). There the roar also stuns for ROAR_STUN seconds (their physics stops), and:
##
## - circling: between moves he runs round his target CIRCLE_RADIUS away until he is behind it
##   (opposite its facing), then a short red line and he lunges in for "claw_damage". The ring
##   is out of sword reach; whoever comes in to SWIPE_RADIUS gets a quick claw with no warning,
##   once every CIRCLE_CLAW_EVERY seconds.
## - tail: when his target is behind him (against `facing`) and close, a red arc behind him for
##   TAIL_WARN, then "tail_damage" to whoever is in it, pushed TAIL_PUSH away where that is walkable.
## - water: within WATER_NEAR of water (a map's Water layer, or ground that is not walkable inside
##   `water_area`: Touch draws its pond into the walls, so the caller sets the pond's rectangle) he panics for PANIC_SECONDS (panicking()): he shouts, stops
##   attacking, runs away from the water and takes PANIC_DAMAGE times the damage.

const SPECIAL_EVERY := Vector2(2.6, 3.8)
const POUNCE_WARN := 0.6
const POUNCE_LENGTH := 120.0
const POUNCE_WIDTH := 10.0
const POUNCE_SECONDS := 0.28
const SWIPE_WARN := 0.45
const SWIPES := 3
const SWIPE_GAP := 0.16
const SWIPE_RADIUS := 34.0
const ROAR_WARN := 0.85
const ROAR_RADIUS := 72.0
const ROAR_STUN := 0.8
## He circles out of sword reach and comes in for his attacks.
const CIRCLE_RADIUS := 70.0
## While circling, a quick claw with no warning at anyone who comes within SWIPE_RADIUS, this often.
const CIRCLE_CLAW_EVERY := 0.8
const CIRCLE_SPEED := 2.4
const REAR_WARN := 0.4
const REAR_EVERY := 1.6
const TAIL_WARN := 0.4
const TAIL_RADIUS := 40.0
const TAIL_PUSH := 20.0
const WATER_NEAR := 22.0
const PANIC_SECONDS := 3.0
const PANIC_CALM := 1.0
const PANIC_DAMAGE := 1.5
const RED := Color(1.0, 0.25, 0.3, 0.6)
const WET_ART := "res://assets/art/bugbeard/raja_tiger_wet.png"

var attack := ""
var _special_in := 1.8
var _warn_left := 0.0
var _warn_nodes: Array[Node2D] = []
var _aim := Vector2.ZERO
var _from := Vector2.ZERO
var _leap_left := 0.0
var _hit: Array = []
var _swipes_left := 0
var _swipe_wait := 0.0
var _rest_y := 0.0
var _leap_length := POUNCE_LENGTH
var _leap_damage := "pounce_damage"
## Which way he faces: the way of his last move or step.
var facing := Vector2.RIGHT
var _circle_angle := 0.0
var _rear_in := REAR_EVERY
var _last_special := ""
var _claw_in := 0.0
## Circling: 1 or -1 when he has turned to go round the other way; how long he has been blocked.
var _circle_turn := 0.0
var _blocked := 0.0
var _blocked_times := 0
## True when his last lunge from behind started where a wall stopped him, not behind his target.
var lunged_blocked := false
var _panic_left := 0.0
var _calm_left := 0.0
var _away := Vector2.ZERO
## Where blocked ground counts as water (see the class comment).
var water_area := Rect2()
## Touch mode: no escape, plus the stun, circling, tail and fear of water.
var touch := false:
	set(value):
		touch = value
		escape_share = 0.0 if value else 0.5

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.5
	_rest_y = _sprite.position.y if _sprite != null else 0.0

## Soaked through by the sprinklers: his wet art, and no more fighting.
func soak() -> void:
	_cancel_attack()
	_sprite.texture = load(WET_ART)

func _physics_process(delta: float) -> void:
	z_index = 100 + int(global_position.y)
	if has_escaped or health <= 0:
		velocity = Vector2.ZERO
		return
	if touch:
		_calm_left = maxf(0.0, _calm_left - delta)
		if _panic_left > 0.0:
			_step_panic(delta)
			return
		if _calm_left <= 0.0 and _leap_left <= 0.0 and _near_water():
			_panic()
			return
	if _leap_left > 0.0:
		_step_leap(delta)
		return
	if _swipes_left > 0:
		velocity = Vector2.ZERO
		_swipe_wait -= delta
		if _swipe_wait <= 0.0:
			_swipe()
		return
	if _warn_left > 0.0:
		_warn_left -= delta
		velocity = Vector2.ZERO
		if _warn_left <= 0.0:
			_release()
		return
	_special_in -= delta
	var target := _target()
	if _special_in <= 0.0 and target != null:
		_begin(_choose(target), target)
		return
	if touch and target != null:
		_circle(target, delta)
		return
	super._physics_process(delta)
	if velocity.length() > 1.0:
		facing = velocity.normalized()

func panicking() -> bool:
	return _panic_left > 0.0

## Water within WATER_NEAR: the side it is on, or Vector2.ZERO when there is none.
func _water_side() -> Vector2:
	var space := get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 16
	query.collide_with_bodies = true
	var world := get_tree().get_first_node_in_group("game_world")
	var loader = world.get("tiled_loader") if world != null else null
	var side := Vector2.ZERO
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		for reach in [WATER_NEAR * 0.5, WATER_NEAR]:
			var at: Vector2 = global_position + way * reach
			query.position = at
			var pond: bool = loader != null and water_area.has_point(at) and not loader.is_walkable_position(at)
			if pond or not space.intersect_point(query, 1).is_empty():
				side += way
				break
	return side

func _near_water() -> bool:
	return _water_side() != Vector2.ZERO

func _panic() -> void:
	_cancel_attack()
	_panic_left = PANIC_SECONDS
	var side := _water_side()
	_away = -side.normalized() if side.length() > 0.01 else Vector2.UP
	shout("Water! WATER!")

func _step_panic(delta: float) -> void:
	_panic_left -= delta
	velocity = _away * float(definition.get("speed", 64.0)) * 1.3
	facing = _away
	move_and_slide()
	if _panic_left <= 0.0:
		_panic_left = 0.0
		_calm_left = PANIC_CALM
		velocity = Vector2.ZERO

## Which way the target looks; toward him when it has no facing.
func _facing_of(target: Node2D) -> Vector2:
	var look = target.get("facing")
	if look is Vector2 and (look as Vector2).length() > 0.01:
		return (look as Vector2).normalized()
	var toward := global_position - target.global_position
	return toward.normalized() if toward.length() > 0.5 else Vector2.DOWN

## Running round the target, CIRCLE_RADIUS away, towards its back; from there a lunge.
func _circle(target: Node2D, delta: float) -> void:
	_rear_in -= delta
	_claw_in -= delta
	if _claw_in <= 0.0 and global_position.distance_to(target.global_position) <= SWIPE_RADIUS:
		_claw_in = CIRCLE_CLAW_EVERY
		var toward := target.global_position - global_position
		if toward.length() > 0.5:
			facing = toward.normalized()
		SlashArc.swing(get_parent(), global_position, facing, SWIPE_RADIUS, _rng.randf() < 0.5)
		for node in _hostiles():
			if node.global_position.distance_to(global_position) <= SWIPE_RADIUS:
				node.take_damage(int(definition.get("claw_damage", 14)), global_position)
	var from_target := global_position - target.global_position
	_circle_angle = from_target.angle() if from_target.length() > 0.5 else 0.0
	var behind := (-_facing_of(target)).angle()
	var gap := wrapf(behind - _circle_angle, -PI, PI)
	# The lunge from behind also when the target has come in closer than the ring.
	if absf(gap) < 0.5 and from_target.length() < CIRCLE_RADIUS + 14.0 and _rear_in <= 0.0:
		lunged_blocked = false
		_begin("rear", target)
		return
	# Blocked by a wall or the water: first round the other way, then a lunge from where he is.
	if _blocked > 0.4:
		_blocked = 0.0
		_blocked_times += 1
		if _blocked_times >= 2 and _rear_in <= 0.0:
			_blocked_times = 0
			_circle_turn = 0.0
			lunged_blocked = true
			_begin("rear", target)
			return
		_circle_turn = -signf(gap) if _circle_turn == 0.0 else -_circle_turn
	var step := clampf(gap, -CIRCLE_SPEED * delta, CIRCLE_SPEED * delta)
	if _circle_turn != 0.0:
		step = _circle_turn * CIRCLE_SPEED * delta
		if absf(gap) < 0.5:
			_circle_turn = 0.0
	var next := _circle_angle + step
	var spot := target.global_position + Vector2.from_angle(next) * CIRCLE_RADIUS
	var way := spot - global_position
	velocity = way.normalized() * float(definition.get("speed", 64.0)) * 1.4 if way.length() > 1.0 else Vector2.ZERO
	if velocity.length() > 1.0:
		facing = velocity.normalized()
	var before := global_position
	var wanted := velocity.length()
	move_and_slide()
	if wanted > 1.0 and global_position.distance_to(before) < wanted * delta * 0.25:
		_blocked += delta
	else:
		_blocked = maxf(0.0, _blocked - delta)
		if _blocked == 0.0 and absf(gap) < 0.5:
			_blocked_times = 0

func _behind_me(target: Node2D) -> bool:
	var toward := target.global_position - global_position
	return toward.length() <= TAIL_RADIUS and toward.normalized().dot(facing) < -0.3

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

func _choose(target: Node2D) -> String:
	var which := _pick(target)
	_last_special = which
	return which

func _pick(target: Node2D) -> String:
	var distance := global_position.distance_to(target.global_position)
	var roll := _rng.randf()
	# The tail only when someone is behind him, and never twice running: someone who stays at
	# his back would otherwise get nothing but tail sweeps, and see each one coming.
	if touch and _behind_me(target) and _last_special != "tail":
		return "tail"
	if distance < SWIPE_RADIUS + 6.0:
		return "swipes" if roll < 0.6 else "roar"
	if distance < POUNCE_LENGTH:
		return "pounce" if roll < 0.65 else "roar"
	return "pounce"

func _begin(which: String, target: Node2D) -> void:
	attack = which
	_aim = target.global_position
	velocity = Vector2.ZERO
	if which == "rear":
		_rear_in = REAR_EVERY
	else:
		_special_in = _rng.randf_range(SPECIAL_EVERY.x, SPECIAL_EVERY.y)
	_leap_length = POUNCE_LENGTH
	_leap_damage = "pounce_damage"
	if which != "tail" and (_aim - global_position).length() > 0.5:
		facing = (_aim - global_position).normalized()
	match which:
		"rear":
			_warn_left = REAR_WARN
			_leap_length = global_position.distance_to(_aim) + 8.0
			_leap_damage = "claw_damage"
			var way := Line2D.new()
			way.width = POUNCE_WIDTH * 2.0
			way.default_color = Color(RED, 0.3)
			way.points = PackedVector2Array([global_position, pounce_end()])
			way.z_index = 60
			_warn_nodes.append(_fx(way))
		"tail":
			_warn_left = TAIL_WARN
			_warn_nodes.append(_fx(TailArc.new(global_position, -facing)))
		"pounce":
			_warn_left = POUNCE_WARN
			var way := Line2D.new()
			way.width = POUNCE_WIDTH * 2.0
			way.default_color = Color(RED, 0.3)
			way.points = PackedVector2Array([global_position, pounce_end()])
			way.z_index = 60
			_warn_nodes.append(_fx(way))
			shout("Rrrr...")
		"swipes":
			_warn_left = SWIPE_WARN
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(global_position, SWIPE_RADIUS, RED, self)))
		"roar":
			_warn_left = ROAR_WARN
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(global_position, ROAR_RADIUS, RED, self)))

func pounce_end() -> Vector2:
	var way := _aim - global_position
	if way.length() < 1.0:
		way = Vector2.RIGHT
	return global_position + way.normalized() * _leap_length

func _release() -> void:
	_clear_warning()
	match attack:
		"pounce", "rear":
			_from = global_position
			_aim = pounce_end()
			_leap_left = POUNCE_SECONDS
			_hit.clear()
			return
		"swipes":
			_swipes_left = SWIPES
			_swipe_wait = 0.0
			return
		"roar":
			shout("ROAAARRR!")
			for node in _hostiles():
				if node.global_position.distance_to(global_position) <= ROAR_RADIUS:
					node.take_damage(int(definition.get("roar_damage", 18)), global_position)
				if touch and node.global_position.distance_to(global_position) <= ROAR_RADIUS:
					_stun(node)
			_fx(Shockwave.new(global_position))
			var world := get_tree().get_first_node_in_group("game_world")
			if world != null and world.has_method("shake_camera"):
				world.call("shake_camera", 0.35, 3.0)
		"tail":
			_fx(TailArc.new(global_position, -facing, true))
			for node in _hostiles():
				if _in_tail(node):
					node.take_damage(int(definition.get("tail_damage", 20)), global_position)
					_push(node)
	attack = ""

func _in_tail(node: Node2D) -> bool:
	var toward := node.global_position - global_position
	return toward.length() <= TAIL_RADIUS and (toward.length() < 4.0 or toward.normalized().dot(facing) < -0.3)

## Pushed TAIL_PUSH away from him, if the spot there is walkable.
func _push(node: Node2D) -> void:
	if not node is CharacterBody2D:
		return
	var way := node.global_position - global_position
	var spot := node.global_position + (way.normalized() if way.length() > 0.5 else -facing) * TAIL_PUSH
	var world := get_tree().get_first_node_in_group("game_world")
	var loader = world.get("tiled_loader") if world != null else null
	if loader != null and loader.is_walkable_position(spot):
		node.global_position = spot

## Stunned: the node's physics stops for ROAR_STUN seconds (the Player has no stun of its own).
func _stun(node: Node2D) -> void:
	if not node.is_physics_processing():
		return
	node.set_physics_process(false)
	if node is CharacterBody2D:
		(node as CharacterBody2D).velocity = Vector2.ZERO
	get_tree().create_timer(ROAR_STUN).timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.set_physics_process(true))

func _step_leap(delta: float) -> void:
	_leap_left -= delta
	var share := clampf(1.0 - _leap_left / POUNCE_SECONDS, 0.0, 1.0)
	var next := _from.lerp(_aim, share)
	velocity = (next - global_position) / maxf(delta, 0.001)
	move_and_slide()
	_sprite.position.y = _rest_y - sin(share * PI) * 12.0
	for node in _hostiles():
		if node in _hit:
			continue
		if Geometry2D.get_closest_point_to_segment(node.global_position, _from, global_position).distance_to(node.global_position) <= POUNCE_WIDTH:
			_hit.append(node)
			node.take_damage(int(definition.get(_leap_damage, 34)), global_position)
	if _leap_left <= 0.0:
		velocity = Vector2.ZERO
		_sprite.position.y = _rest_y
		if attack == "rear":
			# The lunge ends in a claw at whoever he stopped next to.
			for node in _hostiles():
				if not node in _hit and node.global_position.distance_to(global_position) <= SWIPE_RADIUS:
					node.take_damage(int(definition.get("claw_damage", 14)), global_position)
			SlashArc.swing(get_parent(), global_position, facing, SWIPE_RADIUS, true)
		attack = ""

func _swipe() -> void:
	_swipes_left -= 1
	_swipe_wait = SWIPE_GAP
	var toward := _aim - global_position
	var target := _target()
	if target != null:
		toward = target.global_position - global_position
	if toward.length() > 0.5:
		facing = toward.normalized()
	SlashArc.swing(get_parent(), global_position, toward.normalized() if toward.length() > 0.5 else Vector2.RIGHT, SWIPE_RADIUS, _swipes_left % 2 == 0)
	for node in _hostiles():
		if node.global_position.distance_to(global_position) <= SWIPE_RADIUS:
			node.take_damage(int(definition.get("claw_damage", 14)), global_position)
	if _swipes_left <= 0:
		attack = ""

func seconds_until_hit(target: Node2D) -> float:
	if _warn_left <= 0.0:
		return INF
	match attack:
		"pounce", "rear":
			return _warn_left if Geometry2D.get_closest_point_to_segment(target.global_position, global_position, pounce_end()).distance_to(target.global_position) <= POUNCE_WIDTH else INF
		"swipes":
			return _warn_left if target.global_position.distance_to(global_position) <= SWIPE_RADIUS else INF
		"roar":
			return _warn_left if target.global_position.distance_to(global_position) <= ROAR_RADIUS else INF
		"tail":
			return _warn_left if _in_tail(target) else INF
	return INF

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if panicking():
		amount = roundi(amount * PANIC_DAMAGE)
	super.take_damage(amount, source_position)
	if has_escaped:
		_cancel_attack()

func _cancel_attack() -> void:
	attack = ""
	_warn_left = 0.0
	_leap_left = 0.0
	_swipes_left = 0
	velocity = Vector2.ZERO
	if _sprite != null:
		_sprite.position.y = _rest_y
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

## The roar going out: a ring that grows and fades.
class Shockwave extends Node2D:
	var age := 0.0

	func _init(at: Vector2) -> void:
		position = at
		z_index = 70

	func _process(delta: float) -> void:
		age += delta
		if age > 0.4:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var points := PackedVector2Array()
		var radius := RajaTiger.ROAR_RADIUS * (0.4 + age * 1.5)
		for i in 33:
			points.append(Vector2.from_angle(TAU * i / 32.0) * radius * Vector2(1.0, 0.62))
		draw_polyline(points, Color(1.0, 0.85, 0.5, 1.0 - age / 0.4), 2.0)

## The tail sweep: a half ring behind him, faint while it warns, bright when it hits.
class TailArc extends Node2D:
	var way := Vector2.LEFT
	var hit := false
	var age := 0.0

	func _init(at: Vector2, toward: Vector2, striking: bool = false) -> void:
		position = at
		way = toward.normalized() if toward.length() > 0.01 else Vector2.LEFT
		hit = striking
		z_index = 70

	func _process(delta: float) -> void:
		if hit:
			age += delta
			if age > 0.25:
				queue_free()
				return
		queue_redraw()

	func _draw() -> void:
		var points := PackedVector2Array([Vector2.ZERO])
		for i in 13:
			points.append(Vector2.from_angle(way.angle() - PI * 0.6 + PI * 1.2 * i / 12.0) * RajaTiger.TAIL_RADIUS)
		if hit:
			points.remove_at(0)
			draw_polyline(points, Color(1.0, 0.85, 0.5, 1.0 - age / 0.25), 3.0)
		else:
			draw_colored_polygon(points, Color(RajaTiger.RED, 0.3))
