extends Node

## Raja's Touch mode (RajaTiger.touch): roar stun, circling to the back, tail sweep, fear of the
## duck pond, and no escape. Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var world: TouchWorld
var player: Player
var raja: RajaTiger
var failures := 0
var checks := 0

func _ready() -> void:
	get_tree().create_timer(110.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		_finish())
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	GameState.max_health = 5000
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + TouchWorld.JOURNEY_FLAG)
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(8)
	world = game.world as TouchWorld
	_check(world != null, "Touch is loaded")
	if world == null:
		_finish()
		return
	player = world.player
	# Only the MC and Raja fight: the party is taken out.
	for node in [world.party_donat, world.party_opto]:
		if node != null and is_instance_valid(node):
			for entry in world.teams.fighters.duplicate():
				if entry["node"] == node:
					world.teams.fighters.erase(entry)
			node.process_mode = Node.PROCESS_MODE_DISABLED
			node.global_position = Vector2(-5000, -5000)
	var pond := world.marker("touch_pond_at")
	raja = RajaTiger.new()
	raja.configure("touch_raja", "res://assets/art/bugbeard/raja_tiger.png", pond + Vector2(300, 0), "test_raja")
	raja.touch = true
	raja.water_area = Rect2(pond + Vector2(-110, 4), Vector2(220, 80))
	world.actors_root.add_child(raja)
	if world.teams.entry_of(player).is_empty():
		world.teams.register(player, 0, false, "MC", "mc")
	world.teams.register(raja, 1, true, "Raja", "touch_raja")
	await _frames(2)
	_check(raja.escape_share == 0.0, "no escape on Touch")
	var wet := _spot(pond, true)
	var dry := _spot(pond, false)
	_check(wet.is_finite(), "a walkable spot next to the pond")
	_check(dry.is_finite(), "a walkable spot away from the pond")
	if not wet.is_finite() or not dry.is_finite():
		_finish()
		return
	await _roar(dry)
	await _tail(dry)
	await _circling(dry)
	await _water(wet, dry)
	await _beaten(dry)
	_finish()

## A walkable spot round the pond that is near water (or far from it, beyond 60 px).
func _spot(pond: Vector2, near: bool) -> Vector2:
	for radius in range(8, 400, 4):
		for i in 24:
			var at := pond + Vector2.from_angle(TAU * i / 24.0) * radius
			if not world.tiled_loader.is_walkable_position(at):
				continue
			raja.global_position = at
			if near and raja._near_water():
				return at
			if not near and radius > 120 and raja._water_side() == Vector2.ZERO and _clear_round(at):
				return at
	return Vector2.INF

func _clear_round(at: Vector2) -> bool:
	for i in 8:
		if not world.tiled_loader.is_walkable_position(at + Vector2.from_angle(TAU * i / 8.0) * 60.0):
			return false
	return true

func _place(at: Vector2, player_at: Vector2) -> void:
	raja._cancel_attack()
	raja._panic_left = 0.0
	raja._calm_left = 0.0
	raja.global_position = at
	player.global_position = player_at
	player.set("_invulnerability", 0.0)
	GameState.restore_health()

func _roar(dry: Vector2) -> void:
	_place(dry, dry + Vector2(30, 0))
	raja._begin("roar", player)
	await _frames(2)
	_check(raja.seconds_until_hit(player) < INF, "roar: warned before it lands")
	_check(not raja._warn_nodes.is_empty(), "roar: red ring shown")
	_check(GameState.health == GameState.max_health, "roar: no damage during the warning")
	await _until(func() -> bool: return raja.attack == "", 2.0)
	_check(GameState.health < GameState.max_health, "roar: hits")
	_check(not player.is_physics_processing(), "roar: the MC is stunned")
	await _seconds(1.0)
	_check(player.is_physics_processing(), "roar: the stun wears off")

func _tail(dry: Vector2) -> void:
	_place(dry, dry + Vector2(-24, 0))
	raja.facing = Vector2.RIGHT
	raja._special_in = 0.0
	await _until(func() -> bool: return raja.attack != "", 1.0)
	_check(raja.attack == "tail", "tail: chosen when the MC is behind him (got '%s')" % raja.attack)
	_check(raja.seconds_until_hit(player) < INF and not raja._warn_nodes.is_empty(), "tail: warned in red first")
	_check(GameState.health == GameState.max_health, "tail: no damage during the warning")
	var before := player.global_position
	await _until(func() -> bool: return raja.attack == "", 1.5)
	_check(GameState.health < GameState.max_health, "tail: hits behind him")
	_check(player.global_position.distance_to(before) > 15.0, "tail: pushes the MC away (%.1f px)" % player.global_position.distance_to(before))
	# In front of him the tail misses.
	_place(dry, dry + Vector2(24, 0))
	raja.facing = Vector2.RIGHT
	raja.attack = "tail"
	raja._release()
	_check(GameState.health == GameState.max_health, "tail: misses in front of him")

func _circling(dry: Vector2) -> void:
	_place(dry + Vector2(50, 0), dry)
	player.facing = Vector2.RIGHT
	player.set_physics_process(false)
	raja._special_in = 99.0
	raja._rear_in = 0.0
	await _until(func() -> bool: return raja.attack == "rear", 6.0)
	_check(raja.attack == "rear", "circling: he comes in from behind")
	_check(raja.lunged_blocked or (raja.global_position - player.global_position).normalized().dot(player.facing) < -0.5, "circling: he is behind the MC, or lunges from where the bank stopped him")
	_check(raja.global_position.distance_to(player.global_position) < RajaTiger.CIRCLE_RADIUS + 16.0, "circling: about %d px out" % RajaTiger.CIRCLE_RADIUS)
	_check(raja.seconds_until_hit(player) < INF and not raja._warn_nodes.is_empty(), "circling: lunge warned in red")
	_check(GameState.health == GameState.max_health, "circling: no damage during the warning")
	await _until(func() -> bool: return raja.attack == "", 1.5)
	_check(GameState.health < GameState.max_health, "circling: the lunge claws the MC")
	player.set_physics_process(true)

func _water(wet: Vector2, dry: Vector2) -> void:
	_place(dry, dry + Vector2(30, 0))
	raja._special_in = 99.0
	await _seconds(0.5)
	_check(not raja.panicking(), "water: no panic away from the pond")
	_place(wet, dry)
	raja._special_in = 0.5
	await _frames(2)
	_check(raja.panicking(), "water: he panics next to the pond")
	_check(raja.attack == "", "water: no attacking while he panics")
	var health := raja.health
	raja.take_damage(100)
	var panicked_hit := health - raja.health
	await _seconds(1.0)
	_check(raja.attack == "", "water: still not attacking a second in")
	_check(not raja._near_water(), "water: he got away from the water")
	await _until(func() -> bool: return not raja.panicking(), 3.0)
	_check(not raja.panicking(), "water: the panic ends")
	health = raja.health
	raja.take_damage(100)
	var calm_hit := health - raja.health
	_check(panicked_hit > calm_hit, "water: he takes more damage while panicking (%d vs %d)" % [panicked_hit, calm_hit])

func _beaten(dry: Vector2) -> void:
	_place(dry, dry + Vector2(200, 0))
	for i in 60:
		if raja.health <= 0:
			break
		raja.take_damage(200)
	_check(raja.health <= 0, "beaten: his health reaches 0")
	_check(not raja.has_escaped, "beaten: he did not escape")

func _until(done: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not done.call():
		await get_tree().physics_frame
		left -= 1.0 / 60.0

func _seconds(seconds: float) -> void:
	await _frames(int(seconds * 60.0))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func _finish() -> void:
	print("raja_touch_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
