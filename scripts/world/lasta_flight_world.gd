class_name LastaFlightWorld
extends GameWorld

## The Lasta's flight from Phoenix to Kalafat, inside her control room. The
## room is the one on the Smokva map (maps/smokva.tmj, the "flight_" markers)
## that SmokvaWorld's flights and FlashbackWorld's waking use; the camera stays
## inside flight_rect_origin..flight_rect_end, so nothing of Smokva shows.
##
## Boarding the Lasta in Phoenix after the war news (PhoenixCouncil) sets
## "phoenix_kalafat_flight" and asks Main for this world (PhoenixWorld's
## lasta_flight_requested). GameState.current_planet stays "phoenix" and
## GameState.current_area stays "exterior", so a save made here is an
## ordinary Phoenix save; Main sees the flight flag on load and opens this
## world instead of Phoenix (Main.world_area). The position saved is the one
## the party had at the Lasta's door in Phoenix (capture_player_position).
##
## The flight, in `step`:
## 1. "aboard": Veki at the helm, Donat, Opto, Olgra and Malko round the
##    room. Talking to Veki sets off: the IceVanillas come up behind the
##    Lasta, their radio lines play (PhoenixCouncil.ICEVANILLAS_RADIO), and
##    the battle opens (IceVanillasBattle).
## 2. "lost": the battle was lost. The party is back in the control room with
##    Olgra's line, and talking to Veki opens the battle again.
## 3. A win: back in the control room, the Bailiff's last line on the radio
##    and a word from Donat and Veki, then the Lasta flies on to Kalafat
##    ("phoenix_icevanillas_beaten"; KalafatWorld plays the landing). The
##    game is saved once the party is on Kalafat.
## A load during the battle opens the control room at "aboard", before the
## battle, and Veki starts it again.
##
## The flight back, from Kalafat to Phoenix (`home`): after Bojko yields
## (KalafatWorld's "fleet_launched") the party boards the Lasta on Kalafat's
## pads (KalafatWorld.board_lasta). GameState.current_planet stays "kalafat",
## so a save made aboard is a Kalafat save at the Lasta's ramp and loads on
## Kalafat. Only Veki, Donat and Opto are aboard: Olgra and Malko fly on the
## flagship with Bojko. There is no battle on this flight; talking to Veki
## sets off, and the Lasta lands in Phoenix, where PhoenixFleetHome plays the
## arrival.
##
## The flight to Dijkhaven (`dijkhaven`): after the Krizmani on the rock
## (KrizmaniRockWorld.DONE_FLAG, before FLOWN_FLAG) Veki takes the party
## aboard (KrizmaniRockWorld.fly_on). Only Veki, Donat and Opto are aboard.
## Talking to Veki sets off: FLOWN_FLAG is set and the Lasta lands in
## Dijkhaven (dijkhaven_requested). A save made aboard loads on the rock,
## beside the Lasta, since FLOWN_FLAG is set only when she sets off.

## Veki sets off for Dijkhaven (Main opens DijkhavenWorld).
signal dijkhaven_requested

const SMOKVA_MAP := "res://maps/smokva.tmj"
const PHOENIX_ART := "res://assets/art/phoenix/"
## Who is aboard: id -> [name, sprite, marker, offset from it].
const CREW := {
	"veki": ["Veki", "res://assets/art/iskra/npcs/veki.png", "flight_helm", Vector2.ZERO],
	"donat": ["Donat", "res://assets/art/smokva/donat.png", "flight_donat", Vector2.ZERO],
	"opto": ["Opto", "res://assets/art/skamp/opto.png", "flight_table", Vector2(-30, 6)],
	"olgra": ["Olgra", PHOENIX_ART + "olgra.png", "flight_davor", Vector2.ZERO],
	"malko": ["Malko", PHOENIX_ART + "malko.png", "flight_stairs", Vector2(26, -26)],
}
const CREW_LINES := {
	"donat": "Kalafat. Shipyards, smoke, and Bojko at the end of it. I've had worse days out.",
	"opto": "A shipyard full of Bojko's people. I've never had a town hate me before I got there.",
	"olgra": "(She is looking out of the porthole, towards Kalafat.) \"Hello, traitors.\" He always did have a way with words.",
	"malko": "(He keeps one hand on the wall.) Bojko hasn't said a word to me since the mountain. Now he writes letters.",
}
## Olgra's line after a lost battle.
const LOST_LINES := [
	["", "The Lasta pulls out of the fight with smoke on her hull. Behind her the powder-blue ship turns and waits."],
	["Olgra", "Pull out and bring her round. They're between us and Kalafat, and they aren't leaving."],
]
## The flight back to Phoenix: what Donat and Opto say, and Veki setting off.
const HOME_CREW := ["veki", "donat", "opto"]
const HOME_LINES := {
	"donat": "Bojko on our left, Sevina somewhere in front. I've had worse company. Not much worse.",
	"opto": "Every ship in Breecia, all flying the same way. I didn't know there were this many.",
}
const HOME_SET_OFF := [
	["Veki", "Phoenix, then, with the whole yard behind us. Hold on to something."],
	["", "The Lasta lifts off from Kalafat's pads. All round her the yard's ships rise one after another and turn for Phoenix."],
]
## After the win, on the way to Kalafat.
## The flight from the rock to Dijkhaven.
const DIJKHAVEN_LINES := {
	"donat": "A Republic city, with Republic guards, and we walk in to ask for a part. I like Veki's friends already.",
	"opto": "A whole city under the Republic's flag, and we're going in to shop. I'll keep my hands in my pockets.",
}
const DIJKHAVEN_SET_OFF := [
	["Veki", "One and a half engines. Strap in, sit still, and if anything falls off, tell me what colour it was."],
	["", "The Lasta lifts off the rock on one good engine and a coughing one, and turns for Nizina."],
	["", "Hours later a grey-green world comes up under her: flat land, long dykes, and a city of brick and canals behind the sea wall. Dijkhaven."],
]
const WON_LINES := [
	["", "The powder-blue ship drifts off behind the Lasta with its engine dead, frost flaking off its sides."],
	["The Bailiff", "(On the radio.) This isn't over, Donat. Tell Bojko he can keep his fleet."],
	["Donat", "He says that every time. (He lets go of the rail.) Veki, take us to Kalafat."],
	["Veki", "Kalafat. Everyone hold on to something."],
]
const START := Vector2(536, 1480)

var markers: Dictionary = {}
var council_flags := PhoenixWorld.FLAG_PREFIX
## "aboard" (before the battle), "battle", "lost" or "won"; "home" on the
## flight back to Phoenix.
var step := "aboard"
## True on the flight back from Kalafat to Phoenix.
var home := false
## True on the flight from the rock to Dijkhaven.
var to_dijkhaven := false
var crew: Dictionary = {}
var drive_sprite: Sprite2D
var _drive_frames: Array[Texture2D] = []
var _drive_time := 0.0
## The position at the Lasta's door on the planet she left (Phoenix, or
## Kalafat on the flight back), kept for saves made aboard.
var _door_position := Vector2.ZERO
var _busy := false

## A person or a place to talk to, as in FlashbackWorld.
class Talker extends Node2D:
	var title := ""
	var action: Callable
	var sprite: Sprite2D

	func _init(id: String, prompt: String, texture: String, at: Vector2, on_use: Callable) -> void:
		name = id
		title = prompt
		action = on_use
		position = at
		if texture != "":
			sprite = Sprite2D.new()
			sprite.centered = false
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.texture = load(texture) as Texture2D
			sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
			add_child(sprite)

	func _ready() -> void:
		add_to_group("interactable")

	func _process(_delta: float) -> void:
		z_index = 100 + int(position.y)

	func get_interaction_text() -> String:
		return title

	func get_interaction_position() -> Vector2:
		return global_position

	func interact(_actor: Node) -> void:
		if action.is_valid():
			action.call()

func _ready() -> void:
	add_to_group("game_world")
	_door_position = GameState.player_position
	home = GameState.current_planet == "kalafat"
	to_dijkhaven = not home and has_flag(KrizmaniRockWorld.DONE_FLAG) and not has_flag(KrizmaniRockWorld.FLOWN_FLAG)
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
	_spawn_player(marker("flight_entry"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("flight_entry")
	player.respawn_location_name = "the Lasta"
	_build_drive()
	_build_crew()
	_build_spots()
	# Main calls apply_loaded_state.

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, START))

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

func _build_drive() -> void:
	for phase in 4:
		_drive_frames.append(load("res://assets/art/otpornik/drive_%d.png" % phase) as Texture2D)
	drive_sprite = Sprite2D.new()
	drive_sprite.name = "Drive"
	drive_sprite.texture = _drive_frames[0]
	drive_sprite.centered = false
	drive_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drive_sprite.scale = Vector2(2, 2)
	drive_sprite.position = marker("flight_machine")
	drive_sprite.z_index = 100 + int(drive_sprite.position.y + _drive_frames[0].get_height() * 2)
	add_child(drive_sprite)

func _build_crew() -> void:
	for id: String in CREW:
		if (home or to_dijkhaven) and id not in HOME_CREW:
			continue
		var entry: Array = CREW[id]
		var at := _walkable(marker(entry[2]) + entry[3])
		crew[id] = Talker.new(String(entry[0]), "Talk to %s" % entry[0], entry[1], at, talk_to.bind(id))
		actors_root.add_child(crew[id])

## The things in the room to look at; the airlock and the stairs stay shut.
func _build_spots() -> void:
	var spots := {
		"flight_drive": ["Look at the drive", "Four square cylinders pump on their bed of flagstones. Under them, behind the brass window, the star drive glows."],
		"flight_table": ["Look at the chart table", "Veki's charts, with a new one on top: Nizina, its sea wall, and Dijkhaven's harbour, ringed in pencil." if to_dijkhaven else "Veki's charts, with a new one on top: Phoenix, the strait, and Kalafat's yards, ringed in pencil."],
		"flight_posters": ["Look at the posters", "Old posters on the wood panels: a dust-race, a fish market, a band nobody aboard has heard of."],
		"flight_airlock": ["Look at the airlock", "The airlock is sealed for the flight. Outside there is nothing but dust and dark."],
		"flight_stairs": ["Look down the stairs", "The lower deck, dark and humming. Nobody is going to sleep on this flight."],
	}
	for id: String in spots:
		var text := String(spots[id][1])
		actors_root.add_child(Talker.new("Spot_" + id, spots[id][0], "", marker(id), func() -> void: _tell("", text)))

func _process(delta: float) -> void:
	_drive_time += delta
	if drive_sprite != null and not _drive_frames.is_empty():
		drive_sprite.texture = _drive_frames[int(_drive_time * 6.0) % _drive_frames.size()]

func move_player(to: Vector2) -> void:
	player.global_position = to
	player.velocity = Vector2.ZERO
	refresh_camera()

func refresh_camera() -> void:
	if _camera == null:
		return
	var rect := Rect2(marker("flight_rect_origin"), marker("flight_rect_end") - marker("flight_rect_origin"))
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

func location_title() -> String:
	if to_dijkhaven:
		return "LASTA · CONTROL ROOM, FLYING TO DIJKHAVEN"
	return "LASTA · CONTROL ROOM, FLYING TO PHOENIX" if home else "LASTA · CONTROL ROOM, FLYING TO KALAFAT"

func story_status_text() -> String:
	match step:
		"dijkhaven":
			return "On the Lasta with Donat and Opto. Her engine coil is cracked, and Veki's friend in Dijkhaven may have a new one. Talk to Veki at the helm to set off."
		"home":
			return "On the Lasta with Donat and Opto. The fleet is flying back to Phoenix to meet Sevina. Talk to Veki at the helm to set off."
		"battle":
			return "The IceVanillas are on the Lasta's tail."
		"lost":
			return "The IceVanillas are still between the Lasta and Kalafat. Talk to Veki at the helm to turn and fight."
		"won":
			return "The IceVanillas are beaten. On to Kalafat."
	return "On the Lasta, flying to Kalafat with Olgra and Malko. Talk to Veki at the helm to set off."

## Only walking and talking aboard: no attacks, glitches or party keys.
func only_walk_and_talk() -> bool:
	return true

## The party keeps its place at the Lasta's door on the planet she left in saves.
func capture_player_position() -> void:
	GameState.player_position = _door_position

func apply_loaded_state() -> void:
	close_ship_battle()
	_busy = false
	_set_step("dijkhaven" if to_dijkhaven else ("home" if home else "aboard"))
	move_player(_walkable(marker("flight_entry")))

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(council_flags + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(council_flags + id)

func _set_step(next: String) -> void:
	step = next
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func talk_to(id: String) -> void:
	if _busy or ship_battle_open():
		return
	if id == "veki":
		_talk_to_veki()
		return
	var lines: Dictionary = DIJKHAVEN_LINES if to_dijkhaven else (HOME_LINES if home else CREW_LINES)
	_tell(String(CREW[id][0]), String(lines[id]))

func _talk_to_veki() -> void:
	if to_dijkhaven:
		_busy = true
		_scene(_lines(DIJKHAVEN_SET_OFF), _fly_to_dijkhaven)
		return
	if home:
		_busy = true
		_scene(_lines(HOME_SET_OFF), _fly_home)
		return
	if step == "lost":
		_scene(_lines([["Veki", "Bringing her round. Hold on."]]), open_battle)
		return
	_scene(_lines([["Veki", "Phoenix is behind us. Kalafat's half a day out."]] + PhoenixCouncil.ICEVANILLAS_RADIO), open_battle)

func open_battle() -> ShipBattle:
	_set_step("battle")
	return open_ship_battle("icevanilla_ship", IceVanillasBattle.LINES, IceVanillasBattle.CREW, _battle_finished, "lasta", IceVanillasBattle.new())

## Lost: back in the control room with Olgra's line. Won: the Bailiff's last
## word on the radio, then on to Kalafat, saved there.
func _battle_finished(result: String) -> void:
	if result != "won":
		_set_step("lost")
		_scene(_lines(LOST_LINES), _refresh_after_loss)
		return
	set_flag(PhoenixCouncil.ICEVANILLAS_FLAG)
	_set_step("won")
	_busy = true
	_scene(_lines(WON_LINES), _fly_on)

func _refresh_after_loss() -> void:
	GameState.notify("Talk to Veki at the helm to turn and fight again.")

func _fly_on() -> void:
	story_travel_requested.emit("kalafat")
	if GameState.current_planet == "kalafat":
		GameState.save_game(false)

## The flight back lands in Phoenix; PhoenixFleetHome plays the arrival and saves.
func _fly_home() -> void:
	story_travel_requested.emit("phoenix")

## The flight to Dijkhaven: the flag first, so a save there loads in the city.
func _fly_to_dijkhaven() -> void:
	set_flag(KrizmaniRockWorld.FLOWN_FLAG)
	dijkhaven_requested.emit()

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	for id: String in CREW:
		if CREW[id][0] == speaker and crew.has(id):
			focus = crew[id]
	if speaker == "You":
		focus = player
	return {"speaker": speaker, "text": text, "focus": focus}

func _lines(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return _line(pair[0], pair[1]))

func _scene(lines: Array, finished: Callable = Callable()) -> void:
	var ui := _ui()
	if ui != null:
		ui.play_scene(lines, finished)
	else:
		for line: Dictionary in lines:
			GameState.notify(String(line["text"]))
		if finished.is_valid():
			finished.call()

func _tell(speaker: String, text: String) -> void:
	_scene([_line(speaker, text)])
