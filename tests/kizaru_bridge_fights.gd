extends Node

## Real fights on the Istrator ship's bridge (SmokvaWorld.start_kizaru_fight):
## after Mladen's trapdoor drops the MC into the brig, Donat, Davor and Opto,
## each on his own AI, against Zvonko and Mladen, with the bridge's pillars and
## consoles in the way. With KZ_ALL set, the whole party with the MC driven by
## ArenaMcAi and no trapdoor instead. Runs FIGHTS fights (KZ_FIGHTS) and prints
## who won and how long it took.
## Run with --fixed-fps 60 and an isolated XDG_DATA_HOME.

var FIGHTS := 8
const FIGHT_LIMIT_SECONDS := 240.0

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var bot: ArenaMcAi
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Istrator bridge fights require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning"]:
		GameState.defeated_persistent_enemies.append(flag)
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met", "opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	for flag: String in ["seen", "moving_shield_done", "two_rings_done", "golden_armor_done", "repeat_done", "turtles_hooked", "turtles_done", "hook", "kizaru_ship_beaten", "kizaru_bridge_seen"]:
		GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	# Donat taught the MC Evade and Combo on the Lasta before Bavarin.
	GameState.defeated_persistent_enemies.append(GameState.GLITCH_FLAG_PREFIX + "1")
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null and smokva.kizaru_admins_waiting(), "on the Lasta, the Admins waiting on the Istrator ship")
	if smokva == null:
		_finish()
		return
	ui.cancel_scene()
	smokva.cross_to_kizaru()
	await get_tree().physics_frame
	ui.cancel_scene()
	if OS.get_environment("KZ_FIGHTS") != "":
		FIGHTS = int(OS.get_environment("KZ_FIGHTS"))
	# The whole party with the MC, no trapdoor, or the three companions after it.
	print(await _fights(OS.get_environment("KZ_ALL") != ""))
	_finish()

func _fights(everyone: bool) -> String:
	var who := "everyone" if everyone else "the three companions"
	var wins := 0
	var durations: Array = []
	var down_counts := {}
	for i in FIGHTS:
		GameState.defeated_persistent_enemies.erase(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "kizaru_admins_beaten")
		ui.cancel_scene()
		smokva.start_kizaru_fight(false)
		while ui.scene_playing() and ui.scene_lines_left() > 0:
			ui.advance_scene()
		if everyone:
			ui.cancel_scene()
			smokva._hold_kizaru_fight(false)
		else:
			# The last line ends Mladen's scene and pulls the lever; then the trapdoor scene.
			ui.advance_scene()
			while ui.scene_playing():
				ui.advance_scene()
			_check(smokva.kizaru_mc_below, "the MC is in the brig")
			# Nobody drives the body the player is in: it fights on its own AI, like the others.
			smokva.controlled_actor().controlled = false
		var zvonko: KizaruAdmin = smokva.kizaru_admins[0]
		var mladen: KizaruAdmin = smokva.kizaru_admins[1]
		smokva.player.glitch_meter = smokva.player.glitch_meter_max()
		smokva.party_donat.glitch_meter = float(GameData.GLITCH["meter_max"])
		bot = ArenaMcAi.new() if everyone else null
		if bot != null:
			bot.rng.seed = 1000 + i
		var seconds := 0.0
		var outcome := "time"
		var down := {}
		while seconds < FIGHT_LIMIT_SECONDS:
			await get_tree().physics_frame
			seconds += 1.0 / Engine.physics_ticks_per_second
			for companion in smokva._companions():
				if not companion.is_in_group("party_target"):
					down[companion.soldier_name] = true
			if smokva.skamp_flight_flag("kizaru_admins_beaten"):
				outcome = "party"
				break
			if ui.scene_playing():
				outcome = "admins"
				break
		bot = null
		if outcome == "party":
			wins += 1
		for name: String in down:
			down_counts[name] = int(down_counts.get(name, 0)) + 1
		durations.append(snappedf(seconds, 0.1))
		print("FIGHT %s %d: winner %s after %.1f s; Zvonko %d hp, Mladen %d hp; down at some point: %s; seals %d, Krešo bonked %d" % [
			who, i + 1, outcome, seconds, zvonko.health if is_instance_valid(zvonko) else -1, mladen.health if is_instance_valid(mladen) else -1,
			str(down.keys()), mladen.seals_landed if is_instance_valid(mladen) else -1, zvonko.kreso_hits if is_instance_valid(zvonko) else -1])
		if outcome == "admins":
			ui.cancel_scene()
	_check(true, "fights with %s ran" % who)
	return "WITH %s: party won %d of %d; durations %s; fights each was down in %s" % [who, wins, FIGHTS, str(durations), str(down_counts)]

func _physics_process(delta: float) -> void:
	if bot != null and smokva != null and is_instance_valid(smokva.player):
		bot.step(smokva.player, smokva, delta)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Istrator bridge fights: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
