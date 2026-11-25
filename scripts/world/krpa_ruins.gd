class_name DockRuins
extends Node2D

## The Krpa dock coming apart under Sevina's shelling. Every scenery sprite
## the map loader made ("krpa_scenery") can be hit twice:
## - level 1, burning: it goes dark and leans a little, flames lick along its
##   top and a smoke column rises from it;
## - level 2, fallen: it slumps to under half its height with a burst of dust,
##   a heap of rubble spreads round its foot and a smaller fire keeps burning.
## Only the drawing changes; the walk grid stays as it is, so a fallen house
## never shuts a way (the world's blockers do that, on purpose).
##
## hit(at, radius) raises the level of every building whose footprint is
## within `radius` of `at` and returns their indexes. restore(levels) puts the
## saved levels back without the dust. Sprites inside a `protect` rect (the
## Lasta, the airlock the party escapes through) are left alone.

signal fell(index: int, at: Vector2)

const FLAME := [Color(1.0, 0.82, 0.3), Color(1.0, 0.55, 0.18), Color(0.92, 0.3, 0.12)]
const SMOKE := Color(0.22, 0.2, 0.24, 0.55)
const RUBBLE := [Color("4a4452"), Color("5d5560"), Color("3a3440"), Color("6e5a4a")]
const BURNT := Color(0.58, 0.48, 0.48)
const FALLEN := Color(0.42, 0.36, 0.38)
const FALLEN_HEIGHT := 0.45
## A wider sprite than this is the quay edge or a pad, not a building.
const MAX_WIDTH := 300.0

## index -> {"node": Node2D, "rect": Rect2, "level": int, "fx": Node2D}
var buildings: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func setup(loader: TiledLoader, protect: Array[Rect2]) -> void:
	_rng.randomize()
	var root := loader.get_node_or_null("MapObjects")
	if root == null:
		return
	var index := 0
	for node in root.get_children():
		if not node is Node2D or String(node.get_meta("object_name", "")) != "krpa_scenery":
			continue
		var holder := node as Node2D
		var sprite := holder.get_child(0) as Sprite2D if holder.get_child_count() > 0 else null
		if sprite == null or sprite.texture == null:
			continue
		var size := Vector2(sprite.texture.get_size()) * sprite.scale
		var rect := Rect2(holder.position, size)
		index += 1
		if size.x > MAX_WIDTH or protect.any(func(r: Rect2) -> bool: return r.intersects(rect)):
			continue
		buildings[index] = {"node": holder, "rect": rect, "level": 0, "fx": null}

func level(index: int) -> int:
	return int(buildings[index]["level"]) if buildings.has(index) else 0

## Indexes of standing (not fallen) buildings whose footprint lies in `area`.
func standing_in(area: Rect2) -> Array[int]:
	var out: Array[int] = []
	for index: int in buildings:
		if int(buildings[index]["level"]) < 2 and area.intersects(buildings[index]["rect"]):
			out.append(index)
	return out

## Where a shell aimed at a building lands: the middle of its foot.
func foot(index: int) -> Vector2:
	var rect: Rect2 = buildings[index]["rect"]
	return Vector2(rect.get_center().x, rect.end.y - 4.0)

func hit(at: Vector2, radius: float) -> Array[int]:
	var changed: Array[int] = []
	for index: int in buildings:
		var entry: Dictionary = buildings[index]
		if int(entry["level"]) >= 2:
			continue
		var rect: Rect2 = entry["rect"]
		# The shell has to land on its foot, not behind its roof.
		var footprint := Rect2(rect.position.x, rect.end.y - maxf(16.0, rect.size.y * 0.4), rect.size.x, maxf(16.0, rect.size.y * 0.4))
		if footprint.grow(radius).has_point(at):
			_set_level(index, int(entry["level"]) + 1, true)
			changed.append(index)
	return changed

func restore(levels: Dictionary) -> void:
	for index: int in levels:
		if buildings.has(index) and int(levels[index]) > level(index):
			_set_level(index, int(levels[index]), false)

func _set_level(index: int, to: int, animate: bool) -> void:
	var entry: Dictionary = buildings[index]
	var holder: Node2D = entry["node"]
	var rect: Rect2 = entry["rect"]
	entry["level"] = to
	if is_instance_valid(entry["fx"]):
		(entry["fx"] as Node).queue_free()
	var fx := Node2D.new()
	fx.z_as_relative = false
	fx.z_index = 100 + int(rect.end.y) + 1
	add_child(fx)
	entry["fx"] = fx
	if to == 1:
		holder.modulate = BURNT
		holder.rotation_degrees = _rng.randf_range(-3.0, 3.0)
		_flames(fx, Vector2(rect.position.x, rect.position.y + 4.0), rect.size.x, 4)
		_smoke_column(fx, rect.get_center() - Vector2(0, rect.size.y * 0.4))
	else:
		var low := rect.size.y * FALLEN_HEIGHT
		var settle := Vector2(holder.position.x, rect.end.y - low)
		holder.modulate = FALLEN
		if animate:
			var tween := holder.create_tween()
			tween.tween_property(holder, "scale:y", FALLEN_HEIGHT, 0.35).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(holder, "position", settle, 0.35).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(holder, "rotation_degrees", _rng.randf_range(-6.0, 6.0), 0.35)
			_dust(rect)
			fell.emit(index, foot(index))
		else:
			holder.scale.y = FALLEN_HEIGHT
			holder.position = settle
			holder.rotation_degrees = _rng.randf_range(-6.0, 6.0)
		_rubble(fx, rect)
		_flames(fx, Vector2(rect.position.x + rect.size.x * 0.2, rect.end.y - low * 0.6), rect.size.x * 0.6, 2)
		_smoke_column(fx, Vector2(rect.get_center().x, rect.end.y - low))

func _flames(parent: Node2D, from: Vector2, width: float, count: int) -> void:
	for i in count:
		var flame := Polygon2D.new()
		var w := _rng.randf_range(5.0, 9.0)
		var h := _rng.randf_range(9.0, 16.0)
		flame.polygon = PackedVector2Array([Vector2(-w / 2, 0), Vector2(-w / 4, -h * 0.6), Vector2(0, -h), Vector2(w / 4, -h * 0.55), Vector2(w / 2, 0)])
		flame.color = FLAME[i % FLAME.size()]
		flame.position = from + Vector2(width * (i + 0.5) / count + _rng.randf_range(-4, 4), 0)
		parent.add_child(flame)
		var tween := flame.create_tween().set_loops()
		var t := _rng.randf_range(0.18, 0.3)
		tween.tween_property(flame, "scale", Vector2(0.8, 1.25), t)
		tween.tween_property(flame, "scale", Vector2(1.1, 0.8), t)

## Puffs that rise from `at` and fade, one after another, for as long as it burns.
func _smoke_column(parent: Node2D, at: Vector2) -> void:
	var timer := Timer.new()
	timer.wait_time = _rng.randf_range(0.5, 0.8)
	timer.autostart = true
	parent.add_child(timer)
	timer.timeout.connect(func() -> void:
		var puff := Polygon2D.new()
		puff.polygon = ArtilleryShell.circle(_rng.randf_range(4.0, 7.0), 10)
		puff.color = SMOKE
		puff.position = at + Vector2(_rng.randf_range(-5, 5), 0)
		puff.z_as_relative = false
		puff.z_index = 965 + int(at.y)
		parent.add_child(puff)
		var rise := puff.create_tween()
		rise.tween_property(puff, "position", puff.position + Vector2(_rng.randf_range(-10, 10), -60), 3.0)
		rise.parallel().tween_property(puff, "scale", Vector2(2.6, 2.6), 3.0)
		rise.parallel().tween_property(puff, "modulate:a", 0.0, 3.0)
		rise.tween_callback(puff.queue_free))

func _rubble(parent: Node2D, rect: Rect2) -> void:
	for i in int(clampf(rect.size.x / 6.0, 5.0, 18.0)):
		var chunk := Polygon2D.new()
		var s := _rng.randf_range(2.0, 5.0)
		chunk.polygon = PackedVector2Array([Vector2(-s, 0), Vector2(-s * 0.4, -s), Vector2(s * 0.7, -s * 0.8), Vector2(s, 0)])
		chunk.color = RUBBLE[_rng.randi() % RUBBLE.size()]
		chunk.position = Vector2(rect.position.x + _rng.randf_range(-6.0, rect.size.x + 6.0), rect.end.y + _rng.randf_range(-3.0, 6.0))
		parent.add_child(chunk)

func _dust(rect: Rect2) -> void:
	for i in 10:
		var puff := Polygon2D.new()
		puff.polygon = ArtilleryShell.circle(_rng.randf_range(5.0, 9.0), 10)
		puff.color = Color(0.55, 0.5, 0.48, 0.7)
		puff.position = Vector2(rect.position.x + rect.size.x * _rng.randf(), rect.end.y - _rng.randf_range(0.0, 10.0))
		puff.z_as_relative = false
		puff.z_index = 968 + int(rect.end.y)
		add_child(puff)
		var tween := puff.create_tween()
		tween.tween_property(puff, "position", puff.position + Vector2(_rng.randf_range(-24, 24), _rng.randf_range(-18, 2)), 0.9).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(puff, "scale", Vector2(2.0, 2.0), 0.9)
		tween.parallel().tween_property(puff, "modulate:a", 0.0, 0.9)
		tween.tween_callback(puff.queue_free)
