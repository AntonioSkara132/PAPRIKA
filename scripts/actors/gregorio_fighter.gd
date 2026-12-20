class_name GregorioFighter
extends RaidSoldier

## Gregorio, President of Breecia, as a fighter the computer controls. He is
## the strongest fighter in the game so far, and on Rock 77 he fights the three
## Sokoli alone while the Lastans watch. This fight shows only part of what he
## has: his halberd, his Golden Boots and his Bottomless Pocket. His Glitching
## III and the rest of his hacked items are kept for later fights.
##
## - Halberd sweep: a wide swing that hits every enemy within SWEEP_REACH in
##   the half circle in front of him.
## - Halberd thrust: the halberd extends its length. Against an enemy between
##   THRUST_MIN and THRUST_REACH away he stops, the shaft is drawn back for
##   THRUST_WINDUP seconds (a thin line shows where it will go), then the head
##   shoots out to THRUST_REACH and hits every enemy within THRUST_WIDTH of the
##   line. Then THRUST_COOLDOWN seconds before the next.
## - Golden Boots: he rises off the ground and flies to the side of an enemy
##   farther than FLIGHT_MIN away, FLIGHT_SECONDS long; no hit lands on him in
##   the air. Landing hits everyone within SLAM_RADIUS. Then FLIGHT_COOLDOWN.
## - Bottomless Pocket: pocket_draw() makes him reach into the pocket for his
##   halberd. It usually gives the wrong thing first (a sausage, a framed
##   portrait of himself, a very angry cat), which he puts back with dignity
##   before the halberd comes out. The first time he finds an enemy he draws
##   (draw_on_first_enemy); until the halberd is out he does not attack.
## - Glitching evade: his health is low for his level, because he is hard to
##   hit. Every frame he asks the enemies within EVADE_SIGHT how long until
##   their blow on him lands (Enemy.seconds_until_hit). When one is
##   EVADE_LEAD seconds away he reads it with READ_CHANCE and, if read, phases
##   for EVADE_SECONDS: no hit lands and he glitches (GlitchFx.phase). Each
##   attack gets one roll (READ_HOLD). After an evade, EVADE_COOLDOWN seconds
##   before the next, so a pack attacking in turn still lands some blows.
##
## Walking: his body is BODY_WIDTH wide, narrower than a soldier's, so he
## fits through a passage one 8-pixel tile wide (a body exactly as wide as the
## gap catches on both sides). If he tries to walk but moves less than a
## pixel a frame for STUCK_SECONDS, he flies to his goal when the Golden Boots
## are ready, and otherwise plans a route that keeps clear of where he got
## stuck (TiledLoader.get_walk_path_avoiding) and follows it for
## DETOUR_SECONDS.
##
## He leaves alone anyone who no longer fights: the fallen, and a Sokol who
## has given up (SokolEnemy.has_escaped), who takes no more damage anyway.

const ART := "res://assets/art/phoenix/gregorio.png"
const LEVEL := 18
const FULL_HEALTH := 900
const ARMOR := 8
const WALK_SPEED := 82.0
const SWEEP_REACH := 44.0
const SWEEP_DAMAGE := 60
const SWEEP_COOLDOWN := 0.8
const THRUST_MIN := 56.0
const THRUST_REACH := 140.0
const THRUST_WIDTH := 10.0
const THRUST_WINDUP := 0.35
const THRUST_OUT_SECONDS := 0.1
const THRUST_HOLD_SECONDS := 0.15
const THRUST_DAMAGE := 85
const THRUST_COOLDOWN := 3.2
const FLIGHT_MIN := 90.0
const FLIGHT_SIGHT := 260.0
const FLIGHT_SECONDS := 0.9
const FLIGHT_HEIGHT := 34.0
const FLIGHT_COOLDOWN := 7.0
## He lands this far from the enemy he flies at, on the side he came from.
const FLIGHT_LAND_SHORT := 22.0
const SLAM_RADIUS := 38.0
const SLAM_DAMAGE := 70
## How long each wrong item is held up, and the halberd's own draw.
const POCKET_ITEM_SECONDS := 1.0
const POCKET_HALBERD_SECONDS := 0.5
const POCKET_ITEMS := ["sausage", "portrait", "cat"]
const POCKET_LINES := {
	"sausage": "...A sausage. Not now.",
	"portrait": "Ah. A fine likeness.",
	"cat": "HSSSS!",
}
const EVADE_SIGHT := 140.0
const EVADE_LEAD := 0.12
const EVADE_SECONDS := 0.45
const EVADE_COOLDOWN := 0.35
const READ_CHANCE := 0.85
const READ_HOLD := 0.3
const BODY_WIDTH := 6.0
const STUCK_SECONDS := 0.4
const DETOUR_SECONDS := 1.2
const HALBERD_SHAFT := Color("6b4a2f")
const HALBERD_HEAD := Color("dfe4e8")
const BOOT_GOLD := Color("f2c84b")
const SHOUT_COLOR := Color("ffe680")
const LABEL_Y := -46.0

signal pocket_done

## True when the first enemy he finds starts a pocket draw.
var draw_on_first_enemy := true
## The wrong items the next draw pulls out first, in order; empty picks one
## at random (pocket_draw).
var pocket_queue: Array[String] = ["sausage"]
var halberd_out := false
var _pocket_items: Array[String] = []
var _pocket_left := 0.0
var _pocket_showing := ""
var _pocket_view: PocketItem
var _thrust_cooldown := 0.0
var _thrust_windup := 0.0
var _thrust_out := 0.0
var _thrust_direction := Vector2.RIGHT
var _thrust_line: Line2D
var _flight_cooldown := 0.0
var _flight_left := 0.0
var _flight_from := Vector2.ZERO
var _flight_to := Vector2.ZERO
var _flight_shadow: Polygon2D
var _trail_wait := 0.0
var _left_first := true
var _shout: Label
## The read chance this Gregorio uses; tests set it to 1.0 or 0.0.
var read_chance := READ_CHANCE
var evades := 0
var _evade_left := 0.0
var _evade_cooldown := 0.0
var _read_hold := 0.0
var _read_seen := false
var _rng := RandomNumberGenerator.new()
## Seconds he has tried to walk without getting anywhere, the spots he got
## stuck at, and how long the current detour is kept.
var stuck_seconds := 0.0
var _stuck := 0.0
var _stuck_spots := PackedVector2Array()
var _detour_left := 0.0

## Sets him up with his own sprite and numbers; `world` is the world he stands in.
func setup(position_in_world: Vector2, world: GameWorld) -> void:
	configure("gregorio", "Gregorio", ART, position_in_world, "spear", 0, world)
	max_health = FULL_HEALTH
	health = FULL_HEALTH
	armor = ARMOR
	speed = WALK_SPEED
	strike_damage = SWEEP_DAMAGE
	strike_cooldown = SWEEP_COOLDOWN
	_full_max_health = FULL_HEALTH
	# The halberd: a tall shaft with an axe head and a spike.
	_gear.points = PackedVector2Array([Vector2(8, -2), Vector2(10, -34)])
	_gear.default_color = HALBERD_SHAFT
	var head := Line2D.new()
	head.width = 3.0
	head.default_color = HALBERD_HEAD
	head.points = PackedVector2Array([Vector2(9, -30), Vector2(14, -30), Vector2(14, -26), Vector2(10, -27)])
	_gear.add_child(head)
	_gear.visible = false
	(_collision.shape as RectangleShape2D).size = Vector2(BODY_WIDTH, 6)
	_refresh_health_bar()

func _ready() -> void:
	super._ready()
	add_to_group("gregorio")
	_rng.randomize()

func evading() -> bool:
	return _evade_left > 0.0

func flying() -> bool:
	return _flight_left > 0.0

func thrusting() -> bool:
	return _thrust_windup > 0.0 or _thrust_out > 0.0

func drawing() -> bool:
	return _pocket_left > 0.0

## True while one of his moves runs and his ordinary walking and striking wait.
func busy() -> bool:
	return flying() or thrusting() or drawing()

## Reaches into the Bottomless Pocket for the halberd. The items in
## pocket_queue come out first (or one random item when it is empty and
## `with_wrong` is true), each held up and put back, then the halberd.
func pocket_draw(with_wrong := true) -> void:
	if drawing() or down:
		return
	_pocket_items.clear()
	if with_wrong:
		if pocket_queue.is_empty():
			_pocket_items.append(POCKET_ITEMS[_rng.randi_range(0, POCKET_ITEMS.size() - 1)])
		else:
			_pocket_items.append_array(pocket_queue)
			pocket_queue.clear()
	_pocket_items.append("halberd")
	halberd_out = false
	_gear.visible = false
	velocity = Vector2.ZERO
	_next_pocket_item()

func _next_pocket_item() -> void:
	if _pocket_items.is_empty():
		_pocket_left = 0.0
		_pocket_showing = ""
		if is_instance_valid(_pocket_view):
			_pocket_view.queue_free()
		halberd_out = true
		_gear.visible = true
		pocket_done.emit()
		return
	_pocket_showing = _pocket_items.pop_front()
	if is_instance_valid(_pocket_view):
		_pocket_view.queue_free()
	_pocket_view = PocketItem.new()
	_pocket_view.item = _pocket_showing
	_pocket_view.position = Vector2(10, -24)
	_pocket_view.z_index = 5
	add_child(_pocket_view)
	if _pocket_showing == "halberd":
		_pocket_left = POCKET_HALBERD_SECONDS
	else:
		_pocket_left = POCKET_ITEM_SECONDS
		shout(String(POCKET_LINES.get(_pocket_showing, "")))

## The item he holds up from the pocket right now, "" when none.
func pocket_item() -> String:
	return _pocket_showing

## A few words over his head that float up and fade.
func shout(text: String) -> void:
	if text.is_empty():
		return
	if is_instance_valid(_shout):
		_shout.queue_free()
	_shout = Label.new()
	_shout.text = text
	_shout.position = Vector2(-70, LABEL_Y - 12)
	_shout.size = Vector2(140, 14)
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.add_theme_font_size_override("font_size", 8)
	_shout.add_theme_color_override("font_color", SHOUT_COLOR)
	_shout.add_theme_color_override("font_shadow_color", Color("1c1730"))
	_shout.add_theme_constant_override("shadow_offset_x", 1)
	_shout.add_theme_constant_override("shadow_offset_y", 1)
	_shout.z_index = 20
	add_child(_shout)
	var tween := _shout.create_tween()
	tween.tween_property(_shout, "position:y", LABEL_Y - 22, 1.4)
	tween.parallel().tween_property(_shout, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tween.tween_callback(_shout.queue_free)

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if flying() or evading():
		return
	super.take_damage(amount, source_position)

func _physics_process(delta: float) -> void:
	_thrust_cooldown = maxf(0.0, _thrust_cooldown - delta)
	_flight_cooldown = maxf(0.0, _flight_cooldown - delta)
	_evade_cooldown = maxf(0.0, _evade_cooldown - delta)
	_read_hold = maxf(0.0, _read_hold - delta)
	if evading():
		_evade_left -= delta
		if _evade_left <= 0.0:
			_end_evade()
	if down or controlled:
		super._physics_process(delta)
		return
	_read_threats()
	z_index = 100 + int(global_position.y) + (40 if flying() else 0)
	if drawing():
		velocity = Vector2.ZERO
		_pocket_left -= delta
		if _pocket_left <= 0.0:
			_next_pocket_item()
		return
	if flying():
		_step_flight(delta)
		return
	if thrusting():
		_step_thrust(delta)
		return
	if fights and not halberd_out and _world != null:
		var near := nearest_fighting(global_position, ATTACK_SIGHT)
		if near != null:
			if draw_on_first_enemy:
				draw_on_first_enemy = false
				facing = (near.global_position - global_position).normalized()
				pocket_draw()
				return
			halberd_out = true
			_gear.visible = true
	if halberd_out and fights and _world != null and _start_move():
		return
	super._physics_process(delta)

## True when `node` is an enemy still in the fight.
static func fighting(node: Node) -> bool:
	if not node is Enemy or not is_instance_valid(node) or node.is_queued_for_deletion() or not (node as Enemy).visible:
		return false
	if (node as Enemy).health <= 0 or (node is SokolEnemy and (node as SokolEnemy).has_escaped):
		return false
	return true

## The nearest enemy still in the fight within `radius` of `origin`.
func nearest_fighting(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if fighting(node):
			var distance := origin.distance_to((node as Node2D).global_position)
			if distance < best:
				nearest = node
				best = distance
	return nearest

func _choose_target(reach: float) -> Node2D:
	if not fights or _world == null:
		return null
	if order == "hunt":
		var close := nearest_fighting(global_position, reach)
		if close != null:
			return close
		return nearest_fighting(hunt_point if hunt_point.is_finite() else global_position, HUNT_AREA if hunt_point.is_finite() else INF)
	return nearest_fighting(global_position, ATTACK_SIGHT if order == "attack" else reach)

## Seconds until the next blow he can see coming lands on him, INF if none.
func seconds_to_next_hit() -> float:
	var soonest := INF
	for node in get_tree().get_nodes_in_group("damageable"):
		if fighting(node) and global_position.distance_to((node as Node2D).global_position) <= EVADE_SIGHT:
			soonest = minf(soonest, (node as Enemy).seconds_until_hit(self))
	return soonest

## Evades a blow about to land when he reads it.
func _read_threats() -> void:
	if evading() or flying() or drawing() or _evade_cooldown > 0.0:
		return
	if seconds_to_next_hit() > EVADE_LEAD:
		return
	if _read_hold <= 0.0:
		_read_seen = _rng.randf() < read_chance
		_read_hold = READ_HOLD
	if _read_seen:
		glitch_evade()

## Phases for EVADE_SECONDS: no hit lands and nobody collides with him.
func glitch_evade() -> bool:
	if down or evading() or flying():
		return false
	_evade_left = EVADE_SECONDS
	evades += 1
	collision_layer = 0
	GlitchFx.phase(self, _sprite, EVADE_SECONDS, GlitchFx.BREECIA)
	return true

func _end_evade() -> void:
	_evade_left = 0.0
	_evade_cooldown = EVADE_COOLDOWN
	if not down and not flying():
		collision_layer = 4 | 64

## Starts a flight or a thrust when one fits the enemy he goes for.
func _start_move() -> bool:
	var target := _choose_target(_reach())
	if target == null and order in ["attack", "hunt"]:
		target = nearest_fighting(global_position, FLIGHT_SIGHT)
	if target == null:
		return false
	var offset := target.global_position - global_position
	var distance := offset.length()
	if _flight_cooldown <= 0.0 and distance > FLIGHT_MIN and distance <= FLIGHT_SIGHT:
		return _take_off(target.global_position - offset.normalized() * FLIGHT_LAND_SHORT)
	if _thrust_cooldown <= 0.0 and distance >= THRUST_MIN and distance <= THRUST_REACH - 6.0 and _clear_to(target.global_position):
		_start_thrust(offset.normalized())
		return true
	return false

func _clear_to(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -3), point + Vector2(0, -3), 1, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _start_thrust(direction: Vector2) -> void:
	facing = direction
	_thrust_direction = direction
	_thrust_windup = THRUST_WINDUP
	_thrust_out = 0.0
	velocity = Vector2.ZERO
	if is_instance_valid(_thrust_line):
		_thrust_line.queue_free()
	# The warning: a thin line along where the head will go.
	_thrust_line = Line2D.new()
	_thrust_line.width = 1.0
	_thrust_line.default_color = Color(1.0, 0.4, 0.35, 0.6)
	_thrust_line.points = PackedVector2Array([Vector2(0, -8), direction * THRUST_REACH + Vector2(0, -8)])
	_thrust_line.z_index = 950
	add_child(_thrust_line)

func _step_thrust(delta: float) -> void:
	velocity = Vector2.ZERO
	if _thrust_windup > 0.0:
		_thrust_windup -= delta
		if _thrust_windup <= 0.0:
			_thrust_out = THRUST_OUT_SECONDS + THRUST_HOLD_SECONDS
			_thrust_hits()
		return
	_thrust_out -= delta
	var shown := clampf((THRUST_OUT_SECONDS + THRUST_HOLD_SECONDS - _thrust_out) / THRUST_OUT_SECONDS, 0.0, 1.0)
	if is_instance_valid(_thrust_line):
		var tip := _thrust_direction * lerpf(10.0, THRUST_REACH, shown)
		_thrust_line.width = 2.0
		_thrust_line.default_color = HALBERD_SHAFT
		_thrust_line.points = PackedVector2Array([Vector2(0, -8), tip + Vector2(0, -8)])
		if _thrust_line.get_child_count() == 0:
			var head := Line2D.new()
			head.width = 3.0
			head.default_color = HALBERD_HEAD
			_thrust_line.add_child(head)
		var blade := _thrust_line.get_child(0) as Line2D
		blade.points = PackedVector2Array([tip - _thrust_direction * 7.0 + Vector2(0, -8), tip + Vector2(0, -8)])
	if _thrust_out <= 0.0:
		_thrust_out = 0.0
		_thrust_cooldown = THRUST_COOLDOWN
		_cooldown = strike_cooldown
		if is_instance_valid(_thrust_line):
			_thrust_line.queue_free()

func _thrust_hits() -> void:
	var from := global_position
	var to := from + _thrust_direction * THRUST_REACH
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion() or (node as Enemy).health <= 0:
			continue
		var at := (node as Node2D).global_position
		if Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at) <= THRUST_WIDTH:
			node.take_damage(THRUST_DAMAGE, from)

func _take_off(landing: Vector2) -> bool:
	if _world != null and _world.tiled_loader != null:
		landing = _world.tiled_loader.nearest_walkable_position(landing)
	if not landing.is_finite():
		return false
	_flight_from = global_position
	_flight_to = landing
	_flight_left = FLIGHT_SECONDS
	_trail_wait = 0.0
	facing = (landing - global_position).normalized()
	velocity = Vector2.ZERO
	# Nobody collides with him in the air.
	collision_layer = 0
	collision_mask = 0
	_flight_shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2(cos(TAU * i / 10.0) * 7.0, sin(TAU * i / 10.0) * 2.5))
	_flight_shadow.polygon = points
	_flight_shadow.color = Color(0, 0, 0, 0.35)
	_flight_shadow.z_index = -1
	add_child(_flight_shadow)
	return true

func _step_flight(delta: float) -> void:
	_flight_left = maxf(0.0, _flight_left - delta)
	var t := 1.0 - _flight_left / FLIGHT_SECONDS
	global_position = _flight_from.lerp(_flight_to, t)
	var height := sin(t * PI) * FLIGHT_HEIGHT
	_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2 - height)
	_gear.position = Vector2(0, -height)
	if is_instance_valid(_flight_shadow):
		_flight_shadow.position = Vector2(0, 0)
	_trail_wait -= delta
	if _trail_wait <= 0.0:
		_trail_wait = 0.05
		_spark(global_position + Vector2(_rng.randf_range(-4, 4), -height + _rng.randf_range(-2, 2)))
	if _flight_left <= 0.0:
		_land()

func _land() -> void:
	_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2)
	_gear.position = Vector2.ZERO
	collision_layer = 4 | 64
	collision_mask = 1 | 16
	if is_instance_valid(_flight_shadow):
		_flight_shadow.queue_free()
	_flight_cooldown = FLIGHT_COOLDOWN
	_path_goal = Vector2.INF
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and node.visible and not node.is_queued_for_deletion() and (node as Enemy).health > 0 \
				and global_position.distance_to((node as Node2D).global_position) <= SLAM_RADIUS:
			node.take_damage(SLAM_DAMAGE, global_position)
	var ring := SlamRing.new()
	ring.global_position = global_position
	ring.radius = SLAM_RADIUS
	if get_parent() != null:
		get_parent().add_child(ring)

## A golden spark from the boots that drifts down and fades.
func _spark(at: Vector2) -> void:
	if get_parent() == null:
		return
	var spark := Polygon2D.new()
	spark.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	spark.color = BOOT_GOLD
	spark.global_position = at
	spark.z_index = 960
	get_parent().add_child(spark)
	var tween := spark.create_tween()
	tween.tween_property(spark, "position:y", spark.position.y + 6.0, 0.4)
	tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.4)
	tween.tween_callback(spark.queue_free)

func _reach() -> float:
	return SWEEP_REACH

func _walk_to(goal: Vector2, walk_speed: float) -> void:
	var delta := get_physics_process_delta_time()
	_detour_left = maxf(0.0, _detour_left - delta)
	if _detour_left > 0.0:
		# Keep the detour: no replanning onto the blocked route meanwhile.
		_repath = maxf(_repath, 0.05)
		_path_goal = goal if _path_goal.distance_to(goal) > 12.0 else _path_goal
	var before := global_position
	super._walk_to(goal, walk_speed)
	if velocity.length_squared() < 1.0:
		_stuck = 0.0
		return
	if global_position.distance_to(before) >= walk_speed * delta * 0.3:
		_stuck = 0.0
		return
	_stuck += delta
	stuck_seconds += delta
	if _stuck < STUCK_SECONDS:
		return
	_stuck = 0.0
	if _flight_cooldown <= 0.0 and _take_off(goal):
		return
	_stuck_spots.append(global_position + facing * 6.0)
	if _stuck_spots.size() > 6:
		_stuck_spots.remove_at(0)
	var detour := _world.tiled_loader.get_walk_path_avoiding(global_position, goal, _stuck_spots, 10.0)
	if detour.size() > 1:
		_path = detour
		_path_index = 1
		_path_goal = goal
		_detour_left = DETOUR_SECONDS

func _strike(_target: Node2D) -> void:
	if _cooldown > 0.0 or busy() or not halberd_out:
		return
	_cooldown = strike_cooldown
	var at := global_position
	SlashArc.swing(get_parent(), at, facing, SWEEP_REACH, _left_first)
	_left_first = not _left_first
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and node.visible and not node.is_queued_for_deletion() and SlashArc.hits(at, facing, SWEEP_REACH, (node as Node2D).global_position):
			node.take_damage(strike_damage, at)

## Seconds until his next blow can land on `target`; a thrust in its wind-up
## counts when `target` stands on its line.
func seconds_until_hit(target: Node2D) -> float:
	if target != null and _thrust_windup > 0.0:
		var to := global_position + _thrust_direction * THRUST_REACH
		if Geometry2D.get_closest_point_to_segment(target.global_position, global_position, to).distance_to(target.global_position) <= THRUST_WIDTH:
			return _thrust_windup
	return super.seconds_until_hit(target)

## What he pulls out of the Bottomless Pocket, drawn in a few pixels.
class PocketItem extends Node2D:
	var item := "sausage"
	var _age := 0.0

	func _process(delta: float) -> void:
		_age += delta
		queue_redraw()

	func _draw() -> void:
		var lift := minf(1.0, _age / 0.2) * 4.0
		var o := Vector2(0, -lift)
		match item:
			"sausage":
				draw_rect(Rect2(o + Vector2(-5, -2), Vector2(10, 4)), Color("9c4a2c"))
				draw_rect(Rect2(o + Vector2(-4, -2), Vector2(8, 1)), Color("c56b45"))
				draw_rect(Rect2(o + Vector2(-6, -1), Vector2(1, 2)), Color("e8d6b0"))
				draw_rect(Rect2(o + Vector2(5, -1), Vector2(1, 2)), Color("e8d6b0"))
			"portrait":
				draw_rect(Rect2(o + Vector2(-5, -12), Vector2(10, 12)), Color("7a4b26"))
				draw_rect(Rect2(o + Vector2(-4, -11), Vector2(8, 10)), Color("e8e0cc"))
				draw_rect(Rect2(o + Vector2(-2, -9), Vector2(4, 4)), Color("e0b48c"))
				draw_rect(Rect2(o + Vector2(-2, -10), Vector2(4, 1)), Color("2a2026"))
				draw_rect(Rect2(o + Vector2(-3, -5), Vector2(6, 3)), Color("c8102e"))
			"cat":
				var fur := Color("8a8a94")
				draw_rect(Rect2(o + Vector2(-5, -7), Vector2(10, 6)), fur)
				draw_rect(Rect2(o + Vector2(-5, -9), Vector2(2, 2)), fur)
				draw_rect(Rect2(o + Vector2(3, -9), Vector2(2, 2)), fur)
				draw_rect(Rect2(o + Vector2(-3, -6), Vector2(1, 1)), Color("f2e14b"))
				draw_rect(Rect2(o + Vector2(2, -6), Vector2(1, 1)), Color("f2e14b"))
				draw_rect(Rect2(o + Vector2(-1, -3), Vector2(2, 1)), Color("e05a6a"))
				# Fur standing up.
				for k in 4:
					draw_rect(Rect2(o + Vector2(-5 + k * 3, -8 - (k % 2)), Vector2(1, 1)), fur)
			"halberd":
				draw_line(o + Vector2(0, 6), o + Vector2(0, -18), Color("6b4a2f"), 2.0)
				draw_rect(Rect2(o + Vector2(-4, -18), Vector2(5, 5)), Color("dfe4e8"))
				draw_rect(Rect2(o + Vector2(-1, -22), Vector2(2, 4)), Color("dfe4e8"))

## The dust ring where he lands from a flight.
class SlamRing extends Node2D:
	var radius := 38.0
	var _age := 0.0

	func _ready() -> void:
		z_index = 940

	func _process(delta: float) -> void:
		_age += delta
		if _age >= 0.35:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := _age / 0.35
		draw_arc(Vector2.ZERO, radius * (0.4 + 0.6 * t), 0.0, TAU, 28, Color(0.95, 0.8, 0.4, 1.0 - t), 2.0)
		draw_arc(Vector2.ZERO, radius * 0.5 * (0.4 + 0.6 * t), 0.0, TAU, 20, Color(0.7, 0.6, 0.5, 0.6 * (1.0 - t)), 1.0)
