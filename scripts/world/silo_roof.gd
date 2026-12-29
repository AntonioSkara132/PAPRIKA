class_name SiloRoof
extends Node2D

## Donat and BugBeard on the roof of the great silo of Touch (TouchWorld, area "roof"), between the
## groups the MC and Opto take through the tunnels (GrainTunnels):
##
## - "climb", after group 1: Donat has gone up to BugBeard alone and keeps him talking, so that he
##   does not look at the town. SILO_CLIMB_FLAG.
## - "duel", after group 2: BugBeard has noticed. They fight (BugbeardBoss) until he is down to three
##   quarters of his health or Donat falls. The story goes on either way: a locust tells him about
##   the people under his feet, and he wants an answer. SILO_DUEL_FLAG. His health is kept in
##   GameState.bugbeard_health for the next battle.
##
## The scene to play follows from the flags (pending), so a save opens at its beginning.

const CLIMB_LINES := [
	["", "A ladder goes up the outside of the great silo. It has ninety-one rungs. Donat has counted them, because it was better than looking down."],
	["", "On the roof somebody has put a captain's chair, a flag, and a small table with a loaf on it."],
	["BugBeard", "DONAT! You came up by yourself! Look at you, you're GREEN! You always were bad with ladders!"],
	["Donat", "Captain."],
	["BugBeard", "I watched the whole thing from here! Hank on a bell rope! Raja down in the duck pond! And you never even called for help! I haven't laughed like that since Gorica!"],
	["Donat", "They're your crew. They got hurt."],
	["BugBeard", "They're FINE. They'll be telling it for years. (He leans down. His beard leans down with him, a little later.) You know what it's been like without you, lad? BORING. Nobody says no to me. They say aye, captain, and then they fall over the side."],
	["BugBeard", "So here it is. You come back aboard. Tonight. I whistle, they all get back in the beard, and your bread town keeps its bread. What's left of it. That's a good offer! I don't make those!"],
	["", "Below them, between the roofs, nothing moves. Donat looks at the grain shaft in the middle of the roof, and very quickly looks somewhere else."],
	["Donat", "And if I say no?"],
	["BugBeard", "Then I'll be sad! And hungry. (He beams.) I kept your mug, you know. It's still on its hook. I hit a man for using it."],
	["", "All he has to do is turn round and look at the town. Donat's knees are shaking. He pulls up a crate and sits down on it."],
	["Donat", "...Tell me about the mug."],
	["BugBeard", "HA! The MUG! So! We were two days out of Gorica, and the cook..."],
]
const DUEL_LINES := [
	["BugBeard", "...and THAT is why it's got no handle! And then we all sang the one about the whale. You remember! You loved that one!"],
	["Donat", "(He nods.) Every word. What came after the whale?"],
	["", "BugBeard stops with his mouth open. A locust walks out of the beard, looks at Donat, and walks back in."],
	["BugBeard", "You hate that song."],
	["Donat", "..."],
	["BugBeard", "You HATE that song. You jumped into a harbour once to get away from it. You're keeping me talking. ME! HAHAHA! What for? What are you all DOING down there?"],
	["Donat", "(He gets up. His knees are still shaking. He draws his sword anyway.) I came up here to say no. It took me a while, that's all."],
	["BugBeard", "Oh, LAD. With swords? Like the old days? Come on, then! I'll even go easy on you!"],
]
const HINT := "The locusts in his beard see your blows coming. Davor's Cut (K) they can't see. With half a beard they see only every second blow, so keep hitting."
const WON_LINES := [
	["", "The cut goes in under his arm. BugBeard takes one step back, which nobody on his ship has ever seen him do, and looks down at himself with interest."],
	["BugBeard", "Where did you GET that? I never saw it! (He looks into his beard.) THEY never saw it! HAHAHA! Who taught you that?"],
	["Donat", "A book."],
	["BugBeard", "A BOOK! I should've let you learn to read years ago!"],
]
const LOST_LINES := [
	["", "Donat's knee goes, the same one as always, and then the rest of him. He is still holding the sword."],
	["BugBeard", "HA! Oh, that was lovely! You've got GOOD! You used to drop it by now! (He sets Donat upright by the collar and dusts him off.) Breathe, lad. Breathe."],
]
const END_LINES := [
	["", "A locust comes up out of the grain shaft. A small one, white all over with flour. It climbs into the beard and says something, at length."],
	["BugBeard", "...Under my feet? How many people? (He looks at the shaft. He looks at Donat. For a moment he is not laughing at all.) While you asked me about a MUG."],
	["Donat", "It was a good story."],
	["BugBeard", "It IS a good story! (And there it is again, all of the teeth.) So. New offer. You kneel down here and say aye, captain. Or every one of my darlings goes down that hole. Not the small ones. I'll make them BIG."],
	["", "Donat counts in his head. One group is on the water. The second is on the quay. That leaves one."],
	["Donat", "Give me a minute."],
	["BugBeard", "A minute! He wants a minute! Take a minute, I'm not a monster! (He sits down in his chair and counts out loud.) One! Two! Three! Four! ...What comes after a whale? HA! One! Two!"],
]

var world: TouchWorld
## "climb", "duel", or "" while the story is somewhere else.
var active := ""
var crates: Array[Crate] = []
var boss: BugbeardBoss
var _over := false
var _t := 0.0

func setup(touch: TouchWorld) -> void:
	world = touch
	name = "SiloRoof"
	z_index = 2000

func at(id: String) -> Vector2:
	return world.marker("roof_%s_at" % id)

## The scene the flags call for next, or "".
func pending() -> String:
	match world.tunnels.stage():
		2: return "" if world.has_flag(GrainTunnels.SILO_CLIMB_FLAG) else "climb"
		3: return "" if world.has_flag(GrainTunnels.SILO_DUEL_FLAG) else "duel"
	return ""

func status() -> String:
	if active == "duel":
		return "Donat, alone, on the great silo. Hold out against BugBeard. K is Davor's Cut."
	return "Donat, alone, on the great silo. Keep BugBeard looking at him, and not at the town."

## Puts Donat on the roof with BugBeard. Call it while the screen is dark, or when a save opens.
func enter() -> void:
	clear()
	active = pending()
	world._use_area("roof")
	world.sync()
	world.sync_party()
	world.party_donat.revive(world.party_donat.max_health)
	world.party_donat.glitch_meter = world.party_donat.glitch_meter_max()
	world.move_player(world._walkable(at("donat")))
	world.party_donat.global_position = world._walkable(at("donat"))
	world.party_donat.facing = Vector2.LEFT
	world.refresh_camera()
	for i in 4:
		var crate := Crate.new()
		crate.position = at("crate_%d" % (i + 1))
		world.actors_root.add_child(crate)
		crates.append(crate)
	world._stand_in(BugbeardBoss.ART % "full_1", at("bugbeard_near" if active == "duel" else "bugbeard"))
	world._refresh_status()

## The scene, once enter() has set it up.
func play() -> void:
	if active == "climb":
		world._play(CLIMB_LINES, func() -> void: _leave(GrainTunnels.SILO_CLIMB_FLAG))
	else:
		world._play(DUEL_LINES, start_duel)

## For a save that opens here.
func begin() -> void:
	enter()
	world._save()
	play()

func start_duel() -> void:
	_over = false
	world.fight.begin("bugbeard", world.party_donat.global_position, world.party_donat)
	world.party.select(1)
	boss = BugbeardBoss.new()
	boss.configure("touch_bugbeard", BugbeardBoss.ART % "full_1", world._walkable(at("bugbeard_near")), "touch_bugbeard")
	boss.escaped.connect(func() -> void: finish.call_deferred(true))
	boss.puzzled.connect(func() -> void: GameState.notify(HINT))
	world._add_boss(boss)
	world._refresh_status()

## The duel is over: BugBeard has had enough (`won`), or Donat is down.
func finish(won: bool) -> void:
	if _over or active != "duel":
		return
	_over = true
	world.fight.hold(true)
	boss.stop()
	GameState.bugbeard_health = boss.health
	if not won:
		world.party_donat.revive(1)
	world._play((WON_LINES if won else LOST_LINES) + END_LINES, func() -> void: _leave(GrainTunnels.SILO_DUEL_FLAG))

## Back to the MC and Opto, and the next group.
func _leave(flag: String) -> void:
	world._cut(func() -> void:
		world.fight.end()
		world.set_flag(flag)
		clear()
		world.party_donat.revive(world.party_donat.max_health)
		world.sync_party()
		world.tunnels.open(), world.tunnels.begin)

func clear() -> void:
	active = ""
	boss = null
	world._clear_stand_in()
	for crate in crates:
		if is_instance_valid(crate):
			crate.queue_free()
	crates.clear()

func _process(delta: float) -> void:
	_t += delta
	visible = active != ""
	if visible:
		queue_redraw()

## The great swarm, going round and round the silo: behind the north wall, and past the south one.
func _draw() -> void:
	var middle := world.marker("roof_rect_origin") + Vector2(360, 240)
	for i in 700:
		var a := i * 2.39996 + _t * (0.22 + 0.05 * sin(i))
		var far := 1.12 + 0.55 * fmod(i * 0.618, 1.0)
		var place := middle + Vector2(cos(a) * 214.0 * far, sin(a) * 186.0 * far) + Vector2(sin(_t * 3.0 + i), cos(_t * 4.0 + i)) * 4.0
		place = place.round()
		draw_rect(Rect2(place, Vector2(3, 1) if i % 4 == 0 else Vector2(2, 1)), Color("2a2430"))
		if int(_t * 16.0 + i) % 2:
			draw_rect(Rect2(place + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.86, 0.5, 0.8))

## A crate on the roof. It stands in the way until BugBeard's locusts run into it and eat it.
class Crate extends StaticBody2D:
	func _ready() -> void:
		add_to_group(BugbeardBoss.CRATES)
		collision_layer = ArenaTeams.WALLS
		z_index = 100 + int(position.y)
		var picture := Sprite2D.new()
		picture.texture = load(TouchWorld.PROPS % "crate")
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = Vector2(0, -7)
		add_child(picture)
		var box := RectangleShape2D.new()
		box.size = Vector2(21, 13)
		var shape := CollisionShape2D.new()
		shape.shape = box
		shape.position = Vector2(0, -3)
		add_child(shape)

	func eaten() -> void:
		var crumbs := Crumbs.new()
		crumbs.position = position
		get_parent().add_child(crumbs)
		GameAudio.play("hit", 200)
		queue_free()

## What the locusts leave of a crate.
class Crumbs extends Node2D:
	var t := 0.0

	func _ready() -> void:
		z_index = 90

	func _process(delta: float) -> void:
		t += delta
		modulate.a = clampf(3.0 - t, 0.0, 1.0)
		if t > 3.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for i in 16:
			var a := i * 2.39996
			var far := minf(1.0, t * 5.0) * (4.0 + i * 0.8)
			draw_rect(Rect2((Vector2(cos(a), sin(a) * 0.6) * far).round(), Vector2(2, 1)), Color("8a5a38") if i % 2 else Color("b8824e"))
		if t < 0.8:
			BugbeardBoss.draw_locusts(self, Vector2(0, -6), Vector2(14, 10), 30, t)
