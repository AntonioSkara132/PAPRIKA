class_name CenaBoss
extends SokolEnemy

## Cena of the Sokoli, in the portrait gallery of the palace on Ambar
## (AmbarWorld). He cannot be seen, and leaves no prints on the dry floor.
## Pumpoo sprays the floor with ice (SnowTurtle.floor_spray_every); after
## Cena walks over ice his next WET_STEPS steps leave wet footprints, one
## every STEP_EVERY pixels, fading over PRINT_SECONDS. He hits and runs:
## - He walks up unseen. While he winds up a strike he shows faintly
##   (WINDUP_ALPHA), and he strikes once, through armor (GameData.phased_blow).
## - Then he runs from whoever he hit, at RUN_SPEED times his speed, to an
##   open spot about RUN_DISTANCE away, turning to one side (each run turns
##   the other way). After RUN_SECONDS, or once there, he picks someone new:
##   whoever of the other side stands furthest from their friends.
## - A hit on him shows him for SEEN_SECONDS and sends him running too.
## The party's fighters do not go for him while he cannot be seen (group
## "unseen"); a swing or an arrow at where he is still hits him. He runs
## off at a third of his health (SokolEnemy).
## If he moves less than a pixel a frame for STUCK_SECONDS while running or
## chasing (pressed against a post or a wall), a run ends there, and a chase
## steps aside to an open spot for DETOUR_SECONDS first.

const ART := "res://assets/art/ambar/cena.png"
const SEEN_SECONDS := 1.5
const WINDUP_ALPHA := 0.35
const HIDDEN_ALPHA := 0.0
const WET_STEPS := 8
const RUN_SECONDS := 2.4
const RUN_SPEED := 2.0
## When no open spot is found: how far the run turns aside, as a share of
## running straight away.
const RUN_CURVE := 0.8
const RUN_DISTANCE := 130.0
## Run spots are tried this far, in radians, either side of straight away.
const RUN_FAN := 1.3
const STUCK_SECONDS := 0.6
const DETOUR_SECONDS := 0.7
const STEP_EVERY := 9.0
const PRINT_SECONDS := 2.6
const TRACK_SECONDS := 1.0
## Wet prints, pale blue on the cream marble.
const PRINT_COLOR := Color(0.4, 0.6, 0.85, 0.85)

var _seen_left := 0.0
var _run_left := 0.0
var _run_from := Vector2.ZERO
var _run_side := 1.0
var _run_to := Vector2.INF
var _stuck := 0.0
var _detour_to := Vector2.INF
var _detour_left := 0.0
var _walked := 0.0
var _last_at := Vector2.INF
var _left_foot := false
var _wet_steps := 0
## Seconds his newest wet print stays fresh enough for the party's fighters to
## follow (see tracked).
var _track_left := 0.0

## True while his wet prints give him away: he still has wet steps to leave,
## or his newest print is under TRACK_SECONDS old. The party's fighters
## (AmbarWorld.nearest_hostile) go for him then, as if he could be seen.
func tracked() -> bool:
	return _wet_steps > 0 or _track_left > 0.0

func seen() -> bool:
	return _seen_left > 0.0 or has_escaped

func running() -> bool:
	return _run_left > 0.0

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	var was := health
	super.take_damage(amount, source_position)
	if health < was:
		_seen_left = SEEN_SECONDS
		_hit_mark()
		if not has_escaped:
			_start_run(source_position)

## A white burst where he was hit, so the player sees where he stands.
func _hit_mark() -> void:
	if get_parent() == null:
		return
	var at := global_position + Vector2(0, -12)
	for k in 8:
		var ray := Line2D.new()
		ray.add_to_group(SmokvaBrawler.FX_GROUP)
		var way := Vector2.from_angle(k * TAU / 8.0)
		ray.points = PackedVector2Array([at + way * 4.0, at + way * 11.0])
		ray.width = 2.0
		ray.default_color = Color(1.0, 1.0, 1.0, 0.95)
		ray.z_index = 2000
		get_parent().add_child(ray)
		var tween := ray.create_tween().set_parallel()
		tween.tween_property(ray, "scale", Vector2(1.4, 1.4), 0.35)
		tween.tween_property(ray, "modulate:a", 0.0, 0.45)
		tween.chain().tween_callback(ray.queue_free)

func _physics_process(delta: float) -> void:
	_seen_left = maxf(0.0, _seen_left - delta)
	if has_escaped or health <= 0 or _defeated:
		_show()
		super._physics_process(delta)
		return
	var was_at := global_position
	if running():
		_run_left -= delta
		if _run_to.is_finite():
			_move_toward(_run_to, float(definition.get("speed", 66.0)) * RUN_SPEED)
			if global_position.distance_to(_run_to) < 6.0:
				_run_left = 0.0
		else:
			var away := (global_position - _run_from).normalized()
			if away == Vector2.ZERO:
				away = Vector2.RIGHT
			var aim := global_position + (away + away.orthogonal() * _run_side * RUN_CURVE).normalized() * 40.0
			_move_toward(aim, float(definition.get("speed", 66.0)) * RUN_SPEED)
		z_index = 100 + int(global_position.y)
		if _stuck_for(was_at, delta):
			_run_left = 0.0
		if not running():
			focus_target = _loneliest()
	elif _detour_left > 0.0:
		_detour_left -= delta
		_move_toward(_detour_to, float(definition.get("speed", 66.0)))
		z_index = 100 + int(global_position.y)
		if global_position.distance_to(_detour_to) < 4.0:
			_detour_left = 0.0
	else:
		var before := state
		var swing_at := _attack_target
		GameData.phased_blow = true
		super._physics_process(delta)
		GameData.phased_blow = false
		if before == State.TELEGRAPH and state == State.RECOVER:
			_seen_left = maxf(_seen_left, 0.2)
			_start_run(swing_at.global_position if is_instance_valid(swing_at) else global_position + Vector2.LEFT)
		elif state == State.CHASE and _stuck_for(was_at, delta):
			_detour_to = _open_spot(Vector2.from_angle(randf() * TAU), PI, 40.0)
			_detour_left = DETOUR_SECONDS if _detour_to.is_finite() else 0.0
	_leave_prints()
	_show()

func _start_run(from: Vector2) -> void:
	_run_from = from
	_run_left = RUN_SECONDS
	_run_side = -_run_side
	_stuck = 0.0
	_detour_left = 0.0
	var away := (global_position - from).normalized()
	_run_to = _open_spot(away if away != Vector2.ZERO else Vector2.RIGHT, RUN_FAN, RUN_DISTANCE)
	state = State.CHASE
	_attack_target = null
	_sprite.modulate = _base_modulate()

## True once he has moved less than a pixel a frame for STUCK_SECONDS.
func _stuck_for(was_at: Vector2, delta: float) -> bool:
	_stuck = _stuck + delta if global_position.distance_to(was_at) < 1.0 else 0.0
	if _stuck < STUCK_SECONDS:
		return false
	_stuck = 0.0
	return true

## An open spot `distance` away that he can walk to, within `fan` radians of
## `toward`. Spots on the side this run turns to and far from the other side
## are preferred. Vector2.INF when there is none.
func _open_spot(toward: Vector2, fan: float, distance: float) -> Vector2:
	var world := get_tree().get_first_node_in_group("game_world") if is_inside_tree() else null
	if world == null or not world.has_method("walkable") or world.get("tiled_loader") == null:
		return Vector2.INF
	var hostiles := _hostiles()
	var best := Vector2.INF
	var best_score := -INF
	for i in 13:
		var turn := lerpf(-fan, fan, i / 12.0)
		var wanted := global_position + toward.rotated(turn) * distance
		var spot: Vector2 = world.walkable(wanted)
		# A spot pulled far from where it was wanted is inside a wall or a post.
		if spot.distance_to(wanted) > 12.0:
			continue
		var path: PackedVector2Array = world.tiled_loader.get_walk_path(global_position, spot)
		if path.is_empty():
			continue
		var length := 0.0
		for k in range(1, path.size()):
			length += path[k - 1].distance_to(path[k])
		if length > distance * 1.6:
			continue
		var clear := 200.0
		for body in hostiles:
			clear = minf(clear, body.global_position.distance_to(spot))
		var score := clear + (40.0 if signf(turn) == _run_side else 0.0)
		if score > best_score:
			best_score = score
			best = spot
	return best

## How much of him shows, and whether the party's fighters can pick him.
func _show() -> void:
	var alpha := 1.0 if seen() else (WINDUP_ALPHA if state == State.TELEGRAPH else HIDDEN_ALPHA)
	modulate.a = alpha
	_label.visible = seen()
	if seen() and is_in_group("unseen"):
		remove_from_group("unseen")
	elif not seen() and not is_in_group("unseen"):
		add_to_group("unseen")

## The one of the other side who stands furthest from the rest of them.
func _loneliest() -> Node2D:
	var hostiles := _hostiles()
	var best: Node2D = null
	var best_gap := -1.0
	for body in hostiles:
		if not body.is_in_group("party_target"):
			continue
		var gap := INF
		for other in hostiles:
			if other != body:
				gap = minf(gap, body.global_position.distance_to(other.global_position))
		if gap > best_gap:
			best_gap = gap
			best = body
	return best

func _leave_prints() -> void:
	if _last_at == Vector2.INF:
		_last_at = global_position
	_walked += global_position.distance_to(_last_at)
	_last_at = global_position
	_track_left = maxf(0.0, _track_left - get_physics_process_delta_time())
	if SnowTurtle.IcePatch.under(get_tree(), global_position):
		_wet_steps = WET_STEPS
	if _walked < STEP_EVERY or get_parent() == null:
		return
	_walked = 0.0
	if _wet_steps <= 0:
		return
	_wet_steps -= 1
	_track_left = TRACK_SECONDS
	_left_foot = not _left_foot
	var foot := Polygon2D.new()
	foot.add_to_group(SmokvaBrawler.FX_GROUP)
	foot.add_to_group("cena_print")
	foot.polygon = PackedVector2Array([Vector2(-1.5, -2), Vector2(1.5, -2), Vector2(1.5, 2), Vector2(-1.5, 2)])
	foot.color = PRINT_COLOR
	var side := (velocity.normalized().orthogonal() if velocity != Vector2.ZERO else Vector2.RIGHT) * (2.5 if _left_foot else -2.5)
	foot.global_position = global_position + side
	foot.rotation = velocity.angle() + PI / 2.0 if velocity != Vector2.ZERO else 0.0
	foot.z_index = 50
	get_parent().add_child(foot)
	var tween := foot.create_tween()
	tween.tween_property(foot, "modulate:a", 0.0, PRINT_SECONDS)
	tween.tween_callback(foot.queue_free)
