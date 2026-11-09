class_name SkampKiwi
extends SmokvaBrawler

## The Bordeu Kiwis, the hackers who raid Skamp (SkampWorld). Each has a power,
## and each power shows a red warning on the ground before it hits, with an
## opening afterwards (Power.OPEN) when the Kiwi stands still, dimmed, and can
## be hit freely:
##
## - Snoot (kiwi_snoot), the singer with the spear: the peck flurry. A red cone
##   opens in front of him and fills with a dot on each beat while he sings
##   (PECK_BEATS beats of PECK_BEAT_SECONDS), then he pecks PECK_BEATS times
##   into it, peck_damage each. Stepping out of the cone dodges it.
## - Burrow (kiwi_burrow), the grumpy one with the club: digs under. He dives
##   (DIVE_SECONDS) and a dirt mound moves towards his target at MOUND_SPEED for
##   at most MOUND_SECONDS; nothing can hit him down there. Then red cracks open
##   round the mound (CRACK_SECONDS) and he bursts up, burst_damage to everyone
##   within BURST_RADIUS.
## - Scoot (kiwi_scoot), the hype man with two short swords: the hype ring. He
##   whistles while a lime-green ring grows round him (HYPE_WARN_SECONDS), then
##   the ring stays round him for HYPE_SECONDS, and Kiwis inside it move
##   HYPE_SPEED times faster and attack sooner (SkampWorld.movement_factor). A
##   hit on him knocks his sunglasses to the ground: the ring ends and he goes
##   to pick them up before anything else, which is the opening.
## - Flaps (kiwi_flaps), the leader with the cane:
##   - Glide: he opens his coat and flies for GLIDE_SECONDS at glide_speed. Only his shadow is
##     left on the ground; swords and other blows pass under him, arrows still
##     hit. In the air he drops an egg at his target now and then. He lands in a
##     puff of dust and rests for GLIDE_REST_SECONDS.
##   - Egg lob: EGG_COUNT red circles at and round his target, then gold eggs
##     fall on them (EggDrop): egg_damage to whoever is inside, and a puddle of
##     sticky yolk (Yolk) that slows everyone but the Kiwis.
##   - Glitch Evade: as Donat in his duel, a hit that would land is cancelled
##     part of the time while his glitch meter (GameData.GLITCH) has
##     evade_cost; he phases (GlitchFx.phase).
##   - Glitch Combo: with combo_cost in his meter, a line of COMBO_EGGS red
##     circles through his target, and the eggs fall in order COMBO_STEP_SECONDS
##     apart, combo_damage for the first rising to combo_damage_last for the last.
##
## Between powers they fight up close with the ordinary SmokvaBrawler blows
## (a jab, or a heavy blow with its red wind-up). They talk while they fight:
## Snoot sings, Burrow complains, Scoot cheers, Flaps tells them to get back
## to work.
##
## Nobody dies. At 0 health a Kiwi is beaten: it says so, leaves the fight and
## runs to flee_point, or flies off when it cannot walk there, and is then
## gone (boarded). Being beaten pays its reward.

signal beaten(kiwi: SkampKiwi)
signal boarded(kiwi: SkampKiwi)

const ART := "res://assets/art/skamp/kiwi_%s.png"

const PECK_BEATS := 8
const PECK_BEAT_SECONDS := 0.15
const PECK_STRIKE_SECONDS := 0.08
const PECK_REACH := 46.0
## Half the cone's angle, in degrees.
const PECK_HALF_ANGLE := 35.0
const PECK_OPEN_SECONDS := 1.0
const PECK_COOLDOWN := 6.0

const DIVE_SECONDS := 0.4
const MOUND_SPEED := 70.0
const MOUND_SECONDS := 3.0
const CRACK_SECONDS := 0.7
const BURST_RADIUS := 22.0
const BURST_OPEN_SECONDS := 1.2
const DIG_COOLDOWN := 7.0

const HYPE_WARN_SECONDS := 0.5
const HYPE_SECONDS := 6.0
const HYPE_RADIUS := 60.0
const HYPE_SPEED := 1.25
const HYPE_COOLDOWN := 9.0
## After he picks his sunglasses up they stay on for this long whatever hits him.
const SHADES_HOLD_SECONDS := 4.0
const SHADES_THROW := 22.0

const GLIDE_WARN_SECONDS := 0.5
const GLIDE_SECONDS := 5.0
const GLIDE_HEIGHT := 22.0
const GLIDE_REST_SECONDS := 2.5
const GLIDE_COOLDOWN := 13.0
## Seconds between the eggs he drops while gliding.
const GLIDE_EGG_SECONDS := 1.6
const EGG_COUNT := 3
const EGG_WARN_SECONDS := 0.9
const EGG_RADIUS := 12.0
const EGG_SPREAD := 24.0
const EGG_OPEN_SECONDS := 0.6
const EGG_COOLDOWN := 5.0
const COMBO_EGGS := 5
const COMBO_SPACING := 18.0
const COMBO_WARN_SECONDS := 0.8
const COMBO_STEP_SECONDS := 0.2
const COMBO_OPEN_SECONDS := 1.0
const COMBO_COOLDOWN := 8.0
const FLAPS_EVADE_CHANCE := 0.3
const FLAPS_EVADE_PAUSE := 2.5
## No power starts sooner than this after the last one ended.
const POWER_GAP := 1.2

const BANTER := {
	"kiwi_snoot": ["La la laaa!", "This one's for Skamp!", "Hit it, boys!", "Ooh, sugar, sugar!"],
	"kiwi_burrow": ["Too loud.", "I was asleep.", "Who raids at dusk?", "My feet hurt."],
	"kiwi_scoot": ["Let's GO, Kiwis!", "Yeah! Yeah!", "Snoot's on fire!", "Kiwis! Kiwis!"],
	"kiwi_flaps": ["Back to work, sugar.", "Less singing, more taking.", "Grab it all, boys.", "Chop chop, sugar."],
}
const BEATEN_LINES := {
	"kiwi_snoot": "My voice! Run!",
	"kiwi_burrow": "Fine. Back to bed.",
	"kiwi_scoot": "Kiwis, out! Out!",
	"kiwi_flaps": "Sugar, we're leaving!",
}

## Where a beaten Kiwi runs to (the ship's ramp); INF flies off at once.
var flee_point := Vector2.INF
var fleeing := false
var gone := false
var _flee_path := PackedVector2Array()
var _flee_index := 0
var _banter_wait := 4.0
## Burrow: "dive", "under" or "cracks" while digging.
var _dig_stage := ""
var _mound: Node2D
## Snoot: beats sung, pecks made, and the cone's direction.
var _beats := 0
var _pecks := 0
var _beat_wait := 0.0
var _cone_direction := Vector2.RIGHT
## Scoot: the ring, his sunglasses, and the ones lying on the ground.
var hype_left := 0.0
var _ring: Node2D
var has_shades := true
var _shades_hold := 0.0
var _dropped_shades: Node2D
## Flaps.
var airborne := false
var _glide_left := 0.0
var _glide_egg_wait := 0.0
var _shadow: Polygon2D
var _glide_cooldown := 6.0
var _egg_cooldown := 2.0
var _combo_cooldown := 5.0
## "glide", "eggs" or "combo": which of Flaps' powers is under way.
var _flaps_power := ""

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	_power_cooldown = 2.0 + _rng.randf()
	_banter_wait = _rng.randf_range(2.0, 6.0)
	add_to_group("skamp_kiwi")

## A Kiwi made by kind ("flaps", "snoot", "burrow" or "scoot").
static func create(kind: String, at: Vector2) -> SkampKiwi:
	var kiwi := SkampKiwi.new()
	kiwi.name = "Kiwi" + kind.capitalize()
	kiwi.configure("kiwi_" + kind, ART % kind, at, "story_skamp_kiwi_" + kind)
	return kiwi

func kind() -> String:
	return enemy_id.trim_prefix("kiwi_")

func _look(pose: String) -> void:
	var texture := load(ART % pose) as Texture2D
	if texture != null and _sprite != null:
		_sprite.texture = texture

func _rest_look() -> void:
	match enemy_id:
		"kiwi_scoot": _look("scoot" if has_shades else "scoot_bare")
		_: _look(kind())

func _physics_process(delta: float) -> void:
	if gone:
		return
	if fleeing:
		_step_flee(delta)
		return
	if health <= 0:
		return
	_tick_kiwi(delta)
	super._physics_process(delta)

## What counts down whatever the Kiwi is doing: talk, the hype ring and its
## speed-up, the sunglasses, Flaps' meter and powers.
func _tick_kiwi(delta: float) -> void:
	_banter_wait -= delta
	if _banter_wait <= 0.0:
		_banter_wait = _rng.randf_range(7.0, 11.0)
		if power_state == Power.NONE:
			shout(String(BANTER[enemy_id][_rng.randi() % BANTER[enemy_id].size()]))
	if hyped():
		# Inside Scoot's ring the next blow comes sooner as well.
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta * (HYPE_SPEED - 1.0))
	if enemy_id == "kiwi_scoot":
		_shades_hold = maxf(0.0, _shades_hold - delta)
		if hype_left > 0.0:
			hype_left -= delta
			if hype_left <= 0.0:
				_end_hype()
	if enemy_id == "kiwi_flaps":
		_tick_glitch(delta)
		_glide_cooldown = maxf(0.0, _glide_cooldown - delta)
		_egg_cooldown = maxf(0.0, _egg_cooldown - delta)
		_combo_cooldown = maxf(0.0, _combo_cooldown - delta)

## True when this Kiwi stands inside an active hype ring.
func hyped() -> bool:
	return SkampKiwi.in_hype(get_tree(), global_position)

static func in_hype(tree: SceneTree, at: Vector2) -> bool:
	for scoot in tree.get_nodes_in_group("kiwi_hype"):
		if scoot is Node2D and (scoot as Node2D).global_position.distance_to(at) <= HYPE_RADIUS:
			return true
	return false

## True when `at` is in a puddle of yolk.
static func in_yolk(tree: SceneTree, at: Vector2) -> bool:
	for yolk in tree.get_nodes_in_group("skamp_yolk"):
		if yolk is Yolk and (yolk as Yolk).covers(at):
			return true
	return false

## True while Opto's ring cannot touch this Kiwi: up in the air or under the ground.
func out_of_reach() -> bool:
	return airborne or _dig_stage == "under" or fleeing or gone

func _try_power(target: Node2D) -> bool:
	if _power_cooldown > 0.0:
		return false
	var distance := global_position.distance_to(target.global_position)
	match enemy_id:
		"kiwi_snoot":
			if distance < PECK_REACH + 10.0:
				_start_peck(target)
				return true
		"kiwi_burrow":
			if distance > 30.0 and distance < 170.0:
				_start_dig()
				return true
		"kiwi_scoot":
			if has_shades and distance < 120.0:
				_start_hype()
				return true
		"kiwi_flaps":
			if _combo_cooldown <= 0.0 and glitch_meter >= float(GameData.GLITCH["combo_cost"]) and distance < 140.0:
				_start_combo(target)
				return true
			if _glide_cooldown <= 0.0 and distance < 140.0:
				_start_glide()
				return true
			if _egg_cooldown <= 0.0 and distance > 40.0 and distance < 170.0:
				_start_eggs(target)
				return true
	return false

## Scoot without his sunglasses goes to get them before anything else.
func _move_between_attacks(target: Node2D, delta: float) -> bool:
	if enemy_id == "kiwi_scoot" and not has_shades and is_instance_valid(_dropped_shades):
		var spot := _dropped_shades.global_position
		if global_position.distance_to(spot) < 5.0:
			_pick_up_shades()
		else:
			_move_toward(spot, float(definition.get("speed", 50.0)) * 0.8)
		_tick(delta, global_position.distance_to(target.global_position))
		return true
	return super._move_between_attacks(target, delta)

func _step_power(delta: float) -> void:
	match enemy_id:
		"kiwi_snoot": _step_peck(delta)
		"kiwi_burrow": _step_dig(delta)
		"kiwi_scoot":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				_release_hype()
			elif power_state == Power.OPEN and _power_time <= 0.0:
				_end_power()
		"kiwi_flaps": _step_flaps(delta)
		_: super._step_power(delta)

func _end_power() -> void:
	super._end_power()
	_rest_look()
	_power_cooldown = maxf(_power_cooldown, POWER_GAP)
	_flaps_power = ""

## The opening after a power: he stands still, dimmed, for `seconds`.
func _open(seconds: float) -> void:
	_clear_warning()
	power_state = Power.OPEN
	_power_time = seconds
	velocity = Vector2.ZERO
	_sprite.modulate = Color(0.72, 0.72, 0.86)

# ---------- warnings ----------

## A red circle on the ground at `at`.
static func red_circle(parent: Node, at: Vector2, radius: float) -> Node2D:
	var holder := Node2D.new()
	holder.position = at
	holder.z_index = 899
	var fill := Polygon2D.new()
	var outline := Line2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2(cos(TAU * i / 20.0) * radius, sin(TAU * i / 20.0) * radius * 0.6))
	fill.polygon = points
	fill.color = Color(1.0, 0.2, 0.2, 0.28)
	holder.add_child(fill)
	points.append(points[0])
	outline.points = points
	outline.width = 1.0
	outline.default_color = Color(1.0, 0.3, 0.3, 0.8)
	holder.add_child(outline)
	parent.add_child(holder)
	return holder

## Everyone in the party within `radius` of `at` (flattened as the circles are) takes `damage`.
func _hit_round(at: Vector2, radius: float, damage: int) -> int:
	var hits := 0
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and (candidate as Node2D).visible and candidate.has_method("take_damage"):
			var offset := (candidate as Node2D).global_position - at
			if Vector2(offset.x, offset.y / 0.6).length() <= radius + 3.0:
				candidate.take_damage(damage, global_position)
				hits += 1
	return hits

## Adds the powers to Enemy.seconds_until_hit, so Donat's evade can read them.
func seconds_until_hit(target: Node2D) -> float:
	var close := super.seconds_until_hit(target)
	match enemy_id:
		"kiwi_snoot":
			if power_state == Power.WARN and _in_cone(target.global_position):
				return minf(close, _power_time)
		"kiwi_burrow":
			if _dig_stage == "cracks" and global_position.distance_to(target.global_position) <= BURST_RADIUS + 3.0:
				return minf(close, _power_time)
	return close

# ---------- Snoot's peck flurry ----------

func _start_peck(target: Node2D) -> void:
	power_state = Power.WARN
	_power_cooldown = PECK_COOLDOWN
	_beats = 0
	_pecks = 0
	_beat_wait = PECK_BEAT_SECONDS
	_power_time = PECK_BEATS * PECK_BEAT_SECONDS
	_cone_direction = (target.global_position - global_position).normalized()
	_look("snoot_sing")
	shout("La, la, la, LAAA!")
	var cone := Node2D.new()
	cone.position = global_position
	cone.z_index = 899
	var fill := Polygon2D.new()
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 9:
		var angle := deg_to_rad(-PECK_HALF_ANGLE + PECK_HALF_ANGLE * 2.0 * i / 8.0)
		points.append(_cone_direction.rotated(angle) * PECK_REACH)
	fill.polygon = points
	fill.color = Color(1.0, 0.2, 0.2, 0.22)
	cone.add_child(fill)
	var outline := Line2D.new()
	points.append(Vector2.ZERO)
	outline.points = points
	outline.width = 1.0
	outline.default_color = Color(1.0, 0.3, 0.3, 0.8)
	cone.add_child(outline)
	get_parent().add_child(cone)
	_warning = cone

func _in_cone(point: Vector2) -> bool:
	var offset := point - global_position
	if offset.length() > PECK_REACH + 4.0:
		return false
	if offset.length() < 6.0:
		return true
	return absf(rad_to_deg(_cone_direction.angle_to(offset))) <= PECK_HALF_ANGLE + 6.0

func _step_peck(delta: float) -> void:
	velocity = Vector2.ZERO
	match power_state:
		Power.WARN:
			# A dot lights up in the cone on every beat.
			_beat_wait -= delta
			if _beat_wait <= 0.0 and _beats < PECK_BEATS:
				_beat_wait = PECK_BEAT_SECONDS
				_beats += 1
				if is_instance_valid(_warning):
					var dot := Polygon2D.new()
					dot.polygon = PackedVector2Array([Vector2(0, -1.5), Vector2(1.5, 0), Vector2(0, 1.5), Vector2(-1.5, 0)])
					dot.color = Color(1.0, 0.9, 0.5)
					var angle := deg_to_rad(_rng.randf_range(-PECK_HALF_ANGLE, PECK_HALF_ANGLE) * 0.8)
					dot.position = _cone_direction.rotated(angle) * _rng.randf_range(12.0, PECK_REACH - 4.0)
					_warning.add_child(dot)
			if _power_time <= 0.0:
				power_state = Power.ACTIVE
				_power_time = PECK_STRIKE_SECONDS
				_look("snoot")
		Power.ACTIVE:
			if _power_time <= 0.0:
				_peck()
				_pecks += 1
				_power_time = PECK_STRIKE_SECONDS
				if _pecks >= PECK_BEATS:
					_open(PECK_OPEN_SECONDS)
		Power.OPEN:
			if _power_time <= 0.0:
				_end_power()

func _peck() -> void:
	var tween := create_tween()
	var rest := _sprite_rest()
	tween.tween_property(_sprite, "position", rest + _cone_direction * 3.0, 0.03)
	tween.tween_property(_sprite, "position", rest, 0.04)
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and (candidate as Node2D).visible and candidate.has_method("take_damage") and _in_cone((candidate as Node2D).global_position):
			candidate.take_damage(int(definition.get("peck_damage", 9)), global_position)

# ---------- Burrow's dig ----------

func _start_dig() -> void:
	power_state = Power.ACTIVE
	_power_cooldown = DIG_COOLDOWN
	_dig_stage = "dive"
	_power_time = DIVE_SECONDS
	shout("Too loud. Going under.")
	_dirt_puff(global_position)
	create_tween().tween_property(_sprite, "scale", Vector2(1.2, 0.2), DIVE_SECONDS)

func _step_dig(delta: float) -> void:
	match _dig_stage:
		"dive":
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_go_under()
		"under":
			var target := _nearest_target()
			if target != null:
				var offset := target.global_position - global_position
				if offset.length() <= 6.0:
					_start_cracks()
					return
				var next := global_position + offset.normalized() * minf(MOUND_SPEED * delta, offset.length())
				var world := get_parent().get_parent() as GameWorld
				if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(next):
					global_position = next
			if _power_time <= 0.0 or target == null:
				_start_cracks()
		"cracks":
			if _power_time <= 0.0:
				_burst()
		_:
			if power_state == Power.OPEN:
				velocity = Vector2.ZERO
				if _power_time <= 0.0:
					_end_power()

func _go_under() -> void:
	_dig_stage = "under"
	_power_time = MOUND_SECONDS
	_sprite.visible = false
	_label.visible = false
	collision_layer = 0
	remove_from_group("damageable")
	_mound = Node2D.new()
	var dirt := Polygon2D.new()
	dirt.polygon = PackedVector2Array([Vector2(-8, 0), Vector2(-5, -4), Vector2(0, -6), Vector2(5, -4), Vector2(8, 0)])
	dirt.color = Color(0.45, 0.32, 0.22)
	_mound.add_child(dirt)
	add_child(_mound)
	var wobble := _mound.create_tween().set_loops()
	wobble.tween_property(_mound, "scale", Vector2(1.15, 0.9), 0.15)
	wobble.tween_property(_mound, "scale", Vector2.ONE, 0.15)

func _start_cracks() -> void:
	_dig_stage = "cracks"
	_power_time = CRACK_SECONDS
	_clear_warning()
	var cracks := SkampKiwi.red_circle(get_parent(), global_position, BURST_RADIUS)
	for i in 6:
		var crack := Line2D.new()
		var direction := Vector2.from_angle(TAU * i / 6.0 + 0.3)
		crack.points = PackedVector2Array([direction * 4.0, direction * BURST_RADIUS * 0.6 + direction.orthogonal() * 3.0, direction * BURST_RADIUS])
		crack.scale = Vector2(1.0, 0.6)
		crack.width = 1.0
		crack.default_color = Color(0.85, 0.1, 0.1)
		cracks.add_child(crack)
	_warning = cracks

func _burst() -> void:
	_dig_stage = ""
	_clear_warning()
	if is_instance_valid(_mound):
		_mound.queue_free()
	_mound = null
	_surface()
	_dirt_puff(global_position)
	_hit_round(global_position, BURST_RADIUS, int(definition.get("burst_damage", 40)))
	shake_hit()
	_open(BURST_OPEN_SECONDS)

## Back above ground, hittable again.
func _surface() -> void:
	_sprite.visible = true
	_label.visible = true
	_sprite.scale = Vector2.ONE
	collision_layer = 8
	if not fleeing and not is_in_group("damageable"):
		add_to_group("damageable")

func _dirt_puff(at: Vector2) -> void:
	for i in 6:
		var clod := Polygon2D.new()
		clod.polygon = PackedVector2Array([Vector2(-2, -1), Vector2(0, -2), Vector2(2, -1), Vector2(1, 1), Vector2(-1, 1)])
		clod.color = Color(0.5, 0.36, 0.24, 0.9)
		clod.position = at + Vector2(0, -2)
		clod.z_index = 950
		get_parent().add_child(clod)
		var tween := clod.create_tween()
		tween.tween_property(clod, "position", clod.position + Vector2.from_angle(TAU * i / 6.0) * 12.0 + Vector2(0, -4), 0.35)
		tween.parallel().tween_property(clod, "modulate:a", 0.0, 0.35)
		tween.tween_callback(clod.queue_free)

# ---------- Scoot's hype ring ----------

func _start_hype() -> void:
	power_state = Power.WARN
	_power_time = HYPE_WARN_SECONDS
	_power_cooldown = HYPE_COOLDOWN
	_look("scoot_whistle")
	shout("Wheee-oo! Hype it up!")
	_clear_ring()
	_ring = _make_ring()
	_ring.scale = Vector2(0.2, 0.2)
	_ring.create_tween().tween_property(_ring, "scale", Vector2.ONE, HYPE_WARN_SECONDS)

func _make_ring() -> Node2D:
	var ring := Node2D.new()
	ring.name = "HypeRing"
	ring.z_index = -1
	var line := Line2D.new()
	var points := PackedVector2Array()
	for i in 33:
		points.append(Vector2(cos(TAU * i / 32.0) * HYPE_RADIUS, sin(TAU * i / 32.0) * HYPE_RADIUS * 0.6))
	line.points = points
	line.width = 2.0
	line.default_color = Color(0.6, 0.92, 0.27, 0.8)
	ring.add_child(line)
	var fill := Polygon2D.new()
	points.remove_at(points.size() - 1)
	fill.polygon = points
	fill.color = Color(0.6, 0.92, 0.27, 0.12)
	ring.add_child(fill)
	add_child(ring)
	return ring

func _release_hype() -> void:
	hype_left = HYPE_SECONDS
	add_to_group("kiwi_hype")
	if is_instance_valid(_ring):
		_ring.scale = Vector2.ONE
	power_state = Power.OPEN
	_power_time = 0.2

func _end_hype() -> void:
	hype_left = 0.0
	if is_in_group("kiwi_hype"):
		remove_from_group("kiwi_hype")
	_clear_ring()

func _clear_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null

## A hit knocks Scoot's sunglasses off: the ring stops until he has them back.
func _knock_shades(from: Vector2) -> void:
	has_shades = false
	_end_hype()
	if power_state == Power.WARN:
		_clear_warning()
		power_state = Power.NONE
	_look("scoot_bare")
	shout("My shades!")
	var away := (global_position - from).normalized() if from != Vector2.ZERO and from.distance_to(global_position) > 0.5 else Vector2.RIGHT
	var spot := global_position + away * SHADES_THROW
	var world := get_parent().get_parent() as GameWorld
	if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(spot):
		var near := world.tiled_loader.nearest_walkable_position(spot)
		spot = near if near.is_finite() else global_position
	_dropped_shades = Node2D.new()
	_dropped_shades.name = "ScootShades"
	var glasses := Polygon2D.new()
	glasses.polygon = PackedVector2Array([Vector2(-4, -1), Vector2(4, -1), Vector2(4, 1), Vector2(1, 1), Vector2(0, 0), Vector2(-1, 1), Vector2(-4, 1)])
	glasses.color = Color(0.1, 0.1, 0.14)
	_dropped_shades.add_child(glasses)
	_dropped_shades.position = global_position
	_dropped_shades.z_index = 101 + int(spot.y)
	get_parent().add_child(_dropped_shades)
	_dropped_shades.create_tween().tween_property(_dropped_shades, "position", spot, 0.25)

func _pick_up_shades() -> void:
	has_shades = true
	_shades_hold = SHADES_HOLD_SECONDS
	if is_instance_valid(_dropped_shades):
		_dropped_shades.queue_free()
	_dropped_shades = null
	_look("scoot")
	shout("Fresh again.")
	_power_cooldown = maxf(_power_cooldown, 2.0)

# ---------- Flaps ----------

func _step_flaps(delta: float) -> void:
	match _flaps_power:
		"glide": _step_glide(delta)
		_:
			velocity = Vector2.ZERO
			if _power_time > 0.0:
				return
			match power_state:
				Power.WARN:
					# The eggs fall by themselves (EggDrop); he waits for the last one.
					var wait := COMBO_STEP_SECONDS * (COMBO_EGGS - 1) + EggDrop.FALL_SECONDS if _flaps_power == "combo" else EggDrop.FALL_SECONDS
					power_state = Power.ACTIVE
					_power_time = wait
				Power.ACTIVE:
					_open(COMBO_OPEN_SECONDS if _flaps_power == "combo" else EGG_OPEN_SECONDS)
				_:
					_end_power()

func _start_eggs(target: Node2D) -> void:
	_flaps_power = "eggs"
	power_state = Power.WARN
	_power_time = EGG_WARN_SECONDS
	_egg_cooldown = EGG_COOLDOWN
	_power_cooldown = POWER_GAP
	_look("flaps_point")
	shout("Breakfast, sugar!")
	var spots := [target.global_position]
	for i in EGG_COUNT - 1:
		spots.append(target.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(EGG_SPREAD * 0.5, EGG_SPREAD))
	for spot: Vector2 in spots:
		_drop_egg(spot, EGG_WARN_SECONDS)

func _start_combo(target: Node2D) -> void:
	_flaps_power = "combo"
	glitch_meter -= float(GameData.GLITCH["combo_cost"])
	power_state = Power.WARN
	_power_time = COMBO_WARN_SECONDS
	_combo_cooldown = COMBO_COOLDOWN
	_power_cooldown = POWER_GAP
	_look("flaps_point")
	shout("Glitch combo, sugar!")
	GlitchFx.phase(self, _sprite, COMBO_WARN_SECONDS)
	var direction := (target.global_position - global_position).normalized()
	var middle := (COMBO_EGGS - 1) / 2.0
	for i in COMBO_EGGS:
		var drop := _drop_egg(target.global_position + direction * COMBO_SPACING * (i - middle), COMBO_WARN_SECONDS + COMBO_STEP_SECONDS * i)
		drop.damage = combo_egg_damage(i)

## The damage of combo egg `index`: from combo_damage for the first egg up
## to combo_damage_last for the last one.
func combo_egg_damage(index: int) -> int:
	var first := float(definition.get("combo_damage", 14))
	var last := float(definition.get("combo_damage_last", 22))
	return roundi(lerpf(first, last, float(index) / maxf(1.0, COMBO_EGGS - 1.0)))

## A red circle at `at` and, after `warn_seconds`, a gold egg falling on it.
func _drop_egg(at: Vector2, warn_seconds: float) -> EggDrop:
	var drop := EggDrop.new()
	drop.setup(self, at, warn_seconds, int(definition.get("egg_damage", 22)))
	get_parent().add_child(drop)
	return drop

func _start_glide() -> void:
	_flaps_power = "glide"
	power_state = Power.WARN
	_power_time = GLIDE_WARN_SECONDS
	_glide_cooldown = GLIDE_COOLDOWN
	_look("flaps_glide")
	shout("Watch this, sugar.")

func _step_glide(delta: float) -> void:
	match power_state:
		Power.WARN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_take_off()
		Power.ACTIVE:
			var target := _nearest_target()
			if target != null:
				_circle(target, 60.0, float(definition.get("glide_speed", 75.0)) / maxf(1.0, float(definition.get("speed", 58.0))), delta)
				_glide_egg_wait -= delta
				if _glide_egg_wait <= 0.0:
					_glide_egg_wait = GLIDE_EGG_SECONDS
					_drop_egg(target.global_position, 0.7)
			_glide_left -= delta
			if _glide_left <= 0.0:
				_land()
		Power.OPEN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_end_power()

func _take_off() -> void:
	airborne = true
	power_state = Power.ACTIVE
	_glide_left = GLIDE_SECONDS
	_glide_egg_wait = 0.8
	_power_time = GLIDE_SECONDS
	if _shadow == null:
		_shadow = Polygon2D.new()
		var points := PackedVector2Array()
		for i in 12:
			points.append(Vector2(cos(TAU * i / 12.0) * 9.0, sin(TAU * i / 12.0) * 3.5))
		_shadow.polygon = points
		_shadow.color = Color(0.11, 0.09, 0.19, 0.45)
		_shadow.z_index = -1
		add_child(_shadow)
	_shadow.visible = true
	create_tween().tween_property(_sprite, "position:y", _sprite_rest().y - GLIDE_HEIGHT, 0.3)

func _land() -> void:
	airborne = false
	if is_instance_valid(_shadow):
		_shadow.visible = false
	_sprite.position = _sprite_rest()
	_look("flaps")
	_dirt_puff(global_position)
	_smoke(global_position + Vector2(0, 10))
	_open(GLIDE_REST_SECONDS)

## True when `source` is where an arrow or bolt is: the hit came from a shot.
func _shot_from(source: Vector2) -> bool:
	for node in get_parent().get_children():
		if node is Projectile and (node as Node2D).global_position.distance_to(source) < 2.0:
			return true
	return false

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if fleeing or gone or health <= 0 or _dig_stage == "under":
		return
	if airborne and not _shot_from(source_position):
		# Blows pass under him; only arrows reach him up there.
		if _rng.randf() < 0.3:
			shout("Too high, sugar.")
		return
	if enemy_id == "kiwi_flaps" and _flaps_evades(amount):
		return
	super.take_damage(amount, source_position)
	if enemy_id == "kiwi_scoot" and has_shades and _shades_hold <= 0.0 and health > 0 and amount > 0:
		_knock_shades(source_position)

func _flaps_evades(amount: int) -> bool:
	if amount <= 0:
		return false
	if evading():
		return true
	var cost := float(GameData.GLITCH["evade_cost"])
	if _evade_pause > 0.0 or glitch_meter < cost or _rng.randf() >= FLAPS_EVADE_CHANCE:
		return false
	glitch_meter -= cost
	_evade_left = float(GameData.GLITCH["evade_seconds"])
	_evade_pause = FLAPS_EVADE_PAUSE
	collision_layer = 0
	GlitchFx.phase(self, _sprite, _evade_left)
	shout("Missed me, sugar.")
	return true

## Opto's ring: pushes this Kiwi `distance` away from `from` and breaks off a
## power that is still being warned of.
func knock_back(from: Vector2, distance: float) -> void:
	if out_of_reach():
		return
	var away := global_position - from
	away = away.normalized() if away.length() > 0.5 else Vector2.RIGHT
	move_and_collide(away * distance)
	if power_state == Power.WARN and _dig_stage == "":
		_clear_warning()
		if enemy_id == "kiwi_scoot":
			_clear_ring()
		_open(0.6)

# ---------- beaten ----------

func _die() -> void:
	_clear_warning()
	if _dig_stage != "":
		_dig_stage = ""
		if is_instance_valid(_mound):
			_mound.queue_free()
		_surface()
	if airborne:
		_land()
	_end_hype()
	if is_instance_valid(_dropped_shades):
		_dropped_shades.queue_free()
	if evading():
		_end_evade()
	health = 0
	power_state = Power.NONE
	_sprite.modulate = Color.WHITE
	_sprite.scale = Vector2.ONE
	remove_from_group("damageable")
	remove_from_group("skamp_kiwi")
	collision_layer = 0
	collision_mask = 0
	fleeing = true
	_label.text = "%s  Lv.%d" % [_display_name(), int(definition.get("level", 1))]
	shout(String(BEATEN_LINES.get(enemy_id, "Run!")))
	var reward := int(definition.get("reward", 0))
	if reward > 0:
		GameState.add_gold(reward)
		GameState.notify("Beat %s. Found %d gold." % [String(definition.get("name", enemy_id)), reward])
	_flee_path = PackedVector2Array()
	var world := get_parent().get_parent() as GameWorld
	if flee_point.is_finite() and world != null and world.tiled_loader != null:
		_flee_path = world.tiled_loader.get_walk_path(global_position, flee_point)
	_flee_index = 1 if _flee_path.size() > 1 else 0
	if _flee_path.is_empty():
		_fly_off()
	beaten.emit(self)

func _step_flee(delta: float) -> void:
	if _flee_path.is_empty():
		return
	var budget := float(definition.get("speed", 50.0)) * 1.4 * delta
	while budget > 0.0 and _flee_index < _flee_path.size():
		var next := _flee_path[_flee_index]
		var distance := global_position.distance_to(next)
		if distance <= budget:
			global_position = next
			budget -= distance
			_flee_index += 1
		else:
			global_position += (next - global_position) / distance * budget
			budget = 0.0
	z_index = 100 + int(global_position.y)
	if _flee_index >= _flee_path.size():
		_flee_path = PackedVector2Array()
		_board()

## Up and away, for a Kiwi beaten where no path leads to the ship (the rooftops).
func _fly_off() -> void:
	if enemy_id == "kiwi_flaps":
		_look("flaps_glide")
	var tween := create_tween()
	tween.tween_property(_sprite, "position:y", _sprite_rest().y - 90.0, 1.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 1.2).set_delay(0.4)
	tween.tween_callback(_board)

func _board() -> void:
	if gone:
		return
	gone = true
	visible = false
	boarded.emit(self)

func reset_after_player_defeat() -> void:
	_clear_warning()
	_end_hype()
	if _dig_stage != "":
		_dig_stage = ""
		if is_instance_valid(_mound):
			_mound.queue_free()
		_surface()
	if airborne:
		airborne = false
		if is_instance_valid(_shadow):
			_shadow.visible = false
	_flaps_power = ""
	if is_instance_valid(_dropped_shades):
		_dropped_shades.queue_free()
	has_shades = true
	_rest_look()
	super.reset_after_player_defeat()
	_sprite.position = _sprite_rest()

## The warnings, the hype ring and the mound live in the parent, so they go when the Kiwi goes.
func _exit_tree() -> void:
	if is_instance_valid(_dropped_shades):
		_dropped_shades.queue_free()
	_clear_warning()
	_clear_ring()
	if is_instance_valid(_mound):
		_mound.queue_free()

# ---------- eggs and yolk ----------

## One of Flaps' gold eggs: a red circle on the ground for `warn` seconds, the
## egg falling for FALL_SECONDS at its end, then the hit and a puddle of yolk.
class EggDrop extends Node2D:
	const FALL_SECONDS := 0.2
	var thrower: SkampKiwi
	var damage := 22
	var left := 1.0
	var _circle: Node2D
	var _egg: Polygon2D

	func setup(kiwi: SkampKiwi, at: Vector2, warn: float, egg_damage: int) -> void:
		thrower = kiwi
		position = at
		left = warn + FALL_SECONDS
		damage = egg_damage
		name = "EggDrop"
		add_to_group("skamp_egg")

	func _ready() -> void:
		_circle = SkampKiwi.red_circle(self, Vector2.ZERO, SkampKiwi.EGG_RADIUS)
		_circle.position = Vector2.ZERO

	func _physics_process(delta: float) -> void:
		left -= delta
		if left <= FALL_SECONDS and _egg == null:
			_egg = Polygon2D.new()
			_egg.polygon = PackedVector2Array([Vector2(0, -4), Vector2(3, -2), Vector2(3, 2), Vector2(0, 3), Vector2(-3, 2), Vector2(-3, -2)])
			_egg.color = Color(0.94, 0.77, 0.24)
			_egg.position = Vector2(0, -70)
			_egg.z_index = 60
			add_child(_egg)
			_egg.create_tween().tween_property(_egg, "position", Vector2.ZERO, maxf(0.05, left))
		if left <= 0.0:
			_land()

	func _land() -> void:
		set_physics_process(false)
		for candidate in get_tree().get_nodes_in_group("party_target"):
			if candidate is Node2D and (candidate as Node2D).visible and candidate.has_method("take_damage"):
				var offset := (candidate as Node2D).global_position - global_position
				if Vector2(offset.x, offset.y / 0.6).length() <= SkampKiwi.EGG_RADIUS + 3.0:
					candidate.take_damage(damage, global_position)
		var yolk := Yolk.new()
		yolk.position = position
		get_parent().add_child(yolk)
		queue_free()

## Sticky yolk where an egg burst: slows everyone but the Kiwis
## (SkampWorld.movement_factor) for SECONDS.
class Yolk extends Node2D:
	const RADIUS := 14.0
	const SECONDS := 4.0
	var left := SECONDS

	func _ready() -> void:
		add_to_group("skamp_yolk")
		# On the ground, under everyone standing in it.
		z_index = 2
		var fill := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 14:
			var wobble := 1.0 + 0.12 * sin(i * 2.3)
			points.append(Vector2(cos(TAU * i / 14.0) * RADIUS * wobble, sin(TAU * i / 14.0) * RADIUS * 0.6 * wobble))
		fill.polygon = points
		fill.color = Color(1.0, 0.8, 0.2, 0.75)
		add_child(fill)
		var middle := Polygon2D.new()
		var inner := PackedVector2Array()
		for i in 10:
			inner.append(Vector2(cos(TAU * i / 10.0) * 4.0, sin(TAU * i / 10.0) * 3.0))
		middle.polygon = inner
		middle.color = Color(1.0, 0.55, 0.1)
		add_child(middle)

	func covers(at: Vector2) -> bool:
		var offset := at - global_position
		return Vector2(offset.x, offset.y / 0.6).length() <= RADIUS

	func _physics_process(delta: float) -> void:
		left -= delta
		modulate.a = clampf(left / 1.0, 0.0, 1.0)
		if left <= 0.0:
			queue_free()
