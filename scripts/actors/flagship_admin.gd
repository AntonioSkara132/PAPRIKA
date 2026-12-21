class_name FlagshipAdmin
extends SokolEnemy

## One of the six new Admins who guard Sevina's flagship (FlagshipWorld; the
## approved designs in tools/create_sevina_admins_concept.py, their sprites in
## assets/art/flagship/admins/). Names are placeholders.
##
## Like the Sokoli they do not die in the rooms on the way: at a third of their
## health (SokolEnemy.escape_share) an Admin shouts `escape_line`, runs for
## `exit_point` and leaves the fight (`left`); Sevina brings them all back in
## the Brain. Between their powers they fight with ordinary blows (Enemy).
##
## Each Admin's power comes from its GameData entry ("power"):
## - "ball" (the Gunner): every BALL_EVERY seconds he lobs a cannonball at the
##   nearest of the other team. A red ring shows where it will land for
##   BALL_WARN seconds (he stands still, winding up); it lands for
##   "ball_damage" on everyone in BALL_RADIUS, then bounces once BOUNCE_DISTANCE
##   further on (its ring shows as it lands) for "bounce_damage" in
##   BOUNCE_RADIUS. Stepping out of the ring dodges it.
## - "stars" (the Samurai): every STARS_EVERY seconds he throws a fan of
##   STARS shuriken at the nearest of the other team. Faint lines show the fan
##   for STARS_WARN seconds; each star flies STAR_SPEED up to STAR_RANGE and
##   hits the first body it meets for "star_damage". Moving across the fan
##   dodges it.
## - "knives" (the Bosun): every KNIVES_EVERY seconds a volley of KNIVES
##   knives at the nearest of the other team, after a short KNIVES_WARN; each
##   hits the first body it meets for "knife_damage". Every BANISH_EVERY-th
##   throw is instead his Banishing knife: a violet line shows its way for
##   BANISH_WARN seconds, aimed at a hacker companion if one is in reach, and
##   the knife flies slower. What it does to whom it hits (try_banish):
##   * anyone inside Opto's shield: the shield holds, nothing happens (and the
##     knife stops at the bubble, as every knife and star does);
##   * the MC: nothing, he is a Brine (the words "Nothing happens");
##   * anyone wearing the Kizaru (Elite) Armor: the armor holds, a knife's hit;
##   * a hacker glitching as it lands (DonatFighter.glitching): it passes through;
##   * any other hacker of the party (a RaidSoldier companion): banished, out of
##     the rest of the fight (the world's banish());
##   * anyone else (the KUD and soldiers are no hackers): a knife's hit.
## Their shots and rings pause with the fight: they move only while the Admin
## who made them is processing (the world's _hold_fight stops him).

signal left

const FX_GROUP := "flagship_fx"
const BALL_EVERY := 4.5
const BALL_WARN := 1.0
const BALL_FLIGHT := 0.6
const BALL_ARC := 28.0
const BALL_RADIUS := 22.0
const BOUNCE_DISTANCE := 46.0
const BOUNCE_FLIGHT := 0.45
const BOUNCE_ARC := 14.0
const BOUNCE_RADIUS := 15.0
const STARS_EVERY := 3.5
const STARS_WARN := 0.4
const STARS := 5
const STARS_SPREAD := 0.55
const STAR_SPEED := 220.0
const STAR_RANGE := 170.0
const STAR_HIT := 8.0
const KNIVES_EVERY := 3.0
const KNIVES_WARN := 0.3
const KNIVES := 3
const KNIVES_SPREAD := 0.24
const KNIFE_SPEED := 240.0
const KNIFE_RANGE := 190.0
const BANISH_EVERY := 3
const BANISH_WARN := 0.8
const BANISH_SPEED := 170.0
const VIOLET := Color(0.72, 0.45, 1.0)
## The power reaches this far: beyond it he walks in first.
const POWER_REACH := 180.0
## How long he takes to run off before he is gone, at most.
const RUN_OFF_SECONDS := 4.0
const FIRST_POWER := 2.0
const WARN_COLOR := Color(1.0, 0.25, 0.2, 0.55)

var power := ""
var exit_point := Vector2.INF
var escape_line := "Enough! The Kizaru will hear of this!"
var _power_cooldown := FIRST_POWER
var _warn_left := 0.0
var _warn_nodes: Array[Node2D] = []
var _aim := Vector2.ZERO
var _run_time := 0.0
var _gone := false
var _throws := 0
var _banish_throw := false

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	power = String(definition.get("power", ""))
	relentless = true
	escaped.connect(_on_escaped)

func _physics_process(delta: float) -> void:
	if _gone:
		return
	if has_escaped:
		_run_off(delta)
		return
	if health <= 0:
		super._physics_process(delta)
		return
	if _warn_left > 0.0:
		_warn_left -= delta
		velocity = Vector2.ZERO
		if _warn_left <= 0.0:
			_release()
		return
	_power_cooldown -= delta
	if _power_cooldown <= 0.0 and power != "":
		var target := _power_target()
		if target != null:
			_begin_power(target)
			return
	super._physics_process(delta)

func _power_target() -> Node2D:
	var best: Node2D = null
	var best_distance := POWER_REACH
	for node in _hostiles():
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best

func _begin_power(target: Node2D) -> void:
	_aim = target.global_position
	velocity = Vector2.ZERO
	match power:
		"ball":
			_warn_left = BALL_WARN
			_power_cooldown = BALL_EVERY
			_warn_nodes.append(_fx(Ring.new(_aim, BALL_RADIUS, WARN_COLOR, self)))
			shout("Fire in the hole!")
		"stars":
			_warn_left = STARS_WARN
			_power_cooldown = STARS_EVERY
			var fan := Fan.new(global_position + Vector2(0, -12), (_aim - global_position).angle(), self)
			_warn_nodes.append(_fx(fan))
		"knives":
			_throws += 1
			_power_cooldown = KNIVES_EVERY
			_banish_throw = _throws % BANISH_EVERY == 0
			if _banish_throw:
				var hacker := _hacker_in_reach()
				if hacker != null:
					_aim = hacker.global_position
				_warn_left = BANISH_WARN
				var way := Line2D.new()
				way.width = 3.0
				way.default_color = Color(VIOLET, 0.5)
				way.points = PackedVector2Array([global_position + Vector2(0, -12), global_position + Vector2(0, -12) + (_aim - global_position).normalized() * KNIFE_RANGE])
				way.z_index = 899
				_warn_nodes.append(_fx(way))
				shout("This one's special.")
			else:
				_warn_left = KNIVES_WARN

func _release() -> void:
	_clear_warning()
	match power:
		"ball":
			var ball := CannonBall.new(self, global_position + Vector2(0, -16), _aim)
			_fx(ball)
		"stars":
			var base := (_aim - global_position).angle()
			for i in STARS:
				var angle := base + STARS_SPREAD * (float(i) / (STARS - 1) - 0.5)
				_fx(Shuriken.new(self, global_position + Vector2(0, -12), Vector2.from_angle(angle)))
		"knives":
			var base := (_aim - global_position).angle()
			if _banish_throw:
				_fx(Knife.new(self, global_position + Vector2(0, -12), Vector2.from_angle(base), true))
				return
			for i in KNIVES:
				var angle := base + KNIVES_SPREAD * (float(i) / (KNIVES - 1) - 0.5)
				_fx(Knife.new(self, global_position + Vector2(0, -12), Vector2.from_angle(angle), false))

func _clear_warning() -> void:
	for node in _warn_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_warn_nodes.clear()

func _fx(node: Node2D) -> Node2D:
	node.add_to_group(FX_GROUP)
	get_parent().add_child(node)
	return node

## Everyone of the other team within `radius` of `at` takes `amount`, once.
func hit_around(at: Vector2, radius: float, amount: int) -> void:
	for node in _hostiles():
		if node.global_position.distance_to(at) <= radius:
			node.take_damage(amount, at)

## A hacker of the other team within reach, the nearest: what the Banishing knife goes for.
func _hacker_in_reach() -> Node2D:
	var best: Node2D = null
	var best_distance := POWER_REACH
	for node in _hostiles():
		if node is RaidSoldier and not node.has_meta("elite_armor"):
			var distance := global_position.distance_to(node.global_position)
			if distance < best_distance:
				best = node
				best_distance = distance
	return best

## The Banishing knife lands on `body`.
func try_banish(body: Node2D) -> void:
	var damage := int(definition.get("knife_damage", 14))
	if OptoFighter.shielded(body):
		_words(body, "The shield holds")
		return
	if body is Player:
		_words(body, "Nothing happens")
		body.take_damage(damage, global_position)
		return
	if body.has_meta("elite_armor"):
		_words(body, "The armor holds")
		body.take_damage(damage, global_position)
		return
	if body.has_method("glitching") and body.glitching():
		_words(body, "Glitched through")
		return
	var world := get_tree().get_first_node_in_group("game_world")
	if body is RaidSoldier and world != null and world.has_method("banish"):
		world.banish(body)
		return
	body.take_damage(damage, global_position)

## Violet words over `body` that float up and fade.
func _words(body: Node2D, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.size = Vector2(120, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", VIOLET)
	label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.z_index = 980
	label.add_to_group(FX_GROUP)
	get_parent().add_child(label)
	label.global_position = body.global_position + Vector2(-60, -44)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 10, 1.2)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.5)
	tween.tween_callback(label.queue_free)

# ---------- running off ----------

func _on_escaped() -> void:
	_warn_left = 0.0
	_clear_warning()
	shout(escape_line)
	_run_time = 0.0

func _run_off(delta: float) -> void:
	_run_time += delta
	if exit_point.is_finite() and global_position.distance_to(exit_point) > 12.0 and _run_time < RUN_OFF_SECONDS:
		_move_toward(exit_point, float(definition.get("speed", 50.0)) * 1.4)
		return
	velocity = Vector2.ZERO
	if _run_time > 1.0 or exit_point.is_finite():
		_leave()

func _leave() -> void:
	_gone = true
	_label.visible = false
	remove_from_group("damageable")
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.4)
	fade.tween_callback(func() -> void:
		left.emit()
		queue_free())

# ---------- shots and rings ----------

## True when a knife or star at `at` has reached one of Opto's shields (as
## the shield stops hostile arrows: OptoShield._physics_process).
static func at_shield(tree: SceneTree, at: Vector2) -> OptoFighter.OptoShield:
	for shield in tree.get_nodes_in_group("opto_shield"):
		if shield is OptoFighter.OptoShield and (shield as OptoFighter.OptoShield).covers(at + Vector2(0, 8)):
			return shield
	return null

## A ring on the floor: where a cannonball will land.
class Ring extends Node2D:
	var radius := 20.0
	var color := Color.RED
	var maker: Node

	func _init(at: Vector2, ring_radius: float, ring_color: Color, by: Node) -> void:
		position = at
		radius = ring_radius
		color = ring_color
		maker = by
		z_index = 60

	func _draw() -> void:
		var flat := Vector2(1.0, 0.62)
		var points := PackedVector2Array()
		for i in 33:
			points.append(Vector2.from_angle(TAU * i / 32.0) * radius * flat)
		draw_colored_polygon(points, Color(color, color.a * 0.35))
		draw_polyline(points, color, 1.0)

## The fan of the Samurai's throw, shown before the stars fly.
class Fan extends Node2D:
	var angle := 0.0

	func _init(at: Vector2, aim_angle: float, _by: Node) -> void:
		position = at
		angle = aim_angle
		z_index = 899

	func _draw() -> void:
		for i in FlagshipAdmin.STARS:
			var a := angle + FlagshipAdmin.STARS_SPREAD * (float(i) / (FlagshipAdmin.STARS - 1) - 0.5)
			draw_line(Vector2.ZERO, Vector2.from_angle(a) * FlagshipAdmin.STAR_RANGE * 0.5, Color(1.0, 1.0, 1.0, 0.35), 1.0)

## The Gunner's cannonball: it flies in an arc, lands, bounces once and is gone.
class CannonBall extends Node2D:
	var admin: FlagshipAdmin
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var flight := FlagshipAdmin.BALL_FLIGHT
	var arc := FlagshipAdmin.BALL_ARC
	var bounced := false
	var t := 0.0
	var bounce_ring: Node2D

	func _init(by: FlagshipAdmin, start: Vector2, land: Vector2) -> void:
		admin = by
		from = start
		to = land
		position = start
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(admin) or not admin.is_physics_processing():
			if not is_instance_valid(admin):
				queue_free()
			return
		t += delta
		var k := clampf(t / flight, 0.0, 1.0)
		position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * arc)
		queue_redraw()
		if k < 1.0:
			return
		if not bounced:
			admin.hit_around(to, FlagshipAdmin.BALL_RADIUS, int(admin.definition.get("ball_damage", 30)))
			bounced = true
			var along := (to - from).normalized()
			from = to
			to = to + along * FlagshipAdmin.BOUNCE_DISTANCE
			flight = FlagshipAdmin.BOUNCE_FLIGHT
			arc = FlagshipAdmin.BOUNCE_ARC
			t = 0.0
			bounce_ring = FlagshipAdmin.Ring.new(to, FlagshipAdmin.BOUNCE_RADIUS, FlagshipAdmin.WARN_COLOR, admin)
			bounce_ring.add_to_group(FlagshipAdmin.FX_GROUP)
			get_parent().add_child(bounce_ring)
			return
		admin.hit_around(to, FlagshipAdmin.BOUNCE_RADIUS, int(admin.definition.get("bounce_damage", 18)))
		if is_instance_valid(bounce_ring):
			bounce_ring.queue_free()
		queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 4.0, Color("1c1730"))
		draw_circle(Vector2.ZERO, 3.0, Color("3a3a48"))
		draw_circle(Vector2(-1, -1), 1.0, Color("8a8aa0"))

## One of the Samurai's stars.
class Shuriken extends Node2D:
	var admin: FlagshipAdmin
	var direction := Vector2.RIGHT
	var travelled := 0.0
	var spin := 0.0

	func _init(by: FlagshipAdmin, start: Vector2, dir: Vector2) -> void:
		admin = by
		position = start
		direction = dir
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(admin) or not admin.is_physics_processing():
			if not is_instance_valid(admin):
				queue_free()
			return
		var step := FlagshipAdmin.STAR_SPEED * delta
		position += direction * step
		travelled += step
		spin += delta * 20.0
		queue_redraw()
		if FlagshipAdmin.at_shield(get_tree(), position) != null:
			queue_free()
			return
		var feet := position + Vector2(0, 12)
		for node in admin._hostiles():
			if node.global_position.distance_to(feet) <= FlagshipAdmin.STAR_HIT or (node.global_position + Vector2(0, -10)).distance_to(position) <= FlagshipAdmin.STAR_HIT:
				node.take_damage(int(admin.definition.get("star_damage", 12)), position)
				queue_free()
				return
		if travelled >= FlagshipAdmin.STAR_RANGE:
			queue_free()

	func _draw() -> void:
		for i in 4:
			var a := spin + i * PI / 2.0
			draw_line(Vector2.ZERO, Vector2.from_angle(a) * 3.5, Color("d8dce8"), 1.5)
		draw_circle(Vector2.ZERO, 1.0, Color("1c1730"))

## One of the Bosun's knives; a Banishing knife is violet and slower.
class Knife extends Node2D:
	var admin: FlagshipAdmin
	var direction := Vector2.RIGHT
	var travelled := 0.0
	var banishing := false

	func _init(by: FlagshipAdmin, start: Vector2, dir: Vector2, banish: bool) -> void:
		admin = by
		position = start
		direction = dir
		banishing = banish
		rotation = dir.angle()
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(admin) or not admin.is_physics_processing():
			if not is_instance_valid(admin):
				queue_free()
			return
		var step := (FlagshipAdmin.BANISH_SPEED if banishing else FlagshipAdmin.KNIFE_SPEED) * delta
		position += direction * step
		travelled += step
		var shield := FlagshipAdmin.at_shield(get_tree(), position)
		if shield != null:
			if banishing:
				admin._words(shield, "The shield holds")
			queue_free()
			return
		for node in admin._hostiles():
			if (node.global_position + Vector2(0, -10)).distance_to(position) <= FlagshipAdmin.STAR_HIT + 2.0:
				if banishing:
					admin.try_banish(node)
				else:
					node.take_damage(int(admin.definition.get("knife_damage", 14)), position)
				queue_free()
				return
		if travelled >= FlagshipAdmin.KNIFE_RANGE:
			queue_free()

	func _draw() -> void:
		var blade := FlagshipAdmin.VIOLET if banishing else Color("d8dce8")
		draw_line(Vector2(-4, 0), Vector2(4, 0), blade, 1.5)
		draw_line(Vector2(-6, 0), Vector2(-4, 0), Color("6a4a32"), 2.0)
		if banishing:
			draw_circle(Vector2(4, 0), 1.5, Color(FlagshipAdmin.VIOLET, 0.6))
