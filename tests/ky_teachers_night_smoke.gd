extends "res://tests/ky_teachers_night_fights.gd"

## A quick pass through the order of the teachers' floor at night, with no
## fighting by a bot: the foes are knocked down by the test. Checks that Ie,
## Kapa and Sukman all come at Donat at once with the five soldiers, that
## Valach then jumps the crater at the MC, and that the Junior Teacher comes out
## once Valach is down. Run with XDG_DATA_HOME set to a test directory.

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
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won", "storm_split", "storm_floor_dorms", KyDormsNight.OLGRA_DONE]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	floor_night = crater.teachers_night
	await _end_scenes()
	_check(floor_night.running() and not world.has_flag(KyTeachersNight.ARRIVE_FLAG), "the floor waits for the MC to come out")
	# Out into the hall: the arrival scene.
	crater.move_solo(world.marker("kclh_near_stairs_at") + Vector2(20, 0))
	for i in 30:
		await _frames(1)
		if ui.scene_playing():
			break
	_check(ui.scene_playing(), "the arrival scene plays in the hall")
	await _end_scenes()
	await _frames(3)
	var kinds := floor_night.far_hackers.filter(func(f) -> bool: return is_instance_valid(f)).map(func(f) -> String: return String(f.enemy_id))
	print("far stairs: ", kinds, " squad ", floor_night.squad.size())
	_check(crater.fight_floor == KyTeachersNight.HALL and world.controlled_actor() == world.party_donat, "the player is Donat in the far stairs fight")
	_check(kinds.size() == 3 and floor_night.far_hackers.all(func(f) -> bool: return f.process_mode != Node.PROCESS_MODE_DISABLED), "Ie, Kapa and Sukman all come at once")
	_check(floor_night.squad.size() == KyTeachersNight.SQUAD.size() and floor_night.squad.all(func(f) -> bool: return f.process_mode != Node.PROCESS_MODE_DISABLED), "the five soldiers come too")
	await _frames(120)
	var sukman: KyHackers.Sukman = floor_night.far_hackers[2]
	print("Sukman singing after 2 s: ", sukman.singing())
	# Knock them all down.
	for foe in floor_night.far_hackers + floor_night.squad:
		if is_instance_valid(foe) and foe.health > 0:
			foe.take_damage(foe.health + 10, foe.global_position + Vector2(0, -10))
	for i in 600:
		await _frames(1)
		if world.has_flag(KyTeachersNight.FAR_FLAG) and ui.scene_playing():
			break
	_check(world.has_flag(KyTeachersNight.FAR_FLAG), "Donat's fight is won")
	_check(ui.scene_playing() and _texts().contains("Valach"), "Valach's scene plays")
	await _end_scenes()
	await _frames(3)
	_check(crater.fight_floor == "valach" and world.controlled_actor() == world.player and crater.solo == "mc", "the MC fights Valach alone")
	var valach: Enemy = crater.hackers[0] if not crater.hackers.is_empty() else null
	_check(valach is KyHackers.Valach, "Valach is there")
	for i in 120:
		await _frames(1)
		if valach != null and not (valach as KyHackers.Valach).in_air() and (valach as KyHackers.Valach)._phase == "":
			break
	if valach != null:
		print("Valach landed %d px from the MC" % int(valach.global_position.distance_to(world.player.global_position)))
		valach.take_damage(valach.health + 10, valach.global_position + Vector2(0, -10))
	for i in 600:
		await _frames(1)
		if ui.scene_playing():
			break
	_check(world.has_flag(KyTeachersNight.VALACH_FLAG), "Valach is down")
	_check(ui.scene_playing() and _texts().contains("Junior Teacher"), "the Junior Teacher comes out after Valach")
	await _end_scenes()
	_check(world.has_flag(KyTeachersNight.GUIDE_FLAG), "the guide is with the MC")
	# A load in Valach's fight starts it again.
	_set_flag(KyTeachersNight.VALACH_FLAG, false)
	_set_flag(KyTeachersNight.GUIDE_FLAG, false)
	floor_night.resume()
	await _frames(3)
	_check(crater.fight_floor == "valach", "a load before Valach is down starts his fight again")
	_finish()

func _texts() -> String:
	var parts: Array[String] = []
	for line: Dictionary in ui._scene_lines:
		parts.append("%s: %s" % [line.get("speaker", ""), line.get("text", "")])
	return "\n".join(parts)
