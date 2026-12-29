extends Node

## The obstacles on the way to the bridge of the Istrator ship (KizaruObstacles):
## the bridge door stays bolted until Davor leaps the hole in the Radio Room's
## floor to pull a lever and Donat's Glitch Dash takes him into the Armoury's
## cage to draw a bolt; the bolt thrower in the Records Office shoots the
## party, and Opto's shield stops its bolts; each companion has his line once;
## all of it stays after a load. Also: a knockout on the Lasta in flight
## wakes the player in the Lasta's control room. The soldiers are all beaten
## first, so they stay out of it. Run with an isolated XDG_DATA_HOME.

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var obstacles: KizaruObstacles
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Istrator obstacle tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	KizaruSoldiersSetup.flags()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	if smokva == null:
		_check(false, "Smokva loads")
		_finish()
		return
	ui.cancel_scene()
	await _check_lasta_knockout()
	for group: Dictionary in KizaruSoldiers.GROUPS:
		for i in (group["soldiers"] as Array).size():
			smokva.set_skamp_flight_flag(KizaruSoldiers.flag("%s_%d" % [group["id"], i + 1]))
	smokva.kizaru_soldiers.reset()
	smokva.cross_to_kizaru()
	await _frames(2)
	ui.cancel_scene()
	obstacles = smokva.kizaru_obstacles
	await _check_blocked()
	await _check_gap()
	await _check_grate()
	await _check_thrower()
	await _check_load()
	_finish()

func _at(deck: String, plan: Vector2) -> Vector2:
	return smokva._walkable(obstacles.plan_to_world(deck, plan))

func _path(from: Vector2, to: Vector2) -> bool:
	return not smokva.tiled_loader.get_walk_path(from, to).is_empty()

func _check_lasta_knockout() -> void:
	smokva.move_player(smokva.marker("flight_entry") + Vector2(20, 0))
	await _frames(2)
	_check(smokva.in_flight(), "the Lasta is in flight over Smokva")
	smokva.player.take_damage(99999, smokva.player.global_position, true)
	await _frames(3)
	_check(smokva.player.global_position.distance_to(smokva.marker("flight_entry")) < 24.0 and smokva.in_ship(smokva.player.global_position), "a knockout on the Lasta in flight wakes the player in the control room")
	ui.cancel_scene()
	GameState.restore_health()

func _check_blocked() -> void:
	var lever := obstacles.pocket_centre(obstacles.lever_cells)
	var cage := obstacles.pocket_centre(obstacles.cage_cells)
	_check(smokva.area(lever) == "kz_upper" and smokva.kizaru_fog["upper"].room_at(lever) - 9 == 8, "the lever is in the Radio Room")
	_check(smokva.area(cage) == "kz_main" and smokva.kizaru_fog["main"].room_at(cage) - 9 == 9, "the cage is in the Armoury")
	_check(smokva.tiled_loader.is_walkable_position(lever) and not _path(smokva.marker("kz_upper_microphone"), lever), "the hole keeps everyone from the lever")
	_check(smokva.tiled_loader.is_walkable_position(cage) and not _path(smokva.marker("kz_main_armoury"), cage), "the bars keep everyone from the bolt")
	_check(obstacles.bridge_bolted() and smokva.tiled_loader.group_blocked("kz_bridge"), "the bridge door is bolted")
	_check(is_instance_valid(obstacles.thrower) and smokva.kizaru_fog["main"].room_at(obstacles.thrower.global_position) - 9 == KizaruObstacles.RECORDS_ROOM, "the bolt thrower stands in the Records Office")
	smokva.move_player(smokva.marker("kz_main_bridge_door") + Vector2(-20, 0))
	await _frames(3)
	_check(_scene_texts().contains("two big gold bolts"), "at the door, a line about its bolts")
	ui.cancel_scene()
	await _frames(2)
	_check(smokva.skamp_flight_flag("kz_hint_thrower") and _scene_texts().contains("shield") and _scene_texts().contains("(4)"), "then Opto's line about the bolt thrower and his shield")
	ui.cancel_scene()
	_check(not smokva.on_kizaru_bridge(smokva.player.global_position) and not smokva.kizaru_fight_active, "and nobody gets onto the bridge")

func _check_gap() -> void:
	smokva.party.select(0)
	var lever := obstacles.pocket_centre(obstacles.lever_cells)
	var below := lever + Vector2(0, 40)
	smokva.move_player(below)
	await _frames(3)
	_check(smokva.skamp_flight_flag("kz_hint_lever") and _scene_texts().contains("I can jump that") and _scene_texts().contains("(3)"), "Davor talks about the hole the first time, and names his key")
	ui.cancel_scene()
	_check(smokva.party.select(2) and smokva.controlled_actor() == smokva.party_davor, "the player takes over Davor")
	var davor := smokva.party_davor
	davor.global_position = below
	davor.facing = Vector2.UP
	_check(davor.controlled_leap(), "Davor leaps")
	await _frames(90)
	_check(obstacles.lever_cells.has(Vector2i((davor.global_position / 16.0).floor())), "and lands by the lever")
	var spot: Node = obstacles._spots["lever"]
	_check(spot.get_interaction_text().contains("lever"), "the lever can be pulled")
	spot.interact(davor)
	_check(smokva.skamp_flight_flag("kz_lever_pulled") and _scene_texts().contains("loose plank"), "Davor pulls it and lays a plank")
	ui.cancel_scene()
	_check(_path(smokva.marker("kz_upper_microphone"), lever), "the others can walk over the plank")
	_check(spot.get_interaction_text().is_empty() and obstacles.bridge_bolted(), "one bolt is drawn, one to go")

func _check_grate() -> void:
	smokva.party.select(0)
	var cage := obstacles.pocket_centre(obstacles.cage_cells)
	var front := smokva._walkable(cage + Vector2(0, 34))
	smokva.move_player(front)
	await _frames(3)
	_check(smokva.skamp_flight_flag("kz_hint_cage") and _scene_texts().contains("Glitch Dash") and _scene_texts().contains("(2)"), "Donat talks about the cage the first time, and names his key")
	ui.cancel_scene()
	_check(not obstacles._spots["cage"].get_interaction_text().is_empty(), "the cage can be looked at")
	_check(smokva.party.select(1) and smokva.controlled_actor() == smokva.party_donat, "the player takes over Donat")
	var donat := smokva.party_donat
	donat.global_position = front
	donat.facing = (cage - front).normalized()
	donat.glitch_meter = 100.0
	await _frames(1)
	_check(donat.glitch_dash(), "Donat dashes at the bars")
	await _frames(20)
	_check(obstacles.cage_cells.has(Vector2i((donat.global_position / 16.0).floor())), "and comes out inside the cage")
	var bolt: Node = obstacles._spots["cage_bolt"]
	_check(not bolt.get_interaction_text().is_empty(), "where the bolt is")
	bolt.interact(donat)
	_check(smokva.skamp_flight_flag("kz_cage_bolt") and not smokva.tiled_loader.group_blocked("kz_cage"), "drawing it opens the cage")
	ui.cancel_scene()
	_check(not obstacles.bridge_bolted() and not smokva.tiled_loader.group_blocked("kz_bridge"), "both bolts drawn, the bridge door opens")

func _check_thrower() -> void:
	smokva.party.select(0)
	var thrower := obstacles.thrower
	var door := _at("main", KizaruObstacles.THROWER_AT + Vector2(-60, 0))
	smokva.move_player(smokva.marker("kz_main_armoury"))
	await _frames(3)
	_check(not thrower.active, "the bolt thrower is quiet while the party is elsewhere")
	smokva.move_player(door)
	await _frames(3)
	_check(thrower.active, "in the Records Office it takes aim")
	GameState.restore_health()
	var start_health := GameState.health
	await _frames(90)
	_check(GameState.health < start_health or _hurt_companion(), "its bolts hit the party")
	GameState.restore_health()
	for companion in smokva._companions():
		companion.revive(companion.max_health)
	_check(smokva.party.select(3) and smokva.controlled_actor() == smokva.party_opto, "the player takes over Opto")
	var opto := smokva.party_opto
	opto.global_position = door
	_check(opto.raise_shield(), "Opto raises his shield")
	await _frames(70)
	_check(opto.shield_up(), "the shield is up")
	var health := opto.health
	var hits := 0
	for i in 60:
		await _frames(1)
		for node in smokva.actors_root.get_children():
			if node is Projectile and not node.from_player and node.global_position.distance_to(opto.global_position) < OptoFighter.SHIELD_RADIUS - 6:
				hits += 1
	_check(opto.health == health and hits == 0, "inside the shield its bolts do Opto no harm (%d inside)" % hits)
	thrower.take_damage(100000, thrower.global_position)
	await _frames(3)
	_check(smokva.skamp_flight_flag("kz_thrower_broken") and not is_instance_valid(obstacles.thrower), "beaten, the bolt thrower stays broken")

func _hurt_companion() -> bool:
	for companion in smokva._companions():
		if companion.health < companion.max_health:
			return true
	return false

func _check_load() -> void:
	smokva.move_player(smokva.marker("kz_main_entry"))
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading aboard")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	ui.cancel_scene()
	await _frames(2)
	obstacles = smokva.kizaru_obstacles
	_check(not smokva.tiled_loader.group_blocked("kz_hole") and not smokva.tiled_loader.group_blocked("kz_cage") and not smokva.tiled_loader.group_blocked("kz_bridge"), "the plank, the open cage and the open bridge door stay after a load")
	_check(not is_instance_valid(obstacles.thrower), "the bolt thrower stays broken after a load")

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Istrator obstacles smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
