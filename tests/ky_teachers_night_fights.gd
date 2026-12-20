extends Node

## The fights of the teachers' floor at night (KyTeachersNight), each played RUNS
## times by a bot for tuning: Donat alone against Ie, Kapa, Sukman and the squad at the
## far stairs, and in the MC's round, the MC alone against the drill instructor,
## Ječerma in the library, and the map room (its two guards, then Opanak's ambush).
## Prints the numbers. TEACHERS_RUNS sets the number of runs, TEACHERS_ONLY one
## fight (far, instructor, jecerma, opanak). Run with XDG_DATA_HOME set to a test
## directory.
##
## A run counts as won when the bot wins it without the body it plays being
## beaten once (no restart for Donat, no defeat for the MC).
##
## fight() is the bot, used by phoenix_crater_smoke too: it plays whichever body
## the player is in with the move keys and that body's own attack, against the
## nearest of the foes `foes` returns, until there are none.

const LIMIT := 60 * 180

var runs := 25
var game: Node
var world: PhoenixWorld
var crater: PhoenixCrater
var floor_night: KyTeachersNight
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	var wanted := OS.get_environment("TEACHERS_RUNS")
	if wanted.is_valid_int():
		runs = int(wanted)
	var only := OS.get_environment("TEACHERS_ONLY")
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	_story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won", "storm_split", "storm_floor_dorms", KyDormsNight.OLGRA_DONE, KyTeachersNight.ARRIVE_FLAG]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	floor_night = crater.teachers_night
	await _end_scenes()
	_check(floor_night.running() and world.has_flag(KyTeachersNight.ARRIVE_FLAG), "the teachers' floor night is on")
	if only == "" or only == "far":
		await _far_runs()
	for flag: String in [KyTeachersNight.FAR_FLAG, KyTeachersNight.VALACH_FLAG, KyTeachersNight.GUIDE_FLAG]:
		_set_flag(flag, true)
	if only == "" or only == "instructor":
		await _instructor_runs()
	if only == "" or only == "jecerma":
		await _jecerma_runs()
	if only == "" or only == "opanak":
		await _opanak_runs()
	_finish()

# ---------- the runs ----------

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")

## The story up to the storm, as phoenix_storm_smoke.set_story_flags sets it.
## Kept here so this runner does not need that test to compile while others edit it.
static func _story_flags() -> void:
	Confrontation.set_story_flags()
	for flag: String in [OptoFighter.TRAINED_FLAG, GameState.PHOENIX_TRAINING_REWARD_FLAG]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["skrapa_arrived", "skrapa_flown"]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["jailed", "cell_open", "shack_inside", "donat_at_shack", "mc_out"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2(1620, 1530))

func _set_flag(flag: String, on: bool) -> void:
	var key := "phoenix_" + flag
	GameState.defeated_persistent_enemies.erase(key)
	if on:
		GameState.defeated_persistent_enemies.append(key)

## Everyone back on their feet and at full health.
func _heal() -> void:
	GameState.restore_health()
	for companion: RaidSoldier in [world.party_donat, world.party_olgra]:
		if companion.down:
			companion.revive(companion.max_health)
		companion.health = companion.max_health

func _report(label: String, results: Array) -> void:
	var won := results.filter(func(r: Dictionary) -> bool: return r["won"]).size()
	var seconds: Array[float] = []
	var lowest: Array[float] = []
	var extra := {}
	for r: Dictionary in results:
		seconds.append(r["seconds"])
		lowest.append(r["lowest"])
		for key: String in r.get("extra", {}):
			extra[key] = float(extra.get(key, 0.0)) + float(r["extra"][key])
	var per_run: Array[String] = []
	for key: String in extra:
		per_run.append("%s %.2f" % [key, float(extra[key]) / maxf(1.0, results.size())])
	print("%s: won %d of %d; seconds %s; lowest health of the body played %s; per run: %s" % [label, won, results.size(), _summary(seconds), _summary(lowest), ", ".join(per_run)])
	_check(won * 10 >= results.size() * 7, "%s: the bot wins at least 70%% of the runs" % label)

## Donat alone against Ie, Kapa and the squad; a beaten Donat starts the fight again.
func _far_runs() -> void:
	var results: Array = []
	for run in runs:
		for flag: String in [KyTeachersNight.FAR_FLAG, KyTeachersNight.VALACH_FLAG, KyTeachersNight.GUIDE_FLAG, "storm_opto_out"]:
			_set_flag(flag, false)
		_heal()
		floor_night.resume()
		await _frames(2)
		var started := crater.fight_floor == "ky_classes" and world.controlled_actor() == world.party_donat
		var restarts_before := floor_night.far_restarts
		# Who still stood when Donat went down, for the first loss of the run.
		var seen := {"left": "", "restarts": restarts_before}
		var r := await fight(get_tree(), world, ui, func() -> Array:
			var list: Array = KyTeachersNight._standing(floor_night.far_hackers) + KyTeachersNight._standing(floor_night.squad)
			if floor_night.far_restarts == int(seen["restarts"]):
				seen["last"] = ", ".join(list.map(func(f: Node) -> String: return "%s %d" % [f.get("enemy_id"), f.get("health")]))
			elif String(seen["left"]).is_empty():
				seen["left"] = seen.get("last", "")
			return list, LIMIT,
			func() -> bool: return world.has_flag(KyTeachersNight.FAR_FLAG))
		if not String(seen["left"]).is_empty():
			print("  far stairs run %d: Donat went down with %s standing" % [run, seen["left"]])
		var restarts := floor_night.far_restarts - restarts_before
		r["won"] = started and world.has_flag(KyTeachersNight.FAR_FLAG) and restarts == 0
		r["extra"]["restarts"] = restarts
		results.append(r)
		await _end_scenes()
	_report("Donat alone at the far stairs: Ie, Kapa, Sukman and the squad (%d)" % KyTeachersNight.SQUAD.size(), results)

func _instructor_runs() -> void:
	var results: Array = []
	for run in runs:
		_set_flag(KyTeachersNight.INSTRUCTOR_FLAG, false)
		floor_night._free_instructor()
		floor_night._sync_instructor()
		floor_night.resume()
		_heal()
		await _frames(2)
		crater.move_solo(world.marker("kclr_instructors_at"))
		await _frames(2)
		var r := await fight(get_tree(), world, ui, func() -> Array: return [floor_night.instructor] if is_instance_valid(floor_night.instructor) and floor_night.instructor.health > 0 else [], LIMIT)
		r["won"] = r["won"] and world.has_flag(KyTeachersNight.INSTRUCTOR_FLAG) and r["extra"]["MC downs"] == 0
		results.append(r)
		await _end_scenes()
	_report("Drill instructor (the MC alone)", results)

func _jecerma_runs() -> void:
	var results: Array = []
	for run in runs:
		for flag: String in [KyTeachersNight.PASSWORD_FLAG, KyTeachersNight.LIBRARY_FLAG]:
			_set_flag(flag, true)
		_set_flag(KyTeachersNight.JECERMA_FLAG, false)
		_heal()
		floor_night.resume()
		await _frames(2)
		var seen := {"blots": 0}
		var r := await fight(get_tree(), world, ui, func() -> Array:
			if not floor_night.jecerma_fight():
				return []
			seen["blots"] = floor_night.jecerma.blots
			return [floor_night.jecerma], LIMIT)
		r["won"] = r["won"] and world.has_flag(KyTeachersNight.JECERMA_FLAG) and r["extra"]["MC downs"] == 0
		r["extra"]["blots"] = seen["blots"]
		results.append(r)
		await _end_scenes()
	_report("Ječerma (the MC alone)", results)

## The MC alone in the map room: its two guards first, then the map, and Opanak
## out of the wall behind him. Health is not restored between.
func _opanak_runs() -> void:
	var results: Array = []
	var ambush: Array[float] = []
	for flag: String in [KyTeachersNight.PASSWORD_FLAG, KyTeachersNight.LIBRARY_FLAG, KyTeachersNight.JECERMA_FLAG]:
		_set_flag(flag, true)
	floor_night.resume()
	await _frames(2)
	for run in runs:
		_set_flag(KyTeachersNight.OPANAK_FLAG, false)
		for i in 2:
			_set_flag("kyguard_classes_maps_%d" % i, false)
		floor_night._free_opanak()
		floor_night._sync_opanak()
		crater._clear_posts()
		crater._sync_posts()
		_heal()
		crater.move_solo(world.marker("kcld_class2_maps_at"))
		world._on_spot("kcld_class2_maps")
		await _frames(2)
		# Asleep ones too: the bot walks up to them and they wake (PhoenixCrater._step_posts).
		var guards := func() -> Array:
			var out: Array = []
			for guard in crater.post_guards.get("classes_maps", []):
				if is_instance_valid(guard) and guard.health > 0:
					out.append(guard)
			return out
		var first := await fight(get_tree(), world, ui, guards, LIMIT)
		first["extra"]["guards"] = crater.post_guards.get("classes_maps", []).size()
		crater.move_solo(world._walkable(world.marker("kcl_maps")))
		await _frames(1)
		var before := GameState.health
		world._on_spot("kcl_maps")
		await _frames(1)
		await _end_scenes()
		await _frames(1)
		ambush.append(before - GameState.health)
		var seen := {"steps": 0}
		var r := await fight(get_tree(), world, ui, func() -> Array:
			if not floor_night.opanak_fight():
				return []
			seen["steps"] = floor_night.opanak.steps
			return [floor_night.opanak], LIMIT)
		var downs: int = first["extra"]["MC downs"] + r["extra"]["MC downs"]
		r["won"] = first["won"] and r["won"] and world.has_flag(KyTeachersNight.OPANAK_FLAG) and downs == 0
		r["lowest"] = minf(r["lowest"], first["lowest"])
		r["seconds"] = r["seconds"] + first["seconds"]
		r["extra"]["MC downs"] = downs
		r["extra"]["wall steps"] = seen["steps"]
		r["extra"]["guards seconds"] = first["seconds"]
		r["extra"]["guards"] = first["extra"]["guards"]
		results.append(r)
	_report("The map room, the MC alone: its sergeant and guard, then Opanak's ambush", results)
	print("  the stab in the back at the map took %s health" % _summary(ambush))

# ---------- the bot ----------

## Plays the fight against `foes` (a Callable returning the foes still standing)
## until it returns none, `done` returns true, or `limit` frames. A scene in the
## middle (a restart) is ended and the fight goes on. Returns won, seconds,
## lowest (the lowest health of the body the player is in) and extra, which
## counts the MC's defeats (GameState.player_defeated).
static func fight(tree: SceneTree, world: PhoenixWorld, ui: GameUI, foes: Callable, limit: int, done: Callable = Callable()) -> Dictionary:
	var frames := 0
	var lowest := 1.0
	var downs := {"MC": 0}
	var on_down := func() -> void: downs["MC"] += 1
	GameState.player_defeated.connect(on_down)
	var won := false
	var read := {"hold": 0.0, "seen": false}
	while frames < limit:
		frames += 1
		await tree.physics_frame
		read["hold"] = maxf(0.0, float(read["hold"]) - 1.0 / 60.0)
		if done.is_valid() and done.call():
			won = true
			break
		if ui.scene_playing():
			press(Vector2.ZERO)
			ui._end_scene(Callable())
			continue
		var list: Array = foes.call()
		if list.is_empty():
			won = true
			break
		var body := world.controlled_actor()
		var share := float(GameState.health) / float(GameState.max_health) if body == world.player else float((body as RaidSoldier).health) / float((body as RaidSoldier).max_health)
		lowest = minf(lowest, share)
		var target: Node2D = null
		for foe: Node2D in list:
			if foe.visible and world.area(foe.global_position) == world.area(body.global_position) and (target == null or body.global_position.distance_to(foe.global_position) < body.global_position.distance_to(target.global_position)):
				target = foe
		if target == null:
			press(Vector2.ZERO)
			continue
		var reach := 20.0 if body == world.player else 26.0
		var distance := body.global_position.distance_to(target.global_position)
		if body is DonatFighter and _donat_powers(body as DonatFighter, target, distance, read):
			continue
		if distance > reach:
			press(toward(world, body.global_position, target.global_position))
		else:
			press(Vector2.ZERO)
			if body == world.player:
				(body as Player)._attack(target)
			else:
				body.set("facing", (target.global_position - body.global_position).normalized())
				world.party.attack_as(body)
	press(Vector2.ZERO)
	GameState.player_defeated.disconnect(on_down)
	if int(downs["MC"]) > 0:
		lowest = 0.0
	return {"won": won, "seconds": frames / 60.0, "lowest": lowest, "extra": {"MC downs": int(downs["MC"])}}

## The bot in Donat's body uses his three powers as a player would, and no better
## than his own AI (DonatFighter): it sees a hit coming as he does
## (seconds_to_next_hit), and reads only AI_READ_CHANCE of them, one roll per
## attack; a combo when an evade's cost stays in the meter; a dash at a foe
## farther than AI_DASH_DISTANCE on a clear line. True when it used one this frame.
static func _donat_powers(donat: DonatFighter, target: Node2D, distance: float, read: Dictionary) -> bool:
	var evade := float(GameData.GLITCH["evade_cost"])
	if not donat.glitching() and donat.glitch_meter >= evade and donat.seconds_to_next_hit() <= DonatFighter.AI_EVADE_LEAD:
		if float(read["hold"]) <= 0.0:
			read["seen"] = randf() < DonatFighter.AI_READ_CHANCE
			read["hold"] = DonatFighter.AI_READ_HOLD
		if read["seen"]:
			# Away from the hit, through whoever stands there.
			press((donat.global_position - target.global_position).normalized())
			return donat.glitch_evade()
	if donat.glitching():
		return false
	var spare := donat.glitch_meter - evade
	if distance <= 26.0 and spare >= float(GameData.GLITCH["combo_cost"]):
		press(Vector2.ZERO)
		donat.facing = (target.global_position - donat.global_position).normalized()
		return donat.glitch_combo()
	if distance > DonatFighter.AI_DASH_DISTANCE and distance <= DonatFighter.AI_DASH_SIGHT and spare >= float(GameData.GLITCH["dash_cost"]) and donat._clear_line(target.global_position):
		press(Vector2.ZERO)
		donat.facing = (target.global_position - donat.global_position).normalized()
		return donat._dash_toward(target.global_position - donat.global_position, distance - 26.0 * 0.7)
	return false

static func press(direction: Vector2) -> void:
	for pair: Array in [["move_left", maxf(-direction.x, 0.0)], ["move_right", maxf(direction.x, 0.0)], ["move_up", maxf(-direction.y, 0.0)], ["move_down", maxf(direction.y, 0.0)]]:
		if float(pair[1]) > 0.01:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])

## The direction to the next cell of the walk path (as phoenix_crater_smoke._toward).
static func toward(world: PhoenixWorld, from: Vector2, to: Vector2) -> Vector2:
	var step := to - from
	for point in world.tiled_loader.get_walk_path(from, to):
		if point.distance_to(from) > 10.0:
			var aim := point + Vector2(0, 3)
			for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if not world.tiled_loader.is_walkable_position(point + side * 8.0):
					aim -= side * 2.0
			step = aim - from
			break
	return step.normalized()

# ---------- helpers ----------

func _summary(values: Array) -> String:
	if values.is_empty():
		return "-"
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v in sorted:
		total += float(v)
	return "min %.2f, median %.2f, mean %.2f, max %.2f" % [float(sorted[0]), float(sorted[sorted.size() / 2]), total / sorted.size(), float(sorted[-1])]

func _end_scenes() -> void:
	for i in 8:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Teachers' floor fights: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
