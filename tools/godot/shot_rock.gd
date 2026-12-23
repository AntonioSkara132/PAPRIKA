extends Node
## Screenshots of the rock's memorial for checking the art (not a test): opens the rock from the
## landing like play_krizmani, skips the landing's lines, and saves the view over the Senate's
## Way and the plaza to user://shot_rock_*.png, then quits.
func _ready() -> void:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	for id in [CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + String(id))
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "krizmani_rock")
	for i in 20:
		await get_tree().process_frame
	var ui: GameUI = game.game_ui
	for i in 6:
		if ui.scene_playing():
			ui._end_scene(Callable())
		await get_tree().process_frame
	var world := game.world as KrizmaniRockWorld
	for at: String in ["rock_look_krizman_at", "rock_seat_opto_at"]:
		world.move_player(world.marker(at))
		for i in 40:
			await get_tree().process_frame
		var image := get_viewport().get_texture().get_image()
		image.save_png("user://shot_rock_%s.png" % at)
	world.camp()
	for i in 90:
		await get_tree().process_frame
	ui._end_scene(Callable())
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://shot_rock_ambush.png")
	get_tree().quit()
