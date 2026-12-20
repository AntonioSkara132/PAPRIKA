class_name IceVanillasBattle
extends ShipBattle

## The IceVanillas attack the Lasta on the flight from Phoenix to Kalafat
## (LastaFlightWorld). They are the three bounty hunters Donat
## beat on Ledomat's harbour ice (scripts/actors/ledomat_hackers.gd): the
## Bailiff, Two-Tone and the Sleeper, all in one ship ("icevanilla_ship" in
## GameData.SHIPS). Nobody pays them since Gregorio died; they want Donat.
##
## The ship stands off the Lasta's nose or tail and fires pale bolts, as the
## other standoff ships do. Each of its crew adds a power, and each shows a
## warning first:
## - The Bailiff's cuff on a chain: a gold line shows from the ship's nose
##   towards where the Lasta is for CUFF_WARN seconds, then the cuff flies
##   along it. Off the line, it misses. If it catches her, the Lasta is held
##   in place for CUFF_HOLD seconds: she can still turn and fire, but not move.
## - Two-Tone's split: red and white glitch squares flicker round the ship for
##   SPLIT_WARN seconds, then two copies come out of the glitch and the real
##   ship swaps places with one of them. A copy goes in one hit, fires one weak
##   bolt now and then, and is gone after COPY_SECONDS. Only the real ship
##   leaves an exhaust trail.
## - The Sleeper's bubble of slow time, BUBBLE_RADIUS round the ship: inside
##   it the Lasta turns, moves and reloads at BUBBLE_SLOW of her speed. A
##   dashed ring grows for BUBBLE_WARN seconds before it forms. After
##   BUBBLE_UP seconds he yawns and the bubble drops for YAWN_SECONDS; then the
##   ring grows again.
##
## Nothing here aims for the player: Space fires the side facing the nearest
## of the ship and its copies, as Space fires the side facing the nearest
## enemy in every ship battle. At 0 hull the real ship's engine dies, the
## copies vanish, and the battle is won.
##
## The battle closes onto the Lasta's control room: the Bailiff's last line
## after a win and Olgra's after a loss are played there (LastaFlightWorld).
##
## Radio events, besides ShipBattle's: "cuff_warn", "cuffed", "split",
## "copy_broken", "bubble", "yawn".

const CUFF_FIRST := 6.0
const CUFF_EVERY := 8.0
const CUFF_WARN := 0.9
const CUFF_SPEED := 170.0
const CUFF_RANGE := 220.0
## The cuff catches the Lasta when it passes this close to her edge.
const CUFF_CATCH := 4.0
const CUFF_HOLD := 3.0
const CUFF_DAMAGE := 3

const SPLIT_FIRST := 10.0
const SPLIT_EVERY := 14.0
const SPLIT_WARN := 0.8
const SPLIT_RADIUS := 60.0
const COPIES := 2
const COPY_SECONDS := 9.0
const COPY_BOLT_DAMAGE := 1
const COPY_BOLT_COOLDOWN := 4.5
## How far each copy keeps from the Lasta, so they do not stack on one spot.
const COPY_KEEP := [105.0, 165.0]

const BUBBLE_FIRST := 3.0
const BUBBLE_RADIUS := 100.0
const BUBBLE_SLOW := 0.45
const BUBBLE_WARN := 1.0
const BUBBLE_UP := 5.0
const YAWN_SECONDS := 2.5

const TRAIL_EVERY := 0.08
const TRAIL_SECONDS := 1.4
const GLITCH_SECONDS := 0.5

const CUFF_GOLD := Color("e8be4c")
const FROST := Color("d8ecff")
const POWDER := Color("a4c6e8")
const GLITCH_RED := Color("e0403a")
const GLITCH_WHITE := Color("f6f4f0")

## Radio lines for the story's flight; LastaFlightWorld passes them in.
const LINES := {
	"start": [["Donat", "Cuffs on the nose, a pillow on the back. That's them all right. Turn a side to them."]],
	"side_open": [["Opto", "They're off our {side}. Fire!"]],
	"cuff_warn": [["Donat", "Gold line! That's the Bailiff's cuff. Get off it!"]],
	"cuffed": [["Malko", "We're on his chain! We can still turn. Turn a side to him and fire!"]],
	"split": [["Opto", "Three of them! Only the real one leaves an exhaust trail."]],
	"copy_broken": [["Donat", "That one was a copy."]],
	"bubble": [["Olgra", "Everything is slow in that bubble. Fire from outside it, or wait for him to yawn."]],
	"yawn": [["Opto", "He's yawning! The bubble's down!"]],
	"hit": [["Malko", "They're hitting us!"]],
	"low": [["Olgra", "She can't take much more of this."]],
	"enemy_hit": [["Two-Tone", "Ow! Which half did you hit? Both halves felt that!"]],
	"enemy_low": [["The Sleeper", "I'm going back to bed. Wake me when we've won."]],
	"hook_caught": [["Donat", "They're on our hook! Hit them while they're held!"]],
	"hook_missed": [["Opto", "Missed! Wait for the reload."]],
	"hook_free": [["Donat", "They're off the hook."]],
}
const CREW := ["You", "Donat", "Opto", "Olgra", "Malko"]

## The cuff: "" (none), "warn" (the gold line shows), "out" (flying),
## "held" (fastened on the Lasta), or "back" (reeled in after a miss).
var cuff_state := ""
var cuff_wait := CUFF_FIRST
var cuff_left := 0.0
var cuff_aim := Vector2.RIGHT
var cuff_pos := Vector2.ZERO
## Where the Lasta is held while she is cuffed.
var _held_at := Vector2.ZERO

var split_wait := SPLIT_FIRST
var split_warning := 0.0
## Copies of the ship, each {ship, life, wait, keep}.
var copies: Array = []
## Glitch flashes where copies appear, swap or break: {pos, time}.
var glitches: Array = []
## The real ship's exhaust: {pos, time}.
var trail: Array = []
var _trail_wait := 0.0

## The bubble: "off" (waiting to form), "warn" (the ring grows), "up", or
## "yawn" (dropped while he yawns).
var bubble_state := "off"
var bubble_left := BUBBLE_FIRST

## What landed, for the balance runs.
var stats := {"cuffs_thrown": 0, "cuffs_caught": 0, "splits": 0, "copies_broken": 0, "copy_bolt_hits": 0,
	"bubble_seconds": 0.0, "bubble_entries": 0}
var _was_in_bubble := false

func _init() -> void:
	enemy_id = "icevanilla_ship"
	lines = LINES
	crew = CREW

func start(_ship_id: String = "icevanilla_ship") -> void:
	super.start("icevanilla_ship")
	cuff_state = ""
	cuff_wait = CUFF_FIRST
	split_wait = SPLIT_FIRST
	split_warning = 0.0
	copies.clear()
	glitches.clear()
	trail.clear()
	bubble_state = "off"
	bubble_left = BUBBLE_FIRST

# ---------- each frame ----------

func step(delta: float) -> void:
	if is_over() or state == "over":
		super.step(delta)
		_tick_glitches(delta)
		return
	var slowed := in_bubble(player.position)
	if slowed:
		stats["bubble_seconds"] = float(stats["bubble_seconds"]) + delta
		if not _was_in_bubble:
			stats["bubble_entries"] = int(stats["bubble_entries"]) + 1
	_was_in_bubble = slowed
	var kept := {"turn": player.turn_rate, "speed": player.max_speed, "accel": player.accel}
	var reload_before: Dictionary = player.reload.duplicate()
	if slowed:
		player.turn_rate *= BUBBLE_SLOW
		player.max_speed *= BUBBLE_SLOW
		player.accel *= BUBBLE_SLOW
		player.speed = minf(player.speed, player.max_speed)
	if cuff_state == "held":
		player.speed = 0.0
	super.step(delta)
	player.turn_rate = kept["turn"]
	player.max_speed = kept["speed"]
	player.accel = kept["accel"]
	if slowed:
		for side: String in reload_before:
			player.reload[side] = maxf(0.0, float(reload_before[side]) - delta * BUBBLE_SLOW)
	if cuff_state == "held":
		player.position = _held_at
		player.speed = 0.0
	if is_over():
		return
	_tick_cuff(delta)
	_tick_split(delta)
	_tick_copies(delta)
	_tick_bubble(delta)
	_tick_trail(delta)
	_tick_glitches(delta)

## True when `point` is inside the Sleeper's bubble while it is up.
func in_bubble(point: Vector2) -> bool:
	return bubble_state == "up" and not enemy_disabled and point.distance_to(enemy.position) <= BUBBLE_RADIUS

# ---------- the Bailiff's cuff ----------

func _tick_cuff(delta: float) -> void:
	match cuff_state:
		"":
			cuff_wait -= delta
			if cuff_wait <= 0.0 and player.position.distance_to(enemy.position) <= CUFF_RANGE:
				cuff_state = "warn"
				cuff_left = CUFF_WARN
				cuff_aim = (player.position - enemy.position).normalized()
				_radio("cuff_warn")
		"warn":
			cuff_left -= delta
			if cuff_left <= 0.0:
				cuff_state = "out"
				cuff_pos = _cuff_origin()
				cuff_left = CUFF_RANGE * 1.2 / CUFF_SPEED
				stats["cuffs_thrown"] = int(stats["cuffs_thrown"]) + 1
		"out":
			cuff_pos += cuff_aim * CUFF_SPEED * delta
			cuff_left -= delta
			if player.position.distance_to(cuff_pos) <= player.radius + CUFF_CATCH:
				cuff_state = "held"
				cuff_left = CUFF_HOLD
				_held_at = player.position
				player.speed = 0.0
				stats["cuffs_caught"] = int(stats["cuffs_caught"]) + 1
				_damage(player, CUFF_DAMAGE)
				_radio("cuffed")
			elif cuff_left <= 0.0:
				cuff_state = "back"
		"held":
			cuff_pos = player.position
			cuff_left -= delta
			if cuff_left <= 0.0:
				cuff_state = "back"
		"back":
			var home := _cuff_origin()
			cuff_pos = cuff_pos.move_toward(home, CUFF_SPEED * 1.5 * delta)
			if cuff_pos.distance_to(home) < 2.0:
				cuff_state = ""
				cuff_wait = CUFF_EVERY

## Where the cuff's chain leaves the ship: its nose.
func _cuff_origin() -> Vector2:
	return enemy.position + enemy.forward() * enemy.radius

# ---------- Two-Tone's split ----------

func _tick_split(delta: float) -> void:
	if split_warning > 0.0:
		split_warning -= delta
		if split_warning <= 0.0:
			split_warning = 0.0
			_split()
		return
	split_wait -= delta
	if split_wait <= 0.0 and copies.is_empty():
		split_warning = SPLIT_WARN

## Two copies come out of the glitch either side of the ship, and the real
## ship swaps places with one of them.
func _split() -> void:
	split_wait = SPLIT_EVERY
	stats["splits"] = int(stats["splits"]) + 1
	var made: Array[BattleShip] = []
	for i in COPIES:
		var at := enemy.position + enemy.side_direction("left" if i == 0 else "right") * SPLIT_RADIUS
		at = at.clamp(ARENA.position + Vector2.ONE * 30.0, ARENA.end - Vector2.ONE * 30.0)
		var copy := BattleShip.new(enemy_id, at, enemy.heading)
		copy.max_hull = 1
		copy.hull = 1
		copy.speed = enemy.speed
		copies.append({"ship": copy, "life": COPY_SECONDS, "wait": 1.5 + i, "keep": COPY_KEEP[i % COPY_KEEP.size()]})
		made.append(copy)
		glitches.append({"pos": at, "time": 0.0})
	glitches.append({"pos": enemy.position, "time": 0.0})
	var swap: BattleShip = made[rng.randi() % made.size()]
	var real_at := enemy.position
	enemy.position = swap.position
	swap.position = real_at
	# The trail behind the real ship starts again where it now is.
	trail.clear()
	_radio("split")

func _tick_copies(delta: float) -> void:
	for copy: Dictionary in copies.duplicate():
		var ship: BattleShip = copy["ship"]
		copy["life"] = float(copy["life"]) - delta
		if float(copy["life"]) <= 0.0:
			_remove_copy(copy)
			continue
		var to_player := player.position - ship.position
		var keep := float(copy["keep"])
		var nose := player.position + player.forward() * keep
		var tail := player.position - player.forward() * keep
		var spot := nose if ship.position.distance_to(nose) < ship.position.distance_to(tail) else tail
		var desired := to_player.angle()
		var throttle := 0.25
		if ship.position.distance_to(spot) > 50.0:
			desired = (spot - ship.position).angle()
			throttle = 1.0
		ship.steer_and_move(clampf(angle_difference(ship.heading, desired) * 2.5, -1.0, 1.0), throttle, current_at(ship.position), delta)
		_keep_in_arena(ship)
		copy["wait"] = float(copy["wait"]) - delta
		if float(copy["wait"]) <= 0.0 and to_player.length() <= BOLT_RANGE and absf(ship.forward().angle_to(to_player)) <= BOLT_AIM:
			copy["wait"] = COPY_BOLT_COOLDOWN
			bolts.append({"pos": ship.position + ship.forward() * ship.radius, "vel": to_player.normalized() * BOLT_SPEED,
				"life": BOLT_LIFE, "damage": COPY_BOLT_DAMAGE, "turn": 0.0, "kind": "bolt", "copy": true})

func _remove_copy(copy: Dictionary) -> void:
	glitches.append({"pos": copy["ship"].position, "time": 0.0})
	copies.erase(copy)

func _copy_of(ship: BattleShip) -> Dictionary:
	for copy: Dictionary in copies:
		if copy["ship"] == ship:
			return copy
	return {}

# ---------- the Sleeper's bubble ----------

func _tick_bubble(delta: float) -> void:
	bubble_left -= delta
	if bubble_left > 0.0:
		return
	match bubble_state:
		"off", "yawn":
			bubble_state = "warn"
			bubble_left = BUBBLE_WARN
		"warn":
			bubble_state = "up"
			bubble_left = BUBBLE_UP
			_radio("bubble")
		"up":
			bubble_state = "yawn"
			bubble_left = YAWN_SECONDS
			_radio("yawn")

# ---------- the exhaust trail and glitches ----------

func _tick_trail(delta: float) -> void:
	_trail_wait -= delta
	if _trail_wait <= 0.0 and not enemy_disabled:
		_trail_wait = TRAIL_EVERY
		trail.append({"pos": enemy.position - enemy.forward() * (enemy.radius + 4.0), "time": 0.0})
	for puff: Dictionary in trail.duplicate():
		puff["time"] = float(puff["time"]) + delta
		if float(puff["time"]) >= TRAIL_SECONDS:
			trail.erase(puff)

func _tick_glitches(delta: float) -> void:
	for flash: Dictionary in glitches.duplicate():
		flash["time"] = float(flash["time"]) + delta
		if float(flash["time"]) >= GLITCH_SECONDS:
			glitches.erase(flash)

# ---------- hits ----------

func _enemy_ships() -> Array[BattleShip]:
	var ships := super._enemy_ships()
	for copy: Dictionary in copies:
		ships.append(copy["ship"])
	return ships

## A copy counts as one of the enemy's ships for ramming and the arrows at
## the screen's edge; it uses the ship's own definition.
func _escort_of(ship: BattleShip) -> Dictionary:
	if not _copy_of(ship).is_empty():
		return {"definition": enemy_definition}
	return super._escort_of(ship)

func _damage(ship: BattleShip, amount: int) -> void:
	var copy := _copy_of(ship)
	if not copy.is_empty():
		if state == "fight":
			stats["copies_broken"] = int(stats["copies_broken"]) + 1
			_remove_copy(copy)
			_radio("copy_broken")
		return
	super._damage(ship, amount)

func _tick_bolts(delta: float) -> void:
	var from_copies := bolts.filter(func(bolt: Dictionary) -> bool: return bolt.get("copy", false))
	super._tick_bolts(delta)
	for bolt: Dictionary in from_copies:
		if not bolts.has(bolt) and float(bolt["life"]) > 0.0:
			stats["copy_bolt_hits"] = int(stats["copy_bolt_hits"]) + 1

## Space fires the side facing the nearest of the ship and its copies.
func side_toward_enemy() -> String:
	var nearest := enemy
	for copy: Dictionary in copies:
		if player.position.distance_to(copy["ship"].position) < player.position.distance_to(nearest.position):
			nearest = copy["ship"]
	var side := player.side_facing(nearest.position)
	if side != "":
		return side
	return "right" if player.forward().cross(nearest.position - player.position) > 0.0 else "left"

## No "they're off our side" hint while copies are out: it would tell the
## player which one is real.
func _side_hint(delta: float) -> void:
	if copies.is_empty():
		super._side_hint(delta)

## Lines queued in the fight stop with it.
func _end(result: String) -> void:
	_radio_queue.clear()
	radio_line = []
	radio_time = 0.0
	super._end(result)
	for copy: Dictionary in copies.duplicate():
		_remove_copy(copy)
	cuff_state = ""
	split_warning = 0.0
	bubble_state = "off"

## Queues a radio line for `event` when the radio is free.
func _radio(event: String) -> void:
	if _radio_queue.is_empty():
		_say(event, false)

# ---------- drawing ----------

## The bubble, the trail, the copies and the cuff are drawn with the enemy
## ship, under the Lasta and the HUD.
func _draw_ship(ship: BattleShip) -> void:
	if ship != enemy or ship == null:
		super._draw_ship(ship)
		return
	_draw_bubble()
	for puff: Dictionary in trail:
		var t := float(puff["time"]) / TRAIL_SECONDS
		draw_circle(Vector2(puff["pos"]) - camera, 1.5 + 2.5 * t, Color(FROST, 0.6 * (1.0 - t)))
	for copy: Dictionary in copies:
		super._draw_ship(copy["ship"])
	super._draw_ship(enemy)
	if split_warning > 0.0:
		_draw_glitch(enemy.position, 1.0 - split_warning / SPLIT_WARN, 22.0)
	for flash: Dictionary in glitches:
		_draw_glitch(Vector2(flash["pos"]), 1.0 - float(flash["time"]) / GLITCH_SECONDS, 18.0)
	_draw_cuff()

func _draw_bubble() -> void:
	if enemy_disabled:
		return
	var at := enemy.position - camera
	match bubble_state:
		"warn":
			var share := 1.0 - bubble_left / BUBBLE_WARN
			var radius := BUBBLE_RADIUS * share
			for k in 24:
				if k % 2 == 0:
					draw_arc(at, radius, TAU * k / 24.0, TAU * (k + 1) / 24.0, 4, Color(POWDER, 0.8), 1.5)
		"up":
			draw_circle(at, BUBBLE_RADIUS, Color(POWDER, 0.10))
			draw_arc(at, BUBBLE_RADIUS, 0.0, TAU, 48, Color(POWDER, 0.7), 1.5)
			var tick := fmod(_time * 0.5, 1.0)
			draw_arc(at, BUBBLE_RADIUS * tick, 0.0, TAU, 32, Color(FROST, 0.25 * (1.0 - tick)), 1.0)
		"yawn":
			_text(at + Vector2(-14, -enemy.radius - 8.0), "YAWN", FROST, 9)

## Red and white squares round `at`, `share` of the way through.
func _draw_glitch(at: Vector2, share: float, spread: float) -> void:
	var seed_at := int(_time * 20.0)
	for k in 10:
		var a := float((seed_at + k * 7) % 13) / 13.0 * TAU
		var r := spread * (0.3 + 0.7 * float((seed_at + k * 5) % 7) / 7.0)
		var colour := GLITCH_RED if k % 2 == 0 else GLITCH_WHITE
		draw_rect(Rect2(at - camera + Vector2.from_angle(a) * r - Vector2(2, 2), Vector2(4, 4)), Color(colour, 0.9 * (1.0 - share * 0.5)))

## The gold line before the cuff flies, the cuff on its chain, and the chain
## while the Lasta is held.
func _draw_cuff() -> void:
	var origin := _cuff_origin() - camera
	if cuff_state == "warn":
		var share := 1.0 - cuff_left / CUFF_WARN
		var reach := CUFF_RANGE * 1.2
		var steps := int(reach / 8.0)
		for k in steps:
			if k % 2 == 0:
				var from := origin + cuff_aim * k * 8.0
				draw_line(from, from + cuff_aim * 5.0, Color(CUFF_GOLD, 0.35 + 0.5 * share), 2.0)
		return
	if cuff_state == "":
		return
	var head := cuff_pos - camera
	var links := int(origin.distance_to(head) / 5.0)
	for k in links:
		draw_circle(origin.lerp(head, (k + 0.5) / maxf(1.0, links)), 1.2, CUFF_GOLD if k % 2 == 0 else Color("aa802c"))
	draw_arc(head, 4.0, 0.0, TAU, 12, CUFF_GOLD, 2.0)
	if cuff_state == "held":
		draw_arc(player.position - camera, player.radius + 6.0, -PI / 2.0, -PI / 2.0 + TAU * cuff_left / CUFF_HOLD, 32, CUFF_GOLD, 2.0)
