extends Node

## The storm on the KinderYouth school inside the volcano (PhoenixStorm): the
## plan in the shack, the walk to the quarry gate at dusk (the soldiers, the
## following fighters, a careful bot that walks it), the diversion at the gate,
## the adit, the lava tube (cones, vents, being
## caught, a careful bot that walks it), the real fight in the drill yard, the
## crater floors (PhoenixCrater; the hackers are beaten outright here, and
## fought for real in phoenix_crater_smoke), Opto's part, the dormitories, the
## end, and saves and loads at each step.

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
	# STORM_FROM=teachers starts at the teachers' floor, from the flags of Olgra's
	# floor clear, so that part can be run while the floors before it change.
	var from_teachers := OS.get_environment("STORM_FROM") == "teachers"
	if from_teachers:
		for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won", "storm_split", "storm_floor_dorms", KyDormsNight.OLGRA_DONE]:
			GameState.defeated_persistent_enemies.append("phoenix_" + flag)
		GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the test starts on Phoenix")
	if world == null:
		_finish()
		return
	if from_teachers:
		await _from_teachers()
		_finish()
		return
	await _plan()
	await _dusk_walk()
	await _gate()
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
	# Opto's Skamp-flight training (Small Ring, Golden Armor) and Gregorio's
	# training session (+20% to his attacks) both come before the storm.
	for flag: String in [OptoFighter.TRAINED_FLAG, GameState.PHOENIX_TRAINING_REWARD_FLAG]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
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
	# North of the Great Bridge the shortest path squeezes between a lamp and a wall, closer
	# than the player's body fits; a person goes round the lamp's east side, and so does the bot.
	var route := [Vector2(904, 790), PhoenixOptoLeaves.GATE_STOP]
	var goal: Vector2 = route[0]
	var farthest := 0.0
	# A person who walks into a corner steps aside; the bot does the same when it has
	# not moved for a third of a second while pressing on.
	var last_at := mc.global_position
	var still := 0
	var aside := Vector2.ZERO
	var aside_left := 0
	frames = 0
	while frames < 60 * 240 and not storm._cutscene:
		frames += 1
		await get_tree().physics_frame
		if ui.scene_playing():
			_press(Vector2.ZERO)
			if _texts().contains("This is where we part"):
				break
			print("dusk bot caught at ", mc.global_position)
			ui._end_scene(Callable())
			continue
		if frames % 30 == 0:
			for fighter in storm._shack_fighters:
				farthest = maxf(farthest, fighter.global_position.distance_to(mc.global_position))
		if goal != route[-1] and mc.global_position.distance_to(goal) < 16.0:
			goal = route[1]
		var to := goal - mc.global_position
		for point in world.tiled_loader.get_walk_path(mc.global_position, goal):
			if point.distance_to(mc.global_position) > 10.0:
				to = point - mc.global_position
				break
		var ahead := mc.global_position + to.normalized() * 12.0
		var safe := true
		for seer in storm.dusk_guards:
			var facing := seer.facing
			for later in [0.0, 0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1]:
				seer.facing = seer.facing_at(seer._clock + later)
				if world.escape.guard_sees(seer, ahead + PhoenixEscape.EYE) or world.escape.guard_sees(seer, mc.global_position + PhoenixEscape.EYE):
					safe = false
			seer.facing = facing
		if not safe:
			_press(Vector2.ZERO)
			still = 0
			continue
		if aside_left > 0:
			aside_left -= 1
			_press(aside)
			continue
		still = still + 1 if mc.global_position.distance_to(last_at) < 0.3 else 0
		last_at = mc.global_position
		if still >= 20:
			still = 0
			aside = to.normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
			aside_left = 12
		_press(to.normalized())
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
	storm.times_caught = 0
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

func _inside() -> void:
	var storm := world.storm
	var crater := storm.crater
	var party := world.party
	_check(world.story_status_text().contains("west stairs"), "the status sends the party up the west stairs")
	world._on_spot("kyard_dorms")
	await _frames(3)
	_check(world.area() == "ky_dm_near_stairs" and not ui.scene_playing(), "the yard's west stairs lead to the dormitory floor's near stairwell")
	var dorms := crater.dorms
	await _cooler_route(dorms)
	await _split(dorms)
	await _hall_fight(dorms)
	_check(ui.scene_playing() and _texts().contains("Now the matron"), "Olgra says the matron next")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("kdorm_a")
	_check(ui.scene_playing() and _texts().contains("The matron first") and not world.has_flag("storm_dorm_a"), "the dormitories stay locked until Olgra has been to the matron")
	ui._end_scene(Callable())
	await _frames(2)
	await _matron_keys(dorms)
	world._on_spot("kdmh_cooler")
	await _frames(2)
	_check(world.area() == "ky_dorms" and ui.scene_playing() and _texts().contains("barred again"), "the cooler's door stays barred behind them")
	ui._end_scene(Callable())
	await _frames(2)
	# The barricade, pulled away from the hall side.
	world._on_spot("kdmh_near_stairs")
	await _frames(2)
	_check(world.area() == "ky_dorms" and ui.scene_playing() and _texts().contains("bunk") and world.has_flag("storm_dorms_barricade") and _saved("phoenix_storm_dorms_barricade"), "from the hall Olgra pulls the bunks off the stairs door, saved")
	ui._end_scene(Callable())
	await _frames(2)
	_check(dorms._barricades.all(func(pile: Node2D) -> bool: return not pile.visible), "the bunks are gone from the doorway")
	world._on_spot("kdmh_near_stairs")
	await _frames(3)
	_check(world.area() == "ky_dm_near_stairs", "back into the near stairwell")
	world._on_spot("kdorm_up_w")
	await _frames(3)
	_check(world.area() == "ky_dm_near_stairs" and ui.scene_playing() and _texts().contains("This floor first"), "Olgra does not go up the stairs: this floor first")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("kdmr_near_stairs")
	await _frames(3)
	await _olgra_dorms(dorms)
	_check(world.area() == "ky_cl_near_stairs" and world.controlled_actor() == world.player and not ui.scene_playing(), "the player is the MC again, at the top of the near stairs")
	world._on_spot("kclr_near_stairs")
	await _frames(3)
	_check(world.area() == "ky_classes", "its door leads into the teachers' hall")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("Ie") and _texts().contains("Kapa") and _texts().contains("Leave those to me"), "Ie, Kapa and the squad at the far stairs door; Donat says to leave them to him")
	ui._end_scene(Callable())
	await _frames(3)
	await _teachers_floor()
	_check(ui.scene_playing() and _texts().contains("a ball"), "a crash on the far side: Opto breaks out")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_opto_out") and _saved("phoenix_storm_opto_out"), "'storm_opto_out' is set and saved")
	await _opto_part()
	# After Štipki no fight: the MC and Donat go down to Opto, Olgra and the children.
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	_check(not crater.fighting() and KyHackers.standing(get_tree()).is_empty(), "after Štipki, no Valach and Sukman")
	_check(world.controlled_actor() == world.player and crater.solo == "mc", "the player is the MC again, with Donat")
	_check(world.story_status_text().contains("Opto waits"), "the status sends the MC to Opto")
	world._on_spot("kcl_down_w")
	await _frames(3)
	_check(world.area() == "ky_dm_near_stairs", "down the near stairs to the dormitory floor's near stairwell")
	world._on_spot("kdmr_near_stairs")
	await _frames(3)
	_check(world.area() == "ky_dorms", "and out into the dormitory hall")
	_check(storm._opto_figure.visible and world.area(storm._opto_figure.global_position) == "ky_dorms", "Opto waits on the dormitory bridge")
	var sat := storm._opto_figure.global_position
	world.move_player(world._walkable(sat + Vector2(-40, 0)))
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("You came") and _texts().contains("Luka") and _texts().contains("mine to get out"), "the reunion: the MC and Donat come down, Opto comes off the bridge to the children and Olgra")
	_check(KyHackers.standing(get_tree()).is_empty() and not crater.fighting(), "the reunion has no fight")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_opto") and is_instance_valid(world.party_opto) and party.companions.has(world.party_opto), "Opto comes with the party")
	_check(not storm._opto_figure.visible and world.party_opto.global_position.distance_to(sat) < 16.0, "he joins from where he stood")
	_check(crater.solo == "" and party.playable(world.party_olgra) and party.playable(world.party_donat) and world.party_olgra.order == "follow", "everyone is playable and following again")
	_check(ui.scene_playing() and _texts().contains("all of them, and Opto"), "with all of them out Olgra says to go")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_done") and _saved("phoenix_storm_done"), "'storm_done' is set and saved")
	_check(world.story_status_text().contains("Oath Stair"), "the status points up the Oath Stair to the summit")
	world.talk_to_opto()
	_check(ui.scene_playing() and _texts().contains("Opto"), "Opto talks")
	ui._end_scene(Callable())

## The barricaded stairwell door, the linen store, Tibi in the cooler and his wire.
func _cooler_route(dorms: KyDormsNight) -> void:
	world._on_spot("kdmr_near_stairs")
	await _frames(2)
	_check(world.area() == "ky_dm_near_stairs" and ui.scene_playing() and _texts().contains("piled the bunks") and _texts().contains("another way"), "the stairwell's door to the hall is barricaded: Donat tries it, Olgra says to find another way")
	_check(dorms._barricades.all(func(pile: Node2D) -> bool: return pile.visible), "the bunks show in the doorway and against the door in the hall")
	_check(KyHackers.standing(get_tree()).is_empty(), "no fight starts in the stairwell")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("kdm_near_stairs_linen")
	await _frames(3)
	_check(world.area() == "ky_dm_linen", "up the steps into the linen store")
	world._on_spot("kdm_linen_cooler")
	await _frames(4)
	_check(world.area() == "ky_dm_cooler" and world.has_flag("kbolt_dorms_2_open"), "the linen store's door into the cooler opens from the linen side")
	_check(ui.scene_playing() and _texts().contains("Tibi") and _texts().contains("wire") and _texts().contains("every dormitory door"), "Tibi is locked in the cooler; scared, then he tells them about the bar and the door guards")
	_check(world.has_flag("storm_cooler_boy") and dorms.tibi.visible and world.area(dorms.tibi.global_position) == "ky_dm_cooler", "'storm_cooler_boy' is set, Tibi stands in the cooler")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("kdmr_cooler")
	await _frames(3)
	_check(world.area() == "ky_dorms" and world.has_flag("storm_cooler_out") and _saved("phoenix_storm_cooler_out"), "the wire lifts the bar, the party comes out into the hall, saved")
	_check(ui.scene_playing() and _texts().contains("torch") and _texts().contains("lantern"), "the hall is dark, with torches, and a guard with a lantern at each dormitory door")
	_check(dorms._dark.visible and dorms._dark.z_index < 40 and dorms._lights.size() == KyDormsNight.LIGHTS.size() + 1 and dorms._lights.all(func(n: Node2D) -> bool: return n.visible),
		"the dark lies under the hackers' warning lines, with the torches, the stairs lamps and the crater's glow lit (%d)" % dorms._lights.size())
	var kinds: Array = []
	for i: int in dorms.guards:
		var guard: Enemy = dorms.guards[i]
		if guard.visible and guard.process_mode == Node.PROCESS_MODE_DISABLED and world.area(guard.global_position) == "ky_dorms" \
				and guard.global_position.distance_to(world.marker(String(KyDormsNight.GUARDS[i]["door"]))) < 40.0:
			kinds.append(guard.enemy_id)
	var wanted := KyDormsNight.GUARDS.map(func(g: Dictionary) -> String: return String(g["kind"]))
	_check(kinds == wanted and kinds.slice(0, 3) == ["breecian_swordsman", "ky_guard", "breecian_archer"], "a sword, a spear and a bow stand at dormitories A, B and C, with the rest of the hall guards (%s)" % [kinds])
	var lanterns := world.get_children().filter(func(n: Node) -> bool: return n is KyDormsNight.Lantern)
	_check(lanterns.size() == KyDormsNight.GUARDS.size(), "each carries a lantern's light (%d)" % lanterns.size())
	ui._end_scene(Callable())
	await _frames(3)

## Coming out of the cooler: Hutsul and Csikós, and the three door guards with them.
func _hall_fight(dorms: KyDormsNight) -> void:
	var crater := world.storm.crater
	_check(ui.scene_playing() and _texts().contains("out of the cooler") and _texts().contains("Hutsul") and _texts().contains("Csikós"), "the guards shout and the pair turn round as soon as the party is in the hall")
	var waiting := KyHackers.standing(get_tree())
	_check(waiting.size() == 2 and waiting.all(func(foe: Enemy) -> bool: return foe.visible and foe.process_mode == Node.PROCESS_MODE_DISABLED), "the two stand still while the scene plays")
	_check(dorms.guards_left() == KyDormsNight.GUARDS.size() and dorms.guards.values().all(func(e: Enemy) -> bool: return e.process_mode == Node.PROCESS_MODE_DISABLED), "the door guards wait for the scene too (%d)" % dorms.guards_left())
	_check(world.story_status_text().contains("dormitory doors"), "the status tells of the door guards")
	ui._end_scene(Callable())
	await _frames(3)
	_check(crater.fighting() and crater.fight_floor == "ky_dorms", "the fight on the dormitory floor starts")
	_check(dorms.alerted.all(func(e: Enemy) -> bool: return e.process_mode != Node.PROCESS_MODE_DISABLED and e.relentless), "the door guards come at the party once the scene ends")
	world._on_spot("kdmh_near_stairs")
	await _frames(2)
	_check(world.area() == "ky_dorms", "the hall's doors are shut during the fight")
	world._on_spot("kdmh_matron")
	await _frames(2)
	_check(world.area() == "ky_dorms" and not world.has_flag("storm_matron_keys") and not world.has_flag("storm_matron_screamed"), "no knocking on the matron's door mid-fight")
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	await _beat_hackers()
	_check(not world.has_flag("storm_floor_dorms") and crater.fighting(), "with the pair down the fight goes on while the door guards stand")
	for enemy in dorms.alerted.duplicate():
		if is_instance_valid(enemy) and enemy.health > 0:
			enemy.take_damage(99999, enemy.global_position)
	await _frames(4)
	_check(world.has_flag("storm_floor_dorms") and _saved("phoenix_storm_floor_dorms"), "'storm_floor_dorms' is set and saved")
	var last := KyDormsNight.GUARDS.size() - 1
	_check(range(KyDormsNight.GUARDS.size()).all(func(i: int) -> bool: return world.has_flag("storm_dorms_guard_%d_down" % i)) and _saved("phoenix_storm_dorms_guard_%d_down" % last), "each door guard is down, saved")

## At the cooler's door the squad splits: the player is Olgra, alone on the
## dormitory floor; the MC and Donat wait at the top of the near stairs.
func _split(dorms: KyDormsNight) -> void:
	var crater := world.storm.crater
	var party := world.party
	_check(ui.scene_playing() and _texts().contains("I'll take this floor, the children are mine to get out"), "at the cooler's door Olgra takes the floor alone")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("storm_split") and _saved("phoenix_storm_split"), "'storm_split' is set and saved")
	var olgra := world.party_olgra
	_check(world.controlled_actor() == olgra and crater.solo == "olgra" and world.area() == "ky_dorms", "the player is Olgra, in the hall")
	_check(olgra.max_health == OlgraFighter.FULL_HEALTH / 2 and olgra.health == olgra.max_health, "with the player in her body she has half her health, all of it (%d of %d)" % [olgra.health, olgra.max_health])
	_check(world.area(world.player.global_position) == "ky_cl_near_stairs" and world.area(world.party_donat.global_position) == "ky_cl_near_stairs", "the MC and Donat wait at the top of the near stairs")
	party.select(0)
	party.select(party.companions.find(world.party_donat) + 1)
	_check(world.controlled_actor() == olgra and world.party_donat.order == "hold", "the MC and Donat cannot be taken over, and hold")
	_check(dorms.olgra_part() and world.story_status_text().contains("You are Olgra"), "the status says the player is Olgra")

## Olgra opens A, B and C; the children wait with her in the hall, and the
## player is the MC again at the top of the near stairs.
func _olgra_dorms(dorms: KyDormsNight) -> void:
	var storm := world.storm
	_check(world.area() == "ky_dorms" and world.story_status_text().contains("0 of 3"), "the status counts the dormitories")
	for id: String in ["kdorm_a", "kdorm_b", "kdorm_c"]:
		world._on_spot(id)
		if id == "kdorm_c":
			await _bojko_duel(dorms)
		_check(ui.scene_playing(), "%s opens" % id)
		if id == "kdorm_c":
			_check(_texts().contains("Luka: Are you from Mama?"), "Luka is behind door C")
		_check(_texts().contains("matron's ring") and not _texts().contains("Donat"), "%s opens with the matron's keys, Olgra alone" % id)
		ui._end_scene(Callable())
		await _frames(2)
		_check(world.has_flag("storm_dorm_" + id.right(1)) and _saved("phoenix_storm_dorm_" + id.right(1)), "%s is open, saved" % id)
		_check((storm._children[id][0] as Node2D).visible and world.area((storm._children[id][0] as Node2D).global_position) == "ky_dorms", "children stand outside %s" % id)
		if id == "kdorm_a":
			# An open dormitory's door leads into it, and its own door back out.
			world._on_spot(id)
			await _frames(2)
			_check(world.area() == "ky_dm_dorm_a" and not ui.scene_playing(), "the open door leads into dormitory A")
			world._on_spot("kdmr_dorm_a")
			await _frames(2)
			_check(world.area() == "ky_dorms", "and its door back out to the hall")
	_check(storm._luka.visible, "Luka is out")
	_check(ui.scene_playing() and _texts().contains("We wait here, together"), "with all three open the children wait with Olgra")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag(KyDormsNight.OLGRA_DONE) and _saved("phoenix_" + KyDormsNight.OLGRA_DONE), "'%s' is set and saved" % KyDormsNight.OLGRA_DONE)
	var olgra := world.party_olgra
	_check(world.area(olgra.global_position) == "ky_dorms" and olgra.order == "hold" and not world.party.playable(olgra), "Olgra holds in the hall with the children; she cannot be taken over")
	_check(world.party_donat.order == "follow" and not world.party.playable(world.party_donat), "Donat follows the MC")

## At C's lock Bojko comes down the far stairs; the duel saves first, and
## driven down to half his health he escapes on the Hussar Wings. Ends with
## C's scene playing.
func _bojko_duel(dorms: KyDormsNight) -> void:
	_check(ui.scene_playing() and _texts().contains("I know that walk") and _texts().contains("Bojko") and not world.has_flag("storm_dorm_c"), "at C's lock Olgra hears Bojko on the far stairs")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag(KyDormsNight.BOJKO_MET) and _saved("phoenix_" + KyDormsNight.BOJKO_MET), "'%s' is set and saved before the duel" % KyDormsNight.BOJKO_MET)
	var him := dorms.bojko
	_check(dorms.dueling() and him.floor_health() == int(him.max_health * 0.5) and world.story_status_text().contains("Bojko"), "the duel is on; he stops at half his health")
	world._on_spot("kdmh_wash")
	await _frames(2)
	_check(world.area() == "ky_dorms" and ui.scene_playing() and _texts().contains("Bojko at my back"), "the hall's doors stay shut during the duel")
	ui._end_scene(Callable())
	await _frames(2)
	him.take_damage(99999, him.global_position)
	await _frames(3)
	_check(him.escaping() and not him.can_be_hit(), "at half his health he spreads the wings and is out of reach")
	for i in 600:
		await _frames(1)
		if ui.scene_playing():
			break
	_check(not dorms.dueling() and ui.scene_playing() and _texts().contains("top of the mountain"), "he glides across the crater to the far stairs and is gone")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag(KyDormsNight.BOJKO_FLED) and _saved("phoenix_" + KyDormsNight.BOJKO_FLED), "'%s' is set and saved" % KyDormsNight.BOJKO_FLED)

## Olgra knocks the guards' knock; she slips in quietly and the matron gives up the keys.
func _matron_keys(dorms: KyDormsNight) -> void:
	world._on_spot("kdmh_matron")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("two slow") and ui._scene_choices.size() == 2, "Olgra knocks the guards' knock; the matron opens a crack")
	ui._end_scene(ui._scene_choices[0]["action"])
	await _frames(2)
	_check(world.area() == "ky_dm_matron" and world.has_flag("storm_matron_keys") and _saved("phoenix_storm_matron_keys") and not world.has_flag("storm_matron_screamed"), "in quietly: the matron hands over the keys, saved")
	_check(ui.scene_playing() and _texts().contains("Two hundred and six"), "she knows Olgra")
	ui._end_scene(Callable())
	await _frames(2)
	_check(dorms.alerted.is_empty() or dorms.guards_left() == 0, "nobody is called")
	world._on_spot("kdmr_matron")
	await _frames(2)
	_check(world.area() == "ky_dorms", "her door, now unbolted, leads back to the hall")

## Opto's part: down the far side as him, Štipki on the bridge, and back to the MC.
func _opto_part() -> void:
	var party := world.party
	var crater := world.storm.crater
	var opto := world.party_opto
	_check(is_instance_valid(opto) and world.controlled_actor() == opto, "the player is Opto")
	_check(world.area() == "ky_opto", "he starts in his room")
	_check(opto.health == opto.max_health and opto.max_health == OptoFighter.full_health(), "with his whole health")
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	_check(not party.select(0) and not party.select(party.companions.find(world.party_donat) + 1), "the MC and Donat cannot be taken over")
	_check(world.area(world.player.global_position) == "ky_classes", "the MC waits on the teachers' floor")
	var mc_at := world.player.global_position
	world._on_spot("opto_room_door")
	await _frames(2)
	_check(world.area() == "ky_hall" and world.player.global_position.distance_to(mc_at) < 4.0, "only Opto goes through the door")
	_check(ui.scene_playing() and _texts().contains("Back in your room") and _texts().contains("whole floor comes running"), "on the gallery the far stairs door's guards shout at Opto, and he sees they are too many")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("kghh_near_stairs")
	await _frames(2)
	_check(world.area() == "ky_hall" and ui.scene_playing() and _texts().contains("far side"), "Opto keeps off the near stairs")
	ui._end_scene(Callable())
	await _frames(2)
	await _great_hall_night(opto)
	world._on_spot("kyh_down_e")
	await _frames(2)
	_check(world.area() == "ky_cl_far_stairs", "down the far stairs to the teachers' floor")
	world._on_spot("kclr_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_classes", "and through their door into the hall")
	opto.place(world._walkable(crater._room_world("ky_classes", PhoenixCrater.bridge_far_end() + Vector2(10, 0))))
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("Štipki"), "Štipki waits on the bridge")
	ui._end_scene(Callable())
	await _frames(3)
	var stipki := crater.stipki
	_check(is_instance_valid(stipki) and stipki.enemy_id == "storm_stipki" and stipki.focus_target == opto, "Štipki fights Opto")
	world._on_spot("kcl_down_e")
	await _frames(2)
	_check(world.area() == "ky_classes", "Opto cannot slip down while Štipki stands")
	while is_instance_valid(stipki) and stipki.health > stipki.floor_health():
		stipki.take_damage(400, stipki.global_position)
		await _frames(1)
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("goat"), "Štipki leaps away like a goat")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("storm_stipki") and _saved("phoenix_storm_stipki"), "'storm_stipki' is set and saved")
	_check(world.controlled_actor() == world.player and party.player_playable and party.playable(world.party_donat), "back in the MC's body")
	_check(not is_instance_valid(world.party_opto) or world.party_opto.is_queued_for_deletion(), "Opto has gone on down")

## Opto's night walk on the great hall floor (KyGreatHallNight): the guarded far
## stairs door, Cucha in the seniors' corridor, the dining hall's fight and its
## cook, the bar on the dining hall's door, the door guards coming at Opto when
## he comes near, and the reset when his part starts again. Ends with Opto in the
## far stairs room.
func _great_hall_night(opto: OptoFighter) -> void:
	var crater := world.storm.crater
	var night := crater.night
	world._on_spot("kghh_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_hall" and ui.scene_playing() and _texts().contains("raise every floor"), "two guards hold the far stairs door, and Opto will not take them on there")
	ui._end_scene(Callable())
	await _frames(2)
	_check(KyGreatHallNight._standing(night.door_guards).size() == 2 and not night.bell_rung, "the door's guards stay at the door while Opto keeps his distance")
	world._on_spot("kghh_seniors")
	await _frames(2)
	_check(world.area() == "ky_gh_seniors", "into the seniors' corridor")
	await _frames(30)
	_check(not night.cucha_awake() and not ui.scene_playing(), "walking quietly, Opto leaves Cucha asleep")
	opto.ring_cooldown = 0.0
	opto.ring_attack()
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("yawning") and night.cucha_awake(), "Opto's ring in the corridor wakes Cucha")
	ui._end_scene(Callable())
	await _frames(2)
	var cucha := night.cucha
	_check(cucha.is_physics_processing() and cucha.focus_target == opto and world.area(cucha.global_position) == "ky_gh_seniors", "Cucha comes out of his door and fights Opto")
	cucha.take_damage(99999, cucha.global_position)
	await _frames(3)
	_check(world.has_flag(KyGreatHallNight.CUCHA_FLAG) and not night.cucha_awake(), "Cucha is beaten, and stays beaten")
	world._on_spot("kghr_seniors")
	await _frames(2)
	_check(world.area() == "ky_hall", "back out into the hall")
	# The dining hall: the guards get up as he comes in, and what he says to the cook counts.
	var sitting := KyGreatHallNight._standing(night.dining_fighters)
	_check(sitting.size() == KyGreatHallNight.DINING_GUARDS.size() and sitting.all(func(g: Enemy) -> bool: return not g.is_physics_processing() and world.area(g.global_position) == "ky_gh_dining") and night.cook.visible and world.area(night.cook.global_position) == "ky_gh_dining", "four soldiers over their soup and the night cook at her pot")
	world._on_spot("kghh_dining")
	await _frames(3)
	_check(world.area() == "ky_gh_dining" and ui.scene_playing() and _texts().contains("Sergeant") and ui._scene_choices.size() == 3, "as Opto comes in the guards get up, and he has three answers for the cook")
	ui._end_scene((ui._scene_choices[0] as Dictionary)["action"] if ui._scene_choices.size() == 3 else Callable())
	await _frames(2)
	var fighters := KyGreatHallNight._standing(night.dining_fighters)
	var scalded := fighters.filter(func(g: Enemy) -> bool: return g.health < g.max_health)
	_check(night.cook_choice == "pot" and scalded.size() == 1 and fighters.all(func(g: Enemy) -> bool: return g.is_physics_processing() and g.focus_target == opto), "asked kindly, the cook throws her pot of soup at one guard, and the guards come at Opto")
	world._on_spot("kghd_dining_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_gh_dining", "no lifting the bar with the guards on him")
	for guard: Enemy in fighters:
		guard.take_damage(99999, guard.global_position)
	await _frames(int(60 * KyGreatHallNight.KITCHEN_DELAY) + 4)
	_check(night.sergeant_out and KyGreatHallNight._standing(night.dining_fighters).size() == 1, "the sergeant comes out of the kitchen")
	for guard: Enemy in KyGreatHallNight._standing(night.dining_fighters):
		guard.take_damage(99999, guard.global_position)
	await _frames(3)
	_check(night.cook.is_in_group("interactable"), "with the guards down, the cook can be talked to")
	night.talk_cook()
	await _frames(1)
	_check(ui.scene_playing() and _texts().contains("I never saw you"), "and she lets him go")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("kghd_dining_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_gh_far_stairs" and world.has_flag("kbolt_great_hall_3_open"), "Opto lifts the bar and goes through into the far stairs room")
	# A fight at the door rings the bell; a new start puts everyone back.
	(night.door_guards[0] as Enemy).take_damage(1, opto.global_position)
	await _frames(2)
	_check(night.bell_rung and night.door_blocked(), "a blow at the door's guards rings the bell")
	await _frames(int(60 * KyGreatHallNight.BELL_DELAY) + 4)
	_check(KyGreatHallNight._standing(night.bell_guards).size() == KyGreatHallNight.BELL_GUARDS.size(), "and more guards come")
	crater._start_opto_part()
	await _frames(2)
	_check(world.area() == "ky_opto" and not night.bell_rung and KyGreatHallNight._standing(night.door_guards).size() == 2 and night.bell_guards.is_empty() and not night.dining_alarm and night.cook_choice == "" and KyGreatHallNight._standing(night.dining_fighters).size() == KyGreatHallNight.DINING_GUARDS.size() and not night.cucha_awake(), "his part starting again puts the guards back and leaves the beaten Cucha down")
	world._on_spot("opto_room_door")
	await _frames(3)
	_check(not ui.scene_playing(), "the door guards' shout is not played again")
	# Coming near the door guards brings them, and the bell.
	crater._move_opto(world._walkable(crater._room_world("ky_hall", KyGreatHallNight.DOOR_GUARDS[0]) + Vector2(-KyGreatHallNight.DOOR_REACH + 8.0, 0)))
	await _frames(2)
	_check(night.bell_rung and (night.door_guards[0] as Enemy).is_physics_processing(), "walking up to the door guards, they come at Opto and the bell rings")
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	crater._start_opto_part()
	await _frames(2)
	world._on_spot("opto_room_door")
	await _frames(2)
	world._on_spot("kghh_dining")
	await _frames(3)
	_check(ui.scene_playing() and ui._scene_choices.size() == 3, "the dining hall's guards are back at their soup and get up again")
	ui._end_scene((ui._scene_choices[1] as Dictionary)["action"] if ui._scene_choices.size() == 3 else Callable())
	await _frames(2)
	_check(night.cook_choice == "door" and night.cook.global_position.distance_to(world.marker("kghd_dining_kitchen_at")) < 24.0, "threatened, the cook runs and holds the kitchen door")
	for guard: Enemy in KyGreatHallNight._standing(night.dining_fighters):
		guard.take_damage(99999, guard.global_position)
	await _frames(int(60 * KyGreatHallNight.KITCHEN_DELAY) + 4)
	_check(not night.sergeant_out and KyGreatHallNight._standing(night.dining_fighters).is_empty(), "and the sergeant stays shut in the kitchen")
	world._on_spot("kghd_dining_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_gh_far_stairs", "the bar stays lifted")

## STORM_FROM=teachers: the MC and Donat on the near stairs of the teachers'
## floor, out into the hall, the floor, and Opto's crash.
func _from_teachers() -> void:
	for i in 8:
		if ui.scene_playing():
			ui._end_scene(Callable())
		await _frames(2)
	var stairs := world._walkable(world.marker("kclr_near_stairs_at") + Vector2(0, -16))
	world.move_player(stairs)
	world.party_donat.place(world._walkable(stairs + Vector2(-14, 6)))
	await _frames(3)
	_check(world.area() == "ky_cl_near_stairs" and world.storm.crater.teachers_night.running(), "from the teachers' floor: the MC on its near stairs, the floor's night on")
	world._on_spot("kclr_near_stairs")
	await _frames(3)
	_check(world.area() == "ky_classes", "its door leads into the teachers' hall")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("Ie") and _texts().contains("Kapa") and _texts().contains("Leave those to me"), "Ie, Kapa and the squad at the far stairs door; Donat says to leave them to him")
	ui._end_scene(Callable())
	await _frames(3)
	await _teachers_floor()
	_check(ui.scene_playing() and _texts().contains("a ball"), "a crash on the far side: Opto breaks out")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_opto_out") and _saved("phoenix_storm_opto_out"), "'storm_opto_out' is set and saved")

## The teachers' floor at night (KyTeachersNight), every step in order, the fights
## beaten outright: Donat alone at the far stairs, then the MC alone round
## through the rooms (the guide, the password, the librarian, Ječerma, the map
## room) to the far stairs door, where the two meet.
func _teachers_floor() -> void:
	var crater := world.storm.crater
	var floor := crater.teachers_night
	var party := world.party
	_check(world.has_flag("storm_cl_arrive") and _saved("phoenix_storm_cl_arrive"), "'storm_cl_arrive' is set and saved")
	_check(crater.fight_floor == "ky_classes" and world.controlled_actor() == world.party_donat and not party.player_playable, "the fight at the far stairs starts with the player in Donat's body, and only his")
	_check(world.area(world.player.global_position) == "ky_cl_near_stairs", "the MC waits on the near stairs")
	_check(KyTeachersNight._standing(floor.far_hackers).size() == 2 and KyTeachersNight._standing(floor.squad).size() == KyTeachersNight.SQUAD.size() and floor.squad.all(func(g: Node) -> bool: return g.process_mode != Node.PROCESS_MODE_DISABLED), "Ie, Kapa and the whole squad, all of them fighting")
	world._on_spot("kclh_records")
	await _frames(2)
	_check(world.area() == "ky_classes", "no door in the middle of the fight")
	for foe in KyTeachersNight._standing(floor.far_hackers):
		foe.take_damage(99999, foe.global_position)
	await _frames(4)
	_check(crater.fight_floor == "ky_classes" and not world.has_flag("storm_floor_classes"), "with Ie and Kapa down the fight goes on while the squad stands")
	for guard in KyTeachersNight._standing(floor.squad):
		guard.take_damage(99999, guard.global_position)
	await _frames(4)
	_check(world.has_flag("storm_floor_classes") and _saved("phoenix_storm_floor_classes"), "'storm_floor_classes' is set and saved when the squad is down too")
	_check(ui.scene_playing() and _texts().contains("Barred") and _texts().contains("hostage"), "the far stairs door is barred; the Junior Teacher begs to come along")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_cl_guide") and _saved("phoenix_storm_cl_guide") and floor.guide.visible, "'storm_cl_guide' is set and saved, and the Junior Teacher comes along")
	var donat_post := world._walkable(crater._room_world("ky_classes", KyTeachersNight.DONAT_WAITS))
	_check(world.controlled_actor() == world.player and not party.playable(world.party_donat) and world.party_donat.global_position.distance_to(donat_post) < 24.0, "back in the MC's body, alone; Donat keeps the far stairs door")
	world._on_spot("kclh_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_classes" and ui.scene_playing() and _texts().contains("Barred"), "the far stairs door does not open from the hall")
	ui._end_scene(Callable())
	world._on_spot("kclh_library")
	await _frames(3)
	_check(world.area() == "ky_cl_library" and world.party_donat.global_position.distance_to(donat_post) < 24.0, "the MC goes into the library alone")
	world._on_spot("kcld_library_class2")
	await _frames(2)
	_check(world.area() == "ky_cl_library" and ui.scene_playing() and _texts().contains("Locked"), "the library's back door to classroom 2 is locked")
	ui._end_scene(Callable())
	floor.talk_librarian()
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("night password") and not world.has_flag("storm_cl_library"), "without the password the librarian lets nobody through")
	ui._end_scene(Callable())
	world._on_spot("kclr_library")
	await _frames(3)
	world._on_spot("kclh_records")
	await _frames(3)
	world._on_spot("kcl_records")
	await _frames(2)
	_check(world.area() == "ky_cl_records" and ui.scene_playing() and _texts().contains("THE FLAME NEVER SLEEPS"), "the password is pinned inside a cabinet in the records room")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("storm_cl_password") and _saved("phoenix_storm_cl_password"), "'storm_cl_password' is set and saved")
	world._on_spot("kclr_records")
	await _frames(3)
	world._on_spot("kclh_library")
	await _frames(3)
	floor.talk_librarian()
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("The flame never sleeps"), "the MC gives the librarian the password")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("storm_cl_library") and _saved("phoenix_storm_cl_library"), "'storm_cl_library' is set and saved")
	_check(ui.scene_playing() and _texts().contains("Ječerma"), "the Junior Teacher turns on the MC: he is Ječerma")
	ui._end_scene(Callable())
	await _frames(3)
	_check(floor.jecerma_fight() and not floor.guide.visible and not KyHackers.standing(get_tree()).has(floor.jecerma), "the fight with Ječerma starts, outside the crater's own hacker count")
	world._on_spot("kclr_library")
	await _frames(2)
	_check(world.area() == "ky_cl_library", "no way out of the library while Ječerma stands")
	floor.jecerma.take_damage(99999, floor.jecerma.global_position)
	await _frames(4)
	_check(world.has_flag("storm_cl_jecerma") and _saved("phoenix_storm_cl_jecerma"), "'storm_cl_jecerma' is set and saved")
	if ui.scene_playing():
		ui._end_scene(Callable())
	world._on_spot("kcld_library_class2")
	await _frames(3)
	_check(world.area() == "ky_cl_class2", "through the back stacks into classroom 2")
	world._on_spot("kcld_class2_maps")
	await _frames(3)
	_check(world.area() == "ky_cl_maps" and floor.opanak != null and floor.opanak.in_wall and is_instance_valid(floor.shimmer), "on into the map room, where Opanak waits in the wall")
	world._on_spot("kcld_maps_far_stairs")
	await _frames(3)
	_check(world.area() == "ky_cl_far_stairs", "on into the far stairs room")
	world._on_spot("kcl_up_e")
	await _frames(2)
	_check(world.area() == "ky_cl_far_stairs", "not up the stairs while Donat waits at the door")
	if ui.scene_playing():
		ui._end_scene(Callable())
	world._on_spot("kclr_far_stairs")
	await _frames(3)
	_check(world.area() == "ky_classes" and ui.scene_playing() and _texts().contains("You took your time"), "out of the far stairs door to Donat")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag("storm_cl_met") and _saved("phoenix_storm_cl_met"), "'storm_cl_met' is set and saved")
	_check(world.controlled_actor() == world.player and crater.solo == "mc" and world.party_donat.order == "follow", "the MC with Donat following again (KyDormsNight.mc_with_donat)")

## Beats the hackers standing now outright (the crater test fights them for real).
func _beat_hackers() -> void:
	for foe in KyHackers.standing(get_tree()):
		foe.take_damage(99999, foe.global_position)
	await _frames(4)

func _saves() -> void:
	_check(GameState.save_game() and game._load_saved_game(), "save and load at the end")
	await _frames(6)
	world = game.world as PhoenixWorld
	_check(world.has_flag("storm_done") and not ui.scene_playing(), "the load keeps the end, with no scene")
	_check(is_instance_valid(world.party_opto) and is_instance_valid(world.party_olgra) and is_instance_valid(world.party_donat), "Opto, Olgra and Donat are still in the party")
	# A load in Olgra's part, before the hall fight is won: the player is Olgra
	# again at the cooler's door, and the whole fight starts again.
	for key: String in GameState.defeated_persistent_enemies.duplicate():
		var flag := key.trim_prefix("phoenix_")
		if flag in ["storm_done", "storm_opto", "storm_dorm_a", "storm_dorm_b", "storm_dorm_c", "storm_cl_valach", "storm_stipki", "storm_opto_out", "storm_floor_classes",
				"storm_floor_dorms", KyDormsNight.OLGRA_DONE, "storm_matron_keys", "storm_matron_screamed", "kbolt_dorms_1_open"] or flag.begins_with("storm_cl_") or flag.begins_with("storm_dorms_guard_") or flag.begins_with("storm_bojko_"):
			GameState.defeated_persistent_enemies.erase(key)
	GameState.remember_player_position(world.marker(KyDormsNight.MC_WAITS))
	_check(GameState.save_game() and game._load_saved_game(), "save and load in Olgra's part")
	await _frames(8)
	world = game.world as PhoenixWorld
	var dorms := world.storm.crater.dorms
	_check(world.controlled_actor() == world.party_olgra and world.storm.crater.solo == "olgra" and world.area() == "ky_dorms", "the load puts the player in Olgra, in the dormitory hall")
	_check(world.area(world.player.global_position) == "ky_cl_near_stairs" and world.area(world.party_donat.global_position) == "ky_cl_near_stairs", "the MC and Donat wait at the top of the near stairs after the load")
	_check(world.storm.crater.fighting() and dorms.guards_left() == KyDormsNight.GUARDS.size(), "the hall fight starts again with every door guard (%d)" % dorms.guards_left())
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	# A load between the storeroom and the end of the fight starts the fight again.
	for flag: String in ["storm_done", "storm_opto", "storm_dorm_a", "storm_dorm_b", "storm_dorm_c", "storm_cl_valach", "storm_stipki", "storm_opto_out", "storm_floor_classes", "storm_floor_dorms", "storm_yard_won",
			"storm_cooler_boy", "storm_cooler_out", "storm_split", "storm_dorms_barricade",
			"storm_cl_arrive", "storm_cl_guide", "storm_cl_password", "storm_cl_library", "storm_cl_jecerma", "storm_cl_met", "storm_cl_opanak", "storm_cl_instructor", "storm_cl_wire_records", "storm_cl_wire_store", "storm_dorms_guard_0_down", "storm_dorms_guard_1_down", "storm_dorms_guard_2_down", "storm_matron_keys"]:
		GameState.defeated_persistent_enemies.erase("phoenix_" + flag)
	for i in KyDormsNight.GUARDS.size():
		GameState.defeated_persistent_enemies.erase("phoenix_storm_dorms_guard_%d_down" % i)
	for flag: String in [KyDormsNight.BOJKO_MET, KyDormsNight.BOJKO_FLED, KyDormsNight.OLGRA_DONE]:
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
	for path in ["res://scripts/world/phoenix_storm.gd", "res://scripts/world/phoenix_crater.gd", "res://scripts/world/ky_dorms_night.gd", "res://scripts/world/ky_teachers_night.gd", "res://scripts/world/ky_great_hall_night.gd", "res://scripts/actors/ky_hackers.gd", "res://tools/create_phoenix_ky_rooms.py"]:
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
