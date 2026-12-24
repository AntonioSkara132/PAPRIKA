extends Node
## Starts the game in Dijkhaven (DijkhavenWorld) from the landing: loads the save (for the MC's
## level and gear) when there is one, sets the flags of the journey so far, and drops the city's
## own flags (in memory only). The save itself changes only when the city saves.
func _ready() -> void:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	if FileAccess.file_exists(GameState.SAVE_PATH):
		GameState.load_game()
	var flags := GameState.defeated_persistent_enemies
	for id in [CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG,
			KrizmaniRockWorld.LANDED_FLAG, KrizmaniRockWorld.AMBUSH_FLAG, KrizmaniRockWorld.DONE_FLAG, KrizmaniRockWorld.FLOWN_FLAG]:
		if not flags.has(PhoenixWorld.FLAG_PREFIX + String(id)):
			flags.append(PhoenixWorld.FLAG_PREFIX + String(id))
	for flag in flags.duplicate():
		if String(flag).begins_with(PhoenixWorld.FLAG_PREFIX + "dijkhaven_") and flag != PhoenixWorld.FLAG_PREFIX + KrizmaniRockWorld.FLOWN_FLAG:
			flags.erase(flag)
	GameState.dijkhaven_position = []
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	if game.game_ui != null:
		game.game_ui.refresh_location()
