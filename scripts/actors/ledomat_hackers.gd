class_name LedomatHackers
extends RefCounted

## The three hackers who wait for Donat by the fishing huts on Ledomat's
## harbour ice (LedomatWorld), all at once, levels 10 to 12 (approved
## 2026-11-25, art/concepts/breecia_ice_concept.png). Each is a SokolEnemy
## that is beaten as usual (escape_share 0), for its name label and shouts.
##
## - The Bailiff (Bailiff) throws his cuffs on a chain. Moving out of their
##   line or dashing through them gets Donat clear; an evade does not: the
##   chain glitches into copies along his evade path and catches him anyway.
##   Caught, Donat cannot move for CHAIN_SECONDS; each press of the attack key
##   breaks CHAIN_BREAK of it off (LedomatWorld.attack_as).
## - Two-Tone (TwoTone) splits: every SPLIT_EVERY seconds two copies of him
##   come out of a glitch around him and he swaps places with one. A copy
##   hits for COPY_DAMAGE and goes in one hit. Only the real one leaves
##   tracks in the snow.
## - The Sleeper (Sleeper) carries a bubble of slow time, BUBBLE_RADIUS
##   round him. Inside it Donat walks at BUBBLE_SLOW of his speed and his
##   evade lasts BUBBLE_EVADE_SHARE as long (LedomatWorld), so it runs out
##   before the blow lands. Every YAWN_EVERY seconds he yawns: the bubble
##   drops for YAWN_SECONDS and he stands still.

const GROUP := "ledomat_hackers"
const COPY_GROUP := "ledomat_copies"
const ART := "res://assets/art/ledomat/"

const CUFF_EVERY := 4.5
const CUFF_WINDUP := 0.45
const CUFF_SPEED := 240.0
const CUFF_REACH := 190.0
## The cuffs catch whoever they pass this close to.
const CUFF_CATCH := 10.0
## An evading Donat is caught from this far: the chain's copies spread along his path.
const CUFF_CATCH_EVADING := 22.0
const CHAIN_SECONDS := 2.0
const CHAIN_BREAK := 0.5

const SPLIT_EVERY := 10.0
const SPLIT_FIRST := 4.0
const SPLIT_RADIUS := 40.0
const COPIES := 2
const COPY_SECONDS := 9.0
const COPY_DAMAGE := 8
const TRACK_EVERY := 9.0
const TRACK_SECONDS := 2.6
const TRACK_COLOR := Color(0.32, 0.36, 0.46, 0.8)

const BUBBLE_RADIUS := 58.0
const BUBBLE_SLOW := 0.45
const BUBBLE_EVADE_SHARE := 0.33
const YAWN_EVERY := 7.5
const YAWN_SECONDS := 1.8

const KINDS := ["bailiff", "two_tone", "sleeper"]

static func create(kind: String, at: Vector2, stable_id: String) -> SokolEnemy:
	var foe: SokolEnemy
	match kind:
		"bailiff": foe = Bailiff.new()
		"two_tone": foe = TwoTone.new()
		"sleeper": foe = Sleeper.new()
		_:
			push_error("No Ledomat hacker called %s." % kind)
			return null
	foe.name = "Ledomat_" + kind
	foe.configure("ledomat_" + kind, ART + kind + ".png", at, stable_id)
	foe.escape_share = 0.0
	foe.relentless = true
	foe.add_to_group(GROUP)
	return foe

## The hackers still standing (copies left out).
static func standing(tree: SceneTree) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in tree.get_nodes_in_group(GROUP):
		if node is Enemy and is_instance_valid(node) and not node.is_queued_for_deletion() and (node as Enemy).health > 0:
			out.append(node as Enemy)
	return out

## Whether `body` is held by the Bailiff's chain.
static func chained(body: Node) -> bool:
	return body != null and float(body.get_meta("ledomat_chain_left", 0.0)) > 0.0

## Whether `at` is inside a Sleeper's bubble that is up.
static func in_bubble(tree: SceneTree, at: Vector2) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		if node is Sleeper and is_instance_valid(node) and (node as Sleeper).bubble_up() and at.distance_to((node as Node2D).global_position) < BUBBLE_RADIUS:
			return true
	return false

## Takes CHAIN_BREAK off the chain holding `body`. False when nothing holds it.
static func break_chain(body: Node) -> bool:
	if not chained(body):
		return false
	var left := float(body.get_meta("ledomat_chain_left")) - CHAIN_BREAK
	body.set_meta("ledomat_chain_left", maxf(0.0, left))
	return true

## The world calls this every frame with the time passed; the chain runs out.
static func step_chain(body: Node, delta: float) -> void:
	if chained(body):
		body.set_meta("ledomat_chain_left", maxf(0.0, float(body.get_meta("ledomat_chain_left")) - delta))

static func clear_effects(root: Node) -> void:
	for node in root.get_tree().get_nodes_in_group(COPY_GROUP):
		node.queue_free()
	for node in root.get_tree().get_nodes_in_group("ledomat_fx"):
		node.queue_free()

## Stops or starts every hacker and copy (while a scene plays).
static func hold(tree: SceneTree, on: bool) -> void:
	for group: String in [GROUP, COPY_GROUP]:
		for node in tree.get_nodes_in_group(group):
			if node is Node:
				(node as Node).process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

static func _fx_parent(from: Node) -> Node:
	return from.get_parent() if from.get_parent() != null else from

## A short glitch burst: cyan and magenta squares round `at`.
static func glitch_burst(parent: Node, at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for k in 10:
		var sq := ColorRect.new()
		sq.add_to_group("ledomat_fx")
		sq.color = Color(0.3, 1.0, 1.0, 0.9) if k % 2 == 0 else Color(1.0, 0.3, 0.9, 0.9)
		sq.size = Vector2(3, 3)
		sq.position = at + Vector2(rng.randf_range(-12, 12), rng.randf_range(-26, 2))
		sq.z_index = 3000
		parent.add_child(sq)
		var tween := sq.create_tween()
		tween.tween_property(sq, "modulate:a", 0.0, 0.4)
		tween.tween_callback(sq.queue_free)

# ---------- the Bailiff ----------

class Bailiff extends SokolEnemy:
	const LINES := ["You're under arrest!", "By order of the President!", "Hold still, sunshine.", "Cuffs on!"]
	var _cuff_wait := 1.2
	var _windup := 0.0
	var _cuffs: Cuffs
	var _hold_line: Line2D
	var _held: Node2D

	func _physics_process(delta: float) -> void:
		if health <= 0 or _defeated:
			_drop_hold()
			return
		_cuff_wait = maxf(0.0, _cuff_wait - delta)
		_show_hold()
		if _windup > 0.0:
			_windup -= delta
			velocity = Vector2.ZERO
			if _windup <= 0.0:
				_throw()
			return
		super._physics_process(delta)
		var target := _nearest_target()
		if target == null or _cuff_wait > 0.0 or is_instance_valid(_cuffs) or state in [State.TELEGRAPH, State.RECOVER]:
			return
		var distance := global_position.distance_to(target.global_position)
		if distance < CUFF_REACH * 0.85 and not LedomatHackers.chained(target):
			_windup = CUFF_WINDUP
			_attack_target = target
			_sprite.modulate = Color(1.0, 0.85, 0.35)
			if randf() < 0.5:
				shout(LINES[randi() % LINES.size()])

	func _throw() -> void:
		_sprite.modulate = _base_modulate()
		_cuff_wait = CUFF_EVERY
		var target := _attack_target
		_attack_target = null
		if not is_instance_valid(target) or get_parent() == null:
			return
		_cuffs = Cuffs.new()
		_cuffs.owner_body = self
		_cuffs.from = global_position + Vector2(0, -14)
		_cuffs.direction = (target.global_position - global_position).normalized()
		_cuffs.caught.connect(_on_caught)
		get_parent().add_child(_cuffs)

	func _on_caught(body: Node2D, along_evade: bool) -> void:
		body.set_meta("ledomat_chain_left", CHAIN_SECONDS)
		_held = body
		var mover := body as CharacterBody2D
		var moving: Vector2 = mover.velocity if mover != null else Vector2.ZERO
		var back: Vector2 = -(moving if moving.length() > 1.0 else body.global_position - global_position).normalized()
		if body is DonatFighter:
			(body as DonatFighter).cancel_glitch()
		if mover != null:
			mover.velocity = Vector2.ZERO
		shout("Got you!")
		if along_evade:
			# The chain glitches into copies along the path he phased down.
			for k in 3:
				var ring := Line2D.new()
				ring.add_to_group("ledomat_fx")
				var centre: Vector2 = body.global_position + back * (10.0 + 10.0 * k) + Vector2(0, -8)
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(centre + Vector2.from_angle(i * TAU / 8.0) * 4.0)
				ring.points = pts
				ring.width = 1.5
				ring.default_color = Color(1.0, 0.82, 0.3, 0.9)
				ring.z_index = 3000
				get_parent().add_child(ring)
				var tween := ring.create_tween()
				tween.tween_property(ring, "modulate:a", 0.0, 0.6)
				tween.tween_callback(ring.queue_free)

	## While he holds someone, a gold chain runs from his hands to them.
	func _show_hold() -> void:
		if not is_instance_valid(_held) or not LedomatHackers.chained(_held):
			_drop_hold()
			return
		if _hold_line == null:
			_hold_line = Line2D.new()
			_hold_line.add_to_group("ledomat_fx")
			_hold_line.width = 1.5
			_hold_line.default_color = Color(1.0, 0.82, 0.3)
			_hold_line.z_index = 3000
			get_parent().add_child(_hold_line)
		_hold_line.points = PackedVector2Array([global_position + Vector2(0, -14), _held.global_position + Vector2(0, -8)])

	func _drop_hold() -> void:
		if is_instance_valid(_hold_line):
			_hold_line.queue_free()
		_hold_line = null
		_held = null

	func _exit_tree() -> void:
		_drop_hold()
		if is_instance_valid(_cuffs):
			_cuffs.queue_free()

## The cuffs in flight: a gold ring on a chain from the Bailiff's hands.
class Cuffs extends Node2D:
	signal caught(body: Node2D, along_evade: bool)
	var owner_body: Node2D
	var from := Vector2.ZERO
	var direction := Vector2.RIGHT
	var _out := 0.0
	var _coming_back := false

	func _ready() -> void:
		add_to_group("ledomat_fx")
		z_index = 3000

	func head() -> Vector2:
		return from + direction * _out

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(owner_body):
			queue_free()
			return
		from = owner_body.global_position + Vector2(0, -14)
		if _coming_back:
			_out -= CUFF_SPEED * 1.5 * delta
			if _out <= 0.0:
				queue_free()
			queue_redraw()
			return
		_out += CUFF_SPEED * delta
		for body in get_tree().get_nodes_in_group("party_target"):
			if not body is Node2D or not (body as Node2D).visible:
				continue
			var at := (body as Node2D).global_position + Vector2(0, -8)
			var evading := body is DonatFighter and (body as DonatFighter).evading()
			var dashing := body is DonatFighter and (body as DonatFighter).dashing()
			if dashing:
				continue
			if at.distance_to(head()) < (CUFF_CATCH_EVADING if evading else CUFF_CATCH):
				caught.emit(body, evading)
				_coming_back = true
				return
		if _out >= CUFF_REACH:
			_coming_back = true
		queue_redraw()

	func _draw() -> void:
		var a := to_local(from)
		var b := to_local(head())
		var n := int(a.distance_to(b) / 5.0)
		for i in n:
			draw_circle(a.lerp(b, float(i) / maxf(1.0, n)), 1.0, Color(1.0, 0.82, 0.3))
		draw_arc(b, 4.0, 0.0, TAU, 12, Color(1.0, 0.86, 0.35), 1.5)
		draw_arc(b + Vector2(5, 0), 4.0, 0.0, TAU, 12, Color(1.0, 0.86, 0.35), 1.5)

# ---------- Two-Tone ----------

class TwoTone extends SokolEnemy:
	const LINES := ["Which one's me?", "Both of us! All of us!", "Left or right, mate?", "Guess again."]
	var _split_wait := SPLIT_FIRST
	var _walked := 0.0
	var _last_at := Vector2.INF
	var _left_foot := false
	var _copy_count := 0

	func _physics_process(delta: float) -> void:
		if health <= 0 or _defeated:
			return
		super._physics_process(delta)
		_split_wait -= delta
		if _split_wait <= 0.0 and _nearest_target() != null and state not in [State.TELEGRAPH, State.RECOVER]:
			_split_wait = SPLIT_EVERY
			_split()
		_leave_tracks()

	func copies() -> Array[Node]:
		return get_tree().get_nodes_in_group(COPY_GROUP).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())

	func _split() -> void:
		var world := get_tree().get_first_node_in_group("game_world")
		var spots: Array[Vector2] = []
		var turn := randf() * TAU
		for k in COPIES + 1:
			var want := global_position + Vector2.from_angle(turn + k * TAU / (COPIES + 1)) * SPLIT_RADIUS
			spots.append(world.walkable(want) if world != null and world.has_method("walkable") else want)
		spots.shuffle()
		LedomatHackers.glitch_burst(get_parent(), global_position)
		var have := copies().size()
		for k in COPIES:
			if have + k >= COPIES:
				break
			_copy_count += 1
			var copy := TwoToneCopy.new()
			copy.name = "TwoToneCopy_%d" % _copy_count
			copy.configure("ledomat_two_tone_copy", ART + "two_tone.png", spots[k], "story_ledomat_copy_%d" % _copy_count)
			copy.escape_share = 0.0
			copy.relentless = true
			copy.real = self
			copy.add_to_group(COPY_GROUP)
			get_parent().add_child(copy)
			LedomatHackers.glitch_burst(get_parent(), spots[k])
		global_position = spots[COPIES]
		_last_at = global_position
		LedomatHackers.glitch_burst(get_parent(), global_position)
		shout(LINES[randi() % LINES.size()])

	## Two dark prints in the snow, one per TRACK_EVERY pixels walked.
	func _leave_tracks() -> void:
		if _last_at.is_finite():
			_walked += global_position.distance_to(_last_at)
		_last_at = global_position
		if _walked < TRACK_EVERY or get_parent() == null:
			return
		_walked = 0.0
		_left_foot = not _left_foot
		var mark := Polygon2D.new()
		mark.add_to_group("ledomat_fx")
		mark.add_to_group("ledomat_tracks")
		var side := velocity.normalized().orthogonal() * (2.0 if _left_foot else -2.0)
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(Vector2.from_angle(i * TAU / 6.0) * Vector2(2.0, 1.2))
		mark.polygon = pts
		mark.color = TRACK_COLOR
		mark.position = global_position + side
		mark.z_index = 1
		get_parent().add_child(mark)
		var tween := mark.create_tween()
		tween.tween_property(mark, "modulate:a", 0.0, TRACK_SECONDS)
		tween.tween_callback(mark.queue_free)

	func _exit_tree() -> void:
		for copy in copies():
			copy.queue_free()

## A copy of Two-Tone: looks the same, shows his health, hits for
## COPY_DAMAGE, leaves no tracks, and goes in one hit or after COPY_SECONDS.
class TwoToneCopy extends SokolEnemy:
	var real: Enemy
	var _left := COPY_SECONDS

	func _physics_process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0 or not is_instance_valid(real) or real.health <= 0:
			_poof()
			return
		definition["damage"] = COPY_DAMAGE
		max_health = real.max_health
		health = real.health
		super._physics_process(delta)

	func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
		if amount > 0:
			_poof()

	func _poof() -> void:
		if is_queued_for_deletion():
			return
		remove_from_group("damageable")
		if get_parent() != null:
			LedomatHackers.glitch_burst(get_parent(), global_position)
		queue_free()

# ---------- the Sleeper ----------

class Sleeper extends SokolEnemy:
	const LINES := ["Five more minutes...", "Shh. Slow down.", "Mmm. Nap time.", "Hush now."]
	var _yawn_wait := YAWN_EVERY
	var _yawn_left := 0.0
	var _bubble: Node2D

	func bubble_up() -> bool:
		return _yawn_left <= 0.0 and health > 0 and not _defeated

	func yawning() -> bool:
		return _yawn_left > 0.0

	func _ready() -> void:
		super._ready()
		_bubble = Bubble.new()
		_bubble.sleeper = self
		add_child(_bubble)

	func _physics_process(delta: float) -> void:
		if health <= 0 or _defeated:
			return
		if _yawn_left > 0.0:
			_yawn_left -= delta
			velocity = Vector2.ZERO
			state = State.IDLE
			_attack_target = null
			_sprite.modulate = _base_modulate()
			_bubble.queue_redraw()
			return
		_yawn_wait -= delta
		if _yawn_wait <= 0.0 and state not in [State.TELEGRAPH, State.RECOVER]:
			_yawn_wait = YAWN_EVERY
			_yawn_left = YAWN_SECONDS
			shout("*yaaawn*")
			return
		super._physics_process(delta)
		if randf() < delta * 0.08:
			shout(LINES[randi() % LINES.size()])
		_bubble.queue_redraw()

class Bubble extends Node2D:
	var sleeper: Sleeper
	var _time := 0.0

	func _ready() -> void:
		z_index = -90
		z_as_relative = true

	func _process(delta: float) -> void:
		_time += delta

	func _draw() -> void:
		if sleeper == null or not sleeper.bubble_up():
			return
		var wobble := 1.0 + sin(_time * 2.0) * 0.03
		draw_circle(Vector2.ZERO, BUBBLE_RADIUS * wobble, Color(0.55, 0.45, 0.95, 0.13))
		draw_arc(Vector2.ZERO, BUBBLE_RADIUS * wobble, 0.0, TAU, 48, Color(0.7, 0.6, 1.0, 0.55), 1.0)
		for k in 3:
			var a := _time * 0.6 + k * TAU / 3.0
			draw_string(ThemeDB.fallback_font, Vector2.from_angle(a) * BUBBLE_RADIUS * 0.7 + Vector2(-3, 0), "z",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.75, 1.0, 0.7))
