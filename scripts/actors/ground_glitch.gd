class_name GroundGlitch
extends Node2D

## The MC's Glitching III, ground glitching, drawn in his colours: blue with
## yellow bits, as in the end of the Julius fight (AmbarWorld.MC_GLITCH).
## Player.glitch_ground_trap/_wave/_wall start one of these; the numbers are in
## GameData.GLITCH.
## - Trap: a patch of glitched ground. Every damageable body on it (or stepping
##   onto it while it lasts) is held where it stands until the trap ends, and
##   can still be hit. A boss breaks free after trap_boss_seconds, a body with
##   trap_hold() after as long as that says, and neither is caught again by the
##   same trap.
## - Wave: a crack that runs along the ground in a straight line, under walls
##   and props, and hits each damageable body it passes once. A snake wave
##   (GroundGlitch.snake) is steered by the player instead (steer, set each
##   frame), turning at most wave_snake_turn a second, and leaves a winding
##   trail; end_snake stops it. It passes under walls and props but stops
##   when its head leaves the ground, that is when the nearest walkable floor
##   is more than 1.5 tiles away (past a ship's rail, into water).
## - Wall: a short wall on the tiles in front of the MC: the floor itself lifted
##   out of the ground, like an earth bender's wall. Its top is the floor that
##   was there (read back from the screen by WALL_SHADER), with a dark trim and a
##   light top edge, and its front face is darker earth with a shadow at its foot. It is on collision
##   layer 1 like the map's walls, so it stops bodies and arrows; while it
##   stands its tiles are solid in the map's walking grids, so enemy paths go
##   round it. Then it crumbles.

enum Kind { TRAP, WAVE, WALL }

const BLUE := Color("4a8cff")
const YELLOW := Color("ffd23c")
## Breecian ground glitching (Štipki's raised ground, and Gregorio's Glitching
## III when it is built) is red and white; blue and yellow are the MC's (user,
## 2026-11-29).
const RED := Color("ff3a2e")
const WHITE := Color("fff4e6")
## Classes whose trap ends after trap_boss_seconds: the bosses and Admins.
const BOSS_CLASSES := ["Dvornik", "CenaBoss", "PjeskersBoss", "MartinBoss", "FlastaBoss", "KizaruAdmin", "NikolaBoss", "KudFighter"]
## How far past the line's half width a body's middle may be and still be hit.
const BODY_RADIUS := 6.0
const CRUMBLE_SECONDS := 0.4

static var _wall_count := 0
## The lifted floor: the top shows the screen `lift` pixels further down, where
## the floor lay before it rose, with a trim round it; below `face_top` it is
## the front face, the floor darkened into earth with layers in it.
const WALL_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float lift = 14.0;
uniform float face_top = 2.0;
uniform vec2 size = vec2(48.0, 16.0);
varying vec2 local;
varying vec2 lift_uv;

void vertex() {
	local = VERTEX;
	vec4 a = SCREEN_MATRIX * CANVAS_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec4 b = SCREEN_MATRIX * CANVAS_MATRIX * MODEL_MATRIX * vec4(0.0, lift, 0.0, 1.0);
	lift_uv = (b.xy - a.xy) * vec2(0.5, -0.5);
}

void fragment() {
	vec3 ground = texture(screen_tex, SCREEN_UV + lift_uv).rgb;
	vec3 c;
	float alpha = COLOR.a;
	if (local.y > size.y) {
		// The shadow the lifted floor throws on the ground at its foot.
		c = vec3(0.0);
		alpha *= 0.35;
	} else if (local.y < face_top) {
		float edge = min(min(local.x, size.x - local.x), min(local.y + lift, face_top - local.y));
		c = min(ground * 1.12 + 0.03, vec3(1.0));
		if (edge < 1.0) {
			c = ground * 0.45;
		} else if (local.y + lift < 2.0) {
			c = mix(ground, vec3(1.0), 0.3);
		}
	} else {
		float t = clamp((local.y - face_top) / max(lift, 1.0), 0.0, 1.0);
		vec3 earth = vec3(0.36, 0.25, 0.17);
		c = mix(ground * 0.55, earth, 0.45) * (1.0 - 0.35 * t);
		if (mod(floor(local.y - face_top), 4.0) == 2.0) {
			c *= 0.78;
		}
		if (local.x < 1.0 || size.x - local.x < 1.0 || size.y - local.y < 1.0) {
			c *= 0.55;
		}
	}
	COLOR = vec4(c, alpha);
}
"""
static var _wall_shader: Shader

var kind: Kind = Kind.TRAP
var by: Node2D
## The two colours the glitched ground is drawn in: the main one and the sparks.
## BLUE and YELLOW for the MC; a Breecian maker sets RED and WHITE.
var main_color := BLUE
var spark_color := YELLOW
var _left := 0.0
var _flicker := 0.0
# Trap
var radius := 22.0
var _held := {}
var _released := {}
# Wave
var direction := Vector2.RIGHT
var length := 170.0
var damage := 0
var _head := 0.0
var _hit := {}
var _fading := 0.0
## Snake wave: steered by the player, its trail in local points, the head.
var steered := false
var steer := Vector2.ZERO
var _path := PackedVector2Array()
var _head_at := Vector2.ZERO
# Wall
var cells: Array[Vector2i] = []
## How far the floor has risen; tweened up to GLITCH.wall_rise, down as it crumbles.
var lift := 0.0:
	set(value):
		lift = value
		_update_wall_shader()
var _tile := Vector2(16, 16)
var _rect := Rect2()
var _body: StaticBody2D
var _group_id := ""
var _loader: TiledLoader
var _crumbling := 0.0

## Glitches the ground round `at` (global) for GLITCH.trap_seconds. `by` is the
## MC, who is never caught.
static func trap(parent: Node, at: Vector2, from: Node2D) -> GroundGlitch:
	var fx := GroundGlitch.new()
	fx.kind = Kind.TRAP
	fx.by = from
	fx.radius = float(GameData.GLITCH.trap_radius)
	fx._left = float(GameData.GLITCH.trap_seconds)
	fx.name = "GroundTrap"
	fx.z_index = 60
	# After every actor's own physics step, so a held body's move is undone.
	fx.process_physics_priority = 100
	parent.add_child(fx)
	fx.global_position = at
	fx.add_to_group("ground_trap")
	return fx

## Sends a crack from `from_point` along `toward` (a unit vector) that hits for
## `amount`.
static func wave(parent: Node, from_point: Vector2, toward: Vector2, amount: int, from: Node2D) -> GroundGlitch:
	var fx := GroundGlitch.new()
	fx.kind = Kind.WAVE
	fx.by = from
	fx.direction = toward.normalized()
	fx.length = float(GameData.GLITCH.wave_length)
	fx.damage = amount
	fx.name = "GroundWave"
	fx.z_index = 60
	parent.add_child(fx)
	fx.global_position = from_point
	fx.add_to_group("ground_wave")
	return fx

## A snake wave from `from_point`, starting along `toward`, that the player
## steers with `steer`.
static func snake(parent: Node, from_point: Vector2, toward: Vector2, amount: int, from: Node2D) -> GroundGlitch:
	var fx := wave(parent, from_point, toward, amount, from)
	fx.steered = true
	fx.name = "GroundSnake"
	fx.length = float(GameData.GLITCH.wave_snake_length)
	fx._path.append(Vector2.ZERO)
	return fx

## True while a snake wave still runs and can be steered.
func snaking() -> bool:
	return steered and _fading <= 0.0 and _head < length

## Stops a snake wave where its head is.
func end_snake() -> void:
	if steered and _fading <= 0.0:
		_fading = CRUMBLE_SECONDS

## Where the head of a snake wave is, in global coordinates.
func head_position() -> Vector2:
	return global_position + _head_at

## Raises a wall GLITCH.wall_cells tiles long across `facing`, centred on the
## tile `GLITCH.wall_distance` pixels in front of `from_point`. `loader` is the
## world's TiledLoader, or null where there is none (the arena).
static func wall(parent: Node, from_point: Vector2, facing: Vector2, loader: TiledLoader, from: Node2D, seconds: float = -1.0, cell_count: int = -1) -> GroundGlitch:
	var fx := GroundGlitch.new()
	fx.kind = Kind.WALL
	fx.by = from
	fx._loader = loader
	fx._left = float(GameData.GLITCH.wall_seconds) if seconds < 0.0 else seconds
	fx.name = "GroundWall"
	if loader != null:
		fx._tile = Vector2(loader.tile_size)
	var count := int(GameData.GLITCH.wall_cells) if cell_count < 0 else cell_count
	fx.cells = wall_cells_at(from_point, facing, fx._tile, count)
	var top_left := Vector2(fx.cells[0]) * fx._tile
	fx._rect = Rect2(top_left, Vector2(fx.cells[count - 1] - fx.cells[0] + Vector2i.ONE) * fx._tile)
	parent.add_child(fx)
	fx.global_position = fx._rect.position
	fx.add_to_group("ground_wall")
	fx._raise(facing.normalized())
	return fx

## The tiles a wall of `count` tiles raised from `from_point` across `facing`
## stands on (the middle one wall_distance ahead of the point). Malko's red
## warning line (KudMalko) is drawn on the same tiles.
static func wall_cells_at(from_point: Vector2, facing: Vector2, tile: Vector2, count: int) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	var center := Vector2i(((from_point + facing.normalized() * float(GameData.GLITCH.wall_distance)) / tile).floor())
	var across := Vector2i(roundi(absf(facing.y)), roundi(absf(facing.x)))
	for k in count:
		list.append(center + across * (k - count / 2))
	return list

## The rectangle a wall covers, in global coordinates.
func wall_rect() -> Rect2:
	return _rect

## True while `body` is held by this trap.
func holds(body: Node) -> bool:
	return body != null and _held.has(body.get_instance_id())

## True while `body` is held by any Ground Trap.
static func trapped(body: Node) -> bool:
	if body == null or not body.is_inside_tree():
		return false
	for fx in body.get_tree().get_nodes_in_group("ground_trap"):
		if (fx as GroundGlitch).holds(body):
			return true
	return false

func _physics_process(delta: float) -> void:
	match kind:
		Kind.TRAP:
			_step_trap(delta)
		Kind.WAVE:
			_step_wave(delta)
		Kind.WALL:
			_step_wall(delta)

func _process(delta: float) -> void:
	if kind == Kind.TRAP:
		# A tween run in the idle step (a hop, a dash) would move a held body
		# between physics steps.
		_hold_in_place()
	_flicker -= delta
	if _flicker <= 0.0:
		_flicker = 0.06
		queue_redraw()

# ---- Trap ----

func _step_trap(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_held.clear()
		queue_free()
		return
	for candidate in get_tree().get_nodes_in_group("damageable"):
		if not candidate is Node2D or candidate == by or candidate is Player or not is_instance_valid(candidate):
			continue
		var node := candidate as Node2D
		var id := node.get_instance_id()
		if _held.has(id) or _released.has(id) or not node.is_visible_in_tree():
			continue
		if node.global_position.distance_to(global_position) <= radius:
			var hold := _left
			if is_boss(node):
				hold = minf(hold, float(GameData.GLITCH.trap_boss_seconds))
			elif node.has_method("trap_hold"):
				hold = minf(hold, float(node.call("trap_hold")))
			_held[id] = {"body": node, "at": node.global_position, "left": hold}
			node.add_to_group("ground_trapped")
	for id in _held.keys():
		var entry: Dictionary = _held[id]
		# Untyped: a held fighter can be freed (the hacker arena frees beaten ones).
		var node: Variant = entry["body"]
		entry["left"] = float(entry["left"]) - delta
		if not is_instance_valid(node) or not node.is_in_group("damageable") or float(entry["left"]) <= 0.0:
			_release(id)
	_hold_in_place()

func _hold_in_place() -> void:
	for id in _held:
		var entry: Dictionary = _held[id]
		var node: Variant = entry["body"]
		if not is_instance_valid(node):
			continue
		node.global_position = entry["at"]
		if node is CharacterBody2D:
			(node as CharacterBody2D).velocity = Vector2.ZERO

func _release(id: int) -> void:
	var node: Variant = _held[id]["body"]
	_held.erase(id)
	_released[id] = true
	if is_instance_valid(node) and not GroundGlitch.trapped(node as Node):
		(node as Node).remove_from_group("ground_trapped")

func _exit_tree() -> void:
	for id in _held.keys():
		var node: Variant = _held[id]["body"]
		if is_instance_valid(node):
			(node as Node).remove_from_group("ground_trapped")
	_held.clear()
	if _loader != null and is_instance_valid(_loader) and not _group_id.is_empty():
		_loader.remove_runtime_group(_group_id)
		_group_id = ""

static func is_boss(node: Node) -> bool:
	var script := node.get_script() as Script
	while script != null:
		if BOSS_CLASSES.has(String(script.get_global_name())):
			return true
		script = script.get_base_script()
	return false

# ---- Wave ----

func _step_wave(delta: float) -> void:
	if _fading > 0.0:
		_fading -= delta
		modulate.a = clampf(_fading / CRUMBLE_SECONDS, 0.0, 1.0)
		if _fading <= 0.0:
			queue_free()
		return
	if steered:
		_step_snake(delta)
		return
	var before := _head
	_head = minf(length, _head + float(GameData.GLITCH.wave_speed) * delta)
	var half := float(GameData.GLITCH.wave_half_width) + BODY_RADIUS
	for candidate in get_tree().get_nodes_in_group("damageable"):
		if not candidate is Node2D or candidate == by or candidate is Player or not is_instance_valid(candidate):
			continue
		var node := candidate as Node2D
		var id := node.get_instance_id()
		if _hit.has(id) or not node.is_visible_in_tree():
			continue
		var offset := node.global_position - global_position
		var along := offset.dot(direction)
		if along < before - BODY_RADIUS or along > _head + BODY_RADIUS:
			continue
		if absf(offset.dot(direction.orthogonal())) > half:
			continue
		_hit[id] = true
		if node.has_method("knocked_by_ground"):
			node.knocked_by_ground()
		# The blow comes from under the body, a little behind it on the line.
		Player.land_blow(node, damage, node.global_position - direction * 8.0, false)
	queue_redraw()
	if _head >= length:
		_fading = CRUMBLE_SECONDS

## One step of a snake wave: the head turns toward `steer` and moves on, and
## hits each body its last step passed within the half width.
func _step_snake(delta: float) -> void:
	if steer.length_squared() > 0.01:
		var turn := float(GameData.GLITCH.wave_snake_turn) * delta
		var angle := clampf(direction.angle_to(steer.normalized()), -turn, turn)
		direction = direction.rotated(angle).normalized()
	var step := minf(float(GameData.GLITCH.wave_snake_speed) * delta, length - _head)
	var from := _head_at
	_head_at += direction * step
	_head += step
	if _path.is_empty() or _path[_path.size() - 1].distance_to(_head_at) >= 4.0:
		_path.append(_head_at)
	var half := float(GameData.GLITCH.wave_half_width) + BODY_RADIUS
	for candidate in get_tree().get_nodes_in_group("damageable"):
		if not candidate is Node2D or candidate == by or candidate is Player or not is_instance_valid(candidate):
			continue
		var node := candidate as Node2D
		var id := node.get_instance_id()
		if _hit.has(id) or not node.is_visible_in_tree():
			continue
		var local := node.global_position - global_position
		if Geometry2D.get_closest_point_to_segment(local, from, _head_at).distance_to(local) > half:
			continue
		_hit[id] = true
		if node.has_method("knocked_by_ground"):
			node.knocked_by_ground()
		Player.land_blow(node, damage, node.global_position - direction * 8.0, false)
	queue_redraw()
	if _head >= length or _off_ground(head_position()):
		_fading = CRUMBLE_SECONDS

## True when `at` is more than 1.5 tiles from any walkable floor of the map
## this effect is on. False when there is no map to ask.
func _off_ground(at: Vector2) -> bool:
	var world := get_parent().get_parent() if get_parent() != null else null
	var loader: TiledLoader = world.get("tiled_loader") as TiledLoader if world != null else null
	if loader == null:
		return false
	if loader.is_walkable_position(at):
		return false
	var floor_at := loader.nearest_walkable_position(at)
	return floor_at == Vector2.INF or floor_at.distance_to(at) > float(loader.tile_size.x) * 1.5

## The bodies this wave has hit so far.
func hit_count() -> int:
	return _hit.size()

# ---- Wall ----

func _raise(facing: Vector2) -> void:
	z_index = 100 + int(_rect.end.y)
	_body = StaticBody2D.new()
	_body.name = "WallBody"
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _rect.size
	shape.shape = rect
	shape.position = _rect.size * 0.5
	_body.add_child(shape)
	add_child(_body)
	_body.add_to_group("ground_wall_body")
	# A body caught where the wall comes up is pushed out to the far side.
	for candidate in get_tree().get_nodes_in_group("damageable"):
		if candidate is CharacterBody2D and candidate != by and is_instance_valid(candidate):
			var node := candidate as CharacterBody2D
			if _rect.grow(5.0).has_point(node.global_position):
				if node.has_method("knocked_by_ground"):
					node.knocked_by_ground()
				var past := _rect.get_center() + facing * (absf(facing.x) * _rect.size.x + absf(facing.y) * _rect.size.y) * 0.5 + facing * 9.0
				node.global_position = node.global_position * Vector2(absf(facing.y), absf(facing.x)) + past * Vector2(absf(facing.x), absf(facing.y))
	if _loader != null and is_instance_valid(_loader):
		_wall_count += 1
		_group_id = "ground_wall_%d" % _wall_count
		_loader.add_runtime_group(_group_id, cells, false)
	if _wall_shader == null:
		_wall_shader = Shader.new()
		_wall_shader.code = WALL_SHADER
	var shader_material := ShaderMaterial.new()
	shader_material.shader = _wall_shader
	material = shader_material
	lift = 0.0
	var tween := create_tween()
	tween.tween_property(self, "lift", float(GameData.GLITCH.wall_rise), 0.15)

func _update_wall_shader() -> void:
	var shader_material := material as ShaderMaterial
	if shader_material == null:
		return
	shader_material.set_shader_parameter("lift", lift)
	shader_material.set_shader_parameter("face_top", _rect.size.y - lift)
	shader_material.set_shader_parameter("size", _rect.size)
	queue_redraw()

func _step_wall(delta: float) -> void:
	if _crumbling > 0.0:
		_crumbling -= delta
		modulate.a = clampf(_crumbling / CRUMBLE_SECONDS, 0.0, 1.0)
		if _crumbling <= 0.0:
			queue_free()
		return
	_left -= delta
	if _left <= 0.0:
		crumble()

## Lets the wall fall: it stops blocking at once and fades out.
func crumble() -> void:
	if _crumbling > 0.0:
		return
	_crumbling = CRUMBLE_SECONDS
	create_tween().tween_property(self, "lift", 0.0, CRUMBLE_SECONDS)
	remove_from_group("ground_wall")
	if _body != null:
		_body.queue_free()
		_body = null
	if _loader != null and is_instance_valid(_loader) and not _group_id.is_empty():
		_loader.remove_runtime_group(_group_id)
		_group_id = ""

## True while the wall blocks (raised and not crumbling).
func standing() -> bool:
	return kind == Kind.WALL and _body != null

# ---- Drawing ----

func _draw() -> void:
	match kind:
		Kind.TRAP:
			_draw_trap()
		Kind.WAVE:
			_draw_wave()
		Kind.WALL:
			_draw_wall()

func _draw_trap() -> void:
	var fade := clampf(_left / 0.4, 0.0, 1.0)
	_draw_ellipse(Vector2.ZERO, Vector2(radius, radius * 0.6), Color(main_color, 0.28 * fade))
	_draw_ellipse(Vector2.ZERO, Vector2(radius * 0.7, radius * 0.42), Color(main_color, 0.22 * fade))
	for k in 26:
		var angle := randf() * TAU
		var spread := sqrt(randf())
		var at := Vector2(cos(angle) * radius, sin(angle) * radius * 0.6) * spread
		var color := main_color if k % 3 else spark_color
		draw_rect(Rect2(at.round(), Vector2(randi_range(2, 4), 2)), Color(color, 0.9 * fade))
	# The edge: short dashes round the patch.
	for k in 18:
		if randf() < 0.25:
			continue
		var angle := TAU * k / 18.0
		var at := Vector2(cos(angle) * radius, sin(angle) * radius * 0.6)
		draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(3, 2)), Color(spark_color if k % 2 else main_color, fade))

func _draw_wave() -> void:
	if steered:
		_draw_snake()
		return
	var across := direction.orthogonal()
	var half := float(GameData.GLITCH.wave_half_width)
	var steps := int(_head / 5.0)
	for k in steps:
		var at := direction * (k * 5.0 + randf_range(0.0, 3.0))
		var wobble := across * randf_range(-half * 0.5, half * 0.5)
		draw_rect(Rect2((at + wobble).round(), Vector2(3, 2)), main_color if k % 2 else spark_color)
		if randf() < 0.4:
			draw_rect(Rect2((at - wobble * 0.6).round(), Vector2(2, 2)), Color(main_color, 0.7))
	# The head of the crack: the ground breaking open.
	var head := direction * _head
	for k in 6:
		draw_rect(Rect2((head + across * randf_range(-half, half) + direction * randf_range(-4, 2)).round(), Vector2(3, 3)), spark_color if k % 2 else main_color)
	draw_line(Vector2.ZERO, head, Color(main_color, 0.35), 2.0)

## The snake wave's winding trail and its head.
func _draw_snake() -> void:
	var half := float(GameData.GLITCH.wave_half_width)
	for k in range(1, _path.size()):
		var a := _path[k - 1]
		var b := _path[k]
		var along := (b - a).normalized()
		var across := along.orthogonal()
		var at := a.lerp(b, randf())
		draw_rect(Rect2((at + across * randf_range(-half * 0.5, half * 0.5)).round(), Vector2(3, 2)), main_color if k % 2 else spark_color)
		if randf() < 0.4:
			draw_rect(Rect2((at + across * randf_range(-half * 0.3, half * 0.3)).round(), Vector2(2, 2)), Color(main_color, 0.7))
		draw_line(a, b, Color(main_color, 0.35), 2.0)
	var head_across := direction.orthogonal()
	for k in 6:
		draw_rect(Rect2((_head_at + head_across * randf_range(-half, half) + direction * randf_range(-4, 2)).round(), Vector2(3, 3)), spark_color if k % 2 else main_color)

## One rectangle from the lifted top down to the ground; WALL_SHADER paints the
## floor onto it.
func _draw_wall() -> void:
	draw_rect(Rect2(Vector2(0, -lift), Vector2(_rect.size.x, _rect.size.y + lift + 3.0)), Color.WHITE)

func _draw_ellipse(center: Vector2, half: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 20:
		var angle := TAU * k / 20.0
		points.append(center + Vector2(cos(angle) * half.x, sin(angle) * half.y))
	draw_colored_polygon(points, color)
