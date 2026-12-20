extends Node

## Play the confrontation on Phoenix: starts back from Ledomat in the great hall
## at the foot of the stairs, with the story flags of
## tests/phoenix_confrontation_smoke.gd. Needs a separate XDG_DATA_HOME so the
## normal save is never touched. With CONFRONT_SHOTS set to a folder, it plays
## the scene and the fight by itself, saves a picture at each step there, and quits.

const Smoke := preload("res://tests/phoenix_confrontation_smoke.gd")

var game: Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The confrontation preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Smoke.set_story_flags()
	game._on_story_travel_requested("phoenix")
	var shots := OS.get_environment("CONFRONT_SHOTS")
	if shots.is_empty():
		await _frames(20)
		(game.world as PhoenixWorld).move_player(Smoke.HALL_STAIRS_AT)
		return
	var ui: GameUI = game.game_ui
	await _frames(20)
	var world := game.world as PhoenixWorld
	world.move_player(Smoke.HALL_STAIRS_AT)
	await _frames(3)
	world._on_spot("hall_stairs")
	await _frames(30)
	_shoot(shots, "1_scene")
	for i in 8:
		ui.advance_scene()
	await _frames(10)
	_shoot(shots, "2_offer")
	ui._end_scene(Callable())
	await _frames(40)
	_shoot(shots, "3_fight_start")
	var conf := world.confrontation
	var malko := conf.fighters[0] as KudMalko
	var bojko := conf.fighters[1] as KudBojko
	var stipki := conf.fighters[2] as KudStipki
	var mc := world.player
	for f in conf.fighters:
		f.frozen = true
	mc.global_position = world._walkable(world.marker("upper_mc"))
	malko.frozen = false
	malko.global_position = world._walkable(mc.global_position + Vector2(-70, 0))
	malko.start_wall(mc.global_position)
	await _frames(20)
	_shoot(shots, "4_wall_warning")
	await _frames(40)
	_shoot(shots, "5_wall_up")
	malko.cancel_special()
	malko.frozen = true
	malko.start_trees(mc.global_position)
	malko.frozen = false
	await _frames(20)
	_shoot(shots, "6_tree_throw")
	malko.cancel_special()
	malko.global_position = world._walkable(mc.global_position + Vector2(-50, -20))
	malko.start_jump(mc.global_position)
	await _frames(15)
	_shoot(shots, "7_jump_warning")
	malko.cancel_special()
	malko.frozen = true
	bojko.frozen = false
	bojko.global_position = world._walkable(mc.global_position + Vector2(-30, 0))
	bojko.start_plant()
	await _frames(15)
	_shoot(shots, "8_plant_warning")
	await _frames(40)
	_shoot(shots, "9_plant_ring")
	bojko.cancel_special()
	bojko.global_position = world._walkable(mc.global_position + Vector2(-110, 0))
	bojko.start_wings(mc.global_position)
	await _frames(20)
	_shoot(shots, "10_wings_warning")
	await _frames(50)
	_shoot(shots, "11_wings_glide")
	bojko.cancel_special()
	bojko.frozen = true
	stipki.frozen = false
	stipki.global_position = world._walkable(mc.global_position + Vector2(90, 0))
	stipki.start_raise(world._walkable(mc.global_position + Vector2(140, 0)))
	await _frames(70)
	_shoot(shots, "12_raised_ground")
	stipki.cancel_special()
	stipki.start_bura(mc.global_position)
	await _frames(60)
	_shoot(shots, "13_bura")
	stipki.cancel_special()
	stipki.global_position = world._walkable(world.marker("council_table") + Vector2(30, 40))
	mc.global_position = world._walkable(world.marker("council_table") + Vector2(0, 30))
	stipki.start_hop(mc.global_position)
	await _frames(70)
	_shoot(shots, "14_perched")
	stipki.cancel_special()
	for f in conf.fighters:
		f.frozen = false
		f.cancel_special()
	mc.global_position = world._walkable(world.marker("upper_mc"))
	GameState.restore_health()
	await _frames(240)
	_shoot(shots, "15_fight")
	mc.take_damage(9999, malko.global_position)
	await _frames(20)
	_shoot(shots, "16_knockout")
	ui._end_scene(Callable())
	await _frames(70)
	_shoot(shots, "17_cell")
	ui._end_scene(Callable())
	await _frames(20)
	_shoot(shots, "18_cell_clear")
	get_tree().quit()

func _shoot(folder: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
