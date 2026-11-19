class_name PjeskersBoss
extends SokolEnemy

## Colonel Pjeskers of the Sokoli, Julius's cook, in the basement kitchen of
## the palace on Ambar (AmbarWorld). He fights with an iron frying pan, beside
## the hackers who work in his kitchen, and the kitchen's traps
## (KitchenTrap) are his. He runs up the service stairs at a third of his
## health (SokolEnemy).
## - Once unmasked he runs to `hold_at`, the far corner of the kitchen, and
##   waits there behind his traps and his men until one of the other side
##   comes within HOLD_REACH or hits him. Nothing stops his run there, since
##   the fight starts with the party right beside him. He bats arrows on the
##   way and while he waits. If something stops him for STUCK_SECONDS on the
##   way, he waits where he stands instead.
## - A hit of his pan leaves its target dizzy for DIZZY_SECONDS: they walk at
##   DIZZY_SLOW of their speed (AmbarWorld.movement_factor), with stars over
##   their head.
## - He bats an arrow or bolt flying at him straight back at whoever shot it,
##   once every BAT_COOLDOWN seconds.
## - Every COOK_EVERY seconds, while one of his allies is hurt, he goes back to
##   his stove and cooks for COOK_SECONDS (steam rises from the pot), then
##   throws a dish that splits into a plate for each of up to PLATES hurt
##   allies. A plate flies for LOB_SECONDS and heals the ally it lands at by
##   the definition's "dish_heal", unless one of the other side stands within
##   PLATE_REACH of it when it lands: then the plate is knocked to the floor.
##   He cannot feed himself.
## - A hit while he cooks spoils the dish, and losing a dish either way makes
##   him angry for ANGRY_SECONDS: his pan comes round twice as fast.

const ART := "res://assets/art/ambar/pjeskers.png"
const COOK_ART := "res://assets/art/ambar/pjeskers_cook.png"
const DIZZY_SECONDS := 1.6
const DIZZY_SLOW := 0.45
## Wider than his body, so a shot is batted before it hits him.
const BAT_REACH := 40.0
const BAT_COOLDOWN := 2.5
const COOK_EVERY := 9.0
const COOK_SECONDS := 1.8
## An ally below this share of its health counts as hurt.
const HURT_SHARE := 0.85
const PLATES := 3
const LOB_SECONDS := 0.6
const PLATE_REACH := 14.0
const ANGRY_SECONDS := 5.0
const STOVE_REACH := 8.0
const HOLD_REACH := 80.0
const STUCK_SECONDS := 1.0

## Where he cooks; AmbarWorld sets it to the pjeskers_stove marker.
var stove := Vector2.ZERO
## Where he waits at the start of the fight; AmbarWorld sets it to the
## pjeskers_corner marker. Vector2.ZERO once he stops waiting.
var hold_at := Vector2.ZERO
var _cook_left := COOK_EVERY
var _going_to_stove := false
var _cooking := 0.0
var _bat_cooldown := 0.0
var _angry_left := 0.0
var _steam: Node2D
var _stuck := 0.0

## True when `mover` was hit by his pan less than DIZZY_SECONDS ago.
static func dizzy(mover: Node) -> bool:
	return mover != null and mover.has_meta("dizzy_until") and float(mover.get_meta("dizzy_until")) > Time.get_ticks_msec() / 1000.0

func holding() -> bool:
	return hold_at != Vector2.ZERO

func cooking() -> bool:
	return _cooking > 0.0

func going_to_stove() -> bool:
	return _going_to_stove

func angry() -> bool:
	return _angry_left > 0.0

## Allies below HURT_SHARE of their health, the most hurt first.
func hurt_allies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for ally in _allies():
		if ally.health < ally.max_health * HURT_SHARE:
			out.append(ally)
	out.sort_custom(func(a: Enemy, b: Enemy) -> bool: return float(a.health) / a.max_health < float(b.health) / b.max_health)
	return out

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	var was := health
	super.take_damage(amount, source_position)
	if health < was and holding() and _in_corner():
		_stop_holding()
	if health < was and cooking():
		_cooking = 0.0
		_steam.visible = false
		shout("My stew!")
		_get_angry()

func _physics_process(delta: float) -> void:
	if has_escaped or health <= 0 or _defeated:
		if _steam != null:
			_steam.visible = false
		super._physics_process(delta)
		return
	_bat_cooldown = maxf(0.0, _bat_cooldown - delta)
	_angry_left = maxf(0.0, _angry_left - delta)
	_bat_shots()
	if holding():
		_hold()
		return
	if cooking():
		velocity = Vector2.ZERO
		_cooking -= delta
		_steam.visible = true
		_steam.position.y = -30.0 - fmod(_cooking * 20.0, 6.0)
		if not cooking():
			_steam.visible = false
			_serve()
		return
	if _going_to_stove:
		if global_position.distance_to(stove) <= STOVE_REACH:
			_going_to_stove = false
			_cooking = COOK_SECONDS
			velocity = Vector2.ZERO
			shout("Order up in a moment!")
		else:
			_move_toward(stove, float(definition.get("speed", 50.0)) * 1.3)
			z_index = 100 + int(global_position.y)
		return
	_cook_left -= delta
	if _cook_left <= 0.0 and stove != Vector2.ZERO:
		_cook_left = COOK_EVERY
		if not hurt_allies().is_empty():
			_going_to_stove = true
			state = State.CHASE
			_attack_target = null
			_sprite.modulate = _base_modulate()
			shout("Who's hungry?")
			return
	if angry():
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	var before := state
	var swing_at := _attack_target
	super._physics_process(delta)
	if before == State.TELEGRAPH and state == State.RECOVER and is_instance_valid(swing_at) \
			and global_position.distance_to(swing_at.global_position) <= _attack_reach() + 5.0:
		_daze(swing_at)

func _ready() -> void:
	super._ready()
	_steam = Node2D.new()
	_steam.name = "Steam"
	_steam.visible = false
	for i in 3:
		var puff := Polygon2D.new()
		var points := PackedVector2Array()
		for step in 8:
			points.append(Vector2.from_angle(TAU * step / 8.0) * (3.0 - i * 0.6))
		puff.polygon = points
		puff.position = Vector2(-6 + 6 * i, -4 * i)
		puff.color = Color(1, 1, 1, 0.7)
		_steam.add_child(puff)
	add_child(_steam)

## Runs to his corner and waits there.
func _hold() -> void:
	for body in (_hostiles() if _in_corner() else []):
		if body.global_position.distance_to(global_position) <= HOLD_REACH:
			_stop_holding()
			return
	state = State.CHASE
	_attack_target = null
	if not _in_corner():
		var was_at := global_position
		_move_toward(hold_at, float(definition.get("speed", 50.0)) * 1.3)
		z_index = 100 + int(global_position.y)
		_stuck = _stuck + get_physics_process_delta_time() if global_position.distance_to(was_at) < 0.3 else 0.0
		if _stuck >= STUCK_SECONDS:
			hold_at = global_position
	else:
		velocity = Vector2.ZERO

func _in_corner() -> bool:
	return holding() and global_position.distance_to(hold_at) <= STOVE_REACH

func _stop_holding() -> void:
	hold_at = Vector2.ZERO
	_cook_left = COOK_EVERY
	shout("Now you're in my kitchen!")

func _daze(target: Node2D) -> void:
	target.set_meta("dizzy_until", Time.get_ticks_msec() / 1000.0 + DIZZY_SECONDS)
	var stars := Label.new()
	stars.name = "DizzyStars"
	stars.text = "* * *"
	stars.position = Vector2(-14, -40)
	stars.size = Vector2(28, 10)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.add_theme_font_size_override("font_size", 8)
	stars.add_theme_color_override("font_color", Color("ffe680"))
	var old := target.get_node_or_null("DizzyStars")
	if old != null:
		old.queue_free()
	target.add_child(stars)
	var tween := stars.create_tween()
	tween.tween_property(stars, "rotation", 0.3, DIZZY_SECONDS * 0.5)
	tween.tween_property(stars, "rotation", -0.3, DIZZY_SECONDS * 0.5)
	tween.tween_callback(stars.queue_free)

## Sends one arrow or bolt flying at him back the way it came.
func _bat_shots() -> void:
	if _bat_cooldown > 0.0:
		return
	var teams := _teams()
	if teams == null or get_parent() == null:
		return
	var mine := teams.team_of(self)
	var middle := global_position + Vector2(0, -10)
	for node in get_parent().get_children():
		if not node is Projectile or node.is_queued_for_deletion():
			continue
		var shot := node as Projectile
		var team := teams.team_of(shot)
		if team < 0 or team == mine or shot.global_position.distance_to(middle) > BAT_REACH:
			continue
		if shot.direction.dot(middle - shot.global_position) <= 0.0:
			continue
		shot.direction = -shot.direction
		shot.from_player = false
		shot._hit_ids.clear()
		shot._travelled = 0.0
		shot._origin = shot.global_position
		teams.helper_team[shot.get_instance_id()] = mine
		shot.collision_mask = (shot.collision_mask & ArenaTeams.WALLS) | ArenaTeams.TEAM_LAYERS[1 - mine]
		for child in shot.get_children():
			if child is Polygon2D:
				(child as Polygon2D).rotation = shot.direction.angle()
		shot.set_meta("batted", true)
		_bat_cooldown = BAT_COOLDOWN
		shout("Back to you!")
		return

## The dish is ready: a plate flies to each of up to PLATES hurt allies.
func _serve() -> void:
	var hungry := hurt_allies()
	if hungry.is_empty():
		shout("Nobody? Fine.")
		return
	for i in mini(PLATES, hungry.size()):
		var plate := Plate.new()
		plate.cook = self
		plate.eater = hungry[i]
		plate.heal_amount = int(definition.get("dish_heal", 40))
		plate.global_position = global_position + Vector2(0, -16)
		get_parent().add_child(plate)
	shout("Eat!")

func _get_angry() -> void:
	_angry_left = ANGRY_SECONDS
	shout("You'll pay for that!")

## A plate thrown at one of his allies.
class Plate extends Node2D:
	var cook: PjeskersBoss
	var eater: Enemy
	var heal_amount := 40
	var _from := Vector2.ZERO
	var _time := 0.0
	var _done := false

	func _ready() -> void:
		add_to_group(SmokvaBrawler.FX_GROUP)
		add_to_group("pjeskers_plate")
		_from = global_position
		z_index = 900
		var dish := Polygon2D.new()
		var points := PackedVector2Array()
		for step in 10:
			points.append(Vector2.from_angle(TAU * step / 10.0) * Vector2(5, 3))
		dish.polygon = points
		dish.color = Color(0.86, 0.88, 0.9)
		add_child(dish)
		var food := Polygon2D.new()
		food.polygon = PackedVector2Array([Vector2(-3, -1), Vector2(0, -3), Vector2(3, -1), Vector2(0, 1)])
		food.color = Color(0.84, 0.25, 0.2)
		add_child(food)

	func _physics_process(delta: float) -> void:
		if _done:
			return
		if not is_instance_valid(eater) or eater.health <= 0:
			_drop()
			return
		_time += delta
		var t := clampf(_time / PjeskersBoss.LOB_SECONDS, 0.0, 1.0)
		var to := eater.global_position + Vector2(0, -4)
		global_position = _from.lerp(to, t) + Vector2(0, -28.0 * sin(PI * t))
		if t < 1.0:
			return
		_done = true
		var teams: ArenaTeams = cook._teams() if is_instance_valid(cook) else null
		for body in SmokvaBrawler._hostiles_of(get_tree(), teams, teams.team_of(eater) if teams != null else 1):
			if body.global_position.distance_to(to) <= PjeskersBoss.PLATE_REACH:
				_drop()
				if is_instance_valid(cook) and not cook.has_escaped:
					cook._get_angry()
				return
		SokolEnemy.heal(eater, heal_amount)
		queue_free()

	## Knocked to the floor: it breaks and fades.
	func _drop() -> void:
		_done = true
		rotation = 0.6
		modulate = Color(0.7, 0.7, 0.7)
		z_index = 50
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 1.0)
		tween.tween_callback(queue_free)
