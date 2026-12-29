class_name Krizman
extends FlagshipAdmin

## One of the Krizmani, the Republic's assassins, who ambush the Lastans on
## the rock (KrizmaniRockWorld), or their leader Greblo. Their look:
## tools/create_krizmani_concept.py, sprites in assets/art/krizmani/.
##
## - Invisibility potions: most Krizmani are only very hard to see. Greblo starts fully
##   invisible, then his potion decays (potion_opacity); a hit reveals any of them.
##   While the potion works the whole figure shows at HIDDEN_ALPHA (a tenth), without
##   its name, and the party's fighters do not pick them (group "unseen",
##   ArenaTeams); the MC's swings land on them all the same. A hit shows one
##   fully for SEEN_SECONDS, then he drinks again (a violet puff) and fades.
## - Tvrdium armour ("tvrdium" in GameData): a quarter of every melee blow
##   goes back to whoever struck it (Enemy.take_damage).
## - Banishing weapons, deadly to hackers (FlagshipAdmin.try_banish: Opto's
##   shield holds, the MC is a Brine, Istrator armour holds, a glitching hacker
##   passes through, any other hacker of the party is banished out of the
##   fight). Each shows a violet warning first:
##   * "sabres" (the blades): FlagshipAdmin's double strike, every
##     BANISH_EVERY-th one a Banishing slash;
##   * "knives": FlagshipAdmin's volley, every BANISH_EVERY-th throw a
##     Banishing knife at a hacker;
##   * "crossbow": every CROSSBOW_EVERY seconds a violet line towards a hacker
##     in reach (or the nearest of the other team) for CROSSBOW_WARN, then a
##     Banishing bolt along it, as far as BOLT_RANGE;
##   * "lunge" (Greblo): every LUNGE_EVERY seconds a violet line for LUNGE_WARN,
##     then he rushes LUNGE_LENGTH along it with his Banishing blade, and each
##     of the other team he passes takes it (try_banish). Between lunges he
##     fights with his blade. Greblo wears his Istrator armour dulled to grey;
##     he is proud: at WITHDRAW_SHARE of his health he calls his men off and
##     withdraws (escape_line), and the fight is won when his men are down.
## - Dvornik's crossbow (dvornik_crossbow, Greblo on his cruiser, CruiserEscape): the
##   Republic kept it when Dvornik went over to Breecia, and its armourers improved it.
##   Every other power, in place of a lunge, Greblo shoots one of Dvornik's three bolts in
##   turn, each shown first as Dvornik's are: two exploding bolts at once (Dvornik shot one),
##   a volley of VOLLEY_COUNT bolts (his had five), and a turning bolt that bends twice
##   (his bent once). The damage is Dvornik's ("explode_damage", "bolt_damage",
##   "curve_damage" in GameData "greblo").

const HIDDEN_ALPHA := 0.1
const SEEN_SECONDS := 2.5
## Greblo's potion is perfect for a second, then fades over seven more seconds.
const POTION_CLEAR_SECONDS := 1.0
const POTION_DECAY_SECONDS := 7.0
var potion_age := 0.0
const CROSSBOW_EVERY := 4.5
const CROSSBOW_WARN := 0.8
const CROSSBOW_REACH := 260.0
const BOLT_SPEED := 260.0
const BOLT_RANGE := 290.0
const LUNGE_EVERY := 5.0
const LUNGE_WARN := 0.6
const LUNGE_LENGTH := 110.0
const LUNGE_SPEED := 300.0
const LUNGE_REACH := 150.0
const LUNGE_HIT := 14.0
const WITHDRAW_SHARE := 0.25
const SHOTS := ["explode", "volley", "curve"]
const SHOT_REACH := 220.0
## The second exploding bolt lands this far to one side of the first.
const SECOND_RING := 30.0
const VOLLEY_COUNT := 7
const SHOT_LINES := {
	"explode": "Two bolts now. Dvornik only ever managed one.",
	"volley": "Seven, not five. The armourers have been busy.",
	"curve": "It turns twice now. Hide where you like.",
}

## Dvornik's crossbow, improved (see the top).
var dvornik_crossbow := false
var _turn := 0
var _shot := ""
var _shots_fired := 0
## Only the cruiser fight gives him cover. World coordinates, from the map's cover file.
var cover_rects: Array[Rect2] = []
var cover_points := PackedVector2Array()
var cover_bounds := Rect2()
var _cover_grid: AStarGrid2D
var _cover_route := PackedVector2Array()
var _cover_index := 0
var cover_state := ""
var cover_goal := Vector2.INF
var cover_visits := 0
var cover_flanks := 0
var _cover_pending := true
var _cover_left := 0.0
var _cover_again := 0.0
var _cover_origin := Vector2.ZERO
var _rings: Array = []
var _volley_lines: Array = []

var _seen_left := 0.0
## Standing still on a plinth as one of the memorial's stone statues (set_statue):
## his stone sprite, fully shown, until the ambush.
var statue := false
## As a statue he stands up on his plinth, drawn over it: his position is this far above the
## plinth's foot (KrizmaniRockWorld puts him there), and he draws as if standing at its foot.
const STATUE_RAISE := 12
var _art := ""
var _lunge_left := 0.0
var _lunge_dir := Vector2.ZERO
var _lunge_hit: Array = []
var _lunge_hit_bodies: Array = []

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	_art = texture_path
	escape_share = WITHDRAW_SHARE if power == "lunge" else 0.0
	escape_line = "Krizmani, back! ...This isn't finished, Brine. The Republic remembers."
	_show()

## Seen: hit a moment ago, or no longer fighting.
func seen() -> bool:
	return _seen_left > 0.0 or has_escaped or health <= 0 or (enemy_id == "greblo" and potion_opacity() >= 1.0)

## Only Greblo has the improved potion: the rest of the Krizmani keep their faint outline.
func potion_opacity() -> float:
	return clampf((potion_age - POTION_CLEAR_SECONDS) / POTION_DECAY_SECONDS, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	if enemy_id == "greblo":
		var before := potion_opacity()
		potion_age += delta
		if before < 1.0 and potion_opacity() >= 1.0:
			_cover_pending = true
	if _seen_left > 0.0:
		_seen_left -= delta
		if _seen_left <= 0.0 and health > 0 and not has_escaped:
			if cover_points.is_empty():
				_drink()
			else:
				# Reach cover before drinking, rather than fading in front of the player.
				_cover_pending = true
				_seen_left = 0.1
	_show()
	if _lunge_left > 0.0 and health > 0 and not has_escaped:
		_step_lunge(delta)
		return
	if _step_cover(delta):
		return
	super._physics_process(delta)

## Posing as a statue (his "_stone" sprite, as the memorial's statues are drawn), or not.
## A statue can't be hit (nobody knows he's there).
func set_statue(on: bool) -> void:
	statue = on
	if _sprite != null:
		_sprite.texture = load(_art.replace(".png", "_stone.png") if on else _art) as Texture2D
	if on:
		remove_from_group("damageable")
		z_index = 100 + int(global_position.y) + STATUE_RAISE
	elif health > 0 and not is_in_group("damageable"):
		add_to_group("damageable")
	_show()

## How much of him shows, and whether the party's fighters can pick him.
func _show() -> void:
	if _gone:
		return
	if statue:
		modulate.a = 1.0
		if _label != null:
			_label.visible = false
		remove_from_group("unseen")
		return
	modulate.a = 1.0 if seen() else (potion_opacity() if enemy_id == "greblo" else HIDDEN_ALPHA)
	var can_pick := seen() or (enemy_id == "greblo" and modulate.a >= 0.4)
	if _label != null:
		_label.visible = can_pick
	if can_pick and is_in_group("unseen"):
		remove_from_group("unseen")
	elif not can_pick and not is_in_group("unseen"):
		add_to_group("unseen")

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	var was := health
	super.take_damage(amount, source_position)
	if health < was:
		_seen_left = SEEN_SECONDS
		# A hit reveals him even while he moves round cover. He can be followed and cut off.
		if cover_state != "":
			cover_state = ""
			_cover_again = SEEN_SECONDS
			_cover_pending = false
		_show()

## The potion again: a violet puff, and he fades.
func _drink() -> void:
	potion_age = 0.0
	if get_parent() == null:
		return
	var puff := Puff.new(global_position + Vector2(0, -12))
	_fx(puff)

func _power_target() -> Node2D:
	match power:
		"crossbow":
			var hacker := _hacker_in(CROSSBOW_REACH)
			return hacker if hacker != null else _nearest_in(CROSSBOW_REACH)
		"lunge":
			return _nearest_in(SHOT_REACH if _shooting_next() else LUNGE_REACH)
	return super._power_target()

## With Dvornik's crossbow every other power is a shot.
func _shooting_next() -> bool:
	return dvornik_crossbow and _turn % 2 == 1

func _nearest_in(reach: float) -> Node2D:
	var best: Node2D = null
	var best_distance := reach
	for node in _hostiles():
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	return best

func _hacker_in(reach: float) -> Node2D:
	var best: Node2D = null
	var best_distance := reach
	for node in _hostiles():
		if node is RaidSoldier and not node.has_meta("elite_armor") and not OptoFighter.shielded(node):
			var distance := global_position.distance_to(node.global_position)
			if distance < best_distance:
				best = node
				best_distance = distance
	return best

func _begin_power(target: Node2D) -> void:
	if power != "crossbow" and power != "lunge":
		super._begin_power(target)
		return
	if power == "lunge":
		var shooting := _shooting_next()
		_turn += 1
		_shot = ""
		if shooting:
			_begin_shot(target)
			return
	_aim = target.global_position
	velocity = Vector2.ZERO
	facing = (_aim - global_position).normalized()
	var from := global_position + Vector2(0, -12)
	var way := Line2D.new()
	way.default_color = Color(VIOLET, 0.5)
	way.z_index = 899
	if power == "crossbow":
		_warn_left = CROSSBOW_WARN
		_power_cooldown = CROSSBOW_EVERY
		way.width = 2.0
		way.points = PackedVector2Array([from, from + (_aim + Vector2(0, -10) - from).normalized() * BOLT_RANGE])
	else:
		_warn_left = LUNGE_WARN
		_power_cooldown = LUNGE_EVERY
		_lunge_dir = facing
		way.width = 6.0
		way.points = PackedVector2Array([global_position + Vector2(0, -3), global_position + Vector2(0, -3) + _lunge_dir * LUNGE_LENGTH])
		shout("For the Republic!")
	_warn_nodes.append(_fx(way))

func _release() -> void:
	if power != "crossbow" and power != "lunge":
		super._release()
		return
	if _shot != "":
		_release_shot()
		return
	_clear_warning()
	if power == "crossbow":
		var from := global_position + Vector2(0, -12)
		_fx(BanishingBolt.new(self, from, (_aim + Vector2(0, -10) - from).normalized()))
	else:
		_lunge_left = LUNGE_LENGTH
		_lunge_hit.clear()
		# He rushes through people, not round them: only walls stop him.
		for node in _hostiles():
			if node is PhysicsBody2D:
				add_collision_exception_with(node)
				_lunge_hit_bodies.append(node)

## Greblo's lunge: along the line, each of the other team he passes takes the blade.
func _step_lunge(delta: float) -> void:
	var step := minf(LUNGE_SPEED * delta, _lunge_left)
	_lunge_left -= step
	var collision := move_and_collide(_lunge_dir * step)
	for node in _hostiles():
		if not _lunge_hit.has(node) and node.global_position.distance_to(global_position) <= LUNGE_HIT:
			_lunge_hit.append(node)
			try_banish(node)
	if collision != null:
		_lunge_left = 0.0
	if _lunge_left <= 0.0:
		for body in _lunge_hit_bodies:
			if is_instance_valid(body):
				remove_collision_exception_with(body)
		_lunge_hit_bodies.clear()
		var arc := SlashArc.swing(get_parent(), global_position, _lunge_dir, SABRE_REACH, true)
		if arc != null:
			arc.modulate = VIOLET

# ---------- the cruiser's cover ----------

## Whether one of the hangar's obstacles is between these two positions, at floor level.
## The escort and the cargo are physical obstacles too; movement uses the map's normal paths.
func cover_blocks(from: Vector2, to: Vector2) -> bool:
	for rect: Rect2 in cover_rects:
		if rect.has_point(from) or rect.has_point(to):
			return true
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(from, to, corners[i], corners[(i + 1) % 4]) != null:
				return true
	return false

## A reachable place, hidden from the target for shelter, in sight for an attack from another side.
func _cover_destination(target: Node2D, shelter: bool) -> Vector2:
	var world := get_parent().get_parent() as GameWorld
	if world == null or world.tiled_loader == null:
		return Vector2.INF
	# The player can stand in an otherwise clear route. Plan round them as well as the cargo.
	_build_cover_grid(world, target.global_position)
	var best := Vector2.INF
	var route := PackedVector2Array()
	var score := INF
	for point: Vector2 in cover_points:
		if cover_blocks(target.global_position, point) != shelter:
			continue
		if point.distance_to(target.global_position) < 44.0:
			continue
		if not shelter and point.distance_to(_cover_origin) < 50.0:
			continue
		if not world.tiled_loader.is_walkable_position(point):
			continue
		var start := _cover_cell(global_position, true)
		var end := _cover_cell(point)
		if start == Vector2i(-1, -1) or end == Vector2i(-1, -1):
			continue
		var path := _cover_grid.get_point_path(start, end)
		if path.size() < 2 and point.distance_to(global_position) > 10.0:
			continue
		var distance := 0.0
		for i in range(1, path.size()):
			distance += path[i - 1].distance_to(path[i])
		# Stay near enough to fight, and don't walk the length of the hangar just to hide.
		if distance > 420.0:
			continue
		var cost := distance + absf(point.distance_to(target.global_position) - 125.0) * 0.3
		if cost < score:
			score = cost
			best = path[path.size() - 1]
			route = path
	_cover_route = route
	_cover_index = 0
	return best

## The map's basic path grid fits the player's feet; Greblo is wider. Check the corners of his
## 12 x 7 foot shape, with a little room either side, and use right-angle paths round the cargo.
func _build_cover_grid(world: GameWorld, avoid: Vector2) -> void:
	_cover_grid = AStarGrid2D.new()
	_cover_grid.region = Rect2i(Vector2i(cover_bounds.position / 8.0), Vector2i(cover_bounds.size / 8.0))
	_cover_grid.cell_size = Vector2(8, 8)
	_cover_grid.offset = Vector2(4, 4)
	_cover_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_cover_grid.update()
	for y in range(_cover_grid.region.position.y, _cover_grid.region.end.y):
		for x in range(_cover_grid.region.position.x, _cover_grid.region.end.x):
			var cell := Vector2i(x, y)
			var point := _cover_grid.get_point_position(cell)
			var clear := point.distance_to(avoid) >= 20.0
			for offset: Vector2 in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 0), Vector2(8, 0)]:
				if not world.tiled_loader.is_walkable_position(point + offset):
					clear = false
					break
			_cover_grid.set_point_solid(cell, not clear)

func _cover_cell(point: Vector2, from_body: bool = false) -> Vector2i:
	var center := Vector2i(floori(point.x / 8.0), floori(point.y / 8.0))
	var best := Vector2i(-1, -1)
	var distance := INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var cell := center + Vector2i(x, y)
			if not _cover_grid.is_in_boundsv(cell) or _cover_grid.is_point_solid(cell):
				continue
			var next := _cover_grid.get_point_position(cell)
			if from_body and test_move(global_transform, next - global_position):
				continue
			var d := next.distance_squared_to(point)
			if d < distance:
				best = cell
				distance = d
	return best

func _walk_cover(delta: float) -> void:
	while _cover_index < _cover_route.size() and global_position.distance_to(_cover_route[_cover_index]) < 0.8:
		_cover_index += 1
	if _cover_index >= _cover_route.size():
		velocity = Vector2.ZERO
		return
	var way := _cover_route[_cover_index] - global_position
	facing = way.normalized()
	velocity = facing * minf(float(definition.get("speed", 62.0)), way.length() / delta)
	var before := global_position
	move_and_slide()
	if global_position.distance_to(before) < 0.05:
		cover_state = ""
		_cover_again = 0.3
		_cover_pending = true

func _step_cover(delta: float) -> bool:
	if cover_points.is_empty() or health <= 0 or has_escaped or _gone or statue:
		return false
	_cover_again = maxf(0.0, _cover_again - delta)
	# Never interrupt a warned attack. A hit makes him show himself for the full seen time.
	if _warn_left > 0.0 or _lunge_left > 0.0:
		return false
	var target := _nearest_in(420.0)
	if target == null:
		cover_state = ""
		return false
	if cover_state == "" and _cover_again <= 0.0 and (_cover_pending or not seen()):
		cover_goal = _cover_destination(target, true)
		_cover_pending = false
		_cover_again = 8.0
		if cover_goal.is_finite():
			cover_state = "seek"
			_cover_left = 5.0
			_ground_repath_timer = 0.0
		else:
			# If chased into the open, he can't conjure cover. He has to fight there.
			_seen_left = maxf(_seen_left, SEEN_SECONDS)
	if cover_state == "":
		return false
	_cover_left -= delta
	_ground_repath_timer = maxf(0.0, _ground_repath_timer - delta)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_power_cooldown = maxf(0.0, _power_cooldown - delta)
	z_index = 100 + int(global_position.y)
	if _cover_left <= 0.0:
		cover_state = ""
		return false
	match cover_state:
		"seek":
			if global_position.distance_to(cover_goal) < 10.0 and cover_blocks(target.global_position, global_position):
				_cover_origin = global_position
				cover_visits += 1
				_seen_left = 0.0
				_drink()
				_show()
				cover_state = "hide"
				_cover_left = 0.65
				velocity = Vector2.ZERO
			else:
				_walk_cover(delta)
		"hide":
			velocity = Vector2.ZERO
			# Leave the cover before the hide timer runs out, to choose the next position.
			if _cover_left <= 0.1 or not cover_blocks(target.global_position, global_position):
				cover_goal = _cover_destination(target, false)
				if not cover_goal.is_finite():
					cover_state = ""
				else:
					cover_state = "flank"
					_cover_left = 5.0
					_ground_repath_timer = 0.0
		"flank":
			if global_position.distance_to(cover_goal) < 10.0:
				cover_flanks += 1
				cover_state = ""
				_cover_pending = false
				_cover_again = 8.0
				# His next attack still has its ordinary warning.
				_power_cooldown = minf(_power_cooldown, 0.25)
			else:
				_walk_cover(delta)
	return true

# ---------- Dvornik's crossbow ----------

func _begin_shot(target: Node2D) -> void:
	_aim = target.global_position
	velocity = Vector2.ZERO
	facing = (_aim - global_position).normalized()
	_power_cooldown = CROSSBOW_EVERY
	_shot = SHOTS[_shots_fired % SHOTS.size()]
	_shots_fired += 1
	if _shots_fired <= SHOTS.size():
		# He shows off the new bolts: out of the potion while he says so.
		_seen_left = maxf(_seen_left, SEEN_SECONDS)
		_show()
		shout(SHOT_LINES[_shot])
	match _shot:
		"explode":
			_warn_left = Dvornik.EXPLODE_WARN
			_rings.clear()
			var side := facing.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
			for at: Vector2 in [_aim, _aim + side * SECOND_RING]:
				var ring := Dvornik.RedRing.new()
				ring.radius = Dvornik.EXPLODE_RADIUS
				ring.position = at
				_fx(ring)
				_rings.append(ring)
		"volley":
			_warn_left = Dvornik.VOLLEY_WARN
			_volley_lines.clear()
			var aim := (_aim - global_position).normalized()
			var holder := Node2D.new()
			holder.position = global_position
			holder.z_index = 899
			for i in VOLLEY_COUNT:
				var direction := aim.rotated(deg_to_rad(Dvornik.VOLLEY_SPREAD_DEGREES * (i - (VOLLEY_COUNT - 1) / 2.0)))
				_volley_lines.append(direction)
				var line := Line2D.new()
				line.width = 1.0
				line.default_color = Color(Dvornik.LAVENDER, 0.45)
				line.points = PackedVector2Array([Vector2(0, -4), direction * Dvornik.VOLLEY_RANGE + Vector2(0, -4)])
				holder.add_child(line)
			_warn_nodes.append(_fx(holder))
		"curve":
			# It flies by itself once its dotted way has shown (Dvornik.TurningBolt).
			_warn_left = Dvornik.CURVE_WARN
			var from := global_position + Vector2(0, -8)
			var to := _aim + Vector2(0, -4)
			var along := to - from
			var bend := along.normalized().orthogonal() * Dvornik.CURVE_BEND * (1.0 if randf() < 0.5 else -1.0)
			var first := from + along / 3.0 + bend
			var second := from + along * 2.0 / 3.0 - bend
			var bolt := Dvornik.TurningBolt.new()
			bolt.path = PackedVector2Array([from, first, second, to + (to - second).normalized() * 50.0])
			bolt.damage = int(definition.get("curve_damage", 22))
			bolt.wait = Dvornik.CURVE_WARN
			_fx(bolt)

func _release_shot() -> void:
	_clear_warning()
	match _shot:
		"explode":
			for ring: Dvornik.RedRing in _rings:
				if not is_instance_valid(ring):
					continue
				var boom := Dvornik.ExplodingBolt.new()
				boom.from = global_position + Vector2(0, -12)
				boom.to = ring.position
				boom.damage = int(definition.get("explode_damage", 32))
				boom.ring = ring
				_fx(boom)
			_rings.clear()
		"volley":
			for direction: Vector2 in _volley_lines:
				var bolt := Projectile.new()
				get_parent().add_child(bolt)
				bolt.configure(global_position + Vector2(0, -4), direction, int(definition.get("bolt_damage", 15)), Dvornik.VOLLEY_SPEED, Dvornik.VOLLEY_RANGE, false)
				bolt.collision_mask |= SmokvaBrawler.DASH_BLOCKERS
				for child in bolt.get_children():
					if child is Polygon2D:
						(child as Polygon2D).color = Dvornik.LAVENDER
			_volley_lines.clear()
	_shot = ""

## The crossbow's Banishing bolt: flies straight and lands on the first of the other team it meets.
class BanishingBolt extends Node2D:
	var krizman: Krizman
	var direction := Vector2.RIGHT
	var travelled := 0.0

	func _init(by: Krizman, start: Vector2, dir: Vector2) -> void:
		krizman = by
		position = start
		direction = dir
		rotation = dir.angle()
		z_index = 900

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(krizman) or not krizman.is_physics_processing():
			if not is_instance_valid(krizman):
				queue_free()
			return
		var step := Krizman.BOLT_SPEED * delta
		position += direction * step
		travelled += step
		var shield := FlagshipAdmin.at_shield(get_tree(), position)
		if shield != null:
			krizman._words(shield, "The shield holds")
			queue_free()
			return
		for node in krizman._hostiles():
			if (node.global_position + Vector2(0, -10)).distance_to(position) <= FlagshipAdmin.STAR_HIT + 2.0:
				krizman.try_banish(node)
				queue_free()
				return
		if travelled >= Krizman.BOLT_RANGE:
			queue_free()

	func _draw() -> void:
		draw_line(Vector2(-7, 0), Vector2(3, 0), Color("4a3a30"), 1.5)
		draw_line(Vector2(3, 0), Vector2(6, 0), FlagshipAdmin.VIOLET, 2.0)
		draw_circle(Vector2(5, 0), 2.0, Color(FlagshipAdmin.VIOLET, 0.5))

## The potion taking hold: a violet puff that spreads and fades.
class Puff extends Node2D:
	var life := 0.5

	func _init(at: Vector2) -> void:
		position = at
		z_index = 901

	func _process(delta: float) -> void:
		life -= delta
		queue_redraw()
		if life <= 0.0:
			queue_free()

	func _draw() -> void:
		var k := 1.0 - life / 0.5
		draw_circle(Vector2.ZERO, 5.0 + 9.0 * k, Color(FlagshipAdmin.VIOLET, 0.45 * (1.0 - k)))
