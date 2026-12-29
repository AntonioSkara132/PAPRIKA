extends Node

## HeeMob's chapter, from her rescue to the radio at the end, with Opto aboard and without him.
## Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory (rendered: screenshots).

const BRIG_FLAGS := [CruiserBrig.SURRENDER_FLAG, CruiserBrig.MC_TALK_FLAG, CruiserBrig.CELL_FLAG, CruiserBrig.OPTO_DONE_FLAG,
	CruiserBrig.DONAT_FLAG, CruiserBrig.DONE_FLAG]

const ESCAPE_FLAGS := [CruiserEscape.HAMMER_FLAG, CruiserEscape.PLATFORM_FLAG, CruiserEscape.CAGE_FLAG, CruiserEscape.HAND_FLAG,
	CruiserEscape.GEAR_FLAG, CruiserEscape.CELL_FLAG, CruiserEscape.DECK_FLAG, CruiserEscape.BUNKS_FLAG, CruiserEscape.HALL_FLAG,
	CruiserEscape.VEKI_FLAG, CruiserEscape.FORWARD_FLAG, CruiserEscape.RAJA_FLAG, CruiserEscape.GREBLO_FLAG]
const FLIGHT_FLAGS := [EscortFlight.ABOARD_FLAG, EscortFlight.OPTO_FLAG, EscortFlight.DONAT_FLAG, EscortFlight.VEKI_FLAG, EscortFlight.CALL_FLAG]

const HEEMOB_FLAGS := [HeemobChapter.RESCUED_FLAG, HeemobChapter.TALK_FLAG, HeemobChapter.DONAT_FLAG, HeemobChapter.STOLEN_FLAG,
	HeemobChapter.HOOKED_FLAG, HeemobChapter.BEATEN_FLAG, HeemobChapter.DONE_FLAG]

var game: Node
var chapter: HeemobChapter
var ui: GameUI
var world: DijkhavenWorld
var escape: CruiserEscape
var flight: EscortFlight
var failures := 0
var checks := 0

func _ready() -> void:
	get_tree().create_timer(420.0).timeout.connect(func() -> void:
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
	ui = game.game_ui
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG]:
		_flag(id)
	for id in BRIG_FLAGS + ESCAPE_FLAGS + [CruiserBrig.TOGETHER_FLAG]:
		_flag(id)
	GameState.max_health = 150
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = [148, 1950]
	GameState.inventory["iron_armor"] = 1
	GameState.inventory["wood_armor"] = 1
	GameState.equipment["armor"] = "iron_armor"
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(8)
	_take_world()
	for id in FLIGHT_FLAGS + [CruiserEscape.ESCAPED_FLAG]:
		_flag(id)
	world.enter("escort", "escort_mc_at")
	await _chapter(true)
	var flags := GameState.defeated_persistent_enemies
	for id in HEEMOB_FLAGS + [CruiserBrig.TOGETHER_FLAG]:
		flags.erase(PhoenixWorld.FLAG_PREFIX + id)
	for id in [CruiserBrig.OPTO_JOINED_FLAG, CruiserBrig.BEST_FLAG, CruiserEscape.OPTO_LEFT_FLAG]:
		_flag(id)
	await _chapter(false)
	_banned_words()
	_finish()

func _chapter(opto: bool) -> void:
	var route := "with Opto" if opto else "without Opto"
	await _reload()
	await _wait_scene()
	_check(_has_line(HeemobChapter.RESCUE_LINES[5]) and _has_line(HeemobChapter.RESCUE_OPTO[0]) == opto, "the rescue starts by itself, " + route)
	_check(chapter.wreck.visible and not flight.stars.is_processing(), "docked at the wreck")
	await _to_line(5)
	_check(chapter.her.visible, "HeeMob comes in")
	await _shot("rescue_%s" % opto)
	await _advance_all()
	await _until(func() -> bool: return world.has_flag(HeemobChapter.RESCUED_FLAG))
	_check(world.has_flag(HeemobChapter.RESCUED_FLAG) and world.party_opto.visible == opto, "HeeMob is aboard, " + route)
	await _reload()
	_check(chapter.her.visible and world.spots["escort_heemob"].visible and not ui.scene_playing(), "loads with HeeMob at the engines")
	world.move_player(world._walkable(flight.at("engines") + Vector2(26, 10)))
	await _frames(15)
	await _shot("engines_%s" % opto)
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world.spots["escort_heemob"], "E talks to HeeMob, not to the engines")
	if opto:
		var greblo: Vector2 = flight.at("greblo")
		var friend: Vector2 = world.party_opto.global_position
		world.player.global_position = friend + (friend - greblo).normalized() * 14.0
		world.player._update_nearest_interactable()
		_check(world.player._current_interactable == world.party_opto, "E talks to Opto, not to the cardboard Greblo")
		world.player.global_position = greblo + (greblo - friend).normalized() * 10.0
		world.player._update_nearest_interactable()
		_check(world.player._current_interactable == world.spots["escort_greblo"], "the cardboard Greblo can still be looked at")
	# Both orders of the two talks.
	for turn in 2:
		if (turn == 0) == opto:
			world.use_spot("escort_heemob")
			await _frames(2)
			_check(_said() == HeemobChapter.TALK_LINES, "HeeMob asks")
		else:
			chapter.companion_talk("donat")
			await _frames(2)
			_check(_said() == HeemobChapter.DONAT_LINES, "Donat doubts")
		await _advance_all()
		if turn == 0:
			await _reload()
			_check(not ui.scene_playing(), "one talk is still missing")
			if opto:
				chapter.companion_talk("opto")
				await _frames(1)
				_check(_said() == HeemobChapter.OPTO_AGAIN, "Opto likes her")
				await _advance_all()
	await _wait_scene()
	_check(_said() == HeemobChapter.CALLED_LINES, "Veki calls")
	# Loading in the middle of the theft starts it again.
	world._save()
	await _reload()
	await _wait_scene()
	await _advance_all()
	await _wait_scene()
	_check(_said().slice(0, 1) == HeemobChapter.COCKPIT_LINES.slice(0, 1), "the cockpit, " + route)
	await _to_line(4)
	await _shot("cockpit_%s" % opto)
	await _to_line(5)
	_check(chapter.dark.visible, "the lights go out")
	await _shot("dark_%s" % opto)
	await _to_line(7)
	_check(game._theme() == "heemob", "her song")
	await _advance_all()
	await _wait_scene()
	_check(_said() == HeemobChapter.LIGHT_LINES + HeemobChapter.JUMP_LINE, "she has the letter")
	await _to_line(2)
	await _shot("light_%s" % opto)
	await _advance_all()
	await _frames(16)
	await _shot("jump_%s" % opto)
	await _until(func() -> bool: return is_instance_valid(chapter.catch_view))
	_check(is_instance_valid(chapter.catch_view), "outside the window")
	for k in 5:
		await _frames(66)
		await _shot("catch_%s_%d" % [opto, k])
	await _wait_scene()
	_check(_said() == HeemobChapter.FOLLOW_LINES and chapter._shutter.visible and not chapter.dark.visible, "they follow")
	await _shot("follow_%s" % opto)
	await _advance_all()
	_check(world.has_flag(HeemobChapter.STOLEN_FLAG), "the letter is stolen")
	await _until(func() -> bool: return world.ship_battle != null)
	_check(world.ship_battle is HeemobBattle, "the ship battle")
	await _reload()
	await _until(func() -> bool: return world.ship_battle != null)
	_check(world.ship_battle is HeemobBattle, "the ship battle after loading")
	var battle := world.ship_battle as HeemobBattle
	if opto:
		await _frames(260)
		await _shot("battle_light")
		await _until(func() -> bool: return battle.spots.any(func(s: Dictionary) -> bool: return s["state"] == "stop"))
		await _frames(30)
		await _shot("battle_shells")
		battle._damage(battle.player, 1000)
		await _wait_scene(900)
		_check(_said() == HeemobChapter.AGAIN_BATTLE, "a lost battle starts again")
		await _advance_all()
		await _until(func() -> bool: return world.ship_battle != null)
		battle = world.ship_battle as HeemobBattle
	_check(battle._hook_targets().is_empty(), "no hook at a full hull")
	battle._damage(battle.enemy, 1000)
	_check(battle.worn_down and battle.enemy.hull > 0 and battle.state == "fight", "worn down, not sunk (hull %d)" % battle.enemy.hull)
	for i in 1200:
		if not is_instance_valid(battle) or battle.is_over():
			break
		battle.player.position = battle.enemy.position + Vector2(0, 70)
		battle.player.heading = 0.0
		battle.fire_hook()
		if i == 10 and opto:
			await _shot("battle_hook")
		await _frames(1)
	await _wait_scene(900)
	_check(_has_line(HeemobChapter.ACROSS_LINES[0]) and _has_line(HeemobChapter.ACROSS_OPTO[1]) == opto, "across, " + route)
	await _advance_all()
	await _wait_scene()
	_check(world.area == "stage" and world.location_title() == "HEEMOB'S STAGE", "on the stage")
	_check(_said() == HeemobChapter.STAGE_LINES, "her welcome")
	await _shot("stage_%s" % opto)
	await _reload()
	await _wait_scene()
	_check(world.area == "stage" and _said() == HeemobChapter.STAGE_LINES, "loads on the stage")
	_check(not world.party_opto.visible and not world.jobs._companions().has(world.party_opto) and world.party_donat.visible, "MC and Donat, not Opto")
	await _advance_all()
	var boss := chapter.boss
	_check(chapter.stage.on and boss.is_physics_processing(), "the fight runs")
	# The lean, then a phased or second blow.
	boss._attack_in = 99.0
	boss._glide_in = 99.0
	var full := boss.health
	boss.take_damage(30, boss.global_position + Vector2(20, 0))
	_check(boss.leaning() and boss.health == full, "the first blow finds her leaning")
	await _shot("lean_%s" % opto)
	boss.take_damage(30, boss.global_position + Vector2(20, 0))
	_check(boss.health < full - 30, "the second one hits harder")
	boss._lean_left = 0.0
	# The glove takes MC's iron sword.
	GameState.inventory["iron_sword"] = 1
	GameState.equipment["weapon"] = "iron_sword"
	boss._pull(world.player)
	await _frames(40)
	_check(world.player.disarmed and world.gear_line() != "", "disarmed")
	await _shot("disarmed_%s" % opto)
	for drop in get_tree().get_nodes_in_group(HeemobBoss.DroppedWeapon.GROUP):
		world.player.global_position = drop.spot
	await _frames(6)
	_check(not world.player.disarmed, "picks it up")
	GameState.inventory["wood_sword"] = 1
	GameState.equipment["weapon"] = "wood_sword"
	boss._pull(world.player)
	await _frames(2)
	_check(not world.player.disarmed, "wood isn't pulled")
	await _until(func() -> bool: return chapter.stage._state == "shock")
	_check(not chapter.stage.lit.is_empty(), "the record shocks")
	await _shot("record_%s" % opto)
	await _dance(boss, opto)
	# Losing: again from the start.
	GameState.health = 1
	world.player._invulnerability = 0.0
	world.player.take_damage(500, boss.global_position, true)
	await _wait_scene()
	_check(_said() == HeemobChapter.LOST_LINES and GameState.health == GameState.max_health, "again after losing (health %d)" % GameState.health)
	await _advance_all()
	boss = chapter.boss
	_check(boss.health == boss.max_health and not chapter.stage.fast, "a fresh HeeMob")
	boss._hurt(boss.max_health / 2, Vector2.ZERO)
	_check(chapter.stage.fast, "faster below half")
	for i in 60:                                 # unless he evades it
		boss._pull(world.party_donat)
		await _frames(3)
		if world.party_donat.disarmed:
			break
	_check(world.party_donat.disarmed, "Donat disarmed")
	boss._hurt(5000, Vector2.ZERO)
	await _wait_scene()
	_check(_has_line(HeemobChapter.BEATEN_LINES[8]) and _has_line(HeemobChapter.AIR_OPTO[1]) == opto, "beaten, " + route)
	_check(not world.party_donat.disarmed and world.jobs.fight == "", "the fight is over and Donat has his sword")
	await _to_line(2)
	await _frames(70)
	await _shot("engine_%s" % opto)
	await _to_line(8)
	await _frames(120)
	_check(chapter.stage.power < 0.05 and chapter.her.visible, "dark stage")
	await _shot("hat_%s" % opto)
	await _advance_all()
	_check(world.has_flag(HeemobChapter.BEATEN_FLAG), "beaten is saved")
	await _reload()
	await _wait_scene()
	_check(world.area == "escort" and _has_line(HeemobChapter.HOME_LINES[0]) and _has_line(HeemobChapter.HOME_OPTO[0]) == opto, "home, " + route)
	_check(world.party_opto.visible == opto, "who is home, " + route)
	await _shot("home_%s" % opto)
	await _advance_all()
	_check(world.has_flag(HeemobChapter.DONE_FLAG) and world.story_status_text().contains("BugBeard"), "done")
	await _reload()
	_check(not ui.scene_playing() and not chapter.her.visible and game._theme() != "heemob", "quiet after loading")
	chapter.companion_talk("donat")
	await _frames(1)
	_check(ui.scene_playing(), "Donat still talks")
	await _advance_all()

func _has_line(line: Array) -> bool:
	return _said().has(line.slice(0, 2))

func _until(done: Callable) -> void:
	for i in 1200:
		if done.call():
			return
		await _frames(1)

func _flag(id: String) -> void:
	if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func _take_world() -> void:
	world = game.world as DijkhavenWorld
	escape = world.escape
	flight = world.flight
	chapter = world.heemob

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _to_line(index: int) -> void:
	for i in 40:
		if not ui.scene_playing() or ui._scene_index >= index:
			return
		ui.advance_scene()
		await _frames(1)

func _to_choice() -> void:
	for i in 60:
		if not ui.scene_playing() or ui.scene_lines_left() == 0:
			return
		ui.advance_scene()
		await _frames(1)

func _advance_all() -> void:
	await _to_choice()
	if ui.scene_playing() and _labels().size() == 1 and _labels()[0].begins_with("Close"):
		ui.advance_scene()
	await _frames(2)

func _labels() -> Array:
	var out: Array = []
	for button in ui.scene_buttons.get_children():
		if not button.is_queued_for_deletion():
			out.append(String((button as Button).text))
	return out

func _wait_scene(most: int = 420) -> void:
	for i in most:
		await _frames(1)
		if ui.scene_playing():
			return

func _wait_quiet() -> void:
	for i in 180:
		await _frames(1)
		if not ui.scene_playing() and not escape._busy:
			return

func _reload() -> void:
	world._save()
	_check(game._load_saved_game(), "the save loads")
	await _frames(8)
	_take_world()

## The first dance turns all of the record one way, the second its rings against each other.
func _dance(boss: HeemobBoss, opto: bool) -> void:
	var stage := chapter.stage
	var middle := stage.position + HeemobStage.CENTRE
	var donat := world.party_donat
	for n in 2:
		boss._cancel()
		boss._dizzy = 0.0
		boss._lean_left = 0.0
		GameState.restore_health()
		world.player.global_position = middle + Vector2(-60, 70)
		donat.hold_at(donat.global_position, "hold")
		boss.global_position = middle + Vector2(70, 0)
		boss._attack_in = 99.0
		boss._glide_in = 99.0
		boss._dance_wait = 0.0
		await _until(func() -> bool: return boss.dancing())
		_check(boss.dancing() and boss.global_position.distance_to(middle) < 12.0, "she dances in the middle, %d" % n)
		_check((stage.arrows[0] == stage.arrows[1]) == (n == 0) and stage.arrows[0] != 0, "arrows show the way, %d" % n)
		await _frames(20)
		await _shot("dance_arrows_%d_%s" % [n, opto])
		await _until(func() -> bool: return boss._dance_left > 0.0)
		world.player.global_position = middle + Vector2(16, 98)
		donat.hold_at(middle + Vector2(0, 55), "hold")
		donat.global_position = middle + Vector2(0, 55)
		var tile := stage.tile_at(world.player.global_position)
		await _frames(90)
		var mc_x := world.player.global_position.x - middle.x
		var donat_x := donat.global_position.x - middle.x
		_check(absf(mc_x) > 25.0 and signf(mc_x) == -signf(stage.turning[0]), "the record carries MC, %d" % n)
		_check(stage.tile_at(world.player.global_position) == tile, "MC stays on the same slice, %d" % n)
		_check(world.tiled_loader.is_walkable_position(world.player.global_position), "and on the record, %d" % n)
		if n == 1:
			_check(signf(donat_x) == -signf(mc_x), "the rings take MC and Donat apart (%d, %d)" % [mc_x, donat_x])
		var before := boss.health
		boss.take_damage(30, boss.global_position + Vector2(20, 0))
		_check(boss.health < before and not boss.leaning(), "she can't lean while she dances, %d" % n)
		await _shot("dance_%d_%s" % [n, opto])
		await _until(func() -> bool: return not boss.dancing())
		_check(boss.dizzy(), "dizzy after the dance, %d" % n)
		await _frames(70)
		_check(not stage.spinning(), "the record stops, %d" % n)
	donat.set_order("attack")

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/%s.png" % name)

func _banned_words() -> void:
	var found: Array = []
	for path in ["res://scripts/world/escort_flight.gd", "res://scripts/world/heemob_chapter.gd", "res://scripts/actors/heemob_boss.gd", "res://scripts/ship_battle/heemob_battle.gd"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["killers", "execute", "execution"]:
			if text.contains(word):
				found.append("%s in %s" % [word, path])
	_check(found.is_empty(), "no banned words %s" % [found])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	if what.is_empty():
		return
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("heemob_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
