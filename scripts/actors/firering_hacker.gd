class_name FireRingHacker
extends Enemy

## The Fire Ring hacker, one of Julius's men. He waits for the MC alone in the
## palace-gate yard of Pajser (AmbarWorld) and ends the fight in the city.
## He fights with his fists like any hacker while fireballs turn round him:
## - RING_COUNT fireballs at RING_RADIUS. Touching one burns for the
##   definition's "burn_damage"; the gaps between them let you step in, hit
##   him and step out.
## - After SWELL_EVERY seconds the ground glows red for SWELL_WARN seconds,
##   then the ring swells out to SWELL_RADIUS, stays there for SWELL_HOLD and
##   pulls back in. While it is wide, back off.
## - Below half his health a second ring of OUTER_COUNT fireballs turns the
##   other way at OUTER_RADIUS, so the gaps line up less often.
## The fireballs do not stop arrows.

const ART := "res://assets/art/ambar/firering_hacker.png"
const RING_COUNT := 3
const RING_RADIUS := 40.0
const RING_TURN := 2.2
const SWELL_RADIUS := 90.0
const SWELL_EVERY := 5.0
const SWELL_WARN := 0.8
const SWELL_OUT := 0.35
const SWELL_HOLD := 1.2
const SWELL_IN := 0.5
const OUTER_COUNT := 5
const OUTER_RADIUS := 70.0
const OUTER_TURN := -1.5
const BALL_SIZE := 6.0
## How close to a fireball's centre a fighter's body must come to be burned.
const TOUCH_RADIUS := 11.0
## The same fighter is burned at most once in this many seconds.
const BURN_SECONDS := 0.6
## The rings turn round his middle, not his feet.
const CENTRE := Vector2(0, -10)
const GLOW_COLOR := Color(1.0, 0.25, 0.1)

var _angle := 0.0
var _outer_angle := 0.0
var _radius := RING_RADIUS
## Seconds into the current swell cycle.
var _cycle := 0.0
var _clock := 0.0
## Instance id of each fighter burned recently, and when.
var _burned: Dictionary = {}
var _fx: Node2D
var _balls: Array[Node2D] = []
var _outer: Array[Node2D] = []
var _glow: Line2D

## How far the inner ring is from his middle now.
func ring_radius() -> float:
	return _radius

## True while the ground glows before the ring swells.
func warning() -> bool:
	return _cycle >= SWELL_EVERY and _cycle < SWELL_EVERY + SWELL_WARN

## Where every fireball is now, inner ring first.
func fireball_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for ball in _balls + _outer:
		if ball.visible:
			out.append(ball.global_position)
	return out

func outer_ring_on() -> bool:
	return health > 0 and health <= max_health / 2

func _physics_process(delta: float) -> void:
	if health <= 0 or _defeated:
		if _fx != null:
			_fx.visible = false
		return
	super._physics_process(delta)
	_step_rings(delta)

func _step_rings(delta: float) -> void:
	if _fx == null:
		_build_rings()
	_fx.visible = true
	_clock += delta
	_angle = wrapf(_angle + RING_TURN * delta, 0.0, TAU)
	_outer_angle = wrapf(_outer_angle + OUTER_TURN * delta, 0.0, TAU)
	_cycle += delta
	var out_at := SWELL_EVERY + SWELL_WARN
	var hold_at := out_at + SWELL_OUT
	var in_at := hold_at + SWELL_HOLD
	var end_at := in_at + SWELL_IN
	if _cycle >= end_at:
		_cycle -= end_at
	if _cycle < out_at:
		_radius = RING_RADIUS
	elif _cycle < hold_at:
		_radius = lerpf(RING_RADIUS, SWELL_RADIUS, (_cycle - out_at) / SWELL_OUT)
	elif _cycle < in_at:
		_radius = SWELL_RADIUS
	else:
		_radius = lerpf(SWELL_RADIUS, RING_RADIUS, (_cycle - in_at) / SWELL_IN)
	_glow.visible = warning()
	if _glow.visible:
		_glow.default_color = Color(GLOW_COLOR, 0.25 + 0.25 * sin(_clock * 18.0))
	for i in _balls.size():
		_balls[i].position = CENTRE + Vector2.from_angle(_angle + TAU * i / RING_COUNT) * _radius
	var outer := outer_ring_on()
	for i in _outer.size():
		_outer[i].visible = outer
		_outer[i].position = CENTRE + Vector2.from_angle(_outer_angle + TAU * i / OUTER_COUNT) * OUTER_RADIUS
	_burn()

## Burns everyone of the other side who touches a fireball.
func _burn() -> void:
	var damage := int(definition.get("burn_damage", 12))
	var teams := _teams()
	var team := teams.team_of(self) if teams != null else 1
	var balls := fireball_positions()
	for body in SmokvaBrawler._hostiles_of(get_tree(), teams, team):
		var id := body.get_instance_id()
		if _clock - float(_burned.get(id, -INF)) < BURN_SECONDS:
			continue
		var at := body.global_position + Vector2(0, -6)
		for ball: Vector2 in balls:
			if ball.distance_to(at) <= TOUCH_RADIUS:
				_burned[id] = _clock
				body.take_damage(damage, ball)
				break

func _teams() -> ArenaTeams:
	var world := get_tree().get_first_node_in_group("game_world") if is_inside_tree() else null
	var teams = world.get("teams") if world != null else null
	if teams is ArenaTeams and is_instance_valid(teams) and not (teams as ArenaTeams).entry_of(self).is_empty():
		return teams
	return null

func _build_rings() -> void:
	_fx = Node2D.new()
	_fx.name = "FireRings"
	_fx.z_index = 2
	add_child(_fx)
	_glow = Line2D.new()
	_glow.width = 8.0
	_glow.closed = true
	var points := PackedVector2Array()
	for step in 40:
		points.append(CENTRE + Vector2.from_angle(TAU * step / 40.0) * Vector2(SWELL_RADIUS, SWELL_RADIUS * 0.9))
	_glow.points = points
	_glow.z_index = -3
	_glow.visible = false
	_fx.add_child(_glow)
	for i in RING_COUNT:
		_balls.append(_fireball())
	for i in OUTER_COUNT:
		_outer.append(_fireball())

func _fireball() -> Node2D:
	var ball := Node2D.new()
	for layer: Array in [[BALL_SIZE, Color(0.95, 0.3, 0.08)], [BALL_SIZE * 0.65, Color(1.0, 0.62, 0.15)], [BALL_SIZE * 0.3, Color(1.0, 0.95, 0.6)]]:
		var disc := Polygon2D.new()
		var points := PackedVector2Array()
		for step in 10:
			points.append(Vector2.from_angle(TAU * step / 10.0) * float(layer[0]))
		disc.polygon = points
		disc.color = layer[1]
		ball.add_child(disc)
	_fx.add_child(ball)
	return ball
