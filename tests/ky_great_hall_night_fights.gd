extends Node

## The fights of Opto's night walk on the great hall floor
## (KyGreatHallNight), each played RUNS times by a bot for tuning: Opto against
## Cucha, against the far stairs door's guards and the bell's, against the dining
## hall's guards after each of the three answers to the cook (dining_pot,
## dining_door, dining_shout), and the walk along the crater's edge past the door
## guards (gallery). Prints the numbers. GH_ONLY picks one of them. Run with
## XDG_DATA_HOME set to a test directory.

const Storm := preload("res://tests/phoenix_storm_smoke.gd")
const LIMIT := 60 * 120
## Opto's way from his room door to the dining hall's door along the crater's edge (ky_hall pixels).
const GALLERY := [Vector2(366, 136), Vector2(364, 174), Vector2(366, 212), Vector2(387, 248)]
## The cook's answers, in the order the scene lists them.
const COOK_ANSWERS := {"dining_pot": 0, "dining_door": 1, "dining_shout": 2}

var runs := 25
var game: Node
var world: PhoenixWorld
var crater: PhoenixCrater
var night: KyGreatHallNight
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
	var wanted := OS.get_environment("GH_RUNS")
	if wanted.is_valid_int():
		runs = int(wanted)
	var only := OS.get_environment("GH_ONLY")
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Storm.set_story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won", "storm_floor_dorms", "storm_floor_classes", "storm_opto_out"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for move: String in ["ball_run", "ball_roll", "shield_link"]:
		GameState.learn_opto_move(move)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	night = crater.night
	await _end_scenes()
	_check(crater.opto_part() and world.controlled_actor() == world.party_opto, "Opto's part is on")
	if only == "shot":
		await _shots()
		_finish()
		return
	if only == "gallery":
		await _gallery_runs()
	for kind: String in COOK_ANSWERS:
		if only == "" or only == kind:
			await _fight_runs(kind)
	if only == "" or only == "door":
		await _fight_runs("door")
	if only == "" or only == "cucha":
		await _fight_runs("cucha")
	_finish()

# ---------- the runs ----------

func _restart() -> void:
	GameState.defeated_persistent_enemies.erase("phoenix_" + KyGreatHallNight.CUCHA_FLAG)
	crater._start_opto_part()
	# The door guards' shout plays once a session; the gallery runs set it themselves.
	night.door_warned = true
	var opto := world.party_opto
	for cooldown: String in ["ring_cooldown", "small_ring_cooldown", "shield_cooldown", "armor_cooldown", "ball_run_cooldown", "ball_roll_cooldown", "link_cooldown"]:
		opto.set(cooldown, 0.0)
	await _frames(2)
	await _end_scenes()

## GH_ONLY=shot, in a window (xvfb-run): pictures of the floor's night look in
## /tmp/check: the gallery by the far stairs door, and the dining hall in its fight.
func _shots() -> void:
	night.door_warned = true
	crater._move_opto(world._walkable(crater._room_world("ky_hall", Vector2(364, 174))))
	await _frames(20)
	await _end_scenes()
	await _frames(5)
	await _shot("great_hall_night_gallery")
	crater._move_opto(world._walkable(world.marker("kghr_dining_at")))
	await _frames(4)
	if ui.scene_playing():
		ui._end_scene((ui._scene_choices[0] as Dictionary)["action"] if ui._scene_choices.size() == 3 else Callable())
	await _frames(40)
	await _end_scenes()
	await _shot("great_hall_night_dining")

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/check/" + label + ".png")
	print("saved /tmp/check/", label, ".png")

## From Opto's room door down the gallery to the dining hall's door, along the
## crater's edge, out of the far stairs door guards' reach: do they stay at the door?
func _gallery_runs() -> void:
	var passed := 0
	var times: Array[float] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gallery")
	for run in runs:
		await _restart()
		night.door_warned = run > 0
		crater._move_opto(world.marker("kyh_opto_at"))
		await _frames(1 + rng.randi_range(0, 30))
		var frames := Engine.get_physics_frames()
		for p: Vector2 in GALLERY:
			var at := p + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			for attempt in 5:
				var reached: bool = await _walk(world._walkable(crater._room_world("ky_hall", at)), 60 * 10)
				if reached or not ui.scene_playing():
					break
				await _end_scenes()
		var ok := not night.bell_rung and world.area() == "ky_hall"
		world._on_spot("kghh_dining")
		await _frames(2)
		await _end_scenes()
		if ok and world.area() == "ky_gh_dining":
			passed += 1
		else:
			print("  gallery run %d: bell %s, in %s" % [run, night.bell_rung, world.area()])
		times.append((Engine.get_physics_frames() - frames) / 60.0)
	print("Along the crater's edge past the door guards: %d of %d into the dining hall with the guards still at the door; seconds %s" % [passed, runs, _summary(times)])

func _fight_runs(kind: String) -> void:
	var wins := 0
	var times: Array[float] = []
	var lowest: Array[float] = []
	var yawns := 0
	var drowsy_frames := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	for run in runs:
		await _restart()
		var opto := world.party_opto
		# Each run starts from a slightly different place and moment.
		var shift := Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(-12.0, 12.0))
		var pause := rng.randi_range(0, 50)
		match kind:
			"dining_pot", "dining_door", "dining_shout":
				await _frames(pause)
				crater._move_opto(world._walkable(world.marker("kghr_dining_at") + shift))
				for i in 10:
					if ui.scene_playing():
						break
					await _frames(1)
				_check(ui.scene_playing() and ui._scene_choices.size() == 3, "the guards get up and Opto has three answers for the cook")
				if ui._scene_choices.size() == 3:
					ui._end_scene((ui._scene_choices[COOK_ANSWERS[kind]] as Dictionary)["action"])
			"door":
				crater._move_opto(world._walkable(crater._room_world("ky_hall", Vector2(380, 174)) + shift))
				await _frames(1 + pause)
				var first: Enemy = night.door_guards[rng.randi_range(0, 1)]
				first.take_damage(1, opto.global_position)
			"cucha":
				crater._move_opto(world._walkable(world.marker("kghh_seniors_at") + shift))
				await _frames(2 + pause)
				opto.ball_roll(Vector2.from_angle(rng.randf_range(0.0, TAU)))
				for i in 20:
					await _frames(1)
					if ui.scene_playing():
						break
				_check(ui.scene_playing() and _texts().contains("yawning"), "a Ball Roll by the seniors' door wakes Cucha")
				await _end_scenes()
		var frames := 0
		var low := opto.health
		var lost := false
		var run_yawns := 0
		while frames < LIMIT:
			frames += 1
			await get_tree().physics_frame
			if ui.scene_playing():
				if _texts().contains("From the start"):
					lost = true
					await _end_scenes()
					break
				await _end_scenes()
				continue
			opto = world.party_opto
			var foes := _foes(kind)
			if foes.is_empty():
				break
			low = mini(low, opto.health)
			if kind == "cucha" and KyGreatHallNight.Drowsy.drowsy(opto):
				drowsy_frames += 1
			if kind == "cucha" and night.cucha_awake():
				run_yawns = maxi(run_yawns, night.cucha.yawns)
			_bot_step(opto, foes)
		_press(Vector2.ZERO)
		yawns += run_yawns
		var won := not lost and _foes(kind).is_empty() and (kind != "cucha" or world.has_flag(KyGreatHallNight.CUCHA_FLAG))
		if won:
			wins += 1
		times.append(frames / 60.0)
		lowest.append(float(low) if won else 0.0)
	var extra := ""
	if kind == "cucha":
		extra = ", %d yawns in all, Opto drowsy %.1f s a run on average" % [yawns, drowsy_frames / 60.0 / runs]
	print("Opto against %s: won %d of %d; seconds %s; Opto's lowest health in a win %s of %d%s" % [kind, wins, runs, _summary(times), _summary(lowest), OptoFighter.full_health(), extra])

func _foes(kind: String) -> Array:
	match kind:
		"dining_pot", "dining_door", "dining_shout":
			var out := KyGreatHallNight._standing(night.dining_fighters)
			if out.is_empty() and night._kitchen_left > 0.0:
				# The sergeant is not out of the kitchen yet: wait for him.
				out.append(world.party_opto)
			return out
		"door":
			var out := KyGreatHallNight._standing(night.door_guards)
			out.append_array(KyGreatHallNight._standing(night.bell_guards))
			if night.cucha_awake():
				out.append(night.cucha)
			if out.is_empty() and night.door_blocked():
				# The bell's guards are not here yet: wait for them.
				out.append(world.party_opto)
			return out
		"cucha":
			return [night.cucha] if night.cucha_awake() else []
	return []

## One frame of the bot: the Ball Roll, the rings and the boat hook at the nearest foe.
func _bot_step(opto: OptoFighter, foes: Array) -> void:
	var target: Node2D = null
	var best := INF
	for foe: Node2D in foes:
		if foe == opto:
			continue
		var d := opto.global_position.distance_to(foe.global_position)
		if d < best:
			best = d
			target = foe
	if target == null:
		_press(Vector2.ZERO)
		return
	var to := target.global_position - opto.global_position
	var distance := to.length()
	if distance < 170.0 and opto.ball_roll_ready():
		opto.ball_roll(to.normalized())
	elif distance < OptoFighter.RING_RADIUS - 6.0 and opto.ring_ready():
		opto.ring_attack()
	elif distance < OptoFighter.SMALL_RING_RADIUS - 4.0 and opto.small_ring_ready():
		opto.small_ring_attack()
	elif distance < 22.0:
		world.attack_as(opto)
	if distance > 18.0:
		_press(_toward(opto.global_position, target.global_position))
	else:
		_press(Vector2.ZERO)

# ---------- helpers ----------

func _summary(values: Array[float]) -> String:
	if values.is_empty():
		return "-"
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v in values:
		total += v
	return "min %.1f / median %.1f / max %.1f (mean %.1f)" % [sorted[0], sorted[sorted.size() / 2], sorted[sorted.size() - 1], total / values.size()]

func _end_scenes() -> void:
	for i in 10:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

## Walks Opto through the dining hall by way of `points` (its pixels).
func _walk_dining(points: Array) -> void:
	for p: Vector2 in points:
		await _walk(world._walkable(crater._room_world("ky_gh_dining", p)), 60 * 10)

func _walk(goal: Vector2, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		if ui.scene_playing():
			_press(Vector2.ZERO)
			return false
		var body := world.controlled_actor()
		if body.global_position.distance_to(goal) < 10.0:
			_press(Vector2.ZERO)
			return true
		_press(_toward(body.global_position, goal))
	_press(Vector2.ZERO)
	print("walk stopped at ", world.controlled_actor().global_position, " goal ", goal)
	return false

func _toward(from: Vector2, to: Vector2) -> Vector2:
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

func _texts() -> String:
	var parts: Array[String] = []
	for line: Dictionary in ui._scene_lines:
		parts.append("%s: %s" % [line.get("speaker", ""), line.get("text", "")])
	return "\n".join(parts)

func _press(direction: Vector2) -> void:
	for pair: Array in [["move_left", maxf(-direction.x, 0.0)], ["move_right", maxf(direction.x, 0.0)], ["move_up", maxf(-direction.y, 0.0)], ["move_down", maxf(direction.y, 0.0)]]:
		if float(pair[1]) > 0.01:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	_press(Vector2.ZERO)
	print("Great hall night fights: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
