class_name KySummitScenes
extends RefCounted

## The cutscenes of the fight on top of the KinderYouth volcano, the Oath
## Terrace (concept art/concepts/ky_summit_concept.png, Gregorio's kit
## art/concepts/gregorio_summit_kit_concept.png; story decided by the user
## 2026-11-29). The fight controller (KySummit, scripts/world/ky_summit.gd)
## awaits each one at its moment and restarts the fight itself afterwards:
##
##   await KySummitScenes.arrival(self)            # before the fight
##   await KySummitScenes.kud_surrender(self, f)   # each KUD Admin as he gives up
##   await KySummitScenes.gregorio_steps_in(self)  # after the last KUD surrenders
##   await KySummitScenes.stage_two(self)          # Gregorio below half health
##   await KySummitScenes.low_point(self)          # the escorts and the soldiers, then Veki
##   await KySummitScenes.brine_cutter(self)       # Banishing fails on the MC
##   await KySummitScenes.ending(self)             # the MC has beaten Gregorio
##
## What the scenes read from ctx (the controller node):
##  - ctx.world: the PhoenixWorld, or null (the smoke test). Used for the
##    camera (_camera, _look_to) and screen_flash. Without it the scenes still
##    play, with no camera moves or flashes.
##  - ctx.point(id) -> Vector2: a summit point in world pixels. Used:
##    ks_stair_at, ks_olgra, ks_gregorio, ks_pulpit, ks_throat,
##    ks_ship, ks_ramp, ks_kids_knoll, ks_mast_cut, ks_mast_end.
##  - ctx.actor(id) -> Node2D or null: "mc" (the MC's body), "donat", "opto",
##    "olgra", "gregorio", "malko", "bojko", "stipki".
##  - ctx.kids() -> Array: the children's nodes.
##  - ctx.cut_mast(): drops the mast prop across the Saddle and adds its walk
##    mask (the ending calls it before the MC and Olgra cross).
## While a scene runs the controller keeps every fighter still; the scenes move
## people by tweening their global_position.
##
## What the scenes make, all children of ctx so a load that frees the
## controller frees them too: the pocket items, the lava glow round the throat
## ("KsLavaGlow", from stage_two on), the escort ships, ladders, bombs and the
## soldiers who are only in the scene (all gone by the end of low_point), and
## the Needle ("KsNeedle", needle(ctx)): it hovers at ks_ship from the end of
## low_point, and at the end of the ending it flies off with everyone aboard.
##
## Every wait (a line of dialogue, a timer, a tween) belongs to ctx, so when a
## load frees ctx the coroutine is dropped and never resumes into a freed
## controller.
##
## The Oath Seal itself is OathSeal (scripts/actors/oath_seal.gd): arrival
## stamps it at Olgra's feet (OathSeal.stamp, under ctx), and the ending
## releases every seal that holds her.

const ART := "res://assets/art/phoenix/"
const NEEDLE_ART := ART + "needle.png"
const SOLDIER_ART := [ART + "soldier_cossack.png", ART + "soldier_chokha.png"]
const SCENE_DONE := "ks_scene_done"
const NEEDLE_NAME := "KsNeedle"
const GLOW_NAME := "KsLavaGlow"
## Ships, bombs and blasts are drawn over everything on the terrace.
const SKY_Z := 4096
## Where a pocket item shows, from the feet of whoever holds it.
const HAND := Vector2(12, -30)
## The speaker names in the lines and the ctx.actor id each one is.
const ACTORS := {"MC": "mc", "Donat": "donat", "Opto": "opto", "Olgra": "olgra", "Gregorio": "gregorio",
	"Malko": "malko", "Bojko": "bojko", "Štipki": "stipki"}

# ---------- the scenes ----------

## The party comes up the Oath Stair. Gregorio looks in the Bottomless Pocket
## (a sausage, his own portrait, a very angry cat), pulls out the Oath Seal and
## stamps it at Olgra's feet, and the KUD come at the MC, Donat and Opto.
static func arrival(ctx: Node) -> void:
	var gregorio := _actor(ctx, "gregorio")
	var olgra := _actor(ctx, "olgra")
	await _say(ctx, [
		["", "The Oath Stair comes out in the face of Bell Knoll, at the very top of the volcano. Hot wind, falling ash, and the Phoenix Fire burning on the Crown."],
		["", "Gregorio stands at the pulpit above the tiers. Malko waits on the tiers, Bojko on the Oath Ring, his lance level. Štipki sits on the Mast Walk with his bow across his knees."],
		["Štipki", "(He waves.) I said they would come up. Didn't I say so?"],
		["Gregorio", "You did, Štipki. (To the party.) Good evening. You have brought my children all the way up the mountain. Thank you. It saves me the stairs."],
		["Olgra", "They are not yours."],
		["Gregorio", "Two hundred and six. I fed you from the day you could hold a spoon. (He sighs.) Well. I brought something for you especially."],
	])
	await _look(ctx, _at(gregorio, ctx, "ks_gregorio"))
	await _say(ctx, [["", "He puts his hand into his coat, into the Bottomless Pocket, and feels about. Out comes a smoked sausage."]])
	var item := _hold_up(ctx, gregorio, "ks_sausage.png")
	await _say(ctx, [["Gregorio", "(He looks at it, and puts it back.) Not that."]])
	await _put_back(ctx, item)
	item = _hold_up(ctx, gregorio, "ks_portrait.png")
	await _say(ctx, [
		["", "Next, a framed portrait of himself, in oils."],
		["Gregorio", "(He considers it for a moment.) A good likeness."],
	])
	await _put_back(ctx, item)
	item = _hold_up(ctx, gregorio, "ks_cat.png", true)
	await _say(ctx, [
		["", "Next, a cat. A very angry cat."],
		["Opto", "Is that... a cat?"],
		["Gregorio", "(He holds it at arm's length while it hisses and claws at the air, and lowers it back into the pocket with perfect dignity.) Ah. Here."],
	])
	await _put_back(ctx, item)
	item = _hold_up(ctx, gregorio, "oath_seal.png")
	await _say(ctx, [
		["", "At last, a gold seal the size of a fist, with his own face on it."],
		["Gregorio", "The Oath Seal. Everyone who stands on this terrace swears to Breecia. You, Olgra, will swear twice."],
	])
	await _look(ctx, _at(olgra, ctx, "ks_olgra"))
	await _stamp(ctx, gregorio, olgra, item)
	await _say(ctx, [
		["", "He is down the tiers in a flicker of red and white, faster than anyone can lift a blade, and stamps the seal into the stone at Olgra's feet. Then he is back at the pulpit, straightening his cuffs."],
		["Olgra", "(Red and white light crawls up to her knees. Her feet do not move.) A Ground Trap. ...It isn't running out."],
		["Gregorio", "It will not, while the seal is there. Stand still and watch, two hundred and six. You were always good at that."],
		["Donat", "(He draws his sword.) Then we take the seal off him."],
		["Gregorio", "Malko, Bojko, Štipki. (He rests his hands on the pulpit.) Alive, please. Not the children."],
		["Malko", "(He fills his lungs and lifts the war pipes.) Sorry, lads. Orders."],
		["Bojko", "(The lance comes round to the MC.) For the President."],
		["Štipki", "(He nocks an arrow, pleasantly.) Opto. We have met. Let's see if the bridge was luck."],
		["Opto", "(His shield comes up.) It wasn't."],
	])
	await _look_back(ctx)

## A KUD Admin is beaten and gives up. `fighter` is his node (KudMalko,
## KudBojko, KudStipki, or any node whose name or kind says which), or the id
## "malko", "bojko" or "stipki".
static func kud_surrender(ctx: Node, fighter: Variant) -> void:
	match _kud_id(fighter):
		"malko":
			await _say(ctx, [
				["Malko", "(He drops to one knee and lets the pipes fall with a groan.) Enough, enough! I yield. I'm too old to be thrown off a volcano."],
				["Opto", "(Out of breath.) He's nicer when he's losing."],
			])
		"bojko":
			await _say(ctx, [
				["Bojko", "(He drives the butt of his lance into the stone and kneels beside it.) The President said fight. He did not say die. I yield."],
				["Olgra", "(From inside the trap.) Stay down, Bojko. For once."],
			])
		"stipki":
			await _say(ctx, [
				["Štipki", "(He unstrings the bow and sits down on the rock, and leaves the bottle on his belt corked.) Twice in one night. I yield. A goat knows when to get off a cliff."],
				["Opto", "Told you it wasn't luck."],
			])

## The last KUD is down: Gregorio breaks Olgra's seal, restores the full squad,
## and comes down from the pulpit to fight them. The children stay on the knoll.
static func gregorio_steps_in(ctx: Node) -> void:
	var gregorio := _actor(ctx, "gregorio")
	await _look(ctx, _at(gregorio, ctx, "ks_gregorio"))
	var olgra := _actor(ctx, "olgra")
	var lines: Array = [
		["", "On the Crown, Gregorio unbuttons his coat. Under it he wears armour: dark plates like an Istrator's, cut to fit him."],
		["Gregorio", "My Admins, beaten on my own mountain. (He comes down the pulpit stair one step at a time.) Breecia has stood twenty years against the Republic. It did not stand on Malko."],
		["Gregorio", "And I will not let you say an Oath Seal won this for me."],
		["", "He closes his hand. The red and white light at Olgra's feet snaps out."],
		["Olgra", "Finally."],
		["Voice", "I have the defence. You choose the strike."],
	]
	if _actor(ctx, "malko") != null:
		lines.append(["Malko", "(From the ground.) Thank you, Mr President."])
	lines.append_array([
		["Gregorio", "(He looks at the four of them, one after another, the way he looks at a new carpet.) Donat. Opto. Olgra. And the one with the white eyes. Four. Good. Against one, people would say I was showing off."],
		["Gregorio", "(Over their heads, to the knoll.) Children, stay where you are. This will not take long."],
		["Donat", "(He draws his sword.) It will take as long as it takes."],
		["Opto", "(His shield comes up.) Does he ever stop talking?"],
	])
	await _say(ctx, lines)
	_release_seal(ctx, olgra)
	await _look_back(ctx)
	var mc := _actor(ctx, "mc")
	var walks: Array[Tween] = []
	# The three companions come up level with the MC.
	if mc != null:
		for pair: Array in [["donat", Vector2(-26, 8)], ["opto", Vector2(26, 8)], ["olgra", Vector2(0, 22)]]:
			var who := _actor(ctx, String(pair[0]))
			if who != null:
				walks.append(_walk(ctx, who, mc.global_position + (pair[1] as Vector2), 0.8))
	if gregorio != null and mc != null:
		walks.append(_walk(ctx, gregorio, mc.global_position + Vector2(0, -48), 1.4))
	await _all(ctx, walks)
	await _say(ctx, [
		["Gregorio", "(He reaches into the Pocket, and the halberd comes out at the first try.) Now. Let me see what a Brine can do, with friends."],
	])

## Gregorio below half health: he flies back up to the pulpit and drives the
## Glitching Rod into it. The volcano wakes and the lava fills the Oath Ring.
## The controller draws the lava; this is the lines, the shaking and the glow.
static func stage_two(ctx: Node) -> void:
	var gregorio := _actor(ctx, "gregorio")
	await _say(ctx, [["Gregorio", "(He touches his lip and looks at the blood on his glove.) Enough."]])
	await _look(ctx, _point(ctx, "ks_pulpit"))
	if gregorio != null:
		await _fly(ctx, gregorio, _point(ctx, "ks_gregorio"), 1.0)
	await _say(ctx, [["", "He rises on the Golden Boots, back up to the pulpit, and drives the Glitching Rod down into the stone: through it, into the mountain."]])
	_flash(ctx, Color(1.0, 0.25, 0.15, 0.55), 0.8)
	_sparks(ctx, _point(ctx, "ks_pulpit"), 14)
	await _shake(ctx, 1.6, 6.0)
	_lava_glow(ctx)
	await _look(ctx, _point(ctx, "ks_throat"))
	await _shake(ctx, 1.2, 4.0)
	await _say(ctx, [
		["", "The mountain answers. The ground shudders, and far down in the throat the lava climbs: past the great hall floor, past the dormitories, up over the lip of the Oath Ring."],
		["Opto", "The floors! Everything under us is lava!"],
		["Donat", "Children, up the back stair! Onto the top of the knoll, now!"],
		["Olgra", "(The lava light on her face.) He's woken it. He would burn the whole school to keep it."],
		["Gregorio", "This mountain was here before the Republic, and before me. Let it decide who is right. (He holds out his hand.) Come up, if you can."],
	])
	await _look_back(ctx)

## Escort ships come over the crater and soldiers flood up the Oath Stair and
## down rope ladders to the children on the knoll. Donat and Opto cannot hold
## them all. Then Veki comes in fighting in the Needle: she bombs the soldiers
## and drives the escorts off, and the Needle stays hovering at ks_ship.
static func low_point(ctx: Node) -> void:
	var knoll: Vector2 = _point(ctx, "ks_kids_knoll")
	var stair: Vector2 = _point(ctx, "ks_stair_at")
	var throat: Vector2 = _point(ctx, "ks_throat")
	var reach := maxf(160.0, throat.distance_to(_point(ctx, "ks_pulpit")))
	await _look(ctx, knoll)
	await _shake(ctx, 0.8, 2.0)
	var hovers: Array[Vector2] = [knoll + Vector2(60, -120), throat + Vector2(-reach * 0.1, -reach * 0.8), throat + Vector2(reach * 0.5, -reach * 0.6)]
	var escorts: Array[Node2D] = []
	var flights: Array[Tween] = []
	for k in hovers.size():
		var escort := _sky_sprite(ctx, "KsEscort%d" % k, ART + "ks_escort.png", hovers[k] + Vector2(reach * 1.6, -reach * 0.7), 1.2)
		escorts.append(escort)
		flights.append(_glide(ctx, escort, hovers[k], 2.2 + k * 0.4))
	await _say(ctx, [["", "Engines over the crater. Three Breecian escorts come in low over the rim, red pennants snapping in the hot wind, and hang above the terrace."]])
	await _all(ctx, flights)
	await _say(ctx, [["Gregorio", "(He does not look up.) I sent for them when Štipki came up the wall. The children are going back to school."]])
	# Donat runs for the stair head, Opto for the children on the knoll.
	var donat := _actor(ctx, "donat")
	var opto := _actor(ctx, "opto")
	var dashes: Array[Tween] = []
	if donat != null:
		dashes.append(_walk(ctx, donat, stair + Vector2(0, -16), 0.9))
	if opto != null:
		dashes.append(_walk(ctx, opto, knoll + Vector2(0, 8), 0.9))
	# The ladders from the first escort to the knoll, and the soldiers on them and on the stair.
	var ladder := _ladder(ctx, escorts[0], knoll + Vector2(46, 0))
	var soldiers: Array[Node2D] = []
	var runs: Array[Tween] = []
	for k in 10:
		var from := stair + Vector2(randf_range(-6, 6), 8)
		var to := knoll + Vector2(-40 + (k % 5) * 14, 26 + floori(k / 5.0) * 14)
		var soldier := _figure(ctx, "KsSoldier%d" % k, SOLDIER_ART[k % 2], from)
		soldier.modulate.a = 0.0
		soldiers.append(soldier)
		runs.append(_walk(ctx, soldier, to, 1.6, 0.25 * k, true))
	for k in 4:
		var top := ladder.global_position
		var soldier := _figure(ctx, "KsLadderSoldier%d" % k, SOLDIER_ART[(k + 1) % 2], top)
		soldier.modulate.a = 0.0
		soldiers.append(soldier)
		runs.append(_walk(ctx, soldier, knoll + Vector2(46 + (k % 2) * 14 - 7, 4 + floori(k / 2.0) * 10), 1.4, 0.5 + 0.5 * k, true))
	await _say(ctx, [["", "Rope ladders drop from the escorts onto the knoll, and on the Oath Stair boots ring on the steps: soldiers, dozens of them, with sabres and spears, coming up out of the chapel."]])
	runs.append_array(dashes)
	await _all(ctx, runs)
	var kids := _kids(ctx)
	var grabbed: Node2D = kids[0] if not kids.is_empty() else null
	var grabbed_from := grabbed.global_position if grabbed != null else Vector2.ZERO
	if grabbed != null:
		var grabber := soldiers[soldiers.size() - 1]
		await _all(ctx, [_walk(ctx, grabber, grabbed_from + Vector2(10, 0), 0.5)])
		_walk(ctx, grabber, grabbed_from + Vector2(30, -4), 0.8)
		_walk(ctx, grabbed, grabbed_from + Vector2(20, -4), 0.8)
	await _say(ctx, [
		["Donat", "(He runs for the stair head, plants himself in it and puts the first two down.) Opto! The ladders!"],
		["Opto", "(He gets to the knoll first, and his shield stretches round the children on the knoll's top, and spears hammer on it.) There are too many! I can't hold it all the way round!"],
		["", "A soldier has Luka by the coat and is dragging him to the ladder. Another reaches past the shield for a girl's arm."],
		["Gregorio", "You see? It does not matter how well you fight. A country is bigger than three fighters."],
	])
	# The Needle dives out of the ash and bombs the stair head and the foot of the ladder.
	var ship := _needle(ctx, knoll + Vector2(-reach * 1.4, -reach * 1.2))
	await _say(ctx, [["", "A thin scream above the ash cloud. The Needle, obsidian and red, dives out of it straight through the escorts' line."]])
	await _all(ctx, [_glide(ctx, ship, stair + Vector2(-20, -110), 1.2)])
	var stair_bomb := _bomb(ctx, ship.global_position, stair + Vector2(0, 30))
	await _all(ctx, [_glide(ctx, ship, knoll + Vector2(70, -100), 0.8)])
	var ladder_bomb := _bomb(ctx, ship.global_position, knoll + Vector2(60, 26))
	await _all(ctx, [stair_bomb, ladder_bomb])
	# The soldiers near the blasts are thrown and run back down; the boy is let go.
	_scatter(ctx, soldiers, stair)
	ladder.queue_free()
	if grabbed != null:
		_walk(ctx, grabbed, grabbed_from, 0.6)
	await _wait(ctx, 0.9)
	await _say(ctx, [
		["Veki", "(Over the Needle's speaker.) Sorry I'm late. Somebody parked three escorts in my airspace."],
		["Veki", "Kids, heads down! Soldiers, keep running!"],
	])
	# The escorts turn on her: one bomb on the first one's back, and she pulls the other two off over the rim.
	await _all(ctx, [_glide(ctx, ship, escorts[0].global_position + Vector2(0, -50), 0.9)])
	await _all(ctx, [_bomb(ctx, ship.global_position, escorts[0].global_position)])
	_sink(ctx, escorts[0], throat + Vector2(reach * 1.4, reach * 0.4))
	var away := throat + Vector2(reach * 2.2, -reach * 1.6)
	_glide(ctx, escorts[1], away + Vector2(-30, 20), 2.0, 0.3)
	_glide(ctx, escorts[2], away + Vector2(10, 40), 2.0, 0.5)
	await _all(ctx, [_glide(ctx, ship, away, 1.6)])
	await _say(ctx, [
		["", "The escorts turn on her. The Needle drops a bomb square on the first one's back, and it goes down smoking beyond the rim. The other two chase her into the ash cloud."],
		["Olgra", "(Still held, her head tilted to the sky.) Two engines, turning back to the city. The third is not turning anywhere."],
		["Gregorio", "(He watches the smoke beyond the rim, and for the first time he is not smiling.) That ship belongs to Breecia."],
	])
	for escort in escorts:
		if is_instance_valid(escort):
			escort.queue_free()
	ship.scale.x = -absf(ship.scale.x)
	await _all(ctx, [_glide(ctx, ship, _point(ctx, "ks_ship"), 2.0)])
	ship.scale.x = absf(ship.scale.x)
	await _say(ctx, [
		["Veki", "Malko said keep her as long as I like. (The Needle settles beside the knoll.) I'll hold her here. Nobody gets on without a ticket."],
		["Opto", "(He lowers his shield, shaking.) She bombed them. She actually bombed them."],
		["Donat", "(He wipes his sword.) Good pilot."],
	])
	await _look_back(ctx)

## Gregorio swings the Banishing sword through the MC and nothing happens: the
## MC is a Brine. He works it out, looks in the Pocket again and pulls out the
## Brine Cutter. Where he got it is a held-back clue: he only says he came
## across it, and the Velvet Pups are not named.
static func brine_cutter(ctx: Node) -> void:
	var gregorio := _actor(ctx, "gregorio")
	var mc := _actor(ctx, "mc")
	# gregorio-kit's sword picture, held up for the scene only.
	var sword := _hold_up(ctx, gregorio, "banishing_sword.png")
	await _say(ctx, [
		["", "Gregorio draws the Banishing sword. Its blade is violet, and the air bends round it."],
		["Gregorio", "I did not want to do this. Hold still. It does not hurt, they tell me."],
	])
	if gregorio != null and mc != null:
		await _all(ctx, [_walk(ctx, gregorio, mc.global_position + Vector2(-18, -6), 0.4)])
		_flash(ctx, Color(0.55, 0.2, 0.8, 0.45), 0.5)
		await _shake(ctx, 0.3, 3.0)
	await _put_back(ctx, sword)
	await _say(ctx, [
		["", "The blade goes through the MC, shoulder to hip, in a sheet of violet light. Nothing happens."],
		["Gregorio", "(He looks at the sword. Then at the MC's white eyes.) ...Of course. Of course it doesn't."],
		["Gregorio", "A Brine is not a hacker. The Banishing sword will not work on you... but I have something that will."],
	])
	var item := _hold_up(ctx, gregorio, "ks_sausage.png")
	await _say(ctx, [["Gregorio", "(The sausage again. He puts it back without looking at it.)"]])
	await _put_back(ctx, item)
	item = _hold_up(ctx, gregorio, "ks_brine_cutter.png")
	await _say(ctx, [
		["", "Then a blade, pale and plain, with a grip wrapped in old velvet."],
		["Gregorio", "I came across this a long time ago. Never knew what it was for, until I met you. I think I will call it... the Brine Cutter."],
		["Opto", "Why does that one look worse?"],
	])
	await _put_back(ctx, item)

## The MC has beaten Gregorio. He is down (not dead: see the TODO), the Oath
## Seal breaks and Olgra is free; the children board the Needle; the MC cuts
## the mast and the MC and Olgra cross it to the ramp; the Needle flies off
## with everyone aboard. Afterwards the party and the children are hidden and
## the controller moves the story on.
static func ending(ctx: Node) -> void:
	var gregorio := _actor(ctx, "gregorio")
	var olgra := _actor(ctx, "olgra")
	var mc := _actor(ctx, "mc")
	await _look(ctx, _at(gregorio, ctx, "ks_gregorio"))
	await _say(ctx, [
		["", "Gregorio goes down on the tiers. The Brine Cutter falls out of his hand."],
		["Gregorio", "(On one knee, the armour cracked across.) Twenty years... (A short laugh.) They will write that it took three of you. Write it well, Malko."],
	])
	await _look(ctx, _at(olgra, ctx, "ks_olgra"))
	await _say(ctx, [["Olgra", "(She looks up from the knoll.) Two hundred and six has a name. Olgra."]])
	await _gregorio_dies(ctx, gregorio, olgra)
	await _look(ctx, _point(ctx, "ks_ship"))
	await _shake(ctx, 1.0, 4.0)
	var ship := needle(ctx)
	if ship == null:
		ship = _needle(ctx, _point(ctx, "ks_ship"))
	await _say(ctx, [
		["", "The mountain has not finished. Lava spills out over the Notch, and the low tier and the Saddle go under."],
		["Veki", "(The Needle drops beside the knoll, ramp down.) Everybody on! Children first, then whoever is fastest!"],
	])
	var ramp: Vector2 = _point(ctx, "ks_ramp")
	var boarding: Array[Tween] = []
	var kids := _kids(ctx)
	for k in kids.size():
		boarding.append(_walk(ctx, kids[k], ramp, 1.0, 0.25 * k, false, true))
	await _all(ctx, boarding)
	var aboard: Array = [["Donat", "(He lifts the last child onto the ramp.) That's all of them. Luka too."]]
	if _actor(ctx, "malko") != null:
		aboard.append(["Malko", "(He hauls Bojko up by the collar. Štipki is already bounding up the Mast Walk like a goat.) Go! We know our own way down this mountain!"])
	aboard.append_array([
		["Opto", "(From the ramp.) You two are on the wrong side! The Saddle's gone!"],
		["Donat", "(He points his sword at the mast on the Mast Walk.) The mast. Cut it, and it falls across."],
	])
	await _say(ctx, aboard)
	await _look(ctx, _point(ctx, "ks_mast_cut"))
	if mc != null:
		await _all(ctx, [_walk(ctx, mc, _point(ctx, "ks_mast_cut") + Vector2(10, 8), 1.0)])
	# The look is an offset from the MC, who has just walked to the mast:
	# from here on the camera stays on him, and so on the party crossing.
	await _look_back(ctx)
	if ctx.has_method("cut_mast"):
		ctx.call("cut_mast")
	await _shake(ctx, 0.6, 5.0)
	_sparks(ctx, _point(ctx, "ks_mast_end"), 12)
	await _say(ctx, [["", "The MC's blow goes through the foot of the mast. It leans, cracks, and comes down across the Saddle onto the knoll in a burst of sparks."]])
	var crossing: Array[Tween] = []
	var path: Array[Vector2] = [_point(ctx, "ks_mast_cut"), _point(ctx, "ks_mast_end"), ramp]
	for k in 2:
		var who := mc if k == 0 else olgra
		if who != null:
			crossing.append(_walk_path(ctx, who, path, 1.0, 0.4 * k))
	await _all(ctx, crossing)
	for id: String in ["donat", "opto"]:
		var who := _actor(ctx, id)
		if who != null:
			crossing.append(_walk(ctx, who, ramp, 0.8, 0.0, false, true))
	await _all(ctx, crossing)
	for who: Node2D in [mc, olgra]:
		if who != null:
			who.visible = false
	await _say(ctx, [
		["Veki", "Ramp up. Hold on to something that isn't a child."],
		["Opto", "(At the window, looking down at the mountain.) Goodbye, school."],
	])
	_flash(ctx, Color(1.0, 0.6, 0.3, 0.25), 0.6)
	await _all(ctx, [_glide(ctx, ship, ship.global_position + Vector2(240, -320), 2.4)])
	if is_instance_valid(ship):
		ship.visible = false
	await _look_back(ctx)

## How Gregorio dies (user, 2026-12-12): he makes as if to make amends with
## Olgra and tries to kill her with the fireball rod; Malko kills him first.
## Gregorio dashes down to her and Malko dashes after him; when it is over
## Malko dashes back to the others, and Gregorio lies dead at Olgra's feet.
static func _gregorio_dies(ctx: Node, gregorio: Node2D, olgra: Node2D) -> void:
	var malko := _actor(ctx, "malko")
	var her: Vector2 = _at(olgra, ctx, "ks_olgra")
	await _say(ctx, [
		["Gregorio", "(He laughs, and the laugh turns into a cough.) Olgra. Yes. You always had a name; I only filed it under a number."],
		["Gregorio", "(He gets up, slowly.) No. Let me say it to your face."],
	])
	if gregorio != null:
		_dash_fx(gregorio)
		await _all(ctx, [_walk(ctx, gregorio, her + Vector2(20, -4), 0.25)])
	await _look(ctx, her)
	await _say(ctx, [
		["", "Gregorio goes down on one knee in front of her, an arm's length away."],
		["Gregorio", "I took you from your mother. I made you two hundred and six. I was wrong, and I am sorry."],
		["Gregorio", "(His hand goes into his coat.) Your file is still in my desk: your mother's name, your village. Here, I kept the page with your name on it. Take it, and we are even."],
	])
	var rod := _hold_up(ctx, gregorio, "fireball_rod.png", true)
	await _say(ctx, [["", "It is not a page. It is the fireball rod, and its end is already glowing, a hand's breadth from her face."]])
	var back := Vector2.ZERO
	if malko != null:
		back = malko.global_position
		_dash_fx(malko)
		await _all(ctx, [_walk(ctx, malko, _at(gregorio, ctx, "ks_olgra") + Vector2(16, 2), 0.2)])
	_flash(ctx, Color(1.0, 0.85, 0.7, 0.5), 0.4)
	_sparks(ctx, _at(gregorio, ctx, "ks_olgra") + Vector2(0, -14), 14)
	if is_instance_valid(rod):
		rod.queue_free()
	await _shake(ctx, 0.4, 3.0)
	await _say(ctx, [
		["", "Malko's spear goes in under the cracked breastplate. The rod goes off as Gregorio jerks, and the fireball bursts on the stones, wide of her."],
		["Gregorio", "(He looks down at the spear, then up at Malko.) You..."],
		["Malko", "You told me to write it well. (Quietly.) I'll write that you tried."],
	])
	if gregorio != null:
		var tween := ctx.create_tween()
		tween.set_parallel(true)
		tween.tween_property(gregorio, "rotation", PI / 2.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(gregorio, "modulate", Color(0.55, 0.5, 0.5), 0.6)
		await tween.finished
	await _say(ctx, [
		["", "Gregorio falls on his side and does not move again. The red seams of the armour go dark one by one."],
		["Olgra", "(She stares at him, then at Malko.) Malko..."],
		["Malko", "Later. (He pulls her back from the body.) The mountain isn't finished, and Bojko can't climb."],
	])
	if malko != null:
		_dash_fx(malko)
		await _all(ctx, [_walk(ctx, malko, back, 0.2)])

## The Needle made by low_point (or the ending), or null.
static func needle(ctx: Node) -> Node2D:
	return ctx.get_node_or_null(NEEDLE_NAME) as Node2D

# ---------- talking ----------

## Plays `pairs` ([speaker, text]) in the scene box and returns when it closes.
## The same as PhoenixWorld._scene, with the speakers marked from ctx.actor.
static func _say(ctx: Node, pairs: Array) -> void:
	if pairs.is_empty() or not _alive(ctx):
		return
	var lines := pairs.map(func(pair: Array) -> Dictionary:
		return {"speaker": String(pair[0]), "text": String(pair[1]), "focus": _focus(ctx, String(pair[0]))})
	var ui := ctx.get_tree().get_first_node_in_group("game_ui") as GameUI
	if ui == null:
		for line: Dictionary in lines:
			GameState.notify(String(line["text"]))
		return
	if not ctx.has_user_signal(SCENE_DONE):
		ctx.add_user_signal(SCENE_DONE)
	var done := Signal(ctx, SCENE_DONE)
	var holder: WeakRef = weakref(ctx)
	ui.play_scene(lines, func() -> void:
		var owner := holder.get_ref() as Node
		if owner != null:
			owner.emit_signal(SCENE_DONE))
	await done

static func _focus(ctx: Node, speaker: String) -> Node2D:
	if speaker == "Veki":
		return needle(ctx)
	if not ACTORS.has(speaker):
		return null
	return _actor(ctx, String(ACTORS[speaker]))

static func _kud_id(fighter: Variant) -> String:
	if fighter is String:
		return String(fighter).to_lower().replace("š", "s")
	if fighter is KudMalko:
		return "malko"
	if fighter is KudBojko:
		return "bojko"
	if fighter is KudStipki:
		return "stipki"
	if fighter is Node:
		var said := String((fighter as Node).name)
		if "kind" in fighter:
			said += " " + String(fighter.get("kind"))
		said = said.to_lower().replace("š", "s")
		for id: String in ["malko", "bojko", "stipki"]:
			if said.contains(id):
				return id
	return ""

# ---------- the people ----------

static func _alive(ctx: Node) -> bool:
	return is_instance_valid(ctx) and ctx.is_inside_tree()

static func _point(ctx: Node, id: String) -> Vector2:
	return ctx.call("point", id)

static func _actor(ctx: Node, id: String) -> Node2D:
	var who: Variant = ctx.call("actor", id)
	return who as Node2D if is_instance_valid(who) else null

static func _kids(ctx: Node) -> Array[Node2D]:
	var list: Array[Node2D] = []
	for kid: Variant in ctx.call("kids"):
		if is_instance_valid(kid) and kid is Node2D:
			list.append(kid as Node2D)
	return list

## Where `who` stands, or the point `fallback` when there is nobody.
static func _at(who: Node2D, ctx: Node, fallback: String) -> Vector2:
	return who.global_position if who != null else _point(ctx, fallback)

## A figure that is only in the scene (a soldier), drawn like StationStaff.
static func _figure(ctx: Node, id: String, art: String, at: Vector2) -> Node2D:
	var figure := Node2D.new()
	figure.name = id
	var sprite := Sprite2D.new()
	sprite.texture = load(art) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height() + 2)
	figure.add_child(sprite)
	ctx.add_child(figure)
	_place(figure, at)
	return figure

## Puts a figure at `at`, drawn in front of what is behind it (z by its feet).
static func _place(who: Node2D, at: Vector2) -> void:
	who.global_position = at
	if who.name.begins_with("Ks"):
		who.z_index = 100 + int(at.y)

## `who` walks to `to` over `seconds` after `delay`. `appear` fades a scene
## figure in as it starts; `vanish` hides `who` when it gets there (boarding).
static func _walk(ctx: Node, who: Node2D, to: Vector2, seconds: float, delay: float = 0.0, appear: bool = false, vanish: bool = false) -> Tween:
	return _walk_path(ctx, who, [to], seconds, delay, appear, vanish)

static func _walk_path(ctx: Node, who: Node2D, path: Array[Vector2], seconds: float, delay: float = 0.0, appear: bool = false, vanish: bool = false) -> Tween:
	var tween := ctx.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	if appear:
		tween.tween_property(who, "modulate:a", 1.0, 0.2)
	var from := who.global_position
	for to in path:
		var start := from
		tween.tween_method(func(t: float) -> void:
			if is_instance_valid(who):
				_place(who, start.lerp(to, t)), 0.0, 1.0, seconds)
		from = to
	if vanish:
		tween.tween_callback(func() -> void:
			if is_instance_valid(who):
				who.visible = false)
	return tween

## Gregorio on the Golden Boots: up in an arc and down at `to`.
static func _fly(ctx: Node, who: Node2D, to: Vector2, seconds: float) -> void:
	var start := who.global_position
	var tween := ctx.create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(who):
			who.global_position = start.lerp(to, t) + Vector2(0, -sin(t * PI) * 40.0), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await tween.finished

## Waits for every tween in `tweens` that is still running.
static func _all(ctx: Node, tweens: Array) -> void:
	for tween: Tween in tweens:
		if _alive(ctx) and tween != null and tween.is_valid() and tween.is_running():
			await tween.finished

static func _wait(ctx: Node, seconds: float) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	ctx.add_child(timer)
	timer.start(seconds)
	await timer.timeout
	timer.queue_free()

## The soldiers near the blasts are thrown and run back down the stair; the
## ones on the knoll fall back to the ladder and are gone. None of them is
## seen to die: they fade out on the way.
static func _scatter(ctx: Node, soldiers: Array[Node2D], stair: Vector2) -> void:
	for soldier in soldiers:
		if not is_instance_valid(soldier):
			continue
		var away := stair + Vector2(randf_range(-30, 30), 40)
		var tween := ctx.create_tween()
		tween.tween_interval(randf_range(0.0, 0.3))
		tween.set_parallel(true)
		var from := soldier.global_position
		tween.tween_method(func(t: float) -> void:
			if is_instance_valid(soldier):
				_place(soldier, from.lerp(away, t)), 0.0, 1.0, 1.2)
		tween.tween_property(soldier, "modulate:a", 0.0, 1.2)
		tween.chain().tween_callback(soldier.queue_free)

# ---------- the Pocket, the seal ----------

## Shows `art` in `who`'s hand, popping up out of the Pocket. `angry` keeps it
## twitching (the cat). Returns the sprite for _put_back.
static func _hold_up(ctx: Node, who: Node2D, art: String, angry: bool = false) -> Sprite2D:
	var item := Sprite2D.new()
	item.name = "KsPocketItem"
	item.texture = load(ART + art) as Texture2D
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.z_as_relative = false
	item.z_index = SKY_Z - 1
	var at: Vector2 = (who.global_position if who != null else _point(ctx, "ks_gregorio")) + HAND
	ctx.add_child(item)
	item.global_position = at
	item.scale = Vector2(0.2, 0.2)
	var tween := item.create_tween()
	tween.tween_property(item, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if angry:
		var twitch := item.create_tween().set_loops()
		twitch.tween_property(item, "global_position", at + Vector2(1.5, -1), 0.06)
		twitch.tween_property(item, "global_position", at + Vector2(-1.5, 0), 0.06)
		twitch.tween_property(item, "rotation", 0.08, 0.05)
		twitch.tween_property(item, "rotation", -0.08, 0.05)
	return item

## Puts an item back in the Pocket: it shrinks into his coat.
static func _put_back(ctx: Node, item: Sprite2D) -> void:
	if not is_instance_valid(item):
		return
	var tween := ctx.create_tween()
	tween.tween_property(item, "scale", Vector2(0.1, 0.1), 0.2).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(item.queue_free)
	await tween.finished

## Gregorio dashes down to Olgra in red and white, stamps the seal at her feet
## (OathSeal.stamp), and dashes back to where he was.
static func _stamp(ctx: Node, gregorio: Node2D, olgra: Node2D, seal_item: Sprite2D) -> void:
	var spot := _at(olgra, ctx, "ks_olgra")
	if gregorio == null:
		if is_instance_valid(seal_item):
			seal_item.queue_free()
		_hold_seal(ctx, olgra)
		return
	var home := gregorio.global_position
	_dash_fx(gregorio)
	if is_instance_valid(seal_item):
		seal_item.queue_free()
	var there := ctx.create_tween()
	there.tween_property(gregorio, "global_position", spot + Vector2(-14, -4), 0.25).set_trans(Tween.TRANS_EXPO)
	await there.finished
	_flash(ctx, Color(1.0, 0.95, 0.9, 0.5), 0.4)
	_sparks(ctx, spot, 16)
	_hold_seal(ctx, olgra)
	await _shake(ctx, 0.35, 4.0)
	_dash_fx(gregorio)
	var back := ctx.create_tween()
	back.tween_property(gregorio, "global_position", home, 0.25).set_trans(Tween.TRANS_EXPO)
	await back.finished

## Stamps the Oath Seal (scripts/actors/oath_seal.gd) at Olgra's feet, under
## ctx; it holds her where she stands until it is released. A seal that
## already holds her (stamped by the fighter) is left as it is.
static func _hold_seal(ctx: Node, olgra: Node2D) -> void:
	if olgra == null or OathSeal.holds(olgra):
		return
	OathSeal.stamp(ctx, olgra)

## Breaks every Oath Seal that holds Olgra, wherever it was stamped from.
static func _release_seal(ctx: Node, olgra: Node2D) -> void:
	if olgra == null or not _alive(ctx):
		return
	for node in ctx.get_tree().get_nodes_in_group("oath_seal"):
		var seal := node as OathSeal
		if seal != null and seal.holding() and seal.body == olgra:
			seal.release()

## A Breecian dash on `who`: the red and white glitch on its sprite.
static func _dash_fx(who: Node2D) -> void:
	var sprite: Sprite2D = null
	for child in who.get_children():
		if child is Sprite2D:
			sprite = child
			break
	if sprite != null:
		GlitchFx.phase(who, sprite, 0.4, GlitchFx.BREECIA)

## Red and white sparks thrown up from `at`.
static func _sparks(ctx: Node, at: Vector2, count: int) -> void:
	for k in count:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
		spark.color = GlitchFx.RED if k % 2 == 0 else GlitchFx.WHITE
		spark.color.a = 1.0
		spark.z_as_relative = false
		spark.z_index = SKY_Z - 2
		ctx.add_child(spark)
		spark.global_position = at
		var angle := randf_range(PI * 1.1, PI * 1.9)
		var to := at + Vector2(cos(angle), sin(angle)) * randf_range(10.0, 30.0)
		var tween := spark.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "global_position", to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "modulate:a", 0.0, 0.6)
		tween.chain().tween_callback(spark.queue_free)

# ---------- the sky: escorts, the Needle, bombs ----------

static func _sky_sprite(ctx: Node, id: String, art: String, at: Vector2, size: float = 1.0) -> Node2D:
	var holder := Node2D.new()
	holder.name = id
	holder.z_as_relative = false
	holder.z_index = SKY_Z
	var sprite := Sprite2D.new()
	sprite.texture = load(art) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(sprite)
	holder.scale = Vector2(size, size)
	ctx.add_child(holder)
	holder.global_position = at
	return holder

## The Needle, nose to the right, made once and kept as "KsNeedle".
static func _needle(ctx: Node, at: Vector2) -> Node2D:
	var ship := needle(ctx)
	if ship == null:
		ship = _sky_sprite(ctx, NEEDLE_NAME, NEEDLE_ART, at)
	ship.global_position = at
	ship.visible = true
	return ship

## Moves a ship to `to`, easing in and out.
static func _glide(ctx: Node, ship: Node2D, to: Vector2, seconds: float, delay: float = 0.0) -> Tween:
	var tween := ctx.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(ship, "global_position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween

## A shot-down escort tilts and sinks out of sight beyond the rim.
static func _sink(ctx: Node, ship: Node2D, to: Vector2) -> void:
	ship.modulate = Color(0.55, 0.5, 0.5)
	var tween := ctx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ship, "global_position", to, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(ship, "rotation", 0.5, 2.4)
	tween.tween_property(ship, "modulate:a", 0.0, 2.4)
	# The smoke belongs to the ship, so it stops when the ship is freed.
	var smoke := ship.create_tween().set_loops(8)
	smoke.tween_callback(func() -> void: _puff(ctx, ship.global_position + Vector2(20, -4)))
	smoke.tween_interval(0.3)

static func _puff(ctx: Node, at: Vector2) -> void:
	var puff := _sky_sprite(ctx, "KsSmoke", ART + "ks_blast.png", at, 0.5)
	puff.modulate = Color(0.35, 0.32, 0.34, 0.8)
	var tween := puff.create_tween()
	tween.set_parallel(true)
	tween.tween_property(puff, "scale", Vector2(1.1, 1.1), 1.0)
	tween.tween_property(puff, "global_position", at + Vector2(-6, -24), 1.0)
	tween.tween_property(puff, "modulate:a", 0.0, 1.0)
	tween.chain().tween_callback(puff.queue_free)

## A rope ladder hanging from `ship`'s hatch down to `foot`.
static func _ladder(ctx: Node, ship: Node2D, foot: Vector2) -> Sprite2D:
	var ladder := Sprite2D.new()
	ladder.name = "KsLadder"
	ladder.texture = load(ART + "ks_rope_ladder.png") as Texture2D
	ladder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ladder.centered = false
	ladder.z_as_relative = false
	ladder.z_index = SKY_Z - 3
	ctx.add_child(ladder)
	var top := ship.global_position + Vector2(4, 12)
	ladder.global_position = Vector2(foot.x - 4, top.y)
	var length := maxf(8.0, foot.y - top.y)
	ladder.scale = Vector2(1, 0.05)
	var tween := ladder.create_tween()
	tween.tween_property(ladder, "scale", Vector2(1, length / ladder.texture.get_height()), 0.6)
	return ladder

## A bomb falls from `from` to `to` and bursts there. Returns the tween that
## ends with the burst.
static func _bomb(ctx: Node, from: Vector2, to: Vector2) -> Tween:
	var bomb := _sky_sprite(ctx, "KsBomb", ART + "ks_bomb.png", from)
	var tween := ctx.create_tween()
	tween.tween_property(bomb, "global_position", to, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		if is_instance_valid(bomb):
			bomb.queue_free()
		if _alive(ctx):
			_blast(ctx, to)
			_shake_now(ctx, 0.3, 4.0))
	return tween

static func _blast(ctx: Node, at: Vector2) -> void:
	var blast := _sky_sprite(ctx, "KsBlast", ART + "ks_blast.png", at, 0.3)
	var tween := blast.create_tween()
	tween.set_parallel(true)
	tween.tween_property(blast, "scale", Vector2(1.6, 1.6), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(blast, "modulate:a", 0.0, 0.5).set_delay(0.15)
	tween.chain().tween_callback(blast.queue_free)

# ---------- the camera, the light ----------

static func _world(ctx: Node) -> Node:
	if not ("world" in ctx):
		return null
	var world: Variant = ctx.get("world")
	return world as Node if is_instance_valid(world) else null

static func _camera(ctx: Node) -> Camera2D:
	var world := _world(ctx)
	if world == null or not ("_camera" in world):
		return null
	var camera: Variant = world.get("_camera")
	return camera as Camera2D if is_instance_valid(camera) else null

## Eases the camera over to `at` (PhoenixWorld._look_to, which offsets the
## camera from the body it follows) and returns when it is there.
static func _look(ctx: Node, at: Vector2) -> void:
	var camera := _camera(ctx)
	var world := _world(ctx)
	if camera == null or not world.has_method("_look_to"):
		return
	var holder := camera.get_parent() as Node2D
	if holder == null:
		return
	world.call("_look_to", at - holder.global_position)
	await _wait(ctx, PhoenixWorld.LOOK_SECONDS)

static func _look_back(ctx: Node) -> void:
	var world := _world(ctx)
	if _camera(ctx) == null or not world.has_method("_look_to"):
		return
	world.call("_look_to", Vector2.ZERO)
	await _wait(ctx, PhoenixWorld.LOOK_SECONDS)

## Shakes the camera round where it is looking now, and puts it back there.
## (GameWorld.shake_camera always ends at offset zero, which would undo a _look.)
static func _shake(ctx: Node, seconds: float, strength: float) -> void:
	var tween := _shake_now(ctx, seconds, strength)
	if tween == null:
		await _wait(ctx, seconds)
	else:
		await tween.finished

## Starts the shake and returns its tween (null with no camera).
static func _shake_now(ctx: Node, seconds: float, strength: float) -> Tween:
	var camera := _camera(ctx)
	if camera == null:
		return null
	var base := camera.offset
	var tween := ctx.create_tween()
	for step in maxi(2, int(seconds / 0.05)):
		tween.tween_property(camera, "offset", base + Vector2(randf_range(-strength, strength), randf_range(-strength, strength)), 0.05)
	tween.tween_property(camera, "offset", base, 0.05)
	return tween

static func _flash(ctx: Node, color: Color, fade: float) -> void:
	var world := _world(ctx)
	if world != null and world.has_method("screen_flash"):
		world.call("screen_flash", color, fade)

## The glow of the lava in the throat and the Oath Ring: an additive orange
## light over the terrace round ks_throat that breathes slowly. It stays until
## the controller goes.
static func _lava_glow(ctx: Node) -> void:
	if ctx.get_node_or_null(GLOW_NAME) != null:
		return
	var throat: Vector2 = _point(ctx, "ks_throat")
	var radius := maxf(160.0, throat.distance_to(_point(ctx, "ks_pulpit")) * 1.1)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.45, 0.12, 0.55))
	gradient.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var glow := Sprite2D.new()
	glow.name = GLOW_NAME
	glow.texture = texture
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = material
	glow.z_as_relative = false
	glow.z_index = 99
	glow.scale = Vector2(radius * 2.0 / 128.0, radius * 1.3 / 128.0)
	glow.modulate.a = 0.0
	ctx.add_child(glow)
	glow.global_position = throat
	var rise := glow.create_tween()
	rise.tween_property(glow, "modulate:a", 1.0, 1.5)
	var breathe := glow.create_tween().set_loops()
	breathe.tween_interval(1.5)
	breathe.tween_property(glow, "modulate", Color(1.15, 1.0, 1.0, 0.8), 1.4).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(glow, "modulate", Color(1.0, 1.0, 1.0, 1.0), 1.4).set_trans(Tween.TRANS_SINE)
