class_name GrebloDouble
extends Enemy

## Hangar machinery, not a hacker or a potion copy: a translucent cut-out on a trolley,
## or a jointed dummy with a crossbow. One hit knocks it down for the rest of the fight.
## `armed` doubles shoot ordinary bolts; the others only imitate the warning.
var run_route := PackedVector2Array()
var holds_keys := false
var mechanical := false
var armed := false
var rail_end := Vector2.ZERO
var broken := false
var shots_fired := 0
var feints := 0
var _clock := 0.0
var _cycle := 2.0
var _warning_left := 0.0
var _aim_direction := Vector2.RIGHT
var _warning: Line2D
var _base: Node2D

func _ready() -> void:
	super._ready()
	# Weapons hit through the ordinary enemy/teams targeting, but a cardboard panel doesn't
	# stop someone walking. The cabinets and cargo remain solid.
	collision_layer = 8
	collision_mask = 1 | 16
	_sprite.offset = _sprite.position
	_sprite.position = Vector2.ZERO
	_sprite.modulate.a = 0.22
	_base = Node2D.new()
	add_child(_base)
	var frame := Line2D.new()
	frame.points = PackedVector2Array([Vector2(-7, 0), Vector2(7, 0)])
	frame.width = 2.0
	frame.default_color = Color("59616c")
	_base.add_child(frame)
	for x in [-5, 5]:
		var wheel := Polygon2D.new()
		wheel.polygon = PackedVector2Array([Vector2(x - 1, -1), Vector2(x + 1, -1), Vector2(x + 1, 2), Vector2(x - 1, 2)])
		wheel.color = Color("b89c58")
		_base.add_child(wheel)
	if mechanical:
		var bow := Line2D.new()
		bow.points = PackedVector2Array([Vector2(7, -15), Vector2(12, -12), Vector2(7, -9), Vector2(10, -12), Vector2(2, -12)])
		bow.default_color = Color("c4ac67")
		bow.width = 1.0
		bow.modulate.a = 0.4
		_sprite.add_child(bow)
		# Sprite coordinates start at its top left; put the crossbow by its hands.
		bow.position = -_sprite.position

func _physics_process(delta: float) -> void:
	if broken:
		return
	_clock += delta
	z_index = 100 + int(global_position.y)
	# The panel is translucent material. Unlike Greblo's potion it never disappears completely.
	_sprite.modulate.a = 0.22 + 0.04 * sin(_clock * 2.0)
	if holds_keys:
		_sprite.modulate.a = 1.0
		return
	if not run_route.is_empty():
		var next := run_route[0]
		_sprite.flip_h = next.x < global_position.x
		global_position = global_position.move_toward(next, delta * 86.0)
		if global_position == next:
			run_route.remove_at(0)
			if run_route.is_empty():
				holds_keys = true
		return
	if not mechanical:
		# A straight rail is the tell: it repeats the same movement, never walking round cargo.
		var share := (sin(_clock * 0.65 - PI / 2.0) + 1.0) * 0.5
		var next := spawn_position.lerp(rail_end, share)
		_sprite.flip_h = next.x < global_position.x
		global_position = next
		return
	if _warning_left > 0.0:
		_warning_left -= delta
		if _warning_left <= 0.0:
			_clear_double_warning()
			if armed:
				var bolt := Projectile.new()
				get_parent().add_child(bolt)
				bolt.configure(global_position + Vector2(0, -4), _aim_direction, 14, 190.0, 220.0, false)
				bolt.collision_mask |= SmokvaBrawler.DASH_BLOCKERS
				shots_fired += 1
			else:
				feints += 1
			_cycle = 5.0
		return
	_cycle -= delta
	if _cycle <= 0.0:
		var world := get_parent().get_parent() as GameWorld
		if world == null or world.party_leader() == null:
			return
		var target := world.party_leader()
		if target.global_position.distance_to(global_position) > 250.0:
			_cycle = 1.0
			return
		_aim_direction = (target.global_position - global_position).normalized()
		_sprite.flip_h = _aim_direction.x < 0.0
		_warning = Line2D.new()
		_warning.points = PackedVector2Array([Vector2(0, -4), _aim_direction * 220.0 + Vector2(0, -4)])
		_warning.default_color = Color(FlagshipAdmin.VIOLET, 0.55)
		_warning.width = 1.0
		add_child(_warning)
		# A false warning cuts off early; the armed dummy leaves a full second to dodge.
		_warning_left = 1.0 if armed else 0.55
		_label.text = "clack"
		_label.visible = true
		var tween := _label.create_tween()
		tween.tween_property(_label, "modulate:a", 0.0, 0.5).from(1.0)

func _clear_double_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null

func take_damage(amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
	if broken or amount <= 0:
		return
	broken = true
	health = 0
	remove_from_group("damageable")
	_clear_double_warning()
	_sprite.modulate = Color("a98b62") if not mechanical else Color("8e98a4")
	_label.text = "Cardboard!" if not mechanical else "A mechanism!"
	_label.visible = true
	_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_sprite, "rotation", PI / 2.0, 0.22)
	# Leave the broken dummy on the deck; it never becomes a real foe or gives a reward.
	tween.tween_property(_sprite, "modulate:a", 0.45, 0.2)
	tween.tween_property(_label, "modulate:a", 0.0, 0.5).set_delay(1.0)
