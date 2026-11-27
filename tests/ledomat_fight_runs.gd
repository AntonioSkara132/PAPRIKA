extends "res://tests/ledomat_smoke.gd"

## Runs the fight on the ice RUNS times with Donat's own AI and prints each
## result and the totals, for tuning LedomatWorld.DONAT_HEALTH. The AI does not
## step aside from the cuffs or break the chain, so a player does better.
## Run with an isolated XDG_DATA_HOME and --fixed-fps 60.

const RUNS := 12

func _run() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		get_tree().quit(2)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await frames(2)
	ui = game.game_ui
	for flag in [GameState.LEDOMAT_UNLOCK_FLAG, "ledomat_arrived", "ledomat_inn_asked", "ledomat_deal", "ledomat_ambush"]:
		if not GameState.defeated_persistent_enemies.has(flag): GameState.defeated_persistent_enemies.append(flag)
	game._on_story_travel_requested("ledomat")
	await frames(4)
	world = game.world as LedomatWorld
	var wins := 0
	var health_left := 0
	var seconds := 0.0
	for i in RUNS:
		drop_scene()
		var r := await ai_fight(240.0)
		drop_scene()
		if r["won"]:
			wins += 1
			health_left += int(r["health"])
		seconds += float(r["seconds"])
	print("Ledomat fight: %d of %d won, %d health left on average in a win, %.0f s on average" % [wins, RUNS, health_left / maxi(1, wins), seconds / RUNS])
	get_tree().quit(0)
