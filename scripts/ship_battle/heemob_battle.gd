class_name HeemobBattle
extends ShipBattle

## The stolen escort against HeeMob's ship (HeemobChapter). HeeMob wants the Lastans on her stage,
## not sunk: her guns slow the escort down.
##
## - The escort has one chain-shot gun on each side instead of TNT.
## - Her spotlight: a ring of light runs ahead of the escort for FOLLOW_SECONDS, to where the escort
##   will be STOP_SECONDS later if it keeps its speed and its turn. Then it stops and turns red for
##   STOP_SECONDS, and shells fall inside it: the escort has to turn another way or brake.
##   Whoever is in the light when they land is hit
##   (SHELL_DAMAGE) and slowed to SLOW_SHARE of its speed for SLOW_SECONDS. Below half her hull she
##   has two lights, the second half a round behind the first.
## - At READY_SHARE of her hull her engine coughs, she slows down and the escort's hook holds
##   ("boarded"). Before that the hook passes her by. Her hull never reaches 0.
##
## Radio events, besides ShipBattle's: "spot" (the first light), "spot_two", "caught", "come_up".

const SPOT_RADIUS := 28.0
const SPOT_SPEED := 100.0
const FOLLOW_SECONDS := 2.6
const STOP_SECONDS := 1.4
const SPOT_GAP := 1.4
const SHELL_DAMAGE := 12
const SLOW_SHARE := 0.45
const SLOW_SECONDS := 2.0
const READY_SHARE := 0.35
const TWO_LIGHTS_SHARE := 0.6
const LIGHT := Color("fff2c0")

const LINES := {
	"start": [["HeeMob", "Ladies and gentlemen, live tonight: a chase! Do keep up!"],
		["Veki", "I'll keep her side to them. Chain shot's loaded, one gun each side."]],
	"side_open": [["Donat", "She's off our {side}. Fire!"]],
	"spot": [["Veki", "She's put a light on us. It runs ahead of us. When it stops, turn away or brake!"]],
	"spot_two": [["HeeMob", "Oh, you're good. Second spotlight, please!"]],
	"caught": [["Veki", "She's shooting at our engine. She wants us slow, not sunk."]],
	"low": [["Veki", "This ship won't take much more of that."]],
	"enemy_hit": [["HeeMob", "Mind the sequins! I sewed those on myself!"]],
	"come_up": [["HeeMob", "Fine, fine, come up then! Wipe your feet!"], ["Veki", "She's slowing down. Hook her, R!"]],
	"hook_missed": [["Donat", "Missed. Give it a moment and throw again."]],
	"boarded": [["Donat", "Got her."]],
}

## The lights, each {pos, time, state ("wait", "follow", "stop")}.
var spots: Array = []
## Seconds the escort is still slowed after a hit.
var slow_left := 0.0
var worn_down := false
## How fast the escort turns now, in radians a second, a little smoothed.
var turning := 0.0
var stats := {"shells": 0, "caught": 0}

func _init() -> void:
	enemy_id = "heemob_ship"
	player_id = "stolen_escort"
	lines = LINES

func start(_ship_id: String = "heemob_ship") -> void:
	super.start("heemob_ship")
	player_hook = true
	worn_down = false
	slow_left = 0.0
	turning = 0.0
	spots = [{"pos": player.position, "time": 2.0, "state": "wait"}]

func boarded_by_hook() -> bool:
	return true

func _hook_targets() -> Array[BattleShip]:
	var targets: Array[BattleShip] = []
	if worn_down:
		targets.append(enemy)
	return targets

func step(delta: float) -> void:
	if is_over() or state == "over":
		super.step(delta)
		return
	slow_left = maxf(0.0, slow_left - delta)
	var full := player.max_speed
	if slow_left > 0.0:
		player.max_speed = full * SLOW_SHARE
		player.speed = minf(player.speed, player.max_speed)
		if fmod(_time, 0.14) < delta:
			smoke.append({"pos": player.position - player.forward() * player.radius, "time": 0.0})
	var heading := player.heading
	super.step(delta)
	turning = lerpf(turning, angle_difference(heading, player.heading) / maxf(delta, 0.001), minf(1.0, delta * 8.0))
	player.max_speed = full
	if not is_over():
		_tick_spots(delta)

func _tick_spots(delta: float) -> void:
	if worn_down:
		return
	for spot: Dictionary in spots:
		spot["time"] = float(spot["time"]) - delta
		match String(spot["state"]):
			"wait":
				if float(spot["time"]) <= 0.0:
					spot["state"] = "follow"
					spot["time"] = FOLLOW_SECONDS
					spot["pos"] = enemy.position
					_say("spot")
			"follow":
				var ahead := where_escort_will_be()
				spot["pos"] = Vector2(spot["pos"]).move_toward(ahead, SPOT_SPEED * (2.5 if Vector2(spot["pos"]).distance_to(ahead) > SPOT_RADIUS else 1.0) * delta)
				if float(spot["time"]) <= 0.0:
					spot["state"] = "stop"
					spot["time"] = STOP_SECONDS
					GameAudio.play("launch")
			"stop":
				if float(spot["time"]) <= 0.0:
					spot["state"] = "wait"
					spot["time"] = SPOT_GAP
					_land(Vector2(spot["pos"]))
	if spots.size() == 1 and enemy.hull <= enemy.max_hull * TWO_LIGHTS_SHARE:
		spots.append({"pos": enemy.position, "time": float(spots[0]["time"]) + (FOLLOW_SECONDS + STOP_SECONDS) * 0.5, "state": "wait"})
		_say("spot_two")

## Where the escort is in STOP_SECONDS if it keeps its speed and its turn.
func where_escort_will_be() -> Vector2:
	var at := player.position
	for k in 6:
		var part := STOP_SECONDS / 6.0
		at += (Vector2.from_angle(player.heading + turning * part * (k + 0.5)) * player.speed + player.drift) * part
	return at

func _land(at: Vector2) -> void:
	stats["shells"] = int(stats["shells"]) + 1
	GameAudio.play("blast")
	for k in 5:
		var off := Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 4.0 + 0.6) * SPOT_RADIUS * 0.6
		bursts.append({"pos": at + off, "time": 0.0, "size": SPOT_RADIUS * 0.45})
	if player.position.distance_to(at) <= SPOT_RADIUS:
		stats["caught"] = int(stats["caught"]) + 1
		slow_left = SLOW_SECONDS
		_damage(player, SHELL_DAMAGE)
		if not player.sunk():
			_say("caught")

## Once she has let them come up, bumping into her costs the escort nothing.
func _damage(ship: BattleShip, amount: int) -> void:
	if worn_down and ship == player:
		return
	super._damage(ship, amount)
	if ship == enemy and not worn_down and state == "fight" and enemy.hull <= enemy.max_hull * READY_SHARE:
		worn_down = true
		spots.clear()
		enemy.max_speed *= 0.4
		_radio_queue.clear()
		radio_time = 0.0
		_say("come_up")
		# The first throw is never kept waiting by an earlier miss.
		hook_wait = 0.0

## Once she lets them come up she only drifts along.
func _enemy_turn(delta: float) -> void:
	if worn_down:
		enemy.steer_and_move(0.15, 0.3, current_at(enemy.position), delta)
		_keep_in_arena(enemy)
		if fmod(_time, 0.2) < delta:
			smoke.append({"pos": enemy.position - enemy.forward() * enemy.radius, "time": 0.0})
		return
	super._enemy_turn(delta)

func _tick_player_hook(delta: float) -> void:
	super._tick_player_hook(delta)
	hook_wait = minf(hook_wait, 3.0)

## The lines still waiting go with the battle, but the one for its end.
func _end(result: String) -> void:
	_radio_queue.clear()
	radio_time = 0.0
	spots.clear()
	super._end(result)

# ---------- drawing ----------

func _draw_ship(ship: BattleShip) -> void:
	if ship == enemy:
		for spot: Dictionary in spots:
			_draw_spot(spot)
	super._draw_ship(ship)
	if ship == player:
		for shot: Dictionary in tnt:
			_draw_chain_shot({"pos": shot["pos"], "spin": _time * CHAIN_SPIN})
		if worn_down and state == "fight":
			draw_arc(enemy.position - camera, enemy.radius + 7.0 + 2.0 * sin(_time * 6.0), 0.0, TAU, 32, GOLD, 1.5)
			_text(enemy.position - camera + Vector2(-30, -enemy.radius - 14.0), "HOOK HER: R", GOLD, 10)

func _draw_spot(spot: Dictionary) -> void:
	if spot["state"] == "wait":
		return
	var at := Vector2(spot["pos"]) - camera
	var from := enemy.position - camera
	var stopped: bool = spot["state"] == "stop"
	var share := 1.0 - float(spot["time"]) / STOP_SECONDS if stopped else 0.0
	var colour := LIGHT.lerp(RED, 0.75) if stopped else LIGHT
	var across := (at - from).orthogonal().normalized() * SPOT_RADIUS
	if from.distance_to(at) > SPOT_RADIUS:
		draw_colored_polygon(PackedVector2Array([from, at + across, at - across]), Color(colour, 0.07))
	draw_circle(at, SPOT_RADIUS, Color(colour, 0.16 + 0.14 * share))
	draw_arc(at, SPOT_RADIUS, 0.0, TAU, 40, Color(colour, 0.9), 1.5)
	if stopped:
		draw_arc(at, SPOT_RADIUS * (1.0 - share), 0.0, TAU, 32, RED, 1.0)
		for k in 5:          # the shells come down on it
			var off := Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 4.0 + 0.6) * SPOT_RADIUS * 0.6
			var high := at + off - Vector2(0, 130.0 * (1.0 - share))
			draw_rect(Rect2(high - Vector2(1.5, 4), Vector2(3, 7)), CREAM)
			draw_rect(Rect2(high - Vector2(1.5, 4), Vector2(3, 2)), Color("6fe0f0"))

## The chain shot is drawn with the ships (_draw_ship).
func fires_barrels() -> bool:
	return false

func _draw() -> void:
	super._draw()
	if slow_left > 0.0 and not is_over():
		_text(player.position - camera + Vector2(-18, player.radius + 16.0), "SLOWED", RED, 9)

func _draw_controls() -> void:
	_panel(Rect2(8, 334, 316, 18), GOLD)
	_text(Vector2(14, 347), "Q fire left   E fire right   SHOT: CHAIN")
	_text(Vector2(238, 347), "R hook", GOLD if worn_down and hook_wait <= 0.0 else MUTED)
