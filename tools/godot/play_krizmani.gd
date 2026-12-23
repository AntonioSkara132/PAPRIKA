extends Node
## Starts the game on the rock after the Dust Coyotes' raid (KrizmaniRockWorld):
## loads the save (for the MC's level and gear) when there is one, sets the
## journey's and the raid's flags, and opens the rock from the landing (or the
## fight, if the save has the ambush started). The save itself changes only when
## the rock saves.
func _ready() -> void:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.SAVE_PATH):
		GameState.load_game()
	for id in [CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG]:
		var flag: String = PhoenixWorld.FLAG_PREFIX + String(id)
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "krizmani_rock")
	if game.game_ui != null:
		game.game_ui.refresh_location()
