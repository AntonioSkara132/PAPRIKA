extends Node

## Writes a save on Ambar just after Julius is erased, so loading it (F9)
## starts the Bjelko flashback. Run it with an isolated XDG_DATA_HOME, never
## against the real save:
##   XDG_DATA_HOME=/tmp/paprika_dream godot --headless --path . res://tools/godot/make_dream_save.tscn

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		print("Refusing to write: set XDG_DATA_HOME to a separate folder.")
		get_tree().quit(1)
		return
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
			"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["julius_met", "market_won", "eastgate_won", "farm_won", "luster_won", "yard_won", "palace_entered", "hall_won", "pjeskers_won",
			"cena_won", "ballroom_met", "ballroom_won", "nikola_thrown", "nikola_half", "nikola_beaten", "julius_erased"]:
		GameState.defeated_persistent_enemies.append("ambar_" + flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.gold = 300
	for item in ["iron_armor", "iron_spear"]:
		GameState.add_item(item)
		GameState.equip_item(item)
	GameState.add_item("stew", 3)
	GameState.add_item("berry_pie", 3)
	GameState.restore_health()
	game._on_story_travel_requested("ambar")
	for i in 3:
		await get_tree().process_frame
	var ambar := game.world as AmbarWorld
	ambar.player.global_position = ambar.davor_body_at() + Vector2(20, 0)
	ambar.capture_player_position()
	print("saved: ", GameState.save_game(), " to ", ProjectSettings.globalize_path(GameState.SAVE_PATH))
	get_tree().quit()
