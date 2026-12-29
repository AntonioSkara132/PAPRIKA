class_name LocustShip
extends Node2D

## BugBeard's ship awake on the quay of Touch (ShipQuay): an iron locust, 330 pixels long, seen from
## above. It is a machine with no health of its own; the deckhands inside work its levers. It stands on six legs and falls when
## KNEES_TO_BREAK knees are broken.
##
## It hunts by sound: its feelers point at whoever makes the most noise by moving, and it goes for them.
##
## - stamp: a foot comes up and follows its target, then a red ring stays where it will come down.
##   A Ground Trap under it, as it lands or while it is still stuck in the paving, holds the foot
##   for HELD_SECONDS. After the first broken knee the ship defends a held foot: another foot comes
##   down on whoever is near it. A foot that is only standing feels the ground move and steps out of the trap.
## - hammered: Opto's Hammer breaks the knee of a held foot after KNEE_BLOWS blows, more for each
##   knee. Blows already struck stay if the foot gets free. Any other foot lifts away first.
## - bite: a red half circle before the jaws, for people in front of the head.
## - gust: the sails beat and push everybody away. A Ground Wall or Opto's shield gives shelter.
## - hatch: small locusts fly out and BugBeard's glitch enlarges them (BigLocust).
## - jump: after a broken knee, or when nobody is within reach for BORED_SECONDS, it jumps to another
##   of its places. Its shadow shows where, and it lands on whoever stays there.
##
## The legs are drawn here, in the ship's own directions: head left, or right when `dir` is -1.

signal knee_broken(count: int)
signal foot_held
signal foot_lifted_away
signal crashed

const ART := "res://assets/art/touch/props/ship_%s.png"
const STEP_OUT := "step_out"
const WARN := Color(1.0, 0.3, 0.3, 0.75)
## The rings of the locusts are yellow: only the red ones are feet, which a trap can hold.
const WARN_LOCUST := Color(1.0, 0.8, 0.25, 0.75)
const GLOW := Color("78e260")
const INK := Color("1c1730")
const PLATE := Color("606c34")
const PLATE_L := Color("88964a")
const BRASS := Color("b08038")
const KNEES_TO_BREAK := 3
const KNEE_BLOWS := [3, 5, 7]
## Hip and foot of the front, middle and rear leg on the lower side, from the ship's middle.
const HIPS: Array[Vector2] = [Vector2(-61, 24), Vector2(-15, 26), Vector2(39, 24)]
const HOMES: Array[Vector2] = [Vector2(-103, 88), Vector2(-27, 98), Vector2(47, 104)]
const HULL := Rect2(-132, -30, 275, 60)
const HATCH := Vector2(16, 0)
const LAMP := Rect2(-94, -5, 7, 11)
const FIRST_STAMP_IN := 3.5
## Time to fight what came out of the hatch before the feet join in.
const REST_AFTER_JUMP := 4.0
const JAWS := Vector2(-138, 0)
const REACH := 176.0
const FOLLOW_SECONDS := 0.45
const RING_SECONDS := 0.55
const FALL_SECONDS := 0.12
const PLANTED_SECONDS := 1.1
const HELD_SECONDS := 4.5
## How long after a foot is caught the ship stamps near it.
const DEFEND_SECONDS := 1.2
const FOOT_RADIUS := 24.0
const KNEE_REACH := 38.0
const BITE_WARN := 0.55
const BITE_REACH := 46.0
const GUST_WARN := 0.8
const GUST_SECONDS := 1.1
const GUST_PUSH := 130.0
const GUST_EVERY := 10.0
const JUMP_UP := 0.55
const JUMP_AIR := 1.0
const JUMP_DOWN := 0.3
const BORED_SECONDS := 6.0
const LONELY_SECONDS := 6.0
const WAVES := [["touch_jumper", "touch_jumper", "touch_spitter"], ["touch_shellback", "touch_spitter", "touch_jumper", "touch_jumper"], ["touch_shellback", "touch_jumper", "touch_spitter", "touch_jumper"]]
const SHOUTS := ["Grow, my darlings!", "BIGGER! Get BIGGER!", "Out you come! Dinner's walking about!"]

class Leg:
	var index := 0
	var hip := Vector2.ZERO
	var home := Vector2.ZERO
	## In world coordinates, on the ground; `lift` is how high it is over that.
	var foot := Vector2.ZERO
	var lift := 0.0
	## "rest", "aim", "fall", "planted", "held", "back" or "broken".
	var mode := "rest"
	var t := 0.0
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var from_lift := 0.0
	var trap: GroundGlitch
	## Hammer blows its knee has taken.
	var blows := 0

	func set_mode(what: String) -> void:
		mode = what
		t = 0.0
		from = foot
		from_lift = lift

var world: TouchWorld
var legs: Array[Leg] = []
var dir := 1.0
## "asleep", "stand", "up", "air", "down" or "crashed".
var state := "asleep"
var state_t := 0.0
var height := 0.0
var broken := 0
var spots: Array[Vector2] = []
var spot := 0
var target: Node2D
## What it is doing while it stands: "", "stamp", "bite" or "gust".
var action := ""
var eyes := 0.0
var red := 0.0
var rng := RandomNumberGenerator.new()
var _action_t := 0.0
var _next_in := 1.6
var _gust_in := 8.0
var _stamps_left := 0
var _leg: Leg
var _last_leg := -1
var _ring: Node2D
var _bite: SlashArc
var _noise: Dictionary = {}
var _seen_at: Dictionary = {}
var _bored := 0.0
var _lonely := 0.0
var _spawned := 0
var _goal := 0
var _falling := false
var _solid := false
var _body: StaticBody2D
var _t := 0.0
var _art: Node2D
var _hull: Sprite2D
var _wings: Sprite2D
var _legs_layer: Layer
## Held here because a texture loaded inside a draw call is freed before the picture is shown.
var _foot_art: Texture2D = load(ART % "foot")
var _knee_art: Texture2D = load(ART % "knee")
var _broken_art: Texture2D = load(ART % "knee_broken")
var _top: Layer
var _ground: Layer

## A part of the ship with its own depth, drawn by one of the ship's functions.
class Layer extends Node2D:
	var draws: Callable
	func _draw() -> void:
		draws.call(self)

## A ring on the ground that the bodies the player is not in step out of.
class Danger extends FlagshipAdmin.Ring:
	var danger_radius := 0.0
	func _ready() -> void:
		danger_radius = radius
		add_to_group(LocustShip.STEP_OUT)
		add_to_group(FlagshipAdmin.FX_GROUP)

func setup(touch: TouchWorld, places: Array[Vector2], knees: int) -> void:
	world = touch
	name = "LocustShip"
	spots = places
	position = spots[0]
	rng.randomize()
	_ground = _layer(_draw_ground, 58)
	_art = Node2D.new()
	add_child(_art)
	_legs_layer = _layer(_draw_legs, 3100, _art)
	_wings = _picture("wings", 3110)
	_hull = _picture("hull", 3120)
	_top = _layer(_draw_top, 3130, _art)
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var leg := Leg.new()
		leg.index = i
		leg.hip = HIPS[i % 3] * Vector2(1, side)
		leg.home = HOMES[i % 3] * Vector2(1, side)
		leg.foot = place(leg.home)
		legs.append(leg)
	# Knees broken before the fight was started again stay broken.
	for i in knees:
		_break(legs[[1, 5, 0][i]])
	add_to_group("hammer_breaks")
	_set_solid(true)

func _layer(draws: Callable, depth: int, holder: Node = self) -> Layer:
	var layer := Layer.new()
	layer.draws = draws
	layer.z_as_relative = false
	layer.z_index = depth
	holder.add_child(layer)
	return layer

func _picture(id: String, depth: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART % id)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_as_relative = false
	sprite.z_index = depth
	_art.add_child(sprite)
	return sprite

# ---------- places ----------

## A place given in the ship's own directions, in the world, and back.
func place(at: Vector2) -> Vector2:
	return position + Vector2(at.x * dir, at.y)

func own(at: Vector2) -> Vector2:
	return (at - position) * Vector2(dir, 1)

func hull_rect(where: Vector2 = position, way: float = dir) -> Rect2:
	var left := HULL.position.x if way > 0.0 else -HULL.end.x
	return Rect2(where + Vector2(left, HULL.position.y), HULL.size)

func knee_of(leg: Leg) -> Vector2:
	var foot := own(leg.foot) + Vector2(0, -leg.lift)
	var middle := leg.hip.lerp(foot, 0.5)
	# The knee bends outwards, less the further the leg is stretched.
	var bend := maxf(4.0, 22.0 - leg.hip.distance_to(foot) * 0.1)
	return middle + Vector2(0, signf(leg.hip.y) * bend)

## The MC and Opto, where they are standing and can be hit.
static func members(tree: SceneTree) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var touch := tree.get_first_node_in_group("game_world") as TouchWorld
	if touch == null:
		return out
	for body: Node2D in [touch.player, touch.party_donat, touch.party_opto]:
		if is_instance_valid(body) and body.visible and not body.has_meta("away_layer") and not (body is RaidSoldier and (body as RaidSoldier).down):
			out.append(body)
	return out

static func frozen(tree: SceneTree) -> bool:
	var touch := tree.get_first_node_in_group("game_world") as TouchWorld
	return touch == null or tree.paused or touch._scene_on or not touch.fight.running() or touch.fight._held

## True where Opto's shield or a Ground Wall keeps things out. In a fight a bubble is in its group only
## while the other team moves (ArenaTeams), so the fight's own list of bubbles counts as well.
static func sheltered(tree: SceneTree, at: Vector2) -> bool:
	var touch := tree.get_first_node_in_group("game_world") as TouchWorld
	var shields: Array = tree.get_nodes_in_group("opto_shield")
	if touch != null:
		shields += touch.teams.shields.filter(func(shield: Variant) -> bool: return is_instance_valid(shield))
	for shield in shields:
		if shield is OptoFighter.OptoShield and (shield as OptoFighter.OptoShield).covers(at):
			return true
	for wall in tree.get_nodes_in_group("ground_wall"):
		if (wall as GroundGlitch).wall_rect().grow(3.0).has_point(at):
			return true
	return false

# ---------- every step ----------

## It gets up; the fight starts later, with start().
func wake() -> void:
	state = "stand"
	world.shake_camera(1.2, 2.0)
	GameAudio.play("engine")
	var tween := create_tween()
	tween.tween_property(self, "eyes", 1.0, 0.7)
	tween.parallel().tween_property(self, "height", 6.0, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func start() -> void:
	state = "stand"
	eyes = 1.0
	height = 6.0
	_next_in = FIRST_STAMP_IN
	_open_hatch()

func _physics_process(delta: float) -> void:
	_t += delta
	if state in ["asleep", "crashed"] or LocustShip.frozen(get_tree()):
		return
	_listen(delta)
	_step_party_out(delta)
	state_t += delta
	for leg in legs:
		_step_leg(leg, delta)
	match state:
		"stand": _step_stand(delta)
		"up", "air", "down": _step_jump()

func _process(_delta: float) -> void:
	_art.position.y = -height
	_art.scale.x = dir
	var covered := false
	for body in LocustShip.members(get_tree()):
		var at := own(body.global_position)
		covered = covered or at.x > -40.0 and at.x < 165.0 and absf(at.y) < 66.0
	_wings.modulate.a = move_toward(_wings.modulate.a, 0.35 if covered and state == "stand" else 1.0, _delta * 4.0)
	_wings.scale.y = 1.0
	if action == "gust":
		_wings.scale.y = 1.25 + 0.3 * sin(_t * (12.0 if _action_t < GUST_WARN else 34.0))
	for layer in [_ground, _legs_layer, _top]:
		layer.queue_redraw()

## Who it hears best. The body the player is in counts double, so that the feelers follow the player
## when both are running.
func _listen(delta: float) -> void:
	var best := -1.0
	target = null
	for body in LocustShip.members(get_tree()):
		var id := body.get_instance_id()
		var speed: float = (body.global_position - Vector2(_seen_at.get(id, body.global_position))).length() / maxf(delta, 0.001)
		_seen_at[id] = body.global_position
		_noise[id] = lerpf(float(_noise.get(id, 0.0)), minf(speed, 140.0), minf(1.0, delta * 2.0))
		var loud: float = (float(_noise[id]) + 12.0) * (2.0 if body == world.controlled_actor() else 1.0) - body.global_position.distance_to(position) * 0.05
		if target == null or loud > best:
			best = loud
			target = body

func held_leg() -> Leg:
	for leg in legs:
		if leg.mode == "held":
			return leg
	return null

func _step_stand(delta: float) -> void:
	_action_t += delta
	_gust_in -= delta
	red = move_toward(red, 1.0 if action == "stamp" and _leg != null and _leg.mode == "aim" else 0.0, delta * 5.0)
	_step_lonely(delta)
	match action:
		"stamp":
			_step_stamp()
			return
		"bite":
			_step_bite()
			return
		"gust":
			_step_gust(delta)
			return
	if target == null:
		return
	_next_in -= delta
	_bored = _bored + delta if _leg_for(target.global_position) == null else 0.0
	if _next_in > 0.0:
		return
	if _in_front(target.global_position):
		_begin_bite()
	elif held_leg() != null:
		_defend(held_leg())
	elif _bored > BORED_SECONDS:
		jump()
	elif _gust_in <= 0.0 and target.global_position.distance_to(position) < 230.0:
		_begin_gust()
	elif _leg_for(target.global_position) != null:
		_stamps_left = broken + 1
		_begin_stamp()

func _rest(seconds: float = -1.0) -> void:
	action = ""
	_next_in = float(GameData.enemy("touch_ship")["attack_cooldown"]) if seconds < 0.0 else seconds

## Another foot comes down on whoever is near the held one. The ship can hear Opto lift the Hammer.
func _defend(held: Leg) -> void:
	if broken == 0:
		return
	for body in LocustShip.members(get_tree()):
		if body.global_position.distance_to(held.foot) < 70.0 and _leg_for(body.global_position) != null:
			target = body
			_stamps_left = 1
			_begin_stamp()
			return

## Nothing left to fight for a while: one more from the hatch.
func _step_lonely(delta: float) -> void:
	_lonely = _lonely + delta if world.fight.standing() == 0 else 0.0
	if _lonely > LONELY_SECONDS:
		_lonely = 0.0
		_spawn("touch_jumper", 0)

# ---------- the legs ----------

## The whole leg nearest to `at` that reaches it, not the same one twice running if there is another.
func _leg_for(at: Vector2) -> Leg:
	var best: Leg
	var best_far := INF
	for leg in legs:
		if leg.mode != "rest":
			continue
		var far := place(leg.hip).distance_to(at)
		if far > REACH:
			continue
		if leg.index == _last_leg:
			far += 60.0
		if far < best_far:
			best = leg
			best_far = far
	return best

func _begin_stamp() -> void:
	_leg = _leg_for(target.global_position) if target != null else null
	if _leg == null:
		_rest()
		return
	action = "stamp"
	_action_t = 0.0
	_last_leg = _leg.index
	_leg.set_mode("aim")
	_leg.to = _leg.foot
	GameAudio.play("chain", 200)

func _step_stamp() -> void:
	if _leg.mode != "aim":
		return
	if _leg.t < FOLLOW_SECONDS and target != null:
		_leg.to = _reachable(_leg, target.global_position)
	elif not is_instance_valid(_ring):
		_ring = Danger.new(_leg.to, FOOT_RADIUS, WARN, self)
		get_parent().add_child(_ring)
	if _leg.t >= FOLLOW_SECONDS + RING_SECONDS:
		_leg.set_mode("fall")

## `at`, or the nearest place to it that the leg reaches outside the hull.
func _reachable(leg: Leg, at: Vector2) -> Vector2:
	var hip := place(leg.hip)
	var to := hip + (at - hip).limit_length(REACH)
	var under := hull_rect().grow(12.0)
	if under.has_point(to):
		to.y = under.end.y if leg.hip.y > 0.0 else under.position.y
	return to

func _step_leg(leg: Leg, delta: float) -> void:
	leg.t += delta
	match leg.mode:
		"rest":
			if state == "stand" and _trap_at(leg.foot) != null:
				# It feels the ground move, and stands somewhere else.
				var way := (leg.foot - place(leg.hip)).normalized().orthogonal() * (1.0 if leg.index % 2 else -1.0)
				leg.set_mode("back")
				leg.to = leg.foot + way * 44.0
				foot_lifted_away.emit()
		"aim":
			leg.lift = move_toward(leg.lift, 44.0, delta * 150.0)
			leg.foot = leg.foot.move_toward(leg.to, delta * 420.0)
		"fall":
			leg.lift = lerpf(leg.from_lift, 0.0, clampf(leg.t / FALL_SECONDS, 0.0, 1.0))
			leg.foot = leg.from.lerp(leg.to, clampf(leg.t / FALL_SECONDS, 0.0, 1.0))
			if leg.t >= FALL_SECONDS:
				_foot_lands(leg)
		"planted":
			if _hold(leg):
				return
			if leg.t >= PLANTED_SECONDS:
				_go_home(leg)
		"held":
			if leg.t >= HELD_SECONDS:
				_go_home(leg)
				if action == "":
					_rest(0.8)
		"back":
			var share := clampf(leg.t / 0.45, 0.0, 1.0)
			leg.foot = leg.from.lerp(leg.to, share)
			leg.lift = lerpf(leg.from_lift, 0.0, share) + sin(share * PI) * 20.0
			if share >= 1.0:
				leg.set_mode("rest")

func _foot_lands(leg: Leg) -> void:
	_clear_ring()
	leg.lift = 0.0
	leg.set_mode("planted")
	world.shake_camera(0.2, 4.0)
	GameAudio.play("blast", 200)
	for body in LocustShip.members(get_tree()):
		if body.global_position.distance_to(leg.foot) <= FOOT_RADIUS:
			body.take_damage(int(GameData.enemy("touch_ship")["damage"]), leg.foot)
	_stamps_left -= 1
	if _hold(leg):
		_stamps_left = 0
		_rest(DEFEND_SECONDS)
	elif _stamps_left > 0:
		_begin_stamp()
	else:
		_rest()

func _trap_at(at: Vector2) -> GroundGlitch:
	for node in get_tree().get_nodes_in_group("ground_trap"):
		var trap := node as GroundGlitch
		if trap != null and not trap.is_queued_for_deletion() and trap.global_position.distance_to(at) <= trap.radius + 8.0:
			return trap
	return null

## Holds a foot that stands in a Ground Trap. The trap then lasts as long as the hold.
func _hold(leg: Leg) -> bool:
	if held_leg() != null:
		return false
	var trap := _trap_at(leg.foot)
	if trap == null:
		return false
	leg.set_mode("held")
	leg.trap = trap
	trap._left = maxf(trap._left, HELD_SECONDS)
	foot_held.emit()
	return true

func _go_home(leg: Leg) -> void:
	leg.set_mode("back")
	leg.to = place(leg.home)
	leg.trap = null

## Opto's Hammer came down at `at` (OptoShapes.cast).
func hammered(at: Vector2) -> void:
	if state != "stand" or LocustShip.frozen(get_tree()):
		return
	var best: Leg
	var best_far := KNEE_REACH
	for leg in legs:
		if leg.mode in ["broken", "aim", "fall", "back"]:
			continue
		var knee := place(knee_of(leg))
		var far := Geometry2D.get_closest_point_to_segment(at, knee, leg.foot).distance_to(at)
		if leg.mode == "held":
			far *= 0.5
		if far <= best_far:
			best = leg
			best_far = far
	if best == null:
		return
	if best.mode != "held":
		var away := (best.foot - at).normalized() if best.foot.distance_to(at) > 1.0 else Vector2.RIGHT
		best.set_mode("back")
		best.to = best.from + away * 34.0
		foot_lifted_away.emit()
		return
	best.blows += 1
	GameAudio.play("hull", 100)
	if best.blows < blows_needed():
		world.shake_camera(0.12, 2.5)
		return
	if is_instance_valid(best.trap):
		best.trap._left = minf(best.trap._left, 0.4)
	_break(best)
	GameAudio.play("hull")
	GameAudio.play("blast")
	world.shake_camera(0.4, 6.0)
	_cancel_action()
	if broken < KNEES_TO_BREAK:
		jump()
	# After the last one ShipQuay sends it into the silo.
	knee_broken.emit(broken)

func blows_needed() -> int:
	return KNEE_BLOWS[mini(broken, KNEE_BLOWS.size() - 1)]

func _break(leg: Leg) -> void:
	leg.set_mode("broken")
	leg.lift = 0.0
	leg.trap = null
	broken += 1

# ---------- bite and gust ----------

func _in_front(at: Vector2) -> bool:
	return SlashArc.hits(place(JAWS), Vector2(-dir, 0), BITE_REACH, at, 0.0)

func _begin_bite() -> void:
	action = "bite"
	_action_t = 0.0
	_bite = SlashArc.warn(get_parent(), place(JAWS), Vector2(-dir, 0), BITE_REACH)

func _step_bite() -> void:
	if _action_t < BITE_WARN:
		return
	_clear_bite()
	GameAudio.play("snap")
	world.shake_camera(0.12, 2.0)
	for body in LocustShip.members(get_tree()):
		if _in_front(body.global_position):
			body.take_damage(int(GameData.enemy("touch_ship")["bite_damage"]), place(JAWS))
	_rest(1.2)

func _begin_gust() -> void:
	action = "gust"
	_action_t = 0.0
	_gust_in = GUST_EVERY

func _step_gust(delta: float) -> void:
	if _action_t < GUST_WARN:
		return
	if _action_t >= GUST_WARN + GUST_SECONDS:
		_rest(0.8)
		return
	if _action_t - delta < GUST_WARN:
		GameAudio.play("launch")
	for body in LocustShip.members(get_tree()):
		if body.global_position.distance_to(position) > 260.0 or _wall_between(body.global_position) or LocustShip.sheltered(get_tree(), body.global_position):
			continue
		var away := (body.global_position - position).normalized()
		(body as CharacterBody2D).move_and_collide(away * GUST_PUSH * delta)

func _wall_between(at: Vector2) -> bool:
	for wall in get_tree().get_nodes_in_group("ground_wall"):
		var rect := (wall as GroundGlitch).wall_rect().grow(6.0)
		for i in range(1, 24):
			if rect.has_point(position.lerp(at, i / 24.0)):
				return true
	return false

# ---------- the hatch ----------

func _open_hatch() -> void:
	var wave: Array = WAVES[mini(broken, WAVES.size() - 1)]
	for i in wave.size():
		_spawn(wave[i], i)
	world.quay.shout(SHOUTS[mini(broken, SHOUTS.size() - 1)])
	GameAudio.play("swing")

func _spawn(kind: String, number: int) -> void:
	_spawned += 1
	var side := 1.0 if number % 2 == 0 else -1.0
	var at := world._walkable(place(Vector2(30.0 + number * 34.0, side * 128.0)))
	var locust := BigLocust.create(kind, at, _spawned)
	world._add_boss(locust)
	locust.arrive(place(HATCH) + Vector2(0, -height))

# ---------- jumps ----------

## Up, and down on the place nearest to its target; with `fall` into the silo at `to`.
func jump(fall: bool = false, to: Vector2 = Vector2.ZERO) -> void:
	_cancel_action()
	_falling = fall
	state = "up"
	state_t = 0.0
	_bored = 0.0
	if fall:
		spots = [to]
		_goal = 0
	else:
		var best := INF
		for i in spots.size():
			var far := spots[i].distance_to(target.global_position) if target != null else float(i)
			if i != spot and far < best:
				best = far
				_goal = i
	_set_solid(false)
	GameAudio.play("launch")
	for leg in legs:
		if leg.mode != "broken":
			leg.set_mode("rest")

func _step_jump() -> void:
	match state:
		"up":
			var share := clampf(state_t / JUMP_UP, 0.0, 1.0)
			height = 6.0 + 420.0 * share * share
			_carry_feet()
			if share >= 1.0:
				state = "air"
				state_t = 0.0
				_seen_at.clear()
		"air":
			var share := clampf(state_t / JUMP_AIR, 0.0, 1.0)
			if share >= 0.25 and position != spots[_goal]:
				position = spots[_goal]
				# At the south spot the head looks right.
				dir = -1.0 if _goal == 2 and not _falling else 1.0
			if share >= 1.0:
				state = "down"
				state_t = 0.0
		"down":
			var share := clampf(state_t / JUMP_DOWN, 0.0, 1.0)
			height = lerpf(426.0, 6.0, share)
			_carry_feet()
			if share >= 1.0:
				_land()

func _carry_feet() -> void:
	for leg in legs:
		leg.foot = place(leg.home)

func _land() -> void:
	height = 6.0
	spot = _goal
	state = "stand"
	_carry_feet()
	world.shake_camera(0.5, 7.0)
	GameAudio.play("blast")
	if _falling:
		crash()
		crashed.emit()
		return
	var under := hull_rect().grow(8.0)
	for body in LocustShip.members(get_tree()):
		if under.has_point(body.global_position):
			body.take_damage(int(GameData.enemy("touch_ship")["landing_damage"]), position)
	_set_solid(true)
	_push_out()
	_rest(REST_AFTER_JUMP)
	_open_hatch()

## Lies where it fell, head in the silo's wall.
func crash() -> void:
	state = "crashed"
	eyes = 0.0
	red = 0.0
	height = 0.0
	dir = 1.0
	_art.rotation = 0.3
	_carry_feet()
	_set_solid(true)
	_push_out()

func _push_out() -> void:
	var under := hull_rect().grow(6.0)
	var bodies: Array[Node2D] = LocustShip.members(get_tree())
	bodies.append_array(world.fight.foes.filter(func(foe: Variant) -> bool: return is_instance_valid(foe)))
	for body in bodies:
		if not under.has_point(body.global_position):
			continue
		var south := body.global_position.y >= position.y
		var out := world._walkable(Vector2(body.global_position.x, under.end.y + 8.0 if south else under.position.y - 8.0))
		if body is RaidSoldier:
			(body as RaidSoldier).place(out)
		body.global_position = out

func _set_solid(on: bool) -> void:
	if on == _solid:
		return
	_solid = on
	if not on:
		world.tiled_loader.remove_runtime_group("locust_ship")
		_body.queue_free()
		_body = null
		return
	var rect := hull_rect()
	var tile := Vector2(world.tiled_loader.tile_size)
	var cells: Array[Vector2i] = []
	var first := Vector2i((rect.position / tile).floor())
	var last := Vector2i((rect.end / tile).floor())
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			cells.append(Vector2i(x, y))
	world.tiled_loader.add_runtime_group("locust_ship", cells, false)
	_body = StaticBody2D.new()
	_body.collision_layer = ArenaTeams.WALLS
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center() - position
	_body.add_child(shape)
	add_child(_body)

# ---------- shared ----------

## The bodies the player is not in walk out of rings, puddles and the shadow of a jump.
func _step_party_out(delta: float) -> void:
	for body in LocustShip.members(get_tree()):
		if body == world.controlled_actor():
			continue
		var way := Vector2.ZERO
		for danger in get_tree().get_nodes_in_group(STEP_OUT):
			var at: Vector2 = danger.global_position
			if at.distance_to(body.global_position) < float(danger.get("danger_radius")) + 6.0:
				way = body.global_position - at
				if way.length() < 1.0:
					way = Vector2.DOWN
		if state in ["air", "down"] and hull_rect(spots[_goal], -1.0 if _goal == 2 and not _falling else 1.0).grow(16.0).has_point(body.global_position):
			way = Vector2(0, 1.0 if body.global_position.y >= spots[_goal].y else -1.0)
		if way != Vector2.ZERO:
			(body as CharacterBody2D).move_and_collide(way.normalized() * 105.0 * delta)

func _cancel_action() -> void:
	action = ""
	_leg = null
	_stamps_left = 0
	_clear_ring()
	_clear_bite()

func _clear_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null

func _clear_bite() -> void:
	if is_instance_valid(_bite):
		_bite.queue_free()
	_bite = null

func _exit_tree() -> void:
	_clear_ring()
	_clear_bite()
	if _solid and is_instance_valid(world) and is_instance_valid(world.tiled_loader):
		world.tiled_loader.remove_runtime_group("locust_ship")

# ---------- drawing ----------

## Shadows of the hull and the feet, and the outline of the place it will land on.
func _draw_ground(on: Node2D) -> void:
	var high := clampf(height / 426.0, 0.0, 1.0)
	on.draw_set_transform(Vector2(0, 10), _art.rotation, Vector2(dir, 1.0))
	on.draw_colored_polygon(_oval(Vector2(6, 0), Vector2(150, 38) * (1.0 - 0.35 * high)), Color(0.1, 0.08, 0.14, 0.34 - 0.12 * high))
	on.draw_set_transform(Vector2.ZERO)
	if state in ["air", "down"] and position == spots[_goal]:
		var rect := hull_rect().grow(8.0)
		rect.position -= position
		on.draw_rect(rect, Color(WARN, 0.2))
		on.draw_rect(rect, WARN, false, 1.0)
	if state in ["up", "air", "down"]:
		return
	for leg in legs:
		var at := leg.foot - position
		on.draw_colored_polygon(_oval(at, Vector2(12, 7) * (1.0 - leg.lift * 0.008)), Color(0.1, 0.08, 0.14, 0.4))
		if leg.mode in ["planted", "held"]:
			for i in 9:
				var way := Vector2.from_angle(i * 0.7 + leg.index) * Vector2(1.0, 0.62)
				on.draw_line(at + way * 10.0, at + way * (20.0 + (i * 7) % 9), Color(0.25, 0.22, 0.26, 0.8), 1.0)

func _oval(middle: Vector2, half: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		points.append(middle + Vector2.from_angle(TAU * i / 24.0) * half)
	return points

func _draw_legs(on: Node2D) -> void:
	for leg in legs:
		var foot := own(leg.foot) + Vector2(0, height - leg.lift)
		if state == "crashed":
			foot = leg.home * Vector2(0.9, 0.7)
		elif state in ["up", "air", "down"]:
			foot = leg.home * Vector2(1.1, 0.62)
		if leg.mode == "held":
			foot += Vector2(sin(_t * 40.0), 0)
		var knee := knee_of(leg) if state == "stand" or state == "asleep" else leg.hip.lerp(foot, 0.5) + Vector2(0, signf(leg.hip.y) * 14.0)
		if leg.mode == "broken":
			foot = leg.hip + Vector2(16.0, signf(leg.hip.y) * 52.0)
			knee = leg.hip + Vector2(-8.0, signf(leg.hip.y) * 24.0)
		var line := PackedVector2Array([leg.hip, knee, foot])
		on.draw_polyline(line, INK, 10.0)
		on.draw_polyline(line, PLATE, 6.0)
		on.draw_polyline(PackedVector2Array([leg.hip + Vector2(0, -1), knee + Vector2(0, -1), foot + Vector2(0, -1)]), PLATE_L, 2.0)
		on.draw_circle(leg.hip, 6.0, INK)
		on.draw_circle(leg.hip, 4.5, BRASS)
		on.draw_texture(_foot_art, (foot - Vector2(11, 9)).round())
		on.draw_texture(_broken_art if leg.mode == "broken" else _knee_art, (knee - Vector2(8, 8)).round())
		if leg.mode == "held":
			# The ring closes as the knee gives way.
			var left := 1.0 - float(leg.blows) / blows_needed()
			on.draw_arc(knee, 13.0, 0.0, TAU, 24, Color(INK, 0.6), 4.0)
			on.draw_arc(knee, 13.0, -PI / 2.0, -PI / 2.0 + TAU * left, 24, Color("ffda46"), 2.0)
		elif leg.mode == "broken":
			for i in 3:
				var age := fmod(_t * 0.5 + i / 3.0, 1.0)
				on.draw_circle(knee + Vector2(age * 8.0, -age * 26.0), 3.0 + age * 5.0, Color(0.24, 0.2, 0.26, 0.4 * (1.0 - age)))

## The lights in its eyes, and the feelers, which point at whoever is loudest.
func _draw_top(on: Node2D) -> void:
	# The lamp behind the glass, dark while nobody has started the ship.
	if eyes < 1.0:
		on.draw_rect(LAMP, Color(0.13, 0.17, 0.16, 1.0 - eyes))
	# The horn of the radio on the mast.
	on.draw_colored_polygon(PackedVector2Array([Vector2(-26, -4), Vector2(-14, -10), Vector2(-14, 3)]), INK)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-24, -4), Vector2(-15, -8), Vector2(-15, 1)]), BRASS)
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(-123, side * 18)
		if eyes > 0.0:
			on.draw_circle(eye, 8.0, Color(GLOW.lerp(Color(1.0, 0.25, 0.2), red), 0.25 * eyes))
			on.draw_circle(eye, 4.0, Color(GLOW.lerp(Color(1.0, 0.25, 0.2), red), eyes))
			on.draw_rect(Rect2(eye + Vector2(-2, -2), Vector2(2, 1)), Color(1, 1, 1, eyes))
		var root := Vector2(-124, side * 12)
		var way := Vector2(-1.0, side * 0.5).normalized()
		if state == "stand" and target != null:
			way = way.lerp((own(target.global_position) - root).normalized(), 0.6).normalized()
		var bend := root + Vector2(-20, side * 16)
		var tip := bend + way * 34.0 + Vector2(sin(_t * 5.0 + side), cos(_t * 4.0 + side)) * (1.5 if eyes > 0.0 else 0.0)
		on.draw_polyline(PackedVector2Array([root, bend, tip]), INK, 3.0)
		on.draw_polyline(PackedVector2Array([root, bend, tip]), BRASS, 1.0)
