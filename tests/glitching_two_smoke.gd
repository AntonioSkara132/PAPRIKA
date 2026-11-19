extends Node

## Glitching II and Dalibor's thanks:
## - the +20 max health when Opto joins on Skamp, once;
## - Donat's Repeat drill on the flight from Skamp: offered only after Davor's
##   drills, Z working in the drill before the move is learned, a copy's blow
##   counting only when the MC has walked away, three finishing it and teaching
##   Repeat;
## - Repeat: the copy appears where the attack was made, its blow lands after
##   the MC has moved away, it costs meter, the window closes; with a bow the
##   copy's Fire Bolt hits and bursts again and takes no arrow;
## - Phase Strike: refused before it is found, ignores armor and Dvornik's
##   plate, expires after its window, and a Repeat of a phased blow is phased;
## - the flags, Glitching II, and old saves (Repeat taught on load past the
##   Snow Turtles, the drill offered before them, the +20 given once);
## - the discovery in the Dvornik duel: the blow after the third turned by his
##   plate goes through, Donat's shout plays once, G is learned at once, and
##   neither a knockout nor a load loses it or replays the scene.

var game: Node
var ui: GameUI
var failures := 0
var checks := 0
var notices: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Glitching II tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.notification_requested.connect(func(message: String) -> void: notices.append(message))
	await _check_skamp_thanks()
	var smokva := await _to_skamp_flight()
	if smokva == null:
		_finish()
		return
	smokva = await _check_drill(smokva)
	await _check_repeat(smokva)
	await _check_bow_repeat(smokva)
	await _check_phase_strike(smokva)
	await _check_old_saves()
	await _check_duel_discovery()
	_finish()

# ---------- Dalibor's thanks ----------

func _check_skamp_thanks() -> void:
	_base_flags()
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	game._on_story_travel_requested("skamp")
	await get_tree().process_frame
	var skamp := game.world as SkampWorld
	_check(skamp != null, "on Skamp")
	if skamp == null:
		return
	ui.cancel_scene()
	var before := GameState.max_health
	notices.clear()
	skamp.evening_scene()
	_check(_scene_texts().contains("thank-you letters") and _speakers().has("Dalibor"), "Dalibor thanks the MC in the evening scene")
	_skip_all()
	_check(GameState.max_health == before + GameData.SKAMP_THANKS_HEALTH and GameState.health == GameState.max_health, "Opto joining gives +%d max health and full health (%d -> %d)" % [GameData.SKAMP_THANKS_HEALTH, before, GameState.max_health])
	_check(notices.any(func(n: String) -> bool: return n.contains("Dalibor's thanks")), "a notice names the gain")
	_check(GameState.defeated_persistent_enemies.has(GameState.SKAMP_THANKS_FLAG), "the gain is saved with a flag")
	_check(not GameState.give_skamp_thanks() and GameState.max_health == before + GameData.SKAMP_THANKS_HEALTH, "it is given only once")

func _to_skamp_flight() -> SmokvaWorld:
	for step: String in ["opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	GameState.learn_glitch(1)
	for item in ["iron_sword", "iron_armor"]:
		GameState.add_item(item)
		GameState.equip_item(item)
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	_check(smokva != null and smokva.flight() == "skamp", "the Lasta flies from Skamp")
	if smokva != null:
		ui.cancel_scene()
	return smokva

# ---------- Donat's Repeat drill ----------

func _check_drill(smokva: SmokvaWorld) -> SmokvaWorld:
	smokva.party_donat.interact(smokva.player)
	_check(ui.scene_playing() and ui._scene_choices.is_empty() and not _scene_texts().contains("copy"), "Donat has no drill before Davor's are done")
	ui.cancel_scene()
	_check(not smokva.story_status_text().contains("Donat"), "the status does not send the player to Donat yet")
	for id: String in SmokvaWorld.SKAMP_FLIGHT_DRILLS["davor"]:
		GameState.defeated_persistent_enemies.append(smokva.drill_flag(id))
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	_check(smokva.story_status_text().contains("Donat (Repeat)"), "after Davor's drills the status sends the player to Donat")
	smokva._talk_to_veki()
	_check(_scene_texts().contains("Use it"), "Veki does not go on before Donat's drill")
	ui.cancel_scene()
	smokva.party_donat.interact(smokva.player)
	_check(_scene_texts().contains("You can copy things") and _speakers().has("Davor"), "Donat offers Repeat in a short scene")
	_skip()
	_check(_labels() == ["Repeat", "Not now"], "then he offers the drill (%s)" % [_labels()])
	_check(_pick("Repeat") and smokva.training.drill == "repeat" and smokva.area() == "deck", "the Repeat drill starts on the top deck")
	_check(not GameState.knows_glitch_move("repeat") and smokva.player.glitch_practice == "repeat", "Z works in the drill before Repeat is learned")
	# A load in the drill: it is not running, nothing learned.
	smokva = await _reload(smokva, "in the Repeat drill")
	_check(smokva.training.drill == "" and not GameState.knows_glitch_move("repeat") and smokva.player.glitch_practice == "", "a load in the drill stops it without teaching Repeat")
	smokva.party_donat.interact(smokva.player)
	_check(_labels() == ["Repeat", "Not now"], "after the load Donat offers the drill straight away")
	_pick("Repeat")
	var player := smokva.player
	var dummy := smokva.training.dummy
	_check(dummy != null, "the straw dummy stands on the deck")
	# Standing still while the copy strikes does not count.
	await _repeat_at_dummy(smokva, 0.0)
	_check(smokva.training.count == 0, "a copy's blow while the MC stays does not count")
	for i in 3:
		await _repeat_at_dummy(smokva, 30.0)
	_check(smokva.drill_done("repeat") and GameState.defeated_persistent_enemies.has(GameState.REPEAT_DRILL_FLAG), "three copy blows from out of reach finish the drill (count %d)" % smokva.training.count)
	_check(_scene_texts().contains("That's Repeat"), "Donat and Davor close the drill")
	notices.clear()
	_skip_all()
	_check(GameState.knows_glitch_move("repeat") and not GameState.knows_glitch_move("phase_strike") and GameState.glitch_level() == 1, "the drill teaches Repeat alone; Glitching II needs Phase Strike too")
	_check(notices.any(func(n: String) -> bool: return n.contains("Repeat (Z)")), "a notice names the key")
	_check(player.glitch_practice == "", "the drill's Z is off again")
	smokva._talk_to_veki()
	_check(_scene_texts().contains("round and white"), "with Donat's drill done Veki goes on to the Snow Turtles")
	_skip_all()
	if smokva.ship_battle_open():
		smokva.close_ship_battle()
	smokva = await _reload(smokva, "after the drill")
	_check(GameState.knows_glitch_move("repeat") and smokva.drill_done("repeat"), "Repeat and the drill survive a load")
	return smokva

## Faces the dummy from beside it, strikes, presses Z and steps `away` pixels
## back while the copy strikes.
func _repeat_at_dummy(smokva: SmokvaWorld, away: float) -> void:
	var player := smokva.player
	var dummy := smokva.training.dummy
	player.global_position = dummy.global_position + Vector2(-14, 0)
	player.facing = Vector2.RIGHT
	player._attack_cooldown = 0.0
	player.glitch_meter = player.glitch_meter_max()
	player._attack()
	_press(player, "glitch_repeat")
	player.global_position += Vector2(-away, 0)
	await _frames(45)

# ---------- Repeat ----------

func _check_repeat(smokva: SmokvaWorld) -> void:
	var player := smokva.player
	# The companions would join in on the test dummies.
	for companion in smokva._companions():
		companion.process_mode = Node.PROCESS_MODE_DISABLED
	_move_to_open_deck(smokva)
	var target := _dummy(smokva, player.global_position + Vector2(14, 0), 0)
	await get_tree().physics_frame
	player.facing = Vector2.RIGHT
	player._attack_cooldown = 0.0
	player.glitch_meter = player.glitch_meter_max()
	player._attack()
	var one := 1000 - target.health
	_check(one > 0, "the MC's blow lands (%d)" % one)
	var at := player.global_position
	_check(player.glitch_repeat(), "Repeat starts right after the blow")
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.repeat_cost))) < 0.5, "Repeat costs %d glitch" % int(GameData.GLITCH.repeat_cost))
	var echo := _echo(smokva)
	_check(echo != null and echo.global_position == at, "a copy appears where the attack was made")
	player.global_position = at + Vector2(-60, 0)
	await _frames(roundi(float(GameData.GLITCH.repeat_delay) * 60.0) - 6)
	_check(target.health == 1000 - one, "the copy has not struck yet")
	await _frames(10)
	_check(target.health == 1000 - 2 * one, "the copy's blow lands with the same damage after the MC moved away (%d)" % (1000 - target.health))
	await _frames(25)
	_check(_echo(smokva) == null, "the copy flickers out")
	_check(not player.glitch_repeat(), "a second Repeat needs another attack")
	player.global_position = at
	player._attack_cooldown = 0.0
	player._attack()
	await _frames(roundi(float(GameData.GLITCH.repeat_window) * 60.0) + 2)
	_check(not player.glitch_repeat() and _echo(smokva) == null, "the window to Repeat closes")
	player._attack_cooldown = 0.0
	player._attack()
	player.glitch_meter = float(GameData.GLITCH.repeat_cost) - 1.0
	_check(not player.glitch_repeat(), "Repeat is refused when the meter is short")
	target.queue_free()
	await _frames(2)

func _check_bow_repeat(smokva: SmokvaWorld) -> void:
	var player := smokva.player
	_move_to_open_deck(smokva)
	GameState.equipment["weapon"] = "wood_bow"
	GameState.inventory["fire_arrow"] = 2
	GameState.select_arrows("fire_arrow")
	player.facing = Vector2.RIGHT
	var hit := _dummy(smokva, player.global_position + Vector2(50, 0), 0)
	var near := _dummy(smokva, player.global_position + Vector2(54, 16), 0)
	await get_tree().physics_frame
	player._attack_cooldown = 0.0
	player.glitch_meter = player.glitch_meter_max()
	player._attack()
	_check(int(GameState.inventory.get("fire_arrow", 0)) == 1, "the MC's shot uses one Fire Bolt")
	_check(player.glitch_repeat(), "Repeat after a shot")
	var at := player.global_position
	player.global_position += Vector2(0, -40)
	await _frames(70)
	var bolt := GameData.item("fire_arrow")
	var arrow := GameState.brine_damage(int(bolt["damage"]))
	var blast := GameState.brine_damage(int(bolt["blast_damage"]))
	_check(1000 - hit.health == 2 * arrow, "the copy's Fire Bolt hits for the same damage (%d of %d)" % [1000 - hit.health, 2 * arrow])
	_check(1000 - near.health == 2 * blast, "and bursts again (%d of %d)" % [1000 - near.health, 2 * blast])
	_check(int(GameState.inventory.get("fire_arrow", 0)) == 1, "the copy's shot takes no arrow from the pack")
	player.global_position = at
	hit.queue_free()
	near.queue_free()
	GameState.inventory.erase("fire_arrow")
	GameState.select_arrows(GameState.BASIC_ARROW)
	GameState.equipment["weapon"] = "iron_sword"
	await _frames(2)

# ---------- Phase Strike ----------

func _check_phase_strike(smokva: SmokvaWorld) -> void:
	var player := smokva.player
	_move_to_open_deck(smokva)
	player.glitch_meter = player.glitch_meter_max()
	_check(not player.glitch_phase_strike() and not player.phase_strike_ready(), "Phase Strike does nothing before it is found")
	_check(GameState.learn_glitch_move("phase_strike") and GameState.glitch_level() == 2, "Repeat and Phase Strike together are Glitching II")
	_check(GameState.knows_glitch_move("evade") and GameState.knows_glitch_move("combo"), "Glitching I stays")
	_check(GameState.glitch_moves_text() == "C Evade  X Combo  Z Repeat  G Phase Strike", "the inventory lists the moves (%s)" % GameState.glitch_moves_text())
	var full := GameState.brine_damage(GameData.weapon_damage(GameState.weapon_definition()))
	var armored := _dummy(smokva, player.global_position + Vector2(14, 0), 12)
	await get_tree().physics_frame
	player.facing = Vector2.RIGHT
	player._attack_cooldown = 0.0
	player._attack()
	var plain := 1000 - armored.health
	_check(plain < full, "armor cuts an ordinary blow (%d of %d)" % [plain, full])
	_press(player, "glitch_phase")
	_check(player.phase_strike_ready() and player.get_node_or_null("PhaseBlade") != null, "G makes the weapon flicker cyan")
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.phase_strike_cost))) < 0.5, "Phase Strike costs %d glitch" % int(GameData.GLITCH.phase_strike_cost))
	var health := armored.health
	player._attack_cooldown = 0.0
	player._attack()
	_check(health - armored.health == full, "a Phase Strike goes through armor in full (%d of %d)" % [health - armored.health, full])
	_check(not player.phase_strike_ready(), "it is used up by the blow")
	# The copy of a phased blow is phased too.
	_check(player.glitch_repeat(), "Repeat after the Phase Strike")
	health = armored.health
	player.global_position += Vector2(-50, 0)
	await _frames(40)
	_check(health - armored.health == full, "the copy's blow is phased too (%d of %d)" % [health - armored.health, full])
	player.global_position += Vector2(50, 0)
	# It expires.
	player.glitch_meter = player.glitch_meter_max()
	player.glitch_phase_strike()
	await _frames(roundi(float(GameData.GLITCH.phase_seconds) * 60.0) + 4)
	_check(not player.phase_strike_ready() and player.get_node_or_null("PhaseBlade") == null, "Phase Strike runs out after %.1f s" % float(GameData.GLITCH.phase_seconds))
	health = armored.health
	player._attack_cooldown = 0.0
	player._attack()
	_check(health - armored.health == plain, "after it runs out a blow is cut by armor again")
	# The same moves on Ctrl and Shift.
	await _frames(40)
	player.glitch_meter = player.glitch_meter_max()
	health = armored.health
	player._attack_cooldown = 0.0
	_key(player, KEY_SPACE, false, true)
	_check(health - armored.health == full and not player.phase_strike_ready(), "Ctrl + Space is a Phase Strike and its blow at once (%d of %d)" % [health - armored.health, full])
	_key(player, KEY_SHIFT, true)
	_check(_echo(smokva) != null, "Shift just after a blow is Repeat")
	await _frames(40)
	armored.queue_free()
	# Dvornik's plate.
	var dvornik := Dvornik.create(player.global_position + Vector2(14, 0), "glitching_two_test_dvornik")
	smokva.actors_root.add_child(dvornik)
	dvornik.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	dvornik.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().physics_frame
	_check(not dvornik.is_open(), "Dvornik is guarded")
	health = dvornik.health
	player._attack_cooldown = 0.0
	player._attack()
	_check(health - dvornik.health == GameData.armored_damage(maxi(1, roundi(full * Dvornik.GUARDED_SHARE)), int(dvornik.definition.get("armor", 0))), "his plate lets %d%% of a blow through, and his armor cuts that (%d)" % [roundi(Dvornik.GUARDED_SHARE * 100), health - dvornik.health])
	health = dvornik.health
	player.glitch_meter = player.glitch_meter_max()
	player.glitch_phase_strike()
	player._attack_cooldown = 0.0
	player._attack()
	_check(health - dvornik.health == full, "a Phase Strike goes through his plate in full (%d of %d)" % [health - dvornik.health, full])
	dvornik.queue_free()
	await _frames(2)

# ---------- old saves ----------

## Saves from before Glitching II, edited down from the current save.
func _check_old_saves() -> void:
	var smokva := game.world as SmokvaWorld
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving for the old-save checks")
	var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	var health := int(current["max_health"])
	var old := _old_flags(current["defeated_persistent_enemies"])
	# Past the Snow Turtles, no Repeat drill, no thanks.
	old.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "turtles_hooked")
	await _load_edited(current, old, health - GameData.SKAMP_THANKS_HEALTH)
	_check(GameState.knows_glitch_move("repeat") and GameState.defeated_persistent_enemies.has(GameState.REPEAT_DRILL_FLAG), "a save past the Turtles learns Repeat on load and counts the drill as done")
	_check(not GameState.knows_glitch_move("phase_strike") and GameState.glitch_level() == 1, "it does not learn Phase Strike")
	_check(GameState.max_health == health and GameState.defeated_persistent_enemies.has(GameState.SKAMP_THANKS_FLAG), "it gets Dalibor's +%d once (%d, expected %d)" % [GameData.SKAMP_THANKS_HEALTH, GameState.max_health, health])
	smokva = game.world as SmokvaWorld
	smokva.capture_player_position()
	GameState.save_game()
	_check(game._load_saved_game(), "loading it again")
	await get_tree().process_frame
	_check(GameState.max_health == health, "a second load gives nothing more (%d)" % GameState.max_health)
	# Before the Turtles: Donat's drill is offered instead.
	old = _old_flags(current["defeated_persistent_enemies"])
	old.erase(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "turtles_hooked")
	old.erase(SmokvaWorld.SKAMP_FLIGHT_PREFIX + "turtles_done")
	await _load_edited(current, old, health)
	smokva = game.world as SmokvaWorld
	_check(not GameState.knows_glitch_move("repeat") and smokva.in_flight(), "a save in flight before the Turtles does not learn Repeat on load")
	ui.cancel_scene()
	smokva.party_donat.interact(smokva.player)
	_skip()
	_check(_labels() == ["Repeat", "Not now"], "Donat offers it the drill")
	ui.cancel_scene()
	# Put the current state back.
	_write_save(current)
	_check(game._load_saved_game(), "loading the current save again")
	await get_tree().process_frame
	_check(GameState.knows_glitch_move("phase_strike") and GameState.glitch_level() == 2 and GameState.max_health == health, "Glitching II and the health survive a save and load")

## The save's flags without anything Glitching II or the thanks added.
func _old_flags(flags: Array) -> Array:
	return flags.filter(func(flag: String) -> bool:
		return not flag.begins_with(GameState.GLITCH_MOVE_PREFIX) and flag != GameState.GLITCH_FLAG_PREFIX + "2" and flag != GameState.REPEAT_DRILL_FLAG and flag != GameState.SKAMP_THANKS_FLAG and flag != SmokvaWorld.FLAG_PREFIX + "repeat_offered")

func _load_edited(current: Dictionary, flags: Array, max_health: int) -> void:
	var edited := current.duplicate(true)
	edited["defeated_persistent_enemies"] = flags
	edited["max_health"] = max_health
	edited["health"] = mini(int(edited["health"]), max_health)
	_write_save(edited)
	_check(game._load_saved_game(), "loading an edited old save")
	await get_tree().process_frame

func _write_save(data: Dictionary) -> void:
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

# ---------- the Dvornik duel ----------

func _check_duel_discovery() -> void:
	for flag: String in [GameState.GLITCH_MOVE_PREFIX + "phase_strike", GameState.GLITCH_FLAG_PREFIX + "2"]:
		GameState.defeated_persistent_enemies.erase(flag)
	preload("res://tests/dvornik_duel_setup.gd").story_flags()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	ui.cancel_scene()
	smokva.land_kizaru_ship()
	await get_tree().physics_frame
	ui.cancel_scene()
	_check(not GameState.knows_glitch_move("phase_strike") and GameState.knows_glitch_move("repeat"), "before the duel the MC knows Repeat, not Phase Strike")
	smokva.start_dvornik_duel(false)
	_skip_all()
	await get_tree().physics_frame
	var dvornik := smokva.dvornik
	var player := smokva.player
	_check(dvornik.phase_through_after == SmokvaWorld.PHASE_FOUND_AFTER, "the duel arms the discovery")
	Dvornik.hold(smokva.actors_root, true)
	var full := GameState.brine_damage(GameData.weapon_damage(GameState.weapon_definition()))
	var guarded := GameData.armored_damage(maxi(1, roundi(full * Dvornik.GUARDED_SHARE)), int(dvornik.definition.get("armor", 0)))
	for i in SmokvaWorld.PHASE_FOUND_AFTER:
		var health := dvornik.health
		_strike_at(player, dvornik)
		_check(health - dvornik.health == guarded and not ui.scene_playing(), "blow %d bounces off the plate (%d)" % [i + 1, health - dvornik.health])
	_check(not GameState.knows_glitch_move("phase_strike"), "three bounced blows teach nothing yet")
	var health := dvornik.health
	_strike_at(player, dvornik)
	_check(health - dvornik.health == full, "the next blow glitches through in full (%d of %d)" % [health - dvornik.health, full])
	_check(GameState.knows_glitch_move("phase_strike") and GameState.glitch_level() == 2, "Phase Strike is learned at once, and with it Glitching II")
	await get_tree().process_frame
	_check(ui.scene_playing() and _scene_texts().contains("You went through it! Do that again!") and _speakers().has("Donat"), "Donat shouts from the Lasta's rail")
	notices.clear()
	_skip_all()
	_check(notices.any(func(n: String) -> bool: return n.contains("Phase Strike (G)")), "a notice names the key")
	_check(smokva.dvornik_duel_active, "the duel goes on")
	Dvornik.hold(smokva.actors_root, true)
	player.glitch_meter = player.glitch_meter_max()
	_press(player, "glitch_phase")
	_check(player.phase_strike_ready(), "G works for the rest of the duel")
	health = dvornik.health
	_strike_at(player, dvornik)
	_check(health - dvornik.health == full, "a Phase Strike goes through his plate")
	# A knockout: the duel starts again, the move stays, the scene does not come back.
	player._invulnerability = 0.0
	player.take_damage(9999, Vector2.ZERO, true)
	await _frames(3)
	_skip_all()
	await _frames(3)
	_skip_all()
	await _frames(2)
	_check(GameState.knows_glitch_move("phase_strike") and smokva.dvornik_duel_active, "after a knockout the duel starts again and Phase Strike stays")
	dvornik = smokva.dvornik
	_check(dvornik != null and dvornik.phase_through_after == 0, "the discovery is not armed again")
	Dvornik.hold(smokva.actors_root, true)
	for i in SmokvaWorld.PHASE_FOUND_AFTER + 1:
		health = dvornik.health
		_strike_at(player, dvornik)
		_check(health - dvornik.health == guarded, "after the knockout an ordinary blow bounces (%d)" % (health - dvornik.health))
	await get_tree().process_frame
	_check(not _scene_texts().contains("Do that again"), "the scene does not replay")
	# A load: the same.
	ui.cancel_scene()
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving in the duel")
	_check(game._load_saved_game(), "loading in the duel")
	await get_tree().process_frame
	_check(GameState.knows_glitch_move("phase_strike") and GameState.glitch_level() == 2, "a load keeps Phase Strike")
	smokva = game.world as SmokvaWorld
	_skip_all()
	smokva.start_dvornik_duel(false)
	_skip_all()
	await get_tree().physics_frame
	_check(smokva.dvornik.phase_through_after == 0 and not _scene_texts().contains("Do that again"), "after a load the discovery does not play again")

## One blow at Dvornik from just beside him.
func _strike_at(player: Player, dvornik: Dvornik) -> void:
	player.global_position = dvornik.global_position + Vector2(-14, 0)
	player.facing = Vector2.RIGHT
	player._attack_cooldown = 0.0
	player._invulnerability = 0.0
	player._attack(dvornik)

# ---------- helpers ----------

func _base_flags() -> void:
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.defeated_persistent_enemies.append(GameState.DAVOR_DRILLS_FLAG)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()

## The drills' part of the deck is open; the tests stand a little west of the dummy.
func _move_to_open_deck(smokva: SmokvaWorld) -> void:
	smokva.training.stop()
	if smokva.area() != "deck":
		smokva.move_player(smokva.marker("deck_entry"))
	smokva.player.global_position = smokva.tiled_loader.nearest_walkable_position(smokva.training.dummy.global_position + Vector2(0, 40)) if smokva.training.dummy != null else smokva.player.global_position
	smokva.player._last_blow = {}

## A still, sturdy wolf that stays in the physics world to be hit.
func _dummy(smokva: SmokvaWorld, at: Vector2, armor: int) -> Enemy:
	var enemy := Enemy.new()
	enemy.configure("wolf", "res://art/concepts/source/wolf.png", at, "glitching_two_dummy_%d" % randi())
	enemy.definition["armor"] = armor
	enemy.max_health = 1000
	enemy.health = 1000
	enemy.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	smokva.actors_root.add_child(enemy)
	return enemy

func _echo(smokva: SmokvaWorld) -> GlitchEcho:
	for node in smokva.actors_root.get_children():
		if node is GlitchEcho and not node.is_queued_for_deletion():
			return node
	return null

func _reload(smokva: SmokvaWorld, label: String) -> SmokvaWorld:
	ui.cancel_scene()
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	_check(game._load_saved_game(), "loading the save made " + label)
	await get_tree().process_frame
	ui.cancel_scene()
	return game.world as SmokvaWorld

## A key going down with Shift or Ctrl held, sent to the player.
func _key(player: Player, code: Key, shift: bool = false, ctrl: bool = false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.shift_pressed = shift
	event.ctrl_pressed = ctrl
	event.pressed = true
	player._unhandled_input(event)

func _press(player: Player, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	player._unhandled_input(event)

func _labels() -> Array:
	return ui._scene_choices.map(func(choice: Dictionary) -> String: return String(choice["label"]))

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

## Plays every scene through, including scenes that follow one another.
func _skip_all() -> void:
	for i in 40:
		if not ui.scene_playing():
			return
		ui.advance_scene()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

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
	print("Glitching II smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
