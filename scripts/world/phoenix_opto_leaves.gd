class_name PhoenixOptoLeaves
extends Node

## Phoenix after the homecoming: Opto goes to his "new home", the new
## KinderYouth school (concept sheet: tools/create_phoenix_opto_leaves_concept.py,
## picks of 2026-11-25). On 2026-11-26 the user moved it before the Lenovijan
## ghetto, so the order is homecoming, Opto leaves, ghetto, Ledomat. It starts
## the morning after Malko offers Veki the Needle (PhoenixHomecoming's
## "veki_offered"). Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  - "opto_announced": at breakfast in the council room Gregorio says Opto has
##    earned a place in the new KinderYouth home. Opto is half proud, half unsure.
##  - "opto_left": the send-off on the palace square. Gregorio's hand is on Opto's
##    shoulder, Štipki has come for him himself and waits by a closed black
##    obsidian carriage with the red KinderYouth phoenix on its door. Opto says
##    "It's a school, not a prison. I'll write." and gets in; the MC can only see
##    him off. Opto leaves the party. The carriage drives off along the avenue
##    and up the quarry road; the quarry gate is shut from here on.
##  - "gate_turned": if the MC follows as far as the quarry gate, its guards turn
##    them back, politely and firmly (once; afterwards the guards just talk).
## After "opto_left" the palace says nothing: servants and guards answer "At the
## school. He's happy there." and change the subject, and Malko is very busy.
## The school itself is under the volcano and is not shown here. The Lenovijan
## ghetto (PhoenixGhetto) comes next.

const ART := PhoenixWorld.ART

## The MC, Opto, Gregorio and Štipki on the square east of the eternal flame,
## and the carriage with its wheels on CARRIAGE_FEET.
const MC_AT := Vector2(928, 394)
const OPTO_AT := Vector2(966, 408)
const GREGORIO_AT := Vector2(976, 396)
const STIPKI_AT := Vector2(1012, 434)
const CARRIAGE_FEET := Vector2(1056, 446)
const CARRIAGE_SCALE := 0.55
## Where Opto and Štipki climb in, measured from CARRIAGE_FEET.
const DOOR := Vector2(18, 2)
## The way the carriage drives, by its feet: along the avenue, then up the
## quarry road. It goes through the gate (the bar is lifted while it does).
const ROUTE: Array[Vector2] = [
	Vector2(1056, 446), Vector2(1100, 466), Vector2(1212, 462), Vector2(1236, 440), Vector2(1248, 424),
	Vector2(1256, 406), Vector2(1260, 388), Vector2(1272, 362), Vector2(1284, 336), Vector2(1284, 316),
]
const DRIVE_SPEED := 38.0
const FADE_LENGTH := 30.0
## Where the bar is up for the carriage (y of its feet).
const GATE_OPEN_Y := Vector2(398.0, 430.0)

## The quarry gate across the quarry road (8 px cells at y 408-424), its bar's
## top left, the guards at its ends, and where they stop the MC and send them
## back to. The ground north of the avenue is open country on a walk grid with
## several long ways round, so the gate cannot be walked round by blocking
## cells alone: whoever gets into QUARRY_ZONE by another way is turned back too.
const GATE_CELLS := Rect2i(154, 51, 7, 2)
const GATE_TOP_LEFT := Vector2(1230, 404)
const GUARD_AT: Array[Vector2] = [Vector2(1241, 424), Vector2(1268, 424)]
const GATE_STOP := Vector2(1240, 438)
const GATE_REACH := 28.0
const TURNED_BACK_TO := Vector2(1196, 462)
const QUARRY_ZONE := Rect2(1100, 0, 700, 400)

var world: PhoenixWorld
var stipki: StationStaff
var carriage: Node2D
var gate: Sprite2D
var guards: Array[StationStaff] = []
var _blocked := false
var _drive: Tween
var _walk: Tween
var _route_length := 0.0

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

## True from the morning after Malko's offer to Veki on.
func active() -> bool:
	return world.homecoming.active() and world.has_flag("veki_offered")

func sending_off() -> bool:
	return active() and world.has_flag("opto_announced") and not world.has_flag("opto_left")

## A load stops the boarding and the drive; the saved flags say where things stand.
func stop() -> void:
	for tween: Tween in [_walk, _drive]:
		if tween != null:
			tween.kill()
	_walk = null
	_drive = null

func driving() -> bool:
	return _drive != null and _drive.is_running()

func status() -> String:
	if not world.has_flag("opto_announced"):
		return "Morning in the palace. Gregorio has news at breakfast in the council room."
	if not world.has_flag("opto_left"):
		return "Noon on the palace square. Opto is going to the new KinderYouth school."
	return world.ghetto.status()

# ---------- the people and things ----------

func _ready() -> void:
	stipki = StationStaff.new()
	stipki.name = "Stipki_Send_Off"
	stipki.configure("phoenix:stipki_send_off", "Štipki", ART + "stipki.png", STIPKI_AT)
	stipki.service_requested.connect(func(_id: String, _title: String) -> void: talk_stipki())
	world.actors_root.add_child(stipki)
	carriage = Node2D.new()
	carriage.name = "KoCarriage"
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + "ko_carriage.png") as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.scale = Vector2(CARRIAGE_SCALE, CARRIAGE_SCALE)
	sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2.0) * CARRIAGE_SCALE
	carriage.add_child(sprite)
	carriage.visible = false
	world.add_child(carriage)
	gate = Sprite2D.new()
	gate.name = "QuarryGate"
	gate.texture = load(ART + "quarry_gate.png") as Texture2D
	gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gate.centered = false
	gate.position = GATE_TOP_LEFT
	gate.z_index = 100 + int(GATE_TOP_LEFT.y) + 12
	gate.visible = false
	world.add_child(gate)
	for k in GUARD_AT.size():
		var guard := StationStaff.new()
		guard.name = "QuarryGuard%d" % k
		guard.configure("phoenix:quarry_guard_%d" % k, "Guard", ART + "ky_guard.png", GUARD_AT[k])
		guard.service_requested.connect(func(_id: String, _title: String) -> void: talk_gate_guard())
		world.actors_root.add_child(guard)
		guards.append(guard)
	_route_length = 0.0
	for i in range(1, ROUTE.size()):
		_route_length += ROUTE[i].distance_to(ROUTE[i - 1])

## The person to look at while `speaker` talks, or null.
func focus(speaker: String) -> Node2D:
	match speaker:
		"Štipki": return stipki if stipki.visible else null
		"Guard":
			for guard in guards:
				if guard.visible:
					return guard
	return null

## Puts everyone where the story has them; PhoenixWorld._sync_story calls it
## after PhoenixGhetto.sync.
func sync() -> void:
	var on := active()
	var sending := sending_off()
	# The guards run to the fire at the school during the storm and leave the gate open (PhoenixStorm).
	var shut := on and world.has_flag("opto_left") and not (world.storm != null and world.storm.gate_open())
	world._show(stipki, sending)
	if sending:
		stipki.global_position = STIPKI_AT
		stipki.z_index = 100 + int(STIPKI_AT.y)
		world.gregorio.visible = true
		world.gregorio.global_position = GREGORIO_AT
		world.gregorio.z_index = 100 + int(GREGORIO_AT.y)
	if not driving():
		carriage.visible = sending
		carriage.modulate = Color.WHITE
		_set_carriage(0.0)
	if not driving():
		gate.visible = shut
	for guard in guards:
		world._show(guard, shut)
	_set_blocked(shut)
	# The stonecutter's way home would lead through the shut gate.
	var stonecutter := world.walkers.get("stonecutter") as Node2D
	if stonecutter != null and shut:
		world._show(stonecutter, false)

func _set_blocked(on: bool) -> void:
	if on and not _blocked:
		var list: Array[Vector2i] = []
		for y in range(GATE_CELLS.position.y, GATE_CELLS.end.y):
			for x in range(GATE_CELLS.position.x, GATE_CELLS.end.x):
				list.append(Vector2i(x, y))
		world.tiled_loader.add_runtime_group("phoenix_quarry_gate", list)
		_blocked = true
	elif not on and _blocked:
		world.tiled_loader.remove_runtime_group("phoenix_quarry_gate")
		_blocked = false

## Plays the step a load lands in.
func resume() -> void:
	var ui := world._ui()
	if not active() or (ui != null and ui.scene_playing()):
		return
	if not world.has_flag("opto_announced"):
		announce_scene()
	elif not world.has_flag("opto_left"):
		send_off_scene()

func _physics_process(_delta: float) -> void:
	if not active() or world.player == null or not world.has_flag("opto_left") or (world.storm != null and world.storm.with_party()):
		return
	var ui := world._ui()
	if ui != null and ui.scene_playing():
		return
	var at := world.controlled_actor().global_position
	var in_zone := QUARRY_ZONE.has_point(at)
	if world.has_flag("gate_turned"):
		if in_zone:
			world.move_player(world._walkable(TURNED_BACK_TO))
			talk_gate_guard()
	elif in_zone or at.distance_to(GATE_STOP) < GATE_REACH:
		gate_scene()

# ---------- talking ----------

func talk_stipki() -> void:
	world._tell("Štipki", world.next_line("stipki_send_off", [
		"Everything he needs is provided. Everything. (He smiles and waits.)",
		"Noon, as agreed. The President does not like to be kept waiting.",
	]))

func talk_gate_guard() -> void:
	world._tell("Guard", world.next_line("quarry_guard", [
		"The road is closed to the public. School business.",
		"Please go back down to the square, citizen. Thank you.",
	]))

## What the palace says after the send-off: "Soldier" for the guards, and
## anyone else for the servants. True when it answered.
func talk_palace(speaker: String) -> bool:
	if not active() or not world.has_flag("opto_left"):
		return false
	if speaker == "Soldier":
		world._tell(speaker, world.next_line("palace_guard_opto", [
			"At the school. He's happy there. (He looks at the sky.) Will the ash come down again tonight, do you think?",
			"At the school. He's happy there. Please keep to the avenue.",
			"At the school. He's happy there. (Lower.) And the bridge to the ghetto is shut, before you ask. I'd mind where I walk, if I were you.",
		]))
	else:
		world._tell(speaker, world.next_line("palace_servant_opto", [
			"At the school. He's happy there. (She wipes the same spot again.) More tea?",
			"At the school. He's happy there. Excuse me, I have the trays to carry.",
		]))
	return true

func talk_gregorio() -> bool:
	if not active() or not world.has_flag("opto_left"):
		return false
	world._tell("Gregorio", world.next_line("gregorio_opto", [
		"Opto? At the school. He is happy there. (He pours you tea.) Have you tried the honey? It comes from the mountains.",
		"You ask after him as if he were in danger. (Pleasantly.) Letters take time. A school has rules.",
	]))
	return true

func talk_malko() -> bool:
	if not active() or not world.has_flag("opto_left"):
		return false
	world._tell("Malko", world.next_line("malko_opto", [
		"Opto? At the school. He's happy there. (He looks over your shoulder.) Forgive me, I have six reports to sign and a barge of cannon powder to count. Very busy today.",
		"Not now, not now! The docks, the border patrols... (He is already walking away.)",
	]))
	return true

func talk_olgra() -> bool:
	if not active() or not world.has_flag("opto_left"):
		return false
	world._tell("Olgra", world.next_line("olgra_opto", [
		"(She looks out of the hall window, towards the quarry road.) Where I grew up, the KinderYouth had windows. I can't see any from here.",
		"He'll write. (She does not say it as if she believed it.)",
	]))
	return true

# ---------- the story ----------

## Breakfast in the council room: Gregorio announces Opto's place at the school.
func announce_scene() -> void:
	world.move_player(world._walkable(world.marker("upper_gregorio") + Vector2(0, 40)))
	world._sync_story()
	world._scene(world._lines([
		["", "Morning in the council room. There is bread, honey and a pot of black tea on the council table, and Gregorio has already eaten."],
		["Gregorio", "Good news, and I wanted you to hear it from me, over breakfast. Opto, you have earned a place in the new KinderYouth home."],
		["Opto", "Me? (He puts his bread down.) A home for what?"],
		["Gregorio", "A school for the gifted. Where his gift will be looked after properly: teachers, a workshop, a bed that is never cold. Better than a house in the upper town, I think."],
		["Opto", "I never finished school. Nobody asked me to go back. (He looks pleased, and then he looks at the MC.) Is it too good to be true? You'd say."],
		["MC", "Where is it?"],
		["Gregorio", "East of the city, past the quarry. Quiet, dry, and well guarded. The old school was a ruin; this one is new."],
		["Olgra", "(She sets her cup down very carefully.) I grew up in the KinderYouth. Nobody called it a school for the gifted."],
		["Gregorio", "It has changed since your time, Olgra. (He smiles.) Štipki runs it for me, and he will come for you himself, Opto. Noon, on the palace square. Say your goodbyes."],
		["Opto", "(He turns the bread over in his hands. Half a grin, half a frown.) Noon. Right. I'd better find a clean shirt."],
	]), func() -> void:
		world.set_flag("opto_announced")
		world._sync_story()
		world.capture_player_position()
		GameState.save_game()
		send_off_scene())

## Noon on the palace square: Opto gets into the carriage, and it drives off.
func send_off_scene() -> void:
	world.move_player(world._walkable(MC_AT))
	world._sync_story()
	if is_instance_valid(world.party_opto):
		world.party_opto.set_order("hold")
		world.party_opto.global_position = world._walkable(OPTO_AT)
		world.party_opto.velocity = Vector2.ZERO
	world._scene(world._lines([
		["", "Noon. On the palace square a closed black carriage is waiting, two black horses in the traces and the red phoenix of the KinderYouth painted on its door. Štipki stands beside it in a clean coat, his hat in his hand."],
		["Štipki", "Good morning. We have met. (He bows to Opto, a little.) Nothing to pack. Everything you need is provided."],
		["Gregorio", "(He rests a hand on Opto's shoulder.) Go. Learn. We will need you."],
		["Opto", "(He looks at the carriage, and then at the MC.) It's a nicer carriage than anything in Skamp."],
		["Opto", "It's a school, not a prison. I'll write."],
		["", "The MC has more to say. With the President's hand on his shoulder and half the palace watching, there is nothing to say that does not sound like an accusation. All the MC can do is see him off."],
		["Olgra", "(She watches the horses, not the boy.)"],
		["Štipki", "(He opens the carriage door.) After you."],
	]), func() -> void:
		_board())

## Opto and Štipki get in, the step is saved, and the carriage drives off.
func _board() -> void:
	var opto := world.party_opto if is_instance_valid(world.party_opto) else null
	var door := CARRIAGE_FEET + DOOR
	_walk = world.create_tween()
	_walk.set_parallel(true)
	if opto != null:
		_walk.tween_property(opto, "global_position", door, 1.6)
	_walk.tween_property(stipki, "global_position", door + Vector2(4, 0), 1.6)
	_walk.chain().tween_callback(func() -> void:
		stipki.visible = false
		world.set_flag("opto_left")
		world.drop_opto()
		world._sync_story()
		world.capture_player_position()
		GameState.save_game()
		_start_drive())

func _start_drive() -> void:
	carriage.visible = true
	carriage.modulate = Color.WHITE
	_set_carriage(0.0)
	_drive = world.create_tween()
	_drive.tween_method(_set_carriage, 0.0, _route_length, _route_length / DRIVE_SPEED)
	_drive.tween_callback(func() -> void:
		carriage.visible = false
		gate.visible = world.has_flag("opto_left"))

## Puts the carriage `along` pixels along ROUTE; the bar is up while it passes the gate.
func _set_carriage(along: float) -> void:
	var rest := along
	var at := ROUTE[0]
	for i in range(1, ROUTE.size()):
		var leg := ROUTE[i].distance_to(ROUTE[i - 1])
		if rest <= leg:
			at = ROUTE[i - 1].lerp(ROUTE[i], rest / leg if leg > 0.0 else 0.0)
			break
		rest -= leg
		at = ROUTE[i]
	carriage.global_position = at
	carriage.z_index = 100 + int(at.y)
	carriage.modulate = Color(1, 1, 1, clampf((_route_length - along) / FADE_LENGTH, 0.0, 1.0))
	if driving() and world.has_flag("opto_left"):
		gate.visible = not (at.y > GATE_OPEN_Y.x and at.y < GATE_OPEN_Y.y)

## At the quarry gate: the guards turn the MC back.
func gate_scene() -> void:
	world.move_player(world._walkable(TURNED_BACK_TO))
	var late := not driving()
	world._scene(world._lines([
		["", "Two guards in black obsidian helmets step in front of the MC. " + ("The bar across the quarry road is down, and nothing moves on the road beyond it." if late else "The bar drops behind the carriage as soon as it is through.")],
		["Guard", "I'm sorry. This road is closed to the public. School business."],
		["MC", "A friend of mine just went up it."],
		["Guard", "Then he's in good hands. Visitors write to the school, through the palace. (He does not raise his spear. He does not lower it either.) Please go back down to the square."],
	]), func() -> void:
		world.set_flag("gate_turned")
		world._sync_story()
		world.capture_player_position()
		GameState.save_game())
