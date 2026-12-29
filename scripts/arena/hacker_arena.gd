extends Node2D
## The hacker arena: a test bench, separate from the story, where the game's
## fighters fight each other on their own to find out who is strongest. They
## fight on the Lasta's top deck (ArenaWorld) with their real classes, stats and
## powers; ArenaTeams puts them on two teams so each side only hits the other,
## whichever side they are on in the story. ArenaRoster lists who can fight and
## how each one is made; ArenaMcAi fights as the MC.
##
## Run it with: godot --path . res://scenes/hacker_arena.tscn
##   The picker opens: up to two fighters a side, from the whole roster.
##   Start straight into a fight with: -- --a=mc:iron_spear+opto --b=flaps+pumpoo
##   (fighter ids from ArenaRoster joined with "+", or a group id: parrots,
##   kiwis, turtles, squad, admins; opto:skamp is Opto without his new powers).
## --opto=skamp or --opto=cruiser (picker, batch, tournament) makes plain "opto"
## the Skamp or the cruiser version; without it plain "opto" is the storm version. Batch workers are
## given the same --opto.
##   Dvornik's Admins, zvonko and mladen (KizaruAdmin), are paired by
##   start_fight when both are on one team, so they cover each other and
##   combo; with no Krešo on the deck his pauses never happen. Alone, each
##   fights his solo way. An Admin is beaten when he sits down.
## Batch mode, with no window:
##   godot --headless --path . res://scenes/hacker_arena.tscn -- --batch --rounds=20
##   Fights `rounds` times, sides swapped every other round:
##     - every one-on-one pairing of ArenaRoster.FIGHTERS (the MC six times:
##       with the sword, the spear and the bow, in the "now" and the "early"
##       loadout);
##     - a fixed set of two-on-two pairings: every pairing of the BATCH_PAIRS
##       that have nobody in common;
##     - every pairing of the five whole groups.
##   The fights are shared among --jobs=N worker processes (half the processor
##   cores by default), each run with --fixed-fps 60 so the game runs as fast
##   as the processor allows with the usual 1/60 s physics step. The table is
##   printed and written to reports/arena/ (or --report-dir=PATH) as
##   arena_report.md and CSV files. --jobs=1 runs everything in this process,
##   sped up with Engine.time_scale. --only=duel, --only=pair or --only=group
##   runs one kind of pairing.
## Tournament, with no window:
##   godot --headless --path . res://scenes/hacker_arena.tscn -- --tournament --mc=now --seed=1
##   Add --draw to draw seeds 3-4, 5-8 and 9 and up into the bracket at random.
##   Add --shuffle to draw every entrant's place in the bracket at random
##   (from --seed) instead of seeding by the ranking; the reports then show no
##   seed numbers and no upsets.
##   Davor fights in the Elite Armor; add --plain-davor to enter him without it.
##   Dvornik fights in the Elite Armor; add --plain-dvornik to enter him without it.
##   Add --ledomat-donat to enter Donat as he is after Ledomat (+24 health,
##   +3 damage, Crosscut) in Donat's place.
##   Add --without=mc,donat,roko to leave those fighters out of the bracket.
##   A one-on-one knockout tournament (ArenaTournament) of every character once,
##   seeded from the latest batch's one-on-one ranking, with the MC in the
##   "now" (default), "cruiser" (with the cruiser Opto), "breecia" or "early" loadout. Prints the bracket round by round and
##   writes tournament_<loadout>.md, .json and a bracket picture .png to
##   reports/arena/ (or --report-dir=PATH). The same --seed gives the same
##   start spots. With --pairs it is the pairs tournament instead
##   (ArenaTournament.STORY_PAIRS, two on two), written as tournament_pairs_<loadout>.*.
##
## Picker keys: arrows move the cursor (Up from the roster's top row goes to the
## slots, Up again to FIGHT), Enter puts the fighter under the cursor in the
## gold slot (or starts the fight on FIGHT), Del or Backspace empties the slot,
## Tab moves to the next slot, Left/Right on a slot with the MC changes his
## weapon, L switches him between the "now", "cruiser", "breecia" and "early" loadouts
## and Opto between "Opto (cruiser)", with Shield Armour, Hammer, Cage and Hand
## (default), "Opto (storm)", with everything he has by the storm, and
## "Opto (Skamp)", without Ball Run, Ball Roll, Shield Link and Gregorio's
## +20% (ArenaRoster.SKAMP_OPTO), G puts a
## whole group on the gold slot's side (press again for the next group, then
## back to two slots), F starts the fight from anywhere.
## P in the picker chooses whether the user plays: off, side A's Lastans or
## side B's Lastans (the MC, Donat, Davor and Opto on that side; ArenaWorld.play).
## In a fight: Space pause, R rerun the same setup, 1-3 speed (1x, 2x, 4x),
## Tab or Esc back to the picker. While the user plays, the game's own keys
## move and fight (arrows or WASD, Space, the Shift and Ctrl chords, X, C, Z,
## G), 1-4 change bodies (MC, Donat, Davor, Opto), P pauses, the speed stays at
## 1x, and R, Tab and Esc work as above.
##
## The MC's health, Brine, drills, Glitching and armor are read from the save
## when there is one (the save is only read, never written), and otherwise are
## the reference MC of ArenaRoster.mc_loadout; batch runs always use the
## reference MC. The arena never saves. GameState is changed in memory only.

signal fight_finished(result: Dictionary)

const DUEL_LIMIT := 150.0
const PAIR_LIMIT := 180.0
const GROUP_LIMIT := 240.0
## Speeds for the 1-3 keys.
const SPEEDS := [1.0, 2.0, 4.0]
const BATCH_TIME_SCALE := 40.0
## The pairs of the batch's two-on-two sample: every pair of the squad; the two
## strongest pairs of each hacker group by the one-on-one ranking of the first
## 20-round batch (the group's best fighter with its second and with its
## third); and mixed pairs of fighters from different groups, including the
## early MC with Donat. Every pairing of two of these with nobody in common and
## at most one MC is fought.
const BATCH_PAIRS := [
	"mc+donat", "mc+davor", "mc+opto", "donat+davor", "donat+opto", "davor+opto",
	"luster+puffa", "luster+ruff",
	"flaps+burrow", "flaps+snoot",
	"pumpoo+sandro", "pumpoo+carrotnose",
	"roko+pyjama", "roko+jumpsuit",
	"flaps+pumpoo", "luster+roko", "davor+flaps", "opto+pumpoo", "mc:bronze_sword:early+donat",
]
const NOTES := [
	"Fighters keep their own classes, stats and powers. Only the world around them is the arena's: two teams instead of the hackers and the party (scripts/arena/arena_teams.gd). Any fighter can be on either team, next to anyone.",
	"Party fighters (MC, Donat, Davor, Opto) on opposite teams fight each other through an invisible stand-in that passes their hits on (scripts/arena/arena_proxy.gd): the companions' own code only ever picks a hacker as a target.",
	"Every Enemy is relentless (chases across the whole deck); in the story the basic Hacker and Phase Hacker are not.",
	"Companions (Donat, Davor, Opto) have the order \"hunt\" with no hunt area, so they go for the nearest opponent, at their full health. Opto has his Skamp-flight powers, and in the storm version (the default) also Ball Run, Ball Roll, Shield Link and Gregorio's training (+60 health, +20% damage, 20% faster attacks).",
	"The MC in batch runs is the reference MC: as he arrives at Skamp in the story (100 health from graduating, Brine and Davor's drills; Glitching I; Iron Armor; plain arrows), with the Iron Sword, Iron Spear or Service Bow. An arena AI fights for him through the real Player node (scripts/arena/arena_mc_ai.gd); it reacts to a warning only after 0.2 s, shoots with no lead and only along the four directions.",
	"The cruiser Opto (opto:cruiser) is Opto as he leaves Greblo's cruiser: 220 health, +44% damage, Shield Armour, Hammer, Cage and Hand from 100 shield material, and an arena AI (scripts/arena/arena_opto_ai.gd) that sees a warning 0.2 s late, swings at most every 0.6 s and waits 6 s between two Cages. The cruiser MC (mc:<weapon>:cruiser) has 150 health, Glitching I-III and an AI that uses Ground Wave, Trap and Wall (scripts/arena/arena_mc_ground_ai.gd). Neither is in the batch's own list of fighters.",
	"The early MC: 100 health, no Brine, no drills, no Glitching, Bronze Armor, plain arrows, with the Bronze Sword, Bronze Spear or Bronze Bow.",
	"Opto's shield protects his own team, whoever is on it, and stops the other team's shots; in the story it protects the party and stops the hackers' shots.",
	"Sandro's mind control works only on companions (RaidSoldier), as in the story.",
	"Sandro in disguise is hidden from both sides' targeting, as SmokvaWorld hides him from the party.",
	"Flaps' yolk slows the other team only (in the story it slows everyone but the Kiwis); Roko's tar slows the other team only (in the story it slows the MC's side).",
	"Pumpoo refills his tank on his own side of the deck; the Lasta's deck has no standpipe.",
	"Donat in the duel never drops below 1 health in his own code; the arena counts him beaten at 1 health and stops him.",
	"In the story the Parrots take turns at the MC (SmokvaWorld._pass_parrot_turns); here they all press at once, on the nearest opponent.",
	"Ruff's decoy and Mr. CarrotNose's snowmen fight for their team and can be hit, but the fight ends when all the fighters who started it are beaten.",
	"Dvornik's Admins pair up (cover and combo) only when both are on one team. There is no Krešo on the deck, so Zvonko never bonks him and neither stops to write up or argue. Mladen's rule book reacts only to the other team's powers.",
	"Mladen's seal stops the powers of the MC, Donat, Davor and Opto only, as in the story; the hackers, Parrots, Kiwis, Turtles and the other Admin have no seal check and keep theirs.",
]

var world: ArenaWorld
## False when another script (the smoke test) drives the arena.
var interactive := true
var running := false
var fight: Dictionary = {}
var _directors: Array[Node] = []
var _round_rng := RandomNumberGenerator.new()
var _speed_index := 0
var _status: Label
var _result: Label
var _help: Label
var _overlay: Overlay
var _picker: Picker
var _visual_round := 0
## The last setup started from the picker, for R.
var _last_setup: Array = []
var _tournament: ArenaTournament
var _bracket: ArenaBracketView
## The tournament match being watched, {} when none.
var _tmatch: Dictionary = {}
var _abort_match := false
var _tournament_level := "now"
## Visual mode: fighters per entrant of the tournament shown (P goes 1, 2, 3),
## and every tournament made so far by team size, so each keeps its progress.
var _tournament_size := 1
var _tournaments := {}
## Which side's Lastans the user plays in picker fights: -1 none, 0 side A, 1 side B.
var play_side := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = ArenaTeams.AFTER_SLOTS + 1
	var args := _args() if interactive else {}
	_make_world(String(args.get("ground", "lasta")))
	var visual := interactive and not args.has("worker") and not args.has("batch")
	ArenaRoster.mc_loadout(visual)
	ArenaRoster.opto_new_powers = String(args.get("opto", "storm")) != "skamp"
	ArenaRoster.opto_cruiser = String(args.get("opto", "storm")) == "cruiser"
	if not interactive:
		return
	if args.has("worker"):
		_run_worker.call_deferred(args)
	elif args.has("batch"):
		_run_batch.call_deferred(args)
	elif args.has("tournament"):
		_run_tournament.call_deferred(args)
	else:
		_build_visual(args)

static func _args() -> Dictionary:
	var parsed := {}
	for arg in OS.get_cmdline_user_args():
		var text := arg.trim_prefix("--")
		if "=" in text:
			parsed[text.get_slice("=", 0)] = text.substr(text.find("=") + 1)
		else:
			parsed[text] = true
	return parsed

# ---------- one fight ----------

## Starts a fight of side A against side B. `round` swaps the sides (odd rounds
## put A on team 1, on the right) and seeds the start spots. Returns at once;
## fight_finished is emitted when it ends.
func start_fight(side_a: Array, side_b: Array, round: int, limit: float) -> void:
	clear_fight()
	ArenaRoster.apply_opto_powers(ArenaRoster.opto_powers_for(side_a, side_b))
	var a_team := round % 2
	_round_rng.seed = hash("%s|%s|%d" % [",".join(side_a), ",".join(side_b), round])
	seed(_round_rng.randi())
	var tag := "r%d" % round
	var teams_ids := [side_a, side_b] if a_team == 0 else [side_b, side_a]
	for team in 2:
		var ids: Array = teams_ids[team]
		var turtles: Array[SnowTurtle] = []
		var admins := {}
		for i in ids.size():
			var at := _start_spot(team, i, ids.size())
			var node := ArenaRoster.spawn(world, String(ids[i]), team, at, tag)
			if node is SnowTurtle:
				turtles.append(node)
			if node is KizaruAdmin:
				admins[(node as KizaruAdmin).kind()] = node
		if admins.size() == 2:
			# Both Admins on one team cover each other and combo, as on the
			# Istrator. There is no Krešo on the deck, so his place is left out.
			KizaruAdmin.pair(admins["zvonko"], admins["mladen"], Vector2.INF, null)
		if not turtles.is_empty():
			var director := ArenaTurtleDirector.new(world.teams, team)
			director.turtles = turtles
			world.add_child(director)
			_directors.append(director)
	fight = {"a": side_a, "b": side_b, "round": round, "a_team": a_team, "limit": limit, "elapsed": 0.0,
		"kind": fight_kind(side_a, side_b)}
	running = true
	if _result != null:
		_result.text = ""

## "duel" for one on one, "group" when a side is a whole group of three or
## more, "pair" otherwise (two on two, one on two).
static func fight_kind(side_a: Array, side_b: Array) -> String:
	if side_a.size() == 1 and side_b.size() == 1:
		return "duel"
	if side_a.size() > 2 or side_b.size() > 2:
		return "group"
	return "pair"

static func limit_for(side_a: Array, side_b: Array) -> float:
	match fight_kind(side_a, side_b):
		"duel":
			return DUEL_LIMIT
		"pair":
			return PAIR_LIMIT
	return GROUP_LIMIT

func _start_spot(team: int, index: int, count: int) -> Vector2:
	# The ground's start columns (team on the left and on the right) and the
	# rows they stand in (ArenaWorld.GROUNDS "spots").
	var spots: Array = ArenaWorld.GROUNDS[world.ground]["spots"]
	var x: float = spots[0] if team == 0 else spots[1]
	var y := lerpf(spots[2], spots[3], 0.5 if count <= 1 else float(index) / float(count - 1))
	x += (index % 2) * (-22.0 if team == 0 else 22.0)
	return world.walkable(Vector2(x + _round_rng.randf_range(-8.0, 8.0), y + _round_rng.randf_range(-5.0, 5.0)))

## Removes everyone from the deck. The nodes are freed at the end of the frame.
func clear_fight() -> void:
	running = false
	for node in world.actors_root.get_children():
		node.queue_free()
	for director in _directors:
		if is_instance_valid(director):
			director.queue_free()
	_directors.clear()
	world.teams.clear()
	world.stop_playing()
	world.use_mc(null)

func _physics_process(delta: float) -> void:
	if not running or get_tree().paused:
		return
	fight["elapsed"] = float(fight["elapsed"]) + delta
	var a_team := int(fight["a_team"])
	var a_left := world.teams.standing_count(a_team)
	var b_left := world.teams.standing_count(1 - a_team)
	if a_left > 0 and b_left > 0 and float(fight["elapsed"]) < float(fight["limit"]):
		return
	var winner := "draw"
	if a_left > 0 and b_left == 0:
		winner = "a"
	elif b_left > 0 and a_left == 0:
		winner = "b"
	running = false
	var result := {
		"kind": fight["kind"], "a": side_id(fight["a"]), "b": side_id(fight["b"]), "round": fight["round"], "a_team": a_team,
		"winner": winner, "seconds": snappedf(float(fight["elapsed"]), 0.01),
		"a_health": snappedf(_side_health(a_team), 0.001), "b_health": snappedf(_side_health(1 - a_team), 0.001),
	}
	if _result != null:
		_result.text = _result_line(result)
	fight_finished.emit(result)

## The side's id for the report: its group id when it is a whole group, else
## its fighters joined with "+".
static func side_id(ids: Array) -> String:
	if ids.size() == 1:
		return String(ids[0])
	for group: String in ArenaRoster.GROUPS:
		if ArenaRoster.GROUPS[group] == ids:
			return group
	return "+".join(ids)

func _side_health(team: int) -> float:
	var total := 0.0
	var count := 0
	for entry in world.teams.fighters:
		if bool(entry["counts"]) and int(entry["team"]) == team:
			total += world.teams.health_share(entry["node"])
			count += 1
	return total / maxf(1.0, float(count))

func _result_line(result: Dictionary) -> String:
	var a := ArenaRoster.display_name(result["a"])
	var b := ArenaRoster.display_name(result["b"])
	match String(result["winner"]):
		"a":
			return "%s beat %s in %.1f s, with %d%% health left." % [a, b, result["seconds"], roundi(float(result["a_health"]) * 100.0)]
		"b":
			return "%s beat %s in %.1f s, with %d%% health left." % [b, a, result["seconds"], roundi(float(result["b_health"]) * 100.0)]
	return "Draw at the %d s time limit: %s %d%%, %s %d%% health left." % [int(fight["limit"]), a, roundi(float(result["a_health"]) * 100.0), b, roundi(float(result["b_health"]) * 100.0)]

## Fights one fight to the end and returns its record.
func run_fight(side_a: Array, side_b: Array, round: int, limit: float) -> Dictionary:
	await get_tree().physics_frame
	start_fight(side_a, side_b, round, limit)
	var result: Dictionary = await fight_finished
	clear_fight()
	return result

# ---------- batch ----------

## Every pairing to fight: [kind, side A ids, side B ids].
static func all_pairings(only: String = "") -> Array:
	var list := []
	if only in ["", "group"]:
		for i in ArenaRoster.GROUP_ORDER.size():
			for j in range(i + 1, ArenaRoster.GROUP_ORDER.size()):
				list.append(["group", ArenaRoster.members(ArenaRoster.GROUP_ORDER[i]), ArenaRoster.members(ArenaRoster.GROUP_ORDER[j])])
	if only in ["", "pair"]:
		for i in BATCH_PAIRS.size():
			for j in range(i + 1, BATCH_PAIRS.size()):
				var a := ArenaRoster.members(BATCH_PAIRS[i])
				var b := ArenaRoster.members(BATCH_PAIRS[j])
				if ArenaRoster.can_fight(a, b):
					list.append(["pair", a, b])
	if only in ["", "duel"]:
		for i in ArenaRoster.FIGHTERS.size():
			for j in range(i + 1, ArenaRoster.FIGHTERS.size()):
				var a: String = ArenaRoster.FIGHTERS[i]
				var b: String = ArenaRoster.FIGHTERS[j]
				if ArenaRoster.can_fight([a], [b]):
					list.append(["duel", [a], [b]])
	return list

## The fights of one shard, as [pairing, round] pairs. Fights are dealt out one
## at a time, so long and short pairings spread evenly over the shards.
static func shard_tasks(pairings: Array, rounds: int, shard: int, shards: int) -> Array:
	var tasks := []
	var index := 0
	for round in rounds:
		for pairing in pairings:
			if index % shards == shard:
				tasks.append([pairing, round])
			index += 1
	return tasks

func run_tasks(tasks: Array, on_result: Callable = Callable()) -> Array:
	var rows := []
	var started := Time.get_ticks_msec()
	for i in tasks.size():
		var pairing: Array = tasks[i][0]
		var row: Dictionary = await run_fight(pairing[1], pairing[2], int(tasks[i][1]), limit_for(pairing[1], pairing[2]))
		rows.append(row)
		if on_result.is_valid():
			on_result.call(row, i + 1, tasks.size(), Time.get_ticks_msec() - started)
	return rows

func _run_worker(args: Dictionary) -> void:
	var rounds := int(args.get("rounds", 20))
	var parts := String(args.get("shard", "0/1")).split("/")
	var shard := int(parts[0])
	var shards := maxi(1, int(parts[1]) if parts.size() > 1 else 1)
	var out := String(args.get("out", ""))
	var tasks := shard_tasks(all_pairings(String(args.get("only", ""))), rounds, shard, shards)
	var file := FileAccess.open(out, FileAccess.WRITE) if not out.is_empty() else null
	if file != null:
		file.store_line(",".join(ArenaReport.FIGHT_FIELDS))
		file.flush()
	_fast_physics(not args.has("fixed-fps-run"))
	await run_tasks(tasks, func(row: Dictionary, _done: int, _total: int, _ms: int) -> void:
		if file != null:
			file.store_line(ArenaReport.row_to_csv(row))
			file.flush())
	if file != null:
		file.close()
	get_tree().quit()

## Speeds up the game in this process: more physics steps per second with the
## same 1/60 s step.
func _fast_physics(on: bool) -> void:
	if not on:
		return
	Engine.time_scale = BATCH_TIME_SCALE
	Engine.physics_ticks_per_second = int(60.0 * BATCH_TIME_SCALE)
	Engine.max_physics_steps_per_frame = int(60.0 * BATCH_TIME_SCALE)
	Engine.max_fps = 0

func _run_batch(args: Dictionary) -> void:
	var rounds := maxi(1, int(args.get("rounds", 20)))
	var only := String(args.get("only", ""))
	var jobs := maxi(1, int(args.get("jobs", maxi(1, OS.get_processor_count() / 2))))
	var report_dir := String(args.get("report-dir", ProjectSettings.globalize_path("res://reports/arena")))
	var pairings := all_pairings(only)
	var total := pairings.size() * rounds
	print("Hacker arena batch: %d pairings x %d rounds = %d fights on %d job(s)." % [pairings.size(), rounds, total, jobs])
	var started := Time.get_ticks_msec()
	var rows := []
	if jobs == 1:
		_fast_physics(true)
		rows = await run_tasks(shard_tasks(pairings, rounds, 0, 1), func(_row: Dictionary, done: int, count: int, ms: int) -> void:
			if done % 25 == 0 or done == count:
				print("  %d/%d fights, %.0f s" % [done, count, ms / 1000.0]))
	else:
		rows = await _run_workers(rounds, only, jobs, total)
	var settings := {"rounds": rounds, "duel_limit": DUEL_LIMIT, "pair_limit": PAIR_LIMIT, "group_limit": GROUP_LIMIT, "notes": NOTES}
	ArenaReport.print_tables(rows)
	var report := ArenaReport.write(rows, report_dir, settings)
	print("%d fights in %.0f s. Report: %s" % [rows.size(), (Time.get_ticks_msec() - started) / 1000.0, report if not report.is_empty() else "NOT WRITTEN"])
	get_tree().quit(0 if not report.is_empty() and rows.size() == total else 1)

func _run_workers(rounds: int, only: String, jobs: int, total: int) -> Array:
	var temp := OS.get_cache_dir().path_join("paprika_hacker_arena_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(temp)
	var pids: Array[int] = []
	var outs: Array[String] = []
	for shard in jobs:
		var out := temp.path_join("shard_%d.csv" % shard)
		outs.append(out)
		var worker_args := ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "res://scenes/hacker_arena.tscn", "--",
			"--worker", "--fixed-fps-run", "--rounds=%d" % rounds, "--shard=%d/%d" % [shard, jobs], "--out=" + out, "--ground=" + world.ground,
			"--opto=" + ArenaRoster.opto_version("opto").get_slice(":", 1)]
		if not only.is_empty():
			worker_args.append("--only=" + only)
		pids.append(OS.create_process(OS.get_executable_path(), worker_args))
	var last_report := 0
	while true:
		await get_tree().create_timer(1.0, true, false, true).timeout
		var running_count := 0
		for pid in pids:
			if pid > 0 and OS.is_process_running(pid):
				running_count += 1
		var done := 0
		for out in outs:
			if FileAccess.file_exists(out):
				done += maxi(0, FileAccess.get_file_as_string(out).count("\n") - 1)
		if done - last_report >= 200 or running_count == 0:
			print("  %d/%d fights, %d worker(s) running" % [done, total, running_count])
			last_report = done
		if running_count == 0:
			break
	var rows := []
	for out in outs:
		rows.append_array(ArenaReport.read_rows(out))
		DirAccess.remove_absolute(out)
	DirAccess.remove_absolute(temp)
	return rows

# ---------- tournament ----------

## Fights one tournament match to its end, game by game. Returns false when a
## watched match was stopped (Esc), with the match's games forgotten.
func play_match(t: ArenaTournament, m: Dictionary) -> bool:
	_abort_match = false
	while m["winner"] == "":
		var result: Dictionary = await run_fight(ArenaRoster.members(m["a"]), ArenaRoster.members(m["b"]), t.game_round(m), t.limit)
		if _abort_match:
			t.reset_match(m)
			return false
		t.record(m, String(result["winner"]), float(result["seconds"]))
	return true

## Fights every match left. With `verbose`, prints each round once it is over.
func run_tournament(t: ArenaTournament, verbose: bool = false) -> void:
	var printed := -1
	while true:
		var m := t.next_match()
		if m.is_empty():
			break
		if verbose:
			for r in range(printed + 1, int(m["round"])):
				_print_round(t, r)
				printed = r
		await play_match(t, m)
	if verbose:
		for r in range(printed + 1, t.rounds.size()):
			_print_round(t, r)
		print("CHAMPION: %s" % ArenaTournament.entrant_name(t.champion()) if t.random_draw else "CHAMPION: %s (seed %d)" % [ArenaTournament.entrant_name(t.champion()), t.seed_of(t.champion())])

func _print_round(t: ArenaTournament, r: int) -> void:
	print("")
	print("%s (best of %d)" % [t.round_name(r).to_upper(), t.best_of_for(t.rounds[r][0])])
	for m: Dictionary in t.rounds[r]:
		if m["a"] != "" or m["b"] != "":
			print("  " + t.match_line(m))

## Writes tournament_<loadout>.md and .json (tournament_pairs_<loadout> for
## the pairs tournament) to `directory`, and the bracket
## picture .png with tools/draw_arena_bracket.py. Returns the markdown's path,
## or "" when it could not be written.
static func write_tournament(t: ArenaTournament, directory: String) -> String:
	DirAccess.make_dir_recursive_absolute(directory)
	var stem := directory.path_join(["tournament_", "tournament_pairs_", "tournament_trios_"][t.team_size() - 1] + t.mc_level)
	var md := FileAccess.open(stem + ".md", FileAccess.WRITE)
	var json := FileAccess.open(stem + ".json", FileAccess.WRITE)
	if md == null or json == null:
		push_error("Could not write the tournament report to " + directory)
		return ""
	md.store_string(t.markdown())
	md.close()
	json.store_string(JSON.stringify(t.to_dict(), "\t"))
	json.close()
	var output := []
	var code := OS.execute("/usr/bin/python3", [ProjectSettings.globalize_path("res://tools/draw_arena_bracket.py"), stem + ".json", stem + ".png"], output, true)
	if code != 0:
		push_warning("The bracket picture was not drawn: " + "".join(output))
	return stem + ".md"

## With `draw`, seeds 3-4, seeds 5-8 and seeds 9 and up are each shuffled
## among themselves from `run_seed`, as in a tennis draw: the 3rd and 4th best
## can each meet the top seed in the semi-final, and the unseeded entrants
## land in any open slot of the bracket.
## `without` leaves out every entrant with one of these fighters in it, matched
## by the id before any ":" (so "mc" leaves out the MC with any weapon). The
## rest keep their order, so the seeds close up.
static func new_tournament(level: String, run_seed: int, rankings_csv: String, pairs: bool = false, draw: bool = false, elite_davor: bool = true, shuffle: bool = false, trios: bool = false, without: PackedStringArray = PackedStringArray(), ledomat_donat: bool = false, opto: String = "", elite_dvornik: bool = true) -> ArenaTournament:
	var seeded := ArenaTournament.seeded_trios(level) if trios else ArenaTournament.seeded_pairs(level, rankings_csv) if pairs else ArenaTournament.seeded_entrants(level, rankings_csv)
	var ids: Array = seeded[0]
	if not without.is_empty():
		ids = ids.filter(func(entrant) -> bool:
			for part in String(entrant).split("+"):
				if part.get_slice(":", 0) in without:
					return false
			return true)
	if draw:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("draw %d" % run_seed)
		for group in [[2, 4], [4, 8], [8, ids.size()]]:
			var lo: int = group[0]
			var hi: int = mini(group[1], ids.size())
			for i in range(hi - 1, lo, -1):
				var j := rng.randi_range(lo, i)
				var keep = ids[i]
				ids[i] = ids[j]
				ids[j] = keep
	if elite_davor:
		for i in ids.size():
			var parts := String(ids[i]).split("+")
			for k in parts.size():
				if parts[k] == "davor":
					parts[k] = ArenaRoster.ELITE_DAVOR
			ids[i] = "+".join(parts)
	if elite_dvornik:
		for i in ids.size():
			var parts := String(ids[i]).split("+")
			for k in parts.size():
				if parts[k] == "dvornik_plain":
					parts[k] = ArenaRoster.ELITE_DVORNIK
			ids[i] = "+".join(parts)
	if level == "cruiser" or not opto.is_empty():
		# The new MC comes with the Opto of the same time, unless --opto names another.
		var version := ArenaRoster.CRUISER_OPTO if opto.is_empty() else "opto:" + opto
		for i in ids.size():
			var parts := String(ids[i]).split("+")
			for k in parts.size():
				if parts[k] == "opto":
					parts[k] = version
			ids[i] = "+".join(parts)
	if ledomat_donat:
		for i in ids.size():
			var parts := String(ids[i]).split("+")
			for k in parts.size():
				if parts[k] == "donat":
					parts[k] = ArenaRoster.LEDOMAT_DONAT
			ids[i] = "+".join(parts)
	if shuffle:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("shuffle %d" % run_seed)
		for i in range(ids.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var keep = ids[i]
			ids[i] = ids[j]
			ids[j] = keep
	var t := ArenaTournament.new(ids, level, run_seed, GROUP_LIMIT if trios else PAIR_LIMIT if pairs else DUEL_LIMIT)
	t.random_draw = shuffle
	if shuffle:
		t.seeding_source = "a random draw of every entrant (seed %d), not the ranking" % run_seed
	else:
		t.seeding_source = seeded[1] + (", with seeds 3-4, 5-8 and 9 and up drawn at random within their groups" if draw else "")
	if not without.is_empty():
		t.seeding_source += ", without %s" % ", ".join(without)
	if ledomat_donat:
		t.seeding_source += ", with Donat after Ledomat (+24 health, +3 damage, Crosscut) in Donat's place"
	return t

func _run_tournament(args: Dictionary) -> void:
	var level := String(args.get("mc", "now"))
	if not level in ArenaRoster.MC_LEVELS:
		push_error("--mc must be one of %s" % ", ".join(ArenaRoster.MC_LEVELS))
		get_tree().quit(1)
		return
	var report_dir := String(args.get("report-dir", ProjectSettings.globalize_path("res://reports/arena")))
	var rankings := String(args.get("rankings", ProjectSettings.globalize_path("res://reports/arena/arena_rankings.csv")))
	var without := PackedStringArray(String(args.get("without", "")).split(",", false))
	var t := new_tournament(level, int(args.get("seed", 1)), rankings, args.has("pairs"), args.has("draw"), not args.has("plain-davor"), args.has("shuffle"), args.has("trios"), without, args.has("ledomat-donat"), String(args.get("opto", "")), not args.has("plain-dvornik"))
	t.ground = world.ground
	print("Hacker arena %stournament: %d entrants, MC %s loadout, seed %d, seeded from %s." % [["", "pairs ", "three-on-three "][t.team_size() - 1], t.entrants.size(), level, t.run_seed, t.seeding_source])
	var started := Time.get_ticks_msec()
	_fast_physics(true)
	await run_tournament(t, true)
	var report := write_tournament(t, report_dir)
	print("Tournament done in %.0f s. Report: %s" % [(Time.get_ticks_msec() - started) / 1000.0, report if not report.is_empty() else "NOT WRITTEN"])
	get_tree().quit(0 if not report.is_empty() else 1)

func open_tournament() -> void:
	if _tournament == null:
		tournament_new()
	_picker.visible = false
	_bracket.visible = true
	for label in [_status, _result, _help]:
		label.visible = false
	get_tree().paused = true

func close_tournament() -> void:
	_bracket.visible = false
	_show_picker(true)

func tournament_new() -> void:
	_tournament = new_tournament(_tournament_level, randi() % 100000, ProjectSettings.globalize_path("res://reports/arena/arena_rankings.csv"), _tournament_size == 2, false, true, false, _tournament_size == 3)
	_tournament.ground = world.ground
	_tournaments[_tournament_size] = _tournament
	_bracket.tournament = _tournament
	_bracket.show_champion = false

## Goes on from the one-on-one to the pairs to the three-on-three tournament
## and back, keeping each one's progress.
func tournament_toggle_pairs() -> void:
	_tournament_size = _tournament_size % 3 + 1
	if _tournaments.has(_tournament_size):
		_tournament = _tournaments[_tournament_size]
		_bracket.tournament = _tournament
		_bracket.show_champion = false
	else:
		tournament_new()
	_tournament_level = _tournament.mc_level

## Switches the MC between the loadouts; only before the first match.
func tournament_toggle_level() -> void:
	if _tournament.started():
		return
	var levels: Array = ArenaRoster.MC_LEVELS
	_tournament_level = String(levels[wrapi(levels.find(_tournament_level) + 1, 0, levels.size())])
	tournament_new()

func tournament_play_next() -> void:
	var m := _tournament.next_match()
	if m.is_empty():
		_bracket.show_champion = _tournament.champion() != ""
		return
	_tmatch = m
	_bracket.visible = false
	for label in [_status, _result, _help]:
		label.visible = true
	_help.text = "Space pause   1-3 speed   Esc stop the match (its games are forgotten)"
	_result.text = ""
	Engine.time_scale = SPEEDS[_speed_index]
	get_tree().paused = false
	var done := await play_match(_tournament, m)
	_tmatch = {}
	if done:
		_result.text = "%s win%s the match %d-%d." % [ArenaTournament.entrant_name(m["winner"]), "" if _tournament.is_pairs() else "s", maxi(int(m["wins_a"]), int(m["wins_b"])), mini(int(m["wins_a"]), int(m["wins_b"]))]
		await get_tree().create_timer(1.5, true, false, true).timeout
	_help.text = "Space pause   R rerun   1-3 speed   Tab or Esc: picker"
	open_tournament()
	_bracket.show_champion = _tournament.champion() != ""

## Fights the rest of the bracket at batch speed, without watching.
func tournament_simulate() -> void:
	if _tournament.next_match().is_empty():
		return
	_bracket.busy = true
	var saved := [Engine.time_scale, Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame]
	get_tree().paused = false
	_fast_physics(true)
	while not _tournament.next_match().is_empty():
		var m := _tournament.next_match()
		_bracket.message = "Simulating: %s, %s against %s ..." % [_tournament.round_name(int(m["round"])), ArenaTournament.entrant_name(m["a"]), ArenaTournament.entrant_name(m["b"])]
		await play_match(_tournament, m)
	Engine.time_scale = saved[0]
	Engine.physics_ticks_per_second = saved[1]
	Engine.max_physics_steps_per_frame = saved[2]
	_bracket.message = ""
	_bracket.busy = false
	get_tree().paused = true
	_bracket.show_champion = true

## Makes the world on `ground` (an ArenaWorld.GROUNDS key; --ground=phoenix).
func _make_world(ground: String) -> void:
	if not ArenaWorld.GROUNDS.has(ground):
		push_error("--ground must be one of %s" % ", ".join(ArenaWorld.GROUND_ORDER))
		ground = "lasta"
	world = ArenaWorld.new()
	world.ground = ground
	world.name = "ArenaWorld"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	move_child(world, 0)

## Visual mode: moves the arena to the next ground (M in the picker). The
## fighters chosen stay chosen.
func next_ground() -> void:
	if running:
		return
	clear_fight()
	var order: Array = ArenaWorld.GROUND_ORDER
	var ground: String = order[(order.find(world.ground) + 1) % order.size()]
	var old := world
	remove_child(old)
	old.queue_free()
	_make_world(ground)
	_dress_world()

## The camera and the team rings, which live in the world.
func _dress_world() -> void:
	world.add_camera()
	_overlay = Overlay.new()
	_overlay.teams = world.teams
	_overlay.world = world
	world.add_child(_overlay)

# ---------- visual mode ----------

func _build_visual(args: Dictionary) -> void:
	# The game's key bindings, which Main makes when the game starts; the
	# played bodies read them.
	var main: Node = load("res://scripts/main.gd").new()
	main.call("_ensure_input_actions")
	main.free()
	_dress_world()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_status = _label(layer, Vector2(8, 4), Vector2(624, 14), 9)
	_result = _label(layer, Vector2(8, 330), Vector2(624, 14), 9)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help = _label(layer, Vector2(8, 344), Vector2(624, 12), 7)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.text = "Space pause   R rerun   1-3 speed   Tab or Esc: picker"
	_picker = Picker.new()
	_picker.arena = self
	layer.add_child(_picker)
	_bracket = ArenaBracketView.new()
	_bracket.arena = self
	_bracket.visible = false
	layer.add_child(_bracket)
	var weapon := ArenaRoster.with_weapon(ArenaRoster.saved_weapon())
	_picker.slots = [weapon, ArenaRoster.CRUISER_OPTO, ArenaRoster.ELITE_DVORNIK, ""]
	if args.has("a") and args.has("b"):
		_picker.set_side(0, String(args["a"]))
		_picker.set_side(1, String(args["b"]))
		start_from_picker()
	else:
		_show_picker(true)

func _label(parent: Node, at: Vector2, size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.size = size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Picker.CREAM)
	label.add_theme_color_override("font_shadow_color", Picker.INK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label

func _show_picker(on: bool) -> void:
	_picker.visible = on
	for label in [_status, _result, _help]:
		label.visible = not on
	get_tree().paused = on

## Leaves the arena for the title screen. Nothing is saved; the fighters' health,
## powers and gear in GameState are put back to a new game's.
func leave() -> void:
	clear_fight()
	Engine.time_scale = 1.0
	get_tree().paused = false
	GameState.start_new_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")

## Starts the picker's setup (or reruns it).
func start_from_picker() -> void:
	var sides := _picker.sides()
	if not _picker.problem().is_empty():
		return
	_last_setup = sides
	_show_picker(false)
	_visual_round += 1
	await get_tree().physics_frame
	clear_fight()
	await get_tree().physics_frame
	start_fight(sides[0], sides[1], _visual_round, limit_for(sides[0], sides[1]))
	_start_playing()
	_refresh_status()

func _rerun() -> void:
	if _last_setup.is_empty():
		return
	_visual_round += 1
	get_tree().paused = false
	await get_tree().physics_frame
	clear_fight()
	await get_tree().physics_frame
	start_fight(_last_setup[0], _last_setup[1], _visual_round, limit_for(_last_setup[0], _last_setup[1]))
	_start_playing()

## Hands the chosen side's Lastans to the user (play_side), at 1x speed.
func _start_playing() -> void:
	if play_side < 0 or fight.is_empty():
		_set_help()
		return
	var team := int(fight["a_team"]) if play_side == 0 else 1 - int(fight["a_team"])
	if world.play(team):
		_speed_index = 0
		Engine.time_scale = SPEEDS[0]
	elif _result != null:
		_result.text = "Side %s has no Lastans to play; the AI fights for everyone." % ["A", "B"][play_side]
	_set_help()

func _set_help() -> void:
	if _help == null:
		return
	if world.playing():
		_help.text = "Arrows/WASD move   Space attack   Shift/Ctrl glitch   1-4 body   P pause   R rerun   Tab or Esc: picker"
	else:
		_help.text = "Space pause   R rerun   1-3 speed   Tab or Esc: picker"

func _refresh_status() -> void:
	if _status == null or fight.is_empty():
		return
	var names := "%s  vs  %s" % [ArenaRoster.display_name(side_id(fight["a"])), ArenaRoster.display_name(side_id(fight["b"]))]
	var time := "%.0f s" % float(fight.get("elapsed", 0.0))
	var paused := "  PAUSED" if get_tree().paused else ""
	var sides := "  (side A on the %s)" % ("left" if int(fight["a_team"]) == 0 else "right")
	_status.text = "%s   %s   speed %dx%s%s" % [names, time, int(SPEEDS[_speed_index]), paused, sides]
	if world.playing():
		var you := "nobody (all out)"
		if world.played != null:
			you = String(world.teams.entry_of(world.played).get("name", ""))
		_status.text += "   you: %s" % you
	if not _tmatch.is_empty():
		var m := _tmatch
		names = "%s %d - %d %s" % [ArenaTournament.entrant_name(m["a"]), m["wins_a"], m["wins_b"], ArenaTournament.entrant_name(m["b"])]
		var draws := ", %d drawn" % m["draws"] if int(m["draws"]) > 0 else ""
		_status.text = "%s, game %d (best of %d%s):  %s   %s   speed %dx%s" % [_tournament.round_name(int(m["round"])), (m["games"] as Array).size() + 1,
			_tournament.best_of_for(m), draws, names, time, int(SPEEDS[_speed_index]), paused]

func _process(_delta: float) -> void:
	if _status != null and _status.visible:
		_refresh_status()

func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _picker == null or key == null or not key.pressed:
		return
	if _picker.visible:
		if _picker.handle_key(key):
			get_viewport().set_input_as_handled()
		return
	if _bracket.visible:
		if _bracket.handle_key(key):
			get_viewport().set_input_as_handled()
		return
	if key.echo:
		return
	if world.playing() and key.keycode in [KEY_SPACE, KEY_1, KEY_2, KEY_3, KEY_4]:
		# The fighter's keys; while paused they do nothing.
		get_viewport().set_input_as_handled()
		return
	match key.keycode:
		KEY_SPACE:
			get_tree().paused = not get_tree().paused
		KEY_P:
			if not world.playing():
				return
			get_tree().paused = not get_tree().paused
		KEY_R:
			if _tmatch.is_empty():
				_rerun()
		KEY_TAB, KEY_ESCAPE:
			if _tmatch.is_empty():
				_show_picker(true)
			else:
				# Ends the game at once; play_match then forgets the match.
				_abort_match = true
				get_tree().paused = false
				fight["limit"] = 0.0
		KEY_1, KEY_2, KEY_3:
			_speed_index = int(key.keycode - KEY_1)
			Engine.time_scale = SPEEDS[_speed_index]
		_:
			return
	get_viewport().set_input_as_handled()
	_refresh_status()

## Names and health bars over every fighter, drawn above everything on the deck.
class Overlay extends Node2D:
	var teams: ArenaTeams
	var world: ArenaWorld
	const TEAM_COLOURS := [Color("5fd6d3"), Color("d94b4b")]

	func _ready() -> void:
		z_index = 4000
		z_as_relative = false

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for entry in teams.fighters:
			# A helper (a Two-Tone copy, a snowman) can be freed mid-fight:
			# check the entry before casting it.
			if not is_instance_valid(entry["node"]):
				continue
			var node := entry["node"] as Node2D
			if not node.is_inside_tree() or (node is Player and teams.mc_beaten):
				continue
			if not node.visible and not teams.is_beaten(node):
				continue
			var counts := bool(entry["counts"])
			var top := node.global_position + Vector2(0, -50 if counts else -40)
			var colour: Color = TEAM_COLOURS[int(entry["team"])]
			var share := teams.health_share(node)
			var width := 30.0 if counts else 18.0
			draw_rect(Rect2(top + Vector2(-width * 0.5 - 1, 7), Vector2(width + 2, 4)), Color("1c1730"))
			draw_rect(Rect2(top + Vector2(-width * 0.5, 8), Vector2(width * share, 2)), colour if share > 0.0 else Color.GRAY)
			var text := String(entry["name"])
			if teams.is_beaten(node):
				text += " (out)"
			draw_string(font, top + Vector2(-40, 4), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 7, colour.lightened(0.3) if counts else Color(colour, 0.7))
			if world != null and node == world.played:
				# A gold arrow over the body the user is in.
				var tip := top + Vector2(0, -3)
				draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4, -6), tip + Vector2(4, -6)]), Picker.GOLD)

## The fighter picker (art/concepts/hacker_arena_picker_concept.png): two slots
## for side A and two for side B at the top, the roster below in one row per
## group. The deck shows behind it, darkened.
class Picker extends Control:
	const INK := Color("1c1730")
	const PANEL := Color("29253b")
	const CELL := Color("302b3a")
	const CELL_EDGE := Color("57506d")
	const CREAM := Color("f7f1dd")
	const GOLD := Color("f5c34c")
	const MUTED := Color("b6adbf")
	const SIDE_COLOURS := [Color("5fd6d3"), Color("d94b4b")]
	const SLOT_BOXES := [Rect2(16, 54, 236, 50), Rect2(16, 110, 236, 50), Rect2(388, 54, 236, 50), Rect2(388, 110, 236, 50)]
	## VISIBLE_ROWS rows of ROW_PITCH under the heading show at once; the others scroll into
	## view (arrows or mouse wheel), with a scroll bar at the box's right edge. The key help
	## goes below the box.
	const ROSTER_BOX := Rect2(16, 169, 608, 166)
	const CELL_SIZE := Vector2(100, 19)
	const ROW_TOP := 185.0
	const ROW_PITCH := 21.0
	const VISIBLE_ROWS := 7
	const BAR := Rect2(615, 186, 6, 145)

	var arena: Node
	## Four slots: side A's two, then side B's two. "" is empty; the MC's id carries his weapon.
	var slots: Array = ["", "", "", ""]
	## A whole group on a side ("" for none), set with G.
	var groups: Array = ["", ""]
	var active := 0
	## "roster", "slot" or "fight": where the arrows are.
	var focus := "roster"
	var cursor := Vector2i(0, 0)
	## The first roster row in view.
	var scroll_row := 0
	var _textures := {}

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Pass: the wheel and the scroll bar are read here, everything else goes on to the arena.
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Fills side `side` from an id list "a+b" or a group id.
	func set_side(side: int, text: String) -> void:
		if ArenaRoster.GROUPS.has(text):
			groups[side] = text
			return
		groups[side] = ""
		var ids := text.split("+")
		for i in 2:
			slots[side * 2 + i] = ids[i] if i < ids.size() else ""

	## The fighters of each side.
	func sides() -> Array:
		var result := []
		for side in 2:
			if groups[side] != "":
				result.append(ArenaRoster.members(groups[side]))
				continue
			var ids := []
			for i in 2:
				if slots[side * 2 + i] != "":
					ids.append(slots[side * 2 + i])
			result.append(ids)
		return result

	## Why the setup cannot start, or "" when it can.
	func problem() -> String:
		var both := sides()
		for side in 2:
			if (both[side] as Array).is_empty():
				return "Side %s needs a fighter" % ["A", "B"][side]
		if not ArenaRoster.can_fight(both[0], both[1]):
			return "Someone is on both sides"
		return ""

	static func max_scroll() -> int:
		return maxi(0, ArenaRoster.PICKER_ROWS.size() - VISIBLE_ROWS)

	func scroll_to(row: int) -> void:
		scroll_row = clampi(row, 0, max_scroll())
		queue_redraw()

	## Scrolls just enough that the cursor's row is in view.
	func _follow_cursor() -> void:
		if cursor.y < scroll_row:
			scroll_to(cursor.y)
		elif cursor.y >= scroll_row + VISIBLE_ROWS:
			scroll_to(cursor.y - VISIBLE_ROWS + 1)

	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button == null or not button.pressed or not visible:
			return
		var at := get_local_mouse_position()
		if button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ROSTER_BOX.has_point(at):
			scroll_to(scroll_row + (-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
			accept_event()
		elif button.button_index == MOUSE_BUTTON_LEFT and BAR.grow(4).has_point(at):
			# A click on the bar puts the thumb's middle there.
			scroll_to(roundi((at.y - BAR.position.y) / BAR.size.y * ArenaRoster.PICKER_ROWS.size() - VISIBLE_ROWS * 0.5))
			accept_event()

	func _row(index: int) -> Array:
		return ArenaRoster.PICKER_ROWS[index][1]

	func _id_under_cursor() -> String:
		return String(_row(cursor.y)[cursor.x])

	func handle_key(key: InputEventKey) -> bool:
		match key.keycode:
			KEY_UP:
				if focus == "roster":
					if cursor.y == 0:
						focus = "slot"
					else:
						cursor.y -= 1
				elif focus == "slot":
					focus = "fight"
			KEY_DOWN:
				if focus == "fight":
					focus = "slot"
				elif focus == "slot":
					focus = "roster"
				else:
					cursor.y = mini(cursor.y + 1, ArenaRoster.PICKER_ROWS.size() - 1)
			KEY_LEFT, KEY_RIGHT:
				var step := -1 if key.keycode == KEY_LEFT else 1
				if focus == "roster":
					cursor.x += step
				elif focus == "slot" and ArenaRoster.is_mc(String(slots[active])) and groups[active / 2] == "":
					var level := ArenaRoster.mc_level(slots[active])
					var weapons := ArenaRoster.weapons_for(level)
					var index := weapons.find(ArenaRoster.mc_weapon(slots[active]))
					slots[active] = ArenaRoster.with_weapon(weapons[wrapi(index + step, 0, weapons.size())], level)
				elif focus == "slot" and ArenaRoster.base_id(String(slots[active])) == "davor" and groups[active / 2] == "":
					slots[active] = "davor" if ArenaRoster.is_elite_davor(String(slots[active])) else ArenaRoster.ELITE_DAVOR
				elif focus == "slot" and ArenaRoster.base_id(String(slots[active])) == "dvornik_plain" and groups[active / 2] == "":
					slots[active] = "dvornik_plain" if ArenaRoster.is_elite_dvornik(String(slots[active])) else ArenaRoster.ELITE_DVORNIK
				elif focus == "slot":
					active = wrapi(active + step * 2, 0, 4)
			KEY_ENTER, KEY_KP_ENTER:
				if focus == "fight":
					arena.start_from_picker()
				elif focus == "slot":
					focus = "roster"
				else:
					_put(_id_under_cursor())
			KEY_T:
				arena.open_tournament()
			KEY_F:
				arena.start_from_picker()
			KEY_Q:
				arena.leave.call_deferred()
				return true
			KEY_DELETE, KEY_BACKSPACE:
				groups[active / 2] = ""
				slots[active] = ""
			KEY_TAB:
				active = wrapi(active + (-1 if key.shift_pressed else 1), 0, 4)
			KEY_G:
				_next_group(active / 2)
			KEY_M:
				arena.next_ground()
			KEY_L:
				_next_level()
			KEY_P:
				arena.play_side = wrapi(int(arena.play_side) + 2, 0, 3) - 1
			KEY_ESCAPE:
				if not arena.fight.is_empty():
					arena._show_picker(false)
			_:
				return false
		cursor.x = clampi(cursor.x, 0, _row(cursor.y).size() - 1)
		_follow_cursor()
		queue_redraw()
		return true

	## Puts a fighter in the gold slot. One already in another slot moves here.
	func _put(id: String) -> void:
		var side := active / 2
		groups[side] = ""
		if id == "opto":
			id = ArenaRoster.CRUISER_OPTO
		if id == "mc":
			id = ArenaRoster.with_weapon(ArenaRoster.saved_weapon())
			for other in slots:
				if ArenaRoster.is_mc(String(other)):
					id = other
		for i in 4:
			if i != active and ArenaRoster.base_id(String(slots[i])) == ArenaRoster.base_id(id):
				slots[i] = ""
			if i / 2 != side and groups[i / 2] != "" and ArenaRoster.base_id(id) in ArenaRoster.members(groups[i / 2]):
				groups[i / 2] = ""
		slots[active] = id
		active = wrapi(active + 1, 0, 4)

	## Switches the MC (wherever he is) to the next loadout, keeping the kind of
	## weapon: a sword stays a sword; Opto (wherever he is) to his next version
	## (ArenaRoster.OPTO_VERSIONS); and Donat between
	## before and after Ledomat (ArenaRoster.LEDOMAT_DONAT).
	func _next_level() -> void:
		for i in 4:
			var id := String(slots[i])
			if ArenaRoster.base_id(id) == "opto":
				var versions: Array = ArenaRoster.OPTO_VERSIONS
				slots[i] = versions[(versions.find(ArenaRoster.opto_version(id)) + 1) % versions.size()]
				continue
			if ArenaRoster.base_id(id) == "donat":
				slots[i] = "donat" if ArenaRoster.is_ledomat_donat(id) else ArenaRoster.LEDOMAT_DONAT
				continue
			if not ArenaRoster.is_mc(id):
				continue
			var levels: Array = ArenaRoster.MC_LEVELS
			var level := String(levels[wrapi(levels.find(ArenaRoster.mc_level(id)) + 1, 0, levels.size())])
			var old := ArenaRoster.weapons_for(ArenaRoster.mc_level(id)).find(ArenaRoster.mc_weapon(id))
			var weapons := ArenaRoster.weapons_for(level)
			slots[i] = ArenaRoster.with_weapon(weapons[clampi(old, 0, 2)], level)

	func _next_group(side: int) -> void:
		var order: Array = ArenaRoster.GROUP_ORDER
		var index := order.find(groups[side])
		groups[side] = "" if index == order.size() - 1 else String(order[index + 1])

	func _texture(id: String) -> Texture2D:
		var path := ArenaRoster.picker_art(id)
		if not _textures.has(path):
			_textures[path] = load(path)
		return _textures[path]

	func _process(_delta: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.62))
		_text(font, Vector2(0, 19), "HACKER ARENA", 15, GOLD, 640)
		_text(font, Vector2(0, 32), "%s (M: change)  ·  up to two fighters a side" % ArenaWorld.GROUNDS[arena.world.ground]["name"], 8, MUTED, 640)
		draw_string(font, Vector2(20, 49), "SIDE A", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, SIDE_COLOURS[0])
		draw_string(font, Vector2(420, 49), "SIDE B", HORIZONTAL_ALIGNMENT_RIGHT, 200, 10, SIDE_COLOURS[1])
		for i in 4:
			_draw_slot(font, i)
		var both := sides()
		_text(font, Vector2(0, 114), "VS", 22, CREAM, 640)
		_text(font, Vector2(0, 131), "%d v %d" % [(both[0] as Array).size(), (both[1] as Array).size()], 9, MUTED, 640)
		var problem := problem()
		var fight_box := Rect2(272, 138, 96, 16)
		if focus == "fight":
			draw_rect(fight_box, Color(GOLD, 0.18))
			draw_rect(fight_box, GOLD, false, 1.0)
		_text(font, Vector2(0, 150), "Enter: FIGHT" if problem.is_empty() else problem, 9 if problem.is_empty() else 7, GOLD if problem.is_empty() else SIDE_COLOURS[1], 640)
		var play_side := int(arena.play_side)
		_text(font, Vector2(0, 165), "P: AI fights both sides" if play_side < 0 else "P: you play side %s's Lastans" % ["A", "B"][play_side], 8,
			MUTED if play_side < 0 else SIDE_COLOURS[play_side], 640)
		_draw_roster(font)
		_text(font, Vector2(0, 345), "Arrows choose   Enter put in slot / fight   Del empty slot   Tab next slot   G group   F fight   T tournament   P play   Q title screen", 8, CREAM, 640)
		_text(font, Vector2(0, 356), "Left/Right MC's weapon, Davor's and Dvornik's armor   L version of the MC, Opto, Donat   In a fight: Space pause   R rerun   1-3 speed   Tab/Esc picker", 8, MUTED, 640)

	func _text(font: Font, at: Vector2, text: String, font_size: int, colour: Color, width: float) -> void:
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, colour)

	func _draw_slot(font: Font, i: int) -> void:
		var box: Rect2 = SLOT_BOXES[i]
		var side := i / 2
		var gold := i == active
		draw_rect(box, PANEL)
		draw_rect(box, GOLD if gold else SIDE_COLOURS[side], false, 3.0 if gold and focus == "slot" else 2.0)
		if groups[side] != "":
			if i % 2 == 0:
				var members := ArenaRoster.members(groups[side])
				draw_string(font, box.position + Vector2(10, 20), ArenaRoster.display_name(groups[side]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CREAM)
				var names := PackedStringArray()
				for member in members:
					names.append(ArenaRoster.short_name(member))
				draw_string(font, box.position + Vector2(10, 36), "whole group: " + ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16, 8, MUTED)
			else:
				_text(font, box.position + Vector2(0, 29), "G: next group   Del: two slots again", 8, MUTED, box.size.x)
			return
		var id := String(slots[i])
		if id == "":
			draw_string(font, box.position + Vector2(0, 29), "+ empty", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 9, MUTED)
			return
		var texture := _texture(id)
		var scale := 36.0 / float(texture.get_height())
		var art := Rect2(box.position + Vector2(8, (box.size.y - 36.0) * 0.5), Vector2(texture.get_width() * scale, 36.0))
		draw_texture_rect(texture, art, false)
		var x := art.end.x + 8.0
		draw_string(font, Vector2(x, box.position.y + 17), ArenaRoster.display_name(id) if ArenaRoster.is_elite_dvornik(id) else ArenaRoster.NAMES[ArenaRoster.base_id(id)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CREAM)
		draw_string(font, Vector2(x, box.position.y + 30), ArenaRoster.stat_line(id), HORIZONTAL_ALIGNMENT_LEFT, box.end.x - x - 6, 8, MUTED)
		if ArenaRoster.is_mc(id):
			var weapon := String(GameData.item(ArenaRoster.mc_weapon(id)).get("name", ""))
			draw_string(font, Vector2(x, box.position.y + 43), "< %s >   L: %s" % [weapon, ArenaRoster.mc_level(id)], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)
		elif ArenaRoster.base_id(id) == "davor":
			draw_string(font, Vector2(x, box.position.y + 43), "< %s >" % ("Elite Armor" if ArenaRoster.is_elite_davor(id) else "Unarmored"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)
		elif ArenaRoster.base_id(id) == "dvornik_plain":
			draw_string(font, Vector2(x, box.position.y + 43), "< %s >" % ("Elite Armor" if ArenaRoster.is_elite_dvornik(id) else "Unarmored"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)
		elif ArenaRoster.base_id(id) == "opto":
			draw_string(font, Vector2(x, box.position.y + 43), "L: %s" % ArenaRoster.opto_version(id).get_slice(":", 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)
		elif ArenaRoster.base_id(id) == "donat":
			draw_string(font, Vector2(x, box.position.y + 43), "L: %s" % ("after Ledomat" if ArenaRoster.is_ledomat_donat(id) else "before Ledomat"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)

	func _draw_roster(font: Font) -> void:
		draw_rect(ROSTER_BOX, PANEL)
		draw_rect(ROSTER_BOX, MUTED, false, 2.0)
		var side := active / 2
		draw_string(font, ROSTER_BOX.position + Vector2(10, 12), "ROSTER  —  choosing for side %s, slot %d" % [["A", "B"][side], active % 2 + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CREAM)
		var chosen := {}
		for i in 4:
			if groups[i / 2] == "" and slots[i] != "":
				chosen[ArenaRoster.base_id(String(slots[i]))] = i / 2
		for g in 2:
			if groups[g] != "":
				for member in ArenaRoster.members(groups[g]):
					chosen[ArenaRoster.base_id(member)] = g
		var rows := ArenaRoster.PICKER_ROWS.size()
		for row in range(scroll_row, mini(rows, scroll_row + VISIBLE_ROWS)):
			var y := ROW_TOP + ROW_PITCH * (row - scroll_row)
			draw_string(font, Vector2(26, y + 13), String(ArenaRoster.PICKER_ROWS[row][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)
			var ids: Array = ArenaRoster.PICKER_ROWS[row][1]
			for col in ids.size():
				var id := String(ids[col])
				var cell := Rect2(Vector2(96.0 + 104.0 * col, y), CELL_SIZE)
				var under := focus == "roster" and cursor == Vector2i(col, row)
				draw_rect(cell, Color("4e3c28") if under else CELL)
				draw_rect(cell, GOLD if under else CELL_EDGE, false, 1.0)
				var texture := _texture(id)
				var scale := 17.0 / float(texture.get_height())
				var art := Rect2(cell.position + Vector2(3, 1), Vector2(texture.get_width() * scale, 17.0))
				draw_texture_rect(texture, art, false)
				draw_string(font, Vector2(art.end.x + 4.0, cell.position.y + 13), ArenaRoster.short_name(id), HORIZONTAL_ALIGNMENT_LEFT, cell.end.x - art.end.x - 14.0, 9, GOLD if chosen.has(id) else CREAM)
				if chosen.has(id):
					draw_rect(Rect2(cell.position + Vector2(92, 3), Vector2(5, 5)), SIDE_COLOURS[int(chosen[id])])
		# The scroll bar: the track, and the thumb for the rows in view.
		draw_rect(BAR, CELL)
		var thumb := Rect2(BAR.position + Vector2(0, BAR.size.y * scroll_row / rows), Vector2(BAR.size.x, BAR.size.y * mini(VISIBLE_ROWS, rows) / rows))
		draw_rect(thumb, GOLD)
		if scroll_row > 0:
			draw_string(font, Vector2(560, ROSTER_BOX.position.y + 12), "▲ more", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, MUTED)
		if scroll_row < max_scroll():
			draw_string(font, Vector2(560, ROSTER_BOX.end.y - 3), "▼ more", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, MUTED)
