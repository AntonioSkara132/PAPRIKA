class_name KalafatDuel
extends Node

## Malko's duel with Bojko on Kalafat's square (KalafatWorld.square_scene
## starts it after Bojko's "Gladly. We'll hold your trial now."). Both are AI:
## KudMalko and KudBojko from the council-room fight, with their stats and AI
## unchanged. They face each other through ArenaTeams, as in the hacker arena
## (ArenaRoster.spawn): Malko on team 0, Bojko on team 1, so each one's
## "party_target" is the other. The player only watches: the MC, Donat and
## Opto stand still on the west side (KalafatWorld locks them), nobody else
## joins, and the camera follows the two fighters.
##
## 1. "walk": both step out to duel_malko and duel_bojko.
## 2. "one": an ordinary fight until each has landed PHASE_ONE_HITS blows (a
##    blow lands when the other's health goes down), or PHASE_ONE_LIMIT
##    seconds have passed.
## 3. "pull": they stop and walk back to duel_west and duel_east.
## 4. "reveal": Bojko opens his mourning coat over the obsidian plate of
##    Gregorio's Istrator armour (bojko_kizaru.png), a few lines, and the
##    armour's bonuses (ARMOUR_*).
## 5. "two": the fight goes on with nothing scripted until one of them is
##    beaten (ArenaTeams.is_beaten: a KUD fighter is beaten at his floor
##    health, 10% of his maximum, and stops there).
## 6. "done": `finished` is emitted with "bojko" or "malko".

## The Istrator armour's bonuses, the same as the Istrator Elite Armor's
## ("elite_armor" in GameData.ITEMS) that GameState.wear_elite_armor gives
## Davor: armour 6, +200 health, +15 damage. Bojko already has armour 7 of his
## own; the plate adds its 6 to that (7 + 6 = 13), and the 15 goes on every
## blow he has (DAMAGE_KEYS).
const ARMOUR_PROTECTION := 6
const ARMOUR_HEALTH := 200
const ARMOUR_DAMAGE := 15
## Bojko's stats that are the damage of a blow (kud_bojko in GameData.ENEMIES).
const DAMAGE_KEYS := ["damage", "weapon_damage", "charge_damage", "echo_damage"]
const PHASE_ONE_HITS := 3
const PHASE_ONE_LIMIT := 90.0
const KIZARU_ART := "res://assets/art/kalafat/people/bojko_kizaru.png"
const MOURNING_ART := "res://assets/art/kalafat/people/bojko_mourning.png"
## Seconds the result stays as it is before the duel ends.
const END_PAUSE := 1.5
## The two health bars at the bottom of the screen while the duel runs, above
## the controls line:
## Malko's on the left, Bojko's on the right, as they stand on the square.
const BAR_SIZE := Vector2(150, 8)
const BAR_TOP := 322.0
const BAR_GAP := 24.0
const BAR_FILL := {"malko": Color("6fb3e0"), "bojko": Color("d94b4b")}
const BAR_BACK := Color("342536")
const BAR_EDGE := Color("11101b")
const BAR_TEXT := Color("f4ead2")
const BAR_SHADOW := Color("1c1730")

signal finished(winner: String)

var world: KalafatWorld
var teams: ArenaTeams
var malko: KudMalko
var bojko: KudBojko
var view: Node2D
## "walk", "one", "pull", "reveal", "two" or "done".
var phase := ""
## Blows landed by each fighter in phase one.
var hits := {"malko": 0, "bojko": 0}
## Seconds since the duel started, and when the reveal came (-1 before).
var elapsed := 0.0
var reveal_time := -1.0
## Health and maximum of both at the reveal, before the armour, for traces.
var at_reveal := {}
var winner := ""
var _health := {}
## The walks out to the middle and back, stopped by clear().
var _walks: Array[Tween] = []
var _end_left := END_PAUSE
## The bars' layer, and each fighter's bar and name line.
var bars: CanvasLayer
var _bar := {}
var _bar_text := {}

func _init(owner_world: KalafatWorld) -> void:
	world = owner_world
	name = "KalafatDuel"

## Puts the two fighters where the stand-ins `malko_at` and `bojko_at` were,
## on their teams, and walks them out to the middle of the square.
func start(malko_at: Vector2, bojko_at: Vector2) -> void:
	KudFighter.reset_shared()
	teams = ArenaTeams.new(world)
	add_child(teams)
	malko = KudMalko.create(malko_at)
	bojko = KudBojko.create(bojko_at, "kud_bojko")
	(bojko._sprite as Sprite2D).texture = load(MOURNING_ART) as Texture2D
	for pair: Array in [[malko, 0, "Malko"], [bojko, 1, "Bojko"]]:
		teams.register(pair[0], pair[1], true, pair[2], String(pair[2]).to_lower())
		world.actors_root.add_child(pair[0])
		(pair[0] as KudFighter).frozen = true
	_health = {"malko": malko.health, "bojko": bojko.health}
	view = Node2D.new()
	view.name = "DuelView"
	world.add_child(view)
	_follow()
	_make_bars()
	phase = "walk"
	_walks = [world._walk(malko, [world.marker("duel_malko")], 0.0), world._walk(bojko, [world.marker("duel_bojko")], 0.0)]
	await _walked()
	if phase != "walk":
		return
	malko.frozen = false
	bojko.frozen = false
	phase = "one"

func running() -> bool:
	return phase != "" and phase != "done"

func _physics_process(delta: float) -> void:
	if not running():
		return
	elapsed += delta
	_follow()
	_count_hits()
	_show_health()
	match phase:
		"one":
			if (hits["malko"] >= PHASE_ONE_HITS and hits["bojko"] >= PHASE_ONE_HITS) or elapsed >= PHASE_ONE_LIMIT:
				_pull_back()
		"two":
			if teams.is_beaten(malko) or teams.is_beaten(bojko):
				winner = "bojko" if teams.is_beaten(malko) else "malko"
				_end_left -= delta
				if _end_left <= 0.0:
					phase = "done"
					_remove_bars()
					finished.emit(winner)

## The camera sits between the two fighters.
func _follow() -> void:
	if is_instance_valid(view) and is_instance_valid(malko) and is_instance_valid(bojko):
		view.global_position = malko.global_position.lerp(bojko.global_position, 0.5) + Vector2(0, 12)

## A fall in one fighter's health is a blow landed by the other.
func _count_hits() -> void:
	for pair: Array in [["malko", malko, "bojko"], ["bojko", bojko, "malko"]]:
		var body := pair[1] as KudFighter
		if body.health < int(_health[pair[0]]):
			if phase == "one":
				hits[pair[2]] = int(hits[pair[2]]) + 1
		_health[pair[0]] = body.health

## Returns when both walks have ended, or were stopped by clear().
func _walked() -> void:
	while _walks.any(func(tween: Tween) -> bool: return tween.is_valid() and tween.is_running()):
		await get_tree().physics_frame

## Both stop, put away what they had started and walk back to their sides.
func _pull_back() -> void:
	phase = "pull"
	KudFighter.reset_shared()
	for body: KudFighter in [malko, bojko]:
		body.freeze()
		body.velocity = Vector2.ZERO
	_walks = [world._walk(malko, [world.marker("duel_west")], 0.0), world._walk(bojko, [world.marker("duel_east")], 0.0)]
	await _walked()
	if phase != "pull":
		return
	await _reveal()

## Bojko opens his coat over Gregorio's armour, and the armour's bonuses.
func _reveal() -> void:
	phase = "reveal"
	reveal_time = elapsed
	at_reveal = {"malko": malko.health, "malko_max": malko.max_health, "bojko": bojko.health, "bojko_max": bojko.max_health}
	(bojko._sprite as Sprite2D).texture = load(KIZARU_ART) as Texture2D
	await world._say_lines([
		["", "Bojko steps back and unbuttons his mourning coat. Under it is a breastplate of black obsidian with red seams: the plate of Gregorio's Istrator armour."],
		["", "A murmur runs round the square."],
		["Olgra", "That's Gregorio's armour. From the stand in the council chamber."],
		["Bojko", "He left it to Breecia. I'm Breecia's fighter."],
	])
	wear_armour(bojko)
	_health["bojko"] = bojko.health
	_show_health()
	malko.frozen = false
	bojko.frozen = false
	phase = "two"

## The Istrator armour on `body`: its protection added to his armour, its health
## to his maximum and current health, its damage to each of his blows.
static func wear_armour(body: KudFighter) -> void:
	if body.has_meta("kizaru_armour"):
		return
	body.set_meta("kizaru_armour", true)
	body.definition["armor"] = int(body.definition.get("armor", 0)) + ARMOUR_PROTECTION
	body.max_health += ARMOUR_HEALTH
	body.health += ARMOUR_HEALTH
	for key: String in DAMAGE_KEYS:
		if body.definition.has(key):
			body.definition[key] = int(body.definition[key]) + ARMOUR_DAMAGE
	if body._label != null:
		body._label.text = "%s  Lv.%d  %d/%d" % [body._display_name(), body._stat("level", 1), body.health, body.max_health]

## Removes the fighters, the teams and the camera anchor.
func clear() -> void:
	phase = ""
	for tween: Tween in _walks:
		if tween.is_valid():
			tween.kill()
	_walks.clear()
	KudFighter.reset_shared()
	for body: Node in [malko, bojko]:
		if is_instance_valid(body):
			(body as KudFighter).freeze()
			body.queue_free()
	# Out of the tree at once: its slots would otherwise run to the end of this
	# frame and take the MC out of "party_target" again.
	if is_instance_valid(teams):
		teams.clear()
		remove_child(teams)
		teams.queue_free()
	if is_instance_valid(view):
		view.queue_free()
	_remove_bars()

## Malko's bar on the left half of the bottom of the screen and Bojko's on the
## right, each with his name and health over it. Bojko's grows with the armour.
func _make_bars() -> void:
	_remove_bars()
	bars = CanvasLayer.new()
	bars.name = "DuelBars"
	bars.layer = 900
	add_child(bars)
	var width := float(ProjectSettings.get_setting("display/window/size/viewport_width", 640))
	for key: String in ["malko", "bojko"]:
		var left := width * 0.5 - BAR_GAP * 0.5 - BAR_SIZE.x if key == "malko" else width * 0.5 + BAR_GAP * 0.5
		var bar := ProgressBar.new()
		bar.name = "Bar_" + key
		bar.show_percentage = false
		bar.position = Vector2(left, BAR_TOP)
		bar.size = BAR_SIZE
		bar.custom_minimum_size = BAR_SIZE
		bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END if key == "malko" else ProgressBar.FILL_END_TO_BEGIN
		bar.add_theme_stylebox_override("background", _box(BAR_BACK))
		bar.add_theme_stylebox_override("fill", _box(BAR_FILL[key]))
		bars.add_child(bar)
		var text := Label.new()
		text.name = "Name_" + key
		text.position = Vector2(left, BAR_TOP - 15.0)
		text.size = Vector2(BAR_SIZE.x, 14)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if key == "malko" else HORIZONTAL_ALIGNMENT_RIGHT
		text.add_theme_font_size_override("font_size", 10)
		text.add_theme_color_override("font_color", BAR_TEXT)
		text.add_theme_color_override("font_shadow_color", BAR_SHADOW)
		text.add_theme_constant_override("shadow_offset_x", 1)
		text.add_theme_constant_override("shadow_offset_y", 1)
		bars.add_child(text)
		_bar[key] = bar
		_bar_text[key] = text
	_show_health()

func _box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = BAR_EDGE
	box.set_border_width_all(1)
	return box

## Both bars as the fighters' health stands now.
func _show_health() -> void:
	for pair: Array in [["malko", malko, "Malko"], ["bojko", bojko, "Bojko"]]:
		if not _bar.has(pair[0]) or not is_instance_valid(_bar[pair[0]]) or not is_instance_valid(pair[1]):
			continue
		var body := pair[1] as KudFighter
		var bar := _bar[pair[0]] as ProgressBar
		bar.max_value = body.max_health
		bar.value = body.health
		(_bar_text[pair[0]] as Label).text = "%s  %d/%d" % [pair[2], body.health, body.max_health]

func _remove_bars() -> void:
	if is_instance_valid(bars):
		bars.queue_free()
	bars = null
	_bar.clear()
	_bar_text.clear()
