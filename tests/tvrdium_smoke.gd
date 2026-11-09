extends Node

## Tvrdium armor sends a quarter of every melee hit (before armor, at least 1)
## back to the attacker: for enemies whose definition has "tvrdium" and for the
## MC in tvrdium_armor. Arrows are not sent back, hits that go around armor are
## not sent back, and a returned hit is never returned again, so two wearers do
## not trade hits back and forth.

var game: Node
var world: GameWorld
var player: Player
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Tvrdium tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	world = game.world as GameWorld
	player = world.player
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy:
			(node as Node).process_mode = Node.PROCESS_MODE_DISABLED
			(node as Node2D).global_position += Vector2(4000, 4000)
	GameState.max_health = 200
	GameState.restore_health()
	GameState.inventory["tvrdium_sword"] = 1
	GameState.inventory["wood_bow"] = 1
	GameState.inventory["tvrdium_armor"] = 1
	GameState.equipment["armor"] = ""

	_check_data()
	_check_helpers()
	await _check_enemy_wearer()
	await _check_player_wearer()
	await _check_no_ping_pong()
	_finish()

func _check_data() -> void:
	_check(bool(GameData.enemy("republic_tvrdium_guard").get("tvrdium", false)), "Martin's Tvrdium guards wear Tvrdium armor")
	_check(not bool(GameData.enemy("wolf").get("tvrdium", false)), "a wolf does not")
	var owner_script := GDScript.new()
	owner_script.source_code = "extends RefCounted\nvar world = null\n"
	owner_script.reload()
	var encounters = load("res://scripts/world/iskra_investigation_encounters.gd").new(owner_script.new())
	var wearers: Array[bool] = []
	for i in 6:
		wearers.append(bool(encounters._profile("squirrel_guard_%d" % i).get("tvrdium", false)))
	_check(wearers == [true, true, false, false, false, false], "on Iskra the two Squirrel guards with armor 5 wear Tvrdium (%s)" % [wearers])
	_check(not bool(encounters._profile("pelican_guard_0").get("tvrdium", false)), "Pelican guards do not")

func _check_helpers() -> void:
	_check(GameState.tvrdium_return(20) == 5 and GameState.tvrdium_return(14) == 4 and GameState.tvrdium_return(1) == 1 and GameState.tvrdium_return(2) == 1, "a quarter of the hit, at least 1")

func _check_enemy_wearer() -> void:
	GameState.equipment["weapon"] = "tvrdium_sword"
	var guard := _enemy("republic_tvrdium_guard", player.global_position + Vector2(0, 14), "tvrdium_test_guard")
	player.facing = Vector2.DOWN
	player._attack_cooldown = 0.0
	player._invulnerability = 0.0
	var raw := GameState.brine_damage(GameData.weapon_damage(GameState.weapon_definition()))
	var health := GameState.health
	var guard_health := guard.health
	player._attack()
	_check(guard.health == guard_health - GameData.armored_damage(raw, 5), "the sword hits the guard through his armor")
	_check(health - GameState.health == GameState.tvrdium_return(raw), "the guard's armor sends a quarter of the raw hit back to the MC (%d, expected %d)" % [health - GameState.health, GameState.tvrdium_return(raw)])
	GameState.restore_health()
	player._invulnerability = 0.0

	# An arrow strikes from where it flies, not from where the MC stands.
	GameState.equipment["weapon"] = "wood_bow"
	player._attack_cooldown = 0.0
	guard.global_position = player.global_position + Vector2(0, 40)
	guard_health = guard.health
	player._attack()
	for frame in 30:
		await get_tree().physics_frame
	_check(guard.health < guard_health, "the arrow hits the guard")
	_check(GameState.health == GameState.max_health, "an arrow is not sent back")
	guard_health = guard.health
	guard.take_damage(10, Vector2.ZERO)
	_check(guard.health < guard_health and GameState.health == GameState.max_health, "a hit with no source is not sent back")

	# A wolf (no Tvrdium) sends nothing back.
	GameState.equipment["weapon"] = "tvrdium_sword"
	guard.queue_free()
	var wolf := _enemy("wolf", player.global_position + Vector2(0, 14), "tvrdium_test_wolf")
	player._attack_cooldown = 0.0
	player._attack()
	_check(GameState.health == GameState.max_health, "a wolf sends nothing back")
	wolf.queue_free()
	await get_tree().physics_frame

func _check_player_wearer() -> void:
	GameState.equipment["armor"] = "tvrdium_armor"
	var wolf := _enemy("wolf", player.global_position + Vector2(20, 0), "tvrdium_test_wolf_2")
	wolf.definition["armor"] = 0
	player._invulnerability = 0.0
	var wolf_health := wolf.health
	player.take_damage(12, wolf.global_position)
	_check(wolf_health - wolf.health == GameState.tvrdium_return(12), "the MC's Tvrdium armor sends a quarter of a melee hit back (%d)" % (wolf_health - wolf.health))
	player._invulnerability = 0.0
	wolf_health = wolf.health
	player.take_damage(1, wolf.global_position)
	_check(wolf_health - wolf.health == 1, "a weak hit is still sent back, at least 1")
	player._invulnerability = 0.0
	wolf_health = wolf.health
	player.take_damage(12, wolf.global_position + Vector2(-8, 0))
	_check(wolf.health == wolf_health, "a hit from a projectile's position is not sent back")
	player._invulnerability = 0.0
	player.take_damage(12, wolf.global_position, true)
	_check(wolf.health == wolf_health, "a hit that goes around armor is not sent back")
	player._invulnerability = 0.0
	player.take_damage(12, Vector2.ZERO)
	_check(wolf.health == wolf_health, "a hit with no source is not sent back")
	# During Evade no hit lands, so nothing is sent back either.
	GameState.learn_glitch(1)
	player.glitch_meter = player.glitch_meter_max()
	player._invulnerability = 0.0
	player.glitch_evade()
	player.take_damage(12, wolf.global_position)
	_check(wolf.health == wolf_health, "a hit dodged with Evade is not sent back")
	player._end_evade()
	wolf.queue_free()
	GameState.restore_health()
	await get_tree().physics_frame

## The MC in Tvrdium against a Tvrdium guard: each hit is sent back once, and
## the returned hit is not sent back again.
func _check_no_ping_pong() -> void:
	GameState.equipment["armor"] = "tvrdium_armor"
	GameState.equipment["weapon"] = "tvrdium_sword"
	var guard := _enemy("republic_tvrdium_guard", player.global_position + Vector2(0, 14), "tvrdium_test_guard_2")
	player.facing = Vector2.DOWN
	player._attack_cooldown = 0.0
	player._invulnerability = 0.0
	var raw := GameState.brine_damage(GameData.weapon_damage(GameState.weapon_definition()))
	var health := GameState.health
	var guard_health := guard.health
	player._attack()
	_check(guard_health - guard.health == GameData.armored_damage(raw, 5), "the guard takes only the MC's hit, nothing comes back to him")
	_check(health - GameState.health == GameData.armored_damage(GameState.tvrdium_return(raw), 5), "the MC takes only the returned hit, through his own armor")
	player._invulnerability = 0.0
	health = GameState.health
	guard_health = guard.health
	var hit := int(guard.definition.get("damage", 14))
	player.take_damage(hit, guard.global_position)
	_check(guard_health - guard.health == GameData.armored_damage(GameState.tvrdium_return(hit), 5), "the guard's hit on the MC comes back to the guard once")
	_check(health - GameState.health == GameData.armored_damage(hit, 5), "the MC takes only the guard's hit")
	guard.queue_free()
	GameState.equipment["armor"] = ""
	await get_tree().physics_frame

func _enemy(kind: String, at: Vector2, id: String) -> Enemy:
	var enemy := Enemy.new()
	enemy.configure(kind, "res://art/concepts/source/wolf.png", at, id)
	enemy.max_health = 1000
	enemy.health = 1000
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	# Still and harmless, but still there for arrows to hit.
	enemy.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	world.actors_root.add_child(enemy)
	return enemy

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Tvrdium smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
