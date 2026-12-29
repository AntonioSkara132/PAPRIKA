extends Node

## The scene after Bojko beats Malko on Kalafat's square, the choice of the
## next fighter, and the second fight (KalafatWorld.after_duel_scene,
## KalafatSecondFight), run for real from a save made the moment the duel
## ended with Bojko the winner:
##  - the scene plays with the user's lines and ends on the choice of the MC
##    or Olgra; nothing is saved before the choice, and a load plays it again;
##    closing it without a choice leaves Olgra and Bojko to ask again;
##  - for each fighter: the choice is saved, the fight starts with that fighter
##    under the player's control against Bojko in the Istrator armour at full
##    health, with the bars and nobody else joining; a defeat loads the save
##    made at the choice and the fight starts again; a win sets the matching
##    flag, saves, and a load afterwards plays nothing.
##  - after the win, in both versions, Bojko yields and the news from Krpa
##    plays (KalafatWorld.yield_scene); fleet_launched is saved when it ends,
##    a load before then plays it again, and a load afterwards plays nothing.
## With SECOND_RUNS=N it plays N fights per fighter instead (SECOND_WHO=mc or
## olgra for one), with a simple bot: the MC is ArenaMcAi, Olgra walks up to
## Bojko and strikes. A defeat ends the run. Prints a RUN line per fight and
## a table. Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test
## directory.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")
## The longest a bot fight may take, in game seconds.
const FIGHT_LIMIT := 240.0

var game: Node
var world: KalafatWorld
var ui: GameUI
var failures := 0
var checks := 0
var mc_bot: ArenaMcAi
var bot_on := false
var fighter_fell := false

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Confrontation.set_story_flags()
	GameState.complete_phoenix_training()
	for flag: String in ["arrived", "square_met", "duel_lost"]:
		GameState.defeated_persistent_enemies.append(KalafatWorld.FLAG_PREFIX + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("kalafat")
	await _frames(6)
	world = game.world as KalafatWorld
	if world == null:
		_check(false, "Kalafat loads")
		_finish()
		return
	world.capture_player_position()
	GameState.save_game(false)
	var runs := OS.get_environment("SECOND_RUNS")
	if runs.is_valid_int():
		var who := OS.get_environment("SECOND_WHO")
		for id: String in ["mc", "olgra"]:
			if who == "" or who == id:
				await _bot_runs(id, int(runs))
		_finish()
		return
	await _scene()
	for id: String in ["olgra", "mc"]:
		await _fight(id)
	_finish()

# ---------- the scene and the choice ----------

func _scene() -> void:
	_check(ui.scene_playing() and _said() == KalafatWorld.AFTER_DUEL_LINES, "after the duel the scene plays with the user's lines")
	_check(_said()[6][0] == "MC" and ui._scene_lines[6]["focus"] == world.player, "the MC speaks as \"MC\"")
	_check(ui._scene_choices.size() == 2 and not _saved("second_choice"), "it ends on a choice of two, and nothing is saved before it")
	_check(world.status().contains("choose who fights him"), "the status asks for the choice: %s" % world.status())
	# Closed without a choice: Olgra asks again.
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.second_choice() == "" and not world.second_running(), "closing the scene chooses nothing")
	world.olgra.interact(world.player)
	await _frames(2)
	_check(ui.scene_playing() and _said() == [KalafatWorld.CHOICE_AGAIN] and ui._scene_choices.size() == 2, "Olgra asks for the choice again")
	ui._end_scene(Callable())
	await _load()
	_check(ui.scene_playing() and _said() == KalafatWorld.AFTER_DUEL_LINES and ui._scene_choices.size() == 2, "a load before the choice plays the scene again")

# ---------- one fighter's fight ----------

func _fight(id: String) -> void:
	if not ui.scene_playing():
		await _load()
	_check(ui.scene_playing() and ui._scene_choices.size() == 2, "%s: the choice is on screen" % id)
	_choose(id)
	await _frames(3)
	_check(world.second_choice() == id and _saved("kalafat_second_choice_" + id), "%s: the choice is saved" % id)
	await _check_fight(id, "the choice")
	# A defeat loads the save made at the choice: the fight starts again.
	if id == "mc":
		GameState.health = 1
		world.player.take_damage(9999, world.second.bojko.global_position)
	else:
		world.party_olgra.take_damage(9999, world.second.bojko.global_position)
	await _frames(20)
	_check(not ui.scene_playing(), "%s: no scene after the defeat" % id)
	await _check_fight(id, "a defeat")
	# The win.
	var fight := world.second
	var bojko := fight.bojko
	bojko.health = bojko.floor_health()
	await _frames(2)
	_check(fight.phase == "won" and bojko.frozen, "%s: Bojko at his floor health is beaten and stops" % id)
	var at := bojko.global_position.round()
	await _frames(int(KalafatSecondFight.END_PAUSE * 60.0) + 10)
	_check(world.second_won() == id and _saved("kalafat_second_won_" + id) and _saved("kalafat_second_at_"), "%s: the win sets second_won_%s and saves" % [id, id])
	_check(world.second == null and world.party_olgra == null and world.controlled_actor() == world.player and world.party.player_playable
		and world.player.is_in_group("party_target") and world.party_donat.is_in_group("party_target") and world.party_donat.process_mode == Node.PROCESS_MODE_INHERIT
		and world.party.playable(world.party_donat) and world.party_donat.order == "follow",
		"%s: the party is the MC with Donat and Opto again" % id)
	_check(world.bojko.visible and world.olgra.visible and world.bojko.global_position.distance_to(at) < 1.0
		and (world.bojko.get_child(0) as Sprite2D).texture.resource_path == KalafatWorld.BOJKO_KNEELING, "%s: Bojko kneels where he was beaten" % id)
	# Bojko yields and the news from Krpa: the same lines in both versions.
	_check(ui.scene_playing() and _said() == KalafatWorld.YIELD_LINES, "%s: the scene after the win plays with the user's lines" % id)
	_check(not world.has_flag(KalafatWorld.FLEET_LAUNCHED) and not _saved("kalafat_fleet_launched"), "%s: fleet_launched is not set before the scene ends" % id)
	await _load()
	_check(ui.scene_playing() and _said() == KalafatWorld.YIELD_LINES and world.second == null and world.second_won() == id
		and world.bojko.global_position.distance_to(at) < 1.0, "%s: a load during the scene plays it again, Bojko kneeling where he was" % id)
	await _end_scenes()
	_check(world.has_flag(KalafatWorld.FLEET_LAUNCHED) and _saved("kalafat_fleet_launched"), "%s: after the scene fleet_launched is set and saved" % id)
	_check(world.status().contains("flies to Phoenix") and world.status().contains("Board the Lasta"), "%s: the status: %s" % [id, world.status()])
	_check((world.bojko.get_child(0) as Sprite2D).texture.resource_path == KalafatDuel.KIZARU_ART, "%s: Bojko is on his feet again" % id)
	await _load()
	await _frames(30)
	_check(not ui.scene_playing() and world.second == null and world.second_won() == id and world.has_flag(KalafatWorld.FLEET_LAUNCHED)
		and world.bojko.global_position.distance_to(at) < 1.0, "%s: a load afterwards plays nothing and keeps the result" % id)
	# Back to before the choice for the next fighter.
	for flag: String in GameState.defeated_persistent_enemies.duplicate():
		if flag.begins_with("kalafat_second_") or flag == "kalafat_fleet_launched":
			GameState.defeated_persistent_enemies.erase(flag)
	world.capture_player_position()
	GameState.save_game(false)

## The fight as it starts after `how`: the fighter under the player's control,
## Bojko in the armour at full health, the bars, nobody else.
func _check_fight(id: String, how: String) -> void:
	_check(world.second_running(), "%s: the fight runs after %s" % [id, how])
	if not world.second_running():
		return
	var fight := world.second
	var bojko := fight.bojko
	var body: Node2D = world.player if id == "mc" else world.party_olgra
	if id == "olgra":
		_check(body is OlgraFighter, "olgra: Olgra fights in her own fighter")
	_check(world.controlled_actor() == body and fight.fighter == body, "%s: the player controls the fighter" % id)
	var base: Dictionary = GameData.enemy("kud_bojko")
	_check(bojko is KudBojko and int(bojko.definition["armor"]) == int(base["armor"]) + 6 and bojko.max_health == int(base["max_health"]) + 200
		and bojko.health == bojko.max_health and int(bojko.definition["damage"]) == int(base["damage"]) + 15
		and (bojko._sprite as Sprite2D).texture.resource_path == KalafatDuel.KIZARU_ART,
		"%s: Bojko in the Istrator armour at full health (%d/%d, armour %d)" % [id, bojko.health, bojko.max_health, bojko.definition["armor"]])
	var own := fight.fighter_health()
	_check(own.x == own.y and own.y > 0, "%s: the fighter at full health (%d/%d)" % [id, own.x, own.y])
	var targets := get_tree().get_nodes_in_group("party_target")
	_check(targets == [body] and bojko.focus_target == body, "%s: Bojko's only target is the fighter (%s)" % [id, targets.map(func(n: Node) -> String: return n.name)])
	_check(world.party_donat.process_mode == Node.PROCESS_MODE_DISABLED and world.party_opto.process_mode == Node.PROCESS_MODE_DISABLED
		and not world.party.playable(world.party_donat) and not world.party.playable(world.party_opto), "%s: Donat and Opto stand aside and cannot be taken over" % id)
	_check(not world.bojko.visible and (id == "mc" or not world.olgra.visible), "%s: the stand-ins step aside for the fighters" % id)
	_check(body.global_position.distance_to(world.marker("duel_west")) < 2.0 and bojko.global_position.distance_to(world.marker("duel_east")) < 2.0,
		"%s: the fighter starts on duel_west, Bojko on duel_east" % id)
	_check(fight.phase == "ready" and bojko.frozen, "%s: Bojko stands still for a moment first" % id)
	await _frames(int(KalafatSecondFight.START_PAUSE * 60.0) + 2)
	_check(fight.phase == "fight" and not bojko.frozen, "%s: then the fight starts" % id)
	_check(is_instance_valid(fight.bars) and (fight._bar_text["fighter"] as Label).text.begins_with("MC" if id == "mc" else "Olgra")
		and (fight._bar_text["bojko"] as Label).text.begins_with("Bojko")
		and (fight._bar["fighter"] as ProgressBar).position.x < (fight._bar["bojko"] as ProgressBar).position.x
		and int((fight._bar["bojko"] as ProgressBar).max_value) == bojko.max_health,
		"%s: health bars, the fighter's on the left and Bojko's on the right" % id)
	# Switching bodies does nothing.
	for action: String in ["party_player", "party_first", "party_second"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		world._unhandled_input(event)
	_check(world.controlled_actor() == body, "%s: the body keys do nothing" % id)
	# The MC's Evade goes off by itself before Bojko's blow lands; Olgra's never does.
	# Waits for Bojko's first blow at the fighter, then stops him so the rest of
	# the test starts from a fighter at full health who is not glitching.
	if how == "the choice":
		var waited := 0
		var coming := false
		while fight.auto_evades == 0 and waited < 15 * 60:
			coming = coming or bojko.seconds_until_hit(body) <= KalafatSecondFight.AUTO_EVADE_LEAD
			if coming and id == "olgra":
				break
			await _frames(1)
			waited += 1
		if id == "olgra":
			await _frames(2)
		bojko.freeze()
		bojko.frozen = true
		if id == "mc":
			_check(fight.auto_evades >= 1, "mc: the Evade goes off by itself before Bojko's blow (%d in %.1f s)" % [fight.auto_evades, waited / 60.0])
		else:
			_check(coming and fight.auto_evades == 0, "olgra: Bojko's blow comes and Olgra does not Evade by herself")
		await _frames(60)

# ---------- bot runs ----------

func _bot_runs(id: String, count: int) -> void:
	if GameState.player_defeated.is_connected(game._on_player_defeated):
		GameState.player_defeated.disconnect(game._on_player_defeated)
	var handler := func() -> void: fighter_fell = true
	GameState.player_defeated.connect(handler)
	var rows: Array = []
	for run in count:
		await _load()
		await _end_scenes_keep_choice()
		_choose(id)
		await _frames(3)
		if not world.second_running():
			_check(false, "%s run %d: the fight starts" % [id, run])
			continue
		var fight := world.second
		var bojko := fight.bojko
		fighter_fell = false
		var rng := RandomNumberGenerator.new()
		rng.seed = 104729 * (run + 1) + (0 if id == "mc" else 7)
		mc_bot = ArenaMcAi.new()
		mc_bot.rng.seed = rng.seed
		var reach := rng.randf_range(16.0, 24.0)
		var paused := 0
		var time := 0.0
		var own := fight.fighter_health()
		var foe := bojko.health
		bot_on = id == "mc"
		while time < FIGHT_LIMIT:
			await get_tree().physics_frame
			time += 1.0 / 60.0
			if not world.second_running() or fight.phase not in ["ready", "fight"] or fighter_fell:
				break
			own = fight.fighter_health()
			foe = bojko.health
			if ui.scene_playing():
				ui._end_scene(Callable())
			if id == "olgra":
				paused = _olgra_step(fight, bojko, reach, rng, paused)
		bot_on = false
		_press(Vector2.ZERO)
		var won := fight.phase == "won" or world.second_won() == id
		if is_instance_valid(fight) and is_instance_valid(fight.fighter):
			own = fight.fighter_health()
		# The MC's body gets its health back when it falls (Player's respawn); a fall is 0.
		if fighter_fell:
			own.x = 0
		if is_instance_valid(bojko):
			foe = bojko.health
		var row := {"run": run + 1, "winner": id if won else ("bojko" if fighter_fell or fight.phase == "lost" else "time"),
			"seconds": time, "fighter": "%d/%d" % [own.x, own.y], "bojko": "%d/%d" % [foe, bojko.max_health if is_instance_valid(bojko) else 0]}
		print("RUN %s %d: winner %s, %.1f s, %s %s, Bojko %s" % [id, run + 1, row["winner"], time, "MC" if id == "mc" else "Olgra", row["fighter"], row["bojko"]])
		rows.append(row)
		# Back to before the choice.
		await _frames(2)
		for flag: String in GameState.defeated_persistent_enemies.duplicate():
			if flag.begins_with("kalafat_second_") or flag == "kalafat_fleet_launched":
				GameState.defeated_persistent_enemies.erase(flag)
		GameState.restore_health()
		world.capture_player_position()
		GameState.save_game(false)
	GameState.player_defeated.disconnect(handler)
	GameState.player_defeated.connect(game._on_player_defeated)
	print("TABLE %s" % id)
	print("| run | winner | time | %s at the end | Bojko at the end |" % ("MC" if id == "mc" else "Olgra"))
	for row: Dictionary in rows:
		print("| %d | %s | %.1f s | %s | %s |" % [row["run"], row["winner"], row["seconds"], row["fighter"], row["bojko"]])

func _physics_process(delta: float) -> void:
	if bot_on and world != null and is_instance_valid(world.player) and world.controlled_actor() == world.player:
		mc_bot.step(world.player, world, delta)

## Olgra walks up to Bojko and strikes, as a player at the keys: now and then
## she stops for a moment (6-24 frames, about once every 1.5 s).
func _olgra_step(fight: KalafatSecondFight, bojko: KudBojko, reach: float, rng: RandomNumberGenerator, paused: int) -> int:
	var olgra := world.party_olgra
	if not is_instance_valid(olgra) or olgra.down:
		return 0
	if paused == 0 and rng.randi_range(0, 89) == 0:
		paused = rng.randi_range(6, 24)
	if paused > 0:
		_press(Vector2.ZERO)
		return paused - 1
	var offset := bojko.global_position - olgra.global_position
	if offset.length() > reach:
		_press(offset.normalized())
	else:
		_press(Vector2.ZERO)
		olgra.facing = offset.normalized()
		world.party.attack_as(olgra)
	return 0

func _press(direction: Vector2) -> void:
	for pair: Array in [["move_left", maxf(-direction.x, 0.0)], ["move_right", maxf(direction.x, 0.0)], ["move_up", maxf(-direction.y, 0.0)], ["move_down", maxf(direction.y, 0.0)]]:
		if float(pair[1]) > 0.01:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])

# ---------- helpers ----------

func _choose(id: String) -> void:
	for choice: Dictionary in ui._scene_choices:
		if (id == "mc") == String(choice["label"]).begins_with("I'll"):
			ui._end_scene(choice["action"])
			return
	_check(false, "%s: the choice is there" % id)

## Ends the scene's lines but leaves its choice on screen (it is the last line).
func _end_scenes_keep_choice() -> void:
	for i in 20:
		if ui.scene_playing() and not ui._scene_choices.is_empty():
			return
		await _frames(2)

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _load() -> void:
	game._load_saved_game()
	await _frames(8)
	world = game.world as KalafatWorld

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("kalafat second fight: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
