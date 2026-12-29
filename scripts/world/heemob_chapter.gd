class_name HeemobChapter
extends Node2D

## HeeMob, headhunter and inventor, after her call for help (EscortFlight.CALL_FLAG). A child of
## DijkhavenWorld (`heemob`).
##
## 1. The rescue (RESCUED_FLAG): she really is in the wreck, coughing and grateful. She comes aboard
##    and offers to look at the engines.
## 2. MC talks to her (TALK_FLAG): she mends the engine and asks a lot. Donat doesn't trust her
##    (DONAT_FLAG).
## 3. Veki calls MC to the cockpit and touches the lining of her jacket, where Olgra's letter for
##    the Board is. HeeMob sees it. The lights go out, a song starts, and she jumps through the
##    window with the letter. Her own ship catches her (CatchView). It is bait: she wants the
##    Lastans, and without the letter Engineeria has no proof that Breecia is with them.
##    STOLEN_FLAG.
## 4. The ship battle (HeemobBattle), HOOKED_FLAG. Lost, it starts again.
## 5. The fight on her stage (area "stage", HeemobStage and HeemobBoss): MC and Donat. Opto stays on
##    the escort with Veki. BEATEN_FLAG.
## 6. Her ship is dead for real, and there she stays, with air and food. Back aboard: DONE_FLAG.
##
## Every step is saved; arrive() goes on from the last one.

const RESCUED_FLAG := "heemob_rescued"
const TALK_FLAG := "heemob_talk"
const DONAT_FLAG := "heemob_donat_doubts"
const STOLEN_FLAG := "heemob_letter_stolen"
const HOOKED_FLAG := "heemob_hooked"
const BEATEN_FLAG := "heemob_beaten"
const DONE_FLAG := "heemob_done"
const FIGHT := "heemob_stage"
const ART := "res://assets/art/dijkhaven/heemob/%s.png"
const HINT := "The record lights up with the music: yellow is a warning, red is a shock. It shocks her too."

const RESCUE_LINES := [
	["", "The escort lies down next to the wreck. Something on the other side of the ramp knocks: long, short, long, and a little drum roll."],
	["Donat", "(His hand is on his sword.) People who are running out of air don't do drum rolls."],
	["", "The ramp opens. Black smoke comes in, and out of the smoke comes a hat."],
	["HeeMob", "(She coughs, and holds on to the wall.) Air! Oh, it's lovely, this. Did you choose it yourselves?"],
	["You", "Are you hurt?"],
	["HeeMob", "Only my pride, and my left boot. (She shakes everybody's hand, twice.) HeeMob. Spare parts, repairs and inventions. You've just saved a genius. You must be so pleased."],
]
const RESCUE_OPTO := [["Opto", "We are! I'm Opto. What happened to your engine?"], ["HeeMob", "It invented something without me."]]
const RESCUE_END := [
	["Veki", "(From the helm.) Your ship's finished. I can see daylight through it. You can ride with us to the next harbour."],
	["HeeMob", "You're angels. All of you. Let me earn my seat: that left engine of yours is singing flat. I'll go and have a word with it."],
]
const TALK_LINES := [
	["HeeMob", "(She is lying under the left engine, tapping her foot. The engine taps back.) Hand me that spanner? The shiny one. They're all shiny. The shiniest."],
	["You", "You know Republic engines?"],
	["HeeMob", "I know everything with a beat in it. This poor thing goes one-two-four. Who can dance to that? (Bang.) There. One, two, three, four."],
	["", "The hum under the floor turns smooth for the first time since you stole the ship."],
	["You", "That's... really good. Thank you."],
	["HeeMob", "So! A Republic warship, and not one uniform. Did you buy it? Did you find it?"],
	["You", "Borrowed it."],
	["HeeMob", "I love a borrower. And where are you borrowing it to? Somewhere nice? Somebody waiting for you?"],
	["You", "You ask a lot of questions."],
	["HeeMob", "It's how you invent things. You ask, and you ask, and then somebody looks at their pocket. (She smiles and rolls out from under the engine.) That's when you stop."],
]
const DONAT_LINES := [
	["Donat", "Come here. Closer. I had a look in that wreck of hers while she was shaking hands."],
	["You", "And?"],
	["Donat", "Air for four more days. A sandwich. And the smoke comes out of a pot. She lit it herself."],
	["You", "Then why call for help?"],
	["Donat", "That's what I'd like to know. I've met thieves, and I've met people who are sorry for you. She looks at us like a menu."],
	["You", "She did mend the engine."],
	["Donat", "Aye. I hate it when they're good at things."],
]
const DONAT_AGAIN := [["Donat", "I'm watching her. She winked at me. Nobody winks at me."]]
const HEEMOB_AGAIN := [["HeeMob", "One, two, three, four. Hear that? You could waltz to it. No, you couldn't. That's three."]]
const OPTO_AGAIN := [["Opto", "She asked how my shield works, and then she guessed it! Before I'd finished! ...Is that bad?"]]
const CALLED_LINES := [
	["Veki", "(From the cockpit.) Everyone! Come and look at this before I decide something stupid."],
]
const COCKPIT_LINES := [
	["Veki", "Engineeria. Two days, if that engine keeps singing. And when we get there we go straight to the Board."],
	["Donat", "They'll throw us out. A captain with a price on his head, in a stolen ship."],
	["Veki", "They won't. (Her hand goes to her jacket, to the lining under the left arm, and pats it.) Not with this."],
	["", "Nobody sees HeeMob in the doorway. She is looking at the jacket."],
	["HeeMob", "Oh. So that's where."],
]
const DARK_LINES := [
	["", "Every light on the ship goes out."],
	["Donat", "Nobody move."],
	["", "Somewhere in the dark a needle drops on a record. A drum. A bass. One, two, three, four."],
]
const LIGHT_LINES := [
	["HeeMob", "Good evening! No, no, don't get up."],
	["Veki", "(She slaps her jacket. The lining is cut open, very neatly.) The letter. She's got Olgra's letter!"],
	["HeeMob", "From the lining! With you wearing it! I'd like everybody to remember that part. (She turns the envelope over.) \"For the Board of Engineeria.\" It feels important. It smells important."],
	["You", "Give it back."],
	["HeeMob", "Come and get it. (She tips her hat.) I'm in the big one."],
	["Veki", "What big one? There's nothing out th..."],
]
const JUMP_LINE := [["", "HeeMob bends her knees, turns once on her heel, and jumps backwards through the window."]]
const FOLLOW_LINES := [
	["", "The shutter slams down over the broken window. The lights come back on, one at a time."],
	["Veki", "She stole it off me. I was standing in it!"],
	["Donat", "She's waiting out there. Lights on, music on. She wants us to follow. It's not the letter she's after. It's us."],
	["You", "I know."],
	["Veki", "That letter is the only proof Engineeria gets that Breecia is with us. Without it we're four people with a story."],
	["You", "Then we follow. And we do it our way. Is that chain-shot gun loaded?"],
	["Donat", "(He is already smiling.) It is now."],
]
const AGAIN_BATTLE := [["Veki", "She let us get away. She wants us to try again! ...So we try again. Watch the spotlight: when it stops moving, be somewhere else."]]
const ACROSS_LINES := [
	["Veki", "The hook's holding. I have to stay on the helm, or we'll tear loose."],
	["You", "Donat, you're with me."],
]
const ACROSS_OPTO := [["Opto", "And me?"], ["You", "You stay with Veki. If this is a trap for all of us, it shouldn't catch all of us."], ["Opto", "...Aye. I'll keep the ramp open. And the bubble ready."]]
const STAGE_LINES := [
	["", "The top of her ship is a stage, and the stage is a record, as big as a house. It turns to meet you. The lamps go on, all at once."],
	["HeeMob", "And here they are! The Lastans! Only two? The poster said four. I'll have to give people half their money back."],
	["Donat", "Lady. The letter."],
	["HeeMob", "It's here. (She slides it under her hatband.) Do you know what they pay for you? I could build anything. I could build a second one of me."],
	["You", "Last chance. Give it back and we'll go."],
	["HeeMob", "Oh, you're sweet. Watch the floor, darling. I built it myself. (She lifts one finger, and points it at the record.) And... needle down!"],
]
const LOST_LINES := [
	["", "The music stops. Somebody carries you back to the edge of the stage, not very gently."],
	["HeeMob", "No, no, no. You can't be done, that was only the first verse! Up! From the top!"],
	["Donat", "(He gives you a hand.) She'd rather show off than sell us. Good. Let her."],
]
const HALF_WORDS := "Faster! From the top!"
const BEATEN_LINES := [
	["HeeMob", "(She slides, wobbles, and sits down on the label.) Wait. Wait! I had one more verse..."],
	["", "The song goes slow and deep, like a record when somebody pulls out the plug. Deep under the stage something heavy coughs."],
	["", "Lamp by lamp the stage goes dark. Behind it both engines let out a long breath of smoke."],
	["HeeMob", "That's not me. I didn't do that. That's my real engine. That's really my engine!"],
	["", "You walk over and pull the letter out of her hatband. The seal isn't broken."],
	["You", "Thank you."],
	["HeeMob", "(She gets up, straightens her jacket, and throws one arm in the air.) You haven't seen the last of..."],
	["", "Her hat falls off."],
	["HeeMob", "...me."],
]
const AIR_LINES := [["Veki", "(On your radio.) I can see her tanks from here. A month of air, and a full kitchen. She'll be fine. She'll be bored."]]
const AIR_OPTO := [["", "A toolbox sails across from the escort and lands on the record with a clang."], ["Opto", "(On your radio.) You're an inventor! Invent something!"]]
const RADIO_LINES := [
	["", "In the quiet her own radio crackles. A man's voice, bored, reading from a list."],
	["Radio", "...to all headhunters. BugBeard has landed on the next planet out. He's asking for the Lastans, by name. He's asking everyone. Stay away from the harbour. What's left of it."],
	["", "Donat doesn't move. HeeMob picks up her hat, but she doesn't put it on."],
	["HeeMob", "Oh. Him."],
	["You", "You know him?"],
	["HeeMob", "I'd have been the nice way to get caught, darling. That's all."],
	["Donat", "Come on, Captain. (He says it very quietly.) Let's go."],
]
const HOME_LINES := [
	["You", "Here. (You give Veki the letter.) The seal's whole."],
	["Veki", "I'm sewing it in this time. To me, if I have to."],
]
const HOME_OPTO := [["Opto", "I watched the whole thing through the ramp! The floor! She built a floor that plays music and bites! ...I mean, it's terrible."]]
const HOME_END := [
	["", "The radio crackles. A woman's voice, thin and out of breath."],
	["HeeMob", "Hello? Hello! Anybody? My engine's gone, and I'm all alone out here..."],
	["", "Donat reaches over and switches it off."],
	["Donat", "...This time it's even true."],
	["Veki", "And BugBeard?"],
	["Donat", "He's ahead of us. (He looks at his hands.) He was always going to be."],
]

var world: DijkhavenWorld
var stage: HeemobStage
var boss: HeemobBoss
## HeeMob outside the fight, and her wreck next to the escort.
var her: Node2D
var wreck: Sprite2D
var dark: ColorRect
var catch_view: CatchView
var _stars: EscortFlight.Stars
var _busy := false
var _song := false
var _shutter: ColorRect
var _tries := 0
var _dying: Tween
## The tween of the scene that is running (walks, the lights, the jump).
var _act: Tween
var _spawned := 0

func setup(owner_world: DijkhavenWorld) -> void:
	world = owner_world
	name = "Heemob"
	stage = HeemobStage.new()
	world.add_child(stage)
	stage.setup(world)
	_stars = EscortFlight.Stars.new()
	_stars.position = world.marker("stage_rect_origin")
	_stars.z_index = -15
	world.add_child(_stars)
	wreck = Sprite2D.new()
	wreck.texture = load(ART % "wreck")
	wreck.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wreck.centered = false
	wreck.position = world.marker("escort_ramp_at") + Vector2(-123, 14)
	wreck.z_index = -10
	world.add_child(wreck)
	her = world.escape._figure(ART % "heemob", _at("escort_engines_at"))
	world._spot("escort_heemob", "Talk to HeeMob", "escort_engines_at")
	_shutter = ColorRect.new()
	_shutter.color = Color("5a6072")
	_shutter.position = world.marker("escort_rect_origin") + Vector2(532, 146)
	_shutter.size = Vector2(10, 78)
	_shutter.z_index = 30
	world.add_child(_shutter)
	dark = ColorRect.new()
	dark.position = world.marker("escort_rect_origin") - Vector2(320, 180)
	dark.size = Vector2(1280, 720)
	dark.z_index = 4000          # over everybody: figures are at 100 + y
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform vec2 light = vec2(0.0);
uniform float radius = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	float d = length((at - light) * vec2(1.0, 1.35));
	float lit = 1.0 - smoothstep(radius - 1.5, radius, d);
	COLOR = mix(vec4(0.02, 0.015, 0.05, 0.94), vec4(1.0, 0.95, 0.75, 0.10), lit);
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	dark.material = material
	world.add_child(dark)
	sync()

func has(id: String) -> bool:
	return world.has_flag(id)

func _at(id: String) -> Vector2:
	return world.marker(id)

func on_stage() -> bool:
	return world.area == "stage"

## True while this chapter runs: from the call to the end of the scene after the fight.
func running() -> bool:
	return has(EscortFlight.CALL_FLAG) and not has(DONE_FLAG)

func _heard() -> bool:
	return has(TALK_FLAG) and has(DONAT_FLAG)

## HeeMob's song: in the dark, in the battle and on her stage until her ship dies.
func plays_song() -> bool:
	return _song or (running() and has(STOLEN_FLAG) and not has(BEATEN_FLAG))

func status_text() -> String:
	if dark.visible:
		return "HeeMob has Olgra's letter!" if _shows_letter() else "The lights are out."
	if has(DONE_FLAG):
		return "Olgra's letter is back. BugBeard is on the next planet, asking for the Lastans. Tell Veki at the helm when you're ready to land."
	if has(BEATEN_FLAG):
		return "Olgra's letter is back."
	if has(HOOKED_FLAG):
		return "HeeMob's stage. Get Olgra's letter back."
	if has(STOLEN_FLAG):
		return "HeeMob has Olgra's letter. After her ship!"
	if has(RESCUED_FLAG):
		if not has(TALK_FLAG):
			return "HeeMob is aboard. She's looking at the engines at the back; talk to her."
		if has(DONAT_FLAG):
			return "Veki is calling from the cockpit."
		return "HeeMob is aboard. Donat wants a word about her."
	return "HeeMob's ship is damaged, she says. You are flying over to help her."

func _step(flag: String) -> void:
	world.set_flag(flag)
	sync()
	world._save()
	GameState.notify(status_text())

# ---------- who is where ----------

func reset() -> void:
	_busy = false
	_song = false
	_tries = 0
	if _act != null:
		_act.kill()
	(her.get_child(0) as Sprite2D).rotation = 0.0
	_hold_letter(false)
	stage.power = 0.0 if has(BEATEN_FLAG) else 1.0
	stage.stop()
	if is_instance_valid(catch_view):
		catch_view.queue_free()
	sync()

func sync() -> void:
	var aboard := world.flight != null and world.flight.aboard()
	var guest := aboard and has(RESCUED_FLAG) and not has(STOLEN_FLAG)
	her.visible = guest
	_look("heemob")
	_put(her, _at("escort_engines_at"))
	world.spots["escort_heemob"].visible = guest
	wreck.visible = guest and not _heard()
	if aboard and wreck.visible:
		world.flight.stars.set_process(false)
	_shutter.visible = aboard and has(STOLEN_FLAG)
	dark.visible = false
	stage.visible = on_stage()
	_stars.visible = on_stage()
	_stars.set_process(on_stage() and not has(BEATEN_FLAG))
	# Nobody stops to talk on the stage.
	if not on_stage():
		world.party_donat.add_to_group("interactable")
		return
	if world.party_donat.is_in_group("interactable"):
		world.party_donat.remove_from_group("interactable")
	var opto := world.party_opto
	opto.visible = false
	opto.process_mode = Node.PROCESS_MODE_DISABLED
	opto.collision_layer = 0
	world.party.set_playable(opto, false)
	world.party.set_takes_orders(opto, false)
	world.party_donat.process_mode = Node.PROCESS_MODE_INHERIT
	world.party_donat.visible = true
	world.party.set_playable(world.party_donat, true)
	world.party.set_takes_orders(world.party_donat, true)

## Opto stays on the escort (DijkhavenJobs._companions).
func sits_out(body: Node) -> bool:
	return on_stage() and body == world.party_opto

func _put(figure: Node2D, at: Vector2) -> void:
	figure.position = at
	figure.z_index = 100 + int(at.y)

func _look(picture: String) -> void:
	var sprite := her.get_child(0) as Sprite2D
	sprite.texture = load(ART % picture)
	sprite.position.y = -sprite.texture.get_height() * 0.5 + 2.0

## The next step from the saved flags: on a load, and after each part.
func arrive() -> void:
	if not running() or _busy or world._scene_on:
		return
	if not has(RESCUED_FLAG):
		_rescue()
	elif not has(STOLEN_FLAG):
		if _heard():
			_theft()
	elif not has(HOOKED_FLAG):
		_battle()
	elif not has(BEATEN_FLAG):
		_to_stage()
	else:
		_home()

# ---------- 1. the rescue ----------

func _rescue() -> void:
	_busy = true
	world.brig._cut(func() -> void:
		var ramp := _at("escort_ramp_at")
		wreck.visible = true
		world.flight.stars.set_process(false)
		_stand(world.player, ramp + Vector2(-26, -26))
		_stand(world.party_donat, ramp + Vector2(30, -22))
		if world.flight.with_opto():
			_stand(world.party_opto, ramp + Vector2(4, -42))
		world.refresh_camera(), func() -> void:
			var lines: Array = RESCUE_LINES.duplicate(true)
			lines[2].append(func() -> void:
				_put(her, _at("escort_ramp_at") + Vector2(2, -4))
				her.visible = true
				_puff(her.position))
			lines.append_array(RESCUE_OPTO if world.flight.with_opto() else [])
			world._play(lines + RESCUE_END, _to_engines))

func _stand(body: CharacterBody2D, at: Vector2) -> void:
	var spot := world._walkable(at)
	if body is RaidSoldier:
		(body as RaidSoldier).place(spot)
		(body as RaidSoldier).hold_at(spot, "hold")
	body.global_position = spot
	body.velocity = Vector2.ZERO

func _to_engines() -> void:
	world._scene_on = true
	_act = her.create_tween()
	var tween := _act
	tween.tween_property(her, "position", _at("escort_engines_at"), 1.6)
	tween.tween_callback(func() -> void:
		_busy = false
		world._scene_on = false
		world.flight._take_places()
		_step(RESCUED_FLAG))

## Smoke at `at`, rising.
func _puff(at: Vector2) -> void:
	for i in 9:
		var puff := Polygon2D.new()
		var points := PackedVector2Array()
		for k in 10:
			points.append(Vector2.from_angle(TAU * k / 10.0) * (5.0 + i % 3 * 2.0))
		puff.polygon = points
		puff.color = Color(0.2, 0.18, 0.24, 0.75)
		puff.position = at + Vector2((i * 7) % 27 - 13, -(i * 5) % 24)
		puff.z_index = 4000
		world.add_child(puff)
		var tween := puff.create_tween()
		tween.tween_property(puff, "position:y", puff.position.y - 34.0, 1.8)
		tween.parallel().tween_property(puff, "modulate:a", 0.0, 1.8)
		tween.tween_callback(puff.queue_free)

# ---------- 2. aboard ----------

## True when the talk was this chapter's to answer.
func companion_talk(id: String) -> bool:
	if on_stage():
		return true
	if not world.flight.aboard() or not has(RESCUED_FLAG):
		return false
	if _busy or world._scene_on:
		return true
	if has(DONE_FLAG):
		world._play([["Donat", "He'll be in the harbour. He likes harbours. Everything you want to burn is in one place."]] if id == "donat"
			else [["Opto", "A floor that bites. I could make a floor. Couldn't I?"]])
	elif has(STOLEN_FLAG):
		arrive()
	elif id == "donat" and not has(DONAT_FLAG):
		world._play(DONAT_LINES, _talked.bind(DONAT_FLAG))
	else:
		world._play(DONAT_AGAIN if id == "donat" else OPTO_AGAIN)
	return true

func use_spot(id: String) -> bool:
	if id == "escort_heemob":
		if not has(TALK_FLAG):
			world._play(TALK_LINES, _talked.bind(TALK_FLAG))
		else:
			world._play(HEEMOB_AGAIN)
		return true
	if id == "escort_veki" and has(RESCUED_FLAG):
		if has(DONE_FLAG):
			world._play([["Veki", "(She is sewing with one hand and flying with the other.) That yellow one, off the nose. That's where he is. Do we go down?"]], Callable(), [
				{"label": "\"Take us down.\"", "action": func() -> void: _land.call_deferred()},
				{"label": "\"Not yet.\""}])
		elif has(STOLEN_FLAG):
			arrive()
		else:
			world._play([["Veki", "Whatever she's doing back there, it's working. The needle's stopped shaking. I don't know if I like that."]])
		return true
	return false

## On to Touch (TouchWorld).
func _land() -> void:
	world.set_flag(TouchWorld.JOURNEY_FLAG)
	world.touch_requested.emit()

func _talked(flag: String) -> void:
	if (flag == TALK_FLAG and has(DONAT_FLAG)) or (flag == DONAT_FLAG and has(TALK_FLAG)):
		world.set_flag(flag)
		world._save()
		_theft.call_deferred()
	else:
		_step(flag)

# ---------- 3. the letter ----------

func _theft() -> void:
	_busy = true
	world._play(CALLED_LINES, func() -> void:
		world.brig._cut(func() -> void:
			wreck.visible = false
			world.flight.stars.set_process(true)
			world.spots["escort_heemob"].visible = false
			var helm := _at("escort_helm_at")
			_stand(world.player, helm + Vector2(-26, 0))
			_stand(world.party_donat, helm + Vector2(-34, -22))
			if world.flight.with_opto():
				_stand(world.party_opto, helm + Vector2(-34, 18))
			_put(her, helm + Vector2(-72, -4))
			world.refresh_camera(), func() -> void:
				world._play(COCKPIT_LINES + DARK_LINES.map(_with_dark), _needle)))

## The lights go with the first of DARK_LINES, and the song starts with the last.
func _with_dark(line: Array) -> Array:
	if line == DARK_LINES[0]:
		return line + [_lights_out]
	return line + [func() -> void: _song = true] if line == DARK_LINES[-1] else line

func _lights_out() -> void:
	dark.visible = true
	_light(0.0)
	_look("heemob_pose")
	_put(her, _at("escort_helm_at") + Vector2(16, -26))
	her.z_index = 3990          # up on the console, in front of everything
	world._refresh_status()
	GameAudio.play("click")

func _light(radius: float) -> void:
	var material := dark.material as ShaderMaterial
	material.set_shader_parameter("light", her.position + Vector2(0, -16) - dark.position)
	material.set_shader_parameter("radius", radius)

func _needle() -> void:
	world._scene_on = true
	_act = world.create_tween()
	var tween := _act
	tween.tween_interval(0.9)
	tween.tween_method(_light, 0.0, 40.0, 0.12)
	tween.tween_interval(0.4)
	tween.tween_callback(func() -> void:
		_hold_letter(true)
		world._refresh_status()
		world._play(LIGHT_LINES + JUMP_LINE, _jump))

func _shows_letter() -> bool:
	var paper := her.get_node_or_null("Letter") as Sprite2D
	return paper != null and paper.visible

func _hold_letter(on: bool) -> void:
	var paper := her.get_node_or_null("Letter") as Sprite2D
	if paper == null and on:
		paper = Sprite2D.new()
		paper.name = "Letter"
		paper.texture = load(ART % "letter")
		paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		paper.position = Vector2(9, -33)
		her.add_child(paper)
	if paper != null:
		paper.visible = on

func _jump() -> void:
	world._scene_on = true
	var from := her.position
	_act = world.create_tween()
	var tween := _act
	tween.tween_method(func(t: float) -> void:
		her.position = from + Vector2(74.0 * t, -26.0 * sin(PI * minf(1.0, t * 1.1)) + 8.0 * t)
		(her.get_child(0) as Sprite2D).rotation = 1.5 * t
		_light(40.0)
		if t > 0.35 and not _shutter.visible:
			_shutter.visible = true
			_glass(_shutter.position + _shutter.size / 2.0), 0.0, 1.0, 0.55)
	tween.tween_callback(func() -> void:
		her.visible = false
		(her.get_child(0) as Sprite2D).rotation = 0.0
		_hold_letter(false)
		_light(0.0)
		GameAudio.play("hull"))
	tween.tween_interval(0.5)
	tween.tween_callback(_catch)

func _glass(at: Vector2) -> void:
	GameAudio.play("blast")
	for i in 22:
		var bit := ColorRect.new()
		bit.color = Color("bfe8f0") if i % 3 else Color.WHITE
		bit.size = Vector2(3, 2) if i % 2 else Vector2(2, 4)
		bit.position = at + Vector2(0, (i * 17) % 70 - 35)
		bit.rotation = i
		bit.z_index = 4001
		world.add_child(bit)
		var tween := bit.create_tween()
		tween.tween_property(bit, "position", bit.position + Vector2(30 + (i * 13) % 60, (i * 29) % 80 - 40), 0.7)
		tween.parallel().tween_property(bit, "modulate:a", 0.0, 0.7)
		tween.tween_callback(bit.queue_free)

func _catch() -> void:
	world._ensure_battle_layer()
	catch_view = CatchView.new()
	world._battle_layer.add_child(catch_view)
	catch_view.finished.connect(func() -> void:
		dark.visible = false
		world._play(FOLLOW_LINES, func() -> void:
			_busy = false
			_step(STOLEN_FLAG)
			_song = false
			_battle.call_deferred()))

# ---------- 4. the ship battle ----------

func _battle() -> void:
	_busy = true
	if _tries > 0:
		world._play(AGAIN_BATTLE, _open_battle)
	else:
		_open_battle()

func _open_battle() -> void:
	_tries += 1
	world._scene_on = true
	var crew: Array = ["You", "Veki", "Donat"] + (["Opto"] if world.flight.with_opto() else [])
	world.open_ship_battle("heemob_ship", HeemobBattle.LINES, crew, func(result: String) -> void:
		world._scene_on = false
		_busy = false
		if result != "boarded":
			_battle.call_deferred()
			return
		_tries = 0
		var lines: Array = ACROSS_LINES + (ACROSS_OPTO if world.flight.with_opto() else [])
		world._play(lines, func() -> void:
			_step(HOOKED_FLAG)
			_to_stage()), "stolen_escort", HeemobBattle.new())

# ---------- 5. the stage ----------

func _to_stage() -> void:
	if on_stage():
		_start_fight(_tries == 0)
		return
	_busy = true
	world.brig._cut(func() -> void:
		world.enter("stage", "stage_entry_at")
		world._save(), func() -> void:
			_busy = false
			_start_fight(true))

func _start_fight(first: bool) -> void:
	_busy = true
	_tries += 1
	stage.power = 1.0
	her.visible = false
	var jobs := world.jobs
	jobs._begin_fight(FIGHT, _at("stage_entry_at"))
	_stand(world.party_donat, _at("stage_party_at"))
	world.party_donat.set_order("attack")
	_spawned += 1
	boss = HeemobBoss.new()
	boss.configure("heemob_boss", ART % "heemob", _at("stage_heemob_at"), "story_heemob_%d" % _spawned)
	boss.stage = stage
	boss.beaten.connect(_beaten, CONNECT_DEFERRED)
	boss.halved.connect(func() -> void:
		stage.fast = true
		boss.shout(HALF_WORDS))
	jobs._add_foe(boss)
	jobs.foes.append(boss)
	jobs._hold_fight(true)
	world._refresh_status()
	world._play(STAGE_LINES if first else LOST_LINES, func() -> void:
		_busy = false
		stage.start(boss)
		jobs._hold_fight(false)
		GameState.notify(HINT))

## DijkhavenJobs, when the player goes down: the fight again from its start.
func fight_lost() -> void:
	stage.stop()
	world.jobs._end_fight()
	GameState.restore_health()
	_start_fight(false)

func _beaten() -> void:
	_busy = true
	var jobs := world.jobs
	jobs._fight_ending = true
	stage.stop()
	_sit_down()
	var lines: Array = BEATEN_LINES.duplicate(true)
	lines[1].append(_wind_down)
	lines[2].append(func() -> void:
		_dying = stage.create_tween()
		_dying.tween_property(stage, "power", 0.0, 2.4)
		GameAudio.play("blast"))
	lines[6].append(func() -> void: _look("heemob_pose"))
	lines[7].append(_drop_hat)
	lines.append_array(AIR_LINES + (AIR_OPTO if world.flight.with_opto() else []))
	lines.append_array(RADIO_LINES)
	world._play(lines, func() -> void:
		_dying.kill()
		stage.power = 0.0
		_busy = false
		_step(BEATEN_FLAG)
		_home())

## The fight ends before the scene: her figure takes the boss's place, and nobody lies on the floor.
func _sit_down() -> void:
	var at := boss.global_position
	world.jobs._end_fight()
	boss = null
	world.party_donat.hold_at(world.party_donat.global_position, "hold")
	_look("heemob")
	_put(her, at)
	her.visible = true
	her.create_tween().tween_property(her, "position", stage.position + HeemobStage.CENTRE, 0.6)

func _wind_down() -> void:
	var main := get_tree().get_first_node_in_group("main_game")
	if main != null and is_instance_valid(main.get("music")):
		var music: AudioStreamPlayer = main.get("music")
		music.create_tween().tween_property(music, "pitch_scale", 0.25, 3.0)
		music.create_tween().tween_property(music, "volume_linear", 0.0, 3.6)

func _drop_hat() -> void:
	_look("heemob_bare")
	var hat := Sprite2D.new()
	hat.name = "FallenHat"
	hat.texture = load(ART % "hat")
	hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hat.position = her.position + Vector2(0, -32)
	hat.z_index = her.z_index + 1
	world.actors_root.add_child(hat)
	var tween := hat.create_tween()
	tween.tween_property(hat, "position", her.position + Vector2(17, -3), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(hat, "rotation", 0.3, 0.5)

# ---------- 6. home ----------

func _home() -> void:
	_busy = true
	var scene := func() -> void:
		var lines: Array = HOME_LINES + (HOME_OPTO if world.flight.with_opto() else []) + HOME_END
		world._play(lines, func() -> void:
			_busy = false
			_step(DONE_FLAG))
	world.brig._cut(func() -> void:
		var hat := world.actors_root.get_node_or_null("FallenHat")
		if hat != null:
			hat.queue_free()
		world.enter("escort", "escort_veki_talk_at")
		var helm := _at("escort_helm_at")
		_stand(world.party_donat, helm + Vector2(-34, -22))
		if world.flight.with_opto():
			_stand(world.party_opto, helm + Vector2(-34, 18))
		world._save(), scene)

## Who speaks for a name; null: the world's own answer.
func speaker(who: String) -> Node2D:
	if on_stage():
		match who:
			"HeeMob": return boss if is_instance_valid(boss) and not boss.is_queued_for_deletion() else her
			"Veki", "Opto", "Radio": return world.player
		return null
	if who == "HeeMob" and world.flight.aboard():
		return her if her.visible else world.player
	return null

# ---------- the catch ----------

## Space outside the window: HeeMob falls backwards, her ship comes up under her, and she lands on
## its stage and waves the letter. LENGTH seconds; space or E ends it sooner.
class CatchView extends Control:
	signal finished
	const LENGTH := 6.6
	const LAND := 3.2
	var time := 0.0
	var _escort: Texture2D = load("res://assets/art/ship_battle/kizaru_escort.png")
	var _ship: Texture2D = load("res://assets/art/ship_battle/heemob_ship.png")
	var _figure: Texture2D = load("res://assets/art/dijkhaven/heemob/heemob_pose.png")
	var _paper: Texture2D = load("res://assets/art/dijkhaven/heemob/letter.png")

	func _ready() -> void:
		add_to_group("ui_modal")
		size = Vector2(640, 360)
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		var before := time
		time += delta
		if before < LAND and time >= LAND:
			GameAudio.play("hit")
		queue_redraw()
		if time >= LENGTH:
			_close()

	func _input(event: InputEvent) -> void:
		if (event is InputEventKey or event is InputEventAction) and event.is_pressed() and not event.is_echo():
			get_viewport().set_input_as_handled()
			if time > 0.6 and (event.is_action("attack") or event.is_action("interact")):
				_close()

	func _close() -> void:
		set_process(false)
		set_process_input(false)
		finished.emit()
		queue_free()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0b0a1c"))
		for i in 90:
			var depth := 1 + i % 3
			draw_rect(Rect2(Vector2(fposmod(i * 197 % 640 - time * 14.0 * depth, 640.0), i * 389 % 360).round(), Vector2(depth, 1)), Color(0.86, 0.88, 1.0, 0.25 + 0.2 * depth))
		draw_set_transform(Vector2(210, 74 + 2.0 * sin(time * 1.5)), 0.0, Vector2.ONE * 3.0)
		draw_texture(_escort, -_escort.get_size() / 2.0)
		# Her ship, dark until the lamps go on.
		var rise := ease(clampf((time - 0.9) / 2.1, 0.0, 1.0), 0.35)
		var ship := Vector2(372, lerpf(520.0, 236.0, rise))
		var lamps := clampf((time - 2.4) / 0.5, 0.0, 1.0)
		draw_set_transform(ship, 0.0, Vector2.ONE * 4.0)
		draw_texture(_ship, -_ship.get_size() / 2.0, Color(0.35, 0.33, 0.5).lerp(Color.WHITE, lamps))
		draw_set_transform(Vector2.ZERO)
		if lamps > 0.0:
			for k in 24:
				var on := (k + int(time * 4.0)) % 3 == 0
				var colour: Color = [Color("6fe0f0"), Color("ff6fb0"), Color("f5c34c")][k % 3]
				draw_circle(ship + Vector2.from_angle(TAU * k / 24.0) * Vector2(62, 46), 2.5, Color(colour, lamps * (1.0 if on else 0.3)))
		# HeeMob, turning over backwards, very pleased.
		var fall := clampf(time / LAND, 0.0, 1.0)
		var at := Vector2(290, 74).lerp(ship + Vector2(-6, 0), fall) + Vector2(0, -60.0 * sin(PI * fall))
		if time >= LAND - 0.5:
			var beam := clampf((time - LAND + 0.5) * 3.0, 0.0, 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(at.x - 8, 0), Vector2(at.x + 8, 0), at + Vector2(38, 4), at + Vector2(-38, 4)]), Color(1.0, 0.95, 0.75, 0.16 * beam))
			_oval(at + Vector2(0, 4), Vector2(38, 14), Color(1.0, 0.95, 0.75, 0.25 * beam))
		draw_set_transform(at, -TAU * 2.0 * (1.0 - fall), Vector2.ONE * lerpf(1.0, 1.5, fall))
		draw_texture(_figure, Vector2(-12, -34 if fall >= 1.0 else -18))
		if fall >= 1.0:
			draw_texture(_paper, Vector2(5 + 3.0 * sin(time * 9.0), -39))
		draw_set_transform(Vector2.ZERO)
		var font := get_theme_default_font()
		if time > LAND + 0.7:
			draw_rect(Rect2(120, 322, 400, 26), Color("1c1730", 0.9))
			draw_rect(Rect2(120, 322, 400, 26), Color("6fe0f0"), false, 1.0)
			draw_string(font, Vector2(120, 339), "HEEMOB: Well? Aren't you coming?", HORIZONTAL_ALIGNMENT_CENTER, 400, 12, Color("6fe0f0"))

	func _oval(at: Vector2, half: Vector2, colour: Color) -> void:
		var points := PackedVector2Array()
		for k in 28:
			points.append(at + Vector2.from_angle(TAU * k / 28.0) * half)
		draw_colored_polygon(points, colour)
