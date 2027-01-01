extends GameWorld

const MAP := "res://maps/oliver.tmj"
const Approach := preload("res://scripts/world/oliver_approach.gd")
const WARNED := "oliver_warned"
const CLEARED := "oliver_cleared"
const DOCKED := "oliver_docked"
const BOARDED := "oliver_boarded"
const DISMISSED := "oliver_dismissed"
const HANGAR := "oliver_hangar"
const LANDED := "oliver_elektrika"
const Escape := preload("res://scripts/world/oliver_escape.gd")
const CUT := "oliver_cut"
const MET := "oliver_met"
const SAVED := "oliver_bubble_rescue"
const Duel := preload("res://scripts/world/oliver_duel.gd")
var duel: Duel
var retrying := false
var flight: Approach
var escape: Escape
var shot: Camera2D
var transport: Node2D
var field_ship: Sprite2D
var rotor: Node2D
var stars: EscortFlight.Stars
var fracture: Line2D

const EXCHANGE := [
	["Oliver", "Did you really think you could play games with the Republic and get away with it?"],
	["Oliver", "Can they walk?"],
	["You", "You cut their ship in half."],
	["Oliver", "I know. Can they walk?"],
	["You", "Stay away from them."],
	["Oliver", "Then come with me."],
	["You", "You'd start a war with Engineeria just to take us in?"],
	["Oliver", "I came here to win the war we're already fighting."],
	["Oliver", "New Republic will win."],
]

var markers := {}
var area := "lock"
var people := {}
var village := preload("res://scripts/world/elektrika_village.gd").new()
var entrance: Tween
var phoenix_position: Vector2

func _ready() -> void:
	add_to_group("game_world")
	phoenix_position = GameState.player_position
	tiled_loader = TiledLoader.new()
	add_child(tiled_loader)
	if not tiled_loader.load_map(MAP):
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	for layer: Dictionary in data.layers:
		if layer.name == "Markers":
			for point: Dictionary in layer.objects:
				markers[point.name] = Vector2(point.x, point.y)
	actors_root = Node2D.new()
	add_child(actors_root)
	_spawn_player(markers.boarding, "res://art/concepts/source/player.png")
	stars = EscortFlight.Stars.new()
	stars.position = markers.escort_rect_origin
	stars.z_index = -15
	add_child(stars)
	_spot("escort_helm_at", "Talk to Veki", "iskra/npcs/veki", _helm)
	_spot("escort_donat_at", "Talk to Donat", "smokva/donat", _say.bind([["Donat", "I was watching the windows too. For a while there I could see the man sitting behind one."]]))
	_spot("escort_opto_at", "Talk to Opto", "skamp/opto", _say.bind([["Opto", "If they ask why we stole a Republic ship, tell them we asked for ours back first."]]))
	_spot("escort_ramp_at", "Board the Engineerian ship", "", _board)
	_spot("passage", "Go to the assembly hall", "", _enter.bind("hall", "entry"))
	_spot("back", "Return to the docking lock", "", _enter.bind("lock", "passage"))
	_spot("watch", "Talk to the watch officer", "engineeria/port_dispatcher", _say.bind([["Watch officer", "Through the blue door on the left. The commander is under the ship's crest."]]))
	_spot("radio", "Listen to the radio", "", _say.bind([["Radio", "Another Republic escort, bearing zero nine. No reply yet."]]))
	_spot("commander", "Talk to the commander", "engineeria/port_captain", _meeting)
	_spot("officer", "Talk to the officer", "engineeria/port_dispatcher", _say.bind([["Officer", "Did you bring a second ship? The watch keeps asking me."]]))
	_spot("donat", "Talk to Donat", "smokva/donat", _say.bind([["Donat", "I promised the old man I'd come back and read the rest of the book with him."]]))
	_spot("opto", "Talk to Opto", "skamp/opto", _say.bind([["Opto", "A gear on the floor, a gear on the ship. I bet their bread has teeth."]]))
	_spot("veki", "Talk to Veki", "iskra/npcs/veki", _say.bind([["Veki", "I left the engine running. Force of habit."]]))
	_spot("istrator", "Face Oliver", "oliver/oliver_dragging", _exchange)
	people.istrator.sprite.position.x = -12
	_spot("to_bay", "Enter the boarding deck", "", _boarding_deck)
	_spot("bay_veki", "Join the others", "iskra/npcs/veki", _reunion)
	_spot("bay_donat", "Talk to Donat", "smokva/donat", _say.bind([["Donat", "That one's ours. I can still see the dent we put in the ramp."]]))
	_spot("bay_opto", "Talk to Opto", "skamp/opto", _say.bind([["Opto", "Look at all the little wheels on that crane. It can lift the whole ship!"]]))
	_spot("bay_officer", "Talk to the deck officer", "engineeria/port_dispatcher", _say.bind([["Officer", "Your pilot's by the gold escort. We towed it in from the lock."]]))
	_spot("field_veki", "Talk to Veki", "iskra/npcs/veki", _say.bind([["Veki", "I've got the radio on the cruiser's frequency. I'll call you if I hear anything."]]))
	_spot("field_donat", "Talk to Donat", "smokva/donat", _say.bind([["Donat", "He sent me across first. I thought he was right behind me."]]))
	_spot("field_keeper", "Talk to the engineer", "engineeria/port_foreman", _say.bind([["Engineer", "Our school has the biggest aerial in the valley. I'll ask them to listen too."]]))
	field_ship = Sprite2D.new()
	field_ship.texture = preload("res://assets/art/oliver/escort_stolen.png")
	field_ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	field_ship.position = markers.elektrika_rect_origin + Vector2(170, 192)
	add_child(field_ship)
	rotor = preload("res://scripts/world/elektrika_wind.gd").new()
	rotor.position = markers.elektrika_rect_origin
	add_child(rotor)
	add_child(village)
	village.setup(self)
	village.hide()

func _spot(id: String, prompt: String, art: String, action: Callable) -> void:
	var path := "res://assets/art/%s.png" % art if art != "" else ""
	var spot := LastaFlightWorld.Talker.new(id, prompt, path, markers[id], action)
	actors_root.add_child(spot)
	people[id] = spot

func cinematic_active() -> bool:
	return (flight == null or not flight.steering) and not player.is_physics_processing()

func only_walk_and_talk() -> bool:
	return duel == null or duel.boss.stopped

func _has(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id)

func _mark(id: String) -> void:
	if not _has(id):
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func capture_player_position() -> void:
	GameState.player_position = phoenix_position
	GameState.oliver_position = [player.position.x, player.position.y]

func _checkpoint(id: String) -> void:
	_mark(id)
	capture_player_position()
	GameState.save_game(false)
	_ui().refresh_location()

func _rect(id: String) -> Rect2:
	var start: Vector2 = markers[id + "_rect_origin"]
	return Rect2(start, markers[id + "_rect_end"] - start)

func refresh_camera() -> void:
	var rect := _rect(area)
	var extra := (get_viewport_rect().size / _camera.zoom - rect.size).max(Vector2.ZERO) / 2
	_camera.limit_left = int(rect.position.x - extra.x)
	_camera.limit_top = int(rect.position.y - extra.y)
	_camera.limit_right = int(rect.end.x + extra.x)
	_camera.limit_bottom = int(rect.end.y + extra.y)
	_camera.reset_smoothing()

func _place(id: String, at: Vector2) -> void:
	area = id
	village.enter(id)
	_camera.offset = Vector2.ZERO
	rotor.visible = id == "elektrika"
	people.to_bay.visible = _has(DISMISSED)
	for key in ["donat", "veki", "opto", "commander"]:
		people[key].visible = not _has(DISMISSED)
	show()
	# Sweeping a kinematic body between distant decks visits every intervening wall.
	PhysicsServer2D.body_set_mode(player.get_rid(), PhysicsServer2D.BODY_MODE_STATIC)
	player.position = at
	player.force_update_transform()
	PhysicsServer2D.body_set_mode(player.get_rid(), PhysicsServer2D.BODY_MODE_KINEMATIC)
	player.velocity = Vector2.ZERO
	refresh_camera()
	if _ui() != null:
		_ui().refresh_location()

func _enter(id: String, point: String) -> void:
	_place(id, markers[point])
	_checkpoint(BOARDED)

func apply_loaded_state() -> void:
	_end_escape()
	_end_flight()
	_clear_duel()
	_mark(TouchWorld.OLIVER_FLAG)
	_settle()
	var saved := GameState.oliver_position
	var at := Vector2(saved[0], saved[1]) if saved.size() == 2 else Vector2.ZERO
	var id := "lock"
	var fallback: Vector2 = markers.boarding
	if _has(LANDED):
		id = "elektrika"
		fallback = markers.land
		for room: String in village.TITLES:
			if _rect(room).has_point(at):
				id = room
				break
	elif _has(CUT):
		id = "wreck"
		at = markers.rise
	elif _has(HANGAR):
		id = "bay"
		fallback = markers.bay_entry
	elif not _has(BOARDED):
		id = "escort"
		fallback = markers.escort_veki_talk_at
	elif _rect("hall").has_point(at):
		id = "hall"
	if not _rect(id).has_point(at):
		at = fallback
	_place(id, tiled_loader.nearest_walkable_position(at))
	_open.call_deferred()

func _open() -> void:
	if _has(LANDED):
		return
	if _has(SAVED):
		_leave()
	elif _has(MET):
		_start_duel()
	elif not _has(BOARDED):
		_sync_escort()
		if _has(CLEARED) and not _has(DOCKED):
			_exterior()
			_steer()
		elif not _has(WARNED):
			_say([
				["Veki", "We had company out of Touch. Republic escort. I lost them over the grain barges."],
				["Donat", "How long were they behind us?"],
				["Veki", "Long enough for me to count their windows. Take the helm for a minute, will you? I've got a call coming in."],
			], _checkpoint.bind(WARNED))
	elif _has(CUT):
		_arrival()

func _sync_escort() -> void:
	stars.visible = not _has(DOCKED)
	people.escort_ramp_at.visible = _has(DOCKED)
	people.escort_donat_at.visible = not _has(DOCKED)
	people.escort_opto_at.visible = not _has(DOCKED)
	people.escort_helm_at.title = "Talk to Veki" if _has(DOCKED) else "Take the helm"

func _helm() -> void:
	if _has(DOCKED):
		_say([["Veki", "Down the ramp, past the hold. I'll be right behind you."]])
		return
	_exterior()
	flight.intercepted.connect(_hail, CONNECT_ONE_SHOT)
	flight.intercept()

func _exterior() -> void:
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	flight = Approach.new()
	add_child(flight)
	_ui().set_interaction_prompt("")
	_ui().refresh_location()

func _end_flight() -> void:
	if flight != null:
		flight.camera.enabled = false
		flight.queue_free()
		flight = null
		_camera.make_current()
	if fracture != null:
		fracture.queue_free()
		fracture = null
	player.set_physics_process(true)
	player.set_process_unhandled_input(true)
	for id in ["bay_donat", "bay_opto", "bay_veki", "bay_officer"]:
		people[id].position = markers[id]
		people[id].rotation = 0

func _hail() -> void:
	_say([
		["Commander", "Republic escort, cut your engines. You're entering Engineerian space in a military vessel. State your orders."],
		["You", "We're the Lastans. We stole this escort getting off Greblo's cruiser. We were the prisoners."],
		["Commander", "The Lastans? ... Bring her alongside. Dock at the aft lock. I'll hear the rest in person."],
	], _steer)

func _steer() -> void:
	flight.docked.connect(_dock, CONNECT_ONE_SHOT)
	flight.steering = true
	_checkpoint(CLEARED)

func _dock() -> void:
	_end_flight()
	_mark(DOCKED)
	_sync_escort()
	_checkpoint(DOCKED)
	_say([["Veki", "Clamps are on. Donat and Opto are across. The ramp's open at the back of the hold."]])

func _board() -> void:
	if not _has(DOCKED):
		return
	_enter("lock", "boarding")
	_say([["Watch officer", "Welcome aboard. The others went ahead. Take the blue door to your left."]])

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _say(pairs: Array, done: Callable = Callable()) -> void:
	var lines := []
	for pair: Array in pairs:
		var id := String(pair[0]).to_lower()
		var focus: Node2D = player if id == "you" else people.get("istrator" if id == "oliver" else id)
		if flight != null:
			focus = null
		elif area == "bay" and id != "you":
			focus = people.get("bay_" + id)
		elif area == "elektrika" and id != "you":
			focus = people.get("field_keeper" if id == "engineer" else "field_" + id)
		elif area == "duel":
			focus = null
		elif area == "escort" and id != "you":
			focus = people.get("escort_helm_at" if id == "veki" else "escort_" + id + "_at")
		elif id == "watch officer":
			focus = people.watch
		lines.append({"speaker":pair[0], "text":pair[1], "focus":focus})
	_ui().play_scene(lines, done)

func _meeting() -> void:
	_place("hall", markers.meeting)
	_say([
		["Commander", "Your pilot says you came from Touch. Last we heard, BugBeard had the harbour."],
		["Donat", "He doesn't anymore."],
		["Commander", "Then the next grain ship can make it through. Thank you."],
		["Commander", "You're cleared for Engineeria. Your escort is on the boarding deck, through the west door."],
	], _dismiss)

func _dismiss() -> void:
	_checkpoint(DISMISSED)
	_place("hall", markers.meeting)

func _boarding_deck() -> void:
	if _has(DISMISSED):
		_place("bay", markers.bay_entry)
		_checkpoint(HANGAR)

func _reunion() -> void:
	_place("bay", markers.bay_chat)
	_say([
		["Veki", "We actually made it."],
		["Donat", "You sound surprised."],
		["Veki", "We broke out of prison, stole a ship and picked a fight with BugBeard. Yes, Donat. I'm surprised."],
		["Opto", "What's the first thing you're going to do in Engineeria?"],
		["You", "Sleep."],
		["Donat", "Good plan."],
		["Officer", "Another Republic escort? How many of you are there?"],
		["Veki", "...That's the one that followed us from Touch."],
	], _strike)

func _strike() -> void:
	_exterior()
	flight.intercepted.connect(func() -> void:
		_say([["Officer", "A man on the roof. He's drawing a—"]], flight.strike), CONNECT_ONE_SHOT)
	flight.split.connect(_tear_deck, CONNECT_ONE_SHOT)
	flight.pursue()

func _tear_deck() -> void:
	_end_flight()
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	fracture = Line2D.new()
	fracture.z_index = 3600
	fracture.default_color = Color("fff6ac")
	fracture.width = 3
	fracture.position = markers.bay_rect_origin
	fracture.points = PackedVector2Array([Vector2(350, 0), Vector2(350, 0)])
	add_child(fracture)
	entrance = create_tween()
	entrance.tween_method(func(t: float) -> void: fracture.set_point_position(1, Vector2(350, 320 * t)), 0.0, 1.0, 0.26)
	entrance.tween_callback(func() -> void:
		GameAudio.play("blast")
		screen_flash(Color(1.0, 0.87, 0.45, 0.65), 0.3))
	entrance.tween_property(fracture, "width", 51.0, 0.45)
	for id in ["bay_donat", "bay_opto", "bay_veki", "bay_officer"]:
		var body: Node2D = people[id]
		entrance.parallel().tween_property(body, "position", body.position + Vector2(33 if body.position.x > fracture.position.x + 350 else -40, 8), 0.38)
		entrance.parallel().tween_property(body, "rotation", -PI / 2, 0.38)
	entrance.parallel().tween_property(player, "position", player.position + Vector2(-32, -6), 0.4)
	entrance.parallel().tween_property(player, "rotation", -PI / 2, 0.4)
	entrance.tween_callback(_break_ship)

func _break_ship() -> void:
	_end_flight()
	_place("wreck", markers.rise)
	_checkpoint(CUT)
	_arrival()

func frame_action(at: Vector2, width: float) -> void:
	if shot == null:
		shot = Camera2D.new()
		add_child(shot)
	shot.position = at
	shot.zoom = Vector2.ONE * get_viewport_rect().size.x / width
	shot.make_current()

func _release_camera() -> void:
	if shot != null:
		shot.enabled = false
		shot.queue_free()
		shot = null
		_camera.make_current()

func _arrival() -> void:
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	var origin: Vector2 = markers.wreck_rect_origin
	var oliver: Node2D = people.istrator
	oliver.position = origin + Vector2(468, 75)
	oliver.sprite.texture = preload("res://assets/art/oliver/oliver.png")
	oliver.sprite.position.y = -35
	var blade := Sprite2D.new()
	blade.texture = preload("res://assets/art/oliver/light_sword_b.png")
	blade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	blade.offset.x = 17
	blade.position = Vector2(6, -9)
	blade.rotation = 0.83
	oliver.add_child(blade)
	people.bay_donat.position = origin + Vector2(191, 188)
	people.bay_donat.rotation = -PI / 2
	people.bay_opto.position = origin + Vector2(288, 234)
	people.bay_veki.position = origin + Vector2(617, 225)
	player.rotation = -PI / 2
	frame_action(origin + Vector2(358, 101), 434)
	entrance = create_tween()
	for offset in [Vector2(7, -5), Vector2(-5, 3), Vector2(3, -2), Vector2.ZERO]:
		entrance.tween_property(shot, "offset", offset, 0.065)
	entrance.tween_property(player, "rotation", 0.0, 0.45)
	entrance.tween_property(oliver, "position", origin + Vector2(459, 54), 0.49)
	entrance.tween_property(oliver, "position", origin + Vector2(352, 151), 1.15).set_trans(Tween.TRANS_SINE)
	entrance.parallel().tween_property(shot, "position", origin + Vector2(279, 165), 1.15)
	entrance.tween_property(oliver, "position", origin + Vector2(347, 176), 0.22)
	entrance.tween_callback(func() -> void:
		GameAudio.play("hit")
		blade.queue_free()
		oliver.sprite.texture = preload("res://assets/art/oliver/oliver_dragging.png")
		oliver.sprite.position.y = -38)
	entrance.tween_property(oliver, "position", markers.istrator, 0.9)
	entrance.tween_callback(_recognition)

func _settle() -> void:
	if entrance != null:
		entrance.kill()
	_release_camera()
	if transport != null:
		transport.queue_free()
		transport = null
	_camera.offset = Vector2.ZERO
	player.rotation = 0.0
	player.visible = true
	people.field_donat.show()
	people.field_veki.show()
	people.istrator.position = markers.istrator
	for child in people.istrator.get_children():
		if child != people.istrator.sprite:
			child.queue_free()

func _recognition() -> void:
	_ui().play_scene([
		{"speaker":"Officer", "text":"It's First Istrator Oliver. We're doomed."},
		{"speaker":"Commander", "text":"Get the wounded out."},
	], _exchange)

func _exchange() -> void:
	_say(EXCHANGE, _challenge)

func _challenge() -> void:
	var origin: Vector2 = markers.wreck_rect_origin
	var donat: Node2D = people.bay_donat
	var opto: Node2D = people.bay_opto
	transport = OptoFighter.OptoShield.ball_shape(22)
	transport.z_index = 3500
	transport.position = donat.position + Vector2.LEFT * 11
	add_child(transport)
	GameAudio.play("swing")
	entrance = create_tween()
	entrance.tween_property(opto, "position", origin + Vector2(228, 213), 0.35)
	entrance.tween_property(donat, "position", origin + Vector2(656, 228), 1.35)
	entrance.parallel().tween_property(transport, "position", origin + Vector2(645, 228), 1.35)
	entrance.parallel().tween_property(shot, "position", origin + Vector2(579, 194), 1.35)
	entrance.tween_property(transport, "scale", Vector2.ZERO, 0.17)
	entrance.tween_property(shot, "position", origin + Vector2(277, 156), 0.55)
	entrance.tween_callback(_begin_fight)

func _begin_fight() -> void:
	_settle()
	_end_flight()
	_checkpoint(MET)
	_start_duel()

func _start_duel() -> void:
	if duel != null:
		return
	_place("duel", markers.stand)
	player.respawn_position = markers.stand
	player.respawn_notice = "Oliver knocked you down. Try again."
	duel = Duel.new()
	add_child(duel)
	duel.start(self, markers.duel_rect_origin, markers.oliver)
	_ui().refresh_location()

func _clear_duel() -> void:
	retrying = false
	if duel != null:
		duel.clear()
		duel = null

func fight_blocks_reload() -> bool:
	return retrying

func _on_player_respawned() -> void:
	if duel == null:
		super._on_player_respawned()
		return
	duel.boss.stopped = true
	retrying = true
	_retry.call_deferred()

func _retry() -> void:
	if not retrying:
		return
	_clear_duel()
	_say([["", "Step clear of the red line, then strike while the blade is stuck."]], _start_duel)

func _rescued() -> void:
	_checkpoint(SAVED)
	_leave()

func _leave() -> void:
	_release_camera()
	_clear_duel()
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	escape = Escape.new()
	add_child(escape)
	escape.arrived.connect(_land, CONNECT_ONE_SHOT)
	escape.start()
	_ui().refresh_location()

func _end_escape() -> void:
	if escape != null:
		escape.camera.enabled = false
		escape.queue_free()
		escape = null
		_camera.make_current()
	if field_ship != null:
		field_ship.position = markers.elektrika_rect_origin + Vector2(170, 192)

func _land() -> void:
	_end_escape()
	_place("elektrika", markers.land)
	player.hide()
	people.field_veki.hide()
	people.field_donat.hide()
	var final := field_ship.position
	field_ship.position += Vector2(-220, -144)
	entrance = create_tween()
	entrance.tween_property(field_ship, "position", final, 1.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	entrance.tween_callback(func() -> void:
		player.show()
		people.field_veki.show()
		people.field_donat.show()
		player.set_physics_process(true)
		player.set_process_unhandled_input(true)
		_checkpoint(LANDED)
		_say([["Veki", "Elektrika. We're on Engineerian soil."],
			["You", "Did you see him get out?"],
			["Veki", "I saw three flashes. Then I lost the cruiser on the scope."],
			["Donat", "Keep the radio on."]]))

func location_title() -> String:
	if area in village.TITLES:
		return village.TITLES[area]
	if escape != null:
		return "DEPARTURE"
	if area == "bay":
		return "BOARDING DECK"
	if area == "elektrika":
		return "ELEKTRIKA"
	if flight != null:
		return "ENGINEERIA"
	if area == "escort":
		return "STOLEN ESCORT"
	return {"lock":"DOCKING LOCK", "hall":"ASSEMBLY HALL", "wreck":"WRECK", "duel":"BROKEN HULL"}[area]

func story_status_text() -> String:
	if _has(LANDED):
		if area == "town":
			return "Alderstream tram" if village.riding else "Green T signs mark tram stops. The meadow is south of the fields."
		if area in ["lab", "smith"]:
			return "Ladder on the right. Exit on the green mat."
		return "Cross the bridge to Alderstream. Veki is listening for a signal."
	if _has(SAVED):
		return "Veki is taking the escort to Elektrika."
	if area == "duel" and duel != null and duel.boss.stopped:
		return "Opto is holding Oliver back."
	if area == "duel":
		return "Sidestep red. Strike when the sword sticks."
	if flight != null:
		if area == "bay":
			return "A second Republic escort is approaching."
		return "Steer into the gold ring under the aft engines." if flight.steering else "The Engineerian warship is hailing you."
	if area == "escort":
		return "Board through the ramp in the lower left of the hold." if _has(DOCKED) else "Take the helm beside Veki on the right."
	if area == "wreck" and not _has(MET):
		return "Donat is down. Get between him and the breach."
	if area == "wreck":
		return "Oliver stands between you and the escort."
	if area == "bay":
		return "Join Veki by the gold escort on the right."
	if area == "hall" and _has(DISMISSED):
		return "Take the west door to the boarding deck."
	if area == "hall":
		return "Meet the commander by the gear in the middle of the hall."
	return "Go through the blue door on the left to the assembly hall."
