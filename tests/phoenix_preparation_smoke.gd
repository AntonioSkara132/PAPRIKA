extends "res://tests/phoenix_smoke.gd"

## Runs the existing Phoenix flow, then exercises the complete preparation.
var preparation_checked := false

func _finish() -> void:
	if preparation_checked or failures > 0:
		super._finish()
		return
	preparation_checked = true
	_run_preparation.call_deferred()

func _run_preparation() -> void:
	var prep := world.preparation
	var wave_known := GameState.knows_glitch_move("ground_wave")
	_check(OptoFighter.full_health() == 160, "earned Dvornik health is 160 autonomous")
	world.party.select(2)
	_check(world.party_opto.max_health == 80, "earned Dvornik health is 80 controlled")
	world.party.select(0)
	world.talk_to_veki()
	_check(_scene_texts().contains("nobody's dog") and _scene_texts().contains("thankful"), "the farewell respects Donat's decision")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("donat_left") and world.party_donat == null, "Donat leaves")
	_check(world.party.companions.size() == 1 and world.party.companions[0] == world.party_opto, "Opto is now body 2")
	_check(not world.party.select(2), "Donat's old extra slot cannot be selected")
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and reconstruct after Donat leaves")
	await _frames(3)
	world = game.world as PhoenixWorld
	prep = world.preparation
	_check(world.party_donat == null and world.party.companions.size() == 1, "Donat stays absent after reload")
	_check(prep.engineers.all(func(e: StationStaff) -> bool: return e.visible), "engineers work at the Lasta")
	world.talk_to_gregorio()
	_check(world.area() == "field" and _scene_texts().contains("Three clean openings"), "Gregorio starts arena exercises")
	ui._end_scene(Callable())
	await _frames(2)
	_check(prep.training and is_instance_valid(prep.dummy), "drills are playable")
	_check(not GameState.defeated_persistent_enemies.has(GameState.PHOENIX_TRAINING_REWARD_FLAG), "no health reward before completing training")
	# A load restarts unfinished practice rather than granting completion.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save during practice")
	await _frames(3)
	world = game.world as PhoenixWorld
	prep = world.preparation
	_check(not prep.training and not world.has_flag("training_done"), "unfinished drills can be restarted")
	world.talk_to_gregorio()
	ui._end_scene(Callable())
	await _frames(2)
	world.player.global_position = prep.dummy.global_position + Vector2(0, 14)
	world.player.facing = Vector2.UP
	# Exercise the player's real melee attack, not the hit counter.
	prep.elapsed = 0.0
	prep.dummy.set_open(false)
	world.player._attack_cooldown = 0.0
	world.player._attack()
	_check(prep.hits == 0, "closed-window attacks do not pass the drill")
	for i in 3:
		_check(await _until(func() -> bool: return prep.dummy.is_open(), 180), "an attack opening arrives")
		world.player._attack_cooldown = 0.0
		world.player._attack()
		await _frames(2)
	_check(world.has_flag("drill_timing"), "three actual melee hits complete timing practice")
	await _ability_drills()
	prep = world.preparation
	_check(GameState.knows_glitch_move("ground_wave") == wave_known, "Ground Wave was not unlocked by this training")
	world.party.select(0)
	var mc_before_training_reward := GameState.max_health
	world.party.select(1)
	world.party_opto.global_position = world.player.global_position + Vector2(24, 0)
	_check(world.party_opto.shield_link(world.player), "Opto links the explicitly selected MC")
	_check(await _until(func() -> bool: return _scene_texts().contains("Better. Wait"), 300), "holding the real Shield Link completes training")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("training_done"), "training completion is saved as a flag")
	_check(GameState.max_health == mc_before_training_reward + 30, "MC gains30 normal maximum health only after completion")
	_check(OptoFighter.full_health() == 220, "Opto gains60 autonomous health after completion")
	world.party.select(1)
	_check(world.party_opto.max_health == 110, "Opto has110 controlled health after completion")
	world.party.select(0)
	_check(not GameState.complete_phoenix_training() and GameState.max_health == mc_before_training_reward + 30, "training reward cannot be farmed")
	world.talk_to_veki()
	_check(_scene_texts().contains("135") and _scene_texts().contains("Shift"), "Veki explains armour, cannons and turbo")
	ui._end_scene(Callable())
	_check(world.has_flag("lasta_refitted"), "refit is installed")
	_check_ships()
	world.talk_to_gregorio()
	_check(_scene_texts().contains("Their words") and _scene_texts().contains("payment"), "briefing explains spoken clues and the payment lead")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("mission_briefed") and is_instance_valid(world.party_olgra), "Olgra joins after briefing")
	_check(world.party.companions.size() == 2 and world.party.companions[1] == world.party_olgra, "MC, Opto, Olgra are the new party")
	_check(OlgraFighter.LEVEL == 15 and GregorioFighter.LEVEL == 18 and Rock77World.REPUBLIC["sevina"]["level"] == 17, "approved levels are recorded")
	world.party_olgra.health = 321
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and reconstruct after briefing")
	await _frames(3)
	world = game.world as PhoenixWorld
	_check(world.party_olgra.health == 321 and world.party_donat == null, "Olgra's wounds and Donat's absence survive reload")
	_check(BattleShip.new("lasta", Vector2.ZERO, 0).turbo_installed, "the refit survives reload")
	_check(GameState.max_health == mc_before_training_reward + 30 and OptoFighter.full_health() == 220, "both training rewards survive save/load without another grant")
	await _walk_to_study()
	await _olgra_combat()
	# Loading earlier chapter state must restore the earlier party composition.
	for flag in ["donat_left", "training_done", "lasta_refitted", "mission_briefed"]:
		GameState.defeated_persistent_enemies.erase("phoenix_" + flag)
	world.apply_loaded_state()
	await _frames(2)
	_check(is_instance_valid(world.party_donat) and world.party_olgra == null and world.party.companions[0] == world.party_donat, "earlier progress restores Donat without Olgra")
	_check(not BattleShip.new("lasta", Vector2.ZERO, 0).turbo_installed, "earlier progress has no refit")
	print("Phoenix preparation: %d checks, %d failures" % [checks, failures])
	super._finish()

func _check_ships() -> void:
	var upgraded := BattleShip.new("lasta", Vector2.ZERO, 0)
	_check(upgraded.max_hull == 135 and upgraded.tnt_damage == 13, "refit changes real hull and cannon damage")
	_check(upgraded.activate_turbo() and not upgraded.activate_turbo(), "turbo activates once and cannot stack")
	upgraded.speed = upgraded.max_speed
	upgraded.steer_and_move(0, 1, Vector2.ZERO, 1.0)
	_check(is_equal_approx(upgraded.position.x, 119.0), "turbo supplies actual forward speed")
	upgraded.steer_and_move(0, 1, Vector2.ZERO, 1.0)
	_check(upgraded.turbo_left == 0.0 and is_equal_approx(upgraded.turbo_wait, 8.0), "two seconds of thrust followed by eight seconds cooling")
	_check(not upgraded.activate_turbo(), "cooldown prevents another boost")
	upgraded.steer_and_move(0, 1, Vector2.ZERO, 8.0)
	_check(upgraded.activate_turbo(), "turbo can be used again after cooling")
	var other := BattleShip.new("diplomatic_ship", Vector2.ZERO, 0)
	_check(not other.turbo_installed and not other.activate_turbo(), "the refit affects only the Lasta")
	ShipBattle.ensure_input_actions()
	_check(InputMap.has_action("ship_turbo"), "turbo has a real input action")
	var battle := ShipBattle.new()
	add_child(battle)
	battle.set_process(false)
	_check(battle.fire("left") and battle.tnt.all(func(shot: Dictionary) -> bool: return shot["damage"] == 13), "actual broadside projectiles carry upgraded damage")
	var press := InputEventAction.new()
	press.action = "ship_turbo"
	press.pressed = true
	battle._input(press)
	_check(battle.player.turbo_left == BattleShip.TURBO_SECONDS, "the input handler activates turbo")
	var before := battle.player.heading
	battle.player.steer_and_move(1.0, 1.0, Vector2.ZERO, 0.2)
	_check(battle.player.heading != before, "steering remains available while turbo is active")
	battle.queue_free()

func _olgra_combat() -> void:
	world.move_player(world.FIELD_CENTRE)
	world.player.remove_from_group("party_target")
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	world.party_opto.remove_from_group("party_target")
	world.party_opto.process_mode = Node.PROCESS_MODE_DISABLED
	var olgra := world.party_olgra
	olgra.revive(olgra.max_health)
	olgra.hunt(Vector2.INF, world.FIELD_CENTRE, "test")
	var enemies: Array[Enemy] = []
	for i in 4:
		var enemy := Enemy.new()
		enemy.configure("bandit_sword", "res://art/concepts/source/wolf.png", world.FIELD_CENTRE + Vector2(45, -30 + i * 20), "olgra_practice_%d" % i)
		world.actors_root.add_child(enemy)
		enemy.focus_target = olgra
		enemies.append(enemy)
	var frames := 0
	while frames < 1800 and not olgra.down and enemies.any(func(e: Enemy) -> bool: return is_instance_valid(e) and e.health > 0):
		await _frames(1)
		frames += 1
	_check(not olgra.down and enemies.all(func(e: Enemy) -> bool: return not is_instance_valid(e) or e.health <= 0), "Olgra independently defeats four ordinary armed enemies")
	print("Olgra real combat: %.1fs, %d/%d health" % [frames / 60.0, olgra.health, olgra.max_health])
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	world.player.process_mode = Node.PROCESS_MODE_INHERIT
	world.player.add_to_group("party_target")
	world.party_opto.process_mode = Node.PROCESS_MODE_INHERIT
	world.party_opto.add_to_group("party_target")

func _ability_drills() -> void:
	var prep := world.preparation
	_check(prep.drill == "trap", "Ground Trap is the next exercise")
	_check(GameState.knows_glitch_move("ground_trap"), "trap is taught individually")
	var start := prep.dummy.global_position
	await _frames(12)
	_check(prep.dummy.global_position.distance_to(start) > 1.0, "trap target actually moves")
	_check(world.player.begin_trap_aim(), "hold F opens the trap marker")
	world.player._trap_aim.global_position = prep.dummy.global_position
	_check(world.player.release_trap_aim(), "release F casts at the chosen marker")
	await _frames(4)
	_check(GroundGlitch.trapped(prep.dummy), "the real trap catches the moving dummy")
	_check(await _until(func() -> bool: return prep.drill == "wall", 150), "holding the dummy completes Trap")
	# Completed stages survive reload; unfinished Wall is repeated.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save after Trap")
	await _frames(3)
	world = game.world as PhoenixWorld
	prep = world.preparation
	world.talk_to_gregorio()
	ui._end_scene(Callable())
	await _frames(2)
	_check(prep.drill == "wall" and world.has_flag("drill_trap"), "reload resumes the first unfinished exercise")
	world.player.facing = Vector2.RIGHT
	_check(world.player.press_wall(), "hold B starts wall placement")
	world.player._begin_wall_aim()
	world.player._wall_aim.global_position = world.FIELD_CENTRE
	_check(world.player.release_wall(), "release B raises a wall at the chosen outline")
	_check(await _until(func() -> bool: return prep.drill == "ball_run", 90), "wall physically blocks the marked practice shot and navigation cells")
	_check(GameState.knows_opto_move("ball_run") and GameState.knows_opto_move("ball_roll"), "both Shield Ball forms are taught")
	world.party_opto.global_position = prep.dummy.global_position + Vector2(-50, 0)
	_check(world.party_opto.ball_run(Vector2.RIGHT), "Ball Run starts in the chosen direction")
	_check(await _until(func() -> bool: return prep.drill == "ball_roll", 120), "Ball Run really hits the dummy")
	world.party_opto.global_position = prep.dummy.global_position + Vector2(-70, 0)
	_check(world.party_opto.ball_run(Vector2.RIGHT), "hold G starts the next run")
	await _frames(3)
	_check(world.party_opto.release_ball(), "releasing G sends the empty ball onward")
	_check(await _until(func() -> bool: return prep.drill == "link", 180), "the released ball really hits the dummy")
	_check(GameState.knows_opto_move("shield_link"), "Shield Link is taught for the final drill")

func _walk_to_study() -> void:
	world.party.select(0)
	world.move_player(world.marker("upper_stairs_at"))
	var destination := world.marker("upper_gregorio")
	var path := world.tiled_loader.get_walk_path(world.player.global_position, destination)
	_check(path.size() > 0, "study stairs connect to Gregorio")
	world.player.set_physics_process(false)
	var reached := true
	for cell_point in path:
		var point := cell_point + Vector2(0, 2.2)
		var steps := 0
		while world.player.global_position.distance_to(point) > 1.5 and steps < 90:
			await get_tree().physics_frame
			world.player.velocity = (point - world.player.global_position).normalized() * minf(60.0, world.player.global_position.distance_to(point) * 60.0)
			world.player.move_and_slide()
			steps += 1
		if steps >= 90:
			reached = false
			print("Study passage blocked at ", world.player.global_position, " aiming for ", point)
			break
	world.player.velocity = Vector2.ZERO
	world.player.set_physics_process(true)
	_check(reached and world.player.global_position.distance_to(destination) < 12.0, "player physically walks from stairs to Gregorio with companions present")
