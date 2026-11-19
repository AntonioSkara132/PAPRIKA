extends Node

## The ballroom fight on Ambar played out ROUNDS times: Donat, Opto and Pumpoo
## against Flasta, Pjeskers and Cena. Donat and Opto both fight on their own
## AI (their controlled flags are off), at their full autonomous health; the
## player's body (Opto) is not played. Each round loads the save at XDG_DATA_HOME, which must already have
## ambar_ballroom_met set and the player in the ballroom. Prints each result
## and a summary. Run headless with an isolated XDG_DATA_HOME.

var ROUNDS := int(OS.get_environment("BALLROOM_ROUNDS")) if OS.has_environment("BALLROOM_ROUNDS") else 8
const SPEED := 4.0
const LIMIT_SECONDS := 240.0

var game: Node
var world: AmbarWorld
var ui: GameUI

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		print("FAIL the balance run requires an isolated save directory")
		get_tree().quit(1)
		return
	var save := FileAccess.get_file_as_string(GameState.SAVE_PATH)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(60.0 * SPEED)
	Engine.max_physics_steps_per_frame = int(60.0 * SPEED)
	var wins := 0
	var times := []
	for round in ROUNDS:
		FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE).store_string(save)
		if not game._load_saved_game():
			print("FAIL loading the save")
			break
		world = game.world as AmbarWorld
		var started := false
		for i in 120:
			await get_tree().physics_frame
			if world.fight == "ballroom" and world.foes.size() == 3:
				started = true
				break
		if not started:
			print("FAIL the ballroom fight did not start (area %s)" % world.area())
			break
		ui._end_scene(Callable())
		await get_tree().physics_frame
		world.party_donat.controlled = false
		world.party_opto.controlled = false
		var flasta: FlastaBoss = null
		for foe in world.foes:
			if foe is FlastaBoss:
				flasta = foe
		var raged_at := -1.0
		# Opto's rings: how many of each, and how many enemies they hit.
		var rings := {"large": 0, "small": 0, "hits": 0}
		world.party_opto.ring_burst.connect(func(kind: String, targets: Array) -> void:
			rings["large" if kind in ["ring", "large"] else "small"] += 1
			rings["hits"] += targets.size())
		var gap_sum := 0.0
		var gap_count := 0
		var seconds := 0.0
		var result := "time"
		while seconds < LIMIT_SECONDS:
			await get_tree().physics_frame
			seconds += 1.0 / 60.0
			world.party_donat.controlled = false
			world.party_opto.controlled = false
			if ui.has_method("_end_scene") and world._scene_playing() and world.fight == "ballroom" and not world._fight_ending:
				ui._end_scene(Callable())
			if OS.has_environment("BALLROOM_DEBUG") and int(seconds * 60.0) % 300 == 0:
				var parts := []
				for body in [world.party_donat, world.party_opto, world.turtles[0] if not world.turtles.is_empty() else null] + world.foes:
					if is_instance_valid(body):
						parts.append("%s %s hp %d vis %s area %s state %s" % [body.name, body.global_position.round(), body.health, body.visible, world.area(body.global_position), str(body.get("state"))])
				print("DBG %.0f s scene %s ending %s held %s | %s" % [seconds, world._scene_playing(), world._fight_ending, str(world.get("_fight_held")), " | ".join(parts)])
			if not world.party_opto.down:
				var near := world.nearest_hostile(world.party_opto.global_position, INF)
				if near != null:
					gap_sum += world.party_opto.global_position.distance_to(near.global_position)
					gap_count += 1
			if raged_at < 0.0 and is_instance_valid(flasta) and flasta.raging:
				raged_at = seconds
			if world.has_flag("ballroom_won"):
				result = "won"
				break
			if world._fight_ending and not world.has_flag("ballroom_won"):
				await get_tree().physics_frame
				if not world.has_flag("ballroom_won"):
					result = "lost"
					break
		var standing := []
		for pair: Array in [["Donat", world.party_donat], ["Opto", world.party_opto]]:
			var body := pair[1] as RaidSoldier
			standing.append("%s %s" % [pair[0], "down" if body.down else "%d/%d" % [body.health, body.max_health]])
		for foe in world.foes:
			if is_instance_valid(foe):
				standing.append("%s %d/%d" % [foe.definition.get("name", foe.enemy_id), maxi(0, foe.health), foe.max_health])
		if result == "won":
			wins += 1
		times.append(snappedf(seconds, 0.1))
		print("round %d: %s after %.1f s; Flasta's second form at %s; %s" % [round + 1, result, seconds, "never" if raged_at < 0.0 else "%.1f s" % raged_at, ", ".join(standing)])
		print("  Opto: %d large rings, %d small rings, %d hits; on average %.0f px from the nearest enemy" % [rings["large"], rings["small"], rings["hits"], gap_sum / maxf(1.0, gap_count)])
		ui.cancel_scene()
	print("SUMMARY Donat, Opto and Pumpoo won %d of %d; seconds %s" % [wins, ROUNDS, str(times)])
	get_tree().quit(0)
