class_name DonatFighter
extends RaidSoldier

## Donat as an ally: in the fight with the Purple Parrots on Smokva, in the
## travelling party after Bavarin (TravelParty) and on Bavarin. His strike is a
## slash that hits every enemy within SLASH_REACH in the half circle in front
## of him (scripts/actors/slash_arc.gd), not only the one he aimed at.
##
## He knows the Art of Glitching, with three powers that each cost from his
## glitch meter (glitch_meter, up to GameData.GLITCH.meter_max), which refills
## at refill_per_second all the time, also while the player is in his body:
##
## - Evade (glitch_evade): for evade_seconds no hit lands on him, other bodies
##   pass through him, he moves evade_speed_share times faster and his sprite
##   glitches (GlitchFx.phase).
## - Combo (glitch_combo): combo_hits slashes combo_step_seconds apart; slash i
##   (counting from 0) does 1 + combo_growth * i times his strike damage.
## - Dash (glitch_dash): a burst at dash_speed over at most dash_distance in the
##   direction he moves, or faces when standing. It stops at the first wall or
##   ground he cannot stand on, he takes no damage while it lasts, and it leaves
##   fading cyan copies behind (GlitchFx.afterimage).
## - Crosscut (after he catches the Ledomat captain, or crosscut_enabled for
##   the arena's Ledomat Donat): for CROSSCUT_SECONDS after a dash ends, the
##   attack key makes one broad cut back along the line he just dashed. Every
##   opponent within CROSSCUT_WIDTH of that line takes CROSSCUT_SHARE times his
##   strike damage, once. It costs no meter of its own; the dash already paid.
##   The player aims it by choosing where to dash. His AI uses it up close:
##   when an opponent is in reach and he could strike, AI_CROSSCUT_CHANCE of
##   the time he dashes through that opponent to AI_CROSSCUT_OVERSHOOT past
##   them instead, then cuts back as soon as the dash ends. His long dashes
##   at far opponents are only 72 px and stop short of them, so they never
##   pass through anyone.
##
## While the player is in this body (RaidSoldier.controlled) they move it with
## the movement keys, slash with the attack key and call the three powers
## through the keys the player script routes to them; his own fighting AI is
## off. Otherwise his AI uses the powers on its own:
##
## - Evade: he reads attacks before they land. Every frame he asks the enemies
##   near him how long until their hit on him lands (Enemy.seconds_until_hit:
##   a close attack in its red wind-up, Puffa's dash on its line) and works out
##   when hostile arrows and bolts on a course at him will arrive. When a hit is
##   AI_EVADE_LEAD seconds away he evades, breaking off a combo if he is in one.
##   He reads only AI_READ_CHANCE of the attacks: each attack gets one roll
##   when it comes within AI_EVADE_LEAD, kept until it is over, so a missed
##   read lands. A hit he cannot see at all (see seconds_to_next_hit) lands too.
## - Combo and dash cost meter only when enough stays for an evade
##   (AI_EVADE_RESERVE) while enemies are near, and never more often than once
##   per AI_POWER_PAUSE: a combo instead of a plain slash half the time, and a
##   dash at an enemy farther than AI_DASH_DISTANCE in attack and hunt orders,
##   or after the leader when he falls more than AI_CATCH_UP_DISTANCE behind in
##   follow.

const SLASH_REACH := 34.0
## How often the AI picks a combo over a plain slash when it can pay for one.
const AI_COMBO_CHANCE := 0.5
## The AI evades when a hit it can see coming is this many seconds away: late
## enough that the attacker is committed, early enough to be phasing when it
## lands (evade_seconds is 0.45).
const AI_EVADE_LEAD := 0.12
## The share of the attacks he sees coming that the AI reads and evades.
const AI_READ_CHANCE := 0.5
## The read chance this Donat uses; tests set it to 1.0 or 0.0 to check evading without the dice.
var read_chance := AI_READ_CHANCE
## After the roll for an attack, how long the result is kept before the next
## attack gets its own roll: longer than AI_EVADE_LEAD, so one attack gets one roll.
const AI_READ_HOLD := 0.3
## Enemies farther than this are not watched for hits.
const AI_THREAT_SIGHT := 140.0
## A hostile arrow or bolt counts as on course when it will pass this close.
const AI_ARROW_MISS := 8.0
## While enemies are within AI_THREAT_SIGHT the AI keeps this share of an
## evade's cost (1.0 = one whole evade) in the meter after a combo or a dash.
const AI_EVADE_RESERVE := 1.0
## In attack and hunt orders the AI dashes at an enemy farther than this.
const AI_DASH_DISTANCE := 90.0
## Enemies farther than this are walked to, not dashed at.
const AI_DASH_SIGHT := 200.0
## In follow the AI dashes after the leader when farther than this from them.
const AI_CATCH_UP_DISTANCE := 110.0
## Seconds after one AI power before the AI uses another (a random share of it
## is added, so he does not glitch on a fixed beat).
const AI_POWER_PAUSE := 1.2
## Seconds between afterimages during a dash.
const AFTERIMAGE_SECONDS := 0.03
## Crosscut: how long after a dash the attack key cuts back along it, how far
## from the line an opponent can stand and still be hit, and its damage as a
## share of his strike damage.
const CROSSCUT_SECONDS := 0.6
const CROSSCUT_WIDTH := 18.0
const CROSSCUT_SHARE := 2.0
## How far past an opponent the AI dashes when it means to cut back.
const AI_CROSSCUT_OVERSHOOT := 30.0
## When the AI could strike an opponent in reach and has the meter, how often
## it dashes through them for a Crosscut instead (before the combo roll).
const AI_CROSSCUT_CHANCE := 0.5
## Crosscuts made so far (tests read it).
var crosscuts_made := 0
## Davor's Cut, which Donat learns from Davor's book on Touch (GameState.knows_davor_cut): one
## stroke along `facing` with no wind-up through everyone in front of him (Player.in_cut). K while
## the player is in his body; his AI uses it when an enemy stands in the strip. `cutting` is true
## while its blows land, so that an enemy who sidesteps ordinary blows (HankBoss) can't.
var cut_cooldown := 0.0
static var cutting := false
const LEDOMAT_CAPTAIN_FLAG := "ledomat_captain_caught"

var glitch_meter: float = float(GameData.GLITCH["meter_max"])
var _left_first := true
var _evade_left := 0.0
## The speed before an evade raised it; restored when the evade ends.
var _evade_base_speed := 0.0
## Slashes of the current combo already made, and how many it has in all.
var _combo_done := 0
var _combo_total := 0
var _combo_wait := 0.0
var _dash_direction := Vector2.ZERO
var _dash_left := 0.0
## Set by the arena for Ledomat Donat. In the story Crosscut comes with
## LEDOMAT_CAPTAIN_FLAG instead.
var crosscut_enabled := false
## His sword is on the floor (HeemobBoss.DroppedWeapon): no blows until he picks it up.
var disarmed := false
var _dash_from := Vector2.INF
var _crosscut_left := 0.0
var _crosscut_from := Vector2.INF
var _crosscut_to := Vector2.INF
var _afterimage_wait := 0.0
var _ai_pause := 0.0
## Seconds the result of the last read is kept (AI_READ_HOLD), and whether it was read.
var _read_hold := 0.0
var _read_seen := false
var _rng := RandomNumberGenerator.new()

## Set once when creating companion Donat, after setting his base stats.
func apply_ledomat_reward() -> void:
	if GameState.defeated_persistent_enemies.has(LEDOMAT_CAPTAIN_FLAG):
		max_health += 24
		health += 24
		strike_damage += 3

func _ready() -> void:
	super._ready()
	_rng.randomize()
	# 320 on his own, 160 with the player in his body: his strength is his powers.
	halve_when_controlled = true

func glitch_meter_max() -> float:
	return float(GameData.GLITCH["meter_max"])

func evading() -> bool:
	return _evade_left > 0.0

func comboing() -> bool:
	return _combo_total > 0

func dashing() -> bool:
	return _dash_left > 0.0

## True while any of the three powers is running.
func glitching() -> bool:
	return evading() or comboing() or dashing()

func _can_glitch(cost: float) -> bool:
	return not down and not returning and not leaping() and not glitching() and glitch_meter >= cost and not KizaruSeal.stops(self)

## Starts an evade. False when he is down, busy with a power or short of meter.
func glitch_evade() -> bool:
	var cost := float(GameData.GLITCH["evade_cost"])
	if not _can_glitch(cost):
		return false
	glitch_meter -= cost
	_evade_left = float(GameData.GLITCH["evade_seconds"])
	_evade_base_speed = speed
	speed *= float(GameData.GLITCH["evade_speed_share"])
	# Nobody collides with him while he phases; walls and water still stop him.
	collision_layer = 0
	GlitchFx.phase(self, _sprite, _evade_left)
	KizaruSeal.power_used(self, "evade")
	return true

## Starts a combo in the direction he faces. False when he is down, busy with
## a power or short of meter.
func glitch_combo() -> bool:
	var cost := float(GameData.GLITCH["combo_cost"])
	if disarmed or not _can_glitch(cost):
		return false
	glitch_meter -= cost
	_combo_total = int(GameData.GLITCH["combo_hits"])
	_combo_done = 0
	_combo_wait = 0.0
	_combo_slash()
	KizaruSeal.power_used(self, "combo")
	return true

## Starts a dash along the movement keys while the player is in this body,
## otherwise along `facing`. False when he is down, busy with a power, short
## of meter, or a wall stands right in front of him.
func glitch_dash() -> bool:
	var direction := facing
	if controlled:
		var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if movement.length_squared() > 0.01:
			direction = movement
	return _dash_toward(direction, float(GameData.GLITCH["dash_distance"]))

## True when he has Crosscut: the arena's Ledomat Donat, or in the story once
## he has caught the Ledomat captain.
func knows_crosscut() -> bool:
	if crosscut_enabled:
		return true
	return not _world is ArenaWorld and GameState.defeated_persistent_enemies.has(LEDOMAT_CAPTAIN_FLAG)

## True while the attack key would make a Crosscut.
func can_crosscut() -> bool:
	return _crosscut_left > 0.0 and not down and not glitching()

## One broad cut from where the dash ended back to where it began. Every
## opponent close to that line is hit once; nobody is picked as a target.
func crosscut() -> bool:
	if disarmed or not can_crosscut():
		return false
	_crosscut_left = 0.0
	var back := _crosscut_from - _crosscut_to
	if back.length_squared() < 1.0:
		return false
	facing = back.normalized()
	_cooldown = strike_cooldown
	var damage := roundi(_strike_damage() * CROSSCUT_SHARE)
	_crosscut_trail(_crosscut_to, _crosscut_from)
	SlashArc.swing(get_parent(), global_position, facing, SLASH_REACH, _left_first)
	_left_first = not _left_first
	for node in _crosscut_victims(_crosscut_to, _crosscut_from):
		node.take_damage(damage, global_position)
	KizaruSeal.power_used(self, "crosscut")
	crosscuts_made += 1
	return true

## The AI's Crosscut dash: straight through `target` to AI_CROSSCUT_OVERSHOOT
## past them. _step_dash cuts back when it ends.
func _ai_dash_through(target: Node2D) -> bool:
	if not _ai_can_spend(float(GameData.GLITCH["dash_cost"])):
		return false
	var through := target.global_position - global_position
	if through.length_squared() < 1.0:
		through = facing
	var goal := target.global_position + through.normalized() * AI_CROSSCUT_OVERSHOOT
	if not _clear_line(goal):
		return false
	return _dash_toward(goal - global_position, global_position.distance_to(goal))

## The opponents within CROSSCUT_WIDTH of the line from `a` to `b`.
func _crosscut_victims(a: Vector2, b: Vector2) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Enemy or node.is_in_group(GameWorld.PARTY_FOE)) or not node.visible or node.is_queued_for_deletion():
			continue
		var at := (node as Node2D).global_position
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= CROSSCUT_WIDTH:
			out.append(node as Node2D)
	return out

## A cyan and white streak along the cut, fading in a quarter of a second.
func _crosscut_trail(a: Vector2, b: Vector2) -> void:
	if get_parent() == null:
		return
	for pair in [[5.0, Color(0.2, 0.95, 1.0, 0.55)], [2.0, Color(1.0, 1.0, 1.0, 0.95)]]:
		var line := Line2D.new()
		line.width = float(pair[0])
		line.default_color = pair[1]
		line.add_point(a + Vector2(0, -6))
		line.add_point(b + Vector2(0, -6))
		line.z_index = 100 + int(maxf(a.y, b.y))
		get_parent().add_child(line)
		var fade := line.create_tween()
		fade.tween_property(line, "modulate:a", 0.0, 0.25)
		fade.tween_callback(line.queue_free)

func _dash_toward(direction: Vector2, length: float) -> bool:
	var cost := float(GameData.GLITCH["dash_cost"])
	if direction.length_squared() < 0.0001 or not _can_glitch(cost):
		return false
	direction = direction.normalized()
	var room := _dash_room(direction, minf(length, float(GameData.GLITCH["dash_distance"])))
	if room < 4.0:
		return false
	glitch_meter -= cost
	facing = direction
	_dash_direction = direction
	_dash_from = global_position
	_crosscut_left = 0.0
	_dash_left = room
	_afterimage_wait = 0.0
	velocity = Vector2.ZERO
	KizaruSeal.power_used(self, "dash")
	return true

## How far along `direction`, up to `length`, the ground can be stood on. When
## he already stands off the walk grid (at its edge) only walls stop the dash.
func _dash_room(direction: Vector2, length: float) -> float:
	if _world == null or _world.tiled_loader == null:
		return length
	var ground := _world.tiled_loader
	if not ground.is_walkable_position(global_position):
		return length
	var distance := 0.0
	while distance < length:
		var next := minf(distance + 4.0, length)
		if not ground.is_walkable_position(global_position + direction * next):
			return distance
		distance = next
	return length

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if evading() or dashing():
		return
	super.take_damage(amount, source_position)
	if down:
		cancel_glitch()

## Puts the soldier down without a hit, as when a save stored them downed.
func knock_down() -> void:
	cancel_glitch()
	super.knock_down()

## Ends any power at once, as when he goes down.
func cancel_glitch() -> void:
	_crosscut_left = 0.0
	if evading():
		_end_evade()
	_combo_total = 0
	_combo_done = 0
	_dash_left = 0.0
	# The effect leaves the tree first, so an evade in the same frame starts a
	# fresh one (GlitchFx.phase would otherwise find this one, which is only
	# queued for deletion, and extend it).
	for child in get_children():
		if child is GlitchFx:
			remove_child(child)
			child._finish()

func _end_evade() -> void:
	_evade_left = 0.0
	speed = _evade_base_speed
	if not down:
		collision_layer = 4 | 64

func _physics_process(delta: float) -> void:
	_crosscut_left = maxf(0.0, _crosscut_left - delta)
	cut_cooldown = maxf(0.0, cut_cooldown - delta)
	if not controlled and not down and not dashing() and fights and cut_cooldown <= 0.0 and GameState.knows_davor_cut():
		_ai_cut()
	var meter_max := glitch_meter_max()
	glitch_meter = minf(meter_max, glitch_meter + float(GameData.GLITCH["refill_per_second"]) * delta)
	_ai_pause = maxf(0.0, _ai_pause - delta)
	_read_hold = maxf(0.0, _read_hold - delta)
	if evading():
		_evade_left -= delta
		if _evade_left <= 0.0:
			_end_evade()
	if comboing():
		_combo_wait -= delta
		if _combo_wait <= 0.0:
			_combo_slash()
	if dashing():
		z_index = 100 + int(global_position.y)
		_step_dash(delta)
		return
	if not controlled and charmed_left <= 0.0:
		_ai_read_threats()
		_ai_dash()
		if dashing():
			return
	super._physics_process(delta)

func _step_dash(delta: float) -> void:
	_afterimage_wait -= delta
	if _afterimage_wait <= 0.0:
		_afterimage_wait = AFTERIMAGE_SECONDS
		GlitchFx.afterimage(_sprite)
	var step := minf(float(GameData.GLITCH["dash_speed"]) * delta, _dash_left)
	_dash_left -= step
	var collision := move_and_collide(_dash_direction * step)
	if collision != null or _dash_left <= 0.0:
		_dash_left = 0.0
		velocity = Vector2.ZERO
		# The walking path was planned from where he started.
		_path_goal = Vector2.INF
		if knows_crosscut() and _dash_from.is_finite():
			_crosscut_from = _dash_from
			_crosscut_to = global_position
			_crosscut_left = CROSSCUT_SECONDS
			# His AI cuts back at once when the line holds an opponent.
			if not controlled and not _crosscut_victims(_crosscut_to, _crosscut_from).is_empty():
				crosscut()

## Seconds until the next hit he can see coming lands on him, INF if none.
func seconds_to_next_hit() -> float:
	var soonest := INF
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and node != self and (node as Enemy).health > 0 and global_position.distance_to((node as Node2D).global_position) <= AI_THREAT_SIGHT:
			soonest = minf(soonest, (node as Enemy).seconds_until_hit(self))
	# Foes who are not an Enemy (GameWorld.PARTY_FOE: Gregorio on the summit).
	for node in get_tree().get_nodes_in_group(GameWorld.PARTY_FOE):
		if node.has_method("seconds_until_hit") and node.is_in_group("damageable") and global_position.distance_to((node as Node2D).global_position) <= AI_THREAT_SIGHT:
			soonest = minf(soonest, float(node.call("seconds_until_hit", self)))
	if get_parent() != null:
		var teams: ArenaTeams = (_world as ArenaWorld).teams if _world is ArenaWorld else null
		var team := teams.team_of(self) if teams != null else -1
		for node in get_parent().get_children():
			if node is Projectile and _shot_at_him(node as Projectile, teams, team):
				soonest = minf(soonest, _arrow_arrival(node as Projectile))
	return soonest

## True when `arrow` comes from his opponents. In the story those are the
## hackers' shots (from_player false). In the arena the party's arrows are
## from_player too, so there the shooter's team decides.
func _shot_at_him(arrow: Projectile, teams: ArenaTeams, team: int) -> bool:
	if teams == null or team < 0:
		return not arrow.from_player
	var shooter := teams.team_of(arrow)
	return shooter >= 0 and shooter != team

## When `arrow` reaches him, or INF if it will pass him by or fall short.
func _arrow_arrival(arrow: Projectile) -> float:
	# Arrows fly at about chest height; his feet are 3 px below where they aim.
	var offset := global_position + Vector2(0, -4) - arrow.global_position
	var along := offset.dot(arrow.direction)
	if along < 0.0 or along > arrow.max_distance - arrow._travelled + 4.0:
		return INF
	if absf(offset.dot(arrow.direction.orthogonal())) > AI_ARROW_MISS:
		return INF
	return along / maxf(1.0, arrow.speed)

## Evades a hit that is about to land, if he can pay for it. A combo under way
## is broken off for it; a dash already makes him untouchable.
func _ai_read_threats() -> void:
	if down or returning or leaping() or evading() or dashing():
		return
	var cost := float(GameData.GLITCH["evade_cost"])
	if glitch_meter < cost or seconds_to_next_hit() > AI_EVADE_LEAD:
		return
	if _read_hold <= 0.0:
		_read_seen = _rng.randf() < read_chance
		_read_hold = AI_READ_HOLD
	if not _read_seen:
		return
	if comboing():
		_combo_total = 0
		_combo_done = 0
		_cooldown = strike_cooldown
	glitch_evade()

## True when the AI may spend `cost` and still keep enough for an evade while
## enemies are near.
func _ai_can_spend(cost: float) -> bool:
	var reserve := 0.0
	if _world != null and _world.nearest_foe(global_position, AI_THREAT_SIGHT) != null:
		reserve = float(GameData.GLITCH["evade_cost"]) * AI_EVADE_RESERVE
	return glitch_meter - cost >= reserve

## The AI's dash: at a far enemy in attack and hunt orders, after the leader in follow.
func _ai_dash() -> void:
	if _ai_pause > 0.0 or down or returning or leaping() or not fights or _world == null or _world.player == null:
		return
	if not _ai_can_spend(float(GameData.GLITCH["dash_cost"])):
		return
	var goal := Vector2.INF
	var stop_short := 0.0
	if order in ["attack", "hunt"]:
		var target := _choose_target(_reach())
		if target != null:
			var distance := global_position.distance_to(target.global_position)
			if distance > AI_DASH_DISTANCE and distance <= AI_DASH_SIGHT:
				goal = target.global_position
				# Land at the edge of his reach, not on top of the enemy.
				stop_short = _reach() * 0.7
	elif order == "follow":
		var leader := _world.party_leader()
		if leader != null and global_position.distance_to(leader.global_position) > AI_CATCH_UP_DISTANCE:
			goal = leader.global_position + FOLLOW_SLOTS[slot % FOLLOW_SLOTS.size()]
	if not goal.is_finite() or not _clear_line(goal):
		return
	if _dash_toward(goal - global_position, global_position.distance_to(goal) - stop_short):
		_ai_paused()

## True when no wall or water lies on the straight line to `point`.
func _clear_line(point: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -3), point + Vector2(0, -3), collision_mask, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _ai_paused() -> void:
	_ai_pause = AI_POWER_PAUSE * _rng.randf_range(1.0, 1.6)

func _reach() -> float:
	return SLASH_REACH

func davor_cut() -> bool:
	if not GameState.knows_davor_cut() or cut_cooldown > 0.0 or down or disarmed or dashing() or comboing():
		return false
	cut_cooldown = float(GameData.DAVOR_CUT.cooldown)
	_cooldown = maxf(_cooldown, strike_cooldown * 0.5)
	var amount := roundi(_strike_damage() * float(GameData.DAVOR_CUT.damage_share))
	cutting = true
	for node in get_tree().get_nodes_in_group("damageable"):
		if (node is Enemy or node.is_in_group(GameWorld.PARTY_FOE)) and node.visible and not node.is_queued_for_deletion() and Player.in_cut(global_position, facing, (node as Node2D).global_position):
			node.take_damage(amount, global_position)
	cutting = false
	Player.show_cut(get_parent(), global_position, facing)
	return true

## His AI turns and cuts when an enemy is in reach of the cut.
func _ai_cut() -> void:
	if _world == null:
		return
	var enemy := _world.nearest_foe(global_position, float(GameData.DAVOR_CUT.reach) - 4.0)
	if enemy == null or not _clear_line(enemy.global_position):
		return
	facing = (enemy.global_position - global_position).normalized()
	davor_cut()

func _strike(_target: Node2D) -> void:
	if disarmed:
		return
	if controlled and can_crosscut():
		crosscut()
		return
	if _cooldown > 0.0 or down or comboing():
		return
	if not controlled and _target != null and _ai_pause <= 0.0 and knows_crosscut() and _rng.randf() < AI_CROSSCUT_CHANCE and _ai_dash_through(_target):
		_ai_paused()
		return
	if not controlled and _target != null and _ai_pause <= 0.0 and _ai_can_spend(float(GameData.GLITCH["combo_cost"])) and _rng.randf() < AI_COMBO_CHANCE and glitch_combo():
		_ai_paused()
		return
	_cooldown = strike_cooldown
	_slash(_strike_damage())

func _strike_damage() -> int:
	return strike_damage if strike_damage > 0 else 10

## One slash of the combo; the last one starts the ordinary strike cooldown.
func _combo_slash() -> void:
	if down or disarmed:
		_combo_total = 0
		return
	if not controlled and _world != null:
		# His AI turns to the nearest enemy in reach between the slashes.
		var enemy := _world.nearest_foe(global_position, SLASH_REACH + 6.0)
		if enemy != null:
			facing = (enemy.global_position - global_position).normalized()
	var share := 1.0 + float(GameData.GLITCH["combo_growth"]) * _combo_done
	_slash(int(round(_strike_damage() * share)))
	_combo_done += 1
	_combo_wait = float(GameData.GLITCH["combo_step_seconds"])
	if _combo_done >= _combo_total:
		_combo_total = 0
		_combo_done = 0
		_cooldown = strike_cooldown

func _slash(damage: int) -> void:
	var at := global_position
	SlashArc.swing(get_parent(), at, facing, SLASH_REACH, _left_first)
	_left_first = not _left_first
	for node in get_tree().get_nodes_in_group("damageable"):
		if (node is Enemy or node.is_in_group(GameWorld.PARTY_FOE)) and node.visible and not node.is_queued_for_deletion() and SlashArc.hits(at, facing, SLASH_REACH, (node as Node2D).global_position):
			node.take_damage(damage, at)
