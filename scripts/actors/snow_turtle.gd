class_name SnowTurtle
extends SmokvaBrawler

## The Snow Turtles, who hook the Lasta on the flight from Skamp and fight the
## party on the two roofs: the Lasta's top deck and their own shell roof,
## joined by two planks (SmokvaWorld, the "board" area). Each has a power, each
## power shows a warning on the ground first, and each leaves the Turtle worse
## off afterwards:
##
## - Pumpoo (turtle_pumpoo), the leader with the water tank: the ice jet. A red
##   strip shows where the jet goes (JET_WARN_SECONDS), then the water hits
##   whoever is still on it for jet_damage, pushes them JET_PUSH along it, and
##   freezes into ice patches (IcePatch) that make everyone slide, Turtles too.
##   His tank holds TANK_JETS jets; when it is empty he walks to the standpipe
##   on his roof (refill_point) and stands there pumping for REFILL_SECONDS,
##   open to every blow.
## - Sandro (turtle_sandro), the painter: mind control and disguise. A teal
##   ring shows under a companion the player is not in (CHARM_WARN_SECONDS);
##   a hit on Sandro breaks it off. Otherwise the companion fights the party
##   for RaidSoldier.CHARM_SECONDS. Then he paints himself to look like Davor
##   for DISGUISE_SECONDS: nobody's attack looks for him
##   (SmokvaWorld.nearest_hostile), though Opto's rings still find him. After
##   that he is confused (CONFUSED_SECONDS) and splashes paint on the nearest
##   body, a Turtle as likely as anyone; a painted body walks at PAINT_SLOW.
## - Fidger (turtle_fidger), the fidget: the spin. A red circle round him
##   (SPIN_WARN_SECONDS), then he spins at his target for SPIN_SECONDS, hitting
##   everyone within SPIN_RADIUS for spin_damage every SPIN_TICK and throwing up
##   snow clouds (SnowCloud). Inside a cloud a Turtle cannot be picked out from
##   outside it, and the party inside one cannot be seen by the Turtles. He can
##   be hit while he spins. Afterwards he is dizzy and falls over
##   (DIZZY_SECONDS).
## - Mr. CarrotNose (turtle_carrotnose): snowmen and snowballs. Raising a
##   snowman (at most SNOWMEN of them) costs him snowman_cost health and leaves
##   him shivering, slower, for COLD_SECONDS. A snowman (Snowman) throws a
##   snowball every SNOWMAN_THROW_SECONDS; he throws a volley of VOLLEY himself.
##   Each snowball flies along a red line (Snowball.WARN_SECONDS) and pushes
##   whoever it meets SNOWBALL_PUSH, Turtles included, without hurting them.
## - Shelly (turtle_shelly), the runner: the circle run. A red ring round her
##   target (RUN_WARN_SECONDS), then she runs round it for RUN_SECONDS and hits
##   everyone still inside for run_damage. Afterwards she is out of breath
##   (TIRED_SECONDS) at TIRED_SPEED, slower than anyone.
##
## Between powers they fight up close with the ordinary SmokvaBrawler blows.
##
## They fight as a team, directed by SmokvaWorld._direct_turtles:
## - Two at a time have the turn (`on_turn`) and close in, going for the party
##   member with the least health left. The other three keep WAIT_DISTANCE off
##   and use only the powers that work from there: Pumpoo's jet, Sandro's
##   charm, Mr. CarrotNose's snowmen and snowballs. Pumpoo calls the turns.
## - A Turtle left open (dizzy, out of breath, confused, refilling) gets one
##   that is waiting to stand between it and the party (`guarding`).
## - Their powers work together: Pumpoo aims his jet near Shelly when her run
##   is ready, and Shelly runs her circle round anyone standing on ice, turn or
##   not; Mr. CarrotNose walks round behind whoever is near Fidger's spin and
##   throws so the snowballs push them into it; Sandro charms the strongest
##   companion, Opto first.
## - Below LOW_HEALTH_SHARE of its health a Turtle keeps KEEP_OFF_DISTANCE away
##   until its power is ready, then comes in to use it.
## - Whoever stands within reach is hit first. Whoever hits a Turtle becomes
##   its target for GRUDGE_SECONDS while within GRUDGE_RANGE, and a waiting
##   Turtle that is hit fights back.
## - Pumpoo fights with his fists between jets: on his turn he jets only after
##   JET_BLOWS swings and from JET_MIN_DISTANCE out; while waiting, only
##   to put ice by Shelly when she has the turn.
## Nobody dies: at 0 health a Turtle sits down where it is ("Ow. Fair."), out
## of the fight, and `beaten` is emitted.

signal beaten(turtle: SnowTurtle)

const ART := "res://assets/art/turtles/%s.png"
const KINDS := ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"]

const JET_WARN_SECONDS := 0.8
const JET_LENGTH := 130.0
const JET_WIDTH := 16.0
const JET_PUSH := 30.0
const JET_OPEN_SECONDS := 0.6
const JET_COOLDOWN := 4.5
const TANK_JETS := 3
const REFILL_SECONDS := 3.0

const CHARM_WARN_SECONDS := 1.0
const CHARM_RANGE := 170.0
const CHARM_COOLDOWN := 14.0
const DISGUISE_SECONDS := 5.0
const CONFUSED_SECONDS := 2.5
const PAINT_REACH := 60.0

const SPIN_WARN_SECONDS := 0.7
const SPIN_SECONDS := 3.0
const SPIN_RADIUS := 24.0
const SPIN_TICK := 0.4
const SPIN_CLOUD_SECONDS := 0.7
const SPIN_COOLDOWN := 8.0
const DIZZY_SECONDS := 2.5

const SNOWMEN := 2
const SNOWMAN_COOLDOWN := 9.0
const SNOWMAN_THROW_SECONDS := 2.6
const COLD_SECONDS := 4.0
const COLD_SPEED := 0.65
const VOLLEY := 3
const VOLLEY_SPREAD := 14.0
const VOLLEY_COOLDOWN := 5.0
const VOLLEY_OPEN_SECONDS := 1.0
const SNOWBALL_PUSH := 26.0
const SNOWBALL_RANGE := 150.0

const RUN_WARN_SECONDS := 0.9
const RUN_SECONDS := 1.6
const RUN_RADIUS := 40.0
const RUN_COOLDOWN := 7.0
const TIRED_SECONDS := 5.0
const TIRED_SPEED := 0.45

const POWER_GAP := 1.2

const LOW_HEALTH_SHARE := 0.35
const KEEP_OFF_DISTANCE := 120.0
## How far in front of an open Turtle its guard stands, towards the party.
const GUARD_GAP := 26.0
## Shelly runs at anyone on ice this close, whether or not it is her turn.
const ICE_RUN_RANGE := 170.0
## Mr. CarrotNose throws into Fidger's spin at whoever stands this close to him,
## from FLANK_DISTANCE behind them.
const SPIN_SHOVE_RANGE := 50.0
const FLANK_DISTANCE := 70.0
const GRUDGE_SECONDS := 4.0
const GRUDGE_RANGE := 140.0
## Pumpoo swings this many blows with his fists between two jets.
const JET_BLOWS := 2
const JET_MIN_DISTANCE := 50.0

const BANTER := {
	"turtle_pumpoo": ["Again! Faster!", "Is that all the Lasta has?", "Mind the ice!", "Turtles, wider!"],
	"turtle_sandro": ["Hold still, I'm painting you.", "Art takes time.", "That colour suits you.", "Nobody look at me."],
	"turtle_fidger": ["Can't stand still. Won't.", "Spin? Spin. Spin!", "My foot's itchy.", "Go go go go."],
	"turtle_carrotnose": ["Brrr. Worth it.", "Lovely weather.", "Another one, lads!", "Mind my nose."],
	"turtle_shelly": ["Catch me!", "Too slow!", "Round and round!", "Keep up!"],
}
const BEATEN_LINES := {
	"turtle_pumpoo": "Ow. Fair. Good hit.",
	"turtle_sandro": "Ow. Fair. Nice brushwork.",
	"turtle_fidger": "Ow. Fair. Sitting. Hate sitting.",
	"turtle_carrotnose": "Ow. Fair. Mind my nose.",
	"turtle_shelly": "Ow. Fair. Need... a minute.",
}

## Out of the fight, sitting on the roof.
var sitting := false
var _banter_wait := 4.0
## Pumpoo: jets left in his tank, the standpipe, and the jet's direction.
var tank := TANK_JETS
var refill_point := Vector2.INF
var refilling := false
## Pumpoo in the gallery on Ambar, where Cena cannot be seen: every this many
## seconds he sprays the floor near the player, so Cena's wet feet show where
## he walks (CenaBoss). 0 leaves him to his usual jets.
var floor_spray_every := 0.0
var _spray_left := 0.0
var _jet_direction := Vector2.RIGHT
## Sandro.
var disguised := false
var _charm_target: RaidSoldier
var _disguise_left := 0.0
var _charm_cooldown := 3.0
## Fidger.
var spinning := false
var _spin_tick := 0.0
var _cloud_wait := 0.0
## Mr. CarrotNose.
var snowmen: Array[Snowman] = []
var _cold_left := 0.0
var _snowman_cooldown := 1.5
var _volley_cooldown := 3.0
## Shelly.
var _tired_left := 0.0
var _run_centre := Vector2.ZERO
var _run_angle := 0.0
## "jet", "refill", "charm", "disguise", "confused", "spin", "dizzy", "volley", "snowman", "run": the power under way.
var _power := ""

## Set by SmokvaWorld._direct_turtles. Off turn, a Turtle waits and uses only
## the powers that work from afar.
var on_turn := true
## The open Turtle this one stands in front of, or null.
var guarding: SnowTurtle
## Seconds since this Turtle last had the turn.
var waited := 0.0
## The party member who last hit this Turtle, and for how long it stays the target.
var grudge: Node2D
var grudge_left := 0.0
## Pumpoo's swings since his last jet.
var blows_since_jet := JET_BLOWS

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	_power_cooldown = 1.5 + _rng.randf() * 1.5
	_banter_wait = _rng.randf_range(2.0, 6.0)
	add_to_group("snow_turtle")

## A Turtle made by kind ("pumpoo", "sandro", "fidger", "carrotnose" or "shelly").
static func create(kind: String, at: Vector2) -> SnowTurtle:
	var turtle := SnowTurtle.new()
	turtle.name = "Turtle" + kind.capitalize()
	turtle.configure("turtle_" + kind, ART % kind, at, "story_smokva_turtle_" + kind)
	return turtle

func kind() -> String:
	return enemy_id.trim_prefix("turtle_")

func _look(pose: String) -> void:
	var texture := load(ART % pose) as Texture2D
	if texture != null and _sprite != null:
		_sprite.texture = texture

func _rest_look() -> void:
	if _cold_left > 0.0:
		_look("carrotnose_cold")
	elif _tired_left > 0.0:
		_look("shelly_tired")
	else:
		_look(kind())

func _world() -> GameWorld:
	return get_parent().get_parent() as GameWorld if get_parent() != null else null

func _physics_process(delta: float) -> void:
	if sitting or health <= 0:
		return
	_tick_turtle(delta)
	if _spray_floor(delta):
		return
	super._physics_process(delta)

## What counts down whatever the Turtle is doing.
func _tick_turtle(delta: float) -> void:
	_banter_wait -= delta
	if _banter_wait <= 0.0:
		_banter_wait = _rng.randf_range(7.0, 11.0)
		if power_state == Power.NONE:
			var lines: Array = BANTER[enemy_id]
			shout(String(lines[_rng.randi() % lines.size()]))
	_charm_cooldown = maxf(0.0, _charm_cooldown - delta)
	grudge_left = maxf(0.0, grudge_left - delta)
	_snowman_cooldown = maxf(0.0, _snowman_cooldown - delta)
	_volley_cooldown = maxf(0.0, _volley_cooldown - delta)
	if _cold_left > 0.0:
		_cold_left -= delta
		if _cold_left <= 0.0:
			_rest_look()
	if _tired_left > 0.0:
		_tired_left -= delta
		if _tired_left <= 0.0:
			_rest_look()
			shout("Breath's back!")
	snowmen = snowmen.filter(func(snowman: Variant) -> bool: return is_instance_valid(snowman) and snowman.health > 0)

## How fast this Turtle walks now, as a share of its speed: Mr. CarrotNose
## shivering and Shelly out of breath are slower.
func speed_share() -> float:
	if _tired_left > 0.0:
		return TIRED_SPEED
	if _cold_left > 0.0:
		return COLD_SPEED
	return 1.0

func _move_toward(target: Vector2, movement_speed: float) -> void:
	super._move_toward(target, movement_speed * speed_share())

## True while Opto's ring cannot touch this Turtle.
func out_of_reach() -> bool:
	return sitting

## The party member nearest to this Turtle; one inside a snow cloud is seen
## only from close by.
func _nearest_party_target() -> Node2D:
	var nearest: Node2D
	var best := INF
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if not candidate is Node2D or not is_instance_valid(candidate) or candidate.is_queued_for_deletion() or not candidate.visible:
			continue
		var body := candidate as Node2D
		if SnowCloud.hides(get_tree(), body.global_position, global_position):
			continue
		var distance := global_position.distance_squared_to(body.global_position)
		if distance < best:
			nearest = body
			best = distance
	return nearest

# ---------- fighting as a team ----------

## Left open by its own power: dizzy, out of breath, confused or refilling.
func is_open() -> bool:
	return not sitting and health > 0 and (refilling or _tired_left > 0.0 or _power in ["dizzy", "confused"])

func low_health() -> bool:
	return health < max_health * LOW_HEALTH_SHARE

## True when this Turtle's power could start now, wherever the party is.
func power_ready() -> bool:
	if _power_cooldown > 0.0:
		return false
	match enemy_id:
		"turtle_pumpoo": return tank > 0
		"turtle_sandro": return _charm_cooldown <= 0.0
		"turtle_carrotnose": return _volley_cooldown <= 0.0 or (_snowman_cooldown <= 0.0 and snowmen.size() < SNOWMEN)
		"turtle_shelly": return _tired_left <= 0.0
	return true

## Whether this Turtle goes in close now: on its turn or when someone just
## hit it, unless it is low on health, in which case only once its power is
## ready.
func closing_in() -> bool:
	if low_health():
		return power_ready()
	return on_turn or grudge_left > 0.0

## Who this Turtle fights: whoever stands within its reach, then whoever just
## hit it, then the target its turn gave it, then the nearest.
func _nearest_target() -> Node2D:
	var party := _visible_party()
	var adjacent: Node2D
	var best := _attack_reach() + CAUGHT_MARGIN
	for body in party:
		var distance := global_position.distance_to(body.global_position)
		if distance <= best:
			adjacent = body
			best = distance
	if adjacent != null:
		return adjacent
	if grudge_left > 0.0 and is_instance_valid(grudge) and grudge in party and global_position.distance_to(grudge.global_position) <= GRUDGE_RANGE:
		return grudge
	return super._nearest_target()

## The standing, uncharmed party members this Turtle can see.
func _visible_party() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if not candidate is Node2D or not is_instance_valid(candidate) or candidate.is_queued_for_deletion() or not (candidate as Node2D).visible:
			continue
		if candidate is RaidSoldier and ((candidate as RaidSoldier).down or (candidate as RaidSoldier).charmed_left > 0.0):
			continue
		if SnowCloud.hides(get_tree(), (candidate as Node2D).global_position, global_position):
			continue
		out.append(candidate)
	return out

## A standing Turtle of this kind, or null.
func _mate(mate_kind: String) -> SnowTurtle:
	for turtle in get_tree().get_nodes_in_group("snow_turtle"):
		if turtle is SnowTurtle and (turtle as SnowTurtle).kind() == mate_kind and not (turtle as SnowTurtle).sitting:
			return turtle
	return null

## For Shelly: the party member on ice nearest to her, within ICE_RUN_RANGE.
func _iced_target() -> Node2D:
	var best: Node2D
	var best_distance := ICE_RUN_RANGE
	for body in _visible_party():
		var distance := global_position.distance_to(body.global_position)
		if distance < best_distance and IcePatch.under(get_tree(), body.global_position):
			best = body
			best_distance = distance
	return best

## For Mr. CarrotNose while Fidger spins: the party member next to the spin,
## and the spot behind them from which a snowball pushes them into it.
func _spin_shove() -> Dictionary:
	var fidger := _mate("fidger")
	if fidger == null or not fidger.spinning:
		return {}
	for body in _visible_party():
		var from_spin := body.global_position - fidger.global_position
		if from_spin.length() <= SPIN_SHOVE_RANGE:
			var away := from_spin.normalized() if from_spin.length() > 0.5 else Vector2.RIGHT
			return {"target": body, "spot": body.global_position + away * FLANK_DISTANCE}
	return {}

## For Pumpoo: when Shelly has the turn and her run is ready, the party
## member nearest to her within his jet's reach, so she can run round them on
## the ice.
func _jet_for_shelly() -> Node2D:
	var shelly := _mate("shelly")
	if shelly == null or not shelly.on_turn or not shelly.power_ready() or shelly.power_state != Power.NONE:
		return null
	var best: Node2D
	var best_distance := INF
	for body in _visible_party():
		var reach := global_position.distance_to(body.global_position)
		var distance := shelly.global_position.distance_to(body.global_position)
		if reach > 30.0 and reach < JET_LENGTH - 10.0 and distance < best_distance:
			best = body
			best_distance = distance
	return best

# ---------- choosing a power ----------

func _try_power(target: Node2D) -> bool:
	if _power_cooldown > 0.0:
		return false
	var distance := global_position.distance_to(target.global_position)
	match enemy_id:
		"turtle_pumpoo":
			if tank <= 0 and refill_point.is_finite():
				if global_position.distance_to(refill_point) <= 10.0:
					_start_refill()
					return true
				return false
			var for_shelly := _jet_for_shelly()
			if tank > 0 and for_shelly != null:
				_start_jet(for_shelly)
				shout("Shelly! Ice for you!")
				return true
			if tank > 0 and closing_in() and blows_since_jet >= JET_BLOWS and distance >= JET_MIN_DISTANCE and distance < JET_LENGTH - 10.0:
				_start_jet(target)
				return true
		"turtle_sandro":
			var victim := _charm_victim()
			if _charm_cooldown <= 0.0 and victim != null:
				_start_charm(victim)
				return true
		"turtle_fidger":
			if closing_in() and distance < 110.0:
				_start_spin()
				return true
		"turtle_carrotnose":
			var shove := _spin_shove()
			if not shove.is_empty() and _volley_cooldown <= 0.0 and global_position.distance_to(shove["spot"]) <= 24.0:
				_start_volley(shove["target"])
				shout("Into the spin with you!")
				return true
			if _snowman_cooldown <= 0.0 and snowmen.size() < SNOWMEN:
				_raise_snowman(target)
				return true
			if shove.is_empty() and _volley_cooldown <= 0.0 and distance > 40.0 and distance < SNOWBALL_RANGE:
				_start_volley(target)
				return true
		"turtle_shelly":
			if _tired_left > 0.0:
				return false
			var iced := _iced_target()
			if iced != null:
				_start_run(iced)
				shout("On the ice? Lovely!")
				return true
			if closing_in() and distance < 120.0:
				_start_run(target)
				return true
	return false

## Pumpoo with an empty tank walks back to the standpipe before anything else.
## Off turn the others wait round the party; a guard stands in front of the
## Turtle it guards; Mr. CarrotNose walks round behind whoever is next to
## Fidger's spin; low on health, a Turtle keeps away until its power is ready.
## Anyone who comes within reach still gets hit back.
func _move_between_attacks(target: Node2D, delta: float) -> bool:
	var distance := global_position.distance_to(target.global_position)
	var speed := float(definition.get("speed", 54.0))
	if enemy_id == "turtle_pumpoo" and tank <= 0 and refill_point.is_finite() and global_position.distance_to(refill_point) > 8.0:
		_move_toward(refill_point, speed * 1.1)
		_tick(delta, distance)
		return true
	var caught := distance <= _attack_reach() + CAUGHT_MARGIN
	if caught:
		return super._move_between_attacks(target, delta)
	if is_instance_valid(guarding) and guarding.is_open():
		var threat := guarding._nearest_party_target()
		if threat == null:
			threat = target
		var spot := guarding.global_position + (threat.global_position - guarding.global_position).normalized() * GUARD_GAP
		if global_position.distance_to(spot) > 4.0:
			_move_toward(spot, speed)
		else:
			velocity = Vector2.ZERO
		_tick(delta, distance)
		return true
	if enemy_id == "turtle_carrotnose" and _volley_cooldown <= 0.0:
		var shove := _spin_shove()
		if not shove.is_empty():
			_move_toward(shove["spot"], speed * 1.2)
			_tick(delta, distance)
			return true
	if low_health() and not power_ready():
		_circle(target, KEEP_OFF_DISTANCE, 0.9, delta)
		_tick(delta, distance)
		return true
	if not closing_in():
		_circle(target, WAIT_DISTANCE, 0.7, delta)
		_tick(delta, distance)
		return true
	return super._move_between_attacks(target, delta)

func _step_power(delta: float) -> void:
	match _power:
		"jet": _step_jet()
		"refill": _step_open()
		"charm": _step_charm()
		"disguise": _step_disguise(delta)
		"spin": _step_spin(delta)
		"run": _step_run(delta)
		"dizzy", "confused", "volley", "snowman": _step_open()
		_: super._step_power(delta)

func _step_open() -> void:
	velocity = Vector2.ZERO
	if _power_time <= 0.0:
		_end_power()

func _end_power() -> void:
	if _power == "refill":
		_end_refill()
	super._end_power()
	_sprite.rotation = 0.0
	_sprite.position = _sprite_rest()
	_rest_look()
	_power_cooldown = maxf(_power_cooldown, POWER_GAP)
	_power = ""

## The opening after a power: it stands still, dimmed, for `seconds`.
func _open(seconds: float, what: String = "") -> void:
	_clear_warning()
	if what != "":
		_power = what
	power_state = Power.OPEN
	_power_time = seconds
	velocity = Vector2.ZERO
	_sprite.modulate = Color(0.72, 0.72, 0.86)

## Adds the powers to Enemy.seconds_until_hit, so Donat's evade can read them.
func seconds_until_hit(target: Node2D) -> float:
	var close := super.seconds_until_hit(target)
	if power_state == Power.WARN:
		match _power:
			"jet":
				if _on_jet(target.global_position):
					return minf(close, _power_time)
			"run":
				if _in_ring(target.global_position, _run_centre, RUN_RADIUS):
					return minf(close, _power_time + RUN_SECONDS)
	return close

static func _in_ring(at: Vector2, centre: Vector2, radius: float) -> bool:
	var offset := at - centre
	return Vector2(offset.x, offset.y / 0.6).length() <= radius + 3.0

## Moves `body` `distance` along `direction`, stopping at walls.
static func push(body: Node2D, direction: Vector2, distance: float) -> void:
	if body is CharacterBody2D:
		(body as CharacterBody2D).move_and_collide(direction.normalized() * distance)

# ---------- Pumpoo's ice jet ----------

func _start_jet(target: Node2D) -> void:
	_start_jet_along((target.global_position - global_position).normalized())
	shout("Cold shower!")

func _start_jet_along(direction: Vector2) -> void:
	_power = "jet"
	power_state = Power.WARN
	_power_time = JET_WARN_SECONDS
	_power_cooldown = JET_COOLDOWN
	blows_since_jet = 0
	_jet_direction = direction
	var line := Line2D.new()
	line.width = JET_WIDTH
	line.default_color = Color(1.0, 0.25, 0.25, 0.3)
	line.points = PackedVector2Array([global_position, global_position + _jet_direction * JET_LENGTH])
	line.z_index = 899
	get_parent().add_child(line)
	_warning = line

## Pumpoo on the player's order (B, AmbarWorld): a jet of ice from where he
## stands along `direction`, with the usual warning. Returns "" when it starts,
## or why it cannot: he is busy, cooling down, or refilling his tank.
func order_jet(direction: Vector2) -> String:
	if enemy_id != "turtle_pumpoo" or health <= 0:
		return "Pumpoo can't spray now."
	if refilling or tank <= 0:
		return "Pumpoo is refilling his tank."
	if power_state != Power.NONE or _power_cooldown > 0.0:
		return "Pumpoo isn't ready to spray again yet."
	_start_jet_along(direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT)
	velocity = Vector2.ZERO
	# His own spraying waits, so it doesn't use up the tank meanwhile.
	_spray_left = maxf(_spray_left, floor_spray_every)
	shout(["Ice coming!", "There, on the floor!", "Laid it!"][_rng.randi() % 3])
	return ""

## Sprays the floor towards the body the player is in when floor_spray_every
## says so; true when the spray starts this frame.
func _spray_floor(delta: float) -> bool:
	if floor_spray_every <= 0.0 or enemy_id != "turtle_pumpoo" or power_state != Power.NONE or tank <= 0 or refilling:
		return false
	_spray_left -= delta
	if _spray_left > 0.0:
		return false
	_spray_left = floor_spray_every
	var world := _world()
	var player: Node2D = world.controlled_actor() if world != null else null
	var toward := (player.global_position - global_position).normalized() if player != null else Vector2.RIGHT
	if toward == Vector2.ZERO:
		toward = Vector2.RIGHT
	for attempt in 6:
		var direction := toward.rotated(_rng.randf_range(-0.6, 0.6))
		if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(global_position + direction * JET_LENGTH * 0.65):
			_start_jet_along(direction)
			velocity = Vector2.ZERO
			shout(["Ice on the floor! Watch for his feet!", "Snow down! Look for prints!", "Wet floor, Cena!"][_rng.randi() % 3])
			return true
	return false

func _on_jet(point: Vector2) -> bool:
	var offset := point - global_position
	var along := offset.dot(_jet_direction)
	return along >= 0.0 and along <= JET_LENGTH + 4.0 and absf(offset.dot(_jet_direction.orthogonal())) <= JET_WIDTH * 0.5 + 4.0

func _step_jet() -> void:
	velocity = Vector2.ZERO
	match power_state:
		Power.WARN:
			if _power_time <= 0.0:
				_fire_jet()
		Power.OPEN:
			if _power_time <= 0.0:
				_end_power()

func _fire_jet() -> void:
	_clear_warning()
	tank -= 1
	var water := Line2D.new()
	water.width = 6.0
	water.default_color = Color(0.6, 0.85, 1.0, 0.9)
	water.points = PackedVector2Array([global_position + Vector2(0, -10), global_position + _jet_direction * JET_LENGTH])
	water.z_index = 950
	get_parent().add_child(water)
	var fade := water.create_tween()
	fade.tween_property(water, "modulate:a", 0.0, 0.4)
	fade.tween_callback(water.queue_free)
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and (candidate as Node2D).visible and candidate.has_method("take_damage") and _on_jet((candidate as Node2D).global_position):
			candidate.take_damage(int(definition.get("jet_damage", 20)), global_position)
			SnowTurtle.push(candidate as Node2D, _jet_direction, JET_PUSH)
	var world := _world()
	for i in 3:
		var at := global_position + _jet_direction * JET_LENGTH * (0.35 + 0.3 * i)
		if world == null or world.tiled_loader == null or world.tiled_loader.is_walkable_position(at):
			var ice := IcePatch.new()
			ice.position = at
			get_parent().add_child(ice)
	if tank <= 0:
		shout("Tank's dry! Hold on!")
	_open(JET_OPEN_SECONDS)

func _start_refill() -> void:
	_power = "refill"
	_open(REFILL_SECONDS)
	refilling = true
	_look("pumpoo_pump")
	shout("Pumping! Nobody hit me!")
	_power_cooldown = POWER_GAP

func _end_refill() -> void:
	if refilling:
		refilling = false
		tank = TANK_JETS

# ---------- Sandro's mind control and disguise ----------

## The companion Sandro reaches for: one the player is not in, standing,
## within CHARM_RANGE, and the strongest of those: Opto first, then whoever has
## the most health.
func _charm_victim() -> RaidSoldier:
	var best: RaidSoldier
	var best_score := -INF
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is RaidSoldier and not (candidate as RaidSoldier).controlled and not (candidate as RaidSoldier).down and (candidate as RaidSoldier).charmed_left <= 0.0:
			if global_position.distance_to((candidate as Node2D).global_position) > CHARM_RANGE:
				continue
			var score := float((candidate as RaidSoldier).health) + (10000.0 if candidate is OptoFighter else 0.0)
			if score > best_score:
				best = candidate
				best_score = score
	return best

func _start_charm(victim: RaidSoldier) -> void:
	_power = "charm"
	_charm_target = victim
	power_state = Power.WARN
	_power_time = CHARM_WARN_SECONDS
	_charm_cooldown = CHARM_COOLDOWN
	_look("sandro_paint")
	shout("Look at the pretty colours, %s." % victim.soldier_name)
	var ring := SnowTurtle.ring(get_parent(), victim.global_position, 16.0, Color(0.25, 0.75, 0.7))
	_warning = ring

func _step_charm() -> void:
	velocity = Vector2.ZERO
	if is_instance_valid(_warning) and is_instance_valid(_charm_target):
		_warning.global_position = _charm_target.global_position
	if power_state == Power.WARN and _power_time <= 0.0:
		_clear_warning()
		if is_instance_valid(_charm_target) and not _charm_target.down and not _charm_target.controlled:
			_charm_target.charm(RaidSoldier.CHARM_SECONDS)
		_charm_target = null
		_start_disguise()

func _start_disguise() -> void:
	_power = "disguise"
	power_state = Power.ACTIVE
	disguised = true
	_disguise_left = DISGUISE_SECONDS
	_power_time = DISGUISE_SECONDS
	_look("sandro_davor")
	_label.visible = false
	add_to_group("turtle_disguised")
	_smoke(global_position)

## In disguise he walks with the party like one of them, and does not strike.
func _step_disguise(delta: float) -> void:
	_disguise_left -= delta
	var target := _nearest_target()
	if target != null:
		_circle(target, 34.0, 0.7, delta)
	if _disguise_left <= 0.0:
		_end_disguise()
		_confused()

func _end_disguise() -> void:
	if not disguised:
		return
	disguised = false
	if is_in_group("turtle_disguised"):
		remove_from_group("turtle_disguised")
	_rest_look()

## Confused after the disguise: he splashes paint on the nearest body, whoever it is.
func _confused() -> void:
	_open(CONFUSED_SECONDS, "confused")
	_daze_stars()
	shout("Wait. Which one am I?")
	var nearest: Node2D
	var best := PAINT_REACH
	var bodies: Array = get_tree().get_nodes_in_group("party_target") + get_tree().get_nodes_in_group("snow_turtle")
	for body in bodies:
		if body == self or not body is Node2D or not (body as Node2D).visible or (body is SnowTurtle and (body as SnowTurtle).sitting):
			continue
		var distance := global_position.distance_to((body as Node2D).global_position)
		if distance < best:
			nearest = body
			best = distance
	if nearest != null:
		Paint.splash(nearest)

func _daze_stars() -> void:
	_stars = Node2D.new()
	_stars.position = Vector2(0, -27)
	_stars.scale = Vector2(1.0, 0.4)
	var spin := Node2D.new()
	_stars.add_child(spin)
	for i in 3:
		var star := Polygon2D.new()
		star.polygon = PackedVector2Array([Vector2(0, -3), Vector2(1, -1), Vector2(3, 0), Vector2(1, 1), Vector2(0, 3), Vector2(-1, 1), Vector2(-3, 0), Vector2(-1, -1)])
		star.color = Color("ffe680")
		star.position = Vector2.from_angle(TAU * i / 3.0) * 10.0
		spin.add_child(star)
	add_child(_stars)
	spin.create_tween().set_loops().tween_property(spin, "rotation", TAU, 0.6).from(0.0)

# ---------- Fidger's spin ----------

func _start_spin() -> void:
	_power = "spin"
	power_state = Power.WARN
	_power_time = SPIN_WARN_SECONDS
	_power_cooldown = SPIN_COOLDOWN
	shout("Spin? Spin. SPIN!")
	_warning = SkampKiwi.red_circle(self, Vector2.ZERO, SPIN_RADIUS)

func _step_spin(delta: float) -> void:
	match power_state:
		Power.WARN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_clear_warning()
				power_state = Power.ACTIVE
				_power_time = SPIN_SECONDS
				spinning = true
				_spin_tick = 0.0
				_cloud_wait = 0.0
				_look("fidger_spin")
				_warning = SkampKiwi.red_circle(self, Vector2.ZERO, SPIN_RADIUS)
		Power.ACTIVE:
			var target := _nearest_target()
			if target != null:
				_move_toward(target.global_position, float(definition.get("speed", 64.0)) * 0.8)
			_spin_tick -= delta
			if _spin_tick <= 0.0:
				_spin_tick = SPIN_TICK
				_hit_round(global_position, SPIN_RADIUS, int(definition.get("spin_damage", 10)))
			_cloud_wait -= delta
			if _cloud_wait <= 0.0:
				_cloud_wait = SPIN_CLOUD_SECONDS
				var cloud := SnowCloud.new()
				cloud.position = global_position
				get_parent().add_child(cloud)
			if _power_time <= 0.0:
				_fall_over()
		Power.OPEN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_end_power()

## Dizzy after the spin, he falls over: the opening.
func _fall_over() -> void:
	spinning = false
	_look("fidger")
	_open(DIZZY_SECONDS)
	_power = "dizzy"
	_sprite.rotation = -PI * 0.5
	_sprite.position = Vector2(-_sprite.texture.get_height() * 0.5, 2) if _sprite.texture != null else Vector2.ZERO
	_daze_stars()
	shout("Whoa. Floor's moving.")

## Everyone in the party within `radius` of `at` takes `damage`.
func _hit_round(at: Vector2, radius: float, damage: int) -> int:
	var hits := 0
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and (candidate as Node2D).visible and candidate.has_method("take_damage") and SnowTurtle._in_ring((candidate as Node2D).global_position, at, radius):
			candidate.take_damage(damage, global_position)
			hits += 1
	return hits

# ---------- Mr. CarrotNose's snowmen and snowballs ----------

func _raise_snowman(target: Node2D) -> void:
	_power = "snowman"
	_snowman_cooldown = SNOWMAN_COOLDOWN
	var away := (target.global_position - global_position).normalized().orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
	var at := global_position + away * 30.0
	var world := _world()
	if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(at):
		var near := world.tiled_loader.nearest_walkable_position(at)
		at = near if near.is_finite() else global_position + Vector2(0, 20)
	var snowman := Snowman.new()
	snowman.name = "Snowman"
	snowman.configure("turtle_snowman", ART % "snowman", at, "story_smokva_turtle_snowman")
	get_parent().add_child(snowman)
	snowmen.append(snowman)
	# It costs him: some health, and he shivers.
	health = maxi(1, health - int(definition.get("snowman_cost", 30)))
	_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), int(definition.get("level", 1)), health, max_health]
	_cold_left = COLD_SECONDS
	_look("carrotnose_cold")
	shout("Up you get, lad. Brrr.")
	_open(0.6, "snowman")
	_sprite.modulate = Color(0.75, 0.85, 1.0)

func _start_volley(target: Node2D) -> void:
	_power = "volley"
	_volley_cooldown = VOLLEY_COOLDOWN
	shout("Snowball fight!")
	var direction := (target.global_position - global_position).normalized()
	for i in VOLLEY:
		var angle := deg_to_rad(VOLLEY_SPREAD * (i - (VOLLEY - 1) / 2.0))
		Snowball.throw(get_parent(), global_position, direction.rotated(angle), self)
	_open(Snowball.WARN_SECONDS + VOLLEY_OPEN_SECONDS, "volley")

# ---------- Shelly's circle run ----------

func _start_run(target: Node2D) -> void:
	_power = "run"
	power_state = Power.WARN
	_power_time = RUN_WARN_SECONDS
	_power_cooldown = RUN_COOLDOWN
	_run_centre = target.global_position
	_run_angle = (global_position - _run_centre).angle()
	shout("Round and round we go!")
	_warning = SkampKiwi.red_circle(get_parent(), _run_centre, RUN_RADIUS)

func _step_run(delta: float) -> void:
	match power_state:
		Power.WARN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				power_state = Power.ACTIVE
				_power_time = RUN_SECONDS
		Power.ACTIVE:
			# Round the ring, fast; she passes over everything in her way.
			_run_angle += TAU * 1.6 * delta
			global_position = _run_centre + Vector2(cos(_run_angle) * RUN_RADIUS, sin(_run_angle) * RUN_RADIUS * 0.6)
			if _power_time <= 0.0:
				_hit_round(_run_centre, RUN_RADIUS, int(definition.get("run_damage", 30)))
				shake_hit()
				_land_from_run()
		Power.OPEN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_end_power()

## After the run she stands where she can, out of breath.
func _land_from_run() -> void:
	var world := _world()
	if world != null and world.tiled_loader != null and not world.tiled_loader.is_walkable_position(global_position):
		var near := world.tiled_loader.nearest_walkable_position(global_position)
		if near.is_finite():
			global_position = near
	_tired_left = TIRED_SECONDS
	_look("shelly_tired")
	shout("Need... a breather.")
	_open(0.8)

# ---------- hits and being beaten ----------

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if sitting or health <= 0:
		return
	super.take_damage(amount, source_position)
	if health > 0 and amount > 0:
		_hold_grudge(source_position)
	# A hit on Sandro while he reaches for a mind breaks it off.
	if health > 0 and amount > 0 and _power == "charm" and power_state == Power.WARN:
		_charm_target = null
		shout("Ow! Lost it.")
		_open(0.6)

## The party member standing where the hit came from becomes the target.
func _hold_grudge(source_position: Vector2) -> void:
	if source_position == Vector2.ZERO:
		return
	var hitter: Node2D
	var best := 40.0
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and is_instance_valid(candidate):
			var distance := (candidate as Node2D).global_position.distance_to(source_position)
			if distance < best:
				hitter = candidate
				best = distance
	if hitter == null:
		return
	if hitter != grudge or grudge_left <= 0.0:
		var who := String((hitter as RaidSoldier).soldier_name) if hitter is RaidSoldier else ""
		if _rng.randf() < 0.5 and power_state == Power.NONE:
			shout("Oi! %s!" % who if not who.is_empty() else "Oi! Right, you.")
	grudge = hitter
	grudge_left = GRUDGE_SECONDS

## Counts Pumpoo's swings between jets.
func _after_base_step(before: State) -> void:
	var swung := before == State.TELEGRAPH and state == State.RECOVER
	super._after_base_step(before)
	if swung:
		blows_since_jet += 1

## Opto's ring: pushes this Turtle away and breaks off a power still being warned of.
func knock_back(from: Vector2, distance: float) -> void:
	if sitting:
		return
	var away := global_position - from
	away = away.normalized() if away.length() > 0.5 else Vector2.RIGHT
	move_and_collide(away * distance)
	if power_state == Power.WARN and _power != "run":
		_charm_target = null
		_open(0.6)

func _clear_power() -> void:
	_clear_warning()
	_end_disguise()
	_end_refill()
	spinning = false
	_charm_target = null
	_power = ""
	power_state = Power.NONE
	if is_instance_valid(_stars):
		_stars.queue_free()
	_stars = null

func _die() -> void:
	_clear_power()
	health = 0
	sitting = true
	_cold_left = 0.0
	_tired_left = 0.0
	_look(kind())
	_sprite.rotation = 0.0
	_sprite.scale = Vector2(1.0, 0.8)
	_sprite.position = _sprite_rest() + Vector2(0, 7)
	_sprite.modulate = Color(0.82, 0.82, 0.9)
	velocity = Vector2.ZERO
	remove_from_group("damageable")
	collision_layer = 0
	collision_mask = 0
	_label.text = "%s  Lv.%d" % [_display_name(), int(definition.get("level", 1))]
	shout(String(BEATEN_LINES.get(enemy_id, "Ow. Fair.")))
	for snowman in snowmen:
		if is_instance_valid(snowman):
			snowman.melt()
	snowmen.clear()
	beaten.emit(self)

func reset_after_player_defeat() -> void:
	_clear_power()
	tank = TANK_JETS
	_cold_left = 0.0
	_tired_left = 0.0
	_rest_look()
	_sprite.rotation = 0.0
	super.reset_after_player_defeat()
	_sprite.position = _sprite_rest()

func _exit_tree() -> void:
	_clear_warning()
	for snowman in snowmen:
		if is_instance_valid(snowman):
			snowman.queue_free()

## A coloured ring on the ground, flattened like the red circles.
static func ring(parent: Node, at: Vector2, radius: float, colour: Color) -> Node2D:
	var holder := Node2D.new()
	holder.position = at
	holder.z_index = 899
	var line := Line2D.new()
	var points := PackedVector2Array()
	for i in 21:
		points.append(Vector2(cos(TAU * i / 20.0) * radius, sin(TAU * i / 20.0) * radius * 0.6))
	line.points = points
	line.width = 2.0
	line.default_color = colour
	holder.add_child(line)
	var fill := Polygon2D.new()
	points.remove_at(points.size() - 1)
	fill.polygon = points
	fill.color = Color(colour, 0.25)
	holder.add_child(fill)
	parent.add_child(holder)
	holder.create_tween().set_loops().tween_property(holder, "scale", Vector2(1.15, 1.15), 0.25).from(Vector2.ONE)
	return holder

# ---------- what the powers leave behind ----------

## Ice from Pumpoo's jet: anyone on it slides on in the way they were going
## (SmokvaWorld._slide_on_ice), Turtles too, for SECONDS.
class IcePatch extends Node2D:
	const RADIUS := 18.0
	const SECONDS := 9.0
	var left := SECONDS

	func _ready() -> void:
		add_to_group("turtle_ice")
		z_index = 2
		var fill := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 14:
			var wobble := 1.0 + 0.1 * sin(i * 2.7)
			points.append(Vector2(cos(TAU * i / 14.0) * RADIUS * wobble, sin(TAU * i / 14.0) * RADIUS * 0.6 * wobble))
		fill.polygon = points
		fill.color = Color(0.82, 0.95, 1.0, 0.7)
		add_child(fill)
		var shine := Line2D.new()
		shine.points = PackedVector2Array([Vector2(-7, -2), Vector2(-2, -4)])
		shine.width = 1.0
		shine.default_color = Color(1, 1, 1, 0.9)
		add_child(shine)

	func covers(at: Vector2) -> bool:
		return SnowTurtle._in_ring(at, global_position, RADIUS - 3.0)

	static func under(tree: SceneTree, at: Vector2) -> bool:
		for ice in tree.get_nodes_in_group("turtle_ice"):
			if ice is IcePatch and (ice as IcePatch).covers(at):
				return true
		return false

	func _physics_process(delta: float) -> void:
		left -= delta
		modulate.a = clampf(left / 1.5, 0.0, 1.0)
		if left <= 0.0:
			queue_free()

## A snow cloud from Fidger's spin. Whoever stands inside it can be picked
## out only from within SEE_IN of them.
class SnowCloud extends Node2D:
	const RADIUS := 30.0
	const SECONDS := 4.0
	const SEE_IN := 34.0
	var left := SECONDS

	func _ready() -> void:
		add_to_group("turtle_cloud")
		z_index = 980
		for i in 7:
			var puff := Polygon2D.new()
			var points := PackedVector2Array()
			for j in 10:
				points.append(Vector2.from_angle(TAU * j / 10.0) * (9.0 + (i % 3) * 2.0))
			puff.polygon = points
			puff.color = Color(0.95, 0.97, 1.0, 0.55)
			puff.position = Vector2(cos(TAU * i / 7.0) * RADIUS * 0.55, sin(TAU * i / 7.0) * RADIUS * 0.35 - 10.0)
			add_child(puff)

	func covers(at: Vector2) -> bool:
		return SnowTurtle._in_ring(at, global_position, RADIUS)

	## True when `at` is inside a cloud and `from` is too far to see into it.
	static func hides(tree: SceneTree, at: Vector2, from: Vector2) -> bool:
		if at.distance_to(from) <= SEE_IN:
			return false
		for cloud in tree.get_nodes_in_group("turtle_cloud"):
			if cloud is SnowCloud and (cloud as SnowCloud).covers(at):
				return true
		return false

	func _physics_process(delta: float) -> void:
		left -= delta
		modulate.a = clampf(left / 1.0, 0.0, 1.0)
		if left <= 0.0:
			queue_free()

## Sandro's paint on a body: it walks at PAINT_SLOW for SECONDS
## (SmokvaWorld.movement_factor).
class Paint extends Node2D:
	const SECONDS := 4.0
	const SLOW := 0.6
	var left := SECONDS

	static func splash(body: Node2D) -> void:
		var old := body.get_node_or_null("TurtlePaint")
		if old != null:
			(old as Paint).left = SECONDS
			return
		var paint := Paint.new()
		paint.name = "TurtlePaint"
		body.add_child(paint)

	static func on(body: Node) -> bool:
		return body != null and body.get_node_or_null("TurtlePaint") != null

	func _ready() -> void:
		for i in 5:
			var blob := Polygon2D.new()
			blob.polygon = PackedVector2Array([Vector2(-2, -1), Vector2(0, -2), Vector2(2, -1), Vector2(1, 1), Vector2(-1, 1)])
			blob.color = Color(0.2, 0.75, 0.7) if i % 2 == 0 else Color(0.95, 0.5, 0.75)
			blob.position = Vector2(-6 + i * 3, -24 + (i % 3) * 6)
			blob.z_index = 1
			add_child(blob)

	func _physics_process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()

## One snowball: a red line along its way for WARN_SECONDS, then the ball flies
## along it at SPEED and pushes whoever it meets SNOWBALL_PUSH, Turtles
## included. It hurts nobody.
class Snowball extends Node2D:
	const WARN_SECONDS := 0.6
	const SPEED := 230.0
	var direction := Vector2.RIGHT
	var travelled := 0.0
	var thrower: Node2D
	var _wait := WARN_SECONDS
	var _line: Line2D
	var _ball: Polygon2D
	var _pushed: Array = []

	static func throw(parent: Node, from: Vector2, towards: Vector2, by: Node2D) -> Snowball:
		var ball := Snowball.new()
		ball.position = from + Vector2(0, -8)
		ball.direction = towards.normalized()
		ball.thrower = by
		parent.add_child(ball)
		return ball

	func _ready() -> void:
		add_to_group("turtle_snowball")
		z_index = 899
		_line = Line2D.new()
		_line.width = 4.0
		_line.default_color = Color(1.0, 0.25, 0.25, 0.35)
		_line.points = PackedVector2Array([Vector2.ZERO, direction * SnowTurtle.SNOWBALL_RANGE])
		add_child(_line)

	func _physics_process(delta: float) -> void:
		if _wait > 0.0:
			_wait -= delta
			if _wait <= 0.0:
				_line.queue_free()
				_ball = Polygon2D.new()
				var points := PackedVector2Array()
				for i in 8:
					points.append(Vector2.from_angle(TAU * i / 8.0) * 3.0)
				_ball.polygon = points
				_ball.color = Color(0.97, 0.98, 1.0)
				add_child(_ball)
			return
		var step := SPEED * delta
		travelled += step
		_ball.position += direction * step
		var at := global_position + _ball.position + Vector2(0, 8)
		var bodies: Array = get_tree().get_nodes_in_group("party_target") + get_tree().get_nodes_in_group("snow_turtle")
		for body in bodies:
			if body == thrower or body in _pushed or not body is Node2D or not (body as Node2D).visible:
				continue
			if body is SnowTurtle and (body as SnowTurtle).sitting:
				continue
			if (body as Node2D).global_position.distance_to(at) <= 10.0:
				_pushed.append(body)
				SnowTurtle.push(body as Node2D, direction, SnowTurtle.SNOWBALL_PUSH)
		if travelled >= SnowTurtle.SNOWBALL_RANGE:
			queue_free()

## A snowman Mr. CarrotNose raises. It stands where it was raised and throws a
## snowball at the nearest of the party every SNOWMAN_THROW_SECONDS. It can be
## knocked down like anyone else.
class Snowman extends Enemy:
	var _throw_wait := 1.2

	func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
		super.configure(kind, texture_path, position_in_world, stable_id)
		relentless = true
		hold_ground = true
		add_to_group("turtle_snowman")

	func _physics_process(delta: float) -> void:
		if health <= 0:
			return
		z_index = 100 + int(global_position.y)
		velocity = Vector2.ZERO
		_throw_wait -= delta
		if _throw_wait > 0.0:
			return
		_throw_wait = SnowTurtle.SNOWMAN_THROW_SECONDS
		var target := _nearest_party_target()
		if target != null and global_position.distance_to(target.global_position) <= SnowTurtle.SNOWBALL_RANGE:
			SnowTurtle.Snowball.throw(get_parent(), global_position, target.global_position - global_position, self)

	func _die() -> void:
		melt()

	func melt() -> void:
		health = 0
		remove_from_group("damageable")
		collision_layer = 0
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2(1.3, 0.1), 0.4)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.4)
		tween.tween_callback(queue_free)
