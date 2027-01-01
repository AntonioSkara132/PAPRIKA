class_name SmokvaBrawler
extends Enemy

## The hackers who fight at Smokva: the three Purple Parrots and Donat in his
## duel with the player. Each has a power, and every power is shown before it
## hits and can be avoided:
##
## - Puffa (parrot_puffa) puffs up and a line shows where he will dash. He
##   charges straight along it; stepping off the line dodges him, and if he
##   runs into a wall or the yard's furniture he is dazed for DAZE_SECONDS.
## - Ruff (parrot_ruff), once he is down to half health, vanishes in a puff of
##   smoke and comes back as two: himself and a decoy without the purple
##   feather. The decoy fights too but pops after one hit.
## - Luster (parrot_luster), the leader, makes the candles on his chandelier
##   glow, then lets out a ring of eight light bolts that spirals outward
##   (scripts/actors/spiral_bolt.gd). Walls and furniture stop the bolts.
## - Donat (donat_duel) has no other attack than his slash: a red half circle
##   in front of him warns of it, then the blade sweeps across it and hits
##   whoever is still inside (scripts/actors/slash_arc.gd). Getting behind him
##   or out of reach dodges it. He does not go down in the duel; the world ends
##   the duel before that. He also glitches (GameData.GLITCH), paying from his
##   own glitch meter, which refills over time:
##   - Dash: when the player stays farther than DONAT_DASH_FROM for
##     DONAT_DASH_AFTER_SECONDS, a thin cyan line shows for
##     DONAT_DASH_WARN_SECONDS where he will dash, then he dashes along it,
##     leaving cyan afterimages and taking no damage, and ends in a slash with
##     the short SECOND_SLASH_WARN_SECONDS warning. Stepping off the line, or
##     out of the half circle at its end, dodges it.
##   - Evade: a hit that would land is cancelled DONAT_EVADE_CHANCE of the
##     time when his meter has evade_cost; for evade_seconds he phases
##     (GlitchFx.phase) and no hit lands. At most once per DONAT_EVADE_PAUSE,
##     so the meter and the pause keep the duel winnable.
##
## They do not simply walk at the player. Between attacks each keeps to the
## distance that suits him:
##
## - Luster backs away and circles at LUSTER_DISTANCE, throwing single aimed
##   bolts.
## - Puffa backs off and sidesteps at PUFFA_DISTANCE until his dash is ready,
##   and backs straight off after each close attack to line it up.
## - When furniture stands between either of them and the target, he walks
##   round it towards the target instead. Anyone who comes within reach of
##   them is hit back up close.
## - Ruff works round to the side or back of whoever he fights before he
##   strikes. After the split he and the decoy come from opposite sides.
## - Donat circles just outside his reach, steps in to slash and steps out
##   again. Sometimes the slash is a feint: the half circle flickers out and
##   no blade comes.
##
## The Parrots' close attacks are a quick jab or, now and then, a slow heavy
## blow (HEAVY_WARN_SECONDS of red wind-up) that leaves them open afterwards.
## In the fight with the Parrots, smokva_world.gd sends one Parrot at a time
## at the player and the other two at Donat. A Parrot with no one to attack
## (`pressing` false, while Donat is down) circles the player at
## WAIT_DISTANCE. When hurt, each fights harder: Puffa below half health dashes twice
## in a row, Luster's spiral turns both ways at once, and Donat below
## DONAT_FURY_SHARE of his health stops feinting and slashes twice. When his
## meter has combo_cost, the double slash is a combo instead: combo_hits
## slashes, each after its own SECOND_SLASH_WARN_SECONDS warning, slash i
## (from 0) doing 1 + combo_growth * i times his damage.

signal decoy_made(decoy: SmokvaBrawler)
## Ruff's chain caught `target` (chain_hook). Ambar sends Puffa's dash at it.
signal chain_hooked(target: Node2D)

enum Power { NONE, WARN, ACTIVE, DAZED, OPEN }

const DASH_WARN_SECONDS := 0.6
## The warning before Puffa's second dash, when he dashes twice.
const SECOND_DASH_WARN_SECONDS := 0.4
const DASH_SPEED := 280.0
const DASH_LENGTH := 170.0
const DASH_COOLDOWN := 4.5
const DAZE_SECONDS := 1.5
const BOLT_WARN_SECONDS := 0.7
const BOLT_COUNT := 8
const BOLT_RANGE := 170.0
const BOLT_COOLDOWN := 6.0
## Luster's copied rings (glitch_rings): seconds between rings, and how long
## the pink flash shows before each copy.
const GLITCH_RING_DELAY := 0.55
const GLITCH_RING_WARN := 0.3
const SLASH_WARN_SECONDS := 0.4
## The warning before Donat's second slash, when he slashes twice.
const SECOND_SLASH_WARN_SECONDS := 0.25
## After a slash Donat stays open this long: the moment to hit him.
const SLASH_OPEN_SECONDS := 0.6
const DECOY_SPREAD := 28.0
const LABEL_HEIGHT := -46.0
## What stops Puffa's dash and Luster's bolts: walls and the yard's furniture.
const DASH_BLOCKERS := 1 | 16
## Ruff's chain hook (chain_hook, set on Ambar). A grey line shows for
## HOOK_WARN_SECONDS where he will throw; the first fighter of the other side
## within HOOK_WIDTH of it, up to HOOK_RANGE away, is caught and cannot walk
## for HOOK_HOLD_SECONDS (held). Hitting Ruff breaks the chain.
const HOOK_RANGE := 150.0
const HOOK_WIDTH := 12.0
const HOOK_WARN_SECONDS := 0.5
const HOOK_HOLD_SECONDS := 1.4
const HOOK_COOLDOWN := 6.5
## How far Ruff backs off from the nearest fighter when his chain is ready.
const HOOK_BACK_OFF := 80.0
## The nearest a fighter can be to be thrown at.
const HOOK_MIN := 40.0
const HOOK_DAMAGE_SHARE := 0.4
const CHAIN_COLOR := Color("9aa3ad")
## Puffa's glitch (dash_echo, set on Ambar): a pink afterimage runs his last
## dash line again ECHO_WARN_SECONDS after it, for ECHO_DAMAGE_SHARE of the
## dash's damage, to whoever stands on the line then.
const ECHO_WARN_SECONDS := 0.4
const ECHO_DAMAGE_SHARE := 0.75
const ECHO_COLOR := Color(1.0, 0.6, 0.95)
## Groups for the lines, chains and afterimages a brawler leaves on the map,
## so a world can clear them when a fight ends.
const FX_GROUP := "brawler_fx"

## Distances each fighter keeps between attacks.
const LUSTER_DISTANCE := 100.0
## How far down from the tower top Luster throws his ring while perched.
const PERCH_REACH := 170.0
const PERCH_Z := 1500
const PUFFA_DISTANCE := 95.0
## How long Puffa backs off after a close attack, to line up his dash.
const PUFFA_BACK_OFF_SECONDS := 0.9
## Within its reach plus this, a fighter that keeps its distance fights back
## up close instead.
const CAUGHT_MARGIN := 10.0
## How far to the side of his target Ruff gets before he strikes.
const RUFF_FLANK := 30.0
## After this long trying to get round, Ruff comes straight in.
const RUFF_FLANK_SECONDS := 3.0
## How far outside his reach Donat circles.
const DONAT_CIRCLE := 14.0
## How long Donat backs off after a slash or a feint.
const STEP_OUT_SECONDS := 0.45
const FEINT_CHANCE := 0.3
## How long a feint shows before it flickers out.
const FEINT_SECONDS := 0.3
## Below this share of his health Donat stops feinting and slashes twice.
const DONAT_FURY_SHARE := 0.8
## Donat dashes at a player who stays farther away than this for
## DONAT_DASH_AFTER_SECONDS, as an archer does.
const DONAT_DASH_FROM := 90.0
const DONAT_DASH_AFTER_SECONDS := 0.5
## The cyan line before his dash shows for less time than Puffa's red one.
const DONAT_DASH_WARN_SECONDS := 0.35
## The duel's dash reaches farther than GLITCH.dash_distance (the ally's
## dash, which closes walking gaps): the player keeps away at bow range, and a
## dash that ends short of his reach would show nothing. Puffa's is longer still.
const DONAT_DASH_LENGTH := 140.0
const DONAT_DASH_COOLDOWN := 3.5
const DONAT_EVADE_CHANCE := 0.33
const DONAT_EVADE_PAUSE := 2.0
## Every DONAT_EVADE_BARK_EVERY-th evade he says one of these.
const DONAT_EVADE_BARKS := ["Too slow.", "Missed.", "Lag much?", "Nope."]
const DONAT_EVADE_BARK_EVERY := 2
## Seconds between the cyan copies Donat leaves along his dash.
const AFTERIMAGE_SECONDS := 0.03
## Where a Parrot whose turn it is not circles.
const WAIT_DISTANCE := 90.0

const HEAVY_CHANCE := 0.35
const HEAVY_WARN_SECONDS := 0.6
const HEAVY_DAMAGE_SHARE := 1.5
## How long a Parrot stays open after a heavy blow.
const HEAVY_OPEN_SECONDS := 0.9
const AIMED_BOLT_COOLDOWN := 1.8
const AIMED_BOLT_SPEED := 150.0
const AIMED_BOLT_RANGE := 180.0

var power_state := Power.NONE
var _power_time := 0.0
var _power_cooldown := 2.5
var _dash_direction := Vector2.ZERO
var _dash_left := 0.0
var _dash_hit := false
var _warning: Node2D
var _stars: Node2D
var _bolt_turn := 1.0
## Luster's Glitching, learned after Smokva (Ambar sets LUSTER_GLITCH_RINGS): after each
## ring he copies the motion and lets out this many more rings, one every
## GLITCH_RING_DELAY, each turned half a step so its gaps fall where the last
## ring's bolts flew. Below half health he makes one copy more. Before a copy
## the chandelier flashes pink. 0 keeps the Smokva Luster.
var glitch_rings := 0
## Ambar: Luster up on the watch tower (set_perched). He does not move, his
## bolts fly over walls down into the street, and he throws his ring at anyone
## within PERCH_REACH. Nobody can walk up to him there; the world lets arrows
## that reach the tower top hit him.
var perched := false
var _perch_mask := 0
## Ambar: Ruff throws his chain (HOOK_*), Puffa's dashes are echoed
## (ECHO_*), and Ruff's decoy has this much health instead of popping after
## one hit (0 keeps the one-hit decoy).
var chain_hook := false
var dash_echo := false
var decoy_health := 0
var _sturdy_decoy := false
var _hook_target: Node2D
var _hook_chain: Line2D
var _dash_from := Vector2.ZERO
## Whom Puffa goes for while Ruff's chain holds them (charge_hooked).
var _charge_target: Node2D
var _slash_left_first := true
## Ruff splits only once.
var split_done := false
var is_decoy := false
var decoy: SmokvaBrawler
## For a decoy: the real Ruff, whose other side it takes.
var original: SmokvaBrawler
## False while another Parrot has the turn: this one circles and waits.
var pressing := true
## 1 or -1: which way round the target this fighter circles.
var _orbit := 1.0
var _orbit_flip := 2.0
## 1 or -1: which side of the target Ruff goes for.
var flank_side := 1.0
var _flank_time := 0.0
var _heavy := false
var _base_damage := 0
var _aimed_cooldown := 1.0
var _step_in_wait := 1.0
var _stepping_in := false
var _step_out := 0.0
var _feint := false
var _second_slash := false
var _second_dash := false
var _shout: Label
## Donat's glitching in the duel (see the header).
var glitch_meter: float = float(GameData.GLITCH["meter_max"])
## True from his dash warning until the dash ends.
var _glitch_dash := false
## True for the slash that ends a dash: it has no second slash or combo after it.
var _dash_slash := false
var _glitch_dash_cooldown := 0.0
## How long the player has stayed farther than DONAT_DASH_FROM.
var _far_time := 0.0
var _afterimage_wait := 0.0
var _evade_left := 0.0
var _evade_pause := 0.0
var _evade_count := 0
## Slashes still to come after the current one in a double slash or combo,
## whether the series is a combo, and which slash of it this is (from 0).
var _followups := 0
var _combo := false
var _slash_index := 0

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	is_decoy = kind == "parrot_ruff_decoy"
	_base_damage = int(definition.get("damage", 20))
	_orbit = 1.0 if _rng.randf() < 0.5 else -1.0
	flank_side = 1.0 if _rng.randf() < 0.5 else -1.0
	if kind == "parrot_puffa":
		# His dash is what he is for; it is ready soon after the fight starts.
		_power_cooldown = 1.2
	# The hacker sprites are 36 pixels tall; the name goes above the hat.
	_label.position.y = LABEL_HEIGHT

func _physics_process(delta: float) -> void:
	if health <= 0 or _defeated:
		return
	_power_cooldown = maxf(0.0, _power_cooldown - delta)
	_aimed_cooldown = maxf(0.0, _aimed_cooldown - delta)
	if perched:
		_step_perched(delta)
		return
	if enemy_id == "donat_duel":
		# The slash is Donat's only attack; the ordinary strike never comes round.
		_attack_cooldown = 1.0
		_tick_glitch(delta)
	if power_state != Power.NONE:
		_power_time -= delta
		_step_power(delta)
		z_index = 100 + int(global_position.y)
		return
	var before := state
	if state not in [State.TELEGRAPH, State.RECOVER, State.PHASE_WARNING]:
		var target := _nearest_target()
		if target != null and pressing and enemy_id != "donat_duel" and _try_power(target):
			z_index = 100 + int(global_position.y)
			return
		if target != null and _move_between_attacks(target, delta):
			z_index = 100 + int(global_position.y)
			return
	super._physics_process(delta)
	_after_base_step(before)

## Puts Luster up on the tower top at `at`, or back down where he can be
## walked up to. Up there walls neither stop him nor his bolts.
func set_perched(on: bool, at: Vector2) -> void:
	if on == perched:
		global_position = at
		return
	_clear_warning()
	power_state = Power.NONE
	state = State.CHASE
	velocity = Vector2.ZERO
	global_position = at
	perched = on
	if on:
		_perch_mask = collision_mask
		collision_mask = 0
	else:
		collision_mask = _perch_mask
	# Up on the cap he is drawn over the tower and the houses in front of it.
	z_index = PERCH_Z if on else 100 + int(global_position.y)

func _step_perched(delta: float) -> void:
	velocity = Vector2.ZERO
	if power_state != Power.NONE:
		_power_time -= delta
		_step_power(delta)
		return
	var target := _nearest_target()
	if target == null:
		return
	var distance := global_position.distance_to(target.global_position)
	if _power_cooldown <= 0.0 and distance < PERCH_REACH:
		_start_bolt_warning()
	else:
		_fire_aimed_bolt(target, distance)

## A bolt fired from the tower top flies over the tower and the houses.
func _perch_shot(shot: Projectile) -> void:
	if perched:
		shot.collision_mask &= ~(ArenaTeams.WALLS | DASH_BLOCKERS)

## Starts this fighter's power at `target` when it is ready and in range.
func _try_power(target: Node2D) -> bool:
	var distance := global_position.distance_to(target.global_position)
	match enemy_id:
		"parrot_puffa":
			if _charge_ready():
				return true
			if _power_cooldown <= 0.0 and distance > 44.0 and distance < 150.0 and _clear_line(target.global_position):
				_second_dash = false
				_start_dash_warning(target, DASH_WARN_SECONDS)
				return true
		"parrot_luster":
			if _power_cooldown <= 0.0 and distance < 140.0:
				_start_bolt_warning()
				return true
		"parrot_ruff":
			if chain_hook and _power_cooldown <= 0.0:
				var mark := _hook_mark()
				if mark != null:
					_start_hook_warning(mark)
					return true
		"donat_duel":
			if distance <= _attack_reach():
				if _power_cooldown <= 0.0:
					_start_slash_warning(target)
				else:
					velocity = Vector2.ZERO
				return true
	return false

# ---------- Moving between attacks ----------

## Moves this fighter the way that suits it while it is not attacking. False
## means it wants to close in and strike, which the ordinary chase does.
func _move_between_attacks(target: Node2D, delta: float) -> bool:
	var distance := global_position.distance_to(target.global_position)
	_orbit_flip -= delta
	if _orbit_flip <= 0.0:
		_orbit = -_orbit
		_orbit_flip = _rng.randf_range(1.5, 3.5)
	var handled := false
	# Whoever comes within reach gets hit back, whatever the plan was.
	var caught := distance <= _attack_reach() + CAUGHT_MARGIN
	if not pressing:
		handled = not caught
		if handled:
			_circle(target, WAIT_DISTANCE, 0.7, delta)
	else:
		match enemy_id:
			"parrot_luster", "parrot_puffa":
				handled = not caught
				if enemy_id == "parrot_puffa" and _step_out > 0.0:
					# After a jab he backs straight off to line up his dash.
					_step_out -= delta
					_circle(target, PUFFA_DISTANCE, 1.0, delta)
					_tick(delta, distance)
					return true
				if handled:
					var clear := _clear_line(target.global_position)
					if not clear:
						# Furniture in the way: round it, towards the target.
						_move_toward(target.global_position, float(definition.get("speed", 50.0)))
					elif enemy_id == "parrot_luster":
						_fire_aimed_bolt(target, distance)
						_circle(target, LUSTER_DISTANCE, 0.85, delta)
					else:
						# He backs off and sidesteps until his dash is ready.
						_circle(target, PUFFA_DISTANCE, 0.8, delta)
			"parrot_ruff", "parrot_ruff_decoy":
				if chain_hook and _power_cooldown <= 0.0:
					# Chain ready and nobody far enough to throw at: he backs
					# off to make room for the throw.
					_circle(target, HOOK_BACK_OFF, 1.0, delta)
					handled = true
				else:
					handled = _flank(target, distance, delta)
			"donat_duel":
				handled = _duel_footwork(target, distance, delta)
	if handled:
		_tick(delta, distance)
	return handled

## What the ordinary enemy step counts down and shows, for steps this fighter
## takes on its own.
func _tick(delta: float, distance: float) -> void:
	_state_time = maxf(0.0, _state_time - delta)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_ground_repath_timer = maxf(0.0, _ground_repath_timer - delta)
	_label.visible = distance < 92.0 or health < max_health
	spawn_position = global_position
	state = State.CHASE

## Moves round `target`, closing in or backing off towards `want` from it.
## Goes the other way round when a wall, furniture or the edge of the
## walkable ground is in the way, and walks at the target when both ways are
## blocked: cornered, it comes out fighting.
func _circle(target: Node2D, want: float, speed_share: float, delta: float) -> void:
	var away := global_position - target.global_position
	var distance := away.length()
	var outward := away / distance if distance > 0.01 else Vector2.RIGHT
	var radial := clampf((want - distance) / 24.0, -1.0, 1.0)
	var round_share := 1.0 - absf(radial) * 0.6
	var direction := (outward * radial + outward.orthogonal() * _orbit * round_share).normalized()
	var speed := float(definition.get("speed", 50.0)) * speed_share
	var world := get_parent().get_parent() as GameWorld
	if world != null:
		speed *= world.movement_factor(global_position, self)
		var ground := world.tiled_loader
		# Off the walk grid already (at its edge), any step is allowed.
		if ground != null and ground.is_walkable_position(global_position) and not ground.is_walkable_position(global_position + direction * 8.0):
			var other := (outward * radial - outward.orthogonal() * _orbit * round_share).normalized()
			if ground.is_walkable_position(global_position + other * 8.0):
				_turn_round()
				direction = other
			else:
				_move_toward(target.global_position, speed)
				return
	velocity = direction * speed
	var start := global_position
	move_and_slide()
	if get_slide_collision_count() > 0 and global_position.distance_to(start) < speed * delta * 0.5:
		_turn_round()

func _turn_round() -> void:
	_orbit = -_orbit
	_orbit_flip = _rng.randf_range(1.5, 3.5)

## Which way `target` looks; a target that does not say is taken to face this fighter.
func _target_facing(target: Node2D) -> Vector2:
	var looking = target.get("facing")
	if looking is Vector2 and looking != Vector2.ZERO:
		return (looking as Vector2).normalized()
	return (global_position - target.global_position).normalized()

## Ruff gets to the side or back of his target before he strikes. False once
## he is there, or once he has tried for RUFF_FLANK_SECONDS.
func _flank(target: Node2D, distance: float, delta: float) -> bool:
	_flank_time += delta
	if _flank_time >= RUFF_FLANK_SECONDS:
		return false
	var looking := _target_facing(target)
	var side := flank_side
	if is_decoy and is_instance_valid(original):
		side = -original.flank_side
	var spot := target.global_position + looking.orthogonal() * side * RUFF_FLANK - looking * 6.0
	var from_side := (global_position - target.global_position).normalized().dot(looking) < 0.35
	if (distance <= _attack_reach() + 6.0 and from_side) or global_position.distance_to(spot) < 8.0:
		return false
	_move_toward(spot, float(definition.get("speed", 50.0)))
	return true

## Donat circles just outside his reach, then steps in and slashes, then backs
## off. Someone who walks into his reach gets slashed straight away.
func _duel_footwork(target: Node2D, distance: float, delta: float) -> bool:
	var reach := _attack_reach()
	_far_time = _far_time + delta if distance > DONAT_DASH_FROM else 0.0
	if _step_out > 0.0:
		_step_out -= delta
		_circle(target, reach + DONAT_CIRCLE + 20.0, 1.0, delta)
		return true
	if _far_time >= DONAT_DASH_AFTER_SECONDS and _glitch_dash_cooldown <= 0.0 and glitch_meter >= float(GameData.GLITCH["dash_cost"]) and _clear_line(target.global_position):
		_start_glitch_dash_warning(target)
		return true
	if distance <= reach and (_stepping_in or distance <= reach - 4.0) and _power_cooldown <= 0.0:
		_stepping_in = false
		_step_in_wait = _rng.randf_range(0.6, 1.4)
		_start_slash_warning(target, not _furious() and _rng.randf() < FEINT_CHANCE)
		return true
	if _stepping_in:
		_move_toward(target.global_position, float(definition.get("speed", 62.0)) * 1.6)
		return true
	_step_in_wait -= delta
	if _step_in_wait <= 0.0 and _power_cooldown <= 0.0:
		_stepping_in = true
	_circle(target, reach + DONAT_CIRCLE, 0.9, delta)
	return true

func _furious() -> bool:
	return health <= int(max_health * DONAT_FURY_SHARE)

## Luster's single aimed bolt, thrown while he keeps his distance.
func _fire_aimed_bolt(target: Node2D, distance: float) -> void:
	if _aimed_cooldown > 0.0 or distance < 50.0 or distance > AIMED_BOLT_RANGE - 10.0:
		return
	_aimed_cooldown = AIMED_BOLT_COOLDOWN
	var bolt := Projectile.new()
	get_parent().add_child(bolt)
	var origin := global_position + Vector2(0, -12)
	bolt.configure(origin, (target.global_position + Vector2(0, -3) - origin).normalized(), int(definition.get("bolt_damage", 14)), AIMED_BOLT_SPEED, AIMED_BOLT_RANGE, false)
	bolt.collision_mask |= DASH_BLOCKERS
	_perch_shot(bolt)
	for child in bolt.get_children():
		if child is Polygon2D:
			child.color = Color(1.0, 0.92, 0.55)

## Picks a jab or a heavy blow when the ordinary step starts a close attack,
## and leaves a heavy blow's opening after it lands.
func _after_base_step(before: State) -> void:
	if before != State.TELEGRAPH and state == State.TELEGRAPH:
		_heavy = _rng.randf() < HEAVY_CHANCE
		definition["damage"] = int(round(_base_damage * HEAVY_DAMAGE_SHARE)) if _heavy else _base_damage
		if _heavy:
			_state_time = HEAVY_WARN_SECONDS
			_sprite.modulate = Color(1.0, 0.12, 0.12)
			create_tween().tween_property(_sprite, "scale", Vector2(1.12, 1.06), HEAVY_WARN_SECONDS * 0.9)
	elif before == State.TELEGRAPH and state == State.RECOVER:
		if _heavy:
			_state_time = HEAVY_OPEN_SECONDS
			_sprite.scale = Vector2.ONE
		_heavy = false
		definition["damage"] = _base_damage
		_flank_time = 0.0
		if enemy_id == "parrot_ruff":
			flank_side = -flank_side
		elif enemy_id == "parrot_puffa":
			_step_out = PUFFA_BACK_OFF_SECONDS

## A few words over this fighter's head that float up and fade.
func shout(text: String) -> void:
	if is_instance_valid(_shout):
		_shout.queue_free()
	_shout = Label.new()
	_shout.text = text
	_shout.position = Vector2(-50, LABEL_HEIGHT - 12)
	_shout.size = Vector2(100, 14)
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shout.add_theme_font_size_override("font_size", 8)
	_shout.add_theme_color_override("font_color", Color("ffe680"))
	_shout.add_theme_color_override("font_shadow_color", Color("1c1730"))
	_shout.add_theme_constant_override("shadow_offset_x", 1)
	_shout.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_shout)
	var tween := _shout.create_tween()
	tween.tween_property(_shout, "position:y", LABEL_HEIGHT - 22, 1.4)
	tween.parallel().tween_property(_shout, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tween.tween_callback(_shout.queue_free)

# ---------- Powers ----------

func _step_power(delta: float) -> void:
	match power_state:
		Power.WARN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_release_power()
		Power.ACTIVE:
			if is_instance_valid(_hook_chain):
				_step_hook()
			elif _glitch_dash:
				_step_glitch_dash(delta)
			else:
				_step_dash(delta)
		Power.DAZED, Power.OPEN:
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_end_power()

func _release_power() -> void:
	match enemy_id:
		"parrot_puffa":
			_clear_warning()
			power_state = Power.ACTIVE
			_dash_left = DASH_LENGTH
			_dash_hit = false
			_dash_from = global_position
		"parrot_ruff":
			_clear_warning()
			_throw_hook()
		"parrot_luster":
			_clear_warning()
			_fire_bolts()
			power_state = Power.OPEN
			_power_time = 0.45
		"donat_duel":
			if _glitch_dash:
				_release_glitch_dash()
				return
			if _feint:
				_end_feint()
				return
			_clear_warning()
			_slash()
			var target := _nearest_target()
			if _furious() and not _second_slash and not _dash_slash and target != null:
				_second_slash = true
				_slash_index = 0
				var combo_cost := float(GameData.GLITCH["combo_cost"])
				_combo = glitch_meter >= combo_cost
				if _combo:
					glitch_meter -= combo_cost
					_followups = int(GameData.GLITCH["combo_hits"]) - 1
				else:
					_followups = 1
			if _followups > 0 and target != null:
				# Each next slash comes from the other side, with a shorter warning.
				_followups -= 1
				_slash_index += 1
				_start_slash_warning(target, false, SECOND_SLASH_WARN_SECONDS)
				return
			_end_slash_series()
			power_state = Power.OPEN
			_power_time = SLASH_OPEN_SECONDS

func _end_power() -> void:
	power_state = Power.NONE
	state = State.CHASE
	_sprite.scale = Vector2.ONE
	_sprite.modulate = _base_modulate()
	if is_instance_valid(_stars):
		_stars.queue_free()
	_stars = null
	if enemy_id == "donat_duel":
		_step_out = STEP_OUT_SECONDS

func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null

## True when no wall or furniture stands between this fighter and `point`.
func _clear_line(point: Vector2) -> bool:
	return _blocked_at(point).is_empty()

## Where the first wall or piece of furniture on the way to `point` is, as
## seen by Puffa's body, which is wider than a ray: three rays, at his middle
## and at both sides.
func _blocked_at(point: Vector2) -> Dictionary:
	var side := (point - global_position).normalized().orthogonal() * 5.0
	var nearest := {}
	for offset in [Vector2.ZERO, side, -side]:
		var ray := PhysicsRayQueryParameters2D.create(global_position + offset + Vector2(0, -3), point + offset + Vector2(0, -3), DASH_BLOCKERS, [get_rid()])
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and (nearest.is_empty() or global_position.distance_to(hit["position"]) < global_position.distance_to(nearest["position"])):
			nearest = hit
	return nearest

## Adds Puffa's dash to Enemy.seconds_until_hit: while it is being warned of,
## or under way, it is a hit on whoever stands on its line.
func seconds_until_hit(target: Node2D) -> float:
	var close := super.seconds_until_hit(target)
	if enemy_id != "parrot_puffa" or power_state not in [Power.WARN, Power.ACTIVE] or _dash_direction == Vector2.ZERO:
		return close
	var offset := target.global_position - global_position
	var along := offset.dot(_dash_direction)
	var reach := DASH_LENGTH if power_state == Power.WARN else _dash_left
	if along < 0.0 or along > reach + 8.0 or absf(offset.dot(_dash_direction.orthogonal())) > 12.0:
		return close
	var travel := along / DASH_SPEED
	return minf(close, (_power_time + travel) if power_state == Power.WARN else travel)

# ---------- Puffa's dash ----------

func _start_dash_warning(target: Node2D, warn_seconds: float) -> void:
	power_state = Power.WARN
	_power_time = warn_seconds
	_power_cooldown = DASH_COOLDOWN
	_dash_direction = (target.global_position - global_position).normalized()
	var end := global_position + _dash_direction * DASH_LENGTH
	var wall := _blocked_at(end)
	if not wall.is_empty():
		end = global_position + _dash_direction * global_position.distance_to(Vector2(wall["position"]) + Vector2(0, 3))
	var line := Line2D.new()
	line.width = 6.0
	line.default_color = Color(1.0, 0.25, 0.25, 0.35)
	line.points = PackedVector2Array([global_position + Vector2(0, -3), end + Vector2(0, -3)])
	line.z_index = 899
	line.add_to_group(FX_GROUP)
	get_parent().add_child(line)
	_warning = line
	# He puffs up before he goes.
	create_tween().tween_property(_sprite, "scale", Vector2(1.15, 1.08), warn_seconds * 0.8)

func _step_dash(delta: float) -> void:
	var step := minf(DASH_SPEED * delta, _dash_left)
	_dash_left -= step
	var collision := move_and_collide(_dash_direction * step)
	if collision != null:
		var body := collision.get_collider()
		if body is Node and (body as Node).is_in_group("party_target") and body.has_method("take_damage"):
			if not _dash_hit:
				_dash_hit = true
				body.take_damage(int(definition.get("dash_damage", definition.get("damage", 24))), global_position)
			_finish_dash(0.4)
		else:
			_daze()
		return
	if _dash_left <= 0.0:
		_finish_dash(0.4)

func _finish_dash(rest: float) -> void:
	_sprite.scale = Vector2.ONE
	_echo_dash()
	# Below half health he turns and goes again at once.
	if health <= max_health / 2 and not _second_dash:
		var target := _nearest_target()
		if target != null and global_position.distance_to(target.global_position) > 30.0 and _clear_line(target.global_position):
			_second_dash = true
			_start_dash_warning(target, SECOND_DASH_WARN_SECONDS)
			return
	power_state = Power.OPEN
	_power_time = rest

func _daze() -> void:
	if enemy_id == "parrot_puffa":
		_echo_dash()
	power_state = Power.DAZED
	_power_time = DAZE_SECONDS
	_sprite.scale = Vector2.ONE
	_sprite.modulate = Color(0.7, 0.72, 0.9)
	# Three little stars circle over his head.
	_stars = Node2D.new()
	# Round his head, below the name.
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
	shake_hit()

func shake_hit() -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	if world != null and world.has_method("shake_camera"):
		world.shake_camera(0.2, 2.0)

func dazed() -> bool:
	return power_state == Power.DAZED

# ---------- Ruff's decoy ----------

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if enemy_id == "donat_duel" and _glitch_evades(amount):
		return
	if is_decoy and not _sturdy_decoy:
		if health > 0 and amount > 0:
			health = 0
			_pop()
		return
	super.take_damage(amount, source_position)
	if is_instance_valid(_hook_chain) and amount > 0:
		# A hit on Ruff breaks his hold.
		_release_hook()
		power_state = Power.OPEN
		_power_time = 0.6
		shout("My chain!")
	if enemy_id == "parrot_ruff" and not split_done and health > 0 and health <= max_health / 2:
		split_done = true
		# The hit that splits him is often an arrow, whose body_entered signal
		# runs while the physics server is still working through collisions;
		# adding the decoy's body then fails with "Can't change this state
		# while flushing queries". Deferred, the split runs once that is done.
		_split.call_deferred()

func _split() -> void:
	if health <= 0 or is_queued_for_deletion() or not is_inside_tree():
		return
	var world := get_parent().get_parent() as GameWorld
	var spots := [global_position + Vector2(-DECOY_SPREAD, 0), global_position + Vector2(DECOY_SPREAD, 0)]
	if world != null and world.tiled_loader != null:
		for i in spots.size():
			var spot: Vector2 = world.tiled_loader.nearest_walkable_position(spots[i])
			if spot.is_finite():
				spots[i] = spot
	if randf() < 0.5:
		spots.reverse()
	_smoke(global_position)
	decoy = SmokvaBrawler.new()
	decoy.name = persistent_id + "_decoy"
	decoy.configure("parrot_ruff_decoy", "res://assets/art/smokva/hackers/fur_ruff.png", spots[1], persistent_id + "_decoy")
	decoy.relentless = true
	decoy.original = self
	decoy.pressing = pressing
	get_parent().add_child(decoy)
	if decoy_health > 0:
		decoy._sturdy_decoy = true
		decoy.max_health = decoy_health
		decoy.health = decoy_health
	# Same name and the same health on the label: only the feather tells them apart.
	decoy._label.text = _label.text
	decoy._label.visible = true
	global_position = spots[0]
	velocity = Vector2.ZERO
	state = State.RECOVER
	_state_time = 0.4
	_flank_time = 0.0
	decoy_made.emit(decoy)

func _pop() -> void:
	_smoke(global_position)
	remove_from_group("damageable")
	queue_free()

func _smoke(at: Vector2) -> void:
	for i in 6:
		var puff := Polygon2D.new()
		var points := PackedVector2Array()
		for j in 8:
			points.append(Vector2.from_angle(TAU * j / 8.0) * 5.0)
		puff.polygon = points
		puff.color = Color(0.82, 0.8, 0.86, 0.85)
		puff.position = at + Vector2.from_angle(TAU * i / 6.0) * 4.0 + Vector2(0, -12)
		puff.z_index = 950
		get_parent().add_child(puff)
		var tween := puff.create_tween()
		tween.tween_property(puff, "position", puff.position + Vector2.from_angle(TAU * i / 6.0) * 10.0 + Vector2(0, -6), 0.45)
		tween.parallel().tween_property(puff, "scale", Vector2(1.8, 1.8), 0.45)
		tween.parallel().tween_property(puff, "modulate:a", 0.0, 0.45)
		tween.tween_callback(puff.queue_free)

func _die() -> void:
	if enemy_id == "donat_duel":
		# Donat does not go down in the duel; the world ends it long before that.
		health = 1
		return
	_clear_warning()
	_release_hook()
	if is_instance_valid(decoy):
		decoy._pop()
	super._die()

# ---------- Ruff's chain ----------

func _start_hook_warning(target: Node2D) -> void:
	power_state = Power.WARN
	_power_time = HOOK_WARN_SECONDS
	_power_cooldown = HOOK_COOLDOWN
	_dash_direction = (target.global_position - global_position).normalized()
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(CHAIN_COLOR, 0.55)
	line.points = PackedVector2Array([global_position + Vector2(0, -10), _hook_end() + Vector2(0, -10)])
	line.z_index = 899
	line.add_to_group(FX_GROUP)
	get_parent().add_child(line)
	_warning = line
	# He swings the chain over his head before he throws.
	create_tween().tween_property(_sprite, "rotation", 0.25 * flank_side, HOOK_WARN_SECONDS * 0.8)

## Whom Ruff throws his chain at: the nearest fighter of the other side
## between HOOK_MIN and HOOK_RANGE away with nothing in between, or null.
func _hook_mark() -> Node2D:
	var mark: Node2D = null
	var best := INF
	for body in _hostiles():
		var distance := global_position.distance_to(body.global_position)
		if distance > HOOK_MIN and distance < HOOK_RANGE and distance < best and _clear_line(body.global_position):
			best = distance
			mark = body
	return mark

## Where the chain stops: HOOK_RANGE along the throw, or the first wall.
func _hook_end() -> Vector2:
	var end := global_position + _dash_direction * HOOK_RANGE
	var wall := _blocked_at(end)
	if not wall.is_empty():
		end = Vector2(wall["position"]) + Vector2(0, 3)
	return end

## The chain flies along the warned line and catches the first fighter of
## the other side on it. A miss leaves Ruff open for a moment.
func _throw_hook() -> void:
	_sprite.rotation = 0.0
	var start := global_position
	var end := _hook_end()
	var length := start.distance_to(end)
	var caught: Node2D = null
	var best := INF
	for body in _hostiles():
		var offset := body.global_position - start
		var along := offset.dot(_dash_direction)
		if along < 0.0 or along > length + 6.0 or absf(offset.dot(_dash_direction.orthogonal())) > HOOK_WIDTH:
			continue
		if along < best:
			best = along
			caught = body
	_hook_chain = Line2D.new()
	_hook_chain.width = 2.0
	_hook_chain.default_color = CHAIN_COLOR
	_hook_chain.z_index = 899
	_hook_chain.add_to_group(FX_GROUP)
	get_parent().add_child(_hook_chain)
	if caught == null:
		_hook_chain.points = PackedVector2Array([start + Vector2(0, -10), end + Vector2(0, -10)])
		var chain := _hook_chain
		_hook_chain = null
		var fade := chain.create_tween()
		fade.tween_property(chain, "modulate:a", 0.0, 0.25)
		fade.tween_callback(chain.queue_free)
		power_state = Power.OPEN
		_power_time = 0.5
		return
	_hook_target = caught
	caught.set_meta("chain_hook", self)
	caught.take_damage(int(_base_damage * HOOK_DAMAGE_SHARE), global_position)
	power_state = Power.ACTIVE
	_power_time = HOOK_HOLD_SECONDS
	velocity = Vector2.ZERO
	_step_hook()
	shout("Got you!")
	chain_hooked.emit(caught)

func _step_hook() -> void:
	velocity = Vector2.ZERO
	var target := _hook_target
	if _power_time <= 0.0 or not is_instance_valid(target) or target.get("down") == true or (target is Enemy and (target as Enemy).health <= 0):
		_release_hook()
		power_state = Power.OPEN
		_power_time = 0.6
		return
	_hook_chain.points = PackedVector2Array([global_position + Vector2(0, -10), target.global_position + Vector2(0, -8)])

func _release_hook() -> void:
	if is_instance_valid(_hook_target) and _hook_target.get_meta("chain_hook", null) == self:
		_hook_target.remove_meta("chain_hook")
	_hook_target = null
	if is_instance_valid(_hook_chain):
		_hook_chain.queue_free()
	_hook_chain = null

## True while Ruff's chain holds `mover`: it cannot walk. Worlds that use the
## chain return 0 from movement_factor for it.
static func held(mover: Node) -> bool:
	if mover == null or not mover.has_meta("chain_hook"):
		return false
	var ruff = mover.get_meta("chain_hook")
	if is_instance_valid(ruff) and ruff is SmokvaBrawler and (ruff as SmokvaBrawler)._hook_target == mover and (ruff as SmokvaBrawler).health > 0:
		return true
	mover.remove_meta("chain_hook")
	return false

## Puffa's answer to Ruff's chain: he goes for whoever is caught, dropping a
## close attack that has not landed yet, and dashes at them as soon as they
## are in reach of his dash with nothing in between, ready or not. Once the
## chain lets go he fights as before.
func charge_hooked(target: Node2D) -> void:
	if health <= 0 or not is_instance_valid(target) or power_state != Power.NONE:
		return
	_charge_target = target
	focus_target = target
	if state in [State.TELEGRAPH, State.RECOVER]:
		state = State.CHASE
		_attack_target = null
		_heavy = false
		_sprite.modulate = _base_modulate()
	shout("Hold still!")
	_charge_ready()

## Dashes at the caught fighter when he can. False while he still has to
## come closer (focus_target leads him there), or when the chain has let go.
func _charge_ready() -> bool:
	if _charge_target == null:
		return false
	if not is_instance_valid(_charge_target) or not SmokvaBrawler.held(_charge_target):
		if focus_target == _charge_target:
			focus_target = null
		_charge_target = null
		return false
	var distance := global_position.distance_to(_charge_target.global_position)
	if distance < 30.0 or distance > DASH_LENGTH or not _clear_line(_charge_target.global_position):
		return false
	var target := _charge_target
	_charge_target = null
	if focus_target == target:
		focus_target = null
	_second_dash = false
	_start_dash_warning(target, DASH_WARN_SECONDS)
	return true

# ---------- Puffa's echo ----------

## The pink afterimage of the dash that just ended: the line shows pink, then
## the copy runs it and hits whoever of the other side stands on it, once.
func _echo_dash() -> void:
	if not dash_echo or get_parent() == null:
		return
	var from := _dash_from
	var to := global_position
	if from.distance_to(to) < 16.0:
		return
	var parent := get_parent()
	var line := Line2D.new()
	line.width = 6.0
	line.default_color = Color(ECHO_COLOR, 0.35)
	line.points = PackedVector2Array([from + Vector2(0, -3), to + Vector2(0, -3)])
	line.z_index = 899
	line.add_to_group(FX_GROUP)
	parent.add_child(line)
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.centered = _sprite.centered
	ghost.offset = _sprite.offset
	ghost.flip_h = _sprite.flip_h
	ghost.position = from + _sprite.position
	ghost.modulate = Color(ECHO_COLOR, 0.0)
	ghost.z_index = 100 + int(from.y)
	ghost.add_to_group(FX_GROUP)
	parent.add_child(ghost)
	var tree := get_tree()
	var teams = _teams()
	var team: int = teams.team_of(self) if teams != null else -1
	var damage := int(float(definition.get("dash_damage", definition.get("damage", 24))) * ECHO_DAMAGE_SHARE)
	var sprite_offset := _sprite.position
	var hit := {}
	var travel := maxf(0.15, from.distance_to(to) / DASH_SPEED)
	var tween := ghost.create_tween()
	tween.tween_interval(ECHO_WARN_SECONDS)
	tween.tween_property(ghost, "modulate:a", 0.8, 0.05)
	tween.tween_method(func(t: float) -> void:
		var at := from.lerp(to, t)
		ghost.position = at + sprite_offset
		for body in _hostiles_of(tree, teams, team):
			if not hit.has(body.get_instance_id()) and body.global_position.distance_to(at) < 14.0:
				hit[body.get_instance_id()] = true
				body.take_damage(damage, at), 0.0, 1.0, travel)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.15)
	tween.tween_callback(ghost.queue_free)
	var fade := line.create_tween()
	fade.tween_interval(ECHO_WARN_SECONDS + travel)
	fade.tween_property(line, "modulate:a", 0.0, 0.15)
	fade.tween_callback(line.queue_free)

# ---------- Who is on the other side ----------

## The world's two teams when this brawler fights in them (Ambar, the
## arena), or null.
func _teams() -> ArenaTeams:
	var world := get_tree().get_first_node_in_group("game_world") if is_inside_tree() else null
	var teams = world.get("teams") if world != null else null
	if teams is ArenaTeams and is_instance_valid(teams) and not (teams as ArenaTeams).entry_of(self).is_empty():
		return teams
	return null

## Puts a shot of this brawler on his team when he fights in teams. A shot
## fired from a timer (the copied rings) comes outside the team's turn, so
## the teams would not take it over, and its default aim includes his own
## team: each copy would hit him as it appears.
func _join_my_team(shot: Projectile) -> void:
	var teams := _teams()
	if teams == null:
		return
	var team := teams.team_of(self)
	teams.helper_team[shot.get_instance_id()] = team
	shot.collision_mask = (shot.collision_mask & ArenaTeams.WALLS) | DASH_BLOCKERS | ArenaTeams.TEAM_LAYERS[1 - team]

func _hostiles() -> Array[Node2D]:
	var teams := _teams()
	return _hostiles_of(get_tree(), teams, teams.team_of(self) if teams != null else -1)

## The fighters standing against `team`, or, outside the teams, the party
## (group party_target). Downed ones are left out.
static func _hostiles_of(tree: SceneTree, teams, team: int) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var nodes: Array = []
	if teams != null and is_instance_valid(teams):
		for entry in (teams as ArenaTeams).fighters:
			if int(entry["team"]) != team:
				nodes.append(entry["node"])
	elif tree != null:
		nodes = tree.get_nodes_in_group("party_target")
	for node in nodes:
		if not is_instance_valid(node) or not node is Node2D or not node.has_method("take_damage") or node.get("down") == true:
			continue
		if node is Enemy and (node as Enemy).health <= 0:
			continue
		# Julius's gold takes a fighter out; Hank's slip gives him a separate target.
		if node.is_in_group("trapped") or node.is_in_group("shifted_hitbox_owner"):
			continue
		out.append(node)
	return out

# ---------- Luster's spiral ----------

func _start_bolt_warning() -> void:
	power_state = Power.WARN
	_power_time = BOLT_WARN_SECONDS
	_power_cooldown = BOLT_COOLDOWN
	# The candles on the chandelier glow brighter and brighter.
	var glow := create_tween().set_loops(2)
	glow.tween_property(_sprite, "modulate", Color(1.7, 1.55, 0.9), BOLT_WARN_SECONDS * 0.25)
	glow.tween_property(_sprite, "modulate", Color(1.2, 1.1, 0.8), BOLT_WARN_SECONDS * 0.25)
	# Eight sparks show where the bolts will leave from.
	var sparks := Node2D.new()
	sparks.position = global_position + Vector2(0, -12)
	sparks.z_index = 899
	for i in BOLT_COUNT:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(0, -1.5), Vector2(1.5, 0), Vector2(0, 1.5), Vector2(-1.5, 0)])
		spark.color = Color(1.0, 0.95, 0.6)
		spark.position = Vector2.from_angle(TAU * i / BOLT_COUNT) * SpiralBolt.START_RADIUS
		sparks.add_child(spark)
	get_parent().add_child(sparks)
	sparks.scale = Vector2(0.3, 0.3)
	sparks.create_tween().tween_property(sparks, "scale", Vector2.ONE, BOLT_WARN_SECONDS)
	_warning = sparks

func _fire_bolts() -> void:
	_sprite.modulate = _base_modulate()
	var centre := global_position + Vector2(0, -12)
	var offset := randf() * TAU
	# Below half health a second ring turns the other way at the same time.
	var turns := [_bolt_turn, -_bolt_turn] if health <= max_health / 2 else [_bolt_turn]
	for turn: float in turns:
		for i in BOLT_COUNT:
			var bolt := SpiralBolt.new()
			get_parent().add_child(bolt)
			bolt.launch(centre, offset + TAU * i / BOLT_COUNT, int(definition.get("bolt_damage", 14)), BOLT_RANGE, turn)
			bolt.collision_mask |= DASH_BLOCKERS
			_perch_shot(bolt)
	# The next ring turns the other way.
	_bolt_turn = -_bolt_turn
	if glitch_rings > 0:
		var copies := glitch_rings + (1 if health <= max_health / 2 else 0)
		for copy in copies:
			_glitch_ring(GLITCH_RING_DELAY * (copy + 1), offset + PI / BOLT_COUNT * (copy + 1), -_bolt_turn if copy % 2 == 0 else _bolt_turn)

## One copied ring, `delay` seconds after the first, from where he stands
## then. The timers call methods on him, so a Luster who is gone by then
## fires nothing.
func _glitch_ring(delay: float, offset: float, turn: float) -> void:
	get_tree().create_timer(maxf(0.0, delay - GLITCH_RING_WARN)).timeout.connect(_glitch_ring_flash.bind(offset, turn))

func _glitch_ring_flash(offset: float, turn: float) -> void:
	if health <= 0:
		return
	var pink := create_tween()
	pink.tween_property(_sprite, "modulate", Color(1.8, 0.7, 1.6), GLITCH_RING_WARN * 0.5)
	pink.tween_property(_sprite, "modulate", _base_modulate(), GLITCH_RING_WARN * 0.5)
	get_tree().create_timer(GLITCH_RING_WARN).timeout.connect(_glitch_ring_fire.bind(offset, turn))

func _glitch_ring_fire(offset: float, turn: float) -> void:
	if health <= 0 or get_parent() == null:
		return
	var centre := global_position + Vector2(0, -12)
	for i in BOLT_COUNT:
		var bolt := SpiralBolt.new()
		get_parent().add_child(bolt)
		bolt.launch(centre, offset + TAU * i / BOLT_COUNT, int(definition.get("bolt_damage", 14)), BOLT_RANGE, turn)
		bolt.collision_mask |= DASH_BLOCKERS
		bolt.modulate = Color(1.0, 0.6, 0.95)
		_join_my_team(bolt)
		_perch_shot(bolt)

# ---------- Donat's slash ----------

## Shows where Donat will slash. A feint shows the same and then flickers out.
func _start_slash_warning(target: Node2D, feint: bool = false, warn_seconds: float = SLASH_WARN_SECONDS) -> void:
	power_state = Power.WARN
	_feint = feint
	_power_time = FEINT_SECONDS if feint else warn_seconds
	_power_cooldown = 0.3 if feint else float(definition.get("attack_cooldown", 1.1))
	_dash_direction = (target.global_position - global_position).normalized()
	_clear_warning()
	_warning = SlashArc.warn(get_parent(), global_position, _dash_direction, _attack_reach())
	# He draws the blade back.
	var tween := create_tween()
	tween.tween_property(_sprite, "position:x", _sprite.position.x - _dash_direction.x * 2.0, _power_time)

## The feint: the half circle flickers and goes, no blade comes, and he hops back.
func _end_feint() -> void:
	_feint = false
	var arc := _warning
	_warning = null
	if is_instance_valid(arc):
		var flicker := arc.create_tween()
		flicker.tween_property(arc, "modulate:a", 0.2, 0.05)
		flicker.tween_property(arc, "modulate:a", 1.0, 0.05)
		flicker.tween_property(arc, "modulate:a", 0.0, 0.08)
		flicker.tween_callback(arc.queue_free)
	create_tween().tween_property(_sprite, "position", _sprite_rest(), 0.1)
	power_state = Power.OPEN
	_power_time = 0.15

## Where the sprite sits when Donat is not drawing back or lunging.
func _sprite_rest() -> Vector2:
	return Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2) if _sprite.texture != null else Vector2.ZERO

func _slash() -> void:
	var at := global_position
	SlashArc.swing(get_parent(), at, _dash_direction, _attack_reach(), _slash_left_first)
	_slash_left_first = not _slash_left_first
	# A short lunge into the swing.
	var rest := _sprite_rest()
	var tween := create_tween()
	tween.tween_property(_sprite, "position", rest + _dash_direction * 3.0, 0.06)
	tween.tween_property(_sprite, "position", rest, 0.2)
	var damage := int(definition.get("damage", 28))
	if _combo:
		damage = int(round(damage * (1.0 + float(GameData.GLITCH["combo_growth"]) * _slash_index)))
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and candidate.visible and candidate.has_method("take_damage") and SlashArc.hits(at, _dash_direction, _attack_reach(), (candidate as Node2D).global_position):
			candidate.take_damage(damage, at)

func _end_slash_series() -> void:
	_second_slash = false
	_dash_slash = false
	_combo = false
	_followups = 0
	_slash_index = 0

# ---------- Donat's glitching ----------

## Refills Donat's meter and counts down his evade and the pauses between powers.
func _tick_glitch(delta: float) -> void:
	glitch_meter = minf(float(GameData.GLITCH["meter_max"]), glitch_meter + float(GameData.GLITCH["refill_per_second"]) * delta)
	_glitch_dash_cooldown = maxf(0.0, _glitch_dash_cooldown - delta)
	_evade_pause = maxf(0.0, _evade_pause - delta)
	if _evade_left > 0.0:
		_evade_left -= delta
		if _evade_left <= 0.0:
			_end_evade()

func evading() -> bool:
	return _evade_left > 0.0

func glitch_dashing() -> bool:
	return _glitch_dash and power_state == Power.ACTIVE

## True when Donat takes no damage from this hit: he is dashing or phasing
## already, or he starts an evade now.
func _glitch_evades(amount: int) -> bool:
	if health <= 0 or amount <= 0:
		return false
	if evading() or glitch_dashing():
		return true
	var cost := float(GameData.GLITCH["evade_cost"])
	if _evade_pause > 0.0 or glitch_meter < cost or _rng.randf() >= DONAT_EVADE_CHANCE:
		return false
	glitch_meter -= cost
	_evade_left = float(GameData.GLITCH["evade_seconds"])
	_evade_pause = DONAT_EVADE_PAUSE
	# The player walks through him while he phases.
	collision_layer = 0
	GlitchFx.phase(self, _sprite, _evade_left)
	_evade_count += 1
	if _evade_count % DONAT_EVADE_BARK_EVERY == 1:
		shout(String(DONAT_EVADE_BARKS[floori(_evade_count / float(DONAT_EVADE_BARK_EVERY)) % DONAT_EVADE_BARKS.size()]))
	return true

func _end_evade() -> void:
	_evade_left = 0.0
	collision_layer = 8
	_clear_glitch_fx(self)

## Ends the glitch look on `body` at once. The effect leaves the tree first, so a
## new GlitchFx.phase in the same frame starts a fresh one instead of finding
## this one, which is only queued for deletion.
static func _clear_glitch_fx(body: Node) -> void:
	for child in body.get_children():
		if child is GlitchFx:
			body.remove_child(child)
			child._finish()

## The thin cyan line that shows where Donat will dash, ending at the edge of
## his reach from the target, or at the first wall or furniture before that.
func _start_glitch_dash_warning(target: Node2D) -> void:
	_glitch_dash = true
	_far_time = 0.0
	_stepping_in = false
	power_state = Power.WARN
	_power_time = DONAT_DASH_WARN_SECONDS
	_glitch_dash_cooldown = DONAT_DASH_COOLDOWN
	glitch_meter -= float(GameData.GLITCH["dash_cost"])
	_dash_direction = (target.global_position - global_position).normalized()
	var length := clampf(global_position.distance_to(target.global_position) - _attack_reach() * 0.6, 8.0, DONAT_DASH_LENGTH)
	var end := global_position + _dash_direction * length
	var wall := _blocked_at(end)
	if not wall.is_empty():
		length = maxf(0.0, global_position.distance_to(Vector2(wall["position"]) + Vector2(0, 3)) - 4.0)
		end = global_position + _dash_direction * length
	_dash_left = length
	_clear_warning()
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(GlitchFx.CYAN, 0.55)
	line.points = PackedVector2Array([global_position + Vector2(0, -3), end + Vector2(0, -3)])
	line.z_index = 899
	get_parent().add_child(line)
	_warning = line
	# He flickers cyan while he lines it up.
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color(0.6, 1.4, 1.4), DONAT_DASH_WARN_SECONDS * 0.5)
	tween.tween_property(_sprite, "modulate", Color(0.8, 1.2, 1.2), DONAT_DASH_WARN_SECONDS * 0.5)

func _release_glitch_dash() -> void:
	_clear_warning()
	_sprite.modulate = _base_modulate()
	power_state = Power.ACTIVE
	_afterimage_wait = 0.0

func _step_glitch_dash(delta: float) -> void:
	_afterimage_wait -= delta
	if _afterimage_wait <= 0.0:
		_afterimage_wait = AFTERIMAGE_SECONDS
		GlitchFx.afterimage(_sprite)
	var step := minf(float(GameData.GLITCH["dash_speed"]) * delta, _dash_left)
	_dash_left -= step
	var collision := move_and_collide(_dash_direction * step)
	if collision != null or _dash_left <= 0.0:
		_finish_glitch_dash()

## The dash ends in a slash with the short warning, so the player can still step out.
func _finish_glitch_dash() -> void:
	_glitch_dash = false
	_dash_left = 0.0
	velocity = Vector2.ZERO
	spawn_position = global_position
	var target := _nearest_target()
	if target == null:
		power_state = Power.OPEN
		_power_time = 0.3
		return
	_dash_slash = true
	_start_slash_warning(target, false, SECOND_SLASH_WARN_SECONDS)

func reset_after_player_defeat() -> void:
	_clear_warning()
	power_state = Power.NONE
	_sprite.scale = Vector2.ONE
	_heavy = false
	definition["damage"] = _base_damage
	_feint = false
	_end_slash_series()
	_stepping_in = false
	_step_out = 0.0
	_glitch_dash = false
	_dash_left = 0.0
	_glitch_dash_cooldown = 0.0
	_far_time = 0.0
	_evade_pause = 0.0
	_evade_count = 0
	if evading():
		_end_evade()
	glitch_meter = float(GameData.GLITCH["meter_max"])
	super.reset_after_player_defeat()
