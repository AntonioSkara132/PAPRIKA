extends Node

## Who wins the fleet battle, from whole battles the ships fight alone:
## - "fleets": the Lasta is sunk at the start, so only the two fleets fight;
## - "lasta": the Lasta flies on autopilot and can sink; the battle goes on
##   after she does.
## godot --headless --path . res://tests/fleet_battle_balance.tscn [-- runs]

const STEP := 1.0 / 30.0
const LONGEST := 900.0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	var runs := 10
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		runs = int(arguments[0])
	var layer := CanvasLayer.new()
	add_child(layer)
	for mode in ["fleets", "lasta"]:
		var tally := {"won": 0, "lost": 0, "fight": 0}
		var lasta_sank := 0
		var total_seconds := 0.0
		for run in runs:
			var battle := FleetBattle.new()
			layer.add_child(battle)
			battle.set_process(false)
			battle.autopilot = true
			battle.lasta_sinking_ends = false
			battle.rng.seed = 500 + run
			if mode == "fleets":
				battle.player.ship.hull = 0
				battle._sink(battle.player)
			var seconds := 0.0
			var sank_at := -1.0
			while battle.state == "fight" and seconds < LONGEST:
				battle.step(STEP)
				seconds += STEP
				if mode == "lasta" and sank_at < 0.0 and not battle.player.alive():
					sank_at = seconds
			if sank_at >= 0.0:
				lasta_sank += 1
			var result: String = battle.state if tally.has(battle.state) else "fight"
			tally[result] += 1
			total_seconds += seconds
			print("%s %d: %s after %d s, ships left Breecia %d Republic %d%s" % [mode, run, battle.state, int(seconds),
				battle.fleet_count(0), battle.fleet_count(1), (", the Lasta sank at %d s" % int(sank_at)) if sank_at >= 0.0 else ""])
			battle.free()
		print("== %s: Breecia won %d, Republic won %d, unfinished %d of %d; average %d s%s" % [mode, tally["won"], tally["lost"], tally["fight"], runs,
			int(total_seconds / runs), (", the Lasta sank in %d" % lasta_sank) if mode == "lasta" else ""])
	get_tree().quit()
