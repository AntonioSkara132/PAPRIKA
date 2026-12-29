class_name Rock77World
extends GameWorld

## Rock 77, a dead rock a few hours from Phoenix, where Gregorio meets the
## Sokoli. Built by tools/build_rock77_world.py from the approved concept
## (tools/create_rock77_concept.py).
##
## Outside: the Lasta's pad in the south-west, the Sokoli ship's pad in the
## west, the Breecian warship's pad in the north-east; the open meeting ground
## in the middle; the raised watch ledge in the south-east, entered only by its
## steps on the west side; the mining trench from the meeting ground back to
## the Sokoli pad; the abandoned outpost in the north; the beacon in the east
## and the old mine scrap in the south.
##
## The separate areas lie below the outside on the map, each in its own slot,
## and the camera stays inside the one the player is in (area()). Each pair of
## LINKS joins two places: using one end puts the party at the other end's
## "<name>_at" marker. The numbers are those of the levels sheet:
##  1. The Lasta's ramp and her hold.
##  2. The Sokoli ship's ramp and its hold (open only before the meeting, while
##     the Sokoli are out on the meeting ground).
##  3. The warship's ramp and its hold.
##  4. The ledge steps (walked on the outside map).
##  5. The outpost's outer door and the airlock.
##  6. The airlock's inner door and the mess dome.
##  7. The mess dome's door and the bunk container.
##  8. The hatch in the mess floor and the cold store below.
##  9. The trench ramp (walked on the outside map), the Sokoli's way back.
##
## The Lasta comes here from the dinner in Phoenix (PhoenixWorld.news_scene,
## unlocked by GameState.ROCK77_UNLOCK_FLAG). Donat and Opto travel in the
## party: key 2 is Donat's body, key 3 Opto's. Veki stays by the Lasta.
## Gregorio and the KUD (Malko, Štipki, Olgra, Bojko) come in the warship, in
## their armour. Flasta, Pjeskers and Cena came in the Sokoli ship. The
## Republic comes late, in its own ship: Sevina, the new Istrator, with four
## Admins: Dvornik (in a plain coat, his Elite Armor lost to the player on
## Smokva), Zvonko, Mladen and Miško. Their ship is not on the map; it lands
## on open ground south of the meeting ground ("republic_ship_at") and leaves
## again (from the approved sheet, tools/create_rock77_republic_concept.py).
##
## The story, each step a flag with FLAG_PREFIX in
## GameState.defeated_persistent_enemies, so a save at any step loads there:
##  1. Arriving, the party steps out of the Lasta and sees the three ships
##     (arrival_scene); then "landed".
##  2. The party walks to the meeting ground, where Gregorio and the KUD join
##     them. The Sokoli are selling the KinderYouth children they hold; the
##     children are not on the rock, and only the Sokoli know where they are.
##     Gregorio bids, and Flasta says another buyer is running late
##     (meeting_scene). The Republic ship lands and its five walk over
##     (_republic_lands).
##  3. The standoff, with no fight: the Sokoli in the west, Gregorio with the
##     KUD and the party in the north-east, the Republic in the south. Sevina
##     and Gregorio bid against each other; when Gregorio steps forward she
##     makes spears come up out of the rock and out of the air around him and
##     Donat, all pointing at them (_raise_spears). The Republic wins at a
##     million a head. The Sokoli will hand the children over later, at a
##     place and time they choose, when the rest of the gold comes
##     (standoff_scene, sold_scene); then "met". Both ships leave (_depart).
##  4. Gregorio, the KUD and the party alone on the meeting ground; Gregorio
##     says the handover must not happen (after_scene). Then "done", and the
##     story goes back to Phoenix, where he asks them to stop it
##     (PhoenixWorld.study_scene).
## A load before "met" leaves the party where it was and the standoff starts
## again from the meeting; a load after it plays the last scene.

const ROCK77_MAP := "res://maps/rock77.tmj"
const OUTSIDE_RECT := Rect2(0, 0, 1280, 896)
const AREAS := {
	"lasta_hold": "LASTA HOLD",
	"sokoli_hold": "SOKOLI HOLD",
	"breecia_hold": "WARSHIP HOLD",
	"airlock": "THE AIRLOCK",
	"mess": "THE MESS DOME",
	"container": "THE CONTAINER",
	"cold_store": "THE COLD STORE",
}
const LINKS := {
	"lasta_ramp": "lasta_hold_ramp_at", "lasta_hold_ramp": "lasta_ramp_at",
	"sokoli_ramp": "sokoli_hold_ramp_at", "sokoli_hold_ramp": "sokoli_ramp_at",
	"breecia_ramp": "breecia_hold_ramp_at", "breecia_hold_ramp": "breecia_ramp_at",
	"outpost_door": "airlock_outer_at", "airlock_outer": "outpost_door_at",
	"airlock_inner": "mess_west_at", "mess_west": "airlock_inner_at",
	"mess_east": "container_door_at", "container_door": "mess_east_at",
	"mess_hatch": "cold_hatch_at", "cold_hatch": "mess_hatch_at",
}
const SPOTS := {
	"lasta_ramp": "Walk up into the Lasta",
	"lasta_hold_ramp": "Walk down the ramp",
	"sokoli_ramp": "Walk up into the Sokoli ship",
	"sokoli_hold_ramp": "Walk down the ramp",
	"breecia_ramp": "Walk up into the warship",
	"breecia_hold_ramp": "Walk down the ramp",
	"outpost_door": "Go into the outpost",
	"airlock_outer": "Go outside",
	"airlock_inner": "Go into the mess dome",
	"mess_west": "Go into the airlock",
	"mess_east": "Go into the container",
	"container_door": "Go back to the mess dome",
	"mess_hatch": "Climb down the hatch",
	"cold_hatch": "Climb up to the mess dome",
	"beacon": "Look at the beacon",
	"crystals_w": "Look at the crystals",
	"crystals_s": "Look at the crystals",
	"drill_rig": "Look at the drill rig",
	"mine_carts": "Look at the mine carts",
	"dish": "Look at the dish",
	"solar_panel": "Look at the solar panel",
	"survey_flag": "Look at the flag",
	"sokoli_ship": "Look at the Sokoli ship",
	"warship": "Look at the warship",
	"lasta_crates": "Look at the crates",
	"drive_bench": "Look at the drive bench",
	"galley": "Look at the galley",
	"hammocks": "Look at the hammocks",
	"benches": "Look at the benches",
	"gear_rack": "Look at the gear rack",
	"suit_locker": "Look at the suit locker",
	"helmet": "Look at the helmet",
	"mess_table": "Look at the table",
	"stove": "Look at the stove",
	"cupboards": "Look in the cupboards",
	"bunks": "Look at the bunks",
	"star_chart": "Look at the star chart",
	"water_tanks": "Look at the tanks",
	"cold_crates": "Look at the crates",
}
const LOOKS := {
	"beacon": "A navigation beacon on a steel mast, its red lamp still blinking. Nobody has serviced it in years; the lamp just goes on.",
	"crystals_w": "Pink crystals grow out of the rock past the edge, glowing faintly. They are cold to the touch, and they hum if you put your ear to them.",
	"crystals_s": "A clump of blue crystals in a hollow, lit from inside. Someone has chipped a few off and left the chips lying.",
	"drill_rig": "An old drill rig, rusted to the colour of the rock. The bit is still down in its hole. Whatever they were looking for, they stopped looking.",
	"mine_carts": "Mine carts on a short bit of track that goes nowhere. One of them is still full of grey ore.",
	"dish": "A dish antenna on a pole, pointed at nothing in particular. The cable from it has been cut.",
	"solar_panel": "A solar panel lying flat on the ground where it fell. Dust has covered most of it; the corner that shows is cracked.",
	"survey_flag": "A white survey flag on a pole, at the edge of the meeting ground. There is no wind on Rock 77, so it just hangs there.",
	"sokoli_ship": "The Sokoli ship: a lean grey hull with fins like a bird's tail, and a hawk painted on the nose. Its ramp is down.",
	"warship": "The Breecian warship, red and white, sitting on the north-east pad with all its guns pointing at the Sokoli ship.",
	"lasta_crates": "The Lasta's crates, lashed down: food, water, spare parts. Opto has written his name on one of them.",
	"drive_bench": "Veki's drive bench, with the tools laid out in the order she uses them. You don't touch it.",
	"galley": "Pjeskers's galley: a stove, a dozen pans, a string of dried peppers. The pot on the stove is still warm.",
	"hammocks": "Hammocks, four of them, slung between the ribs of the hull. None of them is small enough for a child. Whoever the Sokoli hold, they are not on this ship.",
	"benches": "Benches along both walls for the soldiers, with red-and-white cushions. Even the warship's benches are decorated.",
	"gear_rack": "Racks of helmets and breastplates in red and white, each with a number. Number one is empty.",
	"suit_locker": "A locker of pressure suits, cracked and stiff with age. One has a name tape: R. KOVAČ, SURVEY.",
	"helmet": "A helmet on the floor, its visor smashed. Somebody left in a hurry, or somebody didn't leave.",
	"mess_table": "A long table with the chairs pushed back, as if the crew got up in the middle of dinner. The plates are still there.",
	"stove": "A cold iron stove. A pan sits on it with something black and hard stuck to the bottom.",
	"cupboards": "Cupboards, one door hanging off. Tins with faded labels: beans, beans, peaches, beans.",
	"bunks": "Two bunks in the tilted container. The beds slope; whoever slept here slept with their feet up.",
	"star_chart": "A star chart pinned to the wall, with Rock 77 circled and three red dots near it. Next to one dot someone has written: DON'T.",
	"water_tanks": "Water tanks frozen solid. Frost has grown on them in feathers.",
	"cold_crates": "Crates of survey samples, labelled by date. The last date is twenty years ago, the year of the Fall.",
}
const ART := "res://assets/art/rock77/"
const SOKOLI_ART := "res://assets/art/ambar/"
const FLAG_PREFIX := "rock77_"
## The meeting starts when the body the player is in comes this close to "meet_party".
const MEET_RADIUS := 90.0
## The KUD, in the order of the kud_<n>, meet_kud_<n> and ledge_kud_<n> markers.
const KUD := {
	"malko": {"name": "Malko", "lines": [
		"The President likes to talk first. Then he likes to talk second. Stay close to him.",
		"Three ships on a rock the size of a village. I've been to weddings with more room.",
	]},
	"stipki": {"name": "Štipki", "lines": [
		"(He looks at the Sokoli ship and spits on the rock.)",
		"Cold place. Like home, without the goats.",
	]},
	"olgra": {"name": "Olgra", "lines": [
		"They have them somewhere. Not here; they're not stupid. Somewhere.",
		"(She watches the Sokoli and does not blink.)",
	]},
	"bojko": {"name": "Bojko", "lines": [
		"If the President says fight, I fight. If he says watch, I watch. Today, I think, we watch.",
		"The lance stays on my back. He told me. He didn't say why.",
	]},
}
const KUD_ORDER := ["malko", "stipki", "olgra", "bojko"]
const SOKOLI := ["flasta", "pjeskers", "cena"]
const SOKOLI_NAMES := {"flasta": "Flasta", "pjeskers": "Pjeskers", "cena": "Cena"}
## Cena is invisible; she is drawn see-through.
const CENA_ALPHA := 0.4
## The Republic, in the order they stand ("rep_<id>" markers) and come down the ramp.
const REPUBLIC := {
	"sevina": {"name": "Sevina", "level": 17, "art": "res://assets/art/republic/sevina.png"},
	"dvornik": {"name": "Dvornik", "art": "res://assets/art/dvornik/dvornik_plain.png"},
	"zvonko": {"name": "Zvonko", "art": "res://assets/art/kizaru/zvonko.png"},
	"mladen": {"name": "Mladen", "art": "res://assets/art/kizaru/mladen.png"},
	"misko": {"name": "Miško", "art": "res://assets/art/republic/clerk_admin.png"},
}
const REPUBLIC_ORDER := ["sevina", "dvornik", "zvonko", "mladen", "misko"]
const REPUBLIC_SHIP_ART := "res://assets/art/smokva/kizaru_ship_side.png"
const SPEAR_ART := "res://assets/art/republic/spear.png"
## How fast people walk to their places and back to the ships.
const WALK_SPEED := 70.0
## How fast the Sokoli go back down the trench to their ship.
const RUN_SPEED := 120.0
## The Republic ship comes down this far and this long, and shakes as it lands.
const LANDING_SECONDS := 2.6
## Sevina's spears: how long one takes to come out of the rock, the pause
## between one and the next, and how far from the target they start.
const SPEAR_GROW_SECONDS := 0.3
const SPEAR_STAGGER := 0.08
## The ground spears stand in front of and beside the target, far enough out
## that their tips stop just short of its chest (a spear is 27 px long).
const SPEAR_GROUND_RADIUS := 32.0
const SPEAR_GROUND_ANGLES := [-0.15, 0.25, 0.75, 1.15]
const SPEAR_AIR_RADIUS := 36.0
const SPEAR_AIR_ANGLES := [0.2, 0.5, 0.8]
## The ship's take-off: the shake before it lifts, and the climb.
const SHIP_SHAKE_SECONDS := 0.8
const SHIP_RISE := 320.0
const SHIP_RISE_SECONDS := 2.4
## How long the camera takes to look over to the ship, and back.
const VIEW_SECONDS := 1.6
## The beacon lamp blinks on and off this often.
const BEACON_BLINK := 0.6
const ROCK_LIGHT := Color(0.9, 0.9, 1.0)

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var veki: StationStaff
var gregorio: StationStaff
var kud: Dictionary = {}
## The Sokoli standing about before the fight (pictures that talk).
var sokoli_statics: Dictionary = {}
var party: TravelParty
var party_donat: DonatFighter
var party_opto: OptoFighter
var sokoli_ship: Sprite2D
var republic_ship: Sprite2D
## The Republic's five, shown only while they are on the rock.
var republic: Dictionary = {}
## Sevina's spears while they stand in the rock.
var spears: Array[Sprite2D] = []
var beacon_lamp: ColorRect
var light: CanvasModulate
## The node the camera sits on while the standoff plays.
var view_point: Node2D
## People walking somewhere on their own: node -> the points still ahead of
## them, and what to call when they arrive.
var _walking: Dictionary = {}
var _standoff_on := false
var _ships_gone := 0
var _player_was_target := true
var _spots: Dictionary = {}
var _talks: Dictionary = {}
var _camera_area := ""
var _blink := 0.0
var _view_tween: Tween
var _ship_tweens: Array[Tween] = []

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(ROCK77_MAP):
		push_error("Rock 77 map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	# The space between the separate areas is black.
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color.BLACK
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROCK77_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	_spawn_player(GameState.ROCK77_ARRIVAL, "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Rock 77"
	light = CanvasModulate.new()
	light.name = "RockLight"
	light.color = ROCK_LIGHT
	add_child(light)
	_spawn_ship()
	_spawn_beacon()
	veki = StationStaff.new()
	veki.name = "Veki"
	veki.configure("rock77:veki", "Veki", "res://assets/art/iskra/npcs/veki.png", marker("veki_post"))
	actors_root.add_child(veki)
	veki.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_veki())
	view_point = Node2D.new()
	view_point.name = "ViewPoint"
	add_child(view_point)
	_spawn_spots()
	_spawn_people()
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.ROCK77_ARRIVAL))

## Which area `at` is in (the controlled body by default): "rock" outside, a
## key of AREAS, or "" for the empty space between the areas.
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if OUTSIDE_RECT.has_point(spot):
		return "rock"
	for id: String in area_rects:
		if (area_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	return ""

func _area_rect() -> Rect2:
	var id := area()
	return area_rects[id] if area_rects.has(id) else OUTSIDE_RECT

func refresh_camera() -> void:
	if _camera == null:
		return
	var rect := _area_rect()
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

func location_title() -> String:
	var id := area()
	if AREAS.has(id):
		return String(AREAS[id])
	return "ROCK 77"

func story_status_text() -> String:
	var body := party.controlled_name() if party != null else "your own body"
	if not has_flag("landed"):
		return "Rock 77. You are in %s." % body
	if not has_flag("met"):
		return "Gregorio meets the Sokoli on the meeting ground in the middle of the rock. Walk over and join him. 1-3: your body, Donat's, Opto's. You are in %s." % body
	return "The Sokoli and the Republic are gone. Gregorio is waiting on the meeting ground."

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

## True while the standoff plays: the player watches and cannot move.
func standoff_on() -> bool:
	return _standoff_on

## A saved position counts only outside or in one of the areas; the space
## between them is open on the walk grid but nobody can get there. The Sokoli
## hold is gone with the Sokoli ship after the standoff.
func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and area(saved) != "" and tiled_loader.is_walkable_position(saved):
		if not (area(saved) == "sokoli_hold" and has_flag("met")):
			return saved
	return marker("arrival")

func capture_player_position() -> void:
	GameState.remember_player_position(player.global_position)

func apply_loaded_state() -> void:
	_end_standoff_nodes()
	player.global_position = _safe_loaded_position(GameState.player_position)
	player.velocity = Vector2.ZERO
	GameState.player_position = player.global_position
	_sync_party()
	for pair: Array in [["donat", party_donat], ["opto", party_opto]]:
		if is_instance_valid(pair[1]):
			GameState.apply_companion_health(pair[0], pair[1])
	_sync_story()
	refresh_camera()
	if has_flag("done"):
		_back_to_phoenix.call_deferred()
	elif has_flag("met"):
		after_scene.call_deferred()
	elif not has_flag("landed"):
		arrival_scene.call_deferred()

func _on_player_respawned() -> void:
	super._on_player_respawned()
	_sync_party()
	refresh_camera()

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

# ---------- places ----------

## Invisible places to use: the ramps, doors and hatches between the areas,
## and things to look at.
class Rock77Spot extends Node2D:
	signal used(id: String)
	var spot_id := ""
	var text := ""

	func _ready() -> void:
		add_to_group("interactable")

	func get_interaction_text() -> String:
		return text

	func interact(_actor: Node) -> void:
		used.emit(spot_id)

func _spawn_spots() -> void:
	for id: String in SPOTS:
		var spot := Rock77Spot.new()
		spot.name = "Spot_" + id
		spot.spot_id = id
		spot.text = SPOTS[id]
		spot.global_position = marker(id)
		actors_root.add_child(spot)
		spot.used.connect(_on_spot)
		_spots[id] = spot

## The two ships that leave: the Sokoli ship on its pad, and the Republic
## ship, which lands during the meeting. Each is a picture of its own.
func _spawn_ship() -> void:
	sokoli_ship = _ship_sprite("SokoliShip", ART + "sokoli_ship.png", marker("sokoli_ship_at"))
	republic_ship = _ship_sprite("RepublicShip", REPUBLIC_SHIP_ART, marker("republic_ship_at"))
	republic_ship.visible = false

## A ship picture standing with its bottom-left corner at `at`.
func _ship_sprite(id: String, texture: String, at: Vector2) -> Sprite2D:
	var ship := Sprite2D.new()
	ship.name = id
	ship.texture = load(texture) as Texture2D
	ship.centered = false
	ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ship.position = at - Vector2(0, ship.texture.get_height())
	ship.z_index = 100 + int(at.y)
	add_child(ship)
	return ship

## Where `ship` stands when it is on the ground.
func _ship_home(ship: Sprite2D) -> Vector2:
	var at := marker("sokoli_ship_at" if ship == sokoli_ship else "republic_ship_at")
	return at - Vector2(0, ship.texture.get_height())

## The beacon's red lamp, a few pixels that blink over the glow in the ground.
func _spawn_beacon() -> void:
	beacon_lamp = ColorRect.new()
	beacon_lamp.name = "BeaconLamp"
	beacon_lamp.color = Color(1.0, 0.25, 0.2)
	beacon_lamp.size = Vector2(4, 4)
	beacon_lamp.position = marker("beacon_lamp") - Vector2(2, 2)
	beacon_lamp.z_index = 1100
	add_child(beacon_lamp)

func move_player(to: Vector2) -> void:
	if party != null:
		party.move_all(to)
	else:
		player.global_position = to
	player.velocity = Vector2.ZERO
	GameState.remember_player_position(to)
	refresh_camera()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

## Uses spot `id`: up or down a ramp, through a door or a hatch to the other
## end of its link, or a look at something.
func _on_spot(id: String) -> void:
	if _standoff_on:
		return
	if (id == "sokoli_ramp" or id == "sokoli_ship") and has_flag("met"):
		return
	if LINKS.has(id):
		move_player(marker(LINKS[id]))
		return
	if LOOKS.has(id):
		_tell("", LOOKS[id])

# ---------- people ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI if is_inside_tree() else null

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	match speaker:
		"Veki": focus = veki
		"Gregorio": focus = gregorio
		"Donat": focus = party_donat if is_instance_valid(party_donat) else null
		"Opto": focus = party_opto if is_instance_valid(party_opto) else null
	for id: String in KUD:
		if KUD[id]["name"] == speaker and kud.has(id) and (kud[id] as Node2D).visible:
			focus = kud[id]
	for id: String in SOKOLI:
		if SOKOLI_NAMES[id] == speaker and sokoli_statics.has(id) and (sokoli_statics[id] as Node2D).visible:
			focus = sokoli_statics[id]
	for id: String in REPUBLIC:
		if REPUBLIC[id]["name"] == speaker and republic.has(id) and (republic[id] as Node2D).visible:
			focus = republic[id]
	return {"speaker": speaker, "text": text, "focus": focus}

func _lines(pairs: Array) -> Array:
	return pairs.map(func(pair: Array) -> Dictionary: return _line(String(pair[0]), String(pair[1])))

## Plays `lines` in the scene panel. A world that has been taken out of the
## tree (left for another planet, or replaced by a load) plays nothing: a
## scene deferred before that must not move the story on.
func _scene(lines: Array, finished: Callable = Callable(), choices: Array = []) -> void:
	if not is_inside_tree():
		return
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

## The next line in turn for `who`, counting talks since the world loaded.
func next_line(who: String, lines: Array) -> String:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	return String(lines[count % lines.size()])

func _staff(id: String, title: String, texture: String, talk: Callable) -> StationStaff:
	var person := StationStaff.new()
	person.name = id
	person.configure("rock77:" + id, title, texture, Vector2.ZERO)
	actors_root.add_child(person)
	person.service_requested.connect(func(_id: String, _title: String) -> void: talk.call())
	return person

func _spawn_people() -> void:
	gregorio = _staff("Gregorio", "Gregorio", ART + "gregorio.png", talk_to_gregorio)
	for id: String in KUD_ORDER:
		var info: Dictionary = KUD[id]
		kud[id] = _staff("KUD_" + id, String(info["name"]), ART + id + ".png",
			func() -> void: _tell(String(info["name"]), next_line(id, info["lines"])))
	for id: String in SOKOLI:
		var person := _staff("Sokol_" + id, String(SOKOLI_NAMES[id]), SOKOLI_ART + id + ".png", talk_to_sokol.bind(id))
		if id == "cena":
			person.modulate.a = CENA_ALPHA
		sokoli_statics[id] = person
	for id: String in REPUBLIC_ORDER:
		var info: Dictionary = REPUBLIC[id]
		republic[id] = _staff("Republic_" + id, String(info["name"]), String(info["art"]), func() -> void: pass)

## Shows `who` at marker `at`, or hides them when `at` is "".
func _place(who: Node2D, at: String) -> void:
	var on := at != ""
	who.visible = on
	if on:
		who.global_position = _walkable(marker(at))
		who.z_index = 100 + int(who.global_position.y)
		if not who.is_in_group("interactable"):
			who.add_to_group("interactable")
	elif who.is_in_group("interactable"):
		who.remove_from_group("interactable")

## Puts everyone where the story has them.
func _sync_story() -> void:
	var met := has_flag("met")
	_place(gregorio, "meet_gregorio" if met else "gregorio_wait")
	for k in KUD_ORDER.size():
		var id: String = KUD_ORDER[k]
		_place(kud[id], ("meet_kud_%d" if met else "kud_%d") % k)
	for id: String in SOKOLI:
		_place(sokoli_statics[id], "" if met else "sokol_" + id)
	for id: String in REPUBLIC_ORDER:
		_place(republic[id], "")
	for tween in _ship_tweens:
		tween.kill()
	_ship_tweens.clear()
	for ship: Sprite2D in [sokoli_ship, republic_ship]:
		ship.position = _ship_home(ship)
		ship.modulate.a = 1.0
	sokoli_ship.visible = not met
	republic_ship.visible = false
	_spots["sokoli_ramp"].visible = not met
	veki.global_position = marker("veki_post")
	veki.z_index = 100 + int(veki.global_position.y)

func talk_to_veki() -> void:
	if not has_flag("met"):
		_tell("Veki", next_line("veki", [
			"I'm staying with the Lasta. If this goes wrong, I want the engine warm.",
			"Three ships, one rock, and every gun on that warship pointing the same way. Go on. I'll be here.",
		]))
		return
	_tell("Veki", next_line("veki_after", [
		"I saw a yellow ship come down out of nowhere. Republic colours. I had the engine running the whole time.",
		"Are we going back to Phoenix? Say yes. This rock gives me the creeps.",
	]))

func talk_to_gregorio() -> void:
	if not has_flag("met"):
		meeting_scene()
		return
	_tell("Gregorio", "There is nothing more for us on this rock. Come, we go back to Phoenix.")

func talk_to_sokol(id: String) -> void:
	match id:
		"flasta":
			_tell("Flasta", next_line("flasta", [
				"Oh, look who it is. Julius's little problem. Where's your President? We don't talk to errand boys.",
				"Go and fetch him. We haven't got all day.",
			]))
		"pjeskers":
			_tell("Pjeskers", next_line("pjeskers", [
				"(He is eating something out of a pan.) Hungry? No? More for me.",
				"Business first, then lunch. That's the rule. I break it a lot.",
			]))
		_:
			_tell("Cena", next_line("cena", [
				"(A voice from nowhere.) Closer, and I'll take your purse. Then your boots.",
				"(Something taps you on the shoulder. Nobody is there.)",
			]))

func talk_to_donat() -> void:
	if has_flag("met"):
		_tell("Donat", next_line("donat_after", [
			"(He rubs his neck where the spear point was.) She didn't even look at me while she did it.",
			"He stood there with a spear at his throat and said nobody moves. Fine. I didn't move. I won't forget it either.",
		]))
		return
	_tell("Donat", next_line("donat", [
		"Keep your hands where the Sokoli can see them. And keep your eyes on Gregorio.",
		"I said I'd watch. So I'm watching.",
	]))

func talk_to_opto() -> void:
	if has_flag("met"):
		_tell("Opto", next_line("opto_after", [
			"The Republic kills hackers. Those kids won't be safe with her.",
			"Spears out of the ground, spears out of the air. How do you fight someone like that?",
		]))
		return
	_tell("Opto", next_line("opto", [
		"The kids aren't here, are they? I looked at every window of that ship.",
		"It's so quiet. No air, no wind. Just us and the Sokoli.",
	]))

# ---------- the story ----------

## The party steps out of the Lasta onto the rock and sees the three ships.
func arrival_scene() -> void:
	var ui := _ui()
	if not is_inside_tree() or ui != null and ui.scene_playing():
		return
	_scene(_lines([
		["", "Rock 77: a grey rock with no air, a few hours out from Phoenix. Three ships sit on it: the Lasta on her pad in the south-west, the Breecian warship in the north-east, and a lean grey ship with a hawk on its nose in the west."],
		["Veki", "That's the Sokoli ship. I'll stay with the Lasta and keep the engine warm. If you need to leave fast, run."],
		["", "On the open ground in the middle of the rock stand three figures: Flasta, Pjeskers, and a shimmer in the air where Cena must be. Gregorio is walking over from the warship with the KUD."],
		["Donat", "No Nikola. Good."],
		["Opto", "I don't see any kids. Do you see any kids?"],
	]), func() -> void:
		set_flag("landed")
		GameState.notify("Walk to the meeting ground in the middle of the rock."))

## When the body the player is in comes near the meeting ground, the meeting starts.
func _check_meeting() -> void:
	if not has_flag("landed") or has_flag("met") or _standoff_on:
		return
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	if area() == "rock" and controlled_actor().global_position.distance_to(marker("meet_party")) < MEET_RADIUS:
		meeting_scene()

## On the meeting ground: the Sokoli are selling the children; the children
## are not on the rock and only the Sokoli know where they are. Gregorio bids,
## and Flasta says another buyer is running late.
func meeting_scene() -> void:
	var ui := _ui()
	if not is_inside_tree() or ui != null and ui.scene_playing() or _standoff_on:
		return
	_start_standoff()
	screen_flash(Color.BLACK, 0.6, 0.15)
	_scene(_lines([
		["", "Gregorio comes onto the meeting ground in his armour, with the KUD behind him in theirs. He stops a few steps from the Sokoli and smiles as if he were at a dinner."],
		["Gregorio", "Flasta. Pjeskers. And Cena, I assume, somewhere about. You asked for me. Here I am."],
		["Flasta", "Mr President. You know what we have. Thirty-one children with powers, from your KinderYouth. Julius paid us to keep them. Julius is dead."],
		["Flasta", "So now they're ours, and we're selling. Two hundred thousand a head."],
		["Olgra", "Where are they?"],
		["Pjeskers", "Not here, sweetheart. We're not stupid. Only we know where, and if we don't come back, nobody will ever know."],
		["Opto", "(Under his breath.) They're kids. They're talking about kids like they're crates."],
		["Flasta", "(She looks at you.) And you brought Julius's killer along. That costs us sleep. Three hundred a head."],
		["Gregorio", "(Calmly.) Three hundred a head. Very well. Breecia buys its children back."],
		["Flasta", "(She doesn't take his hand. She looks up at the black sky instead.) Wait a minute. Another buyer is running late."],
		["Gregorio", "Another buyer?"],
		["Cena", "(A voice from nowhere.) Listen. You can feel it in the rock."],
	]), _republic_lands)

## The standoff begins: everyone stands in their place, the player and the
## companions cannot move, and the camera leaves the player.
func _start_standoff() -> void:
	_standoff_on = true
	_walking.clear()
	_ships_gone = 0
	if party != null:
		party.select(0)
	move_player(_walkable(marker("stand_party")))
	_player_was_target = player.is_in_group("party_target")
	player.remove_from_group("party_target")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for companion: RaidSoldier in [party_donat, party_opto]:
		if is_instance_valid(companion):
			companion.velocity = Vector2.ZERO
			companion.fights = false
			companion.set_order("hold")
			companion.remove_from_group("party_target")
	_place(gregorio, "stand_gregorio")
	for k in KUD_ORDER.size():
		_place(kud[KUD_ORDER[k]], "stand_kud_%d" % k)
	for id: String in SOKOLI:
		_place(sokoli_statics[id], "sokol_" + id)
	view_point.global_position = marker("standoff_view")
	_camera_on(view_point)
	_camera.position = Vector2.ZERO

## The Republic ship comes down out of the black onto the open ground south of
## the meeting ground, and its five walk over from the ramp.
func _republic_lands() -> void:
	if not is_inside_tree() or not _standoff_on:
		return
	_look_at(marker("landing_view"))
	var home := _ship_home(republic_ship)
	republic_ship.visible = true
	republic_ship.position = home - Vector2(0, SHIP_RISE)
	republic_ship.modulate.a = 0.0
	var tween := create_tween()
	_ship_tweens.append(tween)
	tween.tween_property(republic_ship, "position", home, LANDING_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(republic_ship, "modulate:a", 1.0, LANDING_SECONDS * 0.5)
	for step in int(SHIP_SHAKE_SECONDS / 0.05):
		tween.tween_property(republic_ship, "position", home + Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)), 0.05)
	tween.tween_property(republic_ship, "position", home, 0.05)
	tween.tween_callback(_republic_walks_over)

func _republic_walks_over() -> void:
	_look_at(marker("standoff_view"))
	var left := {"count": REPUBLIC_ORDER.size()}
	var arrived := func() -> void:
		left["count"] -= 1
		if left["count"] == 0:
			standoff_scene()
	for k in REPUBLIC_ORDER.size():
		var id: String = REPUBLIC_ORDER[k]
		var person: Node2D = republic[id]
		_place(person, "rep_ramp")
		person.global_position += Vector2(0, 6 * k)
		_walk(person, [_walkable(marker("rep_" + id))], arrived)

## The camera looks over to `at`.
func _look_at(at: Vector2) -> void:
	if _view_tween != null:
		_view_tween.kill()
	_view_tween = create_tween()
	_view_tween.tween_property(view_point, "global_position", at, VIEW_SECONDS).set_trans(Tween.TRANS_SINE)

## `who` walks through `path`, then `arrived` is called.
func _walk(who: Node2D, path: Array, arrived: Callable = Callable(), speed: float = WALK_SPEED) -> void:
	_walking[who] = {"path": path.duplicate(), "arrived": arrived, "speed": speed}

func _walk_people(delta: float) -> void:
	for who: Node2D in _walking.keys():
		var walk: Dictionary = _walking[who]
		var path: Array = walk["path"]
		if not is_instance_valid(who) or path.is_empty():
			_walking.erase(who)
			var arrived: Callable = walk["arrived"]
			if arrived.is_valid():
				arrived.call()
			continue
		var target: Vector2 = path[0]
		var step := float(walk["speed"]) * delta
		var offset := target - who.global_position
		if offset.length() <= step:
			who.global_position = target
			path.pop_front()
		else:
			who.global_position += offset.normalized() * step
			for child in who.get_children():
				if child is Sprite2D:
					(child as Sprite2D).flip_h = offset.x < 0.0
		who.z_index = 100 + int(who.global_position.y)

## The three groups face each other, and Sevina and Gregorio bid. When
## Gregorio steps forward, she raises her spears.
func standoff_scene() -> void:
	if not is_inside_tree() or not _standoff_on:
		return
	_scene(_lines([
		["", "A yellow ship in navy and gold, Republic colours, sits on the rock where nobody should have been able to land. Five people walk over from its ramp."],
		["", "In front, a woman in gold Elite Armor and a navy tricorn with a white plume, a spear on her shoulder. Behind her four Admins. One of them is Dvornik, in a plain coat, with a pale patch on his chest where his badge used to be."],
		["Sevina", "Sorry we're late. Dvornik had to wipe the ramp."],
		["Dvornik", "It was dusty."],
		["Sevina", "(She looks Gregorio up and down.) The President of Breecia, in person. In his costume. Do they often let you out?"],
		["Gregorio", "(Pleasantly.) And you are?"],
		["Sevina", "Sevina. Istrator of the Republic. Remember the name; you'll be reading it on the receipt."],
		["Zvonko", "Ladies and gentlemen, an auction! In the gold corner, the Republic! In the red-and-white corner, the home team! Place your bids!"],
		["Mladen", "Article 12: the Republic does not bid at auctions. (He looks at Sevina.) ...Article 12 is suspended for today."],
		["Dvornik", "(He has seen you.) You. You took my armour. You walked on my carpet in your boots."],
		["Sevina", "Shut up, Dvornik. You lost your armour to a child. Stand at the back and don't touch anything."],
		["Flasta", "(Grinning now.) Three hundred a head, from the President. Do I hear more?"],
		["Sevina", "Four hundred."],
		["Gregorio", "Five."],
		["Sevina", "Miško."],
		["Miško", "(He unrolls a paper from his scroll tube and lifts his monocle to it.) We are approved to go higher, Istrator. Considerably higher."],
		["Sevina", "Eight hundred a head. In gold. Half of it today, on this rock."],
		["Opto", "(Whispering.) What does the Republic even want with them?"],
		["Sevina", "(She heard.) What happens after delivery is Republic business, boy. Flasta, you're being paid to deliver them alive. Nothing else concerns you."],
		["Gregorio", "Nine hundred."],
		["Miško", "(Politely, reading.) Breecia's treasury, at last count, could not pay nine hundred a head this year, or next. With respect, Mr President."],
		["Gregorio", "(He takes a step towards her.) Then I will find it."],
		["Sevina", "Did I say you could move?"],
	]), func() -> void: _raise_spears([gregorio, party_donat], sold_scene))

## Sevina's power: spears come up out of the rock around each target and out
## of the empty air above them, all pointing at the target. Nobody is hit.
## `done` is called when the last spear is out.
func _raise_spears(targets: Array, done: Callable = Callable()) -> void:
	var texture := load(SPEAR_ART) as Texture2D
	var delay := 0.0
	for target: Node2D in targets:
		if not is_instance_valid(target):
			continue
		var aim := target.global_position + Vector2(0, -16)
		for k in SPEAR_GROUND_ANGLES.size() + SPEAR_AIR_ANGLES.size():
			var from_air := k >= SPEAR_GROUND_ANGLES.size()
			var base: Vector2
			if from_air:
				# Above the target, from upper left round to upper right.
				var angle := PI * (1.0 + float(SPEAR_AIR_ANGLES[k - SPEAR_GROUND_ANGLES.size()]))
				base = aim + Vector2(cos(angle), sin(angle)) * SPEAR_AIR_RADIUS
			else:
				# On the ground round the target's feet, drawn flattened.
				var angle := PI * float(SPEAR_GROUND_ANGLES[k])
				base = target.global_position + Vector2(cos(angle), sin(angle) * 0.6) * SPEAR_GROUND_RADIUS
			var spear := Sprite2D.new()
			spear.name = "Spear"
			spear.texture = texture
			spear.centered = false
			spear.offset = Vector2(-2, -27)
			spear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spear.global_position = base
			spear.rotation = (aim - base).angle() + PI / 2.0
			spear.z_index = 100 + int(maxf(base.y, target.global_position.y + 1.0))
			actors_root.add_child(spear)
			spears.append(spear)
			var tween := spear.create_tween()
			if from_air:
				# A spear out of the air: a gold spark, then the spear is there.
				spear.modulate = Color(1.6, 1.4, 0.6, 0.0)
				tween.tween_interval(delay)
				tween.tween_property(spear, "modulate", Color(1.6, 1.4, 0.6, 1.0), SPEAR_GROW_SECONDS * 0.4)
				tween.tween_property(spear, "modulate", Color.WHITE, SPEAR_GROW_SECONDS)
			else:
				# A spear out of the rock: it grows up from its butt.
				spear.scale = Vector2(1, 0)
				tween.tween_interval(delay)
				tween.tween_property(spear, "scale", Vector2.ONE, SPEAR_GROW_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			delay += SPEAR_STAGGER
	if done.is_valid():
		get_tree().create_timer(delay + SPEAR_GROW_SECONDS + 0.4).timeout.connect(func() -> void:
			if is_inside_tree() and _standoff_on:
				done.call())

## The spears sink back into the rock and fade out of the air.
func _lower_spears() -> void:
	for spear in spears:
		if not is_instance_valid(spear):
			continue
		var tween := spear.create_tween()
		tween.tween_property(spear, "modulate:a", 0.0, 0.5)
		tween.tween_callback(spear.queue_free)
	spears.clear()

## With the spears at Gregorio's and Donat's throats, the Republic wins at a
## million a head. The handover is later, where the Sokoli say.
func sold_scene() -> void:
	if not is_inside_tree() or not _standoff_on:
		return
	_scene(_lines([
		["", "Spears come up out of the rock around Gregorio, and out of the empty air above him, each with a spark of gold where it starts. Another ring closes round Donat. Every point stops a finger's width from a throat. Sevina has not moved. She only pointed."],
		["Sevina", "Stand still, old man. I can make a spear out of anything: the rock, the air. (She smiles at Donat.) Out of you, if you twitch."],
		["Malko", "Mr President?"],
		["Gregorio", "Nobody moves. (Quietly.) Nobody."],
		["Sevina", "A million a head. Gold. Flasta, do we have a deal, or do I start making spears out of your cook?"],
		["Pjeskers", "Hey!"],
		["Flasta", "(She looks at Gregorio, then at the spears.) ...A million a head. Sold. To the Republic."],
		["Zvonko", "SOLD! A knockout in round five! The home team never saw it coming!"],
		["Flasta", "But the children aren't here, Istrator, and you don't get them today. When the first half of the gold is in our hold, we'll tell you where and when. The place is ours to pick. You come with the rest of the gold, and you come small."],
		["Sevina", "Fine. Miško, pay them."],
		["Miško", "The first half is being carried to your ship now. (He writes something and holds it out.) Your receipt."],
		["Sevina", "(To Gregorio, as the spears sink back into the rock.) Go home, President. Build a library about it."],
		["Sevina", "(To you.) And you. The one who beat Dvornik. I'll come for you another day. Today you're not worth the fuel."],
		["Dvornik", "(Quietly, as he passes you.) The armour is mine. I'll have it back. And wipe your feet."],
		["Mladen", "Article 1: the Republic always wins. (For the first time, he smiles.) It is my favourite article."],
	]), func() -> void:
		set_flag("met")
		_depart())

## Both groups go back to their ships: the Sokoli down the mining trench, the
## Republic to its ramp. Each ship takes off when its people are aboard; when
## both are gone, the last scene plays.
func _depart() -> void:
	if not is_inside_tree():
		return
	_lower_spears()
	var sokoli_path: Array = []
	var k := 0
	while markers.has("retreat_%02d" % k):
		sokoli_path.append(marker("retreat_%02d" % k))
		k += 1
	sokoli_path.append(marker("sokoli_ramp_at"))
	sokoli_path.append(marker("sokoli_ramp"))
	_board_group(sokoli_statics.values(), sokoli_path, RUN_SPEED, sokoli_ship)
	_board_group(republic.values(), [marker("rep_ramp")], WALK_SPEED, republic_ship)
	_look_at((marker("sokoli_ramp") + marker("rep_ramp")) * 0.5)

## Everyone in `group` walks `path` and goes aboard; when the last is aboard, `ship` takes off.
func _board_group(group: Array, path: Array, speed: float, ship: Sprite2D) -> void:
	var left := {"count": group.size()}
	for who: Node2D in group:
		var aboard := func() -> void:
			_place(who, "")
			left["count"] -= 1
			if left["count"] == 0:
				_take_off(ship)
		_walk(who, path, aboard, speed)

## `ship` shakes, climbs and is gone.
func _take_off(ship: Sprite2D) -> void:
	var base := _ship_home(ship)
	var tween := create_tween()
	_ship_tweens.append(tween)
	for step in int(SHIP_SHAKE_SECONDS / 0.05):
		tween.tween_property(ship, "position", base + Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)), 0.05)
	tween.tween_property(ship, "position", base, 0.05)
	tween.tween_property(ship, "position", base - Vector2(0, SHIP_RISE), SHIP_RISE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(ship, "modulate:a", 0.0, SHIP_RISE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		ship.visible = false
		_ships_gone += 1
		if _ships_gone == 2:
			_finish_standoff())

func _finish_standoff() -> void:
	_end_standoff_nodes()
	_sync_story()
	after_scene()

## Gives the player back their body and the camera and stops everything the
## standoff started.
func _end_standoff_nodes() -> void:
	if _view_tween != null:
		_view_tween.kill()
	_walking.clear()
	for spear in spears:
		if is_instance_valid(spear):
			spear.queue_free()
	spears.clear()
	if not _standoff_on or player == null:
		return
	_standoff_on = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	if _player_was_target and not player.is_in_group("party_target"):
		player.add_to_group("party_target")
	for companion: RaidSoldier in [party_donat, party_opto]:
		if is_instance_valid(companion):
			companion.fights = true
			if not companion.down and not companion.is_in_group("party_target"):
				companion.add_to_group("party_target")
			companion.set_order("follow")
	_camera_on(controlled_actor())

## After both ships are gone: Gregorio, the KUD and the party alone on the
## meeting ground. The handover must not happen. Then back to Phoenix.
func after_scene() -> void:
	var ui := _ui()
	if not is_inside_tree() or ui != null and ui.scene_playing():
		return
	_sync_story()
	move_player(_walkable(marker("meet_party")))
	screen_flash(Color.BLACK, 0.6, 0.15)
	_scene(_lines([
		["", "The Sokoli ship is a spark in the black, and the yellow ship another, and then nothing. On the meeting ground there are small round holes in the rock where the spears went back in."],
		["Olgra", "The Republic kills hackers. Children or adults, it makes no difference to them. That gold isn't buying anyone a future."],
		["Gregorio", "(He stands looking at the holes for a long time.) I could not match it. Not today. Not with that woman's spears at my throat."],
		["Donat", "(He rubs his neck.) She did all that with one finger. She didn't even take the spear off her shoulder."],
		["Opto", "They're going to kill the kids. We can't just let them."],
		["Gregorio", "We won't. There will be a handover: the Sokoli bring the children, the Republic brings the gold. Somewhere quiet, and soon."],
		["Gregorio", "Come. We go back to Phoenix. Tonight I will tell you what I need from you."],
	]), func() -> void:
		set_flag("done")
		_back_to_phoenix())

## The story goes on in Phoenix (PhoenixWorld.study_scene).
func _back_to_phoenix() -> void:
	if is_inside_tree():
		story_travel_requested.emit("phoenix")

# ---------- the party ----------

## Donat and Opto follow the player. On a load everyone starts next to the
## player, in the player's own body, at full health (apply_loaded_state then
## gives them their saved health).
func _sync_party() -> void:
	if player == null:
		return
	if party == null:
		party = TravelParty.new(self)
		add_child(party)
		party_donat = DonatFighter.new()
		party_donat.name = "PartyDonat"
		party_donat.configure("donat", "Donat", "res://assets/art/smokva/donat.png", _walkable(player.global_position + Vector2(-18, 14)), "sword", 0, self)
		party_donat.max_health = 320
		party_donat.health = 320
		party_donat.armor = 3
		party_donat.speed = 92.0
		party_donat.strike_damage = int(GameData.enemy("donat_duel").get("damage", 28))
		party_donat.apply_ledomat_reward()
		party_donat.strike_cooldown = 1.1
		actors_root.add_child(party_donat)
		party_donat._refresh_health_bar()
		party_donat.set_talk(talk_to_donat)
		party.add_companion(party_donat)
		party_opto = OptoFighter.create(self, _walkable(player.global_position + Vector2(18, 14)), 1)
		actors_root.add_child(party_opto)
		party_opto._refresh_health_bar()
		party_opto.set_talk(talk_to_opto)
		party_opto.add_to_group("opto")
		party_opto.return_point = player.respawn_position
		party.add_companion(party_opto)
	party.select(0)
	for companion: RaidSoldier in [party_donat, party_opto]:
		companion.revive(companion.max_health)
		companion.global_position = _walkable(player.global_position + Vector2(-18 if companion == party_donat else 18, 14))
		companion.set_order("follow")
	party.player_order = "follow"

func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body) or _camera.get_parent() == body:
		return
	_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

func controlled_actor() -> CharacterBody2D:
	if party != null:
		return party.controlled_actor()
	return super.controlled_actor()

func party_leader() -> Node2D:
	return party.controlled_actor() if party != null else player

func attack_as(actor: CharacterBody2D) -> void:
	if _standoff_on:
		return
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

## 1, 2, 3 and Q, R, T for the party (TravelParty). Nobody moves during the
## standoff.
func _unhandled_input(event: InputEvent) -> void:
	if _standoff_on:
		return
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

func drive_player_body(body: Player, delta: float) -> bool:
	if _standoff_on:
		return true
	return party != null and party.drive_player_body(body, delta)

func _process(delta: float) -> void:
	_blink += delta
	if beacon_lamp != null:
		beacon_lamp.visible = fmod(_blink, BEACON_BLINK * 2.0) < BEACON_BLINK
	if not _walking.is_empty():
		_walk_people(delta)

## When the body the player is in changes areas, the camera limits and the
## title follow; near the meeting ground the meeting starts.
func _physics_process(_delta: float) -> void:
	if _camera != null and player != null:
		var id := area()
		if id != _camera_area:
			_camera_area = id
			refresh_camera()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
	_check_meeting()
