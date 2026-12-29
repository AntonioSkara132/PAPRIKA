extends Node
## The save that comes with the phone version: it is in the Load Game list, loads at the start of
## Touch, and the player's own quick save is kept. Run with `-- --touch` and its own XDG_DATA_HOME.

const PhoneSaves := preload("res://scripts/ui/phone_saves.gd")
var checks := 0
var failures := 0

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func _ready() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		push_error("phone_saves_smoke needs its own save directory.")
		get_tree().quit(1)
		return
	GameState.start_new_game()
	GameState.gold = 77
	GameState.save_game(false)
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	game.world.queue_free()
	game.world = null
	game.game_ui.queue_free()
	game.game_ui = null
	game._show_title_screen()
	var title: TitleScreen = game.title_screen
	await get_tree().process_frame
	title._show_saves()
	var button: Button = null
	for child in title.page_content.get_children():
		if child is Button and child.get_meta("save_path", "") == PhoneSaves.INSTALLED:
			button = child
	_check(button != null and button.text.begins_with("Start of Touch"), "the save is in the list")
	button.pressed.emit()
	for i in 20:
		await get_tree().process_frame
	_check(game.world is TouchWorld and game.world.area == "touch", "it opens on Touch")
	var touch: TouchWorld = game.world
	_check(touch.with_opto() and touch.party_donat.visible and not touch.has_flag(TouchWorld.LANDED_FLAG) or game.game_ui.scene_playing(), "at the landing, with Opto and Donat")
	_check(GameState.health == 150 and GameState.max_health == 150 and GameState.gold == 3000, "150 health and 3000 gold")
	_check(touch.party_opto.health == touch.party_opto.max_health and touch.party_donat.health == touch.party_donat.max_health, "Opto %d of %d and Donat %d of %d" % [touch.party_opto.health, touch.party_opto.max_health, touch.party_donat.health, touch.party_donat.max_health])
	_check(GameState.knows_glitch_move("ground_wall") and not GameState.knows_davor_cut(), "the MC's Ground Wall; the Cut is still to be learned")
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(PhoneSaves.KEPT))
	_check(kept is Dictionary and int(kept["gold"]) == 77, "the old quick save is kept")
	GameState.save_game(false)
	PhoneSaves.keep_progress(PhoneSaves.INSTALLED)
	_check(int(JSON.parse_string(FileAccess.get_file_as_string(PhoneSaves.KEPT))["gold"]) == 77, "and not replaced the second time")
	print("scene playing %s at %s" % [game.game_ui.scene_playing(), touch.player.global_position])
	print("phone_saves_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
