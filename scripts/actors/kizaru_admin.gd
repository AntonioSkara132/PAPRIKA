class_name KizaruAdmin
extends SmokvaBrawler

## Dvornik's two Admins, who wait for the party on the bridge of his Istrator
## ship with Krešo chained to the wheel in the middle of the room. Each is at
## Martin's level (GameData "admin_zvonko", "admin_mladen"). Each power shows a
## warning first, and each leaves the Admin open afterwards:
##
## - Zvonko (admin_zvonko), the showman, talks like a sports announcer and keeps
##   score out loud. He throws his two clubs, Mirko and Slavko. A red line
##   (Club, THROW_WARN_SECONDS) shows the club's way: out, one bounce off the
##   first wall or pillar on it, and on to THROW_RANGE in all. Then the club
##   flies it and comes back to his hand, hitting whoever it meets on the way
##   for club_damage, once each. After a club hits someone he stops to bow to
##   the crowd for BOW_SECONDS and can be hit freely. With a club in hand he
##   keeps THROW_DISTANCE off; with both out he fights with ordinary blows.
## - Mladen (admin_mladen), the rule-follower, quotes regulations.
##   - The seal: a navy and gold ring (SealRing) under a target for
##     SEAL_WARN_SECONDS, then whoever still stands in it is sealed for
##     KizaruSeal.SECONDS and cannot use powers (KizaruSeal, which every party
##     power asks). Stepping out of the ring dodges it, and so does an Evade
##     running when the stamp comes down; Mladen's seconds_until_hit gives
##     the time left on a ring, so Donat's AI and the arena bot can time one. He seals whoever last used a power near him first, then the
##     body the player is in, then Opto.
##   - The rule book: when a party member uses a power within RULE_SIGHT, he
##     stops to look the rule up for READ_SECONDS and shouts the article
##     (ARTICLES). He is open while he reads, and does it at most once every
##     READ_COOLDOWN.
##
## As a pair (`partner`, which the world sets on both, or `pair`):
## - They cover each other's pauses. When Zvonko bows, Mladen seals whoever is
##   attacking him (the party member nearest to Zvonko, within COVER_RANGE),
##   at most once every COVER_SEAL_GAP. When Mladen reads, Zvonko throws at
##   whoever is nearest to Mladen within COVER_RANGE.
## - Combo: when Mladen's seal lands, Zvonko throws every club in his hand at
##   the sealed body, the second SECOND_CLUB_DELAY after the first so the
##   player's short invulnerability after a hit does not stop it. The sealed
##   body cannot Evade it.
## - Krešo: the world gives his place (`kreso_point`, and the Hostage node in
##   `kreso` for his shouts). A club that passes within KRESO_HIT_RADIUS of him
##   bonks him (he shouts, takes no damage, and cannot be killed) and turns
##   back. Mladen stops to write Zvonko up and Zvonko stops to argue, both
##   open for KRESO_PAUSE_SECONDS. So Zvonko's own throws keep KRESO_AVOID off
##   him: with Krešo on the line to a target he picks another target or walks
##   round. Throws made to cover Mladen, combos and the solo show take the
##   clearest line they can, and the bounce or the way back can still find him.
## - When one is beaten the other changes. Zvonko alone puts on a solo show:
##   he throws both clubs at once, SOLO_SPREAD_DEGREES apart, and bows for
##   SOLO_BOW_SECONDS only. Mladen alone declares emergency regulations: he
##   seals two people at once, every EMERGENCY_SEAL_COOLDOWN, and no longer
##   stops to read.
## Nobody dies: at 0 health an Admin sits down where he is, out of the fight,
## and `beaten` is emitted.
##
## Holding the fight for a scene: `hold(root, on)` stops or starts the Admins,
## their clubs, the seal rings and the seals on party bodies. `clear_effects(root)`
## takes clubs, rings and seals away (for a restart or the end of the fight).

signal beaten(admin: KizaruAdmin)

const ART := "res://assets/art/kizaru/%s.png"
const KINDS := ["zvonko", "mladen"]
const KRESO_ART := "res://assets/art/kizaru/kreso_chained.png"

# ---------- Zvonko ----------
const CLUB_NAMES := ["Mirko", "Slavko"]
const THROW_WARN_SECONDS := 0.6
const THROW_COOLDOWN := 2.4
## Zvonko throws at targets between THROW_MIN and THROW_REACH away.
const THROW_MIN := 40.0
const THROW_REACH := 170.0
## How far a club flies before it turns back, the bounce included.
const THROW_RANGE := 210.0
## A bounce sends the club on at least this far.
const BOUNCE_MIN := 40.0
const THROW_DISTANCE := 90.0
const THROW_OPEN_SECONDS := 0.25
const CLUB_SPEED := 210.0
const CLUB_RETURN_SPEED := 180.0
const CLUB_HIT_RADIUS := 9.0
const SECOND_CLUB_DELAY := 0.7
const SOLO_SPREAD_DEGREES := 12.0
const BOW_SECONDS := 1.5
const SOLO_BOW_SECONDS := 0.8
## How long Zvonko walks round after Krešo stood on his line.
const REPOSITION_SECONDS := 0.8
## The angles tried, in degrees, for a throw that has to go off (cover, combo).
const AIM_TRIES := [0.0, 8.0, -8.0, 16.0, -16.0]

# ---------- Mladen ----------
const SEAL_WARN_SECONDS := 0.9
const SEAL_RADIUS := 14.0
const SEAL_RANGE := 170.0
const SEAL_COOLDOWN := 7.0
const EMERGENCY_SEAL_COOLDOWN := 5.0
const SEAL_OPEN_SECONDS := 0.4
const READ_SECONDS := 2.0
const READ_COOLDOWN := 8.0
const RULE_SIGHT := 160.0
## A power used this recently makes its user Mladen's first choice for the seal.
const POWER_MEMORY_SECONDS := 5.0

# ---------- the pair ----------
const COVER_RANGE := 70.0
const COVER_SEAL_GAP := 3.0
const KRESO_AVOID := 20.0
const KRESO_HIT_RADIUS := 10.0
const KRESO_PAUSE_SECONDS := 2.0
## A second bonk within this long of the first does not start a second pause.
const KRESO_HIT_GAP := 1.0
## What a club's way is planned against: walls and the room's furniture.
const BLOCKERS := 1 | 16

const ARTICLES := {
	"evade": "Article 31: no glitching indoors!",
	"combo": "Article 32: one blow per person per turn!",
	"dash": "Article 33: no running on the bridge!",
	"ring": "Article 40: rings are for fingers!",
	"small_ring": "Article 40b: small rings too!",
	"shield": "Article 41: no bubbles without a permit!",
	"golden_armor": "Article 42: gold is for officers only!",
	"leap": "Article 18: feet stay on the floor!",
}
const BANTER := {
	"admin_zvonko": ["Folks, it's a double-header!", "Mirko's warming up!", "What a crowd tonight!", "Slavko never misses. Mostly."],
	"admin_mladen": ["Article 9: boarders are to wipe their feet.", "This is all going in the report.", "Article 14: hostages at arm's length.", "Form 7B, in triplicate."],
}
const SCORE_LINES := ["%s scores! Ten points!", "Ten points! That's %d on the board!", "%s, right on the money!", "And the crowd goes wild!"]
const BEATEN_LINES := {
	"admin_zvonko": "And the crowd goes... quiet. Fair.",
	"admin_mladen": "I'll file a complaint. From down here.",
}

## Out of the fight, sitting on the floor.
var sitting := false
## Who Mladen's rule book reacts to. Empty in the story, where every body that
## uses a power is on the party's side; the hacker arena sets it so that a
## power used by the Admins' own teammates is not looked up.
var opposes: Callable
## The other Admin; set by the world on both, or by `pair`.
var partner: KizaruAdmin
## Where Krešo is chained; Vector2.INF when he is not in the room.
var kreso_point := Vector2.INF
## Krešo's node (Hostage), if the world has one, for his shouts. Optional.
var kreso: Node2D
## Zvonko: clubs in his hand, and those in the air.
var clubs_in_hand := 2
var clubs: Array[Club] = []
var score := 0
## Times a club bonked Krešo.
var kreso_hits := 0
## Counts for tests and balance runs: bodies sealed and rule-book stops
## (Mladen), combos and cover moves (each Admin).
var seals_landed := 0
var reads := 0
var combos := 0
var covers := 0
## "throw", "bow", "seal", "read", "write_up", "argue": the power or pause under way.
var _power := ""
var _banter_wait := 4.0
var _throw_cooldown := 1.2
var _reposition := 0.0
var _bow_pending := false
var _next_club := 0
## A sealed body Zvonko throws at as soon as he has a club, while it is sealed.
var _combo_target: Node2D
## Whom to seal or throw at to cover the partner's pause, and until when.
var _cover_target: Node2D
var _cover_left := 0.0
var _cover_seal_gap := 0.0
var _seal_cooldown := 2.0
var _read_cooldown := 0.0
var _rings: Array[SealRing] = []
var _last_power_user: Node2D
var _last_power_age := INF
var _kreso_gap := 0.0
var _book: Node2D
## True when Mladen's last seal of his own choosing went on the body the player is in.
var _sealed_player_last := false

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	_banter_wait = _rng.randf_range(3.0, 6.0)
	if kind == "admin_mladen":
		clubs_in_hand = 0
	add_to_group("kizaru_admin")

## An Admin by kind ("zvonko" or "mladen"). `stable_id` replaces the story's
## persistent id (the hacker arena gives each round its own).
static func create(kind: String, at: Vector2, stable_id: String = "") -> KizaruAdmin:
	var admin := KizaruAdmin.new()
	admin.name = "Admin" + kind.capitalize()
	admin.configure("admin_" + kind, ART % kind, at, stable_id if stable_id != "" else "story_kizaru_admin_" + kind)
	return admin

## Makes the two partners of each other and tells both where Krešo is.
static func pair(zvonko: KizaruAdmin, mladen: KizaruAdmin, at_kreso: Vector2, hostage: Node2D = null) -> void:
	zvonko.partner = mladen
	mladen.partner = zvonko
	for admin in [zvonko, mladen]:
		admin.kreso_point = at_kreso
		admin.kreso = hostage

func kind() -> String:
	return enemy_id.trim_prefix("admin_")

func is_zvonko() -> bool:
	return enemy_id == "admin_zvonko"

func is_mladen() -> bool:
	return enemy_id == "admin_mladen"

## True when the partner is beaten or missing: Zvonko's solo show, Mladen's
## emergency regulations.
func alone() -> bool:
	return not is_instance_valid(partner) or partner.sitting

## Stopped by his own power or by Krešo: bowing, reading, writing up or arguing.
func is_open() -> bool:
	return not sitting and _power in ["bow", "read", "write_up", "argue"]

func power() -> String:
	return _power

## True while Opto's ring cannot touch this Admin.
func out_of_reach() -> bool:
	return sitting

func _standing_partner() -> KizaruAdmin:
	return partner if is_instance_valid(partner) and not partner.sitting and partner.health > 0 else null

func _physics_process(delta: float) -> void:
	if sitting or health <= 0:
		return
	_tick_admin(delta)
	if power_state == Power.NONE and _team_move():
		z_index = 100 + int(global_position.y)
		return
	super._physics_process(delta)

func _tick_admin(delta: float) -> void:
	_throw_cooldown = maxf(0.0, _throw_cooldown - delta)
	_reposition = maxf(0.0, _reposition - delta)
	_seal_cooldown = maxf(0.0, _seal_cooldown - delta)
	_read_cooldown = maxf(0.0, _read_cooldown - delta)
	_cover_seal_gap = maxf(0.0, _cover_seal_gap - delta)
	_kreso_gap = maxf(0.0, _kreso_gap - delta)
	_last_power_age += delta
	_cover_left = maxf(0.0, _cover_left - delta)
	if _cover_left <= 0.0:
		_cover_target = null
	if is_instance_valid(_combo_target) and not KizaruSeal.on(_combo_target):
		_combo_target = null
	clubs = clubs.filter(func(club: Variant) -> bool: return is_instance_valid(club) and not club.is_queued_for_deletion())
	_banter_wait -= delta
	if _banter_wait <= 0.0:
		_banter_wait = _rng.randf_range(8.0, 12.0)
		if power_state == Power.NONE:
			var lines: Array = BANTER[enemy_id]
			shout(String(lines[_rng.randi() % lines.size()]))

## What the pair asks of this Admin before anything else: Zvonko's combo on a
## sealed body and his cover throw for Mladen, Mladen's cover seal for Zvonko.
func _team_move() -> bool:
	if is_zvonko():
		if clubs_in_hand > 0 and _usable(_combo_target):
			var target := _combo_target
			_combo_target = null
			combos += 1
			shout("Sealed and delivered! Mirko, Slavko, go!" if clubs_in_hand > 1 else "Sealed and delivered!")
			_throw_at(target, clubs_in_hand, false, true)
			return true
		if clubs_in_hand > 0 and _usable(_cover_target):
			var target := _cover_target
			_cover_target = null
			_cover_left = 0.0
			covers += 1
			shout("Hands off the referee!")
			_throw_at(target, 1, false, true)
			return true
	elif is_mladen():
		if _usable(_cover_target) and global_position.distance_to(_cover_target.global_position) <= SEAL_RANGE:
			var target := _cover_target
			_cover_target = null
			_cover_left = 0.0
			_cover_seal_gap = COVER_SEAL_GAP
			_seal_cooldown = maxf(_seal_cooldown, SEAL_COOLDOWN * 0.5)
			covers += 1
			_start_seal([target])
			shout("Article 7: no hitting a man while he bows!")
			return true
	return false

## A party member that is standing, seen and in the tree. Untyped, because a
## remembered target can be freed (the hacker arena frees beaten hackers).
func _usable(body) -> bool:
	return is_instance_valid(body) and not body.is_queued_for_deletion() and body.visible and body.is_in_group("party_target")

func _party() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate is Node2D and _usable(candidate as Node2D):
			out.append(candidate as Node2D)
	return out

## Whoever stands within reach is hit first; otherwise the world's focus, then the nearest.
func _nearest_target() -> Node2D:
	var adjacent: Node2D
	var best := _attack_reach() + CAUGHT_MARGIN
	for body in _party():
		var distance := global_position.distance_to(body.global_position)
		if distance <= best:
			adjacent = body
			best = distance
	if adjacent != null:
		return adjacent
	return super._nearest_target()

# ---------- choosing a power ----------

func _try_power(target: Node2D) -> bool:
	if is_zvonko():
		return _try_throw()
	if is_mladen() and _seal_cooldown <= 0.0:
		var targets := _seal_choice(2 if alone() else 1)
		if not targets.is_empty():
			var world := get_tree().get_first_node_in_group("game_world")
			var controlled: Node = world.call("controlled_actor") if world != null and world.has_method("controlled_actor") else null
			_sealed_player_last = controlled in targets
			_start_seal(targets)
			return true
	return false

## Zvonko keeps THROW_DISTANCE off while he has a club in hand, and walks round
## when Krešo stood between him and his target. With both clubs out, or with
## someone in reach, he fights up close.
func _move_between_attacks(target: Node2D, delta: float) -> bool:
	var distance := global_position.distance_to(target.global_position)
	if distance <= _attack_reach() + CAUGHT_MARGIN or not is_zvonko() or clubs_in_hand <= 0:
		return false
	_circle(target, THROW_DISTANCE, 1.1 if _reposition > 0.0 else 0.85, delta)
	_tick(delta, distance)
	return true

func _step_power(delta: float) -> void:
	match _power:
		"throw":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				power_state = Power.OPEN
				_power_time = THROW_OPEN_SECONDS
			elif power_state == Power.OPEN and _power_time <= 0.0:
				_end_power()
		"seal":
			velocity = Vector2.ZERO
			if power_state == Power.WARN and _power_time <= 0.0:
				_release_seal()
			elif power_state == Power.OPEN and _power_time <= 0.0:
				_end_power()
		"bow", "read", "write_up", "argue":
			velocity = Vector2.ZERO
			if _power_time <= 0.0:
				_end_power()
		_:
			super._step_power(delta)

func _end_power() -> void:
	super._end_power()
	_sprite.position = _sprite_rest()
	_sprite.rotation = 0.0
	_sprite.scale = Vector2.ONE
	_put_book_away()
	_power = ""
	if _bow_pending and not sitting:
		_start_bow()

## The opening after a power or a pause: he stands still, dimmed, for `seconds`.
func _open(seconds: float, what: String) -> void:
	_power = what
	power_state = Power.OPEN
	_power_time = seconds
	velocity = Vector2.ZERO
	state = State.CHASE
	_sprite.modulate = Color(0.72, 0.72, 0.86)

## Ends whatever he was doing, for a pause that cannot wait (Krešo).
func _drop_power() -> void:
	for ring in _rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_rings.clear()
	_clear_warning()
	_put_book_away()
	_sprite.scale = Vector2.ONE
	_sprite.position = _sprite_rest()
	_power = ""
	power_state = Power.NONE

## Adds his clubs and Mladen's seal rings to Enemy.seconds_until_hit, so
## Donat's evade and the arena bot can read them.
func seconds_until_hit(target: Node2D) -> float:
	var soonest := super.seconds_until_hit(target)
	for club in clubs:
		if is_instance_valid(club):
			soonest = minf(soonest, club.seconds_to(target.global_position))
	if _power == "seal" and power_state == Power.WARN:
		for ring in _rings:
			if is_instance_valid(ring) and ring.covers(target.global_position):
				soonest = minf(soonest, maxf(0.0, _power_time))
	return soonest

# ---------- Zvonko's clubs ----------

## A normal throw: at the nearest party member in reach whose line keeps off
## Krešo and reaches them before a wall. With Krešo in the way of everyone in
## reach he walks round for REPOSITION_SECONDS.
func _try_throw() -> bool:
	if clubs_in_hand <= 0 or _throw_cooldown > 0.0:
		return false
	var candidates := _party()
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool: return global_position.distance_to(a.global_position) < global_position.distance_to(b.global_position))
	var blocked_by_kreso := false
	for body in candidates:
		var distance := global_position.distance_to(body.global_position)
		if distance < THROW_MIN or distance > THROW_REACH:
			continue
		var direction := (body.global_position - global_position).normalized()
		var lines := _solo_lines(direction) if alone() and clubs_in_hand > 1 else [direction]
		var path := plan_path(direction)
		if not _passes(path, body.global_position, CLUB_HIT_RADIUS - 2.0):
			continue
		var clear := true
		for line: Vector2 in lines:
			if _near_kreso(plan_path(line)):
				clear = false
		if not clear:
			blocked_by_kreso = true
			continue
		_throw_lines(lines, alone())
		return true
	if blocked_by_kreso and _reposition <= 0.0:
		_reposition = REPOSITION_SECONDS
		_turn_round()
		if _rng.randf() < 0.3:
			shout("Can't hit the hostage, folks! House rules.")
	return false

## The two lines of the solo show, SOLO_SPREAD_DEGREES apart round `direction`.
func _solo_lines(direction: Vector2) -> Array:
	var half := deg_to_rad(SOLO_SPREAD_DEGREES * 0.5)
	return [direction.rotated(-half), direction.rotated(half)]

## A throw that has to go off (combo, cover): `count` clubs at `target`, on the
## clearest line of AIM_TRIES that still reaches them, or straight at them
## when every line passes Krešo.
func _throw_at(target: Node2D, count: int, solo: bool, staggered: bool) -> void:
	var straight := (target.global_position - global_position).normalized()
	if straight == Vector2.ZERO:
		straight = Vector2.RIGHT
	var chosen := straight
	for degrees: float in AIM_TRIES:
		var direction := straight.rotated(deg_to_rad(degrees))
		var path := plan_path(direction)
		if _passes(path, target.global_position, CLUB_HIT_RADIUS - 2.0) and not _near_kreso(path):
			chosen = direction
			break
	var lines := []
	for i in mini(count, clubs_in_hand):
		lines.append(chosen)
	_throw_lines(lines, solo, staggered)

## Throws one club along each of `lines`, with the red line first.
func _throw_lines(lines: Array, solo: bool, staggered: bool = false) -> void:
	if lines.is_empty():
		return
	_power = "throw"
	power_state = Power.WARN
	_power_time = THROW_WARN_SECONDS
	_throw_cooldown = THROW_COOLDOWN
	state = State.CHASE
	velocity = Vector2.ZERO
	for i in lines.size():
		if clubs_in_hand <= 0:
			break
		var club := Club.new()
		club.thrower = self
		club.club_name = CLUB_NAMES[_next_club % CLUB_NAMES.size()]
		_next_club += 1
		club.damage = int(definition.get("club_damage", 20))
		club.path = plan_path(lines[i])
		club.wait = THROW_WARN_SECONDS + (SECOND_CLUB_DELAY * i if staggered else 0.0)
		get_parent().add_child(club)
		clubs.append(club)
		clubs_in_hand -= 1
	if solo:
		shout("Solo show! Both of them!")
	# He winds up.
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2(1.08, 1.05), THROW_WARN_SECONDS * 0.8)
	tween.tween_property(_sprite, "scale", Vector2.ONE, 0.08)

## The way a club thrown from here along `direction` goes: out to the first
## wall or furniture, one bounce off it, and on, THROW_RANGE in all; or
## straight out THROW_RANGE when nothing is in the way.
func plan_path(direction: Vector2) -> PackedVector2Array:
	var origin := global_position
	direction = direction.normalized()
	var exclude: Array[RID] = [get_rid()]
	if is_instance_valid(partner):
		exclude.append(partner.get_rid())
	var space := get_world_2d().direct_space_state
	var first := space.intersect_ray(PhysicsRayQueryParameters2D.create(origin, origin + direction * THROW_RANGE, BLOCKERS, exclude))
	if first.is_empty():
		return PackedVector2Array([origin, origin + direction * THROW_RANGE])
	var normal: Vector2 = first["normal"]
	var bounce: Vector2 = Vector2(first["position"]) + normal * 3.0
	var after := direction.bounce(normal).normalized()
	var rest := maxf(BOUNCE_MIN, THROW_RANGE - origin.distance_to(bounce))
	var second := space.intersect_ray(PhysicsRayQueryParameters2D.create(bounce, bounce + after * rest, BLOCKERS, exclude))
	var end := bounce + after * rest
	if not second.is_empty():
		end = Vector2(second["position"]) - after * 3.0
	return PackedVector2Array([origin, bounce, end])

## True when `path`, or its way back to Zvonko, passes within KRESO_AVOID of Krešo.
func _near_kreso(path: PackedVector2Array) -> bool:
	if not kreso_point.is_finite():
		return false
	var with_return := path.duplicate()
	with_return.append(global_position)
	return _passes(with_return, kreso_point, KRESO_AVOID)

static func _passes(path: PackedVector2Array, point: Vector2, radius: float) -> bool:
	for i in path.size() - 1:
		if Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1]).distance_to(point) <= radius:
			return true
	return false

## A club came back to his hand.
func catch_club(club: Club) -> void:
	clubs.erase(club)
	if not sitting:
		clubs_in_hand = mini(clubs_in_hand + 1, CLUB_NAMES.size())

## A club hit `body`: the score goes up and he bows, once whatever he is doing ends.
func club_landed(club: Club, body: Node2D) -> void:
	if sitting:
		return
	score += 10
	var line := String(SCORE_LINES[(score / 10 - 1) % SCORE_LINES.size()])
	shout(line % club.club_name if line.count("%s") == 1 else (line % score if line.count("%d") == 1 else line))
	if _power == "bow":
		return
	if power_state == Power.NONE or (_power == "throw" and power_state == Power.OPEN):
		_start_bow()
	else:
		_bow_pending = true

func _start_bow() -> void:
	_bow_pending = false
	_drop_power()
	_open(SOLO_BOW_SECONDS if alone() else BOW_SECONDS, "bow")
	# He bends at the waist, hat in hand.
	_sprite.scale = Vector2(1.0, 0.86)
	_sprite.position = _sprite_rest() + Vector2(0, _sprite.texture.get_height() * 0.14 if _sprite.texture != null else 4.0)
	var mate := _standing_partner()
	if mate != null:
		mate.cover_bow(self)

## A club bonked Krešo: he shouts, Mladen writes Zvonko up and Zvonko argues.
func club_hit_kreso(_club: Club) -> void:
	kreso_hits += 1
	if is_instance_valid(kreso) and kreso.has_method("bonk"):
		kreso.call("bonk")
	if _kreso_gap > 0.0 or sitting:
		return
	_kreso_gap = KRESO_HIT_GAP
	var mate := _standing_partner()
	if mate != null:
		mate.write_up(self)
	_argue(mate != null)

func _argue(with_mladen: bool) -> void:
	_bow_pending = false
	_drop_power()
	_open(KRESO_PAUSE_SECONDS, "argue")
	shout("It bounced! Bounces don't count!" if with_mladen else "Sorry, Krešo! Nothing personal!")
	var shake := create_tween().set_loops(4)
	shake.tween_property(_sprite, "position:x", _sprite_rest().x + 1.5, 0.12)
	shake.tween_property(_sprite, "position:x", _sprite_rest().x - 1.5, 0.12)

# ---------- Mladen's seal ----------

## Up to `count` party members to seal, unsealed and within SEAL_RANGE: whoever
## last used a power near him first, then the body the player is in, then Opto,
## then the nearest. After a seal of his own choosing on the body the player is
## in, the next one goes to a companion if one is in range, so the seals and
## Zvonko's combos that follow them do not all fall on the player.
func _seal_choice(count: int) -> Array[Node2D]:
	var world := get_tree().get_first_node_in_group("game_world")
	var controlled: Node = world.call("controlled_actor") if world != null and world.has_method("controlled_actor") else null
	var scored := []
	for body in _party():
		var distance := global_position.distance_to(body.global_position)
		if distance > SEAL_RANGE or KizaruSeal.on(body):
			continue
		var value := -distance / 10.0
		if body == _last_power_user and _last_power_age <= POWER_MEMORY_SECONDS:
			value += 100.0
		if body == controlled:
			value += -200.0 if _sealed_player_last else 50.0
		if body is OptoFighter:
			value += 20.0
		scored.append([value, body])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array[Node2D] = []
	for entry in scored:
		if out.size() < count:
			out.append(entry[1])
	return out

func _start_seal(targets: Array[Node2D]) -> void:
	_drop_power()
	_power = "seal"
	power_state = Power.WARN
	_power_time = SEAL_WARN_SECONDS
	_seal_cooldown = EMERGENCY_SEAL_COOLDOWN if alone() else SEAL_COOLDOWN
	state = State.CHASE
	velocity = Vector2.ZERO
	for body in targets:
		var ring := SealRing.new()
		ring.position = body.global_position
		get_parent().add_child(ring)
		_rings.append(ring)
	if targets.size() > 1:
		shout("Emergency regulations! Two at a time!")
	elif _rng.randf() < 0.5:
		shout("Hold still for the seal.")
	# He raises the stamp.
	create_tween().tween_property(_sprite, "position:y", _sprite_rest().y - 2.0, SEAL_WARN_SECONDS * 0.8)

## Whoever still stands in a ring is sealed; Zvonko throws at the first of them.
func _release_seal() -> void:
	var sealed: Array[Node2D] = []
	var dodged := false
	for ring in _rings:
		if not is_instance_valid(ring):
			continue
		for body in _party():
			if ring.covers(body.global_position) and _phasing(body):
				dodged = true
			elif ring.covers(body.global_position) and not sealed.has(body):
				KizaruSeal.apply(body)
				sealed.append(body)
				seals_landed += 1
		ring.stamp()
	_rings.clear()
	_sprite.position = _sprite_rest()
	power_state = Power.OPEN
	_power_time = SEAL_OPEN_SECONDS
	if sealed.is_empty():
		if dodged:
			shout("Hey! You can't glitch out of a stamp!")
		return
	shout("Sealed. Stamped. Filed.")
	var mate := _standing_partner()
	if mate != null and mate.is_zvonko():
		mate.combo_on(sealed[0])

## True while `body` is phasing in an Evade (the player's body or Donat).
static func _phasing(body: Node) -> bool:
	if body.has_method("is_phasing") and body.call("is_phasing"):
		return true
	return body.has_method("evading") and body.call("evading")

## The rings Mladen has on the floor now.
func seal_rings() -> Array[SealRing]:
	return _rings

# ---------- Mladen's rule book ----------

## A party member used a power (KizaruSeal.power_used). Within RULE_SIGHT, and
## unless he is busy, on cooldown or under emergency regulations, Mladen stops
## to look it up.
func notice_power(body: Node2D, power_used: String) -> void:
	if not is_mladen() or sitting or health <= 0 or not is_instance_valid(body):
		return
	if opposes.is_valid() and not opposes.call(body):
		return
	_last_power_user = body
	_last_power_age = 0.0
	if alone() or _read_cooldown > 0.0 or power_state != Power.NONE:
		return
	if global_position.distance_to(body.global_position) > RULE_SIGHT:
		return
	_start_read(power_used)

func _start_read(power_used: String) -> void:
	_read_cooldown = READ_COOLDOWN
	reads += 1
	_drop_power()
	_open(READ_SECONDS, "read")
	_take_book_out()
	shout(String(ARTICLES.get(power_used, "Article 99: that is not allowed!")))
	var mate := _standing_partner()
	if mate != null:
		mate.cover_read(self)

## Zvonko hit Krešo: Mladen stops to write him up.
func write_up(zvonko: KizaruAdmin) -> void:
	if sitting:
		return
	_drop_power()
	_open(KRESO_PAUSE_SECONDS, "write_up")
	_take_book_out()
	shout("Article 12: the hostage stays undamaged! I'm writing you up, %s." % String(zvonko.definition.get("name", "Zvonko")))

func _take_book_out() -> void:
	_put_book_away()
	_book = Node2D.new()
	_book.name = "RuleBook"
	_book.position = Vector2(-9, -16)
	_book.z_index = 2
	var cover := Polygon2D.new()
	cover.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(9, -1), Vector2(9, 6), Vector2(-1, 6)])
	cover.color = Color(0.43, 0.27, 0.17)
	_book.add_child(cover)
	var pages := Polygon2D.new()
	pages.polygon = PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(8, 5), Vector2(0, 5)])
	pages.color = Color(0.93, 0.88, 0.75)
	_book.add_child(pages)
	var spine := Line2D.new()
	spine.points = PackedVector2Array([Vector2(4, 0), Vector2(4, 5)])
	spine.width = 1.0
	spine.default_color = Color(0.96, 0.78, 0.25)
	_book.add_child(spine)
	add_child(_book)
	_book.create_tween().set_loops().tween_property(_book, "rotation", 0.12, 0.3).from(-0.12)

func _put_book_away() -> void:
	if is_instance_valid(_book):
		_book.queue_free()
	_book = null

# ---------- covering each other ----------

## Zvonko bows: Mladen seals whoever is attacking him, unless he sealed to
## cover Zvonko less than COVER_SEAL_GAP ago.
func cover_bow(zvonko: KizaruAdmin) -> void:
	if not is_mladen() or sitting or _cover_seal_gap > 0.0:
		return
	var attacker := _nearest_to(zvonko.global_position, COVER_RANGE)
	if attacker != null and not KizaruSeal.on(attacker):
		_cover_target = attacker
		_cover_left = zvonko._power_time

## Mladen reads: Zvonko throws at whoever is nearest to him.
func cover_read(mladen: KizaruAdmin) -> void:
	if not is_zvonko() or sitting:
		return
	var threat := _nearest_to(mladen.global_position, COVER_RANGE)
	if threat != null:
		_cover_target = threat
		_cover_left = mladen._power_time

## Mladen's seal landed on `body`: Zvonko throws every club in his hand at it
## while it is sealed.
func combo_on(body: Node2D) -> void:
	if is_zvonko() and not sitting:
		_combo_target = body

func _nearest_to(point: Vector2, within: float) -> Node2D:
	var best: Node2D
	var best_distance := within
	for body in _party():
		var distance := body.global_position.distance_to(point)
		if distance <= best_distance:
			best = body
			best_distance = distance
	return best

# ---------- hits and being beaten ----------

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if sitting or health <= 0:
		return
	super.take_damage(amount, source_position)

## Opto's ring pushes an Admin away and breaks off a seal or a throw still
## being warned of; clubs not yet thrown go back to Zvonko's hand.
func knock_back(from: Vector2, distance: float) -> void:
	if sitting:
		return
	var away := global_position - from
	away = away.normalized() if away.length() > 0.5 else Vector2.RIGHT
	move_and_collide(away * distance)
	if power_state == Power.WARN and _power in ["seal", "throw"]:
		if _power == "throw":
			for club in clubs.duplicate():
				if is_instance_valid(club) and club.phase == "warn":
					club.queue_free()
					clubs.erase(club)
					clubs_in_hand += 1
		_drop_power()
		_open(0.5, "")

func _partner_down() -> void:
	if sitting:
		return
	_cover_target = null
	_combo_target = null
	if is_zvonko():
		_throw_cooldown = minf(_throw_cooldown, 0.8)
		shout("Solo show, folks! Both clubs!")
	else:
		_seal_cooldown = minf(_seal_cooldown, 1.5)
		shout("Emergency regulations! Article 1 is suspended!")

func _die() -> void:
	_drop_power()
	_bow_pending = false
	health = 0
	sitting = true
	for club in clubs:
		if is_instance_valid(club):
			club.clatter()
	clubs.clear()
	clubs_in_hand = 0
	_sprite.rotation = 0.0
	_sprite.scale = Vector2(1.0, 0.8)
	_sprite.position = _sprite_rest() + Vector2(0, 7)
	_sprite.modulate = Color(0.82, 0.82, 0.9)
	velocity = Vector2.ZERO
	remove_from_group("damageable")
	collision_layer = 0
	collision_mask = 0
	_label.text = "%s  Lv.%d" % [_display_name(), int(definition.get("level", 1))]
	shout(String(BEATEN_LINES.get(enemy_id, "Fair.")))
	beaten.emit(self)
	var mate := _standing_partner()
	if mate != null:
		mate._partner_down()

func reset_after_player_defeat() -> void:
	_drop_power()
	_bow_pending = false
	for club in clubs:
		if is_instance_valid(club):
			club.queue_free()
	clubs.clear()
	clubs_in_hand = CLUB_NAMES.size() if is_zvonko() else 0
	super.reset_after_player_defeat()
	_sprite.position = _sprite_rest()

func _exit_tree() -> void:
	for ring in _rings:
		if is_instance_valid(ring):
			ring.queue_free()
	for club in clubs:
		if is_instance_valid(club):
			club.queue_free()

# ---------- holding and clearing the fight ----------

## The Admins, clubs and seal rings among `root`'s children, and the seals on
## any body in the tree: everything that must stop while a scene plays.
static func fight_nodes(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for node in root.get_children():
		if node is KizaruAdmin or node is Club or node is SealRing:
			out.append(node)
	for seal in root.get_tree().get_nodes_in_group("kizaru_seal"):
		out.append(seal)
	return out

## Stops (`on` true) or starts the Admins and everything their powers left.
static func hold(root: Node, on: bool) -> void:
	for node in fight_nodes(root):
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## Takes away clubs, seal rings and seals; Admins still standing get their
## clubs back and stop what they were doing.
static func clear_effects(root: Node) -> void:
	for node in root.get_children():
		if node is Club or node is SealRing:
			node.queue_free()
		elif node is KizaruAdmin and not (node as KizaruAdmin).sitting:
			var admin := node as KizaruAdmin
			admin._drop_power()
			admin._bow_pending = false
			admin.clubs.clear()
			admin.clubs_in_hand = CLUB_NAMES.size() if admin.is_zvonko() else 0
			admin._combo_target = null
			admin._cover_target = null
	for seal in root.get_tree().get_nodes_in_group("kizaru_seal"):
		KizaruSeal.lift(seal.get_parent())

## Krešo chained to the wheel, `at` his feet.
static func create_kreso(at: Vector2) -> Hostage:
	var hostage := Hostage.new()
	hostage.name = "KresoChained"
	hostage.position = at
	return hostage

# ---------- the clubs ----------

## One of Zvonko's clubs. It shows its way as a red line for `wait` seconds,
## flies it at CLUB_SPEED, bouncing where the way bends, then flies back to
## Zvonko's hand at CLUB_RETURN_SPEED. On the way out and back it hits each
## party member it meets once, for `damage`, and bonks Krešo if it passes him.
## It is drawn in the parent's coordinates, which the world keeps at the origin.
class Club extends Node2D:
	var thrower: KizaruAdmin
	var club_name := "Mirko"
	var damage := 20
	var path := PackedVector2Array()
	## "warn", "out" or "back".
	var phase := "warn"
	var wait := THROW_WARN_SECONDS
	## Where the club is, on the ground.
	var at := Vector2.ZERO
	var bounced := false
	var hit_kreso := false
	var _leg := 0
	var _hit: Array = []
	var _line: Line2D
	var _club: Node2D
	var _shadow: Polygon2D

	func _ready() -> void:
		add_to_group("kizaru_club")
		z_index = 899
		at = path[0] if not path.is_empty() else Vector2.ZERO
		_line = Line2D.new()
		_line.width = 3.0
		_line.default_color = Color(1.0, 0.25, 0.25, 0.4)
		for point in path:
			_line.add_point(point + Vector2(0, -3))
		add_child(_line)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(thrower) or thrower.sitting:
			clatter()
			return
		match phase:
			"warn":
				wait -= delta
				if wait <= 0.0:
					_launch()
				return
			"out":
				_fly_out(CLUB_SPEED * delta)
			"back":
				var home := thrower.global_position
				var step := CLUB_RETURN_SPEED * delta
				if at.distance_to(home) <= maxf(step, 8.0):
					thrower.catch_club(self)
					queue_free()
					return
				at += (home - at).normalized() * step
		_place()
		_check_hits()

	func _launch() -> void:
		phase = "out"
		if is_instance_valid(_line):
			_line.queue_free()
		_line = null
		_shadow = Polygon2D.new()
		var shadow_points := PackedVector2Array()
		for i in 8:
			shadow_points.append(Vector2(cos(TAU * i / 8.0) * 3.0, sin(TAU * i / 8.0) * 1.2))
		_shadow.polygon = shadow_points
		_shadow.color = Color(0.11, 0.09, 0.19, 0.4)
		add_child(_shadow)
		# A white juggling club with a gold band, spinning.
		_club = Node2D.new()
		var bulb := Polygon2D.new()
		bulb.polygon = PackedVector2Array([Vector2(-1, -5), Vector2(1, -5), Vector2(2.5, 1), Vector2(1.5, 4), Vector2(-1.5, 4), Vector2(-2.5, 1)])
		bulb.color = Color(0.96, 0.95, 0.92)
		_club.add_child(bulb)
		var band := Line2D.new()
		band.points = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0)])
		band.width = 1.0
		band.default_color = Color(0.96, 0.78, 0.25)
		_club.add_child(band)
		add_child(_club)
		_club.create_tween().set_loops().tween_property(_club, "rotation", TAU, 0.3).from(0.0)
		_place()

	func _place() -> void:
		if _club != null:
			_club.position = at + Vector2(0, -10)
		if _shadow != null:
			_shadow.position = at

	func _fly_out(step: float) -> void:
		while step > 0.0 and _leg < path.size() - 1:
			var next := path[_leg + 1]
			var left := at.distance_to(next)
			if left > step:
				at += (next - at).normalized() * step
				return
			at = next
			step -= left
			_leg += 1
			if _leg < path.size() - 1:
				bounced = true
				_spark()
		phase = "back"

	func _spark() -> void:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(0, -3), Vector2(1, -1), Vector2(3, 0), Vector2(1, 1), Vector2(0, 3), Vector2(-1, 1), Vector2(-3, 0), Vector2(-1, -1)])
		spark.color = Color(1.0, 0.92, 0.55)
		spark.position = at + Vector2(0, -10)
		add_child(spark)
		var tween := spark.create_tween()
		tween.tween_property(spark, "scale", Vector2(2, 2), 0.2)
		tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.2)
		tween.tween_callback(spark.queue_free)

	func _check_hits() -> void:
		var kreso_at := thrower.kreso_point
		if not hit_kreso and kreso_at.is_finite() and at.distance_to(kreso_at) <= KRESO_HIT_RADIUS:
			hit_kreso = true
			phase = "back"
			thrower.club_hit_kreso(self)
			return
		for body in thrower.get_tree().get_nodes_in_group("party_target"):
			if body in _hit or not body is Node2D or not (body as Node2D).visible or not body.has_method("take_damage"):
				continue
			if (body as Node2D).global_position.distance_to(at) > CLUB_HIT_RADIUS:
				continue
			_hit.append(body)
			var before := KizaruAdmin._health_of(body)
			body.take_damage(damage, at)
			if KizaruAdmin._health_of(body) < before:
				thrower.club_landed(self, body as Node2D)

	## Seconds until this club reaches `point`, or INF if its way misses it.
	func seconds_to(point: Vector2) -> float:
		var reach := CLUB_HIT_RADIUS + 2.0
		if phase == "back":
			var home := thrower.global_position if is_instance_valid(thrower) else at
			var closest := Geometry2D.get_closest_point_to_segment(point, at, home)
			return at.distance_to(closest) / CLUB_RETURN_SPEED if closest.distance_to(point) <= reach else INF
		var extra := wait if phase == "warn" else 0.0
		var from := at
		var travelled := 0.0
		for i in range(_leg, path.size() - 1):
			var next := path[i + 1]
			var closest := Geometry2D.get_closest_point_to_segment(point, from, next)
			if closest.distance_to(point) <= reach:
				return extra + (travelled + from.distance_to(closest)) / CLUB_SPEED
			travelled += from.distance_to(next)
			from = next
		return INF

	## Falls to the floor and fades: Zvonko sat down or the fight ended.
	func clatter() -> void:
		set_physics_process(false)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.3)
		tween.tween_callback(queue_free)

static func _health_of(body: Node) -> int:
	if body is Player:
		return GameState.health
	var value = body.get("health")
	return int(value) if value != null else 0

# ---------- the seal ring ----------

## The navy and gold ring under Mladen's target while the seal is warned of.
## It stays where it was put: stepping out of it dodges the seal.
class SealRing extends Node2D:
	func _ready() -> void:
		add_to_group("kizaru_seal_ring")
		z_index = 899
		var points := PackedVector2Array()
		for i in 20:
			points.append(Vector2(cos(TAU * i / 20.0) * SEAL_RADIUS, sin(TAU * i / 20.0) * SEAL_RADIUS * 0.6))
		var fill := Polygon2D.new()
		fill.polygon = points
		fill.color = Color(KizaruSeal.NAVY, 0.45)
		add_child(fill)
		var rim := Line2D.new()
		var rim_points := points.duplicate()
		rim_points.append(points[0])
		rim.points = rim_points
		rim.width = 2.0
		rim.default_color = KizaruSeal.GOLD
		add_child(rim)
		for mark in [PackedVector2Array([Vector2(-3, 0), Vector2(3, 0)]), PackedVector2Array([Vector2(0, -2), Vector2(0, 2)])]:
			var line := Line2D.new()
			line.points = mark
			line.width = 1.0
			line.default_color = KizaruSeal.GOLD
			add_child(line)
		create_tween().set_loops().tween_property(self, "scale", Vector2(1.12, 1.12), 0.22).from(Vector2.ONE)

	func covers(at: Vector2) -> bool:
		var offset := at - global_position
		return Vector2(offset.x, offset.y / 0.6).length() <= SEAL_RADIUS + 3.0

	## The stamp comes down: a gold flash, then the ring goes.
	func stamp() -> void:
		remove_from_group("kizaru_seal_ring")
		modulate = Color(1.8, 1.5, 0.8)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.25)
		tween.tween_callback(queue_free)

# ---------- Krešo ----------

## Krešo chained to the wheel. He cannot be hit by the party and takes no
## damage; a club that bonks him makes him shout. He has no body of his own:
## the wheel's tile on the map keeps everyone off it.
class Hostage extends Node2D:
	const LINES := ["Ow! I'm the hostage, not the target!", "Watch it! That's my good side!", "I'm chained to a wheel, not a dartboard!", "Put it on Dvornik's tab!", "Somebody aim! Anybody!"]
	var bonks := 0
	var _sprite: Sprite2D
	var _shout: Label

	func _ready() -> void:
		add_to_group("kizaru_hostage")
		z_index = 100 + int(position.y)
		_sprite = Sprite2D.new()
		_sprite.texture = load(KRESO_ART) as Texture2D
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.centered = false
		if _sprite.texture != null:
			_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2)
		add_child(_sprite)

	func bonk() -> void:
		shout(String(LINES[bonks % LINES.size()]))
		bonks += 1
		_sprite.modulate = Color(1.0, 0.6, 0.6)
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", Color.WHITE, 0.3)
		var wobble := create_tween()
		wobble.tween_property(_sprite, "rotation", 0.12, 0.08)
		wobble.tween_property(_sprite, "rotation", -0.08, 0.1)
		wobble.tween_property(_sprite, "rotation", 0.0, 0.08)

	func shout(text: String) -> void:
		if is_instance_valid(_shout):
			_shout.queue_free()
		_shout = Label.new()
		_shout.text = text
		_shout.position = Vector2(-60, -40)
		_shout.size = Vector2(120, 14)
		_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_shout.add_theme_font_size_override("font_size", 8)
		_shout.add_theme_color_override("font_color", Color("f7f1dd"))
		_shout.add_theme_color_override("font_shadow_color", Color("1c1730"))
		_shout.add_theme_constant_override("shadow_offset_x", 1)
		_shout.add_theme_constant_override("shadow_offset_y", 1)
		add_child(_shout)
		var tween := _shout.create_tween()
		tween.tween_property(_shout, "position:y", -50, 1.4)
		tween.parallel().tween_property(_shout, "modulate:a", 0.0, 1.4).set_delay(0.6)
		tween.tween_callback(_shout.queue_free)

	func last_shout() -> String:
		return _shout.text if is_instance_valid(_shout) else ""
