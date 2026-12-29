class_name PhoenixAftermath
extends Node

## After the flagship (the author's outline, docs/story/after_the_flagship.md,
## approved 2026-12-21). It starts when the boarding of Sevina's flagship is
## over (FlagshipWorld.DONE_FLAG): the fleet is home in Phoenix with the
## captured flagship. Olgra is the President again from here, not one of the
## party (PhoenixWorld._sync_party drops her): she is a figure in the scenes and
## someone to talk to at the palace.
##
## Each step a flag, saved when it ends, so a load picks up from there:
##  1. HOME_FLAG: the fleet comes in at the spaceport (HOME_LINES: Olgra speaks
##     to the city), and that night the feast in the banquet hall (FEAST_LINES:
##     Malko's toast, Bojko makes his peace with the MC, Olgra drinks to the
##     dead and to Davor); then Zuckrov's warning (a year, two at best) and
##     Olgra's answer, "Then we don't wait for them".
##  After the feast the Breecians can be talked to (TALKERS, a new thing each
##  time): Olgra and Malko in the great hall, Bojko by his new flagship at the
##  spaceport, Štipki on the council balcony, Zuckrov at his map; and Donat and
##  Opto have their own words (COMPANION_LINES).
##  2. Optional: Dvornik, Breecia's prisoner, in the middle cell under the arena
##     (Zuckrov's old cell). DVORNIK_TOPICS: the Admins (about fifty left, none
##     can be made since the Block was destroyed), the First Istrator (the
##     strongest soldier in the world, a Light Sword that cuts cruisers), the
##     Saint Confederation (conquered without the loss of a ship), and why he
##     went back to Sevina. Each heard is a flag ("aftermath_heard_<topic>").
##  3. PLAN_FLAG: the council chamber's chair (cn_seat_mc): the plan. Strike
##     before the Second Fleet is rebuilt, ally with Engineeria and the
##     Cauliflower Confederation; the Breecians patch the ships; the Lastans take
##     Breecia's answer home to the Board, the fast way, through Republic space.
##     What Dvornik told of the Admins adds Malko's line.
##  4. The Lasta's door after the plan: Veki asks whether to set off
##     (DEPART_ASK). Setting off plays the send-off on her pad (DEPART_LINES:
##     Olgra gives them Breecia's sealed answer for the Board, Bojko tells them
##     to come back, Štipki gives Donat his coat, Zuckrov asks them to count
##     the hulls at Papus, a girl from Krpa gives Opto a drawing), sets
##     CoyoteRaidWorld.JOURNEY_FLAG, saves, and asks Main for the raid
##     (PhoenixWorld.coyote_raid_requested): the journey home starts with the
##     Dust Coyotes. A Phoenix save with that flag opens the raid until it is won.

const START := FlagshipWorld.DONE_FLAG
const HOME_FLAG := "aftermath_feast_done"
const PLAN_FLAG := "aftermath_plan_done"
const HEARD := "aftermath_heard_"
const ART := "res://assets/art/phoenix/"
## The figures in the scenes: id -> [name, art].
const FIGURES := {
	"olgra": ["Olgra", ART + "olgra.png"],
	"malko": ["Malko", ART + "malko.png"],
	"bojko": ["Bojko", ART + "bojko.png"],
	"stipki": ["Štipki", ART + "stipki.png"],
	"zuckrov": ["Zuckrov", ART + "council_zuckrov.png"],
	"veki": ["Veki", "res://assets/art/iskra/npcs/veki.png"],
	"kid": ["A girl from Krpa", "res://assets/art/krpa/kid_2.png"],
}
## Where each stands, scene by scene: marker, and an offset from it.
const PLACES := {
	"home": {"olgra": ["party_pad", Vector2(0, -30)], "malko": ["party_pad", Vector2(-40, -6)], "bojko": ["party_pad", Vector2(40, -6)],
		"veki": ["party_pad", Vector2(-24, 22)]},
	"feast": {"olgra": ["seat_olgra", Vector2.ZERO], "malko": ["seat_malko", Vector2.ZERO], "bojko": ["seat_bojko", Vector2.ZERO],
		"stipki": ["seat_stipki", Vector2.ZERO], "zuckrov": ["seat_general", Vector2.ZERO], "veki": ["seat_veki", Vector2.ZERO]},
	"plan": {"olgra": ["cn_empty_chair", Vector2.ZERO], "malko": ["cn_seat_malko", Vector2.ZERO], "bojko": ["cn_seat_bojko", Vector2.ZERO],
		"stipki": ["cn_seat_stipki", Vector2.ZERO], "zuckrov": ["cn_zuckrov", Vector2.ZERO], "veki": ["cn_stairs", Vector2(0, -10)]},
	"depart": {"olgra": ["party_pad", Vector2(44, -22)], "malko": ["party_pad", Vector2(74, 0)], "bojko": ["party_pad", Vector2(60, 30)],
		"stipki": ["party_pad", Vector2(100, -14)], "zuckrov": ["party_pad", Vector2(104, 22)], "veki": ["lasta_door", Vector2(8, 18)],
		"kid": ["party_pad", Vector2(30, 26)]},
}
## After the feast, people to talk to: id -> [name, art, marker, offset]; what
## each says, a new thing each time (TALK_LINES).
const TALKERS := {
	"olgra": ["Olgra", ART + "olgra.png", "hall_olgra", Vector2.ZERO],
	"malko": ["Malko", ART + "malko.png", "hall_malko", Vector2.ZERO],
	"bojko": ["Bojko", ART + "bojko.png", "warship_ramp", Vector2(0, 10)],
	"stipki": ["Štipki", ART + "stipki.png", "cn_balcony", Vector2.ZERO],
	"zuckrov": ["Zuckrov", ART + "council_zuckrov.png", "cn_map", Vector2(0, 14)],
}
const TALK_LINES := {
	"olgra": [
		[["Olgra", "A year ago I was a KinderYouth girl who could hear the guards gossiping through three walls. Now they're gossiping about me."]],
		[["Olgra", "Gregorio would have hanged Dvornik in the square by now. I want him talking. A rope never told anyone anything."]],
		[["Olgra", "The children from Krpa are home with their families. Some of them asked about you. About the one with the shield, mostly. Tell Opto."]],
		[["Olgra", "When you reach Iskra, don't let their Board talk you in circles. They sent you to see how we fight. You saw."]],
	],
	"malko": [
		[["Malko", "I took Gregorio's life on that mountain, and tonight his hall sang my name. I'm still deciding how I feel about that."]],
		[["Malko", "Bojko has stopped calling you traitors. That's as close to an apology as Bojko gets. Take it."]],
		[["Malko", "When you come back with Engineeria, I want the first hook. Promise me the first hook."]],
	],
	"bojko": [
		[["Bojko", "Look at her. Two rows of six launchers a side, four turrets, and a Brain we tore the guts out of. I'll build her a new one, in Breecian brass."]],
		[["Bojko", "(He doesn't look at you.) On Kalafat I called you the ones who took the Protector's life. I was wrong about what you were. Not about what you did. I've stopped minding the difference."]],
		[["Bojko", "Spring. She flies by spring, or I'll fly her myself with your hooks still in her."]],
	],
	"stipki": [
		[["Štipki", "(He looks out over the city.) Wind's from the south. Good for ships."]],
		[["Štipki", "In the mountains we say a man who boasts at a feast pays for the roast. Bojko will be paying for a while."]],
		[["Štipki", "Engineeria. Flat country, I hear. No wind at all. (A long pause.) Take a coat anyway."]],
	],
	"zuckrov": [
		[["Zuckrov", "Nine years in that cell I drew this map on the wall with a spoon handle. Papus, the moons, the old Lenovijan routes. It was out of date when they let me out. It isn't now."]],
		[["Zuckrov", "The Republic doesn't lose wars. It loses fleets, and sends another. To win you have to make it run out of something: Admins, ships, or patience."]],
		[["Zuckrov", "If their Board asks why now, tell them: because now is the only time it will ever be cheaper."]],
	],
}
## What Donat and Opto say from the feast on, a new thing each time.
const COMPANION_LINES := {
	"donat": [
		[["Donat", "Davor would've liked tonight. He'd have said so to nobody and eaten for three."]],
		[["Donat", "Engineeria. That's where this all started for you, isn't it? The wreck on Rudnik, the old man with the bow."]],
		[["Donat", "Through Republic space to get home. Fastest way, Veki says. Veki says that about everything."]],
	],
	"opto": [
		[["Opto", "A girl from Krpa asked if I could make the shield big enough for her whole street. I said I'd practise."]],
		[["Opto", "My father would have known what to say to the Board. I'll try to say what he would have."]],
		[["Opto", "I'm still not over the knife. It hit the shield and just stopped. I made something stop a Banishing."]],
	],
}
## Dvornik's cell: the middle one of the three under the arena.
const DVORNIK_AT := Vector2(312, 1846)
const DVORNIK_ART := "res://assets/art/dvornik/dvornik_plain.png"

const HOME_LINES := [
	["", "The fleet comes down over Phoenix's harbour. Behind Bojko's flagship, on cables, comes Sevina's, scorched and silent, her turrets dark. The whole city is on the roofs."],
	["Veki", "(Over the cheering.) Phoenix! Listen to them. Nobody's ever cheered the Lasta before. I could get used to it."],
	["", "Olgra steps down from Bojko's ramp, and the crowd goes quiet on its own."],
	["Olgra", "Phoenix! The Republic came for our hackers and our children. It's going home without its flagship."],
	["Olgra", "Breecia stands. And it stood because strangers from the Lasta stood with it. Remember their faces."],
	["Bojko", "Look at her. Gregorio's dream, towed home on a Lastan hook. I'll have her flying by spring."],
	["Opto", "They're throwing flowers. At us. Donat, they're throwing flowers at us."],
	["Donat", "I know. One hit me in the eye."],
	["Donat", "(Quieter.) Davor would've hated this. Then he'd have stood at the front of it."],
	["Malko", "Tonight the palace eats. All of it. Lastans, that means you first."],
]
const FEAST_LINES := [
	["", "That night the banquet hall is full: officers, crews, the dancers back on the floor. Bojko has had the Republic's flag from the flagship hung over the roast."],
	["Malko", "(Standing, his cup raised.) To the Lastans! Who came to Breecia for a visit and stayed for a war."],
	["Bojko", "And to my new flagship. Gregorio always wanted one of hers. I'll take better care of it than she did."],
	["Donat", "Until somebody lands a hook in it."],
	["Bojko", "(He sets his cup down and turns to the MC.) On Kalafat I called you the ones who took the Protector's life. Tonight I'll drink with you. Make of that what you like."],
	["You", "I'll take it."],
	["Bojko", "Good. It's all you're getting."],
	["Opto", "I'd like it noted that my shield stopped a Banishing knife. Nobody has noted it yet."],
	["Veki", "Noted. Can I have the roast now?"],
	["", "Štipki fills the MC's cup with the clear drink from home."],
	["Štipki", "For the ones who didn't come back. (He drinks.) That's all."],
	["Olgra", "(Standing.) To the ones who didn't come back. To our crews on the flagship's decks. And to Davor, who brought the Lastans this far and couldn't see the end of it."],
	["", "The hall drinks in silence. Then the musicians start again, louder."],
	["", "Later, when the music is loud, Zuckrov leaves his plate untouched and comes to stand by Olgra and the MC."],
	["Zuckrov", "Don't let them hear this tonight. But it buys us a year. Two, if the Republic is slow, and it is never slow."],
	["Zuckrov", "They build a fleet, they send a fleet. That was the Second. There is a First, and a Third on Engineeria's border, and yards at Papus that never stop."],
	["Olgra", "Then we don't wait for them."],
	["Zuckrov", "You sound like him. Like Gregorio, before he went wrong."],
	["Olgra", "I'll take the first half of that. Tomorrow, the council chamber. Bring the Lastans."],
	["Olgra", "And someone should hear what Dvornik has to say for himself. He's in the cells under the arena."],
	["Zuckrov", "In my old cell. (He almost smiles.) Nine years. I hope he likes the view."],
]
const DVORNIK_FIRST := [
	["", "Dvornik sits on the bench in the middle cell, his plain coat filthy, the pale patch where his badge was gone grey. He looks up and does not bother to stand."],
	["Dvornik", "The Brine. Come to gloat? She did enough of that on her way out."],
	["You", "She left you on the floor."],
	["Dvornik", "Twice. I can count. (He leans back against the wall.) Ask what you came to ask. I've nothing to do down here but answer."],
]
const DVORNIK_TOPICS := {
	"admins": ["The Admins", [
		["Dvornik", "You want something worth the walk down here? Count us. There are about fifty Admins left in the Republic. Fifty."],
		["You", "It felt like more on that ship."],
		["Dvornik", "Eight of them were on that ship. Nine, with me. Do the sum."],
		["Dvornik", "The Block made Admins; its power named every one of us. The Block is gone, destroyed, and nobody has found another way. Every Admin you beat is one the Republic can never replace."],
	]],
	"first": ["The First Istrator", [
		["Dvornik", "Sevina? Sevina is the polite one. There are three of us Istrators, and the First Istrator commands the First Fleet."],
		["Dvornik", "The strongest soldier in the world, and I've met every man who'd argue. He carries a Light Sword."],
		["You", "A sword."],
		["Dvornik", "I watched him cut a cruiser in two with one swing. One. Her crew were still at their stations when the halves came apart."],
	]],
	"saints": ["The Saint Confederation", [
		["Dvornik", "Where's the First Fleet? It has always been on the Saint Confederation's front. Had been."],
		["Dvornik", "He took the whole Confederation. Its army is gone, and he didn't lose a single ship doing it."],
		["You", "And now?"],
		["Dvornik", "Now he's counting prisoners. When he's done, he'll want something new to do. Look at a map and guess what's next."],
	]],
	"sevina": ["Why you went back to her", [
		["You", "She left you on the dock at Krpa. Why go back to her?"],
		["Dvornik", "(For a long moment he says nothing.) Because she let me. An Istrator without his armour is a man in a coat. She gave me a use."],
		["Dvornik", "Krpa was her idea. Leave me on the dock, let Breecia find me, let me walk you all into one room. I thought it was a plan. (He laughs, once.) It was. Just not mine."],
		["Dvornik", "Tell Olgra she can stop waiting for me to beg. I'm done begging. I did it on that deck, and Sevina said thank you."],
	]],
}
const PLAN_LINES := [
	["", "In the council chamber the map table is covered in Zuckrov's papers. Olgra sits in Gregorio's chair for the first time, and nobody says anything about it."],
	["Olgra", "So. A year, maybe two, before the Republic comes back. Ideas."],
	["Zuckrov", "We strike before the Second Fleet is rebuilt. Not after. Their yards at Papus, their stations, while they're thin."],
	["Bojko", "With what? We have one flagship more than we had, and a fleet full of holes. Half my crews are still picking splinters out of each other."],
	["Malko", "Not alone, then."],
	["Štipki", "Who, then? The mountains don't have a navy."],
	["You", "Engineeria. Their Board sent us here to learn how you fight, and whether you'd talk of an alliance."],
	["Bojko", "Engineeria. Merchants. They'll want to know what it costs before they ask what it's for."],
	["Zuckrov", "Engineeria's fleet is the strongest this side of the Republic. Merchants or not, with it beside ours the Second Fleet never sails again."],
	["Opto", "And the Cauliflower Confederation. Iva Most will want to hear it. Their fleet is small, but every ship counts, and they've been waiting for a reason."],
	["Olgra", "Then take them our answer: Breecia will. Tell their Board what you saw over Phoenix."],
	["Donat", "How do we get there? The long way round is weeks."],
	["Veki", "The fast way goes straight through Republic space. (Silence.) I'm only saying it's fast."],
	["Zuckrov", "The fast way, then. And keep your eyes open. Whatever the Republic is building, I want to know where."],
	["Bojko", "Then the Lastans fly, and we patch. Every dock in Breecia works day and night from tomorrow."],
	["Olgra", "Go home, Lastans. Bring us Engineeria."],
]
## At the Lasta's door after the plan: Veki asks, then the farewell.
const DEPART_ASK := ["Veki", "(At the top of the ramp.) Patched, fuelled and pointed at the Republic. Once we're up, it's their space all the way to Engineeria. Ready?"]
const DEPART_LINES := [
	["", "Word gets round faster than the Lasta's engines warm up. By the time the Lastans reach her pad, half the palace is standing on it."],
	["Olgra", "You weren't going to slip off without a word. Not from my spaceport."],
	["Olgra", "(She holds out a letter sealed in Breecian green.) Breecia's answer, for your Board. Every ship we have and every ship we'll build, beside theirs. Don't lose it in Republic space."],
	["You", "We'll put it in their hands ourselves."],
	["Olgra", "Davor brought you this far. He'd have wanted to see you finish it. (Quieter.) So would I."],
	["Bojko", "My yard patched her overnight. If she falls apart over the Republic, that's your flying, not my welding."],
	["Bojko", "(He grips your arm, too hard.) And you'd better come back. I'm not fighting the rest of this war with only Malko to argue with."],
	["Malko", "He means he'll miss you. (Bojko glares at him.) So will I. And I still want the first hook."],
	["Štipki", "(He hands Donat a folded coat.) Engineeria. No wind. Cold, though."],
	["Donat", "...Thanks."],
	["Štipki", "Bring it back. It's my good one."],
	["Zuckrov", "The fast way runs past Papus. If you pass anywhere near it, look at the yards. Count the hulls. I want to know how much time we really have."],
	["", "A small girl pushes between the grown-ups' legs: one of the children from Krpa. She holds up a crumpled drawing to Opto, a bubble coloured in very hard, with stick figures inside."],
	["A girl from Krpa", "That's you. That's the shield. We were in it."],
	["Opto", "(He takes it very carefully.) I'm keeping this. Forever. Possibly longer."],
	["Donat", "Straight through Republic space in a little white ship. What could possibly go wrong."],
	["Opto", "Everything. That's why we're going fast."],
	["Veki", "(From the hatch.) Engines are warm and so is everyone's heart, lovely. Now get in before Bojko cries."],
	["Bojko", "I don't cry. It's the engine smoke."],
	["Olgra", "Go home, Lastans. Bring us Engineeria. And bring yourselves back."],
	["", "The Lasta lifts off from Phoenix's pads. The Breecians stay on the pad until she is a speck, and then the hammers in the docks start ringing again. Ahead, the stars thin out where the Republic begins."],
]
## Added to the plan, after Malko's "Not alone", once the MC has heard Dvornik on the Admins.
const PLAN_ADMINS_LINE := ["Malko", "And Dvornik talked. Fifty Admins left in the whole Republic, and no way to make more."]

var world: PhoenixWorld
var figures: Dictionary = {}
var talkers: Dictionary = {}
var dvornik: StationStaff
var _scene_on := false
var _talk_turn := {}

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

func _ready() -> void:
	for id: String in FIGURES:
		var holder := Node2D.new()
		holder.name = "Aftermath_" + id
		var sprite := Sprite2D.new()
		sprite.texture = load(String(FIGURES[id][1])) as Texture2D
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
		holder.add_child(sprite)
		holder.visible = false
		world.actors_root.add_child(holder)
		figures[id] = holder
	for id: String in TALKERS:
		var entry: Array = TALKERS[id]
		var person := StationStaff.new()
		person.name = "AftermathTalk_" + id
		person.configure("phoenix:aftermath_" + id, String(entry[0]), String(entry[1]), world._walkable(world.marker(String(entry[2])) + (entry[3] as Vector2)))
		world.actors_root.add_child(person)
		person.service_requested.connect(func(_i: String, _t: String) -> void: talk(id))
		world._show(person, false)
		talkers[id] = person
	dvornik = StationStaff.new()
	dvornik.name = "AftermathDvornik"
	dvornik.configure("phoenix:aftermath_dvornik", "Dvornik", DVORNIK_ART, DVORNIK_AT)
	world.actors_root.add_child(dvornik)
	dvornik.service_requested.connect(func(_id: String, _title: String) -> void: talk_to_dvornik())
	world._show(dvornik, false)

func started() -> bool:
	return world.has_flag(START)

func active() -> bool:
	return started() and not world.has_flag(PLAN_FLAG)

func scene_on() -> bool:
	return _scene_on

func heard(topic: String) -> bool:
	return world.has_flag(HEARD + topic)

func status() -> String:
	if world.has_flag(PLAN_FLAG):
		return "Breecia will ally with Engineeria. The Lastans are to fly home to the Board with Breecia's answer, the fast way, through Republic space: board the Lasta at her door when you are ready."
	if world.has_flag(HOME_FLAG):
		var left := DVORNIK_TOPICS.keys().filter(func(t: String) -> bool: return not heard(t)).size()
		var cells := " Dvornik is in the cells under the arena (%d questions left)." % left if left > 0 else " Dvornik, in the cells under the arena, has nothing more to tell."
		return "The council meets in the council chamber, up the great hall's stairs: take your seat when ready. Olgra and Malko are in the great hall, Bojko by his new flagship at the spaceport." + cells
	return "The fleet is home in Phoenix with Sevina's flagship."

## Who a line points the camera at, or null: the scene's figures while a scene
## plays, otherwise the one talked to.
func focus(speaker: String) -> Node2D:
	if speaker == "Dvornik" and is_instance_valid(dvornik) and dvornik.visible:
		return dvornik
	match speaker:
		"Donat":
			return world.party_donat if started() and is_instance_valid(world.party_donat) else null
		"Opto":
			return world.party_opto if started() and is_instance_valid(world.party_opto) else null
		"You":
			return world.player if _scene_on else null
	if _scene_on:
		for id: String in FIGURES:
			if String(FIGURES[id][0]) == speaker and (figures[id] as Node2D).visible:
				return figures[id]
		return null
	for id: String in TALKERS:
		if String(TALKERS[id][0]) == speaker and (talkers[id] as Node2D).visible:
			return talkers[id]
	return null

func sync() -> void:
	if not _scene_on:
		for id: String in figures:
			(figures[id] as Node2D).visible = false
	var around := started() and world.has_flag(HOME_FLAG) and not _scene_on
	for id: String in talkers:
		world._show(talkers[id], around)
	if is_instance_valid(dvornik):
		world._show(dvornik, started() and world.has_flag(HOME_FLAG))

func stop() -> void:
	_scene_on = false
	sync()

## After a load or the arrival: the homecoming and feast if they have not been
## played; otherwise nothing waits, the player goes where they like.
func resume() -> void:
	if not active() or _scene_on:
		return
	if not world.has_flag(HOME_FLAG):
		homecoming()
	else:
		sync()
		GameState.notify(status())

## The council chamber's chair starts the plan; the Lasta's door waits for it.
func use_spot(id: String) -> bool:
	if not started():
		return false
	if id == "cn_seat_mc" and world.has_flag(HOME_FLAG) and not world.has_flag(PLAN_FLAG):
		plan()
		return true
	if id == "lasta_door":
		if world.has_flag(CoyoteRaidWorld.DONE_FLAG):
			GameState.notify("The Coyotes are beaten and the Lasta needs a rock to patch her on. The rest of the journey home is not built yet.")
		elif world.has_flag(PLAN_FLAG):
			ask_depart()
		else:
			GameState.notify(status())
		return true
	return false

## Veki at the ramp: set off for Engineeria through Republic space, or not yet.
func ask_depart() -> void:
	var ui := world._ui()
	if _scene_on or (ui != null and ui.scene_playing()):
		return
	world._scene(world._lines([DEPART_ASK]), Callable(), [
		{"label": "Set off for Engineeria", "action": depart},
		{"label": "Not yet", "action": func() -> void: pass},
	])

## The send-off at the Lasta's pad: everyone comes down to see them go.
func depart() -> void:
	_scene_on = true
	world.move_player(world._walkable(world.marker("party_pad")))
	_place("depart")
	await _say(DEPART_LINES)
	if not is_inside_tree():
		return
	_scene_on = false
	world.set_flag(CoyoteRaidWorld.JOURNEY_FLAG)
	world.capture_player_position()
	GameState.save_game(false)
	world.coyote_raid_requested.emit()

## Donat and Opto from the feast on. True when handled here.
func talk_companion(id: String) -> bool:
	if not started() or not world.has_flag(HOME_FLAG) or not COMPANION_LINES.has(id):
		return false
	_say_next(id, COMPANION_LINES[id])
	return true

func talk(id: String) -> void:
	_say_next(id, TALK_LINES[id])

func _say_next(id: String, groups: Array) -> void:
	var ui := world._ui()
	if ui != null and ui.scene_playing():
		return
	var turn := int(_talk_turn.get(id, 0))
	_talk_turn[id] = turn + 1
	world._scene(world._lines(groups[turn % groups.size()]))

# ---------- scenes ----------

func _place(scene: String) -> void:
	for id: String in figures:
		var at: Array = PLACES[scene].get(id, [])
		var figure := figures[id] as Node2D
		figure.visible = not at.is_empty()
		if figure.visible:
			figure.global_position = world._walkable(world.marker(String(at[0])) + (at[1] as Vector2))
			figure.z_index = 100 + int(figure.global_position.y)
	for id: String in talkers:
		world._show(talkers[id], false)

func _say(pairs: Array) -> void:
	var ui := world._ui()
	if ui == null:
		for pair: Array in pairs:
			GameState.notify(String(pair[1]))
		return
	var done := KalafatWorld.SceneDone.new()
	ui.play_scene(world._lines(pairs), done.fire)
	await done.fired

func _scene_done(flag: String) -> void:
	_scene_on = false
	world.set_flag(flag)
	sync()
	world.capture_player_position()
	GameState.save_game(false)
	var refresh := world._ui()
	if refresh != null:
		refresh.refresh_location()
	GameState.notify(status())

func homecoming() -> void:
	var ui := world._ui()
	if _scene_on or (ui != null and ui.scene_playing()):
		return
	_scene_on = true
	world.move_player(world._walkable(world.marker("party_pad")))
	_place("home")
	await _say(HOME_LINES)
	if not is_inside_tree() or not _scene_on:
		return
	world.move_player(world._walkable(world.marker("seat_mc") + Vector2(0, 14)))
	_place("feast")
	world.screen_flash(Color.BLACK, 0.6, 0.2)
	await _say(FEAST_LINES)
	if not is_inside_tree() or not _scene_on:
		return
	_scene_done(HOME_FLAG)

func talk_to_dvornik() -> void:
	var ui := world._ui()
	if ui != null and ui.scene_playing():
		return
	var choices: Array = []
	for topic: String in DVORNIK_TOPICS:
		var entry: Array = DVORNIK_TOPICS[topic]
		choices.append({"label": String(entry[0]) + ("  (heard)" if heard(topic) else ""), "action": ask_dvornik.bind(topic)})
	choices.append({"label": "Leave him"})
	var opening: Array = DVORNIK_FIRST if DVORNIK_TOPICS.keys().all(func(t: String) -> bool: return not heard(t)) else [["Dvornik", "Back again. I've nowhere to be."]]
	world._scene(world._lines(opening), Callable(), choices)

func ask_dvornik(topic: String) -> void:
	world.set_flag(HEARD + topic)
	world.capture_player_position()
	GameState.save_game(false)
	world._scene(world._lines(DVORNIK_TOPICS[topic][1]), func() -> void:
		var refresh := world._ui()
		if refresh != null:
			refresh.refresh_location())

func plan() -> void:
	var ui := world._ui()
	if _scene_on or (ui != null and ui.scene_playing()):
		return
	_scene_on = true
	_place("plan")
	var lines: Array = PLAN_LINES.duplicate()
	if heard("admins"):
		lines.insert(5, PLAN_ADMINS_LINE)
	await _say(lines)
	if not is_inside_tree() or not _scene_on:
		return
	_scene_done(PLAN_FLAG)
