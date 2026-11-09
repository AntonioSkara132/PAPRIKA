class_name ArenaReport
extends RefCounted

## Turns the hacker arena's fight records into tables: one line per pairing
## (win rate, average fight time, the winner's health left, draws) and the
## rankings of fighters (one-on-one fights), pairs (two-on-two fights) and
## groups (group fights). Writes
## them as markdown and CSV, and prints them.
##
## A fight record is a Dictionary with: kind ("duel", "pair" or "group"), a, b
## (a fighter id, two fighter ids joined with "+", or a group id), round, a_team (0 or 1, the team
## and start side of a), winner ("a", "b" or "draw"), seconds, a_health and
## b_health (the side's average share of health left, beaten fighters at 0).

## The kinds of fight, in report order, with their table titles.
const KINDS := ["group", "pair", "duel"]
const KIND_TITLES := {"group": ["Group", "Group"], "pair": ["Two-on-two", "Pair"], "duel": ["One-on-one", "Fighter"]}
const FIGHT_FIELDS := ["kind", "a", "b", "round", "a_team", "winner", "seconds", "a_health", "b_health"]

static func row_to_csv(row: Dictionary) -> String:
	var cells := []
	for field: String in FIGHT_FIELDS:
		cells.append(str(row.get(field, "")))
	return ",".join(cells)

static func row_from_csv(line: String) -> Dictionary:
	var cells := line.split(",")
	if cells.size() != FIGHT_FIELDS.size():
		return {}
	return {
		"kind": cells[0], "a": cells[1], "b": cells[2], "round": int(cells[3]), "a_team": int(cells[4]),
		"winner": cells[5], "seconds": float(cells[6]), "a_health": float(cells[7]), "b_health": float(cells[8]),
	}

static func read_rows(path: String) -> Array:
	var rows := []
	var text := FileAccess.get_file_as_string(path)
	for line in text.split("\n", false):
		if line.begins_with("kind,"):
			continue
		var row := row_from_csv(line)
		if not row.is_empty():
			rows.append(row)
	return rows

## One summary per pairing, in the order the pairings were first met.
static func pairings(rows: Array) -> Array:
	var by_key := {}
	var order := []
	for row: Dictionary in rows:
		var key := "%s|%s|%s" % [row["kind"], row["a"], row["b"]]
		if not by_key.has(key):
			by_key[key] = {"kind": row["kind"], "a": row["a"], "b": row["b"], "fights": 0, "a_wins": 0, "b_wins": 0, "draws": 0,
				"seconds": 0.0, "winner_health": 0.0, "decided": 0}
			order.append(key)
		var entry: Dictionary = by_key[key]
		entry["fights"] += 1
		entry["seconds"] += float(row["seconds"])
		match String(row["winner"]):
			"a":
				entry["a_wins"] += 1
				entry["winner_health"] += float(row["a_health"])
				entry["decided"] += 1
			"b":
				entry["b_wins"] += 1
				entry["winner_health"] += float(row["b_health"])
				entry["decided"] += 1
			_:
				entry["draws"] += 1
	var result := []
	for key in order:
		var entry: Dictionary = by_key[key]
		var fights := maxf(1.0, float(entry["fights"]))
		entry["a_win_rate"] = float(entry["a_wins"]) / fights
		entry["b_win_rate"] = float(entry["b_wins"]) / fights
		entry["avg_seconds"] = float(entry["seconds"]) / fights
		entry["avg_winner_health"] = float(entry["winner_health"]) / float(entry["decided"]) if int(entry["decided"]) > 0 else -1.0
		result.append(entry)
	return result

## Rankings for one kind of fight: wins, losses, draws and a score of
## (wins + half the draws) / fights, best first.
static func ranking(rows: Array, kind: String) -> Array:
	var table := {}
	for row: Dictionary in rows:
		if row["kind"] != kind:
			continue
		for side in ["a", "b"]:
			var id := String(row[side])
			if not table.has(id):
				table[id] = {"id": id, "fights": 0, "wins": 0, "losses": 0, "draws": 0, "seconds_to_win": 0.0}
			var entry: Dictionary = table[id]
			entry["fights"] += 1
			if row["winner"] == "draw":
				entry["draws"] += 1
			elif row["winner"] == side:
				entry["wins"] += 1
				entry["seconds_to_win"] += float(row["seconds"])
			else:
				entry["losses"] += 1
	var result := table.values()
	for entry: Dictionary in result:
		entry["score"] = (float(entry["wins"]) + 0.5 * float(entry["draws"])) / maxf(1.0, float(entry["fights"]))
		entry["win_rate"] = float(entry["wins"]) / maxf(1.0, float(entry["fights"]))
	result.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if not is_equal_approx(float(x["score"]), float(y["score"])):
			return float(x["score"]) > float(y["score"])
		return int(x["wins"]) > int(y["wins"]))
	return result

static func _pct(share: float) -> String:
	return "–" if share < 0.0 else "%d%%" % roundi(share * 100.0)

static func markdown(rows: Array, settings: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("# Hacker arena results")
	lines.append("")
	lines.append("Made by `scenes/hacker_arena.tscn` in batch mode on %s." % Time.get_datetime_string_from_system(false, true))
	lines.append("%d fights: %d rounds of every pairing, sides swapped every other round (the side that starts on the left also moves first in each physics frame), start spots jittered. Time limit %d s for one on one, %d s for two on two, %d s for groups; a fight still going at the limit is a draw." % [
		rows.size(), int(settings.get("rounds", 0)), int(settings.get("duel_limit", 0)), int(settings.get("pair_limit", 0)), int(settings.get("group_limit", 0))])
	lines.append("")
	lines.append("Score = (wins + half the draws) / fights. Health left is the winner's average share of full health at the end, beaten fighters counted as 0.")
	lines.append("")
	for kind in KINDS:
		lines.append("## %s ranking" % KIND_TITLES[kind][0])
		lines.append("")
		lines.append("| # | %s | Fights | Wins | Losses | Draws | Win rate | Score |" % KIND_TITLES[kind][1])
		lines.append("|---|---|---|---|---|---|---|---|")
		var place := 1
		for entry: Dictionary in ranking(rows, kind):
			lines.append("| %d | %s | %d | %d | %d | %d | %s | %.2f |" % [place, ArenaRoster.display_name(entry["id"]), entry["fights"], entry["wins"], entry["losses"], entry["draws"], _pct(entry["win_rate"]), entry["score"]])
			place += 1
		lines.append("")
	for kind in KINDS:
		lines.append("## %s pairings" % KIND_TITLES[kind][0])
		lines.append("")
		lines.append("| A | B | A wins | B wins | Draws | A win rate | Avg time | Winner's health left |")
		lines.append("|---|---|---|---|---|---|---|---|")
		for entry: Dictionary in pairings(rows):
			if entry["kind"] != kind:
				continue
			lines.append("| %s | %s | %d | %d | %d | %s | %.1f s | %s |" % [ArenaRoster.display_name(entry["a"]), ArenaRoster.display_name(entry["b"]),
				entry["a_wins"], entry["b_wins"], entry["draws"], _pct(entry["a_win_rate"]), entry["avg_seconds"], _pct(entry["avg_winner_health"])])
		lines.append("")
	var notes: Array = settings.get("notes", [])
	if not notes.is_empty():
		lines.append("## How the arena differs from the story fights")
		lines.append("")
		for note in notes:
			lines.append("- " + String(note))
	lines.append("")
	return "\n".join(lines)

static func pairings_csv(rows: Array) -> String:
	var lines := PackedStringArray(["kind,a,b,fights,a_wins,b_wins,draws,a_win_rate,avg_seconds,avg_winner_health"])
	for entry: Dictionary in pairings(rows):
		lines.append("%s,%s,%s,%d,%d,%d,%d,%.3f,%.2f,%.3f" % [entry["kind"], entry["a"], entry["b"], entry["fights"], entry["a_wins"], entry["b_wins"], entry["draws"], entry["a_win_rate"], entry["avg_seconds"], entry["avg_winner_health"]])
	return "\n".join(lines) + "\n"

static func rankings_csv(rows: Array) -> String:
	var lines := PackedStringArray(["kind,place,id,name,fights,wins,losses,draws,win_rate,score"])
	for kind in KINDS:
		var place := 1
		for entry: Dictionary in ranking(rows, kind):
			lines.append("%s,%d,%s,%s,%d,%d,%d,%d,%.3f,%.3f" % [kind, place, entry["id"], ArenaRoster.display_name(entry["id"]), entry["fights"], entry["wins"], entry["losses"], entry["draws"], entry["win_rate"], entry["score"]])
			place += 1
	return "\n".join(lines) + "\n"

static func fights_csv(rows: Array) -> String:
	var lines := PackedStringArray([",".join(FIGHT_FIELDS)])
	for row: Dictionary in rows:
		lines.append(row_to_csv(row))
	return "\n".join(lines) + "\n"

## Writes arena_report.md, arena_pairings.csv, arena_rankings.csv and
## arena_fights.csv to `directory`. Returns the markdown file's path, or "" on failure.
static func write(rows: Array, directory: String, settings: Dictionary) -> String:
	if DirAccess.make_dir_recursive_absolute(directory) != OK and not DirAccess.dir_exists_absolute(directory):
		push_error("Could not make the report folder " + directory)
		return ""
	# The editor would otherwise import the CSV files as translations.
	_write_text(directory.path_join(".gdignore"), "")
	var report := directory.path_join("arena_report.md")
	var ok := _write_text(report, markdown(rows, settings))
	ok = _write_text(directory.path_join("arena_pairings.csv"), pairings_csv(rows)) and ok
	ok = _write_text(directory.path_join("arena_rankings.csv"), rankings_csv(rows)) and ok
	ok = _write_text(directory.path_join("arena_fights.csv"), fights_csv(rows)) and ok
	return report if ok else ""

static func _write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write " + path)
		return false
	file.store_string(text)
	file.close()
	return true

## The rankings and the group pairings as plain text for the terminal.
static func print_tables(rows: Array) -> void:
	for kind in KINDS:
		print("")
		print("%s RANKING" % String(KIND_TITLES[kind][0]).to_upper())
		for entry: Dictionary in ranking(rows, kind):
			print("  %-28s %3d fights  %3d W %3d L %3d D  win %4s  score %.2f" % [ArenaRoster.display_name(entry["id"]), entry["fights"], entry["wins"], entry["losses"], entry["draws"], _pct(entry["win_rate"]), entry["score"]])
	print("")
	print("GROUP PAIRINGS")
	for entry: Dictionary in pairings(rows):
		if entry["kind"] == "group":
			print("  %-16s vs %-16s  A %4s  B %4s  draws %d  avg %.1f s  winner health %s" % [ArenaRoster.display_name(entry["a"]), ArenaRoster.display_name(entry["b"]), _pct(entry["a_win_rate"]), _pct(entry["b_win_rate"]), entry["draws"], entry["avg_seconds"], _pct(entry["avg_winner_health"])])
	print("")
