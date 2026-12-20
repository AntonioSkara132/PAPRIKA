class_name KyDormsNight
extends Node

## The night on the KinderYouth dormitory floor (PhoenixCrater, the floor
## "ky_dorms" and its rooms "ky_dm_<room>"; user, 2026-11-28): the barricade,
## the boy in the cooler, the guards in the dark hall and the matron.
## PhoenixCrater makes one of these and calls sync, resume, use_spot and
## status; it runs from the drill yard won ("storm_yard_won") until Opto is
## back with the party. After the yard fight the school knows it is under
## attack: every guard on this floor fights on sight.
##
##  - The barricade. The school's guards have piled bunks against the near
##    stairwell's door to the hall, from the hall side, so the party coming up
##    from the yard cannot use it (kdmr_near_stairs: Donat tries it, Olgra says
##    to find another way). The way round is the linen store and its bolted
##    door into the cooler (kbolt_dorms_2, PhoenixCrater.AREA_BOLTS).
##  - "storm_cooler_boy": in the cooler is Tibi, a boy locked in for the night.
##    He is frightened, then brave, and shows the MC how to lift the bar on the
##    hall side of the cooler's door with a wire through the gap.
##  - "storm_cooler_out": the cooler's door to the hall (kshut_dorms_1, bolted
##    on both sides) opens this once, and the party comes out into the dark
##    hall. It saves. The hall stays dark for the night, lit by the guards'
##    lanterns, a torch by each dormitory door, a lamp at each stairwell door
##    and the lava's glow from the crater (LIGHTS). The dark is drawn under
##    the hackers' warning lines and rings, so those show at full strength.
##  - "storm_split": at the cooler's door the squad splits (user, 2026-11-28).
##    Olgra takes this floor alone; the MC and Donat go back through the
##    linen store and up the near stairs, and wait at the top, in the
##    teachers' floor's stairwell (MC_WAITS). It saves. From here to
##    OLGRA_DONE the player is Olgra and nobody else (PhoenixCrater.start_solo,
##    start_olgra): the MC and Donat cannot be taken over, and her doors are
##    this floor's own and the near stairs down to the yard (olgra_doors).
##    Olgra going down is a defeat: the last save loads.
##  - "storm_dorms_barricade": from the hall side the bunks can be pulled away
##    (kdmh_near_stairs), and the stairwell's door works again both ways. It
##    saves. Olgra knocked to the yard and climbing back to the barricade
##    shoves the pile over from the stairwell side.
##  - The hall guards (GUARDS): nine soldiers, three at each of dormitories
##    A, B and C (swords, spears and bows, a sergeant at B and at C), each
##    with a lantern, keep the children in. The number is tuned with
##    tests/ky_dorms_night_fights.gd (DORMS_ONLY=hall) for Olgra alone. Hutsul and Csikós wait on the near gallery by the
##    barricade (PhoenixCrater.PAIRS). The moment Olgra steps out of the
##    cooler, the pair's fight starts and the guards come at her from their
##    doors with it: the fight goes on until the pair and the guards are all
##    down (holds_fight). Each guard down sets "storm_dorms_guard_<n>_down";
##    beating them all with the pair sets "storm_floor_dorms", which saves.
##    A defeat loads the save made at the split, and the whole fight starts
##    again.
##  - The guard posts of the floor, in the boot room and the wash room
##    (PhoenixCrater.POSTS "dorms_boots", "dorms_wash"), come at Olgra as
##    soon as she comes into their room.
##  - The matron keeps the dormitory keys. Her door to the hall is bolted on her
##    side; Olgra knocks the guards' knock, two slow and one quick, and she
##    opens. The other way in is from the wash room. Coming in carelessly makes
##    her scream for the guards ("storm_matron_screamed"): Olgra rushes in,
##    or the wash room's guards are fighting her when she comes to the side
##    door. Two soldiers (CALLED) run up the far stairs and in through her
##    hall door, with the wash room's guards through her side door if they
##    are still up; beating them saves. Slipping in quietly, Olgra gets her
##    keys ("storm_matron_keys", it saves); after a scream she opens the
##    dormitories with the yard sergeant's keys.
##  - Dormitories A, B and C (PhoenixStorm._open_dorm) open once the hall
##    fight is won and the matron met, with nobody she called still up
##    (may_open). At C's lock Bojko of the KUD comes down the far stairs
##    (bojko_comes): a few words, a save ("storm_bojko_met"), and a duel in
##    the hall with KudBojko on "storm_bojko" stats. He cannot be killed;
##    at his floor health (half) he spreads the Hussar Wings and glides
##    across the crater to the far stairs and up ("storm_bojko_fled", it
##    saves), and C opens. A defeat in the duel loads the save before it.
##    The children come out and wait on the gallery; with all
##    three open (children_out) they wait with Olgra in the hall
##    (OLGRA_DONE, it saves), and the player is the MC again, at the top of
##    the near stairs with Donat: the teachers' floor goes on from there.

const ROOM := "ky_dorms"
const ART := PhoenixWorld.ART
## The hall guards (five; the user found nine too many, 2026-11-29): kind (GameData.ENEMIES), weapon drawn on him, the
## dormitory door he stands in front of (its hall marker), and how far off
## that marker he stands ("off", none for the first guard at each door).
const GUARDS := [
	{"kind": "breecian_swordsman", "weapon": "sword", "door": "kdorm_a_at"},
	{"kind": "ky_guard", "weapon": "spear", "door": "kdorm_b_at"},
	{"kind": "breecian_archer", "weapon": "bow", "door": "kdorm_c_at"},
	{"kind": "ky_sergeant", "weapon": "sword", "door": "kdorm_b_at", "off": Vector2(22, 8)},
	{"kind": "ky_guard", "weapon": "spear", "door": "kdorm_a_at", "off": Vector2(-22, 8)},
]
## The two soldiers the matron's scream brings up the far stairs.
const CALLED := [
	{"kind": "ky_guard", "weapon": "spear"},
	{"kind": "breecian_swordsman", "weapon": "sword"},
]
## The fixed lights in the dark hall: the hall marker, the radius in world
## pixels, and the colour of the light.
const LIGHTS := [
	["kdorm_a_at", 30.0, Color(0.7, 0.4, 0.12, 0.14)],
	["kdorm_b_at", 30.0, Color(0.7, 0.4, 0.12, 0.14)],
	["kdorm_c_at", 30.0, Color(0.7, 0.4, 0.12, 0.14)],
	["kdmh_near_stairs_at", 40.0, Color(0.6, 0.5, 0.25, 0.12)],
	["kdmh_far_stairs_at", 40.0, Color(0.6, 0.5, 0.25, 0.12)],
]
## Tibi in the cooler and the matron in her room, in their rooms' pixels.
const TIBI_AT := Vector2(70, 40)
const MATRON_AT := Vector2(40, 60)
const LANTERN_RADIUS := 34.0
const DARK := Color(0.03, 0.02, 0.09, 0.42)
## Under the hackers' warning lines and rings (z 40) and over the floor's tiles.
const DARK_Z := 30
## The dormitory floor's guard posts (PhoenixCrater.POSTS), which come at the
## party as soon as it comes into their room.
const ROOM_POSTS := ["dorms_boots", "dorms_wash"]
## Olgra's part: where she steps out into the hall, and where the MC and Donat
## wait meanwhile, at the top of the near stairs in the teachers' floor's
## stairwell (ky_cl_near_stairs).
const OLGRA_FROM := "kdmh_cooler_at"
const MC_WAITS := "kclr_near_stairs_at"
const DONAT_WAITS_OFF := Vector2(20, 10)
## Set when A, B and C are open and the children wait with Olgra in the hall;
## the teachers' floor goes on from it (KyTeachersNight).
const OLGRA_DONE := "storm_olgra_done"
## How far out from dormitory B's door, towards the crater, Olgra waits with the children.
const OLGRA_WAITS_OUT := 44.0
## Bojko's duel with Olgra, at dormitory C's door: BOJKO_MET saves just before
## the duel starts (a defeat loads it and plays only the duel again),
## BOJKO_FLED once he has escaped on the Hussar Wings.
const BOJKO_MET := "storm_bojko_met"
const BOJKO_FLED := "storm_bojko_fled"
## He comes down the far stairs into the hall, and escapes back up them.
const BOJKO_FROM := "kdmh_far_stairs_at"

## The light round a lantern: warm discs drawn added onto what is below.
class Lantern extends Node2D:
	var holder: Node2D

	func _ready() -> void:
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = glow
		z_index = KyDormsNight.DARK_Z + 1

	func _process(_delta: float) -> void:
		if not is_instance_valid(holder) or holder.is_queued_for_deletion():
			queue_free()
			return
		visible = holder.visible
		global_position = holder.global_position + Vector2(5, -6)

	func _draw() -> void:
		for i in 5:
			draw_circle(Vector2.ZERO, KyDormsNight.LANTERN_RADIUS * (1.0 - i * 0.18), Color(0.55, 0.36, 0.12, 0.16))
		draw_circle(Vector2.ZERO, 2.0, Color(1.0, 0.9, 0.6, 0.9))

## A fixed light in the dark hall (LIGHTS), drawn added onto the floor; a
## torch's light wavers a little.
class HallLight extends Node2D:
	var radius := 30.0
	var tint := Color(0.7, 0.4, 0.12, 0.14)
	var _clock := 0.0

	func _ready() -> void:
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = glow
		z_index = KyDormsNight.DARK_Z + 1
		_clock = fposmod(global_position.x * 0.37, 6.0)

	func _process(delta: float) -> void:
		_clock += delta
		var waver := 1.0 + 0.06 * sin(_clock * 7.0) + 0.04 * sin(_clock * 11.3)
		scale = Vector2(waver, waver)

	func _draw() -> void:
		for i in 5:
			draw_circle(Vector2.ZERO, radius * (1.0 - i * 0.18), tint)

## The lava's glow from the crater, over the crater and its rim.
class CraterGlow extends Node2D:
	var radii := Vector2(256, 160)

	func _ready() -> void:
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = glow
		z_index = KyDormsNight.DARK_Z + 1

	func _draw() -> void:
		for i in 4:
			var size := radii * (1.12 - i * 0.12)
			var points := PackedVector2Array()
			for k in 48:
				var angle := TAU * k / 48.0
				points.append(Vector2(cos(angle) * size.x, sin(angle) * size.y))
			draw_colored_polygon(points, Color(0.5, 0.16, 0.04, 0.09))

## The bunks piled against the near stairwell's door: shoved into the doorway
## on the stairwell side (`inward` points into the stairwell), and stacked
## against the door on the hall side (`inward` points into the hall).
class Barricade extends Node2D:
	var inward := Vector2.LEFT

	func _draw() -> void:
		var across := Vector2(-inward.y, inward.x)
		var iron := Color("3a3640")
		var wood := Color("7a5034")
		var ticking := Color("cfc6b0")
		var stripe := Color("8a8fa8")
		var ink := Color("140f17")
		# Three bunk ends at odd angles, the top one furthest in.
		for i in 3:
			var at := across * (float(i) * 10.0 - 10.0) + inward * (2.0 + float(i % 2) * 5.0)
			var tilt: float = [0.25, -0.2, 0.1][i]
			var side := across.rotated(tilt)
			var deep := inward.rotated(tilt)
			var corners := PackedVector2Array([at - side * 9.0, at + side * 9.0, at + side * 9.0 + deep * 10.0, at - side * 9.0 + deep * 10.0])
			draw_colored_polygon(corners, wood)
			# The mattress, striped.
			var inner := PackedVector2Array([at - side * 7.0 + deep * 2.0, at + side * 7.0 + deep * 2.0, at + side * 7.0 + deep * 8.0, at - side * 7.0 + deep * 8.0])
			draw_colored_polygon(inner, ticking)
			for s in 3:
				var off := side * (float(s) * 4.0 - 4.0)
				draw_line(at + off + deep * 2.0, at + off + deep * 8.0, stripe, 1.0)
			corners.append(corners[0])
			draw_polyline(corners, ink, 1.0)
			# The iron bed end: two posts and a rail.
			draw_line(at - side * 9.0 - deep * 3.0, at - side * 9.0 + deep * 10.0, iron, 2.0)
			draw_line(at + side * 9.0 - deep * 3.0, at + side * 9.0 + deep * 10.0, iron, 2.0)
			draw_line(at - side * 9.0 - deep * 2.0, at + side * 9.0 - deep * 2.0, iron, 2.0)

var world: PhoenixWorld
var crater: PhoenixCrater
## The hall guards up now, by their GUARDS index. Untyped: a beaten guard is
## freed while still in it.
var guards: Dictionary = {}
## Everyone of this night fighting the party now: the hall guards, those the
## matron called, and the wash room's post when she calls it. Untyped, as above.
var alerted: Array = []
## Fighters waiting for the scene to end before they come at the party.
var _to_wake: Array = []
## The fight is this night's own (the matron's scream), not the pair's.
var _own_fight := false
var _dark: Polygon2D
var _lights: Array[Node2D] = []
var _barricades: Array[Barricade] = []
var tibi: StationStaff
var matron: StationStaff
## Bojko while the duel is on (null otherwise).
var bojko: KudBojko

func _init(owner_crater: PhoenixCrater = null) -> void:
	crater = owner_crater
	world = owner_crater.world if owner_crater != null else null

func _ready() -> void:
	var hall: Rect2 = world.area_rects[ROOM]
	_dark = Polygon2D.new()
	_dark.name = "DormsDark"
	_dark.polygon = PackedVector2Array([hall.position, Vector2(hall.end.x, hall.position.y), hall.end, Vector2(hall.position.x, hall.end.y)])
	_dark.color = DARK
	_dark.z_index = DARK_Z
	_dark.visible = false
	world.add_child(_dark)
	for row: Array in LIGHTS:
		var lamp := HallLight.new()
		lamp.name = "DormsLight_" + String(row[0])
		lamp.radius = float(row[1])
		lamp.tint = row[2]
		lamp.position = world.marker(String(row[0]))
		lamp.visible = false
		world.add_child(lamp)
		_lights.append(lamp)
	var lava := CraterGlow.new()
	lava.name = "DormsCraterGlow"
	lava.radii = PhoenixCrater.crater_radii(ROOM) * PhoenixStorm.ROOM_SCALE
	lava.position = crater._room_world(ROOM, PhoenixCrater.crater_centre(ROOM))
	lava.visible = false
	world.add_child(lava)
	_lights.append(lava)
	for side: Array in [["ky_dm_near_stairs", "kdmr_near_stairs", Vector2.LEFT], [ROOM, "kdmh_near_stairs", Vector2.RIGHT]]:
		var pile := Barricade.new()
		pile.name = "Barricade_" + String(side[1])
		pile.inward = side[2]
		var door := world.marker(String(side[1]))
		pile.global_position = door + Vector2(side[2]) * 2.0
		pile.z_index = 100 + int(door.y) + 12
		pile.visible = false
		world.add_child(pile)
		_barricades.append(pile)
	tibi = _person("tibi", "Tibi", "ky_tibi.png", crater._room_world("ky_dm_cooler", TIBI_AT))
	tibi.service_requested.connect(func(_id: String, _title: String) -> void: _talk_tibi())
	matron = _person("matron", "Matron", "ky_matron.png", crater._room_world("ky_dm_matron", MATRON_AT))
	matron.service_requested.connect(func(_id: String, _title: String) -> void: _talk_matron())

func _person(id: String, title: String, art: String, at: Vector2) -> StationStaff:
	var figure := StationStaff.new()
	figure.name = "KyDorms_" + id
	figure.configure("phoenix:ky_dorms_" + id, title, ART + art, world._walkable(at))
	world.actors_root.add_child(figure)
	world._show(figure, false)
	return figure

func _add_lantern(holder: Node2D) -> void:
	var lantern := Lantern.new()
	lantern.name = "Lantern_" + String(holder.name)
	lantern.holder = holder
	world.add_child(lantern)

# ---------- the state ----------

## This night runs from the yard won until Opto is back, but not while the player is Opto.
func night_on() -> bool:
	return crater.on() and not crater.opto_part() and not world.has_flag("storm_opto")

func _down(i: int) -> bool:
	return world.has_flag("storm_dorms_guard_%d_down" % i)

func _guards_down() -> bool:
	for i in GUARDS.size():
		if not _down(i):
			return false
	return true

## Fighters of this night still up.
func guards_left() -> int:
	var count := 0
	for enemy in alerted:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.health > 0:
			count += 1
	return count

## The pair's fight on this floor goes on while the guards who came with it are up.
func holds_fight(floor_room: String) -> bool:
	return floor_room == ROOM and guards_left() > 0

## True when the pair's fight on this floor can start: Olgra has stepped out
## of the cooler alone (PhoenixCrater starts it when she is in the hall).
func pair_ready() -> bool:
	return world.has_flag("storm_split")

func has_keys() -> bool:
	return world.has_flag("storm_matron_keys")

## While the player is Olgra, alone on this floor: from the split at the
## cooler's door until A, B and C are open.
func olgra_part() -> bool:
	return crater.on() and world.has_flag("storm_split") and not world.has_flag(OLGRA_DONE)

## Olgra and the children wait in the hall, from OLGRA_DONE until Opto is back.
func olgra_waiting() -> bool:
	return crater.on() and world.has_flag(OLGRA_DONE) and not world.has_flag("storm_opto")

## Olgra may open the dormitories once the floor is hers: the hall fight won,
## the matron met (her keys, or her scream), and nobody she called still up.
func may_open() -> bool:
	return world.has_flag("storm_opto") or (world.has_flag("storm_floor_dorms") and _met_matron() and guards_left() == 0)

## What Olgra says at a dormitory door before may_open.
func not_yet_line() -> String:
	if not world.has_flag("storm_floor_dorms") or guards_left() > 0:
		return "(To herself.) Not with the guards still up. Behind a locked door they are safer than out on this gallery."
	return "(She looks along the doors, then at the matron's.) The matron first. If she hears a dormitory door open she screams, and the whole school comes up the stairs."

## The doors Olgra may use in her part: every door between the dormitory
## floor's own rooms, and the near stairs down to the yard and back (a hit at
## the crater's edge knocks her down there); none up.
func olgra_doors() -> Array:
	var out: Array = []
	for id: String in PhoenixWorld.LINKS:
		if id in ["kdorm_a", "kdorm_b", "kdorm_c", "kyard_dorms", "kdorm_yard"] or id.begins_with("kdmh_") or id.begins_with("kdmr_") or id.begins_with("kdm_"):
			out.append(id)
	return out

## Where Olgra waits with the children: out from dormitory B's door, towards the crater.
func olgra_waits_at() -> Vector2:
	var door := world.marker("kdorm_b_at")
	var middle := crater._room_world(ROOM, PhoenixCrater.crater_centre(ROOM))
	return world._walkable(door + (middle - door).normalized() * OLGRA_WAITS_OUT)

## The player is Olgra (crater.start_solo): the MC and Donat wait at the top
## of the near stairs. On a load she starts again at the cooler's door.
func start_olgra(at: Vector2 = Vector2.INF) -> void:
	var olgra := world.party_olgra
	if not is_instance_valid(olgra):
		return
	var wait := world.marker(MC_WAITS)
	crater.start_solo("olgra", {"mc": wait, "donat": wait + DONAT_WAITS_OFF}, _on_olgra_down, olgra_doors(),
		["Olgra", "(To herself.) Not yet. This floor first, and the children."])
	olgra.place(world._walkable(world.marker(OLGRA_FROM)) if at == Vector2.INF else at)
	olgra.velocity = Vector2.ZERO
	world.refresh_camera()
	if world.has_flag(BOJKO_MET) and not world.has_flag(BOJKO_FLED):
		olgra.place(world._walkable(world.marker("kdorm_c_at") + Vector2(0, 30)))
		world.refresh_camera()
		GameState.notify("The duel with Bojko starts again.")
		_start_bojko()

# ---------- Bojko ----------

## At dormitory C's door, with the keys: Bojko has not come yet.
func bojko_pending() -> bool:
	return olgra_part() and not world.has_flag(BOJKO_FLED)

func dueling() -> bool:
	return is_instance_valid(bojko) and not bojko.is_queued_for_deletion()

## Olgra goes to open C: Bojko comes down the far stairs. The duel starts
## after a save (BOJKO_MET).
func bojko_comes() -> void:
	if dueling():
		return
	world._scene(world._lines([
		["", "The key is in C's lock when Olgra's hand stops on it. On the far stairs, a tread: slow, heavy, the heel set down first, and a long shaft knocking once on every step."],
		["Olgra", "(Without turning round.) I know that walk."],
		["Bojko", "(He comes out of the far stairwell into the lava light, the lance on his shoulder.) Two hundred and six. You were one of us, and now you steal Gregorio's children for the ghetto."],
		["Olgra", "They were never his. And I was never yours, Bojko. I only stood in the same line."],
		["Bojko", "(He lowers the lance.) Then you will fall like a deserter. Off the gallery, into the dark."],
	]), func() -> void:
		world.set_flag(BOJKO_MET)
		_save()
		_start_bojko())

func _start_bojko() -> void:
	_clear_bojko()
	KudFighter.reset_shared()
	bojko = KudBojko.create(world._walkable(world.marker(BOJKO_FROM)), "storm_bojko")
	world.actors_root.add_child(bojko)
	bojko.focus_target = world.party_olgra
	# She gets her breath back while they talk: the duel starts her at full health.
	var olgra := world.party_olgra
	if is_instance_valid(olgra) and not olgra.down:
		olgra.health = olgra.max_health
		olgra._refresh_health_bar()
	GameState.notify(status())

## Driven down to his floor health (storm_bojko's floor_share): he spreads the
## Hussar Wings and glides across the crater to the far stairs and up.
func _bojko_flees() -> void:
	var centre := crater._room_world(ROOM, PhoenixCrater.crater_centre(ROOM))
	var stairs := world._walkable(world.marker(BOJKO_FROM))
	bojko.escape([centre, stairs], func() -> void:
		_clear_bojko()
		world._scene(world._lines([
			["Bojko", "(From the far stairs, already above her, the wings folding.) Not here, two hundred and six. Gregorio will hear who came for his children tonight. We will finish this at the top of the mountain."],
			["", "His steps go up the far stairs, fast now, and are gone."],
			["Olgra", "(Breathing hard. She turns the key in C's lock.) Let him run to his President."],
		]), func() -> void:
			world.set_flag(BOJKO_FLED)
			_save()
			crater.storm._open_dorm("kdorm_c")))

func _clear_bojko() -> void:
	if is_instance_valid(bojko):
		bojko.queue_free()
	bojko = null

## Olgra down on her floor is a defeat, as the MC's is: the last save loads.
func _on_olgra_down() -> void:
	if olgra_part():
		GameState.player_defeated.emit.call_deferred()

## A, B and C are open: the children wait with Olgra in the hall (OLGRA_DONE,
## it saves), and the player is the MC again, at the top of the near stairs
## with Donat. The teachers' floor goes on from there (KyTeachersNight).
func children_out() -> void:
	world._scene(world._lines([
		["", "The children of A, B and C stand along the gallery in pairs, the small ones holding the big ones' hands, their backs to the wall. Luka has hold of Olgra's sleeve and will not let go."],
		["Olgra", "(In her own voice.) We wait here, together, for my friends. Nobody goes near the edge, and nobody goes down the stairs. When they come, we all go out together."],
		["", "One floor up, at the top of the near stairs, the MC and Donat hear the fighting below stop."],
	]), func() -> void:
		world.set_flag(OLGRA_DONE)
		var wait := world._walkable(world.marker(MC_WAITS))
		mc_with_donat()
		world.party_donat.place(world._walkable(wait + DONAT_WAITS_OFF))
		world.player.global_position = wait
		world.player.velocity = Vector2.ZERO
		GameState.remember_player_position(wait)
		world.refresh_camera()
		var ui := world._ui()
		if ui != null:
			ui.refresh_location()
		_save()
		GameState.notify(crater.status()))

## From OLGRA_DONE until the reunion, outside the solo parts of the teachers'
## floor and Opto's: the player is the MC with Donat following, and Olgra
## waits with the children in the hall (crater.start_solo with Donat as company).
func mc_with_donat() -> void:
	crater.start_solo("mc", {"olgra": olgra_waits_at()}, Callable(), [], [], ["donat"])

## After a load, from OLGRA_DONE until the reunion: Olgra back in the hall
## with the children, holding there; she cannot be taken over.
func place_olgra_waiting() -> void:
	var olgra := world.party_olgra
	if world.party == null or not is_instance_valid(olgra):
		return
	if olgra.down:
		olgra.revive(olgra.max_health)
	var at := olgra_waits_at()
	olgra.place(at)
	olgra.hold_at(at, "hold")
	world.party.set_playable(olgra, false)

func status() -> String:
	if not olgra_part():
		return ""
	if not world.has_flag("storm_floor_dorms"):
		return "You are Olgra, alone in the dark dormitory hall: Hutsul and Csikós from the barricaded stairs door, and the guards with lanterns from the dormitory doors, come at you. The MC and Donat wait at the top of the near stairs. Torches by the doors, lamps at the stairs and the lava's glow light the gallery."
	if dueling():
		return "You are Olgra, alone against Bojko of the KUD on the gallery by the crater. Drive him back. The red band is the path of his Hussar Wings; inside the gold ring of his planted lance you are slow. Z repeats your strike twice, X counters a blow you see coming, C breaks the blows being readied near you."
	if not _met_matron() or guards_left() > 0:
		return "You are Olgra. The hall is clear. The matron keeps the dormitory keys in her room off the hall: knock the guards' knock, or come in from the wash room. The boot room and the wash room have guards of their own."
	return "You are Olgra. Open dormitories A, B and C (%d of 3 open); Luka is behind C. The children wait with you in the hall." % crater.storm.dorms_open()

## The pair's fight on this floor starts (PhoenixCrater._pair_intro): the hall
## guards come at the party with it (25 bot runs, 2026-11-28: 16 s and the MC
## down to about 70 of 120, against 34 s and about 45 when the guards are
## fought first on their own). Returns the scene's lines.
func pair_begins() -> Array:
	if not _guards_down():
		_charge()
		return [
			["", "At each dormitory door a guard swings his lantern round. \"The cooler! They're out of the cooler!\" A sword, a spear and a bow come away from the doors. By the bunks piled against the stairs door, two seniors turn round: grown men in the costumes of the old school pageant."],
			["Hutsul", "(He spins an axe on its strap.) Olgra! They said you would come crawling back one day. Not through the cooler."],
			["Csikós", "(A crack of his whip, for the echo.) Lights out was an hour ago, little ones. Back to your beds, or over the edge."],
			["Olgra", "(To herself.) Hutsul's axe comes back to his hand; it hits on the way out and on the way back. The whip holds you where you stand. And the guards from the doors. Back to the wall, two hundred and six."],
		]
	return [
		["", "By the bunks piled against the stairs door, two seniors step out of the dark: grown men in the costumes of the old school pageant."],
		["Hutsul", "(He spins an axe on its strap.) Olgra! They said you would come crawling back one day. You got past the door guards. Not past us."],
		["Csikós", "(A crack of his whip, for the echo.) Lights out was an hour ago, little ones. Back to your beds, or over the edge."],
		["Olgra", "(To herself.) Hutsul's axe comes back to his hand; it hits on the way out and on the way back. The whip holds you where you stand. Back to the wall."],
	]

## Lines for opening dormitory `id` with the matron's keys (PhoenixStorm._open_dorm).
func dorm_lines(id: String, lines: Array) -> Array:
	if not has_keys():
		return lines
	var out: Array = [["", "Olgra takes the matron's ring, not the sergeant's: the key with %s scratched on its bow turns without a sound." % id.right(1).to_upper()]]
	out.append_array(lines)
	return out

# ---------- putting everyone in place ----------

func sync() -> void:
	var here := crater.on()
	var on := night_on()
	if not on:
		_clear_alerted()
	elif not world.has_flag("storm_floor_dorms"):
		_place_guards()
	var dark := here and not world.has_flag("storm_done")
	_dark.visible = dark
	for lamp in _lights:
		lamp.visible = dark
	var piled := here and not world.has_flag("storm_dorms_barricade")
	for pile in _barricades:
		pile.visible = piled
		pile.queue_redraw()
	world._show(tibi, here and not world.has_flag("storm_done"))
	world._show(matron, here and not crater.opto_part())
	if dueling() and not (olgra_part() and world.has_flag(BOJKO_MET) and not world.has_flag(BOJKO_FLED)):
		_clear_bojko()

## The hall guards who are not down stand at their dormitory doors, still
## until the fight starts.
func _place_guards() -> void:
	for i in GUARDS.size():
		if _down(i) or (guards.has(i) and is_instance_valid(guards[i])):
			continue
		var settings: Dictionary = GUARDS[i]
		guards[i] = _spawn("KyDormsGuard_%d" % i, String(settings["kind"]), String(settings["weapon"]), world._walkable(world.marker(String(settings["door"])) + Vector2(settings.get("off", Vector2.ZERO))),
			"story_kydorms_guard_%d" % i, "storm_dorms_guard_%d_down" % i)

## The hall guards come off their doors at the party once the scene ends.
func _charge() -> void:
	_place_guards()
	for i: int in guards:
		var enemy = guards[i]
		if is_instance_valid(enemy) and enemy.health > 0 and not _to_wake.has(enemy) and enemy.process_mode == Node.PROCESS_MODE_DISABLED:
			_to_wake.append(enemy)

## A soldier of this night: still (PROCESS_MODE_DISABLED) until woken, with a
## lantern, and `flag` set when he goes down.
func _spawn(id: String, kind: String, weapon: String, at: Vector2, story_id: String, flag: String) -> Enemy:
	var enemy := Enemy.new()
	enemy.name = id
	enemy.configure(kind, ART + String(PhoenixStorm.YARD_GUARD_ART[kind]), world._walkable(at), story_id)
	enemy.relentless = true
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.defeated.connect(func(_id: String) -> void: world.set_flag(flag))
	world.actors_root.add_child(enemy)
	enemy.state = Enemy.State.CHASE
	_arm(enemy, weapon)
	_add_lantern(enemy)
	alerted.append(enemy)
	return enemy

## The sword or bow drawn on a soldier whose sprite has none (the KinderYouth
## guard's spear is in his sprite), in the shapes the Enemy draws for its own.
func _arm(enemy: Enemy, weapon: String) -> void:
	var line := Line2D.new()
	line.name = "Weapon"
	line.width = 2.0
	line.z_index = 2
	match weapon:
		"sword":
			line.points = PackedVector2Array([Vector2(7, -5), Vector2(11, -12), Vector2(13, -20)])
			line.default_color = Color("d7e3e4")
		"bow":
			line.points = PackedVector2Array([Vector2(9, -19), Vector2(13, -16), Vector2(15, -12), Vector2(13, -8), Vector2(9, -6), Vector2(9, -19)])
			line.default_color = Color("ba8953")
		_:
			line.free()
			return
	enemy.add_child(line)

func _clear_alerted() -> void:
	for enemy in alerted:
		if is_instance_valid(enemy):
			enemy.queue_free()
	alerted.clear()
	guards.clear()
	_to_wake.clear()
	_own_fight = false

## After a load: everyone of this night is put back as the save has it.
## PhoenixCrater.resume starts Olgra's part again after this (start_olgra).
func resume() -> void:
	_clear_alerted()
	_clear_bojko()
	sync()
	if crater.on() and world.has_flag("storm_cooler_out") and not world.has_flag("storm_split"):
		_split_scene()

## The wash room's post, if it is still up, comes too: into the room at `to`.
func _call_wash(to: Vector2) -> int:
	var came := 0
	for enemy in crater.post_guards.get("dorms_wash", []):
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.health > 0:
			enemy.global_position = world._walkable(to)
			enemy.velocity = Vector2.ZERO
			enemy.relentless = true
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			_to_wake.append(enemy)
			if not alerted.has(enemy):
				alerted.append(enemy)
			came += 1
	return came

func _wash_awake() -> bool:
	for enemy in crater.post_guards.get("dorms_wash", []):
		if is_instance_valid(enemy) and enemy.health > 0 and enemy.process_mode != Node.PROCESS_MODE_DISABLED:
			return true
	return false

func _save() -> void:
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)

# ---------- every frame ----------

func _physics_process(_delta: float) -> void:
	if not crater.on():
		return
	var ui := world._ui()
	if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
		return
	# Fighters held through a scene come at the party once the fight is on.
	if not _to_wake.is_empty() and (crater.fight_floor == ROOM or not crater.fighting()):
		for enemy in _to_wake:
			if is_instance_valid(enemy):
				enemy.process_mode = Node.PROCESS_MODE_INHERIT
				enemy.state = Enemy.State.CHASE
		_to_wake.clear()
	# The hall guards are always in the pair's fight here, also when a load
	# placed them again after the fight had started.
	if crater.fight_floor == ROOM:
		for enemy in guards.values():
			if is_instance_valid(enemy) and enemy.health > 0 and enemy.process_mode == Node.PROCESS_MODE_DISABLED:
				enemy.process_mode = Node.PROCESS_MODE_INHERIT
				enemy.state = Enemy.State.CHASE
	if _own_fight and guards_left() == 0:
		_own_fight = false
		if not crater.fighting():
			_save()
	if dueling() and not bojko.escaping() and bojko.health <= bojko.floor_health():
		_bojko_flees()
	if not night_on():
		return
	_wake_room_posts()
	if world.area() == "ky_dm_cooler" and crater._inside("ky_dm_cooler") and not world.has_flag("storm_cooler_boy"):
		_tibi_scene()

## The dormitory floor's posts come at the party as soon as it is in their room.
func _wake_room_posts() -> void:
	for post: String in ROOM_POSTS:
		if not crater.post_guards.has(post) or not crater._inside(String(PhoenixCrater.POSTS[post][0])):
			continue
		for enemy in crater.post_guards[post]:
			if is_instance_valid(enemy) and enemy.process_mode == Node.PROCESS_MODE_DISABLED and not _to_wake.has(enemy):
				enemy.process_mode = Node.PROCESS_MODE_INHERIT
				enemy.state = Enemy.State.CHASE

# ---------- the spots ----------

## Handles a spot of the night. True when it did something.
func use_spot(id: String) -> bool:
	if not crater.on() or crater.opto_part():
		return false
	# During the duel the hall's doors stay shut; a fall to the yard climbs back as ever.
	if dueling() and world.area() == ROOM and PhoenixWorld.LINKS.has(id):
		world._tell("Olgra", "(To herself.) Not with Bojko at my back.")
		return true
	match id:
		"kdorm_a", "kdorm_b", "kdorm_c":
			# A dormitory still shut opens here (the children come out, and at C
			# Bojko comes first): this runs before PhoenixCrater._solo_door,
			# which would otherwise walk Olgra in through the door. Once open,
			# the door leads into it.
			if world.has_flag("storm_dorm_" + id.right(1)):
				return false
			crater.storm._open_dorm(id)
			return true
		"kdmr_near_stairs":
			if world.has_flag("storm_dorms_barricade"):
				return false
			if world.has_flag("storm_cooler_out"):
				# Olgra is out in the hall: a body climbing back from the yard shoves the pile over.
				world.set_flag("storm_dorms_barricade")
				sync()
				GameState.notify("You put your shoulder to the door. On the hall side the pile slides, and the bunks topple clear.")
				return false
			world._scene(world._lines([
				["Donat", "(He puts his shoulder to the door. It gives a finger's width and stops dead.) Something heavy on the other side. Beds, by the sound. They have piled the bunks against it."],
				["Olgra", "Then not this way. Find another way round. The linen store is up those steps, and the linen store has a door to the cooler."],
			]))
			return true
		"kdmh_near_stairs":
			if world.has_flag("storm_dorms_barricade") or crater.fighting():
				return false
			world.set_flag("storm_dorms_barricade")
			_save()
			world._scene(world._lines([
				["", "Olgra takes the top bunk by its legs and walks it off the pile, then the next, and drags the mattresses aside."],
				["Olgra", "(To herself.) Who stacks beds against a door? Children sleep in these."],
			]))
			return true
		"kdmr_cooler":
			if world.has_flag("storm_cooler_out"):
				world._tell("", "The bar has dropped back into its hooks on the hall side, and Tibi has shot the bolt on this side again.")
				return true
			if not world.has_flag("storm_cooler_boy"):
				_tibi_scene()
				return true
			_wire_scene()
			return true
		"kdmh_cooler":
			if world.has_flag("storm_cooler_out"):
				world._tell("", "The cooler's door, barred again on this side. Through the gap Tibi whispers that he is fine, and that he was asleep the whole time.")
				return true
		"kdmh_matron":
			if not _met_matron() and not world.has_flag("kbolt_dorms_1_open"):
				if crater.fighting() or guards_left() > 0:
					world._tell("", "The matron's door, bolted on her side. Not with the guards still up.")
					return true
				_knock()
				return true
		"kdm_wash_matron":
			if not _met_matron():
				_from_wash()
				return true
	return false

# ---------- Tibi ----------

func _tibi_scene() -> void:
	world.set_flag("storm_cooler_boy")
	world._scene(world._lines([
		["", "The cooler: a bare cell, a bucket, a slit of a window onto the shaft. A boy in the children's smock sits against the wall with his knees up and no blanket."],
		["Tibi", "(He scrambles into the corner.) I didn't do it again! I'm being quiet! Matron said till morning!"],
		["Olgra", "(She crouches down.) Hush. We are not the guards. What is your name?"],
		["Tibi", "Number forty... no. Tibi. (He looks at Donat, then at you, and sits up straighter.) You came through the linen. The stairs door is no good, the guards piled our beds on it. Seniors' orders."],
		["Tibi", "But this door's got a bar on the hall side, not a lock. It sits in two hooks. (He pulls a bit of wire from his sleeve, out of his bunk spring.) Push this through the gap at the top and lift. I can't reach. You can."],
		["Tibi", "There's a guard at every dormitory door, with a lantern, to keep us in. They heard the fight in the yard, they know you're coming. And the seniors are by the stairs door."],
	]))

func _wire_scene() -> void:
	world.set_flag("storm_cooler_out")
	world.move_player(world._walkable(world.marker("kdmh_cooler_at")))
	_save()
	world._scene(world._lines([
		["", "You push Tibi's wire through the gap at the top of the door, feel for the bar, and lift. It scrapes up out of its hooks; Donat catches it before it hits the floor."],
		["Tibi", "(Whispering, behind you.) Go! I'll shoot the bolt again. If they look in, I was asleep."],
		["", "The door opens a crack on a hall round the crater, as wide as a city square. Far below the lava glows; above, floor on floor of galleries ring it, with no railing anywhere. It is lights out: the hall is dark but for a torch by each dormitory door, a lamp at the stairs and the lava's glow. In front of each dormitory door stands a guard with a lantern."],
	]), _split_scene)

## At the cooler's door the squad splits ("storm_split", it saves; user,
## 2026-11-28): Olgra takes this floor alone, and the MC and Donat go back
## through the linen store and up the near stairs to the teachers' floor, and
## wait at the top (MC_WAITS). The player is Olgra (start_olgra).
func _split_scene() -> void:
	world._scene(world._lines([
		["Olgra", "(She holds the door before it swings wide.) Wait. I'll take this floor, the children are mine to get out."],
		["Donat", "(At the crack.) Eleven out there. Two seniors, and nine guards at the dormitory doors, two of them sergeants."],
		["Olgra", "I know every board of this gallery, and they know I do. You two go up: back through the linen store, and up the near stairs to the teachers' floor. The bunks are only on the hall side of that door. Wait for me at the top."],
		["MC", "And if they are too many for you?"],
		["Olgra", "(She rolls her shoulders, the way she did before a bout.) Then I was a poor senior. Go."],
		["", "The MC and Donat go back through the cooler. Tibi shoots the bolt behind them. Olgra steps out into the dark hall alone."],
	]), func() -> void:
		world.set_flag("storm_split")
		var olgra := world.party_olgra
		if is_instance_valid(olgra):
			olgra.health = olgra.max_health
		start_olgra()
		_save()
		GameState.notify("You are Olgra. The MC and Donat wait at the top of the near stairs."))

func _talk_tibi() -> void:
	if world.has_flag("storm_cooler_out"):
		world._tell("Tibi", world.next_line("ky_tibi", [
			"(Through a yawn he does not mean.) I was asleep. The whole time.",
			"When you open the dormitories, tell Matron it wasn't me. Or tell her it was. I don't care any more.",
		]))
	else:
		world._tell("Tibi", "Through the gap at the top. Lift, don't push.")

# ---------- the matron ----------

func _met_matron() -> bool:
	return world.has_flag("storm_matron_keys") or world.has_flag("storm_matron_screamed")

## At her door to the hall: Olgra knocks the guards' knock.
func _knock() -> void:
	var knock := ["Olgra", "(She knocks: two slow, one quick.) The guards' knock. Some things you never forget."]
	world._scene(world._lines([knock,
		["", "The bolt slides back. The door opens a crack, and a woman in a white cap looks out, expecting a guard."],
	]), Callable(), [
		{"label": "Slip in quietly, a finger to your lips", "action": func() -> void: _come_in("kdmr_matron_at", false)},
		{"label": "Shove the door and rush in", "action": func() -> void: _come_in("kdmr_matron_at", true)},
	])

## From the wash room: her side door stands ajar.
func _from_wash() -> void:
	if _wash_awake():
		world._scene(world._lines([
			["", "The matron has heard the fight in the wash room. She is at her other door when you come in, drawing its bolt."],
		]), func() -> void: _come_in("kdm_matron_wash_at", true))
		return
	world._scene(world._lines([
		["", "The matron's side door stands ajar. A lamp burns inside, and somebody is humming."],
	]), Callable(), [
		{"label": "Slip in quietly, a finger to your lips", "action": func() -> void: _come_in("kdm_matron_wash_at", false)},
		{"label": "Rush in", "action": func() -> void: _come_in("kdm_matron_wash_at", true)},
	])

func _come_in(stand: String, careless: bool) -> void:
	world.move_player(world._walkable(world.marker(stand)))
	if careless:
		_scream()
	else:
		_keys()

func _keys() -> void:
	world.set_flag("storm_matron_keys")
	world.set_flag("kbolt_dorms_1_open")
	_save()
	world._scene(world._lines([
		["", "The matron backs against her dresser with the ring of keys behind her, too frightened to scream."],
		["Olgra", "(Quietly.) Matron. Two hundred and six. You sewed my name in my collar, before they unpicked it."],
		["Matron", "...Olgra? (She looks at the door, then down at the keys.) They will say I gave them to you."],
		["Olgra", "Then say I took them. I was always the one they blamed."],
		["", "She puts the ring in Olgra's hand: three long keys, with A, B and C scratched on their bows."],
	]), func() -> void:
		GameState.notify("The matron's keys open dormitories A, B and C."))

## She screams for the guards: two soldiers (CALLED) run up the far stairs and
## in through her hall door, and the wash room's guards, if they are still up,
## through her side door.
func _scream() -> void:
	world.set_flag("storm_matron_screamed")
	world.set_flag("kbolt_dorms_1_open")
	crater.sync_doors()
	var inside := world.marker("kdmr_matron_at")
	# Through the hall door the party is a few steps into the room when the guards come in behind it.
	if world.controlled_actor().global_position.distance_to(inside) < 24.0:
		var middle: Vector2 = (world.area_rects["ky_dm_matron"] as Rect2).get_center()
		world.move_player(world._walkable(inside.lerp(middle, 0.6)))
	for i in CALLED.size():
		var settings: Dictionary = CALLED[i]
		_to_wake.append(_spawn("KyDormsCalled_%d" % i, String(settings["kind"]), String(settings["weapon"]),
			inside + Vector2(-10.0 + 20.0 * i, 6.0), "story_kydorms_called_%d" % i, "storm_matron_called_%d_down" % i))
	var wash := _call_wash(world.marker("kdm_matron_wash_at"))
	_own_fight = true
	var lines: Array = [
		["Matron", "(She screams.) GUARDS! GUAAARDS! Strangers! Strangers in my room!"],
		["", "Boots on the far stairs. The hall door bangs open, and two guards come in with their lanterns up."],
	]
	if wash > 0:
		lines.append(["", "Behind you the side door from the wash room bangs open as well."])
	world._scene(world._lines(lines))

func _talk_matron() -> void:
	if has_keys():
		world._tell("Matron", world.next_line("ky_matron_keys", [
			"(She sits on her bed with her hands in her lap.) Take them out of here. Take them all out.",
			"I sewed their names in their collars when they came. Then the Headmaster had the names unpicked and numbers put in instead.",
		]))
	elif world.has_flag("storm_matron_screamed"):
		world._tell("Matron", "(She holds the keys to her chest.) Not to you. Never to you. The children are asleep. They are always asleep after lights out.")
	else:
		world._tell("Matron", "(She holds the dormitory keys behind her back.) The children are asleep. They are always asleep after lights out. That is the rule.")
