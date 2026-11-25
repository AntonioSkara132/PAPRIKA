extends Node

## Glitching III, the MC's ground glitching (GroundGlitch, Player.glitch_ground):
## - each of Ground Trap, Ground Wave and Ground Wall is learned on its own, and
##   all three make Glitching III; F, Y and B run them, and F and B are left to
##   the world while the move is unknown; the pack line and the HUD help list
##   them;
## - Ground Trap is aimed: F held shows a marker ahead, the movement keys move
##   it up to trap_reach while the MC stands still, nothing is spent until F is
##   let go, and the trap springs under the marker; a panel opening cancels it;
## - Ground Trap holds a walking enemy where it stands, it can still be hit, it
##   walks again when the trap ends; a boss breaks free after trap_boss_seconds;
## - Ground Wave hits an enemy behind a wall that stops an arrow;
## - Ground Wall stops an enemy arrow and a walking enemy, blocks its tiles in
##   the walking grid while it stands, and crumbles after wall_seconds;
## - costs and cooldowns;
## - the moves work only in the MC's own body and not under Mladen's seal;
## - a save and load keeps the learned moves;
## - the moves on a second world (Paprika village).
## Run in a window with GLITCH_THREE_SCREENSHOT_DIR set to save a picture of
## each move.

var game: Node
var ui: GameUI
var failures := 0
var checks := 0
var shots_dir := ""

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Glitching III tests require an isolated save directory")
		_finish()
		return
	if DisplayServer.get_name() != "headless":
		shots_dir = OS.get_environment("GLITCH_THREE_SCREENSHOT_DIR")
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	var smokva := await _to_smokva()
	if smokva == null:
		_finish()
		return
	_check_learning(smokva)
	await _check_trap(smokva)
	await _check_wave(smokva)
	await _check_wall(smokva)
	await _check_wall_aim(smokva)
	await _check_cooldowns(smokva)
	await _check_own_body(smokva)
	smokva = await _check_save_load(smokva)
	await _check_other_world()
	_finish()

# ---------- setup ----------

func _to_smokva() -> SmokvaWorld:
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning", GameState.DAVOR_DRILLS_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met", "opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	GameState.learn_glitch(2)
	for item in ["iron_sword", "iron_armor"]:
		GameState.add_item(item)
		GameState.equip_item(item)
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	var smokva := game.world as SmokvaWorld
	_check(smokva != null and smokva.flight() == "skamp", "the Lasta flies from Skamp")
	if smokva != null:
		ui.cancel_scene()
		smokva.training.stop()
		if smokva.area() != "deck":
			smokva.move_player(smokva.marker("deck_entry"))
		_park_companions(smokva)
	return smokva

## Donat, Davor and Opto stand still to the left of the test spot, so they
## neither hit the test's wolves nor block the MC.
func _park_companions(smokva: SmokvaWorld) -> void:
	var at := _open_spot(smokva)
	var k := 0
	for companion: Node2D in [smokva.party_donat, smokva.party_davor, smokva.party_opto]:
		if not is_instance_valid(companion):
			continue
		companion.global_position = smokva.tiled_loader.nearest_walkable_position(at + Vector2(-60 - 14 * k, -30))
		companion.process_mode = Node.PROCESS_MODE_DISABLED
		k += 1

## A clear spot on the deck with room in every direction.
func _open_spot(smokva: SmokvaWorld) -> Vector2:
	var center := smokva.tiled_loader.nearest_walkable_position(smokva.training.dummy.global_position + Vector2(0, 40)) if smokva.training.dummy != null else smokva.player.global_position
	return center

func _ready_player(smokva: SmokvaWorld, at: Vector2, facing: Vector2) -> Player:
	var player := smokva.player
	player.cancel_trap_aim()
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.facing = facing
	player.glitch_meter = player.glitch_meter_max()
	for move in player._ground_cooldowns:
		player._ground_cooldowns[move] = 0.0
	GameState.restore_health()
	return player

## A wolf with a lot of health. `still` keeps it out of its own physics step.
func _wolf(smokva: SmokvaWorld, at: Vector2, still: bool) -> Enemy:
	var enemy := Enemy.new()
	enemy.configure("wolf", "res://art/concepts/source/wolf.png", at, "glitch_three_wolf_%d" % randi())
	enemy.max_health = 1000
	enemy.health = 1000
	enemy.relentless = true
	if still:
		enemy.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	smokva.actors_root.add_child(enemy)
	return enemy

func _clear_effects(smokva: SmokvaWorld) -> void:
	for node in smokva.actors_root.get_children():
		if node is GroundGlitch:
			node.queue_free()

# ---------- learning and keys ----------

func _check_learning(smokva: SmokvaWorld) -> void:
	var player := smokva.player
	_check(GameData.GLITCH_LEVELS.size() == 4 and GameData.GLITCH_LEVELS[3]["moves"] == ["ground_trap", "ground_wave", "ground_wall"], "GLITCH_LEVELS has Glitching III with the three ground moves")
	_check(GameState.glitch_level() == 2, "the MC starts at Glitching II")
	for move: String in ["ground_trap", "ground_wave", "ground_wall"]:
		_check(not GameState.knows_glitch_move(move), "%s is not known before it is learned" % move)
		_check(not player.glitch_ground(move), "%s does nothing before it is learned" % move)
	for pair: Array in [["glitch_trap", KEY_F], ["glitch_wave", KEY_Y], ["glitch_wall", KEY_B]]:
		var keys := InputMap.action_get_events(String(pair[0])).map(func(e: InputEvent) -> int: return (e as InputEventKey).physical_keycode if e is InputEventKey else 0)
		_check(keys == [pair[1]], "%s is on %s (%s)" % [pair[0], OS.get_keycode_string(pair[1]), keys])
	# F and B stay with the world while the moves are unknown.
	_check(not _key_handled(player, KEY_F) and not _key_handled(player, KEY_B), "F and B are not taken while the moves are unknown")
	_check(GameState.learn_glitch_move("ground_wave") and GameState.knows_glitch_move("ground_wave"), "Ground Wave is learned on its own")
	_check(not GameState.knows_glitch_move("ground_trap") and not GameState.knows_glitch_move("ground_wall") and GameState.glitch_level() == 2, "learning one ground move does not teach the others or the level")
	_check(not GameState.learn_glitch_move("ground_wave"), "a move cannot be learned twice")
	_check(GameState.learn_glitch_move("ground_trap") and GameState.glitch_level() == 2, "Ground Trap is learned on its own")
	_check(_key_handled(player, KEY_F) and not _key_handled(player, KEY_B), "F is taken once Ground Trap is known, B still is not")
	_clear_effects(smokva)
	_check(GameState.learn_glitch_move("ground_wall") and GameState.glitch_level() == 3, "all three ground moves make Glitching III")
	_check(GameState.glitch_moves_text() == "C Evade  X Combo  Z Repeat  G Phase Strike  hold F Ground Trap  Y Ground Wave  B Ground Wall", "the pack line lists the moves (%s)" % GameState.glitch_moves_text())
	ui._refresh_glitch_bar()
	_check(ui._ground_keys_label.visible and ui._ground_keys_label.text == "hold F ground trap  Y ground wave (hold to steer)  B ground wall", "the HUD names the ground keys (%s)" % ui._ground_keys_label.text)
	_clear_effects(smokva)

func _key_handled(player: Player, code: Key) -> bool:
	var before := get_tree().get_nodes_in_group("ground_trap").size() + get_tree().get_nodes_in_group("ground_wave").size() + get_tree().get_nodes_in_group("ground_wall").size()
	player.glitch_meter = player.glitch_meter_max()
	for move in player._ground_cooldowns:
		player._ground_cooldowns[move] = 0.0
	_key(player, code)
	var after := get_tree().get_nodes_in_group("ground_trap").size() + get_tree().get_nodes_in_group("ground_wave").size() + get_tree().get_nodes_in_group("ground_wall").size()
	# F starts aiming the trap instead.
	var aimed := player.aiming_trap()
	player.cancel_trap_aim()
	return after > before or aimed

# ---------- Ground Trap ----------

func _check_trap(smokva: SmokvaWorld) -> void:
	var at := _open_spot(smokva)
	var player := _ready_player(smokva, at, Vector2.RIGHT)
	var wolf := _wolf(smokva, at + Vector2(70, 0), false)
	await _frames(20)
	_check(wolf.global_position.distance_to(at + Vector2(70, 0)) > 2.0, "the wolf walks before the trap (%s)" % wolf.global_position)
	# The wolf stops where it is, so the test can aim at it.
	wolf.process_mode = Node.PROCESS_MODE_DISABLED
	player.facing = Vector2.RIGHT
	_key(player, KEY_F)
	var aim := player._trap_aim
	_check(player.aiming_trap() and aim.global_position.distance_to(player.global_position + Vector2(float(GameData.GLITCH.trap_aim_start), 0)) < 1.0, "holding F shows the trap marker %d px ahead" % int(GameData.GLITCH.trap_aim_start))
	_check(_ground_count() == 0 and player.glitch_meter == player.glitch_meter_max(), "nothing is spent while aiming")
	var mc_at := player.global_position
	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	_check(player.global_position.distance_to(mc_at) < 0.5, "the MC stands still while aiming")
	var reach := float(GameData.GLITCH.trap_reach)
	_check(absf(aim.global_position.distance_to(player.global_position) - reach) < 1.0, "the marker moves with the movement keys up to %d px (%.0f)" % [int(reach), aim.global_position.distance_to(player.global_position)])
	# Back onto the wolf.
	aim.global_position = wolf.global_position + Vector2(3, 0)
	await get_tree().physics_frame
	_check(aim.covers_enemy(), "the marker shows when an enemy stands inside it")
	_key_up(player, KEY_F)
	_check(not player.aiming_trap() and not is_instance_valid(aim) or aim.is_queued_for_deletion(), "letting go of F removes the marker")
	var trap := get_tree().get_first_node_in_group("ground_trap") as GroundGlitch
	_check(trap != null and trap.global_position.distance_to(wolf.global_position + Vector2(3, 0)) < 1.0, "the trap springs under the marker")
	wolf.process_mode = Node.PROCESS_MODE_INHERIT
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.trap_cost))) < 0.5, "Ground Trap costs %d glitch" % int(GameData.GLITCH.trap_cost))
	await get_tree().physics_frame
	var held_at := wolf.global_position
	await _frames(60)
	_check(trap != null and trap.holds(wolf) and wolf.is_in_group("ground_trapped"), "the wolf is held")
	_check(wolf.global_position.distance_to(held_at) < 0.5, "a held wolf does not move (%.1f px in a second)" % wolf.global_position.distance_to(held_at))
	await _shot("ground_trap")
	var health := wolf.health
	player.global_position = wolf.global_position - Vector2(20, 0)
	player.facing = Vector2.RIGHT
	player._attack_cooldown = 0.0
	player._attack()
	_check(wolf.health < health, "a held wolf can still be hit (%d -> %d)" % [health, wolf.health])
	player.global_position = at
	var lasted := 1.0 + 2.0 / 60.0
	while is_instance_valid(trap) and lasted < float(GameData.GLITCH.trap_seconds) + 1.0:
		await get_tree().physics_frame
		lasted += 1.0 / 60.0
	_check(not is_instance_valid(trap) and not wolf.is_in_group("ground_trapped") and absf(lasted - float(GameData.GLITCH.trap_seconds)) < 0.15, "the trap ends after %.1f s (%.2f)" % [float(GameData.GLITCH.trap_seconds), lasted])
	var free_at := wolf.global_position
	await _frames(10)
	_check(wolf.global_position.distance_to(free_at) > 1.0, "the wolf walks again after the trap")
	wolf.queue_free()
	# A boss breaks free sooner.
	player = _ready_player(smokva, at, Vector2.RIGHT)
	var dvornik := Dvornik.create(at + Vector2(30, 0), "glitch_three_dvornik")
	smokva.actors_root.add_child(dvornik)
	dvornik.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	dvornik.process_mode = Node.PROCESS_MODE_DISABLED
	var small := _wolf(smokva, at + Vector2(36, 8), true)
	await get_tree().physics_frame
	_check(GroundGlitch.is_boss(dvornik) and not GroundGlitch.is_boss(small), "Dvornik counts as a boss, a wolf does not")
	_check(player.glitch_ground("ground_trap"), "a trap on Dvornik")
	await _frames(3)
	_check(GroundGlitch.trapped(dvornik) and GroundGlitch.trapped(small), "it holds Dvornik and the wolf beside him")
	await _frames(roundi(float(GameData.GLITCH.trap_boss_seconds) * 60.0) + 2)
	_check(not GroundGlitch.trapped(dvornik) and GroundGlitch.trapped(small), "Dvornik breaks free after %.1f s, the wolf is still held" % float(GameData.GLITCH.trap_boss_seconds))
	await _frames(10)
	_check(not GroundGlitch.trapped(dvornik), "the same trap does not catch Dvornik again")
	dvornik.queue_free()
	small.queue_free()
	_clear_effects(smokva)
	await get_tree().physics_frame
	# A panel opening while aiming cancels the trap and spends nothing.
	player = _ready_player(smokva, at, Vector2.RIGHT)
	_key(player, KEY_F)
	_check(player.aiming_trap(), "aiming again")
	ui.open_inventory()
	await _frames(2)
	_check(not player.aiming_trap() and _ground_count() == 0 and player.glitch_meter == player.glitch_meter_max() and player.ground_cooldown("ground_trap") == 0.0, "opening the pack cancels the aim, with nothing spent")
	ui.close_modal()
	await _frames(2)

# ---------- Ground Wave ----------

func _check_wave(smokva: SmokvaWorld) -> void:
	var at := _open_spot(smokva)
	var player := _ready_player(smokva, at, Vector2.RIGHT)
	# An obstacle between the MC and the wolf, solid like the map's walls.
	var block := StaticBody2D.new()
	block.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 60)
	shape.shape = rect
	block.add_child(shape)
	var crate := ColorRect.new()
	crate.color = Color("6b4a2b")
	crate.size = rect.size
	crate.position = -rect.size * 0.5
	block.add_child(crate)
	smokva.actors_root.add_child(block)
	block.global_position = at + Vector2(40, 0)
	var wolf := _wolf(smokva, at + Vector2(90, 0), true)
	var behind := _wolf(smokva, at + Vector2(140, 0), true)
	var beside := _wolf(smokva, at + Vector2(90, 40), true)
	await _frames(2)
	# An arrow is stopped by the obstacle.
	var arrow := Projectile.new()
	smokva.actors_root.add_child(arrow)
	arrow.configure(at + Vector2(10, 0), Vector2.RIGHT, 20, 260.0, 160.0, true)
	await _frames(30)
	_check(wolf.health == 1000, "an arrow does not get past the obstacle (%d)" % wolf.health)
	var expected := GameState.brine_damage(int(GameData.GLITCH.wave_damage) + roundi(GameData.weapon_damage(GameState.weapon_definition()) * float(GameData.GLITCH.wave_weapon_share)))
	_key(player, KEY_Y)
	_check(get_tree().get_first_node_in_group("ground_wave") == null, "the wave waits for Y to be let go")
	_key_up(player, KEY_Y)
	var wave := get_tree().get_first_node_in_group("ground_wave") as GroundGlitch
	_check(wave != null, "Y sends a Ground Wave")
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.wave_cost))) < 0.5, "Ground Wave costs %d glitch" % int(GameData.GLITCH.wave_cost))
	await _frames(12)
	await _shot("ground_wave")
	await _frames(30)
	var dealt := 1000 - wolf.health
	var armored := GameData.armored_damage(expected, int(wolf.definition.get("armor", 0)))
	_check(dealt > 0, "the wave goes under the obstacle and hits the wolf (%d)" % dealt)
	_check(dealt == armored or dealt == expected, "it hits for %d (%d)" % [expected, dealt])
	_check(behind.health == 1000 - dealt, "it hits the wolf behind too, once (%d)" % (1000 - behind.health))
	_check(beside.health == 1000, "a wolf off the line is not hit")
	_check(dealt > GameState.brine_damage(GameData.weapon_damage(GameState.weapon_definition())), "it hits harder than a sword blow")
	block.queue_free()
	for w in [wolf, behind, beside]:
		w.queue_free()
	_clear_effects(smokva)
	await get_tree().physics_frame

# ---------- Ground Wall ----------

func _check_wall(smokva: SmokvaWorld) -> void:
	var at := _open_spot(smokva)
	var player := _ready_player(smokva, at, Vector2.RIGHT)
	_key(player, KEY_B)
	_check(get_tree().get_first_node_in_group("ground_wall") == null, "the wall waits for B to be let go")
	_key_up(player, KEY_B)
	var wall := get_tree().get_first_node_in_group("ground_wall") as GroundGlitch
	_check(wall != null and wall.standing(), "a tap of B raises a Ground Wall")
	if wall == null:
		return
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.wall_cost))) < 0.5, "Ground Wall costs %d glitch" % int(GameData.GLITCH.wall_cost))
	var rect := wall.wall_rect()
	_check(rect.position.x > at.x and rect.size.y > rect.size.x and rect.has_point(Vector2(rect.position.x + 1, at.y)), "it stands across the way the MC faces, in front of him (%s)" % rect)
	var loader := smokva.tiled_loader
	var cell_center := rect.get_center()
	_check(not loader.is_walkable_position(cell_center), "its tiles are solid in the walking grid")
	var path := loader.get_walk_path(at + Vector2(-4, 0), at + Vector2(70, 0))
	_check(not path.is_empty() and Array(path).all(func(p: Vector2) -> bool: return not rect.grow(-1.0).has_point(p)), "a walking path goes round it (%d points)" % path.size())
	await _frames(8)
	# An enemy arrow at the MC from the far side.
	var health := GameState.health
	var arrow := Projectile.new()
	smokva.actors_root.add_child(arrow)
	arrow.configure(at + Vector2(80, 0), Vector2.LEFT, 25, 220.0, 160.0, false)
	await _frames(30)
	_check(not is_instance_valid(arrow) and GameState.health == health, "the wall stops an enemy arrow (health %d -> %d)" % [health, GameState.health])
	# A wolf running at the MC from the far side.
	var wolf := _wolf(smokva, at + Vector2(70, 0), false)
	await _shot("ground_wall")
	var inside := false
	var far_side_at_20 := false
	for i in 60:
		await get_tree().physics_frame
		if is_instance_valid(wall) and wall.standing():
			inside = inside or rect.grow(-1.0).has_point(wolf.global_position)
		if i == 20:
			far_side_at_20 = wolf.global_position.x > rect.end.x
	_check(not inside, "the wolf never walks into the wall")
	_check(far_side_at_20, "a third of a second later the wolf is still on the far side (%s)" % wolf.global_position)
	wolf.queue_free()
	var stood := 99.0 / 60.0
	while is_instance_valid(wall) and wall.standing() and stood < float(GameData.GLITCH.wall_seconds) + 1.0:
		await get_tree().physics_frame
		stood += 1.0 / 60.0
	_check(is_instance_valid(wall) and not wall.standing() and not wall.is_in_group("ground_wall") and absf(stood - float(GameData.GLITCH.wall_seconds)) < 0.15, "the wall crumbles after %.1f s (%.2f)" % [float(GameData.GLITCH.wall_seconds), stood])
	await get_tree().physics_frame
	_check(loader.is_walkable_position(cell_center), "its tiles are walkable again")
	await _frames(30)
	_check(not is_instance_valid(wall), "and it is gone")
	# Opening it does not open a map wall under it.
	var solid_cell := Vector2i(-1, -1)
	for y in loader.map_size.y / loader.tile_size.y:
		for x in loader.map_size.x / loader.tile_size.x:
			var c := Vector2i(x, y)
			if not loader.is_walkable_position(Vector2(c * loader.tile_size) + Vector2(loader.tile_size) * 0.5):
				solid_cell = c
				break
		if solid_cell.x >= 0:
			break
	if solid_cell.x >= 0:
		var where := Vector2(solid_cell * loader.tile_size) + Vector2(loader.tile_size) * 0.5
		loader.add_runtime_group("glitch_three_test", [solid_cell] as Array[Vector2i], false)
		loader.remove_runtime_group("glitch_three_test")
		_check(not loader.is_walkable_position(where), "removing a runtime group leaves the map's own solid tile solid")

# ---------- placing the wall ----------

func _check_wall_aim(smokva: SmokvaWorld) -> void:
	_clear_effects(smokva)
	await _frames(2)
	var at := _open_spot(smokva)
	var player := _ready_player(smokva, at, Vector2.RIGHT)
	_key(player, KEY_B)
	await _frames(roundi(float(GameData.GLITCH.wall_aim_delay) * 60.0) + 3)
	_check(player.placing_wall() and get_tree().get_first_node_in_group("ground_wall") == null, "holding B shows the wall's outline instead of raising it")
	_check(player.glitch_meter == player.glitch_meter_max(), "nothing is spent while placing the wall")
	var mc_at := player.global_position
	Input.action_press("move_down")
	await _frames(15)
	Input.action_release("move_down")
	_check(player.global_position.distance_to(mc_at) < 0.5, "the MC stands still while placing it")
	var outline := player._wall_aim.wall_rect()
	_key_up(player, KEY_B)
	var wall := get_tree().get_first_node_in_group("ground_wall") as GroundGlitch
	_check(wall != null and wall.wall_rect().is_equal_approx(outline), "letting go raises the wall on its outline (%s, %s)" % [wall.wall_rect() if wall != null else Rect2(), outline])
	_check(not player.placing_wall(), "the outline is gone")
	_check(wall != null and wall.material is ShaderMaterial, "the wall is drawn as lifted floor")
	await _frames(15)
	_check(wall != null and absf(wall.lift - float(GameData.GLITCH.wall_rise)) < 0.01, "the floor rises %d px" % int(GameData.GLITCH.wall_rise))
	_clear_effects(smokva)
	await _frames(2)
	# Escape cancels the outline, with nothing spent and no pause.
	player = _ready_player(smokva, at, Vector2.RIGHT)
	_key(player, KEY_B)
	await _frames(roundi(float(GameData.GLITCH.wall_aim_delay) * 60.0) + 3)
	_key(player, KEY_ESCAPE)
	_key_up(player, KEY_B)
	await _frames(2)
	_check(not player.placing_wall() and get_tree().get_first_node_in_group("ground_wall") == null and player.glitch_meter == player.glitch_meter_max() and not get_tree().paused, "Escape cancels placing the wall, spends nothing and does not pause")
	# The snake wave: steered while Y is held.
	player = _ready_player(smokva, at, Vector2.RIGHT)
	var below := _wolf(smokva, at + Vector2(68, -60), true)
	_key(player, KEY_Y)
	await _frames(roundi(float(GameData.GLITCH.wall_aim_delay) * 60.0) + 3)
	var snake := player._snake
	_check(player.steering_wave() and snake != null and snake.steered, "holding Y sends a snake wave")
	_check(absf(player.glitch_meter - (player.glitch_meter_max() - float(GameData.GLITCH.wave_cost))) < 1.0, "the snake wave costs what a wave costs")
	mc_at = player.global_position
	await _frames(10)
	Input.action_press("move_up")
	await _frames(40)
	Input.action_release("move_up")
	var head := snake.head_position()
	_check(player.global_position.distance_to(mc_at) < 0.5, "the MC stands still while steering")
	_check(head.y < at.y - 25.0 and head.x > at.x + 15.0, "the movement keys turn its head (%s from %s)" % [head, at])
	_check(snake._path.size() > 5 and absf(snake.direction.angle_to(Vector2.RIGHT)) > 0.5, "it leaves a winding trail")
	await _shot("ground_snake")
	_check(snake.hit_count() >= 1 and below.health < below.max_health, "it hits the wolf it is steered over (%d/%d)" % [below.health, below.max_health])
	_key_up(player, KEY_Y)
	await _frames(1)
	_check(not player.steering_wave() and not snake.snaking(), "letting go of Y stops it")
	# Steered off the deck it stops at the edge.
	_clear_effects(smokva)
	await _frames(2)
	player = _ready_player(smokva, at, Vector2.DOWN)
	_key(player, KEY_Y)
	await _frames(roundi(float(GameData.GLITCH.wall_aim_delay) * 60.0) + 3)
	snake = player._snake
	# The deck floor ends 1.5 tiles below this spot; the rail and space follow.
	var last_head := snake.head_position()
	var ran := 0.0
	Input.action_press("move_down")
	for frame in 60:
		if not is_instance_valid(snake) or not snake.snaking():
			break
		last_head = snake.head_position()
		ran = snake._head
		await _frames(1)
	Input.action_release("move_down")
	_check(not player.steering_wave() and ran < float(GameData.GLITCH.wave_snake_length) and last_head.y <= at.y + 56.0, "steered off the deck it stops at the edge (head at %s, from %s)" % [last_head, at])
	_key_up(player, KEY_Y)
	await _frames(1)
	below.queue_free()
	_clear_effects(smokva)
	await _frames(2)
	player = _ready_player(smokva, at, Vector2.RIGHT)
	_key(player, KEY_F)
	_key(player, KEY_ESCAPE)
	_key_up(player, KEY_F)
	await _frames(2)
	_check(not player.aiming_trap() and _ground_count() == 0 and not get_tree().paused, "Escape cancels aiming the trap")
	_clear_effects(smokva)
	await _frames(2)

# ---------- cooldowns ----------

func _check_cooldowns(smokva: SmokvaWorld) -> void:
	var at := _open_spot(smokva)
	for move: String in ["ground_trap", "ground_wave", "ground_wall"]:
		var player := _ready_player(smokva, at, Vector2.RIGHT)
		var short := move.trim_prefix("ground_")
		_check(player.glitch_ground(move), "%s works" % move)
		_check(absf(player.ground_cooldown(move) - float(GameData.GLITCH[short + "_cooldown"])) < 0.05, "%s then cools down for %.0f s" % [move, float(GameData.GLITCH[short + "_cooldown"])])
		player.glitch_meter = player.glitch_meter_max()
		_check(not player.glitch_ground(move) and player.glitch_meter == player.glitch_meter_max(), "%s cannot be used again during its cooldown, and costs nothing then" % move)
		await _frames(30)
		_check(player.ground_cooldown(move) < float(GameData.GLITCH[short + "_cooldown"]) - 0.3, "the cooldown counts down")
		player._ground_cooldowns[move] = 0.05
		await _frames(6)
		player.glitch_meter = float(GameData.GLITCH[short + "_cost"]) - 1.0
		_check(not player.glitch_ground(move), "%s needs %d glitch" % [move, int(GameData.GLITCH[short + "_cost"])])
		player.glitch_meter = player.glitch_meter_max()
		_check(player.glitch_ground(move), "%s works again after its cooldown" % move)
		_clear_effects(smokva)
		await _frames(2)
	_check(float(GameData.GLITCH.trap_cooldown) > float(GameData.GLITCH.trap_seconds), "a trap cannot be renewed before it ends")

# ---------- only in the MC's own body ----------

func _check_own_body(smokva: SmokvaWorld) -> void:
	var at := _open_spot(smokva)
	var player := _ready_player(smokva, at, Vector2.RIGHT)
	var switched := smokva.party != null and smokva.party.select(1)
	_check(switched and smokva.controlled_actor() != player, "the player switches into a companion's body")
	if switched:
		for code: Key in [KEY_F, KEY_Y, KEY_B]:
			_key(player, code)
		_check(_ground_count() == 0 and player.glitch_meter == player.glitch_meter_max(), "F, Y and B do nothing in a companion's body")
		ui._refresh_glitch_bar()
		_check(not ui._ground_keys_label.visible, "the ground keys line is hidden in a companion's body")
		smokva.party.select(0)
	var other := smokva.party_donat as CharacterBody2D
	player._glitch_key("glitch_wave", other)
	_check(_ground_count() == 0, "a ground move asked for in another body does nothing")
	_check(smokva.controlled_actor() == player, "back in the MC's body")
	KizaruSeal.apply(player)
	_check(not player.glitch_ground("ground_wall") and _ground_count() == 0, "Mladen's seal stops the ground moves")
	KizaruSeal.lift(player)
	_check(player.glitch_ground("ground_wall"), "without the seal they work")
	_clear_effects(smokva)
	await _frames(2)

func _ground_count() -> int:
	var count := 0
	for group in ["ground_trap", "ground_wave", "ground_wall"]:
		for node in get_tree().get_nodes_in_group(group):
			if not node.is_queued_for_deletion():
				count += 1
	return count

# ---------- save and load ----------

func _check_save_load(smokva: SmokvaWorld) -> SmokvaWorld:
	ui.cancel_scene()
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving with Glitching III")
	GameState.defeated_persistent_enemies.erase(GameState.GLITCH_FLAG_PREFIX + "3")
	for move in ["ground_trap", "ground_wave", "ground_wall"]:
		GameState.defeated_persistent_enemies.erase(GameState.GLITCH_MOVE_PREFIX + move)
	_check(GameState.glitch_level() == 2 and not GameState.knows_glitch_move("ground_wave"), "the moves are cleared before the load")
	_check(game._load_saved_game(), "loading the save")
	await get_tree().process_frame
	ui.cancel_scene()
	_check(GameState.glitch_level() == 3, "the load keeps Glitching III")
	for move in ["ground_trap", "ground_wave", "ground_wall"]:
		_check(GameState.knows_glitch_move(move), "the load keeps %s" % move)
	var loaded := game.world as SmokvaWorld
	if loaded != null:
		_park_companions(loaded)
		loaded.player.glitch_meter = loaded.player.glitch_meter_max()
		_check(loaded.player.glitch_ground("ground_trap"), "the trap works after the load")
		_clear_effects(loaded)
	return loaded

# ---------- a second world ----------

func _check_other_world() -> void:
	game._on_story_travel_requested("paprika")
	await get_tree().process_frame
	ui.cancel_scene()
	var world := game.world as GameWorld
	_check(world != null and world.player != null, "in Paprika village (%s)" % (world.get_script().get_global_name() if world != null else "none"))
	if world == null:
		return
	var player := world.player
	var at := world.tiled_loader.nearest_walkable_position(player.global_position)
	player.global_position = at
	player.facing = Vector2.DOWN
	for move: String in ["ground_trap", "ground_wave", "ground_wall"]:
		player.glitch_meter = player.glitch_meter_max()
		player._ground_cooldowns[move] = 0.0
		_check(player.glitch_ground(move), "%s works in Paprika village" % move)
	var wall := get_tree().get_first_node_in_group("ground_wall") as GroundGlitch
	_check(wall != null and not world.tiled_loader.is_walkable_position(wall.wall_rect().get_center()), "the wall blocks the village's walking grid")
	for node in world.actors_root.get_children():
		if node is GroundGlitch:
			node.queue_free()
	await _frames(2)

# ---------- helpers ----------

func _shot(label: String) -> void:
	if shots_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(shots_dir)
	image.save_png(shots_dir.path_join(label + ".png"))

func _key(player: Player, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	player._unhandled_input(event)

func _key_up(player: Player, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = false
	player._unhandled_input(event)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Glitching III smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
