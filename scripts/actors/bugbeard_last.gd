class_name BugbeardLast
extends BugbeardBoss

## BugBeard in the last battle on the broken silo roof (LastBattle), against the MC, Opto and Donat.
## What BugbeardBoss says about the beard and about who can hit him holds here too. `part` says how
## he fights:
##
## 1. He plays: the moves of the duel. He keeps after one of the three for PREY_SECONDS at a time.
## 2. He is angry:
##    - blows: he enlarges the cutlass as he swings, so each stroke of the row reaches further
##      (REACHES).
##    - thing: a nail, a coin or a mug, thrown and enlarged in the air (Thing). Costs no beard.
##    - strip: locusts settle on somebody and chew their armor (Chewers), until that one is evading
##      or stands in Opto's shield. Leaves the beard thin.
##    - net: small locusts land in random places and the lines between them glitch the floor (Net).
##      Beating a locust puts out its lines. While they burn he can travel along them (Ride).
##      Leaves the beard thin.
##    - plague: the whole beard and the swarm come down on the roof (Plague), and only Opto's shield
##      is safe. Leaves him bare. He does it only when Opto is standing and his shield will be ready.
##    - smoke, as before.
##    He shows net, thing and strip once in that order before he picks as he likes.
## 3. The beard is gone for good. Only the cutlass is left: LAST_REACHES, and he is quicker.

## The plague is on its way: LastBattle brings the others to Opto's shield.
signal plague_coming

const HELD_SECONDS := 2.4
## Three of them hit him about three times as often as Donat did alone, so an ordinary blow does this
## share of its damage here. Davor's Cut does all of it.
const BLOW_SHARE := 0.42
const FIRST_MOVES := ["net", "thing", "strip"]
const PREY_SECONDS := 6.0
const REACHES := [40.0, 62.0, 88.0]
const LAST_REACHES := [44.0, 62.0, 80.0, 98.0]
const LAST_WARN := 0.46
const LAST_EVERY := Vector2(0.9, 1.5)
const THING_FLIGHT := 1.5
const THING_RADIUS := 30.0
const THING_EVERY := 4.5
const THING_LIES := 1.6
const STRIP_SPEED := 190.0
const STRIP_SECONDS := 8.0
const STRIP_SCALE := 1.5
const NET_LOCUSTS := 6
const NET_APART := 62.0
const NET_FLIGHT := 0.7
const NET_WARN := 1.5
const NET_SECONDS := 7.0
const NET_EVERY := 13.0
const NET_HOLD := 0.9
const NET_WIDTH := 6.0
## Somebody a line has hurt is let past for this long; those the player is not in for longer, as they
## do not look where they walk.
const NET_LETS_PAST := 2.0
const NET_LETS_AI_PAST := 5.0
const RIDE_SPEED := 300.0
const RIDE_SINK := 0.35
const RIDE_RISE := 0.55
const PLAGUE_WARN := 3.0
const PLAGUE_SECONDS := 3.4
const PLAGUE_BITE := 0.7
const PLAGUE_FIRST := 20.0
const PLAGUE_EVERY := 28.0
const BARE_AFTER_PLAGUE := 6.0
const ROOF := Vector2(216, 178)
const ANGRY := ["Stand STILL!", "That's MINE!", "Who said you could do that?", "OW! That's not funny!"]
const LAST_WORDS := ["It's COLD!", "Ow! OW! Is that what that's like?", "I can't see you coming! How do you all LIVE like this?", "HA! ...No. Ow."]
const HELD_WORDS := ["My FEET! Where are my feet?", "Let GO of me, floor!"]

var part := 1
## The middle of the roof; LastBattle sets it.
var middle := Vector2.ZERO
var net: Net
var _prey: Node2D
var _prey_left := 0.0
var _thing_in := 0.0
var _net_in := 0.0
var _plague_in := 0.0
var _plague: Plague
var _ride: Ride
var _blade: Blade
var _was_held := false
var _thrown := 0
var _to_show: Array = []

## From here on he fights as in part `number`; the fight stops again at `until` of his health.
func begin_part(number: int, until: float) -> void:
	part = number
	escape_share = until
	has_escaped = false
	attack = ""
	_attack_in = 1.4
	_prey_left = 0.0
	_to_show = FIRST_MOVES.duplicate() if part == 2 else []
	_plague_in = PLAGUE_FIRST
	_set_beard("bare" if part == 3 else "full")

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	super.take_damage(amount if DonatFighter.cutting else ceili(amount * BLOW_SHARE), source_position)

func trap_hold() -> float:
	return HELD_SECONDS

func _say(words: Array) -> void:
	if words == LAUGHS and part > 1:
		words = ANGRY if part == 2 else LAST_WORDS
	super._say(words)

func _target() -> Node2D:
	var all := _hostiles()
	if all.is_empty():
		return null
	if _prey_left <= 0.0 or not is_instance_valid(_prey) or not all.has(_prey):
		_prey_left = PREY_SECONDS
		_prey = all[_rng.randi() % all.size()]
	return _prey

func _physics_process(delta: float) -> void:
	_prey_left -= delta
	_thing_in -= delta
	_net_in -= delta
	_plague_in -= delta
	var held := GroundGlitch.trapped(self)
	if held and not _was_held:
		shout(HELD_WORDS[_rng.randi() % HELD_WORDS.size()])
	_was_held = held
	match attack:
		"plague", "ride":
			z_index = 100 + int(global_position.y)
			_t += delta
			velocity = Vector2.ZERO
			_word_wait = maxf(0.0, _word_wait - delta)
			_step_beard(delta)
			if attack == "plague":
				_step_plague()
			else:
				_step_ride()
		_:
			super._physics_process(delta)

func _pace() -> float:
	return 1.3 if part == 3 else super._pace()

func _choose(target: Node2D) -> String:
	var far := global_position.distance_to(target.global_position)
	if GroundGlitch.trapped(self):
		return "blows" if far < SWORD_REACH + 30.0 else ""
	if part == 1:
		return super._choose(target)
	if part == 3:
		return "blows" if far < 62.0 else ""
	if beard == "full" and _plague_in <= 0.0 and _shield_will_be_ready():
		return "plague"
	if beard == "full" and not _to_show.is_empty():
		return _to_show.pop_front()
	var picks: Array[String] = []
	if far < 66.0:
		picks.append_array(["blows", "blows"])
	if _thing_in <= 0.0:
		picks.append("thing")
	if beard != "bare":
		if is_instance_valid(net) and net.live():
			if not _route(target).is_empty():
				picks.append_array(["ride", "ride"])
		elif not _smoked and _rng.randf() < 0.5:
			picks.append("smoke")
	if beard == "full":
		picks.append("strip")
		if _net_in <= 0.0:
			picks.append("net")
	var fresh := picks.filter(func(id: String) -> bool: return id != _last or id == "blows")
	if not fresh.is_empty():
		picks.assign(fresh)
	return picks[_rng.randi() % picks.size()] if not picks.is_empty() else ""

func _shield_will_be_ready() -> bool:
	var world := _world() as TouchWorld
	if world == null or not world.with_opto() or world.party_opto.down:
		return false
	return world.party_opto.shield_cooldown <= PLAGUE_WARN - 1.2 and not world.party_opto.shield_up()

func begin_attack(which: String, target: Node2D) -> void:
	velocity = Vector2.ZERO
	match which:
		"thing", "strip", "net", "plague", "ride":
			_last = which
			_attack_in = _rng.randf_range(ATTACK_EVERY.x, ATTACK_EVERY.y)
		"blows" when part > 1:
			_last = which
			_attack_in = _rng.randf_range(LAST_EVERY.x, LAST_EVERY.y) if part == 3 else _rng.randf_range(ATTACK_EVERY.x, ATTACK_EVERY.y)
			_start_blows((LAST_REACHES if part == 3 else REACHES).size(), target)
			return
		_:
			super.begin_attack(which, target)
			return
	match which:
		"thing":
			_thing_in = THING_EVERY
			_thrown += 1
			var kind: String = Thing.KINDS[_thrown % Thing.KINDS.size()]
			shout(["Catch! It's only a nail!", "Here's a coin for your trouble!", "Mind the mug!"][_thrown % 3])
			_fx(Thing.new(self, kind, global_position, _walkable_or(target.global_position)))
			GameAudio.play("swing")
		"strip":
			shout("Eat his buttons!" if target != _opto() else "Eat that tin suit!")
			_set_beard("thin", STRIP_SECONDS)
			_fx(Chewers.new(self, target))
			GameAudio.play("swing")
		"net":
			shout("Little ones! OUT! Hold hands!")
			_net_in = NET_EVERY + NET_SECONDS
			_set_beard("thin", NET_FLIGHT + NET_WARN + NET_SECONDS)
			net = Net.new(self, _net_places())
			_fx(net)
			GameAudio.play("swing")
		"plague":
			shout("ALL of you! EVERYBODY! DOWN HERE!")
			_plague_in = PLAGUE_EVERY
			_set_beard("thin", PLAGUE_WARN + 1.0)
			attack = "plague"
			_plague = Plague.new(self)
			_fx(_plague)
			plague_coming.emit()
			GameAudio.play("launch")
		"ride":
			var route := _route(target)
			if route.is_empty():
				return
			attack = "ride"
			_ride = Ride.new(self, net, route)
			_fx(_ride)
			_vanish(true)
			GlitchFx.afterimage(_sprite, Color(GREEN, 0.7))

func _opto() -> Node2D:
	var world := _world() as TouchWorld
	return world.party_opto if world != null else null

# ---------- the growing cutlass ----------

func _stroke_reach(number: int, count: int) -> float:
	if count == REACHES.size() and part == 2:
		return REACHES[number]
	if part == 3:
		return LAST_REACHES[mini(number, LAST_REACHES.size() - 1)]
	return SWORD_REACH

func _stroke_warning() -> float:
	return LAST_WARN if part == 3 else BLOW_WARN

func _warn_blow(target: Node2D) -> void:
	super._warn_blow(target)
	if _reach > SWORD_REACH:
		if not is_instance_valid(_blade):
			_blade = _fx(Blade.new(self))
		_blade.grow_to(_reach, _facing, _warn_left)

func _step_blows(delta: float, target: Node2D) -> void:
	var swings := _gap_left <= 0.0 and _warn_left - delta <= 0.0
	super._step_blows(delta, target)
	if swings and is_instance_valid(_blade):
		_blade.swing(attack == "")

# ---------- the net ----------

func _net_places() -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i in 240:
		if places.size() >= NET_LOCUSTS:
			break
		var at := middle + Vector2.from_angle(_rng.randf() * TAU) * ROOF * sqrt(_rng.randf()) * 0.86
		if not _free(at) or places.any(func(other: Vector2) -> bool: return other.distance_to(at) < NET_APART):
			continue
		if _hostiles().any(func(body: Node2D) -> bool: return body.global_position.distance_to(at) < 26.0):
			continue
		places.append(at)
	return places

## The locusts of the net from the one nearest to him to the one nearest to `target`, along lines
## that burn; empty when it would not bring him closer.
func _route(target: Node2D) -> Array[int]:
	var none: Array[int] = []
	if not is_instance_valid(net) or not net.live():
		return none
	var first := net.nearest(global_position)
	if first < 0 or net.places[first].distance_to(global_position) > 110.0:
		return none
	var before := {first: -1}
	var queue: Array[int] = [first]
	while not queue.is_empty():
		var here: int = queue.pop_front()
		for next in net.joined(here):
			if not before.has(next):
				before[next] = here
				queue.append(next)
	var best := first
	for id: int in before:
		if net.places[id].distance_to(target.global_position) < net.places[best].distance_to(target.global_position):
			best = id
	if best == first or net.places[best].distance_to(target.global_position) > 76.0:
		return none
	var route: Array[int] = []
	while best >= 0:
		route.push_front(best)
		best = before[best]
	return route

func _step_ride() -> void:
	if not is_instance_valid(_ride):
		attack = ""
		_vanish(false)
		return
	if _ride.done == "":
		return
	global_position = _walkable_or(_ride.at)
	var thrown_out := _ride.done == "out"
	_ride.queue_free()
	_ride = null
	attack = ""
	_vanish(false)
	GlitchFx.afterimage(_sprite, Color(GREEN, 0.7))
	var target := _target()
	if thrown_out:
		shout("OI! Who put the light out?")
		_attack_in = 2.2
	elif target != null:
		_start_blows(1, target)

# ---------- the plague ----------

func _step_plague() -> void:
	if not is_instance_valid(_plague):
		attack = ""
		return
	if _plague.t >= PLAGUE_WARN and beard != "bare":
		_set_beard("bare", PLAGUE_SECONDS + BARE_AFTER_PLAGUE)
	if _plague.t >= PLAGUE_WARN + PLAGUE_SECONDS:
		_plague = null
		attack = ""
		_attack_in = 1.6
		shout("Where's everybody gone?")

func plague_left() -> float:
	return PLAGUE_WARN - _plague.t if attack == "plague" and is_instance_valid(_plague) else INF

func _step_beard(delta: float) -> void:
	if part == 3:
		beard = "bare"
		_beard_in = 99.0
	super._step_beard(delta)

func stop() -> void:
	super.stop()
	net = null
	_plague = null
	_ride = null
	_blade = null

func seconds_until_hit(target: Node2D) -> float:
	var soonest := super.seconds_until_hit(target)
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if node is Thing and (node as Thing).boss == self and (node as Thing).to.distance_to(target.global_position) <= THING_RADIUS:
			soonest = minf(soonest, maxf(0.0, THING_FLIGHT - (node as Thing).t) if (node as Thing).t < THING_FLIGHT else INF)
	return soonest

## True when nothing on the floor and no locust can get hold of `body` now.
static func slips(body: Node2D) -> bool:
	if OptoFighter.shielded(body):
		return true
	for how in ["evading", "dashing", "rolling", "is_phasing"]:
		if body.has_method(how) and body.call(how):
			return true
	return false

## Something of his that waits while the fight is held.
class Trick extends Node2D:
	var boss: BugbeardLast
	var t := 0.0

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		t += delta
		step(delta)
		queue_redraw()

	func step(_delta: float) -> void:
		pass

## The enlarged blade. It gets longer in jumps while the red half circle is shown, then sweeps it.
class Blade extends Trick:
	var reach := 20.0
	var _from := 20.0
	var _goal := 20.0
	var _angle := 0.0
	var _facing := Vector2.LEFT
	var _grow_for := 0.4
	var _side := 1.0
	var _swing := -1.0
	var _last_one := false

	func _init(by: BugbeardLast) -> void:
		boss = by
		z_index = 951

	func grow_to(length: float, facing: Vector2, seconds: float) -> void:
		_from = reach
		_goal = length
		_facing = facing
		_grow_for = seconds
		_side = -_side
		_swing = -1.0
		t = 0.0

	func swing(last_one: bool) -> void:
		_swing = 0.0
		_last_one = last_one
		t = 0.0

	func step(delta: float) -> void:
		position = boss.global_position + Vector2(0, -8)
		if _swing < 0.0:
			var share := clampf(t / _grow_for * 1.2, 0.0, 1.0)
			reach = lerpf(_from, _goal, floorf(share * 4.0) / 4.0)
			_angle = _facing.angle() - _side * PI * (0.42 + 0.08 * share)
			if boss.attack != "blows":
				queue_free()
		else:
			_swing = minf(1.0, _swing + delta / SlashArc.SWEEP_SECONDS)
			_angle = _facing.angle() + _side * PI * (_swing - 0.5)
			if _last_one and t > 0.35:
				reach = maxf(10.0, reach - 260.0 * delta)
				modulate.a = clampf(reach / 40.0, 0.0, 1.0)
				if reach <= 14.0:
					queue_free()

	func _draw() -> void:
		if reach < 14.0:
			return
		var flat := Vector2(1.0, SlashArc.FLATTEN)
		var way := Vector2.from_angle(_angle)
		var across := way.orthogonal() * _side
		var wide := 2.0 + reach * 0.045
		var points := PackedVector2Array([way * 8.0 - across * wide * 0.5, way * reach * 0.7 - across * wide, way * reach, way * reach * 0.72 + across * wide * 0.9, way * 8.0 + across * wide * 0.4])
		for i in points.size():
			points[i] = (points[i] * flat).round()
		draw_colored_polygon(points, Color("c4ccd8"))
		draw_line(points[4], points[3], Color("f4f8ff"), 1.0)
		draw_line(points[3], points[2], Color("f4f8ff"), 1.0)
		points.append(points[0])
		draw_polyline(points, Color("1c1730"), 1.0)
		var guard := way * 8.0 * flat
		draw_line((guard - across * 5.0).round(), (guard + across * 5.0).round(), Color("b08038"), 2.0)

## A nail, a coin or a mug. A growing shadow shows where it comes down as big as a cart. It breaks a
## crate it lands on, lies there for THING_LIES seconds and gets small again.
class Thing extends Trick:
	const KINDS := ["nail", "coin", "mug"]
	const ART := "res://assets/art/touch/props/thrown_%s.png"
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var _landed := false
	var _ring: Node2D
	var _picture: Texture2D

	func _init(by: BugbeardLast, kind: String, start: Vector2, goal: Vector2) -> void:
		boss = by
		from = start
		to = goal
		_picture = load(ART % kind)
		z_index = 946

	func _ready() -> void:
		_ring = LocustShip.Danger.new(to, BugbeardLast.THING_RADIUS, BugbeardBoss.WARN, boss)
		get_parent().add_child.call_deferred(_ring)

	func _exit_tree() -> void:
		if is_instance_valid(_ring):
			_ring.queue_free()

	func step(_delta: float) -> void:
		if not _landed and t >= BugbeardLast.THING_FLIGHT:
			_landed = true
			_exit_tree()
			z_index = 100 + int(to.y)
			for node in boss._hostiles():
				if node.global_position.distance_to(to) <= BugbeardLast.THING_RADIUS:
					node.take_damage(int(boss.definition.get("thing_damage", 30)), to)
			for crate: Node2D in get_tree().get_nodes_in_group(BugbeardBoss.CRATES):
				if not crate.is_queued_for_deletion() and crate.global_position.distance_to(to) < BugbeardLast.THING_RADIUS:
					crate.call("eaten")
			GameAudio.play("blast", 200)
			boss._world().shake_camera(0.25, 4.0)
		if t >= BugbeardLast.THING_FLIGHT + BugbeardLast.THING_LIES + 0.4:
			queue_free()

	func _draw() -> void:
		var share := clampf(t / BugbeardLast.THING_FLIGHT, 0.0, 1.0)
		var middle := -_picture.get_size() / 2.0
		if _landed:
			var small := clampf((t - BugbeardLast.THING_FLIGHT - BugbeardLast.THING_LIES) / 0.4, 0.0, 1.0)
			_shadow(26.0 * (1.0 - small), 0.4)
			draw_set_transform((to + Vector2(0, -16.0 * (1.0 - small))).round(), 0.0, Vector2.ONE * maxf(0.1, 1.25 * (1.0 - small)))
			draw_texture(_picture, middle)
			draw_set_transform(Vector2.ZERO)
			return
		_shadow(6.0 + 22.0 * share, 0.2 + 0.25 * share)
		var size := 0.12 + 1.13 * floorf(share * 6.0) / 5.0 if share < 0.99 else 1.25
		var at := from.lerp(to, share) + Vector2(0, -14.0 - sin(share * PI) * 78.0)
		draw_set_transform(at.round(), share * TAU * 1.5, Vector2.ONE * minf(1.25, size))
		draw_texture(_picture, middle)
		draw_set_transform(Vector2.ZERO)

	func _shadow(wide: float, dark: float) -> void:
		draw_set_transform(to, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, wide, Color(0.1, 0.08, 0.14, dark))
		draw_set_transform(Vector2.ZERO)

## Locusts that fly at somebody and chew on their armor: STRIP_SCALE times the damage while they sit
## there. Evading, a Ground Wall on the way and Opto's shield are rid of them.
class Chewers extends Trick:
	var victim: Node2D
	var on := false
	var gone := false
	var _on_for := 0.0
	var _at := Vector2.ZERO
	var _before := 1.0

	func _init(by: BugbeardLast, who: Node2D) -> void:
		boss = by
		victim = who
		_at = by.global_position
		z_index = 947

	func _exit_tree() -> void:
		_let_go()

	func step(delta: float) -> void:
		if gone:
			modulate.a -= delta / 0.5
			if modulate.a <= 0.0:
				queue_free()
			return
		if not is_instance_valid(victim) or victim is RaidSoldier and (victim as RaidSoldier).down:
			_leave()
			return
		if on:
			_at = victim.global_position
			_on_for += delta
			if _on_for >= BugbeardLast.STRIP_SECONDS or BugbeardLast.slips(victim):
				_leave()
			return
		_at = _at.move_toward(victim.global_position, BugbeardLast.STRIP_SPEED * delta)
		if LocustShip.sheltered(get_tree(), _at):
			_leave()
		elif _at.distance_to(victim.global_position) < 6.0:
			if BugbeardLast.slips(victim):
				_leave()
				return
			on = true
			_before = victim.damage_scale
			victim.damage_scale = _before * BugbeardLast.STRIP_SCALE
			GameAudio.play("snap", 200)

	func _let_go() -> void:
		if on and is_instance_valid(victim):
			victim.damage_scale = _before
		on = false

	func _leave() -> void:
		_let_go()
		gone = true

	func _draw() -> void:
		BugbeardBoss.draw_locusts(self, _at + Vector2(0, -10), Vector2(12, 14) * (1.0 if not gone else 2.4), 46, t)
		if not on:
			return
		for i in 4:
			var age := fmod(t * 0.8 + i * 0.25, 1.0)
			var plate := (_at + Vector2((6.0 + age * 18.0) * (1.0 if i % 2 else -1.0), -16.0 - sin(age * PI) * 12.0 + age * 14.0)).round()
			draw_rect(Rect2(plate, Vector2(4, 4)), Color("1c1730"))
			draw_rect(Rect2(plate + Vector2.ONE, Vector2(2, 2)), Color("a8b0c4"))
		for i in 3:
			var top := (_at + Vector2(16, -34 + i * 5 + int(t * 4.0) % 3)).round()
			draw_polyline(PackedVector2Array([top + Vector2(-4, 0), top + Vector2(0, 3), top + Vector2(4, 0)]), Color(1.0, 0.35, 0.3), 2.0)

## Small locusts in random places and the lines between them. First they fly out, then thin lines
## show which of them will join, then the lines glitch the floor: crossing one hurts and holds.
class Net extends Trick:
	const DARK := Color("1f9a45")
	const BRIGHT := Color("4dff5c")
	const PALE := Color("e2ffa8")
	var places: Array[Vector2] = []
	var locusts: Array[NetLocust] = []
	## Pairs of locusts, by number.
	var lines: Array[Vector2i] = []
	var _start := Vector2.ZERO
	var _held: Dictionary = {}
	var _past: Dictionary = {}
	var _sparks: Array = []

	func _init(by: BugbeardLast, where: Array[Vector2]) -> void:
		boss = by
		places = where
		_start = by.global_position
		z_index = 64
		_join()

	func _ready() -> void:
		for i in places.size():
			var locust := NetLocust.new()
			locust.net = self
			locust.number = i
			locust.position = places[i]
			locusts.append(locust)
			get_parent().add_child.call_deferred(locust)

	func _exit_tree() -> void:
		for locust in locusts:
			if is_instance_valid(locust):
				locust.queue_free()

	## Every locust gets a line to the nearest one already joined, and the two nearest pairs left over
	## get one more, so that there is a ring somewhere to stand in or stay out of.
	func _join() -> void:
		if places.size() < 2:
			return
		var inside: Array[int] = [0]
		while inside.size() < places.size():
			var best := Vector2i(-1, -1)
			var far := INF
			for a in inside:
				for b in places.size():
					if not inside.has(b) and places[a].distance_to(places[b]) < far:
						far = places[a].distance_to(places[b])
						best = Vector2i(a, b)
			lines.append(best)
			inside.append(best.y)
		for more in 2:
			var best := Vector2i(-1, -1)
			var far := 190.0
			for a in places.size():
				for b in range(a + 1, places.size()):
					if not lines.has(Vector2i(a, b)) and not lines.has(Vector2i(b, a)) and places[a].distance_to(places[b]) < far and not _crosses(a, b):
						far = places[a].distance_to(places[b])
						best = Vector2i(a, b)
			if best.x >= 0:
				lines.append(best)

	func _crosses(a: int, b: int) -> bool:
		for line in lines:
			if a in [line.x, line.y] or b in [line.x, line.y]:
				continue
			if Geometry2D.segment_intersects_segment(places[a], places[b], places[line.x], places[line.y]) != null:
				return true
		return false

	func live() -> bool:
		return t >= BugbeardLast.NET_FLIGHT + BugbeardLast.NET_WARN and t < BugbeardLast.NET_FLIGHT + BugbeardLast.NET_WARN + BugbeardLast.NET_SECONDS and not lines.is_empty()

	func standing(number: int) -> bool:
		return is_instance_valid(locusts[number]) and not locusts[number].beaten

	func nearest(to: Vector2) -> int:
		var best := -1
		for i in locusts.size():
			if standing(i) and not joined(i).is_empty() and (best < 0 or places[i].distance_to(to) < places[best].distance_to(to)):
				best = i
		return best

	func joined(number: int) -> Array[int]:
		var out: Array[int] = []
		for line in lines:
			if line.x == number:
				out.append(line.y)
			elif line.y == number:
				out.append(line.x)
		return out

	func beaten(number: int) -> void:
		for line in lines:
			if number in [line.x, line.y]:
				_sparks.append([places[line.x].lerp(places[line.y], 0.5), t])
		lines.assign(lines.filter(func(line: Vector2i) -> bool: return line.x != number and line.y != number))
		if lines.is_empty() and is_instance_valid(boss) and boss.beard == "thin":
			# The whole net is out: the beard has to look for its locusts.
			boss._beard_in = maxf(boss._beard_in, BugbeardBoss.THIN_AFTER_SCATTER)

	func step(delta: float) -> void:
		var end := BugbeardLast.NET_FLIGHT + BugbeardLast.NET_WARN + BugbeardLast.NET_SECONDS
		if t >= end + 0.5 or lines.is_empty() and t > 1.0 and _sparks.all(func(spark: Array) -> bool: return t - float(spark[1]) > 0.4):
			queue_free()
			return
		if t >= end:
			modulate.a = maxf(0.0, 1.0 - (t - end) / 0.5)
		for id: int in _held.keys():
			var entry: Dictionary = _held[id]
			entry["left"] = float(entry["left"]) - delta
			if not is_instance_valid(entry["body"]) or float(entry["left"]) <= 0.0 or BugbeardLast.slips(entry["body"]):
				_held.erase(id)
				continue
			(entry["body"] as Node2D).global_position = entry["at"]
		for id: int in _past.keys():
			_past[id] = float(_past[id]) - delta
			if _past[id] <= 0.0:
				_past.erase(id)
		if not live():
			return
		var world := boss._world() as TouchWorld
		for body in boss._hostiles():
			var id := body.get_instance_id()
			if _past.has(id) or BugbeardLast.slips(body) or not on_line(body.global_position):
				continue
			_past[id] = BugbeardLast.NET_LETS_PAST if body == world.controlled_actor() else BugbeardLast.NET_LETS_AI_PAST
			_held[id] = {"body": body, "at": body.global_position, "left": BugbeardLast.NET_HOLD}
			_sparks.append([body.global_position, t])
			body.take_damage(int(boss.definition.get("net_damage", 14)), body.global_position)
			GameAudio.play("hit", 200)

	func on_line(at: Vector2) -> bool:
		for line in lines:
			if Geometry2D.get_closest_point_to_segment(at, places[line.x], places[line.y]).distance_to(at) < BugbeardLast.NET_WIDTH:
				return true
		return false

	func holds(body: Node2D) -> bool:
		return _held.has(body.get_instance_id())

	func _draw() -> void:
		if t < BugbeardLast.NET_FLIGHT:
			return
		var burning := t >= BugbeardLast.NET_FLIGHT + BugbeardLast.NET_WARN
		for n in lines.size():
			var a := places[lines[n].x]
			var b := places[lines[n].y]
			var long := a.distance_to(b)
			var way := (b - a) / long
			if not burning:
				# The lines blink faster just before they catch.
				var soon := t > BugbeardLast.NET_FLIGHT + BugbeardLast.NET_WARN - 0.4
				if soon and int(t * 16.0) % 2:
					continue
				var d := 0.0
				while d < long:
					draw_line((a + way * d).round(), (a + way * minf(long, d + 5.0)).round(), BRIGHT if soon else DARK, 1.0)
					d += 9.0
				continue
			draw_line(a, b, Color(BRIGHT, 0.22), 9.0)
			var beat := int(t * 9.0)
			var step_at := 0
			var d := 0.0
			while d < long:
				var roll := absi((step_at * 73856093) ^ ((beat + n) * 19349663)) % 100
				var at := (a + way * d + way.orthogonal() * float(roll % 7 - 3)).round()
				var color := DARK if roll < 22 else PALE if roll < 40 else Color("0c2818") if roll < 50 else BRIGHT
				draw_rect(Rect2(at - Vector2(3, 2), Vector2(6 if roll % 2 else 5, 5)), color)
				d += 6.0
				step_at += 1
		for spark: Array in _sparks:
			var age := t - float(spark[1])
			if age > 0.4:
				continue
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0)
				draw_line(spark[0] + way * (4.0 + age * 24.0), spark[0] + way * (10.0 + age * 34.0), Color("ff5a4a") if i % 2 else PALE, 2.0)

## One locust of the net. One blow of anybody beats it.
class NetLocust extends Node2D:
	const GROUPS := ["damageable", "party_foe", "locust_swarm"]
	var net: Net
	var number := 0
	var beaten := false
	var _landed := false
	static var _art: Texture2D

	func _init() -> void:
		if _art == null:
			_art = load(PartyFight.LOCUST)

	func take_damage(amount: int, _source: Vector2 = Vector2.ZERO) -> void:
		if beaten or amount <= 0 or not _landed:
			return
		beaten = true
		for id: String in GROUPS:
			remove_from_group(id)
		GameAudio.play("hit", 200)
		if is_instance_valid(net):
			net.beaten(number)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.35)
		tween.tween_callback(queue_free)

	func _process(_delta: float) -> void:
		if not is_instance_valid(net):
			queue_free()
			return
		z_index = 100 + int(position.y)
		if not _landed and net.t >= BugbeardLast.NET_FLIGHT:
			_landed = true
			for id: String in GROUPS:
				add_to_group(id)
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(net):
			return
		var share := clampf(net.t / BugbeardLast.NET_FLIGHT, 0.0, 1.0)
		var at := (net._start - position).lerp(Vector2.ZERO, share) + Vector2(0, -sin(share * PI) * 50.0)
		if _landed:
			var ring := PackedVector2Array()
			for i in 21:
				ring.append((Vector2.from_angle(TAU * i / 20.0) * Vector2(13, 7.5)).round())
			draw_colored_polygon(ring, Color(Net.BRIGHT, 0.18))
			draw_polyline(ring, Net.BRIGHT, 1.0)
		var size := 0.62
		draw_set_transform((at + Vector2(0, -2)).round(), 0.0, Vector2.ONE * size)
		draw_texture(_art, -_art.get_size() / 2.0, Color.WHITE if int(net.t * 7.0 + number) % 5 else Color(0.6, 1.4, 0.6))
		draw_set_transform(Vector2.ZERO)

## BugBeard on his way along the lines: a green light runs from locust to locust, and a ring shows
## where he will come out. When a locust on the way is beaten he comes out where he is.
class Ride extends Trick:
	var net: Net
	var route: Array[int] = []
	var at := Vector2.ZERO
	## "", "there" or "out".
	var done := ""
	var _leg := 0
	var _start := Vector2.ZERO
	var _rise := 0.0
	var _trail := PackedVector2Array()

	func _init(by: BugbeardLast, over: Net, path: Array[int]) -> void:
		boss = by
		net = over
		route = path
		_start = by.global_position
		at = _start
		z_index = 940

	func step(delta: float) -> void:
		if done != "":
			return
		if t < BugbeardLast.RIDE_SINK:
			at = _start.lerp(net.places[route[0]] if is_instance_valid(net) else _start, t / BugbeardLast.RIDE_SINK)
			return
		if _leg >= route.size() - 1:
			_rise += delta
			if _rise >= BugbeardLast.RIDE_RISE:
				done = "there"
			return
		if not is_instance_valid(net) or not net.live() or not net.joined(route[_leg]).has(route[_leg + 1]):
			done = "out"
			return
		_trail.append(at)
		if _trail.size() > 12:
			_trail.remove_at(0)
		var to := net.places[route[_leg + 1]]
		at = at.move_toward(to, BugbeardLast.RIDE_SPEED * delta)
		if at.distance_to(to) < 1.0:
			_leg += 1

	func _draw() -> void:
		if is_instance_valid(net):
			var out := net.places[route[-1]]
			var beat := 14.0 + 3.0 * sin(t * 16.0)
			draw_set_transform(out, 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, beat, Color(BugbeardBoss.WARN, 0.3))
			draw_arc(Vector2.ZERO, beat, 0.0, TAU, 24, BugbeardBoss.WARN, 1.5)
			draw_set_transform(Vector2.ZERO)
		for i in _trail.size():
			var size := 3.0 + i * 0.6
			draw_rect(Rect2((_trail[i] - Vector2.ONE * size / 2.0).round(), Vector2.ONE * roundf(size)), Color(Net.BRIGHT, 0.2 + i * 0.05))
		draw_rect(Rect2((at - Vector2(7, 7)).round(), Vector2(14, 12)), Color(Net.PALE, 0.9))
		draw_rect(Rect2((at - Vector2(9, 4)).round(), Vector2(18, 6)), Color(Net.BRIGHT, 0.8))

## The whole beard and the swarm on the roof. PLAGUE_WARN seconds they come down, then everybody who
## is not in Opto's shield is bitten every PLAGUE_BITE seconds, through armor.
class Plague extends Trick:
	var _bite_in := 0.0
	var bites := 0

	func _init(by: BugbeardLast) -> void:
		boss = by
		z_index = 960

	func step(delta: float) -> void:
		if t < BugbeardLast.PLAGUE_WARN:
			return
		if t > BugbeardLast.PLAGUE_WARN + BugbeardLast.PLAGUE_SECONDS:
			modulate.a -= delta / 0.6
			if modulate.a <= 0.0:
				queue_free()
			return
		_bite_in -= delta
		if _bite_in > 0.0:
			return
		_bite_in = BugbeardLast.PLAGUE_BITE
		var amount := int(boss.definition.get("plague_damage", 12))
		for body in boss._hostiles():
			if OptoFighter.shielded(body):
				continue
			bites += 1
			if body is Player:
				(body as Player).take_damage(amount, body.global_position, true)
			else:
				body.take_damage(amount + (body as RaidSoldier).armor, body.global_position)

	func _draw() -> void:
		var thick := clampf(t / BugbeardLast.PLAGUE_WARN, 0.0, 1.0)
		var shield: OptoFighter.OptoShield
		var opto := boss._opto() as OptoFighter if is_instance_valid(boss) else null
		if opto != null and opto.shield_up():
			shield = opto.moving_shield
		var high := (1.0 - thick) * 70.0
		for i in 44:
			var a := i * 2.39996 + t * 0.25
			var at := boss.middle + Vector2(cos(a), sin(a)) * BugbeardLast.ROOF * sqrt((i + 1) / 44.0) + Vector2(0, -high)
			if shield != null and shield.covers(at):
				continue
			draw_circle(at.round(), 30.0, Color(0.13, 0.11, 0.15, 0.3 * thick))
		var count := int(1900.0 * thick)
		for i in count:
			var a := i * 2.39996 + t * (0.9 + 0.5 * sin(i))
			var far := sqrt(fmod(i * 0.618034, 1.0)) * 1.04
			var at := boss.middle + Vector2(cos(a), sin(a)) * BugbeardLast.ROOF * far + Vector2(sin(t * 7.0 + i) * 8.0, cos(t * 9.0 + i) * 6.0 - high)
			if shield != null and shield.covers(at + Vector2(0, 6)):
				continue
			at = at.round()
			draw_rect(Rect2(at, Vector2(4, 2) if i % 3 == 0 else Vector2(3, 1)), Color("2a2430") if i % 4 else Color("5a7a34"))
			if int(t * 18.0 + i) % 3 == 0:
				draw_rect(Rect2(at + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.88, 0.5, 0.85))
