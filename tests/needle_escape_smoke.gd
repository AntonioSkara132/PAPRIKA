extends Node

## The Needle's escape from Skrapa (scripts/ship_battle/needle_escape.gd): the Needle's nose
## cannons and sidestep, the escorts' dynamite runs, winning and losing. Then whole battles
## flown with the real controls (Input.action_press): RUNS with a pilot who points the nose
## and fires, and dodges dynamite coming at the Needle, and RUNS with one who only flies
## straight on. Prints how each ended, how long it took and the hull left.

const STEP := 1.0 / 60.0
const RUNS := 12
const LONGEST := 240.0

var checks := 0
var failures := 0
var layer: CanvasLayer

func _ready() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _new_battle() -> NeedleEscape:
	var battle := NeedleEscape.new()
	battle.lines = SkrapaWorld.ESCAPE_LINES
	layer.add_child(battle)
	return battle

func _step(battle: NeedleEscape, seconds: float) -> void:
	var t := 0.0
	while t < seconds and is_instance_valid(battle) and battle.state != "over":
		battle.step(STEP)
		t += STEP

## Puts the Needle at `at` facing `heading`, stopped, out of the current.
func _place(battle: NeedleEscape, at: Vector2, heading: float) -> void:
	battle.current_strength = 0.0
	battle.player.position = at
	battle.player.heading = heading
	battle.player.speed = 0.0

func _run() -> void:
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	layer = CanvasLayer.new()
	add_child(layer)
	var battle := _new_battle()
	await get_tree().process_frame
	check(battle.player.display_name == "Needle" and battle.player.hull == 90, "The Needle starts with a full hull")
	check(battle.player.launchers == 0 and not battle.player.ready_to_fire("left"), "The Needle has no side launchers")
	check(battle.escorts.size() == 3 and battle.live_escorts().size() == 3, "Three escorts")
	check(battle.player.texture != null and battle.escorts.all(func(e: Dictionary) -> bool: return e["ship"].texture != null), "Every ship has a sprite")
	check(not battle._enemy_ships().has(battle.enemy), "The placeholder enemy is not a ship that can be hit")
	_step(battle, 0.05)
	check(not battle.radio_line.is_empty() and battle.radio_line[0] == "Escort Leader", "The escort leader speaks first")

	# Nose cannons: two shells straight ahead, then a reload.
	for e: Dictionary in battle.escorts:
		e["ship"].position = Vector2(1500, 950)
		e["wait"] = 99.0
	_place(battle, Vector2(400, 500), 0.0)
	check(battle.fire_cannons(), "The loaded cannons fire")
	check(battle.shells.size() == 2, "One shell from each nose cannon")
	check(battle.shells.all(func(s: Dictionary) -> bool: return Vector2(s["vel"]).normalized().is_equal_approx(Vector2.RIGHT)), "The shells fly straight ahead")
	check(not battle.fire_cannons(), "The cannons can't fire while they reload")
	_step(battle, 1.5)
	check(battle.cannons_ready(), "The cannons reload")
	check(battle.shells.is_empty(), "Shells that hit nothing are gone after their reach")

	# A shell hits an escort ahead, inside the cannons' reach.
	var first: Dictionary = battle.escorts[0]
	var ship: BattleShip = first["ship"]
	ship.position = Vector2(560, 500)
	ship.heading = 0.0
	ship.speed = 0.0
	var before := ship.hull
	battle.fire_cannons()
	for i in 40:
		ship.position = Vector2(560, 500)
		battle.step(STEP)
	check(ship.hull == before - 12, "Both shells hit the escort ahead (%d -> %d)" % [before, ship.hull])
	ship.position = Vector2(1500, 950)

	# The sidestep: across the nose, without turning, then a cooldown.
	_place(battle, Vector2(400, 500), 0.0)
	check(battle.dodge(-1.0), "Q starts a dodge")
	_step(battle, 0.4)
	check(absf(battle.player.position.y - (500.0 - battle.DODGE_DISTANCE)) < 2.0 and absf(battle.player.position.x - 400.0) < 2.0,
		"The dodge moves the Needle sideways by its distance (%s)" % battle.player.position)
	check(is_zero_approx(battle.player.heading), "The dodge doesn't turn the Needle")
	check(not battle.dodge(1.0), "No second dodge while it cools down")
	_step(battle, 1.6)
	check(battle.dodge(1.0), "The dodge is ready again")
	_step(battle, 0.4)

	# An escort with the Needle dead ahead and in reach throws, breaks off, and the dynamite hurts her.
	_place(battle, Vector2(600, 500), PI / 2.0)
	ship.position = Vector2(480, 500)
	ship.heading = 0.0
	ship.speed = 0.0
	first["wait"] = 0.0
	first["break_time"] = 0.0
	var hull := battle.player.hull
	battle.step(STEP)
	check(battle.sticks.size() == int(first["definition"]["nose_launchers"]), "The escort throws dynamite from each nose launcher")
	check(float(first["break_time"]) > 0.0, "After throwing it breaks off")
	_step(battle, 1.2)
	check(battle.player.hull < hull, "The dynamite hurts the Needle (%d -> %d)" % [hull, battle.player.hull])
	# Dynamite doesn't hurt the escorts.
	var other: Dictionary = battle.escorts[1]
	other["ship"].position = Vector2(700, 300)
	var other_hull: int = other["ship"].hull
	battle.sticks.append({"pos": Vector2(700, 300), "vel": Vector2.ZERO, "fuse": 0.0, "damage": 3, "angle": 0.0, "spin": 0.0})
	battle.step(STEP)
	check(other["ship"].hull == other_hull, "The escorts' dynamite does not hurt escorts")

	# Winning: the third escort down ends it.
	for e: Dictionary in battle.escorts:
		battle._damage(e["ship"], 999)
	check(battle.state == "won", "All three escorts down wins")
	check(battle.end_banner() == "THE ESCORTS ARE ADRIFT", "The winning banner")
	battle.queue_free()

	# Losing.
	battle = _new_battle()
	await get_tree().process_frame
	battle._damage(battle.player, 999)
	battle.step(STEP)
	check(battle.state == "lost", "The Needle at 0 hull loses")
	check(battle.end_banner() == "THE NEEDLE CAN'T TAKE MORE", "The losing banner")
	battle.queue_free()
	await get_tree().process_frame

	_fly("pilot", true)
	_fly("straight on", false)
	_release()

	print("Needle escape: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

## Flies RUNS whole battles and prints how they went.
func _fly(label: String, piloted: bool) -> void:
	var won := 0
	var times: Array = []
	var hulls: Array = []
	for run in RUNS:
		var battle := _new_battle()
		battle.rng.seed = 1000 + run
		var t := 0.0
		while t < LONGEST and not battle.is_over():
			if piloted:
				_pilot(battle)
			else:
				_release()
				Input.action_press("move_up")
			battle.step(STEP)
			t += STEP
		_release()
		if battle.state == "won":
			won += 1
		times.append(snappedf(t, 0.1))
		hulls.append(battle.player.hull)
		print("  %s run %d: %s after %.1f s, Needle hull %d, escorts left %d" % [label, run, battle.state, t, battle.player.hull, battle.live_escorts().size()])
		battle.free()
	print("Needle escape, %s: won %d of %d" % [label, won, RUNS])
	if piloted:
		check(won > 0, "A pilot who aims and dodges can win")
	else:
		check(won < RUNS, "Flying straight on doesn't win every time")

## Points the nose at where the nearest escort will be, fires when it is lined up, and dodges
## dynamite that is about to reach the Needle.
func _pilot(battle: NeedleEscape) -> void:
	_release()
	var me := battle.player
	var aim_at := battle.target()
	var to := aim_at.position - me.position
	var travel := to.length() / battle.SHELL_SPEED
	var lead := aim_at.position + aim_at.forward() * aim_at.speed * travel
	var turn := angle_difference(me.heading, (lead - me.position).angle())
	if turn < -0.05:
		Input.action_press("move_left", clampf(-turn * 3.0, 0.0, 1.0))
	elif turn > 0.05:
		Input.action_press("move_right", clampf(turn * 3.0, 0.0, 1.0))
	Input.action_press("move_up" if to.length() > 110.0 else "move_down")
	if absf(turn) < 0.1 and to.length() < battle.cannon_range():
		battle.fire_cannons()
	for stick: Dictionary in battle.sticks:
		var rel: Vector2 = Vector2(stick["pos"]) - me.position
		if rel.length() < 70.0 and Vector2(stick["vel"]).dot(-rel) > 0.0:
			var across := me.forward().orthogonal().dot(rel)
			battle.dodge(-1.0 if across > 0.0 else 1.0)
			break

func _release() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
