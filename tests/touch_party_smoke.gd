extends Node
## The party on a touch screen: a tap on a character or a face changes bodies, the orders button
## gives follow, hold and charge. Run with `-- --touch` and its own XDG_DATA_HOME; rendered, it
## saves pictures into that directory.

const PartyTouch := preload("res://scripts/ui/party_touch.gd")
const Before := preload("res://tests/heemob_smoke.gd")
var checks := 0
var failures := 0
var touch: Node
var world: TouchWorld

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func _ready() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		get_tree().quit(1))
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		push_error("touch_party_smoke needs its own save directory.")
		get_tree().quit(1)
		return
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	touch = game.get_node("TouchControls")
	_check(touch.party_members().is_empty() and touch.party_order() == "", "alone on Paprika: no faces, no orders button")
	_check(touch.hit(touch.ORDER_CENTER) == "stick", "alone, the orders button's place belongs to the joystick")
	load("res://tests/masnica_smoke.gd").set_flags()
	for id: String in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG, CruiserBrig.TOGETHER_FLAG, CruiserEscape.ESCAPED_FLAG, TouchWorld.JOURNEY_FLAG] \
			+ Before.BRIG_FLAGS + Before.ESCAPE_FLAGS + Before.FLIGHT_FLAGS + Before.HEEMOB_FLAGS:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	TouchWorld.story = false
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(12)
	world = game.world
	game.game_ui.cancel_scene()
	await _frames(3)
	var party := world.party
	_check(touch.party_members().size() == 3 and touch.party_order() == "follow", "faces for the MC, Donat and Opto; they follow")
	# Donat to the right of the MC, Opto to the lower left, inside the joystick's corner.
	party.give_order("hold")
	world.party_donat.global_position = world.player.global_position + Vector2(50, -10)
	world.party_opto.global_position = world.player.global_position + Vector2(-100, 30)
	world.party_donat.hold_at(world.party_donat.global_position, "hold")
	world.party_opto.hold_at(world.party_opto.global_position, "hold")
	await _frames(3)
	await _picture("hold")
	_check(touch.party_order() == "hold", "the button shows Hold")

	var donat := _screen(world.party_donat)
	_check(touch.hit(donat) == "body", "a touch on Donat is his")
	await _tap(donat)
	_check(party.controlled == 1, "a tap on Donat puts the player in his body")
	var dash: Vector2 = touch.VIEW + (touch.OWN_MOVE_BUTTONS["dash"][3] as Vector2) * touch.SCALE
	_check(touch.own_move_button() == "dash" and touch.hit(dash) == "glitch_dash", "his body has a Dash button")
	_check(not touch.pad_buttons().any(func(b: Array) -> bool: return b[0] == "switch_weapon"), "Donat has no Swap button")
	await _picture("donat_body")
	var donat_was := world.party_donat.global_position
	world.party_donat.glitch_meter = world.party_donat.glitch_meter_max()
	_touch(1, touch.STICK_HOME, true)
	_drag(1, touch.STICK_HOME + Vector2(-60, 0))
	await _tap(dash)
	await _frames(20)
	_touch(1, touch.STICK_HOME + Vector2(-60, 0), false)
	var gone := donat_was.x - world.party_donat.global_position.x
	_check(gone > float(GameData.GLITCH["dash_distance"]) * 0.8, "Dash carries him the way the joystick points (%d px)" % gone)
	world.party_donat.global_position = donat_was
	await _frames(3)
	world.party_opto.hold_at(world.party_opto.global_position, "hold")
	await _frames(20)
	var opto := _screen(world.party_opto)
	_check(touch.STICK_ZONE.has_point(opto), "Opto stands in the joystick's corner (%s)" % opto)
	await _tap(opto)
	_check(party.controlled == 2, "a quick tap on Opto works there too")
	_check(touch.own_move_button() == "" and touch.special_button() == "shield", "Opto's own move is his Shield button")
	await _tap(touch.face_center(0, 3))
	_check(party.controlled == 0, "the first face goes back to the MC")
	_check(touch.pad_buttons().any(func(b: Array) -> bool: return b[0] == "switch_weapon"), "Swap comes back with the MC")

	world.party_opto.hold_at(world.player.global_position + Vector2(-100, 30), "hold")
	world.party_opto.global_position = world.player.global_position + Vector2(-100, 30)
	await _frames(20)
	opto = _screen(world.party_opto)
	_touch(0, opto, true)
	_drag(0, opto + Vector2(40, 0))
	await _frames(2)
	_check(Input.is_action_pressed("move_right"), "a drag from there is the joystick")
	_touch(0, opto + Vector2(40, 0), false)
	await _frames(2)
	_check(party.controlled == 0 and not Input.is_action_pressed("move_right"), "and changes nobody")

	world.party_donat.down = true
	await _picture("donat_down")
	await _tap(touch.face_center(1, 3))
	_check(party.controlled == 0, "a face of someone who is down does nothing")
	world.party_donat.down = false

	party.give_order("follow")
	await _tap(touch.ORDER_CENTER)
	_check(world.party_donat.order == "attack" and touch.party_order() == "attack", "a tap on the orders button is Charge")
	await _tap(touch.ORDER_CENTER)
	_check(touch.party_order() == "follow", "and the next one Follow")
	for order: String in ["hold", "attack", "follow"]:
		_touch(0, touch.ORDER_CENTER, true)
		_drag(0, touch.order_center(order))
		await _frames(2)
		if order == "hold":
			await _picture("orders_open")
		_check(touch.order_at(touch.order_center(order)) == order and touch._order_open, "the orders open; the finger is on " + order)
		_touch(0, touch.order_center(order), false)
		await _frames(2)
		_check(touch.party_order() == order and not touch._order_open, "lifting it gives " + order)
	_touch(0, touch.ORDER_CENTER, true)
	_drag(0, touch.order_center("hold"))
	_drag(0, touch.ORDER_CENTER)
	_touch(0, touch.ORDER_CENTER, false)
	await _frames(2)
	_check(touch.party_order() == "follow", "back on the button: no order")
	for order: String in touch.ORDER_CHOICES:
		_check(touch.order_center(order).distance_to(touch.STICK_HOME) > touch.ORDER_RADIUS + touch.STICK_RADIUS, order + " does not cover the joystick")

	party.set_playable(world.party_opto, false)
	_check(touch.party_members().size() == 2, "nobody who can't be taken over has a face")
	party.set_playable(world.party_opto, true)
	touch._touch(5, touch.MENU_CENTER, true)
	touch._touch(5, touch.MENU_CENTER, false)
	_check(touch.hit(touch.face_center(1, 3)) == "party_first", "the faces work with the drawer open")
	await _picture("drawer")
	touch._touch(5, touch.MENU_CENTER, true)
	touch._touch(5, touch.MENU_CENTER, false)
	await _skamp(game)
	print("touch_party_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

## Davor's Leap, and a fishing trip that only needs Hit.
func _skamp(game: Node) -> void:
	for flag: String in ["bavarin_davor_rescued", "smokva_flight_done"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.defeated_persistent_enemies.erase("skamp_opto_joined")
	game._switch_world("skamp")
	await _frames(12)
	game.game_ui.cancel_scene()
	var skamp: SkampWorld = game.world
	await _frames(3)
	_check(is_instance_valid(skamp.party_davor), "Davor is on Skamp")
	if not is_instance_valid(skamp.party_davor):
		return
	var party := skamp.party
	party.select(party.companions.find(skamp.party_davor) + 1)
	await _frames(2)
	_check(skamp.controlled_actor() == skamp.party_davor and touch.own_move_button() == "leap", "Davor's body has a Leap button")
	var was := skamp.party_davor.global_position
	_touch(1, touch.STICK_HOME, true)
	_drag(1, touch.STICK_HOME + Vector2(60, 0))
	await _frames(1)
	await _tap(touch.VIEW + (touch.OWN_MOVE_BUTTONS["leap"][3] as Vector2) * touch.SCALE)
	_check(skamp.party_davor.leaping(), "it makes him leap")
	await _frames(20)
	_touch(1, touch.STICK_HOME + Vector2(60, 0), false)
	_check(skamp.party_davor.global_position.x > was.x + 12.0, "the way the joystick points (%d px)" % (skamp.party_davor.global_position.x - was.x))
	party.select(0)
	if not skamp.has_method("go_fishing"):
		return
	skamp.go_fishing()
	await _frames(2)
	var trip: Control = skamp.fishing
	_check(touch.pad_visible and touch.pad_buttons().size() == 1, "fishing shows only Hit")
	var hit_button: Vector2 = touch.pad_buttons()[0][3]
	await _tap(hit_button)
	_check(trip.state == "wait", "Hit casts")
	trip._left = 0.0
	await _frames(2)
	_check(trip.state == "bite", "a bite")
	await _tap(hit_button)
	_check(trip.state == "caught", "Hit pulls it out")
	await _picture("fishing")
	await _tap(touch.ESC_BUTTON[3])
	_check(not skamp.fishing_open(), "Esc goes back to the pier")

func _screen(body: Node2D) -> Vector2:
	return body.get_global_transform_with_canvas() * Vector2(0, -11)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _tap(point: Vector2) -> void:
	_touch(0, point, true)
	await get_tree().process_frame
	_touch(0, point, false)
	await _frames(2)

func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = get_viewport().get_final_transform() * point
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _picture(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/" + id + ".png")
