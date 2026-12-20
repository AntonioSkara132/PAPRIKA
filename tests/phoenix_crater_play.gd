extends Node

## Play the crater floors of the KinderYouth school (PhoenixCrater): the storm
## with the yard won, standing at the stairs up to the dormitory floor. Needs a
## separate XDG_DATA_HOME so the normal save is never touched.

const Storm := preload("res://tests/phoenix_storm_smoke.gd")

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The crater preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Storm.set_story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for move: String in ["ball_run", "ball_roll", "shield_link"]:
		GameState.learn_opto_move(move)
	game._on_story_travel_requested("phoenix")
	for i in 4:
		await get_tree().physics_frame
	var world := game.world as PhoenixWorld
	world.move_player(world._walkable(world.marker("kyard_dorms_at")))
	world.refresh_camera()
	# CRATER_START=opto: both pair fights won; the crash scene plays and the
	# player is Opto, in his room, with Štipki on the teachers' floor bridge.
	if OS.get_environment("CRATER_START") == "opto":
		for flag: String in ["storm_floor_dorms", "storm_floor_classes"]:
			GameState.defeated_persistent_enemies.append("phoenix_" + flag)
		world._sync_story()
		world.storm.crater._crash_scene()
	GameState.save_game()
