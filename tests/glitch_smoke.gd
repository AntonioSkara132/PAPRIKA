extends Node

## Glitching and Davor's drills: learning Glitching I, the glitch meter's cost
## and refill, Evade (no hits land, bodies pass through, it ends on time), Combo
## with a sword (three strikes, each harder) and with a bow (three arrows, paid
## arrows used up), the C/X/Shift keys going to the body the player controls,
## the HUD bar, Davor's drills (+20 health once, faster walking and attacks),
## and the flags surviving a save and load.

var game: Node
var world: GameWorld
var player: Player
var failures := 0
var checks := 0
var notices: Array[String] = []
var ui_bar_for_fake := false
var used_moves: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "glitch tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	world = game.world as GameWorld
	player = world.player
	GameState.notification_requested.connect(func(message: String) -> void: notices.append(message))
	_still_enemies()
	player.glitch_move_used.connect(func(move: String) -> void: used_moves.append(move))

	await _check_learning()
	await _check_evade()
	await _check_sword_combo()
	await _check_bow_combo()
	await _check_fire_bolt()
	await _check_routing()
	await _check_hud()
	_check_drills()
	await _check_save()
	_finish()

func _check_learning() -> void:
	_check(GameState.glitch_level() == 0 and not GameState.knows_glitch_move("evade"), "a new game knows no Glitching")
	notices.clear()
	_check(not player.glitch_evade() and not player.is_phasing(), "Evade does nothing before it is learned")
	_check(not player.glitch_combo(), "Combo does nothing before it is learned")
	_check(notices.is_empty(), "an unknown move gives no notice")
	_check(used_moves.is_empty(), "a refused move sends no glitch_move_used")
	_check(GameState.learn_glitch(1), "Donat teaches Glitching I")
	_check(not GameState.learn_glitch(1), "Glitching I cannot be learned twice")
	_check(not GameState.learn_glitch(GameData.GLITCH_LEVELS.size()), "a level that does not exist cannot be learned")
	_check(GameState.glitch_level() == 1, "the MC knows level 1")
	_check(GameState.knows_glitch_move("evade") and GameState.knows_glitch_move("combo") and not GameState.knows_glitch_move("dash"), "Glitching I gives Evade and Combo, not Dash")
	_check(is_equal_approx(player.glitch_meter, player.glitch_meter_max()) and is_equal_approx(player.glitch_meter_max(), float(GameData.GLITCH.meter_max)), "the meter starts full")

func _check_evade() -> void:
	var layer := player.collision_layer
	player.glitch_meter = player.glitch_meter_max()
	_check(player.glitch_evade(), "Evade starts")
	_check(used_moves == ["evade"], "Evade sends glitch_move_used(\"evade\")")
	_check(player.is_phasing() and GlitchFx.active(player), "the MC phases and glitches")
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.evade_cost))) < 0.5, "Evade costs its share of the meter")
	_check(player.collision_layer == 0 and player.collision_mask & 1 != 0, "other bodies pass through, walls still block")
	_check(not player.glitch_evade(), "a second Evade cannot start while phasing")
	var health := GameState.health
	player.take_damage(10, player.global_position + Vector2(40, 0))
	_check(GameState.health == health, "no hit lands during Evade")
	await _physics_frames(roundi(float(GameData.GLITCH.evade_seconds) * 60.0) - 8)
	_check(player.is_phasing(), "Evade still runs just before its end")
	await _physics_frames(14)
	_check(not player.is_phasing() and player.collision_layer == layer, "Evade ends on time and the body is solid again")
	player.take_damage(4, player.global_position + Vector2(40, 0))
	_check(GameState.health < health, "hits land again after Evade")
	GameState.restore_health()
	player._invulnerability = 0.0

	player.glitch_meter = 0.0
	await _physics_frames(30)
	var expected := float(GameData.GLITCH.refill_per_second) * 0.5
	_check(absf(player.glitch_meter - expected) < 3.0, "the meter refills at its rate (%.1f, about %.1f)" % [player.glitch_meter, expected])
	player.glitch_meter = float(GameData.GLITCH.evade_cost) - 5.0
	notices.clear()
	used_moves.clear()
	_check(not player.glitch_evade() and not player.glitch_evade(), "Evade needs enough meter")
	_check(used_moves.is_empty(), "a refused Evade sends no glitch_move_used")
	_check(notices.count("Not enough glitch.") == 1, "a short meter says so once, not on every press")
	player.glitch_meter = player.glitch_meter_max()

func _check_sword_combo() -> void:
	GameState.inventory["tvrdium_sword"] = 1
	GameState.inventory["wood_bow"] = 1
	GameState.equipment["weapon"] = "tvrdium_sword"
	var weapon := GameState.weapon_definition()
	var target := _dummy(player.global_position + Vector2(0, 12))
	player.facing = Vector2.DOWN
	player._attack_cooldown = 0.0
	var hits: Array[int] = []
	var last := target.health
	used_moves.clear()
	_check(player.glitch_combo(), "Combo starts with a sword")
	_check(used_moves == ["combo"], "Combo sends glitch_move_used(\"combo\")")
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.combo_cost))) < 0.5, "Combo costs its share of the meter")
	_check(player.is_comboing() and GlitchFx.active(player) and not player.is_phasing(), "Combo glitches the look but is not Evade")
	_check(not player.glitch_combo(), "Combos cannot overlap")
	var health := GameState.health
	player._invulnerability = 0.0
	player.take_damage(4, player.global_position + Vector2(40, 0))
	_check(GameState.health < health, "hits still land during a Combo")
	GameState.restore_health()
	var cooldown_after := -1.0
	for frame in 40:
		if target.health != last:
			hits.append(last - target.health)
			last = target.health
		if cooldown_after < 0.0 and not player.is_comboing():
			cooldown_after = player._attack_cooldown
		await get_tree().physics_frame
	if target.health != last:
		hits.append(last - target.health)
	var base := GameData.weapon_damage(weapon)
	var expected: Array[int] = []
	for i in int(GameData.GLITCH.combo_hits):
		expected.append(GameState.brine_damage(roundi(base * (1.0 + float(GameData.GLITCH.combo_growth) * i))))
	_check(hits == expected, "three strikes, each harder (%s, expected %s)" % [hits, expected])
	_check(not player.is_comboing() and cooldown_after > 0.0, "the ordinary cooldown follows the Combo")
	target.queue_free()
	await get_tree().physics_frame

func _check_bow_combo() -> void:
	GameState.equipment["weapon"] = "wood_bow"
	GameState.inventory["bronze_arrow"] = 5
	GameState.select_arrows("bronze_arrow")
	player.glitch_meter = player.glitch_meter_max()
	player._attack_cooldown = 0.0
	var arrows_before := _player_arrows()
	_check(player.glitch_combo() and _player_arrows() == arrows_before + 1, "Combo starts with a bow and the first arrow flies at once")
	await _physics_frames(40)
	_check(int(GameState.inventory.get("bronze_arrow", 0)) == 5 - int(GameData.GLITCH.combo_hits), "each arrow of the Combo uses up a paid arrow")
	GameState.equipment["weapon"] = "tvrdium_sword"

## A Fire Bolt hits the body in its way for its damage and bursts there: a
## second body close beside it takes the blast damage, one far off nothing.
func _check_fire_bolt() -> void:
	GameState.equipment["weapon"] = "wood_bow"
	GameState.inventory["fire_arrow"] = 2
	GameState.select_arrows("fire_arrow")
	player.facing = Vector2.DOWN
	var hit := _dummy(player.global_position + Vector2(0, 40))
	var near := _dummy(player.global_position + Vector2(18, 44))
	var far := _dummy(player.global_position + Vector2(90, 40))
	# Switched-off bodies leave the physics world; these stay in it to be hit.
	for e: Enemy in [hit, near, far]:
		e.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
		e.process_mode = Node.PROCESS_MODE_INHERIT
		e.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().physics_frame
	player._fire_arrow(160.0)
	await _physics_frames(30)
	var bolt := GameData.item("fire_arrow")
	_check(1000 - hit.health == GameState.brine_damage(int(bolt["damage"])), "a Fire Bolt hits for its damage (%d)" % (1000 - hit.health))
	_check(1000 - near.health == GameState.brine_damage(int(bolt["blast_damage"])), "its burst hurts a body beside the one it hit (%d)" % (1000 - near.health))
	_check(far.health == 1000, "the burst does not reach far off")
	_check(int(GameState.inventory.get("fire_arrow", 0)) == 1, "a Fire Bolt is used up")
	for e in [hit, near, far]:
		e.queue_free()
	GameState.inventory.erase("fire_arrow")
	GameState.select_arrows(GameState.BASIC_ARROW)
	GameState.equipment["weapon"] = "tvrdium_sword"
	await get_tree().physics_frame

## Counts the player's arrows in flight.
func _player_arrows() -> int:
	var count := 0
	for node in player.get_parent().get_children():
		if node is Projectile and (node as Projectile).from_player and not node.is_queued_for_deletion():
			count += 1
	return count

## C, X and Shift go to the body the player controls. A fake squad member with
## the glitch methods stands in for Donat.
func _check_routing() -> void:
	player.glitch_meter = player.glitch_meter_max()
	_check(_press("glitch_dash") and not player.is_phasing() and is_equal_approx(player.glitch_meter, player.glitch_meter_max()), "Shift does nothing in the MC's own body")
	_check(_press("glitch_evade") and player.is_phasing(), "C makes the MC evade")
	await _physics_frames(40)
	var script := GDScript.new()
	script.source_code = "extends Villager\nvar calls: Array[String] = []\nvar glitch_meter := 40.0\nfunc glitch_meter_max() -> float:\n\treturn 80.0\nfunc glitch_evade() -> bool:\n\tcalls.append(\"evade\")\n\treturn true\nfunc glitch_combo() -> bool:\n\tcalls.append(\"combo\")\n\treturn true\nfunc glitch_dash() -> bool:\n\tcalls.append(\"dash\")\n\treturn true\n"
	script.reload()
	var fake: Villager = script.new()
	fake.configure("res://art/concepts/source/villager1.png", "glitch_test_fake", player.global_position + Vector2(60, 0))
	fake.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(fake)
	GameState.squad_deployed = true
	GameState.controlled_member_id = "glitch_test_fake"
	_check(world.controlled_actor() == fake, "the fake body is the one the player controls")
	var meter := player.glitch_meter
	_press("glitch_evade")
	_press("glitch_combo")
	_press("glitch_dash")
	_check(fake.get("calls") == ["evade", "combo", "dash"], "C, X and Shift go to the controlled body (%s)" % [fake.get("calls")])
	fake.set("calls", [] as Array[String])
	_key(KEY_SPACE, true, false)
	_key(KEY_RIGHT, false, true)
	_key(KEY_SHIFT)
	_key(KEY_SHIFT, false, false, false)
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	_check(fake.get("calls") == ["combo", "evade", "dash", "dash"], "Shift + Space, Ctrl + a direction, Shift alone and a double tap go there too (%s)" % [fake.get("calls")])
	_key(KEY_SHIFT)
	_key(KEY_SPACE, true, false)
	_key(KEY_SHIFT, false, false, false)
	_key(KEY_UP)
	OS.delay_msec(int(Player.DOUBLE_TAP_SECONDS * 1000.0) + 80)
	_key(KEY_UP)
	_check(fake.get("calls") == ["combo", "evade", "dash", "dash", "combo"], "Shift let go after a chord, or two slow taps, do not dash (%s)" % [fake.get("calls")])
	_check(not player.is_phasing() and not player.is_comboing() and is_equal_approx(player.glitch_meter, meter), "the MC's own body does not glitch then")
	ui_bar_for_fake = _bar_shows(40.0, 80.0)
	_check(ui_bar_for_fake, "the HUD bar shows the controlled body's meter")
	GameState.controlled_member_id = "player"
	GameState.squad_deployed = false
	fake.queue_free()
	await get_tree().physics_frame

func _check_hud() -> void:
	await get_tree().process_frame
	var bar: ProgressBar = game.game_ui.glitch_bar
	_check(bar.visible and is_equal_approx(bar.max_value, player.glitch_meter_max()), "the HUD bar shows the MC's meter once he knows Glitching")
	var status_panel := bar.get_parent().get_parent() as Control
	_check(status_panel.get_rect().end.y <= 75.0, "the status panel still fits above the notice panel (%.0f)" % status_panel.get_rect().end.y)
	GameState.defeated_persistent_enemies.erase(GameState.GLITCH_FLAG_PREFIX + "1")
	await get_tree().process_frame
	_check(not bar.visible, "no glitch bar before Glitching is learned")
	GameState.learn_glitch(1)
	await get_tree().process_frame

func _bar_shows(value: float, maximum: float) -> bool:
	var ui: GameUI = game.game_ui
	ui._refresh_glitch_bar()
	return ui.glitch_bar.visible and is_equal_approx(ui.glitch_bar.value, value) and is_equal_approx(ui.glitch_bar.max_value, maximum)

func _check_drills() -> void:
	_check(not GameState.davor_drills_done() and is_equal_approx(GameState.move_speed_scale(), 1.0) and is_equal_approx(GameState.attack_speed_scale(), 1.0), "no boost before Davor's drills")
	var weapon := GameState.weapon_definition()
	var cooldown := player._weapon_cooldown(weapon)
	var before := GameState.max_health
	GameState.health = 3
	_check(GameState.complete_davor_drills(), "Davor's drills finish")
	_check(GameState.max_health == before + GameData.DAVOR_DRILL_HEALTH and GameState.health == GameState.max_health, "the drills give +%d max health and full health" % GameData.DAVOR_DRILL_HEALTH)
	_check(not GameState.complete_davor_drills() and GameState.max_health == before + GameData.DAVOR_DRILL_HEALTH, "the drills count only once")
	_check(is_equal_approx(GameState.move_speed_scale(), GameData.DAVOR_DRILL_SPEED_SCALE) and is_equal_approx(GameState.attack_speed_scale(), GameData.DAVOR_DRILL_ATTACK_SPEED_SCALE), "faster walking and attacks after the drills")
	_check(is_equal_approx(player._weapon_cooldown(weapon), cooldown / GameData.DAVOR_DRILL_ATTACK_SPEED_SCALE), "the attack cooldown is shorter after the drills")

func _check_save() -> void:
	var max_health := GameState.max_health
	_check(GameState.save_game(), "saving with Glitching and the drills")
	GameState.defeated_persistent_enemies.erase(GameState.GLITCH_FLAG_PREFIX + "1")
	GameState.defeated_persistent_enemies.erase(GameState.DAVOR_DRILLS_FLAG)
	GameState.max_health = GameData.STARTING_MAX_HEALTH
	_check(game._load_saved_game(), "loading the save")
	await get_tree().process_frame
	_check(GameState.glitch_level() == 1 and GameState.knows_glitch_move("combo"), "Glitching I survives the save")
	_check(GameState.davor_drills_done() and GameState.max_health == max_health, "the drills and their health survive the save (%d, expected %d)" % [GameState.max_health, max_health])

## A key going down (or up), with Shift or Ctrl held, sent to the player.
func _key(code: Key, shift: bool = false, ctrl: bool = false, down: bool = true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.shift_pressed = shift or (code == KEY_SHIFT and down)
	event.ctrl_pressed = ctrl
	event.pressed = down
	player._unhandled_input(event)

func _press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	player._unhandled_input(event)
	return true

func _dummy(at: Vector2) -> Enemy:
	var enemy := Enemy.new()
	enemy.configure("wolf", "res://art/concepts/source/wolf.png", at, "glitch_test_dummy")
	enemy.definition["armor"] = 0
	enemy.max_health = 1000
	enemy.health = 1000
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	world.actors_root.add_child(enemy)
	return enemy

## Stops the world's own monsters so nothing else hits the MC or stands in front.
func _still_enemies() -> void:
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy:
			(node as Node).process_mode = Node.PROCESS_MODE_DISABLED
			(node as Node2D).global_position += Vector2(4000, 4000)

func _physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Glitch smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
