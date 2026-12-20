class_name PhoenixCrater
extends Node

## The KinderYouth school's crater, after the drill yard is won (PhoenixStorm,
## "storm_yard_won"; concept sheets art/concepts/ky_crater_rooms_concept.png and
## ky_crater_rooms_levels.png, approved 2026-11-28). Three floors stand round
## the crater above the drill yard: the dormitory floor ("ky_dorms"), the
## teachers' floor ("ky_classes") and the great hall floor ("ky_hall"), with
## Opto's room off the top ("ky_opto"). On each, a gallery with no railing runs
## round the crater's edge, with the lava far below.
##
## The great hall floor is built the same way: one hall round the crater with
## no bridge ("ky_hall", art/concepts/ky_great_hall_rooms_concept.png, approved
## 2026-11-28) and ten rooms, each its own area ("ky_gh_<room>", and Opto's
## room "ky_opto"; tools/create_phoenix_ky_great_hall.py), through the hall
## doors "kghh_<room>" (Opto's: "kyh_opto") and back through "kghr_<room>"
## ("opto_room_door"). The rooms keep doors between them, "kghd_<from>_<to>";
## five doors between areas are bolted (AREA_BOLTS). The trophy room is reached
## only through the headmaster's office, the kitchen only through the dining hall.
##
## The dormitory floor is built like the teachers' floor below: one hall round
## the crater ("ky_dorms", art/concepts/ky_dorms_rooms_concept.png, approved
## 2026-11-28) and ten rooms, each its own area ("ky_dm_<room>",
## tools/create_phoenix_ky_dorms.py), through the hall doors "kdmh_<room>" and
## back through "kdmr_<room>"; the boot room and the linen store open off the
## stairwells through "kdm_<from>_<to>". The three dormitories' hall doors are
## "kdorm_a", "kdorm_b" and "kdorm_c" (PhoenixStorm._open_dorm). Four of its
## doors between areas are bolted (AREA_BOLTS). Its night is KyDormsNight
## (scripts/world/ky_dorms_night.gd): the bunks piled against the near
## stairwell's door, the way round through the linen store and the cooler, where
## Tibi is locked in, the guards with lanterns at the dormitory doors, and the
## matron with the dormitory keys.
##
## The teachers' floor is one elliptical hall round the crater ("ky_classes",
## art/concepts/ky_teachers_rooms_concept.png, approved 2026-11-28), and each
## of its ten rooms is its own area ("ky_cl_<room>", tools/create_phoenix_ky_teachers.py),
## entered through a door in the hall (PhoenixWorld.LINKS "kclh_<room>", and
## back through "kclr_<room>"). Its stairs are in two of those rooms: the near
## stairs off the west end of the bridge, the far stairs off the east end.
##
## Bridges cross the crater on the dormitory and teachers' floors. West is the
## near side, east the far side. Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  - "storm_floor_dorms": up the yard's west stairs to the dormitory floor's
##    near stairwell, whose door to the hall is barricaded; round through the
##    linen store and the cooler ("storm_cooler_boy", "storm_cooler_out") into
##    the dark hall. Coming out of the cooler starts the fight with Hutsul and
##    Csikós, who wait on the near gallery by the barricade, and the three
##    guards at the dormitory doors come at the party with them
##    (KyDormsNight.GUARDS). Beating the pair and the guards sets the flag.
##  - "storm_floor_classes": the teachers' floor (KyTeachersNight). Donat alone
##    against Ie, Kapa and a squad at the far stairs door; the fight is the
##    crater's ("ky_classes"), and KyTeachersNight.holds_fight keeps it going
##    while the squad stands. Then the MC's round through the rooms, and when
##    the two meet at the far stairs door there is a crash high on the far side:
##    Opto has broken out of his room.
##  - "storm_opto_out": the player is Opto (OPTO_PART). He comes out of his room
##    onto the great hall floor, down the far stairs to the teachers' floor,
##    and meets Štipki on its bridge: a fight with "storm_stipki" stats, Štipki
##    after Opto alone. The MC, Donat and Olgra wait in the teachers' hall by
##    the near stairs and cannot be taken over. If Opto goes down his part
##    starts again from his room.
##  - "storm_stipki": Štipki is down to his floor health and leaps off down the
##    crater wall like a goat, to warn Gregorio. Opto goes down to wait on the
##    dormitory floor's bridge, and the player is the MC again, with Donat.
##    Going to Opto there plays the reunion (_meeting): no fight, Olgra and the
##    children in the hall, and Opto joins the party ("storm_opto").
##    Valach and Sukman fight on the teachers' floor (KyTeachersNight): Sukman
##    in Donat's fight, Valach on the MC's round (_start_valach, fight "valach").
## Each flag saves. A defeat of the MC loads the last save, as everywhere.
##
## The edge: a body that is hit while it stands on the gallery's edge band
## round the crater (EDGE_BAND), pushed towards the crater, or on a bridge,
## pushed off its side, falls to the floor below at the same place, onto the
## nearest open floor, and takes FALL_DAMAGE. The floor below the dormitories
## is the drill yard. A hacker who falls is out of the fight for
## HACKER_CLIMB_SECONDS and then comes back up his floor's near stairs; Donat,
## Olgra or Opto, when the player is not in them, come back up the same way
## after the same time; on the teachers' floor they come back through the near
## stairs' door into the hall. The body the player is in climbs the stairs itself.
## Štipki keeps his feet like a goat and never falls, and while Opto fights
## him nobody falls at all.
##
## The vents in the galleries (GEOMETRY) blow hot air on the cycle of
## the tube's vents (PhoenixStorm.Vent): whoever stands on one when it blows
## takes VENT_DAMAGE, as a hit from the vent, so a vent near the edge can blow
## a body off it.

const FLOORS := ["ky_dorms", "ky_classes", "ky_hall"]
## The floor each falls to.
const BELOW := {"ky_hall": "ky_classes", "ky_classes": "ky_dorms", "ky_dorms": "ky_yard"}
## Each floor's crater, in its room's pixels: the centre "c", the radii "r", the
## bridge (an empty Rect2 where there is none) and the vents with their phase
## on the vents' cycle. The teachers' hall comes from
## tools/create_phoenix_ky_teachers.py (CENTRE, CRATER_R, BRIDGE, VENTS), and the
## dormitory hall and the great hall are drawn to the same measures (the great
## hall without the bridge).
const GEOMETRY := {
	"ky_dorms": {"c": Vector2(220, 174), "r": Vector2(128, 80), "bridge": Rect2(84, 163, 272, 22),
		"vents": [[Vector2(220, 288), 0.0], [Vector2(340, 110), 1.6], [Vector2(110, 240), 2.8]]},
	"ky_classes": {"c": Vector2(220, 174), "r": Vector2(128, 80), "bridge": Rect2(84, 163, 272, 22),
		"vents": [[Vector2(220, 288), 0.0], [Vector2(340, 110), 1.6], [Vector2(110, 240), 2.8]]},
	"ky_hall": {"c": Vector2(220, 174), "r": Vector2(128, 80), "bridge": Rect2(),
		"vents": [[Vector2(220, 288), 0.0], [Vector2(340, 110), 1.6], [Vector2(110, 240), 2.8]]},
}
## How far out from the crater's rim the edge reaches, as a share of the radii.
const EDGE_BAND := 1.16
## How much of a hit's push has to point into the crater for the body to fall.
const EDGE_PUSH := 0.3
const BRIDGE_PUSH := 0.5
const FALL_DAMAGE := 6
const HACKER_CLIMB_SECONDS := 4.0
const VENT_DAMAGE := 6
## The pairs that start when the party comes onto their floor: kind and room
## pixel. The teachers' floor's pair, Ie and Kapa, stands at the far stairs
## door with a squad, and KyTeachersNight starts that fight (FAR_HACKERS).
const PAIRS := {
	"ky_dorms": [["hutsul", Vector2(44, 158)], ["csikos", Vector2(44, 192)]],
}
## The school's guards who did not go down to the yard, in twos and threes in
## the side rooms: the area, the post, and each guard's kind and place, in the
## area's pixels. They stand still until the player comes within POST_REACH of
## their post, then come at the party; on the dormitory floor they come as
## soon as the party is in their room (KyDormsNight.ROOM_POSTS). Each one down sets the flag
## "kyguard_<post>_<n>" and stays down. They are not there while the player is Opto.
const POSTS := {
	"dorms_boots": ["ky_dm_boots", Vector2(68, 56), [["ky_guard", Vector2(44, 62)], ["breecian_archer", Vector2(96, 62)]]],
	"dorms_wash": ["ky_dm_wash", Vector2(96, 76), [["breecian_swordsman", Vector2(60, 76)], ["ky_guard", Vector2(132, 76)]]],
	"classes_records": ["ky_cl_records", Vector2(52, 62), [["ky_guard", Vector2(40, 46)], ["ky_guard", Vector2(70, 78)]]],
	"classes_store": ["ky_cl_store", Vector2(52, 60), [["breecian_swordsman", Vector2(52, 44)], ["breecian_archer", Vector2(80, 50)]]],
	"classes_maps": ["ky_cl_maps", Vector2(78, 70), [["ky_sergeant", Vector2(46, 80)], ["ky_guard", Vector2(110, 80)]]],
	"hall_dining": ["ky_gh_dining", Vector2(126, 84), [["ky_guard", Vector2(126, 66)], ["breecian_swordsman", Vector2(60, 102)], ["ky_guard", Vector2(190, 102)]]],
	"hall_chapel": ["ky_gh_chapel", Vector2(117, 70), [["breecian_archer", Vector2(117, 46)], ["ky_guard", Vector2(16, 96)]]],
}
const POST_REACH := 110.0
## The teachers who stayed in their rooms: id, area, title, art, the area's pixel, lines in turn.
const TEACHERS := [
	["geography", "ky_cl_maps", "Geography Master", "citizen_3.png", Vector2(128, 86), [
		"(He keeps his eyes on his marking.) If you are going to shoot me, do it quietly. I have forty essays on the Glorious Annexation to finish.",
		"The map in the map room is wrong, you know. Breecia is not that big. I was told to draw it that big.",
	]],
	["hiding", "ky_cl_study", "Junior Teacher", "citizen_5.png", Vector2(70, 76), [
		"(Crouched by the table.) I am not here. I only teach handwriting. Handwriting has no politics.",
		"(Still crouching.) The seniors are worse than the guards. Do not let them get you near the edge.",
	]],
	["headmaster", "ky_gh_headmaster", "Headmaster", "minister_interior.png", Vector2(90, 36), [
		"(He does not stand up.) You will find nothing here. Every record of every child is in the President's hands, and the President has very long hands.",
		"Olgra. Number two hundred and six. You never could stand straight in line.",
	]],
]
const PAIR_FLAGS := {"ky_dorms": "storm_floor_dorms", "ky_classes": "storm_floor_classes"}
## Where Valach jumps the crater from, by the far stairs door (pixels of the
## teachers' hall).
const VALACH_FROM := Vector2(392, 174)
## How near the controlled body comes to the bridge's far end for Štipki to step out.
const STIPKI_REACH := 70.0
## How near the MC comes to Opto on the dormitory bridge for the meeting.
const MEETING_REACH := 56.0
## Where a body that fell comes back up onto each floor: the near stairs.
const STAIRHEADS := {"ky_dorms": "kdmh_near_stairs_at", "ky_classes": "kclh_near_stairs_at", "ky_hall": "kghh_near_stairs_at"}
## Where the MC, Donat and Olgra wait in the teachers' hall during Opto's part,
## and where the MC stands when the fight with Valach and Sukman starts again.
const HALL_WAIT := "kcl_wait_at"
## The doors Opto may use in his part: the far side, the dining hall and the seniors' corridor.
const OPTO_DOORS := ["opto_room_door", "kyh_opto", "kghh_far_stairs", "kghr_far_stairs", "kyh_down_e",
	"kghh_dining", "kghr_dining", "kghd_dining_far_stairs", "kghd_far_stairs_dining", "kghh_seniors", "kghr_seniors", "kcl_up_e", "kclr_far_stairs", "kclh_far_stairs",
	"kcl_down_e", "kdorm_up_e", "kdmr_far_stairs", "kdmh_far_stairs"]
## A door bolted on one side: how far its blocked cells reach along the passage
## and across it, in world pixels.
const BOLT_DEPTH := 8.0
const BOLT_WIDTH := 16.0
## The bolted doors between the dormitory floor's areas (create_phoenix_ky_dorms.py
## BOLTS) and the great hall floor's (create_ky_great_hall_concept.py HALL_DOORS
## and LINKS): the door's id, then its spots on the two sides, the bolt side first.
## A "kbolt_" door opens from the bolt side and stays open (the flag
## "<id>_open"); a "kshut_" door is bolted on both sides and never opens.
const AREA_BOLTS := {
	"kbolt_dorms_1": ["kdmr_matron", "kdmh_matron"],
	"kbolt_dorms_2": ["kdm_linen_cooler", "kdm_cooler_linen"],
	"kshut_dorms_1": ["kdmh_cooler", "kdmr_cooler"],
	"kshut_dorms_2": ["kdm_matron_near_stairs", "kdm_near_stairs_matron"],
	"kbolt_great_hall_1": ["kghr_headmaster", "kghh_headmaster"],
	"kbolt_great_hall_2": ["kghd_kitchen_chapel", "kghd_chapel_kitchen"],
	"kbolt_great_hall_3": ["kghd_dining_far_stairs", "kghd_far_stairs_dining"],
	"kshut_great_hall_1": ["kghh_kitchen", "kghr_kitchen"],
	"kshut_great_hall_2": ["kghd_trophies_near_stairs", "kghd_near_stairs_trophies"],
}

## A door bolted on one side (create_phoenix_ky_floors.py, the markers
## kbolt_<floor>_<n> and kbolt_<floor>_<n>_side). It is shut, and its cells are
## blocked, until somebody on the bolt side draws the bolt; then it stays open
## (the flag "<id>_open").
class BoltDoor extends Node2D:
	var id := ""
	## From the door towards its bolt side.
	var along := Vector2.RIGHT
	var open := false

	func _draw() -> void:
		if open:
			return
		var across := Vector2(-along.y, along.x)
		var half := PhoenixCrater.BOLT_WIDTH + 2.0
		var depth := 5.0
		var outline := PackedVector2Array([across * half + along * depth, -across * half + along * depth,
			-across * half - along * depth, across * half - along * depth, across * half + along * depth])
		draw_colored_polygon(outline.slice(0, 4), Color("54362a"))
		draw_line(across * (half - 3.0), -across * (half - 3.0), Color("7a5034"), 4.0)
		draw_polyline(outline, Color("140f17"), 2.0)
		# The bolt, on its own side.
		draw_line(across * 3.0 + along * (depth + 1.5), across * 12.0 + along * (depth + 1.5), Color("969aa6"), 3.0)
		draw_circle(across * 12.0 + along * (depth + 1.5), 2.0, Color("969aa6"))

var world: PhoenixWorld
var storm: PhoenixStorm
## Untyped: a beaten hacker is freed while still in the list.
var hackers: Array = []
var stipki: KudStipki
var vents := {}
var fight_floor := ""
var _scene_on := false
var _opto_part := false
var _opto_down := false
## The party member the player is in a solo part ("mc", "donat", "olgra" or
## "opto"; start_solo), or "" while the player has the whole party.
var solo := ""
var _solo_down := Callable()
var _solo_doors: Array = []
var _solo_refuse: Array = []
var _solo_company: Array = []
var _fallen := {}
## The doors bolted on one side, by id.
var doors := {}
## Post id -> the guards spawned there.
var post_guards := {}
var teachers := {}
## Opto's night walk on the great hall floor: the guarded door, the dining hall, Cucha.
var night: KyGreatHallNight
## The night on the dormitory floor: the barricade, Tibi, the hall guards, the matron.
var dorms: KyDormsNight
## The teachers' floor after Ie and Kapa: the guide, the library, the squad at the far stairs.
var teachers_night: KyTeachersNight

func _init(owner_storm: PhoenixStorm = null) -> void:
	storm = owner_storm
	world = owner_storm.world if owner_storm != null else null

func _ready() -> void:
	for room: String in FLOORS:
		var list: Array = []
		for entry: Array in GEOMETRY[room]["vents"]:
			var vent := PhoenixStorm.Vent.new()
			vent.phase = float(entry[1])
			vent.global_position = _room_world(room, entry[0])
			vent.z_index = 50
			vent.visible = false
			world.add_child(vent)
			list.append(vent)
		vents[room] = list
	for id: String in world.markers:
		if id.begins_with("kbolt_") and not id.ends_with("_side"):
			var door := BoltDoor.new()
			door.id = id
			door.name = "Door_" + id
			door.global_position = world.marker(id)
			door.along = (world.marker(id + "_side") - door.global_position).normalized()
			door.z_index = 100 + int(door.global_position.y)
			world.add_child(door)
			doors[id] = door
	sync_doors()
	night = KyGreatHallNight.new(self)
	night.name = "GreatHallNight"
	add_child(night)
	dorms = KyDormsNight.new(self)
	dorms.name = "DormsNight"
	add_child(dorms)
	teachers_night = KyTeachersNight.new(self)
	teachers_night.name = "TeachersNight"
	add_child(teachers_night)

# ---------- the guards in the side rooms, and the teachers ----------

func _posts_on() -> bool:
	return on() and not opto_part()

func _sync_posts() -> void:
	if not _posts_on():
		_clear_posts()
		return
	for post: String in POSTS:
		if post_guards.has(post):
			continue
		var entry: Array = POSTS[post]
		var list: Array = []
		var guards: Array = entry[2]
		for i in guards.size():
			var flag := "kyguard_%s_%d" % [post, i]
			if world.has_flag(flag):
				continue
			var kind := String(guards[i][0])
			var enemy := Enemy.new()
			enemy.name = "KyPost_%s_%d" % [post, i]
			enemy.configure(kind, PhoenixWorld.ART + String(PhoenixStorm.YARD_GUARD_ART[kind]), world._walkable(_room_world(String(entry[0]), guards[i][1])), "story_kypost_%s_%d" % [post, i])
			if kind == "ky_sergeant":
				enemy.modulate = Color(0.85, 0.8, 1.0)
			enemy.hold_ground = kind == "breecian_archer"
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			enemy.defeated.connect(func(_id: String) -> void: world.set_flag(flag))
			world.actors_root.add_child(enemy)
			list.append(enemy)
		post_guards[post] = list

func _clear_posts() -> void:
	for post: String in post_guards:
		for enemy in post_guards[post]:
			if is_instance_valid(enemy):
				enemy.queue_free()
	post_guards.clear()

## Wakes a post's guards when the controlled body comes near it on its floor.
func _step_posts() -> void:
	var body := world.controlled_actor()
	if body == null:
		return
	for post: String in post_guards:
		var entry: Array = POSTS[post]
		var room := String(entry[0])
		if body.global_position.distance_to(_room_world(room, entry[1])) > POST_REACH or not _inside(room):
			continue
		for enemy in post_guards[post]:
			if is_instance_valid(enemy) and enemy.process_mode == Node.PROCESS_MODE_DISABLED:
				enemy.process_mode = Node.PROCESS_MODE_INHERIT
				enemy.state = Enemy.State.CHASE

func _sync_teachers() -> void:
	for row: Array in TEACHERS:
		var id := String(row[0])
		if not teachers.has(id):
			var figure := StationStaff.new()
			figure.name = "KyTeacher_" + id
			figure.configure("phoenix:ky_teacher_" + id, String(row[2]), PhoenixWorld.ART + String(row[3]), world._walkable(_room_world(String(row[1]), row[4])))
			world.actors_root.add_child(figure)
			figure.service_requested.connect(func(_sid: String, _title: String) -> void:
				world._tell(String(row[2]), world.next_line("ky_teacher_" + id, row[5])))
			teachers[id] = figure
		world._show(teachers[id], _posts_on())

# ---------- the bolted doors ----------

## Shuts the doors still bolted and opens the ones somebody unbolted.
func sync_doors() -> void:
	for id: String in doors:
		var door: BoltDoor = doors[id]
		var open := world.has_flag(id + "_open")
		door.open = open
		door.queue_redraw()
		var loader := world.tiled_loader
		if open:
			loader.remove_runtime_group("door_" + id)
		elif not loader.has_group("door_" + id):
			loader.add_runtime_group("door_" + id, _door_cells(door))
		var spot: Node = world._spots.get(id)
		if spot != null:
			if open:
				spot.remove_from_group("interactable")
			elif not spot.is_in_group("interactable"):
				spot.add_to_group("interactable")

func _door_cells(door: BoltDoor) -> Array[Vector2i]:
	var size := Vector2(world.tiled_loader.tile_size)
	var across := Vector2(-door.along.y, door.along.x)
	var out: Array[Vector2i] = []
	var reach := BOLT_WIDTH + BOLT_DEPTH
	var first := ((door.global_position - Vector2(reach, reach)) / size).floor()
	var last := ((door.global_position + Vector2(reach, reach)) / size).floor()
	for x in range(int(first.x), int(last.x) + 1):
		for y in range(int(first.y), int(last.y) + 1):
			var offset := (Vector2(x, y) + Vector2(0.5, 0.5)) * size - door.global_position
			if absf(offset.dot(door.along)) <= BOLT_DEPTH and absf(offset.dot(across)) <= BOLT_WIDTH:
				out.append(Vector2i(x, y))
	return out

## Somebody tries door `id`: a door bolted on one side opens from that side; a
## door bolted on both sides never does.
func try_door(id: String) -> void:
	if id.begins_with("kshut_"):
		world._tell("", "Bolted on this side. You draw the bolt and the door still will not give: it is bolted on the other side as well.")
		return
	var door: BoltDoor = doors.get(id)
	if door == null or door.open:
		return
	var at := world.controlled_actor().global_position
	var side := world.marker(id + "_side")
	if at.distance_to(side) < at.distance_to(door.global_position * 2.0 - side):
		world.set_flag(id + "_open")
		sync_doors()
		GameState.notify("You draw the bolt. The door swings open, and stays open.")
	else:
		world._tell("", "Bolted from the other side.")

## Spot `id` is one side of a door in AREA_BOLTS. True when the door stays shut
## (after telling why); false when the party may go through, which unbolts a
## "kbolt_" door from its bolt side.
func _bolted(id: String) -> bool:
	for door: String in AREA_BOLTS:
		var ends: Array = AREA_BOLTS[door]
		if not ends.has(id):
			continue
		if door.begins_with("kshut_"):
			try_door(door)
			return true
		if world.has_flag(door + "_open"):
			return false
		if ends[0] == id:
			world.set_flag(door + "_open")
			GameState.notify("You draw the bolt. The door swings open, and stays open.")
			return false
		world._tell("", "Bolted from the other side.")
		return true
	return false

# ---------- the state ----------

func on() -> bool:
	return storm.active() and world.has_flag("storm_yard_won")

## While the player is Opto, from the crash to Štipki's leap.
func opto_part() -> bool:
	return on() and world.has_flag("storm_opto_out") and not world.has_flag("storm_stipki")

## Opto waits on the dormitory floor's bridge for the MC.
func opto_waiting() -> bool:
	return on() and world.has_flag("storm_stipki") and not world.has_flag("storm_opto")

func fighting() -> bool:
	return fight_floor != ""

## The floor the fight is on.
func fight_room() -> String:
	return "ky_classes" if fight_floor == "valach" else fight_floor

func status() -> String:
	var dark := dorms.status()
	if dark != "":
		return dark
	var teaching := teachers_night.status()
	if teaching != "":
		return teaching
	if opto_waiting():
		return "Štipki is gone. Opto waits on the bridge of the dormitory floor, and Olgra with the children in the hall. Down the near stairs from the teachers' floor to them."
	if world.has_flag("storm_opto_out"):
		return "You are Opto. Out of your room and down the far stairs to the teachers' floor, where the others are. Keep off the edge: a hit there knocks you to the floor below."
	if world.has_flag("storm_floor_dorms"):
		return "Up the near stairs to the teachers' floor. Two hackers wait there; a hit at the edge of the crater knocks you to the floor below."
	return "The drill yard is taken and Olgra has the keys. Up the west stairs to the dormitory floor, round the crater. The school's hackers wait on the galleries, in pairs. A hit at the edge of the crater knocks you to the floor below; keep off the vents when they glow."

## Puts everyone where the story has them; PhoenixStorm.sync calls it.
func sync() -> void:
	var here_on := on()
	# A load before the crater floors (the yard, the tube) ends any solo part.
	if solo != "" and not here_on:
		end_solo()
	if fighting() and not _fight_belongs():
		clear_fight()
	if stipki != null and not opto_part():
		_clear_stipki()
	for room: String in vents:
		for vent: PhoenixStorm.Vent in vents[room]:
			vent.visible = here_on
	sync_doors()
	_sync_posts()
	_sync_teachers()
	night.sync()
	dorms.sync()
	teachers_night.sync()
	var figure := storm._opto_figure
	world._show(figure, opto_waiting())
	figure.remove_from_group("interactable")
	if opto_waiting():
		figure.global_position = _room_world("ky_dorms", crater_centre("ky_dorms"))
		figure.z_index = 100 + int(figure.global_position.y)

## The fight running now still belongs to the flags (a load can take them back).
func _fight_belongs() -> bool:
	if not on():
		return false
	if fight_floor == "valach":
		return teachers_night.valach_due()
	return PAIR_FLAGS.has(fight_floor) and not world.has_flag(PAIR_FLAGS[fight_floor])

## Plays the step a load lands in; PhoenixStorm.resume calls it.
func resume() -> void:
	_scene_on = false
	# A solo part is not saved: whoever owns the part the load lands in starts it again below.
	if solo != "":
		end_solo()
	_clear_posts()
	_sync_posts()
	dorms.resume()
	if not on():
		return
	if dorms.olgra_waiting():
		dorms.place_olgra_waiting()
		dorms.mc_with_donat()
	if opto_part():
		_start_opto_part()
	elif dorms.olgra_part():
		dorms.start_olgra()
	elif teachers_night.running():
		teachers_night.resume()

# ---------- talk ----------

func talk_olgra() -> String:
	if opto_waiting():
		return "He is on the dormitory bridge. Go and get him."
	if world.has_flag("storm_stipki"):
		return "Štipki ran to Gregorio. He will know we are here before we reach him."
	if world.has_flag("storm_floor_dorms"):
		return "Ie used to drag us back into line with that crook. Keep away from the edge when she aims."
	return world.next_line("olgra_storm_keys", [
		"The children are on the dormitory floor, up the west stairs. Opto's room is at the top, off the great hall floor.",
		"No railings. The seniors used to dare each other to walk the edge. Keep your back to the wall.",
	])

# ---------- the places ----------

## Handles a spot on the crater floors. True when it did something.
func use_spot(id: String) -> bool:
	if night.use_spot(id):
		return true
	if dorms.use_spot(id):
		return true
	if teachers_night.use_spot(id):
		return true
	if _bolted(id):
		return true
	if not on():
		return false
	if opto_part() and id == "kcl_down_e" and stipki != null:
		GameState.notify("Not with Štipki on the bridge.")
		return true
	# During a fight the doors of its floor are shut; a body knocked to the floor below climbs back.
	if fighting() and PhoenixWorld.LINKS.has(id) and world.area() == fight_room():
		GameState.notify("Not with the hackers on the gallery.")
		return true
	match id:
		"kdorm_up_w", "kdorm_up_e":
			if not world.has_flag("storm_floor_dorms"):
				GameState.notify("Not with the hackers on the gallery.")
				return true
		"kcl_up_w", "kcl_up_e":
			if not world.has_flag("storm_stipki") and not opto_part():
				world._tell("Olgra", "Not up yet. The dormitories first, and the hackers on this floor.")
				return true
		"kdorm_wash":
			world._tell("", "A long trough of cold water and a row of hooks, one towel on each, folded the same way.")
			return true
		"kcl_classroom", "kcl_classroom_2":
			world._tell("", "Rows of desks facing a portrait of Gregorio. On the board, in chalk: THE PRESIDENT IS OUR FATHER. THE STATE IS OUR MOTHER.")
			return true
		"kcl_teachers":
			world._tell("", "The teachers' room: a samovar gone cold, a stack of marked exercise books, and a cane on a hook by the door.")
			return true
		"kcl_teachers_2":
			world._tell("", "The instructors' room: a whistle on a nail, a pot of cold tea, and a timetable on the wall that starts at five in the morning.")
			return true
	return _solo_door(id)

## Through a door in Opto's part: only Opto goes, the others stay where they wait.
func _move_opto(to: Vector2) -> void:
	var opto := world.party_opto
	if not is_instance_valid(opto):
		return
	opto.place(world._walkable(to))
	opto.velocity = Vector2.ZERO
	world.refresh_camera()
	var ui := world._ui()
	if ui != null:
		ui.refresh_location()

# ---------- the floors ----------

func _physics_process(delta: float) -> void:
	if not on():
		return
	var ui := world._ui()
	if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
		return
	_step_vents(delta)
	_step_edges()
	_step_fallen(delta)
	if _scene_on:
		return
	var here := world.area()
	_step_posts()
	if fighting():
		teachers_night.step_fight(delta)
		if fight_floor != "valach" and KyHackers.standing(get_tree()).is_empty() and not dorms.holds_fight(fight_floor) and not teachers_night.holds_fight(fight_floor):
			_pair_won(fight_floor)
		elif fight_floor == "valach" and KyHackers.standing(get_tree()).is_empty():
			_valach_won()
		return
	if opto_part():
		night.step(delta)
		_step_opto_part()
		return
	teachers_night.step(delta)
	for room: String in PAIRS:
		if here == room and _inside(room) and not world.has_flag(PAIR_FLAGS[room]) and (dorms.pair_ready() if room == "ky_dorms" else world.has_flag("storm_floor_dorms")):
			_pair_intro(room)
			return
	if opto_waiting() and here == "ky_dorms":
		if world.controlled_actor().global_position.distance_to(storm._opto_figure.global_position) <= MEETING_REACH:
			_meeting()

## True when the controlled body is inside `room` itself (area() reaches a little past it).
func _inside(room: String) -> bool:
	return (world.area_rects[room] as Rect2).has_point(world.controlled_actor().global_position)

func _room_world(room: String, at: Vector2) -> Vector2:
	return (world.area_rects[room] as Rect2).position + at * PhoenixStorm.ROOM_SCALE

## The centre of the crater on `room`, in its pixels.
static func crater_centre(room: String) -> Vector2:
	return GEOMETRY[room]["c"]

static func crater_radii(room: String) -> Vector2:
	return GEOMETRY[room]["r"]

## The bridge across the crater on `room`, in its pixels; an empty Rect2 where there is none.
static func bridge(room: String) -> Rect2:
	return GEOMETRY[room]["bridge"]

## The far (east) end of the teachers' floor's bridge, in the hall's pixels.
static func bridge_far_end() -> Vector2:
	return Vector2(bridge("ky_classes").end.x, crater_centre("ky_classes").y)

## True when Štipki can land at `spot` from `at` (his goat leap, his Raised
## Ground): on the same floor, not over the crater and not on its edge band;
## on a bridge, only well inside its rails.
func safe_landing(at: Vector2, spot: Vector2) -> bool:
	var room := _room_of(at)
	if room == "" or _room_of(spot) != room:
		return room == ""
	var origin := (world.area_rects[room] as Rect2).position
	var rp := (spot - origin) / PhoenixStorm.ROOM_SCALE
	var deck := bridge(room)
	if deck.has_area() and deck.grow_individual(-4.0, -5.0, -4.0, -5.0).has_point(rp):
		return true
	var off := (rp - crater_centre(room)) / crater_radii(room)
	if off.length() <= EDGE_BAND + 0.08:
		return false
	# The path there must not cross the crater either.
	var mid := ((at + spot) * 0.5 - origin) / PhoenixStorm.ROOM_SCALE
	return ((mid - crater_centre(room)) / crater_radii(room)).length() > 1.0 or deck.has_point(mid)

func _room_of(at: Vector2) -> String:
	for room: String in FLOORS:
		if (world.area_rects[room] as Rect2).has_point(at):
			return room
	return ""

# ---------- the pairs ----------

func _pair_intro(room: String) -> void:
	_scene_on = true
	clear_fight()
	for entry: Array in PAIRS[room]:
		_spawn_hacker(String(entry[0]), _room_world(room, entry[1]), false)
	var lines: Array = dorms.pair_begins()
	world._scene(world._lines(lines), func() -> void:
		_scene_on = false
		_wake()
		fight_floor = room)

func _spawn_hacker(kind: String, at: Vector2, awake: bool = true) -> KyHackers.KyHacker:
	var foe := KyHackers.create(kind, world._walkable(at), "story_ky_" + kind)
	if not awake:
		foe.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(foe)
	foe.state = Enemy.State.CHASE
	hackers.append(foe)
	return foe

func _wake() -> void:
	for foe in hackers:
		if is_instance_valid(foe):
			foe.process_mode = Node.PROCESS_MODE_INHERIT

func clear_fight() -> void:
	for foe in hackers:
		if is_instance_valid(foe):
			foe.queue_free()
	hackers.clear()
	_fallen.clear()
	KyHackers.clear_effects(get_tree())
	fight_floor = ""

func _pair_won(room: String) -> void:
	clear_fight()
	world.set_flag(PAIR_FLAGS[room])
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	if room == "ky_dorms":
		world._scene(world._lines([
			["Olgra", "(Breathing hard, to herself.) That is the gallery. Now the matron and her keys, and then the children."],
		]), func() -> void: GameState.notify(status()))
		return
	# The teachers' floor goes on with the MC's round (KyTeachersNight), and ends in _crash_scene.
	teachers_night.far_won()

## A crash high on the far side, and Opto's part. `lines` replaces the scene's
## lines (KyTeachersNight.CRASH_LINES, after the squad at the far stairs).
func _crash_scene(lines: Array = []) -> void:
	_scene_on = true
	if lines.is_empty():
		lines = [
			["", "A crash, high up on the far side of the crater: a door bursts off its hinges on the great hall floor, and something small and bright rolls out onto the gallery."],
			["Donat", "(He squints up.) Is that... a ball?"],
			["Olgra", "That is Opto. And the near stairs are full of seniors coming down. (Feet on the stairs above them, and a song.) We hold here. He comes to us."],
		]
	world._scene(world._lines(lines), func() -> void:
		_scene_on = false
		world.set_flag("storm_opto_out")
		world.move_player(world._walkable(world.marker(HALL_WAIT)))
		world.capture_player_position()
		GameState.save_game(false)
		_start_opto_part()
		world._scene(world._lines([
			["Opto", "(Earlier, in his room, he had his ear to the door. Now he is through it.) They said I would be in the arena tonight. I don't think so."],
		]), func() -> void: GameState.notify(status())))

# ---------- solo parts ----------

## A party member by name: "mc" (the player's own body), "donat", "olgra" or "opto".
func member(who: String) -> CharacterBody2D:
	match who:
		"mc":
			return world.player
		"donat":
			return world.party_donat
		"olgra":
			return world.party_olgra
		"opto":
			return world.party_opto
	return null

## Starts a solo part: the player is `who` ("mc", "donat", "olgra" or "opto")
## and nobody else. `waits` maps the other members' names to the world position
## each waits at; one left out waits where he stands. The others hold there and
## cannot be taken over (keys 1-4 do nothing for them). `on_down` runs when
## `who` goes down, for a companion (the MC going down is the usual defeat).
## `doors` lists the PhoenixWorld.LINKS doors `who` may use (empty: every door);
## at any other `refuse` ([speaker, text]) is said. Through a door only `who`
## goes (move_solo), with `company`: the companions named in it follow `who`
## instead of waiting, and still cannot be taken over. The part is not saved:
## the owner starts it again on a load, after world._sync_party, which hands
## the whole party back.
func start_solo(who: String, waits: Dictionary = {}, on_down: Callable = Callable(), doors: Array = [], refuse: Array = [], company: Array = []) -> void:
	solo = who
	_solo_down = on_down
	_solo_doors = doors
	_solo_refuse = refuse
	_solo_company = company
	var party := world.party
	var body := member(who)
	if party == null or not is_instance_valid(body):
		return
	party.player_playable = true
	party.select(0)
	for name: String in ["mc", "donat", "olgra", "opto"]:
		var other := member(name)
		if name == who or not is_instance_valid(other) or (other != world.player and not party.companions.has(other)):
			continue
		if company.has(name) and other is RaidSoldier:
			party.set_playable(other as RaidSoldier, false)
			(other as RaidSoldier).set_order("follow")
			continue
		var at: Vector2 = world._walkable(waits[name]) if waits.has(name) else other.global_position
		other.velocity = Vector2.ZERO
		if other is RaidSoldier:
			var companion := other as RaidSoldier
			companion.place(at)
			companion.hold_at(at, "hold")
			party.set_playable(companion, false)
		else:
			other.global_position = at
	if body is RaidSoldier:
		var companion := body as RaidSoldier
		if companion.down:
			companion.revive(companion.max_health)
		party.set_playable(companion, true)
		party.select(party.companions.find(companion) + 1)
		# Leaving the MC's body sets it to follow (TravelParty.select); it waits instead.
		party.player_order = "hold"
		party.player_hold = world.player.global_position
		party.player_playable = false
		party.keep_control_when_down = true
	else:
		party.keep_control_when_down = false
		GameState.remember_player_position(world.player.global_position)
	if not party.everyone_down.is_connected(_on_solo_down):
		party.everyone_down.connect(_on_solo_down)
	world.refresh_camera()

## Ends the solo part: the player is the MC again, and everyone is playable and following.
func end_solo() -> void:
	solo = ""
	_solo_down = Callable()
	_solo_doors = []
	_solo_refuse = []
	_solo_company = []
	var party := world.party
	if party == null:
		return
	party.player_playable = true
	party.keep_control_when_down = false
	for companion: RaidSoldier in party.companions:
		if is_instance_valid(companion):
			party.set_playable(companion, true)
			companion.set_order("follow")
	party.player_order = "follow"
	party.select(0)
	world.refresh_camera()

## Through a door in a solo part only the body the player is in goes, with
## the company (start_solo); the others keep their places.
func move_solo(to: Vector2) -> void:
	var body := world.controlled_actor()
	if body is RaidSoldier:
		(body as RaidSoldier).place(world._walkable(to))
	else:
		body.global_position = world._walkable(to)
		GameState.remember_player_position(body.global_position)
	body.velocity = Vector2.ZERO
	for i in _solo_company.size():
		var other := member(String(_solo_company[i]))
		if other is RaidSoldier and other != body:
			(other as RaidSoldier).place(world._walkable(to + Vector2(-16 + 32 * (i % 2), 14)))
			other.velocity = Vector2.ZERO
	world.refresh_camera()
	var ui := world._ui()
	if ui != null:
		ui.refresh_location()

## A door in a solo part (use_spot): true when it is handled here.
func _solo_door(id: String) -> bool:
	if solo == "" or not PhoenixWorld.LINKS.has(id):
		return false
	if not _solo_doors.is_empty() and not _solo_doors.has(id):
		if _solo_refuse.size() == 2:
			world._tell(_solo_refuse[0], _solo_refuse[1])
		return true
	move_solo(world.marker(PhoenixWorld.LINKS[id]))
	return true

func _on_solo_down() -> void:
	if solo != "" and _solo_down.is_valid():
		_solo_down.call()

# ---------- Opto's part ----------

func _start_opto_part() -> void:
	_opto_part = true
	_opto_down = false
	_clear_stipki()
	night.reset()
	world._sync_party()
	var party := world.party
	var opto := world.party_opto
	if party == null or not is_instance_valid(opto):
		return
	opto.halve_when_controlled = false
	if opto.down:
		opto.revive(opto.max_health)
	opto.health = opto.max_health
	opto._refresh_health_bar()
	var wait := world._walkable(world.marker(HALL_WAIT))
	party.player_playable = true
	party.select(0)
	# Everyone else waits in the teachers' hall, where the move puts them;
	# Olgra stays with the children in the dormitory hall.
	world.move_player(wait)
	if dorms.olgra_waiting():
		dorms.place_olgra_waiting()
	opto.place(world._walkable(world.marker("opto_room_sits")))
	start_solo("opto", {}, _on_opto_down, OPTO_DOORS,
		["Opto", "(To himself.) Not that way. The near stairs are full of seniors. Down the far side."])

## Hands the player back the MC's body and the party as before.
func _end_opto_part() -> void:
	_opto_part = false
	night.clear()
	end_solo()
	if is_instance_valid(world.party_opto):
		world.party_opto.halve_when_controlled = true

func _step_opto_part() -> void:
	if not _opto_part:
		_start_opto_part()
		return
	var opto := world.party_opto
	if not is_instance_valid(opto) or _opto_down:
		return
	if stipki == null and _room_of(opto.global_position) == "ky_classes" and opto.global_position.distance_to(_room_world("ky_classes", bridge_far_end())) <= STIPKI_REACH:
		_stipki_scene()
		return
	if stipki != null and is_instance_valid(stipki) and stipki.health <= stipki.floor_health():
		_stipki_leaves()

func _stipki_scene() -> void:
	_scene_on = true
	stipki = KudStipki.create(world._walkable(_room_world("ky_classes", crater_centre("ky_classes"))), "storm_stipki")
	stipki.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(stipki)
	world._scene(world._lines([
		["", "Halfway across the bridge of the teachers' floor stands Štipki of the KUD, his bow strung, a bottle on his belt."],
		["Štipki", "(Pleasantly.) The President's little guest, out of bed. Your friends are on the other side of this bridge, and I am in the middle of it."],
		["Opto", "(He swallows.) Then I'll go through the middle."],
	]), func() -> void:
		_scene_on = false
		if is_instance_valid(stipki):
			stipki.process_mode = Node.PROCESS_MODE_INHERIT
			stipki.focus_target = world.party_opto
		GameState.notify("Ball Run and Ball Roll are on G. Keep off the edges of the bridge."))

func _stipki_leaves() -> void:
	_scene_on = true
	if is_instance_valid(stipki):
		stipki.freeze()
	world._scene(world._lines([
		["Štipki", "(He lowers his bow and laughs.) Gregorio said you were soft. Gregorio is wrong about a lot of things lately."],
		["", "He steps onto the bare edge of the bridge, and leaps: down the crater wall from ledge to ledge, like a goat on a cliff, and is gone into the dark below."],
		["Opto", "(He looks across the bridge, to where the MC waits by the near stairs, then down.) The dormitories are down there. I'll go to them. I'll wait for you on the bridge."],
	]), func() -> void:
		_clear_stipki()
		world.set_flag("storm_stipki")
		_end_opto_part()
		world._sync_party()
		# The MC and Donat go down to the dormitory hall, where Olgra waits with the children.
		if dorms.olgra_waiting():
			dorms.place_olgra_waiting()
			dorms.mc_with_donat()
		world._sync_story()
		world.capture_player_position()
		GameState.save_game(false)
		_scene_on = false
		GameState.notify(status()))

func _on_opto_down() -> void:
	if not opto_part() or _opto_down:
		return
	_opto_down = true
	_opto_lost.call_deferred()

func _opto_lost() -> void:
	_scene_on = true
	world._scene(world._lines([
		["", "Opto goes down on the gallery. For a moment nothing moves but the heat over the crater."],
		["Opto", "(He gets up on one elbow.) ...Again. From the start."],
	]), func() -> void:
		_scene_on = false
		_start_opto_part()
		GameState.notify(status()))

func _clear_stipki() -> void:
	if is_instance_valid(stipki):
		stipki.queue_free()
	stipki = null

# ---------- Valach and Sukman ----------

## Valach jumps the crater at `at` (the MC on the near side of the teachers'
## floor) and fights him; KyTeachersNight starts it and takes the win.
func _start_valach(at: Vector2) -> void:
	clear_fight()
	var valach := _spawn_hacker("valach", _room_world("ky_classes", VALACH_FROM)) as KyHackers.Valach
	valach.leap_to(world._walkable(at + Vector2(40, 0)))
	fight_floor = "valach"

func _valach_won() -> void:
	clear_fight()
	teachers_night.valach_won()

## The reunion on the dormitory floor, a scene with no fight: the MC and
## Donat come down to the hall, where Olgra waits with the children of A, B
## and C, and Opto comes off the bridge. Opto is in the party again
## ("storm_opto"), everyone is playable, and storm._after_step ends the storm
## ("storm_done"). With the dormitories still shut (a save from before the
## squad split) Opto points at them instead, and they open afterwards.
func _meeting() -> void:
	_scene_on = true
	var lines: Array = [
		["", "Opto stands in the middle of the dormitory bridge, in a KinderYouth jacket too big for him, a scorch mark on one sleeve."],
		["Opto", "(He runs the last strides.) You came! They said you had gone away and were not coming back."],
		["MC", "Gregorio lied. Come on, we are leaving. All of us."],
	]
	if storm.dorms_open() == PhoenixStorm.DORMS.size():
		lines.append_array([
			["", "Along the gallery the children of A, B and C stand in pairs with their backs to the wall, and Olgra in front of them. Luka still has hold of her sleeve."],
			["Luka", "Is that the boy from upstairs? The President's guest?"],
			["Opto", "(He crouches down to him.) Just Opto. You're Luka. You cry at night; I could hear you through the floor."],
			["Luka", "...Only a bit."],
			["Donat", "(He looks along the line of children, and then at Olgra.) All of them, on your own."],
			["Olgra", "(She shrugs, and does not let go of Luka's hand.) I said they were mine to get out."],
		])
	else:
		lines.append_array([
			["Opto", "(He points at the doors.) Then them too. Luka is behind C. He cries at night."],
			["Olgra", "(She shows the keys.) Then we open them."],
		])
	world._scene(world._lines(lines), func() -> void:
		_scene_on = false
		var at := storm._opto_figure.global_position
		world.set_flag("storm_opto")
		end_solo()
		world._sync_party()
		if is_instance_valid(world.party_opto):
			world.party_opto.place(world._walkable(at))
		storm._after_step())

# ---------- the edge and the vents ----------

func _step_edges() -> void:
	for body in _edge_bodies():
		if not body.has_meta(GameState.HIT_FROM_META):
			continue
		var from: Vector2 = body.get_meta(GameState.HIT_FROM_META)
		body.remove_meta(GameState.HIT_FROM_META)
		var room := _room_of(body.global_position)
		# Nobody falls during Opto's fight with Štipki on the bridge.
		if room == "" or body == stipki or (stipki != null and is_instance_valid(stipki)):
			continue
		var push := body.global_position - from
		if push.length() < 0.5:
			continue
		if pushed_off(room, body.global_position, push.normalized()):
			_fall(body, room)

## True when a hit pushing along `push` (a unit vector) at world position `at`
## on `room` sends the body over the edge.
func pushed_off(room: String, at: Vector2, push: Vector2) -> bool:
	var rp := (at - (world.area_rects[room] as Rect2).position) / PhoenixStorm.ROOM_SCALE
	if bridge(room).has_point(rp):
		return absf(push.y) > BRIDGE_PUSH
	var off := (rp - crater_centre(room)) / crater_radii(room)
	if off.length() > EDGE_BAND:
		return false
	return push.dot(-off.normalized()) > EDGE_PUSH

func _edge_bodies() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("party_target"):
		if node is Node2D and (node as Node2D).visible:
			out.append(node as Node2D)
	for foe in hackers:
		if is_instance_valid(foe) and foe.health > 0 and foe.fallen_left <= 0.0:
			out.append(foe)
	return out

func _fall(body: Node2D, room: String) -> void:
	if body is KyHackers.KyHacker:
		var foe := body as KyHackers.KyHacker
		if foe is KyHackers.Valach and (foe as KyHackers.Valach).in_air():
			return
		foe.fallen_left = HACKER_CLIMB_SECONDS
		foe.visible = false
		_fallen[foe.get_instance_id()] = [foe, room, foe.collision_layer]
		foe.collision_layer = 0
		foe.remove_from_group("damageable")
		foe.shout("Aaa—!")
		return
	if fighting() and body is RaidSoldier and body != world.controlled_actor():
		_fallen[body.get_instance_id()] = [body, room, -1, HACKER_CLIMB_SECONDS]
	var to: Vector2 = world._walkable(below_point(room, body.global_position))
	if body is RaidSoldier:
		(body as RaidSoldier).place(to)
	else:
		body.global_position = to
	if body is CharacterBody2D:
		(body as CharacterBody2D).velocity = Vector2.ZERO
	if body == world.controlled_actor():
		world.refresh_camera()
		var ui := world._ui()
		if ui != null:
			ui.refresh_location()
		GameState.notify("Over the edge, down to the floor below.")
	if body.has_method("take_damage"):
		body.take_damage(FALL_DAMAGE, Vector2.ZERO)

## Where a body that falls at world position `at` on `room` lands on the floor
## below: the same place relative to the crater, scaled by the two craters'
## radii. The drill yard has no crater, so there the middle of the yard takes
## the crater's place.
func below_point(room: String, at: Vector2) -> Vector2:
	var below: String = BELOW[room]
	var under := world.area_rects[below] as Rect2
	var off := ((at - (world.area_rects[room] as Rect2).position) / PhoenixStorm.ROOM_SCALE - crater_centre(room)) / crater_radii(room)
	var centre := under.size / (2.0 * PhoenixStorm.ROOM_SCALE)
	var radii := under.size * (0.35 / PhoenixStorm.ROOM_SCALE)
	if GEOMETRY.has(below):
		centre = crater_centre(below)
		radii = crater_radii(below)
	return under.position + (centre + off * radii) * PhoenixStorm.ROOM_SCALE

func _step_fallen(delta: float) -> void:
	for key in _fallen.keys():
		var entry: Array = _fallen[key]
		if not is_instance_valid(entry[0]):
			_fallen.erase(key)
			continue
		if entry[0] is RaidSoldier:
			_step_fallen_ally(key, entry, delta)
			continue
		var foe := entry[0] as KyHackers.KyHacker
		if not is_instance_valid(foe):
			_fallen.erase(key)
			continue
		foe.fallen_left -= delta
		if foe.fallen_left > 0.0:
			continue
		_fallen.erase(key)
		var room: String = entry[1]
		foe.global_position = world._walkable(world.marker(STAIRHEADS[room]) + Vector2(16, 0))
		foe.collision_layer = int(entry[2])
		foe.add_to_group("damageable")
		foe.visible = true
		foe.state = Enemy.State.CHASE
		foe.shout("(Back up the stairs, ash on his clothes.) Not finished!")

## Donat, Olgra or Opto back up the stairs after a fall, unless the player has
## taken them over or the fight is over.
func _step_fallen_ally(key: int, entry: Array, delta: float) -> void:
	var ally := entry[0] as RaidSoldier
	entry[3] = float(entry[3]) - delta
	if not is_instance_valid(ally) or ally == world.controlled_actor() or not fighting():
		_fallen.erase(key)
		return
	if float(entry[3]) > 0.0:
		return
	_fallen.erase(key)
	ally.place(world._walkable(world.marker(STAIRHEADS[entry[1]]) + Vector2(16, 0)))

func _step_vents(delta: float) -> void:
	var here := _room_of(world.controlled_actor().global_position)
	for room: String in vents:
		for vent: PhoenixStorm.Vent in vents[room]:
			var before := vent.state()
			vent.clock += delta
			var now := vent.state()
			if now != before or now != "quiet":
				vent.queue_redraw()
			if now != "spit":
				vent.burned = false
				continue
			if vent.burned or room != here:
				continue
			vent.burned = true
			for body in _edge_bodies():
				if body.global_position.distance_to(vent.global_position) <= PhoenixStorm.VENT_REACH and body.has_method("take_damage"):
					body.take_damage(VENT_DAMAGE, vent.global_position)
