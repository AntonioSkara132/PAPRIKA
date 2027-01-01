extends Node

## The story on Skamp, step by step, with a save and a load after each step:
## Krešo's warning on Smokva, the quiet arrival, Opto's invitation, the kitchen
## with Dalibor, Veki's call about the Kiwis' ship, the ship battle (lost, won,
## and saved and loaded around it), the Kiwis' damaged ship on the headland,
## the raid's three fights (Donat against Snoot, Davor against Burrow, each
## with the player in the duellist's body at the halved health of a controlled
## body and nobody else on the map, then the player alone against Flaps and Scoot on the rooftops) with
## every Kiwi power (its warning and the opening after it, Scoot's ring on
## Flaps, Flaps' glide, evade and combo), the Kiwis' stats and rewards, losing
## each fight (only that fight starts again), a load in each fight, saves from
## when the raid had other parts, Opto's reveal on the roofs (when it goes
## badly, and on the timer) and his powers on his own, key 4 doing nothing
## during the raid, the Kiwis getting away, Julius on the square (once, with
## his purse, and skipped on old saves), Dalibor's request, Opto joining, key
## 4 and his ring and shield in his body after that, Donat, Davor and Opto
## staying down until they are fed (from the inventory too), their saved
## health, the goodbye by the Lasta, the start of the flight from Skamp, and
## Opto in the party on Smokva.

var game: Node
var world: SkampWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Skamp story tests require an isolated save directory")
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
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()

	if not await _check_warning():
		_finish()
		return
	await _check_arrival()
	await _check_invitation()
	await _check_kitchen()
	await _check_space_battle()
	_check_stats()
	await _check_raid()
	await _check_evening()
	await _check_farewell()
	_finish()

# ---------- 1. Krešo's warning on Smokva ----------

func _check_warning() -> bool:
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	_check(smokva != null, "on Smokva after Bavarin")
	if smokva == null:
		return false
	ui.cancel_scene()
	smokva._talk_to_veki()
	var texts := _scene_texts()
	_check(texts.contains("Skamp") and texts.contains("Bordeu Kiwis") and texts.contains("They take everything that isn't nailed down. And then the nails.") and ui._scene_choices.size() == 2, "Krešo warns about the Kiwis in the same scene as Veki's offer, with its two choices")
	_check(_speakers().has("Krešo"), "Krešo says it himself")
	_check(smokva.has_flag("kiwi_warning"), "the warning sets its flag")
	ui._end_scene(ui._scene_choices[1]["action"])
	await get_tree().process_frame
	smokva = await _reload_smokva("after Krešo's warning")
	if smokva == null:
		return false
	_check(smokva.has_flag("kiwi_warning"), "the warning is still done after a load")
	smokva._talk_to_veki()
	_check(not _scene_texts().contains("nails") and ui._scene_choices.size() == 2, "the warning plays once; Veki still offers Skamp")
	ui._end_scene(ui._scene_choices[0]["action"])
	for i in 3:
		await get_tree().process_frame
	world = game.world as SkampWorld
	_check(world != null and GameState.current_planet == "skamp", "the Lasta flies to Skamp")
	return world != null

# ---------- 2. A quiet arrival ----------

func _check_arrival() -> void:
	await get_tree().process_frame
	_check(not ui.scene_playing(), "the landing is quiet: no scene")
	_check(GameState.defeated_persistent_enemies.filter(func(flag: String) -> bool: return flag.begins_with(SkampWorld.FLAG_PREFIX)).is_empty(), "no Skamp flag is set on arrival")
	var under_ship := (world.marker("kiwi_ship_top_left") + world.marker("kiwi_ship_bottom")) * 0.5
	_check(not world.kiwi_ship.visible and world.tiled_loader.is_walkable_position(under_ship) and not world._spots["kiwi_ship"].is_in_group("interactable"), "the headland is empty and open")
	_check(world.light.color == SkampWorld.DAY_LIGHT and world.villagers.values().all(func(villager: Node2D) -> bool: return villager.visible), "daylight, and the villagers are out")
	_check(not world.tiled_loader.get_walk_path(world.tiled_loader.nearest_walkable_position(world.marker("kiwi_ramp")), world.tiled_loader.nearest_walkable_position(world.marker("raid_a_party"))).is_empty(), "a path runs from where the ship's ramp will be along the upper street, where Snoot comes for Donat")
	_check(world.story_status_text().contains("Opto") and world.story_status_text().contains("stall"), "the status points to Opto's stall")
	world.veki.interact(world.player)
	_check(_scene_texts().contains("Quiet place") and ui._scene_choices.size() == 2, "Veki can fly back to Smokva")
	ui.cancel_scene()
	await _reload("after the arrival")
	await get_tree().process_frame
	_check(not world.kiwi_ship.visible and not ui.scene_playing(), "after a load the headland is still empty")
	# A save made when the Kiwis' ship still landed on arrival.
	GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + "ship_landed")
	await _reload("with the old landing flag")
	await _frames(2)
	_check(not ui.scene_playing() and not world.kiwi_ship.visible and not world.has_flag("ship_landed") and not world.has_flag("space_battle_won"), "an old save with the landing flag plays no landing scene, and the headland is empty")
	# An old save already in the raid counts the ship battle as won.
	for flag in ["ship_landed", "raid_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + flag)
	world._update_old_flags()
	_check(not world.has_flag("ship_landed") and world.has_flag("kiwis_spotted") and world.has_flag("space_battle_won"), "an old save in the raid has the ship battle counted as won")
	# Saves from when the raid had three parts, or was the square and the roofs.
	for flag in ["raid_a_done", "opto_revealed"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + flag)
	world._update_old_flags()
	_check(world.has_flag("duel_snoot_won") and not world.has_flag("duel_burrow_won") and not world.has_flag("raid_a_done") and world.current_fight() == "burrow", "an old save past the upper street goes on to Davor's duel")
	_check(not world.has_flag("opto_revealed"), "Opto ran out before the rooftops in those saves: he runs out again on the roofs")
	for flag in ["raid_b_done", "opto_revealed"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + flag)
	world._update_old_flags()
	_check(world.has_flag("duel_burrow_won") and not world.has_flag("raid_b_done") and world.current_fight() == "roofs" and world.has_flag("opto_revealed"), "an old save past Burrow goes on to the roofs, with Opto in the party")
	for flag in ["duel_snoot_won", "duel_burrow_won"]:
		GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + "square_won")
	world._update_old_flags()
	_check(world.has_flag("duel_snoot_won") and world.has_flag("duel_burrow_won") and not world.has_flag("square_won") and world.current_fight() == "roofs", "an old save with the square won goes on to the roofs")
	for flag in ["raid_started", "kiwis_spotted", "space_battle_won", "duel_snoot_won", "duel_burrow_won", "opto_revealed"]:
		GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + flag)

# ---------- 3. Opto invites the party home ----------

func _check_invitation() -> void:
	_check(world.opto.visible and world.opto.is_in_group("interactable") and world.opto.global_position.distance_to(world.marker("opto_stall")) < 1.0, "Opto stands at his stall")
	world.opto.interact(world.player)
	_check(_scene_texts().contains("Langoustines") and _scene_texts().contains("Come home with me"), "Opto feeds the hungry travellers and asks them home")
	ui._end_scene(Callable())
	_check(world.has_flag("invited"), "the invitation sets its flag")
	_check(world.story_status_text().contains("kitchen") and world.story_status_text().contains("stair"), "the status sends the player to Opto's house")
	_check(world.opto.global_position == world.marker("seat_opto") and world.dalibor.global_position == world.marker("seat_dalibor") and world.area(world.opto.global_position) == "kitchen", "Opto and Dalibor are in the kitchen")
	await _reload("after the invitation")
	_check(world.has_flag("invited") and world.area(world.dalibor.global_position) == "kitchen", "after a load they are still in the kitchen")

# ---------- 4 and 5. The kitchen, and Veki's call ----------

func _check_kitchen() -> void:
	world.move_player(world.marker("opto_stairs_at"))
	world._spots["opto_stairs"].interact(world.player)
	await _frames(3)
	_check(world.area() == "kitchen", "up the outside stairs into the kitchen")
	var texts := _scene_texts()
	_check(ui.scene_playing() and texts.contains("...Dalibor? From the government hall") and texts.contains("plate") and texts.contains("official of the Old Republic") and not texts.contains("Admin"), "Davor knows Dalibor; he drops a plate and admits he was a Republic official, not an Admin")
	_check(texts.contains("hiding here") and texts.contains("twice, maybe three times"), "Dalibor has hidden here for years; Davor knew him only from a few times at the hall")
	_check(texts.contains("You told me you sold nets"), "Opto knew nothing of it")
	_check(not texts.contains("Kristof") and not texts.contains("Kiwi"), "Kristof is not named yet, and nobody knows of the Kiwis yet")
	_check(world.has_flag("kitchen_met") and not world.has_flag("kiwis_spotted"), "the kitchen scene sets its flag")
	# A load before Veki's call plays the call.
	await _reload("after the kitchen scene")
	await _frames(2)
	_check(world.area() == "kitchen" and not _scene_texts().contains("From the government hall"), "after a load in the kitchen the kitchen scene does not play again")
	texts = _scene_texts()
	_check(ui.scene_playing() and _speakers().has("Veki") and texts.contains("A ship is coming in") and texts.contains("kiwi-fruit badge"), "Veki calls on the radio: a ship is coming in, and it is the Kiwis")
	_check(texts.contains("villagers run inside"), "the party warns the village")
	_check(texts.contains("I can help!") and texts.contains("You stay inside") and texts.contains("I'll stay in"), "Opto offers to help, is told to stay inside, and obeys")
	_check(texts.contains("To the Lasta"), "the party runs for the Lasta")
	_check(world.has_flag("kiwis_spotted"), "Veki's call sets its flag")
	_check(world.villagers.values().all(func(villager: Node2D) -> bool: return not villager.visible and not villager.is_in_group("interactable")), "nobody is left in the streets")
	_check(world.light.color == SkampWorld.DUSK_LIGHT, "dusk")
	_check(not world.kiwi_ship.visible, "the Kiwis' ship is not on the headland yet")
	ui._end_scene(Callable())
	_check(_scene_texts().contains("piles into the Lasta") and world.player.global_position.distance_to(world.marker("arrival")) < 40.0, "the party runs to the Lasta on the meadow and takes off")
	world.opto.interact(world.player)
	_check(_scene_texts().contains("staying in"), "Opto stays in the kitchen")
	ui.cancel_scene()

# ---------- 6. The ship battle ----------

func _check_space_battle() -> void:
	world.start_space_battle()
	_check(_scene_texts().contains("long beak"), "above the clouds the Kiwis' ship turns towards the Lasta")
	ui._end_scene(Callable())
	await get_tree().process_frame
	_check(world.ship_battle_open() and world.ship_battle.enemy_id == "kiwi_ship" and world.ship_battle.player.display_name == "Lasta", "the ship battle against the Kiwis opens, with the player steering the Lasta")
	_check(world.ship_battle.enemy.display_name == "Bordeu Kiwis" and world.ship_battle.lines.has("won") and world.ship_battle.crew.has("Davor"), "the Kiwis' ship, their radio lines and the crew")
	_check(not world.ship_battle.flees(), "the Kiwis do not run: at 0 hull their engine dies")
	_check(world.story_status_text().contains("Veki"), "the status says how to take off")

	# Saving in the battle: a load takes off again, on the same world and on a new one.
	await _reload("in the ship battle")
	_check(not world.ship_battle_open() and ui.scene_playing() and _scene_texts().contains("piles into the Lasta"), "after a load the Lasta takes off again")
	ui._end_scene(Callable())
	await get_tree().process_frame
	_check(world.ship_battle_open(), "and the battle opens again")
	await _reload_fresh("in the ship battle")
	await _frames(2)
	_check(world.has_flag("kiwis_spotted") and not world.has_flag("space_battle_won") and _scene_texts().contains("piles into the Lasta"), "a new Skamp after a load also takes off again")
	ui._end_scene(Callable())
	await get_tree().process_frame
	_check(world.ship_battle_open() and world.ship_battle.enemy_id == "kiwi_ship", "into the same battle")

	# Losing: as over Smokva, the Lasta comes back down and Veki offers another go.
	world.ship_battle._damage(world.ship_battle.player, 1000)
	world.ship_battle.step(0.02)
	world.ship_battle.step(ShipBattle.END_SECONDS + 0.1)
	await get_tree().process_frame
	_check(not world.ship_battle_open() and _scene_texts().contains("another go") and not world.has_flag("space_battle_won"), "losing the battle brings the Lasta back down on the meadow")
	_check(world.player.global_position.distance_to(world.marker("arrival")) < 40.0 and not world.kiwi_ship.visible and world.raid_part == "", "the party is on the meadow; no Kiwis have landed")
	ui._end_scene(Callable())
	world.veki.interact(world.player)
	_check(ui._scene_choices.size() == 2 and ui._scene_choices[0]["label"] == "Take off", "Veki offers to take off again")
	ui._end_scene(ui._scene_choices[0]["action"])
	ui._end_scene(Callable())
	await get_tree().process_frame
	_check(world.ship_battle_open(), "another go")

	# Winning: their engine dies and their ship comes down on the headland.
	world.ship_battle._damage(world.ship_battle.enemy, 1000)
	for i in 60:
		world.ship_battle.player.hull = 100
		world.ship_battle.step(0.25)
		if not world.ship_battle_open():
			break
	await get_tree().process_frame
	_check(not world.ship_battle_open() and world.has_flag("space_battle_won"), "the battle is won when the Kiwis' engine dies")
	var texts := _scene_texts()
	_check(texts.contains("comes down hard on the headland") and texts.contains("sets the Lasta down on the meadow"), "the Kiwis' ship comes down on the headland and the Lasta lands on the meadow")
	_check(world.kiwi_ship.visible and world.ship_smoke.emitting and world.kiwi_ship.modulate == SkampWorld.DAMAGED_SHIP, "the ship stands on the headland, damaged and smoking")
	var under_ship := (world.marker("kiwi_ship_top_left") + world.marker("kiwi_ship_bottom")) * 0.5
	_check(not world.tiled_loader.is_walkable_position(under_ship) and world._spots["kiwi_ship"].is_in_group("interactable"), "nobody walks through the ship")
	_check(not world.tiled_loader.get_walk_path(world.marker("arrival"), world.tiled_loader.nearest_walkable_position(world.marker("kiwi_ship"))).is_empty(), "the ship's side can still be walked to")
	_check(world.player.global_position.distance_to(world.marker("arrival")) < 40.0, "the party is back on the meadow")
	_check(not world.has_flag("raid_started") and world.raid_part == "", "the ground fight starts after the scene")

func _check_stats() -> void:
	var table := {
		"kiwi_scoot": [10, 340, 22, 3, 64.0, 0.8, 110],
		"kiwi_snoot": [11, 420, 26, 3, 56.0, 0.95, 140],
		"kiwi_burrow": [12, 460, 30, 5, 50.0, 1.25, 160],
		"kiwi_flaps": [13, 640, 28, 4, 58.0, 1.0, 200],
	}
	for id: String in table:
		var row: Array = table[id]
		var definition := GameData.enemy(id)
		var got := [int(definition["level"]), int(definition["max_health"]), int(definition["damage"]), int(definition["armor"]), float(definition["speed"]), float(definition["attack_cooldown"]), int(definition["reward"])]
		_check(got == row, "%s: level, health, damage, armor, speed, cooldown and reward from the table (%s)" % [id, got])
	_check(is_equal_approx(SkampKiwi.HYPE_SPEED, 1.25), "Scoot's ring: 25% faster")
	_check(int(GameData.enemy("kiwi_snoot")["peck_damage"]) == 9 and SkampKiwi.PECK_BEATS == 8, "Snoot's peck: 8 strikes of 9")
	_check(int(GameData.enemy("kiwi_burrow")["burst_damage"]) == 34, "Burrow's burst: 34")
	_check(int(GameData.enemy("kiwi_flaps")["egg_damage"]) == 18 and SkampKiwi.COMBO_EGGS == 5, "Flaps' egg: 18, and a combo of 5 eggs")
	var flaps := SkampKiwi.create("flaps", Vector2.ZERO)
	var combo: Array[int] = []
	for i in SkampKiwi.COMBO_EGGS:
		combo.append(flaps.combo_egg_damage(i))
	flaps.free()
	_check(combo == [14, 16, 18, 20, 22], "the combo eggs rise from 14 to 22 (%s)" % [combo])
	_check(float(GameData.enemy("kiwi_flaps")["glide_speed"]) > float(GameData.enemy("kiwi_flaps")["speed"]), "Flaps glides faster than he walks")

# ---------- 6. The raid: Donat against Snoot, Davor against Burrow, the rooftops ----------

func _check_raid() -> void:
	ui._end_scene(Callable())
	await get_tree().process_frame
	await _check_duel_snoot()
	await _check_duel_burrow()
	await _check_raid_roofs()

## The Kiwis split up, and the player is in Donat's body against Snoot.
func _check_duel_snoot() -> void:
	_check(world.has_flag("raid_started") and world.raid_part == "snoot", "after the landing the raid starts with Donat against Snoot")
	_check(world.light.color == SkampWorld.DUSK_LIGHT, "dusk")
	var texts := _scene_texts()
	_check(texts.contains("Four Kiwis climb out") and texts.contains("One each. Let's see what you're worth.") and _speakers().has("Flaps"), "the opening scene: the Kiwis split up, one each")
	_check(texts.contains("A solo!") and texts.contains("Watch the red on the ground, Donat"), "Snoot opens the duel, and Davor calls to Donat from down the lane")
	_check(world.villagers.values().all(func(villager: Node2D) -> bool: return not villager.visible and not villager.is_in_group("interactable")), "nobody is left in the streets")
	var snoot := _kiwi("snoot")
	_check(world.kiwis.size() == 1 and snoot != null, "Snoot fights alone")
	if snoot == null:
		return
	_check(snoot._label.text.contains("Lv.11") and snoot.max_health == int(GameData.enemy("kiwi_snoot")["max_health"]), "with his level label (11) and his full health")
	var donat := world.party_donat
	_check(world.controlled_actor() == donat and donat.controlled and world.duellist == donat, "the player is in Donat's body")
	_check(donat.max_health == 160 and donat.health == 160, "with the halved health of a controlled body: 160 (%d/%d)" % [donat.health, donat.max_health])
	ui._refresh_status()
	_check(ui.health_bar.max_value == 160 and ui.health_bar.value == 160 and ui.status_label.text.begins_with("DONAT HP 160/160") and ui.equipment_label.text.contains("HP %d/%d" % [GameState.health, GameState.max_health]), "the HUD health bar shows Donat's health, and the line under it the player's own (%s / %s)" % [ui.status_label.text, ui.equipment_label.text])
	donat.health -= 30
	ui._process(0.0)
	_check(ui.health_bar.value == 130 and ui.status_label.text.begins_with("DONAT HP 130/160"), "and follows his health as he is hit (%s)" % ui.status_label.text)
	donat.health += 30
	ui._process(0.0)
	_check(_benched_out(world.player) and _benched_out(world.party_davor) and world.party_opto == null, "nobody else is on the map: one on one")
	_check(world.area(donat.global_position) == "village" and donat.global_position.distance_to(world.marker("raid_a_party")) < 30.0, "Donat stands on the upper street")
	_check(snoot.global_position.distance_to(world.marker("walk_upper_e")) < 40.0 and snoot._marching(), "Snoot comes along the upper street from the ship's end")
	_check(world._fight_held and not snoot.is_physics_processing(), "the fight waits while the opening scene plays")
	ui._end_scene(Callable())
	_check(not world._fight_held and snoot.is_physics_processing(), "then it starts")
	_check(world.story_status_text().contains("Donat against Snoot"), "the status names the duel")
	for action in ["party_player", "party_second", "party_third", "order_hold", "order_follow"]:
		_press(action)
	_check(world.controlled_actor() == donat and world.party_davor.order == "attack", "in a duel the body keys and Q, R, T do nothing")

	await _check_snoot()

	# Losing: Donat down starts this duel again, with both of them on their feet.
	snoot.take_damage(60, donat.global_position)
	donat.take_damage(99999, snoot.global_position)
	await _frames(3)
	_check(donat.down and world.controlled_actor() == donat and _scene_texts().contains("I hate singers"), "Donat goes down: the player stays in his body, and Davor shouts him up")
	ui._end_scene(Callable())
	await _frames(1)
	snoot = _kiwi("snoot")
	_check(world.raid_part == "snoot" and world.kiwis.size() == 1 and snoot != null and snoot.health == snoot.max_health, "the duel starts again, with Snoot at full health")
	_check(not donat.down and donat.max_health == 160 and donat.health == 160 and world.controlled_actor() == donat, "and Donat up at 160, with the player in his body")
	_check(not _scene_texts().contains("One each") and _scene_texts().contains("A solo!"), "only the duel's opening plays again")
	ui._end_scene(Callable())

	# A load in the duel starts it again.
	donat.health = 100
	snoot.take_damage(80, donat.global_position)
	await _reload_fresh("in Donat's duel")
	await _frames(2)
	donat = world.party_donat
	snoot = _kiwi("snoot")
	_check(world.raid_part == "snoot" and snoot != null and snoot.health == snoot.max_health and world.controlled_actor() == donat, "after a load Donat's duel starts again, with the player in his body")
	_check(donat.max_health == 160 and donat.health == 160 and GameState.health == GameState.max_health, "with everyone at full health, Donat's halved")
	_check(world.kiwi_ship.visible and world.ship_smoke.emitting and not world.ship_battle_open(), "the damaged ship is still on the headland, and the ship battle stays won")
	ui._end_scene(Callable())
	if snoot == null:
		return

	# Won: Snoot runs back to the ship and pays his reward.
	var gold := GameState.gold
	snoot.take_damage(99999, donat.global_position)
	_check(snoot.fleeing and snoot.out_of_reach() and not snoot.is_in_group("damageable"), "beaten, Snoot runs instead of dying")
	_check(GameState.gold == gold + 140, "and pays his 140 (%d)" % (GameState.gold - gold))
	await _frames(2)
	texts = _scene_texts()
	_check(world.has_flag("duel_snoot_won") and texts.contains("My beautiful voice") and texts.contains("Get your breath back"), "the duel is won, and Davor calls up from the square")
	_check(world.leaving_kiwis.has(snoot) and world.kiwis.is_empty(), "Snoot is on his way to the ship")
	ui._end_scene(Callable())
	await get_tree().process_frame

## Davor against Burrow on the square, while Snoot runs back to the ship.
func _check_duel_burrow() -> void:
	var davor := world.party_davor
	var burrow := _kiwi("burrow")
	_check(world.raid_part == "burrow" and world.kiwis.size() == 1 and burrow != null, "then Davor against Burrow on the square")
	if burrow == null:
		return
	_check(_scene_texts().contains("Too loud up there") and _scene_texts().contains("When the ground cracks, jump"), "Burrow opens the duel, and Donat calls to Davor from the upper street")
	_check(world.controlled_actor() == davor and davor.controlled and davor.max_health == 130 and davor.health == 130, "the player is in Davor's body, with halved health: 130 (%d/%d)" % [davor.health, davor.max_health])
	_check(_benched_out(world.player) and _benched_out(world.party_donat), "nobody else is on the map")
	_check(davor.global_position.distance_to(world.marker("raid_b_party")) < 30.0 and burrow.global_position.distance_to(world.marker("raid_b_burrow")) < 40.0 and burrow._label.text.contains("Lv.12"), "on the square, with Burrow (level 12) close by")
	ui._end_scene(Callable())
	_check(world.story_status_text().contains("Davor against Burrow"), "the status names the duel")

	# Snoot keeps running to the ship while the duel goes on.
	var snoot: SkampKiwi = world.leaving_kiwis[0] if not world.leaving_kiwis.is_empty() else null
	_check(snoot != null and snoot.fleeing, "Snoot is still running")
	if snoot != null:
		_hold_all_but(null)
		var start := snoot.global_position
		_check(await _until(func() -> bool: return snoot.gone, 1500), "Snoot runs back to the ship and boards")
		_check(start.distance_to(world.marker("kiwi_ramp")) > snoot.global_position.distance_to(world.marker("kiwi_ramp")), "he ran towards the ramp")
		_release_all()

	# Shift in Davor's body: his leap.
	_hold_all_but(davor)
	var at := _open_spot(davor.global_position, 50.0)
	davor.global_position = at
	davor.facing = Vector2.RIGHT
	_press_in_player("glitch_dash")
	_check(davor.leaping(), "Shift in Davor's body is his leap")
	_check(await _until(func() -> bool: return not davor.leaping(), 120), "and he lands")
	_release_all()

	await _check_burrow()

	# Losing: only Davor's duel starts again; Donat's stays won.
	davor.take_damage(99999, burrow.global_position)
	await _frames(3)
	_check(davor.down and world.controlled_actor() == davor and _scene_texts().contains("Old man! Get up"), "Davor goes down: Donat shouts him up")
	ui._end_scene(Callable())
	await _frames(1)
	burrow = _kiwi("burrow")
	_check(world.raid_part == "burrow" and world.kiwis.size() == 1 and burrow != null and burrow.health == burrow.max_health, "only Davor's duel starts again: Burrow alone, at full health")
	_check(world.has_flag("duel_snoot_won") and not davor.down and davor.max_health == 130 and davor.health == 130 and world.controlled_actor() == davor, "Donat's duel stays won, and Davor is up at 130")
	ui._end_scene(Callable())

	# A load in the duel starts it again. A save from when Opto ran out on the
	# square has him run out again on the rooftops.
	GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + "opto_revealed")
	await _reload("in Davor's duel")
	await _frames(2)
	davor = world.party_davor
	burrow = _kiwi("burrow")
	_check(world.raid_part == "burrow" and world.controlled_actor() == davor and davor.max_health == 130 and davor.health == 130 and burrow != null, "after a load Davor's duel starts again, at 130")
	_check(not world.has_flag("opto_revealed") and world.party_opto == null, "an old save with Opto out before the rooftops has him wait for them")
	ui._end_scene(Callable())
	if burrow == null:
		return

	var gold := GameState.gold
	burrow.take_damage(99999, davor.global_position)
	_check(burrow.fleeing and GameState.gold == gold + 160, "beaten, Burrow runs and pays his 160 (%d)" % (GameState.gold - gold))
	await _frames(2)
	var texts := _scene_texts()
	_check(world.has_flag("duel_burrow_won") and texts.contains("going back to bed") and texts.contains("Up on the roofs"), "the duel is won; Davor knows the kid is on the roofs")
	ui._end_scene(Callable())
	await _frames(2)

func _check_banter() -> void:
	for id: String in ["kiwi_flaps", "kiwi_snoot", "kiwi_burrow", "kiwi_scoot"]:
		_check(SkampKiwi.BANTER.has(id) and SkampKiwi.BANTER[id].size() >= 2, "%s has his banter" % id)
	_check(SkampKiwi.BANTER["kiwi_snoot"].any(func(line: String) -> bool: return line.contains("La")), "Snoot sings")
	_check(SkampKiwi.BANTER["kiwi_flaps"].any(func(line: String) -> bool: return line.to_lower().contains("work")), "Flaps tells them to get back to work")
	var scoot := _kiwi("scoot")
	scoot._banter_wait = 0.0
	scoot.power_state = SmokvaBrawler.Power.NONE
	await _frames(1)
	_check(scoot._shout != null and SkampKiwi.BANTER["kiwi_scoot"].has(scoot._shout.text), "a Kiwi calls out his banter")

## Snoot: the red cone fills with dots on the beat, then eight strikes, then he stands open.
func _check_snoot() -> void:
	var snoot := _kiwi("snoot")
	var donat := world.party_donat
	_hold_all_but(snoot)
	var at := _open_spot(donat.global_position, 40.0)
	snoot.global_position = at + Vector2(-30, 0)
	donat.global_position = at
	await _frames(2)
	snoot._power_cooldown = 0.0
	_check(snoot._try_power(donat) and snoot.power_state == SmokvaBrawler.Power.WARN, "Snoot starts his peck flurry")
	_check(snoot._warning is Node2D and (snoot._warning.get_child(0) as Polygon2D).color.r > 0.9, "a red cone on the ground warns of it")
	_check(snoot.seconds_until_hit(donat) <= SkampKiwi.PECK_BEATS * SkampKiwi.PECK_BEAT_SECONDS, "the cone counts down for anyone in it")
	await _frames(int(SkampKiwi.PECK_BEAT_SECONDS * 4 * 60))
	_check(is_instance_valid(snoot._warning) and snoot._warning.get_child_count() >= 4, "dots light up in the cone on the beat")
	var before := donat.health
	_check(await _until(func() -> bool: return snoot.power_state == SmokvaBrawler.Power.OPEN, 120), "eight strikes, then he stands open")
	_check(snoot._pecks == SkampKiwi.PECK_BEATS and donat.health < before, "the pecks hit Donat in the cone")
	_check(not is_instance_valid(snoot._warning) and snoot._sprite.modulate.b > snoot._sprite.modulate.r, "the cone is gone and he is dimmed while open")
	_check(await _until(func() -> bool: return snoot.power_state == SmokvaBrawler.Power.NONE, 120), "the opening ends")
	donat.health = donat.max_health
	_release_all()

## Scoot: the lime ring speeds up Flaps in it; a hit knocks Scoot's sunglasses off.
func _check_scoot() -> void:
	var scoot := _kiwi("scoot")
	var flaps := _kiwi("flaps")
	_hold_all_but(scoot)
	var at := _open_spot(world.player.global_position, 40.0)
	world.player.global_position = at
	scoot.global_position = at + Vector2(-30, 0)
	flaps.global_position = at + Vector2(-30, 16)
	scoot._shades_hold = 0.0
	await _frames(2)
	scoot._power_cooldown = 0.0
	_check(scoot._try_power(world.player) and scoot.power_state == SmokvaBrawler.Power.WARN and is_instance_valid(scoot._ring), "Scoot whistles and the lime ring grows")
	_check(not SkampKiwi.in_hype(get_tree(), flaps.global_position), "the ring does nothing while it grows")
	await _frames(int(SkampKiwi.HYPE_WARN_SECONDS * 60) + 4)
	_check(scoot.is_in_group("kiwi_hype") and SkampKiwi.in_hype(get_tree(), flaps.global_position), "then it speeds up Flaps in it")
	_check(is_equal_approx(world.movement_factor(flaps.global_position, flaps), SkampKiwi.HYPE_SPEED) and is_equal_approx(world.movement_factor(flaps.global_position, world.player), 1.0), "Flaps walks faster in it; the player does not")
	scoot.take_damage(10, world.player.global_position)
	_check(not scoot.has_shades and not scoot.is_in_group("kiwi_hype") and not is_instance_valid(scoot._ring), "a hit knocks his sunglasses off and the ring stops")
	_check(is_instance_valid(scoot._dropped_shades), "the sunglasses lie on the ground")
	scoot._power_cooldown = 0.0
	_check(not scoot._try_power(world.player), "no ring without his sunglasses")
	_check(await _until(func() -> bool: return scoot.has_shades, 240), "he picks them up again")
	_release_all()

## While it goes badly Opto runs out; from then he fights on his own: key 4 does nothing.
func _check_opto_not_playable() -> void:
	var opto := world.party_opto
	var full := opto.max_health
	_check(not world.party.playable(opto), "Opto is not playable during the raid")
	_press("party_third")
	_check(world.controlled_actor() == world.player and not opto.controlled and opto.max_health == full, "key 4 does nothing during the raid")
	_check(world.story_status_text().contains("Opto fights on his own") and not world.story_status_text().contains("1-4"), "the status says he fights on his own")

## After he has joined: key 4, Space for the ring and Shift for the shield.
## A Kiwi dummy stands in for an enemy.
func _check_opto_controlled() -> void:
	var opto := world.party_opto
	var burrow := SkampKiwi.create("burrow", opto.global_position)
	world.actors_root.add_child(burrow)
	burrow.set_physics_process(false)
	_hold_all_but(null)
	opto.set_physics_process(true)
	opto.ring_cooldown = 0.0
	opto.shield_cooldown = 0.0
	var full := opto.max_health
	_press("party_third")
	_check(world.controlled_actor() == opto and opto.controlled, "key 4 puts the player in Opto's body")
	_check(full == 120 and opto.max_health == 60, "with half his health, like Donat and Davor: 120 on his own, 60 controlled (%d, %d)" % [full, opto.max_health])
	_check(world.story_status_text().contains("Opto's"), "the status says whose body")
	var at := _open_spot(opto.global_position, 50.0)
	opto.global_position = at
	burrow.global_position = at + Vector2(30, 0)
	await _frames(2)
	var burrow_health := burrow.health
	_press_in_player("attack")
	_check(opto.casting == "ring" and is_instance_valid(opto._cast_fx), "Space: the ring's warning shows round him first")
	_check(burrow.health == burrow_health, "nothing is hit during the warning")
	await _frames(int(OptoFighter.RING_WARN_SECONDS * 60) + 4)
	_check(opto.casting == "" and burrow.health < burrow_health, "then the ring bursts out and hits Burrow")
	_check(burrow.global_position.x > at.x + 30.0, "and throws him back")
	_check(opto.ring_cooldown > 0.0 and not opto.ring_ready(), "the ring cools down")
	_press_in_player("attack")
	_check(opto.casting == "", "Space while it cools down is a boat hook strike")
	_press_in_player("glitch_dash")
	_check(opto.casting == "shield" and is_instance_valid(opto._cast_fx), "Shift: the shield's warning grows first")
	_check(get_tree().get_nodes_in_group("opto_shield").is_empty(), "no shield yet during the warning")
	await _frames(int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 4)
	_check(get_tree().get_nodes_in_group("opto_shield").size() == 1 and OptoFighter.shielded(opto), "then the bubble stands round him")
	var health := opto.health
	opto.take_damage(30, opto.global_position + Vector2(10, 0))
	_check(opto.health == health, "inside it he takes no damage")
	_check(not opto.raise_shield(), "the shield cools down")
	_check(await _until(func() -> bool: return get_tree().get_nodes_in_group("opto_shield").is_empty(), int(OptoFighter.SHIELD_SECONDS * 60) + 30), "the bubble fades after a while")
	_press("party_player")
	_check(world.controlled_actor() == world.player and opto.max_health == full, "back in their own body; Opto has his full health again")
	burrow.queue_free()
	_release_all()

## On his own: the shield for the player hurt nearby, the ring for two enemies.
func _check_opto_alone() -> void:
	var opto := world.party_opto
	_hold_all_but(null)
	opto.set_physics_process(true)
	var at := _open_spot(opto.global_position, 50.0)
	opto.global_position = at
	world.player.global_position = at + Vector2(16, 0)
	GameState.health = int(GameState.max_health * 0.2)
	opto.shield_cooldown = 0.0
	opto.ring_cooldown = 99.0
	await _frames(2)
	_check(opto.casting == "shield", "Opto raises his shield when the player is hurt next to him")
	await _frames(int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 4)
	_check(OptoFighter.shielded(world.player), "the bubble covers the player")
	for node in get_tree().get_nodes_in_group("opto_shield"):
		node.queue_free()
	GameState.restore_health()
	# Everybody whole: an enemy close to the player he would cover is enough, once it is ready.
	var close := SkampKiwi.create("scoot", at + Vector2(40, 0))
	world.actors_root.add_child(close)
	close.set_physics_process(false)
	opto.health = opto.max_health
	opto.casting = ""
	opto.shield_cooldown = 0.0
	await _frames(2)
	_check(opto.casting == "shield", "and with an enemy close, though nobody is hurt")
	await _frames(int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 4)
	for node in get_tree().get_nodes_in_group("opto_shield"):
		node.queue_free()
	opto.saves_shield = true
	opto.shield_cooldown = 0.0
	await _frames(2)
	_check(opto.casting != "shield", "where the world needs his shield he keeps it")
	opto.saves_shield = false
	close.global_position = at + Vector2(400, 0)
	opto.cancel_cast()
	await _frames(2)
	_check(opto.casting != "shield", "and with nobody near he keeps it too")
	world.actors_root.remove_child(close)
	close.queue_free()
	opto.shield_cooldown = 9.0
	opto.link_cooldown = 9.0
	opto.revive(opto.max_health / 2)
	_check(opto.shield_cooldown > 0.0, "half revived in a fight, his powers go on cooling down")
	opto.revive(opto.max_health)
	_check(opto.shield_cooldown == 0.0 and opto.link_cooldown == 0.0, "a fight or a new try starts with his powers ready")
	# Two enemies inside the ring.
	var dummies: Array[SkampKiwi] = []
	for kind in ["scoot", "snoot"]:
		var dummy := SkampKiwi.create(kind, at + Vector2(-24 if kind == "scoot" else 24, 8))
		world.actors_root.add_child(dummy)
		dummy.set_physics_process(false)
		dummies.append(dummy)
	for kiwi in world.kiwis:
		kiwi.global_position = at + Vector2(200, 0)
	opto.ring_cooldown = 0.0
	opto.shield_cooldown = 99.0
	await _frames(2)
	_check(opto.casting == "ring", "with two enemies close he uses the ring")
	await _frames(int(OptoFighter.RING_WARN_SECONDS * 60) + 4)
	_check(dummies.all(func(dummy: SkampKiwi) -> bool: return dummy.health < dummy.max_health), "the ring hits both")
	for dummy in dummies:
		world.actors_root.remove_child(dummy)
		dummy.queue_free()
	opto.ring_cooldown = 0.0
	await _frames(3)
	_check(opto.casting == "", "with one enemy far off he keeps the ring")
	_release_all()

## Burrow: down into the ground, a mound towards Davor, red cracks, then he bursts up.
func _check_burrow() -> void:
	var burrow := _kiwi("burrow")
	var davor := world.party_davor
	_hold_all_but(burrow)
	var at := _open_spot(world.marker("raid_b_party"), 90.0)
	burrow.global_position = at + Vector2(-80, 0)
	davor.global_position = at
	await _frames(2)
	burrow._power_cooldown = 0.0
	burrow.power_state = SmokvaBrawler.Power.NONE
	_check(burrow._try_power(davor) and burrow._dig_stage == "dive", "Burrow digs in")
	_check(await _until(func() -> bool: return burrow._dig_stage == "under", 60), "and goes under")
	_check(not burrow._sprite.visible and not burrow.is_in_group("damageable") and burrow.out_of_reach() and is_instance_valid(burrow._mound), "under the ground only a mound of dirt shows, and nothing reaches him")
	var start := burrow.global_position
	_check(await _until(func() -> bool: return burrow._dig_stage == "cracks", 240), "the mound reaches Davor and red cracks open")
	_check(burrow.global_position.distance_to(davor.global_position) < start.distance_to(davor.global_position), "the mound moved towards him")
	_check(is_instance_valid(burrow._warning) and burrow.seconds_until_hit(davor) <= SkampKiwi.CRACK_SECONDS, "the cracks warn of the burst")
	var before := davor.health
	_check(await _until(func() -> bool: return burrow._dig_stage == "" and burrow.power_state == SmokvaBrawler.Power.OPEN, 90), "he bursts up and stands open")
	_check(davor.health < before and burrow._sprite.visible and burrow.is_in_group("damageable") and burrow._label.visible, "the burst hits, and he is back above ground with his label")
	_check(await _until(func() -> bool: return burrow.power_state == SmokvaBrawler.Power.NONE, 120), "the opening ends")
	davor.health = davor.max_health
	_release_all()

## The player alone against Flaps and Scoot on the rooftops, then with Opto.
func _check_raid_roofs() -> void:
	_check(world.raid_part == "roofs" and world.area() == "roofs", "last, the fight on the rooftops")
	# A save from when the raid was the square and the roofs loads here too.
	for flag in ["duel_snoot_won", "duel_burrow_won"]:
		GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + "square_won")
	await _reload_fresh("with an old save past the square")
	await _frames(2)
	_check(world.raid_part == "roofs" and world.has_flag("duel_snoot_won") and world.has_flag("duel_burrow_won") and not world.has_flag("square_won"), "an old save with the square won loads into the fight on the roofs")
	var flaps := _kiwi("flaps")
	var scoot := _kiwi("scoot")
	_check(world.area() == "roofs" and world.kiwis.size() == 2 and flaps != null and scoot != null, "on the rooftops Flaps and Scoot wait together")
	if flaps == null or scoot == null:
		return
	var texts := _scene_texts()
	_check(texts.contains("Sugar, you made my boys look bad") and texts.contains("Two on one!"), "Flaps calls the player sugar, and Scoot cheers: two on one")
	_check(flaps._label.text.contains("Lv.13") and scoot._label.text.contains("Lv.10"), "level labels: Flaps 13, Scoot 10")
	_check(world.controlled_actor() == world.player and world.player.visible and world.duellist == null, "the player is in their own body")
	_check(not GameState.player_body_doubled() and GameState.health == GameState.max_health, "with their own health, full")
	_check(_benched_out(world.party_donat) and _benched_out(world.party_davor) and world.party_opto == null and not world.has_flag("opto_revealed"), "alone: Donat and Davor are down in the street, and Opto is not out yet")
	_check(world._fight_held, "the fight waits for the scene")
	ui._end_scene(Callable())
	_check(not world._fight_held and flaps.is_physics_processing() and scoot.is_physics_processing(), "then both Kiwis fight at once")
	var status := world.story_status_text()
	_check(status.contains("Flaps") and status.contains("Scoot"), "the status names both")
	for action in ["party_first", "party_second", "party_third"]:
		_press(action)
	_check(world.controlled_actor() == world.player, "keys 2, 3 and 4 do nothing on the roofs")

	await _check_banter()
	await _check_scoot()
	await _check_flaps()

	# Going badly: the player below REVEAL_SHARE, and Opto runs out.
	world.raid_time = 0.0
	GameState.health = int(GameState.max_health * 0.3)
	_check(world._someone_low(), "the player below 40% counts as going badly")
	await _frames(2)
	var opto := world.party_opto
	_check(world.has_flag("opto_revealed") and is_instance_valid(opto) and opto.visible and opto.is_in_group("party_target"), "Opto runs out onto the roofs")
	if not is_instance_valid(opto):
		return
	texts = _scene_texts()
	_check(texts.contains("Get off my roof!") and texts.contains("Yellow light") and texts.contains("ring"), "his shield and his ring, in the scene")
	_check(get_tree().get_nodes_in_group("opto_shield").size() == 1, "a yellow shield bubble over everyone near him")
	_check(world.party.companions.size() == 3 and world.party.companions[2] == opto and opto.order == "attack", "he joins the party as the fourth body, and fights")
	_check(world.area(opto.global_position) == "roofs" and _benched_out(world.party_donat) and _benched_out(world.party_davor), "on the roofs; Donat and Davor stay in the street")
	_check(world.kiwis.size() == 2 and world.kiwis.all(func(kiwi: SkampKiwi) -> bool: return not kiwi.fleeing), "two on two: the player and Opto against Flaps and Scoot")
	world.player.global_position = opto.global_position + Vector2(6, 0)
	world.player._invulnerability = 0.0
	var health := GameState.health
	world.player.take_damage(20)
	_check(GameState.health == health, "nobody inside the bubble takes damage")
	ui._end_scene(Callable())
	_check(not world._fight_held, "the fight goes on")
	for node in get_tree().get_nodes_in_group("opto_shield"):
		node.queue_free()
	GameState.restore_health()
	await _frames(1)
	_check_opto_not_playable()
	await _check_opto_alone()

	# Losing on the roofs starts that fight again, and Opto waits to run out again.
	for node in get_tree().get_nodes_in_group("opto_shield"):
		node.queue_free()
	await _frames(1)
	world.player._invulnerability = 0.0
	world.player.damage_scale = 1.0
	world.player.take_damage(99999)
	await _frames(3)
	_check(GameState.health >= 1 and _scene_texts().contains("whole sky is feathers") and _scene_texts().contains("Get up"), "a knock-out: Davor shouts up from the street")
	ui._end_scene(Callable())
	await _frames(1)
	flaps = _kiwi("flaps")
	_check(world.raid_part == "roofs" and world.kiwis.size() == 2 and flaps != null and flaps.health == flaps.max_health and GameState.health == GameState.max_health, "the fight on the roofs starts again, everyone at full health")
	_check(world.has_flag("duel_snoot_won") and world.has_flag("duel_burrow_won") and _benched_out(opto) and not world._opto_out, "the duels stay won, and Opto waits to run out again")
	ui._end_scene(Callable())
	# The timer: REVEAL_SECONDS into the fight he comes out anyway.
	world.raid_time = SkampWorld.REVEAL_SECONDS
	await _frames(2)
	_check(world._opto_out and opto.visible and opto.is_in_group("party_target"), "REVEAL_SECONDS into the fight Opto runs out anyway")
	_check(_scene_texts().contains("Again!") and not _scene_texts().contains("Get off my roof!"), "a shorter scene the second time")
	ui._end_scene(Callable())
	for node in get_tree().get_nodes_in_group("opto_shield"):
		node.queue_free()

	# A load on the roofs starts the fight again, with Opto in the party.
	await _reload_fresh("on the roofs")
	await _frames(2)
	_check(world.raid_part == "roofs" and world.kiwis.size() == 2 and world.has_flag("opto_revealed") and is_instance_valid(world.party_opto) and _benched_out(world.party_opto), "after a load the fight on the roofs starts again, Opto waiting to run out")
	ui._end_scene(Callable())

	# Scoot beaten pays his reward; Flaps fights on.
	_hold_all_but(null)
	scoot = _kiwi("scoot")
	flaps = _kiwi("flaps")
	var gold := GameState.gold
	scoot.take_damage(99999, world.player.global_position)
	await _frames(2)
	_check(scoot.fleeing and GameState.gold == gold + 110, "beaten, Scoot runs and pays his 110 (%d)" % (GameState.gold - gold))
	_check(world.raid_part == "roofs" and not world.has_flag("kiwis_fled"), "Flaps fights on")

	# Beaten, Flaps flies off and the Kiwis get away.
	gold = GameState.gold
	flaps.set_physics_process(true)
	flaps._evade_pause = 99.0
	flaps._evade_left = 0.0
	flaps.take_damage(99999, world.player.global_position)
	_release_all()
	_check(flaps.fleeing and GameState.gold == gold + 200, "Flaps is beaten and pays his 200 (%d)" % (GameState.gold - gold))
	await _frames(2)
	texts = _scene_texts()
	_check(texts.contains("Sugar, we're leaving!") and texts.contains("Julius will hear about this."), "Flaps: \"Sugar, we're leaving!\" and \"Julius will hear about this.\"")
	_check(texts.contains("battered bird ship") and texts.contains("lifts off"), "the battered ship takes off")
	_check(world.has_flag("kiwis_fled"), "the Kiwis have fled")
	ui._end_scene(Callable())
	_check(world.kiwis.is_empty() and world.leaving_kiwis.is_empty() and get_tree().get_nodes_in_group("skamp_kiwi").is_empty(), "no Kiwi is left in Skamp")
	_check(world.raid_part == "" and world.party_donat.visible and world.party_davor.visible and world.controlled_actor() == world.player, "the whole party is back together")
	_check(world.light.color == SkampWorld.EVENING_LIGHT, "evening")
	var under_ship := (world.marker("kiwi_ship_top_left") + world.marker("kiwi_ship_bottom")) * 0.5
	_check(world.tiled_loader.is_walkable_position(under_ship), "the headland is open again")
	_check(await _until(func() -> bool: return not world.kiwi_ship.visible, 200), "the ship is gone")
	_check(world.villagers.values().all(func(villager: Node2D) -> bool: return villager.visible), "the villagers come out again")
	await _check_julius()
	_check(world.story_status_text().contains("Dalibor"), "the status sends the party to Dalibor")
	world.veki.interact(world.player)
	_check(ui._scene_choices.is_empty() and _scene_texts().contains("Dalibor"), "Veki waits for Dalibor's word")
	ui.cancel_scene()
	gold = GameState.gold
	world.party_opto.health = 87
	await _reload("after the Kiwis fled")
	await _frames(2)
	_check(world.has_flag("kiwis_fled") and not world.kiwi_ship.visible and world.light.color == SkampWorld.EVENING_LIGHT, "after a load the Kiwis are still gone, in the evening")
	_check(not ui.scene_playing() and not world.julius.visible and GameState.gold == gold, "after a load Julius does not come again, and pays nothing more")
	_check(is_instance_valid(world.party_opto) and world.party.companions.size() == 3 and world.party_opto.health == 87, "after a load Opto is still in the party, with the health he had (%d)" % (world.party_opto.health if is_instance_valid(world.party_opto) else -1))
	_press("party_third")
	_check(world.controlled_actor() == world.player and not world.party_opto.controlled, "key 4 does nothing until he joins")

## Flaps: eggs, his Glitch Combo, his glide and his Glitch Evade.
func _check_flaps() -> void:
	var flaps := _kiwi("flaps")
	_hold_all_but(flaps)
	GameState.restore_health()
	var at := _open_spot(world.marker("raid_c_flaps"), 50.0)
	flaps.global_position = at + Vector2(-70, 0)
	world.player.global_position = at
	await _frames(2)
	# Eggs: red circles, gold eggs, sticky yolk.
	flaps._glide_cooldown = 99.0
	flaps._combo_cooldown = 99.0
	flaps._egg_cooldown = 0.0
	flaps._power_cooldown = 0.0
	_check(flaps._try_power(world.player) and flaps._flaps_power == "eggs", "Flaps lobs eggs")
	var eggs := get_tree().get_nodes_in_group("skamp_egg")
	_check(eggs.size() == SkampKiwi.EGG_COUNT, "a red circle for each egg first")
	world.player._invulnerability = 0.0
	var before := GameState.health
	_check(await _until(func() -> bool: return get_tree().get_nodes_in_group("skamp_egg").is_empty(), 120), "the eggs fall")
	_check(GameState.health < before, "an egg on the player hurts")
	_check(SkampKiwi.in_yolk(get_tree(), world.player.global_position) and is_equal_approx(world.movement_factor(world.player.global_position, world.player), SkampWorld.YOLK_SLOW), "the yolk slows whoever stands in it")
	_check(await _until(func() -> bool: return flaps.power_state == SmokvaBrawler.Power.OPEN, 60), "he stands open after the eggs")
	await _until(func() -> bool: return flaps.power_state == SmokvaBrawler.Power.NONE, 120)
	for yolk in get_tree().get_nodes_in_group("skamp_yolk"):
		yolk.queue_free()

	# Glitch Combo: a line of five circles, the eggs falling in order.
	flaps.glitch_meter = float(GameData.GLITCH["meter_max"])
	flaps._combo_cooldown = 0.0
	flaps._power_cooldown = 0.0
	var meter := flaps.glitch_meter
	_check(flaps._try_power(world.player) and flaps._flaps_power == "combo", "Flaps uses his Glitch Combo")
	_check(is_equal_approx(flaps.glitch_meter, meter - float(GameData.GLITCH["combo_cost"])), "it uses his glitch meter")
	var line := get_tree().get_nodes_in_group("skamp_egg")
	_check(line.size() == SkampKiwi.COMBO_EGGS, "five red circles")
	var in_order := true
	for i in range(1, line.size()):
		in_order = in_order and (line[i] as SkampKiwi.EggDrop).left > (line[i - 1] as SkampKiwi.EggDrop).left
	_check(in_order, "the eggs fall one after another")
	var direction := ((line[line.size() - 1] as Node2D).global_position - (line[0] as Node2D).global_position).normalized()
	var straight := true
	for drop: Node2D in line:
		var offset := drop.global_position - (line[0] as Node2D).global_position
		straight = straight and absf(offset.cross(direction)) < 1.0
	_check(straight, "in a line towards the target")
	_check(await _until(func() -> bool: return flaps.power_state == SmokvaBrawler.Power.OPEN, 120), "then he stands open")
	await _until(func() -> bool: return flaps.power_state == SmokvaBrawler.Power.NONE, 120)
	for yolk in get_tree().get_nodes_in_group("skamp_yolk"):
		yolk.queue_free()

	# Glide: up in the air only his shadow is on the ground; swords miss, arrows hit.
	flaps._glide_cooldown = 0.0
	flaps._combo_cooldown = 99.0
	flaps._power_cooldown = 0.0
	flaps.global_position = at + Vector2(-40, 0)
	_check(flaps._try_power(world.player) and flaps._flaps_power == "glide" and flaps.power_state == SmokvaBrawler.Power.WARN, "Flaps spreads his coat to glide")
	# His eggs keep falling while he glides; the player is not to be knocked out here.
	world.player.damage_scale = 0.0
	_check(await _until(func() -> bool: return flaps.airborne, 60), "and takes off")
	await _frames(24)
	_check(flaps._shadow.visible and flaps._sprite.position.y < flaps._sprite_rest().y - 10.0 and flaps.out_of_reach(), "only his shadow is on the ground")
	var health := flaps.health
	flaps._evade_pause = 99.0
	flaps.take_damage(40, world.player.global_position)
	_check(flaps.health == health, "a sword cannot reach him up there")
	var arrow := Projectile.new()
	arrow.configure(flaps.global_position + Vector2(4, 0), Vector2.LEFT, 0, 0.0, 10.0, true)
	arrow.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(arrow)
	flaps.take_damage(40, arrow.global_position)
	_check(flaps.health < health, "an arrow can")
	arrow.queue_free()
	_check(await _until(func() -> bool: return not flaps.airborne, int(SkampKiwi.GLIDE_SECONDS * 60) + 30), "he lands")
	_check(flaps.power_state == SmokvaBrawler.Power.OPEN and flaps._power_time > SkampKiwi.GLIDE_REST_SECONDS - 0.2, "and rests on the ground, open")
	await _until(func() -> bool: return flaps.power_state == SmokvaBrawler.Power.NONE, 200)
	for node in get_tree().get_nodes_in_group("skamp_egg") + get_tree().get_nodes_in_group("skamp_yolk"):
		node.queue_free()
	world.player.damage_scale = 1.0
	GameState.restore_health()

	# Glitch Evade: now and then a blow passes through him.
	var evaded := false
	for i in 60:
		flaps.glitch_meter = float(GameData.GLITCH["meter_max"])
		flaps._evade_pause = 0.0
		flaps._evade_left = 0.0
		var hp := flaps.health
		flaps.take_damage(5, world.player.global_position)
		if flaps.health == hp and flaps.evading():
			evaded = flaps.glitch_meter < float(GameData.GLITCH["meter_max"])
			break
	_check(evaded, "a blow passes through Flaps with his Glitch Evade, using his meter")
	flaps._end_evade()
	GameState.restore_health()
	_release_all()

# ---------- 7. Julius on the square ----------

func _check_julius() -> void:
	var texts := _scene_texts()
	_check(ui.scene_playing() and texts.contains("cyan and magenta bands") and texts.contains("cream suit"), "as the Kiwis' ship leaves, Julius steps out of cyan and magenta bands on the square")
	_check(world.julius.visible and world.julius.global_position.distance_to(SkampWorld.JULIUS_SPOT) < 20.0 and world.controlled_actor().global_position.distance_to(SkampWorld.SQUARE_PARTY) < 30.0, "he stands on the square, facing the party")
	_check(world.julius_body.visible and world.julius_fx.visible and world.julius_fx.frame == 3, "he stands with glitch dots at his feet")
	_check(texts.contains("They were cheap") and texts.contains("Hacker Lord") and texts.contains("Eight thousand") and texts.contains("Keep it"), "he calls the Kiwis cheap, Donat knows him as the Hacker Lord, and he tosses Donat a purse")
	_check(texts.contains("posters quietly go away") and texts.contains("We don't work for you") and texts.contains("offer stays open"), "his offer, Davor's no, and the offer stays open")
	_check(texts.contains("the boy with the light. Interesting.") and not texts.contains("Kristof"), "he notices Opto's light, and says nothing of his father")
	_check(not world.has_flag("julius_met"), "the flag waits for the end of the scene")

	# A load during the scene plays it again.
	var gold := GameState.gold
	await _reload("while Julius talks")
	await _frames(2)
	_check(ui.scene_playing() and _scene_texts().contains("cream suit") and world.julius.visible and GameState.gold == gold, "after a load Julius comes again, and has paid nothing yet")
	_check(not world.julius_body.visible and world.julius_fx.frame == 3, "his arrival starts with the dots")
	_check(await _until(func() -> bool: return world.julius_body.visible, 60), "then his body shows")
	ui.cancel_scene()
	world.move_player(world.marker("kitchen_door_at"))
	world._check_kitchen()
	_check(world.area() == "kitchen" and not ui.scene_playing() and not world.has_flag("opto_joined"), "the evening waits for Julius")
	world.julius_scene()
	_check(ui.scene_playing() and world.area() == "village", "his scene starts again on the square")

	ui._end_scene(Callable())
	_check(world.has_flag("julius_met") and GameState.gold == gold + SkampWorld.JULIUS_PURSE, "the purse is the party's: 200 gold")
	_check(_scene_texts().contains("he is gone") and _scene_texts().contains("Back to the kitchen"), "he teleports out, and Davor sends the party to the kitchen")
	_check(not world.julius_body.visible and world.julius_fx.frame == 0, "his leaving starts with his body cut into bands")
	_check(await _until(func() -> bool: return not world.julius.visible, 60), "then he is gone")
	ui._end_scene(Callable())
	world.julius_scene()
	_check(not ui.scene_playing() and GameState.gold == gold + SkampWorld.JULIUS_PURSE, "the scene plays once")

	# Saves made before his visit was added and past the evening skip it.
	GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + "julius_met")
	GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + "opto_joined")
	world._update_old_flags()
	_check(world.has_flag("julius_met"), "an old save past the evening counts Julius's visit as seen")
	world.julius_scene()
	_check(not ui.scene_playing(), "and his scene does not play")
	GameState.defeated_persistent_enemies.erase(SkampWorld.FLAG_PREFIX + "opto_joined")

# ---------- 9. The evening in the kitchen ----------

func _check_evening() -> void:
	world.move_player(world.marker("opto_stairs_at"))
	world._spots["opto_stairs"].interact(world.player)
	await _frames(3)
	var texts := _scene_texts()
	_check(texts.contains("Kristof's son") and texts.contains("leaders of the Old Republic") and texts.contains("runs in a family"), "Dalibor: Opto is Kristof's son, and the power runs in that family")
	_check(texts.contains("saw you") and texts.contains("People will come for you"), "everyone saw it, so people will come for him")
	_check(texts.contains("Take him with you"), "Dalibor asks the party to take Opto")
	_check(world.has_flag("opto_joined"), "Opto joins")
	ui._end_scene(Callable())
	_check(world.dalibor.global_position == world.marker("dalibor_lasta"), "Dalibor goes to the Lasta to say goodbye")
	_check(world.story_status_text().contains("Lasta"), "the status sends the party to the Lasta")
	await _reload_fresh("after Opto joined")
	_check(world.has_flag("opto_joined") and is_instance_valid(world.party_opto) and world.party.companions.size() == 3, "after a load Opto is in the party")
	await _frames(2)
	_check(not _scene_texts().contains("Kristof"), "the evening scene does not play again")
	_check(world.party.playable(world.party_opto) and world.story_status_text().contains("Dalibor"), "now he is playable")
	world.move_player(world.marker("raid_b_party"))
	await _frames(2)
	await _check_opto_controlled()
	await _check_feeding()

# ---------- Companions get up only with food ----------

## Donat, Davor and Opto stay down until they are fed, from the inventory or
## GameState.feed_companion, and their health is saved.
func _check_feeding() -> void:
	var bodies := {"donat": world.party_donat, "davor": world.party_davor, "opto": world.party_opto}
	var at := _open_spot(world.player.global_position, 40.0)
	world.player.global_position = at
	for id: String in bodies:
		var body: RaidSoldier = bodies[id]
		_check(body.get_up_seconds == 0.0 and GameState.companion_node(id) == body, "%s has no get-up timer, and food finds him" % body.soldier_name)
		body.global_position = at + Vector2(12, 0)
		body.knock_down()
	await _frames(300)
	_check(bodies.values().all(func(body: RaidSoldier) -> bool: return body.down), "five seconds later all three are still down")
	_check(str(GameState.wounded_companions()) == str(["donat", "davor", "opto"]), "all three can be fed (%s)" % [GameState.wounded_companions()])

	# The inventory: a button for each companion who is down or hurt.
	var bread := int(GameState.inventory.get("bread", 0))
	GameState.add_item("bread", 5)
	ui.open_inventory()
	await get_tree().process_frame
	var view := ui.inventory_panel
	view._select("bread")
	await get_tree().process_frame
	var gives := _give_buttons(view)
	_check(gives.size() == 3 and gives.all(func(button: Button) -> bool: return button.text.contains("down")), "with bread selected, the inventory shows each companion who is down (%s)" % [gives.map(func(button: Button) -> String: return button.text)])
	_check(not gives.is_empty() and gives[0].tooltip_text == "Give to Donat (down)", "each button says who gets the food")
	if not gives.is_empty():
		gives[0].pressed.emit()
	var donat := world.party_donat
	_check(not donat.down and donat.health == 320 / 4 + 6, "fed bread, Donat gets up with a quarter of his health and the bread's 6 (%d)" % donat.health)
	_check(GameState.feed_companion("davor", "bread") and GameState.feed_companion("opto", "bread"), "Davor and Opto eat too")
	_check(not world.party_davor.down and world.party_davor.health == 260 / 4 + 6 and not world.party_opto.down and world.party_opto.health == 120 / 4 + 6, "and get up the same way (%d, %d)" % [world.party_davor.health, world.party_opto.health])
	_check(GameState.feed_companion("davor", "bread") and world.party_davor.health == 260 / 4 + 12, "food heals a companion who is only hurt")
	world.party_opto.health = world.party_opto.max_health
	_check(not GameState.feed_companion("opto", "bread"), "a companion at full health is not fed")
	_check(int(GameState.inventory.get("bread", 0)) == bread + 1, "each meal took one bread")
	view.refresh()
	view._select("bread")
	await get_tree().process_frame
	gives = _give_buttons(view)
	_check(gives.size() == 2 and gives[0].text.contains("86/320") and gives[1].text.contains("77/260"), "the buttons show each hurt companion's health (%s)" % [gives.map(func(button: Button) -> String: return button.text)])
	ui.close_modal()

	# Saved: a load brings back each companion's health, and one saved down stays down.
	world.party_davor.knock_down()
	await _reload_fresh("with Donat hurt and Davor down")
	await _frames(2)
	_check(world.party_donat.health == 86 and GameState.donat_health == 86, "after a load Donat has the health he had (%d)" % world.party_donat.health)
	_check(world.party_davor.down, "and Davor is still down")
	await _frames(120)
	_check(world.party_davor.down, "he does not get up on his own after a load either")
	_check(GameState.feed_companion("davor", "bread") and not world.party_davor.down, "the last bread gets him up")

	# Left far behind while down, a companion is carried back to the meadow.
	var davor := world.party_davor
	davor.knock_down()
	davor.global_position = world.player.global_position + Vector2(600, 0)
	await _frames(2)
	_check(not davor.down and davor.global_position.distance_to(davor.return_point) < 12.0 and davor.health == 260 / 4, "Davor left behind downed is carried back to the arrival point, up with a quarter of his health")
	for body: RaidSoldier in [world.party_donat, world.party_davor, world.party_opto]:
		body.revive(body.max_health)

# ---------- 10. Goodbye by the Lasta ----------

func _check_farewell() -> void:
	world.move_player(world.tiled_loader.nearest_walkable_position(world.marker("lasta_door")))
	world.dalibor.interact(world.player)
	_check(_scene_texts().contains("I'll come back") and _speakers().has("Dalibor") and _speakers().has("Opto"), "Opto says goodbye to Dalibor by the Lasta")
	ui._end_scene(Callable())
	for i in 3:
		await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	_check(smokva != null and GameState.current_planet == "smokva", "the party flies to Smokva")
	_check(GameState.defeated_persistent_enemies.has(SkampWorld.FLAG_PREFIX + "farewell"), "the goodbye is done")
	if smokva == null:
		return
	_check(is_instance_valid(smokva.party_opto) and smokva.party.companions.size() == 3, "Opto travels with the party on Smokva")
	_check(GameState.defeated_persistent_enemies.has(SkampWorld.FLAG_PREFIX + "flight_started"), "the goodbye starts the flight from Skamp")
	await get_tree().process_frame
	_check(smokva.flight() == "skamp" and smokva.area() == "flight" and _scene_texts().contains("Skamp drops away"), "the party is on the Lasta, in flight from Skamp (tests/skamp_flight_smoke.gd covers the training)")
	ui.cancel_scene()
	# The training itself is in skamp_flight_smoke; here it is marked done and Veki lands.
	for id: String in smokva.skamp_flight_drills():
		GameState.defeated_persistent_enemies.append(smokva.drill_flag(id))
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	# The Snow Turtles come before the landing (tests/turtle_boarding_smoke.gd).
	GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "turtles_done")
	smokva.land_on_smokva()
	ui.cancel_scene()
	_check(not smokva.in_flight() and smokva.area() == "yard", "Veki lands on Smokva")
	_check(smokva.story_status_text().contains("Opto"), "the Smokva status mentions him and key 4")
	_press("party_third")
	_check(smokva.controlled_actor() == smokva.party_opto, "key 4 on Smokva puts the player in Opto's body")
	_press("party_player")
	smokva.party_opto.interact(smokva.player)
	_check(ui.scene_playing() and _speakers().has("Opto"), "Opto talks on Smokva")
	ui.cancel_scene()
	smokva = await _reload_smokva("on Smokva with Opto")
	_check(smokva != null and is_instance_valid(smokva.party_opto), "after a load on Smokva Opto is still in the party")
	if smokva == null:
		return
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Skamp") and ui._scene_choices.size() == 2, "Veki's destinations are as before")
	ui._end_scene(ui._scene_choices[0]["action"])
	for i in 3:
		await get_tree().process_frame
	world = game.world as SkampWorld
	_check(world != null and not world.kiwi_ship.visible and world.dalibor.global_position == world.marker("dalibor_yard") and not world.opto.visible, "back on Skamp: no ship, Dalibor home in the yard, Opto in the party")
	if world == null:
		return
	world.veki.interact(world.player)
	_check(ui._scene_choices.size() == 2 and _scene_texts().contains("Smokva"), "on Skamp Veki offers Smokva again")
	ui.cancel_scene()

# ---------- helpers ----------

func _kiwi(kind: String) -> SkampKiwi:
	for kiwi in world.kiwis:
		if is_instance_valid(kiwi) and kiwi.kind() == kind:
			return kiwi
	return null

## Stops every fighter but `keep` (and the player) for a test of one power.
## The companions in the fight stand on the controlled body's spot, so that
## body is the nearest target; those taken off the map stay where they wait.
func _hold_all_but(keep: Node) -> void:
	var at := world.controlled_actor().global_position
	for node in _fighters():
		if node != keep:
			node.set_physics_process(false)
			if node is RaidSoldier and not world._benched.has(node):
				(node as RaidSoldier).global_position = at
	world.set_physics_process(false)

func _release_all() -> void:
	for node in _fighters():
		if not world._benched.has(node):
			node.set_physics_process(true)
	world.set_physics_process(true)

## True when `body` is off the map for the fight going on: unseen, and no Kiwi looks for it.
func _benched_out(body: Node2D) -> bool:
	return is_instance_valid(body) and world._benched.has(body) and not body.visible and not (body is RaidSoldier and body.is_in_group("party_target"))

## The inventory's buttons that give the selected food to a companion.
func _give_buttons(view: Control) -> Array:
	return view.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.tooltip_text.begins_with("Give to") and not button.is_queued_for_deletion())

func _fighters() -> Array:
	var all: Array = []
	for node in world.kiwis:
		if is_instance_valid(node):
			all.append(node)
	for node in world._companions():
		all.append(node)
	return all

## An open place near `at` with room of `room` pixels on each side.
func _open_spot(at: Vector2, room: float) -> Vector2:
	var loader := world.tiled_loader
	for radius in [0.0, 24.0, 48.0, 72.0, 96.0, 140.0, 200.0]:
		for i in 12:
			var spot := loader.nearest_walkable_position(at + Vector2.from_angle(TAU * i / 12.0) * radius)
			if not spot.is_finite() or world.area(spot) != world.area(at):
				continue
			var open := true
			for side in [Vector2(room, 0), Vector2(-room, 0), Vector2(0, room * 0.5), Vector2(0, -room * 0.5)]:
				open = open and loader.is_walkable_position(spot + side)
			if open:
				return spot
	return loader.nearest_walkable_position(at)

func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	world_node()._unhandled_input(event)

func _press_in_player(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	world_node().player._unhandled_input(event)

func world_node() -> GameWorld:
	return game.world as GameWorld

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

func _reload(label: String) -> void:
	ui.cancel_scene()
	world.capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	_check(game._load_saved_game(), "loading the save made " + label)
	world = game.world as SkampWorld
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world != null, "on Skamp after loading the save made " + label)

## The same, but the load builds Skamp anew: the save is loaded from Smokva.
func _reload_fresh(label: String) -> void:
	ui.cancel_scene()
	world.capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	var old := world
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	ui.cancel_scene()
	_check(game._load_saved_game(), "loading the save made %s, from Smokva" % label)
	world = game.world as SkampWorld
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world != null and world != old, "a new Skamp after loading the save made " + label)

func _reload_smokva(label: String) -> SmokvaWorld:
	ui.cancel_scene()
	(game.world as GameWorld).capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	_check(game._load_saved_game(), "loading the save made " + label)
	await get_tree().process_frame
	ui.cancel_scene()
	return game.world as SmokvaWorld

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _speakers() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> String: return String(line.get("speaker", "")))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Skamp story smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
