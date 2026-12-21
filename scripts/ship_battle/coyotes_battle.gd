class_name CoyotesBattle
extends ShipBattle

## The Dust Coyotes ride down the Lasta on her way home through the Republic
## (CoyoteRaidWorld; docs/story/after_the_flagship.md, beat 2). They are an
## outlaw gang, train robbers on one-man skiffs: they ride alongside her like
## riders beside a train and jump across. BuboBrad has put the word out that
## whoever brings him Donat gets a place on his ship.
##
## Sundown's skiff is the main enemy (`enemy`); Lasso's, Dolly's and Deadeye's
## and RIDERS plain riders' skiffs ride with it (`skiffs`). The battle is a
## robbery, not a duel:
## - First the approach (APPROACH_SECONDS): every skiff starts START_DISTANCE
##   out and rides in to a ring round the Lasta (CIRCLE_DISTANCE, turning
##   RING_SPIN), Sundown hails her, and nobody fires or runs yet. Then the
##   fight starts ("encircled").
## - Each plain rider circles the Lasta on the ring until its turn (RIDER_DELAYS, counted
##   from the end of the approach), then
##   runs in and keeps alongside her, against one of her sides. After
##   BOARD_SECONDS alongside (a gold ring fills round the skiff) the rider
##   jumps across and the empty skiff drifts off. A skiff is small: one
##   broadside sinks it, and its rider is out of the deck fight.
## - Sundown keeps off the Lasta's nose or tail like the other standoff ships;
##   every WANDS_EVERY seconds, when he faces her, faint lines show his fan for
##   WANDS_WARN, then his two bolt wands fan WANDS_BOLTS light bolts, one
##   after another; then his wands recharge (WANDS_RECHARGE) and he slows.
## - Lasso rides beside the Lasta. Every LASSO_EVERY seconds a loop shows round
##   her (LASSO_RADIUS) and tightens for LASSO_WARN seconds; if she is still
##   inside when it closes, she is caught and pulled towards his skiff for
##   LASSO_PULL_SECONDS (LASSO_PULL speed), and the rope hurts her.
## - Dolly rides ahead of the Lasta and drops dynamite where she is going (her
##   course LEAD seconds ahead): a red circle with a burning fuse, FUSE
##   seconds, then the blast hurts every ship in BLAST_RADIUS, a Coyote's skiff
##   too.
## - Deadeye hangs back far behind. Every ARROW_EVERY seconds his crosshair
##   follows the Lasta for AIM_TRACK seconds, then holds still (red) for
##   AIM_LOCK, and one heavy arrow flies at where it held. A late turn makes
##   it miss.
## A named skiff's hull falls no lower than 1: at 1 it limps (its power
## stops), but its Coyote still boards at the end.
##
## The battle always ends "boarded": when every plain rider is either sunk or
## aboard, or when the Lasta's hull falls to GIVE_UP_SHARE (then every rider
## still riding jumps across), the four named Coyotes come alongside and jump.
## `boarded_riders` is how many plain riders got aboard: the world puts that
## many on the deck with the four (CoyoteRaidWorld). The Lasta cannot sink here.
##
## Radio events, besides ShipBattle's: "rider_run", "rider_aboard",
## "rider_sunk", "wands_warn", "wands_dry", "lasso_warn", "lassoed",
## "dynamite", "aim", "named_limps", "all_board".

const RIDERS := 6
## Seconds before each plain rider starts its run.
const RIDER_DELAYS := [4.0, 6.0, 15.0, 17.0, 27.0, 29.0]
const CIRCLE_DISTANCE := 250.0
const APPROACH_SECONDS := 8.0
const START_DISTANCE := 640.0
## How fast the ring of skiffs turns round the Lasta, in radians a second.
const RING_SPIN := 0.22
const BOARD_SECONDS := 2.6
## How close to its spot alongside a rider must keep to count the time.
const ALONGSIDE_REACH := 26.0
const GIVE_UP_SHARE := 0.3

const WANDS_EVERY := 6.0
const WANDS_WARN := 0.6
const WANDS_BOLTS := 6
const WANDS_GAP := 0.09
const WANDS_SPREAD := 0.7
const WANDS_RANGE := 260.0
const WANDS_DAMAGE := 2
const WANDS_RECHARGE := 2.5

const LASSO_FIRST := 7.0
const LASSO_EVERY := 9.0
const LASSO_RANGE := 220.0
const LASSO_RADIUS := 34.0
const LASSO_WARN := 1.2
const LASSO_PULL := 55.0
const LASSO_PULL_SECONDS := 1.8
const LASSO_DAMAGE := 4
const LASSO_KEEP := 110.0

const DYNAMITE_FIRST := 5.0
const DYNAMITE_EVERY := 7.0
const LEAD := 1.6
const FUSE := 2.0
const BLAST_RADIUS := 30.0
const DYNAMITE_DAMAGE := 7
const DOLLY_AHEAD := 170.0

const ARROW_FIRST := 9.0
const ARROW_EVERY := 8.0
const AIM_TRACK := 1.6
const AIM_LOCK := 0.5
const ARROW_SPEED := 420.0
const ARROW_RANGE := 640.0
const ARROW_DAMAGE := 9
const DEADEYE_BACK := 290.0

const ROPE := Color("d6ba78")
const FUSE_SPARK := Color("ffe278")

const LINES := {
	"start": [["Veki", "Something on the scope. Lots of somethings. Little skiffs, coming in from every side at once."],
		["Donat", "Dusters and bandanas. The Dust Coyotes. They'll ring us first, they always do. Then they jump aboard."],
		["Sundown", "(On the radio.) Afternoon, little white ship! Nice and easy now. Nobody's in a hurry."]],
	"encircled": [["Sundown", "That's a nice ring. Coyotes... ride!"],
		["Donat", "Here they come! Sink the small ones before they get alongside."]],
	"side_open": [["Opto", "One's off our {side}! Fire!"]],
	"rider_run": [["Opto", "One's making a run at us! Turn a side to him!"]],
	"rider_aboard": [["Veki", "One's jumped across! He's on my deck!"]],
	"rider_sunk": [["Donat", "One less on the deck."]],
	"wands_warn": [["Opto", "Sundown's wands! Out of the fan!"]],
	"wands_dry": [["Donat", "His wands are dry. Hit him now."]],
	"lasso_warn": [["Donat", "A loop round us! Get out of it before it closes!"]],
	"lassoed": [["Veki", "We're roped! He's dragging us to him!"]],
	"dynamite": [["Opto", "Dynamite on our course! Turn off it!"]],
	"aim": [["Veki", "Deadeye's got us in his sights. Turn late!"]],
	"named_limps": [["Donat", "That one's limping. He'll still come over at the end, they always do."]],
	"all_board": [["Sundown", "Enough riding. Coyotes, alongside! Everybody over!"]],
	"hit": [["Veki", "They're hitting us!"]],
	"low": [["Veki", "She can't take much more."]],
	"enemy_hit": [["Sundown", "Ha! You can steer. Good. I hate a dull robbery."]],
	"enemy_low": [["Sundown", "Keep it up and I'll have to like you."]],
	"hook_caught": [["Donat", "We've got one on the hook! Hit him while he's held!"]],
	"hook_missed": [["Opto", "Missed! Wait for the reload."]],
	"hook_free": [["Donat", "He's off the hook."]],
}
const CREW := ["You", "Donat", "Opto", "Veki"]

## The skiffs riding with Sundown's: {ship, kind ("lasso", "dolly", "deadeye"
## or "rider"), delay, run, alongside, side, aboard, sunk, limping, spin,
## wreck_time}.
var skiffs: Array = []
var boarded_riders := 0
## Seconds left of the approach; nothing fires and nobody runs until it is over.
var approach_left := APPROACH_SECONDS
## How far the ring has turned.
var ring_angle := 0.0
var sunk_riders := 0
var _ending := false
var _ending_left := 0.0

var wands_wait := WANDS_EVERY
var wands_warning := 0.0
var wands_aim := 0.0
var wands_left := 0
var wands_gap := 0.0
var wands_recharge := 0.0

## "" (waiting), "warn" (the loop tightens), "pull" (the Lasta is roped).
var lasso_state := ""
var lasso_wait := LASSO_FIRST
var lasso_left := 0.0
var lasso_at := Vector2.ZERO

var dynamite_wait := DYNAMITE_FIRST
## Sticks of dynamite floating where they were dropped: {pos, fuse}.
var dynamite: Array = []

## "" (waiting), "track", "lock"; then an arrow flies ({pos, dir, left}).
var aim_state := ""
var aim_wait := ARROW_FIRST
var aim_left := 0.0
var aim_at := Vector2.ZERO
var arrows: Array = []

## What landed, for the balance runs.
var stats := {"riders_aboard": 0, "riders_sunk": 0, "wand_fans": 0, "lassoed": 0, "dynamite_hits": 0, "arrow_hits": 0}

func _init() -> void:
	enemy_id = "coyote_skiff_sundown"
	lines = LINES
	crew = CREW

func start(_ship_id: String = "coyote_skiff_sundown") -> void:
	super.start("coyote_skiff_sundown")
	skiffs.clear()
	boarded_riders = 0
	sunk_riders = 0
	_ending = false
	dynamite.clear()
	arrows.clear()
	lasso_state = ""
	aim_state = ""
	wands_warning = 0.0
	wands_left = 0
	approach_left = APPROACH_SECONDS
	ring_angle = 0.0
	# Ten places on the ring: Sundown at 0, the named three and the riders between.
	var slots := 4 + RIDERS
	enemy.position = _start_point(0.0)
	enemy.heading = (player.position - enemy.position).angle()
	var named := ["lasso", "dolly", "deadeye"]
	for i in named.size():
		_add_skiff(String(named[i]), TAU * float(1 + i * 3) / slots, 0.0)
	var k := 0
	for i in slots:
		if i == 0 or i in [1, 4, 7]:
			continue
		_add_skiff("rider", TAU * float(i) / slots, float(RIDER_DELAYS[k]))
		k += 1

## Where a skiff on the ring at `angle` starts the approach, far out.
func _start_point(angle: float) -> Vector2:
	return (player.position + Vector2.from_angle(angle) * START_DISTANCE).clamp(ARENA.position + Vector2.ONE * 30.0, ARENA.end - Vector2.ONE * 30.0)

## Its place on the turning ring round the Lasta.
func _ring_spot(angle: float) -> Vector2:
	return player.position + Vector2.from_angle(angle + ring_angle) * CIRCLE_DISTANCE

func approaching() -> bool:
	return approach_left > 0.0

func _add_skiff(kind: String, angle: float, delay: float) -> void:
	var at := _start_point(angle)
	var ship := BattleShip.new("coyote_skiff_" + kind, at, (player.position - at).angle())
	ship.speed = ship.max_speed * 0.8
	skiffs.append({"ship": ship, "kind": kind, "delay": delay, "run": false, "alongside": 0.0, "ring": angle,
		"side": "left" if skiffs.size() % 2 == 0 else "right", "aboard": false, "sunk": false,
		"limping": false, "spin": 0.0, "wreck_time": 0.0, "slot": float(skiffs.size() % 3 - 1)})

# ---------- each frame ----------

func step(delta: float) -> void:
	if is_over() or state == "over":
		super.step(delta)
		_tick_drifting(delta)
		return
	var kept_max := enemy.max_speed
	if wands_recharge > 0.0:
		enemy.max_speed *= 0.5
		enemy.speed = minf(enemy.speed, enemy.max_speed)
	ring_angle += RING_SPIN * delta
	super.step(delta)
	enemy.max_speed = kept_max
	if is_over():
		return
	if approach_left > 0.0:
		approach_left -= delta
		for skiff: Dictionary in skiffs.duplicate():
			_skiff_turn(skiff, delta)
		_tick_drifting(delta)
		if approach_left <= 0.0:
			_radio_queue.clear()
			_say("encircled")
		return
	if lasso_state == "pull":
		var skiff := _named("lasso")
		if not skiff.is_empty():
			player.position += (Vector2(skiff["ship"].position) - player.position).normalized() * LASSO_PULL * delta
			_keep_in_arena(player)
	for skiff: Dictionary in skiffs.duplicate():
		_skiff_turn(skiff, delta)
	_tick_drifting(delta)
	_tick_wands(delta)
	_tick_lasso(delta)
	_tick_dynamite(delta)
	_tick_aim(delta)
	_tick_arrows(delta)
	_check_end(delta)

## Riders still riding (not aboard, not sunk).
func riding() -> Array:
	return skiffs.filter(func(skiff: Dictionary) -> bool: return skiff["kind"] == "rider" and not skiff["aboard"] and not skiff["sunk"])

func _named(kind: String) -> Dictionary:
	for skiff: Dictionary in skiffs:
		if skiff["kind"] == kind:
			return skiff
	return {}

func _named_working(kind: String) -> bool:
	var skiff := _named(kind)
	return not skiff.is_empty() and not skiff["limping"]

func _skiff_turn(skiff: Dictionary, delta: float) -> void:
	if skiff["aboard"] or skiff["sunk"]:
		return
	var ship: BattleShip = skiff["ship"]
	if held == ship and hold_left > 0.0:
		ship.speed = 0.0
		return
	var to_player := player.position - ship.position
	var desired := to_player.angle()
	var throttle := 1.0
	if approach_left > 0.0 or (skiff["kind"] == "rider" and not skiff["run"] and float(skiff["delay"]) > 0.0):
		if approach_left <= 0.0:
			skiff["delay"] = float(skiff["delay"]) - delta
		_ride_ring(ship, float(skiff["ring"]), skiff["limping"], delta)
		return
	match String(skiff["kind"]):
		"rider":
			skiff["delay"] = float(skiff["delay"]) - delta
			if not skiff["run"] and float(skiff["delay"]) <= 0.0:
				skiff["run"] = true
				_radio("rider_run")
			if skiff["run"]:
				var spot := _alongside_spot(skiff)
				if ship.position.distance_to(spot) <= ALONGSIDE_REACH:
					desired = player.heading
					throttle = clampf(player.speed / ship.max_speed + 0.2, 0.2, 1.0)
					skiff["alongside"] = float(skiff["alongside"]) + delta
					if float(skiff["alongside"]) >= BOARD_SECONDS:
						_rider_aboard(skiff)
						return
				else:
					desired = (spot - ship.position).angle()
					skiff["alongside"] = maxf(0.0, float(skiff["alongside"]) - delta * 0.5)
		"lasso":
			var spot := player.position + player.side_direction("left") * LASSO_KEEP
			desired = (spot - ship.position).angle() if ship.position.distance_to(spot) > 30.0 else player.heading
			throttle = 1.0 if ship.position.distance_to(spot) > 30.0 else clampf(player.speed / ship.max_speed + 0.1, 0.2, 1.0)
		"dolly":
			var spot := player.position + player.forward() * DOLLY_AHEAD
			desired = (spot - ship.position).angle() if ship.position.distance_to(spot) > 30.0 else player.heading
			throttle = 1.0 if ship.position.distance_to(spot) > 30.0 else clampf(player.speed / ship.max_speed + 0.1, 0.2, 1.0)
		"deadeye":
			var spot := player.position - player.forward() * DEADEYE_BACK
			if ship.position.distance_to(spot) > 40.0:
				desired = (spot - ship.position).angle()
			else:
				desired = to_player.angle()
				throttle = -0.5
	if skiff["limping"]:
		throttle = minf(throttle, 0.3)
	ship.steer_and_move(clampf(angle_difference(ship.heading, desired) * 2.5, -1.0, 1.0), throttle, current_at(ship.position), delta)
	_keep_in_arena(ship)

## Rides to its place on the turning ring and keeps it.
func _ride_ring(ship: BattleShip, angle: float, limping: bool, delta: float) -> void:
	var spot := _ring_spot(angle)
	var desired := (spot - ship.position).angle()
	var throttle := 1.0
	if ship.position.distance_to(spot) < 50.0:
		# On its place: ride round with the ring.
		var round := (spot - player.position).orthogonal().normalized()
		desired = (spot + round * 40.0 - ship.position).angle()
		throttle = 0.6
	if limping:
		throttle = minf(throttle, 0.3)
	ship.steer_and_move(clampf(angle_difference(ship.heading, desired) * 2.5, -1.0, 1.0), throttle, current_at(ship.position), delta)
	_keep_in_arena(ship)

## Sundown rides in to the ring with the rest, then fights as a standoff ship.
func _enemy_turn(delta: float) -> void:
	if approach_left <= 0.0:
		super._enemy_turn(delta)
		return
	_ride_ring(enemy, 0.0, false, delta)

## Where a running rider keeps: against the Lasta's side, a little forward or back.
func _alongside_spot(skiff: Dictionary) -> Vector2:
	var ship: BattleShip = skiff["ship"]
	return player.position + player.side_direction(String(skiff["side"])) * (player.radius + ship.radius + 6.0) + player.forward() * float(skiff["slot"]) * 14.0

func _rider_aboard(skiff: Dictionary) -> void:
	skiff["aboard"] = true
	skiff["spin"] = rng.randf_range(0.6, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	boarded_riders += 1
	stats["riders_aboard"] = boarded_riders
	phase_flashes.append({"pos": player.position, "time": 0.0})
	if held == skiff["ship"]:
		_release_hold()
	_radio("rider_aboard")

## Empty, sunk and limping skiffs drift off; empty and sunk ones go after a while.
func _tick_drifting(delta: float) -> void:
	for skiff: Dictionary in skiffs.duplicate():
		if not (skiff["aboard"] or skiff["sunk"]):
			continue
		var ship: BattleShip = skiff["ship"]
		var decay := maxf(0.0, 1.0 - DRIFT_DECAY * delta)
		ship.speed *= decay
		skiff["spin"] = float(skiff["spin"]) * decay
		ship.heading += float(skiff["spin"]) * delta
		ship.position += (ship.forward() * ship.speed + current_at(ship.position)) * delta
		skiff["wreck_time"] = float(skiff["wreck_time"]) + delta
		if float(skiff["wreck_time"]) >= WRECK_SECONDS:
			skiffs.erase(skiff)

## When nobody is left riding, or the Lasta can't take more, the four come over.
func _check_end(delta: float) -> void:
	if _ending:
		_ending_left -= delta
		if _ending_left <= 0.0:
			_end("boarded")
		return
	var low := player.hull <= int(player.max_hull * GIVE_UP_SHARE)
	if riding().is_empty() or low:
		for skiff: Dictionary in riding():
			_rider_aboard(skiff)
		_ending = true
		_ending_left = 1.5
		_radio_queue.clear()
		_say("all_board")

# ---------- hits ----------

func _skiff_of(ship: BattleShip) -> Dictionary:
	for skiff: Dictionary in skiffs:
		if skiff["ship"] == ship:
			return skiff
	return {}

## The skiffs TNT can hit: Sundown's and every skiff still riding.
func _enemy_ships() -> Array[BattleShip]:
	var ships: Array[BattleShip] = [enemy]
	for skiff: Dictionary in skiffs:
		if not skiff["aboard"] and not skiff["sunk"]:
			ships.append(skiff["ship"])
	return ships

func _hook_targets() -> Array[BattleShip]:
	return _enemy_ships()

func _escort_of(ship: BattleShip) -> Dictionary:
	var skiff := _skiff_of(ship)
	if not skiff.is_empty():
		return {"definition": GameData.ship(ship.id)}
	return super._escort_of(ship)

func _damage(ship: BattleShip, amount: int) -> void:
	if not (state == "fight" or state == "flee"):
		return
	if ship == player:
		# She can't sink here: at GIVE_UP_SHARE the Coyotes board instead.
		player.take_hit(amount, 1)
		if player.hull <= player.max_hull * 0.7:
			_say("hit")
		if player.hull <= player.max_hull * 0.4:
			_say("low")
		return
	if ship == enemy:
		enemy.take_hit(amount, 1)
		if enemy.hull <= enemy.max_hull * 0.75:
			_say("enemy_hit")
		if enemy.hull <= 1:
			_say("enemy_low")
			wands_warning = 0.0
			wands_left = 0
		return
	var skiff := _skiff_of(ship)
	if skiff.is_empty() or skiff["aboard"] or skiff["sunk"]:
		return
	if skiff["kind"] == "rider":
		ship.take_hit(amount)
		if ship.sunk():
			skiff["sunk"] = true
			skiff["spin"] = rng.randf_range(0.8, 1.4) * (1.0 if rng.randf() < 0.5 else -1.0)
			sunk_riders += 1
			stats["riders_sunk"] = sunk_riders
			bursts.append({"pos": ship.position, "time": 0.0, "size": 16.0})
			if held == ship:
				_release_hold()
			_radio("rider_sunk")
		return
	ship.take_hit(amount, 1)
	if ship.hull <= 1 and not skiff["limping"]:
		skiff["limping"] = true
		if skiff["kind"] == "lasso" and lasso_state != "":
			lasso_state = ""
		if skiff["kind"] == "deadeye":
			aim_state = ""
		_radio("named_limps")

# ---------- Sundown's wands ----------

func _tick_wands(delta: float) -> void:
	wands_recharge = maxf(0.0, wands_recharge - delta)
	if enemy.hull <= 1:
		return
	if wands_left > 0:
		wands_gap -= delta
		if wands_gap <= 0.0:
			wands_gap = WANDS_GAP
			var i := WANDS_BOLTS - wands_left
			var angle := wands_aim + WANDS_SPREAD * (float(i) / (WANDS_BOLTS - 1) - 0.5)
			bolts.append({"pos": enemy.position + Vector2.from_angle(angle) * enemy.radius, "vel": Vector2.from_angle(angle) * BOLT_SPEED * 1.2,
				"life": WANDS_RANGE / (BOLT_SPEED * 1.2), "damage": WANDS_DAMAGE, "turn": 0.0, "kind": "bolt"})
			wands_left -= 1
			if wands_left == 0:
				wands_recharge = WANDS_RECHARGE
				_radio("wands_dry")
		return
	if wands_warning > 0.0:
		wands_warning -= delta
		if wands_warning <= 0.0:
			wands_left = WANDS_BOLTS
			wands_gap = 0.0
			stats["wand_fans"] = int(stats["wand_fans"]) + 1
		return
	wands_wait -= delta
	var to_player := player.position - enemy.position
	if wands_wait <= 0.0 and wands_recharge <= 0.0 and to_player.length() <= WANDS_RANGE:
		wands_wait = WANDS_EVERY
		wands_warning = WANDS_WARN
		wands_aim = to_player.angle()
		_radio("wands_warn")

# ---------- Lasso's loop ----------

func _tick_lasso(delta: float) -> void:
	match lasso_state:
		"":
			if not _named_working("lasso"):
				return
			lasso_wait -= delta
			var ship: BattleShip = _named("lasso")["ship"]
			if lasso_wait <= 0.0 and ship.position.distance_to(player.position) <= LASSO_RANGE:
				lasso_state = "warn"
				lasso_left = LASSO_WARN
				lasso_at = player.position
				_radio("lasso_warn")
		"warn":
			lasso_left -= delta
			if lasso_left <= 0.0:
				if player.position.distance_to(lasso_at) <= _lasso_radius():
					lasso_state = "pull"
					lasso_left = LASSO_PULL_SECONDS
					stats["lassoed"] = int(stats["lassoed"]) + 1
					_damage(player, LASSO_DAMAGE)
					_radio("lassoed")
				else:
					lasso_state = ""
					lasso_wait = LASSO_EVERY
		"pull":
			lasso_left -= delta
			if lasso_left <= 0.0 or not _named_working("lasso"):
				lasso_state = ""
				lasso_wait = LASSO_EVERY

## The loop's radius now: it tightens from LASSO_RADIUS * 1.6 to LASSO_RADIUS.
func _lasso_radius() -> float:
	if lasso_state != "warn":
		return LASSO_RADIUS
	return LASSO_RADIUS * (1.0 + 0.6 * lasso_left / LASSO_WARN)

# ---------- Dolly's dynamite ----------

func _tick_dynamite(delta: float) -> void:
	if _named_working("dolly"):
		dynamite_wait -= delta
		if dynamite_wait <= 0.0:
			dynamite_wait = DYNAMITE_EVERY
			var at := player.position + player.forward() * player.speed * LEAD
			dynamite.append({"pos": at.clamp(ARENA.position, ARENA.end), "fuse": FUSE})
			_radio("dynamite")
	for stick: Dictionary in dynamite.duplicate():
		stick["fuse"] = float(stick["fuse"]) - delta
		if float(stick["fuse"]) > 0.0:
			continue
		dynamite.erase(stick)
		var at: Vector2 = stick["pos"]
		bursts.append({"pos": at, "time": 0.0, "size": BLAST_RADIUS})
		if player.position.distance_to(at) <= BLAST_RADIUS + player.radius:
			stats["dynamite_hits"] = int(stats["dynamite_hits"]) + 1
			_damage(player, DYNAMITE_DAMAGE)
		# The blast doesn't care whose skiff it is.
		for ship in _enemy_ships():
			if ship.position.distance_to(at) <= BLAST_RADIUS + ship.radius:
				_damage(ship, DYNAMITE_DAMAGE)

# ---------- Deadeye's arrow ----------

func _tick_aim(delta: float) -> void:
	if not _named_working("deadeye"):
		return
	match aim_state:
		"":
			aim_wait -= delta
			if aim_wait <= 0.0:
				aim_state = "track"
				aim_left = AIM_TRACK
				aim_at = player.position
				_radio("aim")
		"track":
			aim_at = player.position
			aim_left -= delta
			if aim_left <= 0.0:
				aim_state = "lock"
				aim_left = AIM_LOCK
		"lock":
			aim_left -= delta
			if aim_left <= 0.0:
				var from: Vector2 = _named("deadeye")["ship"].position
				arrows.append({"pos": from, "dir": (aim_at - from).normalized(), "left": ARROW_RANGE})
				aim_state = ""
				aim_wait = ARROW_EVERY

func _tick_arrows(delta: float) -> void:
	for arrow: Dictionary in arrows.duplicate():
		var step := ARROW_SPEED * delta
		arrow["pos"] = Vector2(arrow["pos"]) + Vector2(arrow["dir"]) * step
		arrow["left"] = float(arrow["left"]) - step
		if player.position.distance_to(arrow["pos"]) <= player.radius + 4.0:
			stats["arrow_hits"] = int(stats["arrow_hits"]) + 1
			_damage(player, ARROW_DAMAGE)
			bursts.append({"pos": arrow["pos"], "time": 0.0, "size": 10.0})
			arrows.erase(arrow)
		elif float(arrow["left"]) <= 0.0:
			arrows.erase(arrow)

# ---------- the end ----------

func _end(result: String) -> void:
	_radio_queue.clear()
	radio_line = []
	radio_time = 0.0
	super._end(result)
	lasso_state = ""
	aim_state = ""
	wands_warning = 0.0
	wands_left = 0
	dynamite.clear()
	arrows.clear()

func _radio(event: String) -> void:
	if _radio_queue.is_empty():
		_say(event, false)

## Space fires the side facing the nearest skiff.
func side_toward_enemy() -> String:
	var nearest := enemy
	for ship in _enemy_ships():
		if player.position.distance_to(ship.position) < player.position.distance_to(nearest.position):
			nearest = ship
	var side := player.side_facing(nearest.position)
	if side != "":
		return side
	return "right" if player.forward().cross(nearest.position - player.position) > 0.0 else "left"

# ---------- drawing ----------

## The skiffs, their powers' warnings and shots are drawn with Sundown's skiff,
## under the Lasta and the HUD.
func _draw_ship(ship: BattleShip) -> void:
	if ship != enemy or ship == null:
		super._draw_ship(ship)
		return
	for stick: Dictionary in dynamite:
		_draw_dynamite(stick)
	for skiff: Dictionary in skiffs:
		super._draw_ship(skiff["ship"])
		if skiff["kind"] == "rider" and float(skiff["alongside"]) > 0.0 and not skiff["aboard"] and not skiff["sunk"]:
			var at: Vector2 = Vector2(skiff["ship"].position) - camera
			draw_arc(at, 13.0, -PI / 2.0, -PI / 2.0 + TAU * float(skiff["alongside"]) / BOARD_SECONDS, 24, GOLD, 2.0)
		if skiff["limping"] and fmod(_time * 3.0, 1.0) < 0.5:
			draw_circle(Vector2(skiff["ship"].position) - camera + Vector2(0, -12), 2.0, Color(0.6, 0.58, 0.62, 0.8))
	super._draw_ship(enemy)
	if wands_warning > 0.0:
		var from := enemy.position - camera
		var share := 1.0 - wands_warning / WANDS_WARN
		for i in WANDS_BOLTS:
			var a := wands_aim + WANDS_SPREAD * (float(i) / (WANDS_BOLTS - 1) - 0.5)
			draw_line(from, from + Vector2.from_angle(a) * WANDS_RANGE * 0.6, Color(CREAM, 0.2 + 0.4 * share), 1.0)
	if wands_recharge > 0.0:
		_text(enemy.position - camera + Vector2(-20, -enemy.radius - 6.0), "RECHARGE", MUTED, 8)
	_draw_lasso()
	_draw_aim()
	for arrow: Dictionary in arrows:
		var at := Vector2(arrow["pos"]) - camera
		var dir := Vector2(arrow["dir"])
		draw_line(at - dir * 10.0, at, Color("8a5a38"), 2.0)
		draw_line(at - dir * 2.0, at + dir * 2.0, Color("d8dce8"), 2.0)
		draw_line(at - dir * 10.0, at - dir * 7.0 + dir.orthogonal() * 3.0, CREAM, 1.0)
		draw_line(at - dir * 10.0, at - dir * 7.0 - dir.orthogonal() * 3.0, CREAM, 1.0)

func _draw_lasso() -> void:
	var skiff := _named("lasso")
	if skiff.is_empty() or lasso_state == "":
		return
	var from: Vector2 = Vector2(skiff["ship"].position) - camera
	if lasso_state == "warn":
		var at := lasso_at - camera
		draw_arc(at, _lasso_radius(), 0.0, TAU, 32, Color(ROPE, 0.85), 2.0)
		draw_line(from, at + (from - at).normalized() * _lasso_radius(), Color(ROPE, 0.6), 1.0)
	else:
		var at := player.position - camera
		draw_arc(at, player.radius + 3.0, 0.0, TAU, 24, ROPE, 2.0)
		draw_line(from, at, ROPE, 1.5)

func _draw_aim() -> void:
	if aim_state == "":
		return
	var at := aim_at - camera
	var colour := RED if aim_state == "lock" else Color(CREAM, 0.7)
	draw_arc(at, 12.0, 0.0, TAU, 20, colour, 1.5)
	draw_line(at + Vector2(-16, 0), at + Vector2(-6, 0), colour, 1.5)
	draw_line(at + Vector2(6, 0), at + Vector2(16, 0), colour, 1.5)
	draw_line(at + Vector2(0, -16), at + Vector2(0, -6), colour, 1.5)
	draw_line(at + Vector2(0, 6), at + Vector2(0, 16), colour, 1.5)
	if aim_state == "lock":
		var skiff := _named("deadeye")
		if not skiff.is_empty():
			draw_line(Vector2(skiff["ship"].position) - camera, at, Color(RED, 0.35), 1.0)

func _draw_dynamite(stick: Dictionary) -> void:
	var at := Vector2(stick["pos"]) - camera
	var share := 1.0 - float(stick["fuse"]) / FUSE
	draw_circle(at, BLAST_RADIUS, Color(RED, 0.08 + 0.12 * share))
	draw_arc(at, BLAST_RADIUS, 0.0, TAU, 32, Color(RED, 0.5 + 0.4 * share), 1.5)
	draw_arc(at, BLAST_RADIUS * 0.55, -PI / 2.0, -PI / 2.0 + TAU * share, 24, Color(FUSE_SPARK, 0.8), 1.5)
	draw_rect(Rect2(at + Vector2(-2, -4), Vector2(4, 8)), RED)
	draw_line(at + Vector2(0, -4), at + Vector2(2, -7), Color("a68852"), 1.0)
	if fmod(_time * 12.0, 1.0) < 0.6:
		draw_circle(at + Vector2(2, -8), 1.5, FUSE_SPARK)

func _draw() -> void:
	super._draw()
	if state == "fight":
		var left := riding().size()
		_panel(Rect2(472, 42, 160, 18), ROPE)
		_text(Vector2(478, 55), "RIDERS %d  ·  ABOARD %d" % [left, boarded_riders], ROPE, 10)
