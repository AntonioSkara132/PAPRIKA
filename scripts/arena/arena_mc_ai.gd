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
## Targets come from the world's nearest_hostile, as for the companions.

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

var rng := RandomNumberGenerator.new()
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
	var target := world.nearest_hostile(mc.global_position, INF)
	if target == null:
		mc.velocity = Vector2.ZERO
		return
	if _retreat_left > 0.0:
		_retreat_left -= delta
		var away := mc.global_position - target.global_position
		_walk(mc, world, mc.global_position + (away.normalized() if away.length() > 1.0 else Vector2.LEFT) * 24.0)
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

## Seconds until the soonest hit he has had time to see coming, INF when none.
func _seconds_to_next_hit(mc: Player, world: GameWorld) -> float:
	var soonest := INF
	var seen_now := {}
	for node in mc.get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and not node is ArenaProxy and (node as Enemy).health > 0 and mc.global_position.distance_to((node as Node2D).global_position) <= THREAT_SIGHT:
			soonest = minf(soonest, _if_seen(node, (node as Enemy).seconds_until_hit(mc), seen_now))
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
func _arrow_arrival(mc: Player, arrow: Projectile) -> float:
	var offset := mc.global_position + Vector2(0, -4) - arrow.global_position
	var along := offset.dot(arrow.direction)
	if along < 0.0 or along > arrow.max_distance - arrow._travelled + 4.0:
		return INF
	if absf(offset.dot(arrow.direction.orthogonal())) > ARROW_MISS:
		return INF
	return along / maxf(1.0, arrow.speed)
