class_name CruiserBrig
extends Node

## After the coil blows up in the Lasta: Greblo's ultimatum, the surrender, and the brig of
## Greblo's cruiser, where Sevina and Greblo question the Lastans one at a time. A child of
## DijkhavenWorld (`brig`). The map's fourth area, "brig" (tools/create_cruiser_brig.py).
##
## The ultimatum (after DijkhavenJobs.BLOCKADE_FLAG): surrender, or Sevina's ships bombard
##   Dijkhaven and everybody in it dies; then the choice again. Veki was hurt in the blast and
##   Greblo's medics took her; she is not in the brig, and nobody tells the Lastans where she is.
## Surrender (SURRENDER_FLAG): weapons taken, Anti-Hacker Handcuffs (Old Republic work that
##   glitching cannot get through), up the ramp of the cruiser, and the cut to the cell.
## 1. MC's talk (MC_TALK_FLAG). Sevina's offer: a place in the Army, because the last Brine was
##    a Republic Admin (a lie), and a talk with the Voice; Donat would die peacefully. The player
##    asks what they like (QUESTIONS), then answers three things: the Breecian plans (TOLD_FLAG),
##    Donat's peaceful death (PEACEFUL_FLAG), and the offer (JOINED_FLAG).
## 2. The cell (CELL_FLAG): the player talks to Opto. He is afraid; MC stands by him
##    (TOGETHER_FLAG), brushes him off (BRUSH_FLAG) or tells him to do what he thinks best
##    (BEST_FLAG). Opto asks MC to listen to his talk with his Brine powers.
## 3. Opto's talk, watched through MC's ears. Sevina offers him Dvornik's empty place as an
##    Istrator if he proves himself, uses what MC said, and Dalibor and Skamp.
##    Back in the cell, once she has gone, Opto decides (opto_accepts): any two of these bad and
##    he says yes: MC gave her the plans or joined; MC agreed to Donat's peaceful death; MC
##    did not stand by him in the cell. If he says yes he is led out (OPTO_JOINED_FLAG) and is
##    an enemy in the next part. OPTO_DONE_FLAG either way.
## 4. Donat is taken out and brought back (off screen). He said no (DONAT_FLAG).
## 5. Greblo comes for MC, to kill him whatever MC answered, and BugBeard's ship hits the
##    cruiser just in time (DONE_FLAG). The escape is CruiserEscape's.

const SURRENDER_FLAG := "dijkhaven_surrendered"
const MC_TALK_FLAG := "brig_mc_talked"
const TOLD_FLAG := "brig_mc_told_plans"
const PEACEFUL_FLAG := "brig_mc_peaceful_death"
const JOINED_FLAG := "brig_mc_joined"
const CELL_FLAG := "brig_cell_talked"
const TOGETHER_FLAG := "brig_cell_together"
const BRUSH_FLAG := "brig_cell_brushed_off"
const BEST_FLAG := "brig_cell_do_what_is_best"
const OPTO_DONE_FLAG := "brig_opto_decided"
const OPTO_JOINED_FLAG := "brig_opto_joined_republic"
const DONAT_FLAG := "brig_donat_back"
const DONE_FLAG := "brig_bugbeard_attack"

const SEVINA_ART := "res://assets/art/republic/sevina.png"
const GREBLO_ART := "res://assets/art/krizmani/greblo.png"
const GUARD_ART := ["res://assets/art/artichoke/objects/republic_guardsman.png", "res://assets/art/artichoke/objects/republic_soldier_3.png",
	"res://assets/art/artichoke/objects/republic_soldier.png", "res://assets/art/artichoke/objects/republic_guardsman.png"]
## The strip along the cell's bars, in the area's pixels, shut while the door is locked. It
## covers the door's gap (create_cruiser_brig.CELL_DOOR) and keeps the three far enough
## from the bars that the bars, drawn over them, don't hide them.
const CELL_FRONT := Rect2(16, 156, 212, 38)

const ULTIMATUM := [["Greblo", "You have one chance. Come out, or Dijkhaven burns with you in it."]]
const REFUSE_LINES := [
	["You", "No. We're not coming out."],
	["Greblo", "(He raises one hand to the sky.) Then you've chosen for the whole city."],
	["", "Above the clouds, Sevina's ships open fire. The first shells land on the harbour, then on the square, then everywhere."],
	["", "Dijkhaven burns until morning. Nobody on its islands lives to see it: not Kroon, not Joost, not the Lastans."],
]
const SURRENDER_LINES := [
	["You", "We surrender. Leave the city alone."],
	["Greblo", "Sensible. Weapons on the ground. All of them."],
	["", "Krizmani in grey come out of the dark. Donat's sword goes into a sack, then everything else you carry."],
	["Greblo", "Hands out. These are Anti-Hacker Handcuffs, made in the Old Republic. Glitch as much as you like. They were made for people like you."],
	["", "The cuffs close with a cold click. You try to glitch out of them, and the power runs into the steel and stops."],
	["Donat", "Where's Veki? Where did they take her?"],
	["Greblo", "Somewhere with doctors. That's all you need to know."],
	["", "Over the West Gate, Captain Kroon watches the Krizmani lead you away. She doesn't move."],
	["", "A grey warship comes down through the clouds onto the landing: a Republic cruiser, Greblo's. They march you up its ramp."],
]
const ARRIVE_LINES := [
	["", "The brig of Greblo's cruiser. One cell, two bunks for the three of you, and the engines humming through the floor."],
	["Donat", "Veki?"],
	["Opto", "They took her off the landing on a stretcher. Nobody's said where."],
	["Donat", "Then we ask, when somebody comes."],
	["", "Across the corridor, behind a low wall, Sevina sits at a table with a lamp on it. Greblo stands beside her."],
	["Greblo", "(He comes to the bars.) The Admin will see you one at a time. Hacker Lord. You first."],
]
const MC_OPENING := [
	["Sevina", "Sit. Don't look at the cuffs, they won't come off by looking."],
	["", "Greblo stands by the cabinet with his arms folded."],
	["Sevina", "I'll make you an offer. Then you can ask me what you like, and I'll answer what I want to."],
	["Sevina", "The last Brine before you was one of ours. A Republic Admin. He served the Republic all his life."],
	["Sevina", "So there's a place for you in the Army. A rank, a ship of your own, and everything you've done forgotten. In return, I want to talk with the Voice."],
	["Sevina", "And Donat. The Republic wants him dead, and that won't change. But if you work with me, he dies peacefully. No trial, no crowd. He goes to sleep."],
]
## The questions MC can ask: label, then Sevina's answer (and anything after it).
const QUESTIONS := [
	["Where is Veki?", [
		["Sevina", "Your engineer is alive. Where she is, and how long she stays that way, isn't your business tonight."]]],
	["Why do you want the Voice?", [
		["Sevina", "Because it isn't one of us, and it isn't one of the hackers. Something from outside our world talks through you. The Republic would like to hear it first."]]],
	["Who was the last Brine?", [
		["Sevina", "A good man. Loyal. He died old, in his own bed, with a medal on the wall."],
		["", "Behind her, Greblo looks at the floor."]]],
	["Why should I trust you?", [
		["Sevina", "You shouldn't. But you have no weapons and no ship, and those cuffs were made by cleverer people than either of us. I'm not asking for trust. I'm offering terms."]]],
	["What happens to Opto?", [
		["Sevina", "The boy is Kristof's son. I'll talk to him myself. He may be smarter than you."]]],
]
const PLANS_ASK := [["Sevina", "First, something small. The Breecians. What is their war plan, why are you going to Engineeria, and where will their navy strike?"]]
const PLANS_TOLD := [
	["", "You tell her what you know: Olgra's plans for the war, why you're bound for Engineeria, where the Breecian navy means to strike."],
	["Sevina", "(Writing.) Thank you. That wasn't so hard."],
]
const PLANS_KEPT := [
	["You", "..."],
	["Sevina", "Nothing? Fine. Silence is an answer too. It just costs more."],
]
const DONAT_ASK := [["Sevina", "Donat, then. Do we agree that he goes peacefully?"]]
const DONAT_GIVEN := [
	["You", "At least it'll be peaceful."],
	["Sevina", "It will. I'm glad you see it."],
]
const DONAT_KEPT := [
	["You", "Donat's life isn't yours to trade. It isn't mine either."],
	["Sevina", "Everybody's life is somebody's to trade. You'll learn that in the Army, or you won't learn it at all."],
]
const OFFER_ASK := [["Sevina", "And the offer. The Army, the rank, the Voice. Yes or no?"]]
const OFFER_TAKEN := [
	["You", "Yes. I'll join."],
	["Sevina", "Good. Greblo will see to the papers."],
	["", "Greblo's mouth twitches. He says nothing."],
	["Sevina", "Take him back. The Senator's boy next."],
]
const OFFER_REFUSED := [
	["You", "No."],
	["Sevina", "A pity. The last Brine said yes."],
	["", "Greblo glances at her, then away."],
	["Sevina", "Take him back. The Senator's boy next."],
]
const CELL_START := [
	["Opto", "What did she want?"],
]
const CELL_JOINED := [
	["You", "A place in the Army, for me. I told her yes."],
	["Opto", "...Did you mean it?"],
	["", "You don't answer. Not here, with a guard at the desk."],
]
const CELL_REFUSED := [
	["You", "A place in the Army, for me. I told her no."],
]
const CELL_FEAR := [
	["Donat", "(From the bunk.) She'll offer you something too, kid. She offers everybody something."],
	["Opto", "What if they're right? What if I'd be safer with them?"],
	["Opto", "Dalibor's alone on Skamp, and the Kiwis come every year. The Republic could stop them. We can't even stop a coil."],
]
const CELL_TOGETHER := [
	["You", "We get out of this together. All of us. And then we see to Dalibor."],
	["Opto", "...Together. Okay."],
]
const CELL_BRUSH := [
	["You", "Don't be stupid. They're the Republic."],
	["Opto", "Right. Stupid. Sorry I asked."],
]
const CELL_BEST := [
	["You", "Do what you think is best. It's your choice, not mine."],
	["Opto", "...Okay. Thanks. I think."],
]
const CELL_LISTEN := [
	["Opto", "Listen. When they take me in there, can you listen? With your Brine thing. I don't want to be alone in there."],
	["Voice", "These cuffs were made for hackers. We are not hackers. When he goes in, close your eyes, and I will take you in with him."],
	["Greblo", "(At the bars.) The Senator's boy. Up."],
]
const OPTO_TALK_START := [
	["", "You close your eyes. The cuffs go cold, then quiet, and the room comes back thin and blue at the edges. You are sitting with Opto at Sevina's table."],
	["Sevina", "Opto. Kristof's son. Sit. You're not a hacker, are you?"],
	["Opto", "I don't know what I am."],
	["Sevina", "I do. Your powers don't come from hacking. They came with your blood, from a Senator of the Old Republic. The Republic has room for a man like that. A uniform, a name, a seat one day."],
	["Sevina", "Dvornik's place is empty. An Istrator's place. Prove yourself to me, and in a few years it's yours."],
	["Opto", "Dvornik's?"],
	["Sevina", "He lost his armour to your captain, and his place to his own weakness. You wouldn't lose either."],
	["Sevina", "I want three things. The Breecian war plan. Why you're going to Engineeria. Where the Breecian navy will strike."],
]
const OPTO_HEARS_TOLD := [
	["Sevina", "Though I don't really need them from you. Your friend already told me everything. Why protect people who wouldn't protect you?"],
	["Opto", "He... told you?"],
]
const OPTO_HEARS_JOINED := [
	["Sevina", "He's joined us, by the way. He said yes at this table, an hour ago. Ask him."],
	["Opto", "(Quietly.) He told me."],
]
const OPTO_HEARS_NOTHING := [
	["Sevina", "Your friend told me nothing. Let's see if you're cleverer than he is."],
]
const OPTO_KEEPS_PLANS := [
	["Opto", "I won't tell you anything either."],
]
const OPTO_HEARS_PEACEFUL := [
	["Sevina", "And Donat? Your captain has already given up on him. 'At least it'll be peaceful.' His words."],
	["Opto", "(Very quietly.) He said that?"],
]
const OPTO_HEARS_DONAT_KEPT := [
	["Sevina", "Your captain wouldn't hear of a peaceful end for Donat. Sweet. It changes nothing."],
]
const OPTO_TEMPTED := [
	["Sevina", "Dalibor worked for us once, you know. A good official. Now he's on Skamp, alone, and the Kiwis take everything every harvest."],
	["Sevina", "Say yes, and a Republic garrison lands on Skamp next month. No more Kiwis. Dalibor grows old in peace. Say no, and he's on his own."],
	["Opto", "...Can I think about it?"],
	["Sevina", "Until I come back. Greblo, take him back."],
	["", "The blue fades. You open your eyes in the cell, and Greblo brings Opto back and locks the door."],
	["", "Down the corridor a door shuts. Sevina has gone back up to the bridge."],
]
const OPTO_SAYS_NO := [
	["Opto", "(He sits down next to you.) I'm not going with her."],
	["Opto", "She knew exactly what to say about Dalibor. That's how I know it's a lie."],
	["Donat", "Good lad."],
]
const OPTO_SAYS_YES := [
	["Opto", "(He doesn't sit down.) I'm going to say yes."],
	["Opto", "Somebody has to keep Dalibor safe. You can't, not from in here. I'm sorry."],
	["Donat", "Kid. Kid, don't."],
	["Opto", "(To the guard at the desk.) Tell the Admin my answer is yes."],
	["", "The guard unlocks the door. Greblo takes the cuffs off Opto's wrists, and Opto walks out down the corridor without turning round."],
]
const DONAT_OUT := [
	["Greblo", "(At the bars.) Donat. Your turn."],
	["Donat", "Finally. I was getting bored."],
]
const DONAT_BACK := [
	["", "The guards take Donat out. The door at the end of the corridor shuts behind him, and for a long time there's only the engines."],
	["", "Then the door opens again, and they push Donat back into the cell."],
	["Donat", "(Rubbing his wrists.) She offered me my freedom. Out of here, a new name, a little house somewhere. All I had to do was give her you."],
	["Donat", "I told her where she could put her little house."],
	["", "The engines change their note. Sevina's fleet is leaving Nizina, heading west for the Republic Base."],
]
const GREBLO_COMES := [
	["", "Boots in the corridor. Greblo stops at the bars with two guards."],
	["Greblo", "Hacker Lord. On your feet. You're coming with me."],
]
const GREBLO_JOINED := [
	["You", "Sevina said I'm joining the Army."],
	["Greblo", "Did you really believe her? The Republic wants every Brine dead. The last one too. He didn't die in his bed."],
]
const GREBLO_REFUSED := [
	["Greblo", "You said no to her. It would have made no difference if you'd said yes. The Republic wants every Brine dead."],
]
const ATTACK_LINES := [
	["Donat", "Take me instead. I'm the one the courts want!"],
	["Greblo", "Your turn will come. Open the cell."],
	["", "The whole cruiser lurches. Something has hit it from outside, hard. The lamps swing and the alarm starts to scream."],
	["Guard", "A ship off the port side! It's... it's BugBeard's!"],
	["Greblo", "BugBeard? Here?! (He shoves the guards towards the corridor.) To the guns! Leave them, they're cuffed!"],
	["Donat", "The man who wants my head just saved yours. I'm going to have to buy him a drink."],
]

var world: DijkhavenWorld
var sevina: Node2D
var greblo: Node2D
var guards: Array[Node2D] = []
var _door: StaticBody2D
var _shade: ColorRect
var _cut_tween: Tween
var _listen: ListenEdges
var _fire: ColorRect
var _fire_motion: Tween
var _asked: Array[int] = []
var _busy := false

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "Brig"
	sevina = _figure("Sevina", SEVINA_ART, 16)
	greblo = _figure("Greblo", GREBLO_ART, 16)
	for i in GUARD_ART.size():
		guards.append(_figure("Guard%d" % (i + 1), GUARD_ART[i], 10))
	_door = StaticBody2D.new()
	_door.name = "CellDoor"
	_door.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = CELL_FRONT.size
	shape.shape = box
	shape.position = world.marker("brig_rect_origin") + CELL_FRONT.get_center()
	_door.add_child(shape)
	world.add_child(_door)
	var layer := CanvasLayer.new()
	layer.name = "BrigCuts"
	layer.layer = 3
	world.add_child(layer)
	_fire = ColorRect.new()
	_fire.color = Color(0.55, 0.12, 0.05, 0.0)
	_fire.size = Vector2(640, 360)
	_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fire)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.color = Color(0.05, 0.04, 0.09, 0.0)
	_shade.size = Vector2(640, 360)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_shade)
	_listen = ListenEdges.new()
	_listen.name = "BrineListening"
	_listen.visible = false
	layer.add_child(_listen)
	world._spot("brig_bars", "Look at the cell door", "brig_cell_door_at")
	world.spots["brig_bars"].position += Vector2(0, -30)

func _figure(id: String, art: String, lift: int) -> Node2D:
	var node := Node2D.new()
	node.name = id
	var sprite := Sprite2D.new()
	sprite.texture = load(art)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = -lift
	node.add_child(sprite)
	node.visible = false
	world.actors_root.add_child(node)
	return node

func has(id: String) -> bool:
	return world.has_flag(id)

func in_brig() -> bool:
	return world.area == "brig"

func at(id: String) -> Vector2:
	return world.marker("brig_%s_at" % id)

## Sevina's chair: her marker is the nearest open cell, behind the chair's back, which would
## draw over her; she sits 8 pixels further forward, in front of it.
func sevina_spot() -> Vector2:
	return at("sevina") + Vector2(0, 8)

func _stand(node: Node2D, spot: Vector2) -> void:
	node.position = spot
	node.z_index = 100 + int(spot.y)
	node.visible = true

## Whether Opto says yes to Sevina: two of the three things went badly.
func opto_accepts() -> bool:
	var bad := 0
	if has(TOLD_FLAG) or has(JOINED_FLAG):
		bad += 1
	if has(PEACEFUL_FLAG):
		bad += 1
	if not has(TOGETHER_FLAG):
		bad += 1
	return bad >= 2

func opto_gone() -> bool:
	return has(OPTO_JOINED_FLAG)

# ---------- who is where ----------

## Everybody to where the saved flags put them.
func reset() -> void:
	# A save loaded in the middle of a cut: the cut's scene belongs to the game before it.
	if _cut_tween != null:
		_cut_tween.kill()
	_shade.color.a = 0.0
	_busy = false
	_asked.clear()
	_shade.color.a = 0.0
	_fire.color.a = 0.0
	_listen.visible = false
	sync()

func sync() -> void:
	var here := in_brig()
	for body: RaidSoldier in [world.party_opto, world.party_donat]:
		body.show_gear(not here)
	world.spots["brig_bars"].visible = here
	_door.process_mode = Node.PROCESS_MODE_INHERIT if here and not has(CruiserEscape.CELL_FLAG) else Node.PROCESS_MODE_DISABLED
	for node: Node2D in [sevina, greblo]:
		node.visible = false
	for guard in guards:
		guard.visible = false
	if not here:
		return
	# Sevina goes back up to the bridge after Opto's talk; Greblo comes and goes.
	if not has(OPTO_DONE_FLAG):
		_stand(sevina, sevina_spot())
		_stand(greblo, at("greblo"))
	# After BugBeard's hit the guards have all run to the guns.
	if not has(DONE_FLAG):
		_stand(guards[0], at("guard_1"))
		_stand(guards[1], at("guard_2"))
		_stand(guards[2], at("guard_3"))
		_stand(guards[3], at("guard_4"))
	var opto := world.party_opto
	var gone := opto_gone()
	opto.visible = not gone
	opto.process_mode = Node.PROCESS_MODE_DISABLED if gone else Node.PROCESS_MODE_INHERIT
	world.party.set_playable(opto, false)
	world.party.set_playable(world.party_donat, false)

## Puts the three (two, once Opto has gone) in the cell, each in their place.
func into_cell() -> void:
	world.party.select(0)
	world.move_player(world._walkable(at("mc")))
	for pair: Array in [[world.party_opto, "opto"], [world.party_donat, "donat"]]:
		var body: RaidSoldier = pair[0]
		var spot := world._walkable(at(String(pair[1])))
		body.place(spot)
		body.hold_at(spot, "hold")
	world.refresh_camera()

## A cut: the screen goes dark, `change` runs, and it comes back.
func _cut(change: Callable, then: Callable = Callable()) -> void:
	_busy = true
	world._scene_on = true
	_cut_tween = world.create_tween()
	var tween := _cut_tween
	tween.tween_property(_shade, "color:a", 1.0, 0.35)
	tween.tween_callback(change)
	tween.tween_interval(0.25)
	tween.tween_property(_shade, "color:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		_busy = false
		world._scene_on = false
		if then.is_valid():
			then.call())

func _play(lines: Array, finished: Callable = Callable(), choices: Array = []) -> void:
	world._play(lines, finished, choices)

## A choice whose action starts the next scene after this one has closed.
func _choice(label: String, action: Callable) -> Dictionary:
	return {"label": label, "action": func() -> void: action.call_deferred()}

func _step(flag: String) -> void:
	world.set_flag(flag)
	world._save()
	GameState.notify(status_text())

func status_text() -> String:
	if not has(SURRENDER_FLAG):
		return "Greblo's ultimatum: surrender, or Sevina's ships bombard Dijkhaven."
	if not has(MC_TALK_FLAG):
		return "Greblo's cruiser. Sevina wants to talk to you first."
	if not has(CELL_FLAG):
		return "Back in the cell. Talk to Opto."
	if not has(OPTO_DONE_FLAG):
		return "Listen to Opto's talk with Sevina."
	if not has(DONAT_FLAG):
		return "Sevina has sent for Donat."
	if not has(DONE_FLAG):
		return "Greblo is coming for you."
	return world.escape.status_text()

# ---------- the ultimatum ----------

## On a load, or when the departure ends: Greblo waits for the answer.
func arrive() -> void:
	if not has(DijkhavenJobs.BLOCKADE_FLAG):
		return
	if not has(SURRENDER_FLAG):
		if world.area == "dijk":
			ultimatum()
		return
	if has(DONE_FLAG):
		world.escape.arrive()
		return
	if not in_brig():
		return
	if not has(MC_TALK_FLAG):
		mc_talk()
	elif has(CELL_FLAG) and not has(OPTO_DONE_FLAG):
		opto_talk()
	elif has(OPTO_DONE_FLAG) and not has(DONAT_FLAG):
		donat_talk()
	elif has(DONAT_FLAG) and not has(DONE_FLAG):
		greblo_comes()

func ultimatum() -> void:
	_burn(0.0, 0.0)
	world.greblo_at_landing()
	_play(ULTIMATUM, Callable(), [_choice("Surrender to Greblo", surrender), _choice("Refuse", refuse)])

func refuse() -> void:
	var lines := REFUSE_LINES.duplicate(true)
	lines[2].append(_bombard)
	lines[3].append(func() -> void: _burn(0.92, 1.2))
	_play(lines, Callable(), [_choice("Back to Greblo's ultimatum", ultimatum)])

func _bombard() -> void:
	var tween := world.create_tween()
	var centre := world.player.global_position
	for i in 9:
		var offset := Vector2(sin(float(i) * 2.3) * 220.0, cos(float(i) * 1.7) * 120.0 - 30.0)
		tween.tween_callback(func() -> void: world.blast_at(centre + offset))
		tween.tween_interval(0.22 + 0.05 * float(i % 3))
	_burn(0.45, 1.5)

## The city's fire over the screen, to `alpha` in `seconds`.
func _burn(alpha: float, seconds: float) -> void:
	if is_instance_valid(_fire_motion):
		_fire_motion.kill()
	if seconds <= 0.0:
		_fire.color.a = alpha
		return
	_fire_motion = world.create_tween()
	_fire_motion.tween_property(_fire, "color:a", alpha, seconds)

func surrender() -> void:
	_play(SURRENDER_LINES, func() -> void:
		_cut(func() -> void:
			world.end_coil_departure()
			world._use_area("brig")
			world.set_flag(SURRENDER_FLAG)
			into_cell()
			sync()
			world._save(),
			func() -> void:
				GameState.notify(status_text())
				_play(ARRIVE_LINES, mc_talk)))

# ---------- 1. MC's talk ----------

func mc_talk() -> void:
	_cut(func() -> void:
		world.party.select(0)
		world.move_player(world._walkable(at("seat")))
		for pair: Array in [[world.party_opto, "opto"], [world.party_donat, "donat"]]:
			var body: RaidSoldier = pair[0]
			var spot := world._walkable(at(String(pair[1])))
			body.place(spot)
			body.hold_at(spot, "hold")
		_stand(greblo, at("greblo")),
		func() -> void: _play(MC_OPENING, _questions))

func _questions() -> void:
	var choices: Array = []
	for i in QUESTIONS.size():
		if not _asked.has(i):
			var index := i
			choices.append(_choice(String(QUESTIONS[i][0]), func() -> void: _ask(index)))
	choices.append(_choice("I've asked enough.", _ask_plans))
	_play([["Sevina", "Well? Ask, if you're going to." if _asked.is_empty() else "Anything else?"]], Callable(), choices)

func _ask(index: int) -> void:
	_asked.append(index)
	var lines: Array = [["You", String(QUESTIONS[index][0])]]
	lines.append_array(QUESTIONS[index][1])
	_play(lines, _questions)

func _ask_plans() -> void:
	_play(PLANS_ASK, Callable(), [
		_choice("Tell her what you know", func() -> void:
			world.set_flag(TOLD_FLAG)
			_play(PLANS_TOLD, _ask_donat)),
		_choice("Say nothing", func() -> void: _play(PLANS_KEPT, _ask_donat))])

func _ask_donat() -> void:
	_play(DONAT_ASK, Callable(), [
		_choice("\"At least it'll be peaceful.\"", func() -> void:
			world.set_flag(PEACEFUL_FLAG)
			_play(DONAT_GIVEN, _ask_offer)),
		_choice("\"Donat's life isn't yours to trade.\"", func() -> void: _play(DONAT_KEPT, _ask_offer))])

func _ask_offer() -> void:
	_play(OFFER_ASK, Callable(), [
		_choice("Accept her offer", func() -> void:
			world.set_flag(JOINED_FLAG)
			_play(OFFER_TAKEN, _back_from_mc_talk)),
		_choice("Refuse", func() -> void: _play(OFFER_REFUSED, _back_from_mc_talk))])

func _back_from_mc_talk() -> void:
	_cut(func() -> void:
		into_cell()
		world.set_flag(MC_TALK_FLAG)
		world._save(),
		func() -> void: GameState.notify(status_text()))

# ---------- 2. the cell ----------

## Opto and Donat, when the player talks to them here. True when it was the brig's to answer.
func companion_talk(id: String) -> bool:
	if not in_brig() or not has(SURRENDER_FLAG):
		return false
	if _busy or world._scene_on:
		return true
	if id == "opto":
		if has(MC_TALK_FLAG) and not has(CELL_FLAG):
			cell_talk()
		elif not has(MC_TALK_FLAG):
			_play([["Opto", "Go on. She's waiting for you."]])
		else:
			_play([["Opto", "(He stares at the lamp across the corridor.) I can still hear her voice."]])
	else:
		if has(DONAT_FLAG):
			_play([["Donat", "Little house. Ha."]])
		elif has(OPTO_JOINED_FLAG):
			_play([["Donat", "He's a kid. Kids make mistakes. We'll get him back."]])
		else:
			_play([["Donat", "Two bunks. I'm not sharing. I'm old and I snore."]])
	return true

func cell_talk() -> void:
	var lines: Array = CELL_START.duplicate(true)
	lines.append_array(CELL_JOINED if has(JOINED_FLAG) else CELL_REFUSED)
	lines.append_array(CELL_FEAR)
	_play(lines, Callable(), [
		_choice("\"We get out of this together.\"", func() -> void: _cell_answer(TOGETHER_FLAG, CELL_TOGETHER)),
		_choice("\"Don't be stupid.\"", func() -> void: _cell_answer(BRUSH_FLAG, CELL_BRUSH)),
		_choice("\"Do what you think is best.\"", func() -> void: _cell_answer(BEST_FLAG, CELL_BEST))])

func _cell_answer(flag: String, lines: Array) -> void:
	world.set_flag(flag)
	var all: Array = lines.duplicate(true)
	all.append_array(CELL_LISTEN)
	_play(all, func() -> void:
		world.set_flag(CELL_FLAG)
		world._save()
		opto_talk())

# ---------- 3. Opto's talk ----------

func opto_talk() -> void:
	_cut(func() -> void:
		into_cell()
		var opto := world.party_opto
		opto.place(world._walkable(at("seat")))
		opto.hold_at(opto.global_position, "hold")
		_stand(sevina, sevina_spot())
		_stand(greblo, at("greblo"))
		_listen.visible = true,
		func() -> void:
			var lines: Array = OPTO_TALK_START.duplicate(true)
			if has(TOLD_FLAG):
				lines.append_array(OPTO_HEARS_TOLD)
			if has(JOINED_FLAG):
				lines.append_array(OPTO_HEARS_JOINED)
			if not has(TOLD_FLAG) and not has(JOINED_FLAG):
				lines.append_array(OPTO_HEARS_NOTHING)
			lines.append_array(OPTO_KEEPS_PLANS)
			lines.append_array(OPTO_HEARS_PEACEFUL if has(PEACEFUL_FLAG) else OPTO_HEARS_DONAT_KEPT)
			lines.append_array(OPTO_TEMPTED)
			var back := lines.size() - 2
			lines[back] = lines[back] + [func() -> void:
				_listen.visible = false
				into_cell()
				sevina.visible = false]
			_play(lines, _opto_decides))

func _opto_decides() -> void:
	sevina.visible = false
	if opto_accepts():
		_play(OPTO_SAYS_YES, func() -> void:
			_cut(func() -> void:
				world.set_flag(OPTO_JOINED_FLAG)
				world.set_flag(OPTO_DONE_FLAG)
				sync()
				world._save(),
				donat_talk))
	else:
		_play(OPTO_SAYS_NO, func() -> void:
			world.set_flag(OPTO_DONE_FLAG)
			world._save()
			donat_talk())

# ---------- 4. Donat, off screen ----------

func donat_talk() -> void:
	_stand(greblo, at("cell_door"))
	_play(DONAT_OUT, func() -> void:
		_cut(func() -> void:
			world.party_donat.visible = false,
			func() -> void:
				var lines: Array = DONAT_BACK.duplicate(true)
				lines[1] = lines[1] + [func() -> void:
					world.party_donat.visible = true
					greblo.visible = false]
				if not opto_gone():
					lines.insert(1, ["Opto", "What do you think she's offering him?"])
					lines.insert(2, ["You", "Something he wants."])
				_play(lines, func() -> void:
					world.set_flag(DONAT_FLAG)
					world._save()
					greblo_comes())))

# ---------- 5. Greblo, and BugBeard ----------

func greblo_comes() -> void:
	_stand(greblo, at("cell_door"))
	_stand(guards[0], at("cell_door") + Vector2(-22, 6))
	_stand(guards[1], at("cell_door") + Vector2(22, 6))
	var lines: Array = GREBLO_COMES.duplicate(true)
	lines.append_array(GREBLO_JOINED if has(JOINED_FLAG) else GREBLO_REFUSED)
	var attack: Array = ATTACK_LINES.duplicate(true)
	attack[2] = attack[2] + [_bugbeard_hits]
	attack[4] = attack[4] + [func() -> void:
		greblo.visible = false
		for guard in guards:
			guard.visible = false]
	lines.append_array(attack)
	_play(lines, func() -> void:
		world.set_flag(DONE_FLAG)
		world._save()
		world.escape.begin())

func _bugbeard_hits() -> void:
	world.shake_camera(1.1, 7.0)
	GameAudio.play("blast")
	world.blast_at(world.marker("brig_rect_origin") + Vector2(520, 40), "BugBeardHit")
	_burn(0.35, 0.12)
	_fire_motion.tween_property(_fire, "color:a", 0.18, 0.6)

## Static at the edges of the screen while MC listens with his Brine powers, in his colours.
class ListenEdges extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var colours := [Color("2ee6f0"), Color("e83ccf"), Color("3d6cf0"), Color("f2d23a")]
		var tick := int(_t * 12.0)
		for i in 70:
			var h := (tick * 31 + i * 17) % 97
			var side := i % 4
			var along := float((h * 13 + i * 29) % 640)
			var depth := float(2 + h % 9)
			var length := float(6 + h % 22)
			var colour: Color = colours[(h + i) % 4]
			colour.a = 0.55
			var rect: Rect2
			match side:
				0: rect = Rect2(along, 0, length, depth)
				1: rect = Rect2(along, 360 - depth, length, depth)
				2: rect = Rect2(0, fmod(along, 360.0), depth, length)
				_: rect = Rect2(640 - depth, fmod(along, 360.0), depth, length)
			draw_rect(rect, colour)
		draw_rect(Rect2(0, 0, 640, 360), Color(0.2, 0.75, 0.95, 0.07))
