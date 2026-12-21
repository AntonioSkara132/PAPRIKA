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
##  - the third wave beaten sets phoenix_flagship_hangar_won and saves; the
##    squad splits: the KUD fight the armoury on their own, and the Lastans,
##    in the hangar, may climb either ladder (an open map; a room's ways out
##    stay shut while its fight is on);
##  - the armoury first: the Lastans join the KUD; down there Malko hauls the
##    MC up; its Admins, then the win, saved; then the gun deck through its door;
##  - the gun deck: the gun crew, then the Gunner, the Samurai and the Bosun,
##    who run for the far door at a third of their health; a load mid-fight
##    starts it again; with the Admins gone the deck is won and saved, and a
##    load after it opens the gun deck with no fight.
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
	# All three waves: the hangar is won, saved, and the squad splits.
	for i in 3:
		await _beat_foes(world)
		await _frames(6)
		if i < 2:
			await _end_scenes()
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.HANGAR_FLAG) and _saved("phoenix_flagship_hangar_won"), "the third wave beaten sets phoenix_flagship_hangar_won and saves")
	_check(ui.scene_playing() and _said() == FlagshipWorld.WON_LINES + FlagshipWorld.SPLIT_LINES, "the hangar's end and the split play")
	await _end_scenes()
	await _frames(4)
	_check(world.area() == "hangar" and world.fight == "" and not ui.scene_playing(), "an open map: the Lastans stay in the hangar, free to go")
	_check(world.side_fight == "armoury" and world.side_allies.size() == 4 and world.side_allies.values().all(func(a: Enemy) -> bool: return world.area(a.global_position) == "armoury"),
		"the KUD fight the armoury on their own meanwhile")
	_check(world.actors_root.get_children().filter(func(n: Node) -> bool: return n is FlagshipWorld.Door).size() == FlagshipWorld.DOORS.size(), "ladders and doors join the rooms")
	# A load between the rooms: the hangar, the KUD at it again.
	await _load()
	world = game.world as FlagshipWorld
	await _frames(6)
	_check(world != null and world.area() == "hangar" and world.fight == "" and world.side_fight == "armoury" and not ui.scene_playing(), "a load between the rooms: the hangar, and the KUD at the armoury")
	await _armoury(world)
	await _gun_deck(world)
	# A load after both: the gun deck, no fight.
	await _load()
	world = game.world as FlagshipWorld
	await _frames(4)
	_check(world != null and world.fight == "" and world.side_fight == "" and not ui.scene_playing() and world.area() == "gun_gallery", "a load after both opens the gun deck with no fight")

## The armoury first: up the right ladder to help the KUD.
func _armoury(world: FlagshipWorld) -> void:
	world.go_through("hangar_ladder_arm_at")
	await _frames(15)
	_check(world.area() == "armoury" and world.area(world.party_donat.global_position) == "armoury" and world.party_donat.order == "attack", "up the right ladder: the Lastans join the KUD in the armoury")
	_check(world.fight == "", "the gun deck has not started")
	world.go_through("arm_door_at")
	world.go_through("arm_hatch_at")
	await _frames(2)
	_check(world.area() == "armoury", "the armoury's doors stay shut while its fight is on")
	# Down in the armoury: Malko hauls the MC up; nothing starts again.
	var side_before := world.side_foes.duplicate()
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(4)
	_check(GameState.health > 0 and world.side_fight == "armoury" and world.side_foes == side_before, "down in the armoury, Malko hauls the MC up; nothing starts again")
	# Its waves: the Admins' scene, then the win.
	if world.side_wave == 0:
		await _beat(world, world.side_foes)
		await _frames(6)
		_check(world.side_wave == 1 and ui.scene_playing() and _said() == FlagshipWorld.ARMOURY_WAVE_LINES[1], "the armoury's Admins come with their scene")
		await _end_scenes()
	var admins := world.side_foes.filter(func(f: Enemy) -> bool: return is_instance_valid(f) and f is FlagshipAdmin)
	_check(admins.size() == 3 and admins.all(func(a: FlagshipAdmin) -> bool: return a.exit_point.distance_to(world.marker("arm_exit_at")) < 20.0),
		"the Shieldmaiden, the warden and the Fencing Master, with the blast door to run to")
	await _beat(world, world.side_foes)
	for i in 60 * 6:
		await get_tree().physics_frame
		if world.has_flag(FlagshipWorld.ARMOURY_FLAG):
			break
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.ARMOURY_FLAG) and _saved("phoenix_flagship_armoury_won") and world.side_fight == "", "with its Admins gone the armoury is won and saved")
	_check(ui.scene_playing() and _said() == FlagshipWorld.ARMOURY_WON_LINES, "the armoury's end plays")
	await _end_scenes()
	_check(world.story_status_text().contains("gun deck"), "the status points to the gun deck: %s" % world.story_status_text())
	# Then through the armoury's left door: the gun deck, and its fight starts.
	world.go_through("arm_door_at")
	await _frames(4)
	_check(world.area() == "gun_gallery" and ui.scene_playing() and _said() == FlagshipWorld.GUN_DECK_INTRO, "through the left door onto the gun deck: its scene")
	await _end_scenes()
	await _frames(2)
	await _end_scenes()

func _gun_deck(world: FlagshipWorld) -> void:
	_check(world.fight == "gun_deck" and world.wave == 0 and world.foes.size() == 6, "the gun deck fight starts with the gun crew")
	_check(world.teams.team_of(world.party_donat) == 0 and world.allies.is_empty(), "only the Lastans fight it")
	world.go_through("gg_hatch_at")
	await _frames(2)
	_check(world.area() == "gun_gallery", "the gun deck's ways out stay shut while its fight is on")
	await _beat_foes(world)
	await _frames(6)
	_check(world.wave == 1 and ui.scene_playing() and _said() == FlagshipWorld.GUN_DECK_WAVE_LINES[1], "the three Admins step out with their lines")
	var admins := world.foes.filter(func(f: Enemy) -> bool: return f is FlagshipAdmin)
	_check(admins.size() == 3 and admins.all(func(a: FlagshipAdmin) -> bool: return a.exit_point.distance_to(world.marker("gg_exit_at")) < 20.0),
		"the Gunner, the Samurai and the Bosun, each with the far door to run to")
	await _end_scenes()
	# A load mid-fight: the hangar again (the gun deck starts when they climb back up).
	world.capture_player_position()
	GameState.save_game(false)
	await _load()
	world = game.world as FlagshipWorld
	await _frames(4)
	_check(world.fight == "" and world.area() == "hangar", "a load during the gun deck puts the Lastans in the hangar")
	world.go_through("hangar_ladder_gg_at")
	await _frames(4)
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	_check(world.fight == "gun_deck" and world.wave == 0 and world.area() == "gun_gallery", "up the left ladder the gun deck starts again")
	await _beat_foes(world)
	await _frames(6)
	await _end_scenes()
	# The Admins run off; the deck is won once they are gone and the crew is down.
	await _beat_foes(world)
	_check(not world.has_flag(FlagshipWorld.GUN_DECK_FLAG), "not won while the Admins are still running for the door")
	for i in 60 * 6:
		await get_tree().physics_frame
		if world.has_flag(FlagshipWorld.GUN_DECK_FLAG):
			break
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.GUN_DECK_FLAG) and _saved("phoenix_flagship_gun_deck_won"), "with the Admins gone the deck is won and saved")
	_check(ui.scene_playing() and _said() == FlagshipWorld.GUN_DECK_WON_LINES, "the gun deck's end plays (the armoury already won)")
	await _end_scenes()
	_check(world.fight == "" and world.story_status_text().contains("Brain"), "the status points to the Brain: %s" % world.story_status_text())

func _beat(world: FlagshipWorld, list: Array) -> void:
	var those := list.duplicate()
	for round in 2:
		for foe in those:
			if is_instance_valid(foe) and (foe as Enemy).health > 0:
				foe.take_damage(100000, foe.global_position + Vector2(0, -10))
		await _frames(4)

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
