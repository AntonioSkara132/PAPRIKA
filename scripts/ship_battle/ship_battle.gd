class_name ShipBattle
extends Control

## A ship battle in space, seen from above, in the style of the sea battles in
## Sid Meier's Pirates!: the player steers a ship (`player_id`, the Lasta
## unless set) and fires TNT from its sides. The arrow keys (or WASD) turn and speed up or slow down; Q fires the
## left side, E the right side, and Space whichever side faces the enemy. Each
## side reloads on its own. A ship's nose and tail have no launchers, so the
## fight is about turning a side to the enemy before it does the same to you.
##
## A dust current crosses the arena: inside it every ship drifts along it, so
## flying with it is faster than flying against it.
##
## The enemy ship and its weapons come from GameData.SHIPS (`enemy_id`):
## - The Purple Parrots keep off the Lasta's nose or tail, out of her side
##   wedges, fire pairs of aimed light bolts when they face her, and up close
##   glow their lamps and let out a spiralling ring of bolts. At their flee
##   share they run along the current and get away; they cannot be sunk, and
##   the battle is won when they leave the arena.
## - The Bordeu Kiwis keep off the Lasta's nose or tail too and fire green
##   bolts, and they lob an egg at where she is going: a red circle marks where
##   it will land, it hurts her if she is still inside when it lands, and it
##   breaks into a ring of small eggs that fly outward from the circle's edge.
##   At 0 hull their engine dies, they drift, and the battle is won.
## - The scrap thieves come straight at the Lasta, throw sprays of scrap when
##   they face her, and their claw tears plates off her when the ships touch.
##   At 0 hull their engine dies, they drift, and the battle is won.
## - The hackers who attack the Council's diplomatic ship keep off its nose or
##   tail and fire teal bolts, and from "harpoon_first" seconds on they fire a
##   harpoon on a cable whenever they face it. The harpoon flies straight and
##   slowly, so turning away makes it miss. When it hits, or when the ships
##   touch, they are fastened to it and the battle ends "harpooned". After
##   "close_in_after" seconds they come straight in. If their hull falls to
##   "board_share" first, their ship is wrecked but a phase hacker jumps
##   across anyway, and the battle ends "boarded". Either way they board.
## - The Snow Turtles ("alongside") keep beside the Lasta, flying her way, and
##   throw snowballs when they face her. Their hook ("hook_side") is fired
##   from their left side: for "hook_warn" seconds a red strip shows where it
##   will fly, and it flies along that strip, so steering out of it makes it
##   miss. A hit ends the battle "harpooned". They can't lose and won't let the
##   Lasta be lost either: at their "board_share", or when the Lasta's hull
##   falls to "hook_player_share", they fire it from point blank and it always
##   catches ("board_result" "harpooned").
## - Dvornik's Istrator ship sends its escorts first ("escort_ship", in waves of
##   "escort_waves" ships) and waits far off the Lasta without firing until
##   every escort is down; while it waits, the Lasta's hook passes it by. Then
##   it keeps off her nose or tail and fires a fan of five bolts with gaps
##   between them, an exploding bolt that flies to a red circle and bursts
##   there, and a bolt that turns once along a dotted path. It has no hook.
##   Its hull never goes below 1, so the only way to win is the Lasta's hook. A catch with the Lasta's hook ends the
##   battle "boarded" ("board_on_hook"), at any hull: her crew go across the
##   chain.
## - The escorts are small ships of their own in GameData.SHIPS. Each keeps off
##   the Lasta's nose or tail (with two, one takes each end) and fires a chain
##   shot: after CHAIN_WARN seconds of a red lane, two iron balls on a chain
##   spin down it, and anything in the lane is hit. At 0 hull an escort's
##   engine dies and it drifts off.
## The battle is lost when the player's hull reaches 0.
##
## Once the Snow Turtles have fitted their grappling hook to the Lasta
## (HOOK_FLAG in the save), R fires it straight out of the side facing the
## nearest enemy ship. It does not lead it, and it reloads for hook_cooldown
## seconds. If it catches, that ship is held on the chain for HOOK_HOLD
## seconds: it can't steer or get away, though its guns still fire.
##
## GameWorld.open_ship_battle() sets `enemy_id`, `player_id`, `lines` and
## `crew` and connects `finished`. The battle frees itself after emitting
## `finished` with "won", "lost", "harpooned" or "boarded".

signal finished(result: String)

const VIEW := Vector2(640, 360)
const ARENA := Rect2(0, 0, 1600, 1000)
const TNT_SPEED := 150.0
## Barrels slow down as they fly; this is the share of speed lost a second.
const TNT_DRAG := 0.55
const TNT_FUSE := 1.3
## How far a bursting barrel reaches past a ship's edge.
const TNT_BURST := 14.0
## Angle between neighbouring barrels in one broadside, in radians.
const TNT_FAN := 0.11
const BOLT_SPEED := 190.0
const BOLT_LIFE := 1.8
## How close the Parrots must be, and how directly they must face the Lasta,
## to fire aimed bolts.
const BOLT_RANGE := 280.0
const BOLT_AIM := 0.35
const RING_RANGE := 150.0
const RING_WARN_SECONDS := 0.9
const RING_BOLTS := 8
const RING_SPEED := 110.0
## How fast ring bolts curve, in radians a second; this makes the spiral.
const RING_TURN := 1.2
## Scrap sprays: how directly the thieves must face the Lasta to throw, the
## half-angle of the fan in radians, and the pieces' mean speed.
const SCRAP_AIM := 0.5
const SCRAP_SPREAD := 0.35
const SCRAP_SPEED := 150.0
## The Kiwis' egg: seconds it is in the air, how far ahead of the Lasta it
## is aimed (a share of where she would be when it lands), the radius of the
## red circle where it lands, and the small eggs it breaks into.
const EGG_FLIGHT := 1.4
const EGG_LEAD := 0.8
const EGG_CIRCLE := 20.0
const EGG_PIECE_SPEED := 120.0
const EGG_PIECE_LIFE := 0.9
## The Istrator ship: the angle between the bolts of its volley, the radius of
## its exploding bolt's burst, and the speeds of its exploding and turning bolts.
const VOLLEY_SPREAD := 0.26
const VOLLEY_BOLTS := 5
const BOOM_RADIUS := 26.0
const BOOM_SPEED := 160.0
const TURN_SPEED := 150.0
## The escorts' chain shot: seconds its red lane shows before it flies, its
## speed and reach, the length of the chain between the balls (the lane is as
## wide as this), how fast it spins in radians a second, and how directly the
## escort must face the Lasta to fire.
const CHAIN_WARN := 0.8
const CHAIN_SPEED := 120.0
const CHAIN_RANGE := 300.0
const CHAIN_LENGTH := 30.0
const CHAIN_SPIN := 9.0
const CHAIN_AIM := 0.4
## Escorts come in this far from the Lasta; the main ship waits this far off
## while any escort still fights; a wrecked escort is gone after this many seconds.
const ESCORT_SPAWN_DISTANCE := 360.0
const WAIT_DISTANCE := 420.0
const WRECK_SECONDS := 6.0
## The Lasta's grappling hook, from the Snow Turtles.
const HOOK_FLAG := "skamp_flight_hook"
const HOOK_SPEED := 200.0
const HOOK_RANGE := 170.0
const HOOK_COOLDOWN := 15.0
const PATCH_LINE := "I've patched the worst holes. She's at half her hull, so keep her moving."
const HOOK_HOLD := 4.0
const RAM_DAMAGE := 4
const RAM_COOLDOWN := 0.8
## A disabled ship's drift and spin lose this share a second.
const DRIFT_DECAY := 0.5
const FLEE_SPEED_SCALE := 1.4
## Seconds a fleeing ship takes at most to get away, even if it is cornered.
const FLEE_SECONDS := 10.0
const RADIO_SECONDS := 3.5
const SIDE_HINT_SECONDS := 9.0
## Seconds the end banner shows before `finished`.
const END_SECONDS := 2.5
const DUST_COUNT := 260
## How directly the hackers must face the player's ship to fire the harpoon.
const HARPOON_AIM := 0.3
## A harpoon flies this many times its range before it counts as a miss.
const HARPOON_REACH := 1.4
## Width of the red strip that shows where a side hook will fly.
const HOOK_STRIP := 12.0
## How fast a harpooned ship is reeled in, in battle pixels a second.
const HARPOON_PULL := 40.0
const PHASE_SECONDS := 0.8
## The states in which the battle is over and only the end banner plays.
const END_STATES := ["won", "lost", "harpooned", "boarded"]

const INK := Color("1c1730")
const SPACE := Color("110f26")
const CREAM := Color("f7f1dd")
const GOLD := Color("f5c34c")
const MUTED := Color("b6adbf")
const RED := Color("c8352c")
const GREEN := Color("5c9a5a")
const PURPLE := Color("8a4fd0")
const LAVENDER := Color("b49be8")
const BOLT := Color("fff2a8")
const SCRAP_GREY := Color("a8a4a0")
const SCRAP_RUST := Color("8a4a2c")
const CABLE := Color("9696a8")
const PHASE := Color("5fd6d3")
const EGG_SHELL := Color("efe4c8")
const EGG_SPECKLE := Color("8a6a44")

## Radio lines by event, each a list of [speaker, text]. Events: "start",
## "side_open" ({side} becomes "left (Q)" or "right (E)"), "hit", "low",
## "flee", "harpoon" (each time one is fired, when the radio is free),
## "harpoon_miss", "harpoon_hit" (an enemy hook that loses the battle),
## "point_blank" (the Turtles' hook that always catches), "escort_wave_2" and
## so on (a later wave of escorts comes in), "escort_down", "main_ship" (the
## last escort is down), "won", "lost", "harpooned", "boarded".
var lines: Dictionary = {}
## Names shown in the HUD for the crew.
var crew: Array = ["You", "Veki", "Donat"]
## The enemy ship in GameData.SHIPS.
var enemy_id := "parrot_ship"
## The player's ship in GameData.SHIPS.
var player_id := "lasta"
## True once the enemy's engine is dead and it drifts.
var enemy_disabled := false

var player: BattleShip
var enemy: BattleShip
var enemy_definition: Dictionary = {}
var player_definition: Dictionary = {}
## "fight", "flee", or one of END_STATES.
var state := "fight"
var paused := false
var camera := Vector2.ZERO
## The dust current: a band from `current_from` to `current_to`.
var current_from := Vector2(0, 860)
var current_to := Vector2(1600, 160)
var current_width := 170.0
var current_strength := 34.0
## {pos, vel, fuse, owner, damage, spin}
var tnt: Array = []
## Enemy shots: {pos, vel, life, damage, turn, kind}; kind is "bolt",
## "scrap" or "egg", and scrap pieces and small eggs also have a "spin"
## angle for drawing.
var bolts: Array = []
## The Kiwis' eggs in the air: {from, to, time}; each lands at `to` after
## EGG_FLIGHT seconds.
var eggs: Array = []
## {pos, time, size}
var bursts: Array = []
## Smoke left behind the fleeing ship: {pos, time}.
var smoke: Array = []
## The harpoon in flight, {pos, vel, life}; empty when there is none.
var harpoon: Dictionary = {}
var harpoon_wait := 0.0
## Seconds left before a side hook flies; 0 when none is coming. While it
## counts down, `hook_aim` is the direction it will fly in.
var hook_warning := 0.0
var hook_aim := Vector2.RIGHT
## Teal flashes where a phase hacker leaves and lands: {pos, time}.
var phase_flashes: Array = []
var radio_line: Array = []
var radio_time := 0.0
var _radio_queue: Array = []
var bolt_wait := 1.5
var ring_wait := 4.0
var ring_warning := 0.0
var scrap_wait := 1.0
var egg_wait := 3.0
var boom_wait := 4.0
var turn_wait := 6.0
## True when the player's ship has the grappling hook (R).
var player_hook := false
## Seconds until the hook can be fired again.
var hook_wait := 0.0
## Seconds between the player's hook shots; the Lasta's better winch shortens it.
var hook_cooldown := HOOK_COOLDOWN
## The player's hook in flight, {pos, vel, life, side}; empty when there is none.
var player_harpoon: Dictionary = {}
## Escort ships, each {ship, definition, wait, warn, aim, slot, disabled,
## spin, wreck_time}: `wait` counts down to the next chain shot, `warn` the
## red lane before it, `aim` its direction, `slot` 0 or 1 picks the end of
## the Lasta it keeps to.
var escorts: Array = []
## Sizes of the escort waves still to come.
var escort_waves: Array = []
## How many escort waves have come in so far.
var escort_wave := 0
## True when an enemy hook, not the hull, lost the battle.
var lost_to_hook := false
## The ship held on the hook's chain (the enemy or an escort), or null.
var held: BattleShip
## Seconds the held ship is still on the hook's chain, and the chain's length.
var hold_left := 0.0
var _hold_length := 0.0
## Spin of the disabled enemy, in radians a second.
var _drift_spin := 0.0
var _ram_wait := 0.0
var _flee_time := 0.0
var _end_time := 0.0
var _side_hint_wait := 2.0
var _smoke_wait := 0.0
var _said: Dictionary = {}
var _dust: Array = []
var _stars: Array = []
var _time := 0.0
var rng := RandomNumberGenerator.new()

static func ensure_input_actions() -> void:
	for pair in [["ship_fire_left", KEY_Q], ["ship_fire_right", KEY_E], ["ship_hook", KEY_R], ["ship_turbo", KEY_SHIFT]]:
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
	rng.seed = 7
	for i in 140:
		_stars.append([Vector2(rng.randf() * VIEW.x, rng.randf() * VIEW.y), rng.randf_range(0.2, 0.6), rng.randf() < 0.15])
	for i in DUST_COUNT:
		_dust.append([rng.randf(), rng.randf_range(-0.5, 0.5), rng.randf_range(0.6, 1.4)])
	rng.randomize()
	if player == null:
		start(enemy_id)

## Places the player's ship and the enemy ship and starts the radio.
func start(ship_id: String = "parrot_ship") -> void:
	GameAudio.play("engine")
	enemy_id = ship_id
	player_definition = GameData.ship(player_id)
	player = BattleShip.new(player_id, Vector2(420, 620), -0.35)
	player.speed = player.max_speed * 0.5
	var patched := _fit_lasta()
	enemy = BattleShip.new(enemy_id, Vector2(980, 330), PI * 0.85)
	enemy.speed = enemy.max_speed * 0.6
	enemy_definition = GameData.ship(enemy_id)
	enemy_disabled = false
	state = "fight"
	_time = 0.0
	tnt.clear()
	bolts.clear()
	eggs.clear()
	bursts.clear()
	smoke.clear()
	harpoon.clear()
	hook_warning = 0.0
	phase_flashes.clear()
	harpoon_wait = float(enemy_definition.get("harpoon_first", 0.0))
	player_hook = player_id == "lasta" and GameState.defeated_persistent_enemies.has(HOOK_FLAG)
	hook_wait = 0.0
	player_harpoon.clear()
	hold_left = 0.0
	held = null
	lost_to_hook = false
	_said.clear()
	_follow_camera()
	_say("start")
	if patched > 0:
		_radio_queue.append(["Veki", PATCH_LINE])
	escorts.clear()
	escort_wave = 0
	escort_waves = Array(enemy_definition.get("escort_waves", [])).duplicate()
	if not escort_waves.is_empty():
		_next_escort_wave()

## Gives the Lasta her parts and the hull she has left (GameState), after Veki's free repairs.
## Returns the points Veki put back. Other ships fly as GameData.SHIPS has them.
func _fit_lasta() -> int:
	hook_cooldown = HOOK_COOLDOWN
	if player_id != "lasta":
		return 0
	var patched := GameState.patch_lasta()
	var stats := GameState.lasta_stats()
	player.max_hull = int(stats["hull"])
	player.hull = GameState.lasta_hull()
	player.tnt_damage = int(stats["tnt_damage"])
	player.reload_seconds = float(stats["reload"])
	hook_cooldown = float(stats["hook_cooldown"])
	return patched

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
	elif event.is_action_pressed("ship_turbo"):
		if not is_over():
			player.activate_turbo()
	elif event.is_action_pressed("ship_hook"):
		fire_hook()
	elif event is InputEventKey and (event.is_action("move_left") or event.is_action("move_right") or event.is_action("move_up") or event.is_action("move_down")):
		# Steering is read in step(); keep the keys from reaching the HUD.
		pass
	elif event.is_action_pressed("inventory") or event.is_action_pressed("jobs") or event.is_action_pressed("encyclopedia") or event.is_action_pressed("planet_map") or event.is_action_pressed("order_type") or event.is_action_pressed("order_follow"):
		pass
	else:
		return
	get_viewport().set_input_as_handled()

## Advances the battle by `delta` seconds.
func step(delta: float) -> void:
	_time += delta
	if is_over():
		_end_time += delta
		if enemy_disabled:
			_drift(delta)
		elif state == "harpooned":
			_reel_in(delta)
		_tick_effects(delta)
		_tick_radio(delta)
		if _end_time >= END_SECONDS:
			_finish()
		return
	var steer := Input.get_axis("move_left", "move_right")
	var throttle := Input.get_axis("move_down", "move_up")
	player.steer_and_move(steer, throttle, current_at(player.position), delta)
	_keep_in_arena(player)
	_enemy_turn(delta)
	for escort: Dictionary in escorts.duplicate():
		_escort_turn(escort, delta)
	_ram(delta)
	_tick_tnt(delta)
	_tick_bolts(delta)
	_tick_eggs(delta)
	_tick_harpoon(delta)
	_tick_player_hook(delta)
	_tick_effects(delta)
	_side_hint(delta)
	_tick_radio(delta)
	_follow_camera()
	if player.sunk() and not is_over():
		_end("lost")

func is_over() -> bool:
	return state in END_STATES

# ---------- the current ----------

func current_direction() -> Vector2:
	return (current_to - current_from).normalized()

## Distance from `point` to the middle line of the current.
func distance_to_current(point: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, current_from, current_to))

## The current's push at `point`: strongest in the middle, gone at the edges.
func current_at(point: Vector2) -> Vector2:
	var half := current_width / 2.0
	var distance := distance_to_current(point)
	if distance >= half:
		return Vector2.ZERO
	return current_direction() * current_strength * (1.0 - 0.5 * pow(distance / half, 2.0))

# ---------- the player's guns ----------

## Fires every launcher on `side` if it is loaded. Returns true when it fired.
func fire(side: String) -> bool:
	if not (state == "fight" or state == "flee") or side == "" or not player.ready_to_fire(side):
		return false
	var points := player.launcher_points(side)
	for i in points.size():
		var spread := (float(i) - float(points.size() - 1) / 2.0) * TNT_FAN * (-1.0 if side == "left" else 1.0)
		var direction := player.side_direction(side).rotated(spread)
		tnt.append({"pos": points[i], "vel": direction * TNT_SPEED + player.forward() * player.speed + player.drift,
			"fuse": TNT_FUSE + rng.randf_range(-0.08, 0.08), "owner": player, "damage": player.tnt_damage, "spin": rng.randf_range(-6.0, 6.0), "angle": player.heading})
	player.reload[side] = player.reload_seconds
	GameAudio.play("launch")
	return true

## Fires the grappling hook straight out of the side facing the enemy (the
## nearer side when the enemy is off the nose or tail). False when there is
## no hook, it is reloading, or it is already out.
func fire_hook() -> bool:
	if not player_hook or not (state == "fight" or state == "flee") or hook_wait > 0.0 or not player_harpoon.is_empty() or hold_left > 0.0:
		return false
	var aim_at := target()
	var side := player.side_facing(aim_at.position)
	if side == "":
		var to_enemy := aim_at.position - player.position
		side = "left" if player.side_direction("left").dot(to_enemy) > 0.0 else "right"
	var direction := player.side_direction(side)
	player_harpoon = {"pos": player.position + direction * player.radius, "vel": direction * HOOK_SPEED + player.forward() * player.speed,
		"life": HOOK_RANGE / HOOK_SPEED, "side": side}
	hook_wait = hook_cooldown
	GameAudio.play("chain")
	return true

## False when the ship's own drawing shows its shots (HeemobBattle's chain shot).
func fires_barrels() -> bool:
	return true

func _tick_player_hook(delta: float) -> void:
	hook_wait = maxf(0.0, hook_wait - delta)
	if hold_left > 0.0:
		hold_left -= delta
		# The chain tows the held ship along when the Lasta pulls away.
		var apart := held.position - player.position
		if apart.length() > _hold_length:
			held.position = player.position + apart.normalized() * _hold_length
		if hold_left <= 0.0:
			_release_hold()
			_say("hook_free", false)
	if player_harpoon.is_empty():
		return
	player_harpoon["pos"] += player_harpoon["vel"] * delta
	player_harpoon["life"] -= delta
	var caught: BattleShip = null
	for ship in _hook_targets():
		if ship.position.distance_to(player_harpoon["pos"]) <= ship.radius + 3.0:
			caught = ship
			break
	if caught != null:
		player_harpoon.clear()
		if caught == enemy and boarded_by_hook():
			_end("boarded")
			return
		held = caught
		hold_left = HOOK_HOLD
		_hold_length = maxf(player.position.distance_to(caught.position), player.radius + caught.radius + 4.0)
		caught.speed = 0.0
		_say("hook_caught", false)
	elif player_harpoon["life"] <= 0.0:
		player_harpoon.clear()
		_say("hook_missed", false)

## Where the player's hook chain starts: the middle of the side it was fired from.
func _player_hook_origin(side: String) -> Vector2:
	return player.position + player.side_direction(side) * player.radius * 0.8

## The side facing the nearest enemy ship, or the side nearer to it when it
## is off the nose or tail.
func side_toward_enemy() -> String:
	var aim_at := target()
	var side := player.side_facing(aim_at.position)
	if side != "":
		return side
	var cross := player.forward().cross(aim_at.position - player.position)
	side = "right" if cross > 0.0 else "left"
	return side

## The enemy ship the Lasta fights now: the nearest escort still fighting, or
## the main enemy when there is none.
func target() -> BattleShip:
	var nearest := enemy
	var best := INF
	for escort: Dictionary in live_escorts():
		var distance := player.position.distance_to(escort["ship"].position)
		if distance < best:
			best = distance
			nearest = escort["ship"]
	return nearest

## The enemy ships TNT can hit: the main enemy and the escorts still fighting.
func _enemy_ships() -> Array[BattleShip]:
	var ships: Array[BattleShip] = [enemy]
	for escort: Dictionary in live_escorts():
		ships.append(escort["ship"])
	return ships

## The ships the Lasta's hook can catch: the escorts still fighting, and the
## main enemy once it has stopped waiting.
func _hook_targets() -> Array[BattleShip]:
	var ships: Array[BattleShip] = []
	for escort: Dictionary in live_escorts():
		ships.append(escort["ship"])
	if not main_waiting():
		ships.append(enemy)
	return ships

func _release_hold() -> void:
	hold_left = 0.0
	held = null

func _tick_tnt(delta: float) -> void:
	for barrel: Dictionary in tnt.duplicate():
		barrel["pos"] += barrel["vel"] * delta
		barrel["vel"] *= maxf(0.0, 1.0 - TNT_DRAG * delta)
		barrel["fuse"] -= delta
		barrel["angle"] += barrel["spin"] * delta
		var touched := false
		for ship: BattleShip in [player] + _enemy_ships():
			if ship != barrel["owner"] and ship.position.distance_to(barrel["pos"]) <= ship.radius + 3.0:
				touched = true
		if touched or barrel["fuse"] <= 0.0:
			_burst(barrel)
			tnt.erase(barrel)

func _burst(barrel: Dictionary) -> void:
	GameAudio.play("blast")
	bursts.append({"pos": barrel["pos"], "time": 0.0, "size": TNT_BURST + 6.0})
	for ship: BattleShip in [player] + _enemy_ships():
		if ship != barrel["owner"] and ship.position.distance_to(barrel["pos"]) <= ship.radius + TNT_BURST:
			_damage(ship, int(barrel["damage"]))

func _damage(ship: BattleShip, amount: int) -> void:
	if not (state == "fight" or state == "flee"):
		return
	var escort := _escort_of(ship)
	if not escort.is_empty():
		_damage_escort(escort, amount)
		return
	# A ship that flees always gets away, and one whose crew boards anyway is
	# wrecked at its board share, so neither hull reaches 0.
	var lowest := 1 if ship == enemy and (flees() or boards() or boarded_by_hook()) else 0
	if ship == player and holds_player():
		lowest = 1
	ship.take_hit(amount, lowest)
	GameAudio.play("hull")
	if ship == enemy and boards() and enemy.hull <= enemy.max_hull * float(enemy_definition.get("board_share", 0.0)):
		if enemy_definition.get("board_result", "") == "harpooned":
			_point_blank_hook()
		else:
			_wreck_and_board()
	elif ship == player and holds_player() and player.hull <= player.max_hull * float(enemy_definition["hook_player_share"]):
		_point_blank_hook()
	elif ship == enemy and enemy.sunk():
		# The engine dies: the ship keeps its last speed and starts to spin.
		enemy_disabled = true
		_drift_spin = rng.randf_range(0.8, 1.4) * (1.0 if rng.randf() < 0.5 else -1.0)
		_end("won")
	elif ship == enemy:
		if enemy.hull <= enemy.max_hull * 0.75:
			_say("enemy_hit")
		if enemy.hull <= enemy.max_hull * 0.35:
			_say("enemy_low")
	elif ship == player:
		if player.hull <= player.max_hull * 0.7:
			_say("hit")
		if player.hull <= player.max_hull * 0.35:
			_say("low")

# ---------- the enemy ----------

## True when a catch with the Lasta's hook boards the enemy, at any hull.
func boarded_by_hook() -> bool:
	return bool(enemy_definition.get("board_on_hook", false))

# ---------- the escorts ----------

## The escorts still fighting.
func live_escorts() -> Array:
	return escorts.filter(func(escort: Dictionary) -> bool: return not escort["disabled"])

## True while the main enemy holds back because escorts are still fighting.
func main_waiting() -> bool:
	return not live_escorts().is_empty()

func _escort_of(ship: BattleShip) -> Dictionary:
	for escort: Dictionary in escorts:
		if escort["ship"] == ship:
			return escort
	return {}

## Brings in the next wave of escorts, spread round the Lasta, or, when there
## is none left, lets the main enemy come in.
func _next_escort_wave() -> void:
	if escort_waves.is_empty():
		_say("main_ship")
		return
	var count := int(escort_waves.pop_front())
	escort_wave += 1
	var ship_id := String(enemy_definition["escort_ship"])
	var away := (enemy.position - player.position).normalized()
	for i in count:
		# One comes from the main ship's side; two come from either side of the Lasta.
		var direction := away if count == 1 else away.rotated(PI / 2.0 * (1.0 if i % 2 == 0 else -1.0))
		var at := (player.position + direction * ESCORT_SPAWN_DISTANCE).clamp(ARENA.position + Vector2.ONE * 40.0, ARENA.end - Vector2.ONE * 40.0)
		var ship := BattleShip.new(ship_id, at, (player.position - at).angle())
		ship.speed = ship.max_speed * 0.6
		escorts.append({"ship": ship, "definition": GameData.ship(ship_id), "wait": 1.5 + i, "warn": 0.0,
			"aim": Vector2.RIGHT, "slot": i % 2, "disabled": false, "spin": 0.0, "wreck_time": 0.0})
	if escort_wave > 1:
		_say("escort_wave_%d" % escort_wave)

func _damage_escort(escort: Dictionary, amount: int) -> void:
	var ship: BattleShip = escort["ship"]
	ship.take_hit(amount)
	if not ship.sunk():
		return
	escort["disabled"] = true
	escort["warn"] = 0.0
	escort["spin"] = rng.randf_range(0.8, 1.4) * (1.0 if rng.randf() < 0.5 else -1.0)
	if held == ship:
		_release_hold()
	_say("escort_down", false)
	if live_escorts().is_empty():
		_next_escort_wave()

## One escort's turn: it stands off the Lasta's nose or tail and fires its
## chain shot; once disabled it drifts and spins until it is gone.
func _escort_turn(escort: Dictionary, delta: float) -> void:
	var ship: BattleShip = escort["ship"]
	if escort["disabled"]:
		var decay := maxf(0.0, 1.0 - DRIFT_DECAY * delta)
		ship.speed *= decay
		escort["spin"] = float(escort["spin"]) * decay
		ship.heading += float(escort["spin"]) * delta
		ship.position += (ship.forward() * ship.speed + current_at(ship.position)) * delta
		escort["wreck_time"] = float(escort["wreck_time"]) + delta
		if float(escort["wreck_time"]) >= WRECK_SECONDS:
			escorts.erase(escort)
		return
	_escort_gun(escort, delta)
	if held == ship and hold_left > 0.0:
		ship.speed = 0.0
		return
	var to_player := player.position - ship.position
	var keep := float(escort["definition"].get("keep_distance", 120.0))
	var nose := player.position + player.forward() * keep
	var tail := player.position - player.forward() * keep
	var spot := nose if ship.position.distance_to(nose) < ship.position.distance_to(tail) else tail
	# With two escorts, the second takes the end the first is not nearer to.
	var partner: Array = live_escorts().filter(func(other: Dictionary) -> bool: return other != escort)
	if int(escort["slot"]) == 1 and not partner.is_empty():
		var partner_at: Vector2 = partner[0]["ship"].position
		spot = tail if partner_at.distance_to(nose) < partner_at.distance_to(tail) else nose
	var desired := to_player.angle()
	var throttle := 1.0
	if to_player.length() < keep * 0.7:
		# Too close: it turns away rather than fly through the Lasta to its spot.
		desired = (-to_player).angle()
	elif ship.position.distance_to(spot) > 40.0:
		desired = (spot - ship.position).angle()
	else:
		# At its spot it brakes and turns its bow cannon on the Lasta.
		throttle = -0.5
	ship.steer_and_move(clampf(angle_difference(ship.heading, desired) * 2.5, -1.0, 1.0), throttle, current_at(ship.position), delta)
	_keep_in_arena(ship)

## The chain shot: when the escort faces the Lasta, a red lane shows for
## CHAIN_WARN seconds along where she is now, then the shot flies down it.
func _escort_gun(escort: Dictionary, delta: float) -> void:
	var ship: BattleShip = escort["ship"]
	escort["wait"] = float(escort["wait"]) - delta
	if float(escort["warn"]) > 0.0:
		escort["warn"] = float(escort["warn"]) - delta
		if float(escort["warn"]) <= 0.0:
			escort["warn"] = 0.0
			_fire_chain(escort)
		return
	var to_player := player.position - ship.position
	if float(escort["wait"]) <= 0.0 and to_player.length() <= CHAIN_RANGE and absf(ship.forward().angle_to(to_player)) <= CHAIN_AIM:
		escort["aim"] = to_player.normalized()
		escort["warn"] = CHAIN_WARN

func _fire_chain(escort: Dictionary) -> void:
	var ship: BattleShip = escort["ship"]
	var definition: Dictionary = escort["definition"]
	var aim: Vector2 = escort["aim"]
	escort["wait"] = float(definition.get("chain_cooldown", 3.5))
	bolts.append({"pos": ship.position + ship.forward() * ship.radius, "vel": aim * CHAIN_SPEED, "life": CHAIN_RANGE / CHAIN_SPEED,
		"damage": int(definition.get("chain_damage", 5)), "turn": 0.0, "kind": "chain", "spin": aim.angle() + PI / 2.0})

## True when the enemy runs at its flee share instead of being disabled at 0 hull.
func flees() -> bool:
	return float(enemy_definition.get("flee_share", 0.0)) > 0.0

## True when the enemy's crew boards the player's ship once their own ship is
## wrecked at its board share.
func boards() -> bool:
	return float(enemy_definition.get("board_share", 0.0)) > 0.0

## True when the enemy hooks the player's ship before it can be lost.
func holds_player() -> bool:
	return enemy_definition.has("hook_player_share")

## True when the enemy's hook is fired from its left side, after a warning.
func hooks_from_side() -> bool:
	return bool(enemy_definition.get("hook_side", false))

## The Turtles' hook from point blank: it always catches, and the battle ends
## "harpooned".
func _point_blank_hook() -> void:
	_say("point_blank")
	_end("harpooned")

## The enemy's tactic now: "close_in" once "close_in_after" seconds have passed.
func current_tactic() -> String:
	var after := float(enemy_definition.get("close_in_after", 0.0))
	if after > 0.0 and _time >= after:
		return "close_in"
	return String(enemy_definition.get("tactic", "standoff"))

## The enemy's ship is wrecked and drifts; a phase hacker jumps from it onto
## the player's ship with a cable for the others.
func _wreck_and_board() -> void:
	enemy_disabled = true
	_drift_spin = rng.randf_range(0.6, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	phase_flashes.append({"pos": enemy.position, "time": 0.0})
	phase_flashes.append({"pos": player.position - player.forward() * player.radius * 0.5, "time": -0.25})
	_end("boarded")

func _enemy_colour() -> Color:
	return Color(String(enemy_definition.get("colour", "b49be8")))

func _enemy_turn(delta: float) -> void:
	var to_player := player.position - enemy.position
	var distance := to_player.length()
	if hold_left > 0.0 and held == enemy:
		# On the chain: no steering and no speed of its own, but the guns still fire.
		enemy.speed = 0.0
		_enemy_guns(delta, to_player, distance)
		return
	var desired := enemy.heading
	var throttle := 1.0
	if main_waiting():
		# Its escorts fight first: it holds back WAIT_DISTANCE off the Lasta,
		# facing her, and fires nothing.
		var spot := player.position - to_player.normalized() * WAIT_DISTANCE
		if enemy.position.distance_to(spot) > 60.0:
			desired = (spot - enemy.position).angle()
		else:
			# Near its spot it brakes; a positive throttle would keep it at full speed.
			desired = to_player.angle()
			throttle = -1.0
	elif state == "flee":
		_flee_time += delta
		desired = current_direction().angle()
		_smoke_wait -= delta
		if _smoke_wait <= 0.0:
			_smoke_wait = 0.12
			smoke.append({"pos": enemy.position - enemy.forward() * enemy.radius, "time": 0.0})
	elif current_tactic() == "alongside":
		# Beside the Lasta's right side, flying her way, so their left side, where
		# the hook is, faces her.
		var keep := float(enemy_definition.get("keep_distance", 80.0))
		var spot := player.position + player.side_direction("right") * keep
		if enemy.position.distance_to(spot) > 40.0:
			desired = (spot - enemy.position).angle()
		else:
			desired = player.heading
			throttle = clampf(player.speed / enemy.max_speed + 0.15, 0.2, 1.0)
		_enemy_guns(delta, to_player, distance)
	elif current_tactic() == "close_in":
		# Straight at the Lasta, easing off when the claw is about to touch her.
		desired = to_player.angle()
		if distance < player.radius + enemy.radius + 20.0:
			throttle = 0.4
		_enemy_guns(delta, to_player, distance)
	elif _lining_up_hook(distance):
		# A nose hook is ready: it brakes and turns its nose on the Lasta, and
		# holds still while the red strip shows.
		desired = to_player.angle()
		throttle = -1.0
		_enemy_guns(delta, to_player, distance)
	else:
		# Stand off the Lasta's nose or tail, whichever is nearer, out of her side wedges.
		var keep := float(enemy_definition.get("keep_distance", 150.0))
		var nose := player.position + player.forward() * keep
		var tail := player.position - player.forward() * keep
		var spot := nose if enemy.position.distance_to(nose) < enemy.position.distance_to(tail) else tail
		if enemy.position.distance_to(spot) > 50.0:
			desired = (spot - enemy.position).angle()
		else:
			desired = to_player.angle()
			throttle = 0.25
		_enemy_guns(delta, to_player, distance)
	if state == "fight" and flees() and enemy.hull <= enemy.max_hull * float(enemy_definition.get("flee_share", 0.0)):
		state = "flee"
		ring_warning = 0.0
		enemy.max_speed *= FLEE_SPEED_SCALE
		_say("flee")
	var steer := clampf(angle_difference(enemy.heading, desired) * 2.5, -1.0, 1.0)
	enemy.steer_and_move(steer, throttle, current_at(enemy.position), delta)
	if state == "flee":
		if not ARENA.grow(60.0).has_point(enemy.position) or _flee_time >= FLEE_SECONDS:
			_end("won")
	else:
		_keep_in_arena(enemy)

## True when the enemy's nose hook, fired after a warning, is ready and the
## player's ship is in reach, so the enemy stops to aim it.
func _lining_up_hook(distance: float) -> bool:
	if not enemy_definition.has("hook_warn") or hooks_from_side() or not harpoon.is_empty():
		return false
	return hook_warning > 0.0 or (harpoon_wait <= 0.0 and distance <= float(enemy_definition.get("harpoon_range", 160.0)))

## Fires the enemy's weapons; each one exists only when its damage is set in
## GameData.SHIPS.
func _enemy_guns(delta: float, to_player: Vector2, distance: float) -> void:
	bolt_wait -= delta
	ring_wait -= delta
	scrap_wait -= delta
	egg_wait -= delta
	boom_wait -= delta
	turn_wait -= delta
	var facing := absf(enemy.forward().angle_to(to_player))
	if enemy_definition.has("ring_damage"):
		if ring_warning > 0.0:
			ring_warning -= delta
			if ring_warning <= 0.0:
				ring_warning = 0.0
				_fire_ring()
			return
		if ring_wait <= 0.0 and distance <= RING_RANGE:
			ring_warning = RING_WARN_SECONDS
			return
	if enemy_definition.has("bolt_damage") and bolt_wait <= 0.0 and distance <= BOLT_RANGE and facing <= BOLT_AIM:
		bolt_wait = float(enemy_definition.get("bolt_cooldown", 2.6))
		# Aim a little ahead of where the Lasta is going.
		var lead := (player.forward() * player.speed + player.drift) * (distance / BOLT_SPEED) * 0.6
		var aim := (player.position + lead - enemy.position).normalized()
		for spread in [-0.06, 0.06]:
			bolts.append({"pos": enemy.position + enemy.forward() * enemy.radius, "vel": aim.rotated(spread) * BOLT_SPEED,
				"life": BOLT_LIFE, "damage": int(enemy_definition["bolt_damage"]), "turn": 0.0, "kind": "bolt"})
	if enemy_definition.has("volley_damage") and bolt_wait <= 0.0 and distance <= BOLT_RANGE and facing <= BOLT_AIM:
		_fire_volley(to_player, distance)
	if enemy_definition.has("boom_damage") and boom_wait <= 0.0 and eggs.is_empty() and distance <= float(enemy_definition.get("boom_range", 260.0)):
		_fire_boom(distance)
	if enemy_definition.has("turn_damage") and turn_wait <= 0.0 and distance <= BOLT_RANGE:
		_fire_turning_bolt(to_player, distance)
	if enemy_definition.has("egg_damage") and egg_wait <= 0.0 and eggs.is_empty() and distance <= float(enemy_definition.get("egg_range", 230.0)):
		_lob_egg()
	if enemy_definition.has("scrap_damage") and scrap_wait <= 0.0 and distance <= float(enemy_definition.get("scrap_range", 140.0)) and facing <= SCRAP_AIM:
		_fire_scrap()
	if enemy_definition.has("harpoon_speed"):
		harpoon_wait -= delta
		# A side hook needs their left side towards the player's ship; a nose
		# hook needs their nose on it. With "hook_warn" a red strip shows first.
		var lined_up := enemy.side_facing(player.position) == "left" if hooks_from_side() else facing <= HARPOON_AIM
		if hook_warning > 0.0:
			hook_warning -= delta
			if hook_warning <= 0.0:
				hook_warning = 0.0
				_fire_harpoon(hook_aim)
		elif harpoon.is_empty() and harpoon_wait <= 0.0 and distance <= float(enemy_definition.get("harpoon_range", 160.0)) and lined_up:
			if enemy_definition.has("hook_warn"):
				hook_aim = to_player
				hook_warning = float(enemy_definition["hook_warn"])
			else:
				_fire_harpoon(to_player)

## Fires the harpoon straight at where the player's ship is now, without
## leading it, so a ship that turns away makes it miss.
func _fire_harpoon(to_player: Vector2) -> void:
	harpoon_wait = float(enemy_definition.get("harpoon_cooldown", 8.0))
	var speed := float(enemy_definition.get("harpoon_speed", 130.0))
	harpoon = {"pos": _hook_origin(), "vel": to_player.normalized() * speed,
		"life": float(enemy_definition.get("harpoon_range", 160.0)) * HARPOON_REACH / speed}
	if _radio_queue.is_empty():
		_say("harpoon", false)

func _tick_harpoon(delta: float) -> void:
	if harpoon.is_empty():
		return
	harpoon["pos"] += harpoon["vel"] * delta
	harpoon["life"] -= delta
	if player.position.distance_to(harpoon["pos"]) <= player.radius + 2.0:
		harpoon.clear()
		var result := String(enemy_definition.get("harpoon_result", "harpooned"))
		if result == "lost":
			lost_to_hook = true
			_say("harpoon_hit")
		_end(result)
	elif harpoon["life"] <= 0.0:
		harpoon.clear()
		_say("harpoon_miss")

## Where the harpoon's cable starts: the nose, or the left side for a side hook.
func _hook_origin() -> Vector2:
	if hooks_from_side():
		return enemy.position + enemy.side_direction("left") * enemy.radius * 0.8
	return enemy.position + enemy.forward() * enemy.radius

## The harpooned ship is reeled in until the two hulls touch.
func _reel_in(delta: float) -> void:
	var apart := player.position - enemy.position
	# A side hook pulls their left side against her; a nose harpoon, their nose.
	enemy.heading = apart.angle() + (PI / 2.0 if hooks_from_side() else 0.0)
	if apart.length() > player.radius + enemy.radius + 2.0:
		enemy.position += apart.normalized() * minf(HARPOON_PULL * delta, apart.length() - player.radius - enemy.radius - 2.0)

func _fire_ring() -> void:
	ring_wait = float(enemy_definition.get("ring_cooldown", 7.0))
	for i in RING_BOLTS:
		var direction := Vector2.from_angle(enemy.heading + TAU * i / RING_BOLTS)
		bolts.append({"pos": enemy.position + direction * enemy.radius, "vel": direction * RING_SPEED,
			"life": BOLT_LIFE * 1.3, "damage": int(enemy_definition["ring_damage"]), "turn": RING_TURN, "kind": "bolt"})

## A fan of VOLLEY_BOLTS bolts aimed at the Lasta, VOLLEY_SPREAD apart, so
## further out there is room between them.
func _fire_volley(to_player: Vector2, distance: float) -> void:
	bolt_wait = float(enemy_definition.get("volley_cooldown", 3.2))
	var lead := (player.forward() * player.speed + player.drift) * (distance / BOLT_SPEED) * 0.6
	var aim := (player.position + lead - enemy.position).normalized()
	for i in VOLLEY_BOLTS:
		var spread := (float(i) - float(VOLLEY_BOLTS - 1) / 2.0) * VOLLEY_SPREAD
		bolts.append({"pos": enemy.position + enemy.forward() * enemy.radius, "vel": aim.rotated(spread) * BOLT_SPEED,
			"life": BOLT_LIFE, "damage": int(enemy_definition["volley_damage"]), "turn": 0.0, "kind": "bolt"})

## An exploding bolt: it flies straight to a red circle where the Lasta is
## heading and bursts there. It passes over everything on the way.
func _fire_boom(distance: float) -> void:
	boom_wait = float(enemy_definition.get("boom_cooldown", 6.0))
	var flight := distance / BOOM_SPEED
	var target := player.position + (player.forward() * player.speed + player.drift) * flight * EGG_LEAD
	eggs.append({"from": enemy.position, "to": target, "time": 0.0, "kind": "boom", "flight": target.distance_to(enemy.position) / BOOM_SPEED})

## A bolt that flies out to one side, turns once at a bend point and then
## flies at where the Lasta is heading. The whole path shows as a dotted line.
func _fire_turning_bolt(to_player: Vector2, distance: float) -> void:
	turn_wait = float(enemy_definition.get("turn_cooldown", 5.0))
	var start := enemy.position + enemy.forward() * enemy.radius
	var bend := start + to_player.normalized().rotated(0.6 * (1.0 if rng.randf() < 0.5 else -1.0)) * distance * 0.55
	var arrival := (start.distance_to(bend) + bend.distance_to(player.position)) / TURN_SPEED
	var target := player.position + (player.forward() * player.speed + player.drift) * arrival * 0.6
	bolts.append({"pos": start, "vel": (bend - start).normalized() * TURN_SPEED, "life": BOLT_LIFE * 2.0,
		"damage": int(enemy_definition["turn_damage"]), "turn": 0.0, "kind": "turning", "bend": bend, "target": target, "turned": false})

## Lobs an egg over to where the Lasta will be if she keeps her course. It
## flies over everything, so only its landing matters.
func _lob_egg() -> void:
	egg_wait = float(enemy_definition.get("egg_cooldown", 5.0))
	var target := player.position + (player.forward() * player.speed + player.drift) * EGG_FLIGHT * EGG_LEAD
	eggs.append({"from": enemy.position, "to": target, "time": 0.0})

func _tick_eggs(delta: float) -> void:
	for egg: Dictionary in eggs.duplicate():
		egg["time"] += delta
		if egg["time"] >= float(egg.get("flight", EGG_FLIGHT)):
			eggs.erase(egg)
			if egg.get("kind", "egg") == "boom":
				_boom(Vector2(egg["to"]))
			else:
				_break_egg(Vector2(egg["to"]))

## The exploding bolt bursts: it hurts the Lasta anywhere inside its circle.
func _boom(at: Vector2) -> void:
	GameAudio.play("blast")
	bursts.append({"pos": at, "time": 0.0, "size": BOOM_RADIUS})
	if player.position.distance_to(at) <= BOOM_RADIUS + player.radius * 0.5:
		_damage(player, int(enemy_definition["boom_damage"]))

## The egg lands: a hit if the Lasta is inside the circle, then the small
## eggs fly outward from the circle's edge, so they can only catch her near it
## or outside it.
func _break_egg(at: Vector2) -> void:
	bursts.append({"pos": at, "time": 0.0, "size": EGG_CIRCLE * 0.8})
	if player.position.distance_to(at) <= EGG_CIRCLE + player.radius * 0.5:
		_damage(player, int(enemy_definition["egg_damage"]))
	var pieces := int(enemy_definition.get("egg_pieces", 6))
	var turn := rng.randf() * TAU
	for i in pieces:
		var direction := Vector2.from_angle(turn + TAU * i / pieces)
		bolts.append({"pos": at + direction * EGG_CIRCLE, "vel": direction * EGG_PIECE_SPEED, "life": EGG_PIECE_LIFE,
			"damage": int(enemy_definition.get("egg_piece_damage", 3)), "turn": 0.0, "kind": "egg", "spin": direction.angle()})

## A spray of scrap thrown out of the hopper in the ship's nose: a fan of
## slow pieces that fall short when the Lasta is far.
func _fire_scrap() -> void:
	scrap_wait = float(enemy_definition.get("scrap_cooldown", 2.2))
	var reach := float(enemy_definition.get("scrap_range", 140.0))
	var pieces := int(enemy_definition.get("scrap_pieces", 6))
	for i in pieces:
		var direction := enemy.forward().rotated(rng.randf_range(-SCRAP_SPREAD, SCRAP_SPREAD))
		var speed := SCRAP_SPEED + rng.randf_range(-30.0, 30.0)
		bolts.append({"pos": enemy.position + enemy.forward() * enemy.radius, "vel": direction * speed + enemy.forward() * enemy.speed,
			"life": reach / speed, "damage": int(enemy_definition["scrap_damage"]), "turn": 0.0, "kind": "scrap", "spin": rng.randf() * TAU})

func _tick_bolts(delta: float) -> void:
	for bolt: Dictionary in bolts.duplicate():
		if bolt.get("kind", "") == "turning" and not bolt["turned"] and Vector2(bolt["pos"]).distance_to(bolt["bend"]) <= TURN_SPEED * delta + 1.0:
			bolt["pos"] = bolt["bend"]
			bolt["vel"] = (Vector2(bolt["target"]) - Vector2(bolt["bend"])).normalized() * TURN_SPEED
			bolt["turned"] = true
		bolt["vel"] = Vector2(bolt["vel"]).rotated(float(bolt["turn"]) * delta)
		bolt["pos"] += bolt["vel"] * delta
		bolt["life"] -= delta
		var reach := 0.0
		if bolt.get("kind", "") == "chain":
			# The chain shot spins, so it hits anything within half its length.
			bolt["spin"] = float(bolt["spin"]) + CHAIN_SPIN * delta
			reach = CHAIN_LENGTH / 2.0
		if player.position.distance_to(bolt["pos"]) <= player.radius + reach:
			_damage(player, int(bolt["damage"]))
			bursts.append({"pos": bolt["pos"], "time": 0.0, "size": 8.0})
			bolts.erase(bolt)
		elif bolt["life"] <= 0.0:
			bolts.erase(bolt)

## Ships that touch are pushed apart, and both are hurt.
func _ram(delta: float) -> void:
	_ram_wait = maxf(0.0, _ram_wait - delta)
	for ship in _enemy_ships():
		if is_over():
			return
		var definition: Dictionary = enemy_definition if ship == enemy else _escort_of(ship)["definition"]
		var apart := ship.position - player.position
		var overlap := player.radius + ship.radius - apart.length()
		if overlap <= 0.0:
			continue
		var push := apart.normalized() if apart.length() > 0.01 else Vector2.RIGHT
		player.position -= push * overlap / 2.0
		ship.position += push * overlap / 2.0
		if definition.has("harpoon_speed") and bool(definition.get("fasten_on_touch", true)):
			# Alongside, the hackers fasten the harpoon by hand.
			_end("harpooned")
			return
		if _ram_wait <= 0.0:
			_ram_wait = RAM_COOLDOWN
			# A claw tears plates off the Lasta; without one both ships take the ram.
			_damage(player, int(definition.get("claw_damage", RAM_DAMAGE)))
			_damage(ship, RAM_DAMAGE)
			player.speed *= 0.5
			ship.speed *= 0.5

func _keep_in_arena(ship: BattleShip) -> void:
	var inside := ship.position.clamp(ARENA.position + Vector2.ONE * ship.radius, ARENA.end - Vector2.ONE * ship.radius)
	if inside != ship.position:
		ship.position = inside
		ship.speed *= 0.9

## Moves the disabled enemy: it slows down and spins, trailing smoke.
func _drift(delta: float) -> void:
	var decay := maxf(0.0, 1.0 - DRIFT_DECAY * delta)
	enemy.speed *= decay
	_drift_spin *= decay
	enemy.heading += _drift_spin * delta
	enemy.position += (enemy.forward() * enemy.speed + current_at(enemy.position)) * delta
	_keep_in_arena(enemy)
	_smoke_wait -= delta
	if _smoke_wait <= 0.0:
		_smoke_wait = 0.15
		smoke.append({"pos": enemy.position + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), "time": 0.0})

func _end(result: String) -> void:
	state = result
	_end_time = 0.0
	tnt.clear()
	bolts.clear()
	eggs.clear()
	harpoon.clear()
	player_harpoon.clear()
	_release_hold()
	hook_warning = 0.0
	for escort: Dictionary in escorts:
		escort["warn"] = 0.0
	_say(result)

## The Lasta keeps her damage after the battle, except after a lost one, so that
## another try starts with the same hull.
func _finish() -> void:
	var result := state
	state = "over"
	if player_id == "lasta" and result != "lost":
		GameState.set_lasta_hull(player.hull)
	finished.emit(result)
	queue_free()

# ---------- radio and hints ----------

func _say(event: String, once: bool = true) -> void:
	if once and _said.has(event):
		return
	_said[event] = true
	for line: Array in lines.get(event, []):
		_radio_queue.append(line)

func _side_hint(delta: float) -> void:
	_side_hint_wait -= delta
	if _side_hint_wait > 0.0 or state != "fight":
		return
	var aim_at := target()
	var side := player.side_facing(aim_at.position)
	if side != "" and player.ready_to_fire(side) and player.position.distance_to(aim_at.position) <= 240.0:
		_side_hint_wait = SIDE_HINT_SECONDS
		for line: Array in lines.get("side_open", []):
			_radio_queue.append([line[0], String(line[1]).replace("{side}", "left (Q)" if side == "left" else "right (E)")])

func _tick_radio(delta: float) -> void:
	radio_time -= delta
	if radio_time <= 0.0:
		radio_line = []
		if not _radio_queue.is_empty():
			radio_line = _radio_queue.pop_front()
			radio_time = RADIO_SECONDS

func _tick_effects(delta: float) -> void:
	for burst: Dictionary in bursts.duplicate():
		burst["time"] += delta
		if burst["time"] >= 0.4:
			bursts.erase(burst)
	for puff: Dictionary in smoke.duplicate():
		puff["time"] += delta
		if puff["time"] >= 2.4:
			smoke.erase(puff)
	for flash: Dictionary in phase_flashes.duplicate():
		flash["time"] += delta
		if flash["time"] >= PHASE_SECONDS:
			phase_flashes.erase(flash)

func _follow_camera() -> void:
	camera = (player.position - VIEW / 2.0).clamp(ARENA.position, ARENA.end - VIEW)

# ---------- drawing ----------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), SPACE)
	_draw_stars()
	_draw_current()
	for puff: Dictionary in smoke:
		var t: float = puff["time"] / 2.4
		draw_circle(Vector2(puff["pos"]) - camera, 3.0 + 4.0 * t, Color(0.55, 0.53, 0.6, 0.7 * (1.0 - t)))
	if state == "fight" or state == "flee":
		_draw_side_wedges()
	if state == "harpooned":
		draw_line(_hook_origin() - camera, player.position - camera, CABLE, 1.5)
	if hook_warning > 0.0:
		_draw_hook_strip()
	for escort: Dictionary in escorts:
		if float(escort["warn"]) > 0.0:
			_draw_chain_lane(escort)
	_draw_ship(enemy)
	for escort: Dictionary in escorts:
		_draw_ship(escort["ship"])
	_draw_ship(player)
	if not harpoon.is_empty():
		_draw_harpoon()
	for flash: Dictionary in phase_flashes:
		var t: float = float(flash["time"]) / PHASE_SECONDS
		if t >= 0.0:
			draw_arc(Vector2(flash["pos"]) - camera, 4.0 + 14.0 * t, 0.0, TAU, 20, Color(PHASE, 1.0 - t), 2.0)
			draw_circle(Vector2(flash["pos"]) - camera, 6.0 * (1.0 - t), Color(CREAM, 0.8 * (1.0 - t)))
	if ring_warning > 0.0:
		var glow := 1.0 - ring_warning / RING_WARN_SECONDS
		for side in ["left", "right"]:
			var lamp := enemy.position + enemy.side_direction(side) * enemy.radius * 0.9 - camera
			draw_circle(lamp, 3.0 + 5.0 * glow, Color(BOLT, 0.35 + 0.5 * glow))
	for barrel: Dictionary in tnt if fires_barrels() else []:
		draw_set_transform(Vector2(barrel["pos"]) - camera, float(barrel["angle"]), Vector2.ONE)
		draw_rect(Rect2(-4, -2.5, 8, 5), RED)
		draw_rect(Rect2(-4, -0.5, 8, 1), INK)
		draw_set_transform(Vector2.ZERO)
		if fmod(_time * 10.0, 1.0) < 0.5:
			draw_rect(Rect2(Vector2(barrel["pos"]) - camera + Vector2(-1, -5), Vector2(2, 2)), GOLD)
	for egg: Dictionary in eggs:
		if egg.get("kind", "egg") == "boom":
			_draw_boom(egg)
		else:
			_draw_egg(egg)
	_draw_player_hook()
	for bolt: Dictionary in bolts:
		if bolt.get("kind", "bolt") == "egg":
			draw_set_transform(Vector2(bolt["pos"]) - camera, float(bolt["spin"]), Vector2.ONE)
			_draw_egg_shape(Vector2.ZERO, 1.0)
			draw_set_transform(Vector2.ZERO)
		elif bolt.get("kind", "bolt") == "turning":
			_draw_turning_bolt(bolt)
		elif bolt.get("kind", "bolt") == "chain":
			_draw_chain_shot(bolt)
		elif bolt.get("kind", "bolt") == "scrap":
			# A tumbling bit of plate: grey with a rust edge.
			draw_set_transform(Vector2(bolt["pos"]) - camera, float(bolt["spin"]) + _time * 7.0, Vector2.ONE)
			draw_rect(Rect2(-2.5, -2, 5, 4), SCRAP_RUST)
			draw_rect(Rect2(-1.5, -1, 3, 2), SCRAP_GREY)
			draw_set_transform(Vector2.ZERO)
		else:
			var colour := _bolt_colour()
			draw_circle(Vector2(bolt["pos"]) - camera, 4.0, Color(colour, 0.25))
			draw_circle(Vector2(bolt["pos"]) - camera, 2.0, colour)
	for burst: Dictionary in bursts:
		var t: float = burst["time"] / 0.4
		draw_circle(Vector2(burst["pos"]) - camera, float(burst["size"]) * (0.4 + 0.6 * t), Color(GOLD, 0.8 * (1.0 - t)))
		draw_circle(Vector2(burst["pos"]) - camera, float(burst["size"]) * 0.5 * (1.0 - t), Color(RED, 0.9 * (1.0 - t)))
	_draw_enemy_marker()
	_draw_hud()

## The banner shown when the battle is over.
func end_banner() -> String:
	match state:
		"won", "boarded":
			return String(enemy_definition.get("beaten_text", "THEY ARE BEATEN"))
		"harpooned":
			return String(enemy_definition.get("harpoon_text", "HARPOONED"))
		"lost":
			if lost_to_hook:
				return String(enemy_definition.get("harpoon_text", "HOOKED"))
			return String(player_definition.get("lost_text", "%s CAN'T TAKE MORE" % player.display_name.to_upper()))
	return ""

## The red lane an escort's chain shot will sweep, brighter as it gets close.
func _draw_chain_lane(escort: Dictionary) -> void:
	var ship: BattleShip = escort["ship"]
	var start := ship.position + ship.forward() * ship.radius - camera
	var along: Vector2 = escort["aim"]
	var across := along.orthogonal() * CHAIN_LENGTH / 2.0
	var share := 1.0 - float(escort["warn"]) / CHAIN_WARN
	var lane := PackedVector2Array([start + across, start + along * CHAIN_RANGE + across, start + along * CHAIN_RANGE - across, start - across])
	draw_colored_polygon(lane, Color(RED, 0.08 + 0.17 * share))
	draw_polyline(lane + PackedVector2Array([lane[0]]), Color(RED, 0.6), 1.0)

## Two iron balls on a chain, turned to the shot's spin.
func _draw_chain_shot(bolt: Dictionary) -> void:
	var at := Vector2(bolt["pos"]) - camera
	var half := Vector2.from_angle(float(bolt["spin"])) * CHAIN_LENGTH / 2.0
	var links := int(CHAIN_LENGTH / 3.0)
	for k in links + 1:
		draw_circle((at - half).lerp(at + half, float(k) / links), 1.0, CABLE if k % 2 == 0 else MUTED)
	for end in [at - half, at + half]:
		draw_circle(end, 3.5, INK)
		draw_circle(end, 2.5, Color("6e6c78"))
		draw_circle(end + Vector2(-0.8, -0.8), 0.8, CREAM)

## The exploding bolt: its red circle, filling as the bolt gets there, and
## the bolt itself on a straight line.
func _draw_boom(egg: Dictionary) -> void:
	var t: float = clampf(float(egg["time"]) / float(egg["flight"]), 0.0, 1.0)
	var target := Vector2(egg["to"]) - camera
	draw_circle(target, BOOM_RADIUS, Color(RED, 0.1 + 0.2 * t))
	draw_arc(target, BOOM_RADIUS, 0.0, TAU, 32, Color(RED, 0.85), 1.5)
	draw_arc(target, BOOM_RADIUS * t, 0.0, TAU, 32, Color(RED, 0.6), 1.0)
	var from := Vector2(egg["from"]) - camera
	var at := from.lerp(target, t)
	var direction := (target - from).normalized()
	draw_line(at - direction * 7.0, at, _bolt_colour(), 2.0)
	draw_circle(at, 2.5, RED)

## The turning bolt and the dotted path it will take.
func _draw_turning_bolt(bolt: Dictionary) -> void:
	var at := Vector2(bolt["pos"]) - camera
	var points := [at]
	if not bolt["turned"]:
		points.append(Vector2(bolt["bend"]) - camera)
	var target := Vector2(bolt["target"]) - camera
	points.append(target)
	for i in points.size() - 1:
		var from: Vector2 = points[i]
		var to: Vector2 = points[i + 1]
		var steps := int(from.distance_to(to) / 7.0)
		for k in steps:
			draw_circle(from.lerp(to, (k + 0.5) / maxf(1.0, steps)), 1.0, Color(RED, 0.7))
	var colour := _bolt_colour()
	draw_circle(at, 4.0, Color(colour, 0.25))
	draw_circle(at, 2.0, colour)

## The Lasta's hook in flight on its chain, the chain while the enemy is held,
## and a gold arc round the held ship that runs down with the hold.
func _draw_player_hook() -> void:
	if not player_harpoon.is_empty():
		var head := Vector2(player_harpoon["pos"]) - camera
		draw_line(_player_hook_origin(String(player_harpoon["side"])) - camera, head, CABLE, 1.5)
		var direction := Vector2(player_harpoon["vel"]).normalized()
		draw_colored_polygon(PackedVector2Array([head + direction * 5.0, head - direction * 2.0 + direction.orthogonal() * 4.0,
			head - direction * 2.0 - direction.orthogonal() * 4.0]), CABLE)
	if hold_left > 0.0 and held != null:
		var to_held := held.position - player.position
		var side := "left" if player.side_direction("left").dot(to_held) > 0.0 else "right"
		var from := _player_hook_origin(side) - camera
		var to := held.position - camera
		var links := int(from.distance_to(to) / 5.0)
		for k in links:
			draw_circle(from.lerp(to, (k + 0.5) / maxf(1.0, links)), 1.5, CABLE)
		draw_arc(to, held.radius + 6.0, -PI / 2.0, -PI / 2.0 + TAU * hold_left / HOOK_HOLD, 32, GOLD, 2.0)

## An egg in the air: the red circle where it will land, filling as it falls,
## its shadow on the way, and the egg itself on a high arc.
func _draw_egg(egg: Dictionary) -> void:
	var t: float = clampf(float(egg["time"]) / EGG_FLIGHT, 0.0, 1.0)
	var target := Vector2(egg["to"]) - camera
	draw_circle(target, EGG_CIRCLE, Color(RED, 0.12 + 0.2 * t))
	draw_arc(target, EGG_CIRCLE, 0.0, TAU, 28, Color(RED, 0.85), 1.5)
	draw_arc(target, EGG_CIRCLE * t, 0.0, TAU, 28, Color(RED, 0.6), 1.0)
	var ground := Vector2(egg["from"]).lerp(Vector2(egg["to"]), t) - camera
	draw_circle(ground, 3.0, Color(INK, 0.5))
	var height := sin(PI * t) * 46.0
	_draw_egg_shape(ground - Vector2(0, height), 1.0 + sin(PI * t) * 0.8)

## An egg pointing along +x at `at`, in the current transform.
func _draw_egg_shape(at: Vector2, scale_by: float) -> void:
	var points := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		var x := cos(a) * (3.2 if cos(a) > 0.0 else 2.6)
		points.append(at + Vector2(x, sin(a) * 2.3) * scale_by)
	draw_colored_polygon(points, EGG_SHELL)
	points.append(points[0])
	draw_polyline(points, Color(EGG_SPECKLE, 0.9), 0.6)
	draw_circle(at + Vector2(0.8, -0.6) * scale_by, 0.5 * scale_by, EGG_SPECKLE)
	draw_circle(at + Vector2(-1.0, 0.7) * scale_by, 0.5 * scale_by, EGG_SPECKLE)

func _bolt_colour() -> Color:
	return Color(String(enemy_definition["bolt_colour"])) if enemy_definition.has("bolt_colour") else BOLT

## The harpoon in flight: a slack cable back to the hackers' nose and a barbed head.
func _draw_harpoon() -> void:
	var head := Vector2(harpoon["pos"]) - camera
	var nose := _hook_origin() - camera
	var sag := (head - nose).orthogonal().normalized() * minf(10.0, head.distance_to(nose) * 0.1)
	var cable := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		cable.append(nose.lerp(head, t) + sag * sin(t * PI))
	draw_polyline(cable, CABLE, 1.0)
	var along := Vector2(harpoon["vel"]).normalized()
	var across := along.orthogonal()
	draw_colored_polygon(PackedVector2Array([head + along * 6.0, head + across * 3.0, head - across * 3.0]), Color("6e6c78"))
	draw_line(head - along * 3.0 + across * 4.0, head, CREAM, 1.0)
	draw_line(head - along * 3.0 - across * 4.0, head, CREAM, 1.0)

## The red strip along which the side hook will fly, brighter as it gets close.
func _draw_hook_strip() -> void:
	var start := _hook_origin() - camera
	var length := float(enemy_definition.get("harpoon_range", 160.0)) * HARPOON_REACH
	var along := hook_aim.normalized()
	var across := along.orthogonal() * HOOK_STRIP / 2.0
	var share := 1.0 - hook_warning / float(enemy_definition.get("hook_warn", 1.0))
	var strip := PackedVector2Array([start + across, start + along * length + across, start + along * length - across, start - across])
	draw_colored_polygon(strip, Color(RED, 0.2 + 0.3 * share))
	draw_polyline(strip + PackedVector2Array([strip[0]]), Color(RED, 0.8), 1.0)

func _draw_stars() -> void:
	for star: Array in _stars:
		var at: Vector2 = star[0] - camera * float(star[1])
		at = Vector2(fposmod(at.x, VIEW.x), fposmod(at.y, VIEW.y))
		draw_rect(Rect2(at, Vector2(2, 2) if star[2] else Vector2.ONE), Color(CREAM, 0.5 + 0.4 * float(star[1])))

func _draw_current() -> void:
	var direction := current_direction()
	var across := direction.orthogonal()
	var length := current_from.distance_to(current_to)
	for grain: Array in _dust:
		var along := fposmod(float(grain[0]) + _time * current_strength * 1.6 * float(grain[2]) / length, 1.0)
		var at := current_from + direction * along * length + across * float(grain[1]) * current_width - camera
		if Rect2(Vector2(-8, -8), VIEW + Vector2(16, 16)).has_point(at):
			draw_line(at, at + direction * 5.0 * float(grain[2]), Color(LAVENDER, 0.25 + 0.2 * float(grain[2])))

func _draw_side_wedges() -> void:
	for side in ["left", "right"]:
		if not player.ready_to_fire(side):
			continue
		var out := player.side_direction(side)
		for edge in [-BattleShip.SIDE_WEDGE, BattleShip.SIDE_WEDGE]:
			var ray := out.rotated(edge)
			for i in range(3, 12):
				draw_rect(Rect2(player.position + ray * (i * 11.0) - camera, Vector2.ONE), Color(GOLD, 0.5))

func _draw_ship(ship: BattleShip) -> void:
	if ship == null or ship.texture == null:
		return
	var tint := Color(1.0, 0.55, 0.55) if ship.hit_flash > 0.0 else Color.WHITE
	draw_set_transform(ship.position - camera, ship.heading, Vector2.ONE)
	draw_texture(ship.texture, -ship.texture.get_size() / 2.0, tint)
	draw_set_transform(Vector2.ZERO)

## An arrow at the edge of the screen pointing to each enemy ship that is off it.
func _draw_enemy_marker() -> void:
	for ship in _enemy_ships():
		var at := ship.position - camera
		if Rect2(Vector2.ZERO, VIEW).has_point(at):
			continue
		var colour := _enemy_colour() if ship == enemy else Color(String(_escort_of(ship)["definition"].get("colour", "b49be8")))
		var center := VIEW / 2.0
		var direction := (at - center).normalized()
		var edge := center + direction * minf(absf((VIEW.x / 2.0 - 16.0) / direction.x) if absf(direction.x) > 0.001 else INF, absf((VIEW.y / 2.0 - 16.0) / direction.y) if absf(direction.y) > 0.001 else INF)
		var side := direction.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([edge + direction * 8.0, edge + side, edge - side]), colour)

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
	# The hull bar starts after the ship's name, so a long name widens the panel.
	var hull_label := "%s HULL" % player.display_name.to_upper()
	var bar_x := maxf(92.0, 20.0 + get_theme_default_font().get_string_size(hull_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	_panel(Rect2(8, 8, bar_x + 64.0, 52), GOLD)
	_text(Vector2(14, 21), hull_label)
	_bar(Rect2(bar_x, 13, 66, 7), float(player.hull) / player.max_hull, GREEN)
	_text(Vector2(14, 36), "CREW %d" % crew.size())
	_draw_weapon_row(bar_x)
	var enemy_colour := _enemy_colour()
	# While escorts fight, the panel shows the nearest one and how many are left.
	var shown := target()
	var shown_colour := enemy_colour if shown == enemy else Color(String(_escort_of(shown)["definition"].get("colour", "b49be8")))
	_panel(Rect2(472, 8, 160, 30), shown_colour)
	var title := shown.display_name.to_upper()
	if shown != enemy:
		title = "%s  %d LEFT" % [title, live_escorts().size() + escort_waves.reduce(func(sum: int, count: int) -> int: return sum + count, 0)]
	_text(Vector2(478, 21), ("WRECKED" if state == "boarded" else "ENGINE DEAD") if enemy_disabled else title, shown_colour)
	_bar(Rect2(478, 26, 148, 6), float(shown.hull) / shown.max_hull, shown_colour.darkened(0.25))
	_draw_controls()
	if player.turbo_installed:
		var turbo_text := "SHIFT TURBO" if player.turbo_wait <= 0.0 else ("TURBO ON" if player.turbo_left > 0.0 else "TURBO %.1fs" % player.turbo_wait)
		_text(Vector2(330, 347), turbo_text, GOLD)
	_panel(Rect2(540, 334, 92, 18), LAVENDER)
	_text(Vector2(546, 347), "CURRENT", LAVENDER)
	var arrow_at := Vector2(612, 343)
	var direction := current_direction()
	draw_line(arrow_at - direction * 8.0, arrow_at + direction * 8.0, LAVENDER, 1.5)
	draw_colored_polygon(PackedVector2Array([arrow_at + direction * 10.0, arrow_at + direction * 4.0 + direction.orthogonal() * 4.0, arrow_at + direction * 4.0 - direction.orthogonal() * 4.0]), LAVENDER)
	if not radio_line.is_empty():
		var speaker := String(radio_line[0])
		var line := ("%s: %s" % [speaker.to_upper(), radio_line[1]]) if speaker != "" else String(radio_line[1])
		# Lines from anyone outside the crew come from the enemy ship.
		var from_enemy := speaker != "" and not crew.has(speaker)
		_panel(Rect2(96, 300, 448, 24), enemy_colour if from_enemy else GOLD)
		_text(Vector2(96, 316), line, enemy_colour if from_enemy else CREAM, 11, HORIZONTAL_ALIGNMENT_CENTER, 448)
	if is_over():
		var banner := end_banner()
		var colour := GOLD if state == "won" or state == "boarded" else RED
		_panel(Rect2(170, 150, 300, 40), colour)
		_text(Vector2(170, 175), banner, colour, 16, HORIZONTAL_ALIGNMENT_CENTER, 300)
	if paused:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(INK, 0.6))
		_text(Vector2(0, 176), "Paused. Esc to go on.", CREAM, 16, HORIZONTAL_ALIGNMENT_CENTER, VIEW.x)

## The reload bars under the hull bar: one for each side's TNT.
func _draw_weapon_row(bar_x: float) -> void:
	_text(Vector2(14, 52), "LEFT")
	_bar(Rect2(42, 46, 40, 6), player.loaded_share("left"), GOLD if player.ready_to_fire("left") else RED)
	_text(Vector2(88, 52), "RIGHT")
	_bar(Rect2(126, 46, bar_x - 60.0, 6), player.loaded_share("right"), GOLD if player.ready_to_fire("right") else RED)

## The panel at the bottom left with the keys.
func _draw_controls() -> void:
	if player_hook:
		_panel(Rect2(8, 334, 300, 18), GOLD)
		_text(Vector2(14, 347), "Q fire left   E fire right   R hook")
		var hook_ready := hook_wait <= 0.0 and player_harpoon.is_empty() and hold_left <= 0.0
		_text(Vector2(206, 347), "HOOK", GOLD if hook_ready else MUTED)
		_bar(Rect2(240, 342, 60, 6), 1.0 - hook_wait / hook_cooldown, GOLD if hook_ready else RED)
	else:
		_panel(Rect2(8, 334, 252, 18), GOLD)
		_text(Vector2(14, 347), "Q fire left   E fire right   SHOT: TNT")
