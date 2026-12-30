class_name KalafatSecondFight
extends Node

## The second fight on Kalafat's square, after Bojko beat Malko: the player's
## fighter, the MC or Olgra (KalafatWorld's choice after the duel), against
## KudBojko in Gregorio's Istrator armour (KalafatDuel.wear_armour), with
## kud_bojko's stats and AI unchanged. The player controls the fighter; nobody
## else joins: Donat and Opto stand still (KalafatWorld locks them), Malko,
## Olgra's stand-in, the hackers and the crowd only watch, and Bojko's only
## target is the fighter (the one body left in "party_target", and his
## focus_target).
##
## Bojko and Olgra start at full health, the MC with the health they have; the fighter on duel_west and Bojko on duel_east,
## where Malko and Bojko stood for the reveal, with the same health bars as
## Malko's duel: the fighter's on the left, Bojko's on the right. Bojko stands
## still for START_PAUSE first, so a player coming out of the choice or a load
## has a moment to take the keys.
## Bojko at his floor health (10% of his maximum; KudFighter.take_damage stops
## there) is a win: `finished` is emitted after END_PAUSE. The fighter beaten
## is a defeat, and the last save loads (Main._on_player_defeated), the one made
## when the choice was made, so the fight starts again. The MC beaten goes
## through GameState's own defeat; Olgra down sends it from here.
##
## When the MC fights, his Evade goes off by itself at the last moment before
## one of Bojko's blows lands on him (AUTO_EVADE_LEAD, as the Voice does it in
## Gregorio's summit fight; user, 2026-12-16). It spends the MC's own glitch
## meter as a pressed Evade does, so with the meter empty, or inside the Heavy
## Lance's ring, it does not happen. It never attacks or aims for the player.

signal finished

const BAR_SIZE := KalafatDuel.BAR_SIZE
const BAR_TOP := KalafatDuel.BAR_TOP
const BAR_GAP := KalafatDuel.BAR_GAP
const BAR_FILL := {"fighter": Color("6fb3e0"), "bojko": Color("d94b4b")}
const END_PAUSE := KalafatDuel.END_PAUSE
const START_PAUSE := 1.0
## How soon before Bojko's blow lands the MC's Evade goes off by itself.
const AUTO_EVADE_LEAD := KySummit.VOICE_EVADE_LEAD

var world: KalafatWorld
## "mc" or "olgra".
var who := ""
## The body the player fights in: world.player or an OlgraFighter.
var fighter: CharacterBody2D
var bojko: KudBojko
## "ready" (START_PAUSE), "fight", "won", "lost", "done", or "" before start and after clear().
var phase := ""
var elapsed := 0.0
var bars: CanvasLayer
var _bar := {}
var _bar_text := {}
var _end_left := END_PAUSE
## How many times the MC's Evade went off by itself, for the tests.
var auto_evades := 0

func _init(owner_world: KalafatWorld) -> void:
	world = owner_world
	name = "KalafatSecondFight"

## Starts the fight with `body` (the player, or Olgra's fighter already in the
## party and controlled) for `fighter_id` ("mc" or "olgra").
func start(fighter_id: String, body: CharacterBody2D) -> void:
	who = fighter_id
	fighter = body
	KudFighter.reset_shared()
	bojko = KudBojko.create(world.marker("duel_east"), "kud_bojko")
	(bojko._sprite as Sprite2D).texture = load(KalafatDuel.KIZARU_ART) as Texture2D
	KalafatDuel.wear_armour(bojko)
	bojko.health = bojko.max_health
	world.actors_root.add_child(bojko)
	bojko.focus_target = fighter
	bojko.frozen = true
	_make_bars()
	elapsed = 0.0
	_end_left = END_PAUSE
	phase = "ready"

func running() -> bool:
	return phase == "ready" or phase == "fight" or phase == "won"

## The fighter's health and maximum as the bar shows them.
func fighter_health() -> Vector2i:
	if not is_instance_valid(fighter):
		return Vector2i.ZERO
	if fighter is Player:
		return Vector2i(GameState.health, GameState.max_health)
	var body := fighter as RaidSoldier
	return Vector2i(body.health, body.max_health)

func fighter_beaten() -> bool:
	if not is_instance_valid(fighter):
		return true
	if fighter is Player:
		return GameState.health <= 0
	var body := fighter as RaidSoldier
	return body.down or body.health <= 0

func bojko_beaten() -> bool:
	return is_instance_valid(bojko) and bojko.health <= bojko.floor_health()

func _physics_process(delta: float) -> void:
	if not running():
		return
	_show_health()
	if phase == "ready":
		elapsed += delta
		if elapsed >= START_PAUSE:
			bojko.frozen = false
			phase = "fight"
		return
	if phase == "fight":
		elapsed += delta
		_auto_evade()
		if bojko_beaten():
			phase = "won"
			bojko.freeze()
			bojko.frozen = true
		elif fighter_beaten():
			phase = "lost"
			bojko.freeze()
			bojko.frozen = true
			# The MC's own defeat already loads the last save; Olgra's does it here.
			if who == "olgra":
				GameState.player_defeated.emit.call_deferred()
		return
	_end_left -= delta
	if _end_left <= 0.0:
		phase = "done"
		_remove_bars()
		finished.emit()

## The MC's Evade at the last moment before Bojko's blow lands on him.
func _auto_evade() -> void:
	if who != "mc" or not is_instance_valid(fighter) or not is_instance_valid(bojko) or not fighter is Player:
		return
	var mc := fighter as Player
	if mc.is_phasing():
		return
	var left := bojko.seconds_until_hit(mc)
	if left >= 0.0 and left <= AUTO_EVADE_LEAD and mc.glitch_evade():
		auto_evades += 1

## Removes Bojko and the bars. The world puts its people back.
func clear() -> void:
	phase = ""
	KudFighter.reset_shared()
	if is_instance_valid(bojko):
		bojko.freeze()
		bojko.queue_free()
	bojko = null
	_remove_bars()

## The fighter's bar on the left half of the bottom of the screen and Bojko's
## on the right, as in Malko's duel (KalafatDuel._make_bars).
func _make_bars() -> void:
	_remove_bars()
	bars = CanvasLayer.new()
	bars.name = "DuelBars"
	bars.layer = 900
	add_child(bars)
	var width := float(ProjectSettings.get_setting("display/window/size/viewport_width", 640))
	for key: String in ["fighter", "bojko"]:
		var left := width * 0.5 - BAR_GAP * 0.5 - BAR_SIZE.x if key == "fighter" else width * 0.5 + BAR_GAP * 0.5
		var bar := ProgressBar.new()
		bar.name = "Bar_" + key
		bar.show_percentage = false
		bar.position = Vector2(left, BAR_TOP)
		bar.size = BAR_SIZE
		bar.custom_minimum_size = BAR_SIZE
		bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END if key == "fighter" else ProgressBar.FILL_END_TO_BEGIN
		bar.add_theme_stylebox_override("background", _box(KalafatDuel.BAR_BACK))
		bar.add_theme_stylebox_override("fill", _box(BAR_FILL[key]))
		bars.add_child(bar)
		var text := Label.new()
		text.name = "Name_" + key
		text.position = Vector2(left, BAR_TOP - 15.0)
		text.size = Vector2(BAR_SIZE.x, 14)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if key == "fighter" else HORIZONTAL_ALIGNMENT_RIGHT
		text.add_theme_font_size_override("font_size", 10)
		text.add_theme_color_override("font_color", KalafatDuel.BAR_TEXT)
		text.add_theme_color_override("font_shadow_color", KalafatDuel.BAR_SHADOW)
		text.add_theme_constant_override("shadow_offset_x", 1)
		text.add_theme_constant_override("shadow_offset_y", 1)
		bars.add_child(text)
		_bar[key] = bar
		_bar_text[key] = text
	_show_health()

func _box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = KalafatDuel.BAR_EDGE
	box.set_border_width_all(1)
	return box

func _show_health() -> void:
	if not _bar.has("fighter"):
		return
	var own := fighter_health()
	var rows := [["fighter", own.x, own.y, "MC" if who == "mc" else "Olgra"]]
	if is_instance_valid(bojko):
		rows.append(["bojko", bojko.health, bojko.max_health, "Bojko"])
	for row: Array in rows:
		var bar := _bar[row[0]] as ProgressBar
		bar.max_value = maxi(1, int(row[2]))
		bar.value = int(row[1])
		(_bar_text[row[0]] as Label).text = "%s  %d/%d" % [row[3], row[1], row[2]]

func _remove_bars() -> void:
	if is_instance_valid(bars):
		bars.queue_free()
	bars = null
	_bar.clear()
	_bar_text.clear()
