class_name PartyFight
extends Node

## A fight of the travelling party against enemies in a story world, on AmbarTeams' two teams.
## The world gives `teams`, `party`, `player`, `actors_root`, `party_donat` and `party_opto` (null
## when he is away). begin() brings the companions up to full health (the player keeps theirs), add_foe() and add_locusts() put the
## enemies in, hold() stops everyone while a scene plays. `won` comes when nobody of theirs is left,
## `lost` when the player's own health is gone: it never reloads the game (the world's
## fight_blocks_reload() asks running()). end() takes the enemies away and must follow both.
## A duel (begin with `solo`): only that one fights, and is lost when they are down; the world
## keeps the others away (TouchWorld.set_away).

signal won(id: String)
signal lost(id: String)

const LOCUST := "res://assets/art/dijkhaven/jobs/locust.png"

var world: Node
var fight := ""
var foes: Array[Enemy] = []
var _held := false
var _ending := false
var _saved_bodies: Dictionary = {}
var _spawned := 0
var solo: Node2D
## On: the fight goes on with nobody of theirs left, until the world calls end() (ShipQuay: the
## ship itself is not an Enemy).
var open := false

func setup(owner_world: Node) -> void:
	world = owner_world
	name = "Fight"
	process_physics_priority = ArenaTeams.SLOT_START - 50
	GameState.health_changed.connect(_on_health_changed)

func running() -> bool:
	return fight != ""

func companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [world.party_donat, world.party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

func begin(id: String, party_at: Vector2, alone: Node2D = null) -> void:
	end()
	fight = id
	solo = alone
	world.teams.mc = world.player
	world.teams.mc_beaten = false
	if solo != null:
		if solo is RaidSoldier:
			(solo as RaidSoldier).revive((solo as RaidSoldier).max_health)
		solo.global_position = world._walkable(party_at)
		_join(solo)
		world.refresh_camera()
		return
	world.party.select(0)
	world.move_player(party_at)
	_join(world.player)
	for companion in companions():
		if companion.has_meta("away_layer"):
			continue
		companion.revive(companion.max_health)
		_join(companion)
		companion.set_order("attack")

func add_foe(id: String, art: String, at: Vector2) -> Enemy:
	_spawned += 1
	var foe := Enemy.new()
	foe.configure(id, art, world._walkable(at), "story_%s_%d" % [id, _spawned])
	foe.relentless = true
	world.teams.register(foe, 1, true, String(foe.definition.get("name", id)), id)
	world.actors_root.add_child(foe)
	foes.append(foe)
	return foe

func add_locusts(count: int, around: Vector2, spread: float) -> void:
	for i in count:
		add_foe("dijk_locust", LOCUST, around + Vector2.from_angle(TAU * i / count) * Vector2(spread, spread * 0.6))

func _join(body: Node2D) -> void:
	var collider := body as CollisionObject2D
	_saved_bodies[body.get_instance_id()] = {"node": body, "layer": collider.collision_layer, "mask": collider.collision_mask, "priority": body.process_physics_priority}
	world.teams.register(body, 0, false, String(body.name), String(body.name))

## Stops or starts everyone in the fight while a scene plays.
func hold(on: bool) -> void:
	_held = on
	for node: Node in world.actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is RaidSoldier:
			# Someone the world has sent away (TouchWorld.set_away) stays still after the scene too.
			if node.has_meta("away_layer"):
				continue
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

func end() -> void:
	for node: Node in world.actors_root.get_children():
		if node is Enemy or node is Projectile or node is OptoFighter.OptoShield or node is SlashArc:
			node.queue_free()
	foes.clear()
	if is_instance_valid(world.party_opto):
		world.party_opto.cancel_cast()
	world.teams.clear()
	world.teams.mc = world.player
	for id: int in _saved_bodies:
		var saved: Dictionary = _saved_bodies[id]
		var body: Node2D = saved["node"]
		if not is_instance_valid(body):
			continue
		var collider := body as CollisionObject2D
		if not (body is RaidSoldier and (body as RaidSoldier).down):
			collider.collision_layer = int(saved["layer"])
		collider.collision_mask = int(saved["mask"])
		body.process_physics_priority = int(saved["priority"])
	_saved_bodies.clear()
	var everybody: Array[Node2D] = [world.player]
	for companion in companions():
		everybody.append(companion)
		if companion.down and companion != solo:
			companion.revive(companion.max_health)
		if not companion.has_meta("away_layer"):
			companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")
	for node in everybody:
		node.remove_from_group("damageable")
		node.add_to_group("party_target")
	_held = false
	_ending = false
	fight = ""
	solo = null
	open = false

func standing() -> int:
	var count := 0
	for foe in foes:
		if is_instance_valid(foe) and not foe.is_queued_for_deletion() and foe.health > 0:
			count += 1
	return count

func _physics_process(delta: float) -> void:
	if fight == "" or get_tree().paused:
		return
	world.teams.step_shields(delta)
	if _held or _ending:
		return
	world.teams._drop_freed()
	if standing() == 0 and not open:
		_finish.call_deferred(won)
		_ending = true
	elif solo is RaidSoldier and (solo as RaidSoldier).down:
		_finish.call_deferred(lost)
		_ending = true

func _on_health_changed(health: int, max_health: int) -> void:
	if health > 0 or fight == "" or _ending or (solo != null and solo != world.player):
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_ending = true
	_finish.call_deferred(lost)

func _finish(result: Signal) -> void:
	if fight == "":
		return
	hold(true)
	result.emit(fight)

## During a fight nobody picks someone of their own team; outside one, nobody at all.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	if fight == "":
		return null
	for foe in foes:
		if not is_instance_valid(foe) or foe.is_queued_for_deletion() or foe.health <= 0 or not foe.visible:
			continue
		var distance := origin.distance_to(foe.global_position)
		if distance < best:
			nearest = foe
			best = distance
	return nearest
