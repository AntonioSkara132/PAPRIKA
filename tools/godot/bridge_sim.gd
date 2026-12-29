extends Node

## Headless, --fixed-fps 60, XDG_DATA_HOME=$(mktemp -d). No save needed.
## GLITCH_LEVEL=0 is the stand-and-trade control; default is Glitching II.
func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var home := OS.get_environment("XDG_DATA_HOME")
	if home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(home + "/"):
		push_error("Use an isolated save directory.")
		get_tree().quit(1)
		return
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	var level := int(OS.get_environment("GLITCH_LEVEL")) if OS.has_environment("GLITCH_LEVEL") else 2
	for flag in [FlagshipWorld.HOOKED_FLAG, FlagshipWorld.HANGAR_FLAG, FlagshipWorld.GUN_DECK_FLAG, FlagshipWorld.ARMOURY_FLAG, FlagshipWorld.BRAIN_FLAG]:
		GameState.defeated_persistent_enemies.append(FlagshipWorld.FLAG_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(GameState.BRINE_FLAG)
	GameState.complete_davor_drills()
	if level > 0:
		GameState.learn_glitch(level)
	GameState.max_health = 150
	GameState.equipment.weapon = "iron_spear"
	GameState.equipment.armor = "tvrdium_armor"
	game._switch_world("phoenix", false, Vector2.ZERO, "flagship")
	for i in 10:
		await get_tree().physics_frame
	var world := game.world as FlagshipWorld
	world.go_through("brain_stairs_at")
	var ui := game.game_ui as GameUI
	while ui.scene_playing():
		ui._end_scene(Callable())
		await get_tree().physics_frame
	world.bot = ArenaMcAi.new()
	world.bot.rng.seed = 1
	var boss := world.foes[0] as SevinaBoss
	var previous := ""
	var hp := GameState.health
	print("SIM: 150 HP, iron spear, Tvrdium, Glitching %d" % GameState.glitch_level())
	for i in 60 * 100:
		await get_tree().physics_frame
		if previous != boss.move or hp != GameState.health or ui.scene_playing():
			print("SIM %5.2fs | MC %3d | Sevina %4d | P%d %s | range %d" % [i / 60.0, GameState.health, boss.health, boss.phase, boss.move, boss.global_position.distance_to(world.player.global_position)])
			previous = boss.move
			hp = GameState.health
		if ui.scene_playing():
			print("SIM end: ", "WON" if boss.has_escaped else "KNOCKOUT")
			get_tree().quit()
			return
	print("SIM end: timeout")
	get_tree().quit(1)
