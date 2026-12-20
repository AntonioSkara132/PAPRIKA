extends "res://tests/ky_dorms_night_fights.gd"

## Olgra's floor fights on the dormitory floor (ky_dorms_night_fights), with a
## second bot that uses her powers the way a player would, beside the one that
## walks and strikes. It presses the real keys (input events for C, X and Z),
## so the keys go through Player._glitch_key.
##
## - Counter (X): when a blow she can read is being readied at her, it presses
##   X after a reaction time of REACT_MIN to REACT_MAX frames; one time in
##   MISS_ONE_IN it is too slow and presses late (the counter is wasted).
## - Chat Overflow (C): when a red warning covers her that the counter cannot
##   take (too far, or the counter is waiting), after the same reaction time:
##   it breaks the blows being readied near her.
## - Double Repeat (Z): right after one of her strikes, when the meter has it.
## OLGRA_POWERS=0 turns this bot off, for the numbers without the powers.
## DORMS_ONLY and DORMS_RUNS work as in ky_dorms_night_fights.

const REACT_MIN := 8
const REACT_MAX := 16
const MISS_ONE_IN := 6
const LATE_BY := 30

var power_bot: PowerBot

func _ready() -> void:
	if OS.get_environment("OLGRA_POWERS") != "0":
		power_bot = PowerBot.new()
		power_bot.test = self
		power_bot.process_physics_priority = -10
		add_child(power_bot)
	super._ready()

## A blow from a key press (the counter) lands in the input step, before the
## crater's own step sets "storm_floor_dorms" for the hall won; the walking
## bot would then see no foes and check the flag a frame too early. While the
## hall's pair fight is still running, Olgra stands in as the last foe (the
## bot only swings at the air) until the crater ends it on its next step.
func _foes(extra: Array) -> Array:
	var out := super._foes(extra)
	if out.is_empty() and crater != null and crater.fight_floor == "ky_dorms" and not world.has_flag("storm_floor_dorms"):
		out.append(world.party_olgra)
	return out

func _report(label: String, results: Array) -> void:
	super._report(label, results)
	if power_bot != null:
		print("  powers so far: %s" % power_bot.totals())

class PowerBot extends Node:
	var test: Node
	var rng := RandomNumberGenerator.new()
	var frame := 0
	var _read_since := -1
	var _react := 0
	var _warn_since := -1
	var _release: Array[String] = []
	var _seen: Dictionary = {}
	var pressed := {"glitch_combo": 0, "glitch_evade": 0, "glitch_repeat": 0}

	func _ready() -> void:
		rng.seed = 4243 + int(OS.get_environment("DORMS_FIRST"))

	func totals() -> String:
		var olgra: OlgraFighter = test.world.party_olgra if test.world != null else null
		var counts := "pressed X %d, C %d, Z %d" % [pressed["glitch_combo"], pressed["glitch_evade"], pressed["glitch_repeat"]]
		if olgra == null:
			return counts
		return "%s; this body: counters %d (wasted %d), repeats %d, floods %d (reached %d, blows broken %d)" % [counts,
			olgra.counters, olgra.counters_wasted, olgra.repeats, olgra.chat_floods, olgra.chat_reached, olgra.chat_broken]

	func _key(action: String, on: bool) -> void:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = on
		Input.parse_input_event(event)

	func _press(action: String) -> void:
		_key(action, true)
		_release.append(action)
		pressed[action] = int(pressed[action]) + 1

	func _physics_process(_delta: float) -> void:
		frame += 1
		for action in _release:
			_key(action, false)
		_release.clear()
		if test.world == null or not is_instance_valid(test.world):
			return
		var olgra: OlgraFighter = test.world.party_olgra
		if olgra == null or not is_instance_valid(olgra) or not olgra.controlled or olgra.down or test.ui.scene_playing():
			_read_since = -1
			_warn_since = -1
			return
		var read := OlgraPowers.read_blows(olgra)
		var warned := not OlgraHearing.areas_hitting(get_tree(), olgra.global_position).is_empty()
		# Counter: react to the blow she can read.
		if not read.is_empty() and olgra.counter_wait <= 0.0:
			if _read_since < 0:
				_read_since = frame
				_react = rng.randi_range(REACT_MIN, REACT_MAX)
				if rng.randi_range(1, MISS_ONE_IN) == 1:
					_react += LATE_BY
			if frame - _read_since >= _react:
				_press("glitch_combo")
				_read_since = -1
			return
		if read.is_empty() and _read_since >= 0 and frame - _read_since >= _react:
			# Too late: the blow has landed, and the press is wasted.
			_press("glitch_combo")
			_read_since = -1
			return
		# Chat Overflow: a warning covers her that she cannot counter now.
		if warned and olgra.chat_wait <= 0.0:
			if _warn_since < 0:
				_warn_since = frame
				_react = rng.randi_range(REACT_MIN, REACT_MAX)
			if frame - _warn_since >= _react:
				_press("glitch_evade")
				_warn_since = -1
			return
		if not warned:
			_warn_since = -1
		# Double Repeat: a strike just made, and the meter has it.
		if not olgra._last_strike.is_empty() and olgra.glitch_meter >= OlgraFighter.REPEAT_COST:
			if olgra._strike_age <= OlgraFighter.REPEAT_WINDOW * 0.5:
				_press("glitch_repeat")
