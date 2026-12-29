extends Node

## Žeravica (ZeravicaBoss) on Touch, against a practice target: every move warns before it
## hits, her Fires keep burning until Opto's Hammer puts them out, Fire Girl, Hot Air, flight,
## and her Fires going when she is beaten.
## Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var world: TouchWorld
var boss: ZeravicaBoss
var target: Target
var failures := 0
var checks := 0
var _girl_signal := false

## Stands still and counts the hits it takes.
class Target extends Node2D:
	var hits: Array[int] = []

	func take_damage(amount: int, _from: Vector2 = Vector2.ZERO) -> void:
		hits.append(amount)

	func total() -> int:
		var sum := 0
		for hit in hits:
			sum += hit
		return sum

func _ready() -> void:
	get_tree().create_timer(140.0).timeout.connect(func() -> void:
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
	for id in [TouchWorld.JOURNEY_FLAG, TouchWorld.LANDED_FLAG, CruiserEscape.HAMMER_FLAG]:
		_flag(id)
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(10)
	world = game.world as TouchWorld
	_check(world != null and world.party_opto != null, "Touch is up with Opto")
	if world == null or world.party_opto == null:
		_finish()
		return
	world.party_donat.set_physics_process(false)
	var at := world._walkable(world.player.global_position + Vector2(70, 0))
	boss = ZeravicaBoss.new()
	boss.configure("touch_zeravica", "res://assets/art/bugbeard/zeravica.png", at, "test_zer")
	world.teams.register(boss, 1, true, "Žeravica", "touch_zeravica")
	world.actors_root.add_child(boss)
	boss.fire_girl.connect(func() -> void: _girl_signal = true)
	target = Target.new()
	world.actors_root.add_child(target)
	world.teams.register(target, 0, false, "Target", "target")
	await _frames(2)
	_hold()
	await _fireball()
	await _hammer()
	await _spin()
	await _lash()
	await _scorch()
	await _fire_girl()
	await _hot_air()
	await _flight()
	await _death()
	_finish()

## Keeps her from starting moves of her own and puts the target `offset` away from her.
func _hold(offset: Vector2 = Vector2(60, 0)) -> void:
	boss._attack_in = 1e9
	target.global_position = boss.global_position + offset
	target.hits.clear()

func _fireball() -> void:
	_hold(Vector2(64, 0))
	var aim := target.global_position
	boss.begin_attack("fireball", target)
	await _frames(1)
	_check(_balls() == 1 and target.hits.is_empty(), "the fireball shows its landing ring before it hits")
	await _seconds(ZeravicaBoss.BALL_FLIGHT + 0.1)
	_check(target.hits.has(int(boss.definition["fireball_damage"])), "the fireball hits where its ring was")
	_check(_fire_near(aim, 12.0) != null, "the fireball leaves a Fire")
	var fire := _fire_near(aim, 12.0)
	target.hits.clear()
	await _seconds(10.0)
	_check(is_instance_valid(fire) and fire.burning(), "a Fire still burns after 10 s")
	_check(target.hits.count(int(boss.definition["fire_damage"])) >= 15, "the Fire hurts whoever stands in it every half second")

func _hammer() -> void:
	var fire := _fire_near(target.global_position, 12.0)
	target.global_position = boss.global_position + Vector2(0, 80)
	var opto := world.party_opto
	world.party.select(world.party.companions.find(opto) + 1)
	await _frames(4)
	opto.global_position = fire.global_position - Vector2(38, 0)
	opto.facing = Vector2.RIGHT
	await _frames(2)
	_check(opto.shapes != null and opto.shapes.cast("hammer", Vector2.RIGHT), "Opto casts the Hammer")
	await _seconds(0.6)
	_check(not is_instance_valid(fire), "the Hammer puts the Fire out")
	world.party.select(0)
	opto.global_position = boss.global_position + Vector2(-200, 60)
	opto.set_physics_process(false)

func _spin() -> void:
	_hold(Vector2(30, 0))
	boss.begin_attack("spin", target)
	await _frames(2)
	_check(not boss._warn_nodes.is_empty() and target.hits.is_empty(), "the Fire Whips show their ring first")
	await _seconds(ZeravicaBoss.SPIN_WARN + 0.1)
	_check(target.hits.count(int(boss.definition["spin_damage"])) == 1, "one spin hits once")

func _lash() -> void:
	_hold(Vector2(20, 0))
	boss.begin_attack("lash", target)
	await _frames(2)
	_check(boss._warn_nodes.size() == 1 and boss._warn_nodes[0] is Line2D and target.hits.is_empty(), "the lash shows a line first")
	await _seconds(ZeravicaBoss.LASH_WARN + 0.1)
	_check(target.hits.has(int(boss.definition["whip_damage"])), "the lash hits along its line")

func _scorch() -> void:
	_hold(Vector2(70, 0))
	var before := boss.fires().size()
	boss.begin_attack("scorch", target)
	await _seconds(ZeravicaBoss.SCORCH_WARN + 0.2)
	_check(_scorches() == 1 and target.hits.is_empty(), "the scorch outline spreads before it burns")
	await _seconds(ZeravicaBoss.SCORCH_LEAD + ZeravicaBoss.SCORCH_REACH / ZeravicaBoss.SCORCH_SPEED.x + 0.3)
	_check(target.hits.count(int(boss.definition["scorch_damage"])) == 1, "the scorch hits once")
	_check(boss.fires().size() > before and boss.fires().size() <= ZeravicaBoss.MAX_FIRES, "the scorch leaves Fires, no more than the cap")

func _fire_girl() -> void:
	_hold(Vector2(0, 90))
	boss.clear_fires()
	boss.health = int(boss.max_health * 0.27)
	boss.take_damage(40, boss.global_position)
	_check(_girl_signal and boss.is_fire_girl, "at a quarter of her health she becomes Fire Girl")
	_check(boss._sprite.texture.resource_path == ZeravicaBoss.GIRL_ART, "Fire Girl has her own art")
	await _seconds(ZeravicaBoss.CHANGE_SECONDS + 0.1)

func _hot_air() -> void:
	_hold(Vector2(16, 0))
	await _seconds(0.55)
	var early := boss.hot_air_seconds(target)
	await _seconds(1.5)
	var later := boss.hot_air_seconds(target)
	_check(early > 0.0 and later > early, "the time in the Hot Air adds up")
	_check(boss.hot_air_amount(later) > boss.hot_air_amount(early), "the Hot Air hurts more the longer one stays")
	_check(target.hits.has(boss.hot_air_amount(later)), "the Hot Air hits with the grown amount")
	target.global_position = boss.global_position + Vector2(0, 100)
	await _seconds(0.6)
	_check(boss.hot_air_seconds(target) == 0.0, "leaving the Hot Air resets it")

func _flight() -> void:
	_hold(Vector2(40, 30))
	var start := boss.global_position
	var health := boss.health
	boss.begin_attack("fly", target)
	await _frames(2)
	_check(boss.flying and boss._warn_nodes.size() == 1, "her flight shows a shadow where she lands")
	boss.take_damage(200, boss.global_position)
	_check(boss.health == health, "nothing touches her in the air")
	await _seconds(ZeravicaBoss.FLY_SECONDS + 0.1)
	_check(not boss.flying and boss.global_position.distance_to(start) > 60.0, "she lands somewhere else")
	_check(boss.fires().size() >= 3, "she lands in a ring of fire")
	boss.clear_fires()
	await _frames(1)
	_hold(Vector2(70, 0))
	var aim := target.global_position
	boss.begin_attack("fireball", target)
	await _seconds(ZeravicaBoss.BALL_FLIGHT + ZeravicaBoss.SPLIT_FLIGHT + 0.2)
	var near := 0
	for fire in boss.fires():
		if fire.global_position.distance_to(aim) <= ZeravicaBoss.SPLIT_STEP + 6.0:
			near += 1
	_check(near >= 3, "Fire Girl's fireball splits in three (%d fires round it)" % near)

func _death() -> void:
	_hold()
	_check(not boss.fires().is_empty(), "she has Fires out before she falls")
	boss.take_damage(99999, boss.global_position)
	await _frames(2)
	_check(boss.health == 0, "she can be beaten")
	var left := 0
	for node in get_tree().get_nodes_in_group(ZeravicaBoss.FIRES_OF):
		if not node.is_queued_for_deletion():
			left += 1
	_check(left == 0 and get_tree().get_nodes_in_group("hammer_puts_out").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "her Fires go when she is beaten")

func _balls() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if node is ZeravicaBoss.Ball and not node.is_queued_for_deletion():
			count += 1
	return count

func _scorches() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if node is ZeravicaBoss.Scorch and not node.is_queued_for_deletion():
			count += 1
	return count

func _fire_near(at: Vector2, radius: float) -> ZeravicaBoss.Fire:
	for fire in boss.fires():
		if fire.global_position.distance_to(at) <= radius:
			return fire
	return null

func _flag(id: String) -> void:
	if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func _seconds(seconds: float) -> void:
	await _frames(ceili(seconds * 60.0))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("zeravica_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
