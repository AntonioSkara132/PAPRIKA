extends Node

## Writes a save on Kalafat just after the Lasta lands (Dragan has met Olgra,
## the party stands on the pads, the square meeting is still ahead), with every
## story upgrade a player has by then:
## - max health 150: training 28, Brine 52, Dalibor's thanks 20, Davor's drills 20
##   and the Phoenix training 30; Brine attack damage (x1.5) and Davor's faster
##   feet and attacks;
## - Glitching I-III (Evade, Combo, Repeat, Phase Strike, Ground Trap, Wave and
##   Wall) and Opto's Ball Run, Ball Roll and Shield Link;
## - the Iron Spear and Tvrdium Armor equipped, an Iron Bow in the bag, and
##   10 Iron Arrows selected.
## Run it with an isolated XDG_DATA_HOME, never against the real save:
##   XDG_DATA_HOME=/tmp/paprika_kalafat godot --headless --fixed-fps 60 --path . res://tools/godot/make_kalafat_save.tscn

const Story := preload("res://tests/kalafat_story_smoke.gd")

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
	var ui: GameUI = game.game_ui
	Story.set_war_news_flags()
	GameState.defeated_persistent_enemies.append("phoenix_" + PhoenixCouncil.ICEVANILLAS_FLAG)
	# set_war_news_flags marks the Phoenix training done without its +30.
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS + GameData.DAVOR_DRILL_HEALTH \
		+ GameData.SKAMP_THANKS_HEALTH + GameState.PHOENIX_MC_HEALTH_BONUS
	GameState.learn_glitch(3)
	for move: String in ["ball_run", "ball_roll", "shield_link"]:
		GameState.learn_opto_move(move)
	for item: String in ["iron_spear", "tvrdium_armor", "iron_bow"]:
		GameState.add_item(item)
	GameState.equip_item("iron_spear")
	GameState.equip_item("tvrdium_armor")
	GameState.add_item("iron_arrow", 10)
	GameState.select_arrows("iron_arrow")
	GameState.restore_health()
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	await _end_scenes(ui)
	var phoenix := game.world as PhoenixWorld
	phoenix.move_player(phoenix._walkable(phoenix.marker("lasta_door")))
	await _frames(2)
	phoenix._on_spot("lasta_door")
	await _frames(1)
	ui._end_scene(Callable())
	await _frames(8)
	var kalafat := game.world as KalafatWorld
	if kalafat == null:
		print("FAILED: the Lasta did not reach Kalafat")
		get_tree().quit(1)
		return
	await _frames(2)
	await _end_scenes(ui)
	await _frames(4)
	GameState.restore_health()
	print("arrived: ", kalafat.has_flag("arrived"), "  max health: ", GameState.max_health, "  glitch level: ", GameState.glitch_level(),
		"  equipment: ", GameState.equipment, "  arrows: ", GameState.inventory.get("iron_arrow", 0), " ", GameState.selected_arrows)
	print("saved: ", GameState.save_game(), " to ", ProjectSettings.globalize_path(GameState.SAVE_PATH))
	get_tree().quit()

func _end_scenes(ui: GameUI) -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
