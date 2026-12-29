extends Node

## The rock and the Krizmani's ambush (KrizmaniRockWorld, Krizman):
##  - a Phoenix save on the journey with the Coyotes beaten opens the rock; the
##    landing plays once and is saved;
##  - then the camp: the three sit round a fire and talk while Greblo and his
##    seven creep in from the boulders, hard to see; then the ambush (Greblo's
##    lines), saved, and the fight: Greblo and seven Krizmani, team 1;
##  - under the potion a Krizman is very hard to see but not gone (HIDDEN_ALPHA),
##    unseen by the party's fighters; a hit shows him, and he drinks again;
##  - Tvrdium: a melee blow sends a quarter back to whoever struck;
##  - Banishing: Donat is banished out of the fight; the MC, a Brine, is not;
##    a glitching Donat passes through; the crossbow's bolt banishes Opto; Opto's
##    shield holds; Greblo's lunge rushes along its line;
##  - a knockout starts the fight again, the banished back; a load mid-fight
##    starts it again;
##  - Greblo withdraws at a quarter of his health and his men go with him; the
##    win plays, is saved, and a load after it stays on the rock, with no fight.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	for flag in [PhoenixFleetHome.HOME_FLAG, PhoenixFleetHome.WON_FLAG, FlagshipWorld.DONE_FLAG, PhoenixAftermath.HOME_FLAG, PhoenixAftermath.PLAN_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	game._on_story_travel_requested("phoenix")
	await _frames(8)
	await _end_scenes()
	_check(game.world is PhoenixWorld and GameState.save_game(false), "a Phoenix game after the plan, saved")
	for flag in [CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	_check(game.world_area("phoenix", "exterior") == "krizmani_rock", "a Phoenix save with the Coyotes beaten opens the rock")
	game._switch_world("phoenix", false, Vector2.ZERO, "krizmani_rock")
	await _frames(6)
	var world := game.world as KrizmaniRockWorld
	if world == null:
		_check(false, "the rock opens")
		_finish()
		return
	_check(ui.scene_playing() and _said() == KrizmaniRockWorld.LAND_LINES, "the Lasta lands on the rock")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag(KrizmaniRockWorld.LANDED_FLAG) and _saved("phoenix_krizmani_landed") and world.fight == "", "the landing is saved; no fight yet")
	# Looking round: the memorial, the two "statues" on their plinths, the rest out of sight.
	var statues := world.foes.filter(func(foe: Enemy) -> bool: return foe.has_meta("plinth"))
	var creeping := world.foes.filter(func(foe: Enemy) -> bool: return not foe.has_meta("plinth"))
	_check(not ui.scene_playing() and world.spots.size() == 7 and world.spots.values().all(func(spot: Node) -> bool: return spot.is_in_group("interactable")), "free to look round the memorial, and to sit by the fire")
	_check(statues.size() == 3 and statues.all(func(foe: Enemy) -> bool: return (foe as Krizman).statue and foe.modulate.a == 1.0 and not foe.is_in_group("damageable") and ["rock_statue_2_at", "rock_statue_3_at", "rock_statue_4_at"].any(func(id: String) -> bool: return foe.global_position.distance_to(world.marker(id)) < 3.0)), "three Krizmani stand on plinths by the Way as stone Krizmani, not to be hit")
	_check(creeping.size() == 5 and creeping.all(func(foe: Enemy) -> bool: return not foe.visible and foe.collision_layer == 0 and not foe.is_in_group("damageable")), "the others wait out of sight, in nobody's way")
	await _frames(90)
	_check(world.nearest_hostile(statues[0].global_position, 400.0) == null and world.party_donat.order == "follow" and world.party_opto.order == "follow" and statues.all(func(foe: Enemy) -> bool: return foe.health == foe.max_health), "Donat and Opto leave the statues alone (nothing to fight yet)")
	_check(not world.fire.visible, "the Senate's Flame is cold")
	world._on_spot("kristof")
	_check(ui.scene_playing() and _said() == (KrizmaniRockWorld.LOOKS["kristof"][1] as Array), "Opto finds his father's statue: Senator Kristof, his shield raised")
	ui._end_scene(Callable())
	world._on_spot("kristof")
	_check(ui.scene_playing() and _said().size() == 1, "a second look is the description only")
	ui._end_scene(Callable())
	world._on_spot("stele")
	_check(ui.scene_playing() and String(_said()[1][1]).begins_with("THE FALL, YEAR 75"), "the stele tells the New Republic's Fall")
	ui._end_scene(Callable())
	await _frames(2)
	world._on_spot("fire")
	await _frames(2)
	# The camp: the three by the fire, talking, while the Krizmani creep in.
	_check(ui.scene_playing() and _said() == KrizmaniRockWorld.CAMP_LINES.map(func(pair: Array) -> Array: return ["" if String(pair[0]).begins_with("*") else pair[0], pair[1]]), "lighting the Senate's Flame: the Lastans talk")
	_check(world.spots.values().all(func(spot: Node) -> bool: return not spot.is_in_group("interactable")), "nothing else to use while they talk")
	_check(world.fire.visible, "Opto lights the Senate's Flame")
	var fire := world.marker("rock_fire_at")
	_check(world.player.global_position.distance_to(fire) < 40.0 and world.party_donat.global_position.distance_to(fire) < 40.0 and is_instance_valid(world.fire), "they sit on the stones round the fire")
	_check(world.foes.size() == 8 and creeping.all(func(foe: Enemy) -> bool: return foe.visible and foe.collision_layer != 0 and is_equal_approx(foe.modulate.a, 0.0 if foe.enemy_id == "greblo" else Krizman.HIDDEN_ALPHA)), "the Krizmani shimmer; Greblo starts completely invisible")
	var far := world.foes.map(func(foe: Enemy) -> float: return foe.global_position.distance_to(fire))
	var shimmer_focus: Array = ui._scene_lines.filter(func(line: Dictionary) -> bool: return line["speaker"] == "" and line["focus"] is Krizman).map(func(line: Dictionary) -> Node: return line["focus"])
	_check(shimmer_focus.size() == 3 and creeping.has(shimmer_focus[0]) and shimmer_focus[1] == statues[0] and shimmer_focus[2] == statues[1], "the narrator catches a shimmer, then one stone Krizman, then the other")
	await _frames(int(KrizmaniRockWorld.CREEP_SECONDS * 0.5 * 60.0))
	var closer := 0
	var directions := {}
	for k in world.foes.size():
		var foe: Enemy = world.foes[k]
		if not foe.has_meta("plinth") and foe.global_position.distance_to(fire) < float(far[k]) - 20.0:
			closer += 1
			var to: Vector2 = foe.global_position - fire
			directions[str(Vector2(signf(roundf(to.x / 60.0)), signf(roundf(to.y / 60.0))))] = true
	_check(closer == 5 and world.fight == "", "while they talk, the five creep in towards the fire (and nobody fights)")
	_check(directions.size() >= 4, "from all round the camp (%d directions)" % directions.size())
	for k in 4:
		ui.advance_scene()
	var gone := statues[0] as Krizman
	_check(not gone.statue and is_equal_approx(gone.modulate.a, Krizman.HIDDEN_ALPHA) and gone.is_in_group("damageable"), "halfway through, one stone Krizman is gone from his plinth (unseen now)")
	await _frames(180)
	_check(gone.global_position.distance_to(world.marker("rock_statue_2_at")) > 2.0, "and he creeps in too")
	var facing := (statues[1] as Krizman)._sprite.flip_h
	for k in 2:
		ui.advance_scene()
	_check((statues[1] as Krizman).statue and (statues[1] as Krizman)._sprite.flip_h != facing, "the other turns his head")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.fight == "rock" and ui.scene_playing() and _said() == KrizmaniRockWorld.AMBUSH_LINES, "then the bolt at Donat: the ambush")
	_check(_saved("phoenix_krizmani_ambush"), "the ambush is saved")
	var greblo_line: Dictionary = ui._scene_lines.filter(func(line: Dictionary) -> bool: return line["speaker"] == "Greblo")[0]
	_check(greblo_line["focus"] == world.greblo and world.greblo.modulate.a == 1.0, "Greblo steps out of the shimmer")
	_check(statues.all(func(foe: Enemy) -> bool: return not (foe as Krizman).statue), "the stone Krizmani left step down off their plinths: none stays a statue")
	await _end_scenes()
	_check(world.foes.size() == 8 and world.foes.all(func(foe: Enemy) -> bool: return foe is Krizman and world.teams.team_of(foe) == 1), "Greblo and seven Krizmani, team 1")
	_check(world.greblo.power == "lunge" and world.greblo.escape_share > 0.0, "Greblo lunges and withdraws when beaten")
	await _fight(world)
	_finish()

func _fight(world: KrizmaniRockWorld) -> void:
	await _frames(4)
	var krizman: Krizman = world.foes[1]
	# One thing at a time: everyone else holds still while he is tried.
	world._hold_fight(true)
	krizman.set_physics_process(true)
	_check(is_equal_approx(krizman.modulate.a, Krizman.HIDDEN_ALPHA) and krizman.modulate.a > 0.0 and krizman.visible and krizman.is_in_group("unseen"), "under the potion a Krizman is very hard to see, not gone")
	_check(not world.teams.is_targetable(krizman), "the party's fighters don't pick him while he is hidden")
	var found := world.nearest_hostile(krizman.global_position, 30.0)
	_check(found == krizman, "the MC can still find him")
	krizman.take_damage(5, Vector2.ZERO)
	await _frames(2)
	_check(krizman.modulate.a == 1.0 and not krizman.is_in_group("unseen") and world.teams.is_targetable(krizman), "a hit shows him")
	await _frames(int(Krizman.SEEN_SECONDS * 60.0) + 4)
	_check(is_equal_approx(krizman.modulate.a, Krizman.HIDDEN_ALPHA), "then he drinks again and fades")
	# Tvrdium: a melee blow comes a quarter back. (No shield over Donat, no glitch.)
	for node in world.actors_root.get_children():
		if node is OptoFighter.OptoShield:
			node.free()
	var donat := world.party_donat
	donat._evade_left = 0.0
	donat._combo_total = 0
	donat._dash_left = 0.0
	var donat_health := donat.health
	krizman.take_damage(40, donat.global_position)
	_check(donat.health < donat_health, "Tvrdium: Donat's blow comes back on him")
	# Banishing. (No shield over the MC, and no short invulnerability left from a hit.)
	for node in world.actors_root.get_children():
		if node is OptoFighter.OptoShield:
			node.free()
	world.player._invulnerability = 0.0
	var mc_health := GameState.health
	krizman.try_banish(world.player)
	_check(not world.banished.has(world.player) and GameState.health < mc_health, "Banishing does nothing to the MC, a Brine (only the blow)")
	donat.global_position = krizman.global_position + Vector2(30, 0)
	# A glitching hacker passes through; then, glitch over, he is banished.
	donat._evade_left = 0.5
	krizman.try_banish(donat)
	_check(not world.banished.has(donat), "a glitching Donat passes through the Banishing")
	donat._evade_left = 0.0
	donat._combo_total = 0
	donat._dash_left = 0.0
	krizman.try_banish(donat)
	await _frames(2)
	_check(world.banished.has(donat) and not donat.visible, "Banishing takes Donat out of the fight")
	var opto := world.party_opto
	opto.global_position = krizman.global_position + Vector2(60, 0)
	var bolt := Krizman.BanishingBolt.new(krizman, krizman.global_position + Vector2(8, -10), Vector2.RIGHT)
	world.actors_root.add_child(bolt)
	await _frames(30)
	_check(world.banished.has(opto), "the crossbow's Banishing bolt banishes Opto")
	# Greblo's lunge rushes along its line.
	var greblo := world.greblo
	greblo.set_physics_process(true)
	var start := greblo.global_position
	world.player.global_position = greblo.global_position + Vector2(-60, 0)
	greblo._begin_power(world.player)
	_check(greblo._warn_left > 0.0, "Greblo's lunge shows its line first")
	await _frames(int((Krizman.LUNGE_WARN + 0.6) * 60.0))
	_check(greblo.global_position.distance_to(start) > 40.0, "then he rushes along it")
	# A knockout starts the fight again, the banished back.
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(4)
	_check(world.fight == "rock" and ui.scene_playing() and _said() == KrizmaniRockWorld.LOST_LINES, "a knockout starts the fight again")
	await _end_scenes()
	_check(world.banished.is_empty() and world.party_donat.visible and world.party_opto.visible and world.foes.size() == 8, "Donat and Opto are back, and all eight again")
	# A load mid-fight starts it again.
	game._load_saved_game()
	await _frames(8)
	world = game.world as KrizmaniRockWorld
	_check(world != null and world.fight == "rock", "a load mid-fight starts the fight again")
	await _end_scenes()
	# Greblo withdraws, and his men still standing go with him.
	for i in 3:
		world.foes[1 + i].take_damage(100000, world.foes[1 + i].global_position)
	world.greblo.take_damage(100000, world.greblo.global_position)
	await _frames(2)
	_check(world.greblo.has_escaped and world.greblo.health > 0, "Greblo withdraws at a quarter of his health")
	var with_him := world.foes.filter(func(foe) -> bool: return is_instance_valid(foe) and foe.health > 0 and foe != world.greblo)
	_check(with_him.size() == 4 and with_him.all(func(foe) -> bool: return (foe as Krizman).has_escaped), "his men still standing go with him")
	await _frames(int((FlagshipAdmin.RUN_OFF_SECONDS + 2.0) * 60.0))
	_check(ui.scene_playing() and _said() == KrizmaniRockWorld.WON_LINES, "the rock is theirs: the win plays")
	await _end_scenes()
	_check(world.has_flag(KrizmaniRockWorld.DONE_FLAG) and _saved("phoenix_krizmani_done") and world.fight == "", "the win is saved")
	_check(world.story_status_text().contains("coil") and world.story_status_text().contains("Dijkhaven"), "the status: the cracked coil, Dijkhaven next")
	game._load_saved_game()
	await _frames(8)
	_check(game.world is KrizmaniRockWorld and (game.world as KrizmaniRockWorld).fight == "" and not ui.scene_playing(), "a load after it stays on the rock, no fight")
	await _flight_to_dijkhaven()

## Veki takes the party aboard; the flight to Dijkhaven plays in the Lasta's
## control room, a save made aboard loads on the rock, and Veki flies on.
func _flight_to_dijkhaven() -> void:
	var rock := game.world as KrizmaniRockWorld
	rock.fly_on()
	await _frames(1)
	_check(ui.scene_playing() and _said() == KrizmaniRockWorld.FLY_LINES, "boarding the Lasta plays its line")
	await _end_scenes()
	await _frames(6)
	var flight := game.world as LastaFlightWorld
	_check(flight != null and flight.to_dijkhaven and flight.step == "dijkhaven", "the party is in the Lasta's control room, flying to Dijkhaven")
	if flight == null:
		return
	_check(flight.crew.keys() == LastaFlightWorld.HOME_CREW and flight.location_title().contains("DIJKHAVEN"), "Veki, Donat and Opto are aboard; the title says Dijkhaven")
	_check(not flight.has_flag(KrizmaniRockWorld.FLOWN_FLAG), "nothing is flown before Veki sets off")
	flight.talk_to("donat")
	await _frames(1)
	_check(ui.scene_playing() and _said() == [["Donat", LastaFlightWorld.DIJKHAVEN_LINES["donat"]]], "Donat has a line for the flight")
	await _end_scenes()
	GameState.save_game(false)
	game._load_saved_game()
	await _frames(8)
	_check(game.world is KrizmaniRockWorld and not ui.scene_playing(), "a save made aboard loads on the rock")
	(game.world as KrizmaniRockWorld).fly_on()
	await _frames(1)
	await _end_scenes()
	await _frames(6)
	flight = game.world as LastaFlightWorld
	_check(flight != null and flight.to_dijkhaven, "boarding again opens the flight")
	if flight == null:
		return
	flight.talk_to("veki")
	await _frames(1)
	_check(ui.scene_playing() and _said() == LastaFlightWorld.DIJKHAVEN_SET_OFF, "Veki sets off for Dijkhaven")
	await _end_scenes()
	await _frames(8)
	_check(game.world is DijkhavenWorld and GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + KrizmaniRockWorld.FLOWN_FLAG), "the Lasta lands in Dijkhaven, the flight flag set")

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("krizmani rock: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

