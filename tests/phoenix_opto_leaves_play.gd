extends Node

## Play Opto leaving, on Phoenix: starts the morning after Malko's offer to
## Veki (the breakfast in the council room), with the story flags of
## tests/phoenix_opto_leaves_smoke.gd. Needs a separate XDG_DATA_HOME so the
## normal save is never touched. With OPTO_SHOTS set to a folder, it plays the
## scenes by itself, saves a picture at each step there, and quits.

const Smoke := preload("res://tests/phoenix_opto_leaves_smoke.gd")

var game: Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The Opto preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Smoke.set_story_flags()
	game._on_story_travel_requested("phoenix")
	var shots := OS.get_environment("OPTO_SHOTS")
	if shots.is_empty():
		return
	var ui: GameUI = game.game_ui
	var world: PhoenixWorld
	await _frames(20)
	world = game.world as PhoenixWorld
	_shoot(shots, "1_breakfast")
	for i in 5:
		ui.advance_scene()
	await _frames(10)
	_shoot(shots, "2_breakfast_opto")
	ui._end_scene(Callable())
	await _frames(40)
	_shoot(shots, "3_send_off")
	for i in 3:
		ui.advance_scene()
	await _frames(10)
	_shoot(shots, "4_goodbye")
	ui._end_scene(Callable())
	await _frames(70)
	_shoot(shots, "5_boarding")
	await _frames(100)
	_shoot(shots, "6_driving")
	await _frames(300)
	world.move_player(world._walkable(Vector2(1216, 462)))
	_shoot(shots, "7_avenue")
	await _frames(400)
	_shoot(shots, "8_gate")
	world.move_player(world._walkable(PhoenixOptoLeaves.GATE_STOP))
	await _frames(30)
	_shoot(shots, "9_turned_back")
	ui._end_scene(Callable())
	await _frames(20)
	_shoot(shots, "10_after")
	get_tree().quit()

func _shoot(folder: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
