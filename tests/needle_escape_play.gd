extends Node

## Plays the Needle's escape from Skrapa (scripts/ship_battle/needle_escape.gd) on its own,
## with the radio lines from SkrapaWorld. When a battle ends, a new one starts.

var layer: CanvasLayer

func _ready() -> void:
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	layer = CanvasLayer.new()
	add_child(layer)
	_open()

func _open() -> void:
	var battle := NeedleEscape.new()
	battle.lines = SkrapaWorld.ESCAPE_LINES
	battle.finished.connect(func(result: String) -> void:
		print("Needle escape: ", result)
		_open.call_deferred())
	layer.add_child(battle)
