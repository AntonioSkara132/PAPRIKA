extends Node

## Otpornik's yard work: the scavenger attack happens and pays only once, also
## after a save and a load or a trip away and back; the scrap sorting job pays
## and can be taken again. The crates are carried by walking the player
## between the heap and the racks and pressing the interact action.

var game: Node
var world: OtpornikWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Otpornik tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.defeated_persistent_enemies.append(GameState.OTPORNIK_UNLOCK_FLAG)
	await _travel("otpornik")
	ui.cancel_scene()
	GameState.gold = 1000

	# Sorting is not offered before the attack.
	_check(not world.start_sorting_job(), "no sorting before the scavengers are beaten")
	# A load in the middle of the attack drops it without pay; it can be started again.
	_check(world.start_yard_job(), "the scavenger attack starts")
	world.capture_player_position()
	_check(GameState.save_game(false), "saving during the attack")
	_check(game._load_saved_game(), "loading during the attack")
	world = game.world as OtpornikWorld
	ui.cancel_scene()
	_check(world._yard_enemies.is_empty() and not world.has_flag("yard_active") and GameState.gold == 1000, "a load drops the unfinished attack without pay")
	_check(world.start_yard_job(), "the unpaid attack can be fought again")
	for enemy in world._yard_enemies.duplicate():
		enemy.take_damage(1000)
	await get_tree().process_frame
	await get_tree().process_frame
	var before_pay := GameState.gold
	world._foreman()
	ui.cancel_scene()
	_check(GameState.gold == before_pay + OtpornikWorld.YARD_PAY and world.yard_runs_done() == 1, "the attack pays once")
	world._foreman()
	ui.cancel_scene()
	_check(GameState.gold == before_pay + OtpornikWorld.YARD_PAY, "talking to the foreman again pays nothing more")
	_check(not world.start_yard_job(), "no second attack")

	# After a save and load, and after a trip to Iskra and back, the attack stays done.
	world.capture_player_position()
	_check(GameState.save_game(false), "saving after the attack")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	_check(saved is Dictionary and (saved["defeated_persistent_enemies"] as Array).has("otpornik_yard_paid_0"), "the paid attack is in the save")
	_check(game._load_saved_game(), "loading after the attack")
	world = game.world as OtpornikWorld
	ui.cancel_scene()
	_check(not world.start_yard_job() and world._yard_enemies.is_empty(), "no attack after a load")
	await _travel("iskra")
	await _travel("otpornik")
	ui.cancel_scene()
	_check(not world.start_yard_job() and world._yard_enemies.is_empty(), "no attack after leaving and coming back")
	var gold := GameState.gold
	world._foreman()
	_check(ui.scene_playing() and _choice_labels().has("Sort scrap") and GameState.gold == gold, "the foreman offers sorting instead of a second attack")
	ui.cancel_scene()

	# The sorting job: walk crates across the bay with the interact action.
	var definition := GameData.job(OtpornikWorld.SORT_JOB)
	_check(int(definition["reward"]) == 50 and int(definition["target"]) == 5 and bool(definition["repeatable"]), "sorting pays 50 gold for 5 crates and repeats")
	var heap := _spot("sort_heap")
	var racks := _spot("sort_racks")
	_check(heap != null and racks != null, "the heap and the racks are in the bay")
	_check(world.tiled_loader.is_walkable_position(heap.global_position + Vector2(0, 20)) and not world.tiled_loader.get_walk_path(heap.global_position + Vector2(0, 20), racks.global_position + Vector2(0, 20)).is_empty(), "the racks can be walked to from the heap")
	_check(heap.global_position.distance_to(racks.global_position) > 400.0, "each crate is a walk across the bay")
	_check(_press_at(heap) and not world.carrying_crate, "no crates before the job is taken")
	_check(world.start_sorting_job() and GameState.active_jobs.has(OtpornikWorld.SORT_JOB), "the sorting job is taken")
	_check(_press_at(racks) and int(GameState.active_jobs[OtpornikWorld.SORT_JOB]) == 0, "the racks need a crate")
	for round in 2:
		for i in 5:
			_check(_press_at(heap) and world.carrying_crate and world._carried_sprite.visible, "a crate is picked up (%d)" % i)
			_press_at(heap)
			_press_at(racks)
			_check(not world.carrying_crate and int(GameState.active_jobs[OtpornikWorld.SORT_JOB]) == i + 1, "a crate is sorted (%d)" % i)
		_check(_press_at(heap) and not world.carrying_crate, "no more crates once the load is done")
		gold = GameState.gold
		world._foreman()
		ui.cancel_scene()
		_check(GameState.gold == gold + 50 and not GameState.active_jobs.has(OtpornikWorld.SORT_JOB), "the foreman pays 50 gold (round %d)" % round)
		if round == 0:
			world._foreman()
			_check(_choice_labels().has("Sort scrap"), "the foreman offers sorting again")
			_choose("Sort scrap")
			_check(GameState.active_jobs.has(OtpornikWorld.SORT_JOB), "sorting is taken again")

	# A carried crate is dropped on a load; job progress is saved.
	world.start_sorting_job()
	_press_at(heap)
	_press_at(racks)
	_press_at(heap)
	world.capture_player_position()
	_check(GameState.save_game(false), "saving during sorting")
	_check(game._load_saved_game(), "loading during sorting")
	world = game.world as OtpornikWorld
	ui.cancel_scene()
	_check(not world.carrying_crate and int(GameState.active_jobs.get(OtpornikWorld.SORT_JOB, -1)) == 1, "a load keeps sorted crates and drops the carried one")
	_finish()

func _travel(planet: String) -> void:
	game._on_story_travel_requested(planet)
	await get_tree().process_frame
	await get_tree().process_frame
	world = game.world as OtpornikWorld

func _spot(id: String) -> Node2D:
	for spot in world._ship_spots:
		if spot.spot_id == id:
			return spot
	return null

## Stands the player by a spot and presses interact with the player's
## interact call, which the E key uses; returns false if the spot is not the one selected.
func _press_at(spot: Node2D) -> bool:
	world.player.global_position = spot.global_position + Vector2(0, 20)
	world.player._update_nearest_interactable()
	if world.player._current_interactable != spot:
		return false
	world.player._current_interactable.interact(world.player)
	return true

func _choice_labels() -> Array:
	var labels := []
	while ui.scene_playing() and ui.scene_lines_left() > 0:
		ui.advance_scene()
	for choice: Dictionary in ui._scene_choices:
		labels.append(String(choice["label"]))
	return labels

func _choose(label: String) -> void:
	for choice: Dictionary in ui._scene_choices:
		if choice["label"] == label:
			ui._end_scene(choice["action"])
			return

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Otpornik jobs smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
