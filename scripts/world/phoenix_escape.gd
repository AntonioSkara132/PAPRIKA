class_name PhoenixEscape
extends Node

## The MC's way out of the cell under the arena (user, 2026-11-26: "Olgra will
## sneak out MC"). It starts when the story comes back from Skrapa (Veki's
## "skrapa_flown") with the MC still jailed, and ends on the ridge into the
## ghetto. Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  - begin: night in the cell. Gregorio comes to the bars and gloats: the Velvet
##    Pups moved what makes a hacker from one person to another with a Brine,
##    and tomorrow night the MC, a Brine, is to give theirs to Opto. (Glitching
##    is a learned technique, not that power: the user, 2026-11-27.) After
##    he leaves, Olgra is at the bars. She heard it through the floor, and opens
##    the door ("cell_open").
##  - the walk: Olgra leads along WAYPOINTS (the cell, the tunnel door, the
##    city, the Great Bridge, the checkpoint road, the ridge) and waits whenever
##    the MC is more than LEAD behind. At the tunnel door she waits until the MC
##    has come out into the city. Four soldiers stand watch (GUARDS): each turns
##    his head to a timetable and sees a cone in front of him. Being seen builds
##    suspicion by one per second and it wears off at SUSPICION_DECAY; at
##    SPOT_SECONDS the MC is caught, which costs nothing: Olgra pulls them back
##    to the last waypoint and nobody sees them for GRACE seconds.
##  - the shack: Olgra goes on with the MC over the ridge to the far shack in
##    the ghetto, and they go inside, into the family's room ("mc_out"). She will explain everything
##    there once Donat arrives (user, 2026-11-27); the mystery man's trip with
##    Donat from the spaceport happens off screen. That meeting is the next part
##    and is not built yet. Olgra waits at the shack door until then.

const FLOWN_FLAG := "skrapa_flown"
## Inside the family's shack (the room "family_shack", origin (1384,1368)): where Olgra and Donat stand.
const SHACK_DONAT := Vector2(1560, 1520)
const SHACK_OLGRA := Vector2(1660, 1500)
const LEAD := 72.0
const LEADER_SPEED := 52.0
## The waypoint at the tunnel door: Olgra waits there until the MC is outside.
const LINK_AFTER := 2
const WAYPOINTS := [
	Vector2(406, 1874), Vector2(300, 1880), Vector2(178, 1880),
	Vector2(332, 460), Vector2(428, 540), Vector2(524, 580), Vector2(604, 668), Vector2(620, 764),
	Vector2(716, 852), Vector2(748, 884), Vector2(836, 956), Vector2(1028, 964), Vector2(1124, 1044),
	Vector2(1164, 1084), Vector2(1164, 1180), Vector2(1164, 1236), Vector2(1228, 1244), Vector2(1732, 1252),
]
const WAYPOINT_DAYLIGHT := 3
const WAYPOINT_BRIDGE := 9
const CONE_HALF_ANGLE := 0.5
const CONE_RAYS := 10
const SPOT_SECONDS := 0.6
const SUSPICION_DECAY := 0.8
const GRACE := 2.0
const TURN_SECONDS := 0.3
const EYE := Vector2(0, -6)
## The soldiers: post, the directions he looks in turn, the seconds he holds each,
## how far he sees, and how far into the timetable he is at the start.
const GUARDS := [
	{"id": "tunnel", "art": "soldier_cossack", "post": Vector2(240, 1916), "looks": [Vector2.UP, Vector2.RIGHT], "hold": [2.6, 2.0], "reach": 80.0, "start": 0.0},
	{"id": "lane", "art": "soldier_chokha", "post": Vector2(540, 552), "looks": [Vector2.DOWN, Vector2.LEFT], "hold": [2.4, 2.4], "reach": 90.0, "start": 1.0},
	{"id": "bridge", "art": "soldier_cossack", "post": Vector2(770, 940), "looks": [Vector2.UP, Vector2.LEFT], "hold": [2.4, 2.2], "reach": 90.0, "start": 0.0},
	{"id": "checkpoint", "art": "soldier_chokha", "post": Vector2(1150, 1030), "looks": [Vector2.UP, Vector2.LEFT], "hold": [2.6, 2.0], "reach": 80.0, "start": 0.0},
]

var world: PhoenixWorld
var guards: Array[EscapeGuard] = []
var suspicion := 0.0
var times_caught := 0
var _label: Label
var _grace := 0.0
var _walking := false
var _finishing := false
var _scene_on := false
## Gregorio is at the bars: Olgra is not there yet.
var _gloating := false
var donat: StationStaff
## Donat stands just inside the door while the stranger speaks, before he comes in.
var _donat_at_door := false
var _index := 0
var _leader_at: Vector2 = WAYPOINTS[0]
var _path := PackedVector2Array()
var _path_index := 0

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

## A soldier at his post, turning his head.
class EscapeGuard extends StationStaff:
	var looks: Array = []
	var holds: Array = []
	var reach := 80.0
	var facing := Vector2.DOWN
	var cone: Polygon2D
	var _clock := 0.0
	var _start := 0.0

	func setup(settings: Dictionary) -> void:
		looks = settings["looks"]
		holds = settings["hold"]
		reach = float(settings["reach"])
		_start = float(settings["start"])
		cone = Polygon2D.new()
		cone.name = "Cone"
		cone.color = Color(1.0, 0.92, 0.55, 0.22)
		cone.z_index = 60
		reset()

	func reset() -> void:
		_clock = _start
		facing = facing_at(_clock)

	func cycle_seconds() -> float:
		var total := 0.0
		for hold: float in holds:
			total += hold
		return total + PhoenixEscape.TURN_SECONDS * looks.size()

	## Where he faces `seconds` into his timetable.
	func facing_at(seconds: float) -> Vector2:
		var t := fmod(seconds, cycle_seconds())
		for i in looks.size():
			var from: Vector2 = Vector2(looks[i]).normalized()
			if t < float(holds[i]):
				return from
			t -= float(holds[i])
			if t < PhoenixEscape.TURN_SECONDS:
				var to: Vector2 = Vector2(looks[(i + 1) % looks.size()]).normalized()
				return from.rotated(from.angle_to(to) * t / PhoenixEscape.TURN_SECONDS)
			t -= PhoenixEscape.TURN_SECONDS
		return Vector2(looks[0]).normalized()

	func step(delta: float) -> void:
		_clock += delta
		facing = facing_at(_clock)
		var sprite := get_child(0) as Sprite2D
		if sprite != null:
			sprite.flip_h = facing.x < -0.1

	func eye() -> Vector2:
		return global_position + PhoenixEscape.EYE

# ---------- the state ----------

## True from the MC's return to Phoenix after Veki's flight until they are out.
func pending() -> bool:
	return world.confrontation.active() and world.has_flag("jailed") and GameState.defeated_persistent_enemies.has(FLOWN_FLAG) and not world.has_flag("mc_out")

func cell_open() -> bool:
	return world.has_flag("cell_open")

func running() -> bool:
	return pending() and cell_open() and _walking and not _finishing

func status() -> String:
	if world.has_flag("mc_out"):
		return world.storm.status()
	if world.has_flag("donat_at_shack"):
		return "In the last shack in the ghetto. Donat has come, and Olgra is about to explain."
	if cell_open():
		return "Olgra has opened the cell. Follow her out through the tunnel door, across the city and over the ridge to the last shack in the ghetto, and keep out of the soldiers' sight: each one sees a cone in front of him."
	if GameState.defeated_persistent_enemies.has(FLOWN_FLAG):
		return "In a cell under the arena. Somebody is at the bars."
	return "In a cell under the arena. Gregorio's KUD beat you in the council room and locked you up. Veki has gone to look for the boy from the ghetto at the old school."

func _ready() -> void:
	for settings: Dictionary in GUARDS:
		var guard := EscapeGuard.new()
		guard.name = "Escape_" + String(settings["id"])
		guard.configure("phoenix:escape_" + String(settings["id"]), "Soldier", PhoenixWorld.ART + String(settings["art"]) + ".png", world._walkable(settings["post"]))
		world.actors_root.add_child(guard)
		guard.remove_from_group("interactable")
		guard.setup(settings)
		world.add_child(guard.cone)
		guards.append(guard)
	_label = Label.new()
	_label.name = "EscapeAlarm"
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
	donat = StationStaff.new()
	donat.name = "Escape_donat"
	donat.configure("phoenix:escape_donat", "Donat", "res://assets/art/smokva/donat.png", world._walkable(SHACK_DONAT))
	world.actors_root.add_child(donat)
	donat.service_requested.connect(func(_id: String, _title: String) -> void: talk_donat())
	world._show(donat, false)
	_show_guards(false)

func _show_guards(on: bool) -> void:
	for guard in guards:
		world._show(guard, on)
		guard.remove_from_group("interactable")
		guard.cone.visible = on

## Puts Olgra and the soldiers where the story has them; PhoenixWorld._sync_story
## calls it last.
func sync() -> void:
	var on := pending()
	world._show(donat, world.has_flag("donat_at_shack") and world.confrontation.active())
	donat.global_position = world._walkable(world.marker("shack_door_at") + Vector2(0, -6) if _donat_at_door else SHACK_DONAT)
	donat.z_index = 100 + int(donat.global_position.y)
	var olgra: Node2D = world.guests["olgra"]
	if on and _gloating:
		world._show(olgra, false)
		world._place(world.gregorio, "")
		world.gregorio.global_position = WAYPOINTS[0]
		world.gregorio.z_index = 100 + int(WAYPOINTS[0].y)
		world._show(world.gregorio, true)
	elif world.has_flag("shack_inside") and world.confrontation.active():
		# She waits in the shack for the friend.
		world._show(olgra, true)
		olgra.global_position = world._walkable(SHACK_OLGRA)
		olgra.z_index = 100 + int(olgra.global_position.y)
	elif on:
		world._show(olgra, true)
		olgra.global_position = _leader_at
		olgra.z_index = 100 + int(_leader_at.y)
		(olgra.get_child(0) as Sprite2D).flip_h = false
	_show_guards(on and cell_open())
	if not on:
		_walking = false
		_label.visible = false

## Plays the step a load lands in; PhoenixConfrontation.resume calls it.
func resume() -> void:
	if not world.is_inside_tree() or not pending():
		return
	var ui := world._ui()
	if ui != null and ui.scene_playing():
		return
	if not cell_open():
		begin_scene()
		return
	var at := world.controlled_actor().global_position
	_index = 0
	for i in WAYPOINTS.size():
		if (WAYPOINTS[i] as Vector2).distance_to(at) < (WAYPOINTS[_index] as Vector2).distance_to(at):
			_index = i
	_index = clampi(_index, 0, WAYPOINTS.size() - 1)
	_start_walk()

func _start_walk() -> void:
	_leader_at = WAYPOINTS[_index]
	_path = PackedVector2Array()
	_walking = true
	_finishing = false
	_grace = GRACE
	suspicion = 0.0
	for guard in guards:
		guard.reset()
	world._sync_story()

func talk_olgra() -> bool:
	if world.has_flag("shack_inside") and world.confrontation.active():
		if world.has_flag("donat_at_shack"):
			world._tell("Olgra", "That is all of it. Sleep while you can. Tomorrow night is the arena, and they will come for you at the same time Gregorio does.")
		else:
			world._tell("Olgra", "Not yet. When he is here, I'll tell it once.")
		return true
	if not pending():
		return false
	if not cell_open():
		begin_scene()
		return true
	world._tell("Olgra", world.next_line("olgra_escape", [
		"(Without turning her head.) Not here. Walk.",
		"Watch his head, not his feet. When he looks away, go.",
	]))
	return true

# ---------- the scenes ----------

## Night in the cell. First Gregorio comes to the bars and tells the MC what he
## means to do with them (the user's plan, session ac883f44: the Velvet Pups
## moved a hacker's power to an ordinary person with a Brine, and Gregorio will
## use the MC, a Brine, to move theirs to Opto). Then he leaves, the screen goes
## black for the night, and Olgra opens the door.
func begin_scene() -> void:
	if _scene_on or not world.is_inside_tree() or not pending():
		return
	_scene_on = true
	_gloating = true
	_index = 0
	_leader_at = WAYPOINTS[0]
	world.move_player(world._walkable(world.marker("cell_mc")))
	world._sync_story()
	world._scene(world._lines([
		["", "Footsteps, and the arena above goes quiet. A lamp comes down the corridor and stops on the far side of the bars. Gregorio is alone, with his cup of tea."],
		["Gregorio", "Is the blanket warm enough? I did say gently."],
		["MC", "Where is Opto?"],
		["Gregorio", "Asleep, and safe. He will be very useful to me. So will you, though not in the way I offered upstairs."],
		["Gregorio", "You know the name of the Velvet Pups. Terrorists, the Republic says. They were the cleverest hackers who ever lived, and they had one trick nobody has done since. A Brine can lift what makes a hacker a hacker out of one person and put it into someone else."],
		["Gregorio", "That is how they made so many followers, so quickly. Ordinary people turned into hackers. I learned it from a man who did not want to teach me."],
		["MC", "(Your hands go cold.) You can't do that."],
		["Gregorio", "I cannot. You can. You are the only Brine in the world. Tomorrow night, in the arena, with the city watching, you will give what is in you to Opto, on top of his own. Senator Kristof's son, with the power of two hackers."],
		["Gregorio", "And you will be an ordinary person afterwards, with no power left, with a quiet life and a cottage. Breecia will not need to be afraid of anyone again. Good night."],
		["", "He turns the lamp down, and the light goes away down the corridor with him."],
	]), func() -> void:
		_gloating = false
		world._sync_story()
		_blackout())

## The lamp goes away and the cell is dark for hours, until Olgra comes in the
## dead of night (user, 2026-11-27: a blackout between Gregorio and Olgra). The
## screen fades to black while a line of narration plays, then lifts slowly as
## the key turns. The fade is only the picture; the story steps do not wait for it.
func _blackout() -> void:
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
		["", "The corridor is dark now. You lie on the cot and listen to the arena above you go quiet, then the guards' boots stop, then the pipes. Hours pass. Nobody comes, and then somebody does."],
	]), func() -> void:
		var lift := create_tween()
		lift.tween_property(black, "modulate:a", 0.0, 2.0)
		lift.tween_callback(layer.queue_free)
		_olgra_scene())

## Olgra at the bars: she heard it through the floor, and there is no time to talk.
func _olgra_scene() -> void:
	world._scene(world._lines([
		["", "A key scrapes in the lock, slowly, a notch at a time, the way you open a door when the whole building is listening."],
		["Olgra", "(Barely a whisper.) Quiet. I heard all of it through the floor. It has to be tonight. Up."],
		["Olgra", "Walk when I walk, stop when I stop. If a soldier turns his head to you it is over, so watch his head, not his feet."],
	]), func() -> void:
		_scene_on = false
		world.set_flag("cell_open")
		world.confrontation.sync()
		world._sync_story()
		world.capture_player_position()
		GameState.save_game(false)
		_start_walk())

func _arrived(at_index: int) -> void:
	if at_index == WAYPOINTS.size() - 1:
		_finish()
		return
	match at_index:
		WAYPOINT_DAYLIGHT:
			world._scene(world._lines([
				["Olgra", "(Out in the street, in the smoke, she pulls her cloak up over her sword.) Walk like you're going to the market. Nobody in Phoenix has ever looked at someone walking to the market."],
			]))
		WAYPOINT_BRIDGE:
			world._scene(world._lines([
				["Olgra", "(Quietly, at the foot of the Great Bridge.) The checkpoint is closed, so the soldiers on the east road are looking at the ghetto, not at us. They only turn round now and then. Count it."],
			]))

func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	_walking = false
	world._scene(world._lines([
		["Olgra", "(She stops at the door of the last shack, low.) In. Someone is bringing a friend of yours here tonight. We wait for him."],
	]), func() -> void:
		world.set_flag("shack_inside")
		world.move_player(world._walkable(world.marker("shack_door_at")))
		world._sync_story()
		_waiting())

## Inside the family's shack, waiting for Donat. Donat is in the doorway while the
## stranger, who stays outside, speaks.
func _waiting() -> void:
	world._scene(world._lines([
		["", "One room: an oil-drum stove, a mattress, a table with two bowls, a cot made up tight by the door. The mother and the girl are at a neighbour's tonight; Olgra saw to that. You wait with the stove ticking, and nobody speaks. Near dawn there are steps outside, two sets of them. The door opens. A man in a hooded coat holds it from outside, and Donat steps in past him."],
	]), func() -> void:
		world.set_flag("donat_at_shack")
		_donat_at_door = true
		world._sync_story()
		world._scene(world._lines([
			["Stranger", "(From outside, to Donat.) Are you Donat? Your friend has been waiting for you. In."],
			["", "He does not come in himself. He is gone again into the ash before you see his face."],
		]), func() -> void:
			_donat_at_door = false
			world._sync_story()
			_reunion()))

## Donat comes in; the man who brought him from the spaceport stays off screen.
func _reunion() -> void:
	world._scene(world._lines([
		["", "Donat shuts the door behind him, his sword on his back and ash on his boots, and comes into the light. He stops when he sees you."],
		["MC", "You are back."],
		["Donat", "Looks like you are too. Last time I saw you, you were going to a dinner with that man in the red coat. I knew there was something wrong with him."],
		["Donat", "I landed an hour ago, and a man I have never seen asked if I was Donat, said you were waiting, and walked me across half the city. He said nothing else. So someone tell me what is going on."],
		["Olgra", "I will. All of it, once, because you will not understand tomorrow without it. Sit down. It is a long story, and it begins long before Gregorio."],
	]), _history)

## Olgra's account of the Lenovijan war (the user, 2026-11-27, polished).
func _history() -> void:
	world._scene(world._lines([
		["Olgra", "Breecia and Lenovija are old countries, each with a long history of its own. Both were gathered into one state by the Old Republic, and neither ever stopped remembering what it had been before."],
		["Olgra", "Lenovija never settled under it. For years there was a nationalist movement, and not only in speeches. Lenovija quietly supported the Velvet Pups in what they did."],
		["Olgra", "Then the Republic fell. Lenovija was among the first to break away and declare itself sovereign. Breecia followed soon after, when Gregorio arrived with the Republic's administrators, who had deserted it."],
		["Olgra", "Two years on, the New Republic began its offensive, and its eyes went to Lenovija first: its nearest neighbour, and close to the capital. Lenovija asked Breecia for help, and for years the two fought the New Republic together."],
		["Olgra", "Lenovija began to break. Bombing, cities flattened, the economy ruined, the people dying or leaving. With heavy hearts the Lenovijan government tried to surrender."],
		["Olgra", "Breecia said no. Gregorio's people were afraid they would be next, so they threatened our government into staying in the war, and slowly put their own officials beside ours."],
		["Olgra", "They raised the call-up year by year, a bigger part of the population each time, until the whole people was a pool of soldiers for Breecia's war. And they banned Lenovijans from emigrating to Breecia."],
		["Olgra", "So for years we were between the hammer and the anvil, losing people to the war and to hunger. That is why this ghetto is full, and why the children in it are so thin."],
		["Olgra", "It ended only when Julius and Gregorio quarrelled. Julius called his hackers back from the Lenovijan front. Breecia had no choice but to leave the war and defend its own borders. It left us there, with nothing."],
		["Donat", "That is the war. But you wear his colours, Olgra. Where do you fit into it?"],
	]), _olgra_story)

## Olgra's own story, told after Donat's question: Gregorio took her from her
## parents at three, and the KinderYouth school was a military academy.
func _olgra_story() -> void:
	world._scene(world._lines([
		["Olgra", "I am Lenovijan, and I am nineteen. I was three when Gregorio came to the planet where I was born. He took me from my parents, and the Lenovijan government did nothing. It had no say left in what Breecia did."],
		["Olgra", "They assigned me to KinderYouth by force. It was called a school. It was a military academy: we learned to fight, and we were taught, a little more each day, to adore him."],
		["Olgra", "I never saw my mother or my father again. I was told they died in the war in Lenovija, and I believed it for most of my life."],
		["Olgra", "I fought for him for years. Tonight I stopped."],
	]), func() -> void:
		world.set_flag("mc_out")
		world.confrontation.sync()
		world._sync_story()
		world.capture_player_position()
		GameState.save_game()
		GameState.notify(status()))

func talk_donat() -> void:
	if world.has_flag("mc_out"):
		world.storm.talk_donat()
	else:
		world._tell("Donat", "Not now.")

# ---------- every frame ----------

func _physics_process(delta: float) -> void:
	if not running():
		return
	var ui := world._ui()
	if ui != null and (ui.scene_playing() or ui.modal_overlay.visible):
		return
	_grace = maxf(0.0, _grace - delta)
	for guard in guards:
		guard.step(delta)
		update_cone(guard)
	_step_stealth(delta)
	_step_leader(delta)

func _open_at(at: Vector2) -> bool:
	return world.tiled_loader.is_walkable_position(at)

func update_cone(guard: EscapeGuard) -> void:
	var points := PackedVector2Array([guard.eye()])
	for r in CONE_RAYS + 1:
		var direction := guard.facing.rotated(lerpf(-CONE_HALF_ANGLE, CONE_HALF_ANGLE, float(r) / CONE_RAYS))
		var distance := 4.0
		while distance < guard.reach and _open_at(guard.eye() + direction * distance):
			distance += 4.0
		points.append(guard.eye() + direction * minf(distance, guard.reach))
	guard.cone.polygon = points

func _clear_between(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 6.0))
	for i in range(1, steps):
		if not _open_at(from.lerp(to, float(i) / steps)):
			return false
	return true

## Whether `guard` sees the point `body` now.
func guard_sees(guard: EscapeGuard, body: Vector2) -> bool:
	var offset := body - guard.eye()
	if offset.length() > guard.reach or offset.length() < 0.1:
		return false
	if absf(guard.facing.angle_to(offset)) > CONE_HALF_ANGLE:
		return false
	return _clear_between(guard.eye(), body)

## Who sees the MC now (the guard), or null.
func seen_by() -> EscapeGuard:
	if _grace > 0.0:
		return null
	var body := world.controlled_actor().global_position + EYE
	for guard in guards:
		if guard_sees(guard, body):
			return guard
	return null

func _step_stealth(delta: float) -> void:
	var seer := seen_by()
	if seer != null:
		suspicion += delta
	else:
		suspicion = maxf(0.0, suspicion - delta * SUSPICION_DECAY)
	_label.visible = suspicion > 0.0
	_label.text = "!" if seer != null and suspicion >= SPOT_SECONDS * 0.6 else "?"
	_label.add_theme_color_override("font_color", Color("ff5a4a") if _label.text == "!" else Color("ffe680"))
	for guard in guards:
		guard.cone.color = Color(1.0, 0.3, 0.25, 0.32) if guard == seer else Color(1.0, 0.92, 0.55, 0.22)
	if suspicion >= SPOT_SECONDS:
		_caught(seer)

func _caught(seer: EscapeGuard) -> void:
	times_caught += 1
	suspicion = 0.0
	_grace = GRACE
	_label.visible = false
	var line := "(Hissing, a hand hard on your sleeve, she drags you back round the corner.) He turned. Back. Watch his head, not his feet."
	if times_caught % 2 == 0:
		line = "(She has not let go of your sleeve.) Again? Count with me. Look, turn, hold. Go on the hold."
	if seer != null:
		seer.reset()
	world._scene(world._lines([["Olgra", line]]), func() -> void:
		for guard in guards:
			guard.reset()
		# One waypoint back, so the spot they come back to is not in the cone that caught them.
		if _index > LINK_AFTER + 1:
			_index -= 1
		_leader_at = WAYPOINTS[_index]
		_path = PackedVector2Array()
		world.move_player(world._walkable(WAYPOINTS[_index]))
		world._sync_story())

func _step_leader(delta: float) -> void:
	if _index >= WAYPOINTS.size() - 1:
		return
	var mc := world.controlled_actor().global_position
	if _index == LINK_AFTER:
		if world.area(mc) == "city":
			_index += 1
			_leader_at = WAYPOINTS[_index]
			_path = PackedVector2Array()
			_place_leader()
			_arrived(_index)
		return
	if mc.distance_to(_leader_at) > LEAD:
		return
	var goal: Vector2 = WAYPOINTS[_index + 1]
	if _path.is_empty():
		var loader := world.tiled_loader
		_path = loader.get_walk_path(loader.nearest_walkable_position(_leader_at), loader.nearest_walkable_position(goal))
		_path.append(goal)
		_path_index = 0
	var budget := LEADER_SPEED * delta
	while budget > 0.0 and _path_index < _path.size():
		var target := _path[_path_index]
		var distance := _leader_at.distance_to(target)
		if distance <= budget:
			_leader_at = target
			budget -= distance
			_path_index += 1
		else:
			_leader_at += (target - _leader_at) / distance * budget
			budget = 0.0
	_place_leader()
	if _path_index >= _path.size():
		_leader_at = goal
		_index += 1
		_path = PackedVector2Array()
		_place_leader()
		_arrived(_index)

func _place_leader() -> void:
	var olgra: Node2D = world.guests["olgra"]
	var moved := _leader_at.x - olgra.global_position.x
	olgra.global_position = _leader_at
	olgra.z_index = 100 + int(_leader_at.y)
	if absf(moved) > 0.05:
		(olgra.get_child(0) as Sprite2D).flip_h = moved < 0.0
