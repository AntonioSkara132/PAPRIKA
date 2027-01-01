extends Node2D

const WORLD_SCRIPTS := {
	"paprika": "res://scripts/world/game_world.gd",
	"brudet": "res://scripts/world/brudet_world.gd",
	"station": "res://scripts/world/station_world.gd",
	"station_barracks": "res://scripts/world/station_barracks_world.gd",
	"artichoke": "res://scripts/world/artichoke_world.gd",
	"pomidor": "res://scripts/world/pomidor_world.gd",
	"chvarak": "res://scripts/world/chvarak_world.gd",
	"engineeria": "res://scripts/world/engineeria_world.gd",
	"skoljka": "res://scripts/world/skoljka_world.gd",
	"iskra": "res://scripts/world/iskra_world.gd",
	"otpornik": "res://scripts/world/otpornik_world.gd",
	"rock": "res://scripts/world/space_rock_world.gd",
	"smokva": "res://scripts/world/smokva_world.gd",
	"bavarin": "res://scripts/world/bavarin_world.gd",
	"skamp": "res://scripts/world/skamp_world.gd",
	"ambar": "res://scripts/world/ambar_world.gd",
	"flashback": "res://scripts/world/flashback_world.gd",
	"lasta_flight": "res://scripts/world/lasta_flight_world.gd",
	"flagship": "res://scripts/world/flagship_world.gd",
	"coyote_raid": "res://scripts/world/coyote_raid_world.gd",
	"krizmani_rock": "res://scripts/world/krizmani_rock_world.gd",
	"dijkhaven": "res://scripts/world/dijkhaven_world.gd",
	"touch": "res://scripts/world/touch_world.gd",
	"oliver": "res://scripts/world/oliver_world.gd",
	"phoenix": "res://scripts/world/phoenix_world.gd",
	"rock77": "res://scripts/world/rock77_world.gd",
	"transfer_station": "res://scripts/world/transfer_station_world.gd",
	"ledomat": "res://scripts/world/ledomat_world.gd",
	"skrapa": "res://scripts/world/skrapa_world.gd",
	"kalafat": "res://scripts/world/kalafat_world.gd",
}
const DEBUG_GOLD_AMOUNT := 100_000
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const MobileCameraZoom := preload("res://scripts/ui/mobile_camera_zoom.gd")

var world: Node
var game_ui: CanvasLayer
var title_screen: TitleScreen
var pause_menu: PauseMenu
var _world_planet := ""
var _world_area := "exterior"

var _location := ""
var _playing_theme := ""
var music: AudioStreamPlayer

func _theme() -> String:
	if title_screen != null:
		return "title"
	if world == null:
		return ""
	if world is DijkhavenWorld:
		if (world as DijkhavenWorld).heemob.plays_song():
			return "heemob"
		if (world as DijkhavenWorld).area == "stage":
			return ""
		var gifts := (world as DijkhavenWorld).presents
		if gifts.night():
			return "masnica" if gifts.in_room() and not gifts.done() else ""
	if world is SmokvaWorld:
		var ship_area := (world as SmokvaWorld).area()
		if ship_area.begins_with("kz_"):
			return "flagship"
		if ship_area in ["flight", "lower", "deck", "board"]:
			return "lasta_flight"
	if _location == "oliver":
		return "" if world.area == "wreck" else "engineeria"
	return _location

func _process(_delta: float) -> void:
	var theme := _theme()
	if theme == _playing_theme:
		return
	_playing_theme = theme
	if music != null:
		var fade := music.create_tween()
		fade.tween_property(music, "volume_linear", 0.0, 0.65)
		fade.tween_callback(music.queue_free)
		music = null
	if not theme.is_empty():
		music = AudioStreamPlayer.new()
		music.stream = load("res://assets/music/%s.ogg" % theme)
		music.bus = GameAudio.MUSIC
		music.volume_db = -14.0
		add_child(music)
		music.play()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("main_game")
	_ensure_input_actions()
	if TouchControls.wanted():
		var touch := TouchControls.new()
		touch.name = "TouchControls"
		add_child(touch)
	if MobileCameraZoom.wanted():
		var zoom := MobileCameraZoom.new()
		zoom.name = "MobileCameraZoom"
		add_child(zoom)
	# Phones: the StartupReport loading text goes once Main is up.
	var startup := get_node_or_null("/root/StartupReport")
	if startup != null and not startup.is_queued_for_deletion() and not startup.finished:
		startup.finish()
	# The start screen shows when the game is run as the main scene. Tests that
	# instantiate main.tscn themselves, and `-- --skip-title`, go straight in.
	# `-- --continue` opens the quick save (F5) straight away.
	if get_tree().current_scene == self and OS.get_cmdline_user_args().has("--continue"):
		_start_game(GameState.SAVE_PATH)
		return
	if get_tree().current_scene == self and not OS.get_cmdline_user_args().has("--skip-title"):
		_show_title_screen()
		return
	_start_game()

func _show_title_screen() -> void:
	title_screen = TitleScreen.new()
	title_screen.name = "TitleScreen"
	add_child(title_screen)
	title_screen.new_game_requested.connect(func() -> void: _leave_title(""))
	title_screen.load_requested.connect(_leave_title)
	# The arena is a scene of its own; Q in its picker comes back (HackerArena.leave).
	title_screen.arena_requested.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/hacker_arena.tscn"))

func _leave_title(save_path: String) -> void:
	title_screen.queue_free()
	title_screen = null
	_start_game(save_path)

## Starts a new game, or the save at `save_path`.
func _start_game(save_path: String = "") -> void:
	GameState.start_new_game()
	if not GameState.player_defeated.is_connected(_on_player_defeated):
		GameState.player_defeated.connect(_on_player_defeated)
	var planet := "paprika"
	var area := "exterior"
	if save_path != "" and GameState.load_game(save_path):
		planet = GameState.current_planet
		area = world_area(GameState.current_planet, GameState.current_area)
	if not _switch_world(planet, false, Vector2.ZERO, area):
		return
	# The first world skips apply_loaded_state in _switch_world; a loaded save needs it.
	if save_path != "" and world.has_method("apply_loaded_state"):
		world.apply_loaded_state()
	var ui_script := load("res://scripts/ui/game_ui.gd")
	if ui_script != null:
		game_ui = ui_script.new()
		game_ui.name = "GameUI"
		add_child(game_ui)
		if game_ui.has_signal("travel_requested"):
			game_ui.connect("travel_requested", _on_travel_requested)
		if game_ui.has_signal("station_area_requested"):
			game_ui.connect("station_area_requested", _on_station_area_requested)
		if game_ui.has_signal("station_action_requested"):
			game_ui.connect("station_action_requested", _on_station_action_requested)
		if game_ui.has_signal("world_action_requested"):
			game_ui.connect("world_action_requested", _on_world_action_requested)
	if save_path == "":
		GameState.notify("Welcome to Paprika. Visit the JOBS center to find work.")

func _unhandled_input(event: InputEvent) -> void:
	if game_ui != null and game_ui.has_method("text_prompt_open") and game_ui.call("text_prompt_open"):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and world == null:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_save") and not get_tree().paused and world != null and world.has_method("blocks_saving") and world.blocks_saving():
		GameState.notify("You can't save in a dream.")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_save") and not get_tree().paused:
		if world != null and world.has_method("capture_player_position"):
			world.capture_player_position()
		GameState.remember_player_position(GameState.player_position)
		GameState.save_game()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_load") and not get_tree().paused:
		_load_saved_game()
		get_viewport().set_input_as_handled()
	elif OS.is_debug_build() and event.is_action_pressed("debug_gold") and not get_tree().paused:
		GameState.add_gold(DEBUG_GOLD_AMOUNT)
		GameState.notify("Added %d gold for testing." % DEBUG_GOLD_AMOUNT)
		get_viewport().set_input_as_handled()

func _on_travel_requested(destination: String) -> void:
	if world != null and world.has_method("blocks_saving") and world.blocks_saving():
		GameState.notify("You are dreaming.")
		return
	if not GameState.can_travel(destination):
		return
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	var departure := GameState.player_position
	_close_ui()
	if _switch_world(destination, true, departure):
		if game_ui != null:
			game_ui.refresh_location()
		GameState.notify("Arrived on %s." % destination.capitalize())

## The story moves the player to another planet, such as the diplomatic ship
## going down in Engineeria. No fare and no travel rules apply.
func _on_story_travel_requested(destination: String) -> void:
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	var departure := GameState.player_position
	_close_ui()
	if _switch_world(destination, false, departure, "exterior", false, true) and game_ui != null:
		game_ui.refresh_location()

## Into the Bjelko flashback from Ambar. No travel rules, and
## GameState.current_planet stays "ambar".
func _on_dream() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world("ambar", false, Vector2.ZERO, "dream") and game_ui != null:
		game_ui.refresh_location()

## Boarding the Lasta for a story flight: into her control room
## (LastaFlightWorld). GameState.current_planet stays the planet she leaves:
## "phoenix" on the flight to Kalafat, "kalafat" on the flight back.
func _on_lasta_flight() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "lasta") and game_ui != null:
		game_ui.refresh_location()

func _on_flagship() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "flagship") and game_ui != null:
		game_ui.refresh_location()

func _on_coyote_raid() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "coyote_raid") and game_ui != null:
		game_ui.refresh_location()

func _on_krizmani_rock() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "krizmani_rock") and game_ui != null:
		game_ui.refresh_location()

func _on_dijkhaven() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "dijkhaven") and game_ui != null:
		game_ui.refresh_location()

func _on_oliver() -> void:
	_close_ui()
	world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "oliver"):
		GameState.save_game(false)

func _on_touch() -> void:
	_close_ui()
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	if _switch_world(GameState.current_planet, false, Vector2.ZERO, "touch") and game_ui != null:
		game_ui.refresh_location()

## The world a save of `planet` and `area` opens in. A Phoenix save made
## aboard the Lasta on the flight to Kalafat ("phoenix_kalafat_flight" without
## "phoenix_icevanillas_beaten" or "kalafat_arrived") opens in her control
## room, "lasta"; GameState itself only knows "exterior".
func world_area(planet: String, area: String) -> String:
	if planet == "phoenix" and area == "exterior":
		var flags := GameState.defeated_persistent_enemies
		if flags.has(PhoenixWorld.FLAG_PREFIX + PhoenixCouncil.FLIGHT_FLAG) and not flags.has(PhoenixWorld.FLAG_PREFIX + PhoenixCouncil.ICEVANILLAS_FLAG) and not flags.has(PhoenixCouncil.KALAFAT_ARRIVED):
			return "lasta"
		# Won the fleet battle, the boarding not over: Sevina's flagship.
		if flags.has(PhoenixWorld.FLAG_PREFIX + PhoenixFleetHome.WON_FLAG) and not flags.has(PhoenixWorld.FLAG_PREFIX + FlagshipWorld.DONE_FLAG):
			return "flagship"
		# On the way home through the Republic, the Coyotes not yet beaten.
		if flags.has(PhoenixWorld.FLAG_PREFIX + CoyoteRaidWorld.JOURNEY_FLAG) and not flags.has(PhoenixWorld.FLAG_PREFIX + CoyoteRaidWorld.DONE_FLAG):
			return "coyote_raid"
		if flags.has(PhoenixWorld.FLAG_PREFIX + TouchWorld.OLIVER_FLAG):
			return "oliver"
		# Landed from the stolen escort: Touch.
		if flags.has(PhoenixWorld.FLAG_PREFIX + TouchWorld.JOURNEY_FLAG):
			return "touch"
		# Flown on from the rock: Dijkhaven, and everything after it up to HeeMob.
		if flags.has(PhoenixWorld.FLAG_PREFIX + KrizmaniRockWorld.FLOWN_FLAG):
			return "dijkhaven"
		# The Coyotes beaten: the rock the Lasta put down on, and the Krizmani.
		if flags.has(PhoenixWorld.FLAG_PREFIX + CoyoteRaidWorld.JOURNEY_FLAG) and flags.has(PhoenixWorld.FLAG_PREFIX + CoyoteRaidWorld.DONE_FLAG):
			return "krizmani_rock"
	return area

func _on_station_area_requested(area: String) -> void:
	if GameState.current_planet != "station" or area == GameState.current_area or area not in ["exterior", "barracks"]:
		return
	if world != null and world.has_method("capture_player_position"):
		world.capture_player_position()
	var departure := GameState.player_position
	_close_ui()
	if _switch_world("station", false, departure, area, true) and game_ui != null:
		game_ui.refresh_location()

func _on_station_action_requested(action: String) -> void:
	_close_ui()
	if GameState.current_planet == "station" and world != null and world.has_method("handle_station_action"):
		world.handle_station_action(action)

func _on_world_action_requested(action: String) -> void:
	_close_ui()
	if world != null and world.has_method("handle_world_action"):
		world.handle_world_action(action)

## A scene's actions belong to the world that started it.
## Esc pauses the game and opens the pause menu; Esc or Resume closes both.
func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	GameState.notify("Paused" if paused else "Resumed")
	if paused and pause_menu == null and world != null:
		pause_menu = PauseMenu.new()
		pause_menu.name = "PauseMenu"
		add_child(pause_menu)
		pause_menu.resume_requested.connect(func() -> void: _set_paused(false))
		pause_menu.title_requested.connect(return_to_title)
	elif not paused and pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null

## Leaves the game for the start screen. Nothing is saved.
func return_to_title() -> void:
	if pause_menu != null:
		pause_menu.queue_free()
		pause_menu = null
	get_tree().paused = false
	_close_ui()
	_cancel_scene()
	if world != null:
		remove_child(world)
		world.queue_free()
		world = null
	if game_ui != null:
		remove_child(game_ui)
		game_ui.queue_free()
		game_ui = null
	_world_planet = ""
	_world_area = "exterior"
	_show_title_screen()

func _cancel_scene() -> void:
	if game_ui != null and game_ui.has_method("cancel_scene"):
		game_ui.call("cancel_scene")

func _close_ui() -> void:
	if game_ui != null and game_ui.has_method("close_modal"):
		game_ui.call("close_modal")

func _load_saved_game() -> bool:
	if not GameState.load_game():
		return false
	_close_ui()
	_cancel_scene()
	var area := world_area(GameState.current_planet, GameState.current_area)
	if _world_planet != GameState.current_planet or _world_area != area:
		_switch_world(GameState.current_planet, false, Vector2.ZERO, area)
	elif world != null and world.has_method("apply_loaded_state"):
		world.apply_loaded_state()
	if game_ui != null:
		game_ui.refresh_location()
	return true

# The MC has one life: defeat reloads the last save. Without a save the
# player keeps the old wake-up-safely respawn.
func _on_player_defeated() -> void:
	# The KUD fight ends in the story's own knockout, never in a reload.
	if world != null and world.has_method("fight_blocks_reload") and world.fight_blocks_reload():
		return
	if FileAccess.file_exists(GameState.SAVE_PATH) and _load_saved_game():
		GameState.notify("You were defeated. The game was loaded from your last save.")

func _switch_world(planet: String, traveling: bool = false, departure: Vector2 = Vector2.ZERO, area: String = "exterior", changing_area: bool = false, story: bool = false) -> bool:
	var location := "station_barracks" if planet == "station" and area == "barracks" else planet
	# The Bjelko flashback is a dream on Ambar: the planet stays, the world is Smokva of long ago.
	if area == "dream":
		location = "flashback"
	# The Lasta's control room on the flight from Phoenix to Kalafat or back.
	if area == "lasta":
		location = "lasta_flight"
	# Sevina's flagship, boarded after the fleet battle over Phoenix.
	if area == "flagship":
		location = "flagship"
	# The Lasta's top deck, when the Dust Coyotes ride her down on the way home.
	if area == "coyote_raid":
		location = "coyote_raid"
	# The bare Republic rock the Lasta puts down on after the raid.
	if area == "krizmani_rock":
		location = "krizmani_rock"
	# The Republic city the Lasta flies on to for a new coil.
	if area == "dijkhaven":
		location = "dijkhaven"
	# The Republic grain planet BugBeard besieges.
	if area in ["touch", "oliver"]:
		location = area
	if not WORLD_SCRIPTS.has(location):
		GameState.notify("That destination is unavailable.")
		return false
	var world_script := load(String(WORLD_SCRIPTS[location]))
	if world_script == null:
		GameState.notify("The %s world is unavailable." % location.replace("_", " ").capitalize())
		return false
	var saved_position := GameState.player_position
	# A load keeps the saved values; travel carries the companions' current wounds along.
	if traveling or story or changing_area:
		for id: String in GameState.COMPANIONS:
			GameState.capture_companion_health(id)
	var next_world: Node = world_script.new()
	# The main node handles Escape while paused; its world must stop processing.
	next_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	next_world.name = {
		"paprika": "PaprikaWorld",
		"brudet": "BrudetWorld",
		"station": "StationWorld",
		"station_barracks": "StationBarracksWorld",
		"artichoke": "ArtichokeWorld",
		"pomidor": "PomidorWorld",
		"chvarak": "ChvarakWorld",
		"engineeria": "EngineeriaWorld",
		"skoljka": "SkoljkaWorld",
		"iskra": "IskraWorld",
		"otpornik": "OtpornikWorld",
		"rock": "SpaceRockWorld",
		"smokva": "SmokvaWorld",
		"bavarin": "BavarinWorld",
		"skamp": "SkampWorld",
		"ambar": "AmbarWorld",
		"flashback": "FlashbackWorld",
		"lasta_flight": "LastaFlightWorld",
		"flagship": "FlagshipWorld",
		"coyote_raid": "CoyoteRaidWorld",
		"krizmani_rock": "KrizmaniRockWorld",
		"dijkhaven": "DijkhavenWorld",
		"touch": "TouchWorld",
		"oliver": "OliverWorld",
		"phoenix": "PhoenixWorld",
		"rock77": "Rock77World",
		"transfer_station": "TransferStationWorld",
		"ledomat": "LedomatWorld",
		"skrapa": "SkrapaWorld",
		"kalafat": "KalafatWorld",
	}[location]
	add_child(next_world)
	var loader := next_world.get("tiled_loader") as TiledLoader
	if loader == null or not loader.map_loaded or not next_world.has_method("apply_loaded_state") or next_world.get("player") == null:
		remove_child(next_world)
		next_world.queue_free()
		GameState.player_position = saved_position
		GameState.notify("The %s world could not be loaded." % location.replace("_", " ").capitalize())
		return false
	GameState.player_position = saved_position
	var transition_ok := true
	if traveling:
		transition_ok = GameState.travel_to(planet, departure)
	elif story:
		transition_ok = GameState.story_travel(planet, departure)
	elif changing_area:
		transition_ok = GameState.enter_military_barracks(departure) if area == "barracks" else GameState.exit_military_barracks(departure)
	if not transition_ok:
		remove_child(next_world)
		next_world.queue_free()
		return false
	if world != null or traveling or changing_area or story:
		next_world.apply_loaded_state()
	if world != null:
		remove_child(world)
		world.queue_free()
		_cancel_scene()
	world = next_world
	_location = location
	if world.has_signal("story_travel_requested"):
		world.connect("story_travel_requested", _on_story_travel_requested)
	if world.has_signal("dream_requested"):
		world.connect("dream_requested", _on_dream)
	if world.has_signal("lasta_flight_requested"):
		world.connect("lasta_flight_requested", _on_lasta_flight)
	if world.has_signal("flagship_requested"):
		world.connect("flagship_requested", _on_flagship)
	if world.has_signal("coyote_raid_requested"):
		world.connect("coyote_raid_requested", _on_coyote_raid)
	if world.has_signal("rock_requested"):
		world.connect("rock_requested", _on_krizmani_rock)
	if world.has_signal("dijkhaven_requested"):
		world.connect("dijkhaven_requested", _on_dijkhaven)
	if world.has_signal("oliver_requested"):
		world.connect("oliver_requested", _on_oliver)
	if world.has_signal("touch_requested"):
		world.connect("touch_requested", _on_touch)
	# The new player reports its own prompt on its first update; drop the old world's.
	if game_ui != null and game_ui.has_method("set_interaction_prompt"):
		game_ui.set_interaction_prompt("")
	_world_planet = planet
	_world_area = area
	if game_ui != null:
		game_ui.refresh_location()
	return true

func _ensure_input_actions() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"station_sprint": [KEY_SHIFT],
		"interact": [KEY_E],
		"attack": [KEY_SPACE],
		"switch_weapon": [KEY_V],
		"davor_cut": [KEY_K],
		"inventory": [KEY_I],
		"jobs": [KEY_J],
		"encyclopedia": [KEY_N],
		"planet_map": [KEY_M],
		"party_player": [KEY_1],
		"party_first": [KEY_2],
		"party_second": [KEY_3],
		"party_third": [KEY_4],
		"order_follow": [KEY_Q],
		"order_hold": [KEY_R],
		"order_attack": [KEY_T],
		"order_ice": [KEY_B],
		"order_type": [KEY_ENTER, KEY_KP_ENTER],
		"fire_banishing": [KEY_F],
		"glitch_evade": [KEY_C],
		"glitch_combo": [KEY_X],
		"glitch_repeat": [KEY_Z],
		"glitch_phase": [KEY_G],
		# Shift on its own is read in Player._glitch_chord, which also takes a
		# double tap of a direction, so glitch_dash has no key here.
		"glitch_dash": [],
		# Glitching III. F and B are also fire_banishing (Iskra) and order_ice
		# (Ambar), which come before the MC can know these moves; Player takes
		# F and B only once the move is learned. Y is free everywhere.
		"glitch_trap": [KEY_F],
		"glitch_wave": [KEY_Y],
		"glitch_wall": [KEY_B],
		"toggle_hud": [KEY_TAB],
		"pause": [KEY_ESCAPE],
		"quick_save": [KEY_F5],
		"quick_load": [KEY_F9],
	}
	if OS.is_debug_build():
		bindings["debug_gold"] = [KEY_F6]
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			for keycode: Key in bindings[action]:
				var key_event := InputEventKey.new()
				key_event.physical_keycode = keycode
				InputMap.action_add_event(action, key_event)
