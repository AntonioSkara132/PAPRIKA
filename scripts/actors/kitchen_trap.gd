class_name KitchenTrap
extends Node2D

## One of Colonel Pjeskers's traps in the palace kitchen (AmbarWorld). Each
## shows a warning for its kind's warn time before it goes off, and hurts
## only the side Pjeskers fights against (team 0).
## - "tile": a loose floor tile. When someone steps within TILE_REACH it
##   rattles, then spikes come up through it for TILE_DAMAGE. It sets again
##   after TILE_REARM seconds.
## - "grease": a puddle of grease, GREASE_RADIUS round. Every GREASE_EVERY
##   seconds its edge glows and sparks, then it burns for GREASE_BURN seconds,
##   GREASE_DAMAGE every GREASE_TICK seconds to everyone standing in it.
## - "stove": a burner. Every STOVE_EVERY seconds it turns white-hot and
##   smokes, then a jet of flame shoots over the floor in front of the stoves
##   (`zone`) for STOVE_DAMAGE, once per fighter.
## - "rack": the copper pot rack over the middle table. Every RACK_EVERY
##   seconds it creaks and sways, then swings hard across `zone` (the lanes
##   on both sides of the table): RACK_DAMAGE, and RACK_PUSH pixels away from
##   the table.

const TILE_REACH := 10.0
const TILE_DAMAGE := 22
const TILE_REARM := 4.0
const GREASE_RADIUS := 18.0
const GREASE_EVERY := 8.0
const GREASE_BURN := 2.5
const GREASE_DAMAGE := 8
const GREASE_TICK := 0.5
const STOVE_EVERY := 6.5
const STOVE_DAMAGE := 20
const RACK_EVERY := 9.0
const RACK_DAMAGE := 18
const RACK_PUSH := 28.0
const WARN_SECONDS := {"tile": 0.6, "grease": 1.0, "stove": 0.9, "rack": 1.0}
const FIRE_SECONDS := {"tile": 0.5, "grease": GREASE_BURN, "stove": 0.5, "rack": 0.4}
const WARN_COLOR := Color(1.0, 0.25, 0.25)

var kind := "tile"
var teams: ArenaTeams
## The stove's flame and the rack's swing: where they reach, in world space.
var zone := Rect2()
## "idle", "warn" or "fire".
var phase := "idle"
var _left := 0.0
var _clock := 0.0
var _rearm := 0.0
var _tick := 0.0
var _hit: Dictionary = {}

## A trap of `kind` at `at`; periodic traps start `delay` seconds into their wait.
static func make(trap_kind: String, at: Vector2, fight_teams: ArenaTeams, reach: Rect2 = Rect2(), delay: float = 0.0) -> KitchenTrap:
	var trap := KitchenTrap.new()
	trap.kind = trap_kind
	trap.position = at
	trap.teams = fight_teams
	trap.zone = reach
	trap._left = trap.every() - delay
	return trap

func every() -> float:
	match kind:
		"grease": return GREASE_EVERY
		"stove": return STOVE_EVERY
		"rack": return RACK_EVERY
	return 0.0

func _ready() -> void:
	add_to_group(SmokvaBrawler.FX_GROUP)
	add_to_group("kitchen_trap")
	z_index = 40 if kind in ["tile", "grease"] else 960

## True when `at` is inside what this trap hits.
func covers(at: Vector2) -> bool:
	match kind:
		"tile": return at.distance_to(global_position) <= TILE_REACH + 4.0
		"grease": return at.distance_to(global_position) <= GREASE_RADIUS
	return zone.has_point(at)

func _victims() -> Array[Node2D]:
	return SmokvaBrawler._hostiles_of(get_tree(), teams, 1)

func _physics_process(delta: float) -> void:
	_clock += delta
	_left -= delta
	_rearm = maxf(0.0, _rearm - delta)
	match phase:
		"idle":
			if kind == "tile":
				if _rearm <= 0.0:
					for body in _victims():
						if body.global_position.distance_to(global_position) <= TILE_REACH:
							_start("warn")
							break
			elif _left <= 0.0:
				_start("warn")
		"warn":
			if _left <= 0.0:
				_start("fire")
		"fire":
			_burn(delta)
			if _left <= 0.0:
				phase = "idle"
				_left = every()
				_rearm = TILE_REARM
	queue_redraw()

func _start(next: String) -> void:
	phase = next
	_left = float((WARN_SECONDS if next == "warn" else FIRE_SECONDS)[kind])
	_hit.clear()
	_tick = 0.0

func _burn(delta: float) -> void:
	if kind == "grease":
		_tick -= delta
		if _tick > 0.0:
			return
		_tick = GREASE_TICK
		for body in _victims():
			if covers(body.global_position):
				body.take_damage(GREASE_DAMAGE, global_position)
		return
	for body in _victims():
		var id := body.get_instance_id()
		if _hit.has(id) or not covers(body.global_position):
			continue
		_hit[id] = true
		match kind:
			"tile": body.take_damage(TILE_DAMAGE, global_position)
			"stove": body.take_damage(STOVE_DAMAGE, global_position)
			"rack":
				body.take_damage(RACK_DAMAGE, global_position)
				if body is CharacterBody2D:
					var push := Vector2(0, -1 if body.global_position.y < zone.get_center().y else 1) * RACK_PUSH
					(body as CharacterBody2D).move_and_collide(push)

func _draw() -> void:
	var flicker := 0.5 + 0.5 * sin(_clock * 20.0)
	match kind:
		"tile":
			var jitter := Vector2(sin(_clock * 60.0), 0) if phase == "warn" else Vector2.ZERO
			draw_rect(Rect2(Vector2(-6, -5) + jitter, Vector2(12, 10)), Color(0.72, 0.68, 0.6))
			draw_rect(Rect2(Vector2(-6, -5) + jitter, Vector2(12, 10)), Color(0.3, 0.27, 0.25), false, 1.0)
			if phase == "warn":
				draw_rect(Rect2(Vector2(-8, -7), Vector2(16, 14)), Color(WARN_COLOR, 0.35 + 0.3 * flicker), false, 1.0)
			elif phase == "fire":
				for x in [-4, 0, 4]:
					draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 2), Vector2(x, -10), Vector2(x + 2, 2)]), Color(0.78, 0.8, 0.86))
		"grease":
			var puddle := PackedVector2Array()
			for step in 16:
				puddle.append(Vector2.from_angle(TAU * step / 16.0) * Vector2(GREASE_RADIUS, GREASE_RADIUS * 0.6))
			draw_colored_polygon(puddle, Color(0.62, 0.5, 0.22, 0.75))
			if phase == "warn":
				draw_polyline(puddle + PackedVector2Array([puddle[0]]), Color(1.0, 0.55, 0.1, 0.4 + 0.5 * flicker), 2.0)
			elif phase == "fire":
				for i in 7:
					var x := -GREASE_RADIUS * 0.8 + i * GREASE_RADIUS * 0.27
					var h := 8.0 + 5.0 * sin(_clock * 14.0 + i)
					draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 2), Vector2(x, -h), Vector2(x + 3, 2)]), Color(1.0, 0.45 + 0.2 * (i % 2), 0.1, 0.9))
		"stove":
			var local := Rect2(zone.position - global_position, zone.size)
			if phase == "warn":
				draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.95, 0.8, 0.6 + 0.4 * flicker))
				draw_rect(local, Color(WARN_COLOR, 0.15 + 0.15 * flicker))
			elif phase == "fire":
				draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(local.end.x, local.end.y), Vector2(local.position.x, local.end.y)]), Color(1.0, 0.5, 0.1, 0.8))
		"rack":
			var sway := 0.0
			if phase == "warn":
				sway = 3.0 * sin(_clock * 16.0)
			elif phase == "fire":
				sway = 14.0 * sin(_clock * 30.0)
			var local := Rect2(zone.position - global_position, zone.size)
			# At rest the rack is the one painted on the map.
			if phase == "idle":
				return
			draw_rect(local, Color(WARN_COLOR, 0.12 if phase == "warn" else 0.3))
			draw_line(Vector2(local.position.x + 6, sway * 0.3), Vector2(local.end.x - 6, sway * 0.3), Color(0.25, 0.2, 0.18), 2.0)
			for i in 6:
				var x := lerpf(local.position.x + 10, local.end.x - 10, i / 5.0)
				draw_circle(Vector2(x, 5 + sway), 3.0, Color(0.8, 0.45, 0.2))
