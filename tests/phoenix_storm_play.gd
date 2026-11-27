extends Node

## Play the storm on the KinderYouth school (PhoenixStorm), from the shack after
## Olgra's story: the story flags of tests/phoenix_storm_smoke.gd. Needs a
## separate XDG_DATA_HOME so the normal save is never touched.

const Storm := preload("res://tests/phoenix_storm_smoke.gd")

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The storm preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Storm.set_story_flags()
	game._on_story_travel_requested("phoenix")
