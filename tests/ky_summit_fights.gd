extends Node

## One real run of the summit fight (KySummit) by bots: the climb from the
## Phoenix Chapel, the 3 vs 3 against Malko, Bojko and Štipki, then the MC,
## Donat and Opto against Gregorio through stage 2, the low point and stage 3,
## with nothing healing the party between them. The MC is driven by ArenaMcAi
## (Evade, Combo, Phase Strike and Repeat: Glitching I and II; no ground
## glitching, no food); Donat and Opto fight on their own AI. Scenes are ended
## as soon as they start, and the fight times leave them out.
##
## Arguments after "--":
##   --seed=N       seeds the global RNG, the bot's and Gregorio's (default 1);
##   --from=duel    skips the 3 vs 3 (the KUD are set to their floor health
##                  while the party is kept standing) and starts the duel with
##                  the party at full health and full glitch meters.
##
## The run ends when Gregorio is beaten (won), when the MC falls (lost; the
## defeat's reload is switched off for the test), or after WALL_SECONDS of
## real time (timeout). If the MC goes down the throat, the test puts him back
## at the top of the Oath Stair after THROAT_SECONDS, the time the climb back
## takes a player, and counts it.
##
## Prints one RESULT line and appends it to reports/summit/fights.csv.
## Run headless with --fixed-fps 60, timeout 600 and XDG_DATA_HOME set to a
## test directory.

const Smoke := preload("res://tests/ky_summit_smoke.gd")
const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")
const WALL_SECONDS := 560.0
const THROAT_SECONDS := 20.0
const CSV := "res://reports/summit/fights.csv"
const COLUMNS := ["seed", "from", "result", "kud_seconds", "malko_gives_up", "bojko_gives_up", "stipki_gives_up", "kud_left",
	"mc_after_kud", "donat_after_kud", "opto_after_kud", "duel_seconds", "stage", "gregorio_share", "party_at_end",
	"fell", "throat_falls", "cracks", "cutter_hits_on_mc", "gregorio_evades", "guarded_hits", "waves", "walls", "lobs",
	"banishing_tried", "backouts", "kud", "weapon", "mc_max_health"]

var game: Node
var world: PhoenixWorld
var summit: KySummit
var ui: GameUI
var bot: ArenaMcAi
var bot_on := false
var seed_value := 1
var from_duel := false
var trace := false
var _last_health := -1
var mc_fell := false
var started_msec := 0
var fight_seconds := 0.0
var row := {}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	started_msec = Time.get_ticks_msec()
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		print("FAIL: the test requires an isolated save directory")
		get_tree().quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg == "--from=duel":
			from_duel = true
		elif arg == "--trace":
			trace = true
	seed(seed_value)
	# "kud": which KUD moves the 3 vs 3 had: "v2" is the user's stronger KUD
	# (approved 2026-11-29), and the hash after it tells apart later edits of
	# their scripts (_kud_version).
	row = {"kud": "-" if from_duel else _kud_version(), "seed": seed_value, "from": "duel" if from_duel else "arrival", "result": "timeout", "fell": [], "throat_falls": 0}
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	_set_story()
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	await _end_scenes()
	summit = world.storm.summit
	# A defeat would load the save at the foot of the stair; here it ends the run.
	if GameState.player_defeated.is_connected(game._on_player_defeated):
		GameState.player_defeated.disconnect(game._on_player_defeated)
	GameState.player_defeated.connect(func() -> void: mc_fell = true)
	GameState.restore_health()
	row["weapon"] = String(GameState.equipment.get("weapon", "stick"))
	row["mc_max_health"] = GameState.max_health
	bot = ArenaMcAi.new()
	bot.rng.seed = seed_value
	await _climb()
	if from_duel:
		await _skip_kud()
	else:
		await _kud()
	if row["result"] == "timeout" and not mc_fell:
		await _duel()
	_finish()

func _set_story() -> void:
	# The reference MC by Phoenix (iron sword and armor, 120 health), plus the
	# Phoenix training's +30 (GameState.complete_phoenix_training): 150.
	Confrontation.set_story_flags()
	GameState.complete_phoenix_training()
	for flag: String in [OptoFighter.TRAINED_FLAG, "skrapa_arrived", "skrapa_flown"]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["jailed", "cell_open", "shack_inside", "donat_at_shack", "mc_out"] + Smoke.STORM_FLAGS:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for i in KyDormsNight.GUARDS.size():
		GameState.defeated_persistent_enemies.append("phoenix_storm_dorms_guard_%d_down" % i)
	for flag: String in [KyDormsNight.BOJKO_MET, KyDormsNight.BOJKO_FLED, KyDormsNight.OLGRA_DONE]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)

func _climb() -> void:
	world.move_player(world.marker("kghr_oath_stair_at"))
	await _frames(2)
	world._on_spot("kghr_oath_stair")
	await _frames(2)
	if is_instance_valid(summit.gregorio):
		summit.gregorio._rng.seed = seed_value
	# The arrival: only scenes, nobody fights yet.
	while summit.step == "arrival" or summit._scene_on:
		await _scene_frame()
		if _out_of_time():
			return

## The 3 vs 3, fought by the bots.
func _kud() -> void:
	var fight_frames := 0
	var gave_up := {}
	while summit.step == "kud" or (summit.step == "duel" and _held()):
		if _out_of_time() or mc_fell:
			break
		if _held():
			await _scene_frame()
			continue
		bot_on = true
		await get_tree().physics_frame
		bot_on = false
		fight_frames += 1
		if not mc_fell:
			_snapshot()
		_watch(fight_frames / 60.0, "kud")
		for id: String in summit.surrendered:
			if not gave_up.has(id):
				gave_up[id] = snappedf(fight_frames / 60.0, 0.1)
	for id: String in ["malko", "bojko", "stipki"]:
		row[id + "_gives_up"] = gave_up.get(id, "-")
	row["kud_seconds"] = snappedf(fight_frames / 60.0, 0.1)
	if not mc_fell:
		_snapshot()
	# From the last frame before any fall: the defeat's respawn resyncs the
	# party and resets the enemies.
	row["kud_left"] = _last["kud"]
	for who: String in ["mc", "donat", "opto"]:
		row[who + "_after_kud"] = _last[who]
	if mc_fell:
		row["result"] = "lost"
		row["mc_after_kud"] = "0/%d" % GameState.max_health

## For --from=duel: the KUD go to their floor health one after another while
## the party is kept standing; then the duel starts at full health.
func _skip_kud() -> void:
	for id: String in ["malko", "bojko", "stipki"]:
		var fighter := summit.kud[id] as KudFighter
		fighter.health = fighter.floor_health()
		while not summit.surrendered.has(id) or _held():
			_keep_up()
			await _scene_frame()
			if _out_of_time():
				return
	while summit.step != "duel" or _held():
		_keep_up()
		await _scene_frame()
		if _out_of_time():
			return
	row["kud_seconds"] = "-"
	for id: String in ["malko", "bojko", "stipki"]:
		row[id + "_gives_up"] = "-"
	GameState.restore_health()
	world.player.glitch_meter = world.player.glitch_meter_max()
	for companion: RaidSoldier in [world.party_donat, world.party_opto]:
		if companion.down:
			companion.revive(companion.max_health)
		companion.health = companion.max_health
		if "glitch_meter" in companion:
			companion.set("glitch_meter", float(GameData.GLITCH["meter_max"]))
	_party_health("after_kud")

## MC, Donat and Opto against Gregorio until he is beaten or the MC falls.
func _duel() -> void:
	var gregorio := summit.gregorio
	var duel_frames := 0
	var throat_wait := -1.0
	while not world.has_flag("summit_won"):
		if _out_of_time():
			break
		if mc_fell:
			row["result"] = "lost"
			break
		if _held():
			await _scene_frame()
			continue
		# Down the throat: he climbs back up through the chapel and the Oath Stair.
		if world.area(world.player.global_position) != "ky_summit":
			if throat_wait < 0.0:
				throat_wait = THROAT_SECONDS
				row["throat_falls"] = int(row["throat_falls"]) + 1
				(row["fell"] as Array).append("mc-throat@%.1f" % (duel_frames / 60.0))
			throat_wait -= 1.0 / 60.0
			if throat_wait <= 0.0:
				world.move_player(world._walkable(summit.point("ks_stair_at")))
				throat_wait = -1.0
			await get_tree().physics_frame
			duel_frames += 1
			continue
		bot_on = true
		await get_tree().physics_frame
		bot_on = false
		duel_frames += 1
		if not mc_fell:
			_snapshot()
		_watch(duel_frames / 60.0, "duel")
	if world.has_flag("summit_won"):
		row["result"] = "won"
	row["duel_seconds"] = snappedf(duel_frames / 60.0, 0.1)
	row["stage"] = summit.stage
	row["gregorio_share"] = snappedf(gregorio.health_share(), 0.01) if is_instance_valid(gregorio) else "-"
	row["party_at_end"] = "mc %s donat %s opto %s" % ["0/%d" % GameState.max_health if mc_fell else _last.get("mc", "-"), _last.get("donat", "-"), _last.get("opto", "-")]
	row["cracks"] = gregorio.cracks if is_instance_valid(gregorio) else "-"
	row["cutter_hits_on_mc"] = gregorio.cutter_hits if is_instance_valid(gregorio) else "-"
	row["gregorio_evades"] = gregorio.evades if is_instance_valid(gregorio) else "-"
	row["guarded_hits"] = gregorio.guarded_hits if is_instance_valid(gregorio) else "-"
	for counter: String in ["waves", "walls", "lobs", "banishing_tried"]:
		row[counter] = gregorio.get(counter) if is_instance_valid(gregorio) else "-"

var _was_down := {}

## Who goes down, and when (seconds of fighting in that part).
func _watch(seconds: float, part: String) -> void:
	if trace:
		_trace(seconds, part)
	for companion: RaidSoldier in [world.party_donat, world.party_opto]:
		var key := companion.soldier_name
		var down := companion.down or not companion.visible
		if down and not _was_down.get(key, false):
			(row["fell"] as Array).append("%s-%s@%.1f" % [key.to_lower(), part, seconds])
		_was_down[key] = down
	if mc_fell:
		(row["fell"] as Array).append("mc-%s@%.1f" % [part, seconds])

## --trace: every MC health change, and each second where everyone is.
func _trace(seconds: float, part: String) -> void:
	var g := summit.gregorio
	if GameState.health != _last_health:
		print("  %s %.2f MC health %d -> %d at %s; Gregorio move '%s' weapon %s at %s" % [part, seconds, _last_health, GameState.health, world.player.global_position.round(), g._move if is_instance_valid(g) else "", g.weapon_out if is_instance_valid(g) else "", g.global_position.round() if is_instance_valid(g) else Vector2.ZERO])
		_last_health = GameState.health
	if part == "duel" and is_instance_valid(g) and g._move != "":
		print("    %.2f move %s left %.2f; until hit on MC %.2f; bot next hit %.2f; meter %.0f phasing %s" % [seconds, g._move, g._move_left, g.seconds_until_hit(world.player), bot._next_hit, world.player.glitch_meter, world.player.is_phasing()])
	if int(seconds * 60.0) % 60 != 0:
		return
	var parts: Array[String] = ["MC %d %s" % [GameState.health, world.player.global_position.round()]]
	for c: RaidSoldier in [world.party_donat, world.party_opto]:
		parts.append("%s %d %s %s%s" % [c.soldier_name, c.health, c.global_position.round(), c.order, " down" if c.down else ""])
	for id: String in summit.kud:
		var k := summit.kud[id] as KudFighter
		if is_instance_valid(k) and not summit.surrendered.has(id):
			parts.append("%s %d %s" % [id, k.health, k.global_position.round()])
	if part == "duel" and is_instance_valid(g):
		parts.append("Gregorio %d %s '%s'" % [g.health, g.global_position.round(), g._move])
	var target := world.nearest_foe(world.player.global_position, INF)
	parts.append("bot target %s" % (target.name if target != null else "none"))
	print("  %s %.0f s: %s" % [part, seconds, "; ".join(PackedStringArray(parts))])

var _last := {}

## Health of the party and of the KUD still fighting, this frame.
func _snapshot() -> void:
	_last["mc"] = "%d/%d" % [GameState.health, GameState.max_health]
	for companion: RaidSoldier in [world.party_donat, world.party_opto]:
		_last[companion.soldier_name.to_lower()] = "%d/%d%s" % [companion.health, companion.max_health, " down" if companion.down else ""]
	var left: Array[String] = []
	for id: String in ["malko", "bojko", "stipki"]:
		var fighter := summit.kud.get(id) as KudFighter
		if is_instance_valid(fighter):
			left.append("%s %d/%d%s" % [id, fighter.health, fighter.max_health, " gave up" if summit.surrendered.has(id) else ""])
	_last["kud"] = " ".join(left)

func _party_health(suffix: String) -> void:
	row["mc_" + suffix] = "%d/%d" % [GameState.health, GameState.max_health]
	row["donat_" + suffix] = "%d/%d" % [world.party_donat.health, world.party_donat.max_health]
	row["opto_" + suffix] = "%d/%d" % [world.party_opto.health, world.party_opto.max_health]

func _physics_process(delta: float) -> void:
	if bot_on and world != null and is_instance_valid(world.player) and world.controlled_actor() == world.player:
		bot.step(world.player, world, delta)

func _held() -> bool:
	return ui.scene_playing() or summit._scene_on

func _scene_frame() -> void:
	if ui.scene_playing():
		ui._end_scene(Callable())
	await get_tree().physics_frame

func _keep_up() -> void:
	GameState.health = GameState.max_health
	for companion: RaidSoldier in [world.party_donat, world.party_opto]:
		if not companion.down:
			companion.health = companion.max_health

func _out_of_time() -> bool:
	return (Time.get_ticks_msec() - started_msec) / 1000.0 > WALL_SECONDS

func _end_scenes() -> void:
	for i in 8:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

## "v2" and the first 6 hex digits of the MD5 of the KUD fighters' scripts, so
## rows from different versions of their moves can be told apart.
func _kud_version() -> String:
	var all := ""
	for file: String in ["kud_fighter", "kud_malko", "kud_bojko", "kud_stipki"]:
		all += FileAccess.get_md5("res://scripts/actors/%s.gd" % file)
	return "v2-" + all.md5_text().left(6)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _finish() -> void:
	row["backouts"] = bot.backouts if bot != null else "-"
	if bot != null and not bot.shift_spots.is_empty():
		print("  bot shifted off a wall edge %d times at %s" % [bot.shift_spots.size(), str(bot.shift_spots)])
	row["fell"] = " ".join(row["fell"]) if not (row["fell"] as Array).is_empty() else "-"
	if not row.has("stage"):
		row["stage"] = summit.stage if summit != null else "-"
	var values: Array[String] = []
	for column: String in COLUMNS:
		values.append(str(row.get(column, "-")))
	print("RESULT " + ", ".join(PackedStringArray(COLUMNS.map(func(c: String) -> String: return "%s=%s" % [c, str(row.get(c, "-"))]))))
	print("wall seconds %.0f" % ((Time.get_ticks_msec() - started_msec) / 1000.0))
	var path := ProjectSettings.globalize_path(CSV)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var fresh := not FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.READ_WRITE if not fresh else FileAccess.WRITE)
	if file != null:
		file.seek_end()
		if fresh:
			file.store_line(",".join(PackedStringArray(COLUMNS)))
		file.store_line(",".join(PackedStringArray(values.map(func(v: String) -> String: return "\"%s\"" % v if v.contains(",") else v))))
		file.close()
	get_tree().quit(0)
