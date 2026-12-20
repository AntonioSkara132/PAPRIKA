class_name KyHackers
extends RefCounted

## The KinderYouth hackers on the galleries round the crater shaft (PhoenixStorm,
## approved 2026-11-27 on art/concepts/ky_crater_concept.png): six former pupils
## of the school, grown up, levels 8 to 12, in pairs on the floors the squad
## climbs. Each is a SokolEnemy beaten as usual (escape_share 0), for the name
## label and the shouts. Every special shows a warning first.
##
## - Hutsul (Hutsul) throws his bartka axe: it spins out AXE_REACH towards
##   where the target stood and comes back to his hand, hitting whoever it
##   passes on the way out and again on the way back. It flies over the shaft.
## - Kapa (Kapa) throws a long knife that glitches into three a short way out
##   (Glitching's multiply trick): three knives in a fan.
## - Ie (Ie) aims her shepherd's crook: a line shows for HOOK_WARN, then the
##   first one standing on it is hooked and dragged to her feet.
## - Csikós (Csikos), the weakest, cracks his whip: a short line, and whoever
##   is on it is stunned, held where they stand, for WHIP_STUN.
## - Valach (Valach), the leader, leaps: a ring shows where he will land, he
##   crouches, flies (over the shaft if that is the way) and lands in it,
##   hitting everyone inside.
## - Sukman (Sukman) sings the school anthem for SING_SECONDS: every other
##   hacker within SING_RADIUS hits SING_SHARE as hard while she sings. A hit of
##   SING_BREAK or more stops the song.
## None of them picks a target for the player; they only pick their own.

const GROUP := "ky_hackers"
const FX_GROUP := "ky_hacker_fx"
const ART := "res://assets/art/phoenix/"
const KINDS := ["hutsul", "kapa", "ie", "csikos", "valach", "sukman"]

const WARN_COLOR := Color(1.0, 0.30, 0.12, 0.55)
## Seconds a hacker waits before his next special after Olgra's Chat Overflow broke one.
const CHAT_BREAK_WAIT := 2.0

const AXE_EVERY := 4.2
const AXE_WINDUP := 0.5
const AXE_REACH := 150.0
const AXE_SPEED := 210.0
const AXE_DAMAGE := 16
const AXE_CATCH := 11.0

const KNIFE_EVERY := 3.6
const KNIFE_WINDUP := 0.4
const KNIFE_SPLIT_AT := 48.0
const KNIFE_SPREAD := 0.32
const KNIFE_SPEED := 200.0
const KNIFE_REACH := 180.0
const KNIFE_DAMAGE := 10

const HOOK_EVERY := 5.0
const HOOK_WARN := 0.6
const HOOK_REACH := 124.0
const HOOK_WIDTH := 9.0
const HOOK_DAMAGE := 8
const HOOK_PULL_SECONDS := 0.35

const WHIP_EVERY := 3.0
const WHIP_WARN := 0.4
const WHIP_REACH := 58.0
const WHIP_WIDTH := 8.0
const WHIP_DAMAGE := 8
const WHIP_STUN := 0.9

const LEAP_EVERY := 7.0
const LEAP_FIRST := 3.0
const LEAP_CROUCH := 0.55
const LEAP_AIR := 0.7
const LEAP_HEIGHT := 34.0
const LEAP_RADIUS := 24.0
const LEAP_DAMAGE := 22
const LEAP_MIN := 50.0
const LEAP_MAX := 260.0

const SING_EVERY := 9.0
const SING_FIRST := 2.5
const SING_SECONDS := 4.0
const SING_RADIUS := 140.0
const SING_SHARE := 1.4
const SING_BREAK := 10

static func create(kind: String, at: Vector2, stable_id: String) -> KyHacker:
	var foe: KyHacker
	match kind:
		"hutsul": foe = Hutsul.new()
		"kapa": foe = Kapa.new()
		"ie": foe = Ie.new()
		"csikos": foe = Csikos.new()
		"valach": foe = Valach.new()
		"sukman": foe = Sukman.new()
		_:
			push_error("No KY hacker called %s." % kind)
			return null
	foe.name = "KyHacker_" + kind
	foe.configure("ky_" + kind, ART + "ky_" + kind + ".png", at, stable_id)
	foe.definition = foe.definition.duplicate()
	foe.base_damage = int(foe.definition.get("damage", 10))
	foe.escape_share = 0.0
	foe.relentless = true
	foe.add_to_group(GROUP)
	return foe

## The hackers still standing.
static func standing(tree: SceneTree) -> Array[KyHacker]:
	var out: Array[KyHacker] = []
	for node in tree.get_nodes_in_group(GROUP):
		if node is KyHacker and is_instance_valid(node) and not node.is_queued_for_deletion() and (node as KyHacker).health > 0:
			out.append(node as KyHacker)
	return out

static func clear_effects(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(FX_GROUP):
		node.queue_free()

## The party members on the segment from `a` to `b`, within `width` of it, nearest to `a` first.
static func on_line(tree: SceneTree, a: Vector2, b: Vector2, width: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node in tree.get_nodes_in_group("party_target"):
		if not node is Node2D or not (node as Node2D).visible or node.is_queued_for_deletion():
			continue
		var body := node as Node2D
		if body is Player and (body as Player).is_phasing():
			continue
		var p := Geometry2D.get_closest_point_to_segment(body.global_position, a, b)
		if p.distance_to(body.global_position) <= width:
			out.append(body)
	out.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_to(a) < y.global_position.distance_to(a))
	return out

static func _band(from: Vector2, to: Vector2, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.add_to_group(FX_GROUP)
	line.width = width * 2.0
	line.default_color = color
	line.points = PackedVector2Array([from, to])
	line.z_index = 40
	return line

# ---------- what they all have ----------

class KyHacker extends SokolEnemy:
	var base_damage := 10
	## Seconds left of a fall off the gallery (PhoenixStorm): out of the fight until he climbs back.
	var fallen_left := 0.0
	var _special_wait := 2.0
	var _warn: Node2D

	func lines() -> Array:
		return []

	## How hard he hits now: SING_SHARE as hard while a Sukman sings near him.
	func boost() -> float:
		if not is_inside_tree():
			return 1.0
		for node in get_tree().get_nodes_in_group(KyHackers.GROUP):
			if node != self and node is Sukman and is_instance_valid(node) and (node as Sukman).singing() and global_position.distance_to((node as Node2D).global_position) <= KyHackers.SING_RADIUS:
				return KyHackers.SING_SHARE
		return 1.0

	func hit(amount: int) -> int:
		return roundi(amount * boost())

	func _base_modulate() -> Color:
		return Color(1.0, 0.86, 0.55) if boost() > 1.0 else Color.WHITE

	func _physics_process(delta: float) -> void:
		if health <= 0 or fallen_left > 0.0:
			_clear_warn()
			velocity = Vector2.ZERO
			return
		definition["damage"] = hit(base_damage)
		_special_wait = maxf(0.0, _special_wait - delta)
		if _busy(delta):
			velocity = Vector2.ZERO
			z_index = 100 + int(global_position.y)
			return
		# The special goes before the plain blow: a hacker next to his target is
		# always winding up or recovering, so checked after it would never fire.
		var target := _nearest_target()
		if target != null and _special_wait <= 0.0 and state != State.TELEGRAPH and _try_special(target):
			state = State.CHASE
			velocity = Vector2.ZERO
			if randf() < 0.5 and not lines().is_empty():
				shout(lines()[randi() % lines().size()])
			return
		super._physics_process(delta)

	## True while a special is under way (he stands still); the subclass steps it.
	func _busy(_delta: float) -> bool:
		return false

	func _try_special(_target: Node2D) -> bool:
		return false

	## Olgra's Chat Overflow: drops the special he is winding up, before it
	## goes off, and he waits CHAT_BREAK_WAIT before the next. True when there
	## was one to drop. A hacker with nothing to drop here (Valach in the air,
	## Sukman singing) keeps going.
	func break_windup() -> bool:
		return false

	func _windup_broken() -> void:
		_clear_warn()
		_sprite.modulate = _base_modulate()
		_special_wait = maxf(_special_wait, KyHackers.CHAT_BREAK_WAIT)

	func _show_warn(node: Node2D) -> void:
		_clear_warn()
		_warn = node
		if get_parent() != null:
			get_parent().add_child(node)

	func _clear_warn() -> void:
		if is_instance_valid(_warn):
			_warn.queue_free()
		_warn = null

	func _exit_tree() -> void:
		_clear_warn()

# ---------- Hutsul: the axe that comes back ----------

class Hutsul extends KyHacker:
	func break_windup() -> bool:
		if _windup <= 0.0:
			return false
		_windup = 0.0
		_windup_broken()
		return true

	var _windup := 0.0
	var _aim := Vector2.ZERO
	var _axe: Axe

	func lines() -> Array:
		return ["Catch!", "It always comes back.", "Hey, little ones!"]

	func _busy(delta: float) -> bool:
		if _windup <= 0.0:
			return false
		_windup -= delta
		if _windup <= 0.0:
			_sprite.modulate = _base_modulate()
			_axe = Axe.new()
			_axe.owner_body = self
			_axe.damage = hit(KyHackers.AXE_DAMAGE)
			_axe.out_to = global_position + Vector2(0, -12) + (_aim - global_position).normalized() * KyHackers.AXE_REACH
			get_parent().add_child(_axe)
			_axe.global_position = global_position + Vector2(0, -12)
			_special_wait = KyHackers.AXE_EVERY
		return true

	func _try_special(target: Node2D) -> bool:
		if is_instance_valid(_axe) or global_position.distance_to(target.global_position) > KyHackers.AXE_REACH:
			return false
		_windup = KyHackers.AXE_WINDUP
		_aim = target.global_position
		_sprite.modulate = Color(1.0, 0.85, 0.35)
		return true

class Axe extends Node2D:
	var owner_body: Node2D
	var out_to := Vector2.ZERO
	var damage := 16
	var _back := false
	var _hit_out := {}
	var _hit_back := {}
	var _spin := 0.0

	func _ready() -> void:
		add_to_group(KyHackers.FX_GROUP)
		z_index = 900

	func _physics_process(delta: float) -> void:
		_spin += delta * 18.0
		queue_redraw()
		var goal := out_to
		if _back:
			if not is_instance_valid(owner_body) or (owner_body as Enemy).health <= 0:
				queue_free()
				return
			goal = owner_body.global_position + Vector2(0, -12)
		var to := goal - global_position
		var step := KyHackers.AXE_SPEED * delta
		if to.length() <= step:
			global_position = goal
			if _back:
				queue_free()
				return
			_back = true
		else:
			global_position += to / to.length() * step
		var hits := _hit_back if _back else _hit_out
		for node in get_tree().get_nodes_in_group("party_target"):
			if not node is Node2D or not (node as Node2D).visible or hits.has(node.get_instance_id()):
				continue
			var body := node as Node2D
			if (body.global_position + Vector2(0, -8)).distance_to(global_position) <= KyHackers.AXE_CATCH:
				hits[body.get_instance_id()] = true
				if body.has_method("take_damage"):
					body.take_damage(damage, global_position)

	func _draw() -> void:
		var a := Vector2.from_angle(_spin) * 6.0
		draw_line(-a, a, Color("805634"), 2.0)
		draw_circle(a, 2.5, Color("c4ccd6"))

# ---------- Kapa: one knife becomes three ----------

class Kapa extends KyHacker:
	func break_windup() -> bool:
		if _windup <= 0.0:
			return false
		_windup = 0.0
		_windup_broken()
		return true

	var _windup := 0.0
	var _aim := Vector2.ZERO

	func lines() -> Array:
		return ["One for each of you.", "Count them!", "Three, if you're lucky."]

	func _busy(delta: float) -> bool:
		if _windup <= 0.0:
			return false
		_windup -= delta
		if _windup <= 0.0:
			_sprite.modulate = _base_modulate()
			var knife := Knife.new()
			knife.damage = hit(KyHackers.KNIFE_DAMAGE)
			knife.direction = (_aim - global_position).normalized()
			get_parent().add_child(knife)
			knife.global_position = global_position + Vector2(0, -10)
			_special_wait = KyHackers.KNIFE_EVERY
		return true

	func _try_special(target: Node2D) -> bool:
		if global_position.distance_to(target.global_position) > KyHackers.KNIFE_REACH * 0.85:
			return false
		_windup = KyHackers.KNIFE_WINDUP
		_aim = target.global_position
		_sprite.modulate = Color(1.0, 0.85, 0.35)
		return true

## The thrown knife: KNIFE_SPLIT_AT out it glitches into three hostile projectiles in a fan.
class Knife extends Node2D:
	var direction := Vector2.RIGHT
	var damage := 10
	var _travelled := 0.0

	func _ready() -> void:
		add_to_group(KyHackers.FX_GROUP)
		z_index = 900

	func _physics_process(delta: float) -> void:
		var step := KyHackers.KNIFE_SPEED * delta
		global_position += direction * step
		_travelled += step
		queue_redraw()
		if _travelled < KyHackers.KNIFE_SPLIT_AT:
			return
		LedomatHackers.glitch_burst(get_parent(), global_position + Vector2(0, 10))
		for turn in [-KyHackers.KNIFE_SPREAD, 0.0, KyHackers.KNIFE_SPREAD]:
			var piece := Projectile.new()
			get_parent().add_child(piece)
			piece.configure(global_position, direction.rotated(turn), damage, KyHackers.KNIFE_SPEED, KyHackers.KNIFE_REACH - KyHackers.KNIFE_SPLIT_AT, false)
		queue_free()

	func _draw() -> void:
		draw_line(-direction * 5.0, direction * 5.0, Color("c4ccd6"), 2.0)

# ---------- Ie: the crook ----------

class Ie extends KyHacker:
	func break_windup() -> bool:
		if _warn_left <= 0.0:
			return false
		_warn_left = 0.0
		_windup_broken()
		return true

	var _warn_left := 0.0
	var _aim := Vector2.ZERO

	func lines() -> Array:
		return ["Come here, lamb.", "Back in line!", "Nobody leaves the flock."]

	func _busy(delta: float) -> bool:
		if _warn_left <= 0.0:
			return false
		_warn_left -= delta
		if _warn_left <= 0.0:
			_clear_warn()
			_sprite.modulate = _base_modulate()
			_special_wait = KyHackers.HOOK_EVERY
			var caught := KyHackers.on_line(get_tree(), global_position, _aim, KyHackers.HOOK_WIDTH)
			if not caught.is_empty():
				_drag(caught[0])
		return true

	func _try_special(target: Node2D) -> bool:
		var distance := global_position.distance_to(target.global_position)
		if distance > KyHackers.HOOK_REACH or distance < 30.0:
			return false
		_aim = global_position + (target.global_position - global_position).normalized() * KyHackers.HOOK_REACH
		_warn_left = KyHackers.HOOK_WARN
		_sprite.modulate = Color(1.0, 0.85, 0.35)
		_show_warn(KyHackers._band(global_position, _aim, KyHackers.HOOK_WIDTH, KyHackers.WARN_COLOR))
		return true

	func _drag(body: Node2D) -> void:
		shout("Got you!")
		if body.has_method("take_damage"):
			body.take_damage(hit(KyHackers.HOOK_DAMAGE), global_position)
		var to := global_position + (body.global_position - global_position).normalized() * 18.0
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("_walkable"):
			to = world._walkable(to)
		var line := KyHackers._band(global_position + Vector2(0, -10), body.global_position + Vector2(0, -10), 1.0, Color("805634"))
		get_parent().add_child(line)
		var tween := body.create_tween()
		tween.tween_property(body, "global_position", to, KyHackers.HOOK_PULL_SECONDS)
		tween.tween_callback(line.queue_free)

# ---------- Csikós: the whip ----------

class Csikos extends KyHacker:
	func break_windup() -> bool:
		if _warn_left <= 0.0:
			return false
		_warn_left = 0.0
		_windup_broken()
		return true

	var _warn_left := 0.0
	var _aim := Vector2.ZERO

	func lines() -> Array:
		return ["Hyah!", "Stand still!", "Like a horse at the fair."]

	func _busy(delta: float) -> bool:
		if _warn_left <= 0.0:
			return false
		_warn_left -= delta
		if _warn_left <= 0.0:
			_clear_warn()
			_sprite.modulate = _base_modulate()
			_special_wait = KyHackers.WHIP_EVERY
			for body in KyHackers.on_line(get_tree(), global_position, _aim, KyHackers.WHIP_WIDTH):
				if body.has_method("take_damage"):
					body.take_damage(hit(KyHackers.WHIP_DAMAGE), global_position)
				Stun.hold(body, KyHackers.WHIP_STUN)
			var crack := KyHackers._band(global_position + Vector2(0, -10), _aim + Vector2(0, -10), 1.0, Color.BLACK)
			get_parent().add_child(crack)
			crack.create_tween().tween_property(crack, "modulate:a", 0.0, 0.25).finished.connect(crack.queue_free)
		return true

	func _try_special(target: Node2D) -> bool:
		if global_position.distance_to(target.global_position) > KyHackers.WHIP_REACH:
			return false
		_aim = global_position + (target.global_position - global_position).normalized() * KyHackers.WHIP_REACH
		_warn_left = KyHackers.WHIP_WARN
		_sprite.modulate = Color(1.0, 0.85, 0.35)
		_show_warn(KyHackers._band(global_position, _aim, KyHackers.WHIP_WIDTH, KyHackers.WARN_COLOR))
		return true

## Holds a body where it stands for a time (the whip's stun). It runs after
## every actor's own step, so the held body's move is undone, as Štipki's
## Pinning Arrow does.
class Stun extends Node2D:
	var body: Node2D
	var at := Vector2.ZERO
	var left := 0.0

	static func hold(target: Node2D, seconds: float) -> void:
		if target == null or target.get_parent() == null:
			return
		for node in target.get_tree().get_nodes_in_group(KyHackers.FX_GROUP):
			if node is Stun and (node as Stun).body == target:
				(node as Stun).left = maxf((node as Stun).left, seconds)
				return
		var stun := Stun.new()
		stun.body = target
		stun.at = target.global_position
		stun.left = seconds
		stun.process_physics_priority = 100
		stun.z_index = 3000
		target.get_parent().add_child(stun)
		stun.add_to_group(KyHackers.FX_GROUP)

	static func stunned(target: Node) -> bool:
		if target == null or not target.is_inside_tree():
			return false
		for node in target.get_tree().get_nodes_in_group(KyHackers.FX_GROUP):
			if node is Stun and (node as Stun).body == target:
				return true
		return false

	func _physics_process(delta: float) -> void:
		left -= delta
		if not is_instance_valid(body) or left <= 0.0:
			queue_free()
			return
		body.global_position = at
		if body is CharacterBody2D:
			(body as CharacterBody2D).velocity = Vector2.ZERO
		global_position = at + Vector2(0, -38)
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 150.0
		for k in 3:
			var p := Vector2.from_angle(t + k * TAU / 3.0) * Vector2(8, 3)
			draw_circle(p, 1.5, Color("ffe680"))

# ---------- Valach: the leap ----------

class Valach extends KyHacker:
	var _phase := ""
	var _left := 0.0
	var _from := Vector2.ZERO
	var _to := Vector2.ZERO
	var _layer := 0
	var _mask := 0

	func lines() -> Array:
		return ["Over here!", "You thought the shaft would stop me?", "Pupils, behind me!"]

	func _ready() -> void:
		super._ready()
		_special_wait = KyHackers.LEAP_FIRST

	func in_air() -> bool:
		return _phase == "air"

	func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
		if in_air():
			return
		super.take_damage(amount, source_position)

	## Leaps to `to` at once (the scene where he jumps the shaft uses it too).
	func leap_to(to: Vector2) -> void:
		_to = to
		_from = global_position
		_phase = "crouch"
		_left = KyHackers.LEAP_CROUCH
		_show_warn(_ring(_to))

	func _ring(at: Vector2) -> Polygon2D:
		var ring := Polygon2D.new()
		ring.add_to_group(KyHackers.FX_GROUP)
		var points := PackedVector2Array()
		for k in 24:
			points.append(Vector2.from_angle(TAU * k / 24.0) * Vector2(KyHackers.LEAP_RADIUS, KyHackers.LEAP_RADIUS * 0.7))
		ring.polygon = points
		ring.color = KyHackers.WARN_COLOR
		ring.position = at
		ring.z_index = 40
		return ring

	func _busy(delta: float) -> bool:
		if _phase == "":
			return false
		_left -= delta
		if _phase == "crouch":
			_sprite.position.y = _rest_y() + 2.0
			if _left <= 0.0:
				_phase = "air"
				_left = KyHackers.LEAP_AIR
				_layer = collision_layer
				_mask = collision_mask
				collision_layer = 0
				collision_mask = 0
		elif _phase == "air":
			var t := 1.0 - maxf(0.0, _left) / KyHackers.LEAP_AIR
			global_position = _from.lerp(_to, t)
			_sprite.position.y = _rest_y() - sin(t * PI) * KyHackers.LEAP_HEIGHT
			if _left <= 0.0:
				_land()
		return true

	func _land() -> void:
		_phase = ""
		global_position = _to
		_sprite.position.y = _rest_y()
		collision_layer = _layer
		collision_mask = _mask
		_clear_warn()
		_special_wait = KyHackers.LEAP_EVERY
		for node in get_tree().get_nodes_in_group("party_target"):
			if not node is Node2D or not (node as Node2D).visible:
				continue
			var offset := (node as Node2D).global_position - _to
			if Vector2(offset.x / KyHackers.LEAP_RADIUS, offset.y / (KyHackers.LEAP_RADIUS * 0.7)).length() <= 1.0 and node.has_method("take_damage"):
				node.take_damage(hit(KyHackers.LEAP_DAMAGE), _to)

	func _rest_y() -> float:
		return -_sprite.texture.get_height() + 2.0 if _sprite.texture != null else 0.0

	func _try_special(target: Node2D) -> bool:
		var distance := global_position.distance_to(target.global_position)
		if distance < KyHackers.LEAP_MIN or distance > KyHackers.LEAP_MAX:
			return false
		var to := target.global_position + (global_position - target.global_position).normalized() * 14.0
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("_walkable"):
			to = world._walkable(to)
		leap_to(to)
		return true

# ---------- Sukman: the anthem ----------

class Sukman extends KyHacker:
	var _sing_left := 0.0
	var _notes: Node2D

	func lines() -> Array:
		return ["(She sings.) Our President, our father...", "Sing, all of you!", "(Louder.) ...the flame that never sleeps!"]

	func _ready() -> void:
		super._ready()
		_special_wait = KyHackers.SING_FIRST

	func singing() -> bool:
		return _sing_left > 0.0 and health > 0

	func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
		var before := health
		super.take_damage(amount, source_position)
		if singing() and before - health >= KyHackers.SING_BREAK:
			_sing_left = 0.0
			shout("(The song breaks off.)")
			_end_song()

	func _busy(delta: float) -> bool:
		if _sing_left <= 0.0:
			return false
		_sing_left -= delta
		if is_instance_valid(_notes):
			_notes.queue_redraw()
		if _sing_left <= 0.0:
			_end_song()
		return true

	func _end_song() -> void:
		_special_wait = KyHackers.SING_EVERY
		if is_instance_valid(_notes):
			_notes.queue_free()
		_notes = null

	func _try_special(_target: Node2D) -> bool:
		_sing_left = KyHackers.SING_SECONDS
		_notes = Notes.new()
		_notes.add_to_group(KyHackers.FX_GROUP)
		_notes.position = Vector2(0, -42)
		add_child(_notes)
		return true

## The notes over Sukman's head and the reach of her song, drawn while she sings.
class Notes extends Node2D:
	func _draw() -> void:
		var t := Time.get_ticks_msec() / 400.0
		for k in 3:
			var p := Vector2(-8 + k * 8, -sin(t + k) * 3.0)
			draw_circle(p, 1.8, Color("ffe680"))
			draw_line(p + Vector2(1.5, 0), p + Vector2(1.5, -6), Color("ffe680"), 1.0)
		draw_arc(Vector2(0, 42), KyHackers.SING_RADIUS, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, 0.25), 1.0)
