extends Node

## Gregorio on the volcano top (GregorioSummitFighter) against the MC, in
## Phoenix: the stages, the plates cracking off at each quarter of his health,
## the Ground Wave, the fireballs, the Brine Cutter draining the glitch meter
## and halving its refill for 6 s (a second hit starts the 6 s again), the
## Banishing sword doing nothing to a Brine, the pocket gag before the Cutter,
## drive_rod, and the Oath Seal holding a body and letting it go.
## Short checks only: no whole fight is played.

var game: Node
var ui: GameUI
var world: PhoenixWorld
var player: Player
var checks := 0
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "this test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	for flag: String in [GameState.PASSAGE_FLAG, GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			GameState.BAVARIN_UNLOCK_FLAG, GameState.SKAMP_UNLOCK_FLAG, GameState.AMBAR_UNLOCK_FLAG, "smokva_donat_joined", "skamp_opto_joined"]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["julius_erased", "dream_done"]:
		GameState.defeated_persistent_enemies.append("ambar_" + flag)
	for flag: String in ["greeted", "arrived", "parade_done", "gregorio_met"]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(GameState.BRINE_FLAG)
	# The MC knows Glitching III by the volcano top, so the meter shows.
	GameState.learn_glitch(3)
	game._on_story_travel_requested("phoenix")
	await _frames(3)
	ui.cancel_scene()
	world = game.world as PhoenixWorld
	_check(world != null, "in Phoenix")
	if world == null:
		_finish()
		return
	for companion in [world.party_donat, world.party_opto]:
		if is_instance_valid(companion):
			companion.process_mode = Node.PROCESS_MODE_DISABLED
			companion.visible = false
			companion.remove_from_group("party_target")
	player = world.player
	# Phoenix's own soldiers keep out of it: only Gregorio's blows count here.
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy:
			node.process_mode = Node.PROCESS_MODE_DISABLED
			node.visible = false
			node.remove_from_group("damageable")
	# A lot of health, so every blow can be counted and none ends the test.
	GameState.max_health = 5000
	GameState.health = 5000
	var at := world.tiled_loader.nearest_walkable_position(world.marker("square_party") + Vector2(0, -60))
	var gregorio := GregorioSummitFighter.new()
	world.actors_root.add_child(gregorio)
	gregorio.setup(at, world)
	gregorio.fight(player)
	gregorio.hold_for_scene(true)
	gregorio._equip("halberd")
	player.global_position = at + Vector2(24, 0)
	await _frames(2)
	await _check_setup(gregorio)
	await _check_plates(gregorio)
	await _check_wave(gregorio)
	await _check_wall(gregorio)
	await _check_fireballs(gregorio)
	await _check_cutter(gregorio)
	await _check_banishing(gregorio)
	await _check_rod(gregorio)
	await _check_seal(gregorio)
	await _check_three(gregorio)
	_finish()

func _check_setup(gregorio: GregorioSummitFighter) -> void:
	_check(is_equal_approx(gregorio.read_chance, GregorioSummitFighter.SUMMIT_READ_CHANCE), "his evade reads %d%% of blows" % roundi(GregorioSummitFighter.SUMMIT_READ_CHANCE * 100))
	gregorio.read_chance = 0.0
	_check(gregorio.max_health == GregorioSummitFighter.SUMMIT_HEALTH and gregorio.health == GregorioSummitFighter.SUMMIT_HEALTH, "he has %d health" % GregorioSummitFighter.SUMMIT_HEALTH)
	_check(gregorio.is_in_group("damageable") and not gregorio.is_in_group("party_target"), "the MC can hit him and the hackers do not take him for an ally")
	var stages: Array[int] = []
	gregorio.stage_changed.connect(func(n: int) -> void: stages.append(n))
	for n in [1, 2, 3]:
		gregorio.set_stage(n)
	_check(gregorio.stage == 3 and stages == [2, 3], "set_stage steps 1 → 2 → 3 (%s)" % [stages])
	gregorio.set_stage(1)

func _check_plates(gregorio: GregorioSummitFighter) -> void:
	var shares: Array[float] = []
	gregorio.health_share_changed.connect(func(share: float) -> void: shares.append(share))
	var cracked: Array[int] = []
	gregorio.plate_cracked.connect(func(n: int) -> void: cracked.append(n))
	# Outside an opening the plate turns most of a blow.
	var before := gregorio.health
	gregorio.take_damage(100, player.global_position)
	var guarded := before - gregorio.health
	_check(not gregorio.is_open() and guarded == GameData.armored_damage(20, gregorio.armor) and gregorio.guarded_hits == 1, "the plate turns a blow: 100 becomes %d" % guarded)
	gregorio._open(0.5)
	before = gregorio.health
	gregorio.take_damage(100, player.global_position)
	_check(before - gregorio.health == GameData.armored_damage(100, gregorio.armor), "in an opening it lands in full (%d)" % (before - gregorio.health))
	gregorio._close()
	_check(shares.size() == 2 and is_equal_approx(shares[1], gregorio.health_share()), "health_share_changed follows his health")
	# One blow over each quarter mark.
	var plates_before := get_tree().get_nodes_in_group("kizaru_plate").size()
	for quarter in [0.75, 0.5, 0.25]:
		gregorio.health = int(gregorio.max_health * quarter) + 5
		gregorio.take_damage(200, player.global_position)
		await _frames(1)
	_check(cracked == [1, 2, 3] and gregorio.cracks == 3, "a plate cracks off at 3/4, 1/2 and 1/4 (%s)" % [cracked])
	_check(get_tree().get_nodes_in_group("kizaru_plate").size() - plates_before == 3, "three plate pieces fall to the floor")
	_check(gregorio._plate_edges.left == 0, "no plate edges left at his shoulders or hem")
	_check(is_equal_approx(gregorio.guard_share(), 0.5), "the plate now turns less: he takes %.1f of a blow" % gregorio.guard_share())
	gregorio.health = gregorio.max_health
	gregorio._crack_pending = false
	# The glitch evade of his training bout: a blow he reads goes through him.
	gregorio.read_chance = 1.0
	gregorio._read_hold = 0.0
	gregorio._evade_cooldown = 0.0
	before = gregorio.health
	gregorio.take_damage(100, player.global_position)
	_check(gregorio.evading() and gregorio.health == before and gregorio.evades >= 1, "a blow he reads he phases through (read_chance %.2f)" % GregorioSummitFighter.SUMMIT_READ_CHANCE)
	await _frames(roundi((GregorioFighter.EVADE_SECONDS + GregorioFighter.EVADE_COOLDOWN) * 60.0) + 2)
	_check(not gregorio.evading() and gregorio.collision_layer == 8, "after the evade he can be hit again (layer %d)" % gregorio.collision_layer)
	gregorio.read_chance = 0.0
	gregorio._read_hold = 0.0

func _check_wave(gregorio: GregorioSummitFighter) -> void:
	_place(gregorio, Vector2(90, 0))
	GameState.health = 5000
	gregorio.hold_for_scene(false)
	gregorio.start_wave(player.global_position)
	_check(gregorio._move == "wave" and is_instance_valid(gregorio._warning), "the Ground Wave shows its line first")
	await _frames(roundi(GregorioSummitFighter.WAVE_WARN * 60.0) + 30)
	gregorio.hold_for_scene(true)
	_check(gregorio.waves == 1 and GameState.health < 5000, "the red Ground Wave runs through the MC (%d)" % (5000 - GameState.health))
	gregorio.clear_effects()
	await _frames(45)

func _check_wall(gregorio: GregorioSummitFighter) -> void:
	_place(gregorio, Vector2(70, 0))
	gregorio.hold_for_scene(false)
	gregorio.start_wall(player.global_position)
	_check(gregorio._move == "wall" and gregorio._warning is GregorioSummitFighter.CellOutline, "the Ground Wall's tiles are outlined first")
	await _frames(roundi(GregorioSummitFighter.WALL_WARN * 60.0) + 4)
	gregorio.hold_for_scene(true)
	var rect := gregorio.last_wall.wall_rect() if is_instance_valid(gregorio.last_wall) else Rect2()
	_check(gregorio.walls == 1 and rect.position.x > player.global_position.x - 4.0 and rect.position.x < player.global_position.x + 30.0, "the wall rises just behind the MC (%s, MC at %s)" % [rect, player.global_position])
	gregorio.clear_effects()
	await _frames(30)

func _check_fireballs(gregorio: GregorioSummitFighter) -> void:
	gregorio.set_stage(2)
	_place(gregorio, Vector2(100, 0))
	GameState.health = 5000
	gregorio.hold_for_scene(false)
	gregorio._start_fireballs(player)
	await _frames(2)
	var spots := get_tree().get_nodes_in_group("gregorio_fire")
	_check(spots.size() == GregorioSummitFighter.FIREBALL_COUNT, "three rings mark where the fireballs land")
	await _frames(roundi((GregorioSummitFighter.FIREBALL_WINDUP + GregorioSummitFighter.FIREBALL_FLIGHT) * 60.0) + 4)
	gregorio.hold_for_scene(true)
	var burning := 0
	for spot in get_tree().get_nodes_in_group("gregorio_fire"):
		if (spot as GregorioSummitFighter.FireSpot).burning():
			burning += 1
	_check(GameState.health < 5000 and burning >= 1, "the first fireball lands on the MC (%d) and leaves a burning patch" % (5000 - GameState.health))
	gregorio.clear_effects()
	await _frames(45)

func _check_cutter(gregorio: GregorioSummitFighter) -> void:
	_place(gregorio, Vector2(20, 0))
	gregorio._equip("brine_cutter")
	gregorio._move_aim = Vector2.RIGHT
	var full := player.glitch_meter_max()
	player.glitch_meter = full
	gregorio._land_sweep(GregorioSummitFighter.CUTTER_REACH, GregorioSummitFighter.CUTTER_DAMAGE, true)
	_check(gregorio.cutter_hits == 1 and is_equal_approx(player.glitch_meter, full * 0.75), "the Brine Cutter takes a quarter of the meter (%.1f of %.0f)" % [player.glitch_meter, full])
	_check(player.glitch_refill_slowed() and is_equal_approx(player.glitch_refill_per_second(), float(GameData.GLITCH.refill_per_second) * 0.5), "and halves its refill (%.1f/s)" % player.glitch_refill_per_second())
	player.glitch_meter = 10.0
	await _frames(60)
	_check(absf(player.glitch_meter - (10.0 + float(GameData.GLITCH.refill_per_second) * 0.5)) < 0.6, "the meter refills at half speed (%.1f in 1 s)" % (player.glitch_meter - 10.0))
	_check(ui._glitch_fill_slowed, "the meter shows red meanwhile")
	await _frames(120)
	# A second hit 3 s in starts the 6 s again.
	gregorio._land_sweep(GregorioSummitFighter.CUTTER_REACH, GregorioSummitFighter.CUTTER_DAMAGE, true)
	_check(gregorio.cutter_hits == 2, "a second Cutter hit lands")
	await _frames(roundi(5.0 * 60.0))
	_check(player.glitch_refill_slowed(), "5 s after the second hit the refill is still slowed")
	await _frames(roundi(1.2 * 60.0))
	_check(not player.glitch_refill_slowed() and is_equal_approx(player.glitch_refill_per_second(), float(GameData.GLITCH.refill_per_second)), "after 6 s the refill is back to %.0f/s" % player.glitch_refill_per_second())
	await _frames(2)
	_check(not ui._glitch_fill_slowed, "and the meter is no longer red")

func _check_banishing(gregorio: GregorioSummitFighter) -> void:
	gregorio.set_stage(3)
	_place(gregorio, Vector2(30, 0))
	GameState.health = 5000
	gregorio._equip("")
	var landed: Array[Node2D] = []
	gregorio.banishing_landed.connect(func(on: Node2D) -> void: landed.append(on))
	gregorio.draw_banishing_sword()
	await _frames(roundi(GregorioSummitFighter.POCKET_HALBERD_SECONDS * 60.0) + 3)
	_check(gregorio.weapon_out == "banishing_sword", "the Banishing sword is in his hand")
	var spot := player.global_position
	var waited := 0
	while landed.is_empty() and waited < 240:
		await _frames(1)
		waited += 1
		if gregorio._move == "banish":
			player.global_position = spot
	_check(landed.size() == 1 and landed[0] == player, "the Banishing sword lands on the MC")
	_check(waited >= roundi(GregorioSummitFighter.BANISH_WINDUP * 60.0) - 2, "after a long wind-up (%.2f s)" % (waited / 60.0))
	_check(is_instance_valid(player) and player.is_inside_tree() and GameState.health == 5000 and player.global_position.distance_to(spot) < 1.0, "it does nothing to a Brine")
	_check(gregorio.waiting_for_scene and gregorio.banishing_tried, "he stands and waits for the scene")
	await _frames(30)
	# The pocket gag again: a wrong item first, then the Brine Cutter.
	gregorio.pocket_queue = ["cat"]
	gregorio.draw_brine_cutter()
	await _frames(2)
	_check(gregorio.pocket_item() == "cat" and gregorio.is_open(), "a cat comes out of the pocket first, and he is open")
	var timer := get_tree().create_timer(5.0)
	while gregorio.weapon_out != "brine_cutter" and timer.time_left > 0.0:
		await _frames(1)
	_check(gregorio.weapon_out == "brine_cutter" and gregorio._weapon_sprite.visible, "then the Brine Cutter")
	gregorio.hold_for_scene(true)

func _check_rod(gregorio: GregorioSummitFighter) -> void:
	var point := world.tiled_loader.nearest_walkable_position(gregorio.global_position + Vector2(-60, 0))
	var driven: Array[Vector2] = []
	gregorio.rod_driven.connect(func(p: Vector2) -> void: driven.append(p))
	var rod: Node2D = await gregorio.drive_rod(point)
	_check(is_instance_valid(rod) and driven.size() == 1, "drive_rod plants the Glitching Rod")
	_check(gregorio.global_position.distance_to(point) < 30.0, "after flying to the pulpit (%.0f px off)" % gregorio.global_position.distance_to(point))
	gregorio.hold_for_scene(true)

func _check_seal(gregorio: GregorioSummitFighter) -> void:
	var held := Enemy.new()
	var spot := world.tiled_loader.nearest_walkable_position(gregorio.global_position + Vector2(0, 50))
	held.configure("wolf", "res://art/concepts/source/wolf.png", spot, "oath_dummy_%d" % randi())
	world.actors_root.add_child(held)
	await _frames(2)
	spot = held.global_position
	var seal: OathSeal = await gregorio.stamp_oath_seal(held)
	_check(seal != null and seal.holding() and OathSeal.holds(held), "the Oath Seal holds the body")
	_check(not held.is_physics_processing(), "it cannot move or act")
	var ghosts := 0
	for child in held.get_children():
		if child.name.begins_with("OathGhost"):
			ghosts += 1
	_check(ghosts == 2, "it glitches in red and white (%d copies)" % ghosts)
	held.global_position += Vector2(30, 0)
	await _frames(2)
	_check(held.global_position.distance_to(seal._at) < 0.5, "a push does not carry it off")
	var freed: Array[Node2D] = []
	seal.released.connect(func(body: Node2D) -> void: freed.append(body))
	seal.release()
	_check(freed == [held] and held.is_physics_processing() and not OathSeal.holds(held), "release frees it")
	var copies := 0
	for child in held.get_children():
		if child.name.begins_with("OathGhost") and not child.is_queued_for_deletion():
			copies += 1
	_check(copies == 0, "and the red and white copies go")
	await _frames(roundi(OathSeal.BREAK_SECONDS * 60.0) + 4)
	_check(not is_instance_valid(seal), "the broken seal is gone after its break")
	held.queue_free()

## The MC, Donat and Opto against him together: he goes for the nearest, the
## Banishing sword only for the MC, and the Brine Cutter drains the MC's meter
## alone, even while the player is in Donat's body.
func _check_three(gregorio: GregorioSummitFighter) -> void:
	var donat := world.party_donat
	var opto := world.party_opto
	_check(is_instance_valid(donat) and is_instance_valid(opto), "Donat and Opto are in the party")
	if not is_instance_valid(donat) or not is_instance_valid(opto):
		return
	for companion: RaidSoldier in [donat, opto]:
		companion.visible = true
		companion.add_to_group("party_target")
		companion.health = companion.max_health
	gregorio.hold_for_scene(true)
	gregorio._equip("halberd")
	var at := gregorio.global_position
	player.global_position = at + Vector2(0, 120)
	donat.global_position = at + Vector2(40, 0)
	opto.global_position = at + Vector2(-90, 0)
	gregorio._retarget_left = 0.0
	_check(gregorio.fighters().size() == 3, "he fights all three (%d)" % gregorio.fighters().size())
	_check(gregorio._pick_target() == donat, "he goes for the nearest: Donat")
	opto.global_position = at + Vector2(-30, 0)
	gregorio._retarget_left = 0.0
	_check(gregorio._pick_target() == donat, "Opto 10 px nearer is not enough to turn him")
	opto.global_position = at + Vector2(-12, 0)
	gregorio._retarget_left = 0.0
	_check(gregorio._pick_target() == opto, "Opto well nearer: he turns to Opto")
	opto.global_position = at + Vector2(-60, 0)
	player.global_position = at + Vector2(0, 8)
	gregorio._retarget_left = 0.0
	_check(gregorio._pick_target() == player, "then to the MC when the MC is nearest")
	# Wall and fireballs aimed at a companion.
	gregorio.start_wall(donat.global_position)
	_check(gregorio._move == "wall", "a wall can be aimed behind Donat")
	gregorio._cancel_move()
	# His evade reads a blow from a companion the computer moves.
	donat.global_position = at + Vector2(16, 0)
	donat._cooldown = 0.0
	donat.controlled = false
	_check(gregorio.seconds_to_next_hit() <= GregorioFighter.EVADE_LEAD, "his evade sees Donat's blow coming")
	# The Brine Cutter on Donat: full damage, the MC's meter untouched.
	player.global_position = at + Vector2(0, 120)
	opto.global_position = at + Vector2(-90, 0)
	player.glitch_meter = player.glitch_meter_max()
	player.slow_glitch_refill(1.0, 0.0)
	gregorio._equip("brine_cutter")
	gregorio._move_aim = Vector2.RIGHT
	var donat_health := donat.health
	gregorio._land_sweep(GregorioSummitFighter.CUTTER_REACH, GregorioSummitFighter.CUTTER_DAMAGE, true)
	_check(donat_health - donat.health == GameData.armored_damage(GregorioSummitFighter.CUTTER_DAMAGE, donat.armor), "the Cutter hits Donat in full (%d)" % (donat_health - donat.health))
	_check(is_equal_approx(player.glitch_meter, player.glitch_meter_max()) and not player.glitch_refill_slowed(), "and leaves the MC's meter alone")
	# The player in Donat's body, the MC's body moved by the computer: a Cutter
	# hit on the MC's body still drains the MC's meter.
	var index := world.party.companions.find(donat) + 1
	_check(index > 0 and world.party.select(index) and world.controlled_actor() == donat, "the player is in Donat's body")
	await _frames(2)
	donat.global_position = at + Vector2(0, -60)
	_place(gregorio, Vector2(20, 0))
	gregorio._move_aim = Vector2.RIGHT
	var full := player.glitch_meter_max()
	player.glitch_meter = full
	var hits := gregorio.cutter_hits
	gregorio._land_sweep(GregorioSummitFighter.CUTTER_REACH, GregorioSummitFighter.CUTTER_DAMAGE, true)
	_check(gregorio.cutter_hits == hits + 1 and absf(player.glitch_meter - full * 0.75) < 0.5 and player.glitch_refill_slowed(), "the Cutter on the MC's body drains the MC's meter (%.1f)" % player.glitch_meter)
	await _frames(60)
	_check(player.glitch_meter > full * 0.75 + 7.0 and player.glitch_meter < full * 0.75 + 9.0, "and the MC's meter refills at half speed while the player is away (%.1f)" % player.glitch_meter)
	world.party.select(0)
	player.slow_glitch_refill(1.0, 0.0)
	# Donat's dodge reads Gregorio's blows (GameWorld.PARTY_FOE, as KySummit
	# sets it), and only blows under way.
	gregorio.add_to_group(GameWorld.PARTY_FOE)
	player.global_position = at + Vector2(0, 120)
	donat.global_position = at + Vector2(20, 0)
	gregorio._equip("halberd")
	gregorio.facing = Vector2.RIGHT
	# A wave of his that has run out and been freed is skipped.
	var spent := GregorioSummitFighter.RedWave.new()
	gregorio._keep_effect(spent)
	spent.free()
	_check(gregorio.seconds_until_hit(donat) == INF, "a freed effect of his is skipped")
	_check(donat.seconds_to_next_hit() == INF, "with no blow under way Donat sees nothing coming")
	gregorio._begin_move("sweep", GregorioSummitFighter.SWEEP_WINDUP)
	var coming := donat.seconds_to_next_hit()
	_check(coming <= GregorioSummitFighter.SWEEP_WINDUP + 0.001, "Donat sees the halberd sweep coming (%.2f s)" % coming)
	gregorio._cancel_move()
	gregorio._begin_move("banish", GregorioSummitFighter.BANISH_WINDUP)
	_check(donat.seconds_to_next_hit() == INF, "the Banishing swing is not a blow at Donat")
	gregorio._cancel_move()
	gregorio.remove_from_group(GameWorld.PARTY_FOE)
	# The Banishing sword goes for the MC, past Donat standing nearer.
	var landed: Array[Node2D] = []
	gregorio.banishing_landed.connect(func(on: Node2D) -> void: landed.append(on))
	donat.global_position = at + Vector2(-14, 0)
	donat.health = donat.max_health
	if donat.has_meta(GameState.HIT_FROM_META):
		donat.remove_meta(GameState.HIT_FROM_META)
	_place(gregorio, Vector2(34, 0))
	var mc_health := GameState.health
	gregorio._equip("banishing_sword")
	gregorio.hold_for_scene(false)
	var spot := player.global_position
	var waited := 0
	while landed.is_empty() and waited < 240:
		await _frames(1)
		waited += 1
		player.global_position = spot
		donat.global_position = at + Vector2(-14, 0)
	gregorio.hold_for_scene(true)
	_check(landed == [player], "the Banishing sword is swung at the MC, not at Donat nearer")
	_check(gregorio._move_aim.dot(Vector2.RIGHT) > 0.9, "aimed his way")
	gregorio.fight(donat)
	gregorio.hold_for_scene(true)
	_check(gregorio._mc() == player and gregorio.fighters().has(donat), "fight(Donat) leaves the MC the Banishing sword's only mark")
	gregorio.fight(player)
	gregorio.hold_for_scene(true)
	# Every blow of his marks where it came from (GameState.note_hit).
	_check(not donat.has_meta(GameState.HIT_FROM_META) and GameState.health == mc_health, "nobody is hurt by it")

## Puts the MC `offset` from Gregorio, with the meter full and no blow pending.
func _place(gregorio: GregorioSummitFighter, offset: Vector2) -> void:
	player.global_position = gregorio.global_position + offset
	player.velocity = Vector2.ZERO
	player._invulnerability = 0.0

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)
	else:
		print("ok   " + message)

func _finish() -> void:
	print("Gregorio summit smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
