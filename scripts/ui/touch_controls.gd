extends CanvasLayer
## On-screen controls for phones and other touch screens. They send the same
## input actions the keys do (see Main._ensure_input_actions), as
## InputEventAction, so the game itself does not know about touch.
##
## Left: a floating joystick (move_left/right/up/down, with strength).
## Right: Hit (attack), Use (interact), Weapon and two glitch buttons, the
## phone's Shift and Ctrl: a multiplying move (multiply_button) and a phasing
## one (side_button; Run in the station's running drill); on a ship Fire,
## Fire L, Fire R, Hook and Turbo instead. Top right: Esc (pause / back) and
## a menu drawer with every other action (menus, save, party, orders, powers).
## Drawer buttons are held like keys: pressed on touch, released on lift.
##
## With companions (PartyTouch): a quick tap on a character in the world, or on
## a face under the place name, puts the player in that body. The orders button
## above the joystick switches between follow and charge when tapped; held or
## dragged it opens Follow, Hold and Charge around it, and lifting the finger
## over one gives that order.
##
## The joystick and the right-hand buttons hide while a dialogue, a menu, a
## text box or the pause is up, so their taps go to the buttons underneath.
## Main adds this layer only when wanted() is true; run the desktop game with
## `-- --touch` to try it with the mouse (left button acts as one finger).

const OptoShapes := preload("res://scripts/actors/opto_shapes.gd")
const PartyTouch := preload("res://scripts/ui/party_touch.gd")
## Above the ship battles and the bar games (GameWorld._battle_layer, 1001),
## which would otherwise cover the buttons.
const LAYER := 1002
const VIEW := Vector2(640, 360)
## The size of the touch controls: 1.0 is the first layout, 1.3 is what
## Antonio asked for ("a little bit larger"). Button positions, radii, hit
## areas, labels and the drawer all follow it. The phone camera zoom is
## MobileCameraZoom.ZOOM.
const SCALE := 1.3
const STICK_ZONE := Rect2(0, 140, 250, 220)
const STICK_RADIUS := 38.0 * SCALE
## The joystick ring ends at y 330, above the ship battles' bottom bars.
const STICK_HOME := Vector2(12.0 + STICK_RADIUS, 330.0 - STICK_RADIUS)
const STICK_DEAD_ZONE := 0.2
const KNOB_RADIUS := 15.0 * SCALE
## Extra touch margin around each round button.
const HIT_MARGIN := 4.0 * SCALE
const INK := Color(0.07, 0.065, 0.12, 0.55)
const DRAWER_INK := Color(0.07, 0.065, 0.12, 0.9)
const LINE := Color(0.97, 0.95, 0.87, 0.55)
const GOLD := Color(0.96, 0.76, 0.3, 0.85)
const TEXT := Color(0.97, 0.95, 0.87, 0.95)

## Right-hand buttons on foot: [action, label, key hint, offset from the
## bottom-right corner, radius], both at SCALE 1.0. Use pad_buttons() for
## the scaled ones. None of them overlap at any SCALE, and all stay above the
## interaction prompt at the bottom centre.
const FOOT_BUTTONS := [
	["attack", "Hit", "Space", Vector2(-40, -49), 26.0],
	["interact", "Use", "E", Vector2(-92, -29), 20.0],
	["switch_weapon", "Swap", "V", Vector2(-85, -82), 15.5],
]
## The multiplying glitch button, above Hit (multiply_button).
const MULTIPLY_BUTTONS := {
	"combo": ["glitch_combo", "Combo", "X", Vector2(-31, -108), 15.5],
	"ring": ["glitch_combo", "Ring", "X", Vector2(-31, -108), 15.5],
	"repeat": ["glitch_repeat", "Repeat", "Z", Vector2(-31, -108), 15.5],
}
## The Phase button. A tap is Evade, on lifting; a finger that slides from it
## onto Hit does Phase Strike and the blow at once, as Ctrl + Space on the keys
## (_slide_phase). Donat teaches the slide on Smokva with Phase Strike.
const PHASE_BLOW := "phase_blow"
## The button left of Swap (side_button). Running exists only in the military
## station's running drill, so Run shows only there; otherwise it is the
## phasing glitch button.
const SIDE_BUTTONS := {
	"run": ["station_sprint", "Run", "Shift", Vector2(-128, -62), 15.5],
	"evade": ["glitch_evade", "Evade", "C", Vector2(-128, -62), 15.5],
	"phase": [PHASE_BLOW, "Phase", "slide", Vector2(-128, -62), 15.5],
}
## The body's own move (Shift on the keys), above Swap: Donat's Dash and
## Davor's leap (own_move_button). Opto's is his shield, in SPECIAL_BUTTONS.
const OWN_MOVE_BUTTONS := {
	"dash": ["glitch_dash", "Dash", "", Vector2(-112, -110), 15.5],
	"leap": ["glitch_dash", "Leap", "", Vector2(-112, -110), 15.5],
}
## One more button on foot, above the others, for the power a fight turns on: Davor's Cut in
## Donat's body, the shield in Opto's, and the Ground Wall for the MC in Touch's grain tunnels (special_button).
const SPECIAL_BUTTONS := {
	"cut": ["davor_cut", "Cut", "K", Vector2(-70, -121), 15.5],
	"shield": ["glitch_dash", "Shield", "", Vector2(-70, -121), 15.5],
	"wall": ["glitch_wall", "Wall", "B", Vector2(-70, -121), 15.5],
}
## Right-hand buttons while a ship battle is on screen, kept above its bottom
## bars and to the right of its radio line.
const SHIP_BUTTONS := [
	["attack", "Fire", "Space", Vector2(-35, -54), 23.0],
	["ship_fire_left", "Fire L", "Q", Vector2(-71, -92), 16.0],
	["ship_fire_right", "Fire R", "E", Vector2(-28, -103), 16.0],
	["ship_hook", "Hook", "R", Vector2(-108, -75), 15.5],
	["ship_turbo", "Turbo", "Shift", Vector2(-65, -134), 15.5],
]
## Esc and the menu button sit below the jobs panel, with their tops at y 75.
const CORNER_RADIUS := 13.0 * SCALE
const MENU_CENTER := Vector2(VIEW.x - 7.0 - CORNER_RADIUS, 75.0 + CORNER_RADIUS)
const MENU_RADIUS := CORNER_RADIUS
const ESC_BUTTON := ["pause", "Esc", "", MENU_CENTER - Vector2(2.0 * CORNER_RADIUS + 4.0, 0), CORNER_RADIUS]

## The faces sit between the health panel and the jobs panel, under the place name.
const FACE_Y := 49.0
const FACE_RADIUS := 14.0
const FACE_STEP := 41.0
## A tap on a character counts this far from the middle of the body, in view
## pixels, when the finger lifts within TAP_MSEC and moves less than TAP_SLACK.
const BODY_REACH := 30.0
const TAP_MSEC := 300
const TAP_SLACK := 10.0

const ORDER_CENTER := Vector2(34, 203)
const ORDER_RADIUS := 18.0 * SCALE
const ORDER_FAN := 66.0
## Order -> [action, label, direction from the orders button in degrees].
const ORDER_CHOICES := {
	"follow": ["order_follow", "Follow", -85.0],
	"hold": ["order_hold", "Hold", -38.0],
	"attack": ["order_attack", "Charge", 9.0],
}
## The finger has to leave the orders button this far to point at an order.
const ORDER_PULL := 24.0

## The drawer, in reading order: [action, label]. Ship pages replace the
## party, order and power rows while a ship battle is on screen.
const DRAWER_COMMON := [
	["inventory", "Bag  I"], ["jobs", "Jobs  J"], ["planet_map", "Map  M"], ["encyclopedia", "People  N"], ["toggle_hud", "HUD  Tab"],
	["quick_save", "Save  F5"], ["quick_load", "Load  F9"], ["order_type", "Orders  Enter"], ["glitch_dash", "Dash"], ["fire_banishing", "Banish  F"],
]
const DRAWER_FOOT := [
	["party_player", "Me  1"], ["party_first", "2nd  2"], ["party_second", "3rd  3"], ["party_third", "4th  4"], ["order_ice", "Ice  B"],
	["order_follow", "Follow  Q"], ["order_hold", "Hold  R"], ["order_attack", "Charge  T"], ["glitch_evade", "Evade  C"], ["glitch_combo", "Combo  X"],
	["glitch_repeat", "Repeat  Z"], ["glitch_phase", "Phase  G"], ["glitch_trap", "Trap  F"], ["glitch_wave", "Wave  Y"], ["glitch_wall", "Wall  B"],
]
const DRAWER_SHIP := [
	["fleet_order_1", "Follow  1"], ["fleet_order_2", "Attack  2"], ["fleet_order_3", "Cover  3"], ["fleet_map", "Fleet map"],
]
const DRAWER_COLUMNS := 5
const DRAWER_GAP := 2.0
const DRAWER_CELL := Vector2(78, 22) * SCALE
## Right-aligned under the menu button. While it is open the right-hand
## buttons hide, so the two never overlap; the joystick stays.
const DRAWER_ORIGIN := Vector2(VIEW.x - 6.0 - DRAWER_COLUMNS * DRAWER_CELL.x - (DRAWER_COLUMNS - 1) * DRAWER_GAP, MENU_CENTER.y + MENU_RADIUS + 4.0)

var pad_visible := true
var ship_mode := false
var drawer_open := false

var _root: Control
## finger index -> what it holds: "stick", "menu" or an action name.
var _fingers := {}
var _stick_center := STICK_HOME
var _stick_vector := Vector2.ZERO
var _stick_actions := {}
var _held := {}
var _mouse_swallowed := false
var _drawer_rects: Array = []
## finger index -> a tap on a character that has not lifted yet: {action, at, time}.
var _taps := {}
var _order_time := 0
var _order_open := false
var _order_point := Vector2.ZERO
## Where the finger that began on Phase is now.
var _phase_point := Vector2.ZERO

## Whether the touch layer should be shown on this device.
static func wanted() -> bool:
	if OS.get_cmdline_user_args().has("--touch"):
		return true
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("touch_controls")
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.size = VIEW
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_controls)
	add_child(_root)
	_layout_drawer()

## Android's back gesture is Esc: it closes a menu or pauses instead of
## quitting (project setting application/config/quit_on_go_back is off).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_send("pause", true)
		_send("pause", false)

func _process(_delta: float) -> void:
	# The start screen has its own buttons: nothing of this layer shows there.
	_root.visible = not on_title()
	if on_title():
		return
	var ship := _ship_battle_on()
	var pad := not _ui_blocks_pad()
	if ship != ship_mode:
		ship_mode = ship
		_release_buttons()
		_layout_drawer()
	if pad != pad_visible:
		pad_visible = pad
		if not pad:
			_release_buttons()
	if _order_held() and not _order_open and Time.get_ticks_msec() - _order_time >= TAP_MSEC:
		_order_open = true
	_root.queue_redraw()

# ---------- what is on screen ----------

func on_title() -> bool:
	var main := get_parent()
	return main != null and is_instance_valid(main.get("title_screen"))

func _game_ui() -> Node:
	return get_tree().get_first_node_in_group("game_ui")

## A dialogue, a menu, a text box or the pause: their own buttons take the taps.
func _ui_blocks_pad() -> bool:
	if get_tree().paused:
		return true
	var world := _world()
	if world != null and world.has_method("cinematic_active") and world.cinematic_active():
		return true
	var ui := _game_ui()
	if ui == null:
		return false
	if ui.has_method("scene_playing") and ui.scene_playing():
		return true
	if ui.has_method("text_prompt_open") and ui.text_prompt_open():
		return true
	for node_name: String in ["modal_overlay", "order_bar"]:
		var node: Variant = ui.get(node_name)
		if node is CanvasItem and (node as CanvasItem).visible:
			return true
	return false

func _ship_battle_on() -> bool:
	for node in get_tree().get_nodes_in_group("ship_battle"):
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			return true
	return false

## The screen's x range between the joystick ring and the on-foot buttons,
## where HUD boxes can sit without going under the touch controls.
static func free_band() -> Vector2:
	var right := VIEW.x
	for button: Array in FOOT_BUTTONS + SIDE_BUTTONS.values() + MULTIPLY_BUTTONS.values():
		right = minf(right, VIEW.x + (button[3] as Vector2).x * SCALE - float(button[4]) * SCALE)
	return Vector2(STICK_HOME.x + STICK_RADIUS + 6.0, right - 6.0)

## The right-hand buttons in screen coordinates: [action, label, hint, centre, radius].
func pad_buttons() -> Array:
	var scaled := []
	var bar_game := bar_game_on()
	var buttons: Array = _ship_buttons() if ship_mode else ([FOOT_BUTTONS[0]] if bar_game else FOOT_BUTTONS)
	var side := "" if ship_mode or bar_game else side_button()
	if side != "":
		buttons = buttons + [SIDE_BUTTONS[side]]
	var multiply := "" if ship_mode or bar_game else multiply_button()
	if multiply != "":
		buttons = buttons + [MULTIPLY_BUTTONS[multiply]]
	var own_move := "" if ship_mode or bar_game else own_move_button()
	if own_move != "":
		buttons = buttons + [OWN_MOVE_BUTTONS[own_move]]
	var special := "" if ship_mode or bar_game else special_button()
	if special != "":
		buttons = buttons + [SPECIAL_BUTTONS[special]]
	var world := _world()
	var peaceful := not ship_mode and not bar_game and world != null and world.has_method("only_walk_and_talk") and bool(world.call("only_walk_and_talk"))
	for button: Array in buttons:
		if peaceful and button[0] != "interact":
			continue
		if button[0] == "switch_weapon" and world is GameWorld and world.controlled_actor() is DonatFighter:
			continue
		scaled.append([button[0], button[1], button[2], VIEW + (button[3] as Vector2) * SCALE, float(button[4]) * SCALE])
	return scaled

## SHIP_BUTTONS without the hook and the turbo on a ship that has none. The
## Needle has no broadsides: her two side buttons dodge.
func _ship_buttons() -> Array:
	var battle: Node = null
	for node in get_tree().get_nodes_in_group("ship_battle"):
		if not node.is_queued_for_deletion():
			battle = node
	var shown := []
	for button: Array in SHIP_BUTTONS:
		if button[0] == "ship_hook" and battle is ShipBattle and not battle.player_hook:
			continue
		if button[0] == "ship_turbo" and not (battle is ShipBattle and battle.player != null and battle.player.turbo_installed):
			continue
		var label := String(button[1])
		if battle is NeedleEscape:
			label = {"ship_fire_left": "Left", "ship_fire_right": "Right"}.get(button[0], label)
		shown.append([button[0], label] + button.slice(2))
	return shown

## Darts and table soccer: only the joystick, Hit and Esc do anything there.
func bar_game_on() -> bool:
	for node in get_tree().get_nodes_in_group("bar_game"):
		if (node as CanvasItem).is_visible_in_tree() and not node.is_queued_for_deletion():
			return true
	return false

## Which of SIDE_BUTTONS shows now, or "".
func side_button() -> String:
	if GameState.current_planet == "station" and String(GameState.military_stage) == "run":
		return "run"
	var world := get_tree().get_first_node_in_group("game_world")
	if world == null or not world.has_method("controlled_actor"):
		return ""
	var body: Variant = world.controlled_actor()
	if body is Player:
		if GameState.knows_glitch_move("phase_strike"):
			return "phase"
		return "evade" if GameState.knows_glitch_move("evade") else ""
	return "evade" if is_instance_valid(body) and body.has_method("glitch_evade") else ""

## Which of MULTIPLY_BUTTONS shows now, or "": right after a blow Repeat, while
## it can still copy it, otherwise Combo.
func multiply_button() -> String:
	var world := _world()
	if world == null or not world.has_method("controlled_actor"):
		return ""
	var body: Variant = world.controlled_actor()
	if body is Player:
		if (GameState.knows_glitch_move("repeat") or body.glitch_practice == "repeat") and body.can_repeat():
			return "repeat"
		return "combo" if GameState.knows_glitch_move("combo") else ""
	if body is OptoFighter:
		return "ring" if body.new_powers() else ""
	return "combo" if is_instance_valid(body) and body.has_method("glitch_combo") else ""

## Which of OWN_MOVE_BUTTONS shows now, or "".
func own_move_button() -> String:
	var world := _world()
	if world == null or not world.has_method("controlled_actor"):
		return ""
	var body: Variant = world.controlled_actor()
	if body is Player or not is_instance_valid(body):
		return ""
	if body.has_method("glitch_dash"):
		return "dash"
	return "leap" if body is RaidSoldier and body.can_leap and not body is OptoFighter else ""

## Which of SPECIAL_BUTTONS shows now, or "".
func special_button() -> String:
	var world := get_tree().get_first_node_in_group("game_world")
	if world == null or not world.has_method("controlled_actor"):
		return ""
	var body: Variant = world.controlled_actor()
	if body is DonatFighter and GameState.knows_davor_cut():
		return "cut"
	if body is OptoFighter:
		return "shield"
	if body is Player and world is TouchWorld and (world as TouchWorld).tunnels.running() and GameState.knows_glitch_move("ground_wall"):
		return "wall"
	return ""

func _world() -> Node:
	return get_tree().get_first_node_in_group("game_world")

## Who can be taken over (PartyTouch.members), or none during a ship battle.
func party_members() -> Array[Dictionary]:
	return [] as Array[Dictionary] if ship_mode or bar_game_on() else PartyTouch.members(_world())

## The order the others are on, or "" when there is no orders button.
func party_order() -> String:
	return "" if ship_mode or bar_game_on() else PartyTouch.order(_world())

func face_center(index: int, count: int) -> Vector2:
	return Vector2(VIEW.x * 0.5 + (index - (count - 1) * 0.5) * FACE_STEP, FACE_Y)

func order_center(order: String) -> Vector2:
	return ORDER_CENTER + Vector2.from_angle(deg_to_rad(float(ORDER_CHOICES[order][2]))) * ORDER_FAN

## The order the finger at `point` is on while the orders are open, or "".
func order_at(point: Vector2) -> String:
	var pull := point - ORDER_CENTER
	if pull.length() < ORDER_PULL:
		return ""
	var best := ""
	var least := deg_to_rad(40.0)
	for order: String in ORDER_CHOICES:
		var off := absf(angle_difference(pull.angle(), deg_to_rad(float(ORDER_CHOICES[order][2]))))
		if off < least:
			least = off
			best = order
	return best

## The key of the character drawn nearest to `point`, within BODY_REACH, or "".
## The body the player is in does not count.
func body_at(point: Vector2) -> String:
	var best := ""
	var least := BODY_REACH
	for member in party_members():
		var body: Node2D = member["body"]
		if member["active"] or not body.is_visible_in_tree():
			continue
		var off := (body.get_global_transform_with_canvas() * Vector2(0, -11)).distance_to(point)
		if off < least:
			least = off
			best = String(member["action"])
	return best

func _order_held() -> bool:
	return _fingers.values().has("orders")

## True while a finger holds the joystick or a button, so a pinch is not a zoom.
func fingers_busy() -> bool:
	return not _fingers.is_empty()

func _drawer_entries() -> Array:
	return DRAWER_COMMON + (DRAWER_SHIP if ship_mode else DRAWER_FOOT)

func _layout_drawer() -> void:
	_drawer_rects.clear()
	var entries := _drawer_entries()
	for i in entries.size():
		var cell := Vector2(i % DRAWER_COLUMNS, floori(i / float(DRAWER_COLUMNS)))
		var rect := Rect2(DRAWER_ORIGIN + cell * (DRAWER_CELL + Vector2.ONE * DRAWER_GAP), DRAWER_CELL)
		_drawer_rects.append([String(entries[i][0]), String(entries[i][1]), rect])

## What a touch at `point` lands on: "stick", "menu", an action name, or "".
func hit(point: Vector2) -> String:
	if on_title():
		return ""
	if point.distance_to(MENU_CENTER) <= MENU_RADIUS + HIT_MARGIN:
		return "menu"
	if point.distance_to(ESC_BUTTON[3]) <= float(ESC_BUTTON[4]) + HIT_MARGIN:
		return String(ESC_BUTTON[0])
	if pad_visible:
		# The faces stay while the drawer is open: Opto's Shield Link is Repeat held there and a face.
		var people := party_members()
		for i in people.size():
			if point.distance_to(face_center(i, people.size())) <= FACE_STEP * 0.5:
				return String(people[i]["action"])
	if drawer_open:
		for entry: Array in _drawer_rects:
			if (entry[2] as Rect2).has_point(point):
				return String(entry[0])
	if not pad_visible:
		return ""
	if not drawer_open:
		for button: Array in pad_buttons():
			if point.distance_to(button[3]) <= float(button[4]) + HIT_MARGIN:
				return String(button[0])
	if point.distance_to(ORDER_CENTER) <= ORDER_RADIUS + HIT_MARGIN and party_order() != "":
		return "orders"
	if STICK_ZONE.has_point(point):
		return "stick"
	return "body" if body_at(point) != "" else ""

# ---------- input ----------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		if _fingers.get(event.index, "") == "stick":
			_move_stick(event.position)
			get_viewport().set_input_as_handled()
		elif _fingers.get(event.index, "") == "orders":
			_move_orders(event.position)
			get_viewport().set_input_as_handled()
		elif _fingers.get(event.index, "") == PHASE_BLOW:
			_slide_phase(event.index, event.position)
			get_viewport().set_input_as_handled()
		if _taps.has(event.index) and event.position.distance_to(_taps[event.index]["at"]) > TAP_SLACK:
			_taps.erase(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_button(event)
	elif event is InputEventMouseMotion and _mouse_swallowed:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			if _fingers.get(-1, "") == "stick":
				_move_stick(event.position)
			elif _fingers.get(-1, "") == "orders":
				_move_orders(event.position)
			elif _fingers.get(-1, "") == PHASE_BLOW:
				_slide_phase(-1, event.position)
			if _taps.has(-1) and event.position.distance_to(_taps[-1]["at"]) > TAP_SLACK:
				_taps.erase(-1)
		get_viewport().set_input_as_handled()

## The phone also turns the first finger into a mouse; that copy must not
## reach the menus under a touch button. With `--touch` on a desktop the real
## left mouse button acts as finger -1.
func _mouse_button(event: InputEventMouseButton) -> void:
	var emulated := event.device == InputEvent.DEVICE_ID_EMULATION
	if event.pressed:
		if hit(event.position).is_empty():
			return
		_mouse_swallowed = true
		if not emulated:
			_touch(-1, event.position, true)
		get_viewport().set_input_as_handled()
	elif _mouse_swallowed:
		_mouse_swallowed = false
		if not emulated:
			_touch(-1, event.position, false)
		get_viewport().set_input_as_handled()

func _touch(index: int, point: Vector2, pressed: bool) -> void:
	if pressed:
		var target := hit(point)
		if target.is_empty():
			return
		_fingers[index] = target
		_taps.erase(index)
		if target in ["stick", "body"] and body_at(point) != "":
			_taps[index] = {"action": body_at(point), "at": point, "time": Time.get_ticks_msec()}
		if target == "orders":
			_order_time = Time.get_ticks_msec()
			_order_open = false
			_order_point = point
		elif target == "body":
			pass
		elif target == "menu":
			drawer_open = not drawer_open
			if drawer_open:
				_release_pad_buttons()
		elif target == "stick":
			_stick_center = point
			_move_stick(point)
		else:
			_phase_point = point
			_press(target)
		get_viewport().set_input_as_handled()
	elif _fingers.has(index):
		var target: String = _fingers[index]
		_fingers.erase(index)
		if target == "stick":
			_move_stick(_stick_center)
		elif target == "orders":
			_order_point = point
			_give_order()
		elif target == PHASE_BLOW:
			_held.erase(PHASE_BLOW)
			if _on_button(PHASE_BLOW, point):
				_tap_key("glitch_evade")
			elif _on_button("attack", point):
				_phase_blow()
		elif target not in ["menu", "body", "used"]:
			_release(target)
		if _taps.has(index):
			var tap: Dictionary = _taps[index]
			_taps.erase(index)
			if Time.get_ticks_msec() - int(tap["time"]) <= TAP_MSEC and point.distance_to(tap["at"]) <= TAP_SLACK:
				_tap_key(String(tap["action"]))
		get_viewport().set_input_as_handled()

func _tap_key(action: String) -> void:
	_send(action, true)
	_send(action, false)

## The finger that began on Phase has moved. On Hit it strikes, once: the finger
## then holds nothing until it lifts.
func _slide_phase(index: int, point: Vector2) -> void:
	_phase_point = point
	if _on_button("attack", point):
		_fingers[index] = "used"
		_held.erase(PHASE_BLOW)
		_phase_blow()

func _phase_blow() -> void:
	_tap_key("glitch_phase")
	_tap_key("attack")

func _on_button(action: String, point: Vector2) -> bool:
	for button: Array in pad_buttons():
		if button[0] == action:
			return point.distance_to(button[3]) <= float(button[4]) + HIT_MARGIN
	return false

func _move_orders(point: Vector2) -> void:
	_order_point = point
	if point.distance_to(ORDER_CENTER) >= ORDER_PULL:
		_order_open = true

## The finger lifted from the orders button. Lifting back on the button after
## the orders have opened changes nothing.
func _give_order() -> void:
	var order := ""
	if _order_open or _order_point.distance_to(ORDER_CENTER) >= ORDER_PULL:
		order = order_at(_order_point)
	elif Time.get_ticks_msec() - _order_time < TAP_MSEC:
		order = "attack" if party_order() == "follow" else "follow"
	_order_open = false
	if order != "":
		_tap_key(String(ORDER_CHOICES[order][0]))

func _move_stick(point: Vector2) -> void:
	var offset := point - _stick_center
	if offset.length() > STICK_RADIUS:
		offset = offset.normalized() * STICK_RADIUS
	_stick_vector = offset / STICK_RADIUS
	_set_axis("move_left", maxf(0.0, -_stick_vector.x))
	_set_axis("move_right", maxf(0.0, _stick_vector.x))
	_set_axis("move_up", maxf(0.0, -_stick_vector.y))
	_set_axis("move_down", maxf(0.0, _stick_vector.y))

## A direction is pressed with an event once it passes the dead zone, so
## handlers that wait for a key press see one; after that only its strength
## changes. Below the dead zone it is released with an event.
func _set_axis(action: String, strength: float) -> void:
	var down := strength >= STICK_DEAD_ZONE
	var was_down := bool(_stick_actions.get(action, false))
	if down and not was_down:
		_stick_actions[action] = true
		_send(action, true, strength)
	elif down:
		Input.action_press(action, strength)
	elif was_down:
		_stick_actions[action] = false
		_send(action, false)

func _press(action: String) -> void:
	_held[action] = int(_held.get(action, 0)) + 1
	if _held[action] == 1:
		if action == PHASE_BLOW:
			return
		_send(action, true)

func _release(action: String) -> void:
	if not _held.has(action):
		return
	_held[action] = int(_held[action]) - 1
	if _held[action] <= 0:
		_held.erase(action)
		_send(action, false)

func _send(action: String, pressed: bool, strength: float = 1.0) -> void:
	if not InputMap.has_action(action):
		return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = strength if pressed else 0.0
	Input.parse_input_event(event)

## Lets go of the joystick and the right-hand buttons, as when they hide.
## The menu, Esc and drawer fingers stay.
func _release_buttons() -> void:
	var pad_actions := {}
	for button: Array in FOOT_BUTTONS + SIDE_BUTTONS.values() + MULTIPLY_BUTTONS.values() + OWN_MOVE_BUTTONS.values() + SHIP_BUTTONS + SPECIAL_BUTTONS.values():
		pad_actions[String(button[0])] = true
	for action: String in PartyTouch.SELECT_ACTIONS:
		pad_actions[action] = true
	_taps.clear()
	_order_open = false
	for index: int in _fingers.keys():
		var target: String = _fingers[index]
		if target in ["stick", "orders", "body"] or pad_actions.has(target):
			_fingers.erase(index)
			if pad_actions.has(target):
				_release(target)
	_stick_center = STICK_HOME
	_move_stick(STICK_HOME)

## Lets go of the right-hand buttons only, as when the drawer covers them.
func _release_pad_buttons() -> void:
	var pad_actions := {}
	for button: Array in FOOT_BUTTONS + SIDE_BUTTONS.values() + MULTIPLY_BUTTONS.values() + OWN_MOVE_BUTTONS.values() + SHIP_BUTTONS + SPECIAL_BUTTONS.values():
		pad_actions[String(button[0])] = true
	for index: int in _fingers.keys():
		var target: String = _fingers[index]
		if target == "orders":
			_fingers.erase(index)
			_order_open = false
		elif pad_actions.has(target):
			_fingers.erase(index)
			_release(target)

func _exit_tree() -> void:
	for index: int in _fingers.keys():
		var target: String = _fingers[index]
		if target not in ["stick", "menu", "orders", "body", "used"]:
			_release(target)
	_fingers.clear()
	_move_stick(_stick_center)

# ---------- drawing ----------

func _draw_controls() -> void:
	var font := ThemeDB.fallback_font
	_round_button(MENU_CENTER, MENU_RADIUS, "", "", drawer_open, font)
	for row in [-4.0, 0.0, 4.0]:
		_root.draw_line(MENU_CENTER + Vector2(-6, row) * SCALE, MENU_CENTER + Vector2(6, row) * SCALE, INK if drawer_open else TEXT, 1.5)
	_round_button(ESC_BUTTON[3], ESC_BUTTON[4], ESC_BUTTON[1], "", _held.has("pause"), font)
	if drawer_open:
		for entry: Array in _drawer_rects:
			var rect: Rect2 = entry[2]
			var held := _held.has(entry[0])
			_root.draw_rect(rect, GOLD if held else DRAWER_INK)
			_root.draw_rect(rect, LINE, false, 1.0)
			_text(rect.get_center() + Vector2(0, 4.0 * SCALE), _drawer_label(entry), roundi(10 * SCALE), font, INK if held else TEXT)
	if not pad_visible:
		return
	_draw_faces()
	var stick_held := _fingers.values().has("stick")
	var center := _stick_center if stick_held else STICK_HOME
	_root.draw_circle(center, STICK_RADIUS, INK)
	_root.draw_arc(center, STICK_RADIUS, 0.0, TAU, 48, LINE, 1.5)
	_root.draw_circle(center + _stick_vector * STICK_RADIUS, KNOB_RADIUS, GOLD if stick_held else LINE)
	var order := party_order()
	if order != "":
		_round_button(ORDER_CENTER, ORDER_RADIUS, String(ORDER_CHOICES[order][1]) if ORDER_CHOICES.has(order) else "Orders", "", _order_held(), font)
		if _order_held() and _order_open:
			for choice: String in ORDER_CHOICES:
				_round_button(order_center(choice), ORDER_RADIUS, ORDER_CHOICES[choice][1], "", order_at(_order_point) == choice, font)
	if drawer_open:
		return
	for button: Array in pad_buttons():
		if button[0] == PHASE_BLOW:
			_draw_slide(button)
		_round_button(button[3], button[4], button[1], button[2], _held.has(button[0]), font)

## The way from Phase to Hit: a small arrow beside Phase, and while a finger
## holds Phase a gold line from it to the finger and a gold ring round Hit.
func _draw_slide(phase: Array) -> void:
	var hit_button: Array = pad_buttons()[0]
	var way: Vector2 = ((hit_button[3] as Vector2) - (phase[3] as Vector2)).normalized()
	var tip: Vector2 = phase[3] + way * (float(phase[4]) + 7.0)
	_root.draw_colored_polygon(PackedVector2Array([tip, tip - way * 6.0 + way.orthogonal() * 4.0, tip - way * 6.0 - way.orthogonal() * 4.0]), GOLD if _held.has(PHASE_BLOW) else LINE)
	if _held.has(PHASE_BLOW):
		_root.draw_line(phase[3], _phase_point, GOLD, 4.0)
		_root.draw_arc(hit_button[3], float(hit_button[4]) + 2.0, 0.0, TAU, 40, GOLD, 3.0)

## One face for each body the player can be in, with its health under it. The
## body they are in has a gold ring; someone who is down is grey.
func _draw_faces() -> void:
	var people := party_members()
	for i in people.size():
		var member: Dictionary = people[i]
		var center := face_center(i, people.size())
		_root.draw_circle(center, FACE_RADIUS, DRAWER_INK)
		var sprite := (member["body"] as Node2D).get("_sprite") as Sprite2D
		if sprite != null and sprite.texture != null:
			var head := PartyTouch.head_region(sprite.texture)
			var size := sprite.texture.get_size()
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for step in 24:
				var way := Vector2.from_angle(TAU * step / 24.0)
				points.append(center + way * (FACE_RADIUS - 1.0))
				uvs.append((head.get_center() + way * head.size * 0.5) / size)
			_root.draw_polygon(points, PackedColorArray([Color(0.35, 0.35, 0.4) if member["down"] else Color.WHITE]), uvs, sprite.texture)
		_root.draw_arc(center, FACE_RADIUS, 0.0, TAU, 32, Color(GOLD, 1.0) if member["active"] else LINE, 2.5 if member["active"] else 1.2)
		var bar := Rect2(center + Vector2(-12, FACE_RADIUS + 2.0), Vector2(24, 3))
		_root.draw_rect(bar.grow(1.0), DRAWER_INK)
		if not member["down"]:
			_root.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(member["health"]) / maxf(1.0, float(member["max_health"])), 0.0, 1.0), bar.size.y)), Color("d9534f"))

## In Opto's body the three ground powers' buttons are his shield shapes.
func _drawer_label(entry: Array) -> String:
	var world := get_tree().get_first_node_in_group("game_world")
	var opto: Variant = world.get("party_opto") if world != null else null
	if is_instance_valid(opto) and opto.get("controlled") and opto.get("shapes") != null:
		for shape: String in OptoShapes.ACTION:
			if OptoShapes.ACTION[shape] == entry[0] and opto.shapes.knows(shape):
				return shape.capitalize()
	return String(entry[1])

func _round_button(center: Vector2, radius: float, label: String, hint: String, held: bool, font: Font) -> void:
	_root.draw_circle(center, radius, GOLD if held else INK)
	_root.draw_arc(center, radius, 0.0, TAU, 32, LINE, 1.5)
	var size := roundi((12 if radius >= 20.0 * SCALE else 10) * SCALE)
	while size > 8 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > radius * 1.8:
		size -= 1
	var colour := INK if held else TEXT
	if hint.is_empty():
		_text(center + Vector2(0, size * 0.35), label, size, font, colour)
	else:
		_text(center + Vector2(0, 1), label, size, font, colour)
		_text(center + Vector2(0, roundi(8 * SCALE) + 1.0), hint, roundi(8 * SCALE), font, colour)

func _text(baseline_center: Vector2, text: String, size: int, font: Font, colour: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_root.draw_string(font, baseline_center - Vector2(width * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
