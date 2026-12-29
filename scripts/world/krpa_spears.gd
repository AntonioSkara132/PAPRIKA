class_name SevinaSpears
extends Node2D

## Sevina's spears in the Krpa bombardment. Sevina (the Republic's Istrator)
## makes spears come out of the ground or out of the empty air and moves them.
## Every attack shows a warning first, long enough to step away for a player who
## watches it, and only then do the spears come out:
## - line (line): a crack of gold sparks runs along the ground from a start
##   point toward a target and a little past it; then spears burst up along it
##   one after another, from the start end.
## - ring (ring): a faint gold ring marks the reach and a bright ring shrinks
##   from it to the middle; spears come up on the ring and then all stab in to
##   the middle point, hitting everyone inside the ring. The safe place is
##   outside the ring.
## - rain (rain): sparks gather in the air over each point with a shadow on the
##   ground under them; then a spear drops from each and sticks in the ground.
## - wall (wall): a crack like the line's, then a close row of spears comes up
##   across a way and stays for `hold_seconds`. Its walk cells are blocked
##   (TiledLoader.add_runtime_group) while it stands, so the route changes; then
##   the spears sink and the cells open again. Bodies standing on the row are
##   hit and pushed off it to the side they stood on.
## Each spear that comes up hits, within `hit_radius` of where it comes out,
## the party (the "party_target" group), the Enemy nodes in "damageable" (the
## Sokoli and the rest; the Republic kills everyone) while `hit_enemies` is
## true, and anything else the world handles in `on_hit_area` (the children).
## A spear that comes out inside Opto's shield bubble (OptoFighter's shields,
## group "opto_shield") breaks on it and hits nobody; a wall spear inside a
## bubble does not come up and leaves its cells open. Spent spears sink back
## into the ground or fade out of the air.
##
## The node draws its warnings itself, so add it anywhere in the world (the
## world's actors_root is fine); it uses world coordinates. Set `tiled_loader`
## before using `wall`.

## A spear hit `body` (party member or enemy) at `at`.
signal spear_hit(body: Node2D, at: Vector2)
## A spear came out inside Opto's shield and broke on it.
signal spear_broken(at: Vector2)
signal wall_raised(wall_id: String)
signal wall_lowered(wall_id: String)

const SPEAR_ART := "res://assets/art/republic/spear.png"
const SPEAR_LENGTH := 27.0
const GOLD := Color(1.0, 0.84, 0.3)
const SPARK := Color(1.0, 0.96, 0.62)
const CRACK := Color(0.16, 0.12, 0.1, 0.85)
## Warnings lie on the ground: above the tile layers, below the actors
## (whose z is 100 + y).
const GROUND_Z := 60
## Sparks in the air are drawn over everything.
const AIR_Z := 955
const RISE_SECONDS := 0.14
const STAY_SECONDS := 0.8
const SINK_SECONDS := 0.45
const DROP_SECONDS := 0.16
## Ground ellipses are drawn this flat, like ArtilleryShell's rings.
const FLAT := 0.62

## Damage of one spear to one body.
var damage := 14
## How far from where a spear comes out a body is hit (feet position).
var hit_radius := 9.0
## Seconds between the warning starting and the first spear.
var warning := 0.9
## Seconds between spears of a line or a wall.
var stagger := 0.06
## Distance between spears of a line.
var spacing := 12.0
## Distance between spears of a wall.
var wall_spacing := 7.0
## Whether spears hit Enemy nodes in "damageable".
var hit_enemies := true
## Called as on_hit_area.call(at: Vector2, radius: float, damage: int) for
## each spear that comes up (and for the ring's stab, with the ring radius), so
## the world can hit what is not a party body or an Enemy, e.g. the children.
var on_hit_area: Callable
## Bodies spears never hit (e.g. Dvornik while he has a scene).
var exclude: Array[Node] = []
## Needed for walls: the loader whose walk grid the wall blocks.
var tiled_loader: TiledLoader

var _time := 0.0
var _events: Array[Dictionary] = []
## wall id -> {"spears": Array[Sprite2D], "cells": Array[Vector2i]}
var _walls: Dictionary = {}
var _wall_count := 0
var _texture: Texture2D

func _ready() -> void:
	_texture = load(SPEAR_ART) as Texture2D

## Called with the loader, the spear damage and the hit callback.
func setup(loader: TiledLoader, spear_damage: int = 14, hit_area_callback: Callable = Callable()) -> void:
	tiled_loader = loader
	damage = spear_damage
	on_hit_area = hit_area_callback

func _process(delta: float) -> void:
	_time += delta
	if _events.is_empty():
		return
	var due: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	for event in _events:
		if float(event["t"]) <= _time:
			due.append(event)
		else:
			later.append(event)
	_events = later
	due.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	for event in due:
		(event["fn"] as Callable).call()

## True while an attack still has steps to play or a wall stands.
func busy() -> bool:
	return not _events.is_empty() or not _walls.is_empty()

func _after(delay: float, fn: Callable) -> void:
	_events.append({"t": _time + delay, "fn": fn})

# --- Attacks ---------------------------------------------------------------

## A line of spears from `from` toward `to`, running `overshoot` past `to`.
## Returns the seconds until the last spear is out.
func line(from: Vector2, to: Vector2, overshoot: float = 24.0) -> float:
	var direction := to - from
	if direction.length() < 1.0:
		direction = Vector2.DOWN
	var end := to + direction.normalized() * overshoot
	var count := maxi(2, int(from.distance_to(end) / spacing) + 1)
	var mark := _crack(from, end, warning)
	for i in count:
		var at := from.lerp(end, float(i) / float(count - 1))
		_after(warning + i * stagger, func() -> void: _ground_spear(at, randf_range(-0.18, 0.18)))
	var last := warning + count * stagger
	_after(last + 0.1, func() -> void: _free(mark))
	return last + RISE_SECONDS

## A ring of `count` spears round `center`, `radius` across, that stab in to
## the middle. Returns the seconds until the stab.
func ring(center: Vector2, radius: float = 38.0, count: int = 10) -> float:
	var mark := RingMark.new()
	mark.setup(center, radius, warning)
	_add_mark(mark, GROUND_Z)
	var stab := warning + RISE_SECONDS + 0.12
	_after(warning, func() -> void:
		_free(mark)
		var shielded := _in_shield(center)
		var spears: Array[Sprite2D] = []
		for k in count:
			var angle := TAU * float(k) / float(count)
			var base := center + Vector2(cos(angle), sin(angle) * FLAT) * radius
			# Leaning in toward the middle.
			var lean := clampf((center.x - base.x) / radius, -1.0, 1.0) * 0.55
			var spear := _spawn_spear(base, lean)
			_grow(spear)
			spears.append(spear)
		_after(stab - warning, func() -> void:
			for spear in spears:
				if not is_instance_valid(spear):
					continue
				var tween := spear.create_tween()
				var goal := center + (spear.position - center) * 0.22
				tween.tween_property(spear, "position", goal, 0.12)
			if shielded:
				for spear in spears:
					_break_spear(spear)
			else:
				_hit_area(center, radius, true)
				_after(0.12 + STAY_SECONDS, func() -> void:
					for spear in spears:
						_sink(spear))))
	return stab

## Spears dropped from the air on each of `points`, one after another.
## Returns the seconds until the last spear lands.
func rain(points: Array, drop_height: float = 70.0) -> float:
	var last := 0.0
	for i in points.size():
		var at: Vector2 = points[i]
		var delay := i * stagger * 2.0
		var mark := AirMark.new()
		mark.setup(at, drop_height, warning)
		_after(delay, func() -> void: _add_mark(mark, AIR_Z))
		_after(delay + warning, func() -> void:
			_free(mark)
			_air_spear(at, drop_height))
		last = delay + warning + DROP_SECONDS
	return last

## A row of spears from `from` to `to` that stays `hold_seconds` and blocks
## its walk cells meanwhile. Returns the wall's id (`wall_id` or a new one).
func wall(from: Vector2, to: Vector2, hold_seconds: float, wall_id: String = "") -> String:
	_wall_count += 1
	var id := wall_id if not wall_id.is_empty() else "sevina_wall_%d" % _wall_count
	var length := from.distance_to(to)
	var count := maxi(2, int(length / wall_spacing) + 1)
	var mark := _crack(from, to, warning)
	var spears: Array[Sprite2D] = []
	var no_cells: Array[Vector2i] = []
	_walls[id] = {"spears": spears, "cells": no_cells, "raised": false}
	for i in count:
		var at := from.lerp(to, float(i) / float(count - 1))
		_after(warning + i * stagger * 0.5, func() -> void:
			if not _walls.has(id):
				return
			if _in_shield(at):
				_break_at(at)
				return
			var spear := _spawn_spear(at, randf_range(-0.1, 0.1))
			_grow(spear)
			spears.append(spear)
			_hit_area(at, hit_radius, false))
	var up := warning + count * stagger * 0.5 + RISE_SECONDS
	_after(up, func() -> void:
		_free(mark)
		if not _walls.has(id):
			return
		_push_off(from, to)
		var cells := _wall_cells(from, to)
		_walls[id]["cells"] = cells
		_walls[id]["raised"] = true
		if tiled_loader != null and not cells.is_empty():
			tiled_loader.add_runtime_group(id, cells)
		wall_raised.emit(id))
	_after(up + hold_seconds, func() -> void: lower_wall(id))
	return id

## Sinks the wall `wall_id` and opens its cells.
func lower_wall(wall_id: String) -> void:
	if not _walls.has(wall_id):
		return
	var entry: Dictionary = _walls[wall_id]
	_walls.erase(wall_id)
	for spear: Sprite2D in entry["spears"]:
		_sink(spear)
	if tiled_loader != null:
		tiled_loader.remove_runtime_group(wall_id)
	if bool(entry["raised"]):
		wall_lowered.emit(wall_id)

## True while the wall `wall_id` stands (from its warning to its sinking).
func wall_up(wall_id: String) -> bool:
	return _walls.has(wall_id)

## The walk cells the wall `wall_id` blocks (empty before it is up).
func wall_cells(wall_id: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if _walls.has(wall_id):
		cells.assign(_walls[wall_id]["cells"])
	return cells

## Stops every attack still to come, sinks every wall and removes every spear
## and warning (e.g. at a checkpoint load or when the bombardment ends).
func clear() -> void:
	_events.clear()
	for id: String in _walls.keys():
		lower_wall(id)
	for child in get_children():
		child.queue_free()

# --- Spears ----------------------------------------------------------------

func _spawn_spear(base: Vector2, lean: float) -> Sprite2D:
	var spear := Sprite2D.new()
	spear.name = "Spear"
	spear.texture = _texture
	spear.centered = false
	spear.offset = Vector2(-2, -SPEAR_LENGTH)
	spear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spear.position = base
	spear.rotation = lean
	spear.z_as_relative = false
	spear.z_index = 100 + int(base.y)
	add_child(spear)
	return spear

## A spear growing up out of the ground from its butt, with a gold flash.
func _grow(spear: Sprite2D) -> void:
	spear.scale = Vector2(1, 0)
	spear.modulate = Color(1.7, 1.5, 0.7)
	var tween := spear.create_tween()
	tween.tween_property(spear, "scale", Vector2.ONE, RISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(spear, "modulate", Color.WHITE, 0.25)
	_puff(spear.position)

## One spear out of the ground at `at`: hits, stays a moment, sinks.
func _ground_spear(at: Vector2, lean: float) -> void:
	if _in_shield(at):
		_break_at(at)
		return
	var spear := _spawn_spear(at, lean)
	_grow(spear)
	_hit_area(at, hit_radius, false)
	_after(RISE_SECONDS + STAY_SECONDS, func() -> void: _sink(spear))

## One spear out of the air: it drops point first and sticks in the ground.
func _air_spear(at: Vector2, drop_height: float) -> void:
	var spear := _spawn_spear(at + Vector2(0, -drop_height), PI)
	# Rotated half a turn the point is at the sprite's position + 27 px down;
	# it stops with the point a few pixels into the ground.
	var stuck := at + Vector2(0, 3 - SPEAR_LENGTH)
	spear.position = stuck + Vector2(0, -drop_height)
	spear.modulate = Color(1.7, 1.5, 0.7, 0.0)
	var tween := spear.create_tween()
	tween.tween_property(spear, "modulate", Color(1.7, 1.5, 0.7, 1.0), 0.05)
	tween.tween_property(spear, "position", stuck, DROP_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_property(spear, "modulate", Color.WHITE, 0.2)
	_after(DROP_SECONDS + 0.05, func() -> void:
		if _in_shield(at):
			_break_spear(spear)
			return
		_puff(at)
		_hit_area(at, hit_radius, false)
		_after(STAY_SECONDS, func() -> void: _sink(spear)))

## A spent spear sinks into the ground (or fades, if it came from the air).
func _sink(spear: Sprite2D) -> void:
	if not is_instance_valid(spear) or spear.is_queued_for_deletion():
		return
	var tween := spear.create_tween()
	if absf(spear.rotation) < 1.0:
		tween.tween_property(spear, "scale", Vector2(1, 0), SINK_SECONDS).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(spear, "modulate:a", 0.0, SINK_SECONDS)
	else:
		tween.tween_property(spear, "modulate:a", 0.0, SINK_SECONDS)
	tween.tween_callback(spear.queue_free)

## A spear that met Opto's shield: it snaps in two pieces that fall away.
func _break_spear(spear: Sprite2D) -> void:
	if not is_instance_valid(spear):
		return
	_break_at(spear.position)
	spear.queue_free()

func _break_at(at: Vector2) -> void:
	for side in [-1.0, 1.0]:
		var piece := Line2D.new()
		piece.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -12)])
		piece.width = 2.0
		piece.default_color = Color(0.85, 0.78, 0.55)
		piece.position = at + Vector2(side * 2.0, -4)
		piece.z_as_relative = false
		piece.z_index = 100 + int(at.y)
		add_child(piece)
		var tween := piece.create_tween()
		tween.tween_property(piece, "position", piece.position + Vector2(side * 10.0, 6), 0.35)
		tween.parallel().tween_property(piece, "rotation", side * 1.6, 0.35)
		tween.parallel().tween_property(piece, "modulate:a", 0.0, 0.35)
		tween.tween_callback(piece.queue_free)
	var flash := Line2D.new()
	var points := ArtilleryShell.circle(8.0, 12)
	points.append(points[0])
	flash.points = points
	flash.width = 1.5
	flash.default_color = SPARK
	flash.position = at
	flash.z_as_relative = false
	flash.z_index = AIR_Z
	add_child(flash)
	var fade := flash.create_tween()
	fade.tween_property(flash, "scale", Vector2(2, 2), 0.25)
	fade.parallel().tween_property(flash, "modulate:a", 0.0, 0.25)
	fade.tween_callback(flash.queue_free)
	spear_broken.emit(at)

## A small puff of dust and gold where a spear comes out.
func _puff(at: Vector2) -> void:
	var puff := Polygon2D.new()
	puff.polygon = ArtilleryShell.circle(5.0, 10)
	puff.color = Color(0.75, 0.68, 0.55, 0.6)
	puff.position = at
	puff.z_as_relative = false
	puff.z_index = GROUND_Z + 1
	add_child(puff)
	var tween := puff.create_tween()
	tween.tween_property(puff, "scale", Vector2(2.2, 2.2), 0.3)
	tween.parallel().tween_property(puff, "modulate:a", 0.0, 0.3)
	tween.tween_callback(puff.queue_free)

# --- Hits ------------------------------------------------------------------

## Hits every body within `radius` of `at` (drawn flat when `flat`, as the
## ring is) and calls on_hit_area. Returns the bodies hit.
func _hit_area(at: Vector2, radius: float, flat: bool) -> Array[Node2D]:
	var hit: Array[Node2D] = []
	for node in SevinaSpears.bodies_in(get_tree(), at, radius, hit_enemies, flat):
		if exclude.has(node):
			continue
		node.take_damage(damage, at)
		hit.append(node)
		spear_hit.emit(node, at)
	if on_hit_area.is_valid():
		on_hit_area.call(at, radius, damage)
	return hit

## The party bodies (and, with `enemies`, the living Enemy nodes) whose feet
## are within `radius` of `at`. With `flat` the distance is measured on a
## flattened ellipse (FLAT), as for the rings drawn on the ground. Shared with
## SevinaBarrage.
static func bodies_in(tree: SceneTree, at: Vector2, radius: float, enemies: bool, flat: bool = false) -> Array[Node2D]:
	var found: Array[Node2D] = []
	var candidates := tree.get_nodes_in_group("party_target")
	if enemies:
		for node in tree.get_nodes_in_group("damageable"):
			if node is Enemy and int((node as Enemy).health) > 0 and not candidates.has(node):
				candidates.append(node)
	for node in candidates:
		if not node is Node2D or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var body := node as Node2D
		if not body.is_visible_in_tree() or not body.has_method("take_damage"):
			continue
		var offset := body.global_position - at
		if flat:
			offset.y /= FLAT
		if offset.length() <= radius:
			found.append(body)
	return found

## True when `at` is inside one of Opto's shield bubbles.
func _in_shield(at: Vector2) -> bool:
	for shield in get_tree().get_nodes_in_group("opto_shield"):
		if shield.has_method("covers") and not shield.is_queued_for_deletion() and bool(shield.call("covers", at)):
			return true
	return false

# --- Walls -----------------------------------------------------------------

## Every walk cell the segment from `from` to `to` passes through, except those
## under one of Opto's shields. Sampled every pixel, so a slanted wall has no
## diagonal gap.
func _wall_cells(from: Vector2, to: Vector2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if tiled_loader == null:
		return cells
	var size := Vector2(tiled_loader.tile_size)
	var steps := maxi(1, int(ceil(from.distance_to(to))))
	for i in steps + 1:
		var at := from.lerp(to, float(i) / float(steps))
		if _in_shield(at):
			continue
		var cell := Vector2i((at / size).floor())
		if not cells.has(cell):
			cells.append(cell)
	return cells

## Moves party bodies and enemies off the wall's row, to the side they stand
## on, so nobody ends up inside the blocked cells.
func _push_off(from: Vector2, to: Vector2) -> void:
	var along := (to - from)
	if along.length() < 0.5:
		return
	var normal := along.normalized().orthogonal()
	var clear_distance := (Vector2(tiled_loader.tile_size).length() if tiled_loader != null else 12.0) + 2.0
	for node in SevinaSpears.bodies_in(get_tree(), from.lerp(to, 0.5), along.length() * 0.5 + clear_distance, true):
		var offset := node.global_position - from
		var t := clampf(offset.dot(along) / along.length_squared(), 0.0, 1.0)
		var closest := from + along * t
		var side := node.global_position - closest
		if side.length() >= clear_distance:
			continue
		var direction := normal if side.dot(normal) >= 0.0 else -normal
		node.global_position = closest + direction * clear_distance

# --- Warnings ----------------------------------------------------------------

func _crack(from: Vector2, to: Vector2, seconds: float) -> CrackMark:
	var mark := CrackMark.new()
	mark.setup(from, to, seconds)
	_add_mark(mark, GROUND_Z)
	return mark

func _add_mark(mark: Node2D, z: int) -> void:
	mark.z_as_relative = false
	mark.z_index = z
	add_child(mark)

func _free(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()

## A crack that runs along the ground from `from` to `to` in the first 70% of
## the warning, with gold sparks at its running end, then glows until the
## spears come.
class CrackMark extends Node2D:
	var points := PackedVector2Array()
	var seconds := 0.9
	var elapsed := 0.0

	func setup(from: Vector2, to: Vector2, warning_seconds: float) -> void:
		name = "SpearCrack"
		seconds = maxf(0.2, warning_seconds)
		# A zigzag crack: points every 5 px, pushed a little to either side.
		var length := from.distance_to(to)
		var steps := maxi(2, int(length / 5.0))
		var normal := (to - from).normalized().orthogonal() if length > 0.5 else Vector2.RIGHT
		for i in steps + 1:
			var at := from.lerp(to, float(i) / float(steps))
			if i > 0 and i < steps:
				at += normal * randf_range(-1.6, 1.6)
			points.append(at)

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		var run := clampf(elapsed / (seconds * 0.7), 0.0, 1.0)
		var shown := maxi(2, int(ceil(run * (points.size() - 1))) + 1)
		var part := points.slice(0, mini(shown, points.size()))
		var glow := 0.55 + 0.45 * absf(sin(elapsed * 14.0))
		draw_polyline(part, CRACK, 2.0)
		draw_polyline(part, Color(SevinaSpears.GOLD, glow), 1.0)
		var tip: Vector2 = part[part.size() - 1]
		for k in 5:
			var spark := tip + Vector2(randf_range(-4, 4), randf_range(-5, 1))
			draw_rect(Rect2(spark, Vector2.ONE), SevinaSpears.SPARK)
		if run >= 1.0:
			for k in 3:
				var at: Vector2 = points[randi() % points.size()] + Vector2(0, randf_range(-3, 0))
				draw_rect(Rect2(at, Vector2.ONE), Color(SevinaSpears.SPARK, glow))

## The ring's warning: a faint ring at the full reach and a bright ring that
## shrinks from it to the middle over the warning.
class RingMark extends Node2D:
	var radius := 38.0
	var seconds := 0.9
	var elapsed := 0.0

	func setup(center: Vector2, ring_radius: float, warning_seconds: float) -> void:
		name = "SpearRing"
		position = center
		radius = ring_radius
		seconds = maxf(0.2, warning_seconds)

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _ellipse(r: float) -> PackedVector2Array:
		var points := ArtilleryShell.circle(r, 28)
		points.append(points[0])
		return points

	func _draw() -> void:
		var share := clampf(elapsed / seconds, 0.0, 1.0)
		draw_polyline(_ellipse(radius), Color(SevinaSpears.GOLD, 0.45), 1.0)
		draw_polyline(_ellipse(maxf(2.0, radius * (1.0 - share))), Color(1.0, 0.55, 0.25, 0.9), 1.5)
		for k in 4:
			var angle := randf() * TAU
			var at := Vector2(cos(angle), sin(angle) * SevinaSpears.FLAT) * radius
			draw_rect(Rect2(at + Vector2(0, -2), Vector2.ONE), SevinaSpears.SPARK)

## The rain's warning over one point: sparks gathering in the air where the
## spear will appear and a shadow growing on the ground below.
class AirMark extends Node2D:
	var height := 70.0
	var seconds := 0.9
	var elapsed := 0.0

	func setup(at: Vector2, drop_height: float, warning_seconds: float) -> void:
		name = "SpearSpark"
		position = at
		height = drop_height
		seconds = maxf(0.2, warning_seconds)

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		var share := clampf(elapsed / seconds, 0.0, 1.0)
		var shadow := ArtilleryShell.circle(2.0 + 5.0 * share, 12)
		draw_colored_polygon(shadow, Color(0.05, 0.04, 0.08, 0.25 + 0.3 * share))
		var top := Vector2(0, -height)
		var spread := 7.0 * (1.0 - share) + 1.5
		for k in 6:
			draw_rect(Rect2(top + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), Vector2.ONE), SevinaSpears.SPARK)
		draw_circle(top, 1.5 + share * 1.5, Color(SevinaSpears.GOLD, 0.5 + 0.5 * share))
		# A faint dotted line from the sparks to the ground.
		var y := -height + 4.0
		while y < -2.0:
			draw_rect(Rect2(Vector2(0, y), Vector2.ONE), Color(SevinaSpears.GOLD, 0.35))
			y += 4.0
