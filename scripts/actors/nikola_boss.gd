class_name NikolaBoss
extends SokolEnemy

## Nikola of the Sokoli, Roko's brother, in the first part of his fight with
## the MC on the cap walk over the market on Ambar (AmbarWorld, fight
## "nikola_caps"). He flies and fights with his fists. This part cannot be
## won: AmbarWorld ends it with Nikola throwing the MC off the caps.
##
## He goes round these steps:
## - "hover": up in the air, out of reach, drifting to a spot near the MC. In
##   the air he is in the "unseen" group and has no collision layer, so
##   neither blows nor arrows reach him; a dark shadow stays on the ground.
## - "swoop_warn" then "swoop": a red line shows his path through the MC for
##   SWOOP_WARN_SECONDS, then he flies along it at SWOOP_SPEED, with white
##   streaks behind him. The MC on the line takes SWOOP_DAMAGE. Swoops come
##   SWOOPS_IN_ROW at a time, each after the first turning straight back at
##   the MC with only SWOOP_CHAIN_WARN_SECONDS of warning.
## - "dive_warn" then "dive": a red ring on the ground follows the MC and the
##   shadow grows on it; DIVE_LOCK_SECONDS before he drops the ring stops.
##   The MC inside DIVE_RADIUS takes DIVE_DAMAGE.
## - "open": after a dive he is on the ground in a ring of dust, slow to get
##   up, for OPEN_SECONDS.
## - "brawl": then he stays down and trades blows with the MC for up to
##   BRAWL_SECONDS: he walks up to him, flashes red for PUNCH_WARN_SECONDS and
##   punches for PUNCH_DAMAGE, as often as PUNCH_EVERY allows. After
##   BRAWL_HITS blows from the MC, or when the time is up, he takes off.
##   Every KICK_EVERY-th blow is a kick instead: a longer flash
##   (KICK_WARN_SECONDS), KICK_DAMAGE, and the MC is thrown KICK_THROW away.
## He can only be hit on the ground ("open" and "brawl"). A swoop throws the
## MC SWOOP_THROW along its line, and a dive DIVE_THROW away from where he lands.
## Smash dives: when AmbarWorld sets smash_at, his next dive goes there instead
## of at the MC, with a ring smash_radius wide and SMASH_WARN_SECONDS of
## warning; it does SMASH_DAMAGE inside the ring, and `smashed` tells
## AmbarWorld to break the cap.
## His blows never take the MC below 1 health. His own health never drops
## below floor_health (1 unless AmbarWorld sets it). In the air only
## take_air_hit (Davor's arrows) reaches him.

signal smashed(at: Vector2)
## Every landing, with the radius of its ring: in the market it smashes the
## stalls it lands on.
signal landed(at: Vector2, radius: float)

const ART := "res://assets/art/ambar/nikola.png"
const LIFT := 26.0
const HIGH_LIFT := 44.0
const HOVER_SECONDS := Vector2(0.3, 0.6)
const HOVER_SPEED := 90.0
const HOVER_GAP := 70.0
const SWOOP_WARN_SECONDS := 0.45
## Each swoop after the first in a row turns straight round at the MC again.
const SWOOP_CHAIN_WARN_SECONDS := 0.3
const SWOOPS_IN_ROW := Vector2i(2, 4)
const SWOOP_SPEED := 360.0
const SWOOP_LENGTH := 240.0
const SWOOP_WIDTH := 13.0
const SWOOP_DAMAGE := 46
const DIVE_WARN_SECONDS := 0.6
## The ring follows the MC until this long before he drops.
const DIVE_LOCK_SECONDS := 0.3
const DIVE_SECONDS := 0.22
const DIVE_RADIUS := 20.0
const DIVE_DAMAGE := 44
const OPEN_SECONDS := 0.6
const BRAWL_SECONDS := 4.5
const BRAWL_HITS := 5
const BRAWL_SPEED := 72.0
const PUNCH_REACH := 22.0
const PUNCH_WARN_SECONDS := 0.3
const PUNCH_EVERY := 0.8
const PUNCH_DAMAGE := 26
const KICK_EVERY := 3
const KICK_WARN_SECONDS := 0.45
const KICK_DAMAGE := 36
const KICK_THROW := 96.0
const SWOOP_THROW := 72.0
const DIVE_THROW := 40.0
## Every landing shakes the ground: everyone of the other side within
## LAND_RADIUS (outside the dive's own ring) takes LAND_DAMAGE and is thrown
## LAND_THROW away from him.
const LAND_RADIUS := 64.0
const LAND_DAMAGE := 30
const LAND_THROW := 36.0
const SMASH_WARN_SECONDS := 1.0
const SMASH_DAMAGE := 48
const SMASH_THROW := 56.0
const RISE_SECONDS := 0.3
## In the market he sometimes flies to a stall or a small house, lands, lifts
## it over his head and throws it (AmbarWorld chooses what, nikola_prop).
const PROP_CHANCE := 0.55
const FETCH_SPEED := 220.0
const FETCH_SECONDS := 2.0
const HEAVE_SECONDS := 0.5
## A house is heavy: he walks slowly towards the MC with it before he throws.
const CARRY_SECONDS := 2.2
const CARRY_SPEED := 26.0
const STALL_AIM_SECONDS := 0.6
const HOUSE_AIM_SECONDS := 1.0
## The red line or ring stops following the target this long before the throw.
const AIM_LOCK_SECONDS := 0.3
const HURL_SECONDS := 0.45
const HELD_HEIGHT := 30.0
const STALL_WIDTH := 12.0
const STALL_DAMAGE := 52
const STALL_THROW := 70.0
const HOUSE_RADIUS := 46.0
const HOUSE_DAMAGE := 80
const HOUSE_THROW := 90.0
const WARN_COLOR := Color(1.0, 0.2, 0.2, 0.6)
const STREAK_COLOR := Color(1.0, 1.0, 1.0, 0.8)
const DUST_COLOR := Color(0.93, 0.82, 0.62, 0.85)
const SHADOW_COLOR := Color(0.1, 0.05, 0.05, 0.4)

## Where he may fly: the cap walk, set by AmbarWorld.
var bounds := Rect2()
var step := "hover"
## Set by AmbarWorld when he has the MC: he stops fighting.
var holding := false
var _left := 0.0
var _lift := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _swept: Array[Node2D] = []
var _swoops_in_row := 0
var _swoops_wanted := 2
var _shadow: Polygon2D
var _warning: Node2D
var _sprite_y := 0.0
var _mask := 0
var _punch_left := 0.0
var _punch_wait := 0.0
var _taken := 0
var _blows := 0
var _kicking := false
## Where AmbarWorld wants the next dive to smash a cap, or Vector2.INF.
var smash_at := Vector2.INF
var smash_radius := 40.0
var floor_health := 1
## On the caps his blows never take the MC below 1 health; in the market they can.
var spare_mc := true
var _smashing := false
## Set by AmbarWorld in the market: stalls and houses to throw.
var market := false
## What he is fetching: {"kind": "stall" or "house", "at": where he lands to lift it, ...}.
var _prop: Dictionary = {}
var _held: Node2D
var _aim := Vector2.ZERO
var _warn_at := Vector2.ZERO
## Set by AmbarWorld when the MC flies too: then blows reach him in the air.
var air_duel := false

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	escape_share = 0.0
	_sprite_y = _sprite.position.y
	_mask = collision_mask
	_shadow = Polygon2D.new()
	var ring := PackedVector2Array()
	for k in 14:
		ring.append(Vector2.from_angle(k * TAU / 14.0) * Vector2(8, 3))
	_shadow.polygon = ring
	_shadow.color = SHADOW_COLOR
	_shadow.z_index = -1
	_shadow.z_as_relative = true
	add_child(_shadow)
	move_child(_shadow, 0)
	_set_lift(LIFT)
	_begin("hover")

func airborne() -> bool:
	return _lift > 0.5

## How high he is now, in pixels over his shadow.
func lift() -> float:
	return _lift

func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if health <= 0 or airborne() and not air_duel:
		return
	_lose(amount)

## An arrow that reaches him in the air.
func take_air_hit(amount: int) -> void:
	if health <= 0:
		return
	_lose(amount)

func _lose(amount: int) -> void:
	var applied := GameData.armored_damage(amount, int(definition.get("armor", 0)))
	health = maxi(floor_health, health - applied)
	_label.visible = true
	_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), int(definition.get("level", 1)), health, max_health]
	_taken += 1
	_sprite.modulate = Color.WHITE
	create_tween().tween_property(_sprite, "modulate", _base_modulate(), 0.22)

## AmbarWorld takes over: he stops where he is, on the ground.
func grab() -> void:
	holding = true
	_clear_warning()
	velocity = Vector2.ZERO
	_set_lift(0.0)

func let_go() -> void:
	holding = false
	_begin("rise")

func _physics_process(delta: float) -> void:
	if holding or health <= 0:
		velocity = Vector2.ZERO
		return
	var target := _target()
	_left -= delta
	match step:
		"hover":
			if target != null:
				var spot := target.global_position + (global_position - target.global_position).normalized() * HOVER_GAP
				_fly_toward(spot, HOVER_SPEED * delta)
			if _left <= 0.0 and target != null and smash_at != Vector2.INF:
				_start_smash()
			elif _left <= 0.0 and target != null and market and _rng.randf() < PROP_CHANCE and _start_fetch(target):
				pass
			elif _left <= 0.0 and target != null:
				if _swoops_in_row == 0 and _rng.randf() < 0.3:
					_start_dive(target)
				else:
					_swoops_wanted = _rng.randi_range(SWOOPS_IN_ROW.x, SWOOPS_IN_ROW.y)
					_start_swoop(target)
		"swoop_warn":
			if _left <= 0.0:
				_clear_warning()
				_begin("swoop")
		"swoop":
			var was := global_position
			_fly_toward(_to, SWOOP_SPEED * delta)
			_streak(was)
			for body in _hostiles():
				if is_instance_valid(body) and body.visible and not _swept.has(body) and _near_segment(body.global_position, was, global_position, SWOOP_WIDTH):
					_swept.append(body)
					_hit(body, SWOOP_DAMAGE, (_to - _from).normalized() * SWOOP_THROW)
			if global_position.distance_to(_to) < 1.0:
				if _swoops_in_row < _swoops_wanted and target != null:
					_start_swoop(target, SWOOP_CHAIN_WARN_SECONDS)
				elif target != null and smash_at != Vector2.INF:
					_start_smash()
				elif target != null:
					_start_dive(target)
				else:
					_begin("hover")
		"dive_warn":
			var t := 1.0 - clampf(_left / (SMASH_WARN_SECONDS if _smashing else DIVE_WARN_SECONDS), 0.0, 1.0)
			if not _smashing and _left > DIVE_LOCK_SECONDS and target != null:
				_to = target.global_position
				_show_ring(_to, DIVE_RADIUS)
			global_position = _from.lerp(_to, minf(1.0, t * 1.6))
			_set_lift(lerpf(LIFT, HIGH_LIFT, t))
			_shadow.scale = Vector2.ONE * lerpf(1.0, 2.0, t)
			_shadow.color = Color(SHADOW_COLOR, lerpf(0.4, 0.7, t))
			if _left <= 0.0:
				_begin("dive")
		"dive":
			var t := 1.0 - clampf(_left / DIVE_SECONDS, 0.0, 1.0)
			_set_lift(lerpf(HIGH_LIFT, 0.0, t))
			if _left <= 0.0:
				_land(target)
		"open":
			if _left <= 0.0:
				_begin("brawl")
		"brawl":
			_punch_wait -= delta
			if _punch_left <= 0.0 and target != null and target.global_position.distance_to(global_position) > PUNCH_REACH - 4.0:
				_move_toward(target.global_position, BRAWL_SPEED)
			else:
				velocity = Vector2.ZERO
			if _punch_left > 0.0:
				_punch_left -= delta
				if _punch_left <= 0.0:
					_sprite.modulate = _base_modulate()
					_punch_wait = PUNCH_EVERY
					_blows += 1
					if target != null and target.global_position.distance_to(global_position) <= PUNCH_REACH + 4.0:
						if _kicking:
							_hit(target, KICK_DAMAGE, (target.global_position - global_position).normalized() * KICK_THROW)
						else:
							_hit(target, PUNCH_DAMAGE)
			elif _punch_wait <= 0.0 and target != null and target.global_position.distance_to(global_position) <= PUNCH_REACH:
				_kicking = (_blows + 1) % KICK_EVERY == 0
				_punch_left = KICK_WARN_SECONDS if _kicking else PUNCH_WARN_SECONDS
				_sprite.modulate = Color(1.0, 0.6, 0.1) if _kicking else Color(1.0, 0.35, 0.35)
			if (_left <= 0.0 or _taken >= BRAWL_HITS) and _punch_left <= 0.0:
				velocity = Vector2.ZERO
				_begin("rise")
		"fetch":
			_fly_toward(_to, FETCH_SPEED * delta)
			if global_position.distance_to(_to) < 1.0 or _left <= 0.0:
				_lift_prop()
		"heave":
			if _left <= 0.0:
				if String(_prop.get("kind", "")) == "house":
					_begin("carry")
				else:
					_begin_aim(target)
		"carry":
			if target != null and target.global_position.distance_to(global_position) > 90.0:
				_move_toward(target.global_position, CARRY_SPEED)
			else:
				velocity = Vector2.ZERO
			if _left <= 0.0 or target == null or target.global_position.distance_to(global_position) <= 90.0:
				velocity = Vector2.ZERO
				_begin_aim(target)
		"aim":
			velocity = Vector2.ZERO
			if _left > AIM_LOCK_SECONDS and target != null:
				_aim = _inside(target.global_position)
				_move_warning()
			if _left <= 0.0:
				_hurl()
		"hurl":
			if _left <= 0.0:
				_begin("rise")
		"rise":
			var t := 1.0 - clampf(_left / RISE_SECONDS, 0.0, 1.0)
			_set_lift(lerpf(0.0, LIFT, t))
			if _left <= 0.0:
				_begin("hover")
	z_index = 100 + int(global_position.y) + (200 if airborne() else 0)

func _begin(next: String) -> void:
	step = next
	match next:
		"hover":
			_left = _rng.randf_range(HOVER_SECONDS.x, HOVER_SECONDS.y)
			_shadow.scale = Vector2.ONE
			_shadow.color = SHADOW_COLOR
			_set_lift(LIFT)
		"swoop_warn":
			_left = SWOOP_WARN_SECONDS
		"swoop":
			_swept.clear()
		"dive_warn":
			_left = SMASH_WARN_SECONDS if _smashing else DIVE_WARN_SECONDS
		"dive":
			_left = DIVE_SECONDS
		"open":
			_left = OPEN_SECONDS
			_label.visible = true
		"brawl":
			_left = BRAWL_SECONDS
			_taken = 0
			_punch_left = 0.0
			_punch_wait = 0.1
			_label.visible = true
		"rise":
			_left = RISE_SECONDS
		"fetch":
			_left = FETCH_SECONDS
		"heave":
			_left = HEAVE_SECONDS
		"carry":
			_left = CARRY_SECONDS
		"aim":
			_left = HOUSE_AIM_SECONDS if String(_prop.get("kind", "")) == "house" else STALL_AIM_SECONDS
		"hurl":
			_left = HURL_SECONDS + 0.25

func _start_swoop(target: Node2D, warn: float = SWOOP_WARN_SECONDS) -> void:
	_swoops_in_row += 1
	var way := (target.global_position - global_position).normalized()
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	_from = global_position
	_to = _inside(global_position + way * maxf(SWOOP_LENGTH, global_position.distance_to(target.global_position) + 60.0))
	_show_line(_from, _to)
	_begin("swoop_warn")
	_left = warn

func _start_dive(target: Node2D) -> void:
	_swoops_in_row = 0
	_smashing = false
	_from = global_position
	_to = target.global_position
	_show_ring(_to, DIVE_RADIUS)
	_begin("dive_warn")

## A dive at smash_at that breaks the cap there.
func _start_smash() -> void:
	_swoops_in_row = 0
	_smashing = true
	_from = global_position
	_to = smash_at
	smash_at = Vector2.INF
	_show_ring(_to, smash_radius)
	shout("...")
	_begin("dive_warn")

func _land(target: Node2D) -> void:
	_clear_warning()
	global_position = _to
	_set_lift(0.0)
	_shadow.scale = Vector2.ONE
	_shadow.color = SHADOW_COLOR
	var radius := smash_radius if _smashing else DIVE_RADIUS
	for body in _hostiles():
		if not is_instance_valid(body) or not body.visible:
			continue
		var away := (body.global_position - global_position)
		away = away.normalized() if away.length() > 1.0 else Vector2.DOWN
		if _in_ring(body.global_position, global_position, radius):
			_hit(body, SMASH_DAMAGE if _smashing else DIVE_DAMAGE, away * (SMASH_THROW if _smashing else DIVE_THROW))
		elif _in_ring(body.global_position, global_position, maxf(LAND_RADIUS, radius + 24.0)):
			_hit(body, LAND_DAMAGE, away * LAND_THROW)
	_dust()
	landed.emit(global_position, radius)
	if _smashing:
		_smashing = false
		smashed.emit(global_position)
	_begin("open")

## Only the MC's blows matter here: never takes him below 1 health.
func _hit(target: Node2D, amount: int, throw: Vector2 = Vector2.ZERO) -> void:
	# Inside Opto's bubble: no damage, and no throw out of it into a wall.
	if not target.has_method("take_damage") or OptoFighter.shielded(target):
		return
	if target is Player and spare_mc:
		amount = mini(amount, GameState.health - 1)
	if amount > 0:
		target.take_damage(amount, global_position)
	if throw != Vector2.ZERO:
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("throw_body"):
			world.call("throw_body", target, throw)

## Whether `point` is inside the flat ring of `radius` round `at` (as drawn).
static func _in_ring(point: Vector2, at: Vector2, radius: float) -> bool:
	var d := point - at
	return Vector2(d.x, d.y / 0.55).length() <= radius

func _target() -> Node2D:
	var best: Node2D = null
	for body in _hostiles():
		if is_instance_valid(body) and body.visible and (best == null or body.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = body
	return best

## Flies straight, over walls and gaps, inside `bounds`.
func _fly_toward(spot: Vector2, distance: float) -> void:
	velocity = Vector2.ZERO
	global_position = _inside(global_position.move_toward(spot, distance))

func _inside(at: Vector2) -> Vector2:
	if bounds.size == Vector2.ZERO:
		return at
	return at.clamp(bounds.position + Vector2(12, 24), bounds.end - Vector2(12, 8))

## In the air nothing reaches him; on the ground he is like anyone else.
func _set_lift(value: float) -> void:
	_lift = value
	if _sprite != null:
		_sprite.position.y = _sprite_y - value
	if _label != null:
		_label.position.y = LABEL_Y - value
	if value > 0.5 and not air_duel:
		add_to_group("unseen")
		collision_layer = 0
		collision_mask = 0
		if is_inside_tree():
			remove_from_group("damageable")
	else:
		remove_from_group("unseen")
		collision_layer = 8
		collision_mask = _mask

static func _near_segment(point: Vector2, a: Vector2, b: Vector2, width: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(point, a, b).distance_to(point) <= width

## Asks AmbarWorld for a stall or house near him to throw at `target`.
func _start_fetch(target: Node2D) -> bool:
	var world := get_tree().get_first_node_in_group("game_world")
	if world == null or not world.has_method("nikola_prop"):
		return false
	_prop = world.call("nikola_prop", global_position, target.global_position)
	if _prop.is_empty():
		return false
	_swoops_in_row = 0
	_to = _inside(Vector2(_prop["at"]))
	_begin("fetch")
	return true

## He lands by the stall or house and pulls it out of the ground; AmbarWorld
## hides it and hands him a copy to hold over his head.
func _lift_prop() -> void:
	velocity = Vector2.ZERO
	_set_lift(0.0)
	_dust()
	var world := get_tree().get_first_node_in_group("game_world")
	_held = world.call("nikola_lifts", _prop) if world != null and world.has_method("nikola_lifts") else null
	if _held == null:
		_begin("rise")
		return
	add_child(_held)
	_held.position = Vector2(0, -HELD_HEIGHT)
	_held.z_index = 2
	shout("Hup.")
	_begin("heave")

func _begin_aim(target: Node2D) -> void:
	_aim = _inside(target.global_position) if target != null else global_position + Vector2(60, 0)
	if String(_prop.get("kind", "")) == "house":
		_show_ring(_aim, HOUSE_RADIUS)
	else:
		_show_line(global_position, _aim)
		if _warning is Line2D:
			(_warning as Line2D).width = STALL_WIDTH * 2.0
	_warn_at = _aim
	_begin("aim")

func _move_warning() -> void:
	if _warning is Line2D:
		(_warning as Line2D).points = PackedVector2Array([global_position, _aim])
	elif is_instance_valid(_warning):
		_warning.position = _aim - _warn_at

## Throws what he holds at _aim. Where it comes down it hits everyone of the
## other side: a stall along the red line, a house inside the big ring (and the
## ground shakes round it).
func _hurl() -> void:
	_clear_warning()
	_begin("hurl")
	if not is_instance_valid(_held) or get_parent() == null:
		return
	var piece := _held
	_held = null
	piece.reparent(get_parent())
	piece.add_to_group(SmokvaBrawler.FX_GROUP)
	piece.z_index = 2000
	var kind := String(_prop.get("kind", "stall"))
	var from := piece.global_position
	var start := global_position
	var aim := _aim
	var arc := 46.0 if kind == "house" else 16.0
	var tween := piece.create_tween()
	tween.tween_method(func(t: float) -> void:
		piece.global_position = from.lerp(aim, t) + Vector2(0, -sin(t * PI) * arc)
		piece.rotation = t * (0.4 if kind == "house" else 5.0), 0.0, 1.0, HURL_SECONDS)
	tween.tween_callback(func() -> void: _prop_lands(kind, start, aim, piece))

func _prop_lands(kind: String, start: Vector2, aim: Vector2, piece: Node2D) -> void:
	for body in _hostiles():
		if not is_instance_valid(body) or not body.visible:
			continue
		var away := body.global_position - aim
		away = away.normalized() if away.length() > 1.0 else (aim - start).normalized()
		if kind == "house":
			if _in_ring(body.global_position, aim, HOUSE_RADIUS):
				_hit(body, HOUSE_DAMAGE, away * HOUSE_THROW)
			elif _in_ring(body.global_position, aim, HOUSE_RADIUS + 24.0):
				_hit(body, LAND_DAMAGE, away * LAND_THROW)
		elif _near_segment(body.global_position, start, aim, STALL_WIDTH) or _in_ring(body.global_position, aim, 18.0):
			_hit(body, STALL_DAMAGE, (aim - start).normalized() * STALL_THROW)
	var world := get_tree().get_first_node_in_group("game_world")
	if world != null and world.has_method("nikola_prop_lands"):
		world.call("nikola_prop_lands", kind, aim, _prop)
	if is_instance_valid(piece):
		piece.queue_free()

func _show_line(a: Vector2, b: Vector2) -> void:
	_clear_warning()
	if get_parent() == null:
		return
	var line := Line2D.new()
	line.add_to_group(SmokvaBrawler.FX_GROUP)
	line.points = PackedVector2Array([a, b])
	line.width = SWOOP_WIDTH
	line.default_color = WARN_COLOR
	line.z_index = 45
	get_parent().add_child(line)
	_warning = line

func _show_ring(at: Vector2, radius: float) -> void:
	_clear_warning()
	if get_parent() == null:
		return
	var holder := Node2D.new()
	holder.add_to_group(SmokvaBrawler.FX_GROUP)
	get_parent().add_child(holder)
	# The shaken ground round the landing, fainter.
	var outer := Line2D.new()
	for k in 25:
		outer.add_point(at + Vector2.from_angle(k * TAU / 24.0) * Vector2(maxf(LAND_RADIUS, radius + 24.0), maxf(LAND_RADIUS, radius + 24.0) * 0.55))
	outer.width = 1.0
	outer.default_color = Color(WARN_COLOR, 0.3)
	outer.z_index = 45
	holder.add_child(outer)
	var ring := Line2D.new()
	ring.add_to_group(SmokvaBrawler.FX_GROUP)
	for k in 17:
		ring.add_point(at + Vector2.from_angle(k * TAU / 16.0) * Vector2(radius, radius * 0.55))
	ring.width = 2.0
	ring.default_color = WARN_COLOR
	ring.z_index = 45
	holder.add_child(ring)
	_warning = holder

func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null

func _streak(was: Vector2) -> void:
	if get_parent() == null or was == global_position:
		return
	var way := (global_position - was).normalized()
	var side := way.orthogonal() * _rng.randf_range(-8, 8)
	var line := Line2D.new()
	line.add_to_group(SmokvaBrawler.FX_GROUP)
	var top := global_position + Vector2(0, -_lift - 12) + side
	line.points = PackedVector2Array([top - way * 4.0, top - way * 22.0])
	line.width = 1.0
	line.default_color = STREAK_COLOR
	line.z_index = z_index + 1
	get_parent().add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.2)
	tween.tween_callback(line.queue_free)

func _dust() -> void:
	if get_parent() == null:
		return
	for k in 10:
		var puff := Polygon2D.new()
		puff.add_to_group(SmokvaBrawler.FX_GROUP)
		puff.polygon = PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)])
		puff.color = DUST_COLOR
		puff.global_position = global_position
		puff.z_index = 44
		get_parent().add_child(puff)
		var to := global_position + Vector2.from_angle(k * TAU / 10.0) * Vector2(24, 12)
		var tween := puff.create_tween().set_parallel()
		tween.tween_property(puff, "global_position", to, 0.4).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "modulate:a", 0.0, 0.5)
		tween.chain().tween_callback(puff.queue_free)
