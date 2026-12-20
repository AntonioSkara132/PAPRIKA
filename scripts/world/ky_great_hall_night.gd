class_name KyGreatHallNight
extends Node

## Opto's walk across the great hall floor at night, in his part of the storm
## (PhoenixCrater.opto_part; asked for 2026-11-28):
##
## The school knows it is under attack since the fight in the yard, so nobody
## here hides or watches for him: the guards hold their posts and fight.
##
## - Two school guards hold the far stairs door of the hall (kghh_far_stairs).
##   When Opto first comes out onto the gallery they shout at him, and he sees
##   they are too many to fight there: the bell would bring more. They come at
##   him if he comes within DOOR_REACH of them or hits one, and then one of them
##   rings the bell: BELL_GUARDS come along the gallery BELL_DELAY later, and
##   the door is free once all of them are down. Going to the door while they
##   stand gives his line instead.
## - The way round is the dining hall, whose door into the far stairs room is
##   barred on the dining side (PhoenixCrater.AREA_BOLTS kbolt_great_hall_3).
##   Four soldiers sit there over their soup (DINING_GUARDS), and as soon as
##   Opto comes in they get up and fight him; the sergeant eating in the kitchen comes out through
##   the kitchen door KITCHEN_DELAY later. What Opto says to the night cook as
##   they get up decides what she does: asked kindly she throws her pot of soup
##   at a guard (POT_DAMAGE), threatened she runs and holds the kitchen door
##   shut, so the sergeant cannot come out; said nothing to, she shouts for him.
## - Cucha, a senior, sleeps behind one of the five doors of the seniors'
##   corridor. Noise inside the corridor, or in the hall within NOISE_REACH of
##   its door (a fight, a power, Ball Run or Ball Roll), wakes him, and so does
##   the bell: a mini-boss (Cucha below) who can be beaten or kept asleep.
##
## Opto going down restarts his part from his room (PhoenixCrater._start_opto_part
## calls reset): the guards are back at their posts and at their soup, the cook
## is at her pot, and Cucha is asleep again unless he was beaten (CUCHA_FLAG).
## Opto has no view cones to deal with anywhere on the floor.
##
## Until the storm is done the whole floor has the dormitory floor's night look
## (NIGHT over every area of the floor, darker than the dormitory hall's, drawn
## under the hackers' warnings), lit by a few fixed lights (LIGHTS, soft-edged
## Lamp below): torches at the doors Opto uses on the gallery, the dining hall's
## lamps and the lava's glow in the crater.
## The dining hall's bar stays drawn once drawn.

const HALL := "ky_hall"
const DINING := "ky_gh_dining"
const SENIORS := "ky_gh_seniors"
## The two at the far stairs door (ky_hall pixels).
const DOOR_GUARDS := [Vector2(404, 160), Vector2(404, 188)]
## Who comes when the bell rings, and from where (ky_hall pixels): down the east gallery from the north.
const BELL_GUARDS := [["ky_guard", Vector2(372, 112)], ["ky_guard", Vector2(388, 116)], ["ky_sergeant", Vector2(380, 124)]]
const BELL_DELAY := 2.5
## How close to a door guard Opto can come before they leave the door and fight (world pixels).
## The gallery passes the door; along the crater's edge he stays out of their reach.
const DOOR_REACH := 48.0
## The four at their soup in the dining hall, and where they sit (ky_gh_dining pixels).
const DINING_GUARDS := [["ky_guard", Vector2(128, 62)], ["ky_guard", Vector2(128, 104)], ["breecian_swordsman", Vector2(226, 64)], ["breecian_archer", Vector2(226, 104)]]
## The sergeant in the kitchen comes out this long after the fight starts (half that when the cook shouts for him).
const KITCHEN_DELAY := 3.0
const COOK_AT := Vector2(16, 64)
## What the cook's pot of hot soup does to the guard it hits.
const POT_DAMAGE := 24
## Where Cucha comes out in the seniors' corridor: the fourth of its five doors.
const CUCHA_DOOR := Vector2(150, 30)
## How far from the corridor's door in the hall a noise wakes him (world pixels).
const NOISE_REACH := 100.0
const CUCHA_FLAG := "storm_cucha_down"
const FX_GROUP := "ky_great_hall_night_fx"
## The fixed lights: [marker, or [area, pixel]], radius, tint.
const NIGHT := Color(0.02, 0.01, 0.07, 0.66)
## A light's colour at its centre; it fades to nothing at its radius.
const TORCH := Color(0.75, 0.42, 0.12, 0.5)
const LAMP := Color(0.65, 0.52, 0.25, 0.42)
const LIGHTS := [
	["kghh_far_stairs_at", 36.0, TORCH], ["kghh_dining_at", 30.0, TORCH], ["kghh_seniors_at", 30.0, TORCH],
	["kyh_opto_at", 30.0, TORCH], ["kghh_near_stairs_at", 36.0, LAMP],
	[["ky_gh_dining", Vector2(60, 40)], 44.0, LAMP], [["ky_gh_dining", Vector2(192, 40)], 44.0, LAMP],
	[["ky_gh_dining", Vector2(60, 108)], 44.0, LAMP], [["ky_gh_dining", Vector2(192, 108)], 44.0, LAMP],
	["kghd_dining_kitchen_at", 30.0, TORCH], ["kghd_dining_far_stairs_at", 30.0, TORCH],
	["kghr_seniors_at", 30.0, LAMP], ["kyh_down_e_at", 34.0, LAMP],
]

## Cucha's special: a yawn. A ring shows for YAWN_WARN while he stretches; then
## everyone inside it but a body in Opto's ball is drowsy for YAWN_SECONDS and
## moves at YAWN_SPEED_SHARE of their speed.
const YAWN_EVERY := 6.5
const YAWN_FIRST := 2.0
const YAWN_WARN := 0.9
const YAWN_RADIUS := 72.0
const YAWN_SECONDS := 2.5
const YAWN_SPEED_SHARE := 0.45
const YAWN_COLOR := Color(0.55, 0.6, 1.0, 0.35)

var crater: PhoenixCrater
var world: PhoenixWorld
## Untyped: a beaten guard is freed while still in the list.
var door_guards: Array = []
var bell_guards: Array = []
var bell_rung := false
var _bell_left := 0.0
## The dining hall's guards, and the sergeant once he is out of the kitchen.
var dining_fighters: Array = []
## Opto has come into the dining hall and its guards are fighting him.
var dining_alarm := false
## What the cook did: "pot", "door" or "shout" ("" before the fight).
var cook_choice := ""
var _kitchen_left := 0.0
var sergeant_out := false
var cook: StationStaff
var cucha: Cucha
var cucha_woken := 0
## The door guards have shouted at Opto (once a session, not again after each restart).
var door_warned := false
var _was := ""
var _set_up := false
var _opto_health := -1
var _health_seen := {}
var _darks: Array[Polygon2D] = []
var _lights: Array[Node2D] = []

func _init(owner_crater: PhoenixCrater = null) -> void:
	crater = owner_crater
	world = owner_crater.world if owner_crater != null else null

func _ready() -> void:
	for area: String in world.area_rects:
		if area != HALL and area != "ky_opto" and not area.begins_with("ky_gh_"):
			continue
		var rect: Rect2 = world.area_rects[area]
		var dark := Polygon2D.new()
		dark.name = "GhDark_" + area
		dark.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		dark.color = NIGHT
		dark.z_index = KyDormsNight.DARK_Z
		dark.visible = false
		world.add_child(dark)
		_darks.append(dark)
	var radius_scale := 1.5
	for row: Array in LIGHTS:
		var lamp := Lamp.new()
		lamp.name = "GhLight_%d" % _lights.size()
		lamp.radius = float(row[1]) * radius_scale
		lamp.tint = row[2]
		lamp.position = world.marker(String(row[0])) if row[0] is String else crater._room_world(String(row[0][0]), row[0][1])
		lamp.visible = false
		world.add_child(lamp)
		_lights.append(lamp)
	var lava := KyDormsNight.CraterGlow.new()
	lava.name = "GhCraterGlow"
	lava.radii = PhoenixCrater.crater_radii(HALL) * PhoenixStorm.ROOM_SCALE
	lava.position = crater._room_world(HALL, PhoenixCrater.crater_centre(HALL))
	lava.visible = false
	world.add_child(lava)
	_lights.append(lava)
	cook = StationStaff.new()
	cook.name = "GhNightCook"
	cook.configure("phoenix:gh_night_cook", "Night Cook", PhoenixWorld.ART + "ky_night_cook.png", world._walkable(crater._room_world(DINING, COOK_AT)))
	world.actors_root.add_child(cook)
	world._show(cook, false)
	cook.service_requested.connect(func(_sid: String, _title: String) -> void: talk_cook())

# ---------- the state ----------

func active() -> bool:
	return crater.opto_part()

## True while somebody still stands in front of the far stairs door, or the bell's guards are on their way.
func door_blocked() -> bool:
	return not _standing(door_guards).is_empty() or not _standing(bell_guards).is_empty() or (bell_rung and _bell_left > 0.0)

func cucha_awake() -> bool:
	return is_instance_valid(cucha) and cucha.health > 0

## PhoenixCrater.sync calls it: sets the floor up for Opto's part, or clears it after.
func sync() -> void:
	var dark := crater.on() and not world.has_flag("storm_done")
	for node: Node2D in _darks:
		node.visible = dark
	for node: Node2D in _lights:
		node.visible = dark
	if active() and not _set_up:
		reset()
	elif not active() and _set_up:
		clear()

## Everyone back where Opto's part starts; PhoenixCrater._start_opto_part calls it.
func reset() -> void:
	clear()
	if not active():
		return
	_set_up = true
	for i in DOOR_GUARDS.size():
		var guard := _enemy("ky_guard", world._walkable(crater._room_world(HALL, DOOR_GUARDS[i])), "door_%d" % i)
		# Still until the bell, but in the physics space, so a shove from Opto's ball finds them.
		guard.set_physics_process(false)
		door_guards.append(guard)
	for i in DINING_GUARDS.size():
		var guard := _enemy(String(DINING_GUARDS[i][0]), world._walkable(crater._room_world(DINING, DINING_GUARDS[i][1])), "dining_%d" % i)
		# At their soup until Opto comes in.
		guard.set_physics_process(false)
		dining_fighters.append(guard)
	cook.global_position = world._walkable(crater._room_world(DINING, COOK_AT))
	cook.z_index = 100 + int(cook.global_position.y)
	world._show(cook, true)
	# Before the fight she is spoken to in the scene as the guards get up; after it, here.
	cook.remove_from_group("interactable")
	_opto_health = -1

## Takes all of it off the floor.
func clear() -> void:
	_set_up = false
	for list: Array in [door_guards, bell_guards, dining_fighters]:
		for enemy in list:
			if is_instance_valid(enemy):
				enemy.queue_free()
		list.clear()
	if is_instance_valid(cucha):
		cucha.queue_free()
	cucha = null
	for node in get_tree().get_nodes_in_group(FX_GROUP):
		node.queue_free()
	bell_rung = false
	_bell_left = 0.0
	dining_alarm = false
	cook_choice = ""
	_kitchen_left = 0.0
	sergeant_out = false
	_health_seen.clear()
	world._show(cook, false)

# ---------- the doors ----------

## Spot `id` in Opto's part. True when it handled it (Opto stays where he is).
func use_spot(id: String) -> bool:
	if not active() or not _set_up:
		return false
	match id:
		"kghh_far_stairs":
			if door_blocked():
				if bell_rung:
					GameState.notify("Not with the guards on him.")
				else:
					world._tell("Opto", "(He stops in the shadow of the pillar and counts.) Two at the stairs door, and the whole school asleep round them. One shout and they'd raise every floor. (He looks along the gallery.) The dining hall has its own door into the far stairs.")
				return true
		"kghd_dining_far_stairs":
			if dining_alarm and not _standing(dining_fighters).is_empty():
				GameState.notify("Not with the guards on him.")
				return true
	return false

# ---------- every frame of Opto's part ----------

## PhoenixCrater._physics_process calls it in Opto's part, outside scenes.
func step(delta: float) -> void:
	if not _set_up:
		reset()
	var opto := world.party_opto
	if not is_instance_valid(opto) or opto.down:
		return
	var here := world.area(opto.global_position)
	if here != _was:
		_was = here
		if here == HALL and not door_warned and not bell_rung and not _standing(door_guards).is_empty():
			_warn_at_door()
			return
	_step_door(delta, opto)
	_step_dining(delta, here)
	_step_cucha(opto, here)
	_opto_health = opto.health
	_remember_health()

## The first time Opto comes out onto the gallery the door guards shout at him and he sees how it stands.
func _warn_at_door() -> void:
	door_warned = true
	world._scene(world._lines([
		["Guard", "(From the far stairs door, his spear up.) You! Back in your room, boy! (Neither of them leaves the door.)"],
		["Opto", "(Under his breath.) Two of them on the stairs door, and a bell rope right by it. Fight them there and the whole floor comes running. (He looks along the gallery.) The dining hall has its own door into the far stairs. Along the crater's edge, then, out of their reach."],
	]))

func _step_door(delta: float, opto: OptoFighter) -> void:
	if not bell_rung:
		for guard in door_guards:
			if not is_instance_valid(guard) or guard.health < guard.max_health:
				_ring_bell()
				break
			if opto.global_position.distance_to(guard.global_position) <= DOOR_REACH:
				_ring_bell()
				break
	if bell_rung and _bell_left > 0.0:
		_bell_left -= delta
		if _bell_left <= 0.0:
			for entry: Array in BELL_GUARDS:
				bell_guards.append(_enemy(String(entry[0]), world._walkable(crater._room_world(HALL, entry[1])), "bell_%d" % bell_guards.size()))

func _ring_bell() -> void:
	bell_rung = true
	_bell_left = BELL_DELAY
	for guard in door_guards:
		if is_instance_valid(guard):
			guard.set_physics_process(true)
			guard.state = Enemy.State.CHASE
	GameState.notify("\"The boy's out!\" One of the guards grabs the bell rope, and the school bell rings over the crater. More guards are coming.")
	# The bell wakes the seniors' corridor too.
	if not is_instance_valid(cucha) and not world.has_flag(CUCHA_FLAG):
		_wake_cucha(world.area(world.party_opto.global_position) == SENIORS)

func _step_dining(delta: float, here: String) -> void:
	if dining_alarm:
		if _kitchen_left > 0.0:
			_kitchen_left -= delta
			if _kitchen_left <= 0.0:
				_sergeant_comes()
		elif not cook.is_in_group("interactable") and _standing(dining_fighters).is_empty():
			cook.add_to_group("interactable")
		return
	if here == DINING:
		_dining_scene()

## Opto comes in: the guards get up, and he has a moment to say something to the cook.
func _dining_scene() -> void:
	dining_alarm = true
	world._scene(world._lines([
		["", "Four soldiers over their soup look up with their spoons halfway to their mouths. They know the boy from the top room at once, and the benches scrape back. Behind them, at her pot, the night cook stands with the ladle up."],
		["Guard", "It's the President's guest! Get him! (Over his shoulder.) Sergeant! In here!"],
	]), _dining_fight, [
		{"label": "(To the cook) \"Please. I only want to go home.\"", "action": func() -> void: cook_choice = "pot"},
		{"label": "(To the cook) \"Stay out of this, or else.\"", "action": func() -> void: cook_choice = "door"},
		{"label": "(Say nothing, and get ready.)", "action": func() -> void: cook_choice = "shout"},
	])

## The guards come at him, and the cook does what his words made her do.
func _dining_fight() -> void:
	if cook_choice == "":
		cook_choice = "shout"
	for guard in _standing(dining_fighters):
		guard.set_physics_process(true)
		guard.state = Enemy.State.CHASE
	match cook_choice:
		"pot":
			var nearest: Enemy = null
			for guard in _standing(dining_fighters):
				if nearest == null or guard.global_position.distance_to(cook.global_position) < nearest.global_position.distance_to(cook.global_position):
					nearest = guard
			if nearest != null:
				nearest.take_damage(POT_DAMAGE, cook.global_position)
			_kitchen_left = KITCHEN_DELAY
			GameState.notify("The cook swings her pot, and the hot soup goes all over the nearest guard. \"Go home, then!\"")
		"door":
			cook.global_position = world._walkable(world.marker("kghd_dining_kitchen_at"))
			cook.z_index = 100 + int(cook.global_position.y)
			GameState.notify("The cook runs for the kitchen and puts her back against its door. Somebody bangs on it from the other side.")
		_:
			_kitchen_left = KITCHEN_DELAY * 0.5
			GameState.notify("\"SERGEANT!\" the cook shouts towards the kitchen.")

func _sergeant_comes() -> void:
	sergeant_out = true
	dining_fighters.append(_enemy("ky_sergeant", world._walkable(world.marker("kghd_dining_kitchen_at")), "dining_sergeant"))
	GameState.notify("The kitchen door bangs open: the sergeant, still chewing.")

# ---------- the night cook ----------

## After the fight: a word from the cook.
func talk_cook() -> void:
	match cook_choice:
		"pot":
			world._tell("Night cook", "(She sits down on a bench with the empty pot in her lap.) Forty bowls to wash and no soup left. Go on, the bar's on that door. I never saw you.")
		"door":
			world._tell("Night cook", "(Still against the kitchen door.) He's quiet in there now. Go, before he finds the other way round.")
		_:
			world._tell("Night cook", "(Behind her pot, the ladle up.) Don't you come near me.")

# ---------- Cucha ----------

func _step_cucha(opto: OptoFighter, here: String) -> void:
	if is_instance_valid(cucha) or world.has_flag(CUCHA_FLAG):
		return
	if _noise_near_seniors(opto, here):
		_wake_cucha(here == SENIORS)

## A fight, a power or the ball, in the seniors' corridor or near its door in the hall.
func _noise_near_seniors(opto: OptoFighter, here: String) -> bool:
	var door := world.marker("kghh_seniors_at")
	if here != SENIORS and not (here == HALL and opto.global_position.distance_to(door) <= NOISE_REACH):
		return false
	if opto.rolling() or opto.casting != "" or _power_used(opto):
		return true
	if _opto_health >= 0 and opto.health < _opto_health:
		return true
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and _health_seen.has(node.get_instance_id()) and (node as Enemy).health < int(_health_seen[node.get_instance_id()]) and (node as Node2D).global_position.distance_to(opto.global_position) <= NOISE_REACH * 1.5:
			return true
	return false

## Opto's Ball Roll in the area he is in, or a ring of his going off.
func _power_used(opto: OptoFighter) -> bool:
	if opto.casting != "":
		return true
	var here := world.area(opto.global_position)
	for node in opto.get_parent().get_children():
		if node is OptoFighter.ShieldBall and world.area((node as Node2D).global_position) == here:
			return true
	return false

func _remember_health() -> void:
	_health_seen.clear()
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy:
			_health_seen[node.get_instance_id()] = (node as Enemy).health

func _wake_cucha(in_corridor: bool) -> void:
	cucha_woken += 1
	var at := crater._room_world(SENIORS, CUCHA_DOOR) if in_corridor else world.marker("kghh_seniors_at")
	cucha = Cucha.new()
	cucha.name = "KyHacker_cucha"
	cucha.configure("ky_cucha", PhoenixWorld.ART + "ky_cucha.png", world._walkable(at), "story_ky_cucha")
	cucha.definition = cucha.definition.duplicate()
	cucha.base_damage = int(cucha.definition.get("damage", 10))
	cucha.escape_share = 0.0
	cucha.relentless = true
	cucha.defeated.connect(func(_id: String) -> void:
		world.set_flag(CUCHA_FLAG)
		GameState.notify("Cucha sits down against the wall, and is asleep again before he has finished sitting."))
	world.actors_root.add_child(cucha)
	cucha.set_physics_process(false)
	cucha.state = Enemy.State.CHASE
	var where := "Along the corridor a door bangs open." if in_corridor else "A door bangs open in the seniors' corridor, and somebody comes out of it into the hall."
	world._scene(world._lines([
		["", where + " A big senior in a brown highland cloak, his hat pulled down over his eyes, yawning."],
		["Cucha", "(Another yawn.) Some of us have the President's exam in the morning... The little guest? Out of bed? (He cracks his knuckles.) I'll carry you back to it."],
	]), func() -> void:
		if is_instance_valid(cucha):
			cucha.set_physics_process(true)
			cucha.focus_target = world.party_opto)

# ---------- helpers ----------

func _enemy(kind: String, at: Vector2, id: String) -> Enemy:
	var enemy := Enemy.new()
	enemy.name = "GhNight_" + id
	enemy.configure(kind, PhoenixWorld.ART + String(PhoenixStorm.YARD_GUARD_ART[kind]), at, "story_gh_night_" + id)
	if kind == "ky_sergeant":
		enemy.modulate = Color(0.85, 0.8, 1.0)
	enemy.relentless = true
	world.actors_root.add_child(enemy)
	enemy.state = Enemy.State.CHASE
	enemy.focus_target = world.party_opto
	return enemy

static func _standing(list: Array) -> Array:
	var out: Array = []
	for enemy in list:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and (enemy as Enemy).health > 0:
			out.append(enemy)
	return out

## A fixed light, added onto the floor over the dark: many thin rings, so it
## fades smoothly from its centre, and a torch's flame wavers a little.
class Lamp extends Node2D:
	const RINGS := 14
	var radius := 30.0
	var tint := Color(0.75, 0.42, 0.12, 0.5)
	var _clock := 0.0

	func _ready() -> void:
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = glow
		z_index = KyDormsNight.DARK_Z + 1
		_clock = fposmod(global_position.x * 0.37, 6.0)

	func _process(delta: float) -> void:
		_clock += delta
		var waver := 1.0 + 0.04 * sin(_clock * 7.0) + 0.03 * sin(_clock * 11.3)
		scale = Vector2(waver, waver)

	func _draw() -> void:
		var each := tint
		each.a = tint.a / RINGS
		for i in RINGS:
			draw_circle(Vector2.ZERO, radius * (1.0 - float(i) / RINGS), each)

# ---------- Cucha: the senior who yawns ----------

## A senior in his last year, a Polish highlander (create_ky_great_hall_people.py),
## woken in the night. Level 11, beaten as usual. His yawn makes everyone near him drowsy.
class Cucha extends KyHackers.KyHacker:
	var _left := 0.0
	var yawning := false
	var yawns := 0

	func lines() -> Array:
		return ["Shh. People are sleeping.", "(Yawns.) Back to bed, little guest.", "Five more minutes..."]

	func _ready() -> void:
		super._ready()
		_special_wait = KyGreatHallNight.YAWN_FIRST

	func _try_special(target: Node2D) -> bool:
		if global_position.distance_to(target.global_position) > KyGreatHallNight.YAWN_RADIUS * 0.8:
			return false
		yawning = true
		_left = KyGreatHallNight.YAWN_WARN
		var ring := Polygon2D.new()
		ring.add_to_group(KyHackers.FX_GROUP)
		ring.add_to_group(KyGreatHallNight.FX_GROUP)
		var points := PackedVector2Array()
		for k in 32:
			points.append(Vector2.from_angle(TAU * k / 32.0) * Vector2(KyGreatHallNight.YAWN_RADIUS, KyGreatHallNight.YAWN_RADIUS * 0.7))
		ring.polygon = points
		ring.color = KyGreatHallNight.YAWN_COLOR
		ring.position = global_position
		ring.z_index = 40
		_show_warn(ring)
		_sprite.modulate = Color(0.78, 0.82, 1.0)
		return true

	func _busy(delta: float) -> bool:
		if not yawning:
			return false
		_left -= delta
		if _left > 0.0:
			return true
		yawning = false
		yawns += 1
		_clear_warn()
		_sprite.modulate = _base_modulate()
		_special_wait = KyGreatHallNight.YAWN_EVERY
		for node in get_tree().get_nodes_in_group("party_target"):
			if not node is Node2D or not (node as Node2D).visible or node.is_queued_for_deletion():
				continue
			var body := node as Node2D
			if body is OptoFighter and (body as OptoFighter).rolling():
				continue
			if body is Player and (body as Player).is_phasing():
				continue
			var offset := body.global_position - global_position
			if Vector2(offset.x, offset.y / 0.7).length() <= KyGreatHallNight.YAWN_RADIUS:
				Drowsy.make(body, KyGreatHallNight.YAWN_SECONDS)
		return true

## Drowsy from Cucha's yawn: the body keeps only YAWN_SPEED_SHARE of every step
## it takes. A jump of more than a few cells (a door) is let through.
class Drowsy extends Node2D:
	var body: Node2D
	var left := 0.0
	var _last := Vector2.ZERO

	static func make(target: Node2D, seconds: float) -> void:
		if target == null or target.get_parent() == null:
			return
		for node in target.get_tree().get_nodes_in_group(KyGreatHallNight.FX_GROUP):
			if node is Drowsy and (node as Drowsy).body == target:
				(node as Drowsy).left = maxf((node as Drowsy).left, seconds)
				return
		var drowsy := Drowsy.new()
		drowsy.body = target
		drowsy._last = target.global_position
		drowsy.left = seconds
		drowsy.process_physics_priority = 100
		drowsy.z_index = 3000
		target.get_parent().add_child(drowsy)
		drowsy.add_to_group(KyHackers.FX_GROUP)
		drowsy.add_to_group(KyGreatHallNight.FX_GROUP)

	static func drowsy(target: Node) -> bool:
		if target == null or not target.is_inside_tree():
			return false
		for node in target.get_tree().get_nodes_in_group(KyGreatHallNight.FX_GROUP):
			if node is Drowsy and (node as Drowsy).body == target:
				return true
		return false

	func _physics_process(delta: float) -> void:
		left -= delta
		if not is_instance_valid(body) or left <= 0.0:
			queue_free()
			return
		var moved := body.global_position - _last
		if moved.length() < 24.0:
			body.global_position = _last + moved * KyGreatHallNight.YAWN_SPEED_SHARE
		_last = body.global_position
		global_position = body.global_position + Vector2(0, -40)
		queue_redraw()

	func _draw() -> void:
		var bob := sin(left * 5.0) * 1.5
		for i in 2:
			var o := Vector2(4.0 + i * 6.0, -i * 5.0 + bob)
			var s := 3.0 - i * 0.5
			var z := PackedVector2Array([o + Vector2(-s, -s), o + Vector2(s, -s), o + Vector2(-s, s), o + Vector2(s, s)])
			draw_polyline(z, Color(0.85, 0.88, 1.0), 1.0)
