class_name TransferStationWorld
extends GameWorld

## Krpa, a cheap independent dock on a small rock under a patched dome, where
## the Sokoli hand the KinderYouth children over to the Republic. Built by
## tools/build_krpa_world.py from the approved sheet
## (tools/create_krpa_dock_concept.py). The location id stays
## "transfer_station" because saves and travel already use it.
##
## The party: the MC (key 1), Opto (key 2) and Olgra (key 3). Veki stays with
## the Lasta at the west berth. Olgra hears spoken words through walls and
## from far away, never thoughts.
##
## The story, each step a flag with FLAG_PREFIX in
## GameState.defeated_persistent_enemies, so a save at any step loads there:
##  1. Investigation (exploration mask: a district stays dark until someone
##     of the party walks into it). The Sokoli wait for the Republic's gold
##     and will not start a fight. Clues: the porridge order at the market
##     stall, the rent book and the camera monitor in the owner's crane cab,
##     Flasta and Pjeskers talking in the bar (Olgra listens at the wall),
##     and the children's voices, which Olgra hears only beside the Hulk. Two
##     clues, or the voices, make the Hulk known ("hulk_known").
##  2. Into the Hulk by the chained cargo door or by the crane to the roof
##     hatch. Two hired guards inside. With the guards down the children
##     trust the party; then the Republic docks and Olgra hears Sevina on the
##     radio ("found").
##  3. The bombardment ("bombard"). Sevina stays aboard and shells the whole
##     dock, aiming through the dock cameras (SevinaBarrage); her spears come
##     out of the ground. Four stages, each a checkpoint:
##     a. A hit tilts the Hulk and jams its cargo door: out through the roof
##        hatch and down the crane ("out").
##     b. The scrapyard: the Sokoli come for the children to sell them again.
##        They run off at a third of their health ("sokoli_fled").
##     c. The market square: Sevina leaves Dvornik behind; dying for the
##        Republic is the only way back he has left. He fights the MC to the
##        death ("dvornik_dead").
##     d. The breach: a shell tears the dome open by the west end of the quay.
##        Sevina sees Opto's shield, knows it for Kristof's, and offers him a
##        place with the Republic; he refuses. Opto holds the hole while the
##        MC leads the children to the west airlock ("escaped").

const MAP := "res://maps/krpa.tmj"
const ART := "res://assets/art/krpa/"
const FLAG_PREFIX := "krpa_"
const GUARD_PREFIX := "story_krpa_"
const OUTSIDE_RECT := Rect2(0, 0, 1344, 896)
const AREAS := {"hulk": "THE HULK", "cab": "THE OWNER'S CRANE CAB"}
const CHILDREN := 24
const KID_ART_COUNT := 8
const SOKOLI := ["flasta", "pjeskers", "cena"]
const SOKOLI_NAMES := {"flasta": "Flasta", "pjeskers": "Pjeskers", "cena": "Cena"}
const CLUES := ["clue_stall", "clue_rent", "clue_monitor", "clue_bar"]
## How close the body the player is in must be to start a stage.
const STAGE_RADIUS := 70.0
## Opto holds the breach this many seconds before his shield gives way.
const PLUG_SECONDS := 22.0
## How close the MC and a child must be to the west airlock to count as through.
const AIRLOCK_RADIUS := 48.0
const CHILD_SPEED := 88.0
const WALL_STEP_COST := 4.0
## Besides Sevina's aimed fire, shells land all over the part of the dock on
## screen, one every AMBIENT_EVERY seconds (divided by the escape stage), at
## least AMBIENT_CLEAR pixels from the body the player is in. Most are aimed at
## buildings still standing, so the dock comes apart around the party.
const AMBIENT_EVERY := Vector2(0.45, 0.9)
const AMBIENT_CLEAR := 60.0
const AMBIENT_AT_BUILDING := 0.65
## Burning and fallen buildings at the moment of the first shell.
const FIRST_SALVO_BURN := 7
const FIRST_SALVO_FALL := 3
## On the way west Sevina raises a spear wall across the way ahead of the
## party this often, standing WALL_SECONDS, WALL_AHEAD pixels ahead.
const WALL_EVERY := 9.0
const WALL_SECONDS := 3.5
const WALL_AHEAD := 70.0
const WALL_HALF := 40.0
const DARK := Color(0.62, 0.56, 0.66)
const ALARM := Color(0.78, 0.6, 0.6)

const SPOTS := {
	"lasta_ramp": "Go aboard the Lasta",
	"market_stall": "Talk to the stall keeper",
	"bar_listen": "Ask Olgra to listen at the bar wall",
	"hulk_listen": "Ask Olgra to listen at the wreck",
	"hulk_door": "Look at the cargo door",
	"crane_climb": "Climb the crane",
	"crane_top": "Climb down the crane",
	"hulk_roof": "Open the roof hatch",
	"cab_door": "Climb up to the crane cab",
	"cab_exit": "Climb down",
	"rent_book": "Read the rent book",
	"monitor": "Look at the monitors",
	"hulk_hatch": "Climb up to the roof",
	"hulk_cargo": "Try the cargo door",
	"hulk_kids": "Talk to the children",
	"breach_plug": "Opto: hold the breach",
}
const LOOKS := {
	"look_bar_sign": "ZADNJA KAP, the last drop. The neon has one dead letter and nobody has fixed it.",
	"look_workshop": "SERVIS. A roll door, a hoist, and a sign: CASH ONLY, NO CREDIT, NO REPUBLIC.",
	"look_repair_hoist": "A chain hoist with half a ship's engine hanging from it. It has hung there a long time.",
	"look_fuel_tanks": "Two fuel tanks, GORIVO painted on the bigger one. Somebody has chalked NO SMOKING under it, and somebody else has chalked a cigarette.",
	"look_air_plant": "ZRAK, the air plant. Three fans the size of a man, all turning. If they stop, Krpa stops.",
	"look_oxygen_tanks": "Oxygen bottles chained in a rack. Half of them are empty and nobody has marked which half.",
	"look_wreck_north": "A dead hull in the scrapyard, stripped to the ribs.",
	"look_wreck_east": "Another dead hull, its engines gone. From here the three wrecks look the same.",
	"look_hulk": "The third wreck. Same as the other two, except someone has nailed new planks over its portholes.",
	"look_scrap_heap": "Scrap piled higher than a house: hull plates, pipes, a toilet.",
	"look_bunk_hulls": "Old hulls turned into bunk houses. Washing hangs between them on wire.",
	"look_stalls": "The market: four stalls, a chalk circle where traders shake hands, and a lot of people who don't look at each other.",
	"look_sokoli_ship": "The Sokoli ship. A falcon is painted on its nose, badly.",
	"look_republic_berth": "The east berth, the biggest on Krpa, and empty. Freshly swept.",
}

var markers: Dictionary = {}
var area_rects: Dictionary = {}
var regions: Dictionary = {}
var blockers: Dictionary = {}
var breach_info: Dictionary = {}
var party: TravelParty
var party_opto: OptoFighter
var party_olgra: OlgraFighter
var veki: StationStaff
var people: Dictionary = {}
var spots: Dictionary = {}
var guards: Dictionary = {}
var foes: Dictionary = {}
var children: Array[Sprite2D] = []
var child_paths: Dictionary = {}
var lost_children := 0
var cameras: Array = []
var barrage: SevinaBarrage
var spears: SevinaSpears
var breach: BreachWind
var sokoli_ship: Sprite2D
var republic_ship: Sprite2D
var fog: ExplorationMask
var light: CanvasModulate
var view_point: Node2D
var _blocker_art: Dictionary = {}
var _child_repath := 0.0
var _camera_area := ""
var _busy := false
var _plugging := false
var _plug_cooldown := 0.0
var _wall_wait := WALL_EVERY
var ruins: DockRuins
var _ambient_wait := 1.0
var _alarm_time := 0.0

class KrpaSpot extends Node2D:
	signal used(id: String)
	var id := ""
	var text := ""
	func _ready() -> void:
		add_to_group("interactable")
	func get_interaction_text() -> String:
		return text
	func interact(_actor: Node) -> void:
		used.emit(id)

## An opaque layer over the districts nobody of the party has walked into.
class ExplorationMask extends Node2D:
	var world: TransferStationWorld
	var covered: Array[Rect2] = []
	func rebuild() -> void:
		covered.clear()
		var step := 16
		for y in range(0, int(world.OUTSIDE_RECT.end.y), step):
			var start := -1
			for x in range(0, int(world.OUTSIDE_RECT.end.x) + step, step):
				var hidden := x < int(world.OUTSIDE_RECT.end.x) and not world.point_revealed(Vector2(x + step / 2, y + step / 2))
				if hidden and start < 0:
					start = x
				elif not hidden and start >= 0:
					covered.append(Rect2(start, y, x - start, step))
					start = -1
		queue_redraw()
	func _draw() -> void:
		for rect in covered:
			draw_rect(rect, Color("10121d"))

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
		push_error("Krpa map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	_keep_paths_off_walls()
	var dark := ColorRect.new()
	dark.color = Color.BLACK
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
	for id: String in AREAS:
		area_rects[id] = Rect2(marker(id + "_rect_origin"), marker(id + "_rect_end") - marker(id + "_rect_origin"))
	regions = _json(ART + "regions.json")
	blockers = _json(ART + "blockers.json")
	breach_info = _json(ART + "breach.json")
	var wind := _rect(breach_info["wind"])
	markers["breach_safe"] = _walkable(Vector2(wind.end.x + 24.0, marker("cp_breach").y))
	_spawn_player(marker("arrival"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Krpa, the Lasta's berth"
	light = CanvasModulate.new()
	light.color = Color.WHITE
	add_child(light)
	view_point = Node2D.new()
	add_child(view_point)
	_spawn_ships()
	_spawn_spots()
	_spawn_people()
	_spawn_children()
	_spawn_cameras()
	spears = SevinaSpears.new()
	spears.name = "SevinaSpears"
	add_child(spears)
	spears.setup(tiled_loader, 14)
	barrage = SevinaBarrage.new()
	barrage.name = "SevinaBarrage"
	add_child(barrage)
	barrage.setup(self, cameras, spears)
	barrage.children_source = _living_children
	barrage.struck.connect(_on_struck)
	breach = BreachWind.new()
	breach.name = "Breach"
	add_child(breach)
	breach.setup(_vec(breach_info["at"]), _rect(breach_info["wind"]), _vec(breach_info["plug"]), marker("breach_safe"))
	breach.hold_seconds = PLUG_SECONDS
	breach.on_child_lost = _on_child_lost
	breach.set_active(false)
	breach.plug_broken.connect(_on_plug_broken)
	ruins = DockRuins.new()
	ruins.name = "Ruins"
	add_child(ruins)
	var lasta := Rect2(0, 400, 190, 90)
	var airlock := Rect2(marker("airlock_west") - Vector2(24, 44), Vector2(48, 56))
	ruins.setup(tiled_loader, [lasta, airlock] as Array[Rect2])
	ruins.fell.connect(func(_i: int, _at: Vector2) -> void: shake_camera(0.45, 5.0))
	fog = ExplorationMask.new()
	fog.world = self
	fog.z_index = 4090
	add_child(fog)
	apply_loaded_state()

func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])

func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.TRANSFER_ARRIVAL))

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

func clue_count() -> int:
	return CLUES.filter(func(id: String) -> bool: return has_flag(id)).size()

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

## A step onto an open cell beside a blocked one costs WALL_STEP_COST normal
## steps. A 12-pixel body on the 8-pixel column next to a wall overlaps it by
## 2 pixels and catches on its corner, so paths keep one cell off walls
## wherever the way is wide enough.
func _keep_paths_off_walls() -> void:
	var cell := float(tiled_loader.tile_size.x)
	var size := tiled_loader.map_size
	var y := cell * 0.5
	while y < size.y:
		var x := cell * 0.5
		while x < size.x:
			var at := Vector2(x, y)
			if tiled_loader.is_walkable_position(at):
				for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					if not tiled_loader.is_walkable_position(at + side * cell):
						tiled_loader.set_walk_cost(at, WALL_STEP_COST)
						break
			x += cell
		y += cell

## CenaBoss picks his run-away spots with this.
func walkable(at: Vector2) -> Vector2:
	return _walkable(at)

## Opto and Olgra skip Cena while he is unseen, unless his fresh prints give him away.
func nearest_hostile(origin: Vector2, radius: float) -> Enemy:
	var nearest: Enemy
	var best := radius
	for node in get_tree().get_nodes_in_group("damageable"):
		if not node is Enemy or not node.visible or node.is_queued_for_deletion():
			continue
		if node.is_in_group("unseen") and not (node is CenaBoss and (node as CenaBoss).tracked()):
			continue
		var distance := origin.distance_to((node as Node2D).global_position)
		if distance < best:
			best = distance
			nearest = node
	return nearest

## Pjeskers's pan leaves people dizzy and slow.
func movement_factor(_at: Vector2, mover: Node = null) -> float:
	return PjeskersBoss.DIZZY_SLOW if PjeskersBoss.dizzy(mover) else 1.0

# ---------- areas, fog and camera ----------

## "dock" outside, "hulk" or "cab" inside, or "" between the slots.
func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	if OUTSIDE_RECT.has_point(spot):
		return "dock"
	for id: String in area_rects:
		if (area_rects[id] as Rect2).grow(32.0).has_point(spot):
			return id
	return ""

func region_at(at: Vector2) -> String:
	for id: String in regions:
		var r: Array = regions[id]["rect"]
		if Rect2(r[0], r[1], r[2], r[3]).has_point(at):
			return id
	return ""

func point_revealed(at: Vector2) -> bool:
	if has_flag("bombard"):
		return true
	var id := region_at(at)
	return id == "" or has_flag("seen_" + id)

func discover_at(at: Vector2) -> void:
	var id := region_at(at)
	if id != "" and not has_flag("seen_" + id):
		set_flag("seen_" + id)
		fog.rebuild()

func refresh_camera() -> void:
	if _camera == null:
		return
	var id := area()
	var rect: Rect2 = area_rects[id] if area_rects.has(id) else OUTSIDE_RECT
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

func _camera_on(body: Node2D) -> void:
	if _camera == null or not is_instance_valid(body):
		return
	if _camera.get_parent() != body:
		_camera.reparent(body)
	_camera.position = Vector2(0, -24)
	_camera.make_current()
	refresh_camera()

func location_title() -> String:
	var id := area()
	if AREAS.has(id):
		return String(AREAS[id])
	var r := region_at(controlled_actor().global_position) if player != null else ""
	return "KRPA — " + String(regions[r]["name"]).to_upper() if r != "" else "KRPA"

func story_status_text() -> String:
	if has_flag("escaped"):
		return "Off Krpa with %d children. Talk to Veki at the Lasta to fly them home to Phoenix." % (CHILDREN - lost_count())
	if has_flag("dvornik_dead"):
		return "Get the children to the west airlock and the Lasta. If the dome tears, Opto can hold the hole with his shield (2, then use the plug spot)."
	if has_flag("sokoli_fled"):
		return "Down the quay to the market square and on west to the Lasta. Stay out of the cameras' red cones, or break the cameras."
	if has_flag("out"):
		return "Through the scrapyard to the quay with the children. Sevina aims where her cameras see you."
	if has_flag("bombard"):
		return "The Hulk is hit. Out through the roof hatch and down the crane, with the children."
	if has_flag("found"):
		return "Talk to the children."
	if has_flag("hulk_known"):
		return "The children are in the third wreck in the scrapyard. In by the cargo door, or up the crane to the roof hatch."
	return "Find where the Sokoli keep the children. Clues so far: %d. 1: MC, 2: Opto, 3: Olgra." % clue_count()

# ---------- spawning ----------

func _ship_sprite(texture: String, at: Vector2) -> Sprite2D:
	var ship := Sprite2D.new()
	ship.texture = load(texture) as Texture2D
	ship.centered = false
	ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ship.position = at - Vector2(0, ship.texture.get_height())
	ship.z_index = 100 + int(at.y)
	add_child(ship)
	return ship

func _spawn_ships() -> void:
	sokoli_ship = _ship_sprite("res://assets/art/rock77/sokoli_ship.png", marker("sokoli_ship_at"))
	republic_ship = _ship_sprite(Rock77World.REPUBLIC_SHIP_ART, marker("republic_ship_at"))

func _spawn_spots() -> void:
	for id: String in SPOTS:
		if not markers.has(id):
			continue
		_add_spot(id, String(SPOTS[id]))
	for id: String in markers:
		if id.begins_with("look_"):
			_add_spot(id, "Look")

func _add_spot(id: String, text: String) -> void:
	var spot := KrpaSpot.new()
	spot.name = "Spot_" + id
	spot.id = id
	spot.text = text
	spot.global_position = marker("breach_safe") + Vector2(0, -14) if id == "breach_plug" else marker(id)
	actors_root.add_child(spot)
	spot.used.connect(use_spot)
	spots[id] = spot

func _staff(id: String, title: String, art: String, at: Vector2, talk: Callable) -> StationStaff:
	var npc := StationStaff.new()
	npc.name = id
	npc.configure("krpa:" + id, title, art, _walkable(at))
	actors_root.add_child(npc)
	npc.service_requested.connect(func(_id: String, _title: String) -> void: talk.call())
	people[id] = npc
	return npc

func _spawn_people() -> void:
	veki = _staff("veki", "Veki", "res://assets/art/iskra/npcs/veki.png", marker("veki_post"), talk_to_veki)
	_staff("stall", "Stall keeper", "res://assets/art/iskra/npcs/dock_mechanic.png", marker("market_stall") + Vector2(0, -14), func() -> void: use_spot("market_stall"))
	for id: String in SOKOLI:
		var npc := _staff("sokol_" + id, String(SOKOLI_NAMES[id]), "res://assets/art/ambar/" + id + ".png", marker("sokol_" + id), talk_to_sokol.bind(id))
		if id == "cena":
			npc.modulate.a = Rock77World.CENA_ALPHA
	_staff("misko", "Miško", "res://assets/art/republic/clerk_admin.png", marker("misko_post"), func() -> void:
		_tell("Miško", "(He does not look up from his ledger.) The dock is closed for a private transaction. Kindly be somewhere else."))
	_staff("dvornik", "Dvornik", "res://assets/art/dvornik/dvornik_plain.png", marker("dvornik_post"), func() -> void:
		_tell("Dvornik", "(He sees you and his jaw sets.) Not here. Not today. Walk on."))
	var lines := [
		"Don't ask whose ship that is. Nobody here asks.",
		"Rent's due Friday. Rent's always due Friday.",
		"The owner sits up in his crane all day, watching. Watching what, I don't know.",
		"Air's cheap this week. Means someone's paying for it.",
		"You're not from round here. Nobody is.",
		"Three wrecks in the yard, and the owner rents all three. To who? Don't know.",
		"Saw a big woman with a sword in the bar. Pink hair. Didn't look at her twice.",
		"If you're selling, sell. If you're buying, buy. If you're looking, look somewhere else.",
	]
	for i in 8:
		var key := "docker_%d" % i
		if not markers.has(key):
			continue
		var line: String = lines[i]
		_staff(key, "Docker", "res://assets/art/iskra/npcs/dock_mechanic.png", marker(key), func() -> void: _tell("Docker", line))

func _spawn_children() -> void:
	for i in CHILDREN:
		var child := Sprite2D.new()
		child.name = "Child_%d" % i
		var art := ART + "kid_%d.png" % (i % KID_ART_COUNT)
		child.texture = load(art) as Texture2D if ResourceLoader.exists(art) else load("res://assets/art/skamp/opto.png") as Texture2D
		child.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		child.offset = Vector2(0, -child.texture.get_height() / 2.0)
		child.add_to_group("krpa_children")
		actors_root.add_child(child)
		children.append(child)

func _spawn_cameras() -> void:
	for i in 12:
		var key := "cam_%d" % i
		if not markers.has(key):
			continue
		var cam := DockCamera.new()
		cam.name = "DockCamera_%d" % i
		actors_root.add_child(cam)
		cam.setup(key, marker(key), marker(key + "_look"))
		cam.broken.connect(func(id: String) -> void: set_flag("cam_broken_" + id))
		cameras.append(cam)

# ---------- party ----------

func _sync_party() -> void:
	if party == null:
		party = TravelParty.new(self)
		add_child(party)
		party_opto = OptoFighter.create(self, _walkable(player.position + Vector2(-18, 14)), 0)
		actors_root.add_child(party_opto)
		party_opto.add_to_group("opto")
		party_opto.set_talk(talk_to_opto)
		party.add_companion(party_opto)
		party_olgra = OlgraFighter.create(self, _walkable(player.position + Vector2(18, 14)))
		actors_root.add_child(party_olgra)
		party_olgra.set_talk(talk_to_olgra)
		party.add_companion(party_olgra)
	party.player_playable = true
	party.leave_holding = false
	party.select(0)
	for pair: Array in [["opto", party_opto], ["olgra", party_olgra]]:
		var body: RaidSoldier = pair[1]
		body.revive(body.max_health)
		GameState.apply_companion_health(String(pair[0]), body)
		body.global_position = _walkable(player.global_position + Vector2(-18 if body == party_opto else 18, 14))
		body.set_order("follow")
	party.player_order = "follow"

func controlled_actor() -> CharacterBody2D:
	return party.controlled_actor() if party != null else player

func party_leader() -> Node2D:
	return controlled_actor()

## The bodies Sevina's shells and spears and the breach can hurt on the party's side.
func party_bodies() -> Array[Node2D]:
	var out: Array[Node2D] = [player]
	for body: RaidSoldier in [party_opto, party_olgra]:
		if is_instance_valid(body) and not body.down:
			out.append(body)
	return out

func move_player(to: Vector2) -> void:
	var at := _walkable(to)
	if party != null:
		party.move_all(at)
	else:
		player.global_position = at
	player.velocity = Vector2.ZERO
	GameState.remember_player_position(at)
	_children_to(at)
	refresh_camera()
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func capture_player_position() -> void:
	GameState.remember_player_position(player.global_position)

func attack_as(actor: CharacterBody2D) -> void:
	if _busy:
		return
	if party != null and party.attack_as(actor):
		return
	super.attack_as(actor)

func drive_player_body(body: Player, delta: float) -> bool:
	if _busy:
		return true
	return party != null and party.drive_player_body(body, delta)

func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	if party != null and player != null and not player.ui_is_open() and not get_tree().paused:
		if party.handle_input(event):
			get_viewport().set_input_as_handled()
			var ui := _ui()
			if ui != null:
				ui.refresh_location()
			return
	super._unhandled_input(event)

# ---------- loading ----------

func _checkpoint() -> String:
	if has_flag("escaped"):
		return "airlock_west"
	if has_flag("dvornik_dead"):
		return "breach_safe"
	if has_flag("sokoli_fled"):
		return "cp_square"
	if has_flag("out"):
		return "cp_scrapyard"
	if has_flag("bombard"):
		return "hulk_kids"
	return "arrival"

func _safe_loaded_position(saved: Vector2) -> Vector2:
	if has_flag("bombard"):
		return marker(_checkpoint())
	if saved.is_finite() and area(saved) != "" and tiled_loader.is_walkable_position(saved):
		return saved
	return marker("arrival")

func apply_loaded_state() -> void:
	_busy = false
	_plugging = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.global_position = _safe_loaded_position(GameState.player_position)
	player.velocity = Vector2.ZERO
	GameState.player_position = player.global_position
	player.respawn_position = marker(_checkpoint()) if has_flag("bombard") else marker("respawn")
	_sync_party()
	_camera_on(player)
	_sync_story()
	discover_at(player.global_position)
	fog.rebuild()
	refresh_camera()
	if has_flag("escaped"):
		return
	if has_flag("bombard"):
		_resume_stage.call_deferred()
	elif not has_flag("arrived"):
		arrival_scene.call_deferred()

func _on_player_respawned() -> void:
	super._on_player_respawned()
	_sync_party()
	if has_flag("bombard"):
		move_player(marker(_checkpoint()))
		_reset_stage()
	refresh_camera()

## Puts people, ships, children, blockers and lights where the story has them.
func _sync_story() -> void:
	var bombard := has_flag("bombard")
	var docked := has_flag("republic_docked")
	_show(veki, not has_flag("escaped"), marker("veki_post"))
	_show(people["stall"], not bombard, marker("market_stall") + Vector2(0, -14))
	for id: String in SOKOLI:
		_show(people["sokol_" + id], not has_flag("found"), marker("sokol_" + id))
	_show(people["misko"], docked and not bombard, marker("misko_post"))
	_show(people["dvornik"], docked and not bombard, marker("dvornik_post"))
	for key: String in people:
		if key.begins_with("docker_"):
			_show(people[key], not bombard, marker(key))
	sokoli_ship.visible = not has_flag("sokoli_fled")
	republic_ship.visible = docked and not has_flag("escaped")
	var broken: Array = []
	for cam: DockCamera in cameras:
		if has_flag("cam_broken_" + cam.camera_id):
			broken.append(cam.camera_id)
	for cam: DockCamera in cameras:
		cam.restore(broken)
	light.color = ALARM if bombard else Color.WHITE
	for name: String in ["quay_east", "scrap_lane", "north_alley", "south_alley"]:
		_set_blocker(name, _blocker_due(name))
	_restore_ruins()
	_sync_spots()
	_sync_children()

func _show(who: Node2D, on: bool, at: Vector2) -> void:
	who.visible = on
	if on:
		who.global_position = _walkable(at)
		who.z_index = 100 + int(who.global_position.y)
		if not who.is_in_group("interactable"):
			who.add_to_group("interactable")
	elif who.is_in_group("interactable"):
		who.remove_from_group("interactable")

func _sync_spots() -> void:
	for id: String in spots:
		var on := true
		match id:
			"breach_plug": on = has_flag("dvornik_dead") and not has_flag("escaped")
			"hulk_kids": on = has_flag("hulk_entered") and not has_flag("out")
			"crane_top": on = has_flag("bombard") or has_flag("crane_up")
			"lasta_ramp": on = not has_flag("bombard") or has_flag("escaped")
		var spot: Node2D = spots[id]
		spot.visible = on
		if on and not spot.is_in_group("interactable"):
			spot.add_to_group("interactable")
		elif not on and spot.is_in_group("interactable"):
			spot.remove_from_group("interactable")

## Which falling wreckage blocks which way, by stage: the scrap lane closes
## behind the party once it is on the quay, the quay east of it from the start
## of the bombardment, the alleys when the square fight starts.
func _blocker_due(name: String) -> bool:
	match name:
		"quay_east": return has_flag("bombard")
		"scrap_lane": return has_flag("sokoli_fled")
		"north_alley", "south_alley": return has_flag("dvornik_met")
	return false

func _set_blocker(name: String, on: bool) -> void:
	if not blockers.has(name):
		return
	var group := "krpa_block_" + name
	if on and not _blocker_art.has(name):
		var cells: Array[Vector2i] = []
		for c: Array in blockers[name]["cells"]:
			cells.append(Vector2i(c[0], c[1]))
		tiled_loader.add_runtime_group(group, cells)
		_blocker_art[name] = _wreckage(blockers[name]["art"])
	elif not on and _blocker_art.has(name):
		tiled_loader.remove_runtime_group(group)
		(_blocker_art[name] as Node2D).queue_free()
		_blocker_art.erase(name)

## A toppled container lying across a way, with a little smoke over it.
func _wreckage(box: Array) -> Node2D:
	var root := Node2D.new()
	var rect := Rect2(box[0], box[1], box[2], box[3])
	root.position = rect.position
	root.z_index = 100 + int(rect.end.y)
	var body := Polygon2D.new()
	var w := rect.size.x
	var h := rect.size.y
	body.polygon = PackedVector2Array([Vector2(0, h * 0.25), Vector2(w * 0.9, 0), Vector2(w, h * 0.7), Vector2(w * 0.1, h)])
	body.color = Color("465676")
	root.add_child(body)
	for k in 6:
		var rib := Line2D.new()
		var x := w * (0.12 + k * 0.14)
		rib.points = PackedVector2Array([Vector2(x, h * 0.22 - k * 0.6), Vector2(x + w * 0.03, h * 0.95 - k * 0.5)])
		rib.width = 1.0
		rib.default_color = Color("2e3a52")
		root.add_child(rib)
	var rust := Polygon2D.new()
	rust.polygon = PackedVector2Array([Vector2(w * 0.4, h * 0.3), Vector2(w * 0.55, h * 0.25), Vector2(w * 0.58, h * 0.6), Vector2(w * 0.42, h * 0.65)])
	rust.color = Color("964a32")
	root.add_child(rust)
	add_child(root)
	return root

# ---------- talking ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI if is_inside_tree() else null

func _focus_for(speaker: String) -> Node2D:
	match speaker:
		"MC": return player
		"Opto": return party_opto
		"Olgra": return party_olgra
		"Veki": return veki
	for key: String in people:
		var npc: StationStaff = people[key]
		if npc.visible and npc.display_name == speaker:
			return npc
	for id: String in foes:
		if is_instance_valid(foes[id]) and SOKOLI_NAMES.get(id, id.capitalize()) == speaker:
			return foes[id]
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

func arrival_scene() -> void:
	if not is_inside_tree() or scene_playing():
		return
	_scene([["", "Krpa: a rock, a dome patched with whatever was cheap, and a dock under it. Containers stacked three high for houses, old hulls for the bar and the bunks, one crooked quay."],
		["", "The Sokoli ship is already at the north berth. The east berth, where a big ship would dock, is empty."],
		["Veki", "This is as cheap as berths get. I'm staying with the Lasta and keeping her warm. Bring them here."],
		["Olgra", "The Sokoli won't keep thirty children in that ship. They're somewhere on the dock. If someone talks about them, I'll hear it."],
		["Opto", "And the Sokoli?"],
		["Olgra", "They're waiting to be paid. They won't start anything before the gold comes. Neither should we."]],
		func() -> void: set_flag("arrived"))

func talk_to_veki() -> void:
	if has_flag("escaped"):
		_scene([["Veki", "Everyone's aboard. I'm not landing on that rock again."],
			["Veki", "Phoenix, then. The kids have been asking for beds since we took off."]], func() -> void:
			story_travel_requested.emit("phoenix"))
	elif has_flag("bombard"):
		_tell("Veki", "Get them here! I can't hold this berth much longer!")
	else:
		_tell("Veki", "Engine's warm. Find them, bring them, and we're gone.")

func talk_to_opto() -> void:
	if has_flag("bombard"):
		_tell("Opto", "Keep moving. If the dome goes, I'll hold it.")
	elif has_flag("hulk_known"):
		_tell("Opto", "Thirty kids in a wreck. And people here walk past it every day.")
	else:
		_tell("Opto", "Everyone here looks away. That's how you hide thirty children: somewhere nobody looks.")

func talk_to_olgra() -> void:
	if has_flag("bombard"):
		_tell("Olgra", "Stay out of the cameras' sight. She shoots where they look.")
		return
	_tell("Olgra", "Take me near people who talk. The bar. The market. The wrecks.")

func talk_to_sokol(id: String) -> void:
	match id:
		"flasta":
			_scene([["Flasta", "(She doesn't put down her glass.) Julius's killer, on my holiday. Sit somewhere else."],
				["MC", "Where are the children?"],
				["Flasta", "Sold. Not your business anymore. Go and drink something."]])
		"pjeskers":
			_scene([["Pjeskers", "(He is haggling over a sack of oats.) Sweetheart, I'm shopping. You lost the auction. Go home."]])
		"cena":
			_scene([["Cena", "(A voice right behind you.) Turn around and walk back to your little ship."]])

# ---------- clues and places ----------

func use_spot(id: String) -> void:
	if _busy or ship_battle_open() or scene_playing():
		return
	if LOOKS.has(id):
		_tell("", LOOKS[id])
		return
	match id:
		"lasta_ramp":
			if has_flag("escaped"):
				talk_to_veki()
			else:
				_tell("Veki", "Not without the children.")
		"market_stall":
			if has_flag("bombard"):
				return
			_scene([["Stall keeper", "Oats, salt, dried fish. Buying?"],
				["MC", "Who buys oats here?"],
				["Stall keeper", "Funny you ask. Someone's had me cook thirty small bowls of porridge every morning this week. Small bowls. My boy carries them over to the scrapyard and leaves them by the crane."],
				["Opto", "Thirty small bowls."]], func() -> void: _clue("clue_stall"))
		"bar_listen":
			if controlled_actor().global_position.distance_to(marker("bar_listen")) > 60.0 and party_olgra.global_position.distance_to(marker("bar_listen")) > 60.0:
				_tell("Olgra", "Get me next to the bar wall.")
				return
			_scene([["Flasta, through the wall", "...and when the gold's in the hold, we walk them out of the third hull and onto the quay. Nobody carries anyone. I'm not carrying anyone."],
				["Pjeskers, through the wall", "The one with the planks on the windows. I know, sweetheart. I nailed the planks."],
				["Olgra", "Flasta and Pjeskers. The third hull, the one with boarded windows. The scrapyard."]], func() -> void: _clue("clue_bar"))
		"hulk_listen":
			if party_olgra.global_position.distance_to(marker("hulk_listen")) > 70.0:
				_tell("Olgra", "Bring me closer. If anyone is inside, I need to be right by the hull.")
				return
			_scene([["Child, through the hull", "...he said in the morning. He said the morning."],
				["Child, through the hull", "Shut up. They'll hear."],
				["Olgra", "Children. In this one. Lots of them."]], func() -> void:
				set_flag("clue_children")
				_know_hulk())
		"hulk_door":
			if not has_flag("hulk_known"):
				_tell("", "A cargo door with a new chain and a new padlock. On a wreck nobody uses.")
				set_flag("clue_door")
				return
			_scene([["", "The chain is new and thick. Olgra snaps the padlock with her hands and pulls the door open."],
				["Olgra", "Quietly. Whoever's guarding them heard that."]], func() -> void: _enter_hulk(marker("hulk_cargo")))
		"crane_climb":
			_scene([["", "You climb the crane's leg and walk out along its beam over the scrapyard."]], func() -> void:
				set_flag("crane_up")
				_sync_spots()
				move_player(marker("crane_top")))
		"crane_top":
			if has_flag("bombard"):
				return
			if has_flag("hulk_known"):
				_scene([["", "From the end of the beam you drop onto the roof of the third wreck, beside a hatch."]], func() -> void: move_player(marker("hulk_roof")))
			else:
				_scene([["", "From up here you see the whole scrapyard: three dead hulls, alike as eggs. The middle one's portholes are boarded with new planks."]], func() -> void:
					set_flag("clue_planks")
					move_player(marker("crane_climb")))
		"hulk_roof":
			if has_flag("bombard"):
				_crane_down()
			else:
				_enter_hulk(marker("hulk_hatch_at"))
		"hulk_hatch":
			if has_flag("bombard"):
				_crane_down()
			else:
				move_player(marker("hulk_roof"))
		"hulk_cargo":
			if has_flag("bombard"):
				_tell("Olgra", "Jammed. The whole hull twisted when it hit. The hatch!")
			else:
				move_player(marker("hulk_door"))
		"hulk_kids":
			_talk_children()
		"cab_door":
			move_player(marker("cab_exit_at"))
		"cab_exit":
			move_player(marker("cab_door_at"))
		"rent_book":
			_scene([["", "The owner's rent book. Most lines are bunks and stalls, a few coins a week. One line is in gold: WRECK 3 (planks) — F. — one week — paid."],
				["Opto", "F. Flasta."]], func() -> void: _clue("clue_rent"))
		"monitor":
			_scene([["", "A wall of little screens, one for each dock camera: the quay, the square, the scrapyard, the alleys. A card is taped under them: REMOTE ACCESS GRANTED — EAST BERTH."],
				["Olgra", "Somebody on the east berth will see everything these see. The east berth is where the Republic docks."]], func() -> void: _clue("clue_monitor"))
		"breach_plug":
			hold_breach()

func _clue(id: String) -> void:
	set_flag(id)
	if clue_count() >= 2:
		_know_hulk()
	else:
		GameState.notify("Clue found. %d so far." % clue_count())

func _know_hulk() -> void:
	if has_flag("hulk_known"):
		return
	set_flag("hulk_known")
	_scene([["Olgra", "That's enough. The scrapyard, the third wreck. Ways in: the cargo door, or the crane to its roof."]])
	GameState.notify(story_status_text())

func _enter_hulk(at: Vector2) -> void:
	set_flag("hulk_entered")
	move_player(at)
	_sync_spots()
	_sync_children()
	_spawn_guards()

func _spawn_guards() -> void:
	for id: String in ["guard_0", "guard_1"]:
		var stable := GUARD_PREFIX + id
		if GameState.defeated_persistent_enemies.has(stable) or guards.has(id):
			continue
		var guard := Enemy.new()
		guard.configure("bandit_sword", "res://assets/art/bandit.png", marker("hulk_" + id), stable)
		guard.max_health = 140
		guard.health = guard.max_health
		guard.definition["max_health"] = guard.max_health
		guard.definition["name"] = "Sokoli hired guard"
		guard.definition["damage"] = 16
		guard.guard_radius = 160.0
		actors_root.add_child(guard)
		guard.defeated.connect(func(pid: String) -> void:
			if not GameState.defeated_persistent_enemies.has(pid):
				GameState.defeated_persistent_enemies.append(pid))
		guards[id] = guard

func guards_clear() -> bool:
	for guard: Variant in guards.values():
		if is_instance_valid(guard) and (guard as Enemy).health > 0:
			return false
	return true

func _talk_children() -> void:
	if not guards_clear():
		_tell("Olgra", "The guards first.")
		return
	if has_flag("found"):
		_tell("Child", "Are we going now?")
		return
	_scene([["", "Twenty-four children sit on blankets in rows between the ribs of the hull. Grey smocks with KY on the chest. Bowls stacked by a bucket."],
		["Child", "Are you the buyers?"],
		["Opto", "No. We're taking you away from the buyers."],
		["Child", "The lady with the spear is the buyer. Flasta said she pays a million for each of us."],
		["Olgra", "(She lifts her hand. Everyone goes quiet.) ...A ship has docked on the east berth. Big engines. I can hear its radio."],
		["Sevina, heard by Olgra", "Miško, carry the gold over and get the receipt. Once it's in their hold, we pull out and the dock goes. All of it."],
		["Miško, heard by Olgra", "All of it, Istrator? The Sokoli, the dockers—"],
		["Sevina, heard by Olgra", "Hackers, children, and people who rent rooms to hackers. All of it. And Dvornik stays."],
		["Olgra", "She's going to shell the dock. With everyone in it."],
		["MC", "Then we move now."]], func() -> void:
		set_flag("found")
		set_flag("republic_docked")
		_start_bombardment())

# ---------- the bombardment ----------

func _start_bombardment() -> void:
	set_flag("bombard")
	_first_salvo()
	shake_camera(1.2, 7.0)
	screen_flash(Color(1.0, 0.55, 0.3), 0.6, 0.05)
	_sync_story()
	fog.rebuild()
	player.respawn_position = marker(_checkpoint())
	capture_player_position()
	GameState.save_game()
	_scene([["", "The first shell hits the scrapyard. The Hulk lurches and tilts; blankets and bowls slide down the floor. Somewhere outside, a container stack falls across the quay."],
		["Sevina, loudspeaker", "Attention, Krpa. This dock has rented rooms to hackers. The Republic is closing it. Thank you for your business."],
		["Olgra", "The cargo door's jammed! Up through the hatch, and down the crane!"],
		["Opto", "Everyone stay close behind us. Hold hands. Don't stop."]], func() -> void: _resume_stage())

## Starts whatever the current stage of the escape needs: the barrage, the foes, the breach.
func _resume_stage() -> void:
	if not is_inside_tree() or has_flag("escaped"):
		return
	_sync_story()
	if has_flag("dvornik_dead"):
		_barrage(3)
		_breach_stage()
	elif has_flag("sokoli_fled"):
		_barrage(2)
	elif has_flag("out"):
		_barrage(1)
	else:
		_barrage(1)

## On a respawn during the escape: the foes of the current stage come back
## at full health and the stage begins again from its checkpoint.
func _reset_stage() -> void:
	for id: String in foes:
		if is_instance_valid(foes[id]):
			(foes[id] as Node).queue_free()
	foes.clear()
	_busy = false
	_plugging = false
	if breach != null:
		breach.set_holding(false)
		breach.unplug()
	_sync_story()
	_resume_stage()

func _crane_down() -> void:
	if has_flag("out"):
		move_player(marker("cp_hulk"))
		return
	_scene([["", "Up through the hatch, along the crane's beam with a child under each arm and the rest climbing behind, and down its leg into the scrapyard."]], func() -> void:
		set_flag("out")
		_children_follow()
		move_player(marker("cp_hulk"))
		player.respawn_position = marker(_checkpoint())
		capture_player_position()
		GameState.save_game())

func _on_struck(at: Vector2) -> void:
	_record_ruins(ruins.hit(at, 14.0))

func _record_ruins(changed: Array[int]) -> void:
	for i in changed:
		set_flag("ruin_%d" % i if ruins.level(i) == 1 else "ruin_%d_down" % i)

func _restore_ruins() -> void:
	var levels := {}
	for i: int in ruins.buildings:
		if has_flag("ruin_%d_down" % i):
			levels[i] = 2
		elif has_flag("ruin_%d" % i):
			levels[i] = 1
	ruins.restore(levels)

## The first shells: a handful of houses burning and a few down at once.
func _first_salvo() -> void:
	var ids := ruins.buildings.keys()
	ids.shuffle()
	var changed: Array[int] = []
	for k in mini(ids.size(), FIRST_SALVO_BURN + FIRST_SALVO_FALL):
		var i: int = ids[k]
		changed.append_array(ruins.hit(ruins.foot(i), 2.0))
		if k < FIRST_SALVO_FALL:
			changed.append_array(ruins.hit(ruins.foot(i), 2.0))
	_record_ruins(changed)

func _escape_stage() -> int:
	if not has_flag("sokoli_fled"):
		return 1
	return 2 if not has_flag("dvornik_dead") else 3

## Shells landing all over the screen, not aimed at the party.
func _ambient_shells(delta: float) -> void:
	_ambient_wait -= delta
	if _ambient_wait > 0.0:
		return
	_ambient_wait = randf_range(AMBIENT_EVERY.x, AMBIENT_EVERY.y) / float(_escape_stage())
	if _camera == null:
		return
	var view := Rect2(_camera.get_screen_center_position() - get_viewport_rect().size / 2.0, get_viewport_rect().size).grow(-16.0)
	var me := controlled_actor().global_position
	var at := Vector2.INF
	if randf() < AMBIENT_AT_BUILDING:
		var standing := ruins.standing_in(view)
		standing.shuffle()
		for i in standing:
			if ruins.foot(i).distance_to(me) >= AMBIENT_CLEAR:
				at = ruins.foot(i)
				break
	for attempt in 6:
		if at.is_finite():
			break
		var p := Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y))
		if p.distance_to(me) >= AMBIENT_CLEAR and OUTSIDE_RECT.has_point(p):
			at = p
	if at.is_finite():
		barrage.fire_shell(at, randf_range(0.9, 1.4))

## Sevina shells harder at each stage of the escape: 1 in the scrapyard, 2 on
## the quay and in the square, 3 at the breach.
func _barrage(stage: int) -> void:
	barrage.set_intensity(float(stage) * 1.4)
	barrage.start()

## Stage b: the Sokoli come for the children in the scrapyard.
func _sokoli_ambush() -> void:
	if has_flag("sokoli_met") and not foes.is_empty():
		return
	set_flag("sokoli_met")
	_busy = true
	_children_hold(marker("cp_hulk"))
	_scene([["Flasta", "(She comes round a wreck with her sword out, Pjeskers and Cena behind her.) There they are. Our million a head, walking about on their own."],
		["Pjeskers", "The Republic paid half and then shot at us, sweetheart. That makes it a bad customer. We'll find a better one."],
		["Flasta", "Hand them over and run for your little ship. Or don't, and I'll take them off your body."],
		["MC", "They're not yours to sell."],
		["Flasta", "Everything is mine to sell. Sokoli! Take the brats to our ship!"]], func() -> void:
		_busy = false
		for id: String in SOKOLI:
			var foe: Node2D = KrpaFoes.sokol(id, self, _walkable(marker("ambush_" + id)), GUARD_PREFIX + "ambush_" + id)
			actors_root.add_child(foe)
			foe.escaped.connect(_on_sokol_escaped.bind(id))
			foes[id] = foe)

func _on_sokol_escaped(id: String) -> void:
	var foe: Node2D = foes.get(id)
	if is_instance_valid(foe):
		var tween := foe.create_tween()
		tween.tween_property(foe, "modulate:a", 0.0, 0.8)
		tween.tween_callback(foe.queue_free)
	foes.erase(id)
	if foes.is_empty():
		_sokoli_gone()

func _sokoli_gone() -> void:
	_scene([["Flasta", "(Bleeding, backing off.) Keep them, then! Keep them and burn with them!"],
		["", "The Sokoli run for the north berth. A minute later their ship lifts off through the shelling, a spark climbing away from the dome."],
		["Olgra", "Let them go. The children, now. The quay, west."]], func() -> void:
		set_flag("sokoli_fled")
		_take_off(sokoli_ship)
		_children_follow()
		player.respawn_position = marker(_checkpoint())
		_sync_story()
		_barrage(2)
		capture_player_position()
		GameState.save_game())

func _take_off(ship: Sprite2D) -> void:
	ship.visible = true
	var tween := create_tween()
	tween.tween_property(ship, "position", ship.position - Vector2(0, 280), 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(ship, "modulate:a", 0.0, 2.2)
	tween.tween_callback(func() -> void: ship.visible = false)

## Stage c: Dvornik in the market square.
func _dvornik_stage() -> void:
	if foes.has("dvornik"):
		return
	set_flag("dvornik_met")
	_sync_story()
	_busy = true
	barrage.stop()
	_children_hold(marker("cp_square"))
	_scene([["", "Dvornik stands alone in the middle of the market square in his plain coat, among overturned stalls. The gold chest is open at his feet, empty."],
		["Sevina, radio", "Dvornik. You lost your armour to a child. You lost our ship's crossing to the Sokoli. You are not coming aboard."],
		["Dvornik", "(Into the radio.) Istrator. I served—"],
		["Sevina, radio", "Then serve. The ones who killed Julius are walking toward you with the Republic's children. Die well, and the Republic forgets the rest."],
		["Dvornik", "(He lowers the radio and looks at you. His hands are shaking. He wipes them on his coat.) ...You heard her."],
		["MC", "She's going to shell you too. Come with us."],
		["Dvornik", "With you? (He laughs.) I'd rather die clean. Come on, then. For the Republic."]], func() -> void:
		_busy = false
		_barrage(2)
		var foe: Node2D = KrpaFoes.dvornik(self, _walkable(marker("dvornik_fight")), "story_krpa_dvornik")
		actors_root.add_child(foe)
		foe.defeated.connect(func(_pid: String) -> void: _dvornik_down())
		foes["dvornik"] = foe)

func _dvornik_down() -> void:
	var body: Node2D = foes.get("dvornik")
	foes.erase("dvornik")
	barrage.stop()
	Dvornik.clear_effects(actors_root)
	_scene([["Dvornik", "(On his knees in the dirt of the square. He tries to brush it off his coat and can't.) ...Dirty. It's all dirty."],
		["Dvornik", "Tell her I stood. Tell her I didn't run."],
		["", "A shell whistles down. Olgra pulls the MC back by the collar. When the smoke clears, Dvornik is gone, and the empty gold chest with him."],
		["Opto", "She did that. Her own man."],
		["Olgra", "West. Now."]], func() -> void:
		if is_instance_valid(body):
			body.queue_free()
		set_flag("dvornik_dead")
		_children_follow()
		player.respawn_position = marker(_checkpoint())
		capture_player_position()
		GameState.save_game()
		_sync_story()
		_barrage(3))

## Stage d: the dome tears beside the west end of the quay.
func _breach_stage() -> void:
	if has_flag("breach_open"):
		breach.set_active(true)
		return
	set_flag("breach_open")
	_busy = true
	barrage.stop()
	shake_camera(1.0, 8.0)
	screen_flash(Color.WHITE, 0.5, 0.05)
	_scene([["", "A shell hits the dome wall beside the west airlock. The wall tears open. The air of Krpa starts pouring out through the hole, and everything loose on the quay starts sliding toward it."],
		["Olgra", "Hold on to something! Children, down, hold the ground!"],
		["Opto", "I can close it. My shield. I can hold it shut while you get them past."],
		["MC", "Can you hold it long enough?"],
		["Opto", "I'll hold it as long as I have to."]], func() -> void:
		_busy = false
		breach.set_active(true)
		_children_hold(marker("breach_safe"))
		_barrage(3)
		GameState.notify("Use the spot \"Opto: hold the breach\" and Opto holds the hole shut. Then lead the children through the west airlock."))

func hold_breach() -> void:
	if not has_flag("dvornik_dead") or _plugging:
		return
	if _plug_cooldown > 0.0:
		_tell("Opto", "Give me a moment. My hands are still shaking.")
		return
	if controlled_actor() == party_opto:
		party.select(0)
	_plugging = true
	party_opto.global_position = _walkable(marker("breach_plug"))
	party_opto.velocity = Vector2.ZERO
	breach.plug(party_opto)
	breach.set_holding(true)
	party_opto.hold_at(party_opto.global_position, "hold")
	_children_follow()
	if not has_flag("offer"):
		set_flag("offer")
		_scene([["Sevina, loudspeaker", "...Well. Look at that. A gold shield across a hole in a dome."],
			["Sevina, loudspeaker", "I've seen that shield before. At the Capital, the night it fell. It belonged to Senator Kristof. Kristof had a son."],
			["Sevina, loudspeaker", "Senator's son. Come aboard, and the shelling stops. The children walk free. You'll have a seat where your father sat. You have my word."],
			["Opto", "(Through his teeth, holding the shield.) Your word. You left your own man in the square."],
			["Olgra", "Don't answer her. She's lying about the children. She'd kill them on the ramp."],
			["Opto", "I know. (Louder, for the loudspeakers.) No."],
			["Sevina, loudspeaker", "Pity. Then I'll come and collect you myself, another day."]])

func _on_plug_broken() -> void:
	_plugging = false
	breach.set_holding(false)
	breach.unplug()
	_plug_cooldown = 3.0
	party_opto.global_position = marker("breach_safe")
	party_opto.set_order("follow")
	GameState.notify("Opto's shield gives way and he staggers back. Use the spot again to send him back to the hole.")

func _on_child_lost(child: Node2D) -> void:
	if not children.has(child):
		return
	child.visible = false
	child.remove_from_group("krpa_children")
	set_flag("lost_%d" % children.find(child))
	GameState.notify("A child is pulled through the breach.")

func lost_count() -> int:
	var count := 0
	for i in CHILDREN:
		if has_flag("lost_%d" % i):
			count += 1
	return count

func _check_airlock() -> void:
	if not has_flag("dvornik_dead") or has_flag("escaped") or _busy:
		return
	var gate := marker("airlock_west")
	if player.global_position.distance_to(gate) > AIRLOCK_RADIUS:
		return
	for child in _living_children():
		if child.global_position.distance_to(gate) > AIRLOCK_RADIUS * 2.0:
			return
	_escape_scene()

func _escape_scene() -> void:
	_busy = true
	barrage.stop()
	var saved := CHILDREN - lost_count()
	_scene([["", "Through the west airlock, down the tube, up the Lasta's ramp. Olgra counts them in by touch: %d." % saved],
		["Opto", "(He lets go last. The shield cracks like ice and the hole opens behind him as the airlock door shuts.) Go! Go!"],
		["Veki", "Hold on to anything!"],
		["", "The Lasta tears off the berth. Below, Krpa's dome folds in on itself, and the Republic ship turns its guns toward the empty sky where the Lasta was a moment ago."],
		["Olgra", "She knows who you are now, Opto. She'll tell the Republic."],
		["Opto", "Let her."]], func() -> void:
		set_flag("escaped")
		breach.set_active(false)
		_busy = false
		_sync_story()
		capture_player_position()
		GameState.save_game())

# ---------- children ----------

func _living_children() -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	for i in children.size():
		if not has_flag("lost_%d" % i) and children[i].visible:
			out.append(children[i])
	return out

var _children_mode := "hidden"
var _children_hold_at := Vector2.ZERO

func _sync_children() -> void:
	for i in children.size():
		children[i].visible = has_flag("hulk_entered") and not has_flag("lost_%d" % i) and not has_flag("escaped")
		if not has_flag("lost_%d" % i):
			children[i].add_to_group("krpa_children")
	if not has_flag("hulk_entered") or has_flag("escaped"):
		_children_mode = "hidden"
	elif not has_flag("found"):
		_children_hold(marker("hulk_kids"))
	elif not has_flag("out"):
		_children_hold(marker("hulk_kids"))
	else:
		_children_follow()
		_children_to(player.global_position)
	if breach != null:
		for child in _living_children():
			breach.register_child(child)

func _children_hold(at: Vector2) -> void:
	_children_mode = "hold"
	_children_hold_at = at
	var seated := at == marker("hulk_kids")
	for i in children.size():
		var child := children[i]
		var seat := "hulk_kid_%02d" % i
		if seated and markers.has(seat):
			child.global_position = marker(seat)
		else:
			child.global_position = _walkable(at + Vector2((i % 6) * 12 - 30, (i / 6) * 12 - 18))
		child.z_index = 100 + int(child.global_position.y)
	child_paths.clear()

func _children_follow() -> void:
	_children_mode = "follow"
	_child_repath = 0.0

## Puts the children in a bunch around `at` (after a link or a respawn).
func _children_to(at: Vector2) -> void:
	if _children_mode != "follow":
		return
	for i in children.size():
		children[i].global_position = _walkable(at + Vector2((i % 6) * 10 - 25, 16 + (i / 6) * 10))
	child_paths.clear()

func _move_children(delta: float) -> void:
	if _children_mode != "follow":
		return
	var leader := player as Node2D
	_child_repath -= delta
	var kids := _living_children()
	if _child_repath <= 0.0:
		_child_repath = 0.5
		for i in kids.size():
			var goal := _walkable(leader.global_position + Vector2((i % 6) * 10 - 25, 18 + (i / 6) * 10))
			child_paths[kids[i]] = tiled_loader.get_walk_path(kids[i].global_position, goal)
	for child in kids:
		var path: PackedVector2Array = child_paths.get(child, PackedVector2Array())
		if path.size() > 1:
			if child.global_position.distance_to(path[0]) < 4.0:
				path.remove_at(0)
			child.global_position = child.global_position.move_toward(path[0], CHILD_SPEED * delta)
			child_paths[child] = path
		child.z_index = 100 + int(child.global_position.y)

# ---------- every frame ----------

func _physics_process(delta: float) -> void:
	if player == null or party == null:
		return
	var id := area()
	if id != _camera_area:
		_camera_area = id
		refresh_camera()
		var ui := _ui()
		if ui != null:
			ui.refresh_location()
	if _plug_cooldown > 0.0:
		_plug_cooldown -= delta
	barrage.set_paused(_busy or scene_playing())
	if has_flag("bombard") and not has_flag("escaped"):
		_alarm_time += delta
		light.color = ALARM.lerp(Color(0.5, 0.36, 0.4), (sin(_alarm_time * 2.6) + 1.0) * 0.3)
	# No pull while a scene's text is up: nobody can move then.
	breach.set_physics_process(not (_busy or scene_playing()))
	if _busy or ship_battle_open() or scene_playing():
		return
	for body in party_bodies():
		discover_at(body.global_position)
	_move_children(delta)
	if not has_flag("bombard") or has_flag("escaped"):
		return
	var at := controlled_actor().global_position
	if has_flag("out") and not has_flag("sokoli_fled") and foes.is_empty() and at.distance_to(marker("cp_scrapyard")) < STAGE_RADIUS * 1.5:
		_sokoli_ambush()
	elif has_flag("sokoli_fled") and not has_flag("dvornik_dead") and not foes.has("dvornik") and at.distance_to(marker("square")) < STAGE_RADIUS * 1.5:
		_dvornik_stage()
	elif has_flag("dvornik_dead") and not has_flag("breach_open") and at.distance_to(marker("cp_breach")) < STAGE_RADIUS * 2.0:
		_breach_stage()
	_spear_walls(delta)
	_ambient_shells(delta)
	_check_airlock()

## Between the scrapyard and the breach, a row of spears comes up across the
## way ahead of the body the player is in, toward the next checkpoint. It
## blocks the walk grid while it stands, so the party waits or goes round.
func _spear_walls(delta: float) -> void:
	if not has_flag("out") or has_flag("breach_open") or not foes.is_empty():
		return
	_wall_wait -= delta
	if _wall_wait > 0.0:
		return
	_wall_wait = WALL_EVERY
	var at := controlled_actor().global_position
	var goal := marker("cp_breach")
	if not has_flag("sokoli_fled"):
		goal = marker("cp_scrapyard")
	elif not has_flag("dvornik_dead"):
		goal = marker("square")
	var path := tiled_loader.get_walk_path(at, goal)
	if path.size() < 2:
		return
	var ahead := at
	var walked := 0.0
	for i in range(1, path.size()):
		var step := path[i - 1].distance_to(path[i])
		if walked + step >= WALL_AHEAD:
			ahead = path[i - 1].lerp(path[i], (WALL_AHEAD - walked) / step)
			break
		walked += step
		ahead = path[i]
	var along := (ahead - at).normalized()
	if along == Vector2.ZERO:
		return
	var across := along.orthogonal() * WALL_HALF
	spears.wall(ahead - across, ahead + across, WALL_SECONDS)
