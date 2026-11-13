class_name KizaruSeal
extends Node2D

## Admin Mladen's seal (KizaruAdmin) on a party body: while it lasts the body
## cannot use its powers. It hangs over the body's head as a navy stamp with a
## gold rim, with a gold ring at its feet, and goes after SECONDS.
##
## Every power of the party asks `stops` before it starts, so this is the one
## check for all of them:
## - the player's body: Evade and Combo (Player.glitch_evade, glitch_combo);
## - Donat: Evade, Combo and Dash (DonatFighter._can_glitch);
## - Opto: both rings, the shield and the Golden Armor (OptoFighter's
##   ring_ready, small_ring_ready, shield_ready and armor_ready);
## - Davor: his leap, on the key and on his own (RaidSoldier.controlled_leap
##   and the leap planning in RaidSoldier._walk_to).
## A power that does start calls `power_used`, which tells every Admin in the
## tree; Mladen's rule book listens to it.
##
## The seal counts down in _physics_process, so a world that stops the fight
## for a scene holds it with set_physics_process(false) (KizaruAdmin.hold).

const SECONDS := 4.0
const NODE_NAME := "KizaruSeal"
const NAVY := Color(0.17, 0.2, 0.36)
const GOLD := Color(0.96, 0.78, 0.25)
## How often a sealed body the player is in says so, at most.
const NOTICE_EVERY := 1.0

var left := SECONDS
var _notice_wait := 0.0

## Seals `body` for `seconds`, or starts its seal again from `seconds`. A
## power already being warned of (Opto's rings and shield) is broken off.
static func apply(body: Node2D, seconds: float = SECONDS) -> KizaruSeal:
	var seal := body.get_node_or_null(NODE_NAME) as KizaruSeal
	if seal != null and not seal.is_queued_for_deletion():
		seal.left = maxf(seal.left, seconds)
		return seal
	seal = KizaruSeal.new()
	seal.name = NODE_NAME
	seal.left = seconds
	body.add_child(seal)
	if body.has_method("cancel_cast"):
		body.call("cancel_cast")
	return seal

## True while `body` is sealed.
static func on(body: Node) -> bool:
	if body == null or not is_instance_valid(body):
		return false
	var seal := body.get_node_or_null(NODE_NAME) as KizaruSeal
	return seal != null and not seal.is_queued_for_deletion() and seal.left > 0.0

## The check every party power makes before it starts: true when `body` is
## sealed and the power must not start. When the player is in that body, it
## says so, at most once every NOTICE_EVERY seconds.
static func stops(body: Node) -> bool:
	if not on(body):
		return false
	var seal := body.get_node(NODE_NAME) as KizaruSeal
	if seal._notice_wait <= 0.0 and body.is_inside_tree():
		var world := body.get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("controlled_actor") and world.call("controlled_actor") == body:
			seal._notice_wait = NOTICE_EVERY
			GameState.notify("Sealed: no powers for %d more seconds." % ceili(seal.left))
		seal._flash()
	return true

## Tells every Admin that `body` used `power` ("evade", "combo", "dash",
## "ring", "small_ring", "shield", "golden_armor" or "leap").
static func power_used(body: Node2D, power: String) -> void:
	if body == null or not body.is_inside_tree():
		return
	for admin in body.get_tree().get_nodes_in_group("kizaru_admin"):
		if admin.has_method("notice_power"):
			admin.call("notice_power", body, power)

## Takes the seal off `body` at once.
static func lift(body: Node) -> void:
	if body == null or not is_instance_valid(body):
		return
	var seal := body.get_node_or_null(NODE_NAME)
	if seal != null:
		body.remove_child(seal)
		seal.queue_free()

func _ready() -> void:
	add_to_group("kizaru_seal")
	z_index = 3
	# The stamp over the head.
	var stamp := Node2D.new()
	stamp.name = "Stamp"
	stamp.position = Vector2(0, -36)
	var disc := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2.from_angle(TAU * i / 12.0) * 4.5)
	disc.polygon = points
	disc.color = NAVY
	stamp.add_child(disc)
	var rim := Line2D.new()
	var rim_points := points.duplicate()
	rim_points.append(points[0])
	rim.points = rim_points
	rim.width = 1.0
	rim.default_color = GOLD
	stamp.add_child(rim)
	# A gold mark like a pressed seal: a bar across a bar.
	for mark in [PackedVector2Array([Vector2(-2, 0), Vector2(2, 0)]), PackedVector2Array([Vector2(0, -2), Vector2(0, 2)])]:
		var line := Line2D.new()
		line.points = mark
		line.width = 1.0
		line.default_color = GOLD
		stamp.add_child(line)
	add_child(stamp)
	# The ring at the feet.
	var ring := Line2D.new()
	var ring_points := PackedVector2Array()
	for i in 17:
		ring_points.append(Vector2(cos(TAU * i / 16.0) * 9.0, sin(TAU * i / 16.0) * 5.0))
	ring.points = ring_points
	ring.width = 1.0
	ring.default_color = Color(GOLD, 0.8)
	ring.z_index = -1
	add_child(ring)
	stamp.create_tween().set_loops().tween_property(stamp, "scale", Vector2(1.15, 1.15), 0.4).from(Vector2.ONE)

func _flash() -> void:
	var stamp := get_node_or_null("Stamp") as Node2D
	if stamp != null:
		stamp.modulate = Color(1.6, 1.4, 0.8)
		stamp.create_tween().tween_property(stamp, "modulate", Color.WHITE, 0.25)

func _physics_process(delta: float) -> void:
	_notice_wait = maxf(0.0, _notice_wait - delta)
	left -= delta
	if left <= 1.0:
		modulate.a = 0.4 + 0.6 * absf(sin(left * 9.0))
	if left <= 0.0:
		queue_free()
