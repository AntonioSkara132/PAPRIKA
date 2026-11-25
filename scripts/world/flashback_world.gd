class_name FlashbackWorld
extends GameWorld

## The Bjelko flashback: the MC passes out after Julius is erased on Ambar and
## dreams a memory of the Voice. Smokva, twenty-two years ago, before the
## Fall: Davor, an Admin at about forty, brings his Junior Admin (the Voice
## as he was then, a young man with grey eyes; the player is in his body and
## the game never names him) to Krešo's bar undercover, to look for whoever
## killed a Senator behind a door locked from the inside. Approved concept:
## art/concepts/bjelko_flashback_concept.png; sprites from
## tools/create_bjelko_flashback_sprites.py.
##
## The steps, in `step`:
## 1. "arrive": on the pad, Davor gives the cover story and the case.
## 2. "bar": in the bar. Krešo and three regulars give clues; once the
##    player has heard about the purple hand, the man in the corner can be
##    asked to show his left hand, and he runs.
## 3. "chase": outside, along CHASE_ROUTE to his skiff on the pad. He throws
##    velvet dust behind him; inside a cloud everyone walks at DUST_SLOW and
##    the screen goes dark. Falling more than LOSE_DISTANCE behind starts the
##    chase again from the bar door. Close enough when he reaches the pad,
##    Davor jumps off the bridge onto the skiff's ramp and blocks it.
## 4. "caught": the player walks up to him; he says he did nothing, then
##    tells them the Velvet Pups used him as a test subject.
## 5. "photo": back in the bar, Krešo has the photo taken over their unpaid
##    tab (the photo that hangs on the wall in the game's present).
## 6. "amends": the bar empties, and the MC, in his own body, finds the old
##    Davor at the counter and gets to say what he could not say in Pajser.
## 7. "waking": the MC wakes on the Lasta's lower deck with Donat and Opto,
##    and Veki says they are flying to Breecia (_wake). Talked to again, Veki
##    calls them up: a Breecian warship has stopped the Lasta and wants to
##    board. Answering it takes the party to Phoenix, where they cross to the
##    warship's bridge (PhoenixWorld).
##
## Nothing here can be saved, the waking on the Lasta included.
## GameState.current_planet stays "ambar"; a load goes back to Ambar, which
## starts the dream again (AmbarWorld).


## Set when the MC wakes; AmbarWorld reads it as its "dream_done" flag.
const DONE_FLAG := "ambar_dream_done"

const SMOKVA_MAP := "res://maps/smokva.tmj"
const ART := "res://assets/art/flashback/"
const SMOKVA_ART := "res://assets/art/smokva/"
const OUTSIDE_RECT := Rect2(0, 0, 960, 600)
const ROOM_RECT := Rect2(280, 792, 400, 280)
## The TV in room.png (in its own pixels); the beer poster covers it.
const TV_AT := Vector2(22, 5)
const BJELKO := ART + "bjelko.png"
const DAVOR40 := ART + "davor40.png"
const OLD_DAVOR := "res://assets/art/engineeria/davor.png"
const MAN := ART + "man.png"
const MAN_CAUGHT := ART + "man_caught.png"
## Where the people stand. The pad start is beside the man's skiff.
const START := Vector2(248, 408)
const DAVOR_START := Vector2(272, 404)
const MAN_SEAT := Vector2(652, 1012)
const SKIFF_AT := Vector2(102, 340)
const SKIFF_SCALE := 1.5
## The man's way from the bar door to the skiff's ramp, on open tiles of the
## Smokva map (worked out on its Walls layer).
const CHASE_ROUTE := [Vector2(632, 264), Vector2(616, 264), Vector2(616, 280), Vector2(584, 280), Vector2(584, 408),
	Vector2(456, 408), Vector2(456, 440), Vector2(424, 440), Vector2(424, 328), Vector2(264, 328), Vector2(264, 376),
	Vector2(248, 376), Vector2(248, 392), Vector2(184, 392)]
const MAN_SPEED := 78.0
const MAN_HEAD_START := 2
const DUST_EVERY := 1.1
const DUST_RADIUS := 26.0
const DUST_SECONDS := 4.5
const DUST_SLOW := 0.4
const LOSE_DISTANCE := 230.0
## How close the player must be when he reaches the pad for Davor to jump.
const JUMP_DISTANCE := 170.0
const CATCH_DISTANCE := 22.0
const DAVOR_SPEED := 92.0
## Back then Krešo's bar was where the Sea's outlaws drank, which is why
## Davor looks there. Three of them can be asked; the others only drink.
## None of them owns up to anything in front of strangers.
const REGULARS := {
	"smuggler": {"name": "Man in leather", "art": "res://assets/art/iskra/npcs/punk_leather.png", "at": Vector2(508, 924)},
	"pirate": {"name": "Scarred man", "art": "res://assets/art/bandit.png", "at": Vector2(612, 972)},
	"fence": {"name": "Man in tartan", "art": "res://assets/art/iskra/npcs/punk_tartan.png", "at": Vector2(404, 1016)},
}
const DRINKERS := [
	["res://assets/art/iskra/npcs/punk_crust.png", Vector2(548, 922)],
	["res://assets/art/iskra/npcs/punk_vest.png", Vector2(578, 968)],
	["res://assets/art/hacker.png", Vector2(500, 1012)],
	["res://assets/art/iskra/npcs/punk_braces.png", Vector2(352, 872)],
]
## Bjelko's jump (Space or Shift), the Admin jump Davor also has: LEAP_DISTANCE
## forward in LEAP_SECONDS, over low walls and fences, once every LEAP_COOLDOWN.
## The dust does not slow him in the air.
const LEAP_DISTANCE := 64.0
const LEAP_SECONDS := 0.45
const LEAP_HEIGHT := 22.0
const LEAP_COOLDOWN := 0.8

var markers: Dictionary = {}
var step := "arrive"
## Clues heard, by id: "kreso", "trader", "fisher", "darts".
var clues: Dictionary = {}
var davor: Talker
var kreso: Talker
var man: Talker
var regulars: Dictionary = {}
## Donat, Opto and Veki on the Lasta when the MC wakes.
var crew: Dictionary = {}
var skiff: Sprite2D
var poster: Sprite2D
var _look: CanvasModulate
var _veil: ColorRect
var _veil_layer: CanvasLayer
var _spots: Dictionary = {}
var _talks: Dictionary = {}
## Where the player was on Ambar, given back when the dream ends.
var _ambar_position := Vector2.ZERO
var _trail: Array[Vector2] = []

## A person or a place to talk to: a sprite with its feet at the node's
## position, in the "interactable" group.
class Talker extends Node2D:
	var title := ""
	var action: Callable
	var sprite: Sprite2D
	## Where the player stands to use it, when that is not at the feet
	## (Krešo behind his counter).
	var use_at := Vector2.INF

	func _init(id: String, prompt: String, texture: String, at: Vector2, on_use: Callable) -> void:
		name = id
		title = prompt
		action = on_use
		position = at
		if texture != "":
			sprite = Sprite2D.new()
			sprite.centered = false
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(sprite)
			set_texture(texture)

	func _ready() -> void:
		if action.is_valid():
			add_to_group("interactable")

	func set_texture(texture: String) -> void:
		sprite.texture = load(texture) as Texture2D
		sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)

	func _process(_delta: float) -> void:
		z_index = 100 + int(position.y)

	func get_interaction_text() -> String:
		return title

	func get_interaction_position() -> Vector2:
		return global_position if use_at == Vector2.INF else use_at

	func interact(_actor: Node) -> void:
		if action.is_valid():
			action.call()

func _ready() -> void:
	add_to_group("game_world")
	_ambar_position = GameState.player_position
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(SMOKVA_MAP):
		push_error("Smokva map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SMOKVA_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	_spawn_player(START, BJELKO)
	player.set_costume_texture(BJELKO)
	player.respawn_position = START
	player.respawn_location_name = "Smokva"
	_build_look()
	_build_scenery()
	_build_people()
	_build_doors()
	# The main scene calls apply_loaded_state, which starts the dream.

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, START))

func _build_look() -> void:
	_look = CanvasModulate.new()
	_look.name = "DreamLook"
	_look.color = Color(1.0, 0.9, 0.78)
	add_child(_look)
	_veil_layer = CanvasLayer.new()
	_veil_layer.name = "DreamVeil"
	_veil_layer.layer = 4
	add_child(_veil_layer)
	_veil = ColorRect.new()
	_veil.name = "Veil"
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
// The dream's dark edges, and the velvet dust closing in when the player is
// inside a cloud (dust from 0 to 1).
uniform float edge = 0.55;
uniform float dust = 0.0;
uniform vec3 edge_color = vec3(0.10, 0.07, 0.10);
uniform vec3 dust_color = vec3(0.28, 0.08, 0.30);
void fragment() {
	float d = length((UV - 0.5) * vec2(1.6, 1.0));
	float rim = smoothstep(0.45, 0.95, d) * edge;
	float blind = dust * (0.55 + 0.45 * smoothstep(0.08, 0.32, d));
	vec3 color = mix(edge_color, dust_color, blind / max(0.001, blind + rim));
	COLOR = vec4(color, clamp(max(rim, blind), 0.0, 1.0));
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	_veil.material = material
	_veil_layer.add_child(_veil)

func _build_scenery() -> void:
	skiff = Sprite2D.new()
	skiff.name = "Skiff"
	skiff.texture = load(ART + "skiff.png") as Texture2D
	skiff.centered = false
	skiff.flip_h = true
	skiff.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skiff.scale = Vector2(SKIFF_SCALE, SKIFF_SCALE)
	skiff.position = SKIFF_AT
	skiff.z_index = 100 + int(SKIFF_AT.y + 34 * SKIFF_SCALE) - 8
	add_child(skiff)
	poster = Sprite2D.new()
	poster.name = "BeerPoster"
	poster.texture = load(ART + "poster.png") as Texture2D
	poster.centered = false
	poster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	poster.scale = Vector2(2, 2)
	poster.position = ROOM_RECT.position + TV_AT * 2.0
	poster.z_index = 100 + int(ROOM_RECT.position.y)
	add_child(poster)

func _build_people() -> void:
	davor = Talker.new("Davor", "Talk to Davor", DAVOR40, DAVOR_START, talk_to_davor)
	actors_root.add_child(davor)
	kreso = Talker.new("Kreso", "Talk to Krešo", SMOKVA_ART + "kreso.png", marker("kreso"), talk_to_kreso)
	kreso.use_at = marker("bar")
	actors_root.add_child(kreso)
	for id: String in REGULARS:
		var regular := Talker.new(id, "Talk to the %s" % String(REGULARS[id]["name"]).to_lower(), REGULARS[id]["art"], _walkable(REGULARS[id]["at"]), talk_to_regular.bind(id))
		actors_root.add_child(regular)
		regulars[id] = regular
	for drinker: Array in DRINKERS:
		var body := Talker.new("Drinker", "", drinker[0], _walkable(drinker[1]), Callable())
		body.set_meta("drinker", true)
		actors_root.add_child(body)
	man = Talker.new("Man", "Talk to the man in the corner", MAN, _walkable(MAN_SEAT), talk_to_man)
	actors_root.add_child(man)

func _build_doors() -> void:
	for id: String in ["bar_door", "room_door"]:
		var door := Talker.new("Door_" + id, "Go into the bar" if id == "bar_door" else "Go out to the yard", "", marker(id), _use_door.bind(id))
		actors_root.add_child(door)
		_spots[id] = door

func _use_door(id: String) -> void:
	if step == "chase" or step == "caught":
		return
	if step == "amends" and id == "room_door":
		_tell("", "The door doesn't open. Outside there is nothing, only the warm dark.")
		return
	move_player(marker("room_entry") if id == "bar_door" else marker("bar_door") + Vector2(0, 24))
	if step == "arrive" and id == "bar_door":
		_set_step("bar")

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

## Moves the player and Davor beside him.
func move_player(to: Vector2) -> void:
	_end_leap()
	player.global_position = to
	player.velocity = Vector2.ZERO
	if is_instance_valid(davor) and davor.visible:
		davor.position = _walkable(to + Vector2(18, 4))
	_trail.clear()
	refresh_camera()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func in_room(at: Vector2 = Vector2.INF) -> bool:
	var spot := player.global_position if at == Vector2.INF else at
	return spot.y >= ROOM_RECT.position.y - 96.0 and spot.y <= ROOM_RECT.end.y + 96.0

func refresh_camera() -> void:
	if _camera == null:
		return
	var rect := ROOM_RECT if in_room() else OUTSIDE_RECT
	if on_lasta():
		rect = Rect2(marker("lower_rect_origin"), marker("lower_rect_end") - marker("lower_rect_origin"))
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

## True on the Lasta's lower deck, where the MC wakes.
func on_lasta(at: Vector2 = Vector2.INF) -> bool:
	var spot := player.global_position if at == Vector2.INF else at
	return Rect2(marker("lower_rect_origin"), marker("lower_rect_end") - marker("lower_rect_origin")).grow(32.0).has_point(spot)

func location_title() -> String:
	if on_lasta():
		return "LASTA · LOWER DECK, IN FLIGHT"
	if step == "amends":
		return "SMOKVA · A DREAM"
	return "SMOKVA · THE BAR, 22 YEARS AGO" if in_room() else "SMOKVA · 22 YEARS AGO"

func story_status_text() -> String:
	match step:
		"arrive":
			return "A dream. You are someone else, years ago, with Davor. Talk to Davor, then go into the bar. Space or Shift: jump."
		"bar":
			if clues.has("pirate") or clues.has("fence"):
				return "Someone in here hides a velvet hand. Find him."
			return "Ask around the bar: Krešo and the regulars. Who could get through a locked door?"
		"chase":
			return "He's running for the pad. Keep up, and stay out of the dust: jump over it with Space or Shift."
		"caught":
			return "Davor holds the ramp. Go to the man."
		"photo":
			return "Back in the bar. Talk to Krešo."
		"amends":
			return "The bar is empty. Davor is at the counter."
		"waking":
			return "On the Lasta, flying to Breecia."
	return "A dream of Smokva."

## The dream cannot be saved (Main checks this before F5).
func blocks_saving() -> bool:
	return true

## Only walking and talking in the dream: no attacks, glitches or party keys.
func only_walk_and_talk() -> bool:
	return true

## Space or Shift: Bjelko's jump. Nothing else (party keys, orders) works here.
func _unhandled_input(event: InputEvent) -> void:
	if player == null or player.ui_is_open() or get_tree().paused:
		return
	var shift := event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and ((event as InputEventKey).keycode == KEY_SHIFT or (event as InputEventKey).physical_keycode == KEY_SHIFT)
	if shift or event.is_action_pressed("attack"):
		try_leap()
		get_viewport().set_input_as_handled()

# ---------- Bjelko's jump ----------

var _leap_time := -1.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _leap_cooldown := 0.0
var _leap_shadow: Polygon2D

func leaping() -> bool:
	return _leap_time >= 0.0

## The young man can jump; the MC in his own body, in the empty bar, cannot.
func can_leap() -> bool:
	return step not in ["amends", "waking", "questions"] and not leaping() and _leap_cooldown <= 0.0

## Jumps the way the player faces, as far as LEAP_DISTANCE allows a landing on
## open ground. False when there is nowhere to land.
func try_leap() -> bool:
	if not can_leap():
		return false
	var from := player.global_position
	var direction: Vector2 = player.facing if player.facing != Vector2.ZERO else Vector2.DOWN
	var landing := Vector2.INF
	var reach := LEAP_DISTANCE
	while reach >= 16.0:
		var spot := from + direction * reach
		if tiled_loader.is_walkable_position(spot) and in_room(spot) == in_room(from):
			landing = spot
			break
		reach -= 8.0
	if not landing.is_finite():
		return false
	_leap_from = from
	_leap_to = landing
	_leap_time = 0.0
	player.velocity = Vector2.ZERO
	if _leap_shadow == null:
		_leap_shadow = Polygon2D.new()
		_leap_shadow.name = "LeapShadow"
		var ring := PackedVector2Array()
		for k in 10:
			ring.append(Vector2(cos(TAU * k / 10.0) * 7.0, sin(TAU * k / 10.0) * 3.0))
		_leap_shadow.polygon = ring
		_leap_shadow.color = Color(0.11, 0.09, 0.19, 0.45)
		_leap_shadow.z_index = -1
		player.add_child(_leap_shadow)
	_leap_shadow.visible = true
	return true

## Moves the player's body through a jump; false when there is none.
func drive_player_body(body: Player, delta: float) -> bool:
	_leap_cooldown = maxf(0.0, _leap_cooldown - delta)
	if not leaping() or body != player:
		return false
	_leap_time += delta
	var progress := clampf(_leap_time / LEAP_SECONDS, 0.0, 1.0)
	var lift := sin(progress * PI)
	body.global_position = _leap_from.lerp(_leap_to, progress)
	var sprite := body.get("_sprite") as Sprite2D
	if sprite != null and sprite.texture != null:
		sprite.position.y = -sprite.texture.get_height() + 2 - lift * LEAP_HEIGHT
	_leap_shadow.scale = Vector2.ONE * (1.0 - lift * 0.35)
	if progress >= 1.0:
		_end_leap()
	return true

func _end_leap() -> void:
	if not leaping():
		return
	_leap_time = -1.0
	_leap_cooldown = LEAP_COOLDOWN
	var sprite := player.get("_sprite") as Sprite2D
	if sprite != null and sprite.texture != null:
		sprite.position.y = -sprite.texture.get_height() + 2
	if _leap_shadow != null:
		_leap_shadow.visible = false

func capture_player_position() -> void:
	GameState.player_position = _ambar_position

func apply_loaded_state() -> void:
	move_player(START)
	_set_step("arrive")
	call_deferred("_opening")

func _set_step(next: String) -> void:
	step = next
	_refresh_status()

func _refresh_status() -> void:
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	match speaker:
		"Davor": focus = davor
		"Krešo": focus = kreso
		"Man": focus = man
		"You": focus = player
	for id: String in REGULARS:
		if REGULARS[id]["name"] == speaker:
			focus = regulars[id]
	return {"speaker": speaker, "text": text, "focus": focus}

func _scene(lines: Array, finished: Callable = Callable(), choices: Array = []) -> void:
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, finished, choices)
	else:
		for line: Dictionary in lines:
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String, choices: Array = []) -> void:
	_scene([_line(speaker, text)], Callable(), choices)

func _choice(label: String, action: Callable) -> Dictionary:
	return {"label": label, "action": action}

func _lines(pairs: Array) -> Array:	return pairs.map(func(pair: Array) -> Dictionary: return _line(pair[0], pair[1]))

# ---------- 1. the pad ----------

func _opening() -> void:
	screen_flash(Color.BLACK, 1.6, 0.6)
	_scene(_lines([
		["", "You are falling, and then you are standing. Warm light. Salt in the air."],
		["", "Smokva. But the paint on the bar is new, and the fig tree is only a sapling."],
		["", "These are not your hands. You are somebody else, a long time ago."],
		["Davor", "(Younger. Brown beard, the same grey cap.) Right. From here on I'm your uncle, and you're my nephew."],
		["You", "Yes, sir."],
		["Davor", "Uncle."],
		["You", "Yes, Uncle."],
	]))

func talk_to_davor() -> void:
	match step:
		"arrive":
			_scene(_lines([
				["Davor", "Once more, before we go in. A Senator, found dead in his own rooms on the Capital. Painted velvet, head to foot."],
				["Davor", "On the wall over him: \"Velvet is coming to you all.\""],
				["Davor", "The door was locked from the inside. The key was in his pocket. Not one window broken."],
				["You", "So nobody went in, and nobody came out."],
				["Davor", "Somebody did both. Every smuggler, pirate and thief in the Sea drinks in that bar. If anyone knows a man who walks through doors, he's in there, or Krešo has heard of him."],
				["Davor", "And none of them can know what we are. An Admin in there wouldn't get a word out of anybody. Or out the door."],
				["Davor", "We're on holiday. Drink slowly, listen a lot. Let's go."],
			]))
		"bar":
			var hint := "Ask around. Krešo first, he hears everything." if clues.is_empty() else "Keep listening. Somebody in here is hiding something."
			_tell("Davor", "(Quietly, over his beer.) " + hint)
		"caught":
			_tell("Davor", "Go on. I've got the ramp.")
		"amends":
			_amends_talk()
		_:
			_tell("Davor", "Later, kid.")

# ---------- 2. the bar ----------

func talk_to_kreso() -> void:
	if step == "arrive":
		_set_step("bar")
	if step == "photo":
		_photo_scene()
		return
	if step != "bar":
		_tell("Krešo", "Busy. Very busy. Look at all this... glass.")
		return
	if not _talks.has("kreso_met"):
		_talks["kreso_met"] = true
		_scene(_lines([
			["Krešo", "(A little thinner, the same moustache.) Two beers? Two beers. Who's the boy?"],
			["Davor", "The kid's my nephew. I'm showing him the Sea."],
			["Krešo", "Showing him the Sea. In my bar. The Sea is outside, it's free. In here it costs money."],
			["Krešo", "Six gold. Each. Write it down? I'll write it down. Your tab is getting longer than the Sea, uncle."],
		]), _kreso_clue)
		return
	_kreso_clue()

func _kreso_clue() -> void:
	clues["kreso"] = true
	_refresh_status()
	_scene(_lines([
		["You", "We heard something on the way in. A Senator, a locked door. Is that true?"],
		["Krešo", "(He looks round, then leans close.) Don't say that word in here. Senator. They have ears. The glasses, maybe."],
		["Krešo", "A man who opens locked doors? I knew one. He's in prison now. The door there he couldn't open, hah."],
		["Krešo", "But purple. Velvet. That I hear about. Every week somebody says the Sea is going purple. Ask the scarred one by the window, he watches every ship that lands on my pad."],
	]))

func talk_to_regular(id: String) -> void:
	if step != "bar":
		_tell(REGULARS[id]["name"], "Mm.")
		return
	clues[id] = true
	_refresh_status()
	match id:
		"smuggler":
			_scene(_lines([
				["Man in leather", "Senator? What would I know about Senators. I'm in fish. Dried fish. Very honest."],
				["Man in leather", "But since that business there are Admins all over the Sea, opening everybody's cargo. Even honest fish."],
				["Man in leather", "A friend of a friend says his guards stood outside the door all night and heard nothing. Not a shout. Not a chair falling over."],
			]))
		"pirate":
			_scene(_lines([
				["Scarred man", "(He looks you up and down for a long time.) Purple. Hm."],
				["Scarred man", "There's one comes in on a rusty little skiff. Orange, ugly. Never lands it anywhere but here."],
				["Scarred man", "Keeps his left hand in his pocket. Once he took it out to pay, and it was purple. Not bruised. Purple, like velvet."],
				["Scarred man", "I don't sit near that one. Nobody does. He drinks in the corner."],
			]))
		"fence":
			_scene(_lines([
				["Man in tartan", "Strange? Everybody in here is strange. I'm only here for the beer."],
				["Man in tartan", "But him in the corner. Never talks to anybody. Never takes his cap off. Sits with his left side to the wall, every night."],
				["Man in tartan", "A man who comes to Krešo's and talks to nobody is either an Admin or in trouble. And he's no Admin."],
			]))

func talk_to_man() -> void:
	if step != "bar":
		return
	var knows := clues.has("pirate") or clues.has("fence")
	var lines := _lines([
		["", "He keeps his face turned to the wall. His cap is pulled low and his collar is up."],
		["Man", "I'm drinking. Alone. That's the idea."],
	])
	if not knows:
		_scene(lines)
		return
	lines.append(_line("", "There, at the edge of his hair: a patch of skin the colour of velvet."))
	_scene(lines, Callable(), [
		_choice("Ask him to show his left hand", _man_runs),
		_choice("Leave him be, for now", Callable()),
	])

# ---------- 3. the chase ----------

var _route_index := 0
var _dust_time := 0.0
var _clouds: Array[Node2D] = []
var _davor_jumped := false

## A cloud of velvet dust: a few soft purple circles that fade out.
class DustCloud extends Node2D:
	var radius := 26.0
	var life := 4.5
	var age := 0.0
	var _puffs: Array = []

	func _init(at: Vector2, r: float, seconds: float) -> void:
		position = at
		radius = r
		life = seconds
		for k in 7:
			_puffs.append([Vector2(randf_range(-0.6, 0.6), randf_range(-0.35, 0.35)) * r, randf_range(0.45, 0.8) * r])

	func _process(delta: float) -> void:
		age += delta
		z_index = 100 + int(position.y) + 12
		queue_redraw()
		if age >= life:
			queue_free()

	func strength() -> float:
		return clampf(1.0 - age / life, 0.0, 1.0)

	func covers(at: Vector2) -> bool:
		return age < life and position.distance_to(at) <= radius

	func _draw() -> void:
		var a := strength()
		for puff: Array in _puffs:
			draw_circle(puff[0], puff[1], Color(0.59, 0.25, 0.67, 0.55 * a))
			draw_circle(puff[0] + Vector2(-2, -2), puff[1] * 0.55, Color(0.77, 0.47, 0.84, 0.45 * a))

func _man_runs() -> void:
	_scene(_lines([
		["Man", "...No."],
		["", "His left hand comes out of his pocket, purple to the wrist, and opens. A cloud of purple dust bursts in your face."],
		["Davor", "Dust! Don't breathe it! After him!"],
	]), _start_chase)

func _start_chase() -> void:
	_set_step("chase")
	_davor_jumped = false
	_clear_clouds()
	man.set_texture(MAN)
	man.position = CHASE_ROUTE[MAN_HEAD_START]
	_route_index = MAN_HEAD_START + 1
	_dust_time = 0.0
	move_player(_walkable(marker("bar_door") + Vector2(0, 24)))
	GameState.notify("Catch him before he reaches his skiff. Jump over the dust with Space or Shift.")

func _clear_clouds() -> void:
	for cloud in _clouds:
		if is_instance_valid(cloud):
			cloud.queue_free()
	_clouds.clear()

func dust_at(at: Vector2) -> float:
	var most := 0.0
	for cloud in _clouds:
		if is_instance_valid(cloud) and (cloud as DustCloud).covers(at):
			most = maxf(most, (cloud as DustCloud).strength())
	return most

func movement_factor(at: Vector2, _mover: Node = null) -> float:
	return lerpf(1.0, DUST_SLOW, minf(1.0, dust_at(at) * 2.0)) if step == "chase" else 1.0

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var alive: Array[Node2D] = []
	for cloud in _clouds:
		if is_instance_valid(cloud) and not cloud.is_queued_for_deletion():
			alive.append(cloud)
	_clouds = alive
	var blind := dust_at(player.global_position) if step == "chase" else 0.0
	if _veil != null:
		var material := _veil.material as ShaderMaterial
		var now := float(material.get_shader_parameter("dust") if material.get_shader_parameter("dust") != null else 0.0)
		material.set_shader_parameter("dust", move_toward(now, blind, delta * 3.0))
	_step_davor(delta)
	if step == "chase":
		_step_chase(delta)
	elif step == "caught" and player.global_position.distance_to(man.position) <= CATCH_DISTANCE:
		_set_step("questions")
		_questions()

func _step_chase(delta: float) -> void:
	if _davor_jumped:
		return
	if _route_index < CHASE_ROUTE.size():
		var target: Vector2 = CHASE_ROUTE[_route_index]
		man.position = man.position.move_toward(target, MAN_SPEED * delta)
		if man.position.distance_to(target) < 0.5:
			_route_index += 1
		_dust_time += delta
		if _dust_time >= DUST_EVERY:
			_dust_time = 0.0
			var cloud := DustCloud.new(man.position + Vector2(0, -6), DUST_RADIUS, DUST_SECONDS)
			add_child(cloud)
			_clouds.append(cloud)
	var gap := player.global_position.distance_to(man.position)
	if gap <= CATCH_DISTANCE:
		_davor_jumps()
		return
	if gap > LOSE_DISTANCE:
		_lost_him()
		return
	# On the pad, close enough behind him: Davor jumps off the bridge to the ramp.
	if _route_index >= CHASE_ROUTE.size() - 3 and gap <= JUMP_DISTANCE:
		_davor_jumps()
	elif _route_index >= CHASE_ROUTE.size():
		_lost_him()

func _lost_him() -> void:
	_set_step("lost")
	_clear_clouds()
	_scene(_lines([
		["", "The dust closes over everything. When it clears, he is gone, and the dream folds back on itself."],
		["Davor", "(From far away.) Again, kid. Faster."],
	]), _start_chase)

## Davor leaps from the bridge in one long arc and lands on the skiff's ramp,
## between the man and his ship.
func _davor_jumps() -> void:
	_davor_jumped = true
	_clear_clouds()
	var ramp: Vector2 = CHASE_ROUTE[CHASE_ROUTE.size() - 1]
	var from := davor.position
	var arc := create_tween()
	arc.tween_method(func(t: float) -> void:
		davor.position = from.lerp(ramp, t) + Vector2(0, -sin(t * PI) * 60.0), 0.0, 1.0, 0.7)
	arc.tween_callback(func() -> void:
		shake_camera(0.25, 3.0)
		man.position = _walkable(ramp + Vector2(30, 0))
		_set_step("caught")
		_scene(_lines([
			["", "Davor goes off the bridge in one jump and comes down on the ramp of the skiff, hard enough to shake it."],
			["Davor", "Going somewhere?"],
		])))

# ---------- Davor walking with the player ----------

## Davor walks the player's trail a few steps behind. He is slowed by the
## dust like everyone else, and stays put while he holds the ramp or sits at
## the counter.
func _step_davor(delta: float) -> void:
	if not is_instance_valid(davor) or not davor.visible or _davor_jumped or step in ["caught", "questions", "photo", "amends"]:
		return
	var at := player.global_position
	if _trail.is_empty() or _trail[-1].distance_to(at) > 4.0:
		_trail.append(at)
		if _trail.size() > 40:
			_trail.pop_front()
	if _trail.size() < 6:
		return
	var target: Vector2 = _trail[_trail.size() - 6]
	if davor.position.distance_to(at) < 20.0:
		return
	davor.position = davor.position.move_toward(target, DAVOR_SPEED * movement_factor(davor.position) * delta)

# ---------- 4. the questions ----------

func _questions() -> void:
	man.set_texture(MAN_CAUGHT)
	_scene(_lines([
		["", "You grab his collar. His cap falls off. The whole left half of his face is velvet, from the brow to the chin, with pale spots in it."],
		["Man", "I didn't do anything! I was drinking! A man can drink!"],
		["Davor", "Then why run?"],
		["Man", "Because you looked at my hand! Everybody looks at the hand!"],
		["You", "A Senator is dead. Painted that colour."],
		["Man", "(He goes white, the half of him that still can.) Not me. I swear it. I can't walk through walls. All I can do is the dust."],
		["Davor", "Then tell us where the dust came from."],
		["Man", "...They took me off a fishing boat. A year ago, maybe more. Me and the whole crew."],
		["Man", "Needles. And the dust, every day. They wanted to see what it does to people. Most of the others died. I got this, and I got out."],
		["You", "Who are they?"],
		["Man", "The Velvet Pups. They wrote it on the walls of the cells. \"Velvet is coming to you all.\""],
		["Davor", "(He looks at you.) The same words."],
		["Man", "I don't know where the place was. They moved us in the dark. But they picked people at a fighting ring. Fighters who were good, and nobody would miss."],
		["Man", "And once a man came to look at us. Just looked. His eyes were white. Like milk."],
		["Davor", "You're coming with us. Nobody's putting needles in you where we're going."],
		["Davor", "(To you.) Good work, kid. Back to the bar. We've got a tab to settle."],
	]), _back_to_bar)

# ---------- 5. the photo ----------

func _back_to_bar() -> void:
	screen_flash(Color.BLACK, 0.8, 0.3)
	man.visible = false
	davor.position = _walkable(marker("bar") + Vector2(-20, 24))
	move_player(_walkable(marker("bar") + Vector2(0, 24)))
	_set_step("photo")

func _photo_scene() -> void:
	_scene(_lines([
		["Krešo", "Back already? You ran out of here like the bar was on fire. You didn't pay."],
		["Davor", "Put it on the tab."],
		["Krešo", "The tab. The famous tab. (He takes a camera from under the counter.) You know what this is?"],
		["Krešo", "If you don't pay your bills again, this goes on the wall. Everybody who walks in will know your faces."],
		["Krešo", "(He pushes the camera at the man in tartan.) You. Press the button when I say. And give it back after."],
		["", "Davor laughs and throws an arm round your shoulders. Behind the counter, Krešo picks up a glass and starts wiping it, very seriously."],
		["Krešo", "Smile, nephew."],
	]), _photo_taken)

func _photo_taken() -> void:
	screen_flash(Color.WHITE, 1.4, 0.4)
	_start_amends()

# ---------- 6. the amends ----------

func _start_amends() -> void:
	_set_step("amends")
	for regular in regulars.values():
		(regular as Node2D).visible = false
	for body in actors_root.get_children():
		if body.has_meta("drinker"):
			(body as Node2D).visible = false
	kreso.visible = false
	man.visible = false
	_look.color = Color(0.78, 0.8, 0.9)
	player.set_costume_texture("")
	davor.set_texture(OLD_DAVOR)
	davor.title = "Talk to Davor"
	davor.position = _walkable(marker("bar") + Vector2(-16, 22))
	move_player(_walkable(ROOM_RECT.get_center() + Vector2(0, 40)))
	_scene(_lines([
		["", "The flash fades, and the bar is empty. The glasses are gone, and so is Krešo."],
		["", "Your hands are your own again."],
		["", "At the counter sits Davor. Not the young one. Grey beard, the cap, the Elite Armor. He is looking at the photo on the wall."],
	]))

func _amends_talk() -> void:
	_scene(_lines([
		["Davor", "There you are."],
	]), Callable(), [
		_choice("\"I'm sorry. I was right there, and I couldn't help you.\"", _amends_sorry),
		_choice("\"Thank you. For all of it.\"", _amends_thanks),
	])

func _amends_sorry() -> void:
	_scene(_lines([
		["You", "I was right there. Stuck in that gold, and I had to watch."],
		["Davor", "You were stuck because Julius put you there. That's on him, not on you."],
		["Davor", "And you got out. You finished it. I saw."],
	]), _amends_end)

func _amends_thanks() -> void:
	_scene(_lines([
		["You", "You came for me on Bavarin. You trained me. You carried that arrow the whole way and never said a word."],
		["Davor", "Somebody had to carry it. I'm glad it was me, and I'm glad it ended with you."],
	]), _amends_end)

func _amends_end() -> void:
	_scene(_lines([
		["You", "I don't know what to do without you."],
		["Davor", "Yes you do. We have a job to do. You still have people to protect."],
		["Davor", "Donat. Opto. That loud lot of Turtles. Veki, and her ship. They'll look to you now."],
		["Davor", "So get up. This is Julius's town. Nobody rests here."],
		["Davor", "(He looks at the photo once more, and smiles.) And pay my tab, one day. Krešo will never let it go."],
		["", "Somewhere far away, someone is shouting your name."],
	]), _wake)

## The MC wakes on a bunk on the Lasta's lower deck (the Lasta's decks on the
## Smokva map), in flight. Donat and Opto are with him, Veki comes down from
## the helm: they are flying to Breecia. Talked to again, Veki calls them up to
## answer the Breecian warship (talk_to_crew).
func _wake() -> void:
	screen_flash(Color.WHITE, 1.4, 0.3)
	if not GameState.defeated_persistent_enemies.has(DONE_FLAG):
		GameState.defeated_persistent_enemies.append(DONE_FLAG)
	_set_step("waking")
	_look.color = Color.WHITE
	(_veil.material as ShaderMaterial).set_shader_parameter("edge", 0.0)
	davor.visible = false
	poster.visible = false
	var bunk := marker("lower_bunk")
	move_player(_walkable(bunk + Vector2(0, 14)))
	crew["donat"] = Talker.new("Donat", "Talk to Donat", SMOKVA_ART + "donat.png", _walkable(bunk + Vector2(22, 16)), talk_to_crew.bind("donat"))
	crew["opto"] = Talker.new("Opto", "Talk to Opto", "res://assets/art/skamp/opto.png", _walkable(bunk + Vector2(-20, 20)), talk_to_crew.bind("opto"))
	crew["veki"] = Talker.new("Veki", "Talk to Veki", "res://assets/art/iskra/npcs/veki.png", _walkable(marker("lower_stairs") + Vector2(0, 12)), talk_to_crew.bind("veki"))
	for id: String in crew:
		actors_root.add_child(crew[id])
	_scene(_lines([
		["Donat", "Hey. HEY. Wake up, you idiot. Don't you dare."],
		["", "A bunk. The hum of the drive. You are on the Lasta's lower deck, and the floor is moving."],
		["", "Donat is kneeling by the bunk, red hair everywhere. Opto stands behind him with his shield half up, as if that would help."],
		["Opto", "You were out for ages. You were talking. Something about a tab."],
		["Donat", "(He lets out a breath.) Don't do that again. We already lost one."],
		["Donat", "We carried you aboard. Him too. He's in the hold, in Veki's spare sail. We'll find him a proper place."],
		["Veki", "(Coming down the stairs.) Awake? Good. We're out of Ambar and through the worst of it."],
		["Veki", "Course is set for Breecia. Where we were going before all this, before Martin and Julius and the rest of them."],
		["Veki", "No more detours. Nothing left to stop us."],
		["Donat", "Breecia. (He looks at the floor.) Right. I'll come that far."],
		["", "We have a job to do. You can still hear him say it."],
	]), func() -> void:
		_refresh_status()
		GameState.notify("This is the end of the Ambar chapter. Talk to Veki to fly on to Breecia."))

func talk_to_crew(id: String) -> void:
	match id:
		"donat":
			_tell("Donat", "Get some sleep. Real sleep. The kind where you don't talk. We'll talk about Breecia when we're there.")
		"opto":
			_tell("Opto", "I kept the shield up the whole time you were out. Nobody asked me to. I just did.")
		"veki":
			_scene(_lines([
				["Veki", "We're close. Breecia's on the screen. And something big is coming up to meet us. Come and see."],
				["", "Through the porthole a warship slides out of the dark: red and white, three times the Lasta's size, every gun on its side turned towards you."],
				["Veki", "They're hailing us. \"Lasta, cut your drive and stand by to be boarded.\" Polite, for people with that many guns."],
				["Donat", "If they wanted us dead, we'd be dead already."],
				["Opto", "Are those all guns? Those are all guns."],
				["Veki", "I'll tell them who we are. Shall I answer them?"],
			]), Callable(), [
				_choice("Answer the warship", func() -> void: story_travel_requested.emit("phoenix")),
				_choice("Not yet", Callable()),
			])
