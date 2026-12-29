extends Node

## Dijkhaven (DijkhavenWorld):
##  - from the rock, the Krizmani beaten, Veki flies the Lasta on; a load opens the city;
##  - the landing plays once; nobody passes Captain Kroon before the cover story;
##  - every door, look and townsman can be walked to; the workers walk their rounds;
##  - the food market, the clothes shop (navy and gold, tulip yellow) and the forge sell;
##  - townsfolk repeat the Republic's word on the Lastans and the new Hacker Lord;
##  - Mašnica at her gift shop on the square only hints at what she is;
##  - the tavern: in and out, the argument about the Senators, Joost;
##  - a save keeps the party's place, in the city and in the tavern.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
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
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	for flag in [PhoenixFleetHome.HOME_FLAG, PhoenixFleetHome.WON_FLAG, FlagshipWorld.DONE_FLAG, PhoenixAftermath.HOME_FLAG, PhoenixAftermath.PLAN_FLAG,
			CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG,
			KrizmaniRockWorld.LANDED_FLAG, KrizmaniRockWorld.AMBUSH_FLAG, KrizmaniRockWorld.DONE_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	game._on_story_travel_requested("phoenix")
	await _frames(8)
	await _end_scenes()
	game._switch_world("phoenix", false, Vector2.ZERO, "krizmani_rock")
	await _frames(6)
	var rock := game.world as KrizmaniRockWorld
	_check(rock != null and rock.spots.has("veki"), "the Krizmani beaten, Veki waits to fly on")
	rock._on_spot("veki")
	ui._end_scene(Callable())
	await _frames(6)
	var flight := game.world as LastaFlightWorld
	_check(flight != null and flight.to_dijkhaven, "the party boards the Lasta for Dijkhaven")
	if flight == null:
		_finish()
		return
	flight.talk_to("veki")
	await _frames(1)
	ui._end_scene(Callable())
	await _frames(6)
	var world := game.world as DijkhavenWorld
	_check(world != null, "the Lasta flies to Dijkhaven")
	if world == null:
		_finish()
		return
	_check(ui.scene_playing() and _said() == DijkhavenWorld.LAND_LINES, "the landing plays")
	await _end_scenes()
	_check(world.has_flag(DijkhavenWorld.LANDED_FLAG) and game.world_area("phoenix", "exterior") == "dijkhaven", "the landing is saved, and a save opens the city")

	# The gate.
	world.move_player(world.marker("dijk_fountain_at"))
	await _frames(4)
	_check(ui.scene_playing() and _said() == DijkhavenWorld.GATE_LINES and world.player.global_position.x <= world.marker("dijk_gate_out_at").x, "Captain Kroon stops them at the West Gate")
	_check(ui._scene_choices.size() == 3 and not ui._scene_has_exit(), "three cover stories, and no way round the question")
	ui._end_scene(ui._scene_choices[0]["action"])
	await _frames(4)
	_check(ui.scene_playing() and _said().slice(2) == DijkhavenWorld.WANTED_LINES, "she shows the poster of the Lastans")
	await _end_scenes()
	_check(world.has_flag(DijkhavenWorld.GATE_FLAG) and world.has_flag("dijkhaven_cover_skamp"), "the cover story is kept")

	# Everywhere can be reached on foot.
	var loader := world.tiled_loader
	var start := world.marker("dijk_mc_at")
	var lost: Array = []
	for id: String in world.markers:
		if id.ends_with("_rect_origin") or id.ends_with("_rect_end"):
			continue
		var from := start if id.begins_with("dijk") else world.marker("wrap_mc_at" if id.begins_with("wrap") else "inn_mc_at")
		if id == "wrap_seat_at":                # her seat box stands there
			continue
		var at := world.marker(id)
		var path := loader.get_walk_path(from, at)
		if from.distance_to(at) > 12.0 and (path.is_empty() or path[-1].distance_to(at) > 12.0):
			lost.append(id)
	_check(lost.is_empty(), "every place can be walked to %s" % [lost])
	var before: Dictionary = {}
	for id: String in world.folk:
		before[id] = world.folk[id].global_position
	await _frames(900)
	var still: Array = []
	for id: String in world.folk:
		if world.folk[id].stops.size() > 1 and before[id].distance_to(world.folk[id].global_position) < 4.0 and not world.folk[id].walking:
			still.append(id)
	_check(still.size() <= 2, "the townsfolk go about their work %s" % [still])
	await _walk(world, "dijk_gate_out_at", "dijk_fountain_at")
	await _walk(world, "dijk_carry_4_at", "dijk_angler_at")

	# The shops.
	GameState.gold = 2000
	for id: String in DijkhavenWorld.SHOPS:
		world.use_spot(id)
		await _frames(2)
		var text := _modal()
		_check(ui._active_service_id == id and ui.modal_overlay.visible and not text.contains("not available"), "%s is open" % id)
		if id == "dijkhaven_food":
			_check(text.contains("Dijkhaven Cheese") and text.contains("Pickled Herring") and text.contains("Syrup Waffle"), "the market sells the city's food")
		elif id == "dijkhaven_clothing":
			_check(text.contains("Republic Navy-and-Gold Tunic") and text.contains("Tulip-Yellow Dijkhaven Tunic"), "the clothes shop sells navy and gold, and tulip yellow")
		else:
			_check(text.contains("Iron Sword") and text.contains("Iron Arrow"), "the forge sells iron")
		ui.close_modal()
	for item: String in ["navy_gold_tunic", "tulip_tunic"]:
		GameState.buy_item(item)
		GameState.equip_item(item)
		await _frames(2)
		_check(world.player._sprite.texture.resource_path == "res://assets/art/player_%s.png" % GameData.item(item)["color"], "%s is worn" % item)
	for item: String in ["dijkhaven_cheese", "pickled_herring", "syrup_waffle", "pea_soup", "navy_gold_tunic", "tulip_tunic"]:
		_check(ResourceLoader.exists(ItemIcons.icon_path(item)) and ItemIcons.icon_path(item) != ItemIcons.UNKNOWN_ICON_PATH, "%s has an icon" % item)

	# The Republic's word on the Lastans.
	var heard := ""
	for id: String in DijkhavenWorld.FOLK:
		for talk: Array in DijkhavenWorld.FOLK[id][4]:
			world.talk_to(id)
			await _frames(1)
			_check(_said() == talk, "%s talks" % id)
			for pair: Array in talk:
				heard += String(pair[1]) + "\n"
			await _end_scenes()
	_check(heard.contains("Terrorists") and heard.contains("Julius") and heard.contains("Martin") and heard.contains("Dvornik") and heard.contains("new Hacker Lord"), "the Lastans are terrorists, and their captain the new Hacker Lord")
	for id: String in DijkhavenWorld.LOOKS:
		world.use_spot(id)
		await _frames(1)
		_check(_said() == DijkhavenWorld.LOOKS[id][1], "look: %s" % id)
		await _end_scenes()

	# Mašnica's gift shop on the square: she stands at its door, and the way there is open.
	var masnica: Node2D = world.folk.get("masnica")
	_check(masnica != null and masnica.global_position.distance_to(world.marker("dijk_masnica_at")) < 8.0, "Mašnica stands at her gift shop")
	for at in ["dijk_masnica_at", "dijk_gifts_at"]:
		_check(world._walkable(world.marker(at)).distance_to(world.marker(at)) < 6.0 and world.tiled_loader.get_walk_path(world.marker("dijk_fountain_at") + Vector2(0, 30), world.marker(at)).size() > 0, "%s can be walked to from the square" % at)
	_check(heard.contains("When's his birthday") and String(DijkhavenWorld.LOOKS["gifts"][1][1][1]).contains("To Captain B"), "Mašnica only hints: Donat's birthday, the card for Captain B")

	# The planet map.
	ui.open_planet_map()
	_check(ui.planet_map.selected_id == "dijkhaven" and ui.planet_map.detail_status.text == "YOU ARE HERE" and ui.planet_map.location_label.text.contains("Dijkhaven"), "the planet map shows them in Dijkhaven")
	ui.close_modal()

	# The tavern.
	world.use_spot("tavern")
	await _frames(4)
	_check(world.area == "inn" and world.area_rect.has_point(world.player.global_position) and world.area_rect.has_point(world.party_opto.global_position), "into De Natte Eend, all of them")
	world.talk_to("huib")
	await _frames(2)
	_check(_said() == DijkhavenWorld.ARGUMENT and ui._scene_choices.size() == 4, "the regulars argue about the Senators and ask the player")
	ui._end_scene(ui._scene_choices[2]["action"])
	await _frames(4)
	_check(ui.scene_playing() and _said()[0] == ["You", "Both."], "the player's answer")
	await _end_scenes()
	_check(world.has_flag(DijkhavenWorld.ARGUED_FLAG), "the argument is had")
	world.talk_to("joost")
	await _frames(2)
	_check(ui.scene_playing() and _said().size() == DijkhavenWorld.JOOST_LINES.size() and _said()[4][1] == DijkhavenWorld.SQUIRREL_LINES[world.squirrels()], "Joost, and what the Squirrels told him")
	await _end_scenes()
	_check(world.has_flag(DijkhavenWorld.JOOST_FLAG), "Joost tells them about the coil")
	game._load_saved_game()
	await _frames(6)
	_check(world.area == "inn" and not ui.scene_playing(), "a load stays in the tavern")
	world.use_spot("tavern_out")
	await _frames(4)
	_check(world.area == "dijk" and world.player.global_position.distance_to(world.marker("dijk_tavern_at")) < 24.0, "out again at its door")
	world.move_player(world.marker("dijk_forge_at"))
	world.capture_player_position()
	_check(GameState.save_game(false), "saved at the forge")
	game._switch_world("phoenix", false, Vector2.ZERO, "krizmani_rock")
	await _frames(4)
	game._load_saved_game()
	await _frames(6)
	world = game.world as DijkhavenWorld
	_check(world != null and world.player.global_position.distance_to(world.marker("dijk_forge_at")) < 24.0, "a load from elsewhere comes back to the forge")
	_finish()

## Walks the player along the path between two markers, against the real walls.
func _walk(world: DijkhavenWorld, from: String, to: String) -> void:
	world.move_player(world.marker(from))
	await _frames(2)
	var path := world.tiled_loader.get_walk_path(world.player.global_position, world.marker(to))
	for point in path:
		for i in 60:
			# A cell's middle, 2 px down: the feet's box is then wholly inside the cell (as the map's markers are).
			var step := point + Vector2(0, 2) - world.player.global_position
			if step.length() < 3.0:
				break
			# Slides round corners, as the player's own walking does.
			var bump := world.player.move_and_collide(step.limit_length(2.0))
			if bump != null:
				world.player.move_and_collide(bump.get_remainder().slide(bump.get_normal()))
	var hit := world.player.move_and_collide((world.marker(to) - world.player.global_position).limit_length(4.0), true)
	_check(world.player.global_position.distance_to(world.marker(to)) < 14.0, "walks from %s to %s (stopped at %s by %s)" % [from, to, world.player.global_position, hit.get_collider() if hit != null else null])

func _modal() -> String:
	var out := ""
	var todo: Array = [ui.modal_panel]
	while not todo.is_empty():
		var node: Node = todo.pop_back()
		if node is Label or node is Button or node is RichTextLabel:
			out += String(node.text) + "\n"
		todo.append_array(node.get_children())
	return out

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _end_scenes() -> void:
	for i in 12:
		if ui.scene_playing():
			ui._end_scene(Callable())
		await get_tree().process_frame

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("dijkhaven_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
