extends Node

## Opens Ledomat in a window to play Donat's part. Uses only the save in an
## isolated XDG_DATA_HOME: an existing playtest save there is loaded, otherwise
## a fresh game travels straight to Ledomat. The normal save is never touched.
var game: Node

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("Ledomat play needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	if FileAccess.file_exists(target) and game._load_saved_game() and game.world is LedomatWorld:
		return
	if not GameState.defeated_persistent_enemies.has(GameState.LEDOMAT_UNLOCK_FLAG):
		GameState.defeated_persistent_enemies.append(GameState.LEDOMAT_UNLOCK_FLAG)
	game._on_story_travel_requested("ledomat")
