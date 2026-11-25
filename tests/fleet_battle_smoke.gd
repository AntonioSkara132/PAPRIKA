extends Node

## Fleet battle checks: both fleets and their ships, the Lasta's broadside
## and hits, no hits on your own fleet, escorts' dynamite, flagship turrets,
## the hangar launching new escorts and taking back damaged ones, the three
## orders, winning and both ways of losing, and whole battles played out by
## the ships alone with the Lasta on autopilot; her hull is topped up so the
## fleets finish the fight, and the damage she took is printed with the result.
## Set BATTLE_SCREENSHOT_DIR to save screenshots when the test runs with a window.

const STEP := 1.0 / 30.0
## Whole battles played out, and the longest one may take, in seconds.
const PLAYOUTS := 6
const LONGEST := 900.0

var checks := 0
var failures := 0
var layer: CanvasLayer

func _ready() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _run() -> void:
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	layer = CanvasLayer.new()
	add_child(layer)

	# The fleets.
	var battle := _new_battle()
	await get_tree().process_frame
	for team in [FleetBattle.BREECIA, FleetBattle.REPUBLIC]:
		var kinds := {}
		for unit: FleetBattle.Unit in battle.alive_units(team):
			if not unit.is_player:
				kinds[unit.kind] = int(kinds.get(unit.kind, 0)) + 1
		var battleships := 3 if team == FleetBattle.BREECIA else 2
		var escorts := 10 if team == FleetBattle.BREECIA else 18
		check(kinds == {"flagship": 1, "cruiser": 2, "battleship": battleships, "escort": escorts}, "Fleet %d has 1 flagship, 2 cruisers, %d battleships and %d escorts: %s" % [team, battleships, escorts, kinds])
		check(battle.fleet_count(team) == 3 + battleships + escorts, "Fleet %d counts %d ships" % [team, 3 + battleships + escorts])
	check(battle.units.all(func(unit: FleetBattle.Unit) -> bool: return unit.ship.texture != null), "Every ship has a sprite")
	check(battle._turret_texture(battle.flagships[0]) != null and battle._turret_texture(battle.flagships[1]) != null, "Both flagships have turret sprites")
	check(battle.flagships[0].turrets.size() == 2 and battle.flagships[1].turrets.size() == 4, "Breecia's flagship has two turrets, the Republic's four")
	check(battle.flagships[1].ship.max_speed > battle.flagships[0].ship.max_speed and int(battle.flagships[1].definition["rows"]) == 2, "The Republic flagship is faster with two rows of cannons")
	check(battle.player.team == FleetBattle.BREECIA and battle.player.ship.display_name == "Lasta", "The player flies the Lasta for Breecia")
	var west := battle.alive_units(FleetBattle.BREECIA).all(func(unit: FleetBattle.Unit) -> bool: return unit.ship.position.x < battle.ARENA.get_center().x)
	var east := battle.alive_units(FleetBattle.REPUBLIC).all(func(unit: FleetBattle.Unit) -> bool: return unit.ship.position.x > battle.ARENA.get_center().x)
	check(west and east, "Breecia starts in the west, the Republic in the east")
	_step(battle, 0.1)
	check(not battle.radio_line.is_empty() and battle.radio_line[0] == "Admiral", "The Breecian admiral speaks first")
	await _capture(battle, "fleet_start")

	# The Lasta's broadside hits an enemy off her side, and not a friend.
	battle = _quiet_battle()
	var foe: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "battleship")
	_place(battle.player, Vector2(2000, 1200), 0.0)
	_place(foe, Vector2(2000, 1100), 0.0)
	check(battle.player.ship.side_facing(foe.ship.position) == "left", "The enemy above is off the Lasta's left side")
	check(battle.fire("left"), "The Lasta fires her left side")
	check(battle.tnt.size() == 3, "Her broadside is three barrels")
	check(not battle.fire("left"), "The left side cannot fire while it reloads")
	var before := foe.ship.hull
	_step_quiet(battle, 1.5)
	check(foe.ship.hull < before, "TNT hurts the Republic battleship")
	var friend: FleetBattle.Unit = _first(battle, FleetBattle.BREECIA, "battleship")
	_place(foe, Vector2(3500, 300), 0.0)
	_place(friend, Vector2(2000, 1100), 0.0)
	battle.player.ship.reload["right"] = 0.0
	_place(battle.player, Vector2(2000, 1200), PI)
	check(battle.player.ship.side_facing(friend.ship.position) == "right", "The friend above is off the right side when she faces left")
	before = friend.ship.hull
	battle.fire("right")
	_step_quiet(battle, 1.5)
	check(friend.ship.hull == before, "TNT does not hurt your own fleet")

	# A Republic cruiser's broadside: two rows on a side.
	battle = _quiet_battle()
	var cruiser: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "cruiser")
	_place(cruiser, Vector2(2000, 1000), 0.0)
	check(battle._broadside(cruiser, "right"), "The cruiser fires its right side")
	check(battle.tnt.size() == 10, "Two rows of five barrels")

	# An escort throws dynamite at an enemy ahead and breaks off.
	battle = _quiet_battle()
	var escort: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "escort")
	var target: FleetBattle.Unit = _first(battle, FleetBattle.BREECIA, "battleship")
	_place(escort, Vector2(1800, 1200), 0.0)
	_place(target, Vector2(1920, 1200), 0.0)
	escort.gun_wait = 0.0
	escort.target = target
	escort.retarget = 10.0
	battle._escort_think(escort, STEP)
	check(battle.tnt.size() == int(escort.definition.get("nose_launchers", 1)) and battle.tnt[0]["kind"] == "dynamite", "The escort throws dynamite from its nose")
	check(escort.break_time > 0.0, "After throwing, the escort breaks off")
	before = target.ship.hull
	_step_quiet(battle, 1.2)
	check(target.ship.hull < before, "The dynamite hurts the battleship ahead")

	# A flagship's turrets turn to an enemy in range and fire.
	battle = _quiet_battle()
	var flagship: FleetBattle.Unit = battle.flagships[FleetBattle.REPUBLIC]
	_place(flagship, Vector2(2400, 1200), PI)
	_place(battle.player, Vector2(2400, 1000), 0.0)
	battle.player.ship.max_speed = 0.0
	for turret: Dictionary in flagship.turrets:
		turret["wait"] = 0.0
	for i in 120:
		battle._turrets(flagship, STEP)
	check(battle.shells.size() >= 2, "Both turrets turn and fire at the Lasta")
	before = battle.player.ship.hull
	_step_quiet(battle, 1.5)
	check(battle.player.ship.hull < before, "Turret shells hurt the Lasta")
	check(battle._said.has("turret_hit"), "Veki warns about the turrets")

	# The hangar: a new escort when one is lost, a hurt escort flies home and is taken in.
	battle = _quiet_battle()
	flagship = battle.flagships[FleetBattle.REPUBLIC]
	var spares := flagship.hangar
	var lost: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "escort")
	battle.damage_unit(lost, 1000)
	check(not lost.alive() and battle.escorts_out(FleetBattle.REPUBLIC) == 17, "An escort sinks")
	flagship.launch_wait = 0.0
	battle._tick_hangars(STEP)
	check(battle.escorts_out(FleetBattle.REPUBLIC) == 18 and flagship.hangar == spares - 1, "The flagship launches a spare escort")
	check(battle._said.has("launch_1"), "The Republic calls the launch")
	var hurt: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "escort")
	battle.damage_unit(hurt, int(hurt.ship.max_hull * 0.7))
	check(hurt.alive() and hurt.going_home, "A badly hurt escort flies home")
	_place(hurt, flagship.ship.position - flagship.ship.forward() * (flagship.half.x + 60.0), flagship.ship.heading)
	var hangar_before := flagship.hangar
	for i in 300:
		if not battle.units.has(hurt):
			break
		battle._escort_think(hurt, STEP)
	check(not battle.units.has(hurt) and flagship.hangar == hangar_before + 1, "It lands in the hangar and becomes a spare")

	# Orders.
	battle = _quiet_battle()
	var ship: FleetBattle.Unit = _first(battle, FleetBattle.BREECIA, "battleship")
	var own: FleetBattle.Unit = battle.flagships[FleetBattle.BREECIA]
	var far := battle.slot_position(ship).distance_to(own.ship.position)
	battle.set_order("cover")
	check(battle.order == "cover" and battle.slot_position(ship).distance_to(own.ship.position) < far * 0.6, "Cover pulls the formation in round the flagship")
	check(battle._said.has("order_cover"), "The admiral repeats the order")
	var lone: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "escort")
	check(battle._choose_target(ship) == null, "Under cover a ship ignores enemies far from the flagship")
	battle.set_order("attack")
	check(battle._choose_target(ship) != null, "Under attack it goes for an enemy anywhere")
	battle.set_order("follow")
	_place(lone, ship.ship.position + Vector2(200, 0), 0.0)
	check(battle._choose_target(ship) == lone, "Under follow it fights an enemy near it")
	var rep: FleetBattle.Unit = _first(battle, FleetBattle.REPUBLIC, "battleship")
	battle.order = "cover"
	check(battle._choose_target(rep) == null or battle._choose_target(rep).ship.position.distance_to(rep.ship.position) <= FleetBattle.ENGAGE_RANGE, "Republic ships ignore the Breecian order")

	# The Lasta is repaired at the Breecian flagship's hangar bay, and only there.
	battle = _quiet_battle()
	battle.player.ship.hull = 40
	_place(battle.player, battle.repair_bay() + Vector2(0, 200), 0.0)
	battle._tick_repair(1.0)
	check(battle.player.ship.hull == 40 and not battle.repairing(), "Away from the bay the Lasta is not repaired")
	_place(battle.player, battle.repair_bay(), 0.0)
	check(battle.repairing(), "At the bay she is being repaired")
	for i in 30:
		battle._tick_repair(STEP * 3.0)
	check(battle.player.ship.hull == 40 + int(FleetBattle.REPAIR_RATE * 3.0), "She gets back REPAIR_RATE hull a second: %d" % battle.player.ship.hull)
	check(battle._said.has("repair"), "The admiral says crews are on her hull")
	battle.player.ship.hull = battle.player.ship.max_hull
	check(not battle.repairing(), "A whole hull needs no repair")

	# Soldiers, hooks and boarding.
	battle = _quiet_battle()
	battle.rng.seed = 5
	check(battle.player.soldiers == FleetBattle.LASTA_SOLDIERS and _first(battle, FleetBattle.REPUBLIC, "battleship").soldiers == 14
		and _first(battle, FleetBattle.REPUBLIC, "flagship").soldiers == 40, "Ships carry their soldiers")
	var enemy := _first(battle, FleetBattle.REPUBLIC, "battleship")
	var lasta := battle.player
	_place(lasta, Vector2(1000, 1000), 0.0)
	_place(enemy, Vector2(1000, 1100), 0.0)
	lasta.hook_wait = 0.0
	check(battle.fire_hook("right"), "R throws the Lasta's hook out of the right side")
	check(not battle.fire_hook("right"), "The hook has to wait before it is thrown again")
	for i in 40:
		battle._tick_hooks(STEP)
	check(lasta.boarded() and enemy.boarded() and is_same(lasta.boarding, enemy.boarding), "The hook catches the battleship and the soldiers fight")
	var fight_seconds := 0.0
	while lasta.boarded() and fight_seconds < 120.0:
		battle._tick_boardings(STEP)
		fight_seconds += STEP
	print("Boarding: the Lasta's 12 against a battleship's 14 took %.1f s; the Lasta has %d left, the battleship %d" % [fight_seconds, lasta.soldiers, enemy.soldiers])
	check(fight_seconds > 3.0, "A boarding fight takes time, not one moment: %.1f s" % fight_seconds)
	check(lasta.alive() and enemy.alive() and enemy.team == FleetBattle.BREECIA and enemy.captured_from == FleetBattle.REPUBLIC,
		"The Lasta wins and the battleship she took joins Breecia")
	check(enemy.soldiers >= 1 and lasta.soldiers >= 1 and enemy.soldiers <= lasta.soldiers + 1 and enemy.strength == FleetBattle.LASTA_STRENGTH,
		"Half the Lasta's soldiers stay on her as her crew: the Lasta %d, the battleship %d" % [lasta.soldiers, enemy.soldiers])
	check(battle.captures[FleetBattle.BREECIA] == 1 and battle._said.has("board_won"), "Breecia counts the ship it took")
	check(battle.nearest_enemy(enemy) != lasta and battle.fleet_count(FleetBattle.BREECIA) == 16 + 1, "The captured ship fights for Breecia now")

	# Two Republic battleships hook the Lasta: both crews fight hers at once.
	var gang := _quiet_battle()
	gang.rng.seed = 9
	var first_ship := _first(gang, FleetBattle.REPUBLIC, "battleship")
	var second_ship: FleetBattle.Unit = gang.units.filter(func(unit: FleetBattle.Unit) -> bool:
		return unit.team == FleetBattle.REPUBLIC and unit.kind == "battleship" and unit != first_ship)[0]
	_place(gang.player, Vector2(1000, 1000), 0.0)
	_place(first_ship, Vector2(1000, 1060), 0.0)
	_place(second_ship, Vector2(1000, 940), 0.0)
	gang._catch(first_ship, gang.player)
	gang._catch(second_ship, gang.player)
	var both: Dictionary = gang.player.boarding
	check(gang.boardings.size() == 1 and both["sides"][FleetBattle.REPUBLIC].size() == 2 and is_same(second_ship.boarding, both),
		"A second ship hooks into the fight that is going and its soldiers join it")
	var gang_seconds := 0.0
	while gang.player.boarded() and gang_seconds < 120.0:
		gang._tick_boardings(STEP)
		gang_seconds += STEP
	print("Boarding: the Lasta's 12 against two battleships' 28 took %.1f s; the Lasta has %d left, the battleships %d and %d" % [gang_seconds,
		gang.player.soldiers, first_ship.soldiers, second_ship.soldiers])
	check(first_ship.soldiers < 14 and second_ship.soldiers < 14 or not first_ship.alive() or not second_ship.alive(), "The Lasta's soldiers fight both crews")
	check(gang.boardings.is_empty() and not first_ship.boarded() and not second_ship.boarded(), "The fight ends and releases everyone")

	var empty_ship := _first(battle, FleetBattle.REPUBLIC, "cruiser")
	empty_ship.soldiers = 0
	_place(empty_ship, Vector2(1000, 900), 0.0)
	lasta.hook_wait = 0.0
	battle.fire_hook("left")
	for i in 40:
		battle._tick_hooks(STEP)
	check(empty_ship.alive() and empty_ship.team == FleetBattle.BREECIA and not lasta.boarded(), "A ship with no soldiers is taken the moment a hook catches it")

	# With one soldier left there is nobody to spare for a crew, so the ship is destroyed.
	var last_one := _first(battle, FleetBattle.REPUBLIC, "battleship")
	last_one.soldiers = 0
	var kept_soldiers := lasta.soldiers
	lasta.soldiers = 1
	battle._take(lasta, last_one)
	check(not last_one.alive() and last_one.taken and last_one.team == FleetBattle.REPUBLIC, "With one soldier left the Lasta destroys the ship she took")
	lasta.soldiers = kept_soldiers
	# Flagships are never kept: taking one destroys it.
	var flag_battle := _quiet_battle()
	var their_flag := _first(flag_battle, FleetBattle.REPUBLIC, "flagship")
	flag_battle._take(_first(flag_battle, FleetBattle.BREECIA, "cruiser"), their_flag)
	flag_battle.step(STEP)
	check(not their_flag.alive() and flag_battle.state == "won", "Taking their flagship destroys it and wins the battle")

	var small_escort := _first(battle, FleetBattle.REPUBLIC, "escort")
	small_escort.hook_wait = 0.0
	check(not small_escort.can_hook(), "Escorts don't throw hooks")
	var their_flagship := _first(battle, FleetBattle.REPUBLIC, "flagship")
	their_flagship.hook_wait = 0.0
	check(not their_flagship.can_hook(), "Flagships don't throw hooks")
	lasta.hook_wait = 0.0
	var kept := lasta.soldiers
	lasta.soldiers = 0
	check(not battle.fire_hook("left"), "With no soldiers the Lasta can't hook")
	check(lasta.alive(), "but she still sails and fights")
	var republic_ship := _first(battle, FleetBattle.REPUBLIC, "flagship")
	battle._catch(republic_ship, lasta)
	battle.step(STEP)
	check(battle.state == "lost" and battle.lost_reason == "boarded" and battle.end_banner() == "THEY TOOK THE LASTA", "Hooked with no soldiers, the Lasta is taken and the battle is lost")
	lasta.soldiers = kept

	# Winning and losing.
	battle = _quiet_battle()
	var results: Array = []
	battle.finished.connect(func(result: String) -> void: results.append(result))
	battle.damage_unit(battle.flagships[FleetBattle.REPUBLIC], 100000)
	battle.step(STEP)
	check(battle.state == "won" and battle.end_banner() == "THEIR FLAGSHIP IS DOWN", "Sinking their flagship wins")
	_step_quiet(battle, FleetBattle.END_SECONDS + 0.2)
	check(results == ["won"], "The battle finishes \"won\"")
	battle = _quiet_battle()
	battle.damage_unit(battle.flagships[FleetBattle.BREECIA], 100000)
	battle.step(STEP)
	check(battle.state == "lost" and battle.lost_reason == "flagship" and battle._said.has("flagship_lost"), "Losing our flagship loses")
	battle = _quiet_battle()
	battle.damage_unit(battle.player, 40)
	battle.damage_unit(battle.player, 30)
	check(battle._said.has("low"), "Donat warns when the Lasta is low")
	battle.damage_unit(battle.player, 1000)
	battle.step(STEP)
	check(battle.state == "lost" and battle.lost_reason == "lasta" and battle.end_banner() == "THE LASTA CAN'T TAKE MORE", "Losing the Lasta loses")

	# Whole battles, the ships alone and the Lasta on autopilot.
	var wins := 0
	for run in PLAYOUTS:
		battle = _new_battle()
		battle.autopilot = true
		battle.rng.seed = 100 + run
		var seconds := 0.0
		var shot := false
		# The Lasta's hull is topped up every step, so the fleets fight it out;
		# the damage she takes is added up to see how long she would last.
		var taken := 0
		var sinks_at := -1.0
		while battle.state == "fight" and seconds < LONGEST:
			battle.step(STEP)
			seconds += STEP
			taken += battle.player.ship.max_hull - battle.player.ship.hull
			battle.player.ship.hull = battle.player.ship.max_hull
			if sinks_at < 0.0 and taken >= battle.player.ship.max_hull:
				sinks_at = seconds
			if not shot and seconds > 75.0:
				shot = true
				await _capture(battle, "fleet_clash_%d" % run)
		var left := [battle.fleet_count(0), battle.fleet_count(1)]
		print("Playout %d: %s after %d s (%s), ships left Breecia %d Republic %d; the Lasta took %d damage, %.1f a minute, and would have sunk at %d s" % [run, battle.state, int(seconds), battle.lost_reason, left[0], left[1], taken, taken * 60.0 / seconds, int(sinks_at)])
		var keys := battle.damage_done.keys()
		keys.sort_custom(func(x: String, y: String) -> bool: return int(battle.damage_done[x]) > int(battle.damage_done[y]))
		for key: String in keys:
			print("    %-26s damage %5d  sunk %d" % [key, int(battle.damage_done[key]), int(battle.sunk_by.get(key, 0))])
		var boarded := 0
		for key: String in battle.sunk_by:
			if key.ends_with("boarding"):
				boarded += int(battle.sunk_by[key])
		print("    ships destroyed by boarding: %d, captured: Breecia %d, Republic %d" % [boarded, battle.captures[0], battle.captures[1]])
		check(battle.state != "fight", "Playout %d ends within %d s" % [run, int(LONGEST)])
		check(seconds > 30.0, "Playout %d lasts more than half a minute" % run)
		if battle.state == "won":
			wins += 1
	print("Breecia won %d of %d playouts" % [wins, PLAYOUTS])

	print("Fleet battle checks: %d, failures: %d" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)

func _new_battle() -> FleetBattle:
	for child in layer.get_children():
		child.queue_free()
	var battle := FleetBattle.new()
	layer.add_child(battle)
	battle.set_process(false)
	return battle

## A battle where nothing moves on its own: tests place and fire the ships.
func _quiet_battle() -> FleetBattle:
	var battle := _new_battle()
	battle._radio_queue.clear()
	return battle

func _first(battle: FleetBattle, team: int, kind: String) -> FleetBattle.Unit:
	for unit: FleetBattle.Unit in battle.units:
		if unit.team == team and unit.kind == kind and unit.alive() and not unit.is_player:
			return unit
	return null

func _place(unit: FleetBattle.Unit, at: Vector2, heading: float) -> void:
	unit.ship.position = at
	unit.ship.heading = heading
	unit.ship.speed = 0.0

func _step(battle: FleetBattle, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and is_instance_valid(battle):
		battle.step(minf(STEP, left))
		left -= STEP

## Moves only the shots and effects, so the placed ships stay where they are.
func _step_quiet(battle: FleetBattle, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and is_instance_valid(battle):
		var delta := minf(STEP, left)
		if battle.state == "fight":
			battle._tick_shots(delta)
			battle._tick_effects(delta)
		else:
			battle.step(delta)
		left -= STEP

func _capture(battle: FleetBattle, label: String) -> void:
	var directory := OS.get_environment("BATTLE_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	battle.queue_redraw()
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))
