extends Node
## Screenshots of Dijkhaven for checking the art (not a test): user://shot_dijk_*.png, then quits.
func _ready() -> void:
	var play: Node = (load("res://tools/godot/play_dijkhaven.tscn") as PackedScene).instantiate()
	add_child(play)
	for i in 20:
		await get_tree().process_frame
	var game: Node = play.get_child(0)
	var ui: GameUI = game.game_ui
	ui._end_scene(Callable())
	var world := game.world as DijkhavenWorld
	world.set_flag(DijkhavenWorld.GATE_FLAG)
	for at: String in ["dijk_mc_at", "dijk_kroon_at", "dijk_fountain_at", "dijk_forge_at", "dijk_carry_4_at", "inn_mc_at"]:
		ui.cancel_scene()
		world._use_area(at.get_slice("_", 0))
		world.move_player(world.marker(at))
		for i in 60:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("user://shot_%s.png" % at)
	get_tree().quit()
