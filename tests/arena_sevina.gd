extends Node

## Sevina (SevinaBoss) in the hacker arena: a few real fights, and which of her moves
## came up. SEVINA_FOES (comma-separated ids, + for a team) and SEVINA_ROUNDS replace the defaults.
## Run with --fixed-fps 60 and an isolated XDG_DATA_HOME. SEVINA_SHOTS=dir saves pictures.

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena: Node2D = (load("res://scenes/hacker_arena.tscn") as PackedScene).instantiate()
	arena.interactive = false
	add_child(arena)
	await get_tree().physics_frame
	var foes := "donat,opto:cruiser,mc:iron_sword:cruiser,cena" if OS.get_environment("SEVINA_FOES").is_empty() else OS.get_environment("SEVINA_FOES")
	var rounds := maxi(2, int(OS.get_environment("SEVINA_ROUNDS")))
	var shots := OS.get_environment("SEVINA_SHOTS")
	if not shots.is_empty():
		arena.world.add_camera()
	for foe: String in foes.split(","):
		var wins := 0
		for round in rounds:
			var side := Array(foe.split("+"))
			arena.start_fight(["sevina"], side, round, arena.limit_for(["sevina"], side))
			var sevina: SevinaBoss
			for entry in arena.world.teams.fighters:
				if entry["node"] is SevinaBoss:
					sevina = entry["node"]
			var moves := {}
			var watch := func() -> void:
				if is_instance_valid(sevina):
					if not moves.has(sevina.move) and not shots.is_empty() and sevina.move in ["phalanx", "camera", "field", "vault", "thrust", "throw"]:
						get_tree().create_timer(0.2 if sevina.move in ["thrust", "throw"] else 0.7).timeout.connect(_shot.bind("%s/sevina_%s.png" % [shots, sevina.move]))
					moves[sevina.move] = int(moves.get(sevina.move, 0)) + (1 if sevina._elapsed < 0.017 else 0)
			get_tree().physics_frame.connect(watch)
			var result: Dictionary = await arena.fight_finished
			get_tree().physics_frame.disconnect(watch)
			wins += 1 if result["winner"] == "a" else 0
			print("  round %d: %s  health Sevina/foe %.2f/%.2f in %.0f s  %s" % [round, result["winner"], result["a_health"], result["b_health"], result["seconds"], moves])
		print("Sevina vs %s: won %d of %d" % [foe, wins, rounds])
	get_tree().quit()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
