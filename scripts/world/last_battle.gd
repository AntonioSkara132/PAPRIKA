class_name LastBattle
extends Node2D

## The last battle with BugBeard, on the broken roof of the great silo of Touch (TouchWorld, area
## "top"): the MC, Opto and Donat against BugbeardLast. The MC and Opto come up the back of the
## wrecked ship (ShipQuay.run_up sets UP_FLAG).
##
## 1. They meet (MEET_LINES, MET_FLAG). He starts with the health Donat left him in the duel
##    (GameState.bugbeard_health) and plays, down to half of it all.
## 2. ANGRY_FLAG: down to a fifth he is angry, with new moves.
## 3. BARE_FLAG: the beard is gone, and he has only the cutlass.
## 4. GRAIN_FLAG: he is beaten. He finds one grain of wheat that was stuck in his beard and enlarges
##    it (Grain). It breaks up through the roof, his locusts fly to it and stop listening to him. He
##    is alone with Donat on the west side; the player gives the last blow as Donat, with Davor's Cut
##    (Captain).
## 5. DONE_FLAG: the people come back to the square. The next chapter starts from this flag.
##
## Everybody is healed and the game is saved between the parts. When the MC falls, the fight starts
## again from the part they were in; a save opens at the beginning of the part or scene.

const UP_FLAG := "touch_roof_up"
const MET_FLAG := "touch_last_met"
const ANGRY_FLAG := "touch_last_angry"
const BARE_FLAG := "touch_last_bare"
const GRAIN_FLAG := "touch_last_grain"
const DONE_FLAG := "touch_bugbeard_beaten"

const FIRST_HEALTH := 3300
const PART_ENDS := [0.5, 0.2, 0.0002]
const GET_UP := 12.0
const BIG_EVERY := 24.0
const BIG_MOST := 2
const BIG_KINDS := ["touch_jumper", "touch_spitter", "touch_shellback"]
## Those the player is not in walk out of rings on the floor at this speed.
const STEP_SPEED := 105.0
## They run to the shield, this much quicker than they walk.
const RUN_MORE := 45.0
## Where the grain comes up, from the marker.
const HOLE := Vector2(4, -36)
## The crack from the hole to the wall, north and south, from the middle of the hole.
const CRACK_NORTH := [Vector2(48, -44), Vector2(62, -66), Vector2(54, -92), Vector2(72, -118), Vector2(66, -158)]
const CRACK_SOUTH := [Vector2(20, 52), Vector2(38, 78), Vector2(28, 104), Vector2(44, 124), Vector2(40, 156)]

const MEET_LINES := [
	["", "The iron neck ends in a hole, and the hole ends in daylight. You climb out over what used to be the east wall."],
	["BugBeard", "...four hundred and ELEVEN! Four hundred and TWELVE! That was the longest minute of my life!"],
	["Donat", "Captain."],
	["You", "Yes?"],
	["BugBeard", "Yes?"],
	["Donat", "(To you.) I meant you."],
	["BugBeard", "(He looks at you. He looks at the head of his ship, which is lying on his roof with its tongue out.) You broke my SHIP. And you emptied my LARDER. And where IS my crew?"],
	["Opto", "Bell rope. Pond. Flour."],
	["BugBeard", "HAHAHA! All three! In ONE day! Lad, where did you FIND these people?"],
	["Donat", "They found me. (Quietly, to both of you.) The beard sees every blow coming and tells him. It doesn't see my Cut. Half a beard sees half of it. And when his chin's bare, hit him with anything you've got."],
	["You", "And if I hold his feet?"],
	["Donat", "Then they can tell him all they like. He can't step aside."],
	["Opto", "And when they all come at once?"],
	["Donat", "Then we stand in your shield. All of us. I've seen what's left of people who didn't."],
	["BugBeard", "Are you done? Are you all done whispering? GOOD! Three of you! I haven't had three since Gorica!"],
]
const ANGRY_LINES := [
	["", "BugBeard puts a hand to his side and looks at it. Nobody says anything. Even the beard has stopped."],
	["BugBeard", "That's HALF. (He counts on his fingers.) That's half of me. Nobody's ever had half."],
	["Opto", "Why isn't he laughing?"],
	["Donat", "I've seen him stop laughing once. (He takes a better hold of his sword.) There used to be an island."],
	["BugBeard", "I was being NICE! I was going EASY! It was a nice day and you RUINED it! (His beard stands up, all of it.) ALL RIGHT, MY DARLINGS! DINNER!"],
]
const BARE_LINES := [
	["", "The swarm comes up off the roof, turns once over his head, and goes to sit on the wall. He whistles. He whistles again. Eleven of them come back, and they sit on his hat."],
	["BugBeard", "...Eleven. I had a MILLION this morning. (He rubs his chin.) It's COLD. How do you people LIVE like this?"],
	["Donat", "You get used to it."],
	["BugBeard", "I had a sword before I had a beard, lad. (He spits on his hands.) Everybody forgets that! They only ever talk about the BEARD!"],
]
const LOST_LINES := [
	[["Donat", "(He pulls you back over the wall by the belt.) Not down there. It's ninety-one rungs. Up, Captain."]],
	[["Opto", "(You wake up inside something yellow.) They bit the shield for a while. Then they got bored. Can you stand? Then stand next to me when he shouts for all of them."]],
	[["Donat", "(He sets you on your feet.) He's tired. Did you see? He's never tired. Once more."]],
]
const BEATEN_LINES := [
	["", "The cutlass goes one way and the rest of it goes the other. BugBeard is still on his feet. Nobody is more surprised than BugBeard."],
	["BugBeard", "Ow. (He scratches his bare chin, and stops.) Hold on. Hold on, there's something... HA! Look at that! It was stuck!"],
	["", "Between two very big fingers he holds up one grain of wheat."],
	["BugBeard", "They ate a whole planet and they missed ONE. (He looks at it for some time, and then he begins to smile, and it is a terrible smile.) Lad. Do you want to see one last trick?"],
	["Donat", "Captain. Don't."],
	["BugBeard", "GROW!"],
]
const OFFER_LINES := [
	["", "The grain stands in the roof, as big as a house. On the other side of it somebody is shouting Donat's name. It sounds like Opto."],
	["BugBeard", "HAHAHA! LOOK at it! Now THAT is a... Darlings? DARLINGS! Over here! To me!"],
	["", "The whole swarm goes past him. Nobody has given it an order for this. It settles on the grain, all of it, and begins to eat."],
	["BugBeard", "Oi. OI! I'm TALKING to you! (Not one of them turns round.) ...They've never done that. They've never not listened."],
	["Donat", "They were hungry. You never asked them."],
	["", "It is very quiet on this side. There is BugBeard, and there is Donat, and there is not much roof."],
	["BugBeard", "(He straightens up, a piece at a time.) Your hook's still on the wall, lad. With the mug. I haven't got a ship. I'd have to get a rowing boat. But it'd be a good one! You and me! You'd say no to me all day long!"],
	["Donat", "(He holds out his hand, flat, and looks at it. It isn't shaking.) You can look now. If you want."],
	["BugBeard", "...Is that a no?"],
	["Donat", "No, captain. That's the no."],
	["BugBeard", "HA! (He picks up what is left of the cutlass.) Then come on. Do the one from the book. I want to SEE it this time!"],
]
const NOT_THAT := ["Not like THAT! The one they can't see!", "That's just hitting! Do the one from the BOOK!", "No, no! With the K! The quick one!"]
const DEATH_LINES := [
	["BugBeard", "...Didn't see it. (He looks down at himself, and he is delighted.) Nobody told me."],
	["", "He sits down against the sacks. Donat sits down next to him, because it seems rude not to."],
	["BugBeard", "Lad. The song. You never let me finish. What comes after the whale?"],
	["Donat", "The harbour. (He knows every word.) They all come home, and somebody's kept the lamp on."],
	["BugBeard", "...That's right. That's the good bit. (He shuts his eyes.) That's why I always sing it..."],
	["", "On his hat eleven locusts sit for a while longer. Then they fly over to the grain, one after another, and are only locusts."],
	["", "Donat takes the hat, and puts it back again. When you and Opto have climbed round the grain, he is still sitting there."],
	["Donat", "(Without looking up.) He really did keep the mug."],
]
const TOWN_LINES := [
	["", "By evening the sky over Touch is an ordinary sky. The locusts have eaten until they couldn't, and flown off over the fields in ones and twos, each of them in a different direction."],
	["", "The barges come back up the river. People climb out with their blankets and their cats and look at the silo, and then for a long time they look at what is sticking out of it."],
	["Sergeant", "I've counted them in. All of them. Then I counted them again, because I didn't believe it. (She salutes, and remembers that she shouldn't.) I never saw you."],
	["Baker", "I took a saw up there. One slice. It makes forty loaves, and it isn't any smaller. We've got bread for years! It hasn't got small again. I look every hour."],
	["Tax clerk", "One sheaf in three, the form says. That's one grain. (He sharpens his pencil. He puts it away.) I'm writing down: none."],
	["Smith", "The clown's still on my bell. Every hour he rings himself, and then he complains about it. He'll go with the garrison, when there is one."],
	["Boy", "A duck sat down on the tiger! He's awake! He won't move till she gets up! He says it's the best day of his life!"],
	["Baker", "And I've got the girl with the torches in my cellar. She says my oven's badly laid. (A pause.) She's right. I've given her the bricks."],
	["Fencing Master", "(They have carried him out on a chair. The two sabres are across his knees.) That cut. I saw it from here. Would you... show me? Slowly?"],
	["Donat", "It doesn't go slowly. (He sits down by the chair.) But I've got the book. We could read it."],
	["", "At the back of the crowd the baker puts a roll down on the edge of the well, next to Donat's hand, and goes away again without saying anything."],
	["Donat", "(After a while.) ...It's still warm."],
]
const HARBOUR_LINES := [["Sergeant", "Nobody goes down there until it's stopped creaking. The silo's got a ship in one side and a grain in the top. I'm not writing THAT report."]]
## What the people of the town say afterwards.
const AFTER_TALKS := {
	"baker": [[["Baker", "White, brown, black, rolls. I've stopped asking what people want. I just hand it over."]], [["Baker", "Eleven years I baked one too many. Turns out it was the right number."]]],
	"smith": [[["Smith", "Now everybody wants the shutters off again."]], [["Smith", "Hear that? Four o'clock. That's Hank. He's getting better at it."]]],
	"widow": [[["Widow", "So you're Donat. (She looks him over.) I thought you'd be taller. Have you eaten?"]], [["Widow", "My girl's asleep in her own bed. That's all. I only wanted to tell somebody."]]],
	"boy": [[["Boy", "The locust in my jar doesn't do anything now. It just sits there. I'm going to let it out. Tomorrow."]], [["Boy", "The tiger's called Raja. The duck's called Mrs. Raja. She doesn't know yet."]]],
	"clerk": [[["Tax clerk", "\"Captain, one, deceased. Ship, one, in silo. Grain, one.\" It's the shortest form I've ever filled in."]], [["Tax clerk", "They'll send somebody to look at it. They always send somebody. You'll want to be gone by then."]]],
	"old_man": [[["Old man", "Touch. That's what you say when you've been hit. I said it to the whole sky this morning. It heard me, I think."]]],
	"miller": [[["Miller", "It won't go under the stones. We've put four men and a rope on one splinter of it. Best week of my life."]]],
	"carter": [[["Carter", "All thirteen, up the same tunnel they went down. And the cat. The cat walked."]]],
	"sergeant": [[["Sergeant", "I've written: \"The garrison of Touch held the town.\" All five of us. It's not a lie if nobody asks."]], [["Sergeant", "There's a ship of ours two days out. Navy and gold. I thought you might like to know what day it is."]]],
	"master": [[["Fencing Master", "Page one. \"If he can see you getting ready, you are not ready.\" Twenty years I've had a table standing on that."]]],
	"guest_1": [[["Guest", "I came for one night, to buy oats. I'm staying till the bread runs out."]]],
	"guest_2": [[["Farmer", "It needs a roof, and walls. The field's all right. You'd be surprised what a field gets over."]]],
	"guest_3": [[["Old lady", "The siege is over. The floor's still here. Feet."]]],
	"neighbour": [[["Neighbour", "He came by. He mended the chair. (She sniffs.) I liked it wobbly."]]],
}
const HINTS := [
	"Three against BugBeard. K: Davor's Cut (Donat). F: Ground Trap (you) under his feet lets everybody hit him. Half a beard lets every second blow through.",
	"He's angry. The small locusts hold the lines up: hit one and its lines go out. When he shouts for ALL of them, stand in Opto's shield (Opto, Shift).",
	"No beard, no tricks. Each stroke of the cutlass reaches further than the last. Everything hits him now.",
]
const PLAGUE_AS_OPTO := "The whole swarm is coming down! Shift: Opto's shield. The others are coming to you."
const PLAGUE_AS_OTHER := "The whole swarm is coming down! Opto is coming with his shield. Stay with him."
const CUT_HINT := "Donat. K: Davor's Cut."

var world: TouchWorld
var active := false
var boss: BugbeardLast
var part := 0
var grain: Grain
var captain: Captain
var crates: Array[SiloRoof.Crate] = []
var after: Aftermath
var _over := false
var _cutting := false
var _sheltering := false
var _orders: Dictionary = {}
var _big_in := 12.0
var _big_count := 0
var _t := 0.0

func setup(touch: TouchWorld) -> void:
	world = touch
	name = "LastBattle"
	z_index = 2000
	after = Aftermath.new()
	after.top = self
	world.add_child(after)

func at(id: String) -> Vector2:
	return world.marker("top_%s_at" % id)

func middle() -> Vector2:
	return world.marker("top_rect_origin") + Vector2(360, 240)

## True while the flags put the story on this roof.
func due() -> bool:
	return world.with_opto() and world.has_flag(UP_FLAG) and not world.has_flag(DONE_FLAG)

func done() -> bool:
	return world.with_opto() and world.has_flag(DONE_FLAG)

## The part the flags are at: 0 before they have met, 1 to 3 the parts of the fight, 4 the grain.
func reached() -> int:
	var flags := [MET_FLAG, ANGRY_FLAG, BARE_FLAG, GRAIN_FLAG]
	for i in range(flags.size() - 1, -1, -1):
		if world.has_flag(flags[i]):
			return i + 1
	return 0

func status() -> String:
	if _cutting:
		return "BugBeard and Donat, alone on what is left of the roof. " + CUT_HINT
	match part:
		1: return "The last battle with BugBeard. Down to half of his health. 1, 2 and 3 change who you are."
		2: return "BugBeard is angry. Watch the lines on the floor, and stand in Opto's shield when he calls all of them."
		3: return "BugBeard has lost his beard. Everything hits him."
	return "The broken roof of the great silo. BugBeard is here."

# ---------- the scenes and the parts ----------

## Puts everybody on the roof. Call it while the screen is dark, or when a save opens.
func enter() -> void:
	clear()
	active = true
	world._use_area("top")
	world.sync()
	world.sync_party()
	world.party.select(0)
	_put_party(["mc", "opto", "donat"])
	for companion in world.fight.companions():
		companion.revive(companion.max_health)
	world.party_donat.facing = Vector2.LEFT
	world.player.facing = Vector2.LEFT
	if reached() < 3:
		for i in 4:
			var crate := SiloRoof.Crate.new()
			crate.position = at("crate_%d" % (i + 1))
			world.actors_root.add_child(crate)
			crates.append(crate)
			_path_round(crate, "last_crate_%d" % i)
		_path_round_shaft()
	var beard: String = ["full_1", "full_1", "full_1", "bare", "bare"][reached()]
	world._stand_in(BugbeardBoss.ART % beard, at("last_bugbeard") if reached() == 4 else at("bugbeard"))
	world.refresh_camera()
	world._refresh_status()

## Opto, Donat and BugBeard find their way round a crate for as long as it stands.
func _path_round(crate: SiloRoof.Crate, group: String) -> void:
	var tile := Vector2(world.tiled_loader.tile_size)
	var box := Rect2(crate.position + Vector2(-10.5, -9.5), Vector2(21, 13)).grow(3.0)
	var cells: Array[Vector2i] = []
	for y in range(floori(box.position.y / tile.y), floori(box.end.y / tile.y) + 1):
		for x in range(floori(box.position.x / tile.x), floori(box.end.x / tile.x) + 1):
			cells.append(Vector2i(x, y))
	world.tiled_loader.add_runtime_group(group, cells, false)
	crate.tree_exiting.connect(func() -> void: world.tiled_loader.remove_runtime_group(group))

## Their feet are taller than half a tile, so somebody walking close below the shaft would catch on its
## corner. The row of tiles under it is taken out of the paths; it can still be walked on.
func _path_round_shaft() -> void:
	var tile := Vector2(world.tiled_loader.tile_size)
	var cells: Array[Vector2i] = []
	var from := Vector2i(((at("grain") + Vector2(-72, -90)) / tile).floor())
	for y in range(from.y, from.y + int(130 / tile.y)):
		for x in range(from.x, from.x + int(144 / tile.x)):
			var here := (Vector2(x, y) + Vector2(0.5, 0.5)) * tile
			if world.tiled_loader.is_walkable_position(here) and not world.tiled_loader.is_walkable_position(here - Vector2(0, tile.y)):
				cells.append(Vector2i(x, y))
	world.tiled_loader.add_runtime_group("last_shaft", cells, false)

func _put_party(places: Array) -> void:
	world.move_player(world._walkable(at(places[0])))
	world.party_opto.place(world._walkable(at(places[1])))
	world.party_donat.place(world._walkable(at(places[2])))

## The scene or the fight the flags call for, once enter() has set it up.
func play() -> void:
	world._save()
	match reached():
		0:
			world._play(MEET_LINES, func() -> void:
				world.set_flag(MET_FLAG)
				start(1))
		1: start(1)
		2: start(2)
		3: start(3)
		4: ending()

func begin() -> void:
	enter()
	play()

func start(number: int) -> void:
	part = number
	_over = false
	world.fight.begin("last", world._walkable(at("mc")))
	world.fight.open = true
	_put_party(["mc", "opto", "donat"])
	for companion in world.fight.companions():
		companion.get_up_seconds = GET_UP
	world.party_donat.glitch_meter = world.party_donat.glitch_meter_max()
	world.player.glitch_meter = world.player.glitch_meter_max()
	world.party_opto.shield_cooldown = 0.0
	# BugBeard calls all of the swarm only while the shield can be up in time for it.
	world.party_opto.saves_shield = true
	boss = BugbeardLast.new()
	boss.configure("touch_bugbeard", BugbeardBoss.ART % "full_1", world._walkable(at("bugbeard")), "touch_bugbeard")
	boss.middle = middle()
	match number:
		1: boss.health = GameState.bugbeard_health if GameState.bugbeard_health > 0 else FIRST_HEALTH
		2: boss.health = ceili(boss.max_health * PART_ENDS[0])
		3: boss.health = ceili(boss.max_health * PART_ENDS[1])
	boss.begin_part(number, PART_ENDS[number - 1])
	boss.escaped.connect(func() -> void: part_over.call_deferred())
	boss.plague_coming.connect(_shelter)
	world._add_boss(boss)
	_big_in = 12.0
	world._refresh_status()
	GameState.notify(HINTS[number - 1])

## He is down to the end of a part.
func part_over() -> void:
	if _over or not active:
		return
	_over = true
	world.fight.hold(true)
	boss.stop()
	_shelter_over()
	_clear_floor()
	var flag: String = [ANGRY_FLAG, BARE_FLAG, GRAIN_FLAG][part - 1]
	world.set_flag(flag)
	_heal()
	if part == 3:
		world._cut(func() -> void:
			world.fight.end()
			enter(), play)
		return
	if part == 2:
		boss._set_beard("bare")
		boss._sprite.texture = load(BugbeardBoss.ART % "bare")
		world.actors_root.add_child(Flock.new(boss.global_position + Vector2(0, -16), middle()))
	world._save()
	world._play(ANGRY_LINES if part == 1 else BARE_LINES, func() -> void:
		part += 1
		_over = false
		_big_in = 9.0
		boss.begin_part(part, PART_ENDS[part - 1])
		world.fight.hold(false)
		world._refresh_status()
		GameState.notify(HINTS[part - 1]))

func _heal() -> void:
	GameState.restore_health()
	for companion in world.fight.companions():
		companion.revive(companion.max_health)
	world.party_donat.glitch_meter = world.party_donat.glitch_meter_max()
	world.player.glitch_meter = world.player.glitch_meter_max()

## The MC is down: again from the part they were in.
func lost() -> void:
	if _over:
		return
	_over = true
	var again := part
	_shelter_over()
	world._play(LOST_LINES[again - 1], func() -> void: world._cut(func() -> void:
		boss.stop()
		world.fight.end()
		_clear_floor()
		enter(), start.bind(again)))

## What lies and flies about in the fight, apart from him.
func _clear_floor() -> void:
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP) + get_tree().get_nodes_in_group("ground_trap") + get_tree().get_nodes_in_group(LocustShip.STEP_OUT):
		node.queue_free()
	for foe in world.fight.foes.duplicate():
		if is_instance_valid(foe) and foe != boss:
			GlitchFx.afterimage(foe._sprite, Color(BugbeardBoss.GREEN, 0.6))
			world.fight.foes.erase(foe)
			foe.queue_free()

func clear() -> void:
	if active:
		_shelter_over()
		_clear_floor()
		if world.with_opto():
			world.party_opto.saves_shield = false
			for companion in world.fight.companions():
				companion.get_up_seconds = 0.0
			world.party.player_playable = true
			world.party.set_playable(world.party_opto, true)
			world.party.set_playable(world.party_donat, true)
	active = false
	_cutting = false
	part = 0
	boss = null
	world._clear_stand_in()
	world.tiled_loader.remove_runtime_group("great_grain")
	world.tiled_loader.remove_runtime_group("last_shaft")
	for node in [grain, captain]:
		if is_instance_valid(node):
			node.queue_free()
	grain = null
	captain = null
	for crate in crates:
		if is_instance_valid(crate):
			crate.queue_free()
	crates.clear()

# ---------- every step of the fight ----------

func _fighting() -> bool:
	return active and world.fight.fight == "last" and not world.fight._held and not world._scene_on and is_instance_valid(boss)

func _physics_process(delta: float) -> void:
	if not _fighting() or get_tree().paused:
		return
	_step_party_out(delta)
	if _sheltering:
		_step_shelter(delta)
	if part != 2:
		return
	_big_in -= delta
	if _big_in <= 0.0:
		_big_in = BIG_EVERY
		var up := world.fight.foes.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and foe is BigLocust and foe.health > 0).size()
		if up < BIG_MOST:
			_climb_up()

## One of the big locusts from the ship comes over the wall.
func _climb_up() -> void:
	var angle := randf_range(0.0, TAU)
	var way := Vector2.from_angle(angle) * BugbeardLast.ROOF
	var locust := BigLocust.create(BIG_KINDS[_big_count % BIG_KINDS.size()], world._walkable(middle() + way * 0.8), 700 + _big_count)
	_big_count += 1
	world._add_boss(locust)
	locust.arrive(middle() + way * 1.25)
	if _big_count == 1:
		GameState.notify("The big ones from the ship are climbing up over the wall.")

## Those the player is not in walk out of the rings.
func _step_party_out(delta: float) -> void:
	for body in LocustShip.members(get_tree()):
		if body == world.controlled_actor():
			continue
		for danger in get_tree().get_nodes_in_group(LocustShip.STEP_OUT):
			var from: Vector2 = body.global_position - danger.global_position
			if from.length() < float(danger.get("danger_radius")) + 6.0:
				(body as CharacterBody2D).move_and_collide((from.normalized() if from.length() > 1.0 else Vector2.DOWN) * STEP_SPEED * delta)
				break

## All of the swarm is coming. Those the player is not in go to where the shield will be: to Opto
## when the player is Opto, and otherwise Opto comes to the player and raises it.
func _shelter() -> void:
	_sheltering = true
	_orders.clear()
	for companion in world.fight.companions():
		if not companion.controlled:
			_orders[companion] = companion.order
			# With somebody in reach he would stay and hit them.
			companion.fights = false
			companion.hold_at(companion.global_position, "to the shield")
	_orders["mc"] = world.party.player_order
	GameState.notify(PLAGUE_AS_OPTO if world.controlled_actor() == world.party_opto else PLAGUE_AS_OTHER)

func _step_shelter(delta: float) -> void:
	if boss.attack != "plague":
		_shelter_over()
		return
	var opto := world.party_opto
	var leader: Node2D = world.controlled_actor()
	for companion in world.fight.companions():
		if companion.controlled or companion.down:
			continue
		if companion.order != "hold" or companion.fights:
			companion.fights = false
			companion.hold_at(companion.global_position, "to the shield")
		companion.hold_point = leader.global_position + Vector2(-12 if companion == opto else 12, 8)
		if companion.global_position.distance_to(companion.hold_point) > 14.0:
			companion.move_and_collide(companion.velocity.normalized() * RUN_MORE * delta)
	if leader != world.player:
		world.party.player_order = "hold"
		world.party.player_hold = leader.global_position + Vector2(0, -10)
	if leader == opto or opto.down or opto.shield_up() or opto.casting == "shield":
		return
	# He walks slowly under the shield, so he raises it only when he is there.
	if opto.global_position.distance_to(leader.global_position) < 24.0:
		opto.shapes.reset()
		opto.casting = ""
		opto.raise_shield()

func _shelter_over() -> void:
	if not _sheltering:
		return
	_sheltering = false
	for companion in world.fight.companions():
		companion.fights = true
		if _orders.has(companion) and not companion.controlled:
			companion.set_order(_orders[companion])
	world.party.player_order = _orders.get("mc", "follow")
	_orders.clear()

# ---------- the grain ----------

func ending() -> void:
	_put_party(["last_mc", "last_opto", "last_donat"])
	world.party_donat.facing = Vector2.LEFT
	for companion in world.fight.companions():
		companion.hold_at(companion.global_position, "hold")
	world.refresh_camera()
	world._camera_on(world.party_donat)
	world._play(BEATEN_LINES, func() -> void:
		world._scene_on = true
		grain = Grain.new()
		grain.top = self
		grain.position = at("grain") + HOLE
		grain.thrown_from = at("last_bugbeard") + Vector2(6, -14)
		world.actors_root.add_child(grain)
		_split_roof()
		grain.grown.connect(func() -> void:
			world._scene_on = false
			world._play(OFFER_LINES, _to_the_cut)))

## Nobody walks through the hole or over the crack any more.
func _split_roof() -> void:
	var tile := Vector2(world.tiled_loader.tile_size)
	var hole := at("grain") + HOLE
	var cells: Array[Vector2i] = []
	for y in range(int((hole.y - 180) / tile.y), int((hole.y + 180) / tile.y)):
		for x in range(int((hole.x - 120) / tile.x), int((hole.x + 120) / tile.x)):
			var off := (Vector2(x, y) + Vector2(0.5, 0.5)) * tile - hole
			var shut := (off / Vector2(98, 60)).length() < 1.0
			for line: Array in [CRACK_NORTH, CRACK_SOUTH]:
				for i in line.size() - 1:
					if Geometry2D.get_closest_point_to_segment(off, line[i], line[i + 1]).distance_to(off) < 9.0:
						shut = true
			if shut:
				cells.append(Vector2i(x, y))
	world.tiled_loader.add_runtime_group("great_grain", cells)

func _to_the_cut() -> void:
	world._clear_stand_in()
	captain = Captain.new()
	captain.top = self
	captain.position = at("last_bugbeard")
	world.actors_root.add_child(captain)
	world._boss_picture = captain
	world.party.player_playable = false
	world.party.set_playable(world.party_opto, false)
	world.party.select(1)
	world.party.player_order = "hold"
	world.party.player_hold = world.player.global_position
	world.party_donat.cut_cooldown = 0.0
	_cutting = true
	world._refresh_status()
	GameState.notify(CUT_HINT)

## The last Cut has landed.
func cut_down() -> void:
	_cutting = false
	world._scene_on = true
	world.shake_camera(0.2, 2.0)
	var tween := create_tween()
	tween.tween_interval(1.1)
	tween.tween_callback(func() -> void: world._play(DEATH_LINES, func() -> void: world._cut(_to_town, _town)))

func _to_town() -> void:
	world.set_flag(DONE_FLAG)
	clear()
	world.party_opto.revive(world.party_opto.max_health)
	world.sync_party()
	world.enter("touch", "touch_well_at")
	world.move_player(world._walkable(world.marker("touch_well_at") + Vector2(0, 34)))
	world.sync()

func _town() -> void:
	world._save()
	world._play(TOWN_LINES, func() -> void:
		world._save()
		GameState.notify(world.story_status_text()))

# ---------- the swarm round the roof ----------

func _process(delta: float) -> void:
	_t += delta
	visible = active
	if visible:
		queue_redraw()

## It goes round the roof as in SiloRoof. When the great grain is there, all of it flies to the grain.
func _draw() -> void:
	var to_grain := grain.fed() if is_instance_valid(grain) else 0.0
	for i in 700:
		var a := i * 2.39996 + _t * (0.22 + 0.05 * sin(i))
		var far := 1.12 + 0.55 * fmod(i * 0.618, 1.0)
		var place := middle() + Vector2(cos(a) * 214.0 * far, sin(a) * 186.0 * far) + Vector2(sin(_t * 3.0 + i), cos(_t * 4.0 + i)) * 4.0
		if to_grain > 0.0:
			var share := clampf(to_grain * 1.6 - fmod(i * 0.618034, 1.0) * 0.6, 0.0, 1.0)
			var up := fmod(i * 0.754877, 1.0)
			var wide := sin(clampf(up, 0.06, 0.94) * PI) * 62.0
			var sits := i % 5 != 0
			var goal := grain.position + Vector2(cos(i * 2.39996 + (0.0 if sits else _t)) * wide * (0.96 if sits else 1.35), 24.0 - up * 168.0)
			if sits:
				goal += Vector2(sin(_t * 9.0 + i), 0)
			place = place.lerp(goal, smoothstep(0.0, 1.0, share))
		place = place.round()
		draw_rect(Rect2(place, Vector2(3, 1) if i % 4 == 0 else Vector2(2, 1)), Color("2a2430"))
		if int(_t * 16.0 + i) % 2:
			draw_rect(Rect2(place + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.86, 0.5, 0.8))

## The beard, leaving for good: it turns once over his head and goes to the wall.
class Flock extends Node2D:
	var from := Vector2.ZERO
	var goal := Vector2.ZERO
	var t := 0.0

	func _init(start: Vector2, around: Vector2) -> void:
		from = start
		goal = around + Vector2(0, -BugbeardLast.ROOF.y * 1.15)
		z_index = 2100

	func _process(delta: float) -> void:
		t += delta
		if t > 4.0:
			queue_free()
		modulate.a = clampf(4.0 - t, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var up := clampf(t / 1.2, 0.0, 1.0)
		var away := smoothstep(1.2, 3.4, t)
		var at := (from + Vector2(0, -34.0 * up)).lerp(goal, away)
		BugbeardBoss.draw_locusts(self, at, Vector2(18, 12).lerp(Vector2(90, 24), away) * (0.6 + up), 150, t)

## The grain: thrown into the shaft, and then it comes up through the roof as big as a house, a jump
## at a time.
class Grain extends Node2D:
	signal grown
	const THROW := 0.9
	const WAIT := 0.7
	const JUMPS := 7
	const JUMP_EVERY := 0.42
	const FLOOR := 34.0
	const TALL := 172.0
	var top: LastBattle
	var thrown_from := Vector2.ZERO
	var t := 0.0
	var _jumps := 0
	var _done := false
	var _ground: Layer
	var _front: Layer
	var _whole: Texture2D = load(TouchWorld.PROPS % "great_grain")
	var _hole: Texture2D = load(TouchWorld.PROPS % "grain_hole")
	var _hole_front: Texture2D = load(TouchWorld.PROPS % "grain_hole_front")

	class Layer extends Node2D:
		var draws: Callable
		func _draw() -> void:
			draws.call(self)

	func _ready() -> void:
		z_index = 100 + int(position.y + FLOOR)
		_ground = _layer(_draw_ground, 66)
		_front = _layer(_draw_front, z_index + 1)

	func _layer(draws: Callable, depth: int) -> Layer:
		var layer := Layer.new()
		layer.draws = draws
		layer.z_as_relative = false
		layer.z_index = depth
		add_child(layer)
		return layer

	## How far the swarm is on its way to it, 0 to 1.
	func fed() -> float:
		return clampf((t - THROW - WAIT - JUMPS * JUMP_EVERY - 0.3) / 2.4, 0.0, 1.0)

	func _out() -> float:
		var since := t - THROW - WAIT - (_jumps - 1) * JUMP_EVERY
		return (_jumps - 1 + minf(1.0, since / 0.12)) / JUMPS if _jumps > 0 else 0.0

	func _process(delta: float) -> void:
		t += delta
		var jumps := clampi(int(ceil((t - THROW - WAIT) / JUMP_EVERY)), 0, JUMPS)
		if jumps > _jumps:
			_jumps = jumps
			top.world.shake_camera(0.3, 3.0 + jumps * 0.6)
			GameAudio.play("blast", 150)
		if fed() >= 1.0 and not _done:
			_done = true
			grown.emit()
		queue_redraw()
		_ground.queue_redraw()
		_front.queue_redraw()

	func _draw() -> void:
		if t < THROW:
			var share := t / THROW
			var at := (thrown_from - position).lerp(Vector2(0, -6), share) + Vector2(0, -sin(share * PI) * 60.0)
			draw_rect(Rect2(at.round() - Vector2(2, 3), Vector2(4, 6)), Color("1c1730"))
			draw_rect(Rect2(at.round() - Vector2(1, 2), Vector2(2, 4)), Color("f4c860"))
			return
		var high := roundf(_out() * TALL)
		if high < 1.0:
			return
		var wide := float(_whole.get_width())
		var shiver := roundf(sin(t * 60.0) * 2.0) if _jumps < JUMPS else 0.0
		draw_texture_rect_region(_whole, Rect2(-wide / 2.0 + shiver, FLOOR - high, wide, high), Rect2(0, 0, wide, high))
		# His green, at each jump.
		var fresh := fmod(maxf(0.0, t - THROW - WAIT), JUMP_EVERY)
		if _jumps < JUMPS and fresh < 0.16:
			for side: float in [-5.0, 5.0]:
				draw_texture_rect_region(_whole, Rect2(-wide / 2.0 + side, FLOOR - high, wide, high), Rect2(0, 0, wide, high), Color(BugbeardBoss.GREEN, 0.35))

	func _draw_ground(on: Node2D) -> void:
		if _jumps == 0:
			return
		var open := clampf(_out() * 1.7, 0.0, 1.0)
		for line: Array in [CRACK_NORTH, CRACK_SOUTH]:
			var points := PackedVector2Array()
			var back := PackedVector2Array()
			var count := line.size()
			for i in count:
				var at: Vector2 = line[i] * 1.0
				if float(i) / count > open:
					break
				var wide := (7.0 - absf(i - count * 0.4)) * open
				points.append((at + Vector2(-wide, 0)).round())
				back.append((at + Vector2(wide, 2)).round())
			back.reverse()
			points.append_array(back)
			if points.size() >= 6:
				on.draw_colored_polygon(points, Color("171225"))
				points.append(points[0])
				on.draw_polyline(points, Color("6a5a60"), 1.0)
		on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (0.55 + 0.45 * open))
		on.draw_texture(_hole, -_hole.get_size() / 2.0)
		on.draw_set_transform(Vector2.ZERO)

	func _draw_front(on: Node2D) -> void:
		if _jumps == 0:
			return
		var open := clampf(_out() * 1.7, 0.0, 1.0)
		on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (0.55 + 0.45 * open))
		on.draw_texture(_hole_front, -_hole_front.get_size() / 2.0)
		on.draw_set_transform(Vector2.ZERO)
		# Dust and splinters for as long as it moves.
		var since := t - THROW - WAIT
		if since < JUMPS * JUMP_EVERY + 1.0:
			for i in 40:
				var age := fmod(since * 1.1 + i * 0.137, 1.0)
				var a := i * 2.39996
				var at := Vector2(cos(a) * (70.0 + age * 50.0), sin(a) * (36.0 + age * 22.0) - sin(age * PI) * (30.0 + i % 5 * 9.0))
				on.draw_rect(Rect2(at.round(), Vector2(3, 3) if i % 3 else Vector2(5, 3)), Color(0.75, 0.68, 0.58, 1.0 - age) if i % 2 else Color(0.62, 0.36, 0.28, 1.0 - age))

## BugBeard at the end, with nothing left. Only Davor's Cut ends it.
class Captain extends Node2D:
	var top: LastBattle
	var over := false
	var _picture: Sprite2D
	var _word: Label
	var _words := 0

	func _ready() -> void:
		z_index = 100 + int(position.y)
		_picture = Sprite2D.new()
		_picture.texture = load(BugbeardBoss.ART % "bare")
		_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_picture.flip_h = true
		_picture.position = Vector2(0, -17)
		add_child(_picture)
		for id in ["damageable", GameWorld.PARTY_FOE]:
			add_to_group(id)

	func take_damage(amount: int, _source: Vector2 = Vector2.ZERO) -> void:
		if over or amount <= 0:
			return
		if not DonatFighter.cutting:
			_say(NOT_THAT[_words % NOT_THAT.size()])
			_words += 1
			return
		over = true
		for id in ["damageable", GameWorld.PARTY_FOE]:
			remove_from_group(id)
		GameAudio.play("hit")
		if is_instance_valid(_word):
			_word.queue_free()
		var tween := create_tween()
		tween.tween_interval(0.45)
		tween.tween_property(_picture, "position", Vector2(-3, -9), 0.35)
		tween.parallel().tween_property(_picture, "rotation", -0.35, 0.35)
		top.cut_down()

	func _say(text: String) -> void:
		if is_instance_valid(_word):
			_word.queue_free()
		_word = Label.new()
		_word.text = text
		_word.size = Vector2(200, 14)
		_word.position = Vector2(-100, -58)
		_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_word.add_theme_font_size_override("font_size", 8)
		_word.add_theme_color_override("font_color", SokolEnemy.SHOUT_COLOR)
		_word.add_theme_color_override("font_outline_color", Color("1c1730"))
		_word.add_theme_constant_override("outline_size", 3)
		# Over the great grain.
		_word.z_as_relative = false
		_word.z_index = 4000
		add_child(_word)
		var tween := _word.create_tween()
		tween.tween_interval(1.8)
		tween.tween_property(_word, "modulate:a", 0.0, 0.5)
		tween.tween_callback(_word.queue_free)

## Touch from the town afterwards: the great grain in the great silo.
class Aftermath extends Node2D:
	## The top of the great silo in the concept's coordinates (TouchWorld.K).
	const SILO := Vector2(1043, 336)
	## The camera in the town stops here (concept x), short of the painted ship in the harbour, which
	## is in the silo by now.
	const VIEW_END := 1098.0
	const SHUT := 1006.0
	var top: LastBattle
	var _pictures: Array[Sprite2D] = []

	func _ready() -> void:
		z_index = 2990
		for info: Array in [["grain_hole", Vector2.ZERO, 0.42], ["great_grain", Vector2(0, -44), 0.72], ["grain_hole_front", Vector2(0, 2), 0.42]]:
			var sprite := Sprite2D.new()
			sprite.texture = load(TouchWorld.PROPS % info[0])
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.scale = Vector2.ONE * info[2]
			sprite.position = info[1]
			add_child(sprite)
			_pictures.append(sprite)
		position = top.world.marker("touch_rect_origin") + SILO * TouchWorld.K

	func _process(_delta: float) -> void:
		visible = top.done() and top.world.area == "touch"
