extends Node

## The Bjelko flashback: from Ambar after Julius into the dream, the bar and
## its clues, the chase with the velvet dust (losing it, then Davor's jump),
## the questions, the photo, the amends with Davor, and waking on Ambar. Also:
## no saving and no attacks in the dream, and a load goes back to Ambar and
## starts the dream again.

var game: Node
var world: FlashbackWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "flashback tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
			"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["julius_met", "market_won", "eastgate_won", "farm_won", "luster_won", "yard_won", "palace_entered", "hall_won", "pjeskers_won",
			"cena_won", "ballroom_met", "ballroom_won", "nikola_thrown", "nikola_half", "nikola_beaten", "julius_erased"]:
		GameState.defeated_persistent_enemies.append("ambar_" + flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("ambar")
	for i in 3:
		await get_tree().process_frame
	var ambar := game.world as AmbarWorld
	_check(ambar != null, "the game starts on Ambar after Julius")
	ambar.capture_player_position()
	_check(GameState.save_game(), "saving on Ambar after Julius")
	_check(await _until(func() -> bool: return _scene_texts().contains("market tips over"), 60), "a load after Julius makes the MC pass out")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return game.world is FlashbackWorld, 60), "and the dream starts")
	world = game.world as FlashbackWorld
	if world == null:
		_finish()
		return
	_check(GameState.current_planet == "ambar", "the planet is still Ambar in the dream")
	_check(world.player.get("_costume_texture_path") == FlashbackWorld.BJELKO and not world.player.get("_brine_eye").visible, "the player is in the young man's body, with grey eyes")
	_check(world.skiff != null and world.poster != null and world.get_node_or_null("PhotoFrame") == null, "the skiff on the pad, the beer poster for the TV, no photo yet")
	_check(await _until(func() -> bool: return _scene_texts().contains("I'm your uncle"), 60), "Davor gives the cover story on the pad")
	ui._end_scene(Callable())
	await _frames(2)
	var save_before := FileAccess.get_file_as_string(GameState.SAVE_PATH)
	await _press("quick_save")
	await _frames(2)
	_check(FileAccess.get_file_as_string(GameState.SAVE_PATH) == save_before, "F5 does not save in the dream")
	var health := GameState.health
	_check(world.actors_root.get_children().filter(func(n: Node) -> bool: return n.has_meta("drinker")).size() == FlashbackWorld.DRINKERS.size(), "outlaws drink at the other tables")
	# Space is Bjelko's jump: no attack, and he lands on open ground ahead.
	var before := world.player.global_position
	world.player.facing = Vector2.LEFT
	await _press("attack")
	await _frames(2)
	_check(world.leaping() and GameState.health == health, "Space is a jump in the dream, not an attack")
	_check(await _until(func() -> bool: return not world.leaping(), 60) and world.player.global_position.distance_to(before) > 30.0 \
			and world.tiled_loader.is_walkable_position(world.player.global_position), "he lands on open ground ahead")

	world.talk_to_davor()
	_check(_scene_texts().contains("locked from the inside") and _scene_texts().contains("Not one window broken"), "Davor tells the case: the locked door and the whole windows")
	ui._end_scene(Callable())
	world._use_door("bar_door")
	await _frames(2)
	_check(world.in_room() and world.location_title() == "SMOKVA · THE BAR, 22 YEARS AGO", "into the bar, years ago")
	_check(world.step == "bar", "walking into the bar starts the questions, before Krešo")
	_check(world.tiled_loader.is_walkable_position(world.kreso.get_interaction_position()) and world.kreso.get_interaction_position().distance_to(world.kreso.position) > 20.0, "Krešo is talked to from in front of his counter, where the player can stand")
	world.player.global_position = world.kreso.get_interaction_position()
	world.player._update_nearest_interactable()
	_check(world.player.get("_current_interactable") == world.kreso, "standing at the counter, E reaches Krešo")
	world.player.global_position = world.man.position + Vector2(-14, 0)
	world.player._update_nearest_interactable()
	_check(world.player.get("_current_interactable") == world.man, "beside his table, E reaches the man in the corner")
	world.talk_to_kreso()
	_check(_scene_texts().contains("The kid's my nephew. I'm showing him the Sea."), "Davor's cover at the counter")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.clues.has("kreso") and _scene_texts().contains("purple"), "Krešo talks about velvet")
	ui._end_scene(Callable())
	world.talk_to_man()
	_check(not _scene_texts().contains("velvet"), "before the clue the man in the corner is only a drinker")
	ui._end_scene(Callable())
	world.talk_to_regular("smuggler")
	_check(_scene_texts().contains("heard nothing") and not _scene_texts().contains("smuggl"), "the man in leather tells about the guards, and admits nothing")
	ui._end_scene(Callable())
	world.talk_to_regular("pirate")
	_check(_scene_texts().contains("left hand"), "the scarred man tells about the purple hand")
	ui._end_scene(Callable())
	world.talk_to_man()
	_check(_scene_texts().contains("colour of velvet"), "now the velvet at his hair edge shows")
	_choose("Ask him to show his left hand")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.step == "chase", 30), "he throws the dust and runs")
	_check(not world.in_room(), "the chase is outside")

	# Standing still: the dust comes, he gets away, and the chase starts again.
	_check(await _until(func() -> bool: return world.step == "lost", 900), "standing still, he gets away")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.step == "chase", 30), "and the dream starts the chase again")
	_check(await _until(func() -> bool: return world._clouds.size() > 0, 300), "he leaves clouds of dust behind him")
	var cloud: Node2D = world._clouds[0]
	_check(world.movement_factor(cloud.position) < 0.6 and world.movement_factor(Vector2(900, 50)) == 1.0, "the dust slows whoever is in it")
	# A jump is not slowed by the dust.
	world.player.global_position = cloud.position + Vector2(-20, 0)
	world.player.facing = Vector2.RIGHT
	var start_at := world.player.global_position
	if world.try_leap():
		var length := world._leap_to.distance_to(start_at)
		await _frames(8)
		var expected := length * (8.0 / Engine.physics_ticks_per_second) / FlashbackWorld.LEAP_SECONDS
		_check(world.player.global_position.distance_to(start_at) >= expected * 0.8, "a jump carries him through the dust at full speed")
	await _until(func() -> bool: return not world.leaping(), 60)
	# Keeping up: walked along behind him, Davor jumps onto the ramp.
	var jumped := false
	for i in 1200:
		if world.step != "chase":
			jumped = true
			break
		world.player.global_position = world.man.position + Vector2(40, 0).rotated(0.0)
		await get_tree().physics_frame
	_check(jumped and await _until(func() -> bool: return world.step == "caught", 120), "keeping up, Davor jumps onto the ramp")
	_check(_scene_texts().contains("Going somewhere?"), "and blocks it")
	ui._end_scene(Callable())
	world.player.global_position = world.man.position
	_check(await _until(func() -> bool: return _scene_texts().contains("I didn't do anything"), 60), "caught, he says he did nothing")
	_check(_scene_texts().contains("Velvet Pups") and _scene_texts().contains("see what it does to people"), "then that the Velvet Pups tested the dust on him")
	ui._end_scene(Callable())
	_check(world.step == "photo" and world.in_room(), "back to the bar")
	world.talk_to_kreso()
	_check(_scene_texts().contains("If you don't pay your bills again, this goes on the wall"), "Krešo takes the photo over the tab")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.step == "amends" and world.player.get("_costume_texture_path") == "" and not world.kreso.visible, "the bar empties and the MC is himself again")
	world.talk_to_davor()
	_choose("\"I'm sorry. I was right there, and I couldn't help you.\"")
	_check(_scene_texts().contains("That's on him, not on you"), "the MC tells Davor he is sorry")
	ui._end_scene(Callable())
	await _frames(2)
	_check(_scene_texts().contains("We have a job to do") and _scene_texts().contains("people to protect"), "Davor: there is a job to do and people to protect")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("Wake up, you idiot"), 60), "Donat wakes him")
	_check(world.on_lasta() and world.location_title() == "LASTA · LOWER DECK, IN FLIGHT", "on the Lasta's lower deck")
	_check(_scene_texts().contains("Course is set for Breecia"), "Veki: they are flying to Breecia")
	_check(world.crew.size() == 3 and world.player.get("_costume_texture_path") == "", "Donat, Opto and Veki are there, and the MC is himself")
	ui._end_scene(Callable())
	_check(GameState.defeated_persistent_enemies.has(FlashbackWorld.DONE_FLAG), "the dream is recorded as done")
	_check(not world.can_leap(), "awake, the MC does not have the young man's jump")
	world.talk_to_crew("veki")
	_check(_scene_texts().contains("We're close"), "talked to again, Veki says they are close to Breecia")
	_check(_scene_texts().contains("warship") and _scene_texts().contains("stand by to be boarded"), "a Breecian warship stops the Lasta and wants to board")
	_choose("Answer the warship")
	_check(await _until(func() -> bool: return game.world is PhoenixWorld, 60), "answering it takes the party to Phoenix")
	_check(await _until(func() -> bool: return (game.world as PhoenixWorld).area() == "warship_bridge", 30), "onto the warship's bridge")
	_check(GameState.current_planet == "phoenix" and GameState.current_area == "exterior", "the planet is now Phoenix")
	_finish()

## Presses `action` and waits until the game has handled it: parsed input
## arrives on the next process frame, not the next physics frame.
func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame

func _choose(label: String) -> void:
	for choice: Dictionary in ui._scene_choices:
		if String(choice["label"]) == label:
			ui._end_scene(choice["action"])
			return
	_check(false, "choice not offered: " + label)

func _scene_texts() -> String:
	var texts := ""
	for line: Dictionary in ui._scene_lines:
		texts += String(line["text"]) + "\n"
	return texts

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Flashback smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
