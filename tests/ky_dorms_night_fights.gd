extends Node

## Olgra's fights on the dormitory floor at night (KyDormsNight), each played
## RUNS times by a bot for tuning, with the player in Olgra alone: the hall
## (Hutsul, Csikós and the door guards), the wash room's post, the matron's
## scream (alone, and with the wash room's post coming too), and the boot
## room's post. Every run starts from a real save and load, the way a defeat
## starts it again. Prints the numbers. DORMS_RUNS sets the number of runs,
## DORMS_ONLY one fight (hall, wash, scream, scream_wash, boots). Run with
## XDG_DATA_HOME set to a test directory.
##
## A run counts as won when the bot beats everyone without Olgra going down.

const LIMIT := 60 * 180
const Teachers := preload("res://tests/ky_teachers_night_fights.gd")

var runs := 25
var game: Node
var world: PhoenixWorld
var crater: PhoenixCrater
var dorms: KyDormsNight
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	var wanted := OS.get_environment("DORMS_RUNS")
	if wanted.is_valid_int():
		runs = int(wanted)
	var only := OS.get_environment("DORMS_ONLY")
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Teachers._story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won",
			"storm_cooler_boy", "storm_cooler_out", "storm_split", "storm_dorms_barricade"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	dorms = crater.dorms
	await _end_scenes()
	if only == "" or only == "hall":
		await _hall_runs()
	if only == "" or only == "wash":
		await _post_runs("wash", "kdmh_wash", "dorms_wash", "Olgra alone: the wash room's two guards")
	if only == "" or only == "boots":
		await _post_runs("boots", "kdm_far_stairs_boots", "dorms_boots", "Olgra alone: the boot room's two guards")
	if only == "" or only == "scream":
		await _scream_runs(false)
	if only == "" or only == "scream_wash":
		await _scream_runs(true)
	if only == "" or only == "bojko":
		await _bojko_runs()
	_finish()

## Bojko's duel at dormitory C, as a load after a defeat starts it again:
## the hall won, the posts down, the matron's keys and BOJKO_MET set. Won
## when he escapes (down to storm_bojko's floor_share of his health).
func _bojko_runs() -> void:
	var results: Array = []
	for run in runs:
		var on := _hall_won()
		on.append_array(["kyguard_dorms_wash_0", "kyguard_dorms_wash_1", "kyguard_dorms_boots_0", "kyguard_dorms_boots_1", "storm_matron_keys", KyDormsNight.BOJKO_MET])
		_floor_flags(on)
		var rng := _rng(run)
		var ready := await _load()
		var started := ready and dorms.dueling() and world.area() == "ky_dorms"
		if OS.get_environment("DORMS_DEBUG") != "":
			print("  start: ready %s duel %s area %s bojko %s" % [ready, dorms.dueling(), world.area(), dorms.bojko.global_position.round() if dorms.dueling() else Vector2.ZERO])
		var him := dorms.bojko
		if OS.get_environment("DORMS_DEBUG") != "":
			print("  party targets %s; olgra dmg %s cd %s weapon %s armor %s" % [get_tree().get_nodes_in_group("party_target").map(func(n: Node2D) -> String: return "%s %s %s" % [n.name, world.area(n.global_position), n.visible]),
				world.party_olgra.strike_damage, world.party_olgra.strike_cooldown, world.party_olgra.weapon, world.party_olgra.armor])
		var r := await olgra_fight(get_tree(), world, ui, func() -> Array: return [him] if is_instance_valid(him) and dorms.dueling() and not him.escaping() else [],
			func() -> bool: return is_instance_valid(him) and dorms.dueling() and him.escaping(), rng)
		if OS.get_environment("DORMS_DEBUG") != "":
			print("  end: bojko %s, olgra %s at %s, bojko at %s" % [him.health if is_instance_valid(him) else -1, world.party_olgra.health, world.party_olgra.global_position.round(), him.global_position.round() if is_instance_valid(him) else Vector2.ZERO])
		r["won"] = started and r["won"] and is_instance_valid(him) and him.escaping()
		# Let him glide off and the scene play, then C opens.
		for i in 600:
			await _frames(1)
			if ui.scene_playing():
				ui._end_scene(Callable())
			if world.has_flag("storm_dorm_c"):
				break
		r["extra"]["C open after"] = 1.0 if world.has_flag("storm_dorm_c") and world.has_flag(KyDormsNight.BOJKO_FLED) else 0.0
		if OS.get_environment("DORMS_DEBUG") != "":
			print("  run %d: won %s, %.1f s, lowest %.2f, C %s" % [run, r["won"], r["seconds"], r["lowest"], world.has_flag("storm_dorm_c")])
		results.append(r)
		await _after_run()
	_report("Olgra alone: Bojko's duel at dormitory C", results)

# ---------- the runs ----------

## The floor's flags as they are at the split, with `on` set on top.
func _floor_flags(on: Array) -> void:
	var keys: Array = GameState.defeated_persistent_enemies.duplicate()
	for key: String in keys:
		var flag := key.trim_prefix("phoenix_")
		if flag == "storm_floor_dorms" or flag.begins_with("storm_dorms_guard_") or flag.begins_with("storm_matron_") \
				or flag.begins_with("kyguard_dorms_") or flag == "kbolt_dorms_1_open" or flag == KyDormsNight.OLGRA_DONE or flag.begins_with("storm_dorm_") or flag.begins_with("storm_bojko_"):
			GameState.defeated_persistent_enemies.erase(key)
	for flag: String in on:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)

## Saves with the MC waiting at the top of the near stairs and loads, as a
## defeat does: PhoenixCrater.resume puts the player in Olgra at the cooler's door.
func _load() -> bool:
	GameState.restore_health()
	GameState.remember_player_position(world.marker(KyDormsNight.MC_WAITS))
	GameState.save_game(false)
	game._load_saved_game()
	await _frames(4)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	dorms = crater.dorms
	await _end_scenes()
	var olgra := world.party_olgra
	if olgra.down:
		olgra.revive(olgra.max_health)
	olgra.health = olgra.max_health
	olgra._refresh_health_bar()
	return world.controlled_actor() == olgra and crater.solo == "olgra"

## Hutsul, Csikós and the door guards, in the hall as Olgra steps out.
func _hall_runs() -> void:
	var results: Array = []
	for run in runs:
		_floor_flags([])
		# Each run's bot gets its own random numbers (olgra_fight): with the
		# same input every run plays out the same.
		var rng := _rng(run)
		var ready := await _load()
		for i in 30:
			if ui.scene_playing():
				break
			await _frames(1)
		await _frames(run % 9)
		# The pair's scene may already be over (_load ends scenes): the fight is on.
		var started := ready and crater.fighting() and crater.fight_floor == "ky_dorms"
		var size := KyHackers.standing(get_tree()).size() + dorms.guards_left()
		var olgra_max := world.party_olgra.max_health
		if OS.get_environment("DORMS_DEBUG") != "":
			print("  start: ready %s scene %s fighting %s floor %s solo %s" % [ready, ui.scene_playing(), crater.fighting(), crater.fight_floor, crater.solo])
			var o := world.party_olgra
			print("  olgra at %s hp %d/%d armor %s dmg %s; foes %s" % [o.global_position.round(), o.health, o.max_health, o.get("armor"), o.get("damage"),
				_foes([]).map(func(e: Enemy) -> String: return "%s %d %s" % [e.enemy_id, e.health, e.global_position.round()])])
		await _end_scenes()
		var r := await olgra_fight(get_tree(), world, ui, func() -> Array: return _foes([]), func() -> bool: return world.has_flag("storm_floor_dorms") and dorms.guards_left() == 0, rng)
		r["won"] = started and r["won"] and world.has_flag("storm_floor_dorms")
		r["extra"]["fighters"] = size
		r["extra"]["Olgra's max health"] = olgra_max
		if OS.get_environment("DORMS_DEBUG") != "":
			print("  run %d: max %d, won %s, %.1f s, lowest %.2f" % [run, olgra_max, r["won"], r["seconds"], r["lowest"]])
		results.append(r)
		await _after_run()
	_report("Olgra alone in the hall: Hutsul, Csikós and the door guards", results)

## A post that comes as soon as Olgra is in its room, through `door` from the hall.
func _post_runs(label: String, door: String, post: String, title: String) -> void:
	var results: Array = []
	for run in runs:
		_floor_flags(_hall_won())
		var rng := _rng(run)
		var ready := await _load()
		await _frames(run % 9)
		crater.move_solo(world.marker(door + "_at"))
		await _frames(2)
		world._on_spot(door)
		await _frames(3)
		var foes: Array = crater.post_guards.get(post, []).duplicate()
		var started := ready and foes.size() == 2 and foes.all(func(e: Enemy) -> bool: return e.process_mode != Node.PROCESS_MODE_DISABLED)
		var r := await olgra_fight(get_tree(), world, ui, func() -> Array: return _foes(foes), Callable(), rng)
		r["won"] = started and r["won"]
		results.append(r)
		await _after_run()
	_report(title, results)

## Olgra rushes in on the matron: the two soldiers she calls, and with
## `wash` the wash room's post through her side door as well.
func _scream_runs(wash: bool) -> void:
	var results: Array = []
	for run in runs:
		var on := _hall_won()
		if not wash:
			on.append_array(["kyguard_dorms_wash_0", "kyguard_dorms_wash_1"])
		_floor_flags(on)
		var rng := _rng(run)
		var ready := await _load()
		crater.move_solo(world.marker("kdmh_matron_at"))
		await _frames(2 + run % 9)
		world._on_spot("kdmh_matron")
		await _frames(2)
		var chose := ui.scene_playing() and ui._scene_choices.size() == 2
		if chose:
			ui._end_scene(ui._scene_choices[1]["action"])
		await _frames(2)
		var expected := KyDormsNight.CALLED.size() + (2 if wash else 0)
		var started := ready and chose and world.has_flag("storm_matron_screamed") and dorms.guards_left() == expected
		await _end_scenes()
		var r := await olgra_fight(get_tree(), world, ui, func() -> Array: return _foes([]), Callable(), rng)
		r["won"] = started and r["won"]
		results.append(r)
		await _after_run()
	_report("Olgra alone: the matron's scream%s" % (", with the wash room's post" if wash else ""), results)

## The flags of the hall fight won: the pair's and every door guard's.
func _hall_won() -> Array:
	var out: Array = ["storm_floor_dorms"]
	for i in KyDormsNight.GUARDS.size():
		out.append("storm_dorms_guard_%d_down" % i)
	return out

func _foes(extra: Array) -> Array:
	var out: Array = []
	# Only this floor's hackers: the teachers' floor has its own waiting above.
	for hacker in KyHackers.standing(get_tree()):
		if world.area(hacker.global_position).begins_with("ky_d"):
			out.append(hacker)
	for enemy in dorms.alerted + extra:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.health > 0 and not out.has(enemy):
			out.append(enemy)
	return out

## After a lost run the deferred defeat loads the last save: let it finish.
func _after_run() -> void:
	Teachers.press(Vector2.ZERO)
	await _frames(6)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	dorms = crater.dorms
	await _end_scenes()

## The bot: Olgra walks to the nearest foe on her area and strikes; knocked
## off the edge to the yard, she climbs back by the near stairs. Ends when
## `foes` is empty or `done` is true (won), or when Olgra goes down (lost).
## phoenix_crater_smoke uses it too.
## With `rng` the bot plays a little like a person, so runs differ (the game
## itself plays out the same for the same input): now and then it stops for
## a moment (6-24 frames, about once every 1.5 s), and it strikes from a
## reach that varies per run (20-30 px). Without `rng` every run is the same.
static func olgra_fight(tree: SceneTree, world: PhoenixWorld, ui: GameUI, foes: Callable, done: Callable = Callable(), rng: RandomNumberGenerator = null) -> Dictionary:
	var frames := 0
	var lowest := 1.0
	var falls := 0
	var won := false
	var olgra := world.party_olgra
	var was := world.area(olgra.global_position)
	# Inside her sword's reach (RaidSoldier._reach, 26), or her swing finds nobody.
	var reach := rng.randf_range(16.0, olgra._reach() - 2.0) if rng != null else olgra._reach() - 2.0
	var paused := 0
	var stuck := 0
	var side := 0
	var last_gap := INF
	var no_hit := 0
	var swung_at: Node2D = null
	var swung_hp := 0
	while frames < LIMIT:
		frames += 1
		await tree.physics_frame
		if OS.get_environment("DORMS_DEBUG") == "duel" and frames % 60 == 0:
			var b := world.storm.crater.dorms.bojko
			if is_instance_valid(b):
				print("  t %d: olgra %d at %s (%s), bojko %d at %s special %s untouchable %s, dist %.0f, paused %d" % [frames / 60, olgra.health, olgra.global_position.round(), world.area(olgra.global_position),
					b.health, b.global_position.round(), b.special, b.untouchable, olgra.global_position.distance_to(b.global_position), paused])
		if OS.get_environment("DORMS_DEBUG") == "wake" and frames % 60 == 0 and frames <= 300:
			var d := world.storm.crater.dorms
			print("  t %d: to_wake %d, guards pm %s, scene %s, modal %s, fight %s, paused %d" % [frames / 60, d._to_wake.size(),
				d.guards.values().map(func(e) -> int: return e.process_mode if is_instance_valid(e) else -1), ui.scene_playing(), ui.modal_overlay.visible, world.storm.crater.fight_floor, paused])
		if rng != null and paused == 0 and rng.randi_range(0, 89) == 0:
			paused = rng.randi_range(6, 24)
		if paused > 0:
			paused -= 1
			if not (olgra.down or olgra.health <= 0 or ui.scene_playing()):
				Teachers.press(Vector2.ZERO)
				lowest = minf(lowest, float(olgra.health) / float(olgra.max_health))
				continue
		if not is_instance_valid(olgra) or olgra.down or olgra.health <= 0:
			lowest = 0.0
			break
		if done.is_valid() and done.call():
			won = true
			break
		if ui.scene_playing():
			Teachers.press(Vector2.ZERO)
			ui._end_scene(Callable())
			continue
		var list: Array = foes.call()
		if list.is_empty():
			won = true
			break
		lowest = minf(lowest, float(olgra.health) / float(olgra.max_health))
		var here := world.area(olgra.global_position)
		if here != was and here in ["ky_yard", "ky_dm_near_stairs"] and was == "ky_dorms":
			falls += 1
		was = here
		var up := {"ky_yard": "kyard_dorms", "ky_dm_near_stairs": "kdmr_near_stairs"}
		var target: Node2D = null
		for foe: Node2D in list:
			if foe.visible and (world.area(foe.global_position) == here or olgra.global_position.distance_to(foe.global_position) < 60.0) and (target == null or olgra.global_position.distance_to(foe.global_position) < olgra.global_position.distance_to(target.global_position)):
				target = foe
		if target == null and up.has(here):
			var at := world.marker(String(up[here]) + "_at")
			if olgra.global_position.distance_to(at) < 12.0:
				Teachers.press(Vector2.ZERO)
				world._on_spot(up[here])
			else:
				Teachers.press(Teachers.toward(world, olgra.global_position, at))
			continue
		if target == null:
			Teachers.press(Vector2.ZERO)
			continue
		var gap := olgra.global_position.distance_to(target.global_position)
		if OS.get_environment("DORMS_DEBUG") == "duel" and frames % 60 == 1:
			print("    bot: controlled %s, gap %.1f reach %.1f stuck %d side %d here %s target area %s ui_open %s paused %s input %s vel %s" % [world.controlled_actor().name, gap, reach, stuck, side, here, world.area(target.global_position),
				world.player.ui_is_open(), tree.paused, Input.get_vector("move_left", "move_right", "move_up", "move_down"), olgra.velocity])
		# Walking against something that stops her closing in: step sideways
		# for a moment, as a player would, then close in again.
		if side > 0:
			side -= 1
			var across := (target.global_position - olgra.global_position).normalized().orthogonal()
			Teachers.press(across * (1.0 if (frames / 120) % 2 == 0 else -1.0))
			last_gap = gap
			continue
		stuck = stuck + 1 if gap > reach and gap >= last_gap - 0.5 else 0
		last_gap = gap
		if stuck >= 12:
			stuck = 0
			side = 20
			continue
		if gap > reach:
			Teachers.press(Teachers.toward(world, olgra.global_position, target.global_position))
		else:
			Teachers.press(Vector2.ZERO)
			olgra.facing = (target.global_position - olgra.global_position).normalized()
			world.party.attack_as(olgra)
			# Swinging without hurting him (straight above or below her, out of
			# her blade's reach): move round to his side.
			var hp: int = target.get("health")
			if target == swung_at and hp >= swung_hp:
				no_hit += 1
			else:
				no_hit = 0
			swung_at = target
			swung_hp = hp
			if no_hit > 90:
				no_hit = 0
				side = 30
	Teachers.press(Vector2.ZERO)
	if frames >= LIMIT:
		var left: Array = foes.call()
		print("  time limit: Olgra in %s at %s; foes %s" % [world.area(olgra.global_position), olgra.global_position.round(),
			left.map(func(e: Node2D) -> String: return "%s %s %s vis %s pm %d" % [e.name, world.area(e.global_position), e.global_position.round(), e.visible, e.process_mode])])
	return {"won": won, "seconds": frames / 60.0, "lowest": lowest, "extra": {"falls": falls}}

# ---------- helpers ----------

## The bot's random numbers for run `run`; the same run number gives the same run.
func _rng(run: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (run + int(OS.get_environment("DORMS_FIRST")) + 1)
	return rng

func _report(label: String, results: Array) -> void:
	var won := results.filter(func(r: Dictionary) -> bool: return r["won"]).size()
	var seconds: Array[float] = []
	var lowest: Array[float] = []
	var extra := {}
	for r: Dictionary in results:
		seconds.append(r["seconds"])
		lowest.append(r["lowest"])
		for key: String in r.get("extra", {}):
			extra[key] = float(extra.get(key, 0.0)) + float(r["extra"][key])
	var per_run: Array[String] = []
	for key: String in extra:
		per_run.append("%s %.2f" % [key, float(extra[key]) / maxf(1.0, results.size())])
	print("%s: won %d of %d; seconds %s; Olgra's lowest health share %s; per run: %s" % [label, won, results.size(), _summary(seconds), _summary(lowest), ", ".join(per_run)])
	_check(won * 10 >= results.size() * 6, "%s: the bot wins at least 60%% of the runs" % label)

func _summary(values: Array) -> String:
	if values.is_empty():
		return "-"
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v in sorted:
		total += float(v)
	return "min %.2f, median %.2f, mean %.2f, max %.2f" % [float(sorted[0]), float(sorted[sorted.size() / 2]), total / sorted.size(), float(sorted[-1])]

func _end_scenes() -> void:
	for i in 8:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Dormitory floor fights: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
