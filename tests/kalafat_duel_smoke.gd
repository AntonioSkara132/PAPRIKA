extends Node

## Malko's duel with Bojko on Kalafat's square (KalafatDuel), run for real:
## from the square after the landing, the meeting plays and the duel starts
## after Bojko's last line; both fighters are AI and the player can neither
## move nor attack; phase one ends after blows from both sides and they pull
## back; Bojko opens his coat (the sprite changes) and the armour adds exactly
## its numbers; the fight runs to an end and the matching flag is saved; a
## reload afterwards plays nothing and keeps the result. Prints a RUN line with
## the winner, both fighters' health at the reveal and at the end, and the
## times. Pass "-- --seed=N" to seed the random numbers. Run headless with
## --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")
## The longest the duel may take, in game seconds, before the test gives up.
const DUEL_LIMIT := 420.0

var game: Node
var world: KalafatWorld
var ui: GameUI
var failures := 0
var checks := 0
var run_seed := 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			run_seed = int(arg.trim_prefix("--seed="))
	seed(run_seed)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Confrontation.set_story_flags()
	GameState.defeated_persistent_enemies.append("kalafat_arrived")
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("kalafat")
	await _frames(6)
	world = game.world as KalafatWorld
	_check(world != null and not ui.scene_playing() and not world.duel_done(), "Kalafat after the landing, before the meeting")
	if world == null:
		_finish()
		return
	await _meeting()
	if world.duel_running():
		await _duel()
		await _reload()
	_finish()

func _meeting() -> void:
	world.move_player(world._walkable(world.marker("sq_mc") + Vector2(-30, 0)))
	await _frames(4)
	_check(ui.scene_playing(), "walking up to Olgra and Malko plays the meeting")
	var last: Dictionary = ui._scene_lines[-1] if ui.scene_playing() else {}
	_check(last.get("speaker", "") == "Bojko" and last.get("text", "") == "Gladly. We'll hold your trial now.", "the meeting ends with Bojko's \"Gladly. We'll hold your trial now.\"")
	_check(world.duel == null, "no duel while the meeting plays")
	await _end_scenes()
	await _frames(2)
	_check(world.duel_running(), "the duel starts after the last line")

func _duel() -> void:
	var duel := world.duel
	_check(duel.malko is KudMalko and duel.bojko is KudBojko and duel.teams.team_of(duel.malko) == 0 and duel.teams.team_of(duel.bojko) == 1,
		"Malko (KudMalko) and Bojko (KudBojko) fight on opposite teams")
	_check(world.party.controlled_actor() == world.player and not world.player.is_processing_unhandled_input()
		and world.party_donat.process_mode == Node.PROCESS_MODE_DISABLED and world.party_opto.process_mode == Node.PROCESS_MODE_DISABLED,
		"the player has no keys and Donat and Opto stand still: both fighters are AI")
	_check(not world.player.is_in_group("party_target") and not world.party_donat.is_in_group("party_target") and not world.party_opto.is_in_group("party_target"),
		"neither fighter can pick the party as a target")
	_check(world._camera.get_parent() == duel.view, "the camera follows the fight")
	_check(is_instance_valid(duel.bars) and (duel._bar_text["malko"] as Label).text.begins_with("Malko")
		and (duel._bar_text["bojko"] as Label).text.begins_with("Bojko")
		and (duel._bar["malko"] as ProgressBar).position.x < (duel._bar["bojko"] as ProgressBar).position.x,
		"health bars show Malko on the left and Bojko on the right")
	var mc_at := world.player.global_position
	var attack := InputEventAction.new()
	attack.action = "attack"
	attack.pressed = true
	Input.parse_input_event(attack)
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check(world.player.global_position.distance_to(mc_at) < 0.5, "the MC does not move when the keys are pressed")
	var bojko := duel.bojko
	var malko := duel.malko
	var base: Dictionary = GameData.enemy("kud_bojko")
	_check(bojko.definition["armor"] == base["armor"] and bojko.max_health == base["max_health"], "Bojko starts with his own stats")

	# Phase one, until both have landed their blows.
	while duel.phase == "walk" or duel.phase == "one":
		_track(malko, bojko)
		await _frames(1)
	_check(int(duel.hits["malko"]) >= KalafatDuel.PHASE_ONE_HITS and int(duel.hits["bojko"]) >= KalafatDuel.PHASE_ONE_HITS,
		"phase one ends after blows from both sides (Malko %d, Bojko %d, %.1f s)" % [duel.hits["malko"], duel.hits["bojko"], duel.elapsed])
	while not ui.scene_playing() and duel.phase == "pull":
		await _frames(1)
	_check(malko.global_position.distance_to(world.marker("duel_west")) < 2.0 and bojko.global_position.distance_to(world.marker("duel_east")) < 2.0,
		"they pull back to the two sides of the duel")
	_check(duel.phase == "reveal" and ui.scene_playing() and (bojko._sprite as Sprite2D).texture.resource_path == KalafatDuel.KIZARU_ART,
		"Bojko opens his coat: the sprite shows the obsidian plate")
	var said := ui._scene_lines.filter(func(line: Dictionary) -> bool: return line["speaker"] != "").map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])
	_check(said == [["Olgra", "That's Gregorio's armour. From the stand in the council chamber."], ["Bojko", "He left it to Breecia. I'm Breecia's fighter."]],
		"Olgra and Bojko say the reveal lines")
	var before := {"armor": int(bojko.definition["armor"]), "max": bojko.max_health, "health": bojko.health}
	for key: String in KalafatDuel.DAMAGE_KEYS:
		before[key] = int(bojko.definition[key])
	ui._end_scene(Callable())
	var armour_ok: bool = int(bojko.definition["armor"]) == before["armor"] + 6 and bojko.max_health == before["max"] + 200 and bojko.health == before["health"] + 200
	for key: String in KalafatDuel.DAMAGE_KEYS:
		armour_ok = armour_ok and int(bojko.definition[key]) == int(before[key]) + 15
	_check(armour_ok and KalafatDuel.ARMOUR_PROTECTION == 6 and KalafatDuel.ARMOUR_HEALTH == 200 and KalafatDuel.ARMOUR_DAMAGE == 15,
		"the armour adds exactly 6 armour, 200 health and maximum, 15 to every blow (armour %d, %d/%d)" % [bojko.definition["armor"], bojko.health, bojko.max_health])
	_check(duel.phase == "two" and not malko.frozen and not bojko.frozen, "the fight goes on")
	await _frames(2)
	_check(int((duel._bar["bojko"] as ProgressBar).max_value) == bojko.max_health and int((duel._bar["bojko"] as ProgressBar).value) == bojko.health
		and int((duel._bar["malko"] as ProgressBar).value) == malko.health,
		"the health bars follow both fighters, Bojko's with the armour's health (%s)" % (duel._bar_text["bojko"] as Label).text)
	if OS.get_environment("DUEL_SHOT") != "":
		await _frames(60)
		get_viewport().get_texture().get_image().save_png(OS.get_environment("DUEL_SHOT"))

	# Phase two, to the end.
	var malko_end := malko.health
	var bojko_end := bojko.health
	var at_reveal := duel.at_reveal.duplicate()
	var reveal_time := duel.reveal_time
	var total := 0.0
	while world.duel != null and duel.elapsed < DUEL_LIMIT:
		if is_instance_valid(malko):
			_track(malko, bojko)
			malko_end = malko.health
			bojko_end = bojko.health
			total = duel.elapsed
		await _frames(1)
	_check(world.duel == null, "the duel ends within %d s" % int(DUEL_LIMIT))
	_check(not is_instance_valid(duel) or not is_instance_valid(duel.bars), "the health bars are gone after the duel")
	var lost := world.has_flag("duel_lost")
	var won := world.has_flag("duel_malko_won")
	_check(world.duel_done() and lost != won and _saved("kalafat_square_met") and _saved("kalafat_duel_lost" if lost else "kalafat_duel_malko_won"),
		"the result is set and saved (%s)" % ("Bojko won" if lost else "Malko won"))
	_check(world.story_status_text().contains("choose who fights him" if lost else "not designed yet"), "the status says what comes next: %s" % world.status())
	# Bojko the winner: the scene with the choice of the next fighter plays at
	# once (kalafat_second_smoke tests it); closed here without a choice.
	_check(ui.scene_playing() == lost and (not lost or ui._scene_choices.size() == 2), "the scene after the duel plays only when Bojko won, ending on the choice")
	if ui.scene_playing():
		ui._end_scene(Callable())
	var ends := world.duel_ends()
	_check(world.malko.global_position.distance_to(ends[0]) < 1.0 and world.bojko.global_position.distance_to(ends[1]) < 1.0 and world.malko.visible,
		"Malko and Bojko stand where the duel ended")
	var kneeling: bool = (world.malko.get_child(0) as Sprite2D).texture.resource_path == KalafatWorld.MALKO_KNEELING if lost \
		else (world.bojko.get_child(0) as Sprite2D).texture.resource_path == KalafatWorld.BOJKO_KNEELING
	_check(kneeling, "the beaten one kneels")
	_check(world.player.is_processing_unhandled_input() and world.player.is_in_group("party_target") and world.party_donat.process_mode == Node.PROCESS_MODE_INHERIT
		and world.party_donat.order == "follow" and world._camera.get_parent() == world.controlled_actor(),
		"the party is the player's again (keys %s, target %s, Donat %s %s, camera on %s)" % [world.player.is_processing_unhandled_input(), world.player.is_in_group("party_target"),
		world.party_donat.process_mode, world.party_donat.order, world._camera.get_parent().name])
	print("RUN seed=%d winner=%s reveal_s=%.1f total_s=%.1f malko_reveal=%d/%d bojko_reveal=%d/%d malko_end=%d bojko_end=%d roamed=%s" % [
		run_seed, "bojko" if lost else "malko", reveal_time, total, at_reveal["malko"], at_reveal["malko_max"], at_reveal["bojko"], at_reveal["bojko_max"], malko_end, bojko_end, roamed])

## The box both fighters stayed in, in map pixels.
var roamed := Rect2()

func _track(malko: Node2D, bojko: Node2D) -> void:
	for body: Node2D in [malko, bojko]:
		roamed = Rect2(body.global_position, Vector2.ZERO) if roamed.size == Vector2.ZERO and roamed.position == Vector2.ZERO else roamed.expand(body.global_position)

func _reload() -> void:
	var malko_at := world.malko.global_position
	var bojko_at := world.bojko.global_position
	world.capture_player_position()
	_check(GameState.save_game(false) and game._load_saved_game(), "save and load after the duel")
	await _frames(8)
	world = game.world as KalafatWorld
	var lost := world != null and world.has_flag("duel_lost")
	_check(world != null and world.duel_done() and world.duel == null and ui.scene_playing() == lost,
		"the load plays the scene after the duel again only when Bojko won (the choice is not made)")
	if ui.scene_playing():
		ui._end_scene(Callable())
	_check(world.malko.global_position.distance_to(malko_at) < 1.0 and world.bojko.global_position.distance_to(bojko_at) < 1.0
		and world.olgra.global_position.distance_to(world.marker("sq_olgra")) < 1.0, "Malko, Bojko and Olgra stand where they were")
	var placed := true
	for i in world.hackers.size():
		placed = placed and world.hackers[i].global_position.distance_to(world.marker("sq_h%d" % (i + 1))) < 1.0
	_check(placed and world.hackers.size() == 6, "the hackers stand behind where Bojko stood")
	world.move_player(world._walkable(world.marker("sq_mc")))
	await _frames(60)
	_check(not ui.scene_playing() and world.duel == null, "standing on the square plays neither the meeting nor the duel again")
	var hacker := world.hackers[world.HACKERS.find("hacker_valach")]
	hacker.interact(world.player)
	await _frames(2)
	_check(ui.scene_playing() and ui._scene_lines[0]["speaker"] == "Valach" and ui._scene_lines[0]["focus"] == hacker, "after the duel Valach talks again")
	await _end_scenes()

# ---------- helpers ----------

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

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("kalafat duel: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
