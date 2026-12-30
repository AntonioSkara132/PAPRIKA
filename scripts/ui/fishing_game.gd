class_name FishingGame
extends Control

## Fishing from the boat at Skamp's west pier. Space casts; the float bobs, and
## when a fish bites it dives and Space has to come within the bite's time. Too
## early scares the fish, too late and it eats the bait. The catch goes into the
## pack: food, or for sale to Mare and the tavern. The better the fish, the
## shorter the bite and the rarer it is.

signal closed

const VIEW := Vector2(640, 360)
## Item id -> how often it bites (of 100) and the seconds to pull it out.
const FISH := {
	"sardines": {"chance": 55, "bite": 0.9},
	"sea_bream": {"chance": 30, "bite": 0.7},
	"octopus": {"chance": 15, "bite": 0.55},
}
const WAIT_MIN := 1.8
const WAIT_MAX := 5.0
## After a catch or a miss, before the line can be cast again.
const PAUSE := 0.6
const BOAT_ART := "res://assets/art/skamp/fishing_boat.png"
const BOAT_SCALE := 5.0
const WATER_Y := 176.0
const FLOAT_AT := Vector2(392, 236)
const ROD_TIP := Vector2(304, 140)

const CREAM := Color("f7f1dd")
const GOLD := Color("f5c34c")
const MUTED := Color("b6adbf")
const INK := Color("1c1730")

## "ready" (Space casts), "wait", "bite", "caught" or "missed".
var state := "ready"
var rng := RandomNumberGenerator.new()
## What is biting, or was caught last.
var fish := ""
## Item id -> how many were caught on this trip.
var catches := {}
var last_text := "Space throws the line in."
## Who sits in the boat.
var angler: Texture2D
var _left := 0.0
var _time := 0.0
var _boat: Texture2D
## Item id -> its picture, held here because a texture has to outlive _draw.
var _icons := {}

func _ready() -> void:
	add_to_group("ui_modal")
	add_to_group("bar_game")
	size = VIEW
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.randomize()
	_boat = load(BOAT_ART) as Texture2D
	for id: String in FISH:
		_icons[id] = load(ItemIcons.ICON_PATHS[id])

func _process(delta: float) -> void:
	_time += delta
	_left = maxf(0.0, _left - delta)
	if state == "wait" and _left <= 0.0:
		_bite()
	elif state == "bite" and _left <= 0.0:
		_end("missed", "Too late. It took the bait and left.")
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("attack") or event.is_action_pressed("interact"):
		pull()
	else:
		return
	get_viewport().set_input_as_handled()

func close() -> void:
	closed.emit()
	queue_free()

## Space: casts the line, or pulls it out.
func pull() -> void:
	match state:
		"wait":
			_end("missed", "Too early. You scared it off.")
		"bite":
			GameState.add_item(fish)
			catches[fish] = int(catches.get(fish, 0)) + 1
			_end("caught", "%s!" % GameData.item(fish)["name"])
		_:
			if _left <= 0.0:
				state = "wait"
				_left = rng.randf_range(WAIT_MIN, WAIT_MAX)
				last_text = "Wait for the float to go under."

func _bite() -> void:
	var roll := rng.randi_range(1, 100)
	for id: String in FISH:
		roll -= int(FISH[id]["chance"])
		if roll <= 0:
			fish = id
			break
	state = "bite"
	_left = float(FISH[fish]["bite"])
	last_text = "Now!"

func _end(how: String, text: String) -> void:
	state = how
	_left = PAUSE
	last_text = text

# ---------- drawing ----------

func _draw() -> void:
	# A calm autumn evening: sky, the far edge of the sea, the water.
	draw_rect(Rect2(0, 0, VIEW.x, WATER_Y), Color("e7b98c"))
	draw_rect(Rect2(0, 110, VIEW.x, WATER_Y - 110), Color("efcfa0"))
	draw_circle(Vector2(520, WATER_Y - 14), 26, Color("fbe7b5"))
	draw_rect(Rect2(0, WATER_Y, VIEW.x, VIEW.y - WATER_Y), Color("3f7f96"))
	draw_rect(Rect2(0, WATER_Y, VIEW.x, 4), Color("7fb3bb"))
	for i in 34:
		var x := fposmod(i * 97.0 + _time * (4.0 + i % 3), VIEW.x + 40.0) - 20.0
		var y := WATER_Y + 12.0 + fmod(i * 41.0, VIEW.y - WATER_Y - 16.0)
		draw_rect(Rect2(roundf(x), y, 14 + i % 4 * 5, 2), Color("5d9bae") if i % 5 else Color("c8623a"))
	var rock := roundf(sin(_time * 1.4) * 2.0)
	var boat_at := Vector2(60, 124 + rock)
	if angler != null:
		draw_texture_rect(angler, Rect2(boat_at + Vector2(146, 12), angler.get_size() * 4.0), false)
	draw_texture_rect(_boat, Rect2(boat_at, _boat.get_size() * BOAT_SCALE), false)
	_draw_line_and_float(rock)
	_draw_panel()

func _draw_line_and_float(rock: float) -> void:
	var tip := ROD_TIP + Vector2(0, rock)
	if state == "bite":
		tip += Vector2(4, 12)
	draw_line(Vector2(242, 200 + rock), tip, Color("6b4228"), 4.0)
	if state in ["ready", "missed", "caught"]:
		draw_line(tip, tip + Vector2(0, 44), CREAM, 1.0)
		if state == "caught":
			draw_texture_rect(_icons[fish], Rect2(tip + Vector2(-24, 34), Vector2(48, 48)), false)
		return
	var bob := sin(_time * 3.0) * 2.0
	if state == "bite":
		bob = 13.0
	var at := FLOAT_AT + Vector2(0, roundf(bob))
	draw_line(tip, at, CREAM, 1.0)
	if state == "bite":
		for r: float in [14.0, 24.0]:
			draw_arc(FLOAT_AT + Vector2(0, 8), r, 0, TAU, 28, CREAM, 2.0)
		draw_string(get_theme_default_font(), FLOAT_AT + Vector2(-8, -16), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, GOLD)
		draw_rect(Rect2(at + Vector2(-3, -6), Vector2(6, 5)), Color("d2413a"))
		return
	draw_rect(Rect2(at + Vector2(-5, -10), Vector2(10, 9)), Color("d2413a"))
	draw_rect(Rect2(at + Vector2(-5, -1), Vector2(10, 7)), CREAM)
	draw_rect(Rect2(at + Vector2(-9, 6), Vector2(18, 2)), Color("7fb3bb"))

func _draw_panel() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(190, 8, 260, 58), Color(0.11, 0.09, 0.19, 0.9))
	draw_rect(Rect2(190, 8, 260, 58), GOLD, false, 1.0)
	draw_string(font, Vector2(196, 28), last_text, HORIZONTAL_ALIGNMENT_CENTER, 248, 14, GOLD if state in ["bite", "caught"] else CREAM)
	var parts := PackedStringArray()
	for id: String in catches:
		parts.append("%s %d" % [GameData.item(id)["name"], catches[id]])
	draw_string(font, Vector2(196, 44), "Caught: " + (", ".join(parts) if not parts.is_empty() else "nothing yet"), HORIZONTAL_ALIGNMENT_CENTER, 248, 10, CREAM)
	draw_string(font, Vector2(196, 59), "Space: cast and pull   Esc: back to the pier", HORIZONTAL_ALIGNMENT_CENTER, 248, 10, MUTED)
