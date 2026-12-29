class_name BugbeardBoss
extends SokolEnemy

## BugBeard on the roof of the great silo, against Donat alone (SiloRoof). He plays here: he laughs
## when he is hit, and the fight stops at escape_share of his health (`escaped`). BugbeardLast is the
## same man in the last battle, with the moves he has when he is angry.
##
## He has two powers: insects do what he tells them, and his glitch makes things bigger. His beard
## is a swarm of locusts, and it decides how he can be hit (`beard`):
##
## - "full": the locusts see every ordinary blow coming and tell him, so it misses.
##   Davor's Cut (DonatFighter.cutting) has no wind-up, so nobody can warn him of it. In a Ground
##   Trap he is told and cannot step aside, so everything hits.
## - "thin": half of them are away, so he is told of every second blow and the others hit.
## - "bare": the beard is away. Every blow hits, and he has no locusts to throw.
##
## His moves, each shown before it hits:
## - blows: BLOWS cutlass strokes one after another, each with a red half circle first.
## - smoke: he goes up in locusts. They fly to a place behind his target and thicken there for
##   SMOKE_LAND seconds; he steps out of them with half a beard and strikes once. The rest
##   is back after SMOKE_THIN seconds, and until then he cannot do it again.
## - swarm: he throws part of the beard (Stream). It turns after his target for STREAM_SECONDS, eats
##   a crate it runs into (group CRATES), breaks up on Opto's shield and on a Ground Wall, flies past
##   somebody who is evading, and two blows scatter it. The beard is thin until the locusts are back, and longer if they were scattered.
## - grow: he throws one small locust and his glitch enlarges it in the air (Grown). A ring shows
##   where it comes down; it hits there and stays as a locust of the usual size. At most MAX_GROWN
##   of them are up at once.

## The first time a few blows in a row have missed him.
signal puzzled

const ART := "res://assets/art/bugbeard/bugbeard_%s.png"
const CRATES := "silo_crate"
const GREEN := Color("8cd65a")
const WARN := Color(1.0, 0.3, 0.3, 0.6)
const ATTACK_EVERY := Vector2(1.5, 2.3)
const SWORD_REACH := 40.0
const BLOWS := 3
const BLOW_WARN := 0.48
const BLOW_GAP := 0.26
const BLOW_STEP := 11.0
const SMOKE_FLY := 0.65
const SMOKE_LAND := 0.5
const SMOKE_BEHIND := 28.0
const SMOKE_THIN := 4.5
const STREAM_SECONDS := 5.0
const STREAM_SPEED := 106.0
const STREAM_TURN := 2.0
const STREAM_BITES := 3
const THIN_AFTER_SCATTER := 7.0
const GROW_FLIGHT := 1.1
const GROW_RADIUS := 20.0
const THIN_AFTER_GROW := 3.0
const MAX_GROWN := 2
const STEP_EVERY := 0.6
const STEP := 18.0
const MISSES_BEFORE_HINT := 3
const LAUGHS := ["HA! That one stung!", "HAHAHA! Again!", "Oh, GOOD one, lad!", "That's my Donat!", "HA! Right in the ribs!"]
const MISSED := ["They saw that!", "Too slow, lad!", "A little bird told me. Well, a bug.", "Left! No, my left!"]

## "full", "thin" or "bare".
var beard := "full"
## The move he is in ("" between moves).
var attack := ""
var misses := 0
## With a thin beard: the next blow gets through.
var _unseen := false
## The other half of the beard is still on its way back from the smoke.
var _smoked := false
var _beard_in := 0.0
var _attack_in := 1.2
var _warn_left := 0.0
var _gap_left := 0.0
var _blows_left := 0
## How many strokes this row of blows has, and the reach of the one that comes now.
var _strokes := 1
var _reach := SWORD_REACH
var _facing := Vector2.LEFT
var _warning: SlashArc
var _smoke: Smoke
var _step_wait := 0.0
var _word_wait := 0.0
var _hinted := false
var _t := 0.0
var _last := ""

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.75
	_label.position.y = -50.0

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if health <= 0 or has_escaped or amount <= 0 or not visible:
		return
	if beard != "bare" and not DonatFighter.cutting and not GroundGlitch.trapped(self):
		var hits := beard == "thin" and _unseen
		_unseen = not _unseen
		if not hits:
			_miss(source_position)
			return
	super.take_damage(amount, source_position)
	_say(LAUGHS)

## The locusts have told him: the blow goes past, and he steps aside when his hands are free.
func _miss(from: Vector2) -> void:
	misses += 1
	GlitchFx.afterimage(_sprite, Color(GREEN, 0.6))
	if attack == "" and _step_wait <= 0.0:
		_step_wait = STEP_EVERY
		var away := (global_position - from).normalized() if global_position.distance_to(from) > 1.0 else Vector2.RIGHT
		var side := away.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
		for way: Vector2 in [side, -side, away]:
			if _free(global_position + way * STEP):
				global_position += way * STEP
				break
	_say(MISSED)
	if misses >= MISSES_BEFORE_HINT and not _hinted:
		_hinted = true
		puzzled.emit()

## His hat is high, so his words start above his name.
func shout(text: String) -> void:
	super.shout(text)
	_shout.position.y = -64.0

func _say(words: Array) -> void:
	if _word_wait <= 0.0:
		_word_wait = 1.8
		shout(words[_rng.randi() % words.size()])

func _physics_process(delta: float) -> void:
	z_index = 100 + int(global_position.y)
	if health <= 0 or has_escaped:
		velocity = Vector2.ZERO
		return
	_t += delta
	_step_wait = maxf(0.0, _step_wait - delta)
	_word_wait = maxf(0.0, _word_wait - delta)
	_step_beard(delta)
	var target := _target()
	if target == null:
		velocity = Vector2.ZERO
		return
	match attack:
		"blows": _step_blows(delta, target)
		"smoke": _step_smoke(delta, target)
		_: _walk(delta, target)

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

func _walk(delta: float, target: Node2D) -> void:
	_attack_in -= delta
	_ground_repath_timer = maxf(0.0, _ground_repath_timer - delta)
	_label.visible = true
	if _attack_in <= 0.0:
		begin_attack(_choose(target), target)
		return
	var far := global_position.distance_to(target.global_position)
	var speed := float(definition.get("speed", 50.0))
	if far > SWORD_REACH * 0.75:
		_move_toward(target.global_position, speed * _pace())
	else:
		velocity = Vector2.ZERO
	_sprite.flip_h = target.global_position.x > global_position.x

## The share of his speed he walks at: without the beard he is out of breath.
func _pace() -> float:
	return 0.6 if beard == "bare" else 1.0

func _choose(target: Node2D) -> String:
	var far := global_position.distance_to(target.global_position)
	if beard == "bare":
		return "blows" if far < SWORD_REACH + 14.0 else ""
	var picks: Array[String] = []
	if not _smoked:
		picks.append("smoke")
	if far < SWORD_REACH + 10.0:
		picks.append_array(["blows", "blows"])
	if beard == "full":
		picks.append("swarm")
		if grown_up() < MAX_GROWN:
			picks.append("grow")
	# Not the same trick twice running, unless it is the only one.
	var fresh := picks.filter(func(id: String) -> bool: return id != _last)
	if not fresh.is_empty():
		picks.assign(fresh)
	return picks[_rng.randi() % picks.size()] if not picks.is_empty() else ""

## Starts `which` (blows, smoke, swarm or grow) against `target`. "" only waits a little.
func begin_attack(which: String, target: Node2D) -> void:
	velocity = Vector2.ZERO
	_attack_in = _rng.randf_range(ATTACK_EVERY.x, ATTACK_EVERY.y)
	if which == "":
		_attack_in = 0.3
		return
	_last = which
	match which:
		"blows":
			_start_blows(BLOWS if beard != "bare" else 1, target)
		"smoke":
			attack = "smoke"
			shout("Now you see me!")
			_smoke = _fx(Smoke.new(self, global_position, _behind(target)))
			_vanish(true)
			GameAudio.play("swing")
		"swarm":
			shout("Fetch him, my darlings!")
			_set_beard("thin", STREAM_SECONDS)
			_fx(Stream.new(self, global_position + Vector2(0, -4), (target.global_position - global_position).angle()))
			GameAudio.play("swing")
		"grow":
			shout("Grow, my little one!")
			_set_beard("thin", THIN_AFTER_GROW)
			_fx(Grown.new(self, global_position, _walkable_or(target.global_position)))
			GameAudio.play("swing")

# ---------- the cutlass ----------

func _start_blows(count: int, target: Node2D) -> void:
	attack = "blows"
	_strokes = count
	_blows_left = count
	_gap_left = 0.0
	_warn_blow(target)

## The reach of stroke `number` (from 0) of a row of `count`, and how long it is shown.
func _stroke_reach(_number: int, _count: int) -> float:
	return SWORD_REACH

func _stroke_warning() -> float:
	return BLOW_WARN

func _warn_blow(target: Node2D) -> void:
	_facing = (target.global_position - global_position).normalized() if global_position.distance_to(target.global_position) > 1.0 else Vector2.LEFT
	_sprite.flip_h = _facing.x > 0.0
	_warn_left = _stroke_warning()
	_reach = _stroke_reach(_strokes - _blows_left, _strokes)
	_clear_warning()
	_warning = SlashArc.warn(get_parent(), global_position, _facing, _reach)

func _step_blows(delta: float, target: Node2D) -> void:
	velocity = Vector2.ZERO
	if _gap_left > 0.0:
		_gap_left -= delta
		if _gap_left <= 0.0:
			# One step after him before the next stroke.
			var step := global_position.move_toward(target.global_position, BLOW_STEP)
			if _free(step) and step.distance_to(target.global_position) > 16.0:
				global_position = step
			_warn_blow(target)
		return
	_warn_left -= delta
	if _warn_left > 0.0:
		return
	_clear_warning()
	SlashArc.swing(get_parent(), global_position, _facing, _reach, _blows_left % 2 == 0)
	GameAudio.play("swing")
	for node in _hostiles():
		if SlashArc.hits(global_position, _facing, _reach, node.global_position, 2.0):
			node.take_damage(int(definition.get("damage", 22)), global_position)
	_blows_left -= 1
	if _blows_left > 0:
		_gap_left = BLOW_GAP
	else:
		attack = ""

func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null

# ---------- the beard ----------

func _set_beard(state: String, seconds: float = 0.0) -> void:
	if beard != state:
		_unseen = true
	beard = state
	_beard_in = seconds
	_smoked = false

func _step_beard(delta: float) -> void:
	if beard != "full":
		_beard_in -= delta
		if _beard_in <= 0.0:
			_set_beard("full")
			GlitchFx.afterimage(_sprite, Color(GREEN, 0.6))
			shout("There you are, my darlings!")
	var picture := beard if beard != "full" else ("full_1" if int(_t * 4.0) % 2 == 0 else "full_2")
	_sprite.texture = load(ART % picture)
	queue_redraw()

## The locusts that will not sit still in the beard.
func _draw() -> void:
	if beard == "bare":
		return
	for i in (9 if beard == "full" else 4):
		var a := _t * (2.0 + 0.3 * i) + i * 2.1
		var at := (Vector2(cos(a) * (9.0 + i % 4), -17.0 + sin(a * 1.3) * 9.0)).round()
		draw_rect(Rect2(at, Vector2(2, 1)), Color("2a2430"))
		if int(_t * 18.0 + i) % 2:
			draw_rect(Rect2(at + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.88, 0.5, 0.85))

# ---------- the smoke ----------

func _vanish(gone: bool) -> void:
	visible = not gone
	collision_layer = 0 if gone else ArenaTeams.TEAM_LAYERS[1]

func _step_smoke(_delta: float, target: Node2D) -> void:
	velocity = Vector2.ZERO
	if not is_instance_valid(_smoke):
		appear()
		return
	if _smoke.t < SMOKE_FLY:
		_smoke.to = _behind(target)
	elif _smoke.t >= SMOKE_FLY + SMOKE_LAND:
		global_position = _smoke.to
		_smoke.over = true
		_smoke = null
		appear()
		_set_beard("thin", SMOKE_THIN)
		_smoked = true
		shout("BOO! ...Hey! Where's the other half of you?")
		_start_blows(1, target)

func appear() -> void:
	_vanish(false)
	if attack == "smoke":
		attack = ""

## The far side of `target`, or the next best free place round them.
func _behind(target: Node2D) -> Vector2:
	var from := target.global_position - global_position
	var way := from.normalized() if from.length() > 1.0 else Vector2.RIGHT
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:
		var spot := target.global_position + way.rotated(turn) * SMOKE_BEHIND
		if _free(spot):
			return spot
	return _walkable_or(target.global_position)

# ---------- shared ----------

## His enlarged locusts still up.
func grown_up() -> int:
	var world := _world()
	var count := 0
	if world is TouchWorld:
		for foe in (world as TouchWorld).fight.foes:
			if is_instance_valid(foe) and foe != self and foe.health > 0 and not foe.is_queued_for_deletion():
				count += 1
	return count

## Stops whatever he is doing, for the end of the fight: he stands where he is and his things are gone.
func stop() -> void:
	_clear_warning()
	attack = ""
	_vanish(false)
	velocity = Vector2.ZERO
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			if node.get("boss") == self:
				node.queue_free()

func seconds_until_hit(target: Node2D) -> float:
	var soonest := INF
	if attack == "blows" and _gap_left <= 0.0 and SlashArc.hits(global_position, _facing, _reach, target.global_position, 2.0):
		soonest = _warn_left
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			if node is Grown and (node as Grown).boss == self and (node as Grown).to.distance_to(target.global_position) <= GROW_RADIUS:
				soonest = minf(soonest, GROW_FLIGHT - (node as Grown).t)
	return soonest

## Puts something of his into the world. It moves right after him, in his team's turn: only then is
## Opto's shield in the group that OptoFighter.shielded asks (ArenaTeams).
func _fx(node: Node2D) -> Node2D:
	node.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(node)
	node.process_physics_priority = process_physics_priority + 1
	return node

func _world() -> GameWorld:
	return get_tree().get_first_node_in_group("game_world") as GameWorld if is_inside_tree() else null

func _free(at: Vector2) -> bool:
	var world := _world()
	if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(at):
		return false
	for crate: Node2D in get_tree().get_nodes_in_group(CRATES):
		if not crate.is_queued_for_deletion() and crate.global_position.distance_to(at) < 15.0:
			return false
	return true

func _walkable_or(at: Vector2) -> Vector2:
	var world := _world()
	if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(at):
		return at
	var spot := world.tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

## `count` locusts milling about in an oval round the middle of `on`, as pixels.
static func draw_locusts(on: Node2D, middle: Vector2, spread: Vector2, count: int, t: float) -> void:
	for i in count:
		var a := i * 2.39996
		var far := sqrt(float(i + 1) / count)
		var at := middle + Vector2(cos(a + t * (2.2 + sin(i))) * spread.x * far, sin(a * 1.3 + t * (2.6 + cos(i))) * spread.y * far)
		at = at.round()
		on.draw_rect(Rect2(at, Vector2(3, 1) if i % 3 == 0 else Vector2(2, 1)), Color("2a2430"))
		if int(t * 18.0 + i) % 2:
			on.draw_rect(Rect2(at + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.88, 0.5, 0.85))

## The beard on its way to where he will step out of it.
class Smoke extends Node2D:
	var boss: BugbeardBoss
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var t := 0.0
	var over := false

	func _init(by: BugbeardBoss, start: Vector2, goal: Vector2) -> void:
		boss = by
		from = start
		to = goal
		z_index = 940

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		t += delta
		if over:
			modulate.a -= delta / 0.8
			if modulate.a <= 0.0:
				queue_free()
		queue_redraw()

	func _draw() -> void:
		var landed := clampf((t - BugbeardBoss.SMOKE_FLY) / BugbeardBoss.SMOKE_LAND, 0.0, 1.0)
		if over:
			# Up and away over the edge; they come back when they feel like it.
			BugbeardBoss.draw_locusts(self, to + Vector2(0, -26 - (1.0 - modulate.a) * 60.0), Vector2(30, 20), 70, t)
			return
		# The place he will stand: a shadow that gets darker.
		draw_set_transform(to, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, 14.0, Color(0.1, 0.08, 0.14, 0.15 + 0.3 * landed))
		draw_set_transform(Vector2.ZERO)
		var way := clampf(t / BugbeardBoss.SMOKE_FLY, 0.0, 1.0)
		var side := (to - from).orthogonal().normalized() * 34.0
		for i in 5:
			var share := clampf(way * 1.35 - i * 0.09, 0.0, 1.0)
			var at := from.lerp(to, share) + side * sin(share * PI)
			draw_circle(at + Vector2(0, -14), 14.0 - 3.0 * landed, Color(0.12, 0.1, 0.14, 0.22))
			BugbeardBoss.draw_locusts(self, at + Vector2(0, -14), Vector2(14, 14) * (1.0 - 0.25 * landed), 40, t + i)

## The part of the beard he throws. "locust_swarm" and "party_foe" let every blow of the party hit it.
class Stream extends Node2D:
	var boss: BugbeardBoss
	var angle := 0.0
	var left := BugbeardBoss.STREAM_SECONDS
	var health := 2
	var bites := 0
	var gone := false
	var _bite_wait := 0.35
	var _t := 0.0
	var _trail := PackedVector2Array()

	func _init(by: BugbeardBoss, start: Vector2, aim: float) -> void:
		boss = by
		position = start
		angle = aim
		for id in ["damageable", "party_foe", "locust_swarm"]:
			add_to_group(id)

	func take_damage(amount: int, _source: Vector2 = Vector2.ZERO) -> void:
		if gone or amount <= 0:
			return
		health -= 1
		GameAudio.play("hit", 200)
		if health <= 0:
			if is_instance_valid(boss) and boss.beard == "thin":
				boss._beard_in = maxf(boss._beard_in, BugbeardBoss.THIN_AFTER_SCATTER)
			_scatter()

	func _scatter() -> void:
		gone = true
		for id in ["damageable", "party_foe", "locust_swarm"]:
			remove_from_group(id)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.5)
		tween.tween_callback(queue_free)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		_t += delta
		z_index = 104 + int(global_position.y)
		queue_redraw()
		if gone:
			return
		left -= delta
		_bite_wait -= delta
		var target := boss._target()
		if left <= 0.0 or target == null or bites >= BugbeardBoss.STREAM_BITES:
			_scatter()
			return
		angle = rotate_toward(angle, (target.global_position - global_position).angle(), BugbeardBoss.STREAM_TURN * delta)
		_trail.append(global_position)
		if _trail.size() > 34:
			_trail.remove_at(0)
		global_position += Vector2.from_angle(angle) * BugbeardBoss.STREAM_SPEED * delta
		if LocustShip.sheltered(get_tree(), global_position):
			_scatter()
			return
		for crate: Node2D in get_tree().get_nodes_in_group(BugbeardBoss.CRATES):
			if not crate.is_queued_for_deletion() and crate.global_position.distance_to(global_position) < 15.0:
				crate.call("eaten")
				_scatter()
				return
		if _bite_wait <= 0.0 and global_position.distance_to(target.global_position) < 14.0:
			_bite_wait = 0.7
			if target.has_method("evading") and target.call("evading"):
				return
			bites += 1
			target.take_damage(int(boss.definition.get("swarm_damage", 14)), global_position)

	func _draw() -> void:
		var spread := 1.0 if not gone else 2.2
		for i in range(4, 0, -1):
			var back := _trail.size() - i * 8
			if back >= 0:
				BugbeardBoss.draw_locusts(self, _trail[back] - global_position + Vector2(0, -8), Vector2(11 - i, 8 - i) * spread, 18 - i * 2, _t + i)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, 11.0, Color(0.1, 0.08, 0.14, 0.3))
		draw_set_transform(Vector2.ZERO)
		BugbeardBoss.draw_locusts(self, Vector2(0, -8), Vector2(14, 10) * spread, 34 if health > 1 else 18, _t)

## One small locust, thrown, and enlarged by his glitch on the way.
class Grown extends Node2D:
	var boss: BugbeardBoss
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var t := 0.0
	var _ring: Node2D
	static var _locust: Texture2D

	func _init(by: BugbeardBoss, start: Vector2, goal: Vector2) -> void:
		boss = by
		from = start
		to = goal
		z_index = 945
		if _locust == null:
			_locust = load(PartyFight.LOCUST)

	func _ready() -> void:
		_ring = FlagshipAdmin.Ring.new(to, BugbeardBoss.GROW_RADIUS, BugbeardBoss.WARN, boss)
		get_parent().add_child.call_deferred(_ring)

	func _exit_tree() -> void:
		if is_instance_valid(_ring):
			_ring.queue_free()

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		t += delta
		queue_redraw()
		if t < BugbeardBoss.GROW_FLIGHT:
			return
		for node in boss._hostiles():
			if node.global_position.distance_to(to) <= BugbeardBoss.GROW_RADIUS:
				node.take_damage(int(boss.definition.get("grown_damage", 20)), to)
		GameAudio.play("hit", 200)
		var world := boss._world()
		if world is TouchWorld:
			(world as TouchWorld).fight.add_foe("silo_locust", PartyFight.LOCUST, to)
		queue_free()

	## It jumps a size at a time, with two green copies at each jump, as his glitch takes hold.
	func _draw() -> void:
		var share := clampf(t / BugbeardBoss.GROW_FLIGHT, 0.0, 1.0)
		var size := 0.2 + 0.4 * floorf(share * 5.0)
		var at := from.lerp(to, share) + Vector2(0, -14.0 * (1.0 - share) - sin(share * PI) * 44.0 - 6.0)
		var fresh := fmod(share * 5.0, 1.0) < 0.5
		var middle := -_locust.get_size() / 2.0
		if fresh:
			for side: float in [-1.0, 1.0]:
				draw_set_transform((at + Vector2(side * 3.0, 0)).round(), 0.0, Vector2.ONE * size)
				draw_texture(_locust, middle, Color(BugbeardBoss.GREEN, 0.55))
		draw_set_transform(at.round(), 0.0, Vector2.ONE * size)
		draw_texture(_locust, middle)
		draw_set_transform(Vector2.ZERO)
