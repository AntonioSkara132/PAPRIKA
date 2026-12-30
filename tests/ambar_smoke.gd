extends Node

## Pajser on Ambar, the fight in the city: the flight from Smokva, Julius on
## the meadow, the market with the Turtles on the player's team, the Turtles'
## split, the cap walk, the east gate, the farm (helped, and left to the
## Turtles), Luster at the palace gate, losing a fight, saving and loading,
## and the party put back as it was after each fight. Then the palace: the
## guards in the entrance hall, Pjeskers in the kitchen and Cena in the
## gallery. The office and the cell have their own test, ambar_clues_smoke.

var game: Node
var world: AmbarWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Ambar tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
			"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.inventory["iron_sword"] = 1
	GameState.equipment["weapon"] = "iron_sword"
	GameState.restore_health()

	game._on_story_travel_requested("ambar")
	for i in 3:
		await get_tree().process_frame
	world = game.world as AmbarWorld
	_check(world != null and GameState.current_planet == "ambar" and world.tiled_loader.map_loaded, "the Lasta flies to Ambar")
	if world == null:
		_finish()
		return
	_check(world.area() == "city" and world.location_title() == "PAJSER · THE CITY", "the party lands outside, in the city")
	_check(is_instance_valid(world.party_donat) and is_instance_valid(world.party_davor) and is_instance_valid(world.party_opto), "Donat, Davor and Opto travel with the player")
	_check(world.party_davor.has_meta("elite_armor"), "Davor wears the Elite Armor")
	_check_davor_leap()

	await _check_julius()
	await _check_market()
	await _check_capwalk()
	await _check_street()
	world.capture_player_position()
	_check(GameState.save_game(), "saving before the east gate")
	var save_before_eastgate := FileAccess.get_file_as_string(GameState.SAVE_PATH)
	await _check_eastgate()
	await _reload("before the farm")
	var save_before_farm := FileAccess.get_file_as_string(GameState.SAVE_PATH)
	await _check_farm_helped()
	FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE).store_string(save_before_farm)
	_check(game._load_saved_game(), "loading the save from before the farm")
	world = game.world as AmbarWorld
	await get_tree().process_frame
	await _check_luster()
	FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE).store_string(save_before_eastgate)
	_check(game._load_saved_game(), "loading the save from before the east gate")
	world = game.world as AmbarWorld
	await get_tree().process_frame
	await _check_eastgate_left()
	_finish()

func _check_julius() -> void:
	await _frames(2)
	var texts := _scene_texts()
	_check(ui.scene_playing() and texts.contains("decided to join me") and texts.contains("you will pay for it"), "Julius meets the Lastans, asks whether they will join him, and says they will pay")
	_check(texts.contains("We've decided. No.") and texts.contains("Lastans"), "the Lastans say no, and Julius names them")
	_check(world.julius.visible, "Julius stands on the meadow")
	_check(not world.has_flag("julius_met"), "the flag waits for the end of the scene")
	await _reload("while Julius talks")
	await _frames(2)
	_check(ui.scene_playing() and _scene_texts().contains("decided to join me"), "after a load Julius's scene plays again")
	ui._end_scene(Callable())
	_check(world.has_flag("julius_met"), "the Lastans have refused Julius")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return not world.julius.visible, 60), "Julius teleports out")
	var staff: StationStaff = world.turtle_staff["pumpoo"]
	_check(staff.visible and staff.global_position.distance_to(world.marker("lasta_landing")) < 140.0, "the Turtles wait by the Lasta")

func _check_market() -> void:
	world.move_player(world.marker("market_center") + Vector2(0, 40))
	await _frames(3)
	_check(world.fight == "market" and ui.scene_playing(), "walking into the market starts its fight")
	_check(world.turtles.size() == 5 and world.foes.size() == 4, "five Turtles against the first wave of four")
	_check(world.turtles.all(func(turtle: SnowTurtle) -> bool: return world.teams.team_of(turtle) == 0), "the Turtles are on the player's team")
	_check(world.foes.all(func(foe: Enemy) -> bool: return world.teams.team_of(foe) == 1), "the hackers are on the other team")
	_check(world.teams.team_of(world.player) == 0 and world.teams.team_of(world.party_davor) == 0, "the Lastans are on team 0")
	_check(not (world.turtle_staff["pumpoo"] as StationStaff).visible, "the standing Turtles are replaced by the fighting ones")
	ui._end_scene(Callable())
	var turtle_health := _health_of(world.turtles)
	var first_wave := world.foes.duplicate()
	var first_health := first_wave.map(func(foe: Enemy) -> int: return foe.health)
	await _frames(240)
	# The wave can fall and the next one come in before the frames are up.
	var hurt := range(first_wave.size()).any(func(i: int) -> bool: return not is_instance_valid(first_wave[i]) or first_wave[i].health < first_health[i])
	_check(hurt, "the hackers take damage")
	_check(_health_of(world.turtles) < turtle_health or world.turtles.any(func(turtle: SnowTurtle) -> bool: return turtle.sitting), "the hackers attack the Turtles")
	# Between physics frames the player's sword picks hackers, never a Turtle.
	await get_tree().process_frame
	var turtle: SnowTurtle = world.turtles[0]
	world.player.global_position = turtle.global_position + Vector2(-14, 0)
	world.player.facing = Vector2.RIGHT
	var picked := world.player._nearest_damageable(40.0)
	_check(not picked is SnowTurtle, "the player's sword does not pick a Turtle")
	var shot := world.player._fire_arrow(200.0)
	await get_tree().process_frame
	_check(world.teams.team_of(shot) == 0 and (shot.collision_mask & ArenaTeams.TEAM_LAYERS[0]) == 0, "the player's arrow is on team 0 and does not hit the Turtles")
	for wave_index in 3:
		await _beat_foes()
		if wave_index < 2:
			_check(await _until(func() -> bool: return world.wave == wave_index + 1, 30), "wave %d comes after wave %d" % [wave_index + 2, wave_index + 1])
			ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.has_flag("market_won"), 30), "the market is won after three waves")
	_check(_scene_texts().contains("Turtles go south"), "the Turtles split off to the farms")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.fight == "" and world.turtles.is_empty() and world.teams.fighters.is_empty(), "the fight is over and the teams are cleared")
	_check((world.turtle_staff["pumpoo"] as StationStaff).global_position.distance_to(world.marker("turtle_1")) < 60.0, "the Turtles stand at the farm")
	_party_restored("the market")
	_check_pair_away("after the market")

## Donat and Davor hold the east gate on their own, and the player cannot take them over.
func _check_pair_away(label: String) -> void:
	var gate := world.marker("eastgate_fight")
	_check(world.pair_away() and world._away.size() == 2, "%s Donat and Davor go to the east gate" % label)
	_check(world.party_donat.global_position.distance_to(gate) < 90.0 and world.party_opto.global_position.distance_to(gate) < 90.0 and world.party_donat.order == "hold", "%s they stand at the gate" % label)
	_check(not world.party.select(1) and not world.party.select(3) and world.party.controlled == 0, "%s keys 2 and 4 do not take them over" % label)
	_check(not world.party_donat.is_in_group("party_target") and not world.party_opto.is_in_group("party_target"), "%s hackers elsewhere do not go for them" % label)
	_check(world.party_davor in world._with_mc() and world._with_mc().size() == 1, "%s Davor stays with the MC" % label)

func _check_capwalk() -> void:
	world._on_spot("capwalk_west")
	await _frames(3)
	_check(world.area() == "capwalk" and world.fight == "capwalk", "climbing to the cap walk starts its fight")
	_check(world.foes.size() == 4 and world.foes.all(func(foe: Enemy) -> bool: return foe.enemy_id == "hacker_trooper"), "four Jumpsuit hackers on the cap walk")
	_check(world.teams.entry_of(world.party_donat).is_empty() and not world.teams.entry_of(world.party_davor).is_empty(), "on the cap walk Davor fights with the MC, and Donat stays at the gate")
	ui._end_scene(Callable())
	world._on_spot("capwalk_west_end")
	_check(world.area() == "capwalk", "nobody leaves the cap walk during its fight")
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("capwalk_won"), 30), "the cap walk is won")
	ui._end_scene(Callable())
	world._on_spot("capwalk_east_end")
	await _frames(2)
	_check(world.area() == "city" and world.fight == "", "down the stairs to the square")
	_party_restored("the cap walk")
	_check_pair_away("after the cap walk")

## A small group of hackers between the houses, after the market.
func _check_street() -> void:
	world.move_player(world._walkable(world.marker("street_hackers_1") + Vector2(0, 40)))
	await _frames(3)
	_check(world.fight == "street_1" and world.foes.size() == 3, "hackers wait in the street between the market and the inn")
	ui._end_scene(Callable())
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("street_1_won"), 30), "the street group is beaten")
	ui._end_scene(Callable())
	await _frames(2)
	_party_restored("the street hackers")
	for id in ["street_2", "street_3", "street_4"]:
		var spot: Vector2 = world.marker("street_hackers_" + id.trim_prefix("street_"))
		_check(world.tiled_loader.is_walkable_position(world._walkable(spot)) and spot.distance_to(world.marker("eastgate_fight")) > 110.0, "%s stands on open ground away from the east gate" % id)

func _check_eastgate() -> void:
	world.move_player(world.marker("eastgate_fight"))
	await _frames(3)
	_check(world.fight == "" and _scene_texts().contains("just passing"), "at the east gate Donat asks first")
	_choose("On to the tower")
	await _frames(3)
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.fight == "" and world._gate_passed, "walking on past them starts no fight")
	world.move_player(world.marker("square_center"))
	await _frames(3)
	_check(not world._gate_passed, "once away from the gate, Donat asks again next time")
	world.move_player(world.marker("eastgate_fight"))
	await _frames(3)
	_choose("Fight beside them")
	await _frames(3)
	_check(world.fight == "eastgate" and _scene_texts().contains("little Lasta crew"), "Puffa and Ruff at the east gate")
	var ids := world.foes.map(func(foe: Enemy) -> String: return foe.enemy_id)
	_check(ids.has("parrot_puffa") and ids.has("parrot_ruff") and ids.count("hacker_trooper") == 3 and world.turtles.is_empty(), "the Parrots and three Jumpsuit hackers against the Lastans")
	_check(world._away.is_empty() and not world.teams.entry_of(world.party_donat).is_empty() and not world.teams.entry_of(world.party_opto).is_empty(), "Donat and Opto fight there with the MC and Davor")
	ui._end_scene(Callable())
	# Losing starts the fight again.
	GameState.health = 0
	GameState.health_changed.emit(0, GameState.max_health)
	await _frames(2)
	_check(world.fight == "eastgate" and _scene_texts().contains("knocks you flat"), "knocked out, the fight stops")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.fight == "eastgate" and GameState.health == GameState.max_health and world.foes.size() == 5, "and starts again with everyone on their feet")
	ui._end_scene(Callable())
	await _check_parrot_glitches()
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("eastgate_won"), 60), "the east gate is won")
	ui._end_scene(Callable())
	await _frames(2)
	_party_restored("the east gate")
	_check(not world.pair_away() and world.party_donat.order == "follow" and world.party.select(1) and world.party.select(0), "after the east gate Donat and Opto follow the MC again")

func _check_farm_helped() -> void:
	world.move_player(world.marker("farm_south_fight"))
	await _frames(3)
	_check(world.fight == "farm" and world.turtles.size() == 5 and world.foes.size() == 4, "at the farm the Turtles and the Lastans fight the four Kiwis")
	_check(world.foes.all(func(foe: Enemy) -> bool: return foe is SkampKiwi), "the Kiwis")
	ui._end_scene(Callable())
	await _frames(120)
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("farm_won") and world.has_flag("farm_helped"), 120), "the farm is won, with the Lastans' help")
	ui._end_scene(Callable())
	await _frames(2)
	_party_restored("the farm")

func _check_luster() -> void:
	_check(world.has_flag("eastgate_won") and not world.has_flag("farm_won"), "the save from before the farm is loaded")
	world.move_player(world.marker("palace_gate_outside"))
	await _frames(3)
	_check(world.fight == "" and _scene_texts().contains("watch tower"), "the palace gate waits until Luster is down")
	ui._end_scene(Callable())
	await _frames(2)
	world.move_player(world.marker("tower_down_at"))
	await _frames(3)
	_check(world.fight == "luster" and world.foes.size() == 1 and world.foes[0].enemy_id == "parrot_luster", "Luster waits on the watch tower")
	var luster := world.foes[0] as SmokvaBrawler
	_check(luster.glitch_rings == AmbarWorld.LUSTER_GLITCH_RINGS, "with the glitch that copies his rings")
	_check(luster.perched and luster.global_position.distance_to(world.marker("luster_tower_seen")) < 2.0, "up on the tower top")
	_check(world.party_davor.visible and not world.teams.entry_of(world.party_davor).is_empty() and world.party_davor.bow_range > 0.0, "Davor fights beside the MC, with a bow")
	ui._end_scene(Callable())
	await _frames(200)
	_check(luster.global_position.distance_to(world.marker("luster_tower_seen")) < 2.0, "he stays on the tower top")
	_check(world.actors_root.get_children().any(func(node: Node) -> bool: return node is SpiralBolt), "Luster fires his bolts")
	# Davor's arrows would hit him too; he waits while the rings are counted.
	world.party_davor.set_physics_process(false)
	# An arrow he loosed just before can still be in the air; let it land first.
	await _until(func() -> bool: return not world.actors_root.get_children().any(func(node: Node) -> bool: return node is Projectile and not node is SpiralBolt and (node as Projectile).from_player), 90)
	var luster_health := luster.health
	var pink_seen := {}
	_check(await _until(func() -> bool:
		for node in world.actors_root.get_children():
			if node is SpiralBolt and (node as SpiralBolt).modulate.is_equal_approx(Color(1.0, 0.6, 0.95)):
				pink_seen[node.get_instance_id()] = true
		return pink_seen.size() >= SmokvaBrawler.BOLT_COUNT * AmbarWorld.LUSTER_GLITCH_RINGS, 600), "four pink copies of his ring follow, one after another (%d pink bolts)" % pink_seen.size())
	_check(is_instance_valid(luster) and luster.health == luster_health, "his copied rings do not hurt him (%d of %d)" % [luster.health if is_instance_valid(luster) else -1, luster_health])
	world.party_davor.set_physics_process(true)
	# An arrow shot up at him from the street flies over the tower walls.
	GameState.restore_health()
	world.player.global_position = world._walkable(world.marker("tower_street_3"))
	world.player.facing = (luster.global_position + Vector2(0, -10) - world.player.global_position).normalized()
	var before := luster.health
	world.player._fire_arrow(220.0)
	_check(await _until(func() -> bool: return not is_instance_valid(luster) or luster.health < before, 120), "an arrow shot up from the street hits him (%d to %d)" % [before, luster.health if is_instance_valid(luster) else -1])
	# The bouncy cap throws the party up to him, and down the ladder he climbs back up.
	world._on_spot("tower_bounce")
	await _frames(3)
	_check(world.area() == "tower_top" and not luster.perched and luster.global_position.distance_to(world.marker("luster_tower_spot")) < 40.0, "the bouncy cap throws you onto the roof, and he fights you there")
	world._on_spot("tower_top_down")
	await _frames(3)
	_check(world.area() == "city" and luster.perched, "down the ladder, he is back on the tower top")
	# Hackers come running as his health drops.
	luster.health = int(luster.max_health * 0.6)
	await _frames(3)
	_check(world.foes.size() == 3 and world.teams.standing_count(1) == 3, "at two thirds of his health two hackers come running")
	luster.health = int(luster.max_health * 0.3)
	await _frames(3)
	_check(world.foes.size() == 5, "and at a third two more")
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("luster_won"), 60), "Luster and his helpers are beaten")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.party_davor.bow_range == 0.0, "Davor puts the bow away")
	_party_restored("Luster")
	world.move_player(world.marker("palace_gate_outside"))
	await _frames(3)
	_check(_scene_texts().contains("Farm's ours") and world.has_flag("farm_won") and not world.has_flag("farm_helped"), "left alone, the Turtles win the farm, and Pumpoo says so at the palace gate")
	ui._end_scene(Callable())
	await _frames(2)
	await _check_yard()
	await _check_palace_hall()
	await _check_kitchen()
	await _check_gallery()
	await _check_ballroom()

## Davor in the air takes no hits, and hops away from a blow wound up at him.
func _check_davor_leap() -> void:
	var davor := world.party_davor
	var start := davor.global_position
	var health_before := davor.health
	davor._hop(Vector2.RIGHT, 12.0)
	davor.take_damage(50)
	_check(davor.leaping() and davor.health == health_before, "Davor takes no hit while he jumps")
	davor.place(start)
	var foe := world._make_foe("hacker", start + Vector2(20, 0))
	world.actors_root.add_child(foe)
	foe.set_physics_process(false)
	foe.state = Enemy.State.TELEGRAPH
	foe._attack_target = davor
	davor.dodge_chance = 1.0
	davor._dodge_cooldown = 0.0
	_check(davor._dodge() and davor.leaping() and davor._leap_to.x < start.x, "he jumps away from a blow wound up at him")
	_check(not davor._dodge(), "but not again straight away")
	davor.place(start)
	davor.dodge_chance = RaidSoldier.DODGE_CHANCE
	davor._dodge_cooldown = 0.0
	foe.queue_free()

## The Fire Ring hacker in the palace-gate yard, against the MC alone.
func _check_yard() -> void:
	_check(world.fight == "yard" and world.foes.size() == 1 and world.foes[0] is FireRingHacker, "the Fire Ring hacker waits in the palace yard")
	var fire := world.foes[0] as FireRingHacker
	_check(fire.max_health == 520 and int(fire.definition["damage"]) == 24 and int(fire.definition["armor"]) == 3 and int(fire.definition["level"]) == 12, "level 12, 520 health, 24 damage, 3 armour")
	_check(not world.party_donat.visible and not world.party_davor.visible and not world.party_opto.visible, "the MC fights him alone")
	_check(world.player.global_position.distance_to(world.marker("palace_gate_inside")) < 30.0, "inside the gate")
	ui._end_scene(Callable())
	await _frames(10)
	_check(fire.fireball_positions().size() == FireRingHacker.RING_COUNT and is_equal_approx(fire.ring_radius(), FireRingHacker.RING_RADIUS), "three fireballs circle him at 40 px")
	# A fireball burns whoever it touches.
	fire.set_physics_process(false)
	GameState.restore_health()
	var before := GameState.health
	world.player.global_position = fire.fireball_positions()[0] + Vector2(0, 6)
	world.player._invulnerability = 0.0
	fire._burn()
	_check(GameState.health < before, "touching a fireball burns (%d to %d)" % [before, GameState.health])
	fire.set_physics_process(true)
	world.player.global_position = world._walkable(fire.global_position + Vector2(0, 160))
	GameState.restore_health()
	_check(await _until(func() -> bool: return fire.warning(), 400), "the ground glows red before the ring swells")
	_check(await _until(func() -> bool: return fire.ring_radius() >= FireRingHacker.SWELL_RADIUS - 0.5, 120), "then the ring swells out to 90 px")
	_check(await _until(func() -> bool: return is_equal_approx(fire.ring_radius(), FireRingHacker.RING_RADIUS), 200), "and pulls back in")
	fire.health = fire.max_health / 2
	await _frames(2)
	_check(fire.fireball_positions().size() == FireRingHacker.RING_COUNT + FireRingHacker.OUTER_COUNT, "below half health a second ring of five turns the other way")
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("yard_won"), 60), "the Fire Ring hacker is beaten")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.party_donat.visible and world.party_davor.visible and world.party_opto.visible, "the others come through the gate")
	_party_restored("the yard")
	await _reload("after the yard")
	_check(world.fight == "" and world.has_flag("yard_won"), "a load after the yard stays quiet")

## Davor stays at the palace door, and the guards in the entrance hall.
func _check_palace_hall() -> void:
	world._on_spot("palace_door")
	await _frames(2)
	_check(_scene_texts().contains("Someone keeps this door"), "at the palace door Davor says he stays outside")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("palace_entered") and world.area() == "palace_hall", "the others go into the entrance hall")
	_check(world._away.has(world.party_davor) and world.party_davor.global_position.distance_to(world.marker("palace_door_at")) < 40.0, "Davor keeps the door outside")
	_check(world.fight == "hall" and world.foes.size() == 5 and world.foes.all(func(foe: Enemy) -> bool: return foe.enemy_id.begins_with("palace_")), "five palace guards wait in the hall")
	var kinds := world.turtles.map(func(turtle: SnowTurtle) -> String: return turtle.kind())
	_check(kinds.size() == 3 and kinds.has("pumpoo") and kinds.has("sandro") and kinds.has("fidger"), "Pumpoo, Sandro and Fidger fight with them")
	_check(world.turtle_staff["carrotnose"].visible and world.turtle_staff["shelly"].visible, "Mr. CarrotNose and Shelly stay outside with Davor")
	_check(world.teams.entry_of(world.party_davor).is_empty() and not world.teams.entry_of(world.party_donat).is_empty() and not world.teams.entry_of(world.party_opto).is_empty(), "Donat and Opto fight; Davor does not")
	ui._end_scene(Callable())
	await _beat_foes()
	_check(await _until(func() -> bool: return world.wave == 1 and world.foes.size() == 6, 60), "a second wave comes down the stairs")
	ui._end_scene(Callable())
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("hall_won"), 60), "the hall is won")
	_check(_scene_texts().contains("We take the gallery"), "the Turtles take the gallery")
	ui._end_scene(Callable())
	await _frames(2)
	_party_restored("the hall")
	_check(not world.turtle_staff["pumpoo"].visible and not world.turtle_staff["sandro"].visible, "Pumpoo, Sandro and Fidger have gone")
	world._on_spot("turtles_split_exit")
	await _frames(2)
	_check(world.area() == "palace_hall" and _scene_texts().contains("We take the kitchen"), "the Lastans take the kitchen first")
	ui._end_scene(Callable())

## The cook who is Colonel Pjeskers, his traps, his pan and his dishes.
func _check_kitchen() -> void:
	world._on_spot("kitchen_stairs_top")
	await _frames(3)
	_check(world.area() == "palace_kitchen" and world.location_title() == "PAJSER · THE PALACE · BASEMENT KITCHEN", "down the stairs to the kitchen")
	_check(_scene_texts().contains("potatoes") and world.cook.visible and world.fight == "", "a cook at the stoves pretends, and does not fight")
	ui._end_scene(Callable())
	await _frames(2)
	world.move_player(world._walkable(world.cook.global_position + Vector2(20, 10)))
	await _frames(3)
	_check(_scene_texts().contains("barley"), "walking up to him, he offers soup")
	_choose("Take a bowl")
	await _frames(2)
	_check(_scene_texts().contains("sleeping draught"), "Donat smells the sleeping draught")
	ui._end_scene(Callable())
	await _frames(3)
	var pj := world._sokol() as PjeskersBoss
	_check(world.fight == "kitchen" and pj != null and not world.cook.visible and _scene_texts().contains("Colonel Pjeskers"), "the cook is Colonel Pjeskers")
	if pj == null:
		return
	_check(pj.max_health == 700 and int(pj.definition["damage"]) == 24 and int(pj.definition["armor"]) == 5 and int(pj.definition["level"]) == 13 and int(pj.definition["dish_heal"]) == 40, "level 13, 700 health, 24 damage, 5 armour, dishes heal 40")
	var traps := get_tree().get_nodes_in_group("kitchen_trap")
	var trap_kinds := traps.map(func(trap: KitchenTrap) -> String: return trap.kind)
	_check(traps.size() == 8 and trap_kinds.count("stove") == 2 and trap_kinds.count("tile") == 3 and trap_kinds.count("grease") == 2 and trap_kinds.has("rack"), "eight traps: two stoves, three loose tiles, two grease puddles and the pot rack")
	_check(world.foes.size() == 6, "five of his men stand between the stairs and his corner")
	ui._end_scene(Callable())
	await _frames(2)
	# He runs to the far corner and waits there; the party stays at the stairs.
	for node: Node in world.foes + world._with_mc():
		if node != pj:
			node.set_physics_process(false)
	var corner := world._walkable(world.marker("pjeskers_corner"))
	_check(pj.holding() and await _until(func() -> bool: return pj.global_position.distance_to(corner) <= PjeskersBoss.STOVE_REACH, 600), "he runs to the far corner of the kitchen")
	await _frames(30)
	_check(pj.holding() and pj.global_position.distance_to(corner) <= PjeskersBoss.STOVE_REACH, "and waits there")
	world.player.global_position = world._walkable(corner + Vector2(60, 0))
	await _frames(3)
	_check(not pj.holding(), "until someone comes close")
	world.player.global_position = world._walkable(world.marker("kitchen_arrive_at"))
	# Everyone but the traps waits while they are tried.
	for node: Node in world.foes + world._with_mc():
		node.set_physics_process(false)
	var tile: KitchenTrap = traps[trap_kinds.find("tile")]
	GameState.restore_health()
	var before := GameState.health
	world.player.global_position = tile.global_position
	_check(await _until(func() -> bool: return tile.phase == "warn", 10), "a loose tile rattles when you step on it")
	_check(await _until(func() -> bool: return GameState.health < before, 90), "then spikes come up through it (%d to %d)" % [before, GameState.health])
	world.player.global_position = world._walkable(world.marker("kitchen_arrive_at"))
	for kind: String in ["stove", "rack", "grease"]:
		var trap: KitchenTrap = traps[trap_kinds.find(kind)]
		_check(await _until(func() -> bool: return trap.phase == "warn", 700), "the %s warns first" % kind)
		_check(await _until(func() -> bool: return trap.phase == "fire", 90), "then the %s goes off" % kind)
		GameState.restore_health()
		before = GameState.health
		world.player.global_position = trap.zone.get_center() if kind != "grease" else trap.global_position
		if kind == "rack":
			world.player.global_position = world._walkable(trap.zone.get_center() + Vector2(0, 30))
		var hurt := await _until(func() -> bool: return GameState.health < before or trap.phase != "fire", 200)
		_check(hurt and GameState.health < before, "the %s hurts whoever stands in it (%d to %d)" % [kind, before, GameState.health])
		world.player.global_position = world._walkable(world.marker("kitchen_arrive_at"))
	for trap in traps:
		trap.set_physics_process(false)
	# His pan leaves you dizzy.
	pj._daze(world.player)
	_check(PjeskersBoss.dizzy(world.player) and world.movement_factor(world.player.global_position, world.player) < 0.5, "his pan leaves you dizzy and slow")
	# He bats an arrow back.
	pj.set_physics_process(true)
	# In the open lane between the tables, so the arrow hits no furniture.
	pj.global_position = world._walkable(Vector2(440, 2805))
	world.player.global_position = world._walkable(Vector2(380, 2805))
	world.player.facing = (pj.global_position + Vector2(0, -10) - world.player.global_position).normalized()
	world.player._fire_arrow(220.0)
	_check(await _until(func() -> bool: return world.actors_root.get_children().any(func(node: Node) -> bool: return node is Projectile and node.has_meta("batted") and world.teams.team_of(node) == 1), 60), "he bats an arrow straight back")
	# He cooks for a hurt ally, and a plate heals it.
	world.player.global_position = world._walkable(world.marker("kitchen_arrive_at"))
	var ally: Enemy = null
	for foe in world.foes:
		if foe != pj and is_instance_valid(foe):
			ally = foe
			break
	ally.global_position = world._walkable(world.marker("pjeskers_dish_2") + Vector2(0, 40))
	for companion in world._with_mc():
		companion.global_position = world._walkable(world.marker("kitchen_arrive_at") + Vector2(-20, 10))
	ally.health = ally.max_health / 2
	var ally_before := ally.health
	pj._cook_left = 0.0
	_check(await _until(func() -> bool: return pj.cooking(), 300), "with an ally hurt, he goes back to the stove to cook")
	_check(await _until(func() -> bool: return ally.health > ally_before, 300), "and a plate heals the ally (%d to %d)" % [ally_before, ally.health])
	ally.health = ally.max_health / 2
	pj._cook_left = 0.0
	_check(await _until(func() -> bool: return pj.cooking(), 300), "he cooks again")
	pj.take_damage(40)
	_check(not pj.cooking() and pj.angry(), "a hit at the stove spoils the dish and makes him angry")
	# At a third of his health he runs.
	for node: Node in world.foes + world._with_mc():
		if is_instance_valid(node):
			node.set_physics_process(true)
	pj.take_damage(100000)
	_check(pj.has_escaped and pj.health == pj.escape_health(), "at a third of his health he stops fighting")
	_check(await _until(func() -> bool: return world.has_flag("pjeskers_won"), 60) and _scene_texts().contains("service stairs"), "and runs up the service stairs")
	ui._end_scene(Callable())
	await _frames(2)
	_party_restored("the kitchen")
	_check(get_tree().get_nodes_in_group("kitchen_trap").is_empty() or get_tree().get_nodes_in_group("kitchen_trap").all(func(node: Node) -> bool: return node.is_queued_for_deletion()), "the traps go quiet")
	await _reload("after the kitchen")
	_check(world.fight == "" and world.has_flag("pjeskers_won") and not world.cook.visible, "a load after the kitchen stays quiet")

## Sandro and Fidger dead in the gallery, Pumpoo's warning, and Cena.
func _check_gallery() -> void:
	world.move_player(world._walkable(world.marker("kitchen_stairs_top_at")))
	await _frames(2)
	world._on_spot("turtles_split_exit")
	await _frames(3)
	_check(world.area() == "palace_gallery", "through the side door into the gallery")
	_check(_scene_texts().contains("Sandro and Fidger") and _scene_texts().contains("Watch the floor"), "Sandro and Fidger lie dead, and Pumpoo warns about the one nobody saw")
	_check(world._dead_turtles.size() == 2 and (world._dead_turtles["sandro"] as Node2D).visible, "their bodies lie on the floor")
	ui._end_scene(Callable())
	await _frames(3)
	var cena := world._sokol() as CenaBoss
	_check(world.fight == "cena" and cena != null and world.turtles.size() == 1 and world.turtles[0].kind() == "pumpoo", "Cena against the Lastans and Pumpoo")
	if cena == null:
		return
	_check(cena.max_health == 380 and int(cena.definition["damage"]) == 50 and is_equal_approx(float(cena.definition["attack_cooldown"]), 2.0) and int(cena.definition["armor"]) == 2 and int(cena.definition["level"]) == 13, "level 13, 380 health, 50 damage every 2 s, 2 armour")
	ui._end_scene(Callable())
	await _frames(4)
	_check(cena.modulate.a < 0.4 and cena.is_in_group("unseen") and world.nearest_hostile(cena.global_position, 60.0) == null, "he cannot be seen, and the party cannot pick him")
	var pumpoo := world.turtles[0] as SnowTurtle
	_check(pumpoo.floor_spray_every == AmbarWorld.CENA_SPRAY_SECONDS and await _until(func() -> bool: return not get_tree().get_nodes_in_group("turtle_ice").is_empty(), 200), "Pumpoo sprays ice on the floor")
	# On dry floor he leaves nothing; after ice, wet prints.
	for ice in get_tree().get_nodes_in_group("turtle_ice"):
		ice.free()
	for print_node in get_tree().get_nodes_in_group("cena_print"):
		print_node.free()
	pumpoo.floor_spray_every = 0.0
	cena._wet_steps = 0
	await _frames(90)
	_check(cena.modulate.a == 0.0 or cena.state == Enemy.State.TELEGRAPH, "unseen, nothing of him shows")
	_check(get_tree().get_nodes_in_group("cena_print").is_empty(), "he leaves no prints on the dry floor")
	# A swing where he stands still lands, and the hit shows where he is.
	if cena.is_in_group("unseen") and not cena.is_in_group("damageable"):
		var from := cena.global_position + Vector2(-14, 0)
		var found := Player.nearest_damageable(get_tree(), from, Vector2.RIGHT, 24.0)
		_check(found == cena, "a swing at where the unseen Cena stands finds him")
		var fx_before := get_tree().get_nodes_in_group(SmokvaBrawler.FX_GROUP).size()
		var hp_before := cena.health
		cena.take_damage(10, from)
		_check(cena.health < hp_before and cena.seen() and get_tree().get_nodes_in_group(SmokvaBrawler.FX_GROUP).size() > fx_before, "the hit lands, shows him, and marks the spot")
		cena.health = hp_before
		cena._seen_left = 0.0
	var ice := SnowTurtle.IcePatch.new()
	ice.position = cena.global_position
	world.actors_root.add_child(ice)
	_check(await _until(func() -> bool: return not get_tree().get_nodes_in_group("cena_print").is_empty(), 300), "after walking over ice his wet footprints show")
	_check(cena.tracked() and world.nearest_hostile(cena.global_position, 60.0) == cena, "while his prints are fresh the party can go for him")
	cena._wet_steps = 0
	cena._track_left = 0.0
	_check(not cena.tracked() and (cena.seen() or world.nearest_hostile(cena.global_position, 60.0) != cena), "once they fade he is lost again")
	# B: Pumpoo sprays ice the way the player's body faces.
	pumpoo.power_state = SnowTurtle.Power.NONE
	pumpoo._power_cooldown = 0.0
	pumpoo.refilling = false
	pumpoo.tank = SnowTurtle.TANK_JETS
	world.player.facing = Vector2.LEFT
	for pressed in [true, false]:
		var b_key := InputEventKey.new()
		b_key.physical_keycode = KEY_B
		b_key.keycode = KEY_B
		b_key.pressed = pressed
		Input.parse_input_event(b_key)
		await _frames(1)
	_check(pumpoo.power_state != SnowTurtle.Power.NONE and pumpoo._jet_direction.is_equal_approx(Vector2.LEFT), "B: Pumpoo sprays ice the way the player faces")
	_check(await _until(func() -> bool: return pumpoo.tank == SnowTurtle.TANK_JETS - 1, 120), "and it uses a jet from his tank")
	pumpoo._power_cooldown = 5.0
	_check(not world.order_ice() or pumpoo.order_jet(Vector2.LEFT) != "", "not again until he is ready")
	pumpoo.floor_spray_every = AmbarWorld.CENA_SPRAY_SECONDS
	# He hits once, through armor, and runs.
	for node: Node in world._with_mc() + world.turtles:
		node.set_physics_process(false)
	world.player.global_position = world._walkable(cena.global_position + Vector2(30, 0))
	GameState.restore_health()
	var before := GameState.health
	cena.focus_target = world.player
	_check(await _until(func() -> bool: return GameState.health < before, 400), "he strikes the player")
	var expected := roundi(int(cena.definition["damage"]) * world.player.damage_scale)
	_check(before - GameState.health == expected, "his blow goes through armor (%d taken, %d expected)" % [before - GameState.health, expected])
	_check(cena.running(), "then he runs")
	cena.take_damage(20)
	_check(cena.seen() and not cena.is_in_group("unseen"), "a hit shows him")
	for node: Node in world._with_mc() + world.turtles:
		if is_instance_valid(node):
			node.set_physics_process(true)
	cena.take_damage(100000)
	_check(cena.has_escaped and await _until(func() -> bool: return world.has_flag("cena_won"), 60), "at a third of his health he gets away")
	_check(_scene_texts().contains("Nobody hits me"), "out through the side door")
	_check(_scene_texts().contains("green door"), "Opto points at the green door to the office")
	ui._end_scene(Callable())
	await _frames(2)
	_party_restored("the gallery")
	await _reload("after the gallery")
	_check(world.fight == "" and world.has_flag("cena_won") and world.turtle_staff["pumpoo"].visible, "a load after the gallery stays quiet, with Pumpoo by the bodies")

## The ballroom meeting, Nikola's charge through the wall, and the player in
## Donat's body with the MC gone.
func _check_ballroom() -> void:
	world.move_player(world._walkable(world.marker("gallery_ballroom_door_at")))
	await _frames(2)
	world._on_spot("gallery_ballroom_door")
	await _frames(3)
	_check(world.area() == "palace_ballroom" and world.location_title().contains("BALLROOM"), "up the side stairs into the ballroom")
	var texts := _scene_texts()
	_check(texts.contains("valuable asset") and texts.contains("Roko") and texts.contains("end of your schemes") and texts.contains("replace me"), "Julius, Flasta and Pumpoo have their say")
	_check(world.julius.visible and world.julius.global_position.distance_to(world.marker("julius_ballroom")) < 16.0, "Julius stands on the stage")
	_check(world._ballroom_cast.size() == 4 and (world._ballroom_cast["Nikola"] as Node2D).visible and (world._ballroom_cast["Flasta"] as Node2D).visible, "Flasta, Pjeskers, Cena and Nikola are there")
	var flasta_line := false
	for line: Dictionary in ui._scene_lines:
		if String(line["text"]).contains("Roko") and line["speaker"] == "Flasta" and line["focus"] == world._ballroom_cast["Flasta"]:
			flasta_line = true
	_check(flasta_line, "Flasta says the Roko line")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world._wall_hole != null and world._wall_hole.visible, 120), "Nikola carries the MC into the wall, and it breaks")
	_check(await _until(func() -> bool: return _scene_texts().contains("Straight through the wall"), 120), "and both are gone through the hole")
	_check(world.has_flag("ballroom_met") and not (world._ballroom_cast["Nikola"] as Node2D).visible and (world._ballroom_cast["Flasta"] as Node2D).visible, "Nikola is gone; the other Sokoli stay")
	_check(world.controlled_actor() == world.party_opto and not world.player.visible and world.area(world.player.global_position) == "city", "the player is in Opto's body, and the MC is out in the city")
	_check(not world.party.select(0) and world.controlled_actor() == world.party_opto, "the MC's body cannot be chosen")
	_check(world.area() == "palace_ballroom", "the camera stays in the ballroom")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return not world.julius.visible, 90), "Julius leaves")
	await _check_ballroom_fight()
	await _check_nikola_caps()
	await _check_nikola_market()
	await _reload("after the market")
	_check(world._wall_hole != null and world._wall_hole.visible, "after a load the hole in the ballroom wall stays")
	_check(world.fight == "" and world.has_flag("nikola_half") and not (world._ballroom_cast["Flasta"] as Node2D).visible, "a load after the market stays quiet, the Sokoli beaten")
	_check(not world.party_davor.visible and not world.party.playable(world.party_davor), "after a load Davor is still gone")
	_check(world.controlled_actor() == world.player and world.player.visible and world.area() == "city", "and the player is in the MC's body in the city")

## In the market: Davor comes, and the MC and Davor fight Nikola to half.
func _check_nikola_market() -> void:
	_check(await _until(func() -> bool: return _scene_texts().contains("someone your size"), 60), "Davor comes into the market: try to fight someone your size")
	_check(world.party_davor.global_position.distance_to(world.marker("market_center")) < 160.0 and world.party.playable(world.party_davor), "Davor is in the market, and can be played")
	_check(not world.party.playable(world.party_donat), "Donat and Opto are still in the palace")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.fight == "nikola_market", 30), "the market fight starts")
	ui._end_scene(Callable())
	await _frames(3)
	var nikola := world._nikola()
	_check(nikola != null and not world.teams.entry_of(world.party_davor).is_empty(), "Nikola against the MC and Davor")
	if nikola == null:
		return
	_check(await _until(func() -> bool: return nikola.airborne(), 60), "he flies")
	_check(world.nearest_hostile(world.party_davor.global_position, INF) == nikola, "Davor can aim at him in the air")
	var hp := nikola.health
	var arrow := Projectile.new()
	world.actors_root.add_child(arrow)
	arrow.configure(nikola.global_position + Vector2(0, -6), Vector2.RIGHT, 12, 1.0, 50.0, true)
	world.teams.helper_team[arrow.get_instance_id()] = 0
	await _frames(2)
	_check(nikola.health < hp or not is_instance_valid(arrow), "an arrow reaches him in the air")
	await _check_market_smash(nikola)
	nikola.take_air_hit(100000)
	_check(nikola.health == nikola.floor_health and nikola.floor_health == ceili(nikola.max_health * AmbarWorld.NIKOLA_HALF_SHARE), "he goes no lower than half")
	_check(await _until(func() -> bool: return _scene_texts().contains("Julius steps out of it"), 60), "at half the fight stops, and Julius steps out of the air")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("pretend I didn't see"), 60) and is_instance_valid(world._julius_figure), "Julius stands in the market")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("watch this"), 240), "the ground glitches under the MC and sets into gold")
	_check(world.player.is_in_group("trapped") and not world.player.is_physics_processing() and world._gold.size() == 2, "the MC is held in the gold, behind and in front of him")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world._davor_last >= 0.0 and not world._fight_held, 60), "then Davor fights Nikola alone")
	_check(world.party.controlled_actor() == world.party_davor and not nikola._hostiles().has(world.player), "the player is Davor, and Nikola leaves the trapped MC alone")
	world.party_davor.health = int(world.party_davor.max_health * 0.1)
	_check(await _until(func() -> bool: return _scene_texts().contains("finish their work"), 120), "Davor goes down, and Julius knows him")
	_check(_scene_texts().contains("Velvet Pups"), "Julius remembers him from his Velvet Pups days")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("give up, do you"), 120), "the MC breaks out of the gold into the air, and Julius asks if he ever gives up")
	_check(world._gold.is_empty() and world.player.has_meta("flying_mask"), "the gold is gone, and the MC hangs over the crater")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.has_flag("davor_killed") and world.has_flag("nikola_half") and world.fight == "nikola_air", 30), "Julius kills Davor, and the air fight starts")
	_check(not world.party_davor.visible and not world.party.playable(world.party_davor) and world.party.controlled == 0 and not world.player.is_in_group("trapped"), "Davor is gone from the party, and the MC is himself again")
	await _check_nikola_air()
	await _check_julius_end()

## Phase 3: the MC flies, alone against Nikola from half his health; at a
## quarter Nikola pulls back over the caps; at the end he falls through one.
func _check_nikola_air() -> void:
	for i in 10:
		ui._end_scene(Callable())
		await _frames(3)
		if not world._fight_held and not world._scene_playing():
			break
	var nikola := world._nikola()
	_check(nikola != null and nikola.air_duel and nikola.health == ceili(nikola.max_health * AmbarWorld.NIKOLA_HALF_SHARE), "Nikola starts the air fight at half his health")
	if nikola == null:
		return
	_check(world.player.collision_mask == 0 and world.player.has_node("AirShadow") and world.teams.entry_of(world.party_donat).is_empty(), "the MC flies over everything, alone")
	_check(await _until(func() -> bool: return _healed() and nikola.airborne(), 120), "Nikola is in the air")
	var hp := nikola.health
	nikola.take_damage(30)
	_check(nikola.health < hp and nikola.is_in_group("damageable"), "the MC's blows reach him in the air")
	nikola.health = ceili(nikola.max_health * AmbarWorld.NIKOLA_CAPS_SHARE)
	_check(await _until(func() -> bool: return _healed() and nikola.bounds == world.area_rects["capwalk"], 60), "at a quarter he pulls back over the caps")
	nikola.global_position = world.cap_centre(2)
	nikola.take_damage(100000)
	_check(await _until(func() -> bool: return _scene_texts().contains("Then he drops"), 120), "at the end he falls")
	_check(_scene_texts().contains("through the cap"), "through the cap under him")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.has_flag("nikola_beaten") and world.fight == "", 30), "Nikola is beaten")
	_check(world.player.collision_mask != 0 and not world.player.has_node("AirShadow"), "and the MC is on the ground again")
	_check(not world.party_davor.visible and not world.party.playable(world.party_davor), "dead Davor does not come back with the party after the fight")
	await _frames(2)

## The ending (version B): the MC finds the Banishing arrow on Davor, Julius
## pins the MC flat, shooting is not possible, the arrow pushed into the street
## comes up under Julius and erases him.
func _check_julius_end() -> void:
	_check(is_instance_valid(world._davor_body) and world._davor_body.visible, "Davor lies in the market after Nikola falls")
	_check(world.pair_in_palace() and not world.party.playable(world.party_donat), "Donat and Opto are still in the palace; the MC faces Julius alone")
	_check(world._camera != null and world._camera.get_parent() == world.player, "the camera is back on the MC after the ballroom")
	await _capture("end_0_body")
	if not is_instance_valid(world._davor_body):
		return
	world.player.global_position = world.davor_body_at() + Vector2(14, 0)
	_check(await _until(func() -> bool: return _scene_texts().contains("Banishing arrow"), 60), "by Davor the MC finds the Banishing arrow")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("better at breaking things"), 30) and is_instance_valid(world._julius_figure), "Julius comes back")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("save your little nation"), 300), "he pins the MC with the ground glitch and gives his speech")
	_check(world.player.is_in_group("trapped") and not world.player.is_physics_processing() and world.player.has_meta("gold_foot") and world._gold.size() == 2 \
			and world._gold[0].z_index < world.player.z_index and world.player.z_index < world._gold[1].z_index, "the MC is stuck in the gold to the chest, his upper body over the back of it")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("It can't touch me"), 30), "Julius dares the MC to shoot")
	_choose("Shoot him")
	_check(await _until(func() -> bool: return _scene_texts().contains("will not come up"), 30), "the MC cannot lift the bow")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return _scene_texts().contains("It can't touch me"), 30), "and the dare comes again")
	_choose("Push the arrow into the street")
	_check(await _until(func() -> bool: return _scene_texts().contains("takes it"), 30), "the MC pushes the arrow into the cobbles")
	await _capture("end_1_pinned")
	ui._end_scene(Callable())
	for k in 4:
		await _frames(18)
		await _capture("end_2_streak_%d" % k)
	_check(await _until(func() -> bool: return _scene_texts().contains("What-"), 240), "it comes up under Julius's feet")
	await _frames(120)
	_check(world._end_bits.filter(func(bit: Node2D) -> bool: return bit is Polygon2D and (bit as Polygon2D).color in AmbarWorld.MC_GLITCH and bit.modulate.a > 0.9).size() >= 20, "the MC's streak stays on the street while Julius says his last word")
	ui._end_scene(Callable())
	await _frames(20)
	await _capture("end_3_erasing")
	_check(await _until(func() -> bool: return _scene_texts().contains("violet stain"), 240) and not is_instance_valid(world._julius_figure), "Julius is erased")
	var juliuses := world.actors_root.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and (node as Sprite2D).texture != null and (node as Sprite2D).texture.resource_path == AmbarWorld.JULIUS_ART and not node.is_queued_for_deletion())
	_check(juliuses.is_empty(), "no other Julius is left standing in the market")
	await _capture("end_4_after")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.has_flag("julius_erased"), 30) and not world.player.is_in_group("trapped") and world.player.is_physics_processing(), "the MC is free, and Julius is gone for good")
	_check(not world.pair_in_palace() and world.party.playable(world.party_donat), "Donat and Opto come back to the party once Julius is gone")
	_check(world._gold.is_empty() and not world.player.has_meta("gold_foot") and world._end_bits.is_empty(), "the gold breaks, and the streaks are gone once the scene ends")
	await _frames(2)

## The market breaks under Nikola: a dive flattens a stall (its ground can be
## walked on), a body thrown into a house knocks a hole in it with rubble in
## front, he lifts a house and throws it into a blocking heap, and he fetches
## and throws stalls and houses on his own.
func _check_market_smash(nikola: NikolaBoss) -> void:
	var stalls := world._market_pieces(AmbarWorld.MARKET_STALLS)
	var houses := world._market_pieces(AmbarWorld.MARKET_HOUSES)
	_check(stalls.size() == 6 and houses.size() >= 8, "the market has its stalls and houses to break")
	if stalls.is_empty() or houses.size() < 2:
		return
	var stall: Node2D = stalls[0]
	var rect: Rect2 = world._piece_rect(stall)
	var blocked: Array[Vector2] = []
	for y in range(int(rect.position.y) + 4, int(rect.end.y), 8):
		for x in range(int(rect.position.x) + 4, int(rect.end.x), 8):
			if not world.tiled_loader.is_walkable_position(Vector2(x, y)):
				blocked.append(Vector2(x, y))
	world._on_nikola_landed(world._piece_foot(stall), NikolaBoss.DIVE_RADIUS)
	await _frames(2)
	_check(not stall.visible and not blocked.is_empty() and world.tiled_loader.is_walkable_position(blocked[0]), "a dive smashes a stall flat, and its heap can be walked over")
	var house: Node2D = houses[0]
	var hrect: Rect2 = world._piece_rect(house)
	world._market_slam(Vector2(hrect.get_center().x, hrect.end.y - 2.0), Vector2(0, NikolaBoss.KICK_THROW))
	_check(house.has_meta("holed") and house.visible and world._market_rubble.size() == 1, "a body thrown into a house knocks a hole in its wall, and rubble falls out")
	var lifted: Node2D = houses[1]
	var held: Node2D = world.nikola_lifts({"kind": "house", "holder": lifted})
	_check(held != null and not lifted.visible, "Nikola pulls a whole house out of the ground")
	if held != null:
		held.queue_free()
	var spot := world.marker("market_center") + Vector2(0, 40)
	world.nikola_prop_lands("house", spot, {})
	await _frames(2)
	_check(not world.tiled_loader.is_walkable_position(spot + Vector2(0, -6)) and world._market_rubble.size() == 2, "a thrown house lands as rubble that blocks the way")
	# He fetches and throws on his own.
	world.player.global_position = world._walkable(world.marker("market_center"))
	var thrown := false
	for attempt in 6:
		_healed()
		if nikola.step == "hover" and nikola._start_fetch(world.player):
			thrown = await _until(func() -> bool: return nikola.step == "hurl" or nikola.step == "rise", 600)
			break
		await _frames(30)
	_check(thrown, "he rips up a stall or a house and throws it")
	world._market_restore()
	await _frames(2)
	_check(stall.visible and lifted.visible and not world.tiled_loader.is_walkable_position(blocked[0]) and world.tiled_loader.is_walkable_position(spot + Vector2(0, -6)) and world._market_rubble.is_empty(), "a new try puts the market back")
	_healed()

## After the ballroom: the MC alone against Nikola on the cap walk, thrown off
## into the market at low health.
func _check_nikola_caps() -> void:
	_check(await _until(func() -> bool: return _scene_texts().contains("Roko."), 60), "after the ballroom Nikola has the MC on the cap walk")
	_check(world.controlled_actor() == world.player and world.player.visible and world.area() == "capwalk", "the player is back in the MC's body, on the cap walk")
	ui._end_scene(Callable())
	_check(await _until(func() -> bool: return world.fight == "nikola_caps", 30), "the cap-walk fight starts")
	ui._end_scene(Callable())
	await _frames(3)
	var nikola := world._nikola()
	_check(nikola != null and nikola.max_health == 1500 and int(nikola.definition["armor"]) == 6, "Nikola: 1500 health, armour 6")
	if nikola == null:
		return
	_check(world.teams.entry_of(world.party_donat).is_empty() and world.area(world.party_donat.global_position) == "palace_ballroom", "the MC is alone: Donat and Opto are still in the palace")
	_check(nikola.airborne() and not nikola.is_in_group("damageable") and nikola.collision_layer == 0, "in the air he cannot be hit")
	nikola.take_damage(500)
	_check(nikola.health == nikola.max_health, "a blow does nothing while he flies")
	_check(await _until(func() -> bool: return _healed() and nikola.step == "swoop_warn", 240), "a red line shows his swoop")
	_check(await _until(func() -> bool: return _healed() and nikola.step == "dive_warn", 600), "and a red ring his dive")
	_check(await _until(func() -> bool: return _healed() and nikola.step == "open", 120), "he lands")
	await _frames(2)
	_check(not nikola.airborne() and nikola.is_in_group("damageable"), "on the ground he can be hit")
	_check(await _until(func() -> bool: return _healed() and nikola.step == "brawl", 60), "then he stays down to trade blows")
	var hp := GameState.health
	world.player.global_position = nikola.global_position + Vector2(40, 0)
	_check(await _until(func() -> bool: return GameState.health < hp, 120), "he walks up and punches the MC")
	GameState.health = GameState.max_health
	nikola.take_damage(100000)
	_check(nikola.health == 1, "his health never drops below 1")
	for i in NikolaBoss.BRAWL_HITS:
		nikola.take_damage(10)
	_check(await _until(func() -> bool: return nikola.airborne(), 60), "after a few blows he takes off again")
	GameState.health = GameState.max_health
	nikola._hit(world.player, 100000)
	_check(GameState.health >= 1 and world.fight == "nikola_caps", "his blows never knock the MC out")
	# Kicks throw the MC.
	var from := world.player.global_position
	world.throw_body(world.player, Vector2(-40, 0))
	await _frames(25)
	_check(world.player.global_position.distance_to(from) > 20.0 and world.player.is_physics_processing(), "a kick throws the MC, who can move again after")
	# Smashes: first a piece of the MC's cap, then a whole cap next to him.
	GameState.health = GameState.max_health
	var mine := world._cap_at(world.player.global_position)
	world._nikola_seconds = AmbarWorld.NIKOLA_SMASH_SECONDS[0]
	await _frames(2)
	_check(world._smash_cap == mine and nikola.smash_at != Vector2.INF or nikola._smashing, "Nikola goes for the MC's cap")
	_check(await _until(func() -> bool: return _healed() and world._caps_bitten.has(mine), 900), "and tears a piece out of it")
	world._nikola_seconds = AmbarWorld.NIKOLA_SMASH_SECONDS[1]
	_check(await _until(func() -> bool: return _healed() and world._caps_gone.size() == 1, 900), "the next smash knocks out a whole cap")
	var gone: int = world._caps_gone[0]
	_check(absi(gone - world._cap_at(world.player.global_position)) == 1 and world._cap_at(world.player.global_position) != gone, "next to the MC's, who still stands")
	var space := world.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world.cap_centre(gone)
	query.collision_mask = 1
	_check(not space.intersect_point(query).is_empty(), "the gone cap cannot be walked on")
	GameState.health = ceili(GameState.max_health * AmbarWorld.NIKOLA_THROW_SHARE)
	_check(await _until(func() -> bool: return world.has_flag("nikola_thrown"), 180), "at low health Nikola throws the MC off the caps")
	_check(await _until(func() -> bool: return _scene_texts().contains("melons"), 60), "the MC falls into the market")
	_check(world.fight == "" and world.area() == "city" and world.player.global_position.distance_to(world.marker("market_center")) < 40.0, "and lands in the market")
	_check(GameState.health <= ceili(GameState.max_health * AmbarWorld.NIKOLA_FALL_SHARE) and GameState.health >= 1, "the fall hurts")
	ui._end_scene(Callable())
	await _frames(2)

## Flasta, Pjeskers and Cena against Donat, Opto and Pumpoo.
func _check_ballroom_fight() -> void:
	_check(world.fight == "ballroom" and _scene_texts().contains("bored of standing still"), "the ballroom fight starts after the meeting")
	var flasta: FlastaBoss = null
	var pjeskers: PjeskersBoss = null
	var cena: CenaBoss = null
	for foe in world.foes:
		if foe is FlastaBoss:
			flasta = foe
		elif foe is PjeskersBoss:
			pjeskers = foe
		elif foe is CenaBoss:
			cena = foe
	_check(flasta != null and pjeskers != null and cena != null and world.foes.size() == 3, "Flasta, Pjeskers and Cena fight")
	if flasta == null or pjeskers == null or cena == null:
		return
	_check(flasta.max_health == 760 and int(flasta.definition["level"]) == 14 and int(flasta.definition["armor"]) == 3 and flasta.blow() == 30, "Flasta: level 14, 760 health, armour 3, a blow of 30 at full health")
	_check(flasta.escape_share == 0.0 and pjeskers.escape_share == 0.0 and cena.escape_share == 0.0, "all three fight to the end")
	_check(pjeskers.stove.distance_to(world._walkable(world.marker("ballroom_buffet"))) < 1.0 and not pjeskers.holding(), "Pjeskers cooks at the buffet")
	_check(world.teams.entry_of(world.player).is_empty() and not world.teams.entry_of(world.party_donat).is_empty() and world.turtles.size() == 1, "Donat, Opto and Pumpoo fight; the MC is not there")
	_check(not (world._ballroom_cast["Flasta"] as Node2D).visible, "the standing figures make way for the fighters")
	_check(not world.turtle_staff["pumpoo"].visible, "the standing Pumpoo makes way for the fighting one")
	_check(world.controlled_actor() == world.party_opto, "the fight is played in Opto's body")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.party.select(1), "2 puts the player in Donat's body")
	# Opto on his own stays behind Donat instead of rushing the Sokoli.
	var behind := 0
	for i in 12:
		await _frames(10)
		var foe_near_donat := world.nearest_hostile(world.party_donat.global_position, OptoFighter.SUPPORT_SIGHT)
		if foe_near_donat == null or world.party_opto.down:
			continue
		if world.party_opto.global_position.distance_to(foe_near_donat.global_position) > world.party_donat.global_position.distance_to(foe_near_donat.global_position):
			behind += 1
	_check(behind >= 8, "Opto keeps behind Donat, away from the Sokoli (%d of 12 looks)" % behind)
	# On "attack" (T) he goes for the Sokoli himself.
	world.party.give_order("attack")
	var closest := INF
	for i in 30:
		await _frames(6)
		var foe := world.nearest_hostile(world.party_opto.global_position, 400.0)
		if foe != null and not world.party_opto.down:
			closest = minf(closest, world.party_opto.global_position.distance_to(foe.global_position))
	_check(closest < OptoFighter.SUPPORT_CLOSE, "on T Opto goes in to the Sokoli himself (closest %.0f px)" % closest)
	world.party.give_order("follow")
	world.party_donat.revive(world.party_donat.max_health)
	world.party_opto.revive(world.party_opto.max_health)
	# Pumpoo's ice goes towards the body the player is in, not the MC's far off.
	var pumpoo: SnowTurtle = world.turtles[0]
	var jets := []
	for i in 6:
		jets.append(pumpoo._jet_direction)
		pumpoo._spray_left = 0.0
		pumpoo.power_state = SnowTurtle.Power.NONE
		pumpoo.tank = maxi(pumpoo.tank, 1)
		pumpoo.refilling = false
		if pumpoo._spray_floor(0.0):
			var toward := (world.controlled_actor().global_position - pumpoo.global_position).normalized()
			_check(pumpoo._jet_direction.angle_to(toward) <= 0.61 and pumpoo._jet_direction.angle_to(toward) >= -0.61, "Pumpoo sprays towards the player's body")
			break
	await _frames(2)
	# In Opto's body a tap of Shift raises his shield, though the MC is away.
	_check(world.party.select(3) and world.controlled_actor() == world.party_opto, "4 puts the player in Opto's body")
	# On his own he may have raised it already; it is ready again.
	world.party_opto.end_shield()
	world.party_opto.shield_cooldown = 0.0
	world.party_opto.cancel_cast()
	for pressed in [true, false]:
		var shift := InputEventKey.new()
		shift.physical_keycode = KEY_SHIFT
		shift.keycode = KEY_SHIFT
		shift.pressed = pressed
		Input.parse_input_event(shift)
		await _frames(2)
	_check(world.party_opto.casting == "shield" or world.party_opto.shield_up(), "a tap of Shift raises Opto's shield")
	_check(world.party.select(1), "back in Donat's body")
	# T (attack) and Q (follow) are for the bodies here: Davor keeps the palace door.
	var door := world.party_davor.global_position
	var started := Time.get_ticks_usec()
	world.party.give_order("attack")
	await _frames(60)
	print("TIMING 60 frames after T: %d ms" % ((Time.get_ticks_usec() - started) / 1000))
	_check(world.party_davor.global_position.distance_to(door) < 4.0 and world.party_davor.order != "attack", "T leaves Davor at the palace door")
	world.party.give_order("follow")
	await _frames(2)
	# The lower her health, the harder and faster she hits.
	flasta.health = flasta.max_health * 2 / 3
	flasta._set_rage()
	_check(flasta.blow() > 30 and flasta.blow() < FlastaBoss.RAGE_DAMAGE and float(flasta.definition["attack_cooldown"]) < 1.2, "hurt, she hits harder (%d) and faster" % flasta.blow())
	flasta.take_damage(1)
	_check(pjeskers.hurt_allies().has(flasta), "Pjeskers cooks for her too")
	# The shield raised above would keep Donat's and Opto's hits off them
	# (OptoFighter.shielded); the checks below are about Flasta and losing.
	world.party_opto.cancel_cast()
	world.party_opto.end_shield()
	for node in world.actors_root.get_children():
		if node is OptoFighter.OptoShield:
			world.teams.shields.erase(node)
			node.queue_free()
	await _frames(2)
	# The pink echo strikes the spot again.
	var donat := world.party_donat
	var before := donat.health
	flasta._echo(donat.global_position, 12, 0.05)
	_check(await _until(func() -> bool: return donat.health < before, 30), "her pink echo hits whoever still stands where she struck")
	# At a third she tears off the wraps, then rages.
	flasta.health = flasta.max_health / 3 + 2
	flasta.take_damage(40)
	await _frames(2)
	_check(flasta.tearing() and not flasta.raging, "at a third of her health she stops and tears off the bandages")
	_check(await _until(func() -> bool: return flasta.raging, 90), "then her second form")
	_check(int(flasta.definition["armor"]) == FlastaBoss.RAGING_ARMOR and flasta._sprite.texture.resource_path == FlastaBoss.RAGING_ART and flasta.blow() >= FlastaBoss.RAGE_DAMAGE, "bare: armour 1, a new look, and her hardest blows")
	# Donat down while the player is in his body: the player moves to Opto, and
	# Donat stays in the ballroom, though the MC's body is far off in the market.
	world.party_donat.take_damage(100000, world.party_donat.global_position + Vector2(0, -10))
	await _frames(30)
	_check(world.party_donat.down and world.area(world.party_donat.global_position) == "palace_ballroom" and world.controlled_actor() == world.party_opto and world.fight == "ballroom", "Donat down: the player is in Opto's body, and Donat stays in the ballroom")
	# Donat and Opto both down: the fight starts again.
	for companion: RaidSoldier in [world.party_opto, world.party_donat]:
		companion.take_damage(100000, companion.global_position + Vector2(0, -10))
	_check(await _until(func() -> bool: return _scene_texts().contains("pink echo come down"), 60), "with Donat and Opto both down the fight is lost")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.fight == "ballroom" and world.foes.size() == 3 and not world.party_donat.down and world.controlled_actor() == world.party_opto, "and starts again, in Opto's body")
	_check(world.party_opto.global_position.distance_to(world._walkable(world.marker("ballroom_opto"))) < 2.0 and world.party_donat.global_position.distance_to(world._walkable(world.marker("ballroom_donat"))) < 2.0, "Donat and Opto start again by the stairs, away from the Sokoli")
	ui._end_scene(Callable())
	await _frames(2)
	await _beat_foes()
	_check(await _until(func() -> bool: return world.has_flag("ballroom_won"), 60) and _scene_texts().contains("for Sandro and Fidger"), "beating all three wins the ballroom")
	ui._end_scene(Callable())
	await _frames(2)

## Left alone, Donat and Davor win the east gate and come up to the palace gate.
func _check_eastgate_left() -> void:
	_check(not world.has_flag("eastgate_won") and world.has_flag("market_won"), "the save from before the east gate is loaded")
	_check_pair_away("after loading")
	world.set_flag("luster_won")
	world.move_player(world.marker("palace_gate_outside"))
	await _frames(3)
	_check(_scene_texts().contains("came up the street") or _scene_texts().contains("come up the street"), "left alone, Donat and Davor come up from the east gate")
	_check(world.has_flag("eastgate_won") and not world.pair_away(), "and the east gate is won")
	_check(world.party_donat.global_position.distance_to(world.marker("palace_gate_outside")) < 80.0 and world.party.select(1) and world.party.select(0), "they are back with the MC")

func _choose(label: String) -> void:
	for child in ui.scene_buttons.get_children():
		if child is Button and not child.is_queued_for_deletion() and child.text.begins_with(label):
			child.pressed.emit()
			return
	_check(false, "the scene offers %s" % label)

## Beats everyone of team 1 still standing.
func _beat_foes() -> void:
	for foe in world.foes.duplicate():
		if is_instance_valid(foe) and not world.teams.is_beaten(foe):
			foe.take_damage(100000, foe.global_position + Vector2(0, -10))
	await _frames(4)
	for foe in world.foes.duplicate():
		if is_instance_valid(foe) and not world.teams.is_beaten(foe):
			foe.take_damage(100000, foe.global_position + Vector2(0, -10))
	await _frames(4)

func _health_of(nodes: Array) -> int:
	var total := 0
	for node in nodes:
		if is_instance_valid(node):
			total += maxi(0, int(node.health))
	return total

func _party_restored(label: String) -> void:
	_check(world.player.collision_layer == 2 and world.player.is_in_group("party_target"), "after %s the player is back on its own layer" % label)
	var ok := true
	for companion in world._with_mc():
		if not companion.down and (companion.collision_layer != (4 | 64) or not companion.is_in_group("party_target")):
			ok = false
		if companion.is_in_group("damageable"):
			ok = false
	_check(ok, "after %s the companions are back as they were" % label)

func _reload(label: String) -> void:
	ui.cancel_scene()
	world.capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	_check(game._load_saved_game(), "loading the save made " + label)
	world = game.world as AmbarWorld
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world != null, "on Ambar after loading the save made " + label)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

## Ruff's chain holds someone and Puffa dashes at them, Puffa's dash comes
## back as a pink afterimage, and Ruff's decoy takes more than one hit.
func _check_parrot_glitches() -> void:
	var puffa: SmokvaBrawler = null
	var ruff: SmokvaBrawler = null
	for foe in world.foes:
		if foe.enemy_id == "parrot_puffa":
			puffa = foe
		elif foe.enemy_id == "parrot_ruff":
			ruff = foe
	_check(ruff != null and ruff.chain_hook and ruff.decoy_health == AmbarWorld.RUFF_DECOY_HEALTH and puffa != null and puffa.dash_echo, "Ruff has his chain and Puffa his afterimage")
	if ruff == null or puffa == null:
		return
	# Nobody of team 1 hurts the player here, so the test does not lose the fight.
	var caught := []
	ruff.chain_hooked.connect(func(target: Node2D) -> void: caught.append(target))
	for foe in world.foes:
		if foe != ruff and foe != puffa:
			foe.set_physics_process(false)
	var held_seen := [false, false]
	var echo_seen := [false]
	_check(await _until(func() -> bool:
		GameState.health = GameState.max_health
		# The Lastans would beat them before they show everything.
		for parrot: SmokvaBrawler in [puffa, ruff]:
			if is_instance_valid(parrot):
				parrot.health = parrot.max_health
		if not caught.is_empty() and is_instance_valid(caught[0]) and SmokvaBrawler.held(caught[0]):
			held_seen[0] = true
			held_seen[1] = held_seen[1] or world.movement_factor(caught[0].global_position, caught[0]) == 0.0
		for node in get_tree().get_nodes_in_group(SmokvaBrawler.FX_GROUP):
			if node is Sprite2D and (node as Sprite2D).modulate.a > 0.5:
				echo_seen[0] = true
		return held_seen[0] and echo_seen[0], 1800), "Ruff's chain catches someone and Puffa's pink afterimage runs (caught %d, held %s, echo %s)" % [caught.size(), held_seen[0], echo_seen[0]])
	_check(held_seen[1], "whoever the chain holds cannot walk")
	if not is_instance_valid(ruff):
		_check(false, "Ruff is still standing for the split check")
		return
	# Down to half, Ruff splits; the decoy now takes more than one hit.
	ruff.take_damage(ruff.health - ruff.max_health / 2 + 20)
	await _frames(3)
	var decoy := ruff.decoy
	_check(is_instance_valid(decoy) and decoy.health == AmbarWorld.RUFF_DECOY_HEALTH, "Ruff splits and the decoy has %d health" % AmbarWorld.RUFF_DECOY_HEALTH)
	if is_instance_valid(decoy):
		decoy.take_damage(30)
		await _frames(1)
		_check(is_instance_valid(decoy) and decoy.health > 0 and decoy.health < AmbarWorld.RUFF_DECOY_HEALTH, "the decoy survives a hit")
	for foe in world.foes:
		if is_instance_valid(foe):
			foe.set_physics_process(true)

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

## Keeps the MC at full health while a test waits on Nikola. Always true.
func _healed() -> bool:
	GameState.health = GameState.max_health
	return true

## Saves a screenshot to AMBAR_SCREENSHOT_DIR when set (needs a display).
func _capture(label: String) -> void:
	var directory := OS.get_environment("AMBAR_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Ambar smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
