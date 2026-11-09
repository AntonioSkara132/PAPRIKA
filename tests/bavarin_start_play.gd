extends "res://tests/bavarin_play.gd"

## Starts the real game at the start of Bavarin: the same party and gear as
## bavarin_play.gd, flown from Smokva into the canyon where Veki hides the
## Lasta. The game is saved there, so F9 comes back to this point. Run it with
## its own XDG_DATA_HOME so the player's real save is not touched.

func _start() -> void:
	await super._start()
	var game := get_child(0)
	if not GameState.defeated_persistent_enemies.has("smokva_ship_battle_won"):
		GameState.defeated_persistent_enemies.append("smokva_ship_battle_won")
	game._on_story_travel_requested("bavarin")
	await get_tree().process_frame
	GameState.save_game()
	GameState.notify("The start of Bavarin. Talk to Veki in the canyon. Saved here.")
