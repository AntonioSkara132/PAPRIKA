extends Node

## Donat's glitching on Smokva: his glitch meter, Evade, Combo and Dash as an
## ally (DonatFighter), the same powers from the player's keys while the player
## is in his body, his AI using them in a fight, and the duel versions
## (SmokvaBrawler, donat_duel): the telegraphed dash, the evade and the combo.

const ART := "res://assets/art/smokva/donat.png"

var game: Node
var world: SmokvaWorld
var failures := 0
var checks := 0
var _dummies := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "these tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.restore_health()
	game._on_story_travel_requested("rock")
	await get_tree().process_frame
	var rock := game.world as SpaceRockWorld
	game.game_ui.cancel_scene()
	rock.fly_to_smokva()
	await get_tree().process_frame
	world = game.world as SmokvaWorld
	_check(world != null, "the Lasta flies to Smokva")
	if world == null:
		_finish()
		return
	game.game_ui.cancel_scene()
	await _fighter_checks()
	await _duel_checks()
	_finish()

# ---------- Donat as an ally ----------

func _fighter_checks() -> void:
	var glitch := GameData.GLITCH
	var donat := _make_fighter()
	donat._ai_pause = 1000.0
	var meter_max := float(glitch["meter_max"])
	_check(is_equal_approx(donat.glitch_meter, meter_max) and is_equal_approx(donat.glitch_meter_max(), meter_max), "Donat's glitch meter starts full")

	# The meter refills over time, in his own AI and while the player is in his body.
	donat.glitch_meter = 0.0
	await _frames(30)
	var refilled := donat.glitch_meter
	_check(refilled > float(glitch["refill_per_second"]) * 0.4 and refilled < float(glitch["refill_per_second"]) * 0.6, "the meter refills at refill_per_second (%.1f after half a second)" % refilled)
	donat.controlled = true
	donat.glitch_meter = 0.0
	await _frames(30)
	_check(donat.glitch_meter > float(glitch["refill_per_second"]) * 0.4, "the meter refills while the player is in his body")
	donat.controlled = false

	# Not enough meter: no power.
	donat.glitch_meter = float(glitch["evade_cost"]) - 1.0
	_check(not donat.glitch_evade() and not donat.glitch_combo() and is_equal_approx(donat.glitch_meter, float(glitch["evade_cost"]) - 1.0), "with too little meter no power starts and nothing is spent")

	# Evade: no hit lands, other bodies pass through, then it wears off.
	donat.glitch_meter = meter_max
	var base_speed := donat.speed
	_check(donat.glitch_evade(), "Donat evades")
	_check(is_equal_approx(donat.glitch_meter, meter_max - float(glitch["evade_cost"])), "the evade costs evade_cost")
	_check(donat.collision_layer == 0 and GlitchFx.active(donat) and is_equal_approx(donat.speed, base_speed * float(glitch["evade_speed_share"])), "while he phases nobody collides with him, he glitches and moves faster")
	_check(not donat.glitch_evade() and not donat.glitch_combo(), "one power at a time")
	var health := donat.health
	donat.take_damage(60)
	_check(donat.health == health, "a hit during the evade does nothing")
	await _frames(int(float(glitch["evade_seconds"]) * 60.0) + 3)
	_check(not donat.evading() and donat.collision_layer == (4 | 64) and is_equal_approx(donat.speed, base_speed), "the evade wears off after evade_seconds")
	donat.take_damage(60)
	_check(donat.health < health, "after the evade hits land again")
	donat.health = donat.max_health

	# Combo: combo_hits slashes, damage growing.
	var spot: Vector2 = _open_line(60.0)[0]
	donat.global_position = spot
	var enemy := _make_dummy(spot + Vector2(20, 0))
	var behind := _make_dummy(spot + Vector2(-20, 0))
	donat.facing = Vector2.RIGHT
	donat.glitch_meter = meter_max
	var drops: Array[int] = []
	var last := enemy.health
	_check(donat.glitch_combo() and is_equal_approx(donat.glitch_meter, meter_max - float(glitch["combo_cost"])), "Donat starts a combo for combo_cost")
	for i in 40:
		if enemy.health != last:
			drops.append(last - enemy.health)
			last = enemy.health
		await get_tree().physics_frame
	var expected: Array[int] = []
	for i in int(glitch["combo_hits"]):
		expected.append(GameData.armored_damage(int(round(donat.strike_damage * (1.0 + float(glitch["combo_growth"]) * i))), 0))
	_check(drops == expected, "the combo hits %d times with growing damage (%s, wanted %s)" % [int(glitch["combo_hits"]), str(drops), str(expected)])
	_check(behind.health == behind.max_health, "the combo slashes only in front of him")
	_check(not donat.comboing() and donat._cooldown > 0.0, "after the combo his ordinary strike cooldown runs")
	enemy.queue_free()
	behind.queue_free()

	# Dash: about dash_distance in the direction he faces, unhurt, with afterimages.
	var line := _open_line(float(glitch["dash_distance"]) + 20.0)
	donat.global_position = line[0]
	donat.facing = line[1]
	donat.glitch_meter = meter_max
	await get_tree().physics_frame
	var start := donat.global_position
	_check(donat.glitch_dash() and is_equal_approx(donat.glitch_meter, meter_max - float(glitch["dash_cost"])), "Donat dashes for dash_cost")
	await get_tree().physics_frame
	await get_tree().physics_frame
	health = donat.health
	donat.take_damage(60)
	_check(donat.dashing() and donat.health == health, "he takes no damage while he dashes")
	_check(_afterimages() > 0, "the dash leaves cyan afterimages")
	for i in 30:
		if not donat.dashing():
			break
		await get_tree().physics_frame
	var moved := donat.global_position - start
	_check(not donat.dashing() and absf(moved.length() - float(glitch["dash_distance"])) < 6.0 and moved.normalized().dot(line[1]) > 0.98, "the dash covers about dash_distance (%.1f) along his facing" % moved.length())

	# A dash at a wall stops at it.
	var at_wall := _near_wall()
	if at_wall.is_empty():
		_check(false, "found a wall to dash at")
	else:
		donat.global_position = at_wall[0]
		donat.facing = at_wall[1]
		donat.glitch_meter = meter_max
		await get_tree().physics_frame
		start = donat.global_position
		donat.glitch_dash()
		await _frames(30)
		var travelled := donat.global_position.distance_to(start)
		_check(travelled <= float(at_wall[2]) + 1.0 and travelled < float(glitch["dash_distance"]) - 10.0, "a dash at a wall %.0f px away stops at it (moved %.1f)" % [float(at_wall[2]), travelled])
		_check(world.tiled_loader.is_walkable_position(donat.global_position), "and leaves him on open ground")

	# In his body the player's keys call the powers; the dash follows the movement keys.
	donat.global_position = line[0]
	donat.facing = -line[1]
	donat.controlled = true
	donat.glitch_meter = meter_max
	await get_tree().physics_frame
	var keys := _keys_for(line[1])
	for action in keys:
		Input.action_press(action)
	start = donat.global_position
	_check(donat.glitch_dash(), "the dash key works in Donat's body")
	_check(donat._dash_direction.dot(line[1]) > 0.6, "and dashes the way the movement keys point, not the way he faces")
	for action in keys:
		Input.action_release(action)
	await _frames(30)
	_check(donat.glitch_evade(), "the evade key works in Donat's body")
	await _frames(int(float(glitch["evade_seconds"]) * 60.0) + 3)
	donat.glitch_meter = meter_max
	_check(donat.glitch_combo(), "the combo key works in Donat's body")
	await _frames(30)
	donat.health = 1
	donat.take_damage(1000)
	donat.glitch_meter = meter_max
	_check(donat.down and not donat.glitch_evade() and not donat.glitch_combo() and not donat.glitch_dash(), "downed, he cannot glitch")
	donat.get_up()
	await _crosscut_checks(donat, line)
	donat.controlled = false

	# His AI reads attacks: it evades a hit it sees coming, just before it lands.
	donat._ai_pause = 1000.0
	# Evading itself is checked with every attack read; the 50% roll is checked after.
	donat.read_chance = 1.0
	var threat_spot := _open_line(80.0)
	donat.global_position = threat_spot[0]
	donat.glitch_meter = meter_max
	donat.health = donat.max_health
	donat.take_damage(40)
	_check(donat.health < donat.max_health and not donat.evading(), "a hit he did not see coming lands; he does not evade at random")
	donat.health = donat.max_health
	var swordsman := _make_dummy(threat_spot[0] + threat_spot[1] * 14.0)
	swordsman.state = Enemy.State.TELEGRAPH
	swordsman._attack_target = donat
	swordsman._state_time = 0.3
	await get_tree().physics_frame
	_check(not donat.evading() and is_equal_approx(swordsman.seconds_until_hit(donat), 0.3), "a wind-up still far from landing does not make him evade yet")
	swordsman._state_time = DonatFighter.AI_EVADE_LEAD - 0.02
	await get_tree().physics_frame
	_check(donat.evading() and is_equal_approx(donat.glitch_meter, meter_max - float(glitch["evade_cost"])), "just before the blow lands he evades")
	donat.cancel_glitch()
	swordsman._attack_target = world.player
	_check(swordsman.seconds_until_hit(donat) == INF, "a blow aimed at someone else is not his to evade")
	swordsman.queue_free()
	# A live swordsman attacking him: every blow is evaded while the meter lasts.
	donat.glitch_meter = meter_max
	var attacker := _make_dummy(threat_spot[0] + threat_spot[1] * 14.0)
	attacker.process_mode = Node.PROCESS_MODE_INHERIT
	attacker.definition["damage"] = 30
	var evades := 0
	var was_evading := false
	for i in 150:
		donat.velocity = Vector2.ZERO
		await get_tree().physics_frame
		if donat.evading() and not was_evading:
			evades += 1
		was_evading = donat.evading()
	_check(evades >= 2 and donat.health == donat.max_health, "he evades a swordsman's blows as they come (%d evades, health %d)" % [evades, donat.health])
	attacker.queue_free()
	await get_tree().physics_frame
	donat.cancel_glitch()
	# Arrows: one on course at him is evaded, one going past is not.
	donat.glitch_meter = meter_max
	var past := Projectile.new()
	world.actors_root.add_child(past)
	past.configure(threat_spot[0] + threat_spot[1] * 30.0 + threat_spot[1].orthogonal() * 20.0 + Vector2(0, -4), -threat_spot[1], 10, 165.0, 100.0, false)
	_check(donat._arrow_arrival(past) == INF, "an arrow that will pass him by is ignored")
	past.queue_free()
	var arrow := Projectile.new()
	world.actors_root.add_child(arrow)
	arrow.configure(threat_spot[0] + threat_spot[1] * 60.0 + Vector2(0, -4), -threat_spot[1], 10, 165.0, 100.0, false)
	var evaded_arrow := false
	for i in 40:
		await get_tree().physics_frame
		evaded_arrow = evaded_arrow or donat.evading()
	_check(evaded_arrow and donat.health == donat.max_health, "he evades an arrow on course at him")
	donat.cancel_glitch()
	# With a read chance of 0 he sees no attack coming: the same arrow is not evaded.
	donat.read_chance = 0.0
	donat._read_hold = 0.0
	donat.glitch_meter = meter_max
	donat.health = donat.max_health
	var unseen := Projectile.new()
	world.actors_root.add_child(unseen)
	unseen.configure(donat.global_position + threat_spot[1] * 60.0 + Vector2(0, -4), -threat_spot[1], 10, 165.0, 100.0, false)
	var evaded_unseen := false
	for i in 40:
		await get_tree().physics_frame
		evaded_unseen = evaded_unseen or donat.evading()
	_check(not evaded_unseen, "an attack he does not read is not evaded")
	if is_instance_valid(unseen):
		unseen.queue_free()
	donat.read_chance = donat.AI_READ_CHANCE
	donat.health = donat.max_health
	# He keeps enough meter for an evade before he spends it on a combo near enemies.
	var near := _make_dummy(threat_spot[0] + threat_spot[1] * 20.0)
	donat._ai_pause = 0.0
	donat._cooldown = 0.0
	donat.glitch_meter = float(glitch["combo_cost"]) + float(glitch["evade_cost"]) - 1.0
	_check(not donat._ai_can_spend(float(glitch["combo_cost"])), "near an enemy he will not spend his evade on a combo")
	donat.glitch_meter = float(glitch["combo_cost"]) + float(glitch["evade_cost"])
	_check(donat._ai_can_spend(float(glitch["combo_cost"])), "with an evade's worth left over he may")
	near.queue_free()
	await get_tree().physics_frame
	donat.cancel_glitch()
	donat.health = donat.max_health
	donat._ai_pause = 1000.0

	# In a fight his AI dashes at a far enemy and uses his powers.
	line = _open_line(150.0)
	donat.global_position = line[0]
	donat.glitch_meter = meter_max
	donat._ai_pause = 0.0
	donat._cooldown = 0.0
	donat.set_order("attack")
	enemy = _make_dummy(line[0] + line[1] * 140.0)
	var saw_dash := false
	var saw_combo := false
	for i in 600:
		await get_tree().physics_frame
		saw_dash = saw_dash or donat.dashing()
		saw_combo = saw_combo or donat.comboing()
	_check(saw_dash, "in an attack order his AI dashes at an enemy far away")
	_check(saw_combo, "and slashes in combos once there")
	_check(enemy.health < enemy.max_health, "and hurts the enemy")
	enemy.queue_free()
	await get_tree().physics_frame

	# Following, he dashes after the leader when he falls far behind.
	donat.set_order("follow")
	donat.glitch_meter = meter_max
	donat._ai_pause = 0.0
	line = _open_line(160.0)
	world.player.global_position = line[0] + line[1] * 150.0
	donat.global_position = line[0]
	saw_dash = false
	for i in 90:
		await get_tree().physics_frame
		saw_dash = saw_dash or donat.dashing()
	_check(saw_dash, "following, he dashes to catch up with the leader")
	donat.queue_free()
	await get_tree().physics_frame

# ---------- The duel ----------

func _duel_checks() -> void:
	var glitch := GameData.GLITCH
	var meter_max := float(glitch["meter_max"])
	# By the duel the player is a Brine.
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.restore_health()
	world.set_flag("parrots_beaten")
	_check(world.start_duel(), "the duel starts")
	var duel := world.donat_duel
	var player := world.player
	_check(duel != null and is_equal_approx(duel.glitch_meter, meter_max), "duel Donat starts with a full glitch meter")
	await get_tree().physics_frame

	# Dash: the player keeps away, a cyan line shows, then he dashes and slashes.
	var line := _open_line(170.0)
	duel.global_position = line[0]
	player.global_position = line[0] + line[1] * 165.0
	duel.power_state = SmokvaBrawler.Power.NONE
	duel.state = Enemy.State.CHASE
	duel._step_out = 0.0
	duel._stepping_in = false
	duel._step_in_wait = 100.0
	duel._far_time = 0.0
	duel._glitch_dash_cooldown = 0.0
	# He walks straight in instead of circling, so he stays on the open line.
	duel._orbit = 0.0
	duel._orbit_flip = 100.0
	await get_tree().physics_frame
	var warned_at := Vector2.INF
	var warn_ok := false
	var dashed := false
	var dash_from := Vector2.INF
	var slash_after := false
	var afterimages := 0
	var unhurt := false
	for i in 150:
		_keep_player_up()
		await get_tree().physics_frame
		if duel._glitch_dash and duel.power_state == SmokvaBrawler.Power.WARN and not warned_at.is_finite():
			warned_at = duel.global_position
			warn_ok = duel._warning is Line2D and not duel._warning is SlashArc
		if duel.glitch_dashing():
			if not dashed:
				dash_from = duel.global_position
				var health := duel.health
				duel.take_damage(60)
				unhurt = duel.health == health
			dashed = true
			afterimages = maxi(afterimages, _afterimages())
		if dashed and not duel._glitch_dash and duel.power_state == SmokvaBrawler.Power.WARN:
			slash_after = duel._dash_slash and duel._warning is SlashArc and duel._power_time <= SmokvaBrawler.SECOND_SLASH_WARN_SECONDS
			break
	_check(warned_at.is_finite() and warn_ok, "when the player keeps away, a line warns of Donat's dash")
	_check(dashed and dash_from.is_finite() and dash_from.distance_to(warned_at) < 2.0, "the dash starts after the warning, from where it showed")
	_check(unhurt, "he takes no damage while he dashes")
	_check(afterimages > 0, "the duel dash leaves afterimages")
	_check(slash_after and duel.global_position.distance_to(player.global_position) < 60.0, "the dash ends close to the player in a slash with the short warning")
	_check(duel.glitch_meter < meter_max, "the dash costs meter")
	await _frames(60)
	_reset_duel(duel)

	# Evade: some hits go through him while he phases, and each evade costs meter.
	var evaded := 0
	var landed := 0
	var barked := false
	duel._evade_count = 0
	for i in 40:
		_end_duel_evade(duel)
		duel._evade_pause = 0.0
		duel.glitch_meter = meter_max
		duel.health = duel.max_health
		duel.take_damage(40)
		if duel.health == duel.max_health:
			evaded += 1
			_check_quiet(duel.evading() and GlitchFx.active(duel) and is_equal_approx(duel.glitch_meter, meter_max - float(glitch["evade_cost"])), "an evade phases him and costs evade_cost")
			if is_instance_valid(duel._shout) and SmokvaBrawler.DONAT_EVADE_BARKS.has(duel._shout.text):
				barked = true
			duel.take_damage(40)
			_check_quiet(duel.health == duel.max_health, "a second hit during the evade does nothing")
		else:
			landed += 1
	_check(evaded > 0 and landed > evaded, "Donat evades some hits, fewer than half (%d evaded, %d landed)" % [evaded, landed])
	_check(barked, "and now and then says something about it")
	_end_duel_evade(duel)
	duel._evade_pause = 0.0
	duel.glitch_meter = float(glitch["evade_cost"]) - 1.0
	var no_meter_landed := 0
	for i in 20:
		duel.health = duel.max_health
		duel.take_damage(40)
		if duel.health < duel.max_health:
			no_meter_landed += 1
	_check(no_meter_landed == 20, "with too little meter every hit lands")
	duel.glitch_meter = meter_max
	duel._evade_pause = 0.0
	duel.health = duel.max_health
	duel.take_damage(40)
	if duel.evading():
		duel.take_damage(40)
	await _frames(int(SmokvaBrawler.DONAT_EVADE_PAUSE * 60.0) + 2)
	_check(not duel.evading() and duel.collision_layer == 8, "the evade wears off")
	duel.health = duel.max_health

	# Furious, his double slash is a combo with a warning before each slash.
	_reset_duel(duel)
	duel.health = int(duel.max_health * 0.7)
	duel.glitch_meter = meter_max
	duel.global_position = line[0]
	player.global_position = line[0] + line[1] * 24.0
	await get_tree().physics_frame
	duel._step_in_wait = 100.0
	duel._start_slash_warning(player)
	var warnings := 1
	var arc := duel._warning
	var combo_seen := false
	var meter_at_combo := INF
	for i in 200:
		_keep_player_up()
		await get_tree().physics_frame
		if duel._combo and not combo_seen:
			meter_at_combo = duel.glitch_meter
		combo_seen = combo_seen or duel._combo
		if duel._warning != arc and duel._warning is SlashArc:
			warnings += 1
			arc = duel._warning
		if duel.power_state == SmokvaBrawler.Power.OPEN or duel.power_state == SmokvaBrawler.Power.NONE:
			break
	_check(combo_seen and warnings == int(glitch["combo_hits"]), "furious, Donat slashes a combo of %d, each warned (%d warnings)" % [int(glitch["combo_hits"]), warnings])
	_check(meter_at_combo <= meter_max - float(glitch["combo_cost"]) + 1.0, "the combo costs combo_cost")
	var drops: Array[int] = []
	duel._combo = true
	for i in int(glitch["combo_hits"]):
		GameState.restore_health()
		player._invulnerability = 0.0
		duel._slash_index = i
		duel._dash_direction = (player.global_position - duel.global_position).normalized()
		var before := GameState.health
		duel._slash()
		drops.append(before - GameState.health)
	duel._end_slash_series()
	_check(drops.size() == 3 and drops[0] < drops[1] and drops[1] < drops[2], "each slash of the combo hurts more (%s)" % str(drops))

	# Without the meter for a combo he slashes twice, as before.
	_reset_duel(duel)
	duel.health = int(duel.max_health * 0.7)
	duel.glitch_meter = 0.0
	player.global_position = duel.global_position + line[1] * 24.0
	duel._start_slash_warning(player)
	warnings = 1
	arc = duel._warning
	combo_seen = false
	for i in 200:
		_keep_player_up()
		await get_tree().physics_frame
		combo_seen = combo_seen or duel._combo
		if duel._warning != arc and duel._warning is SlashArc:
			warnings += 1
			arc = duel._warning
		if duel.power_state == SmokvaBrawler.Power.OPEN or duel.power_state == SmokvaBrawler.Power.NONE:
			break
	_check(not combo_seen and warnings == 2, "without the meter for a combo he slashes twice (%d warnings)" % warnings)

	# Losing to him resets every glitch.
	duel.glitch_meter = 10.0
	duel._glitch_dash = true
	duel._combo = true
	duel._followups = 2
	duel.reset_after_player_defeat()
	_check(not duel._glitch_dash and not duel._combo and duel._followups == 0 and not duel.evading() and is_equal_approx(duel.glitch_meter, meter_max), "reset_after_player_defeat clears his glitching")
	duel.glitch_meter = 0.0
	duel.take_damage(100000)
	_check(duel.health == 1, "Donat still does not go down")

# ---------- Helpers ----------

## Crosscut: after a dash the attack key cuts back along the dash line and
## hits whoever stands on it, once; nobody off the line is touched.
func _crosscut_checks(donat: DonatFighter, line: Array) -> void:
	var glitch: Dictionary = GameData.GLITCH
	var dash_distance := float(glitch["dash_distance"])
	donat.controlled = true
	donat.crosscut_enabled = false
	donat.global_position = line[0]
	donat.facing = line[1]
	donat.glitch_meter = donat.glitch_meter_max()
	donat._cooldown = 0.0
	await get_tree().physics_frame
	donat.glitch_dash()
	await _frames(30)
	_check(not GameState.defeated_persistent_enemies.has(DonatFighter.LEDOMAT_CAPTAIN_FLAG) and not donat.can_crosscut(), "before Ledomat a dash opens no Crosscut")

	donat.crosscut_enabled = true
	donat.global_position = line[0]
	donat.facing = line[1]
	donat.glitch_meter = donat.glitch_meter_max()
	donat._cooldown = 0.0
	await get_tree().physics_frame
	var on_line := _make_dummy(donat.global_position + (line[1] as Vector2) * dash_distance * 0.5)
	var off_line := _make_dummy(donat.global_position + (line[1] as Vector2) * dash_distance * 0.5 + (line[1] as Vector2).orthogonal() * (DonatFighter.CROSSCUT_WIDTH + 14.0))
	await get_tree().physics_frame
	donat.glitch_dash()
	await _frames(30)
	_check(not donat.dashing() and donat.can_crosscut(), "with Crosscut a dash opens the cut-back window")
	_check(on_line.health == on_line.max_health, "dashing through an opponent does not hurt him by itself")
	var expected := roundi(donat.strike_damage * DonatFighter.CROSSCUT_SHARE)
	donat._strike(null)
	_check(on_line.max_health - on_line.health == expected, "the attack key cuts back along the dash: %d damage on the line (wanted %d)" % [on_line.max_health - on_line.health, expected])
	_check(off_line.health == off_line.max_health, "an opponent off the dash line is not hit")
	_check(not donat.can_crosscut(), "one Crosscut per dash")

	donat.global_position = line[0]
	donat.facing = line[1]
	donat.glitch_meter = donat.glitch_meter_max()
	donat._cooldown = 0.0
	await get_tree().physics_frame
	donat.glitch_dash()
	await _frames(20 + int(DonatFighter.CROSSCUT_SECONDS * 60.0) + 4)
	_check(not donat.can_crosscut(), "the Crosscut window closes after %.1f s" % DonatFighter.CROSSCUT_SECONDS)

	# His AI dashes through and cuts back on its own when the line holds an opponent.
	donat.controlled = false
	donat.global_position = line[0]
	donat.facing = line[1]
	donat.glitch_meter = donat.glitch_meter_max()
	donat._cooldown = 0.0
	await get_tree().physics_frame
	var before := on_line.health
	donat.glitch_dash()
	await _frames(30)
	_check(before - on_line.health == expected, "his AI cuts back by itself after dashing through an opponent")
	on_line.queue_free()
	off_line.queue_free()

	# Up close his AI picks the Crosscut dash itself, not only the cut back.
	var old_order: String = donat.order
	var old_fights: bool = donat.fights
	donat.order = "attack"
	donat.fights = true
	donat.global_position = line[0]
	donat.facing = line[1]
	donat.glitch_meter = donat.glitch_meter_max()
	donat._cooldown = 0.0
	donat._ai_pause = 0.0
	var close := _make_dummy(line[0] + (line[1] as Vector2) * 20.0)
	var made := donat.crosscuts_made
	for i in 360:
		await get_tree().physics_frame
		if donat.crosscuts_made > made:
			break
	_check(donat.crosscuts_made > made, "with an opponent in reach his AI dashes through and makes a Crosscut on its own (%d made)" % (donat.crosscuts_made - made))
	close.queue_free()
	donat.order = old_order
	donat.fights = old_fights
	donat._ai_pause = 0.0
	await _frames(40)
	donat.crosscut_enabled = false
	donat.controlled = true

func _make_fighter() -> DonatFighter:
	var donat := DonatFighter.new()
	donat.name = "TestDonat"
	donat.configure("donat", "Donat", ART, _open_line(60.0)[0], "sword", 1, world)
	donat.max_health = 320
	donat.health = 320
	donat.armor = 3
	donat.speed = 92.0
	donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	donat.strike_cooldown = 1.1
	donat.get_up_seconds = 5.0
	world.actors_root.add_child(donat)
	# A fixed seed keeps his chance-based choices the same on every run.
	donat._rng.seed = 7
	donat.set_order("hold")
	return donat

## An enemy that stands still and takes hits, without armor.
func _make_dummy(at: Vector2) -> Enemy:
	_dummies += 1
	var dummy := Enemy.new()
	dummy.configure("republic_swordsman", ART, at, "test_glitch_dummy_%d" % _dummies)
	dummy.definition["armor"] = 0
	dummy.max_health = 100000
	dummy.health = 100000
	world.actors_root.add_child(dummy)
	dummy.process_mode = Node.PROCESS_MODE_DISABLED
	return dummy

func _reset_duel(duel: SmokvaBrawler) -> void:
	duel._clear_warning()
	duel.power_state = SmokvaBrawler.Power.NONE
	duel.state = Enemy.State.CHASE
	duel._end_slash_series()
	duel._glitch_dash = false
	duel._step_out = 0.0
	duel._stepping_in = false
	duel._step_in_wait = 100.0
	duel._far_time = 0.0
	duel._glitch_dash_cooldown = 100.0
	duel.health = duel.max_health

func _end_duel_evade(duel: SmokvaBrawler) -> void:
	if duel.evading():
		duel._end_evade()

## Keeps the player from being knocked out, which would end the duel.
func _keep_player_up() -> void:
	if GameState.health < GameState.max_health:
		GameState.restore_health()

func _afterimages() -> int:
	return world.actors_root.get_children().filter(func(node) -> bool: return node is Sprite2D and not node.is_queued_for_deletion() and (node as Sprite2D).modulate.r < 0.5 and (node as Sprite2D).modulate.b > 0.9).size()

func _keys_for(direction: Vector2) -> Array[String]:
	var keys: Array[String] = []
	if direction.x > 0.38:
		keys.append("move_right")
	elif direction.x < -0.38:
		keys.append("move_left")
	if direction.y > 0.38:
		keys.append("move_down")
	elif direction.y < -0.38:
		keys.append("move_up")
	return keys

## [spot, direction]: a yard spot with `length` of open, walkable ground along
## `direction`, and some room round it.
func _open_line(length: float) -> Array:
	var space := world.get_world_2d().direct_space_state
	var door := world.marker("bar_door")
	for y in range(40, 241, 16):
		for x in range(-160, 161, 16):
			var spot: Vector2 = door + Vector2(x, y)
			if not _walkable_round(spot):
				continue
			for i in 8:
				var direction := Vector2.from_angle(TAU * i / 8.0)
				var ok := true
				var distance := 0.0
				while distance <= length + 12.0 and ok:
					ok = _walkable_round(spot + direction * distance)
					distance += 4.0
				if not ok:
					continue
				for side in [-6.0, 0.0, 6.0]:
					var offset: Vector2 = direction.orthogonal() * side + Vector2(0, -3)
					var ray := PhysicsRayQueryParameters2D.create(spot + offset, spot + offset + direction * (length + 12.0), 1 | 16)
					if not space.intersect_ray(ray).is_empty():
						ok = false
				if ok:
					return [spot, direction]
	_check(false, "found %d px of open yard" % int(length))
	return [door + Vector2(0, 120), Vector2.RIGHT]

func _walkable_round(point: Vector2) -> bool:
	for offset in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 5), Vector2(0, -5)]:
		if not world.tiled_loader.is_walkable_position(point + offset):
			return false
	return true

## [spot, direction, distance]: a walkable spot with a wall 20 to 45 px away
## along `direction`.
func _near_wall() -> Array:
	var space := world.get_world_2d().direct_space_state
	var door := world.marker("bar_door")
	for y in range(40, 241, 8):
		for x in range(-160, 161, 8):
			var spot: Vector2 = door + Vector2(x, y)
			if not _walkable_round(spot):
				continue
			for i in 8:
				var direction := Vector2.from_angle(TAU * i / 8.0)
				var ray := PhysicsRayQueryParameters2D.create(spot + Vector2(0, -3), spot + Vector2(0, -3) + direction * 45.0, 1 | 16)
				var hit := space.intersect_ray(ray)
				if hit.is_empty():
					continue
				var distance := spot.distance_to(Vector2(hit["position"]) + Vector2(0, 3))
				if distance < 20.0:
					continue
				return [spot, direction, distance]
	return []

func _frames(count: int) -> void:
	for i in count:
		_keep_player_up()
		await get_tree().physics_frame

var _quiet_failed := {}

func _check_quiet(ok: bool, message: String) -> void:
	if ok or _quiet_failed.has(message):
		return
	_quiet_failed[message] = true
	_check(false, message)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Donat powers smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
