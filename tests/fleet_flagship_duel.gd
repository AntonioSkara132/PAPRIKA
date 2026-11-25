extends Node

## Flagship against flagship: every other ship, the Lasta included, is sunk at
## the start, and the two flagships fight it out on their own.
## godot --headless --path . res://tests/fleet_flagship_duel.tscn [-- runs]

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
	var wins := {"Breecia": 0, "Republic": 0, "neither": 0}
	for run in runs:
		var battle := FleetBattle.new()
		layer.add_child(battle)
		battle.set_process(false)
		battle.autopilot = true
		battle.lasta_sinking_ends = false
		battle.rng.seed = 700 + run
		for unit in battle.units:
			if not battle.flagships.has(unit) and unit.alive():
				unit.ship.hull = 0
				battle._sink(unit)
		for flagship in battle.flagships:
			flagship.hangar = 0
		var seconds := 0.0
		while battle.state == "fight" and seconds < LONGEST:
			battle.step(STEP)
			seconds += STEP
		var b: int = battle.flagships[0].ship.hull
		var r: int = battle.flagships[1].ship.hull
		var winner := "Breecia" if battle.state == "won" else ("Republic" if battle.state == "lost" else "neither")
		wins[winner] += 1
		print("duel %d: %s after %d s, hull left Breecia %d/%d Republic %d/%d" % [run, winner, int(seconds),
			maxi(b, 0), battle.flagships[0].ship.max_hull, maxi(r, 0), battle.flagships[1].ship.max_hull])
		print("   damage: %s" % battle.damage_done)
		battle.free()
	print("== Breecia %d, Republic %d, neither %d of %d" % [wins["Breecia"], wins["Republic"], wins["neither"], runs])
	get_tree().quit()
