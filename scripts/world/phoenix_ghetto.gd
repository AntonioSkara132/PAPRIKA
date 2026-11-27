class_name PhoenixGhetto
extends Node

## Phoenix after Opto leaves for the KinderYouth school (PhoenixOptoLeaves's
## "opto_left"), the Phoenix half of the Lenovijan chapter (concept sheet:
## tools/create_phoenix_ghetto_concept.py, picks of 2026-11-25). On 2026-11-26
## the user moved it after Opto's send-off, so the MC goes in alone.
## The checkpoint bridge into the ghetto is closed from the offers in the
## great hall (PhoenixHomecoming's "offers_made") on, since the attempt on
## Gregorio. Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  - "checkpoint_turned": the checkpoint's guards turn the MC back.
##  - "ridge_raised": south of the bridge, at the end of the path along the
##    west bank, the MC pushes the ground up into a ridge of rock across the
##    lava channel (crossing B). The ridge stays. "police_saw_mc" is set at
##    the same moment: a secret policeman on the city bank sees the MC cross;
##    the player never sees him (step 6 uses it).
##  - "saw_wall", "saw_soup", "saw_school": the wall of names, the soup line
##    and the tent school, spread over the ghetto. People there know the MC's
##    face from the speech.
##  - "family_met": in the last shack at the far east end, the young man's
##    mother and his little sister. The mother's youngest was taken to the
##    KinderYouth school two years ago and the letters stopped.
##  - "veki_left": the MC asks Veki at the pad, and she takes the Needle to
##    the old KinderYouth school on a "test flight". The school itself is
##    played as Veki in step 9.
## Donat's part, on Ledomat (LedomatWorld), comes next. After it the story
## comes back to Phoenix, where confronting Gregorio is not built yet.

## The bridge deck over the lava, closed with the checkpoint (8 px cells).
const CHECKPOINT_CELLS := Rect2i(146, 133, 5, 2)
## The ridge across the channel, blocked until the MC raises it. The builder
## leaves these cells open (build_phoenix_world.RIDGE).
const RIDGE_CELLS := Rect2i(148, 154, 4, 2)
const RIDGE_TOP_LEFT := Vector2(1168, 1230)
## Where the guards turn the MC back, at the bridge's west end, and where they
## send them.
const CHECKPOINT_STOP := Vector2(1172, 1068)
const CHECKPOINT_REACH := 30.0
const TURNED_BACK_TO := Vector2(1140, 1068)
## East of the channel and south of the lava field.
const GHETTO_RECT := Rect2(1208, 1000, 584, 280)
## The people who react to the MC: name, art, where they stand, lines.
const PEOPLE := {
	"ghetto_woman": ["Woman", "refugee_1", Vector2(1284, 1184), [
		"(She sees your face and turns her back on you.)",
		"(She goes on scrubbing a pot with ash and does not look up.)",
	]],
	"ghetto_spitter": ["Man", "refugee_3", Vector2(1540, 1214), [
		"(He spits in the ash at your feet.) The hero of the steps.",
		"Go back over the bridge. Oh, that's right. Nobody can, today.",
	]],
	"ghetto_grandfather": ["Grandfather", "refugee_4", Vector2(1404, 1100), [
		"Thank you for saving our President. (He bows very low.) Now they will only hang one of us for it, instead of ten.",
		"Thank you. Truly. We all sleep better with the gate locked.",
	]],
	"ghetto_teacher": ["Teacher", "refugee_5", Vector2(1660, 1122), [
		"One blackboard and forty children. Yesterday it was forty-one; his mother kept her home.",
		"They count our children at the checkpoint. The clever ones, they come back for.",
	]],
}
## The children who follow the MC through the ghetto at a distance.
const FOLLOWERS := 2
const FOLLOW_GAP := 44.0
const FOLLOW_SPEED := 34.0
const FOLLOW_HOME := Vector2(1330, 1110)
const NEEDLE_RISE := 180.0
const NEEDLE_SECONDS := 2.4

const LOOKS := {
	"wall_of_names": "A wall of scrap boards written over in chalk and paint from end to end: a name, a village, a year. Lenovija's dead and missing. Candles burn at its foot.",
	"tent_school": "Under a patched tarp, children sit on crates in front of a blackboard. The alphabet on the board is Lenovijan; Breecia doesn't print it any more.",
	"shack_cot": "A cot made up tight, the blanket folded square the way soldiers fold them. Nobody has slept in it since the day of the speech.",
	"shack_drawing": "A child's drawing pinned to the wall: two green mountains and a yellow sun. Underneath, in a careful hand: HOME.",
	"shack_stove": "A stove made from an oil drum. There is a pot on it with very little in the pot.",
}

var _sent_to_ledomat := false
var world: PhoenixWorld
var people: Dictionary = {}
var mother: StationStaff
var sister: StationStaff
var followers: Array[Node2D] = []
var ridge: Sprite2D
var flash: PhoenixHomecoming.GlitchFlash
var _blocked: Dictionary = {}
var _needle_tween: Tween

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

## True once Opto has gone to the school: the MC can look for a way into the ghetto.
func active() -> bool:
	return world.homecoming.active() and world.has_flag("opto_left")

## True from the offers in the great hall on: the checkpoint bridge is closed.
func checkpoint_closed() -> bool:
	return world.homecoming.active() and world.has_flag("offers_made")

func in_ghetto(at: Vector2) -> bool:
	return GHETTO_RECT.has_point(at)

func status() -> String:
	if not world.has_flag("checkpoint_turned"):
		return "Opto has gone to the new KinderYouth school, and the palace will not say where. At the back of the square the Lenovijans went quiet when the young man died; their ghetto is over the checkpoint bridge at the east end of the lower town."
	if not world.has_flag("ridge_raised"):
		return "The checkpoint is closed. A path runs south from the bridge along the west bank of the lava channel, behind the houses."
	if not world.has_flag("family_met"):
		var left: Array[String] = []
		for pair: Array in [["saw_wall", "the wall of names"], ["saw_soup", "the soup line"], ["saw_school", "the tent school"]]:
			if not world.has_flag(pair[0]):
				left.append(pair[1])
		var rest := "" if left.is_empty() else " Not seen yet: %s." % ", ".join(left)
		return "In the ghetto. The young man's family lives in the last shack at the far east end.%s" % rest
	if not world.has_flag("veki_left"):
		return "His little brother was taken to the KinderYouth school and the letters stopped. Ask Veki at the pad to take the Needle there."
	if GameState.defeated_persistent_enemies.has("ledomat_captain_caught"):
		return world.confrontation.status()
	return "Veki has taken the Needle to the old KinderYouth school on a \"test flight\". The story goes on with Donat, on Ledomat."

# ---------- the people and things ----------

func _ready() -> void:
	for id: String in PEOPLE:
		var row: Array = PEOPLE[id]
		var person := StationStaff.new()
		person.name = "Ghetto_" + id
		person.configure("phoenix:" + id, String(row[0]), PhoenixWorld.ART + String(row[1]) + ".png", world._walkable(row[2]))
		world.actors_root.add_child(person)
		person.service_requested.connect(func(_id: String, _title: String) -> void: world._tell(String(row[0]), world.next_line(id, row[3])))
		people[id] = person
	mother = _staff("family_mother", "Mother", "lenovijan_mother", world.marker("family_mother"))
	mother.service_requested.connect(func(_id: String, _title: String) -> void: talk_mother())
	sister = _staff("family_sister", "Sister", "lenovijan_sister", world.marker("family_sister"))
	sister.service_requested.connect(func(_id: String, _title: String) -> void: talk_sister())
	for k in FOLLOWERS:
		var kid := world._figure("GhettoKid%d" % k, "refugee_%d" % (2 + k * 3), FOLLOW_HOME + Vector2(k * 14, 0))
		kid.scale = Vector2(0.75, 0.75)
		followers.append(kid)
	ridge = Sprite2D.new()
	ridge.name = "Ridge"
	ridge.texture = load(PhoenixWorld.ART + "ridge.png") as Texture2D
	ridge.centered = false
	ridge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ridge.position = RIDGE_TOP_LEFT
	# On the ground: under anyone who walks over it.
	ridge.z_index = 100 + int(RIDGE_TOP_LEFT.y) - 8
	ridge.visible = false
	world.add_child(ridge)
	flash = PhoenixHomecoming.GlitchFlash.new()
	flash.name = "RidgeFlash"
	flash.spread = Vector2(22, 8)
	flash.z_index = 4001
	flash.visible = false
	world.add_child(flash)

func _staff(id: String, title: String, art: String, at: Vector2) -> StationStaff:
	var person := StationStaff.new()
	person.name = "Family_" + id
	person.configure("phoenix:" + id, title, PhoenixWorld.ART + art + ".png", at)
	world.actors_root.add_child(person)
	return person

## The person to look at while `speaker` talks, or null.
func focus(speaker: String) -> Node2D:
	match speaker:
		"Mother": return mother if mother.visible else null
		"Sister": return sister if sister.visible else null
	for id: String in PEOPLE:
		if PEOPLE[id][0] == speaker and (people[id] as Node2D).visible:
			return people[id]
	return null

## Puts everyone where the story has them, and closes or opens the bridge and
## the ridge; PhoenixWorld._sync_story calls it after PhoenixHomecoming.sync.
func sync() -> void:
	var on := active()
	for person: StationStaff in people.values():
		world._show(person, on)
	world._show(mother, on)
	world._show(sister, on)
	for kid in followers:
		kid.visible = on
	_set_blocked("phoenix_checkpoint", CHECKPOINT_CELLS, checkpoint_closed())
	# After Veki leaves the story goes to Donat on Ledomat. A save made on
	# Phoenix after she left, and before Ledomat's first save, goes there on load.
	if world.has_flag("veki_left") and not GameState.defeated_persistent_enemies.has("ledomat_arrived") and not _sent_to_ledomat:
		_sent_to_ledomat = true
		go_to_ledomat.call_deferred()
	var raised := world.has_flag("ridge_raised")
	_set_blocked("phoenix_ridge", RIDGE_CELLS, not raised)
	ridge.visible = raised
	ridge.modulate = Color.WHITE
	flash.visible = false
	var spot := world._spots.get("ridge_west") as PhoenixWorld.PhoenixSpot
	if spot != null:
		if raised:
			spot.text = "Look at the ridge"
		elif on and world.has_flag("checkpoint_turned"):
			spot.text = "Push the ground up across the lava"
		else:
			spot.text = "Look at the lava channel"
	if not on:
		return
	# Nobody is left in the ghetto with both ways out shut.
	if not raised and in_ghetto(world.player.global_position) and world._ui() != null and not world._ui().scene_playing():
		world.move_player(TURNED_BACK_TO)
	if world.has_flag("veki_left"):
		if _needle_tween == null or not _needle_tween.is_running():
			world.homecoming.needle.visible = false
		world._place(world.veki, "")

func _set_blocked(group: String, cells: Rect2i, on: bool) -> void:
	if on and not _blocked.has(group):
		var list: Array[Vector2i] = []
		for y in range(cells.position.y, cells.end.y):
			for x in range(cells.position.x, cells.end.x):
				list.append(Vector2i(x, y))
		world.tiled_loader.add_runtime_group(group, list)
		_blocked[group] = true
	elif not on and _blocked.has(group):
		world.tiled_loader.remove_runtime_group(group)
		_blocked.erase(group)

func _physics_process(delta: float) -> void:
	if not active() or world.player == null:
		return
	var ui := world._ui()
	var busy := ui != null and ui.scene_playing()
	var at := world.player.global_position
	if not busy and not world.has_flag("checkpoint_turned") and at.distance_to(CHECKPOINT_STOP) < CHECKPOINT_REACH:
		checkpoint_scene()
		return
	# The children keep FOLLOW_GAP behind the MC in the ghetto, and go home when the MC leaves it.
	for k in followers.size():
		var kid := followers[k]
		var target := at + Vector2(-18 + 36 * k, -FOLLOW_GAP) if in_ghetto(at) else FOLLOW_HOME + Vector2(k * 14, 0)
		var away := target - kid.global_position
		if away.length() > 6.0 and not busy:
			var step := world._walkable(kid.global_position + away.normalized() * minf(FOLLOW_SPEED * delta, away.length()))
			kid.global_position = step
			kid.z_index = 100 + int(step.y)
			(kid.get_child(0) as Sprite2D).flip_h = away.x < 0.0

# ---------- using places and talking ----------

## Handles PhoenixWorld._on_spot for the places of the ghetto chapter; false for the rest.
func use_spot(id: String) -> bool:
	match id:
		"shack_entrance":
			if not active():
				world._tell("", "The door is tied shut with wire. Nobody answers.")
				return true
			world.move_player(world.marker("shack_door_at"))
			if not world.has_flag("family_met"):
				shack_scene()
			return true
		"ridge_west", "ridge_east":
			if active() and world.has_flag("checkpoint_turned") and not world.has_flag("ridge_raised"):
				ridge_scene()
			elif world.has_flag("ridge_raised"):
				world._tell("", "The ridge you raised lies across the lava, black and still warm. Nobody on the city bank seems to have noticed it.")
			else:
				world._tell("", PhoenixWorld.LOOKS["lava_channel"])
			return true
		"wall_of_names", "tent_school", "soup_kitchen":
			var text: String = LOOKS.get(id, PhoenixWorld.LOOKS.get(id, ""))
			if active() and id == "wall_of_names":
				text += " Near the end, in fresh chalk, someone has started a new name and not finished it."
			if active() and id == "soup_kitchen":
				text = "The soup line goes quiet as you pass. The woman at the hatch holds the ladle still until you have gone by, and one man steps out of the queue rather than stand next to you."
			if active() and id == "tent_school":
				text += " The children stop reciting and look at you until the teacher claps her hands."
			if active():
				world.set_flag({"wall_of_names": "saw_wall", "tent_school": "saw_school", "soup_kitchen": "saw_soup"}[id])
			world._tell("", text)
			return true
		"shack_cot", "shack_drawing", "shack_stove":
			world._tell("", LOOKS[id])
			return true
	return false

func talk_checkpoint() -> bool:
	if not checkpoint_closed():
		return false
	world._tell("Soldier", world.next_line("checkpoint_closed", [
		"No entry. President's orders since the speech.",
		"Nobody in or out. Not even the President's guests.",
	]))
	return true

func talk_veki() -> bool:
	if not active():
		return false
	if world.has_flag("veki_left"):
		world._tell("", "The Lasta's hatch is shut. On it, in chalk: BACK SOON. DON'T TOUCH ANYTHING. V.")
		return true
	if world.has_flag("family_met") and world.has_flag("veki_offered"):
		veki_scene()
		return true
	return false

func talk_malko() -> bool:
	if not active() or not world.has_flag("veki_left"):
		return false
	world._tell("Malko", world.next_line("malko_veki_gone", [
		"A test flight, she said. She took enough water for a week. (He laughs.) Pilots!",
		"She'll be back. Nobody walks away from the Needle.",
	]))
	return true

func talk_mother() -> void:
	world._tell("Mother", world.next_line("mother", [
		"(She turns his cap over in her hands.) Two years. You'd think I'd have stopped counting.",
		"If you see my youngest, tell him his brother was looking for him. Tell him nothing else.",
	]))

func talk_sister() -> void:
	world._tell("Sister", world.next_line("sister", [
		"You've got a ship. Will you find him? He's got a gap here. (She shows you her front teeth.)",
		"The coat was my brother's. I'll give it back when he comes home.",
	]))

# ---------- the story ----------

## At the bridge's west end: the guards turn the MC back.
func checkpoint_scene() -> void:
	world.move_player(world._walkable(TURNED_BACK_TO))
	world._scene(world._lines([
		["", "The barrier is down at the far end of the bridge, and the soldiers at the checkpoint have their sabres out."],
		["Soldier", "No entry. President's orders since the speech."],
		["Soldier", "(Quieter.) After what one of them did, nobody goes over. Not even you. Go back to the upper town, it's nicer there."],
	]), func() -> void:
		world.set_flag("checkpoint_turned")
		world._sync_story()
		world.capture_player_position()
		GameState.save_game())

## At the crossing: the MC pushes the ground up into a ridge across the lava.
func ridge_scene() -> void:
	world.move_player(world._walkable(world.marker("ridge_west")))
	world._scene(world._lines([
		["", "The bank is empty here. Behind the houses nobody watches the lava; it watches itself."],
		["", "The MC kneels and pushes into the ground. Under the crust the rock glitches blue and yellow, and the bank humps up and keeps going, a ridge of basalt shouldering out across the channel."],
	]), func() -> void:
		flash.global_position = RIDGE_TOP_LEFT + Vector2(25, 10)
		flash.visible = true
		ridge.visible = true
		ridge.modulate = Color(1, 1, 1, 0)
		var tween := world.create_tween()
		tween.tween_property(ridge, "modulate", Color.WHITE, 0.8)
		world.shake_camera(0.6, 2.0)
		world._scene(world._lines([
			["", "The lava closes round its foot and goes dark. The ridge cools from red to black. It is just wide enough for one person at a time."],
		]), func() -> void:
			flash.visible = false
			world.set_flag("ridge_raised")
			# The MC never sees him: a man in a grey coat on the city bank who saw all of it.
			world.set_flag("police_saw_mc")
			world._sync_story()
			world.capture_player_position()
			GameState.save_game()))

## In the family's shack: the mother and the little sister.
func shack_scene() -> void:
	world._scene(world._lines([
		["", "One room. A stove made from an oil drum, a mattress for two, a table with two bowls. By the door a cot is made up tight, and the mother has his cap in her hands."],
		["Mother", "(She looks at the MC for a long time.) You're the one from the steps. They said the ground moved under him."],
		["MC", "I didn't know who he was."],
		["Mother", "No. Nobody asked who he was."],
		["Mother", "They took my youngest to the KinderYouth school two years ago. The letters stopped."],
		["MC", "(Quietly.) A friend of mine went to that school yesterday. In a carriage with a phoenix on the door."],
		["Mother", "Then you'll learn how often he writes."],
		["Mother", "One a week at first. Then one a month. Then a card with the President's face on it, and then nothing. His brother went to the palace every month to ask. This month he took a bow."],
		["Sister", "(She is about ten, in a coat so big the sleeves are rolled four times.) You've got a ship, haven't you? Can you find him?"],
		["Mother", "The last letter had the old school's stamp on it. If he's anywhere, he's there."],
		["MC", "I know someone who flies."],
	]), func() -> void:
		world.set_flag("family_met")
		world._sync_story()
		world.capture_player_position()
		GameState.save_game())

## On the pad: the MC asks Veki, and she takes the Needle up.
func veki_scene() -> void:
	world._scene(world._lines([
		["MC", "A boy from the ghetto was taken to the old KinderYouth school two years ago. His family hasn't heard from him since."],
		["Veki", "(She climbs out of the engine hatch, wiping her hands on her trousers.) And you want someone to go and look without asking Gregorio first."],
		["Veki", "Malko did say to break her in. A test flight. A long one."],
		["Malko", "(From the other side of the Needle.) Already? Bring her back in one piece!"],
		["MC", "Should someone go with you?"],
		["Veki", "Somebody has to stay with the Lasta. Today that's you. Don't touch my injectors."],
	]), func() -> void:
		world.set_flag("veki_left")
		world._place(world.veki, "")
		_needle_takes_off()
		world._scene(world._lines([
			["", "The Needle lifts off the pad on a thin blue flame, turns once over the city, and is gone into the ash."],
		]), func() -> void:
			world._sync_story()
			world.capture_player_position()
			GameState.save_game()))

## The step's end: the story goes to Donat, alone on Ledomat.
func go_to_ledomat() -> void:
	if not world.is_inside_tree():
		return
	world._scene(world._lines([
		["", "Far from Phoenix, on one of Breecia's ice planets, a fish freighter is coming in to land. Sitting on a crate of frozen cod in its hold is Donat."],
	]), func() -> void:
		world.story_travel_requested.emit("ledomat"))

func _needle_takes_off() -> void:
	var needle := world.homecoming.needle
	needle.visible = true
	_needle_tween = world.create_tween()
	_needle_tween.set_parallel(true)
	_needle_tween.tween_property(needle, "position:y", needle.position.y - NEEDLE_RISE, NEEDLE_SECONDS)
	_needle_tween.tween_property(needle, "modulate:a", 0.0, NEEDLE_SECONDS)
	_needle_tween.chain().tween_callback(func() -> void:
		needle.visible = false
		needle.position = PhoenixHomecoming.NEEDLE_TOP_LEFT
		needle.modulate = Color.WHITE)
