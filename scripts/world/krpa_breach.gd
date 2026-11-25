class_name BreachWind
extends Node2D

## The torn dome wall on Krpa (stage d of the bombardment). Air rushes out
## through the hole and pulls everyone nearby toward it.
##
## Wind: each physics frame every body inside `wind_rect` is moved toward
## `hole`: the party ("party_target") and the nodes given to register_child
## (the children). The pull is `pull_edge` px/s at the edge of the rect
## furthest from the hole and grows to `pull_hole` at the hole (quadratically,
## so it is gentle far away and very hard to walk against close by).
## CharacterBody2D bodies move with move_and_collide and slide along walls;
## other nodes are moved directly. A body that gets within `lose_radius` of the
## hole is lost:
## - a party body is put at `respawn_point` (spread a little) and takes
##   `lost_damage` (for the Player through armor);
## - a registered child is unregistered and `on_child_lost` is called with it;
## either way `body_lost` is emitted.
##
## Plug: plug(opto) names Opto as the one who can hold the hole. While he is
## within `plug_reach` of `plug_point` with his shield up
## (OptoFighter.shield_up()), or while the world has called set_holding(true)
## (then only Opto being given counts, the world places him), the wind stops
## and a gold see-through shield is drawn across the hole. Cracks spread over
## it as the held time builds up (held time is kept if he lets go and comes
## back); after `hold_seconds` of holding the shield breaks (`plug_broken`) and
## the wind comes back. Calling plug() again gives a new, uncracked shield.
## Note: Opto's own bubble lasts only a few seconds (OptoFighter
## shield_seconds), so for a long hold the world uses set_holding(true).
##
## Visuals: streaks and flapping scraps of paper and cloth flowing into the
## hole, and the dark ragged gap with stars behind it (`gap_size`, an upright
## opening by default, as in the wall of the mock-up).

signal plugged
## Opto let go before the shield broke (stepped off or lowered the shield).
signal plug_released
## The held share of `hold_seconds` (0..1), emitted at every tenth.
signal plug_cracked(share: float)
signal plug_broken
signal body_lost(body: Node2D)

const STREAKS := 46
const SCRAPS := 9
const WIND_Z := 945
const GOLD := Color(1.0, 0.86, 0.3)

var hole := Vector2.ZERO
var wind_rect := Rect2()
var plug_point := Vector2.ZERO
var respawn_point := Vector2.ZERO
var gap_size := Vector2(22, 54)
var pull_edge := 16.0
var pull_hole := 150.0
var lose_radius := 16.0
var lost_damage := 45
var hold_seconds := 14.0
var plug_reach := 18.0
## on_child_lost.call(child: Node2D) when a registered child reaches the hole.
var on_child_lost: Callable
## False switches the whole hazard off (no wind, no drawing of the wind).
var active := true

var _children: Array[Node2D] = []
var _opto: Node2D
var _forced := false
var _holding := false
var _held := 0.0
var _broken := false
var _crack_step := 0
var _lost_count := 0
## 0..1, how strong the drawn wind is; follows wind_on() smoothly.
var _wind_level := 1.0
var _gap: Gap
var _wind: WindDraw
var _shield: PlugShield

## `wind` is the area where the wind pulls; `respawn` is where a lost party
## body is put back.
func setup(hole_at: Vector2, wind: Rect2, plug_at: Vector2, respawn: Vector2) -> void:
	hole = hole_at
	wind_rect = wind
	plug_point = plug_at
	respawn_point = respawn
	if is_inside_tree():
		_place()

func _ready() -> void:
	_gap = Gap.new()
	_gap.breach = self
	add_child(_gap)
	_wind = WindDraw.new()
	_wind.breach = self
	_wind.z_as_relative = false
	_wind.z_index = WIND_Z
	add_child(_wind)
	_shield = PlugShield.new()
	_shield.breach = self
	add_child(_shield)
	_place()

func _place() -> void:
	_gap.position = hole
	_gap.z_as_relative = false
	_gap.z_index = 100 + int(hole.y + gap_size.y * 0.5)
	_gap.build()
	_shield.position = hole
	_shield.z_as_relative = false
	_shield.z_index = _gap.z_index + 1
	_shield.build()
	_wind.reset()

func register_child(node: Node2D) -> void:
	if node != null and not _children.has(node):
		_children.append(node)

func unregister_child(node: Node2D) -> void:
	_children.erase(node)

## Names Opto as the one who can plug the hole, with a new uncracked shield.
func plug(opto: Node2D) -> void:
	_opto = opto
	_held = 0.0
	_broken = false
	_crack_step = 0

## Nobody can plug the hole any more; the wind comes back if it was stopped.
func unplug() -> void:
	_opto = null
	_forced = false
	if _holding:
		_holding = false
		if not _broken:
			plug_released.emit()

## The world's scripted hold: while true, the given Opto holds the hole
## without his shield power and wherever he stands.
func set_holding(holding: bool) -> void:
	_forced = holding

## True while the shield is across the hole.
func is_plugged() -> bool:
	return _holding

## The share of hold_seconds already held (0..1).
func plug_share() -> float:
	return clampf(_held / maxf(0.01, hold_seconds), 0.0, 1.0)

func plug_broken_now() -> bool:
	return _broken

## True while air is rushing out.
func wind_on() -> bool:
	return active and not _holding

func set_active(value: bool) -> void:
	active = value
	visible = value

## How many bodies the hole has taken so far.
func lost_count() -> int:
	return _lost_count

## Pull speed in px/s at `at` (0 outside the wind area or with no wind).
func pull_at(at: Vector2) -> float:
	if not wind_on() or not wind_rect.has_point(at):
		return 0.0
	var far := 0.0
	for corner in [wind_rect.position, wind_rect.position + Vector2(wind_rect.size.x, 0), wind_rect.position + Vector2(0, wind_rect.size.y), wind_rect.end]:
		far = maxf(far, hole.distance_to(corner))
	var near := 1.0 - clampf(at.distance_to(hole) / maxf(1.0, far), 0.0, 1.0)
	return lerpf(pull_edge, pull_hole, near * near)

func _physics_process(delta: float) -> void:
	if not active:
		return
	_step_plug(delta)
	var target_level := 1.0 if wind_on() else 0.0
	_wind_level = move_toward(_wind_level, target_level, delta * 2.5)
	if not wind_on():
		return
	var bodies: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("party_target"):
		if node is Node2D and is_instance_valid(node) and (node as Node2D).is_visible_in_tree():
			bodies.append(node)
	for child in _children.duplicate():
		if not is_instance_valid(child):
			_children.erase(child)
		elif not bodies.has(child):
			bodies.append(child)
	for body in bodies:
		var at := body.global_position
		if at.distance_to(hole) <= lose_radius:
			_lose(body)
			continue
		if not wind_rect.has_point(at):
			continue
		var motion := (hole - at).normalized() * pull_at(at) * delta
		_move(body, motion)
		if body.global_position.distance_to(hole) <= lose_radius:
			_lose(body)

func _move(body: Node2D, motion: Vector2) -> void:
	var physical := body as CharacterBody2D
	if physical == null:
		body.global_position += motion
		return
	var hit := physical.move_and_collide(motion)
	if hit != null:
		physical.move_and_collide(hit.get_remainder().slide(hit.get_normal()))

func _lose(body: Node2D) -> void:
	_lost_count += 1
	if _children.has(body):
		_children.erase(body)
		if on_child_lost.is_valid():
			on_child_lost.call(body)
		body_lost.emit(body)
		return
	body.global_position = respawn_point + Vector2((_lost_count % 3 - 1) * 12.0, 0)
	if body is Player:
		(body as Player).take_damage(lost_damage, hole, true)
	elif body.has_method("take_damage"):
		body.take_damage(lost_damage, hole)
	body_lost.emit(body)

func _step_plug(delta: float) -> void:
	var holding_now := false
	if _opto != null and is_instance_valid(_opto) and not _broken:
		if _forced:
			holding_now = true
		elif _opto.has_method("shield_up") and bool(_opto.call("shield_up")):
			holding_now = _opto.global_position.distance_to(plug_point) <= plug_reach
	if holding_now and not _holding:
		_holding = true
		plugged.emit()
	elif not holding_now and _holding:
		_holding = false
		if not _broken:
			plug_released.emit()
	if not _holding:
		return
	_held += delta
	var step := int(floor(plug_share() * 10.0))
	if step > _crack_step:
		_crack_step = step
		plug_cracked.emit(plug_share())
	if _held >= hold_seconds:
		_broken = true
		_holding = false
		_shield.shatter()
		plug_broken.emit()

## The dark ragged gap with stars behind it and torn metal round its edge.
class Gap extends Node2D:
	var breach: BreachWind
	var outline := PackedVector2Array()
	var teeth: Array[PackedVector2Array] = []
	var stars := PackedVector2Array()
	var elapsed := 0.0

	func build() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7731
		var half := breach.gap_size * 0.5
		outline.clear()
		teeth.clear()
		stars.clear()
		var count := 22
		for i in count:
			var angle := TAU * float(i) / float(count)
			var jag := rng.randf_range(0.72, 1.08) if i % 2 == 0 else rng.randf_range(0.92, 1.15)
			outline.append(Vector2(cos(angle) * half.x, sin(angle) * half.y) * jag)
		# Bent plates of the dome wall pointing into the gap.
		for i in range(0, count, 3):
			var base := outline[i]
			var side := base.orthogonal().normalized() * 3.0
			teeth.append(PackedVector2Array([base + side, base - side, base * rng.randf_range(0.55, 0.75)]))
		for i in 18:
			stars.append(Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y)) * 0.7)
		queue_redraw()

	func _process(delta: float) -> void:
		elapsed += delta
		if int(elapsed * 3.0) != int((elapsed - delta) * 3.0):
			queue_redraw()

	func _draw() -> void:
		if outline.size() < 3:
			return
		draw_colored_polygon(outline, Color(0.02, 0.02, 0.07))
		for i in stars.size():
			var twinkle := 0.5 + 0.5 * sin(elapsed * 3.0 + i * 1.7)
			draw_rect(Rect2(stars[i], Vector2.ONE), Color(0.9, 0.92, 1.0, 0.4 + 0.6 * twinkle))
		for tooth in teeth:
			draw_colored_polygon(tooth, Color(0.36, 0.38, 0.44))
			draw_polyline(tooth + PackedVector2Array([tooth[0]]), Color(0.55, 0.32, 0.22), 1.0)
		draw_polyline(outline + PackedVector2Array([outline[0]]), Color(0.16, 0.16, 0.22), 1.0)

## Streaks and flapping scraps flowing into the hole.
class WindDraw extends Node2D:
	var breach: BreachWind
	var streaks: Array[Vector2] = []
	var scraps: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()

	func reset() -> void:
		rng.seed = 4410
		streaks.clear()
		scraps.clear()
		for i in BreachWind.STREAKS:
			streaks.append(_random_point())
		for i in BreachWind.SCRAPS:
			scraps.append({"at": _random_point(), "spin": rng.randf() * TAU, "color": [Color(0.9, 0.88, 0.8), Color(0.7, 0.3, 0.25), Color(0.4, 0.55, 0.7)][i % 3]})

	func _random_point() -> Vector2:
		var rect := breach.wind_rect
		return rect.position + Vector2(rng.randf() * rect.size.x, rng.randf() * rect.size.y)

	func _process(delta: float) -> void:
		if breach == null or breach.wind_rect.size == Vector2.ZERO:
			return
		var level := breach._wind_level
		if level <= 0.01:
			queue_redraw()
			return
		for i in streaks.size():
			streaks[i] = _flow(streaks[i], 3.0 * level, delta)
		for scrap in scraps:
			scrap["at"] = _flow(scrap["at"], 2.2 * level, delta)
			scrap["spin"] = float(scrap["spin"]) + delta * 9.0
		queue_redraw()

	## Moves a point toward the hole, faster near it; a point that reaches the
	## hole starts again somewhere in the wind area.
	func _flow(at: Vector2, scale_speed: float, delta: float) -> Vector2:
		var speed := maxf(40.0, breach.pull_at(at) if breach.wind_on() else 60.0) * scale_speed
		var next := at + (breach.hole - at).normalized() * speed * delta
		if next.distance_to(breach.hole) < breach.lose_radius * 0.6 or not breach.wind_rect.grow(8.0).has_point(next):
			return _random_point()
		return next

	func _draw() -> void:
		var level := breach._wind_level
		if level <= 0.01:
			return
		for at in streaks:
			var direction := (breach.hole - at).normalized()
			var length := 4.0 + 10.0 * (1.0 - clampf(at.distance_to(breach.hole) / 200.0, 0.0, 1.0))
			draw_line(at, at - direction * length, Color(0.85, 0.9, 1.0, 0.35 * level), 1.0)
		for scrap in scraps:
			var at: Vector2 = scrap["at"]
			var flap := sin(float(scrap["spin"]))
			var color: Color = scrap["color"]
			color.a = level
			draw_rect(Rect2(at - Vector2(2.0 * absf(flap) + 0.5, 1.5), Vector2(4.0 * absf(flap) + 1.0, 3.0)), color)

## Opto's shield pressed across the hole while he holds it: gold, see-through,
## cracking as the held share grows; it shatters into shards when it breaks.
class PlugShield extends Node2D:
	var breach: BreachWind
	var cracks: Array[PackedVector2Array] = []
	var shown := 0.0
	var elapsed := 0.0

	func build() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1902
		cracks.clear()
		var half := breach.gap_size * 0.5 * 1.25
		for i in 12:
			# Each crack starts somewhere on the shield and zigzags outward.
			var start := Vector2(rng.randf_range(-0.6, 0.6) * half.x, rng.randf_range(-0.7, 0.7) * half.y)
			var line := PackedVector2Array([start])
			var heading := Vector2.from_angle(rng.randf() * TAU)
			for k in 4:
				heading = heading.rotated(rng.randf_range(-0.7, 0.7))
				var next := line[line.size() - 1] + heading * rng.randf_range(3.0, 7.0)
				next.x = clampf(next.x, -half.x * 0.9, half.x * 0.9)
				next.y = clampf(next.y, -half.y * 0.9, half.y * 0.9)
				line.append(next)
			cracks.append(line)

	func _process(delta: float) -> void:
		elapsed += delta
		var target := 1.0 if breach.is_plugged() else 0.0
		shown = move_toward(shown, target, delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		if shown <= 0.01:
			return
		var share := breach.plug_share()
		var half := breach.gap_size * 0.5 * 1.25
		var points := PackedVector2Array()
		for i in 24:
			var angle := TAU * float(i) / 24.0
			points.append(Vector2(cos(angle) * half.x, sin(angle) * half.y))
		# Flickers in the last fifth of the hold.
		var flicker := 1.0 if share < 0.8 else 0.6 + 0.4 * absf(sin(elapsed * 18.0))
		draw_colored_polygon(points, Color(1.0, 0.86, 0.3, 0.28 * shown * flicker))
		points.append(points[0])
		draw_polyline(points, Color(1.0, 0.92, 0.45, 0.9 * shown * flicker), 1.5)
		var count := int(ceil(share * cracks.size()))
		for i in mini(count, cracks.size()):
			draw_polyline(cracks[i], Color(1.0, 0.98, 0.85, 0.85 * shown), 1.0)

	func shatter() -> void:
		shown = 0.0
		var half := breach.gap_size * 0.5 * 1.25
		for i in 10:
			var shard := Polygon2D.new()
			shard.polygon = PackedVector2Array([Vector2(-2, -2), Vector2(3, -1), Vector2(0, 3)])
			shard.color = Color(1.0, 0.88, 0.4, 0.85)
			shard.position = Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))
			add_child(shard)
			var tween := shard.create_tween()
			var goal := shard.position * 2.2 + Vector2(randf_range(-12, 12), randf_range(-12, 12))
			tween.tween_property(shard, "position", goal, 0.5)
			tween.parallel().tween_property(shard, "rotation", randf_range(-4, 4), 0.5)
			tween.parallel().tween_property(shard, "modulate:a", 0.0, 0.5)
			tween.tween_callback(shard.queue_free)
