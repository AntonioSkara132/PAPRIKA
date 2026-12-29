extends Node

## Dijkhaven's jobs (DijkhavenJobs), from the city after Joost:
##  - Mill Lane: the miller asks; two waves of locusts from the door; a knockout starts the
##    fight again; a load mid-fight ends it; the party fights; won, the sails turn;
##  - the harbour, all three ways: talk them down (a wrong bluff first), darts (lost, left, then
##    won through a real game) and the fight (a knockout leaves them on the deck, then won);
##  - the duck: the clog boat floats only on water, Mevrouw's route is all water, losing her
##    brings the boat back, a save in the boat lands on the deck, a load ends the ride; at the
##    locks the shimmer; home to the innkeeper;
##  - the third job opens the engine works, and the status says how to go on;
##  - after the works open, Joost says men in grey asked about four foreigners (Kroon says it
##    when Joost hides at the Lasta), once;
##  - the chapel: Griet and Sander, then Opto settles it;
##  - Captain Kroon, all three ways: Joost given up (he hides at the Lasta), the winding planted
##    on the sailors, and the Krizmani's lookout on the town hall tower;
##  - every job sets its night flag; no banned words.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var world: DijkhavenWorld
var jobs: DijkhavenJobs
var failures := 0
var checks := 0

func _ready() -> void:
	# A script error stops the coroutine before _finish; this ends the run anyway.
	get_tree().create_timer(300.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish in 300 s")
		_finish())
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	for flag in [PhoenixFleetHome.HOME_FLAG, PhoenixFleetHome.WON_FLAG, FlagshipWorld.DONE_FLAG, PhoenixAftermath.HOME_FLAG, PhoenixAftermath.PLAN_FLAG,
			CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG,
			KrizmaniRockWorld.LANDED_FLAG, KrizmaniRockWorld.AMBUSH_FLAG, KrizmaniRockWorld.DONE_FLAG, KrizmaniRockWorld.FLOWN_FLAG,
			DijkhavenWorld.LANDED_FLAG, DijkhavenWorld.GATE_FLAG, "dijkhaven_cover_skamp", DijkhavenWorld.JOOST_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(6)
	await _end_scenes()
	world = game.world as DijkhavenWorld
	_check(world != null and world.jobs != null, "Dijkhaven opens after Joost, with its jobs")
	if world == null or world.jobs == null:
		_finish()
		return
	jobs = world.jobs
	_check(world.story_status_text().contains("three jobs open the engine works (0 done)"), "the status lists the jobs: %s" % world.story_status_text())
	for id: String in DijkhavenJobs.GIVERS:
		_check(world.folk.has(id), "%s stands in the city" % id)
	_check(not world.folk["joost_lasta"].visible and world.folk["joost"].visible, "Joost is in the tavern")

	await _mill()
	await _harbour()
	_check(not world.has_flag(DijkhavenJobs.WORKS_FLAG) and jobs.done_count() == 2, "two jobs do not open the works")
	await _duck()
	_check(world.has_flag(DijkhavenJobs.WORKS_FLAG), "the third job opens the engine works")
	var status := world.story_status_text()
	_check(status.contains("engine works are open") and status.contains("Joost wants a word"), "the status: works open, Joost wants a word (%s)" % status)
	world.use_spot("works")
	await _frames(1)
	_check(_said() == DijkhavenJobs.WORKS_LOOK, "the works guard nods at them now")
	await _end_scenes()
	await _warning()
	await _chapel()
	await _kroon()
	_check(jobs.done_count() == 5 and not world.story_status_text().contains("Jobs still open"), "all five jobs are done")
	_banned_words()
	_finish()

# ---------- Mill Lane ----------

func _mill() -> void:
	_check(world.spots["mill"].text == "Look at the mill", "the mill is only to look at before the miller asks")
	world.talk_to("miller")
	await _frames(1)
	_check(_said() == DijkhavenJobs.MILL_ASK, "the miller asks for help")
	await _end_scenes()
	_check(world.has_flag(DijkhavenJobs.MILL_ASKED) and world.spots["mill"].text == "Open the mill door", "the mill door can be opened")
	# A save and a load before the fight keep the job where it was.
	game._load_saved_game()
	await _frames(6)
	world = game.world as DijkhavenWorld
	jobs = world.jobs
	_check(world.has_flag(DijkhavenJobs.MILL_ASKED) and world.spots["mill"].text == "Open the mill door", "a load keeps the miller's request")
	world.use_spot("mill")
	await _frames(1)
	_check(jobs.fight == "mill" and _said() == DijkhavenJobs.MILL_OPEN and _locusts() == DijkhavenJobs.MILL_WAVES[0], "seven locusts come out of the mill door")
	await _end_scenes()
	var hurt := false
	for i in 40:
		await _frames(15)
		for foe in jobs.foes:
			if is_instance_valid(foe) and foe.health < foe.max_health:
				hurt = true
		if hurt:
			break
	_check(hurt, "the party fights the locusts")
	# A knockout starts the fight again from the door.
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(3)
	_check(jobs.fight == "mill" and _said() == DijkhavenJobs.MILL_LOST and _locusts() == DijkhavenJobs.MILL_WAVES[0] and GameState.health > 1, "a knockout starts the mill fight again")
	await _end_scenes()
	# A load in the middle of the fight ends it; the door is still there.
	world.capture_player_position()
	GameState.save_game(false)
	game._load_saved_game()
	await _frames(6)
	world = game.world as DijkhavenWorld
	jobs = world.jobs
	_check(jobs.fight == "" and _locusts() == 0 and not world.has_flag(jobs.job_flag("mill")), "a load mid-fight ends the fight, the job still open")
	world.use_spot("mill")
	await _frames(1)
	await _end_scenes()
	_beat_foes()
	await _frames(4)
	_check(_said() == DijkhavenJobs.MILL_WAVE and _locusts() == DijkhavenJobs.MILL_WAVES[1], "a second wave comes out")
	await _end_scenes()
	_beat_foes()
	await _frames(4)
	_check(_said() == DijkhavenJobs.MILL_WON, "the mill is cleared: dead locusts in the gears")
	await _end_scenes()
	_check(world.has_flag(jobs.job_flag("mill")) and world.has_flag(DijkhavenJobs.NIGHT_FLAGS["mill"]) and jobs.fight == "", "Mill Lane is done; the smoke pots for the night")
	var before := jobs.sails.texture
	await _frames(20)
	_check(jobs.sails.texture != before, "the sails turn")
	world.use_spot("mill")
	await _frames(1)
	_check(_said() == DijkhavenJobs.MILL_AFTER, "the mill afterwards")
	await _end_scenes()

# ---------- the harbour ----------

func _harbour() -> void:
	world.talk_to("sailor_1")
	await _frames(1)
	_check(_said() == DijkhavenWorld.FOLK["sailor_1"][4][0], "the sailors are only sailors before the foreman asks")
	await _end_scenes()
	world.talk_to("foreman")
	await _frames(1)
	_check(_said() == DijkhavenJobs.HARBOUR_ASK, "the dock foreman asks for help")
	await _end_scenes()
	# Talk them down: a wrong bluff, then the right one.
	world.talk_to("sailor_2")
	await _frames(1)
	_check(_said() == DijkhavenJobs.SAILOR_FEE and ui._scene_choices.size() == 4 and ui._scene_has_exit(), "the sailors: talk, darts or fight, or leave them be")
	ui._end_scene(ui._scene_choices[0]["action"])
	await _frames(2)
	_check(_said() == DijkhavenJobs.TALK_DOWN and ui._scene_choices.size() == 3, "three bluffs")
	ui._end_scene(ui._scene_choices[1]["action"])
	await _frames(2)
	_check(_said() == DijkhavenJobs.BLUFFS[1][1], "a bluff that doesn't work")
	ui._end_scene(Callable())
	await _frames(2)
	_check(_said() == DijkhavenJobs.SAILOR_AGAIN and not world.has_flag(jobs.job_flag("harbour")), "back to the sailors")
	ui._end_scene(ui._scene_choices[0]["action"])
	await _frames(2)
	ui._end_scene(ui._scene_choices[2]["action"])
	await _frames(2)
	_check(_said() == DijkhavenJobs.BLUFFS[2][1], "the quick friend: the bluff that works")
	ui._end_scene(Callable())
	await _frames(2)
	_check(_said() == DijkhavenJobs.HARBOUR_DONE, "the foreman: the crane owes them one")
	await _end_scenes()
	_check(_harbour_done("talk") and not world.folk["sailor_1"].visible, "talked down: the sailors leave, the crane for the night")
	_undo_harbour()

	# Darts: lost, left, then won in a real game.
	_check(world.folk["sailor_1"].visible, "the sailors are back for the next try")
	for result in ["lose", "", "win"]:
		world.talk_to("sailor_1")
		await _frames(1)
		ui._end_scene(ui._scene_choices[1]["action"])
		await _frames(2)
		_check(_said() == DijkhavenJobs.DARTS_OFFER, "darts for the deck")
		await _end_scenes()
		var board := _darts()
		_check(board != null and board.opponent == "Sailor", "the dart board opens against a sailor")
		if board == null:
			return
		if result == "win":
			for round in DartsGame.ROUNDS:
				for dart in DartsGame.DARTS_PER_TURN:
					board.throw_at(DartsGame.CENTER)
				for dart in DartsGame.DARTS_PER_TURN:
					board.throw_at(DartsGame.CENTER + Vector2(400, 0))
			_check(board.turn == "over" and board.result == "win" and board.last_text.contains(DijkhavenJobs.DARTS_QUIPS["win"]), "a real game won, with the sailor's own words")
		else:
			board.result = result
		board.close()
		await _frames(3)
		if result == "lose":
			_check(_said() == DijkhavenJobs.DARTS_LOST and not world.has_flag(jobs.job_flag("harbour")), "darts lost: the job stays open")
		elif result == "":
			_check(_said() == DijkhavenJobs.DARTS_LEFT and not world.has_flag(jobs.job_flag("harbour")), "darts left early: the job stays open")
		else:
			_check(_said() == DijkhavenJobs.DARTS_WON, "darts won: they keep the deal")
		await _end_scenes()
	_check(_harbour_done("darts"), "won at darts: the sailors leave")
	_undo_harbour()

	# The fight: a knockout leaves them on the deck, then the fight is won.
	world.talk_to("sailor_1")
	await _frames(1)
	ui._end_scene(ui._scene_choices[2]["action"])
	await _frames(2)
	_check(_said() == DijkhavenJobs.FIGHT_OFFER, "the sailors open a jar")
	ui._end_scene(Callable())
	await _frames(2)
	_check(jobs.fight == "harbour" and jobs.foes.size() == DijkhavenJobs.HARBOUR_FOES.size() + DijkhavenJobs.HARBOUR_LOCUSTS and not world.folk["sailor_1"].visible, "three sailors and three locusts")
	var harpoon := jobs.foes.filter(func(foe: Enemy) -> bool: return foe.enemy_id == "bugbeard_harpoon")
	_check(harpoon.size() == 1 and not bool(harpoon[0].definition.get("ranged", false)), "the hat sailor fights with a harpoon, no guns")
	await _end_scenes()
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(3)
	_check(jobs.fight == "" and _said() == DijkhavenJobs.HARBOUR_LOST and world.folk["sailor_1"].visible and not world.has_flag(jobs.job_flag("harbour")), "knocked out: the sailors stay, the job open")
	await _end_scenes()
	world.talk_to("sailor_1")
	await _frames(1)
	ui._end_scene(ui._scene_choices[2]["action"])
	await _frames(2)
	await _end_scenes()
	_beat_foes()
	await _frames(4)
	_check(_said() == DijkhavenJobs.HARBOUR_FOUGHT, "the last sailor swims for it")
	ui._end_scene(Callable())
	await _frames(2)
	_check(_said() == DijkhavenJobs.HARBOUR_DONE, "the foreman again")
	await _end_scenes()
	_check(_harbour_done("fight") and jobs.fight == "", "fought off: the sailors leave")

func _harbour_done(way: String) -> bool:
	return world.has_flag(jobs.job_flag("harbour")) and world.has_flag("dijkhaven_harbour_" + way) and world.has_flag(DijkhavenJobs.NIGHT_FLAGS["harbour"])

func _undo_harbour() -> void:
	for flag in [jobs.job_flag("harbour"), "dijkhaven_harbour_talk", "dijkhaven_harbour_darts", "dijkhaven_harbour_fight", DijkhavenJobs.NIGHT_FLAGS["harbour"]]:
		GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + flag)
	jobs.sync()

func _darts() -> DartsGame:
	for node in jobs._game_layer.get_children():
		if node is DartsGame and not node.is_queued_for_deletion():
			return node
	return null

# ---------- the duck ----------

func _duck() -> void:
	var dry: Array = []
	for point in jobs._route:
		if not jobs.wet(point):
			dry.append(point)
	_check(dry.is_empty() and jobs.wet(jobs._boat_start) and not jobs.wet(world.marker("dijk_fountain_at")), "Mevrouw's route is all water %s; the market square is not" % [dry])
	world.talk_to("innkeeper")
	await _frames(1)
	_check(_said() == DijkhavenJobs.DUCK_ASK, "the innkeeper's duck is gone")
	await _end_scenes()
	_check(world.has_flag(DijkhavenJobs.DUCK_ASKED) and world.spots["boat"].visible, "the clog boat waits at the end of the deck")
	world.use_spot("boat")
	await _frames(1)
	_check(jobs.riding and _said() == DijkhavenJobs.BOARD_LINES and world.player.global_position == jobs._boat_start, "into the clog boat")
	await _end_scenes()
	var start := world.player.global_position
	Input.action_press("move_right")
	await _frames(40)
	Input.action_release("move_right")
	_check(world.player.global_position.x > start.x + 20.0 and jobs.wet(world.player.global_position), "the boat rows along the canal")
	Input.action_press("move_up")
	await _frames(120)
	Input.action_release("move_up")
	_check(jobs.wet(world.player.global_position), "the boat never goes onto land")
	_check(world.party_donat.global_position.distance_to(world.marker("dijk_boat_at")) < 40.0, "Donat waits on the deck")
	# A save in the boat lands on the deck.
	world.capture_player_position()
	var saved := Vector2(GameState.dijkhaven_position[0], GameState.dijkhaven_position[1])
	_check(saved.distance_to(world.marker("dijk_boat_at")) < 16.0, "a save in the boat keeps the party on the deck")
	# Left behind: Mevrouw is lost and the boat comes back.
	jobs.mevrouw.position = world.player.global_position + Vector2(400, 0)
	await _frames(int(DijkhavenJobs.LOSE_SECONDS * 60.0) + 10)
	_check(not jobs.riding and _said() == DijkhavenJobs.DUCK_LOST and world.player.global_position.distance_to(world.marker("dijk_boat_at")) < 16.0, "she gets away; back on the deck")
	await _end_scenes()
	# A load in the boat ends the ride.
	world.use_spot("boat")
	await _frames(1)
	await _end_scenes()
	GameState.save_game(false)
	game._load_saved_game()
	await _frames(6)
	world = game.world as DijkhavenWorld
	jobs = world.jobs
	_check(not jobs.riding and not jobs.boat.visible and world.player.global_position.distance_to(world.marker("dijk_boat_at")) < 16.0, "a load from the boat puts them on the deck")
	# To the locks.
	world.use_spot("boat")
	await _frames(1)
	await _end_scenes()
	var last := jobs._route.size() - 1
	jobs._duck_next = last
	jobs.mevrouw.position = jobs._route[last - 1]
	world.player.global_position = jobs._route[last - 1]
	await _frames(int(jobs._route[last - 1].distance_to(jobs._route[last]) / DijkhavenJobs.DUCK_SPEED * 60.0) + 10)
	_check(_said() == DijkhavenJobs.DUCK_LOCKS and jobs.riding, "Mevrouw quacks at the lock tower")
	ui.advance_scene()
	await _frames(2)
	_check(jobs.shimmer.visible, "a Krizman's shimmer climbs the tower")
	await _end_scenes(1)
	_check(_said() == DijkhavenJobs.DUCK_BACK and not jobs.riding and world.has_flag(DijkhavenJobs.DUCK_FOUND), "back on the deck: she can smell a Krizman")
	await _end_scenes()
	world.talk_to("innkeeper")
	await _frames(1)
	_check(_said() == DijkhavenJobs.DUCK_HOME, "Mevrouw home")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag(jobs.job_flag("duck")) and world.has_flag(DijkhavenJobs.NIGHT_FLAGS["duck"]), "the duck job is done; Mevrouw for the night")
	_check(_said() == DijkhavenJobs.WORKS_OPEN_LINES, "word goes round: the engineer opens the works")
	await _end_scenes()
	_check(jobs.mevrouw.visible and jobs.mevrouw.position == world.marker("dijk_duck_home_at") and world.spots["mevrouw"].visible, "Mevrouw sits on the deck")

# ---------- the chapel ----------

func _chapel() -> void:
	world.talk_to("griet")
	await _frames(1)
	_check(_said() == DijkhavenJobs.GRIET_LINES, "Griet lays the flowers")
	await _end_scenes()
	world.talk_to("griet")
	await _frames(1)
	_check(_said() == DijkhavenJobs.GRIET_WAITING, "Griet sends them to Sander")
	await _end_scenes()
	world.talk_to("sander")
	await _frames(1)
	_check(_said() == DijkhavenJobs.SANDER_LINES, "Sander kicks them in the canal")
	ui._end_scene(Callable())
	await _frames(2)
	_check(_said() == DijkhavenJobs.CHAPEL_SETTLE, "Opto settles it")
	await _end_scenes()
	_check(world.has_flag(jobs.job_flag("chapel")) and world.has_flag(DijkhavenJobs.NIGHT_FLAGS["chapel"]), "the chapel is done; the works guards' rounds")
	world.use_spot("chapel")
	await _frames(1)
	_check(_said() == DijkhavenJobs.CHAPEL_LOOK, "two names on the step")
	await _end_scenes()

# ---------- Captain Kroon ----------

func _kroon() -> void:
	world.talk_to("kroon")
	await _frames(1)
	_check(_said() == DijkhavenJobs.KROON_ASK, "Kroon wants her smuggler found")
	await _end_scenes()
	world.talk_to("kroon")
	await _frames(1)
	_check(_said() == DijkhavenJobs.KROON_WAITING, "Kroon waits")
	await _end_scenes()
	_check(not world.spots["plant"].visible, "nothing to plant yet")
	world.talk_to("joost")
	await _frames(1)
	_check(_said() == DijkhavenJobs.JOOST_HUNTED, "Joost gives them the winding")
	await _end_scenes()
	_check(world.has_flag(DijkhavenJobs.WINDING) and world.spots["plant"].visible, "the rowing boat under the pier")
	world.talk_to("kroon")
	await _frames(1)
	_check(_said() == DijkhavenJobs.KROON_WHO and ui._scene_choices.size() == 3 and ui._scene_has_exit(), "before planting: Joost or the tower")
	await _end_scenes()
	world.use_spot("plant")
	await _frames(1)
	_check(_said() == DijkhavenJobs.PLANT_LINES, "the winding goes under the rope")
	await _end_scenes()
	_check(world.has_flag(DijkhavenJobs.PLANTED) and not world.spots["plant"].visible, "planted")
	for way in ["joost", "framed", "krizmani"]:
		world.talk_to("kroon")
		await _frames(1)
		_check(ui._scene_choices.size() == 4 and ui._scene_has_exit(), "Kroon: Joost, the sailors' boat, or the tower")
		ui._end_scene(ui._scene_choices[["joost", "framed", "krizmani"].find(way)]["action"])
		await _frames(2)
		var lines: Array = {"joost": DijkhavenJobs.KROON_JOOST, "framed": DijkhavenJobs.KROON_FRAMED, "krizmani": DijkhavenJobs.KROON_TOWER}[way]
		_check(_said() == lines, "Kroon's hunt: %s" % way)
		await _end_scenes()
		var night: String = DijkhavenJobs.NIGHT_FLAGS["kroon_" + way]
		_check(world.has_flag(jobs.job_flag("kroon")) and world.has_flag("dijkhaven_kroon_" + way) and world.has_flag(night), "%s: the job done, %s" % [way, night])
		if way == "joost":
			_check(world.has_flag(DijkhavenJobs.JOOST_HIDING) and not world.folk["joost"].visible and world.folk["joost_lasta"].visible, "Joost got out by the window and hides at the Lasta")
			_check(world.has_flag(DijkhavenWorld.JOOST_FLAG) and not world.has_flag(DijkhavenJobs.NIGHT_FLAGS["kroon_krizmani"]), "part 1 stays done")
			world.talk_to("joost_lasta")
			await _frames(1)
			_check(_said() == DijkhavenJobs.JOOST_LASTA_TALKS[0], "Joost, cold, in the Lasta's hold")
			await _end_scenes()
			world.talk_to("veki")
			await _frames(1)
			_check(_said() == DijkhavenJobs.VEKI_JOOST, "Veki has put him in the hold")
			await _end_scenes()
			# A load keeps him at the Lasta.
			world.capture_player_position()
			GameState.save_game(false)
			game._load_saved_game()
			await _frames(6)
			world = game.world as DijkhavenWorld
			jobs = world.jobs
			_check(world.folk["joost_lasta"].visible and not world.folk["joost"].visible, "a load keeps Joost at the Lasta")
		elif way == "krizmani":
			_check(not world.has_flag(DijkhavenJobs.NIGHT_FLAGS["kroon_joost"]), "the tower gives the police on the dyke, not the pass")
		for flag in [jobs.job_flag("kroon"), "dijkhaven_kroon_" + way, night, DijkhavenJobs.JOOST_HIDING]:
			if way != "krizmani":
				GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + flag)
		jobs.sync()

func _warning() -> void:
	_check(world.story_status_text().contains("Joost wants a word at the Wet Duck"), "the status sends them to Joost")
	world.talk_to("joost")
	await _frames(1)
	var lines := jobs.joost_warning()
	_check(_said() == lines and lines.has(DijkhavenJobs.JOOST_WARNING_DUCK), "Joost: men in grey asked about four foreigners, and Mevrouw shouted at them")
	await _end_scenes()
	_check(world.has_flag(DijkhavenJobs.WARNED_FLAG) and world.story_status_text().contains("asking about four foreigners"), "the warning is kept; the status says so")
	world.talk_to("joost")
	await _frames(1)
	_check(_said() != lines, "Joost tells it once")
	await _end_scenes()
	world.talk_to("kroon")
	await _frames(1)
	_check(_said() != DijkhavenJobs.KROON_WARNING, "Kroon doesn't repeat it")
	await _end_scenes()
	# With Joost hiding at the Lasta, Kroon tells it instead.
	var flags := GameState.defeated_persistent_enemies
	flags.erase(PhoenixWorld.FLAG_PREFIX + DijkhavenJobs.WARNED_FLAG)
	flags.erase(PhoenixWorld.FLAG_PREFIX + DijkhavenJobs.KROON_ASKED)
	flags.append(PhoenixWorld.FLAG_PREFIX + DijkhavenJobs.JOOST_HIDING)
	_check(world.story_status_text().contains("Captain Kroon at the West Gate wants a word"), "with Joost hiding, the status sends them to Kroon")
	world.talk_to("kroon")
	await _frames(1)
	_check(_said() == DijkhavenJobs.KROON_WARNING, "Kroon: men in grey read her gate book and asked about four foreigners")
	await _end_scenes()
	_check(world.has_flag(DijkhavenJobs.WARNED_FLAG), "Kroon's warning is kept")
	flags.erase(PhoenixWorld.FLAG_PREFIX + DijkhavenJobs.JOOST_HIDING)
	jobs.sync()

func _banned_words() -> void:
	var found: Array = []
	for path in ["res://scripts/world/dijkhaven_jobs.gd", "res://scripts/world/dijkhaven_world.gd", "res://tools/create_dijkhaven_jobs_art.py"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["killers", "execute", "execution"]:
			if text.contains(word):
				found.append("%s in %s" % [word, path])
	_check(found.is_empty(), "no banned words %s" % [found])

# ---------- helpers ----------

func _locusts() -> int:
	var count := 0
	for foe in jobs.foes:
		if is_instance_valid(foe) and foe.enemy_id == "dijk_locust" and foe.health > 0:
			count += 1
	return count

func _beat_foes() -> void:
	for foe in jobs.foes.duplicate():
		if is_instance_valid(foe) and foe.health > 0:
			foe.take_damage(100000, foe.global_position)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

## Ends the scene playing, and the ones it leads to, up to `count` of them.
func _end_scenes(count: int = 12) -> void:
	for i in count:
		if ui.scene_playing():
			ui._end_scene(Callable())
		await get_tree().process_frame

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("dijkhaven_jobs_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
