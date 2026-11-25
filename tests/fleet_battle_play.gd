extends Node

## Plays the fleet battle on its own, for trying it out:
## godot --path . tests/fleet_battle_play.tscn
## A new battle starts when one ends.

var layer: CanvasLayer

func _ready() -> void:
	var main: Node2D = load("res://scripts/main.gd").new()
	main._ensure_input_actions()
	main.free()
	layer = CanvasLayer.new()
	add_child(layer)
	_new_battle()

func _new_battle() -> void:
	var battle := FleetBattle.new()
	battle.finished.connect(func(result: String) -> void:
		print("Fleet battle: ", result)
		_new_battle.call_deferred())
	layer.add_child(battle)
