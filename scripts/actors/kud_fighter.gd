class_name KudFighter
extends Enemy

## What Malko, Bojko, Štipki and Olgra have in common in the fight in the
## council room (scripts/world/phoenix_confrontation.gd). Each subclass has its
## own moves; every blow that can hurt shows a red warning on the floor first
## and lands when the warning ends, and anyone standing in it is hit.
##
## - Ordinary blow ("melee"): a red half circle in front of the fighter, towards
##   the target. MELEE_WARN seconds later everyone in it is hit for the
##   definition's "damage" ("melee_warn" in the definition replaces
##   MELEE_WARN: Bojko's lance is 0.4). A definition with "melee_arc" (degrees) narrows it
##   to a wedge that wide: Bojko's lance is 90.
## - They are not killed. Health stops at floor_share of the maximum (10%) and
##   the fighter goes on fighting from there, so the player's blows always
##   count for something and never end the fight. The story ends it when the
##   MC's own health would reach zero (PhoenixConfrontation).
## - They are Admins, so a Ground Trap holds them only trap_boss_seconds
##   (GroundGlitch.BOSS_CLASSES).
## - Olgra's call: after an Evade she calls out where the MC will be
##   (KudFighter.call_out); the next blow of any other fighter goes there.
## - War Pipes (Malko) make every fighter faster while they play (tempo).
## - Fake Jump (a definition with "fake_jump": Malko): at most every FAKE_EVERY
##   seconds, when he reads a wind-up aimed at him about to land (FAKE_READ),
##   or when a fighter who strikes without one stands within FAKE_NEAR, his
##   hitbox glitches up into the air as a red and white copy for
##   FAKE_SECONDS. Blows struck from beside
##   him do nothing (blow_from_beside) while his body stays down and goes on
##   fighting. Arrows, rings and anything thrown still hit him, and a Ground
##   Wave or Ground Wall touching him (knocked_by_ground) brings it down early.

const WARN_COLOR := Color(1.0, 0.30, 0.12, 0.5)
## Every warning gets a bright yellow outline over a dark one, so it reads on the red carpet and on the brick.
const OUTLINE_COLOR := Color(1.0, 0.93, 0.35)
const OUTLINE_BACK := Color(0.1, 0.0, 0.0, 0.9)
const OUTLINE_WIDTH := 2.0
const MELEE_WARN := 0.5
const MELEE_RECOVER := 0.4
const SWING_COLOR := Color(1.0, 0.9, 0.7)
const JUMP_CROUCH := 0.45
const JUMP_AIR := 0.6
const JUMP_HEIGHT := 30.0
## How much faster everyone is while Malko's War Pipes play.
const PIPES_TEMPO := 1.5
## How long Olgra's call stays good.
const CALL_SECONDS := 2.5
## A blow whose source is this close to someone he fights is a blow from
## beside him (Štipki's perch, the Fake Jump).
const MELEE_NEAR := 36.0
## The farthest a blow from beside can come from: the longest melee reach
## (the iron spear, 50 px) and a little more.
const MELEE_FROM := 56.0
const FAKE_SECONDS := 1.0
const FAKE_EVERY := 5.0
const FAKE_NEAR := 44.0
const FAKE_HEIGHT := 26.0
## How soon before a read wind-up lands he goes up.
const FAKE_READ := 0.35

## True while Malko's War Pipes play.
static var pipes_on := false
## Where Olgra said the MC will be, and how many seconds that is still good.
static var called_at := Vector2.INF
static var called_left := 0.0

## "melee", "crouch", "air" or a subclass's own move, "" when none is under way.
var special := ""
var special_left := 0.0
var aim := Vector2.RIGHT
## The point a ring or line is aimed at.
var aim_point := Vector2.ZERO
var jump_from := Vector2.ZERO
var jump_to := Vector2.ZERO
## True from the knockout on: the fighter stands where he is and does nothing.
var frozen := false
## True while blows pass through him (a glitch dash or Evade).
var untouchable := false
## Whether Olgra's call redirects this fighter's next blow.
var takes_calls := true
var _melee_wait := 1.0
var _recover := 0.0
var _warning: Node2D
var _layer_before_jump := 0
## Seconds the Fake Jump's hitbox stays up; 0 when it is down.
var fake_left := 0.0
var _fake_wait := 3.0
var _fake_copy: Sprite2D
## How many Fake Jumps he has made, for tests and traces.
var fake_jumps := 0

## Clears everything shared between fighters; a fight starts from here.
static func reset_shared() -> void:
	pipes_on = false
	called_at = Vector2.INF
	called_left = 0.0

## Olgra's call: the next blow of anyone who listens goes to `at`.
static func call_out(at: Vector2) -> void:
	called_at = at
	called_left = CALL_SECONDS

static func call_active() -> bool:
	return called_left > 0.0 and called_at.is_finite()

## `fallback` unless Olgra called out a place; a call is used up by one blow.
func aim_spot(fallback: Vector2) -> Vector2:
	if takes_calls and call_active():
		var spot := called_at
		called_at = Vector2.INF
		called_left = 0.0
		return spot
	return fallback

## Builds a fighter of `kind` (a key of GameData.ENEMIES) at `at`.
func setup(kind: String, art: String, at: Vector2) -> void:
	configure(kind, art, at, "story_" + kind)
	relentless = true
	collision_mask = 1 | 2
	add_to_group("kud_fighter")
	_melee_wait = 1.0
	health = max_health

func tempo() -> float:
	return PIPES_TEMPO if pipes_on else 1.0

func floor_health() -> int:
	return maxi(1, int(max_health * float(definition.get("floor_share", 0.1))))

func _stat(key: String, fallback: int) -> int:
	return int(definition.get(key, fallback))

func _physics_process(delta: float) -> void:
	if _label != null:
		_label.visible = _is_labelled()
	if _defeated or frozen:
		velocity = Vector2.ZERO
		return
	_step_fake(delta)
	if special != "":
		velocity = Vector2.ZERO
		special_left -= delta * tempo_for_special()
		_step_special(delta)
		if special_left <= 0.0:
			_release_special()
		z_index = 100 + int(global_position.y)
		return
	_melee_wait = maxf(0.0, _melee_wait - delta * tempo())
	_tick(delta)
	if _recover > 0.0:
		_recover -= delta
		velocity = Vector2.ZERO
		z_index = 100 + int(global_position.y)
		return
	var target := _nearest_target()
	if target == null:
		velocity = Vector2.ZERO
		return
	var offset := target.global_position - global_position
	if not _choose(target, offset):
		_fight_on(target, offset)
	z_index = 100 + int(global_position.y)

## The four stand close together, so only the fighter nearest to a party member
## shows his name; the others hide theirs. The label stays at its usual height.
func _is_labelled() -> bool:
	var mine := _target_distance(self)
	if mine == INF:
		return false
	for other in get_tree().get_nodes_in_group("kud_fighter"):
		if other != self and other is KudFighter and other.visible and _target_distance(other) < mine:
			return false
	return true

func _target_distance(fighter: Node2D) -> float:
	var best := INF
	for target in _targets():
		best = minf(best, fighter.global_position.distance_to((target as Node2D).global_position))
	return best

## Warnings run at the pace of the fight: faster under the War Pipes.
func tempo_for_special() -> float:
	return tempo()

## Per frame work of a subclass: cooldowns and the like.
func _tick(_delta: float) -> void:
	pass

## A subclass starts one of its moves here when it is time; true if it did.
func _choose(_target: Node2D, _offset: Vector2) -> bool:
	return false

## The ordinary fight: close in and swing.
func _fight_on(target: Node2D, offset: Vector2) -> void:
	if offset.length() <= _melee_reach() and _melee_wait <= 0.0:
		start_melee(aim_spot(target.global_position) - global_position)
		return
	if offset.length() > _melee_reach() * 0.8:
		_move_toward(target.global_position, float(definition.get("speed", 50.0)) * tempo())
	else:
		velocity = Vector2.ZERO

func _melee_reach() -> float:
	return float(definition.get("reach", 30.0))

## Half the width of the ordinary blow, in radians: a half circle unless the
## definition gives "melee_arc".
func melee_half_angle() -> float:
	return deg_to_rad(float(definition.get("melee_arc", 180.0))) * 0.5

## Shows the red half circle (or wedge) of an ordinary blow towards `direction`.
func start_melee(direction: Vector2) -> void:
	var warn := float(definition.get("melee_warn", MELEE_WARN))
	_begin("melee", warn, direction)
	_melee_wait = float(definition.get("attack_cooldown", 1.0)) + warn
	var arc := Polygon2D.new()
	var points := PackedVector2Array([Vector2.ZERO])
	var half := melee_half_angle()
	for i in 17:
		points.append(aim.rotated(lerpf(-half, half, i / 16.0)) * _melee_reach())
	arc.polygon = points
	arc.color = WARN_COLOR
	_show_warning(arc, global_position)

func _begin(kind: String, seconds: float, direction: Vector2) -> void:
	_clear_warning()
	special = kind
	special_left = seconds
	aim = direction.normalized() if direction.length() > 0.1 else Vector2.RIGHT
	velocity = Vector2.ZERO

## Called every frame while a move is under way, before its time is up.
func _step_special(_delta: float) -> void:
	if special == "air":
		_step_air()

## True when `point` is in what the current warning shows.
func special_hits(point: Vector2) -> bool:
	match special:
		"melee":
			var offset := point - global_position
			if offset.length() > _melee_reach() + 4.0:
				return false
			if melee_half_angle() >= PI * 0.5 - 0.01:
				return offset.dot(aim) >= -2.0
			# A wedge: the point is inside its angle, or close enough to its edge
			# (4 px) that the body overlaps it.
			if offset.length() <= 4.0:
				return true
			var off_angle := absf(aim.angle_to(offset)) - melee_half_angle()
			return off_angle <= 0.0 or offset.length() * sin(minf(off_angle, PI * 0.5)) <= 4.0
		"crouch", "air":
			return _in_ring(point, jump_to, _jump_radius())
	return false

func _jump_radius() -> float:
	return 40.0

func _in_ring(point: Vector2, centre: Vector2, radius: float) -> bool:
	var offset := point - centre
	return Vector2(offset.x / radius, offset.y / (radius * 0.7)).length() <= 1.0

## Seconds until this fighter's blow on `target` lands; INF when none is coming.
## ArenaMcAi reads it to Evade.
func seconds_until_hit(target: Node2D) -> float:
	if special == "" or frozen:
		return INF
	return _hit_time(target)

func _hit_time(target: Node2D) -> float:
	if not special_hits(target.global_position):
		return INF
	return special_left + (JUMP_AIR if special == "crouch" else 0.0)

func _targets() -> Array:
	return get_tree().get_nodes_in_group("party_target").filter(func(node) -> bool:
		return node is Node2D and node.visible and node.has_method("take_damage"))

## The party members the warning covers now.
func _caught() -> Array:
	return _targets().filter(func(node) -> bool: return special_hits((node as Node2D).global_position))

func _release_special() -> void:
	var kind := special
	var finished := true
	match kind:
		"melee":
			for node in _caught():
				node.take_damage(_stat("damage", 10), global_position)
			_flash_arc()
		"crouch":
			special = "air"
			special_left = JUMP_AIR
			_layer_before_jump = collision_layer
			collision_layer = 0
			_sprite.scale = Vector2.ONE
			finished = false
		"air":
			_land()
		_:
			finished = _release_kind(kind)
	if finished:
		_finish_special()

## A subclass releases one of its own moves; false when it went on to another phase.
func _release_kind(_kind: String) -> bool:
	return true

func _finish_special() -> void:
	special = ""
	_clear_warning()
	_sprite.scale = Vector2.ONE
	_sprite.position.y = _rest_sprite_y()
	_recover = _recover_after()
	_melee_wait = maxf(_melee_wait, 0.3)

func _recover_after() -> float:
	return MELEE_RECOVER / tempo()

# ---------- jumping ----------

## Crouches, marks where he lands and jumps there.
func start_jump(at: Vector2) -> void:
	_begin("crouch", JUMP_CROUCH, at - global_position)
	jump_from = global_position
	jump_to = at
	var world := get_parent().get_parent()
	if world != null and world.has_method("_walkable"):
		jump_to = world._walkable(at)
	var ring := Polygon2D.new()
	ring.polygon = _ellipse(_jump_radius())
	ring.color = WARN_COLOR
	_show_warning(ring, jump_to)
	_sprite.scale = Vector2(1.15, 0.8)

func _step_air() -> void:
	var t := clampf(1.0 - special_left / JUMP_AIR, 0.0, 1.0)
	global_position = jump_from.lerp(jump_to, t)
	_sprite.position.y = _rest_sprite_y() - sin(t * PI) * JUMP_HEIGHT

func _land() -> void:
	global_position = jump_to
	_sprite.position.y = _rest_sprite_y()
	collision_layer = _layer_before_jump
	_on_landed()

## What a landing does: Malko's overhead blow hits the ring; Olgra's hop overrides this.
func _on_landed() -> void:
	for node in _caught():
		node.take_damage(_stat("jump_damage", 20), global_position)
	_flash_ring(_jump_radius())
	var world := get_parent().get_parent()
	if world != null and world.has_method("shake_camera"):
		world.shake_camera(0.25, 3.0)

func in_air() -> bool:
	return special == "air"

func _rest_sprite_y() -> float:
	return -_sprite.texture.get_height() + 2.0 if _sprite.texture != null else 0.0

# ---------- drawing ----------

func _ellipse(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 32:
		points.append(Vector2.from_angle(TAU * i / 32.0) * Vector2(radius, radius * 0.7))
	return points

## A red band `width` wide from `from` to `to`, in global coordinates (put it
## down with _show_warning at Vector2.ZERO).
func _band(from: Vector2, to: Vector2, width: float) -> Polygon2D:
	var along := (to - from).normalized()
	var across := along.orthogonal() * width * 0.5
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([from + across, to + across, to - across, from - across])
	band.color = WARN_COLOR
	return band

## Puts `shape` on the floor at `at` as the warning, pulsing. A plain warning
## (Štipki's arrow line) gets no outline, like the other fighters' line warnings.
func _show_warning(shape: Node2D, at: Vector2, outlined: bool = true) -> void:
	_clear_warning()
	_warning = shape
	if outlined:
		_add_outlines(shape)
	shape.name = "KudWarning"
	shape.global_position = at
	shape.z_index = 60
	get_parent().add_child(shape)
	var tween := shape.create_tween().set_loops()
	tween.tween_property(shape, "modulate:a", 0.75, 0.12)
	tween.tween_property(shape, "modulate:a", 1.0, 0.12)

## Gives each filled shape in `shape` a bright closed outline, and every line a
## dark line behind it.
func _add_outlines(shape: Node) -> void:
	for child in shape.get_children():
		_add_outlines(child)
	if shape is Polygon2D:
		var border := Line2D.new()
		border.width = OUTLINE_WIDTH
		border.default_color = OUTLINE_COLOR
		border.points = (shape as Polygon2D).polygon
		border.add_point(border.points[0])
		shape.add_child(border)
		_add_backing(border)
	elif shape is Line2D and not shape.has_meta("backing"):
		_add_backing(shape as Line2D)

func _add_backing(line: Line2D) -> void:
	if line.has_meta("backing"):
		return
	var back := Line2D.new()
	back.set_meta("backing", true)
	back.width = line.width + 2.5
	back.default_color = OUTLINE_BACK
	back.points = line.points
	back.show_behind_parent = true
	line.add_child(back)

func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null

func _flash_arc() -> void:
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = SWING_COLOR
	var half := melee_half_angle()
	for i in 13:
		line.add_point(aim.rotated(lerpf(-half, half, i / 12.0)) * _melee_reach() * 0.85)
	_fade(line, global_position + Vector2(0, -4))

func _flash_ring(radius: float) -> void:
	var line := Line2D.new()
	line.width = 2.0
	line.default_color = SWING_COLOR
	for point in _ellipse(radius):
		line.add_point(point)
	line.add_point(line.points[0])
	_fade(line, global_position)

func _fade(line: Node2D, at: Vector2) -> void:
	line.global_position = at
	line.z_index = 950
	get_parent().add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.3)
	tween.tween_callback(line.queue_free)

# ---------- hits, stopping ----------

## Whether a blow lands now; false in the air or while a glitch hides him.
func can_be_hit() -> bool:
	return not (special == "air" or untouchable or frozen)

## Like Enemy.take_damage, but health stops at floor_health() and the fighter
## goes on.
func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if not can_be_hit() or OptoFighter.shielded(self):
		return
	if fake_left > 0.0 and blow_from_beside(source_position):
		return
	var applied := GameData.armored_damage(amount, _stat("armor", 0))
	health = maxi(floor_health(), health - applied)
	_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), _stat("level", 1), health, max_health]
	_sprite.modulate = Color.WHITE
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", _base_modulate(), 0.22)
	_on_hit(applied, source_position)

## A subclass reacts to being hit (Malko's pipes break off).
func _on_hit(_applied: int, _source_position: Vector2) -> void:
	pass

## Drops whatever he was about to do and stands still: the knockout.
func freeze() -> void:
	cancel_special()
	end_fake_jump()
	frozen = true
	velocity = Vector2.ZERO

## Lands at once and drops the current move.
func cancel_special() -> void:
	if special == "air":
		global_position = jump_to
		collision_layer = _layer_before_jump
	special = ""
	_recover = 0.0
	untouchable = false
	_clear_warning()
	_on_cancelled()
	if _sprite != null:
		_sprite.scale = Vector2.ONE
		_sprite.position.y = _rest_sprite_y()
		_sprite.modulate = _base_modulate()

## A subclass puts away what it started (the pipes, a perch).
func _on_cancelled() -> void:
	pass

func _exit_tree() -> void:
	_clear_warning()
	end_fake_jump()
	_on_cancelled()

# ---------- Fake Jump ----------

func _step_fake(delta: float) -> void:
	if _stat("fake_jump", 0) <= 0:
		return
	if fake_left > 0.0:
		fake_left -= delta * tempo()
		if fake_left <= 0.0:
			end_fake_jump()
		elif _fake_copy != null:
			_fake_copy.position.x = _sprite.position.x + (1.0 if fmod(fake_left, 0.16) < 0.08 else -1.0)
			_fake_copy.modulate = GlitchFx.RED if fmod(fake_left, 0.24) < 0.12 else GlitchFx.WHITE
		return
	_fake_wait = maxf(0.0, _fake_wait - delta * tempo())
	if _fake_wait > 0.0 or special == "air" or special == "crouch":
		return
	# He reads a wind-up aimed at him (a hacker's telegraph, a soldier's swing)
	# and goes up just before it lands. Against fighters who strike with no
	# wind-up (the MC, Donat, Opto, Olgra) there is nothing to read, so he goes
	# up when one of them stands beside him.
	for node in _strikers():
		var body := node as Node2D
		var near := body.global_position.distance_to(global_position) <= FAKE_NEAR
		if body.has_method("seconds_until_hit") and not body is ArenaProxy and not _strikes_unannounced(body):
			var coming := float(body.call("seconds_until_hit", self))
			if coming <= FAKE_READ:
				start_fake_jump()
				return
		elif near:
			start_fake_jump()
			return

## Whoever could strike him: the party, and in the arena the other team's hackers.
func _strikers() -> Array:
	var found: Array = _targets()
	for node in get_tree().get_nodes_in_group("damageable"):
		if node != self and node is Node2D and not found.has(node):
			found.append(node)
	found.erase(self)
	return found

## Fighters whose blows land the moment they swing.
func _strikes_unannounced(body: Node2D) -> bool:
	return body is Player or body is DonatFighter or body is OptoFighter or body is OlgraFighter

## His hitbox glitches up into the air for FAKE_SECONDS.
func start_fake_jump() -> void:
	end_fake_jump()
	fake_left = FAKE_SECONDS
	_fake_wait = FAKE_EVERY
	fake_jumps += 1
	_fake_copy = Sprite2D.new()
	_fake_copy.name = "FakeJump"
	_fake_copy.texture = _sprite.texture
	_fake_copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fake_copy.centered = _sprite.centered
	_fake_copy.offset = _sprite.offset
	_fake_copy.flip_h = _sprite.flip_h
	_fake_copy.position = _sprite.position + Vector2(0, -FAKE_HEIGHT)
	_fake_copy.modulate = GlitchFx.RED
	_fake_copy.z_index = 1
	add_child(_fake_copy)
	GlitchFx.afterimage(_sprite, GlitchFx.BREECIA_DASH)

func end_fake_jump() -> void:
	fake_left = 0.0
	if is_instance_valid(_fake_copy):
		remove_child(_fake_copy)
		_fake_copy.queue_free()
	_fake_copy = null

func fake_jump_up() -> bool:
	return fake_left > 0.0

## A Ground Wave, snake or wall that touches him brings the Fake Jump down.
func knocked_by_ground() -> void:
	end_fake_jump()

## True when a blow from `source` was struck by someone standing beside him,
## a sword or a fist rather than an arrow, a ring or something thrown.
func blow_from_beside(source: Vector2) -> bool:
	if source == Vector2.ZERO:
		return false
	# Some ranged powers (Pumpoo's water jet, for one) give the attacker's own
	# position as the source: from farther than any weapon reaches, it is not a blow.
	var from_him := source.distance_to(global_position)
	if from_him > MELEE_FROM:
		return false
	# Whoever struck: a party member, or in the arena a hacker on the other
	# team, who stands in "damageable" during its own move, not "party_target".
	for node in _strikers():
		var body := node as Node2D
		var near := body.global_position.distance_to(source)
		# An arrow or a fireball gives where it hit him, which is nearer to him
		# than to anyone standing beside him.
		if near > MELEE_NEAR or near >= from_him:
			continue
		if body is Player and bool(GameState.weapon_definition().get("ranged", false)):
			continue
		return true
	return false

func _die() -> void:
	# Not reached: take_damage stops at the floor.
	health = floor_health()
