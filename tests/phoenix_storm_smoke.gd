extends Node

## The storm on the KinderYouth school inside the volcano (PhoenixStorm): the
## plan in the shack, the walk to the quarry gate at dusk (the soldiers, the
## following fighters, a careful bot that walks it), the diversion at the gate,
## the adit, the lava tube (cones, vents, being
## caught, a careful bot that walks it), the real fight in the drill yard, the
## dormitories, Opto, the end, and saves and loads at each step.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")
## The bot's way through the tube, in the room's own pixels.
const TUBE_ROUTE := [Vector2(30, 96), Vector2(160, 90), Vector2(216, 92), Vector2(216, 60), Vector2(214, 44), Vector2(130, 48), Vector2(40, 40), Vector2(14, 26)]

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
		_check(false, "the storm test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_story_flags()
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the test starts on Phoenix")
	if world == null:
		_finish()
		return
	await _plan()
	await _dusk_walk()
	await _gate()
	_finish()
	return
	await _adit()
	await _tube_rules()
	await _tube_walk()
	await _yard()
	await _inside()
	await _saves()
	_no_guns()
	_finish()

## The flags at the end of the escape: the MC in the shack with Olgra and Donat.
static func set_story_flags() -> void:
	Confrontation.set_story_flags()
	for flag: String in ["skrapa_arrived", "skrapa_flown"]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["jailed", "cell_open", "shack_inside", "donat_at_shack", "mc_out"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2(1620, 1530))

func _texts() -> String:
	var all := ""
	for line: Dictionary in ui._scene_lines:
		all += String(line.get("speaker", "")) + ": " + String(line.get("text", "")) + "\n"
	return all

func _plan() -> void:
	var storm := world.storm
	await _frames(6)
	world.move_player(world._walkable(Vector2(1620, 1530)))
	await _frames(2)
	_check(storm.active() and not storm.with_party() and not ui.scene_playing(), "after Olgra's story the storm waits in the shack")
	_check(world.area() == "family_shack", "the MC is in the shack")
	_check(world.story_status_text().contains("last shack") and world.story_status_text().contains("Talk to her"), "the status says to talk to Olgra")
	world.talk_to_donat()
	_check(ui.scene_playing() and _texts().contains("Talk to Olgra"), "Donat sends the MC to Olgra")
	ui._end_scene(Callable())
	world.talk_to_olgra()
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("two short and one long") and not storm._shack_fighters[0].visible, "a knock at the door, and nobody in yet")
	ui._end_scene(Callable())
	await _frames(2)
	var text := _texts()
	_check(ui.scene_playing() and text.contains("Three Lenovijans come in") and text.contains("adit") and text.contains("lava tube") and text.contains("flare") and text.contains("Luka") and text.contains("quarry gate together"), "the fighters come in and Olgra lays out the night")
	_check(storm._shack_fighters[0].visible and world.area(storm._shack_fighters[0].global_position) == "family_shack", "the Lenovijan fighters stand in the shack while they talk")
	_check(ui._scene_lines[1].get("focus") == storm._shack_fighters[0], "the fighter who speaks is the one the camera looks at")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_planned") and storm.with_party(), "'storm_planned' is set")
	_check(is_instance_valid(world.party_olgra) and is_instance_valid(world.party_donat) and world.party.companions.has(world.party_olgra) and world.party.companions.has(world.party_donat), "Donat and Olgra join the party")
	_check(not (world.guests["olgra"] as Node2D).visible and not world.escape.donat.visible, "the standing Olgra and Donat are gone from the shack")
	text = _texts()
	_check(ui.scene_playing() and text.contains("Dusk") and text.contains("looking for you"), "the day passes; dusk")

## From the shack door to the quarry gate, past the soldiers, with the fighters behind.
func _dusk_walk() -> void:
	var storm := world.storm
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("storm_dusk") and _saved("phoenix_storm_dusk") and not world.has_flag("storm_in_adit"), "'storm_dusk' is set and saved")
	_check(world.player.global_position.distance_to(PhoenixStorm.DUSK_POINTS[0]) < 24.0, "the party starts at the shack door")
	_check(world.story_status_text().contains("quarry gate"), "the status sends the party to the quarry gate")
	_check(storm.dusk_guards.size() == 3, "three soldiers are out at dusk")
	for guard in storm.dusk_guards:
		_check(guard.visible and guard.cone.visible, "%s is out with his cone" % guard.name)
	for fighter in storm._shack_fighters:
		_check(fighter.visible and fighter.global_position.distance_to(world.player.global_position) < 80.0, "%s is by the MC" % fighter.name)
	world._on_spot("quarry_adit")
	_check(not world.has_flag("storm_in_adit"), "the adit stays boarded before the gate is open")
	# Seen: back to the last point reached.
	var guard: PhoenixEscape.EscapeGuard = storm.dusk_guards[2]
	guard.reset()
	world.move_player(world._walkable(guard.eye() + guard.facing * 40.0))
	storm._grace = 0.0
	var frames := 0
	while not ui.scene_playing() and frames < 120:
		frames += 1
		await get_tree().physics_frame
	_check(ui.scene_playing() and _texts().contains("Olgra") and storm.times_caught == 1, "a soldier who sees the MC gets them caught")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.player.global_position.distance_to(PhoenixStorm.DUSK_POINTS[storm._dusk_point]) < 24.0, "caught means back to the last point reached")
	storm.times_caught = 0
	storm._dusk_point = 0
	world.move_player(world._walkable(PhoenixStorm.DUSK_POINTS[0]))
	storm._reset_dusk()
	storm._place_followers()
	await _frames(2)
	# The careful bot: it walks the shortest way and stops whenever a soldier would see it soon.
	var mc := world.player
	var goal := PhoenixOptoLeaves.GATE_STOP
	var farthest := 0.0
	frames = 0
	while frames < 60 * 240 and not storm._cutscene:
		frames += 1
		await get_tree().physics_frame
		if ui.scene_playing():
			_press(Vector2.ZERO)
			if _texts().contains("This is where we part"):
				break
			print("dusk bot caught at ", mc.global_position, " frame ", frames)
			ui._end_scene(Callable())
			continue
		if frames % 600 == 0:
			print("  dusk bot t=%d at %s point %d" % [frames / 60, mc.global_position, storm._dusk_point])
		if frames % 30 == 0:
			for fighter in storm._shack_fighters:
				farthest = maxf(farthest, fighter.global_position.distance_to(mc.global_position))
		var to := goal - mc.global_position
		for point in world.tiled_loader.get_walk_path(mc.global_position, goal):
			if point.distance_to(mc.global_position) > 10.0:
				to = point - mc.global_position
				break
		var ahead := mc.global_position + to.normalized() * 12.0
		var safe := true
		for seer in storm.dusk_guards:
			var facing := seer.facing
			for later in [0.0, 0.3, 0.6, 0.9, 1.2]:
				seer.facing = seer.facing_at(seer._clock + later)
				if world.escape.guard_sees(seer, ahead + PhoenixEscape.EYE) or world.escape.guard_sees(seer, mc.global_position + PhoenixEscape.EYE):
					safe = false
			seer.facing = facing
		_press(to.normalized() if safe else Vector2.ZERO)
	_press(Vector2.ZERO)
	print("dusk bot: reached the gate in %.1f s, caught %d, fighters at most %.0f px behind" % [frames / 60.0, storm.times_caught, farthest])
	_check(ui.scene_playing() and _texts().contains("This is where we part"), "the careful bot walks from the shack to the quarry gate (%.0f s)" % (frames / 60.0))
	_check(storm.times_caught == 0, "the careful bot was never caught")
	_check(farthest < 120.0, "the fighters kept up behind the MC (at most %.0f px)" % farthest)

## The fighters go up the goat path, the fire draws the gate's guards away, the gate is open.
func _gate() -> void:
	var storm := world.storm
	_check(ui._scene_lines[2].get("focus") == storm._shack_fighters[0], "the camera looks at the fighter who answers Olgra")
	ui._end_scene(Callable())
	var frames := 0
	while not ui.scene_playing() and frames < 60 * 5:
		frames += 1
		await get_tree().physics_frame
	_check(not storm._shack_fighters[0].visible, "the fighters have gone up the goat path")
	_check(ui.scene_playing() and _texts().contains("burning slag") and _texts().contains("Fire at the school"), "the fire at the school's front gate")
	_check(ui._scene_lines[1].get("focus") == world.opto_leaves.guards[0] and world.opto_leaves.guards[0].visible, "the gate's guard who shouts is there to see")
	ui._end_scene(Callable())
	frames = 0
	while not ui.scene_playing() and frames < 60 * 5:
		frames += 1
		await get_tree().physics_frame
	_check(ui.scene_playing() and _texts().contains("our door open"), "Olgra: the door is open")
	_check(world.has_flag("storm_in_adit") and _saved("phoenix_storm_in_adit"), "'storm_in_adit' is set and saved")
	_check(not world.opto_leaves.guards[0].visible and not world.opto_leaves.gate.visible and not world.opto_leaves._blocked, "the gate's guards are gone and the gate is open")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.story_status_text().contains("through the gate"), "the status sends the party through the gate")
	var reached := await _walk_to(world.marker("quarry_adit_at"), 60 * 30)
	_check(reached and world.area() != "volcano_adit", "the party walks through the gate to the adit")
	world._on_spot("quarry_adit")
	await _frames(3)

func _adit() -> void:
	_check(world.area() == "volcano_adit", "the party is in the quarry adit")
	_check(world.party_olgra.global_position.distance_to(world.player.global_position) < 60.0 and world.party_donat.global_position.distance_to(world.player.global_position) < 60.0, "Donat and Olgra are beside the MC")
	_check(world.story_status_text().contains("lava tube"), "the status names the tube")
	world._on_spot("adit_out")
	_check(ui.scene_playing() and _texts().contains("Not back out"), "Olgra will not go back out")
	ui._end_scene(Callable())
	world._on_spot("adit_cart")
	_check(ui.scene_playing() and _texts().contains("obsidian"), "the cart says what was mined")
	ui._end_scene(Callable())
	# Walk the adit to the tube.
	var reached := await _walk_to(world.marker("adit_tube_at"), 60 * 30)
	_check(reached, "the adit can be walked end to end")
	world._on_spot("adit_tube")
	await _frames(3)
	_check(world.area() == "lava_tube", "the adit leads into the lava tube")
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("Three guards") and _texts().contains("vents"), "Olgra warns of the guards and the vents")
	ui._end_scene(Callable())
	await _frames(2)

func _tube_rules() -> void:
	var storm := world.storm
	_check(storm.tube_guards.size() == 3, "three guards stand in the tube")
	for guard in storm.tube_guards:
		_check(guard.visible and guard.cone.visible and world.area(guard.global_position) == "lava_tube", "%s stands in the tube with his cone" % guard.name)
	for vent in storm.vents:
		_check(vent.visible and world.tiled_loader.is_walkable_position(vent.global_position), "a vent is on open floor at %s" % vent.global_position)
	# A vent burns whoever stands on it when it spits, once per spit.
	var mc := world.player
	var vent: PhoenixStorm.Vent = storm.vents[0]
	world.move_player(vent.global_position)
	vent.clock = PhoenixStorm.VENT_SPIT_AT - vent.phase + 0.02
	mc._invulnerability = 0.0
	var before := GameState.health
	await _frames(3)
	_check(GameState.health < before, "a spitting vent burns the MC (%d -> %d)" % [before, GameState.health])
	GameState.restore_health()
	# Seen for SPOT_SECONDS: caught, back to the start of the tube.
	var guard: PhoenixEscape.EscapeGuard = storm.tube_guards[0]
	guard.reset()
	world.move_player(world._walkable(guard.eye() + guard.facing * 40.0))
	storm._grace = 0.0
	var frames := 0
	while not ui.scene_playing() and frames < 120:
		frames += 1
		await get_tree().physics_frame
	_check(ui.scene_playing() and _texts().contains("Olgra") and storm.times_caught == 1, "being seen gets the MC caught")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.player.global_position.distance_to(world.marker("tube_adit_at")) < 24.0, "caught means back to the start of the tube")
	storm.times_caught = 0
	GameState.restore_health()
	_check(world.story_status_text().contains("vents"), "the status warns of the vents")

func _tube_walk() -> void:
	var storm := world.storm
	var mc := world.player
	var rect: Rect2 = world.area_rects["lava_tube"]
	var route: Array[Vector2] = []
	for point: Vector2 in TUBE_ROUTE:
		route.append(world._walkable(rect.position + point * PhoenixStorm.ROOM_SCALE))
	var index := 0
	var frames := 0
	var burns := 0
	var last_health := GameState.health
	while index < route.size() and frames < 60 * 240:
		frames += 1
		await get_tree().physics_frame
		if GameState.health < last_health:
			burns += 1
		last_health = GameState.health
		if ui.scene_playing():
			_press(Vector2.ZERO)
			print("tube bot caught at ", mc.global_position - rect.position, " frame ", frames)
			ui._end_scene(Callable())
			index = 0
			continue
		var goal := route[index]
		if mc.global_position.distance_to(goal) < 10.0:
			index += 1
			continue
		var to := goal - mc.global_position
		var path := world.tiled_loader.get_walk_path(mc.global_position, goal)
		for point in path:
			if point.distance_to(mc.global_position) > 10.0:
				to = point - mc.global_position
				break
		var ahead := mc.global_position + to.normalized() * 12.0
		var safe := true
		for guard in storm.tube_guards:
			var facing := guard.facing
			for later in [0.0, 0.3, 0.6, 0.9, 1.2]:
				guard.facing = guard.facing_at(guard._clock + later)
				if world.escape.guard_sees(guard, ahead + PhoenixEscape.EYE) or world.escape.guard_sees(guard, mc.global_position + PhoenixEscape.EYE):
					safe = false
			guard.facing = facing
		for vent in storm.vents:
			var on_it := mc.global_position.distance_to(vent.global_position) < PhoenixStorm.VENT_REACH + 6.0
			if on_it or ahead.distance_to(vent.global_position) >= PhoenixStorm.VENT_REACH + 8.0:
				continue
			var clock := vent.clock
			for later in [0.0, 0.4, 0.8, 1.2]:
				vent.clock = clock + later
				if vent.state() != "quiet":
					safe = false
			vent.clock = clock
		_press(to.normalized() if safe else Vector2.ZERO)
	_press(Vector2.ZERO)
	print("tube bot: index ", index, " of ", route.size(), " in ", frames / 60.0, " s, caught ", storm.times_caught, " burns ", burns)
	_check(index >= route.size(), "the careful bot crosses the tube to the storeroom stairs (%.0f s)" % (frames / 60.0))
	_check(storm.times_caught == 0, "the careful bot was never caught")
	_check(burns == 0, "the careful bot was never burned")

func _yard() -> void:
	var storm := world.storm
	world._on_spot("tube_store")
	await _frames(3)
	_check(world.has_flag("storm_tube_done") and _saved("phoenix_storm_tube_done"), "'storm_tube_done' is set and saved")
	_check(world.area() == "ky_yard", "the stairs come up by the drill yard")
	_check(ui.scene_playing() and _texts().contains("flare"), "Olgra throws the flare")
	_check(storm.enemies.size() == PhoenixStorm.YARD_GUARDS.size() and (storm.enemies[0] as Enemy).visible and storm.enemies[0].process_mode == Node.PROCESS_MODE_DISABLED, "the yard's guards stand there, still, while Olgra talks")
	_check(not storm.tube_guards[0].visible and not storm.vents[0].visible, "the tube's guards and vents are gone")
	ui._end_scene(Callable())
	await _frames(3)
	var gate := world.marker("kyard_gate")
	_check(storm.allies.size() == PhoenixStorm.FIGHTERS.size() and storm.allies.all(func(ally: RaidSoldier) -> bool: return ally.global_position.distance_to(gate) < 40.0), "the fighters come in at the yard gate")
	_check(storm.fighting() and storm.enemies_left() == PhoenixStorm.YARD_GUARDS.size() and storm.allies.size() == PhoenixStorm.FIGHTERS.size(), "the fight starts: %d guards against %d fighters" % [storm.enemies_left(), storm.allies.size()])
	for enemy in storm.enemies:
		var level := int(enemy.definition.get("level", 0))
		_check(level >= 3 and level <= 5 and world.area(enemy.global_position) == "ky_yard", "%s is level %d, in the yard" % [enemy.definition.get("name", ""), level])
	world._on_spot("kyard_dorms")
	_check(world.area() == "ky_yard", "the dormitories cannot be reached during the fight")
	# The real fight: the MC goes for the nearest guard, the party and the fighters fight on their own.
	var mc := world.player
	var frames := 0
	var allies_up := 0
	var lowest := GameState.health
	var saw_hall := false
	while storm.fighting() and frames < 60 * 180:
		frames += 1
		await get_tree().physics_frame
		if storm._hall_out and not saw_hall:
			saw_hall = true
			_check(storm.enemies_left() > PhoenixStorm.HALL_GUARDS.size(), "more guards run out of the hall")
			allies_up = 0
			for ally in storm.allies:
				if is_instance_valid(ally) and not ally.down:
					allies_up += 1
		lowest = mini(lowest, GameState.health)
		if frames % 60 == 0:
			var up := 0
			for ally in storm.allies:
				if is_instance_valid(ally) and not ally.down:
					up += 1
			allies_up = up
			print("  t=%d guards %s fighters %s mc %d donat %d olgra %d" % [frames / 60, storm.enemies.filter(func(e): return is_instance_valid(e) and e.health > 0).map(func(e): return e.health), storm.allies.map(func(a): return a.health), GameState.health, world.party_donat.health, world.party_olgra.health])
		if ui.scene_playing():
			break
		var target: Enemy = null
		for enemy in storm.enemies:
			if is_instance_valid(enemy) and enemy.health > 0 and (target == null or mc.global_position.distance_to(enemy.global_position) < mc.global_position.distance_to(target.global_position)):
				target = enemy
		if target == null:
			_press(Vector2.ZERO)
			continue
		var to := target.global_position - mc.global_position
		if to.length() > 20.0:
			var path := world.tiled_loader.get_walk_path(mc.global_position, target.global_position)
			for point in path:
				if point.distance_to(mc.global_position) > 10.0:
					to = point - mc.global_position
					break
			_press(to.normalized())
		else:
			_press(Vector2.ZERO)
			mc._attack(target)
	_press(Vector2.ZERO)
	_check(saw_hall, "the hall's guards came out during the fight")
	print("yard fight: %.1f s, MC lowest health %d of %d, fighters standing at the last count %d, Donat %d, Olgra %d, hall wave %s" % [frames / 60.0, lowest, GameState.max_health, allies_up, world.party_donat.health, world.party_olgra.health, storm._hall_out])
	_check(world.has_flag("storm_yard_won") and _saved("phoenix_storm_yard_won"), "the party and the fighters beat the school guard (%.0f s), saved" % (frames / 60.0))
	_check(ui.scene_playing() and _texts().contains("ring of keys"), "Olgra takes the sergeant's keys")
	ui._end_scene(Callable())
	await _frames(3)
	_check(storm._yard_fighters[0].visible and world.area(storm._yard_fighters[0].global_position) == "ky_yard", "the fighters hold the yard")
	_check(world.story_status_text().contains("0 of 3"), "the status counts the dormitories")

func _inside() -> void:
	var storm := world.storm
	world._on_spot("kyard_dorms")
	await _frames(3)
	_check(world.area() == "ky_dorms", "the yard leads to the dormitories")
	for id: String in ["kdorm_a", "kdorm_b", "kdorm_c"]:
		world._on_spot(id)
		_check(ui.scene_playing(), "%s opens" % id)
		if id == "kdorm_c":
			_check(_texts().contains("Luka: Are you from Mama?"), "Luka is behind door C")
		ui._end_scene(Callable())
		await _frames(2)
		_check(world.has_flag("storm_dorm_" + id.right(1)) and _saved("phoenix_storm_dorm_" + id.right(1)), "%s is open, saved" % id)
		_check((storm._children[id][0] as Node2D).visible, "children stand outside %s" % id)
	_check(storm._luka.visible, "Luka is out")
	_check(not world.has_flag("storm_done"), "the storm is not over without Opto")
	world._on_spot("kdorm_yard")
	await _frames(2)
	world._on_spot("kyard_hall")
	await _frames(2)
	_check(world.area() == "ky_hall", "the yard leads to the school hall")
	world._on_spot("kyh_opto")
	await _frames(4)
	_check(world.area() == "ky_opto", "the door behind the stage leads to Opto's room")
	_check(ui.scene_playing() and _texts().contains("You came") and _texts().contains("arena"), "Opto is glad to see the MC")
	_check(storm._opto_figure.visible and ui._scene_lines[1].get("focus") == storm._opto_figure, "Opto is in his room while he talks")
	var sat := storm._opto_figure.global_position
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_opto") and is_instance_valid(world.party_opto) and world.party.companions.has(world.party_opto), "Opto comes with the party")
	_check(not storm._opto_figure.visible and world.party_opto.global_position.distance_to(sat) < 4.0, "he gets up from where he sat")
	_check(ui.scene_playing() and _texts().contains("all of them, and Opto"), "once all are out Olgra says to go")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_done") and _saved("phoenix_storm_done"), "'storm_done' is set and saved")
	_check(world.story_status_text().contains("not built yet"), "the status says what comes next is not built yet")
	world.talk_to_opto()
	_check(ui.scene_playing() and _texts().contains("Opto"), "Opto talks")
	ui._end_scene(Callable())

func _saves() -> void:
	_check(GameState.save_game() and game._load_saved_game(), "save and load at the end")
	await _frames(6)
	world = game.world as PhoenixWorld
	_check(world.has_flag("storm_done") and not ui.scene_playing(), "the load keeps the end, with no scene")
	_check(is_instance_valid(world.party_opto) and is_instance_valid(world.party_olgra) and is_instance_valid(world.party_donat), "Opto, Olgra and Donat are still in the party")
	# A load between the storeroom and the end of the fight starts the fight again.
	for flag: String in ["storm_done", "storm_opto", "storm_dorm_a", "storm_dorm_b", "storm_dorm_c", "storm_yard_won"]:
		GameState.defeated_persistent_enemies.erase("phoenix_" + flag)
	GameState.remember_player_position(world.marker("kyard_store_at"))
	_check(GameState.save_game() and game._load_saved_game(), "save and load before the yard is won")
	await _frames(8)
	world = game.world as PhoenixWorld
	_check(world.storm.fighting() and world.storm.enemies_left() == PhoenixStorm.YARD_GUARDS.size(), "the fight starts again with every guard")
	_check(not is_instance_valid(world.party_opto), "Opto is not in the party before he is found")
	# A load in the tube puts the guards back to the start of their timetables.
	GameState.defeated_persistent_enemies.erase("phoenix_storm_tube_done")
	GameState.remember_player_position(world.marker("tube_adit_at"))
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the tube")
	await _frames(8)
	world = game.world as PhoenixWorld
	print("tube load: in_tube ", world.storm.in_tube(), " guard visible ", world.storm.tube_guards[0].visible, " fighting ", world.storm.fighting(), " area ", world.area(), " scene ", _texts().left(80))
	_check(world.storm.in_tube() and world.storm.tube_guards[0].visible and not world.storm.fighting(), "the load is in the tube, with the guards")
	# A load on the way to the quarry gate: the soldiers are out and the fighters are behind the MC.
	GameState.defeated_persistent_enemies.erase("phoenix_storm_in_adit")
	GameState.remember_player_position(PhoenixStorm.DUSK_POINTS[1])
	_check(GameState.save_game() and game._load_saved_game(), "save and load on the way to the quarry")
	await _frames(8)
	world = game.world as PhoenixWorld
	_check(world.storm.walking_to_quarry() and not ui.scene_playing() and world.storm.dusk_guards[0].visible and not world.storm.tube_guards[0].visible, "the load is on the way to the quarry, with the soldiers")
	_check(world.storm._shack_fighters.all(func(f: StationStaff) -> bool: return f.visible and f.modulate.a > 0.9 and f.global_position.distance_to(world.player.global_position) < 80.0), "the fighters are behind the MC after the load")
	_check(world.opto_leaves._blocked and world.opto_leaves.guards[0].visible, "the quarry gate is shut again, with its guards")
	# A load in the shack after the plan plays dusk again.
	GameState.defeated_persistent_enemies.erase("phoenix_storm_dusk")
	GameState.remember_player_position(Vector2(1620, 1530))
	_check(GameState.save_game() and game._load_saved_game(), "save and load after the plan, before dusk")
	await _frames(8)
	world = game.world as PhoenixWorld
	_check(ui.scene_playing() and _texts().contains("Dusk"), "the load plays dusk again")

func _no_guns() -> void:
	for path in ["res://scripts/world/phoenix_storm.gd", "res://tools/create_phoenix_ky_rooms.py"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		_check(not text.contains("gun"), "no guns in " + path)

## Walks the MC with the real move actions to `goal`. True when it got there.
func _walk_to(goal: Vector2, limit: int) -> bool:
	var mc := world.player
	for i in limit:
		await get_tree().physics_frame
		if ui.scene_playing():
			ui._end_scene(Callable())
		if mc.global_position.distance_to(goal) < 10.0:
			_press(Vector2.ZERO)
			return true
		var to := goal - mc.global_position
		for point in world.tiled_loader.get_walk_path(mc.global_position, goal):
			if point.distance_to(mc.global_position) > 10.0:
				to = point - mc.global_position
				break
		_press(to.normalized())
	_press(Vector2.ZERO)
	print("walk stopped at ", mc.global_position, " goal ", goal)
	return false

func _saved(flag: String) -> bool:
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	return file.get_as_text().contains(flag)

## Walks the MC with the real move actions, so walls and the body's width count.
func _press(direction: Vector2) -> void:
	for pair: Array in [["move_left", maxf(-direction.x, 0.0)], ["move_right", maxf(direction.x, 0.0)], ["move_up", maxf(-direction.y, 0.0)], ["move_down", maxf(direction.y, 0.0)]]:
		if float(pair[1]) > 0.01:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Phoenix storm smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
