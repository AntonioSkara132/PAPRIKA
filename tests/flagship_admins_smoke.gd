extends Node

## The flagship's Admins (FlagshipAdmin), in the hangar after it is won, with the
## teams set up by hand (the gun deck room is not built yet):
##  - the Gunner lobs a cannonball: a red ring first, then it lands on the MC
##    for its damage and bounces once further on;
##  - stepping out of the ring while it shows dodges the ball;
##  - the Samurai's fan of stars hits the MC;
##  - a held fight (the world stops the Admin) stops his ball in the air;
##  - the Bosun's Banishing knife takes a hacker companion out of the fight,
##    but not the MC, the Istrator armor, a glitch or Opto's shield;
##  - at a third of his health an Admin shouts, runs for his exit and is gone
##    (`left`), and nothing more he throws is left behind.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var world: FlagshipWorld
var failures := 0
var checks := 0

func _ready() -> void:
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
	ui = game.game_ui
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	for flag: String in ["phoenix_fleet_home", "phoenix_fleet_battle_won", "phoenix_flagship_hooked", "phoenix_flagship_hangar_won", "phoenix_flagship_gun_deck_won", "phoenix_flagship_armoury_won"]:
		GameState.defeated_persistent_enemies.append(flag)
	game._switch_world("phoenix", false, Vector2.ZERO, "flagship")
	await _frames(10)
	await _end_scenes()
	world = game.world as FlagshipWorld
	if world == null:
		_check(false, "the flagship opens")
		_finish()
		return
	_check(world.fight == "", "the hangar and the gun deck are already won: no fight")
	# The party on team 0, by hand; Donat and Opto stay out of it.
	for companion in [world.party_donat, world.party_opto]:
		companion.visible = false
		companion.set_physics_process(false)
		companion.global_position = world.marker("hangar_w2_at") + Vector2(-80, 60)
		companion.remove_from_group("party_target")
	world._join_team(world.player)
	await _gunner()
	await _samurai()
	await _bosun()
	await _armoury_admins()
	_finish()

func _admin(kind: String, art: String, at: Vector2) -> FlagshipAdmin:
	var admin := FlagshipAdmin.new()
	admin.configure(kind, "res://assets/art/flagship/admins/%s.png" % art, at, "test_%s" % kind)
	world.teams.register(admin, 1, true, admin.definition["name"], kind)
	world.actors_root.add_child(admin)
	return admin

func _gunner() -> void:
	var spot := world._walkable(world.marker("hangar_w1b_at"))
	world.move_player(spot)
	var gunner := _admin("admin_gunner", "gunner", world._walkable(spot + Vector2(0, -100)))
	_check(gunner.power == "ball" and gunner.escape_share > 0.3 and gunner.escape_share < 0.34, "the Gunner has the ball power and leaves at a third of his health")
	# A ball at the MC standing still.
	GameState.health = GameState.max_health
	var ring := await _until_ring(gunner)
	_check(ring != null and ring.position.distance_to(world.player.global_position) < 4.0, "a red ring shows where the ball will land, under the MC")
	var before := GameState.health
	await _seconds(FlagshipAdmin.BALL_WARN + FlagshipAdmin.BALL_FLIGHT + 0.2)
	_check(GameState.health < before, "the ball lands on the MC (%d -> %d)" % [before, GameState.health])
	# A ball dodged: step out of the ring while it shows.
	await _seconds(1.0)
	GameState.health = GameState.max_health
	gunner._power_cooldown = 0.0
	ring = await _until_ring(gunner)
	var had_ring := ring != null
	world.player.global_position = world._walkable(world.player.global_position + Vector2(56, 0))
	before = GameState.health
	await _seconds(FlagshipAdmin.BALL_WARN + FlagshipAdmin.BALL_FLIGHT + 0.1)
	_check(had_ring and GameState.health == before, "stepping out of the ring dodges the ball")
	# A held fight stops the ball in the air.
	world.player.global_position = spot
	gunner._power_cooldown = 0.0
	await _until_ring(gunner)
	await _seconds(FlagshipAdmin.BALL_WARN + 0.15)
	var balls := get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP).filter(func(n: Node) -> bool: return n is FlagshipAdmin.CannonBall)
	gunner.set_physics_process(false)
	var at: Vector2 = balls[0].position if not balls.is_empty() else Vector2.ZERO
	await _seconds(0.5)
	_check(not balls.is_empty() and is_instance_valid(balls[0]) and balls[0].position == at, "a held fight stops the ball in the air")
	gunner.set_physics_process(true)
	await _seconds(1.5)
	# At a third of his health he runs off and is gone.
	var gone := [false]
	gunner.left.connect(func() -> void: gone[0] = true)
	gunner.exit_point = world._walkable(world.marker("hangar_w2b_at"))
	gunner.take_damage(gunner.max_health)
	_check(gunner.has_escaped and gunner.health == gunner.escape_health(), "a heavy blow leaves the Gunner at a third of his health, escaping")
	await _seconds(FlagshipAdmin.RUN_OFF_SECONDS + 1.0)
	_check(gone[0] and not is_instance_valid(gunner), "he runs for the exit and is gone")
	await _frames(4)
	world.teams._drop_freed()
	_check(world.teams.standing_count(1) == 0, "once he is gone nobody of team 1 is standing")

func _samurai() -> void:
	var spot := world._walkable(world.marker("hangar_w1b_at"))
	world.move_player(spot)
	GameState.health = GameState.max_health
	var samurai := _admin("admin_samurai", "samurai", world._walkable(spot + Vector2(0, -110)))
	samurai._power_cooldown = 0.0
	var before := GameState.health
	var saw_fan := false
	var saw_star := false
	for i in 60 * 2:
		await get_tree().physics_frame
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			saw_fan = saw_fan or node is FlagshipAdmin.Fan
			saw_star = saw_star or node is FlagshipAdmin.Shuriken
		if GameState.health < before:
			break
	_check(saw_fan and saw_star, "the Samurai shows the fan, then throws stars")
	_check(GameState.health < before, "a star hits the MC (%d -> %d)" % [before, GameState.health])
	samurai.take_damage(samurai.max_health)
	await _seconds(FlagshipAdmin.RUN_OFF_SECONDS + 1.0)
	_check(not is_instance_valid(samurai), "the Samurai runs off too")

func _bosun() -> void:
	var spot := world._walkable(world.marker("hangar_w1b_at"))
	world.move_player(spot + Vector2(-60, 0))
	GameState.health = GameState.max_health
	var donat := world.party_donat
	donat.visible = true
	donat.set_physics_process(false)
	donat.global_position = world._walkable(spot + Vector2(40, 0))
	donat.add_to_group("party_target")
	world._join_team(donat)
	var bosun := _admin("admin_bosun", "bosun", world._walkable(spot + Vector2(40, -110)))
	_check(bosun.power == "knives" and bool(bosun.definition.get("banishing", false)), "the Bosun throws knives and carries Banishing")
	# The next throw is the Banishing knife: it goes for Donat, a hacker.
	bosun._throws = FlagshipAdmin.BANISH_EVERY - 1
	bosun._power_cooldown = 0.0
	var saw_line := false
	for i in 60 * 3:
		await get_tree().physics_frame
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			saw_line = saw_line or node is Line2D
		if world.banished.has(donat):
			break
	_check(saw_line, "a violet line shows the Banishing knife's way first")
	_check(world.banished.has(donat) and not donat.visible and donat.down, "the Banishing knife takes Donat out of the fight")
	world._unbanish()
	_check(donat.visible and not donat.down and world.banished.is_empty(), "the fight's end brings him back")
	bosun.set_physics_process(false)
	# Who else it lands on.
	var before := GameState.health
	bosun.try_banish(world.player)
	_check(GameState.health < before and not world.banished.has(world.player), "on the MC (a Brine) it is only a knife")
	donat.set_meta("elite_armor", true)
	bosun.try_banish(donat)
	_check(not world.banished.has(donat), "the Istrator armor holds against it")
	donat.remove_meta("elite_armor")
	donat.set_physics_process(true)
	donat.glitch_meter = 100.0
	var evading := donat.glitch_evade()
	bosun.try_banish(donat)
	_check(evading and not world.banished.has(donat), "a glitching hacker lets it pass through")
	world._unbanish()
	# Opto's shield over Donat: a Banishing knife thrown at him stops at the bubble.
	await _seconds(1.0)
	donat.set_physics_process(false)
	donat.global_position = world._walkable(spot + Vector2(40, 0))
	var shield := OptoFighter.OptoShield.new()
	shield.setup(donat.global_position, OptoFighter.SHIELD_RADIUS, 10.0)
	world.actors_root.add_child(shield)
	bosun.try_banish(donat)
	_check(not world.banished.has(donat), "inside Opto's shield the Banishing knife does nothing")
	bosun.set_physics_process(true)
	bosun.global_position = world._walkable(spot + Vector2(40, -110))
	bosun._throws = FlagshipAdmin.BANISH_EVERY - 1
	bosun._power_cooldown = 0.0
	var knife_seen := false
	for i in 60 * 3:
		await get_tree().physics_frame
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			if node is FlagshipAdmin.Knife and (node as FlagshipAdmin.Knife).banishing:
				knife_seen = true
		if knife_seen and get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP).filter(func(n: Node) -> bool: return n is FlagshipAdmin.Knife).is_empty():
			break
	_check(knife_seen and not world.banished.has(donat) and not donat.down, "a Banishing knife thrown at him stops at the bubble")
	shield.queue_free()
	world._unbanish()
	bosun.queue_free()

func _armoury_admins() -> void:
	var spot := world._walkable(world.marker("hangar_w1b_at"))
	world.move_player(spot)
	GameState.health = GameState.max_health
	# The Shieldmaiden: from the front a quarter, from behind in full; her charge.
	var maiden := _admin("admin_shieldmaiden", "shieldmaiden", world._walkable(spot + Vector2(0, -60)))
	maiden.set_physics_process(false)
	maiden.facing = Vector2.DOWN
	var full := maiden.health
	maiden.take_damage(80, maiden.global_position + Vector2(0, 20))
	var front := full - maiden.health
	full = maiden.health
	maiden.take_damage(80, maiden.global_position + Vector2(0, -20))
	var back := full - maiden.health
	_check(front > 0 and back > 0 and front * 3 <= back, "the Shieldmaiden's shield takes hits from the front (%d) far better than from behind (%d)" % [front, back])
	maiden.set_physics_process(true)
	maiden._power_cooldown = 0.0
	var before := GameState.health
	for i in 60 * 3:
		await get_tree().physics_frame
		if GameState.health < before:
			break
	_check(GameState.health < before, "her shield charge reaches the MC (%d -> %d)" % [before, GameState.health])
	maiden.queue_free()
	await _frames(2)
	# The warden: the net holds the MC still, then the trident.
	GameState.health = GameState.max_health
	world.move_player(spot)
	var warden := _admin("admin_warden", "warden", world._walkable(spot + Vector2(0, -90)))
	warden._power_cooldown = 0.0
	var held := false
	for i in 60 * 3:
		await get_tree().physics_frame
		if FlagshipAdmin.netted(world.player):
			held = true
			break
	_check(held and world.movement_factor(world.player.global_position, world.player) == 0.0, "the warden's net holds the MC still")
	before = GameState.health
	for i in 60 * 3:
		await get_tree().physics_frame
		if GameState.health < before:
			break
	_check(GameState.health < before, "and his trident finds the held MC (%d -> %d)" % [before, GameState.health])
	warden.queue_free()
	await _seconds(FlagshipAdmin.NET_SECONDS)
	_check(not FlagshipAdmin.netted(world.player), "the net lets go after %.0f s" % FlagshipAdmin.NET_SECONDS)
	# The Fencing Master: strikes, and the Banishing slash banishes Donat.
	var donat := world.party_donat
	donat.visible = true
	donat.set_physics_process(false)
	donat.global_position = world._walkable(spot + Vector2(80, 0))
	world.move_player(spot + Vector2(-120, 0))
	var fencer := _admin("admin_fencer", "fencer", world._walkable(donat.global_position + Vector2(0, -24)))
	fencer._throws = FlagshipAdmin.BANISH_EVERY - 1
	fencer._power_cooldown = 0.0
	for i in 60 * 3:
		await get_tree().physics_frame
		if world.banished.has(donat):
			break
	_check(world.banished.has(donat), "the Fencing Master's Banishing slash takes Donat out")
	world._unbanish()
	fencer.queue_free()

func _until_ring(admin: FlagshipAdmin) -> FlagshipAdmin.Ring:
	for i in 60 * 4:
		await get_tree().physics_frame
		for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
			if node is FlagshipAdmin.Ring and is_instance_valid(admin):
				return node
	return null

# ---------- helpers ----------

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _seconds(s: float) -> void:
	await _frames(int(s * 60.0))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("flagship admins: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
