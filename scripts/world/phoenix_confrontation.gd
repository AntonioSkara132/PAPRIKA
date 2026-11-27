class_name PhoenixConfrontation
extends Node

## Phoenix after Ledomat: the MC goes up to the council room to ask Gregorio
## about Opto and about the boy whose letters stopped (concept sheet:
## tools/create_phoenix_confrontation_concept.py). It is active once Ledomat has
## set "ledomat_captain_caught" and Veki has left in the Needle. Each step is a
## flag with PhoenixWorld.FLAG_PREFIX:
##  - "confronted": the MC walked into the council room and the talk is over.
##    Gregorio sits in his chair, Malko and Bojko stand on his right, Olgra and
##    Štipki on his left. He makes one last offer (work for Breecia and Opto is
##    safe), the MC refuses, and the four attack in a real fight. The fight
##    starts the moment this flag is saved.
##  - "kud_won": the MC's health would reach zero. It is held at 1 (so Main's
##    reload of the last save never runs), the four stop, and a short scene plays.
##  - "jailed": the MC wakes in the right-hand cell under the arena. The cell
##    door is shut (a runtime block on its door cells, and the cell_bars sprite).
##    Getting out is the next part and is not built yet.
## The MC cannot win: Gregorio stays in his chair and cannot be targeted, and the
## four KUD fighters (KudFighter) cannot be killed. Their health stops at 10% of
## the maximum (floor_share in GameData.ENEMIES) and they go on fighting, so the
## only way the fight ends is the MC's knockout. The MC can land blows, break
## War Pipes, knock Štipki off his perch and so on, and the fight tests that
## they matter.
##
## Saves and loads:
##  - before "confronted": nothing is saved in the room; walking in plays the scene.
##  - "confronted" but not "kud_won": the fight starts again from the start,
##    the MC at "upper_mc" with full health and the four at full health.
##  - "kud_won" but not "jailed": the knockout scene plays again, then the cell.
##  - "jailed": the MC is in the cell.

const ART := PhoenixWorld.ART
const ROOM := "palace_upper"
const CELL := "under_arena"
## The right-hand cell's door gap in room pixels (x0 = 98 plus 15 to 27, y 24 to 26).
const DOOR_ROOM := Rect2(113, 24, 12, 2)
const BARS_HEIGHT := 22.0
const BLOCK_ID := "phoenix_cell_door"
## World pixels in one pixel of a room as drawn.
const WORLD_PER_ROOM_PX := 2.0

var world: PhoenixWorld
var bojko: StationStaff
var stipki: StationStaff
var chair: Sprite2D
var bars: Sprite2D
var fighters: Array[KudFighter] = []
var _scene_on := false
var _fighting := false
var _knocked := false
var _blocked := false

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

func active() -> bool:
	return GameState.defeated_persistent_enemies.has("ledomat_captain_caught") and world.has_flag("veki_left")

func jailed() -> bool:
	return active() and world.has_flag("jailed")

func fighting() -> bool:
	return _fighting

## True while a defeat must not load the last save: from the fight until the cell.
func blocks_reload() -> bool:
	return _fighting or _knocked

## True while the stairs out of the council room are shut.
func stairs_shut() -> bool:
	return active() and not world.has_flag("jailed") and (_scene_on or _fighting or _knocked or world.has_flag("confronted"))

func status() -> String:
	if world.has_flag("jailed"):
		return world.escape.status()
	if world.has_flag("kud_won"):
		return "The KUD have beaten you in the council room."
	if world.has_flag("confronted"):
		return "The KUD are fighting you in the council room. You cannot win this one: stay alive as long as you can."
	return "Back from Ledomat. Opto is at the KinderYouth school and Veki is away in the Needle. Gregorio is waiting in the council room, at the top of the great hall's stairs."

# ---------- the people and things ----------

func _ready() -> void:
	bojko = _staff("Bojko", "bojko.png", "upper_bojko")
	stipki = _staff("Štipki", "stipki.png", "upper_stipki")
	chair = Sprite2D.new()
	chair.name = "CouncilChair"
	chair.texture = load(ART + "council_chair.png") as Texture2D
	chair.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chair.centered = false
	chair.position = world.marker("upper_gregorio") + Vector2(-chair.texture.get_width() * 0.5, -chair.texture.get_height() + 2.0)
	chair.z_index = 100 + int(world.marker("upper_gregorio").y) - 1
	chair.visible = false
	world.add_child(chair)
	bars = Sprite2D.new()
	bars.name = "CellBars"
	bars.texture = load(ART + "cell_bars.png") as Texture2D
	bars.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bars.centered = false
	var door := _door_world()
	bars.position = Vector2(door.position.x, door.end.y - BARS_HEIGHT)
	bars.z_index = 100 + int(door.end.y) + 2
	bars.visible = false
	world.add_child(bars)
	GameState.health_changed.connect(_on_health_changed)

func _staff(title: String, art: String, marker: String) -> StationStaff:
	var person := StationStaff.new()
	person.name = "Council_" + title
	person.configure("phoenix:kud_" + title.to_lower(), title, ART + art, world.marker(marker))
	person.service_requested.connect(func(_id: String, _title: String) -> void: talk_staff(title))
	world.actors_root.add_child(person)
	return person

func focus(speaker: String) -> Node2D:
	match speaker:
		"Bojko": return bojko if bojko.visible else null
		"Štipki": return stipki if stipki.visible else null
	return null

## The door gap of the right-hand cell, in world pixels.
func _door_world() -> Rect2:
	var origin: Vector2 = (world.area_rects[CELL] as Rect2).position
	return Rect2(origin + DOOR_ROOM.position * WORLD_PER_ROOM_PX, DOOR_ROOM.size * WORLD_PER_ROOM_PX)

## The cells that close the door: the gap, and one cell above and below it.
func door_cells() -> Array[Vector2i]:
	var door := _door_world()
	var tile := world.tiled_loader.tile_size
	var cells: Array[Vector2i] = []
	for y in range(floori(door.position.y / tile.y) - 1, ceili(door.end.y / tile.y) + 1):
		for x in range(floori(door.position.x / tile.x), ceili(door.end.x / tile.x)):
			cells.append(Vector2i(x, y))
	return cells

## Puts everyone where the story has them; PhoenixWorld._sync_story calls it
## after PhoenixOptoLeaves.sync.
func sync() -> void:
	var on := active()
	var council := on and not world.has_flag("kud_won") and not world.has_flag("jailed") and not _fighting
	chair.visible = on
	world._show(bojko, council)
	world._show(stipki, council)
	if council or _fighting or _knocked:
		_seat_the_council(council)
	var locked := on and world.has_flag("jailed") and not world.has_flag("cell_open")
	bars.visible = locked
	_set_blocked(locked)

## The council's places. While the fight or the knockout is on, those who fight are hidden
## (the fighters stand in their places) and Gregorio stays in his chair.
func _seat_the_council(council: bool) -> void:
	_place(world.gregorio, "upper_gregorio", true)
	_place(world.malko, "upper_malko", council)
	_place(world.guests["olgra"], "upper_olgra", council)
	_place(bojko, "upper_bojko", council)
	_place(stipki, "upper_stipki", council)

func _place(who: Node2D, at: String, shown: bool) -> void:
	world._show(who, shown)
	if shown:
		who.global_position = world.marker(at)
		who.z_index = 100 + int(who.global_position.y)

func _set_blocked(on: bool) -> void:
	if on and not _blocked:
		world.tiled_loader.add_runtime_group(BLOCK_ID, door_cells())
		_blocked = true
	elif not on and _blocked:
		world.tiled_loader.remove_runtime_group(BLOCK_ID)
		_blocked = false

## Plays the step a load lands in (see the header).
func resume() -> void:
	if not world.is_inside_tree():
		return
	var ui := world._ui()
	if world.has_flag("jailed") and active() and not (ui != null and ui.scene_playing()):
		if world.escape.pending():
			world.escape.resume.call_deferred()
		elif world.storm.active():
			world.storm.resume.call_deferred()
		else:
			cutaway.call_deferred()
	if not active() or (ui != null and ui.scene_playing()) or world.has_flag("jailed"):
		return
	_clear_fighters()
	_fighting = false
	_knocked = false
	if world.has_flag("kud_won"):
		_knocked = true
		knockout_scene()
	elif world.has_flag("confronted"):
		world.move_player(world._walkable(world.marker("upper_mc")))
		world._sync_story()
		GameState.notify("The fight starts again.")
		start_fight()

## Walking into the council room starts the talk.
func _physics_process(_delta: float) -> void:
	var ui := world._ui()
	var playing := ui != null and ui.scene_playing()
	# A load closes the scene on screen without running its end; the next frame starts it again.
	if _scene_on and not playing:
		_scene_on = false
	if not active() or world.player == null or _scene_on or _fighting or _knocked or world.has_flag("confronted") or playing:
		return
	if world.area() == ROOM:
		confront_scene()

func talk_staff(who: String) -> void:
	world._tell(who, "(%s says nothing, and does not look away from you.)" % who)

# ---------- the scene ----------

func confront_scene() -> void:
	_scene_on = true
	world.move_player(world._walkable(world.marker("upper_mc")))
	world._sync_story()
	world._scene(world._lines([
		["", "The council room. Gregorio sits at the head of the table in his high chair, a cup of tea at his hand. Malko and Bojko stand on his right, Olgra and Štipki on his left. Nobody has stood up."],
		["Gregorio", "There you are. Come in, the door is not locked. I thought you would come up the stairs sooner or later."],
		["MC", "Where is Opto?"],
		["Gregorio", "At the school, as I told you. Learning, and eating well."],
		["MC", "And the boy whose letters stopped? The youngest of the mother in the ghetto. Your people took him to the old KinderYouth school two years ago."],
		["Gregorio", "(He turns the cup a quarter turn.) A ghetto boy, a school, a letter that never came. You were up on the ridge the night the checkpoint closed, and the police saw you. Do not trouble to deny it. I would think less of you."],
		["Olgra", "(She does not look at you.) I was in the hall. The walls are thin here. I heard the rest of it through them: Ledomat, the Needle, the captain."],
		["MC", "Then you know what I am asking. Is Opto alive?"],
		["Gregorio", "Yes, and he will stay so. Here is my offer, and it is the only one. Work for Breecia, your hands and your Glitching under me, and Opto is safe. Say no, and I cannot tell you what a school does with a boy who has nobody to write to him."],
		["Malko", "Take it, lad. It is a good offer. I would take it."],
		["Bojko", "(He plants the butt of his lance on the carpet.) They will not."],
		["Štipki", "(He runs a thumb along his bowstring.) Nobody does, at first."],
		["MC", "No. Not for you, and not with Opto as the price."],
		["Gregorio", "A pity. (He sighs and lifts his cup.) Malko, Bojko, Štipki, Olgra. Alive, please. The carpet is new."],
		["Olgra", "(Her sword comes out slowly.) I am sorry. I really am."],
	]), func() -> void:
		_scene_on = false
		world.set_flag("confronted")
		world.capture_player_position()
		# No "Game saved." banner: it would cover the top of the room as the fight starts.
		GameState.save_game(false)
		start_fight())

# ---------- the fight ----------

## Starts the fight: the MC at full health, the four at full health.
func start_fight() -> void:
	_clear_fighters()
	KudFighter.reset_shared()
	GameState.restore_health()
	_fighting = true
	_knocked = false
	for who: Node2D in [world.malko, world.guests["olgra"], bojko, stipki]:
		world._show(who, false)
	_place(world.gregorio, "upper_gregorio", true)
	var root := world.actors_root
	for pair: Array in [["upper_malko", KudMalko], ["upper_bojko", KudBojko], ["upper_stipki", KudStipki], ["upper_olgra", KudOlgra]]:
		var fighter: KudFighter = (pair[1] as GDScript).call("create", world.marker(pair[0]))
		root.add_child(fighter)
		fighter.global_position = world.marker(pair[0])
		fighters.append(fighter)

func _clear_fighters() -> void:
	for fighter in fighters:
		if is_instance_valid(fighter):
			fighter.cancel_special()
			fighter.queue_free()
	fighters.clear()
	KudFighter.reset_shared()

## The MC's health must never reach zero in the fight: it is held at 1 and the
## knockout plays. (Player.take_damage would otherwise respawn them and Main
## would load the last save.)
func _on_health_changed(current: int, maximum: int) -> void:
	if not (_fighting or _knocked) or current > 0:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, maximum)
	if _fighting:
		knock_out.call_deferred()

func knock_out() -> void:
	if not _fighting:
		return
	_fighting = false
	_knocked = true
	for fighter in fighters:
		if is_instance_valid(fighter):
			fighter.freeze()
	GameState.health = 1
	world.set_flag("kud_won")
	world.capture_player_position()
	GameState.save_game(false)
	knockout_scene()

func knockout_scene() -> void:
	_scene_on = true
	world._scene(world._lines([
		["", "You go down on the new carpet. The room tilts. Boots, a sword at the throat, and a voice from the chair."],
		["Gregorio", "Enough. (He has not left his chair.) Take them under the arena. A cell, and a blanket. Gently, I said."],
		["", "The floor comes up, and then everything goes out."],
	]), func() -> void:
		_scene_on = false
		jail())

## The MC wakes in the cell: the flag is saved first, then the short scene plays.
func jail() -> void:
	_clear_fighters()
	_knocked = false
	_fighting = false
	world.set_flag("jailed")
	GameState.restore_health()
	world.move_player(world._walkable(world.marker("cell_mc")))
	world._sync_story()
	world.capture_player_position()
	GameState.save_game(false)
	world.screen_flash(Color.BLACK, 1.2)
	world._scene(world._lines([
		["", "Cold stone and iron. You wake on the floor of a cell under the arena, in the dark, with a blanket nobody asked for. The door is barred and the lock is on the outside."],
		["", "Above, the arena is quiet. Whatever comes next starts here."],
	]), cutaway)

## After the cell, the story cuts away to Veki, who has taken the Needle on a "test
## flight" to look for the boy from the ghetto. The scene ends by travelling to Skrapa.
## A save made in the cell, before the cut, plays it again from resume().
func cutaway() -> void:
	if not active() or GameState.defeated_persistent_enemies.has("skrapa_arrived"):
		return
	_scene_on = true
	world._scene([
		{"speaker": "", "text": "Far from Phoenix, the Needle is out on a test flight. That is what the flight log says."},
		{"speaker": "Veki", "text": "(To the engines.) Fuel is fine, trim is fine. Now the part I did not put in the log."},
		{"speaker": "", "text": "Her course is the old KinderYouth school, on a granite plateau above the sea. The Lenovijan mother's youngest son was sent there two years ago, and his letters stopped."},
	], func() -> void:
		_scene_on = false
		world.capture_player_position()
		GameState.save_game(false)
		world.story_travel_requested.emit("skrapa"))
