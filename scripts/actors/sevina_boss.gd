class_name SevinaBoss
extends SokolEnemy

## The bridge duel. Each exchange is footwork, BASICS quick basic attacks (a spear
## thrust up close, a thrown spear from further away), a special attack (later a
## pair), then an opening. Enemy's own auto-attack is never used.
## Aim locks when the warning appears, never when the blow lands. At 1/3 HP
## SokolEnemy hands control back to FlagshipWorld for the pod launch.

const ART := "res://assets/art/republic/sevina.png"
const CAST_ART := "res://assets/art/flagship/sevina/sevina_cast.png"
const SPEAR_ART := "res://assets/art/republic/spear.png"
const GOLD := Color("f6c840")
const SPARK := Color("fffade")
const INK := Color("1c1730")
const ICE := Color("96eaff")
const FLAT := 0.62
const RING_WARN := 0.82
const RING_RADIUS := 26.0
const PHALANX_WARN := 0.95
const PHALANX_LENGTH := 480.0
const PHALANX_WIDTH := 40.0
const PHALANX_SPEED := 280.0
const LUNGE_WARN := 0.56
const LUNGE_SPEED := 345.0
const LUNGE_REACH := 96.0
const LUNGE_HALF := 11.0
const TIP := 20.0
const BASICS := 2
const BASIC_REST := 0.24
const THRUST_WARN := 0.3
const THRUST_REACH := 44.0
const THRUST_HALF := 9.0
const THROW_WARN := 0.36
const THROW_SPEED := 290.0
const THROW_RANGE := 260.0
const THROW_HIT := 8.0
const PLANT := 0.32
const FLIGHT := 0.64
const EYE := 24.0
const CROWN := 64.0
const FIELD_RADIUS := 174.0
const FIELD_WARN := 0.68
const FIELD_SPEED := 118.0
const FIELD_STAND := 0.95
const FIELD_GAP_WIDTH := 22.0
const FIELD_HIT := 8.0

## What she says while she fights (the author asked for lines in the fight):
## a line per move, taken in turn, at most one every LINE_GAP seconds; the
## phase lines always; a line when a blow lands in her opening.
const LINE_GAP := 3.0
const LINES := {
	"phase2": ["Not bad, Brine. Gregorio taught you something."],
	"phase3": ["Enough. The whole deck answers to me."],
	"ring": ["Stand still. It's easier.", "Gold, for a Brine."],
	"phalanx": ["Ranks! Forward!", "The Second Fleet salutes you."],
	"vault": ["Look up.", "Catch me, then."],
	"lunge": ["Too close, Brine.", "On guard."],
	"camera": ["My ship still has eyes.", "I see you."],
	"hurt": ["Lucky.", "That one I felt.", "Hm. Again, and you'll regret it."],
}

var screens: Array[Vector2] = []
var phase := 1
var lines_said: Array[String] = []
var _line_left := 0.0
var _line_turn := {}
var move := "ready"
var _landed := false
var _duration := 0.9
var _elapsed := 0.0
var _follow := ""
var _hand: Array[String] = []
var _field_due := false
## Basic attacks still to come before the next special.
var _basics := 0
var _flank := 1.0
var _screen := 0
var _start := Vector2.ZERO
var _end := Vector2.ZERO
var _dir := Vector2.DOWN
var _struck := false
var _cast_art: Texture2D
var _base_art: Texture2D
var _spear: Texture2D
var _rest := Vector2.ZERO
## The flagship's world, or the arena's.
var _bridge: GameWorld
## Where she last saw an opponent; in the arena they can be unseen or in Opto's shield.
var _seen := Vector2.INF

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	_base_art = _sprite.texture
	_rest = _sprite.position
	_cast_art = load(CAST_ART) as Texture2D
	_spear = load(SPEAR_ART) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _ready() -> void:
	super._ready()
	_bridge = get_tree().get_first_node_in_group("game_world") as GameWorld

func _physics_process(delta: float) -> void:
	if has_escaped:
		return
	var targets := _hostiles()
	if targets.is_empty():
		return
	var target := _aim(targets)
	_elapsed += delta
	_line_left -= delta
	match move:
		"ready", "step":
			# Hold the dais for the first volley. Thereafter circle a close
			# opponent, or close the distance around the console desks.
			if move == "step":
				var goal := target
				if target.distance_to(global_position) < (THRUST_REACH - 10.0 if _basics > 0 else 70.0):
					goal = global_position + global_position.direction_to(target).orthogonal() * _flank * 40.0
				_ground_repath_timer -= delta
				_move_toward(goal, float(definition.speed))
			if _elapsed >= _duration or (_basics > 0 and _elapsed >= BASIC_REST and _in_thrust_range(target)):
				_choose(target)
		"open":
			if _elapsed >= _duration:
				_flank *= -1.0
				_basics = BASICS
				_begin("step", 0.48 if phase == 1 else 0.32)
		"vault", "bound":
			_vault(targets[0])
		"lunge":
			_lunge(targets[0])
		"thrust":
			_thrust(targets)
		"throw":
			if _elapsed >= _duration:
				_fx(ThrownSpear.new(self, _start, _dir))
				_begin("step", BASIC_REST)
		_:
			# The raised spear comes down on the release beat.
			_sprite.position.y = _rest.y - roundf(3.0 * sin(PI * _elapsed / _duration))
			if _elapsed >= _duration:
				_finish(target)
	z_index = 100 + int(global_position.y)
	queue_redraw()

## In the arena: the opponents still standing, the nearest first.
func _hostiles() -> Array[Node2D]:
	var out := super._hostiles()
	var teams := _teams()
	if teams != null:
		out = out.filter(func(node: Node2D) -> bool: return not teams.is_beaten(node))
		out.sort_custom(func(a: Node2D, b: Node2D) -> bool:
			return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return out

## The place she aims at: the nearest opponent she can see, else where she last saw one.
func _aim(targets: Array[Node2D]) -> Vector2:
	var teams := _teams()
	for node in targets:
		if teams == null or teams.is_targetable(node):
			_seen = node.global_position
			return _seen
	return _seen if _seen.is_finite() else targets[0].global_position

func _begin(what: String, seconds: float) -> void:
	move = what
	_duration = seconds
	_elapsed = 0.0
	velocity = Vector2.ZERO
	_sprite.position = _rest
	_sprite.texture = _base_art if what in ["open", "step", "lunge", "thrust"] else _cast_art
	_label.position.y = LABEL_Y
	_label.visible = true
	_label.modulate = ICE if what == "open" else Color.WHITE
	_refresh_label()

## Says the next line for `key` over her head; `always` ignores the gap.
func _say(key: String, always: bool = false) -> void:
	if not LINES.has(key) or (_line_left > 0.0 and not always):
		return
	var options: Array = LINES[key]
	var turn := int(_line_turn.get(key, 0))
	_line_turn[key] = turn + 1
	var text := String(options[turn % options.size()])
	lines_said.append(text)
	_line_left = LINE_GAP
	shout(text)

func _refresh_label() -> void:
	var title := "OPEN" if move == "open" else "%s  Lv.%d" % [_display_name(), definition.level]
	_label.text = "%s  %d/%d" % [title, health, max_health]

## Play every card before taking another hand. Distance decides the order,
## not whether a move can ever show up. Later hands contain paired attacks.
func _choose(target: Vector2) -> void:
	var stage := 3 if health * 2 <= max_health else (2 if health * 4 <= max_health * 3 else 1)
	if stage != phase:
		phase = stage
		_say("phase%d" % phase, true)
		_hand.clear()
		_field_due = phase == 3
		_basics = 0
	if _basics > 0:
		_basics -= 1
		_cast("thrust" if _in_thrust_range(target) else "throw", target)
		return
	if _field_due:
		_field_due = false
		_cast("bound", target)
		return
	_field_due = phase == 3
	if _hand.is_empty():
		if phase == 1:
			_hand.assign(["phalanx", "vault", "ring", "camera", "lunge"])
		else:
			_hand.assign(["camera", "ring", "phalanx"])
	var distance := global_position.distance_to(target)
	var power := _hand[0]
	if move == "ready":
		power = "phalanx"
	elif distance < 65.0 and _hand.has("lunge"):
		power = "lunge"
	elif distance < 65.0 and _hand.has("ring"):
		power = "ring"
	elif distance > 90.0 and _hand.has("vault"):
		power = "vault"
	elif distance > 90.0 and _hand.has("phalanx"):
		power = "phalanx"
	_hand.erase(power)
	if phase >= 2:
		match power:
			"camera": _follow = "crossfire"
			"ring": _follow = "pursue"
			"phalanx": _follow = "vault"
	_cast(power, target)

func _cast(power: String, target: Vector2) -> void:
	_start = global_position
	_dir = _start.direction_to(target) if target != _start else Vector2.DOWN
	_sprite.flip_h = _dir.x < 0.0
	if power in ["ring", "phalanx", "vault", "lunge", "camera"]:
		_say(power)
	match power:
		"ring":
			_begin(power, RING_WARN)
			_fx(SpearRing.new(self, target))
		"phalanx":
			_begin(power, PHALANX_WARN + 0.26)
			_fx(Phalanx.new(self, _start, _dir))
		"camera", "crossfire":
			var aim := target + Vector2(0, -8)
			if power == "camera":
				_screen = 0 if screens[0].distance_to(aim) < screens[1].distance_to(aim) else 1
			else:
				_screen = 1 - _screen
			if _follow == "crossfire":
				shout("Both screens. On me.")
			var shot := ScreenShot.new(_bridge, screens[_screen], aim)
			shot.damage = int(definition.camera_damage)
			var teams := _teams()
			if teams != null:
				shot.team = teams.team_of(self)
			_fx(shot)
			_begin(power, 0.85 if _follow == "crossfire" else shot.warn + 0.35)
		"lunge":
			# Sweep her real body against scenery only: she passes through
			# the MC but never through a console. Mark only the usable lane.
			var wall := KinematicCollision2D.new()
			var mask := collision_mask
			collision_mask = ArenaTeams.WALLS
			var travel := _dir * minf(LUNGE_REACH, target.distance_to(_start) + 34.0)
			if test_move(global_transform, travel, wall):
				travel = _dir * maxf(0.0, wall.get_travel().dot(_dir) - 1.0)
			collision_mask = mask
			_end = _start + travel
			_struck = false
			_begin(power, LUNGE_WARN + travel.length() / LUNGE_SPEED)
		"thrust":
			_struck = false
			_begin(power, THRUST_WARN + 0.14)
		"throw":
			_begin(power, THROW_WARN)
		"vault":
			_end = _landing(target, _dir, 44.0)
			_begin(power, PLANT + FLIGHT)
		"bound":
			# Break contact before raising the field. A clear strip across
			# the deck gives the MC a choice: chase now or read the gaps.
			_end = _landing(target, Vector2(_flank, 0), 124.0)
			_begin(power, 0.48)
		"field":
			_begin(power, FIELD_WARN + 0.32)
			var flat := (target - _start) / Vector2(1, FLAT)
			_fx(SpearField.new(self, _start, flat.angle() + _flank * PI / 6.0))
			shout("Mind your step.")

func _finish(target: Vector2) -> void:
	if has_escaped:
		return
	if not _follow.is_empty() and not (phase < 3 and health * 2 <= max_health):
		var next := _follow
		_follow = ""
		if next == "pursue":
			next = "lunge" if global_position.distance_to(target) < LUNGE_REACH else "phalanx"
		_cast(next, target)
		return
	_follow = ""
	var opening := 0.85
	if move == "vault" or move == "field":
		opening = 1.55
	elif move == "lunge" or move == "crossfire":
		opening = 1.15
	_landed = move == "vault"
	_begin("open", opening)

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if has_escaped or move == "bound" or (move == "vault" and _elapsed >= PLANT and _elapsed < _duration):
		return
	if move == "open" and amount > 0:
		_say("hurt")
	super.take_damage(roundi(amount * 1.5) if move == "open" else amount, source_position)
	_refresh_label()
	if has_escaped:
		_begin("step", 0.0)
		if is_instance_valid(_shout):
			_shout.queue_free()
		queue_redraw()

func _fx(node: Node2D) -> void:
	node.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(node)

## Near a wall turn the landing round the MC, rather than snapping it
## onto a desk or trapping the safe eye.
func _landing(target: Vector2, axis: Vector2, radius: float) -> Vector2:
	var space := get_world_2d().direct_space_state
	for i in 12:
		var angle := ceili(i / 2.0) * PI / 6.0 * (1 if i % 2 else -1)
		var spot := target + axis.rotated(angle) * radius
		if _phase_spot_clear(spot, _bridge.tiled_loader, space):
			return spot
	return _start

func _in_crown(at: Vector2) -> bool:
	var radius := at.distance_to(_end)
	return radius >= EYE and radius <= CROWN

func _vault(target: Node2D) -> void:
	var plant := PLANT if move == "vault" else 0.0
	if _elapsed < plant:
		_sprite.position.y = _rest.y + 3.0
		return
	var f := clampf((_elapsed - plant) / (_duration - plant), 0.0, 1.0)
	global_position = _start.lerp(_end, f)
	var height := roundf(46.0 * 4.0 * f * (1.0 - f))
	_sprite.position.y = _rest.y - height
	_label.position.y = LABEL_Y - height
	if f >= 1.0:
		if move == "bound":
			_cast("field", target.global_position)
			return
		_bridge.shake_camera(0.15, 2.5)
		if _in_crown(target.global_position):
			target.take_damage(int(definition.vault_damage), global_position)
		_finish(target.global_position)

func _in_lane(at: Vector2) -> bool:
	var off := at - _start
	return absf(off.dot(_dir.orthogonal())) <= LUNGE_HALF and off.dot(_dir) >= 0.0 and off.dot(_dir) <= _start.distance_to(_end) + TIP

func _lunge(target: Node2D) -> void:
	if _elapsed < LUNGE_WARN:
		_sprite.position = _rest - (_dir * 4.0 * _elapsed / LUNGE_WARN).round()
		return
	global_position = _start.move_toward(_end, (_elapsed - LUNGE_WARN) * LUNGE_SPEED)
	_sprite.position = _rest + (_dir * 4.0).round()
	var along := (target.global_position - global_position).dot(_dir)
	if not _struck and _in_lane(target.global_position) and along >= -6.0 and along <= TIP:
		_struck = true
		target.take_damage(int(definition.damage), global_position)
	if _elapsed >= _duration:
		_finish(target.global_position)

func _in_thrust_range(at: Vector2) -> bool:
	return at.distance_to(global_position) <= THRUST_REACH - 4.0

func _in_thrust(at: Vector2) -> bool:
	var off := at - _start
	return absf(off.dot(_dir.orthogonal())) <= THRUST_HALF and off.dot(_dir) >= -4.0 and off.dot(_dir) <= THRUST_REACH

## The quick thrust: she stands still, and the spear hits everyone in its short lane once.
func _thrust(targets: Array[Node2D]) -> void:
	if _elapsed < THRUST_WARN:
		_sprite.position = _rest - (_dir * 3.0 * _elapsed / THRUST_WARN).round()
		return
	_sprite.position = _rest + (_dir * 5.0).round()
	if not _struck:
		_struck = true
		for node in targets:
			if _in_thrust(node.global_position):
				node.take_damage(int(definition.thrust_damage), global_position)
	if _elapsed >= _duration:
		_begin("step", BASIC_REST)

## As for Dvornik: Evade can read only a blow that is actually lined up.
func seconds_until_hit(target: Node2D) -> float:
	var at := target.global_position
	var soonest := INF
	if move == "vault" and _in_crown(at):
		soonest = _duration - _elapsed
	if move == "lunge" and not _struck and _in_lane(at):
		var along := (at - global_position).dot(_dir)
		if along >= 0.0:
			soonest = maxf(0.0, LUNGE_WARN - _elapsed) + maxf(0.0, along - TIP) / LUNGE_SPEED
	if move == "thrust" and not _struck and _in_thrust(at):
		soonest = maxf(0.0, THRUST_WARN - _elapsed)
	if move == "throw":
		var off := at - _start
		if absf(off.dot(_dir.orthogonal())) <= THROW_HIT and off.dot(_dir) >= 0.0 and off.dot(_dir) <= THROW_RANGE:
			soonest = maxf(0.0, THROW_WARN - _elapsed) + off.dot(_dir) / THROW_SPEED
	for fx in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if fx is ThrownSpear or fx is SpearRing or fx is Phalanx or fx is SpearField:
			soonest = minf(soonest, fx.seconds_to(at))
		elif fx is FlagshipWorld.CameraSpear:
			var off: Vector2 = at + Vector2(0, -8) - fx.from
			var along := off.dot(fx.dir)
			if absf(off.dot(fx.dir.orthogonal())) <= FlagshipWorld.CAMERA_HIT and along >= fx.travelled and along <= fx.reach:
				soonest = minf(soonest, maxf(0.0, fx.warn) + (along - fx.travelled) / FlagshipWorld.CAMERA_SPEED)
	return soonest

# ---------- pose, floor markings and impacts ----------

static func hoop(item: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	item.draw_arc(at, r, 0.0, TAU, 48, INK, 3.0)
	item.draw_arc(at, r, 0.0, TAU, 48, color, 1.0)

static func flying(item: CanvasItem, tex: Texture2D, tip: Vector2, dir: Vector2) -> void:
	item.draw_set_transform(tip.round(), dir.angle() + PI * 0.5)
	item.draw_texture_rect_region(tex, Rect2(-2, 0, 5, 27), Rect2(0, 0, 5, 27))
	item.draw_set_transform(Vector2.ZERO, 0.0)

static func upright(item: CanvasItem, tex: Texture2D, foot: Vector2, h: float) -> void:
	var height := roundf(h)
	if height > 0.0:
		item.draw_texture_rect_region(tex, Rect2(foot.round() + Vector2(-2, -height), Vector2(5, height)), Rect2(0, 0, 5, height))

func _draw() -> void:
	if has_escaped:
		return
	var f := _elapsed / _duration
	match move:
		"open":
			# Broken ice-blue guard. Its two halves drain towards the feet.
			for side in [-1, 1]:
				var p := Vector2(side * 13, -3)
				draw_line(p, p + Vector2(side * 4, -4), ICE, 2.0)
				draw_line(p, p + Vector2(-side * 12 * (1.0 - f), 0), ICE, 2.0)
			if _landed and _elapsed < 0.36:
				var radius := lerpf(EYE, CROWN, minf(1, _elapsed / 0.14))
				draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(SPARK, 1.0 - _elapsed / 0.36), 2.0)
				for i in 16:
					var foot := Vector2.from_angle(i * TAU / 16) * 44.0
					upright(self, _spear, foot, 22.0 * sin(PI * _elapsed / 0.36))
			if _elapsed < 0.3:
				for i in 12:
					var d := Vector2.from_angle(i * TAU / 12.0) * Vector2(1, FLAT)
					draw_line(d * (9 + _elapsed * 76), d * (14 + _elapsed * 60), SPARK, 1.0)
		"vault":
			var at := _end - global_position
			draw_arc(at, (CROWN + EYE) / 2.0, 0, TAU, 64, Color(GOLD, 0.24), CROWN - EYE)
			hoop(self, at, CROWN, GOLD)
			hoop(self, at, EYE, ICE)
			for i in 16:
				var d := Vector2.from_angle(i * TAU / 16.0)
				draw_line(at + d * (CROWN - 5), at + d * CROWN, SPARK, 2.0)
				draw_rect(Rect2(at + d * lerpf(CROWN, EYE, f), Vector2(2, 2)), SPARK)
			if _elapsed >= PLANT:
				draw_line(Vector2(-7, 0), Vector2(7, 0), INK, 3.0)
				var tip := Vector2(-9 if _sprite.flip_h else 9, _sprite.position.y + 38)
				flying(self, _spear, tip, Vector2.DOWN)
				for i in 5:
					var trail := tip - _dir * (i * 4 + 4)
					draw_rect(Rect2(trail, Vector2(2, 2)), GOLD)
		"lunge":
			var side := _dir.orthogonal()
			var finish := _end - global_position + _dir * TIP
			if _elapsed < LUNGE_WARN:
				draw_line(Vector2.ZERO, finish, Color(GOLD, 0.25), LUNGE_HALF * 2.0)
				for s in [-1, 1]:
					var edge: Vector2 = side * s * LUNGE_HALF
					draw_line(edge, finish + edge, GOLD, 1.0)
					var arrow := finish * (_elapsed / LUNGE_WARN)
					draw_line(arrow - _dir * 7.0 + edge, arrow, SPARK, 2.0)
			else:
				for s in [-1, 1]:
					var edge: Vector2 = side * s * 6.0
					draw_line(edge + _start - global_position, edge, Color(GOLD, 0.65), 2.0)
			flying(self, _spear, _dir * (TIP if _elapsed >= LUNGE_WARN else 13.0) + Vector2(0, -8), _dir)
		"thrust":
			var ready := _elapsed < THRUST_WARN
			if ready:
				draw_line(_dir * 10.0, _dir * THRUST_REACH, Color(GOLD, 0.25), THRUST_HALF * 2.0)
				for s in [-1, 1]:
					var edge: Vector2 = _dir.orthogonal() * s * THRUST_HALF
					draw_line(_dir * 10.0 + edge, _dir * THRUST_REACH + edge, GOLD, 1.0)
			else:
				draw_line(_dir * 12.0 + Vector2(0, -8), _dir * THRUST_REACH + Vector2(0, -8), Color(SPARK, 0.7), 3.0)
			flying(self, _spear, _dir * (14.0 if ready else THRUST_REACH) + Vector2(0, -8), _dir)
		"throw":
			draw_dashed_line(_dir * 12.0, _dir * THROW_RANGE * f, Color(GOLD, 0.7), 1.0, 5.0)
			flying(self, _spear, _dir * (16.0 - 8.0 * f) + Vector2(0, -20), _dir)
		"bound":
			draw_line(Vector2(-7, 0), Vector2(7, 0), INK, 3.0)
			for i in 6:
				var p := _start.lerp(_end, maxf(0, f - i * 0.045)) - global_position
				draw_rect(Rect2(p.round() + Vector2(0, -4), Vector2(3, 1)), GOLD)
		"ready", "step":
			pass
		_:
			for i in 10:
				var d := Vector2.from_angle(i * TAU / 10 + f * PI)
				var p := Vector2(0, -17) + d * (20.0 - f * 6.0)
				draw_rect(Rect2(p.round(), Vector2(2, 2)), GOLD if i % 2 else SPARK)

# ---------- deck effects; the world holds their clock along with hers ----------

## Keep the Brain's projectile, but give each screen its own closing sight
## and keep the path ahead visible during the longer flight from the far wall.
class ScreenShot extends FlagshipWorld.CameraSpear:
	var lock: Vector2

	func _init(bridge: GameWorld, screen: Vector2, aim: Vector2) -> void:
		super(bridge, screen, aim)
		lock = aim
		reach = maxf(reach, from.distance_to(aim) + 52.0)
		z_index = 4000

	func _draw() -> void:
		var red := Color("ff5350")
		if warn > 0.0:
			super._draw()
			SevinaBoss.hoop(self, lock, FlagshipWorld.CAMERA_HIT + warn * 7.0, red)
			SevinaBoss.hoop(self, from, 7.0, red)
			draw_line(from - Vector2(10, 0), from + Vector2(10, 0), red)
			draw_line(from - Vector2(0, 10), from + Vector2(0, 10), red)
		else:
			var point := from + dir * travelled
			draw_dashed_line(point, from + dir * reach, Color(red, 0.65), 1.0, 6.0)
			draw_line(point - dir * 36.0, point, red, 2.0)

class DeckEffect extends Node2D:
	var boss: SevinaBoss

	func _init(by: SevinaBoss, at: Vector2) -> void:
		boss = by
		position = at
		z_index = 60
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss) or boss.has_escaped:
			queue_free()
		elif boss.is_physics_processing():
			advance(delta)
			queue_redraw()

	func advance(_delta: float) -> void:
		pass

class SpearRing extends DeckEffect:
	var warn := SevinaBoss.RING_WARN

	func seconds_to(at: Vector2) -> float:
		var p := (at - global_position) / Vector2(1, SevinaBoss.FLAT)
		return warn if warn > 0.0 and p.length() <= SevinaBoss.RING_RADIUS else INF

	func advance(delta: float) -> void:
		if warn > 0.0 and warn <= delta:
			z_index = 100 + int(position.y)
			for node in boss._hostiles():
				if seconds_to(node.global_position) < INF:
					node.take_damage(int(boss.definition.ring_damage), global_position)
		warn -= delta
		if warn < -0.5:
			queue_free()

	func _draw() -> void:
		var r := SevinaBoss.RING_RADIUS
		if warn > 0.0:
			draw_set_transform(Vector2.ZERO, 0, Vector2(1, SevinaBoss.FLAT))
			draw_circle(Vector2.ZERO, r, Color(SevinaBoss.GOLD, 0.22))
			SevinaBoss.hoop(self, Vector2.ZERO, r, SevinaBoss.GOLD)
			draw_arc(Vector2.ZERO, r * warn / SevinaBoss.RING_WARN, 0, TAU, 36, SevinaBoss.SPARK, 2.0)
			return
		var height := 22.0 * clampf(minf(-warn * 12.0, (0.5 + warn) * 6.0), 0, 1)
		for i in 9:
			var foot := Vector2.from_angle(TAU * i / 9.0) * Vector2(r, r * SevinaBoss.FLAT)
			SevinaBoss.upright(self, boss._spear, foot, height)

class Phalanx extends DeckEffect:
	var dir: Vector2
	var warn := SevinaBoss.PHALANX_WARN
	var travelled := 0.0
	var hit := false

	func _init(by: SevinaBoss, at: Vector2, toward: Vector2) -> void:
		super(by, at)
		dir = toward
		z_index = 4000

	func seconds_to(at: Vector2) -> float:
		var off := at - global_position
		var along := off.dot(dir)
		if hit or along < maxf(0, travelled - 30.0) or along > SevinaBoss.PHALANX_LENGTH or absf(off.dot(dir.orthogonal())) > SevinaBoss.PHALANX_WIDTH / 2:
			return INF
		return maxf(0, warn) + maxf(0.0, along - travelled) / SevinaBoss.PHALANX_SPEED

	func advance(delta: float) -> void:
		if warn > 0.0:
			warn -= delta
			return
		travelled += SevinaBoss.PHALANX_SPEED * delta
		for node in boss._hostiles():
			if seconds_to(node.global_position) == 0.0:
				hit = true
				node.take_damage(int(boss.definition.phalanx_damage), global_position + dir * travelled)
		if travelled >= SevinaBoss.PHALANX_LENGTH:
			queue_free()

	func _draw() -> void:
		var side := dir.orthogonal()
		var half := SevinaBoss.PHALANX_WIDTH * 0.5
		var front := dir * travelled
		var end := dir * SevinaBoss.PHALANX_LENGTH
		draw_line(front, end, Color(SevinaBoss.GOLD, 0.12), half * 2.0)
		for s in [-1, 1]:
			var edge: Vector2 = side * s * half
			draw_dashed_line(front + edge, end + edge, SevinaBoss.GOLD, 1.0, 7.0)
		for rank in 3:
			for file in 4:
				var p := front - dir * (rank * 10.0) + side * ((file - 1.5) * 10.0) + Vector2(0, -8)
				if warn > 0.0:
					p += dir * (16.0 - 20.0 * warn / SevinaBoss.PHALANX_WARN)
				elif rank == 2:
					draw_line(p - dir * 22, p - dir * 38, SevinaBoss.GOLD, 1.0)
				SevinaBoss.flying(self, boss._spear, p, dir)

## Her basic attack from a distance: one spear, straight along the aimed line. It stops
## at the first opponent, wall or desk.
class ThrownSpear extends DeckEffect:
	var dir: Vector2
	var travelled := 10.0
	var stuck := 0.0

	func _init(by: SevinaBoss, at: Vector2, toward: Vector2) -> void:
		super(by, at)
		dir = toward
		z_index = 4000

	func seconds_to(at: Vector2) -> float:
		var off := at - global_position
		var along := off.dot(dir)
		if stuck > 0.0 or along < travelled - 12.0 or along > SevinaBoss.THROW_RANGE or absf(off.dot(dir.orthogonal())) > SevinaBoss.THROW_HIT:
			return INF
		return maxf(0.0, along - travelled) / SevinaBoss.THROW_SPEED

	func advance(delta: float) -> void:
		if stuck > 0.0:
			stuck -= delta
			if stuck <= 0.0:
				queue_free()
			return
		travelled += SevinaBoss.THROW_SPEED * delta
		for node in boss._hostiles():
			if seconds_to(node.global_position) == 0.0:
				node.take_damage(int(boss.definition.throw_damage), global_position + dir * (travelled - 12.0))
				queue_free()
				return
		if travelled >= SevinaBoss.THROW_RANGE or not boss._bridge.tiled_loader.is_walkable_position(global_position + dir * travelled):
			stuck = 0.4

	func _draw() -> void:
		var tip := dir * travelled + Vector2(0, -8)
		if stuck <= 0.0:
			draw_line(tip - dir * 28.0, tip - dir * 44.0, SevinaBoss.GOLD, 1.0)
		SevinaBoss.flying(self, boss._spear, tip, dir)

class SpearField extends DeckEffect:
	var t := -SevinaBoss.FIELD_WARN
	var spots: Array[Vector2] = []
	var times: Array[float] = []
	var gaps: Array[Vector2] = []
	var hit := false
	var last := 0.0
	var first_radius := INF

	func _init(by: SevinaBoss, at: Vector2, toward: float) -> void:
		super(by, at)
		for i in 3:
			gaps.append(Vector2.from_angle(toward + TAU * i / 3.0))
		for row in range(-10, 11):
			for col in range(-13, 14):
				var p := Vector2(col * 14 + (7 if row % 2 else 0), row * 10)
				var flat := p / Vector2(1, SevinaBoss.FLAT)
				var r := flat.length()
				if r > SevinaBoss.FIELD_RADIUS or r < 24.0 or _in_gap(flat):
					continue
				if not boss._bridge.tiled_loader.is_walkable_position(at + p):
					continue
				spots.append(p)
				times.append(r)
				first_radius = minf(first_radius, r)
		# No rings or rounding. On release the nearest spear is already
		# firing; every other one follows by its exact extra travel time.
		for i in times.size():
			times[i] = (times[i] - first_radius) / SevinaBoss.FIELD_SPEED
			last = maxf(last, times[i])

	func _in_gap(flat: Vector2) -> bool:
		for axis in gaps:
			if flat.dot(axis) > 0.0 and absf(flat.dot(axis.orthogonal())) < SevinaBoss.FIELD_GAP_WIDTH:
				return true
		return false

	func seconds_to(at: Vector2) -> float:
		if hit:
			return INF
		var soonest := INF
		var p := at - global_position
		for i in spots.size():
			if times[i] > t and p.distance_squared_to(spots[i]) <= SevinaBoss.FIELD_HIT ** 2:
				soonest = minf(soonest, times[i] - t)
		return soonest

	func advance(delta: float) -> void:
		if t < 0.0 and t + delta >= 0.0:
			boss._bridge.shake_camera(0.12, 1.6)
		if not hit and t <= last:
			for node in boss._hostiles():
				if seconds_to(node.global_position) <= delta:
					hit = true
					node.take_damage(int(boss.definition.field_damage), node.global_position)
		t += delta
		if t > last + SevinaBoss.FIELD_STAND:
			queue_free()

	func _draw() -> void:
		if t < last and not spots.is_empty():
			if t < 0.0:
				draw_set_transform(Vector2.ZERO, 0, Vector2(1, SevinaBoss.FLAT))
				SevinaBoss.hoop(self, Vector2.ZERO, first_radius - 20.0 * t / SevinaBoss.FIELD_WARN, SevinaBoss.GOLD)
				draw_set_transform(Vector2.ZERO, 0)
			for axis in gaps:
				var ray := axis * Vector2(1, SevinaBoss.FLAT)
				for r in range(24, int(SevinaBoss.FIELD_RADIUS), 9):
					if boss._bridge.tiled_loader.is_walkable_position(global_position + ray * r):
						draw_rect(Rect2((ray * r).round(), Vector2(2, 2)), SevinaBoss.ICE)
			for i in spots.size():
				var until := times[i] - t
				if until <= 0.0:
					continue
				var p := spots[i]
				draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), SevinaBoss.INK)
				draw_rect(Rect2(p, Vector2.ONE), SevinaBoss.GOLD)
				if until < 0.45:
					draw_line(p - Vector2(2, 0), p + Vector2(2, 0), SevinaBoss.SPARK, 1.0)
					draw_line(p, p - Vector2(0, 5 - until * 10), SevinaBoss.GOLD, 1.0)
		for i in spots.size():
			var since := t - times[i]
			if since < 0.0 or since > SevinaBoss.FIELD_STAND:
				continue
			var h := 20.0 * minf(1, since * 14.0) * (1.0 - since / SevinaBoss.FIELD_STAND)
			SevinaBoss.upright(self, boss._spear, spots[i], h)
