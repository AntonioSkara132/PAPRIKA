extends Node

## Mašnica's game (MasnicaGame), from the tavern on the night of the coil:
##  - "Wait for the night" only once the works are open and the warning heard; Donat is gone, the
##    ribbon, who is still about, everybody has something to say; a load keeps all of it;
##  - round 1: tags, notes, a wrong present (bow, trap, new puzzle), leaving and coming back,
##    three bows, a knockout in a trap, then the right present;
##  - round 2: one question only, Opto tied in the second trap, then the right present;
##  - round 3: Donat goes over into the seat at the swap behind it, the presents on the floor are
##    all empty, the steps point only at the seat; then the seat;
##  - the last fight: the linked present opens her, wrong ones are traps, the three parts, a
##    knockout keeps the part, Donat loose, the hiding, the end;
##  - no banned words.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var world: DijkhavenWorld
var jobs: DijkhavenJobs
var fun: MasnicaGame
var failures := 0
var checks := 0

static func set_flags(before_warning: bool = false) -> void:
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	var flags := GameState.defeated_persistent_enemies
	for flag in [PhoenixFleetHome.HOME_FLAG, PhoenixFleetHome.WON_FLAG, FlagshipWorld.DONE_FLAG, PhoenixAftermath.HOME_FLAG, PhoenixAftermath.PLAN_FLAG,
			CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG,
			KrizmaniRockWorld.LANDED_FLAG, KrizmaniRockWorld.AMBUSH_FLAG, KrizmaniRockWorld.DONE_FLAG, KrizmaniRockWorld.FLOWN_FLAG,
			DijkhavenWorld.LANDED_FLAG, DijkhavenWorld.GATE_FLAG, "dijkhaven_cover_skamp", DijkhavenWorld.JOOST_FLAG,
			"dijkhaven_job_mill", "dijkhaven_job_harbour", "dijkhaven_job_duck", DijkhavenJobs.NIGHT_FLAGS["mill"], DijkhavenJobs.NIGHT_FLAGS["harbour"], DijkhavenJobs.NIGHT_FLAGS["duck"],
			DijkhavenJobs.MILL_ASKED, DijkhavenJobs.HARBOUR_ASKED, DijkhavenJobs.DUCK_ASKED, DijkhavenJobs.DUCK_FOUND, DijkhavenJobs.WORKS_FLAG] + ([] if before_warning else [DijkhavenJobs.WARNED_FLAG]):
		if not flags.has(PhoenixWorld.FLAG_PREFIX + String(flag)):
			flags.append(PhoenixWorld.FLAG_PREFIX + String(flag))

func _ready() -> void:
	get_tree().create_timer(400.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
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
	set_flags(true)
	GameState.max_health = 400
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(6)
	await _end_scenes()
	_take_world()
	await _night()
	await _round_1()
	await _round_2()
	await _round_3()
	await _finale()
	await _coil()
	_banned_words()
	_finish()

func _take_world() -> void:
	world = game.world as DijkhavenWorld
	jobs = world.jobs
	fun = world.presents
	fun.rng.seed = 7

func _reload() -> void:
	world._save()
	game._load_saved_game()
	await _frames(6)
	_take_world()

func _night() -> void:
	var day: AudioStreamPlayer = game.music
	_check(day != null and day.playing and day.stream.resource_path.ends_with("/dijkhaven.ogg") and day.stream.loop, "day theme loops")
	_check(not world.spots["night"].visible, "no night before the warning")
	world.set_flag(DijkhavenJobs.WARNED_FLAG)
	jobs.sync()
	_check(world.spots["night"].visible and world.story_status_text().contains("wait for the night"), "then it can be waited for, and the status says where")
	world.enter("inn", "inn_door_at")
	_check(await _walk_to(world.spots["night"].global_position), "walk from the tavern door to the middle table")
	_press_interact(world.spots["night"], "wait at the middle table")
	await _frames(1)
	_check(_said() == MasnicaLines.NIGHT_ASK, "a choice first")
	_check(game.music == day, "the tavern keeps the day theme playing")
	ui._end_scene(Callable())
	_check(not fun.night(), "not yet: nothing happens")
	fun.start_night()
	await _frames(1)
	await _frames(1)
	_check(game.music == null, "the day theme fades at night")
	_check(fun.night() and ui.scene_playing() and not fun.donat_away(), "Donat is still at the table when it begins")
	for i in 4:
		ui.advance_scene()
	_check(fun.donat_away() and not world.party_donat.visible, "and gone when the beer is flat")
	await _end_scenes()
	_check(not world.party.playable(world.party_donat) and not world.party.select(1) and jobs._companions().size() == 1, "nobody can be in Donat's body, and he isn't in the fights")
	_check(fun._trail.size() > 8, "a ribbon with bows leads to the shop (%d)" % fun._trail.size())
	var about: Array = world.folk.keys().filter(func(id: String) -> bool: return world.folk[id].visible)
	for id: String in about:
		if id == "joost_lasta":
			continue
		_check(MasnicaLines.NIGHT_TALKS.has(id), "%s has something to say at night" % id)
		world.talk_to(id)
		await _frames(1)
		_check(ui.scene_playing(), "%s says it" % id)
		await _end_scenes()
	_check(not about.has("masnica") and not about.has("sailor_1") and about.has("lamplighter") and about.has("joost"), "who is still about: %s" % [about])
	world.party_opto.talk.call()
	await _frames(1)
	_check(_said() == MasnicaLines.OPTO_STREET[0], "Opto on the ribbon")
	await _end_scenes()
	world.enter("dijk", "dijk_tavern_at")
	_check(float(world.night_material.get_shader_parameter("night")) == 1.0 and fun._glow_layer.visible, "it is dark in the city")
	await _reload()
	_check(fun.night() and fun.donat_away() and not world.party_donat.visible and world.area == "dijk" and fun._trail.size() > 8, "a load keeps the night")
	_check(world.story_status_text().contains("ribbon"), "the status: %s" % world.story_status_text())
	world.use_spot("gifts")
	await _frames(1)
	_check(world.area == "wrap" and _said()[0] == MasnicaLines.INTRO[0] and fun.her.visible, "the ribbon leads into her room")
	await _frames(1)
	_check(game.music != null and game.music.playing and game.music.stream.resource_path.ends_with("/masnica.ogg") and game.music.stream.loop, "music box loops in the packing room")
	await _end_scenes()
	_check(fun.laid == 1 and fun.boxes.size() == 5 and fun.boxes[0].mode == "game", "five presents")

func _choices() -> Array:
	return ui._scene_choices.map(func(choice: Dictionary) -> String: return choice["label"])

func _knock_out() -> void:
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(4)

func _wrong_box() -> int:
	return (int(fun.puzzle["answer"]) + 1) % fun.boxes.size()

func _round_1() -> void:
	# The player stands right by every present: each one is offered.
	for box in fun.boxes:
		world.player.global_position = box.global_position + Vector2(0, 14)
		world.player._update_nearest_interactable()
		_check(world.player._current_interactable == box, "the %s present can be used" % box.paper)
	fun.use_box(fun.boxes[2])
	await _frames(1)
	_check(_said()[0][1].contains(MasnicaPuzzles.says(fun.puzzle["tags"][2], fun.names)) and _choices().size() == 3, "its tag, and open, knock, leave")
	await _end_scenes()
	world.party_opto.talk.call()
	await _frames(1)
	_check(_choices().size() == 3, "Opto offers his notes")
	await _end_scenes()
	var sheet := fun.open_notes()
	await _frames(2)
	_check(sheet.line(2).contains(MasnicaPuzzles.says(fun.puzzle["tags"][2], fun.names)) and sheet.line(0) == "(not read yet)" and sheet.heading().contains("of the five tags"), "the notes: %s / %s" % [sheet.heading(), sheet.line(2)])
	sheet.mark(2)
	_check(fun.marks[2] == "true" and world.player.ui_is_open(), "a mark on the notes")
	sheet.close()
	await _frames(2)
	for ask in ["where", "seat"]:
		world.use_spot("presents_her")
		await _frames(1)
		_check(_choices().size() == 5, "she can be asked")
		await _end_scenes()
	var first := fun.puzzle.duplicate(true)
	var full := GameState.health
	fun.open_box(_wrong_box())
	await _frames(1)
	_check(fun.bows == 1 and fun.wrong_count() == 1 and is_instance_valid(fun._bow_mark), "a wrong present: a bow")
	await _end_scenes(1)
	_check(jobs.fight == MasnicaGame.TRAP and jobs.foes.size() == 2 and fun.wrapped_now(world.player) and GameState.health == full, "and a trap: two of them bite, the player is in ribbon")
	_check(world.movement_factor(Vector2.ZERO, world.player) == 0.0, "who can't walk")
	for i in MasnicaGame.RIBBON_PRESSES:
		fun.press_ribbon()
	_check(not fun.wrapped_now(world.player) and world.movement_factor(Vector2.ZERO, world.player) == 1.0, "until it's torn")
	await _frames(120)
	_check(jobs.fight == MasnicaGame.TRAP and GameState.health > 0, "the trap goes on")
	_beat_foes()
	await _frames(4)
	await _end_scenes()
	_check(jobs.fight == "" and fun.laid == 1 and fun.puzzle != first and fun.boxes[0].mode == "game" and fun.bows == 1, "beaten: new tags, the bow stays")
	world.use_spot("wrap_out")
	await _frames(1)
	_check(world.area == "dijk" and fun.boxes.is_empty(), "they can leave")
	world.use_spot("gifts")
	await _end_scenes()
	_check(fun.laid == 1 and fun.bows == 1, "and come back, bow and all")
	await _reload()
	await _end_scenes()
	_check(world.area == "wrap" and fun.laid == 1 and fun.boxes.size() == 5, "a load in the room lays the round again")
	# Her seat, three times over.
	for i in 3:
		fun.open_seat()
		await _frames(1)
		if i == 2:
			_check(fun.bows == 3, "three bows")
		await _end_scenes()
	_check(fun.bows == 0 and fun.laid == 1 and GameState.health == int(GameState.max_health / 2.0) and fun.boxes[0].mode == "game", "three bows: wrapped, half health, the round again")
	fun.open_box(_wrong_box())
	await _end_scenes(2)
	_check(jobs.fight == MasnicaGame.TRAP, "a trap again")
	await _knock_out()
	await _end_scenes()
	_check(jobs.fight == "" and fun.bows == 0 and fun.laid == 1 and GameState.health == int(GameState.max_health / 2.0), "a knockout in a trap wraps them too")
	GameState.restore_health()
	fun.open_box(fun.puzzle["answer"])
	await _frames(1)
	_check(_said() == [["", "The lid comes off, and Donat sits up."]] + MasnicaLines.FOUND_1.slice(1, 3) + [["", MasnicaLines.FOUND_1[3][1]]] and fun.boxes[fun.puzzle["answer"]].guest.visible, "the right one: Donat")
	await _end_scenes()
	_check(world.has_flag(MasnicaGame.ROUND_FLAG % 1) and fun.laid == 2 and fun.boxes.size() == 6, "round 2")

func _round_2() -> void:
	fun.use_box(fun.boxes[0])
	await _frames(1)
	_check(_choices().size() == 4 and _said()[0][1].contains("ribbon"), "a present of round 2 can be asked")
	await _end_scenes()
	var left: Array = fun.puzzle["left"]
	fun.ask(left[0], "other")
	await _frames(1)
	var yes: bool = _said()[1][1] == MasnicaLines.YES
	await _end_scenes()
	_check(not yes == (int(fun.puzzle["answer"]) == int(left[0])), "the right question tells where he is")
	var asked := fun.asked.duplicate()
	fun.ask(left[1], "inside")
	_check(fun.asked == asked and fun.open_notes().asked_text().contains("Asked the"), "only one question")
	fun.notes.close()
	await _frames(2)
	for i in 2:
		fun.open_box(_wrong_box())
		await _end_scenes(2)
		_check(jobs.fight == MasnicaGame.TRAP and jobs.foes.size() == 2 + i, "trap %d" % (i + 1))
		if i == 1:
			_check(fun._opto_tied and world.spots["cut_opto"].visible and not world.party.playable(world.party_opto), "Opto is tied")
			var where := world.party_opto.global_position
			await _frames(60)
			_check(world.party_opto.global_position.distance_to(where) < 1.0, "and stays where he is")
			world.use_spot("cut_opto")
			_check(not fun._opto_tied and world.party.playable(world.party_opto), "until he's cut loose")
		_beat_foes()
		await _frames(4)
		await _end_scenes()
		_check(jobs.fight == "" and fun.laid == 2 and fun.asked.is_empty(), "a new puzzle and a new question")
	fun.open_box(fun.puzzle["answer"])
	await _frames(1)
	await _end_scenes(3)
	_check(world.has_flag(MasnicaGame.ROUND_FLAG % 2) and fun.laid == 3 and fun.bows == 0, "round 3, the bows are gone")

func _round_3() -> void:
	for turn in 2:
		await _end_scenes(3)
		_check(fun.boxes.size() == 7 and fun.shuffling and fun.boxes[0].mode == "", "seven presents on the move")
		_check(not fun.seat_holes.visible, "no holes in the seat yet")
		var switched := false
		var behind := 0
		var slid := true
		var bounced := false
		for i in 1200:
			await _frames(1)
			var tracked := fun.boxes[fun.hidden_in]
			if not fun.in_seat and tracked.look.position.y != 0.0:
				slid = false
			if fun.in_seat and tracked.look.position.y < -2.0:
				bounced = true
			if fun.in_seat and not switched:
				switched = true
				_check(tracked.position.distance_to(fun.at(MasnicaGame.BEHIND)) < 14.0 and tracked.z_index < fun.seat_body.z_index, "he changes over while his present is behind the seat")
			if not fun.shuffling:
				break
		_check(switched and slid and not fun.shuffling and fun.seat_holes.visible, "his present slid until then; the seat has holes")
		if not bounced:
			print("note: his empty present did not move again")
		var spots: Array = fun.boxes.map(func(box: GiftBox) -> Vector2: return box.position)
		for slot in fun._slots:
			_check(spots.any(func(p: Vector2) -> bool: return p.distance_to(slot) < 0.5), "a present lies on every place")
		await _end_scenes()
		_check(fun.boxes[0].mode == "game", "the presents can be used again")
		# Every present on the floor is empty; the steps fit the seat and no present.
		var opened: Array = []
		for k in (3 if turn == 0 else 2):
			var number := k if k != fun.hidden_in else 6
			if k == 0:
				number = fun.hidden_in
			fun.open_box(number)
			opened.append(number)
			await _frames(1)
			_check(fun.steps.has(number) and ui.scene_playing(), "empty, %d steps" % fun.steps[number])
			if k < 2:
				await _end_scenes(2)
				_check(jobs.fight == MasnicaGame.TRAP, "a trap in round 3")
				_beat_foes()
				await _frames(4)
				await _end_scenes()
				_check(fun.laid == 3 and fun.boxes[number].opened and fun.boxes[number].mode == "" and not fun.shuffling, "the presents stay as they are")
			else:
				await _end_scenes(2)
		if turn == 0:
			_check(fun.steps.is_empty() and not fun.in_seat, "three bows: he is hidden again")
		else:
			var fits: Array = fun.boxes.filter(func(box: GiftBox) -> bool: return fun.steps.keys().all(func(from: int) -> bool: return roundi(box.position.distance_to(fun.boxes[from].position) / MasnicaGame.STEP) == int(fun.steps[from])))
			_check(fits.is_empty(), "no present on the floor fits the steps")
	fun.open_seat()
	await _frames(1)
	_check(_said() == [["You", "Open the one you're sitting on."]] + MasnicaLines.FOUND_3.slice(1).map(func(l: Array) -> Array: return ["" if String(l[0]).begins_with("*") else l[0], l[1]]), "the seat")
	await _end_scenes(1)
	_check(jobs.fight == MasnicaGame.FINALE and fun.wrong_count() == 3, "the last fight, with everything they got wrong")

func _finale() -> void:
	await _reload()
	await _frames(2)
	_check(jobs.fight == MasnicaGame.FINALE and jobs._fight_held and fun.part == 1, "a load goes back to the last fight")
	_check(_said()[0] == MasnicaLines.FINALE_BACK[0], "she is waiting")
	await _end_scenes()
	_check(not jobs._fight_held and fun.boxes.size() == 6 and jobs._standing() == 4 and fun._tied.visible and not world.party_donat.visible, "six presents, three biting ones, Donat on the wall")
	_kill_snappers()
	var boss := fun.boss
	boss.take_damage(200, Vector2.ZERO)
	_check(boss.health == boss.max_health, "nothing gets through the paper")
	# Part 1: count how often each present hops in the same frame as she does.
	var same := {}
	var hops := [0]
	boss.hopped.connect(func() -> void:
		hops[0] += 1
		for box in fun.boxes:
			if box.index == fun.link:
				same[box.index] = int(same.get(box.index, 0)) + 1)
	for i in 600:
		await _frames(1)
		GameState.restore_health()
	_check(hops[0] >= 3 and same.size() == 1, "she hops (%d in ten seconds), and one present with her" % hops[0])
	var wrong := (fun.link + 1) % 6
	fun.cut(fun.boxes[wrong])
	_check(boss.mode == "wrapped" and (fun._snapper_count() > 0 or fun._wraps.size() > 0) and fun._cut_wait > 0.0, "a wrong ribbon is a trap")
	fun._unwrap(null)
	_kill_snappers()
	await _wait_cut()
	fun.cut(fun.boxes[fun.link])
	_check(boss.mode == "open", "the right one opens her")
	boss.take_damage(50, Vector2.ZERO)
	_check(boss.health < boss.max_health and boss.health > boss.max_health - 60, "and she can be hurt")
	await _frames(int(60 * (MasnicaBoss.OPEN_SECONDS + 0.3)))
	_check(boss.mode == "wrapped", "until she has wrapped herself up again")
	await _knock_out()
	await _end_scenes()
	boss = fun.boss
	_check(fun.part == 1 and jobs.fight == MasnicaGame.FINALE and boss.health == boss.max_health, "a knockout starts part 1 again")
	_kill_snappers()
	await _open_her()
	boss.take_damage(5000, Vector2.ZERO)
	await _frames(2)
	_check(fun.part == 2 and boss.health == 720 and jobs._fight_held, "a third of her, no more; part 2")
	await _end_scenes()
	await _knock_out()
	await _end_scenes()
	boss = fun.boss
	_check(fun.part == 2 and boss.health == 720, "a knockout starts part 2 again")
	_kill_snappers()
	await _open_her()
	boss.take_damage(5000, Vector2.ZERO)
	await _frames(2)
	await _end_scenes()
	_check(fun.part == 3 and boss.health == 360 and fun.loose and world.party_donat.visible and not fun._tied.visible, "part 3: Donat is loose, also when the scene is closed early")
	_check(not world.teams.entry_of(world.party_donat).is_empty() and world.party_donat.is_physics_processing(), "and fights")
	await _knock_out()
	await _end_scenes()
	boss = fun.boss
	_check(fun.part == 3 and fun.loose and world.party_donat.visible and boss.health == 360, "a knockout keeps him loose")
	# The first hiding runs out; the second one is cut.
	var seen := {}
	for i in 60 * 40:
		await _frames(1)
		GameState.restore_health()
		_kill_snappers()
		if fun.hiding != "" and not seen.has(fun.hiding):
			seen[fun.hiding] = true
			if fun.hiding == "moving":
				_check(boss.mode == "boxed" and not boss.visible, "she is in a present")
		if fun.hiding == "resting" and seen.has("waiting"):
			break
	_check(seen.has("waiting") and boss.mode == "wrapped" and boss.visible, "too slow: out she comes, wrapped")
	for i in 60 * 40:
		await _frames(1)
		GameState.restore_health()
		if fun.hiding == "waiting":
			break
	_kill_snappers()
	fun.cut(fun.boxes[fun.link])
	_check(boss.mode == "open" and boss.visible, "in time: her paper is open")
	var gold := GameState.gold
	boss.take_damage(5000, Vector2.ZERO)
	await _frames(3)
	_check(ui.scene_playing() and _said()[0] == MasnicaLines.WON[0], "beaten")
	await _end_scenes()
	_check(world.has_flag(MasnicaGame.DONE_FLAG) and jobs.fight == "" and GameState.gold == gold + MasnicaGame.PURSE and fun._down.visible, "she's wrapped; the purse is theirs")
	_check(world.party_donat.visible and world.party.playable(world.party_donat) and fun._trail.is_empty(), "Donat is back, the ribbon is gone")
	world.use_spot("wrap_out")
	await _frames(2)
	_check(world.area == "dijk", "out")
	_check(game.music == null, "music box stops after the game")
	world.use_spot("gifts")
	await _frames(1)
	_check(_said() == MasnicaLines.AFTER_DOOR, "her shutters are down")
	await _end_scenes()
	await _reload()
	_check(fun.done() and world.party_donat.visible and world.story_status_text().contains("third bench"), "a load after it: %s" % world.story_status_text())
	for id: String in world.folk:
		if world.folk[id].visible:
			world.talk_to(id)
			await _frames(1)
			_check(ui.scene_playing(), "%s talks afterwards" % id)
			await _end_scenes()
	for man in [world.party_donat, world.party_opto]:
		man.talk.call()
		await _frames(1)
		_check(ui.scene_playing(), "%s talks afterwards" % man.name)
		await _end_scenes()

func _walk_to(target: Vector2) -> bool:
	var actor := world.party.controlled_actor()
	var grid := AStarGrid2D.new()
	var tile := Vector2(4, 4)
	grid.region = Rect2i(Vector2i((world.area_rect.position / tile).floor()), Vector2i((world.area_rect.size / tile).ceil()))
	grid.cell_size = tile
	grid.offset = tile * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var start := Vector2i((actor.global_position / tile).floor())
	var end := Vector2i((target / tile).floor())
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var cell := Vector2i(x, y)
			if cell != start and actor.test_move(Transform2D(0.0, grid.get_point_position(cell)), Vector2.ZERO, null, 0.2, true):
				grid.set_point_solid(cell, true)
	var path := grid.get_point_path(start, end, true)
	if path.is_empty():
		return false
	var actions := ["move_left", "move_right", "move_up", "move_down"]
	for point in path:
		for attempt in 30:
			var offset: Vector2 = point - actor.global_position
			if offset.length() <= 3.2:
				break
			var step := (offset / 3.0).limit_length()
			var strengths := [-step.x, step.x, -step.y, step.y]
			for i in actions.size():
				if strengths[i] > 0.0:
					Input.action_press(actions[i], strengths[i])
				else:
					Input.action_release(actions[i])
			await _frames(1)
		if actor.global_position.distance_to(point) > 3.2:
			print("Could not walk from %s to %s on the way to %s" % [actor.global_position, point, target])
			break
	for action in actions:
		Input.action_release(action)
	if actor.global_position.distance_to(target) >= Player.INTERACTION_DISTANCE:
		print("Walk stopped at %s, target %s (path from %s to %s)" % [actor.global_position, target, path[0], path[-1]])
		return false
	return true

func _press_interact(target: Node2D, step: String) -> void:
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == target, "%s: correct interaction prompt, got %s" % [step, world.player._current_interactable])
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	Input.parse_input_event(event)
	event = InputEventAction.new()
	event.action = "interact"
	Input.parse_input_event(event)

func _coil() -> void:
	var works: Node2D = world.spots["works"]
	_check(await _walk_to(works.global_position), "walk through town to the engine works after Mašnica")
	_press_interact(works, "take the coil at the works")
	await _frames(1)
	_check(_said() == DijkhavenJobs.COIL_GET_LINES, "pickup scene at the works")
	await _end_scenes()
	_check(jobs.has(DijkhavenJobs.COIL_TAKEN_FLAG) and not jobs.has(DijkhavenJobs.COIL_INSTALLED_FLAG) and not jobs.has(DijkhavenJobs.BLOCKADE_FLAG), "only pickup is recorded")
	_check(world.story_status_text().contains("Carry the coil to Veki"), "HUD directs the player to Veki")
	_check(await _walk_to(world.veki.global_position), "walk from the works to Veki at the landing")
	_press_interact(world.veki, "give Veki the coil")
	await _frames(1)
	_check(_said() == DijkhavenJobs.COIL_INSTALL_LINES, "Veki fits the coil before departure")
	await _end_scenes()
	_check(jobs.has(DijkhavenJobs.COIL_INSTALLED_FLAG) and not jobs.has(DijkhavenJobs.BLOCKADE_FLAG), "fitting it does not start the engine or the blockade")
	_check(world.story_status_text().contains("ready to leave"), "HUD tells the player how to depart")
	await _reload()
	_check(jobs.has(DijkhavenJobs.COIL_INSTALLED_FLAG) and not jobs.has(DijkhavenJobs.BLOCKADE_FLAG), "reload keeps the fitted coil without starting departure")
	_press_interact(world.veki, "tell Veki to depart")
	await _frames(1)
	var lines := _said()
	_check(lines == DijkhavenJobs.COIL_DEPART_LINES, "departure includes the blast, survival check and Greblo's warning in order")
	if lines == DijkhavenJobs.COIL_DEPART_LINES:
		var ship := world._lasta_sprite()
		_check(is_instance_valid(ship), "departure animates the map's Lasta sprite")
		var moored := ship.position if is_instance_valid(ship) else Vector2.ZERO
		_check(not is_instance_valid(world.find_child("LastaEngineBlast", true, false)) and not world.coil_greblo.visible, "the ship and landing stay quiet until Veki starts the engine")
		for i in range(1, lines.size()):
			ui.advance_scene()
			await _frames(1)
			match i:
				1:
					await _frames(42)
					_check(is_instance_valid(ship) and ship.position.y < moored.y - 15.0, "the Lasta lifts before the explosion")
				3:
					_check(is_instance_valid(world.find_child("LastaEngineBlast", true, false)) and not world.coil_greblo.visible, "departure sets off a visible blast before Greblo appears")
					await _frames(8)
					await _shot("blast")
					await _frames(10)
					_check(is_instance_valid(ship) and ship.position.is_equal_approx(moored), "the Lasta falls back to the quay")
				10:
					_check(world.veki.visible, "Veki is still at the landing when Donat carries her out")
				12:
					_check(world.coil_greblo.is_visible_in_tree() and ui._scene_lines[i]["focus"] == world.coil_greblo, "Greblo appears and delivers the warning in person")
					await _frames(18)
					await _shot("greblo")
				14:
					_check(not world.veki.visible, "the Krizmani carry Veki away")
	ui.advance_scene()
	await _frames(2)
	_check(jobs.has(DijkhavenJobs.BLOCKADE_FLAG) and world.story_status_text().contains("surrender"), "departure ends with the ultimatum objective")
	_check(ui.scene_playing() and _said() == CruiserBrig.ULTIMATUM and ui.scene_buttons.get_child_count() == 2, "Greblo waits for the answer: surrender or refuse")
	await _end_scenes()
	await _reload()
	_check(not world.veki.visible, "after a reload Veki is not at the landing")
	_check(ui.scene_playing() and _said() == CruiserBrig.ULTIMATUM, "after a reload Greblo asks again")
	await _end_scenes()

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/%s.png" % name)

func _wait_cut() -> void:
	for i in 400:
		await _frames(1)
		GameState.restore_health()
		if fun._cut_wait <= 0.0 and fun.boxes.all(func(box: GiftBox) -> bool: return not box.snipped):
			return

func _open_her() -> void:
	await _wait_cut()
	fun.cut(fun.boxes[fun.link])

func _kill_snappers() -> void:
	for foe in jobs.foes:
		if is_instance_valid(foe) and foe != fun.boss and foe.health > 0:
			foe.take_damage(100000, foe.global_position)

func _banned_words() -> void:
	var found: Array = []
	for path in ["res://scripts/world/masnica_game.gd", "res://scripts/world/masnica_lines.gd", "res://scripts/actors/masnica_boss.gd", "res://scripts/ui/masnica_notes.gd", "res://scripts/world/masnica_puzzles.gd"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["killers", "execute", "execution"]:
			if text.contains(word):
				found.append("%s in %s" % [word, path])
	_check(found.is_empty(), "no banned words %s" % [found])

func _beat_foes() -> void:
	for foe in jobs.foes.duplicate():
		if is_instance_valid(foe) and foe.health > 0:
			foe.take_damage(100000, foe.global_position)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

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
	print("masnica_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
