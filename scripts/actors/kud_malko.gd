class_name KudMalko
extends KudFighter

## Malko, Level 15, in the council-room fight: Broadsword 52, Armor 5, 902
## health. An Admin with no hacker powers except Glitching. His moves:
##
## - Broadsword: the ordinary red half circle (KudFighter.start_melee).
## - War Pipes: he stops and plays for PIPES_SECONDS (4 s). While they play
##   every fighter is PIPES_TEMPO (1.5) times as fast: warnings shorter,
##   waits shorter, walking quicker. A hit on Malko cuts the tune off.
## - Tree Throw (his Glitching, user 2026-11-29):
##   every TREE_EVERY seconds, at any range up to TREE_REACH, the floor beside
##   him glitches red and white for TREE_GROW seconds and two caber trunks grow
##   out of it. He lifts the first while a red ring shows on the target for
##   TREE_WARN_FIRST seconds, then throws it in an arc like Dvornik's barrel
##   (TREE_FLIGHT); everyone in the ring is hit for tree_damage. As soon as it
##   lands he throws the second at a new ring where the target is then
##   (TREE_WARN_SECOND).
## - Fake Jump (KudFighter, "fake_jump" in his stats): his hitbox glitches up
##   into the air for 1 s, so blows from beside him do nothing, while his body
##   goes on fighting.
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
const TREE_EVERY := 8.0
const TREE_REACH := 220.0
const TREE_GROW := 0.5
const TREE_WARN_FIRST := 0.9
const TREE_WARN_SECOND := 0.7
const TREE_FLIGHT := 0.45
const TREE_ARC := 40.0
const TREE_RADIUS := 26.0
## Where the trees grow, beside him.
const TREE_SIDE := 16.0
const JUMP_EVERY := 7.0
const JUMP_FROM := 90.0
const WALL_WARN := 0.6
const WALL_SECONDS := 3.0
const WALL_EVERY := 9.0
const WALL_CELLS := 7
const WALL_FROM := 44.0
const WALL_TO := 170.0

var _pipes_wait := 6.0
var _tree_wait := 4.0
var _jump_wait := 7.0
var _wall_wait := 3.0
var _pipes_sprite: Sprite2D
## The trunks grown and not thrown yet.
var trees: Array[Sprite2D] = []
var _tree_patch: Node2D
var _flying: Sprite2D
var _flying_from := Vector2.ZERO
var _first_spot := Vector2.INF
## How many trunks he has thrown, for tests and traces.
var trees_thrown := 0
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
	_tree_wait = maxf(0.0, _tree_wait - rate)
	_jump_wait = maxf(0.0, _jump_wait - rate)
	_wall_wait = maxf(0.0, _wall_wait - rate)

func _choose(target: Node2D, offset: Vector2) -> bool:
	var distance := offset.length()
	if _wall_wait <= 0.0 and distance >= WALL_FROM and distance <= WALL_TO:
		if wall_fits(target.global_position):
			start_wall(target.global_position)
			return true
		_wall_wait = 1.5
	if _tree_wait <= 0.0 and distance <= TREE_REACH:
		start_trees(target.global_position)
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
		"tree_fly":
			_step_flight()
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

# ---------- Tree Throw ----------

## The floor beside him glitches and two trunks grow out of it; the throws follow.
func start_trees(at: Vector2) -> void:
	# The first ring goes where he aimed now, which takes Olgra's call.
	_first_spot = aim_spot(at)
	var side := signf(_first_spot.x - global_position.x)
	if side == 0.0:
		side = 1.0
	_begin("grow", TREE_GROW, Vector2(side, 0.0))
	_tree_wait = TREE_EVERY
	_remove_trees()
	var base := global_position + Vector2(side * TREE_SIDE, 0.0)
	_tree_patch = Polygon2D.new()
	(_tree_patch as Polygon2D).polygon = _ellipse(14.0)
	(_tree_patch as Polygon2D).color = Color(GlitchFx.RED, 0.5)
	_tree_patch.z_index = 55
	get_parent().add_child(_tree_patch)
	_tree_patch.global_position = base
	var flicker := _tree_patch.create_tween().set_loops()
	flicker.tween_property(_tree_patch, "modulate", Color(1.6, 1.6, 1.6), 0.08)
	flicker.tween_property(_tree_patch, "modulate", Color.WHITE, 0.08)
	for i in 2:
		var tree := Sprite2D.new()
		tree.texture = load(ART + "caber.png") as Texture2D
		tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tree.rotation = PI * 0.5
		tree.z_index = 100 + int(base.y)
		get_parent().add_child(tree)
		var half_long := tree.texture.get_width() * 0.5
		tree.global_position = base + Vector2((i * 2 - 1) * 6.0, -half_long)
		tree.scale = Vector2(0.1, 1.0)
		tree.modulate = Color(1.3, 0.7, 0.65)
		var grow := tree.create_tween()
		grow.tween_property(tree, "scale", Vector2.ONE, TREE_GROW)
		grow.tween_property(tree, "modulate", Color.WHITE, 0.15)
		trees.append(tree)

## A red ring where the target is now; the front trunk goes up over his head.
func _aim_tree(seconds: float) -> void:
	var target := _nearest_target()
	var spot := _first_spot
	_first_spot = Vector2.INF
	if not spot.is_finite():
		spot = aim_spot(target.global_position) if target != null else global_position + aim * 60.0
	_begin("tree_aim", seconds, spot - global_position)
	aim_point = spot
	var ring := Polygon2D.new()
	ring.polygon = _ellipse(TREE_RADIUS)
	ring.color = WARN_COLOR
	_show_warning(ring, spot)
	if not trees.is_empty():
		var tree := trees[0]
		tree.rotation = 0.0
		tree.scale = Vector2.ONE
		tree.global_position = global_position + Vector2(0, -36)
		tree.z_index = 950

func _step_flight() -> void:
	if _flying == null:
		return
	var t := clampf(1.0 - special_left / TREE_FLIGHT, 0.0, 1.0)
	_flying.global_position = _flying_from.lerp(aim_point + Vector2(0, -4), t) + Vector2(0, -sin(PI * t) * TREE_ARC)
	_flying.rotation = t * PI

func _land_tree() -> void:
	for node in _targets():
		if _in_ring((node as Node2D).global_position, aim_point, TREE_RADIUS):
			node.take_damage(_stat("tree_damage", 40), aim_point)
	if is_instance_valid(_flying):
		_flying.queue_free()
	_flying = null
	_clear_warning()
	var parent := get_parent()
	for i in 6:
		var bit := Polygon2D.new()
		bit.polygon = PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 1), Vector2(0, 1)])
		bit.color = Color(0.45, 0.31, 0.2)
		bit.position = aim_point + Vector2(0, -4)
		bit.rotation = i
		bit.z_index = 950
		parent.add_child(bit)
		var tween := bit.create_tween()
		tween.tween_property(bit, "position", aim_point + Vector2.from_angle(TAU * i / 6.0) * 16.0, 0.25)
		tween.tween_property(bit, "modulate:a", 0.0, 0.5)
		tween.tween_callback(bit.queue_free)
	var world := parent.get_parent()
	if world != null and world.has_method("shake_camera"):
		world.shake_camera(0.15, 2.0)

func special_hits(point: Vector2) -> bool:
	match special:
		"tree_aim", "tree_fly":
			return _in_ring(point, aim_point, TREE_RADIUS)
	return super.special_hits(point)

func _hit_time(target: Node2D) -> float:
	match special:
		"tree_aim":
			return special_left + TREE_FLIGHT if special_hits(target.global_position) else INF
		"tree_fly":
			return special_left if special_hits(target.global_position) else INF
	return super._hit_time(target)

func _release_kind(kind: String) -> bool:
	match kind:
		"grow":
			if is_instance_valid(_tree_patch):
				_tree_patch.queue_free()
			_tree_patch = null
			_aim_tree(TREE_WARN_FIRST)
			return false
		"tree_aim":
			if trees.is_empty():
				return true
			_flying = trees.pop_front()
			_flying_from = _flying.global_position
			var ring := _warning
			special = "tree_fly"
			special_left = TREE_FLIGHT
			_warning = ring
			return false
		"tree_fly":
			_land_tree()
			trees_thrown += 1
			if trees.is_empty():
				return true
			_aim_tree(TREE_WARN_SECOND)
			return false
		"wall":
			_raise_wall()
			return true
		"pipes":
			_stop_pipes()
			return true
	return true

func _remove_trees() -> void:
	for tree in trees:
		if is_instance_valid(tree):
			tree.queue_free()
	trees.clear()
	if is_instance_valid(_flying):
		_flying.queue_free()
	_flying = null
	if is_instance_valid(_tree_patch):
		_tree_patch.queue_free()
	_tree_patch = null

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
	_remove_trees()
