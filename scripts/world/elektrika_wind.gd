extends Node2D

const HUB := Vector2(300, 53)
const MILL := Vector2(151, 108)
const INK := Color("203342")
const BRASS := Color("ffcc73")
const COPPER := Color("dd8343")
const CLOTH := Color("fff4d6")
var time := 0.0

func _process(delta: float) -> void:
	if visible:
		time += delta
		queue_redraw()

func _draw() -> void:
	for i in 3:
		var angle := time * 0.59 + i * TAU / 3
		var blade := PackedVector2Array()
		for p: Vector2 in [Vector2.ZERO, Vector2(11,-5), Vector2(39,-2), Vector2(39,0), Vector2(11,2), Vector2.ZERO]:
			blade.append((HUB + p.rotated(angle)).round())
		draw_colored_polygon(blade, CLOTH)
		draw_polyline(blade, INK)
		draw_line(HUB + Vector2(32,-2).rotated(angle), HUB + Vector2(39,-1).rotated(angle), COPPER, 2)
	draw_circle(HUB, 5, INK)
	draw_circle(HUB, 4, COPPER)
	draw_circle(HUB, 2, CLOTH)
	for j in 17:
		var at := Vector2(168 + (j * 17) % 29, 57 + fmod(time * 61 + j * 31, 70))
		draw_line(at, at + Vector2(0, 4), Color("defff5"))
	for i in 12:
		var end := MILL + Vector2.from_angle(0.82 * time + i * TAU / 12) * 24
		draw_line(MILL, end, INK, 4)
		draw_line(MILL, end, COPPER, 2)
		draw_rect(Rect2(end - Vector2(2, 2), Vector2(4, 4)), BRASS)
	draw_circle(MILL, 6, INK)
	draw_circle(MILL, 5, BRASS)
	draw_circle(MILL, 3, Color("72493c"))
