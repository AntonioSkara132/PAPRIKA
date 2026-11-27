class_name PhoenixHomecoming
extends Node

## Phoenix after Krpa, steps 1-3 of the chapter order the user approved on
## 2026-11-25 (concept sheets: tools/create_phoenix_victory_concept.py).
## Each step is a flag with PhoenixWorld.FLAG_PREFIX:
##  1. "kids_home": the Lasta lands with the children from Krpa; Malko meets
##     them on the pad and leads them up the avenue (homecoming_scene).
##  2. "speech_done": the party and the children stand on the palace steps,
##     the square is full and Gregorio speaks from the balcony. A young
##     Lenovijan in the crowd draws a bow on him; the MC drops the ground under
##     the young man's feet as he lets go, the arrow goes wide into a banner,
##     and the guards cut him down with their sabres. Gregorio blames the
##     Lenovijans, the crowd cheers, and the refugees at the back go quiet
##     (speech_scene).
##  3. "offers_made": in the great hall Gregorio offers Opto a home and work,
##     and offers to teach the MC how Breecia has held out against the
##     Republic; Malko has something for Veki (offers_scene).
##     "veki_offered": on the pad Malko offers Veki the Needle, a courier
##     ship, with a crew and a salary if she flies for Breecia. She climbs
##     into the engines and gives no answer (needle_scene).
## Krpa is over when TransferStationWorld has set "krpa_escaped".

const KRPA_DONE := "krpa_escaped"
const KRPA_CHILDREN := 24
## The children on the steps: one picture each for the first STEP_KIDS saved.
const STEP_KIDS := 8
## Where the party, the children, the crowd and the young Lenovijan stand
## during the speech.
const STEPS_PARTY := Vector2(868, 356)
const STEPS_KIDS := Vector2(920, 352)
## Where the children stand on the pad, below the Lasta's ramp, before the parade.
const PAD_KIDS := Vector2(150, 1176)
## How far the people next to the young man step back when he falls.
const STEP_BACK := 9.0
const CROWD_ROWS := [392, 404, 416, 428]
const CROWD_X := Vector2(772, 1028)
const STUDENT_AT := Vector2(958, 416)
## Where the arrow sticks, measured from the "balcony_gregorio" marker: in the
## banner on the far side of the balcony from the archer, so the shaft shows
## at a slant instead of lying along the banner.
const ARROW_HIT := Vector2(-50, -4)
const ARROW_LENGTH := 12.0
## The Needle on the pad south-west of the Lasta's circle, Malko beside it,
## and Veki at its engines once it is offered.
const NEEDLE_TOP_LEFT := Vector2(60, 1196)
const NEEDLE_SCALE := 0.75
const NEEDLE_MALKO := Vector2(196, 1232)
const NEEDLE_VEKI := Vector2(64, 1252)
## The camera sits a little below the party, so the balcony, the steps and the
## crowd are all above the dialogue box.
const SPEECH_LOOK := Vector2(0, 28)
## No one stands on the eternal flame.
const FLAME_CLEAR := 14.0

var world: PhoenixWorld
var kids: Array[Node2D] = []
var square_crowd: Array[Node2D] = []
var student: Node2D
var needle: Sprite2D
var arrow: Line2D
var flash: GlitchFlash

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

## True from the return from Krpa on.
func active() -> bool:
	return GameState.defeated_persistent_enemies.has(KRPA_DONE)

func saved_children() -> int:
	var lost := 0
	for i in KRPA_CHILDREN:
		if GameState.defeated_persistent_enemies.has("krpa_lost_%d" % i):
			lost += 1
	return KRPA_CHILDREN - lost

func speech_on() -> bool:
	return active() and world.has_flag("kids_home") and not world.has_flag("speech_done")

func status() -> String:
	if not world.has_flag("kids_home"):
		return "Home from Krpa with %d children. Malko is waiting on the pad." % saved_children()
	if not world.has_flag("speech_done"):
		return "On the palace steps with the children. Gregorio is speaking."
	if not world.has_flag("offers_made"):
		return "Gregorio wants to thank you in the great hall."
	if not world.has_flag("veki_offered"):
		return "Malko is waiting by the spaceport with something for Veki."
	return world.opto_leaves.status()

# ---------- the people and things ----------

func _ready() -> void:
	for i in STEP_KIDS:
		kids.append(_figure("HomeKid%d" % i, "res://assets/art/krpa/kid_%d.png" % i, STEPS_KIDS))
	var index := 0
	for row in CROWD_ROWS.size():
		var x: float = CROWD_X.x + row * 5.0
		while x <= CROWD_X.y:
			var at := Vector2(x, CROWD_ROWS[row])
			if at.distance_to(STUDENT_AT) > 9.0 and absf(x - world.marker("eternal_flame").x) > FLAME_CLEAR:
				var art := "refugee_%d" % (index % 6) if absf(x - STUDENT_AT.x) < 50.0 and index % 3 != 0 else "citizen_%d" % (index % 8)
				var person := _figure("SquareCrowd%02d" % index, PhoenixWorld.ART + art + ".png", at)
				(person.get_child(0) as Sprite2D).flip_h = index % 2 == 1
				square_crowd.append(person)
			index += 1
			x += 15.0
	student = _figure("Student", PhoenixWorld.ART + "student.png", STUDENT_AT)
	needle = Sprite2D.new()
	needle.name = "Needle"
	needle.texture = load(PhoenixWorld.ART + "needle.png") as Texture2D
	needle.centered = false
	needle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	needle.scale = Vector2(NEEDLE_SCALE, NEEDLE_SCALE)
	needle.position = NEEDLE_TOP_LEFT
	needle.z_index = 100 + int(NEEDLE_TOP_LEFT.y + needle.texture.get_height() * NEEDLE_SCALE)
	needle.visible = false
	world.add_child(needle)
	arrow = Line2D.new()
	arrow.name = "Arrow"
	arrow.width = 1.5
	# White fletching at the tail, a pale wooden shaft.
	arrow.gradient = Gradient.new()
	arrow.gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.31, 1.0])
	arrow.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.86, 0.72, 0.48), Color(0.86, 0.72, 0.48)])
	arrow.z_index = 4000
	arrow.visible = false
	world.add_child(arrow)
	flash = GlitchFlash.new()
	flash.name = "GlitchFlash"
	flash.z_index = 4001
	flash.visible = false
	world.add_child(flash)

## A picture of a person with their feet at `at`, hidden until sync shows it.
func _figure(id: String, texture: String, at: Vector2) -> Node2D:
	var person := Node2D.new()
	person.name = id
	person.global_position = at
	person.z_index = 100 + int(at.y)
	var sprite := Sprite2D.new()
	sprite.texture = load(texture) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
	person.add_child(sprite)
	person.visible = false
	world.actors_root.add_child(person)
	return person

## Puts everyone where the story has them; PhoenixWorld._sync_story calls it last.
func sync() -> void:
	var on := active()
	var speech := speech_on()
	var landing := on and not world.has_flag("kids_home")
	var shown := mini(saved_children(), STEP_KIDS)
	for i in kids.size():
		kids[i].visible = (speech or landing) and i < shown
		kids[i].global_position = (PAD_KIDS if landing else STEPS_KIDS) + Vector2((i % 4) * 14 + (i / 4) * 7, (i / 4) * 10)
		kids[i].z_index = 100 + int(kids[i].global_position.y)
	for person: Node2D in square_crowd:
		person.visible = speech
		person.global_position = person.get_meta("home", person.global_position)
		person.set_meta("home", person.global_position)
	student.visible = speech
	student.rotation = 0.0
	student.global_position = STUDENT_AT
	arrow.visible = false
	flash.visible = false
	for guard: StationStaff in world.guards:
		if guard.has_meta("post"):
			guard.global_position = guard.get_meta("post")
			guard.z_index = 100 + int(guard.global_position.y)
			guard.remove_meta("post")
	needle.visible = on and world.has_flag("offers_made")
	if not on:
		return
	if landing:
		world._place(world.malko, "malko_post")
		for soldier: StationStaff in world.honour_guard:
			world._show(soldier, true)
	if speech:
		world.balcony_gregorio.visible = true
		world._place(world.gregorio, "")
	if world.has_flag("speech_done") and not world.has_flag("offers_made"):
		world._place(world.gregorio, "hall_gregorio")
		world._place(world.malko, "hall_malko")
	elif world.has_flag("offers_made"):
		world._place(world.gregorio, "upper_gregorio")
		world.malko.visible = true
		world.malko.global_position = world._walkable(NEEDLE_MALKO)
		world.malko.z_index = 100 + int(world.malko.global_position.y)
	if world.has_flag("veki_offered"):
		world.veki.global_position = world._walkable(NEEDLE_VEKI)
		world.veki.z_index = 100 + int(world.veki.global_position.y)

## Plays the step a load lands in.
func resume() -> void:
	var ui := world._ui()
	if not active() or (ui != null and ui.scene_playing()):
		return
	if not world.has_flag("kids_home"):
		homecoming_scene()
	elif not world.has_flag("speech_done"):
		speech_scene()
	elif not world.has_flag("offers_made"):
		offers_scene()

# ---------- talking ----------

func talk_veki() -> bool:
	if not active():
		return false
	if world.has_flag("offers_made") and not world.has_flag("veki_offered"):
		needle_scene()
	elif world.has_flag("veki_offered"):
		world._tell("Veki", world.next_line("veki_needle", [
			"(From inside the engine hatch.) Don't touch anything. I've got the injectors in order of how much I like them.",
			"She's faster than the Lasta. Don't tell the Lasta.",
			"I haven't said yes. I haven't said no. I've said 'pass me the spanner'.",
		]))
	else:
		world._tell("Veki", "I'm staying with the Lasta. Go on, they want you up there.")
	return true

func talk_malko() -> bool:
	if not active():
		return false
	if world.ghetto.talk_malko():
		return true
	if not world.has_flag("kids_home"):
		homecoming_scene()
	elif not world.has_flag("offers_made"):
		world._tell("Malko", "The President is waiting. After this morning, he won't want to wait long.")
	elif not world.has_flag("veki_offered"):
		needle_scene()
	else:
		world._tell("Malko", world.next_line("malko_needle", [
			"Look at her. She hasn't come out of that hatch since I showed her.",
			"Take your time. The Needle isn't going anywhere without a pilot.",
		]))
	return true

func talk_gregorio() -> bool:
	if not active() or not world.has_flag("speech_done"):
		return false
	if not world.has_flag("offers_made"):
		offers_scene()
		return true
	world._tell("Gregorio", world.next_line("gregorio_home", [
		"Twenty years we have stood against the Republic. Sit with me some evening and I'll tell you how.",
		"You were quicker than my guard this morning. I don't forget that.",
		"Opto should take the house. A boy with a shield like that needs walls around him.",
	]))
	return true

func talk_opto() -> bool:
	if not active() or not world.has_flag("offers_made"):
		return false
	world._tell("Opto", world.next_line("opto_home", [
		"A house. With a door. I keep saying it to myself.",
		"Do you think I should take it? You'd tell me if it was stupid.",
		"That man this morning. Nobody said his name. Not once.",
	]))
	return true

func talk_olgra() -> bool:
	if not active() or not world.has_flag("speech_done"):
		return false
	world._tell("Olgra", world.next_line("olgra_home", [
		"Spoken words, not thoughts. Today I heard a lot of them.",
		"(She looks towards the lava field and does not answer.)",
	]))
	return true

# ---------- the story ----------

## The Lasta lands with the children; Malko takes everyone up the avenue.
func homecoming_scene() -> void:
	world._look_back()
	world.move_player(world._walkable(world.marker("veki_post") + Vector2(40, 30)))
	var saved := saved_children()
	world._scene(world._lines([
		["", "The Lasta comes down through the ash onto the same pad as before. This time the honour guard is waiting before the engines stop."],
		["Malko", "%d! All %d of them, alive! The whole city knows already. Come, come. The President wants them on the palace steps, and you with them." % [saved, saved]],
		["Olgra", "(She counts the children down the ramp under her breath, touching each shoulder as it passes.)"],
		["Opto", "They've never had a parade. Neither had I, before this place."],
		["Veki", "I'll stay with the Lasta. Somebody has to, and it's never anyone else."],
		["", "Malko leads them up the Grand Avenue. The crowd is bigger than the first time, and this time it is cheering for the children."],
	]), func() -> void:
		world.set_flag("kids_home")
		world.drop_olgra()
		world._sync_story()
		world.capture_player_position()
		GameState.save_game()
		speech_scene())

## The speech on the palace steps and the arrow from the crowd.
func speech_scene() -> void:
	world.move_player(world._walkable(STEPS_PARTY))
	world._sync_story()
	world._look_to(SPEECH_LOOK)
	var saved := saved_children()
	world._scene(world._lines([
		["", "The children stand on the palace steps in two rows, in borrowed coats. The square below is full to the walls."],
		["Gregorio", "People of Phoenix! Julius stole our children and sold them like goods. When he fell, the Sokoli tried to sell them again, to the Republic."],
		["Gregorio", "These friends of Breecia brought them home. %d children! From today the Lastans are friends of Breecia, and Breecia does not forget its friends." % saved],
		["", "The square roars. Opto waves, not sure if he should. Olgra does not."],
		["", "A young man in a faded green jacket pushes to the front of the crowd. A scarf hides his face. He pulls a short bow from under his coat and sets an arrow to the string."],
		["Young man", "For Lenovija!"],
	]), func() -> void:
		_shot()
		world._scene(world._lines([
			["", "The MC moves before thinking and pushes into the ground of the square. The paving under the young man glitches blue and yellow and drops a hand's width just as he lets go."],
			["", "He stumbles. The arrow goes wide and thuds into the red and white banner a step from Gregorio."],
			["", "Two guards reach the young man before he is up. Their sabres come down twice. He lies still among the people who were standing next to him."],
		]), func() -> void:
			_student_falls()
			world._scene(world._lines([
				["Gregorio", "(He hasn't moved.) You see what the Lenovijans are. We give them bread and a roof, and this is how they thank us. This is why Breecia must stay strong!"],
				["Gregorio", "And you, my friend. You have saved my life. Breecia owes you twice now."],
				["", "The crowd cheers louder than before. At the back of the square a few people in faded green stop cheering. They look at the body, and slip away towards the lava field."],
				["Olgra", "(She looks at the ground until the cheering stops.)"],
				["MC", "Who was he?"],
				["Malko", "Nobody. A Lenovijan. Come inside. The President wants to thank you properly."],
			]), func() -> void:
				world.set_flag("speech_done")
				world._look_back()
				world.move_player(world.marker("hall_party"))
				world._sync_story()
				world.capture_player_position()
				GameState.save_game()
				offers_scene())))

## The MC's glitch in the paving under the young man, who drops a little as
## he lets go, and the arrow in the banner beside Gregorio.
func _shot() -> void:
	flash.global_position = STUDENT_AT
	flash.spread = Vector2(10, 3)
	flash.visible = true
	flash.time = 0.0
	student.global_position = STUDENT_AT + Vector2(0, 2)
	student.rotation = -0.2
	var from := STUDENT_AT + Vector2(6, -14)
	var hit := world.marker("balcony_gregorio") + ARROW_HIT
	var along := (hit - from).normalized()
	arrow.points = PackedVector2Array([hit - along * ARROW_LENGTH, hit])
	arrow.visible = true

## The guards walk to the young man and he falls.
func _student_falls() -> void:
	flash.visible = false
	student.rotation = PI / 2.0
	student.global_position = STUDENT_AT + Vector2(-8, -4)
	# The people round him step back and leave him lying in a gap.
	for person: Node2D in square_crowd:
		var away := person.global_position - STUDENT_AT
		if away.length() < 24.0:
			person.global_position += away.normalized() * STEP_BACK
	var near: Array = world.guards.filter(func(g: StationStaff) -> bool: return g.global_position.distance_to(STUDENT_AT) < 80.0)
	for k in mini(near.size(), 2):
		var guard := near[k] as StationStaff
		guard.set_meta("post", guard.global_position)
		guard.global_position = STUDENT_AT + Vector2(-14 + 28 * k, -10)
		guard.z_index = 100 + int(guard.global_position.y)

## In the great hall: a home for Opto and lessons for the MC.
func offers_scene() -> void:
	world.move_player(world.marker("hall_party"))
	world._sync_story()
	world._scene(world._lines([
		["Gregorio", "Come in, come in. After this morning you may stand anywhere you like in this hall."],
		["Gregorio", "Opto. You held a dome together with your shield, I hear. Sevina saw it too, so the Republic knows your face now."],
		["Gregorio", "You have no home to go back to. Take one here. A house in the upper town, work in the arena, a Breecian name on your papers. Nobody will hand you over to anyone."],
		["Opto", "A house? (He looks at the MC.) I haven't had a door with a key since Skamp."],
		["Gregorio", "Think about it. Malko will show you the place when you're ready."],
		["Gregorio", "And you. For twenty years a small country has stood against the Republic, and everyone said it couldn't be done. Come to me in the council room, and I'll teach you how."],
		["Gregorio", "You'll need it. One day the Republic will come for you too."],
		["Malko", "And your pilot! I have something for her at the spaceport. Send her my way, or I'll find her myself."],
	]), func() -> void:
		world.set_flag("offers_made")
		world._sync_story()
		world.capture_player_position()
		GameState.save_game())

## On the pad: Malko offers Veki the Needle.
func needle_scene() -> void:
	world._scene(world._lines([
		["", "On the pad beside the Lasta stands a long black courier ship with a red band and a white cockpit fin. Veki has been walking round it for an hour."],
		["Malko", "The Needle. The fastest courier in Breecia. We use her for orders and for diplomats."],
		["Malko", "She's yours, Veki, with a crew and a salary, if you fly for us. Breecia needs pilots like you."],
		["Veki", "(She is already halfway into the engine hatch.) Who tuned these injectors? They're beautiful. Whoever fitted the coupling should be made to fly with it, though."],
		["Malko", "Is that a yes?"],
		["Veki", "It's a 'go away, I'm busy'."],
		["Malko", "(He laughs.) Keep her as long as you like. Fly her, break her in. Give me your answer when you're ready."],
	]), func() -> void:
		world.set_flag("veki_offered")
		world._sync_story()
		world.capture_player_position()
		GameState.save_game()
		# The next morning Gregorio has news for Opto (PhoenixOptoLeaves).
		world.opto_leaves.announce_scene())

## The MC's glitch in the ground: blue and yellow squares that flicker within
## `spread` of its middle.
class GlitchFlash extends Node2D:
	const BLUE := Color(0.31, 0.51, 0.81)
	const YELLOW := Color(0.98, 0.84, 0.24)
	var time := 0.0
	var spread := Vector2(7, 7)

	func _process(delta: float) -> void:
		if visible:
			time += delta
			queue_redraw()

	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = int(time * 12.0)
		for i in 14:
			var at := Vector2(r.randf_range(-spread.x, spread.x), r.randf_range(-spread.y, spread.y))
			var size := r.randf_range(1.0, 3.0)
			draw_rect(Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)), YELLOW if i % 4 == 0 else BLUE)
