class_name BigLocust
extends SokolEnemy

## The locusts from the hatch of BugBeard's ship (LocustShip), which his glitch enlarges in the air.
## Three kinds, each beaten in its own way:
##
## - touch_jumper: it jumps at people from far away. A ring shows where it comes down. Nothing hits
##   it in the air, and it rests a moment after each jump.
## - touch_shellback: blades slide off its shell. Opto's Hammer cracks the shell for good, a Ground
##   Trap lets blades reach the soft side, and a Ground Wave turns it on its back for TIPPED_SECONDS.
## - touch_spitter: it keeps its distance and spits (Spit). The spit leaves a Puddle that goes
##   through armor; Opto's shield and a Ground Wall stop it in the air.

const ART := "res://assets/art/touch/props/locust_%s.png"
const PICTURES := {"touch_jumper": "jumper", "touch_shellback": "shell", "touch_spitter": "spitter"}
const GREEN := Color("8cd65a")
const ARRIVE_SECONDS := 1.0
const CROUCH_SECONDS := 0.5
const JUMP_SECONDS := 0.75
const JUMP_REACH := 190.0
const JUMP_HEIGHT := 58.0
const LAND_RADIUS := 20.0
const REST_SECONDS := 1.3
const TIPPED_SECONDS := 2.5
const SPIT_NEAR := 110.0
const SPIT_FAR := 170.0
const SPIT_WARN := 0.5

## "arrive", "walk", "crouch", "air", "rest" or "spit".
var move := "walk"
var cracked := false
var _tipped := 0.0
var _move_t := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _base := Vector2.ZERO
var _lift := 0.0
var _ring: Node2D
var _wait := 0.8
var _clang := 0.0

static func create(kind: String, at: Vector2, number: int) -> BigLocust:
	var locust := BigLocust.new()
	locust.configure(kind, ART % PICTURES[kind], at, "story_%s_%d" % [kind, number])
	return locust

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.0
	_base = _sprite.position
	_wait = _rng.randf_range(0.5, 1.2)

## Out of the hatch at `from`, growing on the way, and down where it stands now.
func arrive(from: Vector2) -> void:
	_from = from
	_to = global_position
	_begin("arrive")
	_leave_ground()
	_warn(_to, LAND_RADIUS)

func airborne() -> bool:
	return move in ["arrive", "air"]

## True while blades can hurt a shellback.
func open_to_blades() -> bool:
	return enemy_id != "touch_shellback" or cracked or _tipped > 0.0 or GroundGlitch.trapped(self)

func knocked_by_ground() -> void:
	if enemy_id == "touch_shellback":
		_tipped = TIPPED_SECONDS

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if health <= 0 or amount <= 0 or airborne():
		return
	if enemy_id == "touch_shellback" and OptoFighter.Shapes.hammering and not cracked:
		cracked = true
		_sprite.texture = load(ART % "shell_cracked")
		shout("CRACK")
	if not open_to_blades():
		if _clang <= 0.0:
			_clang = 0.8
			shout("*clank*")
			GameAudio.play("hull", 200)
		return
	super.take_damage(amount, source_position)

func _die() -> void:
	_clear_ring()
	super._die()

func _exit_tree() -> void:
	_clear_ring()

func _begin(what: String) -> void:
	move = what
	_move_t = 0.0

func _physics_process(delta: float) -> void:
	_clang = maxf(0.0, _clang - delta)
	_tipped = maxf(0.0, _tipped - delta)
	_move_t += delta
	z_index = 100 + int(global_position.y)
	_sprite.flip_v = _tipped > 0.0
	queue_redraw()
	match move:
		"arrive":
			_step_arrive()
			return
		"air":
			_step_air()
			return
	if _tipped > 0.0 or health <= 0:
		velocity = Vector2.ZERO
		return
	if enemy_id == "touch_shellback":
		super._physics_process(delta)
		var near := _target()
		if near != null:
			_sprite.flip_h = near.global_position.x < global_position.x
		return
	var target := _target()
	if target == null:
		velocity = Vector2.ZERO
		return
	_ground_repath_timer = maxf(0.0, _ground_repath_timer - delta)
	_label.visible = true
	if move != "crouch":
		_sprite.flip_h = target.global_position.x < global_position.x
	_wait -= delta
	if enemy_id == "touch_jumper":
		_step_jumper(target)
	else:
		_step_spitter(target)

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

# ---------- out of the hatch ----------

func _step_arrive() -> void:
	var share := clampf(_move_t / ARRIVE_SECONDS, 0.0, 1.0)
	# Its size goes up in steps, as his glitch takes hold.
	var size := 0.2 + 0.2 * floorf(share * 4.0)
	_sprite.scale = Vector2.ONE * size
	_lift = 30.0 * (1.0 - share) + sin(share * PI) * 60.0
	_sprite.position = _base * size + (_from - _to) * (1.0 - share) + Vector2(0, -_lift)
	_sprite.modulate = Color(0.6, 1.0, 0.5) if fmod(share * 4.0, 1.0) < 0.4 else Color.WHITE
	if share >= 1.0:
		_touch_down()

# ---------- the jumper ----------

func _step_jumper(target: Node2D) -> void:
	velocity = Vector2.ZERO
	match move:
		"rest":
			if _move_t >= REST_SECONDS:
				_begin("walk")
		"crouch":
			_sprite.scale = Vector2(1.08, 0.82)
			_sprite.position = Vector2(_base.x * 1.08, _base.y * 0.82)
			if GroundGlitch.trapped(self):
				_clear_ring()
				_unsquash()
				_begin("walk")
				_wait = 0.6
			elif _move_t >= CROUCH_SECONDS:
				_unsquash()
				_from = global_position
				_begin("air")
				_leave_ground()
				GameAudio.play("swing")
		_:
			if global_position.distance_to(target.global_position) > JUMP_REACH:
				_move_toward(target.global_position, float(definition["speed"]))
			elif _wait <= 0.0 and not GroundGlitch.trapped(self):
				_wait = _rng.randf_range(0.4, 1.0)
				_to = _open_place(target.global_position)
				_warn(_to, LAND_RADIUS)
				_begin("crouch")

func _step_air() -> void:
	var share := clampf(_move_t / JUMP_SECONDS, 0.0, 1.0)
	global_position = _from.lerp(_to, share)
	_lift = sin(share * PI) * JUMP_HEIGHT
	_sprite.position = _base + Vector2(0, -_lift)
	if share >= 1.0:
		_touch_down()

func _touch_down() -> void:
	_lift = 0.0
	_unsquash()
	_sprite.modulate = Color.WHITE
	global_position = _to
	collision_layer = ArenaTeams.TEAM_LAYERS[1]
	add_to_group("damageable")
	_clear_ring()
	GameAudio.play("hit", 200)
	for node in _hostiles():
		if node.global_position.distance_to(_to) <= LAND_RADIUS:
			node.take_damage(int(definition["damage"]), _to)
	_begin("rest" if enemy_id == "touch_jumper" else "walk")

## In the air nothing reaches it, and no trap holds it.
func _leave_ground() -> void:
	collision_layer = 0
	remove_from_group("damageable")

func _unsquash() -> void:
	_sprite.scale = Vector2.ONE
	_sprite.position = _base

# ---------- the spitter ----------

func _step_spitter(target: Node2D) -> void:
	var away := global_position - target.global_position
	if move == "spit":
		velocity = Vector2.ZERO
		_sprite.modulate = Color(0.75, 1.0, 0.45)
		if _move_t >= SPIT_WARN:
			_sprite.modulate = Color.WHITE
			_begin("walk")
			get_parent().add_child(Spit.new(self, global_position + Vector2(0, -16), _open_place(target.global_position)))
			GameAudio.play("swing")
		return
	if _wait <= 0.0 and away.length() < SPIT_FAR + 30.0:
		_wait = float(definition["attack_cooldown"]) + _rng.randf_range(0.0, 0.8)
		_begin("spit")
	elif away.length() < SPIT_NEAR:
		var step := away.normalized() if away.length() > 1.0 else Vector2.RIGHT
		velocity = step * float(definition["speed"])
		move_and_slide()
	elif away.length() > SPIT_FAR:
		_move_toward(target.global_position, float(definition["speed"]))
	else:
		velocity = Vector2.ZERO

# ---------- shared ----------

func _open_place(at: Vector2) -> Vector2:
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	if world == null or world.tiled_loader == null:
		return at
	var spot := world.tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func _warn(at: Vector2, radius: float) -> void:
	_clear_ring()
	_ring = LocustShip.Danger.new(at, radius, LocustShip.WARN_LOCUST, self)
	get_parent().add_child.call_deferred(_ring)

func _clear_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null

func seconds_until_hit(target: Node2D) -> float:
	if enemy_id == "touch_shellback":
		return super.seconds_until_hit(target)
	if _to.distance_to(target.global_position) > LAND_RADIUS:
		return INF
	match move:
		"arrive": return ARRIVE_SECONDS - _move_t
		"crouch": return CROUCH_SECONDS - _move_t + JUMP_SECONDS
		"air": return JUMP_SECONDS - _move_t
	return INF

## Its shadow, smaller the higher it is.
func _draw() -> void:
	var on_ground := _to - global_position if move == "arrive" else Vector2.ZERO
	var size := 15.0 - minf(7.0, _lift * 0.1)
	draw_set_transform(on_ground, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0.1, 0.08, 0.14, 0.32))
	draw_set_transform(Vector2.ZERO)

## What a spitter spits: it flies in an arc to where its target stood.
class Spit extends Node2D:
	const FLIGHT := 0.9
	const RADIUS := 17.0
	var maker: BigLocust
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var t := 0.0
	var _ring: Node2D

	func _init(by: BigLocust, start: Vector2, goal: Vector2) -> void:
		maker = by
		from = start
		to = goal
		z_index = 3050
		add_to_group(FlagshipAdmin.FX_GROUP)

	func _ready() -> void:
		_ring = LocustShip.Danger.new(to, RADIUS, Color(0.55, 0.9, 0.3, 0.7), self)
		get_parent().add_child.call_deferred(_ring)

	func _exit_tree() -> void:
		if is_instance_valid(_ring):
			_ring.queue_free()

	## Where it is over the ground.
	func ground() -> Vector2:
		return from.lerp(to, clampf(t / FLIGHT, 0.0, 1.0))

	func _physics_process(delta: float) -> void:
		if LocustShip.frozen(get_tree()):
			return
		t += delta
		queue_redraw()
		if LocustShip.sheltered(get_tree(), ground()):
			GameAudio.play("hit", 200)
			queue_free()
		elif t >= FLIGHT:
			var share := int(GameData.enemy("touch_spitter")["puddle_damage"])
			get_parent().add_child(Puddle.new(to, share))
			queue_free()

	func _draw() -> void:
		var share := clampf(t / FLIGHT, 0.0, 1.0)
		var at := (ground() + Vector2(0, -sin(share * PI) * 46.0)).round()
		draw_circle(at, 4.0, Color("2a2430"))
		draw_circle(at, 3.0, BigLocust.GREEN)
		draw_rect(Rect2(at + Vector2(-2, -2), Vector2(2, 1)), Color(0.9, 1.0, 0.7))
		for i in 3:
			draw_rect(Rect2((at - (to - from).normalized() * (6.0 + i * 4.0)).round(), Vector2(2, 2)), Color(BigLocust.GREEN, 0.7 - i * 0.2))

## What the spit leaves on the ground. Its bites go through armor and give no invulnerability.
class Puddle extends Node2D:
	const SECONDS := 6.0
	const RADIUS := 17.0
	const EVERY := 0.6
	var damage := 4
	var danger_radius := RADIUS
	var t := 0.0
	var _next := 0.3

	func _init(at: Vector2, hurt: int) -> void:
		position = at
		damage = hurt
		z_index = 61
		add_to_group(FlagshipAdmin.FX_GROUP)
		add_to_group(LocustShip.STEP_OUT)

	func _physics_process(delta: float) -> void:
		if LocustShip.frozen(get_tree()):
			return
		t += delta
		_next -= delta
		queue_redraw()
		if t >= SECONDS:
			queue_free()
			return
		if _next > 0.0:
			return
		_next = EVERY
		for body in LocustShip.members(get_tree()):
			if body.global_position.distance_to(global_position) > RADIUS or OptoFighter.shielded(body):
				continue
			if body is Player:
				GameState.damage_player(damage, true)
				GameAudio.play("hit", 300)
			elif body is RaidSoldier:
				body.take_damage(damage + (body as RaidSoldier).armor, global_position)

	func _draw() -> void:
		var fade := clampf((SECONDS - t) / 0.8, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, RADIUS, Color(0.2, 0.32, 0.12, 0.75 * fade))
		draw_circle(Vector2(-1, -1), RADIUS - 2.0, Color(0.46, 0.74, 0.26, 0.8 * fade))
		draw_circle(Vector2(-4, -5), RADIUS * 0.4, Color(0.68, 0.92, 0.42, 0.7 * fade))
		draw_set_transform(Vector2.ZERO)
		for i in 5:
			var age := fmod(t * 0.9 + i * 0.2, 1.0)
			draw_rect(Rect2(Vector2(cos(i * 2.4) * 10.0, sin(i * 2.4) * 5.0 - age * 7.0).round(), Vector2(2, 2)), Color(0.8, 1.0, 0.55, (1.0 - age) * fade))
