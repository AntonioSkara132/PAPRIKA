class_name Dvornik
extends SmokvaBrawler

## Dvornik, one of the Republic's three Istrators, in his duel with the MC in the
## yard of Krešo's bar on Smokva (SmokvaWorld.start_dvornik_duel). Level 15
## (GameData "dvornik"). He is a vain, mean aristocrat in mirror-polished gold
## parade armor (tools/create_dvornik_art.py, the approved variant A) who
## cannot stand dirt. He has super strength, super speed and a crossbow.
## Every power shows a warning before it hits and leaves him open after it:
##
## - Throw (super strength): he lifts a beer barrel or one of Krešo's tables
##   over his head while a red ring (RedRing) shows where it will land, then
##   throws it. The ring follows the MC, ahead of him if he runs, and locks
##   THROW_LOCK seconds before the throw; turning or stopping then gets out of
##   it. It hits whoever is in the ring for throw_damage. A barrel
##   bursts and leaves a beer puddle (Puddle).
## - Gold dash (super speed): a gold line shows the way, then he dashes along
##   it, leaving gold afterimages and hitting whoever is on it for
##   dash_damage. He dashes DASH_CHAIN_MIN to DASH_CHAIN_MAX times in a row,
##   each after a shorter warning, and then stops, out of breath, for
##   DASH_TIRED_SECONDS.
## - Exploding bolt: a red ring where it will land; the bolt sticks there and
##   bursts EXPLODE_FUSE seconds later, hitting whoever is in the ring.
## - Banishing volley: five faint lavender lines fan out, then five Banishing
##   bolts fly along them. The MC is a Brine and cannot be banished, so each
##   is an ordinary Projectile doing bolt_damage. The gaps between the lines
##   are where to stand.
## - Turning bolt: a dotted line that bends once shows its way; the bolt
##   (TurningBolt) follows it, round any table in the way, and hits for
##   curve_damage.
## - Up close, a backhand with a gauntlet: a short red wind-up, then
##   damage, and a moment open after it. The next time he is pressed close he
##   hops back HOP_LENGTH in a short gold dash that does no harm, toward the
##   freest way out of a corner, so the fight goes back to his ranged powers.
##
## Guard: outside his openings (the moment after a power, wiping, cracking)
## his plate turns most of a blow, and he takes GUARDED_SHARE of it, with a
## gold flash. The openings are where the duel is won. A Phase Strike (the
## MC's Glitching II, GameData.phased_blow) goes through the plate in full.
## guarded_hits counts the blows the plate has turned. If phase_through_after
## is above 0, the next guarded blow after that many goes through in full and
## phased_through is emitted, once (the duel uses it for the MC's first Phase
## Strike, see SmokvaWorld.start_dvornik_duel).
##
## Dirt: when he stands in a puddle (beer from a burst barrel, or the mud in
## the yard that the world puts down as mud Puddles) he stops whatever he is
## doing and wipes his armor with a white cloth for WIPE_SECONDS. That is the
## opening. He does it at most once every WIPE_COOLDOWN.
##
## Armor: at each quarter of his health gold plates crack off (the cracked
## sprites), he stops for CRACK_PAUSE to look at the damage, and from then on
## he is SPEED_PER_CRACK faster and his gaps between powers are
## GAP_PER_CRACK shorter. Each crack also adds a trick (`tricks`), and he keeps
## the earlier ones:
## - First: he links two powers (LINK_CHANCE). After a throw, an exploding bolt
##   or a turning bolt he goes straight on to a dash or a volley at wherever
##   the MC has moved, and only then is he open.
## - Second: he aims where the MC is running (_aim_point), so running straight
##   on leads into the ring or the line; stopping or turning gets out of it.
## - Third: LAST_DASH_MIN to LAST_DASH_MAX dashes in a row, and a second volley
##   whose bolts fly through the gaps of the first.
##
## Pace: `pace` divides his warnings and the waits between powers, and speeds
## up his dash and everything he throws or shoots. No warning gets shorter than
## MIN_WARN and his openings keep their length.
##
## Nobody dies: at 0 health he sits down and `beaten` is emitted.
## `hold(root, on)` stops or starts him and his effects for a scene;
## `clear_effects(root)` takes the rings, bolts, thrown things and puddles away.

signal beaten(dvornik: Dvornik)
## A blow went through his plate in full because phase_through_next was set.
signal phased_through

const ART := "res://assets/art/dvornik/"
const KIND := "dvornik"
## The distance he keeps between powers.
const KEEP_DISTANCE := 100.0
## The pause between one power and the next, at full armor.
const POWER_GAP := 1.1
const SPEED_PER_CRACK := 0.14
const GAP_PER_CRACK := 0.15

const PUNCH_WARN := 0.4
const PUNCH_OPEN := 0.5

const THROW_WARN := 0.9
const THROW_FLIGHT := 0.45
const THROW_RADIUS := 18.0
const THROW_LOCK := 0.1
const THROW_OPEN := 0.6
const THROW_MIN := 36.0
const THROW_MAX := 190.0

const DASH_FIRST_WARN := 0.45
const DASH_NEXT_WARN := 0.3
const GOLD_DASH_SPEED := 330.0
const GOLD_DASH_LENGTH := 150.0
const DASH_HIT_RADIUS := 12.0
const DASH_CHAIN_MIN := 2
const DASH_CHAIN_MAX := 3
const DASH_TIRED_SECONDS := 1.4
const DASH_COOLDOWN_SECONDS := 6.0
const DASH_FROM := 40.0
# Pressed close, he backhands and then hops back out of reach in a short gold
# dash that does no harm, so the fight goes back to his ranged powers.
const HOP_WARN := 0.25
const HOP_LENGTH := 110.0
const HOP_GAP := 0.35

const EXPLODE_WARN := 0.6
const EXPLODE_SPEED := 220.0
const EXPLODE_FUSE := 0.5
const EXPLODE_RADIUS := 24.0
const EXPLODE_OPEN := 0.5

const VOLLEY_WARN := 0.7
const VOLLEY_COUNT := 5
const VOLLEY_SPREAD_DEGREES := 13.0
const VOLLEY_SPEED := 190.0
const VOLLEY_RANGE := 210.0
const VOLLEY_OPEN := 0.9

const CURVE_WARN := 0.8
const CURVE_SPEED := 170.0
const CURVE_RADIUS := 7.0
const CURVE_BEND := 46.0
const CURVE_OPEN := 0.5

const SHOOT_MIN := 36.0
const SHOOT_MAX := 200.0

# Outside his openings the gold plate turns most of a blow: he takes this share.
const GUARDED_SHARE := 0.2
const WIPE_SECONDS := 2.4
const WIPE_COOLDOWN := 5.0
const CRACK_PAUSE := 0.7

const PACE := 1.4
const MIN_WARN := 0.28
const LINK_CHANCE := 0.7
## How far ahead of a running target he aims at most.
const LEAD_MAX := 60.0
const LAST_DASH_MIN := 4
const LAST_DASH_MAX := 5
const SECOND_VOLLEY_WARN := 0.6

const LAVENDER := Color(0.77, 0.66, 1.0)
const GOLD := Color(1.0, 0.86, 0.35)
const BEER := Color(0.84, 0.59, 0.16)
const MUD := Color(0.39, 0.28, 0.17)

## What he says between powers: everyone's clothes, Krešo's tavern, Davor's
## age, and his husband Ivo on Blockovia, which is just a fact about him.
const BANTER := [
	"Is that a tunic or a cry for help?",
	"Krešo calls this a tavern. I've seen cleaner stables.",
	"Your old man Davor. Does he still remember which end of a sword is which?",
	"Ivo would hate this yard. Ivo has taste.",
	"Those boots have never met polish.",
	"I've seen better tailoring on a sack of figs.",
	"When this is over I'm writing to Ivo. On clean paper.",
	"The Brine eyes, the cheap cloth. You're a set.",
	"Davor taught you? That explains the footwork. He learned it before the Confederation.",
	"Krešo's beer. I can smell it from here, and I'm upwind.",
]
const DIRTY_LINES := {
	"beer": ["Beer! On the gold!", "Krešo's beer. On me. Unbelievable.", "That will stain. That will STAIN."],
	"mud": ["Mud! Mud on an Istrator!", "Do you know how long this takes to polish?", "Disgusting. Hold still. No. Not you."],
}
const CRACK_LINES := ["My plate! Fine. No more taking turns.", "That was hand-polished! Run, then. I'll be there first.", "Fine. Lighter is faster."]
const BEATEN_LINE := "Not. The. Face."

## Blows his plate has turned, and after how many the next goes through (0:
## never; see the Guard paragraph above).
var guarded_hits := 0
## See Pace and Armor above.
var pace := PACE
var tricks := true
## The ring of a throw follows the target until it locks (see Throw above).
var aimed_throws := true
## True while a second power follows the one he is doing.
var _linked := false
var _second_volley := false
var _volley_aim := Vector2.RIGHT
var phase_through_after := 0
## Out of the fight, sitting on the ground.
var sitting := false
## How many quarters of his armor have cracked off: 0 to 3.
var stage := 0
## What he is doing: "", "punch", "throw", "dash", "explode", "volley",
## "curve", "wipe", "crack" or "open".
var _power := ""
var _gap := 1.4
var _last_power := ""
var _banter_wait := 3.0
var _wipe_cooldown := 0.0
var _crack_pending := false
var _dirt: Node2D
var _cloth: Node2D
## Where a ring was put for the throw or the exploding bolt.
var _ring_at := Vector2.INF
var _ring: RedRing
var _throw_target: Node2D
var _prop: Sprite2D
var _prop_kind := "barrel"
var _thrown: Thrown
var _boom: ExplodingBolt
var _turning: TurningBolt
var _volley_lines: Array[Vector2] = []
var _dash_target: Node2D
var _dashes_left := 0
var _dash_cooldown := 2.5
var _dash_hit_this := false
var _punch_target: Node2D
## Counts for the tests and the bot fights.
var wipes := 0
var dashes := 0
var throws := 0
var volleys := 0
var explosions := 0
var turns := 0

static func create(at: Vector2, stable_id: String = "story_smokva_dvornik") -> Dvornik:
	var dvornik := Dvornik.new()
	dvornik.name = "Dvornik"
	dvornik.configure(KIND, ART + "dvornik.png", at, stable_id)
	return dvornik

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	add_to_group("dvornik")

func power() -> String:
	return _power

## Stopped by his own power, by the dirt or by a crack: the time to hit him.
func is_open() -> bool:
	return not sitting and (_power in ["wipe", "crack", "open"] or (power_state == Power.OPEN and _power != ""))

func out_of_reach() -> bool:
	return sitting

## His speed share and his gap share after `stage` cracks.
func speed_share() -> float:
	return 1.0 + SPEED_PER_CRACK * stage

func gap_share() -> float:
	return maxf(0.3, 1.0 - GAP_PER_CRACK * stage)

## A warning of `seconds` at his pace.
func warn_time(seconds: float) -> float:
	return minf(seconds, maxf(MIN_WARN, seconds / pace))

func dash_speed() -> float:
	return GOLD_DASH_SPEED * pace

## Where to aim at `target` for a blow that lands in `seconds`: at its feet,
## or ahead of it if it is running and he leads (`lead`: throws always, the
## rest from the second crack on). `over`: it flies over what is in the way.
func _aim_point(target: Node2D, seconds: float, lead: bool = tricks and stage >= 2, over: bool = false) -> Vector2:
	var at := target.global_position
	if not lead or not target is CharacterBody2D:
		return at
	# The real velocity: zero for a target pushing against a wall.
	var ahead := at + ((target as CharacterBody2D).get_real_velocity() * seconds).limit_length(LEAD_MAX)
	# Not past a wall the target would run into.
	var ray := PhysicsRayQueryParameters2D.create(at, ahead, DASH_BLOCKERS, [get_rid(), (target as CharacterBody2D).get_rid()])
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		ahead = wall["position"]
	# A barrel flies over the furniture; a bolt or a dash needs a free way.
	return ahead if over or _clear_line(ahead) else at

## Goes straight on to a second power if this one was linked. False if he
## stops here and is open.
func _follow_up() -> bool:
	if not _linked:
		return false
	_linked = false
	var target := _nearest_target()
	if _crack_pending or target == null or not _clear_line(target.global_position):
		return false
	if global_position.distance_to(target.global_position) >= DASH_FROM and _last_power != "dash" and _rng.randf() < 0.65:
		_dashes_left = 1 if stage < 3 else 2
		_dash_target = target
		_start_dash(target, DASH_FIRST_WARN)
	else:
		_start_volley(target)
	return true

func _speed() -> float:
	return float(definition.get("speed", 56.0)) * speed_share()

func _physics_process(delta: float) -> void:
	if sitting or health <= 0:
		return
	_gap = maxf(0.0, _gap - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_wipe_cooldown = maxf(0.0, _wipe_cooldown - delta)
	_banter(delta)
	if _power not in ["wipe", "crack"] and _wipe_cooldown <= 0.0:
		var puddle := _puddle_under()
		if puddle != null:
			_get_dirty(puddle.kind)
			z_index = 100 + int(global_position.y)
			return
	if _crack_pending and _power in ["", "open"]:
		_crack_pending = false
		_start_crack()
	if _power != "":
		_power_time -= delta
		_step(delta)
		z_index = 100 + int(global_position.y)
		return
	var target := _nearest_target()
	if target == null:
		velocity = Vector2.ZERO
		return
	var distance := global_position.distance_to(target.global_position)
	if _gap <= 0.0 and _choose_power(target, distance):
		z_index = 100 + int(global_position.y)
		return
	if distance <= _attack_reach() + CAUGHT_MARGIN and _gap <= POWER_GAP * 0.5:
		_close_move(target)
	else:
		_circle(target, KEEP_DISTANCE, 0.85 * speed_share(), delta)
		_tick(delta, distance)
	z_index = 100 + int(global_position.y)

func _banter(delta: float) -> void:
	_banter_wait -= delta
	if _banter_wait <= 0.0:
		_banter_wait = _rng.randf_range(7.0, 11.0)
		if _power == "":
			shout(String(BANTER[_rng.randi() % BANTER.size()]))

# ---------- choosing a power ----------

func _choose_power(target: Node2D, distance: float) -> bool:
	if distance <= _attack_reach() + 4.0:
		_close_move(target)
		return true
	var options: Array[String] = []
	if distance >= DASH_FROM and _dash_cooldown <= 0.0 and _clear_line(target.global_position):
		options.append("dash")
	if distance >= THROW_MIN and distance <= THROW_MAX:
		options.append("throw")
	if distance >= SHOOT_MIN and distance <= SHOOT_MAX:
		options.append("curve")
		if _clear_line(target.global_position):
			options.append_array(["explode", "volley"])
	if options.size() > 1:
		options.erase(_last_power)
	if options.is_empty():
		return false
	var choice: String = options[_rng.randi() % options.size()]
	_last_power = choice
	_linked = tricks and stage >= 1 and choice in ["throw", "explode", "curve"] and _rng.randf() < LINK_CHANCE
	match choice:
		"dash":
			_dashes_left = _rng.randi_range(LAST_DASH_MIN, LAST_DASH_MAX) if tricks and stage >= 3 else _rng.randi_range(DASH_CHAIN_MIN, DASH_CHAIN_MAX)
			_dash_target = target
			_start_dash(target, DASH_FIRST_WARN)
		"throw": _start_throw(target)
		"explode": _start_explode(target)
		"volley": _start_volley(target)
		"curve": _start_curve(target)
	return true

## Pressed close: a backhand, then a hop back out of reach.
func _close_move(target: Node2D) -> void:
	if _last_power == "punch":
		_last_power = "hop"
		_start_hop(target)
	else:
		_last_power = "punch"
		_start_punch(target)

func _begin(what: String, seconds: float) -> void:
	_power = what
	power_state = Power.WARN
	_power_time = seconds
	velocity = Vector2.ZERO
	state = State.CHASE

## The opening after a power: he stands still, dimmed, for `seconds`.
func _open(seconds: float) -> void:
	_clear_effect_warnings()
	_power = "open"
	power_state = Power.OPEN
	_power_time = seconds
	velocity = Vector2.ZERO
	_sprite.modulate = Color(0.72, 0.72, 0.86)

func _finish() -> void:
	_clear_effect_warnings()
	_power = ""
	power_state = Power.NONE
	state = State.CHASE
	_gap = POWER_GAP * gap_share() / pace
	_sprite.modulate = _base_modulate()
	_sprite.scale = Vector2.ONE
	_sprite.position = _sprite_rest()

func _step(delta: float) -> void:
	match _power:
		"punch":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				_land_punch()
				_open(PUNCH_OPEN)
		"throw":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and aimed_throws and _throw_target != null:
				_follow_with_ring()
			if power_state == Power.WARN and _power_time <= 0.0:
				_release_throw()
		"dash":
			if power_state == Power.WARN:
				velocity = Vector2.ZERO
				if _power_time <= 0.0:
					_clear_warning()
					power_state = Power.ACTIVE
					_dash_left = GOLD_DASH_LENGTH
					_dash_hit_this = false
					dashes += 1
			else:
				_step_gold_dash(delta)
		"hop":
			if power_state == Power.WARN:
				velocity = Vector2.ZERO
				if _power_time <= 0.0:
					power_state = Power.ACTIVE
			else:
				_step_hop(delta)
		"explode":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				_release_explode()
		"volley":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				_release_volley()
		"curve":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				_release_curve()
		"wipe", "crack", "open":
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				if _power == "wipe":
					_end_wipe()
				_finish()

# ---------- the backhand ----------

func _start_punch(target: Node2D) -> void:
	_begin("punch", warn_time(PUNCH_WARN))
	_punch_target = target
	_sprite.modulate = Color(1.0, 0.25, 0.25)

func _land_punch() -> void:
	var target := _punch_target
	_punch_target = null
	if _usable(target) and global_position.distance_to(target.global_position) <= _attack_reach() + 6.0:
		target.take_damage(int(definition.get("damage", 24)), global_position)

# ---------- the throw ----------

func _start_throw(target: Node2D) -> void:
	_begin("throw", warn_time(THROW_WARN))
	throws += 1
	_prop_kind = "barrel" if _rng.randf() < 0.6 else "table"
	_ring_at = _aim_point(target, THROW_LOCK + THROW_FLIGHT / pace, aimed_throws, true)
	_throw_target = target
	_ring = RedRing.make(get_parent(), _ring_at, THROW_RADIUS)
	_prop = Sprite2D.new()
	_prop.texture = load(ART + _prop_kind + ".png") as Texture2D
	_prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_prop.position = Vector2(0, -44)
	add_child(_prop)
	shout("Catch!" if _prop_kind == "barrel" else "Krešo won't miss one table.")

func _follow_with_ring() -> void:
	if not _usable(_throw_target) or not is_instance_valid(_ring):
		_throw_target = null
		return
	_ring_at = _aim_point(_throw_target, THROW_LOCK + THROW_FLIGHT / pace, true, true)
	_ring.position = _ring_at
	if _power_time <= THROW_LOCK:
		_ring.lock()
		_throw_target = null

func _release_throw() -> void:
	if is_instance_valid(_prop):
		_prop.queue_free()
	_prop = null
	_thrown = Thrown.new()
	_thrown.kind = _prop_kind
	_thrown.from = global_position + Vector2(0, -40)
	_thrown.to = _ring_at
	_thrown.damage = int(definition.get("throw_damage", 24))
	_thrown.flight = THROW_FLIGHT / pace
	_thrown.ring = _ring
	_ring = null
	get_parent().add_child(_thrown)
	if not _follow_up():
		_open(THROW_OPEN)

# ---------- the gold dash ----------

func _start_dash(target: Node2D, warn: float) -> void:
	_begin("dash", warn_time(warn))
	_dash_direction = (_aim_point(target, _power_time + global_position.distance_to(target.global_position) / dash_speed()) - global_position).normalized()
	if _dash_direction == Vector2.ZERO:
		_dash_direction = Vector2.RIGHT
	_clear_warning()
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(GOLD, 0.55)
	line.points = PackedVector2Array([Vector2(0, -3), _dash_direction * GOLD_DASH_LENGTH + Vector2(0, -3)])
	line.z_index = -1
	_warning = line
	add_child(line)
	_sprite.modulate = Color(1.25, 1.1, 0.7)

func _step_gold_dash(delta: float) -> void:
	var step := minf(dash_speed() * delta, _dash_left)
	var start := global_position
	var collision := move_and_collide(_dash_direction * step)
	_dash_left -= global_position.distance_to(start)
	_afterimage_wait -= delta
	if _afterimage_wait <= 0.0:
		_afterimage_wait = AFTERIMAGE_SECONDS
		_gold_afterimage()
	if not _dash_hit_this:
		for body in _party():
			if body.global_position.distance_to(global_position) <= DASH_HIT_RADIUS or (collision != null and collision.get_collider() == body):
				_dash_hit_this = true
				body.take_damage(int(definition.get("dash_damage", 22)), global_position)
				break
	if collision != null or _dash_left <= 0.5:
		_dashes_left -= 1
		var target := _dash_target if _usable(_dash_target) else _nearest_target()
		if _dashes_left > 0 and target != null:
			_start_dash(target, DASH_NEXT_WARN)
		else:
			_dash_cooldown = DASH_COOLDOWN_SECONDS * gap_share()
			shout("(Panting.) Enough.")
			_open(DASH_TIRED_SECONDS)

func _start_hop(target: Node2D) -> void:
	_begin("hop", warn_time(HOP_WARN))
	var away := (global_position - target.global_position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	# Straight away from the MC if the way is free; in a corner, the direction
	# with the longest free run, even if that means going round past the MC.
	var best := away
	var best_score := -INF
	for step in 12:
		var degrees := 30.0 * ((step + 1) / 2) * (1 if step % 2 == 0 else -1)
		var direction := away.rotated(deg_to_rad(degrees))
		var score := _free_run(direction, HOP_LENGTH) - absf(degrees) * 0.2
		if score > best_score:
			best = direction
			best_score = score
	_dash_direction = best
	_dash_left = HOP_LENGTH
	_sprite.modulate = Color(1.25, 1.1, 0.7)

func _free_run(direction: Vector2, length: float) -> float:
	var collision := move_and_collide(direction * length, true)
	return length if collision == null else collision.get_travel().length()

func _step_hop(delta: float) -> void:
	var step := minf(dash_speed() * delta, _dash_left)
	var start := global_position
	var collision := move_and_collide(_dash_direction * step)
	_dash_left -= global_position.distance_to(start)
	_afterimage_wait -= delta
	if _afterimage_wait <= 0.0:
		_afterimage_wait = AFTERIMAGE_SECONDS
		_gold_afterimage()
	if collision != null or _dash_left <= 0.5:
		_finish()
		_gap = HOP_GAP / pace

func _gold_afterimage() -> void:
	if _sprite == null or _sprite.texture == null or get_parent() == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.centered = false
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_position = _sprite.global_position
	ghost.modulate = Color(1.0, 0.85, 0.3, 0.6)
	ghost.z_index = z_index - 1
	get_parent().add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.3)
	tween.tween_callback(ghost.queue_free)

# ---------- the crossbow ----------

func _start_explode(target: Node2D) -> void:
	_begin("explode", warn_time(EXPLODE_WARN))
	explosions += 1
	_ring_at = _aim_point(target, _power_time + global_position.distance_to(target.global_position) / (EXPLODE_SPEED * pace) + EXPLODE_FUSE / pace)
	_ring = RedRing.make(get_parent(), _ring_at, EXPLODE_RADIUS)

func _release_explode() -> void:
	_boom = ExplodingBolt.new()
	_boom.from = global_position + Vector2(0, -12)
	_boom.to = _ring_at
	_boom.damage = int(definition.get("explode_damage", 26))
	_boom.speed = EXPLODE_SPEED * pace
	_boom._fuse = EXPLODE_FUSE / pace
	_boom.ring = _ring
	_ring = null
	get_parent().add_child(_boom)
	if not _follow_up():
		_open(EXPLODE_OPEN)

func _start_volley(target: Node2D) -> void:
	_begin("volley", warn_time(VOLLEY_WARN))
	volleys += 1
	_second_volley = tricks and stage >= 3
	# The bolts leave the crossbow at chest height and fly at the MC's chest, which the
	# Projectile hit shape covers.
	var distance := global_position.distance_to(target.global_position)
	_volley_aim = (_aim_point(target, _power_time + distance / (VOLLEY_SPEED * pace)) - global_position).normalized()
	_show_volley(VOLLEY_COUNT)
	shout("Five Banishing bolts. Let's see what you are.")

## `count` faint lines fanned out round _volley_aim. One bolt fewer than the
## last volley fans into the gaps between its lines.
func _show_volley(count: int) -> void:
	_volley_lines.clear()
	_clear_warning()
	var holder := Node2D.new()
	for i in count:
		var direction := _volley_aim.rotated(deg_to_rad(VOLLEY_SPREAD_DEGREES * (i - (count - 1) / 2.0)))
		_volley_lines.append(direction)
		var line := Line2D.new()
		line.width = 1.0
		line.default_color = Color(LAVENDER, 0.45)
		line.points = PackedVector2Array([Vector2(0, -4), direction * VOLLEY_RANGE + Vector2(0, -4)])
		holder.add_child(line)
	_warning = holder
	add_child(holder)

func _release_volley() -> void:
	for direction in _volley_lines:
		var bolt := Projectile.new()
		get_parent().add_child(bolt)
		bolt.configure(global_position + Vector2(0, -4), direction, int(definition.get("bolt_damage", 12)), VOLLEY_SPEED * pace, VOLLEY_RANGE, false)
		bolt.collision_mask |= DASH_BLOCKERS
		bolt.add_to_group("dvornik_effect")
		for child in bolt.get_children():
			if child is Polygon2D:
				(child as Polygon2D).color = LAVENDER
	_volley_lines.clear()
	if _second_volley and not _crack_pending:
		_second_volley = false
		_begin("volley", warn_time(SECOND_VOLLEY_WARN))
		_show_volley(VOLLEY_COUNT - 1)
		shout("And the gaps.")
		return
	_second_volley = false
	_open(VOLLEY_OPEN)

func _start_curve(target: Node2D) -> void:
	_begin("curve", warn_time(CURVE_WARN))
	turns += 1
	var from := global_position + Vector2(0, -8)
	var to := _aim_point(target, _power_time + global_position.distance_to(target.global_position) / (CURVE_SPEED * pace)) + Vector2(0, -4)
	var along := to - from
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var bend := from + along * 0.5 + along.normalized().orthogonal() * CURVE_BEND * side
	# Past the target, the second leg goes on a little, so stepping back is not enough.
	var end := to + (to - bend).normalized() * 50.0
	_turning = TurningBolt.new()
	_turning.path = PackedVector2Array([from, bend, end])
	_turning.damage = int(definition.get("curve_damage", 18))
	_turning.wait = _power_time
	_turning.speed = CURVE_SPEED * pace
	get_parent().add_child(_turning)
	shout("Hide behind the table. Go on.")

func _release_curve() -> void:
	_turning = null
	if not _follow_up():
		_open(CURVE_OPEN)

# ---------- dirt ----------

func _puddle_under() -> Puddle:
	for node in get_tree().get_nodes_in_group("dvornik_puddle"):
		if node is Puddle and (node as Puddle).covers(global_position):
			return node as Puddle
	return null

## Beer or mud on the armor: whatever he was doing stops, and he wipes.
func _get_dirty(kind: String) -> void:
	_drop_power()
	wipes += 1
	_wipe_cooldown = WIPE_COOLDOWN + WIPE_SECONDS
	_power = "wipe"
	power_state = Power.OPEN
	_power_time = WIPE_SECONDS
	velocity = Vector2.ZERO
	_sprite.modulate = Color(0.72, 0.72, 0.86)
	var lines: Array = DIRTY_LINES.get(kind, DIRTY_LINES["mud"])
	shout(String(lines[_rng.randi() % lines.size()]))
	_dirt = Node2D.new()
	var color := BEER if kind == "beer" else MUD
	for spot in [Vector2(-5, -18), Vector2(2, -22), Vector2(4, -12), Vector2(-3, -8), Vector2(6, -4), Vector2(-6, -2)]:
		var splash := Polygon2D.new()
		splash.polygon = PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)])
		splash.color = color
		splash.position = spot
		_dirt.add_child(splash)
	add_child(_dirt)
	# A white cloth goes back and forth over the gold.
	_cloth = Polygon2D.new()
	(_cloth as Polygon2D).polygon = PackedVector2Array([Vector2(-3, -2), Vector2(3, -2), Vector2(3, 2), Vector2(-3, 2)])
	(_cloth as Polygon2D).color = Color(0.97, 0.96, 0.92)
	_cloth.position = Vector2(-5, -16)
	add_child(_cloth)
	var tween := _cloth.create_tween().set_loops()
	tween.tween_property(_cloth, "position", Vector2(5, -10), 0.3)
	tween.tween_property(_cloth, "position", Vector2(-5, -16), 0.3)

func _end_wipe() -> void:
	for node in [_dirt, _cloth]:
		if is_instance_valid(node):
			node.queue_free()
	_dirt = null
	_cloth = null
	shout("Better.")

func wiping() -> bool:
	return _power == "wipe"

# ---------- the armor cracking ----------

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if sitting or health <= 0:
		return
	var found_phase := false
	if not is_open() and amount > 0 and not GameData.phased_blow:
		if phase_through_after > 0 and guarded_hits >= phase_through_after:
			# The MC's first Phase Strike, found by accident: a phased blow,
			# through his armor as well.
			phase_through_after = 0
			found_phase = true
			GameData.phased_blow = true
		else:
			amount = maxi(1, int(round(amount * GUARDED_SHARE)))
			_clang()
			guarded_hits += 1
	super.take_damage(amount, source_position)
	if found_phase:
		GameData.phased_blow = false
		phased_through.emit()
	if health <= 0:
		return
	var now := 3 if health <= max_health / 4 else (2 if health <= max_health / 2 else (1 if health <= max_health * 3 / 4 else 0))
	if now > stage:
		stage = now
		_sprite.texture = load(ART + "dvornik_cracked_%d.png" % stage) as Texture2D
		_shards()
		_crack_pending = true

## A gold flash where a blow glances off the plate.
func _clang() -> void:
	if get_parent() == null:
		return
	var flash := Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(0, -4), Vector2(1, -1), Vector2(4, 0), Vector2(1, 1), Vector2(0, 4), Vector2(-1, 1), Vector2(-4, 0), Vector2(-1, -1)])
	flash.color = Color(1.0, 0.95, 0.6)
	flash.global_position = global_position + Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-20, -8))
	flash.z_index = 950
	get_parent().add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.2)
	tween.tween_callback(flash.queue_free)

func _start_crack() -> void:
	_drop_power()
	_power = "crack"
	power_state = Power.OPEN
	_power_time = CRACK_PAUSE
	velocity = Vector2.ZERO
	shout(String(CRACK_LINES[mini(stage, CRACK_LINES.size()) - 1]))

func _shards() -> void:
	if get_parent() == null:
		return
	for i in 6:
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 1), Vector2(0, 2)])
		shard.color = GOLD if i % 2 else Color(1.0, 0.95, 0.75)
		shard.global_position = global_position + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-24, -8))
		shard.z_index = 950
		get_parent().add_child(shard)
		var to := shard.position + Vector2(_rng.randf_range(-22, 22), _rng.randf_range(8, 22))
		var tween := shard.create_tween()
		tween.tween_property(shard, "position", to, 0.4).set_ease(Tween.EASE_OUT)
		tween.tween_interval(1.2)
		tween.tween_property(shard, "modulate:a", 0.0, 0.5)
		tween.tween_callback(shard.queue_free)

# ---------- reading his warnings (the arena bot's Evade) ----------

func seconds_until_hit(target: Node2D) -> float:
	if sitting:
		return INF
	var soonest := INF
	var at := target.global_position
	match _power:
		"punch":
			if power_state == Power.WARN and _punch_target == target and global_position.distance_to(at) <= _attack_reach() + 6.0:
				soonest = maxf(0.0, _power_time)
		"throw":
			if power_state == Power.WARN and _ring_at.is_finite() and at.distance_to(_ring_at) <= THROW_RADIUS + 2.0:
				soonest = maxf(0.0, _power_time) + THROW_FLIGHT / pace
		"explode":
			if power_state == Power.WARN and _ring_at.is_finite() and at.distance_to(_ring_at) <= EXPLODE_RADIUS + 2.0:
				soonest = maxf(0.0, _power_time) + global_position.distance_to(_ring_at) / (EXPLODE_SPEED * pace) + EXPLODE_FUSE / pace
		"dash":
			var offset := at - global_position
			var along := offset.dot(_dash_direction)
			var reach := GOLD_DASH_LENGTH if power_state == Power.WARN else _dash_left
			if along >= 0.0 and along <= reach + 8.0 and absf(offset.dot(_dash_direction.orthogonal())) <= DASH_HIT_RADIUS:
				soonest = along / dash_speed() + (maxf(0.0, _power_time) if power_state == Power.WARN else 0.0)
	if is_instance_valid(_thrown):
		soonest = minf(soonest, _thrown.seconds_to(at))
	if is_instance_valid(_boom):
		soonest = minf(soonest, _boom.seconds_to(at))
	for bolt in get_tree().get_nodes_in_group("dvornik_turning_bolt"):
		if is_instance_valid(bolt):
			soonest = minf(soonest, (bolt as TurningBolt).seconds_to(at))
	return soonest

# ---------- helpers ----------

func _usable(body) -> bool:
	return is_instance_valid(body) and not body.is_queued_for_deletion() and body.visible and body.is_in_group("party_target")

func _party() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and _usable(candidate):
			out.append(candidate as Node2D)
	return out

func _clear_effect_warnings() -> void:
	_clear_warning()
	if is_instance_valid(_prop):
		_prop.queue_free()
	_prop = null

## Ends whatever he was doing, for a pause that cannot wait (dirt, a crack).
## A ring whose throw or bolt has not left his hand goes with it.
func _drop_power() -> void:
	_clear_effect_warnings()
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null
	if _power == "curve" and is_instance_valid(_turning):
		_turning.queue_free()
	_turning = null
	_volley_lines.clear()
	_second_volley = false
	_linked = false
	_throw_target = null
	_punch_target = null
	_dashes_left = 0
	if _power == "dash":
		_dash_cooldown = DASH_COOLDOWN_SECONDS * gap_share()
	_power = ""
	power_state = Power.NONE
	_sprite.modulate = _base_modulate()
	_sprite.scale = Vector2.ONE

func _die() -> void:
	_drop_power()
	for node in [_dirt, _cloth]:
		if is_instance_valid(node):
			node.queue_free()
	health = 0
	sitting = true
	_sprite.scale = Vector2(1.0, 0.85)
	_sprite.position = _sprite_rest() + Vector2(0, 5)
	_sprite.modulate = Color(0.85, 0.85, 0.92)
	velocity = Vector2.ZERO
	remove_from_group("damageable")
	collision_layer = 0
	collision_mask = 0
	_label.text = "%s  Lv.%d" % [_display_name(), int(definition.get("level", 1))]
	shout(BEATEN_LINE)
	beaten.emit(self)

func reset_after_player_defeat() -> void:
	_drop_power()

## Dvornik and everything his powers left among `root`'s children.
static func fight_nodes(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for node in root.get_children():
		if node is Dvornik or node is RedRing or node is Thrown or node is ExplodingBolt or node is TurningBolt or node is Puddle or node.is_in_group("dvornik_effect"):
			out.append(node)
	return out

## Stops (`on` true) or starts him and everything his powers left.
static func hold(root: Node, on: bool) -> void:
	for node in fight_nodes(root):
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## Takes away rings, bolts, thrown things and puddles; the duel's mud is put
## down again by the world.
static func clear_effects(root: Node) -> void:
	for node in fight_nodes(root):
		if not node is Dvornik:
			node.queue_free()

# ---------- the red ring ----------

## Red on the ground where a throw or an exploding bolt will land.
class RedRing extends Node2D:
	var radius := 18.0
	var _rim: Line2D

	static func make(parent: Node, at: Vector2, ring_radius: float) -> RedRing:
		var ring := RedRing.new()
		ring.radius = ring_radius
		ring.position = at
		parent.add_child(ring)
		return ring

	func _ready() -> void:
		z_index = 899
		var points := PackedVector2Array()
		for i in 24:
			points.append(Vector2(cos(TAU * i / 24.0) * radius, sin(TAU * i / 24.0) * radius * 0.6))
		var fill := Polygon2D.new()
		fill.polygon = points
		fill.color = Color(1.0, 0.25, 0.25, 0.28)
		add_child(fill)
		var rim := Line2D.new()
		var rim_points := points.duplicate()
		rim_points.append(points[0])
		rim.points = rim_points
		rim.width = 1.5
		rim.default_color = Color(1.0, 0.3, 0.3, 0.9)
		add_child(rim)
		_rim = rim
		create_tween().set_loops().tween_property(self, "modulate:a", 0.55, 0.2).from(1.0)

	## It stays where it is from now on: a thicker, brighter rim.
	func lock() -> void:
		_rim.width = 3.0
		_rim.default_color = Color(1.0, 0.75, 0.3)

	func covers(at: Vector2) -> bool:
		var offset := at - global_position
		return Vector2(offset.x, offset.y / 0.6).length() <= radius + 2.0

## Hits every standing party member in `ring` (a RedRing) for `damage`.
static func _hit_ring(ring: RedRing, at: Vector2, radius: float, damage: int, tree: SceneTree) -> void:
	for body in tree.get_nodes_in_group("party_target"):
		if not body is Node2D or not (body as Node2D).visible or not body.has_method("take_damage"):
			continue
		var offset := (body as Node2D).global_position - at
		if Vector2(offset.x, offset.y / 0.6).length() <= radius + 2.0:
			body.take_damage(damage, at)
	if is_instance_valid(ring):
		ring.queue_free()

# ---------- a thrown barrel or table ----------

## Flies in an arc from his hands to the ring in `flight` seconds and lands. A
## barrel bursts and leaves beer; a table breaks into splinters.
class Thrown extends Node2D:
	var kind := "barrel"
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var damage := 24
	var flight := THROW_FLIGHT
	var ring: RedRing
	var _time := 0.0
	var _sprite: Sprite2D

	func _ready() -> void:
		z_index = 950
		_sprite = Sprite2D.new()
		_sprite.texture = load(ART + kind + ".png") as Texture2D
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)
		_place()

	func _physics_process(delta: float) -> void:
		_time += delta
		if _time >= flight:
			_land()
			return
		_place()

	func _place() -> void:
		var t := clampf(_time / flight, 0.0, 1.0)
		position = from.lerp(to, t) + Vector2(0, -sin(PI * t) * 40.0)
		_sprite.rotation = t * TAU * (1.0 if kind == "table" else 0.5)

	func seconds_to(point: Vector2) -> float:
		var offset := point - to
		return maxf(0.0, flight - _time) if Vector2(offset.x, offset.y / 0.6).length() <= THROW_RADIUS + 2.0 else INF

	func _land() -> void:
		set_physics_process(false)
		Dvornik._hit_ring(ring, to, THROW_RADIUS, damage, get_tree())
		var parent := get_parent()
		if kind == "barrel" and parent != null:
			Puddle.make(parent, to, "beer", 18.0, Puddle.BEER_SECONDS)
		for i in 5:
			var bit := Polygon2D.new()
			bit.polygon = PackedVector2Array([Vector2(0, 0), Vector2(3, 0), Vector2(3, 1), Vector2(0, 1)])
			bit.color = Color(0.47, 0.31, 0.18) if kind == "barrel" else Color(0.77, 0.66, 0.47)
			bit.position = to + Vector2(0, -4)
			bit.rotation = i
			bit.z_index = 950
			if parent != null:
				parent.add_child(bit)
				var tween := bit.create_tween()
				tween.tween_property(bit, "position", to + Vector2.from_angle(TAU * i / 5.0) * 12.0, 0.25)
				tween.tween_property(bit, "modulate:a", 0.0, 0.6)
				tween.tween_callback(bit.queue_free)
		queue_free()

# ---------- the exploding bolt ----------

## Flies straight to the ring, sticks there and bursts when its fuse runs out.
class ExplodingBolt extends Node2D:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var damage := 26
	var speed := EXPLODE_SPEED
	var ring: RedRing
	var _stuck := false
	var _fuse := EXPLODE_FUSE
	var _bolt: Polygon2D

	func _ready() -> void:
		z_index = 950
		position = from
		_bolt = Polygon2D.new()
		_bolt.polygon = PackedVector2Array([Vector2(-4, -1), Vector2(4, 0), Vector2(-4, 1)])
		_bolt.color = Color(1.0, 0.45, 0.25)
		_bolt.rotation = (to - from).angle()
		add_child(_bolt)

	func _physics_process(delta: float) -> void:
		if not _stuck:
			var step := speed * delta
			if position.distance_to(to) <= step:
				position = to
				_stuck = true
				_bolt.create_tween().set_loops().tween_property(_bolt, "modulate", Color(2, 2, 2), 0.08).from(Color.WHITE)
			else:
				position += (to - position).normalized() * step
			return
		_fuse -= delta
		if _fuse <= 0.0:
			_burst()

	func seconds_to(point: Vector2) -> float:
		var offset := point - to
		if Vector2(offset.x, offset.y / 0.6).length() > EXPLODE_RADIUS + 2.0:
			return INF
		return (0.0 if _stuck else position.distance_to(to) / speed) + maxf(0.0, _fuse)

	func _burst() -> void:
		set_physics_process(false)
		Dvornik._hit_ring(ring, to, EXPLODE_RADIUS, damage, get_tree())
		var flash := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 16:
			points.append(Vector2(cos(TAU * i / 16.0) * EXPLODE_RADIUS, sin(TAU * i / 16.0) * EXPLODE_RADIUS * 0.6))
		flash.polygon = points
		flash.color = Color(1.0, 0.75, 0.3, 0.8)
		flash.position = to
		flash.z_index = 951
		var parent := get_parent()
		if parent != null:
			parent.add_child(flash)
			var tween := flash.create_tween()
			tween.tween_property(flash, "modulate:a", 0.0, 0.3)
			tween.tween_callback(flash.queue_free)
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("shake_camera"):
			world.shake_camera(0.2, 2.0)
		queue_free()

# ---------- the turning bolt ----------

## Shows its way as a dotted line for `wait` seconds, then flies it: one leg
## to the bend, the second on past the target. It hits the first party member
## it meets once, and it goes round furniture.
class TurningBolt extends Node2D:
	var path := PackedVector2Array()
	var damage := 18
	var wait := CURVE_WARN
	var speed := CURVE_SPEED
	var at := Vector2.ZERO
	var _leg := 0
	var _flying := false
	var _dots: Node2D
	var _bolt: Polygon2D

	func _ready() -> void:
		add_to_group("dvornik_turning_bolt")
		z_index = 950
		at = path[0]
		_dots = Node2D.new()
		for i in path.size() - 1:
			var a := path[i]
			var b := path[i + 1]
			var count := int(a.distance_to(b) / 6.0)
			for n in count:
				var dot := Polygon2D.new()
				dot.polygon = PackedVector2Array([Vector2(0, 0), Vector2(1.5, 0), Vector2(1.5, 1.5), Vector2(0, 1.5)])
				dot.color = Color(1.0, 0.35, 0.35, 0.85)
				dot.position = a.lerp(b, float(n) / count)
				_dots.add_child(dot)
		add_child(_dots)

	func _physics_process(delta: float) -> void:
		if not _flying:
			wait -= delta
			if wait <= 0.0:
				_flying = true
				_dots.queue_free()
				_bolt = Polygon2D.new()
				_bolt.polygon = PackedVector2Array([Vector2(-4, -1), Vector2(4, 0), Vector2(-4, 1)])
				_bolt.color = LAVENDER
				add_child(_bolt)
			return
		var step := speed * delta
		while step > 0.0 and _leg < path.size() - 1:
			var next := path[_leg + 1]
			var left := at.distance_to(next)
			if left > step:
				at += (next - at).normalized() * step
				step = 0.0
			else:
				at = next
				step -= left
				_leg += 1
		if _leg >= path.size() - 1:
			queue_free()
			return
		_bolt.position = at
		_bolt.rotation = (path[_leg + 1] - at).angle()
		for body in get_tree().get_nodes_in_group("party_target"):
			if body is Node2D and (body as Node2D).visible and body.has_method("take_damage") and ((body as Node2D).global_position + Vector2(0, -4)).distance_to(at) <= CURVE_RADIUS:
				body.take_damage(damage, at)
				queue_free()
				return

	## Seconds until the bolt reaches `point`, or INF if its way misses it.
	func seconds_to(point: Vector2) -> float:
		var aim := point + Vector2(0, -4)
		var extra := maxf(0.0, wait) if not _flying else 0.0
		var from := at
		var travelled := 0.0
		for i in range(_leg, path.size() - 1):
			var next := path[i + 1]
			var closest := Geometry2D.get_closest_point_to_segment(aim, from, next)
			if closest.distance_to(aim) <= CURVE_RADIUS + 2.0:
				return extra + (travelled + from.distance_to(closest)) / speed
			travelled += from.distance_to(next)
			from = next
		return INF

# ---------- puddles ----------

## Beer from a burst barrel, or mud in the yard. Dvornik stops to wipe his
## armor when he stands in one. Beer dries up after BEER_SECONDS; mud stays.
class Puddle extends Node2D:
	const BEER_SECONDS := 14.0
	var kind := "beer"
	var radius := 18.0
	var seconds := INF

	static func make(parent: Node, at: Vector2, puddle_kind: String, puddle_radius: float, lasts: float) -> Puddle:
		var puddle := Puddle.new()
		puddle.kind = puddle_kind
		puddle.radius = puddle_radius
		puddle.seconds = lasts
		puddle.position = at
		parent.add_child(puddle)
		return puddle

	func _ready() -> void:
		add_to_group("dvornik_puddle")
		z_index = 90
		var points := PackedVector2Array()
		for i in 14:
			var wobble := 1.0 + 0.12 * sin(i * 2.3 + radius)
			points.append(Vector2(cos(TAU * i / 14.0) * radius * wobble, sin(TAU * i / 14.0) * radius * 0.55 * wobble))
		var fill := Polygon2D.new()
		fill.polygon = points
		fill.color = Color(BEER, 0.75) if kind == "beer" else Color(MUD, 0.85)
		add_child(fill)
		var shine := Polygon2D.new()
		shine.polygon = PackedVector2Array([Vector2(-radius * 0.4, -2), Vector2(-radius * 0.1, -2), Vector2(-radius * 0.1, -1), Vector2(-radius * 0.4, -1)])
		shine.color = Color(1.0, 0.9, 0.6, 0.7) if kind == "beer" else Color(0.55, 0.42, 0.28)
		add_child(shine)

	func _physics_process(delta: float) -> void:
		if seconds == INF:
			return
		seconds -= delta
		if seconds <= 1.0:
			modulate.a = maxf(0.0, seconds)
		if seconds <= 0.0:
			queue_free()

	func covers(at: Vector2) -> bool:
		var offset := at - global_position
		return Vector2(offset.x, offset.y / 0.55).length() <= radius
