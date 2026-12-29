extends Node

## Walks the map of Touch with the movement keys, from the ship to every part of it.

func _ready() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		push_error("The Touch playtest needs an isolated save directory.")
		get_tree().quit(1)
		return
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	for id in [CruiserBrig.SURRENDER_FLAG, CruiserBrig.MC_TALK_FLAG, CruiserBrig.CELL_FLAG, CruiserBrig.OPTO_DONE_FLAG,
			CruiserBrig.DONAT_FLAG, CruiserBrig.DONE_FLAG, CruiserBrig.TOGETHER_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS \
		+ GameData.SKAMP_THANKS_HEALTH + GameData.DAVOR_DRILL_HEALTH + GameState.PHOENIX_MC_HEALTH_BONUS
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	for id in [CruiserEscape.HAMMER_FLAG, CruiserEscape.CAGE_FLAG, CruiserEscape.HAND_FLAG, CruiserEscape.PLATFORM_FLAG, CruiserEscape.GEAR_FLAG, CruiserEscape.CELL_FLAG, CruiserEscape.DECK_FLAG,
			CruiserEscape.BUNKS_FLAG, CruiserEscape.HALL_FLAG, CruiserEscape.VEKI_FLAG, CruiserEscape.FORWARD_FLAG, CruiserEscape.RAJA_FLAG, CruiserEscape.GREBLO_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	GameState.inventory["iron_armor"] = 1
	GameState.equipment["armor"] = "iron_armor"
	GameState.inventory["iron_sword"] = 1
	GameState.equipment["weapon"] = "iron_sword"
	GameState.dijkhaven_position = [148, 1950]
	for id in [CruiserEscape.ESCAPED_FLAG, EscortFlight.ABOARD_FLAG, TouchWorld.JOURNEY_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	for i in 8:
		await get_tree().process_frame
	# Only the ground is tried here: the story's scenes would hold the player still.
	game.world.story = false
	game.game_ui.cancel_scene()
	game.world._scene_on = false
	game.world._save()
	print("At %s, area %s" % [game.world.player.global_position, game.world.area])
	var w: Node = game.world
	var p: Node2D = w.player
	print("paused %s ui_open %s scene %s" % [get_tree().paused, p.ui_is_open(), game.game_ui.scene_playing()])
	var home := p.global_position
	for dir in ["move_right", "move_left", "move_up", "move_down"]:
		w.move_player(home)
		Input.action_press(dir)
		for i in 240:
			await get_tree().physics_frame
		Input.action_release(dir)
		print("%s: moved %s" % [dir, p.global_position - home])
	var failures := 0
	var nudges := 0
	# Follow the calculated paths with the movement keys only.
	for goal in ["touch_wheat_edge_at", "touch_wheat_at", "touch_gate_at", "touch_well_at", "touch_bakery_at", "touch_school_road_at", "touch_yard_at", "touch_school_at", "touch_hatch_at", "touch_well_at", "touch_inn_at", "touch_donat_home_at", "touch_mill_at", "FARM", "touch_well_at", "touch_ship_look_at", "QUAY", "touch_davor_home_at", "BARNS", "touch_mc_at"]:
		var places := {"FARM": Vector2(985, 775), "QUAY": Vector2(985, 440), "BARNS": Vector2(1000, 150)}
		var to: Vector2 = w.marker("touch_rect_origin") + places[goal] * TouchWorld.K if places.has(goal) else w.marker(goal)
		to = w._walkable(to)
		var path: PackedVector2Array = w.tiled_loader.get_walk_path(p.global_position, to)
		var k := 0
		var frames := 0
		var still := 0
		var last := p.global_position
		while k < path.size() and frames < 4000 and still < 200:
			var d := path[k] - p.global_position
			if d.length() < 5.0:
				k += 1
				continue
			for a in [["move_left", d.x < -2], ["move_right", d.x > 2], ["move_up", d.y < -2], ["move_down", d.y > 2]]:
				if a[1]: Input.action_press(a[0])
				else: Input.action_release(a[0])
			await get_tree().physics_frame
			frames += 1
			if still in [10, 60, 110, 160]:
				# Caught on a corner: step away from it, as a player does, each time another way.
				var way: String = ["move_up", "move_down", "move_left", "move_right"][(int(still / 50.0) + nudges) % 4]
				nudges += 1
				for a in ["move_left", "move_right", "move_up", "move_down"]:
					Input.action_release(a)
				Input.action_press(way)
				for i in 10:
					await get_tree().physics_frame
				Input.action_release(way)
				path = w.tiled_loader.get_walk_path(p.global_position, to)
				k = 1
				last = Vector2.INF
				still += 1
				continue
			still = still + 1 if p.global_position.distance_to(last) < 0.2 else (still if last == Vector2.INF else 0)
			last = p.global_position
		var ok := p.global_position.distance_to(to) < 24.0
		failures += 0 if ok else 1
		print("%s %s: %.0f s on foot" % ["ok  " if ok else "FAIL", goal, frames / 60.0] + ("" if ok else ", stopped at %s, step %d of %d" % [p.global_position, k, path.size()]))
	print("touch_walk_smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
