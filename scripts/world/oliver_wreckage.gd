extends Node2D

const PropList := preload("res://scripts/world/oliver_props.gd")
const FLOOR := preload("res://assets/art/oliver/area_duel.png")
const SPACE := preload("res://assets/art/oliver/void.png")
const DECK := Rect2(16, 12, 350, 320)
const EDGE := Color("ff9643")
const HOT := Color("fff3ac")
const IRON := Color("636576")
const DEPTH := Vector2(-4, 13)

var props: Array[Sprite2D] = []
var holes: Array[PackedVector2Array] = []
var broken := 0
var blocked := {}

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for item: Array in PropList.ITEMS:
		var prop := Sprite2D.new()
		prop.texture = load("res://assets/art/oliver/%s.png" % item[0])
		prop.position = item[1]
		add_child(prop)
		props.append(prop)

func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])

func _piece(texture: Texture2D, outline: PackedVector2Array, center: Vector2, uv_offset: Vector2) -> Polygon2D:
	var piece := Polygon2D.new()
	piece.position = center
	piece.texture = texture
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for pt in outline:
		points.append(pt - center)
		uv.append(pt + uv_offset)
	piece.polygon = points
	piece.uv = uv
	add_child(piece)
	return piece

func _sparks(at: Vector2, count: int) -> void:
	for i in count:
		var bit := Polygon2D.new()
		bit.polygon = _corners(Rect2(-1, -1, 2 + i % 5, 2))
		bit.color = [HOT, EDGE, IRON][i % 3]
		bit.position = at
		bit.rotation = i * 2.4
		bit.z_index = 3250
		add_child(bit)
		var travel := Vector2.from_angle(bit.rotation) * (12 + i * 7 % 33)
		var tween := bit.create_tween().set_parallel()
		tween.tween_property(bit, "position", at + travel, 0.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(bit, "modulate:a", 0.0, 0.4)
		tween.chain().tween_callback(bit.queue_free)

func _split(prop: Sprite2D, through: Vector2, direction: Vector2) -> void:
	var size := prop.texture.get_size()
	var rect := Rect2(prop.position - size * 0.5, size)
	var along := direction * size.length() * 2.0
	var normal := direction.orthogonal()
	var line := through + (prop.position - through).project(direction)
	for side in [-1, 1]:
		var out: Vector2 = normal * side
		var far := out * size.length() * 2.0
		var half := PackedVector2Array([line - along, line + along, line + along + far, line - along + far])
		for poly in Geometry2D.intersect_polygons(_corners(rect), half):
			var part := _piece(prop.texture, poly, prop.position, -rect.position)
			var fall := part.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fall.tween_property(part, "position", prop.position + out * (8 if side < 0 else 15), 0.44)
			fall.tween_property(part, "rotation", side * 0.18, 0.44)
			fall.tween_property(part, "modulate", Color("9d8187"), 0.56)
			if side > 0:
				fall.tween_property(part, "modulate:a", 0.0, 0.6).set_delay(0.65)
				fall.chain().tween_callback(part.queue_free)
	props.erase(prop)
	prop.queue_free()
	broken += 1
	_sparks(line, 15)
	if size.x >= 50:
		for i in 5:
			var flame := Polygon2D.new()
			flame.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(-4, -7), Vector2(3, -18), Vector2(6, 0)])
			flame.position = line + Vector2(i * 5 - 10, 0)
			flame.color = EDGE if i % 2 == 0 else HOT
			add_child(flame)
			var flicker := flame.create_tween().set_loops()
			flicker.tween_property(flame, "scale:y", 0.26, 0.11 + 0.01 * i)
			flicker.tween_property(flame, "scale:y", 1.0, 0.09 + 0.02 * i)

func wave(at: Vector2, forward: Vector2, radius: float) -> void:
	for i in range(props.size() - 1, -1, -1):
		var prop := props[i]
		var box := prop.get_rect()
		box.position += prop.position
		var nearest := at.clamp(box.position, box.end)
		if forward.dot(nearest - at) >= 0 and nearest.distance_squared_to(at) <= radius * radius:
			_split(prop, prop.position, Vector2.RIGHT)

func slash(start: Vector2, direction: Vector2) -> void:
	var end := start + direction * 510
	for i in range(props.size() - 1, -1, -1):
		var prop := props[i]
		var bounds := prop.get_rect()
		bounds.position += prop.position
		var corners := _corners(bounds)
		for j in corners.size():
			if Geometry2D.segment_intersects_segment(start, end, corners[j - 1], corners[j]) != null:
				_split(prop, start, direction)
				break
	var offset := direction.orthogonal() * 15
	var tip := start + direction * 20
	_carve(PackedVector2Array([tip, tip + direction * 12 - offset, end - offset, end + offset, tip + direction * 12 + offset]))

func crater(at: Vector2) -> void:
	for i in range(props.size() - 1, -1, -1):
		var prop := props[i]
		var size := prop.texture.get_size() * 0.5
		if at.distance_to(at.clamp(prop.position - size, prop.position + size)) <= 36:
			_split(prop, prop.position, Vector2.from_angle(i * 2.4))
	var points := PackedVector2Array()
	for i in 20:
		points.append(at + Vector2.from_angle(i * TAU / 20) * (31 + i * 7 % 10))
	_carve(points)

func _carve(outline: PackedVector2Array) -> void:
	for hole in Geometry2D.intersect_polygons(_corners(DECK), outline):
		var bounds := Rect2(hole[0], Vector2.ZERO)
		for point in hole:
			bounds = bounds.expand(point)
		var center := bounds.get_center()
		var chunk := _piece(FLOOR, hole, center, Vector2.ZERO)
		var fall := chunk.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(chunk, "position", center + Vector2(8, 41), 0.56)
		fall.tween_property(chunk, "rotation", 0.13, 0.56)
		fall.tween_property(chunk, "modulate", Color(0.25, 0.18, 0.25, 0), 0.56)
		fall.chain().tween_callback(chunk.queue_free)
		_sparks(center, 20)
		holes.append(hole)
		queue_redraw()

func new_blockers() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if holes.is_empty():
		return cells
	var shape: PackedVector2Array = holes.back()
	for y in range(52, 312, 8):
		for x in range(28, 358, 8):
			var point := Vector2(x, y)
			var cell := Vector2i((global_position + point) / 8)
			if not blocked.has(cell) and Geometry2D.is_point_in_polygon(point, shape):
				blocked[cell] = true
				cells.append(cell)
	return cells

func _draw() -> void:
	for hole in holes:
		var uv := PackedVector2Array()
		for pt in hole:
			uv.append(pt / SPACE.get_size())
		draw_colored_polygon(hole, Color.WHITE, uv, SPACE)
		for i in hole.size():
			var a := hole[i - 1]
			var b := hole[i]
			# Project the cut face down into the opening, never over the intact plates.
			if not Geometry2D.is_point_in_polygon((a + b) / 2 + DEPTH * 0.05, hole):
				continue
			var face := PackedVector2Array([a, b, b + DEPTH, a + DEPTH])
			for visible in Geometry2D.intersect_polygons(face, hole):
				draw_colored_polygon(visible, Color("30273a"))
			var n := maxi(1, roundi(a.distance_to(b) / 13))
			for j in n:
				var p := a.lerp(b, (j + 0.5) / n)
				if Geometry2D.is_point_in_polygon(p + DEPTH, hole):
					draw_line(a.lerp(b, float(j) / n), p + DEPTH, IRON, 2)
					draw_line(p + DEPTH, a.lerp(b, (j + 1.0) / n), IRON, 2)
					draw_line(p, p + DEPTH * 0.65, EDGE if j % 3 else Color("86bde4"))
		for i in hole.size():
			draw_line(hole[i - 1], hole[i], EDGE, 3)
			draw_line(hole[i - 1], hole[i], HOT, 1)
