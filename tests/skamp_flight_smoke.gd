extends Node

## The flight from Skamp to Smokva after Opto's goodbye: the party starts in
## the Lasta's control room, Davor trains Opto on the top deck with the player
## in Opto's body, and Veki lands only after all three drills. Covers each
## drill finishing, a bolt on Veki starting the walk again, the shield moving
## with Opto, the wrong ring not counting, the Golden Armor (armor 10 for 6 s,
## its timing, and Davor's line about Opto's father), the shield and the armor
## never up together, X, C, Space and Shift in Opto's body before and after the
## training, his powers on his own, a load in the middle of a drill, saves
## from before the training was in the game, and the landing. It also writes
## paprika_save.skamp_flight.json, a save at the start of the flight, next to
## the save in the test's own save directory.

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Skamp flight tests require an isolated save directory")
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
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning"]:
		GameState.defeated_persistent_enemies.append(flag)
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met", "opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()

	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null, "the Lasta leaves Skamp for Smokva")
	if smokva == null:
		_finish()
		return
	await _check_start()
	_check_old_powers()
	await _check_moving_shield()
	await _check_load_mid_drill()
	await _check_two_rings()
	await _check_golden_armor()
	await _check_trained_powers()
	await _check_ai()
	await _check_landing()
	await _check_old_saves()
	_finish()

# ---------- the start of the flight ----------

func _check_start() -> void:
	await get_tree().process_frame
	_check(smokva.flight() == "skamp" and smokva.in_flight() and smokva.area() == "flight", "the party starts in the Lasta's control room, in flight")
	_check(smokva.location_title().contains("IN FLIGHT"), "the title says the Lasta is in flight")
	_check(is_instance_valid(smokva.party_opto) and smokva.party.companions.size() == 3 and smokva.area(smokva.party_opto.global_position) == "flight", "Opto is aboard with Donat and Davor")
	_check(_scene_texts().contains("Skamp drops away") and _speakers().has("Davor") and _speakers().has("Opto") and smokva.skamp_flight_flag("seen"), "the flight starts with a short scene")
	ui.cancel_scene()
	_check(smokva.story_status_text().contains("Train with Davor"), "the status sends the player to Davor")
	# A save at the start of the flight, for playing it by hand.
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving at the start of the flight")
	var copy := ProjectSettings.globalize_path("user://paprika_save.skamp_flight.json")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH), copy) == OK, "the start of the flight is kept as paprika_save.skamp_flight.json")
	smokva = await _reload("at the start of the flight")
	await get_tree().process_frame
	_check(smokva.flight() == "skamp" and smokva.area() == "flight" and not ui.scene_playing(), "a load at the start stays in flight and does not replay the scene")
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Use it") and ui._scene_choices.is_empty(), "Veki does not land before the training")
	ui.cancel_scene()
	smokva.party_donat.interact(smokva.player)
	_check(ui.scene_playing() and _speakers().has("Donat") and ui._scene_choices.is_empty(), "Donat has no drills on this flight")
	ui.cancel_scene()
	smokva.party_opto.interact(smokva.player)
	_check(ui.scene_playing() and _speakers().has("Opto"), "Opto talks in flight")
	ui.cancel_scene()

## Before the training: Space is the large ring, Shift the shield that stays put, X and C do nothing.
func _check_old_powers() -> void:
	var opto := smokva.party_opto
	_check(not OptoFighter.trained(), "Opto is not trained yet")
	_press("party_third")
	_check(smokva.controlled_actor() == opto, "4 puts the player in Opto's body")
	_press_player("glitch_combo")
	_check(opto.casting == "" and opto.ring_cooldown == 0.0, "X does nothing before the training")
	_press_player("glitch_evade")
	_check(not opto.golden(), "C does nothing before the training")
	_press_player("attack")
	_check(opto.casting == "ring", "Space is the large ring before the training")
	opto.cancel_cast()
	opto.ring_cooldown = 0.0
	_press("party_player")

# ---------- 1. the moving shield ----------

func _check_moving_shield() -> void:
	var opto := smokva.party_opto
	var training := smokva.training
	smokva.party_davor.interact(smokva.player)
	var labels := ui._scene_choices.map(func(choice: Dictionary) -> String: return String(choice["label"]))
	_check(labels == ["Moving shield", "Two rings", "Golden Armor", "Not now"], "Davor offers his three drills (%s)" % [labels])
	_check(_pick("Moving shield") and training.drill == "moving_shield", "the moving shield drill starts")
	_check(smokva.area() == "deck" and smokva.controlled_actor() == opto, "the drill is on the top deck, in Opto's body")
	_check(smokva.area(smokva.veki.global_position) == "deck" and smokva.veki.global_position.distance_to(opto.global_position) < 20.0, "Veki stands next to Opto")
	var start := smokva.tiled_loader.nearest_walkable_position(LastaTraining.WALK_FROM)
	var end := smokva.tiled_loader.nearest_walkable_position(LastaTraining.WALK_TO)
	_check(start.is_finite() and end.is_finite() and start.distance_to(LastaTraining.WALK_FROM) < 10.0 and end.distance_to(LastaTraining.WALK_TO) < 10.0 and smokva.area(start) == "deck" and smokva.area(end) == "deck", "both ends of the walk are on the deck")
	_check(smokva.tiled_loader.get_walk_path(start, end).size() > 1, "the walk can be made")
	# Without the shield a bolt reaches Veki and the walk starts again.
	var hit := false
	for frame in 300:
		opto.global_position = opto.global_position.move_toward(end, 0.5)
		await get_tree().physics_frame
		if opto.global_position.distance_to(start) < 2.0 and frame > 10:
			hit = true
			break
	_check(hit and training.drill == "moving_shield" and not smokva.drill_done("moving_shield"), "a bolt that reaches Veki starts the walk again")
	_check(GameState.health > 0 and opto.health == opto.max_health, "the bolts hurt nobody")
	# With the shield up the bolts stop at the bubble.
	_press_player("glitch_dash")
	_check(opto.casting == "shield", "Shift raises the shield")
	await _frames(int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 4)
	_check(opto.shield_up() and is_equal_approx(opto.speed, OptoFighter.SPEED_OPTO * OptoFighter.SHIELD_SPEED_SHARE), "the shield is up and Opto walks at 70% speed")
	var walked := 0
	while training.drill == "moving_shield" and walked < 400:
		opto.global_position = opto.global_position.move_toward(end, opto.speed / 60.0)
		await get_tree().physics_frame
		walked += 1
		if walked == 40:
			_check(opto.shield_up() and opto.moving_shield.global_position.distance_to(opto.global_position) < 2.0, "the shield moves with Opto")
			_check(smokva.veki.global_position.distance_to(opto.global_position) < 24.0 and opto.moving_shield.covers(smokva.veki.global_position), "Veki walks with him, inside the bubble")
	_check(smokva.drill_done("moving_shield") and training.drill == "", "walking Veki to the far ring under the shield finishes the drill")
	_check(training.bolts_fired >= 3, "Donat kept firing while the shield was up (%d bolts)" % training.bolts_fired)
	_check(smokva.area(smokva.veki.global_position) == "flight", "Veki goes back to the helm")
	_check(smokva.controlled_actor() == smokva.player, "the player is back in their own body after the drill")
	ui.cancel_scene()

## A load in the middle of a drill: the drill is not running, finished drills stay done.
func _check_load_mid_drill() -> void:
	smokva.party_davor.interact(smokva.player)
	_pick("Two rings")
	_check(smokva.training.drill == "two_rings", "the two rings drill starts")
	await _frames(40)
	smokva = await _reload("in the middle of a drill")
	await get_tree().process_frame
	_check(smokva.flight() == "skamp" and smokva.in_ship() and smokva.training.drill == "" and not ui.scene_playing(), "a load in a drill is back on the Lasta, the drill not running")
	_check(smokva.drill_done("moving_shield") and not smokva.drill_done("two_rings"), "the finished drill is still done after the load")
	_check(get_tree().get_nodes_in_group("damageable").filter(func(node: Node) -> bool: return node.name.begins_with("RingDummy")).is_empty(), "no dummy from the drill is left over")

# ---------- 2. two rings ----------

func _check_two_rings() -> void:
	var opto := smokva.party_opto
	var training := smokva.training
	smokva.party_davor.interact(smokva.player)
	_check(_pick("Two rings") and training.drill == "two_rings" and smokva.controlled_actor() == opto, "the two rings drill starts in Opto's body")
	_check(await _until(func() -> bool: return training._wave == "one", 60), "a single dummy pops up")
	var one: TrainingDummy = training._wave_dummies[0]
	_check(opto.ring_targets(OptoFighter.SMALL_RING_RADIUS).has(one), "the single dummy is inside the Small Ring")
	# X is the large ring: wrong for one dummy.
	opto.ring_cooldown = 0.0
	_press_player("glitch_combo")
	_check(opto.casting == "ring", "in the drill X is already the Large Ring")
	await _frames(int(OptoFighter.RING_WARN_SECONDS * 60) + 4)
	_check(training.count == 0 and training._wave == "one", "the Large Ring on a single dummy does not count")
	# Space is the small ring: right.
	_press_player("attack")
	_check(opto.casting == "small_ring", "Space is the Small Ring")
	await _frames(int(OptoFighter.SMALL_RING_WARN_SECONDS * 60) + 4)
	_check(training.count == 1, "the Small Ring on a single dummy counts")
	_check(await _until(func() -> bool: return training._wave == "three", 90), "then three dummies pop up")
	var three := training._wave_dummies.duplicate()
	_check(three.size() == 3 and three.all(func(target: TrainingDummy) -> bool: return opto.ring_targets().has(target) and not opto.ring_targets(OptoFighter.SMALL_RING_RADIUS).has(target)), "the three are inside the Large Ring and outside the Small one")
	opto.small_ring_cooldown = 0.0
	_press_player("attack")
	await _frames(int(OptoFighter.SMALL_RING_WARN_SECONDS * 60) + 4)
	_check(training.count == 1 and training._wave == "three", "the Small Ring on three dummies does not count")
	var frames := 0
	while training.drill == "two_rings" and frames < 1200:
		if opto.casting == "" and not training._wave.is_empty():
			opto.ring_cooldown = 0.0
			opto.small_ring_cooldown = 0.0
			_press_player("glitch_combo" if training._wave == "three" else "attack")
		await get_tree().physics_frame
		frames += 1
	_check(smokva.drill_done("two_rings"), "four right rings finish the drill")
	_check(get_tree().get_nodes_in_group("damageable").filter(func(node: Node) -> bool: return node.name.begins_with("RingDummy") and not node.is_queued_for_deletion()).is_empty(), "the drill's dummies are cleared away")
	ui.cancel_scene()

# ---------- 3. Golden Armor ----------

func _check_golden_armor() -> void:
	var opto := smokva.party_opto
	var training := smokva.training
	smokva.party_davor.interact(smokva.player)
	_check(_pick("Golden Armor") and training.drill == "golden_armor" and smokva.controlled_actor() == opto, "the Golden Armor drill starts in Opto's body")
	# A blow with no armor hurts a little and does not count.
	var before := opto.health
	_check(await _until(func() -> bool: return training._phase == "rest", 400), "Davor walks up and swings")
	_check(training.count == 0 and opto.health < before and opto.health > 0, "a blow with no armor costs a little health and does not count")
	# Armor on long before the arc does not count either.
	_check(await _until(func() -> bool: return training._phase == "approach", 200), "Davor comes again")
	_press_player("glitch_evade")
	_check(opto.golden() and opto.armor == OptoFighter.GOLDEN_ARMOR and is_equal_approx(opto.golden_left, OptoFighter.GOLDEN_ARMOR_SECONDS) and is_equal_approx(opto.armor_cooldown, OptoFighter.GOLDEN_ARMOR_COOLDOWN), "C puts on the Golden Armor: armor 10 for 6 s, 18 s cooldown")
	_check(opto._sprite.self_modulate == OptoFighter.GOLD_TINT and opto.get_node_or_null("GoldenGlow") != null, "Opto shines gold")
	_check(await _until(func() -> bool: return training._phase == "rest", 400), "Davor swings again")
	_check(training.count == 0, "armor on before the arc shows does not count")
	var father_said := false
	var frames := 0
	while training.drill == "golden_armor" and frames < 2400:
		if training._phase == "warn" and training._time > 0.4 and not opto.golden():
			_press_player("glitch_evade")
		var bark := smokva.party_davor.get_node_or_null("Bark") as Label
		if bark != null and bark.text == "Your father did the same thing.":
			father_said = true
		await get_tree().physics_frame
		frames += 1
	_check(smokva.drill_done("golden_armor"), "three good timings finish the drill")
	_check(father_said and GameState.defeated_persistent_enemies.has(LastaTraining.FATHER_FLAG), "Davor says once that Opto's father did the same")
	# All three done: Opto is trained.
	_check(OptoFighter.trained(), "all three drills train Opto")
	_check(_scene_texts().contains("You said my father did the same thing") and _speakers().has("Davor"), "Opto asks about his father")
	_check(not _scene_texts().contains("Kristof"), "and Davor says nothing more about him")
	_skip()
	_check(smokva.controlled_actor() == smokva.player, "the player is back in their own body")
	_check(smokva.story_status_text().contains("Donat (Repeat)"), "the status sends the player to Donat for the Repeat drill")

# ---------- his powers after the training ----------

func _check_trained_powers() -> void:
	var opto := smokva.party_opto
	_press("party_third")
	_check(smokva.controlled_actor() == opto, "4 puts the player in Opto's body")
	opto.end_golden_armor()
	for cooldown in ["ring_cooldown", "small_ring_cooldown", "shield_cooldown", "armor_cooldown"]:
		opto.set(cooldown, 0.0)
	_press_player("attack")
	_check(opto.casting == "small_ring", "Space is the Small Ring")
	await _frames(int(OptoFighter.SMALL_RING_WARN_SECONDS * 60) + 4)
	_check(opto.small_ring_cooldown > 0.9 and opto.small_ring_cooldown <= OptoFighter.SMALL_RING_COOLDOWN, "the Small Ring cools down for about 1.2 s")
	_press_player("attack")
	_check(opto.casting == "", "while it cools down Space is the boat hook")
	_press_player("glitch_combo")
	_check(opto.casting == "ring", "X is the Large Ring")
	await _frames(int(OptoFighter.RING_WARN_SECONDS * 60) + 4)
	_check(opto.ring_cooldown > 4.0, "the Large Ring cools down 5 s")
	# Shift: the shield moves with him, five seconds; everyone inside, Opto too, takes no damage.
	_press_player("glitch_evade")
	_check(opto.golden(), "C is the Golden Armor")
	_press_player("glitch_dash")
	_check(not opto.golden() and opto.armor == OptoFighter.ARMOR_OPTO, "raising the shield ends the Golden Armor")
	await _frames(int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 4)
	_check(opto.shield_up() and opto.moving_shield.left > 4.8 and opto.moving_shield.left <= OptoFighter.MOVING_SHIELD_SECONDS, "the moving shield lasts 5 s")
	var health := opto.health
	opto.take_damage(20, opto.global_position + Vector2(10, 0))
	_check(opto.health == health, "Opto takes no damage inside his shield")
	smokva.player.global_position = opto.global_position + Vector2(8, 0)
	var player_health := GameState.health
	smokva.player.take_damage(20, smokva.player.global_position + Vector2(10, 0))
	_check(GameState.health == player_health, "nor does anyone else inside it")
	opto.armor_cooldown = 0.0
	_press_player("glitch_evade")
	_check(opto.golden() and not opto.shield_up() and is_equal_approx(opto.speed, OptoFighter.SPEED_OPTO), "the Golden Armor takes the shield down, and Opto walks at full speed again")
	opto.golden_left = 0.05
	await _frames(6)
	_check(not opto.golden() and opto.armor == OptoFighter.ARMOR_OPTO and opto._sprite.self_modulate == Color.WHITE, "when the armor runs out his armor is 2 again")
	opto.shield_cooldown = 0.0
	_press_player("glitch_dash")
	await _frames(int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 4)
	opto.moving_shield.left = 0.05
	await _frames(6)
	_check(not opto.shield_up() and is_equal_approx(opto.speed, OptoFighter.SPEED_OPTO), "when the shield runs out he walks at full speed again")
	_check(opto.max_health == OptoFighter.MAX_HEALTH_OPTO / 2, "in his body his health is 60")
	_press("party_player")
	_check(opto.max_health == OptoFighter.MAX_HEALTH_OPTO, "on his own it is 120")

## On his own: the Small Ring for one close enemy, the Large Ring for two or
## more, the Golden Armor when he is hurt with no shield up.
func _check_ai() -> void:
	var opto := smokva.party_opto
	var dummies: Array[TrainingDummy] = []
	for cooldown in ["ring_cooldown", "small_ring_cooldown", "shield_cooldown", "armor_cooldown"]:
		opto.set(cooldown, 0.0)
	opto.end_golden_armor()
	opto.end_shield()
	GameState.restore_health()
	opto.health = opto.max_health
	smokva.party_donat.health = smokva.party_donat.max_health
	smokva.party_davor.health = smokva.party_davor.max_health
	# In the control room, away from the deck's own dummy.
	opto.global_position = smokva.marker("flight_entry")
	_check(opto.ring_targets().is_empty(), "nothing is in reach before the test dummies go up")
	var close := _dummy(opto.global_position + Vector2(18, 0))
	dummies.append(close)
	opto._ai_powers()
	_check(opto.casting == "small_ring", "on his own he uses the Small Ring on one close enemy")
	opto.cancel_cast()
	for offset: Vector2 in [Vector2(-40, 0), Vector2(40, 10)]:
		dummies.append(_dummy(opto.global_position + offset))
	opto._ai_powers()
	_check(opto.casting == "ring", "and the Large Ring when two or more are in reach")
	opto.cancel_cast()
	for target in dummies:
		target.queue_free()
	opto.take_damage(20, opto.global_position + Vector2(10, 0))
	_check(opto.golden(), "hurt with no shield up, he puts on the Golden Armor")
	opto.end_golden_armor()
	opto.health = opto.max_health

func _dummy(at: Vector2) -> TrainingDummy:
	var target := TrainingDummy.new()
	smokva.actors_root.add_child(target)
	target.global_position = at
	return target

# ---------- landing ----------

## Once the training is done, Veki spots the Snow Turtles' ship instead of
## landing (tests/turtle_boarding_smoke.gd covers their battle and fight).
## After them she holds off: the Dvornik chapter comes there. The landing
## scene itself is checked here by calling it.
func _check_landing() -> void:
	# Donat's Repeat drill comes after Davor's (tests/glitching_two_smoke.gd plays it).
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Use it"), "Veki waits for Donat's Repeat drill")
	ui.cancel_scene()
	GameState.defeated_persistent_enemies.append(smokva.drill_flag("repeat"))
	smokva._talk_to_veki()
	_check(_speakers().has("Veki") and _scene_texts().contains("round and white"), "once the training is done Veki spots the Snow Turtles instead of landing")
	_skip()
	_check(smokva.ship_battle_open() and smokva.ship_battle.enemy_id == "turtle_ship", "the ship battle with the Turtles opens")
	smokva.close_ship_battle()
	GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "turtles_hooked")
	GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "turtles_done")
	smokva._talk_to_veki()
	_check(not ui._scene_choices.any(func(choice: Dictionary) -> bool: return String(choice["label"]).contains("Land on")) and ui._scene_choices.size() == 3 and smokva.in_flight(), "after the Turtles Veki does not land next to Dvornik's ship")
	ui.cancel_scene()
	_check(smokva.story_status_text().contains("Dvornik"), "the status says Dvornik's ship is on Smokva")
	smokva.land_on_smokva()
	_check(not smokva.in_flight() and smokva.area() == "yard" and smokva.skamp_flight_flag("done"), "the landing scene still puts the Lasta on Smokva")
	_check(_scene_texts().contains("I brought figs") and _speakers().has("Krešo"), "Krešo meets Opto")
	ui.cancel_scene()
	_check(smokva.story_status_text().contains("Back on Smokva with Davor and Opto"), "the status is the usual one on Smokva")
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Skamp") and ui._scene_choices.size() == 2, "Veki offers Skamp again")
	ui.cancel_scene()
	smokva = await _reload("after landing")
	await get_tree().process_frame
	_check(smokva.flight() == "" and OptoFighter.trained() and not ui.scene_playing(), "the load keeps the landing and the training")

## A save from before the training was in the game, past Opto's goodbye,
## counts the training as done; it goes back on board, in flight, to meet the
## Snow Turtles, as does a save that landed before their fight was in the game.
func _check_old_saves() -> void:
	smokva.capture_player_position()
	GameState.save_game()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	var flags: Array = saved["defeated_persistent_enemies"]
	saved["defeated_persistent_enemies"] = flags.filter(func(flag: String) -> bool: return not flag.begins_with(SmokvaWorld.SKAMP_FLIGHT_PREFIX) and flag != SkampWorld.FLAG_PREFIX + "flight_started")
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	_check(game._load_saved_game(), "loading a save from before the training")
	smokva = game.world as SmokvaWorld
	await get_tree().process_frame
	_check(smokva != null and smokva.flight() == "skamp" and smokva.in_ship() and OptoFighter.trained() and smokva.drill_done("golden_armor"), "it counts the training as done and goes back on board to meet the Turtles")

# ---------- helpers ----------

func _reload(label: String) -> SmokvaWorld:
	ui.cancel_scene()
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	_check(game._load_saved_game(), "loading the save made " + label)
	await get_tree().process_frame
	return game.world as SmokvaWorld

func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	smokva._unhandled_input(event)

## A key through the player's input handler, as when it is pressed.
func _press_player(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	smokva.player._unhandled_input(event)

func _pick(label: String) -> bool:
	for choice: Dictionary in ui._scene_choices:
		if String(choice["label"]).begins_with(label):
			ui._end_scene(choice["action"])
			return true
	return false

func _skip() -> void:
	while ui.scene_playing() and ui.scene_lines_left() > 0:
		ui.advance_scene()
	if ui.scene_playing() and ui._scene_choices.is_empty():
		ui.advance_scene()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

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
	print("Skamp flight smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
