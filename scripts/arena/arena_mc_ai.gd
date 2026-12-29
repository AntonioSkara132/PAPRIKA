class_name ArenaMcAi
extends RefCounted

## Fights as the MC in the arena, where nobody holds the keys. It drives the real
## Player node (through GameWorld.drive_player_body, which the Player asks every
## physics frame) and uses only what a player could do with it:
##   - walk at Player.SPEED times GameState.move_speed_scale() (Davor's drills);
##   - attack through Player._attack with the equipped weapon, so its damage
##     (GameData.weapon_damage, Brine's 1.5), reach and cooldown (shortened by
##     the drills) are the player's. With a bow the arrow flies the way he faces,
##     which is one of four directions, as for a player at the keyboard;
##   - Evade and Combo through Player.glitch_evade and Player.glitch_combo, only
##     if GameState says he knows them, paid from his glitch meter;
##   - his health is GameState's, and a hit leaves him invulnerable for 0.65 s
##     as in Player.take_damage.
##
## Fairness. The hackers' AIs (Enemy) start a strike the moment a target is in
## reach and land it after a fixed warning (0.18 s for the basic Hacker, 0.28 s
## for the others), aim shots at where the target stands with no lead, and never
## dodge. The MC is held to that or worse:
##   - he reacts to a warning only once it has been showing for REACTION_SECONDS
##     (0.2 s, a quick human), so the basic Hacker's 0.18 s strike is too fast
##     for him to evade and a 0.28 s strike leaves him 0.08 s;
##   - his shots have no lead either, and he can only shoot along the four
##     directions, so he first has to line up on a row or column of the target;
##   - otherwise he follows DonatFighter's companion rules: Evade when a seen hit
##     lands within EVADE_LEAD seconds, Combo half the time when the meter keeps
##     one Evade after paying for it.
##   - Glitching II, once learned, and again only when the meter keeps one Evade
##     after paying: Phase Strike (Player.glitch_phase_strike) just before a
##     melee blow at an armored target (armor in its definition, or Dvornik
##     outside his openings), in place of a Combo, whose strikes armor would
##     cut; Repeat (Player.glitch_repeat) right after a blow. If a hit is then
##     coming (one he has seen lands within RETREAT_THREAT seconds), with a
##     sword he steps back for RETREAT_SECONDS while the copy lands the blow
##     again; otherwise he keeps striking.
## Targets come from the world's nearest_foe (nearest_hostile, plus any
## GameWorld.PARTY_FOE such as Gregorio on the summit), as for the companions.
## On the summit only (a GregorioSummitFighter in GameWorld.PARTY_FOE that can
## be hit): while the meter cannot pay for an Evade he does not stand within
## reach of Gregorio's sweep. He steps straight back until he stands
## BACK_OUT_MARGIN past SWEEP_REACH and waits there; once the meter can pay
## again he goes back in. He has to go before a sweep starts: he sees its
## 0.3 s wind-up only after REACTION_SECONDS, which leaves 0.1 s, and walking
## out of the reach from where he strikes takes about 0.3 s. `backouts`
## counts the times he stepped back.

const REACTION_SECONDS := 0.2
const EVADE_LEAD := 0.12
const COMBO_CHANCE := 0.5
const THREAT_SIGHT := 140.0
const ARROW_MISS := 8.0
const REPATH_SECONDS := 0.45
## A bow shot is loosed when the target is within this many pixels of his row or column.
const LINE_UP := 5.0
## The distance a bow user keeps along the row, from 48 px up to this share of the reach.
const BOW_KEEP_SHARE := 0.7
const RETREAT_SECONDS := 0.5
const RETREAT_THREAT := 0.8
## How far past the reach of Gregorio's sweep he steps back to.
const BACK_OUT_MARGIN := 10.0
## Outside the arena: frames without coming PROGRESS_STEP px closer to where
## he is going before he counts as stuck (_check_progress).
const PROGRESS_FRAMES := 20
const PROGRESS_STEP := 1.0
## After a stall, how long he keeps the path point he skipped to before a new path.
const SKIP_HOLD := 0.6

var rng := RandomNumberGenerator.new()
## Reads the blows of party fighters on the other team too (through ArenaProxy).
var reads_party := false
var _path := PackedVector2Array()
var _path_index := 0
var _repath := 0.0
var _clock := 0.0
## Instance id of each warning or shot he has seen -> the time he first saw it.
var _seen: Dictionary = {}
## Seconds left of stepping away from the target after a Repeat.
var _retreat_left := 0.0
## Seconds to the soonest hit he has seen coming, from this frame's step.
var _next_hit := INF
## The times he stepped back out of Gregorio's sweep, and Gregorio while he stays out.
var backouts := 0
var _backing_from: GregorioSummitFighter
## Outside the arena: where he is going, the closest he has come to it, and
## the frames since he last came PROGRESS_STEP closer (see _check_progress).
var _progress_goal := Vector2.INF
var _progress_best := INF
var _progress_frames := 0
## Where he was each time he stalled and skipped a path point, rounded to whole pixels.
var shift_spots: Array[Vector2] = []

func step(mc: Player, world: GameWorld, delta: float) -> void:
	_repath -= delta
	_clock += delta
	if GameState.health <= 0:
		mc.velocity = Vector2.ZERO
		return
	# Read every frame, so a warning counts as seen from when it started.
	var next_hit := _seconds_to_next_hit(mc, world)
	_next_hit = next_hit
	if not mc.is_phasing() and GameState.knows_glitch_move("evade") and mc.glitch_meter >= float(GameData.GLITCH.evade_cost) and next_hit <= EVADE_LEAD:
		mc.glitch_evade()
	if _back_out(mc, world):
		return
	var target := world.nearest_foe(mc.global_position, INF)
	if target == null:
		mc.velocity = Vector2.ZERO
		return
	if _retreat_left > 0.0:
		_retreat_left -= delta
		var away := mc.global_position - target.global_position
		_walk(mc, world, mc.global_position + (away.normalized() if away.length() > 1.0 else Vector2.LEFT) * 24.0)
		return
	if _before_attack(mc, world, target, delta):
		return
	var weapon := GameState.weapon_definition()
	var reach := float(weapon.get("reach", 24.0))
	var ranged := bool(weapon.get("ranged", false))
	var offset := target.global_position - mc.global_position
	var ready := not mc.is_comboing() and mc._attack_cooldown <= 0.0
	if ranged:
		var horizontal := absf(offset.y) <= LINE_UP and absf(offset.x) <= reach * 0.95
		var vertical := absf(offset.x) <= LINE_UP and absf(offset.y) <= reach * 0.95
		if horizontal or vertical:
			mc.facing = Vector2(signf(offset.x), 0.0) if horizontal else Vector2(0.0, signf(offset.y))
			mc.velocity = Vector2.ZERO
			if ready:
				_strike(mc, target)
			return
		_walk(mc, world, _bow_spot(mc, world, target.global_position, reach))
		return
	if offset.length() <= reach * 0.9:
		mc.facing = mc._cardinal(offset)
		mc.velocity = Vector2.ZERO
		if ready:
			_strike(mc, target)
		return
	_walk(mc, world, target.global_position)

## For ArenaMcGroundAi: true when it used this step for a move of its own.
func _before_attack(_mc: Player, _world: GameWorld, _target: Node2D, _delta: float) -> bool:
	return false

func _strike(mc: Player, target: Node2D) -> void:
	var evade := float(GameData.GLITCH.evade_cost)
	var ranged := bool(GameState.weapon_definition().get("ranged", false))
	var armored := not ranged and _armored(target)
	if armored and GameState.knows_glitch_move("phase_strike") and not mc.phase_strike_ready() and mc.glitch_meter >= evade + float(GameData.GLITCH.phase_strike_cost):
		mc.glitch_phase_strike()
	var keep := evade + float(GameData.GLITCH.combo_cost)
	if not mc.phase_strike_ready() and not (armored and GameState.knows_glitch_move("phase_strike")) and GameState.knows_glitch_move("combo") and mc.glitch_meter >= keep and rng.randf() < COMBO_CHANCE:
		mc.glitch_combo()
		return
	mc._attack(target)
	if GameState.knows_glitch_move("repeat") and mc.can_repeat() and mc.glitch_meter >= evade + float(GameData.GLITCH.repeat_cost) and mc.glitch_repeat():
		if not ranged and _next_hit <= RETREAT_THREAT:
			_retreat_left = RETREAT_SECONDS

## True if a blow at `target` would be cut down by armor: armor in its
## definition, or Dvornik's plate outside his openings.
func _armored(target: Node2D) -> bool:
	if target is Dvornik:
		return not (target as Dvornik).is_open()
	if target is Enemy:
		return int((target as Enemy).definition.get("armor", 0)) > 0
	# Gregorio's plate on the summit, outside his openings.
	if target.is_in_group(GameWorld.PARTY_FOE) and target.has_method("is_open"):
		return not bool(target.call("is_open"))
	return false

## Where to stand to shoot: on the target's row at a fair distance on his own
## side, or on its column when the row has no room.
func _bow_spot(mc: Player, world: GameWorld, at: Vector2, reach: float) -> Vector2:
	var keep := clampf(absf(mc.global_position.x - at.x), 48.0, reach * BOW_KEEP_SHARE)
	var side := signf(mc.global_position.x - at.x)
	if side == 0.0:
		side = 1.0
	var candidates: Array[Vector2] = [at + Vector2(side * keep, 0.0), at + Vector2(-side * keep, 0.0)]
	var rise := clampf(absf(mc.global_position.y - at.y), 40.0, reach * BOW_KEEP_SHARE)
	candidates.append(at + Vector2(0.0, rise if mc.global_position.y >= at.y else -rise))
	candidates.append(at + Vector2(0.0, -rise if mc.global_position.y >= at.y else rise))
	for spot in candidates:
		if world.tiled_loader == null or world.tiled_loader.is_walkable_position(spot):
			return spot
	return at

func _walk(mc: Player, world: GameWorld, goal_at: Vector2) -> void:
	var goal := _next_point(mc, world, goal_at)
	var direction := (goal - mc.global_position).normalized()
	var speed := Player.SPEED * GameState.move_speed_scale()
	if mc.is_phasing():
		speed *= float(GameData.GLITCH.evade_speed_share)
	mc.velocity = direction * speed * world.movement_factor(mc.global_position, mc)
	if direction.length_squared() > 0.01:
		mc.facing = mc._cardinal(direction)
	mc.move_and_slide()
	if not world is ArenaWorld and direction.length_squared() > 0.01:
		_check_progress(mc, goal_at)

## Outside the arena (the summit): his 8 px body walking a path of 8 px cell
## centres can catch on a wall corner beside a path point and shake there by a
## pixel each frame. Progress is measured as the closest he has come to where
## he is going, so the shaking does not count; when that has not improved by
## PROGRESS_STEP in PROGRESS_FRAMES frames he skips to the next path point and
## keeps it for SKIP_HOLD seconds before a new path is made, after a step of
## up to 3 px away from the wall it grazed (_shift_off_edge).
func _check_progress(mc: Player, goal_at: Vector2) -> void:
	var left := mc.global_position.distance_to(goal_at)
	if not _progress_goal.is_finite() or goal_at.distance_to(_progress_goal) > 16.0:
		_progress_goal = goal_at
		_progress_best = left
		_progress_frames = 0
	elif left < _progress_best - PROGRESS_STEP:
		_progress_best = left
		_progress_frames = 0
	else:
		_progress_frames += 1
		if _progress_frames >= PROGRESS_FRAMES:
			_progress_frames = 0
			_progress_best = left
			shift_spots.append(mc.global_position.round())
			var point := _path[_path_index] if _path_index < _path.size() else goal_at
			_shift_off_edge(mc, point)
			if _path_index < _path.size():
				_path_index += 1
			_repath = SKIP_HOLD

## Moves him 1 or 2 px along an axis, away from the wall he runs into on the
## way to `goal`, to a spot from which a 2 px step toward `goal` is free.
func _shift_off_edge(mc: Player, goal: Vector2) -> void:
	var toward := (goal - mc.global_position).normalized()
	var hit := mc.move_and_collide(toward * 2.0, true)
	var away := mc.global_position - hit.get_position() if hit != null else -toward
	var best := Vector2.ZERO
	var best_score := -INF
	for axis: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		if axis.dot(toward) < -0.7:
			continue
		for size: float in [1.0, 2.0, 3.0]:
			var shift := axis * size
			if mc.test_move(mc.global_transform, shift) or mc.test_move(mc.global_transform.translated(shift), toward * 2.0):
				continue
			var score := axis.dot(away.normalized()) - size * 0.1
			if score > best_score:
				best_score = score
				best = shift
	if best == Vector2.ZERO:
		return
	mc.move_and_collide(best)

func _next_point(mc: Player, world: GameWorld, goal: Vector2) -> Vector2:
	if world.tiled_loader == null or mc.global_position.distance_to(goal) < 20.0:
		return goal
	if _repath <= 0.0 or _path.is_empty() or _path[_path.size() - 1].distance_to(goal) > 16.0:
		_path = world.tiled_loader.get_walk_path(mc.global_position, goal)
		_path_index = 1 if _path.size() > 1 else 0
		_repath = REPATH_SECONDS
	while _path_index < _path.size() and mc.global_position.distance_to(_path[_path_index]) < 4.0:
		_path_index += 1
	return _path[_path_index] if _path_index < _path.size() else goal

## Steps him back out of the reach of Gregorio's sweep while the meter cannot
## pay for an Evade (see the header). Returns true while he is doing that.
func _back_out(mc: Player, world: GameWorld) -> bool:
	var gregorio := _summit_gregorio(mc)
	if gregorio == null:
		_backing_from = null
		return false
	var can_evade := GameState.knows_glitch_move("evade") and mc.glitch_meter >= float(GameData.GLITCH.evade_cost)
	var away := mc.global_position - gregorio.global_position
	var clear := GregorioSummitFighter.SWEEP_REACH + BACK_OUT_MARGIN
	if can_evade or mc.is_phasing():
		_backing_from = null
		return false
	if _backing_from == null:
		if away.length() >= clear:
			return false
		_backing_from = gregorio
		backouts += 1
	if away.length() >= clear:
		mc.velocity = Vector2.ZERO
		mc.facing = mc._cardinal(-away)
		return true
	_walk(mc, world, mc.global_position + (away.normalized() if away.length() > 1.0 else Vector2.DOWN) * 24.0)
	return true

## Gregorio on the summit while he can be fought, or null.
func _summit_gregorio(mc: Player) -> GregorioSummitFighter:
	for node in mc.get_tree().get_nodes_in_group(GameWorld.PARTY_FOE):
		if node is GregorioSummitFighter and node.is_in_group("damageable") and not (node as GregorioSummitFighter).down:
			return node as GregorioSummitFighter
	return null

## One step of only watching, for another fighter's AI (ArenaOptoAi): seconds to
## the next hit on `body` that has been in sight for REACTION_SECONDS.
func watch(body: Node2D, world: GameWorld, delta: float) -> float:
	_clock += delta
	return _seconds_to_next_hit(body, world)

## Seconds until the soonest hit he has had time to see coming, INF when none.
func _seconds_to_next_hit(mc: Node2D, world: GameWorld) -> float:
	var soonest := INF
	var seen_now := {}
	for node in mc.get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and (reads_party or not node is ArenaProxy) and (node as Enemy).health > 0 and mc.global_position.distance_to((node as Node2D).global_position) <= THREAT_SIGHT:
			soonest = minf(soonest, _if_seen(node, (node as Enemy).seconds_until_hit(mc), seen_now))
	# Foes who are not an Enemy (GameWorld.PARTY_FOE: Gregorio on the summit).
	for node in mc.get_tree().get_nodes_in_group(GameWorld.PARTY_FOE):
		if node.has_method("seconds_until_hit") and node.is_in_group("damageable") and mc.global_position.distance_to((node as Node2D).global_position) <= THREAT_SIGHT:
			soonest = minf(soonest, _if_seen(node, float(node.call("seconds_until_hit", mc)), seen_now))
	var team := -1
	if world is ArenaWorld:
		team = (world as ArenaWorld).teams.team_of(mc)
	for node in mc.get_parent().get_children():
		if node is Projectile and _shot_at(node as Projectile, team, world):
			soonest = minf(soonest, _if_seen(node, _arrow_arrival(mc, node as Projectile), seen_now))
	_seen = seen_now
	return soonest

func _shot_at(arrow: Projectile, team: int, world: GameWorld) -> bool:
	if team < 0 or not world is ArenaWorld:
		return not arrow.from_player
	var shooter := (world as ArenaWorld).teams.team_of(arrow)
	return shooter >= 0 and shooter != team

## `seconds` if the warning or shot has been in sight for REACTION_SECONDS, INF before that.
func _if_seen(node: Node, seconds: float, seen_now: Dictionary) -> float:
	if seconds == INF:
		return INF
	var id := node.get_instance_id()
	seen_now[id] = _seen.get(id, _clock)
	return seconds if _clock - float(seen_now[id]) >= REACTION_SECONDS else INF

## The same reading of an incoming shot as DonatFighter._arrow_arrival.
func _arrow_arrival(mc: Node2D, arrow: Projectile) -> float:
	var offset := mc.global_position + Vector2(0, -4) - arrow.global_position
	var along := offset.dot(arrow.direction)
	if along < 0.0 or along > arrow.max_distance - arrow._travelled + 4.0:
		return INF
	if absf(offset.dot(arrow.direction.orthogonal())) > ARROW_MISS:
		return INF
	return along / maxf(1.0, arrow.speed)
