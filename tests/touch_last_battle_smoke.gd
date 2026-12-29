extends Node

## The last battle with BugBeard on the roof of the great silo of Touch (LastBattle, BugbeardLast):
## the way up, each part and move, losing, saves, the grain, Davor's Cut and the evening in the
## square. Then a simple player fights it. PART=story, moves, swarm, ending or fights runs one part;
## ROUNDS, SEED and SKILL (0 to 1, how often it reads a move) set the fights.

const Tunnels := preload("res://tests/touch_tunnels_smoke.gd")

var game: Node
var world: TouchWorld
var ui: GameUI
var checks := 0
var failures := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		push_error("touch_last_battle_smoke needs an isolated save directory.")
		get_tree().quit(1)
		return
	get_tree().create_timer(580.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		get_tree().quit(1))
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_flags()
	var part := OS.get_environment("PART")
	if part in ["", "story"]:
		await _story()
	if part in ["", "moves"]:
		await _moves()
	if part in ["", "swarm"]:
		await _swarm_moves()
	if part in ["", "ending"]:
		await _ending()
	if part in ["", "fights"]:
		await _fights()
	print("touch_last_battle_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

## Everything up to the wreck of the ship is done.
static func set_flags() -> void:
	Tunnels.set_flags()
	for id in [TouchWorld.REGROUP_FLAG, GrainTunnels.SILO_CLIMB_FLAG, GrainTunnels.SILO_DUEL_FLAG, ShipQuay.SHIP_FLAG] + GrainTunnels.GROUP_FLAGS.slice(1):
		if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
			GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	GameState.bugbeard_health = 3300
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS \
		+ GameData.SKAMP_THANKS_HEALTH + GameData.DAVOR_DRILL_HEALTH + GameState.PHOENIX_MC_HEALTH_BONUS
	GameState.restore_health()

func _go() -> void:
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(8)
	world = game.world

func _flag(id: String, on: bool) -> void:
	GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + id)
	if on:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func boss() -> BugbeardLast:
	return world.top.boss

func mc() -> Player:
	return world.player

func opto() -> OptoFighter:
	return world.party_opto

func donat() -> DonatFighter:
	return world.party_donat

## The roof with the flags of part `number` (0: before they meet, 4: the grain).
func _at_part(number: int) -> void:
	ui.cancel_scene()
	var flags := [LastBattle.UP_FLAG, LastBattle.MET_FLAG, LastBattle.ANGRY_FLAG, LastBattle.BARE_FLAG, LastBattle.GRAIN_FLAG]
	for i in flags.size():
		_flag(flags[i], i <= number)
	_flag(LastBattle.DONE_FLAG, false)
	GameState.touch_position = []
	await _go()

func _fight_part(number: int) -> void:
	await _at_part(number)
	await _talk_until(func() -> bool: return _on())

func _on() -> bool:
	return world.fight.fight == "last" and not world._scene_on and not world.fight._held

## Speaks the scene through and returns all that was said.
func _read() -> String:
	var told := ""
	for i in 120:
		if not ui.scene_playing():
			break
		told += String(ui._scene_lines[ui._scene_index]["speaker"]) + ": " + String(ui._scene_lines[ui._scene_index]["text"]) + "\n"
		ui.advance_scene()
		await _frames(1)
	return told

# ---------- the story ----------

func _story() -> void:
	await _go()
	_check(world.area == "quay" and world.spots["ship_back"].is_in_group("interactable"), "the wreck is the way up")
	world.use_spot("ship_back")
	await _until(func() -> bool: return ui.scene_playing(), 400)
	await _talk_through()
	await _until(func() -> bool: return world.area == "top" and ui.scene_playing(), 200)
	_check(world.area == "top" and ui.scene_playing() and world.location_title() == "THE GREAT SILO", "and it goes on up to the roof")
	_check(mc().visible and opto().visible and donat().visible and donat().is_physics_processing(), "all three are there")
	_check(world.party.playable(donat()) and world.has_flag(LastBattle.UP_FLAG), "Donat is back in the party")
	await _frames(30)
	await _shot("meet")
	await _reload(true)
	_check(world.area == "top" and ui.scene_playing() and world.top.reached() == 0, "a save there opens at the meeting")
	var told := await _read()
	_check(told.contains("I meant you") and told.contains("Yes?"), "they meet")
	await _until(func() -> bool: return _on())
	_check(_on() and boss().part == 1 and boss().health == 3300, "he starts with the health Donat left him: %d" % boss().health)
	_check(donat().order == "attack" and opto().order == "attack", "the others fight on their own")
	await _frames(60)
	await _shot("part_1")
	for index in [1, 2, 0]:
		world.party.select(index)
		await _frames(2)
		_check(world.party.controlled == index, "1, 2 and 3 change bodies: %d" % index)
	# Losing.
	GameState.damage_player(99999, true)
	await _until(func() -> bool: return ui.scene_playing())
	await _read()
	await _until(func() -> bool: return _on())
	_check(boss().part == 1 and boss().health == 3300 and GameState.health == GameState.max_health, "losing starts the part again")
	# Half.
	await _hurt_to(2100)
	_check(world.has_flag(LastBattle.ANGRY_FLAG) and ui.scene_playing() and boss().health == 2200, "at half of it the scene: %d" % boss().health)
	_check(GameState.health == GameState.max_health and donat().health == donat().max_health, "everybody is healed")
	told = await _read()
	_check(told.contains("That's HALF"), "he is angry")
	await _until(func() -> bool: return _on())
	_check(boss().part == 2 and boss().beard == "full", "part two")
	world.party.select(2)
	await _frames(3)
	await _reload(true)
	await _until(func() -> bool: return world.fight.fight == "last")
	_check(boss().part == 2 and boss().health == 2200 and mc().visible and GameState.health == GameState.max_health, "a save opens at the start of it")
	_check(GameState.max_health < 1000, "and nobody's health has doubled: %d" % GameState.max_health)
	GameState.damage_player(99999, true)
	await _until(func() -> bool: return ui.scene_playing())
	await _read()
	await _until(func() -> bool: return _on())
	_check(boss().part == 2 and boss().health == 2200, "losing here starts part two again")
	# A fifth.
	await _hurt_to(800)
	_check(world.has_flag(LastBattle.BARE_FLAG) and boss().health == 880, "at a fifth the beard goes: %d" % boss().health)
	await _frames(50)
	await _shot("beard_goes")
	await _read()
	await _until(func() -> bool: return _on())
	await _frames(300)
	_check(boss().part == 3 and boss().beard == "bare", "and it does not come back")
	var hp := boss().health
	boss().take_damage(40, boss().global_position + Vector2(20, 0))
	_check(boss().health < hp, "everything hits him")
	GameState.damage_player(99999, true)
	await _until(func() -> bool: return ui.scene_playing())
	await _read()
	await _until(func() -> bool: return _on())
	_check(boss().part == 3 and boss().health == 880, "losing here starts part three again")
	await _hurt_to(0)
	await _until(func() -> bool: return ui.scene_playing() and world.top.reached() == 4)
	_check(world.has_flag(LastBattle.GRAIN_FLAG) and not world.fight.running() and world._boss_picture != null, "then he sits down")
	for file in ["world/last_battle", "actors/bugbeard_last"]:
		var text := FileAccess.get_file_as_string("res://scripts/%s.gd" % file).to_lower()
		for word in ["killer", "execut"]:
			_check(not text.contains(word), "%s is not in %s" % [word, file])

## Hits him, in a Ground Trap's hold as far as he knows, until he is down to `health`.
func _hurt_to(health: int) -> void:
	boss().stop()
	boss()._set_beard("bare", 9.0)
	boss().take_damage(ceili((boss().health - health + 12) / BugbeardLast.BLOW_SHARE), boss().global_position + Vector2(20, 0))
	await _frames(3)

# ---------- the moves ----------

## He waits, everybody stands where they are told, and nothing is in the air.
func _calm(at: Vector2 = Vector2(110, 40)) -> void:
	boss().stop()
	boss()._attack_in = 999.0
	boss()._prey = mc()
	boss()._prey_left = 999.0
	boss()._set_beard("full")
	world.top._clear_floor()
	world.top._shelter_over()
	world.top._big_in = 999.0
	world.party.select(0)
	mc()._ground_cooldowns["ground_trap"] = 0.0
	mc().glitch_meter = mc().glitch_meter_max()
	mc()._invulnerability = 0.0
	GameState.restore_health()
	opto().cancel_cast()
	opto().end_shield()
	opto().shield_cooldown = 0.0
	await _frames(2)
	boss().global_position = world.top.middle() + Vector2(-90, 0)
	mc().global_position = world.top.middle() + at
	opto().revive(opto().max_health)
	donat().revive(donat().max_health)
	opto().fights = false
	donat().fights = false
	donat().read_chance = 0.0
	opto().place(world._walkable(world.top.middle() + Vector2(150, -30)))
	donat().place(world._walkable(world.top.middle() + Vector2(140, 70)))
	opto().hold_at(opto().global_position, "hold")
	donat().hold_at(donat().global_position, "hold")
	donat().cut_cooldown = 99.0
	boss().set_physics_process(true)
	await _frames(2)
	mc()._invulnerability = 0.0

## He starts a move, and no other after it.
func _do(which: String, target: Node2D) -> void:
	boss().begin_attack(which, target)
	boss()._attack_in = 999.0

func _moves() -> void:
	await _fight_part(2)
	var m := world.top.middle()
	# The trap.
	await _calm()
	var hp := boss().health
	boss().take_damage(50, mc().global_position)
	_check(boss().health == hp, "with the beard on he steps aside")
	await _calm()
	mc().glitch_ground("ground_trap", boss().global_position)
	await _frames(3)
	boss().take_damage(50, mc().global_position)
	_check(boss().health < hp - 10, "in a Ground Trap everything hits: %d" % (hp - boss().health))
	await _shot("trap")
	await _frames(int(BugbeardLast.HELD_SECONDS * 60.0) + 6)
	_check(not GroundGlitch.trapped(boss()), "for %.1f seconds" % BugbeardLast.HELD_SECONDS)
	# The growing cutlass.
	await _calm()
	mc().global_position = boss().global_position + Vector2(76, 0)
	_do("blows", mc())
	var reaches := []
	for i in 260:
		if boss().attack != "blows":
			break
		if boss()._gap_left <= 0.0 and (reaches.is_empty() or reaches[-1] != boss()._reach):
			reaches.append(boss()._reach)
			if reaches.size() == 2:
				_check(GameState.health == GameState.max_health, "the first stroke is too short for somebody at 76 px")
			await _frames(18)
			await _shot("blow_%d" % reaches.size())
		await _frames(1)
	_check(reaches == BugbeardLast.REACHES, "each stroke reaches further: %s" % str(reaches))
	_check(GameState.health < GameState.max_health, "and the last one gets there")
	# A thing.
	await _calm()
	var here := mc().global_position
	for kind in 3:
		_do("thing", mc())
		await _frames(56)
		await _shot("thing_%d" % kind)
		_check(GameState.health == GameState.max_health, "the shadow comes first")
		mc().global_position = here + Vector2(44, 0)
		await _frames(40)
		_check(GameState.health == GameState.max_health, "stepping off the shadow is enough")
		await _shot("thing_down_%d" % kind)
		mc().global_position = here
		await _frames(110)
	_check(boss().beard == "full", "it costs no beard")
	_do("thing", mc())
	await _frames(96)
	_check(GameState.health < GameState.max_health, "it hits who stays: %d" % (GameState.max_health - GameState.health))
	# The strip.
	await _calm()
	_do("strip", mc())
	_check(boss().beard == "thin", "the locusts for it come out of the beard")
	await _until(func() -> bool: return mc().damage_scale > 1.0, 200)
	_check(is_equal_approx(mc().damage_scale, BugbeardLast.STRIP_SCALE), "they chew: %.1f times the damage" % mc().damage_scale)
	await _frames(20)
	await _shot("strip")
	var shield := OptoFighter.OptoShield.new()
	shield.setup(mc().global_position, 40.0, 3.0)
	world.actors_root.add_child(shield)
	await _frames(3)
	_check(is_equal_approx(mc().damage_scale, 1.0), "the shield shakes them off")
	shield.queue_free()
	await _calm()
	_do("strip", donat())
	await _until(func() -> bool: return donat().damage_scale > 1.0, 200)
	_check(donat().damage_scale > 1.0, "Donat too")
	await _calm()
	_check(is_equal_approx(donat().damage_scale, 1.0), "and it ends with the fight")
	# The net.
	await _calm(Vector2(60, 90))
	_do("net", mc())
	var net := boss().net
	await _frames(1)
	_check(net.places.size() >= 5 and net.lines.size() >= net.places.size() - 1, "small locusts and their lines: %d, %d" % [net.places.size(), net.lines.size()])
	await _frames(26)
	await _shot("net_fly")
	await _until(func() -> bool: return net.t > 1.2, 200)
	await _shot("net_lines")
	var line := net.lines[0]
	var on := net.places[line.x].lerp(net.places[line.y], 0.5)
	mc().global_position = on
	await _frames(3)
	_check(GameState.health == GameState.max_health and not net.live(), "the thin lines do nothing yet")
	await _until(func() -> bool: return net.live(), 200)
	await _frames(3)
	_check(GameState.health < GameState.max_health and net.holds(mc()), "then they burn: %d" % (GameState.max_health - GameState.health))
	await _shot("net_live")
	mc().global_position = on + Vector2(20, 20)
	await _frames(2)
	_check(mc().global_position.distance_to(on) < 1.0, "and hold")
	await _until(func() -> bool: return not net.holds(mc()), 200)
	# Beating a locust, with the MC's own weapon.
	mc().global_position = net.places[line.x] + Vector2(-16, 2)
	mc()._invulnerability = 9.0
	var before := net.lines.size()
	for i in 90:
		world.face_actor(mc(), Vector2.RIGHT)
		mc().facing = Vector2.RIGHT
		mc()._attack(null)
		await _frames(1)
		if net.lines.size() < before:
			break
	_check(net.lines.size() < before and not net.standing(line.x), "the MC's weapon beats a locust and its lines go out: %d to %d" % [before, net.lines.size()])
	await _shot("net_cut")
	before = net.lines.size()
	for i in net.places.size():
		if net.standing(i) and not net.joined(i).is_empty():
			donat().place(net.places[i] + Vector2(-20, 0))
			donat().facing = Vector2.RIGHT
			donat()._slash(20)
			break
	_check(net.lines.size() < before, "so does Donat's sword")
	# The ride.
	await _calm(Vector2(60, 90))
	_do("net", mc())
	net = boss().net
	await _until(func() -> bool: return net.live(), 300)
	var first := net.nearest(boss().global_position)
	boss().global_position = net.places[first]
	var goal := -1
	for i in net.places.size():
		if i != first and not net.joined(first).has(i) and (goal < 0 or net.places[i].distance_to(net.places[first]) > net.places[goal].distance_to(net.places[first])):
			goal = i
	mc().global_position = world._walkable(net.places[goal] + Vector2(0, 20))
	mc()._invulnerability = 9.0
	var route := boss()._route(mc())
	_check(route.size() >= 2 and route[-1] == goal, "there is a way along the lines: %s" % str(route))
	_do("ride", mc())
	await _frames(34)
	await _shot("ride")
	_check(not boss().visible and boss().attack == "ride", "he goes into them")
	await _until(func() -> bool: return boss().attack != "ride", 400)
	_check(boss().visible and boss().global_position.distance_to(net.places[goal]) < 20.0 and boss().attack == "blows", "and comes out at the other end with a blow")
	await _calm(Vector2(60, 90))
	_do("net", mc())
	net = boss().net
	await _until(func() -> bool: return net.live(), 300)
	first = net.nearest(boss().global_position)
	boss().global_position = net.places[first]
	mc().global_position = world._walkable(net.places[goal if goal < net.places.size() and goal != first else (first + 1) % net.places.size()] + Vector2(0, 20))
	route = boss()._route(mc())
	if route.size() >= 2:
		_do("ride", mc())
		await _frames(10)
		net.locusts[route[-1]].take_damage(1)
		await _until(func() -> bool: return boss().attack != "ride", 400)
		_check(boss().visible and boss().attack == "" and boss()._attack_in > 1.5, "a locust beaten on his way throws him out, dizzy")

func _swarm_moves() -> void:
	await _fight_part(2)
	# The plague, as the MC: Opto comes.
	await _calm()
	opto().fights = true
	# He is right beside BugBeard, who is in reach of the boat hook.
	opto().place(boss().global_position + Vector2(-16, 0))
	_do("plague", mc())
	_check(world.top._sheltering and boss().attack == "plague", "the swarm is coming")
	for i in 5:
		await _frames(20)
		if OS.has_environment("TRACE"):
			print("opto %s of %s to %s, donat %s, mc %s, shield %s cast %s cd %.1f" % [opto().global_position, opto().order, opto().hold_point, donat().global_position, mc().global_position, opto().shield_up(), opto().casting, opto().shield_cooldown])
	await _shot("plague_warn")
	await _until(func() -> bool: return boss().beard == "bare", 200)
	if OS.has_environment("TRACE"):
		print("opto %s of %s to %s, donat %s, mc %s, shield %s cast %s cd %.1f" % [opto().global_position, opto().order, opto().hold_point, donat().global_position, mc().global_position, opto().shield_up(), opto().casting, opto().shield_cooldown])
	_check(opto().shield_up() and opto().moving_shield.covers(mc().global_position) and opto().moving_shield.covers(donat().global_position), "Opto has come with the shield, and everybody is in it")
	await _frames(60)
	await _shot("plague")
	await _until(func() -> bool: return boss().attack != "plague", 400)
	_check(GameState.health == GameState.max_health and donat().health == donat().max_health, "nobody is bitten in it")
	await _frames(2)
	_check(boss().beard == "bare" and not world.top._sheltering and boss()._beard_in > 5.0, "his chin is bare for %.1f s" % boss()._beard_in)
	# As Opto, without a shield.
	await _calm()
	world.party.select(2)
	_do("plague", mc())
	await _until(func() -> bool: return boss().attack != "plague", 600)
	_check(not opto().shield_up() and opto().health < opto().max_health and GameState.health < GameState.max_health, "as Opto the player has to raise it: MC -%d, Opto -%d" % [GameState.max_health - GameState.health, opto().max_health - opto().health])
	_check(mc().global_position.distance_to(opto().global_position) < 40.0, "but the others come to Opto")
	await _calm()
	opto().knock_down()
	_check(not boss()._shield_will_be_ready(), "he does not call it when Opto is down")
	# The big ones.
	await _calm()
	world.top._big_in = 0.0
	await _frames(110)
	await _shot("big_one")
	_check(world.fight.standing() == 2, "a big locust climbs over the wall")
	# The last part.
	await _fight_part(3)
	await _calm()
	boss()._set_beard("bare")
	mc().global_position = boss().global_position + Vector2(60, 0)
	_do("blows", mc())
	await _frames(120)
	await _shot("last_blows")
	_check(boss()._strokes == 4 and boss().beard == "bare", "four strokes and no beard")

# ---------- the end ----------

func _ending() -> void:
	await _at_part(4)
	_check(world.area == "top" and ui.scene_playing() and not world.fight.running(), "a save opens at the grain")
	await _frames(30)
	await _shot("beaten")
	var told := await _read()
	_check(told.contains("GROW") and is_instance_valid(world.top.grain), "he enlarges the grain")
	await _frames(30)
	await _shot("grain_0")
	await _frames(100)
	await _shot("grain_1")
	await _frames(120)
	await _shot("grain_2")
	await _until(func() -> bool: return ui.scene_playing(), 600)
	await _shot("offer")
	told = await _read()
	_check(told.contains("mug") and told.contains("That's the no"), "he makes his offer")
	await _until(func() -> bool: return world.top._cutting, 100)
	await _frames(3)
	_check(world.party.controlled == 1 and not world.party.select(0) and not world.party.select(2), "the player is Donat, and only Donat")
	_check(world.tiled_loader.get_walk_path(donat().global_position, mc().global_position).size() == 0, "no way round the grain")
	await _shot("cut_ready")
	var man := world.top.captain
	donat().place(man.position + Vector2(24, 2))
	donat().facing = Vector2.LEFT
	await _frames(2)
	donat()._cooldown = 0.0
	donat()._strike(null)
	await _frames(3)
	_check(not man.over and man._word != null, "an ordinary blow does not end it")
	await _shot("not_that")
	var key := InputEventKey.new()
	key.keycode = KEY_K
	key.physical_keycode = KEY_K
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(4)
	_check(man.over, "Davor's Cut does, with K")
	await _shot("last_cut")
	await _until(func() -> bool: return ui.scene_playing(), 200)
	await _shot("death")
	told = await _read()
	_check(told.contains("The harbour"), "what comes after the whale")
	await _until(func() -> bool: return world.area == "touch" and ui.scene_playing(), 200)
	_check(world.top.done() and donat().visible and opto().visible and mc().visible, "the evening in the square")
	await _frames(20)
	await _shot("town")
	told = await _read()
	_check(told.contains("bread for years") and told.contains("clown") and told.contains("tiger") and told.contains("torches") and told.contains("To be continued"), "bread, and Hank, Raja and Žeravica")
	await _reload()
	_check(world.area == "touch" and not ui.scene_playing() and world.top.done() and world.party.playable(donat()) and world.party.playable(opto()), "a save afterwards opens in the town, all three together")
	_check(world.story_status_text().contains("free"), "with a new task text")
	await _frames(10)
	world.talk_to("baker")
	_check(ui.scene_playing() and String(ui._scene_lines[0]["text"]).contains("rolls"), "the people have new things to say")
	await _talk_through()
	world.enter("touch", "touch_davor_home_at")
	await _frames(20)
	_check(not ui.scene_playing(), "the way to Davor's house is open")
	await _shot("silo_after")
	mc().global_position = world._walkable(world.marker("touch_rect_origin") + Vector2(960, 500) * TouchWorld.K)
	await _frames(4)
	_check(ui.scene_playing(), "the harbour is not")
	await _talk_through()

# ---------- the fight, played ----------

## A player with the keys of the game. `skill` is how often they read a move in time.
func _fights() -> void:
	var rounds := int(OS.get_environment("ROUNDS")) if OS.has_environment("ROUNDS") else 1
	var skill := float(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 0.6
	var wins := 0
	for i in rounds:
		seed(400 + i + int(OS.get_environment("SEED")))
		rng.seed = 100 + i + int(OS.get_environment("SEED"))
		await _fight_part(1)
		boss()._rng.seed = 900 + i
		var frames := 0
		var lost := 0
		var parts := {1: 0, 2: 0, 3: 0}
		var used := {}
		var low := {1: 9999, 2: 9999, 3: 9999}
		var downs := 0
		var were_down := {}
		var sees := false
		var last_attack := ""
		var was := ""
		var strokes := -1
		var taken := {"trap": 0, "bare": 0, "cut": 0}
		var before := 0
		var hurt := {}
		var health := 0
		while frames < 36000 and world.top.reached() < 4:
			await _frames(1)
			if not _on():
				_keys(Vector2.ZERO)
				if ui.scene_playing():
					if String(ui._scene_lines[0]["text"]) in LastBattle.LOST_LINES.map(func(lines: Array) -> String: return lines[0][1]) and ui._scene_index == 0:
						lost += 1
					ui.advance_scene()
				continue
			frames += 1
			var b := boss()
			parts[b.part] += 1
			if b.health < before:
				taken["trap" if GroundGlitch.trapped(b) else "bare" if b.beard == "bare" else "cut"] += before - b.health
			before = b.health
			if GameState.health < health:
				var by := b.attack if b.attack != "" else "after " + b._last
				hurt[by] = hurt.get(by, 0) + health - GameState.health
				if OS.has_environment("TRACE"):
					var o := opto()
					print("%d: part %d, MC %d (-%d) by %s, beard %s | opto %d px order %s cast %s cooldown %.1f shield %s down %s left %.1f shapes %s" % [frames, b.part, GameState.health, health - GameState.health, by, b.beard, o.global_position.distance_to(mc().global_position), o.order, o.casting, o.shield_cooldown, o.shield_up(), o.down, b.plague_left(), o.shapes.available if o.shapes != null else -1])
			health = GameState.health
			low[b.part] = mini(low[b.part], GameState.health)
			for body in [opto(), donat()]:
				if body.down and not were_down.get(body, false):
					downs += 1
				were_down[body] = body.down
			if b._last != last_attack or b.attack != was or b._blows_left != strokes:
				if b._last != last_attack or b.attack != was and b.attack != "":
					used[b._last] = used.get(b._last, 0) + 1
				last_attack = b._last
				was = b.attack
				strokes = b._blows_left
				sees = rng.randf() < skill
			await _bot_step(b, sees, skill, frames)
			if frames in [600, 3000, 6000] and i == 0:
				await _shot("play_%d" % frames)
		_keys(Vector2.ZERO)
		var done := world.top.reached() >= 4
		wins += 1 if done and lost == 0 else 0
		print("round %d: %s in %.0f s (%.0f + %.0f + %.0f), lost %d times, MC lowest %d/%d/%d of %d, companions down %d times, damage %s, moves %s, MC hurt in %s" % [i + 1, "won" if done else "not finished", frames / 60.0, parts[1] / 60.0, parts[2] / 60.0, parts[3] / 60.0, lost, low[1], low[2], low[3], GameState.max_health, downs, str(taken), str(used), str(hurt)])
		_check(done, "the fight can be won")
	print("won %d of %d without losing once, at skill %.1f" % [wins, rounds, skill])

## Mostly as the MC: runs from rings and strokes, traps him, hits when it counts, beats the net's
## locusts, and stays with Opto in the plague. Now and then it is Donat for the Cut.
func _bot_step(b: BugbeardLast, sees: bool, skill: float, frames: int) -> void:
	var me := world.controlled_actor()
	if frames % 60 == 0:
		if world.party.controlled == 0:
			if world.party.player_order != "attack":
				world.party.player_order = "attack"
		for body: RaidSoldier in [opto(), donat()]:
			if not body.controlled and body.order == "follow" and not world.top._sheltering:
				body.set_order("attack")
	if b.attack == "plague" and world.top._sheltering:
		_keys(Vector2.ZERO)
		return
	for node: Node2D in get_tree().get_nodes_in_group(LocustShip.STEP_OUT):
		var off := me.global_position - node.global_position
		if off.length() < float(node.get("danger_radius")) + 6.0 and rng.randf() < 0.1 + skill:
			_keys(off.normalized() if off.length() > 1.0 else Vector2.DOWN)
			return
	if b.attack == "blows" and sees and SlashArc.hits(b.global_position, b._facing, b._reach + 8.0, me.global_position):
		# Behind him, or out of reach.
		var off := me.global_position - b.global_position
		var side := b._facing.orthogonal() * (1.0 if off.dot(b._facing.orthogonal()) >= 0.0 else -1.0)
		if b._warn_left < 0.12 and mc().is_ancestor_of(me) == false and me == mc() and mc().glitch_meter > 30.0:
			mc().glitch_evade()
		_keys((side - b._facing * 0.8 if off.length() < 40.0 else off).normalized())
		return
	var goal: Node2D = b
	var open := b.beard == "bare" or GroundGlitch.trapped(b)
	if me == mc() and not open and b.visible and mc()._ground_cooldowns["ground_trap"] <= 0.0 and mc().glitch_meter > 40.0 and mc().global_position.distance_to(b.global_position) < 90.0 and rng.randf() < 0.03 * skill:
		mc().glitch_ground("ground_trap", b.global_position)
	if is_instance_valid(b.net) and b.net.live() and rng.randf() < 0.9:
		var best := INF
		for n in b.net.locusts.size():
			if b.net.standing(n) and b.net.places[n].distance_to(me.global_position) < best:
				best = b.net.places[n].distance_to(me.global_position)
				goal = b.net.locusts[n]
	elif not open:
		var foe := world.fight.nearest_hostile(me.global_position, 90.0)
		if foe != null and foe != b and not (foe is BigLocust and ((foe as BigLocust).airborne() or not (foe as BigLocust).open_to_blades())):
			goal = foe
	if not goal.visible:
		_keys(Vector2.ZERO)
		return
	var to := goal.global_position - me.global_position
	if to.length() < 23.0:
		me.set("facing", to.normalized())
		if me == mc():
			world.face_actor(mc(), to)
			if frames % 22 == 0:
				mc()._attack(goal if goal is Enemy else null)
		_keys(Vector2.ZERO)
	else:
		_keys(_way(me, goal.global_position))

func _way(body: Node2D, to: Vector2) -> Vector2:
	var path := world.tiled_loader.get_walk_path(body.global_position, world._walkable(to))
	return ((path[mini(2, path.size() - 1)] if path.size() > 1 else to) - body.global_position).normalized()

func _keys(way: Vector2) -> void:
	for pair in [["move_left", way.x < -0.35], ["move_right", way.x > 0.35], ["move_up", way.y < -0.35], ["move_down", way.y > 0.35]]:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])

# ---------- helpers ----------

func _reload(in_scene: bool = false) -> void:
	ui.cancel_scene()
	if in_scene:
		world.capture_player_position()
		GameState.save_game(false)
	else:
		world._save()
	game._load_saved_game()
	await _frames(6)
	world = game.world as TouchWorld

func _talk_through() -> void:
	for i in 80:
		if not ui.scene_playing():
			break
		ui.advance_scene()
		await _frames(1)
	await _frames(2)

func _talk_until(done: Callable) -> void:
	for i in 1200:
		if done.call():
			return
		if ui.scene_playing():
			ui.advance_scene()
		await _frames(1)

func _until(done: Callable, frames: int = 400) -> void:
	for i in frames:
		if done.call():
			return
		await _frames(1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func _shot(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://last_%s.png" % id)

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)
