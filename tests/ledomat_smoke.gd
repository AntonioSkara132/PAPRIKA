extends Node

## Ledomat (LedomatWorld): plays Donat's part from the arrival to the take-off,
## checks the hackers' tricks one at a time, the ice holes, losing and winning
## the fight with Donat's own AI fighting, and loading during the fight.
## Run with an isolated XDG_DATA_HOME, and --fixed-fps 60 so the fight runs
## faster than real time.

var game: Node
var world: LedomatWorld
var ui: GameUI
var checks := 0
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		get_tree().quit(2)
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await frames(2)
	ui = game.game_ui
	if not GameState.defeated_persistent_enemies.has(GameState.LEDOMAT_UNLOCK_FLAG):
		GameState.defeated_persistent_enemies.append(GameState.LEDOMAT_UNLOCK_FLAG)
	game._on_story_travel_requested("ledomat")
	await frames(4)
	world = game.world as LedomatWorld
	check(world != null, "Ledomat loads")
	if world == null:
		finish()
		return
	await arrival_and_map()
	await town()
	await hackers_one_by_one()
	await holes()
	await fight_runs()
	await reload_in_fight()
	await win_and_leave()
	finish()

func arrival_and_map() -> void:
	check(world.controlled_actor() == world.donat, "the player is in Donat's body")
	check(not world.player.visible and world.player.collision_layer == 0, "the MC's body is hidden")
	check(not world.party.select(0), "1 does not leave Donat's body")
	check(world.donat.max_health == LedomatWorld.DONAT_HEALTH, "Donat's health is not halved")
	await frames(3)
	check(texts().contains("Ledomat"), "arrival scene")
	end_scene()
	check(world.has_flag("arrived"), "arrival recorded")
	for id in ["inn_door", "master_post", "captain_post", "gangway", "ramp_top", "ramp_foot", "huts", "bailiff_post", "two_tone_post",
		"sleeper_post", "look_icebreaker", "look_notice"]:
		check(world.markers.has(id), "marker " + id)
		check(not world.tiled_loader.get_walk_path(world.marker("arrival"), world.marker(id)).is_empty(), "walk path to " + id)
	check(world.hazards.size() >= 5, "ice holes")
	for id in ["arrival", "gangway", "ramp_foot", "huts"]:
		check(world.hole_at(world.marker(id), LedomatWorld.HOLE_CLEAR) < 0, id + " is clear of the holes")
	for id in ["master_post", "captain_post", "ramp_foot", "huts"]:
		check(await walk_to(world.marker(id), world.donat), "physical walk to " + id)
	world.donat.place(world.marker("arrival"))

func town() -> void:
	world.talk_to_lojzo()
	check(texts().contains("Busy"), "Lojzo will not talk before Donat has asked around")
	end_scene()
	world.use_spot("inn_door")
	check(texts().contains("President's stamp"), "the inn")
	end_scene()
	world.talk_to_master()
	check(texts().contains("No book, no berth"), "the harbour master")
	end_scene()
	check(world.has_flag("inn_asked") and world.has_flag("master_asked"), "both asked")
	world.use_spot("look_notice")
	check(texts().contains("seal wax"), "the notice board")
	end_scene()
	world.talk_to_lojzo()
	check(texts().contains("fishing huts"), "Lojzo's deal")
	end_scene()
	check(world.has_flag("deal"), "deal recorded")
	check(world.light.color == LedomatWorld.NIGHT, "night falls")
	check(not world.people["lojzo"].visible and not world.people["master"].visible, "the quay empties")
	world.donat.place(world.marker("huts"))
	await frames(3)
	check(world.has_flag("ambush") and texts().contains("under arrest"), "the ambush at the huts")
	await frames(30)
	var waiting := LedomatHackers.standing(get_tree())
	check(waiting.size() == 3 and waiting.all(func(foe: Enemy) -> bool: return foe.visible and foe.process_mode == Node.PROCESS_MODE_DISABLED), "the hackers stand still at their posts while the scene plays")
	end_scene()
	await frames(2)
	check(world.fighting() and LedomatHackers.standing(get_tree()).size() == 3, "all three hackers come out")
	world._end_fight()
	world._fighting = false
	await frames(2)

func hacker(kind: String) -> SokolEnemy:
	var foe := LedomatHackers.create(kind, world._walkable(world.marker(kind + "_post")), "story_ledomat_test_" + kind)
	world.actors_root.add_child(foe)
	return foe

func hackers_one_by_one() -> void:
	var donat := world.donat
	donat.revive(LedomatWorld.DONAT_HEALTH)
	for kind: String in LedomatHackers.KINDS:
		var foe := hacker(kind)
		check(foe.definition.get("level", 0) >= 10 and foe.definition.get("level", 0) <= 12, kind + " level 10-12")
		foe.queue_free()
	await frames(2)
	# The Bailiff's cuffs hold Donat; attack presses break the chain.
	var bailiff := hacker("bailiff")
	donat.place(bailiff.global_position + Vector2(90, 0))
	var caught := false
	for i in 600:
		await get_tree().physics_frame
		donat.velocity = Vector2.ZERO
		if LedomatHackers.chained(donat):
			caught = true
			break
	check(caught, "the Bailiff's cuffs catch a standing Donat")
	if caught:
		check(world.movement_factor(donat.global_position, donat) == 0.0, "chained Donat cannot move")
		var presses := 0
		while LedomatHackers.chained(donat) and presses < 10:
			world.attack_as(donat)
			presses += 1
		check(not LedomatHackers.chained(donat) and presses <= 5, "attack presses break the chain (%d)" % presses)
	bailiff.queue_free()
	LedomatHackers.clear_effects(world)
	await frames(2)
	# Two-Tone splits into copies; a copy goes on one hit.
	var two := hacker("two_tone")
	donat.place(two.global_position + Vector2(60, 0))
	var copies: Array = []
	for i in 600:
		await get_tree().physics_frame
		copies = get_tree().get_nodes_in_group(LedomatHackers.COPY_GROUP)
		if not copies.is_empty():
			break
	check(copies.size() == LedomatHackers.COPIES, "Two-Tone splits into %d copies" % LedomatHackers.COPIES)
	if not copies.is_empty():
		var copy: Enemy = copies[0]
		copy.take_damage(1, Vector2.ZERO)
		await frames(2)
		check(not is_instance_valid(copy) or copy.is_queued_for_deletion() or not copy.visible, "a copy goes on one hit")
	check(is_instance_valid(two) and two.health > 0, "the real Two-Tone stays")
	two.queue_free()
	LedomatHackers.clear_effects(world)
	for node in get_tree().get_nodes_in_group(LedomatHackers.COPY_GROUP): node.queue_free()
	await frames(2)
	# The Sleeper's bubble slows Donat, and the bubble drops while he yawns.
	var sleeper := hacker("sleeper")
	await frames(2)
	check(LedomatHackers.in_bubble(get_tree(), sleeper.global_position + Vector2(20, 0)), "the Sleeper's bubble")
	check(world.movement_factor(sleeper.global_position + Vector2(20, 0), donat) == LedomatHackers.BUBBLE_SLOW, "the bubble slows Donat")
	var yawned := false
	for i in 900:
		await get_tree().physics_frame
		if not LedomatHackers.in_bubble(get_tree(), sleeper.global_position + Vector2(20, 0)):
			yawned = true
			break
	check(yawned, "the bubble drops when he yawns")
	sleeper.queue_free()
	LedomatHackers.clear_effects(world)
	await frames(2)

func holes() -> void:
	var donat := world.donat
	donat.revive(LedomatWorld.DONAT_HEALTH)
	var h: Array = world.hazards[0]
	var centre := Vector2(h[0], h[1])
	var safe := world._walkable(centre + Vector2(float(h[2]) * 2.5, 0))
	donat.place(safe)
	await frames(2)
	var before := donat.health
	donat.place(centre)
	await frames(2)
	check(donat.health == before - LedomatWorld.HOLE_DAMAGE, "a hole costs %d health" % LedomatWorld.HOLE_DAMAGE)
	check(donat.global_position.distance_to(safe) < 4.0, "back where he last stood clear")
	check(not world.tiled_loader.get_walk_path(world.marker("ramp_foot"), world.marker("huts")).is_empty(), "the way to the huts")

## Donat's own AI fights all three. Prints the result so the health can be tuned.
func ai_fight(seconds: float) -> Dictionary:
	world._end_fight()
	world._fighting = false
	world._ending = false
	world.donat.revive(LedomatWorld.DONAT_HEALTH)
	world.donat.place(world._walkable(world.marker("ramp_foot")))
	world._start_fight()
	world.party.select(0)
	world.donat.controlled = false
	world.donat.set_order("attack")
	var frames_left := int(seconds * 60.0)
	var t := 0
	while frames_left > 0:
		await get_tree().physics_frame
		world.donat.controlled = false
		frames_left -= 1
		t += 1
		if ui.scene_playing():
			break
	var left := LedomatHackers.standing(get_tree()).size()
	var result := {"won": texts().contains("ORDER OF ARREST"), "lost": texts().contains("goes down on the ice"), "seconds": t / 60.0,
		"health": world.donat.health, "hackers_left": left}
	print("AI fight: ", result)
	return result

func fight_runs() -> void:
	var r := await ai_fight(240.0)
	check(r["won"] or r["lost"], "the AI fight ends")
	if r["lost"]:
		end_scene()
		await frames(2)
		check(world.fighting() and LedomatHackers.standing(get_tree()).size() == 3, "losing starts the fight again")
		check(world.donat.health == LedomatWorld.DONAT_HEALTH and world.donat.global_position.distance_to(world.marker("ramp_foot")) < 24.0, "back at the ramp with full health")
	else:
		drop_scene()
	world.party.select(1)

func reload_in_fight() -> void:
	drop_scene()
	GameState.defeated_persistent_enemies.erase("ledomat_fight_won")
	GameState.player_position = world.marker("huts")
	world.apply_loaded_state()
	await frames(3)
	check(world.donat.global_position.distance_to(world.marker("ramp_foot")) < 24.0, "a load in the fight starts at the ramp")
	check(world.fighting() and LedomatHackers.standing(get_tree()).size() == 3, "the fight starts again after a load")
	check(world.controlled_actor() == world.donat, "Donat after a load")

func win_and_leave() -> void:
	for foe in LedomatHackers.standing(get_tree()):
		foe.take_damage(99999, Vector2.ZERO)
	await frames(8)
	check(texts().contains("ORDER OF ARREST") and texts().contains("Gregorio"), "the arrest order")
	end_scene()
	check(world.has_flag("fight_won") and not world.fighting(), "fight won")
	check(world.people["lojzo"].visible and world.people["lojzo"].global_position.distance_to(world.marker("gangway")) < 24.0, "Lojzo at the gangway")
	check(await walk_to(world.marker("gangway"), world.donat), "Donat walks back up to the quay")
	world.talk_to_lojzo()
	check(texts().contains("Phoenix"), "Lojzo flies him to Phoenix")
	end_scene()
	check(world.has_flag("captain_caught"), "the end of the part")
	check(texts().contains("Back on Phoenix"), "the story turns back to the MC")
	var all := FileAccess.get_file_as_string("res://scripts/world/ledomat_world.gd").to_lower()
	for word in ["gun", "pistol", "rifle", "shoot", "bullet"]:
		check(not all.contains(word), "no " + word + " in Ledomat's lines")
	end_scene()
	await frames(4)
	check(game.world is PhoenixWorld and GameState.current_planet == "phoenix", "the story goes back to Phoenix")
	check(game.world.player.visible, "the MC's own body again")

func walk_to(destination: Vector2, actor: CharacterBody2D = null) -> bool:
	var body := world.player if actor == null else actor
	body.set_physics_process(false)
	var path := world.tiled_loader.get_walk_path(body.global_position, destination)
	for point in path:
		var ticks := 0
		while body.global_position.distance_to(point) > 3.0 and ticks < 90:
			await get_tree().physics_frame
			body.velocity = (point - body.global_position).normalized() * 130.0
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
	for line: Dictionary in ui._scene_lines: result += String(line["text"]) + "\n"
	return result

## Closes the scene without running what it would do when finished.
func drop_scene() -> void:
	ui._scene_finished = Callable()
	ui._end_scene(Callable())

func end_scene() -> void:
	ui._end_scene(Callable())

func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func finish() -> void:
	print("Ledomat: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
