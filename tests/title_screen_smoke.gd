extends SceneTree
## Start screen: menu, the save list, the wiki pages, then loading a save and a new game.

var failures := 0
var passes := 0

func _check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		print("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var gs = root.get_node("GameState")
	gs.start_new_game()
	gs.current_planet = "brudet"
	gs.save_game(false)
	var copy := FileAccess.open("user://paprika_save.test_copy.json", FileAccess.WRITE)
	# A copy of a real save made on Smokva (the user's smokva_first save).
	copy.store_string(FileAccess.get_file_as_string("res://tests/fixtures_title_smokva.json"))
	copy.close()
	var title_script = load("res://scripts/ui/title_screen.gd")
	var saves: Array = title_script.save_files()
	_check(saves.size() >= 2, "two saves listed, got %d" % saves.size())
	var labels := saves.map(func(s): return s["label"])
	_check(labels.has("Quick save (F5)") and labels.has("test copy"), "save labels %s" % [labels])

	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game
	for location in game.WORLD_SCRIPTS:
		var stream := load("res://assets/music/%s.ogg" % location) as AudioStreamOggVorbis
		_check(stream != null and stream.loop and stream.get_length() > 20, "loop for %s" % location)
	await _frames(2)
	_check(game.get("world") != null, "tests that add main.tscn themselves skip the start screen")
	game.queue_free()
	await _frames(2)

	var title = title_script.new()
	root.add_child(title)
	await _frames(3)
	_check(title.slides.size() == 10, "ten background pictures, got %d" % title.slides.size())
	_check(not (title.menu.get_node("LoadGameButton") as Button).disabled, "Load enabled")
	var audio = root.get_node("GameAudio")
	title.menu.get_node("OptionsButton").pressed.emit()
	title.page_content.get_node("MusicToggle").pressed.emit()
	_check(audio.muted("Music") and not audio.muted("Sound effects"), "only music muted")
	title.page_content.get_node("SoundeffectsToggle").pressed.emit()
	var settings := ConfigFile.new()
	_check(settings.load("user://audio.cfg") == OK and settings.get_value("mute", "Music") and settings.get_value("mute", "Sound_effects"), "both mute settings saved")
	var voices: int = audio.get_child_count()
	audio.hurt("zombie", false)
	_check(audio.get_child_count() == voices, "muted effects stay silent")
	title._show_saves()
	await _frames(1)
	var save_buttons: Array = title.page_content.get_children().filter(func(c): return c is Button and c.has_meta("save_path"))
	_check(save_buttons.size() == saves.size(), "one button per save")
	title._show_wiki()
	title._show_planets()
	await _frames(1)
	_check(title.planet_map.visible and not title.page.visible, "planet map open")
	_check(title.planet_map.selected_id == "paprika", "map selects Paprika")
	title._show_people()
	await _frames(1)
	_check(title.page.visible and title.page_title.text == "People & Creatures", "people page")
	title._show_category("Allies")
	await _frames(1)
	var entry_buttons: Array = title.page_content.get_children().filter(func(c): return c is Button)
	_check(entry_buttons.size() > 2, "allies listed")
	(entry_buttons[0] as Button).pressed.emit()
	await _frames(1)
	var people: Array = title.page_content.get_children().filter(func(c): return c is Button)
	(people[0] as Button).pressed.emit()
	await _frames(1)
	_check(title.page_content.get_children().any(func(c): return c is Label and String(c.text).begins_with("Found in:")), "person page shows Found in")
	for i in 120:
		await process_frame
	title._next_slide()
	await _frames(1)
	_check(title.slide_index == 1, "slideshow advances")
	title.queue_free()
	await _frames(1)

	# Loading a save from the list opens its world.
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _frames(2)
	game.world.queue_free()
	game.world = null
	game._start_game("user://paprika_save.test_copy.json")
	await _frames(3)
	_check(gs.current_planet == "smokva", "save copy loads Smokva, got %s" % gs.current_planet)
	_check(String(game.world.name) == "SmokvaWorld", "Smokva world, got %s" % game.world.name)
	# Esc's pause menu goes back to the title screen after a second press.
	game._set_paused(true)
	await _frames(2)
	_check(paused and game.pause_menu != null, "Esc pauses and opens the pause menu")
	var music_button: Button = game.pause_menu.find_child("MusicToggle", true, false)
	var effects_button: Button = game.pause_menu.find_child("SoundeffectsToggle", true, false)
	_check(music_button.text == "Music: Off" and effects_button.text == "Sound effects: Off", "pause shows the saved choices")
	effects_button.pressed.emit()
	_check(not audio.muted("Sound effects") and audio.muted("Music"), "only effects restored")
	music_button.pressed.emit()
	_check(not audio.muted("Music") and game.music.bus == "Music", "music restored in pause menu")
	var to_title: Button = game.pause_menu.title_button
	to_title.pressed.emit()
	await _frames(1)
	_check(game.pause_menu != null and game.pause_menu.warning.visible, "first press only asks to confirm")
	to_title.pressed.emit()
	await _frames(3)
	_check(not paused and game.world == null and game.game_ui == null, "game left, not paused")
	_check(game.title_screen != null and game.title_screen.is_inside_tree(), "title screen shown again")
	_check(game.music != null and game.music.playing and game.music.stream.resource_path.ends_with("/title.ogg") and game.music.stream.loop, "title theme loops on return")
	game._leave_title("")
	await _frames(3)
	_check(game.music != null and game.music.stream.resource_path.ends_with("/paprika.ogg"), "village theme replaces title music")
	_check(String(game.world.name) == "PaprikaWorld" and game.game_ui != null, "new game after returning")
	game._set_paused(true)
	await _frames(1)
	game.pause_menu.resume_requested.emit()
	await _frames(2)
	_check(not paused and game.pause_menu == null, "Resume closes the menu")
	var zombie = load("res://scripts/actors/enemy.gd").new()
	zombie.configure("zombie", "res://assets/art/zombie.png", Vector2.ZERO, "sound_test")
	game.add_child(zombie)
	zombie.take_damage(2)
	var reaction: AudioStreamPlayer = audio.get_child(-1)
	_check(reaction.bus == "Sound effects" and reaction.playing and reaction.stream.resource_path.contains("/zombie_"), "zombie groans on damage")
	zombie.take_damage(999)
	_check(audio.get_children().any(func(sound): return sound.playing and sound.stream.resource_path.ends_with("/zombie_down.wav")), "final blow uses longer groan")
	await _frames(48)
	_check(game.get_children().filter(func(node): return node is AudioStreamPlayer).size() == 1, "old tracks finish fading")
	# The arena from the menu and back, with a fight in between.
	var save_before := FileAccess.get_file_as_string(gs.SAVE_PATH)
	game.queue_free()
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(6)
	game = current_scene
	var arena_button := game.title_screen.menu.get_node("ArenaButton") as Button
	var last := game.title_screen.menu.get_child(-1) as Button
	_check(last.get_global_rect().end.y <= 356.0, "the whole menu fits the screen")
	arena_button.pressed.emit()
	await _frames(6)
	var arena: Node = current_scene
	_check(arena.name == "HackerArena" and arena._picker.visible, "Arena opens the picker")
	arena.start_from_picker()
	await _frames(30)
	_check(arena.running and not paused, "a fight starts")
	Engine.time_scale = 4.0
	arena._show_picker(true)
	var q := InputEventKey.new()
	q.keycode = KEY_Q
	q.pressed = true
	root.push_input(q)
	await _frames(6)
	game = current_scene
	_check(game.name == "Paprika" and game.title_screen != null and not paused and Engine.time_scale == 1.0, "Q comes back to the title screen")
	_check(FileAccess.get_file_as_string(gs.SAVE_PATH) == save_before, "the arena leaves the save alone")
	game.title_screen.new_game_requested.emit()
	await _frames(4)
	_check(String(game.world.name) == "PaprikaWorld" and gs.max_health == GameData.STARTING_MAX_HEALTH and gs.defeated_persistent_enemies.is_empty(), "a new game starts clean after the arena")
	game.queue_free()
	# Let the audio mixer release active clips before the test quits.
	for sound in audio.get_children():
		sound.queue_free()
	var release_at := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < release_at:
		await process_frame
	await _frames(5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://paprika_save.test_copy.json"))
	print("title_screen_smoke: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
