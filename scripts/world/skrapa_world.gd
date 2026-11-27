class_name SkrapaWorld
extends GameWorld

## Skrapa, the old KinderYouth school on a bare granite plateau by the sea.
## Built by tools/build_skrapa_world.py from the approved look (panel D of
## art/concepts/ky_school_concept.png, tools/create_ky_school_concept.py), with the
## art from tools/create_skrapa_art.py.
##
## Played as Veki, in her own body, the way Donat is played on Ledomat: the MC is
## not here. The player's own body stays hidden at Veki's feet with its collision
## off, and TravelParty.player_playable is off, so 1 does nothing and every key goes
## to Veki (a RaidSoldier that never fights, controlled).
##
## The school is empty. Julius's hackers kidnapped the children from here; the MC freed
## them on Krpa and brought them home to Phoenix, and nobody sent them back. Only four
## Breecian guards with spears are left. A palisade runs round the whole school and the
## gate in its east side is the only way in. From outside it looks closed and nothing
## more: everything that tells what the school was is in its rooms.
##
## Nobody fights. Each step is a flag with FLAG_PREFIX in
## GameState.defeated_persistent_enemies, so a save at any step loads there. It starts
## after the MC is jailed under the arena (PhoenixConfrontation.cutaway):
##  1. "arrived": Veki lands the Needle on the patch in sea fog. The fog over the school
##     thins as she walks up to the gate.
##  2. "told": at the gate Guard Ivo says there are no pupils any more and she should fly on.
##  3. Sneaking. Each guard stands at a post and turns his head to a timetable; a lit cone
##     on the ground shows where he looks. Seen for SPOT_SECONDS inside the palisade, Veki
##     is walked back to the gate politely (no damage, nothing lost). Guards she gets close
##     to unseen talk among themselves about the night the children were taken (TALKS).
##  4. "dorm_key": in the hall's assembly room (main door), the DORM key on the warden's board.
##     The dormitory door is padlocked until she has it.
##  5. "records_key": in the dormitory, the RECORDS key on the night warden's stool. The
##     records room (the hall's side door) is locked until she has it.
##  6. "letters_taken", "list_taken": in the records room, the children's unsent letters
##     (key item "ky_letters") on the desk and the closing order (key item
##     "ky_transfer_list") in the cabinet: the school is closed and the returned pupils go
##     to the new KinderYouth school on Phoenix, under the volcano, where Opto went.
##  7. "alarm": once she has both, the watchtower bell rings. She comes out of the side door
##     and the guards chase her to the Needle, a little slower than she runs. If one
##     catches her she starts the run again from the side door.
##  8. "escaped": she reaches the Needle and takes off. Three Breecian escorts are waiting in
##     space (NeedleEscape, ESCAPE_LINES); the battle opens when the take-off ends, and again
##     after a load until it is won. Losing it starts it again.
##  9. "flown": the three escorts are adrift and Veki flies on to Phoenix. The story goes back
##     to the MC in the cell (PhoenixEscape), also after a load.
## The drill store in the yard is open and optional. The look spots (LOOKS) tell, one or
## two lines each, how the school was run. One boy, Luka, the youngest son of the Lenovijan
## mother in the ghetto, runs through them: his name on a cell, in the punishment ledger,
## on a letter, and on the list of pupils who came home.

const MAP := "res://maps/skrapa.tmj"
## Radio lines for the escape (NeedleEscape); see ShipBattle.lines for the events.
const ESCAPE_LINES := {
	"start": [["Escort Leader", "Needle, Skrapa patrol. Turn round and land on the pad."],
		["Veki", "Three of them. They throw dynamite off their noses."],
		["Veki", "Nose cannons on Space. Q and E jump aside."]],
	"nose_open": [["Veki", "Got one in front. Fire!"]],
	"escort_down": [["Veki", "One less behind me."]],
	"hit": [["Escort Leader", "A hit! She's only a needle. Again!"]],
	"low": [["Veki", "Not much left in her. Get them off me."]],
	"won": [["Veki", "Sorry, boys. Some other day."]],
	"lost": [["Escort Leader", "She's breaking up! Push her down to the pad!"]],
}
const FLAG_PREFIX := "skrapa_"
const OUTSIDE_RECT := Rect2(0, 0, 1024, 704)
const ROOM_RECTS := {
	"records": Rect2(352, 1040, 320, 192),
	"dorm": Rect2(352, 1296, 320, 192),
	"hall": Rect2(688, 1040, 320, 192),
	"store": Rect2(688, 1296, 320, 192),
}
## Inside the palisade. Guards only stop Veki in here.
const COMPOUND_RECT := Rect2(88, 214, 576, 354)
const EDGE_Y := 214.0
const VEKI_HEALTH := 140
const VEKI_SPEED := 100.0
const GATE_RADIUS := 80.0
## The Needle sits on the landing patch, 149 x 49 pixels.
const NEEDLE_ART := "res://assets/art/phoenix/needle.png"
const NEEDLE_AT := Vector2(870, 626)
const GUARD_ART := "res://assets/art/phoenix/ky_guard.png"
const KEY_ART := "res://assets/art/skrapa/key.png"
## Where the keys hang: the DORM hook on the hall's key board, the night warden's stool.
const KEY_SPOTS := {"dorm_key": Vector2(924, 1186), "records_key": Vector2(594, 1447)}
const FOG_BANDS := 9
## The fog over the school: thick from the landing patch, gone within FOG_CLEAR of the gate.
const FOG_CLEAR := 40.0
const FOG_THICK := 220.0
const WALL_STEP_COST := 4.0

## Sneaking. A guard sees Veki when she is inside his cone (CONE_HALF_ANGLE to each side
## of where he faces, up to his reach) with nothing in between (SIGHT_BLOCKS). Being seen
## builds up suspicion by one per second and it wears off at SUSPICION_DECAY per second;
## at SPOT_SECONDS she is caught. After being walked back nobody sees her for RESTART_GRACE.
const CONE_HALF_ANGLE := 0.5
const CONE_RAYS := 10
const SPOT_SECONDS := 0.6
const SUSPICION_DECAY := 0.8
const RESTART_GRACE := 2.0
const EXIT_GRACE := 1.2
const TURN_SECONDS := 0.3
## The buildings, which block sight: the hall, the dormitory, the watchtower and the store.
const SIGHT_BLOCKS := [Rect2(236, 250, 260, 80), Rect2(496, 272, 150, 58), Rect2(127, 290, 31, 40), Rect2(156, 476, 130, 30)]

## The guards. Each stands at his post and turns his head: `looks` are the directions he
## faces in turn, `hold` the seconds he holds each, `start` how far into the timetable he is
## at load, `reach` how far his cone sees. `wake` is how many seconds into the chase he
## notices the alarm and starts to run.
## - Ivo, just inside the gate, watches the Needle out through the gate, then looks south
##   down the inside of the palisade, across the way in. Veki slips in while he watches the Needle.
## - The hall guard, on the front path, looks west, then east. The hall's main door is 56 px
##   east of him: in view while he looks east, behind him while he looks west.
## - The dormitory guard looks west along the front, then south into the yard. The dormitory
##   door is 40 px west of him: in view while he looks west, behind him while he looks south.
## - The tower guard looks east along the front, then south into the yard.
const GUARDS := [
	{"id": "ivo", "name": "Guard Ivo", "marker": "ivo_post", "looks": [Vector2.RIGHT, Vector2.DOWN], "hold": [2.8, 2.2], "start": 0.0, "reach": 100.0, "wake": 4.0},
	{"id": "hall_guard", "name": "Guard", "marker": "guard_2", "looks": [Vector2.LEFT, Vector2.RIGHT], "hold": [2.4, 2.4], "start": 0.0, "reach": 120.0, "wake": 0.0},
	{"id": "dorm_guard", "name": "Guard", "marker": "guard_3", "looks": [Vector2.LEFT, Vector2.DOWN], "hold": [2.4, 2.0], "start": 1.2, "reach": 90.0, "wake": 2.5},
	{"id": "tower_guard", "name": "Guard", "marker": "guard_4", "looks": [Vector2.RIGHT, Vector2.DOWN], "hold": [2.4, 1.8], "start": 0.0, "reach": 100.0, "wake": 0.0},
]

## What the guards say to each other when Veki comes within `radius` of `at` unseen, once
## each per visit: lines of [guard id, text], shown over the guard's head in turn.
const TALKS := [
	{"id": "west", "at": Vector2(236, 400), "radius": 80.0, "lines": [
		["tower_guard", "You hear it at night still? The little ones?"],
		["hall_guard", "Every night. They came over the north side on ropes. We were at the gate, looking the wrong way."],
		["tower_guard", "Our orders were to keep the children in. Nobody ever said to keep anyone out."],
		["hall_guard", "One of them bit the man who carried him. The small Lenovijan. Luka."]]},
	{"id": "east", "at": Vector2(604, 420), "radius": 64.0, "lines": [
		["dorm_guard", "Word from Phoenix. The children are home. Somebody went and got them back."],
		["ivo", "Home on Phoenix. Not back here."],
		["dorm_guard", "Can't say I blame them."]]},
]
const TALK_LINE_SECONDS := 3.4

## The chase: the guards run at CHASE_SPEED (Veki runs at VEKI_SPEED), catch her inside
## CATCH_RADIUS, and re-plan their way every CHASE_REPATH. Veki is at the Needle inside NEEDLE_REACH.
const CHASE_SPEED := 78.0
const CATCH_RADIUS := 10.0
const CHASE_REPATH := 0.4
const NEEDLE_REACH := 40.0

const SPOTS := {
	"hall_door": "Go into the hall",
	"records_door": "Go into the records room",
	"dorm_door": "Go into the dormitory",
	"shed_door": "Go into the drill store",
	"dorm_key": "The key board",
	"records_key": "The night warden's stool",
	"letters": "Look at the desk",
	"files": "Search the cabinets",
	"hall_in": "Go back outside",
	"records_in": "Go back outside",
	"dorm_in": "Go back outside",
	"shed_in": "Go back outside",
	"needle": "The Needle",
}
## Where each door spot leads: [room, marker inside], and each inside door: the marker outside.
const DOORS := {"hall_door": ["hall", "hall_in"], "records_door": ["records", "records_in"],
	"dorm_door": ["dorm", "dorm_in"], "shed_door": ["store", "shed_in"]}
const EXITS := {"hall_in": "hall_out", "records_in": "records_out", "dorm_in": "dorm_out", "shed_in": "shed_out"}
## Each look: what Veki sees, then (if any) her own line.
const LOOKS := {
	"look_slogans": ["Two banners in red paint across the back wall of the assembly room: BREECIA IS YOUR MOTHER, and OBEY AND BE STRONG. The paint is newer than the plaster. Somebody kept touching it up.", "Funny sort of mother. Mine never needed a banner."],
	"look_portrait": ["Between the banners, in a gilt frame, Gregorio: grey-bearded, a red sash across his coat. Four rows of little benches face him. The glass is polished, and there are no other pictures in the room.", "Every morning, I bet. Sit up straight and look at the man who took you from your mother."],
	"look_lesson": ["A chalkboard on an easel. WHO FEEDS YOU? BREECIA. Under it, in smaller chalk: WHO LOVES YOU? BREECIA. WHAT IS LENOVIJAN? A DIRTY WORD.", "That last one is for the children from the ghetto."],
	"look_struggle": ["A bench lies on its back with its legs in the air. Beside it a child's shoe, and a strip of grey blanket torn off at the hem. Two furrows run through the dust from the cells to the door, where heels dragged.", "This is where the hackers came in. The children did not go quietly. Good for them."],
	"dorm_luka": ["The last cell. Scratched into the plaster beside the cot, low down, where a small boy could reach lying in bed: LUKA. 9. MAMA. A row of tally marks, and a little house.", "(Quietly.) The mother's youngest. Luka. Nine, when he scratched it."],
	"look_drill": ["The marching orders, pinned on a board: 1 RISE. 2 DRILL. 3 EAT. 4 HUSH. In pencil below: NO TALKING AFTER LIGHTS. NO LENOVIJAN.", "That explains how quiet it is."],
	"look_targets": ["Round straw targets, bristling with arrows, all shot low down. Whoever shot them was short.", "(Pulling out an arrow.) A small draw. Practice for what, exactly?"],
	"look_racks": ["A rack of wooden practice spears with blunted tips, round shields beside it, and a rail of small grey jackets with the red phoenix badge sewn on every one. The smallest would fit a seven-year-old.", "A uniform for the child, a spear for the child. Nobody left room for the child."],
	"tower_door": ["The watchtower's door is bolted on the outside, with a padlock. At knee height the wood is scratched with names, each one crossed through, and rows of tally marks.", "That is not a lookout's door. It is a lock-up."],
	"look_ledger": ["A lectern with a big ledger open on it. PUNISHMENTS, in a clerk's neat hand: SPOKE LENOVIJAN, THREE DAYS IN THE QUIET ROOM. CRIED FOR MOTHER, TWO DAYS. Halfway down the page: LUKA, 9. ASKED WHERE HIS LETTERS WENT. FIVE DAYS.", "(Flipping back.) He asked where his letters went. They were in the next room the whole time."],
	"dorm_cots": ["Rows of narrow iron cots, each in its own cell with a barred front and a plank door. Every bolt is on the outside. A peephole in each door, a bucket by each cot.", "A dormitory with the bolts on the wrong side of the door."],
	"dorm_wall": ["A bare plaster wall scratched by many small hands. I WANT TO GO HOME, over and over in different sizes. Tally marks in fives, a house with a mother beside it, names with a line through each.", "(Quietly.) Two years of days, counted with a spoon handle, by the look of it."],
	"dorm_quiet": ["A heavy door with a hatch, two bolts and a padlock. The plate says QUIET ROOM. Behind the hatch there is bare stone, a wall scratched at a child's height, and no window.", "Nobody in there was allowed to be anything else."],
	"look_cliff": ["The north edge: a low band of grey rock, and past it the sea, with tall rock stacks standing in the water and fog drifting over it. There is no beach.", "Nobody would hear a thing from out here."],
	"look_sea": ["Fog on the sea, drifting east. The rock stacks stand in it like dark teeth.", ""],
}

var markers: Dictionary = {}
var party: TravelParty
var veki: RaidSoldier
var needle: Sprite2D
var letters_pile: Sprite2D
var fog: Fog
var guards: Array[SkrapaGuard] = []
var spots: Dictionary = {}
var times_caught := 0
var suspicion := 0.0
var chasing := false
var chase_time := 0.0
var _camera_area := ""
var _time := 0.0
var _greeting := false
var _grace := 0.0
var _alarm_label: Label
var _speaking: SkrapaGuard
var _taking_off := false
var keys: Dictionary = {}
var room_mask: RoomMask
## Talks heard this visit (TALKS ids), the lines still to show, and the time left on the current one.
var talks_heard: Array[String] = []
var _talk_queue: Array = []
var _talk_left := 0.0

class SkrapaSpot extends Node2D:
	signal used(id: String)
	var id := ""
	var text := ""
	func _ready() -> void:
		add_to_group("interactable")
	func get_interaction_text() -> String:
		return text
	func interact(_actor: Node) -> void:
		used.emit(id)

## A school guard with a spear. At his post he turns his head to a timetable, with a lit
## cone on the ground where he looks; in the chase he runs after Veki.
class SkrapaGuard extends StationStaff:
	var post := Vector2.ZERO
	var looks: Array = []
	var holds: Array = []
	var reach := 100.0
	var wake := 0.0
	var facing := Vector2.DOWN
	var cone: Polygon2D
	var path := PackedVector2Array()
	var repath := 0.0
	var _clock := 0.0
	var _start := 0.0

	func setup(settings: Dictionary, at: Vector2) -> void:
		post = at
		looks = settings["looks"]
		holds = settings["hold"]
		reach = float(settings["reach"])
		wake = float(settings["wake"])
		_start = float(settings["start"])
		cone = Polygon2D.new()
		cone.name = "Cone"
		cone.color = Color(1.0, 0.92, 0.55, 0.22)
		cone.z_index = 55
		back_to_post()

	func back_to_post() -> void:
		global_position = post
		_clock = _start
		facing = facing_at(_clock)
		path = PackedVector2Array()
		repath = 0.0
		_flip()

	func cycle_seconds() -> float:
		var total := 0.0
		for hold: float in holds:
			total += hold
		return total + TURN_SECONDS * looks.size()

	## Where he faces `seconds` into his timetable.
	func facing_at(seconds: float) -> Vector2:
		var t := fmod(seconds, cycle_seconds())
		for i in looks.size():
			var from: Vector2 = Vector2(looks[i]).normalized()
			if t < float(holds[i]):
				return from
			t -= float(holds[i])
			if t < TURN_SECONDS:
				var to: Vector2 = Vector2(looks[(i + 1) % looks.size()]).normalized()
				return from.rotated(from.angle_to(to) * t / TURN_SECONDS)
			t -= TURN_SECONDS
		return Vector2(looks[0]).normalized()

	func step_post(delta: float) -> void:
		_clock += delta
		facing = facing_at(_clock)
		_flip()

	func eye() -> Vector2:
		return global_position + Vector2(0, -6)

	func _flip() -> void:
		var sprite := get_child(0) as Sprite2D
		if sprite != null:
			sprite.flip_h = facing.x < -0.1
		z_index = 100 + int(global_position.y)

## Dark over everything but the room Veki is in, so the rooms beside it on the map do not show.
class RoomMask extends Node2D:
	var room := Rect2()
	func _draw() -> void:
		if room.size == Vector2.ZERO:
			return
		var big := 4000.0
		var r := room.grow(10.0)
		var dark := Color("0e0c12")
		draw_rect(Rect2(r.position.x - big, r.position.y - big, big * 2.0 + r.size.x, big), dark)
		draw_rect(Rect2(r.position.x - big, r.end.y, big * 2.0 + r.size.x, big), dark)
		draw_rect(Rect2(r.position.x - big, r.position.y, big, r.size.y), dark)
		draw_rect(Rect2(r.end.x, r.position.y, big, r.size.y), dark)

## Banks of fog drifting east over the sea, drawn above the sea stacks.
class Fog extends Node2D:
	var bands: Array[Dictionary] = []
	## How thick the fog over the school is, 0 (gone) to 1.
	var land := 0.0
	func setup(count: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for i in count:
			bands.append({"at": Vector2(rng.randf_range(-100.0, 1100.0), rng.randf_range(54.0, 112.0)),
				"size": Vector2(rng.randf_range(160.0, 300.0), rng.randf_range(10.0, 22.0)), "speed": rng.randf_range(2.0, 6.0)})
	func _process(delta: float) -> void:
		for band in bands:
			band["at"].x += band["speed"] * delta
			if band["at"].x - band["size"].x > 1100.0:
				band["at"].x = -band["size"].x
		queue_redraw()
	func _draw() -> void:
		if land > 0.01:
			# A bank over the whole school, soft at the edges, with brighter drifting streaks.
			var bank := Rect2(60, 150, 660, 450)
			for k in 5:
				draw_rect(bank.grow(-k * 18.0), Color(0.82, 0.84, 0.88, land * 0.26))
			for band in bands:
				var at: Vector2 = band["at"]
				var size: Vector2 = band["size"] * Vector2(1.0, 3.0)
				draw_rect(Rect2(Vector2(fmod(at.x, 700.0) + 40.0, 160.0 + fmod(at.y * 5.0, 400.0)) - size * 0.5, size), Color(0.92, 0.93, 0.96, land * 0.12))
		for band in bands:
			var at: Vector2 = band["at"]
			var size: Vector2 = band["size"]
			for k in 3:
				var shrink := 1.0 - k * 0.22
				draw_rect(Rect2(at - size * shrink * 0.5, size * shrink), Color(0.88, 0.9, 0.95, 0.09))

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
		push_error("Skrapa map could not be loaded.")
		return
	move_child(tiled_loader, 0)
	var dark := ColorRect.new()
	dark.color = Color("0e0c12")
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
	_keep_paths_off_walls()
	_spawn_player(marker("arrival"), "res://art/concepts/source/player.png")
	player.respawn_position = marker("respawn")
	player.respawn_location_name = "Skrapa"
	player.visible = false
	player.collision_layer = 0
	player.collision_mask = 0
	_spawn_needle()
	_spawn_letters()
	_spawn_keys()
	fog = Fog.new()
	fog.z_index = 500
	fog.setup(FOG_BANDS)
	add_child(fog)
	room_mask = RoomMask.new()
	room_mask.name = "RoomMask"
	room_mask.z_index = 3000
	add_child(room_mask)
	_spawn_spots()
	_spawn_guards()
	_spawn_veki()
	apply_loaded_state()

func marker(id: String) -> Vector2:
	return Vector2(markers.get(id, GameState.SKRAPA_ARRIVAL))

func has_flag(id: String) -> bool:
	return GameState.defeated_persistent_enemies.has(FLAG_PREFIX + id)

func set_flag(id: String) -> void:
	if not has_flag(id):
		GameState.defeated_persistent_enemies.append(FLAG_PREFIX + id)
		GameState.military_changed.emit()

func _walkable(at: Vector2) -> Vector2:
	var spot := tiled_loader.nearest_walkable_position(at)
	return spot if spot.is_finite() else at

## Paths keep a cell off walls where the way is wide enough: a body is 8 px wide and
## 6 px deep, so a path along a wall's edge would scrape it.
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

func _spawn_needle() -> void:
	needle = Sprite2D.new()
	needle.name = "Needle"
	needle.texture = load(NEEDLE_ART) as Texture2D
	needle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	needle.centered = false
	needle.position = NEEDLE_AT - Vector2(needle.texture.get_width() * 0.5, needle.texture.get_height())
	needle.z_index = 100 + int(NEEDLE_AT.y)
	add_child(needle)

## The tray of unsent letters on the records-room desk, until Veki takes it.
func _spawn_letters() -> void:
	letters_pile = Sprite2D.new()
	letters_pile.name = "LettersPile"
	letters_pile.texture = load("res://assets/art/skrapa/letters_pile.png") as Texture2D
	letters_pile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	letters_pile.centered = false
	var desk_top := marker("letters") + Vector2(0, -28)
	letters_pile.position = desk_top - Vector2(letters_pile.texture.get_width() * 0.5, letters_pile.texture.get_height())
	letters_pile.z_index = 100 + int(desk_top.y) + 12
	add_child(letters_pile)

## The two keys: on the DORM hook of the hall's key board, and on the night warden's stool.
func _spawn_keys() -> void:
	for id: String in KEY_SPOTS:
		var key := Sprite2D.new()
		key.name = "Key_" + id
		key.texture = load(KEY_ART) as Texture2D
		key.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		key.centered = false
		key.position = KEY_SPOTS[id]
		key.z_index = 100 + int(KEY_SPOTS[id].y) + 60
		add_child(key)
		keys[id] = key

func _spawn_spots() -> void:
	for id: String in SPOTS:
		_add_spot(id, String(SPOTS[id]))
	for id: String in LOOKS:
		if markers.has(id):
			_add_spot(id, "Look")
	if markers.has("tower_door"):
		_add_spot("tower_door", "Look")

func _add_spot(id: String, text: String) -> void:
	if spots.has(id):
		return
	var spot := SkrapaSpot.new()
	spot.name = "Spot_" + id
	spot.id = id
	spot.text = text
	spot.global_position = marker(id)
	actors_root.add_child(spot)
	spot.used.connect(use_spot)
	spots[id] = spot

func _spawn_guards() -> void:
	for settings: Dictionary in GUARDS:
		var guard := SkrapaGuard.new()
		guard.name = String(settings["id"])
		guard.configure("skrapa:" + String(settings["id"]), String(settings["name"]), GUARD_ART, marker(String(settings["marker"])))
		actors_root.add_child(guard)
		guard.setup(settings, marker(String(settings["marker"])))
		add_child(guard.cone)
		guard.cone.visible = false
		if settings["id"] == "ivo":
			guard.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_ivo())
		else:
			guard.remove_from_group("interactable")
		var bark := Label.new()
		bark.name = "Bark"
		bark.position = Vector2(-80, -70)
		bark.size = Vector2(160, 34)
		bark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bark.z_as_relative = false
		bark.z_index = 900
		bark.add_theme_font_size_override("font_size", 9)
		bark.add_theme_color_override("font_color", Color("f4efe2"))
		bark.add_theme_color_override("font_outline_color", Color("1c1730"))
		bark.add_theme_constant_override("outline_size", 4)
		bark.visible = false
		guard.add_child(bark)
		guards.append(guard)
	_alarm_label = Label.new()
	_alarm_label.name = "Alarm"
	_alarm_label.position = Vector2(-20, -46)
	_alarm_label.size = Vector2(40, 14)
	_alarm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alarm_label.z_index = 60
	_alarm_label.add_theme_font_size_override("font_size", 12)
	_alarm_label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	_alarm_label.add_theme_constant_override("shadow_offset_x", 1)
	_alarm_label.add_theme_constant_override("shadow_offset_y", 1)
	_alarm_label.visible = false

func guard(id: String) -> SkrapaGuard:
	for g in guards:
		if g.name == id:
			return g
	return null

func _spawn_veki() -> void:
	party = TravelParty.new(self)
	add_child(party)
	veki = RaidSoldier.new()
	veki.name = "Veki"
	veki.configure("veki", "Veki", "res://assets/art/iskra/npcs/veki.png", _walkable(marker("arrival")), "sword", 0, self)
	actors_root.add_child(veki)
	# Veki is a pilot: on Skrapa she looks round and talks, and carries no sword.
	veki.fights = false
	veki._gear.visible = false
	veki.max_health = VEKI_HEALTH
	veki.health = VEKI_HEALTH
	veki.speed = VEKI_SPEED
	veki.halve_when_controlled = false
	veki.add_to_group("veki")
	veki._refresh_health_bar()
	veki.add_child(_alarm_label)
	party.add_companion(veki)
	party.player_playable = false
	party.leave_holding = true
	party.select(1)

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
	var room := current_room()
	var rect: Rect2 = (ROOM_RECTS[room] as Rect2).grow(40.0) if room != "" else OUTSIDE_RECT
	if room_mask != null:
		room_mask.room = ROOM_RECTS[room] if room != "" else Rect2()
		room_mask.queue_redraw()
	var view := get_viewport_rect().size / _camera.zoom
	var grow := Vector2(maxf(0.0, view.x - rect.size.x), maxf(0.0, view.y - rect.size.y)) / 2.0
	_camera.limit_left = int(rect.position.x - grow.x)
	_camera.limit_right = int(rect.end.x + grow.x)
	_camera.limit_top = int(rect.position.y - grow.y)
	_camera.limit_bottom = int(rect.end.y + grow.y)
	_camera.reset_smoothing()

## The MC's body stays hidden at Veki's feet.
func drive_player_body(body: Player, _delta: float) -> bool:
	body.velocity = Vector2.ZERO
	if is_instance_valid(veki):
		body.global_position = veki.global_position
	return true

func attack_as(actor: CharacterBody2D) -> void:
	if scene_playing():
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

## The HUD's second line: the MC is not on Skrapa.
func own_body_line() -> String:
	return "PLAYING AS VEKI"

## "records", "dorm", "hall", "store" or "" (outside), for Veki's position.
func current_room() -> String:
	if not is_instance_valid(veki):
		return ""
	for id: String in ROOM_RECTS:
		if (ROOM_RECTS[id] as Rect2).has_point(veki.global_position):
			return id
	return ""

func area(at: Vector2 = Vector2.INF) -> String:
	var spot := controlled_actor().global_position if at == Vector2.INF and player != null else at
	for id: String in ROOM_RECTS:
		if (ROOM_RECTS[id] as Rect2).has_point(spot):
			return id
	if not OUTSIDE_RECT.has_point(spot):
		return ""
	if COMPOUND_RECT.has_point(spot):
		return "yard"
	return "edge" if spot.y < EDGE_Y else "plateau"

func location_title() -> String:
	match area():
		"records": return "SKRAPA — THE RECORDS ROOM"
		"dorm": return "SKRAPA — THE DORMITORY"
		"hall": return "SKRAPA — THE ASSEMBLY HALL"
		"store": return "SKRAPA — THE DRILL STORE"
		"yard": return "SKRAPA — INSIDE THE PALISADE"
		"edge": return "SKRAPA — THE SEA EDGE"
		"plateau": return "SKRAPA — THE PLATEAU"
	return "SKRAPA"

## How thick the fog over the school should be: thick from the landing patch, thinning as Veki
## nears the gate, gone once Ivo has spoken to her.
func fog_target() -> float:
	if has_flag("told") or not is_instance_valid(veki):
		return 0.0
	return clampf((veki.global_position.distance_to(marker("gate")) - FOG_CLEAR) / (FOG_THICK - FOG_CLEAR), 0.0, 1.0)

func has_both_finds() -> bool:
	return has_flag("letters_taken") and has_flag("list_taken")

## True while the guards' cones count: after the talk at the gate, until she has both finds.
func sneaking() -> bool:
	return has_flag("told") and not has_both_finds() and not has_flag("escaped")

func story_status_text() -> String:
	if has_flag("flown"):
		return "Veki is flying to Phoenix with the letters and the closing order."
	if has_flag("escaped"):
		return "Three Breecian escorts are waiting in space. Point the Needle's nose at them and fire with Space; Q and E jump aside."
	if has_flag("alarm"):
		return "The alarm is up. Run out of the gate to the Needle on the landing patch: the guards are after you, a little slower than you are."
	if has_both_finds():
		return "Veki has the letters and the closing order. The guards are coming."
	if has_flag("letters_taken"):
		return "Veki has the children's letters. The school's papers are in the cabinets of the records room."
	if has_flag("list_taken"):
		return "Veki has the closing order. The children's unsent letters are on the desk in the records room."
	if has_flag("records_key"):
		return "Veki has the RECORDS key. The records room is the hall's side door, marked RECORDS."
	if has_flag("dorm_key"):
		return "Veki has the DORM key. The dormitory is east of the hall. The night warden kept the RECORDS key in there."
	if has_flag("told"):
		return "The school is closed and Veki has been told to fly on. Slip through the gate while Ivo watches the Needle, and get into the hall by its main door. The lit cones on the ground show where each guard looks. Being seen only walks you back to the gate."
	return "You are Veki. Walk up the path from the Needle to the school's gate, where a guard stands."

# ---------- saving and loading ----------

func capture_player_position() -> void:
	var at := veki.global_position if is_instance_valid(veki) else player.global_position
	GameState.remember_player_position(at)

func _safe_loaded_position(saved: Vector2) -> Vector2:
	if saved.is_finite() and tiled_loader.is_walkable_position(saved):
		if OUTSIDE_RECT.has_point(saved):
			return saved
		for id: String in ROOM_RECTS:
			if (ROOM_RECTS[id] as Rect2).has_point(saved):
				return saved
	return marker("arrival")

func apply_loaded_state() -> void:
	var at := _safe_loaded_position(GameState.player_position)
	GameState.player_position = at
	party.select(1)
	veki.revive(VEKI_HEALTH)
	veki.max_health = VEKI_HEALTH
	veki.health = VEKI_HEALTH
	veki._refresh_health_bar()
	veki.place(at)
	veki.velocity = Vector2.ZERO
	player.global_position = at
	_greeting = false
	chasing = false
	_taking_off = false
	suspicion = 0.0
	_grace = RESTART_GRACE
	for g in guards:
		g.back_to_post()
	_camera_on(veki)
	_sync_story()
	refresh_camera()
	if has_flag("flown"):
		_fly_to_phoenix.call_deferred()
		return
	if has_flag("escaped"):
		open_escape_battle.call_deferred()
		return
	if not has_flag("arrived"):
		# Saved on Skrapa from the start, so a load after Phoenix comes back here.
		capture_player_position()
		GameState.save_game()
		arrival_scene.call_deferred()
	elif has_flag("alarm"):
		start_chase.call_deferred()
	elif has_both_finds():
		alarm_scene.call_deferred()

func _on_player_respawned() -> void:
	super._on_player_respawned()

## Puts people and things where the story has them.
func _sync_story() -> void:
	var gone := has_flag("escaped")
	needle.visible = not gone
	letters_pile.visible = not has_flag("letters_taken")
	for id: String in keys:
		(keys[id] as Sprite2D).visible = not has_flag(id)
	if fog != null:
		fog.land = fog_target()
	veki.visible = not gone
	veki.set_physics_process(not gone)
	for g in guards:
		g.visible = true
		g.cone.visible = sneaking()
		if g.name != "ivo":
			continue
		if not g.is_in_group("interactable") and not gone:
			g.add_to_group("interactable")
	if player != null:
		player._update_nearest_interactable()

# ---------- talking ----------

func _ui() -> GameUI:
	return get_tree().get_first_node_in_group("game_ui") as GameUI if is_inside_tree() else null

func _focus_for(speaker: String) -> Node2D:
	match speaker:
		"Veki": return veki
		"Guard Ivo": return guard("ivo")
		"Guard": return _speaking if is_instance_valid(_speaking) else guard("hall_guard")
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

## Records each finished step: flag, position, save.
func _step_done(flag: String) -> void:
	set_flag(flag)
	_sync_story()
	capture_player_position()
	GameState.save_game(false)

func use_spot(id: String) -> void:
	if has_flag("escaped") or chasing or _taking_off:
		return
	if DOORS.has(id):
		_try_door(id)
		return
	if EXITS.has(id):
		_leave_room(String(EXITS[id]))
		return
	match id:
		"dorm_key":
			_key_board_scene()
		"records_key":
			_stool_scene()
		"letters":
			_desk_scene()
		"files":
			_files_scene()
		"needle":
			_needle_scene()
		_:
			if LOOKS.has(id):
				_look(id)

## The dormitory and the records room are locked until Veki has their keys.
func _try_door(id: String) -> void:
	if id == "dorm_door" and not has_flag("dorm_key"):
		_tell("", "The dormitory door is bolted on the outside and the bolt is padlocked. The padlock wants a key. The guards would keep the keys somewhere inside the hall.")
		return
	if id == "records_door" and not has_flag("records_key"):
		_tell("", "The RECORDS door is locked. Through the keyhole: cabinets, and a desk with a lamp on it.")
		return
	var door: Array = DOORS[id]
	_enter_room(String(door[0]), String(door[1]))

func _key_board_scene() -> void:
	if has_flag("dorm_key"):
		_tell("", "The warden's key board. The DORM hook is empty now. The STORE key still hangs on its hook; the RECORDS hook was empty already.")
		return
	_scene([["", "A board by the door with three hooks under painted labels: DORM, STORE, RECORDS. A big iron key hangs on DORM. The RECORDS hook is empty."],
		["", "Pinned under it, the warden's duty roster. The last line: NIGHT WARDEN SITS AT THE DORMITORY DOOR. HE KEEPS THE RECORDS KEY. NO CHILD TO TOUCH A KEY."],
		["Veki", "(Lifting the DORM key off its hook.) No child to touch a key. Well, I'm not a child."]],
		func() -> void:
			_step_done("dorm_key")
			GameState.notify("You have the DORM key. The dormitory is the building east of the hall."))

func _stool_scene() -> void:
	if has_flag("records_key"):
		_tell("", "The night warden's stool by the door, and his lamp, still lit.")
		return
	_scene([["", "A stool by the door, where the night warden sat, and his lamp on the floor, still lit. On the seat lies a key with a cardboard tag: RECORDS."],
		["Veki", "He sat here all night with his back to the door, listening to them cry. (She pockets the key.)"]],
		func() -> void:
			_step_done("records_key")
			GameState.notify("You have the RECORDS key. The records room is the hall's side door."))

func _look(id: String) -> void:
	var look: Array = LOOKS[id]
	var lines: Array = [["", String(look[0])]]
	if not String(look[1]).is_empty():
		lines.append(["Veki", String(look[1])])
	_scene(lines)

func arrival_scene() -> void:
	if not is_inside_tree() or scene_playing():
		return
	_scene([["", "Skrapa. Sea fog lies over the plateau. Through it, the lit windows of a long building, a dark palisade taller than a man, and the black shape of a watchtower. A bell somewhere, not ringing, creaks in the wind."],
		["Veki", "(Setting the Needle down on its patch.) Gear down. Wind, heather, a lot of grey stone, and a fence round a school. Where is everybody?"],
		["", "You are Veki, in her own body. Walk up the path to the gate, where a guard stands."]],
		func() -> void: _step_done("arrived"))

## Walking up to the gate starts the talk with Ivo.
func greeting_scene() -> void:
	if _greeting or scene_playing():
		return
	_greeting = true
	_speaking = guard("ivo")
	_scene([["", "The fog thins at the gate. A guard in a black helmet stands just inside it, his spear grounded. He has been watching the Needle come down."],
		["Guard Ivo", "(He inclines his head, politely.) Good afternoon, miss. This is a closed school. I am afraid I cannot let you in."],
		["Veki", "Closed? It is still on the flight board. Where are the children?"],
		["Guard Ivo", "There are no pupils here any more, miss. That is all I can say, and, if you will forgive me, it is not your business."],
		["Veki", "(Looking past him at the empty yard and the lit windows.) A lot of lamps for a school with nobody in it."],
		["Guard Ivo", "The lamps are left on, miss. Please fly on. The pad is yours for as long as you need to leave."],
		["Veki", "(Dry.) Very kind. I was just going."],
		["", "She was not. There are only four guards. The lit cones on the ground show where each one is looking. Ivo watches the Needle out through the gate, then looks down along the palisade: slip in while he watches the Needle. If a guard sees you inside he will walk you back to this gate, politely, and no worse."]],
		func() -> void:
			_greeting = false
			_step_done("told"))

func talk_to_ivo() -> void:
	if has_flag("escaped") or chasing:
		return
	_speaking = guard("ivo")
	if not has_flag("told"):
		_tell("Guard Ivo", "(He straightens, politely.) Good afternoon, miss. Please come up to the gate.")
	elif has_both_finds():
		_tell("Guard Ivo", "Miss! Stop there, please!")
	else:
		_tell("Guard Ivo", "(He has not moved.) Please fly on, miss. The pad is yours for as long as you need to leave.")

func _enter_room(room: String, in_marker: String) -> void:
	screen_flash(Color.BLACK, 0.5)
	veki.place(_walkable(marker(in_marker)))
	veki.velocity = Vector2.ZERO
	suspicion = 0.0
	capture_player_position()
	_camera_on(veki)
	var ui := _ui()
	if ui != null:
		ui.refresh_location()
	if room == "records" and not has_flag("letters_taken") and not has_flag("list_taken"):
		GameState.notify("The records room: cabinets, a desk with a tray marked OUT, a ledger on a lectern.")

## Out of a room. She gets a moment at the door (EXIT_GRACE) before anyone can see her, since
## from inside she cannot see where the guards are looking.
func _leave_room(out_marker: String) -> void:
	screen_flash(Color.BLACK, 0.5)
	_grace = maxf(_grace, EXIT_GRACE)
	veki.place(_walkable(marker(out_marker)))
	veki.velocity = Vector2.ZERO
	capture_player_position()
	_camera_on(veki)
	var ui := _ui()
	if ui != null:
		ui.refresh_location()

func _desk_scene() -> void:
	if has_flag("letters_taken"):
		_tell("", "The desk. A wooden tray marked OUT, empty now, with a ring of dust where the letters lay.")
		return
	_scene([["", "On the desk stands a wooden tray marked OUT, piled with letters. Every envelope is stamped HELD in red. None has a postmark."],
		["Veki", "(Turning them over.) 'Dear Mama, I am well.' 'Dear Mama, please write.' Two years of Sundays, and nobody posted a single one."],
		["", "Near the bottom, an envelope in a round boy's hand, addressed to the ghetto on Phoenix. From LUKA. Inside, one page: Dear Mama, I am learning the spear. They say I must not write in our words so I am writing in theirs. Is it still raining at home? Tell my brother I am not crying."],
		["Veki", "I carry cargo for a living. These have sat on a shelf for two years. Time they were delivered."],
		["", "Veki takes the whole pile and buttons it inside her flight jacket."]],
		func() -> void:
			GameState.add_item("ky_letters")
			_step_done("letters_taken")
			GameState.notify("The children's unsent letters are in your pack. Open the pack to read them.")
			_maybe_alarm())

func _files_scene() -> void:
	if has_flag("list_taken"):
		_tell("", "The cabinet. The drawer where the closing order lay is empty.")
		return
	_scene([["", "The top drawer of the cabinet is open. On the intake cards lies a single sheet under the president's red seal, dated a month ago."],
		["", "SCHOOL AT SKRAPA CLOSED. The pupils taken from it by raiders have been returned to Phoenix. They are not to come back here. They go to the new KinderYouth school under the volcano. Twenty-three names follow. The ninth is LUKA, 9, LENOVIJAN."],
		["Veki", "(Reading it twice.) Taken by raiders, and brought home by the MC, and all Gregorio did was move the bars. The new school under the volcano. That is where Opto is. And Luka is alive."],
		["", "Veki folds the order into her jacket."]],
		func() -> void:
			GameState.add_item("ky_transfer_list")
			_step_done("list_taken")
			GameState.notify("The closing order is in your pack. Open the pack to read it.")
			_maybe_alarm())

func _maybe_alarm() -> void:
	if has_both_finds() and not has_flag("alarm"):
		alarm_scene.call_deferred()

## Both finds are in her jacket: the bell rings, and she runs.
func alarm_scene() -> void:
	if not is_inside_tree() or scene_playing() or has_flag("alarm"):
		return
	_scene([["", "Outside, the watchtower bell starts to ring, fast and flat. Boots cross the gravel, and a voice shouts across the yard."],
		["Guard", "The records room! Somebody has been in the records room!"],
		["Veki", "(Buttoning her jacket over the letters and the list.) That would be the drawer. Time to leave."]],
		func() -> void:
			set_flag("alarm")
			start_chase())

func _needle_scene() -> void:
	if not has_flag("alarm"):
		_tell("", "The Needle, warm from the flight. Veki is not leaving until she knows where the children are.")
		return
	_take_off_scene()

# ---------- the chase ----------

## Veki comes out of the side door and the guards run after her. Also the restart, after a
## guard catches her.
func start_chase() -> void:
	if not is_inside_tree() or has_flag("escaped"):
		return
	chasing = true
	_taking_off = false
	_stop_talks()
	chase_time = 0.0
	suspicion = 0.0
	_alarm_label.visible = false
	veki.place(_walkable(marker("records_out")))
	veki.velocity = Vector2.ZERO
	for g in guards:
		g.back_to_post()
		g.cone.visible = false
	_camera_on(veki)
	capture_player_position()
	GameState.save_game(false)
	var ui := _ui()
	if ui != null:
		ui.refresh_location()
	GameState.notify("The bell is ringing. Run to the Needle!")

func _step_chase(delta: float) -> void:
	chase_time += delta
	var target := veki.global_position
	for g in guards:
		if chase_time < g.wake:
			g.facing = (target - g.global_position).normalized()
			g._flip()
			continue
		g.repath -= delta
		if g.path.is_empty() or g.repath <= 0.0:
			g.path = tiled_loader.get_walk_path(g.global_position, target)
			g.repath = CHASE_REPATH
		var remaining := CHASE_SPEED * delta
		while remaining > 0.0 and not g.path.is_empty():
			var goal := g.path[0]
			var distance := g.global_position.distance_to(goal)
			var travel := minf(distance, remaining)
			if travel > 0.0:
				g.facing = (goal - g.global_position).normalized()
			g.global_position = g.global_position.move_toward(goal, travel)
			remaining -= travel
			if distance <= travel:
				g.path.remove_at(0)
		g._flip()
		if g.global_position.distance_to(target) < CATCH_RADIUS:
			_chase_caught()
			return
	if target.distance_to(marker("needle")) < NEEDLE_REACH:
		_take_off_scene()

## A guard has her: nothing is lost, she starts the run again from the side door.
func _chase_caught() -> void:
	times_caught += 1
	screen_flash(Color(1.0, 0.15, 0.1, 0.5), 0.6, 0.1)
	GameState.notify("A guard has your arm. He lets go and points back: you start again from the side door.")
	start_chase()

# ---------- sneaking ----------

func _blocked_from_sight(at: Vector2) -> bool:
	for rect: Rect2 in SIGHT_BLOCKS:
		if rect.has_point(at):
			return true
	return false

func _clear_between(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 4.0))
	for i in range(1, steps + 1):
		if _blocked_from_sight(from.lerp(to, float(i) / steps)):
			return false
	return true

## Whether `guard` sees the point `body` now.
func guard_sees(g: SkrapaGuard, body: Vector2) -> bool:
	var offset := body - g.eye()
	if offset.length() > g.reach or offset.length() < 0.1:
		return false
	if absf(g.facing.angle_to(offset)) > CONE_HALF_ANGLE:
		return false
	return _clear_between(g.eye(), body)

func _update_cone(g: SkrapaGuard) -> void:
	var points := PackedVector2Array([g.eye()])
	for r in CONE_RAYS + 1:
		var direction := g.facing.rotated(lerpf(-CONE_HALF_ANGLE, CONE_HALF_ANGLE, float(r) / CONE_RAYS))
		var distance := 4.0
		while distance < g.reach and not _blocked_from_sight(g.eye() + direction * distance):
			distance += 4.0
		points.append(g.eye() + direction * minf(distance, g.reach))
	g.cone.polygon = points

## Who sees Veki now (a guard's node name), or "".
func seen_by() -> String:
	if _grace > 0.0 or current_room() != "" or not COMPOUND_RECT.has_point(veki.global_position):
		return ""
	var body := veki.global_position + Vector2(0, -6)
	for g in guards:
		if guard_sees(g, body):
			return g.name
	return ""

## Guards talking among themselves: starts a talk when Veki comes near unseen, and shows its
## lines one after another over the speakers' heads.
func _step_talks(delta: float) -> void:
	if not _talk_queue.is_empty():
		_talk_left -= delta
		if _talk_left <= 0.0:
			_talk_queue.pop_front()
			_show_talk_line()
		return
	if current_room() != "" or suspicion > 0.0:
		return
	for talk: Dictionary in TALKS:
		if talks_heard.has(String(talk["id"])):
			continue
		if veki.global_position.distance_to(talk["at"]) < float(talk["radius"]):
			talks_heard.append(String(talk["id"]))
			_talk_queue = (talk["lines"] as Array).duplicate()
			_show_talk_line()
			return

func _show_talk_line() -> void:
	for g in guards:
		g.get_node("Bark").visible = false
	if _talk_queue.is_empty():
		return
	var line: Array = _talk_queue[0]
	var speaker := guard(String(line[0]))
	if speaker != null:
		var bark := speaker.get_node("Bark") as Label
		bark.text = String(line[1])
		bark.visible = true
	_talk_left = TALK_LINE_SECONDS

func _stop_talks() -> void:
	_talk_queue.clear()
	_show_talk_line()

func _step_stealth(delta: float) -> void:
	_grace = maxf(0.0, _grace - delta)
	_step_talks(delta)
	var seer := seen_by()
	if seer != "":
		suspicion += delta
	else:
		suspicion = maxf(0.0, suspicion - delta * SUSPICION_DECAY)
	_alarm_label.visible = suspicion > 0.0
	_alarm_label.text = "!" if seer != "" and suspicion >= SPOT_SECONDS * 0.6 else "?"
	_alarm_label.add_theme_color_override("font_color", Color("ff5a4a") if _alarm_label.text == "!" else Color("ffe680"))
	for g in guards:
		g.cone.color = Color(1.0, 0.3, 0.25, 0.32) if g.name == seer else Color(1.0, 0.92, 0.55, 0.22)
	if suspicion >= SPOT_SECONDS:
		caught(seer)

## A guard has seen her: he walks her back to the gate. No damage, nothing lost.
func caught(seer: String) -> void:
	times_caught += 1
	_stop_talks()
	suspicion = 0.0
	_grace = RESTART_GRACE
	_alarm_label.visible = false
	_speaking = guard(seer)
	veki.velocity = Vector2.ZERO
	var line := "(Spear upright, in no hurry.) Excuse me, miss. Visitors may not be inside the school. I will walk you back to the gate."
	if times_caught % 2 == 0:
		line = "(He has appeared at her elbow.) Miss, again? This way, please. The gate is just down the path."
	_scene([["Guard", line],
		["Veki", "(Walking back beside him.) Lovely manners. Not one threat. I could get used to being thrown out like this."]],
		func() -> void:
			veki.place(_walkable(marker("gate_back")))
			veki.velocity = Vector2.ZERO
			_grace = RESTART_GRACE
			capture_player_position()
			_camera_on(veki))

# ---------- the take-off ----------

func _take_off_scene() -> void:
	if _taking_off or has_flag("escaped"):
		return
	_taking_off = true
	chasing = false
	for g in guards:
		g.path = PackedVector2Array()
	_speaking = guard("hall_guard")
	_scene([["Guard", "(Running up, spear in both hands, still too far away.) Captain! Stop! The pad is closed!"],
		["Veki", "(Strapping in.) Closed to everyone but the children, I noticed. (Over the engines.) The children are on Phoenix, under the volcano, with Opto. So is a boy called Luka, and his mother is waiting for his letters. That is where I am going."],
		["", "The Needle lifts off the pad as the guards reach it, too late. Their spears point at the sky and the dust. The school gets small, then the plateau, then the sea and its stacks."]],
		func() -> void:
			set_flag("escaped")
			capture_player_position()
			GameState.save_game(false)
			_take_off())

## The Needle rises and shrinks away over the sea, and Veki goes with it. The guards run up
## to the empty pad.
func _take_off() -> void:
	veki.visible = false
	veki.set_physics_process(false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(needle, "position", needle.position + Vector2(-60, -420), 3.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(needle, "scale", Vector2(0.4, 0.4), 3.5)
	tween.tween_property(needle, "modulate:a", 0.0, 3.5)
	for i in guards.size():
		var at := marker("needle") + Vector2(-70 + i * 34, 30 + (i % 2) * 8)
		var run := create_tween()
		run.tween_interval(1.0)
		run.tween_property(guards[i], "global_position", at, 2.2)
	tween.chain().tween_callback(func() -> void:
		needle.visible = false
		needle.scale = Vector2.ONE
		needle.modulate.a = 1.0
		_taking_off = false
		_sync_story()
		GameState.notify(story_status_text())
		open_escape_battle())

# ---------- the escape in space ----------

## Opens the Needle's fight with the three escorts (scripts/ship_battle/needle_escape.gd).
func open_escape_battle() -> ShipBattle:
	if not is_inside_tree() or has_flag("flown"):
		return null
	return open_ship_battle("breecia_escort", ESCAPE_LINES, ["Veki"], _escape_finished, "needle", NeedleEscape.new())

func _escape_finished(result: String) -> void:
	if result != "won":
		_scene([["Veki", "(Pulling the Needle out of their reach, round the far side of a sea stack.) Not like that. Nose at them, cannons, then jump aside before they throw. Again."]],
			open_escape_battle)
		return
	set_flag("flown")
	GameState.save_game(false)
	_scene([["", "Behind the Needle three Breecian escorts tumble with dead engines. Ahead, through the dust, Phoenix is a red smudge."],
		["Veki", "(Patting the letters inside her coat.) Hold on, Luka. Your mother gets these by hand."],
		["", "Back in Phoenix, in a cell under the arena, someone has been listening at the walls."]],
		_fly_to_phoenix)

## Veki has what she came for; the story goes back to the MC in the cell.
func _fly_to_phoenix() -> void:
	capture_player_position()
	GameState.save_game(false)
	story_travel_requested.emit("phoenix")

# ---------- every frame ----------

func _physics_process(delta: float) -> void:
	var id := area()
	if id != _camera_area:
		_camera_area = id
		var ui := _ui()
		if ui != null:
			ui.refresh_location()
	if not is_instance_valid(veki):
		return
	_time += delta
	if fog != null:
		fog.land = move_toward(fog.land, fog_target(), delta * 0.6)
	if scene_playing() or has_flag("escaped") or _taking_off:
		return
	if has_flag("arrived") and not has_flag("told") and not _greeting \
			and veki.global_position.distance_to(marker("gate")) < GATE_RADIUS:
		greeting_scene()
		return
	if chasing:
		_step_chase(delta)
		return
	for g in guards:
		g.step_post(delta)
		if g.cone.visible:
			_update_cone(g)
	if sneaking():
		_step_stealth(delta)
