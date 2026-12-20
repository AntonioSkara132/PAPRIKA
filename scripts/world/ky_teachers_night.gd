class_name KyTeachersNight
extends Node

## The teachers' floor at night (asked for 2026-11-28, reordered for the squad
## split the same day). Olgra takes the dormitory floor alone; the MC and Donat
## wait on the near stairs of this floor until her floor is clear
## (KyDormsNight.OLGRA_DONE). Then the player comes out into the teachers' hall.
##
## The story, in order, each step a saved flag:
## 1. storm_cl_arrive: out on the gallery. Across the crater, at the far stairs
##    door, Ie, Kapa and Sukman stand with a squad of soldiers and a sergeant
##    (FAR_HACKERS, SQUAD). Donat says to leave them to him and runs across the
##    bridge. The player is Donat, alone; the MC waits on the near stairs. All of
##    them come at him at once, and Sukman sings the anthem behind them: every
##    hacker near her hits harder while she sings (KyHackers.SING_SHARE).
## 2. storm_floor_classes: Ie, Kapa, Sukman and the squad are down
##    (PhoenixCrater._pair_won sets it and calls far_won). The far stairs door is
##    barred from inside, and Donat stays to keep it. The player is the MC again,
##    alone from here on.
## 2b. storm_cl_valach: a whoop from the far gallery, and Valach jumps the crater
##    at the MC (PhoenixCrater._start_valach, fight "valach"). The MC fights him
##    alone on the near side; a hit at the edge still knocks either of them to the
##    floor below. Down, Valach sets the flag (valach_won).
## 3. storm_cl_guide: the Junior Teacher from the teachers' study runs out and begs
##    to come along as a hostage and guide. He follows the MC and says the way round
##    goes through the library, the back stacks, classroom 2 and the map room.
## 4. storm_cl_password: the night password is pinned inside a file cabinet in the
##    records room (look at the files). The librarian lets nobody through the
##    library's back stacks at night without it.
## 5. storm_cl_library: the librarian unlocks the door from the library to
##    classroom 2. At once the Junior Teacher turns on the MC: he is Ječerma, a
##    KinderYouth hacker, and he fights in the library.
## 6. storm_cl_jecerma: Ječerma is down. The MC goes on alone through classroom 2
##    and the map room into the far stairs room.
## 7. storm_cl_met: the MC lifts the bar off the far stairs door and comes out to
##    Donat, who has been waiting. PhoenixCrater._crash_scene runs with
##    CRASH_LINES: Opto's crash, and Opto's part starts as before.
##
## Donat's fight was left hard on purpose: the user chose, 2026-11-29, to have
## all three hackers and the five soldiers come at once with Donat at his usual
## health, rather than make Kapa wait or raise Donat's health.
##
## Donat's fight comes first because the arrival scene puts the squad in view and
## Donat goes straight at it. The MC's round ends at the door Donat is keeping, so
## the two meet there with the fight already won and neither part depends on the
## other while it is played.
##
## While the player is Donat or the MC alone, the other waits where he is and
## cannot be taken over (PhoenixCrater.start_solo: _donat_alone, _mc_alone). Doors
## move only the body the player is in (PhoenixCrater.move_solo), and the stairs
## up and down stay shut until the two meet. After the meeting the MC has Donat
## with him again (KyDormsNight.mc_with_donat) until Opto's part.
##
## On the side, during the MC's round:
## - Opanak waits inside the map room's back wall (OPANAK_WALL). A faint shimmer
##   on the wall is the only sign. Looking at the map brings him out behind the
##   MC, with a stab (ambush_damage). A blow on the shimmer first brings him out
##   early, with no stab, into a normal fight. storm_cl_opanak when he is down.
## - The drill instructor in the instructors' room fights like a sergeant when the
##   MC comes near him. storm_cl_instructor when he is down.
## - Tripwires (WIRES) in the records room and the store, with a bell on the end:
##   the body the player is in crossing one rings it, and the nearest guard post
##   that still has guards waiting sends them in. A wire can be cut first ("Cut
##   the wire"). storm_cl_wire_<room> once it is rung or cut.
## - A loose floor plank (PLANKS) over a vent in each of those two rooms, lighter
##   than the boards round it, with a red glow at its edges: whoever steps on it is
##   burned for PLANK_DAMAGE.
## If the MC is beaten in the round, he gets up again at the door of the room he
## was beaten in, and whoever beat him is back at full health.
##
## The hall is dark from Olgra's floor clear to Opto's crash, as the dormitory floor's
## hall is (KyDormsNight.DARK, drawn under the hackers' warnings). Fixed lights
## (LIGHTS) burn where the fights are: two torches at the far stairs door, a lamp
## at the near stairs, a torch at each room's door, and the crater's glow.
##
## Ječerma and Opanak are KyHackers.KyHacker subclasses but not in
## KyHackers.GROUP: the crater's pair fights count that group. Ie and Kapa are in
## it, and the crater runs their fight (fight_floor "ky_classes", the falls off
## the gallery); holds_fight keeps it going while any of the squad stands, and
## step_fight runs every frame of it.

const HALL := "ky_classes"
const NEAR_ROOM := "ky_cl_near_stairs"
const LIBRARY := "ky_cl_library"
const MAPS := "ky_cl_maps"
const RECORDS := "ky_cl_records"
const STORE := "ky_cl_store"
const INSTRUCTORS := "ky_cl_instructors"
const FAR_ROOM := "ky_cl_far_stairs"

const ARRIVE_FLAG := "storm_cl_arrive"
## Set by PhoenixCrater._pair_won (PAIR_FLAGS) when Ie, Kapa and the squad are down.
const FAR_FLAG := "storm_floor_classes"
const GUIDE_FLAG := "storm_cl_guide"
const PASSWORD_FLAG := "storm_cl_password"
const LIBRARY_FLAG := "storm_cl_library"
const JECERMA_FLAG := "storm_cl_jecerma"
const MET_FLAG := "storm_cl_met"
const OPANAK_FLAG := "storm_cl_opanak"
## Set when Valach is down in the MC's round.
const VALACH_FLAG := "storm_cl_valach"
const INSTRUCTOR_FLAG := "storm_cl_instructor"
## The flags this floor sets itself (FAR_FLAG is the crater's).
const FLAGS := [ARRIVE_FLAG, VALACH_FLAG, GUIDE_FLAG, PASSWORD_FLAG, LIBRARY_FLAG, JECERMA_FLAG, MET_FLAG, OPANAK_FLAG,
	INSTRUCTOR_FLAG, "storm_cl_wire_records", "storm_cl_wire_store"]

const GROUP := "ky_teachers_hackers"
const FX_GROUP := "ky_teachers_night_fx"
const ART := "res://assets/art/phoenix/"

## Ie, Kapa and Sukman at the far stairs door (hall pixels). Sukman stays back
## by the door, singing.
const FAR_HACKERS := [["ie", Vector2(404, 142)], ["kapa", Vector2(404, 206)], ["sukman", Vector2(418, 174)]]
## The squad in front of the far stairs door (hall pixels): kind and place.
const SQUAD := [
	["ky_stairs_sergeant", Vector2(400, 174)], ["ky_guard", Vector2(392, 160)], ["ky_guard", Vector2(392, 188)],
	["breecian_swordsman", Vector2(384, 174)], ["breecian_archer", Vector2(412, 154)],
]
## Where Donat lands off the bridge when his fight starts (hall pixels).
const DONAT_START := Vector2(362, 174)
## Where Donat keeps the far stairs door while the MC goes round (hall pixels).
const DONAT_WAITS := Vector2(404, 186)
## The notice when the MC is beaten in his round (Player.respawn_notice).
const MC_UP := "You go down. You get up again, slowly."
## The fixed lights in the dark hall: hall marker, offset from it and radius in
## world pixels, and the colour (KyDormsNight.HallLight).
const TORCH := Color(0.7, 0.4, 0.12, 0.14)
const LAMP := Color(0.6, 0.5, 0.25, 0.12)
const LIGHTS := [
	["kclh_far_stairs_at", Vector2(-6, -44), 50.0, TORCH], ["kclh_far_stairs_at", Vector2(-6, 44), 50.0, TORCH],
	["kclh_near_stairs_at", Vector2(10, 0), 44.0, LAMP],
	["kclh_library_at", Vector2.ZERO, 30.0, TORCH], ["kclh_records_at", Vector2.ZERO, 30.0, TORCH],
	["kclh_maps_at", Vector2.ZERO, 30.0, TORCH], ["kclh_store_at", Vector2.ZERO, 30.0, TORCH],
	["kclh_instructors_at", Vector2.ZERO, 30.0, TORCH], ["kclh_study_at", Vector2.ZERO, 30.0, TORCH],
	["kclh_class1_at", Vector2.ZERO, 30.0, TORCH], ["kclh_class2_at", Vector2.ZERO, 30.0, TORCH],
]
## Seconds before the body the player is in, knocked off the gallery to the floor
## below in Donat's fight, is back up the near stairs.
const CLIMB_SECONDS := 4.0

## Where the Junior Teacher walks behind the MC, and how fast.
const GUIDE_OFFSET := Vector2(-18, 12)
const GUIDE_SPEED := 84.0
const LIBRARIAN_AT := Vector2(138, 100)
const INSTRUCTOR_AT := Vector2(70, 62)
## How near (world pixels) the drill instructor lets the MC come before he starts.
const INSTRUCTOR_REACH := 120.0

## The map room's back wall, where Opanak waits (map room pixels), and the wall
## spots he can step into in the fight.
const OPANAK_WALL := Vector2(128, 23)
const OPANAK_WALLS := [Vector2(24, 23), Vector2(60, 23), Vector2(100, 23), Vector2(128, 23), Vector2(5, 46), Vector2(5, 88), Vector2(151, 46), Vector2(151, 88)]

## The tripwires: room, the two ends (room pixels), the bell at the second end, and
## the guard posts that answer the bell, nearest first (PhoenixCrater.POSTS).
const WIRES := {
	"records": [RECORDS, Vector2(6, 76), Vector2(66, 76), ["classes_records", "classes_store", "classes_maps"]],
	"store": [STORE, Vector2(98, 82), Vector2(36, 82), ["classes_store", "classes_records", "classes_maps"]],
}
## The loose planks: room and the plank's middle (room pixels); PLANK_SIZE is in room pixels.
const PLANKS := {"records": [RECORDS, Vector2(36, 60)], "store": [STORE, Vector2(52, 72)]}
const PLANK_SIZE := Vector2(14, 6)
const PLANK_DAMAGE := 14
const PLANK_EVERY := 1.0

## Ječerma's ink blot: he flicks his pen; a dark shadow shows where it will land
## for BLOT_WARN, then the blot hits everyone inside BLOT_RADIUS and leaves a
## puddle of ink for PUDDLE_SECONDS in which a body moves at PUDDLE_SPEED_SHARE.
const BLOT_EVERY := 4.0
const BLOT_FIRST := 2.0
const BLOT_WARN := 0.7
const BLOT_REACH := 150.0
const BLOT_RADIUS := 20.0
const PUDDLE_SECONDS := 4.0
const PUDDLE_SPEED_SHARE := 0.5
const INK := Color(0.12, 0.14, 0.38, 0.75)

## Opanak's wall step: he walks into the nearest wall (a shimmer shows there) for
## STEP_HIDDEN, comes out behind his target, flashes for STEP_WARN and stabs
## whoever is within STEP_REACH of him for STEP_DAMAGE.
const STEP_EVERY := 6.0
const STEP_FIRST := 3.0
const STEP_HIDDEN := 1.0
const STEP_WARN := 0.45
const STEP_REACH := 24.0
const STEP_DAMAGE := 18

const CRASH_LINES := [
	["", "A crash, high up on the far side of the crater: a door bursts off its hinges on the great hall floor, and something small and bright rolls out onto the gallery."],
	["Donat", "(He squints up.) Is that... a ball?"],
	["MC", "That's Opto. (Feet on the near stairs above, and the song again, louder.) And the seniors are coming down the near stairs. If they get to this floor before he does, he's cut off. Back across: we hold the near stairs, and he comes to us over the bridge."],
]

var crater: PhoenixCrater
var world: PhoenixWorld
var guide: StationStaff
var librarian: StationStaff
var instructor: SokolEnemy
var jecerma: Jecerma
var opanak: Opanak
var shimmer: Shimmer
## Untyped: a beaten foe is freed while still in the list.
var far_hackers: Array = []
var squad: Array = []
var far_restarts := 0
var wires := {}
var planks := {}
var _scene_on := false
var _set_up := false
var _password_told := false
var _climbing := {}
## The area the MC was last in on this floor, for getting up after a defeat.
var _mc_room := ""
var _dark: Polygon2D
var _lights: Array[Node2D] = []

func _init(owner_crater: PhoenixCrater = null) -> void:
	crater = owner_crater
	world = owner_crater.world if owner_crater != null else null

func _ready() -> void:
	guide = _figure("ky_cl_guide", "Junior Teacher", "citizen_5.png", Vector2.ZERO)
	guide.service_requested.connect(func(_sid: String, _title: String) -> void: talk_guide())
	librarian = _figure("ky_cl_librarian", "Librarian", "ky_librarian.png", world._walkable(crater._room_world(LIBRARY, LIBRARIAN_AT)))
	librarian.service_requested.connect(func(_sid: String, _title: String) -> void: talk_librarian())
	for id: String in WIRES:
		var entry: Array = WIRES[id]
		var wire := Wire.new()
		wire.name = "KyWire_" + id
		wire.night = self
		wire.id = id
		wire.a = crater._room_world(String(entry[0]), entry[1])
		wire.b = crater._room_world(String(entry[0]), entry[2])
		world.add_child(wire)
		wires[id] = wire
	for id: String in PLANKS:
		var entry: Array = PLANKS[id]
		var plank := Plank.new()
		plank.name = "KyPlank_" + id
		plank.rect = Rect2(crater._room_world(String(entry[0]), entry[1]) - PLANK_SIZE, PLANK_SIZE * 2.0)
		world.add_child(plank)
		planks[id] = plank
	var hall: Rect2 = world.area_rects[HALL]
	_dark = Polygon2D.new()
	_dark.name = "TeachersDark"
	_dark.polygon = PackedVector2Array([hall.position, Vector2(hall.end.x, hall.position.y), hall.end, Vector2(hall.position.x, hall.end.y)])
	_dark.color = KyDormsNight.DARK
	_dark.z_index = KyDormsNight.DARK_Z
	world.add_child(_dark)
	for row: Array in LIGHTS:
		var lamp := KyDormsNight.HallLight.new()
		lamp.name = "TeachersLight_%d" % _lights.size()
		lamp.position = world.marker(String(row[0])) + Vector2(row[1])
		lamp.radius = float(row[2])
		lamp.tint = row[3]
		world.add_child(lamp)
		_lights.append(lamp)
	var lava := KyDormsNight.CraterGlow.new()
	lava.name = "TeachersCraterGlow"
	lava.radii = PhoenixCrater.crater_radii(HALL) * PhoenixStorm.ROOM_SCALE
	lava.position = crater._room_world(HALL, PhoenixCrater.crater_centre(HALL))
	world.add_child(lava)
	_lights.append(lava)
	GameState.player_defeated.connect(_on_mc_defeated)
	_sync_props()

func _figure(id: String, title: String, art: String, at: Vector2) -> StationStaff:
	var figure := StationStaff.new()
	figure.name = "KyTeachers_" + id
	figure.configure("phoenix:" + id, title, ART + art, at)
	world.actors_root.add_child(figure)
	world._show(figure, false)
	return figure

# ---------- the state ----------

## The floor's night is on: the storm, past the yard, not Opto's part.
func on() -> bool:
	return crater.on() and not crater.opto_part()

## From Olgra's floor clear to Opto's crash.
func running() -> bool:
	return on() and world.has_flag(KyDormsNight.OLGRA_DONE) and not world.has_flag("storm_opto_out")

## Donat's fight at the far stairs: from the arrival scene to Ie, Kapa and the squad down.
func far_part() -> bool:
	return running() and world.has_flag(ARRIVE_FLAG) and not world.has_flag(FAR_FLAG)

## The MC's round: from Donat's fight won to the two meeting at the far stairs door.
func mc_part() -> bool:
	return running() and world.has_flag(FAR_FLAG) and not world.has_flag(MET_FLAG)

## Valach's fight on the MC's round is due: Donat's fight won, Valach not yet down.
func valach_due() -> bool:
	return mc_part() and not world.has_flag(VALACH_FLAG)

func guide_with_party() -> bool:
	return mc_part() and world.has_flag(GUIDE_FLAG) and not world.has_flag(LIBRARY_FLAG)

func jecerma_fight() -> bool:
	return is_instance_valid(jecerma) and jecerma.health > 0

func opanak_fight() -> bool:
	return is_instance_valid(opanak) and opanak.health > 0 and not opanak.in_wall

## PhoenixCrater keeps the teachers' floor fight going while this is true, after
## Ie and Kapa are down.
func holds_fight(room: String) -> bool:
	return room == HALL and far_part() and not _standing(squad).is_empty()

func status() -> String:
	if running() and not world.has_flag(ARRIVE_FLAG):
		return "Out of the near stairs into the teachers' hall, with Donat."
	if far_part():
		return "You are Donat, alone. Beat Ie, Kapa, Sukman and the squad at the far stairs door. Ie's crook drags you to her: stay off the line she shows. Kapa's knife splits in three a few strides out. While Sukman sings, every hacker near her hits harder: hit her hard and the song stops."
	if not mc_part():
		return ""
	if not world.has_flag(VALACH_FLAG):
		return "You are the MC, alone. Valach jumped the crater at you: beat him on the near side. The red ring shows where he lands. Keep off the edge."

	if world.has_flag(JECERMA_FLAG):
		return "On through classroom 2 and the map room into the far stairs room, and out of its door to Donat."
	if world.has_flag(LIBRARY_FLAG):
		return "Beat Ječerma in the library."
	if world.has_flag(PASSWORD_FLAG):
		return "Give the librarian the night password: THE FLAME NEVER SLEEPS."
	if world.has_flag(GUIDE_FLAG):
		return "The far stairs door is barred from inside, and Donat keeps it. The Junior Teacher says the way round is through the library. The librarian wants the night password, which is kept in the records room."
	return ""

# ---------- set up and loads ----------

## PhoenixCrater.sync calls it.
func sync() -> void:
	_sync_props()
	if not on():
		_clear_fights()
		_set_up = false
		return
	_set_up = true
	if crater.teachers.has("hiding"):
		world._show(crater.teachers["hiding"], not world.has_flag(ARRIVE_FLAG))
	_sync_far()
	_sync_opanak()
	_sync_instructor()
	_sync_guide()
	world._show(librarian, running())

func _sync_props() -> void:
	var dark := running()
	_dark.visible = dark
	for lamp in _lights:
		lamp.visible = dark
	var here := on()
	for id: String in wires:
		var wire: Wire = wires[id]
		wire.visible = here and not world.has_flag("storm_cl_wire_" + id)
		if wire.visible and not wire.is_in_group("interactable"):
			wire.add_to_group("interactable")
		elif not wire.visible and wire.is_in_group("interactable"):
			wire.remove_from_group("interactable")
	for id: String in planks:
		(planks[id] as Plank).visible = here

func _sync_guide() -> void:
	var with_party := guide_with_party()
	world._show(guide, with_party)
	if with_party and world.area(guide.global_position) != world.area():
		_place_guide()

func _place_guide() -> void:
	guide.global_position = world._walkable(world.controlled_actor().global_position + GUIDE_OFFSET)
	guide.z_index = 100 + int(guide.global_position.y)

## Ie, Kapa and the squad stand at the far stairs door until they are beaten.
func _sync_far() -> void:
	if not running() or world.has_flag(FAR_FLAG):
		_free_far()
		return
	if _standing(far_hackers).is_empty() and _standing(squad).is_empty():
		_spawn_far()

## Ie, Kapa and the squad at their places, standing still until the fight starts.
func _spawn_far() -> void:
	_free_far()
	for entry: Array in FAR_HACKERS:
		far_hackers.append(crater._spawn_hacker(String(entry[0]), crater._room_world(HALL, entry[1]), false))
	for i in SQUAD.size():
		var kind := String(SQUAD[i][0])
		var art := "ky_stairs_sergeant.png" if kind == "ky_stairs_sergeant" else String(PhoenixStorm.YARD_GUARD_ART[kind])
		var guard := _enemy(kind, art, world._walkable(crater._room_world(HALL, SQUAD[i][1])), "squad_%d" % i)
		guard.hold_ground = kind == "breecian_archer"
		guard.process_mode = Node.PROCESS_MODE_DISABLED
		squad.append(guard)

func _free_far() -> void:
	for foe in far_hackers:
		if is_instance_valid(foe):
			crater.hackers.erase(foe)
	_free_list(far_hackers)
	_free_list(squad)

func _sync_opanak() -> void:
	if not on() or world.has_flag(OPANAK_FLAG):
		_free_opanak()
		return
	if is_instance_valid(opanak):
		return
	opanak = Opanak.new()
	opanak.night = self
	opanak.name = "KyHacker_opanak"
	_ready_hacker(opanak, "opanak", world._walkable(crater._room_world(MAPS, OPANAK_WALL + Vector2(0, 12))))
	opanak.defeated.connect(func(_id: String) -> void: _opanak_down())
	for spot: Vector2 in OPANAK_WALLS:
		opanak.walls.append(crater._room_world(MAPS, spot))
	opanak.wait_in_wall(crater._room_world(MAPS, OPANAK_WALL))

func _free_opanak() -> void:
	if is_instance_valid(opanak):
		opanak.queue_free()
	opanak = null
	if is_instance_valid(shimmer):
		shimmer.queue_free()
	shimmer = null

func _sync_instructor() -> void:
	if not on() or world.has_flag(INSTRUCTOR_FLAG):
		_free_instructor()
		return
	if is_instance_valid(instructor):
		return
	instructor = SokolEnemy.new()
	instructor.name = "KyDrillInstructor"
	instructor.configure("ky_drill", ART + "ky_drill_instructor.png", world._walkable(crater._room_world(INSTRUCTORS, INSTRUCTOR_AT)), "story_ky_drill")
	instructor.escape_share = 0.0
	instructor.relentless = true
	instructor.process_mode = Node.PROCESS_MODE_DISABLED
	instructor.defeated.connect(func(_id: String) -> void:
		world.set_flag(INSTRUCTOR_FLAG)
		GameState.notify("The drill instructor sits down hard on the floor and stays there, his whistle in his fist."))
	world.actors_root.add_child(instructor)

func _free_instructor() -> void:
	if is_instance_valid(instructor):
		instructor.queue_free()
	instructor = null

func _clear_fights() -> void:
	if is_instance_valid(jecerma):
		jecerma.queue_free()
	jecerma = null
	_free_opanak()
	_free_far()
	_free_instructor()
	world._show(guide, false)
	world._show(librarian, false)
	for node in get_tree().get_nodes_in_group(FX_GROUP):
		node.queue_free()

## PhoenixCrater.resume calls it for a load between Olgra's floor clear and Opto's crash.
func resume() -> void:
	_scene_on = false
	_clear_fights()
	sync()
	if not running() or not world.has_flag(ARRIVE_FLAG):
		# The arrival scene plays when the player comes out into the hall (step).
		return
	if far_part():
		_start_far_fight()
		return
	if world.has_flag(MET_FLAG):
		return
	_mc_alone()
	if not world.has_flag(VALACH_FLAG):
		crater.move_solo(world.marker("kclh_near_stairs_at") + Vector2(20, 0))
		_start_valach()
	elif not world.has_flag(GUIDE_FLAG):
		_guide_scene()
	elif world.has_flag(LIBRARY_FLAG) and not world.has_flag(JECERMA_FLAG):
		crater.move_solo(crater._room_world(LIBRARY, LIBRARIAN_AT + Vector2(-30, -10)))
		_start_jecerma(world.player.global_position + Vector2(40, 0))

# ---------- the body the player is in ----------

## The player is Donat and nobody else; the MC waits on the near stairs
## (PhoenixCrater.start_solo). Donat going down restarts the fight (_on_donat_down).
func _donat_alone() -> void:
	world.player.respawn_notice = ""
	crater.start_solo("donat", {"mc": world.marker("kclr_near_stairs_at")}, _on_donat_down)

## The player is the MC and nobody else; Donat keeps the far stairs door.
func _mc_alone() -> void:
	var donat := world.party_donat
	if is_instance_valid(donat) and donat.down:
		donat.revive(donat.max_health)
	# Beaten in his round, the MC gets up on this floor (_mc_up_again), not in the city.
	world.player.respawn_notice = MC_UP
	crater.start_solo("mc", {"donat": crater._room_world(HALL, DONAT_WAITS)})

# ---------- 1. the arrival and Donat's fight ----------

## The player comes out into the teachers' hall from the near stairs.
func arrive() -> void:
	_scene_on = true
	sync()
	world._scene(world._lines([
		["", "Out on the gallery the whole teachers' floor opens up round the crater, with the long bridge straight across it. On the far side, at the far stairs door, a sergeant with a horn and four soldiers, and in front of them two seniors. A third senior, a woman in an embroidered coat, stands in the doorway behind them."],
		["Ie", "(She leans on a shepherd's crook taller than she is.) Look, the lambs came home. Come here, lamb."],
		["Kapa", "(He turns a long knife in his fingers.) One knife for the two of you. Watch, it multiplies."],
		["Sukman", "(She lifts her chin and starts to sing.) ...Our President, our father, the flame that never sleeps..."],
		["Donat", "(He rolls his shoulders.) Leave those to me."],
		["MC", "There are eight of them. And she's singing."],
		["Donat", "Then it takes longer. And I hit the singer first."],
		["", "He goes across the bridge at a run."],
	]), func() -> void:
		_scene_on = false
		world.set_flag(ARRIVE_FLAG)
		_save()
		_start_far_fight())

## Donat alone against Ie, Kapa, Sukman and the squad; the MC waits on the near stairs.
func _start_far_fight() -> void:
	crater.clear_fight()
	_spawn_far()
	_climbing.clear()
	var donat := world.party_donat
	if donat.down:
		donat.revive(donat.max_health)
	donat.health = donat.max_health
	donat.place(world._walkable(crater._room_world(HALL, DONAT_START)))
	_donat_alone()
	crater._wake()
	for guard in squad:
		guard.process_mode = Node.PROCESS_MODE_INHERIT
		guard.state = Enemy.State.CHASE
	crater.fight_floor = HALL
	GameState.notify(status())

## PhoenixCrater._physics_process calls it every frame of the teachers' floor fight.
func step_fight(delta: float) -> void:
	if not far_part():
		return
	_step_climb(delta)

## The body the player is in, knocked off the gallery to the floor below, climbs
## back up the near stairs (PhoenixCrater._fall does not bring it back itself).
func _step_climb(delta: float) -> void:
	var body := world.controlled_actor()
	if not is_instance_valid(body) or (body is RaidSoldier and (body as RaidSoldier).down):
		return
	var key := body.get_instance_id()
	if world.area(body.global_position) == HALL:
		_climbing.erase(key)
		return
	_climbing[key] = float(_climbing.get(key, CLIMB_SECONDS)) - delta
	if float(_climbing[key]) > 0.0:
		return
	_climbing.erase(key)
	crater.move_solo(world.marker("kclh_near_stairs_at") + Vector2(16, 0))

func _on_donat_down() -> void:
	if far_part() and not _scene_on:
		_far_lost.call_deferred()

func _far_lost() -> void:
	far_restarts += 1
	_scene_on = true
	world._scene(world._lines([
		["", "Donat goes down on the gallery. The sergeant puts his horn to his mouth and blows."],
		["Donat", "(Up on one knee, spitting ash.) ...Again."],
	]), func() -> void:
		_scene_on = false
		_start_far_fight())

## Ie, Kapa, Sukman and the squad are down (PhoenixCrater._pair_won has set
## FAR_FLAG and saved).
func far_won() -> void:
	_free_far()
	_climbing.clear()
	_mc_alone()
	crater.move_solo(world.marker("kclh_near_stairs_at") + Vector2(20, 0))
	_save()
	_valach_scene()

# ---------- 2b. Valach ----------

## Donat calls across that the door is barred; then Valach jumps the crater at
## the MC, who fights him alone.
func _valach_scene() -> void:
	_scene_on = true
	world._scene(world._lines([
		["", "Across the crater Donat stands alone at the far stairs door, with the squad on the floor round him. He pulls at the door, then puts his shoulder to it. It does not move."],
		["Donat", "(Calling across.) Barred. From the inside. Somebody has to keep this door, or the seniors come down it behind us. Go round. I wait here."],
		["", "A whoop from the far gallery. A big man in a white shirt and a broad belt runs past Donat at the gap in the bridge rail, and jumps the crater."],
		["Valach", "(In the air, laughing.) The little one's mine!"],
	]), func() -> void:
		_scene_on = false
		_start_valach())

func _start_valach() -> void:
	_mc_alone()
	crater._start_valach(world.player.global_position)
	GameState.notify(status())

## Valach is down (PhoenixCrater._valach_won has cleared the fight).
func valach_won() -> void:
	world.set_flag(VALACH_FLAG)
	_save()
	_guide_scene()

# ---------- 2. the guide ----------

func _guide_scene() -> void:
	_scene_on = true
	world._scene(world._lines([
		["", "Valach lies on the gallery and does not get up. A door opens a crack along the gallery. A thin young man in a grey teacher's coat buttoned one hole wrong runs out with his hands up, an inkpot in one of them."],
		["Junior Teacher", "Please! Please. Take me with you. Say I'm your hostage. If they find me here after this, they'll say I let you in."],
		["Junior Teacher", "There's a way round to the far stairs room. Through the library, the back stacks, classroom 2 and the map room. I'll show you."],
		["MC", "Walk in front of me. If you run, I'll catch you."],
	]), func() -> void:
		_scene_on = false
		world.set_flag(GUIDE_FLAG)
		_save()
		sync()
		_place_guide()
		GameState.notify(status()))

func talk_guide() -> void:
	if not world.has_flag(PASSWORD_FLAG):
		world._tell("Junior Teacher", world.next_line("ky_cl_guide", [
			"The librarian won't open the back stacks at night without the password. It changes every week. They keep it in the records room, in the cabinets.",
			"Mind the records room and the store. When the bells went for the yard, the seniors strung wires across them with bells on, so the guards know which room to run to. And the floorboards in the old rooms are loose over the vents.",
			"I only teach handwriting. Loops and slants. Nobody hits a handwriting teacher.",
		]))
		return
	world._tell("Junior Teacher", "The library, then. The librarian will open the back stacks for the password.")

## The Junior Teacher walks after the MC.
func _step_guide(delta: float) -> void:
	if not guide_with_party() or not guide.visible:
		return
	var body := world.controlled_actor()
	var goal := body.global_position + GUIDE_OFFSET
	if world.area(guide.global_position) != world.area(body.global_position) or guide.global_position.distance_to(goal) > 120.0:
		_place_guide()
		return
	var to := goal - guide.global_position
	if to.length() > 6.0:
		guide.global_position += to.normalized() * minf(to.length(), GUIDE_SPEED * delta)
		guide.z_index = 100 + int(guide.global_position.y)

# ---------- 3. the password and the librarian ----------

func _look_records() -> void:
	var text := "Steel cabinets of files, one for each pupil: a photograph, a home town, and a mark from one to five for LOYALTY. The drawer for Opto's year is open, and his folder is empty."
	if mc_part() and world.has_flag(GUIDE_FLAG) and not world.has_flag(PASSWORD_FLAG):
		world._scene(world._lines([
			["", text],
			["", "Pinned inside the door of the last cabinet, a typed card: NIGHT PASSWORD THIS WEEK: THE FLAME NEVER SLEEPS."],
		]), func() -> void:
			world.set_flag(PASSWORD_FLAG)
			_save()
			GameState.notify(status()))
		return
	world._tell("", text)

func talk_librarian() -> void:
	if not mc_part() or world.has_flag(LIBRARY_FLAG):
		world._tell("Librarian", world.next_line("ky_cl_librarian", [
			"(She is reshelving, and does not look round.) Put it back where you found it.",
			"Every book in here has been read by somebody in the President's office first. Some of them twice.",
		]))
		return
	if not world.has_flag(GUIDE_FLAG):
		world._tell("Librarian", "The library is closed. It is the middle of the night.")
		return
	if not world.has_flag(PASSWORD_FLAG):
		var lines: Array = [["Librarian", "(She stands in front of the back stacks with her keys in her fist.) Nobody goes through my library at night without the night password. Not the guards. Not the seniors. Not you."]]
		if not _password_told:
			lines.append(["Junior Teacher", "(Whispering.) The records room. Across the hall. It's in the cabinets."])
		_password_told = true
		world._scene(world._lines(lines))
		return
	world._scene(world._lines([
		["MC", "The flame never sleeps."],
		["Librarian", "(She sighs, and takes the keys off her belt.) Through the back stacks, then. Don't touch the shelves."],
		["", "The lock turns. The door into classroom 2 swings open."],
	]), func() -> void:
		world.set_flag(LIBRARY_FLAG)
		_save()
		_betrayal())

# ---------- 4. Ječerma ----------

## The Junior Teacher turns on the MC in the library.
func _betrayal() -> void:
	_scene_on = true
	var body := world.controlled_actor()
	var at := guide.global_position
	if world.area(at) != world.area(body.global_position) or at.distance_to(body.global_position) > 150.0:
		at = body.global_position + Vector2(40, 0)
	world._scene(world._lines([
		["Junior Teacher", "(He laughs, a different laugh.) Thank you. That was the one door on this floor I couldn't open myself."],
		["", "He pushes back the grey coat. Under it is a red embroidered vest with coloured dots stitched all down it, a gold chain, and a small red cap that he pulls out of a pocket and sets on the side of his head. His fingers are black with ink."],
		["Ječerma", "Handwriting has no politics. But I do. Lessons with the seniors, every night for nine years. Your big friend broke the squad, so I'll take you up to the seniors myself."],
		["", "His pen flicks, and a drop of ink the size of a fist sails up into the dark. Its shadow slides across the floor towards you: where the shadow stops, the ink lands."],
	]), func() -> void:
		_scene_on = false
		_start_jecerma(at))

func _start_jecerma(at: Vector2) -> void:
	world._show(guide, false)
	if is_instance_valid(jecerma):
		jecerma.queue_free()
	jecerma = Jecerma.new()
	jecerma.name = "KyHacker_jecerma"
	_ready_hacker(jecerma, "jecerma", world._walkable(at))
	jecerma.defeated.connect(func(_id: String) -> void: _jecerma_down.call_deferred())

func _jecerma_down() -> void:
	world.set_flag(JECERMA_FLAG)
	_clear_fx()
	_save()
	world._tell("Librarian", "(From behind her desk, not looking up.) Not on the shelves.")
	GameState.notify(status())

# ---------- 5. the meeting at the far stairs door ----------

## The MC comes out of the far stairs room to Donat.
func _meet_scene() -> void:
	_scene_on = true
	crater.move_solo(world.marker("kclh_far_stairs_at"))
	world._scene(world._lines([
		["", "You lift the bar off the far stairs door and push it open. Donat is outside, leaning on the wall, with the squad's spears in a pile at his feet."],
		["Donat", "You took your time."],
		["MC", "There was a teacher."],
		["Donat", "(He looks at the ink on your sleeve.) There's always a teacher."],
	]), func() -> void:
		_scene_on = false
		world.set_flag(MET_FLAG)
		world.player.respawn_notice = ""
		crater.dorms.mc_with_donat()
		_save()
		crater._crash_scene(CRASH_LINES))

# ---------- the MC beaten in his round ----------

## Player._respawn has sent the MC to the city: on this floor he gets up again
## at the door of the room he was beaten in instead, and whoever beat him is back
## at full health.
func _on_mc_defeated() -> void:
	if mc_part() and world.player != null:
		_mc_up_again.call_deferred()

func _mc_up_again() -> void:
	var room := _mc_room
	if crater.fight_floor == "valach":
		for foe in crater.hackers:
			if is_instance_valid(foe) and foe.health > 0:
				foe.health = foe.max_health
	if jecerma_fight():
		jecerma.health = jecerma.max_health
		_clear_fx()
	if opanak_fight():
		_free_opanak()
		_sync_opanak()
	if is_instance_valid(instructor) and instructor.health > 0 and instructor.process_mode != Node.PROCESS_MODE_DISABLED:
		instructor.health = instructor.max_health
	var door := "kclr_" + room.trim_prefix("ky_cl_") + "_at" if room.begins_with("ky_cl_") else "kclh_near_stairs_at"
	_mc_alone()
	crater.move_solo(world.marker(door) + Vector2(0, -12))
	if guide_with_party():
		_place_guide()

# ---------- Opanak ----------

## The shimmer was hit: Opanak comes out early, with no stab.
func opanak_found() -> void:
	if not is_instance_valid(opanak) or not opanak.in_wall:
		return
	opanak.come_out(opanak.global_position, null)
	opanak.shout("You saw me? Nobody sees me.")

func _look_map() -> void:
	var text := "A map of the front, with LENOVIJA painted over in red. Little paper flags mark where each year's seniors were sent."
	if not is_instance_valid(opanak) or not opanak.in_wall:
		world._tell("", text)
		return
	_scene_on = true
	var body := world.controlled_actor()
	world._scene(world._lines([
		["", text],
		["", "The shimmer on the back wall is gone. Behind you, very close, somebody breathes out through a scarf."],
		["Opanak", "(At your ear.) Shh."],
	]), func() -> void:
		_scene_on = false
		if not is_instance_valid(opanak) or not is_instance_valid(body):
			return
		var behind := body.global_position + (body.global_position - opanak.global_position).normalized() * -14.0
		opanak.come_out(world._walkable(behind), body))

func _opanak_down() -> void:
	world.set_flag(OPANAK_FLAG)
	_save()
	GameState.notify("Opanak slides down the wall he came out of, and stays there.")

# ---------- the drill instructor ----------

func _step_instructor() -> void:
	if not is_instance_valid(instructor) or instructor.process_mode != Node.PROCESS_MODE_DISABLED:
		return
	if world.area() != INSTRUCTORS or world.controlled_actor().global_position.distance_to(instructor.global_position) > INSTRUCTOR_REACH:
		return
	instructor.process_mode = Node.PROCESS_MODE_INHERIT
	instructor.state = Enemy.State.CHASE
	instructor.shout("(Whistle.) So you're the one who broke in! Fall in: twenty laps, then the cane!")

# ---------- the wires and the planks ----------

## The player's body crossed wire `id`: the bell rings and the nearest post with guards still waiting sends them.
func ring(id: String) -> void:
	var wire: Wire = wires[id]
	world.set_flag("storm_cl_wire_" + id)
	_sync_props()
	var entry: Array = WIRES[id]
	var room := String(entry[0])
	for post: String in entry[3]:
		var waiting: Array = []
		for guard in crater.post_guards.get(post, []):
			if is_instance_valid(guard) and (guard as Enemy).health > 0 and guard.process_mode == Node.PROCESS_MODE_DISABLED:
				waiting.append(guard)
		if waiting.is_empty():
			continue
		var post_room := String(PhoenixCrater.POSTS[post][0])
		for guard in waiting:
			if post_room != room:
				guard.global_position = world._walkable(world.marker("kclr_" + room.trim_prefix("ky_cl_") + "_at") + Vector2(randf_range(-10, 10), -8))
			guard.process_mode = Node.PROCESS_MODE_INHERIT
			guard.state = Enemy.State.CHASE
		var who := "The guards in here" if post_room == room else "Guards from the %s" % post_room.trim_prefix("ky_cl_").replace("_", " ")
		GameState.notify("The wire jerks, and a bell on the end of it rings. %s come running." % who)
		Bell.ring_at(world, wire.b)
		return
	GameState.notify("The wire jerks, and a bell on the end of it rings. Nobody comes.")
	Bell.ring_at(world, wire.b)

func cut(id: String) -> void:
	world.set_flag("storm_cl_wire_" + id)
	_sync_props()
	GameState.notify("You cut the wire by the wall and lay the bell down on the floor before it can ring.")

func _step_traps(delta: float) -> void:
	var bodies: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("party_target"):
		if node is Node2D and (node as Node2D).visible and not node.is_queued_for_deletion():
			bodies.append(node as Node2D)
	var controlled := world.controlled_actor()
	for id: String in wires:
		var wire: Wire = wires[id]
		if wire.visible and controlled != null and wire.crossed(controlled):
			ring(id)
	for id: String in planks:
		var plank: Plank = planks[id]
		if not plank.visible:
			continue
		var on_it: Array[Node2D] = []
		for body in bodies:
			on_it.append(body)
		for node in get_tree().get_nodes_in_group("damageable"):
			if node is Enemy and (node as Node2D).visible:
				on_it.append(node as Node2D)
		plank.step(delta, on_it, world.controlled_actor())

# ---------- every frame ----------

## PhoenixCrater._physics_process calls it outside scenes and fights, when it has
## nothing of its own to run.
func step(delta: float) -> void:
	if not on():
		return
	if not _set_up:
		sync()
	_step_traps(delta)
	if _scene_on:
		return
	_step_instructor()
	if not running():
		return
	if not world.has_flag(ARRIVE_FLAG):
		if world.area() == HALL:
			arrive()
		return
	if mc_part():
		var here := world.area(world.player.global_position)
		if here == HALL or here.begins_with("ky_cl_"):
			_mc_room = here
	_step_guide(delta)

# ---------- the doors and the things to look at ----------

## Spot `id` on the teachers' floor. True when it handled it.
func use_spot(id: String) -> bool:
	if not on():
		return false
	match id:
		"kcl_records":
			if mc_part():
				_look_records()
				return true
		"kcl_maps":
			_look_map()
			return true
	if not far_part() and not mc_part() and not opanak_fight():
		return false
	var linked := PhoenixWorld.LINKS.has(id)
	if linked and far_part():
		GameState.notify("Not with the fight on the gallery.")
		return true
	if linked and jecerma_fight():
		GameState.notify("Not while Ječerma stands.")
		return true
	if linked and opanak_fight() and world.area() == MAPS:
		GameState.notify("Not with Opanak in the room.")
		return true
	if not mc_part():
		return false
	if id.begins_with("kcl_up") or id.begins_with("kcl_down"):
		world._tell("", "Not now. Donat is keeping the far stairs door, and the way to him is round through the rooms.")
		return true
	if id in ["kcld_library_class2", "kcld_class2_library"] and not world.has_flag(LIBRARY_FLAG):
		if id == "kcld_library_class2":
			world._tell("", "Locked. The librarian has the key on her belt.")
		else:
			world._tell("", "Locked from the library side.")
		return true
	if id == "kclh_far_stairs":
		world._tell("Donat", "(From outside it.) Barred from the inside. Go round.")
		return true
	if id == "kclr_far_stairs":
		_meet_scene()
		return true
	if linked:
		crater.move_solo(world.marker(PhoenixWorld.LINKS[id]))
		return true
	return false

# ---------- helpers ----------

func _ready_hacker(foe: KyHackers.KyHacker, kind: String, at: Vector2) -> void:
	foe.configure("ky_" + kind, ART + "ky_" + kind + ".png", at, "story_ky_" + kind)
	foe.definition = foe.definition.duplicate()
	foe.base_damage = int(foe.definition.get("damage", 10))
	foe.escape_share = 0.0
	foe.relentless = true
	foe.add_to_group(GROUP)
	world.actors_root.add_child(foe)
	foe.state = Enemy.State.CHASE

func _enemy(kind: String, art: String, at: Vector2, id: String) -> SokolEnemy:
	var enemy := SokolEnemy.new()
	enemy.name = "KyTeachers_" + id
	enemy.configure(kind, ART + art, at, "story_ky_cl_" + id)
	enemy.escape_share = 0.0
	enemy.relentless = true
	world.actors_root.add_child(enemy)
	enemy.state = Enemy.State.CHASE
	return enemy

func _save() -> void:
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)

func _clear_fx() -> void:
	for node in get_tree().get_nodes_in_group(FX_GROUP):
		node.queue_free()

static func _free_list(list: Array) -> void:
	for enemy in list:
		if is_instance_valid(enemy):
			enemy.queue_free()
	list.clear()

static func _standing(list: Array) -> Array:
	var out: Array = []
	for enemy in list:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and (enemy as Enemy).health > 0:
			out.append(enemy)
	return out

## The party bodies inside the ellipse round `at` (radius `r` across, 0.7 r up and down).
static func bodies_in(tree: SceneTree, at: Vector2, r: float) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node in tree.get_nodes_in_group("party_target"):
		if not node is Node2D or not (node as Node2D).visible or node.is_queued_for_deletion():
			continue
		var body := node as Node2D
		if body is Player and (body as Player).is_phasing():
			continue
		var offset := body.global_position - at
		if Vector2(offset.x, offset.y / 0.7).length() <= r:
			out.append(body)
	return out

static func ellipse(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 24:
		points.append(Vector2.from_angle(TAU * k / 24.0) * Vector2(r, r * 0.7))
	return points

# ---------- Ječerma: the ink blot ----------

## The hacker who played the junior handwriting teacher. Level 10.
class Jecerma extends KyHackers.KyHacker:
	var _warn_left := 0.0
	var _aim := Vector2.ZERO
	var blots := 0

	func lines() -> Array:
		return ["Mind your loops.", "Neatly, now!", "Copy it out a hundred times."]

	func _ready() -> void:
		super._ready()
		_special_wait = KyTeachersNight.BLOT_FIRST

	func _try_special(target: Node2D) -> bool:
		var distance := global_position.distance_to(target.global_position)
		# At any range up to BLOT_REACH, point blank too: the shadow lands on the
		# target's feet, and the target has BLOT_WARN seconds to step out of it.
		if distance > KyTeachersNight.BLOT_REACH:
			return false
		_aim = target.global_position
		_warn_left = KyTeachersNight.BLOT_WARN
		var shadow := Polygon2D.new()
		shadow.add_to_group(KyHackers.FX_GROUP)
		shadow.add_to_group(KyTeachersNight.FX_GROUP)
		shadow.polygon = KyTeachersNight.ellipse(KyTeachersNight.BLOT_RADIUS)
		shadow.color = Color(0.1, 0.1, 0.3, 0.45)
		shadow.position = _aim
		shadow.z_index = 40
		_show_warn(shadow)
		_sprite.modulate = Color(0.7, 0.75, 1.0)
		return true

	func _busy(delta: float) -> bool:
		if _warn_left <= 0.0:
			return false
		_warn_left -= delta
		if _warn_left > 0.0:
			return true
		_clear_warn()
		_sprite.modulate = _base_modulate()
		_special_wait = KyTeachersNight.BLOT_EVERY
		blots += 1
		for body in KyTeachersNight.bodies_in(get_tree(), _aim, KyTeachersNight.BLOT_RADIUS):
			if body.has_method("take_damage"):
				body.take_damage(hit(int(definition.get("blot_damage", 16))), _aim)
		var puddle := Puddle.new()
		get_parent().add_child(puddle)
		puddle.global_position = _aim
		return true

## The ink left by a blot: a body inside keeps PUDDLE_SPEED_SHARE of every step
## it takes. It runs after every actor's own step, as KyGreatHallNight.Drowsy does; a jump
## of more than a few cells (a door) is let through.
class Puddle extends Node2D:
	var left := KyTeachersNight.PUDDLE_SECONDS
	var _last := {}

	func _ready() -> void:
		add_to_group(KyHackers.FX_GROUP)
		add_to_group(KyTeachersNight.FX_GROUP)
		process_physics_priority = 100
		z_index = 30

	static func slowing(tree: SceneTree, body: Node2D) -> bool:
		for node in tree.get_nodes_in_group(KyTeachersNight.FX_GROUP):
			if node is Puddle and KyTeachersNight.bodies_in(tree, (node as Node2D).global_position, KyTeachersNight.BLOT_RADIUS).has(body):
				return true
		return false

	func _physics_process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
			return
		modulate.a = clampf(left, 0.0, 1.0)
		var inside := KyTeachersNight.bodies_in(get_tree(), global_position, KyTeachersNight.BLOT_RADIUS)
		var seen := {}
		for body in inside:
			var key := body.get_instance_id()
			seen[key] = true
			if _last.has(key):
				var moved: Vector2 = body.global_position - _last[key]
				if moved.length() < 24.0:
					body.global_position = _last[key] + moved * KyTeachersNight.PUDDLE_SPEED_SHARE
			_last[key] = body.global_position
		for key in _last.keys():
			if not seen.has(key):
				_last.erase(key)

	func _draw() -> void:
		draw_colored_polygon(KyTeachersNight.ellipse(KyTeachersNight.BLOT_RADIUS), KyTeachersNight.INK)
		for k in 5:
			var p := Vector2.from_angle(k * 1.3) * Vector2(KyTeachersNight.BLOT_RADIUS + 3.0, (KyTeachersNight.BLOT_RADIUS + 3.0) * 0.7)
			draw_circle(p, 2.0, KyTeachersNight.INK)

# ---------- Opanak: in the wall ----------

## The hacker in the map room's wall. Level 10. While he waits in the wall he is
## out of "damageable" and invisible; his Shimmer stands in for him.
class Opanak extends KyHackers.KyHacker:
	var night: KyTeachersNight
	var in_wall := false
	var walls: Array[Vector2] = []
	var steps := 0
	var _phase := ""
	var _left := 0.0
	var _target: Node2D
	var _layer := 0
	var _mask := 0
	var _wall_shimmer: Shimmer

	func lines() -> Array:
		return ["Behind you.", "Walls are just slow doors.", "Shh."]

	func _ready() -> void:
		super._ready()
		_special_wait = KyTeachersNight.STEP_FIRST

	## Waits inside the wall at `wall` until come_out.
	func wait_in_wall(wall: Vector2) -> void:
		in_wall = true
		_go_in()
		process_mode = Node.PROCESS_MODE_DISABLED
		var shimmer := Shimmer.new()
		shimmer.night = night
		shimmer.hittable = true
		shimmer.global_position = wall
		get_parent().add_child(shimmer)
		night.shimmer = shimmer

	## Out of the wall at `at`; with `victim`, a stab in the back first.
	func come_out(at: Vector2, victim: Node2D) -> void:
		in_wall = false
		if is_instance_valid(night.shimmer):
			night.shimmer.queue_free()
		night.shimmer = null
		global_position = at
		_go_out()
		process_mode = Node.PROCESS_MODE_INHERIT
		state = State.CHASE
		_special_wait = KyTeachersNight.STEP_FIRST
		if victim != null and victim.has_method("take_damage"):
			# A stab from nowhere: the short invulnerability after a guard's hit does not stop it.
			if victim is Player:
				(victim as Player)._invulnerability = 0.0
			victim.take_damage(int(definition.get("ambush_damage", 40)), global_position)
			LedomatHackers.glitch_burst(get_parent(), victim.global_position)

	func _go_in() -> void:
		visible = false
		if collision_layer != 0:
			_layer = collision_layer
			_mask = collision_mask
		collision_layer = 0
		collision_mask = 0
		remove_from_group("damageable")

	func _go_out() -> void:
		visible = true
		if _layer != 0:
			collision_layer = _layer
			collision_mask = _mask
		add_to_group("damageable")
		z_index = 100 + int(global_position.y)

	func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
		if in_wall or _phase == "wall":
			return
		super.take_damage(amount, source_position)

	func _try_special(target: Node2D) -> bool:
		if walls.is_empty():
			return false
		var wall := walls[0]
		for spot in walls:
			if spot.distance_to(global_position) < wall.distance_to(global_position):
				wall = spot
		if wall.distance_to(global_position) > 150.0:
			return false
		_target = target
		_phase = "wall"
		_left = KyTeachersNight.STEP_HIDDEN
		LedomatHackers.glitch_burst(get_parent(), global_position)
		_go_in()
		_wall_shimmer = Shimmer.new()
		_wall_shimmer.global_position = wall
		get_parent().add_child(_wall_shimmer)
		return true

	func _busy(delta: float) -> bool:
		if _phase == "":
			return false
		_left -= delta
		if _phase == "wall" and _left <= 0.0:
			if is_instance_valid(_wall_shimmer):
				_wall_shimmer.queue_free()
			var victim := _target if is_instance_valid(_target) and (_target as Node2D).visible else _nearest_target()
			var at := global_position
			if victim != null:
				var away := (victim.global_position - _wall_shimmer_at()).normalized()
				at = victim.global_position + away * 16.0
				var world := get_tree().get_first_node_in_group("game_world")
				if world != null and world.has_method("_walkable"):
					at = world._walkable(at)
			global_position = at
			_go_out()
			_phase = "stab"
			_left = KyTeachersNight.STEP_WARN
			var ring := Polygon2D.new()
			ring.add_to_group(KyHackers.FX_GROUP)
			ring.add_to_group(KyTeachersNight.FX_GROUP)
			ring.polygon = KyTeachersNight.ellipse(KyTeachersNight.STEP_REACH)
			ring.color = KyHackers.WARN_COLOR
			ring.position = global_position
			ring.z_index = 40
			_show_warn(ring)
			_sprite.modulate = Color(1.0, 0.85, 0.35)
		elif _phase == "stab" and _left <= 0.0:
			_phase = ""
			steps += 1
			_clear_warn()
			_sprite.modulate = _base_modulate()
			_special_wait = KyTeachersNight.STEP_EVERY
			for body in KyTeachersNight.bodies_in(get_tree(), global_position, KyTeachersNight.STEP_REACH):
				if body.has_method("take_damage"):
					body.take_damage(hit(KyTeachersNight.STEP_DAMAGE), global_position)
		return true

	func _wall_shimmer_at() -> Vector2:
		return _wall_shimmer.global_position if is_instance_valid(_wall_shimmer) else global_position

	func _exit_tree() -> void:
		super._exit_tree()
		if is_instance_valid(_wall_shimmer):
			_wall_shimmer.queue_free()

## The faint shimmer on a wall where Opanak is. The one he waits behind is in
## "damageable", so a swing at that spot lands on it and brings him out; it is
## not an Enemy, so the companions never aim at it.
class Shimmer extends Node2D:
	var night: KyTeachersNight
	var hittable := false
	var health := 1
	var max_health := 1

	func _ready() -> void:
		# The one he waits behind is freed with him, not with the fight's effects.
		if hittable:
			add_to_group("damageable")
		else:
			add_to_group(KyTeachersNight.FX_GROUP)
		z_index = 60

	func take_damage(_amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
		if hittable and night != null:
			hittable = false
			remove_from_group("damageable")
			night.opanak_found()

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 300.0
		for k in 4:
			var x := -6.0 + k * 4.0
			var y := sin(t + k * 1.7) * 3.0
			draw_line(Vector2(x, y - 7.0), Vector2(x + 1.0, y + 5.0), Color(0.75, 0.9, 1.0, 0.16 + 0.06 * sin(t * 1.3 + k)), 1.0)

# ---------- the wire, the bell and the plank ----------

## A tripwire across a room, a hand's height off the floor, with a bell at end `b`.
class Wire extends Node2D:
	var night: KyTeachersNight
	var id := ""
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var _last := {}

	func _ready() -> void:
		z_index = 55
		queue_redraw()

	func get_interaction_text() -> String:
		return "Cut the wire"

	## The point of the wire nearest the body the player is in.
	func get_interaction_position() -> Vector2:
		if night == null:
			return (a + b) * 0.5
		var world: PhoenixWorld = night.world
		return Geometry2D.get_closest_point_to_segment(world.controlled_actor().global_position, a, b)

	func interact(_actor: Node) -> void:
		night.cut(id)

	## True when `body` stepped across the wire since the last frame.
	func crossed(body: Node2D) -> bool:
		var key := body.get_instance_id()
		var now := body.global_position
		var before: Vector2 = _last.get(key, now)
		_last[key] = now
		if before.distance_to(now) > 24.0:
			return false
		return Geometry2D.segment_intersects_segment(before, now, a, b) != null

	func _draw() -> void:
		draw_line(a - global_position, b - global_position, Color(0.85, 0.85, 0.8, 0.9), 1.0)
		draw_circle(a - global_position, 1.5, Color("6a6a74"))
		var bell := b - global_position
		draw_colored_polygon(PackedVector2Array([bell + Vector2(-3, 2), bell + Vector2(3, 2), bell + Vector2(2, -3), bell + Vector2(-2, -3)]), Color("e8c454"))
		draw_circle(bell + Vector2(0, 3), 1.0, Color("8a6a2a"))

## Rings over the bell for a moment.
class Bell extends Node2D:
	var left := 1.2

	static func ring_at(world: Node, at: Vector2) -> void:
		var bell := Bell.new()
		bell.global_position = at
		bell.z_index = 3000
		bell.add_to_group(KyTeachersNight.FX_GROUP)
		world.add_child(bell)

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var r := 6.0 + (1.2 - left) * 14.0
		draw_arc(Vector2.ZERO, r, -2.4, -0.7, 10, Color(1.0, 0.9, 0.5, left), 1.0)
		draw_arc(Vector2.ZERO, r * 0.6, -2.4, -0.7, 10, Color(1.0, 0.9, 0.5, left), 1.0)

## A loose plank over a vent: paler than the boards round it, one end raised, the
## glow of the vent at its edges. Whoever steps on it is burned.
class Plank extends Node2D:
	var rect := Rect2()
	var burns := 0
	var _wait := {}

	func _ready() -> void:
		z_index = 20
		queue_redraw()

	func step(delta: float, bodies: Array[Node2D], controlled: Node2D) -> void:
		for key in _wait.keys():
			_wait[key] = float(_wait[key]) - delta
			if float(_wait[key]) <= 0.0:
				_wait.erase(key)
		for body in bodies:
			if not rect.has_point(body.global_position) or _wait.has(body.get_instance_id()):
				continue
			_wait[body.get_instance_id()] = KyTeachersNight.PLANK_EVERY
			burns += 1
			if body.has_method("take_damage"):
				body.take_damage(KyTeachersNight.PLANK_DAMAGE, rect.get_center() + Vector2(0, 1))
			if body == controlled:
				GameState.notify("The plank tips under your foot, and the vent below breathes fire up through the gap.")

	func _draw() -> void:
		var r := rect
		draw_rect(r.grow(2.0), Color(1.0, 0.42, 0.12, 0.55))
		draw_rect(r, Color("d8b07a"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color("f0d4a0"))
		draw_line(r.position + Vector2(0, r.size.y), r.end, Color("5a3a20"), 1.0)
		for k in 3:
			draw_line(r.position + Vector2(4.0 + k * 8.0, 3.0), r.position + Vector2(8.0 + k * 8.0, 3.0), Color("a8804e"), 1.0)
