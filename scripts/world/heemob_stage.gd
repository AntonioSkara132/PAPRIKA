class_name HeemobStage
extends Node2D

## The lights of HeeMob's stage: a giant record cut into 16 slices (eight round, each with an inner
## and an outer part) and the label in the middle. The picture under it and these numbers come from
## tools/create_heemob_art.py. On the beat of her song (BEAT) slices turn yellow for WARN beats,
## then red for one: red shocks everyone on them once, HeeMob too. Then a beat of rest; below half
## her health there is none. The label is not lit, unless somebody has stood on it for LABEL_BEATS.
##
## While HeeMob dances the record turns (`wind_up`, `spin`, `wind_down`) and carries everyone on it
## round, the lit slices too. Near the rim it is faster than a walk. The first time all of it turns
## one way and pulls people out to the rim. After that its two rings turn against each other, which
## takes people on different rings apart. HeemobBoss says when.

const CENTRE := Vector2(292, 184)
const RADII := Vector2(196, 126)
const INNER := 0.62
const LABEL := 0.27
const SLICES := 8
const LABEL_TILE := 16
const BEAT := 0.5
const WARN := 2
const LABEL_BEATS := 8
## Radians a second of a ring at full speed, and how fast it gets there.
const TURN_SPEED := 0.65
const TURN_GAIN := 0.9
const PULL := 26.0
const TURN_REST := 2                         # more beats of rest while it turns
const SHOCK := 18
const HER_SHOCK := 30
const YELLOW := Color(1.0, 0.82, 0.25)
const RED := Color(1.0, 0.2, 0.25)

var world: DijkhavenWorld
var boss: HeemobBoss
var on := false
var fast := false
## 1: the lamps burn; HeemobChapter takes it down to 0 when the engine dies.
var power := 1.0
var time := 0.0
var lit: Array[int] = []
var shocks := 0
var _step := -1
var _state := "rest"
var _shocked: Array = []
var _on_label := 0.0
var _turn := 0.0
## How far each ring has turned, and how fast it turns now: [outer, inner].
var turned: Array[float] = [0.0, 0.0]
var turning: Array[float] = [0.0, 0.0]
## Which way each ring is to turn: 1 clockwise, -1 the other way, 0 not.
var ways: Array[int] = [0, 0]
## The arrows before a turn.
var arrows: Array[int] = [0, 0]
var dances := 0
var _rested := 0
var _rng := RandomNumberGenerator.new()

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "HeemobStage"
	position = world.marker("stage_rect_origin")
	z_index = 40
	_rng.randomize()

func start(her: HeemobBoss) -> void:
	boss = her
	on = true
	fast = false
	power = 1.0
	time = 0.0
	_step = -1
	_state = "rest"
	lit.clear()
	_on_label = 0.0
	turned = [0.0, 0.0]
	turning = [0.0, 0.0]
	dances = 0
	wind_down()

func stop() -> void:
	on = false
	turning = [0.0, 0.0]
	wind_down()
	_state = "rest"
	lit.clear()
	queue_redraw()

## The slice under a point of the world: 0 to 7 the outer ones, 8 to 15 the inner ones, LABEL_TILE,
## or -1 off the record.
func tile_at(at: Vector2) -> int:
	var flat := (at - position - CENTRE) / RADII
	var far := flat.length()
	if far > 1.03:
		return -1
	if far < LABEL:
		return LABEL_TILE
	var ring := 1 if far < INNER else 0
	return int(fposmod(flat.angle() - turned[ring], TAU) / TAU * SLICES) % SLICES + ring * SLICES

# ---------- the dance ----------

## Shows which way the rings will turn.
func wind_up() -> void:
	var way := 1 if _rng.randf() < 0.5 else -1
	arrows = [way, way if dances == 0 else -way]
	dances += 1

func spin() -> void:
	ways = arrows
	arrows = [0, 0]

## The other way round.
func turn_back() -> void:
	ways = [-ways[0], -ways[1]]

func wind_down() -> void:
	ways = [0, 0]
	arrows = [0, 0]

func spinning() -> bool:
	return turning != [0.0, 0.0]

## Where the record takes somebody at `at` in `delta` seconds.
func carried(at: Vector2, delta: float) -> Vector2:
	var flat := (at - position - CENTRE) / RADII
	var far := flat.length()
	if far > 1.03 or far < 0.001:
		return Vector2.ZERO
	var ring := 1 if far < INNER else 0
	var to := flat.rotated(turning[ring] * delta)
	# Off the label in any case; all the way to the rim when the rings turn together.
	if far < (0.95 if signf(turning[0]) == signf(turning[1]) else 0.45):
		to += flat / far * PULL * absf(turning[ring]) / TURN_SPEED * delta / RADII.x
	return (to - flat) * RADII

func _carry(delta: float) -> void:
	for ring in 2:
		turning[ring] = move_toward(turning[ring], ways[ring] * TURN_SPEED, TURN_GAIN * delta)
		turned[ring] = fposmod(turned[ring] + turning[ring] * delta, TAU)
	if not spinning():
		return
	for body in _people():
		(body as CharacterBody2D).move_and_collide(carried(body.global_position, delta))

func seconds_until_shock(at: Vector2) -> float:
	if not on or not lit.has(tile_at(at)):
		return INF
	if _state == "shock":
		return 0.0
	return (_step + 1) * BEAT - time if _state == "last" else (_step + 2) * BEAT - time

func _process(delta: float) -> void:
	if not visible:
		return
	_turn += delta * 0.8 * power
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not on or not is_instance_valid(boss) or not boss.is_physics_processing():
		return
	time += delta
	_carry(delta)
	if int(time / BEAT) != _step:
		_step = int(time / BEAT)
		_beat()
	_on_label = _on_label + delta if _somebody_on(LABEL_TILE) else 0.0
	if _state == "shock":
		_shock()

func _beat() -> void:
	match _state:
		"rest":
			# While the record turns the lights leave more time: walking is hard enough.
			_rested += 1
			if spinning() and _rested <= TURN_REST:
				return
			_choose()
			_state = "warn"
		"warn":
			_state = "last"
			GameAudio.play("click")
		"last":
			_state = "shock"
			_shocked.clear()
			GameAudio.play("hull", 100, 1.5)
		"shock":
			lit.clear()
			_state = "rest"
			_rested = 0
			if fast and not spinning():
				_choose()
				_state = "warn"

func _somebody_on(tile: int) -> bool:
	for body in _people():
		if tile_at(body.global_position) == tile:
			return true
	return false

func _people() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for entry in world.teams.fighters:
		var node = entry["node"]
		if is_instance_valid(node) and node != boss and not (node is RaidSoldier and node.down):
			out.append(node)
	return out

## Which slices come next. Never all of them: there is always a neighbour to step to.
func _choose() -> void:
	lit.clear()
	var turn := _rng.randi() % SLICES
	match _rng.randi() % (5 if fast else 4):
		0:                                   # every other slice
			for k in range(turn % 2, SLICES, 2):
				lit.append_array([k, k + SLICES])
		1:                                   # the rim
			for k in SLICES:
				lit.append(k)
		2:                                   # round the label
			for k in SLICES:
				lit.append(k + SLICES)
		3:                                   # under somebody's feet and next to it
			var people := _people()
			if not people.is_empty():
				var under := tile_at(people[_rng.randi() % people.size()].global_position)
				turn = under % SLICES if under >= 0 and under < LABEL_TILE else turn
			for k in [turn, (turn + 1) % SLICES, (turn + 4) % SLICES]:
				lit.append_array([k, k + SLICES])
		4:                                   # chequered
			for k in SLICES:
				lit.append(k + (SLICES if (k + turn) % 2 else 0))
	if _on_label > LABEL_BEATS * BEAT:
		lit.append(LABEL_TILE)

func _shock() -> void:
	for body in _people():
		if _shocked.has(body) or not lit.has(tile_at(body.global_position)):
			continue
		_shocked.append(body)
		shocks += 1
		body.take_damage(SHOCK)
	if not _shocked.has(boss) and lit.has(tile_at(boss.global_position)):
		_shocked.append(boss)
		boss.shocked(HER_SHOCK)

# ---------- drawing ----------

func _edge(k: float, share: float) -> Vector2:
	return CENTRE + Vector2.from_angle(k * TAU / SLICES) * RADII * share

func _tile_shape(tile: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	if tile == LABEL_TILE:
		for i in 24:
			points.append(_edge(i / 3.0, LABEL))
		return points
	var on_from := turned[1 if tile >= SLICES else 0] / TAU * SLICES + tile % SLICES
	var near := LABEL if tile >= SLICES else INNER
	var far := INNER if tile >= SLICES else 1.0
	for i in 7:
		points.append(_edge(on_from + i / 6.0, far))
	for i in 7:
		points.append(_edge(on_from + 1.0 - i / 6.0, near))
	return points

## The record as it lies now, over the picture of it at rest (create_heemob_art.stage).
func _draw_turned() -> void:
	for tile in SLICES * 2:
		draw_colored_polygon(_tile_shape(tile), Color8(40, 35, 56) if (tile + tile / SLICES) % 2 else Color8(31, 27, 45))
	for share: float in [0.34, 0.41, 0.48, 0.55, 0.69, 0.76, 0.83, 0.90, 0.96]:
		_ring_line(share, Color8(58, 52, 78), 1.0)
	_ring_line(INNER, Color8(20, 16, 30), 1.0)
	# Scratches: they show how fast it goes.
	for ring in 2:
		for k in 6:
			var share := (0.72 + 0.045 * k) if ring == 0 else (0.33 + 0.045 * k)
			var from := turned[ring] / TAU * SLICES + k * 3.0
			var line := PackedVector2Array()
			for i in 6:
				line.append(_edge(from + i * 0.14, share))
			draw_polyline(line, Color(0.75, 0.7, 0.95, 0.55), 1.0)
	draw_colored_polygon(_tile_shape(LABEL_TILE), Color8(222, 52, 44))
	_ring_line(LABEL, Color("f5c34c"), 1.0)
	for k in 4:
		var mark := turned[1] / TAU * SLICES + k * 2.0
		draw_line(_edge(mark, 0.12), _edge(mark, LABEL * 0.8), Color(0.98, 0.6, 0.5), 2.0)
	draw_circle(CENTRE, 3.0, Color.WHITE)

func _ring_line(share: float, colour: Color, width: float) -> void:
	var line := PackedVector2Array()
	for i in 49:
		line.append(_edge(i / 6.0, share))
	draw_polyline(line, colour, width)

## Four arrows on each ring, moving the way it will turn.
func _draw_arrows() -> void:
	for ring in 2:
		if arrows[ring] == 0:
			continue
		var share := 0.8 if ring == 0 else 0.45
		var way := float(arrows[ring])
		for k in 4:
			var from := k * 2.0 + way * fmod(time * 1.6, 2.0)
			var line := PackedVector2Array()
			for i in 7:
				line.append(_edge(from + way * i * 0.13, share))
			draw_polyline(line, Color(HeemobBoss.CYAN, 0.85), 4.0)
			var tip := _edge(from + way * 1.15, share)
			draw_colored_polygon(PackedVector2Array([tip, _edge(from + way * 0.75, share + 0.07), _edge(from + way * 0.75, share - 0.07)]), HeemobBoss.CYAN)

func _draw() -> void:
	if turned != [0.0, 0.0]:
		_draw_turned()
	# The record's shine goes round while the engine runs.
	for k in 2:
		var a := _turn + k * PI
		var shine := PackedVector2Array([CENTRE])
		for i in 5:
			shine.append(CENTRE + Vector2.from_angle(a + i * 0.05) * RADII * 0.98)
		draw_colored_polygon(shine, Color(1, 1, 1, 0.07 * power))
	for tile in lit:
		var shape := _tile_shape(tile)
		var into := fmod(time, BEAT) / BEAT
		if _state == "shock":
			draw_colored_polygon(shape, Color(RED, 0.62 - 0.25 * into))
			for i in 3:
				var at := shape[(i * 5 + int(time * 20.0)) % shape.size()].lerp(CENTRE, 0.12 * i)
				var to := at + Vector2.from_angle(time * 37.0 + i * 2.0) * 16.0
				draw_polyline(PackedVector2Array([at, at.lerp(to, 0.5) + Vector2(3, -4), to]), Color.WHITE, 1.0)
		else:
			draw_colored_polygon(shape, Color(YELLOW, 0.24 + (0.3 if _state == "last" else 0.12) * (1.0 - into)))
		shape.append(shape[0])
		draw_polyline(shape, RED if _state == "shock" else YELLOW, 1.0)
	_draw_arrows()
	# The lamps along the edge, in time with the music.
	var step := int(time / BEAT) if on else int(_turn * 2.0)
	for i in 32:
		var glow := power if (i + step) % 4 == 0 else 0.35 * power
		if power < 1.0 and float(i) / 32.0 >= power:
			glow = 0.0
		var colour: Color = [Color("6fe0f0"), Color("ff6fb0"), Color("f5c34c")][i % 3]
		var at := _edge(i / 4.0, 1.045)
		draw_circle(at, 2.0, Color("2a2438"))
		if glow > 0.0:
			draw_circle(at, 4.0, Color(colour, 0.22 * glow))
			draw_circle(at, 1.6, Color(colour, glow))
	# Her ship's engines behind, and their smoke when they have died.
	for y: float in [91.0, 277.0]:
		if power > 0.05:
			draw_rect(Rect2(-6.0 - 10.0 * power, y - 8, 8.0 + 10.0 * power, 16), Color(0.7, 0.45, 1.0, 0.5 * power))
		if power < 0.5:
			for i in 6:
				var t := fmod(Time.get_ticks_msec() / 1000.0 * 0.4 + i / 6.0, 1.0)
				draw_circle(Vector2(12 - 20 * t, y - 40 * t), 4.0 + 8.0 * t, Color(0.35, 0.33, 0.4, 0.6 * (1.0 - t)))
