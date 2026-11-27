extends Node

## Skrapa (SkrapaWorld): the cutaway from the cell under the arena, arriving as Veki in the fog
## at the empty school, the palisade round all of it, the gate guard's talk, being seen and
## walked back to the gate, sneaking in through the gate, the DORM key in the hall, the RECORDS
## key in the dormitory, the letters and the closing order in the records room, the guards'
## talk, the alarm, the chase to the Needle, the take-off, the look spots, and a save and a
## load at each step.
## Run with an isolated XDG_DATA_HOME, and --fixed-fps 60.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")

var game: Node
var world: SkrapaWorld
var ui: GameUI
var checks := 0
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		check(false, "the Skrapa test requires an isolated save directory")
		finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await frames(2)
	ui = game.game_ui
	await cutaway_from_the_cell()
	if world == null:
		finish()
		return
	await arrival_at_the_empty_school()
	await the_palisade()
	await the_gate_talk()
	await being_seen()
	await sneaking_into_the_hall()
	await the_dormitory()
	await into_the_records_room()
	await the_finds()
	await the_look_spots()
	await the_chase()
	await take_off()
	await the_words()
	finish()

# ---------- the cutaway ----------

func cutaway_from_the_cell() -> void:
	Confrontation.set_story_flags()
	game._on_story_travel_requested("phoenix")
	await frames(4)
	var phoenix := game.world as PhoenixWorld
	check(phoenix != null and GameState.current_planet == "phoenix", "the test starts on Phoenix, back from Ledomat")
	if phoenix == null:
		return
	check(not GameState.planet_positions.is_empty() and GameState.planet_positions.has("skrapa"), "Skrapa is a place the story can travel to")
	# The confrontation's end: the knockout wakes the MC in the cell.
	phoenix.confrontation.jail()
	await frames(4)
	check(phoenix.has_flag("jailed") and phoenix.area() == "under_arena", "the MC wakes in the cell under the arena")
	check(ui.scene_playing() and texts().contains("barred"), "the waking scene plays first")
	end_scene()
	await frames(2)
	check(ui.scene_playing() and texts().contains("test flight") and texts().contains("Needle"), "then the story cuts away to Veki's test flight")
	check(texts().contains("Lenovijan mother") and texts().contains("letters stopped"), "and says whose boy she is looking for")
	check(game.world == phoenix, "the cut away waits for the player to read it")
	# A save made in the cell, before the cut, plays the cut again after a load.
	drop_scene()
	check(GameState.save_game(false) and game._load_saved_game(), "save and load in the cell")
	await frames(6)
	check(game.world == phoenix and ui.scene_playing() and texts().contains("test flight"), "the load in the cell plays the cutaway again")
	check(phoenix.has_flag("jailed") and phoenix.area() == "under_arena", "and the MC is still in the cell behind it")
	end_scene()
	await frames(6)
	world = game.world as SkrapaWorld
	check(world != null and GameState.current_planet == "skrapa", "the cutaway ends on Skrapa")
	check(saved_planet() == "skrapa", "and Skrapa is saved on arrival")
	check(not world.has_flag("arrived"), "the arrival is not yet recorded")

# ---------- arriving ----------

func arrival_at_the_empty_school() -> void:
	check(world.controlled_actor() == world.veki, "the player is in Veki's body")
	check(not world.player.visible and world.player.collision_layer == 0, "the MC's body is hidden")
	check(not world.party.select(0), "1 does not leave Veki's body")
	check(world.own_body_line() == "PLAYING AS VEKI", "the HUD says so")
	check(not world.veki.fights, "Veki does not fight on Skrapa")
	check(world.veki.global_position.distance_to(world.marker("arrival")) < 30.0, "Veki lands by the Needle")
	await frames(3)
	check(ui.scene_playing() and texts().contains("Skrapa") and texts().contains("fog") and texts().contains("palisade"), "the arrival scene: fog, lit windows, a palisade")
	check(world.fog.land > 0.8, "thick fog lies over the school at the landing patch (%.2f)" % world.fog.land)
	end_scene()
	check(world.has_flag("arrived") and saved_flag("skrapa_arrived"), "arrival recorded and saved")
	check(world.guards.size() == 4 and world.guards.all(func(g: SkrapaWorld.SkrapaGuard) -> bool: return g.visible), "four guards stand at the school")
	var names := []
	for node in world.actors_root.get_children():
		names.append(String(node.name).to_lower())
	check(not names.any(func(n: String) -> bool: return n.contains("zora") or n.contains("kid_")), "no teacher and no children")
	check(world.needle.visible and world.fog.bands.size() > 0, "the Needle is on the pad and fog drifts on the sea")
	check(world.area() == "plateau", "Veki starts on the plateau, outside the palisade")
	check(world.story_status_text().contains("gate"), "the status says to go to the gate")
	check(world.guards.all(func(g: SkrapaWorld.SkrapaGuard) -> bool: return not g.cone.visible), "no cones are lit before the talk")
	for id in ["gate", "gate_back", "hall_door", "records_door", "dorm_door", "tower_door", "shed_door", "needle", "records_out", "dorm_out", "hall_out", "shed_out"]:
		check(world.markers.has(id), "marker " + id)
		check(not world.tiled_loader.get_walk_path(world.marker("arrival"), world.marker(id)).is_empty(), "walk path to " + id)
	for room: Array in [["records_in", ["letters", "files", "look_ledger"]], ["dorm_in", ["dorm_cots", "dorm_wall", "dorm_quiet", "dorm_luka", "look_struggle", "records_key"]],
			["hall_in", ["look_slogans", "look_portrait", "look_lesson", "dorm_key"]], ["shed_in", ["look_racks", "look_targets", "look_drill"]]]:
		for id: String in room[1]:
			check(world.markers.has(id), "marker " + id)
			check(not world.tiled_loader.get_walk_path(world.marker(String(room[0])), world.marker(id)).is_empty(), "walk path from %s to %s" % [room[0], id])
	# The fog thins on the way up to the gate.
	var half := world.marker("arrival").lerp(world.marker("gate"), 0.6)
	world.veki.place(half)
	var thick_at_patch := world.fog.land
	for i in 120:
		await get_tree().physics_frame
	check(world.fog.land < thick_at_patch - 0.2, "the fog thins as Veki walks up the path (%.2f)" % world.fog.land)
	world.veki.place(world.marker("arrival"))
	await save_and_load("after the arrival")
	check(world.has_flag("arrived") and not ui.scene_playing(), "a load after the arrival comes back without a scene")
	check(world.fog.land > 0.8, "and the fog is thick again at the patch")

# ---------- the palisade ----------

func the_palisade() -> void:
	# The palisade runs round the whole school: every 4 px along it is blocked, except the gate.
	var r := SkrapaWorld.COMPOUND_RECT
	var holes := []
	var x := r.position.x + 4.0
	while x < r.end.x - 4.0:
		for y in [r.position.y - 4.0, r.end.y - 4.0]:
			if world.tiled_loader.is_walkable_position(Vector2(x, y)):
				holes.append(Vector2(x, y))
		x += 4.0
	var y := r.position.y - 4.0
	while y < r.end.y:
		if world.tiled_loader.is_walkable_position(Vector2(r.position.x + 4.0, y)):
			holes.append(Vector2(r.position.x + 4.0, y))
		if (y < 420.0 or y > 468.0) and world.tiled_loader.is_walkable_position(Vector2(r.end.x - 4.0, y)):
			holes.append(Vector2(r.end.x - 4.0, y))
		y += 4.0
	check(holes.is_empty(), "the palisade has no gap but the gate %s" % [holes.slice(0, 4)])
	check(world.tiled_loader.is_walkable_position(Vector2(r.end.x - 4.0, 444.0)), "the gate is open")
	# Every way in crosses the palisade at the gate.
	for id in ["hall_door", "dorm_door", "records_door", "tower_door", "shed_door"]:
		var path := world.tiled_loader.get_walk_path(world.marker("arrival"), world.marker(id))
		var crossing := Vector2.INF
		for i in range(1, path.size()):
			if not r.has_point(path[i - 1]) and r.has_point(path[i]):
				crossing = path[i]
		check(crossing.is_finite() and crossing.x > r.end.x - 20.0 and crossing.y > 412.0 and crossing.y < 476.0, "the way to %s goes in through the gate (%s)" % [id, crossing])
	# Nothing that tells the story is outside the palisade: every story look is in a room, or inside it.
	for id: String in SkrapaWorld.LOOKS:
		if id in ["look_cliff", "look_sea"]:
			continue
		var at := world.marker(id)
		var in_room := SkrapaWorld.ROOM_RECTS.values().any(func(rect: Rect2) -> bool: return rect.has_point(at))
		check(in_room or r.has_point(at), "look %s is inside the school, not outside the palisade" % id)
	var outdoor := 0
	for id: String in SkrapaWorld.LOOKS:
		if r.has_point(world.marker(id)):
			outdoor += 1
	check(outdoor <= 1, "at most one story look is in the yard, the rest are in rooms (%d)" % outdoor)

# ---------- the talk at the gate ----------

func the_gate_talk() -> void:
	check(await walk_to(world.marker("gate")), "Veki walks up the path to the gate")
	await frames(3)
	var said := texts()
	check(ui.scene_playing() and said.contains("closed school") and said.contains("no pupils here any more") and said.contains("not your business") and said.contains("fly on"), "the gate guard is polite: the school is closed, no pupils, none of her business, fly on")
	check(not said.contains("Moved") and not said.contains("moved"), "he does not say they were moved")
	check(said.contains("Where are the children?") and said.contains("A lot of lamps"), "and Veki answers in her own dry voice")
	check(world.fog.land < 0.2, "the fog has thinned at the gate")
	check(not world.has_flag("told"), "the talk is recorded when it ends")
	end_scene()
	check(world.has_flag("told") and saved_flag("skrapa_told"), "told recorded and saved")
	await frames(2)
	check(world.fog.land == 0.0, "and the fog is gone")
	check(world.sneaking() and world.guards.all(func(g: SkrapaWorld.SkrapaGuard) -> bool: return g.cone.visible), "the guards' cones are lit")
	check(world.story_status_text().contains("Slip through the gate"), "the status says to slip in through the gate")
	world.talk_to_ivo()
	check(texts().contains("fly on"), "Guard Ivo says it again when asked")
	end_scene()
	await save_and_load("after the talk")
	check(world.has_flag("told") and world.sneaking() and not ui.scene_playing(), "a load after the talk keeps the cones lit and plays nothing")

# ---------- being seen ----------

func set_phase(id: String, seconds: float) -> void:
	world.guard(id)._clock = seconds
	world.guard(id).facing = world.guard(id).facing_at(seconds)

func being_seen() -> void:
	var hall_guard := world.guard("hall_guard")
	var health_before := world.veki.health
	# He looks east from clock 2.7 to 5.1. Veki stands 50 px east of him, in plain view.
	set_phase("hall_guard", 2.8)
	world._grace = 0.0
	world.veki.place(hall_guard.global_position + Vector2(50, 0))
	check(world.guard_sees(hall_guard, world.veki.global_position + Vector2(0, -6)), "the guard sees her 50 px in front of him")
	check(not world.guard_sees(hall_guard, hall_guard.global_position + Vector2(-50, -6)), "and not 50 px behind him")
	check(not world.guard_sees(hall_guard, hall_guard.global_position + Vector2(130, -6)), "and not beyond his reach")
	var caught_before := world.times_caught
	var waited := 0
	while not ui.scene_playing() and waited < 90:
		await get_tree().physics_frame
		waited += 1
	check(ui.scene_playing() and texts().contains("walk you back to the gate") and world.times_caught == caught_before + 1, "after about 0.6 s in view she is caught, politely")
	check(waited >= 30 and waited <= 60, "it takes %d frames, about 0.6 s" % waited)
	check(world.veki.health == health_before, "no damage")
	end_scene()
	await frames(2)
	check(world.veki.global_position.distance_to(world.marker("gate_back")) < 24.0, "she is walked back outside the gate")
	check(not SkrapaWorld.COMPOUND_RECT.has_point(world.veki.global_position), "outside the palisade")
	check(world.has_flag("told") and not world.has_flag("alarm") and world.sneaking(), "nothing is lost, and she may try again")
	# Outside the palisade nobody stops her, even in plain view: Ivo looks out at her through the gate.
	world._grace = 0.0
	world.veki.place(world.marker("gate") + Vector2(10, 0))
	var ivo := world.guard("ivo")
	ivo.facing = (world.veki.global_position - ivo.eye()).normalized()
	check(world.guard_sees(ivo, world.veki.global_position + Vector2(0, -6)) and world.seen_by() == "", "outside the gate she is in Ivo's sight but not trespassing")
	world.veki.place(world.marker("gate_back"))
	await save_and_load("after being walked back")

# ---------- sneaking ----------

## Walks the way a player would: a point at a time, at Veki's own speed.
func run_to(destination: Vector2) -> bool:
	return await walk_to(destination, null, 100.0)

## Waits until guard `id` faces `direction`.
func wait_for_look(id: String, direction: Vector2) -> bool:
	for i in 600:
		if absf(world.guard(id).facing.angle_to(direction)) < 0.05:
			return true
		await get_tree().physics_frame
	return false

func sneaking_into_the_hall() -> void:
	world._grace = 0.0
	var caught_before := world.times_caught
	# Through the gate while Ivo watches the Needle, west across the yard.
	check(await wait_for_look("ivo", Vector2.RIGHT), "Ivo turns to watch the Needle")
	set_phase("ivo", 0.0)
	set_phase("dorm_guard", 2.7)
	check(await run_to(Vector2(560, 456)), "Veki slips through the gate behind Ivo's back and into the yard")
	check(world.times_caught == caught_before and not ui.scene_playing(), "she is not seen")
	check(world.area() == "yard" and world.location_title().contains("PALISADE"), "she is inside the palisade")
	check(world.talks_heard.has("east"), "near the dormitory guard and Ivo she hears them talk")
	var heard := ""
	for i in 700:
		for g in world.guards:
			var bark := g.get_node("Bark") as Label
			if bark.visible and not heard.contains(bark.text):
				heard += bark.text + "\n"
		await get_tree().physics_frame
		if world._talk_queue.is_empty():
			break
	check(heard.contains("children are home") and heard.contains("Not back here"), "the guards say the children are home on Phoenix and not coming back")
	check(await run_to(Vector2(400, 456)), "along the yard to below the hall")
	check(world.times_caught == caught_before and not ui.scene_playing(), "still not seen")
	# Wait for him to turn west, not for the end of a look west already under way.
	await wait_for_look("hall_guard", Vector2.RIGHT)
	check(await wait_for_look("hall_guard", Vector2.LEFT), "the hall guard turns to look west")
	check(await run_to(world.marker("hall_door")), "she goes to the hall's main door behind him")
	check(world.times_caught == caught_before and not ui.scene_playing(), "still not seen at the door")
	world.use_spot("records_door")
	check(texts().contains("locked"), "the RECORDS door is locked")
	drop_scene()
	world.use_spot("dorm_door")
	check(texts().contains("padlock") and not world.area() == "dorm", "the dormitory is padlocked")
	drop_scene()
	world.veki.place(world.marker("hall_door"))
	world.use_spot("hall_door")
	await frames(3)
	check(world.area() == "hall" and world.location_title().contains("ASSEMBLY HALL"), "she is in the hall's assembly room")
	check(world.veki.global_position.distance_to(world.marker("hall_in")) < 30.0, "by the door")
	var room: Rect2 = SkrapaWorld.ROOM_RECTS["hall"]
	check(world._camera.limit_top >= int(room.position.y - 400.0) and world._camera.limit_bottom <= int(room.end.y + 400.0), "the camera stays on the room")
	check(world.keys["dorm_key"].visible, "the DORM key hangs on its hook")
	await save_and_load("in the hall")
	check(world.area() == "hall", "a load in the hall comes back in the room")
	check(await walk_to(world.marker("dorm_key")), "Veki walks to the key board")
	world.use_spot("dorm_key")
	check(texts().contains("DORM") and texts().contains("NIGHT WARDEN") and texts().contains("RECORDS KEY"), "the key board: the DORM key, and the roster says the night warden keeps the RECORDS key")
	end_scene()
	check(world.has_flag("dorm_key") and saved_flag("skrapa_dorm_key") and not world.keys["dorm_key"].visible, "dorm_key recorded and saved, and the key is off its hook")
	check(world.story_status_text().contains("DORM key"), "the status says she has the DORM key")
	world.use_spot("hall_in")
	await frames(3)
	check(world.area() == "yard" and world.veki.global_position.distance_to(world.marker("hall_out")) < 24.0, "out of the main door")
	check(world.seen_by() == "", "coming out she has a moment before anyone sees her")

func the_dormitory() -> void:
	world._grace = 0.0
	var caught_before := world.times_caught
	set_phase("hall_guard", 0.0)
	set_phase("dorm_guard", 2.7)
	check(await run_to(Vector2(356, 456)), "down from the hall door into the yard")
	check(await run_to(Vector2(520, 456)), "east along the yard")
	await wait_for_look("dorm_guard", Vector2.LEFT)
	check(await wait_for_look("dorm_guard", Vector2.DOWN), "the dormitory guard looks south")
	check(await run_to(world.marker("dorm_door")), "to the dormitory door behind his shoulder")
	check(world.times_caught == caught_before and not ui.scene_playing(), "not seen")
	world.use_spot("dorm_door")
	await frames(3)
	check(world.area() == "dorm" and world.location_title().contains("DORMITORY"), "the DORM key opens the dormitory")
	check(world.veki.global_position.distance_to(world.marker("dorm_in")) < 30.0, "by the door")
	check(world.keys["records_key"].visible, "the RECORDS key lies on the night warden's stool")
	await save_and_load("in the dormitory")
	check(world.area() == "dorm", "a load in the dormitory comes back in the room")
	check(await walk_to(world.marker("records_key")), "Veki walks to the stool")
	world.use_spot("records_key")
	check(texts().contains("RECORDS"), "the RECORDS key on the stool")
	end_scene()
	check(world.has_flag("records_key") and saved_flag("skrapa_records_key") and not world.keys["records_key"].visible, "records_key recorded and saved, and off the stool")
	check(world.story_status_text().contains("RECORDS key"), "the status says she has the RECORDS key")
	world.use_spot("dorm_in")
	await frames(3)
	check(world.area() == "yard", "out of the dormitory")

func into_the_records_room() -> void:
	world._grace = 0.0
	var caught_before := world.times_caught
	set_phase("hall_guard", 0.0)
	set_phase("dorm_guard", 2.7)
	check(await run_to(world.marker("records_door")), "along the front to the records door")
	check(world.times_caught == caught_before and not ui.scene_playing(), "not seen")
	world.use_spot("records_door")
	await frames(3)
	check(world.area() == "records" and world.location_title().contains("RECORDS"), "the RECORDS key opens the records room")
	check(world.letters_pile.visible, "the letters lie on the desk")

# ---------- the finds ----------

func the_finds() -> void:
	check(await walk_to(world.marker("letters")), "Veki walks to the desk")
	await save_and_load("in the records room")
	world._grace = 999.0
	check(world.area() == "records" and world.letters_pile.visible, "a load in the records room comes back in the room")
	world.use_spot("look_ledger")
	check(texts().contains("PUNISHMENTS") and texts().contains("SPOKE LENOVIJAN") and texts().contains("LUKA"), "the punishment ledger lists children's offences, Luka's among them")
	end_scene()
	check(not GameState.inventory.has("ky_letters") and not GameState.inventory.has("ky_transfer_list"), "nothing in the pack yet")
	world.use_spot("letters")
	check(texts().contains("HELD") and texts().contains("nobody posted") and texts().contains("ghetto") and texts().contains("LUKA"), "the letters are stamped HELD and never posted; Luka's is among them")
	check(not world.has_flag("letters_taken"), "taken when the scene ends")
	end_scene()
	check(world.has_flag("letters_taken") and saved_flag("skrapa_letters_taken"), "letters_taken recorded and saved")
	check(int(GameState.inventory.get("ky_letters", 0)) == 1 and not world.letters_pile.visible, "the letters are in the pack and off the desk")
	check(GameData.item("ky_letters").get("kind") == "key" and String(GameData.item("ky_letters").get("read", "")).contains("LUKA"), "a key item the pack can read, with Luka's letter")
	check(ItemIcons.ICON_PATHS.has("ky_letters") and ResourceLoader.exists(String(ItemIcons.ICON_PATHS["ky_letters"])), "with an icon")
	check(not world.has_flag("alarm") and not ui.scene_playing(), "no alarm with only the letters")
	check(world.story_status_text().contains("cabinets"), "the status sends her to the cabinets")
	await save_and_load("with the letters")
	world._grace = 999.0
	check(int(GameState.inventory.get("ky_letters", 0)) == 1 and not world.letters_pile.visible and world.area() == "records", "a load keeps the letters in the pack and off the desk")
	check(await walk_to(world.marker("files")), "Veki walks to the cabinets")
	world.use_spot("files")
	var said := texts()
	check(said.contains("CLOSED") and said.contains("taken from it by raiders") and said.contains("returned to Phoenix") and said.contains("under the volcano") and said.contains("Opto") and said.contains("LUKA"), "the closing order: taken by raiders, returned to Phoenix, sent to the school under the volcano where Opto is, Luka among them")
	check(not said.contains("Transferred") and not said.contains("moved to"), "it does not say they were moved from here")
	check(not world.has_flag("list_taken"), "taken when the scene ends")
	end_scene()
	check(world.has_flag("list_taken") and saved_flag("skrapa_list_taken"), "list_taken recorded and saved")
	check(int(GameState.inventory.get("ky_transfer_list", 0)) == 1, "the closing order is in the pack as ky_transfer_list")
	check(GameData.item("ky_transfer_list").get("kind") == "key" and String(GameData.item("ky_transfer_list").get("read", "")).contains("raiders"), "a key item the pack can read")
	check(ItemIcons.ICON_PATHS.has("ky_transfer_list") and ResourceLoader.exists(String(ItemIcons.ICON_PATHS["ky_transfer_list"])), "with an icon")
	await frames(3)
	check(ui.scene_playing() and texts().contains("bell") and texts().contains("records room"), "with both finds the watchtower bell rings")
	check(not world.has_flag("alarm"), "the alarm is recorded when the scene ends")
	# A save in the alarm scene plays it again.
	drop_scene()
	await save_and_load("in the alarm")
	await frames(3)
	check(ui.scene_playing() and texts().contains("bell"), "a load in the alarm plays it again")
	world.use_spot("letters")
	check(texts().contains("empty now") or not ui.scene_playing(), "the desk is empty afterwards")
	drop_scene()

# ---------- the look spots ----------

func the_look_spots() -> void:
	var story := []
	for id: String in SkrapaWorld.LOOKS:
		if not id in ["look_cliff", "look_sea"]:
			story.append(id)
	check(story.size() >= 8 and story.size() <= 16, "between 8 and 16 story looks (%d)" % story.size())
	for id in story:
		check(world.spots.has(id) and world.markers.has(id), "look spot " + id + " exists")
	world.chasing = false
	world._taking_off = false
	var seen := ""
	for id: String in SkrapaWorld.LOOKS:
		world.use_spot(id)
		check(ui.scene_playing() and not texts().strip_edges().is_empty(), "look: " + id)
		seen += texts()
		if SkrapaWorld.LOOKS[id][1] != "":
			check(texts().contains(String(SkrapaWorld.LOOKS[id][1])), "Veki has a line at " + id)
		end_scene()
	for word in ["I WANT TO GO HOME", "tally", "QUIET ROOM", "BREECIA IS YOUR MOTHER", "OBEY AND BE STRONG", "Gregorio", "BREECIA.", "SPOKE LENOVIJAN", "bolt", "spears", "arrows", "phoenix badge", "furrows", "shoe", "hackers", "LUKA. 9"]:
		check(seen.contains(word), "the looks mention " + word)
	check(not seen.to_lower().contains("gun") and not seen.to_lower().contains("rifle"), "no guns")
	# The drill store is open without a key.
	world.veki.place(world.marker("shed_door"))
	world.use_spot("shed_door")
	await frames(3)
	check(world.area() == "store" and world.location_title().contains("DRILL STORE"), "the drill store opens without a key")
	world.use_spot("shed_in")
	await frames(3)
	check(world.area() == "yard", "and out of it again")
	world._grace = 0.0

# ---------- the chase ----------

func the_chase() -> void:
	# The alarm scene finishes: the flag, and she is out of the side door with the guards awake.
	world.veki.place(world.marker("letters"))
	world._grace = 0.0
	world.alarm_scene()
	check(ui.scene_playing() and not world.has_flag("alarm"), "the alarm scene plays once more")
	end_scene()
	check(world.has_flag("alarm") and saved_flag("skrapa_alarm") and world.chasing, "alarm recorded and saved, and the chase is on")
	check(world.veki.global_position.distance_to(world.marker("records_out")) < 12.0 and world.area() != "records", "she comes out of the side door")
	check(world.story_status_text().contains("to the Needle"), "the status says to run to the Needle")
	check(world.guards.all(func(g: SkrapaWorld.SkrapaGuard) -> bool: return not g.cone.visible), "the cones are off")
	# A guard that catches her sends her back to the side door, no damage.
	var health := world.veki.health
	var caught := world.times_caught
	await frames(10)
	world.veki.place(world.marker("records_out") + Vector2(300, 0))
	world.guard("hall_guard").global_position = world.veki.global_position + Vector2(3, 0)
	await frames(3)
	check(world.times_caught == caught + 1 and world.chasing, "a guard that catches her starts the chase again")
	check(world.veki.global_position.distance_to(world.marker("records_out")) < 12.0 and world.veki.health == health, "from the side door, with no damage")
	check(world.guards.all(func(g: SkrapaWorld.SkrapaGuard) -> bool: return g.global_position.distance_to(g.post) < 8.0), "and the guards are back at their posts")
	# A save in the chase comes back at the side door.
	await save_and_load("in the chase")
	check(world.chasing and world.has_flag("alarm") and world.veki.global_position.distance_to(world.marker("records_out")) < 12.0, "a load in the chase restarts it at the side door")
	# The run: straight to the Needle at Veki's speed.
	var caught_run := world.times_caught
	var path := world.tiled_loader.get_walk_path(world.veki.global_position, world.marker("needle"))
	world.veki.set_physics_process(false)
	var closest := 9999.0
	var frames_run := 0
	for point in path:
		var ticks := 0
		while world.veki.global_position.distance_to(point) > 3.0 and ticks < 120 and not ui.scene_playing():
			await get_tree().physics_frame
			world.veki.velocity = (point - world.veki.global_position).normalized() * 100.0
			world.veki.move_and_slide()
			ticks += 1
			frames_run += 1
			for g in world.guards:
				if world.chase_time >= g.wake:
					closest = minf(closest, g.global_position.distance_to(world.veki.global_position))
		if ui.scene_playing():
			break
	world.veki.set_physics_process(true)
	print("Skrapa chase: %d frames (%.1f s), nearest guard %.0f px, path %d points" % [frames_run, frames_run / 60.0, closest, path.size()])
	check(world.times_caught == caught_run, "running straight at Veki's speed, nobody catches her")
	check(closest > CATCH_MARGIN, "once awake, the nearest guard stays more than %d px away" % int(CATCH_MARGIN))

const CATCH_MARGIN := 20.0

# ---------- the take-off ----------

func take_off() -> void:
	await frames(2)
	check(ui.scene_playing() and texts().contains("Phoenix") and texts().contains("volcano") and texts().contains("Opto") and texts().contains("Luka") and texts().contains("too late"), "reaching the Needle starts the take-off: the children and Luka are on Phoenix, under the volcano, with Opto, and the guards are too late")
	check(not world.has_flag("escaped"), "escaped is recorded when the scene ends")
	end_scene()
	check(world.has_flag("escaped") and saved_flag("skrapa_escaped"), "escaped recorded and saved")
	check(not world.veki.visible, "Veki is in the Needle")
	for i in 260:
		await get_tree().physics_frame
	check(not world.needle.visible, "the Needle has flown off")
	var near := 0
	for g in world.guards:
		if g.global_position.distance_to(world.marker("needle")) < 110.0:
			near += 1
	check(near == 4, "the four guards stand on the empty pad")
	var status := world.story_status_text()
	check(status.contains("Three Breecian escorts are waiting in space") and status.contains("Space"), "the status says the escorts wait in space and how the Needle fights")
	check(GameState.current_planet == "skrapa" and game.world == world, "the story stays on Skrapa")
	var battle := world.ship_battle as NeedleEscape
	check(battle != null and battle.player.display_name == "Needle" and battle.live_escorts().size() == 3, "the take-off opens the Needle's fight with three escorts")
	await save_and_load("after the take-off")
	await frames(3)
	check(world.has_flag("escaped") and not world.needle.visible and not world.veki.visible and not ui.scene_playing(), "a load after the take-off keeps the pad empty")
	battle = world.ship_battle as NeedleEscape
	check(battle != null and battle.live_escorts().size() == 3, "a load after the take-off opens the escape again")
	# Losing: Veki pulls out and tries again.
	battle._damage(battle.player, 999)
	for i in 200:
		await get_tree().process_frame
		if ui.scene_playing():
			break
	check(ui.scene_playing() and texts().contains("Again"), "losing plays Veki's line about trying again")
	check(not world.has_flag("flown"), "losing does not count as getting away")
	end_scene()
	await frames(2)
	battle = world.ship_battle as NeedleEscape
	check(battle != null and battle.player.hull == battle.player.max_hull, "after a loss the escape starts again with a full hull")
	# Winning.
	for e: Dictionary in battle.escorts:
		battle._damage(e["ship"], 999)
	check(battle.state == "won", "all three escorts down wins")
	for i in 200:
		await get_tree().process_frame
		if ui.scene_playing():
			break
	check(ui.scene_playing() and texts().contains("Luka") and texts().contains("Phoenix"), "winning plays the flight on to Phoenix")
	check(world.has_flag("flown") and saved_flag("skrapa_flown"), "flown recorded and saved")
	check(world.story_status_text().contains("flying to Phoenix"), "the status says Veki flies to Phoenix")
	var skrapa := world
	end_scene()
	await frames(14)
	# The story goes back to the MC in the cell (PhoenixEscape).
	check(game.world is PhoenixWorld and GameState.current_planet == "phoenix", "after the flight the story is back on Phoenix")
	check(not is_instance_valid(skrapa) or skrapa != game.world, "Skrapa is left behind")
	var phoenix := game.world as PhoenixWorld
	check(phoenix != null and phoenix.escape.pending() and not phoenix.escape.cell_open(), "the MC is still in the cell, and the escape is pending")
	check(ui.scene_playing() and texts().contains("lamp"), "Gregorio's visit plays in the cell")
	# A save made on Skrapa after the win (before the travel) loads straight on to Phoenix.
	GameState.current_planet = "skrapa"
	GameState.remember_player_position(Vector2(600, 456))
	drop_scene()
	var ok: bool = GameState.save_game(false) and game._load_saved_game()
	await frames(8)
	check(ok and game.world is PhoenixWorld and GameState.current_planet == "phoenix", "a load of the flown save goes on to Phoenix")

# ---------- words, items and old saves ----------

func the_words() -> void:
	var texts_to_scan := {
		"world": FileAccess.get_file_as_string("res://scripts/world/skrapa_world.gd"),
		"items": JSON.stringify(GameData.item("ky_letters")) + JSON.stringify(GameData.item("ky_transfer_list")),
		"atlas": FileAccess.get_file_as_string("res://scripts/data/planet_atlas.gd"),
		"art": FileAccess.get_file_as_string("res://tools/create_skrapa_art.py") + FileAccess.get_file_as_string("res://tools/build_skrapa_world.py"),
		"map": FileAccess.get_file_as_string("res://maps/skrapa.tmj"),
	}
	var confrontation := FileAccess.get_file_as_string("res://scripts/world/phoenix_confrontation.gd")
	texts_to_scan["cutaway"] = confrontation.substr(confrontation.find("func cutaway"))
	var skrapa_entries := ""
	for entry in (load("res://scripts/data/npc_encyclopedia.gd") as GDScript).entries():
		if String(entry["id"]).begins_with("skrapa_"):
			skrapa_entries += JSON.stringify(entry)
	texts_to_scan["encyclopedia"] = skrapa_entries
	var atlas_line := ""
	for line in String(texts_to_scan["atlas"]).split("\n"):
		if line.contains("\"skrapa\""):
			atlas_line += line
	texts_to_scan["atlas"] = atlas_line
	for key: String in texts_to_scan:
		var all := String(texts_to_scan[key]).to_lower()
		for word in ["zora", "mirko", "stair", "cable", "staff", "teacher", "chorus", "gun", "pistol", "rifle", "shoot", "bullet"]:
			if key == "art" and word in ["gun", "shoot", "staff"]:
				continue
			if key == "world" and word == "staff":
				continue
			check(not all.contains(word), "no '%s' in the Skrapa %s" % [word, key])
	check(not NpcEncyclopedia_has("skrapa_zora") and NpcEncyclopedia_has("skrapa_ivo"), "Zora's encyclopedia entry is gone and Guard Ivo's stays")
	# The story is on Phoenix again by now; make the save the check is about.
	GameState.current_planet = "skrapa"
	GameState.save_game(false)
	var data := save_data()
	check(GameState._valid_save(data), "a save made on Skrapa is valid")
	var flags: Array = data["defeated_persistent_enemies"]
	flags.erase(GameState.SKRAPA_UNLOCK_FLAG)
	check(not GameState._valid_save(data), "but not without the jailed flag")
	data["schema"] = GameState.LEDOMAT_SAVE_SCHEMA
	data["planet_positions"].erase("skrapa")
	flags.append(GameState.SKRAPA_UNLOCK_FLAG)
	data["current_planet"] = "phoenix"
	check(GameState._valid_save(data), "and a save from before Skrapa (schema 25, no Skrapa position) is still valid")
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(GameState.load_game() and GameState.planet_positions.has("skrapa") and GameState.current_planet == "phoenix", "an old save loads, with Skrapa's arrival added")

func NpcEncyclopedia_has(id: String) -> bool:
	for entry in (load("res://scripts/data/npc_encyclopedia.gd") as GDScript).entries():
		if entry["id"] == id:
			return true
	return false

func save_data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH)) as Dictionary

# ---------- helpers ----------

## Saves and loads, with whatever scene is on the screen dropped first.
func save_and_load(label: String) -> void:
	if ui.scene_playing():
		drop_scene()
	var at := world.veki.global_position
	world.capture_player_position()
	var ok: bool = GameState.save_game(false) and game._load_saved_game()
	await frames(5)
	check(ok, "save and load " + label)
	check(game.world is SkrapaWorld and GameState.current_planet == "skrapa", "Skrapa again after the load " + label)
	world = game.world as SkrapaWorld
	check(world.controlled_actor() == world.veki and not world.party.select(0), "still Veki after the load " + label)
	if not world.has_flag("escaped") and not world.has_flag("alarm"):
		check(world.veki.global_position.distance_to(at) < 40.0, "Veki where she stood " + label)

func saved_planet() -> String:
	return String(save_data().get("current_planet", ""))

func saved_flag(flag: String) -> bool:
	return Array(save_data().get("defeated_persistent_enemies", [])).has(flag)

func walk_to(destination: Vector2, actor: CharacterBody2D = null, speed := 130.0) -> bool:
	var body := world.veki if actor == null else actor
	body.set_physics_process(false)
	var path := world.tiled_loader.get_walk_path(body.global_position, destination)
	for point in path:
		var ticks := 0
		while body.global_position.distance_to(point) > 3.0 and ticks < 90:
			await get_tree().physics_frame
			body.velocity = (point - body.global_position).normalized() * speed
			body.move_and_slide()
			ticks += 1
		if ticks >= 90:
			print("Physical passage blocked at ", body.global_position, " toward ", point, " destination ", destination)
			body.set_physics_process(true)
			return false
	body.set_physics_process(true)
	return true

func texts() -> String:
	var result := ""
	for line: Dictionary in ui._scene_lines:
		result += String(line["text"]) + "\n"
	return result

## Closes the scene without running what it would do when finished.
func drop_scene() -> void:
	ui._scene_finished = Callable()
	ui._end_scene(Callable())

func end_scene() -> void:
	ui._end_scene(Callable())

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func finish() -> void:
	print("Skrapa: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
