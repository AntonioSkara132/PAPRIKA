extends Node2D

signal arrived

const WARSHIP := preload("res://assets/art/oliver/engineerian_warship.png")
const ESCORT := preload("res://assets/art/ship_battle/kizaru_escort.png")
const GOLD := Color("ffe278")
const SOURCE := Vector2(151, 100)
const HUNTER := Vector2(89, 46)
const STERN := Vector2(256, 100)
const BOW := Vector2(111, 100)
const TARGETS := [HUNTER, STERN, BOW]
const SWINGS := [1.12, 2.14, 3.32]
const SPEED := 240.0
const DURATION := 8.6

var camera: Camera2D
var time := 0.0
var planet: ImageTexture
var boat := STERN + Vector2(2, 51)
var cuts := 0

func start() -> void:
	position = Vector2(-1100, -1100)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camera = Camera2D.new()
	camera.position = Vector2(200, 112)
	camera.zoom = Vector2.ONE * minf(get_viewport_rect().size.x / 400, get_viewport_rect().size.y / 225)
	add_child(camera)
	camera.make_current()
	planet = _elektrika()

func _impact(i: int) -> float:
	return SWINGS[i] + SOURCE.distance_to(TARGETS[i]) / SPEED

func _physics_process(delta: float) -> void:
	var before := time
	time += delta
	for i in SWINGS.size():
		if before < SWINGS[i] and time >= SWINGS[i]:
			GameAudio.play("swing")
		if before < _impact(i) and time >= _impact(i):
			cuts += 1
			GameAudio.play("blast", 80, 1.15 if i == 0 else 0.86)
	boat.x = 258 + 88 * smoothstep(0, 2.4, time) - 245 * smoothstep(3.9, 6.0, time) + 164 * smoothstep(6.4, DURATION, time)
	boat.y = 151 + 31 * smoothstep(0, 1.2, time) - 58 * smoothstep(4, 6.8, time)
	queue_redraw()
	if time >= DURATION:
		set_physics_process(false)
		arrived.emit()

func _draw() -> void:
	if planet == null:
		return
	var travel := 37 * time + 490 * smoothstep(3.9, 6.3, time) + 170 * smoothstep(6, DURATION, time)
	draw_rect(Rect2(-400, -240, 1200, 720), Color("11162e"))
	for n in 275:
		var x := fposmod(n * 179 - travel * (0.08 + n % 9 * 0.045), 650) - 125
		var y := (n * 71) % 345 - 60
		var streak := 12 * sin(PI * smoothstep(4.5, 6.4, time))
		draw_rect(Rect2(x, y, 1 + n % 2 + streak, 1), Color("9baed4") if n % 4 else Color("626a96"))
	var scroll := Vector2(12 * time + 410 * smoothstep(3.9, 6.25, time), 0)
	if time < 6.25:
		for n in 4:
			draw_circle(Vector2(365 + n * 3, -64 - n * 2 - 85 * smoothstep(4, 6, time)) - scroll * 0.6, 125 - n * 2, [Color("ffde95"), Color("dfaa65"), Color("b36e42"), Color("794538")][n])
		_fragment(ESCORT, Rect2(0, 0, 44, 28), 0, scroll)
		_fragment(WARSHIP, Rect2(86, 0, 96, 88), 1, scroll)
		_fragment(WARSHIP, Rect2(0, 0, 86, 88), 2, scroll)
		for i in SWINGS.size():
			_wave(i, scroll)
	if time > 5.4:
		var radius := 72 + 132 * smoothstep(6.4, DURATION, time)
		var center := Vector2(540 - 180 * smoothstep(5.4, 7.7, time), 113)
		draw_texture_rect(planet, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2), false)
	var size := 1.0 - 0.75 * smoothstep(7.1, DURATION, time)
	draw_set_transform(boat, 0, Vector2(-size, size))
	for y in [-5, 5]:
		draw_line(Vector2(14, y), Vector2(34 + 5 * sin(time * 32), y), Color("ff9643"), 3)
		draw_line(Vector2(14, y), Vector2(29, y), GOLD, 1)
	draw_texture(ESCORT, -ESCORT.get_size() / 2)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-400, -240, 1200, 720), Color(0.04, 0.06, 0.12, smoothstep(DURATION - 0.45, DURATION, time)))

func _fragment(tex: Texture2D, region: Rect2, i: int, scroll: Vector2) -> void:
	var age := maxf(0, time - _impact(i))
	var center: Vector2 = TARGETS[i] - scroll
	var half := region.size * Vector2(1, 0.5)
	var gap := 9 * (1 - exp(-age * 5)) + age * 10
	for side in [-1, 1]:
		var src := Rect2(region.position, half)
		if side > 0:
			src.position.y += half.y
		var seam: Vector2 = center + Vector2(0.58, 1) * gap * side
		var corner := seam - Vector2(half.x * 0.5, half.y if side < 0 else 0)
		draw_texture_rect_region(tex, Rect2(corner, half), src)
		if age > 0:
			var w := Vector2(half.x * 0.37, 0)
			draw_line(seam - w, seam + w, Color("ff872e").lerp(GOLD, exp(-age * 3)), 2)
	if age <= 0:
		return
	for n in 46:
		var offset := Vector2.from_angle(n * 2.4 + i) * (12 + n) * age
		var at := center + offset + Vector2((n % 11 - 5) * half.x / 12, 0)
		var color := GOLD if n % 3 else Color("ff872e")
		draw_rect(Rect2(at, Vector2(1 + n % 4, 2)), color.lerp(Color("6a728b"), smoothstep(0.18, 1.4, age)))

func _wave(i: int, scroll: Vector2) -> void:
	var radius: float = (time - SWINGS[i]) * SPEED
	if radius < 0 or radius > 182:
		return
	var at := SOURCE - scroll
	var heading := SOURCE.angle_to_point(TARGETS[i])
	var fade := 1 - smoothstep(150, 182, radius)
	for width in [12, 6, 2]:
		var color := Color(1, 0.65, 0.15, 0.32) if width == 12 else (GOLD if width == 6 else Color.WHITE)
		color.a *= fade
		draw_arc(at, radius, heading - 0.87, heading + 0.87, 64, color, width)

func _elektrika() -> ImageTexture:
	var image := Image.create(152, 152, false, Image.FORMAT_RGBA8)
	for y in 152:
		for x in 152:
			var p := Vector2(x - 76, y - 76) / 72
			var r := p.length()
			if r > 1.04:
				continue
			if r > 1:
				image.set_pixel(x, y, Color("a0ecff") if r < 1.02 else Color("4d91c9"))
				continue
			var z := sqrt(1 - r * r)
			var u := atan2(p.x, z) * 5
			var v := asin(p.y) * 6
			var land := sin(u + 1.3 * cos(v)) + sin(v + 1.6 * cos(u)) + 0.4 * cos(4 * u + 2 * sin(5 * v))
			var c := Color("2574a0") if land < -0.5 else Color("46bcbd")
			if land > 0:
				c = Color("9edb73") if land < 0.4 else Color("38895e")
			if sin(4 * v + cos(u) + 0.5 * sin(4 * u)) + sin(v - u) > 1.6 or absf(p.y) > 0.95:
				c = Color("edfff2")
			var light := clampf(0.4 + z - 0.55 * p.x - 0.28 * p.y, 0.08, 1)
			image.set_pixel(x, y, Color("133454").lerp(c, snappedf(light, 0.125)))
	return ImageTexture.create_from_image(image)
