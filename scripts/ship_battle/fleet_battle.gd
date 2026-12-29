class_name FleetBattle
extends Control

## The big fleet battle in space, Breecia against the Republic, seen from
## above (GameData.SHIPS, "breecia_*" and "republic_*"). The fleets differ
## (FLEETS): Breecia has a slow, heavy flagship, two cruisers, three
## battleships with the Lasta in the place of a fourth, and ten escorts; the
## Republic has a faster flagship with four turrets, two cruisers, two
## battleships and eighteen escorts. The player
## flies the Lasta in the Breecian fleet with the controls of a ship battle
## (scripts/ship_battle/ship_battle.gd): the arrow keys or WASD steer, Q fires
## the left side, E the right side and Space the side facing the nearest
## enemy. The camera follows the Lasta; the minimap shows every ship and Tab
## opens the map of the whole arena.
##
## How the ships fight:
## - Escorts chase the nearest enemy, throw dynamite straight ahead when it is
##   in front of them, then break off and come round again. Below HOME_SHARE of
##   their hull they fly back to their flagship's hangar, which repairs them.
## - Battleships and cruisers sail beside their target and turn a side to it,
##   like the Lasta; their broadsides fire whenever an enemy is in a side's
##   wedge. A cruiser's bow gun fires a shell at an enemy ahead of it.
## - A flagship sails slowly toward the enemy flagship and turns its broadside
##   to the first big ship it meets. Its turrets turn on their own to the
##   nearest enemy in range. While its fleet has fewer escorts out than it
##   started with and it has spares in the hangar, it launches one every
##   LAUNCH_SECONDS.
## - When nothing is in reach, a ship keeps its place in the formation, which
##   is set from its flagship toward the enemy flagship.
## Shots only hurt the other fleet's ships.
##
## The Lasta is repaired while she stays within REPAIR_RANGE of the hangar bay
## at the stern of the Breecian flagship, REPAIR_RATE hull a second; a pulsing
## cross marks the bay while she is damaged.
##
## Hooking and boarding: every ship carries soldiers ("soldiers" in
## GameData.SHIPS; the Lasta has LASTA_SOLDIERS, each worth LASTA_STRENGTH of
## theirs). A cruiser or battleship, or the Lasta with R, throws a grappling
## hook straight out of a side; it flies HOOK_RANGE and catches the first
## enemy ship it touches. Flagships and escorts throw no hooks, but can be
## hooked. The two ships are then held side by side and their soldiers fight:
## every BOARD_TICK seconds each soldier kills one of the others with
## KILL_CHANCE. More ships can hook into a fight that is already going: their
## soldiers join their fleet's side, and the other side's kills are spread
## over all of that side's ships by how many soldiers each has. A ship whose
## soldiers all die is lost. The winning ship with the most soldiers left puts
## half of them on it as its crew, and the ship joins the winner's fleet with
## its hull as it is; it flies a small flag in its new fleet's colour. When
## the winner has only one soldier left, or the lost ship is a flagship or the
## Lasta, it is destroyed instead. A ship with no soldiers left still
## sails and fires but cannot hook, and the first hook that catches it takes
## it at once. AI ships start a new fight only against a ship whose soldiers
## they outnumber by HOOK_EDGE, but join any fight their fleet is in.
##
## The keys 1, 2 and 3 order the Breecian ships (not the flagship):
## - "follow": keep the formation and fight what comes within ENGAGE_RANGE;
## - "attack": go for the nearest enemy anywhere;
## - "cover": stay close round the flagship and fight what comes within
##   COVER_RANGE of it.
## The Republic ships always follow.
##
## The battle is won when the Republic flagship sinks, and lost when the Lasta
## or the Breecian flagship sinks. GameWorld.open_fleet_battle() sets `lines`
## and `crew` and connects `finished`; the battle frees itself after emitting
## `finished` with "won" or "lost".

signal finished(result: String)

const VIEW := Vector2(640, 360)
const ARENA := Rect2(0, 0, 4000, 2400)
const BREECIA := 0
const REPUBLIC := 1
const PREFIX := ["breecia", "republic"]
const SIDE_NAMES := ["BREECIA", "REPUBLIC"]
## [ship kind, count] for each fleet (Breecia, then the Republic); the kind is
## added to the fleet's prefix.
const FLEETS := [
	[["flagship", 1], ["cruiser", 2], ["battleship", 3], ["escort", 5], ["escort_light", 5]],
	[["flagship", 1], ["cruiser", 2], ["battleship", 2], ["escort", 9], ["escort_light", 9]],
]
## Escorts in one row of the formation, in front of the battleships.
const ESCORT_ROW := 6
## Formation places, from the flagship: x toward the enemy, y to the right.
const CRUISER_SLOTS := [Vector2(200, -260), Vector2(200, 260)]
const BATTLESHIP_SLOTS := [
	[Vector2(400, -420), Vector2(400, 140), Vector2(400, 420)],
	[Vector2(400, -280), Vector2(400, 280)],
]
## The Lasta takes the place of Breecia's missing battleship.
const PLAYER_SLOT := Vector2(400, -140)
## The fleets start this far either side of the middle of the arena.
const START_APART := 1100.0
const ORDERS := ["follow", "attack", "cover"]
## A ship under "follow" fights enemies this close to it; under "cover",
## enemies this close to its flagship; under "cover" its formation place is
## pulled in to this share.
const ENGAGE_RANGE := 520.0
const COVER_RANGE := 380.0
const COVER_PULL := 0.45
## A flagship stops advancing and turns its side when a big enemy ship is this close.
const FLAGSHIP_ENGAGE := 560.0
const RETARGET_SECONDS := 0.6

const TNT_SPEED := 150.0
const TNT_DRAG := 0.55
const TNT_FUSE := 1.3
const TNT_BURST := 12.0
## Angle between neighbouring barrels of one row, in radians.
const TNT_FAN := 0.08
## Each further row throws its barrels this share slower, so they land nearer.
const ROW_SLOWER := 0.14
## How far a broadside reaches out past the firing ship's side.
const TNT_REACH := 128.0
const DYNAMITE_SPEED := 210.0
const DYNAMITE_FUSE := 1.0
const DYNAMITE_REACH := 150.0
## How directly an escort must face its target to throw.
const DYNAMITE_AIM := 0.22
## Seconds an escort turns away after it throws.
const BREAK_SECONDS := 1.4
const SHELL_SPEED := 260.0
const SHELL_BURST := 16.0
const BOW_RANGE := 280.0
const BOW_AIM := 0.3
## Radians a second a turret turns, and how close to its aim it must be to fire.
const TURRET_TURN := 1.1
const TURRET_AIM := 0.08
const LAUNCH_SECONDS := 6.0
const HOME_SHARE := 0.35
const WRECK_SECONDS := 9.0
const RADIO_SECONDS := 3.5
## A long radio line stays up one second for this many characters, but never
## less than RADIO_SECONDS.
const RADIO_CHARS_PER_SECOND := 20.0
const END_SECONDS := 3.0
const LOW_SHARE := 0.35
## How close to the Breecian flagship's hangar bay the Lasta must be to be
## repaired, and how much hull she gets back a second there.
const REPAIR_RANGE := 40.0
const REPAIR_RATE := 8.0
## Grappling hooks: how fast and how far they fly, and the seconds before the next one.
const HOOK_SPEED := 230.0
const HOOK_RANGE := 180.0
const HOOK_COOLDOWN := 12.0
## Boarding fights: seconds between rounds, and the chance a soldier kills one of the others in a round.
const BOARD_TICK := 1.0
const KILL_CHANCE := 0.07
## Gap between the hulls of two hooked ships.
const HOOK_GAP := 4.0
## AI ships hook a ship only with this many times its fighting strength.
const HOOK_EDGE := 1.2
## The Lasta's crew: fewer soldiers than a battleship's, but hackers and old hands, each worth two.
const LASTA_SOLDIERS := 12
const LASTA_STRENGTH := 2.0

const INK := Color("1c1730")
const SPACE := Color("110f26")
const CREAM := Color("f7f1dd")
const GOLD := Color("f5c34c")
const MUTED := Color("b6adbf")
const RED := Color("c8352c")
const GREEN := Color("5c9a5a")
const TNT_RED := Color("c43a2e")
const SHELL := Color("fff2a8")
const TEAM_COLOURS := [Color("e2783a"), Color("8fa8e0")]

## Radio lines by event, each a list of [speaker, text]. Events: "start",
## "order_follow", "order_attack", "order_cover", "launch_0" and "launch_1"
## (a fleet's first new escort), "big_down_0" and "big_down_1" (the first
## cruiser or battleship a fleet loses), "flagship_half_0" and
## "flagship_half_1" (a flagship below half its hull), "turret_hit" (a
## turret shell hits the Lasta), "low" (the Lasta below LOW_SHARE), "won",
## "lost" (the Lasta sinks), "flagship_lost" (the Breecian flagship sinks).
var lines: Dictionary = DEFAULT_LINES
## Speakers on the player's own ship; their lines are cream.
var crew: Array = ["You", "Veki", "Donat"]
## Speakers from the fleets, and the colour of their lines.
var speaker_sides: Dictionary = {"Admiral": BREECIA, "Republic": REPUBLIC}
## A name drawn over each fleet's flagship (Breecia, then the Republic); ""
## draws none.
var flagship_names: Array = ["", ""]
var player_id := "lasta"
## When true the Lasta is flown by the same rules as a Breecian battleship;
## for tests that play the battle out.
var autopilot := false
## When false the battle goes on after the Lasta sinks; for tests that
## measure how the fleets do without her.
var lasta_sinking_ends := true

## Every ship, alive or sinking.
var units: Array = []
var player: Unit
var flagships: Array = [null, null]
## The order the Breecian ships follow.
var order := "follow"
## "fight", "won", "lost" or "over".
var state := "fight"
## Why the battle was lost: "lasta" or "flagship".
var lost_reason := ""
var paused := false
var map_open := false
var camera := Vector2.ZERO
## {pos, vel, fuse, team, damage, spin, angle, kind}; kind "tnt" or "dynamite".
var tnt: Array = []
## {pos, vel, life, team, damage, from_turret}
var shells: Array = []
## {pos, time, size}
var bursts: Array = []
## {pos, time}
var smoke: Array = []
## Hooks in flight, {pos, vel, life, from: Unit}.
var hooks: Array = []
## Boarding fights, {sides: [Breecian ships, Republic ships], links: [[hooker, caught]], wait, time}.
var boardings: Array = []
var radio_line: Array = []
var radio_time := 0.0
var _radio_queue: Array = []
var _said: Dictionary = {}
var _stars: Array = []
var _end_time := 0.0
var _time := 0.0
var _turret_textures: Dictionary = {}
## Hull taken from the other fleet and ships sunk, by who did it: keys are
## "<team> <weapon>", e.g. "0 lasta", "1 cruiser", "1 flagship turrets".
var damage_done: Dictionary = {}
## Ships each fleet has taken by boarding and kept.
var captures := [0, 0]
var sunk_by: Dictionary = {}
var rng := RandomNumberGenerator.new()

const DEFAULT_LINES := {
	"start": [["Admiral", "Breecian fleet, hold the line and follow the flagship."],
		["Veki", "That's a lot of ships. Keys 1, 2 and 3 tell our fleet what to do."],
		["Donat", "Sink their flagship and the rest of them go home."]],
	"order_follow": [["Admiral", "All ships, back in line. Follow the flagship."]],
	"order_attack": [["Admiral", "All ships, attack! Break their line!"]],
	"order_cover": [["Admiral", "All ships, close round the flagship!"]],
	"launch_1": [["Republic", "Launch the escorts!"]],
	"launch_0": [["Admiral", "Fresh escorts out of the hangar."]],
	"big_down_1": [["Veki", "One of their big ones is going down!"]],
	"big_down_0": [["Admiral", "We've lost a ship. Close the gap!"]],
	"flagship_half_1": [["Donat", "Their flagship is burning. Keep at it!"]],
	"flagship_half_0": [["Admiral", "The flagship is hit hard. Cover us!"], ["Veki", "Press 3 and everyone pulls back round it."]],
	"turret_hit": [["Veki", "Those turrets turn on their own. They can hit us from anywhere."]],
	"low": [["Donat", "The Lasta can't take much more. Get out of their broadsides!"],
		["Veki", "Pull in behind our flagship, by the hangar. They can patch us up there."]],
	"repair": [["Admiral", "Hold steady behind us, Lasta. Crews are on your hull."]],
	"hook_lasta": [["Donat", "Hooked her! Over the rail, everyone!"]],
	"hooked_lasta": [["Veki", "They've hooked us! Hold the deck!"]],
	"hooked_lasta_again": [["Donat", "Another one's hooked on! They're coming over both rails!"]],
	"board_won": [["Donat", "Her deck is ours! Half of us stay on her, the rest back to the Lasta!"]],
	"board_scuttled": [["Donat", "Too few of us to sail her. Light the charges and get back across!"]],
	"captured_0": [["Admiral", "We've taken one of their ships! Put her in the line!"]],
	"captured_1": [["Admiral", "They've taken one of ours. Hook her back if you can!"]],
	"no_soldiers": [["Veki", "We've no one left to fight on deck. If they hook us now, the Lasta is theirs."]],
	"hook_1": [["Republic", "Grapples out! Board their ships!"]],
	"boarded": [["Veki", "They've taken the deck... the Lasta is lost!"]],
	"won": [["Republic", "Abandon the flagship! All ships, fall back!"], ["Admiral", "They're running. Phoenix stands."]],
	"lost": [["Veki", "We're going down!"]],
	"flagship_lost": [["Admiral", "The flagship is lost... all ships, scatter!"]],
}

## One ship of either fleet.
class Unit:
	extends RefCounted
	var ship: BattleShip
	var team := 0
	## "flagship", "cruiser", "battleship" or "escort".
	var kind := ""
	var definition: Dictionary = {}
	## Half the hull's length and width, for hits; the hull is a box along the heading.
	var half := Vector2(10, 6)
	## Formation place, from the flagship.
	var slot := Vector2.ZERO
	var is_player := false
	var target: Unit
	var retarget := 0.0
	## Escorts: seconds left turning away after a throw; flying home to the hangar.
	var break_time := 0.0
	var break_turn := 1.0
	var going_home := false
	## Seconds until the next dynamite throw or bow shell.
	var gun_wait := 0.0
	## Flagships: [{offset: Vector2, angle (relative to the hull), wait}], spare
	## escorts in the hangar and seconds to the next launch.
	var turrets: Array = []
	var hangar := 0
	var launch_wait := 0.0
	## Seconds since it sank; below 0 while it fights.
	var wreck := -1.0
	var spin := 0.0
	var smoke_wait := 0.0
	## Soldiers left, how many it started with, and what one of them is worth in a fight.
	var soldiers := 0
	var max_soldiers := 0
	var strength := 1.0
	## Seconds until it can throw its hook again.
	var hook_wait := 0.0
	## The boarding fight it is in (an entry of `boardings`); empty when none.
	## Several ships of each fleet can be in one fight.
	var boarding: Dictionary = {}
	## True when it was lost to a boarding rather than to its hull.
	var taken := false
	## The fleet it was taken from by boarding, or -1 when it still sails for its own.
	var captured_from := -1

	func alive() -> bool:
		return wreck < 0.0

	func boarded() -> bool:
		return not boarding.is_empty()

	## Only cruisers, battleships and the Lasta throw hooks; a ship without soldiers has no one to send across.
	func can_hook() -> bool:
		return alive() and (kind == "cruiser" or kind == "battleship") and soldiers > 0 and not boarded() and hook_wait <= 0.0

	func velocity() -> Vector2:
		return ship.forward() * ship.speed

	func big() -> bool:
		return kind != "escort"

static func ensure_input_actions() -> void:
	ShipBattle.ensure_input_actions()
	# 1-3 give the fleet ORDERS, Tab opens the map.
	for pair in [["fleet_order_1", KEY_1], ["fleet_order_2", KEY_2], ["fleet_order_3", KEY_3], ["fleet_map", KEY_TAB]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
		if InputMap.action_get_events(pair[0]).is_empty():
			var key := InputEventKey.new()
			key.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], key)

func _ready() -> void:
	add_to_group("ui_modal")
	add_to_group("ship_battle")
	size = VIEW
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_input_actions()
	rng.seed = 11
	for i in 160:
		_stars.append([Vector2(rng.randf() * VIEW.x, rng.randf() * VIEW.y), rng.randf_range(0.2, 0.6), rng.randf() < 0.15])
	rng.randomize()
	if player == null:
		start()

## Places both fleets and the Lasta and starts the radio.
func start() -> void:
	units.clear()
	tnt.clear()
	shells.clear()
	bursts.clear()
	smoke.clear()
	hooks.clear()
	boardings.clear()
	captures = [0, 0]
	_said.clear()
	_radio_queue.clear()
	radio_line = []
	state = "fight"
	order = "follow"
	_time = 0.0
	var middle := ARENA.get_center()
	for team in [BREECIA, REPUBLIC]:
		var facing := 0.0 if team == BREECIA else PI
		var at := middle + Vector2(-START_APART if team == BREECIA else START_APART, 0.0)
		var escorts := 0
		var battleships := 0
		var cruisers := 0
		for entry: Array in FLEETS[team]:
			for i in int(entry[1]):
				var unit := _spawn(team, String(entry[0]), at, facing)
				match unit.kind:
					"flagship":
						flagships[team] = unit
					"cruiser":
						unit.slot = CRUISER_SLOTS[cruisers]
						cruisers += 1
					"battleship":
						unit.slot = BATTLESHIP_SLOTS[team][battleships]
						battleships += 1
					"escort":
						var row := escorts / ESCORT_ROW
						var col := escorts % ESCORT_ROW
						unit.slot = Vector2(620 + row * 90, -560 + col * 225 + (110 if row % 2 else 0))
						escorts += 1
				unit.ship.position = at + unit.slot.rotated(facing)
	player = Unit.new()
	player.ship = BattleShip.new(player_id, Vector2.ZERO, 0.0)
	player.team = BREECIA
	player.kind = "battleship"
	player.definition = GameData.ship(player_id)
	player.half = _half_of(player.ship)
	player.slot = PLAYER_SLOT
	player.is_player = true
	player.soldiers = LASTA_SOLDIERS
	player.max_soldiers = LASTA_SOLDIERS
	player.strength = LASTA_STRENGTH
	player.ship.position = flagships[BREECIA].ship.position + PLAYER_SLOT
	player.ship.speed = player.ship.max_speed * 0.4
	units.append(player)
	_follow_camera()
	_say("start")

func _spawn(team: int, kind: String, at: Vector2, facing: float) -> Unit:
	var unit := Unit.new()
	var ship_id := "%s_%s" % [PREFIX[team], kind]
	unit.ship = BattleShip.new(ship_id, at, facing)
	unit.definition = GameData.ship(ship_id)
	unit.team = team
	unit.kind = String(unit.definition.get("fleet_class", "escort"))
	unit.half = _half_of(unit.ship)
	unit.ship.speed = unit.ship.max_speed * 0.3
	unit.soldiers = int(unit.definition.get("soldiers", 0))
	unit.max_soldiers = unit.soldiers
	unit.hook_wait = rng.randf_range(2.0, HOOK_COOLDOWN)
	unit.retarget = rng.randf() * RETARGET_SECONDS
	unit.gun_wait = rng.randf_range(0.5, float(unit.definition.get("reload", 3.0)))
	if unit.kind == "flagship":
		for offset: Array in unit.definition.get("turrets", []):
			unit.turrets.append({"offset": Vector2(float(offset[0]), float(offset[1])), "angle": 0.0, "wait": rng.randf_range(0.5, 2.0)})
		unit.hangar = int(unit.definition.get("hangar", 0))
		unit.launch_wait = LAUNCH_SECONDS
	units.append(unit)
	return unit

static func _half_of(ship: BattleShip) -> Vector2:
	if ship.texture == null:
		return Vector2(ship.radius, ship.radius * 0.6)
	var size := ship.texture.get_size()
	return Vector2(size.x * 0.46, size.y * 0.4)

func _process(delta: float) -> void:
	if not paused:
		step(delta)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		paused = not paused
	elif paused:
		pass
	elif event.is_action_pressed("ship_fire_left"):
		fire("left")
	elif event.is_action_pressed("ship_fire_right"):
		fire("right")
	elif event.is_action_pressed("attack"):
		fire(side_toward_enemy())
	elif event.is_action_pressed("ship_hook"):
		fire_hook(side_toward_enemy())
	elif event.is_action_pressed("fleet_order_1"):
		set_order(ORDERS[0])
	elif event.is_action_pressed("fleet_order_2"):
		set_order(ORDERS[1])
	elif event.is_action_pressed("fleet_order_3"):
		set_order(ORDERS[2])
	elif event.is_action_pressed("fleet_map"):
		map_open = not map_open
	elif event is InputEventKey:
		# Steering is read in step(); keep every other key from reaching the world and the HUD.
		pass
	else:
		return
	get_viewport().set_input_as_handled()

## Gives the Breecian ships an order from ORDERS.
func set_order(next: String) -> void:
	if not ORDERS.has(next) or state != "fight":
		return
	if next != order:
		order = next
		_say("order_" + next, false)

## Advances the battle by `delta` seconds.
func step(delta: float) -> void:
	_time += delta
	if state != "fight":
		_end_time += delta
		_tick_wrecks(delta)
		_tick_shots(delta)
		_tick_effects(delta)
		_tick_radio(delta)
		_follow_camera()
		if _end_time >= END_SECONDS and state != "over":
			_finish()
		return
	if player.alive() and not autopilot and not player.boarded():
		var steer := Input.get_axis("move_left", "move_right")
		var throttle := Input.get_axis("move_down", "move_up")
		player.ship.steer_and_move(steer, throttle, Vector2.ZERO, delta)
	for unit: Unit in units.duplicate():
		if unit.alive() and (not unit.is_player or autopilot):
			_think(unit, delta)
	for unit: Unit in units:
		if unit.alive():
			unit.hook_wait -= delta
			_keep_in_arena(unit)
	_tick_hooks(delta)
	_tick_boardings(delta)
	_separate()
	_tick_hangars(delta)
	_tick_repair(delta)
	_tick_shots(delta)
	_tick_wrecks(delta)
	_tick_effects(delta)
	_tick_radio(delta)
	_follow_camera()
	if not player.alive() and lasta_sinking_ends:
		_end("lost", "boarded" if player.taken else "lasta")
	elif not flagships[BREECIA].alive():
		_end("lost", "flagship")
	elif not flagships[REPUBLIC].alive():
		_end("won", "")

# ---------- who is where ----------

func alive_units(team: int) -> Array:
	return units.filter(func(unit: Unit) -> bool: return unit.team == team and unit.alive())

## Ships still fighting in `team`'s fleet, and the spare escorts in its hangar.
func fleet_count(team: int) -> int:
	return alive_units(team).size() - (1 if team == BREECIA and player.alive() else 0)

## How many escorts `team`'s fleet starts with (FLEETS).
func escorts_at_start(team: int) -> int:
	var count := 0
	for entry: Array in FLEETS[team]:
		if String(entry[0]).begins_with("escort"):
			count += int(entry[1])
	return count

func escorts_out(team: int) -> int:
	return units.filter(func(unit: Unit) -> bool: return unit.team == team and unit.alive() and unit.kind == "escort").size()

## The nearest enemy of `unit` for which `accept` is true, within `reach`
## of `from` (the unit itself when `from` is null).
func nearest_enemy(unit: Unit, reach: float = INF, from: Variant = null, accept: Callable = Callable()) -> Unit:
	var centre: Vector2 = unit.ship.position if from == null else from
	var best: Unit = null
	var best_distance := reach
	for other: Unit in units:
		if other.team == unit.team or not other.alive():
			continue
		if accept.is_valid() and not accept.call(other):
			continue
		var distance := centre.distance_to(other.ship.position)
		if distance < best_distance:
			best_distance = distance
			best = other
	return best

## The direction a fleet's formation faces: from its flagship to the enemy flagship.
func fleet_facing(team: int) -> float:
	var own: Unit = flagships[team]
	var other: Unit = flagships[1 - team]
	return (other.ship.position - own.ship.position).angle()

## Where `unit` should be in its formation now.
func slot_position(unit: Unit) -> Vector2:
	var own: Unit = flagships[unit.team]
	var slot := unit.slot
	if unit.team == BREECIA and order == "cover":
		slot *= COVER_PULL
	return own.ship.position + slot.rotated(fleet_facing(unit.team)) + own.velocity() * 0.8

## True when `point` is inside `unit`'s hull, grown by `extra`.
func hits(unit: Unit, point: Vector2, extra: float = 0.0) -> bool:
	var local := (point - unit.ship.position).rotated(-unit.ship.heading)
	return absf(local.x) <= unit.half.x + extra and absf(local.y) <= unit.half.y + extra

## The side of `unit` that has an enemy in its wedge within broadside reach, or "".
func side_with_enemy(unit: Unit) -> String:
	for side in ["left", "right"]:
		if not unit.ship.ready_to_fire(side):
			continue
		for other: Unit in units:
			if other.team == unit.team or not other.alive():
				continue
			if unit.ship.side_facing(other.ship.position) != side:
				continue
			# The far end of a long ship can be in reach while its middle is not.
			if unit.ship.position.distance_to(other.ship.position) <= unit.half.y + TNT_REACH + other.half.x * 0.5:
				return side
	return ""

# ---------- the player's guns ----------

## Fires every launcher on `side` of the Lasta if it is loaded.
func fire(side: String) -> bool:
	if state != "fight" or side == "" or not player.alive():
		return false
	return _broadside(player, side)

## Throws the Lasta's grappling hook straight out of `side`.
func fire_hook(side: String) -> bool:
	if state != "fight" or side == "" or not player.can_hook():
		return false
	_throw_hook(player, side)
	return true

## The Lasta's side facing the nearest enemy, or the nearer side when it is off the nose or tail.
func side_toward_enemy() -> String:
	var enemy := nearest_enemy(player)
	if enemy == null:
		return ""
	var side := player.ship.side_facing(enemy.ship.position)
	if side != "":
		return side
	return "right" if player.ship.forward().cross(enemy.ship.position - player.ship.position) > 0.0 else "left"

# ---------- the ships' guns ----------

## Fires every row of launchers on `side` of `unit`. False when it is reloading.
func _broadside(unit: Unit, side: String) -> bool:
	var ship := unit.ship
	if not ship.ready_to_fire(side):
		return false
	var rows := int(unit.definition.get("rows", 1))
	var count := ship.launchers
	var out := ship.side_direction(side)
	var sign := -1.0 if side == "left" else 1.0
	for row in rows:
		var outward := unit.half.y * (1.0 - 0.28 * row)
		var speed := TNT_SPEED * (1.0 - ROW_SLOWER * row)
		for i in count:
			var share := (float(i) - float(count - 1) / 2.0)
			var along := share * (unit.half.x * 1.4 / maxf(1.0, float(count - 1))) if count > 1 else 0.0
			var direction := out.rotated(share * TNT_FAN * sign + rng.randf_range(-0.03, 0.03))
			tnt.append({"pos": ship.position + ship.forward() * along + out * outward,
				"vel": direction * speed + unit.velocity(), "fuse": TNT_FUSE + rng.randf_range(-0.1, 0.1),
				"team": unit.team, "damage": ship.tnt_damage, "spin": rng.randf_range(-6.0, 6.0), "angle": ship.heading, "kind": "tnt",
				"by": _weapon(unit, "")})
	ship.reload[side] = ship.reload_seconds
	return true

## An escort throws dynamite straight ahead from each nose launcher.
func _throw_dynamite(unit: Unit) -> void:
	var count := int(unit.definition.get("nose_launchers", 1))
	for i in count:
		var across := (float(i) - float(count - 1) / 2.0) * unit.half.y * 0.9
		tnt.append({"pos": unit.ship.position + unit.ship.forward() * unit.half.x + unit.ship.forward().orthogonal() * across,
			"vel": unit.ship.forward() * DYNAMITE_SPEED + unit.velocity() * 0.5, "fuse": DYNAMITE_FUSE + rng.randf_range(-0.05, 0.05),
			"team": unit.team, "damage": int(unit.definition.get("dynamite_damage", 5)), "spin": rng.randf_range(-9.0, 9.0), "by": _weapon(unit, ""),
			"angle": unit.ship.heading, "kind": "dynamite"})
	unit.gun_wait = float(unit.definition.get("reload", 3.0))

## A shell from `from` to where `target` will be when it gets there.
func _fire_shell(unit: Unit, from: Vector2, target: Unit, damage: int, from_turret: bool) -> void:
	var travel := from.distance_to(target.ship.position) / SHELL_SPEED
	var aim := target.ship.position + target.velocity() * travel * rng.randf_range(0.7, 1.1)
	var direction := (aim - from).normalized()
	shells.append({"pos": from, "vel": direction * SHELL_SPEED, "life": from.distance_to(aim) / SHELL_SPEED,
		"team": unit.team, "damage": damage, "from_turret": from_turret, "by": _weapon(unit, " turrets" if from_turret else " bow gun")})

func _tick_shots(delta: float) -> void:
	for barrel: Dictionary in tnt.duplicate():
		barrel["pos"] += barrel["vel"] * delta
		barrel["vel"] *= maxf(0.0, 1.0 - TNT_DRAG * delta)
		barrel["fuse"] -= delta
		barrel["angle"] += barrel["spin"] * delta
		var touched: bool = barrel["fuse"] <= 0.0
		if not touched:
			for other: Unit in units:
				if other.team != int(barrel["team"]) and other.alive() and hits(other, barrel["pos"], 2.0):
					touched = true
					break
		if touched:
			tnt.erase(barrel)
			_explode(barrel["pos"], TNT_BURST, int(barrel["team"]), int(barrel["damage"]), false, String(barrel["by"]))
	for shell: Dictionary in shells.duplicate():
		shell["pos"] += shell["vel"] * delta
		shell["life"] -= delta
		var touched: bool = shell["life"] <= 0.0
		if not touched:
			for other: Unit in units:
				if other.team != int(shell["team"]) and other.alive() and hits(other, shell["pos"], 1.0):
					touched = true
					break
		if touched:
			shells.erase(shell)
			_explode(shell["pos"], SHELL_BURST, int(shell["team"]), int(shell["damage"]), bool(shell["from_turret"]), String(shell["by"]))

## A burst at `at` that hurts every ship of the other fleet it reaches.
## "<team> <ship kind><weapon>", the key for damage_done and sunk_by.
func _weapon(unit: Unit, weapon: String) -> String:
	return "%d %s%s" % [unit.team, "lasta" if unit.is_player else unit.kind, weapon]

func _explode(at: Vector2, radius: float, team: int, damage: int, from_turret: bool, by: String = "") -> void:
	bursts.append({"pos": at, "time": 0.0, "size": radius + 4.0})
	if state != "fight":
		return
	for other: Unit in units.duplicate():
		if other.team != team and other.alive() and hits(other, at, radius):
			var hull := other.ship.hull
			damage_unit(other, damage)
			if by != "":
				damage_done[by] = int(damage_done.get(by, 0)) + hull - other.ship.hull
				if not other.alive():
					sunk_by[by] = int(sunk_by.get(by, 0)) + 1
			if other.is_player and from_turret:
				_say("turret_hit")

func damage_unit(unit: Unit, amount: int) -> void:
	if not unit.alive() or state != "fight":
		return
	var was := float(unit.ship.hull) / unit.ship.max_hull
	unit.ship.take_hit(amount)
	var share := float(unit.ship.hull) / unit.ship.max_hull
	if unit.kind == "flagship" and was > 0.5 and share <= 0.5:
		_say("flagship_half_%d" % unit.team)
	if unit.is_player and was > LOW_SHARE and share <= LOW_SHARE:
		_say("low")
	if unit.kind == "escort" and not unit.going_home and share <= HOME_SHARE and flagships[unit.team] != null and flagships[unit.team].alive():
		unit.going_home = true
	if unit.ship.sunk():
		_sink(unit)

func _sink(unit: Unit) -> void:
	unit.wreck = 0.0
	unit.spin = rng.randf_range(-0.6, 0.6)
	unit.ship.reload = {"left": 99.0, "right": 99.0}
	var count := 1 if unit.kind == "escort" else (3 if unit.kind == "battleship" else 6)
	for i in count:
		var at := unit.ship.position + Vector2(rng.randf_range(-unit.half.x, unit.half.x), rng.randf_range(-unit.half.y, unit.half.y)).rotated(unit.ship.heading)
		bursts.append({"pos": at, "time": -0.25 * i, "size": 10.0 + unit.half.y * 0.5})
	if unit.kind == "battleship" or unit.kind == "cruiser":
		if not unit.is_player:
			_say("big_down_%d" % unit.team)

# ---------- how the ships think ----------

func _think(unit: Unit, delta: float) -> void:
	unit.retarget -= delta
	if unit.retarget <= 0.0 or unit.target == null or not unit.target.alive():
		unit.retarget = RETARGET_SECONDS
		unit.target = _choose_target(unit)
	if unit.boarded():
		# Held alongside: no steering, but the guns keep firing.
		var side := side_with_enemy(unit)
		if side != "":
			_broadside(unit, side)
		if unit.kind == "flagship":
			_turrets(unit, delta)
		return
	if unit.is_player:
		# On autopilot the Lasta goes to the hangar bay when low and stays until she is whole.
		if float(unit.ship.hull) / unit.ship.max_hull <= LOW_SHARE:
			unit.going_home = true
		elif unit.ship.hull >= unit.ship.max_hull:
			unit.going_home = false
		if unit.going_home:
			_sail_to(unit, repair_bay(), delta)
			return
	match unit.kind:
		"escort":
			_escort_think(unit, delta)
		"flagship":
			_flagship_think(unit, delta)
		_:
			_line_ship_think(unit, delta)

## The enemy `unit` fights now, or null when it should keep its place.
func _choose_target(unit: Unit) -> Unit:
	var own: Unit = flagships[unit.team]
	var standing := order if unit.team == BREECIA else "follow"
	if unit.kind == "flagship":
		var big := nearest_enemy(unit, FLAGSHIP_ENGAGE, null, func(other: Unit) -> bool: return other.big())
		return big
	if unit.kind != "escort":
		# Big ships pick big ships when there is one about as near as the nearest escort.
		var reach := INF if standing == "attack" else (COVER_RANGE if standing == "cover" else ENGAGE_RANGE)
		var from: Variant = own.ship.position if standing == "cover" else null
		var any := nearest_enemy(unit, reach, from)
		var big := nearest_enemy(unit, reach, from, func(other: Unit) -> bool: return other.big())
		if big != null and any != null and unit.ship.position.distance_to(big.ship.position) < unit.ship.position.distance_to(any.ship.position) + 150.0:
			return big
		return any
	match standing:
		"attack":
			return nearest_enemy(unit)
		"cover":
			return nearest_enemy(unit, COVER_RANGE, own.ship.position)
	return nearest_enemy(unit, ENGAGE_RANGE)

## Turns `unit` toward `heading` and moves at `throttle`.
func _steer(unit: Unit, heading: float, throttle: float, delta: float) -> void:
	var turn := clampf(angle_difference(unit.ship.heading, heading) * 2.0, -1.0, 1.0)
	unit.ship.steer_and_move(turn, throttle, Vector2.ZERO, delta)

## Sails to `point`, slowing down as it gets there.
func _sail_to(unit: Unit, point: Vector2, delta: float) -> void:
	var to := point - unit.ship.position
	var distance := to.length()
	if distance < 12.0:
		_steer(unit, fleet_facing(unit.team), -0.3, delta)
		return
	var want_speed := clampf(distance * 0.6, 0.0, unit.ship.max_speed)
	var throttle := 1.0 if unit.ship.speed < want_speed else -0.5
	_steer(unit, to.angle(), throttle, delta)

## Battleships and cruisers: sail beside the target with a side to it; fire any side with an enemy in it.
func _line_ship_think(unit: Unit, delta: float) -> void:
	var target := unit.target
	if target == null:
		_sail_to(unit, slot_position(unit), delta)
	else:
		_sail_beside(unit, target, unit.half.y + TNT_REACH * 0.75 + target.half.y, delta)
	var side := side_with_enemy(unit)
	if side != "":
		_broadside(unit, side)
	if bool(unit.definition.get("bow_gun", false)):
		_bow_gun(unit, delta)
	_try_hook(unit)

## Turns a side to `target` and keeps `want` away from it.
func _sail_beside(unit: Unit, target: Unit, want: float, delta: float) -> void:
	var to := target.ship.position - unit.ship.position
	var distance := to.length()
	if distance > want * 2.2:
		_steer(unit, to.angle(), 1.0, delta)
		return
	var across_a := to.angle() + PI / 2.0
	var across_b := to.angle() - PI / 2.0
	var heading := across_a if absf(angle_difference(unit.ship.heading, across_a)) < absf(angle_difference(unit.ship.heading, across_b)) else across_b
	# Lean in when too far, out when too close.
	var lean := clampf((distance - want) / want, -0.6, 0.6)
	heading += lean * signf(angle_difference(heading, to.angle()))
	_steer(unit, heading, 0.6, delta)

func _bow_gun(unit: Unit, delta: float) -> void:
	unit.gun_wait -= delta
	if unit.gun_wait > 0.0:
		return
	var ahead := nearest_enemy(unit, BOW_RANGE, null, func(other: Unit) -> bool:
		return absf(unit.ship.forward().angle_to(other.ship.position - unit.ship.position)) <= BOW_AIM)
	if ahead == null:
		return
	_fire_shell(unit, unit.ship.position + unit.ship.forward() * unit.half.x, ahead, int(unit.definition.get("bow_damage", 6)), false)
	unit.gun_wait = float(unit.definition.get("bow_reload", 3.0))

## Escorts: run at the target, throw dynamite, break off and come round; fly home when hurt.
func _escort_think(unit: Unit, delta: float) -> void:
	unit.gun_wait -= delta
	var own: Unit = flagships[unit.team]
	if unit.going_home and own != null and own.alive():
		var bay := own.ship.position - own.ship.forward() * (own.half.x + 6.0)
		if unit.ship.position.distance_to(bay) < 26.0:
			_dock(unit, own)
			return
		_steer(unit, (bay - unit.ship.position).angle(), 1.0 if unit.ship.position.distance_to(bay) > 80.0 else 0.2, delta)
		return
	if unit.break_time > 0.0:
		unit.break_time -= delta
		_steer(unit, unit.ship.heading + unit.break_turn, 1.0, delta)
		return
	var target := unit.target
	if target == null:
		_sail_to(unit, slot_position(unit), delta)
		return
	var to := target.ship.position - unit.ship.position
	var lead := target.ship.position + target.velocity() * (to.length() / DYNAMITE_SPEED)
	var aim := (lead - unit.ship.position).angle()
	_steer(unit, aim, 1.0, delta)
	if unit.gun_wait <= 0.0 and to.length() <= DYNAMITE_REACH + target.half.x * 0.5 and absf(angle_difference(unit.ship.heading, aim)) <= DYNAMITE_AIM:
		_throw_dynamite(unit)
		unit.break_time = BREAK_SECONDS
		unit.break_turn = 1.3 if rng.randf() < 0.5 else -1.3
	elif to.length() < target.half.x + 30.0:
		# Too close to throw well: pull away and come round again.
		unit.break_time = BREAK_SECONDS * 0.6
		unit.break_turn = 1.3 if rng.randf() < 0.5 else -1.3

## An escort lands in the hangar and is repaired there as a spare.
func _dock(unit: Unit, own: Unit) -> void:
	units.erase(unit)
	own.hangar += 1

## Flagships: sail slowly to the enemy flagship, turn a side to the first big ship near, turrets fire on their own.
func _flagship_think(unit: Unit, delta: float) -> void:
	var target := unit.target
	if target == null:
		var enemy: Unit = flagships[1 - unit.team]
		_steer(unit, (enemy.ship.position - unit.ship.position).angle(), 0.5 if unit.ship.speed < unit.ship.max_speed * 0.7 else 0.0, delta)
	else:
		_sail_beside(unit, target, unit.half.y + TNT_REACH * 0.8 + target.half.y, delta)
	var side := side_with_enemy(unit)
	if side != "":
		_broadside(unit, side)
	_turrets(unit, delta)

# ---------- hooks and boarding ----------

## AI ships throw a hook at their target when it is off a side and in reach,
## and they outnumber its soldiers, it has none, or it is already fighting
## a boarding against their fleet.
func _try_hook(unit: Unit) -> void:
	var target := unit.target
	if not unit.can_hook() or target == null or not target.alive():
		return
	# A ship joins any fight its fleet is already in; it starts a new one only with the edge.
	if not target.boarded() and target.soldiers > 0 and unit.soldiers * unit.strength < target.soldiers * target.strength * HOOK_EDGE:
		return
	var side := unit.ship.side_facing(target.ship.position)
	if side == "" or unit.ship.position.distance_to(target.ship.position) > unit.half.y + HOOK_RANGE * 0.8 + target.half.y:
		return
	_throw_hook(unit, side)

func _throw_hook(unit: Unit, side: String) -> void:
	var out := unit.ship.side_direction(side)
	hooks.append({"pos": unit.ship.position + out * unit.half.y, "vel": out * HOOK_SPEED + unit.velocity(),
		"life": HOOK_RANGE / HOOK_SPEED, "from": unit})
	unit.hook_wait = HOOK_COOLDOWN
	if unit.team == REPUBLIC:
		_say("hook_1")

## Hooks fly straight; one that touches an enemy ship catches it.
func _tick_hooks(delta: float) -> void:
	for hook: Dictionary in hooks.duplicate():
		var from: Unit = hook["from"]
		hook["pos"] += hook["vel"] * delta
		hook["life"] -= delta
		if not from.alive() or from.boarded() or hook["life"] <= 0.0:
			hooks.erase(hook)
			continue
		for other: Unit in units:
			if other.team != from.team and other.alive() and hits(other, hook["pos"], 2.0):
				hooks.erase(hook)
				_catch(from, other)
				break

## `a`'s hook caught `b`. A ship with no soldiers is taken at once. A ship
## already in a boarding fight gets `a` as one more enemy: `a`'s soldiers join
## that fight on its fleet's side. Otherwise a new fight starts.
func _catch(a: Unit, b: Unit) -> void:
	if a.boarded():
		return
	if b.soldiers <= 0:
		_take(a, b)
		return
	var fight: Dictionary = b.boarding
	if fight.is_empty():
		fight = {"sides": [[], []], "links": [], "wait": BOARD_TICK, "time": 0.0}
		fight["sides"][b.team].append(b)
		b.boarding = fight
		boardings.append(fight)
	fight["sides"][a.team].append(a)
	fight["links"].append([a, b])
	a.boarding = fight
	if a.is_player:
		_say("hook_lasta")
	elif b.is_player:
		_say("hooked_lasta" if fight["sides"][a.team].size() == 1 else "hooked_lasta_again")

## How many of the other side's soldiers `unit`'s soldiers kill in one round.
func _kills(unit: Unit) -> int:
	var kills := 0
	for i in unit.soldiers:
		if rng.randf() < KILL_CHANCE * unit.strength:
			kills += 1
	return kills

## Every round each side's soldiers kill some of the other side's, spread over
## its ships by how many soldiers each has. A ship whose soldiers all die while
## the other side still has some is taken; the fight ends when one side has no
## ships left in it.
func _tick_boardings(delta: float) -> void:
	for fight: Dictionary in boardings.duplicate():
		if state != "fight":
			_end_boarding(fight)
			continue
		for team in [BREECIA, REPUBLIC]:
			for unit: Unit in fight["sides"][team].duplicate():
				if not unit.alive():
					_leave_boarding(fight, unit)
		if fight["sides"][BREECIA].is_empty() or fight["sides"][REPUBLIC].is_empty():
			_end_boarding(fight)
			continue
		for team in [BREECIA, REPUBLIC]:
			for unit: Unit in fight["sides"][team]:
				unit.ship.position += unit.velocity() * delta
		for link: Array in fight["links"]:
			_hold_together(link[0], link[1], delta)
		fight["time"] += delta
		fight["wait"] -= delta
		if fight["wait"] > 0.0:
			continue
		fight["wait"] = BOARD_TICK
		var kills := [0, 0]
		for team in [BREECIA, REPUBLIC]:
			for unit: Unit in fight["sides"][team]:
				kills[team] += _kills(unit)
		for team in [BREECIA, REPUBLIC]:
			_lose_soldiers(fight["sides"][team], kills[1 - team])
		for team in [BREECIA, REPUBLIC]:
			var winners: Array = fight["sides"][1 - team].filter(func(unit: Unit) -> bool: return unit.soldiers > 0)
			for unit: Unit in fight["sides"][team].duplicate():
				if unit.soldiers > 0:
					continue
				_leave_boarding(fight, unit)
				if not winners.is_empty():
					winners.sort_custom(func(x: Unit, y: Unit) -> bool: return x.soldiers > y.soldiers)
					_take(winners[0], unit)
		# Ships whose decks were emptied in the same round as the enemy's sail on without soldiers.
		if fight["sides"][BREECIA].is_empty() or fight["sides"][REPUBLIC].is_empty():
			_end_boarding(fight)
		if player.alive() and player.soldiers == 0:
			_say("no_soldiers")

## Takes `count` soldiers from `side`, each from a ship picked by how many soldiers it has.
func _lose_soldiers(side: Array, count: int) -> void:
	for i in count:
		var total := 0
		for unit: Unit in side:
			total += unit.soldiers
		if total == 0:
			return
		var pick := rng.randi_range(0, total - 1)
		for unit: Unit in side:
			if pick < unit.soldiers:
				unit.soldiers -= 1
				break
			pick -= unit.soldiers

## `unit` drops out of `fight` with its hooks.
func _leave_boarding(fight: Dictionary, unit: Unit) -> void:
	fight["sides"][unit.team].erase(unit)
	fight["links"] = fight["links"].filter(func(link: Array) -> bool: return link[0] != unit and link[1] != unit)
	if is_same(unit.boarding, fight):
		unit.boarding = {}

func _end_boarding(fight: Dictionary) -> void:
	boardings.erase(fight)
	for team in [BREECIA, REPUBLIC]:
		for unit: Unit in fight["sides"][team]:
			if is_same(unit.boarding, fight):
				unit.boarding = {}

## Draws two hooked ships together side by side and slows them to a stop.
func _hold_together(a: Unit, b: Unit, delta: float) -> void:
	for unit: Unit in [a, b]:
		unit.ship.speed *= maxf(0.0, 1.0 - 1.5 * delta)
	var apart := b.ship.position - a.ship.position
	var distance := apart.length()
	if distance < 0.01:
		return
	var want := a.half.y + b.half.y + HOOK_GAP
	var pull := apart / distance * (distance - want) * minf(1.0, 3.0 * delta)
	var weight := float(a.ship.max_hull) / float(a.ship.max_hull + b.ship.max_hull)
	a.ship.position += pull * (1.0 - weight)
	b.ship.position -= pull * weight
	# The lighter ship swings round to lie alongside the heavier one.
	var lighter := b if weight >= 0.5 else a
	var heavier := a if lighter == b else b
	var along := heavier.ship.heading
	if absf(angle_difference(lighter.ship.heading, along + PI)) < absf(angle_difference(lighter.ship.heading, along)):
		along += PI
	lighter.ship.heading = lerp_angle(lighter.ship.heading, along, minf(1.0, 2.0 * delta))

## `winner`'s soldiers have taken `loser`. Half of them stay on it as its crew
## and it joins `winner`'s fleet. With only one soldier left to spare, or when
## `loser` is a flagship or the Lasta, they set charges and it is destroyed.
func _take(winner: Unit, loser: Unit) -> void:
	if not loser.alive():
		return
	var crew := winner.soldiers / 2
	if crew >= 1 and not loser.is_player and loser.kind != "flagship" and state == "fight":
		_capture(winner, loser, crew)
		return
	loser.taken = true
	loser.soldiers = 0
	var by := _weapon(winner, " boarding")
	damage_done[by] = int(damage_done.get(by, 0)) + maxi(0, loser.ship.hull)
	sunk_by[by] = int(sunk_by.get(by, 0)) + 1
	loser.ship.hull = 0
	_sink(loser)
	if winner.is_player:
		_say("board_scuttled")

func _capture(winner: Unit, loser: Unit, crew: int) -> void:
	winner.soldiers -= crew
	loser.captured_from = loser.team
	loser.team = winner.team
	loser.soldiers = crew
	loser.max_soldiers = maxi(loser.max_soldiers, crew)
	loser.strength = winner.strength
	loser.target = null
	loser.retarget = 0.0
	loser.going_home = false
	loser.break_time = 0.0
	loser.hook_wait = HOOK_COOLDOWN
	# A place at the edge of its new fleet's formation, alternating sides.
	var count: int = captures[winner.team]
	loser.slot = Vector2(260.0, (1.0 if count % 2 == 0 else -1.0) * (560.0 + 70.0 * (count / 2)))
	captures[winner.team] += 1
	var by := _weapon(winner, " capture")
	sunk_by[by] = int(sunk_by.get(by, 0)) + 1
	_say("board_won" if winner.is_player else "captured_%d" % winner.team)

func _turrets(unit: Unit, delta: float) -> void:
	var reach := float(unit.definition.get("turret_range", 440.0))
	for turret: Dictionary in unit.turrets:
		var at := turret_position(unit, turret)
		turret["wait"] -= delta
		var aim_at := nearest_enemy(unit, reach, at)
		if aim_at == null:
			continue
		var want := (aim_at.ship.position - at).angle() - unit.ship.heading
		var difference := angle_difference(float(turret["angle"]), want)
		turret["angle"] = wrapf(float(turret["angle"]) + clampf(difference, -TURRET_TURN * delta, TURRET_TURN * delta), -PI, PI)
		if turret["wait"] <= 0.0 and absf(difference) <= TURRET_AIM:
			var muzzle := at + Vector2.from_angle(unit.ship.heading + float(turret["angle"])) * 18.0
			_fire_shell(unit, muzzle, aim_at, int(unit.definition.get("turret_damage", 7)), true)
			turret["wait"] = float(unit.definition.get("turret_reload", 3.2))

## The hangar bay at the stern of the Breecian flagship, where the Lasta is repaired.
func repair_bay() -> Vector2:
	var own: Unit = flagships[BREECIA]
	return own.ship.position - own.ship.forward() * (own.half.x + 24.0)

## True while the Lasta is being repaired at the bay.
func repairing() -> bool:
	return state == "fight" and player.alive() and flagships[BREECIA].alive() and player.ship.hull < player.ship.max_hull \
		and player.ship.position.distance_to(repair_bay()) <= REPAIR_RANGE

var _repair_share := 0.0

func _tick_repair(delta: float) -> void:
	if not repairing():
		return
	_say("repair")
	_repair_share += REPAIR_RATE * delta
	var whole := int(_repair_share)
	if whole > 0:
		_repair_share -= whole
		player.ship.hull = mini(player.ship.max_hull, player.ship.hull + whole)

func turret_position(unit: Unit, turret: Dictionary) -> Vector2:
	return unit.ship.position + Vector2(turret["offset"]).rotated(unit.ship.heading)

## Flagships launch a spare escort from the stern while their fleet has fewer out than it started with.
func _tick_hangars(delta: float) -> void:
	for team in [BREECIA, REPUBLIC]:
		var own: Unit = flagships[team]
		if own == null or not own.alive():
			continue
		own.launch_wait -= delta
		if own.launch_wait > 0.0 or own.hangar <= 0 or escorts_out(team) >= escorts_at_start(team):
			continue
		own.launch_wait = LAUNCH_SECONDS
		own.hangar -= 1
		var kind := "escort" if rng.randf() < 0.5 else "escort_light"
		var back := own.ship.forward() * -1.0
		var escort := _spawn(team, kind, own.ship.position + back * (own.half.x + 14.0), back.angle())
		escort.ship.speed = escort.ship.max_speed * 0.6
		escort.slot = Vector2(620 + rng.randf_range(0, 90), rng.randf_range(-560, 560))
		_say("launch_%d" % team)

## Pushes overlapping ships apart; the lighter one moves more.
func _separate() -> void:
	var alive := units.filter(func(unit: Unit) -> bool: return unit.alive())
	for i in alive.size():
		var a: Unit = alive[i]
		for j in range(i + 1, alive.size()):
			var b: Unit = alive[j]
			# Two hooked ships are held alongside by _hold_together.
			if a.boarded() and is_same(a.boarding, b.boarding):
				continue
			var apart := b.ship.position - a.ship.position
			var need := (a.half.y + b.half.y) * 0.5 + minf(a.half.x, b.half.x) * 0.5
			var distance := apart.length()
			if distance >= need or distance < 0.01:
				continue
			var push := apart / distance * (need - distance)
			var weight := float(a.ship.max_hull) / float(a.ship.max_hull + b.ship.max_hull)
			a.ship.position -= push * (1.0 - weight)
			b.ship.position += push * weight

func _keep_in_arena(unit: Unit) -> void:
	var margin := Vector2.ONE * unit.half.y
	var inside := unit.ship.position.clamp(ARENA.position + margin, ARENA.end - margin)
	if inside != unit.ship.position:
		unit.ship.position = inside
		unit.ship.speed *= 0.9

## Sunk ships drift, spin and smoke, and are gone after WRECK_SECONDS.
func _tick_wrecks(delta: float) -> void:
	for unit: Unit in units.duplicate():
		if unit.alive():
			continue
		unit.wreck += delta
		unit.ship.speed *= maxf(0.0, 1.0 - 0.6 * delta)
		unit.ship.heading += unit.spin * delta
		unit.ship.position += unit.velocity() * delta
		unit.smoke_wait -= delta
		if unit.smoke_wait <= 0.0:
			unit.smoke_wait = 0.2
			smoke.append({"pos": unit.ship.position + Vector2(rng.randf_range(-unit.half.x, unit.half.x) * 0.6, rng.randf_range(-6, 6)).rotated(unit.ship.heading), "time": 0.0})
		if unit.wreck >= WRECK_SECONDS and not unit.is_player and unit.kind != "flagship":
			units.erase(unit)

func _tick_effects(delta: float) -> void:
	for burst: Dictionary in bursts.duplicate():
		burst["time"] += delta
		if burst["time"] >= 0.4:
			bursts.erase(burst)
	for puff: Dictionary in smoke.duplicate():
		puff["time"] += delta
		if puff["time"] >= 2.4:
			smoke.erase(puff)

# ---------- the end ----------

func is_over() -> bool:
	return state != "fight"

func _end(result: String, reason: String) -> void:
	state = result
	lost_reason = reason
	_end_time = 0.0
	map_open = false
	_radio_queue.clear()
	radio_time = 0.0
	if result == "won":
		_say("won")
	else:
		_say("flagship_lost" if reason == "flagship" else ("boarded" if reason == "boarded" else "lost"))

## The banner over a win; Phoenix's battle ends with the flagship crippled and hooked, not sunk.
var won_banner := "THEIR FLAGSHIP IS DOWN"

func _finish() -> void:
	var result := state
	state = "over"
	finished.emit(result)
	queue_free()

func end_banner() -> String:
	if state == "won":
		return won_banner
	if lost_reason == "flagship":
		return "OUR FLAGSHIP IS DOWN"
	if lost_reason == "boarded":
		return "THEY TOOK THE LASTA"
	return String(player.definition.get("lost_text", "WE'RE GOING DOWN"))

# ---------- radio ----------

func _say(event: String, once: bool = true) -> void:
	if once and _said.has(event):
		return
	_said[event] = true
	for line: Array in lines.get(event, []):
		_radio_queue.append(line)

func _tick_radio(delta: float) -> void:
	radio_time -= delta
	if radio_time <= 0.0:
		radio_line = []
		if not _radio_queue.is_empty():
			radio_line = _radio_queue.pop_front()
			radio_time = maxf(RADIO_SECONDS, String(radio_line[1]).length() / RADIO_CHARS_PER_SECOND)

func _follow_camera() -> void:
	camera = (player.ship.position - VIEW / 2.0).clamp(ARENA.position, ARENA.end - VIEW)

# ---------- drawing ----------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), SPACE)
	_draw_stars()
	for puff: Dictionary in smoke:
		var t: float = puff["time"] / 2.4
		draw_circle(Vector2(puff["pos"]) - camera, 3.0 + 5.0 * t, Color(0.55, 0.53, 0.6, 0.7 * (1.0 - t)))
	for unit: Unit in units:
		if not unit.alive():
			_draw_unit(unit)
	for kind in ["flagship", "cruiser", "battleship", "escort"]:
		for unit: Unit in units:
			if unit.alive() and unit.kind == kind and not unit.is_player:
				_draw_unit(unit)
	if player.alive() and state == "fight":
		_draw_side_wedges()
	_draw_unit(player)
	for barrel: Dictionary in tnt:
		_draw_barrel(barrel)
	_draw_hooks()
	for shell: Dictionary in shells:
		var at: Vector2 = shell["pos"] - camera
		draw_circle(at, 2.0, SHELL)
		draw_line(at, at - Vector2(shell["vel"]).normalized() * 6.0, Color(SHELL, 0.5), 1.0)
	for burst: Dictionary in bursts:
		if burst["time"] < 0.0:
			continue
		var t: float = burst["time"] / 0.4
		var r: float = burst["size"] * (0.4 + 0.6 * t)
		draw_circle(Vector2(burst["pos"]) - camera, r, Color(1.0, 0.62, 0.24, 0.85 * (1.0 - t)))
		draw_circle(Vector2(burst["pos"]) - camera, r * 0.55, Color(1.0, 0.95, 0.66, 0.9 * (1.0 - t)))
	_draw_repair_bay()
	_draw_markers()
	_draw_hud()
	if map_open:
		_draw_map()
	if is_over():
		var colour := GOLD if state == "won" or (state == "over" and lost_reason == "") else RED
		_panel(Rect2(170, 150, 300, 40), colour)
		_text(Vector2(170, 175), end_banner(), colour, 16, HORIZONTAL_ALIGNMENT_CENTER, 300)
	if paused:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(INK, 0.6))
		_text(Vector2(0, 176), "Paused. Esc to go on.", CREAM, 16, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)

func _on_screen(at: Vector2, margin: float) -> bool:
	return Rect2(-Vector2.ONE * margin, VIEW + Vector2.ONE * margin * 2.0).has_point(at)

func _draw_stars() -> void:
	for star: Array in _stars:
		var at: Vector2 = star[0] - camera * float(star[1])
		at = Vector2(fposmod(at.x, VIEW.x), fposmod(at.y, VIEW.y))
		draw_rect(Rect2(at, Vector2(2, 2) if star[2] else Vector2.ONE), Color(CREAM, 0.5 + 0.4 * float(star[1])))

func _draw_unit(unit: Unit) -> void:
	var ship := unit.ship
	if ship.texture == null or not _on_screen(ship.position - camera, unit.half.x * 1.3):
		return
	var tint := Color.WHITE
	if not unit.alive():
		tint = Color(0.45, 0.4, 0.42, clampf(1.6 - unit.wreck / WRECK_SECONDS * 1.6, 0.0, 1.0) if unit.kind != "flagship" and not unit.is_player else 1.0)
	elif ship.hit_flash > 0.0:
		tint = Color(1.0, 0.55, 0.55)
	draw_set_transform(ship.position - camera, ship.heading, Vector2.ONE)
	draw_texture(ship.texture, -ship.texture.get_size() / 2.0, tint)
	draw_set_transform(Vector2.ZERO)
	if unit.captured_from >= 0 and unit.alive():
		# A captured ship flies its new fleet's flag.
		var pole := ship.position - camera + Vector2(0, -unit.half.y - 4.0)
		draw_line(pole, pole + Vector2(0, -10), CREAM, 1.0)
		draw_rect(Rect2(pole + Vector2(1, -10), Vector2(7, 5)), TEAM_COLOURS[unit.team])
	for turret: Dictionary in unit.turrets:
		var texture := _turret_texture(unit)
		if texture == null:
			continue
		draw_set_transform(turret_position(unit, turret) - camera, ship.heading + float(turret["angle"]), Vector2.ONE)
		draw_texture(texture, -Vector2(10, 10), tint)
		draw_set_transform(Vector2.ZERO)
	if unit.alive() and unit.kind == "flagship" and String(flagship_names[unit.team]) != "":
		var name_at := ship.position - camera - Vector2(60, unit.half.x * 0.6 + 12.0)
		_text(name_at, String(flagship_names[unit.team]), TEAM_COLOURS[unit.team], 9, HORIZONTAL_ALIGNMENT_CENTER, 120)
	if unit.alive() and unit.big() and not unit.is_player and ship.hull < ship.max_hull:
		# A small hull bar over every damaged big ship.
		var at := ship.position - camera - Vector2(unit.half.x * 0.5, unit.half.x * 0.6 + 6.0)
		draw_rect(Rect2(at, Vector2(unit.half.x, 3)), Color(INK, 0.8))
		draw_rect(Rect2(at, Vector2(unit.half.x * float(ship.hull) / ship.max_hull, 3)), TEAM_COLOURS[unit.team])

func _turret_texture(unit: Unit) -> Texture2D:
	var path := String(unit.definition.get("turret_art", ""))
	if path == "":
		return null
	if not _turret_textures.has(path):
		_turret_textures[path] = load(path)
	return _turret_textures[path]

func _draw_barrel(barrel: Dictionary) -> void:
	var at: Vector2 = barrel["pos"] - camera
	if not _on_screen(at, 8.0):
		return
	draw_set_transform(at, barrel["angle"], Vector2.ONE)
	if barrel["kind"] == "dynamite":
		draw_rect(Rect2(-4, -1.5, 8, 3), TNT_RED)
		draw_rect(Rect2(4, -0.5, 2, 1), GOLD)
	else:
		draw_rect(Rect2(-4, -3, 8, 6), TNT_RED)
		draw_rect(Rect2(-4, -3, 8, 6), INK, false, 1.0)
		draw_rect(Rect2(4, -1, 2, 1), GOLD)
	draw_set_transform(Vector2.ZERO)

func _draw_side_wedges() -> void:
	for side in ["left", "right"]:
		if not player.ship.ready_to_fire(side):
			continue
		var out := player.ship.side_direction(side)
		for edge in [-BattleShip.SIDE_WEDGE, BattleShip.SIDE_WEDGE]:
			var ray := out.rotated(edge)
			for i in range(3, 12):
				draw_rect(Rect2(player.ship.position + ray * (i * 11.0) - camera, Vector2.ONE), Color(GOLD, 0.5))

## Hooks in flight on their chains, and every boarding fight: the chain, the
## clash on the decks and both ships' soldiers.
func _draw_hooks() -> void:
	for hook: Dictionary in hooks:
		var from: Unit = hook["from"]
		var at: Vector2 = hook["pos"] - camera
		_draw_chain(from.ship.position - camera, at)
		var out := Vector2(hook["vel"]).normalized()
		draw_line(at - out * 3.0, at + out * 3.0, CREAM, 2.0)
		draw_line(at + out * 3.0, at + out.rotated(2.4) * 4.0, CREAM, 1.5)
		draw_line(at + out * 3.0, at + out.rotated(-2.4) * 4.0, CREAM, 1.5)
	for fight: Dictionary in boardings:
		for link: Array in fight["links"]:
			var from: Vector2 = link[0].ship.position - camera
			var to: Vector2 = link[1].ship.position - camera
			if not _on_screen((from + to) / 2.0, 80.0):
				continue
			_draw_chain(from, to)
			var middle := (from + to) / 2.0
			for i in 4:
				var t := _time * 6.0 + i * 1.7
				var spark := middle + Vector2(sin(t * 1.3) * 10.0, cos(t) * 6.0)
				draw_rect(Rect2(spark - Vector2.ONE, Vector2(2, 2)), GOLD if int(t) % 2 == 0 else CREAM)
		for team in [BREECIA, REPUBLIC]:
			for unit: Unit in fight["sides"][team]:
				_draw_soldiers(unit)

func _draw_chain(from: Vector2, to: Vector2) -> void:
	var links := int(from.distance_to(to) / 5.0)
	for i in links:
		var at := from.lerp(to, (i + 0.5) / maxf(1.0, float(links)))
		draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 2)), Color(MUTED, 0.9))

## The soldiers left on `unit`, over its hull.
func _draw_soldiers(unit: Unit) -> void:
	var at := unit.ship.position - camera - Vector2(14, unit.half.x * 0.6 + 18.0)
	_panel(Rect2(at, Vector2(28, 12)), GOLD if unit.is_player else TEAM_COLOURS[unit.team])
	_text(at + Vector2(0, 10), str(unit.soldiers), CREAM, 10, HORIZONTAL_ALIGNMENT_CENTER, 28)

## A pulsing green cross at the hangar bay while the Lasta is damaged.
func _draw_repair_bay() -> void:
	if state != "fight" or not player.alive() or player.ship.hull >= player.ship.max_hull or not flagships[BREECIA].alive():
		return
	var at := repair_bay() - camera
	if not _on_screen(at, 20.0):
		return
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var colour := Color(GREEN.lightened(0.3), 0.5 + 0.4 * pulse)
	draw_arc(at, REPAIR_RANGE, 0.0, TAU, 32, Color(colour, 0.35), 1.0)
	draw_rect(Rect2(at - Vector2(5, 1.5), Vector2(10, 3)), colour)
	draw_rect(Rect2(at - Vector2(1.5, 5), Vector2(3, 10)), colour)

## Arrows at the screen edge to both flagships when they are off it.
func _draw_markers() -> void:
	for team in [BREECIA, REPUBLIC]:
		var flagship: Unit = flagships[team]
		if flagship == null or not flagship.alive():
			continue
		var at := flagship.ship.position - camera
		if Rect2(Vector2.ZERO, VIEW).has_point(at):
			continue
		var centre := VIEW / 2.0
		var direction := (at - centre).normalized()
		var reach_x := absf((VIEW.x / 2.0 - 18.0) / direction.x) if absf(direction.x) > 0.001 else INF
		var reach_y := absf((VIEW.y / 2.0 - 18.0) / direction.y) if absf(direction.y) > 0.001 else INF
		var edge := centre + direction * minf(reach_x, reach_y)
		var side := direction.orthogonal() * 6.0
		draw_colored_polygon(PackedVector2Array([edge + direction * 10.0, edge + side, edge - side]), TEAM_COLOURS[team])
		draw_circle(edge - direction * 4.0, 2.0, GOLD if team == REPUBLIC else CREAM)

func _panel(rect: Rect2, edge: Color) -> void:
	draw_rect(rect, Color(INK, 0.85))
	draw_rect(rect, edge, false, 1.0)

func _bar(rect: Rect2, share: float, fill: Color) -> void:
	draw_rect(rect, Color(INK))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y)), fill)
	draw_rect(rect, CREAM, false, 1.0)

func _text(at: Vector2, text: String, color: Color = CREAM, font_size: int = 11, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(get_theme_default_font(), at, text, align, width, font_size, color)

func _draw_hud() -> void:
	var ship := player.ship
	_panel(Rect2(8, 8, 160, 68), GOLD)
	_text(Vector2(14, 21), "REPAIRING" if repairing() else "%s HULL" % ship.display_name.to_upper(), GREEN.lightened(0.3) if repairing() else CREAM)
	_bar(Rect2(92, 13, 70, 7), float(ship.hull) / ship.max_hull, GREEN)
	_text(Vector2(14, 36), "LEFT")
	_bar(Rect2(42, 30, 40, 6), ship.loaded_share("left"), GOLD if ship.ready_to_fire("left") else RED)
	_text(Vector2(88, 36), "RIGHT")
	_bar(Rect2(122, 30, 40, 6), ship.loaded_share("right"), GOLD if ship.ready_to_fire("right") else RED)
	_text(Vector2(14, 53), "ORDER: %s" % order.to_upper(), TEAM_COLOURS[BREECIA])
	_text(Vector2(14, 69), "SOLDIERS %d/%d" % [player.soldiers, player.max_soldiers], CREAM if player.soldiers > 0 else RED)
	_text(Vector2(106, 69), "HOOK")
	_bar(Rect2(134, 63, 28, 6), 1.0 - player.hook_wait / HOOK_COOLDOWN, GOLD if player.can_hook() else RED)
	# Both flagships' hulls.
	for team in [BREECIA, REPUBLIC]:
		var flagship: Unit = flagships[team]
		var y: float = 8.0 + team * 20.0
		_panel(Rect2(176, y, 180, 18), TEAM_COLOURS[team])
		_text(Vector2(182, y + 13), "OUR FLAGSHIP" if team == BREECIA else "THEIR FLAGSHIP", TEAM_COLOURS[team], 10)
		_bar(Rect2(270, y + 6, 80, 6), float(flagship.ship.hull) / flagship.ship.max_hull, TEAM_COLOURS[team])
	# How many ships each fleet has, and its spares.
	for team in [BREECIA, REPUBLIC]:
		var y: float = 8.0 + team * 20.0
		_panel(Rect2(362, y, 136, 18), TEAM_COLOURS[team])
		var spares: int = flagships[team].hangar if flagships[team].alive() else 0
		_text(Vector2(368, y + 13), "%s %d  +%d" % [SIDE_NAMES[team], fleet_count(team), spares], TEAM_COLOURS[team], 10)
	_draw_minimap(Rect2(504, 8, 128, 77))
	_panel(Rect2(8, 334, 400, 18), GOLD)
	_text(Vector2(14, 347), "Q left  E right  SPACE facing side  R hook   1 follow  2 attack  3 cover   TAB map", CREAM, 10)
	if not radio_line.is_empty():
		var speaker := String(radio_line[0])
		var line := ("%s: %s" % [speaker.to_upper(), radio_line[1]]) if speaker != "" else String(radio_line[1])
		var colour := CREAM
		if speaker_sides.has(speaker):
			colour = TEAM_COLOURS[int(speaker_sides[speaker])]
		var font := get_theme_default_font()
		if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= 490.0:
			_panel(Rect2(70, 300, 500, 24), GOLD if colour == CREAM else colour)
			_text(Vector2(70, 316), line, colour, 11, HORIZONTAL_ALIGNMENT_CENTER, 500)
		else:
			# A long line wraps onto more rows in a taller box that ends where the short one does.
			var high := font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, 490, 11).y
			_panel(Rect2(70, 324 - high - 8, 500, high + 8), GOLD if colour == CREAM else colour)
			draw_multiline_string(font, Vector2(75, 324 - high - 4 + font.get_ascent(11)), line, HORIZONTAL_ALIGNMENT_CENTER, 490, 11, -1, colour)

func _draw_minimap(rect: Rect2) -> void:
	_panel(rect, CREAM)
	var scale := rect.size / ARENA.size
	for unit: Unit in units:
		if not unit.alive():
			continue
		var at := rect.position + unit.ship.position * scale
		var size := 1.0 if unit.kind == "escort" else (3.0 if unit.kind == "flagship" else 2.0)
		draw_rect(Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), GOLD if unit.is_player else TEAM_COLOURS[unit.team])
	draw_rect(Rect2(rect.position + camera * scale, VIEW * scale), Color(CREAM, 0.7), false, 1.0)

## The whole arena, with every ship drawn as a small hull in its fleet's colour.
func _draw_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(INK, 0.92))
	var rect := Rect2(20, 24, 600, 360 - 24 - 30)
	var scale := minf(rect.size.x / ARENA.size.x, rect.size.y / ARENA.size.y)
	rect.size = ARENA.size * scale
	rect.position.x = (VIEW.x - rect.size.x) / 2.0
	draw_rect(rect, SPACE)
	draw_rect(rect, CREAM, false, 1.0)
	_text(Vector2(0, 18), "THE BATTLE   (TAB to close)", CREAM, 11, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)
	for unit: Unit in units:
		if not unit.alive():
			continue
		var at := rect.position + unit.ship.position * scale
		var colour: Color = GOLD if unit.is_player else TEAM_COLOURS[unit.team]
		var length := maxf(2.0, unit.half.x * 2.0 * scale * 2.0)
		draw_line(at - unit.ship.forward() * length / 2.0, at + unit.ship.forward() * length / 2.0, colour, 1.0 if unit.kind == "escort" else 3.0)
	draw_rect(Rect2(rect.position + camera * scale, VIEW * scale), Color(CREAM, 0.7), false, 1.0)
	_text(Vector2(rect.position.x, rect.end.y + 14), "BREECIA %d" % fleet_count(BREECIA), TEAM_COLOURS[BREECIA])
	_text(Vector2(rect.end.x - 100, rect.end.y + 14), "REPUBLIC %d" % fleet_count(REPUBLIC), TEAM_COLOURS[REPUBLIC], 11, HORIZONTAL_ALIGNMENT_RIGHT, 100)
