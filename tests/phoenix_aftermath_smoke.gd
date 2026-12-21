extends Node

## After the flagship (PhoenixAftermath), from a save with the boarding over:
##  - the fleet comes home (HOME_LINES at the pad, its figures shown), then the
##    feast in the banquet hall (FEAST_LINES) with Zuckrov's warning; then
##    aftermath_feast_done is saved and Dvornik is in his cell under the arena;
##  - a load after the feast plays nothing and keeps Dvornik there;
##  - Dvornik's three questions, each saved when heard;
##  - the Lasta's door does not fly off yet;
##  - the council chamber's chair plays the plan, with Malko's line on the
##    Admins once Dvornik has told of them; aftermath_plan_done is saved and a
##    load afterwards plays nothing.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	_run.call_deferred()

static func set_flagship_done_flags() -> void:
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	for flag: String in ["fleet_home", "fleet_battle_won", "flagship_hooked", "flagship_hangar_won", "flagship_gun_deck_won",
			"flagship_armoury_won", "flagship_brain_won", "flagship_bridge_won", FlagshipWorld.DONE_FLAG]:
		if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + flag):
			GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_flagship_done_flags()
	game._on_story_travel_requested("phoenix")
	await _frames(10)
	var world := game.world as PhoenixWorld
	if world == null:
		_check(false, "Phoenix opens")
		_finish()
		return
	var after := world.aftermath
	_check(after.started() and after.active(), "the boarding over, the aftermath begins")
	_check(not is_instance_valid(world.party_olgra) and world.party.companions.size() == 2, "Olgra is the President again, not one of the party")
	# The fleet comes home.
	_check(ui.scene_playing() and _said() == PhoenixAftermath.HOME_LINES, "the fleet comes in with Sevina's flagship")
	var malko := _line_of("Malko")
	_check(not malko.is_empty() and malko["focus"] == after.figures["malko"] and (after.figures["malko"] as Node2D).visible, "Malko stands at the pad for his line")
	_check(world.player.global_position.distance_to(world.marker("party_pad")) < 30.0, "the MC is at the pad")
	_check(not _saved("aftermath_feast_done"), "nothing is saved before the feast")
	ui._end_scene(Callable())
	await _frames(4)
	# The feast, and Zuckrov's warning.
	_check(ui.scene_playing() and _said() == PhoenixAftermath.FEAST_LINES, "that night, the feast in the banquet hall")
	_check(world.area() == "banquet_hall", "the party is in the banquet hall (%s)" % world.area())
	var zuckrov := _line_of("Zuckrov")
	_check(not zuckrov.is_empty() and zuckrov["focus"] == after.figures["zuckrov"], "Zuckrov gives the warning in person")
	var olgra := _line_of("Olgra")
	_check(not olgra.is_empty() and olgra["focus"] == after.figures["olgra"], "Olgra answers him, at her own seat")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag(PhoenixAftermath.HOME_FLAG) and _saved("phoenix_aftermath_feast_done"), "the feast is saved")
	_check(not (after.figures["malko"] as Node2D).visible and after.dvornik.visible, "the figures are gone; Dvornik is in his cell")
	_check(PhoenixAftermath.TALKERS.keys().all(func(id: String) -> bool: return (after.talkers[id] as Node2D).visible), "after the feast the Breecians are about the palace to talk to")
	# Talking to them: a new thing each time.
	after.talk("olgra")
	await _frames(2)
	var first := _said()
	ui._end_scene(Callable())
	after.talk("olgra")
	await _frames(2)
	_check(first == PhoenixAftermath.TALK_LINES["olgra"][0] and _said() == PhoenixAftermath.TALK_LINES["olgra"][1] and _line_of("Olgra")["focus"] == after.talkers["olgra"],
		"Olgra in the great hall has something new to say each time")
	ui._end_scene(Callable())
	world.talk_to_donat()
	await _frames(2)
	_check(_said() == PhoenixAftermath.COMPANION_LINES["donat"][0], "Donat has his own words after the feast")
	ui._end_scene(Callable())
	_check(world.area(after.dvornik.global_position) == "under_arena", "his cell is under the arena")
	_check(world.story_status_text().contains("council chamber") and world.story_status_text().contains("Dvornik"), "the status: the council, and Dvornik: %s" % world.story_status_text())
	# A load after the feast: nothing plays again.
	await _load()
	world = game.world as PhoenixWorld
	after = world.aftermath
	await _frames(6)
	_check(not ui.scene_playing() and after.dvornik.visible, "a load after the feast plays nothing; Dvornik is still there")
	# Dvornik's questions.
	after.talk_to_dvornik()
	await _frames(2)
	_check(ui.scene_playing() and _said() == PhoenixAftermath.DVORNIK_FIRST and ui._scene_choices.size() == PhoenixAftermath.DVORNIK_TOPICS.size() + 1,
		"Dvornik in his cell: three questions and a way out")
	ui._end_scene(Callable())
	await _frames(2)
	for topic: String in PhoenixAftermath.DVORNIK_TOPICS:
		after.ask_dvornik(topic)
		await _frames(2)
		_check(ui.scene_playing() and _said() == PhoenixAftermath.DVORNIK_TOPICS[topic][1] and _saved("phoenix_aftermath_heard_" + topic),
			"he tells of %s, and it is saved" % PhoenixAftermath.DVORNIK_TOPICS[topic][0])
		ui._end_scene(Callable())
		await _frames(2)
	_check(world.story_status_text().contains("nothing more"), "with all three heard he has nothing more to tell")
	# The Lasta does not fly off yet.
	world._on_spot("lasta_door")
	await _frames(4)
	_check(game.world == world and not ui.scene_playing(), "the Lasta's door does not fly anywhere yet")
	# The plan in the council chamber.
	world._on_spot("cn_seat_mc")
	await _frames(4)
	var said := _said()
	_check(ui.scene_playing() and said.has(PhoenixAftermath.PLAN_ADMINS_LINE) and said.has(PhoenixAftermath.PLAN_LINES[-1]), "the plan, with Malko's word on the fifty Admins")
	_check(not _line_of("Zuckrov").is_empty() and _line_of("Zuckrov")["focus"] == after.figures["zuckrov"], "Zuckrov at his map")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag(PhoenixAftermath.PLAN_FLAG) and _saved("phoenix_aftermath_plan_done") and not after.active(), "the plan is saved; the aftermath is done")
	_check(world.story_status_text().contains("Engineeria"), "the status: home to Engineeria: %s" % world.story_status_text())
	await _load()
	await _frames(6)
	_check(game.world is PhoenixWorld and not ui.scene_playing(), "a load after the plan plays nothing")
	# The Lasta's door after the plan: Veki asks; "Not yet" stays.
	world = game.world as PhoenixWorld
	world._on_spot("lasta_door")
	await _frames(2)
	_check(ui.scene_playing() and _said() == [PhoenixAftermath.DEPART_ASK] and ui._scene_choices.size() == 2, "Veki asks at the Lasta's door: set off or not yet")
	ui._end_scene(Callable())
	await _frames(4)
	_check(game.world == world, "not yet: still in Phoenix")
	# Setting off: the farewell, saved, and the raid opens.
	world.aftermath.depart()
	await _frames(2)
	_check(ui.scene_playing() and _said() == PhoenixAftermath.DEPART_LINES, "the send-off at the Lasta's pad")
	_check(not _line_of("Olgra").is_empty() and _line_of("Olgra")["focus"] == world.aftermath.figures["olgra"] and not _line_of("A girl from Krpa").is_empty() and _line_of("A girl from Krpa")["focus"] == world.aftermath.figures["kid"], "Olgra and the girl from Krpa are there on the pad")
	ui._end_scene(Callable())
	await _frames(10)
	_check(_saved("phoenix_" + CoyoteRaidWorld.JOURNEY_FLAG) and game.world is CoyoteRaidWorld and (game.world as CoyoteRaidWorld).battle != null, "the journey is saved and the Coyotes attack")
	await _load()
	await _frames(6)
	_check(game.world is CoyoteRaidWorld, "a load on the journey opens the raid again")
	_finish()

# ---------- helpers ----------

func _line_of(speaker: String) -> Dictionary:
	for line: Dictionary in ui._scene_lines:
		if line["speaker"] == speaker:
			return line
	return {}

func _load() -> void:
	game._load_saved_game()
	await _frames(8)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("aftermath: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
