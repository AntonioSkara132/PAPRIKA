class_name HeemobBoss
extends SokolEnemy

## HeeMob, headhunter and inventor, on the stage of her own ship (HeemobChapter). She keeps at
## STAND_OFF from whoever is nearest, walking backwards. The record under everyone's feet is a
## weapon too, hers and theirs: see HeemobStage.
##
## - Glide: a cyan arrow for GLIDE_WARN, then she slides away along it, facing them. Somebody who
##   stands in her way stops her: she is dizzy for BUMP_SECONDS.
## - Lean: a blow from close by finds her bent back, held by her magnet shoes, and misses. She stays
##   down for LEAN_SECONDS, can't move, and a second blow then does LEAN_SHARE of its damage. She
##   can't lean again for LEAN_WAIT. A Phase Strike goes through the lean.
## - Glove: a beam in front of her for GLOVE_WARN; then the magnet pulls the weapon out of the hands
##   of whoever stands in it (DroppedWeapon). Wood isn't pulled: then it only tugs ("tug_damage").
## - Spin: a ring round her, SPIN_WARN: "damage".
## - Hat: a lane, HAT_WARN; the hat flies out along it and back: "hat_damage" each way.
##
## - Dance: she slides to the middle of the record, past everybody (this glide nobody stops),
##   strikes a pose for DANCE_WARN, and dances for DANCE_SECONDS while the record turns under
##   everyone else (HeemobStage). Below half her health it turns back halfway. She can't lean while she
##   dances and spins at whoever comes close; afterwards she is dizzy for DANCE_DIZZY.
##
## Each of these shows where it will land first. Her health never reaches 0: `beaten` is emitted at
## 1. `halved` comes once, at half of it.

signal beaten
signal halved
signal disarmed_somebody(who: Node2D)

const STAND_OFF := 62.0
const GLIDE_WARN := 0.4
const GLIDE_LENGTH := 120.0
const GLIDE_SPEED := 250.0
const GLIDE_WIDTH := 11.0
const GLIDE_WAIT := Vector2(2.6, 4.0)
const BUMP_SECONDS := 1.3
const LEAN_SECONDS := 0.8
const LEAN_WAIT := 1.8
const LEAN_SHARE := 1.5
const LEAN_REACH := 62.0
const GLOVE_WARN := 0.8
const GLOVE_LENGTH := 135.0
const GLOVE_WIDTH := 13.0
const GLOVE_WAIT := 9.0
const SPIN_WARN := 0.5
const SPIN_RADIUS := 36.0
const HAT_WARN := 0.5
const HAT_LENGTH := 150.0
const HAT_WIDTH := 10.0
const HAT_SPEED := 240.0
const DANCE_WARN := 1.1
const DANCE_SECONDS := 6.0
const DANCE_DIZZY := 1.2
const DANCE_WAIT := Vector2(12.0, 14.0)      # from the start of one to the next
const DANCE_SPIN_WAIT := 1.6
const DANCE_STEPS := ["heemob_kick", "heemob_pose", "heemob", "heemob_kick", "heemob", "heemob_pose"]
const ATTACK_WAIT := Vector2(1.5, 2.2)
const RED := Color(1.0, 0.25, 0.3, 0.6)
const CYAN := Color("6fe0f0")
const ART := "res://assets/art/dijkhaven/heemob/%s.png"

var stage: Node2D                  # HeemobStage
var attack := ""                   # what is being warned of
var pose := "heemob"
var done := false
var half := false
var stats := {"leans": 0, "bumps": 0, "disarms": 0, "glides": 0, "shocks": 0, "dances": 0}
var _aim := Vector2.ZERO
var _warn_left := 0.0
var _warn_node: Node2D
var _attack_in := 1.6
var _glide_in := 2.5
var _glide_left := 0.0
var _glide_way := Vector2.ZERO
var _lean_left := 0.0
var _lean_wait := 0.0
var _glove_wait := 4.0
var _dizzy := 0.0
var _time := 0.0
var _hat: Hat
var _dance_wait := 5.0
var _dance_warn := 0.0
var _dance_left := 0.0
var _to_dance := false             # this glide goes to the middle
var _turned_back := false

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.0

func leaning() -> bool:
	return _lean_left > 0.0

func dizzy() -> bool:
	return _dizzy > 0.0

func gliding() -> bool:
	return _glide_left > 0.0

func dancing() -> bool:
	return _dance_warn > 0.0 or _dance_left > 0.0

# ---------- hits ----------

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if done or amount <= 0:
		return
	if leaning():
		amount = roundi(amount * LEAN_SHARE)
	elif _can_lean() and not GameData.phased_blow and source_position != Vector2.ZERO and source_position.distance_to(global_position) <= LEAN_REACH:
		_lean(source_position)
		return
	_hurt(GameData.armored_damage(amount, int(definition.get("armor", 0))), source_position)

func _can_lean() -> bool:
	return _lean_wait <= 0.0 and not dizzy() and not gliding() and not dancing() and attack == ""

func _lean(from: Vector2) -> void:
	stats["leans"] = int(stats["leans"]) + 1
	_lean_left = LEAN_SECONDS
	_lean_wait = LEAN_WAIT
	velocity = Vector2.ZERO
	_show("heemob_lean", global_position.x < from.x)
	shout(["Whoo!", "Missed me!", "Look, no hands!"][_rng.randi() % 3])
	GameAudio.play("swing")

## The record's shock, hers as much as anybody's: no armour helps, and it stops whatever she does.
func shocked(amount: int) -> void:
	if done:
		return
	stats["shocks"] = int(stats["shocks"]) + 1
	_stun(1.0)
	shout("Ow! My own floor!")
	_hurt(amount, Vector2.ZERO)

func _hurt(applied: int, source_position: Vector2) -> void:
	health = maxi(1, health - applied)
	if applied > 0:
		GameState.note_hit(self, source_position)
		GameAudio.hurt(enemy_id, false)
		_sprite.modulate = Color(1.0, 0.5, 0.5)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.22)
	_label.visible = true
	_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), int(definition.get("level", 1)), health, max_health]
	if health <= 1:
		done = true
		_cancel()
		_show("heemob")
		beaten.emit()
	elif not half and health * 2 <= max_health:
		half = true
		halved.emit()

func _stun(seconds: float) -> void:
	_cancel()
	_dizzy = seconds
	_show("heemob")

func _cancel() -> void:
	attack = ""
	_warn_left = 0.0
	_glide_left = 0.0
	_lean_left = 0.0
	_to_dance = false
	if dancing():
		_dance_warn = 0.0
		_dance_left = 0.0
		stage.call("wind_down")
	velocity = Vector2.ZERO
	_clear_warning()

# ---------- each frame ----------

func _physics_process(delta: float) -> void:
	z_index = 100 + int(global_position.y)
	if done:
		velocity = Vector2.ZERO
		return
	_time += delta
	_lean_wait = maxf(0.0, _lean_wait - delta)
	_glove_wait = maxf(0.0, _glove_wait - delta)
	_dance_wait = maxf(0.0, _dance_wait - delta)
	_sprite.rotation = 0.0
	if _dizzy > 0.0:
		_dizzy -= delta
		_sprite.rotation = 0.12 * sin(_time * 14.0)
		return
	if _lean_left > 0.0:
		_lean_left -= delta
		if _lean_left <= 0.0:
			_show("heemob")
		return
	if _glide_left > 0.0:
		_step_glide(delta)
		return
	if dancing():
		_step_dance(delta)
		return
	if _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			_release()
		return
	_attack_in -= delta
	_glide_in -= delta
	var target := _target()
	if target == null:
		velocity = Vector2.ZERO
		return
	_face(target.global_position)
	if _dance_wait <= 0.0 and stage != null:
		# First the hat has to come back, and the weapon on the floor to its owner.
		if is_instance_valid(_hat) or DroppedWeapon.any(get_tree()):
			_walk(target)
		else:
			_go_dance()
		return
	# Off a slice that is about to light up, more often than not.
	if stage != null and float(stage.call("seconds_until_shock", global_position)) < GLIDE_WARN + 0.25 and _glide_in < 2.4 and _begin_glide(target):
		return
	if _glide_in <= 0.0 and _begin_glide(target):
		return
	if _attack_in <= 0.0:
		_begin(_choose(target), target)
		return
	_walk(target)

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

## Backwards round the record, facing them.
func _walk(target: Node2D) -> void:
	var away := global_position - target.global_position
	var distance := away.length()
	var way := away.normalized().orthogonal() * (1.0 if int(_time / 3.0) % 2 == 0 else -1.0)
	if distance < STAND_OFF - 10.0:
		way = (way * 0.5 + away.normalized()).normalized()
	elif distance > STAND_OFF + 14.0:
		way = (way * 0.5 - away.normalized()).normalized()
	velocity = way * float(definition.get("speed", 62.0))
	if not _walkable(global_position + way * 10.0):
		velocity = velocity.rotated(PI * 0.6)
	move_and_slide()

func _walkable(at: Vector2) -> bool:
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	return world == null or world.tiled_loader.is_walkable_position(at)

# ---------- the glide ----------

## Slides away from `target`; false when there is no room.
func _begin_glide(target: Node2D) -> bool:
	var away := (global_position - target.global_position).normalized()
	var best := 0.0
	for k in 9:
		var way := away.rotated((k - 4) * 0.42)
		var room := 0.0
		while room < GLIDE_LENGTH and _walkable(global_position + way * (room + 10.0)):
			room += 10.0
		if stage != null and float(stage.call("seconds_until_shock", global_position + way * room)) < 1.2:
			room *= 0.4
		room *= 1.0 - 0.06 * absf(k - 4.0)
		if room > best:
			best = room
			_glide_way = way * room
	_glide_in = _rng.randf_range(GLIDE_WAIT.x, GLIDE_WAIT.y) * (0.75 if half else 1.0)
	if best < 40.0:
		return false
	attack = "glide"
	_warn_left = GLIDE_WARN
	velocity = Vector2.ZERO
	_warn_node = _fx(Arrow.new(global_position, _glide_way))
	return true

func _step_glide(delta: float) -> void:
	_glide_left -= delta
	if _to_dance:
		global_position = global_position.move_toward(_middle(), GLIDE_SPEED * delta)
		if _glide_left <= 0.0:
			_to_dance = false
			_start_dance()
		return
	velocity = _glide_way.normalized() * GLIDE_SPEED
	move_and_slide()
	for node in _hostiles():
		var ahead := node.global_position - global_position
		if ahead.length() <= GLIDE_WIDTH + 5.0 and ahead.dot(_glide_way) > 0.0:
			_bump()
			return
	# A Ground Wall in the way does it too.
	if get_slide_collision_count() > 0 and _glide_left > 0.08:
		_bump()
		return
	if _glide_left <= 0.0:
		velocity = Vector2.ZERO
		_attack_in = minf(_attack_in, 0.35)

func _bump() -> void:
	stats["bumps"] = int(stats["bumps"]) + 1
	_stun(BUMP_SECONDS)
	shout("Oof! Who put you there?")
	GameAudio.play("hit")

# ---------- the dance ----------

func _middle() -> Vector2:
	return stage.global_position + HeemobStage.CENTRE

func _go_dance() -> void:
	_glide_way = _middle() - global_position
	if _glide_way.length() < 14.0:
		_start_dance()
		return
	_to_dance = true
	attack = "glide"
	_warn_left = GLIDE_WARN
	velocity = Vector2.ZERO
	_warn_node = _fx(Arrow.new(global_position, _glide_way))

func _start_dance() -> void:
	stats["dances"] = int(stats["dances"]) + 1
	_dance_wait = _rng.randf_range(DANCE_WAIT.x, DANCE_WAIT.y)
	_dance_warn = DANCE_WARN
	_turned_back = false
	_attack_in = DANCE_SPIN_WAIT
	_show("heemob_pose")
	stage.call("wind_up")
	shout("Everybody dance!" if int(stats["dances"]) == 1 else "Now both ways!")
	GameAudio.play("click")

func _step_dance(delta: float) -> void:
	velocity = Vector2.ZERO
	if _dance_warn > 0.0:
		_dance_warn -= delta
		if _dance_warn <= 0.0:
			_dance_left = DANCE_SECONDS
			stage.call("spin")
			GameAudio.play("chain")
		return
	_dance_left -= delta
	if half and not _turned_back and _dance_left <= DANCE_SECONDS * 0.5:
		_turned_back = true
		stage.call("turn_back")
		shout("And back!")
		GameAudio.play("chain")
	if _dance_left <= 0.0:
		_stun(DANCE_DIZZY)
		stage.call("wind_down")
		shout("Whew! ...Is it me, or the floor?")
		return
	var step := int((DANCE_SECONDS - _dance_left) / 0.25)
	_show(DANCE_STEPS[step % DANCE_STEPS.size()], step / DANCE_STEPS.size() % 2 == 1)
	if _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			_release()
		return
	_attack_in -= delta
	var target := _target()
	if _attack_in <= 0.0 and _dance_left > SPIN_WARN and target != null and global_position.distance_to(target.global_position) < SPIN_RADIUS + 8.0:
		_begin("spin", target)
		_attack_in = DANCE_SPIN_WAIT

# ---------- attacks ----------

func _choose(target: Node2D) -> String:
	var distance := global_position.distance_to(target.global_position)
	if _glove_wait <= 0.0 and distance < GLOVE_LENGTH - 15.0 and not DroppedWeapon.any(get_tree()):
		return "glove"
	if distance < SPIN_RADIUS and _rng.randf() < 0.7:
		return "spin"
	return "hat" if not is_instance_valid(_hat) else ("spin" if distance < SPIN_RADIUS else "glide")

func _begin(which: String, target: Node2D) -> void:
	_attack_in = _rng.randf_range(ATTACK_WAIT.x, ATTACK_WAIT.y) * (0.8 if half else 1.0)
	if which == "glide":
		_begin_glide(target)
		return
	attack = which
	_aim = target.global_position
	velocity = Vector2.ZERO
	match which:
		"spin":
			_warn_left = SPIN_WARN
			_warn_node = _fx(FlagshipAdmin.Ring.new(global_position, SPIN_RADIUS, RED, self))
		"hat":
			_warn_left = HAT_WARN
			_warn_node = _lane(HAT_LENGTH, HAT_WIDTH, RED)
		"glove":
			_warn_left = GLOVE_WARN
			_glove_wait = GLOVE_WAIT
			_show("heemob_glove", _aim.x < global_position.x)
			_warn_node = _lane(GLOVE_LENGTH, GLOVE_WIDTH, Color(CYAN, 0.7))
			GameAudio.play("click")

func _lane(length: float, half_width: float, colour: Color) -> Node2D:
	var way := Line2D.new()
	way.width = half_width * 2.0
	way.default_color = Color(colour, colour.a * 0.5)
	way.points = PackedVector2Array([global_position, _end_of(length)])
	way.z_index = 60
	return _fx(way)

func _end_of(length: float) -> Vector2:
	return global_position + (_aim - global_position).normalized() * length

func _in_lane(node: Node2D, length: float, half_width: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(node.global_position, global_position, _end_of(length)).distance_to(node.global_position) <= half_width

func _release() -> void:
	_clear_warning()
	var which := attack
	attack = ""
	match which:
		"glide":
			stats["glides"] = int(stats["glides"]) + 1
			_glide_left = _glide_way.length() / GLIDE_SPEED
			GameAudio.play("swing")
		"spin":
			for node in _hostiles():
				if node.global_position.distance_to(global_position) <= SPIN_RADIUS:
					node.take_damage(int(definition.get("damage", 26)), global_position)
			SlashArc.swing(get_parent(), global_position, Vector2.RIGHT, SPIN_RADIUS, true)
			SlashArc.swing(get_parent(), global_position, Vector2.LEFT, SPIN_RADIUS, true)
			var turn := _sprite.create_tween()
			for k in 4:
				turn.tween_callback(func() -> void: _sprite.flip_h = not _sprite.flip_h)
				turn.tween_interval(0.06)
		"hat":
			_show("heemob_bare")
			_hat = _fx(Hat.new(self, _end_of(HAT_LENGTH))) as Hat
			GameAudio.play("swing")
		"glove":
			_show("heemob")
			GameAudio.play("chain")
			for node in _hostiles():
				if _in_lane(node, GLOVE_LENGTH, GLOVE_WIDTH):
					_pull(node)

## The magnet on somebody: the weapon flies past her and lands on the record.
func _pull(node: Node2D) -> void:
	var item := metal_weapon(node)
	if node is Player and (node as Player).is_phasing() or node is DonatFighter and (node as DonatFighter).evading():
		return
	if item.is_empty() or bool(node.get("disarmed")):
		node.take_damage(int(definition.get("tug_damage", 10)), global_position)
		if item.is_empty():
			shout("Wood? Who brings wood?")
		return
	stats["disarms"] = int(stats["disarms"]) + 1
	shout("I'll take that!")
	var way := (global_position - node.global_position).normalized()
	var spot := node.global_position
	for length: float in [110.0, 95.0, 80.0, 65.0, 50.0]:
		for turn: float in [0.3, -0.3, 0.8, -0.8, 1.4, -1.4]:
			var there := node.global_position + way.rotated(turn) * length
			if spot == node.global_position and _walkable(there):
				spot = there
	_fx(DroppedWeapon.new(self, node, item, spot))
	disarmed_somebody.emit(node)

## The weapon the magnet can pull from `node`: "" for wood and empty hands.
static func metal_weapon(node: Node) -> String:
	var id := "iron_sword" if node is DonatFighter else (String(GameState.equipment.get("weapon", "")) if node is Player else "")
	return "" if id.begins_with("wood") or id.contains("bow") or id.contains("club") or id == "stick" else id

func seconds_until_hit(target: Node2D) -> float:
	var soonest := float(stage.call("seconds_until_shock", target.global_position)) if stage != null else INF
	if _warn_left > 0.0:
		match attack:
			"spin":
				if target.global_position.distance_to(global_position) <= SPIN_RADIUS:
					soonest = minf(soonest, _warn_left)
			"hat":
				if _in_lane(target, HAT_LENGTH, HAT_WIDTH):
					soonest = minf(soonest, _warn_left)
			"glove":
				if _in_lane(target, GLOVE_LENGTH, GLOVE_WIDTH):
					soonest = minf(soonest, _warn_left)
	return soonest

# ---------- looks ----------

func _show(picture: String, flip: bool = false) -> void:
	pose = picture
	_sprite.texture = load(ART % picture)
	_sprite.flip_h = flip
	var size := _sprite.texture.get_size()
	_sprite.position = Vector2(-size.x * 0.5, -size.y + 2.0)
	if picture == "heemob_kick":
		_sprite.position.x = -18.0
	elif picture == "heemob_glove":
		_sprite.position.x = -18.0
	elif picture == "heemob_lean":          # her feet stay where they were
		_sprite.position.x = -18.0 if not flip else -42.0
	_sprite.offset = Vector2.ZERO

func _face(at: Vector2) -> void:
	if pose in ["heemob", "heemob_bare"]:
		_sprite.flip_h = at.x < global_position.x

func hat_is_back() -> void:
	if pose == "heemob_bare" and not done:
		_show("heemob", _sprite.flip_h)

func _clear_warning() -> void:
	if is_instance_valid(_warn_node):
		_warn_node.queue_free()
	_warn_node = null

func _fx(node: Node2D) -> Node2D:
	node.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(node)
	return node

## The way she is about to slide.
class Arrow extends Node2D:
	var way := Vector2.ZERO

	func _init(at: Vector2, along: Vector2) -> void:
		position = at
		way = along
		z_index = 60

	func _draw() -> void:
		var side := way.orthogonal().normalized()
		var tip := way.normalized() * 12.0
		draw_line(Vector2.ZERO, way - tip, Color(HeemobBoss.CYAN, 0.5), 5.0)
		draw_colored_polygon(PackedVector2Array([way, way - tip + side * 8.0, way - tip - side * 8.0]), Color(HeemobBoss.CYAN, 0.8))

## Her hat on its way out and back to her. It waits while the fight is held.
class Hat extends Node2D:
	var boss: HeemobBoss
	var out := Vector2.ZERO
	var back := false
	var _hit: Array = []
	var _picture: Sprite2D

	func _init(by: HeemobBoss, far: Vector2) -> void:
		boss = by
		position = by.global_position
		out = far
		z_index = 4000
		_picture = Sprite2D.new()
		_picture.texture = load(HeemobBoss.ART % "hat")
		_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_picture.position.y = -9.0
		add_child(_picture)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss) or boss.done:
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		_picture.rotation += delta * 16.0
		var goal := boss.global_position if back else out
		position = position.move_toward(goal, HeemobBoss.HAT_SPEED * delta)
		for node in boss._hostiles():
			if not _hit.has(node) and node.global_position.distance_to(position) <= HeemobBoss.HAT_WIDTH + 2.0:
				_hit.append(node)
				node.take_damage(int(boss.definition.get("hat_damage", 22)), position)
		if position.distance_to(goal) < 3.0:
			if back:
				boss.hat_is_back()
				queue_free()
			back = true
			_hit.clear()

## A weapon the glove pulled away: it flies to `spot` and lies there until its owner walks over
## it. After WEARS_OFF seconds the magnet lets go and it slides back to the owner by itself.
class DroppedWeapon extends Node2D:
	const GROUP := "heemob_dropped"
	const FLIGHT := 0.45
	const WEARS_OFF := 12.0
	const REACH := 13.0
	var boss: HeemobBoss
	var owner_body: Node2D
	var spot := Vector2.ZERO
	var time := 0.0
	var _from := Vector2.ZERO
	var _was_order := ""

	static func any(tree: SceneTree) -> bool:
		return not tree.get_nodes_in_group(GROUP).is_empty()

	func _init(by: HeemobBoss, whose: Node2D, _item: String, at: Vector2) -> void:
		boss = by
		owner_body = whose
		spot = at
		_from = whose.global_position
		position = _from
		z_index = 70
		add_to_group(GROUP)

	func _ready() -> void:
		owner_body.set("disarmed", true)
		GameState.equipment_changed.emit()          # the gear line says where the weapon is
		if owner_body is RaidSoldier:
			var soldier := owner_body as RaidSoldier
			soldier.show_gear(false)
			_was_order = soldier.order
			if not soldier.controlled:
				soldier.hold_at(spot, "pick up his sword")

	func _exit_tree() -> void:
		if not is_instance_valid(owner_body):
			return
		owner_body.set("disarmed", false)
		GameState.equipment_changed.emit()
		if owner_body is RaidSoldier:
			var soldier := owner_body as RaidSoldier
			soldier.show_gear(true)
			if soldier.order == "hold" and _was_order != "hold":
				soldier.set_order(_was_order)

	func _physics_process(delta: float) -> void:
		if is_instance_valid(boss) and not boss.is_physics_processing():
			return
		time += delta
		queue_redraw()
		if not is_instance_valid(owner_body):
			queue_free()
			return
		if time < FLIGHT:
			position = _from.lerp(spot, time / FLIGHT)
			return
		if time > WEARS_OFF:
			position = position.move_toward(owner_body.global_position, 200.0 * delta)
		if position.distance_to(owner_body.global_position) <= REACH:
			GameAudio.play("click")
			queue_free()

	func _draw() -> void:
		var lift := -26.0 * sin(PI * minf(1.0, time / FLIGHT)) - 2.0
		var turn := time * 18.0 if time < FLIGHT else 0.5
		if time >= FLIGHT:
			var pulse := 0.5 + 0.5 * sin(time * 6.0)
			draw_arc(Vector2.ZERO, 11.0 + pulse * 2.0, 0.0, TAU, 24, Color(1.0, 0.85, 0.35, 0.9), 1.5)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -15 - pulse * 3), Vector2(-4, -21 - pulse * 3), Vector2(4, -21 - pulse * 3)]), Color(1.0, 0.85, 0.35))
		draw_set_transform(Vector2(0, lift), turn)
		draw_line(Vector2(-9, 0), Vector2(10, 0), Color("1c1730"), 4.0)
		draw_line(Vector2(-3, 0), Vector2(9, 0), Color("dfe6ee"), 2.0)
		draw_line(Vector2(-8, 0), Vector2(-4, 0), Color("8a5a34"), 2.0)
		draw_line(Vector2(-3, -4), Vector2(-3, 4), Color("c99a3c"), 2.0)
