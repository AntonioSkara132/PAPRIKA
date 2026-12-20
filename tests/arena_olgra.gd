extends Node

## Olgra (OlgraFighter, her AI using her powers) in the hacker arena: a few fights to
## see her AI use Counter, Chat Overflow and Double Repeat, not to tune her.
## OLGRA_FOES (comma-separated ids) and OLGRA_ROUNDS replace FOES and ROUNDS.
## Run headless with --fixed-fps 60 and an isolated XDG_DATA_HOME.

const ROUNDS := 2
const FOES := ["stipki", "donat", "cena", "flasta"]

var arena: Node2D

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	arena = (load("res://scenes/hacker_arena.tscn") as PackedScene).instantiate()
	arena.interactive = false
	add_child(arena)
	await get_tree().physics_frame
	var foes: Array = FOES
	if not OS.get_environment("OLGRA_FOES").is_empty():
		foes = Array(OS.get_environment("OLGRA_FOES").split(","))
	var rounds := ROUNDS
	if not OS.get_environment("OLGRA_ROUNDS").is_empty():
		rounds = int(OS.get_environment("OLGRA_ROUNDS"))
	var used := {"counters": 0, "wasted": 0, "floods": 0, "broken": 0, "repeats": 0}
	for foe: String in foes:
		var wins := 0
		var left := []
		for round in rounds:
			arena.start_fight(["olgra"], [foe], round, arena.limit_for(["olgra"], [foe]))
			var olgra: OlgraFighter
			for entry in arena.world.teams.fighters:
				if entry["node"] is OlgraFighter:
					olgra = entry["node"]
			var counts := {}
			var watch := func() -> void:
				if is_instance_valid(olgra):
					counts.merge({"counters": olgra.counters, "wasted": olgra.counters_wasted, "floods": olgra.chat_floods, "broken": olgra.chat_broken, "repeats": olgra.repeats}, true)
			get_tree().physics_frame.connect(watch)
			var result: Dictionary = await arena.fight_finished
			get_tree().physics_frame.disconnect(watch)
			if result["winner"] == "a":
				wins += 1
			left.append("%.2f/%.2f in %.0f s" % [result["a_health"], result["b_health"], result["seconds"]])
			for key: String in counts:
				used[key] += int(counts[key])
		print("  powers so far: ", used)
		print("Olgra vs %s (Lv%d): won %d of %d; health left Olgra/foe %s" % [foe, ArenaRoster.level_of(foe), wins, rounds, ", ".join(left)])
	print("Olgra's powers over all fights: ", used)
	get_tree().quit(0)
