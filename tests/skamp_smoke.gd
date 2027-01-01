extends Node

## Skamp: the flight from Smokva after Bavarin, the walk from the meadow to
## every place in the village, every link between the outside and the separate
## areas used both ways, the villagers' rounds, saving and loading outside and
## inside, and the flight back to Smokva. The story on Skamp (the Kiwis' raid,
## Opto and Dalibor) is in tests/skamp_story_smoke.gd; here the arrival is
## quiet, with no Kiwi ship on the headland. Set SKAMP_SCREENSHOT_DIR to save
## screenshots when the test runs with a window.

var game: Node
var world: SkampWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Skamp tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()

	# On Smokva after Bavarin, Veki offers Skamp.
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	_check(smokva != null and not smokva.in_flight(), "back on Smokva after the flight from Bavarin")
	if smokva == null:
		_finish()
		return
	ui.cancel_scene()
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Skamp") and ui._scene_choices.size() == 2, "Veki on Smokva offers to fly to Skamp")
	_check(_scene_texts().contains("Bordeu Kiwis") and _scene_texts().contains("And then the nails.") and smokva.has_flag("kiwi_warning"), "Krešo warns about the Kiwis, in the same scene as Veki's offer")
	ui._end_scene(ui._scene_choices[1]["action"])
	await get_tree().process_frame
	_check(game.world == smokva, "\"Not yet\" stays on Smokva")
	smokva._talk_to_veki()
	_check(not _scene_texts().contains("nails") and ui._scene_choices.size() == 2, "Krešo's warning plays once")
	ui._end_scene(ui._scene_choices[0]["action"])
	for i in 3:
		await get_tree().process_frame
	world = game.world as SkampWorld
	_check(world != null and GameState.current_planet == "skamp" and world.tiled_loader.map_loaded, "the Lasta flies to Skamp")
	if world == null:
		_finish()
		return
	_check(world.player.global_position.distance_to(GameState.SKAMP_ARRIVAL) < 1.0 and world.area() == "village", "the party lands on the meadow")
	_check(not ui.scene_playing(), "the landing is quiet: no scene plays on arrival")
	_check(world.location_title() == "SKAMP · THE VILLAGE", "village title")
	_check(world.party != null and is_instance_valid(world.party_donat) and is_instance_valid(world.party_davor), "Donat and Davor travel with the player")
	_check(world.party_donat.global_position.distance_to(world.player.global_position) < 40.0 and world.party_davor.global_position.distance_to(world.player.global_position) < 40.0, "Donat and Davor land next to the player")
	_check(world.lasta_sprite != null and world.lasta_sprite.visible and world.veki != null, "the Lasta and Veki are on the meadow")
	await _capture("meadow")

	_check_map()
	_check_people()
	await _check_villagers_walk()
	await _check_links()
	_check_camera()
	await _check_save_and_load()
	await _check_party()
	_check_shops()
	await _check_tavern_and_fishing()
	await _check_travel_back()
	_finish()

## Every place outside can be walked to from the landing, every spot in an
## area from where you arrive in it, and each spot has a place to stand in
## reach where no other spot is nearer.
func _check_map() -> void:
	var loader := world.tiled_loader
	var arrival := world.marker("arrival")
	for id: String in world.markers:
		if id.ends_with("_rect_origin") or id.ends_with("_rect_end") or id == "lasta_at":
			continue
		_check(world.markers.has(id), "a marker for " + id)
		var at := world.marker(id)
		var area := world.area(at)
		_check(area != "", id + " is in an area")
		var anchor := arrival if area == "village" else _area_anchor(area)
		var stand := loader.nearest_walkable_position(at)
		_check(stand.is_finite() and stand.distance_to(at) <= Player.INTERACTION_DISTANCE, "a place to stand within reach of " + id)
		_check(world.area(stand) == area, "the place to stand by %s is in the same area" % id)
		_check(not loader.get_walk_path(anchor, stand).is_empty() or anchor.distance_to(stand) < 8.0, "%s can be walked to from where you arrive in %s" % [id, area])
	for id: String in SkampWorld.SPOTS:
		_check(world.markers.has(id), "a marker for the spot " + id)
		var stand := loader.nearest_walkable_position(world.marker(id))
		var nearest := ""
		var best := INF
		for other: String in SkampWorld.SPOTS:
			var distance := stand.distance_to(world.marker(other))
			if distance < best:
				best = distance
				nearest = other
		_check(nearest == id, "standing by %s, it is the nearest spot (not %s)" % [id, nearest])
	for id: String in SkampWorld.AREAS:
		_check(loader.get_walk_path(arrival, _area_anchor(id)).is_empty(), id + " cannot be walked into from outside")
	# The walk from the meadow to every place the brief names.
	for id in ["opto_door", "opto_stairs", "tavern_door", "tavern_stairs", "loft_door", "roof_ladder", "roof_stairs", "chapel", "well", "kiwi_ship", "lighthouse", "fish_market", "opto_stall", "dalibor_yard"]:
		var path := loader.get_walk_path(arrival, loader.nearest_walkable_position(world.marker(id)))
		_check(not path.is_empty(), "walk path from the meadow to " + id)
	# A position between the areas is open on the grid but not a place to load into.
	var void_spot := Vector2(600, 1300)
	_check(world.area(void_spot) == "" and world._safe_loaded_position(void_spot) == world.marker("arrival"), "a saved position between the areas loads at the landing")

## Where the player arrives in area `id`: the "_at" marker of its first link.
func _area_anchor(id: String) -> Vector2:
	for spot: String in SkampWorld.LINKS:
		var to: String = SkampWorld.LINKS[spot]
		if world.area(world.marker(to)) == id:
			return world.marker(to)
	return Vector2.INF

func _check_people() -> void:
	_check(world.villagers.size() == SkampWorld.VILLAGERS.size() and SkampWorld.VILLAGERS.size() >= 5, "villagers walk about the village")
	for id: String in world.villagers:
		var villager: SkampWorld.SkampVillager = world.villagers[id]
		_check(villager.is_in_group("interactable") and world.area(villager.global_position) == "village", "the %s is outside and can be talked to" % id)
	var fisher: StationStaff = world.villagers["fisher"]
	fisher.interact(world.player)
	_check(ui.scene_playing() and _scene_texts().contains("langoustines"), "talking to a villager")
	ui.cancel_scene()
	for who: StationStaff in [world.opto, world.dalibor]:
		var sprite := who.get_child(0) as Sprite2D
		_check(who.visible and who.is_in_group("interactable"), "%s stands there and can be talked to" % who.display_name)
		_check(sprite != null and sprite.texture.resource_path == (SkampWorld.OPTO_ART if who == world.opto else SkampWorld.DALIBOR_ART) and sprite.texture.get_size() == Vector2(16, 24), "%s has his sprite from the cast sheet" % who.display_name)
	_check(world.opto.global_position.distance_to(world.marker("opto_stall")) < 30.0, "Opto is at his stall")
	_check(world.dalibor.global_position.distance_to(world.marker("dalibor_yard")) < 30.0, "Dalibor is in the yard")
	var scenery := _sprites_under(world.tiled_loader).filter(func(sprite: Sprite2D) -> bool: return sprite.texture != null and sprite.texture.resource_path.begins_with("res://assets/art/skamp/sprite_"))
	_check(scenery.size() > 150, "the village's houses, trees and props are loaded (%d sprites)" % scenery.size())
	_check(not scenery.any(func(sprite: Sprite2D) -> bool: return sprite.texture.get_size() == Vector2(150, 80)), "the Kiwis' ship is not part of the scenery")
	_check(not world.kiwi_ship.visible and world.area(world.marker("kiwi_ship_bottom")) == "village" and world.marker("kiwi_ship_top_left").x > 1080.0, "the headland, where the Kiwis' ship comes down later, is empty on arrival")
	_check(world.story_status_text().contains("Opto"), "the status points to Opto")
	var flags := GameState.defeated_persistent_enemies.filter(func(flag: String) -> bool: return flag.begins_with(SkampWorld.FLAG_PREFIX))
	_check(flags.is_empty(), "the first arrival sets no story flag (%s)" % [flags])

## The villagers leave their first stop and stay on open ground.
func _check_villagers_walk() -> void:
	var start := {}
	for id: String in world.villagers:
		start[id] = world.villagers[id].global_position
	var moved := 0
	for frame in 600:
		for id: String in world.villagers:
			world.villagers[id].step(1.0 / 30.0)
	for id: String in world.villagers:
		var villager: SkampWorld.SkampVillager = world.villagers[id]
		if villager.global_position.distance_to(start[id]) > 8.0:
			moved += 1
		_check(world.area(villager.global_position) == "village", "the %s stays in the village" % id)
	_check(moved == world.villagers.size(), "every villager walks (%d of %d moved)" % [moved, world.villagers.size()])
	# They stand still while a scene plays.
	var fisher: SkampWorld.SkampVillager = world.villagers["fisher"]
	world.talk_to_villager("net_mender")
	var before := fisher.global_position
	for frame in 30:
		await get_tree().process_frame
	_check(fisher.global_position == before, "villagers wait while a scene plays")
	ui.cancel_scene()

## Each link used both ways: the party lands at the other end, in that area,
## and the other end's spot takes them back.
func _check_links() -> void:
	var used := 0
	for id: String in SkampWorld.LINKS:
		var to := String(SkampWorld.LINKS[id])
		var back := ""
		for other: String in SkampWorld.LINKS:
			if to == other + "_at":
				back = other
		_check(back != "", "%s arrives by the spot %s" % [id, to.trim_suffix("_at")])
		world.move_player(world.tiled_loader.nearest_walkable_position(world.marker(id)))
		world._spots[id].interact(world.player)
		_check(world.player.global_position.distance_to(world.marker(to)) < 1.0 and world.area() == world.area(world.marker(to)), "%s leads to %s (%s)" % [id, to, world.area(world.marker(to))])
		_check(world.tiled_loader.is_walkable_position(world.player.global_position), "%s puts the player on open ground" % id)
		_check(world.area(world.party_donat.global_position) == world.area() and world.area(world.party_davor.global_position) == world.area(), "Donat and Davor come along through " + id)
		_check(GameState.player_position == world.player.global_position, "the position is remembered after " + id)
		if back != "":
			_check(world.player.global_position.distance_to(world.marker(back)) <= Player.INTERACTION_DISTANCE, "%s is in reach on arrival from %s" % [back, id])
		used += 1
	_check(used == 20, "ten links, each used both ways (%d uses)" % used)
	# Through the rooms of Opto's house in order, and out over the roofs.
	world.move_player(world.marker("arrival"))
	for id in ["opto_stairs", "kitchen_stairs", "bedroom_hatch"]:
		world._spots[id].interact(world.player)
	_check(world.area() == "terrace" and world.location_title().contains("ROOF TERRACE"), "up through Opto's house to the roof terrace")
	await _capture("terrace")
	world._spots["terrace_pergola"].interact(world.player)
	_check(_scene_texts().contains("vine"), "sitting under the vine")
	ui.cancel_scene()
	for id in ["terrace_hatch", "bedroom_stairs", "kitchen_door"]:
		world._spots[id].interact(world.player)
	_check(world.area() == "village", "and back down and out")
	world._spots["roof_stairs"].interact(world.player)
	var path := world.tiled_loader.get_walk_path(world.player.global_position, world.marker("roofs_east_at"))
	_check(world.area() == "roofs" and not path.is_empty(), "the rooftop route can be walked from the west end to the east end")
	await _capture("roofs")
	await _check_roof_crossings()
	world._spots["roofs_east"].interact(world.player)
	_check(world.area() == "village" and world.player.global_position.distance_to(world.marker("roof_ladder_at")) < 1.0, "down the ladder at the east end")
	world.move_player(world.marker("arrival"))

## The camera stays inside the area the player is in.
func _check_camera() -> void:
	for id: String in SkampWorld.AREAS:
		world.move_player(world.marker(_link_into(id)))
		var rect: Rect2 = world.area_rects[id]
		var camera := world._camera
		var shown := Rect2(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
		_check(shown.encloses(rect) and shown.size.x <= maxf(rect.size.x, 640.0) + 1.0 and shown.size.y <= maxf(rect.size.y, 360.0) + 1.0, "the camera shows %s and no more" % id)
		for other: String in SkampWorld.AREAS:
			if other != id:
				_check(not shown.intersects(world.area_rects[other]), "from %s the camera does not show %s" % [id, other])
		_check(not shown.intersects(SkampWorld.OUTSIDE_RECT), "from %s the camera does not show the village" % id)
		_check(world.location_title().begins_with("SKAMP · ") and world.location_title() != "SKAMP · THE VILLAGE", "%s has its own title" % id)
	world.move_player(world.marker("arrival"))

func _link_into(id: String) -> String:
	for spot: String in SkampWorld.LINKS:
		var to: String = SkampWorld.LINKS[spot]
		if world.area(world.marker(to)) == id:
			return to
	return "arrival"

## Flaps, Scoot and Opto each walk between spots all over the roofs, corners included, with
## their own steering. Nobody may get stuck at a plank bridge.
func _check_roof_crossings() -> void:
	var spots := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var box := Rect2(world.marker("roofs_rect_origin"), world.marker("roofs_rect_end") - world.marker("roofs_rect_origin"))
	while spots.size() < 13:
		var at := box.position + Vector2(rng.randf(), rng.randf()) * box.size
		if world.tiled_loader.is_walkable_position(at) and (spots.is_empty() or at.distance_to(spots[-1]) > 150.0):
			spots.append(world.tiled_loader.nearest_walkable_position(at))
	var player_at := world.player.global_position
	world.player.global_position = world.marker("arrival")
	var had_opto := world.party_opto != null
	if not had_opto:
		world._add_opto(spots[0])
	var walkers: Array[CharacterBody2D] = [world.party_opto]
	for kind in ["flaps", "scoot"]:
		var kiwi := SkampKiwi.create(kind, spots[0])
		world.actors_root.add_child(kiwi)
		walkers.append(kiwi)
	for walker in walkers:
		walker.set_physics_process(false)
		walker.global_position = Vector2(-500, -500)
	for walker in walkers:
		var stuck := []
		for leg in spots.size() - 1:
			walker.global_position = spots[leg]
			var frames := 0
			while walker.global_position.distance_to(spots[leg + 1]) > 14.0 and frames < 900:
				if frames % 30 == 0:
					walker.set("_repath" if walker is OptoFighter else "_ground_repath_timer", 0.0)
				if walker is OptoFighter:
					(walker as OptoFighter)._walk_to(spots[leg + 1], 70.0)
				else:
					(walker as SkampKiwi)._move_toward(spots[leg + 1], 70.0)
				frames += 1
				await get_tree().physics_frame
			if frames >= 900:
				stuck.append(walker.global_position - box.position)
		_check(stuck.is_empty(), "%s crosses the roofs without getting stuck (%d of %d: %s)" % [walker.name, stuck.size(), spots.size() - 1, stuck])
		walker.global_position = Vector2(-500, -500)
	for walker in walkers.slice(1):
		walker.queue_free()
	world.player.global_position = player_at

## Saving and loading outside, in Opto's kitchen and on the roofs.
func _check_save_and_load() -> void:
	for id in ["arrival", "kitchen_door_at", "roofs_west_at", "store_ladder_at"]:
		var at := world.marker(id)
		world.move_player(at)
		world.capture_player_position()
		_check(GameState.save_game(), "saving at " + id)
		world.move_player(world.marker("lighthouse") if id != "arrival" else world.marker("tavern_door_at"))
		_check(game._load_saved_game(), "loading the save made at " + id)
		world = game.world as SkampWorld
		await get_tree().process_frame
		_check(world != null and world.player.global_position.distance_to(at) < 1.0 and world.area() == world.area(at), "the load puts the player back at %s (%s)" % [id, world.area(at) if world != null else "?"])
		if world == null:
			return
		_check(world.area(world.party_donat.global_position) == world.area() and world.area(world.party_davor.global_position) == world.area(), "Donat and Davor load next to the player at " + id)
		_check(world.location_title() == ("SKAMP · THE VILLAGE" if world.area() == "village" else "SKAMP · " + String(SkampWorld.AREAS[world.area()])), "the title after loading at " + id)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	_check(saved is Dictionary and int(saved["schema"]) == GameState.SAVE_SCHEMA and saved["current_planet"] == "skamp" and GameState._valid_save(saved), "the save records Skamp")
	var locked: Dictionary = saved.duplicate(true)
	locked["defeated_persistent_enemies"].erase(GameState.SKAMP_UNLOCK_FLAG)
	_check(not GameState._valid_save(locked), "a Skamp save needs Davor freed on Bavarin")
	var legacy: Dictionary = saved.duplicate(true)
	legacy["schema"] = GameState.BAVARIN_SAVE_SCHEMA
	legacy["current_planet"] = "smokva"
	legacy["planet_positions"].erase("skamp")
	legacy["planet_positions"].erase("ambar")
	legacy["planet_positions"].erase("phoenix")
	legacy["planet_positions"].erase("rock77")
	legacy["planet_positions"].erase("ledomat")
	legacy["planet_positions"].erase("skrapa")
	legacy["planet_positions"].erase("transfer_station")
	_check(GameState._valid_save(legacy), "schema 19 saves from before Skamp stay valid")
	legacy["current_planet"] = "skamp"
	_check(not GameState._valid_save(legacy), "a schema 19 save cannot be on Skamp")
	world.move_player(world.marker("arrival"))

## 1, 2 and 3 in Skamp as on Smokva, and the companions talk.
func _check_party() -> void:
	_check(world.party.select(1) and world.controlled_actor() == world.party_donat, "the player can take over Donat's body")
	world._spots["opto_door"].interact(world.player)
	_check(world.area() == "cellar" and world.area(world.player.global_position) == "cellar", "the whole party goes through a door with the player in Donat's body")
	world._spots["cellar_door"].interact(world.player)
	_check(world.party.select(0) and world.controlled_actor() == world.player, "and back in their own body")
	world.party_davor.interact(world.player)
	_check(_scene_texts().contains("Martin") or _scene_texts().contains("stairs"), "talking to Davor in Skamp before the Kiwis come")
	ui.cancel_scene()
	world.party_donat.interact(world.player)
	_check(_scene_texts().contains("Fish") or _scene_texts().contains("terminal"), "talking to Donat in Skamp before the Kiwis come")
	ui.cancel_scene()

## Veki flies back to Smokva, and from Smokva to Skamp again, where the party
## lands where it took off.
func _check_travel_back() -> void:
	world.move_player(world.tiled_loader.nearest_walkable_position(world.marker("lasta_door")))
	var left_from := world.player.global_position
	world._spots["lasta_door"].interact(world.player)
	_check(_scene_texts().contains("Smokva") and ui._scene_choices.size() == 2, "boarding the Lasta: Veki offers Smokva")
	ui._end_scene(ui._scene_choices[1]["action"])
	await get_tree().process_frame
	_check(game.world == world, "\"Not yet\" stays on Skamp")
	world.veki.interact(world.player)
	_check(ui._scene_choices.size() == 2, "Veki herself offers the flight")
	ui._end_scene(ui._scene_choices[0]["action"])
	for i in 3:
		await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	_check(smokva != null and GameState.current_planet == "smokva" and not smokva.in_flight(), "the Lasta flies back to Smokva")
	if smokva == null:
		return
	smokva._talk_to_veki()
	ui._end_scene(ui._scene_choices[0]["action"])
	for i in 3:
		await get_tree().process_frame
	world = game.world as SkampWorld
	_check(world != null and world.player.global_position.distance_to(left_from) < 8.0, "back on Skamp where the Lasta took off (%s, left from %s)" % [world.player.global_position if world != null else Vector2.INF, left_from])

func _sprites_under(node: Node) -> Array:
	var found := []
	for child in node.get_children():
		if child is Sprite2D:
			found.append(child)
		found.append_array(_sprites_under(child))
	return found

## Tonka's dishes at the tavern's counter, and the fishing trip from the west pier.
func _check_tavern_and_fishing() -> void:
	var tonka: StationStaff = world.shopkeepers.get("skamp_tavern")
	_check(tonka != null and world.area(tonka.global_position) == "tavern_room" and tonka.global_position.y < world.marker("tavern_counter").y, "Tonka stands behind the tavern's counter")
	GameState.gold = 100
	world._on_spot("tavern_counter")
	_check(ui._active_service_id == "skamp_tavern" and ui.modal_overlay.visible, "the counter opens the tavern's menu")
	var risotto := int(GameState.inventory.get("black_risotto", 0))
	GameState.buy_item("black_risotto")
	_check(GameState.gold == 74 and int(GameState.inventory["black_risotto"]) == risotto + 1, "a black risotto costs 26 gold")
	ui.close_modal()
	var pier := world.marker("fishing_boat")
	var stand := world.tiled_loader.nearest_walkable_position(pier)
	_check(stand.distance_to(pier) < 20.0, "the boat is in reach from the pier (%d px)" % stand.distance_to(pier))
	# Walking straight down from anywhere in front of the pier's planks gets onto it.
	for x: float in [718.0, 728.0, 738.0]:
		world.player.global_position = Vector2(x, 660)
		Input.action_press("move_down")
		for i in 90:
			await get_tree().physics_frame
		Input.action_release("move_down")
		_check(world.player.global_position.distance_to(pier) < 60.0 and world.player.global_position.y > 700.0, "from the quay at %d the player walks onto the pier (%s)" % [x, world.player.global_position])
	world._on_spot("fishing_boat")
	var trip: FishingGame = world.fishing
	_check(world.fishing_open() and world.player.ui_is_open(), "the boat goes out and the player stands still")
	trip.rng.seed = 5
	trip.set_process(false)
	trip.pull()
	_check(trip.state == "wait", "Space casts")
	trip.pull()
	_check(trip.state == "missed" and trip.catches.is_empty(), "pulling too early catches nothing")
	trip._process(1.0)
	trip.pull()
	trip._process(FishingGame.WAIT_MAX)
	_check(trip.state == "bite", "then a fish bites")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/fishing.png")
	trip._process(1.0)
	_check(trip.state == "missed" and trip.catches.is_empty(), "too late and it is gone")
	var before := {}
	for id: String in FishingGame.FISH:
		before[id] = int(GameState.inventory.get(id, 0))
	for cast in 40:
		trip._process(1.0)
		trip.pull()
		trip._process(FishingGame.WAIT_MAX)
		trip.pull()
	var caught := 0
	for id: String in FishingGame.FISH:
		_check(int(trip.catches.get(id, 0)) > 0 and int(GameState.inventory.get(id, 0)) == before[id] + int(trip.catches[id]), "%s: %d caught and in the pack" % [id, int(trip.catches.get(id, 0))])
		caught += int(trip.catches.get(id, 0))
		GameState.remove_item(id, int(trip.catches.get(id, 0)))
	_check(caught == 40, "a pull at every bite is a fish every time")
	GameState.remove_item("black_risotto")
	if DisplayServer.get_name() != "headless":
		trip.queue_redraw()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/caught.png")
	trip.close()
	await get_tree().process_frame
	_check(not world.fishing_open() and not world.player.ui_is_open(), "Esc is back on the pier")
	world.set_flag("kiwis_spotted")
	world._on_spot("fishing_boat")
	_check(not world.fishing_open(), "no fishing with the Kiwis about")
	GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + "kiwis_spotted")

## Mare's fish counter on the quay and Nedo's cloth shop on the upper street:
## apart from each other and from Opto's house, each sells its goods, and
## both shut while the Kiwis are about.
func _check_shops() -> void:
	var food: StationStaff = world.shopkeepers.get("skamp_food")
	var cloth: StationStaff = world.shopkeepers.get("skamp_clothing")
	_check(food != null and cloth != null, "Skamp has a food seller and a clothier")
	if food == null or cloth == null:
		return
	var opto_house := Vector2(686, 226)
	for keeper: StationStaff in [food, cloth]:
		_check(keeper.visible and keeper.is_in_group("interactable") and world.area(keeper.global_position) == "village", "%s is outside and can be talked to" % keeper.display_name)
		_check(world.tiled_loader.get_walk_path(GameState.SKAMP_ARRIVAL, keeper.global_position).size() > 1, "%s can be walked to" % keeper.display_name)
		_check(keeper.global_position.distance_to(opto_house) > 200.0 and keeper.global_position.distance_to(world.marker("opto_stall")) > 200.0, "%s is away from Opto's house and stall" % keeper.display_name)
	_check(food.global_position.distance_to(cloth.global_position) > 250.0, "the two shops are apart (%d px)" % food.global_position.distance_to(cloth.global_position))
	var gold := GameState.gold
	GameState.gold = 500
	food.interact(world.player)
	var texts := _modal_texts()
	_check(ui._active_service_id == "skamp_food" and texts.contains("Grilled Langoustines") and texts.contains("Dried Figs") and texts.contains("Smoked Fish") and texts.contains("Fish Stew"), "Mare sells grilled langoustines, dried figs and fish")
	var had := int(GameState.inventory.get("grilled_langoustines", 0))
	_check(GameState.buy_item("grilled_langoustines") and int(GameState.inventory.get("grilled_langoustines", 0)) == had + 1, "grilled langoustines can be bought")
	_check(int(GameData.ITEMS["grilled_langoustines"]["heal"]) > int(GameData.ITEMS["smoked_fish"]["heal"]), "grilled langoustines heal more than smoked fish")
	ui.close_modal()
	cloth.interact(world.player)
	texts = _modal_texts()
	_check(ui._active_service_id == "skamp_clothing" and texts.contains("Russet Skamp Tunic") and texts.contains("Pine Skamp Tunic"), "Nedo sells the russet and pine tunics")
	ui.close_modal()
	var outfit := String(GameState.equipment.get("clothing", ""))
	for item: String in ["russet_tunic", "pine_tunic"]:
		var art := "player_%s.png" % GameData.ITEMS[item]["color"]
		_check(GameState.buy_item(item) and GameState.equip_item(item) and world.player._sprite.texture.resource_path.ends_with(art), "the %s is bought, worn and drawn (%s)" % [item, art])
	if not outfit.is_empty():
		GameState.equip_item(outfit)
	GameState.gold = gold
	# While the Kiwis are about, the shops shut and the keepers go inside.
	GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + "kiwis_spotted")
	world._sync_story()
	_check(not world.shops_open() and not food.visible and not food.is_in_group("interactable"), "the shops shut during the Kiwi alarm")
	world.open_shop("skamp_food")
	_check(ui._active_service_id != "skamp_food", "a shut shop opens no shop window")
	ui.close_modal()
	GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + "kiwis_spotted")
	world._sync_story()
	_check(world.shops_open() and food.visible and food.is_in_group("interactable"), "the shops open again")

func _modal_texts() -> String:
	var all := []
	for node in ui.find_children("*", "", true, false):
		if (node is Button or node is Label) and node.is_visible_in_tree():
			all.append(String(node.text))
	return "\n".join(all)

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _capture(label: String) -> void:
	var directory := OS.get_environment("SKAMP_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Skamp smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
