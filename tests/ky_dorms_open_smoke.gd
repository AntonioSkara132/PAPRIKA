extends "res://tests/ky_teachers_night_fights.gd"

## A quick pass through the end of Olgra's floor, with no fighting by a bot:
## with the hall won and the matron's keys, she opens dormitories A and B (the
## children's scene plays and she stays on the gallery, not walked inside),
## then C, where Bojko comes first; the test drives him to his floor health,
## he flies off, C opens, and the children wait with her (OLGRA_DONE). Run
## headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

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
	_story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won",
			"storm_cooler_boy", "storm_cooler_out", "storm_split", "storm_dorms_barricade", "storm_floor_dorms", "storm_matron_keys"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for i in KyDormsNight.GUARDS.size():
		GameState.defeated_persistent_enemies.append("phoenix_storm_dorms_guard_%d_down" % i)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	var dorms := crater.dorms
	await _end_scenes()
	_check(dorms.olgra_part() and world.controlled_actor() == world.party_olgra, "the player is Olgra on her floor")
	_check(dorms.may_open(), "the dormitories may open (hall won, matron's keys)")
	for letter: String in ["a", "b"]:
		crater.move_solo(world.marker("kdorm_%s_at" % letter) + Vector2(0, 20))
		await _frames(2)
		world._on_spot("kdorm_" + letter)
		await _frames(2)
		_check(ui.scene_playing() and world.area(world.party_olgra.global_position) == "ky_dorms", "at %s the children's scene plays, Olgra stays in the hall (%s)" % [letter.to_upper(), world.area(world.party_olgra.global_position)])
		await _end_scenes()
		_check(world.has_flag("storm_dorm_" + letter), "dormitory %s is open" % letter.to_upper())
	crater.move_solo(world.marker("kdorm_c_at") + Vector2(0, 20))
	await _frames(2)
	world._on_spot("kdorm_c")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("Bojko"), "at C Bojko comes first")
	await _end_scenes()
	await _frames(3)
	_check(dorms.dueling(), "the duel with Bojko starts")
	if dorms.dueling():
		var bojko: KudFighter = dorms.bojko
		for i in 60 * 20:
			await _frames(1)
			if ui.scene_playing():
				break
			if not dorms.dueling():
				continue
			world.party_olgra.health = world.party_olgra.max_health
			if not bojko.escaping() and bojko.health > bojko.floor_health():
				bojko.take_damage(40, bojko.global_position + Vector2(0, -12))
	_check(ui.scene_playing() and _texts().contains("Not here, two hundred and six"), "Bojko flies off")
	await _end_scenes()
	await _frames(3)
	_check(world.has_flag(KyDormsNight.BOJKO_FLED) and world.has_flag("storm_dorm_c"), "C opens after Bojko")
	for i in 30:
		await _frames(1)
		if ui.scene_playing():
			break
	await _end_scenes()
	await _frames(3)
	_check(world.has_flag(KyDormsNight.OLGRA_DONE), "the children wait with Olgra (OLGRA_DONE)")
	_check(world.controlled_actor() == world.player, "the player is the MC again")
	_finish()

func _texts() -> String:
	var parts: Array[String] = []
	for line: Dictionary in ui._scene_lines:
		parts.append("%s: %s" % [line.get("speaker", ""), line.get("text", "")])
	return "\n".join(parts)
