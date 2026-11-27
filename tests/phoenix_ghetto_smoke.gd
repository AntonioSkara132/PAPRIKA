extends Node

## Phoenix after Opto leaves for the KinderYouth school, the Phoenix half of
## the Lenovijan chapter (PhoenixGhetto): the MC alone at the closed checkpoint, the ridge the MC raises across the lava channel, the walk
## through the ghetto, the student's family in their shack, and Veki taking
## the Needle to the old KinderYouth school. Saves load back into each step.

const OptoLeaves := preload("res://tests/phoenix_opto_leaves_smoke.gd")
const BRIDGE := Vector2(1188, 1068)
const RIDGE := Vector2(1200, 1240)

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
		_check(false, "the ghetto test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_story_flags()
	game._on_story_travel_requested("phoenix")
	await _frames(3)
	world = game.world as PhoenixWorld
	_check(world != null, "the test starts in Phoenix after Opto's send-off")
	if world == null:
		_finish()
		return
	ui._end_scene(Callable())
	await _frames(2)
	var ghetto := world.ghetto
	_check(ghetto.active() and not ui.scene_playing(), "the ghetto chapter is on and nothing replays")
	_check(not is_instance_valid(world.party_opto) and world.party.companions.is_empty(), "the MC goes alone: Opto is at the school and Olgra at the palace")
	_check(world.story_status_text().contains("checkpoint bridge"), "the status points to the ghetto")
	var loader := world.tiled_loader

	# 1. The checkpoint is closed and the ridge is not there yet.
	_check(not loader.is_walkable_position(BRIDGE), "the bridge into the ghetto is closed")
	_check(not loader.is_walkable_position(RIDGE) and not ghetto.ridge.visible, "there is no way over the lava further south")
	_check(loader.get_walk_path(PhoenixGhetto.TURNED_BACK_TO, world.marker("wall_of_names")).is_empty(), "the ghetto cannot be reached")
	_check(not loader.get_walk_path(PhoenixGhetto.TURNED_BACK_TO, world.marker("ridge_west")).is_empty(), "the path along the west bank leads to the crossing")
	_check(world._spots["ridge_west"].text == "Look at the lava channel", "the crossing is only a look before the guards turn the MC back")
	world.move_player(PhoenixGhetto.CHECKPOINT_STOP + Vector2(6, 0))
	_check(await _until(func() -> bool: return _scene_texts().contains("No entry. President's orders since the speech."), 30), "the guards turn the MC back at the bridge")
	_check(world.player.global_position.distance_to(PhoenixGhetto.TURNED_BACK_TO) < 16.0, "the MC is sent back off the bridge")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("checkpoint_turned") and world.story_status_text().contains("west bank"), "the status points along the bank")
	_check(ghetto.talk_checkpoint() and (_scene_texts().contains("No entry") or _scene_texts().contains("Nobody in or out")), "the checkpoint guards keep the bridge shut")
	ui._end_scene(Callable())
	_check(world._spots["ridge_west"].text.contains("Push the ground up"), "the crossing can be used now")

	# 2. The ridge.
	world.move_player(world.marker("ridge_west"))
	world._on_spot("ridge_west")
	_check(_scene_texts().contains("pushes into the ground"), "the MC pushes the ground up")
	ui._end_scene(Callable())
	await _frames(1)
	_check(ghetto.ridge.visible and ghetto.flash.visible and _scene_texts().contains("cools from red to black"), "the ridge rises out of the lava")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("ridge_raised") and world.has_flag("police_saw_mc"), "the ridge is raised, and the secret police saw it")
	_check(not ghetto.flash.visible and ghetto.ridge.visible, "the ridge stays")
	_check(loader.is_walkable_position(RIDGE) and not loader.get_walk_path(world.marker("ridge_west"), world.marker("wall_of_names")).is_empty(), "the ridge leads into the ghetto")
	_check(not loader.is_walkable_position(BRIDGE), "the bridge stays closed")

	# A save on the ridge loads with the ridge raised.
	world.move_player(world._walkable(world.marker("ridge_east")))
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load after the crossing")
	await _frames(3)
	world = game.world as PhoenixWorld
	ghetto = world.ghetto
	loader = world.tiled_loader
	await _frames(2)
	_check(not ui.scene_playing(), "no scene replays after the crossing")
	_check(ghetto.ridge.visible and loader.is_walkable_position(RIDGE) and not loader.is_walkable_position(BRIDGE), "the ridge is there after a load and the bridge is still closed")
	_check(world.player.global_position.distance_to(world.marker("ridge_east")) < 24.0, "the MC loads at the east end of the ridge")

	# 3. The walk through the ghetto.
	_check(ghetto.people.values().all(func(p: StationStaff) -> bool: return p.visible), "the people of the ghetto are out")
	_check(world.story_status_text().contains("last shack") and world.story_status_text().contains("wall of names"), "the status names the shack and what is still to see")
	world.move_player(world.marker("wall_of_names"))
	world._on_spot("wall_of_names")
	_check(_scene_texts().contains("dead and missing") and _scene_texts().contains("fresh chalk"), "the wall of names")
	ui._end_scene(Callable())
	await _frames(90)
	_check(ghetto.followers.all(func(k: Node2D) -> bool: return k.visible and k.global_position.distance_to(world.player.global_position) < 90.0), "children follow the MC at a distance")
	world._on_spot("soup_kitchen")
	_check(_scene_texts().contains("goes quiet as you pass"), "the soup line goes quiet")
	ui._end_scene(Callable())
	world._on_spot("tent_school")
	_check(_scene_texts().contains("Lenovijan") and _scene_texts().contains("stop reciting"), "the tent school")
	ui._end_scene(Callable())
	_check(world.has_flag("saw_wall") and world.has_flag("saw_soup") and world.has_flag("saw_school"), "the three places are seen")
	_check(not world.story_status_text().contains("Not seen yet"), "the status has nothing left to see")
	(ghetto.people["ghetto_spitter"] as StationStaff).service_requested.emit("", "")
	_check(_scene_texts().contains("spits"), "a man spits at the MC's feet")
	ui._end_scene(Callable())
	(ghetto.people["ghetto_grandfather"] as StationStaff).service_requested.emit("", "")
	_check(_scene_texts().contains("Thank you"), "an old man thanks the MC and means it badly")
	ui._end_scene(Callable())

	# 4. The family's shack.
	world.move_player(world.marker("shack_entrance_at"))
	world._on_spot("shack_entrance")
	_check(world.area() == "family_shack" and world.location_title() == "FAMILY'S SHACK", "into the family's shack")
	_check(_scene_texts().contains("They took my youngest to the KinderYouth school two years ago. The letters stopped."), "the mother's words")
	_check(_scene_texts().contains("A friend of mine went to that school yesterday"), "the MC tells her about Opto")
	_check(_scene_texts().contains("cap in her hands") and _scene_texts().contains("Can you find him?"), "the mother with his cap, the sister asks the MC to find him")
	_check(ghetto.mother.visible and world.area(ghetto.mother.global_position) == "family_shack" and ghetto.sister.visible and world.area(ghetto.sister.global_position) == "family_shack", "the mother and the sister are inside")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("family_met") and world.story_status_text().contains("Ask Veki"), "the status sends the MC to Veki")
	ghetto.talk_sister()
	_check(_scene_texts().contains("gap here") or _scene_texts().contains("coat"), "the sister talks afterwards")
	ui._end_scene(Callable())
	world._on_spot("shack_entrance")
	_check(not ui.scene_playing(), "the shack scene plays once")
	world._on_spot("shack_door")
	_check(world.area() == "city", "out of the shack")

	# A save in the ghetto after the shack.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the ghetto")
	await _frames(3)
	world = game.world as PhoenixWorld
	ghetto = world.ghetto
	await _frames(2)
	_check(not ui.scene_playing() and ghetto.in_ghetto(world.player.global_position), "the load stays in the ghetto, with no scene")

	# 5. Veki takes the Needle.
	world.move_player(world._walkable(PhoenixHomecoming.NEEDLE_MALKO + Vector2(-40, -20)))
	world.talk_to_veki()
	_check(_scene_texts().contains("old KinderYouth school") and _scene_texts().contains("test flight"), "the MC asks Veki and she calls it a test flight")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("veki_left") and not world.veki.visible, "Veki is gone")
	_check(_scene_texts().contains("lifts off the pad"), "the Needle takes off")
	_check(await _until(func() -> bool: return not world.homecoming.needle.visible, 900), "the Needle flies out of sight")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.story_status_text().contains("Donat, on Ledomat"), "the status says the story goes on with Donat")
	_check(_scene_texts().contains("Far from Phoenix"), "the story turns to Donat")
	# A save on Phoenix after Veki left, from before Ledomat's first save.
	world.capture_player_position()
	_check(GameState.save_game(), "save on Phoenix after Veki left")
	ui._end_scene(Callable())
	await _frames(4)
	_check(game.world is LedomatWorld and GameState.current_planet == "ledomat", "the story goes to Ledomat")
	_check(_saved_planet() == "ledomat", "Ledomat saves on arrival")
	# Malko and the Lasta's hatch while Veki is away, on Phoenix again.
	GameState.defeated_persistent_enemies.append("ledomat_arrived")
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	ui._end_scene(Callable())
	world.talk_to_malko()
	_check(_scene_texts().contains("test flight") or _scene_texts().contains("Nobody walks away"), "Malko talks about Veki's flight")
	ui._end_scene(Callable())
	world.talk_to_veki()
	_check(_scene_texts().contains("BACK SOON"), "the Lasta is shut while Veki is away")
	ui._end_scene(Callable())
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load after Veki left")
	await _frames(3)
	world = game.world as PhoenixWorld
	await _frames(2)
	_check(world != null and not ui.scene_playing(), "no scene replays after Veki left")
	if world != null:
		_check(not world.veki.visible and not world.homecoming.needle.visible, "Veki and the Needle are still away after a load")
		_check(world.ghetto.ridge.visible and not world.tiled_loader.is_walkable_position(BRIDGE), "the ridge is there and the bridge is shut")
	# A Phoenix save from after Veki left, but before Ledomat, loads into Ledomat.
	GameState.defeated_persistent_enemies.erase("ledomat_arrived")
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "a Phoenix save before Ledomat")
	await _frames(4)
	ui._end_scene(Callable())
	await _frames(4)
	_check(game.world is LedomatWorld, "loading it goes on to Ledomat")
	_finish()

## The story up to Opto's send-off.
static func set_story_flags() -> void:
	OptoLeaves.set_story_flags()
	for flag: String in ["opto_announced", "opto_left"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2(214, 1196))

func _saved_planet() -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	return String((data as Dictionary).get("current_planet", "")) if data is Dictionary else ""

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
	print("Phoenix ghetto smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
