extends Node2D

signal intercepted
signal docked
signal split

const WARSHIP := preload("res://assets/art/oliver/engineerian_warship.png")
const ESCORT := preload("res://assets/art/ship_battle/kizaru_escort.png")
const PORT := Vector2(280, 153)
const HOME := Vector2(235, 102)
const GOLD := Color("ffe278")
var camera: Camera2D
var bow: Sprite2D
var stern: Sprite2D
var boat: Sprite2D
var hunter: Sprite2D
var steering := false
var time := 0.0
var beam := 0.0
var opening := 0.0
var speed := Vector2.ZERO

func _sprite(texture: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.position = at
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s

func _ready() -> void:
	position = Vector2(-1100, -1100)
	camera = Camera2D.new()
	camera.position = Vector2(200, 112)
	camera.zoom = Vector2.ONE * minf(get_viewport_rect().size.x / 400, get_viewport_rect().size.y / 225)
	add_child(camera)
	camera.make_current()
	bow = _sprite(WARSHIP, HOME - Vector2(48, 0))
	stern = _sprite(WARSHIP, HOME + Vector2(43, 0))
	bow.region_enabled = true
	stern.region_enabled = true
	bow.region_rect = Rect2(0, 0, 86, 88)
	stern.region_rect = Rect2(86, 0, 96, 88)
	boat = _sprite(ESCORT, Vector2(62, 153))
	hunter = _sprite(ESCORT, Vector2(-40, 50))

func intercept() -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for part in [bow, stern]:
		var end: Vector2 = part.position
		part.position += Vector2(300, -36)
		t.tween_property(part, "position", end, 2.3)
	boat.position = Vector2(-26, 160)
	t.tween_property(boat, "position", Vector2(62, 153), 1.65)
	t.chain().tween_callback(intercepted.emit)

func _physics_process(delta: float) -> void:
	time += delta
	queue_redraw()
	if not steering:
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	speed = speed.move_toward(direction * 88, delta * 310)
	var previous := boat.position
	boat.position += speed * delta
	boat.position = boat.position.clamp(Vector2(24, 60), Vector2(376, 195))
	if boat.position.x > 119 and boat.position.x < 350 and boat.position.y < 151:
		if previous.y >= 151:
			boat.position.y = 151
		else:
			boat.position.x = 119 if boat.position.x < HOME.x else 350
	boat.rotation = speed.y * 0.002
	if boat.position.distance_to(PORT) < 15:
		steering = false
		var t := create_tween().set_parallel()
		t.tween_property(boat, "position", PORT, 0.36)
		t.tween_property(boat, "rotation", 0.0, 0.36)
		t.chain().tween_callback(docked.emit)

func pursue() -> void:
	boat.position = PORT
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(hunter, "position", Vector2(120, 65), 1.4)
	t.tween_callback(intercepted.emit)

func strike() -> void:
	var oliver := _sprite(preload("res://assets/art/oliver/oliver.png"), hunter.position + Vector2(10, -13))
	oliver.scale = Vector2.ONE * 0.46
	var sword := _sprite(preload("res://assets/art/oliver/light_sword_b.png"), oliver.position + Vector2(2, 4))
	sword.offset = Vector2(17, 0)
	sword.scale = Vector2.ONE * 0.55
	sword.rotation = -1.35
	var t := create_tween()
	t.tween_interval(0.55)
	t.tween_property(sword, "rotation", 0.19, 0.14)
	t.tween_callback(func() -> void: GameAudio.play("swing"))
	t.tween_property(self, "beam", 1.0, 0.16)
	t.tween_callback(func() -> void: GameAudio.play("blast"))
	t.tween_property(self, "opening", 1.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.24)
	t.tween_callback(split.emit)

func _process(_delta: float) -> void:
	if opening <= 0:
		return
	bow.position = HOME - Vector2(48, 0) + Vector2(-32, 13) * opening
	stern.position = HOME + Vector2(43, 0) + Vector2(29, -7) * opening
	boat.position = stern.position + PORT - HOME - Vector2(43, 0)

func _draw() -> void:
	draw_rect(Rect2(-200, -200, 800, 640), Color("141831"))
	for n in 180:
		var x := fposmod(n * 179 - time * (3 + n % 17), 480) - 40
		draw_rect(Rect2(x, (n * 71) % 273 - 25, 1 + n % 2, 1), Color("9baed4"))
	for n in 4:
		draw_circle(Vector2(365 + n * 3, -64 - n * 2), 125 - n * 2, [Color("ffde95"), Color("dfaa65"), Color("b36e42"), Color("794538")][n])
	for s in [boat, hunter]:
		var exhaust: Vector2 = s.position - Vector2(16, 0)
		draw_line(exhaust, exhaust - Vector2(10 + 3 * sin(time * 21), 0), GOLD, 2)
	if steering:
		draw_arc(PORT, 17 + 2 * sin(time * 5), 0, TAU, 30, GOLD, 2)
		for n in 3:
			var tip := PORT - Vector2(26 + n * 10, 0)
			draw_polyline(PackedVector2Array([tip + Vector2(-4, -4), tip, tip + Vector2(-4, 4)]), GOLD, 2)
	if beam > 0:
		var start := Vector2(229, -16)
		var end := start + Vector2.DOWN * 260 * beam
		if opening < 0.7:
			draw_line(start, end, GOLD, 11 - 12 * opening)
			draw_line(start, end, Color.WHITE, 3)
		for n in 58:
			var at := Vector2(229, 70 + n * 41 % 72) + Vector2.from_angle(n * 2.4) * opening * (n + 10)
			draw_rect(Rect2(at, Vector2(2, 2)), GOLD if n % 3 else Color("ea6b30"))
