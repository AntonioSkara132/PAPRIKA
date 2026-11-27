class_name PhoenixStorm
extends Node

## The night the MC, Donat, Olgra and the Lenovijan fighters from the ghetto
## storm the KinderYouth school inside Phoenix's volcano, to free the children
## and get Opto out before Gregorio puts the MC and Opto in the arena (user,
## 2026-11-27; concept sheet art/concepts/phoenix_ky_volcano_concept.png). It
## starts in the family's shack after Olgra's story (PhoenixEscape, "mc_out").
## Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  - "storm_planned": talking to Olgra in the shack brings in the Lenovijan
##    fighters, and Olgra lays out the plan. Donat and Olgra join the party.
##  - "storm_dusk": the day passes in the shack. At dusk the party and three of
##    the fighters, who follow the MC, walk from the shack to the quarry gate.
##    Soldiers are out looking for the MC: the two the MC got past in the escape
##    (PhoenixEscape.GUARDS "checkpoint" and "bridge") and one more on the square
##    below the quarry road (DUSK_GUARDS). Being seen puts the MC back at the
##    last DUSK_POINTS they reached.
##  - "storm_in_adit": near the quarry gate the fighters go up a goat path to the
##    school's front gate, roll a burning slag cart into its guardhouse, and the
##    quarry gate's guards run up the road to the fire (a cutscene). The gate is
##    left open, and the party goes through the quarry into the old adit.
##  - the lava tube: the adit comes out in a lava tube under the school. Three
##    school guards stand in it and turn their heads to a timetable, as the
##    soldiers in the city do (PhoenixEscape.EscapeGuard, the same cones and
##    suspicion). Vents in the floor glow and then spit: whoever stands on one
##    then is burned. Being caught costs nothing but the way back to the start of
##    the tube.
##  - "storm_tube_done": the tube comes up in a storeroom off the drill yard.
##    Olgra throws a flare, the fighters come through the gate, and the party
##    and the fighters fight the school guard who stayed in the yard; when it is
##    down to HALL_WAVE_AT, more guards run out of the school hall. A defeat
##    loads the save made on the storeroom stairs.
##  - "storm_yard_won": Olgra takes the keys from the sergeant. The three
##    dormitories ("storm_dorm_a", "_b", "_c"; Luka, the ghetto mother's youngest,
##    is behind C) and Opto's room behind the school hall ("storm_opto": he comes
##    willingly and joins the party) can be done in either order.
##  - "storm_done": all the children and Opto are out. Veki comes next, and
##    that part is not built yet.

const ART := PhoenixWorld.ART
## The soldier on the square at the foot of the quarry road at dusk: he watches the
## mouth of the street up from the Great Bridge, then looks north across the square.
const DUSK_GUARDS := [
	{"id": "square", "art": "soldier_cossack", "post": Vector2(960, 440), "looks": [Vector2(-0.8, 0.6), Vector2.UP], "hold": [2.4, 3.0], "reach": 90.0, "start": 0.0},
]
## The escape's soldiers who are out again at dusk (PhoenixEscape.GUARDS ids).
const DUSK_ESCAPE_GUARDS := ["checkpoint", "bridge"]
## Where Olgra pulls the MC back to when a soldier sees them at dusk: the shack door,
## the west bank below the checkpoint, the road west of it, and the avenue north of
## the Great Bridge. Each counts once the MC has been within DUSK_POINT_REACH of it.
const DUSK_POINTS := [Vector2(1700, 1244), Vector2(1164, 1172), Vector2(900, 900), Vector2(908, 652)]
const DUSK_POINT_REACH := 40.0
## Near the quarry gate (PhoenixOptoLeaves.GATE_STOP) the party stops and the fighters go.
const DIVERSION_REACH := 110.0
## Where the fighters climb off the road (a goat path up to the school's front gate),
## and where the quarry gate's guards run to when the bells ring.
const GOAT_PATH := Vector2(1120, 400)
const GUARDS_RUN_TO := Vector2(1284, 330)
## How far behind the MC each following fighter keeps, along the way the MC walked.
const FOLLOW_GAP := 22.0
const FOLLOW_SPEED := 120.0
## Opto on the edge of his bed, before the MC comes in (room "ky_opto").
const OPTO_SITS := Vector2(1630, 3886)
## The Lenovijan fighters in the shack while Olgra plans (the room "family_shack").
const SHACK_FIGHTERS := [Vector2(1600, 1566), Vector2(1636, 1574), Vector2(1700, 1556)]
## Positions inside the volcano rooms are the rooms' own pixels (tools/create_phoenix_ky_rooms.py);
## the rooms are drawn at 2x, so a room pixel is two world pixels from the room's origin.
const ROOM_SCALE := 2.0
## The tube's guards: post, the directions they look in turn and how long they hold each,
## how far they see (world pixels), and where in the timetable they start.
const TUBE_GUARDS := [
	{"id": "south", "post": Vector2(110, 124), "looks": [Vector2.LEFT, Vector2.RIGHT], "hold": [2.4, 2.4], "reach": 90.0, "start": 0.0},
	{"id": "bridge", "post": Vector2(228, 16), "looks": [Vector2.DOWN, Vector2.LEFT], "hold": [2.2, 2.6], "reach": 90.0, "start": 0.0},
	{"id": "north", "post": Vector2(96, 13), "looks": [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT], "hold": [2.0, 1.6, 2.0], "reach": 90.0, "start": 1.0},
]
## The vents (room pixels) and where in their cycle each starts.
const VENTS := [[Vector2(80, 92), 0.0], [Vector2(130, 92), 1.3], [Vector2(96, 46), 2.0], [Vector2(156, 46), 3.1]]
## A vent's cycle: quiet, then glowing (the warning), then spitting.
const VENT_CYCLE := 4.0
const VENT_GLOW_AT := 2.6
const VENT_SPIT_AT := 3.4
const VENT_REACH := 16.0
const VENT_DAMAGE := 14
## The school guard in the drill yard: kind and room pixel. The sergeant has the keys.
const YARD_GUARDS := [
	["ky_guard", Vector2(100, 60)], ["ky_guard", Vector2(140, 60)], ["breecian_swordsman", Vector2(90, 96)],
	["breecian_swordsman", Vector2(150, 96)], ["breecian_archer", Vector2(80, 34)], ["breecian_archer", Vector2(160, 34)],
	["ky_sergeant", Vector2(120, 104)], ["ky_guard", Vector2(60, 116)], ["ky_guard", Vector2(180, 116)],
]
## The guards who run out of the school hall when the yard's own guard is down to
## HALL_WAVE_AT: they were at their supper and come out half-dressed.
const HALL_GUARDS := [
	["breecian_swordsman", Vector2(110, 22)], ["breecian_swordsman", Vector2(130, 22)],
	["ky_guard", Vector2(100, 30)], ["ky_guard", Vector2(140, 30)], ["breecian_archer", Vector2(120, 16)],
]
const HALL_WAVE_AT := 2
const YARD_GUARD_ART := {
	"ky_guard": "ky_guard.png", "breecian_swordsman": "soldier_cossack.png",
	"breecian_archer": "soldier_chokha.png", "ky_sergeant": "soldier_cossack.png",
}
## The Lenovijan fighters, who come in through the yard gate: art, weapon, room pixel.
const FIGHTERS := [
	["citizen_2.png", "spear", Vector2(62, 132)], ["refugee_1.png", "sword", Vector2(76, 128)],
	["citizen_5.png", "sword", Vector2(90, 132)], ["refugee_3.png", "bow", Vector2(66, 140)],
	["citizen_7.png", "spear", Vector2(84, 140)], ["refugee_4.png", "bow", Vector2(100, 138)],
]
## Quarry workers and refugees, about as strong as the school's guards (levels 3 to 5):
## the health and blow of a level-4 soldier.
const FIGHTER_HEALTH := 38
const FIGHTER_DAMAGE := 7
## The KinderYouth children's art (the same children as on Krpa).
const KIDS := [
	"res://assets/art/krpa/kid_0.png", "res://assets/art/krpa/kid_1.png", "res://assets/art/krpa/kid_2.png", "res://assets/art/krpa/kid_3.png",
	"res://assets/art/krpa/kid_4.png", "res://assets/art/krpa/kid_5.png", "res://assets/art/krpa/kid_6.png", "res://assets/art/krpa/kid_7.png",
]
## The dormitory doors (room pixels of "ky_dorms"), and the flag each sets.
const DORMS := {"kdorm_a": 40, "kdorm_b": 110, "kdorm_c": 180}

## A vent in the floor of the tube, drawn as a glow that brightens before it spits.
class Vent extends Node2D:
	var phase := 0.0
	var clock := 0.0
	var burned := false

	func state() -> String:
		var t := fmod(clock + phase, PhoenixStorm.VENT_CYCLE)
		if t >= PhoenixStorm.VENT_SPIT_AT:
			return "spit"
		if t >= PhoenixStorm.VENT_GLOW_AT:
			return "glow"
		return "quiet"

	func _draw() -> void:
		match state():
			"spit":
				draw_circle(Vector2.ZERO, PhoenixStorm.VENT_REACH, Color(1.0, 0.55, 0.15, 0.75))
				draw_circle(Vector2.ZERO, PhoenixStorm.VENT_REACH * 0.55, Color(1.0, 0.9, 0.5, 0.9))
			"glow":
				draw_circle(Vector2.ZERO, PhoenixStorm.VENT_REACH, Color(1.0, 0.35, 0.1, 0.30))
			_:
				draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.3, 0.1, 0.25))

var world: PhoenixWorld
var tube_guards: Array[PhoenixEscape.EscapeGuard] = []
var vents: Array[Vent] = []
var suspicion := 0.0
var times_caught := 0
var enemies: Array[Enemy] = []
var allies: Array[RaidSoldier] = []
var _grace := 0.0
var _tube_told := false
var _fighting := false
var _hall_out := false
var _scene_on := false
var _label: Label
var _shack_fighters: Array[StationStaff] = []
var _yard_fighters: Array[StationStaff] = []
var _children := {}
var _luka: StationStaff
## The soldiers out at dusk: the escape's two and DUSK_GUARDS.
var dusk_guards: Array[PhoenixEscape.EscapeGuard] = []
var _dusk_point := 0
## True while the Lenovijans are in the shack for the plan (after the knock).
var _fighters_in := false
## The way the controlled actor has walked at dusk, newest first; the fighters follow it.
var _trail: Array[Vector2] = []
var _cutscene := false
var _opto_figure: StationStaff

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

# ---------- the state ----------

## From the end of Olgra's story in the shack (PhoenixEscape's "mc_out") on.
func active() -> bool:
	return world.confrontation.active() and world.has_flag("mc_out")

## Donat and Olgra are in the party from the plan on.
func with_party() -> bool:
	return active() and world.has_flag("storm_planned")

## Opto is back in the party once the MC has found him in his room.
func opto_back() -> bool:
	return active() and world.has_flag("storm_opto")

## From dusk until the party is through the quarry gate.
func walking_to_quarry() -> bool:
	return active() and world.has_flag("storm_dusk") and not world.has_flag("storm_in_adit")

## The quarry gate stands open after the fighters' fire at the school (PhoenixOptoLeaves).
func gate_open() -> bool:
	return active() and world.has_flag("storm_in_adit")

func in_tube() -> bool:
	return active() and world.has_flag("storm_in_adit") and not world.has_flag("storm_tube_done")

func fighting() -> bool:
	return _fighting

func dorms_open() -> int:
	var count := 0
	for id: String in DORMS:
		if world.has_flag("storm_dorm_" + id.right(1)):
			count += 1
	return count

func status() -> String:
	if world.has_flag("storm_done"):
		return "The children are out of the dormitories and Opto is with you, in the KinderYouth school inside the volcano. What comes next is not built yet."
	if world.has_flag("storm_yard_won"):
		return "The drill yard is taken and Olgra has the keys. Open the three dormitories, west of the yard (%d of 3 open), and find Opto in his room behind the school hall, north of the yard%s." % [dorms_open(), " (found)" if world.has_flag("storm_opto") else ""]
	if world.has_flag("storm_tube_done"):
		return "In the drill yard of the KinderYouth school. Beat the school guard with the Lenovijan fighters."
	if world.has_flag("storm_in_adit"):
		if world.area() in ["volcano_adit", "lava_tube"]:
			return "Inside the volcano. Go through the old quarry adit and the lava tube to the storeroom stairs at its far end. Keep out of the guards' sight, and off the vents when they glow."
		return "The quarry gate is open and its guards have run to the fire at the school. Go through the gate to the old adit in the quarry, north of it."
	if world.has_flag("storm_dusk"):
		return "Dusk. Take the fighters from the ghetto to the quarry gate, at the top of the square north of the Great Bridge: over the west bank below the checkpoint, the Great Bridge and the avenue. Soldiers are out looking for you; keep out of their sight."
	if world.has_flag("storm_planned"):
		return "In the shack, waiting for dusk."
	return "In the last shack in the ghetto with Olgra and Donat. Olgra has told how Breecia and Lenovija came to the war, and how Gregorio took her. Talk to her when you are ready to plan the night."

## A room pixel of `room` as a world position on open floor.
func room_point(room: String, at: Vector2) -> Vector2:
	var rect: Rect2 = world.area_rects[room]
	return world._walkable(rect.position + at * ROOM_SCALE)

## Who to look at while `speaker` talks, for the people only this storm puts on the map.
func focus(speaker: String) -> Node2D:
	match speaker:
		"Opto":
			return _opto_figure if _opto_figure != null and _opto_figure.visible else null
		"Lenovijan":
			for fighter in _shack_fighters + _yard_fighters:
				if fighter.visible:
					return fighter
			for ally in allies:
				if is_instance_valid(ally):
					return ally
	return null

# ---------- the people ----------

func _ready() -> void:
	for i in SHACK_FIGHTERS.size():
		var fighter := _figure("shack_fighter_%d" % i, "Lenovijan", ["citizen_2.png", "refugee_1.png", "citizen_5.png"][i], SHACK_FIGHTERS[i])
		fighter.service_requested.connect(func(_id: String, _title: String) -> void: world._tell("Lenovijan", "When Olgra says go."))
		_shack_fighters.append(fighter)
	for i in FIGHTERS.size():
		var fighter := _figure("yard_fighter_%d" % i, "Lenovijan", FIGHTERS[i][0], room_point("ky_yard", FIGHTERS[i][2]))
		fighter.service_requested.connect(func(_id: String, _title: String) -> void: talk_fighter())
		_yard_fighters.append(fighter)
	for id: String in DORMS:
		var kids: Array[StationStaff] = []
		for k in 3:
			var at := Vector2(DORMS[id] - 12 + k * 12, 42 + (k % 2) * 6)
			var kid: String = KIDS[(DORMS.keys().find(id) * 3 + k) % KIDS.size()]
			var child := _figure("child_%s_%d" % [id, k], "Child", kid, room_point("ky_dorms", at))
			child.service_requested.connect(func(_i: String, _t: String) -> void: talk_child())
			kids.append(child)
		_children[id] = kids
	_luka = _figure("luka", "Luka", KIDS[7], room_point("ky_dorms", Vector2(DORMS["kdorm_c"] + 20, 40)))
	_luka.scale = Vector2(0.85, 0.85)
	_luka.service_requested.connect(func(_id: String, _title: String) -> void: world._tell("Luka", "Is Mama at the shack? Can we go now?"))
	_opto_figure = _figure("opto", "Opto", "res://assets/art/skamp/opto.png", OPTO_SITS)
	_opto_figure.remove_from_group("interactable")
	for guard in world.escape.guards:
		if DUSK_ESCAPE_GUARDS.has(String(guard.name).trim_prefix("Escape_")):
			dusk_guards.append(guard)
	for settings: Dictionary in DUSK_GUARDS:
		var dusk_guard := PhoenixEscape.EscapeGuard.new()
		dusk_guard.name = "StormDusk_" + String(settings["id"])
		dusk_guard.configure("phoenix:storm_dusk_" + String(settings["id"]), "Soldier", ART + String(settings["art"]) + ".png", world._walkable(settings["post"]))
		world.actors_root.add_child(dusk_guard)
		dusk_guard.remove_from_group("interactable")
		dusk_guard.setup(settings)
		world.add_child(dusk_guard.cone)
		dusk_guards.append(dusk_guard)
	for settings: Dictionary in TUBE_GUARDS:
		var guard := PhoenixEscape.EscapeGuard.new()
		guard.name = "Storm_" + String(settings["id"])
		guard.configure("phoenix:storm_" + String(settings["id"]), "School Guard", ART + "ky_guard.png", room_point("lava_tube", settings["post"]))
		world.actors_root.add_child(guard)
		guard.remove_from_group("interactable")
		guard.setup(settings)
		world.add_child(guard.cone)
		tube_guards.append(guard)
	for entry: Array in VENTS:
		var vent := Vent.new()
		vent.phase = float(entry[1])
		vent.global_position = (world.area_rects["lava_tube"] as Rect2).position + Vector2(entry[0]) * ROOM_SCALE
		vent.z_index = 50
		world.add_child(vent)
		vents.append(vent)
	_label = Label.new()
	_label.name = "StormAlarm"
	_label.size = Vector2(40, 14)
	_label.position = Vector2(-20, -46)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.z_index = 4000
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.visible = false
	world.player.add_child(_label)
	sync()

func _figure(id: String, title: String, art: String, at: Vector2) -> StationStaff:
	var figure := StationStaff.new()
	figure.name = "Storm_" + id
	figure.configure("phoenix:storm_" + id, title, art if art.begins_with("res://") else ART + art, world._walkable(at))
	figure.z_index = 100 + int(figure.global_position.y)
	world.actors_root.add_child(figure)
	world._show(figure, false)
	return figure

## Puts everyone where the story has them; PhoenixWorld._sync_story calls it last.
func sync() -> void:
	var on := active()
	# A load keeps this world: a fight from before the load ends unless the load is in it too.
	if _fighting and not (on and world.has_flag("storm_tube_done") and not world.has_flag("storm_yard_won")):
		_clear_fight()
	var planned := with_party()
	var walking := walking_to_quarry()
	for i in _shack_fighters.size():
		var fighter := _shack_fighters[i]
		var in_shack := on and _fighters_in and not world.has_flag("storm_planned") and world.area() == "family_shack"
		var was_visible := fighter.visible
		world._show(fighter, in_shack or (walking and not _cutscene) or (_cutscene and fighter.modulate.a > 0.0))
		if in_shack:
			fighter.global_position = world._walkable(SHACK_FIGHTERS[i])
			fighter.modulate.a = 1.0
		elif walking and not _cutscene and not was_visible:
			fighter.modulate.a = 1.0
			_place_followers()
	# Olgra and Donat stand in the shack as people until the plan; then they are in the party.
	if planned:
		world._show(world.guests["olgra"], false)
		world._show(world.escape.donat, false)
	var yard_won := on and world.has_flag("storm_yard_won")
	for fighter in _yard_fighters:
		world._show(fighter, yard_won)
	for id: String in DORMS:
		var open := on and world.has_flag("storm_dorm_" + id.right(1))
		for child: StationStaff in _children[id]:
			world._show(child, open)
	world._show(_luka, on and world.has_flag("storm_dorm_c"))
	world._show(_opto_figure, yard_won and not world.has_flag("storm_opto"))
	_opto_figure.remove_from_group("interactable")
	# The escape's guards are PhoenixEscape's; it hides them after the escape, and they come out again at dusk.
	for guard in dusk_guards:
		world._show(guard, walking)
		guard.remove_from_group("interactable")
		guard.cone.visible = walking
	var tube := in_tube()
	for guard in tube_guards:
		world._show(guard, tube)
		guard.remove_from_group("interactable")
		guard.cone.visible = tube
	for vent in vents:
		vent.visible = tube
	if not tube and not walking:
		_label.visible = false

## Plays the step a load lands in; PhoenixConfrontation.resume calls it.
func resume() -> void:
	if not world.is_inside_tree() or not active():
		return
	var ui := world._ui()
	if ui != null and ui.scene_playing():
		return
	_scene_on = false
	_cutscene = false
	if world.has_flag("storm_planned") and not world.has_flag("storm_dusk"):
		_dusk()
	elif walking_to_quarry():
		_reset_dusk()
		world._sync_story()
		_place_followers()
	elif in_tube():
		_reset_tube()
	elif world.has_flag("storm_tube_done") and not world.has_flag("storm_yard_won"):
		world.move_player(world._walkable(world.marker("kyard_store_at")))
		world._sync_story()
		GameState.notify("The fight in the drill yard starts again.")
		_start_fight()

# ---------- talk ----------

func talk_olgra() -> bool:
	if not active():
		return false
	if not world.has_flag("storm_planned"):
		plan_scene()
	elif world.has_flag("storm_done"):
		world._tell("Olgra", "All of them. Keep them together and keep them moving.")
	elif world.has_flag("storm_yard_won"):
		world._tell("Olgra", world.next_line("olgra_storm_keys", [
			"The dormitories are west of the yard, the hall north. Opto's room is the door behind the stage.",
			"(She weighs the keys in her hand.) I carried this ring for a year, as a senior. I never thought I would use it like this.",
		]))
	elif _fighting:
		world._tell("Olgra", "Talk later!")
	elif in_tube():
		world._tell("Olgra", world.next_line("olgra_storm_tube", [
			"(A whisper.) Watch their heads. Use the pillars.",
			"When a vent glows, step off it. It spits a moment later.",
		]))
	else:
		world._tell("Olgra", "Stay close.")
	return true

func talk_donat() -> bool:
	if not active():
		return false
	if not world.has_flag("storm_planned"):
		world._tell("Donat", "Tonight they put you in the arena in front of the whole city. We do not let that happen. Talk to Olgra; she has a plan, I can tell.")
	elif world.has_flag("storm_done"):
		world._tell("Donat", "Good. Now let us get out of this oven.")
	elif in_tube():
		world._tell("Donat", "(Very quietly, for him.) I hate tunnels.")
	else:
		world._tell("Donat", world.next_line("donat_storm", [
			"A school with a drill yard and a guard. Some school.",
			"I came back for you, you know. Not for Breecia.",
		]))
	return true

func talk_opto() -> bool:
	if not opto_back():
		return false
	world._tell("Opto", world.next_line("opto_storm", [
		"I'm staying close. I promise.",
		"Some of the children in Dormitory B are from Skrapa. They cried every night the first week.",
	]))
	return true

func talk_fighter() -> void:
	world._tell("Lenovijan", world.next_line("storm_fighter", [
		"We hold the yard. Get the little ones.",
		"Twenty years we have looked at this mountain. Tonight we are inside it.",
	]))

func talk_child() -> void:
	world._tell("Child", world.next_line("storm_child", [
		"Are we going to the arena too?",
		"The seniors said nobody from outside ever comes in here.",
	]))

# ---------- the places ----------

## Handles a spot in the volcano rooms. True when it did something.
func use_spot(id: String) -> bool:
	match id:
		"quarry_adit":
			if not gate_open():
				GameState.notify("The old adit is boarded shut.")
				return true
			return false
		"adit_out":
			if active() and not world.has_flag("storm_done"):
				world._tell("Olgra", "Not back out. The fighters are buying us minutes at the gate, and we use them.")
				return true
			return false
		"adit_cart":
			world._tell("Donat", "(He looks into the cart.) Black glass. They dug for obsidian here, until the rock got too hot to stand on.")
			return true
		"adit_picks":
			world._tell("", "Picks with their handles worn black, left where the last shift put them down.")
			return true
		"tube_bridge":
			world._tell("", "A crust of cooled rock over the lava, a few strides across. It is warm through your boots.")
			return true
		"tube_store":
			if in_tube():
				_reach_yard()
				return true
			return false
		"kyard_store":
			if active() and not world.has_flag("storm_done"):
				world._tell("Olgra", "Not back through the tube. Forward.")
				return true
			return false
		"kyard_dorms", "kyard_hall":
			if _fighting or (active() and world.has_flag("storm_tube_done") and not world.has_flag("storm_yard_won")):
				GameState.notify("Not with the yard full of soldiers.")
				return true
			return false
		"kyard_gate":
			if world.has_flag("storm_done"):
				GameState.notify("What comes next is not built yet.")
			else:
				world._tell("", "The school's gate, open to the quarry road. The Lenovijans came through it, and the children will go out through it.")
			return true
		"kyard_flag":
			world._tell("", "Gregorio's flame on a red field. Every morning the children stood in rows in front of it and said his name.")
			return true
		"kdorm_a", "kdorm_b", "kdorm_c":
			_open_dorm(id)
			return true
		"kyh_portrait":
			world._tell("", "Gregorio, three times life size, in his red coat, a hand on a child's shoulder. The child has no face; the painter left it for whoever stands below.")
			return true
		"opto_room_bed":
			world._tell("", "Made tight, the corners folded the KinderYouth way. Under the pillow, a drawing of the palace square, with a small figure and a bigger one holding hands.")
			return true
		"opto_room_desk":
			world._tell("", "An exercise book. Every page starts with the same line, in the same careful hand: Our President is our father.")
			return true
	return false

# ---------- the scenes ----------

## In the shack: the fighters come in and Olgra plans the night.
func plan_scene() -> void:
	if _scene_on:
		return
	_scene_on = true
	world._sync_story()
	world._scene(world._lines([
		["", "There is a knock on the door, two short and one long. Olgra gets up and opens it."],
	]), _plan_talk)

func _plan_talk() -> void:
	_fighters_in = true
	world._sync_story()
	world._scene(world._lines([
		["", "Three Lenovijans come in out of the ash with the dust of the quarry on them, and more wait outside."],
		["Lenovijan", "(The eldest, a woman with a stonecutter's hands.) You told us last week to be ready. Is it now?"],
		["Olgra", "Tonight. Gregorio means to put the MC in the arena at moonrise, and Opto with them. At sundown his people take Opto out of the school. We go in before that, at dusk."],
		["Olgra", "The school is inside the volcano. I know it; I was a pupil there. There is one road in, up through the quarry gate, and a gate at the end of it."],
		["Olgra", "At dusk we all go to the quarry gate together, by the back ways. The city is full of soldiers looking for the MC, so we go when they look away, and you three stay close behind."],
		["Olgra", "At the quarry gate you go up the goat path to the school's front gate and make noise there. A cart of burning slag, shouting from the rocks, anything. Every guard who can run goes there, the ones on the quarry gate too."],
		["Olgra", "Then we go through the quarry gate and in by the old quarry adit. The miners cut it towards the hot rock and stopped. It comes out in a lava tube under the school. There are guards in the tube, but only a few, and they watch the river more than the wall."],
		["Olgra", "The tube comes up in a storeroom off the drill yard. When we are in, I throw a flare. You leave the gate and come into the yard behind them."],
		["Donat", "And then?"],
		["Olgra", "Then we fight. The sergeant has the keys. We open the dormitories and get the children out, and Opto. His room is behind the school hall."],
		["Lenovijan", "Half the children in there are ours. The mother whose shack this is has a boy in there. Luka."],
		["Donat", "(He checks the edge of his sword.) A school full of soldiers, to get children out of it. All right."],
	]), func() -> void:
		world.set_flag("storm_planned")
		_fighters_in = false
		world._sync_party()
		world._sync_story()
		_dusk())

## The day passes in the shack; at dusk the party and three fighters step outside.
func _dusk() -> void:
	_scene_on = true
	world._sync_story()
	var layer := CanvasLayer.new()
	layer.layer = 500
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.modulate.a = 0.0
	layer.add_child(black)
	add_child(layer)
	create_tween().tween_property(black, "modulate:a", 1.0, 1.2)
	world._scene(world._lines([
		["", "The day goes by in the shack with the door shut. Soldiers go along the ghetto lanes twice, asking for you. Nobody has seen you."],
		["", "Dusk. The volcano's light turns the ash red. Three of the Lenovijans come back to the door, with spears and swords wrapped in sacking."],
		["Olgra", "(Low.) The soldiers are still out looking for you. When one looks your way, stop where he cannot see you, and go when he turns. The three of them will keep behind you."],
	]), func() -> void:
		world.set_flag("storm_dusk")
		world.move_player(world._walkable(DUSK_POINTS[0]))
		_scene_on = false
		_reset_dusk()
		world._sync_story()
		_place_followers()
		world.refresh_camera()
		var lift := create_tween()
		lift.tween_property(black, "modulate:a", 0.0, 1.6)
		lift.tween_callback(layer.queue_free)
		world.capture_player_position()
		GameState.save_game(false)
		GameState.notify(status()))

func _reset_dusk() -> void:
	suspicion = 0.0
	_grace = PhoenixEscape.GRACE
	_label.visible = false
	for guard in dusk_guards:
		guard.reset()

## The following fighters, just behind whoever the player controls.
func _place_followers() -> void:
	var at := world.controlled_actor().global_position
	_trail = [at]
	for i in _shack_fighters.size():
		var fighter := _shack_fighters[i]
		fighter.global_position = world._walkable(at + Vector2(-14.0 * (i + 1), 10.0 + 4.0 * i))
		fighter.z_index = 100 + int(fighter.global_position.y)

## Each fighter walks towards the point FOLLOW_GAP * (its place + 2) back along the trail.
func _step_followers(delta: float) -> void:
	var at := world.controlled_actor().global_position
	if _trail.is_empty() or _trail[0].distance_to(at) > 200.0:
		_place_followers()
		return
	if _trail[0].distance_to(at) >= 4.0:
		_trail.push_front(at)
		if _trail.size() > 200:
			_trail.resize(200)
	for i in _shack_fighters.size():
		var fighter := _shack_fighters[i]
		var goal := _trail_point(FOLLOW_GAP * (i + 2))
		var offset := goal - fighter.global_position
		if offset.length() < 2.0:
			continue
		var step := minf(offset.length(), FOLLOW_SPEED * delta)
		fighter.global_position += offset / offset.length() * step
		fighter.z_index = 100 + int(fighter.global_position.y)
		var sprite := fighter.get_child(0) as Sprite2D
		if sprite != null and absf(offset.x) > 0.5:
			sprite.flip_h = offset.x < 0.0

func _trail_point(back: float) -> Vector2:
	var left := back
	for k in range(1, _trail.size()):
		var length := _trail[k - 1].distance_to(_trail[k])
		if length >= left:
			return _trail[k - 1].lerp(_trail[k], left / length)
		left -= length
	return _trail[_trail.size() - 1]

func _step_dusk(delta: float) -> void:
	_grace = maxf(0.0, _grace - delta)
	var at := world.controlled_actor().global_position
	for k in range(_dusk_point + 1, DUSK_POINTS.size()):
		if at.distance_to(DUSK_POINTS[k]) < DUSK_POINT_REACH:
			_dusk_point = k
	for guard in dusk_guards:
		guard.step(delta)
		world.escape.update_cone(guard)
	_step_followers(delta)
	var seer := _seen_by(dusk_guards)
	_alarm(seer, delta, dusk_guards)
	if suspicion >= PhoenixEscape.SPOT_SECONDS:
		_caught_at_dusk()
		return
	if at.distance_to(PhoenixOptoLeaves.GATE_STOP) < DIVERSION_REACH or PhoenixOptoLeaves.QUARRY_ZONE.has_point(at):
		_diversion()

func _caught_at_dusk() -> void:
	times_caught += 1
	suspicion = 0.0
	_label.visible = false
	var line := "(She has your arm and pulls you back into the shadow before he finishes turning.) Back. Wait for his head."
	if times_caught % 2 == 0:
		line = "(Into your ear.) Look, turn, hold. Go on the hold."
	world._scene(world._lines([["Olgra", line]]), func() -> void:
		world.move_player(world._walkable(DUSK_POINTS[_dusk_point]))
		_reset_dusk()
		world._sync_story()
		_place_followers())

## At the quarry gate: the fighters go up the goat path, the fire at the school
## draws the gate's guards away, and the gate is open.
func _diversion() -> void:
	_cutscene = true
	_label.visible = false
	world._scene(world._lines([
		["", "The quarry road, in the dusk. Two school guards at the bar of the quarry gate, and a lamp. Beyond them the road climbs to the school's front gate, a red mouth in the mountain."],
		["Olgra", "(Low, from behind a spoil heap.) This is where we part. Up the goat path, and wait until we are hidden."],
		["Lenovijan", "Two short and one long, when it is done."],
	]), func() -> void:
		var walk := create_tween().set_parallel(true)
		for fighter in _shack_fighters:
			walk.tween_property(fighter, "global_position", GOAT_PATH + Vector2(randf_range(-10, 10), randf_range(-6, 6)), 1.8)
			walk.tween_property(fighter, "modulate:a", 0.0, 0.6).set_delay(1.4)
		walk.chain().tween_callback(_fire_at_school))

func _fire_at_school() -> void:
	world._sync_story()
	world._scene(world._lines([
		["", "A long wait in the dark. Then, high on the mountain, a red glow and a crash: a cart of burning slag has rolled into the guardhouse at the school's front gate. Bells ring inside the mountain."],
		["Guard", "Fire at the school! Leave the bar, come on!"],
	]), func() -> void:
		var run := create_tween().set_parallel(true)
		for guard in world.opto_leaves.guards:
			run.tween_property(guard, "global_position", GUARDS_RUN_TO, 1.6)
			run.tween_property(guard, "modulate:a", 0.0, 0.5).set_delay(1.1)
		run.chain().tween_callback(_gate_open))

func _gate_open() -> void:
	world.set_flag("storm_in_adit")
	_cutscene = false
	for guard in world.opto_leaves.guards:
		guard.modulate.a = 1.0
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	world._scene(world._lines([
		["Olgra", "That is our door open. The adit is in the quarry, past the gate. Stay close, and do not talk."],
	]), func() -> void:
		GameState.notify(status()))

func _tube_intro() -> void:
	_tube_told = true
	world._scene(world._lines([
		["", "The adit ends in a lava tube: a long cave with a river of lava down the middle, and a crust of cooled rock across it at the far end. The heat is like an open oven."],
		["Olgra", "(A whisper.) Three guards, seniors from the school. They turn their heads, like the soldiers in the city. The pillars hide you. And keep off the vents: when one glows, it spits a moment later."],
		["Olgra", "Over the crust at the far end, then back along the other bank to the stairs. Go."],
	]), func() -> void:
		_grace = 1.0
		suspicion = 0.0)

func _reset_tube() -> void:
	suspicion = 0.0
	_grace = 1.5
	for guard in tube_guards:
		guard.reset()

func _caught() -> void:
	times_caught += 1
	suspicion = 0.0
	_label.visible = false
	var line := "(She has you by the collar and down behind a pillar before he finishes turning.) Back. All the way back, and wait for his head."
	if times_caught % 2 == 0:
		line = "(Into your ear.) Again. Look, turn, hold. Go on the hold."
	world._scene(world._lines([["Olgra", line]]), func() -> void:
		_reset_tube()
		world.move_player(world._walkable(world.marker("tube_adit_at")))
		world._sync_story())

## Up the storeroom stairs into the drill yard: the flare, and the fight. The
## yard's guards stand there, still, while the scene plays; the fighters come in
## through the gate once it ends.
func _reach_yard() -> void:
	world.set_flag("storm_tube_done")
	world.move_player(world._walkable(world.marker("kyard_store_at")))
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	_clear_fight()
	for i in YARD_GUARDS.size():
		_spawn_guard("yard_%d" % i, YARD_GUARDS[i][0], YARD_GUARDS[i][1], false)
	world._scene(world._lines([
		["", "The stairs come up in a storeroom that smells of lamp oil and boot polish. Through the door is the drill yard: black brick, a flagpole with Gregorio's flame on it, and the guards who did not run to the gate, falling in."],
		["Olgra", "(She strikes a flare and throws it high over the yard.) Now!"],
	]), func() -> void:
		_start_fight()
		GameState.notify("A shout in Lenovijan from the gate: the fighters come through it behind the guards."))

func _start_fight() -> void:
	var waiting := enemies.filter(func(enemy: Enemy) -> bool: return is_instance_valid(enemy) and enemy.process_mode == Node.PROCESS_MODE_DISABLED)
	if waiting.size() == YARD_GUARDS.size():
		for enemy: Enemy in waiting:
			enemy.process_mode = Node.PROCESS_MODE_INHERIT
			enemy.state = Enemy.State.CHASE
	else:
		_clear_fight()
		for i in YARD_GUARDS.size():
			_spawn_guard("yard_%d" % i, YARD_GUARDS[i][0], YARD_GUARDS[i][1])
	_fighting = true
	var rect: Rect2 = world.area_rects["ky_yard"]
	var gate := world._walkable(world.marker("kyard_gate"))
	for i in FIGHTERS.size():
		var fighter := RaidSoldier.new()
		fighter.name = "StormFighter%d" % i
		# In through the gate, a step apart, and on into the yard.
		var at := world._walkable(gate + Vector2(-12.0 + 8.0 * (i % 4), -4.0 * float(i / 4)))
		fighter.configure("storm_fighter_%d" % i, "Lenovijan", ART + String(FIGHTERS[i][0]), at, String(FIGHTERS[i][1]), 10 + i, world)
		fighter.max_health = FIGHTER_HEALTH
		fighter.health = FIGHTER_HEALTH
		fighter.armor = 1
		fighter.strike_damage = FIGHTER_DAMAGE
		fighter.strike_cooldown = 1.0
		world.actors_root.add_child(fighter)
		fighter._refresh_health_bar()
		fighter.hunt(Vector2.INF, rect.get_center(), "fight")
		allies.append(fighter)
	world._sync_story()

func _spawn_guard(id: String, kind: String, at: Vector2, awake: bool = true) -> void:
	var enemy := Enemy.new()
	enemy.name = "StormGuard_" + id
	enemy.configure(kind, ART + String(YARD_GUARD_ART[kind]), room_point("ky_yard", at), "story_storm_" + id)
	if kind == "ky_sergeant":
		enemy.modulate = Color(0.85, 0.8, 1.0)
	enemy.relentless = true
	enemy.hold_ground = kind == "breecian_archer"
	if not awake:
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(enemy)
	enemy.state = Enemy.State.CHASE
	enemies.append(enemy)

## The second wave, out of the school hall's door at the top of the yard.
func _hall_wave() -> void:
	_hall_out = true
	for i in HALL_GUARDS.size():
		_spawn_guard("hall_%d" % i, HALL_GUARDS[i][0], HALL_GUARDS[i][1])
	GameState.notify("The hall door bangs open: more guards run out from their supper.")

func _clear_fight() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	for ally in allies:
		if is_instance_valid(ally):
			ally.remove_from_group("party_target")
			ally.queue_free()
	enemies.clear()
	allies.clear()
	_fighting = false
	_hall_out = false

func enemies_left() -> int:
	var count := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.health > 0:
			count += 1
	return count

func _yard_won() -> void:
	_clear_fight()
	world.set_flag("storm_yard_won")
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	world._scene(world._lines([
		["", "The last of the guards goes down by the flagpole. Olgra kneels by the sergeant and takes a ring of keys from his belt."],
		["Olgra", "The dormitories are west, the hall is north. Opto's room is behind the stage in the hall."],
		["Lenovijan", "We hold the yard and the gate. Go."],
	]), func() -> void:
		GameState.notify(status()))

func _open_dorm(id: String) -> void:
	if not active() or not world.has_flag("storm_yard_won"):
		GameState.notify("The door is locked.")
		return
	var flag := "storm_dorm_" + id.right(1)
	if world.has_flag(flag):
		world._tell("", "The dormitory is empty now: the bunks made tight, the boots gone from under them.")
		return
	var lines: Array = []
	match id:
		"kdorm_a":
			lines = [
				["", "Olgra turns the key. Twelve bunks, and the children are already up and dressed, standing at the ends of their beds as if for a drill. Nobody moves."],
				["Olgra", "(In the clipped voice of a senior.) Dormitory A, out in pairs. (Then, in her own.) Nobody is going to punish you. The people in the yard are from the ghetto. Go to them."],
			]
		"kdorm_b":
			lines = [
				["", "Dormitory B: younger ones, eight or ten years old. Some of them came from the old school on Skrapa. A girl at the front asks if this is a test."],
				["Donat", "(He crouches down to her height.) No test. You are going home."],
			]
		"kdorm_c":
			lines = [
				["", "Dormitory C is the smallest. A boy in the bunk by the window is already at the door, with his boots on the wrong feet."],
				["Luka", "Are you from Mama?"],
				["Olgra", "From the shack where she lives. She is waiting for you, Luka. Go with the others."],
			]
	world._scene(world._lines(lines), func() -> void:
		world.set_flag(flag)
		_after_step())

## Opto's room behind the school hall: he comes willingly.
func _opto_scene() -> void:
	_scene_on = true
	world._scene(world._lines([
		["", "A small room: a bed made tight, a desk, a window onto the glow of the hot rock. Opto sits on the bed in a KinderYouth jacket too big for him, wide awake."],
		["Opto", "(He is on his feet so fast the bed creaks.) You came! They said you had gone away and were not coming back."],
		["MC", "Gregorio lied. Come on, we are leaving."],
		["Opto", "(He is already pulling his boots on.) I wanted to go home the first night. Every day here we have to say his name before we eat."],
		["Opto", "Tonight they said I would be in the arena, with a big crowd, and that it would not hurt. I did not believe the last part."],
		["Olgra", "(At the door.) Good. Then you are cleverer than I was at your age. Stay between Donat and me."],
	]), func() -> void:
		_scene_on = false
		var sat := _opto_figure.global_position
		world.set_flag("storm_opto")
		world._sync_party()
		if is_instance_valid(world.party_opto):
			world.party_opto.global_position = sat
		_after_step())

## After a dormitory or Opto: saves, and ends the storm once everyone is out.
func _after_step() -> void:
	world._sync_story()
	if dorms_open() == DORMS.size() and world.has_flag("storm_opto") and not world.has_flag("storm_done"):
		world._scene(world._lines([
			["Olgra", "That is all of them, and Opto. Now out through the gate, before Gregorio's people come back from the arena road."],
		]), func() -> void:
			world.set_flag("storm_done")
			world._sync_story()
			world.capture_player_position()
			GameState.save_game(false)
			GameState.notify(status()))
		return
	world.capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())

# ---------- every frame ----------

func _physics_process(delta: float) -> void:
	if not active():
		return
	var ui := world._ui()
	if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
		return
	var here := world.area()
	if walking_to_quarry() and not _cutscene:
		_step_dusk(delta)
		return
	if in_tube() and here == "lava_tube":
		if not _tube_told:
			_tube_intro()
			return
		_step_tube(delta)
	elif _label.visible:
		_label.visible = false
	if _fighting and not _hall_out and enemies_left() <= HALL_WAVE_AT:
		_hall_wave()
	if _fighting and _hall_out and enemies_left() == 0:
		_yard_won()
		return
	if here == "ky_opto" and world.has_flag("storm_yard_won") and not world.has_flag("storm_opto") and not _scene_on:
		_opto_scene()

func _step_tube(delta: float) -> void:
	_grace = maxf(0.0, _grace - delta)
	for guard in tube_guards:
		guard.step(delta)
		world.escape.update_cone(guard)
	var body := world.controlled_actor()
	for vent in vents:
		var before := vent.state()
		vent.clock += delta
		var now := vent.state()
		if now != "spit":
			vent.burned = false
		elif not vent.burned and body.global_position.distance_to(vent.global_position) <= VENT_REACH:
			vent.burned = true
			body.take_damage(VENT_DAMAGE, vent.global_position)
		if now != before or now != "quiet":
			vent.queue_redraw()
	var seer := seen_by()
	_alarm(seer, delta, tube_guards)
	if suspicion >= PhoenixEscape.SPOT_SECONDS:
		_caught()

## Raises or lowers the suspicion, and shows it over the MC and in the cones.
func _alarm(seer: PhoenixEscape.EscapeGuard, delta: float, guards: Array[PhoenixEscape.EscapeGuard]) -> void:
	if seer != null:
		suspicion += delta
	else:
		suspicion = maxf(0.0, suspicion - delta * PhoenixEscape.SUSPICION_DECAY)
	_label.visible = suspicion > 0.0
	_label.text = "!" if seer != null and suspicion >= PhoenixEscape.SPOT_SECONDS * 0.6 else "?"
	_label.add_theme_color_override("font_color", Color("ff5a4a") if _label.text == "!" else Color("ffe680"))
	for guard in guards:
		guard.cone.color = Color(1.0, 0.3, 0.25, 0.32) if guard == seer else Color(1.0, 0.92, 0.55, 0.22)

## The tube guard who sees whoever the player controls now, or null.
func seen_by() -> PhoenixEscape.EscapeGuard:
	return _seen_by(tube_guards)

func _seen_by(guards: Array[PhoenixEscape.EscapeGuard]) -> PhoenixEscape.EscapeGuard:
	if _grace > 0.0:
		return null
	var body := world.controlled_actor().global_position + PhoenixEscape.EYE
	for guard in guards:
		if world.escape.guard_sees(guard, body):
			return guard
	return null
