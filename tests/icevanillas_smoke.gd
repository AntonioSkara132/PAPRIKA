extends Node

## The IceVanillas' attack on the flight from Phoenix to Kalafat
## (scripts/ship_battle/icevanillas_battle.gd, scripts/world/lasta_flight_world.gd).
##
## First the three powers, each with its warning: the Bailiff's cuff (a gold
## line, then the cuff; it holds the Lasta in place, and stepping off the line
## makes it miss), Two-Tone's split (glitch squares, then two copies, one hit
## each, and only the real ship leaves a trail), and the Sleeper's bubble (a
## growing ring, then the Lasta is slow inside it, and the yawn drops it).
## Then RUNS whole battles flown with the real controls by a simple pilot,
## each printed as a RUN line. Then the story (LastaFlightWorld): boarding the
## Lasta in Phoenix after the war news puts the party in her control room;
## talking to Veki plays the IceVanillas' radio and opens the battle. A loss
## closes onto the control room with Olgra's line, and Veki starts the battle
## again; a win closes onto it with the Bailiff's last line on the radio, and
## the Lasta flies on to Kalafat, where the win is saved. Phoenix is never the
## world after boarding. A save made aboard, before or during the battle,
## opens in the control room; a save from before the flight loads in Phoenix,
## and a save already on Kalafat gets no battle.
##
## The Lasta is as the player has her by then: Veki's refit from Phoenix and
## the Snow Turtles' hook. Run headless with --fixed-fps 60 and XDG_DATA_HOME
## set to a test directory. `-- --runs=N` sets how many battles to fly.

const Story := preload("res://tests/kalafat_story_smoke.gd")
const STEP := 1.0 / 60.0
const LONGEST := 300.0

var runs := 5
var volleys := 0
var checks := 0
var failures := 0
var layer: CanvasLayer

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			runs = int(arg.trim_prefix("--runs="))
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	_lasta_as_in_the_story()
	layer = CanvasLayer.new()
	add_child(layer)
	await _powers()
	_fly_runs()
	layer.queue_free()
	await _story()
	_finish()

## Veki's refit and the Turtles' hook, which every player has by Phoenix's war news.
static func _lasta_as_in_the_story() -> void:
	for flag: String in [BattleShip.REFIT_FLAG, ShipBattle.HOOK_FLAG]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)

func _new_battle() -> IceVanillasBattle:
	var battle := IceVanillasBattle.new()
	layer.add_child(battle)
	return battle

func _step(battle: IceVanillasBattle, seconds: float) -> void:
	var t := 0.0
	while t < seconds and is_instance_valid(battle) and battle.state != "over":
		battle.step(STEP)
		t += STEP

## Stops every timer so each power can be tried on its own.
func _quiet(battle: IceVanillasBattle) -> void:
	battle.current_strength = 0.0
	battle.cuff_wait = 999.0
	battle.split_wait = 999.0
	battle.bubble_state = "off"
	battle.bubble_left = 999.0
	battle.bolt_wait = 999.0
	battle.enemy_definition = battle.enemy_definition.duplicate()
	battle.enemy_definition.erase("bolt_damage")

## Puts both ships still: the Lasta at `at` heading `heading`, the enemy at `enemy_at` facing her.
func _place(battle: IceVanillasBattle, at: Vector2, heading: float, enemy_at: Vector2) -> void:
	battle.player.position = at
	battle.player.heading = heading
	battle.player.speed = 0.0
	battle.enemy.position = enemy_at
	battle.enemy.heading = (at - enemy_at).angle()
	battle.enemy.speed = 0.0
	battle.enemy.max_speed = 0.0

func _powers() -> void:
	var battle := _new_battle()
	await get_tree().process_frame
	_check(battle.enemy.display_name == "IceVanillas" and battle.enemy.texture != null and battle.enemy.texture.get_width() == 58, "the IceVanillas' ship has its 58 px sprite")
	_check(battle.player.max_hull == 135 and battle.player.tnt_damage == 13 and battle.player_hook, "the Lasta has Veki's refit and the Turtles' hook")
	_check(battle.crew == IceVanillasBattle.CREW and battle.lines.has("cuff_warn"), "the crew and the radio lines are the story's")

	# The cuff: a gold line first, then the cuff along it; standing on it, the Lasta is caught and held.
	_quiet(battle)
	_place(battle, Vector2(600, 500), 0.0, Vector2(600, 360))
	battle.cuff_wait = 0.0
	_step(battle, STEP * 2)
	_check(battle.cuff_state == "warn" and battle.cuff_aim.is_equal_approx(Vector2.DOWN), "the cuff shows a gold line towards the Lasta first")
	_step(battle, IceVanillasBattle.CUFF_WARN)
	_check(battle.cuff_state == "out", "then the cuff flies")
	_step(battle, 1.2)
	_check(battle.cuff_state == "held" and int(battle.stats["cuffs_caught"]) == 1, "the cuff catches a Lasta that stays on the line")
	var held_at := battle.player.position
	Input.action_press("move_up")
	_step(battle, 1.0)
	_check(battle.player.position.distance_to(held_at) < 0.5, "held, the Lasta can't move")
	_step(battle, IceVanillasBattle.CUFF_HOLD)
	_check(battle.cuff_state != "held", "after the hold she is free")
	_step(battle, 1.5)
	Input.action_release("move_up")
	_check(battle.player.position.distance_to(held_at) > 20.0, "and flies on")

	# Stepping off the line makes the cuff miss.
	_place(battle, Vector2(600, 500), 0.0, Vector2(600, 360))
	battle.cuff_state = ""
	battle.cuff_wait = 0.0
	_step(battle, STEP * 2)
	battle.player.position += Vector2(60, 0)
	_step(battle, IceVanillasBattle.CUFF_WARN + 2.0)
	_check(int(battle.stats["cuffs_thrown"]) == 2 and int(battle.stats["cuffs_caught"]) == 1, "off the gold line, the cuff misses")
	battle.cuff_state = ""
	battle.cuff_wait = 999.0

	# The split: glitch squares first, then two copies, and the real ship swaps with one.
	_place(battle, Vector2(600, 500), 0.0, Vector2(600, 330))
	var real_before := battle.enemy.position
	battle.split_wait = 0.0
	_step(battle, STEP * 2)
	_check(battle.split_warning > 0.0 and battle.copies.is_empty(), "glitch squares show before the split")
	_step(battle, IceVanillasBattle.SPLIT_WARN)
	_check(battle.copies.size() == 2, "two copies come out of the glitch")
	var copy_near := battle.copies.any(func(copy: Dictionary) -> bool: return copy["ship"].position.distance_to(real_before) < 20.0)
	_check(copy_near and battle.enemy.position.distance_to(real_before) > 40.0, "the real ship swaps places with one copy")
	_step(battle, 0.5)
	var near_real := battle.trail.filter(func(puff: Dictionary) -> bool: return Vector2(puff["pos"]).distance_to(battle.enemy.position) < 40.0).size()
	var near_copies := 0
	for copy: Dictionary in battle.copies:
		near_copies += battle.trail.filter(func(puff: Dictionary) -> bool: return Vector2(puff["pos"]).distance_to(copy["ship"].position) < 25.0).size()
	_check(near_real > 0 and near_copies == 0, "only the real ship leaves an exhaust trail")
	var hull_before := battle.enemy.hull
	battle._damage(battle.copies[0]["ship"], 1)
	_check(battle.copies.size() == 1 and battle.enemy.hull == hull_before and int(battle.stats["copies_broken"]) == 1, "a copy breaks in one hit and the real ship takes nothing")
	_step(battle, IceVanillasBattle.COPY_SECONDS)
	_check(battle.copies.is_empty(), "the last copy is gone after its time")
	battle.split_wait = 999.0

	# The bubble: a growing ring first, then the Lasta is slow inside it; the yawn drops it.
	_place(battle, Vector2(600, 440), 0.0, Vector2(600, 380))
	battle.bubble_state = "off"
	battle.bubble_left = 0.0
	_step(battle, STEP * 2)
	_check(battle.bubble_state == "warn" and not battle.in_bubble(battle.player.position), "a dashed ring grows before the bubble forms")
	_step(battle, IceVanillasBattle.BUBBLE_WARN)
	_check(battle.bubble_state == "up" and battle.in_bubble(battle.player.position), "then the Lasta is inside the bubble")
	battle.player.reload["left"] = battle.player.reload_seconds
	var from := battle.player.position
	Input.action_press("move_up")
	_step(battle, 1.0)
	var slow_move := battle.player.position.distance_to(from)
	var slow_reload := battle.player.reload_seconds - float(battle.player.reload["left"])
	battle.bubble_state = "yawn"
	battle.bubble_left = 999.0
	battle.player.position = from
	battle.player.speed = 0.0
	battle.player.reload["left"] = battle.player.reload_seconds
	_step(battle, 1.0)
	Input.action_release("move_up")
	var free_move := battle.player.position.distance_to(from)
	var free_reload := battle.player.reload_seconds - float(battle.player.reload["left"])
	_check(slow_move < free_move * 0.6 and slow_reload < free_reload * 0.6, "inside the bubble she moves and reloads slowly (%.1f against %.1f px, %.2f against %.2f s)" % [slow_move, free_move, slow_reload, free_reload])
	_check(not battle.in_bubble(battle.player.position), "while he yawns the bubble is down")

	# Winning.
	battle.split_wait = 0.0
	_step(battle, IceVanillasBattle.SPLIT_WARN + 0.2)
	battle._damage(battle.enemy, 9999)
	_check(battle.state == "won" and battle.copies.is_empty() and battle.enemy_disabled, "at 0 hull the engine dies, the copies vanish and the battle is won")
	_check(battle.end_banner() == "THEIR ENGINE IS DEAD", "the winning banner")
	battle.free()
	var lost := _new_battle()
	await get_tree().process_frame
	lost._damage(lost.player, 9999)
	lost.step(STEP)
	_check(lost.state == "lost", "the Lasta at 0 hull loses")
	lost.free()

# ---------- whole battles ----------

func _fly_runs() -> void:
	var won := 0
	for run in runs:
		var battle := _new_battle()
		battle.rng.seed = 2000 + run
		var t := 0.0
		volleys = 0
		var lost_to := {"cuff": 0, "copies": 0, "ship": 0}
		while t < LONGEST and not battle.is_over():
			_pilot(battle)
			var hull_before := battle.player.hull
			var caught_before := int(battle.stats["cuffs_caught"])
			var copy_hits_before := int(battle.stats["copy_bolt_hits"])
			battle.step(STEP)
			var lost := hull_before - battle.player.hull
			if int(battle.stats["cuffs_caught"]) > caught_before:
				lost_to["cuff"] += IceVanillasBattle.CUFF_DAMAGE
				lost -= IceVanillasBattle.CUFF_DAMAGE
			if int(battle.stats["copy_bolt_hits"]) > copy_hits_before:
				var by_copies := (int(battle.stats["copy_bolt_hits"]) - copy_hits_before) * IceVanillasBattle.COPY_BOLT_DAMAGE
				lost_to["copies"] += by_copies
				lost -= by_copies
			lost_to["ship"] += maxi(0, lost)
			t += STEP
		_release()
		if battle.state == "won":
			won += 1
		var s := battle.stats
		print("RUN %d: %s after %.1f s, Lasta hull %d/%d, enemy hull %d/%d, cuffs %d/%d caught, splits %d, copies broken %d, copy bolt hits %d, in bubble %.1f s (%d times); %d volleys; hull lost to the cuff %d, the copies %d, the ship %d" % [
			run, battle.state, t, battle.player.hull, battle.player.max_hull, battle.enemy.hull, battle.enemy.max_hull,
			s["cuffs_caught"], s["cuffs_thrown"], s["splits"], s["copies_broken"], s["copy_bolt_hits"], s["bubble_seconds"], s["bubble_entries"], volleys, lost_to["cuff"], lost_to["copies"], lost_to["ship"]])
		battle.free()
	# The balance is set by playing (GameData "icevanilla_ship"), so the runs
	# are reported, not checked.
	print("IceVanillas: the pilot won %d of %d" % [won, runs])

## Steers so the nearest ship (real or copy) is off a side 115-135 px out,
## fires that side when it is in reach, steps off the cuff's gold line, keeps
## out of the bubble while it is up, and fires the hook when it lines up.
func _pilot(battle: IceVanillasBattle) -> void:
	_release()
	var me := battle.player
	var aim_at: BattleShip = battle.enemy
	for copy: Dictionary in battle.copies:
		if me.position.distance_to(copy["ship"].position) < me.position.distance_to(aim_at.position):
			aim_at = copy["ship"]
	var to := aim_at.position - me.position
	var distance := to.length()
	# Broadside on: the heading a quarter turn from the target, on whichever side is nearer now.
	var left_way := to.angle() + PI / 2.0
	var right_way := to.angle() - PI / 2.0
	var desired := left_way if absf(angle_difference(me.heading, left_way)) < absf(angle_difference(me.heading, right_way)) else right_way
	var inward := signf(angle_difference(desired, to.angle()))
	if distance > 135.0:
		desired += inward * 0.5
	elif distance < 115.0:
		desired -= inward * 0.5
	if battle.bubble_state in ["up", "warn"] and me.position.distance_to(battle.enemy.position) < IceVanillasBattle.BUBBLE_RADIUS + 15.0:
		desired = (me.position - battle.enemy.position).angle()
	if battle.cuff_state == "warn":
		var across := battle.cuff_aim.orthogonal()
		desired = across.angle() if absf(angle_difference(me.heading, across.angle())) < PI / 2.0 else (-across).angle()
		me.activate_turbo()
	var turn := angle_difference(me.heading, desired)
	if turn < -0.05:
		Input.action_press("move_left", clampf(-turn * 3.0, 0.0, 1.0))
	elif turn > 0.05:
		Input.action_press("move_right", clampf(turn * 3.0, 0.0, 1.0))
	Input.action_press("move_up")
	var side := me.side_facing(aim_at.position)
	if side != "" and distance < 150.0:
		if battle.fire(side):
			volleys += 1
		if aim_at == battle.enemy:
			battle.fire_hook()

func _release() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)

# ---------- the story ----------

var game: Node
var ui: GameUI

func _story() -> void:
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Story.set_war_news_flags()
	_lasta_as_in_the_story()
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	await _end_scenes()
	var phoenix := game.world as PhoenixWorld
	_check(phoenix != null and phoenix.council.icevanillas_ahead(), "in Phoenix after the war news the IceVanillas are still ahead")
	if phoenix == null:
		return
	# A save already on Kalafat never gets the battle.
	GameState.defeated_persistent_enemies.append(PhoenixCouncil.KALAFAT_ARRIVED)
	_check(not phoenix.council.icevanillas_ahead(), "a save that has landed on Kalafat has no battle on the way")
	GameState.defeated_persistent_enemies.erase(PhoenixCouncil.KALAFAT_ARRIVED)
	phoenix.move_player(phoenix._walkable(phoenix.marker("lasta_door")))
	phoenix.capture_player_position()
	var door := GameState.player_position
	GameState.save_game(false)
	var before_flight := FileAccess.get_file_as_string(GameState.SAVE_PATH)

	# Boarding puts the party in the Lasta's control room, still on Phoenix.
	await _board(phoenix)
	var flight := game.world as LastaFlightWorld
	_check(flight != null and GameState.current_planet == "phoenix" and GameState.current_area == "exterior", "boarding puts the party aboard the Lasta (LastaFlightWorld), still on Phoenix")
	if flight == null:
		return
	var room := Rect2(flight.marker("flight_rect_origin"), flight.marker("flight_rect_end") - flight.marker("flight_rect_origin"))
	_check(room.has_point(flight.player.global_position) and flight.step == "aboard" and not flight.ship_battle_open(), "in her control room, with no battle yet")
	_check(flight.crew.size() == 5 and ["veki", "donat", "opto", "olgra", "malko"].all(func(id: String) -> bool: return flight.crew.has(id) and room.has_point(flight.crew[id].global_position)), "Veki, Donat, Opto, Olgra and Malko are aboard")
	_check(flight.location_title().begins_with("LASTA · CONTROL ROOM"), "the location reads the Lasta's control room")
	flight.talk_to("olgra")
	_check(ui.scene_playing() and _said()[0][0] == "Olgra" and not flight.ship_battle_open(), "Olgra and the others talk without starting anything")
	ui._end_scene(Callable())
	# A save aboard keeps the party's place at the Lasta's door in Phoenix.
	flight.capture_player_position()
	GameState.save_game(false)
	var aboard := FileAccess.get_file_as_string(GameState.SAVE_PATH)
	_check(GameState.player_position.distance_to(door) < 8.0 and _saved_planet() == "phoenix" and _saved("phoenix_kalafat_flight"), "a save aboard is a Phoenix save with the flight flag and the door position")

	# The save from before the flight loads in Phoenix; the save aboard loads aboard.
	_write_save(before_flight)
	_check(game._load_saved_game(), "loading the save from before the flight")
	await _frames(4)
	await _end_scenes()
	phoenix = game.world as PhoenixWorld
	_check(phoenix != null and phoenix.council.icevanillas_ahead() and not phoenix.council.in_flight(), "it opens in Phoenix, before the flight")
	_write_save(aboard)
	_check(game._load_saved_game(), "loading the save made aboard, from Phoenix")
	var phoenix_seen := false
	for i in 6:
		await _frames(1)
		phoenix_seen = phoenix_seen or (game.world is PhoenixWorld and i > 0)
	flight = game.world as LastaFlightWorld
	_check(flight != null and not phoenix_seen and room.has_point(flight.player.global_position) and flight.step == "aboard", "it opens in the Lasta's control room")
	if flight == null:
		return

	# Veki sets off: the IceVanillas' radio, then the battle.
	flight.talk_to("veki")
	_check(ui.scene_playing() and _said().slice(1) == PhoenixCouncil.ICEVANILLAS_RADIO and _said()[0][0] == "Veki", "Veki sets off and the IceVanillas' radio lines play")
	ui._end_scene(Callable())
	await _frames(2)
	var battle := flight.ship_battle as IceVanillasBattle
	_check(battle != null and battle.enemy_id == "icevanilla_ship" and battle.enemy.max_hull == 175, "then the IceVanillas' battle opens (hull 175)")
	if battle == null:
		return
	# A save during the battle opens aboard again, before the battle.
	battle._damage(battle.player, 40)
	flight.capture_player_position()
	GameState.save_game(false)
	_check(game._load_saved_game(), "loading a save made during the battle")
	await _frames(3)
	flight = game.world as LastaFlightWorld
	_check(flight != null and not flight.ship_battle_open() and flight.step == "aboard" and room.has_point(flight.player.global_position), "it opens aboard the Lasta, the battle closed, not in Phoenix")
	if flight == null:
		return
	flight.talk_to("veki")
	ui._end_scene(Callable())
	await _frames(2)
	battle = flight.ship_battle as IceVanillasBattle
	_check(battle != null and battle.state == "fight" and battle.player.hull == battle.player.max_hull, "Veki starts the battle again with the hull full")
	if battle == null:
		return

	# A loss: back in the control room with Olgra's line; Veki starts the battle again.
	var after := {}
	battle.finished.connect(func(_result: String) -> void: after["world"] = game.world)
	battle._damage(battle.player, 9999)
	await _wait_finished(after)
	await _frames(1)
	_check(after.get("world") == flight and game.world == flight and not flight.ship_battle_open(), "a loss closes the battle onto the control room")
	_check(ui.scene_playing() and _said().has(LastaFlightWorld.LOST_LINES[1]) and flight.step == "lost", "with Olgra's line")
	ui._end_scene(Callable())
	flight.talk_to("donat")
	ui._end_scene(Callable())
	_check(not flight.ship_battle_open(), "talking to the others does not start it")
	flight.talk_to("veki")
	ui._end_scene(Callable())
	await _frames(2)
	battle = flight.ship_battle as IceVanillasBattle
	_check(battle != null and battle.state == "fight" and battle.player.hull == battle.player.max_hull, "Veki brings her round: the battle again, hull full")
	if battle == null:
		return

	# A win: back aboard for the Bailiff's last line on the radio, then on to Kalafat.
	after.clear()
	battle.finished.connect(func(_result: String) -> void: after["world"] = game.world)
	battle._damage(battle.enemy, 9999)
	await _wait_finished(after)
	await _frames(1)
	_check(game.world == flight and ui.scene_playing() and _said() == LastaFlightWorld.WON_LINES, "a win closes onto the control room: the Bailiff on the radio, Donat and Veki")
	_check(GameState.defeated_persistent_enemies.has("phoenix_icevanillas_beaten"), "the IceVanillas are beaten")
	ui._end_scene(Callable())
	_check(game.world is KalafatWorld and GameState.current_planet == "kalafat", "then the Lasta flies on to Kalafat")
	_check(_saved("phoenix_icevanillas_beaten") and _saved_planet() == "kalafat", "the win is saved on Kalafat")
	phoenix_seen = false
	for i in 10:
		phoenix_seen = phoenix_seen or game.world is PhoenixWorld
		await _frames(1)
	var kalafat := game.world as KalafatWorld
	_check(not phoenix_seen and kalafat != null, "no Phoenix world after the battle")
	_check(kalafat != null and ui.scene_playing() and String(ui._scene_lines[0]["text"]).contains("comes down on Kalafat"), "and the landing plays")
	# The save from the win is on Kalafat: loading it plays the landing again.
	_check(game._load_saved_game(), "loading the save from the win")
	phoenix_seen = false
	for i in 10:
		await _frames(1)
		phoenix_seen = phoenix_seen or game.world is PhoenixWorld
	kalafat = game.world as KalafatWorld
	_check(not phoenix_seen and kalafat != null and ui.scene_playing() and String(ui._scene_lines[0]["text"]).contains("comes down on Kalafat"), "opens on Kalafat with the landing, not in Phoenix")

func _write_save(text: String) -> void:
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

## Waits until `after` is filled by a finished handler.
func _wait_finished(after: Dictionary) -> void:
	for i in 600:
		if not after.is_empty():
			return
		await _frames(1)

## Boards the Lasta at its door and ends the departure line.
func _board(phoenix: PhoenixWorld) -> void:
	phoenix.move_player(phoenix._walkable(phoenix.marker("lasta_door")))
	await _frames(2)
	phoenix._on_spot("lasta_door")
	await _frames(1)
	_check(ui.scene_playing() and String(ui._scene_lines[0]["text"]).contains("lifts off from Phoenix for Kalafat"), "boarding the Lasta plays the departure")
	ui._end_scene(Callable())
	await _frames(2)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [String(line["speaker"]), String(line["text"])])

func _saved_planet() -> String:
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	return String(saved.get("current_planet", "")) if saved is Dictionary else ""

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _finish() -> void:
	_release()
	print("IceVanillas: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
