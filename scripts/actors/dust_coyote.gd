class_name DustCoyote
extends FlagshipAdmin

## One of the Dust Coyotes on the Lasta's deck (CoyoteRaidWorld; their look in
## tools/create_coyotes_concept.py, sprites in assets/art/coyotes/). The game
## has no guns: they fight with hacker magic, rope, dynamite and a bow. Between
## their powers they fight with ordinary blows (Enemy); the plain riders are
## ordinary Enemies with sabres.
##
## Each power comes from its GameData entry ("power"), and each shows a
## warning first:
## - "wands" (Sundown): every WANDS_EVERY seconds faint lines show a fan
##   towards the nearest of the other team for WANDS_WARN, then his two bolt
##   wands fire WANDS_BOLTS light bolts along it, one after another, each
##   hitting the first body it meets for "bolt_damage". Then his wands
##   recharge: for RECHARGE_SECONDS he stands still and every hit on him does
##   RECHARGE_TAKEN times its damage.
##   He does not go down: at YIELD_SHARE of his health he yields (`yielded`),
##   drops his wands and stands out of the fight, for the talk afterwards.
## - "lasso" (Lasso): every LASSO_EVERY seconds a rope ring shows under the
##   nearest of the other team for LASSO_WARN; whoever is still in it is pulled
##   to his feet (PULL_SECONDS), hurt for "lasso_damage", and held there for
##   HOLD_SECONDS (netted(): the world's movement_factor stops them).
## - "dynamite" (Dolly): every DYNAMITE_EVERY seconds she throws a lit stick
##   at where the nearest of the other team stands. It lands and a red ring
##   with a burning fuse shows for FUSE seconds, then it blows: "dynamite_damage"
##   to everyone in BLAST_RADIUS, and half of it to her own side.
## - "longbow" (Deadeye): he keeps KEEP_OFF from the other team, backing off
##   when they come closer. Every ARROW_EVERY seconds a red sight line follows
##   his target for AIM_TRACK, then holds still and brightens for AIM_LOCK, and
##   one heavy arrow flies along it for "arrow_damage" to the first body it
##   meets. Stepping off the line once it holds dodges it.
## Opto's shield stops bolts and arrows, as it stops the Admins' knives.

signal yielded

const WANDS_EVERY := 5.0
const WANDS_WARN := 0.5
const WANDS_BOLTS := 6
const WANDS_GAP := 0.08
const WANDS_SPREAD := 0.8
const BOLT_SPEED := 230.0
const BOLT_RANGE := 200.0
const RECHARGE_SECONDS := 2.2
const RECHARGE_TAKEN := 1.5
const YIELD_SHARE := 0.2
const BOLT_COLOR := Color("c8f0ff")

const LASSO_EVERY := 5.5
const LASSO_WARN := 0.8
const LASSO_RADIUS := 16.0
const PULL_SECONDS := 0.3
const HOLD_SECONDS := 1.0
const ROPE := Color("d6ba78")

const DYNAMITE_EVERY := 4.5
const THROW_FLIGHT := 0.5
const FUSE := 1.2
const BLAST_RADIUS := 26.0

const ARROW_EVERY := 4.0
const AIM_TRACK := 0.7
const AIM_LOCK := 0.45
const ARROW_SPEED := 380.0
const ARROW_RANGE := 340.0
const KEEP_OFF := 90.0

const REACH_OF := {"wands": 170.0, "lasso": 150.0, "dynamite": 170.0, "longbow": 300.0}

var yields := false
var has_yielded := false
var _recharge_left := 0.0
var _bolts_left := 0
var _bolt_gap := 0.0
var _aim_line: Line2D
var _aim_target: Node2D

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	escape_share = YIELD_SHARE if power == "wands" else 0.0
	yields = power == "wands"
	if power == "longbow":
		_power_cooldown = 1.5

func _physics_process(delta: float) -> void:
	if has_yielded:
		velocity = Vector2.ZERO
		return
	if health <= 0:
		super._physics_process(delta)
		return
	if _bolts_left > 0:
		velocity = Vector2.ZERO
		_bolt_gap -= delta
		if _bolt_gap <= 0.0:
			_fire_bolt()
		return
	if _recharge_left > 0.0:
		_recharge_left -= delta
		velocity = Vector2.ZERO
		return
	if power == "longbow" and _warn_left > 0.0:
		_track_aim()
	if power == "longbow" and _warn_left <= 0.0 and _back_off(delta):
		_power_cooldown -= delta
		return
	super._physics_process(delta)

func _power_target() -> Node2D:
	if not REACH_OF.has(power):
		return super._power_target()
	var best: Node2D = null
	var best_distance := float(REACH_OF[power])
	for node in _hostiles():
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best

func _begin_power(target: Node2D) -> void:
	if not REACH_OF.has(power):
		super._begin_power(target)
		return
	_aim = target.global_position
	velocity = Vector2.ZERO
	facing = (_aim - global_position).normalized()
	match power:
		"wands":
			_warn_left = WANDS_WARN
			_power_cooldown = WANDS_EVERY
			var fan := WandFan.new(global_position + Vector2(0, -12), (_aim - global_position).angle())
			_warn_nodes.append(_fx(fan))
			shout("Draw!")
		"lasso":
			_warn_left = LASSO_WARN
			_power_cooldown = LASSO_EVERY
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(_aim, LASSO_RADIUS, Color(ROPE, 0.7), self)))
			shout("Yee-haw!")
		"dynamite":
			_warn_left = 0.25
			_power_cooldown = DYNAMITE_EVERY
			shout("Catch!")
		"longbow":
			_warn_left = AIM_TRACK + AIM_LOCK
			_power_cooldown = ARROW_EVERY
			_aim_target = target
			_aim_line = Line2D.new()
			_aim_line.width = 1.0
			_aim_line.default_color = Color(1.0, 0.3, 0.25, 0.35)
			_aim_line.z_index = 899
			_warn_nodes.append(_fx(_aim_line))
			_track_aim()

func _release() -> void:
	if not REACH_OF.has(power):
		super._release()
		return
	_clear_warning()
	match power:
		"wands":
			_bolts_left = WANDS_BOLTS
			_bolt_gap = 0.0
		"lasso":
			for node in _hostiles():
				if node.global_position.distance_to(_aim) <= LASSO_RADIUS + 4.0:
					_rope(node)
					break
		"dynamite":
			_fx(Dynamite.new(self, global_position + Vector2(0, -16), _aim))
		"longbow":
			var from := global_position + Vector2(0, -12)
			_fx(Arrow.new(self, from, (_aim + Vector2(0, -10) - from).normalized()))
			_aim_target = null
			_aim_line = null

## Deadeye's sight line follows his target until it holds still.
func _track_aim() -> void:
	if not is_instance_valid(_aim_line):
		return
	if _warn_left > AIM_LOCK and is_instance_valid(_aim_target):
		_aim = _aim_target.global_position
	elif _warn_left <= AIM_LOCK:
		_aim_line.default_color = Color(1.0, 0.2, 0.15, 0.8)
		_aim_line.width = 2.0
	var from := global_position + Vector2(0, -12)
	var direction := (_aim + Vector2(0, -10) - from).normalized()
	_aim_line.points = PackedVector2Array([from, from + direction * ARROW_RANGE])

## Deadeye keeps his distance: true while he is stepping back from someone.
func _back_off(_delta: float) -> bool:
	var nearest: Node2D = null
	var best := KEEP_OFF
	for node in _hostiles():
		var distance := global_position.distance_to(node.global_position)
		if distance < best:
			nearest = node
			best = distance
	if nearest == null:
		return false
	var away := (global_position - nearest.global_position).normalized()
	_move_toward(global_position + away * 40.0, float(definition.get("speed", 52.0)))
	return true

## Lasso's rope: the body is pulled to his feet and held there a moment.
func _rope(body: Node2D) -> void:
	var spot := global_position + facing * 18.0
	body.take_damage(int(definition.get("lasso_damage", 10)), global_position)
	body.set_meta("netted_until", Engine.get_physics_frames() + int((PULL_SECONDS + HOLD_SECONDS) * Engine.physics_ticks_per_second))
	var world := get_tree().get_first_node_in_group("game_world")
	if world != null and world.has_method("_walkable"):
		spot = world._walkable(spot)
	var rope := RopeLine.new(self, body)
	_fx(rope)
	var tween := body.create_tween()
	tween.tween_property(body, "global_position", spot, PULL_SECONDS)
	shout("Gotcha!")

func _fire_bolt() -> void:
	_bolt_gap = WANDS_GAP
	var i := WANDS_BOLTS - _bolts_left
	var base := (_aim - global_position).angle()
	var angle := base + WANDS_SPREAD * (float(i) / (WANDS_BOLTS - 1) - 0.5)
	# Left wand, right wand, in turn.
	var hand := Vector2(-6 if i % 2 == 0 else 6, -10)
	_fx(LightBolt.new(self, global_position + hand, Vector2.from_angle(angle)))
	_bolts_left -= 1
	if _bolts_left == 0:
		_recharge_left = RECHARGE_SECONDS
		shout("Dry...")

## True while his wands recharge: he is open.
func recharging() -> bool:
	return _recharge_left > 0.0

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if has_yielded:
		return
	if _recharge_left > 0.0 and amount > 0:
		amount = int(ceil(amount * RECHARGE_TAKEN))
	super.take_damage(amount, source_position)

## Sundown does not run: he yields, out of the fight, and stays for the talk.
func _on_escaped() -> void:
	if not yields:
		super._on_escaped()
		return
	_warn_left = 0.0
	_bolts_left = 0
	_recharge_left = 0.0
	_clear_warning()
	has_yielded = true
	remove_from_group("damageable")
	modulate = Color(0.85, 0.85, 0.85)
	shout("All right! All right. I yield.")
	yielded.emit()

## Everyone in `radius` of `at` takes `amount`: both sides (Dolly's dynamite).
func blast(at: Vector2, radius: float, amount: int) -> void:
	var bodies: Array = []
	bodies.append_array(_hostiles())
	bodies.append_array(_allies())
	bodies.append(self)
	for node in bodies:
		if is_instance_valid(node) and node.global_position.distance_to(at) <= radius:
			# Her own side takes half: they know to flinch.
			var own: bool = node is Enemy and not node in _hostiles()
			node.take_damage(amount / 2 if own else amount, at)

# ---------- shots ----------

## The faint lines of Sundown's fan, shown before the bolts fly.
class WandFan extends Node2D:
	var angle := 0.0

	func _init(at: Vector2, aim_angle: float) -> void:
		position = at
		angle = aim_angle
		z_index = 899

	func _draw() -> void:
		for i in DustCoyote.WANDS_BOLTS:
			var a := angle + DustCoyote.WANDS_SPREAD * (float(i) / (DustCoyote.WANDS_BOLTS - 1) - 0.5)
			draw_line(Vector2.ZERO, Vector2.from_angle(a) * DustCoyote.BOLT_RANGE * 0.6, Color(DustCoyote.BOLT_COLOR, 0.35), 1.0)

## A shot that flies straight and hits the first body of the other team it meets.
class Shot extends Node2D:
	var coyote: DustCoyote
	var direction := Vector2.RIGHT
	var travelled := 0.0
	var speed := 200.0
	var reach := 200.0
	var damage_key := ""

	func _init(by: DustCoyote, start: Vector2, dir: Vector2) -> void:
		coyote = by
		position = start
		direction = dir
		rotation = dir.angle()
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(coyote) or not coyote.is_physics_processing():
			if not is_instance_valid(coyote):
				queue_free()
			return
		var step := speed * delta
		position += direction * step
		travelled += step
		if FlagshipAdmin.at_shield(get_tree(), position) != null:
			queue_free()
			return
		for node in coyote._hostiles():
			if (node.global_position + Vector2(0, -10)).distance_to(position) <= FlagshipAdmin.STAR_HIT + 2.0:
				node.take_damage(int(coyote.definition.get(damage_key, 12)), position)
				queue_free()
				return
		if travelled >= reach:
			queue_free()

class LightBolt extends Shot:
	func _init(by: DustCoyote, start: Vector2, dir: Vector2) -> void:
		super(by, start, dir)
		speed = DustCoyote.BOLT_SPEED
		reach = DustCoyote.BOLT_RANGE
		damage_key = "bolt_damage"

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 3.0, Color(DustCoyote.BOLT_COLOR, 0.3))
		draw_line(Vector2(-3, 0), Vector2(2, 0), DustCoyote.BOLT_COLOR, 2.0)

class Arrow extends Shot:
	func _init(by: DustCoyote, start: Vector2, dir: Vector2) -> void:
		super(by, start, dir)
		speed = DustCoyote.ARROW_SPEED
		reach = DustCoyote.ARROW_RANGE
		damage_key = "arrow_damage"

	func _draw() -> void:
		draw_line(Vector2(-9, 0), Vector2(2, 0), Color("8a5a38"), 1.5)
		draw_line(Vector2(2, 0), Vector2(5, 0), Color("d8dce8"), 2.0)
		draw_line(Vector2(-9, 0), Vector2(-6, -2), Color("f6f4ec"), 1.0)
		draw_line(Vector2(-9, 0), Vector2(-6, 2), Color("f6f4ec"), 1.0)

## Dolly's dynamite: thrown in an arc, it lands and burns its fuse, then blows.
class Dynamite extends Node2D:
	var coyote: DustCoyote
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var t := 0.0
	var fuse := DustCoyote.FUSE
	var landed := false
	var ring: Node2D

	func _init(by: DustCoyote, start: Vector2, land: Vector2) -> void:
		coyote = by
		from = start
		to = land
		position = start
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(coyote):
			_clear()
			return
		if not coyote.is_physics_processing():
			return
		queue_redraw()
		if not landed:
			t += delta
			var k := clampf(t / DustCoyote.THROW_FLIGHT, 0.0, 1.0)
			position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * 24.0)
			rotation += delta * 12.0
			if k >= 1.0:
				landed = true
				rotation = 0.0
				ring = FlagshipAdmin.Ring.new(to, DustCoyote.BLAST_RADIUS, FlagshipAdmin.WARN_COLOR, coyote)
				ring.add_to_group(FlagshipAdmin.FX_GROUP)
				get_parent().add_child(ring)
			return
		fuse -= delta
		if fuse <= 0.0:
			coyote.blast(to, DustCoyote.BLAST_RADIUS, int(coyote.definition.get("dynamite_damage", 30)))
			var boom := Boom.new(to)
			boom.add_to_group(FlagshipAdmin.FX_GROUP)
			get_parent().add_child(boom)
			_clear()

	func _clear() -> void:
		if is_instance_valid(ring):
			ring.queue_free()
		queue_free()

	func _draw() -> void:
		draw_rect(Rect2(-2, -4, 4, 8), Color("c63e34"))
		draw_rect(Rect2(-2, -1, 4, 1), Color("1c1730"))
		if landed and fmod(fuse * 10.0, 1.0) < 0.6:
			draw_circle(Vector2(1, -6), 1.5, Color("ffe278"))

## The blast: a quick flash that fades.
class Boom extends Node2D:
	var life := 0.35

	func _init(at: Vector2) -> void:
		position = at
		z_index = 901

	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()

	func _draw() -> void:
		var k := 1.0 - life / 0.35
		draw_circle(Vector2.ZERO, DustCoyote.BLAST_RADIUS * (0.4 + 0.6 * k), Color(1.0, 0.85, 0.35, 0.7 * (1.0 - k)))
		draw_circle(Vector2.ZERO, DustCoyote.BLAST_RADIUS * 0.4 * (1.0 - k), Color(0.85, 0.25, 0.2, 0.8 * (1.0 - k)))

## Lasso's rope, from his hand to whom he pulls, while it holds.
class RopeLine extends Node2D:
	var coyote: DustCoyote
	var on: Node2D

	func _init(by: DustCoyote, body: Node2D) -> void:
		coyote = by
		on = body
		z_index = 899

	func _process(_delta: float) -> void:
		if not is_instance_valid(coyote) or not is_instance_valid(on) or not FlagshipAdmin.netted(on):
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var from := coyote.global_position + Vector2(4, -14) - global_position
		var to := on.global_position + Vector2(0, -10) - global_position
		draw_line(from, to, DustCoyote.ROPE, 1.0)
		draw_arc(to, 6.0, 0.0, TAU, 12, DustCoyote.ROPE, 1.0)
