extends Node

## The Dust Coyotes' raid on the Lasta (CoyoteRaidWorld, CoyotesBattle, DustCoyote):
##  - a Phoenix save with the journey's start flag opens the raid, and its ship
##    battle opens at once: Sundown's skiff, Lasso's, Dolly's, Deadeye's and six
##    riders;
##  - a rider sunk is out; a rider that keeps alongside long enough jumps across;
##  - Lasso's loop catches the Lasta when she stays in it and pulls her; Dolly's
##    dynamite hurts her in its blast; Deadeye's arrow flies where his sight
##    held; Sundown's wands fan six bolts and then recharge;
##  - the Lasta can't sink: at her give-up share the rest board, the battle ends
##    "boarded", and the flags (boarded, how many riders) are saved;
##  - the deck fight: the party against the four and every rider who got
##    across; Sundown yields at a fifth of his health and is out of the fight;
##    Dolly's blast hurts her own side; a knockout starts the fight again; a
##    load mid-fight goes back to the deck;
##  - the Coyotes' skiffs are roped alongside the deck until they win;
##  - won: Sundown's and Donat's lines about BugBeard, the done flag saved; the
##    skiffs ride off and the rock opens (KrizmaniRockWorld); a load after it
##    opens the rock.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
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
	# A real Phoenix game: after the flagship and the plan (the journey's own
	# start is not built yet).
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	for flag in [PhoenixFleetHome.HOME_FLAG, PhoenixFleetHome.WON_FLAG, FlagshipWorld.DONE_FLAG, PhoenixAftermath.HOME_FLAG, PhoenixAftermath.PLAN_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	game._on_story_travel_requested("phoenix")
	await _frames(8)
	await _end_scenes()
	_check(game.world is PhoenixWorld and GameState.save_game(false), "a Phoenix game after the plan, saved")
	GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + CoyoteRaidWorld.JOURNEY_FLAG)
	_check(game.world_area("phoenix", "exterior") == "coyote_raid", "a Phoenix save on the journey opens the raid")
	game._switch_world("phoenix", false, Vector2.ZERO, "coyote_raid")
	await _frames(6)
	var world := game.world as CoyoteRaidWorld
	if world == null or world.battle == null:
		_check(false, "the raid opens with its ship battle")
		_finish()
		return
	_check(true, "the raid opens with its ship battle")
	await _battle(world, world.battle)
	await _deck(world)
	_finish()

func _battle(world: CoyoteRaidWorld, battle: CoyotesBattle) -> void:
	battle.paused = true
	_check(battle.enemy.id == "coyote_skiff_sundown" and battle.skiffs.size() == 3 + CoyotesBattle.RIDERS and battle.riding().size() == CoyotesBattle.RIDERS, "Sundown's skiff, the three named skiffs and six riders")
	# The approach: they start far out, ride in to a ring round the Lasta, and nobody runs or fires.
	var far := battle.skiffs.all(func(skiff: Dictionary) -> bool: return Vector2(skiff["ship"].position).distance_to(battle.player.position) > CoyotesBattle.CIRCLE_DISTANCE + 100.0)
	_check(battle.approaching() and far, "the Coyotes start far out and ride in")
	for i in int((CoyotesBattle.APPROACH_SECONDS - 0.5) * 60.0):
		battle.step(1.0 / 60.0)
	var ringed := battle.skiffs.filter(func(skiff: Dictionary) -> bool: return absf(Vector2(skiff["ship"].position).distance_to(battle.player.position) - CoyotesBattle.CIRCLE_DISTANCE) < 90.0).size()
	_check(battle.approaching() and ringed >= battle.skiffs.size() - 2 and battle.boarded_riders == 0 and battle.bolts.is_empty() and battle.riding().all(func(skiff: Dictionary) -> bool: return not skiff["run"]),
		"they ring the Lasta (%d of %d on the ring) before anyone runs or fires" % [ringed, battle.skiffs.size()])
	for i in 60:
		battle.step(1.0 / 60.0)
	_check(not battle.approaching(), "then the ring is closed and the fight starts")
	# A rider sunk is out of the deck fight.
	var riders := battle.riding()
	var first: Dictionary = riders[0]
	battle._damage(first["ship"], 99)
	_check(first["sunk"] and battle.sunk_riders == 1 and battle.riding().size() == CoyotesBattle.RIDERS - 1, "a sunk rider is out")
	# A rider alongside long enough jumps across.
	var second: Dictionary = battle.riding()[0]
	second["run"] = true
	second["delay"] = 0.0
	var ship: BattleShip = second["ship"]
	for i in int((CoyotesBattle.BOARD_SECONDS + 0.5) * 60.0):
		ship.position = battle._alongside_spot(second)
		ship.heading = battle.player.heading
		battle._skiff_turn(second, 1.0 / 60.0)
		if second["aboard"]:
			break
	_check(second["aboard"] and battle.boarded_riders == 1, "a rider who keeps alongside jumps across")
	# Lasso's loop: the Lasta still inside when it closes is caught and pulled.
	var lasso: Dictionary = battle._named("lasso")
	lasso["ship"].position = battle.player.position + Vector2(120, 0)
	battle.lasso_wait = 0.0
	battle._tick_lasso(0.01)
	_check(battle.lasso_state == "warn", "Lasso's loop shows round the Lasta first")
	var hull := battle.player.hull
	battle.lasso_at = battle.player.position
	battle._tick_lasso(CoyotesBattle.LASSO_WARN)
	_check(battle.lasso_state == "pull" and battle.player.hull < hull, "the Lasta still inside is roped and hurt")
	var before := battle.player.position.distance_to(lasso["ship"].position)
	for i in 30:
		battle.step(1.0 / 60.0)
	_check(battle.player.position.distance_to(lasso["ship"].position) < before or battle.lasso_state != "pull", "the rope pulls her towards Lasso")
	# Dynamite: the blast hurts the Lasta inside it.
	hull = battle.player.hull
	battle.dynamite.append({"pos": battle.player.position, "fuse": 0.001})
	battle._tick_dynamite(0.01)
	_check(battle.player.hull < hull and int(battle.stats["dynamite_hits"]) == 1, "Dolly's dynamite hurts the Lasta in its blast")
	# Deadeye's arrow flies where his sight held.
	var deadeye: Dictionary = battle._named("deadeye")
	deadeye["ship"].position = battle.player.position + Vector2(-150, 0)
	battle.aim_state = "lock"
	battle.aim_left = 0.001
	battle.aim_at = battle.player.position
	battle._tick_aim(0.01)
	_check(battle.arrows.size() == 1, "Deadeye looses an arrow when his sight holds")
	hull = battle.player.hull
	for i in 40:
		battle._tick_arrows(1.0 / 60.0)
	_check(battle.player.hull < hull and int(battle.stats["arrow_hits"]) == 1, "the arrow hits the Lasta where the sight held")
	# Sundown's wands: a fan of six, then a recharge.
	battle.enemy.position = battle.player.position + Vector2(0, -120)
	battle.wands_wait = 0.0
	battle.wands_recharge = 0.0
	battle._tick_wands(0.01)
	_check(battle.wands_warning > 0.0, "Sundown's fan shows first")
	var bolts_before := battle.bolts.size()
	for i in 90:
		battle._tick_wands(1.0 / 60.0)
		if battle.wands_recharge > 0.0:
			break
	_check(battle.bolts.size() - bolts_before == CoyotesBattle.WANDS_BOLTS and battle.wands_recharge > 0.0, "six bolts fly, then his wands recharge")
	# She can't sink: at her give-up share the rest board.
	battle._damage(battle.player, 999)
	_check(battle.player.hull == 1 and not battle.player.sunk(), "the Lasta can't sink here")
	var aboard := battle.boarded_riders
	battle.paused = false
	await _frames(int((1.5 + ShipBattle.END_SECONDS) * 60.0) + 30)
	var expected := aboard + CoyotesBattle.RIDERS - 1 - 1  # the ones still riding when she gave up
	_check(world.has_flag(CoyoteRaidWorld.BOARDED_FLAG) and world.boarded_riders() == expected, "the battle ends boarded with %d riders across (got %d)" % [expected, world.boarded_riders()])
	_check(_saved("phoenix_coyotes_boarded") and _saved("phoenix_coyotes_riders_%d" % expected), "the boarding and the riders are saved")

func _deck(world: CoyoteRaidWorld) -> void:
	await _frames(4)
	_check(world.skiffs.size() == CoyoteRaidWorld.MOORED.size() and world.skiffs.all(func(skiff: Node2D) -> bool: return is_instance_valid(skiff) and skiff.is_inside_tree()), "the Coyotes' skiffs are roped alongside the deck")
	_check(world.fight == "deck" and ui.scene_playing() and _said() == CoyoteRaidWorld.BOARD_LINES, "the deck fight opens with the Coyotes' lines")
	await _end_scenes()
	var riders := world.boarded_riders()
	_check(world.foes.size() == 4 + riders, "the four and the %d riders across are on the deck" % riders)
	_check(world.foes.all(func(foe: Enemy) -> bool: return world.teams.team_of(foe) == 1) and world.teams.team_of(world.player) == 0 and world.teams.team_of(world.party_donat) == 0, "the Coyotes are team 1, the party team 0")
	var sundown := world.sundown
	_check(sundown != null and sundown.power == "wands" and sundown.yields, "Sundown is on the deck with his wands")
	# Dolly's blast hurts her own side.
	var dolly: DustCoyote = null
	var rider: Enemy = null
	for foe in world.foes:
		if foe is DustCoyote and (foe as DustCoyote).power == "dynamite":
			dolly = foe
		elif not foe is DustCoyote:
			rider = foe
	if dolly != null and rider != null:
		var health := rider.health
		dolly.blast(rider.global_position, DustCoyote.BLAST_RADIUS, 30)
		_check(rider.health < health, "Dolly's dynamite hurts her own side too")
	# Lasso's rope pulls whom it lands on to his feet and holds them.
	var lasso: DustCoyote = null
	for foe in world.foes:
		if foe is DustCoyote and (foe as DustCoyote).power == "lasso":
			lasso = foe
	world.party_donat.global_position = lasso.global_position + Vector2(80, 0)
	lasso._rope(world.party_donat)
	await _frames(int(DustCoyote.PULL_SECONDS * 60.0) + 4)
	_check(world.party_donat.global_position.distance_to(lasso.global_position) < 40.0 and FlagshipAdmin.netted(world.party_donat), "Lasso's rope pulls Donat to him and holds him")
	# Sundown yields at a fifth of his health and is out of the fight.
	sundown.take_damage(100000, sundown.global_position)
	await _frames(2)
	_check(sundown.has_yielded and sundown.health > 0 and world.teams.is_beaten(sundown) and world.teams.entry_of(sundown).is_empty(), "Sundown yields instead of going down, out of the fight")
	_check(world._standing() == world.foes.size() - 1, "the rest fight on")
	# A knockout starts the deck fight again.
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(4)
	_check(world.fight == "deck" and ui.scene_playing() and _said() == CoyoteRaidWorld.LOST_LINES, "a knockout starts the deck fight again")
	await _end_scenes()
	_check(world.foes.size() == 4 + riders and not world.sundown.has_yielded, "all of them again, Sundown on his feet")
	# A load mid-fight goes back to the deck.
	game._load_saved_game()
	await _frames(8)
	world = game.world as CoyoteRaidWorld
	_check(world != null and world.fight == "deck" and world.battle == null, "a load mid-fight goes back to the deck, not the battle")
	await _end_scenes()
	# Won: everyone down, Sundown yielded.
	for foe in world.foes.duplicate():
		if is_instance_valid(foe):
			foe.take_damage(100000, foe.global_position)
	await _frames(6)
	_check(ui.scene_playing() and _said() == CoyoteRaidWorld.WON_LINES, "the win plays Sundown's and Donat's lines")
	var all_text := " ".join(CoyoteRaidWorld.WON_LINES.map(func(pair: Array) -> String: return String(pair[1])))
	_check(all_text.contains("Third Hacker Lord") and all_text.contains("head where his stomach should be"), "Donat tells who BugBeard is")
	await _end_scenes()
	_check(world.has_flag(CoyoteRaidWorld.DONE_FLAG) and _saved("phoenix_coyotes_done") and world.fight == "", "the raid is won and saved")
	var leaving := world.get_tree().get_nodes_in_group("game_world").size() > 0 and world.skiffs.is_empty()
	await _frames(int(CoyoteRaidWorld.SKIFFS_LEAVE_SECONDS * 60.0) + 10)
	var gone := not is_instance_valid(world) or world.actors_root.get_children().all(func(node: Node) -> bool: return not node.name.begins_with("Skiff_") or node.is_queued_for_deletion())
	_check(leaving and gone, "the skiffs ride off")
	await _frames(40)
	_check(game.world is KrizmaniRockWorld, "then the Lasta puts down on the rock")
	await _end_scenes()
	game._load_saved_game()
	await _frames(8)
	_check(game.world is KrizmaniRockWorld, "a load after the raid opens the rock, not the raid or Phoenix")

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("coyote raid: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
