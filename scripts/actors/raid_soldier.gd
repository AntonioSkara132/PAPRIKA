class_name RaidSoldier
extends CharacterBody2D

## A Confederation soldier deployed with the player for the trench raid on Artichoke.
## Q (follow) keeps it in formation behind the player, R (hold) keeps it where the
## order was given and T (attack) sends it at the nearest Republic soldier or cannon.
## Typed orders in the counterattack add a hold at a given point, a patrol
## between two points and a hunt: the soldier goes after the nearest attacker
## anywhere on the field, or only those around a given point, and waits there
## when none are left. In every order it attacks enemies already within its
## weapon's reach: archers shoot arrows, spearmen and swordsmen strike up close.

signal downed(soldier_id: String)

const SPEED := 74.0
const MAX_HEALTH := 30
const ATTACK_SIGHT := 210.0
const REPATH_SECONDS := 0.5
## A hunt at a point takes on attackers within this distance of the point.
const HUNT_AREA := 150.0
## Formation places behind the player for follow, one per squad slot.
## A following soldier stops fighting when the player is farther away than this
## and walks back to its place; it fights again once it is within FOLLOW_REJOINED
## of that place.
const FOLLOW_LEASH := 80.0
const FOLLOW_REJOINED := 16.0
## A leap lasts LEAP_SECONDS, crosses at most LEAP_MAX_CELLS tiles that cannot
## be walked, and is taken only when walking round is at least LEAP_DETOUR times
## longer than the straight line, or when there is no way round at all.
const LEAP_SECONDS := 0.6
const LEAP_MAX_CELLS := 5
const LEAP_DETOUR := 1.3
const LEAP_HEIGHT := 26.0
## A soldier that can leap walks straight at an obstacle and jumps once it is this close.
const LEAP_TAKEOFF := 36.0
## No blow or shot lands on a soldier in the air. Out of the player's hands, a
## soldier that can leap (Davor) hops out of the way when an enemy winds up a
## strike at him or a shot flies straight at him from within DODGE_SEE: at
## most once every DODGE_COOLDOWN seconds, and then only with DODGE_CHANCE.
const DODGE_SEE := 60.0
## How far off a shot's line he still counts as in its way.
const DODGE_LANE := 14.0
const DODGE_COOLDOWN := 3.0
const DODGE_CHANCE := 0.6
## A dodge hop shorter than this is not worth taking.
const DODGE_MIN_HOP := 24.0
## How long Sandro's mind control (SnowTurtle) turns a companion against the party.
const CHARM_SECONDS := 5.0
## A charmed companion hits the party for this share of its strike damage.
const CHARM_DAMAGE_SHARE := 0.5
const FOLLOW_SLOTS := [Vector2(-18, 16), Vector2(18, 16), Vector2(-34, 30), Vector2(34, 30), Vector2(-12, 40), Vector2(12, 40), Vector2(-30, 54), Vector2(30, 54)]

var soldier_id := ""
var soldier_name := "Soldier"
## "bow", "spear" or "sword".
var weapon := "bow"
## False for a soldier who never attacks, such as the sapper on the fleet strike.
var fights := true
var max_health := MAX_HEALTH
var health := MAX_HEALTH
## Taken off every hit, but a hit always does at least 1 damage. Soldiers wear
## wooden armor (1); Sapper Vuk wears padded armor (2).
var armor := 1
## Times this, every hit before the armor (BugBeard's locusts have chewed on it: BugbeardLast.Chewers).
var damage_scale := 1.0
var speed := SPEED
## Damage of each sword or spear strike, and seconds between strikes; 0 uses the weapon's own.
var strike_damage := 0
var strike_cooldown := 0.0
## A following soldier attacks enemies within this distance, not only those in
## its weapon's reach; 0 keeps to the reach.
var follow_sight := 0.0
## A swordsman who also carries a bow shoots at enemies within this distance
## while closing in on them; 0 for no bow.
var bow_range := 0.0
var bow_damage := 12
## Leaps over ledges, fences, streams and walls when walking round is much
## longer or impossible.
var can_leap := false
## Seconds after being downed until the soldier gets up with full health; 0 stays down.
var get_up_seconds := 0.0
## Where a downed soldier with no get-up timer reappears once the body the
## player is in (GameWorld.controlled_actor) leaves them behind. INF keeps them
## lying where they fell.
var return_point := Vector2.INF
const LEFT_BEHIND_DISTANCE := 480.0
var _get_up_left := 0.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.INF
var _leap_time := -1.0
var _leap_shadow: Polygon2D
## The share of attacks he tries to dodge; DODGE_CHANCE unless a test sets it.
var dodge_chance := DODGE_CHANCE
var _dodge_cooldown := 0.0
var _collision: CollisionShape2D
## "follow", "hold", "attack", "patrol" or "hunt".
var order := "follow"
var hold_point := Vector2.ZERO
## The two ends of a patrol; hold_point is the end the soldier is walking to.
var patrol_points := PackedVector2Array()
## Where a hunt takes place; Vector2.INF hunts across the whole field.
var hunt_point := Vector2.INF
## What the soldier is doing, in words, for the HUD.
var task_label := "follow"
var facing := Vector2.DOWN
var down := false
var returning := false
var slot := 0
var _cooldown := 0.0
## True while a following soldier is walking back to the player and not fighting.
var rejoining := false
var _path := PackedVector2Array()
var _path_index := 0
var _path_goal := Vector2.INF
var _repath := 0.0
var _sprite: Sprite2D
## A health bar instead of a name label: six name labels in formation overlap.
var _health_bar: Line2D
## The weapon drawn in the soldier's hand; it rises with the sprite in a leap.
var _gear: Line2D
var _world: GameWorld
## True while the player is in this body, as when switching bodies with Donat
## on Smokva or moving through the travelling party (TravelParty). The movement
## keys move it, and the fighting AI is off. For a companion with
## halve_when_controlled, taking control halves its maximum and current health
## and giving it up doubles them back; while any companion is controlled the
## player's own body has double health (GameState.set_body_controlled).
var controlled := false:
	set(on):
		if on == controlled:
			return
		controlled = on
		if on and charmed_left > 0.0:
			end_charm()
		_scale_health_for_control(on)
		if doubles_player_body:
			GameState.set_body_controlled(self, on)
## Whether taking this body doubles the MC's health. False in the hacker arena
## when the MC is not on this body's team (ArenaWorld.play).
var doubles_player_body := true
## Donat and Davor: the player in their body fights better than their AI, so
## they need only half the health (see controlled).
var halve_when_controlled := false
## The autonomous maximum, kept while the health is halved.
var _full_max_health := 0
## What talking to this companion does; see set_talk.
var talk := Callable()
## Seconds left of Sandro's mind control: the companion attacks the nearest of
## the party instead of the enemy (see charm).
var charmed_left := 0.0

## Shows or hides the weapon in the soldier's hand, as when it has been taken away.
func show_gear(on: bool) -> void:
	if _gear != null:
		_gear.visible = on

func configure(id: String, display_name: String, texture_path: String, position: Vector2, weapon_kind: String, formation_slot: int, world: GameWorld) -> void:
	soldier_id = id
	soldier_name = display_name
	weapon = weapon_kind
	slot = formation_slot
	_world = world
	global_position = position
	hold_point = position
	collision_layer = 4 | 64
	collision_mask = 1 | 16
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture = load(texture_path) as Texture2D
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	if _sprite.texture != null:
		_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2)
	add_child(_sprite)
	var gear := Line2D.new()
	gear.width = 2.0
	gear.z_index = 2
	match weapon:
		"bow":
			gear.points = PackedVector2Array([Vector2(9, -19), Vector2(13, -16), Vector2(15, -12), Vector2(13, -8), Vector2(9, -6), Vector2(9, -19)])
			gear.default_color = Color("ba8953")
		"spear":
			gear.points = PackedVector2Array([Vector2(7, -5), Vector2(10, -23), Vector2(10, -26)])
			gear.default_color = Color("dfd9b8")
		_:
			gear.points = PackedVector2Array([Vector2(7, -5), Vector2(11, -12), Vector2(13, -20)])
			gear.default_color = Color("d7e3e4")
	add_child(gear)
	_gear = gear
	_collision = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(8, 6)
	_collision.shape = box
	_collision.position = Vector2(0, -3)
	add_child(_collision)
	var bar_back := Line2D.new()
	bar_back.width = 3.0
	bar_back.default_color = Color("1c1730")
	bar_back.points = PackedVector2Array([Vector2(-9, -30), Vector2(9, -30)])
	bar_back.z_index = 3
	add_child(bar_back)
	_health_bar = Line2D.new()
	_health_bar.width = 2.0
	_health_bar.default_color = Color("7fd36b")
	_health_bar.z_index = 4
	add_child(_health_bar)
	_refresh_health_bar()

func _ready() -> void:
	add_to_group("party_target")
	add_to_group("raid_soldier")

## Lets the player talk to this companion with the interact key. The prompt
## only goes to a companion when nothing else is in reach (interaction_priority),
## since companions in "follow" are always close.
func set_talk(action: Callable) -> void:
	talk = action
	if talk.is_valid():
		add_to_group("interactable")
	elif is_in_group("interactable"):
		remove_from_group("interactable")

func get_interaction_text() -> String:
	return "Talk to %s" % soldier_name

func interaction_priority() -> int:
	return 2

func interact(_actor: Node) -> void:
	if talk.is_valid() and not down:
		talk.call()

func set_order(next_order: String) -> void:
	order = next_order
	hold_point = global_position
	patrol_points = PackedVector2Array()
	hunt_point = Vector2.INF
	task_label = next_order
	_path_goal = Vector2.INF

## Walks to `point` and holds there.
func hold_at(point: Vector2, label: String) -> void:
	set_order("hold")
	hold_point = point
	task_label = label

## Walks to `first`, then back and forth between the two points.
func patrol_between(first: Vector2, second: Vector2, label: String) -> void:
	set_order("patrol")
	patrol_points = PackedVector2Array([first, second])
	hold_point = first
	task_label = label

## Goes after attackers: the nearest anywhere when `area` is Vector2.INF,
## otherwise those around `area`. With nobody to fight it waits at `wait_point`.
func hunt(area: Vector2, wait_point: Vector2, label: String) -> void:
	set_order("hunt")
	hunt_point = area
	hold_point = wait_point
	task_label = label

## Walks back to `point` and leaves the field there; used when the raid ends.
func return_to(point: Vector2) -> void:
	returning = true
	hold_point = point
	_path_goal = Vector2.INF
	remove_from_group("party_target")

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if down or returning or amount <= 0 or leaping() or OptoFighter.shielded(self):
		return
	amount = OptoFighter.link_absorbs(self, amount)
	if amount <= 0:
		return
	health = maxi(0, health - GameData.armored_damage(roundi(amount * damage_scale), armor))
	GameState.note_hit(self, source_position)
	GameAudio.play("grunt", 400)
	_refresh_health_bar()
	if health == 0:
		_fall()
		return
	_sprite.modulate = Color(1.0, 0.45, 0.45)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.3)

## Lies down at 0 health: out of the fight until he gets up or is revived.
func _fall() -> void:
	_end_leap(false)
	charmed_left = 0.0
	down = true
	_get_up_left = get_up_seconds
	velocity = Vector2.ZERO
	collision_layer = 0
	remove_from_group("party_target")
	_sprite.modulate = Color(0.55, 0.55, 0.62)
	_sprite.rotation = -PI * 0.5
	_sprite.position = Vector2(-_sprite.texture.get_height() * 0.5, 2) if _sprite.texture != null else Vector2.ZERO
	downed.emit(soldier_id)

func _physics_process(delta: float) -> void:
	if controlled:
		_step_controlled(delta)
		return
	z_index = 100 + int(global_position.y)
	if down and _get_up_left > 0.0:
		_get_up_left -= delta
		if _get_up_left <= 0.0:
			get_up()
	elif down and return_point.is_finite() and _world != null and _world.player != null and global_position.distance_to(_world.controlled_actor().global_position) > LEFT_BEHIND_DISTANCE:
		global_position = return_point
		revive(max_health / 4)
		GameState.notify("%s was carried back to the arrival point." % soldier_name)
	if down or _world == null or _world.player == null:
		velocity = Vector2.ZERO
		return
	if leaping():
		_step_leap(delta)
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_repath -= delta
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if can_leap and charmed_left <= 0.0 and not returning and _dodge():
		return
	if charmed_left > 0.0:
		_step_charmed(delta)
		return
	if returning:
		if global_position.distance_to(hold_point) < 10.0:
			queue_free()
		else:
			_walk_to(hold_point, speed)
		return
	var reach := _reach()
	_check_leash()
	var target: Node2D = null if rejoining else _choose_target(reach)
	if target != null:
		if order == "hunt" and not hunt_point.is_finite():
			hold_point = global_position
		var offset := target.global_position - global_position
		var in_reach := offset.length() <= reach * (0.85 if is_archer() else 1.0)
		if in_reach:
			facing = offset.normalized()
			velocity = Vector2.ZERO
			_strike(target)
			return
		if bow_range > 0.0 and offset.length() <= bow_range and _cooldown <= 0.0:
			_loose_arrow(target, bow_damage)
		if order in ["attack", "hunt"] or (order == "follow" and follow_sight > 0.0):
			_walk_to(target.global_position, speed)
			return
	match order:
		"hunt":
			# Wait at the hunt place, or where the last fight ended.
			if global_position.distance_to(hold_point) > 6.0:
				_walk_to(hold_point, speed)
			else:
				velocity = Vector2.ZERO
		"patrol":
			if global_position.distance_to(hold_point) <= 6.0:
				hold_point = patrol_points[1] if hold_point == patrol_points[0] else patrol_points[0]
			_walk_to(hold_point, speed)
		"hold":
			if global_position.distance_to(hold_point) > 6.0:
				_walk_to(hold_point, speed)
			else:
				velocity = Vector2.ZERO
		_:
			var leader := _world.party_leader().global_position
			var goal: Vector2 = leader + FOLLOW_SLOTS[slot % FOLLOW_SLOTS.size()]
			if global_position.distance_to(goal) > 10.0:
				_walk_to(goal, speed * (1.25 if global_position.distance_to(leader) > 70.0 else 1.0))
			else:
				velocity = Vector2.ZERO

## Turns this companion against the party for `seconds` (Sandro's mind control).
## Taking control of the body, or being knocked down, ends it.
func charm(seconds: float) -> void:
	if controlled or down:
		return
	charmed_left = seconds
	_sprite.modulate = Color(0.55, 1.0, 0.92)

func end_charm() -> void:
	charmed_left = 0.0
	if not down:
		_sprite.modulate = Color.WHITE

## Charmed: walks at the nearest of the party and hits them.
func _step_charmed(delta: float) -> void:
	charmed_left -= delta
	if charmed_left <= 0.0 or controlled:
		end_charm()
		return
	var target: Node2D = null
	var best := INF
	for candidate in get_tree().get_nodes_in_group("party_target"):
		if candidate == self or not candidate is Node2D or not (candidate as Node2D).visible or not candidate.has_method("take_damage"):
			continue
		var distance := global_position.distance_to((candidate as Node2D).global_position)
		if distance < best:
			target = candidate
			best = distance
	if target == null:
		velocity = Vector2.ZERO
		return
	var offset := target.global_position - global_position
	if offset.length() <= 26.0:
		facing = offset.normalized()
		velocity = Vector2.ZERO
		if _cooldown <= 0.0:
			_cooldown = strike_cooldown if strike_cooldown > 0.0 else 0.9
			target.take_damage(maxi(1, int(round((strike_damage if strike_damage > 0 else 10) * CHARM_DAMAGE_SHARE))), global_position)
		return
	_walk_to(target.global_position, speed)

## The player moves this body with the movement keys.
func _step_controlled(delta: float) -> void:
	z_index = 100 + int(global_position.y)
	_cooldown = maxf(0.0, _cooldown - delta)
	velocity = Vector2.ZERO
	if down:
		if _get_up_left > 0.0:
			_get_up_left -= delta
			if _get_up_left <= 0.0:
				get_up()
		return
	if leaping():
		_step_leap(delta)
		return
	if _world == null or _world.player == null or _world.player.ui_is_open() or get_tree().paused:
		return
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if movement.length_squared() > 0.01:
		facing = movement.normalized()
	velocity = movement * speed * _world.movement_factor(global_position, self)
	move_and_slide()

func _check_leash() -> void:
	if order != "follow":
		rejoining = false
		return
	var leader := _world.party_leader().global_position
	if global_position.distance_to(leader) > FOLLOW_LEASH:
		rejoining = true
	elif rejoining and global_position.distance_to(leader + FOLLOW_SLOTS[slot % FOLLOW_SLOTS.size()]) <= FOLLOW_REJOINED:
		rejoining = false

func _choose_target(reach: float) -> Node2D:
	if not fights:
		return null
	if order == "hunt":
		var close: Node2D = _world.nearest_foe(global_position, reach)
		if close != null:
			return close
		if hunt_point.is_finite():
			return _world.nearest_foe(hunt_point, HUNT_AREA)
		return _world.nearest_foe(global_position, INF)
	var sight := ATTACK_SIGHT if order == "attack" else (maxf(reach, follow_sight) if order == "follow" else reach)
	var enemy: Node2D = _world.nearest_foe(global_position, sight)
	if enemy != null:
		return enemy
	if order == "attack" and _world.has_method("nearest_intact_cannon"):
		return _world.call("nearest_intact_cannon", global_position, ATTACK_SIGHT * 0.6)
	return null

## A strike at `target`, or with no target (the player's attack key in this
## body with nobody in reach) a swing or an arrow along `facing`.
func _strike(target: Node2D) -> void:
	if _cooldown > 0.0:
		return
	if is_archer():
		_loose_arrow(target, 7)
	else:
		_cooldown = strike_cooldown if strike_cooldown > 0.0 else (1.1 if weapon == "spear" else 0.9)
		if target != null and target.has_method("take_damage"):
			target.take_damage(strike_damage if strike_damage > 0 else (9 if weapon == "spear" else 10), global_position)
		var line := Line2D.new()
		line.width = 2.0
		line.default_color = Color(0.8, 0.96, 0.76, 0.9)
		line.points = PackedVector2Array([facing * 7.0 + Vector2(0, -7), facing * _reach() + Vector2(0, -7)])
		line.z_index = 950
		add_child(line)
		var tween := create_tween()
		tween.tween_property(line, "modulate:a", 0.0, 0.14)
		tween.tween_callback(line.queue_free)

## Seconds until this soldier's next close blow can land on `target`, INF if
## none is coming. A soldier's blow has no wind-up, so this is the time left
## on its cooldown while `target` stands in its reach. Arrows are read from the
## Projectile itself. Only the arena asks (ArenaProxy), for Donat's evade.
func seconds_until_hit(target: Node2D) -> float:
	if down or returning or not fights or is_archer() or charmed_left > 0.0 or target == null:
		return INF
	if global_position.distance_to(target.global_position) > _reach() + 5.0:
		return INF
	return _cooldown

func _loose_arrow(target: Node2D, damage: int) -> void:
	_cooldown = 1.15
	var projectile := Projectile.new()
	get_parent().add_child(projectile)
	var origin := global_position + Vector2(0, -8)
	var reach := bow_range if bow_range > 0.0 else _reach()
	var direction := facing if target == null else (target.global_position + Vector2(0, -4) - origin).normalized()
	projectile.configure(origin, direction, damage, 200.0, reach + 20.0, true)

## Stands up with the given health instead of full health.
func _scale_health_for_control(on: bool) -> void:
	if not halve_when_controlled:
		return
	if on:
		_full_max_health = max_health
		max_health = maxi(1, ceili(max_health / 2.0))
		health = mini(ceili(health / 2.0), max_health)
	elif _full_max_health > 0:
		max_health = _full_max_health
		health = mini(health * 2, max_health)
		_full_max_health = 0
	if _health_bar != null:
		_refresh_health_bar()

## The health this companion has when acting on its own: what is saved, so a save
## made while the player is in its body loads at the right health.
func autonomous_health() -> int:
	return mini(health * 2, _full_max_health) if controlled and halve_when_controlled and _full_max_health > 0 else health

func _exit_tree() -> void:
	# A world freed (by travel or a load) while the player is in this body.
	GameState.set_body_controlled(self, false)

func revive(new_health: int) -> void:
	get_up()
	health = clampi(new_health, 1, max_health)
	_refresh_health_bar()

## Puts the soldier down without a hit, as when a save stored them downed.
## Nothing stops it, not even Opto's shield.
func knock_down() -> void:
	if down:
		return
	health = 0
	_refresh_health_bar()
	_fall()

## Stands up again with full health after being downed.
func get_up() -> void:
	if not down:
		return
	down = false
	_get_up_left = 0.0
	health = max_health
	collision_layer = 4 | 64
	if not returning:
		add_to_group("party_target")
	_sprite.modulate = Color.WHITE
	_sprite.rotation = 0.0
	if _sprite.texture != null:
		_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2)
	_path_goal = Vector2.INF
	_refresh_health_bar()

func is_archer() -> bool:
	return weapon == "bow"

func _reach() -> float:
	match weapon:
		"bow":
			return 150.0
		"spear":
			return 40.0
	return 26.0

func _walk_to(goal: Vector2, walk_speed: float) -> void:
	var navigation := _world.tiled_loader
	if _repath <= 0.0 or _path_goal.distance_to(goal) > 12.0 or _path_index >= _path.size():
		_path = navigation.get_walk_path(global_position, goal)
		# Skip the centre of the current cell so a repath never walks backwards.
		_path_index = 1 if _path.size() > 1 else 0
		_path_goal = goal
		_repath = REPATH_SECONDS
		# Mladen's seal (KizaruSeal) keeps him on his feet.
		_leap_to = _plan_leap(goal) if can_leap and not KizaruSeal.on(self) else Vector2.INF
	if _leap_to.is_finite():
		# Run straight at the obstacle and jump once close enough.
		var takeoff := _leap_takeoff_point(_leap_to)
		if global_position.distance_to(takeoff) <= LEAP_TAKEOFF:
			_start_leap(_leap_to)
			return
		facing = (takeoff - global_position).normalized()
		velocity = facing * walk_speed * _world.movement_factor(global_position, self)
		var before := global_position
		move_and_slide()
		# Something blocks the straight run, such as a tree: jump from here.
		if global_position.distance_to(before) < walk_speed * get_physics_process_delta_time() * 0.3:
			_start_leap(_leap_to)
		return
	while _path_index < _path.size() and global_position.distance_to(_path[_path_index]) < 4.0:
		_path_index += 1
	if _path_index >= _path.size():
		velocity = Vector2.ZERO
		return
	var direction := _path[_path_index] - global_position
	facing = direction.normalized()
	velocity = facing * walk_speed * _world.movement_factor(global_position, self)
	move_and_slide()

# ---- leaping ----

## How far a leap on the player's key goes over open ground.
const CONTROLLED_HOP := 48.0

## The player's jump key (Shift) in a body that can leap, such as Davor's: over
## the nearest fence, stream or wall ahead along `facing` that a leap can cross,
## or a hop of up to CONTROLLED_HOP over open ground. False when there is no room.
func controlled_leap() -> bool:
	if not can_leap or not controlled or down or leaping() or _world == null or KizaruSeal.stops(self):
		return false
	var navigation := _world.tiled_loader
	var tile := float(navigation.tile_size.x)
	var direction := facing.normalized() if facing.length_squared() > 0.01 else Vector2.DOWN
	# An obstacle starting within LEAP_TAKEOFF ahead is jumped; one farther off is
	# walked up to first, as the AI does.
	var ahead := 4.0
	while ahead <= LEAP_TAKEOFF and navigation.is_walkable_position(global_position + direction * ahead):
		ahead += 4.0
	if ahead <= LEAP_TAKEOFF:
		var distance := ahead + tile
		while distance <= ahead + tile * (LEAP_MAX_CELLS + 2):
			var landing := leap_landing(global_position + direction * distance)
			if landing.is_finite():
				_start_leap(landing)
				return true
			distance += tile * 0.5
	return _hop(direction, 12.0)

## A leap of up to CONTROLLED_HOP along `direction` over open ground; false
## when there is less than `shortest` of room.
func _hop(direction: Vector2, shortest: float) -> bool:
	var navigation := _world.tiled_loader
	var hop := 0.0
	while hop + 4.0 <= CONTROLLED_HOP and navigation.is_walkable_position(global_position + direction * (hop + 4.0)):
		hop += 4.0
	if hop < shortest:
		return false
	_start_leap(global_position + direction * hop)
	return true

## Hops away from a blow or a shot coming at him (see DODGE_SEE); true when he
## jumped.
func _dodge() -> bool:
	if _dodge_cooldown > 0.0 or _world == null or _world.get("tiled_loader") == null or KizaruSeal.stops(self):
		return false
	var from := _threat()
	if not from.is_finite():
		return false
	_dodge_cooldown = DODGE_COOLDOWN
	if randf() > dodge_chance:
		return false
	var away := (global_position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	for direction: Vector2 in [away, away.orthogonal(), -away.orthogonal()]:
		if _hop(direction, DODGE_MIN_HOP):
			return true
	return false

## Where the danger comes from: an enemy winding up a strike at him, or a shot
## that can hit him flying at him from within DODGE_SEE. Vector2.INF if none.
func _threat() -> Vector2:
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and (node as Enemy).state == Enemy.State.TELEGRAPH and (node as Enemy)._attack_target == self:
			return (node as Node2D).global_position
	if get_parent() == null:
		return Vector2.INF
	for node in get_parent().get_children():
		if not node is Projectile or node.is_queued_for_deletion() or ((node as Projectile).collision_mask & collision_layer) == 0:
			continue
		var shot := node as Projectile
		var offset := global_position - shot.global_position
		if offset.length() > DODGE_SEE or shot.direction.dot(offset) <= 0.0:
			continue
		if absf(shot.direction.normalized().cross(offset)) <= DODGE_LANE:
			return shot.global_position
	return Vector2.INF

func leaping() -> bool:
	return _leap_time >= 0.0

## Where to land when the straight line to `goal` crosses an obstacle of at most
## LEAP_MAX_CELLS tiles, such as a fence, a stream, a ledge or a wall, and walking
## round is much longer or impossible. Vector2.INF when walking is better.
func _plan_leap(goal: Vector2) -> Vector2:
	var navigation := _world.tiled_loader
	# A follow place can fall inside a wall or a tree; aim for open ground next to it.
	var target := navigation.nearest_walkable_position(goal)
	if not target.is_finite():
		return Vector2.INF
	var straight := global_position.distance_to(target)
	if straight < 24.0:
		return Vector2.INF
	# An empty route means walking cannot get there at all, as behind a wall.
	var walk := INF if _path.is_empty() else _route_length(_path, global_position)
	if walk < straight * LEAP_DETOUR + 24.0:
		return Vector2.INF
	var landing := leap_landing(target)
	if not landing.is_finite():
		return Vector2.INF
	var after := navigation.get_walk_path(landing, target)
	if after.is_empty() or global_position.distance_to(landing) + _route_length(after, landing) > walk * 0.8:
		return Vector2.INF
	return landing

## Where a leap from here towards `target` lands: the first point past the
## obstacles on the straight line with room to stand and a walking route on to
## `target`. A gap that leads nowhere, such as the strip between a lamp post and
## a wall, is jumped as well, and its blocked tiles count with the rest.
## Vector2.INF when the line is clear, or when the blocked tiles crossed number
## more than LEAP_MAX_CELLS.
func leap_landing(target: Vector2) -> Vector2:
	var navigation := _world.tiled_loader
	var straight := global_position.distance_to(target)
	if straight < 1.0:
		return Vector2.INF
	var direction := (target - global_position) / straight
	var tile := Vector2(navigation.tile_size)
	var cells := {}
	var tried := {}
	var distance := 4.0
	# A target close behind the obstacle leaves little room before it, so the
	# search goes on up to two tiles past the target.
	while distance <= straight + tile.x * 2.0:
		var point := global_position + direction * distance
		var cell := Vector2i(floori(point.x / tile.x), floori(point.y / tile.y))
		if not navigation.is_walkable_position(point):
			cells[cell] = true
			if cells.size() > LEAP_MAX_CELLS:
				return Vector2.INF
		elif cells.is_empty() and distance > straight:
			return Vector2.INF
		elif not cells.is_empty() and not tried.has(cell) and _room_to_land(point, direction):
			# Each open tile is tried once; a tile cut off from the target is no landing.
			tried[cell] = true
			if not navigation.get_walk_path(point, target).is_empty():
				return point
		distance += 4.0
	return Vector2.INF

## True when the soldier landing at `point` stands clear of the obstacle behind
## it and of anything beside or ahead of it.
func _room_to_land(point: Vector2, direction: Vector2) -> bool:
	var navigation := _world.tiled_loader
	var side := direction.orthogonal() * 5.0
	for offset in [Vector2.ZERO, direction * 6.0, -direction * 5.0, side, -side]:
		if not navigation.is_walkable_position(point + offset):
			return false
	return true

## The last walkable point before the obstacle on the line to `landing`.
func _leap_takeoff_point(landing: Vector2) -> Vector2:
	var navigation := _world.tiled_loader
	var line := landing - global_position
	var length := line.length()
	if length < 1.0:
		return global_position
	var distance := 0.0
	while distance < length:
		if not navigation.is_walkable_position(global_position + line / length * (distance + 4.0)):
			return global_position + line / length * distance
		distance += 4.0
	return landing

func _route_length(route: PackedVector2Array, from: Vector2) -> float:
	var total := 0.0
	var last := from
	for point in route:
		total += last.distance_to(point)
		last = point
	return total

func _start_leap(landing: Vector2) -> void:
	KizaruSeal.power_used(self, "leap")
	_leap_from = global_position
	_leap_to = landing
	_leap_time = 0.0
	velocity = Vector2.ZERO
	_collision.set_deferred("disabled", true)
	facing = (landing - global_position).normalized()
	if _leap_shadow == null:
		_leap_shadow = Polygon2D.new()
		var points := PackedVector2Array()
		for step in 10:
			var angle := TAU * step / 10.0
			points.append(Vector2(cos(angle) * 7.0, sin(angle) * 3.0))
		_leap_shadow.polygon = points
		_leap_shadow.color = Color(0.11, 0.09, 0.19, 0.45)
		_leap_shadow.z_index = -1
		add_child(_leap_shadow)
	_leap_shadow.visible = true

func _step_leap(delta: float) -> void:
	_leap_time += delta
	var progress := clampf(_leap_time / LEAP_SECONDS, 0.0, 1.0)
	global_position = _leap_from.lerp(_leap_to, progress)
	# The shadow stays on the ground and the soldier is drawn above it.
	var lift := sin(progress * PI)
	if _sprite.texture != null:
		_sprite.position.y = -_sprite.texture.get_height() + 2 - lift * LEAP_HEIGHT
	_gear.position.y = -lift * LEAP_HEIGHT
	_leap_shadow.scale = Vector2.ONE * (1.0 - lift * 0.35)
	if progress >= 1.0:
		_end_leap(true)

## Ends a leap on landing, or puts the soldier back where it jumped from when
## the leap is cut short.
## Puts the soldier at `at` at once, as through a door. A leap in progress is
## dropped; it would otherwise carry on from where it started.
func place(at: Vector2) -> void:
	_end_leap(true)
	_leap_to = Vector2.INF
	_path_goal = Vector2.INF
	global_position = at
	velocity = Vector2.ZERO

func _end_leap(landed: bool) -> void:
	if not leaping():
		return
	if not landed:
		global_position = _leap_from
	_leap_time = -1.0
	_leap_to = Vector2.INF
	_path_goal = Vector2.INF
	_collision.set_deferred("disabled", false)
	if _sprite.texture != null:
		_sprite.position.y = -_sprite.texture.get_height() + 2
	_gear.position.y = 0.0
	if _leap_shadow != null:
		_leap_shadow.visible = false

func _refresh_health_bar() -> void:
	if _health_bar != null:
		var fraction := float(health) / max_health
		_health_bar.points = PackedVector2Array([Vector2(-8, -30), Vector2(-8 + 16.0 * fraction, -30)])
		_health_bar.default_color = Color("7fd36b") if fraction > 0.5 else Color("e8b04a") if fraction > 0.25 else Color("e0524a")
		_health_bar.get_parent().get_child(_health_bar.get_index() - 1).visible = health > 0
