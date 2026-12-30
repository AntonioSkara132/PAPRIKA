extends Node

## BugBeard's ship on the quay of Touch (ShipQuay, LocustShip, BigLocust): the radio scene, saves,
## stamps, traps and the Hammer, bite, gust, jumps, the three locusts, losing and the crash. Then a
## simple player fights it. SHIP=story, rules, locusts or fights runs one part; ROUNDS, SEED and SKILL
## (0 to 1, how often it reads a move) set the fights.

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
		push_error("touch_ship_smoke needs an isolated save directory.")
		get_tree().quit(1)
		return
	get_tree().create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		get_tree().quit(1))
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Tunnels.set_flags()
	for id in [TouchWorld.REGROUP_FLAG, GrainTunnels.SILO_CLIMB_FLAG, GrainTunnels.SILO_DUEL_FLAG] + GrainTunnels.GROUP_FLAGS.slice(1):
		_flag(id, true)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS \
		+ GameData.SKAMP_THANKS_HEALTH + GameData.DAVOR_DRILL_HEALTH + GameState.PHOENIX_MC_HEALTH_BONUS
	GameState.restore_health()
	var part := OS.get_environment("SHIP")
	if part in ["", "story"]:
		await _story()
	if part in ["", "rules"]:
		await _rules()
	if part in ["", "locusts"]:
		await _locusts()
	if part in ["", "fights"]:
		await _fights()
	print("touch_ship_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _go() -> void:
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(8)
	world = game.world

func _flag(id: String, on: bool) -> void:
	GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + id)
	if on:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func ship() -> LocustShip:
	return world.quay.ship

func mc() -> Player:
	return world.player

func opto() -> OptoFighter:
	return world.party_opto

func _start_fight() -> void:
	ui.cancel_scene()
	for id in [ShipQuay.SHIP_FLAG, LastBattle.UP_FLAG]:
		_flag(id, false)
	GameState.touch_position = []
	await _go()
	await _talk_until(func() -> bool: return world.fight.fight == "ship" and not world._scene_on)

# ---------- the story ----------

func _story() -> void:
	await _go()
	_check(world.area == "quay" and ui.scene_playing() and world.location_title() == "THE HARBOUR QUAY", "after the tunnels the story is on the quay")
	_check(mc().visible and opto().visible and not world.party_donat.visible, "the MC and Opto, without Donat")
	_check(ship() != null and ship().state == "asleep", "the ship lies still")
	await _shot("asleep")
	var told := ""
	var woke_early := false
	for i in 1200:
		if world.fight.running():
			break
		if ui.scene_playing():
			told += String(ui._scene_lines[ui._scene_index]["speaker"]) + ": " + String(ui._scene_lines[ui._scene_index]["text"]) + "\n"
			if String(ui._scene_lines[ui._scene_index]["speaker"]) == "BugBeard" and told.count("BugBeard:") == 1:
				await _frames(40)
				await _shot("radio")
			if ship().state != "asleep" and not told.contains("Waking her up"):
				woke_early = true
			if String(ui._scene_lines[ui._scene_index]["speaker"]) == "The ship" and not told.contains("standing up"):
				await _frames(80)
				await _shot("wake")
			ui.advance_scene()
		await _frames(1)
	_check(told.contains("Captain to the ship") and told.contains("Deckhand") and not woke_early, "BugBeard has it started by radio")
	_check(world.fight.fight == "ship" and world.fight.open and ship().state == "stand", "then the fight")
	_check(world.story_status_text().contains("0 of 3"), "the task counts the knees")
	await _frames(30)
	await _shot("start")
	await _reload(true)
	_check(world.area == "quay" and not world.fight.running() and ui.scene_playing() and ship().state == "asleep", "a save in the fight opens before it")
	# Losing keeps the broken knees.
	await _start_fight()
	ship()._break(ship().legs[1])
	ship().knee_broken.emit(1)
	GameState.damage_player(9999, true)
	await _until(func() -> bool: return ui.scene_playing())
	_check(ui.scene_playing(), "losing is said")
	await _talk_until(func() -> bool: return world.fight.fight == "ship" and not world._scene_on and world.fight._held == false)
	_check(world.quay.knees == 1 and ship().broken == 1 and GameState.health == GameState.max_health and ship().spot == 0, "and the fight starts again with the knee still broken")
	await _frames(4)
	await _shot("one_knee")
	# The crash.
	ship()._break(ship().legs[5])
	ship()._break(ship().legs[0])
	ship().knee_broken.emit(3)
	await _frames(70)
	await _shot("falling")
	await _until(func() -> bool: return world.has_flag(ShipQuay.SHIP_FLAG), 300)
	_check(world.has_flag(ShipQuay.SHIP_FLAG) and ship().state == "crashed" and not world.fight.running(), "after the third knee it falls into the silo")
	mc().global_position = world._walkable(world.quay.at("tail"))
	await _frames(20)
	await _shot("crash")
	await _talk_through()
	_check(world.tiled_loader.is_walkable_position(mc().global_position) and world.spots["ship_back"].visible, "the way up is open")
	await _reload()
	_check(world.area == "quay" and ship().state == "crashed" and not ui.scene_playing() and world.spots["ship_back"].is_in_group("interactable"), "a save there opens beside the wreck")
	world.use_spot("ship_back")
	await _frames(75)
	await _shot("run_up")
	await _until(func() -> bool: return ui.scene_playing(), 300)
	_check(ui.scene_playing(), "they run up its back")
	await _talk_through()
	await _until(func() -> bool: return world.area == "top" and ui.scene_playing(), 300)
	_check(world.area == "top" and mc().visible and opto().visible and ui.scene_playing(), "it leads to BugBeard on the broken roof")
	for file in ["world/ship_quay", "actors/locust_ship", "actors/big_locust"]:
		var text := FileAccess.get_file_as_string("res://scripts/%s.gd" % file).to_lower()
		for word in ["killer", "execut"]:
			_check(not text.contains(word), "%s is not in %s" % [word, file])

# ---------- the ship's rules ----------

## The ship waits, nobody else is about, and the two stand apart south of it.
func _calm() -> void:
	for foe in world.fight.foes:
		if is_instance_valid(foe):
			foe.queue_free()
	world.fight.foes.clear()
	world.quay._clear_effects()
	ship()._cancel_action()
	ship()._next_in = 999.0
	ship()._gust_in = 999.0
	ship()._lonely = -999.0
	ship()._set_solid(false)
	ship().position = ship().spots[0]
	ship().spot = 0
	ship().dir = 1.0
	ship()._set_solid(true)
	for leg in ship().legs:
		if leg.mode != "broken":
			leg.set_mode("rest")
			leg.foot = ship().place(leg.home)
			leg.lift = 0.0
	world.party.select(0)
	mc()._ground_cooldowns["ground_trap"] = 0.0
	mc().glitch_meter = mc().glitch_meter_max()
	mc()._invulnerability = 0.0
	GameState.restore_health()
	opto().revive(opto().max_health)
	opto().hold_at(ship().place(Vector2(250, 120)), "hold")
	opto().global_position = world._walkable(ship().place(Vector2(250, 120)))
	mc().global_position = world._walkable(ship().place(Vector2(-30, 140)))
	await _frames(3)

func _stamp_at(at: Vector2) -> LocustShip.Leg:
	mc().global_position = at
	await _frames(1)
	ship().target = mc()
	ship()._stamps_left = 1
	ship()._begin_stamp()
	return ship()._leg

func _rules() -> void:
	await _start_fight()
	_check(world.fight.standing() == LocustShip.WAVES[0].size(), "three locusts come out first")
	await _calm()
	# A stamp: a ring first, then the foot. Stepping off it is enough.
	var here := mc().global_position
	var leg: LocustShip.Leg = await _stamp_at(here)
	_check(leg != null and leg.mode == "aim", "a foot comes up")
	await _frames(40)
	_check(is_instance_valid(ship()._ring) and ship()._ring.position.distance_to(here) < 4.0 and GameState.health == GameState.max_health, "the ring shows where it will come down")
	await _shot("ring")
	await _until(func() -> bool: return leg.mode == "planted", 120)
	_check(GameState.health < GameState.max_health, "it hits who stays: %d of %d" % [GameState.max_health - GameState.health, GameState.max_health])
	await _shot("stamp")
	await _calm()
	leg = await _stamp_at(here)
	await _frames(40)
	mc().global_position += Vector2(40, 0)
	await _until(func() -> bool: return leg.mode == "planted", 120)
	_check(GameState.health == GameState.max_health, "and not who steps off")
	# The Hammer on a foot nothing holds.
	world.party.select(2)
	_check(OptoFighter.Shapes.knows("hammer"), "Opto knows the Hammer")
	opto().global_position = leg.foot + Vector2(0, 38)
	opto().facing = Vector2.UP
	await _frames(1)
	_check(opto().shapes.cast("hammer", Vector2.UP) and leg.mode == "back" and ship().broken == 0, "a foot that is not held lifts away from the Hammer")
	# A trap under a foot that only stands there.
	await _calm()
	leg = ship().legs[4]
	mc().glitch_ground("ground_trap", leg.foot)
	await _frames(3)
	_check(leg.mode == "back" and ship().held_leg() == null, "a standing foot steps out of a trap")
	# The trap on the ring holds it, and then the knee breaks.
	await _calm()
	here = world._walkable(ship().place(Vector2(-10, 130)))
	leg = await _stamp_at(here)
	await _frames(40)
	_check(mc().glitch_ground("ground_trap", ship()._ring.position), "the trap goes on the ring")
	mc().global_position += Vector2(40, 10)
	await _until(func() -> bool: return leg.mode == "held", 120)
	_check(leg.mode == "held" and is_instance_valid(leg.trap) and leg.trap._left > 4.0, "the foot is held, and the trap lasts as long")
	await _frames(100)
	_check(leg.mode == "held", "long enough to change to Opto")
	await _shot("held")
	world.party.select(2)
	opto().global_position = leg.foot + Vector2(20, 26)
	await _frames(20)
	var way := (ship().place(ship().knee_of(leg)).lerp(leg.foot, 0.5) - opto().global_position).normalized()
	opto().facing = way
	_check(opto().shapes.cast("hammer", way), "the Hammer")
	_check(leg.blows == 1 and leg.mode == "held", "does not break it with one blow")
	for i in LocustShip.KNEE_BLOWS[0] - 1:
		await _frames(32)
		if i == 0:
			await _shot("dented")
		opto().facing = way
		opto().shapes.cast("hammer", way)
	_check(ship().broken == 1 and leg.mode == "broken" and ship().state == "up", "breaks the knee, and the ship jumps")
	await _frames(6)
	await _shot("broken")
	await _until(func() -> bool: return ship().state == "air" and ship().state_t > 0.5, 200)
	_check(ship().hull_rect().size == LocustShip.HULL.size, "its shadow is on the next place")
	mc().global_position = ship().position + Vector2(20, 4)
	mc()._invulnerability = 0.0
	world.party.select(0)
	await _frames(2)
	await _shot("shadow")
	var hp := GameState.health
	await _until(func() -> bool: return ship().state == "stand", 200)
	_check(GameState.health < hp and not ship().hull_rect().has_point(mc().global_position), "it lands on who stays, and pushes them out")
	_check(world.fight.standing() == LocustShip.WAVES[1].size() and not world.tiled_loader.is_walkable_position(ship().position), "more locusts, and the hull is in the way")
	await _frames(70)
	await _shot("wave_2")
	# The bite.
	await _calm()
	mc().global_position = ship().place(LocustShip.JAWS + Vector2(-20, 0))
	await _frames(1)
	hp = GameState.health
	ship()._begin_bite()
	await _frames(20)
	await _shot("bite")
	_check(GameState.health == hp, "the bite is shown first")
	await _frames(20)
	_check(GameState.health < hp, "and then bites")
	# The gust.
	await _calm()
	here = mc().global_position
	ship()._begin_gust()
	await _frames(130)
	var blown := mc().global_position.distance_to(here)
	_check(blown > 50.0, "the sails blow people away: %d" % blown)
	await _calm()
	mc().global_position = here
	GroundGlitch.wall(world.actors_root, here, Vector2.UP, world.tiled_loader, mc(), 9.0)
	ship()._begin_gust()
	await _frames(100)
	await _shot("gust_wall")
	await _frames(30)
	_check(mc().global_position.distance_to(here) < 8.0, "but not behind a Ground Wall")
	# The edge of the quay stops people.
	await _calm()
	var edge := Vector2.INF
	for i in 40:
		var spot := ship().place(Vector2(60 + i * 8, 130))
		if world.tiled_loader.is_walkable_position(spot):
			edge = spot
		else:
			break
	mc().global_position = edge
	ship()._begin_gust()
	await _frames(130)
	print("edge ", edge, " blown to ", mc().global_position, "; water walkable: ", world.tiled_loader.is_walkable_position(ship().place(Vector2(250, 120))), " Opto put at ", world._walkable(ship().place(Vector2(250, 120))))
	_check(world.tiled_loader.is_walkable_position(mc().global_position), "nobody is blown into the water")
	# Nobody in reach: it comes after them.
	await _calm()
	for i in 6:
		await _frames(1)
	ship()._next_in = 0.0
	ship()._bored = 99.0
	mc().global_position = world._walkable(world.quay.at("west"))
	opto().global_position = mc().global_position + Vector2(20, 0)
	await _until(func() -> bool: return ship().state != "stand", 200)
	_check(ship().state == "up", "when nobody is in reach it jumps after them")
	world.quay.lost()
	await _talk_through()

# ---------- the three locusts ----------

func _put(kind: String, at: Vector2) -> BigLocust:
	var locust := BigLocust.create(kind, world._walkable(at), 900 + randi() % 100000)
	world._add_boss(locust)
	return locust

func _locusts() -> void:
	await _start_fight()
	await _calm()
	var here := mc().global_position
	var jumper := _put("touch_jumper", here + Vector2(-110, 20))
	await _until(func() -> bool: return jumper.move == "air", 200)
	await _frames(20)
	await _shot("jumper")
	var health := jumper.health
	jumper.take_damage(30, here)
	_check(jumper.move == "air" and jumper.health == health and GameState.health == GameState.max_health, "nothing hits a jumper in the air")
	await _until(func() -> bool: return jumper.move == "rest", 100)
	_check(GameState.health < GameState.max_health, "it lands on who stays")
	jumper.take_damage(30, here)
	_check(jumper.health == health - 30, "and can be hit on the ground")
	await _calm()
	var shell := _put("touch_shellback", here + Vector2(70, 10))
	await _frames(2)
	shell.take_damage(40, here)
	_check(shell.health == shell.max_health, "blades slide off a shellback")
	await _shot("shell")
	mc().glitch_ground("ground_trap", shell.global_position)
	await _frames(3)
	shell.take_damage(20, here)
	_check(shell.health == shell.max_health - 20, "but not when it is held")
	await _calm()
	shell = _put("touch_shellback", here + Vector2(50, 0))
	await _frames(2)
	GroundGlitch.wave(world.actors_root, here, Vector2.RIGHT, 20, mc())
	await _frames(30)
	_check(shell.health == shell.max_health - 20 and shell._tipped > 0.0, "a Ground Wave tips it over")
	await _shot("tipped")
	await _calm()
	shell = _put("touch_shellback", here + Vector2(60, 10))
	world.party.select(2)
	opto().global_position = shell.global_position + Vector2(-38, 0)
	await _frames(2)
	opto().shapes.cast("hammer", Vector2.RIGHT)
	_check(shell.cracked and shell.health < shell.max_health, "the Hammer cracks it")
	var left := shell.health
	shell.take_damage(5, here)
	_check(shell.health == left - 5, "for good")
	await _frames(20)
	await _shot("cracked")
	await _calm()
	var spitter := _put("touch_spitter", here + Vector2(-140, 10))
	spitter._wait = 0.0
	await _until(func() -> bool: return _puddles() > 0, 240)
	_check(_puddles() == 1, "a spitter leaves a puddle")
	var hp := GameState.health
	mc()._invulnerability = 0.0
	mc().global_position = here
	spitter._wait = 99.0
	await _frames(60)
	await _shot("puddle")
	_check(GameState.health < hp, "that goes through armor: %d" % (hp - GameState.health))
	await _calm()
	spitter = _put("touch_spitter", here + Vector2(-140, 10))
	spitter._wait = 0.0
	var shield := OptoFighter.OptoShield.new()
	shield.setup(here, 40.0, 9.0)
	world.actors_root.add_child(shield)
	await _frames(130)
	_check(_puddles() == 0, "Opto's shield stops the spit")
	await _calm()

func _puddles() -> int:
	return get_tree().get_nodes_in_group(LocustShip.STEP_OUT).filter(func(n: Node) -> bool: return n is BigLocust.Puddle and not n.is_queued_for_deletion()).size()

# ---------- the fight, played ----------

## A player with the keys of the game: runs from rings, traps them as the MC, changes to Opto for the
## knee, and fights the locusts in between.
func _fights() -> void:
	var rounds := int(OS.get_environment("ROUNDS")) if OS.has_environment("ROUNDS") else 2
	var skill := float(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 0.6
	var wins := 0
	for i in rounds:
		rng.seed = 100 + i + int(OS.get_environment("SEED"))
		await _start_fight()
		ship().rng.seed = 900 + i
		opto().set_order("attack")
		var frames := 0
		var lost := 0
		var ring: Node
		var sees := false
		var traps := false
		var holds := 0
		var was_held := false
		var low := GameState.health
		var breaks: Array[int] = []
		while frames < 14400 and not world.has_flag(ShipQuay.SHIP_FLAG):
			await _frames(1)
			if world._scene_on or not world.fight.running():
				_keys(Vector2.ZERO)
				if ui.scene_playing():
					if ui._scene_lines[0]["speaker"] == "Opto" and ui._scene_index == 0:
						lost += 1
					ui.advance_scene()
				opto().set_order("attack")
				continue
			frames += 1
			low = mini(low, GameState.health)
			var s := ship()
			var held := s.held_leg()
			if held != null and not was_held:
				holds += 1
			was_held = held != null
			if s.broken > breaks.size():
				breaks.append(frames / 60)
			var me := world.controlled_actor()
			if held != null and s.state == "stand":
				if me != opto():
					# A person takes a moment to see it.
					if held.t > 0.5 and not opto().down:
						world.party.select(2)
					_keys(Vector2.ZERO)
					continue
				var ring_here := s._ring
				if is_instance_valid(ring_here) and ring_here.position.distance_to(opto().global_position) < 30.0:
					if ring_here != ring:
						ring = ring_here
						sees = rng.randf() < skill
					if sees:
						_keys((opto().global_position - ring_here.position + Vector2(1, 0)).normalized())
						continue
				if not opto().shapes.held.has("hammer"):
					opto().shapes.toggle_held("hammer")
				var knee := s.place(s.knee_of(held))
				var aim := Geometry2D.get_closest_point_to_segment(opto().global_position, knee, held.foot)
				if opto().global_position.distance_to(aim) < 44.0:
					opto().facing = (aim - opto().global_position).normalized()
					opto().shapes.swing()
					_keys(Vector2.ZERO)
				else:
					_keys(_way(opto(), held.foot))
				continue
			if me != mc():
				world.party.select(0)
				opto().set_order("attack")
			# Rings.
			if s._ring != ring:
				ring = s._ring
				sees = rng.randf() < skill
				# Aiming a trap at it in time is harder than running from it.
				traps = rng.randf() < 0.5
			var danger: Node2D
			for node: Node2D in get_tree().get_nodes_in_group(LocustShip.STEP_OUT):
				if node.global_position.distance_to(mc().global_position) < float(node.get("danger_radius")) + 5.0:
					danger = node
			if is_instance_valid(s._ring) and sees and traps and mc()._ground_cooldowns["ground_trap"] <= 0.0 and mc().glitch_meter > 40.0 and s._leg != null and s._leg.t > 0.75 and s._ring.position.distance_to(mc().global_position) < 130.0:
				mc().glitch_ground("ground_trap", s._ring.position)
			if danger != null and (sees or rng.randf() < skill * 0.1):
				var out := mc().global_position - danger.global_position
				_keys(out.normalized() if out.length() > 1.0 else Vector2.DOWN)
				continue
			if s.state in ["air", "down"] and s.hull_rect(s.spots[s._goal]).grow(20.0).has_point(mc().global_position) and rng.randf() < skill:
				_keys(Vector2(0, signf(mc().global_position.y - s.spots[s._goal].y + 0.1)))
				continue
			# Locusts, or stand where a foot can reach.
			var foe := world.fight.nearest_hostile(mc().global_position, 400.0)
			if foe != null and (foe as BigLocust).airborne() == false and (foe as BigLocust).open_to_blades():
				var to := foe.global_position - mc().global_position
				if to.length() < 24.0:
					mc().facing = to.normalized()
					world.face_actor(mc(), to)
					if frames % 24 == 0:
						mc()._attack(foe)
					_keys(Vector2.ZERO)
				else:
					_keys(_way(mc(), foe.global_position))
			else:
				var near := s.place(Vector2(0, 120 if s.position.y < world.quay.at("ship_3").y - 20 else -120))
				_keys(_way(mc(), near) if mc().global_position.distance_to(near) > 40.0 else Vector2.from_angle(frames * 0.03))
			if frames == 500 and i == 0:
				await _shot("play")
		_keys(Vector2.ZERO)
		var done := world.has_flag(ShipQuay.SHIP_FLAG)
		wins += 1 if done and lost == 0 else 0
		print("round %d: %s in %.0f s, lost %d times, lowest health %d of %d, Opto %d, held %d feet, knees at %s s" % [i + 1, "won" if done else "not finished", frames / 60.0, lost, low, GameState.max_health, opto().health, holds, breaks])
		_check(done, "the fight can be won")
		await _talk_through()
	print("won %d of %d without losing once, at skill %.1f" % [wins, rounds, skill])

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
	get_viewport().get_texture().get_image().save_png("user://ship_%s.png" % id)

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)
