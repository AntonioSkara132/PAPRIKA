extends Node

## Preview only: copies a normal save into isolated storage, never writes the source.
## PAPRIKA_PREVIEW_SOURCE can select another source save. With no usable source,
## the window explicitly reports that it is using a fresh-game fallback.
var game: Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	var source := OS.get_environment("PAPRIKA_PREVIEW_SOURCE")
	if source.is_empty():
		source = OS.get_environment("HOME") + "/.local/share/paprika-preparation-preview/godot/app_userdata/Paprika/paprika_save.json"
		if not FileAccess.file_exists(source):
			source = OS.get_environment("HOME") + "/.local/share/godot/app_userdata/Paprika/paprika_save.json"
	var normal_folder := OS.get_environment("HOME") + "/.local/share/godot/app_userdata/Paprika/"
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.simplify_path() == source.simplify_path() or target.begins_with(normal_folder):
		push_error("Transfer-station preview requires a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	# Never reseed an existing playtest. F9 and subsequent launches retain progress.
	if FileAccess.file_exists(target):
		game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		add_child(game)
		await get_tree().process_frame
		if game._load_saved_game():
			print("Loaded existing transfer-station save: ", target)
			GameState.notify("Loaded your separate playtest save. Progress and equipment retained.")
		else:
			push_error("Existing playtest save could not be loaded; it was not overwritten.")
			get_tree().quit(1)
		return
	var copied := false
	if FileAccess.file_exists(source):
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		copied = DirAccess.copy_absolute(source, target) == OK
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	var loaded := copied and GameState.load_game()
	var notice := "Preview loaded a copy of your save; equipment, inventory and earned health retained." if loaded else "PREVIEW FALLBACK: no usable source save. Starting with fresh-game equipment and health."
	print(notice)
	for flag: String in [GameState.PASSAGE_FLAG, GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			GameState.BAVARIN_UNLOCK_FLAG, GameState.SKAMP_UNLOCK_FLAG, GameState.AMBAR_UNLOCK_FLAG, "smokva_donat_joined", "skamp_opto_joined",
			"smokva_dvornik_beaten", "rock77_done", "ambar_julius_erased", "ambar_dream_done"]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in SkoljkaWorld.FLAGS:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["greeted", "arrived", "parade_done", "gregorio_met", "dinner_done", "kids_asked", "donat_left", "trained", "lasta_refitted", "mission_briefed"]:
		var full := PhoenixWorld.FLAG_PREFIX + flag
		if not GameState.defeated_persistent_enemies.has(full):
			GameState.defeated_persistent_enemies.append(full)
	# This preview begins after the approved training. Existing rewards remain once-only.
	GameState.become_brine()
	GameState.complete_phoenix_training()
	for move in ["ground_trap","ground_wall"]: GameState.learn_glitch_move(move)
	for move in ["ball_run","ball_roll","shield_link"]: GameState.learn_opto_move(move)
	if not GameState.defeated_persistent_enemies.has(ShipBattle.HOOK_FLAG): GameState.defeated_persistent_enemies.append(ShipBattle.HOOK_FLAG)
	game._on_story_travel_requested("transfer_station")
	for i in 3:
		await get_tree().process_frame
	var world := game.world as TransferStationWorld
	if world != null:
		world.move_player(world.marker("arrival"))
		world.capture_player_position()
		if GameState.save_game():
			print("Separate transfer-station save created: ", target)
		else:
			push_error("Could not create the separate transfer-station save.")
	GameState.notify(notice)
