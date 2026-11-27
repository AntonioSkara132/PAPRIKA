extends Node

## Play Skrapa from the cutaway: the story flags of tests/phoenix_confrontation_smoke.gd, then the
## MC is jailed under the arena (PhoenixConfrontation.jail), the waking scene runs and the story
## cuts away to Veki on Skrapa. Needs a separate XDG_DATA_HOME so the normal save is never
## touched. With SKRAPA_SHOTS set to a folder, it plays the visit by itself, saves a picture at
## each step there, and quits.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")

var game: Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	var target := ProjectSettings.globalize_path(GameState.SAVE_PATH)
	if data_home.is_empty() or not target.begins_with(data_home + "/") or target.begins_with(OS.get_environment("HOME") + "/.local/share/godot/"):
		push_error("The Skrapa preview needs a separate XDG_DATA_HOME. Normal saves were not changed.")
		get_tree().quit(1)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	Confrontation.set_story_flags()
	game._on_story_travel_requested("phoenix")
	await _frames(20)
	var phoenix := game.world as PhoenixWorld
	phoenix.confrontation.jail()
	var shots := OS.get_environment("SKRAPA_SHOTS")
	if shots.is_empty():
		return
	var ui: GameUI = game.game_ui
	await _frames(30)
	_shoot(shots, "00_cell")
	ui._end_scene(Callable())
	await _frames(30)
	_shoot(shots, "01_cutaway")
	ui._end_scene(Callable())
	await _frames(60)
	var world := game.world as SkrapaWorld
	_shoot(shots, "02_arrival_scene")
	ui._end_scene(Callable())
	await _frames(40)
	_shoot(shots, "03_arrival")
	# Halfway up the path, the fog thinning.
	world.veki.place(world.marker("arrival").lerp(world.marker("gate"), 0.55))
	await _frames(90)
	_shoot(shots, "04_fog_thinning")
	world.veki.place(world.marker("gate") + Vector2(10, 10))
	await _frames(40)
	_shoot(shots, "05_gate_talk")
	ui.advance_scene()
	ui.advance_scene()
	ui.advance_scene()
	await _frames(10)
	_shoot(shots, "06_gate_talk_answer")
	ui._end_scene(Callable())
	await _frames(60)
	_shoot(shots, "07_after_talk_from_gate")
	# Inside the palisade: the cones are lit, the guards talk.
	world._grace = 999.0
	world.veki.place(Vector2(600, 456))
	await _frames(60)
	_shoot(shots, "08_inside_talk")
	world.veki.place(Vector2(420, 460))
	await _frames(40)
	_shoot(shots, "09_yard_cones")
	var hg := world.guard("hall_guard")
	hg._clock = 2.8
	hg.facing = hg.facing_at(2.8)
	world.veki.place(hg.global_position + Vector2(60, 4))
	world._grace = 0.0
	for i in 20:
		await get_tree().physics_frame
	_shoot(shots, "10_seen")
	for i in 40:
		await get_tree().physics_frame
	_shoot(shots, "11_caught_scene")
	ui._end_scene(Callable())
	await _frames(30)
	world._grace = 999.0
	# Locked doors, then the hall.
	world.veki.place(world.marker("dorm_door"))
	await _frames(20)
	world.use_spot("dorm_door")
	await _frames(8)
	_shoot(shots, "12_dorm_locked")
	ui._end_scene(Callable())
	world.veki.place(world.marker("hall_door"))
	world.use_spot("hall_door")
	await _frames(40)
	_shoot(shots, "13_hall")
	var n := 14
	for id in ["look_slogans", "look_portrait", "look_lesson", "dorm_key"]:
		world.veki.place(world.marker(id))
		await _frames(30)
		world.use_spot(id)
		await _frames(8)
		_shoot(shots, "%02d_%s" % [n, id])
		n += 1
		ui._end_scene(Callable())
	await _frames(20)
	_shoot(shots, "18_key_taken")
	world.use_spot("hall_in")
	world.veki.place(world.marker("dorm_door"))
	world.use_spot("dorm_door")
	await _frames(40)
	_shoot(shots, "19_dorm")
	n = 20
	for id in ["dorm_cots", "dorm_wall", "dorm_luka", "look_struggle", "dorm_quiet", "records_key"]:
		world.veki.place(world.marker(id))
		await _frames(30)
		world.use_spot(id)
		await _frames(8)
		_shoot(shots, "%02d_%s" % [n, id])
		n += 1
		ui._end_scene(Callable())
	world.use_spot("dorm_in")
	world.veki.place(world.marker("shed_door"))
	world.use_spot("shed_door")
	await _frames(40)
	_shoot(shots, "26_store")
	n = 27
	for id in ["look_racks", "look_targets", "look_drill"]:
		world.veki.place(world.marker(id))
		await _frames(30)
		world.use_spot(id)
		await _frames(8)
		_shoot(shots, "%02d_%s" % [n, id])
		n += 1
		ui._end_scene(Callable())
	world.use_spot("shed_in")
	world.veki.place(world.marker("records_door"))
	world.use_spot("records_door")
	await _frames(40)
	_shoot(shots, "30_records_room")
	world.veki.place(world.marker("look_ledger"))
	await _frames(20)
	world.use_spot("look_ledger")
	await _frames(8)
	_shoot(shots, "31_ledger")
	ui._end_scene(Callable())
	world.veki.place(world.marker("letters"))
	await _frames(20)
	world.use_spot("letters")
	ui.advance_scene()
	ui.advance_scene()
	await _frames(8)
	_shoot(shots, "32_luka_letter")
	ui._end_scene(Callable())
	await _frames(20)
	world.veki.place(world.marker("files"))
	await _frames(20)
	world.use_spot("files")
	ui.advance_scene()
	await _frames(8)
	_shoot(shots, "33_closing_order")
	ui._end_scene(Callable())
	await _frames(10)
	_shoot(shots, "34_alarm_scene")
	ui._end_scene(Callable())
	await _frames(40)
	_shoot(shots, "35_chase_start")
	for i in 150:
		await get_tree().physics_frame
	_shoot(shots, "36_chase_run")
	world.veki.place(world.marker("needle") - Vector2(60, 20))
	for i in 20:
		await get_tree().physics_frame
	if not ui.scene_playing():
		world._take_off_scene()
		await _frames(4)
	_shoot(shots, "37_take_off_scene")
	ui._end_scene(Callable())
	await _frames(70)
	_shoot(shots, "38_take_off_rising")
	await _frames(240)
	_shoot(shots, "39_take_off_gone")
	# The escape: the Needle against the three escorts.
	# The take-off tween runs in real time; frames under xvfb can run much faster than that.
	for i in 40:
		if world.ship_battle != null:
			break
		await get_tree().create_timer(0.25).timeout
	var battle := world.ship_battle as NeedleEscape
	if battle == null:
		push_error("The escape battle did not open after the take-off.")
		get_tree().quit(1)
		return
	await _frames(30)
	_shoot(shots, "40_escape_start")
	battle.player.heading = (battle.target().position - battle.player.position).angle()
	battle.fire_cannons()
	await _frames(12)
	_shoot(shots, "41_escape_cannons")
	battle.dodge(-1.0)
	await _frames(8)
	_shoot(shots, "42_escape_dodge")
	await _frames(240)
	_shoot(shots, "43_escape_dynamite")
	for e: Dictionary in battle.escorts:
		battle._damage(e["ship"], 999)
	await _frames(20)
	_shoot(shots, "44_escape_won")
	await _frames(200)
	_shoot(shots, "45_escape_after_scene")
	get_tree().quit()

func _shoot(folder: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
