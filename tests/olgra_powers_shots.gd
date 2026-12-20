extends "res://tests/ky_dorms_night_fights.gd"

## Screenshots of Olgra's powers on the dormitory floor, for a look by eye:
## Double Repeat, Chat Overflow and the counter in the hall fight, Ear to the wall in the
## hall once it is won. Run under xvfb-run (not headless) with SHOTS_DIR set;
## XDG_DATA_HOME set to a test directory, as ky_dorms_night_fights.

var shots_dir := ""

func _run() -> void:
	shots_dir = OS.get_environment("SHOTS_DIR")
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Teachers._story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won",
			"storm_cooler_boy", "storm_cooler_out", "storm_split", "storm_dorms_barricade"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	dorms = crater.dorms
	await _end_scenes()
	await _hall_shots()
	await _ear_shot()
	_finish()

func _key(action: String, on: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = on
	Input.parse_input_event(event)

func _tap(action: String) -> void:
	_key(action, true)
	await _frames(1)
	_key(action, false)

func _hall_shots() -> void:
	_floor_flags([])
	await _load()
	await _end_scenes()
	var olgra := world.party_olgra
	# Walk her to the fighters until two are near, then flood the chat.
	var chatted := false
	var countered := false
	var repeated := false
	for i in 60 * 40:
		await _frames(1)
		if ui.scene_playing():
			ui._end_scene(Callable())
			continue
		olgra.health = olgra.max_health
		var foes := _foes([])
		if foes.is_empty():
			break
		var nearest: Node2D = foes[0]
		for foe: Node2D in foes:
			if foe.global_position.distance_to(olgra.global_position) < nearest.global_position.distance_to(olgra.global_position):
				nearest = foe
		if not countered and not OlgraPowers.read_blows(olgra).is_empty() and olgra.counter_wait <= 0.0 and chatted:
			Teachers.press(Vector2.ZERO)
			await _frames(6)
			if not OlgraPowers.read_blows(olgra).is_empty():
				await _tap("glitch_combo")
				await _frames(3)
				countered = olgra.counters > 0
				_check(countered, "the counter lands on a read blow")
				await _shot("olgra_counter")
			continue
		var near := OlgraPowers.chat_targets(get_tree(), olgra.global_position, OlgraFighter.CHAT_RADIUS * 0.7)
		if not chatted and near.size() >= 2:
			Teachers.press(Vector2.ZERO)
			await _tap("glitch_evade")
			await _frames(12)
			chatted = olgra.chat_floods > 0
			_check(chatted, "Chat Overflow (C) reaches two fighters")
			print("Chat Overflow reached %d, broke %d readied blows" % [olgra.chat_reached, olgra.chat_broken])
			await _shot("olgra_chat")
			continue
		if not repeated and nearest.global_position.distance_to(olgra.global_position) <= 22.0:
			Teachers.press(Vector2.ZERO)
			olgra.glitch_meter = OlgraFighter.METER_MAX
			olgra.facing = (nearest.global_position - olgra.global_position).normalized()
			await _tap("attack")
			await _frames(3)
			await _tap("glitch_repeat")
			await _frames(2)
			var echoes := olgra.get_parent().get_children().filter(func(n: Node) -> bool: return n is OlgraPowers.StrikeEcho)
			repeated = olgra.repeats > 0
			_check(repeated, "Double Repeat (Z) after a strike")
			_check(echoes.size() == 2, "it leaves two copies of her")
			await _frames(32)
			await _shot("olgra_repeat")
			continue
		if chatted and countered and repeated:
			break
		if nearest.global_position.distance_to(olgra.global_position) > 22.0:
			Teachers.press(Teachers.toward(world, olgra.global_position, nearest.global_position))
		else:
			Teachers.press(Vector2.ZERO)
	Teachers.press(Vector2.ZERO)
	_check(chatted and countered and repeated, "the three shots of the hall were taken")

func _ear_shot() -> void:
	_floor_flags(_hall_won())
	await _load()
	await _end_scenes()
	var olgra := world.party_olgra
	Input.action_press("glitch_phase")
	_key("glitch_phase", true)
	await _frames(30)
	_check(olgra.listening(), "Olgra listens while G is held")
	var heard: Dictionary = olgra._ear.heard if olgra.listening() else {}
	print("Ear to the wall in %s: %s" % [world.area(olgra.global_position), heard])
	_check(heard.values().any(func(e: Dictionary) -> bool: return int(e["count"]) > 0), "she hears someone behind a door")
	await _shot("olgra_ear")
	Input.action_release("glitch_phase")
	_key("glitch_phase", false)
	await _frames(3)
	_check(not olgra.listening(), "letting go of G ends the listening")

func _shot(label: String) -> void:
	if shots_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(shots_dir)
	image.save_png(shots_dir.path_join(label + ".png"))
	print("shot ", label)
