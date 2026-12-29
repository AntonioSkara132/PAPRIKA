class_name MasnicaNotes
extends Control

## Opto's notes in Mašnica's game (MasnicaGame): the presents from left to right with the tags read
## so far, what she said, and what the question brought. The arrow keys choose a line, Space or E
## marks it (true, lie, nothing), Esc closes.

const PAPER := Color("f3ead2")
const INK := Color("2a2036")
const MUTED := Color("85779a")
const TRUE_INK := Color("2c8a4c")
const LIE_INK := Color("c23a3a")
const PAPERS := {"red": Color("d63a3e"), "blue": Color("4a70d6"), "green": Color("3e9658"), "yellow": Color("f0c442"), "purple": Color("8e54b8"), "white": Color("eeecf4")}
const RIBBONS := {"gold": Color("f8ce54"), "silver": Color("c4cee0"), "red": Color("de343c")}
const MARKS := ["", "true", "lie"]
const SHEET := Rect2(96, 22, 448, 316)

var game: MasnicaGame
var row := 0

func _ready() -> void:
	add_to_group("ui_modal")
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	queue_redraw()

func close() -> void:
	remove_from_group("ui_modal")
	queue_free()

func _input(event: InputEvent) -> void:
	var rows := game.boxes.size()
	if event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("move_down") and rows > 0:
		row = (row + 1) % rows
	elif event.is_action_pressed("move_up") and rows > 0:
		row = (row - 1 + rows) % rows
	elif event.is_action_pressed("attack") or event.is_action_pressed("interact"):
		mark(row)
	elif not event is InputEventKey:
		return
	queue_redraw()
	get_viewport().set_input_as_handled()

func mark(number: int) -> void:
	if game.laid < 3:
		game.marks[number] = MARKS[(MARKS.find(game.marks.get(number, "")) + 1) % 3]
	queue_redraw()

func heading() -> String:
	match game.laid:
		1:
			var k: int = game.puzzle["k"]
			return "%s of the five tags %s the truth." % [MasnicaLines.NUMBERS[k], "tells" if k == 1 else "tell"]
		2: return "One colour of ribbon always tells the truth, the other always lies."
	return "He's in a present. The present is in this room."

func line(number: int) -> String:
	if game.laid == 3:
		return "Empty. He's %d steps away from it." % game.steps[number] if game.steps.has(number) else "Not opened."
	if not game.read.has(number):
		return "(not read yet)"
	return "\"%s\"" % MasnicaPuzzles.says(game.puzzle["tags"][number], game.names)

func asked_text() -> String:
	if game.laid != 2:
		return "From one present to the next it's a bit over 2 steps." if game.laid == 3 and not game.steps.is_empty() else ""
	if game.asked.is_empty():
		return "One question to one present, not asked yet."
	return "Asked the %s one: %s  %s" % [game.names[game.asked["box"]], MasnicaPuzzles.QUESTION_TEXT[game.asked["question"]], "Yes (one knock)." if game.asked["yes"] else "No (two knocks)."]

func _text(at: Vector2, text: String, points: int = 10, color: Color = INK) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, SHEET.end.x - at.x - 8.0, points, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.09, 0.55))
	draw_rect(SHEET.grow(2), INK)
	draw_rect(SHEET, PAPER)
	for y in range(int(SHEET.position.y) + 56, int(SHEET.end.y) - 8, 14):
		draw_line(Vector2(SHEET.position.x + 6, y), Vector2(SHEET.end.x - 6, y), Color("ddd2b8"))
	var x := SHEET.position.x + 14.0
	_text(Vector2(x, 42), "Opto's notes", 14)
	_text(Vector2(x, 60), heading())
	var gap := 30.0
	for i in game.boxes.size():
		var box := game.boxes[i]
		var y := 84.0 + gap * _order(i)
		if row == i:
			draw_rect(Rect2(x - 6, y - 15, SHEET.size.x - 18, 22), Color(0.95, 0.76, 0.3, 0.35))
		draw_rect(Rect2(x, y - 11, 14, 13), INK)
		draw_rect(Rect2(x + 1, y - 10, 12, 11), PAPERS.get(box.paper, Color.WHITE))
		draw_rect(Rect2(x + 6, y - 10, 2, 11), RIBBONS.get(box.ribbon, Color.WHITE))
		var title := box.paper.capitalize()
		if game.laid == 2:
			title += ", " + box.ribbon
		elif game.laid == 3:
			title = ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh"][_order(i)] + " from the left"
		_text(Vector2(x + 20, y), title)
		_text(Vector2(x + 118, y), line(i), 10, INK if game.laid == 3 or game.read.has(i) else MUTED)
		var made: String = game.marks.get(i, "")
		if made != "":
			_text(Vector2(SHEET.end.x - 34, y), made.to_upper(), 10, TRUE_INK if made == "true" else LIE_INK)
	_text(Vector2(x, 84.0 + gap * game.boxes.size()), asked_text())
	_text(Vector2(x, SHEET.end.y - 8), "Up/Down: choose    Space or E: mark it true or lie    Esc: close" if game.laid < 3 else "Esc: close", 9, MUTED)

## A present's place from the left: in round 3 they have changed places.
func _order(number: int) -> int:
	return game.boxes.filter(func(box: GiftBox) -> bool: return box.position.x < game.boxes[number].position.x).size()
