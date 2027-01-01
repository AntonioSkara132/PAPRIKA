extends Node2D

const Boss := preload("res://scripts/actors/oliver_boss.gd")
const Wreckage := preload("res://scripts/world/oliver_wreckage.gd")
const WALK := Rect2(31, 57, 319, 248)
const WAVE_REACH := 460.0
var ship: GameWorld
var mc: Player
var boss: Boss
var wreckage: Wreckage
var warning: Node2D
var cuts := 0
var stains: Array[Vector2] = []
var opto: Sprite2D
var bubble: Node2D
var launch: Tween
var shake := 0.0
var emergency: Polygon2D
var landing := Vector2(656, 231)
var rope: Line2D
var wounds: Node2D

func start(world: GameWorld, origin: Vector2, at: Vector2) -> void:
	ship = world
	mc = world.player
	position = origin
	z_index = 12
	wreckage = Wreckage.new()
	add_child(wreckage)
	emergency = Polygon2D.new()
	emergency.polygon = PackedVector2Array([Vector2(16, 12), Vector2(366, 12), Vector2(366, 332), Vector2(16, 332)])
	emergency.color = Color(0.08, 0.02, 0.15, 0)
	add_child(emergency)
	warning = Node2D.new()
	warning.z_index = 2
	warning.draw.connect(_draw_warning)
	add_child(warning)
	boss = Boss.new()
	boss.deck = self
	boss.mc = mc
	boss.position = at
	world.actors_root.add_child(boss)
	wounds = Node2D.new()
	mc.add_child(wounds)

func constrain(at: Vector2) -> Vector2:
	return position + (at - position).clamp(WALK.position, WALK.end)

func _clear_under(at: Vector2) -> bool:
	for offset: Vector2 in [Vector2(-6, -7), Vector2(0, -7), Vector2(6, -7), Vector2(-6, 0), Vector2.ZERO, Vector2(6, 0)]:
		if not ship.tiled_loader.is_walkable_position(at + offset):
			return false
	return true

func footing(at: Vector2, avoid := Vector2.INF) -> Vector2:
	var start := constrain(at)
	if _clear_under(start) and start.distance_to(avoid) >= 14:
		return start
	for radius in range(4, 420, 4):
		var count := maxi(16, radius)
		for k in count:
			var candidate := start + Vector2.from_angle(k * TAU / count) * radius
			if WALK.has_point(candidate - position) and candidate.distance_to(avoid) >= 14 and _clear_under(candidate):
				return candidate
	return start

func _physics_process(delta: float) -> void:
	if not is_instance_valid(boss) or boss.stopped:
		return
	mc.position = constrain(mc.position)
	var damage := minf(1, cuts / 6.0)
	emergency.color = Color(0.08 + 0.31 * pow(maxf(0, sin(boss.elapsed * 4.5)), 4), 0.02, 0.15, damage * 0.47)
	warning.queue_redraw()
	shake = maxf(0, shake - delta)
	ship._camera.offset = Vector2(sin(shake * 111), cos(shake * 85)) * shake * 24

	if mc.ui_is_open():
		return
	for wave in waves.duplicate():
		var previous: float = wave.radius
		wave.radius += 300 * delta
		_wave_contact(wave, previous)
		if boss.stopped:
			return
		wave.modulate.a = clampf((WAVE_REACH - wave.radius) / 45, 0, 1)
		wave.queue_redraw()
		if wave.radius >= WAVE_REACH:
			waves.erase(wave)
			wave.queue_free()

func break_floor(at: Vector2, direction: Vector2) -> void:
	GameAudio.play("blast")
	shake = 0.32 if direction == Vector2.ZERO else 0.25
	for wall in get_tree().get_nodes_in_group("ground_wall"):
		wall.crumble()
	if direction == Vector2.ZERO:
		wreckage.crater(at - position)
	else:
		wreckage.slash(at - position, direction)
		_flash(at, _line_end(at, direction), 13)
	var cells := wreckage.new_blockers()
	if cells.is_empty():
		return
	ship.tiled_loader.add_runtime_group("split_%d" % cuts, cells)
	cuts += 1
	mc.position = footing(mc.position)
	if direction != Vector2.ZERO:
		boss.position = footing(boss.position, mc.position)

func _line_end(start: Vector2, direction: Vector2) -> Vector2:
	var bounds := Wreckage.DECK
	var point := start - position
	var distance := 510.0
	if direction.x != 0:
		distance = minf(distance, ((bounds.end.x if direction.x > 0 else bounds.position.x) - point.x) / direction.x)
	if direction.y != 0:
		distance = minf(distance, ((bounds.end.y if direction.y > 0 else bounds.position.y) - point.y) / direction.y)
	return start + direction * distance

func _flash(a: Vector2, b: Vector2, width: float) -> void:
	for k in [1.0, 0.4]:
		var slash := Line2D.new()
		slash.z_index = 3300
		slash.points = PackedVector2Array([a - position, b - position])
		slash.default_color = Color("ffd24c") if k == 1.0 else Color.WHITE
		slash.width = width * k
		add_child(slash)
		var fade := slash.create_tween()
		fade.tween_property(slash, "modulate:a", 0.0, 0.21)
		fade.tween_callback(slash.queue_free)

class LightWave extends Node2D:
	var radius := 42.0
	var passed := false
	var heavy := false

	func _draw() -> void:
		# The opposite half of the cruiser and Veki's escort are beyond the breach.
		var points := PackedVector2Array()
		for i in 97:
			var point := Vector2.from_angle(PI * (i / 96.0 - 0.5)) * radius
			if (position + point.rotated(rotation)).x <= Wreckage.DECK.end.x + 30:
				points.append(point)
			else:
				_glow(points)
				points.clear()
		_glow(points)

	func _glow(points: PackedVector2Array) -> void:
		if points.size() < 2:
			return
		draw_polyline(points, Color(1, 0.65, 0.08, 0.28), 16)
		draw_polyline(points, Boss.GOLD, 6)
		draw_polyline(points, Color.WHITE, 2)

var waves: Array[LightWave] = []

func sweep(at: Vector2, heading: float, heavy: bool) -> void:
	shake = 0.11
	var wave := LightWave.new()
	wave.position = at - position + Vector2.UP * 8
	wave.rotation = heading
	wave.heavy = heavy
	wave.z_index = 3300
	add_child(wave)
	waves.append(wave)
	_wave_contact(wave, 0.0)

func _wave_contact(wave: LightWave, previous: float) -> void:
	wreckage.wave(wave.position, Vector2.from_angle(wave.rotation), wave.radius)
	if wave.passed:
		return
	var offset := wave.to_local(mc.global_position + Vector2.UP * 8)
	if offset.x < 0 or offset.length() < previous - 5 or offset.length() > wave.radius + 5:
		return
	wave.passed = true
	if wave.heavy and mc.is_phasing():
		mc.drain_glitch(mc.glitch_meter)
		GameState.notify("The Light Sword drained your glitch energy.")
	boss._hit(48 if wave.heavy else 38)

func punch(a: Vector2, b: Vector2) -> void:
	_flash(a + Vector2.UP * 10, b + Vector2.UP * 10, 5)
	shake = 0.14

func blood(at: Vector2) -> void:
	stains.append(at - position)
	if at == mc.position and wounds.get_child_count() < 7:
		var mark := Polygon2D.new()
		mark.color = Color("b42237")
		mark.polygon = PackedVector2Array([Vector2.ZERO, Vector2(3, 0), Vector2(2, 4), Vector2(0, 2)])
		mark.position = Vector2(wounds.get_child_count() * 5 % 10 - 5, -14 + wounds.get_child_count())
		wounds.add_child(mark)
	queue_redraw()

func _draw() -> void:
	for stain in stains:
		for n in 12:
			draw_rect(Rect2(stain + Vector2.from_angle(2.4 * n) * n, Vector2(3, 2)), Color("9e1836"))

func _draw_warning() -> void:
	if boss.stopped:
		return
	if boss.move == "lift":
		var start := boss.position - position
		var end := _line_end(boss.position, boss.slash_dir) - position
		warning.draw_line(start, end, Color(1, 0.15, 0.08, 0.36), Boss.LANE * 2)
		warning.draw_line(start, end, Boss.RED, 2)
	elif boss.move == "jump":
		var center := boss.aim - position
		var progress := 1.0 - boss.left / boss.jump_time
		warning.draw_circle(center, Boss.IMPACT, Color(1, 0.16, 0.08, 0.12 + progress * 0.18))
		warning.draw_arc(center, Boss.IMPACT, 0, TAU, 56, Boss.RED, 2)
		warning.draw_arc(center, Boss.IMPACT * (1.0 - progress), 0, TAU, 48, Boss.GOLD)
		warning.draw_set_transform(center, 0, Vector2(1, 0.36))
		warning.draw_circle(Vector2.ZERO, 9 + progress * 11, Color(0.06, 0.05, 0.14, 0.8))

func _clear_attacks() -> void:
	warning.hide()
	for wave in waves:
		wave.queue_free()
	waves.clear()
	mc.cancel_ground_aims()
	for node in ship.actors_root.get_children():
		if node is GroundGlitch or node is Projectile:
			node.queue_free()

func _freeze() -> void:
	boss.stopped = true
	boss._label.hide()
	boss.fist.hide()
	if boss.is_in_group("damageable"):
		boss.remove_from_group("damageable")
	boss.collision_layer = 0
	ship._camera.offset = Vector2.ZERO
	mc.set_physics_process(false)
	mc.set_process_unhandled_input(false)
	_clear_attacks()
	queue_redraw()

func rescue() -> void:
	_freeze()
	ship._ui().refresh_location()
	boss.blade.rotation = -boss.side * 1.5
	GameAudio.play("hit")
	mc.rotation = -1.3
	ship.screen_flash(Color(0.7, 0, 0, 0.4), 0.35)
	launch = create_tween()
	launch.tween_interval(0.6)
	launch.tween_callback(_shield)
	launch.tween_interval(0.22)
	launch.tween_callback(func() -> void: ship._say([["You", "Opto!"], ["Opto", "VEKI! GET THEM OUT OF HERE!"]], _throw))

func _shield() -> void:
	opto = Sprite2D.new()
	opto.texture = preload("res://assets/art/skamp/opto.png")
	opto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	opto.z_index = 3100
	opto.position = footing(position + Vector2(287, 174)) - position - Vector2(0, 12)
	add_child(opto)
	boss.position = footing(position + opto.position + Vector2(-51, 15))
	boss.side = 1
	boss.move = "advance"
	boss._pose()
	boss.blade.rotation = -0.75
	mc.position = position + opto.position + Vector2(33, 10)
	ship.frame_action(position + opto.position, 400.0)
	bubble = OptoFighter.OptoShield.ball_shape(19)
	bubble.z_index = 3150
	bubble.position = mc.position - position + Vector2(-8, -4)
	add_child(bubble)
	bubble.scale = Vector2.ZERO
	bubble.create_tween().tween_property(bubble, "scale", Vector2.ONE, 0.21)
	GameAudio.play("swing")

func _throw() -> void:
	launch = create_tween()
	launch.set_parallel()
	launch.tween_property(mc, "position", position + landing, 1.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	launch.tween_property(bubble, "position", landing + Vector2(-8, -4), 1.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	launch.tween_property(bubble, "rotation", TAU * 2, 1.32)
	launch.tween_property(ship.shot, "position", position + Vector2(470, 181), 1.32)
	launch.tween_property(ship.shot, "zoom", Vector2.ONE * get_viewport_rect().size.x / 550, 1.32)
	launch.chain().tween_callback(_pursuit)

func _pursuit() -> void:
	bubble.hide()
	mc.hide()
	rope = Line2D.new()
	rope.width = 1.8
	rope.z_index = 3200
	rope.default_color = Color("ffe477")
	add_child(rope)
	var start := boss.position - position
	launch = create_tween()
	launch.tween_method(func(t: float) -> void:
		boss.position = position + start.lerp(Vector2(435, 149), t)
		boss.blade.rotation = t * 1.3 - 0.75
		if t > 0.55:
			var hand := opto.position + Vector2(6, 6)
			var ankle := boss.position - position - Vector2(0, 3)
			var tip := hand.lerp(ankle, minf(1, (t - 0.55) * 4))
			rope.points = PackedVector2Array([hand, hand.lerp(tip, 0.5) + Vector2(0, 60 * (1 - t)), tip])
			if t > 0.8:
				for i in 15:
					rope.add_point(ankle + Vector2(7 * sin(i), 1.8 * cos(i) - i * 0.23))
	, 0.0, 1.0, 1.08)
	launch.tween_callback(func() -> void:
		GameAudio.play("hit")
		ship.shot.position = position + (opto.position + Vector2(435, 149)) * 0.5 + Vector2.DOWN * 20
		ship.shot.zoom = Vector2.ONE * get_viewport_rect().size.x / 365
		ship._ui().play_scene([
			{"speaker":"Oliver", "text":"Do you understand what you've just done?", "focus":boss},
			{"speaker":"Opto", "text":"Yeah. Saved my friend.", "focus":opto},
		], ship._rescued))

func clear() -> void:
	if launch != null:
		launch.kill()
	_clear_attacks()
	for i in cuts:
		ship.tiled_loader.remove_runtime_group("split_%d" % i)
	wounds.queue_free()
	boss.stopped = true
	boss.hide()
	boss.queue_free()
	mc.rotation = 0
	mc.set_physics_process(true)
	mc.set_process_unhandled_input(true)
	ship._camera.offset = Vector2.ZERO
	hide()
	queue_free()
