class_name KudOlgra
extends KudFighter

## Olgra, Level 16, in the council-room fight: Sword 48, Armor 6, 720 health.
## She is not an Admin and has no hacker powers except Glitching: she listens
## through the walls (OlgraHearing, shared with OlgraFighter, her side of the
## party). Her moves:
##
## - Sword: the ordinary red half circle.
## - Hearing: she hears the MC line up an aimed Ground Trap, a Ground Wall being
##   placed or a snake Ground Wave being steered, and steps off it at
##   SIDESTEP_SPEED_UP times her speed before it lands. A tap of any of them
##   is too quick to hear, so only quick taps catch her.
## - Call: when the MC Evades she hears it, and CALL_DELAY seconds later calls
##   out where they will be (OlgraHearing.predict). The next blow of any other
##   fighter goes to that place (KudFighter.call_out).
## - Jump: a short hop back, HOP_LENGTH px away from the blow, when a blow hurts
##   her; she cannot be hit in the air. At most once every HOP_EVERY seconds.
## - Glitching, Evade: the first blow in EVADE_EVERY seconds goes through her
##   (EVADE_SECONDS of glitching, no damage). Combo she does not use.

const ART := "res://assets/art/phoenix/"
const SIDESTEP_SPEED_UP := 1.8
const SIDESTEP_BUDGET := 0.8
const CALL_DELAY := 0.3
const HOP_LENGTH := 40.0
const HOP_SECONDS := 0.4
const HOP_EVERY := 6.0
const EVADE_SECONDS := 0.45
const EVADE_EVERY := 5.0

var _heard: Player
var _call_in := -1.0
var _sidestep_left := SIDESTEP_BUDGET
var _evade_wait := 0.0
var _evade_left := 0.0
var _hop_wait := 0.0
var _hop_from := Vector2.ZERO
var _hop_to := Vector2.ZERO
## Counted for tests: steps off a ground move, calls made, Evades, hops.
var stepped_off := 0
var calls_made := 0
var evades := 0
var hops := 0
var _was_stepping := false

static func create(at: Vector2) -> KudOlgra:
	var body := KudOlgra.new()
	body.name = "KudOlgra"
	body.setup("kud_olgra", ART + "olgra.png", at)
	body.takes_calls = false
	return body

func _build_gear() -> void:
	_weapon_visual = Line2D.new()
	_weapon_visual.width = 2.0
	_weapon_visual.z_index = 2
	_weapon_visual.points = PackedVector2Array([Vector2(7, -4), Vector2(11, -12), Vector2(13, -20)])
	_weapon_visual.default_color = Color("d7e3e4")
	add_child(_weapon_visual)

func _physics_process(delta: float) -> void:
	KudFighter.called_left = maxf(0.0, KudFighter.called_left - delta)
	_evade_wait = maxf(0.0, _evade_wait - delta)
	_hop_wait = maxf(0.0, _hop_wait - delta)
	if _evade_left > 0.0:
		_evade_left -= delta
		if _evade_left <= 0.0:
			untouchable = false
	if _call_in >= 0.0:
		_call_in -= delta
		if _call_in < 0.0:
			_make_call()
	super._physics_process(delta)

## She starts listening to the MC the first time she sees them.
func _listen_to(mc: Player) -> void:
	if _heard == mc:
		return
	_heard = mc
	mc.glitch_move_used.connect(_on_mc_move)

func _on_mc_move(move: String) -> void:
	if move == "evade" and not frozen:
		_call_in = CALL_DELAY

func _make_call() -> void:
	if _heard == null or not is_instance_valid(_heard) or frozen:
		return
	var spot := OlgraHearing.predict(_heard)
	KudFighter.call_out(spot)
	calls_made += 1
	OlgraHearing.callout(self, "%s!" % OlgraHearing.direction_word(_heard.global_position, spot))

func _choose(target: Node2D, _offset: Vector2) -> bool:
	if target is Player:
		_listen_to(target as Player)
		var away := OlgraHearing.step_off(global_position, target as Player)
		if away != Vector2.ZERO and _sidestep_left > 0.0:
			_sidestep_left -= get_physics_process_delta_time()
			if not _was_stepping:
				stepped_off += 1
			_was_stepping = true
			velocity = away.normalized() * float(definition.get("speed", 70.0)) * SIDESTEP_SPEED_UP * tempo()
			move_and_slide()
			return true
		if away == Vector2.ZERO:
			_sidestep_left = SIDESTEP_BUDGET
			_was_stepping = false
	return false

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if not can_be_hit():
		return
	if _evade_wait <= 0.0:
		_evade()
		return
	super.take_damage(amount, source_position)
	if _hop_wait <= 0.0 and special == "":
		hop_back(source_position)

## Glitches and lets the blow go through her.
func _evade() -> void:
	evades += 1
	_evade_wait = EVADE_EVERY
	_evade_left = EVADE_SECONDS
	untouchable = true
	GlitchFx.phase(self, _sprite, EVADE_SECONDS, GlitchFx.BREECIA)

## A short hop away from `from`.
func hop_back(from: Vector2) -> void:
	var away := (global_position - from).normalized() if global_position.distance_to(from) > 1.0 else Vector2.DOWN
	var world := get_parent().get_parent()
	var spot := global_position + away * HOP_LENGTH
	if world != null and world.has_method("_walkable"):
		spot = world._walkable(spot)
	_begin("hop", HOP_SECONDS, away)
	_hop_wait = HOP_EVERY
	_hop_from = global_position
	_hop_to = spot
	_layer_before_jump = collision_layer
	collision_layer = 0
	hops += 1

func _step_special(delta: float) -> void:
	if special == "hop":
		var t := clampf(1.0 - special_left / HOP_SECONDS, 0.0, 1.0)
		global_position = _hop_from.lerp(_hop_to, t)
		_sprite.position.y = _rest_sprite_y() - sin(t * PI) * 12.0
	else:
		super._step_special(delta)

func can_be_hit() -> bool:
	return special != "hop" and super.can_be_hit()

func _release_kind(kind: String) -> bool:
	if kind == "hop":
		global_position = _hop_to
		collision_layer = _layer_before_jump
	return true

func cancel_special() -> void:
	if special == "hop":
		global_position = _hop_to
		collision_layer = _layer_before_jump
	super.cancel_special()
