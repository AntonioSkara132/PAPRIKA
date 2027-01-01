extends Node

## Real fights in the yard of Krešo's bar on Smokva (SmokvaWorld.start_dvornik_duel):
## the MC alone, driven by ArenaMcAi, against Dvornik, with the arena's default
## loadout (iron sword, iron armor), Glitching I, Repeat and Davor's drills.
## Phase Strike is found during the first fight (the blow after the third one
## Dvornik's plate turns); its scene is played through and the fight goes on.
## Runs FIGHTS fights and prints who won and how long each took.
## Run with --fixed-fps 60 and an isolated XDG_DATA_HOME.

var FIGHTS := int(OS.get_environment("DV_FIGHTS")) if OS.get_environment("DV_FIGHTS") != "" else 8
const FIGHT_LIMIT_SECONDS := 300.0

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
		_check(false, "Dvornik duel fights require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	preload("res://tests/dvornik_duel_setup.gd").story_flags()
	# DV_GLITCH_ONE=1: Glitching I only, as before Glitching II, for comparison.
	var glitch_one := OS.get_environment("DV_GLITCH_ONE") != ""
	if glitch_one:
		GameState.defeated_persistent_enemies.erase(GameState.GLITCH_MOVE_PREFIX + "repeat")
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	if smokva == null:
		_check(false, "on Smokva")
		_finish()
		return
	ui.cancel_scene()
	smokva.land_kizaru_ship()
	await get_tree().physics_frame
	ui.cancel_scene()
	_check(smokva.dvornik_waiting(), "Dvornik waits in the yard")
	var wins := 0
	var durations: Array = []
	for i in FIGHTS:
		GameState.defeated_persistent_enemies.erase("smokva_dvornik_beaten")
		ui.cancel_scene()
		# A win doesn't refill health, and each duel is measured from full.
		GameState.restore_health()
		smokva.start_dvornik_duel(false)
		while ui.scene_playing():
			ui.advance_scene()
		await get_tree().physics_frame
		var dvornik: Dvornik = smokva.dvornik
		if glitch_one:
			dvornik.phase_through_after = 0
		dvornik._rng.seed = 2000 + i
		smokva.player.glitch_meter = smokva.player.glitch_meter_max()
		bot = ArenaMcAi.new()
		bot.rng.seed = 1000 + i
		var seconds := 0.0
		var outcome := "time"
		var last := {}
		var lowest_mc := GameState.health
		var trace := []
		var knew_phase := GameState.knows_glitch_move("phase_strike")
		while seconds < FIGHT_LIMIT_SECONDS:
			await get_tree().physics_frame
			seconds += 1.0 / Engine.physics_ticks_per_second
			lowest_mc = mini(lowest_mc, GameState.health)
			if is_instance_valid(dvornik):
				last = {"hp": dvornik.health, "max": dvornik.max_health, "stage": dvornik.stage, "wipes": dvornik.wipes, "dashes": dvornik.dashes,
						"throws": dvornik.throws, "volleys": dvornik.volleys, "explosions": dvornik.explosions, "turns": dvornik.turns}
				if OS.get_environment("DV_TRACE") != "" and int(seconds * 60) % 60 == 0:
					trace.append("%.0fs hp %d power '%s' mc %d dist %.0f" % [seconds, dvornik.health, dvornik.power(), GameState.health, dvornik.global_position.distance_to(smokva.player.global_position)])
			if smokva.has_flag("dvornik_beaten"):
				outcome = "MC"
				break
			if ui.scene_playing() and not knew_phase and GameState.knows_glitch_move("phase_strike"):
				knew_phase = true
				print("  Phase Strike found %.1f s into fight %d, after %d guarded blows" % [seconds, i + 1, dvornik.guarded_hits])
				while ui.scene_playing():
					ui.advance_scene()
				continue
			if ui.scene_playing():
				outcome = "Dvornik"
				break
		bot = null
		if outcome == "MC":
			wins += 1
		durations.append(snappedf(seconds, 0.1))
		for line in trace:
			print("  ", line)
		print("FIGHT %d: winner %s after %.1f s; Dvornik %d/%d hp, stage %d; MC %d/%d hp at the end, lowest %d; wipes %d, dashes %d, throws %d, volleys %d, explosions %d, turns %d" % [
			i + 1, outcome, seconds, last.get("hp", -1), last.get("max", -1), last.get("stage", -1), GameState.health, GameState.max_health, lowest_mc,
			last.get("wipes", -1), last.get("dashes", -1), last.get("throws", -1), last.get("volleys", -1), last.get("explosions", -1), last.get("turns", -1)])
		# Close the end of the duel (a win runs his leaving) before the next one.
		while ui.scene_playing():
			ui.advance_scene()
		smokva._end_dvornik_duel()
		await get_tree().physics_frame
	print("MC won %d of %d; durations %s" % [wins, FIGHTS, str(durations)])
	_check(wins > 0, "the MC can win")
	_finish()

func _physics_process(delta: float) -> void:
	if bot != null and smokva != null and is_instance_valid(smokva.player):
		bot.step(smokva.player, smokva, delta)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Dvornik duel fights: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
