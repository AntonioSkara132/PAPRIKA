class_name KudMalko
extends KudFighter

## Malko, Level 16, in the council-room fight: Broadsword 52, Armor 5, 820
## health. An Admin with no hacker powers except Glitching. His moves:
##
## - Broadsword: the ordinary red half circle (KudFighter.start_melee).
## - War Pipes: he stops and plays for PIPES_SECONDS (4 s). While they play
##   every fighter is PIPES_TEMPO (1.5) times as fast: warnings shorter,
##   waits shorter, walking quicker. A hit on Malko cuts the tune off.
## - Caber: he heaves a tree trunk. A red band the width of the trunk shows its
##   path for CABER_WARN seconds, then it rolls the length of the room at
##   CABER_SPEED and hits everyone it passes once.
## - Jump: he crouches, a red ring marks where he lands, and he comes down with
##   the broadsword overhead; everyone in the ring is hit. He cannot be hit in
##   the air.
## - Glitch Wall (his Glitching): a red line shows, for WALL_WARN (0.6) seconds,
##   where a wall of glitched floor will rise: behind the MC, on the far side
##   from Malko, cutting off the way back. It is GroundGlitch's wall, the MC's
##   Ground Wall: it blocks bodies and arrows, WALL_SECONDS (3) long, with a
##   cooldown of WALL_EVERY (9) seconds. Then he comes in with the broadsword.
##   He does not use Combo.

const ART := "res://assets/art/phoenix/"
const PIPES_SECONDS := 4.0
const PIPES_EVERY := 14.0
const CABER_WARN := 0.9
const CABER_SPEED := 210.0
const CABER_HALF_WIDTH := 12.0
const CABER_EVERY := 8.0
const JUMP_EVERY := 7.0
const JUMP_FROM := 90.0
const WALL_WARN := 0.6
const WALL_SECONDS := 3.0
const WALL_EVERY := 9.0
const WALL_CELLS := 7
const WALL_FROM := 44.0
const WALL_TO := 170.0

var _pipes_wait := 6.0
var _caber_wait := 4.0
var _jump_wait := 7.0
var _wall_wait := 3.0
var _pipes_sprite: Sprite2D
var _caber_sprite: Sprite2D
var _caber_from := Vector2.ZERO
var _caber_to := Vector2.ZERO
var _caber_hit := {}
var _wall_spot := Vector2.ZERO
var _wall_face := Vector2.DOWN
## The wall Malko raised last, for tests and for the cooldown.
var last_wall: GroundGlitch

static func create(at: Vector2) -> KudMalko:
	var body := KudMalko.new()
	body.name = "KudMalko"
	body.setup("kud_malko", ART + "malko.png", at)
	return body

func _build_gear() -> void:
	_weapon_visual = Line2D.new()
	_weapon_visual.width = 2.0
	_weapon_visual.z_index = 2
	_weapon_visual.points = PackedVector2Array([Vector2(7, -4), Vector2(10, -14), Vector2(13, -28)])
	_weapon_visual.default_color = Color("d7e3e4")
	add_child(_weapon_visual)

func tempo_for_special() -> float:
	return 1.0 if special == "pipes" else tempo()

func _tick(delta: float) -> void:
	var rate := delta * tempo()
	_pipes_wait = maxf(0.0, _pipes_wait - rate)
	_caber_wait = maxf(0.0, _caber_wait - rate)
	_jump_wait = maxf(0.0, _jump_wait - rate)
	_wall_wait = maxf(0.0, _wall_wait - rate)

func _choose(target: Node2D, offset: Vector2) -> bool:
	var distance := offset.length()
	if _wall_wait <= 0.0 and distance >= WALL_FROM and distance <= WALL_TO:
		if wall_fits(target.global_position):
			start_wall(target.global_position)
			return true
		_wall_wait = 1.5
	if _caber_wait <= 0.0 and distance >= 70.0 and distance <= 260.0:
		start_caber(target.global_position)
		return true
	if _jump_wait <= 0.0 and distance >= JUMP_FROM:
		start_jump(aim_spot(target.global_position))
		_jump_wait = JUMP_EVERY
		return true
	if _pipes_wait <= 0.0 and not pipes_on and distance >= 50.0:
		start_pipes()
		return true
	return false

func _jump_radius() -> float:
	return 40.0

# ---------- War Pipes ----------

func start_pipes() -> void:
	_begin("pipes", PIPES_SECONDS, Vector2.DOWN)
	pipes_on = true
	_pipes_wait = PIPES_EVERY
	_pipes_sprite = Sprite2D.new()
	_pipes_sprite.texture = load(ART + "war_pipes.png") as Texture2D
	_pipes_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pipes_sprite.position = Vector2(-7, -22)
	_pipes_sprite.z_index = 3
	add_child(_pipes_sprite)
	var ring := Line2D.new()
	ring.width = 2.0
	ring.default_color = Color(1.0, 0.8, 0.3)
	for point in _ellipse(56.0):
		ring.add_point(point)
	ring.add_point(ring.points[0])
	_show_warning(ring, global_position)
	var tween := ring.create_tween().set_loops()
	tween.tween_property(ring, "scale", Vector2(1.25, 1.25), 0.5)
	tween.tween_property(ring, "scale", Vector2.ONE, 0.01)

func _step_special(delta: float) -> void:
	match special:
		"air":
			_step_air()
		"roll":
			_step_caber(delta)
		"pipes":
			if _pipes_sprite != null:
				_pipes_sprite.rotation = sin(special_left * 9.0) * 0.12

func _on_hit(_applied: int, _source_position: Vector2) -> void:
	if special == "pipes":
		_stop_pipes()
		_pipes_wait = PIPES_EVERY
		special = ""
		_clear_warning()
		_recover = 0.6

func _stop_pipes() -> void:
	# Only the Malko who is playing them ends the drone; an old one leaving the tree must not.
	if _pipes_sprite != null:
		pipes_on = false
	if is_instance_valid(_pipes_sprite):
		_pipes_sprite.queue_free()
	_pipes_sprite = null

# ---------- Caber ----------

## A red band along the room towards `at`, then the trunk rolls along it.
func start_caber(at: Vector2) -> void:
	var spot := aim_spot(at)
	var offset := spot - global_position
	var direction := Vector2(signf(offset.x), 0.0) if absf(offset.x) >= absf(offset.y) else Vector2(0.0, signf(offset.y))
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	_begin("caber", CABER_WARN, direction)
	_caber_wait = CABER_EVERY
	_caber_from = global_position + Vector2(0, -4)
	_caber_to = _room_edge(_caber_from, direction)
	_show_warning(_band(_caber_from, _caber_to, CABER_HALF_WIDTH * 2.0), Vector2.ZERO)

## Where a line from `from` along `direction` leaves the room Malko is in.
func _room_edge(from: Vector2, direction: Vector2) -> Vector2:
	var world := get_parent().get_parent()
	var rects: Dictionary = world.get("area_rects") if world != null else {}
	for id: String in rects:
		var rect: Rect2 = rects[id]
		if rect.has_point(from):
			if direction.x != 0.0:
				return Vector2(rect.end.x - 8.0 if direction.x > 0.0 else rect.position.x + 8.0, from.y)
			return Vector2(from.x, rect.end.y - 8.0 if direction.y > 0.0 else rect.position.y + 8.0)
	return from + direction * 300.0

func _in_band(point: Vector2, from: Vector2, to: Vector2, half: float) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(point + Vector2(0, -4), from, to)
	return closest.distance_to(point + Vector2(0, -4)) <= half

func special_hits(point: Vector2) -> bool:
	match special:
		"caber", "roll":
			return _in_band(point, _caber_from, _caber_to, CABER_HALF_WIDTH)
		"wall", "pipes":
			return false
	return super.special_hits(point)

func _hit_time(target: Node2D) -> float:
	if special == "roll":
		if not special_hits(target.global_position) or _caber_sprite == null:
			return INF
		var along := (target.global_position - _caber_sprite.global_position).dot(aim)
		return maxf(0.0, along) / CABER_SPEED if along >= -CABER_HALF_WIDTH else INF
	if special == "caber":
		if not special_hits(target.global_position):
			return INF
		return special_left + _caber_from.distance_to(target.global_position) / CABER_SPEED
	return super._hit_time(target)

func _step_caber(delta: float) -> void:
	if _caber_sprite == null:
		return
	var before := _caber_sprite.global_position
	var step := minf(CABER_SPEED * delta, before.distance_to(_caber_to))
	_caber_sprite.global_position = before + aim * step
	_caber_sprite.rotation = 0.0 if aim.x != 0.0 else PI * 0.5
	_caber_sprite.offset.y = sin(_caber_sprite.global_position.length() * 0.5) * 1.5
	for node in _targets():
		if _caber_hit.has(node.get_instance_id()):
			continue
		var body := (node as Node2D).global_position + Vector2(0, -4)
		if Geometry2D.get_closest_point_to_segment(body, before, _caber_sprite.global_position).distance_to(body) <= CABER_HALF_WIDTH:
			_caber_hit[node.get_instance_id()] = true
			node.take_damage(_stat("caber_damage", 26), _caber_sprite.global_position)
	if _caber_sprite.global_position.distance_to(_caber_to) < 1.0:
		special_left = 0.0

func _release_kind(kind: String) -> bool:
	match kind:
		"caber":
			_caber_hit.clear()
			_caber_sprite = Sprite2D.new()
			_caber_sprite.texture = load(ART + "caber.png") as Texture2D
			_caber_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_caber_sprite.z_index = 900
			get_parent().add_child(_caber_sprite)
			_caber_sprite.global_position = _caber_from
			special = "roll"
			special_left = _caber_from.distance_to(_caber_to) / CABER_SPEED + 0.1
			return false
		"roll":
			_remove_caber()
			return true
		"wall":
			_raise_wall()
			return true
		"pipes":
			_stop_pipes()
			return true
	return true

func _remove_caber() -> void:
	if is_instance_valid(_caber_sprite):
		_caber_sprite.queue_free()
	_caber_sprite = null

# ---------- Glitch Wall ----------

func _loader() -> TiledLoader:
	var world := get_parent().get_parent()
	return world.get("tiled_loader") as TiledLoader if world != null else null

func _tile() -> Vector2:
	var loader := _loader()
	return Vector2(loader.tile_size) if loader != null else Vector2(16, 16)

## False when the wall behind `at` would stand outside the room.
func wall_fits(at: Vector2) -> bool:
	var loader := _loader()
	if loader == null:
		return true
	var away := at - global_position
	var face := Vector2(signf(away.x), 0.0) if absf(away.x) >= absf(away.y) else Vector2(0.0, signf(away.y))
	return loader.is_walkable_position(at + face * float(GameData.GLITCH.wall_distance))

## Shows where the wall will rise: behind `at`, away from Malko, across the line
## between them.
func start_wall(at: Vector2) -> void:
	var spot := aim_spot(at)
	var away := spot - global_position
	_wall_face = Vector2(signf(away.x), 0.0) if absf(away.x) >= absf(away.y) else Vector2(0.0, signf(away.y))
	if _wall_face == Vector2.ZERO:
		_wall_face = Vector2.RIGHT
	_wall_spot = spot
	_begin("wall", WALL_WARN, _wall_face)
	_wall_wait = WALL_EVERY
	var rect := wall_warning_rect()
	var shape := Node2D.new()
	var fill := Polygon2D.new()
	fill.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	fill.color = Color(WARN_COLOR, 0.55)
	shape.add_child(fill)
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = OUTLINE_COLOR
	var centre := rect.get_center()
	if rect.size.x >= rect.size.y:
		line.points = PackedVector2Array([Vector2(rect.position.x, centre.y), Vector2(rect.end.x, centre.y)])
	else:
		line.points = PackedVector2Array([Vector2(centre.x, rect.position.y), Vector2(centre.x, rect.end.y)])
	shape.add_child(line)
	_show_warning(shape, Vector2.ZERO)

## The tiles the wall will stand on, as a rectangle in global coordinates.
func wall_warning_rect() -> Rect2:
	var tile := _tile()
	var cells := GroundGlitch.wall_cells_at(_wall_spot, _wall_face, tile, WALL_CELLS)
	return Rect2(Vector2(cells[0]) * tile, Vector2(cells[cells.size() - 1] - cells[0] + Vector2i.ONE) * tile)

func _raise_wall() -> void:
	var loader := _loader()
	last_wall = GroundGlitch.wall(get_parent(), _wall_spot, _wall_face, loader, self, WALL_SECONDS, WALL_CELLS)
	var rect := last_wall.wall_rect()
	# Anyone in the way when it comes up is put on Malko's side of it.
	for node in _targets():
		var body := node as Node2D
		if rect.grow(6.0).has_point(body.global_position):
			var thick := rect.size.y if _wall_face.x == 0.0 else rect.size.x
			var out := rect.get_center() - _wall_face * (thick * 0.5 + 10.0)
			body.global_position = Vector2(out.x if _wall_face.x != 0.0 else body.global_position.x, out.y if _wall_face.y != 0.0 else body.global_position.y)
	_melee_wait = 0.0

func _on_cancelled() -> void:
	_stop_pipes()
	_remove_caber()
