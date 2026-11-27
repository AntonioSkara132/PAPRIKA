extends Node

## Play the homecoming: starts on Krpa just after the escape, with the story
## flags of tests/phoenix_homecoming_smoke.gd; talk to Veki at the Lasta to fly
## home. Needs a separate XDG_DATA_HOME so the normal save is never touched.
## With HOMECOMING_SHOTS set to a folder, it plays the scenes by itself, saves
## a picture at each step there, and quits.

const Smoke := preload("res://tests/phoenix_homecoming_smoke.gd")

var game: Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The homecoming preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Smoke.set_story_flags()
	game._on_story_travel_requested("transfer_station")
	var shots := OS.get_environment("HOMECOMING_SHOTS")
	if shots.is_empty():
		return
	var ui: GameUI = game.game_ui
	await _frames(10)
	ui._end_scene(Callable())
	(game.world as TransferStationWorld).talk_to_veki()
	ui._end_scene(Callable())
	await _frames(30)
	var steps := ["homecoming", "speech", "shot", "fallen", "offers", "after_offers"]
	for step: String in steps:
		await _frames(50)
		_shoot(shots, step)
		if step == "after_offers":
			var world := game.world as PhoenixWorld
			world.move_player(world._walkable(PhoenixHomecoming.NEEDLE_MALKO + Vector2(-40, -20)))
			await _frames(40)
			_shoot(shots, "needle")
			world.talk_to_veki()
			ui._end_scene(Callable())
			await _frames(40)
			_shoot(shots, "needle_after")
			break
		ui._end_scene(Callable())
	get_tree().quit()

func _shoot(folder: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
