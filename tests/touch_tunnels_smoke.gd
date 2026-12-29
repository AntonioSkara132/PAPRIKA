extends Node

## The grain tunnels under Touch (GrainTunnels), played with the movement and power keys by a
## simple player: once in the MC's body and once in Opto's, from the well to the quay. TUNNELS=mc
## or opto plays one of them, "rules" only the checks of the parts.

const Before := preload("res://tests/heemob_smoke.gd")

## The body is 6 px high and stands on its feet, so its middle is over a cell's middle here.
const FEET := Vector2(0, 3)

var game: Node
var world: TouchWorld
var ui: GameUI
var checks := 0
var failures := 0
var clock := 0
var held: Array[String] = []
var route := PackedVector2Array()
var route_goal := Vector2.ZERO
var route_age := 0
var route_at := 0
var closest_fire := INF
var most_fear := 0.0
var nudge := 0
var nudges := 0
var steered := 0
var steered_from := Vector2.ZERO
## The MC in the race stays near the last of the people and walls the passage behind them.
var walls := true

func _ready() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		push_error("touch_tunnels_smoke needs an isolated save directory.")
		get_tree().quit(1)
		return
	get_tree().create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		get_tree().quit(1))
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_flags()
	# Donat's scenes on the silo between the groups have a test of their own (touch_silo_smoke).
	for id in [GrainTunnels.SILO_CLIMB_FLAG, GrainTunnels.SILO_DUEL_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	var which := OS.get_environment("TUNNELS")
	if which in ["", "rules"]:
		await _well()
		await _rules()
	if which == "race":
		await _race()
	for body in ["mc", "opto"]:
		if which in ["", body]:
			await _play_through(body)
	print("touch_tunnels_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

## Everything up to the duels on Touch is done; the well is next.
static func set_flags() -> void:
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG, CruiserBrig.TOGETHER_FLAG, CruiserEscape.ESCAPED_FLAG] \
			+ Before.BRIG_FLAGS + Before.ESCAPE_FLAGS + Before.FLIGHT_FLAGS + Before.HEEMOB_FLAGS \
			+ [TouchWorld.JOURNEY_FLAG, TouchWorld.LANDED_FLAG, TouchWorld.WHEAT_FLAG, TouchWorld.GATE_FLAG, TouchWorld.GATE_FLAG + "_seen", TouchWorld.SPLIT_FLAG, TouchWorld.HALL_SEEN_FLAG,
				TouchWorld.HANK_ROUND_FLAG, TouchWorld.BOOK_FLAG, TouchWorld.SCHOOL_FLAG, TouchWorld.MASTER_FLAG, TouchWorld.RAJA_FLAG, TouchWorld.ZERAVICA_FLAG]:
		if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
			GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	GameState.max_health = 260
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = [148, 1950]
	GameState.inventory["iron_armor"] = 1
	GameState.equipment["armor"] = "iron_armor"
	GameState.inventory["iron_sword"] = 1
	GameState.equipment["weapon"] = "iron_sword"
	for move in ["ground_trap", "ground_wave", "ground_wall"]:
		if not GameState.knows_glitch_move(move):
			GameState.defeated_persistent_enemies.append(GameState.GLITCH_MOVE_PREFIX + move)

func _forget() -> void:
	ui.cancel_scene()
	for id in [TouchWorld.REGROUP_FLAG] + GrainTunnels.GROUP_FLAGS:
		GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + id)

func _go() -> void:
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(8)
	world = game.world

func tunnels() -> GrainTunnels:
	return world.tunnels

func _well() -> void:
	await _go()
	_check(ui.scene_playing() and world.area == "touch" and not world.party_donat.visible and world.player.visible and world.party_opto.visible, "the MC and Opto at the well, without Donat")
	await _shot("well")
	await _talk_until(func() -> bool: return world.area == "tunnels")
	_check(world.has_flag(TouchWorld.REGROUP_FLAG), "they go down")
	await _talk_until(func() -> bool: return tunnels().running() and not world._scene_on)
	_check(tunnels().group == 1 and tunnels().people.size() == 4, "group 1 is ready")
	_check(not world.party_donat.visible and not world.party.playable(world.party_donat), "Donat is away and cannot be played")
	world.party.select(1)
	_check(world.party.controlled == 0, "key 2 does nothing")
	await _shot("threshing")

func _rules() -> void:
	# Every room, lamp and hole is reached from the well.
	for id: String in world.markers:
		if id.begins_with("tunnels_") and not id.contains("_rect_"):
			var path := world.tiled_loader.get_walk_path(world.marker("tunnels_mc_at"), world.marker(id))
			_check(world.marker(id).distance_to(world.marker("tunnels_mc_at")) < 12.0 or path.size() > 1 and path[-1].distance_to(world.marker(id)) < 12.0, "a way to " + id)
	for way in [["threshing", "stores"], ["threshing", "old_bins"], ["stores", "crossing"], ["old_bins", "crossing"], ["crossing", "flour"], ["crossing", "sieve"],
			["flour", "long_bin"], ["sieve", "long_bin"], ["long_bin", "under_silo"], ["long_bin", "rope_store"], ["under_silo", "dock"], ["rope_store", "dock"]]:
		var from := tunnels().at(way[0])
		var steps := world.tiled_loader.get_walk_path(from, tunnels().at(way[1])).size()
		_check(steps > 0 and steps * 8.0 < from.distance_to(tunnels().at(way[1])) * 1.35, "%s to %s has nothing in the way" % way)
	# A wall closes each of the holes, and each passage of the race.
	var mc := world.player
	for hole: String in GrainTunnels.GROUPS[3]["events"].reduce(func(all: Array, e: Array) -> Array: return all + e[2].keys(), []) + ["long_bin_n", "long_bin_s"]:
		var mouth := tunnels().at("mouth_" + hole)
		var end := tunnels().at("hole_" + hole)
		mc.glitch_meter = 100.0
		mc._ground_cooldowns["ground_wall"] = 0.0
		mc.facing = world._cardinal(end - mouth)
		_check(mc.glitch_ground("ground_wall", mouth.move_toward(end, 14.0)), "a wall at " + hole)
		_check(world.tiled_loader.get_walk_path(end, mouth.move_toward(end, -26.0)).is_empty(), "it closes " + hole)
		for wall in get_tree().get_nodes_in_group("ground_wall"):
			wall.crumble()
	# A swarm: dust first, then the wall holds it, then it gnaws through.
	world.party.give_order("hold")
	world.move_player(world._walkable(tunnels().at("crossing")))
	for walker in tunnels().people:
		walker.global_position = world._walkable(tunnels().at("crossing") + Vector2(-20, 8))
	tunnels()._fired.assign([0, 1, 2])
	tunnels().opto_free = false
	tunnels().warn("crossing_n", 1)
	_check(tunnels().swarms.is_empty(), "dust before the swarm")
	await _frames(60)
	await _shot("dust")
	mc.glitch_meter = 100.0
	mc._ground_cooldowns["ground_wall"] = 0.0
	mc.facing = Vector2.UP
	mc.glitch_ground("ground_wall", tunnels().at("mouth_crossing_n") + Vector2(0, -14))
	var wall_up := 0
	var closest := INF
	for i in 900:
		await _frames(1)
		if get_tree().get_nodes_in_group("ground_wall").is_empty():
			break
		wall_up += 1
		if i == 200:
			await _shot("wall")
		for swarm in tunnels().swarms:
			closest = minf(closest, swarm.global_position.distance_to(tunnels().people[0].global_position))
	_check(wall_up > 240 and wall_up < 600 and closest > 40.0, "the wall held for %.1f s, the swarm got no closer than %d px" % [wall_up / 60.0, closest])
	_check(tunnels().swarms.size() == 1, "and then it comes through")
	# The shield keeps it off, and everybody inside is safe.
	world.party_opto.global_position = tunnels().people[0].global_position
	world.party_opto.hold_at(world.party_opto.global_position, "hold")
	world.party_opto.shield_cooldown = 0.0
	world.party_opto.raise_shield()
	var fear := 0.0
	for i in 200:
		await _frames(1)
		if i == 120:
			await _shot("shield")
		if world.party_opto.shield_up():
			for walker in tunnels().people:
				fear = maxf(fear, walker.fear)
	_check(fear < 0.3, "nobody in the shield is bitten: %.2f" % fear)
	# Blows disperse it.
	for swarm in tunnels().swarms.duplicate():
		for i in 3:
			if is_instance_valid(swarm):
				swarm.take_damage(20, swarm.global_position + Vector2(10, 0))
	_check(tunnels().quiet(), "three blows disperse a swarm")
	# Left alone, a swarm takes them back to the lamp. Nobody dies.
	world.party_opto.end_shield()
	world.party_opto.shield_cooldown = 60.0
	world.party_opto.global_position = world._walkable(tunnels().at("old_bins"))
	world.party_opto.hold_at(world.party_opto.global_position, "hold")
	tunnels().warn("crossing_s", 1)
	var before := tunnels().restarts
	await _until(func() -> bool: return tunnels().restarts > before, 900)
	_check(tunnels().restarts == before + 1, "a swarm on them starts the stretch again")
	await _wait_scene()
	await _talk_through()
	_check(tunnels().people.size() == 4 and world.player.global_position.distance_to(tunnels().at("threshing")) < 60.0 and tunnels().quiet(), "all four are back at the first lamp")
	# The hammer hits a swarm too.
	var swarm := tunnels()._swarm("stores", 0)
	var opto := world.party_opto
	world.party.select(2)
	opto.global_position = world._walkable(tunnels().at("stores"))
	swarm.global_position = opto.global_position + Vector2(18, 0)
	opto.facing = Vector2.RIGHT
	var hp := swarm.health
	opto.small_ring_cooldown = 0.0
	opto.small_ring_attack()
	await _until(func() -> bool: return not is_instance_valid(swarm) or swarm.health < hp, 120)
	_check(not is_instance_valid(swarm) or swarm.health < hp, "Opto's ring hits a swarm")
	world.party.select(0)
	# A save opens at the start of the right group.
	for stage in [2, 3, 4]:
		world.set_flag(GrainTunnels.GROUP_FLAGS[stage - 1])
		ui.cancel_scene()
		world._scene_on = false
		world._save()
		game._load_saved_game()
		await _frames(8)
		world = game.world
		_check(tunnels().group == stage and world.area == "tunnels" and tunnels().people.size() == GrainTunnels.GROUPS[stage]["people"].size(), "a save opens at stage %d" % stage)
		await _talk_through()
	_check(is_instance_valid(tunnels().fire) and world.tiled_loader.get_walk_path(tunnels().at("under_silo"), tunnels().at("dock")).size() * 8 > 700, "the ceiling is down, and the way is round")
	# Žeravica comes wherever in the long bin the group stands.
	for corner in [Vector2(-70, 0), Vector2(70, 20), Vector2(0, -30), Vector2(20, 36), Vector2(75, -25)]:
		GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + GrainTunnels.GROUP_FLAGS[3])
		tunnels().begin()
		await _talk_through()
		tunnels()._fired.assign([0, 1, 2, 3])
		world.move_player(world._walkable(tunnels().at("long_bin") + corner))
		for walker in tunnels().people:
			walker.global_position = world.player.global_position
		await _until(func() -> bool: return is_instance_valid(tunnels()._her), 60)
		_check(is_instance_valid(tunnels()._her), "Žeravica comes with the group at %s in the long bin" % corner)
		await _talk_until(func() -> bool: return tunnels().group == 4 and not world._scene_on)
	# Standing still in the race: the fire comes, and it starts again from the lamp.
	before = tunnels().restarts
	opto = world.party_opto
	world.party.select(2)
	opto.shield_cooldown = 60.0
	world.player.glitch_meter = 0.0
	world.player.set_physics_process(false)
	await _until(func() -> bool: return tunnels().restarts > before, 900)
	world.player.set_physics_process(true)
	_check(tunnels().restarts == before + 1, "fire on them starts the race again")
	await _wait_scene()
	await _talk_through()
	_check(tunnels().group == 4 and tunnels().people.size() == 5 and world.player.global_position.distance_to(tunnels().at("lamp_bin_west")) < 60.0, "from the lamp in the long bin")
	world.party.select(0)
	_forget()

## The race with only running, which has to fail in either body, and with the Ground Wall.
func _race() -> void:
	for id in [TouchWorld.REGROUP_FLAG, GrainTunnels.GROUP_FLAGS[1], GrainTunnels.GROUP_FLAGS[2], GrainTunnels.GROUP_FLAGS[3]]:
		if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
			GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	for how in ["mc only runs", "opto only runs", "mc walls", "mc walls, half a second late", "mc walls, a second late"]:
		if OS.get_environment("RACE") != "" and how != OS.get_environment("RACE"):
			continue
		await _go()
		await _talk_through()
		var body: String = how.get_slice(" ", 0)
		world.party.select(2 if body == "opto" else 0)
		walls = not how.ends_with("only runs")
		if how.contains("late"):
			await _frames(30 if how.contains("half") else 60)
		var from := clock
		closest_fire = INF
		var done := await _walk(["rope_way", "rope_store", "barge_3"], 4, body, tunnels().restarts)
		_release()
		print("race, %s: %s after %.1f s, the fire came within %d px" % [how, "out" if done else "burnt", (clock - from) / 60.0, closest_fire])
		_check(done == walls, how + (": gets out" if walls else ": the fire is faster"))
	walls = true
	_forget()

# ---------- playing ----------

func _play_through(body: String) -> void:
	_forget()
	GameState.touch_position = []
	await _go()
	await _talk_until(func() -> bool: return world.area == "tunnels" and tunnels().running() and not world._scene_on)
	var total := clock
	for stage in [1, 2, 3, 4]:
		# Only the MC's wall stops the fire, so Opto's player changes over for the race.
		var walks := "mc" if stage == 4 else body
		world.party.select(2 if walks == "opto" else 0)
		_check(tunnels().group == stage, "%s: stage %d begins" % [body, stage])
		var began := clock
		most_fear = 0.0
		var restarts := tunnels().restarts
		var stops: Array = {1: ["stores", "crossing", "lamp_crossing"], 2: ["flour", "long_bin", "lamp_bin"], 3: ["old_bins", "crossing", "sieve", "lamp_bin_west"], 4: ["rope_way", "rope_store", "barge_3"]}[stage]
		var hurt: int = GameState.health
		var done := await _walk(stops, stage, walks)
		_release()
		_check(done, "%s: stage %d is walked through" % [body, stage])
		print("%s stage %d: %.1f s, %d restarts, bitten for %.2f s of %.2f, health %d of %d" % [body, stage, (clock - began) / 60.0, tunnels().restarts - restarts, most_fear, GrainTunnels.BITE_SECONDS, GameState.health, hurt])
		if not done:
			return
		if stage < 4:
			var shot_blast := false
			for i in 900:
				if tunnels().group == stage + 1 and not world._scene_on:
					break
				if is_instance_valid(tunnels().fire) and not shot_blast and stage == 3:
					shot_blast = true
					await _shot(body + "_blast")
				if ui.scene_playing():
					ui.advance_scene()
					if i == 3:
						await _shot("%s_after_%d" % [body, stage])
				await _frames(1)
	_check(world.party_opto.global_position.distance_to(world.player.global_position) < 130.0, "%s: both are at the dock when the last barge is full, %d px apart" % [body, world.party_opto.global_position.distance_to(world.player.global_position)])
	await _shot(body + "_barge")
	await _talk_until(func() -> bool: return world.has_flag(GrainTunnels.OUT_FLAG) and world.area == "quay")
	# What follows there is in touch_ship_smoke.
	await _frames(60)
	_check(world.area == "quay" and world.player.visible and world.party_opto.visible and not world.party_donat.visible and not tunnels().running(), "%s: up on the quay" % body)
	await _shot(body + "_quay")
	world._save()
	game._load_saved_game()
	await _frames(8)
	world = game.world
	_check(world.area == "quay" and ui.scene_playing() and not world.party_donat.visible, "and so after a load")
	print("%s: the whole way in %.1f s" % [body, (clock - total) / 60.0])

## Walks the stops with the keys, waits for the people, strikes at what comes close and uses the
## power of the body it is in.
func _walk(stops: Array, stage: int, body: String, most_restarts: int = 12) -> bool:
	var k := 0
	var restarts := tunnels().restarts
	var stuck := 0
	var last := Vector2.ZERO
	var shots := 0
	for i in 18000:
		if tunnels()._busy or world._scene_on:
			_release()
			if tunnels().restarts > restarts:
				restarts = tunnels().restarts
				k = 0
				if restarts > most_restarts:
					return false
				await _frames(1)
				await _talk_until(func() -> bool: return not tunnels()._busy and not world._scene_on)
				world.party.select(2 if body == "opto" else 0)
				continue
			return true
		var me := world.party.controlled_actor()
		for walker in tunnels().people:
			most_fear = maxf(most_fear, walker.fear)
		if is_instance_valid(tunnels().fire) and not tunnels().people[-1].boarded:
			closest_fire = minf(closest_fire, tunnels().fire.distance_to(tunnels().people[-1].global_position))
		var goal := tunnels().at(stops[k])
		if me.global_position.distance_to(goal) < 16.0 and k < stops.size() - 1:
			k += 1
			continue
		if OS.get_environment("TRACE") != "" and i % 120 == 0:
			print("%d %s stop %s me %s people %s swarms %d warn %d lamp %s fire %s" % [i / 60, body, stops[k], me.global_position.round(), tunnels().people.map(func(w): return Vector3(w.global_position.x, w.global_position.y, w.fear * 100.0).round()), tunnels().swarms.size(), tunnels().warnings.size(), tunnels().lamp, tunnels().fire.reached if is_instance_valid(tunnels().fire) and "reached" in tunnels().fire else ""])
		if i % 150 == 100 and shots < 6:
			shots += 1
			await _shot("%s_%d_%d" % [body, stage, shots])
		var threat: Node2D = null
		var nearest := 130.0
		for swarm in tunnels().swarms:
			if not is_instance_valid(swarm) or swarm.fleeing or swarm.gone or is_instance_valid(swarm.gnawing):
				continue
			for walker in tunnels().people:
				if swarm.global_position.distance_to(walker.global_position) < nearest:
					nearest = swarm.global_position.distance_to(walker.global_position)
					threat = swarm
		var behind: float = tunnels().people[-1].global_position.distance_to(me.global_position) if not tunnels().people[-1].boarded else 0.0
		if body == "mc" and tunnels().warnings.any(_seen) and i % 20 == 0:
			var hole: String = tunnels().warnings.filter(_seen)[-1]["hole"]
			var mouth := tunnels().at("mouth_" + hole)
			if mouth.distance_to(me.global_position) < 110.0:
				world.player.facing = world._cardinal(tunnels().at("hole_" + hole) - mouth)
				world.player.glitch_ground("ground_wall", mouth.move_toward(tunnels().at("hole_" + hole), 14.0))
		if body == "opto" and (threat != null and threat.global_position.distance_to(me.global_position) < 60.0) and world.party_opto.shield_ready():
			world.party_opto.raise_shield()
		if body == "mc" and stage == 4 and walls and is_instance_valid(tunnels().fire) and not tunnels().people[-1].boarded:
			if behind < float(GameData.GLITCH.wall_reach):
				tunnels()._mc_wall()
			elif me.global_position.x > tunnels().people[-1].global_position.x:
				_release()
				await _frames(1)
				clock += 1
				continue
		if threat != null and stage < 4:
			var offset := threat.global_position - me.global_position
			if offset.length() < 24.0:
				_release()
				if absf(offset.x) > absf(offset.y): _press("move_right" if offset.x > 0 else "move_left")
				else: _press("move_down" if offset.y > 0 else "move_up")
				await _frames(1)
				clock += 1
				var press := InputEventAction.new()
				press.action = "attack"
				press.pressed = true
				world.player._unhandled_input(press)
				continue
			goal = threat.global_position
		elif behind > 105.0 and stage < 4:
			_release()
			await _frames(1)
			clock += 1
			continue
		_steer(me, goal, stuck)
		await _frames(1)
		clock += 1
		if OS.get_environment("TRACE") == "fire" and stage == 4 and clock % 30 == 0:
			var last_one: Node2D = tunnels().people[-1]
			print("  %.1f me %s last %s fire at %d, clock %.1f, shield %s walls %d" % [clock / 60.0, me.global_position.round(), last_one.global_position.round(), tunnels().fire.distance_to(last_one.global_position), tunnels().fire.clock, world.party_opto.shield_up(), get_tree().get_nodes_in_group("ground_wall").size()])
		stuck = stuck + 1 if me.global_position.distance_to(last) < 0.3 else 0
		last = me.global_position
	return false

## Dust a person has had time to notice.
func _seen(warning: Dictionary) -> bool:
	return warning["left"] < GrainTunnels.WARN_SECONDS - 0.6

func _steer(me: CharacterBody2D, goal: Vector2, stuck: int) -> void:
	route_age += 1
	if route.is_empty() or route_goal.distance_to(goal) > 12.0 or route_age > 45 or stuck == 14:
		route = world.tiled_loader.get_walk_path(me.global_position, goal)
		route_goal = goal
		route_age = 0
		route_at = 0
	while route_at < route.size() and (route[route_at] + FEET).distance_to(me.global_position) < 3.0:
		route_at += 1
	var next := route[route_at] + FEET if route_at < route.size() else goal
	var d := next - me.global_position
	if OS.get_environment("TRACE") == "2" and clock % 7 == 0:
		print("S ", me.global_position, " ", next, " ", route_at, "/", route.size(), " ", held, " ", stuck)
	if stuck == 15 and OS.get_environment("TRACE") != "":
		print("STUCK ", me.global_position, " next ", next, " goal ", goal)
	# Caught on a corner: a step away from it, as a player does, each time another way.
	# Wobbling on the spot counts too.
	steered += 1
	var wobbling := false
	if steered >= 40:
		wobbling = me.global_position.distance_to(steered_from) < 5.0
		steered = 0
		steered_from = me.global_position
	if stuck == 15 or wobbling:
		nudge = 8
		nudges += 1
	if nudge > 0:
		nudge -= 1
		d = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][nudges % 4] * 10.0
	_release()
	if d.x < -1.2: _press("move_left")
	elif d.x > 1.2: _press("move_right")
	if d.y < -1.2: _press("move_up")
	elif d.y > 1.2: _press("move_down")

func _press(action: String) -> void:
	Input.action_press(action)
	held.append(action)

func _release() -> void:
	for action in held:
		Input.action_release(action)
	held.clear()

# ---------- helpers ----------

func _talk_through() -> void:
	for i in 80:
		if not ui.scene_playing():
			break
		ui.advance_scene()
		await _frames(1)
	await _frames(2)

func _talk_until(done: Callable) -> void:
	for i in 900:
		if done.call():
			return
		if ui.scene_playing():
			ui.advance_scene()
		await _frames(1)

func _wait_scene() -> void:
	await _until(func() -> bool: return ui.scene_playing())

func _until(done: Callable, frames: int = 400) -> void:
	for i in frames:
		if done.call():
			return
		await get_tree().process_frame

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func _shot(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://tunnels_%s.png" % id)

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)
