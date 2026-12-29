class_name TravelParty
extends Node

## The companions travelling with the player, such as Donat and Davor after
## Bavarin. A world adds one as a child, adds the companions with
## add_companion, and passes its input, controlled_actor, party_leader,
## attack_as and drive_player_body through to it (SmokvaWorld does this).
##
## Keys, the same as for a deployed squad (GameWorld._unhandled_input):
## 1 puts the player in their own body, 2, 3 and 4 in the first, second and
## third companion's (RaidSoldier.controlled); Opto, the third, joins on Skamp.
## A companion added with playable false fights on his own and his key does
## nothing until set_playable (Opto in the Kiwi raid). Q, R and T order everyone
## the player is not in to follow, hold or attack, the player's own body included.
## A companion the player leaves follows, or, with leave_holding on, holds
## where the player left him. A companion the player is in who goes down sends
## the player back to their own body, unless keep_control_when_down is on (a
## duel on Skamp, which the world starts again).
## A body the player is not in acts on its last order: companions with their
## RaidSoldier AI, the player's body with _drive_body. Everyone in "follow"
## walks after the body the player is in.

## Every playable companion is down while the player cannot go back to their
## own body (player_playable off).
signal everyone_down

const ORDERS := ["follow", "hold", "attack"]
const SELECT_ACTIONS := ["party_player", "party_first", "party_second", "party_third"]
## How far the player's body looks for someone to fight on "attack".
const ATTACK_SIGHT := 110.0
## Where the player's body stands next to the leader on "follow".
const FOLLOW_OFFSET := Vector2(-16, 13)
const REPATH_SECONDS := 0.4

var world: GameWorld
var companions: Array[RaidSoldier] = []
## Companions the player cannot take over (set_playable).
var _not_playable: Array[RaidSoldier] = []
## Companions who still take Q/R/T orders while they can't be taken over (set_takes_orders).
var _takes_orders: Array[RaidSoldier] = []
## 0 is the player's own body, 1 and up the companions in the order added.
var controlled := 0
## When on, a companion the player leaves holds where he stands instead of following.
var leave_holding := false
## When on, the player stays in a companion's body when he goes down.
var keep_control_when_down := false
## When off, the player cannot go back to their own body (key 1), as while the
## MC is in the brig during the fight on the Istrator ship's bridge; a companion
## the player is in who goes down passes the player to the next one standing.
var player_playable := true
## The order for the player's body while the player is in a companion's.
var player_order := "follow"
var player_hold := Vector2.ZERO
var _path := PackedVector2Array()
var _path_index := 0
var _repath := 0.0

func _init(game_world: GameWorld = null) -> void:
	name = "TravelParty"
	world = game_world

## Adds `companion` (already in the world) to the party, following the player.
func add_companion(companion: RaidSoldier) -> void:
	companion.slot = companions.size()
	companion.controlled = false
	companion.set_order("follow")
	companion.downed.connect(func(_id: String) -> void: _on_downed(companion))
	companions.append(companion)

## Removes a departing companion and keeps body-selection indices consistent.
func remove_companion(companion: RaidSoldier) -> void:
	if not companions.has(companion):
		return
	select(0)
	companions.erase(companion)
	_not_playable.erase(companion)
	for i in companions.size():
		companions[i].slot = i

func controlled_actor() -> CharacterBody2D:
	var companion := _companion(controlled)
	return companion if companion != null else world.player

func controlled_name() -> String:
	var companion := _companion(controlled)
	return "%s's body" % companion.soldier_name if companion != null else "your own body"

## Whether the player can take over `companion` with his key.
func set_playable(companion: RaidSoldier, on: bool) -> void:
	_not_playable.erase(companion)
	if not on:
		_not_playable.append(companion)
		if companions.has(companion) and controlled == companions.find(companion) + 1:
			select(0)

func playable(companion: RaidSoldier) -> bool:
	return not _not_playable.has(companion)

## A companion who can't be taken over can still be ordered about, as the cuffed on Greblo's cruiser.
func set_takes_orders(companion: RaidSoldier, on: bool) -> void:
	_takes_orders.erase(companion)
	if on:
		_takes_orders.append(companion)

## Puts the player in body `index` (0 for their own). A companion who is down,
## or who is not playable, cannot be taken over.
func select(index: int) -> bool:
	if index < 0 or index > companions.size():
		return false
	if index == 0 and not player_playable:
		return false
	var companion := _companion(index)
	if index > 0 and companion != null and not playable(companion):
		return false
	if index > 0 and (companion == null or companion.down):
		if companion != null:
			GameState.notify("%s is down." % companion.soldier_name)
		return false
	if index == controlled:
		return true
	if controlled == 0:
		# Leaving their own body, the player leaves it following.
		player_order = "follow"
	var before := controlled_actor()
	if before is RaidSoldier:
		var left := before as RaidSoldier
		if leave_holding:
			left.hold_at(left.global_position, "hold")
		else:
			left.set_order("follow")
	controlled = index
	for i in companions.size():
		if is_instance_valid(companions[i]):
			companions[i].controlled = i + 1 == index
			companions[i].velocity = Vector2.ZERO
	world.player.velocity = Vector2.ZERO
	_path = PackedVector2Array()
	_repath = 0.0
	_focus_camera()
	world.player._update_nearest_interactable()
	GameState.notify("You are in %s." % controlled_name())
	return true

## Gives `order` ("follow", "hold" or "attack") to every body the player is not
## in. Companions who are not playable (set_playable) are elsewhere, keeping a
## place of their own, and keep their order.
func give_order(order: String) -> void:
	if not ORDERS.has(order):
		return
	for i in companions.size():
		if i + 1 != controlled and is_instance_valid(companions[i]) and (playable(companions[i]) or _takes_orders.has(companions[i])):
			companions[i].set_order(order)
	if controlled != 0:
		player_order = order
		player_hold = world.player.global_position
	_path = PackedVector2Array()
	GameState.notify("Party order: %s." % order.capitalize())

## The body key `event` presses: 0 for 1 (the player's own), 1 to 3 for 2 to
## 4, or -1 for none.
static func body_key(event: InputEvent) -> int:
	for index in SELECT_ACTIONS.size():
		if event.is_action_pressed(SELECT_ACTIONS[index]):
			return index
	return -1

## True when `event` presses one of the party keys: 1 to 4, Q, R or T.
static func party_key(event: InputEvent) -> bool:
	if body_key(event) >= 0:
		return true
	for order: String in ORDERS:
		if event.is_action_pressed("order_" + order):
			return true
	return false

## Handles 1, 2, 3, 4 and Q, R, T. Returns true when it used the event.
func handle_input(event: InputEvent) -> bool:
	for index in SELECT_ACTIONS.size():
		if event.is_action_pressed(SELECT_ACTIONS[index]):
			select(index)
			return true
	for order: String in ORDERS:
		if event.is_action_pressed("order_" + order):
			give_order(order)
			return true
	return false

## The attack key in a companion's body: everyone swings whether or not anyone
## is there, Donat with his slash, the others at the nearest enemy in reach or
## along the way they face.
func attack_as(actor: CharacterBody2D) -> bool:
	var companion := actor as RaidSoldier
	if companion == null or not companions.has(companion) or companion.down:
		return false
	if companion is DonatFighter:
		companion._strike(null)
		return true
	var target := world.nearest_foe(companion.global_position, companion._reach())
	if target != null:
		companion.facing = (target.global_position - companion.global_position).normalized()
	companion._strike(target)
	return true

## Moves the player's body while the player is in a companion's. Returns false
## when the player is in their own body.
func drive_player_body(body: Player, delta: float) -> bool:
	if controlled == 0:
		return false
	body.velocity = Vector2.ZERO
	if body.ui_is_open() or world.get_tree().paused:
		return true
	var leader := controlled_actor()
	var goal := body.global_position
	match player_order:
		"hold":
			goal = player_hold
		"attack":
			var target := world.nearest_foe(body.global_position, ATTACK_SIGHT) if player_playable else null
			if target == null:
				goal = leader.global_position + FOLLOW_OFFSET
			else:
				var offset := target.global_position - body.global_position
				var reach := float(GameState.weapon_definition().get("reach", 24.0))
				if offset.length() <= reach * 0.9:
					world.face_actor(body, offset)
					body._attack(target)
					return true
				goal = target.global_position
		_:
			goal = leader.global_position + FOLLOW_OFFSET
	if body.global_position.distance_to(goal) < (6.0 if player_order == "hold" else 14.0):
		return true
	_walk_body(body, goal, delta)
	return true

func _walk_body(body: Player, goal: Vector2, delta: float) -> void:
	_repath -= delta
	if _repath <= 0.0 or _path_index >= _path.size():
		_path = world.tiled_loader.get_walk_path(body.global_position, goal)
		_path_index = 1 if _path.size() > 1 else 0
		_repath = REPATH_SECONDS
	while _path_index < _path.size() and body.global_position.distance_to(_path[_path_index]) < 4.0:
		_path_index += 1
	var next := _path[_path_index] if _path_index < _path.size() else goal
	var direction := next - body.global_position
	if direction.length() < 1.0:
		return
	world.face_actor(body, direction)
	var far := body.global_position.distance_to(controlled_actor().global_position) > 70.0
	body.velocity = direction.normalized() * Player.SPEED * GameState.move_speed_scale() * (1.2 if far else 1.0) * world.movement_factor(body.global_position, body)
	body.move_and_slide()

## Moves the whole party to `to`, as through a door into a room that cannot be
## walked to: the body the player is in lands on `to`, the others next to it.
## Everyone keeps their order, and anyone holding now holds where they landed.
func move_all(to: Vector2) -> void:
	var bodies: Array[CharacterBody2D] = [world.player]
	for companion in companions:
		if is_instance_valid(companion):
			bodies.append(companion)
	var leader := controlled_actor()
	if leader is RaidSoldier:
		(leader as RaidSoldier).place(to)
	leader.global_position = to
	var others := bodies.filter(func(body: CharacterBody2D) -> bool: return body != leader)
	for i in others.size():
		var body: CharacterBody2D = others[i]
		var spot := to + Vector2(-16 + 32 * (i % 2), 14 + 10 * int(i / 2.0))
		var walkable := world.tiled_loader.nearest_walkable_position(spot)
		if body is RaidSoldier:
			(body as RaidSoldier).place(walkable if walkable.is_finite() else spot)
		else:
			body.global_position = walkable if walkable.is_finite() else spot
		body.velocity = Vector2.ZERO
		if body is RaidSoldier:
			var companion := body as RaidSoldier
			if companion.order == "hold":
				companion.hold_at(companion.global_position, "hold")
	player_hold = world.player.global_position
	_path = PackedVector2Array()

## A companion the player is in goes down: the player goes back to their own
## body (see keep_control_when_down).
func _on_downed(companion: RaidSoldier) -> void:
	if not player_playable:
		if _companion(controlled) == companion:
			for i in companions.size():
				if is_instance_valid(companions[i]) and not companions[i].down and playable(companions[i]) and select(i + 1):
					break
		# Companions who are not playable (Davor at the palace door on Ambar)
		# are elsewhere and do not count.
		if companions.all(func(c: Variant) -> bool: return not is_instance_valid(c) or c.down or not playable(c)):
			everyone_down.emit()
		return
	if _companion(controlled) == companion and not keep_control_when_down:
		select(0)

func _companion(index: int) -> RaidSoldier:
	if index < 1 or index > companions.size():
		return null
	var companion := companions[index - 1]
	return companion if is_instance_valid(companion) else null

func _focus_camera() -> void:
	if world.has_method("_camera_on"):
		world.call("_camera_on", controlled_actor())
