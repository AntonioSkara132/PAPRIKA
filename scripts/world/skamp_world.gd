class_name SkampWorld
extends GameWorld

## Skamp: the independent fishing village on the western edge of the Sea of
## Propuh. Built by tools/build_skamp_world.py from the approved concept
## (tools/create_skamp_concept.py).
##
## Outside: the meadow where the Lasta lands in the west, the square with the
## market and the nettle tree in the middle, Opto's house at the top of its
## stair lane, the chapel, the tavern on the shore, the harbour with the net
## loft and the fish market, and the headland in the east, where the Kiwis'
## ship comes down. Tall narrow houses, alleys and yards, in autumn.
##
## The separate areas lie below the outside on the map, each in its own slot,
## and the camera stays inside the one the player is in (area()). Each pair of
## LINKS joins two places: using one end puts the party at the other end's
## "<name>_at" marker.
##  1. Opto's front door and his cellar; there are no stairs up from the cellar.
##  2. Opto's outside stairs (the balatura) and his kitchen.
##  3. The kitchen and the bedrooms upstairs.
##  4. The bedrooms' hatch and the roof terrace; no bridge leads to the terrace.
##  5. The tavern's door and the tavern room.
##  6. The tavern's outside stairs, from the shore street, and the upper room
##     with the balcony.
##  7. The net loft's door on the quay and the boat store.
##  8. The boat store's ladder and the upper loft.
##  9. The ladder at the east end of the upper street's row and the rooftops.
## 10. The stairs at the west end of the row and the rooftops.
##
## The Lasta flies here from Smokva once Davor is freed on Bavarin
## (GameState.SKAMP_UNLOCK_FLAG), with Donat and Davor in the party as on
## Smokva (TravelParty). Veki waits by the Lasta on the meadow and flies back to
## Smokva. Villagers walk their rounds (SkampVillager).
##
## The story, each step a flag with FLAG_PREFIX in
## GameState.defeated_persistent_enemies, so a save at any step loads there:
##  1. The arrival is quiet: the headland is empty.
##  2. "invited": Opto, at his langoustine stall on the square, feeds the
##     hungry travellers and asks them home to eat (talk_to_opto).
##  3. "kitchen_met": in the kitchen Davor knows Dalibor as an official of the
##     Old Republic, Dalibor drops a plate and admits it (kitchen_scene).
##  4. "kiwis_spotted": Veki calls the party back on the radio: the Bordeu
##     Kiwis' ship is coming in. The party warns the village, Opto offers to
##     help and is told to stay inside, and the party runs to the Lasta and
##     takes off (kiwis_spotted_scene, start_space_battle).
##  5. "space_battle_won": the ship battle against the Kiwis' ship
##     (scripts/ship_battle/, GameData.SHIPS "kiwi_ship", KIWI_BATTLE_LINES),
##     with the player steering the Lasta. Losing it, as with the Parrots over
##     Smokva, brings the Lasta back down on the meadow, and Veki takes off
##     again when asked. Won, the Kiwis' engine dies and their ship comes down
##     damaged on the headland, and the Lasta lands on the meadow again. The
##     ship stands there, smoking, until the Kiwis flee, with the ground under
##     it closed (the map's "Door kiwi_ship" group).
##  6. "raid_started": the ground raid. The Kiwis split up ("One each"), and
##     the raid is three fights, one after another (RAID_FIGHTS, RAID_PARTS,
##     start_raid_part). In each, whoever is not fighting is taken off the map
##     (_bench), so the fight is only between the bodies in it.
##     "snoot": Donat against Snoot on the upper street. The player is in
##        Donat's body (Space slash, Shift dash, C evade, X combo), with the
##        halved health of a controlled body (160). Won: "duel_snoot_won".
##     "burrow": Davor against Burrow on the square, the player in Davor's
##        body with halved health (130; Space sword, Shift leap). Won:
##        "duel_burrow_won".
##     "roofs": the player alone against Flaps and Scoot on the rooftops;
##        Scoot's hype ring speeds Flaps up. When it goes badly (the player
##        or Opto below REVEAL_SHARE of their health) or after REVEAL_SECONDS,
##        Opto runs up onto the roofs, shields everyone near him and throws
##        the Kiwis back with a ring of light ("opto_revealed", reveal_opto).
##        From then he fights in the party on his own (OptoFighter); the
##        player cannot take over his body yet. Won: "kiwis_fled".
##     In a duel the body keys and Q, R, T do nothing. Losing a fight (the
##     player at 0 health, or the duellist down) starts only that fight again,
##     with everyone in it back on their feet. A beaten Kiwi pays his reward
##     and runs back to the ship while the next fight starts.
##  7. "kiwis_fled": beaten, Flaps flies off, the Kiwis get away in their
##     battered ship and nobody dies (kiwis_flee). Evening.
##     "julius_met": as their ship lifts off, Julius teleports onto the square
##     (julius_scene). The Kiwis were cheap and he is not angry; he tosses
##     Donat a purse (JULIUS_PURSE gold for the player), offers to make the
##     Republic's posters go away if the party works for him, takes Davor's no
##     with good humour, notices Opto's light, and teleports out. A load
##     between "kiwis_fled" and "julius_met" plays the scene again; the
##     evening scene waits for it.
##  8. "opto_joined": in the kitchen that evening Dalibor tells the truth: Opto
##     is Kristof's son, the power runs in that family, and people will come
##     for him; the party takes him along (evening_scene). From here key 4 puts
##     the player in his body.
##  9. "farewell": Opto says goodbye to Dalibor by the Lasta, and Veki flies
##     the party to Smokva (farewell), with "flight_started" set at the same
##     time. On the way Davor trains Opto on the Lasta's top deck (SmokvaWorld,
##     LastaTraining), and Opto then travels with the party on Smokva too.
##     Saves with "farewell" but without "flight_started" are from before the
##     training was in the game and count it as done (GameState).
## A load in step 3 or 4 plays Veki's call or the take-off again, a load in
## step 5 or in a fight of the raid starts that fight again, and a load after
## the Kiwis flee and before Julius has left plays his scene again.
## The Kiwis are SkampKiwi. Donat's, Davor's and Opto's health is saved
## (GameState.apply_companion_health); a companion who goes down stays down
## until he is fed, or is carried back to the meadow when left far behind.

const SKAMP_MAP := "res://maps/skamp.tmj"
const OUTSIDE_RECT := Rect2(0, 0, 1280, 896)
## The separate areas, in the order of the levels sheet, with their titles.
const AREAS := {
	"cellar": "OPTO'S HOUSE · THE CELLAR",
	"kitchen": "OPTO'S HOUSE · THE KITCHEN",
	"bedrooms": "OPTO'S HOUSE · THE BEDROOMS",
	"terrace": "OPTO'S HOUSE · THE ROOF TERRACE",
	"tavern_room": "THE TAVERN",
	"tavern_upper": "THE TAVERN · THE UPPER ROOM",
	"loft_store": "THE NET LOFT · THE BOAT STORE",
	"loft_upper": "THE NET LOFT · THE UPPER LOFT",
	"roofs": "THE ROOFTOPS",
}
## Each place you use, and the marker you arrive at.
const LINKS := {
	"opto_door": "cellar_door_at", "cellar_door": "opto_door_at",
	"opto_stairs": "kitchen_door_at", "kitchen_door": "opto_stairs_at",
	"kitchen_stairs": "bedroom_stairs_at", "bedroom_stairs": "kitchen_stairs_at",
	"bedroom_hatch": "terrace_hatch_at", "terrace_hatch": "bedroom_hatch_at",
	"tavern_door": "tavern_room_door_at", "tavern_room_door": "tavern_door_at",
	"tavern_stairs": "tavern_upper_door_at", "tavern_upper_door": "tavern_stairs_at",
	"loft_door": "store_door_at", "store_door": "loft_door_at",
	"store_ladder": "upper_loft_hatch_at", "upper_loft_hatch": "store_ladder_at",
	"roof_ladder": "roofs_east_at", "roofs_east": "roof_ladder_at",
	"roof_stairs": "roofs_west_at", "roofs_west": "roof_stairs_at",
}
const SPOTS := {
	"opto_door": "Go into Opto's cellar",
	"cellar_door": "Go out to the lane",
	"opto_stairs": "Climb the outside stairs to Opto's kitchen",
	"kitchen_door": "Go out onto the stairs",
	"kitchen_stairs": "Go up to the bedrooms",
	"bedroom_stairs": "Go down to the kitchen",
	"bedroom_hatch": "Climb up to the roof terrace",
	"terrace_hatch": "Climb down to the bedrooms",
	"tavern_door": "Go into the tavern",
	"tavern_room_door": "Go out to the shore",
	"tavern_stairs": "Climb the outside stairs to the upper room",
	"tavern_upper_door": "Go down the outside stairs",
	"loft_door": "Go into the net loft",
	"store_door": "Go out to the quay",
	"store_ladder": "Climb up to the upper loft",
	"upper_loft_hatch": "Climb down to the boat store",
	"roof_ladder": "Climb the ladder to the rooftops",
	"roofs_east": "Climb down the ladder to the street",
	"roof_stairs": "Go up the stairs to the rooftops",
	"roofs_west": "Go down the stairs to the street",
	"lasta_door": "Board the Lasta",
	"well": "Look into the well",
	"nettle_tree": "Look at the nettle tree",
	"chapel": "Look at the chapel",
	"lighthouse": "Look at the lighthouse",
	"breakwater": "Look out from the breakwater",
	"kiwi_ship": "Look at the ship on the headland",
	"fish_market": "Look at the fish market",
	"terrace_pergola": "Sit under the vine",
	"tavern_grill": "Look at the grill",
	"tavern_counter": "Order food in the tavern",
	"tavern_balcony": "Look out from the balcony",
	"store_boat": "Look at the boat and the workbench",
	"loft_hoist": "Look out of the loft door",
	"fishing_boat": "Go fishing with the boat",
}
const LOOKS := {
	"well": "A round stone well with an iron crank. Someone has hung a bucket of pumpkins on the hook instead of water.",
	"nettle_tree": "An old nettle tree shades the square, its leaves gone red. Under it the market stalls sell langoustines, figs and wine.",
	"chapel": "A small stone chapel with a bell in an open gable. The door is shut; the steps are swept, the only steps in Skamp without leaves on them.",
	"lighthouse": "A short white lighthouse at the end of the breakwater. Its lamp is a fishing lantern in a glass box.",
	"breakwater": "Waves break on the rocks of the breakwater. Inside it the boats rock on calm water, with red leaves floating between them.",
	"kiwi_ship": "A round brown ship shaped like a bird, with a long beak for a bow. The beak is bent, the hull is dented, and smoke still rises from the back. Nobody from the village goes near it.",
	"fish_market": "Crates of ice and the morning's catch under a tiled roof. Mare grills langoustines at the end of the counter; the smell stays all day.",
	"tavern_grill": "Fish and langoustines on the grill over vine cuttings. Tonka turns them without looking; you order at the counter.",
	"tavern_balcony": "From the balcony you see the whole harbour, the breakwater and the lighthouse, and the sea going on to the edge of the Sea of Propuh.",
	"store_boat": "A fishing boat up on trestles for the winter, half scraped, with a barrel of tar in it. Beside it is a workbench with plates, caulking iron and a tar tin with a slot in the lid.",
	"loft_hoist": "The loft door opens over the quay. A hoist hangs above it for lifting nets.",
}
## The shops, each a shopkeeper standing at a fixed spot: Mare's fish
## counter at the fish market on the quay (food), Nedo the tailor on the
## upper street (the russet and pine tunics), and Tonka behind the tavern's
## counter (cooked dishes; "behind" is the marker she stands across from). They
## are far apart and away from Opto's house. All shut while the Kiwis are about (shops_open).
const SHOPS := {
	"skamp_food": {"name": "Mare", "title": "Skamp Fish Market", "art": "market_keeper", "at": Vector2(878, 664), "action": "Buy food from Mare"},
	"skamp_clothing": {"name": "Nedo", "title": "Nedo's Cloth and Nets", "art": "sky_courier", "at": Vector2(920, 326), "action": "Buy clothes from Nedo"},
	"skamp_tavern": {"name": "Tonka", "title": "The Tavern", "art": "police_clerk", "behind": "tavern_counter", "action": "Order food from Tonka"},
}
## Villagers on their rounds: sprite, name, the markers they walk between, and
## the lines they say in turn.
const VILLAGERS := {
	"fisher": {"name": "Fisher", "art": "dock_mechanic", "route": ["walk_quay_w", "walk_quay_m", "walk_quay_e", "walk_harbour_stairs"], "lines": [
		"The langoustines went deep this year. You go deep after them, or you eat sardines.",
		"Mind the nets on the quay. Step on one and the whole harbour knows by noon.",
		"Holes in your ship? There are plates in the boat store, under the net loft. Pay into the tar tin.",
	]},
	"stall_keeper": {"name": "Stall keeper", "art": "greenhouse_worker", "route": ["walk_square_w", "walk_square_e", "walk_square_s", "walk_middle_w"], "lines": [
		"Figs, dried or fresh. Fresh ones are gone by tomorrow, so are the dried ones if you keep asking.",
		"Pumpkins are free to whoever carries them. Nobody wants to carry them.",
	]},
	"sweeper": {"name": "Sweeper", "art": "canal_worker", "route": ["walk_upper_w", "walk_upper_m", "walk_upper_e", "walk_headland"], "lines": [
		"I sweep the leaves into piles and the wind sweeps them out again. We've been at it for weeks.",
		"Don't climb on the roofs after rain. The planks are fine; it's the tiles.",
	]},
	"bell_ringer": {"name": "Bell ringer", "art": "library_archivist", "route": ["walk_chapel", "walk_west_lane", "walk_square_w"], "lines": [
		"The bell rings for boats coming in. If it rings at night, everyone goes down to the quay.",
		"Your ship came down on the meadow? The goats will be upset for a week.",
	]},
	"tavern_regular": {"name": "Tavern regular", "art": "night_watch", "route": ["walk_shore_w", "walk_shore_e", "walk_tavern_lane"], "lines": [
		"The tavern's upper room has the best view in Skamp. Up the outside stairs, if your legs still work.",
		"No flags here. Republic, Confederation, whoever. They all buy fish.",
	]},
	"net_mender": {"name": "Net mender", "art": "park_artist", "route": ["walk_middle_w", "walk_middle_e", "walk_quay_e", "walk_quay_w"], "lines": [
		"Every net in Skamp has been mended by somebody's grandmother. Some of them by mine.",
		"The strangers on the headland keep to themselves. So do we.",
	]},
}
const VILLAGER_ART := "res://assets/art/iskra/npcs/"
const FLAG_PREFIX := "skamp_"
const KIWI_SHIP_TEXTURE := "res://assets/art/skamp/kiwi_ship.png"
const SHIP_GROUP := "kiwi_ship"
## The Kiwis' ship after the battle: darkened, and smoking (ship_smoke).
const DAMAGED_SHIP := Color(0.82, 0.78, 0.76)
## Opto runs up onto the roofs once the player (or Opto) is below this share
## of their health, or after this long in the fight on the rooftops.
const REVEAL_SHARE := 0.4
const REVEAL_SECONDS := 18.0
## Where the party stands on the square when Julius comes.
const SQUARE_PARTY := Vector2(530, 446)
## Walking speed in a puddle of Flaps' yolk.
const YOLK_SLOW := 0.45
## The light: an autumn day, dusk during the raid, the evening after it.
const DAY_LIGHT := Color(1.0, 0.93, 0.85)
const DUSK_LIGHT := Color(0.86, 0.72, 0.76)
const EVENING_LIGHT := Color(0.64, 0.62, 0.82)
## Radio lines in the ship battle with the Kiwis (scripts/ship_battle/ship_battle.gd).
const KIWI_BATTLE_LINES := {
	"start": [["Flaps", "(On the radio.) Sugar! You flew all the way up here to say hello? That's so sweet."],
		["Davor", "Turn a side to them, kid. The nose has no guns."],
		["Veki", "Q left, E right. And When a red circle shows up, get out of it. That's where their egg comes down."]],
	"side_open": [["Veki", "They're off our {side}. Fire!"]],
	"hit": [["Donat", "They're shooting kiwi-coloured bolts at us. I hate everything about this."]],
	"low": [["Veki", "She can't take much more of this!"]],
	"won": [["Veki", "Their engine's gone! They're going down, onto the headland."]],
	"lost": [["Veki", "We're losing air. I'm taking her down. Now!"]],
}
## The fights of the raid, in the order they are played.
const RAID_FIGHTS := ["snoot", "burrow", "roofs"]
## Each fight of the raid: which Kiwis fight and where each starts (a marker
## or a point), where the party stands, where Kiwis that start away from the
## party march to, the companion the player is in for a duel ("" for their own
## body), and the flag set when it is won. Snoot comes along the upper street
## from the ship's end; Burrow digs up on the square.
const RAID_PARTS := {
	"snoot": {"kiwis": {"snoot": "walk_upper_e"}, "party": "raid_a_party", "march": {"snoot": "raid_a_party"},
		"duellist": "donat", "flag": "duel_snoot_won"},
	"burrow": {"kiwis": {"burrow": "raid_b_burrow"}, "party": "raid_b_party", "march": {},
		"duellist": "davor", "flag": "duel_burrow_won"},
	"roofs": {"kiwis": {"flaps": "raid_c_flaps", "scoot": "raid_c_flaps"}, "party": "roofs_east_at", "march": {},
		"duellist": "", "flag": "kiwis_fled"},
}
## What the player is told as each fight of the raid begins.
const RAID_HINTS := {
	"snoot": "Donat's duel. Space slashes, Shift dashes, C evades through a blow, X is a combo.",
	"burrow": "Davor's duel. Space swings his sword, Shift leaps.",
	"roofs": "Flaps and Scoot, both at once. Scoot's ring makes Flaps faster: knock Scoot's sunglasses off.",
}
## Where the bodies that are not in a fight wait, off the map's fights: the
## meadow by the Lasta.
const BENCH_MARKER := "arrival"
## The Lasta on the meadow: the Otpornik drawing at 0.75, as on Bavarin.
const LASTA_TEXTURE := "res://assets/art/otpornik/lasta.png"
const LASTA_SCALE := 0.75
## Opto and Dalibor's sprites are Opto A and Dalibor B from the cast sheet
## (tools/create_skamp_cast_concept.py).
const OPTO_ART := "res://assets/art/skamp/opto.png"
const DALIBOR_ART := "res://assets/art/skamp/dalibor.png"
## Julius (tools/create_julius_sprite.py): his standing sprite, and four 24x24
## frames of his teleport, the body at x 4 in each: 0 cut into bands, 1 more
## shifted and faded, 2 only the bands, 3 glitch dots at his feet. He arrives
## with 3, 2, 1, 0 and leaves with 0, 1, 2, 3.
const JULIUS_ART := "res://assets/art/julius/julius.png"
const JULIUS_TELEPORT_ART := "res://assets/art/julius/julius_teleport.png"
const TELEPORT_FRAME_SECONDS := 0.14
## Where Julius stands on the square, facing the party, and the gold in his purse.
const JULIUS_SPOT := Vector2(570, 440)
const JULIUS_PURSE := 200

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var veki: StationStaff
var lasta_sprite: Sprite2D
var villagers: Dictionary = {}
## The shopkeepers by shop id (SHOPS).
var shopkeepers: Dictionary = {}
## The fishing trip on screen, if any (go_fishing).
var fishing: FishingGame
## Opto and Dalibor when they are not fighting: they stand and talk.
var opto: StationStaff
var dalibor: StationStaff
var party: TravelParty
var party_donat: DonatFighter
var party_davor: RaidSoldier
var party_opto: OptoFighter
## Julius on the square: his body, and the teleport frames, which stay on frame 3
## (the dots at his feet) while he stands there.
var julius: Node2D
var julius_body: Sprite2D
var julius_fx: Sprite2D
var _julius_tween: Tween
var kiwi_ship: Sprite2D
var light: CanvasModulate
## The fight of the raid going on (a key of RAID_PARTS), "" between them.
var raid_part := ""
## The Kiwis of the fight going on.
var kiwis: Array[SkampKiwi] = []
## Kiwis beaten in an earlier fight, still running back to their ship.
var leaving_kiwis: Array[SkampKiwi] = []
## Seconds into the fight on the rooftops, for Opto's reveal.
var raid_time := 0.0
## The companion the player is in for a duel.
var duellist: RaidSoldier
## The bodies taken off the map for the fight going on (_bench).
var _benched: Array[Node2D] = []
## True once Opto has run out in the fight going on.
var _opto_out := false
var _fight_held := false
var _fight_ending := false
## Smoke from the Kiwis' damaged ship on the headland.
var ship_smoke: CPUParticles2D
## The ship coming down or taking off, and the camera's look over at it.
var _ship_tween: Tween
var _pan_tween: Tween
var _spots: Dictionary = {}
var _talks: Dictionary = {}
## The area the camera is set up for; refresh_camera runs when it changes.
var _camera_area := ""

func _ready() -> void:
	add_to_group("game_world")
	actors_root = Node2D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	tiled_loader = TiledLoader.new()
	tiled_loader.name = "TiledWorld"
	add_child(tiled_loader)
	if not tiled_loader.load_map(SKAMP_MAP):
		push_error("Skamp map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	tiled_loader.keep_routes_off_walls(3.0)
	# The space between the separate areas is black.
	var dark := ColorRect.new()
	dark.name = "Dark"
	dark.color = Color.BLACK
	dark.position = Vector2(-640, -360)
	dark.size = tiled_loader.map_size + Vector2(1280, 720)
	dark.z_index = -20
	add_child(dark)
	move_child(dark, 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SKAMP_MAP))
	for layer: Dictionary in data["layers"]:
		if layer["name"] == "Markers":
			for point: Dictionary in layer["objects"]:
				markers[point["name"]] = Vector2(point["x"], point["y"])
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	_spawn_player(GameState.SKAMP_ARRIVAL, "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Skamp"
	# Warm autumn light, the same outside and in the rooms.
	light = CanvasModulate.new()
	light.name = "AutumnLight"
	light.color = DAY_LIGHT
	add_child(light)
	var lasta_at := marker("lasta_at")
	lasta_sprite = _sprite_at(LASTA_TEXTURE, lasta_at, LASTA_SCALE, lasta_at.y + 112.0 * LASTA_SCALE)
	lasta_sprite.name = "Lasta"
	kiwi_ship = _sprite_at(KIWI_SHIP_TEXTURE, marker("kiwi_ship_top_left"), 1.0, marker("kiwi_ship_bottom").y)
	kiwi_ship.name = "KiwiShip"
	ship_smoke = CPUParticles2D.new()
	ship_smoke.name = "Smoke"
	ship_smoke.position = Vector2(30, 24)
	ship_smoke.amount = 14
	ship_smoke.lifetime = 2.2
	ship_smoke.direction = Vector2(0.3, -1.0)
	ship_smoke.spread = 18.0
	ship_smoke.gravity = Vector2(6, -10)
	ship_smoke.initial_velocity_min = 10.0
	ship_smoke.initial_velocity_max = 18.0
	ship_smoke.scale_amount_min = 3.0
	ship_smoke.scale_amount_max = 6.0
	ship_smoke.color = Color(0.35, 0.33, 0.36, 0.55)
	kiwi_ship.add_child(ship_smoke)
	veki = StationStaff.new()
	veki.name = "Veki"
	veki.configure("skamp:veki", "Veki", "res://assets/art/iskra/npcs/veki.png", marker("veki_post"))
	actors_root.add_child(veki)
	veki.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_veki())
	_spawn_spots()
	_spawn_villagers()
	_spawn_opto_and_dalibor()
	_spawn_julius()
	_spawn_shops()
	GameState.health_changed.connect(_on_health_changed)
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.SKAMP_ARRIVAL))

## Which area `at` is in (the controlled body by default): "village" outside,
## a key of AREAS, or "" for the empty space between the areas.
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if OUTSIDE_RECT.has_point(spot):
		return "village"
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
	return "SKAMP · " + String(AREAS[id]) if AREAS.has(id) else "SKAMP · THE VILLAGE"

func story_status_text() -> String:
	var body := party.controlled_name() if party != null else "your own body"
	if not back_from_bavarin():
		return "Skamp, a fishing village that flies no flag. Veki waits by the Lasta on the meadow."
	match raid_part:
		"snoot":
			return "Donat against Snoot on the upper street. Space slashes, Shift dashes, C evades, X is a combo. Step out of the red cone. You are in %s." % body
		"burrow":
			return "Davor against Burrow on the square. Space swings his sword, Shift leaps. When the ground cracks, leap clear. You are in %s." % body
		"roofs":
			var left := kiwis.filter(func(kiwi: Variant) -> bool: return is_instance_valid(kiwi) and not kiwi.fleeing).map(func(kiwi: SkampKiwi) -> String: return String(kiwi.definition.get("name", "")))
			var opto_note := " Opto fights on his own." if _opto_out else ""
			return "On the rooftops: fight %s.%s You are in %s." % [" and ".join(left), opto_note, body]
	if not has_flag("invited"):
		return "Skamp, a fishing village that flies no flag. Opto sells langoustines at his stall on the square. You are in %s." % body
	if not has_flag("kitchen_met"):
		return "Opto has asked you home to eat. Climb the outside stairs to his kitchen, at the top of the stair lane. You are in %s." % body
	if not has_flag("space_battle_won"):
		return "The Bordeu Kiwis' ship is coming in. Talk to Veki at the Lasta on the meadow to take off and meet it. You are in %s." % body
	if not has_flag("kiwis_fled"):
		return "The Kiwis' ship came down on the headland, and the Kiwis have split up to raid the village. You are in %s." % body
	if not has_flag("opto_joined"):
		return "Evening. Dalibor is waiting in the kitchen. You are in %s." % body
	if not has_flag("farewell"):
		return "Opto has joined the party. Dalibor waits by the Lasta to say goodbye. You are in %s." % body
	if repair_visit():
		return "Back on Skamp to repair the Lasta. The workbench is in the net loft on the quay; Veki waits by the Lasta to fly on to Smokva and Dvornik's ship. You are in %s." % body
	return "Skamp, a fishing village that flies no flag. Veki waits by the Lasta on the meadow. 1-4: your body, Donat's, Davor's, Opto's. You are in %s." % body

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

## True from Opto's reveal: he fights in the party, and travels with it once he has joined.
func opto_in_party() -> bool:
	return has_flag("opto_revealed")

## True once Opto has joined: from then the player can take over his body (key 4).
func opto_playable() -> bool:
	return has_flag("opto_joined")

## True once Davor has been freed on Bavarin; Donat and Davor then travel with the player.
func back_from_bavarin() -> bool:
	return GameState.defeated_persistent_enemies.has(BavarinWorld.FLAG_PREFIX + "davor_freed")

## A saved position counts only inside one of the areas; the space between
## them is open on the walk grid but nobody can get there.
func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and area(saved) != "" and tiled_loader.is_walkable_position(saved):
		return saved
	return marker("arrival")

func capture_player_position() -> void:
	GameState.remember_player_position(player.global_position)

func apply_loaded_state() -> void:
	close_ship_battle()
	stop_fishing()
	_end_raid_part()
	_update_old_flags()
	player.global_position = _safe_loaded_position(GameState.player_position)
	player.velocity = Vector2.ZERO
	GameState.player_position = player.global_position
	_sync_party()
	# A load (or the arrival after a flight) brings the companions' saved wounds.
	for pair: Array in [["donat", party_donat], ["davor", party_davor], ["opto", party_opto]]:
		if is_instance_valid(pair[1]):
			GameState.apply_companion_health(pair[0], pair[1])
	if _pan_tween != null:
		_pan_tween.kill()
	if _camera != null:
		_camera.offset = Vector2.ZERO
	_sync_story()
	refresh_camera()
	_hide_julius()
	if not back_from_bavarin():
		return
	if has_flag("kiwis_fled") and not has_flag("julius_met"):
		# A save made after the Kiwis fled and before Julius left plays his scene again.
		julius_scene.call_deferred()
		return
	if has_flag("kiwis_fled"):
		return
	if has_flag("space_battle_won"):
		# A save made in the raid starts the fight it was in again.
		start_raid_part.call_deferred(current_fight())
	elif has_flag("kiwis_spotted"):
		# A save made before or during the ship battle takes off again.
		start_space_battle.call_deferred()
	elif has_flag("kitchen_met"):
		kiwis_spotted_scene.call_deferred()

## Brings flags from older saves up to date. Saves made before Julius's
## visit was added and already past the evening count it as seen.
## Saves made before the ship battle was added have "ship_landed", set when
## the Kiwis' ship landed on the first arrival. The landing is gone: the flag is
## dropped, and a save already in the raid counts the ship battle as won, so the
## ship stands on the headland and nothing plays again.
## Older saves have the raid in other parts. From when it had three parts,
## "raid_a_done" (after Scoot and Snoot on the upper street) counts as Snoot's
## duel won, and "raid_b_done" (after Burrow) as both duels won. From when it
## was the fight on the square (Scoot, Snoot and Burrow) and Flaps on the roofs,
## "square_won" counts as both duels won, so these saves go on to the rooftops.
## Opto now runs out on the rooftops, so a save with "opto_revealed" but not
## both duels won (he ran out on the square) has it taken off and he runs out
## again on the roofs.
func _update_old_flags() -> void:
	var flags := GameState.defeated_persistent_enemies
	var landed := flags.has(FLAG_PREFIX + "ship_landed")
	if landed:
		flags.erase(FLAG_PREFIX + "ship_landed")
		if has_flag("raid_started"):
			set_flag("kiwis_spotted")
			set_flag("space_battle_won")
	if has_flag("raid_a_done") or has_flag("raid_b_done") or has_flag("square_won"):
		set_flag("raid_started")
		set_flag("duel_snoot_won")
	if has_flag("raid_b_done") or has_flag("square_won"):
		set_flag("duel_burrow_won")
	for old in ["raid_a_done", "raid_b_done", "square_won"]:
		flags.erase(FLAG_PREFIX + old)
	if has_flag("opto_revealed") and not has_flag("kiwis_fled") and not has_flag("duel_burrow_won"):
		flags.erase(FLAG_PREFIX + "opto_revealed")
	# Julius's visit came after these saves' evening.
	if has_flag("opto_joined"):
		set_flag("julius_met")

func _on_player_respawned() -> void:
	super._on_player_respawned()
	_sync_party()
	refresh_camera()

func _sprite_at(texture: String, top_left: Vector2, scale_by: float, bottom_y: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(texture) as Texture2D
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(scale_by, scale_by)
	sprite.position = top_left
	sprite.z_index = 100 + int(bottom_y)
	add_child(sprite)
	return sprite

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

# ---------- places ----------

## Invisible places to use: the doors, stairs, ladders and hatches between the
## areas, and things to look at.
class SkampSpot extends Node2D:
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
		var spot := SkampSpot.new()
		spot.name = "Spot_" + id
		spot.spot_id = id
		spot.text = SPOTS[id]
		spot.global_position = marker(id)
		actors_root.add_child(spot)
		spot.used.connect(_on_spot)
		_spots[id] = spot

func _set_spot(id: String, on: bool) -> void:
	var spot: SkampSpot = _spots.get(id)
	if spot == null:
		return
	if on and not spot.is_in_group("interactable"):
		spot.add_to_group("interactable")
	elif not on and spot.is_in_group("interactable"):
		spot.remove_from_group("interactable")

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

## Uses spot `id`: through a door, up or down stairs, a ladder or a hatch to
## the other end of its link, or a look at something.
func _on_spot(id: String) -> void:
	if LINKS.has(id):
		if raid_part != "":
			GameState.notify("Not now: the Kiwis are here.")
			return
		move_player(marker(LINKS[id]))
		return
	match id:
		"lasta_door": talk_to_veki()
		"tavern_counter": open_shop("skamp_tavern")
		"fishing_boat": go_fishing()
		"terrace_pergola":
			_tell("", "You sit in the shade of the vine on Opto's terrace. Below, the whole village drops away to the harbour.")
		"store_boat":
			# The bench is the harbour's own: anyone repairs a ship there and pays into the tin.
			_tell("", LOOKS[id], [
				_choice("Work on the Lasta", func() -> void:
					var ui := _ui()
					if ui != null:
						ui.open_service("shipyard_skamp", String(GameData.LASTA_YARDS["skamp"]["title"]))),
				_choice("Leave it", Callable()),
			] if GameState.owns_lasta() else [])
		_:
			if LOOKS.has(id):
				_tell("", LOOKS[id])

# ---------- people ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI

func _line(speaker: String, text: String) -> Dictionary:
	var focus: Node2D = null
	match speaker:
		"Veki": focus = veki
		"Donat": focus = party_donat if is_instance_valid(party_donat) else null
		"Davor": focus = party_davor if is_instance_valid(party_davor) else null
		"Opto": focus = party_opto if is_instance_valid(party_opto) else (opto if is_instance_valid(opto) and opto.visible else null)
		"Dalibor": focus = dalibor if is_instance_valid(dalibor) else null
	for kiwi in kiwis + leaving_kiwis:
		if is_instance_valid(kiwi) and String(kiwi.definition.get("name", "")) == speaker:
			focus = kiwi
	for id: String in VILLAGERS:
		if VILLAGERS[id]["name"] == speaker and villagers.has(id):
			focus = villagers[id]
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

## The next line in turn for `who`, counting talks since the world loaded.
func next_line(who: String, lines: Array) -> String:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	return String(lines[count % lines.size()])

## True when the party turned back from the flight to Smokva, after the Snow
## Turtles and before Dvornik's ship is beaten, to repair the Lasta here.
func repair_visit() -> bool:
	var flags := GameState.defeated_persistent_enemies
	var flight := SmokvaWorld.SKAMP_FLIGHT_PREFIX
	return has_flag("farewell") and flags.has(flight + "turtles_done") and not flags.has(flight + "kizaru_ship_beaten") and not flags.has(flight + "done")

## Veki waits by the Lasta and flies back to Smokva. While the Kiwis are in
## Skamp, and until Opto has said goodbye, she waits.
func talk_to_veki() -> void:
	if has_flag("opto_joined") and not has_flag("farewell"):
		farewell()
		return
	if has_flag("kiwis_spotted") and not has_flag("space_battle_won"):
		_tell("Veki", "They're still up there, circling. The hull will hold for another go. Shall we?", [
			_choice("Take off", start_space_battle),
			_choice("Not yet", Callable()),
		])
		return
	if raid_on() or (has_flag("space_battle_won") and not has_flag("raid_started")) or (has_flag("kiwis_fled") and not has_flag("opto_joined")):
		_tell("Veki", "Not with Kiwis in the streets, and not before Dalibor has had his say. I'll keep the engine warm." if not has_flag("kiwis_fled") else "Dalibor wants a word with you first. Go and eat; I'll keep the engine warm.")
		return
	if repair_visit():
		var hull := "The workbench is in the net loft, by the quay. " if GameState.lasta_hull() < GameState.lasta_max_hull() else "She's as good as new. "
		_tell("Veki", hull + "Dvornik's ship isn't going anywhere. Shall we go back up?", [
			_choice("Fly on to Smokva", func() -> void: story_travel_requested.emit("smokva")),
			_choice("Not yet", Callable()),
		])
		return
	_tell("Veki", "Quiet place. I like quiet places; nobody shoots at the hull. Back to Smokva, or do you want to look around first?", [
		_choice("Fly to Smokva", func() -> void: story_travel_requested.emit("smokva")),
		_choice("Not yet", Callable()),
	])

func talk_to_villager(id: String) -> void:
	_tell(String(VILLAGERS[id]["name"]), next_line(id, VILLAGERS[id]["lines"]))

func talk_to_donat() -> void:
	if has_flag("kiwis_spotted") and not has_flag("kiwis_fled"):
		_tell("Donat", next_line("donat_kiwis", [
			"Kiwis. Hackers who steal for Julius and sing while they do it. I'd rather fight the Parrots again.",
			"If the fat one in the coat starts flapping, don't swing at him. Shoot him.",
		]))
		return
	_tell("Donat", next_line("donat", [
		"Fish, leaves and old women watching us from every window. I've been in worse places. Smokva, for one.",
		"Nobody here has a terminal worth breaking into. It's almost relaxing.",
	]))

func talk_to_davor() -> void:
	if has_flag("kiwis_spotted") and not has_flag("kiwis_fled"):
		_tell("Davor", next_line("davor_kiwis", [
			"Better to meet them in the air than in the streets. Every Kiwi we bring down up there is one fewer down here.",
			"Every power they have shows on the ground before it hits. Watch the ground, not their faces.",
		]))
		return
	_tell("Davor", next_line("davor", [
		"A village with no flag. Martin would hate it here. I like it already.",
		"Those stairs between the houses go on forever. Good for the legs, bad for running away.",
	]))

func talk_to_opto_in_party() -> void:
	if has_flag("opto_joined"):
		_tell("Opto", next_line("opto_party", [
			"My first time off Skamp. Does the Lasta have a window seat?",
			"Kristof's son. I keep saying it in my head. It doesn't sound like me yet.",
			"Space for the ring, Shift for the shield. I'm getting the hang of it. I think.",
		]))
		return
	_tell("Opto", next_line("opto_fight", [
		"I didn't know I could do that. I still don't know how I did it.",
		"Dad's going to kill me. After the Kiwis do.",
	]))

func _spawn_villagers() -> void:
	for id: String in VILLAGERS:
		var info: Dictionary = VILLAGERS[id]
		var villager := SkampVillager.new()
		villager.name = "Villager_" + id
		var stops: Array = []
		for stop: String in info["route"]:
			stops.append({"at": marker(stop), "wait": 3.0 + float(stops.size())})
		villager.configure("skamp:" + id, String(info["name"]), VILLAGER_ART + String(info["art"]) + ".png", stops[0]["at"])
		actors_root.add_child(villager)
		villager.start_route(self, stops, 1.0 + float(villagers.size()))
		villager.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_villager(id))
		villagers[id] = villager

func _spawn_opto_and_dalibor() -> void:
	opto = StationStaff.new()
	opto.name = "Opto"
	opto.configure("skamp:opto", "Opto", OPTO_ART, marker("opto_stall"))
	actors_root.add_child(opto)
	opto.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_opto())
	dalibor = StationStaff.new()
	dalibor.name = "Dalibor"
	dalibor.configure("skamp:dalibor", "Dalibor", DALIBOR_ART, marker("dalibor_yard"))
	actors_root.add_child(dalibor)
	dalibor.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_dalibor())

func _spawn_shops() -> void:
	for id: String in SHOPS:
		var info: Dictionary = SHOPS[id]
		var keeper := StationStaff.new()
		keeper.name = "Shop_" + id
		keeper.configure("skamp:" + id, String(info["name"]), VILLAGER_ART + String(info["art"]) + ".png", _walkable(info["at"]) if info.has("at") else marker(info["behind"]) - Vector2(0, 22))
		keeper.interaction_text = String(info["action"])
		actors_root.add_child(keeper)
		keeper.service_requested.connect(func(_id: String, _title: String) -> void: open_shop(id))
		shopkeepers[id] = keeper

## True while the village is calm: the shops shut from Veki's call about the
## Kiwis until the Kiwis have fled.
func shops_open() -> bool:
	return not (has_flag("kiwis_spotted") and not has_flag("kiwis_fled"))

func open_shop(id: String) -> void:
	if not shops_open():
		GameState.notify("The shutters are down. Nobody sells anything with the Kiwis about.")
		return
	var ui := _ui()
	if ui != null:
		ui.open_service(id, String(SHOPS[id]["title"]))

func fishing_open() -> bool:
	return is_instance_valid(fishing) and not fishing.is_queued_for_deletion()

## Out with the boat from the west pier (FishingGame), as often as you like.
func go_fishing() -> void:
	if not shops_open() or raid_part != "":
		GameState.notify("Nobody takes a boat out with the Kiwis about.")
		return
	stop_fishing()
	_ensure_battle_layer()
	fishing = FishingGame.new()
	fishing.name = "Fishing"
	var sprite := player.get("_sprite") as Sprite2D
	if sprite != null:
		fishing.angler = sprite.texture
	_battle_layer.add_child(fishing)

func stop_fishing() -> void:
	if fishing_open():
		fishing.queue_free()
	fishing = null

func _spawn_julius() -> void:
	julius = Node2D.new()
	julius.name = "Julius"
	julius.visible = false
	julius_fx = Sprite2D.new()
	julius_fx.texture = load(JULIUS_TELEPORT_ART) as Texture2D
	julius_fx.hframes = 4
	julius_fx.centered = false
	julius_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	julius_fx.position = Vector2(-12, -22)
	julius.add_child(julius_fx)
	julius_body = Sprite2D.new()
	julius_body.texture = load(JULIUS_ART) as Texture2D
	julius_body.centered = false
	julius_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	julius_body.position = Vector2(-8, -22)
	julius.add_child(julius_body)
	actors_root.add_child(julius)

## Plays Julius's teleport: arriving (frames 3, 2, 1, 0, then his body with the
## dots at his feet) or leaving (0, 1, 2, 3, then nothing).
func _teleport_julius(arrive: bool) -> void:
	if _julius_tween != null:
		_julius_tween.kill()
	julius.visible = true
	julius_body.visible = false
	julius_fx.visible = true
	var frames := [3, 2, 1, 0] if arrive else [0, 1, 2, 3]
	julius_fx.frame = frames[0]
	_julius_tween = julius.create_tween()
	for frame: int in frames.slice(1):
		_julius_tween.tween_interval(TELEPORT_FRAME_SECONDS)
		_julius_tween.tween_callback(func() -> void: julius_fx.frame = frame)
	_julius_tween.tween_interval(TELEPORT_FRAME_SECONDS)
	if arrive:
		_julius_tween.tween_callback(func() -> void:
			julius_body.visible = true
			julius_fx.frame = 3)
	else:
		_julius_tween.tween_callback(func() -> void: julius.visible = false)

func _hide_julius() -> void:
	if _julius_tween != null:
		_julius_tween.kill()
	julius.visible = false

## Shows `who` at marker `at`, or hides them when `at` is "".
func _place(who: StationStaff, at: String) -> void:
	var on := at != ""
	who.visible = on
	if on:
		who.global_position = marker(at)
		who.z_index = 100 + int(who.global_position.y)
		if not who.is_in_group("interactable"):
			who.add_to_group("interactable")
	elif who.is_in_group("interactable"):
		who.remove_from_group("interactable")

## Puts everything where the story has it: the Kiwis' ship, the light, the
## villagers, Opto and Dalibor.
func _sync_story() -> void:
	var ship := has_flag("space_battle_won") and not has_flag("kiwis_fled")
	if _ship_tween != null:
		_ship_tween.kill()
	kiwi_ship.visible = ship
	kiwi_ship.position = marker("kiwi_ship_top_left")
	kiwi_ship.rotation = 0.0
	kiwi_ship.modulate = DAMAGED_SHIP
	ship_smoke.emitting = ship
	tiled_loader.set_group_blocked(SHIP_GROUP, ship)
	_set_spot("kiwi_ship", ship)
	if has_flag("kiwis_spotted") and not has_flag("kiwis_fled"):
		light.color = DUSK_LIGHT
	elif has_flag("kiwis_fled") and not has_flag("farewell"):
		light.color = EVENING_LIGHT
	else:
		light.color = DAY_LIGHT
	# Warned by the party, the villagers stay indoors until the Kiwis have gone.
	var indoors := has_flag("kiwis_spotted") and not has_flag("kiwis_fled")
	for villager: SkampVillager in villagers.values():
		villager.visible = not indoors
		villager.set_process(not indoors)
		if indoors and villager.is_in_group("interactable"):
			villager.remove_from_group("interactable")
		elif not indoors and not villager.is_in_group("interactable"):
			villager.add_to_group("interactable")
	# The shopkeepers shut up shop and go inside too.
	for keeper: StationStaff in shopkeepers.values():
		keeper.visible = shops_open()
		if not shops_open():
			keeper.remove_from_group("interactable")
		elif not keeper.is_in_group("interactable"):
			keeper.add_to_group("interactable")
	# Opto: at his stall, then in the kitchen, then in the party.
	if opto_in_party():
		_place(opto, "")
	elif has_flag("invited"):
		_place(opto, "seat_opto")
	else:
		_place(opto, "opto_stall")
	# Dalibor: in the yard, in the kitchen, by the Lasta for the goodbye, then home.
	if has_flag("opto_joined") and not has_flag("farewell"):
		_place(dalibor, "dalibor_lasta")
	elif has_flag("invited") and not has_flag("opto_joined"):
		_place(dalibor, "seat_dalibor")
	else:
		_place(dalibor, "dalibor_yard")
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

## True from the start of the raid until the Kiwis flee.
func raid_on() -> bool:
	return has_flag("raid_started") and not has_flag("kiwis_fled")

# ---------- the story ----------

## Veki on the radio: the Kiwis' ship is coming in. The party warns the
## village, Opto is told to stay inside, and everyone runs to the Lasta.
func kiwis_spotted_scene() -> void:
	if has_flag("kiwis_spotted") or not has_flag("kitchen_met"):
		return
	set_flag("kiwis_spotted")
	_sync_story()
	_scene([
		_line("", "Davor's radio crackles on his belt."),
		_line("Veki", "(On the radio.) Davor? Get everyone back to the Lasta. A ship is coming in towards the planet, fast."),
		_line("Veki", "Round, brown, a long beak on the front, and a kiwi-fruit badge on the hull."),
		_line("Davor", "The Bordeu Kiwis. Krešo was right."),
		_line("Dalibor", "Here? There's nothing here worth stealing but fish."),
		_line("Donat", "Kiwis steal the fish. Then the nets. Then the boat the nets were in."),
		_line("Davor", "We'll meet them up there before they can land. But the village has to know."),
		_line("", "The chapel bell rings. All down the lanes doors slam and shutters bang as the villagers run inside."),
		_line("Opto", "I can help! I know every lane and every roof in Skamp!"),
		_line("Dalibor", "No. You stay inside."),
		_line("Davor", "Your father's right, son. Hackers aren't fishermen with sticks. Stay in and bar the door."),
		_line("Opto", "But I..."),
		_line("Dalibor", "Opto."),
		_line("Opto", "...Fine. I'll stay in."),
		_line("", "He sits down hard and stares at the broken plate."),
		_line("Davor", "To the Lasta. Run!"),
	], start_space_battle)

## The party runs to the meadow and the Lasta lifts off to meet the Kiwis' ship.
func start_space_battle() -> void:
	if ship_battle_open() or has_flag("space_battle_won") or not has_flag("kiwis_spotted"):
		return
	move_player(marker("arrival"))
	_scene([
		_line("", "The party piles into the Lasta. Veki already has the engine screaming."),
		_line("Veki", "Hold on to something. Skamp is dropping away under us."),
		_line("", "Above the clouds a round brown ship turns its long beak towards the Lasta."),
	], open_kiwi_battle)

func open_kiwi_battle() -> ShipBattle:
	return open_ship_battle("kiwi_ship", KIWI_BATTLE_LINES, ["You", "Veki", "Donat", "Davor"], _ship_battle_finished)

## Won: the Kiwis' ship comes down damaged on the headland, the Lasta lands
## on the meadow, and the ground raid begins. Lost: as with the Parrots over
## Smokva, Veki brings the Lasta down on the meadow, and she takes off again
## when asked.
func _ship_battle_finished(result: String) -> void:
	move_player(marker("arrival"))
	if result != "won":
		_scene([
			_line("Veki", "We're down. Back on the meadow, and still breathing. That's the good news."),
			_line("Davor", "The bad news is they're still up there."),
			_line("Donat", "Turn a SIDE to them. The nose has no guns. Even I know that, and I don't even like ships."),
			_line("Veki", "Talk to me when you want another go."),
		])
		return
	set_flag("space_battle_won")
	_sync_story()
	_crash_kiwi_ship()
	_scene([
		_line("", "Trailing smoke, the Kiwis' ship spins down out of the clouds and comes down hard on the headland, beak first."),
		_line("", "Veki sets the Lasta down on the meadow a moment later, a good deal more gently."),
		_line("Veki", "In one piece. Mostly."),
		_line("Davor", "Their engine's dead, but they're not. They'll come out of that wreck looking for something to take home."),
		_line("Donat", "Then let's be there when they do."),
	], func() -> void: start_raid_part(RAID_FIGHTS[0]))

## The damaged ship drops onto the headland, and the camera looks over at it.
func _crash_kiwi_ship() -> void:
	var top_left := marker("kiwi_ship_top_left")
	kiwi_ship.position = top_left - Vector2(60, 150)
	kiwi_ship.rotation = -0.15
	_ship_tween = kiwi_ship.create_tween()
	_ship_tween.tween_property(kiwi_ship, "position", top_left, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_ship_tween.parallel().tween_property(kiwi_ship, "rotation", 0.0, 1.6)
	_ship_tween.tween_callback(func() -> void: shake_camera(0.4, 4.0))
	if _camera != null:
		# Over to the headland and back again on its own, so the camera comes back
		# even when something else replaces the scene.
		var look := (marker("kiwi_ship_bottom") - Vector2(0, 40)) - _camera.get_screen_center_position()
		_pan_tween = _camera.create_tween()
		_pan_tween.tween_property(_camera, "offset", look, 1.0)
		_pan_tween.tween_interval(2.0)
		_pan_tween.tween_property(_camera, "offset", Vector2.ZERO, 1.0)

func talk_to_opto() -> void:
	if not has_flag("invited"):
		_scene([
			_line("Opto", "Langoustines! This morning's, from deep water. Wait, you came off that ship on the meadow, didn't you?"),
			_line("Opto", "You look like you haven't eaten since the last planet. Here, take one. No, take two. The old one's starving."),
			_line("Davor", "The old one thanks you."),
			_line("Opto", "These are sold, so I can't feed you properly here. Come home with me! My father cooks better than I sell."),
			_line("Opto", "Top of the stair lane, up the outside stairs to the kitchen. I'll run ahead and tell him."),
			_line("Donat", "Free food. I'm starting to like this planet."),
		], func() -> void:
			set_flag("invited")
			_sync_story())
		return
	if not has_flag("kitchen_met"):
		_tell("Opto", "Sit anywhere. Dad, they're here!")
		return
	_tell("Opto", next_line("opto_inside", [
		"I'm staying in. I said I'm staying in.",
		"I know every lane in Skamp. I could help. ...I'm staying in.",
	]))

func talk_to_dalibor() -> void:
	if has_flag("opto_joined") and not has_flag("farewell"):
		farewell()
		return
	if has_flag("farewell"):
		_tell("Dalibor", next_line("dalibor_after", [
			"The house is quiet without him. Quiet is what I wanted, once.",
			"Look after him. He thinks he's braver than he is. He is braver than he thinks.",
		]))
		return
	if has_flag("kiwis_fled"):
		_tell("Dalibor", "Sit down. All of you. I owe you dinner, and the truth.")
		return
	if has_flag("kitchen_met"):
		_tell("Dalibor", "Go. And don't let them near the house.")
		return
	if has_flag("invited"):
		_tell("Dalibor", "Opto said guests. He didn't say how many.")
		return
	_tell("Dalibor", "Strangers. If you want fish, my son sells them on the square. If you want trouble, keep walking.")

## Entering the kitchen: the first time after Opto's invitation, and again in
## the evening after the Kiwis have fled.
func _check_kitchen() -> void:
	if area() != "kitchen":
		return
	var ui := _ui()
	if ui != null and ui.scene_playing():
		return
	if has_flag("invited") and not has_flag("kitchen_met"):
		kitchen_scene()
	elif has_flag("julius_met") and not has_flag("opto_joined"):
		evening_scene()

## Davor knows Dalibor. Then Veki calls (kiwis_spotted_scene).
func kitchen_scene() -> void:
	set_flag("kitchen_met")
	_scene([
		_line("", "The kitchen smells of garlic and grilled langoustines. A bald man in a fisherman's smock turns from the stove with a plate in each hand."),
		_line("Dalibor", "Opto, you said guests, not a whole crew. Sit, sit. There's enough."),
		_line("", "Davor stops in the doorway and stares at him."),
		_line("Davor", "...Dalibor? From the government hall on Blockovia?"),
		_line("", "Dalibor freezes. A plate slips out of his hand and breaks on the floor."),
		_line("Opto", "Dad?"),
		_line("Dalibor", "Nobody has called me that in a long time."),
		_line("Dalibor", "Yes. I was an official of the Old Republic. Papers, stamps, long meetings. When it fell, I came here, and I have been hiding here ever since. Fish don't ask questions."),
		_line("Davor", "I saw you there, twice, maybe three times, always behind a pile of papers. You won't remember me."),
		_line("Dalibor", "I remember the beard. It was shorter."),
		_line("Opto", "A Republic official? You told me you sold nets in Bordeu!"),
		_line("Dalibor", "I did sell nets in Bordeu. For a week. The rest is a long story, Opto, and not one for tonight."),
		_line("Donat", "Can the long story wait until after the langoustines?"),
	], kiwis_spotted_scene)

## The fight of the raid to play next: the first in RAID_FIGHTS not yet won.
func current_fight() -> String:
	for id: String in RAID_FIGHTS:
		if not has_flag(String(RAID_PARTS[id]["flag"])):
			return id
	return ""

## The companion `id` ("donat" or "davor") in the party, or null.
func _party_member(id: String) -> RaidSoldier:
	match id:
		"donat": return party_donat
		"davor": return party_davor
	return null

## Starts fight `id` of the raid (a key of RAID_PARTS), or starts it again
## after a loss. Everyone in it is back on their feet with their whole health.
## In a duel the player is put in the duellist's body, which has the halved
## health of a controlled body, and everyone else is taken off the map; on the
## rooftops the player starts alone and Opto waits until he runs out
## (reveal_opto).
func start_raid_part(id: String) -> void:
	if not RAID_PARTS.has(id) or has_flag("kiwis_fled") or party == null:
		return
	_end_raid_part(false)
	var first := not has_flag("raid_started")
	set_flag("raid_started")
	_sync_story()
	raid_part = id
	raid_time = 0.0
	_fight_ending = false
	_opto_out = false
	var part: Dictionary = RAID_PARTS[id]
	move_player(_raid_point(part["party"]))
	for companion in _companions():
		companion.revive(companion.max_health)
		companion.set_order("attack")
	duellist = _party_member(String(part["duellist"]))
	if duellist != null:
		duellist.global_position = _raid_point(part["party"])
		party.select(party.companions.find(duellist) + 1)
		party.keep_control_when_down = true
		for body: Node2D in [player, party_donat, party_davor, party_opto]:
			if body != duellist:
				_bench(body)
	else:
		for body: Node2D in [party_donat, party_davor, party_opto]:
			_bench(body)
	var from_spot: Dictionary = {}
	for kind: String in part["kiwis"]:
		# Two Kiwis from the same spot stand side by side.
		var start := _raid_point(part["kiwis"][kind])
		var count := int(from_spot.get(start, 0))
		from_spot[start] = count + 1
		var kiwi := SkampKiwi.create(kind, _walkable(start + Vector2(0, -12 + 24 * count)))
		kiwi.flee_point = marker("kiwi_ramp")
		actors_root.add_child(kiwi)
		kiwi.beaten.connect(_on_kiwi_beaten)
		kiwis.append(kiwi)
		if part["march"].has(kind):
			kiwi.march_along(tiled_loader.get_walk_path(kiwi.global_position, _walkable(_raid_point(part["march"][kind]))))
	var lines: Array = []
	if first and id == RAID_FIGHTS[0]:
		lines.append_array([
			_line("", "The ramp of the wrecked ship drops with a clang. Four Kiwis climb out onto the headland, Flaps last, brushing down his coat."),
			_line("Flaps", "Sugar, you broke my ship. Somebody is paying for that."),
			_line("Flaps", "One each. Let's see what you're worth."),
			_line("", "Snoot runs off along the upper street, singing. Burrow dives into the ground and is gone. Flaps and Scoot hop up onto the roofs."),
			_line("Davor", "They want us split up. Fine. Donat, the singer is yours. I'll take the one in the bathrobe."),
			_line("Donat", "And the kid gets the boss and his cheerleader?"),
			_line("Davor", "The kid will manage. Go!"),
		])
	match id:
		"snoot":
			lines.append_array([
				_line("", "On the upper street Snoot plants his spear and clears his throat."),
				_line("Snoot", "A solo! Finally! La la LAAA!"),
				_line("Davor", "(Shouting from down the lane.) Watch the red on the ground, Donat. Get out of his cone, then hit him."),
			])
		"burrow":
			lines.append_array([
				_line("", "On the square the paving cracks, and Burrow climbs out in his bathrobe, club in hand."),
				_line("Burrow", "Too loud up there. Everything is too loud."),
				_line("Donat", "(From the upper street.) When the ground cracks, jump, old man!"),
			])
		"roofs":
			lines.append_array([
				_line("", "On the rooftops Flaps waits with his cane, and Scoot bounces on the tiles beside him."),
				_line("Flaps", "Well, well. Sugar, you made my boys look bad."),
				_line("Scoot", "Two on one! Kiwis! Kiwis!"),
				_line("Flaps", "Nobody makes the Kiwis look bad. Julius doesn't pay me to look bad."),
			])
	_hold_fight(true)
	var hint := String(RAID_HINTS[id])
	_scene(lines, func() -> void:
		_hold_fight(false)
		GameState.notify(hint))

## A raid position: a marker's name or a point on the map.
func _raid_point(spot: Variant) -> Vector2:
	return spot if spot is Vector2 else marker(String(spot))

func _companions() -> Array[RaidSoldier]:
	var out: Array[RaidSoldier] = []
	for companion in [party_donat, party_davor, party_opto]:
		if is_instance_valid(companion):
			out.append(companion)
	return out

## Takes `body` off the map for the fight going on: it waits, unseen, on the
## meadow (BENCH_MARKER), where no Kiwi looks for it. The player's own body
## holds there while the player is in a duellist's.
func _bench(body: Node2D) -> void:
	if not is_instance_valid(body) or _benched.has(body):
		return
	_benched.append(body)
	body.visible = false
	body.global_position = _walkable(marker(BENCH_MARKER) + Vector2(16 * _benched.size(), 0))
	if body is RaidSoldier:
		var companion := body as RaidSoldier
		companion.set_physics_process(false)
		companion.velocity = Vector2.ZERO
		companion.remove_from_group("party_target")
		companion.collision_layer = 0
	elif body == player:
		party.player_order = "hold"
		party.player_hold = body.global_position

## Brings every body taken off the map back. They stand where they waited until
## the party is moved (move_player).
func _unbench() -> void:
	for body in _benched:
		if not is_instance_valid(body):
			continue
		body.visible = true
		if body is RaidSoldier:
			var companion := body as RaidSoldier
			companion.set_physics_process(true)
			if not companion.down:
				companion.collision_layer = 4 | 64
				companion.add_to_group("party_target")
	_benched.clear()
	if party != null:
		party.player_order = "follow"

## Stops or starts the fight while a scene plays: the Kiwis, their eggs and
## yolk, and the companions in the fight.
func _hold_fight(on: bool) -> void:
	_fight_held = on
	var nodes: Array = []
	nodes.append_array(kiwis)
	nodes.append_array(_companions().filter(func(companion: RaidSoldier) -> bool: return not _benched.has(companion)))
	for node in actors_root.get_children():
		if node is SkampKiwi.EggDrop or node is SkampKiwi.Yolk or node is Projectile or node is OptoFighter.OptoShield:
			nodes.append(node)
	for node in nodes:
		if is_instance_valid(node):
			node.set_physics_process(not on)
			if node is CharacterBody2D:
				(node as CharacterBody2D).velocity = Vector2.ZERO

## Takes every Kiwi, egg, puddle, shield and warning of the fight off the map,
## brings back the bodies that were left out of it, and puts the player back in
## their own body. Kiwis beaten in an earlier fight keep running to their ship
## unless `all`.
func _end_raid_part(all: bool = true) -> void:
	for kiwi in kiwis:
		if is_instance_valid(kiwi):
			kiwi.queue_free()
	kiwis.clear()
	if all:
		for kiwi in leaving_kiwis:
			if is_instance_valid(kiwi):
				kiwi.queue_free()
		leaving_kiwis.clear()
	for node in actors_root.get_children():
		if (node is SkampKiwi and not leaving_kiwis.has(node)) or node is SkampKiwi.EggDrop or node is SkampKiwi.Yolk or node is OptoFighter.OptoShield or node is SlashArc or (node is Projectile and not (node as Projectile).from_player):
			node.queue_free()
	if is_instance_valid(party_opto):
		party_opto.cancel_cast()
	raid_part = ""
	_fight_held = false
	_fight_ending = false
	_end_duel()
	_unbench()
	for companion in _companions():
		companion.set_physics_process(true)
		if companion.order == "attack":
			companion.set_order("follow")

## Puts the player back in their own body after a duel.
func _end_duel() -> void:
	if party != null:
		party.keep_control_when_down = false
		if party.controlled != 0:
			party.select(0)
	duellist = null

func _on_kiwi_beaten(_kiwi: SkampKiwi) -> void:
	if raid_part == "" or _fight_ending:
		return
	for kiwi in kiwis:
		if is_instance_valid(kiwi) and not kiwi.fleeing:
			return
	_fight_ending = true
	_part_won.call_deferred(raid_part)

## A fight of the raid is won: its flag, a closing word from someone else in
## the party while the beaten Kiwi runs back to the ship, and the next fight.
func _part_won(id: String) -> void:
	if id == "roofs":
		kiwis_flee()
		return
	set_flag(String(RAID_PARTS[id]["flag"]))
	_finish_part()
	var lines: Array = []
	match id:
		"snoot":
			lines = [
				_line("Snoot", "My voice! My beautiful voice! Back to the ship!"),
				_line("", "Snoot runs off along the upper street towards the headland."),
				_line("Davor", "(Shouting up from the square.) Good, Donat. Get your breath back. Mine is coming up out of the ground."),
			]
		"burrow":
			lines = [
				_line("Burrow", "Fine. I'm going back to bed."),
				_line("", "Burrow stomps off towards the headland, dragging his club."),
				_line("Donat", "Two down. Where's the kid?"),
				_line("Davor", "Up on the roofs, with the boss and the loud one."),
			]
	_scene(lines, func() -> void: start_raid_part(current_fight()))

## Ends a fight the party won. The beaten Kiwis keep running to their ship.
func _finish_part() -> void:
	for kiwi in kiwis:
		if is_instance_valid(kiwi):
			leaving_kiwis.append(kiwi)
	kiwis.clear()
	_fight_held = false
	for node in actors_root.get_children():
		if node is SkampKiwi.EggDrop or node is OptoFighter.OptoShield or node is SlashArc:
			node.queue_free()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

## Opto runs out on the rooftops when it goes badly.
func _check_reveal(delta: float) -> void:
	if raid_part != "roofs" or _opto_out or _fight_held or _fight_ending:
		return
	raid_time += delta
	if raid_time >= REVEAL_SECONDS or _someone_low():
		reveal_opto()

## True when the player, or a companion in the fight, is below REVEAL_SHARE of their health.
func _someone_low() -> bool:
	if float(GameState.health) < float(GameState.max_health) * REVEAL_SHARE:
		return true
	for companion in _companions():
		if _benched.has(companion):
			continue
		if companion.down or float(companion.health) < float(companion.max_health) * REVEAL_SHARE:
			return true
	return false

## Opto runs up onto the roofs, raises his shield over everyone near him,
## throws the Kiwis back with a ring of light, and fights beside the player on
## his own. The first time is his reveal ("opto_revealed"); after a lost fight
## on the roofs he runs out again with a shorter scene.
func reveal_opto() -> void:
	if raid_part != "roofs" or _opto_out:
		return
	_opto_out = true
	var again := has_flag("opto_revealed")
	set_flag("opto_revealed")
	_sync_story()
	var at := controlled_actor().global_position + Vector2(0, -16)
	if party_opto == null:
		_add_opto(at)
	_benched.erase(party_opto)
	party_opto.visible = true
	party_opto.global_position = _walkable(at)
	party_opto.set_physics_process(true)
	party_opto.revive(party_opto.max_health)
	party_opto.collision_layer = 4 | 64
	party_opto.add_to_group("party_target")
	party_opto.set_order("attack")
	party.set_playable(party_opto, opto_playable())
	var shield := OptoFighter.OptoShield.new()
	shield.setup(party_opto.global_position, OptoFighter.SHIELD_RADIUS * 1.5, OptoFighter.SHIELD_SECONDS)
	actors_root.add_child(shield)
	var hit := party_opto.ring_targets()
	party_opto._burst_ring("ring", OptoFighter.RING_RADIUS, OptoFighter.RING_DAMAGE, OptoFighter.RING_PUSH)
	# The Kiwis are thrown back even from across the roofs, unless they are up in the air.
	for kiwi in kiwis:
		if is_instance_valid(kiwi) and not kiwi.out_of_reach() and not hit.has(kiwi):
			kiwi.knock_back(party_opto.global_position, OptoFighter.RING_PUSH)
	party_opto.ring_cooldown = OptoFighter.RING_COOLDOWN
	party_opto.shield_cooldown = OptoFighter.SHIELD_COOLDOWN
	_hold_fight(true)
	var lines: Array
	if again:
		lines = [
			_line("", "Opto comes running back across the planks, the light already in his hands."),
			_line("Opto", "Again! I can do it again!"),
			_line("", "The yellow bubble closes over you both, and the ring throws the Kiwis back across the tiles."),
		]
	else:
		lines = [
			_line("", "Feet pound up the stairs at the end of the row. Opto comes running across the planks with his boat hook."),
			_line("Opto", "Get off my roof!"),
			_line("Flaps", "Your roof? Sugar, tonight every roof is my roof."),
			_line("", "Yellow light pours out of him. A bubble of it closes over you both, and Flaps' cane bounces off."),
			_line("", "Then the light bursts out in a ring and throws the Kiwis across the roofs."),
			_line("Scoot", "...Whoa. Not cool. Kind of cool."),
			_line("Opto", "I don't know what that was! I don't know!"),
			_line("Davor", "(Shouting up from the street.) Opto! Whatever that is, keep doing it. Stay close to the kid, son."),
		]
	_scene(lines, func() -> void:
		_hold_fight(false)
		GameState.notify("Opto fights with you on his own: his shield when someone near him is hurt, his ring when Kiwis crowd him."))

## Flaps is beaten: he flies off, the Kiwis get away in their ship, and it is evening.
func kiwis_flee() -> void:
	set_flag("kiwis_fled")
	_scene([
		_line("Flaps", "Sugar, we're leaving!"),
		_line("Flaps", "Julius will hear about this. Julius hears about everything."),
		_line("", "Flaps spreads his coat and glides off the roofs towards the headland, where the other Kiwis are already scrambling up the ramp."),
		_line("", "The battered bird ship coughs, lifts off the headland on its last breath of engine, wobbling, and is gone over the sea."),
		_line("Davor", "Julius. Huh."),
		_line("Donat", "They'll be back."),
		_line("", "The party climbs down off the roofs and walks back to the square."),
	], func() -> void:
		_end_raid_part()
		_sync_story()
		_take_off_ship()
		julius_scene())

## Julius teleports onto the square as the Kiwis' ship leaves, makes his offer
## and teleports out (step 7).
func julius_scene() -> void:
	if has_flag("julius_met"):
		return
	move_player(SQUARE_PARTY)
	julius.position = _walkable(JULIUS_SPOT)
	julius.z_index = 100 + int(julius.position.y)
	_teleport_julius(true)
	_scene([
		_line("", "Over the headland the Kiwis' ship wobbles away into the dark. On the square the air flickers: cyan and magenta bands stack up one on another, and a man in a cream suit steps out of them."),
		_line("", "A few glitch dots go on fizzing round his shoes."),
		_line("Julius", "Good evening. Don't get up. Well, you're already up."),
		_line("Julius", "The Kiwis. Don't apologise. They were cheap, and you get what you pay for. I paid for Flaps, mostly for the coat."),
		_line("Donat", "Cream suit, the hat, and he walks out of thin air. That's Julius. The Hacker Lord."),
		_line("Julius", "Just Julius, among friends. The titles are for posters."),
		_line("Julius", "Speaking of posters."),
		_line("", "He tosses a leather coin purse to Donat, who catches it before he has thought about it."),
		_line("Julius", "Eight thousand for you, on the Republic's paper. Insulting. Here's a little something so you don't feel cheap."),
		_line("Donat", "...There's two hundred in here."),
		_line("Julius", "I said a little something. Keep it. I bribe people for fun; it's cheaper than a hobby."),
		_line("Julius", "Now the real offer. Work for me, and those posters quietly go away. All three. The Republic owes me favours, and it hates that."),
		_line("Davor", "No. Not for posters, and not for purses. We don't work for you, Julius."),
		_line("Julius", "Of course not. Not tonight. The offer stays open. I'm a patient man, and a rich one."),
		_line("", "His eyes go past Davor, to Opto."),
		_line("Julius", "And the boy with the light. Interesting."),
		_line("", "Davor steps in front of Opto. Julius only smiles and tips his hat."),
		_line("Julius", "Enjoy your dinner."),
	], _julius_leaves)

## Julius teleports out; the purse is the party's. Then back to the kitchen for the evening.
func _julius_leaves() -> void:
	set_flag("julius_met")
	GameState.add_gold(JULIUS_PURSE)
	GameState.notify("Julius's purse: %d gold." % JULIUS_PURSE)
	_teleport_julius(false)
	_scene([
		_line("", "The bands stack up round him again, and he is gone. A few dots fizz on the paving for a moment, then nothing."),
		_line("Davor", "Back to the kitchen. Dalibor owes us dinner, and an explanation."),
	])

## The ship lifts off and fades into the sky (the ground under it is already open).
func _take_off_ship() -> void:
	kiwi_ship.visible = true
	kiwi_ship.modulate = DAMAGED_SHIP
	ship_smoke.emitting = true
	_ship_tween = kiwi_ship.create_tween()
	_ship_tween.tween_property(kiwi_ship, "position", kiwi_ship.position + Vector2(80, -160), 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_ship_tween.parallel().tween_property(kiwi_ship, "modulate:a", 0.0, 2.0)
	_ship_tween.tween_callback(func() -> void: kiwi_ship.visible = false)

## Dalibor tells the truth about Opto and asks the party to take him along.
func evening_scene() -> void:
	set_flag("opto_joined")
	_scene([
		_line("", "Fresh plates on the table, and the broken one swept into a corner. Dalibor waits until everyone has eaten."),
		_line("Dalibor", "Opto. That light. It isn't something you learned. It runs in a family, and it isn't mine."),
		_line("Opto", "What do you mean, it isn't yours?"),
		_line("Dalibor", "You are Kristof's son. Kristof, one of the leaders of the Old Republic. When it fell he put you in my arms and told me to hide you where nobody would ever look."),
		_line("", "Davor puts his fork down and says nothing for a long time."),
		_line("Davor", "Kristof's boy. I should have seen it."),
		_line("Dalibor", "All these years I kept you away from all of it. And tonight the whole village saw you light up the square."),
		_line("Dalibor", "Fishermen talk. Traders listen. The Kiwis will tell Julius, and Julius sells to anyone. People will come for you, Opto. Worse people than Kiwis."),
		_line("Dalibor", "(To Davor.) Take him with you. You're the only ones who can keep him alive now."),
		_line("Opto", "Dad... you're still my dad."),
		_line("Dalibor", "I know. That's why I'm asking."),
		_line("Davor", "We'll take him. He's one of us now."),
		_line("Donat", "Five of us. The Lasta's going to need a bigger table."),
		_line("Opto", "I'll pack my things. Dad, will you walk us to the Lasta?"),
		_line("Dalibor", "(To you.) You stood in front of my son on that square. In the Republic I signed a great many thank-you letters. None of them meant it. This one does."),
		_line("", "He fills your plate a third time and does not let you refuse. You feel sturdier for it."),
	], func() -> void:
		if party != null and party_opto != null:
			party.set_playable(party_opto, true)
		GameState.notify("Opto has joined the party. 4 puts you in his body: Space for his ring, Shift for his shield.")
		if GameState.give_skamp_thanks():
			GameState.notify("Dalibor's thanks: +%d max health." % GameData.SKAMP_THANKS_HEALTH)
		_sync_story())

## Opto says goodbye to Dalibor by the Lasta, and Veki flies the party to Smokva.
func farewell() -> void:
	if not has_flag("opto_joined") or has_flag("farewell"):
		return
	_scene([
		_line("Dalibor", "Here. Your grandmother's knife, and a jar of figs. The figs are for the pilot. She looks like she needs them."),
		_line("Veki", "I do."),
		_line("Opto", "I'll come back."),
		_line("Dalibor", "Come back when it's safe. Not before. Promise me."),
		_line("Opto", "...I promise."),
		_line("", "Dalibor holds him for a long moment, then pushes him towards the ramp."),
		_line("Veki", "Everybody in. Next stop, Smokva."),
	], func() -> void:
		set_flag("farewell")
		set_flag("flight_started")
		_sync_story()
		story_travel_requested.emit("smokva"))

# ---------- losing a fight ----------

## A hit that would knock the player out ends the fight instead, and someone
## shouts them up again. In a duel the duellist going down does the same
## (_check_duel_lost).
func _on_health_changed(health: int, max_health: int) -> void:
	if raid_part == "" or _fight_ending or health > 0:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fight_ending = true
	_fight_lost.call_deferred()

func _check_duel_lost() -> void:
	if raid_part == "" or _fight_ending or not is_instance_valid(duellist) or not duellist.down:
		return
	_fight_ending = true
	_fight_lost.call_deferred()

## Only the fight that was lost starts again, with everyone in it on their feet.
func _fight_lost() -> void:
	var id := raid_part
	if id == "":
		return
	_hold_fight(true)
	var lines: Array
	match id:
		"snoot":
			lines = [
				_line("", "Snoot's spear knocks Donat flat in the middle of a high note."),
				_line("Davor", "(Shouting from down the lane.) Up, Donat! He's a singer, not a soldier!"),
				_line("Donat", "...I hate singers."),
			]
		"burrow":
			lines = [
				_line("", "Burrow bursts out of the paving under Davor and knocks him flat."),
				_line("Donat", "(From the upper street.) Old man! Get up, you owe me a dinner!"),
				_line("Davor", "...I'm up. I'm up."),
			]
		_:
			lines = [
				_line("", "A Kiwi's blow knocks you flat on the tiles, and for a moment the whole sky is feathers."),
				_line("Davor", "(Shouting up from the street.) Up! Get up! They're thieves, not killers. Get up and show them out!"),
				_line("", "You drag yourself up."),
			]
	_scene(lines, func() -> void:
		GameState.restore_health()
		start_raid_part(id))

func movement_factor(at: Vector2, mover: Node = null) -> float:
	if mover is SkampKiwi:
		return SkampKiwi.HYPE_SPEED if SkampKiwi.in_hype(get_tree(), at) else 1.0
	return YOLK_SLOW if SkampKiwi.in_yolk(get_tree(), at) else 1.0

## Donat and Davor follow the player as on Smokva after Bavarin, and Opto from
## his reveal in the raid. On a load everyone starts next to the player, in the
## player's own body, at full health (apply_loaded_state then gives them their
## saved health); after the player is knocked out they start again at full
## health too. None of them gets up on his own when downed: food does it
## (GameState.feed_companion).
func _sync_party() -> void:
	if not back_from_bavarin() or player == null:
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
		party_davor = RaidSoldier.new()
		party_davor.name = "PartyDavor"
		party_davor.configure("davor", "Davor", "res://assets/art/engineeria/davor.png", _walkable(player.global_position + Vector2(18, 14)), "sword", 1, self)
		party_davor.max_health = 260
		party_davor.health = 260
		party_davor.halve_when_controlled = true  # 130 with the player in his body
		party_davor.speed = 100.0
		party_davor.strike_damage = 30
		party_davor.strike_cooldown = 0.6
		party_davor.follow_sight = 140.0
		party_davor.can_leap = true
		actors_root.add_child(party_davor)
		party_davor._refresh_health_bar()
		party_davor.set_talk(talk_to_davor)
		party.add_companion(party_davor)
	party.select(0)
	for companion: RaidSoldier in [party_donat, party_davor]:
		companion.revive(companion.max_health)
		companion.global_position = _walkable(player.global_position + Vector2(-18 if companion == party_donat else 18, 14))
		companion.set_order("follow")
	if opto_in_party():
		if party_opto == null:
			_add_opto(player.global_position + Vector2(0, 22))
		elif party_opto.down:
			party_opto.revive(party_opto.max_health / 2)
		party_opto.global_position = _walkable(player.global_position + Vector2(0, 22))
		party_opto.set_order("follow")
		party.set_playable(party_opto, opto_playable())
	party.player_order = "follow"

## Opto as the fourth body in the party. Key 4 puts the player in his body
## only once he has joined; in the raid he fights on his own.
func _add_opto(at: Vector2) -> void:
	party_opto = OptoFighter.create(self, _walkable(at), 2)
	actors_root.add_child(party_opto)
	party_opto._refresh_health_bar()
	party_opto.set_talk(talk_to_opto_in_party)
	party_opto.add_to_group("opto")
	# Left behind downed, he is carried back to the meadow, as Donat and Davor are.
	party_opto.return_point = player.respawn_position
	party.add_companion(party_opto)
	party.set_playable(party_opto, opto_playable())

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
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

## 1, 2, 3 (and 4 once Opto has joined) and Q, R, T for the party (TravelParty).
func _unhandled_input(event: InputEvent) -> void:
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused and not fishing_open():
		if _party_key_blocked(event):
			get_viewport().set_input_as_handled()
			return
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

## In a duel the body keys and Q, R, T do nothing: it is one body against one
## Kiwi. On the rooftops Donat and Davor are down in the street, so 2 and 3 do
## nothing either (4 waits for Opto to join, TravelParty.set_playable).
func _party_key_blocked(event: InputEvent) -> bool:
	if raid_part == "" or not TravelParty.party_key(event):
		return false
	if is_instance_valid(duellist):
		GameState.notify("Not now: this is %s's fight." % duellist.soldier_name)
		return true
	var index := TravelParty.body_key(event)
	if index in [1, 2]:
		GameState.notify("Donat and Davor are down in the street.")
		return true
	return false

func drive_player_body(body: Player, delta: float) -> bool:
	return party != null and party.drive_player_body(body, delta)

## When the body the player is in changes areas (taken over in another room,
## say), the camera limits and the title follow. The story checks run here too.
func _physics_process(delta: float) -> void:
	if player != null and not get_tree().paused:
		_check_kitchen()
		_check_duel_lost()
		_check_reveal(delta)
	if _camera != null and player != null:
		var id := area()
		if id != _camera_area:
			_camera_area = id
			refresh_camera()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()

## A villager on a round: they walk from stop to stop outside and wait at each
## for a while, and stand still while a scene or a menu is open.
class SkampVillager extends StationStaff:
	const WALK_SPEED := 30.0
	var world: SkampWorld
	## Each stop is {"at": Vector2 in map pixels, "wait": seconds}.
	var route: Array = []
	var stop_index := 0
	var wait_left := 0.0
	var _path := PackedVector2Array()
	var _path_index := 0
	var _path_goal := Vector2.INF

	func start_route(owner_world: SkampWorld, stops: Array, first_wait: float) -> void:
		world = owner_world
		route = stops
		global_position = route[0]["at"]
		wait_left = first_wait
		stop_index = 1 % route.size()
		z_index = 100 + int(global_position.y)

	func _process(delta: float) -> void:
		var ui := get_tree().get_first_node_in_group("game_ui") as GameUI
		if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
			return
		step(delta)

	func step(delta: float) -> void:
		if route.is_empty() or world == null:
			return
		if wait_left > 0.0:
			wait_left -= delta
			return
		var goal: Vector2 = route[stop_index]["at"]
		if global_position.distance_to(goal) < 1.0:
			global_position = goal
			wait_left = float(route[stop_index]["wait"])
			stop_index = (stop_index + 1) % route.size()
			return
		if _path_goal != goal:
			_path_goal = goal
			var loader := world.tiled_loader
			_path = loader.get_walk_path(loader.nearest_walkable_position(global_position), loader.nearest_walkable_position(goal))
			_path.append(goal)
			_path_index = 0
		var budget := WALK_SPEED * delta
		while budget > 0.0 and _path_index < _path.size():
			var target := _path[_path_index]
			var distance := global_position.distance_to(target)
			if distance <= budget:
				global_position = target
				budget -= distance
				_path_index += 1
			else:
				global_position += (target - global_position) / distance * budget
				budget = 0.0
		if _path_index >= _path.size():
			global_position = goal
		z_index = 100 + int(global_position.y)
