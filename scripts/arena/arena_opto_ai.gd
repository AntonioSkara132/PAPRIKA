class_name ArenaOptoAi
extends RefCounted

## Fights as the cruiser Opto (ArenaRoster.CRUISER_OPTO) in the arena: Opto with
## everything he can make from the cruiser escape on (scripts/actors/opto_shapes.gd).
## OptoFighter.brain holds it; while it does, it replaces his story AI. It only does
## what a player in his body can do, through the same functions and with the same
## material (100, shared by armour, bubble and shapes) and cooldowns.
##
## What he does, first match first:
##   - Ball Run through his target when he sees a hit coming within DODGE_LEAD
##     and his armour is off or he is hurt;
##   - the bubble whenever it is ready and an enemy is close to him or to an ally it
##     would cover, or one of them is hurt (OptoFighter._wants_shield);
##   - Shield Link to a hurt ally (OptoFighter._ai_link);
##   - the Large Ring for two or more opponents, or for one while his hands are empty;
##   - the Cage, while OptoShapes.CAGE_ON is on (it is off): he takes the armour off for the material, shuts his target in
##     and hammers it from outside its reach until the bars go;
##   - Ball Roll at an opponent further off than the Hammer reaches;
##   - the Hand instead of the Hammer while he is hurt and either has little or no
##     armour or two opponents are on him: it does less damage and pushes further;
##   - otherwise the Hammer, struck from HAMMER_STAND away, stepping back from
##     an opponent who comes inside CLOSE.
## Cena cannot be seen until he winds up a strike; Opto hits back at him then.
## Limits a player's hands have and the powers themselves do not: he sees a warning
## REACTION_SECONDS late (ArenaMcAi's rule), swings at most once in SWING_SECONDS,
## and needs SWAP_SECONDS to put a shape or the armour on or away. The Cage has
## no cooldown in the game; he waits CAGE_REST between two.

const DODGE_LEAD := 0.12
const SWING_SECONDS := 0.8
const SWAP_SECONDS := 0.25
const CAGE_REST := 6.0
const HAMMER_STAND := 58.0
const HAMMER_REACH := 66.0
const HAND_STAND := 78.0
const HAND_REACH := 88.0
const CLOSE := 46.0
const HURT := 0.45
const THIN_PLATES := 14.0
const ROLL_SIGHT := 150.0

## Powers left out, for comparison runs: "cage", "hand", "ball", "bubble", "ring".
static var skip: Array = []

## How often he used each power, for the tests.
var used := {}
var _eyes := ArenaMcAi.new()
var _swap_left := 0.0
var _swing_left := 0.0
var _cage_rest := 0.0

## Who his next blow is for, null for nobody.
var _aimed_at: Node2D

func _init() -> void:
	_eyes.reads_party = true

## One physics step on his own. False: RaidSoldier's hunt and boat hook apply.
func step(opto: OptoFighter, world: GameWorld, delta: float) -> bool:
	_swap_left = maxf(0.0, _swap_left - delta)
	_swing_left = maxf(0.0, _swing_left - delta)
	var shapes := opto.shapes
	if shapes == null or shapes.cage_left <= 0.0:
		_cage_rest = maxf(0.0, _cage_rest - delta)
	var next_hit := _eyes.watch(opto, world, delta)
	var target := world.nearest_foe(opto.global_position, INF)
	if shapes == null or not opto.fights:
		return false
	if target == null and next_hit < INF:
		target = _striker(opto)
	_aimed_at = target
	if target == null:
		# Nobody he can see: he makes himself ready.
		_dress(opto, shapes)
		if shapes.held.is_empty():
			_take_out(shapes, "hammer")
		return false
	var offset := target.global_position - opto.global_position
	var distance := offset.length()
	var health := float(opto.health) / maxf(1.0, float(opto.max_health))
	var bare := not shapes.armour_on and not opto.shield_up()

	if _may("ball") and next_hit <= DODGE_LEAD and (bare or health < HURT) and opto.ball_run_ready():
		if opto.ball_run(offset if opto._clear_line(target.global_position) else -offset):
			_count("ball_run")
			return true
	if _may("bubble") and distance < 100.0 and opto.shield_ready() and _wants_bubble(opto, shapes, health):
		_free(shapes, OptoFighter.Shapes.SHIELD_COST + (0 if not shapes.armour_on else -OptoFighter.Shapes.ARMOUR_RESERVE))
		if shapes.available + (OptoFighter.Shapes.ARMOUR_RESERVE if shapes.armour_on else 0) >= OptoFighter.Shapes.SHIELD_COST and opto.raise_shield():
			_count("bubble")
			return true
	if opto._ai_link():
		_count("link")
	if _may("ring") and opto.ring_ready() and opto.ring_targets().size() >= (2 if not shapes.held.is_empty() else 1):
		if opto.ring_attack():
			_count("ring")
			return true
	if _may("cage") and _cage(opto, shapes, target, offset):
		return true
	_dress(opto, shapes)
	if _may("ball") and distance > HAMMER_REACH and distance < ROLL_SIGHT and opto._clear_line(target.global_position) and opto.ball_roll(offset):
		_count("ball_roll")

	var pressed: bool = bare or shapes.plates < THIN_PLATES or _close_foes(opto) >= 2
	var want := "hand" if _may("hand") and health < HURT and pressed else "hammer"
	if not shapes.held.has(want):
		_take_out(shapes, want)
	if shapes.held.is_empty():
		if opto.small_ring_ready() and not opto.ring_targets(OptoFighter.SMALL_RING_RADIUS).is_empty():
			opto.small_ring_attack()
			_count("small_ring")
			return true
		return false
	_fight_with(opto, world, shapes, String(shapes.held[-1]), target, offset, delta)
	return true

## While he rolls: he lets go once he is past everyone near him.
func while_rolling(opto: OptoFighter, world: GameWorld) -> void:
	var rolled := OptoFighter.BALL_RUN_SECONDS - opto.rolling_left
	if rolled > 0.35 and world.nearest_foe(opto.global_position, 50.0) == null:
		opto.release_ball()

## Whoever is winding up a blow on him that he may not have seen before it (Cena).
func _striker(opto: OptoFighter) -> Node2D:
	for node in opto.get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and (node as Enemy).health > 0 and (node as Enemy).seconds_until_hit(opto) < INF:
			return node
	return null

func _close_foes(opto: OptoFighter) -> int:
	return opto.ring_targets(CLOSE + 14.0).size()

func _may(power: String) -> bool:
	return not skip.has(power)

func _count(power: String) -> void:
	used[power] = int(used.get(power, 0)) + 1

func _wants_bubble(opto: OptoFighter, shapes: Node2D, health: float) -> bool:
	if health < HURT or not shapes.locked.is_empty() or (shapes.armour_on and shapes.plates < THIN_PLATES):
		return true
	return opto._wants_shield()

## Seconds until his next Hammer or Hand blow lands on `victim`, INF when it can't
## reach it. For the Evades of the MC and Donat (OptoFighter.seconds_until_hit). A
## blow lands the moment he swings, so this is what is left of SWING_SECONDS and of
## the last blow, and it counts only while `victim` stands where he would strike:
## at his own target, or close enough to it to be hit as well.
func seconds_until_blow(opto: OptoFighter, victim: Node2D) -> float:
	var shapes := opto.shapes
	if not is_instance_valid(_aimed_at) or opto.rolling() or opto.casting != "" or KizaruSeal.stops(opto):
		return INF
	var shape := String(shapes.held[-1])
	var from := opto.global_position
	var offset: Vector2 = _aimed_at.global_position - from
	var distance := offset.length()
	if distance < 6.0 or distance > (HAMMER_REACH if shape == "hammer" else HAND_REACH) or not shapes._clear(victim.global_position):
		return INF
	var way := offset / distance
	var to_victim := victim.global_position - from
	if shape == "hammer":
		if to_victim.distance_to(way * 38.0) > OptoFighter.Shapes.RADIUS or not shapes._clear(from + way * 38.0):
			return INF
	elif absf(to_victim.cross(way)) > OptoFighter.Shapes.WIDTH or to_victim.dot(way) < 0.0 or to_victim.dot(way) > OptoFighter.Shapes.REACH:
		return INF
	return maxf(maxf(_swing_left, _swap_left), float(shapes.impact_left))

## Puts shapes away until `cost` material is free.
func _free(shapes: Node2D, cost: float) -> void:
	while shapes.available < cost and not shapes.held.is_empty():
		shapes.toggle_held(String(shapes.held[-1]))
		_swap_left = SWAP_SECONDS

## The armour goes on whenever its material is free, nothing of his is broken
## and neither the bubble nor the Cage is up.
func _dress(opto: OptoFighter, shapes: Node2D) -> void:
	if shapes.armour_on or opto.shield_up() or shapes.cage_left > 0.0 or not shapes.locked.is_empty() or _swap_left > 0.0:
		return
	if shapes.available >= OptoFighter.Shapes.ARMOUR_RESERVE and shapes.toggle_armour():
		_swap_left = SWAP_SECONDS
		_count("armour")

func _take_out(shapes: Node2D, shape: String) -> void:
	if _swap_left > 0.0:
		return
	if not shapes.held.is_empty():
		shapes.toggle_held(String(shapes.held[-1]))
	if shapes.available >= float(shapes.COST[shape]) and shapes.toggle_held(shape):
		_swap_left = SWAP_SECONDS

## The Cage round the target, with the Hammer kept in hand. True when it goes up.
func _cage(opto: OptoFighter, shapes: Node2D, target: Node2D, offset: Vector2) -> bool:
	if not shapes.knows("cage") or shapes.cage_left > 0.0 or _cage_rest > 0.0 or shapes.impact_left > 0.0 or _swap_left > 0.0 or opto.shield_up() or not shapes.locked.is_empty():
		return false
	if absf(offset.length() - 56.0) > OptoFighter.Shapes.RADIUS - 10.0 or not shapes._clear(opto.global_position + offset.normalized() * 56.0) or not shapes._clear(target.global_position):
		return false
	if shapes.armour_on and shapes.available < float(shapes.COST["cage"]):
		shapes.toggle_armour()
	_free(shapes, float(shapes.COST["cage"]))
	opto.facing = offset.normalized()
	if not shapes.cast("cage", opto.facing):
		return false
	_cage_rest = CAGE_REST
	_count("cage")
	return true

func _fight_with(opto: OptoFighter, world: GameWorld, shapes: Node2D, shape: String, target: Node2D, offset: Vector2, delta: float) -> void:
	opto.z_index = 100 + int(opto.global_position.y)
	opto._cooldown = maxf(0.0, opto._cooldown - delta)
	opto._repath -= delta
	opto.velocity = Vector2.ZERO
	var reach := HAMMER_REACH if shape == "hammer" else HAND_REACH
	var stand := HAMMER_STAND if shape == "hammer" else HAND_STAND
	var distance := offset.length()
	var way := offset.normalized() if distance > 1.0 else opto.facing
	var hits: bool = distance <= reach and distance >= 6.0 and shapes._clear(target.global_position)
	if hits and shape == "hammer":
		hits = shapes._clear(opto.global_position + way * 38.0)
	if hits and _swing_left <= 0.0 and shapes.impact_left <= 0.0 and _swap_left <= 0.0:
		opto.facing = way
		if shapes.cast(shape, way):
			_swing_left = SWING_SECONDS
			_count(shape)
			return
	if distance < CLOSE or (shapes.cage_left > 0.0 and distance < stand - 4.0):
		# Straight back, or to a side when there is a wall behind him.
		for turn: float in [0.0, 0.8, -0.8, 1.5, -1.5]:
			var step_to := opto.global_position - way.rotated(turn) * 14.0
			if world.tiled_loader.is_walkable_position(step_to):
				opto.velocity = -way.rotated(turn) * opto.speed * world.movement_factor(opto.global_position, opto)
				opto.move_and_slide()
				opto.facing = way
				return
		return
	if not hits or distance > stand + 4.0:
		opto._walk_to(target.global_position, opto.speed)
		return
	opto.facing = way
