extends Node

## Real fights against HeeMob, played by a bot MC with the AI Donat, and real ship battles against
## her ship. BOT=careful|careless, FIGHTS=n, SHIPS=1 for the ship battle.
## Careful: leaves lit slices and warnings after REACT seconds (it misses SLIPS of them), evades what
## is left, picks up the weapon, saves the Combo for a HeeMob who is dizzy or leaning.
## Careless: walks at her and hits, nothing else but picking up the weapon.

const REACT := 0.25
const SLIPS := 0.2
const STEP := 1.0 / 60.0
const MOST := 240.0

var game: Node
var world: DijkhavenWorld
var chapter: HeemobChapter
var careful := true
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		get_tree().quit(1)
		return
	rng.randomize()
	careful = OS.get_environment("BOT") != "careless"
	var count := maxi(1, int(OS.get_environment("FIGHTS")))
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	if OS.has_environment("SHIPS"):
		_ships(count)
		get_tree().quit()
		return
	load("res://tests/masnica_smoke.gd").set_flags()
	var smoke: GDScript = load("res://tests/heemob_smoke.gd")
	var consts := smoke.get_script_constant_map()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG, CruiserBrig.TOGETHER_FLAG, CruiserEscape.ESCAPED_FLAG,
			HeemobChapter.RESCUED_FLAG, HeemobChapter.TALK_FLAG, HeemobChapter.DONAT_FLAG, HeemobChapter.STOLEN_FLAG, HeemobChapter.HOOKED_FLAG] + consts["BRIG_FLAGS"] + consts["ESCAPE_FLAGS"] + consts["FLIGHT_FLAGS"]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + String(id))
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS \
		+ GameData.SKAMP_THANKS_HEALTH + GameData.DAVOR_DRILL_HEALTH + GameState.PHOENIX_MC_HEALTH_BONUS
	GameState.restore_health()
	for id in ["iron_sword", "iron_armor"]:
		GameState.inventory[id] = 1
	GameState.equipment["weapon"] = "iron_sword"
	GameState.equipment["armor"] = "iron_armor"
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = [148, 1950]
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	for i in 8:
		await get_tree().physics_frame
	world = game.world
	chapter = world.heemob
	world.enter("stage", "stage_entry_at")
	print("MC %d HP, Donat %d HP, evade %s combo %s phase %s" % [GameState.max_health, world.party_donat.max_health, GameState.knows_glitch_move("evade"), GameState.knows_glitch_move("combo"), GameState.knows_glitch_move("phase")])
	var wins := 0
	for n in count:
		if await _fight(n):
			wins += 1
	print("RESULT %s: won %d of %d" % ["careful" if careful else "careless", wins, count])
	get_tree().quit()

func _fight(n: int) -> bool:
	if n == 0:
		chapter._start_fight(true)
	else:
		chapter.fight_lost()
	for i in 90:
		game.game_ui.advance_scene()
		await get_tree().physics_frame
		if not game.game_ui.scene_playing():
			break
	var boss := chapter.boss
	boss.beaten.disconnect(chapter._beaten)
	var stage := chapter.stage
	var player := world.player
	var time := 0.0
	var from := {"record": 0, "hat": 0, "spin": 0, "other": 0}
	var health := GameState.health
	var lowest := health
	var danger := 0.0
	var ignore := false
	var donat_downs := 0
	var mine := 0
	var donat_was := false
	while is_instance_valid(boss) and not boss.done and time < MOST and world.jobs.fight != "" and not world.jobs._fight_ending:
		await get_tree().physics_frame
		time += STEP
		if GameState.health < health:
			var why := "other"
			if stage._state == "shock" and stage._shocked.has(player) and player._invulnerability > 0.6:
				why = "record"
			elif is_instance_valid(boss) and is_instance_valid(boss._hat) and boss._hat.position.distance_to(player.global_position) < 20.0:
				why = "hat"
			elif is_instance_valid(boss) and boss.global_position.distance_to(player.global_position) < 42.0:
				why = "spin"
			from[why] += health - GameState.health
			lowest = mini(lowest, GameState.health)
		health = GameState.health
		if world.party_donat.down and not donat_was:
			donat_downs += 1
		donat_was = world.party_donat.down
		if not is_instance_valid(boss) or boss.done:
			break
		var way := Vector2.ZERO
		var goal := boss.global_position
		for drop in get_tree().get_nodes_in_group(HeemobBoss.DroppedWeapon.GROUP):
			if drop.owner_body == player:
				goal = drop.spot
		var gap := player.global_position.distance_to(boss.global_position)
		if goal != boss.global_position or gap > 24.0:
			way = (goal - player.global_position).normalized()
		if careful:
			var soon := boss.seconds_until_hit(player)
			if soon == INF:
				danger = 0.0
				ignore = rng.randf() < SLIPS
			else:
				danger += STEP
				if danger > REACT and not ignore:
					way = _out(boss, stage, player)
					if soon < 0.18 and not player.is_phasing():
						player.glitch_evade()
		_walk(way)
		if gap <= 31.0:
			var had := boss.health
			if (boss.dizzy() or boss.leaning()) and careful:
				player.glitch_combo()
			player._attack()
			mine += had - boss.health
	_walk(Vector2.ZERO)
	var won := is_instance_valid(boss) and boss.done
	print("%s %5.1f s  MC %d/%d lowest %d  took %s  Donat %d downs %d  MC did %d of %d  %s" % ["WON " if won else "LOST", time, GameState.health, GameState.max_health, lowest, from, world.party_donat.health, donat_downs, mine, (boss.max_health - boss.health) if is_instance_valid(boss) else 0, boss.stats if is_instance_valid(boss) else {}])
	for i in 3:
		await get_tree().physics_frame
	if not won and game.game_ui.scene_playing():
		pass
	return won

## The nearest direction that leads out of everything that is about to land.
func _out(boss: HeemobBoss, stage: HeemobStage, player: Player) -> Vector2:
	for length: float in [14.0, 26.0, 40.0, 60.0, 80.0]:
		for k in 16:
			var there := player.global_position + Vector2.from_angle(TAU * k / 16.0) * length
			if stage.seconds_until_shock(there) != INF or not world.tiled_loader.is_walkable_position(there):
				continue
			if boss._warn_left > 0.0 and boss.attack == "spin" and there.distance_to(boss.global_position) <= HeemobBoss.SPIN_RADIUS + 4.0:
				continue
			if boss._warn_left > 0.0 and boss.attack in ["hat", "glove"] and Geometry2D.get_closest_point_to_segment(there, boss.global_position, boss._end_of(150.0)).distance_to(there) < 17.0:
				continue
			return (there - player.global_position).normalized()
	return Vector2.ZERO

func _walk(way: Vector2) -> void:
	for pair: Array in [["move_left", -way.x], ["move_right", way.x], ["move_up", -way.y], ["move_down", way.y]]:
		if pair[1] > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

# ---------- the ship battle ----------

func _ships(count: int) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var wins := 0
	for n in count:
		var battle := HeemobBattle.new()
		layer.add_child(battle)
		battle.set_process(false)
		battle.enemy.position += Vector2(rng.randf_range(-150, 150), rng.randf_range(-100, 100))
		battle.enemy.heading = rng.randf_range(-PI, PI)
		var results: Array = []
		battle.finished.connect(func(result: String) -> void: results.append(result))
		var time := 0.0
		var hull := battle.player.hull
		_shots = 0
		var shells := 0
		var worn := 0.0
		while results.is_empty() and time < 400.0:
			var caught := int(battle.stats["caught"])
			_fly(battle)
			battle.step(STEP)
			time += STEP
			if battle.worn_down and worn == 0.0:
				worn = time
			if int(battle.stats["caught"]) > caught:
				shells += HeemobBattle.SHELL_DAMAGE
			hull = battle.player.hull
		var won: bool = results == ["boarded"]
		wins += int(won)
		print("%s ship %5.1f s (worn down at %.1f)  hull %d, hers %d  shots %d  shells %d, the rest %d  %s" % ["WON " if won else "LOST", time, worn, hull, battle.enemy.hull, _shots, shells, battle.player.max_hull - hull - shells, battle.stats])
		battle.queue_free()
	_walk(Vector2.ZERO)
	print("RESULT ship %s: won %d of %d" % ["careful" if careful else "careless", wins, count])

var _spot_seen: Dictionary = {}
var _shots := 0
var _her_heading := 0.0
var _her_turning := 0.0

## Closes in, then slows down and keeps a side to her, and fires when the shot will come close.
## The careful one leaves a light that has stopped after REACT seconds, bar the SLIPS it misses.
func _fly(battle: HeemobBattle) -> void:
	var me := battle.player
	_her_turning = angle_difference(_her_heading, battle.enemy.heading) / STEP
	_her_heading = battle.enemy.heading
	var to := battle.enemy.position - me.position
	var gap := to.length()
	# The shot leaves sideways but keeps the escort's own speed, so she has to be that much nearer
	# the nose than straight abeam; the careful one also aims at where she will be.
	var aim := to
	if careful:
		aim += Vector2.from_angle(battle.enemy.heading + _her_turning * 0.35) * battle.enemy.speed * 0.7
	var off_nose := PI / 2.0 - atan2(me.speed, ShipBattle.TNT_SPEED)
	var left_way := aim.angle() + off_nose
	var right_way := aim.angle() - off_nose
	var want := left_way if absf(angle_difference(me.heading, left_way)) < absf(angle_difference(me.heading, right_way)) else right_way
	var throttle := 1.0
	if gap > 170.0:
		want = to.angle()
	elif gap < 130.0:
		throttle = -1.0 if me.speed > 35.0 else 0.2
	if careful and gap < 60.0:
		want = (-to).angle()
		throttle = 1.0
	var dodge := Vector2.INF
	for i in battle.spots.size():
		var spot: Dictionary = battle.spots[i]
		if spot["state"] != "stop":
			_spot_seen[i] = rng.randf() < SLIPS
		elif careful and not _spot_seen.get(i, false) and float(spot["time"]) < HeemobBattle.STOP_SECONDS - REACT and minf(me.position.distance_to(spot["pos"]), battle.where_escort_will_be().distance_to(spot["pos"])) < HeemobBattle.SPOT_RADIUS * 2.5:
			var best := -INF
			for steer: float in [-1.0, 0.0, 1.0]:
				for push: float in [-1.0, 1.0]:
					var far := _after(me, steer, push, float(spot["time"])).distance_to(spot["pos"])
					if far > best:
						best = far
						dodge = Vector2(steer, -push)
	if dodge != Vector2.INF:
		_walk(dodge)
	else:
		var turn := angle_difference(me.heading, want)
		_walk(Vector2(clampf(turn * 3.0, -1.0, 1.0), -throttle))
	var side := me.side_facing(battle.enemy.position)
	if side != "" and gap < 170.0:
		if battle.worn_down:
			battle.fire_hook()
		elif _will_hit(battle, side):
			_shots += int(battle.fire(side))

## Where the escort is after `seconds` of these controls.
func _after(me: BattleShip, steer: float, push: float, seconds: float) -> Vector2:
	var at := me.position
	var heading := me.heading
	var speed := me.speed
	var t := 0.0
	while t < seconds:
		heading += steer * me.turn_rate * (0.45 + 0.55 * speed / me.max_speed) * 0.05
		speed = clampf(speed + me.accel * push * (1.5 if push < 0.0 else 1.0) * 0.05, 0.0, me.max_speed)
		at += (Vector2.from_angle(heading) * speed + me.drift) * 0.05
		t += 0.05
	return at

## Whether a shot from this side now comes close to her, if she keeps her speed and her turn.
func _will_hit(battle: HeemobBattle, side: String) -> bool:
	var me := battle.player
	var her := battle.enemy
	var at := me.position + me.side_direction(side) * me.radius * 0.55
	var speed := me.side_direction(side) * ShipBattle.TNT_SPEED + me.forward() * me.speed + me.drift
	var there := her.position
	for k in 26:
		at += speed * 0.05
		speed *= 1.0 - ShipBattle.TNT_DRAG * 0.05
		there += (Vector2.from_angle(her.heading + _her_turning * k * 0.05) * her.speed + her.drift) * 0.05
		if at.distance_to(there) < her.radius + (8.0 if careful else 30.0):
			return true
	return false
