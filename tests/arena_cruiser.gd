extends Node

## The cruiser Opto (ArenaOptoAi) and the cruiser MC (ArenaMcGroundAi) in the hacker
## arena, against the same opponents as their older versions. Prints wins, the
## health left, and how often each power was used.
## CRUISER_A: comma-separated ids to try (default: the new and old Opto and MC).
## CRUISER_FOES, CRUISER_ROUNDS: opponents and fights against each.
## CRUISER_SKIP: powers the two AIs leave out, to see what each one is worth.
## Run headless with --fixed-fps 60 and an isolated XDG_DATA_HOME.

const FIGHTERS := ["opto:cruiser", "opto:storm", "mc:iron_spear:cruiser", "mc:iron_spear:breecia"]
const FOES := ["donat", "stipki", "cena", "flasta"]
const ROUNDS := 4

var arena: Node2D

func _ready() -> void:
	call_deferred("_run")

func _list(key: String, fallback: Array) -> Array:
	var text := OS.get_environment(key)
	return fallback if text.is_empty() else Array(text.split(","))

func _run() -> void:
	arena = (load("res://scenes/hacker_arena.tscn") as PackedScene).instantiate()
	arena.interactive = false
	add_child(arena)
	await get_tree().physics_frame
	ArenaOptoAi.skip = _list("CRUISER_SKIP", [])
	ArenaMcGroundAi.skip = ArenaOptoAi.skip
	var rounds := int(_list("CRUISER_ROUNDS", [ROUNDS])[0])
	for id: String in _list("CRUISER_A", FIGHTERS):
		var total := 0
		var used := {}
		var lines := []
		var foes := _list("CRUISER_FOES", FOES)
		for foe: String in foes:
			var wins := 0
			var mine := 0.0
			var theirs := 0.0
			var seconds := 0.0
			for round in rounds:
				var side_a := Array(id.split("+"))
				var side_b := Array(foe.split("+"))
				arena.start_fight(side_a, side_b, round, arena.limit_for(side_a, side_b))
				var counts := [arena.world.mc_ai.get("used")]
				for entry in arena.world.teams.fighters:
					if entry["node"] is OptoFighter and entry["node"].brain != null:
						counts.append(entry["node"].brain.used)
				var result: Dictionary = await arena.fight_finished
				wins += int(result["winner"] == "a")
				mine += float(result["a_health"]) / rounds
				theirs += float(result["b_health"]) / rounds
				seconds += float(result["seconds"]) / rounds
				for count in counts:
					if count != null:
						for key: String in count:
							used[key] = int(used.get(key, 0)) + int(count[key])
			total += wins
			lines.append("%s %d/%d (%.2f/%.2f, %.0f s)" % [foe, wins, rounds, mine, theirs, seconds])
		print("RESULT %s skip=%s: %d of %d | %s | %s" % [id, ArenaOptoAi.skip, total, rounds * foes.size(), "; ".join(lines), used])
	get_tree().quit(0)
