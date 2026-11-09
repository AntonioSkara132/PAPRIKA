extends Node

## Bavarin, split up inside the wall: the fixed bombs (the MC's on Martin's
## ship, Donat's on the escort), the fence round the pads with its shut gate
## and the lever inside, and Donat's way in through the alley behind Hangar 2.
## Walking him past the alley guard or the two pad guards gets him seen
## whenever he starts; a Glitching dash timed to the gap gets him through,
## since nobody sees him mid-dash. Set BAVARIN_DASH_TIMES=1 to print the pad
## guards' timetable.

const STEP := 1.0 / 60.0
const WALK := 92.0
## Where Donat waits for the gap: just below the pad guards' cones in the alley.
const PAD_EDGE_Y := 281.0

var game: Node
var world: BavarinWorld
var ui: GameUI
var failures := 0
## While set, _run_path keeps going after Donat would be caught and only
## records in last_peak how long he was in sight, counting the wear-off as
## BavarinWorld.step_stealth does.
var measuring := false
var last_peak := 0.0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Bavarin tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG,
			"bavarin_bombs_given", "bavarin_davor_located"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("bavarin")
	await get_tree().process_frame
	world = game.world as BavarinWorld
	_check(world != null and world.tiled_loader.map_loaded, "Bavarin loads")
	if world == null:
		_finish()
		return
	ui.cancel_scene()
	world.climb_wall(true)
	_check(_scene_texts().contains("That fence has a lever on the inside. I'll get round and open it. You wait."), "Donat states the plan when they split up")
	ui.cancel_scene()
	_check(world.splitting() and world.story_status_text().contains("Shift"), "the status mentions Donat's dash on Shift")

	_check_post_guards()
	await _check_gate_shut()
	_check_alley()
	_check_pad_guards()
	await _check_hints()
	await _check_lever_and_bombs()
	await _check_real_dash()
	await _check_old_saves()
	_finish()

func _post(marker_name: String) -> BavarinWorld.BavarinSentry:
	for sentry: BavarinWorld.BavarinSentry in world.sentries:
		if String(sentry.name) == marker_name.to_pascal_case():
			return sentry
	return null

func _check_post_guards() -> void:
	_check(world.sentries.size() == 9, "six sentries on routes and three guards at posts")
	var alley := _post("alley_guard")
	_check(alley != null and alley.global_position == world.marker("alley_guard") and alley.looking().is_equal_approx(Vector2.UP), "the alley guard looks up the alley")
	_check(_post("pad_guard_0") != null and _post("pad_guard_1") != null, "two guards on the escort's pad")
	# The sandstorm does not shorten the post guards' cones.
	world.storm_time = BavarinWorld.SANDSTORM_CALM + BavarinWorld.SANDSTORM_WARN + 1.0
	_check(world.storm_phase() == "gust" and world.sentry_reach(alley) == 90.0 and world.sentry_reach(world.sentries[0]) < 90.0, "the guards on Donat's way stand out of the wind")
	world.storm_time = 0.0
	# Mid-dash Donat is not seen.
	_park()
	world._grace = 0.0
	world.donat_fighter.global_position = alley.global_position + Vector2(0, -40)
	_check(world.seen_by() == alley.name and world.spotted == world.donat_fighter, "Donat walking in the alley guard's cone is seen")
	world.donat_fighter._dash_left = 10.0
	_check(world.seen_by() == "", "Donat mid-dash in the same place is not")
	world.donat_fighter._dash_left = 0.0
	# Not in a searchlight either.
	var light: BavarinWorld.BavarinSearchlight = world.searchlights[2]
	world.donat_fighter.global_position = light.spot
	world.player.global_position = world.marker("arrival")
	_check(world.seen_by() == "searchlight", "a searchlight finds Donat standing")
	world.donat_fighter._dash_left = 10.0
	_check(world.seen_by() == "", "but not mid-dash")
	world.donat_fighter._dash_left = 0.0
	_park()

## Puts both bodies at the start inside the wall, out of sight.
func _park() -> void:
	world.player.global_position = world.marker("arrival")
	world.donat_fighter.global_position = Vector2(world.marker("alley_guard").x, 296)
	world.suspicion = 0.0

func _check_gate_shut() -> void:
	var gate := world.marker("flagship_gate")
	_check(world.tiled_loader.group_blocked(BavarinWorld.GATE_GROUP) and not world.tiled_loader.is_walkable_position(gate), "the shut gate cannot be walked through")
	_check(not world.gate_open() and world._spots["lever"].is_in_group("interactable"), "the lever can be pulled while the gate is shut")
	# The MC walks north into the gate and is stopped by it.
	world._grace = 100.0
	world.player.global_position = gate + Vector2(0, 30)
	for i in 50:
		world.player.velocity = Vector2(0, -90)
		world.player.move_and_slide()
	_check(world.player.global_position.y > gate.y + 4.0, "the shut gate stops the MC")
	# The lever is out of the MC's reach from outside the fence.
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable != world._spots["lever"], "the lever cannot be reached from outside")
	ui.cancel_scene()
	_park()

## Walks Donat along `path` at walking speed, with a dash of 72 px at 330 px/s
## starting `dash_after` px along it (-1: no dash). The watch runs from
## `offset` seconds. Returns true if he was caught.
func _run_path(path: PackedVector2Array, offset: float, dash_after: float = -1.0, wait_for_gap: bool = false) -> bool:
	world.set_physics_process(false)
	world.donat_fighter.set_physics_process(false)
	for sentry: BavarinWorld.BavarinSentry in world.sentries:
		sentry._clock = 0.0
	_set_post_clocks(offset)
	var lights_were := world.searchlights.duplicate()
	world.searchlights.clear()
	world.storm_time = 0.0
	world._grace = 0.0
	world.suspicion = 0.0
	world.player.global_position = world.marker("arrival")
	var caught_before := world.times_caught
	var travelled := 0.0
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var dash_left := 0.0
	var dashed := false
	var waited := 0.0
	var virtual := 0.0
	var peak := 0.0
	while travelled < total and world.times_caught == caught_before:
		var speed := WALK
		if wait_for_gap and not dashed and travelled >= dash_after and not _gap_now():
			speed = 0.0
			waited += STEP
			if waited > 20.0:
				break
		elif dash_after >= 0.0 and not dashed and travelled >= dash_after:
			dashed = true
			dash_left = 72.0
		if dash_left > 0.0:
			speed = 330.0
			world.donat_fighter._dash_left = dash_left
		var step := minf(speed * STEP, dash_left) if dash_left > 0.0 else speed * STEP
		dash_left = maxf(0.0, dash_left - step)
		world.donat_fighter._dash_left = dash_left
		travelled = minf(total, travelled + step)
		world.donat_fighter.global_position = _along(path, travelled)
		world.step_watch(STEP)
		var seer := world.seen_by()
		virtual = virtual + STEP if seer != "" else maxf(0.0, virtual - STEP * BavarinWorld.SUSPICION_DECAY)
		peak = maxf(peak, virtual)
		if measuring:
			world._grace = 1.0
		world.step_stealth(STEP)
		world._grace = 0.0
	var caught := world.times_caught != caught_before
	last_peak = peak
	world.searchlights.assign(lights_were)
	world.donat_fighter._dash_left = 0.0
	world.set_physics_process(true)
	world.donat_fighter.set_physics_process(true)
	if caught:
		world._grace = 0.0
	_park()
	return caught

func _set_post_clocks(offset: float) -> void:
	for settings: Dictionary in BavarinWorld.POST_GUARDS:
		var guard := _post(String(settings["marker"]))
		guard._clock = float(settings["start"]) + offset
		guard.step(0.0)

## True while neither pad guard can see into the alley's top end.
func _gap_now() -> bool:
	for name in ["pad_guard_0", "pad_guard_1"]:
		for y in [200.0, 240.0, 272.0]:
			if _guard_sees(_post(name), Vector2(world.marker("alley_guard").x, y)):
				return false
	return true

## The same test as BavarinWorld.seen_by for one guard and one point.
func _guard_sees(guard: BavarinWorld.BavarinSentry, point: Vector2) -> bool:
	var offset := point - guard.eye()
	if offset.length() > world.sentry_reach(guard) or absf(guard.looking().angle_to(offset)) > BavarinWorld.CONE_HALF_ANGLE:
		return false
	var space := world.get_world_2d().direct_space_state
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(guard.eye(), point, 1)).is_empty()

func _along(path: PackedVector2Array, distance: float) -> Vector2:
	for i in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		if distance <= length:
			return path[i].move_toward(path[i + 1], distance)
		distance -= length
	return path[path.size() - 1]

func _alley_path() -> PackedVector2Array:
	var guard := world.marker("alley_guard")
	return PackedVector2Array([guard + Vector2(0, 14), Vector2(guard.x, 296)])

func _pad_path() -> PackedVector2Array:
	var guard := world.marker("alley_guard")
	return PackedVector2Array([Vector2(guard.x, 296), Vector2(guard.x, 184), Vector2(1196, 184)])

func _check_alley() -> void:
	var walked_free := 0
	for k in 12:
		if not _run_path(_alley_path(), k * 0.37):
			walked_free += 1
	_check(walked_free == 0, "walking up the alley past its guard, Donat is always seen (%d of 12 got through)" % walked_free)
	var dashed_caught := 0
	for k in 12:
		if _run_path(_alley_path(), k * 0.37, 0.0):
			dashed_caught += 1
	_check(dashed_caught == 0, "a dash from right behind the alley guard gets Donat past him (%d of 12 caught)" % dashed_caught)
	# The pocket between the two stretches is out of every cone.
	world._grace = 0.0
	var pocket := Vector2(world.marker("alley_guard").x, 296)
	var seen_in_pocket := false
	for k in 80:
		_set_post_clocks(k * 0.05)
		world.donat_fighter.global_position = pocket
		world.player.global_position = world.marker("arrival")
		if world.seen_by() != "":
			seen_in_pocket = true
	_check(not seen_in_pocket, "Donat can wait unseen between the alley guard and the pad guards")
	_park()

func _check_pad_guards() -> void:
	var cycle := _post("pad_guard_0").cycle_seconds()
	if not OS.get_environment("BAVARIN_DASH_TIMES").is_empty():
		var line := ""
		for k in int(cycle / 0.05):
			_set_post_clocks(k * 0.05)
			line += "-" if _gap_now() else "#"
		print("pad guards over one cycle, '-' = both look away: ", line)
	var walked_free := 0
	var samples := 80
	for k in samples:
		if not _run_path(_pad_path(), cycle * k / samples):
			walked_free += 1
	_check(walked_free == 0, "walking out of the alley past the pad guards, Donat is always seen (%d of %d got through)" % [walked_free, samples])
	var timed_caught := 0
	for k in 10:
		if _run_path(_pad_path(), cycle * k / 10.0, 296.0 - PAD_EDGE_Y, true):
			timed_caught += 1
	_check(timed_caught == 0, "a dash when both pad guards look away gets him out of the alley (%d of 10 caught)" % timed_caught)
	# How long he is in sight on each way, walking at every start and dashing
	# at the right moment, measured past the point where he would be caught.
	measuring = true
	var lowest := INF
	for k in 200:
		_run_path(_pad_path(), cycle * k / 200.0)
		lowest = minf(lowest, last_peak)
	var highest := 0.0
	for k in 40:
		_run_path(_pad_path(), cycle * k / 40.0, 296.0 - PAD_EDGE_Y, true)
		highest = maxf(highest, last_peak)
	var alley_low := INF
	var alley_high := 0.0
	for k in 20:
		_run_path(_alley_path(), k * 0.37)
		alley_low = minf(alley_low, last_peak)
		_run_path(_alley_path(), k * 0.37, 0.0)
		alley_high = maxf(alley_high, last_peak)
	measuring = false
	print("seconds in sight (caught at %.2f): pad guards walking at least %.2f, timed dash at most %.2f; alley guard walking at least %.2f, dash at most %.2f" % [BavarinWorld.SPOT_SECONDS, lowest, highest, alley_low, alley_high])
	# With margin either side of SPOT_SECONDS.
	_check(lowest >= BavarinWorld.SPOT_SECONDS + 0.1 and alley_low >= BavarinWorld.SPOT_SECONDS + 0.1, "walking, Donat is in sight well past SPOT_SECONDS (%.2f, %.2f)" % [lowest, alley_low])
	_check(highest <= BavarinWorld.SPOT_SECONDS - 0.1 and alley_high <= BavarinWorld.SPOT_SECONDS - 0.1, "dashing at the right moment, well under it (%.2f, %.2f)" % [highest, alley_high])
	var untimed_caught := 0
	for k in samples:
		if _run_path(_pad_path(), cycle * k / samples, 0.0):
			untimed_caught += 1
	_check(untimed_caught > 0, "a dash at the wrong moment gets him seen (%d of %d)" % [untimed_caught, samples])

func _check_hints() -> void:
	world._grace = 100.0
	world.donat_fighter.global_position = world.marker("alley_guard") + Vector2(0, 50)
	world.check_hints()
	_check(world.alley_hint_shown and _scene_texts().contains("Can't walk past him") and _scene_texts().contains("Shift"), "near the alley Donat says to dash")
	ui.cancel_scene()
	world.player.global_position = world.marker("flagship_gate") + Vector2(0, 20)
	world.check_hints()
	_check(_scene_texts().contains("Donat said he'd open it from the inside"), "at the shut gate the MC is told to let Donat open it")
	ui.cancel_scene()
	_park()

func _check_lever_and_bombs() -> void:
	world._grace = 100.0
	# Wrong ships.
	world.player.global_position = world.marker("bomb_escort")
	_check(not world.plant_bomb("bomb_escort", world.player) and _scene_texts().contains("This one's Donat's"), "the MC at the escort: that is Donat's")
	ui.cancel_scene()
	_check(not world.plant_bomb("bomb_flagship", world.donat_fighter) and _scene_texts().contains("Mine's for the escort"), "Donat at Martin's ship: that is the MC's")
	ui.cancel_scene()
	_check(not world.plant_bomb("bomb_escort", world.donat_fighter) and _scene_texts().contains("Gate first"), "Donat opens the gate before he plants")
	ui.cancel_scene()
	# Donat pulls the lever.
	await _press("party_first")
	_check(world.bodies_switched, "2 takes over Donat")
	world.donat_fighter.global_position = world.marker("lever")
	await get_tree().physics_frame
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world._spots["lever"], "the lever is in reach of Donat inside the fence")
	await _press("interact")
	ui.cancel_scene()
	_check(world.has_flag("flagship_gate_open") and world.gate_open() and not world.tiled_loader.group_blocked(BavarinWorld.GATE_GROUP) and world.tiled_loader.is_walkable_position(world.marker("flagship_gate")), "the lever opens the gate")
	_check(world._lever.texture.resource_path.ends_with("gate_lever_pulled.png") and world._gate.texture.resource_path.ends_with("flagship_gate_open.png"), "the lever is down and the gate stands open")
	# Seen afterwards: both start again, the gate stays open.
	world._grace = 0.0
	var alley := _post("alley_guard")
	world.donat_fighter.global_position = alley.global_position + Vector2(0, -40)
	world.step_stealth(0.6)
	_check(world.times_caught > 0 and not world.bodies_switched and world.gate_open() and not world.tiled_loader.group_blocked(BavarinWorld.GATE_GROUP), "caught after the lever, the gate stays open")
	# A reload keeps it open.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading at Bavarin")
	world = game.world as BavarinWorld
	ui.cancel_scene()
	_check(world.has_flag("flagship_gate_open") and not world.tiled_loader.group_blocked(BavarinWorld.GATE_GROUP), "the open gate survives a save and load")
	world._grace = 100.0
	# Donat plants on the escort.
	world.donat_fighter.global_position = world.marker("bomb_escort")
	_check(world.plant_bomb("bomb_escort", world.donat_fighter) and world.has_flag("donat_planted"), "Donat plants on the escort")
	ui.cancel_scene()
	# The MC walks through the open gate to Martin's ship.
	_set_switched_off()
	var gate := world.marker("flagship_gate")
	var path := world.tiled_loader.get_walk_path(gate + Vector2(0, 30), world.marker("bomb_flagship"))
	_check(path.size() > 1 and path[path.size() - 1].distance_to(world.marker("bomb_flagship")) < 12.0, "a walking path leads through the gate to Martin's ship")
	world.player.global_position = gate + Vector2(0, 30)
	await get_tree().physics_frame
	for i in 60:
		world.player.velocity = Vector2(0, -90)
		world.player.move_and_slide()
	_check(world.player.global_position.y < gate.y - 8.0, "the MC walks through the open gate (at %s)" % world.player.global_position)
	world.player.global_position = world.marker("bomb_flagship")
	world.player._update_nearest_interactable()
	_check(world.player._current_interactable == world._spots["bomb_flagship"], "Martin's hull is in the MC's reach")
	_check(world.plant_bomb("bomb_flagship", world.player) and world.bombs_planted() == 2 and not world.splitting(), "the MC plants on Martin's ship and both bombs are on")
	ui.cancel_scene()

func _set_switched_off() -> void:
	world._set_switched(false)

## Real frames: Donat dashes with Shift in the player's hands and is not seen mid-dash.
func _check_real_dash() -> void:
	# A fresh split-up: put the bombs back off for this check.
	for flag in ["bavarin_bomb_flagship", "bavarin_bomb_escort", "bavarin_mc_planted", "bavarin_donat_planted"]:
		GameState.defeated_persistent_enemies.erase(flag)
	world._sync_story()
	ui.cancel_scene()
	_park()
	await _press("party_first")
	_check(world.bodies_switched, "back in Donat's body")
	world._grace = 0.0
	world.suspicion = 0.0
	var alley := _post("alley_guard")
	world.donat_fighter.global_position = alley.global_position + Vector2(0, 10)
	world.donat_fighter.glitch_meter = 100.0
	Input.action_press("move_up")
	await get_tree().physics_frame
	await _press("glitch_dash")
	var saw_dash := false
	var unseen := true
	for i in 30:
		await get_tree().physics_frame
		if world.donat_fighter.dashing():
			saw_dash = true
			if world.seen_by() != "":
				unseen = false
	Input.action_release("move_up")
	_check(saw_dash and unseen, "Shift dashes in Donat's body, unseen in the alley guard's cone (dashed %s, unseen %s, switched %s)" % [saw_dash, unseen, world.bodies_switched])
	await _press("party_player")
	_park()

## Saves from before the bombs were fixed still finish.
func _check_old_saves() -> void:
	var base := ["bavarin_bombs_given", "bavarin_davor_located", "bavarin_wall_climbed"]
	# The MC planted the escort in an old save: Donat's bomb goes on Martin's ship.
	await _set_flags(base + ["bavarin_mc_planted", "bavarin_bomb_escort"])
	_check(world.carrier("bomb_flagship") == "donat" and not world.plant_bomb("bomb_flagship", world.player), "old save, MC on the escort: Martin's ship is Donat's now")
	ui.cancel_scene()
	_check(world.plant_bomb("bomb_flagship", world.donat_fighter) and world.bombs_planted() == 2, "and Donat can plant it, gate or no gate")
	ui.cancel_scene()
	# Donat planted on Martin's ship: the gate stays open and the MC takes the escort.
	await _set_flags(base + ["bavarin_donat_planted", "bavarin_bomb_flagship"])
	_check(world.gate_open() and not world.tiled_loader.group_blocked(BavarinWorld.GATE_GROUP), "old save, Martin's ship done: the gate is open")
	_check(world.plant_bomb("bomb_escort", world.player) and world.bombs_planted() == 2, "and the MC plants on the escort")
	ui.cancel_scene()
	# Only the MC's bomb on Martin's ship: Donat still has the escort to do.
	await _set_flags(base + ["bavarin_mc_planted", "bavarin_bomb_flagship"])
	_check(world.gate_open() and world.carrier("bomb_escort") == "donat" and world.plant_bomb("bomb_escort", world.donat_fighter), "old save, MC's bomb on: Donat plants the escort without the lever")
	ui.cancel_scene()
	# Both on in an old save: nothing left, straight to Davor.
	await _set_flags(base + ["bavarin_mc_planted", "bavarin_donat_planted", "bavarin_bomb_flagship", "bavarin_bomb_escort"])
	_check(world.bombs_planted() == 2 and not world.splitting() and world.story_status_text().contains("Davor"), "old save with both bombs goes on to Davor")

func _set_flags(flags: Array) -> void:
	for flag in GameState.defeated_persistent_enemies.duplicate():
		if String(flag).begins_with("bavarin_"):
			GameState.defeated_persistent_enemies.erase(flag)
	for flag in flags:
		GameState.defeated_persistent_enemies.append(flag)
	world.player.global_position = world.marker("arrival")
	world.capture_player_position()
	GameState.save_game()
	game._load_saved_game()
	world = game.world as BavarinWorld
	ui.cancel_scene()
	world._grace = 100.0

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	for i in 3:
		await get_tree().process_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", message)
	else:
		print("ok: ", message)

func _finish() -> void:
	print("Bavarin dash smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
