extends Node

## The flight in the stolen escort, with Opto aboard and without him.
## Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory (rendered: screenshots).

const BRIG_FLAGS := [CruiserBrig.SURRENDER_FLAG, CruiserBrig.MC_TALK_FLAG, CruiserBrig.CELL_FLAG, CruiserBrig.OPTO_DONE_FLAG,
	CruiserBrig.DONAT_FLAG, CruiserBrig.DONE_FLAG]

const ESCAPE_FLAGS := [CruiserEscape.HAMMER_FLAG, CruiserEscape.PLATFORM_FLAG, CruiserEscape.CAGE_FLAG, CruiserEscape.HAND_FLAG,
	CruiserEscape.GEAR_FLAG, CruiserEscape.CELL_FLAG, CruiserEscape.DECK_FLAG, CruiserEscape.BUNKS_FLAG, CruiserEscape.HALL_FLAG,
	CruiserEscape.VEKI_FLAG, CruiserEscape.FORWARD_FLAG, CruiserEscape.RAJA_FLAG, CruiserEscape.GREBLO_FLAG]
const FLIGHT_FLAGS := [EscortFlight.ABOARD_FLAG, EscortFlight.OPTO_FLAG, EscortFlight.DONAT_FLAG, EscortFlight.VEKI_FLAG, EscortFlight.CALL_FLAG]

var game: Node
var ui: GameUI
var world: DijkhavenWorld
var escape: CruiserEscape
var flight: EscortFlight
var failures := 0
var checks := 0

func _ready() -> void:
	get_tree().create_timer(420.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		_finish())
	_run.call_deferred()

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
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG]:
		_flag(id)
	for id in BRIG_FLAGS + ESCAPE_FLAGS + [CruiserBrig.TOGETHER_FLAG]:
		_flag(id)
	GameState.max_health = 150
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = [148, 1950]
	GameState.inventory["iron_armor"] = 1
	GameState.inventory["wood_armor"] = 1
	GameState.equipment["armor"] = "iron_armor"
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(8)
	_take_world()
	await _flight(true)
	var flags := GameState.defeated_persistent_enemies
	for id in FLIGHT_FLAGS + [HeemobChapter.RESCUED_FLAG, CruiserEscape.ESCAPED_FLAG, CruiserBrig.TOGETHER_FLAG]:
		flags.erase(PhoenixWorld.FLAG_PREFIX + id)
	_flag(CruiserBrig.OPTO_JOINED_FLAG)
	_flag(CruiserBrig.BEST_FLAG)
	_flag(CruiserEscape.OPTO_LEFT_FLAG)
	world.enter("deck", "deck_rect_origin")
	await _flight(false)
	_banned_words()
	_finish()

func _flight(opto: bool) -> void:
	var route := "with Opto" if opto else "without Opto"
	# A save from before this chapter had the escort boarded already; both ways in must work.
	if opto:
		escape._board()
		await _frames(2)
		_check(_said() == CruiserEscape.BOARD_LINES, "boarding")
		await _advance_all()
	else:
		_flag(CruiserEscape.ESCAPED_FLAG)
		world.use_spot("cruiser_escort")
	await _wait_scene()
	_check(world.area == "escort" and world.location_title() == "STOLEN ESCORT", "aboard, " + route)
	_check(world.party_opto.visible == opto and flight._veki_bed.visible and not flight.veki.visible, "who is aboard, " + route)
	var lines := _said()
	_check(lines[0] == EscortFlight.ABOARD_LINES[0] and lines.has(EscortFlight.ABOARD_OPTO[0]) == opto, "they check on each other, " + route)
	await _shot("aboard_%s" % opto)
	await _advance_all()
	_check(world.has_flag(EscortFlight.ABOARD_FLAG) and world.only_walk_and_talk(), "aboard, only walking and talking")
	await _reload()
	_check(world.area == "escort" and world.party_opto.visible == opto and not ui.scene_playing(), "loads aboard, " + route)
	_check(world.party_donat.global_position.distance_to(flight.at("donat")) < 24.0, "Donat at the table")
	_check(world.party.controlled_body() == world.player if world.party.has_method("controlled_body") else true, "MC is played")
	# Walk from the hold to every place with real movement of the collision body.
	for id in ["cards", "engines", "gun", "veki_talk"]:
		await _reachable(id)
	for id: String in EscortFlight.LOOKS:
		world.use_spot(id)
		await _frames(1)
		_check(_said() == EscortFlight.LOOKS[id][1], "looks at " + id)
		await _advance_all()
	if opto:
		await _food_chest()
	world.move_player(world._walkable(flight.at("opto") + Vector2(24, 0)))
	await _frames(20)
	await _shot("hold_%s" % opto)
	if opto:
		_check(flight.companion_talk("opto"), "Opto talks")
		await _frames(2)
		_check(_said() == EscortFlight.OPTO_LINES, "Opto on his shapes")
		await _shot("opto_talk")
		await _advance_all()
		_check(world.has_flag(EscortFlight.OPTO_FLAG) and not world.has_flag(EscortFlight.VEKI_FLAG), "Veki sleeps until Donat has talked")
		await _reload()
	flight.companion_talk("donat")
	await _frames(2)
	_check(_said()[0] == EscortFlight.DONAT_LINES[0] and _said().has(EscortFlight.DONAT_ABOUT_OPTO[0]) != opto, "Donat on BugBeard, " + route)
	await _shot("donat_%s" % opto)
	# Saved between Donat's talk and Veki waking: she wakes after loading.
	await _advance_all()
	await _reload()
	await _wait_scene()
	_check(_said().slice(0, 2) == EscortFlight.WAKE_LINES.slice(0, 2), "Veki wakes after loading, " + route)
	await _to_line(4)
	_check(flight.veki.visible and not flight._veki_bed.visible, "Veki sits up")
	await _shot("veki_up_%s" % opto)
	await _advance_all()
	for i in 200:
		await _frames(1)
		if world.has_flag(EscortFlight.VEKI_FLAG):
			break
	_check(world.has_flag(EscortFlight.VEKI_FLAG) and flight.veki.position == flight.at("helm"), "Veki at the helm")
	await _reload()
	_check(flight.veki.visible and world.spots["escort_veki"].visible, "Veki is still at the helm after loading")
	world.move_player(world._walkable(flight.at("veki_talk")))
	await _frames(20)
	world.use_spot("escort_veki")
	await _frames(2)
	var count := "All four" if opto else "All three"
	_check(_said().any(func(line: Array) -> bool: return line[0] == "HeeMob" and String(line[1]).contains(count)), "HeeMob knows how many they are, " + route)
	await _to_line(4)
	await _shot("call_%s" % opto)
	await _advance_all()
	_check(world.has_flag(EscortFlight.CALL_FLAG) and world.story_status_text().contains("HeeMob"), "HeeMob's call")
	await _wait_scene()
	_check(_said()[0] == HeemobChapter.RESCUE_LINES[0], "the rescue follows by itself")
	await _advance_all()
	for i in 200:
		await _frames(1)

## There is a way on foot from where MC boards (hold) to the place.
## Opened once, for good: also after loading.
func _food_chest() -> void:
	world.move_player(world._walkable(flight.deck(EscortFlight.CHEST_AT + Vector2(0, 14))))
	await _frames(20)
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world.spots["escort_chest"], "E opens the chest")
	await _shot("chest_shut")
	var had := int(GameState.inventory.get("rye_bread", 0))
	world.player._current_interactable.interact(world.player)
	await _frames(2)
	_check(int(GameState.inventory.get("rye_bread", 0)) == had + 3 and int(GameState.inventory.get("berry_pie", 0)) >= 1, "food in the pack")
	_check(int(GameState.inventory.get(EscortFlight.UNIFORM, 0)) == 1, "a Republic uniform in the pack")
	var wore := String(GameState.equipment.get("clothing", ""))
	GameState.equip_item(EscortFlight.UNIFORM)
	world.player._refresh_appearance()
	_check(world.player._sprite.texture.resource_path.ends_with("player_republic_uniform.png") and not world.player._armor_overlay.visible, "it can be worn, over the armor")
	await _advance_all()
	await _frames(20)
	await _shot("chest_open")
	GameState.equipment["clothing"] = wore
	world.player._refresh_appearance()
	await _reload()
	world.use_spot("escort_chest")
	await _frames(2)
	_check(world.has_flag(EscortFlight.CHEST_FLAG) and int(GameState.inventory.get("rye_bread", 0)) == had + 3 and int(GameState.inventory.get(EscortFlight.UNIFORM, 0)) == 1, "only once, also after loading")
	await _advance_all()
	# A chest emptied before the uniform was in it.
	GameState.inventory.erase(EscortFlight.UNIFORM)
	GameState.defeated_persistent_enemies.erase(DijkhavenWorld.FLAG_PREFIX + EscortFlight.UNIFORM_FLAG)
	world.use_spot("escort_chest")
	await _frames(2)
	_check(int(GameState.inventory.get(EscortFlight.UNIFORM, 0)) == 1 and int(GameState.inventory.get("rye_bread", 0)) == had + 3, "an emptied chest still gives the uniform, and no more food")
	await _advance_all()

func _reachable(id: String) -> void:
	var start := world._walkable(flight.at("mc"))
	var goal := world._walkable(flight.at(id))
	var seen := {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var here := start + Vector2(cell) * 4.0
		if here.distance_to(goal) < 8.0:
			_check(true, "a way to " + id)
			return
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if seen.has(next):
				continue
			seen[next] = true
			if not world.player.test_move(Transform2D(0.0, here), Vector2(step) * 4.0):
				queue.append(next)
	_check(false, "a way to " + id)

func _flag(id: String) -> void:
	if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func _take_world() -> void:
	world = game.world as DijkhavenWorld
	escape = world.escape
	flight = world.flight

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _to_line(index: int) -> void:
	for i in 40:
		if not ui.scene_playing() or ui._scene_index >= index:
			return
		ui.advance_scene()
		await _frames(1)

func _to_choice() -> void:
	for i in 60:
		if not ui.scene_playing() or ui.scene_lines_left() == 0:
			return
		ui.advance_scene()
		await _frames(1)

func _advance_all() -> void:
	await _to_choice()
	if ui.scene_playing() and _labels().size() == 1 and _labels()[0].begins_with("Close"):
		ui.advance_scene()
	await _frames(2)

func _labels() -> Array:
	var out: Array = []
	for button in ui.scene_buttons.get_children():
		if not button.is_queued_for_deletion():
			out.append(String((button as Button).text))
	return out

func _wait_scene() -> void:
	for i in 180:
		await _frames(1)
		if ui.scene_playing():
			return

func _wait_quiet() -> void:
	for i in 180:
		await _frames(1)
		if not ui.scene_playing() and not escape._busy:
			return

func _reload() -> void:
	world._save()
	_check(game._load_saved_game(), "the save loads")
	await _frames(8)
	_take_world()

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/%s.png" % name)

func _banned_words() -> void:
	var found: Array = []
	for path in ["res://scripts/world/escort_flight.gd"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["killers", "execute", "execution"]:
			if text.contains(word):
				found.append("%s in %s" % [word, path])
	_check(found.is_empty(), "no banned words %s" % [found])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	if what.is_empty():
		return
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("escort_flight_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
