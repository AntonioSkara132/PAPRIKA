extends Node

## Krpa (TransferStationWorld): runs the whole chapter from the arrival to the
## take-off, checking each step, the walk routes the story uses, the hazards
## and the reload at each checkpoint. Run with an isolated XDG_DATA_HOME.

var game: Node
var world: TransferStationWorld
var ui: GameUI
var checks := 0
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		get_tree().quit(2)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await frames(2)
	ui = game.game_ui
	for flag: String in [GameState.PASSAGE_FLAG, GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
		GameState.BAVARIN_UNLOCK_FLAG, GameState.SKAMP_UNLOCK_FLAG, GameState.AMBAR_UNLOCK_FLAG, GameState.PHOENIX_UNLOCK_FLAG,
		GameState.ROCK77_UNLOCK_FLAG, GameState.TRANSFER_UNLOCK_FLAG, "smokva_dvornik_beaten", "skamp_opto_joined", "phoenix_donat_left",
		"phoenix_lasta_refitted", "phoenix_trained", ShipBattle.HOOK_FLAG]:
		if not GameState.defeated_persistent_enemies.has(flag): GameState.defeated_persistent_enemies.append(flag)
	GameState.become_brine()
	GameState.complete_phoenix_training()
	GameState.restore_health()
	game._on_story_travel_requested("transfer_station")
	await frames(4)
	world = game.world as TransferStationWorld
	check(world != null, "Krpa loads")
	if world == null:
		finish()
		return
	await arrival_and_map()
	await investigation()
	await hulk()
	await scrapyard()
	await square()
	await breach_and_escape()
	await reload_checks()
	finish()

func arrival_and_map() -> void:
	check(world.party.companions.size() == 2 and world.party_opto != null and world.party_olgra != null, "Opto and Olgra; no Donat")
	check(texts().contains("Krpa"), "arrival scene")
	end_scene()
	check(world.has_flag("arrived"), "arrival recorded")
	check(world.fog.z_index > 3000, "the mask covers actors and scenery")
	check(world.regions.size() >= 6, "districts for the mask")
	var start_region := world.region_at(world.marker("arrival"))
	check(start_region != "" and world.has_flag("seen_" + start_region), "the berth district is revealed")
	check(not world.point_revealed(world.marker("hulk_listen")), "the scrapyard is dark before anyone walks there")
	for id in ["veki_post", "market_stall", "bar_listen", "hulk_listen", "hulk_door", "crane_climb", "cab_door_at", "square",
		"dvornik_fight", "cp_scrapyard", "cp_square", "cp_breach", "breach_plug", "airlock_west"]:
		check(world.markers.has(id), "marker " + id)
		check(not world.tiled_loader.get_walk_path(world.marker("arrival"), world.marker(id)).is_empty(), "walk path to " + id)
	for id in ["hulk_hatch_at", "hulk_kids", "hulk_guard_0", "hulk_guard_1"]:
		check(world.area(world.marker(id)) == "hulk", id + " is in the Hulk")
	check(not world.tiled_loader.get_walk_path(world.marker("hulk_hatch_at"), world.marker("hulk_kids")).is_empty(), "inside the Hulk the hatch reaches the children")
	check(not world.tiled_loader.get_walk_path(world.marker("cab_exit_at"), world.marker("rent_book")).is_empty(), "inside the cab the ladder reaches the rent book")
	check(world.cameras.size() >= 5, "dock cameras")
	check(world.children.size() == TransferStationWorld.CHILDREN, "24 children")
	check(not world.children[0].visible, "children hidden before the Hulk")
	# Walk the full collision body along the escape route the story uses.
	for id in ["market_stall", "bar_listen", "hulk_listen", "crane_climb", "cp_scrapyard", "square", "cp_breach", "airlock_west", "arrival"]:
		check(await walk_to(world.marker(id)), "physical walk to " + id)

func investigation() -> void:
	world.move_player(world.marker("market_stall"))
	world.use_spot("market_stall")
	check(texts().contains("thirty small bowls"), "stall clue")
	end_scene()
	check(world.has_flag("clue_stall") and not world.has_flag("hulk_known"), "one clue is not enough")
	world.move_player(world.marker("cab_door_at"))
	world.use_spot("cab_door")
	check(world.area() == "cab", "into the crane cab")
	world.use_spot("rent_book")
	check(texts().contains("WRECK 3"), "rent book")
	end_scene()
	check(world.has_flag("clue_rent") and world.has_flag("hulk_known"), "two clues make the Hulk known")
	end_scene()
	world.use_spot("monitor")
	check(texts().contains("EAST BERTH"), "monitor")
	end_scene()
	world.use_spot("cab_exit")
	check(world.area() == "dock", "out of the cab")
	world.move_player(world.marker("bar_listen"))
	world.party_olgra.global_position = world.marker("bar_listen")
	world.use_spot("bar_listen")
	check(texts().contains("third hull"), "Olgra hears the bar")
	end_scene()

func hulk() -> void:
	world.move_player(world.marker("crane_climb"))
	world.use_spot("crane_climb")
	end_scene()
	check(world.player.global_position.distance_to(world.marker("crane_top")) < 24.0, "up the crane")
	world.use_spot("crane_top")
	end_scene()
	world.use_spot("hulk_roof")
	check(world.area() == "hulk", "through the roof hatch")
	check(world.guards.size() == 2, "two guards")
	check(world.children[0].visible, "the children are there")
	world.use_spot("hulk_kids")
	check(texts().contains("guards first"), "the children wait for the guards")
	end_scene()
	for guard: Enemy in world.guards.values():
		guard.take_damage(99999, guard.global_position)
	await frames(2)
	check(world.guards_clear(), "guards down")
	world.use_spot("hulk_kids")
	check(texts().contains("All of it"), "Olgra hears Sevina")
	end_scene()
	check(world.has_flag("found") and world.has_flag("republic_docked"), "found and docked")
	check(world.has_flag("bombard") and world.republic_ship.visible, "the bombardment starts with the Republic ship at the berth")
	check(world.point_revealed(world.marker("hulk_listen")), "the bombardment lifts the mask")
	check(world._blocker_art.has("quay_east"), "a fallen stack blocks the quay east")
	end_scene()
	check(world.barrage.running, "Sevina shells the dock")
	check(world.ruins.buildings.size() >= 40, "the dock's buildings can be hit")
	var burning := 0
	var fallen := 0
	for i: int in world.ruins.buildings:
		if world.ruins.level(i) == 1: burning += 1
		elif world.ruins.level(i) == 2: fallen += 1
	check(burning >= 5 and fallen >= 2, "the first salvo sets houses burning and brings some down")
	check(world.has_flag("ruin_%d_down" % world.ruins.buildings.keys().filter(func(i: int) -> bool: return world.ruins.level(i) == 2)[0]), "fallen houses are in the flags")
	var lasta_safe := true
	for i: int in world.ruins.buildings:
		if (world.ruins.buildings[i]["rect"] as Rect2).has_point(world.marker("lasta_ramp")): lasta_safe = false
	check(lasta_safe, "the Lasta is never hit")
	world.use_spot("hulk_cargo")
	check(texts().contains("Jammed"), "the cargo door is jammed")
	end_scene()
	world.use_spot("hulk_hatch")
	end_scene()
	check(world.has_flag("out") and world.area() == "dock", "down the crane with the children")
	var falling := false
	for i in 120:
		await frames(1)
		if world.barrage.get_children().any(func(n: Node) -> bool: return n is ArtilleryShell):
			falling = true
			break
	check(falling, "shells fall all over the dock")
	var standing_before := world.ruins.standing_in(world.OUTSIDE_RECT).size()
	await frames(240)
	check(world.ruins.standing_in(world.OUTSIDE_RECT).size() < standing_before or world.ruins.buildings.values().filter(func(e: Dictionary) -> bool: return int(e["level"]) > 0).size() > 10, "the shelling keeps knocking the dock down")
	var kid: Node2D = world.children[0]
	check(kid.global_position.distance_to(world.player.global_position) < 140.0, "the children follow")

func scrapyard() -> void:
	world.move_player(world.marker("cp_scrapyard"))
	await frames(3)
	check(texts().contains("million a head"), "the Sokoli come for the children")
	end_scene()
	check(world.foes.size() == 3, "three Sokoli")
	await frames(2)
	for id: String in world.foes.keys():
		var foe: SokolEnemy = world.foes[id]
		foe.take_damage(99999, foe.global_position)
	await frames(2)
	check(texts().contains("burn with them"), "the Sokoli run off")
	end_scene()
	check(world.has_flag("sokoli_fled"), "sokoli_fled")
	check(GameState.defeated_persistent_enemies.has("krpa_sokoli_fled"), "the step is saved in the flags")

func square() -> void:
	world.move_player(world.marker("square"))
	await frames(3)
	check(texts().contains("Die well"), "Sevina leaves Dvornik")
	end_scene()
	var dvornik: KrpaFoes.KrpaDvornik = world.foes.get("dvornik")
	check(dvornik != null and dvornik.max_health == KrpaFoes.DVORNIK_HEALTH, "Dvornik fights in his coat")
	if dvornik == null:
		return
	var before := dvornik.health
	dvornik.take_damage(100, dvornik.global_position)
	check(before - dvornik.health >= 90, "no plate turns the blow")
	dvornik.take_damage(99999, dvornik.global_position)
	await frames(2)
	check(texts().contains("I stood"), "Dvornik's last words")
	end_scene()
	await frames(2)
	check(world.has_flag("dvornik_dead") and not is_instance_valid(dvornik), "Dvornik dies on the dock")

func breach_and_escape() -> void:
	world.move_player(world.marker("cp_breach"))
	await frames(3)
	check(texts().contains("tears open"), "the breach")
	check(not world.breach.active, "no pull while the breach scene's text is up")
	end_scene()
	check(world.breach.wind_on(), "the air pulls toward the hole")
	check(not world.breach.wind_rect.has_point(world.marker("breach_safe")), "the breach checkpoint is outside the pull")
	world.move_player(world.marker("breach_safe"))
	var lost_before := world.breach.lost_count()
	await frames(120)
	check(world.breach.lost_count() == lost_before, "nobody is pulled in while waiting at the checkpoint")
	check(not world.breach.wind_rect.has_point(world.spots["breach_plug"].global_position), "the plug spot is outside the pull")
	world.hold_breach()
	check(texts().contains("Senator's son"), "Sevina's offer")
	check(texts().contains("No."), "Opto refuses")
	end_scene()
	await frames(3)
	check(world.breach.is_plugged(), "Opto holds the hole")
	check(not world.breach.wind_on(), "no wind while Opto holds it")
	check(await walk_to(world.marker("airlock_west")), "with the hole held the MC walks to the airlock")
	var kids := world._living_children()
	for i in kids.size():
		kids[i].global_position = world.marker("airlock_west") + Vector2(i % 5 * 4, i / 5 * 4)
	world.move_player(world.marker("airlock_west"))
	for i in kids.size():
		kids[i].global_position = world.marker("airlock_west") + Vector2(i % 5 * 4, i / 5 * 4)
	await frames(3)
	check(texts().contains("counts them in"), "through the airlock")
	end_scene()
	check(world.has_flag("escaped"), "escaped")
	check(world.story_status_text().contains("24 children"), "all 24 saved")

func reload_checks() -> void:
	# A save in the middle of the escape loads at its checkpoint.
	for flag in ["krpa_escaped", "krpa_dvornik_dead", "krpa_breach_open", "krpa_offer"]:
		GameState.defeated_persistent_enemies.erase(flag)
	GameState.player_position = world.marker("arrival")
	world.apply_loaded_state()
	await frames(2)
	check(world.player.global_position.distance_to(world.marker("cp_square")) < 24.0, "a reload after the scrapyard starts at the square checkpoint")
	check(world.barrage.running, "the shelling goes on after a reload")
	check(world.republic_ship.visible and not world.sokoli_ship.visible, "ships after a reload")

func walk_to(destination: Vector2, actor: CharacterBody2D = null) -> bool:
	var body := world.player if actor == null else actor
	body.set_physics_process(false)
	var path := world.tiled_loader.get_walk_path(body.position, destination)
	for point in path:
		var ticks := 0
		while body.position.distance_to(point) > 3.0 and ticks < 90:
			await get_tree().physics_frame
			body.velocity = (point - body.position).normalized() * 130.0
			body.move_and_slide()
			ticks += 1
		if ticks >= 90:
			print("Physical passage blocked at ", body.position, " toward ", point, " destination ", destination)
			var hit := body.get_last_slide_collision()
			if hit != null: print("  by ", hit.get_collider(), " ", (hit.get_collider() as Node).get_path() if hit.get_collider() is Node else "")
			body.set_physics_process(true)
			return false
	body.set_physics_process(true)
	return true

func texts() -> String:
	var result := ""
	for line: Dictionary in ui._scene_lines: result += String(line["text"]) + "\n"
	return result

func end_scene() -> void:
	ui._end_scene(Callable())

func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func finish() -> void:
	print("Krpa: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
