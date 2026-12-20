extends Node

## Štipki (the storm's stats, storm_stipki) against level 12 to 15 fighters in
## the hacker arena, ROUNDS fights each, sides swapped every other round. He is
## a support fighter: he should beat level 12, hold even with level 13, and may
## lose to level 14. He gets one Glitching I/II power at most; the environment
## variable STIPKI_VARIANT picks a change to his stats (VARIANTS: "none" is
## Štipki as in the game, with the burst), set on each Štipki as the fight starts. Prints each result and a summary. Run
## headless with an isolated XDG_DATA_HOME.

const ROUNDS := 3
const VARIANTS := {
	"none": {},
	"no_burst": {"burst_every": 0},
	"pierce": {"burst_every": 0, "pierce": true},
}
const SPEED := 4.0
const FOES := ["sandro", "fidger", "sleeper", "dvornik_plain", "burrow", "pjeskers", "flaps", "cena", "flasta", "pumpoo", "donat_duel"]

var arena: Node2D

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	arena = (load("res://scenes/hacker_arena.tscn") as PackedScene).instantiate()
	arena.interactive = false
	add_child(arena)
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(60.0 * SPEED)
	Engine.max_physics_steps_per_frame = int(60.0 * SPEED)
	await get_tree().physics_frame
	var variant := OS.get_environment("STIPKI_VARIANT")
	if not VARIANTS.has(variant):
		variant = "none"
	# STIPKI_FOES (comma-separated ids) and STIPKI_ROUNDS replace FOES and ROUNDS.
	var foes: Array = FOES
	if not OS.get_environment("STIPKI_FOES").is_empty():
		foes = Array(OS.get_environment("STIPKI_FOES").split(","))
	var rounds := ROUNDS
	if not OS.get_environment("STIPKI_ROUNDS").is_empty():
		rounds = int(OS.get_environment("STIPKI_ROUNDS"))
	var lines := []
	for foe: String in foes:
		var wins := 0
		var times := []
		var left := []
		for round in rounds:
			arena.start_fight(["stipki"], [foe], round, arena.limit_for(["stipki"], [foe]))
			for entry in arena.world.teams.fighters:
				if entry["node"] is KudStipki:
					(entry["node"] as KudStipki).definition.merge(VARIANTS[variant], true)
			var result: Dictionary = await arena.fight_finished
			if result["winner"] == "a":
				wins += 1
			times.append(snappedf(float(result["seconds"]), 0.1))
			left.append("%.2f/%.2f" % [result["a_health"], result["b_health"]])
		lines.append("[" + variant + "] Štipki vs %s (Lv%d): won %d of %d; seconds %s; health left Štipki/foe %s" % [foe, ArenaRoster.level_of(foe), wins, rounds, str(times), " ".join(left)])
		print(lines[-1])
	for line: String in lines:
		print("SUMMARY ", line)
	get_tree().quit(0)
