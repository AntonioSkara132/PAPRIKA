class_name ArenaBracketView
extends Control

## The tournament's bracket screen in the hacker arena (one on one or pairs,
## switched with P), in the picker's style:
## one column per round (the play-in matches in a narrow first column, next to
## the place their winner takes), names, sprites and match scores, the next
## match in a gold frame, and a champion screen at the end. The deck shows
## behind it, darkened. HackerArena owns the tournament and fights the matches;
## the keys here call back into it.

const INK := Color("1c1730")
const PANEL := Color("29253b")
const CELL := Color("302b3a")
const CELL_EDGE := Color("57506d")
const CREAM := Color("f7f1dd")
const GOLD := Color("f5c34c")
const MUTED := Color("b6adbf")
const RED := Color("d94b4b")
const TOP := 52.0
const BOTTOM := 326.0
const ROW := 15.0
const COLUMN_GAP := 6.0

var arena: Node
var tournament: ArenaTournament
## A line under the title: what is happening ("Simulating ...").
var message := ""
var show_champion := false
var busy := false
var _textures := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func handle_key(key: InputEventKey) -> bool:
	if key.echo:
		return true
	if show_champion:
		if key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
			show_champion = false
			queue_redraw()
		return true
	if busy:
		return true
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			arena.tournament_play_next()
		KEY_S:
			arena.tournament_simulate()
		KEY_L:
			arena.tournament_toggle_level()
		KEY_N:
			arena.tournament_new()
		KEY_P:
			arena.tournament_toggle_pairs()
		KEY_C:
			if tournament.champion() != "":
				show_champion = true
		KEY_ESCAPE, KEY_T:
			arena.close_tournament()
		_:
			return false
	queue_redraw()
	return true

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

## Draws the entrant's sprites (both for a pair) side by side at `height`,
## from `at`. Returns the right edge.
func _draw_art(id: String, at: Vector2, height: float) -> float:
	var x := at.x
	for member in ArenaRoster.members(id):
		var texture := _texture(member)
		var width := texture.get_width() * height / texture.get_height()
		draw_texture_rect(texture, Rect2(Vector2(x, at.y), Vector2(width, height)), false)
		x += width + 1.0
	return x - 1.0

func _texture(id: String) -> Texture2D:
	var path := ArenaRoster.picker_art(id)
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]

## The round shown in the first full column: round 1 when round 0 is a play-in.
func _base_round() -> int:
	return 1 if tournament.round_name(0) == "Play-in" else 0

## The height of one fighter's line in round `r`: ROW, or less when the round has so many
## matches (16, in the round of 32) that two full lines would run into the next match.
func _row(r: int) -> float:
	if r < _base_round():
		return ROW - 2.0
	return minf(ROW, (BOTTOM - TOP) / float((tournament.rounds[r] as Array).size()) * 0.5 - 0.25)

## The vertical centre of each match, by round.
func _centres() -> Array:
	var base := _base_round()
	var result := []
	for r in tournament.rounds.size():
		result.append([])
	var count := (tournament.rounds[base] as Array).size()
	for i in count:
		result[base].append(TOP + (BOTTOM - TOP) * (float(i) + 0.5) / float(count))
	for r in range(base + 1, tournament.rounds.size()):
		for i in (tournament.rounds[r] as Array).size():
			result[r].append((float(result[r - 1][i * 2]) + float(result[r - 1][i * 2 + 1])) * 0.5)
	if base == 1:
		for i in (tournament.rounds[0] as Array).size():
			var parent: float = result[1][i / 2]
			result[0].append(parent + (-0.5 if i % 2 == 0 else 0.5) * _row(1))
	return result

func _column_x(r: int) -> float:
	var columns := tournament.rounds.size() + 1
	var width := (640.0 - 12.0 - COLUMN_GAP * (columns - 1)) / float(columns)
	return 6.0 + float(r) * (width + COLUMN_GAP)

func _column_width() -> float:
	var columns := tournament.rounds.size() + 1
	return (640.0 - 12.0 - COLUMN_GAP * (columns - 1)) / float(columns)

func _draw() -> void:
	if tournament == null:
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.86))
	_centered(font, 18, "TOURNAMENT", 15, GOLD)
	_centered(font, 30, "%s  ·  best of %d, final best of %d  ·  MC: %s, %s loadout" % [tournament.kind_name(),
		tournament.best_of, tournament.final_best_of, tournament.mc_weapon_name(), tournament.mc_level], 8, MUTED)
	var next := tournament.next_match()
	var centres := _centres()
	var width := _column_width()
	var base := _base_round()
	for r in tournament.rounds.size():
		var x := _column_x(r)
		var title := tournament.round_name(r)
		if r == 0 and base == 1:
			title = "Play-in"
		draw_string(font, Vector2(x, 46), title, HORIZONTAL_ALIGNMENT_LEFT, width, 8, GOLD)
		for i in (tournament.rounds[r] as Array).size():
			var m: Dictionary = tournament.rounds[r][i]
			if r == 0 and base == 1 and bool(m["bye"]):
				continue
			_draw_match(font, m, x, width, float(centres[r][i]), m == next, _row(r))
			if r + 1 < tournament.rounds.size():
				var target_y: float = centres[r + 1][i / 2] + (-0.5 if i % 2 == 0 else 0.5) * _row(r + 1)
				var from := Vector2(x + width, float(centres[r][i]))
				var to := Vector2(_column_x(r + 1), target_y)
				var mid := (from.x + to.x) * 0.5
				draw_polyline(PackedVector2Array([from, Vector2(mid, from.y), Vector2(mid, to.y), to]), CELL_EDGE, 1.0)
	_draw_champion_column(font, centres)
	var line := message
	if line.is_empty():
		if not next.is_empty():
			line = "Next: %s, %s against %s (best of %d)" % [tournament.round_name(int(next["round"])), ArenaTournament.entrant_name(next["a"]), ArenaTournament.entrant_name(next["b"]), tournament.best_of_for(next)]
		else:
			line = "Champion: %s" % ArenaTournament.entrant_name(tournament.champion())
	_centered(font, 338, line, 8, CREAM)
	var other: String = ["P pairs", "P three on three", "P one on one"][tournament.team_size() - 1]
	var keys := "Enter play next match   S simulate the rest   C champion   N new run   %s   Esc picker" % other
	if not tournament.started():
		keys = "Enter play next   S simulate the rest   L MC loadout: %s   N new run   %s   Esc picker" % [tournament.mc_level, other]
	_centered(font, 351, keys, 8, MUTED)
	if show_champion:
		_draw_champion_screen(font)

func _draw_match(font: Font, m: Dictionary, x: float, width: float, centre: float, is_next: bool, row: float) -> void:
	# Text and faces shrink with the line; the text sits in the middle of it.
	var font_size := 8 if row > 11.0 else 7
	var base := row * 0.5 + font_size * 0.34 - 0.5
	for k in 2:
		var side := "a" if k == 0 else "b"
		var rect := Rect2(x, centre - row + float(k) * row, width, row - 1.0)
		draw_rect(rect, CELL)
		var id := String(m[side])
		if id == "":
			draw_string(font, rect.position + Vector2(4, base), "—", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CELL_EDGE)
			continue
		var art_end := _draw_art(id, rect.position + Vector2(2, 1 if row > 11.0 else 0), row - (3.0 if row > 11.0 else 1.0))
		var lost: bool = m["winner"] != "" and m["winner"] != id
		var won: bool = m["winner"] == id
		var name := "%d %s" % [int(m["seed_" + side]), ArenaTournament.label(id)]
		draw_string(font, Vector2(art_end + 3.0, rect.position.y + base), name, HORIZONTAL_ALIGNMENT_LEFT, rect.end.x - art_end - 19.0, font_size, MUTED if lost else CREAM)
		var score := "bye" if bool(m["bye"]) else str(int(m["wins_" + side]))
		if not bool(m["bye"]) and (m["games"] as Array).is_empty() and m["winner"] == "":
			score = ""
		draw_string(font, Vector2(rect.end.x - 14.0, rect.position.y + base), score, HORIZONTAL_ALIGNMENT_RIGHT, 12, font_size, GOLD if won else MUTED)
	if is_next:
		draw_rect(Rect2(x - 1.0, centre - row - 1.0, width + 2.0, row * 2.0 + 1.0), GOLD, false, 1.5)

func _draw_champion_column(font: Font, centres: Array) -> void:
	var r := tournament.rounds.size()
	var x := _column_x(r)
	var width := _column_width()
	draw_string(font, Vector2(x, 46), "Champion", HORIZONTAL_ALIGNMENT_LEFT, width, 8, GOLD)
	var y: float = centres[r - 1][0]
	var rect := Rect2(x, y - 22.0, width, 44.0)
	draw_rect(rect, PANEL)
	draw_rect(rect, GOLD if tournament.champion() != "" else CELL_EDGE, false, 1.0)
	var id := tournament.champion()
	draw_line(Vector2(_column_x(r - 1) + width, y), Vector2(x, y), CELL_EDGE, 1.0)
	if id == "":
		draw_string(font, rect.position + Vector2(0, 26), "?", HORIZONTAL_ALIGNMENT_CENTER, width, 10, MUTED)
		return
	var art_end := _draw_art(id, rect.position + Vector2(4, 3), 22.0)
	draw_string(font, rect.position + Vector2(4, 35), ArenaTournament.label(id), HORIZONTAL_ALIGNMENT_LEFT, width - 8.0, 8, GOLD)
	draw_string(font, Vector2(art_end + 4.0, rect.position.y + 16), "seed %d" % tournament.seed_of(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, MUTED)

func _draw_champion_screen(font: Font) -> void:
	var id := tournament.champion()
	var box := Rect2(170, 92, 300, 170)
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.6))
	draw_rect(box, PANEL)
	draw_rect(box, GOLD, false, 3.0)
	draw_string(font, box.position + Vector2(0, 28), "CHAMPION", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 22, GOLD)
	var art_width := 0.0
	for member in ArenaRoster.members(id):
		art_width += _texture(member).get_width() * 64.0 / _texture(member).get_height() + 1.0
	_draw_art(id, box.position + Vector2((box.size.x - art_width) * 0.5, 38), 64.0)
	draw_string(font, box.position + Vector2(0, 122), ArenaTournament.entrant_name(id), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 14, CREAM)
	var final_match: Dictionary = tournament.rounds[tournament.rounds.size() - 1][0]
	var runner_up := String(final_match["b"] if final_match["winner"] == final_match["a"] else final_match["a"])
	var score := "%d-%d" % [maxi(int(final_match["wins_a"]), int(final_match["wins_b"])), mini(int(final_match["wins_a"]), int(final_match["wins_b"]))]
	draw_string(font, box.position + Vector2(0, 140), "seed %d · beat %s %s in the final" % [tournament.seed_of(id), ArenaTournament.entrant_name(runner_up), score], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 8, MUTED)
	draw_string(font, box.position + Vector2(0, 160), "Enter: back to the bracket", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 8, MUTED)

func _centered(font: Font, y: float, text: String, font_size: int, colour: Color) -> void:
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 640, font_size, colour)
