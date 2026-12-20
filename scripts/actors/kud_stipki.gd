class_name KudStipki
extends KudFighter

## Štipki, Level 14, in the council-room fight: Bow 34, Armor 3, 616 health.
## An Admin with no hacker powers except Glitching. He keeps his distance and
## fires arrows. His moves:
##
## - Arrow: a thin red line shows where it will fly for ARROW_WARN seconds, then
##   the arrow flies along it (a Projectile, so walls stop it).
## - Burst (with "burst_every" in his stats): every few shots he looses
##   BURST_ARROWS arrows one after another down the same red line, BURST_GAP
##   seconds apart; the line stays until the last one. Stepping off it in time
##   avoids the rest.
## - Piercing arrows (with "pierce" in his stats): his arrows go through armor.
## He has at most one of the two (one Glitching I/II power, like the rest of
## the KUD). His stats (kud_stipki, storm_stipki) make every shot a burst
## (burst_every 1): three arrows down one line; pierce is kept for trials (tests/arena_stipki.gd).
## - Bottled Bura: he uncorks a bottle (BURA_UNCORK seconds) and for BURA_SECONDS
##   (3 s) a wind blows from him across the room: it pushes the MC along at
##   BURA_PUSH and his arrows fly BURA_ARROW_SPEED_UP times as fast.
## - Goat step: when the MC comes close he leaps (HOP_SECONDS) onto the council
##   table or the strongbox, whichever is nearer, and stands there for PERCH_SECONDS,
##   out of reach of a sword: a blow struck from beside him does nothing (a bow,
##   a ring or anything thrown reaches). A Ground Wave or a Ground Wall under
##   him knocks him down (knocked_by_ground); he is stunned for STUN_SECONDS
##   where he lands. Where there is no table or strongbox (the crater bridge,
##   the arena) he leaps up to 110 px (LEAP_LENGTHS) away from the MC instead,
##   onto open floor, every LEAP_EVERY seconds; nothing protects him there.
## - Raised Ground (his Glitching III power): every RAISE_EVERY seconds, when
##   someone comes within RAISE_WHEN, the floor glitches at a spot up to
##   RAISE_LENGTHS away from them (RAISE_WARN seconds), a block of ground rises
##   there and he leaps onto it. It is a perch like the council table, for
##   PERCH_SECONDS; when he comes down or is knocked off, it sinks.

const ART := "res://assets/art/phoenix/"
const ARROW_WARN := 0.55
const ARROW_EVERY := 1.3
const ARROW_LENGTH := 260.0
const ARROW_SPEED := 190.0
const ARROW_HALF_WIDTH := 6.0
const ARROW_LINE_WIDTH := 4.0
const ARROW_LINE_COLOR := Color(1.0, 0.25, 0.25, 0.45)
const ARROW_HIT_DROP := 5.0
const BURST_ARROWS := 3
const BURST_GAP := 0.2
const KEEP_MIN := 70.0
const KEEP_MAX := 150.0
const BURA_UNCORK := 0.5
const BURA_SECONDS := 3.0
const BURA_EVERY := 8.0
const BURA_PUSH := 38.0
const BURA_REACH := 220.0
const BURA_ARROW_SPEED_UP := 1.6
const HOP_SECONDS := 0.7
const HOP_HEIGHT := 28.0
const PERCH_SECONDS := 5.0
const PERCH_EVERY := 12.0
const PERCH_WHEN := 60.0
const PERCH_LIFT := 14.0
## The goat leap onto the floor: its lengths, longest first, and the turns
## tried for each, in degrees from straight away from the MC.
const LEAP_LENGTHS := [110.0, 85.0, 60.0]
const LEAP_TURNS := [0.0, 35.0, -35.0, 70.0, -70.0, 110.0, -110.0, 145.0, -145.0, 180.0]
const LEAP_EVERY := 4.0
const STUN_SECONDS := 1.5
const RAISE_WARN := 0.5
const RAISE_EVERY := 9.0
const RAISE_WHEN := 110.0
const RAISE_LENGTHS := [150.0, 120.0, 90.0]
const RAISE_LIFT := 18.0

var perched := false
var perch_spot := Vector2.ZERO
var bura_left := 0.0
var wind := Vector2.ZERO
var _arrow_wait := 1.0
var _shots := 0
## The arrows of the burst under way still to come after the next one.
var burst_left := 0
var _bura_wait := 6.0
var _perch_wait := 4.0
var _perch_left := 0.0
var _raise_wait := 5.0
## The block of Raised Ground he stands on, or is about to leap onto.
var _block: RaisedGround
var _gust := 0.0
var _hop_from := Vector2.ZERO
var _hop_to := Vector2.ZERO
## True when the hop lands on a perch, false for a leap onto the floor.
var _hop_onto_perch := true

## `kind` picks the stats: "kud_stipki" in the council room, "storm_stipki"
## (less health, stops at a quarter) on the crater bridge against Opto.
static func create(at: Vector2, kind := "kud_stipki") -> KudStipki:
	var body := KudStipki.new()
	body.name = "KudStipki"
	body.setup(kind, ART + "stipki.png", at)
	return body

func _build_gear() -> void:
	_weapon_visual = Line2D.new()
	_weapon_visual.width = 2.0
	_weapon_visual.z_index = 2
	_weapon_visual.points = PackedVector2Array([Vector2(9, -19), Vector2(13, -16), Vector2(15, -12), Vector2(13, -8), Vector2(9, -6), Vector2(9, -19)])
	_weapon_visual.default_color = Color("ba8953")
	add_child(_weapon_visual)

func _tick(delta: float) -> void:
	var rate := delta * tempo()
	_arrow_wait = maxf(0.0, _arrow_wait - rate)
	_bura_wait = maxf(0.0, _bura_wait - rate)
	_perch_wait = maxf(0.0, _perch_wait - rate)
	_raise_wait = maxf(0.0, _raise_wait - rate)
	_wind(delta)

## The wind: pushes the party along `wind` and drifts gusts across the room.
func _wind(delta: float) -> void:
	if bura_left <= 0.0:
		return
	bura_left -= delta
	for node in _targets():
		# The wind reaches as far as his arrows, not to other floors.
		if node is CharacterBody2D and (node as Node2D).global_position.distance_to(global_position) <= BURA_REACH:
			(node as CharacterBody2D).move_and_collide(wind * BURA_PUSH * delta)
	_gust -= delta
	if _gust <= 0.0:
		_gust = 0.12
		_spawn_gust()

func _spawn_gust() -> void:
	var target := _nearest_target()
	if target == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + "bura_gust.png") as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.rotation = wind.angle()
	sprite.z_index = 940
	get_parent().add_child(sprite)
	var start := target.global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-40.0, 10.0)) - wind * 50.0
	sprite.global_position = start
	var tween := sprite.create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "global_position", start + wind * 110.0, 0.6)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(sprite.queue_free)

func _choose(target: Node2D, offset: Vector2) -> bool:
	var distance := offset.length()
	if perched:
		_perch_left -= get_physics_process_delta_time()
		velocity = Vector2.ZERO
		if _perch_left <= 0.0:
			_come_down(false)
			return true
		if _arrow_wait <= 0.0:
			start_arrow(target.global_position)
		return true
	if _block != null and is_instance_valid(_block) and _block.risen and not perched:
		start_hop_onto(_block.global_position, RAISE_LIFT)
		return true
	if _perch_wait <= 0.0 and distance <= PERCH_WHEN and _nearest_perch(target.global_position).is_finite():
		start_hop(target.global_position)
		return true
	if _raise_wait <= 0.0 and distance <= RAISE_WHEN:
		var spot := _leap_spot(target.global_position, RAISE_LENGTHS)
		if spot.is_finite():
			start_raise(spot)
			return true
	if _perch_wait <= 0.0 and distance <= PERCH_WHEN:
		var leap := _leap_spot(target.global_position, LEAP_LENGTHS)
		if leap.is_finite():
			start_leap(leap)
			return true
	if _bura_wait <= 0.0 and bura_left <= 0.0:
		start_bura(target.global_position)
		return true
	if _arrow_wait <= 0.0 and distance >= float(definition.get("arrow_min", 40.0)) and distance <= 220.0:
		start_arrow(target.global_position)
		return true
	return false

## He keeps between KEEP_MIN and KEEP_MAX from the MC.
func _fight_on(target: Node2D, offset: Vector2) -> void:
	var speed := float(definition.get("speed", 55.0)) * tempo()
	if offset.length() < KEEP_MIN:
		_move_toward(global_position - offset.normalized() * 40.0, speed)
	elif offset.length() > KEEP_MAX:
		_move_toward(target.global_position, speed)
	else:
		velocity = Vector2.ZERO

# ---------- Arrow ----------

func start_arrow(at: Vector2) -> void:
	var spot := aim_spot(at)
	_begin("arrow", ARROW_WARN, spot - global_position)
	# The storm's Štipki (on the crater bridge, where no one can keep away) looses his arrows faster.
	_arrow_wait = float(definition.get("arrow_every", ARROW_EVERY))
	aim_point = global_position + Vector2(0, -8)
	_shots += 1
	var every := int(definition.get("burst_every", 0))
	burst_left = BURST_ARROWS - 1 if every > 0 and _shots % every == 0 else 0
	_show_warning(_arrow_line(), Vector2.ZERO, false)

## The arrow's line: a thin translucent red line, the way Martin's arrow and
## Pumpoo's jet are shown, not an outlined band like Bojko's Wings.
func _arrow_line() -> Line2D:
	var line := Line2D.new()
	line.width = ARROW_LINE_WIDTH
	line.default_color = ARROW_LINE_COLOR
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.points = PackedVector2Array([aim_point, aim_point + aim * ARROW_LENGTH])
	return line

func _arrow_speed() -> float:
	return ARROW_SPEED * (BURA_ARROW_SPEED_UP if bura_left > 0.0 else 1.0)

func special_hits(point: Vector2) -> bool:
	match special:
		"arrow":
			return Geometry2D.get_closest_point_to_segment(point + Vector2(0, -4), aim_point, aim_point + aim * ARROW_LENGTH).distance_to(point + Vector2(0, -4)) <= ARROW_HALF_WIDTH + 4.0
		"bura", "hop", "raise":
			return false
	return super.special_hits(point)

func _hit_time(target: Node2D) -> float:
	if special == "arrow" and special_hits(target.global_position):
		return special_left + global_position.distance_to(target.global_position) / _arrow_speed()
	return super._hit_time(target)

func _release_kind(kind: String) -> bool:
	match kind:
		"arrow":
			_loose_arrow()
			if burst_left > 0:
				# The burst: the move goes on, the line stays, the next arrow follows.
				burst_left -= 1
				special_left = BURST_GAP
				return false
		"bura":
			bura_left = BURA_SECONDS
			_gust = 0.0
		"hop":
			if _hop_onto_perch:
				_land_on_perch()
			else:
				global_position = _hop_to
				collision_layer = _layer_before_jump
				_sprite.position.y = _rest_sprite_y()
		"raise":
			if _block != null and is_instance_valid(_block):
				_block.rise()
	return true

func _loose_arrow() -> void:
	var arrow := Projectile.new()
	get_parent().add_child(arrow)
	arrow.configure(aim_point, aim, _stat("damage", 14), _arrow_speed(), ARROW_LENGTH, false)
	arrow.phased = bool(definition.get("pierce", false))
	# The arrow flies at bow height, 8 px above the feet, but bodies collide with
	# a box at the feet (Player: 8x6, 3 px above them). Its hit circle flies 5 px
	# lower, through the middle of that box, or a level shot passes over it.
	for child in arrow.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).position = Vector2(0, ARROW_HIT_DROP)

# ---------- Bottled Bura ----------

func start_bura(at: Vector2) -> void:
	var away := at - global_position
	wind = away.normalized() if away.length() > 1.0 else Vector2.RIGHT
	_begin("bura", BURA_UNCORK, wind)
	_bura_wait = BURA_EVERY
	var bottle := Sprite2D.new()
	bottle.name = "BuraBottle"
	bottle.texture = load(ART + "bura_bottle.png") as Texture2D
	bottle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bottle.position = Vector2(9, -24)
	bottle.z_index = 3
	add_child(bottle)
	var tween := bottle.create_tween()
	tween.tween_interval(BURA_UNCORK + 0.2)
	tween.tween_callback(bottle.queue_free)

# ---------- Goat step ----------

## The council table or the strongbox, whichever is nearer to him and at least
## 40 px from `from`; Vector2.INF when there is none.
func _nearest_perch(from: Vector2) -> Vector2:
	var world := get_parent().get_parent()
	if world == null or not world.has_method("marker"):
		return Vector2.INF
	var best := Vector2.INF
	for id in ["council_table", "strongbox"]:
		var spot: Vector2 = world.marker(id)
		if spot.distance_to(from) < 40.0 or spot.distance_to(global_position) > 260.0:
			continue
		if not best.is_finite() or spot.distance_to(global_position) < best.distance_to(global_position):
			best = spot
	return best

## A walkable spot up to `lengths` away from him and away from `from` (the
## MC), at least KEEP_MIN from it; Vector2.INF when there is none.
func _leap_spot(from: Vector2, lengths: Array) -> Vector2:
	var world: Node = get_parent()
	while world != null and not ("tiled_loader" in world):
		world = world.get_parent()
	if world == null or world.get("tiled_loader") == null:
		return Vector2.INF
	var away := global_position - from
	away = away.normalized() if away.length() > 1.0 else Vector2.RIGHT
	for length in lengths:
		for turn in LEAP_TURNS:
			var spot: Vector2 = global_position + away.rotated(deg_to_rad(turn)) * length
			if spot.distance_to(from) < KEEP_MIN:
				continue
			# In the crater he never lands over the shaft or on its edge.
			var crater: Variant = world.get("storm").crater if world.get("storm") != null and world.get("storm").get("crater") != null else null
			if crater != null and not crater.safe_landing(global_position, spot):
				continue
			# In the arena he stays on the fighting ground.
			if world.get("deck") is Rect2 and (world.deck as Rect2).has_area() and not (world.deck as Rect2).grow(-12.0).has_point(spot):
				continue
			if world.tiled_loader.is_walkable_position(spot) and world.tiled_loader.is_walkable_position(global_position.lerp(spot, 0.5)):
				return spot
	return Vector2.INF

## The goat leap onto open floor, where there is no perch.
func start_leap(spot: Vector2) -> void:
	_hop_onto_perch = false
	_hop_to = spot
	_hop_from = global_position
	_begin("hop", HOP_SECONDS, _hop_to - global_position)
	_perch_wait = LEAP_EVERY
	_layer_before_jump = collision_layer
	collision_layer = 0

func start_hop(from: Vector2) -> void:
	start_hop_onto(_nearest_perch(from), PERCH_LIFT)

var _lift := PERCH_LIFT

## A leap onto the perch at `spot`, standing `lift` px above the floor.
func start_hop_onto(spot: Vector2, lift: float) -> void:
	_hop_onto_perch = true
	_lift = lift
	_hop_to = spot
	_hop_from = global_position
	_begin("hop", HOP_SECONDS, _hop_to - global_position)
	_perch_wait = PERCH_EVERY
	_layer_before_jump = collision_layer
	collision_layer = 0

func _step_special(delta: float) -> void:
	# The wind keeps blowing while he readies an arrow or hops.
	_wind(delta)
	if special == "hop":
		var t := clampf(1.0 - special_left / HOP_SECONDS, 0.0, 1.0)
		global_position = _hop_from.lerp(_hop_to, t)
		_sprite.position.y = _rest_sprite_y() - sin(t * PI) * HOP_HEIGHT - (_lift * t if _hop_onto_perch else 0.0)
	else:
		super._step_special(delta)

func _land_on_perch() -> void:
	global_position = _hop_to
	perched = true
	_perch_left = PERCH_SECONDS
	collision_layer = _layer_before_jump
	_sprite.position.y = _rest_sprite_y() - _lift

func _finish_special() -> void:
	super._finish_special()
	if perched:
		_sprite.position.y = _rest_sprite_y() - _lift
		_recover = 0.0

## Down from the perch: onto the floor in front of it. Knocked down he is
## stunned there.
func _come_down(stunned: bool) -> void:
	perched = false
	var world := get_parent().get_parent()
	var ground := _hop_to + Vector2(0, 22)
	if world != null and world.has_method("_walkable"):
		ground = world._walkable(ground)
	# In the crater he steps down where he stood, not off a bridge.
	var storm: Variant = world.get("storm") if world != null else null
	if storm != null and storm.get("crater") != null and not storm.crater.safe_landing(_hop_to, ground):
		ground = _hop_to
	global_position = ground
	_sprite.position.y = _rest_sprite_y()
	# Off the Raised Ground the block sinks, and the leap is soon ready again.
	_perch_wait = LEAP_EVERY if _sink_block() else PERCH_EVERY
	if stunned:
		_recover = STUN_SECONDS
		_sprite.modulate = Color(0.8, 0.8, 1.0)
		create_tween().tween_property(_sprite, "modulate", _base_modulate(), STUN_SECONDS)

## A Ground Wave, snake or wall that touches him brings him down.
func knocked_by_ground() -> void:
	super.knocked_by_ground()
	if perched:
		_come_down(true)

## A sword cannot reach a perched Štipki: a blow struck from beside him does
## nothing. Arrows, rings and anything thrown hit where they land, away from
## whoever loosed them, so they reach him; so does the MC with a bow.
func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if perched and blow_from_beside(source_position):
		return
	super.take_damage(amount, source_position)

# ---------- Raised Ground ----------

## The floor glitches at `spot`; when the warning ends a block rises there
## and he leaps onto it (_choose).
func start_raise(spot: Vector2) -> void:
	_begin("raise", RAISE_WARN, spot - global_position)
	_raise_wait = RAISE_EVERY
	aim_point = spot
	_sink_block()
	_block = RaisedGround.new()
	get_parent().add_child(_block)
	_block.global_position = spot
	# Just behind a fighter standing on it (fighters draw at 100 + y).
	_block.z_index = 99 + int(spot.y)

## Lets the block sink; true when there was one.
func _sink_block() -> bool:
	if _block == null or not is_instance_valid(_block):
		_block = null
		return false
	_block.sink()
	_block = null
	return true

func cancel_special() -> void:
	if special == "hop":
		global_position = _hop_to
		collision_layer = _layer_before_jump
	super.cancel_special()

func _on_cancelled() -> void:
	bura_left = 0.0
	burst_left = 0
	_sink_block()
	if perched:
		perched = false
		_sprite.position.y = _rest_sprite_y()


## A block of Raised Ground: the floor glitches where it will rise, then it
## rises RAISE_LIFT px for Štipki to stand on, and sinks when he leaves it.
class RaisedGround extends Node2D:
	const HALF_WIDTH := 14.0
	const DEPTH := 8.0
	const SIDE := Color("6b4a33")
	const TOP := Color("9a7350")
	var risen := false
	var _height := 0.0
	var _flicker := 0.0

	func _ready() -> void:
		name = "RaisedGround"
		# Unclaimed blocks sink on their own (he was knocked out before leaping).
		get_tree().create_timer(KudStipki.RAISE_WARN + KudStipki.HOP_SECONDS + KudStipki.PERCH_SECONDS + 2.0).timeout.connect(sink)

	func rise() -> void:
		risen = true
		var tween := create_tween()
		tween.tween_property(self, "_height", KudStipki.RAISE_LIFT, 0.2)

	func sink() -> void:
		if not is_inside_tree() or is_queued_for_deletion():
			return
		risen = false
		var tween := create_tween()
		tween.tween_property(self, "_height", 0.0, 0.3)
		tween.tween_property(self, "modulate:a", 0.0, 0.2)
		tween.tween_callback(queue_free)

	func _process(delta: float) -> void:
		_flicker -= delta
		if _flicker <= 0.0:
			_flicker = 0.06
		queue_redraw()

	func _draw() -> void:
		var h := _height
		# The glitched floor round its foot.
		for k in 14:
			var angle := randf() * TAU
			var at := Vector2(cos(angle), sin(angle) * 0.6) * (HALF_WIDTH + 4.0) * sqrt(randf())
			draw_rect(Rect2(at.round(), Vector2(randi_range(2, 4), 2)), Color(GroundGlitch.RED if k % 3 else GroundGlitch.WHITE, 0.85))
		if h <= 0.5:
			return
		draw_rect(Rect2(-HALF_WIDTH, -h, HALF_WIDTH * 2.0, h), SIDE)
		draw_rect(Rect2(-HALF_WIDTH, -h - DEPTH, HALF_WIDTH * 2.0, DEPTH), TOP)
		draw_rect(Rect2(-HALF_WIDTH, -h - DEPTH, HALF_WIDTH * 2.0, DEPTH + h), Color(0.15, 0.1, 0.06), false, 1.0)
		for k in 6:
			var at := Vector2(randf_range(-HALF_WIDTH, HALF_WIDTH - 3.0), randf_range(-h, -1.0)).round()
			draw_rect(Rect2(at, Vector2(3, 1)), Color(GroundGlitch.RED if k % 2 else GroundGlitch.WHITE, 0.7))
