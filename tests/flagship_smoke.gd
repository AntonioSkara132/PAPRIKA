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
##    squad splits: the KUD wait in the armoury, and the Lastans, in the
##    hangar, may climb either ladder (an open map: a room's fight starts as
##    they come in, and its ways out stay shut until it is won);
##  - the armoury first: with the KUD, its guard, then its Admins, the win,
##    saved; then the gun deck through its door;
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
	_check(world.foes.is_empty() and world.allies.is_empty(), "no fight anywhere until the Lastans go into a room")
	_check(world.actors_root.get_children().filter(func(n: Node) -> bool: return n is FlagshipWorld.Door).size() == FlagshipWorld.DOORS.size(), "ladders and doors join the rooms")
	# A load between the rooms: the hangar, the KUD at it again.
	await _load()
	world = game.world as FlagshipWorld
	await _frames(6)
	_check(world != null and world.area() == "hangar" and world.fight == "" and not ui.scene_playing(), "a load between the rooms: the hangar, no fight")
	await _armoury(world)
	await _gun_deck(world)
	# A load after both: the gun deck, no fight.
	await _load()
	world = game.world as FlagshipWorld
	await _frames(4)
	_check(world != null and world.fight == "" and not ui.scene_playing() and world.area() == "gun_gallery", "a load after both opens the gun deck with no fight")
	await _brain(world)
	await _bridge(game.world as FlagshipWorld)

## The Brain: through the armoury's blast door; Sevina talks, every Admin fights.
func _brain(world: FlagshipWorld) -> void:
	world.go_through("gg_exit_at")
	await _frames(2)
	world.go_through("arm_exit_at")
	await _frames(4)
	_check(world.area() == "brain" and ui.scene_playing() and _said() == FlagshipWorld.BRAIN_INTRO, "through the blast door into the Brain: Dvornik says what it is, Sevina talks")
	_check(world.sevina_figure.visible, "Sevina stands at the top of the stairs")
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	var admins := world.foes.filter(func(f: Enemy) -> bool: return f is FlagshipAdmin)
	var old := world.foes.filter(func(f: Enemy) -> bool: return f is KizaruAdmin)
	_check(world.fight == "brain" and admins.size() == 7 and old.size() == 2 and (old[0] as KizaruAdmin).partner == old[1],
		"every Admin at once: the six, Miško, and Zvonko and Mladen as a pair")
	_check(admins.all(func(a: FlagshipAdmin) -> bool: return a.escape_share == 0.0), "in the Brain nobody runs")
	_check(world.allies.size() == 3 and not world.allies.has("dvornik") and world.allies.values().all(func(a: Enemy) -> bool: return world.teams.team_of(a) == 0), "the KUD fight beside the Lastans")
	var turned := world.foes.filter(func(f: Enemy) -> bool: return f is KrpaFoes.KrpaDvornik)
	_check(turned.size() == 1 and world.teams.team_of(turned[0]) == 1 and (turned[0] as Enemy).max_health == int(ArenaRoster.DVORNIK_PLAIN_STATS["max_health"]),
		"Dvornik has turned: he fights for Sevina, as his arena self in the plain coat")
	world.go_through("brain_entry_at")
	world.go_through("brain_stairs_at")
	await _frames(2)
	_check(world.area() == "brain", "the Brain's ways out stay shut while its fight is on")
	var steam := false
	for i in 60 * 7:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP).any(func(n: Node) -> bool: return n is FlagshipAdmin.Ring and (n as FlagshipAdmin.Ring).maker == world):
			steam = true
			break
	_check(steam, "Miško vents steam: white rings over the grates")
	# Sevina's camera strike: a red line, then a spear down it.
	world._camera_left = 0.0
	await _frames(2)
	var shots := get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP).filter(func(n: Node) -> bool: return n is FlagshipWorld.CameraSpear)
	var newest: FlagshipWorld.CameraSpear = shots[-1] if not shots.is_empty() else null
	_check(newest != null and newest.warn > 0.0, "Sevina aims a camera strike through the screen: the red line first")
	await _seconds(FlagshipWorld.CAMERA_WARN + 1.2)
	_check(not is_instance_valid(newest), "then the spear flies down it and is gone")
	# Miško heals the most hurt of his side; a hit while he writes tears the form.
	var misko: FlagshipAdmin = admins.filter(func(a: FlagshipAdmin) -> bool: return a.enemy_id == "admin_misko")[0]
	# Alone with him for a moment: the boarders stand still, and he is whole.
	for body in [world.party_donat, world.party_opto] + world.allies.values():
		body.set_physics_process(false)
	misko.health = misko.max_health
	var hurt: FlagshipAdmin = admins.filter(func(a: FlagshipAdmin) -> bool: return a.enemy_id == "admin_gunner")[0]
	hurt.global_position = world._walkable(misko.global_position + Vector2(30, 0))
	hurt.health = hurt.max_health / 2
	misko._power_cooldown = 0.0
	misko._warn_left = 0.0
	var before := hurt.health
	var heals0 := misko.heals_done
	for i in 60 * 3:
		await get_tree().physics_frame
		if misko.heals_done > heals0:
			break
	_check(misko.heals_done > heals0 and hurt.health > before, "Miško heals a hurt Admin (%d -> %d)" % [before, hurt.health])
	misko._power_cooldown = 0.0
	hurt.health = hurt.max_health / 2
	for i in 60 * 2:
		await get_tree().physics_frame
		if misko._warn_left > 0.0:
			break
	var heals := misko.heals_done
	misko.take_damage(5, misko.global_position + Vector2(0, 10))
	await _seconds(FlagshipAdmin.HEAL_WARN + 0.2)
	_check(misko.heals_done == heals, "a hit while he writes his form stops the heal")
	for body in [world.party_donat, world.party_opto] + world.allies.values():
		body.set_physics_process(true)
	# With Miško down the steam stops.
	misko.take_damage(100000, misko.global_position)
	await _frames(4)
	world._steam_left = 0.0
	await _frames(2)
	_check(world._steam_left == 0.0, "with Miško down the steam stops")
	await _beat_foes(world)
	for i in 60 * 3:
		await get_tree().physics_frame
		if world.has_flag(FlagshipWorld.BRAIN_FLAG):
			break
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.BRAIN_FLAG) and _saved("phoenix_flagship_brain_won"), "every Admin down: the Brain is won and saved")
	_check(ui.scene_playing() and _said() == FlagshipWorld.BRAIN_WON_LINES, "the Brain is wrecked, the guns fall silent, Sevina goes up to the bridge")
	await _end_scenes()
	_check(not world.sevina_figure.visible and world.fight == "" and world.story_status_text().contains("bridge"), "she is gone; the status points to the bridge: %s" % world.story_status_text())
	await _load()
	world = game.world as FlagshipWorld
	await _frames(4)
	_check(world != null and world.area() == "brain" and world.fight == "" and not ui.scene_playing(), "a load after the Brain opens it with no fight")

## The armoury first: up the right ladder, where the KUD wait; the fight starts as the Lastans come in.
func _armoury(world: FlagshipWorld) -> void:
	world.go_through("hangar_ladder_arm_at")
	await _frames(4)
	_check(world.area() == "armoury" and ui.scene_playing() and _said() == FlagshipWorld.ARMOURY_INTRO, "up the right ladder: the armoury, the KUD waiting")
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	_check(world.fight == "armoury" and world.wave == 0 and world.allies.size() == 4 and world.allies.values().all(func(a: Enemy) -> bool: return world.teams.team_of(a) == 0 and world.area(a.global_position) == "armoury"),
		"the armoury's fight starts with the Lastans there: Malko, Štipki, Bojko and Dvornik beside them")
	_check(world.teams.team_of(world.party_donat) == 0 and world.foes.size() == (FlagshipWorld.FIGHTS["armoury"]["waves"][0] as Array).size(), "its first wave against them all")
	world.go_through("arm_door_at")
	world.go_through("arm_hatch_at")
	await _frames(2)
	_check(world.area() == "armoury", "the armoury's ways out stay shut while its fight is on")
	await _beat_foes(world)
	await _frames(6)
	_check(world.wave == 1 and ui.scene_playing() and _said() == FlagshipWorld.ARMOURY_WAVE_LINES[1], "the armoury's Admins come with their scene")
	await _end_scenes()
	var admins := world.foes.filter(func(f: Enemy) -> bool: return is_instance_valid(f) and f is FlagshipAdmin)
	_check(admins.size() == 3 and admins.all(func(a: FlagshipAdmin) -> bool: return a.exit_point.distance_to(world.marker("arm_exit_at")) < 20.0),
		"the Shieldmaiden, the warden and the Fencing Master, with the blast door to run to")
	await _beat_foes(world)
	for i in 60 * 6:
		await get_tree().physics_frame
		if world.has_flag(FlagshipWorld.ARMOURY_FLAG):
			break
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.ARMOURY_FLAG) and _saved("phoenix_flagship_armoury_won"), "with its Admins gone the armoury is won and saved")
	_check(ui.scene_playing() and _said() == FlagshipWorld.ARMOURY_WON_LINES, "the armoury's end plays")
	await _end_scenes()
	_check(world.fight == "" and world.story_status_text().contains("gun deck"), "the status points to the gun deck: %s" % world.story_status_text())
	world.go_through("arm_exit_at")
	await _frames(2)
	_check(world.area() == "armoury" and not ui.scene_playing(), "the blast door to the Brain stays shut until the gun deck is won too")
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
## The bridge: the MC alone against Sevina.
func _bridge(world: FlagshipWorld) -> void:
	world.go_through("brain_stairs_at")
	await _frames(4)
	_check(world.area() == "bridge" and world.area(world.party_donat.global_position) == "brain" and world.area(world.party_opto.global_position) == "brain",
		"up the stairs the MC goes alone; Donat and Opto stay in the Brain")
	_check(ui.scene_playing() and _said() == FlagshipWorld.BRIDGE_INTRO, "Sevina waits on the bridge")
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	var sevina: SevinaBoss = world.foes[0] if not world.foes.is_empty() and world.foes[0] is SevinaBoss else null
	_check(world.fight == "bridge" and sevina != null and world.foes.size() == 1 and world.allies.is_empty() and sevina.screens.size() == 2, "the fight: Sevina alone, with the bridge's two screens to aim through")
	if sevina == null:
		return
	world.go_through("bridge_entry_at")
	await _frames(2)
	_check(world.area() == "bridge", "the bridge's stairs stay shut while she fights")
	# Let her start the duel herself. A scene must freeze both clocks.
	var mc := world.player
	var center := world.marker("bridge_rect_origin") + Vector2(280, 218)
	var full := GameState.max_health
	await _seconds(0.95)
	var block := _fx_of(SevinaBoss.Phalanx) as SevinaBoss.Phalanx
	_check(sevina.phase == 1 and block != null and block.warn > 0 and block.seconds_to(mc.global_position) < INF, "she opens from the dais with a marked lane through the MC")
	world._hold_fight(true)
	var clock := sevina._elapsed
	await _seconds(0.35)
	_check(sevina._elapsed == clock and block != null and block.warn > 0.7, "holding the fight holds both the wind-up and the phalanx")
	world._hold_fight(false)
	await _seconds(0.65)
	_check(GameState.health == full, "no phalanx damage during the warning")
	await _seconds(0.85)
	_check(GameState.health < full and sevina.move == "open", "the ranks hit down their lane and leave her open")
	var hp := sevina.health
	sevina.take_damage(20)
	_check(hp - sevina.health == GameData.armored_damage(30, 6), "an opening pays 50% extra before armor")
	# A close lunge passes through its locked target; sidestepping works.
	sevina.global_position = center
	mc.global_position = center + Vector2(44, 0)
	GameState.restore_health()
	sevina._cast("lunge", mc.global_position)
	await _seconds(0.42)
	_check(GameState.health == full and sevina.global_position == center and sevina.seconds_until_hit(mc) < 0.3, "she coils behind the arrow without hitting")
	await _seconds(0.45)
	_check(GameState.health < full and sevina.global_position.x > mc.global_position.x and sevina.move == "open", "the lunge strikes and carries her past the MC")
	GameState.restore_health()
	sevina._cast("lunge", mc.global_position)
	mc.global_position.y += 24
	await _seconds(0.9)
	_check(GameState.health == full, "a step across the arrow dodges the lunge")
	# Between the specials: two basic attacks, then the next special.
	sevina.global_position = center
	mc.global_position = center + Vector2(34, 0)
	GameState.restore_health()
	sevina._begin("step", 5.0)
	sevina._basics = SevinaBoss.BASICS
	sevina._choose(mc.global_position)
	_check(sevina.move == "thrust" and sevina.seconds_until_hit(mc) < INF, "close by, her basic attack is a spear thrust")
	await _seconds(0.2)
	_check(GameState.health == full, "the thrust gives a short warning")
	await _seconds(0.2)
	var after_thrust := GameState.health
	_check(after_thrust < full, "then it hits")
	await _seconds(0.1)
	sevina._begin("step", 5.0)
	GameState.restore_health()
	mc.global_position = center + Vector2(110, 0)
	sevina._choose(mc.global_position)
	_check(sevina.move == "throw" and sevina._basics == 0, "from further away she throws a spear")
	await _seconds(1.0)
	_check(GameState.health < full and full - GameState.health <= full - after_thrust, "the thrown spear flies and hits, for no more than the thrust")
	_check(not sevina.move in ["thrust", "throw", "open"], "after two basics she goes on to a special: %s" % sevina.move)
	await _seconds(1.6)
	GameState.restore_health()
	sevina._begin("step", 5.0)
	sevina._cast("throw", mc.global_position)
	mc.global_position.y += 24
	await _seconds(0.9)
	_check(GameState.health == full, "a step aside dodges the thrown spear")
	sevina._basics = 0
	for fx in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		fx.queue_free()
	# Vault: the dark eye and outside edge are safe, not the gold band.
	sevina.global_position = center - Vector2(50, 0)
	mc.global_position = center
	sevina._cast("vault", center)
	var landing := sevina._end
	await _seconds(0.52)
	_check(sevina._in_crown(center) and not sevina._in_crown(landing) and not sevina._in_crown(landing + Vector2(70, 0)) and GameState.health == full, "the vault marks a hollow crown before impact")
	_check(sevina._sprite.position.y < sevina._rest.y - 20 and world.tiled_loader.is_walkable_position(landing), "she actually leaves the deck and picks a walkable landing")
	await _seconds(0.55)
	_check(sevina.global_position.is_equal_approx(landing) and GameState.health < full and sevina.move == "open", "the crown hits on landing; she is stuck recovering")
	GameState.restore_health()
	sevina._cast("vault", center)
	mc.global_position = sevina._end + Vector2(0, 14)
	await _seconds(1.05)
	_check(GameState.health == full, "following into the eye avoids the landing")
	# Three quarters: the second screen re-aims, with its own full warning.
	sevina.health = sevina.max_health * 3 / 4
	sevina.global_position = center
	mc.global_position = center + Vector2(88, 0)
	sevina._choose(mc.global_position)
	var shot := _fx_of(FlagshipWorld.CameraSpear) as FlagshipWorld.CameraSpear
	_check(sevina.phase == 2 and shot != null and shot.from == sevina.screens[1] and shot.warn > 0.0, "at three quarters the nearer screen paints a red line")
	await _seconds(0.95)
	var second := _fx_of(FlagshipWorld.CameraSpear) as FlagshipWorld.CameraSpear
	_check(second != null and second != shot and second.from == sevina.screens[0] and second.warn > 1.0 and GameState.health == full, "the far screen marks a second shot before the first launches")
	await _seconds(0.95)
	_check(GameState.health < full, "the first camera spear hits on its red line")
	GameState.restore_health()
	await _seconds(1.15)
	_check(GameState.health < full, "crossfire reaches even from the far screen")
	# The ring locks once. Her follow-up reads where the MC dodged to.
	GameState.restore_health()
	mc.global_position = center + Vector2(48, 0)
	sevina._choose(mc.global_position)
	var ring := _fx_of(SevinaBoss.SpearRing) as SevinaBoss.SpearRing
	await _seconds(0.7)
	_check(ring != null and ring.position == mc.global_position and ring.warn > 0 and GameState.health == full, "gold ring under the MC, no early hit")
	await _seconds(0.2)
	_check(GameState.health < full and sevina.move == "lunge" and sevina._elapsed < SevinaBoss.LUNGE_WARN, "spears rise in the ring, then a new lunge warning at close range")
	mc.global_position = center - Vector2(100, 0)
	await _seconds(0.9)
	GameState.restore_health()
	sevina._follow = "pursue"
	sevina._cast("ring", mc.global_position)
	mc.global_position.y -= 32
	await _seconds(0.9)
	_check(GameState.health == full and sevina.move == "phalanx" and sevina._dir.is_equal_approx(sevina.global_position.direction_to(mc.global_position)), "a long dodge beats the ring and draws a freshly aimed phalanx instead")
	mc.global_position = center + Vector2(0, 60)
	await _seconds(1.95)
	_check(GameState.health == full, "off the marked lane the ranks pass harmlessly")
	# From half health: continuous travel times and three truly safe paths.
	sevina.health = sevina.max_health / 2
	sevina.global_position = center
	mc.global_position = center + Vector2(32, 0)
	sevina._choose(mc.global_position)
	_check(sevina.phase == 3 and sevina.move == "bound" and sevina._end.distance_to(mc.global_position) > 100.0, "at half health she breaks contact to make room for the ripple")
	await _seconds(0.52)
	var field := _fx_of(SevinaBoss.SpearField) as SevinaBoss.SpearField
	_check(sevina.phase == 3 and field != null and field.t < 0 and field.spots.size() > 60, "at half health the deck sparks before the wave")
	if field != null and not field.spots.is_empty():
		var clear := field.gaps.size() == 3
		var continuous: bool = field.times.min() == 0.0 and field.last > 1.0
		for i in field.spots.size():
			var flat := field.spots[i] / Vector2(1, SevinaBoss.FLAT)
			for axis in field.gaps:
				if flat.dot(axis) > 0 and absf(flat.dot(axis.orthogonal())) < SevinaBoss.FIELD_GAP_WIDTH:
					clear = false
			if not is_equal_approx(field.times[i], (flat.length() - field.first_radius) / SevinaBoss.FIELD_SPEED):
				continuous = false
		_check(clear and continuous, "three paths stay clear and exact distance, not discrete rings, sets every firing time")
		mc.global_position = field.global_position + field.spots[field.times.find(field.times.min())]
		await _seconds(SevinaBoss.FIELD_WARN - 0.1)
		_check(GameState.health == full, "even the closest spear gives warning")
		await _seconds(0.2)
		var after := GameState.health
		_check(after < full and field.t < field.last, "the nearest spear hits immediately on release, before the outside ones rise")
		mc.global_position = field.global_position + field.spots[field.times.find(field.last)]
		await _seconds(field.last)
		_check(GameState.health == after, "the wave cannot hit twice even after invulnerability ends")
	_check(sevina.lines_said.size() >= 2 and sevina.lines_said.all(func(t: String) -> bool: return SevinaBoss.LINES.values().any(func(o: Array) -> bool: return o.has(t))),
		"she talks while she fights: %s" % str(sevina.lines_said))
	# A knockout: the fight again, the MC back at the top of the stairs.
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(4)
	await _end_scenes()
	await _frames(2)
	await _end_scenes()
	var again: SevinaBoss = world.foes[0] if not world.foes.is_empty() else null
	_check(world.fight == "bridge" and again != null and again != sevina and again.health == again.max_health and world.player.global_position.distance_to(world.marker("bridge_mc_at")) < 30.0,
		"a knockout starts it again: the MC at the top of the stairs, Sevina whole")
	_check(again.phase == 1 and _fx_of(SevinaBoss.SpearField) == null, "a retry resets her patterns and clears the old wave")
	# One point above the escape threshold she still fights. A phased
	# blow down to the exact threshold cancels even a pending strike.
	again.health = again.escape_health() + 1
	again._cast("camera", mc.global_position)
	_check(not again.has_escaped and _fx_of(FlagshipWorld.CameraSpear) != null, "just above a third she is still fighting")
	Player.land_blow(again, 1, mc.global_position, true)
	await _frames(4)
	_check(again.has_escaped and again.health == again.escape_health() and ui.scene_playing() and _said() == FlagshipWorld.BRIDGE_ESCAPE_LINES, "at a third of her health she runs for the escape pod")
	_check(_fx_of(FlagshipWorld.CameraSpear) == null and again._sprite.texture == again._base_art, "the warning and casting pose clear before the pod run")
	ui._end_scene(Callable())
	for i in 60 * 5:
		await get_tree().physics_frame
		if world.has_flag(FlagshipWorld.BRIDGE_FLAG):
			break
	await _frames(4)
	_check(world.has_flag(FlagshipWorld.BRIDGE_FLAG) and _saved("phoenix_flagship_bridge_won"), "the pod launches; the bridge is won and saved")
	_check(ui.scene_playing() and _said() == FlagshipWorld.BRIDGE_WON_LINES, "the others come up; the flagship is Breecia's")
	ui._end_scene(Callable())
	await _frames(12)
	_check(game.world is PhoenixWorld and _saved("phoenix_flagship_done"), "the boarding is over: saved, and the story goes back to Phoenix")
	_check(ui.scene_playing() and _said() == PhoenixAftermath.HOME_LINES, "the fleet comes home with its prize (tests/phoenix_aftermath_smoke.gd goes on from here)")
	await _load()
	_check(game.world is PhoenixWorld, "a load after the boarding opens Phoenix, not the flagship")

func _fx_of(kind) -> Node:
	var found: Node = null
	for node in get_tree().get_nodes_in_group(FlagshipAdmin.FX_GROUP):
		if is_instance_of(node, kind):
			found = node
	return found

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

func _seconds(t: float) -> void:
	await _frames(int(t * 60.0))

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
