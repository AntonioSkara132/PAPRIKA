class_name OlgraFighter
extends RaidSoldier

## A level-16 KUD fighter. Listening reveals spoken clues, not thoughts or targets.
## She is not an Admin: she has no Jump, and never leaps, not even to get out
## of a blow (can_leap stays false).
## In a fight she also hears blows being readied (OlgraHearing): an enemy's red
## warning (arc, ring or line) that covers the MC in her room, or a vanilla
## enemy winding up a strike at them, makes her call out to warn them. She does
## it at most once every WARN_EVERY seconds, so it is a help and not a shield:
## the MC still has to move.
##
## With the player in her body she never picks a target by herself: she only
## calls "Move!" when a warned blow covers her. The player has her
## powers (Player._glitch_key passes the keys to these methods):
## - Double Repeat, Z (glitch_repeat): her Glitching. Pressed within
##   REPEAT_WINDOW seconds of a sword strike, it leaves two see-through copies
##   of her where she struck (OlgraPowers.StrikeEcho); the first makes the
##   same strike again REPEAT_FIRST seconds after it, the second REPEAT_GAP
##   seconds after the first, so one swing hits three times. She is free to
##   move meanwhile. It costs REPEAT_COST of her glitch meter, which refills
##   at METER_REFILL a second (the HUD shows it).
## - Counter, X (glitch_combo): pressed while a blow she can read is being
##   readied at her (OlgraPowers.read_blows), she steps inside it: that blow
##   does not land, its fighter staggers for COUNTER_STAGGER seconds and takes
##   COUNTER_DAMAGE. Every read blow is countered, and no other fighter is
##   hit. Pressed with no blow to read (too early or too late) it is wasted
##   and she waits COUNTER_MISS_WAIT seconds; after a counter, COUNTER_WAIT.
## - Chat Overflow, C (glitch_evade): she floods the chat of everyone within
##   CHAT_RADIUS. Whoever is readying a blow loses it and has to start again
##   (OlgraPowers.break_blow); the others go on. Nobody is stunned. Then she
##   waits CHAT_WAIT seconds; with nobody near it is not spent.
## - Ear to the wall, G held (glitch_phase): she stands still and listens; by
##   each door of her room a mark shows how many stand behind it
##   (OlgraPowers.EarMarks). Letting go of G ends it.
## With nobody in her body her own AI uses Counter, Chat Overflow and Double
## Repeat (_step_ai), in the story and in the hacker arena alike; Ear to the
## wall stays the player's.

const LEVEL := 16
const FULL_HEALTH := 410
const ARMOR := 5
const DAMAGE := 32
## A little slower than the MC, Donat and Opto (90 and more).
const WALK_SPEED := 83.0
const ART := "res://assets/art/rock77/olgra.png"
## Seconds between her warnings, and between her listening checks.
const WARN_EVERY := 6.0
const HEAR_EVERY := 0.1
## Her powers with the player in her body (see above).
const REPEAT_WINDOW := 0.6
const REPEAT_FIRST := 0.5
const REPEAT_GAP := 0.25
const REPEAT_COST := 35.0
const METER_MAX := 50.0
const METER_REFILL := 7.0
const COUNTER_DAMAGE := 32
const COUNTER_STAGGER := 0.6
const COUNTER_WAIT := 4.0
const COUNTER_MISS_WAIT := 3.0
const CHAT_RADIUS := 80.0
const CHAT_WAIT := 12.0

## What she heard, for tests.
var warnings_made := 0
var _warn_wait := 0.0
var _hear_wait := 0.0
var glitch_meter := METER_MAX
## Her last sword strike with the player in her body (or her AI's): where and
## which way; _strike_age is the game time since it, in seconds.
var _last_strike := {}
var _strike_age := INF
## False in the hacker arena, where she has no party leader to shout warnings to.
var warns_leader := true
## Seconds left before the AI reacts to a blow it has seen coming, or -1.
var _ai_react := -1.0
var counter_wait := 0.0
var chat_wait := 0.0
var _ear: OlgraPowers.EarMarks
## Counted for tests: repeats, counters landed and wasted, chat floods, the
## fighters they reached and the blows they broke.
var repeats := 0
var chat_broken := 0
var counters := 0
var counters_wasted := 0
var chat_floods := 0
var chat_reached := 0

static func create(world: GameWorld, at: Vector2) -> OlgraFighter:
	var body := OlgraFighter.new()
	body.name = "PartyOlgra"
	body.configure("olgra", "Olgra", ART, at, "sword", 0, world)
	body.max_health = FULL_HEALTH
	body.health = FULL_HEALTH
	body.armor = ARMOR
	# 410 on her own, 205 with the player in her body, also on her solo floor in the storm
	# (KudOlgra, the council-room fight, keeps 720).
	body.halve_when_controlled = true
	body.strike_damage = DAMAGE
	body.strike_cooldown = 0.7
	body.speed = WALK_SPEED
	body.follow_sight = 160.0
	return body

func _physics_process(delta: float) -> void:
	glitch_meter = minf(METER_MAX, glitch_meter + METER_REFILL * delta)
	counter_wait = maxf(0.0, counter_wait - delta)
	chat_wait = maxf(0.0, chat_wait - delta)
	_strike_age += delta
	if not controlled and not down:
		_step_ai(delta)
	if listening() and (not controlled or down or not Input.is_action_pressed("glitch_phase")):
		stop_listening()
	if not down and not returning and not leaping() and _world != null and _world.player != null:
		_hear(delta)
	super._physics_process(delta)

## Ear to the wall: she stands still while she listens.
func _step_controlled(delta: float) -> void:
	if listening() and not down:
		z_index = 100 + int(global_position.y)
		_cooldown = maxf(0.0, _cooldown - delta)
		velocity = Vector2.ZERO
		return
	super._step_controlled(delta)

## Remembers a sword strike made with the player in her body, for Repeat.
func _strike(target: Node2D) -> void:
	var ready := _cooldown <= 0.0
	super._strike(target)
	if ready and not is_archer():
		_last_strike = {"at": global_position, "facing": facing}
		_strike_age = 0.0

func glitch_meter_max() -> float:
	return METER_MAX

func _can_use_power() -> bool:
	return not down and not returning and not leaping() and not KizaruSeal.stops(self)

## Z: Double Repeat. False with no strike to copy or the meter short.
func glitch_repeat() -> bool:
	if not _can_use_power() or _last_strike.is_empty() or glitch_meter < REPEAT_COST:
		return false
	if _strike_age > REPEAT_WINDOW:
		return false
	glitch_meter -= REPEAT_COST
	repeats += 1
	var at: Vector2 = _last_strike["at"]
	var toward: Vector2 = _last_strike["facing"]
	_last_strike = {}
	OlgraPowers.StrikeEcho.leave(self, at, toward, REPEAT_FIRST)
	OlgraPowers.StrikeEcho.leave(self, at, toward, REPEAT_FIRST + REPEAT_GAP)
	return true

## X: the counter. True when she stepped inside at least one blow.
func glitch_combo() -> bool:
	if not _can_use_power() or counter_wait > 0.0:
		return false
	var read := OlgraPowers.read_blows(self)
	if read.is_empty():
		counters_wasted += 1
		counter_wait = COUNTER_MISS_WAIT
		OlgraHearing.callout(self, "Missed it.")
		return false
	counter_wait = COUNTER_WAIT
	var first := read[0] as Node2D
	facing = (first.global_position - global_position).normalized() if first.global_position.distance_to(global_position) > 1.0 else facing
	GlitchFx.phase(self, _sprite, 0.2, GlitchFx.BREECIA)
	for foe: Enemy in read:
		counters += 1
		OlgraPowers.counter_hit(foe, global_position, COUNTER_DAMAGE, COUNTER_STAGGER)
	return true

## C: Chat Overflow. True when it reached anyone; with nobody near it is not spent.
func glitch_evade() -> bool:
	if not _can_use_power() or chat_wait > 0.0:
		return false
	var reached := OlgraPowers.chat_targets(get_tree(), global_position, CHAT_RADIUS)
	OlgraPowers.chat_ring(self, CHAT_RADIUS)
	if reached.is_empty():
		OlgraHearing.callout(self, "Nobody to spam.")
		return false
	chat_wait = CHAT_WAIT
	chat_floods += 1
	for foe: Enemy in reached:
		chat_reached += 1
		OlgraPowers.ChatBurst.show_on(foe)
		if OlgraPowers.break_blow(foe):
			chat_broken += 1
	return true

## G pressed: Ear to the wall, until G is let go.
func glitch_phase() -> bool:
	if not _can_use_power() or listening() or not _world is PhoenixWorld:
		return false
	_ear = OlgraPowers.EarMarks.new()
	_ear.name = "OlgraEar"
	_ear.world = _world as PhoenixWorld
	_ear.listener = self
	_world.actors_root.add_child(_ear)
	return true

func listening() -> bool:
	return is_instance_valid(_ear)

func stop_listening() -> void:
	if is_instance_valid(_ear):
		_ear.queue_free()
	_ear = null

func _exit_tree() -> void:
	stop_listening()
	super._exit_tree()

## Listens for blows being readied. With the player in her body, one that
## covers her: "Move!". Otherwise one that covers the MC: "Look out!".
func _hear(delta: float) -> void:
	_warn_wait = maxf(0.0, _warn_wait - delta)
	_hear_wait -= delta
	if _hear_wait > 0.0:
		return
	_hear_wait = HEAR_EVERY
	var tree := get_tree()
	var mine := OlgraHearing.areas_hitting(tree, global_position)
	if controlled:
		# The player moves her: she only says what she hears.
		if not mine.is_empty() or _winding_up_at(self):
			_warn("Move!")
		return
	var leader := _world.party_leader()
	if not warns_leader or leader == null or leader == self or _warn_wait > 0.0:
		return
	# She hears through walls, but only warns someone in the room she is in.
	if _world.has_method("area") and _world.call("area", global_position) != _world.call("area", leader.global_position):
		return
	if not OlgraHearing.areas_hitting(tree, leader.global_position).is_empty() or _winding_up_at(leader):
		_warn("Look out!")

# ---------- her powers with nobody in her body ----------

## Seconds the AI takes to react to a blow it sees coming: between AI_REACT_MIN
## and AI_REACT_MAX. One time in AI_MISS_ONE_IN it reacts AI_LATE_BY later,
## usually too late, and the counter is wasted.
const AI_REACT_MIN := 0.12
const AI_REACT_MAX := 0.3
const AI_MISS_ONE_IN := 5
const AI_LATE_BY := 0.35
## The share of readable blows the AI sees in time to counter (user 2026-11-30,
## like Donat's AI_READ_CHANCE); the others land on her.
const AI_READ_CHANCE := 0.5
## How soon after her own strike the AI presses Repeat.
const AI_REPEAT_AFTER := 0.12

var _ai_reads := false

## A player's habits, no more: counter a blow she can read (AI_READ_CHANCE of them), flood the chat
## when blows are being readied near her that the counter cannot take, and
## repeat a strike when the meter has it. Nobody is picked for her: each power
## works as it does under the keys.
func _step_ai(delta: float) -> void:
	if returning or leaping() or KizaruSeal.stops(self):
		return
	var read := OlgraPowers.read_blows(self) if counter_wait <= 0.0 else []
	var readying := false
	if chat_wait <= 0.0:
		for foe: Enemy in OlgraPowers.chat_targets(get_tree(), global_position, CHAT_RADIUS * 0.9):
			if OlgraPowers.readying(foe):
				readying = true
				break
	if not read.is_empty() or readying:
		if _ai_react < 0.0:
			_ai_reads = randf() < AI_READ_CHANCE
			_ai_react = randf_range(AI_REACT_MIN, AI_REACT_MAX)
			if randi_range(1, AI_MISS_ONE_IN) == 1:
				_ai_react += AI_LATE_BY
		_ai_react -= delta
		if _ai_react <= 0.0:
			_ai_react = -1.0
			# The counter if she can read the blow now, else the chat.
			if _ai_reads and not OlgraPowers.read_blows(self).is_empty() and counter_wait <= 0.0:
				glitch_combo()
			elif chat_wait <= 0.0:
				glitch_evade()
		return
	_ai_react = -1.0
	if not _last_strike.is_empty() and _strike_age >= AI_REPEAT_AFTER and glitch_meter >= REPEAT_COST:
		glitch_repeat()

func _winding_up_at(target: Node2D) -> bool:
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and (node as Enemy).state == Enemy.State.TELEGRAPH and (node as Enemy)._attack_target == target:
			return true
	return false

func _warn(text: String) -> void:
	if _warn_wait > 0.0:
		return
	_warn_wait = WARN_EVERY
	warnings_made += 1
	OlgraHearing.callout(self, text)
	# With the player in her body the shout over her head is enough.
	if not controlled:
		GameState.notify("Olgra: \"%s\"" % text)
