class_name FlastaBoss
extends SokolEnemy

## Flasta of the Sokoli, the berserker, in the ballroom of the palace on Ambar
## (AmbarWorld). She fights to the end (escape_share 0) with a broadsword.
## - Form one, wrapped in bandages: the lower her health, the harder and
##   faster she hits. Between full health and a third of it her blow grows
##   from the definition's "damage" to RAGE_DAMAGE and her cooldown shrinks
##   from the definition's "attack_cooldown" to RAGE_COOLDOWN.
## - Her Glitching copies each blow: ECHO_SECONDS after it a pink echo strikes
##   the spot again, ECHO_SHARE of the blow to every one of the other side
##   within ECHO_RADIUS. Stepping away after a hit avoids it.
## - At a third of her health she stops for TEAR_SECONDS and tears off the
##   bandages (strips fly off her); she can be hit meanwhile. Then form two
##   (RAGING_ART): her blow grows from RAGE_DAMAGE to RAGING_DAMAGE as her
##   health runs out, every RAGING_COOLDOWN seconds, her armour drops to
##   RAGING_ARMOR, she moves RAGING_SPEED times faster, and each blow is
##   echoed twice, ECHO_SECONDS apart.

const ART := "res://assets/art/ambar/flasta.png"
const RAGING_ART := "res://assets/art/ambar/flasta_raging.png"
const RAGE_DAMAGE := 48
const RAGE_COOLDOWN := 0.8
const RAGING_DAMAGE := 55
const RAGING_COOLDOWN := 0.7
const RAGING_ARMOR := 1
const RAGING_SPEED := 1.25
const RAGE_SHARE := 1.0 / 3.0
const TEAR_SECONDS := 1.0
const ECHO_SECONDS := 0.3
const ECHO_SHARE := 0.5
const ECHO_RADIUS := 16.0
const ECHO_COLOR := Color(1.0, 0.45, 0.85, 0.85)
const BANDAGE_COLOR := Color(0.92, 0.87, 0.75)

var raging := false
var _tear_left := 0.0
var _base_damage := 30
var _base_cooldown := 1.2
var _base_speed := 62.0

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	escape_share = 0.0
	# Her own copy: the blow, cooldown, speed and armour change as she fights.
	definition = definition.duplicate()
	_base_damage = int(definition.get("damage", 30))
	_base_cooldown = float(definition.get("attack_cooldown", 1.2))
	_base_speed = float(definition.get("speed", 62.0))

func tearing() -> bool:
	return _tear_left > 0.0

## Her blow at her health now.
func blow() -> int:
	return int(definition.get("damage", _base_damage))

func _physics_process(delta: float) -> void:
	if health <= 0 or _defeated:
		super._physics_process(delta)
		return
	if not raging and not tearing() and health <= ceili(max_health * RAGE_SHARE):
		_start_tearing()
	if tearing():
		velocity = Vector2.ZERO
		_tear_left -= delta
		if not tearing():
			_become_raging()
		return
	_set_rage()
	var before := state
	var swing_at := _attack_target
	super._physics_process(delta)
	if before == State.TELEGRAPH and state == State.RECOVER and is_instance_valid(swing_at) \
			and global_position.distance_to(swing_at.global_position) <= _attack_reach() + 5.0:
		for i in (2 if raging else 1):
			_echo(swing_at.global_position, roundi(blow() * ECHO_SHARE), ECHO_SECONDS * (i + 1))

func _set_rage() -> void:
	var share := float(health) / max_health
	if raging:
		var t := clampf((RAGE_SHARE - share) / RAGE_SHARE, 0.0, 1.0)
		definition["damage"] = roundi(lerpf(RAGE_DAMAGE, RAGING_DAMAGE, t))
		definition["attack_cooldown"] = RAGING_COOLDOWN
	else:
		var t := clampf((1.0 - share) / (1.0 - RAGE_SHARE), 0.0, 1.0)
		definition["damage"] = roundi(lerpf(_base_damage, RAGE_DAMAGE, t))
		definition["attack_cooldown"] = lerpf(_base_cooldown, RAGE_COOLDOWN, t)

func _start_tearing() -> void:
	_tear_left = TEAR_SECONDS
	state = State.IDLE
	_attack_target = null
	_sprite.modulate = _base_modulate()
	shout("ENOUGH OF THESE WRAPS!")
	if get_parent() == null:
		return
	for i in 10:
		var strip := Line2D.new()
		strip.add_to_group(SmokvaBrawler.FX_GROUP)
		strip.width = 2.0
		strip.default_color = BANDAGE_COLOR
		strip.points = PackedVector2Array([Vector2.ZERO, Vector2(randf_range(-4, 4), randf_range(3, 7))])
		strip.global_position = global_position + Vector2(randf_range(-6, 6), randf_range(-28, -6))
		strip.z_index = z_index + 1
		get_parent().add_child(strip)
		var to := strip.position + Vector2(randf_range(-30, 30), randf_range(-24, 10))
		var tween := strip.create_tween().set_parallel()
		tween.tween_property(strip, "position", to, TEAR_SECONDS).set_ease(Tween.EASE_OUT)
		tween.tween_property(strip, "rotation", randf_range(-4.0, 4.0), TEAR_SECONDS)
		tween.tween_property(strip, "modulate:a", 0.0, TEAR_SECONDS).set_delay(TEAR_SECONDS * 0.4)
		tween.chain().tween_callback(strip.queue_free)

func _become_raging() -> void:
	raging = true
	_sprite.texture = load(RAGING_ART) as Texture2D
	definition["armor"] = RAGING_ARMOR
	definition["speed"] = _base_speed * RAGING_SPEED
	_set_rage()
	_attack_cooldown = 0.0
	state = State.CHASE
	shout("NOW I'M AWAKE!")

## After `wait` seconds a pink copy of her blow strikes `at` again.
func _echo(at: Vector2, amount: int, wait: float) -> void:
	if get_parent() == null or amount <= 0:
		return
	var mark := Polygon2D.new()
	mark.add_to_group(SmokvaBrawler.FX_GROUP)
	var ring := PackedVector2Array()
	for k in 12:
		ring.append(Vector2.from_angle(k * TAU / 12.0) * Vector2(ECHO_RADIUS, ECHO_RADIUS * 0.55))
	mark.polygon = ring
	mark.color = Color(ECHO_COLOR, 0.25)
	mark.global_position = at
	mark.z_index = 45
	get_parent().add_child(mark)
	# The echo's hit calls back into Flasta; when she leaves the tree first
	# (the arena clears a game), the mark and its tween go with her.
	tree_exiting.connect(mark.queue_free, CONNECT_ONE_SHOT)
	var tween := mark.create_tween()
	tween.tween_property(mark, "color", ECHO_COLOR, wait)
	tween.tween_callback(func() -> void:
		if health <= 0 or _defeated or not is_inside_tree():
			return
		for body in _hostiles():
			if is_instance_valid(body) and body.visible and body.global_position.distance_to(at) <= ECHO_RADIUS and body.has_method("take_damage"):
				body.take_damage(amount, at))
	tween.tween_property(mark, "modulate:a", 0.0, 0.2)
	tween.tween_callback(mark.queue_free)
