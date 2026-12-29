class_name PhoenixCouncil
extends Node

## Phoenix the morning after Gregorio's death: the council (concept sheet
## tools/create_phoenix_council_concept.py, approved by the user on
## 2026-12-13) and the city after it. Each step is a flag with
## PhoenixWorld.FLAG_PREFIX:
##  - "summit_done" (KySummit): the council is on. The grand stairs in the
##    great hall lead up to the council chamber from now on, not to the old
##    upper room. The ministers, the KUD and the two officials sit at the
##    table; Olgra stands at its head beside Gregorio's empty chair, and Donat
##    and Opto take their places at the foot. Everyone has a line or two of
##    their fear. Sitting at the player's place starts the council
##    (council_scene).
##  - "council_morning": the party has woken in the palace (morning_scene).
##  - "council_done": the council and the city scene (city_scene) have
##    played. That night Bojko leaves Phoenix with Gregorio's Istrator armour
##    from its stand, so from now on the stand in the chamber is empty.
##  - "war_news": the next morning in the chamber (news_scene): Bojko is gone
##    and nobody knows where, until his letter pinned to the empty armour
##    stand calls them to Kalafat, the shipyard where the flagship lies; every
##    yard is answering Zuckrov's call except Kalafat; a messenger brings word
##    that the Second Fleet has left Papus; Olgra, Malko and the Lastans set
##    out for Kalafat (KalafatWorld).
##  - "kalafat_flight": the party has boarded the Lasta for Kalafat and is in
##    her control room (LastaFlightWorld). A save made aboard is a Phoenix
##    save with this flag, and Main opens it in the control room, never in
##    Phoenix (Main.world_area).
##  - "icevanillas_beaten": on the first flight to Kalafat the IceVanillas
##    attack the Lasta (IceVanillasBattle, opened from LastaFlightWorld). Once
##    they are beaten the Lasta flies straight to Kalafat. A save already on
##    Kalafat ("kalafat_arrived") never gets the battle.
## Once Bojko has sent the fleet to Phoenix (Kalafat's "fleet_launched"),
## PhoenixFleetHome takes over: its status comes first, and the Lasta's door
## no longer flies to Kalafat.
## The council: Štipki says what everyone fears, the ministers talk of an
## envoy and of flight, Bojko blames the Lastans, the Interior minister
## offers to hand them over, Olgra brings in Zuckrov from Gregorio's prison,
## Olgra speaks, and they stand up one by one, Malko first and Bojko last.

const ART := PhoenixWorld.ART
## The people at the table: id -> [name, sprite, lines before the meeting].
## Each sits at "cn_seat_<id>".
const PEOPLE := {
	"malko": ["Malko", "malko", [
		"(He keeps his eyes on the table.) I'd do it again. I'd do it again, and I'll still dream about it.",
		"Bojko hasn't looked at me since the mountain. He'll come round, or he won't.",
	]],
	"stipki": ["Štipki", "stipki", [
		"Do you know the one about the President who walked into a volcano? No? Neither does anyone. Too soon.",
		"(Quietly.) I keep waiting for him to come up those stairs and tell us all what to do.",
	]],
	"bojko": ["Bojko", "bojko", [
		"(He does not look at you.) Sit down and keep your mouth shut, foreigner. Today you're a guest.",
		"Twenty years he kept them off us. Twenty years. And you broke it in one night.",
	]],
	"guard_head": ["Head of the palace guard", "council_guard_head", [
		"Half my guard didn't come in this morning. I counted twice.",
		"The ones who stayed ask me who they guard now. I tell them the building.",
	]],
	"general": ["General", "general", [
		"(The dog lies under the table by the empty chair, his head on his paws. He whines once, very quietly.)",
		"(General lifts his head when anyone comes up the stairs, and puts it down again.)",
	]],
	"interior": ["Interior minister", "minister_interior", [
		"(He squares a stack of papers.) I've drafted a letter. In case. Someone has to think ahead.",
		"Sentiment is for funerals, young man. This is a government.",
	]],
	"treasury": ["Treasury minister", "minister_treasury", [
		"The treasury is packed. Packed, I said, not gone. There's a difference.",
		"There's a ship at the harbour that can reach Engineeria. I mention it only as a fact.",
	]],
	"harbour_head": ["Head of the harbour", "council_harbour_head", [
		"The docks are full of people with bundles, all wanting a berth off-world. I've no berths to give.",
		"Three ships left last night without clearance. I let them go. What was I going to do, shoot them?",
	]],
}
## Who stands up after Olgra's speech, in order: Malko first, Bojko last.
const STAND_ORDER := ["malko", "stipki", "guard_head", "harbour_head", "treasury", "interior", "general", "bojko"]
## Zuckrov's way from the stairs to the map, round the south side of the table.
const ZUCKROV_SECONDS := 2.4
## The city scene: the figures round the player on the trade square, as offsets.
const CITY_AT := Vector2(900, 792)
const CITY := [
	["citizen_1", Vector2(-40, -8)], ["citizen_3", Vector2(-24, 10)], ["refugee_2", Vector2(30, -12)],
	["citizen_5", Vector2(48, 6)], ["refugee_4", Vector2(-56, 14)], ["council_old_man", Vector2(18, 24)],
]

var world: PhoenixWorld
var people: Dictionary = {}
var zuckrov: StationStaff
var city: Array[Node2D] = []
## The armour niche with the stand empty, over the room's drawing of the armour.
var empty_stand: Sprite2D
var messenger: StationStaff
## Who is at the table on the morning of the news: everyone but Bojko.
const NEWS_PEOPLE := ["malko", "stipki", "guard_head", "general", "interior", "treasury", "harbour_head"]
var _news_on := false
var _scene_on := false
## True once resume_flight has asked for the Lasta's control room.
var _flight_resumed := false

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

func _ready() -> void:
	for id: String in PEOPLE:
		var row: Array = PEOPLE[id]
		var person := StationStaff.new()
		person.name = "Council_" + id
		person.configure("phoenix:council_" + id, String(row[0]), ART + String(row[1]) + ".png", world.marker("cn_seat_" + id))
		world.actors_root.add_child(person)
		person.service_requested.connect(func(_id: String, _title: String) -> void: talk(id))
		people[id] = person
	zuckrov = StationStaff.new()
	zuckrov.name = "Council_zuckrov"
	zuckrov.configure("phoenix:council_zuckrov", "Zuckrov", ART + "council_zuckrov.png", world.marker("cn_zuckrov"))
	world.actors_root.add_child(zuckrov)
	zuckrov.service_requested.connect(func(_id: String, _title: String) -> void:
		world._tell("Zuckrov", "(He does not look away from the map.) Not now. Count ships with me, or let me count."))
	for row: Array in CITY:
		city.append(world._figure("City_" + String(row[0]), String(row[0]), CITY_AT + (row[1] as Vector2)))
	empty_stand = Sprite2D.new()
	empty_stand.name = "CouncilEmptyStand"
	empty_stand.texture = load(ART + "council_empty_stand.png") as Texture2D
	empty_stand.centered = false
	empty_stand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The stand's top-left corner is 11 px left of and 36 px above the "cn_armour" point.
	empty_stand.position = world.marker("cn_armour") + Vector2(-11, -36)
	empty_stand.z_index = 100 + int(world.marker("cn_armour").y) - 4
	empty_stand.visible = false
	world.actors_root.add_child(empty_stand)
	messenger = StationStaff.new()
	messenger.name = "Council_messenger"
	messenger.configure("phoenix:council_messenger", "Messenger", ART + "courier.png", world.marker("cn_stairs_at"))
	world.actors_root.add_child(messenger)

# ---------- the state ----------

## From the end of the summit until the council and the city are over.
func active() -> bool:
	return world.has_flag("summit_done") and not world.has_flag("council_done")

## The grand stairs lead to the council chamber from the end of the summit on.
func chamber_open() -> bool:
	return world.has_flag("summit_done")

func in_chamber() -> bool:
	return world.area() == "council_chamber"

func status() -> String:
	if world.has_flag("war_news"):
		return "Olgra, Malko and the Lastans are going to Kalafat to bring back Bojko and the flagship. Board the Lasta at the spaceport to fly there."
	if world.has_flag("council_done"):
		return "Breecia must get ready for the Republic's Second Fleet. In the morning the council meets again: go up the grand stairs to the council chamber."
	if not world.has_flag("council_morning"):
		return "Gregorio is dead. The Needle is bringing everyone down to Phoenix."
	if in_chamber():
		return "The council chamber. Talk to the council if you like, then sit at your place at the foot of the table to start."
	return "The council is meeting upstairs: go up the great hall's grand stairs to the council chamber and sit at your place at the foot of the table."

## Who a speaker's line points the camera at, or null.
func focus(speaker: String) -> Node2D:
	if speaker == "Zuckrov" and zuckrov != null and zuckrov.visible:
		return zuckrov
	if speaker == "Messenger" and messenger != null and messenger.visible:
		return messenger
	for id: String in PEOPLE:
		if String(PEOPLE[id][0]) == speaker and people.has(id) and (people[id] as Node2D).visible:
			return people[id]
	return null

## Puts the council's people where the story has them (PhoenixWorld._sync_story).
func sync() -> void:
	var on := active()
	for id: String in people:
		var here := on or (_news_on and id in NEWS_PEOPLE)
		world._place(people[id], "cn_seat_" + id if here else "")
	if not _scene_on:
		world._place(zuckrov, "")
		world._place(messenger, "")
		for figure in city:
			figure.visible = false
	empty_stand.visible = world.has_flag("council_done")
	if chamber_open():
		# Gregorio is dead and Malko sits at the council table.
		world._place(world.gregorio, "")
		world._place(world.malko, "")
		world.malko.stop()

## A load: before the morning the party is still on the mountain, so the
## morning plays; in the chamber Donat, Opto and Olgra take their places.
func resume() -> void:
	if world.has_flag("council_done") and not world.has_flag("war_news") and in_chamber():
		news_scene()
		return
	if not active():
		return
	if not world.has_flag("council_morning"):
		morning_scene()
	elif in_chamber():
		_seat_party()

## KySummit calls this once the summit ending is over.
func begin() -> void:
	morning_scene()

# ---------- the places ----------

## The council's spots: the grand stairs and the chamber's own. True when used here.
func use_spot(id: String) -> bool:
	match id:
		"hall_stairs":
			if not chamber_open():
				return false
			world.move_player(world.marker("cn_stairs_at"))
			if active():
				_seat_party()
			elif world.has_flag("council_done") and not world.has_flag("war_news"):
				news_scene()
			return true
		"cn_stairs":
			_release_party()
			world.move_player(world.marker("hall_stairs_at"))
			return true
		"cn_seat_mc":
			if active():
				council_scene()
			else:
				world._tell("", "Your chair at the foot of the table. From here you can see straight down to the empty one at the head.")
			return true
		"cn_map":
			world._tell("", "The map of Breecia: the volcano island, Phoenix by its shore, the sea. A navy line with gold edges comes in from the corner, the way the Republic's fleets always come." if world.has_flag("council_done") else "The map of Breecia: the volcano island, Phoenix by its shore, the sea round it. Somebody has rolled it out and nobody has looked at it.")
			return true
		"cn_armour":
			if world.has_flag("council_done"):
				world._tell("", "The stand is bare. The black sash that hung over the helmet lies on the floor at its foot.")
			else:
				world._tell("", "The Istrator armour on its stand, with a black sash over the helmet. Without anyone in it, it looks smaller.")
			return true
		"cn_empty_chair":
			world._tell("", "Gregorio's chair, with a black cloth across its back. Nobody has sat in it, and nobody has moved it.")
			return true
		"cn_food":
			world._tell("", "Bread, cheese and a jug of wine, put out at dawn. Nobody has touched any of it.")
			return true
		"cn_brazier":
			world._tell("", "The brazier has gone cold. Nobody thought to light it.")
			return true
		"cn_balcony":
			world._tell("", "Through the crack in the balcony door: the volcano, still smoking over the city.")
			return true
		"lasta_door":
			if not world.has_flag("war_news") or _scene_on:
				return false
			_leave_for_kalafat()
			return true
	return false

## After the war news: Olgra and Malko board the Lasta with the party. On the
## first flight the party goes into her control room (LastaFlightWorld), where
## the IceVanillas attack on the way; later flights go straight to Kalafat
## (KalafatWorld plays the landing).
func _leave_for_kalafat() -> void:
	_scene_on = true
	await _say([["", "Olgra and Malko come aboard the Lasta with you, and it lifts off from Phoenix for Kalafat."]])
	if icevanillas_ahead():
		world.set_flag(FLIGHT_FLAG)
		_scene_on = false
		world.capture_player_position()
		world.lasta_flight_requested.emit()
		return
	_arrive_at_kalafat()

## True while the party belongs in the Lasta's control room: it has boarded
## and the IceVanillas are still ahead.
func in_flight() -> bool:
	return world.has_flag(FLIGHT_FLAG) and icevanillas_ahead()

## Main opens a flight save in the control room itself (Main.world_area);
## if Phoenix is ever loaded with the flight on, this asks for the control
## room once. A world entered by a load gets apply_loaded_state twice (from
## _ready and from Main._switch_world); _flight_resumed makes the second call
## do nothing.
func resume_flight() -> void:
	if not in_flight() or _flight_resumed:
		return
	_flight_resumed = true
	world.capture_player_position()
	world.lasta_flight_requested.emit()

## The flag set once the IceVanillas are beaten, and the Kalafat flag a save
## has once it has landed there; with either, the flight has no battle.
const ICEVANILLAS_FLAG := "icevanillas_beaten"
const KALAFAT_ARRIVED := "kalafat_arrived"
const FLIGHT_FLAG := "kalafat_flight"
## The scene before the battle, in the control room: the ship comes up, then
## the radio (LastaFlightWorld).
const ICEVANILLAS_RADIO := [
	["", "Halfway to Kalafat a small ship comes up out of the dust behind the Lasta: powder blue and white, frosted all over, with a gold cuff hanging off its nose."],
	["The Bailiff", "Donat of the Sea of Propuh. You're still under arrest."],
	["Donat", "Who's paying you now? Your employer's dead."],
	["Two-Tone", "Nobody! This one's free!"],
	["The Sleeper", "Free work. Out of bed for free. You'll pay for that."],
]

## True while the IceVanillas still wait on the way to Kalafat.
func icevanillas_ahead() -> bool:
	return not world.has_flag(ICEVANILLAS_FLAG) and not GameState.defeated_persistent_enemies.has(KALAFAT_ARRIVED)

func _arrive_at_kalafat() -> void:
	_scene_on = false
	world.capture_player_position()
	world.story_travel_requested.emit("kalafat")

## A load resets the flight request, so a loaded flight save asks again.
func stop_flight() -> void:
	_scene_on = false
	_flight_resumed = false

## Donat and Opto at their places at the foot, Olgra at the head beside the
## empty chair, while the player walks round the chamber.
func _seat_party() -> void:
	for pair: Array in [[world.party_donat, "cn_seat_donat"], [world.party_opto, "cn_seat_opto"], [world.party_olgra, "cn_seat_olgra"]]:
		var body := pair[0] as RaidSoldier
		if is_instance_valid(body):
			body.global_position = world.marker(pair[1])
			body.velocity = Vector2.ZERO
			body.hold_at(world.marker(pair[1]), "hold")

func _release_party() -> void:
	for body: Variant in [world.party_donat, world.party_opto, world.party_olgra]:
		if is_instance_valid(body) and (body as RaidSoldier).order == "hold":
			(body as RaidSoldier).set_order("follow")

# ---------- talking ----------

func talk(id: String) -> void:
	world._tell(String(PEOPLE[id][0]), world.next_line("council_" + id, PEOPLE[id][2]))

## The party's lines before the council. True when the council answered.
func talk_companion(id: String) -> bool:
	if not active() or not world.has_flag("council_morning"):
		return false
	match id:
		"donat":
			world._tell("Donat", world.next_line("council_donat", [
				"I've sat at tables like this. When the man at the head is gone, they look for someone to blame, and then for someone to follow.",
				"Let them shout. Shouting means they haven't run yet.",
			]))
		"opto":
			world._tell("Opto", world.next_line("council_opto", [
				"Everyone keeps looking at the empty chair. Like he's going to sit down in it.",
				"(Quietly.) I hated him. And I still don't know what to do with my hands in here.",
			]))
		"olgra":
			world._tell("Olgra", world.next_line("council_olgra", [
				"(She stands beside the empty chair, not in it.) Sit when you're ready. I've asked someone to come; he's on his way up from the cells.",
				"They're afraid. So am I. The difference is I've seen what the Republic does to people who give up.",
			]))
		_:
			return false
	return true

## Plays `pairs` ([speaker, text]) in the scene box and returns when it closes.
func _say(pairs: Array) -> void:
	var ui := world._ui()
	if ui == null:
		for pair: Array in pairs:
			GameState.notify(String(pair[1]))
		return
	# Each scene has its own end, so a scene cancelled by a load never
	# resumes when a later scene ends.
	var done := KalafatWorld.SceneDone.new()
	ui.play_scene(world._lines(pairs), done.fire)
	await done.fired

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

# ---------- the scenes ----------

## The morning after the summit: the party wakes in the palace, which is hung
## with black, and Olgra asks them up to the council.
func morning_scene() -> void:
	if _scene_on:
		return
	_scene_on = true
	world._look_back()
	_release_party()
	world.move_player(world._walkable(world.marker("hall_party")))
	world.screen_flash(Color.BLACK, 1.2, 0.4)
	world.set_flag("council_morning")
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	await _say([
		["", "The Needle brought everyone down to the palace in the night. The children sleep in the guest rooms; Veki sleeps in the Needle and will not be moved."],
		["", "In the morning the palace is hung with black. The guards at the doors wear black bands on their arms, and nobody has lit the braziers in the great hall."],
		["Olgra", "The council meets upstairs, in the council chamber: the ministers, the KUD, the heads of the guard and the harbour. I want you there."],
		["Donat", "They'll want someone to blame."],
		["Olgra", "Then let them look at me. Your places are at the foot of the table. Come up when you're ready."],
	])
	_scene_on = false
	GameState.notify(status())

## The council: the despair, Bojko, the Interior minister, Zuckrov, Olgra's
## speech and the standing up; then the city (city_scene).
func council_scene() -> void:
	var ui := world._ui()
	if _scene_on or (ui != null and ui.scene_playing()):
		return
	_scene_on = true
	_seat_party()
	world.player.global_position = world.marker("cn_seat_mc")
	world.player.velocity = Vector2.ZERO
	await _say([
		["", "You sit. The candles have burned low and the shutters are closed; only the balcony door stands open a crack on the smoke over the mountain. At the head of the table Gregorio's chair stands empty, with a black cloth across its back."],
		["Olgra", "(She stands beside the empty chair. She does not sit in it.) Thank you for coming. All of you."],
		["Štipki", "(He tries a smile, and it does not hold.) Gregorio was the mountain the storm broke on. The mountain is gone. When the Republic hears it, the whole storm will come down on us."],
		["Interior minister", "Which is why we send an envoy. Today, before they hear it from anyone else, while we can still ask for terms."],
		["Treasury minister", "Or we go. There is a ship at the harbour that can reach Engineeria, and the treasury fits in its hold."],
		["Head of the harbour", "Half the city has had the same idea. The docks are full."],
		["", "Envoys, ships, terms. Nobody at the table says the word defence."],
	])
	await _say([
		["", "Bojko brings his fist down on the table. The candles jump, and General scrambles out from under it and lies down at Olgra's feet."],
		["Bojko", "Defence? With what? (He points down the table at the Lastans.) You came here and broke Breecia. You took our President!"],
		["Bojko", "Twenty years he held them off. Twenty years! And you, Malko. You, of all of us."],
		["", "Malko says nothing. He looks at his hands."],
		["Donat", "(Quietly.) He tried to burn her face off on his knees. We were there."],
		["Bojko", "I don't care what you were!"],
	])
	await _say([
		["Interior minister", "(Coldly, without looking up from his papers.) Then let us be practical. Give the Republic the foreigners, and maybe they'll spare us."],
		["", "Nobody answers at once. The Treasury minister looks at the Lastans as if he were weighing them."],
		["Opto", "(Under his breath.) Great. Love it here."],
		["Olgra", "No."],
		["Olgra", "I've called someone."],
	])
	await _zuckrov_comes_in()
	await _say([
		["", "Steps on the stairs. A thin old man comes up into the candlelight in a uniform so old its red has gone brown. One epaulette is left on it, with a general's star."],
		["", "General, the dog, lifts his head from Olgra's feet and looks at him."],
		["Head of the palace guard", "(He half rises from his chair.) General Zuckrov? Gregorio told us you died in the cells under the arena."],
		["Zuckrov", "Nine years in them, not dead. (He looks down at the dog.) I hear he gave my rank to a dog."],
		["Bojko", "(He isn't surprised. He doesn't even look up.) I know why you were down there. I carried the arrest order myself. You refused orders in a war, General. That's treason, whatever the orders said."],
		["Zuckrov", "Then tell them what they said, Bojko. (Bojko says nothing.) No? Then I will."],
		["Zuckrov", "He wanted the Lenovijan valleys burned in front of the Republic, villages and harvest, so they'd find nothing to eat. He wanted Lenovijan levies left in the passes to die while our regiments pulled back. I said no."],
		["Zuckrov", "And when Lenovija was ours and its government tried to surrender, he wanted the ministers hanged in their own square. I said no to that too."],
		["Olgra", "In the Lenovijan ghetto the old people still say his name. He's the one Breecian they don't spit after."],
		["Zuckrov", "(He goes to the map of Breecia and stands over it for a long time.) Their fleet, here. They'll come the old way, past the moons, because they always have. Alone we fall. With the Lastans, we stand a chance."],
		["Bojko", "And why should we listen to you now?"],
		["Zuckrov", "Because I said no to Gregorio once, and you can see where it got me. I'm saying no again: no envoy, no ship to Engineeria, and no handing anyone over."],
	])
	await _say([
		["Olgra", "You want to send an envoy. On Krpa I heard Sevina order a dock shelled with children standing on it. The Republic doesn't take a surrender from hackers. It takes the hackers."],
		["Olgra", "(She looks at the armour on its stand.) Gregorio didn't protect Breecia with that. He protected it with us: with the people at this table. And we are still here."],
		["Olgra", "Štipki, you said he was the mountain. (She puts her hand on the back of the empty chair.) Gregorio wasn't the mountain. We were."],
	])
	await _stand_up()
	await _say([
		["Olgra", "That's enough. That's all of us."],
		["Zuckrov", "Then we start today. (He taps the map.) Harbour first. And somebody light that brazier."],
	])
	await city_scene()
	_scene_on = false

## Zuckrov walks up from the stairs, round the south side of the table, to the map.
func _zuckrov_comes_in() -> void:
	world._place(zuckrov, "cn_stairs_at")
	var path: Array[Vector2] = [world.marker("cn_stairs_at") + Vector2(-60, 4), world.marker("cn_zuckrov")]
	var tween := create_tween()
	var from := zuckrov.global_position
	for to in path:
		var start := from
		tween.tween_method(func(t: float) -> void:
			zuckrov.global_position = start.lerp(to, t)
			zuckrov.z_index = 100 + int(zuckrov.global_position.y), 0.0, 1.0, ZUCKROV_SECONDS / path.size())
		from = to
	await tween.finished

## One by one they stand: a little rise, and a line from each. Malko first, Bojko last.
func _stand_up() -> void:
	var said := {
		"malko": ["Malko", "(He gets up first.) I'm with Olgra."],
		"stipki": ["Štipki", "(He stands.) Well. Somebody has to keep the jokes going."],
		"guard_head": ["Head of the palace guard", "(He stands.) The guard that's left is yours."],
		"harbour_head": ["Head of the harbour", "(He stands.) I'll close the harbour to anything leaving with the treasury in it."],
		"treasury": ["Treasury minister", "(He stands, slowly.) I'll... unpack."],
		"interior": ["Interior minister", "(He looks round the table, and puts his letter face down. Then he stands.)"],
		"general": ["", "General gets up from Olgra's feet and stands beside Zuckrov, his tail going slowly."],
		"bojko": ["Bojko", "(A long silence. Then he stands, last of all.) For Breecia. Not for them."],
	}
	for id: String in STAND_ORDER:
		var person := people[id] as Node2D
		var tween := create_tween()
		tween.tween_property(person, "global_position", person.global_position + Vector2(0, -3), 0.15)
		await _say([said[id]])

## The city after the council: people packing to leave, empty stalls, anger
## at Gregorio's death, and one old man who believes in Olgra.
func city_scene() -> void:
	_release_party()
	world.screen_flash(Color.BLACK, 1.2, 0.4)
	world.move_player(world._walkable(CITY_AT))
	for figure in city:
		figure.visible = true
	await _say([
		["", "Down in the city the news has gone round faster than the council. On the trade square people are tying bundles onto carts, and half the Bazaar's stalls stand empty."],
		["Citizen", "They killed the Protector. Who keeps us now? The Republic is coming!"],
		["Citizen", "(A woman roping a chest onto a cart.) My sister's in Engineeria. We're going tonight, before the harbour shuts."],
		["Old man", "(He sits on his step with his pipe and is not packing anything.) Go on, then. I'm staying. I heard her speak at the KUD once. Olgra will hold."],
	])
	for figure in city:
		figure.visible = false
	_scene_on = false        # so the sync below hides Zuckrov
	world.set_flag("council_done")
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())

## The morning after the council, in the chamber: Bojko and the armour are
## gone, the ships answering Zuckrov's call come in from everywhere except
## Kalafat, and Bojko's letter on the empty stand tells them where he is. The
## messenger brings the news of the Second Fleet, and Olgra sets out for
## Kalafat with Malko and the Lastans.
func news_scene() -> void:
	var ui := world._ui()
	if _scene_on or (ui != null and ui.scene_playing()):
		return
	_scene_on = true
	_news_on = true
	world.screen_flash(Color.BLACK, 1.2, 0.4)
	world._sync_story()
	world._place(zuckrov, "cn_zuckrov")
	_seat_party()
	world.player.global_position = world.marker("cn_seat_mc")
	world.player.velocity = Vector2.ZERO
	await _say([
		["", "The next morning the council meets again. Someone has lit the brazier at last."],
		["", "Bojko's chair is empty. So is the stand in the niche: the Istrator armour is gone, and its black sash lies on the floor."],
		["Head of the palace guard", "The night watch saw him go down to the harbour after midnight. Nobody stopped him. Nobody stops the KUD."],
		["Štipki", "(At the window, counting the ships coming down to the harbour.) Twenty-two, twenty-three... Zuckrov's call went out last night, and they're answering. Every yard, every station. Except one. Kalafat hasn't sent a single ship."],
		["Head of the palace guard", "And this was pinned to the empty stand. (He holds out a letter.)"],
		["Olgra", "(She reads it aloud.) \"Hello, traitors. If you want your fleet, come to Kalafat. Breecia is waiting for you.\""],
		["Malko", "He took Gregorio's armour. He means to fight in it."],
	])
	await _messenger_comes_in()
	await _say([
		["Messenger", "(Out of breath, with a sealed packet.) From the watch station at the edge of the system, Protec... (He stops.) Madam President."],
		["Messenger", "The Republic's Second Fleet has left Papus. Sevina's flag is on the flagship."],
		["Olgra", "(Quietly.) Papus. They're sailing out of Lenovija's old capital to finish Breecia."],
		["Zuckrov", "(He measures on the map with two fingers.) From Papus, the old way, past the moons. Eight days. Nine if Sevina waits for her stragglers. She won't."],
		["Interior minister", "And without the flagship we have nothing to meet her with."],
		["Olgra", "Then we bring it back. Malko, you're coming with me. (She turns to you.) I'd like the Lastans with us too. He asked for the traitors. He can have all of us."],
		["Donat", "He didn't listen to us on the mountain either."],
		["Zuckrov", "Go. The ships are still coming in. When you come back, the harbour will be full."],
	])
	_news_on = false
	_scene_on = false
	world.set_flag("war_news")
	_release_party()
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	GameState.notify(status())

## The messenger runs up from the stairs to the foot of the table.
func _messenger_comes_in() -> void:
	world._place(messenger, "cn_stairs_at")
	var to := world.marker("cn_stairs_at") + Vector2(0, -26)
	var from := messenger.global_position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		messenger.global_position = from.lerp(to, t)
		messenger.z_index = 100 + int(messenger.global_position.y), 0.0, 1.0, 0.8)
	await tween.finished
