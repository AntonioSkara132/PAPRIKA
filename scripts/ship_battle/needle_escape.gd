class_name NeedleEscape
extends ShipBattle

## Veki's escape from Skrapa: she flies the Needle ("needle" in GameData.SHIPS) alone against
## the three Breecian escorts that were waiting over the plateau, two "breecia_escort" and one
## "breecia_escort_light".
##
## The Needle fights nose first, unlike the Lasta, which turns a side to the enemy. It has no
## side launchers. Space fires its nose cannons: one shell from each, straight ahead, that flies
## out to "cannon_range" and bursts on the first escort it touches. Q and E sidestep the Needle
## left or right by DODGE_DISTANCE over DODGE_SECONDS, once every "dodge_cooldown" seconds,
## without turning her. The arrow keys or WASD steer as in every ship battle. A dotted line
## from her nose shows where the cannons reach while they are loaded.
##
## The escorts fight as they do in the fleet battle (scripts/ship_battle/fleet_battle.gd): each
## runs at the Needle, aiming where she will be, throws dynamite straight ahead from its nose
## launchers when she is within DYNAMITE_REACH and nearly dead ahead, then turns away for
## BREAK_SECONDS and comes round again. Their dynamite only hurts the Needle. The cannons reach
## further than the dynamite, so the Needle can hit an escort on its run in before it can
## throw, and a sidestep takes her out of the line of a throw. At 0 hull an escort's engine
## dies and it drifts off.
##
## There is no main enemy ship: `enemy` is kept only because ShipBattle needs one, and it is
## never drawn, hit or steered. The battle is won when all three escorts are drifting and lost
## when the Needle's hull reaches 0. SkrapaWorld opens it with GameWorld.open_ship_battle().
## Radio events, besides ShipBattle's: "nose_open" (an escort is in front of the loaded
## cannons and in reach).

const ESCORTS := ["breecia_escort", "breecia_escort_light", "breecia_escort"]
## How far from the Needle each escort starts, and at what angle from her heading.
const ESCORT_STARTS := [[300.0, -0.9], [320.0, 0.9], [340.0, PI]]
## An escort's size in this battle, matching its 40 by 24 sprite.
const ESCORT_RADIUS := 12.0
const DYNAMITE_SPEED := 210.0
const DYNAMITE_FUSE := 1.0
const DYNAMITE_REACH := 150.0
const DYNAMITE_BURST := 12.0
## How directly an escort must face where the Needle will be to throw.
const DYNAMITE_AIM := 0.22
## Seconds an escort turns away after it throws, and how hard it turns.
const BREAK_SECONDS := 1.4
const BREAK_TURN := 1.3
const SHELL_SPEED := 300.0
const SHELL_BURST := 6.0
## How far apart the two nose cannons sit, as a share of the Needle's radius either side.
const CANNON_SPREAD := 0.5
const DODGE_DISTANCE := 46.0
const DODGE_SECONDS := 0.25
## How nearly dead ahead an escort must be for the "nose_open" hint, in radians.
const NOSE_HINT_AIM := 0.15

const DYNAMITE_RED := Color("b8322a")
const FUSE_SPARK := Color("ffd27a")
const SHELL_CORE := Color("fff2c0")

## Dynamite in the air: {pos, vel, fuse, damage, angle, spin}.
var sticks: Array = []
## Cannon shells in the air: {pos, vel, life, damage}.
var shells: Array = []
## Seconds until the nose cannons can fire again, and until the next sidestep.
var cannon_wait := 0.0
var dodge_wait := 0.0
## Seconds left of the sidestep under way, and which way it goes (-1 left, 1 right).
var dodge_left := 0.0
var dodge_side := 0.0
var _nose_hint_wait := 2.0

func _init() -> void:
	player_id = "needle"
	enemy_id = "breecia_escort"
	crew = ["Veki"]

func start(_ship_id: String = "breecia_escort") -> void:
	super.start("breecia_escort")
	player.position = Vector2(560, 640)
	player.heading = -0.5
	player.speed = player.max_speed * 0.6
	# The placeholder enemy waits far outside the arena.
	enemy.position = Vector2(-4000, -4000)
	enemy.speed = 0.0
	sticks.clear()
	shells.clear()
	cannon_wait = 0.0
	dodge_wait = 0.0
	dodge_left = 0.0
	escorts.clear()
	for i in ESCORTS.size():
		var ship_id := String(ESCORTS[i])
		var place: Array = ESCORT_STARTS[i]
		var at := player.position + Vector2.from_angle(player.heading + float(place[1])) * float(place[0])
		at = at.clamp(ARENA.position + Vector2.ONE * 40.0, ARENA.end - Vector2.ONE * 40.0)
		var ship := BattleShip.new(ship_id, at, (player.position - at).angle())
		ship.radius = ESCORT_RADIUS
		ship.speed = ship.max_speed * 0.5
		escorts.append({"ship": ship, "definition": GameData.ship(ship_id), "wait": 1.2 + i * 0.9, "warn": 0.0,
			"aim": Vector2.RIGHT, "slot": i, "disabled": false, "spin": 0.0, "wreck_time": 0.0,
			"break_time": 0.0, "break_turn": 0.0})
	_follow_camera()

# ---------- the Needle's controls ----------

func _input(event: InputEvent) -> void:
	if not visible or paused or not (event is InputEventKey or event is InputEventAction):
		super._input(event)
		return
	if event.is_action_pressed("ship_fire_left"):
		dodge(-1.0)
	elif event.is_action_pressed("ship_fire_right"):
		dodge(1.0)
	elif event.is_action_pressed("attack"):
		fire_cannons()
	else:
		super._input(event)
		return
	get_viewport().set_input_as_handled()

func cannon_range() -> float:
	return float(player_definition.get("cannon_range", 240.0))

func cannons_ready() -> bool:
	return cannon_wait <= 0.0 and state == "fight"

## One shell from each nose cannon, straight ahead. Returns true when they fired.
func fire_cannons() -> bool:
	if not cannons_ready():
		return false
	var count := int(player_definition.get("nose_cannons", 2))
	for i in count:
		var across := (float(i) - float(count - 1) / 2.0) * 2.0 * CANNON_SPREAD * player.radius
		shells.append({"pos": player.position + player.forward() * player.radius + player.forward().orthogonal() * across,
			"vel": player.forward() * (SHELL_SPEED + player.speed), "life": cannon_range() / SHELL_SPEED,
			"damage": int(player_definition.get("cannon_damage", 6))})
	cannon_wait = float(player_definition.get("cannon_reload", 1.4))
	return true

## Starts a sidestep to the left (-1) or right (1) of the Needle's nose. False while one is
## under way or the last is still cooling down.
func dodge(side: float) -> bool:
	if state != "fight" or dodge_wait > 0.0 or dodge_left > 0.0:
		return false
	dodge_side = signf(side)
	dodge_left = DODGE_SECONDS
	dodge_wait = float(player_definition.get("dodge_cooldown", 1.8))
	return true

## Straight out of the side the sidestep goes to.
func dodge_direction() -> Vector2:
	return player.side_direction("left" if dodge_side < 0.0 else "right")

## Share of the cannons' reload done: 1 when loaded.
func cannon_loaded_share() -> float:
	var reload := float(player_definition.get("cannon_reload", 1.4))
	return 1.0 - clampf(cannon_wait / reload, 0.0, 1.0)

func dodge_loaded_share() -> float:
	var cooldown := float(player_definition.get("dodge_cooldown", 1.8))
	return 1.0 - clampf(dodge_wait / cooldown, 0.0, 1.0)

# ---------- each step ----------

func step(delta: float) -> void:
	super.step(delta)
	if is_over():
		return
	cannon_wait = maxf(0.0, cannon_wait - delta)
	dodge_wait = maxf(0.0, dodge_wait - delta)
	if dodge_left > 0.0:
		var used := minf(delta, dodge_left)
		dodge_left -= used
		player.position += dodge_direction() * DODGE_DISTANCE * used / DODGE_SECONDS
		_keep_in_arena(player)
		_follow_camera()
	_tick_shells(delta)
	_tick_sticks(delta)
	_nose_hint(delta)

func _tick_shells(delta: float) -> void:
	for shell: Dictionary in shells.duplicate():
		shell["pos"] += shell["vel"] * delta
		shell["life"] = float(shell["life"]) - delta
		var at: Vector2 = shell["pos"]
		var struck: BattleShip = null
		for ship in _enemy_ships():
			if ship.position.distance_to(at) <= ship.radius + 2.0:
				struck = ship
				break
		if struck != null:
			shells.erase(shell)
			bursts.append({"pos": at, "time": 0.0, "size": SHELL_BURST + 4.0})
			_damage(struck, int(shell["damage"]))
			if is_over():
				return
		elif float(shell["life"]) <= 0.0:
			shells.erase(shell)

## Dynamite flies straight, slowing a little, and bursts when it touches the Needle or its fuse
## runs out; the burst hurts only the Needle.
func _tick_sticks(delta: float) -> void:
	for stick: Dictionary in sticks.duplicate():
		stick["pos"] += stick["vel"] * delta
		stick["vel"] *= maxf(0.0, 1.0 - TNT_DRAG * delta)
		stick["fuse"] = float(stick["fuse"]) - delta
		stick["angle"] = float(stick["angle"]) + float(stick["spin"]) * delta
		var at: Vector2 = stick["pos"]
		if at.distance_to(player.position) <= player.radius + 2.0 or float(stick["fuse"]) <= 0.0:
			sticks.erase(stick)
			bursts.append({"pos": at, "time": 0.0, "size": DYNAMITE_BURST + 4.0})
			if at.distance_to(player.position) <= player.radius + DYNAMITE_BURST:
				_damage(player, int(stick["damage"]))
			if is_over():
				return

## Tells the player to fire when an escort is in front of the loaded cannons and in reach.
func _nose_hint(delta: float) -> void:
	_nose_hint_wait -= delta
	if _nose_hint_wait > 0.0 or not cannons_ready():
		return
	var to := target().position - player.position
	if to.length() <= cannon_range() and absf(player.forward().angle_to(to)) <= NOSE_HINT_AIM:
		_nose_hint_wait = SIDE_HINT_SECONDS
		_say("nose_open", false)

# ---------- the escorts ----------

## The escorts still fighting; the placeholder enemy is never one of them.
func _enemy_ships() -> Array[BattleShip]:
	var ships: Array[BattleShip] = []
	for escort: Dictionary in live_escorts():
		ships.append(escort["ship"])
	return ships

func _hook_targets() -> Array[BattleShip]:
	return _enemy_ships()

## The nearest escort still fighting, or the last one to go down once none is.
func target() -> BattleShip:
	var nearest: BattleShip = null
	var best := INF
	for escort: Dictionary in live_escorts():
		var distance := player.position.distance_to(escort["ship"].position)
		if distance < best:
			best = distance
			nearest = escort["ship"]
	if nearest == null and not escorts.is_empty():
		nearest = escorts[-1]["ship"]
	return nearest if nearest != null else enemy

func _enemy_turn(_delta: float) -> void:
	pass

## All three down wins the battle; there are no more waves.
func _next_escort_wave() -> void:
	if live_escorts().is_empty() and not is_over():
		_end("won")

## The escort's turn as in the fleet battle: run at the Needle, throw, break off, come round.
func _escort_turn(escort: Dictionary, delta: float) -> void:
	if escort["disabled"]:
		super._escort_turn(escort, delta)
		return
	var ship: BattleShip = escort["ship"]
	escort["wait"] = float(escort["wait"]) - delta
	var desired := ship.heading
	if float(escort["break_time"]) > 0.0:
		escort["break_time"] = float(escort["break_time"]) - delta
		desired = ship.heading + float(escort["break_turn"])
	else:
		var to := player.position - ship.position
		var lead := player.position + (player.forward() * player.speed + player.drift) * (to.length() / DYNAMITE_SPEED)
		desired = (lead - ship.position).angle()
		if float(escort["wait"]) <= 0.0 and to.length() <= DYNAMITE_REACH + player.radius * 0.5 and absf(angle_difference(ship.heading, desired)) <= DYNAMITE_AIM:
			_throw_dynamite(escort)
			_break_off(escort, 1.0)
		elif to.length() < player.radius + ship.radius + 30.0:
			# Too close to throw well: pull away and come round again.
			_break_off(escort, 0.6)
	ship.steer_and_move(clampf(angle_difference(ship.heading, desired) * 2.5, -1.0, 1.0), 1.0, current_at(ship.position), delta)
	_keep_in_arena(ship)

func _break_off(escort: Dictionary, share: float) -> void:
	escort["break_time"] = BREAK_SECONDS * share
	escort["break_turn"] = BREAK_TURN if rng.randf() < 0.5 else -BREAK_TURN

## Dynamite straight ahead from each nose launcher.
func _throw_dynamite(escort: Dictionary) -> void:
	var ship: BattleShip = escort["ship"]
	var definition: Dictionary = escort["definition"]
	var count := int(definition.get("nose_launchers", 1))
	for i in count:
		var across := (float(i) - float(count - 1) / 2.0) * ship.radius * 0.9
		sticks.append({"pos": ship.position + ship.forward() * ship.radius + ship.forward().orthogonal() * across,
			"vel": ship.forward() * DYNAMITE_SPEED + ship.forward() * ship.speed * 0.5,
			"fuse": DYNAMITE_FUSE + rng.randf_range(-0.05, 0.05), "damage": int(definition.get("dynamite_damage", 3)),
			"angle": ship.heading, "spin": rng.randf_range(-9.0, 9.0)})
	escort["wait"] = float(definition.get("reload", 3.0))

func _end(result: String) -> void:
	super._end(result)
	sticks.clear()
	shells.clear()
	dodge_left = 0.0

func end_banner() -> String:
	if state == "won":
		return "THE ESCORTS ARE ADRIFT"
	return super.end_banner()

# ---------- drawing ----------

func _draw_ship(ship: BattleShip) -> void:
	if ship == enemy:
		return
	if ship == player and dodge_left > 0.0:
		# A faint copy where the sidestep started.
		var back := -dodge_direction() * DODGE_DISTANCE * (1.0 - dodge_left / DODGE_SECONDS)
		draw_set_transform(player.position + back - camera, player.heading, Vector2.ONE)
		draw_texture(player.texture, -player.texture.get_size() / 2.0, Color(1, 1, 1, 0.3))
		draw_set_transform(Vector2.ZERO)
	super._draw_ship(ship)

## The Needle has no side launchers, so instead of the side wedges a dotted line runs from her
## nose as far as the cannons reach, while they are loaded.
func _draw_side_wedges() -> void:
	if not cannons_ready():
		return
	var from := player.position + player.forward() * player.radius
	var steps := int(cannon_range() / 12.0)
	for i in range(1, steps + 1):
		draw_rect(Rect2(from + player.forward() * (i * 12.0) - camera, Vector2.ONE), Color(GOLD, 0.55))

## Drawn just before the HUD, so the shots fly under the panels.
func _draw_enemy_marker() -> void:
	for stick: Dictionary in sticks:
		draw_set_transform(Vector2(stick["pos"]) - camera, float(stick["angle"]), Vector2.ONE)
		draw_rect(Rect2(-4, -1.5, 8, 3), DYNAMITE_RED)
		draw_set_transform(Vector2.ZERO)
		if fmod(_time * 12.0, 1.0) < 0.5:
			var tail := Vector2(stick["pos"]) - Vector2.from_angle(float(stick["angle"])) * 5.0 - camera
			draw_rect(Rect2(tail - Vector2(1, 1), Vector2(2, 2)), FUSE_SPARK)
	for shell: Dictionary in shells:
		var at := Vector2(shell["pos"]) - camera
		var back := Vector2(shell["vel"]).normalized() * 5.0
		draw_line(at - back, at, Color(GOLD, 0.6), 2.0)
		draw_circle(at, 1.5, SHELL_CORE)
	super._draw_enemy_marker()

func _draw_weapon_row(bar_x: float) -> void:
	_text(Vector2(14, 52), "FIRE")
	_bar(Rect2(42, 46, 40, 6), cannon_loaded_share(), GOLD if cannons_ready() else RED)
	_text(Vector2(88, 52), "DODGE")
	var dodge_ready := dodge_wait <= 0.0 and dodge_left <= 0.0
	_bar(Rect2(128, 46, bar_x - 62.0, 6), dodge_loaded_share(), GOLD if dodge_ready else RED)

func _draw_controls() -> void:
	_panel(Rect2(8, 334, 300, 18), GOLD)
	_text(Vector2(14, 347), "SPACE nose cannons   Q dodge left   E dodge right")
