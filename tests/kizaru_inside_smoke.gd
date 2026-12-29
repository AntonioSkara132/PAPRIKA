extends Node

## The inside of Dvornik's Istrator ship (SmokvaWorld, maps/smokva.tmj from
## tools/build_smokva_world.py and tools/kizaru_interior_map.py): crossing the
## chain from the Lasta, the three decks and every stair, ladder and the
## laundry chute between them (the whole party comes along), the bolted door
## between the Trophy Room and the gallery, the route to the bridge, the
## things to look at, the bunks, the way back up the chain, and a load aboard.
## Then the fight on the bridge with Zvonko and Mladen (KizaruAdmin): it starts
## when the party walks in, Mladen seals the door, Krešo is at the wheel, a
## knockout starts it again, a load on the bridge starts it again, and beating
## both frees Krešo and opens the door.

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Istrator inside tests require an isolated save directory")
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
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning"]:
		GameState.defeated_persistent_enemies.append(flag)
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met", "opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	for flag: String in ["seen", "moving_shield_done", "two_rings_done", "golden_armor_done", "repeat_done", "turtles_hooked", "turtles_done", "hook", "kizaru_ship_beaten"]:
		GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null and smokva.flight() == "skamp" and smokva.skamp_flight_flag("kizaru_ship_beaten"), "on the Lasta over Smokva, the Istrator ship on the chain")
	if smokva == null:
		_finish()
		return
	ui.cancel_scene()
	await _check_crossing()
	await _check_links()
	await _check_doors()
	await _check_spots()
	await _check_load()
	await _check_fight()
	_finish()

func _check_crossing() -> void:
	smokva._talk_to_veki()
	_check(ui._scene_choices.size() == 2 and String(ui._scene_choices[0]["label"]).contains("chain"), "Veki offers to let the party cross the chain")
	ui.cancel_scene()
	smokva.cross_to_kizaru()
	await _frames(2)
	_check(smokva.area() == "kz_main" and smokva.in_kizaru() and smokva.in_ship() and smokva.in_flight(), "across the chain onto the Istrator ship's main deck")
	_check(smokva.location_title() == "ISTRATOR SHIP · MAIN DECK", "the title names the deck")
	_check(_scene_texts().contains("coat room"), "the first crossing has its scene")
	_check(smokva.story_status_text().contains("Find the bridge"), "the status tells the player to find the bridge")
	_check(_party_with_player(), "Donat, Davor and Opto come across too")
	_check(smokva.kizaru_fog.size() == 3 and _seen("kz_main_entry") and not _seen("kz_main_bridge_wheel") and not _seen("kz_main_desk") and not _seen("kz_lower_brig"), "only the coat room is lit; the rest of the ship is dark")
	_skip()
	ui.cancel_scene()
	smokva.cross_to_kizaru()
	_check(not ui.scene_playing(), "the scene plays only the first time")
	_check(smokva._area_rect() == smokva.kz_rects["kz_main"], "the camera keeps to the main deck")
	await _capture("main_coat_room")
	for id: String in ["kz_main_gallery", "kz_main_bath", "kz_main_desk", "kz_upper_microphone", "kz_upper_tea", "kz_lower_engine", "kz_lower_brig", "kz_lower_springs"]:
		smokva.move_player(smokva.marker(id))
		await _capture(id.trim_prefix("kz_"))

func _check_links() -> void:
	for link: String in SmokvaWorld.KZ_LINKS:
		var a: String = SmokvaWorld.KZ_LINKS[link][1]
		var b: String = SmokvaWorld.KZ_LINKS[link][2]
		var down_from := a if SmokvaWorld.KZ_DECK_ORDER[a] < SmokvaWorld.KZ_DECK_ORDER[b] else b
		var up_from := b if down_from == a else a
		for pair: Array in [[a, b], [b, a]]:
			var from: String = pair[0]
			var to: String = pair[1]
			smokva.move_player(smokva.marker("kz_%s_%s" % [from, link]))
			_check(smokva.area() == "kz_" + from, "%s: the %s end is on the %s deck" % [link, from, from])
			_check(smokva.tiled_loader.is_walkable_position(smokva.marker("kz_%s_%s" % [from, link])), "%s: its %s end is on open floor" % [link, from])
			smokva._spots["kz_%s_%s" % [from, link]].interact(smokva.player)
			ui.cancel_scene()
			if SmokvaWorld.KZ_LINKS[link][0] == "laundry chute" and from == up_from:
				_check(smokva.area() == "kz_" + from, "the laundry chute cannot be climbed")
				continue
			_check(smokva.area() == "kz_" + to, "%s takes the party from the %s deck to the %s deck" % [link, from, to])
			_check(_party_with_player(), "%s: the whole party comes along" % link)
	_check(smokva._spots["kz_main_C4"].text.contains("Slide down") and smokva._spots["kz_lower_C4"].text.contains("Look up"), "the chute's spots say it goes down only")
	_check(smokva._spots["kz_main_C1"].text == "Go up the spiral stair" and smokva._spots["kz_upper_C1"].text == "Go down the spiral stair", "the stair spots say up and down")

func _check_doors() -> void:
	var loader := smokva.tiled_loader
	_check(loader.has_group("kz_shortcut") and loader.group_blocked("kz_shortcut"), "the Trophy Room's door to the gallery starts bolted")
	_check(smokva._kizaru_doors["kz_shortcut"].visible and smokva._kizaru_doors["kz_bridge"].visible, "the bolted doors are drawn")
	smokva.move_player(smokva.marker("kz_main_shortcut_gallery"))
	await _capture("shortcut_bolted")
	_check(loader.has_group("kz_bridge") and loader.group_blocked("kz_bridge"), "the bridge door is bolted until both its bolts are drawn (tests/kizaru_obstacles_smoke.gd)")
	var entry := smokva.marker("kz_main_entry")
	_check(loader.get_walk_path(entry, smokva.marker("kz_main_trophies")).is_empty(), "the Trophy Room cannot be walked to from the coat room on the main deck alone")
	_check(not loader.get_walk_path(entry, smokva.marker("kz_main_C1")).is_empty() and not loader.get_walk_path(smokva.marker("kz_main_C2"), smokva.marker("kz_main_trophies")).is_empty(),
		"the way goes up the spiral stair and down the far stairs to the Armoury and the Trophy Room")
	_check(not loader.get_walk_path(smokva.marker("kz_upper_C1"), smokva.marker("kz_upper_C2")).is_empty(), "on the upper deck the spiral stair and the far stairs are joined")
	_check(not loader.get_walk_path(smokva.marker("kz_main_C2"), smokva.marker("kz_main_bridge_door")).is_empty(), "from the far stairs the Records Office leads to the bridge door")
	smokva.move_player(smokva.marker("kz_main_shortcut_gallery"))
	smokva._spots["kz_main_shortcut_gallery"].interact(smokva.player)
	_check(_scene_texts().contains("Bolted from the other side") and loader.group_blocked("kz_shortcut"), "from the gallery the door is bolted")
	ui.cancel_scene()
	smokva.move_player(smokva.marker("kz_main_shortcut"))
	smokva._spots["kz_main_shortcut"].interact(smokva.player)
	ui.cancel_scene()
	_check(smokva.skamp_flight_flag("kz_shortcut_open") and not loader.group_blocked("kz_shortcut"), "unbolted from the Trophy Room side, the door opens")
	_check(not smokva._kizaru_doors["kz_shortcut"].visible, "and is no longer drawn shut")
	_check(not loader.get_walk_path(smokva.marker("kz_main_trophies"), entry).is_empty(), "and the Trophy Room has a short way back to the coat room")
	_check(smokva._spots["kz_main_shortcut"].text == "Look at the door", "the spot no longer offers to unbolt it")
	smokva.kizaru_fight_active = true
	smokva._sync_kizaru_doors()
	_check(loader.group_blocked("kz_bridge") and loader.get_walk_path(smokva.marker("kz_main_bridge_mc"), smokva.marker("kz_main_desk")).is_empty(), "sealed in a fight, the bridge door shuts the bridge off")
	_check(not loader.get_walk_path(smokva.marker("kz_main_bridge_mc"), smokva.marker("kz_main_bridge_zvonko")).is_empty(), "the whole bridge is one room to fight in")
	smokva.kizaru_fight_active = false
	smokva._sync_kizaru_doors()
	smokva.move_player(smokva.marker("kz_main_bridge_mc"))
	_check(smokva.location_title() == "ISTRATOR SHIP · THE BRIDGE", "the bridge has its own title")

func _check_spots() -> void:
	for id: String in SmokvaWorld.KZ_SPOTS:
		_check(smokva.markers.has(id), "the map has a marker for " + id)
		_check(smokva.tiled_loader.is_walkable_position(smokva.marker(id)), id + " is on open floor")
		var deck := "kz_" + id.get_slice("_", 1)
		_check(smokva.area(smokva.marker(id)) == deck, id + " is on its deck")
	for id: String in SmokvaWorld.KZ_LOOKS:
		smokva.move_player(smokva.marker(id))
		smokva._spots[id].interact(smokva.player)
		_check(ui.scene_playing() and _scene_texts().length() > 20, id + " has something to say")
		ui.cancel_scene()
	GameState.health = 10
	smokva.move_player(smokva.marker("kz_lower_bunks"))
	smokva._spots["kz_lower_bunks"].interact(smokva.player)
	ui.cancel_scene()
	_check(GameState.health == GameState.max_health, "a bunk on the lower deck restores health")
	smokva.move_player(smokva.marker("kz_main_hole"))
	smokva._spots["kz_main_hole"].interact(smokva.player)
	ui.cancel_scene()
	_check(smokva.area() == "deck" and smokva.in_flight() and _party_with_player(), "the hole leads back up the chain to the Lasta's top deck, with everyone")

func _check_load() -> void:
	smokva.cross_to_kizaru()
	smokva.move_player(smokva.marker("kz_upper_microphone"))
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading aboard the Istrator ship")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	ui.cancel_scene()
	_check(smokva != null and smokva.area() == "kz_upper" and smokva.in_flight(), "a load aboard puts the party back on the upper deck, still in flight")
	await _frames(2)
	_check(_seen("kz_main_entry") and _seen("kz_upper_microphone") and not _seen("kz_main_bridge_wheel"), "the rooms seen stay lit after a load, the others stay dark")
	_check(not smokva.tiled_loader.group_blocked("kz_shortcut"), "the unbolted door stays open after a load")

func _check_fight() -> void:
	_check(is_instance_valid(smokva.kizaru_hostage) and smokva.kizaru_hostage.position == smokva.marker("kz_kreso"), "Krešo is chained to the wheel before the fight")
	_check(not smokva.kizaru_fight_active, "no fight before the party reaches the bridge")
	# The bridge door's two bolts (tests/kizaru_obstacles_smoke.gd checks drawing them).
	_check(smokva.tiled_loader.group_blocked("kz_bridge"), "the bridge door is bolted before the bolts are drawn")
	smokva.set_skamp_flight_flag("kz_lever_pulled")
	smokva.set_skamp_flight_flag("kz_cage_bolt")
	smokva.kizaru_obstacles.reset_doors()
	_check(not smokva.tiled_loader.group_blocked("kz_bridge"), "with both drawn it opens")
	smokva.move_player(smokva.marker("kz_main_desk"))
	await _frames(3)
	_check(not smokva.kizaru_fight_active, "the Records Office is not the bridge")
	# Opto's line about the bolt thrower plays here the first time.
	ui.cancel_scene()
	smokva.move_player(smokva.marker("kz_main_bridge_door") + Vector2(40, 0))
	await _frames(3)
	_check(smokva.kizaru_fight_active and smokva.kizaru_admins.size() == 2, "walking onto the bridge starts the fight with both Admins")
	_check(_seen("kz_main_bridge_wheel") and _seen("kz_main_desk"), "the bridge and the Records Office are lit once walked into")
	_check(_scene_texts().contains("chained to the ship's wheel") and _scene_texts().contains("gold seal"), "the first time, the bridge scene plays")
	_check(smokva.tiled_loader.group_blocked("kz_bridge"), "Mladen seals the bridge door")
	_check(smokva._kizaru_doors["kz_bridge"].visible, "the sealed door is drawn shut")
	_check(smokva.player.global_position.distance_to(smokva.marker("kz_main_bridge_mc")) < 1.0 and _party_with_player(), "the party stands inside the door")
	var zvonko: KizaruAdmin = smokva.kizaru_admins[0]
	var mladen: KizaruAdmin = smokva.kizaru_admins[1]
	_check(zvonko.is_zvonko() and mladen.is_mladen() and zvonko.partner == mladen and mladen.partner == zvonko and zvonko.kreso == smokva.kizaru_hostage, "the Admins are partners and know where Krešo is")
	_check(not zvonko.is_physics_processing() and not mladen.is_physics_processing(), "the Admins wait while the scene plays")
	_check(_scene_texts().contains("The Brine is wanted") and ui._scene_choices.is_empty(), "Mladen wants the Brine below, and there is no choice to make")
	_check(not zvonko.is_physics_processing(), "the fight waits for the scene")
	await _trapdoor()
	_check(_seen_lines.contains("Mladen pulls the lever") and _seen_lines.contains("Three against two"), "the trapdoor scene plays")
	_check(zvonko.is_physics_processing() and mladen.is_physics_processing(), "after the scene the fight runs")
	await _capture("bridge_fight_1")
	await _capture("bridge_fight_2")
	_check(smokva.story_status_text().contains("Zvonko and Mladen"), "the status names both Admins")
	# All three companions down: the Admins win the round and it starts again.
	zvonko.take_damage(200)
	for companion in smokva._companions():
		companion.take_damage(99999, companion.global_position)
	await _frames(3)
	_check(_scene_texts().contains("DOWN they go"), "the three companions down has its scene")
	_skip()
	await _frames(2)
	_check(smokva.kizaru_fight_active and smokva.kizaru_admins.size() == 2 and smokva.kizaru_admins[0].health == smokva.kizaru_admins[0].max_health and GameState.health == GameState.max_health, "the fight starts again, everyone at full health")
	_check(not _scene_texts().contains("chained to the ship's wheel") and _scene_texts().contains("rematch"), "the second time, a short scene")
	_check(smokva.player.visible and smokva.on_kizaru_bridge(smokva.player.global_position) and smokva.party_donat.health == smokva.party_donat.max_health, "the restart brings the Brine back up first, and the companions stand again")
	_skip()
	await _trapdoor()
	# A load on the bridge starts it again.
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading in the fight")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	await _frames(3)
	_check(smokva.kizaru_fight_active and smokva.kizaru_admins.size() == 2 and smokva.tiled_loader.group_blocked("kz_bridge"), "a load on the bridge starts the fight again")
	_skip()
	await _trapdoor()
	# Beating one leaves the other fighting; beating both wins.
	smokva.kizaru_admins[0].take_damage(100000)
	await _frames(2)
	_check(smokva.kizaru_fight_active and smokva.kizaru_admins[0].sitting and not smokva.kizaru_admins[1].sitting, "one Admin down, the other fights on")
	_check(smokva.story_status_text().contains("Mladen") and not smokva.story_status_text().contains("Zvonko"), "the status names only the Admin standing")
	smokva.kizaru_admins[1].take_damage(100000)
	await _frames(3)
	_check(smokva.skamp_flight_flag("kizaru_admins_beaten") and not smokva.kizaru_fight_active, "both beaten, the fight is won")
	_check(_scene_texts().contains("knocks the chain off the wheel") and _scene_texts().contains("lower her onto the pad"), "Krešo is freed and Veki lowers the ship")
	_check(_scene_texts().contains("climb up out of the brig"), "the Brine climbs back up out of the brig")
	_check(not smokva.kizaru_mc_below and smokva.player.visible and smokva.party.controlled == 0, "the player is back in the Brine's body")
	_skip()
	await _frames(2)
	_check(not smokva.tiled_loader.group_blocked("kz_bridge") and not is_instance_valid(smokva.kizaru_hostage), "the door opens and Krešo is off the wheel")
	# The win leads straight into the landing on Smokva (tests/dvornik_duel_smoke.tscn
	# checks it): the companions watch from the Lasta.
	_check(smokva.has_flag("kizaru_landed") and smokva.area() == "yard" and smokva._companions_aboard, "after the win Veki lands the ship and the others watch from the Lasta")
	_check(not smokva.kizaru_fight_active, "the bridge fight is over")

## Skips Mladen's lines and checks the trapdoor: the Brine in the brig, the
## player in a companion's body, the three companions fighting.
var _seen_lines := ""

func _trapdoor() -> void:
	_skip()
	await _frames(2)
	_seen_lines = _scene_texts()
	_check(smokva.kizaru_mc_below, "Mladen pulls the lever and the Brine falls through")
	_check(smokva.area(smokva.player.global_position) == "kz_lower" and not smokva.player.visible, "the Brine is in the brig on the lower deck")
	_check(smokva.controlled_actor() == smokva.party_donat and not smokva.party.select(0), "the player is in Donat's body and cannot switch back to the Brine")
	_check(smokva.party.select(2) and smokva.controlled_actor() == smokva.party_davor and smokva.party.select(1), "2, 3 and 4 switch between the companions")
	for companion in smokva._companions():
		_check(companion.visible and smokva.on_kizaru_bridge(companion.global_position), "%s fights on the bridge" % companion.soldier_name)
	_check(smokva.story_status_text().contains("fell into the brig"), "the status says the Brine is in the brig")
	_skip()
	await _frames(2)

## A screenshot into KIZARU_SCREENSHOT_DIR, when the test runs in a window.
func _capture(label: String) -> void:
	var directory := OS.get_environment("KIZARU_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))

func _party_with_player() -> bool:
	for companion in smokva._companions():
		if smokva.area(companion.global_position) != smokva.area():
			return false
	return true

## True when the room at marker `name` on the Istrator ship has been seen.
func _seen(name: String) -> bool:
	var at := smokva.marker(name)
	var fog: SmokvaWorld.KizaruFog = smokva.kizaru_fog.get(smokva.area(at).trim_prefix("kz_"))
	return fog != null and fog.room_at(at) >= 10 and fog.is_seen(fog.room_at(at))

func _skip() -> void:
	while ui.scene_playing() and ui.scene_lines_left() > 0:
		ui.advance_scene()
	if ui.scene_playing() and ui._scene_choices.is_empty():
		ui.advance_scene()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Istrator inside smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
