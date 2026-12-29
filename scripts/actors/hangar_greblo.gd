class_name HangarGreblo
extends Krizman

## Greblo has prepared these tricks on his own ship. The rock ambush uses Krizman directly.
var lights: EmergencyLights
var replacement: GrebloDouble
var bait: GrebloDouble
signal surrender_offered

var surrender_pending := false
var trick_used := false
var ambush_started := false
var _hit_since_cover := false
var _swap_next := true
var _bait_time := 0.0
var _approached := false
var _opto: OptoFighter

func _ready() -> void:
	super._ready()
	_opto = (get_parent().get_parent() as DijkhavenWorld).party_opto
	lights.figures.append(self)

func try_banish(body: Node2D) -> void:
	if body != _opto or body.has_meta("elite_armor"):
		super.try_banish(body)
		return
	if _opto.rolling() or OptoFighter.shielded(_opto):
		_words(_opto, "The shield holds")
		return
	# With the others cuffed, banishing Opto ends the fight immediately.
	_opto.knock_down()

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if surrender_pending or has_escaped or amount <= 0:
		return
	var threshold := ceili(max_health * 0.4)
	# Even a single heavy blow from above 40% must leave room for the trick.
	if not trick_used and health - GameData.armored_damage(amount, int(definition.armor)) <= escape_health():
		amount = health - threshold
		while GameData.armored_damage(amount, int(definition.armor)) < health - threshold:
			amount += 1
	super.take_damage(amount, source_position)
	if has_escaped:
		lights.visible = false
		return
	_hit_since_cover = true
	if not trick_used and health <= threshold:
		_start_trick()
	elif is_instance_valid(bait) and not ambush_started:
		# The player found him instead of chasing the keys.
		_spring_trap()

func _step_cover(delta: float) -> bool:
	var was := cover_state
	var moving := super._step_cover(delta)
	if was == "hide" and cover_state == "flank" and _hit_since_cover:
		_hit_since_cover = false
		if _swap_next:
			_send_double()
		_swap_next = not _swap_next
	return moving

func _dummy(at: Vector2) -> GrebloDouble:
	var dummy := GrebloDouble.new()
	dummy.configure("greblo_double", _art, at, "hangar_dummy_%d" % dummy.get_instance_id())
	dummy.rail_end = at
	var teams := _teams()
	if teams != null:
		teams.register(dummy, 1, false, "Greblo", "greblo_double")
	get_parent().add_child(dummy)
	lights.figures.append(dummy)
	return dummy

func _send_double() -> void:
	# Give the trolley a different exit from the one Greblo is walking towards.
	var start := _cover_cell(global_position)
	if start.x < 0:
		return
	var route := PackedVector2Array()
	var best := INF
	for point in cover_points:
		var end := _cover_cell(point)
		if end.x < 0 or point.distance_to(cover_goal) < 60 or point.distance_to(global_position) < 40:
			continue
		var path := _cover_grid.get_point_path(start, end)
		if path.size() < 2 or path.size() > 36:
			continue
		var score := path.size() * 8.0 + point.distance_to(_opto.global_position)
		if cover_blocks(_opto.global_position, point):
			score += 180.0
		if score < best:
			best = score
			route = path
	if route.is_empty():
		return
	if is_instance_valid(replacement):
		replacement.queue_free()
	replacement = _dummy(global_position)
	replacement.run_route = route

func _start_trick() -> void:
	trick_used = true
	cover_state = ""
	_warn_left = 0.0
	_shot = ""
	_clear_warning()
	for ring in _rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_rings.clear()
	if _lunge_left > 0.0:
		_lunge_left = 0.0
		for body in _lunge_hit_bodies:
			if is_instance_valid(body):
				remove_collision_exception_with(body)
		_lunge_hit_bodies.clear()
	_attack_target = null
	state = State.IDLE
	velocity = Vector2.ZERO
	bait = _dummy(global_position)
	bait.holds_keys = true
	bait._sprite.modulate.a = 1.0
	lights.keys = global_position
	_seen_left = 0.0
	_drink()
	_show()
	surrender_pending = true
	surrender_offered.emit()
	# Run past the player on the side opposite the keys. Never warp through a crate.
	_build_cover_grid(get_parent().get_parent() as GameWorld, _opto.global_position)
	var start := _cover_cell(global_position, true)
	_cover_route.clear()
	_cover_index = 0
	if start.x < 0:
		_clear_run()
		return
	var away := (_opto.global_position - lights.keys).normalized()
	if away == Vector2.ZERO:
		away = -_opto.facing
	var best := INF
	for i in 12:
		var dest := lights.keys + away.rotated(i * TAU / 12.0) * 68.0
		var cell := _cover_cell(dest)
		if cell.x < 0 or cover_blocks(lights.keys, dest):
			continue
		var path := _cover_grid.get_point_path(start, cell)
		if path.size() < 2 or path.size() > 28:
			continue
		var cost := dest.distance_to(lights.keys + away * 68.0) + path.size() * 2.0
		if cost < best:
			best = cost
			_cover_route = path

	if _cover_route.is_empty():
		_clear_run()

## At the wingtip there may be no clear grid cell between Greblo and the player.
## Try a straight run along the hull instead, checking his entire collision shape.
func _clear_run() -> void:
	var away := global_position.direction_to(_opto.global_position)
	if away == Vector2.ZERO:
		away = -_opto.facing
	for distance in [68.0, 48.0, 32.0]:
		for i in 24:
			var angle := ceilf(i / 2.0) * TAU / 24.0 * (-1 if i % 2 else 1)
			var step := away.rotated(angle) * float(distance)
			if cover_bounds.has_point(global_position + step) and not test_move(global_transform, step):
				_cover_route = PackedVector2Array([global_position + step])
				_cover_index = 0
				return

func _physics_process(delta: float) -> void:
	if surrender_pending:
		return
	if is_instance_valid(bait) and not ambush_started and not has_escaped:
		_bait_time += delta
		potion_age += delta
		_show()
		var before := global_position
		_walk_cover(delta)
		if before.is_equal_approx(global_position) and global_position.distance_to(lights.keys) < 20.0:
			_clear_run()
		z_index = 100 + int(global_position.y)
		_approached = _approached or _opto.global_position.distance_to(lights.keys) < 28.0
		if bait.broken or _bait_time >= 6.0 or (_approached and _bait_time >= 1.2 and (_cover_index >= _cover_route.size() or _bait_time >= 2.2)):
			_spring_trap()
		return
	super._physics_process(delta)

func _spring_trap() -> void:
	ambush_started = true
	lights.keys = Vector2.INF
	bait.take_damage(1)
	_seen_left = SEEN_SECONDS
	_show()
	_cover_again = 5.0
	_cover_pending = false
	_turn = 0
	_begin_power(_opto)
	_warn_left = 1.1
	for line in _warn_nodes:
		line.z_index = 3800
	GameState.notify("Greblo: Did you really think I'd drop the keys?")

class EmergencyLights extends Node2D:
	var bounds: Rect2
	var figures: Array[Enemy] = []
	var keys := Vector2.INF
	var clock := 0.0
	const HALF_ANGLE := 0.24

	func _ready() -> void:
		z_index = 3600

	func _physics_process(delta: float) -> void:
		if not visible:
			return
		clock += delta
		queue_redraw()

	func _draw() -> void:
		# Leave the initial flicker short enough to keep the first warning readable.
		var dim := 0.46 if clock > 0.4 or sin(clock * 42.0) > 0.0 else 0.22
		draw_rect(bounds, Color(0.012, 0.014, 0.055, dim))
		var room := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)])
		for i in 2:
			var lamp := bounds.position + (Vector2(24, 26) if i == 0 else bounds.size - Vector2(24, 26))
			var angle := (clock * 1.13 if i == 0 else PI - clock * 0.91)
			for side in [0.0, PI]:
				var axis := Vector2.from_angle(angle + side)
				var cone := PackedVector2Array([lamp, lamp + axis.rotated(-HALF_ANGLE) * 650, lamp + axis.rotated(HALF_ANGLE) * 650])
				for clipped in Geometry2D.intersect_polygons(room, cone):
					if clipped.size() >= 3:
						draw_colored_polygon(clipped, Color(1.0, 0.09, 0.035, 0.24))
				for figure in figures:
					if not is_instance_valid(figure) or (figure is GrebloDouble and figure.broken):
						continue
					var center := figure.global_position + Vector2(0, -10)
					if absf(axis.angle_to(center - lamp)) <= HALF_ANGLE:
						var tex := figure._sprite.texture
						draw_texture(tex, figure.global_position + Vector2(-tex.get_width() * 0.5, 2 - tex.get_height()), Color(1.0, 0.38, 0.26, 0.92))
			draw_circle(lamp, 9.0, Color(1, 0.1, 0.03, 0.28))
			draw_circle(lamp, 3.0, Color("ffb6a0"))
		if keys.is_finite():
			var at := keys + Vector2(0, 5)
			draw_circle(at, 10.0 + sin(clock * 6.0) * 2.0, Color(1, 0.76, 0.12, 0.28))
			draw_arc(at, 4, 0, TAU, 16, Color.GOLD, 2)
			for dx in [-3, 2]:
				draw_line(at + Vector2(dx, 3), at + Vector2(dx, 10), Color.GOLD, 2)
				draw_line(at + Vector2(dx, 9), at + Vector2(dx + 3, 9), Color.GOLD, 2)
