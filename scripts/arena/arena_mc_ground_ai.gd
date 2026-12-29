class_name ArenaMcGroundAi
extends ArenaMcAi

## The AI of the "cruiser" MC (ArenaRoster.MC_LEVELS): ArenaMcAi with Glitching III and
## better footwork. Everything goes through the real Player, paid from the glitch
## meter with the moves' own cooldowns, and 0.2 s late like ArenaMcAi. He keeps the
## player's limits: a Ground Wave goes one of the four ways he faces (a tap of Y), and
## while the Ground Trap's marker travels to its spot he stands still.
##   - Ground Trap, with any weapon: aimed where the target will be when the marker
##     gets there (its speed is GLITCH.trap_aim_speed), not where it stood.
##   - Ground Wave: when the Wave is ready and the target is in WAVE_SIGHT, he steps
##     sideways onto the target's row or column (at most LINE_UP_SECONDS, then he
##     lets it be for LINE_UP_REST) and sends it along that line. He also aims it
##     where the target is going.
##   - A trapped target can't hit back: trap, Wave, then he walks in and Combos.
##   - Ground Wall: when a blow is coming and the target is close, he raises it
##     between them; the Wave runs under walls, so he sends it through his own wall.
##   - Between two blows he steps back from an opponent well inside his own reach.
##   - He evades the blows of Donat, Davor, Opto and Olgra too (reads_party).
## The Wave keeps nothing back and the Trap keeps TRAP_KEEP; his other moves keep
## the price of one Evade in the meter, as ArenaMcAi does.

const WAVE_SIGHT := 150.0
const WAVE_LINE := 10.0
## He steps sideways to line up a Wave only when the line is this close.
const LINE_UP_REACH := 48.0
const LINE_UP_SECONDS := 0.9
const LINE_UP_REST := 1.5
const TRAP_FROM := 40.0
## What he keeps in the meter after a Trap: enough for an Evade soon after.
const TRAP_KEEP := 10.0
const WALL_CLOSE := 70.0
## He raises the Wall when the next blow lands within this many seconds.
const WALL_THREAT := 0.45
## He steps back while the target is inside this share of his reach.
const STEP_BACK_SHARE := 0.62

## Moves left out, for comparison runs: "wave", "trap", "wall", "step_back".
static var skip: Array = []

## How often he used each ground move, for the tests.
var used := {}
var _trap_wait := 0.0
var _trap_at := Vector2.INF
var _wall_left := 0.0
var _line_up_left := 0.0
var _line_up_rest := 0.0

func _init() -> void:
	reads_party = true

func _before_attack(mc: Player, world: GameWorld, target: Node2D, delta: float) -> bool:
	var evade := float(GameData.GLITCH.evade_cost)
	var offset := target.global_position - mc.global_position
	var distance := offset.length()
	var weapon := GameState.weapon_definition()
	var reach := float(weapon.get("reach", 24.0))
	var ranged := bool(weapon.get("ranged", false))
	_wall_left = maxf(0.0, _wall_left - delta)
	_line_up_rest = maxf(0.0, _line_up_rest - delta)
	# The trap marker is on its way: he stands still until it springs.
	if _trap_at.is_finite():
		_trap_wait -= delta
		mc.velocity = Vector2.ZERO
		if _trap_wait <= 0.0:
			if mc.glitch_ground("ground_trap", _trap_at):
				_count("trap")
			_trap_at = Vector2.INF
		return true
	if mc.is_comboing() or mc.is_phasing():
		return false
	var held := GroundGlitch.trapped(target)
	# A Wave does more than an Evade saves (about 90 damage against one blow), so he
	# doesn't keep an Evade's price back for it. Against fast hitters the Evades
	# keep the meter under 80, and a Wave that waits for 80 never comes.
	var keep := 0.0

	# A blow is on its way and he is close: the Wall goes up between them.
	if _can(mc, "wall", 0.0) and _next_hit <= WALL_THREAT and distance < WALL_CLOSE and distance > 26.0 and not held:
		mc.facing = mc._cardinal(offset)
		if mc.glitch_ground("ground_wall"):
			_count("wall")
			_wall_left = float(GameData.GLITCH.wall_seconds)
			return true

	if _can(mc, "wave", keep) and distance < WAVE_SIGHT:
		var lead := _lead(target, distance / float(GameData.GLITCH.wave_speed)) if not held else target.global_position
		var aim := lead - mc.global_position
		if _wave(mc, aim):
			_line_up_left = 0.0
			return false
		# One step sideways puts the target on his row or column.
		if _line_up_rest <= 0.0 and _next_hit > WALL_THREAT and (distance > reach * 0.9 or held or _wall_left > 0.0):
			var spot := _line_up_spot(mc, world, lead)
			if spot.is_finite():
				_line_up_left += delta
				if _line_up_left > LINE_UP_SECONDS:
					_line_up_left = 0.0
					_line_up_rest = LINE_UP_REST
				else:
					_walk(mc, world, spot)
					return true

	if _can(mc, "trap", TRAP_KEEP) and not held and distance > TRAP_FROM and distance < float(GameData.GLITCH.trap_reach):
		var wait := maxf(0.0, distance - float(GameData.GLITCH.trap_aim_start)) / float(GameData.GLITCH.trap_aim_speed)
		var at := _lead(target, wait + REACTION_SECONDS)
		var from_mc := at - mc.global_position
		if from_mc.length() > float(GameData.GLITCH.trap_reach):
			at = mc.global_position + from_mc.limit_length(float(GameData.GLITCH.trap_reach))
		if world.tiled_loader == null or world.tiled_loader.is_walkable_position(at):
			_trap_at = at
			_trap_wait = maxf(0.0, at.distance_to(mc.global_position) - float(GameData.GLITCH.trap_aim_start)) / float(GameData.GLITCH.trap_aim_speed)
			mc.facing = mc._cardinal(offset)
			return true

	# Behind his Wall he waits for the meter rather than walking round it.
	if _wall_left > 0.0 and distance > reach and not ranged and mc.glitch_meter < evade + float(GameData.GLITCH.wave_cost):
		mc.velocity = Vector2.ZERO
		mc.facing = mc._cardinal(offset)
		return true

	# A held target gets the Combo at once.
	if held and not ranged and distance <= reach * 0.9 and mc._attack_cooldown <= 0.0 \
			and GameState.knows_glitch_move("combo") and mc.glitch_meter >= float(GameData.GLITCH.combo_cost):
		mc.facing = mc._cardinal(offset)
		mc.velocity = Vector2.ZERO
		if mc.glitch_combo():
			_count("trap_combo")
			return true

	if not ranged and not held and not skip.has("step_back") and mc._attack_cooldown > 0.05 and distance < reach * STEP_BACK_SHARE:
		var away := -offset.normalized() if distance > 1.0 else Vector2.DOWN
		if world.tiled_loader == null or world.tiled_loader.is_walkable_position(mc.global_position + away * 12.0):
			_walk(mc, world, mc.global_position + away * 12.0)
			return true
	return false

## Where `target` will stand in `seconds`, going on as it moves now.
func _lead(target: Node2D, seconds: float) -> Vector2:
	var moving: Vector2 = target.get("velocity") if "velocity" in target else Vector2.ZERO
	if GroundGlitch.trapped(target):
		moving = Vector2.ZERO
	return target.global_position + moving * seconds

## The nearest walkable spot that puts `at` on his row or column within
## WAVE_SIGHT, or INF when neither line is within LINE_UP_REACH.
func _line_up_spot(mc: Player, world: GameWorld, at: Vector2) -> Vector2:
	var offset := at - mc.global_position
	var candidates: Array[Vector2] = []
	if absf(offset.y) <= LINE_UP_REACH and absf(offset.x) > 24.0 and absf(offset.x) < WAVE_SIGHT - 10.0:
		candidates.append(Vector2(mc.global_position.x, at.y))
	if absf(offset.x) <= LINE_UP_REACH and absf(offset.y) > 24.0 and absf(offset.y) < WAVE_SIGHT - 10.0:
		candidates.append(Vector2(at.x, mc.global_position.y))
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(mc.global_position) < b.distance_squared_to(mc.global_position))
	for spot in candidates:
		if world.tiled_loader == null or world.tiled_loader.is_walkable_position(spot):
			return spot
	return Vector2.INF

func _can(mc: Player, short: String, keep: float) -> bool:
	return not skip.has(short) and GameState.knows_glitch_move("ground_" + short) and mc.ground_cooldown("ground_" + short) <= 0.0 \
		and mc.glitch_meter >= keep + float(GameData.GLITCH[short + "_cost"]) and not KizaruSeal.stops(mc)

func _wave(mc: Player, offset: Vector2) -> bool:
	var way := mc._cardinal(offset)
	if offset.dot(way) > WAVE_SIGHT or offset.dot(way) < 16.0 or absf(offset.cross(way)) > WAVE_LINE:
		return false
	mc.facing = way
	if not mc.glitch_ground("ground_wave"):
		return false
	_count("wave")
	return true

func _count(move: String) -> void:
	used[move] = int(used.get(move, 0)) + 1
