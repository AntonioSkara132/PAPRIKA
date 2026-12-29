class_name EscortFlight
extends Node2D

## The flight in the stolen Republic escort, after CruiserEscape. A child of DijkhavenWorld
## (`flight`); the map's area "escort" (tools/create_escort_interior_concept.py).
##
## 1. Boarding (CruiserEscape's ESCAPED_FLAG) opens this area: Donat puts Veki on the bunk, and
##    they check that everyone is all right (ABOARD_FLAG).
## 2. MC talks to the others, in any order: Opto about what he makes from his shield
##    (OPTO_FLAG), Donat about BugBeard, whom he is afraid of (DONAT_FLAG). If Opto stayed with
##    Sevina there is only Donat, who talks about him too.
## 3. Veki wakes up and takes the helm (VEKI_FLAG).
## 4. Talking to her at the helm: a call for help from HeeMob, who says her ship is damaged
##    (CALL_FLAG). She is a headhunter, and there is one thing she couldn't know: how many they
##    are. HeemobChapter goes on from here.
## Aboard they only walk and talk.

const ABOARD_FLAG := "escort_aboard"
const OPTO_FLAG := "escort_talk_opto"
const DONAT_FLAG := "escort_talk_donat"
const VEKI_FLAG := "escort_veki_awake"
const CALL_FLAG := "escort_heemob_call"

const ABOARD_LINES := [
	["", "Donat lays Veki on the bunk and pulls the blanket up to her chin."],
	["Donat", "There. Now the rest of you. Is everyone in one piece? Say so if you're not."],
	["You", "Sore wrists. A few bruises. I'm all right. You?"],
	["Donat", "Hungry. So I'm fine."],
]
const ABOARD_OPTO := [
	["Opto", "(He counts his fingers.) Ten. I'm good, Captain. What about Veki?"],
	["Donat", "She's breathing slow and even. The coil blew up right next to her. Let her sleep."],
]
const ABOARD_NO_OPTO := [
	["", "Nobody says anything about the empty stool."],
	["You", "And Veki?"],
	["Donat", "She's breathing slow and even. The coil blew up right next to her. Let her sleep."],
]
const ABOARD_END := [
	["You", "Donat. If you're here, who's flying?"],
	["Donat", "My belt. I tied the wheel. We go straight, and straight is away from them."],
]
const OPTO_LINES := [
	["You", "A key, a hammer, a bridge, a cage, a giant hand. Two days ago you had a bubble."],
	["Opto", "I know! I always thought a shield was a wall you stand behind. Then I had to fit one inside a lock, and it just... went where I wanted."],
	["You", "And the armour?"],
	["Opto", "The same shield, only I wear it. It stays on until somebody smashes it. But there's only so much of me to go round, Captain. Armour on, hammer out, and I've hardly enough left for a spoon."],
	["You", "What else can you make?"],
	["Opto", "I tried a chair just now. It had three legs. (He rubs his back.) For a moment."],
	["Opto", "Sevina knew my father's shield the second she saw mine. I wonder if he ever made anything but a wall. I wonder if anybody ever asked him to."],
	["You", "I'm asking you. Keep trying things."],
	["Opto", "Aye, Captain. A chair with four legs. Then the rest."],
]
const DONAT_LINES := [
	["You", "You've been quiet since we left the cruiser."],
	["Donat", "I'm never quiet. (He turns a card over, and turns it back.) ...All right. I heard him down in that hall, shouting my name. My hands haven't stopped since."],
	["You", "BugBeard."],
	["Donat", "You know what people say about him. I sailed with him. I was standing there."],
	["Donat", "There was a town once. Two streets and a well. They'd hidden their grain from him. He didn't even shout. He laughed, and out of that beard came the locusts. By evening there wasn't a door left, or a roof, or a leaf on a tree. He made them stand in the road and watch. Then he asked them again, nicely, where the grain was."],
	["Donat", "And there was a captain who drew his sword on him. The swarm went over the man like a blanket. When it lifted, there was the sword. And the buckles."],
	["You", "And that's when you left."],
	["Donat", "No. That's the part I don't tell. I stayed another year. I was too scared to go."],
	["You", "You're scared of him now."],
	["Donat", "Yes. (He says it to the table.) I've fought Istrators. I've fought a man who carries houses. I slept fine after. Him, I hear in my sleep."],
	["You", "Then he'll have to get past the rest of us first."],
	["Donat", "That's what I'm scared of."],
]
const DONAT_ABOUT_OPTO := [
	["Donat", "And the kid's back there with him. With her. You saw what he did. A key out of nothing. A hammer, a hand as big as a door."],
	["You", "He can look after himself."],
	["Donat", "He's twenty-one. Nobody that age can look after himself. I couldn't."],
]
const WAKE_LINES := [
	["", "The blanket on the bunk moves."],
	["Veki", "...Why does this engine sound wrong?"],
	["Donat", "Because it's a Republic one."],
	["Veki", "(She sits up too fast, and holds her head.) Why am I on a Republic ship? And why are you all looking at me like that?"],
	["You", "We stole it. You were in their sick bay. How do you feel?"],
	["Veki", "Like somebody landed on me. The coil. I remember the coil, and then a very bright light. (She looks round.) Is everyone here?"],
]
const WAKE_JACKET := [
	["Veki", "(Her hand goes to her jacket, to the lining under the arm.) Still here. Good."],
	["You", "Olgra's letter? Didn't they search you?"],
	["Veki", "They took my boots. Nobody looked in the lining. (She pats it.) Breecia's answer, for the Board. If they ask me for proof, this is it."],
]
const WAKE_OPTO := [
	["Opto", "Everyone. Donat carried you the whole way. He said you weigh less than his sword."],
	["Donat", "I said not to tell her that."],
]
const WAKE_NO_OPTO := [
	["You", "Opto stayed. So Sevina keeps her word about Skamp."],
	["Veki", "(She says nothing for a while.) Then we'd better live long enough to go and get him."],
]
const WAKE_END := [
	["Veki", "And who's flying?"],
	["Donat", "My belt."],
	["Veki", "(She is already on her feet.) Get out of my way."],
]
const CALL_LINES := [
	["Veki", "She flies like a wardrobe, but she flies. Here's your belt, Donat. Never do that again."],
	["", "The radio crackles. A woman's voice, thin and out of breath."],
	["HeeMob", "Hello? Hello! Anybody? My engine's gone and I'm losing air. Please. I'm all alone out here."],
	["Veki", "There, off the nose. One small ship. No lights, and smoke coming out of the back."],
	["Donat", "We're in a stolen warship with half the Republic looking for it. We don't stop."],
]
const CALL_OPTO := [["Opto", "She's losing air, Donat."], ["Donat", "I heard her."]]
const CALL_NO_OPTO := [["Veki", "She's losing air, Donat."], ["Donat", "I heard her."]]
const CALL_ANSWER := [
	["You", "(You pick up the radio.) We hear you. Who are you?"],
	["HeeMob", "Oh, thank you! Thank you! HeeMob's the name. I haul spare parts, would you believe it, and not one of them fits."],
]
const CALL_END := [
	["You", "Hold on. We're coming over."],
	["Donat", "(He puts his belt back on, and his sword with it.) A woman running out of air, and she makes jokes."],
	["", "Veki turns the escort towards the drifting ship."],
]
const LOOKS := {
	"escort_cards": ["Look at the cards", [["", "Somebody's card game, left in a hurry. One of the players had five aces."]]],
	"escort_greblo": ["Look at the figure", [["", "A cardboard Greblo, one of his doubles. The price tag is still on it. He paid too much."]]],
	"escort_engines": ["Look at the engines", [["", "Two small Republic engines. A brass plate says: DO NOT KICK. Under it are the marks of many boots."]]],
	"escort_rack": ["Look at the arms rack", [["", "Three spears and a sword, polished and never used."]]],
	"escort_washroom": ["Look behind the curtain", [["", "A bucket. The sign over it says: OFFICERS ONLY."]]],
	"escort_gun": ["Look at the gun", [["", "A chain-shot gun, for tearing the rigging off other ships. The chain is as thick as your arm."]]],
	"escort_map": ["Look at the star map", [["", "A star map with the fleet's route in red ink. It runs from Nizina to the Republican Base. You're flying the other way."]]],
	"escort_ramp": ["Look at the ramp", [["", "The ramp is shut tight. On the other side there is nothing at all."]]],
}

## The crew's food chest in the hold, between the arms rack and the crates. It can be emptied once.
const CHEST_FLAG := "escort_chest"
## A soldier's uniform under the food. Its own flag, so a chest emptied before it was added still gives it.
const UNIFORM_FLAG := "escort_uniform"
const UNIFORM := "republic_uniform"
const CHEST_ART := "res://assets/art/dijkhaven/escort_chest%s.png"
const CHEST_AT := Vector2(170, 80)
const CHEST_FOOD := {"rye_bread": 3, "smoked_fish": 2, "stew": 2, "berry_pie": 1}

var world: DijkhavenWorld
var stars: Stars
var chest: Node2D
var veki: Node2D
var _veki_bed: Node2D
var _busy := false

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "Flight"
	stars = Stars.new()
	stars.name = "Stars"
	stars.position = world.marker("escort_rect_origin")
	stars.area = world.marker("escort_rect_end") - stars.position
	stars.z_index = -15
	world.add_child(stars)
	_veki_bed = world.escape._figure(DijkhavenWorld.VEKI_ART, deck(Vector2(275, 68)), true)
	(_veki_bed.get_child(0) as Sprite2D).rotation = -PI / 2.0
	var blanket := ColorRect.new()
	blanket.color = Color("50619c")
	blanket.position = Vector2(-1, -7)
	blanket.size = Vector2(34, 13)
	_veki_bed.add_child(blanket)
	veki = world.escape._figure(DijkhavenWorld.VEKI_ART, at("helm"))
	world._spot("escort_veki", "Talk to Veki", "escort_veki_talk_at")
	for id: String in LOOKS:
		world._spot(id, String(LOOKS[id][0]), id + "_at")
		world.spots[id].priority = 2          # people stand next to these
	_place_chest()

func _place_chest() -> void:
	chest = world.escape._figure(CHEST_ART % "", deck(CHEST_AT))
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(22, 10)
	shape.shape = box
	shape.position.y = -4.0
	body.add_child(shape)
	chest.add_child(body)
	world._spot("escort_chest", "", "escort_rack_at")
	world.spots["escort_chest"].global_position = deck(CHEST_AT + Vector2(0, 8))
	world.spots["escort_chest"].priority = 2

func _show_chest(here: bool) -> void:
	var emptied := has(CHEST_FLAG)
	chest.visible = here
	chest.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
	(chest.get_child(0) as Sprite2D).texture = load(CHEST_ART % ("_open" if emptied else ""))
	world.spots["escort_chest"].visible = here
	world.spots["escort_chest"].text = "Look into the chest" if emptied and has(UNIFORM_FLAG) else "Open the chest"

func _open_chest() -> void:
	if has(CHEST_FLAG) and has(UNIFORM_FLAG):
		world._play([["", "Crumbs, and a note: WHOEVER ATE THE PIE, I WILL FIND YOU."]])
		return
	var lines: Array = []
	if not has(CHEST_FLAG):
		var found: Array[String] = []
		for item: String in CHEST_FOOD:
			GameState.add_item(item, CHEST_FOOD[item])
			found.append("%d × %s" % [CHEST_FOOD[item], GameData.item(item)["name"]])
		world.set_flag(CHEST_FLAG)
		lines = [["", "The crew's food chest. They left in too much of a hurry to take it along."], ["", "You found %s." % ", ".join(found)]]
	GameState.add_item(UNIFORM, 1)
	world.set_flag(UNIFORM_FLAG)
	lines.append(["", "At the bottom, folded under a cap: a Republic soldier's uniform. It is about your size. You can wear it from your pack."])
	_show_chest(true)
	world._save()
	GameAudio.play("click")
	world._play(lines)

func has(id: String) -> bool:
	return world.has_flag(id)

func aboard() -> bool:
	return world.area == "escort"

func with_opto() -> bool:
	return not world.escape.opto_joined()

## A point of the deck as the tool draws it (create_escort_interior_concept.PAD round it).
func deck(local: Vector2) -> Vector2:
	return world.marker("escort_rect_origin") + Vector2(80, 68) + local

func at(id: String) -> Vector2:
	return world.marker("escort_%s_at" % id)

func status_text() -> String:
	if has(CALL_FLAG):
		return world.heemob.status_text()
	if has(VEKI_FLAG):
		return "Veki has the helm. Talk to her in the cockpit."
	if with_opto() and not has(OPTO_FLAG):
		return "Away from the cruiser. See how Opto is doing." if has(DONAT_FLAG) else "Away from the cruiser. See how Opto and Donat are doing."
	return "Away from the cruiser. See how Donat is doing."

func _step(flag: String) -> void:
	world.set_flag(flag)
	sync()
	world._save()
	GameState.notify(status_text())

# ---------- who is where ----------

func reset() -> void:
	_busy = false
	sync()
	if aboard():
		_take_places()

## After CruiserEscape.sync, for each area.
func sync() -> void:
	var here := aboard()
	stars.visible = here
	stars.set_process(here)
	_veki_bed.visible = here and not has(VEKI_FLAG)
	veki.visible = here and has(VEKI_FLAG)
	veki.position = at("helm")
	world.spots["escort_veki"].visible = here and has(VEKI_FLAG)
	for id: String in LOOKS:
		world.spots[id].visible = here
	_show_chest(here)
	if not here:
		return
	var opto := world.party_opto
	opto.visible = with_opto()
	opto.process_mode = Node.PROCESS_MODE_INHERIT if with_opto() else Node.PROCESS_MODE_DISABLED
	world.party.player_playable = true
	world.party.select(0)
	for body: RaidSoldier in [world.party_donat, opto]:
		world.party.set_playable(body, false)
		world.party.set_takes_orders(body, false)

## Donat at the table by Veki's bunk, Opto in the hold.
func _take_places() -> void:
	for pair: Array in [[world.party_donat, "donat"], [world.party_opto, "opto"]]:
		var body: RaidSoldier = pair[0]
		if body.down:
			body.revive(body.max_health)
		var spot := world._walkable(at(String(pair[1])))
		body.place(spot)
		body.hold_at(spot, "hold")

func enter() -> void:
	_busy = true
	world.brig._cut(func() -> void:
		world.enter("escort", "escort_mc_at")
		_take_places()
		world._save(), arrive)

func arrive() -> void:
	_busy = false
	if not aboard():
		return
	if not has(ABOARD_FLAG):
		var lines: Array = ABOARD_LINES + (ABOARD_OPTO if with_opto() else ABOARD_NO_OPTO) + ABOARD_END
		world._play(lines, func() -> void: _step(ABOARD_FLAG))
	elif _everyone_heard() and not has(VEKI_FLAG):
		_wake()
	elif has(CALL_FLAG):
		world.heemob.arrive()

func _everyone_heard() -> bool:
	return has(DONAT_FLAG) and (has(OPTO_FLAG) or not with_opto())

# ---------- the talks ----------

## True when it was the flight's to answer.
func companion_talk(id: String) -> bool:
	if not aboard():
		return false
	if _busy or world._scene_on:
		return true
	if not has(ABOARD_FLAG):
		arrive()
	elif id == "opto":
		if not has(OPTO_FLAG):
			world._play(OPTO_LINES, _heard.bind(OPTO_FLAG))
		else:
			world._play([["Opto", "(He is holding a small, glowing chair.) Four legs! Don't sit on it."]])
	elif not has(DONAT_FLAG):
		world._play(DONAT_LINES + ([] if with_opto() else DONAT_ABOUT_OPTO), _heard.bind(DONAT_FLAG))
	else:
		world._play([["Donat", "Don't tell the others. About my hands."]])
	return true

func _heard(flag: String) -> void:
	world.set_flag(flag)
	if _everyone_heard():
		sync()
		world._save()
		_wake.call_deferred()
	else:
		_step(flag)

func _wake() -> void:
	var lines: Array = WAKE_LINES.duplicate(true)
	lines[3].append(_sit_up)
	lines.append_array(WAKE_OPTO if with_opto() else WAKE_NO_OPTO)
	lines.append_array(WAKE_JACKET)
	lines.append_array(WAKE_END)
	world._play(lines, _to_helm)

func _sit_up() -> void:
	_veki_bed.hide()
	veki.position = deck(Vector2(268, 98))
	veki.z_index = 100 + int(veki.position.y)
	veki.show()

## She walks through the cabin's door to the cockpit.
func _to_helm() -> void:
	_busy = true
	world._scene_on = true
	if not veki.visible:
		_sit_up()
	var tween := veki.create_tween()
	for point: Vector2 in [deck(Vector2(359, 98)), deck(Vector2(388, 112)), at("helm")]:
		tween.tween_property(veki, "position", point, 0.7)
	tween.tween_callback(func() -> void:
		veki.z_index = 100 + int(veki.position.y)
		_busy = false
		world._scene_on = false
		_step(VEKI_FLAG))

func use_spot(id: String) -> bool:
	if id == "escort_chest":
		_open_chest()
		return true
	if LOOKS.has(id):
		world._play(LOOKS[id][1])
		return true
	if id != "escort_veki":
		return false
	if not has(CALL_FLAG):
		var count := "four" if with_opto() else "three"
		var lines: Array = CALL_LINES + (CALL_OPTO if with_opto() else CALL_NO_OPTO) + CALL_ANSWER
		lines.append(["HeeMob", "Bring your tools. All %s of you, if you can. It's a big engine." % count])
		world._play(lines + CALL_END, func() -> void:
			_step(CALL_FLAG)
			world.heemob.arrive.call_deferred())
	return true

## Who speaks for a name aboard; null: the world's own answer.
func speaker(who: String) -> Node2D:
	if who == "Veki":
		return veki if veki.visible else _veki_bed
	return world.player if who == "HeeMob" else null

## The stars go by outside, from the nose to the engines, the near ones faster.
class Stars extends Node2D:
	const COUNT := 70
	var area := Vector2(640, 360)
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		for i in COUNT:
			var depth := 1 + i % 3
			var x := fposmod(float(i * 197 % 997) / 997.0 * area.x - _time * 22.0 * depth * depth, area.x)
			var y := float(i * 389 % 991) / 991.0 * area.y
			draw_rect(Rect2(Vector2(x, y).round(), Vector2(depth * 2 - 1, 1)), Color(0.86, 0.88, 1.0, 0.25 + 0.2 * depth))
