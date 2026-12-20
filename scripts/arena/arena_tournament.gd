class_name ArenaTournament
extends RefCounted

## A one-on-one knockout tournament for the hacker arena: the bracket, its
## seeding and its scores. HackerArena fights the games; this class only keeps
## the score and decides who goes through.
##
## The bracket has the next power of two at or above the number of entrants
## (32 for 23) and standard seeding: seed s meets seed (size + 1 - s) in the
## first round, and seeds 1 and 2 can only meet in the final. A first-round
## place with no entrant is a bye: the other entrant goes through without a
## fight. With 23 entrants, seeds 1-9 have byes to the round of 16 and seeds
## 10-23 play seven play-in matches.
##
## An entrant is one fighter id, or a pair of ids joined with "+" in the pairs
## tournament (STORY_PAIRS); a pair is beaten when both members are down.
##
## A match is best of BEST_OF games (FINAL_BEST_OF in the final). Each game
## swaps the sides, and its start spots are jittered as in the batch. A draw at
## the time limit is played again; once a match has more than MAX_DRAWS draws,
## the higher seed (the lower seed number) goes through.

const BEST_OF := 5
const FINAL_BEST_OF := 7
const MAX_DRAWS := 3
## The pairs tournament's entrants: pairs that fight together in the story, and
## Roko with Mr. CarrotNose from what is left, and Dvornik's two Admins. Ruff
## sits out (the weakest in the one-on-one ranking). "mc" is the MC with the
## first weapon of the chosen loadout (the Iron Sword for "now").
const STORY_PAIRS := [
	"mc+opto", "donat+davor",
	"luster+puffa",
	"flaps+scoot", "snoot+burrow",
	"pumpoo+sandro", "fidger+shelly",
	"pyjama+jumpsuit", "hacker+phase_hacker",
	"roko+carrotnose",
	"zvonko+mladen",
	"flasta+pjeskers",
]

## The three-on-three tournament's entrants, with their team names: groups
## from the story, Dvornik with his two Admins, and the two R-7 hackers with
## Roko, and the KUD (Štipki, Bojko and Malko). The Lastans are the MC, Donat
## and Opto; the Wildcards are Olgra, Davor and Burrow, three who are in no
## other trio. Mr. CarrotNose, Shelly, the Hacker and the Phase Hacker sit out.
## Ten teams make a 16-place bracket, so the top seeds have byes.
const STORY_TRIOS := {
	"mc+donat+opto": "Lastans",
	"luster+puffa+ruff": "Purple Parrots",
	"flaps+scoot+snoot": "Bordeu Kiwis",
	"pumpoo+sandro+fidger": "Snow Turtles",
	"zvonko+mladen+dvornik_plain": "Dvornik's Admins",
	"cena+pjeskers+flasta": "Sokoli",
	"bailiff+two_tone+sleeper": "Ledomat Hackers",
	"pyjama+jumpsuit+roko": "R-7 Hackers",
	"stipki+bojko+malko": "KUD",
	"olgra+davor+burrow": "Wildcards",
}
## Levels for seeding the trios. The Lastans have no level in GameData; these
## place them among the other fighters, for the arena only: the MC 14
## (ArenaRoster.MC_LEVEL), Donat 15 (his duel's level), Davor 13 and Opto 11
## (where they placed in the one-on-one ranking), Olgra 15 (OlgraFighter.LEVEL).
const LASTAN_LEVELS := {"mc": ArenaRoster.MC_LEVEL, "donat": 15, "davor": 13, "opto": 11, "olgra": 15}

## Entrant ids, seed 1 first.
var entrants: Array = []
## The MC's loadout: one of ArenaRoster.MC_LEVELS ("now", "breecia", "early").
var mc_level := "now"
var best_of := BEST_OF
var final_best_of := FINAL_BEST_OF
var max_draws := MAX_DRAWS
## Game time limit in seconds.
var limit := 150.0
## Makes the start spots, and so the run, repeatable.
var run_seed := 0
## One array of matches per round, first round first. A match is a Dictionary:
## round, index, a, b (entrant ids, "" while unknown), seed_a, seed_b,
## wins_a, wins_b, draws, games (each: winner "a"/"b"/"draw" from a's view,
## seconds), winner ("" while open), bye.
var rounds: Array = []
## Where the seeding came from, for the report.
var seeding_source := ""
## True when the entrants' places were drawn at random (--shuffle): the
## numbers are then only bracket places, so the reports leave them out and
## mark no upsets.
var random_draw := false
## The ArenaWorld.GROUNDS key the matches were fought on.
var ground := "lasta"

func _init(seeded_ids: Array, level: String = "now", new_seed: int = 0, game_limit: float = 150.0) -> void:
	entrants = seeded_ids.duplicate()
	mc_level = level
	run_seed = new_seed
	limit = game_limit
	_build()

## The size of the bracket: the next power of two at or above the entrants.
func bracket_size() -> int:
	var size := 2
	while size < entrants.size():
		size *= 2
	return size

## Seed numbers in bracket order, so neighbouring pairs meet in round one:
## [1, 32, 16, 17, 8, 25, ...] for 32.
static func seed_order(size: int) -> Array:
	var order := [1, 2]
	while order.size() < size:
		var next := []
		var total := order.size() * 2 + 1
		for s in order:
			next.append(s)
			next.append(total - int(s))
		order = next
	return order

func _build() -> void:
	rounds.clear()
	var size := bracket_size()
	var order := seed_order(size)
	var first := []
	for i in size / 2:
		first.append(_match(0, i, int(order[i * 2]), int(order[i * 2 + 1])))
	rounds.append(first)
	var count := size / 4
	var r := 1
	while count >= 1:
		var list := []
		for i in count:
			list.append(_match(r, i, 0, 0))
		rounds.append(list)
		count /= 2
		r += 1
	for m: Dictionary in first:
		if m["a"] == "" or m["b"] == "":
			m["bye"] = true
			_finish(m, "a" if m["a"] != "" else "b")

func _match(r: int, index: int, seed_a: int, seed_b: int) -> Dictionary:
	return {"round": r, "index": index,
		"a": _entrant(seed_a), "b": _entrant(seed_b), "seed_a": seed_a if _entrant(seed_a) != "" else 0, "seed_b": seed_b if _entrant(seed_b) != "" else 0,
		"wins_a": 0, "wins_b": 0, "draws": 0, "games": [], "winner": "", "bye": false}

func _entrant(seed_number: int) -> String:
	return String(entrants[seed_number - 1]) if seed_number >= 1 and seed_number <= entrants.size() else ""

func is_final(m: Dictionary) -> bool:
	return int(m["round"]) == rounds.size() - 1

## Games needed to win the match.
func needed(m: Dictionary) -> int:
	return (final_best_of if is_final(m) else best_of) / 2 + 1

func best_of_for(m: Dictionary) -> int:
	return final_best_of if is_final(m) else best_of

## The next match to fight, in round order, or {} when the tournament is over.
func next_match() -> Dictionary:
	for list: Array in rounds:
		for m: Dictionary in list:
			if m["winner"] == "" and m["a"] != "" and m["b"] != "":
				return m
	return {}

## The round number HackerArena.start_fight gets for the match's next game: it
## is even for the match's first game, so side A starts on the left and the
## sides swap every game, and it differs for every game of the run.
func game_round(m: Dictionary) -> int:
	return run_seed * 100000 + (int(m["round"]) * 32 + int(m["index"])) * 40 + (m["games"] as Array).size()

## Records one game's result (winner "a", "b" or "draw" from a's view).
func record(m: Dictionary, winner: String, seconds: float) -> void:
	(m["games"] as Array).append({"winner": winner, "seconds": seconds})
	match winner:
		"a":
			m["wins_a"] = int(m["wins_a"]) + 1
		"b":
			m["wins_b"] = int(m["wins_b"]) + 1
		_:
			m["draws"] = int(m["draws"]) + 1
	if int(m["wins_a"]) >= needed(m):
		_finish(m, "a")
	elif int(m["wins_b"]) >= needed(m):
		_finish(m, "b")
	elif int(m["draws"]) > max_draws:
		_finish(m, "a" if int(m["seed_a"]) < int(m["seed_b"]) else "b")
		m["by_draws"] = true

## Forgets a match's games (when a watched match is stopped half way).
func reset_match(m: Dictionary) -> void:
	m["wins_a"] = 0
	m["wins_b"] = 0
	m["draws"] = 0
	m["games"] = []

func _finish(m: Dictionary, side: String) -> void:
	m["winner"] = m[side]
	var r := int(m["round"]) + 1
	if r >= rounds.size():
		return
	var next: Dictionary = rounds[r][int(m["index"]) / 2]
	var slot := "a" if int(m["index"]) % 2 == 0 else "b"
	next[slot] = m[side]
	next["seed_" + slot] = m["seed_" + side]

func champion() -> String:
	return String(rounds[rounds.size() - 1][0]["winner"])

func started() -> bool:
	for list: Array in rounds:
		for m: Dictionary in list:
			if not (m["games"] as Array).is_empty():
				return true
	return false

## True when the match's winner had the higher seed number (the weaker seed).
static func is_upset(m: Dictionary) -> bool:
	if m["winner"] == "" or bool(m["bye"]):
		return false
	var winner_seed := int(m["seed_a"]) if m["winner"] == m["a"] else int(m["seed_b"])
	var loser_seed := int(m["seed_b"]) if m["winner"] == m["a"] else int(m["seed_a"])
	return winner_seed > loser_seed

func round_name(r: int) -> String:
	var matches := (rounds[r] as Array).size()
	if r == 0 and entrants.size() < bracket_size():
		return "Play-in"
	match matches:
		1:
			return "Final"
		2:
			return "Semi-finals"
		4:
			return "Quarter-finals"
	return "Round of %d" % (matches * 2)

func seed_of(id: String) -> int:
	return entrants.find(id) + 1

## True for the pairs and the three-on-three tournament.
func is_pairs() -> bool:
	return not entrants.is_empty() and "+" in String(entrants[0])

## Fighters per entrant: 1, 2 or 3.
func team_size() -> int:
	return 1 if entrants.is_empty() else String(entrants[0]).split("+").size()

## "one on one", "pairs, two on two" or "three on three".
func kind_name() -> String:
	return ["one on one", "pairs, two on two", "three on three"][clampi(team_size() - 1, 0, 2)]

## The team name of a STORY_TRIOS entrant ("Sokoli"), or "" for any other id.
static func trio_name(id: String) -> String:
	var parts := PackedStringArray()
	for member in id.split("+"):
		parts.append(ArenaRoster.base_id(member))
	return String(STORY_TRIOS.get("+".join(parts), ""))

## The entrant's name for the report: "Luster", "MC (Iron Sword)", "MC & Opto".
static func entrant_name(id: String) -> String:
	if trio_name(id) != "":
		return trio_name(id)
	if "+" in id:
		return label(id)
	return ArenaRoster.display_name(id)

## The short name for the bracket: "Luster", "MC", "MC & Opto".
static func label(id: String) -> String:
	if trio_name(id) != "":
		return trio_name(id)
	var names := PackedStringArray()
	for member in ArenaRoster.members(id):
		names.append(ArenaRoster.short_name(member))
	return " & ".join(names)

## "Luster 3-1 Puffa" with seeds, for the terminal and the report.
func match_line(m: Dictionary) -> String:
	var a := entrant_name(m["a"]) if random_draw else "(%d) %s" % [m["seed_a"], entrant_name(m["a"])]
	var b := entrant_name(m["b"]) if random_draw else "(%d) %s" % [m["seed_b"], entrant_name(m["b"])]
	if bool(m["bye"]):
		return "%s: bye" % (a if m["a"] != "" else b)
	var line := "%s %d-%d %s" % [a, m["wins_a"], m["wins_b"], b]
	if int(m["draws"]) > 0:
		line += ", %d draw%s" % [m["draws"], "" if int(m["draws"]) == 1 else "s"]
	if bool(m.get("by_draws", false)):
		line += ", higher seed through after %d draws" % m["draws"]
	if m["winner"] != "":
		line += "  -> %s" % entrant_name(m["winner"])
	if is_upset(m) and not random_draw:
		line += "  (upset)"
	return line

## The entrants, seeded from the one-on-one ranking in `rankings_csv` (an
## arena_rankings.csv from a batch run): every fighter of ArenaRoster.FIGHTERS
## once, without Donat in his duel, and the MC in loadout `level` with the
## weapon that ranked best in it. A ranking from before the MC had loadouts
## lists him as plain "mc" (the Iron Sword and the reference MC): that place
## counts for the "now" loadout with the Iron Sword. Fighters missing from the
## ranking come last, in roster order. Returns [ids, source].
static func seeded_entrants(level: String, rankings_csv: String) -> Array:
	var place := {}
	var text := FileAccess.get_file_as_string(rankings_csv) if FileAccess.file_exists(rankings_csv) else ""
	for line in text.split("\n", false):
		var cells := line.split(",")
		if cells.size() >= 3 and cells[0] == "duel":
			place[cells[2]] = int(cells[1])
	var mc := ArenaRoster.with_weapon(ArenaRoster.weapons_for(level)[0], level)
	var best := INF
	for weapon in ArenaRoster.weapons_for(level):
		var id := ArenaRoster.with_weapon(weapon, level)
		if place.has(id) and place[id] < best:
			best = place[id]
			mc = id
	# A rankings file with one plain "mc" row seeds the "now" and the "breecia"
	# MC there; the early MC is always ranked by his own rows.
	if best == INF and level != "early" and place.has("mc"):
		mc = ArenaRoster.with_weapon(ArenaRoster.DEFAULT_MC_WEAPON, level)
		place[mc] = place["mc"]
	var ids := [mc]
	for id: String in ArenaRoster.FIGHTERS:
		if not ArenaRoster.is_mc(id) and id != "donat_duel":
			ids.append(id)
	var roster_order := ids.duplicate()
	ids.sort_custom(func(x: String, y: String) -> bool:
		var px := int(place.get(x, 1000 + roster_order.find(x)))
		var py := int(place.get(y, 1000 + roster_order.find(y)))
		return px < py)
	var source := "the one-on-one ranking in %s" % rankings_csv.get_file() if not place.is_empty() else "roster order (no ranking found)"
	return [ids, source]

## The pairs of STORY_PAIRS, the MC in loadout `level`, seeded by the sum of
## the two members' one-on-one scores in `rankings_csv` (highest first; ties
## keep the STORY_PAIRS order). A ranking from before the MC had loadouts lists
## him as plain "mc"; that score counts for him. Returns [ids, source].
static func seeded_pairs(level: String, rankings_csv: String) -> Array:
	var score := {}
	var text := FileAccess.get_file_as_string(rankings_csv) if FileAccess.file_exists(rankings_csv) else ""
	for line in text.split("\n", false):
		var cells := line.split(",")
		if cells.size() >= 10 and cells[0] == "duel":
			score[cells[2]] = float(cells[9])
	var mc := ArenaRoster.with_weapon(ArenaRoster.weapons_for(level)[0], level)
	var ids := []
	var sums := {}
	for pair: String in STORY_PAIRS:
		var members := []
		var total := 0.0
		for member: String in pair.split("+"):
			if member == "mc":
				member = mc
				total += float(score.get(member, score.get("mc", 0.0)))
			else:
				total += float(score.get(member, 0.0))
			members.append(member)
		var id := "+".join(members)
		ids.append(id)
		sums[id] = total
	var order := ids.duplicate()
	ids.sort_custom(func(x: String, y: String) -> bool:
		if not is_equal_approx(float(sums[x]), float(sums[y])):
			return float(sums[x]) > float(sums[y])
		return order.find(x) < order.find(y))
	var source := "the sum of the members' one-on-one scores in %s" % rankings_csv.get_file() if not score.is_empty() else "STORY_PAIRS order (no ranking found)"
	return [ids, source]

## The trios of STORY_TRIOS, the MC in loadout `level`, seeded by the sum of
## their members' levels (GameData, LASTAN_LEVELS for the Lastans; highest
## first, ties keep the STORY_TRIOS order). Returns [ids, source].
static func seeded_trios(level: String) -> Array:
	var mc := ArenaRoster.with_weapon(ArenaRoster.weapons_for(level)[0], level)
	var ids := []
	var sums := {}
	for trio: String in STORY_TRIOS:
		var members := []
		var total := 0
		for member: String in trio.split("+"):
			# Keep bracket ordering independent of the revised display levels.
			var seed_levels := {"bojko": 16, "malko": 16, "flasta": 14}
			total += int(LASTAN_LEVELS[member]) if LASTAN_LEVELS.has(member) else int(seed_levels.get(member, ArenaRoster.level_of(member)))
			members.append(mc if member == "mc" else member)
		var id := "+".join(members)
		ids.append(id)
		sums[id] = total
	var order := ids.duplicate()
	ids.sort_custom(func(x: String, y: String) -> bool:
		if sums[x] != sums[y]:
			return sums[x] > sums[y]
		return order.find(x) < order.find(y))
	return [ids, "the sum of the members' levels"]

func to_dict() -> Dictionary:
	var round_list := []
	for r in rounds.size():
		round_list.append({"name": round_name(r), "best_of": best_of_for(rounds[r][0]), "matches": rounds[r]})
	var art := {}
	for id: String in entrants:
		var paths := []
		for member in ArenaRoster.members(id):
			paths.append(ProjectSettings.globalize_path(ArenaRoster.picker_art(member)))
		art[id] = paths
	var names := {}
	for id: String in entrants:
		names[id] = label(id)
	return {"entrants": entrants, "names": names, "art": art, "mc_level": mc_level, "seed": run_seed, "limit": limit,
		"seeding": seeding_source, "champion": champion(), "rounds": round_list, "mc_weapon": _mc_weapon_name().trim_prefix("the "), "pairs": is_pairs(), "team_size": team_size(), "random_draw": random_draw, "ground": ground}

func markdown() -> String:
	var lines := PackedStringArray()
	lines.append("# Hacker arena %s tournament (MC: %s loadout)" % [["one-on-one", "pairs", "three-on-three"][team_size() - 1], mc_level])
	lines.append("")
	lines.append("Made by `scenes/hacker_arena.tscn -- --tournament%s --mc=%s --seed=%d%s` on %s. Fought on %s." % [["", " --pairs", " --trios"][team_size() - 1], mc_level, run_seed,
		"" if ground == "lasta" else " --ground=" + ground, Time.get_datetime_string_from_system(false, true), ArenaWorld.GROUNDS[ground]["name"]])
	lines.append("")
	var who := "teams of three (a team is beaten when all three are down; helpers such as Ruff's decoy and Two-Tone's copies do not count)" if team_size() == 3 \
		else "pairs (two on two; a pair is beaten when both members are down, and Ruff's decoy and Mr. CarrotNose's snowmen do not count)" if is_pairs() else "entrants, one per character"
	lines.append("%d %s; Donat fights as the companion (his duel version is left out). The MC uses the %s loadout (%s) with %s. Seeded from %s. A %d-place bracket with standard seeding; seeds %d-%d have byes. Matches are best of %d, the final best of %d. Sides swap every game. A draw at the %d s time limit is played again, and after more than %d draws in a match the higher seed goes through." % [
		entrants.size(), who, mc_level, ArenaRoster.stat_line(ArenaRoster.with_weapon(ArenaRoster.DEFAULT_MC_WEAPON, mc_level)), _mc_weapon_name(),
		seeding_source, bracket_size(), 1, bracket_size() - entrants.size(), best_of, final_best_of, int(limit), max_draws])
	lines.append("")
	if random_draw:
		lines.append("**Champion: %s**" % entrant_name(champion()))
	else:
		lines.append("**Champion: %s** (seed %d)" % [entrant_name(champion()), seed_of(champion())])
	lines.append("")
	lines.append("## Bracket places (drawn at random)" if random_draw else "## Seeds")
	lines.append("")
	for i in entrants.size():
		lines.append("%d. %s" % [i + 1, entrant_name(entrants[i])])
	for r in rounds.size():
		lines.append("")
		lines.append("## %s (best of %d)" % [round_name(r), best_of_for(rounds[r][0])])
		lines.append("")
		for m: Dictionary in rounds[r]:
			if m["a"] == "" and m["b"] == "":
				continue
			lines.append("- " + match_line(m))
	var upsets := []
	for list: Array in rounds:
		for m: Dictionary in list:
			if is_upset(m):
				upsets.append(m)
	if random_draw:
		lines.append("")
		return "\n".join(lines)
	lines.append("")
	lines.append("## Upsets")
	lines.append("")
	if upsets.is_empty():
		lines.append("None: the higher seed won every match.")
	for m: Dictionary in upsets:
		lines.append("- %s: %s" % [round_name(int(m["round"])), match_line(m)])
	lines.append("")
	return "\n".join(lines)

func _mc_weapon_name() -> String:
	for id: String in entrants:
		for member in ArenaRoster.members(id):
			if ArenaRoster.is_mc(member):
				return "the " + String(GameData.item(ArenaRoster.mc_weapon(member)).get("name", ""))
	return "no weapon"

## The MC's weapon name for the bracket's subtitle.
func mc_weapon_name() -> String:
	return _mc_weapon_name().trim_prefix("the ")
