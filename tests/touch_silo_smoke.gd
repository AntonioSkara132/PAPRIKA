extends Node

## Donat on the great silo of Touch (SiloRoof, BugbeardBoss): the scene after group 1, the duel after
## group 2, saves in both, each of BugBeard's moves, and what his beard lets through. Then a simple
## player fights the duel with the keys. SILO=rules, moves or duels runs one part; ROUNDS and SKILL
## (0 to 1, how often it reads a move) set the duels.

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
		push_error("touch_silo_smoke needs an isolated save directory.")
		get_tree().quit(1)
		return
	get_tree().create_timer(380.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		get_tree().quit(1))
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Tunnels.set_flags()
	for id in [TouchWorld.REGROUP_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	var part := OS.get_environment("SILO")
	if part in ["", "rules"]:
		await _story()
	if part in ["", "moves"]:
		await _moves()
	if part in ["", "duels"]:
		await _duels()
	print("touch_silo_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _go() -> void:
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(8)
	world = game.world

func _flag(id: String, on: bool) -> void:
	GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + id)
	if on:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func donat() -> DonatFighter:
	return world.party_donat

func boss() -> BugbeardBoss:
	return world.silo.boss

func _on_the_roof() -> bool:
	return world.area == "roof" and donat().visible and not world.player.visible and not world.party_opto.visible and world.party.controlled_actor() == donat() \
		and world.area_rect.has_point(donat().global_position) and world.tiled_loader.is_walkable_position(donat().global_position)

func _story() -> void:
	await _go()
	await _talk_until(func() -> bool: return world.tunnels.group == 1 and not world._scene_on)
	_check(world.tunnels.group == 1 and not donat().visible, "group 1 in the tunnels, without Donat")
	world.tunnels._group_done()
	await _talk_until(func() -> bool: return world.silo.active == "climb" and not ui.scene_playing())
	await _until(func() -> bool: return ui.scene_playing())
	_check(world.silo.active == "climb" and _on_the_roof(), "after group 1 the story is with Donat on the silo")
	_check(world.location_title() == "THE GREAT SILO" and world.story_status_text().contains("Donat, alone"), "the title and the task say so")
	await _shot("climb")
	await _reload()
	_check(world.silo.active == "climb" and _on_the_roof() and ui.scene_playing(), "a save there opens at the start of the scene")
	await _talk_until(func() -> bool: return world.tunnels.group == 2 and not world._scene_on)
	_check(world.has_flag(GrainTunnels.SILO_CLIMB_FLAG) and world.tunnels.group == 2 and world.area == "tunnels" and not donat().visible and world.player.visible and world.party_opto.visible \
		and world.party.controlled_actor() == world.player, "then group 2, with the MC and Opto")
	_check(get_tree().get_nodes_in_group(BugbeardBoss.CRATES).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "nothing is left on the roof")
	world.tunnels._group_done()
	await _talk_until(func() -> bool: return world.fight.fight == "bugbeard")
	_check(world.fight.fight == "bugbeard" and _on_the_roof() and boss() != null and boss().health == 4400, "after group 2 the duel")
	await _frames(30)
	await _reload(true)
	_check(world.silo.active == "duel" and _on_the_roof() and not world.fight.running(), "a save in the duel opens before it")
	await _talk_until(func() -> bool: return world.fight.fight == "bugbeard")
	# Won: at three quarters of his health he has had enough.
	boss()._set_beard("bare", 60.0)
	boss().take_damage(5000, donat().global_position)
	await _until(func() -> bool: return ui.scene_playing())
	_check(boss().health == 3300 and boss().visible and GameState.bugbeard_health == 3300, "it stops at three quarters of his health")
	_check(ui.scene_playing() and _said().contains("cut goes in"), "BugBeard has a question")
	await _shot("won")
	await _talk_until(func() -> bool: return world.tunnels.group == 3 and not world._scene_on)
	_check(world.has_flag(GrainTunnels.SILO_DUEL_FLAG) and world.tunnels.group == 3 and not world.fight.running() and not donat().visible, "then group 3")
	await _reload()
	_check(world.tunnels.group == 3 and GameState.bugbeard_health == 3300, "a save keeps what he had left")
	await _talk_through()
	# Lost: the story goes on all the same.
	_flag(GrainTunnels.SILO_DUEL_FLAG, false)
	await _start_duel()
	donat().knock_down()
	await _until(func() -> bool: return ui.scene_playing())
	_check(ui.scene_playing() and _said().contains("knee goes") and not donat().down, "Donat goes down, and BugBeard sets him on his feet")
	await _shot("lost")
	await _talk_until(func() -> bool: return world.tunnels.group == 3 and not world._scene_on)
	_check(world.has_flag(GrainTunnels.SILO_DUEL_FLAG) and world.tunnels.group == 3 and donat().health == donat().max_health, "and group 3 all the same")
	for file in ["silo_roof", "touch_world", "grain_tunnels"]:
		var text := FileAccess.get_file_as_string("res://scripts/world/%s.gd" % file).to_lower()
		for word in ["killer", "execut"]:
			_check(not text.contains(word), "%s is not in %s" % [word, file])

## The first line of the scene on the screen.
func _said() -> String:
	return String(ui._scene_lines[0]["text"]) if ui.scene_playing() else ""

func _start_duel() -> void:
	ui.cancel_scene()
	_flag(GrainTunnels.SILO_DUEL_FLAG, false)
	for id in [GrainTunnels.GROUP_FLAGS[1], GrainTunnels.GROUP_FLAGS[2], GrainTunnels.SILO_CLIMB_FLAG]:
		_flag(id, true)
	for id in [GrainTunnels.GROUP_FLAGS[3], GrainTunnels.GROUP_FLAGS[4]]:
		_flag(id, false)
	GameState.touch_position = []
	await _go()
	await _talk_until(func() -> bool: return world.fight.fight == "bugbeard" and not world._scene_on)

## Donat and BugBeard face to face, and BugBeard waits.
func _set_up(apart: float = 26.0) -> void:
	boss().stop()
	boss()._attack_in = 60.0
	boss()._set_beard("full")
	boss()._step_wait = 60.0
	boss().global_position = world.silo.at("middle") + Vector2(-20, 40)
	donat().global_position = boss().global_position + Vector2(apart, 0)
	donat().facing = Vector2.LEFT
	donat().revive(donat().max_health)
	donat().glitch_meter = 100.0
	donat().cut_cooldown = 0.0
	donat()._cooldown = 0.0

func _moves() -> void:
	await _start_duel()
	_check(world.fight.running() and donat().controlled, "the player is Donat")
	await _frames(2)
	# The beard decides what hits.
	_set_up()
	var before := boss().health
	donat()._strike(null)
	_check(boss().health == before and boss().misses > 0, "an ordinary blow misses while he has his beard")
	donat().cancel_glitch()
	_check(donat().davor_cut() and boss().health < before, "Davor's Cut hits: %d" % (before - boss().health))
	before = boss().health
	boss()._set_beard("thin", 5.0)
	donat()._cooldown = 0.0
	donat()._strike(null)
	_check(boss().health < before, "with a thin beard a blow gets through")
	before = boss().health
	await _frames(2)
	donat()._cooldown = 0.0
	donat()._strike(null)
	_check(boss().health == before, "and he is told of the next one")
	boss()._set_beard("bare", 5.0)
	await _frames(2)
	donat()._cooldown = 0.0
	donat()._strike(null)
	_check(boss().health < before, "with a bare chin everything hits: %d" % (before - boss().health))
	await _shot("bare")
	# Three blows, each shown first. Evading takes nothing, standing still takes three.
	_set_up()
	_begin("blows", donat())
	_check(is_equal_approx(boss().seconds_until_hit(donat()), BugbeardBoss.BLOW_WARN), "a red half circle first")
	await _frames(12)
	await _shot("blow")
	_check(donat().health == donat().max_health, "and nothing hits before it")
	await _until(func() -> bool: return boss().attack == "", 300)
	var each := donat().max_health - donat().health
	_check(each > 30 and each < 70, "three blows took %d of %d" % [each, donat().max_health])
	_set_up()
	_begin("blows", donat())
	donat().global_position += Vector2(60, 0)
	await _until(func() -> bool: return boss().attack == "", 300)
	_check(donat().health == donat().max_health, "from further off they hit nobody")
	# The smoke: hidden, untouchable, then half a beard behind him.
	_set_up(60.0)
	before = boss().health
	_begin("smoke", donat())
	await _frames(20)
	await _shot("smoke_1")
	DonatFighter.cutting = true
	boss().take_damage(50, donat().global_position)
	DonatFighter.cutting = false
	_check(not boss().visible and boss().health == before, "nothing hits him in the smoke")
	await _frames(34)
	await _shot("smoke_2")
	await _until(func() -> bool: return boss().visible, 120)
	_check(boss().beard == "thin" and boss().global_position.x > donat().global_position.x and boss().global_position.distance_to(donat().global_position) < 34.0, "he steps out behind Donat with half a beard")
	_check(boss().attack == "blows" and boss()._warn_left > 0.3, "and his blow is shown too")
	_check(boss()._choose(donat()) in ["blows", ""], "and cannot do it again before the rest is back")
	await _frames(8)
	await _shot("smoke_3")
	await _until(func() -> bool: return boss().beard == "full", 330)
	_check(boss().beard == "full", "the beard comes back")
	# The thrown swarm.
	_set_up(70.0)
	_begin("swarm", donat())
	_check(boss().beard == "thin", "throwing it leaves the beard thin")
	await _frames(45)
	await _shot("swarm")
	await _until(func() -> bool: return donat().health < donat().max_health, 200)
	_check(donat().health < donat().max_health, "it bites")
	var stream := _fx_of("Stream") as BugbeardBoss.Stream
	_check(stream != null, "and stays after him")
	if stream != null:
		stream.take_damage(20)
		stream.take_damage(20)
		_check(stream.gone and boss()._beard_in > 6.0, "two blows scatter it, and the beard takes longer to come back")
	_set_up(70.0)
	_begin("swarm", donat())
	donat()._evade_left = 9.0
	donat()._evade_base_speed = donat().speed
	await _frames(100)
	_check(donat().health == donat().max_health and is_instance_valid(_fx_of("Stream")), "it flies past somebody who is evading")
	donat()._end_evade()
	# A crate takes it.
	_set_up()
	boss().global_position = world.silo.at("crate_3") + Vector2(-34, 0)
	donat().global_position = world.silo.at("crate_3") + Vector2(40, 0)
	_begin("swarm", donat())
	await _frames(40)
	await _shot("crate")
	_check(world.silo.crates.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.position == world.silo.at("crate_3")).is_empty() and donat().health == donat().max_health, "a crate in the way is eaten instead")
	# The small locust that lands large.
	_set_up(90.0)
	_begin("grow", donat())
	await _frames(40)
	await _shot("grow")
	_check(donat().health == donat().max_health and boss().grown_up() == 0, "it is in the air")
	await _frames(30)
	_check(donat().health < donat().max_health and boss().grown_up() == 1, "it hits where the ring was and stays")
	_check(world.fight.foes[-1].enemy_id == "silo_locust" and int(world.fight.foes[-1].definition.get("reward", 9)) == 0, "as a locust without gold")
	await _frames(20)
	await _shot("grown")
	_set_up(90.0)
	_begin("grow", donat())
	donat().global_position += Vector2(0, 40)
	var hp := donat().health
	for foe in world.fight.foes:
		if foe != boss() and is_instance_valid(foe):
			foe.global_position = world.silo.at("crate_1")
	await _frames(68)
	_check(donat().health == hp, "off the ring it misses")
	boss()._set_beard("full")
	for i in 60:
		_check(boss()._choose(donat()) != "grow", "never more than two of them") if i == 0 or boss()._choose(donat()) == "grow" else null
	# The end of the fight takes everything with it.
	_begin("swarm", donat())
	_begin("smoke", donat())
	await _frames(10)
	world.silo.finish(false)
	await _frames(3)
	_check(boss().visible and _fx_of("Stream") == null and _fx_of("Smoke") == null, "when it ends he stands there, and his locusts are gone")
	await _talk_until(func() -> bool: return world.tunnels.group == 3 and not world._scene_on)

## BugBeard does this one move and then waits again.
func _begin(which: String, target: Node2D) -> void:
	boss().begin_attack(which, target)
	boss()._attack_in = 60.0

func _fx_of(kind: String) -> Node:
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if node.is_queued_for_deletion():
			continue
		if kind == "Stream" and node is BugbeardBoss.Stream and not (node as BugbeardBoss.Stream).gone or kind == "Smoke" and node is BugbeardBoss.Smoke:
			return node
	return null

# ---------- the duel, played ----------

func _duels() -> void:
	var rounds := int(OS.get_environment("ROUNDS")) if OS.has_environment("ROUNDS") else 2
	var skill := float(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 0.6
	var wins := 0
	for i in rounds:
		rng.seed = 100 + i + int(OS.get_environment("SEED"))
		await _start_duel()
		boss()._rng.seed = 900 + i + int(OS.get_environment("SEED"))
		var frames := 0
		var moves: Dictionary = {}
		var was := ""
		var decided := ""
		var dodge := false
		var strafe := 1.0
		while frames < 7200 and world.fight.running() and not world._scene_on:
			frames += 1
			var him := boss()
			var me := donat()
			if him._last != was:
				was = him._last
				moves[was] = int(moves.get(was, 0)) + 1
			var to := him.global_position - me.global_position
			var far := to.length()
			var go := Vector2.ZERO
			# One decision for each thing coming at him.
			var threat := him.seconds_until_hit(me)
			if threat < 0.4 and decided != "blow":
				decided = "blow"
				dodge = rng.randf() < skill
			elif threat == INF:
				decided = ""
			if decided == "blow" and dodge:
				go = -to.normalized() if him.attack == "blows" else to.orthogonal().normalized()
				if threat < 0.12:
					me.glitch_evade()
			else:
				if him.visible and far > 26.0:
					go = to.normalized()
				var stream := _fx_of("Stream") as Node2D
				if stream != null and stream.global_position.distance_to(me.global_position) < 34.0 and rng.randf() < skill:
					me.facing = (stream.global_position - me.global_position).normalized()
					if me._cooldown <= 0.0:
						me._strike(null)
				elif him.visible:
					if far < 54.0 and me.cut_cooldown <= 0.0 and not me.comboing() and rng.randf() < 0.1:
						me.facing = to.normalized()
						me.davor_cut()
					elif far < 34.0 and me._cooldown <= 0.0:
						me.facing = to.normalized()
						if him.beard != "full" and me.glitch_meter > 70.0:
							me.glitch_combo()
						else:
							me._strike(null)
				if frames % 90 == 0:
					strafe = -strafe
				# Round the shaft and the crates.
				if go != Vector2.ZERO:
					var path := world.tiled_loader.get_walk_path(me.global_position, him.global_position)
					if path.size() > 2:
						go = (path[2] - me.global_position).normalized()
			_keys(go)
			await _frames(1)
			if frames == 300 and i == 0:
				await _shot("play")
		_keys(Vector2.ZERO)
		var won := boss() != null and boss().has_escaped
		wins += 1 if won else 0
		print("round %d: %s in %.0f s, Donat %d, BugBeard %d, moves %s, missed blows %d" % [i + 1, "won" if won else "lost", frames / 60.0, donat().health, boss().health if boss() != null else -1, moves, boss().misses if boss() != null else -1])
		_check(frames < 7200, "the duel ends by itself")
		await _talk_until(func() -> bool: return world.tunnels.group == 3 and not world._scene_on)
		_check(world.tunnels.group == 3, "and the story goes on")
	print("won %d of %d at skill %.1f" % [wins, rounds, skill])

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
	get_viewport().get_texture().get_image().save_png("user://silo_%s.png" % id)

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)
