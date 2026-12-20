extends Node
## Starts the game and loads the save at once (as F9 would): a quick way to
## play from wherever the save is, e.g. the flagship's hangar.
func _ready() -> void:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	game._load_saved_game()
