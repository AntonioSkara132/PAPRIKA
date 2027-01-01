extends Node
func _ready():
	var home := OS.get_environment("XDG_DATA_HOME")
	if home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(home + "/"):
		get_tree().quit(1)
		return
	get_tree().create_timer(30).timeout.connect(func() -> void: get_tree().quit(1))
	var game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	GameState.gold = 77
	GameState.save_game(false)
	game.return_to_title()
	await get_tree().process_frame
	game.title_screen._show_saves()
	for b in game.title_screen.page_content.get_children():
		if b is Button and b.text.begins_with("Ambar End"):
			print(b.text)
			b.pressed.emit()
			break
	for i in 12:await get_tree().process_frame
	assert(game.world.name == "AmbarWorld" and game.game_ui.scene_playing())
	assert(GameState.equipment.armor == "iron_armor" and GameState.equipment.weapon == "iron_spear")
	assert(GameState.gold == 300 and GameState.inventory.stew == 3 and GameState.inventory.berry_pie == 3)
	print(game.game_ui._scene_lines[0].text)
	for i in 3:
		game.game_ui.advance_scene()
		await get_tree().process_frame
	for i in 12:await get_tree().process_frame
	assert(int(JSON.parse_string(FileAccess.get_file_as_string(TitleScreen.BEFORE_AMBAR)).gold) == 77)
	print(game.world.name)
	assert(game.world.name == "FlashbackWorld" and game.game_ui.scene_playing())
	print(game.game_ui._scene_lines[0].text)
	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()
