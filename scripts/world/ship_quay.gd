class_name ShipQuay
extends Node2D

## BugBeard's ship on the quay of Touch (TouchWorld, area "quay"), after everybody is out of the
## grain tunnels (GrainTunnels.OUT_FLAG):
##
## 1. The MC and Opto come up on the quay. BugBeard, on the roof with Donat, calls the deckhands
##    aboard by radio, and they start the ship (LocustShip.wake).
## 2. The fight: the MC's Ground Trap holds a foot, Opto's Hammer breaks its knee with several blows, three times. When
##    it is lost it starts again with the knees that are already broken.
## 3. The ship falls into the great silo. SHIP_FLAG. Its back is the way up to the roof.
##
## The knees are not saved: a save opens before the ship wakes, or beside the wreck.
## run_up() takes the MC and Opto up there, to the last battle (LastBattle).

const SHIP_FLAG := "touch_ship_down"
const OPTO_GETS_UP := 9.0
const RADIO_LINES := [
	["", "Something crackles on the roof. BugBeard has a radio. In his hand it looks like a biscuit."],
	["BugBeard", "(Into the radio.) Captain to the ship! Captain to the ship! Are you EATING down there?"],
	["Deckhand", "(Out of a horn on the ship's mast, with his mouth full.) No, captain."],
	["BugBeard", "They took my dinner out through the CELLAR! All of it! HAHAHA! Wake my girl up! And open the hatch, I want to see their faces!"],
	["Deckhand", "Waking her up, captain! (To somebody else.) Levers! LEVERS! Not that one!"],
]
const WAKE_LINES := [
	["The ship", "(Under the hull something ticks, coughs and catches. A green lamp goes on behind the glass. Then another. Six iron legs unfold, and it gets up.)"],
	["Opto", "Captain. The ship's standing up."],
	["You", "Look at the feelers. They turn when we move. It's listening."],
	["Opto", "Those knees would break. I've got the Hammer for it. But it won't leave a foot lying about for me."],
	["You", "When it stamps, I hold the foot down. You hit the knee."],
	["Opto", "Hold it, hit it. How many legs does a thing like that need?"],
	["You", "More than three."],
]
const LOST_LINES := [
	["Opto", "(He has pulled you behind the crates by the belt.) Breathe. It's a machine, Captain, it doesn't get tired. But it doesn't get its knees back, either."],
]
const WON_LINES := [
	["", "The ship jumps once more, on three legs. It goes up well. It comes down crooked, through the wall of the great silo, head first, and there it stays. The grain runs out round it, hissing."],
	["Deckhand", "(Three of them climb out of the hatch, white with flour, and count each other.) All here, captain! We'd like to stop now, captain!"],
	["BugBeard", "(Out of the horn, and also from the roof, without any horn.) My SHIP! ...Straight through the WALL! HAHAHA! Did you SEE that?"],
	["Opto", "Is he angry or happy?"],
	["You", "I don't think he knows. Look at her back. It goes all the way up."],
	["Opto", "Donat's up there. (He puts the Hammer on his shoulder.) After you, Captain."],
]
const RUN_LINES := [
	["", "You run. Over the tail, along the deck, past the mast, up the hot iron neck and into the dust. Above you somebody is laughing."],
]
## The camera looks from whoever the player is in towards the ship, by this share of the way and at
## most this far, so that both are in the picture.
const LOOK_SHARE := 0.65
const LOOK_MOST := Vector2(170, 124)
const START_HINT := "The red ring is where a foot comes down. F: Ground Trap on it, and step away."
const HELD_HINT := "The foot is held! 3 Opto, F Hammer, and keep hitting the knee until the yellow ring is gone."
const LIFTED_HINT := "The foot is gone before anything reaches it. Trap it as it comes DOWN, on the red ring."

var world: TouchWorld
## True while the party is here for this chapter.
var active := false
var ship: LocustShip
var knees := 0
var _voices: Dictionary = {}
var _pictures: Array[Node] = []
var _word: Label
var _lifted := 0
var _view := Vector2.INF

func setup(touch: TouchWorld) -> void:
	world = touch
	name = "ShipQuay"
	world._spot("ship_back", "Run up the ship's back", "quay_tail_at")
	world._present(world.spots["ship_back"], false, false)
	# People heard but not seen: the camera looks where the voice comes from.
	for voice: Array in [["BugBeard", at("silo_door") + Vector2(0, -250)], ["Deckhand", at("ship_1")], ["The ship", at("ship_1")]]:
		var node := Node2D.new()
		node.position = voice[1]
		add_child(node)
		_voices[voice[0]] = node

func _process(delta: float) -> void:
	var camera := world._camera
	if not active or camera == null or not is_instance_valid(ship):
		return
	var body := (camera.get_parent() as Node2D).global_position
	var way := (ship.position - body) * LOOK_SHARE
	var goal := body + way.clamp(-LOOK_MOST, LOOK_MOST) + Vector2(0, -24)
	if knees >= LocustShip.KNEES_TO_BREAK or world._scene_on and not world.fight.running():
		# In a scene and while it falls, the ship is over the text and under the task list.
		goal = ship.position + Vector2(0, 24)
	_view = goal if not _view.is_finite() else _view.lerp(goal, minf(1.0, delta * 5.0))
	camera.global_position = _view.round()

func at(id: String) -> Vector2:
	return world.marker("quay_%s_at" % id)

func speaker(who: String) -> Node2D:
	return _voices.get(who)

## True when the flags put the story here.
func due() -> bool:
	return world.with_opto() and world.has_flag(GrainTunnels.OUT_FLAG) and not world.has_flag(LastBattle.UP_FLAG)

func status() -> String:
	if world.has_flag(SHIP_FLAG):
		return "BugBeard's ship is down. Its back goes up to the roof of the great silo."
	if world.fight.fight == "ship" and knees >= LocustShip.KNEES_TO_BREAK:
		return "The third knee is broken. BugBeard's ship is coming down."
	if world.fight.fight == "ship":
		return "BugBeard's ship, knees broken: %d of %d. F Ground Trap on the red ring, then 3 Opto, F Hammer." % [knees, LocustShip.KNEES_TO_BREAK]
	return "The harbour quay. BugBeard's ship lies here."

## Puts the party on the quay. Call it while the screen is dark, or when a save opens.
func enter() -> void:
	clear()
	active = true
	world._use_area("quay")
	world.sync()
	world.sync_party()
	world.party.select(0)
	world.move_player(world._walkable(at("mc")))
	world.party_opto.global_position = world._walkable(at("opto"))
	world.party_opto.revive(world.party_opto.max_health)
	world.player.facing = Vector2.LEFT
	if world.has_flag(SHIP_FLAG):
		_put_ship([at("crash")], LocustShip.KNEES_TO_BREAK)
		ship.crash()
		_wreck()
	else:
		_put_ship(_places(), 0)
	world.refresh_camera()
	world._refresh_status()

## The scene, once enter() has set it up.
func play() -> void:
	world._save()
	if world.has_flag(SHIP_FLAG):
		return
	world._play(TouchWorld.QUAY_LINES + RADIO_LINES, func() -> void:
		ship.wake()
		world._play(WAKE_LINES, start))

func begin() -> void:
	enter()
	play()

func start() -> void:
	world.fight.begin("ship", world._walkable(at("mc")))
	world.fight.open = true
	world.party_opto.get_up_seconds = OPTO_GETS_UP
	_lifted = 0
	if ship.state != "stand" or ship.broken != knees or ship.position != ship.spots[0]:
		_put_ship(_places(), knees)
	ship.start()
	world._refresh_status()
	GameState.notify(START_HINT)

func _places() -> Array[Vector2]:
	return [at("ship_1"), at("ship_2"), at("ship_3")]

func _put_ship(places: Array[Vector2], broken: int) -> void:
	_drop_ship()
	ship = LocustShip.new()
	world.actors_root.add_child(ship)
	ship.setup(world, places, broken)
	ship.foot_held.connect(func() -> void: GameState.notify(HELD_HINT))
	ship.foot_lifted_away.connect(func() -> void:
		_lifted += 1
		if _lifted in [1, 4]:
			GameState.notify(LIFTED_HINT))
	ship.knee_broken.connect(_knee_broken)
	ship.crashed.connect(func() -> void: finish.call_deferred())

func _drop_ship() -> void:
	if is_instance_valid(ship):
		# Its cells in the walking grid have to be free before another ship takes the same ones.
		ship._set_solid(false)
		ship.queue_free()
	ship = null

func _knee_broken(count: int) -> void:
	knees = count
	world._refresh_status()
	if count >= LocustShip.KNEES_TO_BREAK:
		ship.jump(true, at("crash"))
		GameState.notify("The third knee breaks! It jumps, and it can't steer!")
	else:
		GameState.notify("The knee breaks! %d to go. It jumps: get out from under the shadow." % (LocustShip.KNEES_TO_BREAK - count))

## The MC is down. The knees stay broken.
func lost() -> void:
	if knees >= LocustShip.KNEES_TO_BREAK:
		finish()
		return
	world._play(LOST_LINES, func() -> void: world._cut(func() -> void:
		world.fight.end()
		_clear_effects()
		_put_ship(_places(), knees)
		world.move_player(world._walkable(at("mc"))), start))

## The ship lies in the silo.
func finish() -> void:
	if world.has_flag(SHIP_FLAG):
		return
	world.fight.end()
	_clear_effects()
	if is_instance_valid(_word):
		_word.queue_free()
	world.party_opto.get_up_seconds = 0.0
	if ship.state != "crashed":
		ship.position = at("crash")
		ship.crash()
	_wreck()
	world.set_flag(SHIP_FLAG)
	world._play(WON_LINES, func() -> void:
		GameState.restore_health()
		world._save()
		GameState.notify(status()))

## The hole in the silo, the grain that runs out, and the way up.
func _wreck() -> void:
	_picture("silo_hole", at("crash") + Vector2(-146, -50), 62)
	var heap := at("crash") + Vector2(-96, 92)
	_picture("grain_heap", heap, 100 + int(heap.y) - 10)
	world._present(world.spots["ship_back"], true, true)

func _picture(id: String, middle: Vector2, depth: int) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(TouchWorld.PROPS % id)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = middle
	sprite.z_index = depth
	world.actors_root.add_child(sprite)
	_pictures.append(sprite)

## The MC and Opto run along the wreck to the hole.
func run_up() -> void:
	world._scene_on = true
	var tail := ship.position + Vector2(146, 0).rotated(0.3)
	var head := ship.position + Vector2(-120, 0).rotated(0.3)
	var runners: Array[Node2D] = [world.player, world.party_opto]
	var tween := create_tween().set_parallel()
	for i in runners.size():
		var art: Sprite2D = runners[i]._sprite
		var ghost := art.duplicate() as Sprite2D
		world.actors_root.add_child(ghost)
		ghost.global_position = art.global_position
		ghost.z_as_relative = false
		ghost.z_index = 3140
		runners[i].visible = false
		var feet := art.global_position - runners[i].global_position
		var wait := i * 0.3
		tween.tween_property(ghost, "global_position", tail + feet, 0.5).set_delay(wait)
		tween.tween_property(ghost, "global_position", head + feet, 1.7).set_delay(wait + 0.5)
		tween.tween_property(ghost, "modulate:a", 0.0, 0.3).set_delay(wait + 2.0)
		tween.tween_callback(ghost.queue_free).set_delay(wait + 2.4)
	tween.chain().tween_callback(func() -> void:
		world._play(RUN_LINES, func() -> void: world._cut(func() -> void:
			for runner in runners:
				runner.visible = true
			world.set_flag(LastBattle.UP_FLAG)
			clear()
			world.top.enter(), world.top.play)))

## BugBeard over the radio, out of the horn on the ship's mast.
func shout(text: String) -> void:
	if is_instance_valid(_word):
		_word.queue_free()
	_word = Label.new()
	_word.text = "BugBeard, by radio: " + text
	_word.size = Vector2(220, 14)
	_word.position = ship.position + Vector2(-110, -74)
	_word.z_index = 3200
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.add_theme_font_size_override("font_size", 8)
	_word.add_theme_color_override("font_color", SokolEnemy.SHOUT_COLOR)
	_word.add_theme_color_override("font_outline_color", Color("1c1730"))
	_word.add_theme_constant_override("outline_size", 3)
	add_child(_word)
	var tween := _word.create_tween()
	tween.tween_property(_word, "position:y", _word.position.y - 10.0, 2.6)
	tween.parallel().tween_property(_word, "modulate:a", 0.0, 0.8).set_delay(1.8)
	tween.tween_callback(_word.queue_free)

func _clear_effects() -> void:
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP) + get_tree().get_nodes_in_group("ground_trap"):
		node.queue_free()

func clear() -> void:
	if active:
		_clear_effects()
		if world.with_opto():
			world.party_opto.get_up_seconds = 0.0
		if world._camera != null:
			world._camera.position = Vector2(0, -24)
	active = false
	_view = Vector2.INF
	knees = 0
	_drop_ship()
	for picture in _pictures:
		if is_instance_valid(picture):
			picture.queue_free()
	_pictures.clear()
	world._present(world.spots["ship_back"], false, false)
