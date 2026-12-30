extends Node
## The touch layer sends the same actions as the keys: the joystick walks the
## player, buttons hold their action while touched, the drawer opens menus,
## Esc closes them, and the pad hides while a menu is open.

const TouchControlsScript := preload("res://scripts/ui/touch_controls.gd")

var game: Node
var touch: Node
var checks := 0
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "touch tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	touch = game.get_node_or_null("TouchControls")
	if touch == null:
		touch = TouchControlsScript.new()
		game.add_child(touch)
	await get_tree().process_frame
	_check(touch.pad_visible, "the pad shows while walking")
	game.title_screen = TitleScreen.new()
	game.add_child(game.title_screen)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not touch._root.visible and touch.hit(touch.MENU_CENTER) == "" and touch.hit(touch.STICK_HOME) == "", "no controls on the title screen")
	game.title_screen.queue_free()
	game.title_screen = null
	await get_tree().process_frame
	await get_tree().process_frame
	_check(touch._root.visible and touch.hit(touch.MENU_CENTER) == "menu", "the controls come back in the game")

	var player: Player = game.world.player
	var start := player.global_position
	_touch(0, touch.STICK_HOME, true)
	_drag(0, touch.STICK_HOME + Vector2(60, 0))
	_check(Input.get_vector("move_left", "move_right", "move_up", "move_down").x > 0.9, "the joystick pushed right is move_right")
	for frame in 8:
		await get_tree().physics_frame
	_check(player.global_position.x > start.x, "the joystick walks the player")
	_touch(0, touch.STICK_HOME + Vector2(60, 0), false)
	_check(Input.get_vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO, "lifting the finger stops")

	var attack: Vector2 = touch.pad_buttons()[0][3]
	_check(touch.hit(attack) == "attack", "the big button is attack")
	_touch(1, attack, true)
	_check(Input.is_action_pressed("attack"), "attack is held while touched")
	_touch(1, attack, false)
	_check(not Input.is_action_pressed("attack"), "attack is released on lift")

	_check(touch.special_button() == "" and touch.pad_buttons().size() == touch.FOOT_BUTTONS.size(), "no extra button on Paprika")
	_check(touch.side_button() == "", "no Run and no Evade before the MC learns to glitch")
	var side: Vector2 = touch.VIEW + (touch.SIDE_BUTTONS["run"][3] as Vector2) * touch.SCALE
	_check(touch.hit(side) == "", "the empty place takes no touches")
	var planet: String = GameState.current_planet
	var stage: Variant = GameState.military_stage
	GameState.current_planet = "station"
	GameState.military_stage = "run"
	_check(touch.hit(side) == "station_sprint", "Run shows in the station's running drill")
	GameState.current_planet = planet
	GameState.military_stage = stage
	GameState.defeated_persistent_enemies.append(GameState.GLITCH_MOVE_PREFIX + "evade")
	_check(touch.hit(side) == "glitch_evade", "Evade takes its place once the MC knows it")
	player.glitch_meter = 100.0
	_touch(5, side, true)
	await get_tree().process_frame
	_touch(5, side, false)
	_check(player.is_phasing(), "touching Evade makes the MC evade")
	await _glitch_buttons(player, side)
	GameState.defeated_persistent_enemies.erase(GameState.GLITCH_MOVE_PREFIX + "evade")
	for own: Array in touch.OWN_MOVE_BUTTONS.values():
		for other: Array in touch.FOOT_BUTTONS + touch.SIDE_BUTTONS.values() + touch.MULTIPLY_BUTTONS.values() + touch.SPECIAL_BUTTONS.values():
			_check((own[3] as Vector2).distance_to(other[3]) > float(own[4]) + float(other[4]) + touch.HIT_MARGIN / touch.SCALE, "%s does not overlap %s" % [own[1], other[1]])
	for id: String in touch.SPECIAL_BUTTONS:
		var extra: Array = touch.SPECIAL_BUTTONS[id]
		_check(InputMap.has_action(extra[0]), id + ": the button's action exists")
		for other: Array in touch.FOOT_BUTTONS + touch.SIDE_BUTTONS.values() + touch.MULTIPLY_BUTTONS.values():
			_check((extra[3] as Vector2).distance_to(other[3]) > float(extra[4]) + float(other[4]) + touch.HIT_MARGIN / touch.SCALE, "%s does not overlap %s" % [id, other[1]])
	_touch(2, touch.MENU_CENTER, true)
	_touch(2, touch.MENU_CENTER, false)
	_check(touch.drawer_open, "the menu button opens the drawer")
	_check(touch.hit(attack) == "", "the right-hand buttons give way to the open drawer")
	var bag := Vector2.ZERO
	for entry: Array in touch._drawer_rects:
		if entry[0] == "inventory":
			bag = (entry[2] as Rect2).get_center()
	_touch(3, bag, true)
	await get_tree().process_frame
	_touch(3, bag, false)
	await get_tree().process_frame
	_check(game.game_ui.modal_overlay.visible, "Bag in the drawer opens the inventory")
	_check(not touch.pad_visible, "the pad hides while the inventory is open")
	_touch(2, touch.MENU_CENTER, true)
	_touch(2, touch.MENU_CENTER, false)
	_check(not touch.drawer_open, "the menu button closes the drawer")
	var esc: Vector2 = touch.ESC_BUTTON[3]
	_touch(4, esc, true)
	await get_tree().process_frame
	_touch(4, esc, false)
	await get_tree().process_frame
	_check(not game.game_ui.modal_overlay.visible and not get_tree().paused, "Esc closes the inventory without pausing")
	_check(touch.pad_visible, "the pad comes back")
	_touch(4, esc, true)
	await get_tree().process_frame
	_touch(4, esc, false)
	await get_tree().process_frame
	_check(get_tree().paused and not touch.pad_visible, "Esc pauses and the pad hides")
	_touch(4, esc, true)
	await get_tree().process_frame
	_touch(4, esc, false)
	await get_tree().process_frame
	_check(not get_tree().paused, "Esc resumes")
	touch.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_check(get_tree().paused, "Android back pauses instead of quitting")
	touch.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	_check(not get_tree().paused, "Android back resumes")
	_check(not ProjectSettings.get_setting("application/config/quit_on_go_back", true), "back does not quit the app")
	_check(touch.hit(Vector2(320, 40)) == "", "the middle of the screen is left to the game")
	await _ship_battle()
	_finish()

## The two glitch buttons: Combo or Repeat above Hit, Evade or Phase Strike left of Swap.
func _glitch_buttons(player: Player, side: Vector2) -> void:
	var multiply: Vector2 = touch.VIEW + (touch.MULTIPLY_BUTTONS["combo"][3] as Vector2) * touch.SCALE
	_check(touch.hit(multiply) == "", "no button above Hit before the MC knows a multiplying move")
	for entry: Array in touch.FOOT_BUTTONS:
		_check(entry[1] != "Food", "no Food button")
	for move: String in ["combo", "repeat", "phase_strike"]:
		GameState.defeated_persistent_enemies.append(GameState.GLITCH_MOVE_PREFIX + move)
	var used: Array[String] = []
	var note := func(move: String) -> void: used.append(move)
	player.glitch_move_used.connect(note)
	player._end_evade()
	player._repeat_window_left = 0.0
	_check(touch.hit(multiply) == "glitch_combo", "Combo above Hit")
	_check(touch.hit(side) == touch.PHASE_BLOW, "the phasing button is Phase")
	var strike: Vector2 = touch.pad_buttons()[0][3]
	player.glitch_meter = 100.0
	player._attack_cooldown = 0.0
	_touch(5, side, true)
	await get_tree().process_frame
	_check(used.is_empty(), "holding Phase does nothing yet")
	_drag(5, side + (strike - side) * 0.45)
	await get_tree().process_frame
	_check(used.is_empty(), "nor does the way to Hit")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/slide.png")
	_touch(5, side + (strike - side) * 0.45, false)
	await get_tree().process_frame
	_check(used.is_empty() and not touch._held.has(touch.PHASE_BLOW), "lifting between them does nothing")
	_touch(5, side, true)
	_drag(5, strike)
	await get_tree().process_frame
	_check(used == (["phase_strike"] as Array[String]), "sliding onto Hit uses Phase Strike (%s)" % [used])
	_check(not player.phase_strike_ready() and player.can_repeat() and player._last_blow["phased"], "and strikes the phased blow at once")
	_drag(5, side)
	_drag(5, strike)
	_touch(5, strike, false)
	await get_tree().process_frame
	_check(used.size() == 1 and not touch._held.has("attack"), "once for each slide")
	_check(touch.hit(multiply) == "glitch_repeat", "right after a blow the button is Repeat")
	player.glitch_meter = 100.0
	_touch(5, multiply, true)
	await get_tree().process_frame
	_touch(5, multiply, false)
	await get_tree().process_frame
	_check(used.has("repeat"), "touching Repeat copies the blow (%s)" % [used])
	_check(touch.hit(multiply) == "glitch_combo", "then it is Combo again")
	_touch(0, touch.STICK_HOME, true)
	_drag(0, touch.STICK_HOME + Vector2(60, 0))
	_check(touch.hit(side) == touch.PHASE_BLOW, "with the joystick pushed it is still Phase")
	player._end_evade()
	player.glitch_meter = 100.0
	_touch(5, side, true)
	_touch(5, side, false)
	await get_tree().process_frame
	_check(used.has("evade") and used.count("phase_strike") == 1, "a tap on Phase is Evade (%s)" % [used])
	player._end_evade()
	player.glitch_meter = 100.0
	player._attack_cooldown = 0.0
	_touch(5, side, true)
	_drag(5, strike)
	_touch(5, strike, false)
	await get_tree().process_frame
	_check(used.count("phase_strike") == 2, "the slide works while moving")
	_touch(0, touch.STICK_HOME + Vector2(60, 0), false)
	player.glitch_move_used.disconnect(note)
	for move: String in ["combo", "repeat", "phase_strike"]:
		GameState.defeated_persistent_enemies.erase(GameState.GLITCH_MOVE_PREFIX + move)

## The buttons of a ship battle are drawn over it, and they fly and fire.
func _ship_battle() -> void:
	game._switch_world("chvarak")
	for frame in 5:
		await get_tree().process_frame
	game.game_ui.cancel_scene()
	var battle: ShipBattle = game.world.open_ship_battle("hacker_ship", ChvarakWorld.HACKER_BATTLE_LINES, ChvarakWorld.BATTLE_CREW, func(_result: String) -> void: pass, "diplomatic_ship")
	for frame in 3:
		await get_tree().process_frame
	_check(touch.ship_mode and touch.pad_visible and touch._root.is_visible_in_tree(), "the ship buttons show in a ship battle")
	_check(touch.layer > (battle.get_parent() as CanvasLayer).layer, "above the battle, not under it")
	var shown: Array = touch.pad_buttons().map(func(button: Array) -> String: return button[0])
	_check(shown == ["attack", "ship_fire_left", "ship_fire_right"], "no hook or turbo on a ship without them")
	battle.player_hook = true
	battle.player.turbo_installed = true
	_check(touch.pad_buttons().size() == touch.SHIP_BUTTONS.size(), "both once she has them")
	battle.player_hook = false
	var heading := battle.player.heading
	_touch(0, touch.STICK_HOME, true)
	_drag(0, touch.STICK_HOME + Vector2(60, 0))
	for frame in 20:
		await get_tree().process_frame
	_touch(0, touch.STICK_HOME + Vector2(60, 0), false)
	_check(absf(angle_difference(battle.player.heading, heading)) > 0.02, "the joystick turns the ship")
	for button: Array in touch.pad_buttons():
		if button[0] in ["ship_fire_left", "ship_fire_right"]:
			var side := "left" if button[0] == "ship_fire_left" else "right"
			_check(battle.player.ready_to_fire(side), side + " side is loaded")
			_touch(1, button[3], true)
			await get_tree().process_frame
			_touch(1, button[3], false)
			_check(not battle.player.ready_to_fire(side), button[1] + " fires it")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/ship.png")
	game.world.close_ship_battle()

func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = _to_window(point)
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = _to_window(point)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

## Touches arrive in window pixels; the layer works in the 640x360 view.
func _to_window(point: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * point

func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL " + description)

func _finish() -> void:
	get_tree().paused = false
	print("Touch controls smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
