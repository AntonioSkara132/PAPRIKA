extends Node

## Opto leaves on Phoenix (PhoenixOptoLeaves), after the homecoming and before
## the Lenovijan ghetto: breakfast in the council room, the send-off on the
## palace square, the carriage up the quarry road to the gate, and the palace
## that says nothing. Saves load back into each step.

const Homecoming := preload("res://tests/phoenix_homecoming_smoke.gd")

var game: Node
var world: PhoenixWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the Opto test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_story_flags()
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the test starts on Phoenix the morning after Malko's offer to Veki")
	if world == null:
		_finish()
		return
	var leaves := world.opto_leaves
	_check(leaves.active() and not world.ghetto.active(), "Opto's chapter is on, and the ghetto's is not yet")

	# 1. Breakfast in the council room.
	await _frames(3)
	_check(world.area() == "palace_upper", "the story starts in the council room")
	_check(_scene_texts().contains("a place in the new KinderYouth home"), "Gregorio announces the place")
	_check(_scene_texts().contains("a school for the gifted") or _scene_texts().contains("A school for the gifted"), "the school for the gifted")
	_check(_scene_texts().contains("Is it too good to be true?"), "Opto is half proud and half unsure")
	_check(world.gregorio.visible and world.party_opto != null and is_instance_valid(world.party_opto), "Gregorio and Opto are there")
	_check(world.story_status_text().contains("breakfast"), "the status names the breakfast")
	var loader := world.tiled_loader
	var before_path := loader.get_walk_path(PhoenixOptoLeaves.TURNED_BACK_TO, Vector2(1260, 380))
	_check(not before_path.is_empty(), "the quarry road is open before the send-off")
	_check(not leaves.gate.visible and not leaves.stipki.visible and not leaves.carriage.visible, "no gate, no Štipki and no carriage yet")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("opto_announced"), "the announcement is a flag")
	_check(_saved_flag("phoenix_opto_announced"), "the announcement is saved")
	_check(ui.scene_playing() and _scene_texts().contains("a closed black carriage"), "the send-off follows at noon")

	# 2. A save at the send-off loads back into it.
	_check(GameState.save_game() and game._load_saved_game(), "save and load at the send-off")
	await _frames(4)
	world = game.world as PhoenixWorld
	leaves = world.opto_leaves
	_check(ui.scene_playing() and _scene_texts().contains("a closed black carriage"), "the load plays the send-off again")
	_check(not world.has_flag("opto_left") and is_instance_valid(world.party_opto), "Opto is still in the party")
	_check(leaves.stipki.visible and leaves.stipki.global_position.distance_to(PhoenixOptoLeaves.STIPKI_AT) < 2.0, "Štipki waits by the carriage himself")
	_check(leaves.carriage.visible and leaves.carriage.global_position.distance_to(PhoenixOptoLeaves.CARRIAGE_FEET) < 2.0, "the black carriage waits on the square")
	_check(world.gregorio.visible and world.gregorio.global_position.distance_to(PhoenixOptoLeaves.GREGORIO_AT) < 2.0, "Gregorio stands by Opto")
	_check(world.party_opto.global_position.distance_to(PhoenixOptoLeaves.OPTO_AT) < 24.0 and world.area() == "city", "Opto is on the steps with the MC")
	_check(world.story_status_text().contains("Noon on the palace square"), "the status names the send-off")
	_check(_scene_texts().contains("It's a school, not a prison. I'll write.") and _scene_texts().contains("All the MC can do is see him off"), "Opto's goodbye, and the MC can only see him off")
	_check(_scene_texts().contains("rests a hand on Opto's shoulder"), "Gregorio's hand is on Opto's shoulder")
	_check(not world.tiled_loader.get_walk_path(PhoenixOptoLeaves.TURNED_BACK_TO, Vector2(1260, 380)).is_empty(), "the road is still open")

	# 3. Opto gets in; he leaves the party; the carriage drives off.
	ui._end_scene(Callable())
	await _frames(20)
	_check(not world.has_flag("opto_left") and is_instance_valid(world.party_opto), "Opto walks to the carriage first")
	_check(await _until(func() -> bool: return world.has_flag("opto_left"), 400), "Opto gets in and the send-off is a flag")
	await _frames(2)
	_check(not is_instance_valid(world.party_opto) and world.party.companions.is_empty() and world.party_olgra == null, "Opto left the party, and Olgra is at the palace, so the MC is alone")
	_check(not leaves.stipki.visible, "Štipki is on the box")
	_check(leaves.driving() and leaves.carriage.visible, "the carriage is driving")
	_check(not world.gregorio.global_position.distance_to(PhoenixOptoLeaves.GREGORIO_AT) < 4.0 and world.area(world.gregorio.global_position) == "palace_upper", "Gregorio is back in the palace")
	_check(_saved_flag("phoenix_opto_left"), "the send-off is saved")
	_check(world.story_status_text().contains("Opto has gone") and world.story_status_text().contains("checkpoint bridge") and world.ghetto.active(), "the status points to the ghetto next")
	_check(not loader.is_walkable_position(Vector2(1254, 416)), "the quarry gate is shut")
	_check(leaves.gate.visible or leaves.driving(), "the gate stands across the road")
	var start := leaves.carriage.global_position
	await _frames(120)
	_check(leaves.carriage.global_position.x > start.x + 20.0, "the carriage drives east along the avenue")
	# A load in the middle of the drive: Opto is gone, the carriage is gone, the gate is shut.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load while the carriage drives")
	await _frames(4)
	world = game.world as PhoenixWorld
	leaves = world.opto_leaves
	loader = world.tiled_loader
	_check(not ui.scene_playing(), "no scene replays after the send-off")
	_check(not is_instance_valid(world.party_opto) and world.party.companions.is_empty() and world.party_olgra == null, "Opto is still gone after a load, and Olgra stays at the palace")
	_check(not leaves.carriage.visible and not leaves.stipki.visible and not leaves.driving(), "the carriage is gone after a load")
	_check(leaves.gate.visible and leaves.guards.all(func(g: StationStaff) -> bool: return g.visible), "the gate is shut and guarded after a load")
	_check(not loader.is_walkable_position(Vector2(1254, 416)), "the road is still shut after a load")
	_check(not world.walkers["stonecutter"].visible, "the stonecutter is kept in with the quarry shut")
	_check(world.story_status_text().contains("Opto has gone"), "the status after a load")

	# The drive itself, gate bar included.
	leaves._start_drive()
	var bar_lifted := false
	var finished := false
	for i in 1500:
		await get_tree().physics_frame
		if leaves.driving() and not leaves.gate.visible:
			bar_lifted = true
		if not leaves.driving():
			finished = true
			break
	_check(finished, "the carriage reaches the end of the quarry road")
	_check(bar_lifted and leaves.gate.visible, "the bar is lifted for the carriage and down again behind it")
	_check(not leaves.carriage.visible, "the carriage is out of sight up the road")

	# 4. The MC follows to the gate and is turned back.
	_check(not world.has_flag("gate_turned"), "the MC has not been turned back yet")
	world.move_player(PhoenixOptoLeaves.TURNED_BACK_TO)
	await _frames(4)
	_check(not ui.scene_playing(), "no scene far from the gate")
	world.move_player(world._walkable(PhoenixOptoLeaves.GATE_STOP))
	await _frames(4)
	_check(ui.scene_playing() and _scene_texts().contains("closed to the public"), "the guards turn the MC back at the gate")
	_check(_scene_texts().contains("He does not raise his spear"), "politely and firmly")
	_check(world.controlled_actor().global_position.distance_to(PhoenixOptoLeaves.TURNED_BACK_TO) < 20.0, "the MC is sent back down the road")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("gate_turned") and _saved_flag("phoenix_gate_turned"), "the gate is a flag and saved")
	world.move_player(world._walkable(PhoenixOptoLeaves.GATE_STOP))
	await _frames(4)
	_check(not ui.scene_playing(), "the guards turn the MC back once")
	_check(not loader.is_walkable_position(Vector2(1254, 416)), "the way through the gate is shut")
	# Round the gate by another way: turned back at once, without a second scene.
	var around := Vector2(1172, 188)
	_check(loader.is_walkable_position(around), "there is open ground round the gate")
	world.move_player(around)
	await _frames(4)
	_check(world.controlled_actor().global_position.distance_to(PhoenixOptoLeaves.TURNED_BACK_TO) < 20.0, "the MC is turned back from the other side of the quarry too")
	ui._end_scene(Callable())
	world.move_player(world._walkable(PhoenixOptoLeaves.GATE_STOP))
	await _frames(4)
	_check(not ui.scene_playing(), "no second scene at the gate")
	leaves.guards[0].service_requested.emit("", "")
	_check(_scene_texts().contains("School business") or _scene_texts().contains("go back down"), "a guard at the gate talks")
	ui._end_scene(Callable())

	# 5. The palace says nothing.
	world.talk_to_malko()
	_check(_scene_texts().contains("At the school. He's happy there.") and _scene_texts().contains("Very busy"), "Malko is very busy")
	ui._end_scene(Callable())
	world.talk_to_gregorio()
	_check(_scene_texts().contains("At the school. He is happy there."), "Gregorio says Opto is happy there")
	ui._end_scene(Callable())
	var guard := world.guards[0]
	_check(guard.name.begins_with("SquareGuard"), "a guard of the palace square")
	var lines := ""
	for i in 3:
		guard.service_requested.emit("", "")
		lines += _scene_texts()
		ui._end_scene(Callable())
	_check(lines.count("At the school. He's happy there.") == 3 and lines.contains("bridge to the ghetto is shut"), "the guards answer the same, and say the ghetto is shut")
	var servant := world.staff.values()[0] as StationStaff
	servant.service_requested.emit("", "")
	_check(_scene_texts().contains("At the school. He's happy there."), "a servant says the same and changes the subject")
	ui._end_scene(Callable())
	world.talk_to_olgra()
	_check(_scene_texts().contains("KinderYouth had windows"), "Olgra does not believe it")
	ui._end_scene(Callable())

	# 6. A save at the end loads with everything where it was.
	world.move_player(world._walkable(world.marker("square_party")))
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load at the end of Opto's chapter")
	await _frames(4)
	world = game.world as PhoenixWorld
	await _frames(2)
	_check(not ui.scene_playing(), "no scene replays at the end")
	_check(not is_instance_valid(world.party_opto) and not world.opto_leaves.carriage.visible and world.opto_leaves.gate.visible, "Opto, the carriage and the gate stay as they were")
	_check(not world.tiled_loader.is_walkable_position(Vector2(1254, 416)), "the quarry road is still shut")
	_check(not world.has_flag("gate_turned") == false, "the gate flag stays")
	_finish()

## The story up to Malko's offer of the Needle to Veki.
static func set_story_flags() -> void:
	Homecoming.set_story_flags()
	for flag: String in ["kids_home", "speech_done", "offers_made", "veki_offered"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2(214, 1196))

func _saved_flag(flag: String) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	if not data is Dictionary:
		return false
	return (data as Dictionary).get("defeated_persistent_enemies", []).has(flag)

func _scene_texts() -> String:
	var texts := ""
	for line: Dictionary in ui._scene_lines:
		texts += String(line["text"]) + "\n"
	return texts

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Phoenix Opto leaves smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
