extends Node
## Starts the game at the Dust Coyotes' raid on the Lasta (CoyoteRaidWorld):
## loads the save (for the MC's level and gear) when there is one, then sets the
## journey's start flag, which the journey's own beginning will set once it is
## built, and opens the raid from its ship battle (or the deck, if the save has
## the Coyotes aboard already). The save itself changes only when the raid saves.
func _ready() -> void:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.SAVE_PATH):
		GameState.load_game()
	var flag := PhoenixWorld.FLAG_PREFIX + CoyoteRaidWorld.JOURNEY_FLAG
	if not GameState.defeated_persistent_enemies.has(flag):
		GameState.defeated_persistent_enemies.append(flag)
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "coyote_raid")
	if game.game_ui != null:
		game.game_ui.refresh_location()
