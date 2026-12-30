extends Node

## Real battles of the Lasta, flown by a bot with the ordinary controls, to compare the hull she
## starts with and the parts she carries. It reports and checks nothing.
## RUNS battles a row; BATTLES and SETUPS (comma lists) and PILOT=careful|plain pick what is flown.
##
## Setups: "full" no parts and a whole hull, "half" no parts and what Veki's free patch leaves,
## a number no parts and that percentage of the hull (from the free patch up), "parts" every part
## that can be owned by that battle and a whole hull.
## The careful pilot decides DECIDE seconds apart, sees a shot or a warning only REACT seconds
## after it appears, and steers where it is hit least while keeping a side to the enemy.
## The plain pilot only keeps a side to the enemy and never dodges. Both fire a side, or the hook,
## when they expect the shot to come close, with a random error in what they expect.

const STEP := 1.0 / 60.0
const DECIDE := 0.15
const REACT := 0.3
const AHEAD := 1.6
const STALE := 9.0
const LONGEST := 400.0
const KEEP := 115.0

const EARLY: Array[String] = ["plating_1", "loaders", "tnt"]
## Battle -> [enemy ship, flags the MC has by then, parts he can own by then].
const FIGHTS := {
	"scrap": ["scrap_ship", [], ["plating_1"]],
	"parrots": ["parrot_ship", [], EARLY],
	"kiwis": ["kiwi_ship", [], EARLY],
	"turtles": ["turtle_ship", [], EARLY],
	"dvornik": ["kizaru_ship", [ShipBattle.HOOK_FLAG], EARLY],
	"icevanillas": ["icevanilla_ship", [ShipBattle.HOOK_FLAG, BattleShip.REFIT_FLAG], EARLY],
	"coyotes": ["coyote_skiff_sundown", [ShipBattle.HOOK_FLAG, BattleShip.REFIT_FLAG], EARLY],
}

var layer: CanvasLayer
var careful := true
var rng := RandomNumberGenerator.new()
var _clock := 0.0
var _next_decision := 0.0
var _steer := 0.0
var _throttle := 1.0
var _aim_error := 0.0
var _closing := true
var _last_shot := 0.0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		printerr("Set XDG_DATA_HOME to a scratch folder")
		get_tree().quit(1)
		return
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	layer = CanvasLayer.new()
	add_child(layer)
	careful = OS.get_environment("PILOT") != "plain"
	var runs := maxi(1, int(OS.get_environment("RUNS")))
	var fights := _list("BATTLES", FIGHTS.keys())
	var setups := _list("SETUPS", ["full", "half", "parts"])
	for fight: String in fights:
		for setup: String in setups:
			_row(fight, setup, runs)
	get_tree().quit()

func _list(variable: String, all: Array) -> Array:
	return Array(OS.get_environment(variable).split(",")) if OS.has_environment(variable) else all

func _row(fight: String, setup: String, runs: int) -> void:
	var definition: Array = FIGHTS[fight]
	var results := {}
	var seconds := 0.0
	var left := 0.0
	var worst := 1000
	var enemy_left := 0.0
	var riders := 0
	var low := 0
	var started := ""
	for run in runs:
		GameState.start_new_game()
		GameState.defeated_persistent_enemies.append(GameState.ROCK_UNLOCK_FLAG)
		for flag: String in definition[1]:
			GameState.defeated_persistent_enemies.append(flag)
		if setup == "parts":
			GameState.lasta_parts.assign(definition[2])
		elif setup == "half":
			GameState.lasta_damage = GameState.lasta_max_hull() - 1
		elif setup.is_valid_int():
			GameState.set_lasta_hull(ceili(GameState.lasta_max_hull() * setup.to_int() / 100.0))
		var battle: ShipBattle
		match fight:
			"icevanillas": battle = IceVanillasBattle.new()
			"coyotes": battle = CoyotesBattle.new()
			_: battle = ShipBattle.new()
		battle.enemy_id = String(definition[0])
		layer.add_child(battle)
		battle.set_process(false)
		started = "%d/%d" % [battle.player.hull, battle.player.max_hull]
		# The same seeds in every setup.
		battle.rng.seed = 5000 + run
		rng.seed = 9000 + run
		_clock = 0.0
		_next_decision = 0.0
		_closing = true
		_last_shot = 0.0
		while not battle.is_over() and _clock < LONGEST:
			_fly(battle)
			battle.step(STEP)
			_clock += STEP
		_release()
		var result := battle.state if battle.is_over() else "too long"
		results[result] = int(results.get(result, 0)) + 1
		seconds += _clock
		left += battle.player.hull
		worst = mini(worst, battle.player.hull)
		enemy_left += battle.enemy.hull
		if battle is CoyotesBattle:
			riders += (battle as CoyotesBattle).boarded_riders
			low += int(battle.player.hull <= int(battle.player.max_hull * CoyotesBattle.GIVE_UP_SHARE))
		elif fight == "turtles":
			low += int(battle.player.hull <= battle.player.max_hull * float(battle.enemy_definition["hook_player_share"]))
		battle.free()
	var more := ""
	if fight == "coyotes":
		more = "  riders aboard %.1f of 6, hull ran low %d" % [float(riders) / runs, low]
	elif fight == "turtles":
		more = "  hooked because the Lasta was low %d" % low
	print("ROW %-7s %-11s %-5s start %-7s %s  %5.1f s  hull left %5.1f (least %d)  enemy hull %5.1f%s" % [
		"careful" if careful else "plain", fight, setup, started, results, seconds / runs, left / runs, worst, enemy_left / runs, more])

# ---------- the pilot ----------

func _fly(battle: ShipBattle) -> void:
	if _clock >= _next_decision:
		_next_decision = _clock + DECIDE
		_aim_error = rng.randf_range(-9.0, 9.0)
		_decide(battle)
	_release()
	if _steer != 0.0:
		Input.action_press("move_left" if _steer < 0.0 else "move_right", absf(_steer))
	if _throttle != 0.0:
		Input.action_press("move_down" if _throttle < 0.0 else "move_up")
	_shoot(battle)

func _release() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

## The ship it fights now: the nearest one that is worth a shot.
func _target(battle: ShipBattle) -> BattleShip:
	if battle is CoyotesBattle:
		var best: BattleShip = null
		for skiff: Dictionary in (battle as CoyotesBattle).riding():
			var ship: BattleShip = skiff["ship"]
			if best == null or battle.player.position.distance_to(ship.position) < battle.player.position.distance_to(best.position):
				best = ship
		return best if best != null else battle.enemy
	return battle.target()

func _decide(battle: ShipBattle) -> void:
	var target := _target(battle)
	var threats := _threats(battle) if careful else []
	# Both pilots keep clear of the other ships' hulls.
	for ship in battle._enemy_ships():
		threats.append(_threat(ship.position, ship.forward() * ship.speed * 0.8, 0.0, AHEAD, battle.player.radius + ship.radius + 10.0, 8.0))
	var course := _course(battle.player, target)
	var best := INF
	# Going round in circles without a shot for STALE seconds: brake for a moment, which lets it
	# turn on the spot, and the enemy sails into its side.
	var stale := _clock - _last_shot
	var throttles := [-1.0] if stale > STALE and fmod(stale, STALE) < 3.0 else [1.0, 0.0, -1.0]
	for steer in [0.0, -1.0, 1.0, -0.5, 0.5]:
		for throttle: float in throttles:
			var cost := _cost(battle, course, threats, steer, throttle)
			if cost < best:
				best = cost
				_steer = steer
				_throttle = throttle

## The heading it wants: straight at the target until it is CLOSE to it, then the one that turns the
## nearer loaded side so that a barrel, which keeps the Lasta's own speed, flies at it. Once that
## side is fired, or the target is out of reach again, it sails in for the next one.
func _course(me: BattleShip, target: BattleShip) -> float:
	var to := target.position + target.forward() * target.speed * 0.5 - me.position
	var reach := KEEP + target.radius + 20.0
	if to.length() > reach:
		_closing = true
	elif to.length() < KEEP:
		_closing = false
	if _closing:
		return to.angle()
	var off_nose := PI / 2.0 - atan2(me.speed, ShipBattle.TNT_SPEED)
	if to.length() < me.radius + target.radius + 30.0:
		off_nose += 0.5
	var left_way := to.angle() + off_nose
	var right_way := to.angle() - off_nose
	# A loaded side counts as nearer than an empty one.
	var left_turn := absf(angle_difference(me.heading, left_way)) + float(me.reload["left"])
	var right_turn := absf(angle_difference(me.heading, right_way)) + float(me.reload["right"])
	return left_way if left_turn < right_turn else right_way

## How bad `steer` and `throttle` would be: the damage of the threats that would hit within AHEAD
## seconds, how far the heading ends up from `course`, the speed given up, and an end by the edge.
func _cost(battle: ShipBattle, course: float, threats: Array, steer: float, throttle: float) -> float:
	var me := battle.player
	var at := me.position
	var heading := me.heading
	var speed := me.speed
	var cost := 0.0 if throttle > 0.0 else 1.5
	var taken: Array = []
	var t := 0.0
	var dt := 0.1
	while t < AHEAD:
		var grip := 0.45 + 0.55 * clampf(speed / me.max_speed, 0.0, 1.0)
		if t < 0.6:
			heading += steer * me.turn_rate * grip * dt
		speed = clampf(speed + me.accel * (1.0 if throttle >= 0.0 else 1.5) * throttle * dt, 0.0, me.max_speed)
		at += (Vector2.from_angle(heading) * speed + battle.current_at(at)) * dt
		at = at.clamp(ShipBattle.ARENA.position + Vector2.ONE * me.radius, ShipBattle.ARENA.end - Vector2.ONE * me.radius)
		t += dt
		for i in threats.size():
			if i in taken:
				continue
			var threat: Dictionary = threats[i]
			if t < float(threat["from"]) or t > float(threat["to"]) + dt:
				continue
			var middle: Vector2 = Vector2(threat["pos"]) + Vector2(threat["vel"]) * (t - float(threat["from"]))
			if at.distance_to(middle) <= float(threat["reach"]):
				taken.append(i)
				cost += float(threat["damage"])
	if not ShipBattle.ARENA.grow(-70.0).has_point(at):
		cost += 1.5 + ShipBattle.ARENA.get_center().distance_to(at) * 0.004
	return cost + absf(angle_difference(heading, course)) * 3.0

## What the pilot has had time to see: {pos, vel, from, to, reach, damage}, a circle that moves
## and hurts between `from` and `to` seconds from now.
func _threats(battle: ShipBattle) -> Array:
	var me := battle.player
	var list: Array = []
	for bolt: Dictionary in battle.bolts:
		if _seen(bolt):
			list.append(_threat(bolt["pos"], bolt["vel"], 0.0, float(bolt["life"]), me.radius + (ShipBattle.CHAIN_LENGTH / 2.0 if bolt.get("kind", "") == "chain" else 0.0) + 4.0, float(bolt["damage"])))
	for egg: Dictionary in battle.eggs:
		if _seen(egg):
			var boom: bool = egg.get("kind", "egg") == "boom"
			var lands := float(egg.get("flight", ShipBattle.EGG_FLIGHT)) - float(egg["time"])
			list.append(_threat(egg["to"], Vector2.ZERO, lands, lands, (ShipBattle.BOOM_RADIUS if boom else ShipBattle.EGG_CIRCLE) + me.radius,
				float(battle.enemy_definition["boom_damage" if boom else "egg_damage"])))
	for escort: Dictionary in battle.live_escorts():
		if float(escort["warn"]) > 0.0 and float(escort["warn"]) < ShipBattle.CHAIN_WARN - REACT:
			list.append(_threat(escort["ship"].position, Vector2(escort["aim"]) * ShipBattle.CHAIN_SPEED, float(escort["warn"]), 3.0,
				me.radius + ShipBattle.CHAIN_LENGTH / 2.0 + 4.0, 5.0))
	if battle.ring_warning > 0.0 and battle.ring_warning < ShipBattle.RING_WARN_SECONDS - REACT:
		list.append(_threat(battle.enemy.position, Vector2.ZERO, battle.ring_warning, battle.ring_warning + 0.6, 80.0, 5.0))
	if battle is IceVanillasBattle:
		var ice := battle as IceVanillasBattle
		if ice.cuff_state == "warn" and ice.cuff_left < IceVanillasBattle.CUFF_WARN - REACT:
			list.append(_threat(ice.enemy.position, ice.cuff_aim * IceVanillasBattle.CUFF_SPEED, ice.cuff_left, 3.0, me.radius + 8.0, 9.0))
		elif ice.cuff_state == "out":
			list.append(_threat(ice.cuff_pos, ice.cuff_aim * IceVanillasBattle.CUFF_SPEED, 0.0, ice.cuff_left, me.radius + 8.0, 9.0))
		if ice.bubble_state == "up" or ice.bubble_state == "warn":
			list.append(_threat(ice.enemy.position, Vector2.ZERO, 0.8, AHEAD, IceVanillasBattle.BUBBLE_RADIUS, 3.0))
	if battle is CoyotesBattle:
		var raid := battle as CoyotesBattle
		for stick: Dictionary in raid.dynamite:
			if float(stick["fuse"]) < CoyotesBattle.FUSE - REACT:
				list.append(_threat(stick["pos"], Vector2.ZERO, float(stick["fuse"]), float(stick["fuse"]), CoyotesBattle.BLAST_RADIUS + me.radius + 6.0, CoyotesBattle.DYNAMITE_DAMAGE))
		if raid.lasso_state == "warn" and raid.lasso_left < CoyotesBattle.LASSO_WARN - REACT:
			list.append(_threat(raid.lasso_at, Vector2.ZERO, raid.lasso_left, raid.lasso_left, CoyotesBattle.LASSO_RADIUS + 6.0, 6.0))
		for arrow: Dictionary in raid.arrows:
			list.append(_threat(arrow["pos"], Vector2(arrow["dir"]) * CoyotesBattle.ARROW_SPEED, 0.0, 1.5, me.radius + 8.0, CoyotesBattle.ARROW_DAMAGE))
		if raid.aim_state == "lock" and raid.aim_left < CoyotesBattle.AIM_LOCK - 0.2:
			var arrives := raid.aim_left + Vector2(raid._named("deadeye")["ship"].position).distance_to(raid.aim_at) / CoyotesBattle.ARROW_SPEED
			list.append(_threat(raid.aim_at, Vector2.ZERO, arrives - 0.1, arrives + 0.1, me.radius + 8.0, CoyotesBattle.ARROW_DAMAGE))
	return list

func _threat(pos: Vector2, vel: Vector2, from: float, to: float, reach: float, damage: float) -> Dictionary:
	return {"pos": pos, "vel": vel, "from": from, "to": to, "reach": reach, "damage": damage}

func _seen(shot: Dictionary) -> bool:
	if not shot.has("first_seen"):
		shot["first_seen"] = _clock
	return _clock - float(shot["first_seen"]) >= REACT

func _shoot(battle: ShipBattle) -> void:
	var me := battle.player
	for ship: BattleShip in battle._enemy_ships():
		if ship == battle.enemy and battle.main_waiting():
			continue
		var velocity := ship.forward() * ship.speed
		for side in ["left", "right"]:
			if me.side_facing(ship.position) != side:
				continue
			if me.ready_to_fire(side) and _passes(me.position, me.side_direction(side) * ShipBattle.TNT_SPEED + me.forward() * me.speed + me.drift, ShipBattle.TNT_DRAG, ShipBattle.TNT_FUSE, ship.position, velocity) + _aim_error < ship.radius + 8.0:
				battle.fire(side)
				_last_shot = _clock
			# Dvornik's escorts are not worth the hook: his own ship is what it has to catch.
			if battle.player_hook and battle.hook_wait <= 0.0 and ship == battle.target() \
					and (ship == battle.enemy or battle.enemy_id != "kizaru_ship") \
					and _passes(me.position, me.side_direction(side) * ShipBattle.HOOK_SPEED + me.forward() * me.speed, 0.0, ShipBattle.HOOK_RANGE / ShipBattle.HOOK_SPEED, ship.position, velocity) + _aim_error < ship.radius:
				battle.fire_hook()

## The least distance between a shot and a ship that keeps its course.
func _passes(at: Vector2, vel: Vector2, drag: float, life: float, ship_at: Vector2, ship_vel: Vector2) -> float:
	var least := INF
	var t := 0.0
	while t < life:
		t += 0.05
		at += vel * 0.05
		vel *= 1.0 - drag * 0.05
		least = minf(least, at.distance_to(ship_at + ship_vel * t))
	return least
