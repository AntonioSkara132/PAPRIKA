extends Node

## Rock 77: the map (every place to use has its marker, every link leads to
## open ground in the right area, the important places can be walked to, the
## ledge only by its steps), the arrival, the walk to the meeting ground and
## the meeting, the Republic ship landing and its five walking over, the
## bidding, Sevina's spears round Gregorio and Donat, the sale to the
## Republic, both groups going back to their ships and both ships taking off,
## the last scene and the flight back to Phoenix. Saves at each step load back
## into that step.

var game: Node
var world: Rock77World
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Rock 77 tests require an isolated save directory")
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
	for flag: String in ["julius_erased", "dream_done"]:
		GameState.defeated_persistent_enemies.append("ambar_" + flag)
	for flag: String in ["greeted", "arrived", "parade_done", "gregorio_met", "dinner_done"]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	_check(GameState.defeated_persistent_enemies.has(GameState.ROCK77_UNLOCK_FLAG), "the dinner in Phoenix unlocks Rock 77")
	_check(GameState.travel_fare("rock77") < 0, "Rock 77 cannot be reached by free travel")
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("rock77")
	await _frames(3)
	world = game.world as Rock77World
	_check(world != null and GameState.current_planet == "rock77", "the Lasta lands on Rock 77")
	if world == null:
		_finish()
		return
	_check(world.party != null and world.party.companions.size() == 2, "Donat and Opto travel in the party")
	_check(world.party.companions[0] == world.party_donat and world.party.companions[1] == world.party_opto, "key 2 is Donat, key 3 is Opto")
	_check(world.area() == "rock" and world.location_title() == "ROCK 77", "on the rock")
	_check_map()

	# The arrival.
	_check(await _until(func() -> bool: return _scene_texts().contains("Three ships"), 30), "the arrival scene shows the three ships")
	_check(world.veki.visible and world.veki.global_position == world.marker("veki_post"), "Veki stays by the Lasta")
	_check(world.sokoli_ship.visible and world.gregorio.visible and world.sokoli_statics.values().all(func(s: Node2D) -> bool: return s.visible), "the Sokoli ship, Gregorio and the Sokoli are there")
	_check(world.sokoli_statics["cena"].modulate.a < 1.0, "Cena is drawn see-through")
	_check(world.kud.size() == 4 and world.kud.values().all(func(k: Node2D) -> bool: return k.visible), "the four of the KUD stand by the warship")
	# A save before the arrival is over plays it again.
	ui._end_scene(Callable())
	GameState.defeated_persistent_enemies.erase("rock77_landed")
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving before the arrival is over")
	world.apply_loaded_state()
	_check(await _until(func() -> bool: return _scene_texts().contains("Three ships"), 30), "a load before the end of the arrival plays it again")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("landed") and not world.has_flag("met"), "landed")
	_check(world.story_status_text().contains("meeting ground"), "the status points to the meeting ground")

	# Exploring before the meeting: links, looks, talks.
	for id: String in world.LINKS:
		world.move_player(world.marker(id))
		world._on_spot(id)
		var far := world.marker(String(world.LINKS[id]))
		var at := world.player.global_position
		_check(at == far and world.tiled_loader.is_walkable_position(at) and world.area(at) != "", "the link leads to open ground: " + id)
		ui._end_scene(Callable())
	for id: String in ["lasta_hold", "sokoli_hold", "breecia_hold", "airlock", "mess", "container", "cold_store"]:
		world.move_player(world.marker(id + "_rect_origin") + (world.marker(id + "_rect_end") - world.marker(id + "_rect_origin")) * 0.5)
		_check(world.location_title() == String(world.AREAS[id]), "the title names the area: " + id)
	world.move_player(world.marker("sokoli_hold_ramp_at"))
	world._on_spot("hammocks")
	_check(_scene_texts().contains("not on this ship"), "the hammocks show the children are not on the Sokoli ship")
	ui._end_scene(Callable())
	# A save in a room loads in the room.
	world.move_player(world.marker("cold_hatch_at"))
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving in the cold store")
	world.apply_loaded_state()
	await _frames(2)
	_check(world.area() == "cold_store" and not ui.scene_playing(), "a load in the cold store stays there, with nothing playing")
	world.move_player(world.marker("arrival"))
	world._on_spot("star_chart")
	_check(_scene_texts().contains("DON'T"), "a look at the star chart")
	ui._end_scene(Callable())
	world.sokoli_statics["flasta"].interact(world.player)
	_check(_scene_texts().contains("errand boys"), "Flasta talks down to the party")
	ui._end_scene(Callable())
	world.talk_to_veki()
	_check(_scene_texts().contains("engine warm"), "Veki keeps the engine warm")
	ui._end_scene(Callable())
	await _frames(2)
	_check(not ui.scene_playing() and not world.has_flag("met"), "nothing starts while the party is by the Lasta")
	# A save on the rock loads there through main.
	world.move_player(world.marker("survey_flag") + Vector2(0, 20))
	world.capture_player_position()
	_check(GameState.save_game(), "saving on the rock")
	var save := JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH)) as Dictionary
	_check(int(save["schema"]) == GameState.SAVE_SCHEMA and save["current_planet"] == "rock77", "the save is on Rock 77 with the new schema")
	_check((save["planet_positions"] as Dictionary).has("rock77") and (save["planet_positions"] as Dictionary).size() == GameState.PLANETS.size(), "the save has every planet position")
	_check(game._load_saved_game(), "the save loads")
	await _frames(2)
	world = game.world as Rock77World
	_check(world != null and world.player.global_position.distance_to(world.marker("survey_flag") + Vector2(0, 20)) < 9.0, "back by the survey flag")

	# The meeting: walking onto the meeting ground starts it.
	world.move_player(world.marker("arrival"))
	await _frames(2)
	world.player.global_position = world.marker("meet_party") + Vector2(-60, 20)
	_check(await _until(func() -> bool: return _scene_texts().contains("Two hundred thousand"), 30), "near the meeting ground the meeting starts")
	var talk := _scene_texts()
	_check(talk.contains("KinderYouth") and talk.contains("Not here") and talk.contains("Only we know where"), "the Sokoli sell the KinderYouth children, who are not on the rock")
	_check(talk.contains("Three hundred a head") and talk.contains("Breecia buys its children back"), "Gregorio bids")
	_check(talk.contains("Another buyer is running late"), "Flasta says another buyer is running late")
	_check(world.standoff_on(), "the standoff has started")
	_check_standoff_places()
	# A save while the Republic ship is landing starts the standoff again from the meeting.
	ui._end_scene(Callable())
	await _frames(20)
	_check(world.republic_ship.visible, "the Republic ship is coming down")
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving in the standoff")
	world.apply_loaded_state()
	await _frames(2)
	_check(not world.has_flag("met") and not world.republic_ship.visible and world.republic.values().all(func(p: Node2D) -> bool: return not p.visible), "a load in the standoff takes the Republic ship away again")
	_check(await _until(func() -> bool: return _scene_texts().contains("Two hundred thousand") and world.standoff_on(), 30), "and, standing by the meeting ground, the meeting starts again from the beginning")

	# The Republic ship lands and its five walk over.
	ui._end_scene(Callable())
	_check(world.republic_ship.visible, "the Republic ship comes down")
	_check(world.republic_ship.texture.resource_path.ends_with("kizaru_ship_side.png"), "it is the yellow Republic ship")
	var home := world.marker("republic_ship_at") - Vector2(0, world.republic_ship.texture.get_height())
	_check(await _until(func() -> bool: return world.republic_ship.position.distance_to(home) < 2.0, 60 * 5), "it lands on open ground south of the meeting ground")
	_check(await _until(func() -> bool: return _scene_texts().contains("Istrator of the Republic"), 60 * 10), "the five walk over and the standoff scene plays")
	for id: String in world.REPUBLIC_ORDER:
		var person: Node2D = world.republic[id]
		_check(person.visible and person.global_position.distance_to(world.marker("rep_" + id)) < 9.0, "the Republic stands in the south: " + id)
	_check((world.republic["dvornik"].get_child(0) as Sprite2D).texture.resource_path.ends_with("dvornik_plain.png"), "Dvornik is in his plain coat")
	_check((world.republic["sevina"].get_child(0) as Sprite2D).texture.resource_path.ends_with("republic/sevina.png"), "Sevina is the Duellist Captain")
	var standoff := _scene_texts()
	_check(standoff.contains("Four hundred") and standoff.contains("Eight hundred a head") and standoff.contains("Nine hundred"), "Sevina and Gregorio bid against each other")
	_check(standoff.contains("deliver them alive") and not standoff.contains("Weapons, boy") and standoff.contains("could not pay nine hundred"), "Sevina conceals her intentions from the sellers; Breecia cannot pay")
	_check(standoff.contains("Did I say you could move?"), "Gregorio steps forward and Sevina stops him")
	_check(world.standoff_on() and not world.has_flag("met"), "the standoff is still on")

	# Sevina's spears, then the sale.
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.spears.size() == 14, "spears come up around Gregorio and Donat (%d)" % world.spears.size())
	var near_gregorio := world.spears.filter(func(s: Sprite2D) -> bool: return s.global_position.distance_to(world.gregorio.global_position) < 80.0).size()
	var near_donat := world.spears.filter(func(s: Sprite2D) -> bool: return s.global_position.distance_to(world.party_donat.global_position) < 80.0).size()
	_check(near_gregorio >= 7 and near_donat >= 7, "a ring of spears round each (%d, %d)" % [near_gregorio, near_donat])
	var aimed := world.spears.all(func(s: Sprite2D) -> bool:
		var tip := s.global_position + Vector2(0, -27).rotated(s.rotation)
		var targets: Array[Node2D] = [world.gregorio, world.party_donat]
		return targets.any(func(t: Node2D) -> bool:
			var chest := t.global_position + Vector2(0, -16)
			return tip.distance_to(chest) < s.global_position.distance_to(chest) and tip.distance_to(chest) > 1.0 and tip.distance_to(chest) < 16.0))
	_check(aimed, "every spear points at its target and stops just short of it")
	_check(world.party_donat.health == world.party_donat.max_health and world.player.process_mode == Node.PROCESS_MODE_DISABLED, "nobody is hurt and nobody moves")
	_check(await _until(func() -> bool: return _scene_texts().contains("Sold. To the Republic"), 60 * 4), "the Sokoli sell to the Republic")
	var sold := _scene_texts()
	_check(sold.contains("A million a head") and sold.contains("we'll tell you where and when"), "a million a head, and the handover is later, where the Sokoli say")
	_check(sold.contains("Build a library") and sold.contains("wipe your feet"), "Sevina and Dvornik have their last words")

	# Both groups go back to their ships, and both ships take off.
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("met"), "the sale is recorded")
	_check(world.spears.is_empty(), "the spears go back into the rock")
	var sokoli_in_trench := false
	var sokoli_rose := false
	var republic_rose := false
	var frames := 0
	while frames < 60 * 40 and world.standoff_on():
		await _frames(1)
		frames += 1
		for who: Node2D in world._walking:
			if world.sokoli_statics.values().has(who) and who.global_position.distance_to(world.marker("retreat_02")) < 20.0:
				sokoli_in_trench = true
		sokoli_rose = sokoli_rose or world.sokoli_ship.position.y < world._ship_home(world.sokoli_ship).y - 40.0
		republic_rose = republic_rose or world.republic_ship.position.y < world._ship_home(world.republic_ship).y - 40.0
	print("Rock 77 departure: %.1f s" % (frames / 60.0))
	_check(sokoli_in_trench, "the Sokoli go back down the mining trench")
	_check(sokoli_rose and republic_rose, "both ships take off")
	_check(not world.standoff_on() and not world.sokoli_ship.visible and not world.republic_ship.visible, "both ships are gone (%.1f s)" % (frames / 60.0))
	_check(world.republic.values().all(func(p: Node2D) -> bool: return not p.visible) and world.sokoli_statics.values().all(func(p: Node2D) -> bool: return not p.visible), "and everyone on them")
	_check(not world._spots["sokoli_ramp"].visible, "the Sokoli ramp is gone")
	_check(world.player.process_mode == Node.PROCESS_MODE_INHERIT and world.player.is_in_group("party_target") and world.party_donat.fights, "the party can move again")
	_check(world._camera.get_parent() == world.controlled_actor(), "the camera is back on the player")

	# The last scene.
	_check(await _until(func() -> bool: return _scene_texts().contains("I could not match it"), 30), "Gregorio could not match the Republic")
	var after := _scene_texts()
	_check(after.contains("The Republic kills hackers") and after.contains("kill the kids"), "the crew knows Republic custody means death, not recruitment")
	_check(after.contains("There will be a handover") and after.contains("one finger"), "the handover is coming; Donat remembers the spears")
	_check(world.gregorio.visible and world.gregorio.global_position.distance_to(world.marker("meet_gregorio")) < 9.0, "Gregorio stands on the meeting ground")
	# A save after the standoff plays the last scene again.
	world.capture_player_position()
	_check(GameState.save_game() and GameState.load_game(), "saving after the standoff")
	world.apply_loaded_state()
	_check(await _until(func() -> bool: return _scene_texts().contains("I could not match it"), 30) and not world.standoff_on() and not world.republic_ship.visible, "a load after the standoff plays the last scene with both ships gone")
	ui._end_scene(Callable())
	await _frames(4)
	_check(GameState.defeated_persistent_enemies.has("rock77_done"), "Rock 77 is recorded as done")
	_check(GameState.current_planet == "phoenix" and game.world is PhoenixWorld, "the party flies back to Phoenix")
	_check(await _until(func() -> bool: return _scene_texts().contains("Find out where the handover is"), 30), "where Gregorio asks them to stop the handover")
	ui._end_scene(Callable())
	_finish()

## The map: markers, walkable points, ways to the important places, and the
## ledge closed but for its steps.
func _check_map() -> void:
	for id: String in world.SPOTS:
		_check(world.markers.has(id), "the place to use has its marker: " + id)
	for id: String in world.LINKS:
		_check(world.markers.has(String(world.LINKS[id])), "the link's far end has its marker: " + id)
	for id: String in ["arrival", "veki_post", "gregorio_wait", "meet_party", "meet_gregorio", "stand_gregorio", "stand_party", "standoff_view", "landing_view", "sokoli_ship_at", "republic_ship_at", "rep_ramp",
			"beacon_lamp", "retreat_00", "ledge_party_0", "ledge_party_1", "ledge_party_2", "ledge_centre"]:
		_check(world.markers.has(id), "the marker is there: " + id)
	for k in 4:
		for prefix: String in ["kud_", "meet_kud_", "stand_kud_", "ledge_kud_"]:
			_check(world.markers.has(prefix + str(k)), "the marker is there: %s%d" % [prefix, k])
	var start := world.marker("arrival")
	for id: String in ["meet_party", "meet_gregorio", "gregorio_wait", "stand_gregorio", "stand_party", "rep_sevina", "rep_misko", "rep_ramp", "ledge_party_0",
			"ledge_party_1", "ledge_party_2", "ledge_kud_0", "ledge_kud_3", "kud_0", "kud_3", "lasta_ramp_at", "sokoli_ramp_at", "breecia_ramp_at",
			"outpost_door_at", "retreat_00", "sokoli_ramp"]:
		var to := world.tiled_loader.nearest_walkable_position(world.marker(id))
		_check(world.tiled_loader.get_walk_path(start, to).size() > 0, "there is a way from the Lasta to " + id)
	# Every point of the Sokoli's way back is open, and the way joins up.
	var k := 0
	var last := world.marker("sokol_flasta")
	while world.markers.has("retreat_%02d" % k):
		var point := world.marker("retreat_%02d" % k)
		_check(world.tiled_loader.is_walkable_position(point), "the way back is open at retreat_%02d" % k)
		_check(world.tiled_loader.get_walk_path(world.tiled_loader.nearest_walkable_position(last), point).size() > 0, "the way back joins up at retreat_%02d" % k)
		last = point
		k += 1
	_check(k >= 3, "the trench has its retreat points (%d)" % k)
	# The way up onto the ledge goes by its steps.
	var path := world.tiled_loader.get_walk_path(start, world.tiled_loader.nearest_walkable_position(world.marker("ledge_centre")))
	var steps := Vector2(724, 636)
	var by_steps := false
	for point in path:
		by_steps = by_steps or point.distance_to(steps) < 40.0
	_check(path.size() > 0 and by_steps, "the way onto the ledge goes up its steps")
	# The rooms: each link's far end is open.
	for id: String in world.LINKS:
		_check(world.tiled_loader.is_walkable_position(world.marker(String(world.LINKS[id]))), "the far end of the link is open: " + id)

## In the standoff: everyone in their place, the player unable to move, the
## camera off the player.
func _check_standoff_places() -> void:
	_check(world.gregorio.global_position.distance_to(world.marker("stand_gregorio")) < 9.0, "Gregorio stands in the north-east")
	_check(world.kud["bojko"].global_position.distance_to(world.marker("stand_kud_3")) < 9.0, "the KUD stand behind him")
	_check(world.player.global_position.distance_to(world.marker("stand_party")) < 9.0, "the party stands beside him")
	_check(world.sokoli_statics.values().all(func(s: Node2D) -> bool: return s.visible), "the Sokoli stand in the west")
	_check(not world.player.is_in_group("party_target") and world.player.process_mode == Node.PROCESS_MODE_DISABLED, "the player watches and cannot move")
	_check(not world.party_donat.fights and not world.party_opto.fights, "Donat and Opto do not fight")
	_check(world._camera.get_parent() == world.view_point, "the camera watches the meeting ground")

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
	print("Rock 77 smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
