class_name OptoFighter
extends RaidSoldier

## Opto as a party member, from the Kiwi raid on Skamp onwards (SkampWorld,
## and the travelling party on Smokva). He fights with a boat hook, weakly, and
## has powers of his own, each with a cooldown. The rings and the shield show
## a warning before they take effect.
##
## Before Davor trains him on the flight from Skamp (trained, set by
## SmokvaWorld when the last of the Skamp flight drills is done; during the
## drills he already has the trained powers, see practising):
## - Ring (ring_attack): a faint yellow ring shows at its full reach while a
##   bright one grows from his feet for RING_WARN_SECONDS; then the ring bursts
##   out, RING_DAMAGE to every enemy within RING_RADIUS, pushed RING_PUSH away
##   from him. Kiwis up in the air or under the ground are out of its reach
##   (SkampKiwi.out_of_reach). Cooldown RING_COOLDOWN.
## - Shield (raise_shield): sparks and a growing yellow bubble for
##   SHIELD_WARN_SECONDS, then the bubble (OptoShield) stands where he raised it
##   for SHIELD_SECONDS, SHIELD_RADIUS across: nobody of the party inside it,
##   Opto included, takes damage (OptoFighter.shielded, asked by
##   RaidSoldier.take_damage and Player.take_damage), and hostile arrows and
##   bolts that reach it stop there. Cooldown SHIELD_COOLDOWN.
## In his body Space is the ring, or a boat hook strike while the ring is
## cooling down, and Shift raises the shield.
##
## After the training:
## - Large Ring (X, glitch_combo): the ring above.
## - Small Ring (Space, small_ring_attack): SMALL_RING_DAMAGE within
##   SMALL_RING_RADIUS, a short push, a SMALL_RING_WARN_SECONDS warning and a
##   SMALL_RING_COOLDOWN cooldown. While it cools down Space is the boat hook.
## - Shield (Shift): the bubble moves with him for MOVING_SHIELD_SECONDS, and
##   he walks at SHIELD_SPEED_SHARE of his speed while it is up.
## - Golden Armor (C, glitch_evade, golden_armor): his armor is GOLDEN_ARMOR
##   for GOLDEN_ARMOR_SECONDS, and he shines gold. Cooldown GOLDEN_ARMOR_COOLDOWN.
## The shield and the Golden Armor are never up together: raising one ends
## the other.
##
## On his own, before the training, he raises the shield when someone of the
## party within SHIELD_HELP_DISTANCE is below SHIELD_HELP_SHARE of their
## health, and uses the ring when at least two enemies it can reach are inside
## it. After the training he also uses the Small Ring when an enemy is inside
## its reach, and the Golden Armor when he is hurt while no shield is up.
## In a fight on his own (on "follow" or "attack") he stays back to support
## (_support_step): while an enemy is within SUPPORT_SIGHT of the body the
## player is in, he stands SUPPORT_DISTANCE behind that body, on the side away
## from the nearest enemy to it, close enough that the Large Ring reaches the
## enemies at that body. While supporting he uses the Large Ring on a single
## enemy too, and the boat hook only on an enemy that comes within
## SUPPORT_CLOSE of him; when it is gone he steps back out. Like
## Donat and Davor he has half his health while the player is in his body
## (RaidSoldier.halve_when_controlled).
##
## After Dvornik is beaten on Smokva (DVORNIK_FLAG, see dvornik_bonus) he has
## DVORNIK_HEALTH_BONUS more health, and both shields last DVORNIK_SHIELD_SHARE
## times as long.

signal ring_burst(kind: String, targets: Array)

const MAX_HEALTH_OPTO := 120
const ARMOR_OPTO := 2
const SPEED_OPTO := 90.0
const RING_RADIUS := 56.0
const RING_DAMAGE := 34
const RING_PUSH := 40.0
const RING_WARN_SECONDS := 0.45
const RING_COOLDOWN := 5.0
const SMALL_RING_RADIUS := 30.0
const SMALL_RING_DAMAGE := 14
const SMALL_RING_PUSH := 14.0
const SMALL_RING_WARN_SECONDS := 0.15
const SMALL_RING_COOLDOWN := 1.2
const SHIELD_RADIUS := 40.0
const SHIELD_WARN_SECONDS := 0.4
const SHIELD_SECONDS := 4.0
const MOVING_SHIELD_SECONDS := 5.0
const SHIELD_SPEED_SHARE := 0.7
const SHIELD_COOLDOWN := 12.0
const SHIELD_HELP_DISTANCE := 70.0
const SHIELD_HELP_SHARE := 0.4
## Support: how far behind the player's body he stands, how close an enemy
## must come before he fights it with the boat hook, and how far from the
## player's body an enemy counts.
const SUPPORT_DISTANCE := 22.0
const SUPPORT_CLOSE := 30.0
const SUPPORT_SIGHT := 140.0
## The power-up after Dvornik.
const DVORNIK_FLAG := "smokva_dvornik_beaten"
const DVORNIK_HEALTH_BONUS := 20
const DVORNIK_SHIELD_SHARE := 1.25
const GOLDEN_ARMOR := 10
const GOLDEN_ARMOR_SECONDS := 6.0
const GOLDEN_ARMOR_COOLDOWN := 18.0
const YELLOW := Color(1.0, 0.86, 0.25)
const GOLD_TINT := Color(1.45, 1.2, 0.45)
## The story flag set when Davor's drills on the flight from Skamp are done.
const TRAINED_FLAG := "skamp_flight_trained"

var ring_cooldown := 0.0
var small_ring_cooldown := 0.0
var shield_cooldown := 0.0
var armor_cooldown := 0.0
## Seconds of Golden Armor left; 0 when it is not on.
var golden_left := 0.0
## "ring", "small_ring" or "shield" while its warning shows, "" otherwise.
var casting := ""
## The bubble that moves with him, after the training.
var moving_shield: OptoShield
## True while Davor's drills on the flight from Skamp run (LastaTraining): he
## has the trained powers to practise with before the training is done.
var practising := false
## True while the moving bubble slows him down.
var _slowed := false
var _glow: Node2D
var _cast_left := 0.0
var _cast_fx: Node2D
## True while _support_step has him standing behind the player's body.
var _supporting := false

func _ready() -> void:
	super._ready()
	halve_when_controlled = true
	add_to_group("opto")

## Opto set up as a party member in `world` at `at`.
static func create(world: GameWorld, at: Vector2, slot_index: int) -> OptoFighter:
	var opto := OptoFighter.new()
	opto.name = "PartyOpto"
	opto.configure("opto", "Opto", "res://assets/art/skamp/opto.png", at, "spear", slot_index, world)
	opto.max_health = full_health()
	opto.health = opto.max_health
	opto.armor = ARMOR_OPTO
	opto.speed = SPEED_OPTO
	opto.strike_damage = 12
	opto.strike_cooldown = 0.8
	opto.follow_sight = 110.0
	return opto

## True once Dvornik is beaten: more health and longer shields.
static func dvornik_bonus() -> bool:
	return GameState.defeated_persistent_enemies.has(DVORNIK_FLAG)

## His maximum health on his own.
static func full_health() -> int:
	return MAX_HEALTH_OPTO + (DVORNIK_HEALTH_BONUS if dvornik_bonus() else 0)

## How long the shield stands (`moving`: the bubble that moves with him).
static func shield_seconds(moving: bool) -> float:
	return (MOVING_SHIELD_SECONDS if moving else SHIELD_SECONDS) * (DVORNIK_SHIELD_SHARE if dvornik_bonus() else 1.0)

## Gives this Opto the health from the power-up after Dvornik, when the flag
## has just been set; while the player is in his body he gets half of it.
func grow_to_full_health() -> void:
	var full := full_health()
	if controlled and _full_max_health > 0:
		if _full_max_health < full:
			health += ceili((full - _full_max_health) / 2.0)
			_full_max_health = full
			max_health = ceili(full / 2.0)
	elif max_health < full:
		health += full - max_health
		max_health = full
	health = mini(health, max_health)
	if _health_bar != null:
		_refresh_health_bar()

## True once Davor has trained him on the flight from Skamp.
static func trained() -> bool:
	return GameState.defeated_persistent_enemies.has(TRAINED_FLAG)

## True when he has the trained powers: after the training, or in a drill.
func new_powers() -> bool:
	return practising or trained()

func ring_ready() -> bool:
	return ring_cooldown <= 0.0 and casting == "" and not down and not KizaruSeal.stops(self)

func small_ring_ready() -> bool:
	return new_powers() and small_ring_cooldown <= 0.0 and casting == "" and not down and not KizaruSeal.stops(self)

func armor_ready() -> bool:
	return new_powers() and armor_cooldown <= 0.0 and casting == "" and not down and not KizaruSeal.stops(self)

func shield_up() -> bool:
	return is_instance_valid(moving_shield) and not moving_shield.is_queued_for_deletion()

func golden() -> bool:
	return golden_left > 0.0

func shield_ready() -> bool:
	return shield_cooldown <= 0.0 and casting == "" and not down and not KizaruSeal.stops(self)

## True when `body` stands inside one of Opto's shields.
static func shielded(body: Node2D) -> bool:
	if body == null or not body.is_inside_tree():
		return false
	for shield in body.get_tree().get_nodes_in_group("opto_shield"):
		if shield is OptoShield and (shield as OptoShield).covers(body.global_position):
			return true
	return false

## The Large Ring.
func ring_attack() -> bool:
	if not ring_ready():
		return false
	ring_cooldown = RING_COOLDOWN
	_cast_ring("ring", RING_RADIUS, RING_WARN_SECONDS)
	KizaruSeal.power_used(self, "ring")
	return true

## The Small Ring, after the training.
func small_ring_attack() -> bool:
	if not small_ring_ready():
		return false
	small_ring_cooldown = SMALL_RING_COOLDOWN
	_cast_ring("small_ring", SMALL_RING_RADIUS, SMALL_RING_WARN_SECONDS)
	KizaruSeal.power_used(self, "small_ring")
	return true

## X in his body after the training: the Large Ring.
func glitch_combo() -> bool:
	return new_powers() and ring_attack()

## C in his body after the training: the Golden Armor.
func glitch_evade() -> bool:
	return golden_armor()

func _cast_ring(kind: String, radius: float, seconds: float) -> void:
	_start_cast(kind, seconds)
	# The faint ring at full reach, and the bright one that grows to it.
	_cast_fx = Node2D.new()
	_cast_fx.z_index = 899
	_cast_fx.add_child(_ring_line(radius, Color(YELLOW, 0.35), 1.0))
	var bright := _ring_line(radius, Color(1.0, 0.95, 0.6, 0.95), 2.0)
	bright.scale = Vector2(0.15, 0.15)
	_cast_fx.add_child(bright)
	_cast_fx.position = global_position
	get_parent().add_child(_cast_fx)
	bright.create_tween().tween_property(bright, "scale", Vector2(0.6, 0.6), seconds)

func raise_shield() -> bool:
	if not shield_ready():
		return false
	shield_cooldown = SHIELD_COOLDOWN
	end_golden_armor()
	_start_cast("shield", SHIELD_WARN_SECONDS)
	_cast_fx = Node2D.new()
	_cast_fx.z_index = 899
	var bubble := OptoShield.bubble_shape(SHIELD_RADIUS)
	bubble.scale = Vector2(0.1, 0.1)
	_cast_fx.add_child(bubble)
	for i in 6:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(0, -2), Vector2(1, 0), Vector2(0, 2), Vector2(-1, 0)])
		spark.color = YELLOW
		spark.position = Vector2.from_angle(TAU * i / 6.0) * 10.0 + Vector2(0, -10)
		_cast_fx.add_child(spark)
		spark.create_tween().tween_property(spark, "position", Vector2.from_angle(TAU * i / 6.0) * 3.0 + Vector2(0, -14), SHIELD_WARN_SECONDS)
	_cast_fx.position = global_position
	get_parent().add_child(_cast_fx)
	bubble.create_tween().tween_property(bubble, "scale", Vector2.ONE, SHIELD_WARN_SECONDS)
	KizaruSeal.power_used(self, "shield")
	return true

## His armor turns gold for GOLDEN_ARMOR_SECONDS. Ends a shield that is up.
func golden_armor() -> bool:
	if not armor_ready():
		return false
	armor_cooldown = GOLDEN_ARMOR_COOLDOWN
	end_shield()
	golden_left = GOLDEN_ARMOR_SECONDS
	armor = GOLDEN_ARMOR
	_sprite.self_modulate = GOLD_TINT
	_glow = Node2D.new()
	_glow.name = "GoldenGlow"
	_glow.z_index = -1
	_glow.z_as_relative = true
	var halo := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2(cos(TAU * i / 20.0) * 11.0, sin(TAU * i / 20.0) * 15.0 - 11.0))
	halo.polygon = points
	halo.color = Color(1.0, 0.82, 0.2, 0.35)
	_glow.add_child(halo)
	add_child(_glow)
	halo.create_tween().set_loops().tween_property(halo, "modulate:a", 0.45, 0.35).from(1.0)
	KizaruSeal.power_used(self, "golden_armor")
	return true

func end_golden_armor() -> void:
	golden_left = 0.0
	armor = ARMOR_OPTO
	if _sprite != null:
		_sprite.self_modulate = Color.WHITE
	if is_instance_valid(_glow):
		_glow.queue_free()
	_glow = null

## Takes down a bubble that moves with him.
func end_shield() -> void:
	if shield_up():
		moving_shield.queue_free()
	moving_shield = null
	_slowed = false
	speed = SPEED_OPTO

func _start_cast(power: String, seconds: float) -> void:
	casting = power
	_cast_left = seconds
	velocity = Vector2.ZERO
	_sprite.modulate = Color(1.3, 1.2, 0.7)

func _ring_line(radius: float, color: Color, width: float) -> Line2D:
	var line := Line2D.new()
	var points := PackedVector2Array()
	for i in 33:
		points.append(Vector2(cos(TAU * i / 32.0) * radius, sin(TAU * i / 32.0) * radius * 0.6))
	line.points = points
	line.width = width
	line.default_color = color
	return line

func _clear_cast_fx() -> void:
	if is_instance_valid(_cast_fx):
		_cast_fx.queue_free()
	_cast_fx = null

func _finish_cast() -> void:
	var power := casting
	casting = ""
	_clear_cast_fx()
	_sprite.modulate = Color.WHITE
	if down:
		return
	if power == "ring":
		_burst_ring("ring", RING_RADIUS, RING_DAMAGE, RING_PUSH)
	elif power == "small_ring":
		_burst_ring("small_ring", SMALL_RING_RADIUS, SMALL_RING_DAMAGE, SMALL_RING_PUSH)
	elif power == "shield":
		var shield := OptoShield.new()
		if new_powers():
			shield.setup(global_position, SHIELD_RADIUS, shield_seconds(true))
			shield.follow = self
			moving_shield = shield
			_slowed = true
			speed = SPEED_OPTO * SHIELD_SPEED_SHARE
		else:
			shield.setup(global_position, SHIELD_RADIUS, shield_seconds(false))
		get_parent().add_child(shield)

func _burst_ring(kind: String, radius: float, damage: int, push: float) -> void:
	var wave := _ring_line(radius, Color(1.0, 0.95, 0.6, 1.0), 3.0 if kind == "ring" else 2.0)
	wave.position = global_position
	wave.z_index = 899
	wave.scale = Vector2(0.3, 0.3)
	get_parent().add_child(wave)
	var tween := wave.create_tween()
	tween.tween_property(wave, "scale", Vector2(1.1, 1.1), 0.2)
	tween.parallel().tween_property(wave, "modulate:a", 0.0, 0.3)
	tween.tween_callback(wave.queue_free)
	var targets := ring_targets(radius)
	for enemy in targets:
		enemy.take_damage(damage, global_position)
		if is_instance_valid(enemy) and enemy.has_method("knock_back"):
			enemy.knock_back(global_position, push)
	if _world != null:
		_world.shake_camera(0.2 if kind == "ring" else 0.08, 2.5 if kind == "ring" else 1.0)
	ring_burst.emit(kind, targets)

## The enemies a ring of `radius` (the Large Ring by default) would hit now.
func ring_targets(radius: float = RING_RADIUS) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Node2D or not (node as Node2D).visible or not node.has_method("take_damage") or node.is_in_group("party_target"):
			continue
		if node.has_method("out_of_reach") and bool(node.call("out_of_reach")):
			continue
		var offset := (node as Node2D).global_position - global_position
		if Vector2(offset.x, offset.y / 0.6).length() <= radius + 4.0:
			found.append(node as Node2D)
	return found

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	var before := health
	super.take_damage(amount, source_position)
	if down:
		return
	# On his own, a blow that gets through with no shield up brings the Golden Armor.
	if health < before and not controlled and not shield_up() and armor_ready():
		golden_armor()

## Down, his shield, his Golden Armor and any power he was starting all end.
func _fall() -> void:
	super._fall()
	end_shield()
	end_golden_armor()
	if casting != "":
		casting = ""
		_clear_cast_fx()

func _physics_process(delta: float) -> void:
	ring_cooldown = maxf(0.0, ring_cooldown - delta)
	small_ring_cooldown = maxf(0.0, small_ring_cooldown - delta)
	shield_cooldown = maxf(0.0, shield_cooldown - delta)
	armor_cooldown = maxf(0.0, armor_cooldown - delta)
	if golden_left > 0.0:
		golden_left -= delta
		if golden_left <= 0.0:
			end_golden_armor()
	# The moving bubble has run out: he walks at his own speed again.
	if _slowed and not shield_up():
		end_shield()
	if casting != "":
		z_index = 100 + int(global_position.y)
		velocity = Vector2.ZERO
		if is_instance_valid(_cast_fx):
			_cast_fx.position = global_position
		_cast_left -= delta
		if _cast_left <= 0.0:
			_finish_cast()
		return
	if not controlled and not down and charmed_left <= 0.0 and _world != null and _world.player != null:
		_ai_powers()
		if casting != "":
			return
		if _support_step(delta):
			return
	super._physics_process(delta)

## On his own in a fight: keeps SUPPORT_DISTANCE behind the body the player is
## in, away from the enemy nearest to it. Returns false when RaidSoldier's own
## steps apply: no fight near the player's body, an enemy close to Opto (the
## boat hook), an order other than follow or attack, or when he is leaping,
## rejoining or going back.
func _support_step(delta: float) -> bool:
	_supporting = _wants_support()
	if not _supporting or _world.nearest_hostile(global_position, SUPPORT_CLOSE) != null:
		return false
	var anchor := _world.party_leader()
	var enemy: Node2D = _world.nearest_hostile(anchor.global_position, SUPPORT_SIGHT)
	z_index = 100 + int(global_position.y)
	_cooldown = maxf(0.0, _cooldown - delta)
	_repath -= delta
	var away := anchor.global_position - enemy.global_position
	if away.length() < 1.0:
		away = global_position - anchor.global_position
	var goal: Vector2 = anchor.global_position + away.normalized() * SUPPORT_DISTANCE
	if _world.tiled_loader != null and not _world.tiled_loader.is_walkable_position(goal):
		goal = _world.tiled_loader.nearest_walkable_position(goal)
		if not goal.is_finite():
			goal = anchor.global_position
	if global_position.distance_to(goal) > 6.0:
		_walk_to(goal, speed)
	else:
		velocity = Vector2.ZERO
		facing = (enemy.global_position - global_position).normalized()
	return true

## True in a fight near the player's body, when he supports (see _support_step).
func _wants_support() -> bool:
	if not fights or order not in ["follow", "attack"] or leaping() or returning or rejoining:
		return false
	var anchor := _world.party_leader()
	if anchor == null or anchor == self:
		return false
	return _world.nearest_hostile(anchor.global_position, SUPPORT_SIGHT) != null

## On his own: the shield for someone hurt nearby, the Large Ring for two or
## more enemies (one while supporting), and after the training the Small Ring
## for one close enemy.
func _ai_powers() -> void:
	if shield_ready() and _someone_hurt_nearby():
		raise_shield()
		return
	if ring_ready() and ring_targets().size() >= (1 if _supporting else 2):
		ring_attack()
		return
	if small_ring_ready() and not ring_targets(SMALL_RING_RADIUS).is_empty():
		small_ring_attack()

func _someone_hurt_nearby() -> bool:
	for body in get_tree().get_nodes_in_group("party_target"):
		if not body is Node2D or global_position.distance_to((body as Node2D).global_position) > SHIELD_HELP_DISTANCE:
			continue
		var share := 1.0
		if body is Player:
			share = float(GameState.health) / maxf(1.0, float(GameState.max_health))
		elif body is RaidSoldier:
			share = float((body as RaidSoldier).health) / maxf(1.0, float((body as RaidSoldier).max_health))
		if share < SHIELD_HELP_SHARE:
			return true
	return false

## The attack key in his body: the ring (the Small Ring after the training)
## when it is ready, otherwise the boat hook.
func _strike(target: Node2D) -> void:
	if controlled and (small_ring_attack() if new_powers() else ring_attack()):
		return
	if casting != "":
		return
	super._strike(target)

## Ends a warning under way, as when the world holds the fight for a scene.
func cancel_cast() -> void:
	casting = ""
	_cast_left = 0.0
	_clear_cast_fx()
	if _sprite != null:
		_sprite.modulate = Color.WHITE

func _exit_tree() -> void:
	_clear_cast_fx()
	if shield_up():
		moving_shield.queue_free()
	super._exit_tree()

## Opto's yellow shield bubble: it stands where he raised it for `seconds`,
## or moves with `follow` when that is set.
class OptoShield extends Node2D:
	var radius := 40.0
	var left := 4.0
	var follow: Node2D

	static func bubble_shape(r: float) -> Node2D:
		var holder := Node2D.new()
		var fill := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 28:
			points.append(Vector2(cos(TAU * i / 28.0) * r, sin(TAU * i / 28.0) * r * 0.75 - r * 0.25))
		fill.polygon = points
		fill.color = Color(1.0, 0.86, 0.25, 0.18)
		holder.add_child(fill)
		var line := Line2D.new()
		points.append(points[0])
		line.points = points
		line.width = 1.5
		line.default_color = Color(1.0, 0.9, 0.35, 0.85)
		holder.add_child(line)
		return holder

	func setup(at: Vector2, r: float, seconds: float) -> void:
		position = at
		radius = r
		left = seconds
		name = "OptoShield"

	func _ready() -> void:
		add_to_group("opto_shield")
		z_index = 898
		add_child(OptoShield.bubble_shape(radius))

	## True when `at` (someone's feet) is inside the bubble.
	func covers(at: Vector2) -> bool:
		var offset := at - global_position
		return Vector2(offset.x, offset.y / 0.75).length() <= radius

	func _physics_process(delta: float) -> void:
		left -= delta
		if is_instance_valid(follow):
			global_position = follow.global_position
		# Hostile arrows and bolts stop at the bubble.
		for node in get_parent().get_children():
			if node is Projectile and not (node as Projectile).from_player and covers((node as Node2D).global_position + Vector2(0, 8)):
				node.queue_free()
		if left < 0.6:
			modulate.a = maxf(0.0, left / 0.6)
		if left <= 0.0:
			queue_free()
