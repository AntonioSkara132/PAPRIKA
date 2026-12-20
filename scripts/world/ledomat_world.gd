class_name LedomatWorld
extends GameWorld

## Ledomat, a harbour town on one of Breecia's ice planets: one street of red
## houses, a stone quay and the frozen harbour. Built by
## tools/build_ledomat_world.py from the approved sheet
## (tools/create_ledomat_concept.py). Only the part Donat's scene needs is
## built (user, 2026-11-25).
##
## Played as Donat (step 4 after Krpa): the MC is not here. The player's own
## body stays hidden at Donat's feet with its collision off, and
## TravelParty.player_playable is off, so 1 does nothing and every key goes to
## Donat (DonatFighter, controlled).
##
## The story, each step a flag with FLAG_PREFIX in
## GameState.defeated_persistent_enemies, so a save at any step loads there:
##  1. "arrived": Donat came in on a fish freighter and wants a ship home to
##     the Sea of Propuh.
##  2. "inn_asked", "master_asked": the captains in the inn Pod Sidrom will not
##     take a hacker, and the harbour master wants papers Donat does not have.
##     After either, the hauler's captain Lojzo will talk.
##  3. "deal": Lojzo takes half the fare and tells him to wait by the fishing
##     huts on the ice after dark. Night falls.
##  4. "ambush": at the huts the Bailiff, Two-Tone and the Sleeper come out
##     (LedomatHackers), all three at once. If Donat goes down the fight
##     starts again from the foot of the ice ramp. Stepping into an ice hole
##     costs HOLE_DAMAGE and puts him back where he last stood clear of it.
##  5. "fight_won": the arrest order with Gregorio's seal falls out of the
##     Bailiff's coat.
##  6. "captain_caught": Donat makes Lojzo fly him to Phoenix. The next part is
##     not built yet.

const MAP := "res://maps/ledomat.tmj"
const ART := "res://assets/art/ledomat/"
const FLAG_PREFIX := "ledomat_"
const STORY_PREFIX := "story_ledomat_"
const OUTSIDE_RECT := Rect2(0, 0, 1024, 704)
## Where the street ends and the quay starts, and where the ice starts (y).
const QUAY_Y := 300.0
const ICE_Y := 420.0
const DONAT_HEALTH := 700
const DONAT_ARMOR := 4
const DONAT_SPEED := 92.0
const HOLE_DAMAGE := 40
## A body is in a hole when its feet are inside this share of the hole's radii.
const HOLE_SHARE := 0.8
## Clear of every hole by this many radii, a place counts as safe to come back to.
const HOLE_CLEAR := 1.8
const AMBUSH_RADIUS := 70.0
const EVENING := Color(0.92, 0.88, 0.98)
const NIGHT := Color(0.58, 0.63, 0.84)
## The fishing huts on the ice (left edge, bottom row), as placed by
## tools/create_ledomat_concept.py HUTS. At night each has a lit door and a
## warm light round it, so the fight by the huts is easy to see.
const HUTS := [Vector2(150, 600), Vector2(236, 640), Vector2(96, 662), Vector2(300, 580)]
const HUT_LIGHT := Color(1.0, 0.72, 0.38)
const HUT_LIGHT_RADIUS := 90.0
const WALL_STEP_COST := 4.0
const HOLE_STEP_COST := 40.0
const SNOWFLAKES := 420

const SPOTS := {"inn_door": "Go into the inn"}
const LOOKS := {
	"look_icebreaker": "The icebreaker, red as a fire engine, with BREECIA on the bow in white. Its engines are running; it keeps the channel open day and night.",
	"look_trawler": "A trawler frozen in at the west berth. Its crew have left a radio playing in the wheelhouse.",
	"look_crane": "A harbour crane with a crate of frozen fish still on the hook.",
	"look_warehouse": "SKLADIŠTE 2. Padlocked. Somebody has drawn a phoenix in the frost on the door, and somebody else has rubbed half of it out.",
	"look_channel": "The open channel. Black water, steaming in the cold. Nobody falls in twice.",
	"look_notice": "The notice board: a frost warning, a lost dog, the price of cod. One corner is freshly torn off. A strip of red and white seal wax is still stuck to the pin.",
	"look_holes": "Ice-fishing holes, cut fresh this morning. Thin skins of new ice over black water.",
}
const TOWN_LINES := [
	"Cold enough for you? This is the warm week.",
	"Mind the holes on the ice. The fishermen cut new ones every morning and nobody marks them.",
	"Ships out need the President's stamp now. Since yesterday. Don't ask me why.",
	"The icebreaker runs all night. You get used to the noise. You don't get used to the cold.",
]

var markers: Dictionary = {}
var hazards: Array = []
var party: TravelParty
var donat: DonatFighter
var light: CanvasModulate
var snow: Snowfall
var people: Dictionary = {}
var spots: Dictionary = {}
var beaten: Array[Sprite2D] = []
var _camera_area := ""
var _fighting := false
var _ending := false
var _evade_cut := false
var _safe_at := Vector2.INF
var _hint_shown := false
## The hut lamps (PointLight2D) and the lit doors (ColorRect, a Control), so CanvasItem is their common type.
var hut_lights: Array[CanvasItem] = []

class LedomatSpot extends Node2D:
	signal used(id: String)
	var id := ""
	var text := ""
	func _ready() -> void:
		add_to_group("interactable")
	func get_interaction_text() -> String:
		return text
	func interact(_actor: Node) -> void:
		used.emit(id)

## Snow falling over the whole harbour, slowly drifting east.
class Snowfall extends Node2D:
	var flakes := PackedVector2Array()
	var speeds := PackedFloat32Array()
	var area := Rect2()
	func setup(rect: Rect2, count: int) -> void:
		area = rect
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for i in count:
			flakes.append(Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y)))
			speeds.append(rng.randf_range(14.0, 30.0))
	func _process(delta: float) -> void:
		for i in flakes.size():
			var p := flakes[i] + Vector2(6.0, speeds[i]) * delta
			if p.y > area.end.y:
				p.y = area.position.y
			if p.x > area.end.x:
				p.x = area.position.x
			flakes[i] = p
		queue_redraw()
	func _draw() -> void:
		for p in flakes:
			draw_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.85))

# ---------- setup ----------

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(MAP):
		push_error("Ledomat map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.color = Color("dfe6ef")
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART + "hazards.json"))
	hazards = (parsed as Dictionary).get("holes", []) if parsed is Dictionary else []
	_keep_paths_off_walls()
	_spawn_player(marker("arrival"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Ledomat"
	player.visible = false
	player.collision_layer = 0
	player.collision_mask = 0
	light = CanvasModulate.new()
	light.color = EVENING
	add_child(light)
	snow = Snowfall.new()
	snow.z_index = 4000
	snow.setup(OUTSIDE_RECT, SNOWFLAKES)
	add_child(snow)
	_spawn_hut_lights()
	_spawn_spots()
	_spawn_people()
	_spawn_donat()
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.LEDOMAT_ARRIVAL))

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

## Two-Tone picks the spots for his copies with this.
func walkable(at: Vector2) -> Vector2:
	return _walkable(at)

## Paths keep a cell off walls where the way is wide enough, and go round the
## ice holes: the hackers do not walk into the water.
func _keep_paths_off_walls() -> void:
	var cell := float(tiled_loader.tile_size.x)
	var size := tiled_loader.map_size
	var y := cell * 0.5
	while y < size.y:
		var x := cell * 0.5
		while x < size.x:
			var at := Vector2(x, y)
			if tiled_loader.is_walkable_position(at):
				if hole_at(at, 1.2) >= 0:
					tiled_loader.set_walk_cost(at, HOLE_STEP_COST)
				else:
					for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
						if not tiled_loader.is_walkable_position(at + side * cell):
							tiled_loader.set_walk_cost(at, WALL_STEP_COST)
							break
			x += cell
		y += cell

## The index of the hole `at` is in (within `share` of its radii), or -1.
func hole_at(at: Vector2, share: float = HOLE_SHARE) -> int:
	for i in hazards.size():
		var h: Array = hazards[i]
		var off := (at - Vector2(h[0], h[1])) / Vector2(h[2], h[3])
		if off.length() < share:
			return i
	return -1

func _spawn_hut_lights() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.45, Color(1, 1, 1, 0.55))
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 128
	glow.height = 128
	for at: Vector2 in HUTS:
		var lamp := PointLight2D.new()
		lamp.name = "HutLight"
		lamp.texture = glow
		lamp.texture_scale = HUT_LIGHT_RADIUS * 2.0 / 128.0
		lamp.color = HUT_LIGHT
		lamp.energy = 0.45
		lamp.position = at + Vector2(13, -6)
		add_child(lamp)
		hut_lights.append(lamp)
		# The door, lit from inside.
		var door := ColorRect.new()
		door.name = "HutDoor"
		door.color = Color(1.0, 0.84, 0.42)
		door.position = at + Vector2(11, -10)
		door.size = Vector2(5, 9)
		door.z_index = 101 + int(at.y)
		actors_root.add_child(door)
		hut_lights.append(door)

func _spawn_spots() -> void:
	for id: String in SPOTS:
		_add_spot(id, String(SPOTS[id]))
	for id: String in LOOKS:
		if markers.has(id):
			_add_spot(id, "Look")

func _add_spot(id: String, text: String) -> void:
	var spot := LedomatSpot.new()
	spot.name = "Spot_" + id
	spot.id = id
	spot.text = text
	spot.global_position = marker(id)
	actors_root.add_child(spot)
	spot.used.connect(use_spot)
	spots[id] = spot

func _staff(id: String, title: String, art: String, at: Vector2, talk: Callable) -> StationStaff:
	var npc := StationStaff.new()
	npc.name = id
	npc.configure("ledomat:" + id, title, art, _walkable(at))
	actors_root.add_child(npc)
	npc.service_requested.connect(func(_id: String, _title: String) -> void: talk.call())
	people[id] = npc
	return npc

func _spawn_people() -> void:
	_staff("master", "Harbour master", "res://assets/art/phoenix/citizen_3.png", marker("master_post"), talk_to_master)
	_staff("lojzo", "Lojzo", "res://assets/art/phoenix/worker.png", marker("captain_post"), talk_to_lojzo)
	for i in 4:
		var line: String = TOWN_LINES[i]
		_staff("townsman_%d" % i, "Ledomat local", "res://assets/art/phoenix/citizen_%d.png" % [0, 1, 4, 5][i],
			marker("townsman_%d" % i), func() -> void: _tell("Ledomat local", line))
	for i in 2:
		_staff("docker_%d" % i, "Docker", "res://assets/art/phoenix/citizen_%d.png" % [6, 7][i], marker("docker_%d" % i), func() -> void:
			_tell("Docker", "Loading's done for today. Everything's frozen to the pallets anyway."))
	for kind: String in LedomatHackers.KINDS:
		var body := Sprite2D.new()
		body.name = "Beaten_" + kind
		body.texture = load(ART + kind + ".png") as Texture2D
		body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		body.rotation = PI / 2.0
		body.position = marker(kind + "_post")
		body.z_index = 100 + int(body.position.y)
		body.modulate = Color(0.75, 0.75, 0.82)
		body.visible = false
		actors_root.add_child(body)
		beaten.append(body)

func _spawn_donat() -> void:
	party = TravelParty.new(self)
	add_child(party)
	donat = DonatFighter.new()
	donat.name = "Donat"
	donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(marker("arrival")), "sword", 0, self)
	actors_root.add_child(donat)
	# Alone, he fights with his whole health even with the player in his body.
	donat.halve_when_controlled = false
	donat.max_health = DONAT_HEALTH
	donat.health = DONAT_HEALTH
	donat.armor = DONAT_ARMOR
	donat.speed = DONAT_SPEED
	donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
	donat.strike_cooldown = 1.1
	donat.add_to_group("donat")
	donat._refresh_health_bar()
	party.add_companion(donat)
	party.player_playable = false
	party.leave_holding = true
	party.select(1)
	party.everyone_down.connect(_on_donat_down)

# ---------- control ----------

func controlled_actor() -> CharacterBody2D:
	return party.controlled_actor() if party != null else player

func party_leader() -> Node2D:
	return controlled_actor()

func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body):
		return
	if _camera.get_parent() != body:
		_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

func refresh_camera() -> void:
	if _camera == null:
		return
	var rect := OUTSIDE_RECT
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

## The MC's body stays hidden at Donat's feet.
func drive_player_body(body: Player, _delta: float) -> bool:
	body.velocity = Vector2.ZERO
	if is_instance_valid(donat):
		body.global_position = donat.global_position
	return true

## Each press of the attack key while the Bailiff's chain holds Donat breaks
## part of it instead of striking.
func attack_as(actor: CharacterBody2D) -> void:
	if scene_playing():
		return
	if actor == donat and LedomatHackers.break_chain(donat):
		donat.facing = Vector2.DOWN
		return
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)

## Held by the Bailiff's chain Donat cannot move; in the Sleeper's bubble he is slow.
func movement_factor(at: Vector2, mover: Node = null) -> float:
	if mover == donat and LedomatHackers.chained(donat):
		return 0.0
	if mover == donat and LedomatHackers.in_bubble(get_tree(), at):
		return LedomatHackers.BUBBLE_SLOW
	return 1.0

## The HUD's second line: the MC is not on Ledomat, so it does not give the
## health of the MC's body.
func own_body_line() -> String:
	return "PLAYING AS DONAT"

func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if not OUTSIDE_RECT.has_point(spot):
		return ""
	if spot.y < QUAY_Y:
		return "street"
	return "quay" if spot.y < ICE_Y else "ice"

func location_title() -> String:
	match area():
		"street": return "LEDOMAT — THE STREET"
		"quay": return "LEDOMAT — THE QUAY"
		"ice": return "LEDOMAT — HARBOUR ICE"
	return "LEDOMAT"

func story_status_text() -> String:
	if has_flag("captain_caught"):
		return "Donat is on his way to Phoenix on Lojzo's hauler."
	if has_flag("fight_won"):
		return "The arrest order has Gregorio's seal on it. Find Lojzo at the hauler's berth on the quay."
	if has_flag("ambush"):
		return "Beat the Bailiff, Two-Tone and the Sleeper. Step aside or dash from the cuffs; only the real Two-Tone leaves tracks; wait out the Sleeper's bubble."
	if has_flag("deal"):
		return "After dark: go down the ice ramp to the fishing huts and wait for Lojzo's boat."
	if has_flag("inn_asked") or has_flag("master_asked"):
		return "Nobody will take a hacker without papers. Try the captain loading the hauler on the quay."
	return "You are Donat. Find a ship home to the Sea of Propuh: ask at the inn Pod Sidrom, or the harbour master."

# ---------- saving and loading ----------

func capture_player_position() -> void:
	var at := donat.global_position if is_instance_valid(donat) else player.global_position
	GameState.remember_player_position(at)

func _safe_loaded_position(saved: Vector2) -> Vector2:
	if has_flag("ambush") and not has_flag("fight_won"):
		return marker("ramp_foot")
	if saved.is_finite() and OUTSIDE_RECT.has_point(saved) and tiled_loader.is_walkable_position(saved) and hole_at(saved, HOLE_CLEAR) < 0:
		return saved
	return marker("arrival")

func apply_loaded_state() -> void:
	_fighting = false
	_ending = false
	_end_fight()
	var at := _safe_loaded_position(GameState.player_position)
	GameState.player_position = at
	party.select(1)
	donat.revive(DONAT_HEALTH)
	donat.max_health = DONAT_HEALTH
	donat.health = DONAT_HEALTH
	donat._refresh_health_bar()
	donat.place(at)
	donat.velocity = Vector2.ZERO
	player.global_position = at
	_safe_at = at
	_camera_on(donat)
	_sync_story()
	refresh_camera()
	if has_flag("captain_caught"):
		# A save from after the take-off goes on to Phoenix.
		back_to_phoenix.call_deferred()
		return
	if has_flag("ambush") and not has_flag("fight_won"):
		_start_fight.call_deferred()
	elif not has_flag("arrived"):
		# Saved on Ledomat from the start, so a load after Phoenix comes back here.
		capture_player_position()
		GameState.save_game()
		arrival_scene.call_deferred()

func _on_player_respawned() -> void:
	super._on_player_respawned()

## Puts people and lights where the story has them.
func _sync_story() -> void:
	var night := has_flag("deal")
	light.color = NIGHT if night else EVENING
	for lamp in hut_lights:
		lamp.visible = night
	for key: String in people:
		var npc: StationStaff = people[key]
		var on := true
		if key.begins_with("townsman_") or key.begins_with("docker_") or key == "master":
			on = not night
		if key == "lojzo":
			on = not has_flag("deal") or has_flag("fight_won")
		_show(npc, on, marker("gangway") if key == "lojzo" and has_flag("fight_won") else npc.global_position)
	for body in beaten:
		body.visible = has_flag("fight_won") and not has_flag("captain_caught")
	if player != null:
		player._update_nearest_interactable()

func _show(who: Node2D, on: bool, at: Vector2) -> void:
	who.visible = on
	if on:
		who.global_position = _walkable(at)
		who.z_index = 100 + int(who.global_position.y)
		if not who.is_in_group("interactable"):
			who.add_to_group("interactable")
	elif who.is_in_group("interactable"):
		who.remove_from_group("interactable")

# ---------- talking ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI if is_inside_tree() else null

func _focus_for(speaker: String) -> Node2D:
	match speaker:
		"Donat": return donat
		"Lojzo": return people.get("lojzo")
		"Harbour master": return people.get("master")
	for node in LedomatHackers.standing(get_tree()):
		if String(node.definition.get("name", "")) == speaker:
			return node
	return null

func _scene(lines: Array, finished: Callable = Callable()) -> void:
	if not is_inside_tree():
		return
	var packed: Array = []
	for pair: Array in lines:
		packed.append({"speaker": pair[0], "text": pair[1], "focus": _focus_for(String(pair[0]))})
	var ui := _ui()
	if ui != null:
		ui.play_scene(packed, finished)
	else:
		for line: Dictionary in packed:
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String) -> void:
	_scene([[speaker, text]])

func scene_playing() -> bool:
	var ui := _ui()
	return ui != null and ui.scene_playing()

func use_spot(id: String) -> void:
	if LOOKS.has(id):
		_tell("", String(LOOKS[id]))
	elif id == "inn_door":
		inn_scene()

func arrival_scene() -> void:
	if not is_inside_tree() or scene_playing():
		return
	_scene([["", "Ledomat, a harbour town on one of Breecia's ice planets. Red houses climb the hill behind the street. Below the quay the harbour is frozen white, except for the channel the icebreaker keeps open."],
		["", "Donat came in this morning on a fish freighter from Phoenix, sitting on a crate of frozen cod. It was the only ship that would take him."],
		["Donat", "One ship out of Breecia, home to the Sea of Propuh, and I never shake another President's hand. How hard can it be?"],
		["", "You are Donat. The attack key slashes; the glitch keys evade, combo and dash, as when you took over his body before."]],
		func() -> void:
			set_flag("arrived")
			capture_player_position()
			GameState.save_game())

func inn_scene() -> void:
	if has_flag("deal"):
		_tell("", "The inn's door is shut for the night. Through the window the captains are still at their corner table. None of them looks out.")
		return
	if has_flag("inn_asked"):
		_scene([["Captain, at the inn", "(Without turning round.) We said no. Drink somewhere else, hacker."]])
		return
	_scene([["", "Pod Sidrom. Inside it is warm and smells of wet wool and plum brandy. Three captains at the corner table look up when Donat comes in, then very carefully look down again."],
		["Captain, at the inn", "The Sea of Propuh? Nobody flies out of Breecia this month. Ships out need the President's stamp."],
		["Donat", "And if I pay?"],
		["Captain, at the inn", "Then you're a hacker with money, and that's worse. The notices went round yesterday. Go and drink near somebody else."]],
		func() -> void:
			set_flag("inn_asked")
			_sync_story())

func talk_to_master() -> void:
	if has_flag("master_asked"):
		_tell("Harbour master", "(He keeps his eyes on his ledger.) Come back tomorrow. With a book.")
		return
	_scene([["Harbour master", "Papers. Breecian citizen's book, exit stamp, cargo manifest if you're cargo."],
		["Donat", "I'm a passenger. Mostly."],
		["Harbour master", "Then a passenger's book. No book, no berth. (He glances at the notice board, then at Donat, and his pen stops.) ...Come back tomorrow."]],
		func() -> void:
			set_flag("master_asked")
			_sync_story())

func talk_to_lojzo() -> void:
	if has_flag("fight_won"):
		_captain_caught()
		return
	if not (has_flag("inn_asked") or has_flag("master_asked")):
		_tell("Lojzo", "(He is coiling rope on the quay by his hauler.) Busy. Loading. Ask the harbour master, he does the talking round here.")
		return
	_scene([["Lojzo", "(He keeps coiling rope.) Heard you asking about. The Sea of Propuh, yes? Long way. No stamp."],
		["Donat", "Can it be done?"],
		["Lojzo", "Anything can be done after dark. Cash, half now. When the lamps are lit, go down the ice ramp to the fishing huts. I'll come round in the rowboat and take you out to the ship, out of sight of the harbour master's window."],
		["Donat", "Half now. (He counts it out.) If you're not there, I'll come and find this boat."],
		["Lojzo", "I'll be there. (He doesn't look up.)"],
		["", "Evening comes down fast on Ledomat. The lamps along the street come on one by one, and the street empties."]],
		func() -> void:
			set_flag("deal")
			_sync_story()
			capture_player_position()
			GameState.save_game())

# ---------- the fight on the ice ----------

func _ambush_scene() -> void:
	set_flag("ambush")
	_sync_story()
	# The three are out of their huts while they talk; they only move once the fight starts.
	_spawn_hackers(false)
	_scene([["", "The huts are dark. There is no rowboat on the channel. Then the doors of three huts open at once."],
		["The Bailiff", "(A powder-blue puffer suit, a fur hat, and handcuffs as big as dinner plates on a gold chain round his neck.) Donat of the Sea of Propuh. You're under arrest."],
		["Donat", "On whose orders?"],
		["Two-Tone", "(A coat that is two coats sewn down the middle. One ski boot, one slipper.) Orders! He wants orders!"],
		["The Sleeper", "(A dressing gown over a puffer, a pillow under his arm. He yawns.) Paid orders. Very well paid. Let's be quick, it's past my bedtime."],
		["Donat", "Three of you, for me. I'm flattered."]], func() -> void:
		capture_player_position()
		GameState.save_game()
		_start_fight())

func _start_fight() -> void:
	if has_flag("fight_won") or _fighting:
		return
	var waiting := LedomatHackers.standing(get_tree())
	if waiting.size() == LedomatHackers.KINDS.size() and waiting.all(func(foe: Enemy) -> bool: return foe.process_mode == Node.PROCESS_MODE_DISABLED):
		for foe in waiting:
			foe.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		_end_fight()
		_spawn_hackers(true)
	_fighting = true
	_ending = false
	if not _hint_shown:
		_hint_shown = true
		GameState.notify("The Bailiff's cuffs catch you even through an evade: step aside or dash. Caught, press attack to break the chain. Only the real Two-Tone leaves tracks. In the Sleeper's bubble you are slow; wait for his yawn.")

## The Bailiff, Two-Tone and the Sleeper at their posts; still until `awake`.
func _spawn_hackers(awake: bool) -> void:
	for i in LedomatHackers.KINDS.size():
		var kind: String = LedomatHackers.KINDS[i]
		var foe := LedomatHackers.create(kind, _walkable(marker(kind + "_post")), STORY_PREFIX + kind)
		if not awake:
			foe.process_mode = Node.PROCESS_MODE_DISABLED
		actors_root.add_child(foe)
		# The three crowd round Donat; their names sit at three heights so they stay readable.
		if foe._label != null:
			foe._label.position.y = SokolEnemy.LABEL_Y - 11.0 * i

func _end_fight() -> void:
	for node in get_tree().get_nodes_in_group(LedomatHackers.GROUP):
		node.queue_free()
	LedomatHackers.clear_effects(self)
	if is_instance_valid(donat):
		donat.set_meta("ledomat_chain_left", 0.0)

func fighting() -> bool:
	return _fighting

func _on_donat_down() -> void:
	if not _fighting or _ending:
		return
	_ending = true
	_donat_lost.call_deferred()

func _donat_lost() -> void:
	_scene([["", "Donat goes down on the ice. The Bailiff stands over him, swinging his cuffs."],
		["The Bailiff", "Cuffs first, then the van. Mind his hands, they bite."],
		["Donat", "(He spits on the snow and gets up on one knee.) ...Not yet."]], func() -> void:
		_fighting = false
		_end_fight()
		donat.revive(DONAT_HEALTH)
		donat.health = DONAT_HEALTH
		donat._refresh_health_bar()
		party.select(1)
		donat.place(_walkable(marker("ramp_foot")))
		_safe_at = donat.global_position
		_ending = false
		_start_fight())

func _fight_won() -> void:
	_fighting = false
	_end_fight()
	_scene([["", "The Sleeper is snoring for real now, face down in the snow. Two-Tone's two halves seem to have stopped agreeing. The Bailiff sits on the ice, holding his own cuffs."],
		["", "Something has fallen out of the Bailiff's puffer: a folded paper with a seal of red and white wax."],
		["", "ORDER OF ARREST. The hacker known as Donat, of the Sea of Propuh, to be brought to Phoenix alive and unharmed. By order of the President of the Independent State of Breecia. Under it a phoenix pressed in the wax, and the letter G."],
		["Donat", "Gregorio. (He reads it again.) \"Alive and unharmed.\" He doesn't want me dead. He wants me working for him, and if I won't come and ask, he'll have me fetched."],
		["Donat", "And the kid's in his hands. Opto. And the Brine."],
		["The Bailiff", "(From the ice.) Lojzo sold you for twice what you paid him, if it helps."],
		["Donat", "It does, actually."]], func() -> void:
		set_flag("fight_won")
		_sync_story()
		capture_player_position()
		GameState.save_game())

func _captain_caught() -> void:
	_scene([["Lojzo", "(He sees Donat coming up the gangway and drops the rope.) You... They said there'd be three of them..."],
		["Donat", "There were. Start your engines."],
		["Lojzo", "To Propuh? Without a stamp the border cannons will blow us out of the sky!"],
		["Donat", "Not Propuh. Phoenix. You know the way, and you've got their money in your pocket."],
		["", "The hauler breaks out down the channel behind the icebreaker and lifts off over the frozen harbour. Donat stands at the stern and watches Ledomat's lamps grow small."]],
		func() -> void:
			set_flag("captain_caught")
			GameState.notify("Donat learned Crosscut: within 0.6 s after a Dash, press Attack to cut back along the line he dashed.")
			_sync_story()
			back_to_phoenix())

## Donat's part ends; the story goes back to the MC on Phoenix.
func back_to_phoenix() -> void:
	if not is_inside_tree():
		return
	_scene([["", "Back on Phoenix, the MC knows none of this yet."]], func() -> void:
		story_travel_requested.emit("phoenix"))

# ---------- every frame ----------

func _physics_process(delta: float) -> void:
	var id := area()
	if id != _camera_area:
		_camera_area = id
		var ui := _ui()
		if ui != null:
			ui.refresh_location()
	if not is_instance_valid(donat):
		return
	var playing := scene_playing()
	LedomatHackers.hold(get_tree(), playing)
	if playing:
		return
	LedomatHackers.step_chain(donat, delta)
	_slow_evades()
	_step_holes()
	if _fighting and not _ending and LedomatHackers.standing(get_tree()).is_empty():
		_ending = true
		_fight_won.call_deferred()
		return
	if has_flag("deal") and not has_flag("ambush") and donat.global_position.distance_to(marker("huts")) < AMBUSH_RADIUS:
		_ambush_scene()

## Inside the Sleeper's bubble an evade lasts BUBBLE_EVADE_SHARE as long.
func _slow_evades() -> void:
	if not donat.evading():
		_evade_cut = false
		return
	if not _evade_cut and LedomatHackers.in_bubble(get_tree(), donat.global_position):
		_evade_cut = true
		donat._evade_left *= LedomatHackers.BUBBLE_EVADE_SHARE

## Steps into an ice hole cost HOLE_DAMAGE and put Donat back where he last
## stood clear of every hole. A dash carries him over.
func _step_holes() -> void:
	if donat.down or donat.dashing():
		return
	var at := donat.global_position
	if hole_at(at) >= 0:
		fall_in_hole()
	elif hole_at(at, HOLE_CLEAR) < 0:
		_safe_at = at

func fall_in_hole() -> void:
	_splash(donat.global_position)
	donat.cancel_glitch()
	donat.health = maxi(0, donat.health - HOLE_DAMAGE)
	donat._refresh_health_bar()
	donat.place(_safe_at if _safe_at.is_finite() else _walkable(marker("ramp_foot")))
	donat.velocity = Vector2.ZERO
	GameState.notify("Donat goes through the ice! (-%d)" % HOLE_DAMAGE)
	if donat.health <= 0:
		donat._fall()

func _splash(at: Vector2) -> void:
	for k in 8:
		var drop := ColorRect.new()
		drop.add_to_group("ledomat_fx")
		drop.color = Color(0.7, 0.85, 1.0, 0.9)
		drop.size = Vector2(2, 2)
		drop.position = at
		drop.z_index = 3000
		actors_root.add_child(drop)
		var tween := drop.create_tween().set_parallel()
		tween.tween_property(drop, "position", at + Vector2.from_angle(k * TAU / 8.0) * 12.0 + Vector2(0, -6), 0.35)
		tween.tween_property(drop, "modulate:a", 0.0, 0.45)
		tween.chain().tween_callback(drop.queue_free)
