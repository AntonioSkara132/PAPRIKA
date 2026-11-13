class_name Projectile
extends Area2D

var direction := Vector2.RIGHT
var speed := 180.0
var damage := 4
var max_distance := 160.0
var from_player := true
var _travelled := 0.0
var _origin := Vector2.ZERO
var _hit_ids: Dictionary = {}
## A Fire Bolt's burst: where it hits a wall or a body, everyone else of the
## kinds it can hit within blast_radius takes blast_damage. 0 = no burst.
var blast_damage := 0
var blast_radius := 0.0
## A Phase Strike arrow: its hit and its burst go through armor and Dvornik's
## plate in full (GameData.phased_blow).
var phased := false
## Called with the body the arrow hit; the copy Repeat leaves uses it to report
## what its arrow hit (Player.repeat_struck).
var on_hit := Callable()

func set_blast(burst_damage: int, radius: float) -> void:
	blast_damage = burst_damage
	blast_radius = radius
	var visual := get_child(get_child_count() - 1) as Polygon2D
	if visual != null:
		visual.color = Color("ff7a2e")

func configure(origin: Vector2, travel_direction: Vector2, attack_damage: int, travel_speed: float, attack_range: float, player_owned: bool) -> void:
	global_position = origin
	_origin = origin
	direction = travel_direction.normalized()
	damage = attack_damage
	speed = travel_speed
	max_distance = attack_range
	from_player = player_owned
	collision_layer = 0
	collision_mask = 1 | (8 | 32 if from_player else 2 | 4 | 64)
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 2.5
	collision.shape = shape
	add_child(collision)
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2(-4, -2), Vector2(5, 0), Vector2(-4, 2)])
	visual.color = Color("f5c34c") if from_player else Color("da52ff")
	visual.rotation = direction.angle()
	add_child(visual)
	z_index = 900

func _physics_process(delta: float) -> void:
	var movement := direction * speed * delta
	position += movement
	_travelled += movement.length()
	if _travelled >= max_distance:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body is CollisionObject2D and (body.collision_layer & collision_mask) == 0:
		return
	if _hit_ids.has(body.get_instance_id()):
		return
	_hit_ids[body.get_instance_id()] = true
	if body.has_method("take_damage"):
		var world := get_tree().get_first_node_in_group("game_world")
		if body is Node2D and world != null and world.has_method("shot_blocked") and world.shot_blocked(_origin, (body as Node2D).global_position):
			world.show_cover_hit(global_position)
		else:
			GameData.phased_blow = phased
			body.take_damage(damage, global_position)
			GameData.phased_blow = false
			if on_hit.is_valid() and body is Node2D:
				on_hit.call(body)
	GameData.phased_blow = phased
	_burst(body)
	GameData.phased_blow = false
	queue_free()

## The Fire Bolt's burst: an orange flash and blast_damage to every body in
## blast_radius that the bolt could hit, except `direct`, which took the bolt.
func _burst(direct: Node) -> void:
	if blast_damage <= 0 or not is_inside_tree():
		return
	var shape := CircleShape2D.new()
	shape.radius = blast_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = collision_mask & ~1
	query.collide_with_areas = false
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var body: Object = hit["collider"]
		if body != direct and body != null and body.has_method("take_damage"):
			body.take_damage(blast_damage, global_position)
	var flash := Polygon2D.new()
	var ring := PackedVector2Array()
	for i in 16:
		ring.append(Vector2.from_angle(TAU * i / 16.0) * blast_radius)
	flash.polygon = ring
	flash.color = Color(1.0, 0.48, 0.18, 0.55)
	flash.global_position = global_position
	flash.z_index = 900
	get_parent().add_child(flash)
	var fade := flash.create_tween()
	fade.tween_property(flash, "modulate:a", 0.0, 0.35)
	fade.tween_callback(flash.queue_free)
