extends Node

## Phoenix: Malko's greeting on the warship's bridge, the walk out to the pad, the parade up the
## Grand Avenue with the crowd and the lines on the way, Gregorio on the
## balcony, the meeting in the great hall and the President's Library. Also: doors stay shut during the
## parade, every link leads to open ground in the right area, every place to
## use has its marker, the party is Donat and Opto, and saves load back into
## the parade, the meeting and the open city.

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
		_check(false, "Phoenix tests require an isolated save directory")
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
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
			"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["julius_met", "market_won", "eastgate_won", "farm_won", "luster_won", "yard_won", "palace_entered", "hall_won", "pjeskers_won",
			"cena_won", "ballroom_met", "ballroom_won", "nikola_thrown", "nikola_half", "nikola_beaten", "julius_erased", "dream_done"]:
		GameState.defeated_persistent_enemies.append("ambar_" + flag)
	_check(GameState.defeated_persistent_enemies.has(GameState.PHOENIX_UNLOCK_FLAG), "the flashback's flag unlocks Phoenix")
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("phoenix")
	await _frames(3)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the Lasta lands at Phoenix")
	if world == null:
		_finish()
		return
	_check(world.party != null and world.party.companions.size() == 2 and world.party_donat != null and world.party_opto != null, "Donat and Opto travel in the party")
	_check(world.party.companions[0] == world.party_donat and world.party.companions[1] == world.party_opto, "key 2 is Donat, key 3 is Opto")
	for id: String in world.SPOTS:
		_check(world.markers.has(id), "the place to use has its marker: " + id)
	for id: String in world.LINKS:
		_check(world.markers.has(String(world.LINKS[id])), "the link's far end has its marker: " + id)
	for index in world.PARADE.size():
		_check(world.markers.has(world.PARADE[index]), "the parade point has its marker: " + world.PARADE[index])
	_check(world.crowd.size() > 20 and world.crowd.all(func(p: Node2D) -> bool: return p.visible), "the crowd lines the avenue")
	_check(world.honour_guard.size() > 5 and world.honour_guard.all(func(s: StationStaff) -> bool: return s.visible), "an honour guard on the pad")

	# The greeting on the warship's bridge.
	_check(await _until(func() -> bool: return _scene_texts().contains("Welcome aboard"), 30), "Malko greets the party")
	_check(world.area() == "warship_bridge" and world.location_title() == "WARSHIP BRIDGE", "on the warship's bridge")
	_check(world.malko.global_position == world.marker("bridge_malko") and world.malko.visible, "Malko is on the bridge")
	_check(world.guards.filter(func(g: StationStaff) -> bool: return world.area(g.global_position) == "warship_bridge").size() == 3, "with three of the crew at the consoles")
	_check(_scene_texts().contains("boarding tube") and _scene_texts().contains("brought down Julius") and _scene_texts().contains("in tow"), "they cross over, Malko has heard of Julius, and the warship tows the Lasta down")
	_check(not world.has_flag("greeted") and world.story_status_text().contains("bridge"), "not greeted until the scene is over")
	# A save made before the greeting was over plays it again.
	ui._end_scene(Callable())
	GameState.defeated_persistent_enemies.erase("phoenix_greeted")
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving and loading before the greeting is over")
	world.apply_loaded_state()
	_check(await _until(func() -> bool: return _scene_texts().contains("Welcome aboard"), 30) and world.area() == "warship_bridge", "a load before the greeting plays it again on the bridge")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("greeted") and not world.has_flag("arrived") and world.warship_way_out(), "greeted; the way out of the warship is open")
	_check(world.malko.global_position == world.marker("malko_post") and not world.malko.walking, "Malko has gone ahead to the pad")
	_check(world.story_status_text().contains("ladder"), "the status says to go down the ladder")
	world.move_player(world.marker("bridge_ladder"))
	world._on_spot("bridge_ladder")
	_check(world.area() == "warship_hold", "down the ladder into the hold")
	# A save in the hold loads in the hold, with no scene.
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving in the hold")
	world.apply_loaded_state()
	await _frames(2)
	_check(world.area() == "warship_hold" and not ui.scene_playing(), "a load in the hold stays there, with nothing playing")
	world.move_player(world.marker("hold_ramp"))
	world._on_spot("hold_ramp")
	_check(world.area() == "city" and world.player.global_position == world.marker("warship_ramp_at"), "out down the ramp onto the pad")
	_check(world.location_title() == "PHOENIX · BREECIA", "the title names the city")
	_check(_scene_texts().contains("honour guard stands to attention") and _scene_texts().contains("For you!"), "the honour guard on the pad, and Malko says the city wants to see them")
	_check(not world.has_flag("arrived"), "not arrived until the pad scene is over")
	# A save on the pad before the parade plays the pad scene again.
	ui._end_scene(Callable())
	GameState.defeated_persistent_enemies.erase("phoenix_arrived")
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving on the pad")
	world.apply_loaded_state()
	_check(await _until(func() -> bool: return _scene_texts().contains("honour guard stands to attention"), 30), "a load on the pad plays the pad scene again")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("arrived") and world.parade_on() and world.malko.walking, "the parade starts with Malko leading")
	_check(world.story_status_text().contains("follow Malko"), "the status says to follow Malko")
	var before := world.player.global_position
	world._on_spot("palace_door")
	_check(world.player.global_position == before, "doors stay shut during the parade")
	_check(world.malko.walking and world.malko.index == 0, "Malko starts at the pad")

	# Malko waits when the player falls behind.
	world.player.global_position = world.marker("arrival") + Vector2(-90, 0)
	var malko_at := world.malko.global_position
	world.malko.step(0.5)
	_check(world.malko.global_position == malko_at, "Malko waits while the player is far behind")

	# A save in the parade loads Malko at the parade point nearest the player.
	world.player.global_position = world.marker("parade_6")
	world.capture_player_position()
	# Saves from before the bridge greeting have "arrived" and no "greeted".
	GameState.defeated_persistent_enemies.erase("phoenix_greeted")
	_check(GameState.save_game(), "saving in the parade")
	_check(GameState.load_game(), "loading the parade save")
	world.apply_loaded_state()
	# Two frames for the scene check; Malko may already have taken a step or two.
	await _frames(2)
	_check(world.parade_on() and world.malko.index == 6 and world.malko.global_position.distance_to(world.marker("parade_6")) < 3.0, "a load picks up the parade near the player")
	_check(not ui.scene_playing(), "and does not greet the party again")
	_check(world.malko.global_position.distance_to(world.marker("parade_6")) < 3.0, "an older save without the bridge greeting goes on with the parade")
	world.set_flag("greeted")

	# The parade from the start: the player stays close behind Malko.
	world.malko.start(0)
	world.player.global_position = world.malko.global_position
	var heard := ""
	for i in 800:
		if world.has_flag("parade_done"):
			break
		if ui.scene_playing():
			heard += _scene_texts()
			ui._end_scene(Callable())
			continue
		world.player.global_position = world.malko.global_position + Vector2(0, 8)
		world.malko.step(0.5)
	_check(world.has_flag("parade_done"), "Malko reaches the palace square")
	_check(heard.contains("cheer") and heard.contains("Great Bridge") and heard.contains("trade square"), "the crowd cheers and Malko shows the bridge and the trade square")
	_check(heard.contains("Nobody's waving"), "Donat notices who is not waving")
	_check(_scene_texts().contains("balcony") and world.balcony_gregorio.visible, "Gregorio steps out onto the balcony")
	_check(world.balcony_gregorio.z_index > 100 + int(world.marker("palace_bottom").y), "drawn in front of the palace")
	_check(await _until(func() -> bool: return world._camera.offset == PhoenixWorld.BALCONY_LOOK, 120), "the camera looks up at the balcony")
	ui._end_scene(Callable())
	await _frames(2)

	# The meeting.
	_check(world.area() == "great_hall" and world.location_title() == "THE GREAT HALL", "Malko takes the party into the great hall")
	_check(world.gregorio.visible and world.gregorio.global_position == world.marker("hall_gregorio"), "Gregorio waits in the hall")
	_check(world._camera.offset == Vector2.ZERO, "the camera is back on the party")
	_check(_scene_texts().contains("Thank you") and _scene_texts().contains("twenty years"), "Gregorio thanks them and tells of the twenty years of war")
	_check(_scene_texts().contains("Davor. I'm sorry") and _scene_texts().contains("He was a great man"), "Gregorio offers his condolences for Davor")
	_check(_scene_texts().contains("left the Order and came home") and _scene_texts().contains("Independent State of Breecia"), "and tells how the Admins founded Breecia")
	_check(_scene_texts().contains("KinderYouth") and _scene_texts().contains("ransom"), "and of Julius taking the KinderYouth for ransom")
	_check(_scene_texts().contains("favour"), "he will ask a favour later")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("gregorio_met"), "the meeting is recorded")
	_check(world.crowd.all(func(p: Node2D) -> bool: return not p.visible) and world.honour_guard.all(func(s: StationStaff) -> bool: return not s.visible), "the crowd and the honour guard have gone")
	_check(world.walkers.values().all(func(w: Node2D) -> bool: return w.visible), "citizens walk the city")
	_check(world.gregorio.global_position == world.marker("seat_gregorio") and world.malko.global_position == world.marker("seat_malko"), "Gregorio and Malko wait at the dinner table")
	_check(world.guests.values().all(func(g: Node2D) -> bool: return g.visible) and world.dancers.all(func(d: Node2D) -> bool: return d.visible), "the guests sit at the table and the dancers dance")
	_check(world.story_status_text().contains("banquet hall"), "the status points to the dinner")

	# Every link leads to open ground in the area of its far end.
	# The family's shack in the ghetto opens in step 4 after Krpa (PhoenixGhetto); until then
	# its door is shut and the link is tried from the inside.
	world.move_player(world.marker("shack_entrance"))
	world._on_spot("shack_entrance")
	_check(world.player.global_position == world.marker("shack_entrance") and _scene_texts().contains("tied shut"), "the family's shack is shut before step 4")
	ui._end_scene(Callable())
	# The old quarry adit is boarded shut until the storm on the school (PhoenixStorm);
	# its link is tried from the inside.
	world.move_player(world.marker("quarry_adit"))
	world._on_spot("quarry_adit")
	_check(world.player.global_position == world.marker("quarry_adit"), "the old quarry adit is boarded shut before the storm")
	for id: String in world.LINKS:
		if id in ["shack_entrance", "quarry_adit"]:
			continue
		world.move_player(world.marker(id))
		world._on_spot(id)
		var far := world.marker(String(world.LINKS[id]))
		var at := world.player.global_position
		_check(at == far and world.tiled_loader.is_walkable_position(at) and world.area(at) != "", "the link leads to open ground: " + id)
	world.move_player(world.marker("field_centre"))
	_check(world.location_title() == "THE ARENA", "the field is the arena")
	world.move_player(world.marker("arrival"))

	# Talks and looks.
	world._on_spot("front_map")
	_check(_scene_texts().contains("LENOVIJA"), "the map of the front has Lenovija crossed out")
	ui._end_scene(Callable())
	world.talk_to_veki()
	_check(_scene_texts().contains("fork"), "Veki is at the dinner")
	ui._end_scene(Callable())
	world.walkers["lenovijan_old_man"].interact(world.player)
	_check(_scene_texts().contains("There is no Lenovija"), "a Lenovijan in the ghetto")
	ui._end_scene(Callable())

	# The President's Library, through the great hall's east door.
	world.move_player(world.marker("hall_library"))
	world._on_spot("hall_library")
	_check(world.area() == "library" and world.location_title() == "THE LIBRARY", "the great hall's east door leads into the library")
	world._on_spot("library_shelves")
	await _frames(1)
	var book := _modal_texts()
	_check(ui.modal_overlay.visible and book.contains("left the Order") and book.contains("Independent State of Breecia"), "the library tells how Breecia was founded")
	_check(book.contains("the Volcano of Thought") and book.contains("the Flame of Breecia"), "the library lists the President's titles")
	_check(book.contains("LONG LIVE PRESIDENT GREGORIO") and book.contains("Lenovija") and book.contains("KinderYouth"), "praising Gregorio, with Lenovija and the KinderYouth told the State's way")
	ui.close_modal()
	world._on_spot("founding_case")
	_check(_scene_texts().contains("Five signatures"), "the founding declaration in its case")
	ui._end_scene(Callable())
	world.move_player(world.marker("arrival"))

	# A save after the square and before the meeting plays the meeting again.
	GameState.defeated_persistent_enemies.erase("phoenix_gregorio_met")
	world.move_player(world.marker("square_party"))
	world.capture_player_position()
	_check(GameState.save_game(), "saving before the meeting")
	_check(GameState.load_game(), "loading it")
	world.apply_loaded_state()
	_check(await _until(func() -> bool: return _scene_texts().contains("KinderYouth"), 30) and world.area() == "great_hall", "a load before the meeting plays it in the great hall")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("gregorio_met"), "and the meeting is recorded again")

	# A save in the open city loads there through main.
	world.move_player(world.marker("walk_trade_s"))
	world.capture_player_position()
	_check(GameState.save_game(), "saving in the city")
	var save := JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH)) as Dictionary
	_check(int(save["schema"]) == GameState.SAVE_SCHEMA and save["current_planet"] == "phoenix", "the save is on Phoenix with the new schema")
	_check(game._load_saved_game(), "the save loads")
	await _frames(2)
	world = game.world as PhoenixWorld
	_check(world != null and world.player.global_position.distance_to(world.marker("walk_trade_s")) < 9.0, "back on the trade square")
	_check(not ui.scene_playing(), "with nothing playing again")

	# The dinner: through the great hall's east door and the portrait corridor.
	world.move_player(world.marker("hall_dinner"))
	world._on_spot("hall_dinner")
	_check(world.area() == "portrait_corridor" and world.location_title() == "PORTRAIT CORRIDOR", "the great hall's second east door leads into the portrait corridor")
	world.move_player(world.marker("corridor_banquet"))
	world._on_spot("corridor_banquet")
	_check(world.area() == "banquet_hall" and world.location_title() == "BANQUET HALL", "the corridor leads into the banquet hall")
	_check(_scene_texts().contains("General") and _scene_texts().contains("Sit, sit"), "Gregorio welcomes the party to the table")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.party_donat.global_position == world.marker("seat_donat") and world.party_opto.global_position == world.marker("seat_opto"), "Donat and Opto sit down")
	var dancer_at := world.dancers[0].global_position
	await _frames(20)
	_check(world.dancers[0].global_position != dancer_at, "the kolo turns")
	world.guests["olgra"].interact(world.player)
	_check(_scene_texts().contains("Skamp"), "Olgra knows who Opto is")
	ui._end_scene(Callable())
	world.move_player(world.marker("banquet_door_at"))
	_check(world.tiled_loader.get_walk_path(world.marker("banquet_door_at"), world.marker("banquet_kitchen_at")).size() > 0, "the way round the table to the kitchen door is open")
	await _frames(30)
	_check(world.party_donat.global_position.distance_to(world.marker("seat_donat")) < 2.0, "Donat stays in his seat while the player walks round")
	world.move_player(world.marker("seat_mc") + Vector2(0, 10))
	world._on_spot("seat_mc")
	_check(_scene_texts().contains("Davor") and _scene_texts().contains("Olgra is not an Admin") and _scene_texts().contains("with the Sokoli now"), "the toasts, the KUD and Olgra")
	ui._end_scene(Callable())
	_check(world.courier.visible, "a soldier comes in")
	_check(await _until(func() -> bool: return _scene_texts().contains("Rock 77"), 400), "and brings the news from Rock 77")
	_check(world.courier.global_position == world.marker("dinner_soldier_stop"), "he stops at Gregorio's chair")
	_check(_scene_texts().contains("our children, for money") and _scene_texts().contains("To watch"), "the transfer for money, and the Lastans agree to come")
	ui._end_scene(Callable())
	await _frames(4)
	_check(GameState.defeated_persistent_enemies.has("phoenix_dinner_done"), "the dinner is recorded")
	_check(GameState.current_planet == "rock77", "the party flies to Rock 77")

	# Back from Rock 77: Gregorio asks for the children, and Donat says no.
	GameState.defeated_persistent_enemies.append("rock77_done")
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and await _until(func() -> bool: return _scene_texts().contains("Stop it, and bring them home"), 30), "back in Phoenix, Gregorio asks them to stop the handover")
	_check(world.area() == "palace_upper", "in the President's study")
	_check(_scene_texts().contains("The Republic outbid me") and _scene_texts().contains("\nNo.\n") and _scene_texts().contains("I'm not going"), "the Republic outbid him, and Donat says no")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("kids_asked") and world.gregorio.global_position == world.marker("upper_gregorio"), "the request is recorded; Gregorio is in the council room")
	_check(not world.guests["olgra"].visible and not world.dancers[0].visible, "the banquet hall is empty again")
	_finish()

func _scene_texts() -> String:
	var texts := ""
	for line: Dictionary in ui._scene_lines:
		texts += String(line["text"]) + "\n"
	return texts

func _modal_texts() -> String:
	var all := []
	for node in ui.modal_content.find_children("*", "", true, false):
		if (node is Button or node is Label) and node.is_visible_in_tree():
			all.append(String(node.text))
	return "\n".join(all)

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
	print("Phoenix smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
