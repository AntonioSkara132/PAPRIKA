extends Node

## Play the Lenovijan ghetto, on Phoenix: starts on the pad after Opto's
## send-off, with the story flags of tests/phoenix_ghetto_smoke.gd. Walk to the
## checkpoint at the east end of the lower town. Needs a separate
## XDG_DATA_HOME so the normal save is never touched. With GHETTO_SHOTS set to
## a folder, it plays the scenes by itself, saves a picture at each step
## there, and quits.

const Smoke := preload("res://tests/phoenix_ghetto_smoke.gd")

var game: Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The ghetto preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Smoke.set_story_flags()
	game._on_story_travel_requested("phoenix")
	var shots := OS.get_environment("GHETTO_SHOTS")
	if shots.is_empty():
		return
	var ui: GameUI = game.game_ui
	await _frames(10)
	ui._end_scene(Callable())
	var world := game.world as PhoenixWorld
	world.move_player(PhoenixGhetto.CHECKPOINT_STOP + Vector2(6, 0))
	await _frames(40)
	_shoot(shots, "checkpoint")
	ui._end_scene(Callable())
	world.move_player(world._walkable(world.marker("bank_path")))
	await _frames(30)
	_shoot(shots, "bank_path")
	world.move_player(world.marker("ridge_west"))
	world._on_spot("ridge_west")
	await _frames(30)
	ui._end_scene(Callable())
	await _frames(20)
	_shoot(shots, "ridge_rising")
	ui._end_scene(Callable())
	await _frames(30)
	_shoot(shots, "ridge")
	world.move_player(world.marker("wall_of_names"))
	await _frames(120)
	_shoot(shots, "wall_of_names")
	world._on_spot("soup_kitchen")
	ui._end_scene(Callable())
	world.move_player(world.marker("tent_school"))
	await _frames(120)
	_shoot(shots, "tent_school")
	world.move_player(world.marker("shack_entrance_at"))
	await _frames(120)
	_shoot(shots, "shack_outside")
	world._on_spot("shack_entrance")
	await _frames(40)
	_shoot(shots, "shack_scene")
	for i in 4:
		ui.advance_scene()
	await _frames(10)
	_shoot(shots, "shack_mother")
	ui._end_scene(Callable())
	await _frames(20)
	_shoot(shots, "shack")
	world._on_spot("shack_door")
	world.move_player(world._walkable(PhoenixHomecoming.NEEDLE_MALKO + Vector2(-40, -20)))
	await _frames(40)
	world.talk_to_veki()
	await _frames(30)
	_shoot(shots, "veki_ask")
	ui._end_scene(Callable())
	await _frames(40)
	_shoot(shots, "needle_lifts")
	await _frames(200)
	ui._end_scene(Callable())
	await _frames(20)
	_shoot(shots, "veki_gone")
	get_tree().quit()

func _shoot(folder: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
