extends Node

## The landing on Smokva and the MC's duel with Dvornik (SmokvaWorld and
## scripts/actors/dvornik.gd): after the Admins are beaten, Veki lowers the
## Istrator ship onto the pad and the Lasta hovers over it with the companions
## aboard; walking into the yard starts the duel; each power shows its
## warning; dirt makes him wipe; his armor cracks at each quarter and he gets
## faster; a knockout and a load start the duel again; beating him gives the
## Elite Armor, he leaves, the wreck goes and the Lasta lands. Saves
## screenshots to DVORNIK_SCREENSHOT_DIR when it runs in a window.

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
		_check(false, "Dvornik duel tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	preload("res://tests/dvornik_duel_setup.gd").story_flags()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null and smokva.flight() == "skamp" and smokva.skamp_flight_flag("kizaru_admins_beaten"), "over Smokva with the Admins beaten")
	if smokva == null:
		_finish()
		return
	ui.cancel_scene()
	await _check_landing()
	await _check_duel_start()
	await _check_powers()
	await _check_tricks()
	await _check_dirt_and_cracks()
	await _check_knockout()
	await _check_load()
	await _check_win()
	_finish()

func _check_landing() -> void:
	smokva._talk_to_veki()
	_check(ui._scene_choices.size() == 2 and String(ui._scene_choices[0]["label"]).contains("pad"), "Veki offers to lower the Istrator ship onto the pad")
	ui.cancel_scene()
	smokva.land_kizaru_ship()
	await _frames(2)
	_check(smokva.has_flag("kizaru_landed") and smokva.skamp_flight_flag("done") and not smokva.in_flight(), "the landing ends the flight and is saved")
	_check(smokva.area() == "yard" and smokva.location_title() == "SMOKVA · THE YARD", "the MC is on Smokva's outside map")
	_check(_scene_texts().contains("economical") and _scene_texts().contains("sinks onto Smokva's pad"), "the landing scene plays")
	_check(is_instance_valid(smokva.kizaru_pad_sprite) and smokva.kizaru_pad_sprite.position == SmokvaWorld.KIZARU_PAD_AT, "the wreck stands on the pad")
	_check(smokva.lasta_sprite.position.y < SmokvaWorld.LASTA_AT.y - 80.0, "the Lasta hovers above the pad")
	_check(is_instance_valid(smokva._lasta_watchers) and smokva._lasta_watchers.get_child_count() == 4, "Donat, Davor, Opto and Krešo watch from the Lasta")
	var hidden := true
	for companion in smokva._companions():
		hidden = hidden and not companion.visible and not smokva.party.playable(companion)
	_check(hidden and smokva._companions().size() == 3, "the companions are aboard the Lasta and can't be played")
	_check(not smokva.veki.visible and not smokva.kreso_sprite.visible, "Veki and Krešo are up on the Lasta too")
	_check(is_instance_valid(smokva._dvornik_idle) and smokva._yard_soldiers.size() == SmokvaWorld.DVORNIK_SOLDIERS.size(), "Dvornik and the soldiers wait in the yard")
	_skip()
	_check(smokva.story_status_text().contains("Dvornik waits"), "the status sends the player to the yard")
	await _capture("landing")
	await _frames(3)
	_check(not smokva.dvornik_duel_active, "the duel waits until the MC walks into the yard")
	smokva.land_kizaru_ship()
	_check(not ui.scene_playing(), "the landing plays once")

func _check_duel_start() -> void:
	smokva.move_player(smokva.marker("bridge"))
	await _frames(3)
	_check(not smokva.dvornik_duel_active, "the bridge is not the yard")
	smokva.move_player(SmokvaWorld.DVORNIK_MC_AT)
	await _frames(3)
	var dvornik := smokva.dvornik
	_check(smokva.dvornik_duel_active and is_instance_valid(dvornik), "walking into the yard starts the duel")
	_check(smokva.has_flag("dvornik_met"), "the first start is saved")
	_check(_scene_texts().contains("Ivo") and _scene_texts().contains("Blockovia"), "the first time, Dvornik introduces himself")
	_check(dvornik != null and int(dvornik.definition.get("level", 0)) == 15 and dvornik.max_health == 900, "Dvornik is level 15")
	_check(not is_instance_valid(smokva._dvornik_idle), "the waiting figure gives way to the fighter")
	_check(get_tree().get_nodes_in_group("dvornik_puddle").size() == SmokvaWorld.DVORNIK_MUD.size(), "there is mud in the yard")
	_check(dvornik != null and not dvornik.is_physics_processing(), "Dvornik waits while the scene plays")
	_skip()
	await _frames(2)
	_check(dvornik != null and dvornik.is_physics_processing(), "after the scene the duel runs")
	_check(smokva.story_status_text().contains("Duel with Dvornik"), "the status shows the duel")
	_check(GameState.health == GameState.max_health, "the duel starts with full health")

func _check_powers() -> void:
	var dvornik := smokva.dvornik
	var player := smokva.player
	# Each power, started by hand, shows its warning and can be read by the arena bot.
	dvornik._drop_power()
	dvornik._start_throw(player)
	dvornik._prop_kind = "barrel"
	_check(is_instance_valid(dvornik._ring) and dvornik._ring_at.distance_to(player.global_position) < Dvornik.THROW_RADIUS, "a throw puts a red ring under the MC")
	_check(dvornik.seconds_until_hit(player) < 2.0, "the throw can be seen coming")
	await _capture("throw")
	player.global_position += Vector2(60, 0)
	await _frames(2)
	_check(dvornik._ring_at.distance_to(player.global_position) < 2.0, "the ring follows the MC while he lifts the barrel")
	Input.action_press("move_right")
	await _frames(3)
	_check(dvornik._ring_at.x > player.global_position.x + 25.0, "and goes ahead of him when he runs")
	Input.action_release("move_right")
	await _seconds(dvornik.warn_time(Dvornik.THROW_WARN) - Dvornik.THROW_LOCK)
	var locked := dvornik._ring_at
	player.global_position += Vector2(-60, 0)
	await _seconds(0.05)
	_check(dvornik._throw_target == null and (dvornik._ring_at == locked), "it locks just before the throw")
	await _seconds(0.6)
	var beer := get_tree().get_nodes_in_group("dvornik_puddle").filter(func(p) -> bool: return (p as Dvornik.Puddle).kind == "beer")
	_check(beer.size() == 1, "a thrown barrel bursts into a beer puddle")
	for node in beer:
		node.queue_free()
	await _until_free(dvornik)
	_place(dvornik, player)
	dvornik._wipe_cooldown = 99.0  # no stop in the yard's mud
	dvornik._dash_cooldown = 0.0
	dvornik._dashes_left = 3
	dvornik._dash_target = player
	dvornik._start_dash(player, Dvornik.DASH_FIRST_WARN)
	_check(dvornik._warning is Line2D and dvornik.seconds_until_hit(player) < 1.5, "a gold line shows the dash")
	var health := GameState.health
	await _seconds(2.2)
	_check(dvornik.dashes >= 2, "he dashes two or three times in a row (%d)" % dvornik.dashes)
	_check(GameState.health < health, "a dash that reaches the MC hurts")
	await _until_free(dvornik)
	GameState.restore_health()
	_place(dvornik, player)
	dvornik._start_explode(player)
	_check(is_instance_valid(dvornik._ring) and dvornik.seconds_until_hit(player) < 2.0, "an exploding bolt shows a red ring")
	health = GameState.health
	await _seconds(Dvornik.EXPLODE_WARN + 1.2)
	_check(GameState.health < health or player.is_phasing(), "the bolt bursts in its ring")
	await _until_free(dvornik)
	GameState.restore_health()
	_place(dvornik, player)
	dvornik._start_volley(player)
	_check(dvornik._volley_lines.size() == 5, "the volley shows five lines")
	await _capture("volley")
	await _seconds(dvornik.warn_time(Dvornik.VOLLEY_WARN) + 0.05)
	var bolts := actors_projectiles()
	_check(bolts.size() == 5, "five Banishing bolts fly")
	health = GameState.health
	await _seconds(1.2)
	_check(GameState.health < health and GameState.health > 0, "a Banishing bolt only hurts the Brine MC")
	await _until_free(dvornik)
	GameState.restore_health()
	dvornik._start_curve(player)
	var turning := get_tree().get_nodes_in_group("dvornik_turning_bolt")
	_check(turning.size() == 1 and (turning[0] as Dvornik.TurningBolt).path.size() == 3, "a turning bolt shows its dotted line with one bend")
	_check(dvornik.seconds_until_hit(player) < 3.0, "the turning bolt can be seen coming")
	await _capture("curve")
	await _seconds(2.0)
	GameState.restore_health()

## What each crack in his armor adds (Dvornik, Armor): linked powers, aiming
## ahead of a running MC, longer dash chains and a second volley.
func _check_tricks() -> void:
	var dvornik := smokva.dvornik
	var player := smokva.player
	await _until_free(dvornik)
	_check(dvornik.warn_time(Dvornik.THROW_WARN) < Dvornik.THROW_WARN and dvornik.warn_time(0.3) >= Dvornik.MIN_WARN, "his warnings are shorter, but never below MIN_WARN")
	_place(dvornik, player)
	Input.action_press("move_down")
	await _frames(3)
	_check(dvornik._aim_point(player, 0.5) == player.global_position, "in whole armor he aims where the MC stands")
	Input.action_release("move_down")
	dvornik.stage = 1
	dvornik._last_power = "explode"
	dvornik._start_explode(player)
	dvornik._linked = true
	await _seconds(dvornik.warn_time(Dvornik.EXPLODE_WARN) + 0.05)
	_check(dvornik.power() in ["dash", "volley"], "after the first crack he goes straight from one power to the next (%s)" % dvornik.power())
	dvornik._drop_power()
	dvornik._gap = 99.0
	GameState.restore_health()
	_place(dvornik, player)
	dvornik.stage = 2
	Input.action_press("move_down")
	await _frames(3)
	var ahead := dvornik._aim_point(player, 0.5) - player.global_position
	_check(ahead.y > 40.0 and ahead.length() <= Dvornik.LEAD_MAX, "after the second he aims ahead of a running MC")
	Input.action_release("move_down")
	await _frames(3)
	_check(dvornik._aim_point(player, 0.5) == player.global_position, "and at his feet when he stands")
	dvornik.stage = 3
	dvornik._start_volley(player)
	var first := dvornik._volley_lines.duplicate()
	await _seconds(dvornik.warn_time(Dvornik.VOLLEY_WARN) + 0.05)
	var gaps := dvornik._volley_lines.duplicate()
	_check(dvornik.power() == "volley" and gaps.size() == Dvornik.VOLLEY_COUNT - 1, "after the third a second volley follows the first")
	var between := gaps.size() == first.size() - 1
	for i in gaps.size():
		between = between and absf(gaps[i].angle_to(first[i])) > 0.1 and absf(gaps[i].angle_to(first[i + 1])) > 0.1
	_check(between, "its bolts fly through the gaps")
	await _seconds(dvornik.warn_time(Dvornik.SECOND_VOLLEY_WARN) + 0.05)
	_check(dvornik.is_open(), "then he is open")
	dvornik.stage = 0
	await _until_free(dvornik)
	GameState.restore_health()

func _check_dirt_and_cracks() -> void:
	var dvornik := smokva.dvornik
	await _until_free(dvornik)
	dvornik._wipe_cooldown = 0.0
	var mud := Dvornik.Puddle.make(smokva.actors_root, dvornik.global_position, "mud", 12.0, 3.0)
	await _frames(2)
	_check(dvornik.wiping() and dvornik.is_open(), "mud on his armor makes him stop and wipe")
	await _capture("wipe")
	mud.queue_free()
	await _seconds(Dvornik.WIPE_SECONDS + 0.2)
	_check(not dvornik.wiping(), "he goes back to the fight after wiping")
	var speed := dvornik.speed_share()
	var guarded := dvornik.health
	dvornik.take_damage(100)
	_check(guarded - dvornik.health <= 100 * Dvornik.GUARDED_SHARE, "outside an opening his plate turns most of a blow")
	dvornik._open(1.0)
	dvornik.take_damage(300)
	_check(dvornik.stage >= 1 and dvornik.speed_share() > speed, "a quarter down, plates crack off and he gets faster")
	await _frames(3)
	_check(dvornik._sprite.texture.resource_path.ends_with("cracked_%d.png" % dvornik.stage), "the cracked armor shows")
	await _capture("cracked")

func _check_knockout() -> void:
	var before := smokva.dvornik
	smokva.player.take_damage(9999, Vector2.ZERO, true)
	await _frames(3)
	_check(GameState.health > 0 and ui.scene_playing() and _scene_texts().contains("gravel"), "a knockout stops the duel with a scene")
	_skip()
	await _frames(3)
	_skip()
	await _frames(2)
	_check(smokva.dvornik_duel_active and is_instance_valid(smokva.dvornik) and smokva.dvornik != before, "after a knockout the duel starts again")
	_check(smokva.dvornik.health == smokva.dvornik.max_health and smokva.dvornik.stage == 0, "Dvornik's armor is whole again")
	_check(GameState.health == GameState.max_health, "the MC starts again with full health")

func _check_load() -> void:
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading during the duel")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	await _frames(3)
	_check(smokva != null and smokva.dvornik_duel_active and is_instance_valid(smokva.dvornik), "a load during the duel starts it again")
	_check(is_instance_valid(smokva.kizaru_pad_sprite) and smokva.lasta_sprite.position.y < SmokvaWorld.LASTA_AT.y - 80.0, "after a load the wreck is on the pad and the Lasta hovers")
	_skip()
	await _frames(2)

func _check_win() -> void:
	var dvornik := smokva.dvornik
	while is_instance_valid(dvornik) and dvornik.health > 0:
		dvornik._wipe_cooldown = 99.0
		dvornik.take_damage(200)
		await _frames(1)
	await _frames(3)
	_check(smokva.has_flag("dvornik_beaten"), "beating Dvornik is saved")
	_check(not is_instance_valid(smokva.party_opto) or smokva.party_opto.max_health == OptoFighter.MAX_HEALTH_OPTO + OptoFighter.DVORNIK_HEALTH_BONUS, "Opto gets the earned +20 controlled health")
	_check(is_equal_approx(OptoFighter.shield_seconds(false), OptoFighter.SHIELD_SECONDS * 1.25) and is_equal_approx(OptoFighter.shield_seconds(true), OptoFighter.MOVING_SHIELD_SECONDS * 1.25), "and his shields last 1.25 times as long")
	_check(int(GameState.inventory.get("elite_armor", 0)) == 1 and GameData.item("elite_armor").get("kind", "") == "armor", "the MC takes his Elite Armor")
	_check(_scene_texts().contains("navy underclothes") and _scene_texts().contains("white gloves"), "he takes the armor off down to his underclothes")
	await _capture("beaten")
	for i in 3:
		_skip()
		await _seconds(4.5)
	_skip()
	await _seconds(0.5)
	_check(_scene_texts().contains("My yard"), "the end scene plays once the Lasta has landed")
	_skip()
	await _frames(2)
	_check(_scene_texts().contains("You deserve it") and _scene_texts().contains("Gold on an old man"), "the MC gives Davor the Elite Armor and Davor refuses at first")
	_skip()
	await _frames(2)
	var davor: RaidSoldier = smokva.party_davor
	_check(GameState.davor_armored() and int(GameState.inventory.get("elite_armor", 0)) == 0, "Davor keeps the Elite Armor and the MC no longer has it")
	_check(davor.armor == 6 and davor.max_health == 460 and davor.strike_damage == 45, "on Davor it gives 6 armor, +200 health and +15 attack")
	_check(davor._sprite.texture.resource_path == GameState.DAVOR_ARMORED_ART, "Davor wears the gold armor sprite")
	_check(not smokva.dvornik_duel_active and not is_instance_valid(smokva.dvornik), "the duel is over")
	_check(not is_instance_valid(smokva.kizaru_pad_sprite) and smokva.lasta_sprite.position == SmokvaWorld.LASTA_AT, "the wreck is gone and the Lasta stands in her usual place")
	var back := true
	for companion in smokva._companions():
		back = back and companion.visible and smokva.party.playable(companion)
	_check(back and smokva.veki.visible and smokva.kreso_sprite.visible, "the companions, Veki and Krešo are back on the ground")
	_check(smokva._yard_soldiers.is_empty() and get_tree().get_nodes_in_group("dvornik_puddle").is_empty(), "the soldiers and the mud are gone")
	_check(smokva.story_status_text().contains("Smokva is free"), "the status says Smokva is free")
	await _capture("end")
	smokva.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "saving and loading after the duel")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	await _frames(3)
	_check(smokva != null and not smokva.dvornik_duel_active and smokva.lasta_sprite.position == SmokvaWorld.LASTA_AT and not is_instance_valid(smokva.kizaru_pad_sprite), "after a load the duel stays won")
	smokva.move_player(SmokvaWorld.DVORNIK_MC_AT)
	await _frames(3)
	_check(not smokva.dvornik_duel_active, "the yard is quiet afterwards")
	var loaded_davor: RaidSoldier = smokva.party_davor
	_check(not is_instance_valid(smokva.party_opto) or smokva.party_opto.max_health == OptoFighter.MAX_HEALTH_OPTO + OptoFighter.DVORNIK_HEALTH_BONUS, "after a load Opto keeps the earned health (%d)" % (smokva.party_opto.max_health if is_instance_valid(smokva.party_opto) else -1))
	_check(is_instance_valid(loaded_davor) and loaded_davor.armor == 6 and loaded_davor.max_health == 460 and loaded_davor.strike_damage == 45 and loaded_davor._sprite.texture.resource_path == GameState.DAVOR_ARMORED_ART, "after a load Davor still wears the Elite Armor")

func actors_projectiles() -> Array:
	return smokva.actors_root.get_children().filter(func(node) -> bool: return node is Projectile and not (node as Projectile).from_player)

## Puts Dvornik on his mark in the open yard and the MC 90 px from him with a free way between, after the short invulnerability of a hit.
func _place(dvornik: Dvornik, player: Node2D) -> void:
	dvornik.global_position = smokva._walkable(SmokvaWorld.DVORNIK_AT)
	for i in 16:
		var at := dvornik.global_position + Vector2(-90, 0).rotated(TAU * i / 16.0)
		if smokva.tiled_loader.is_walkable_position(at) and dvornik._clear_line(at) and dvornik._clear_line(at + Vector2(0, 45)):
			player.global_position = at
			break
	player._invulnerability = 0.0

## Waits until Dvornik is not in the middle of a power.
func _until_free(dvornik: Dvornik) -> void:
	for i in 600:
		if not is_instance_valid(dvornik) or dvornik.power() == "":
			break
		await get_tree().physics_frame
	if is_instance_valid(dvornik):
		dvornik._gap = 99.0

func _seconds(seconds: float) -> void:
	await _frames(int(ceil(seconds * Engine.physics_ticks_per_second)))

func _capture(label: String) -> void:
	var directory := OS.get_environment("DVORNIK_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))

func _skip() -> void:
	while ui.scene_playing() and ui.scene_lines_left() > 0:
		ui.advance_scene()
	if ui.scene_playing() and ui._scene_choices.is_empty():
		ui.advance_scene()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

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
	print("Dvornik duel smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
