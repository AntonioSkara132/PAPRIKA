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
		source = OS.get_environment("HOME") + "/.local/share/godot/app_userdata/Paprika/paprika_save.json"
	var normal_folder := OS.get_environment("HOME") + "/.local/share/godot/app_userdata/Paprika/"
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.simplify_path() == source.simplify_path() or target.begins_with(normal_folder):
		push_error("Preparation preview requires a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	# Never reseed an existing playtest. F9 and subsequent launches retain progress.
	if FileAccess.file_exists(target):
		game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		add_child(game)
		await get_tree().process_frame
		if game._load_saved_game():
			print("Loaded existing preparation save: ", target)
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
	for flag: String in ["greeted", "arrived", "parade_done", "gregorio_met", "dinner_done", "kids_asked"]:
		var full := PhoenixWorld.FLAG_PREFIX + flag
		if not GameState.defeated_persistent_enemies.has(full):
			GameState.defeated_persistent_enemies.append(full)
	# No training moves or rewards are pre-awarded. The Dvornik flag above is
	# an earlier chapter prerequisite, independently of the new training bonus.
	GameState.become_brine()
	game._on_story_travel_requested("phoenix")
	for i in 3:
		await get_tree().process_frame
	game.game_ui.cancel_scene()
	var world := game.world as PhoenixWorld
	if world != null:
		world.move_player(world._walkable(world.marker("veki_post") + Vector2(0, 24)))
		world.capture_player_position()
		if GameState.save_game():
			print("Separate preparation save created: ", target)
		else:
			push_error("Could not create the separate preparation save.")
	GameState.notify(notice)
