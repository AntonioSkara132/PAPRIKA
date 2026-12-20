extends Node

## Kalafat (KalafatWorld): the map loads with the party at the landing spot,
## every marker the later story work needs is on it, each numbered connection
## 1-13 works both ways and puts the party in the right area, every place to use
## is in reach of where its link puts the party, the main route from the pads
## through the square, the crane yard and the building berths to the dock rim
## and down to Bojko can be walked, every hacker and sentry post can be walked
## to, and a save in the cradle loads back there. The people: the newspaper
## seller stands on his marker and shouts the headline, and greets Olgra; every
## person stands on open ground in the right area, clear of every connection's
## place to use and of where its far end lands; a few named people say their
## lines; nobody sits on the hacker or Bojko markers.
## Run with an isolated XDG_DATA_HOME, and --fixed-fps 60.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")
const REACH := 31.0

const MARKERS := ["arrival", "respawn", "party_landing", "party_mc", "party_donat", "party_opto", "party_malko", "party_olgra",
	"lasta_at", "newspaper_seller", "hacker_h1", "hacker_h2", "hacker_h3", "hacker_h4", "hacker_h5", "hacker_h6", "bojko",
	"sentry_adm_front_w", "sentry_adm_front_e", "sentry_adm_east", "sentry_adm_west", "sentry_square_ne", "sentry_square_sw",
	"sentry_pad_lane", "sentry_pad_tower", "sentry_berths_w", "sentry_berths_e", "sentry_rim_n", "sentry_rim_ne",
	"sentry_rim_s", "sentry_rim_sw"]
## Where each marker of MARKERS must be ("outside" or an area id).
const MARKER_AREAS := {"hacker_h6": "skeleton", "bojko": "cradle"}
## The people indoors, by area; everybody else is outside.
const PEOPLE_INSIDE := {
	"npc_vranic": "adm_hall", "npc_officer_2": "adm_hall", "npc_officer_3": "adm_hall", "npc_orderly": "adm_hall",
	"npc_ivica": "adm_gallery", "npc_clerk_2": "adm_gallery", "npc_nada": "adm_gallery",
	"npc_rukavina": "adm_maproom", "npc_officer_4": "adm_maproom", "npc_josko": "tower_signal",
	"npc_mate": "arsenal", "npc_grgo": "arsenal", "npc_sime": "skeleton", "npc_rivet_3": "skeleton", "npc_rivet_4": "skeleton",
	"npc_stipe": "cradle", "npc_cradle_2": "cradle", "npc_cradle_3": "cradle",
}
## Named people talked to in the test, with the first line each must say.
const TALKS := {
	"npc_ante": ["Master Ante", "The flagship's refit is half done."],
	"npc_mirko": ["Mirko", "Keep your voice down on the rim."],
	"npc_emil": ["Old Emil", "..."],
	"npc_vranic": ["Captain Vranić", "The Protector was murdered by traitors."],
	"npc_josko": ["Signalman Joško", "The lamp's shutters are tied."],
	"sentry_adm_front_w": ["Sergeant Dragan", "The Admiralty is open."],
}
const ROUTE := ["route_0", "route_1", "route_2", "route_3", "route_4", "route_5", "route_6", "route_7", "rim_ladder_w_at"]

var game: Node
var world: KalafatWorld
var checks := 0
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		check(false, "the Kalafat test requires an isolated save directory")
		finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await frames(2)
	Confrontation.set_story_flags()
	# The landing, the square scene and the duel are tested in
	# kalafat_story_smoke and kalafat_duel_smoke; here all have played, so the
	# walks across the square don't start the meeting.
	GameState.defeated_persistent_enemies.append_array(["kalafat_arrived", "kalafat_square_met", "kalafat_duel_lost"])
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("kalafat")
	await frames(4)
	world = game.world as KalafatWorld
	check(world != null and GameState.current_planet == "kalafat", "the story can travel to Kalafat")
	if world == null:
		finish()
		return
	# After the duel the scene with the choice of the next fighter plays
	# (kalafat_second_smoke); closed without a choice, nothing more starts.
	var ui := get_tree().get_first_node_in_group("game_ui") as GameUI
	if ui.scene_playing():
		ui._end_scene(Callable())
	await frames(2)
	await the_landing()
	the_markers()
	await the_people()
	await the_connections()
	await the_main_route()
	await the_posts()
	await save_and_load()
	finish()

func the_landing() -> void:
	var body := world.controlled_actor()
	check(body.global_position.distance_to(world.marker("party_landing")) < 12.0, "the party starts at the landing spot")
	check(world.area() == "outside" and world.location_title() == "KALAFAT · BREECIA", "outside, under Kalafat's title")
	check(world.party != null and world.party.companions.size() == 2, "Donat and Opto follow the MC")
	check(world.olgra.global_position.distance_to(world.marker("sq_olgra")) < 1.0 and world.malko.global_position.distance_to(world.marker("duel_west")) < 1.0,
		"Olgra stands on the square, and Malko where the duel ended")
	check(world.lasta_sprite != null and world.lasta_sprite.texture != null, "the Lasta stands on its pad")
	var blocked := 0
	for x in range(0, 1500, 24):
		for y in range(0, 896, 24):
			if not world.tiled_loader.is_walkable_position(Vector2(x, y)):
				blocked += 1
	check(blocked > 400 and blocked < 2200, "the outside has buildings and ships blocking the walk (%d of 2312 samples blocked)" % blocked)

func the_markers() -> void:
	for id: String in MARKERS:
		var ok := world.has_marker(id)
		var where := String(MARKER_AREAS.get(id, "outside"))
		if ok and id != "lasta_at":
			ok = world.area(world.marker(id)) == where and world.tiled_loader.is_walkable_position(world.marker(id))
		check(ok, "marker %s is on open ground in %s" % [id, where])
	for id: String in world.AREAS:
		check(world.area_rects.has(id) and (world.area_rects[id] as Rect2).has_area(), "area %s has its rect" % id)
	for id: String in world.LOOKS:
		check(world.has_marker(id) and world.spot(id) != null, "look spot %s is placed" % id)

## Each connection both ways: standing where the other end puts the party, the
## place is in reach; using it lands on its far marker in the right area.
func the_connections() -> void:
	for number: int in world.LINK_NUMBERS:
		var pair: Array = world.LINK_NUMBERS[number]
		for i in 2:
			var from := String(pair[i])
			var to := String(pair[1 - i])
			var stand := world.marker(from + "_at")
			world.move_player(stand)
			await frames(2)
			var body := world.controlled_actor()
			var reach := body.global_position.distance_to(world.marker(from))
			var from_area := world.area()
			world._on_spot(from)
			await frames(3)
			var arrived := world.controlled_actor().global_position
			var expected := world.marker(to + "_at")
			var to_area := world.area(world.marker(to))
			if not (reach <= REACH and arrived.distance_to(expected) < 2.0):
				print("  arrived ", arrived, " expected ", expected)
			check(reach <= REACH and arrived.distance_to(expected) < 2.0 and world.area() == to_area and to_area != from_area,
				"connection %d: %s (%s) -> %s (%s), reach %.0f px" % [number, from, from_area, to, world.area(), reach])

func the_main_route() -> void:
	world.move_player(world.marker("party_landing"))
	await frames(2)
	for id: String in ROUTE:
		check(await walk_to(world.marker(id)), "the route reaches %s" % id)
	check(world.controlled_actor().global_position.distance_to(world.marker("rim_ladder_w")) <= REACH, "the west rim ladder is in reach at the rim")
	world._on_spot("rim_ladder_w")
	await frames(3)
	check(world.area() == "cradle", "down the ladder onto the cradle floor")
	check(await walk_to(world.marker("bojko")), "the cradle floor reaches Bojko's place")
	check(world.controlled_actor().global_position.distance_to(world.marker("bojko")) < 10.0, "and the party stands at Bojko's place")

func the_posts() -> void:
	var start := world.marker("party_landing")
	for id: String in MARKERS:
		if id.begins_with("hacker_h") and id != "hacker_h6" or id.begins_with("sentry_") or id == "newspaper_seller":
			var path := world.tiled_loader.get_walk_path(start, world.marker(id))
			check(not path.is_empty() and path[path.size() - 1].distance_to(world.marker(id)) < 12.0, "a path leads from the landing to %s" % id)
	var deck := world.tiled_loader.get_walk_path(world.marker("deck_ladder_at"), world.marker("hacker_h6"))
	check(not deck.is_empty(), "a path leads along the skeleton's deck to H6")
	var drain := world.tiled_loader.get_walk_path(world.marker("drain_grate_at"), world.marker("drain_hatch_at"))
	check(not drain.is_empty(), "the drain tunnel runs from the grate to the hatch")

func the_people() -> void:
	var ui := get_tree().get_first_node_in_group("game_ui") as GameUI
	# The seller: on his marker, shouting the headline, and greeting Olgra.
	var seller := world.seller
	check(seller != null and seller.global_position.distance_to(world.marker("newspaper_seller")) < 1.0 and world.area(seller.global_position) == "outside",
		"the newspaper seller stands on his marker")
	world._shout_left = 0.0
	await frames(2)
	var shown := seller.get_children().filter(func(child: Node) -> bool: return child is Label and (child as Label).text == world.HEADLINE)
	check(world.last_shout == "Breaking news! The Protector murdered by traitors! KUD hero Bojko vows revenge!" and not shown.is_empty(),
		"the seller shouts the headline")
	world.talk_to_seller()
	await frames(1)
	check(ui.scene_playing() and ui._scene_lines[0]["speaker"] == "Pero" and ui._scene_lines[0]["text"] == world.SELLER_LINES[0]
		and ui._scene_lines[0]["focus"] == seller, "talking to Pero plays his first line")
	ui._end_scene(Callable())
	world.olgra.global_position = seller.global_position + Vector2(30, 0)
	world._shout_left = 0.0
	await frames(2)
	var labels := seller.get_children().filter(func(child: Node) -> bool: return child is Label and not child.is_queued_for_deletion())
	check(world.seller_quiet and labels.is_empty(), "the seller stops shouting while Olgra is near")
	world.talk_to_seller()
	await frames(1)
	check(ui.scene_playing() and ui._scene_lines[0]["text"] == world.SELLER_OLGRA, "and talks to her as the President")
	ui._end_scene(Callable())
	world.sync()
	world._shout_left = 0.0
	await frames(2)
	check(not world.seller_quiet and world.last_shout == world.HEADLINE, "and shouts again once she has gone")
	world.move_player(world.marker("party_landing"))
	await frames(2)

	# Everyone: on open ground in the right area, and clear of the connections.
	var counts := {}
	var count_ok := world.people.size() == 1 + world.PEOPLE.size() + world.SENTRIES.size()
	check(count_ok, "everybody of PEOPLE and SENTRIES and the seller is there (%d)" % world.people.size())
	for id: String in world.people:
		var person: Node2D = world.people[id]
		var at := person.global_position
		var where := String(PEOPLE_INSIDE.get(id, "outside"))
		counts[where] = int(counts.get(where, 0)) + 1
		check(world.area(at) == where and world.tiled_loader.is_walkable_position(at), "%s stands on open ground in %s" % [id, where])
		var stands: Array = [at]
		var info: Dictionary = world.PEOPLE.get(id, {})
		for i in range(1, int(info.get("stops", 0)) + 1):
			stands.append(world.marker("%s_%d" % [id, i]))
			check(world.tiled_loader.is_walkable_position(stands[-1]), "%s's stop %d is on open ground" % [id, i])
		if info.get("seat", false):
			check(world.marker("seat_" + id.trim_prefix("npc_")).distance_to(at) < 20.0, "%s is drawn on the bench by the place" % id)
		var nearest := INF
		var nearest_spot := ""
		for link: String in world.LINKS:
			for end: String in [link, link + "_at"]:
				for stand: Vector2 in stands:
					if stand.distance_to(world.marker(end)) < nearest:
						nearest = stand.distance_to(world.marker(end))
						nearest_spot = end
		check(nearest >= 40.0, "%s is clear of the connections (%.0f px from %s)" % [id, nearest, nearest_spot])
	for id: String in ["hacker_h1", "hacker_h2", "hacker_h3", "hacker_h4", "hacker_h5", "hacker_h6", "bojko"]:
		var taken := world.people.values().filter(func(person: Node2D) -> bool: return person.global_position.distance_to(world.marker(id)) < 12.0)
		check(taken.is_empty(), "nobody stands on %s's marker" % id)
	print("  people by area: ", counts)

	# At every connection's landing spot the nearest thing to use is the connection.
	for link: String in world.LINKS:
		world.move_player(world.marker(link + "_at"))
		await frames(1)
		world.player._update_nearest_interactable()
		check(world.player._current_interactable == world.spot(link), "at %s_at the thing to use is %s" % [link, link])

	# A few named people say their lines, with the focus on them.
	for id: String in TALKS:
		world.talk_to(id)
		await frames(1)
		var line: Dictionary = ui._scene_lines[0] if ui.scene_playing() else {}
		check(line.get("speaker", "") == TALKS[id][0] and String(line.get("text", "")).begins_with(TALKS[id][1]) and line.get("focus") == world.people[id],
			"%s says: %s" % [TALKS[id][0], TALKS[id][1]])
		ui._end_scene(Callable())
	world.talk_to("npc_ante")
	await frames(1)
	check(ui.scene_playing() and String(ui._scene_lines[0]["text"]).begins_with("Traitors killed the Protector."), "Master Ante's second talk is his second line")
	ui._end_scene(Callable())
	var dragan: Node2D = world.people["sentry_adm_front_w"]
	world.olgra.global_position = dragan.global_position + Vector2(20, 0)
	world.talk_to("sentry_adm_front_w")
	await frames(1)
	check(ui.scene_playing() and ui._scene_lines[0]["text"] == "Madam President. You may pass.", "with Olgra near, Sergeant Dragan greets the President")
	ui._end_scene(Callable())
	world.sync()
	var walker: KalafatWorld.KalafatWalker = world.people["npc_stroll_a"]
	var start := walker.global_position
	walker.wait_left = 0.0
	for i in 240:
		walker.step(1.0 / 60.0)
	check(walker.global_position.distance_to(start) > 20.0 and world.tiled_loader.is_walkable_position(walker.global_position), "the townswoman's walk still works")
	world.sync()
	for id: String in world.EDGE_PEOPLE:
		var person: Node2D = world.people[id]
		check(person.global_position.distance_to(world.marker(id + "_edge")) < 1.0 and not person.is_processing(), "%s waits at the square's edge while Bojko holds it" % id)
	world.move_player(world.marker("party_landing"))
	await frames(2)

func save_and_load() -> void:
	world.move_player(world.marker("bojko"))
	await frames(2)
	world.capture_player_position()
	check(GameState.save_game(false) and game._load_saved_game(), "save and load on the cradle floor")
	await frames(6)
	world = game.world as KalafatWorld
	check(world != null and world.area() == "cradle" and world.controlled_actor().global_position.distance_to(world.marker("bojko")) < 12.0,
		"the load puts the party back on the cradle floor")
	# A save from before Kalafat (the Skrapa schema, no Kalafat position) stays
	# valid and gets Kalafat's arrival when it loads.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	check(int(data["schema"]) == GameState.KALAFAT_SAVE_SCHEMA and data["current_planet"] == "kalafat" and GameState._valid_save(data), "the save records Kalafat with the new schema")
	data["schema"] = GameState.SKRAPA_SAVE_SCHEMA
	data["planet_positions"].erase("kalafat")
	data["current_planet"] = "phoenix"
	check(GameState._valid_save(data), "a save from before Kalafat (schema %d) is still valid" % GameState.SKRAPA_SAVE_SCHEMA)
	data["current_planet"] = "kalafat"
	check(not GameState._valid_save(data), "but cannot be on Kalafat")

# ---------- helpers ----------

## Walks the controlled body along the walk grid's path. The 8 px body fills an
## 8 px cell exactly, so it can catch on the corner of the next cell; then it
## steps 1 px back along the contact normal, as a player steering away would
## (at most 12 times per walk), and the count is printed.
func walk_to(destination: Vector2, speed := 130.0) -> bool:
	var body := world.controlled_actor()
	var path := world.tiled_loader.get_walk_path(body.global_position, destination)
	if path.is_empty():
		print("No path from ", body.global_position, " to ", destination)
		return false
	body.set_physics_process(false)
	var nudges := 0
	for cell_centre in path:
		# The body's box is 8 x 6 above the feet; 2 px below a cell's centre it
		# lies wholly inside that cell and does not catch on the row above.
		var point := cell_centre + Vector2(0, 2)
		var ticks := 0
		var last := body.global_position
		var still := 0
		while body.global_position.distance_to(point) > 1.5 and ticks < 120:
			await get_tree().physics_frame
			# Sliding leaves the body a few hundredths of a pixel off the path's
			# line, enough to catch the next cell's corner; put it back on the line.
			if absf(point.x - body.global_position.x) < 0.5:
				body.global_position.x = point.x
			if absf(point.y - body.global_position.y) < 0.5:
				body.global_position.y = point.y
			body.velocity = (point - body.global_position).normalized() * speed
			body.move_and_slide()
			ticks += 1
			still = still + 1 if body.global_position.distance_to(last) < 0.2 else 0
			last = body.global_position
			var hit := body.get_last_slide_collision()
			if still >= 4 and hit != null and nudges < 12:
				body.global_position += hit.get_normal()
				nudges += 1
				still = 0
		if ticks >= 120:
			var hit := body.get_last_slide_collision()
			print("Walk blocked at ", body.global_position, " toward ", point, " destination ", destination, " by ", hit.get_collider() if hit != null else null, " at ", hit.get_position() if hit != null else Vector2.INF)
			body.set_physics_process(true)
			return false
	body.set_physics_process(true)
	if nudges > 0:
		print("  walk to ", destination, ": stepped off a corner %d times" % nudges)
	return body.global_position.distance_to(destination) < 12.0

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func finish() -> void:
	print("Kalafat smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
