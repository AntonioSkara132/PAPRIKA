extends Node

## The boarding of Sevina's flagship (FlagshipWorld), from the fleet battle's win:
##  - the win plays the hook scene in Phoenix, sets phoenix_flagship_hooked,
##    saves, and Main opens FlagshipWorld on the flagship's map;
##  - the breach scene plays, then the hangar fight starts: the party and the
##    Breecians (Malko, Štipki, Bojko, Dvornik, four soldiers) on team 0, the
##    first wave of the crew on team 1;
##  - a beaten wave brings the next one with its lines;
##  - a knockout never reloads: the fight starts again from the same wave;
##  - a load during the fight opens the flagship again and starts the hangar;
##  - the third wave beaten sets phoenix_flagship_hangar_won and saves, and a
##    load after it opens the flagship with no fight.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	load("res://tests/fleet_story_smoke.gd").set_fleet_launched_flags()
	GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + PhoenixFleetHome.HOME_FLAG)
	game._on_story_travel_requested("phoenix")
	await _frames(8)
	await _end_scenes()
	var phoenix := game.world as PhoenixWorld
	if phoenix == null or phoenix.fleet_battle == null:
		_check(false, "Phoenix opens the fleet battle")
		_finish()
		return
	await _win_battle(phoenix)
	var world := game.world as FlagshipWorld
	if world == null:
		_check(false, "the flagship opens after the hook")
		_finish()
		return
	await _hangar(world)
	_finish()

func _win_battle(phoenix: PhoenixWorld) -> void:
	var battle := phoenix.fleet_battle
	_check(battle.won_banner.contains("CRIPPLED") and battle.lines["won"] == PhoenixFleetHome.WON_RADIO, "the battle ends with the flagship crippled, not sunk")
	battle.damage_unit(battle.flagships[FleetBattle.REPUBLIC], 999999)
	await _frames(int(FleetBattle.END_SECONDS * 60.0) + 20)
	_check(ui.scene_playing() and _said() == PhoenixFleetHome.HOOK_LINES, "the hook scene plays in Phoenix")
	_check(_saved("phoenix_fleet_battle_won"), "the win is saved before the hook")
	ui._end_scene(Callable())
	await _frames(8)
	_check(game.world is FlagshipWorld and GameState.current_planet == "phoenix", "Main opens the flagship; the planet stays Phoenix")
	_check(_saved("phoenix_flagship_hooked"), "phoenix_flagship_hooked is set and saved")

func _hangar(world: FlagshipWorld) -> void:
	await _frames(2)
	_check(ui.scene_playing() and _said() == FlagshipWorld.HOOK_LINES, "the breach scene plays")
	_check(world.area() == "hangar" and world.player.global_position.distance_to(world.marker("hangar_mc_at")) < 30.0, "the MC is at the Lasta's breach in the hangar")
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	_check(world.fight == "hangar" and world.wave == 0, "the hangar fight starts at wave 1")
	_check_teams(world, 0)
	# Wave 1 beaten: wave 2 and its lines.
	await _beat_foes(world)
	await _frames(4)
	_check(world.wave == 1 and ui.scene_playing() and _said() == FlagshipWorld.WAVE_LINES[1], "wave 1 beaten: wave 2 comes with its lines")
	await _end_scenes()
	_check_teams(world, 1)
	# A knockout: no reload, the fight again from wave 2.
	var foes_before := world.foes.duplicate()
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(4)
	_check(game.world == world and ui.scene_playing() and _said() == FlagshipWorld.LOST_LINES, "a knockout plays the lost lines and loads nothing")
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	_check(world.fight == "hangar" and world.wave == 1 and GameState.health == GameState.max_health, "the fight starts again from wave 2 with full health")
	_check(world.foes.size() == (FlagshipWorld.FIGHTS["hangar"]["waves"][1] as Array).size() and not world.foes.any(func(f: Enemy) -> bool: return foes_before.has(f)),
		"wave 2 comes again in full")
	_check(world.player.global_position.distance_to(world.marker("hangar_mc_at")) < 30.0, "the party is back at the breach")
	# A load during the fight: the flagship again, from the breach.
	await _load()
	world = game.world as FlagshipWorld
	_check(world != null, "a load during the fight opens the flagship")
	if world == null:
		return
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	_check(world.fight == "hangar" and world.wave == 0, "after a load the hangar starts again")
	# All three waves.
	for i in 3:
		await _beat_foes(world)
		await _frames(6)
		await _end_scenes()
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.HANGAR_FLAG) and _saved("phoenix_flagship_hangar_won"), "the third wave beaten sets phoenix_flagship_hangar_won and saves")
	_check(world.fight == "" and world.foes.is_empty() and world.allies.is_empty(), "the fight is over")
	_check(world.story_status_text().contains("not built yet"), "the status says what comes next: %s" % world.story_status_text())
	await _load()
	world = game.world as FlagshipWorld
	await _frames(4)
	_check(world != null and world.fight == "" and not ui.scene_playing(), "a load after the hangar opens the flagship with no fight")

func _check_teams(world: FlagshipWorld, wave: int) -> void:
	var expected: Array = FlagshipWorld.FIGHTS["hangar"]["waves"][wave]
	_check(world.foes.size() == expected.size() and world.foes.all(func(f: Enemy) -> bool: return world.teams.team_of(f) == 1),
		"wave %d: %d of the crew on team 1" % [wave + 1, expected.size()])
	_check(world.allies.size() == FlagshipWorld.ALLIES.size() and world.allies.values().all(func(a: Enemy) -> bool: return world.teams.team_of(a) == 0),
		"the Breecians are on the party's side")
	_check(world.allies["malko"] is KudMalko and world.allies["dvornik"].enemy_id == "flagship_dvornik", "Malko is the KUD's Malko and Dvornik fights with them")
	_check(world.teams.team_of(world.player) == 0 and world.teams.team_of(world.party_donat) == 0 and world.teams.team_of(world.party_opto) == 0,
		"the MC, Donat and Opto are on team 0")

# ---------- helpers ----------

## Beats the wave that is on now (and only it: the next wave may come in between).
func _beat_foes(world: FlagshipWorld) -> void:
	var wave := world.foes.duplicate()
	for round in 2:
		for foe in wave:
			if is_instance_valid(foe) and not world.teams.is_beaten(foe):
				foe.take_damage(100000, foe.global_position + Vector2(0, -10))
		await _frames(4)

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _load() -> void:
	game._load_saved_game()
	await _frames(8)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("flagship: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
