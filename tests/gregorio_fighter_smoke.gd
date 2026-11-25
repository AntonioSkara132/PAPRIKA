extends Node

## Gregorio as a fighter the computer controls (GregorioFighter): the pocket
## draw before his first fight, the halberd sweep, the extending thrust, the
## Golden Boots flight, and three real fights against the three Sokoli on the
## palace square in Phoenix, where he must win each time: every Sokol runs
## off at a third of his health while Gregorio stays standing.
## Run in a window with GREGORIO_SCREENSHOT_DIR set to save pictures.

var game: Node
var ui: GameUI
var world: PhoenixWorld
var checks := 0
var failures := 0
var shots_dir := ""

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "this test requires an isolated save directory")
		_finish()
		return
	shots_dir = OS.get_environment("GREGORIO_SCREENSHOT_DIR")
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	for flag: String in [GameState.PASSAGE_FLAG, GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			GameState.BAVARIN_UNLOCK_FLAG, GameState.SKAMP_UNLOCK_FLAG, GameState.AMBAR_UNLOCK_FLAG, "smokva_donat_joined", "skamp_opto_joined"]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["julius_erased", "dream_done"]:
		GameState.defeated_persistent_enemies.append("ambar_" + flag)
	for flag: String in ["greeted", "arrived", "parade_done", "gregorio_met"]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	game._on_story_travel_requested("phoenix")
	await _frames(3)
	ui.cancel_scene()
	world = game.world as PhoenixWorld
	_check(world != null, "in Phoenix")
	if world == null:
		_finish()
		return
	# The party and the player keep out of it.
	for companion in [world.party_donat, world.party_opto]:
		if is_instance_valid(companion):
			companion.process_mode = Node.PROCESS_MODE_DISABLED
			companion.visible = false
			companion.remove_from_group("party_target")
	world.player.remove_from_group("party_target")
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	await _check_moves()
	var results: Array[String] = []
	for run in 3:
		results.append(await _fight(run))
	print("Gregorio vs the Sokoli: " + "; ".join(results))
	_finish()

func _spot() -> Vector2:
	return world.tiled_loader.nearest_walkable_position(world.marker("square_party") + Vector2(0, -60))

func _gregorio(at: Vector2) -> GregorioFighter:
	var gregorio := GregorioFighter.new()
	world.actors_root.add_child(gregorio)
	gregorio.setup(at, world)
	gregorio.hunt(Vector2.INF, at, "fight")
	return gregorio

## A Sokol from Ambar with his own fighter, running off at a third of his health.
func _sokol(key: String, at: Vector2, n: int) -> SokolEnemy:
	var sokol: SokolEnemy
	match key:
		"flasta":
			sokol = FlastaBoss.new()
			sokol.configure(key, FlastaBoss.ART, at, "test_flasta_%d" % n)
		"cena":
			sokol = CenaBoss.new()
			sokol.configure(key, CenaBoss.ART, at, "test_cena_%d" % n)
		_:
			var pjeskers := PjeskersBoss.new()
			pjeskers.configure(key, PjeskersBoss.ART, at, "test_pjeskers_%d" % n)
			pjeskers.stove = at
			sokol = pjeskers
	sokol.escape_share = SokolEnemy.ESCAPE_SHARE
	world.actors_root.add_child(sokol)
	return sokol

## A wolf that stands still with a lot of health.
func _dummy(at: Vector2) -> Enemy:
	var enemy := Enemy.new()
	enemy.configure("wolf", "res://art/concepts/source/wolf.png", at, "gregorio_dummy_%d" % randi())
	enemy.max_health = 5000
	enemy.health = 5000
	enemy.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(enemy)
	return enemy

func _check_moves() -> void:
	var at := _spot()
	var gregorio := _gregorio(at)
	await _frames(2)
	_check(gregorio.max_health == GregorioFighter.FULL_HEALTH and gregorio.armor == GregorioFighter.ARMOR, "Gregorio has %d health and armour %d" % [GregorioFighter.FULL_HEALTH, GregorioFighter.ARMOR])
	_check(not gregorio.halberd_out and not gregorio._gear.visible, "his halberd is in the pocket before the fight")
	# The pocket: the sausage first, then the halberd.
	var near := _dummy(at + Vector2(36, 0))
	await _frames(2)
	_check(gregorio.drawing() and gregorio.pocket_item() == "sausage", "the first enemy he sees makes him reach into the pocket, and out comes a sausage")
	_check(is_instance_valid(gregorio._shout) and gregorio._shout.text.contains("sausage"), "he remarks on it (%s)" % (gregorio._shout.text if is_instance_valid(gregorio._shout) else ""))
	var hp := near.health
	await _frames(roundi(GregorioFighter.POCKET_ITEM_SECONDS * 60.0) + 2)
	_check(gregorio.pocket_item() == "halberd" and near.health == hp, "then the halberd, and no blow while he draws")
	await _frames(roundi(GregorioFighter.POCKET_HALBERD_SECONDS * 60.0) + 2)
	_check(gregorio.halberd_out and gregorio._gear.visible and not gregorio.drawing(), "the halberd is out")
	await _shot("pocket")
	await _frames(10)
	_check(near.health < hp, "his sweep hits the enemy in front of him (%d of %d)" % [near.health, near.max_health])
	# A sweep hits two enemies side by side.
	var second := _dummy(at + Vector2(30, 18))
	var first_hp := near.health
	gregorio._cooldown = 0.0
	await _frames(int(GregorioFighter.SWEEP_COOLDOWN * 60.0) + 4)
	_check(near.health < first_hp and second.health < second.max_health, "one sweep hits both enemies in front of him")
	near.queue_free()
	second.queue_free()
	await _frames(2)
	# The thrust: an enemy too far for the sweep, too close to fly to.
	gregorio.global_position = at
	gregorio._flight_cooldown = 99.0
	gregorio._thrust_cooldown = 0.0
	var far := _dummy(at + Vector2(-80, 0))
	var behind := _dummy(at + Vector2(-120, 0))
	await _frames(3)
	_check(gregorio.thrusting() and gregorio._thrust_windup > 0.0, "an enemy %d px away gets the extending thrust" % 80)
	_check(gregorio.seconds_until_hit(far) <= GregorioFighter.THRUST_WINDUP, "the wind-up can be read by those on its line")
	await _frames(roundi(GregorioFighter.THRUST_WINDUP * 60.0) + 2)
	await _shot("thrust")
	_check(far.health < far.max_health and behind.health < behind.max_health, "the thrust hits both enemies on its line, at 80 and 120 px")
	await _frames(30)
	_check(not gregorio.thrusting() and gregorio._thrust_cooldown > 0.0, "then it cools down")
	far.queue_free()
	behind.queue_free()
	await _frames(2)
	# The Golden Boots.
	gregorio.global_position = at
	gregorio._flight_cooldown = 0.0
	var distant := _dummy(world.tiled_loader.nearest_walkable_position(at + Vector2(170, 0)))
	var beside := _dummy(world.tiled_loader.nearest_walkable_position(at + Vector2(170, 20)))
	await _frames(3)
	_check(gregorio.flying(), "an enemy far away gets the Golden Boots")
	var before := gregorio.health
	gregorio.take_damage(500, at)
	_check(gregorio.health == before, "no hit lands on him in the air")
	await _frames(roundi(GregorioFighter.FLIGHT_SECONDS * 30.0))
	await _shot("flight")
	await _frames(roundi(GregorioFighter.FLIGHT_SECONDS * 30.0) + 3)
	_check(not gregorio.flying() and gregorio.global_position.distance_to(distant.global_position) < 40.0, "he lands beside the enemy (%.0f px)" % gregorio.global_position.distance_to(distant.global_position))
	_check(distant.health < distant.max_health and beside.health < beside.max_health, "the landing hits both enemies around him")
	distant.queue_free()
	beside.queue_free()
	gregorio.queue_free()
	await _frames(2)

## One fight against Flasta, Pjeskers and Cena; returns a line about it.
func _fight(run: int) -> String:
	var at := _spot()
	var gregorio := _gregorio(at)
	var sokoli: Array[SokolEnemy] = []
	var offsets := [Vector2(90, -20), Vector2(110, 30), Vector2(-100, 10)]
	var keys := ["flasta", "pjeskers", "cena"]
	for k in 3:
		var sokol := _sokol(keys[k], world.tiled_loader.nearest_walkable_position(at + offsets[k]), run)
		sokol.focus_target = gregorio
		sokoli.append(sokol)
	var frames := 0
	var limit := 60 * 90
	var shot_taken := false
	while frames < limit:
		await _frames(1)
		frames += 1
		if not shot_taken and frames == 60 * 6:
			shot_taken = true
			await _shot("fight_%d" % run)
		if gregorio.down:
			break
		var standing := sokoli.filter(func(s: SokolEnemy) -> bool: return is_instance_valid(s) and not s.has_escaped and s.health > 0)
		if standing.is_empty():
			break
	var escaped := sokoli.filter(func(s: SokolEnemy) -> bool: return is_instance_valid(s) and s.has_escaped).size()
	var seconds := frames / 60.0
	_check(not gregorio.down and escaped == 3, "run %d: Gregorio beats all three Sokoli (%d ran off, %.1f s, %d/%d health)" % [run + 1, escaped, seconds, gregorio.health, gregorio.max_health])
	_check(seconds < 60.0, "run %d: within a minute (%.1f s)" % [run + 1, seconds])
	_check(gregorio.stuck_seconds < 2.0, "run %d: he does not get stuck walking (%.1f s)" % [run + 1, gregorio.stuck_seconds])
	_check(gregorio.evades > 0, "run %d: he evades with his Glitching (%d evades)" % [run + 1, gregorio.evades])
	var line := "run %d: %.1f s, %d/%d health, %d ran off, %d evades, %.1f s stuck" % [run + 1, seconds, gregorio.health, gregorio.max_health, escaped, gregorio.evades, gregorio.stuck_seconds]
	for s in sokoli:
		if is_instance_valid(s):
			s.queue_free()
	gregorio.queue_free()
	await _frames(3)
	return line

func _shot(label: String) -> void:
	if shots_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(label + ".png"))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Gregorio fighter smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
