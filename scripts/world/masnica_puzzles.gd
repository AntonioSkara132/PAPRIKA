class_name MasnicaPuzzles
extends RefCounted

## The tags on Mašnica's presents (MasnicaGame): the puzzles themselves come from
## maps/dijkhaven_presents.json (tools/create_masnica_puzzles.py); here is what the tags say and what
## the presents answer, and the checks that try every possible world.
##
## A tag is {"kind", "a", "b"}: what it says, and the presents it names by their place from the
## left. A world is where Donat is (`pos`) and which tags are true (`truths`).
##
## count_puzzle: "exactly k of the tags tell the truth". Only one present fits, at least two tags
## speak about other tags, and without the number more than one present would fit.
##
## ribbon_puzzle: the presents under one colour of ribbon always tell the truth and those under
## the other always lie, nobody says which. The tags leave exactly two presents, and one yes or no
## question to one present must decide. Asking either of the two "Is he inside you?" does not
## decide it (naive_question_fails); asking one of them what the other colour would say always does.

const POOL := "res://maps/dijkhaven_presents.json"
const QUESTIONS := ["inside", "beside", "gold", "honest", "other"]
const QUESTION_TEXT := {
	"inside": "\"Is he inside you?\"",
	"beside": "\"Is he right beside you?\"",
	"gold": "\"Is he under a gold ribbon?\"",
	"honest": "\"Do you always tell the truth?\"",
	"other": "\"Would the other ribbon say he's inside you?\"",
}

static func says(tag: Dictionary, names: Array) -> String:
	match String(tag["kind"]):
		"here": return "He's in here."
		"not_here": return "He's not in here."
		"at": return "He's in the %s one." % names[tag["a"]]
		"not_at": return "He's not in the %s one." % names[tag["a"]]
		"either": return "He's in the %s one or the %s one." % [names[tag["a"]], names[tag["b"]]]
		"beside": return "He's right beside me."
		"left": return "He's somewhere to the left of me."
		"right": return "He's somewhere to the right of me."
		"truth": return "The %s one's tag tells the truth." % names[tag["a"]]
		"lie": return "The %s one's tag lies." % names[tag["a"]]
	return ""

## Whether what present `i` says is so, in the world (`pos`, `truths`).
static func holds(tag: Dictionary, i: int, pos: int, truths: Array) -> bool:
	match String(tag["kind"]):
		"here": return pos == i
		"not_here": return pos != i
		"at": return pos == int(tag["a"])
		"not_at": return pos != int(tag["a"])
		"either": return pos == int(tag["a"]) or pos == int(tag["b"])
		"beside": return absi(pos - i) == 1
		"left": return pos < i
		"right": return pos > i
		"truth": return bool(truths[tag["a"]])
		"lie": return not bool(truths[tag["a"]])
	return false

static func fits(tags: Array, pos: int, truths: Array) -> bool:
	for i in tags.size():
		if holds(tags[i], i, pos, truths) != bool(truths[i]):
			return false
	return true

## The stored puzzles of `kind` ("count" or "ribbon"), with whole numbers and tags as dictionaries.
static func pool(kind: String) -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOL))
	return (data[kind] as Array).map(func(p: Dictionary) -> Dictionary:
		p["tags"] = (p["tags"] as Array).map(func(tag: Array) -> Dictionary: return {"kind": tag[0], "a": int(tag[1]), "b": int(tag[2])})
		p["answer"] = int(p["answer"])
		if p.has("k"):
			p["k"] = int(p["k"])
		if p.has("left"):
			p["left"] = (p["left"] as Array).map(func(at: float) -> int: return int(at))
		return p)

static func pick(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var all := pool(kind)
	return all[rng.randi_range(0, all.size() - 1)]

# ---------- "exactly k tell the truth" ----------

## The presents he can be in when exactly `k` tags are true (k < 0: any number).
static func count_answers(tags: Array, k: int) -> Array:
	var out: Array = []
	var n := tags.size()
	for pos in n:
		for mask in 1 << n:
			var truths: Array = []
			var sum := 0
			for i in n:
				var on := (mask >> i) & 1
				truths.append(on == 1)
				sum += on
			if (k < 0 or sum == k) and fits(tags, pos, truths):
				out.append(pos)
				break
	return out

# ---------- gold and silver ----------

static func _ribbon_truths(ribbons: Array, honest: String) -> Array:
	return ribbons.map(func(ribbon: String) -> bool: return ribbon == honest)

## Every [pos, honest ribbon] the tags allow.
static func ribbon_worlds(tags: Array, ribbons: Array) -> Array:
	var out: Array = []
	for honest: String in ["gold", "silver"]:
		var truths := _ribbon_truths(ribbons, honest)
		for pos in tags.size():
			if fits(tags, pos, truths):
				out.append([pos, honest])
	return out

static func ribbon_answers(tags: Array, ribbons: Array) -> Array:
	var out: Array = []
	for w: Array in ribbon_worlds(tags, ribbons):
		if not out.has(w[0]):
			out.append(w[0])
	return out

## What present `x` answers to `question` in the world (`pos`, `honest`): true for yes.
static func answer(question: String, x: int, pos: int, honest: String, ribbons: Array) -> bool:
	var truthful: bool = ribbons[x] == honest
	var fact := false
	match question:
		"inside": fact = pos == x
		"beside": fact = absi(pos - x) == 1
		"gold": fact = ribbons[pos] == "gold"
		"honest": fact = truthful
		# The other ribbon does the opposite of this one: tells the truth when this one lies.
		"other": fact = (pos == x) != truthful
	return fact == truthful

## Whether asking `question` to `x` tells the two presents left apart, whatever the answer.
static func decides(question: String, x: int, tags: Array, ribbons: Array) -> bool:
	var by_answer := {true: {}, false: {}}
	for w: Array in ribbon_worlds(tags, ribbons):
		by_answer[answer(question, x, w[0], w[1], ribbons)][w[0]] = true
	return by_answer[true].size() <= 1 and by_answer[false].size() <= 1
