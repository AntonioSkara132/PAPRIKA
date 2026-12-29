extends Node

## Bavarin: the flight from Smokva, the canyon and the oasis village, Veki's
## bombs, sneaking past the searchlights and sentries in the sandstorm, the
## climb over the broken wall, the bombs on the warships, the fight with Martin
## and his men with the body switch, and Davor freed. Set BAVARIN_SCREENSHOT_DIR
## to save screenshots when the test runs with a window.

var game: Node
var world: BavarinWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Bavarin tests require an isolated save directory")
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
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	# By Bavarin the player is a Brine (R-7).
	GameState.become_brine()
	GameState.restore_health()

	game._on_story_travel_requested("bavarin")
	await get_tree().process_frame
	world = game.world as BavarinWorld
	_check(world != null and GameState.current_planet == "bavarin" and world.tiled_loader.map_loaded, "the Lasta flies to Bavarin")
	if world == null:
		_finish()
		return
	ui.cancel_scene()
	_check(world.player.global_position.distance_to(GameState.BAVARIN_ARRIVAL) < 1.0, "the party lands in the canyon")
	_check(world.location_title() == "BAVARIN · THE CANYON", "canyon title")
	_check(world._canyon_lasta.visible and not world._landed_lasta.visible, "the Lasta is in the canyon")
	_check(is_instance_valid(world.donat_fighter) and world.donat_fighter.order == "follow", "Donat walks with the player")
	_check(world.story_status_text().contains("Veki"), "the status says to talk to Veki")
	await _capture("canyon")

	_check_map()
	_check_people()
	await _check_bombs_given()
	await _check_find_davor()
	await _check_watch()
	await _check_climb_and_bombs()
	await _check_fight()
	await _check_ending()
	_finish()

func _check_map() -> void:
	for id in ["veki_post", "lasta_spot", "villager_0", "villager_1", "villager_2", "villager_3", "villager_4", "off_duty", "well", "wreck", "arch", "gate_guard_0", "dunes_start", "breach_out"]:
		_check(not world.tiled_loader.get_walk_path(world.marker("arrival"), world.marker(id)).is_empty(), "walk path from the canyon to " + id)
	for id in ["bomb_flagship", "bomb_escort", "davor", "fight_player", "fight_donat", "martin_stand", "man_0", "man_4", "man_7", "lasta_veki", "lasta_door"]:
		_check(not world.tiled_loader.get_walk_path(world.marker("breach_in"), world.marker(id)).is_empty(), "walk path inside the wall to " + id)
	_check(world.tiled_loader.get_walk_path(world.marker("arrival"), world.marker("breach_in")).is_empty(), "the base cannot be walked into without climbing")
	_check(not world.watched(world.marker("dunes_start")) and world.watched(world.marker("breach_out")) and world.in_base(world.marker("breach_in")), "the dunes checkpoint is out of the watch")
	_check(world.sentries.size() == 9 and world.searchlights.size() == 3, "nine sentries (three of them post guards) and three searchlights")
	for id: String in BavarinWorld.SPOTS:
		_check(world.marker(id) != GameState.BAVARIN_ARRIVAL or id == "arrival", "a marker for the spot " + id)

func _check_people() -> void:
	for i in BavarinWorld.VILLAGERS.size():
		var person := world.actors_root.get_node_or_null("Villager_%d" % i) as StationStaff
		_check(person != null, "villager %d is in the village" % i)
		if person != null:
			person.interact(world.player)
			_check(_scene_texts() == String(BavarinWorld.VILLAGERS[i]["line"]), "villager %d says their line" % i)
			ui.cancel_scene()
	var guard := world.actors_root.get_node_or_null("GateGuard_0") as StationStaff
	guard.interact(world.player)
	_check(_scene_texts().contains("closed"), "the gate guard turns the player away")
	ui.cancel_scene()
	_check(not world.davor.visible and not world.davor.is_in_group("interactable"), "Davor is not by the Lasta yet")
	_check(not world.donat.is_in_group("interactable"), "only Donat the fighter is about")
	_check_shops()

## The village forge and food shop: iron and food for gold, never Tvrdium.
func _check_shops() -> void:
	var shops := {}
	for node in world.tiled_loader.find_children("*", "WorldService", true, false):
		shops[(node as WorldService).service_id] = node
	_check(shops.has("bavarin_forge") and shops.has("bavarin_food") and shops.has("bavarin_clothing"), "the village has a forge, a food shop and a clothier")
	if shops.size() < 3:
		return
	for id: String in shops:
		var door: Vector2 = shops[id].get_interaction_position()
		var stand := world.tiled_loader.nearest_walkable_position(door + Vector2(0, 8))
		_check(stand.is_finite() and stand.distance_to(door) < Player.INTERACTION_DISTANCE and world.tiled_loader.get_walk_path(world.marker("arrival"), stand).size() > 1, "%s can be walked to" % id)
	var gold := GameState.gold
	GameState.gold = 500
	shops["bavarin_forge"].interact(world.player)
	var texts := _modal_texts()
	_check(ui._active_service_id == "bavarin_forge" and texts.contains("Iron Armor") and not texts.contains("Buy another Tvrdium"), "the forge sells iron, not Tvrdium")
	var had := int(GameState.inventory.get("iron_armor", 0))
	_check(GameState.buy_item("iron_armor") and int(GameState.inventory.get("iron_armor", 0)) == had + 1, "Iron Armor can be bought")
	ui.close_modal()
	shops["bavarin_food"].interact(world.player)
	texts = _modal_texts()
	_check(ui._active_service_id == "bavarin_food" and texts.contains("Bread") and texts.contains("Citrus"), "the food shop sells food")
	ui.close_modal()
	shops["bavarin_clothing"].interact(world.player)
	_check(ui._active_service_id == "bavarin_clothing" and _modal_texts().contains("Beige Desert Tunic"), "the clothier sells the beige tunic")
	ui.close_modal()
	var outfit := String(GameState.equipment.get("clothing", ""))
	_check(GameState.buy_item("beige_tunic") and GameState.equip_item("beige_tunic") and world.player._sprite.texture.resource_path.ends_with("player_beige.png"), "the beige tunic is bought, worn and drawn")
	if not outfit.is_empty():
		GameState.equip_item(outfit)
	GameState.gold = gold

func _modal_texts() -> String:
	var all := []
	for node in ui.find_children("*", "", true, false):
		if (node is Button or node is Label) and node.is_visible_in_tree():
			all.append(String(node.text))
	return "\n".join(all)

func _check_bombs_given() -> void:
	world.talk_to_veki()
	_check(_scene_texts().contains("Bombs. Stick one on the hull"), "Veki explains the bombs")
	_skip()
	await get_tree().process_frame
	_check(world.has_flag("bombs_given"), "Veki gives the bombs")
	_check(world.story_status_text().contains("Find out where Davor"), "the status sends the player to find Davor")
	world.talk_to_veki()
	_check(_scene_texts().contains("Ask around the village"), "Veki sends the player to the village")
	ui.cancel_scene()

## The off-duty soldier, the date wine and where Davor is held.
func _check_find_davor() -> void:
	_check(not world.climb_wall(true) and _scene_texts().contains("Find out where they keep him") and not world.has_flag("wall_climbed"), "Donat will not climb before they know where Davor is")
	ui.cancel_scene()
	world.player.global_position = world.marker("dunes_start")
	var seller := world.actors_root.get_node("Villager_%d" % BavarinWorld.WINE_SELLER) as StationStaff
	seller.interact(world.player)
	_check(ui._scene_choices.is_empty(), "no wine for sale before the soldier asks for it")
	ui.cancel_scene()
	var soldier := world.actors_root.get_node("OffDutySoldier") as StationStaff
	soldier.interact(world.player)
	_check(_scene_texts().contains("date wine"), "the soldier wants date wine")
	_skip()
	await get_tree().process_frame
	_check(world.has_flag("soldier_thirsty") and world.story_status_text().contains("date wine"), "the status sends the player for wine")
	GameState.gold = BavarinWorld.WINE_PRICE + 5
	seller.interact(world.player)
	_check(ui._scene_choices.size() == 2 and _scene_texts().contains("gold a bottle"), "the date villager sells wine")
	_skip_lines()
	ui._end_scene(ui._scene_choices[0]["action"])
	await get_tree().process_frame
	_check(world.has_flag("wine_bought") and GameState.gold == 5, "a bottle of date wine costs %d gold" % BavarinWorld.WINE_PRICE)
	ui.cancel_scene()
	_check(not world.buy_wine(), "one bottle at a time")
	# Asking about the prisoner straight away wastes the bottle.
	soldier.interact(world.player)
	_check(ui._scene_choices.size() == 2, "the drunk soldier can be asked two things")
	_skip_lines()
	ui._end_scene(ui._scene_choices[0]["action"])
	await get_tree().process_frame
	_check(_scene_texts().contains("You're spies") and not world.has_flag("davor_located"), "asked about the prisoner first, he turns nasty")
	_skip()
	await get_tree().process_frame
	_check(not world.has_flag("wine_bought"), "and the bottle is gone")
	# Without the gold, the villager gives the second bottle away.
	_check(world.buy_wine() and GameState.gold == 5 and world.has_flag("wine_bought"), "a bottle for free when the player cannot pay")
	ui.cancel_scene()
	soldier.interact(world.player)
	_skip_lines()
	ui._end_scene(ui._scene_choices[1]["action"])
	await get_tree().process_frame
	_check(_scene_texts().contains("Banishing Sword") and ui._scene_choices.size() == 2, "he talks about Martin and his sword")
	_skip_lines()
	ui._end_scene(ui._scene_choices[0]["action"])
	await get_tree().process_frame
	_check(_scene_texts().contains("chained to the post"), "then he says where Davor is")
	_skip()
	await get_tree().process_frame
	_check(world.has_flag("davor_located") and not world.has_flag("wine_bought"), "Davor is located")
	_check(world.story_status_text().contains("crumbled wall"), "the status points at the broken wall")
	world.talk_to_veki()
	_check(_scene_texts().contains("Two bombs to go"), "Veki reminds the player of the bombs")
	ui.cancel_scene()
	soldier.interact(world.player)
	_check(ui._scene_choices.is_empty(), "afterwards the soldier just chats")
	ui.cancel_scene()

func _check_watch() -> void:
	# The storm cycle.
	world.storm_time = 0.0
	_check(world.storm_phase() == "calm", "the storm starts calm")
	world.storm_time = BavarinWorld.SANDSTORM_CALM + 0.5
	_check(world.storm_phase() == "warning", "a warning before the gust")
	world.storm_time = BavarinWorld.SANDSTORM_CALM + BavarinWorld.SANDSTORM_WARN + 1.0
	_check(world.storm_phase() == "gust", "the gust")
	_check(is_equal_approx(world.cone_length(), BavarinWorld.CONE_LENGTH * BavarinWorld.GUST_CONE) and world.light_radii().x < BavarinWorld.LIGHT_RADII.x, "the gust shrinks the cones and the lights")
	world.storm_time = 0.0
	world.step_watch(0.0)
	_check(world.cone_length() == BavarinWorld.CONE_LENGTH, "full cones when calm")

	# A sentry sees the player in its cone.
	var sentry: BavarinWorld.BavarinSentry = world.sentries[1]
	world.player.global_position = sentry.global_position + sentry.looking() * 40.0
	world.suspicion = 0.0
	world._grace = 0.0
	_check(world.seen_by() == sentry.name, "a sentry sees the player in front of it")
	world.step_stealth(0.2)
	_check(world.suspicion > 0.0 and world._alarm_label.visible and world.times_caught == 0, "a moment in sight only raises suspicion")
	world.player.global_position = sentry.global_position - sentry.looking() * 40.0
	_check(world.seen_by() == "", "a sentry does not see behind it")
	world.step_stealth(1.0)
	_check(world.suspicion == 0.0, "suspicion wears off out of sight")
	world.player.global_position = sentry.global_position + sentry.looking() * 40.0
	await _capture("seen")
	world.step_stealth(0.3)
	world.step_stealth(0.3)
	_check(world.times_caught == 1 and world.player.global_position == world.marker("dunes_start"), "seen for half a second, the player starts again at the edge of the dunes")
	_check(world.seen_by() == "", "nobody sees the player straight after the restart")
	world._grace = 0.0
	# Out of the watched ground nobody raises the alarm.
	world.player.global_position = world.marker("villager_0")
	_check(world.seen_by() == "", "nobody watches the village")

	# The gust lets the player stand further off.
	world.player.global_position = sentry.global_position + sentry.looking() * 70.0
	_check(world.seen_by() == sentry.name, "seen at 70 px when calm")
	world.storm_time = BavarinWorld.SANDSTORM_CALM + BavarinWorld.SANDSTORM_WARN + 1.0
	_check(world.seen_by() == "", "not seen at 70 px in the gust")
	world.storm_time = 0.0

	# Walls cut the cones short.
	var walled := false
	var space := world.get_world_2d().direct_space_state
	for s: BavarinWorld.BavarinSentry in world.sentries:
		for angle in [0.0, PI * 0.5, PI, -PI * 0.5]:
			var eye := s.eye()
			var direction := Vector2.from_angle(angle)
			for distance in [30.0, 50.0, 70.0]:
				var spot: Vector2 = eye + direction * distance + Vector2(0, 6)
				if walled or not world.watched(spot) or space.intersect_ray(PhysicsRayQueryParameters2D.create(eye, spot + Vector2(0, -6), 1)).is_empty():
					continue
				s.facing = direction
				s.look_angle = 0.0
				world.player.global_position = spot
				_check(world.seen_by() == "", "a wall hides the player from a sentry")
				walled = true
	_check(walled, "a sentry with a wall in front of it")

	# A searchlight.
	var light: BavarinWorld.BavarinSearchlight = world.searchlights[0]
	world.step_watch(0.0)
	world.player.global_position = light.spot
	_check(world.seen_by() == "searchlight", "the searchlight finds the player")
	world.player.global_position = light.spot + Vector2(BavarinWorld.LIGHT_RADII.x * 1.4, 0)
	_check(world.seen_by() != "searchlight", "outside the spot the light misses")
	var before: Vector2 = light.spot
	world.step_watch(1.0)
	_check(light.spot != before, "the searchlight sweeps")
	world.step_stealth(1.0)
	world.player.global_position = world.marker("dunes_start")
	world.suspicion = 0.0
	_check(world.story_status_text().contains("crumbled wall"), "nothing changed in the story")

	# The world runs the watch itself while the player is free to move.
	var sentry_at := sentry.global_position
	world.player.global_position = world.marker("dunes_start")
	for i in 30:
		await get_tree().physics_frame
	_check(sentry.global_position != sentry_at or sentry.pause > 0.0, "sentries walk their routes")

func _check_climb_and_bombs() -> void:
	world.player.global_position = world.marker("breach_out")
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world._spots["breach_out"], "the broken wall can be climbed")
	world._on_spot("breach_out")
	_check(world.has_flag("wall_climbed") and world.player.global_position == world.marker("breach_in"), "the player climbs over the wall")
	_check(world.donat_fighter.global_position.distance_to(world.player.global_position) < 40.0, "Donat climbs over too")
	_check(_scene_texts().contains("Two ships, two bombs, two of us"), "Donat splits the bombs")
	_check(world.location_title() == "BAVARIN · THE BASE", "base title")
	_check(world.splitting(), "they split up inside the wall")
	ui.cancel_scene()
	await _capture("inside")
	world._grace = 0.0
	var sentry: BavarinWorld.BavarinSentry = world.sentries[3]
	world.player.global_position = sentry.global_position + sentry.looking() * 30.0
	world.step_stealth(0.6)
	_check(world.player.global_position == world.marker("breach_in"), "seen inside, the player starts again inside the wall")

	world.reach_davor()
	_check(_scene_texts().contains("Bombs first") and not world.fight_active, "Davor waits until the bombs are planted")
	ui.cancel_scene()

	# Split up: Donat stays where he is left.
	world.player.global_position = world.marker("breach_in")
	world._bring_donat()
	world._grace = 2.0
	await _press("order_hold")
	var donat_at := world.donat_fighter.global_position
	world.player.global_position = world.marker("breach_in") + Vector2(-60, 0)
	for i in 20:
		await get_tree().physics_frame
	_check(world.donat_fighter.order == "hold" and world.donat_fighter.global_position.distance_to(donat_at) < 6.0, "split up, Donat waits where he was left")
	await _press("party_first")
	_check(world.bodies_switched and world._camera.get_parent() == world.donat_fighter and world.story_status_text().contains("Donat's body"), "2 takes over Donat while sneaking")
	var body_at := world.player.global_position
	for i in 20:
		await get_tree().physics_frame
	_check(world.player.global_position == body_at, "the MC's body stands still meanwhile")
	# Walked somewhere in Donat's body and left there, he stays put.
	var left_at := world._walkable(donat_at + Vector2(0, -40))
	world.donat_fighter.global_position = left_at
	await _press("party_player")
	for i in 40:
		await get_tree().physics_frame
	_check(world.donat_fighter.global_position.distance_to(left_at) < 6.0, "back in their own body, Donat stays where the player left him")
	await _press("order_follow")
	_check(world.donat_fighter.order == "follow", "Q tells Donat to follow")
	for i in 90:
		await get_tree().physics_frame
	_check(world.donat_fighter.global_position.distance_to(world.player.global_position) < 40.0, "and he walks to the player")
	await _press("order_hold")
	var holding_at := world.donat_fighter.global_position
	world.player.global_position = world.marker("breach_in")
	for i in 40:
		await get_tree().physics_frame
	_check(world.donat_fighter.order == "hold" and world.donat_fighter.global_position.distance_to(holding_at) < 6.0, "R tells him to hold where he stands")
	await _press("order_attack")
	_check(world.donat_fighter.order == "attack", "T tells him to attack")
	await _press("order_hold")
	await _press("party_first")
	# The guards can see the body that was left behind.
	world._grace = 0.0
	world.player.global_position = sentry.global_position + sentry.looking() * 30.0
	_check(world.seen_by() == sentry.name and world.spotted == world.player, "a sentry spots the body the player left")
	world.player.global_position = world.marker("dunes_start")
	world.donat_fighter.global_position = sentry.global_position + sentry.looking() * 30.0
	_check(world.seen_by() == sentry.name and world.spotted == world.donat_fighter, "and Donat's")
	world.step_stealth(0.6)
	_check(not world.bodies_switched and world.player.global_position == world.marker("breach_in") and world.donat_fighter.global_position.distance_to(world.player.global_position) < 40.0, "caught, both start again inside the wall")
	world._grace = 2.0

	# Donat opens the pad gate, then each plants one bomb.
	world.pull_lever(world.donat_fighter)
	_check(world.gate_open() and world.has_flag("flagship_gate_open") and GameState.defeated_persistent_enemies.has("bavarin_flagship_gate_open"), "the lever opens the gate to Martin's pad")
	_check(world.plant_bomb("bomb_flagship", world.player), "the MC's bomb goes on Martin's ship")
	_check(world._bomb_lights.has("bomb_flagship") and not world._spots["bomb_flagship"].is_in_group("interactable"), "its light blinks on the hull")
	_check(not world.plant_bomb("bomb_flagship", world.donat_fighter), "only one bomb on a ship")
	_check(not world.plant_bomb("bomb_escort", world.player) and world.bombs_planted() == 1, "the MC has no second bomb")
	world._set_switched(true)
	world.donat_fighter.global_position = world.marker("bomb_escort")
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world._spots["bomb_escort"], "the escort's hull is in reach of Donat")
	world.player._current_interactable.interact(world.controlled_actor())
	_check(world.bombs_planted() == 2 and world.has_flag("donat_planted") and world.has_flag("mc_planted"), "Donat plants the second bomb")
	_check(not world.bodies_switched and not world.splitting() and world.donat_fighter.order == "follow", "then they are together again")
	_check(world.story_status_text().contains("Davor"), "the status sends the player to Davor")
	await _press("party_first")
	_check(not world.bodies_switched, "no switching once the bombs are on")

	# Being caught keeps the bombs.
	world._grace = 0.0
	world.player.global_position = sentry.global_position + sentry.looking() * 30.0
	world.step_stealth(0.6)
	_check(world.bombs_planted() == 2 and world._bomb_lights.size() == 2, "the bombs stay on the hulls after the alarm")

	# A reload keeps the bombs and the wall.
	world.player.global_position = world.marker("breach_in")
	world.capture_player_position()
	_check(GameState.save_game(), "saving at Bavarin")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	_check(saved is Dictionary and saved["current_planet"] == "bavarin" and GameState._valid_save(saved), "the save records Bavarin")
	var locked: Dictionary = saved.duplicate(true)
	locked["defeated_persistent_enemies"].erase(GameState.BAVARIN_UNLOCK_FLAG)
	_check(not GameState._valid_save(locked), "a Bavarin save needs the Parrots' battle won")
	var legacy: Dictionary = saved.duplicate(true)
	legacy["schema"] = GameState.SMOKVA_SAVE_SCHEMA
	legacy["current_planet"] = "smokva"
	legacy["planet_positions"].erase("bavarin")
	legacy["planet_positions"].erase("skamp")
	legacy["planet_positions"].erase("ambar")
	legacy["planet_positions"].erase("phoenix")
	legacy["planet_positions"].erase("rock77")
	legacy["planet_positions"].erase("ledomat")
	legacy["planet_positions"].erase("skrapa")
	legacy["planet_positions"].erase("transfer_station")
	_check(GameState._valid_save(legacy), "schema 18 saves from before Bavarin stay valid")
	legacy["current_planet"] = "bavarin"
	_check(not GameState._valid_save(legacy), "a schema 18 save cannot be on Bavarin")
	_check(game._load_saved_game(), "loading the Bavarin save")
	world = game.world as BavarinWorld
	_check(world != null and world.player.global_position.distance_to(world.marker("breach_in")) < 1.0, "the load keeps the position")
	_check(world._bomb_lights.size() == 2 and world.has_flag("wall_climbed"), "the load keeps the bombs")
	ui.cancel_scene()

func _check_fight() -> void:
	world.player.global_position = world.marker("davor")
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world._spots["davor"], "Davor's post is in reach")
	world._on_spot("davor")
	_check(_scene_texts().contains("pour out"), "Martin's men come out")
	_skip()
	await get_tree().process_frame
	_check(world.fight_active and world.fight_stage == "men" and not is_instance_valid(world.martin) and world.men.size() == 4, "first four men, and no Martin yet")
	_check(world.donat_fighter.order == "attack" and not world.sentries[3].visible, "Donat fights, the sentries are gone")
	var tvrdium := 0
	for kind in BavarinWorld.MEN_KINDS:
		tvrdium += int(kind == "republic_tvrdium_guard")
	_check(BavarinWorld.MEN_KINDS.size() == 8 and tvrdium == 3, "eight men, three in Tvrdium armor")
	_check(GameData.enemy("republic_tvrdium_guard")["armor"] > GameData.enemy("republic_guardsman")["armor"], "Tvrdium armor is the strongest")
	await _capture("fight")
	# The checks below take their time; the player only takes damage where it is checked.
	world.player.damage_scale = 0.0

	# The body switch.
	await _press("party_first")
	_check(world.bodies_switched and world.controlled_actor() == world.donat_fighter and world._camera.get_parent() == world.donat_fighter, "2 puts the player in Donat's body")
	await _press("party_player")
	_check(not world.bodies_switched and world.controlled_actor() == world.player and world._camera.get_parent() == world.player, "1 puts the player back")
	world._set_switched(true)
	var body_at := world.player.global_position
	for i in 20:
		await get_tree().physics_frame
	_check(world.player.global_position != body_at, "Donat moves the player's body while switched")
	world._set_switched(false)

	# A knock-out against the men starts that part again.
	world.player.damage_scale = 1.0
	world.player._invulnerability = 0.0
	world.player.take_damage(99999)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(GameState.health >= 1 and _scene_texts().contains("Up! Get up!"), "Davor shouts the player up after a knock-out")
	_skip()
	await get_tree().process_frame
	_check(world.fight_active and world.fight_stage == "men" and world.men.size() == 4 and GameState.health == GameState.max_health, "the fight with the men starts again")
	world.player.damage_scale = 0.0

	# The second wave.
	for enemy in world.men.duplicate():
		enemy.take_damage(9999)
	for i in 4:
		await get_tree().physics_frame
	_check(world.men.size() == 4 and world._second_wave_left.is_empty(), "four more men come from the parade ground")
	var kinds := []
	for enemy in world.men:
		kinds.append(enemy.enemy_id)
	_check(kinds.has("republic_guardsman") and kinds.has("republic_tvrdium_guard"), "the second wave has a guardsman and a Tvrdium guard")

	# With the men down, Martin comes out and banishes Donat.
	for enemy in world.men.duplicate():
		enemy.take_damage(9999)
	for i in 4:
		await get_tree().physics_frame
	_check(world.has_flag("men_beaten") and is_instance_valid(world.martin), "with his men down, Martin comes out")
	_check(_scene_texts().contains("You again? Didn't you learn your lesson last time?"), "Martin's line")
	_check(world._fight_held and not world.martin.is_physics_processing(), "the fight waits during the scene")
	_skip()
	await get_tree().process_frame
	_check(_scene_texts().contains("Banishing Arrow") and world.donat_fighter.down, "Martin's Banishing Arrow drops Donat")
	_skip()
	await get_tree().process_frame
	_check(world.fight_stage == "duel" and not world._fight_held and world.martin.is_physics_processing(), "then the duel")
	await _press("party_first")
	_check(not world.bodies_switched, "Donat's body cannot be taken in the duel")
	for i in 30:
		await get_tree().physics_frame
	_check(world.donat_fighter.down, "Donat stays down")
	_check(world.story_status_text().contains("duel"), "the status tells of the duel")

	# Martin's attacks.
	var martin := world.martin
	martin.set_physics_process(false)
	world.player.global_position = martin.global_position + Vector2(30, 0)
	world.player._invulnerability = 0.0
	world.player.damage_scale = 1.0
	GameState.restore_health()
	martin.start_sword(Vector2.RIGHT)
	_check(martin.special == "sword" and is_instance_valid(martin._warning), "the Banishing Sword shows on the ground first")
	_check(martin.special_hits(world.player.global_position) and not martin.special_hits(martin.global_position + Vector2(-30, 0)), "the sword's half circle is in front of him only")
	var health := GameState.health
	martin._release_special()
	_check(GameState.health < health and GameState.health > 0, "the Banishing Sword only hurts the MC")
	_check(world.has_flag("brine_shrugged") and _scene_texts().contains("Was that supposed to do something?") and _scene_texts().contains("Brine"), "the first Banishing hit stops the fight for the Brine scene")
	_check(world._fight_held, "the fight waits during it")
	await _capture("brine")
	_skip()
	await get_tree().process_frame
	_check(not world._fight_held and world.fight_active, "and goes on after")
	martin.set_physics_process(false)
	world.player._invulnerability = 0.0
	health = GameState.health
	martin.start_sword(Vector2.RIGHT)
	_release(martin)
	_check(GameState.health < health and not ui.scene_playing(), "later Banishing hits are ordinary hits")
	world.player._invulnerability = 0.0
	health = GameState.health
	martin.start_sword(Vector2.LEFT)
	_release(martin)
	_check(GameState.health == health, "behind him the sword misses")

	# The Banishing Arrow, across open ground.
	var shot := _open_line(120.0)
	martin.global_position = shot[0]
	world.player.global_position = shot[1]
	world.player._invulnerability = 0.0
	GameState.restore_health()
	health = GameState.health
	martin.start_arrow(shot[1] - shot[0])
	_check(martin.special == "arrow" and martin.arrow_headings().size() == 1, "one arrow at full health")
	_release(martin)
	var arrows := world.actors_root.get_children().filter(func(node) -> bool: return node is MartinBoss.MartinArrow)
	_check(arrows.size() == 1, "the arrow flies")
	for i in 60:
		await get_tree().physics_frame
	_check(GameState.health < health and world.actors_root.get_children().filter(func(node) -> bool: return node is MartinBoss.MartinArrow).is_empty(), "the arrow hits the player")
	martin.health = int(martin.max_health * 0.5)
	_check(martin.angry() and martin.arrow_headings().size() == 3, "three arrows when he is angry")
	martin.health = martin.max_health

	# The jump.
	world.player._invulnerability = 0.0
	GameState.restore_health()
	health = GameState.health
	var target := world.player.global_position
	martin.start_jump(target)
	_check(martin.special == "crouch" and martin.special_hits(target) and not martin.special_hits(target + Vector2(80, 0)), "a red circle shows where he will land")
	martin._release_special()
	_check(martin.in_air() and martin.collision_layer == 0, "he is in the air")
	var before := martin.health
	martin.take_damage(50)
	_check(martin.health == before, "he cannot be hit in the air")
	martin._step_air()
	martin._release_special()
	_check(martin.global_position.distance_to(martin.jump_to) < 1.0 and not martin.in_air() and martin.collision_layer != 0, "he lands on the circle")
	_check(GameState.health < health, "the landing hits whoever is inside")

	# A Banishing hit on Donat knocks him out.
	world.donat_fighter.revive(world.donat_fighter.max_health)
	martin.hit_with_banishing(world.donat_fighter, 18)
	_check(world.donat_fighter.down and world.donat_fighter.get_up_seconds == 0.0, "a Banishing hit floors Donat for good")
	GameState.add_item("bread", 1)
	_check(not GameState.companion_wounded("donat") and not GameState.feed_companion("donat", "bread"), "food cannot get a banished Donat up")
	GameState.remove_item("bread")
	world.player.damage_scale = 0.0
	martin.take_damage(99999)
	_check(martin.health >= 1 and is_instance_valid(martin) and not martin.is_queued_for_deletion(), "Martin cannot be killed")
	martin.health = martin.max_health
	martin.set_physics_process(true)

	# A knock-out in the duel starts only the duel again.
	world.player.damage_scale = 1.0
	world.player._invulnerability = 0.0
	world.player.take_damage(99999)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_scene_texts().contains("Martin raises his sword again"), "knocked out in the duel")
	_skip()
	await get_tree().process_frame
	_skip()
	await get_tree().process_frame
	_check(world.fight_active and world.fight_stage == "duel" and world.men.is_empty() and is_instance_valid(world.martin) and world.martin.health == world.martin.max_health and world.donat_fighter.down, "the duel starts again, without the men")
	world.player.damage_scale = 0.0

## Two walkable points `length` apart with no wall between them, near the fight.
func _open_line(length: float) -> Array:
	var space := world.get_world_2d().direct_space_state
	var centre := world.marker("fight_player")
	for radius in [0.0, 30.0, 60.0, 90.0]:
		for angle in 8:
			var from: Vector2 = centre + Vector2.from_angle(angle * TAU / 8.0) * radius
			for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
				var to: Vector2 = from + direction * length
				if world.tiled_loader.is_walkable_position(from) and world.tiled_loader.is_walkable_position(to) and space.intersect_ray(PhysicsRayQueryParameters2D.create(from + Vector2(0, -8), to + Vector2(0, -8), 1)).is_empty():
					return [from, to]
	_check(false, "open ground for the arrow")
	return [centre, centre + Vector2(length, 0)]

## Lets the attack now shown on the ground land.
func _release(martin: MartinBoss) -> void:
	martin._release_special()

func _check_ending() -> void:
	world.martin.health = int(world.martin.max_health * 0.2)
	for i in 3:
		await get_tree().physics_frame
	_check(world.has_flag("martin_beaten") and _scene_texts().contains("Veki's bombs blow the hulls"), "at a quarter of his health the bombs go off")
	_check(not world._ship_fires.is_empty() and world._bomb_lights.is_empty(), "the warships burn")
	_check(_scene_texts().contains("drag him back"), "Martin is dragged away alive")
	await _capture("bombs")
	_skip()
	await get_tree().process_frame
	_check(not world.fight_active and not is_instance_valid(world.martin) and world.men.is_empty(), "the fight is over")
	_check(not is_instance_valid(world.donat_fighter) and world.donat.visible, "Donat stops fighting")
	_check(not world.sentries[0].visible and not world._drill[0].visible, "the soldiers have run")
	_check(world._spots["davor"].text == "Free Davor", "Davor can be freed")
	world._on_spot("davor")
	_check(world.has_flag("davor_freed") and GameState.davor_health == -1, "Davor is freed")
	_skip()
	await get_tree().process_frame
	_check(world.davor.visible and world.davor.is_in_group("interactable") and not world._chained_davor.visible, "Davor stands free by the Lasta")
	_check(world._landed_lasta.visible and not world._canyon_lasta.visible, "Veki lands the Lasta in the base")
	_check(GameState.defeated_persistent_enemies.has(GameState.DAVOR_TAKEN_FLAG), "the old R-7 flag is left as it was")
	for i in 100:
		await get_tree().physics_frame
	await _capture("free")
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading after the rescue")
	world = game.world as BavarinWorld
	_check(world.davor.visible and world._landed_lasta.visible and not world._ship_fires.is_empty() and not is_instance_valid(world.donat_fighter), "the load keeps the rescue")
	world.talk_to_veki()
	_check(_scene_texts().contains("Back to Smokva") and ui._scene_choices.size() == 2, "Veki offers to fly back to Smokva")
	_check(world.story_status_text().contains("fly back to Smokva"), "the status says to fly back to Smokva")
	ui._end_scene(ui._scene_choices[1]["action"])
	await get_tree().process_frame
	_check(game.world == world, "\"Not yet\" stays on Bavarin")
	world.talk_to_veki()
	ui._end_scene(ui._scene_choices[0]["action"])
	for i in 3:
		await get_tree().process_frame
	await _check_back_on_smokva()

func _check_back_on_smokva() -> void:
	var smokva := game.world as SmokvaWorld
	_check(smokva != null and GameState.current_planet == "smokva", "the Lasta flies back to Smokva")
	if smokva == null:
		return
	_check(smokva.back_from_bavarin() and smokva.party != null and is_instance_valid(smokva.party_davor) and is_instance_valid(smokva.party_donat), "Donat and Davor travel with the player on Smokva")
	_check(not smokva.donat.visible and not smokva.donat.is_in_group("interactable"), "the Donat who sat in the bar is not there twice")
	await _check_flight(smokva)
	_check(smokva.story_status_text().contains("Back on Smokva with Davor"), "the status says they are back")
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Skamp") and ui._scene_choices.size() == 2, "Veki offers to fly to Skamp")
	ui.cancel_scene()
	smokva.party_davor.interact(smokva.player)
	_check(_scene_texts().contains("Martin will lick his wounds"), "talking to Davor")
	ui.cancel_scene()
	smokva.party_donat.interact(smokva.player)
	_check(_scene_texts().contains("snores"), "Donat has new lines on Smokva")
	ui.cancel_scene()
	await _check_party_keys(smokva)
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading on Smokva")
	smokva = game.world as SmokvaWorld
	await get_tree().process_frame
	_check(smokva != null and is_instance_valid(smokva.party_davor) and smokva.party.controlled == 0 and not ui.scene_playing(), "the load keeps the party, in the player's body, and does not replay the arrival")

## The flight back: the party starts in the Lasta's control room, trains with
## Donat (Glitching I) and Davor, then Veki lands and Krešo has the Istrator news.
func _check_flight(smokva: SmokvaWorld) -> void:
	await get_tree().process_frame
	_check(smokva.in_flight() and smokva.area() == "flight" and smokva.area(smokva.party_davor.global_position) == "flight", "the party starts in the Lasta's control room, in flight")
	_check(smokva.location_title().contains("IN FLIGHT") and smokva.has_flag("flight_seen") and _scene_texts().contains("dust current"), "the flight starts with a short scene")
	ui.cancel_scene()
	_check(not smokva.in_room(), "the control room does not count as the bar")
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Use it") and ui._scene_choices.is_empty(), "Veki does not land before the training")
	ui.cancel_scene()
	smokva._on_spot("flight_airlock")
	_check(smokva.area() == "deck", "in flight the airlock leads out and up the outside ladder to the top deck")
	ui.cancel_scene()
	smokva._on_spot("deck_ladder")
	_check(smokva.area() == "flight", "and the outside ladder back in through the airlock")
	ui.cancel_scene()
	ui.cancel_scene()
	# Donat teaches Glitching I, then the Evade drill.
	smokva.party_donat.interact(smokva.player)
	_check(_scene_texts().contains("That's Evade") and GameState.glitch_level() == 0, "Donat explains Glitching")
	_skip_lines()
	ui.advance_scene()
	_check(GameState.glitch_level() == 1 and GameState.knows_glitch_move("evade") and GameState.knows_glitch_move("combo") and not GameState.knows_glitch_move("dash"), "Donat teaches Evade and Combo, not his Dash")
	_check(_pick("Evade drill") and smokva.training.drill == "evade", "the Evade drill starts")
	_check(smokva.area() == "deck" and smokva.area(smokva.party_donat.global_position) == "deck" and smokva.location_title().contains("TOP DECK"), "the drill takes the party up to the top deck")
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	var frames := 0
	var hurt_before := GameState.health
	while smokva.training.drill == "evade" and frames < 1800:
		if smokva.training._phase == "warn" and smokva.training._time > 0.4 and not smokva.player.is_phasing():
			smokva.player.glitch_evade()
		await get_tree().physics_frame
		frames += 1
	_check(smokva.has_flag("evade_drill_done") and GameState.health == hurt_before, "evading through Donat's slashes finishes the drill without a scratch")
	ui.cancel_scene()
	# The combo drill: every strike on the dummy.
	smokva.party_donat.interact(smokva.player)
	_check(_pick("Combo drill") and smokva.training.drill == "combo", "the Combo drill starts")
	smokva.party.move_all(smokva.tiled_loader.nearest_walkable_position(smokva.training.dummy.global_position + Vector2(-14, 0)))
	smokva.party_donat.global_position = smokva.tiled_loader.nearest_walkable_position(smokva.training.dummy.global_position + Vector2(40, 30))
	smokva.party_davor.global_position = smokva.tiled_loader.nearest_walkable_position(smokva.training.dummy.global_position + Vector2(40, 40))
	frames = 0
	while smokva.training.drill == "combo" and frames < 900:
		smokva.party_donat.set_order("hold")
		smokva.party_davor.set_order("hold")
		smokva.player.global_position = smokva.tiled_loader.nearest_walkable_position(smokva.training.dummy.global_position + Vector2(-14, 0))
		smokva.player.facing = Vector2.RIGHT
		if not smokva.player.is_comboing() and smokva.training._combo_window < 0.0:
			smokva.player.glitch_meter = smokva.player.glitch_meter_max()
			smokva.player.glitch_combo()
		await get_tree().physics_frame
		frames += 1
	_check(smokva.has_flag("combo_drill_done") and smokva.has_flag("donat_lessons_done"), "two full combos on the dummy finish Donat's lessons")
	_check(_scene_texts().contains("Glitching I"), "Donat says the MC has Glitching I")
	ui.cancel_scene()
	# Davor's footwork: run to each ring in turn.
	smokva.party_davor.interact(smokva.player)
	_check(_pick("Footwork") and smokva.training.drill == "footwork", "Davor's footwork drill starts")
	for ring in 5:
		smokva.player.global_position = smokva.marker("deck_ring_%d" % ring)
		await get_tree().physics_frame
		await get_tree().physics_frame
	_check(smokva.has_flag("footwork_drill_done"), "reaching every ring finishes the footwork drill")
	ui.cancel_scene()
	# Timing: a hit while guarded costs one, a hit while it glows counts.
	var health_before := GameState.max_health
	smokva.party_davor.interact(smokva.player)
	_check(_pick("Timing") and smokva.training.drill == "timing", "Davor's timing drill starts")
	smokva.training.count = 1
	smokva.training._phase = "guard"
	smokva.training._time = 5.0
	smokva.training.dummy.take_damage(5)
	_check(smokva.training.count == 0, "striking before the dummy glows costs one")
	frames = 0
	while smokva.training.drill == "timing" and frames < 3600:
		if smokva.training._phase == "open" and not smokva.training._open_hit:
			_check(smokva.training.dummy.is_open(), "the dummy glows while it is open")
			smokva.training.dummy.take_damage(5)
		await get_tree().physics_frame
		frames += 1
	_check(smokva.has_flag("timing_drill_done") and GameState.davor_drills_done(), "four timed hits finish Davor's drills")
	_check(GameState.max_health == health_before + GameData.DAVOR_DRILL_HEALTH and is_equal_approx(GameState.move_speed_scale(), 1.2) and is_equal_approx(GameState.attack_speed_scale(), 1.2), "Davor's drills give +20 max health, faster feet and quicker attacks")
	_skip_lines()
	ui.advance_scene()
	# Landing.
	smokva._talk_to_veki()
	_check(_pick("Land on Smokva"), "Veki offers to land once the training is done")
	_check(not smokva.in_flight() and smokva.area() == "yard" and smokva.has_flag("back_seen") and _scene_texts().contains("still smoking a little from Bavarin"), "the Lasta lands and the arrival plays a short scene")
	ui.cancel_scene()
	_check(smokva.story_status_text().contains("Krešo"), "the status sends the player to Krešo")
	smokva._talk_to_kreso()
	_check(_scene_texts().contains("Dvornik, Istrator of the Republic") and _scene_texts().contains("Elite Armor") and smokva.has_flag("kizaru_news"), "Krešo has the Istrator news")
	_check(_scene_texts().contains("10,000 gold") and _scene_texts().contains("8,000 gold") and _scene_texts().contains("20,000 gold") and _scene_texts().contains("It used to be forty"), "the posters put bounties on the MC, Donat and Davor")
	_check(_scene_texts().contains("Velvet Pups") and _scene_texts().contains("Creator") and _scene_texts().contains("Karlo founded the Republic") and not _scene_texts().contains("The one who built it") and _scene_texts().contains("R-7") and _scene_texts().contains("burn a planet") and _scene_texts().contains("That's all I know."), "Davor tells his story after the posters")
	ui.cancel_scene()
	# The parked Lasta can be boarded.
	smokva._on_spot("lasta_ramp")
	_check(smokva.area() == "flight" and not smokva.location_title().contains("IN FLIGHT"), "the ramp leads into the parked Lasta")
	smokva._on_spot("flight_stairs")
	_check(smokva.area() == "lower", "the stairs lead to the lower deck")
	await _check_lockers(smokva)
	_check_hud_toggle()
	smokva._on_spot("lower_stairs")
	_check(smokva.area() == "flight", "and back up")
	smokva._on_spot("flight_ladder")
	_check(smokva.area() == "deck", "the ladder leads up to the top deck")
	smokva._on_spot("deck_hatch")
	_check(smokva.area() == "flight", "and the hatch back down")
	smokva._on_spot("flight_airlock")
	_check(smokva.area() == "yard", "the airlock leads out onto the pad")

## Tab hides the HUD's panels and brings them back.
func _check_hud_toggle() -> void:
	var tab := InputEventAction.new()
	tab.action = "toggle_hud"
	tab.pressed = true
	ui._input(tab)
	_check(ui.hud_hidden and not ui._top_panels.any(func(panel: Control) -> bool: return panel.visible) and not ui._controls_label.visible, "Tab hides the HUD")
	ui._input(tab)
	_check(not ui.hud_hidden and ui._top_panels.all(func(panel: Control) -> bool: return panel.visible), "and Tab shows it again")

## The lockers on the Lasta's lower deck: store and take, one or all, saved with the game.
func _check_lockers(smokva: SmokvaWorld) -> void:
	_check(smokva.area(smokva.marker("lower_locker")) == "lower" and smokva.tiled_loader.is_walkable_position(smokva.marker("lower_locker")), "the lockers stand on the lower deck")
	GameState.add_item("bread", 3)
	var bread := int(GameState.inventory.get("bread", 0))
	var weapon := String(GameState.equipment["weapon"])
	smokva._on_spot("lower_locker")
	_check(ui.modal_overlay.visible and ui._active_service_id == "lasta_storage", "the lockers open")
	_check(GameState.store_on_lasta("bread", 1) and int(GameState.inventory.get("bread", 0)) == bread - 1 and int(GameState.lasta_storage.get("bread", 0)) == 1, "one bread goes into the lockers")
	_check(GameState.store_on_lasta("bread", bread - 1) and not GameState.inventory.has("bread") and int(GameState.lasta_storage["bread"]) == bread, "and then the rest")
	_check(GameState.free_item_count(weapon) > 0 or not GameState.store_on_lasta(weapon, 1), "the equipped weapon stays with the player")
	for item_id: String in GameData.ITEMS:
		if GameData.item(item_id).get("kind", "") == "key":
			GameState.add_item(item_id)
			_check(not GameState.store_on_lasta(item_id, 1), "keys stay with the player")
			GameState.inventory.erase(item_id)
			break
	_check(not GameState.store_on_lasta("military_uniform", 1), "the military uniform stays with the player")
	ui.close_modal()
	# The lockers survive a save and a load.
	GameState.save_game()
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	_check(saved is Dictionary and saved["lasta_storage"].get("bread", 0) == bread and GameState._valid_save(saved), "the save keeps the lockers")
	var bad: Dictionary = saved.duplicate(true)
	bad["lasta_storage"] = {"bread": -1}
	_check(not GameState._valid_save(bad), "a save with a negative locker count is refused")
	GameState.lasta_storage.clear()
	GameState.load_game()
	_check(int(GameState.lasta_storage.get("bread", 0)) == bread, "the load brings the lockers back")
	_check(GameState.take_from_lasta("bread", 1) and int(GameState.inventory.get("bread", 0)) == 1, "one bread comes back out")
	_check(not GameState.take_from_lasta("bread", bread), "no more than the lockers hold")
	_check(GameState.take_from_lasta("bread", bread - 1) and GameState.lasta_storage.is_empty() and int(GameState.inventory["bread"]) == bread, "and then the rest")
	await get_tree().process_frame

## Runs the scene choice whose label starts with `label`.
func _pick(label: String) -> bool:
	for choice: Dictionary in ui._scene_choices:
		if String(choice["label"]).begins_with(label):
			ui._end_scene(choice["action"])
			return true
	return false

## 1, 2, 3 switch bodies; Q, R, T order the others.
func _check_party_keys(smokva: SmokvaWorld) -> void:
	var party := smokva.party
	# Health while controlled: Donat and Davor halve, the player's own body doubles.
	smokva.party_davor.health = 200
	GameState.health = GameState.max_health - 1
	var mc_max := GameState.max_health
	var mc_health := GameState.health
	_press_in(smokva, "party_second")
	_check(smokva.party_davor.max_health == 130 and smokva.party_davor.health == 100, "in Davor's body his health is halved (260 -> 130)")
	_check(GameState.max_health == mc_max * 2 and GameState.health == mc_health * 2, "and the player's own body, on its own, has double health")
	GameState.save_game()
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	_check(int(saved["max_health"]) == mc_max and int(saved["health"]) == mc_health, "a save made in Davor's body stores the undoubled health")
	_press_in(smokva, "party_first")
	_check(smokva.party_davor.max_health == 260 and smokva.party_davor.health == 200 and smokva.party_donat.max_health == 160, "switching to Donat gives Davor back his 260 and halves Donat's 320")
	_check(GameState.max_health == mc_max * 2, "the player's own body stays doubled")
	_press_in(smokva, "party_player")
	_check(smokva.party_donat.max_health == 320 and GameState.max_health == mc_max and GameState.health == mc_health, "back in their own body everyone has their usual health")
	_press_in(smokva, "party_second")
	_check(smokva.controlled_actor() == smokva.party_davor and smokva.party_davor.controlled and not smokva.party_donat.controlled, "3 puts the player in Davor's body")
	_check(smokva.story_status_text().contains("Davor's body"), "the status says whose body")
	# In Davor's body Space swings even with nobody near, and Shift leaps.
	var davor := smokva.party_davor
	davor._cooldown = 0.0
	smokva.attack_as(davor)
	_check(davor._cooldown > 0.0, "Space swings Davor's sword with nobody in reach")
	var hop_from := davor.global_position
	davor.facing = Vector2.RIGHT
	var open_ground := true
	for x in range(4, 52, 4):
		open_ground = open_ground and smokva.tiled_loader.is_walkable_position(hop_from + Vector2(x, 0))
	var shift := InputEventAction.new()
	shift.action = "glitch_dash"
	shift.pressed = true
	smokva.player._unhandled_input(shift)
	_check(davor.leaping(), "Shift makes Davor leap")
	for i in 50:
		await get_tree().physics_frame
	_check(not davor.leaping() and davor.global_position.x > hop_from.x + 10.0 and (not open_ground or davor.global_position.distance_to(hop_from + Vector2(RaidSoldier.CONTROLLED_HOP, 0)) < 6.0), "and he lands ahead of where he jumped")
	# Next to something he can jump, such as a fence, he lands on its far side.
	var nav := smokva.tiled_loader
	var edge := Vector2.INF
	for y in range(40, 560, 8):
		for x in range(40, 920, 8):
			var at := Vector2(x, y)
			if nav.is_walkable_position(at) and not nav.is_walkable_position(at + Vector2(12, 0)) and nav.get_walk_path(at, at + Vector2(48, 0)).size() > 12:
				davor.global_position = at
				if davor.leap_landing(at + Vector2(64, 0)).is_finite():
					edge = at
					break
		if edge.is_finite():
			break
	if edge.is_finite():
		davor.global_position = edge
		davor.facing = Vector2.RIGHT
		smokva.player._unhandled_input(shift)
		for i in 50:
			await get_tree().physics_frame
		_check(davor.global_position.x > edge.x + 16.0 and nav.is_walkable_position(davor.global_position), "Shift next to an obstacle jumps Davor over it")
	else:
		_check(false, "found an obstacle for Davor to jump")
	_press_in(smokva, "order_hold")
	_check(smokva.party_donat.order == "hold" and party.player_order == "hold", "R tells Donat and the player's own body to hold")
	var held_at := smokva.player.global_position
	var donat_at := smokva.party_donat.global_position
	var away := _walkable_near(smokva, smokva.party_davor.global_position + Vector2(90, 0))
	smokva.party_davor.global_position = away
	for i in 60:
		await get_tree().physics_frame
	_check(smokva.player.global_position.distance_to(held_at) < 8.0 and smokva.party_donat.global_position.distance_to(donat_at) < 8.0, "holding bodies stay put")
	_press_in(smokva, "order_attack")
	_check(smokva.party_donat.order == "attack" and party.player_order == "attack", "T tells them to attack")
	_press_in(smokva, "order_follow")
	_check(smokva.party_donat.order == "follow" and party.player_order == "follow", "Q tells them to follow")
	for i in 240:
		await get_tree().physics_frame
	_check(smokva.player.global_position.distance_to(away) < 40.0 and smokva.party_donat.global_position.distance_to(away) < 40.0, "on follow both walk after Davor's body")
	_press_in(smokva, "party_first")
	_check(smokva.controlled_actor() == smokva.party_donat and smokva.party_donat.controlled and not smokva.party_davor.controlled, "2 puts the player in Donat's body")
	var arcs := _count_slash_arcs(smokva)
	smokva.attack_as(smokva.party_donat)
	_check(_count_slash_arcs(smokva) > arcs, "the attack key slashes with Donat")
	smokva._on_spot("bar_door")
	_check(smokva.in_room() and smokva.in_room(smokva.player.global_position) and smokva.in_room(smokva.party_davor.global_position), "the door takes the whole party into the bar")
	smokva._on_spot("room_door")
	_check(not smokva.in_room() and not smokva.in_room(smokva.player.global_position), "and back out")
	smokva.party_donat.take_damage(10000)
	_check(smokva.party.controlled == 0 and smokva.controlled_actor() == smokva.player, "when Donat's body goes down the player is back in their own")
	_press_in(smokva, "party_first")
	_check(smokva.party.controlled == 0, "a body that is down cannot be taken")
	smokva.party_donat.revive(smokva.party_donat.max_health)
	_press_in(smokva, "party_player")
	_check(smokva.controlled_actor() == smokva.player, "1 puts the player back in their own body")

func _press_in(smokva: SmokvaWorld, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	smokva._unhandled_input(event)

func _walkable_near(smokva: SmokvaWorld, at: Vector2) -> Vector2:
	var spot := smokva.tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func _count_slash_arcs(smokva: SmokvaWorld) -> int:
	var count := 0
	for node in smokva.actors_root.get_children() + smokva.get_children():
		if node is SlashArc and not node.is_queued_for_deletion():
			count += 1
	return count

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _skip_lines() -> void:
	while ui.scene_playing() and ui.scene_lines_left() > 0:
		ui.advance_scene()

func _skip() -> void:
	_skip_lines()
	if ui.scene_playing() and ui._scene_choices.is_empty():
		ui.advance_scene()

func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	for i in 3:
		await get_tree().process_frame

func _capture(label: String) -> void:
	var directory := OS.get_environment("BAVARIN_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	# Long enough for flashes from the step before to fade. The watch and the
	# fight wait meanwhile, so the checks after the picture see what they expect.
	world.set_physics_process(false)
	for node in world.actors_root.get_children():
		node.set_physics_process(false)
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	world.set_physics_process(true)
	for node in world.actors_root.get_children():
		node.set_physics_process(true)
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Bavarin smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
