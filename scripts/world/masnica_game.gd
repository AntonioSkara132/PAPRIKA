class_name MasnicaGame
extends Node

## The night of the coil, its beginning: Mašnica has borrowed Donat (docs/story/after_the_flagship.md,
## "Mašnica's game"). A child of DijkhavenWorld (`presents`), which asks it before `jobs`.
##
## The night: "Wait for the night" in the tavern once the engine works are open and the warning is
##   heard (NIGHT_FLAG). The city goes dark, most people go home, Donat is gone, and a ribbon runs
##   from the tavern to the gift shop, whose door now opens (area "wrap").
## Rounds 1 and 2 (MasnicaPuzzles): tags, then ribbons and one question. The right present ends the
##   round; a wrong one gives a bow, a trap (fight "masnica_trap") and then a new puzzle.
## Round 3: seven like presents change places. The one Donat is in slides while empty ones bounce.
##   At one of the swaps (_switch_swap) it passes behind her seat, and he goes over into the seat:
##   the seat bumps and has air holes from then on, and his present bounces like the others. All
##   the presents on the floor are wrong; for each one opened she says how many steps he is from it.
## Three bows, or a knockout in a trap: wrapped (_wrapped), half health, and the round again.
## The last fight (fight "masnica", MasnicaBoss): six presents, one of them (`link`) tied to her
##   paper. Cutting that one's ribbon opens her for a while; a wrong one is a trap.
##   Part 1: the linked one hops with her, others late or by themselves. Part 2: all hop with her,
##   and only the linked one shudders each time she is hit. Part 3: Donat is loose and fights; she
##   hides in a present, the presents change places, and that present has to be cut in time.
##   A knockout starts the part again.
## Flags keep the night, the rounds won and how many wrong presents were opened (each of those is
## one more biting present in the last fight). Bows and the puzzle itself are not saved.

const NIGHT_FLAG := "dijkhaven_coil_night"
const MET_FLAG := "dijkhaven_masnica_met"
const ROUND_FLAG := "dijkhaven_masnica_round_%d"
const WRONG_FLAG := "dijkhaven_masnica_wrong_%d"
const DONE_FLAG := "dijkhaven_masnica_done"
const TRAP := "masnica_trap"
const FINALE := "masnica"
const ART := "res://assets/art/dijkhaven/gifts/%s.png"
const HER_ART := "res://assets/art/dijkhaven/people/masnica.png"
const DONAT_ART := "res://assets/art/smokva/donat.png"
const NIGHT_FOLK := ["kroon", "guard_1", "guard_2", "guard_3", "guard_4", "lamplighter", "angler", "innkeeper", "corrie", "huib", "bram", "fenna", "joost", "joost_lasta", "veki"]
const GLOWS := ["dijk_lamp_1_at", "dijk_lamp_2_at", "dijk_lamp_3_at", "dijk_lamp_4_at", "dijk_lamp_5_at", "dijk_lamp_6_at", "dijk_tavern_at", "dijk_gifts_at", "dijk_kroon_at", "dijk_works_at", "dijk_forge_at", "dijk_food_at", "dijk_clothes_at"]
const PAPERS := ["red", "blue", "green", "yellow", "purple", "white"]
const BOWS_TO_LOSE := 3
## Her steps, in pixels: how she tells the distance in round 3.
const STEP := 22.0
const SWAPS := 14
const SWAP_SECONDS := Vector2(0.6, 0.3)      # the first swap, the last
const BEHIND_SECONDS := 0.8
const BEHIND := Vector2(260, 116)            # behind the seat, in the room
const FIGHT_BOXES := [Vector2(110, 182), Vector2(165, 232), Vector2(228, 252), Vector2(296, 252), Vector2(358, 232), Vector2(412, 182)]
const RIBBON_PRESSES := 6
const RIBBON_SECONDS := 4.0
const COMPANION_SECONDS := 2.0
const CUT_WAIT := 2.5
const TIE_SECONDS := 3.0
const MAX_SNAPPERS := 4
const HIDE_SWAPS := 9
const HIDE_SECONDS := Vector2(0.55, 0.36)
const HIDE_CUT_SECONDS := 8.0
## A wrong ribbon in part 3 takes this much of the time to cut the right one.
const WRONG_CUT_SECONDS := 3.0
const HIDE_REST := 4.0
const PURSE := 400

var world: DijkhavenWorld
var rng := RandomNumberGenerator.new()
var puzzle: Dictionary = {}
## The round whose presents lie on the floor: 1 to 3, 0 for none.
var laid := 0
var boxes: Array[GiftBox] = []
var names: Array = []
var bows := 0
## Round 2: {"box", "question", "yes"} once the question is asked.
var asked: Dictionary = {}
## The tags read (box index -> true) and the player's marks on the notes ("", "true", "lie").
var read: Dictionary = {}
var marks: Dictionary = {}
## Round 3: box index -> her steps from it to him.
var steps: Dictionary = {}
var shuffling := false
var hidden_in := -1                 # round 3: the box he started in
var in_seat := false
var her: Sprite2D
var seat_lid: Sprite2D
var seat_body: Sprite2D
var seat_holes: Sprite2D
var boss: MasnicaBoss
var link := -1
var part := 1
var loose := false                  # Donat, in the last fight
var hiding := ""                    # part 3: "", "moving", "waiting", "resting"
var notes: MasnicaNotes

var _staying := false               # Donat is still at the table while the night begins
var _wrong_in_round := 0
var _tag_told := false
var _talks: Dictionary = {}
var _slots: Array[Vector2] = []
var _swaps: Array[Dictionary] = []
var _swap_t := 0.0
var _swap_done := 0
var _switch_swap := -1
var _sheets: Array[Sprite2D] = []
var _seat_t := 0.0
var _trail: Array[Node2D] = []
var _glow_layer: CanvasLayer
var _shade: ColorRect
var _bow_mark: Node2D
var _tied: Node2D
var _down: Sprite2D
var _wraps: Array[Dictionary] = []  # {"node", "sprite", "left"}
var _presses := 0
var _opto_tied := false
var _later: Array[Dictionary] = []  # {"left", "do"}
var _cut_wait := 0.0
var _own_hop := 1.0
var _own_shudder := 0.8
var _hide_left := 0.0
var _count := 0

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "Presents"
	rng.randomize()
	world._spot("night", "Wait for the night", "inn_night_at")
	world._spot("presents_her", "Talk to Mašnica", "wrap_seat_at")
	world.spots["presents_her"].position += Vector2(0, 8)
	world._spot("cut_opto", "Cut Opto loose", "wrap_opto_at")
	world.spots["cut_opto"].visible = false
	world._spot("wrap_out", "Go out", "wrap_door_at")
	var seat := world.marker("wrap_seat_at")
	seat_body = GiftBox._sprite(load(ART % "seat_body"), seat + Vector2(-29, -40))
	seat_lid = GiftBox._sprite(load(ART % "seat_lid"), seat + Vector2(-29, -40))
	seat_holes = GiftBox._sprite(load(ART % "seat_holes"), Vector2(33, 4))
	seat_lid.add_child(seat_holes)
	her = GiftBox._sprite(load(HER_ART), seat + Vector2(-12, -66))
	for sprite: Sprite2D in [seat_body, seat_lid, her]:
		sprite.z_index = 100 + int(seat.y)
		world.actors_root.add_child(sprite)
	_tied = _tied_donat()
	_down = GiftBox._sprite(load(ART % "masnica_down"), Vector2.ZERO)
	_down.visible = false
	world.actors_root.add_child(_down)
	_shade = ColorRect.new()
	_shade.color = Color(0.05, 0.04, 0.09, 0.0)
	_shade.size = Vector2(640, 360)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 3
	layer.add_child(_shade)
	add_child(layer)
	_add_glows()
	sync()

func has(id: String) -> bool:
	return world.has_flag(id)

func night() -> bool:
	return has(NIGHT_FLAG)

func done() -> bool:
	return has(DONE_FLAG)

## Donat is with her: nobody's companion.
func donat_away() -> bool:
	return night() and not done() and not loose and not _staying

## The round to play: 1 to 3, and 4 for the last fight.
func round_now() -> int:
	for n in [1, 2, 3]:
		if not has(ROUND_FLAG % n):
			return n
	return 4

func wrong_count() -> int:
	return [1, 2, 3].filter(func(n: int) -> bool: return has(WRONG_FLAG % n)).size()

func in_room() -> bool:
	return world.area == "wrap"

func at(local: Vector2) -> Vector2:
	return world.marker("wrap_rect_origin") + local

# ---------- who and what is where ----------

func sync() -> void:
	if her == null:
		return
	var dark := night()
	world.spots["night"].visible = not dark and has(DijkhavenJobs.WORKS_FLAG) and has(DijkhavenJobs.WARNED_FLAG) and world.jobs.fight == "" and not world.jobs.riding
	for id: String in world.folk:
		if dark:
			world.folk[id].visible = NIGHT_FOLK.has(id) and (id != "joost" or not has(DijkhavenJobs.JOOST_HIDING)) and (id != "joost_lasta" or has(DijkhavenJobs.JOOST_HIDING)) and (id != "veki" or not has(DijkhavenJobs.BLOCKADE_FLAG))
	if dark:
		for id in ["boat", "plant"]:
			world.spots[id].visible = false
		world.spots["gifts"].text = "Look at the shutters" if done() else "Follow the ribbon in"
	var away := donat_away()
	var donat := world.party_donat
	if away == (donat.process_mode != Node.PROCESS_MODE_DISABLED):
		donat.process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT
		donat.visible = not away
		world.party.set_playable(donat, not away)
	if dark and not done() and not _staying:
		_lay_trail()
	else:
		_clear_trail()
	var fighting: bool = world.jobs.fight == FINALE
	her.visible = dark and not done() and not fighting
	world.spots["presents_her"].visible = her.visible
	seat_holes.visible = in_seat
	_tied.visible = fighting and not loose
	tint()

## The night over the city: only outside, the rooms have their own lamps.
func tint() -> void:
	var on := night() and world.area == "dijk"
	if world.night_material != null:
		world.night_material.set_shader_parameter("night", 1.0 if on else 0.0)
	if _glow_layer != null:
		_glow_layer.visible = on

func _add_glows() -> void:
	# Over the colour filter, or the filter would turn their light blue too.
	_glow_layer = CanvasLayer.new()
	_glow_layer.name = "Lamps"
	_glow_layer.layer = 2
	_glow_layer.follow_viewport_enabled = true
	add_child(_glow_layer)
	var fade := GradientTexture2D.new()
	fade.width = 96
	fade.height = 96
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1.0, 0.72, 0.34, 0.5), Color(1.0, 0.55, 0.2, 0.0)])
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for id: String in GLOWS:
		var glow := Sprite2D.new()
		glow.texture = fade
		glow.material = add
		glow.position = world.marker(id) + Vector2(0, -14)
		_glow_layer.add_child(glow)

## Her ribbon from the table to the tavern's door, and from there across the city to her shop.
func _lay_trail() -> void:
	if not _trail.is_empty():
		return
	for ends: Array in [["inn_night_at", "inn_door_at"], ["dijk_tavern_at", "dijk_gifts_at"]]:
		var path := PackedVector2Array([world.marker(ends[0])])
		path.append_array(world.tiled_loader.get_walk_path(world.marker(ends[0]), world.marker(ends[1])))
		path.append(world.marker(ends[1]))
		var line := Line2D.new()
		line.width = 2.0
		line.default_color = Color("d8323c")
		line.points = path
		line.z_index = 2
		world.actors_root.add_child(line)
		_trail.append(line)
		var since := 40.0
		for i in range(1, path.size()):
			since += path[i].distance_to(path[i - 1])
			if since >= 80.0:
				since = 0.0
				var knot := Sprite2D.new()
				knot.texture = load(ART % "bow")
				knot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				knot.position = path[i]
				knot.z_index = 3
				world.actors_root.add_child(knot)
				_trail.append(knot)

func _clear_trail() -> void:
	for node in _trail:
		if is_instance_valid(node):
			node.queue_free()
	_trail.clear()

func _tied_donat() -> Node2D:
	var node := Node2D.new()
	node.name = "TiedDonat"
	node.position = at(Vector2(214, 122))
	node.z_index = 100 + int(node.position.y)
	node.add_child(GiftBox._sprite(load(DONAT_ART), Vector2(-12, -36)))
	node.add_child(GiftBox._sprite(load(ART % "wrap_small"), Vector2(-8, -12)))
	node.visible = false
	world.actors_root.add_child(node)
	return node

## After a load: no fight, nothing on the floor.
func reset() -> void:
	loose = false
	_staying = false
	bows = 0
	_clear_room()
	_shade.color.a = 0.0
	sync()

func _clear_room() -> void:
	_clear_fight()
	for box in boxes:
		if is_instance_valid(box):
			box.queue_free()
	boxes.clear()
	for sheet in _sheets:
		if is_instance_valid(sheet):
			sheet.queue_free()
	_sheets.clear()
	_swaps.clear()
	shuffling = false
	in_seat = false
	laid = 0
	puzzle = {}
	asked = {}
	read = {}
	marks = {}
	steps = {}
	if is_instance_valid(notes):
		notes.close()
	_seat_guest(false)
	seat_holes.visible = false
	her.position = world.marker("wrap_seat_at") + Vector2(-12, -66)
	_down.visible = false
	_show_bows()

func status_text() -> String:
	if done():
		return world.jobs.coil_status()
	if not in_room():
		return "Donat is gone. Follow the red ribbon."
	if world.jobs.fight != "":
		return "Mašnica's packing room." if world.jobs.fight == FINALE else "Get rid of what was in the present."
	return "Find Donat: %d of 3. Bows on you: %d of %d." % [mini(3, round_now() - 1), bows, BOWS_TO_LOSE]

# ---------- talks and spots, before the jobs' ----------

func talk_to(id: String) -> bool:
	if not night() or world.jobs.fight != "" or world.jobs.riding:
		return false
	if id == "joost_lasta":
		return false
	var talks: Dictionary = MasnicaLines.NIGHT_TALKS
	if done() and MasnicaLines.NIGHT_AFTER.has(id):
		talks = MasnicaLines.NIGHT_AFTER
	if talks.has(id):
		_next("night_" + id, talks[id], world.folk.get(id))
	return true

## A companion's own talk; true when it is this part's.
func companion_talk(id: String) -> bool:
	if not night() or world.jobs.fight != "":
		return false
	if shuffling:
		return true
	if id == "donat":
		_next("donat", MasnicaLines.DONAT_AFTER)
	elif done():
		return false
	elif in_room() and laid > 0:
		_opto_menu()
	else:
		_next("opto_street", MasnicaLines.OPTO_STREET)
	return true

func use_spot(id: String) -> bool:
	if id == "cut_opto" and _opto_tied:
		_free_opto()
		return true
	if world.jobs.fight.begins_with(FINALE):
		return true
	match id:
		"night":
			_say(MasnicaLines.NIGHT_ASK, Callable(), [{"label": "Wait for the night", "action": func() -> void: start_night.call_deferred()}, {"label": "Not yet"}])
			return true
		"wrap_out":
			if shuffling:
				GameState.notify(MasnicaLines.BUSY)
				return true
			_clear_room()
			world.enter("dijk", "dijk_gifts_at")
			return true
		"presents_her":
			her_menu()
			return true
	if not night():
		return false
	match id:
		"gifts":
			if done():
				_say(MasnicaLines.AFTER_DOOR)
			else:
				world.enter("wrap", "wrap_mc_at")
				arrive()
			return true
		"argue":
			_next("night_corrie", MasnicaLines.NIGHT_TALKS["corrie"])
			return true
		"mill":
			if not world.jobs.done("mill") and not done():
				_say(MasnicaLines.MILL_LATER)
				return true
			return not world.jobs.done("mill")
	return false

func _next(who: String, talks: Array, talker: Node2D = null) -> void:
	var count: int = _talks.get(who, 0)
	_talks[who] = count + 1
	_say(talks[count % talks.size()], Callable(), [], talker)

## Plays lines; a first item "*name" is a stage direction: it calls _stage and nobody speaks.
func _say(lines: Array, finished: Callable = Callable(), choices: Array = [], talker: Node2D = null) -> void:
	var out: Array = []
	for line: Array in lines:
		var who := String(line[0])
		if who == "*count":
			out.append(["Mašnica", "%s of the tags %s the truth. The others lie." % [MasnicaLines.NUMBERS[puzzle["k"]], "tells" if puzzle["k"] == 1 else "tell"]])
		elif who.begins_with("*"):
			out.append(["", line[1], func() -> void: _stage(who.substr(1))])
		else:
			out.append(line)
	world._play(out, finished, choices, talker)

func _stage(what: String) -> void:
	match what:
		"gone":
			_staying = false
			sync()
		"peek":
			for box in boxes:
				box.holes.visible = true
			boxes[hidden_in].open(load(DONAT_ART))
		"found":
			boxes[puzzle["answer"]].open(load(DONAT_ART))
		"drop":
			boxes[puzzle["answer"]].show_guest(null)
		"seat":
			her.position = at(Vector2(300, 102))
			seat_lid.rotation = 0.35
			seat_lid.position += Vector2(18, -6)
			_seat_guest(true)
		"tie":
			_seat_guest(false)
			world.jobs.sync()
			_tied.visible = true
		"loose":
			_free_donat()
		"down":
			if is_instance_valid(boss):
				_down.position = boss.global_position + Vector2(-20, -22)
				_down.z_index = 100 + int(boss.global_position.y)
				boss.visible = false
			_down.visible = true
		"black":
			_fade(1.0)
		"light":
			_fade(0.0)

func _seat_guest(on: bool) -> void:
	var guest := seat_body.get_node_or_null("Guest") as Sprite2D
	if guest == null and on:
		guest = GiftBox._sprite(load(DONAT_ART), Vector2(17, -15))
		guest.name = "Guest"
		guest.region_enabled = true
		guest.region_rect = Rect2(0, 0, 24, 28)
		seat_body.add_child(guest)
	if guest != null:
		guest.visible = on
	if not on:
		seat_lid.position = world.marker("wrap_seat_at") + Vector2(-29, -40)
		seat_lid.rotation = 0.0

func _fade(to: float) -> void:
	create_tween().tween_property(_shade, "color:a", to, 0.35)

# ---------- the night ----------

func start_night() -> void:
	if night():
		return
	world.party.select(0)
	_staying = true
	world.set_flag(NIGHT_FLAG)
	world.jobs.sync()
	_shade.color.a = 1.0
	_fade(0.0)
	_say(MasnicaLines.NIGHT, func() -> void:
		_staying = false
		world.jobs.sync()
		world._save()
		GameState.notify(status_text()))

# ---------- the room ----------

## Into her packing room, or back in it after a load.
func arrive() -> void:
	if done() or not in_room():
		return
	world.jobs.sync()
	if not has(MET_FLAG):
		_say(MasnicaLines.INTRO + MasnicaLines.RULES, func() -> void:
			world.set_flag(MET_FLAG)
			world._save()
			lay_round(false))
	elif round_now() == 4:
		start_finale(1, MasnicaLines.FINALE_BACK + MasnicaLines.FINALE)
	else:
		_say(MasnicaLines.BACK, func() -> void: lay_round(true))

## Puts the round's presents down. `again`: a new puzzle in a round already explained.
func lay_round(again: bool) -> void:
	_clear_room()
	var number := round_now()
	if number > 3:
		return
	laid = number
	if not again:
		_wrong_in_round = 0
	var count: int = [5, 6, 7][number - 1]
	names = []
	var ribbons: Array = []
	if number < 3:
		puzzle = MasnicaPuzzles.pick(["count", "ribbon"][number - 1], rng)
		names = PAPERS.slice(0, count)
		for i in range(names.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var kept: String = names[i]
			names[i] = names[j]
			names[j] = kept
		ribbons = puzzle.get("ribbons", [])
	else:
		hidden_in = 3 if not again else rng.randi_range(1, 5)
	_slots.clear()
	for i in count:
		var d := i - (count - 1) / 2.0
		_slots.append(at(Vector2(260 + d * 52.0, 214 - 3.0 * d * d)))
		var box := GiftBox.create(i, "purple" if number == 3 else names[i], "red" if ribbons.is_empty() else ribbons[i], _slots[i])
		_add_box(box)
	world._refresh_status()
	var lines: Array = [MasnicaLines.AGAIN_1 if again else MasnicaLines.ROUND_1, MasnicaLines.AGAIN_2 if again else MasnicaLines.ROUND_2, MasnicaLines.AGAIN_3 if again else MasnicaLines.ROUND_3][number - 1]
	_say(lines, func() -> void:
		if number == 3:
			_start_shuffle()
		else:
			_offer_boxes("game"))

func _add_box(box: GiftBox) -> void:
	box.used.connect(use_box)
	world.actors_root.add_child(box)
	box.offer("")
	boxes.append(box)

func _offer_boxes(what: String) -> void:
	for box in boxes:
		box.offer("" if box.opened and what == "game" else what)

func use_box(box: GiftBox) -> void:
	if world._scene_on or shuffling:
		return
	if box.mode == "cut":
		cut(box)
	elif box.mode == "game" and world.jobs.fight == "":
		look_at(box)

## The menu of a present: its tag, and what can be done with it.
func look_at(box: GiftBox) -> void:
	var choices: Array = [{"label": "Open it", "action": func() -> void: open_box.call_deferred(box.index)}]
	var lines: Array = []
	if laid < 3:
		read[box.index] = true
		lines = [["", "The %s present%s. The tag says: \"%s\"" % [box.paper, "" if laid == 1 else ", with a %s ribbon" % box.ribbon, MasnicaPuzzles.says(puzzle["tags"][box.index], names)]]]
		if not _tag_told:
			_tag_told = true
			lines += MasnicaLines.FIRST_TAG
	else:
		lines = [["", "A purple present with a red ribbon and air holes in the lid. It has six sisters."]]
	if laid == 2 and asked.is_empty():
		choices.append({"label": "Ask it your one question", "action": func() -> void: _question_menu.call_deferred(box.index)})
	choices.append({"label": "Knock on it", "action": func() -> void: _knock.call_deferred()})
	choices.append({"label": "Leave it"})
	_say(lines, Callable(), choices)

func _knock() -> void:
	var count: int = _talks.get("knock", rng.randi_range(0, 5))
	_talks["knock"] = count + 1
	_say([["", MasnicaLines.KNOCKS[count % MasnicaLines.KNOCKS.size()]]])

func _question_menu(index: int) -> void:
	var choices: Array = []
	for question: String in MasnicaPuzzles.QUESTIONS:
		choices.append({"label": MasnicaPuzzles.QUESTION_TEXT[question], "action": func() -> void: ask.call_deferred(index, question)})
	choices.append({"label": "Wait, let me think"})
	_say([["", "You bend down to the %s present. What do you ask?" % names[index]]], Callable(), choices)

## The one question of round 2.
func ask(index: int, question: String) -> void:
	if laid != 2 or not asked.is_empty():
		return
	var yes := MasnicaPuzzles.answer(question, index, puzzle["answer"], puzzle["honest"], puzzle["ribbons"])
	asked = {"box": index, "question": question, "yes": yes}
	boxes[index].shudder()
	_say([["You", MasnicaPuzzles.QUESTION_TEXT[question].trim_prefix("\"").trim_suffix("\"")], ["", MasnicaLines.YES if yes else MasnicaLines.NO]] + MasnicaLines.DEAF)

func open_box(index: int) -> void:
	if boxes.is_empty() or boxes[index].opened or shuffling:
		return
	if laid < 3 and index == int(puzzle["answer"]):
		_offer_boxes("")
		_say(MasnicaLines.FOUND_1 if laid == 1 else MasnicaLines.FOUND_2, func() -> void: _round_won())
	else:
		_wrong(index)

func _round_won() -> void:
	world.set_flag(ROUND_FLAG % laid)
	bows = 0
	world._save()
	lay_round(false)

func her_menu() -> void:
	if shuffling:
		GameState.notify(MasnicaLines.BUSY)
		return
	if laid == 0:
		if round_now() < 4:
			lay_round(false)
		return
	_say([["Mašnica", "(She leans down from her seat.) Yes?"]], Callable(), [
		{"label": "The rules again", "action": func() -> void: _say.call_deferred(MasnicaLines.RULES + _round_rules())},
		{"label": "\"Where is he?\"", "action": func() -> void: _say.call_deferred(MasnicaLines.WHERE[laid])},
		{"label": "\"What's in the one you're sitting on?\"", "action": func() -> void: _say.call_deferred(MasnicaLines.SEAT_ASK[laid])},
		{"label": "\"Open the one you're sitting on.\"", "action": func() -> void: open_seat.call_deferred()},
		{"label": "Never mind"},
	])

func _round_rules() -> Array:
	match laid:
		1: return MasnicaLines.ROUND_1
		2: return MasnicaLines.ROUND_2.slice(1)
	return [MasnicaLines.ROUND_3[-1]]

func open_seat() -> void:
	if laid == 3 and in_seat:
		_offer_boxes("")
		_say(MasnicaLines.FOUND_3, func() -> void:
			world.set_flag(ROUND_FLAG % 3)
			bows = 0
			_show_bows()
			world._save()
			start_finale(1, MasnicaLines.FINALE))
		return
	_mark_wrong()
	_say(MasnicaLines.SEAT_WRONG, func() -> void:
		if bows >= BOWS_TO_LOSE:
			_wrapped())

func _mark_wrong() -> void:
	bows += 1
	_wrong_in_round += 1
	if wrong_count() < 3:
		world.set_flag(WRONG_FLAG % (wrong_count() + 1))
	_show_bows()
	world._refresh_status()

func _wrong(index: int) -> void:
	_mark_wrong()
	boxes[index].open()
	boxes[index].offer("")
	var lines: Array = []
	if laid == 3:
		steps[index] = roundi(boxes[index].position.distance_to(world.marker("wrap_seat_at")) / STEP)
		lines = [["", "The lid comes off. Paper."], ["Mašnica", "Empty! I'll be nice: he's %d steps away from that one. My steps." % steps[index]]]
	if bows >= BOWS_TO_LOSE:
		_offer_boxes("")
		_say((lines if laid == 3 else [["", "The lid flies off. It isn't Donat."]]) + [["Mašnica", "And that's three bows."]], func() -> void: _wrapped())
		return
	_say(lines + MasnicaLines.WRONG[bows - 1], func() -> void: start_trap(index))

## The bows she has given the player, over their head.
func _show_bows() -> void:
	if is_instance_valid(_bow_mark):
		_bow_mark.queue_free()
	_bow_mark = null
	if bows <= 0 or world.player == null:
		return
	_bow_mark = Node2D.new()
	_bow_mark.z_index = 5
	for i in bows:
		var knot := GiftBox._sprite(load(ART % "bow"), Vector2(-5.0 * bows + 10.0 * i - 1.0, -33))
		knot.scale = Vector2(0.8, 0.8)
		_bow_mark.add_child(knot)
	world.player.add_child(_bow_mark)

func _wrapped() -> void:
	bows = 0
	_say(MasnicaLines.WRAPPED, func() -> void:
		_fade(0.0)
		GameState.health = clampi(int(GameState.max_health / 2.0), 1, GameState.max_health)
		GameState.health_changed.emit(GameState.health, GameState.max_health)
		lay_round(true))

# ---------- Opto ----------

func _opto_menu() -> void:
	_say([["Opto", "(He has the notes on his knee.) Well?"]], Callable(), [
		{"label": "\"Show me your notes.\"", "action": func() -> void: open_notes.call_deferred()},
		{"label": "\"What do you think?\"", "action": func() -> void: _opto_thinks.call_deferred()},
		{"label": "Never mind"},
	])

func _opto_thinks() -> void:
	if laid == 3 and _wrong_in_round >= 2:
		_say(MasnicaLines.OPTO_AFTER_TWO)
	elif _wrong_in_round > 0 and int(_talks.get("after_wrong", 0)) != laid:
		_talks["after_wrong"] = laid
		_say(MasnicaLines.OPTO_AFTER_WRONG[laid])
	else:
		_next("opto_%d" % laid, MasnicaLines.OPTO_THINKS[laid])

func open_notes() -> MasnicaNotes:
	if is_instance_valid(notes):
		return notes
	notes = MasnicaNotes.new()
	notes.game = self
	world.jobs._game_layer.add_child(notes)
	return notes

# ---------- round 3: the shuffle ----------

func _start_shuffle() -> void:
	boxes[hidden_in].close()
	for box in boxes:
		box.holes.visible = true
	_offer_boxes("")
	in_seat = false
	_swaps.clear()
	_switch_swap = rng.randi_range(7, 10)
	# Two empty presents pass behind the seat as well, before and after his.
	var decoys := [rng.randi_range(3, _switch_swap - 2), rng.randi_range(_switch_swap + 2, SWAPS - 1)]
	var place: Array = range(boxes.size())            # slot of every present
	for n in SWAPS:
		var swap := {"pairs": [], "behind": -1, "seconds": lerpf(SWAP_SECONDS.x, SWAP_SECONDS.y, n / float(SWAPS - 1))}
		var others: Array = range(boxes.size())
		others.erase(hidden_in)
		_mix(others)
		var first: int = hidden_in if n == _switch_swap or (not decoys.has(n) and rng.randf() < 0.45) else others.pop_back()
		var second: int = others.pop_back()
		swap["pairs"].append([first, second])
		if n == _switch_swap or decoys.has(n):
			swap["behind"] = first
			swap["seconds"] = BEHIND_SECONDS
		elif n >= 5:
			swap["pairs"].append([others.pop_back(), others.pop_back()])
		for pair: Array in swap["pairs"]:
			pair.append(_slots[place[pair[0]]])
			pair.append(_slots[place[pair[1]]])
			var kept: int = place[pair[0]]
			place[pair[0]] = place[pair[1]]
			place[pair[1]] = kept
		_swaps.append(swap)
	_swap_done = 0
	_swap_t = -0.7
	shuffling = true

func _mix(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept

## Where a present is, `t` of the way (0 to 1) from `from` to `to`. `side`: 1 round the front, -1
## round the back; `behind`: by way of her seat.
static func swap_place(from: Vector2, to: Vector2, t: float, side: float, behind: Vector2) -> Vector2:
	var s := smoothstep(0.0, 1.0, t)
	if behind.is_finite():
		if t < 0.5:
			return from.lerp(behind, smoothstep(0.0, 1.0, t * 2.0))
		return behind.lerp(to, smoothstep(0.0, 1.0, t * 2.0 - 1.0))
	var bend := 14.0 + absf(to.x - from.x) * 0.09
	return from.lerp(to, s) + Vector2(0, sin(s * PI) * bend * side)

func _step_shuffle(delta: float) -> void:
	_swap_t += delta
	if _swap_t < 0.0:
		return
	var swap := _swaps[_swap_done]
	var t := clampf(_swap_t / float(swap["seconds"]), 0.0, 1.0)
	var behind := at(BEHIND)
	for pair: Array in swap["pairs"]:
		for k in 2:
			var number: int = pair[k]
			var box := boxes[number]
			var hidden: bool = swap["behind"] == number
			box.position = swap_place(pair[2 + k], pair[3 - k], t, 1.0 if k == 0 else -1.0, behind if hidden else Vector2.INF)
			box.sort()
			# His present is heavy: it slides. The others bounce.
			var heavy := number == hidden_in and not in_seat
			box.lift(0.0 if heavy else absf(sin(t * PI * 3.0)) * 6.0)
	if _swap_done == _switch_swap and not in_seat and t >= 0.5:
		in_seat = true
		seat_holes.visible = true
		_bump_seat()
	if _swap_done >= 3 and _sheets.size() < 1 + int(_swap_done / 4.0) and rng.randf() < 0.05:
		_drift()
	if t >= 1.0:
		for pair: Array in swap["pairs"]:
			for k in 2:
				boxes[pair[k]].lift(0.0)
		_swap_done += 1
		_swap_t = -0.05
		if _swap_done >= _swaps.size():
			shuffling = false
			_say(MasnicaLines.SHUFFLED, func() -> void: _offer_boxes("game"))

func _bump_seat() -> void:
	for sprite: Sprite2D in [seat_lid, her]:
		var rest := sprite.position
		var tween := create_tween()
		tween.tween_property(sprite, "position", rest + Vector2(0, -3), 0.08)
		tween.tween_property(sprite, "position", rest, 0.12)

## A sheet of paper sails across the room, between the player's eyes and the presents.
func _drift() -> void:
	var sheet := GiftBox._sprite(load(ART % "sheet"), at(Vector2(-90, rng.randf_range(150, 200))))
	sheet.z_index = 3000
	sheet.set_meta("speed", rng.randf_range(150, 210))
	world.actors_root.add_child(sheet)
	_sheets.append(sheet)

func _step_sheets(delta: float) -> void:
	for sheet in _sheets:
		if is_instance_valid(sheet):
			sheet.position.x += float(sheet.get_meta("speed")) * delta
			sheet.position.y += sin(sheet.position.x * 0.03) * 0.5
			if sheet.position.x > at(Vector2(560, 0)).x:
				sheet.queue_free()

func _physics_process(delta: float) -> void:
	if world == null or get_tree().paused:
		return
	if is_instance_valid(_bow_mark):
		_bow_mark.visible = world.player.visible
	if not in_room():
		return
	_step_sheets(delta)
	if shuffling:
		_step_shuffle(delta)
	elif in_seat and not world._scene_on:
		# He breathes: every few seconds the seat's lid moves a pixel.
		_seat_t += delta
		seat_lid.position.y = world.marker("wrap_seat_at").y - 40.0 - (1.0 if fmod(_seat_t, 3.0) > 2.2 else 0.0)
	if world.jobs.fight.begins_with(FINALE) and not world.jobs._fight_held and not world.jobs._fight_ending:
		_step_wraps(delta)
		if world.jobs.fight == FINALE:
			_step_finale(delta)

# ---------- wrapped in ribbon ----------

## Ribbon round `node`: the player's own body tears free with RIBBON_PRESSES presses (or Evade), a
## companion stands still for COMPANION_SECONDS.
func wrap_up(node: Node2D) -> void:
	if node == null or not is_instance_valid(node) or (node is Player and (node as Player).is_phasing()):
		return
	for entry in _wraps:
		if entry["node"] == node:
			return
	var mine: bool = node == world.player
	var seconds := RIBBON_SECONDS if mine else COMPANION_SECONDS
	var sprite := GiftBox._sprite(load(ART % "wrap_small"), Vector2(-8, -14))
	sprite.z_index = 1
	node.add_child(sprite)
	_wraps.append({"node": node, "sprite": sprite, "left": seconds})
	node.set_meta("netted_until", Engine.get_physics_frames() + int(seconds * Engine.physics_ticks_per_second))
	if mine:
		_presses = RIBBON_PRESSES
		GameState.notify("Ribbon! Press Attack or Interact again and again to tear it.")

func wrapped_now(node: Node2D) -> bool:
	return _wraps.any(func(entry: Dictionary) -> bool: return entry["node"] == node)

func _unwrap(node: Node2D) -> void:
	for entry in _wraps.duplicate():
		if entry["node"] == node or node == null:
			if is_instance_valid(entry["sprite"]):
				entry["sprite"].queue_free()
			if is_instance_valid(entry["node"]):
				entry["node"].remove_meta("netted_until")
			_wraps.erase(entry)

func _step_wraps(delta: float) -> void:
	for entry in _wraps.duplicate():
		if not is_instance_valid(entry["node"]):
			_wraps.erase(entry)
			continue
		entry["left"] -= delta
		if entry["left"] <= 0.0 or (entry["node"] == world.player and world.player.is_phasing()):
			_unwrap(entry["node"])

func _input(event: InputEvent) -> void:
	if world == null or world.player == null or not wrapped_now(world.player) or world.controlled_actor() != world.player:
		return
	if world._scene_on or world.player.ui_is_open() or get_tree().paused:
		return
	if (event.is_action_pressed("attack") or event.is_action_pressed("interact")) and not event.is_echo():
		press_ribbon()
		get_viewport().set_input_as_handled()

func press_ribbon() -> void:
	_presses -= 1
	for entry in _wraps:
		if entry["node"] == world.player and is_instance_valid(entry["sprite"]):
			entry["sprite"].position.x = -8 + (2 if _presses % 2 else -2)
	if _presses <= 0:
		_unwrap(world.player)

func factor(mover: Node) -> float:
	return 0.0 if FlagshipAdmin.netted(mover) else 1.0

# ---------- the traps ----------

func start_trap(index: int) -> void:
	var from := boxes[index].global_position if index < boxes.size() else world.marker("wrap_rug_at")
	_offer_boxes("")
	world.jobs._begin_fight(TRAP, Vector2.ZERO, false, false)
	world.jobs.foes.append_array(_snappers(1 + bows, from))
	if bows >= 2:
		_tie_opto()
	wrap_up(world.player)
	world._refresh_status()

func _snappers(count: int, from: Vector2) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in count:
		_count += 1
		var snapper := Enemy.new()
		var spot := world._walkable(from + Vector2(-20.0 * (count - 1) / 2.0 + 20.0 * i, 14.0))
		snapper.configure("gift_snapper", ART % "snapper", spot, "story_gift_snapper_%d" % _count)
		snapper.relentless = true
		world.jobs._add_foe(snapper)
		out.append(snapper)
	return out

func _tie_opto() -> void:
	var opto := world.party_opto
	_opto_tied = true
	opto.velocity = Vector2.ZERO
	opto.set_physics_process(false)
	world.party.set_playable(opto, false)
	var sprite := GiftBox._sprite(load(ART % "wrap_small"), Vector2(-8, -14))
	sprite.name = "Tied"
	opto.add_child(sprite)
	var spot: DijkhavenWorld.Spot = world.spots["cut_opto"]
	spot.global_position = opto.global_position
	spot.visible = true

func _free_opto() -> void:
	_opto_tied = false
	world.spots["cut_opto"].visible = false
	var opto := world.party_opto
	if not is_instance_valid(opto):
		return
	if opto.has_node("Tied"):
		opto.get_node("Tied").free()
	world.party.set_playable(opto, true)
	opto.set_physics_process(true)

func _clear_fight() -> void:
	_unwrap(null)
	if _opto_tied:
		_free_opto()
	_later.clear()
	link = -1
	hiding = ""
	part = 1
	boss = null

# ---------- the last fight ----------

func start_finale(number: int, lines: Array) -> void:
	_clear_room()
	laid = 0
	loose = number >= 3
	sync()
	world.jobs._begin_fight(FINALE, at(Vector2(260, 292)))
	part = number
	for i in FIGHT_BOXES.size():
		_add_box(GiftBox.create(i, PAPERS[i], "red", at(FIGHT_BOXES[i])))
	boss = MasnicaBoss.new()
	boss.game = self
	boss.configure("masnica_boss", HER_ART, world._walkable(at(Vector2(260, 160))), "story_masnica")
	world.jobs._add_foe(boss)
	world.jobs.foes.append(boss)
	boss.restore_layer(number)
	boss.hopped.connect(_on_hopped)
	boss.stopped.connect(_on_stopped)
	boss.wrapped_up.connect(_on_wrapped_up)
	boss.peeled.connect(_on_peeled)
	boss.beaten.connect(_on_beaten)
	world.jobs.foes.append_array(_snappers(wrong_count(), at(Vector2(260, 190))))
	_move_link()
	_cut_wait = 0.0
	hiding = "resting" if number == 3 else ""
	_hide_left = 1.0
	world.jobs.sync()
	world.jobs._hold_fight(true)
	_say(lines, func() -> void:
		world.jobs._hold_fight(false)
		_offer_boxes("cut")
		world._refresh_status())

func _free_donat() -> void:
	loose = true
	_tied.visible = false
	sync()
	var donat := world.party_donat
	donat.place(world._walkable(_tied.position + Vector2(0, 14)))
	donat.revive(donat.max_health)
	world.jobs._join_team(donat)
	donat.set_order("attack")
	donat.set_physics_process(false)      # the fight is still held

func _snapper_count() -> int:
	return world.jobs._standing() - (1 if is_instance_valid(boss) else 0)

func _move_link() -> void:
	var others: Array = range(FIGHT_BOXES.size())
	others.erase(link)
	link = others[rng.randi_range(0, others.size() - 1)]

## The ribbon of a present in the last fight, cut by the player.
func cut(box: GiftBox) -> void:
	if world.jobs.fight != FINALE or world.jobs._fight_held or not is_instance_valid(boss) or box.snipped or _cut_wait > 0.0:
		return
	if boss.mode == "open" or (part == 3 and hiding != "waiting"):
		return
	_cut_wait = CUT_WAIT
	box.snip(true)
	_after(TIE_SECONDS, box.snip.bind(false))
	if box.index == link:
		if part == 3:
			boss.global_position = world._walkable(box.global_position + Vector2(0, 6))
			hiding = ""
		boss.open_up()
		boss.shout("My paper!")
		return
	box.shudder()
	if part == 3:
		_hide_left -= WRONG_CUT_SECONDS
	if _snapper_count() < MAX_SNAPPERS and (part == 3 or rng.randf() < 0.5):
		world.jobs.foes.append_array(_snappers(1, box.global_position))
	else:
		wrap_up(world.controlled_actor())
	if part < 3:
		_move_link()

func _after(seconds: float, what: Callable) -> void:
	_later.append({"left": seconds, "do": what})

func _step_finale(delta: float) -> void:
	_cut_wait = maxf(0.0, _cut_wait - delta)
	for entry in _later.duplicate():
		entry["left"] -= delta
		if entry["left"] <= 0.0:
			_later.erase(entry)
			(entry["do"] as Callable).call()
	if not is_instance_valid(boss) or boss.done:
		return
	if part == 1 and boss.mode == "wrapped":
		_own_hop -= delta
		if _own_hop <= 0.0:
			_own_hop = rng.randf_range(0.5, 1.1)
			var one := rng.randi_range(0, boxes.size() - 1)
			if one != link:
				boxes[one].hop()
	elif part == 2 and boss.mode == "wrapped":
		_own_shudder -= delta
		if _own_shudder <= 0.0:
			_own_shudder = rng.randf_range(0.5, 1.1)
			var one := rng.randi_range(0, boxes.size() - 1)
			if one != link:
				boxes[one].shudder()
	elif part == 3:
		_step_hiding(delta)

func _on_hopped() -> void:
	if boss.mode != "wrapped":
		return
	if part == 2:
		for box in boxes:
			box.hop()
	elif part == 1:
		boxes[link].hop()
		var others: Array = range(boxes.size())
		others.erase(link)
		_mix(others)
		for k in 2:
			_after(rng.randf_range(0.2, 0.32), boxes[others[k]].hop)

func _on_stopped() -> void:
	if part == 2:
		boxes[link].shudder()

func _on_wrapped_up() -> void:
	_move_link()
	if part == 3:
		hiding = "resting"
		_hide_left = HIDE_REST

func _on_peeled(layer: int) -> void:
	part = layer
	_unwrap(null)
	_later.clear()
	for box in boxes:
		box.snip(false)
	_move_link()
	hiding = "resting" if layer == 3 else ""
	_hide_left = 1.0
	world.jobs._hold_fight(true)
	_say.call_deferred(MasnicaLines.PEELED_2 if layer == 2 else MasnicaLines.PEELED_3, func() -> void:
		if layer == 3 and not loose:       # the scene was closed early
			_free_donat()
		world.jobs._hold_fight(false))

# Part 3: into a present, round and round, and out again.

func _step_hiding(delta: float) -> void:
	match hiding:
		"resting":
			_hide_left -= delta
			if _hide_left <= 0.0 and boss._hop_left <= 0.0 and boss._warn_left <= 0.0:
				_hide()
		"moving":
			_swap_t += delta
			if _swap_t < 0.0:
				return
			var swap := _swaps[_swap_done]
			var t := clampf(_swap_t / float(swap["seconds"]), 0.0, 1.0)
			for pair: Array in swap["pairs"]:
				for k in 2:
					boxes[pair[k]].position = swap_place(pair[2 + k], pair[3 - k], t, 1.0 if k == 0 else -1.0, Vector2.INF)
					boxes[pair[k]].sort()
			if t >= 1.0:
				_swap_done += 1
				_swap_t = -0.04
				if _swap_done >= _swaps.size():
					hiding = "waiting"
					_hide_left = HIDE_CUT_SECONDS
					_offer_boxes("cut")
		"waiting":
			_hide_left -= delta
			if _hide_left <= 0.0:
				boss.global_position = world._walkable(boxes[link].global_position + Vector2(0, 6))
				boss.wrap_again(false)
				boss.shout("Too slow!")
				hiding = "resting"
				_hide_left = HIDE_REST

func _hide() -> void:
	# Into the present nearest to her, where everybody can see it.
	link = 0
	for box in boxes:
		if boss.global_position.distance_to(box.global_position) < boss.global_position.distance_to(boxes[link].global_position):
			link = box.index
	boxes[link].snip(false)
	boxes[link].hop(14.0, 0.5)
	boss.climb_in()
	_offer_boxes("")
	_swaps.clear()
	var place: Array = boxes.map(func(box: GiftBox) -> Vector2: return box.position)
	for n in HIDE_SWAPS:
		var order: Array = range(boxes.size())
		_mix(order)
		var swap := {"pairs": [[order[0], order[1]]], "seconds": lerpf(HIDE_SECONDS.x, HIDE_SECONDS.y, n / float(HIDE_SWAPS - 1))}
		if n >= 2:
			swap["pairs"].append([order[2], order[3]])
		for pair: Array in swap["pairs"]:
			pair.append(place[pair[0]])
			pair.append(place[pair[1]])
			place[pair[0]] = pair[3]
			place[pair[1]] = pair[2]
		_swaps.append(swap)
	_swap_done = 0
	_swap_t = -0.7
	hiding = "moving"
	var room := mini(2, MAX_SNAPPERS - _snapper_count())
	if room > 0:
		world.jobs.foes.append_array(_snappers(room, world.marker("wrap_seat_at") + Vector2(0, 16)))

func _on_beaten() -> void:
	world.jobs._fight_ending = true
	_unwrap(null)
	_finale_won.call_deferred()

func _finale_won() -> void:
	world.jobs._hold_fight(true)
	for foe in world.jobs.foes:
		if is_instance_valid(foe) and foe != boss:
			foe.queue_free()
	_offer_boxes("")
	_say(MasnicaLines.WON, func() -> void:
		if not _down.visible:
			_stage("down")
		var lying := _down.position
		world.set_flag(DONE_FLAG)
		GameState.add_gold(PURSE)
		world.jobs._end_fight()
		GameState.restore_health()
		loose = false
		_clear_room()
		_down.position = lying
		_down.visible = true
		world.jobs.sync()
		world._save()
		GameState.notify("%d gold. %s" % [PURSE, status_text()]))

# ---------- the jobs' fights hand over here ----------

func fight_won(_which: String) -> void:
	_clear_fight()
	world.jobs._end_fight()
	world.jobs.sync()
	var tied := bows >= 2
	var next := func() -> void:
		if laid == 3:
			_offer_boxes("game")
		else:
			lay_round(true)
		world._refresh_status()
	if tied:
		_say(MasnicaLines.CUT_LOOSE, next)
	else:
		next.call()

func fight_lost(which: String) -> void:
	if which == FINALE:
		var again := part
		_clear_fight()
		start_finale(again, MasnicaLines.FINALE_LOST)
		return
	_clear_fight()
	world.jobs._end_fight()
	world.jobs.sync()
	_wrapped()
