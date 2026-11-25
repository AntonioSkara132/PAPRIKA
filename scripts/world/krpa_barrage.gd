class_name SevinaBarrage
extends Node2D

## Sevina's bombardment of the Krpa dock, aimed through the dock cameras.
##
## While running, every `interval / intensity` seconds (a little random) it
## picks one attack:
## - When a working DockCamera sees the body the player controls (or, if not
##   that, one of the children from `children_source`), it aims there. Most
##   attacks are a salvo of shells (1 + floor(intensity) shells): the first on
##   where the body will be when the shell lands (its recent motion times
##   `lead_seconds`), the others spread round it. With `spear_share` chance, and
##   when `spears` is set, it is Sevina's spears instead: a spear line run at
##   the body from `line_reach` away, or a ring round it, in turn.
## - When no camera sees anyone, only now and then (`blind_chance`) a single
##   blind shell lands somewhere between `blind_near.x` and `blind_near.y`
##   from the body.
## Shells are ArtilleryShell (red warning ring, then the ball). The impact
## damages party bodies and living Enemy nodes within `shell_radius`
## (`hit_enemies`), calls `on_hit_area` for anything else the world handles
## (the children), shakes the camera a little, leaves a scorch with smoke that
## fades, and emits `struck(at)` so the world can drop a blocker there.
##
## Add it to the world (actors_root is fine), call setup, then start. pause()
## holds new attacks while a scene plays, stop() also removes the shells and
## spears still on their way.

## A shell landed at `at`.
signal struck(at: Vector2)
## An attack was chosen: `kind` is "shells", "line", "ring" or "blind".
signal attacked(kind: String, at: Vector2, seen: bool)

const SCORCH_Z := 55

var world: Node
var cameras: Array[DockCamera] = []
var spears: SevinaSpears
## 1.0 is the first stage; higher is more often and bigger salvos.
var intensity := 1.0
## Seconds between attacks at intensity 1.
var interval := 4.5
var shell_radius := 26.0
var shell_damage := 22
var shell_warning := 1.6
var lead_seconds := 0.8
## Chance that an aimed attack is spears instead of shells.
var spear_share := 0.35
var line_reach := 90.0
var ring_radius := 36.0
## Chance per attack, when nobody is seen, of a blind shell.
var blind_chance := 0.45
## A blind shell lands between x and y pixels from the body.
var blind_near := Vector2(50.0, 130.0)
var hit_enemies := true
## on_hit_area.call(at: Vector2, radius: float, damage: int) at each impact.
var on_hit_area: Callable
## Returns the body to aim at; by default world.controlled_actor().
var target_source: Callable
## Returns an Array of Node2D: the children, aimed at when a camera sees them.
var children_source: Callable
var shake_seconds := 0.25
var shake_strength := 2.0
var scorch_seconds := 14.0

var running := false
var paused := false
## The last attack chosen and where it was aimed (Vector2.INF before any).
var last_kind := ""
var last_aim := Vector2.INF
var last_seen := false

var _rng := RandomNumberGenerator.new()
var _next := 0.0
var _shells: Array[ArtilleryShell] = []
var _spear_turn := 0
var _tracked: Node2D
var _tracked_last := Vector2.INF
var _velocity := Vector2.ZERO

## `game_world` gives controlled_actor() and shake_camera(); `spear_node` may
## be null for shells only.
func setup(game_world: Node, dock_cameras: Array, spear_node: SevinaSpears = null) -> void:
	world = game_world
	cameras.clear()
	for camera in dock_cameras:
		if camera is DockCamera:
			cameras.append(camera)
	spears = spear_node
	_rng.randomize()

func start(first_delay: float = 1.5) -> void:
	running = true
	paused = false
	_next = first_delay

## Stops attacking and removes the shells and spears still on their way.
func stop() -> void:
	running = false
	for shell in _shells:
		if is_instance_valid(shell):
			shell.queue_free()
	_shells.clear()
	if spears != null and is_instance_valid(spears):
		spears.clear()

## Holds new attacks (shells already falling still land).
func set_paused(value: bool) -> void:
	paused = value

func set_intensity(value: float) -> void:
	intensity = maxf(0.1, value)

func seed_rng(value: int) -> void:
	_rng.seed = value

func _physics_process(delta: float) -> void:
	_track(delta)
	if not running or paused:
		return
	_next -= delta
	if _next <= 0.0:
		_next = interval / intensity * _rng.randf_range(0.8, 1.2)
		attack_now()

## The body attacks aim at.
func target_body() -> Node2D:
	if target_source.is_valid():
		return target_source.call() as Node2D
	if world != null and world.has_method("controlled_actor"):
		return world.call("controlled_actor") as Node2D
	return null

## True when a working camera sees `point`.
func seen(point: Vector2) -> bool:
	for camera in cameras:
		if is_instance_valid(camera) and camera.sees(point):
			return true
	return false

## What a camera sees to aim at: the body if seen, else the first child seen,
## else null.
func seen_target() -> Node2D:
	var body := target_body()
	if body != null and is_instance_valid(body) and seen(body.global_position):
		return body
	if children_source.is_valid():
		for child in children_source.call():
			if child is Node2D and is_instance_valid(child) and (child as Node2D).is_visible_in_tree() and seen((child as Node2D).global_position):
				return child
	return null

## Picks and starts one attack now. Returns its kind ("shells", "line",
## "ring", "blind") or "" when it held fire.
func attack_now() -> String:
	var target := seen_target()
	var body := target_body()
	if target != null:
		last_seen = true
		var aim := target.global_position
		if target == _tracked:
			aim += _velocity * lead_seconds
		var use_spears := spears != null and is_instance_valid(spears) and _rng.randf() < spear_share
		if use_spears:
			_spear_turn += 1
			if _spear_turn % 2 == 1:
				var from := target.global_position + Vector2.from_angle(_rng.randf() * TAU) * line_reach
				spears.line(from, target.global_position)
				return _chose("line", target.global_position)
			spears.ring(target.global_position, ring_radius)
			return _chose("ring", target.global_position)
		var count := 1 + int(floor(intensity))
		fire_shell(aim)
		for i in count - 1:
			fire_shell(aim + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.6)) * shell_radius * 1.6, shell_warning + 0.25 * (i + 1))
		return _chose("shells", aim)
	last_seen = false
	if body == null or _rng.randf() >= blind_chance:
		return ""
	var at := body.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(blind_near.x, blind_near.y)
	fire_shell(at)
	return _chose("blind", at)

func _chose(kind: String, at: Vector2) -> String:
	last_kind = kind
	last_aim = at
	attacked.emit(kind, at, last_seen)
	return kind

## Launches one shell at `at`; it lands after `warning` (shell_warning by
## default).
func fire_shell(at: Vector2, warning: float = -1.0) -> ArtilleryShell:
	var shell := ArtilleryShell.new()
	shell.name = "SevinaShell"
	add_child(shell)
	shell.launch(at, shell_radius, shell_warning if warning < 0.0 else warning, _impact)
	_shells.append(shell)
	shell.tree_exited.connect(func() -> void: _shells.erase(shell))
	return shell

func _impact(at: Vector2) -> void:
	for body in SevinaSpears.bodies_in(get_tree(), at, shell_radius, hit_enemies, true):
		body.take_damage(shell_damage, at)
	if on_hit_area.is_valid():
		on_hit_area.call(at, shell_radius, shell_damage)
	if world != null and world.has_method("shake_camera"):
		world.call("shake_camera", shake_seconds, shake_strength)
	_explosion(at)
	_scorch(at)
	struck.emit(at)

func _explosion(at: Vector2) -> void:
	var blast := Node2D.new()
	blast.name = "Blast"
	blast.position = at
	blast.z_as_relative = false
	blast.z_index = 970 + int(at.y)
	add_child(blast)
	var fire := Polygon2D.new()
	fire.polygon = ArtilleryShell.circle(shell_radius * 0.45, 14)
	fire.color = Color(1.0, 0.62, 0.25)
	blast.add_child(fire)
	var smoke := Polygon2D.new()
	smoke.polygon = ArtilleryShell.circle(shell_radius, 18)
	smoke.color = Color(0.32, 0.30, 0.34, 0.55)
	smoke.z_index = -1
	blast.add_child(smoke)
	var tween := blast.create_tween()
	tween.tween_property(fire, "scale", Vector2(2.0, 2.0), 0.35)
	tween.parallel().tween_property(blast, "modulate:a", 0.0, 0.7)
	tween.tween_callback(blast.queue_free)

## A black scorch on the ground with a few smoke puffs rising from it; both
## fade over scorch_seconds.
func _scorch(at: Vector2) -> void:
	var scorch := Node2D.new()
	scorch.name = "Scorch"
	scorch.position = at
	scorch.z_as_relative = false
	scorch.z_index = SCORCH_Z
	add_child(scorch)
	var mark := Polygon2D.new()
	var points := ArtilleryShell.circle(shell_radius * 0.55, 14)
	for i in points.size():
		points[i] *= _rng.randf_range(0.75, 1.15)
	mark.polygon = points
	mark.color = Color(0.08, 0.07, 0.09, 0.6)
	scorch.add_child(mark)
	var inner := Polygon2D.new()
	inner.polygon = ArtilleryShell.circle(shell_radius * 0.25, 10)
	inner.color = Color(0.03, 0.03, 0.04, 0.7)
	scorch.add_child(inner)
	var fade := scorch.create_tween()
	fade.tween_interval(scorch_seconds * 0.6)
	fade.tween_property(scorch, "modulate:a", 0.0, scorch_seconds * 0.4)
	fade.tween_callback(scorch.queue_free)
	for k in 4:
		var puff := Polygon2D.new()
		puff.polygon = ArtilleryShell.circle(_rng.randf_range(4.0, 7.0), 10)
		puff.color = Color(0.25, 0.24, 0.27, 0.5)
		puff.position = at + Vector2(_rng.randf_range(-8, 8), -2)
		puff.z_as_relative = false
		puff.z_index = 960 + int(at.y)
		puff.modulate.a = 0.0
		add_child(puff)
		var rise := puff.create_tween()
		rise.tween_interval(0.2 + k * 0.5)
		rise.tween_property(puff, "modulate:a", 1.0, 0.3)
		rise.parallel().tween_property(puff, "position", puff.position + Vector2(_rng.randf_range(-6, 6), -36), 2.6)
		rise.parallel().tween_property(puff, "scale", Vector2(2.2, 2.2), 2.6)
		rise.tween_property(puff, "modulate:a", 0.0, 0.6)
		rise.tween_callback(puff.queue_free)

## Follows the target body's motion to aim ahead of it.
func _track(delta: float) -> void:
	var body := target_body()
	if body == null or not is_instance_valid(body) or delta <= 0.0:
		_tracked = null
		_velocity = Vector2.ZERO
		return
	if body != _tracked:
		_tracked = body
		_tracked_last = body.global_position
		_velocity = Vector2.ZERO
		return
	var step := (body.global_position - _tracked_last) / delta
	_tracked_last = body.global_position
	# A jump (respawn, travel) is not motion.
	if step.length() > 400.0:
		_velocity = Vector2.ZERO
		return
	_velocity = _velocity.lerp(step, clampf(delta * 6.0, 0.0, 1.0))

## The body's recent motion in pixels per second, as used for the lead.
func tracked_velocity() -> Vector2:
	return _velocity
