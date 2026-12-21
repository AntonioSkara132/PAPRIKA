class_name PhoenixAftermath
extends Node

## After the flagship (the author's outline, docs/story/after_the_flagship.md,
## approved 2026-12-21). It starts when the boarding of Sevina's flagship is
## over (FlagshipWorld.DONE_FLAG): the fleet is home in Phoenix with the
## captured flagship.
##
## Each step a flag, saved when it ends, so a load picks up from there:
##  1. HOME_FLAG: the fleet comes in at the spaceport (HOME_LINES), and that
##     night the feast in the banquet hall (FEAST_LINES): Malko's toast, Bojko's
##     new flagship; then Zuckrov's warning to Olgra and the MC (a year, two at
##     best) and Olgra's answer, "Then we don't wait for them". She sends the MC
##     to see Dvornik and to the council chamber.
##  2. Optional, any time after: Dvornik, Breecia's prisoner, in the middle cell
##     under the arena (Zuckrov's old cell). Talking to him gives three
##     questions (DVORNIK_TOPICS): the Admins (about fifty left, none can be
##     made since the Block was destroyed), the First Kizaru (the strongest
##     soldier in the world, a Light Sword that cuts cruisers), and the Saint
##     Confederation (conquered without the loss of a ship). Each heard is a
##     flag ("aftermath_heard_<topic>").
##  3. PLAN_FLAG: the council chamber's chair (cn_seat_mc): the plan. Strike
##     before the Second Fleet is rebuilt, ally with Engineeria and the
##     Cauliflower Confederation; the Breecians patch the ships; the Lastans
##     take Breecia's answer home to the Board. What Dvornik told adds a line.
##     The journey home is not built yet: the Lasta's door says so.
## Donat, Opto and Olgra are the party's bodies here (PhoenixWorld._sync_party);
## the others are figures shown only while their scene plays (as in
## PhoenixFleetHome), and Dvornik stands in his cell from step 1 on.

const START := FlagshipWorld.DONE_FLAG
const HOME_FLAG := "aftermath_feast_done"
const PLAN_FLAG := "aftermath_plan_done"
const HEARD := "aftermath_heard_"
const ART := "res://assets/art/phoenix/"
## The figures: id -> [name, art].
const FIGURES := {
	"malko": ["Malko", ART + "malko.png"],
	"bojko": ["Bojko", ART + "bojko.png"],
	"stipki": ["Štipki", ART + "stipki.png"],
	"zuckrov": ["Zuckrov", ART + "council_zuckrov.png"],
	"veki": ["Veki", "res://assets/art/iskra/npcs/veki.png"],
}
## Where each stands, scene by scene: marker, and an offset from it.
const PLACES := {
	"home": {"malko": ["party_pad", Vector2(-40, -6)], "bojko": ["party_pad", Vector2(40, -6)], "veki": ["party_pad", Vector2(0, -26)]},
	"feast": {"malko": ["seat_malko", Vector2.ZERO], "bojko": ["seat_bojko", Vector2.ZERO], "stipki": ["seat_stipki", Vector2.ZERO],
		"zuckrov": ["seat_general", Vector2.ZERO], "veki": ["seat_veki", Vector2.ZERO]},
	"plan": {"malko": ["cn_seat_malko", Vector2.ZERO], "bojko": ["cn_seat_bojko", Vector2.ZERO], "stipki": ["cn_seat_stipki", Vector2.ZERO],
		"zuckrov": ["cn_zuckrov", Vector2.ZERO]},
}
## Dvornik's cell: the middle one of the three under the arena.
const DVORNIK_AT := Vector2(312, 1846)
const DVORNIK_ART := "res://assets/art/dvornik/dvornik_plain.png"

const HOME_LINES := [
	["", "The fleet comes down over Phoenix's harbour. Behind Bojko's flagship, on cables, comes Sevina's, scorched and silent, her turrets dark. The whole city is on the roofs."],
	["Veki", "Phoenix! Listen to them. Nobody has ever cheered the Lasta before. I could get used to it."],
	["Bojko", "Look at her. Gregorio's dream, towed home by a Lastan hook. I'll have her flying by spring."],
	["Malko", "Tonight the palace eats. All of it. Lastans, that means you first."],
]
const FEAST_LINES := [
	["", "That night the banquet hall is full: officers, crews, the dancers back on the floor. Bojko has had the Republic's flag from the flagship hung over the roast."],
	["Malko", "(Standing, his cup raised.) To the Lastans! Who came to Breecia for a visit and stayed for a war."],
	["Bojko", "And to my new flagship. Gregorio always wanted one of hers. I'll take good care of it."],
	["Donat", "Until somebody lands a hook in it."],
	["Opto", "I'd like it noted that my shield stopped a Banishing knife. Nobody has noted it yet."],
	["", "Štipki fills the MC's cup with the clear drink from home, without a word, and nods."],
	["", "Later, when the music is loud, Zuckrov leaves his plate untouched and comes to stand by Olgra and the MC."],
	["Zuckrov", "Don't let them hear this tonight. But it buys us a year. Two, if the Republic is slow, and it is never slow."],
	["Zuckrov", "They build a fleet, they send a fleet. That was the Second. There is a First, and a Third on Engineeria's border, and yards at Papus that never stop."],
	["Olgra", "Then we don't wait for them."],
	["Olgra", "Tomorrow, the council chamber. Bring the Lastans. And someone should hear what Dvornik has to say for himself; he's in the cells under the arena."],
	["Zuckrov", "In my old cell. (He almost smiles.) Nine years. I hope he likes the view."],
]
const DVORNIK_FIRST := [
	["", "Dvornik sits on the bench in the middle cell, his plain coat filthy, the pale patch where his badge was gone grey."],
	["Dvornik", "The Brine. Come to gloat? She did enough of that on her way out."],
]
const DVORNIK_TOPICS := {
	"admins": ["The Admins", [
		["Dvornik", "You want something worth the walk down here? Count us. There are about fifty Admins left in the Republic. Fifty. And never one more."],
		["Dvornik", "The Block made Admins; its power named every one of us. The Block is gone, destroyed, and nobody has found another way. Every Admin you beat on that ship is one the Republic can't replace."],
	]],
	"first": ["The First Kizaru", [
		["Dvornik", "Sevina? Sevina is the polite one. The First Kizaru commands the First Fleet. The strongest soldier in the world, and I've met every man who'd argue."],
		["Dvornik", "He carries a Light Sword. I watched him cut a cruiser in two with one swing. One."],
	]],
	"saints": ["The Saint Confederation", [
		["Dvornik", "Where is the First Fleet? It has always been on the Saint Confederation's front. Had been."],
		["Dvornik", "He took the whole Confederation. Its army is gone, and he didn't lose a single ship doing it. When he's done counting prisoners, he'll want something new to do."],
	]],
}
const PLAN_LINES := [
	["", "In the council chamber the map table is covered in Zuckrov's papers. Olgra sits in Gregorio's chair for the first time."],
	["Olgra", "So. A year, maybe two, before the Republic comes back. Ideas."],
	["Zuckrov", "We strike before the Second Fleet is rebuilt. Not after. Their yards at Papus, their stations, while they're thin."],
	["Bojko", "With what? We have one flagship more than we had, and a fleet full of holes."],
	["Malko", "Not alone, then."],
	["You", "Engineeria. Their Board sent us here to learn how you fight, and whether you'd talk of an alliance."],
	["Olgra", "Then take them our answer: Breecia will. Tell their Board what you saw over Phoenix."],
	["Opto", "And the Cauliflower Confederation. Iva Most will want to hear it. Their fleet is small, but every ship counts."],
	["Zuckrov", "Engineeria's fleet is the strongest this side of the Republic. With it beside ours, the Second Fleet never sails again."],
	["Bojko", "Then the Lastans fly, and we patch. Every dock in Breecia works day and night from tomorrow."],
	["Olgra", "Go home, Lastans. Bring us Engineeria."],
]
## Added to the plan when the MC has heard Dvornik on the Admins.
const PLAN_ADMINS_LINE := ["Malko", "Dvornik talked. Fifty Admins left in the whole Republic, and no way to make more."]

var world: PhoenixWorld
var figures: Dictionary = {}
var dvornik: StationStaff
var _scene_on := false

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
		return "Breecia will ally with Engineeria. The Lastans are to fly home to the Board with Breecia's answer; the journey is not built yet."
	if world.has_flag(HOME_FLAG):
		var left := DVORNIK_TOPICS.keys().filter(func(t: String) -> bool: return not heard(t)).size()
		var cells := " Dvornik is in the cells under the arena (%d questions left)." % left if left > 0 else " Dvornik, in the cells under the arena, has nothing more to tell."
		return "The council meets in the council chamber, up the great hall's stairs: take your seat when ready." + cells
	return "The fleet is home in Phoenix with Sevina's flagship."

## Who a line points the camera at while a scene plays, or null.
func focus(speaker: String) -> Node2D:
	if speaker == "Dvornik" and is_instance_valid(dvornik) and dvornik.visible:
		return dvornik
	if not _scene_on:
		return null
	match speaker:
		"Olgra":
			return world.party_olgra if is_instance_valid(world.party_olgra) else null
		"Donat":
			return world.party_donat if is_instance_valid(world.party_donat) else null
		"Opto":
			return world.party_opto if is_instance_valid(world.party_opto) else null
		"You":
			return world.player
	for id: String in FIGURES:
		if String(FIGURES[id][0]) == speaker and (figures[id] as Node2D).visible:
			return figures[id]
	return null

func sync() -> void:
	if not _scene_on:
		for id: String in figures:
			(figures[id] as Node2D).visible = false
	if is_instance_valid(dvornik):
		world._show(dvornik, started() and world.has_flag(HOME_FLAG))

func stop() -> void:
	_scene_on = false
	sync()

## After a load or the arrival: the homecoming and feast if they have not been
## played; otherwise nothing waits, the player goes to the cells or the chamber.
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
		GameState.notify(status())
		return true
	return false

func talk_companion(_id: String) -> bool:
	return false

# ---------- scenes ----------

func _place(scene: String) -> void:
	for id: String in figures:
		var at: Array = PLACES[scene].get(id, [])
		var figure := figures[id] as Node2D
		figure.visible = not at.is_empty()
		if figure.visible:
			figure.global_position = world._walkable(world.marker(String(at[0])) + (at[1] as Vector2))
			figure.z_index = 100 + int(figure.global_position.y)

func _say(pairs: Array) -> void:
	var ui := world._ui()
	if ui == null:
		for pair: Array in pairs:
			GameState.notify(String(pair[1]))
		return
	var done := KalafatWorld.SceneDone.new()
	ui.play_scene(world._lines(pairs), done.fire)
	await done.fired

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
	_scene_on = false
	world.set_flag(HOME_FLAG)
	sync()
	world.capture_player_position()
	GameState.save_game(false)
	var refresh := world._ui()
	if refresh != null:
		refresh.refresh_location()
	GameState.notify(status())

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
		lines.insert(4, PLAN_ADMINS_LINE)
	await _say(lines)
	if not is_inside_tree() or not _scene_on:
		return
	_scene_on = false
	world.set_flag(PLAN_FLAG)
	sync()
	world.capture_player_position()
	GameState.save_game(false)
	var refresh := world._ui()
	if refresh != null:
		refresh.refresh_location()
	GameState.notify(status())
