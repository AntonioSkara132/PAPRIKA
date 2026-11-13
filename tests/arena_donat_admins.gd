extends Node

## Donat (the companion) against Zvonko, Mladen and both Admins together in the
## hacker arena, ROUNDS fights each, sides swapped every other round. Prints
## each result and a summary. Run headless with an isolated XDG_DATA_HOME.

const ROUNDS := 8
const SPEED := 4.0
const MATCHES := [[["donat"], ["zvonko"]], [["donat"], ["mladen"]], [["donat"], ["zvonko", "mladen"]]]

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
	var lines := []
	for pair: Array in MATCHES:
		var wins := 0
		var times := []
		for round in ROUNDS:
			arena.start_fight(pair[0], pair[1], round, arena.limit_for(pair[0], pair[1]))
			var result: Dictionary = await arena.fight_finished
			if result["winner"] == "a":
				wins += 1
			times.append(result["seconds"])
			print("%s vs %s round %d: winner %s after %.1f s; Donat side health %.2f, other side %.2f" % [result["a"], result["b"], round + 1, result["winner"], result["seconds"], result["a_health"], result["b_health"]])
		lines.append("%s vs %s: Donat won %d of %d; seconds %s" % ["+".join(pair[0]), "+".join(pair[1]), wins, ROUNDS, str(times)])
	for line: String in lines:
		print("SUMMARY ", line)
	get_tree().quit(0)
