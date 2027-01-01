extends Node

## The hacker arena (scenes/hacker_arena.tscn): every fighter spawns on the
## deck; fighters on opposite teams damage each other, hacker against companion,
## hacker against hacker and companion against companion; teammates never
## damage each other, with all 24 fighters (one MC) on one team using their
## powers on one opponent, and in two-fighter sides made of story enemies; a
## one-on-one fight ends with a winner or a draw at the time limit; a mixed two
## on two and the group fights end; a short tournament runs to a champion,
## with a bye and a replayed draw; a small pairs tournament runs to a champion
## pair, and no story pair hurts itself; Dvornik's Admins pair up only on one
## team, fight the other team on either side, count as beaten once they sit
## down, and their fights end; the user can play one side's Lastans (the keys
## move the played body while the others keep their AI, 1-4 change bodies, a
## blow and an arrow land for the right team, a beaten body hands the keys on,
## and the MC's double health applies only to the MC on the user's side); and
## the batch mode writes its report.
## Run with an isolated save folder:
##   d=$(mktemp -d -p /dev/shm); XDG_DATA_HOME=$d timeout 900 godot --headless --path . tests/hacker_arena_smoke.tscn; rm -rf "$d"

const SPEED := 20.0

var arena: Node2D
var world: ArenaWorld
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the arena tests require an isolated save directory")
		_finish()
		return
	arena = (load("res://scenes/hacker_arena.tscn") as PackedScene).instantiate()
	arena.interactive = false
	add_child(arena)
	world = arena.world
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(60.0 * SPEED)
	Engine.max_physics_steps_per_frame = int(60.0 * SPEED)
	await get_tree().physics_frame
	await _check_playing()
	await _check_ledomat_donat()
	await _check_elite_dvornik()
	await _check_cruiser_pair()
	await _check_everyone_on_one_team()
	await _check_opponents_hurt_each_other()
	await _check_mixed_teammates()
	await _check_duel_ends()
	await _check_pair_ends()
	await _check_party_against_party()
	await _check_group_fights_end()
	await _check_admins()
	await _check_tournament(data_home)
	await _check_story_pairs()
	await _check_pairs_tournament(data_home)
	_check_batch_report(data_home)
	_finish()

## Donat before and after Ledomat: L switches the two in the picker; the
## after-Ledomat version has +24 health, +3 damage and Crosscut, and the two
## cannot fight in one match.
func _check_ledomat_donat() -> void:
	var stats := {}
	for id in ["donat", ArenaRoster.LEDOMAT_DONAT]:
		arena.start_fight([id], ["hacker"], 0, 1000.0)
		for entry in world.teams.fighters:
			if entry["node"] is DonatFighter:
				var donat := entry["node"] as DonatFighter
				stats[id] = [donat.max_health, donat.strike_damage, donat.crosscut_enabled, donat.knows_crosscut()]
		await get_tree().physics_frame
	var plain: Array = stats.get("donat", [])
	var ledomat: Array = stats.get(ArenaRoster.LEDOMAT_DONAT, [])
	_check(plain.size() == 4 and int(plain[0]) == int(ArenaRoster.COMPANION_HEALTH["donat"]) and not bool(plain[2]) and not bool(plain[3]), "Donat before Ledomat has no Crosscut (%s)" % [plain])
	_check(ledomat.size() == 4 and int(ledomat[0]) == int(plain[0]) + ArenaRoster.LEDOMAT_DONAT_HEALTH and int(ledomat[1]) == int(plain[1]) + ArenaRoster.LEDOMAT_DONAT_DAMAGE and bool(ledomat[3]), "Donat after Ledomat has +%d health, +%d damage and Crosscut (%s)" % [ArenaRoster.LEDOMAT_DONAT_HEALTH, ArenaRoster.LEDOMAT_DONAT_DAMAGE, ledomat])
	_check(not ArenaRoster.can_fight(["donat"], [ArenaRoster.LEDOMAT_DONAT]), "the two Donats cannot fight in one match")
	_check(ArenaRoster.display_name(ArenaRoster.LEDOMAT_DONAT) == "Donat (Ledomat)", "the after-Ledomat Donat is named Donat (Ledomat)")

## In a running fight he throws at a real opponent: the ring moves with it
## while he lifts the barrel, then locks and stays.
func _check_arena_throw(dvornik: Dvornik, id: String) -> void:
	var moved := false
	var locked := false
	var stayed := true
	var foe: Node2D
	for entry in world.teams.fighters:
		if entry["node"] != dvornik:
			foe = entry["node"]
	# The throw is started by hand, while the opponent walks up; the running
	# fight does the rest.
	for i in 20:
		await get_tree().physics_frame
	dvornik._drop_power()
	dvornik._start_throw(foe)
	if is_instance_valid(dvornik._ring):
		var start := dvornik._ring_at
		var lock_at := Vector2.INF
		while is_instance_valid(dvornik) and dvornik.power() == "throw" and is_instance_valid(dvornik._ring):
			if dvornik._throw_target == null:
				if not lock_at.is_finite():
					lock_at = dvornik._ring_at
					locked = true
				stayed = stayed and dvornik._ring_at == lock_at
			moved = moved or dvornik._ring_at.distance_to(start) > 4.0
			await get_tree().physics_frame
	_check(moved and locked and stayed, "%s's barrel ring follows its target in a fight, then locks (moved %s, locked %s, stayed %s)" % [id, moved, locked, stayed])

## Dvornik with and without the Elite Armor: his plate turns blows only in it.
func _check_elite_dvornik() -> void:
	var stats := {}
	for id in ["dvornik_plain", ArenaRoster.ELITE_DVORNIK]:
		arena.start_fight([id], ["hacker"], 0, 1000.0)
		for entry in world.teams.fighters:
			if entry["node"] is Dvornik:
				var dvornik := entry["node"] as Dvornik
				dvornik.take_damage(100)
				stats[id] = [dvornik.max_health, dvornik.max_health - dvornik.health]
				var elite_now: bool = id == ArenaRoster.ELITE_DVORNIK
				_check(dvornik.tricks == elite_now and is_equal_approx(dvornik.pace, Dvornik.PACE if elite_now else 1.0), "%s has the duel's pace and tricks only in the Elite Armor" % id)
				await _check_arena_throw(dvornik, id)
		await get_tree().physics_frame
	var plain: Array = stats.get("dvornik_plain", [0, 0])
	var elite: Array = stats.get(ArenaRoster.ELITE_DVORNIK, [0, 0])
	_check(int(plain[0]) == 600 and int(elite[0]) == 900 and int(elite[1]) > 0 and int(elite[1]) * 3 < int(plain[1]), "the Elite Armor has more health and turns blows (%s)" % [stats])
	_check(ArenaRoster.display_name(ArenaRoster.ELITE_DVORNIK) == "Elite Dvornik" and ArenaRoster.level_of(ArenaRoster.ELITE_DVORNIK) == 15, "Elite Dvornik is named so, at level 15")
	_check(not ArenaRoster.can_fight(["dvornik_plain"], [ArenaRoster.ELITE_DVORNIK]), "the two Dvorniks cannot fight in one match")

## The Opto and the MC of the cruiser escape: their health and AIs, that they use
## their powers and spare each other, and that the versions do not mix.
func _check_cruiser_pair() -> void:
	var optos := {}
	for id: String in ArenaRoster.OPTO_VERSIONS + ["opto"]:
		arena.start_fight([id], ["hacker"], 0, 1000.0)
		for entry in world.teams.fighters:
			if entry["node"] is OptoFighter:
				optos[id] = [entry["node"].max_health, entry["node"].brain != null]
		await get_tree().physics_frame
	_check(optos == {"opto:cruiser": [220, true], "opto:storm": [180, false], "opto:skamp": [120, false], "opto": [180, false]}, "each Opto version has its own health, and only the cruiser one the new AI (%s)" % [optos])
	arena.start_fight(["hacker"], ["roko"], 0, 1000.0)
	_check(not ArenaRoster.CRUISER_OPTO_FLAGS.any(func(flag: String) -> bool: return GameState.defeated_persistent_enemies.has(flag)), "a fight without Opto leaves none of his cruiser powers behind")
	_check(not ArenaRoster.can_fight([ArenaRoster.CRUISER_OPTO], ["opto:storm"]), "two Optos cannot fight in one match")
	arena.start_fight(["mc:iron_spear:breecia"], ["hacker"], 0, 1000.0)
	_check(not world.mc_ai is ArenaMcGroundAi and GameState.max_health == 150, "the Breecia MC keeps the older AI")
	await get_tree().physics_frame
	arena.start_fight([ArenaRoster.CRUISER_OPTO, "mc:iron_spear:cruiser"], ["stipki", "flasta"], 0, 1000.0)
	_check(world.mc_ai is ArenaMcGroundAi and GameState.max_health == 150 and GameState.knows_glitch_move("ground_wave"), "the cruiser MC has 150 health, the ground moves and the new AI")
	var mc_used: Dictionary = world.mc_ai.get("used")
	var opto_used := {}
	var optos_health := []
	for entry in world.teams.fighters:
		var node: Node2D = entry["node"]
		if node is OptoFighter:
			opto_used = node.brain.used
			optos_health = [node, node.health]
		elif node is Enemy:
			node.max_health = 1000000
			node.health = 1000000
			node.set_process(false)
			node.set_physics_process(false)
	var mc_health := GameState.health
	await _wait_game_seconds(20.0)
	_check(int(opto_used.get("hammer", 0)) > 5 and not opto_used.has("cage") and opto_used.has("armour"), "the cruiser Opto uses Shield Armour and Hammer, and no Cage (%s)" % [opto_used])
	_check(mc_used.has("trap"), "the cruiser MC uses Ground Trap (%s)" % [mc_used])
	_check(GameState.health == mc_health and int(optos_health[0].health) == int(optos_health[1]), "the two do not hurt each other")
	# A foe on the MC's own line, so that a Ground Wave along it can reach.
	arena.start_fight(["mc:iron_sword:cruiser"], ["stipki"], 0, 1000.0)
	mc_used = world.mc_ai.get("used")
	for entry in world.teams.fighters:
		if entry["node"] is Enemy:
			entry["node"].set_physics_process(false)
			entry["node"].global_position = world.walkable(world.centre)
			world.teams.mc.global_position = world.walkable(world.centre - Vector2(90, 0))
	await _wait_game_seconds(3.0)
	_check(mc_used.has("wave"), "the cruiser MC sends a Ground Wave along his line (%s)" % [mc_used])
	arena.clear_fight()
	await get_tree().physics_frame

## Playing side A's Lastans: the MC with the bow and Davor against a frozen
## hacker with a huge health pool.
func _check_playing() -> void:
	var main: Node = load("res://scripts/main.gd").new()
	main.call("_ensure_input_actions")
	main.free()
	arena.start_fight(["mc:iron_bow", "davor"], ["hacker"], 0, 1000.0)
	var mc: Player = world.teams.mc
	var davor: RaidSoldier
	var hacker: Enemy
	for entry in world.teams.fighters:
		if entry["node"] is RaidSoldier:
			davor = entry["node"]
		elif entry["node"] is Enemy:
			hacker = entry["node"]
	hacker.max_health = 100000
	hacker.health = hacker.max_health
	hacker.set_physics_process(false)
	# Davor waits while the MC is tested, so only the MC's arrow can hurt the hacker.
	davor.set_physics_process(false)
	_check(world.play(0), "side A's Lastans can be played")
	_check(world.played == mc and world.controlled_actor() == mc and not davor.controlled, "the keys start in the MC's body")
	var mc_max := GameState.max_health
	await get_tree().physics_frame
	var from := mc.global_position
	Input.action_press("move_up")
	await _wait_game_seconds(0.3)
	Input.action_release("move_up")
	_check(mc.global_position.y < from.y - 10.0, "the movement keys move the played MC (%.0f -> %.0f)" % [from.y, mc.global_position.y])
	mc.facing = Vector2.RIGHT
	mc.global_position = world.walkable(hacker.global_position + Vector2(-80, 0))
	mc._attack_cooldown = 0.0
	var before := hacker.health
	var arrows := world.actors_root.get_child_count()
	_push_key(KEY_SPACE)
	await get_tree().physics_frame
	var arrow: Projectile
	for node in world.actors_root.get_children():
		if node is Projectile:
			arrow = node
	_check(arrow != null and world.actors_root.get_child_count() > arrows, "Space fires the played MC's bow")
	_check(arrow != null and int(world.teams.helper_team.get(arrow.get_instance_id(), -1)) == 0, "the played MC's arrow is on his team")
	await _wait_game_seconds(1.0)
	_check(hacker.health < before, "the played MC's arrow hurts the hacker")
	var davor_max := davor.max_health
	davor.set_physics_process(true)
	_push_key(KEY_2)
	_check(world.played == davor and davor.controlled and world.controlled_actor() == davor, "2 puts the user in Davor's body (no Donat on the side)")
	_check(davor.max_health == ceili(davor_max / 2.0) and GameState.max_health == mc_max * 2, "played Davor has half health and the MC on his side double")
	davor.global_position = world.walkable(hacker.global_position + Vector2(-14, 0))
	davor.facing = Vector2.RIGHT
	davor._cooldown = 0.0
	before = hacker.health
	_push_key(KEY_SPACE)
	await _wait_game_seconds(0.3)
	_check(hacker.health < before, "Space in Davor's body hits the hacker")
	from = davor.global_position
	Input.action_press("move_left")
	await _wait_game_seconds(0.3)
	Input.action_release("move_left")
	_check(davor.global_position.x < from.x - 10.0, "the movement keys move played Davor")
	davor.take_damage(100000, hacker.global_position)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(world.played == mc and not davor.controlled, "the keys go back to the MC when Davor is beaten")
	_check(GameState.max_health == mc_max, "the MC's health is back to normal once no companion is played")
	arena.clear_fight()
	_check(not world.playing() and world.played == null, "clearing the deck ends the play")
	await get_tree().physics_frame
	# The MC on the other side keeps his normal health while Davor is played.
	arena.start_fight(["davor"], ["mc:iron_sword"], 0, 1000.0)
	mc_max = GameState.max_health
	_check(world.play(0) and world.played is RaidSoldier, "a side with only Davor plays Davor")
	_check(GameState.max_health == mc_max, "the MC on the other side does not get double health")
	arena.clear_fight()
	await get_tree().physics_frame
	# The played MC stands still with no key pressed: his Evade goes off by itself,
	# against a hacker and against Donat, but not with an empty meter.
	for foe: String in ["dvornik_plain", "donat", "sevina"]:
		for full in [true, false]:
			arena.start_fight(["mc:iron_sword:cruiser"], [foe], 0, 1000.0)
			world.play(0)
			mc = world.teams.mc
			var waited := 0.0
			var hurt := GameState.health
			while waited < 12.0 and world._play_keys.auto_evades == 0 and (full or GameState.health == hurt):
				mc.glitch_meter = 100.0 if full else 0.0
				await _wait_game_seconds(0.05)
				waited += 0.05
			_check((world._play_keys.auto_evades > 0) == full, "%s, %s meter: the played MC's Evade goes off by itself %d times" % [foe, "full" if full else "empty", world._play_keys.auto_evades])
			_check(full or GameState.health < hurt, "%s: with an empty meter the blow lands" % foe)
			arena.clear_fight()
			await get_tree().physics_frame
	arena.start_fight(["pumpoo"], ["hacker"], 0, 1000.0)
	_check(not world.play(0), "a side of hackers cannot be played")
	arena.clear_fight()
	await get_tree().physics_frame

func _push_key(code: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = pressed
		get_viewport().push_input(key)

## All 24 fighters (the MC once, with the spear) on team 0 against one frozen hacker with a huge health pool:
## everyone spawns on the deck, they hurt the hacker, and after 30 seconds of
## powers, rings, eggs, jets and snowballs around him none of them has lost
## any health. Mr. CarrotNose's snowmen normally cost him health; that cost is
## set to 0 here so any loss would come from a teammate. The hacker is frozen
## by turning off his processing, not with PROCESS_MODE_DISABLED, which would
## take his body out of the physics space while the Turtles still push it.
func _check_everyone_on_one_team() -> void:
	var everyone := []
	for id: String in ArenaRoster.FIGHTERS:
		if not ArenaRoster.is_mc(id):
			everyone.append(id)
	everyone.append("mc:iron_spear")
	arena.start_fight(everyone, ["hacker"], 0, 1000.0)
	var dummy: Enemy
	var health := {}
	for entry in world.teams.fighters:
		var node: Node2D = entry["node"]
		if int(entry["team"]) == 1:
			dummy = node as Enemy
			continue
		if node is SnowTurtle:
			(node as SnowTurtle).definition["snowman_cost"] = 0
		health[entry["id"]] = _health(node)
		_check(node.is_inside_tree() and not world.teams.is_beaten(node), "%s spawns standing" % entry["name"])
		_check(world.tiled_loader.is_walkable_position(node.global_position), "%s starts on the deck" % entry["name"])
	_check(health.size() == everyone.size(), "all %d fighters spawn (%d did)" % [everyone.size(), health.size()])
	_check(dummy != null, "the opponent spawns")
	if dummy == null:
		return
	dummy.set_process(false)
	dummy.set_physics_process(false)
	dummy.max_health = 1000000
	dummy.health = dummy.max_health
	dummy.definition["armor"] = 0
	dummy.global_position = world.walkable(world.centre)
	await _wait_game_seconds(30.0)
	_check(dummy.health < dummy.max_health, "the fighters hurt the opponent (%d damage)" % (dummy.max_health - dummy.health))
	for entry in world.teams.fighters:
		if int(entry["team"]) != 0 or not health.has(entry["id"]) or not bool(entry["counts"]):
			continue
		var node: Node2D = entry["node"]
		var now := _health(node) if is_instance_valid(node) else -1
		_check(now == int(health[entry["id"]]), "%s takes no damage from teammates (%d -> %d)" % [entry["name"], health[entry["id"]], now])
	arena.clear_fight()
	await get_tree().physics_frame

## Each fighter against a companion (Davor, or Opto for Davor himself); each
## hacker also against another hacker, and each party fighter also against a
## hacker. The MC fights once with each weapon. Both sides must lose
## health within 25 seconds. Every Enemy and companion gets 20 times its health
## so that a fast side (the MC beats a Pyjama Hacker in about 2 seconds) cannot
## win before the other side lands a hit.
func _check_opponents_hurt_each_other() -> void:
	for id: String in ArenaRoster.FIGHTERS:
		var opponents: Array[String] = ["davor" if id != "davor" else "opto"]
		if ArenaRoster.base_id(id) in ArenaRoster.PARTY:
			opponents.append("pyjama")
		else:
			opponents.append("jumpsuit" if id != "jumpsuit" else "pyjama")
		for opponent in opponents:
			await _check_pair_hurts(id, opponent)

func _check_pair_hurts(id: String, opponent: String) -> void:
	arena.start_fight([id], [opponent], 0, 1000.0)
	var nodes := {}
	var start := {}
	for entry in world.teams.fighters:
		var body: Node = entry["node"]
		if body is Enemy:
			(body as Enemy).max_health *= 20
			(body as Enemy).health = (body as Enemy).max_health
		elif body is RaidSoldier:
			(body as RaidSoldier).max_health *= 20
			(body as RaidSoldier).health = (body as RaidSoldier).max_health
		nodes[entry["id"]] = entry["node"]
		start[entry["id"]] = _health(entry["node"])
	var lowest := start.duplicate()
	var left := 25.0
	while left > 0.0 and arena.running:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
		for key in nodes:
			if is_instance_valid(nodes[key]):
				lowest[key] = mini(int(lowest[key]), _health(nodes[key]))
			else:
				lowest[key] = 0
		if int(lowest[id]) < int(start[id]) and int(lowest[opponent]) < int(start[opponent]):
			break
	_check(int(lowest[opponent]) < int(start[opponent]), "%s hurts %s" % [ArenaRoster.display_name(id), ArenaRoster.display_name(opponent)])
	_check(int(lowest[id]) < int(start[id]), "%s hurts %s" % [ArenaRoster.display_name(opponent), ArenaRoster.display_name(id)])
	arena.clear_fight()
	await get_tree().physics_frame

## Two-fighter sides whose members are enemies in the story (the MC with a
## Snow Turtle, Davor with a Kiwi, Opto with Sandro, who mind-controls
## companions) fight an opponent side that is frozen with a huge health pool.
## The opponents are hurt, and no fighter of the active side loses any health,
## so nothing of a teammate's hurts him.
func _check_mixed_teammates() -> void:
	await _check_teammates_spare([
		[["mc:iron_spear", "pumpoo"], ["davor", "flaps"]],
		[["davor", "flaps"], ["opto", "pumpoo"]],
		[["opto", "sandro"], ["donat", "luster"]],
	])

## Each pair of the pairs tournament (ArenaTournament.STORY_PAIRS) against a
## frozen opponent: the pair's members never hurt each other.
func _check_story_pairs() -> void:
	var setups := []
	for pair: String in ArenaTournament.STORY_PAIRS:
		var members := ArenaRoster.members(pair.replace("mc", "mc:iron_sword"))
		setups.append([members, ["jumpsuit"] if not "jumpsuit" in members else ["luster"]])
	await _check_teammates_spare(setups)

## Each setup is [active side, frozen side]. See _check_mixed_teammates.
func _check_teammates_spare(setups: Array) -> void:
	for setup in setups:
		var active: Array = setup[0]
		arena.start_fight(active, setup[1], 0, 1000.0)
		var health := {}
		var frozen: Array[Node2D] = []
		for entry in world.teams.fighters:
			var node: Node2D = entry["node"]
			if int(entry["team"]) == 1:
				node.set_process(false)
				node.set_physics_process(false)
				if node is Enemy:
					(node as Enemy).max_health = 1000000
					(node as Enemy).health = 1000000
				elif node is RaidSoldier:
					(node as RaidSoldier).max_health = 1000000
					(node as RaidSoldier).health = 1000000
				frozen.append(node)
			elif bool(entry["counts"]):
				if node is SnowTurtle:
					# Mr. CarrotNose's snowmen cost him health; any loss must come from a teammate.
					(node as SnowTurtle).definition["snowman_cost"] = 0
				health[entry["name"]] = [node, _health(node)]
		var opponents_start := 0
		for node in frozen:
			opponents_start += _health(node)
		await _wait_game_seconds(20.0)
		var opponents_now := 0
		for node in frozen:
			opponents_now += _health(node) if is_instance_valid(node) else 0
		var label := " + ".join(active.map(func(id: String) -> String: return ArenaRoster.display_name(id)))
		_check(opponents_now < opponents_start, "%s hurt their opponents" % label)
		for name: String in health:
			var node: Node2D = health[name][0]
			var now := _health(node) if is_instance_valid(node) else -1
			_check(now == int(health[name][1]), "%s takes no damage from a teammate in %s (%d -> %d)" % [name, label, health[name][1], now])
		arena.clear_fight()
		await get_tree().physics_frame

## A one-on-one ends with a winner, or with a draw at the time limit.
func _check_duel_ends() -> void:
	var result: Dictionary = await arena.run_fight(["luster"], ["davor"], 1, arena.DUEL_LIMIT)
	_check(String(result["winner"]) in ["a", "b", "draw"], "Luster against Davor has a result (%s)" % result["winner"])
	_check(String(result["winner"]) == "draw" or float(result["seconds"]) < arena.DUEL_LIMIT, "a won duel ends before the time limit (%.1f s)" % result["seconds"])
	var short: Dictionary = await arena.run_fight(["pumpoo"], ["burrow"], 0, 3.0)
	_check(short["winner"] == "draw" and absf(float(short["seconds"]) - 3.0) < 0.1, "a duel still going at the limit is a draw at the limit (%s after %.2f s)" % [short["winner"], short["seconds"]])
	_check(float(short["a_health"]) > 0.0 and float(short["b_health"]) > 0.0, "a draw keeps both sides' health")

## A two on two from mixed groups ends with a winner or a draw.
func _check_pair_ends() -> void:
	var result: Dictionary = await arena.run_fight(["mc:iron_sword", "opto"], ["flaps", "pumpoo"], 0, arena.PAIR_LIMIT)
	_check(result["kind"] == "pair" and String(result["winner"]) in ["a", "b", "draw"], "MC and Opto against Flaps and Pumpoo has a result (%s after %.1f s)" % [result["winner"], result["seconds"]])
	_check(float(result["seconds"]) <= arena.PAIR_LIMIT + 0.1, "the two on two ends by the time limit")
	_check(world.teams.fighters.is_empty(), "the deck is cleared after the two on two")

## Party fighters against party fighters (the pairs final, Donat against Davor,
## the MC against Opto), fought to the end and watched every frame:
## - every hit a party fighter takes comes through his ArenaProxy, from the
##   other team's slot, and the health it costs is never more than the hit;
## - the health he lost over the fight is the sum of what those hits cost, so
##   nothing else (his own side, a second copy of a hit) takes health;
## - his health never goes back up (no revive or carry-back in the arena);
## - he counts as beaten only at health 0, down only at health 0, and never as
##   returning.
func _check_party_against_party() -> void:
	for sides: Array in [[["donat", "davor"], ["mc:iron_sword", "opto"]], [["donat"], ["davor"]], [["mc:iron_sword"], ["opto"]]]:
		var label := "%s against %s" % ["+".join(sides[0]), "+".join(sides[1])]
		await get_tree().physics_frame
		arena.start_fight(sides[0], sides[1], 103840, arena.limit_for(sides[0], sides[1]))
		var teams: ArenaTeams = world.teams
		var start := {}
		var last := {}
		var rose := []
		var bad_beaten := []
		for proxy in teams.proxies:
			start[proxy] = proxy.fighter_health()
			last[proxy] = start[proxy]
		while arena.running:
			await get_tree().physics_frame
			for proxy in teams.proxies:
				if not is_instance_valid(proxy):
					continue
				var now := proxy.fighter_health()
				if now > int(last[proxy]):
					rose.append("%s %d -> %d" % [proxy.fighter.name, last[proxy], now])
				last[proxy] = now
				var fighter := proxy.fighter
				var down := fighter is RaidSoldier and ((fighter as RaidSoldier).down or (fighter as RaidSoldier).returning)
				if (teams.is_beaten(fighter) or down) and now != 0:
					bad_beaten.append("%s at %d" % [fighter.name, now])
		_check(rose.is_empty(), "%s: no fighter's health goes back up %s" % [label, rose])
		_check(bad_beaten.is_empty(), "%s: a fighter is beaten or down only at health 0 %s" % [label, bad_beaten])
		var beaten := 0
		for proxy in teams.proxies:
			var lost := 0
			var stray := []
			for hit: Dictionary in proxy.hits:
				lost += int(hit["lost"])
				if int(hit["by_team"]) == proxy.team or int(hit["lost"]) > int(hit["amount"]) or int(hit["lost"]) < 0:
					stray.append(hit)
			var name := String(proxy.fighter.name)
			_check(stray.is_empty(), "%s: every hit on %s comes from the other team and costs at most its amount %s" % [label, name, stray])
			_check(lost == int(start[proxy]) - proxy.fighter_health(), "%s: %s lost %d health, and his %d hits cost %d" % [label, name, int(start[proxy]) - proxy.fighter_health(), proxy.hits.size(), lost])
			if teams.is_beaten(proxy.fighter):
				beaten += 1
		_check(beaten > 0 or float(arena.fight["elapsed"]) >= float(arena.fight["limit"]), "%s ends with someone beaten (%.1f s)" % [label, float(arena.fight["elapsed"])])
		arena.clear_fight()

## Every group pairing ends, and with a winner unless time ran out.
func _check_group_fights_end() -> void:
	for pairing in arena.all_pairings("group"):
		var result: Dictionary = await arena.run_fight(pairing[1], pairing[2], 0, arena.GROUP_LIMIT)
		_check(String(result["winner"]) in ["a", "b", "draw"], "%s against %s ends (%s after %.1f s)" % [ArenaRoster.display_name(result["a"]), ArenaRoster.display_name(result["b"]), result["winner"], result["seconds"]])
		_check(float(result["seconds"]) <= arena.GROUP_LIMIT + 0.1, "%s against %s ends by the time limit" % [result["a"], result["b"]])
		_check(world.teams.fighters.is_empty() and world.player == world.stand_in, "the deck is cleared after %s against %s" % [result["a"], result["b"]])

## Dvornik's Admins (KizaruAdmin) in the arena:
## - both on one team are partners with no Krešo; on opposite teams, or with
##   another teammate, each is alone;
## - Mladen's rule book (which he uses only with Zvonko standing) reacts to an
##   opponent's power, not to a teammate's;
## - an Admin made to sit down counts as beaten and the fight ends at once;
## - the Admins together against Donat and Davor, and Mladen next to Donat
##   (the party's side) against two Parrots, fight to a result, Mladen's seals
##   land on the other team, and a side that lost has its Admins sitting.
func _check_admins() -> void:
	arena.start_fight(["zvonko", "mladen"], ["luster"], 1, 1000.0)
	var admins := _admins()
	var zvonko: KizaruAdmin = admins.get("zvonko")
	var mladen: KizaruAdmin = admins.get("mladen")
	_check(zvonko != null and mladen != null, "both Admins spawn")
	if zvonko != null and mladen != null:
		_check(zvonko.partner == mladen and mladen.partner == zvonko and not zvonko.alone(), "two Admins on one team are partners")
		_check(not zvonko.kreso_point.is_finite() and zvonko.kreso == null, "with no Krešo on the deck")
		_check(world.teams.team_of(zvonko) == 1 and world.teams.team_of(mladen) == 1, "and fight for the team they were put on")
	var thrown := 0
	for i in 480:
		await get_tree().physics_frame
		if is_instance_valid(zvonko) and zvonko.clubs_in_hand < 2:
			thrown += 1
	_check(is_instance_valid(zvonko) and zvonko.kreso_hits == 0 and thrown > 0, "Zvonko throws with no Krešo on the deck and never bonks him (score %d, Krešo hits %d)" % [zvonko.score if is_instance_valid(zvonko) else -1, zvonko.kreso_hits if is_instance_valid(zvonko) else -1])
	arena.clear_fight()
	await get_tree().physics_frame
	arena.start_fight(["zvonko"], ["mladen"], 0, 1000.0)
	admins = _admins()
	_check(admins.size() == 2 and (admins["zvonko"] as KizaruAdmin).alone() and (admins["mladen"] as KizaruAdmin).alone(), "Admins on opposite teams each fight alone")
	arena.clear_fight()
	await get_tree().physics_frame
	arena.start_fight(["zvonko", "mladen", "donat"], ["opto"], 0, 1000.0)
	mladen = _admins().get("mladen")
	var donat: Node2D
	var opto: Node2D
	for entry in world.teams.fighters:
		if entry["id"] == "donat":
			donat = entry["node"]
		elif entry["id"] == "opto":
			opto = entry["node"]
	await get_tree().physics_frame
	donat.global_position = mladen.global_position + Vector2(20, 0)
	KizaruSeal.power_used(donat, "evade")
	_check(mladen.reads == 0 and not mladen.is_open(), "Mladen does not look up his teammate's power")
	opto.global_position = mladen.global_position + Vector2(40, 0)
	KizaruSeal.power_used(opto, "ring")
	_check(mladen.reads == 1 and mladen.power() == "read", "Mladen looks up an opponent's power")
	arena.clear_fight()
	await get_tree().physics_frame
	arena.start_fight(["zvonko"], ["davor"], 0, 1000.0)
	zvonko = _admins().get("zvonko")
	await get_tree().physics_frame
	zvonko.health = 1
	zvonko.take_damage(500, zvonko.global_position + Vector2(10, 0))
	var sat: Dictionary = await arena.fight_finished
	_check(zvonko.sitting and world.teams.is_beaten(zvonko), "a sitting Admin counts as beaten")
	_check(sat["winner"] == "b" and float(sat["seconds"]) < 1.0, "and the fight ends at once (%s after %.2f s)" % [sat["winner"], sat["seconds"]])
	arena.clear_fight()
	await get_tree().physics_frame
	for setup in [[["zvonko", "mladen"], ["donat", "davor"]], [["mladen", "donat"], ["luster", "puffa"]]]:
		arena.start_fight(setup[0], setup[1], 0, arena.PAIR_LIMIT)
		admins = _admins()
		var seals := {}
		var watch := func() -> void:
			for body in get_tree().get_nodes_in_group("kizaru_seal"):
				seals[body.get_parent().get_instance_id()] = world.teams.team_of(body.get_parent())
		get_tree().physics_frame.connect(watch)
		var result: Dictionary = await arena.fight_finished
		get_tree().physics_frame.disconnect(watch)
		var label := "%s against %s" % [ArenaRoster.display_name(result["a"]), ArenaRoster.display_name(result["b"])]
		_check(String(result["winner"]) in ["a", "b", "draw"] and float(result["seconds"]) <= arena.PAIR_LIMIT + 0.1, "%s ends (%s after %.1f s)" % [label, result["winner"], result["seconds"]])
		var mladen_now: KizaruAdmin = admins.get("mladen")
		var sealed_teams: Array = seals.values()
		_check(not sealed_teams.is_empty() and not sealed_teams.has(0), "%s: Mladen seals only the other team (%d bodies sealed, %d seals)" % [label, sealed_teams.size(), mladen_now.seals_landed if is_instance_valid(mladen_now) else -1])
		if result["winner"] == "b":
			for admin: KizaruAdmin in admins.values():
				_check(admin.sitting, "%s: the losing side's %s sits" % [label, admin.kind()])
		print("ADMINS: %s -> %s after %.1f s, health a %.2f b %.2f" % [label, result["winner"], result["seconds"], result["a_health"], result["b_health"]])
		arena.clear_fight()
		await get_tree().physics_frame

func _admins() -> Dictionary:
	var out := {}
	for entry in world.teams.fighters:
		if entry["node"] is KizaruAdmin:
			out[(entry["node"] as KizaruAdmin).kind()] = entry["node"]
	return out

## A three-entrant tournament (a four-place bracket), best of 1 with a 3 s game
## limit: seed 1 goes through his bye without a game, games still going at 3 s
## are drawn and played again, a match with more than three draws goes to the
## higher seed, the tournament ends with a champion, and the report is written.
func _check_tournament(data_home: String) -> void:
	var t := ArenaTournament.new(["pumpoo", "burrow", "pyjama"], "early", 7, 3.0)
	t.best_of = 1
	t.final_best_of = 1
	_check(t.bracket_size() == 4 and t.rounds.size() == 2, "three entrants make a four-place bracket of two rounds")
	var bye: Dictionary = t.rounds[0][0]
	_check(bool(bye["bye"]) and bye["winner"] == "pumpoo" and (bye["games"] as Array).is_empty(), "seed 1 goes through a bye without a game")
	_check(t.rounds[1][0]["a"] == "pumpoo", "the bye's winner waits in the final")
	_check(t.next_match() == t.rounds[0][1], "the first match to fight is seed 2 against seed 3")
	await arena.run_tournament(t)
	_check(t.champion() != "", "the tournament ends with a champion (%s)" % t.champion())
	var replayed := false
	for list: Array in t.rounds:
		for m: Dictionary in list:
			if int(m["draws"]) > 0 and (m["games"] as Array).size() > 1:
				replayed = true
			if int(m["draws"]) > t.max_draws:
				var higher := String(m["a"] if int(m["seed_a"]) < int(m["seed_b"]) else m["b"])
				_check(m["winner"] == higher, "after more than %d draws the higher seed goes through (%s)" % [t.max_draws, t.match_line(m)])
			_check(m["winner"] != "" or (m["a"] == "" and m["b"] == ""), "every match is decided (%s)" % t.match_line(m))
	_check(replayed, "a drawn game is played again")
	var directory := data_home.path_join("tournament_report")
	var report: String = arena.write_tournament(t, directory)
	_check(FileAccess.get_file_as_string(report).contains("**Champion: "), "the tournament report is written")
	_check(FileAccess.file_exists(directory.path_join("tournament_early.png")), "the bracket picture is drawn")

## Three pairs of STORY_PAIRS, best of 1 with a 20 s game limit, run to a
## champion pair, and the pairs report is written.
func _check_pairs_tournament(data_home: String) -> void:
	var t := ArenaTournament.new(["pumpoo+sandro", "luster+puffa", "pyjama+jumpsuit"], "now", 5, 20.0)
	t.best_of = 1
	t.final_best_of = 1
	_check(t.is_pairs() and ArenaTournament.label("mc:iron_sword+opto") == "MC & Opto", "pair entrants are named with both members (%s)" % ArenaTournament.label("mc:iron_sword+opto"))
	await arena.run_tournament(t)
	_check(t.champion() in t.entrants, "the pairs tournament ends with a champion pair (%s)" % t.champion())
	for list: Array in t.rounds:
		for m: Dictionary in list:
			_check(m["winner"] != "", "every pairs match is decided (%s)" % t.match_line(m))
	var seeded := ArenaTournament.seeded_pairs("now", ProjectSettings.globalize_path("res://reports/arena/arena_rankings.csv"))
	_check((seeded[0] as Array).size() == ArenaTournament.STORY_PAIRS.size() and "mc:iron_sword+opto" in seeded[0], "every story pair is seeded, the MC with the Iron Sword")
	var directory := data_home.path_join("tournament_report")
	var report: String = arena.write_tournament(t, directory)
	_check(report.ends_with("tournament_pairs_now.md") and FileAccess.get_file_as_string(report).contains("**Champion: "), "the pairs report is written")
	_check(FileAccess.file_exists(directory.path_join("tournament_pairs_now.png")), "the pairs bracket picture is drawn")

## The batch mode, run as its own process with two workers on the group
## pairings, writes the markdown report with the rankings and the CSV files.
func _check_batch_report(data_home: String) -> void:
	var directory := data_home.path_join("arena_report")
	var output := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "res://scenes/hacker_arena.tscn", "--",
		"--batch", "--rounds=1", "--only=group", "--jobs=2", "--report-dir=" + directory], output, true)
	_check(code == 0, "the batch run exits cleanly (code %d)" % code)
	var report := FileAccess.get_file_as_string(directory.path_join("arena_report.md"))
	_check(report.contains("## Group ranking") and report.contains("Purple Parrots") and report.contains("Lastans"), "the batch writes the markdown report with the group ranking")
	for file in ["arena_pairings.csv", "arena_rankings.csv", "arena_fights.csv"]:
		var text := FileAccess.get_file_as_string(directory.path_join(file))
		_check(text.count("\n") >= 2, "the batch writes %s" % file)
	_check(FileAccess.get_file_as_string(directory.path_join("arena_fights.csv")).count("\n") == 37, "the batch fights all thirty-six group pairings")

func _health(node: Node) -> int:
	if node is Player:
		return 0 if world.teams.mc_beaten else GameState.health
	if node is RaidSoldier:
		return (node as RaidSoldier).health
	if node is Enemy:
		return (node as Enemy).health
	return 0

func _wait_game_seconds(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FAIL: " + label)

func _finish() -> void:
	Engine.time_scale = 1.0
	print("hacker arena smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
