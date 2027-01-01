class_name HankBoss
extends SokolEnemy

## Hank of BugBeard's crew, in the gallery of the fencing school on Touch (TouchWorld). He fights
## with fireworks, and every rocket shows where it will come down first (a ring on the floor):
##
## - fan: FAN rockets spread out towards his target, all landing at once after FAN_WARN.
## - line: LINE rockets landing one after another along a line through his target.
## - stars: one big rocket over his target; it bursts after STAR_WARN and STAR_SPARKS sparks
##   come down on a ring round it a moment later.
## - barrage, under BARRAGE_SHARE of his health: everything at once, BARRAGE rockets round the
##   gallery over a couple of seconds.
## Close in he hits with the rocket tube like any fighter (Enemy).
##
## He sidesteps ordinary blows: a hit that is not Davor's Cut (DonatFighter.cutting) misses him
## EVADE_CHANCE of the time while his sidestep is ready (every EVADE_EVERY seconds). Davor's Cut
## has no wind-up, so he never sees it coming.
## In the hall and arena, Hitbox Slip moves the spot that takes hits away from his body.
## His body keeps firing, then dashes to the bright copy in the last SLIP_DASH seconds.
## Hitting the copy hurts him without a sidestep; the dash itself deals no damage.

const FAN := 5
const FAN_WARN := 0.9
const FAN_DISTANCE := 64.0
const LINE := 6
const LINE_STEP := 20.0
const LINE_WARN := 0.6
const LINE_GAP := 0.14
const STAR_WARN := 1.0
const STAR_SPARKS := 8
const STAR_RING := 40.0
const BARRAGE := 14
const BARRAGE_SHARE := 0.3
const SHELL_RADIUS := 15.0
const EVADE_CHANCE := 0.85
const EVADE_EVERY := 0.5
const EVADE_STEP := 22.0
const SLIP_SECONDS := 1.65
const SLIP_REST := 7.0
const SLIP_DISTANCE := 58.0
const SLIP_TELL := 0.3
const SLIP_DASH := 0.18
const ATTACK_EVERY := Vector2(1.6, 2.4)
const COLORS := [Color("ff5d6c"), Color("ffd447"), Color("6ee7ff"), Color("b07bff"), Color("8cff7a")]
const RED := Color(1.0, 0.3, 0.3, 0.6)
## Lines he shouts when a blow misses him.
const MISSES := ["Too slow!", "Ole!", "Missed me!", "Over here!"]

var attack := ""
var done := false
var dodges := 0
var _attack_in := 1.4
var _evade_ready := 0.0
var _barrage_done := false
var _word_wait := 0.0
var slip_enabled := true
var _slip_wait := 4.0
var _slip_left := 0.0
var _hurtbox: SlippedHitbox
var _body_layer := 0
var _slip_from := Vector2.ZERO
var _slip_to := Vector2.ZERO
var _joining := false
var _join_from := Vector2.ZERO

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.0

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if health <= 0 or amount <= 0 or is_instance_valid(_hurtbox):
		return
	if not DonatFighter.cutting and _evade_ready <= 0.0 and _rng.randf() < EVADE_CHANCE:
		_evade(source_position)
		return
	_hurt(amount, source_position)

func _hurt(amount: int, from: Vector2) -> void:
	super.take_damage(amount, from)
	if health <= 0:
		_end_slip()
	if health > 0 and not _barrage_done and health <= max_health * BARRAGE_SHARE:
		_barrage_done = true
		_attack_in = 0.0
		attack = "barrage"

## A quick step to the side, away from the blow.
func _evade(from: Vector2) -> void:
	_evade_ready = EVADE_EVERY
	dodges += 1
	var away := global_position - from
	if away.length() < 1.0:
		away = Vector2.RIGHT
	var side := away.normalized().orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	for way: Vector2 in [side, -side, away.normalized()]:
		var there := global_position + way * EVADE_STEP
		if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(there):
			GlitchFx.afterimage(_sprite)
			global_position = there
			break
	if _word_wait <= 0.0:
		_word_wait = 1.4
		shout(MISSES[_rng.randi() % MISSES.size()])

func _physics_process(delta: float) -> void:
	z_index = 100 + int(global_position.y)
	_evade_ready = maxf(0.0, _evade_ready - delta)
	_word_wait = maxf(0.0, _word_wait - delta)
	if health <= 0 or done:
		velocity = Vector2.ZERO
		return
	_attack_in -= delta
	var target := _target()
	_step_slip(delta, target)
	if _joining:
		velocity = Vector2.ZERO
		return
	if target != null and _attack_in <= 0.0:
		_fire(attack if attack != "" else _choose(target), target)
		attack = ""
		return
	super._physics_process(delta)

func _step_slip(delta: float, target: Node2D) -> void:
	if is_instance_valid(_hurtbox):
		_slip_left -= delta
		if _slip_left <= SLIP_DASH:
			if not _joining:
				_joining = true
				_join_from = global_position
				GlitchFx.afterimage(_sprite)
			global_position = _join_from.lerp(_hurtbox.global_position, clampf(1.0 - _slip_left / SLIP_DASH, 0.0, 1.0))
			if _slip_left <= 0.0:
				_end_slip()
		else:
			var travel := clampf((SLIP_SECONDS - _slip_left) / SLIP_TELL, 0.0, 1.0)
			_hurtbox.global_position = _slip_from.lerp(_slip_to, travel)
		return
	_slip_wait = maxf(0.0, _slip_wait - delta)
	if slip_enabled and _slip_wait <= 0.0 and target != null and global_position.distance_to(target.global_position) < 70.0:
		_start_slip(target.global_position)

func _start_slip(threat: Vector2) -> bool:
	var step := (global_position - threat).normalized()
	if step.is_zero_approx():
		step = Vector2.RIGHT
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	_slip_wait = 0.5
	for way: Vector2 in [step, step.orthogonal(), -step.orthogonal(), -step]:
		var clear := true
		if world != null and world.tiled_loader != null:
			for i in range(1, 9):
				if not world.tiled_loader.is_walkable_position(global_position + way * (SLIP_DISTANCE * i / 8.0)):
					clear = false
					break
		if not clear:
			continue
		_joining = false
		_slip_from = global_position
		_slip_to = _slip_from + way * SLIP_DISTANCE
		_slip_wait = SLIP_REST
		_slip_left = SLIP_SECONDS
		_body_layer = collision_layer
		_hurtbox = SlippedHitbox.new(self)
		_hurtbox.position = position
		var teams := _teams()
		if teams != null:
			teams.register(_hurtbox, teams.team_of(self), false, "Hank's hitbox", "hank_hitbox")
		get_parent().add_child(_hurtbox)
		collision_layer = 0
		add_to_group("shifted_hitbox_owner")
		remove_from_group("damageable")
		shout("Hitbox Slip!")
		return true
	return false

func _end_slip() -> void:
	if not is_instance_valid(_hurtbox):
		return
	if health > 0 and not is_queued_for_deletion():
		global_position = _hurtbox.global_position
	_joining = false
	_hurtbox.collision_layer = 0
	_hurtbox.remove_from_group("damageable")
	_hurtbox.queue_free()
	_hurtbox = null
	remove_from_group("shifted_hitbox_owner")
	if health > 0 and not is_queued_for_deletion():
		collision_layer = _body_layer
		add_to_group("damageable")
	_evade_ready = 1.0

func _exit_tree() -> void:
	if is_instance_valid(_hurtbox):
		_hurtbox.queue_free()

## A target with no attacks or health of its own. It sends hits straight to Hank.
class SlippedHitbox extends Enemy:
	var hank: HankBoss

	func _init(owner_body: HankBoss) -> void:
		hank = owner_body
		enemy_id = "hank_hitbox"
		collision_layer = hank.collision_layer
		collision_mask = 0
		var hit_shape := hank._collision.duplicate() as CollisionShape2D
		add_child(hit_shape)
		var echo := hank._sprite.duplicate() as Sprite2D
		echo.modulate = Color("efa3ff")
		add_child(echo)
		var ring := Line2D.new()
		for i in range(17):
			var angle := TAU * i / 16.0
			ring.add_point(Vector2(cos(angle) * 11.0, sin(angle) * 5.0))
		ring.width = 1.5
		ring.default_color = Color("ffd1ff")
		add_child(ring)

	func _ready() -> void:
		add_to_group("damageable")

	func _physics_process(_delta: float) -> void:
		z_index = 100 + int(global_position.y)

	func seconds_until_hit(target: Node2D) -> float:
		return hank.seconds_until_hit(target) if is_instance_valid(hank) else INF

	func take_damage(amount: int, from: Vector2 = Vector2.ZERO) -> void:
		if amount > 0 and is_instance_valid(hank) and hank._hurtbox == self and not OptoFighter.shielded(self):
			hank._hurt(amount, from)

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

func _choose(target: Node2D) -> String:
	var distance := global_position.distance_to(target.global_position)
	var roll := _rng.randf()
	if distance < 40.0:
		return "fan" if roll < 0.6 else "stars"
	return "line" if roll < 0.4 else ("stars" if roll < 0.7 else "fan")

func _fire(which: String, target: Node2D) -> void:
	var aim := target.global_position
	var toward := aim - global_position
	if toward.length() < 1.0:
		toward = Vector2.RIGHT
	var way := toward.normalized()
	_attack_in = _rng.randf_range(ATTACK_EVERY.x, ATTACK_EVERY.y)
	velocity = Vector2.ZERO
	match which:
		"fan":
			shout("Fan!")
			for i in FAN:
				var angle := (i - (FAN - 1) / 2.0) * 0.32
				_shell(global_position + way.rotated(angle) * maxf(FAN_DISTANCE, toward.length()), FAN_WARN)
		"line":
			var start := aim - way * LINE_STEP * 2.0
			for i in LINE:
				_shell(start + way * LINE_STEP * i, LINE_WARN + LINE_GAP * i)
		"stars":
			shout("Look up!")
			_shell(aim, STAR_WARN, SHELL_RADIUS * 1.3)
			var first := _rng.randf_range(0.0, TAU)
			for i in STAR_SPARKS:
				_shell(aim + Vector2.from_angle(first + TAU * i / STAR_SPARKS) * STAR_RING * Vector2(1.0, 0.62), STAR_WARN + 0.45, SHELL_RADIUS * 0.7)
		"barrage":
			shout("Grand finale!")
			_attack_in = 3.2
			for i in BARRAGE:
				var at := aim + Vector2(_rng.randf_range(-80, 80), _rng.randf_range(-46, 46))
				_shell(at, 0.8 + 0.16 * i)

func _shell(at: Vector2, seconds: float, radius: float = SHELL_RADIUS) -> void:
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(at):
		return
	var shell := Shell.new(self, at, seconds, radius, COLORS[_rng.randi() % COLORS.size()])
	shell.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(shell)

func hit_around(at: Vector2, radius: float, amount: int) -> void:
	for node in _hostiles():
		if node.global_position.distance_to(at) <= radius:
			node.take_damage(amount, at)

## The soonest a rocket comes down on `target`, for Donat's AI.
func seconds_until_hit(target: Node2D) -> float:
	var soonest := INF
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if node is Shell and (node as Shell).boss == self and (node as Shell).position.distance_to(target.global_position) <= (node as Shell).radius + 2.0:
			soonest = minf(soonest, (node as Shell).left)
	return soonest

## A rocket on its way: a ring where it will come down, a streak of light falling, a burst.
## It waits while the fight is held.
class Shell extends Node2D:
	var boss: HankBoss
	var left := 0.0
	var whole := 0.0
	var radius := 15.0
	var color := Color.WHITE
	var _burst := -1.0

	func _init(by: HankBoss, at: Vector2, seconds: float, ring: float, light: Color) -> void:
		boss = by
		position = at
		left = seconds
		whole = seconds
		radius = ring
		color = light
		z_index = 60

	func _physics_process(delta: float) -> void:
		if _burst >= 0.0:
			_burst += delta
			queue_redraw()
			if _burst > 0.35:
				queue_free()
			return
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		left -= delta
		queue_redraw()
		if left <= 0.0:
			boss.hit_around(position, radius, int(boss.definition.get("rocket_damage", 22)))
			_burst = 0.0
			z_index = 900
			GameAudio.play("swing")

	func _draw() -> void:
		var flat := Vector2(1.0, 0.62)
		if _burst >= 0.0:
			var t := _burst / 0.35
			for i in 10:
				var d := Vector2.from_angle(TAU * i / 10.0) * radius * (0.4 + t * 1.2) * flat
				draw_line(d * 0.5, d, Color(color, 1.0 - t), 2.0)
			draw_circle(Vector2.ZERO, radius * 0.5 * (1.0 - t), Color(1, 1, 1, 1.0 - t))
			return
		var share := clampf(1.0 - left / whole, 0.0, 1.0)
		var points := PackedVector2Array()
		for i in 28:
			points.append(Vector2.from_angle(TAU * i / 28.0) * radius * flat)
		draw_colored_polygon(points, Color(HankBoss.RED, 0.12 + 0.3 * share))
		points.append(points[0])
		draw_polyline(points, HankBoss.RED, 1.0)
		if share > 0.55:
			var top := Vector2(0, -160.0 * (1.0 - (share - 0.55) / 0.45))
			draw_line(top, top + Vector2(0, -14), color, 2.0)
			draw_circle(top, 2.0, Color.WHITE)
