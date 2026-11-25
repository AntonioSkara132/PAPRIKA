extends Node

## Opto's shield-ball moves on the Lasta's top deck, on the flight from Skamp:
## - learning: each move learned on its own, refused before, shown in the pack;
## - keys: in his body, through the real input path, holding G is Ball Run and
##   letting go rolls the ball on (also when the run's time runs out with G
##   held); a tap costs a share of the run's cooldown; G is Ball Roll at once
##   with Ball Run on cooldown; Z does nothing, and neither key is the MC's
##   Glitching II while he is in Opto's body;
## - Ball Run: its speed, steering, no damage inside, enemies knocked aside and
##   hurt once, no attacks while rolling, the time runs out;
## - Ball Roll: it hits and pushes an enemy, bounces off a wall twice and then
##   fades;
## - cooldowns, the rule with the shield and the Golden Armor;
## - his AI using both moves, and save/load keeping what he learned;
## - Shield Link: learned on its own, Z held with an ally's body key links that
##   ally (and does not switch bodies), Z alone ends it,
##   the link takes the ally's damage up to LINK_HP and passes the rest on,
##   breaks at LINK_BREAK, when an enemy steps onto the line, after
##   LINK_SECONDS, and on his own he links a hurt ally with an enemy close.

var game: Node
var ui: GameUI
var smokva: SmokvaWorld
var opto: OptoFighter
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the Opto ball tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	await _to_flight()
	if smokva == null or opto == null:
		_finish()
		return
	await _check_learning()
	await _check_keys()
	await _check_ball_run()
	await _check_ball_roll()
	await _check_rules()
	await _check_ai()
	await _check_save_load()
	await _check_link()
	_finish()

func _to_flight() -> void:
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "smokva_kiwi_warning", GameState.DAVOR_DRILLS_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	for step: String in ["invited", "kitchen_met", "kiwis_spotted", "space_battle_won", "raid_started", "square_won", "opto_revealed", "kiwis_fled", "julius_met", "opto_joined", "farewell", "flight_started"]:
		GameState.defeated_persistent_enemies.append(SkampWorld.FLAG_PREFIX + step)
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	# The MC knows Glitching II, so Z and G mean something in their own body.
	GameState.learn_glitch_move("repeat")
	GameState.learn_glitch_move("phase_strike")
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null and smokva.flight() == "skamp", "the Lasta flies from Skamp")
	if smokva == null:
		return
	ui.cancel_scene()
	smokva.training.stop()
	# The drills' straw dummy counts as an enemy for his AI; out of the way.
	if smokva.training.dummy != null:
		smokva.training.dummy.visible = false
	# Donat and Davor would fight the test's enemies.
	for companion in [smokva.party_donat, smokva.party_davor]:
		if is_instance_valid(companion):
			companion.process_mode = Node.PROCESS_MODE_DISABLED
			companion.global_position = smokva.marker("deck_entry") + Vector2(0, 400)
	opto = smokva.party_opto
	_check(is_instance_valid(opto), "Opto is aboard")

## A spot on the top deck with at least `room` of open floor to the east, and
## the opto on it, the player beside him.
func _place(room: float = 140.0) -> Vector2:
	ui.cancel_scene()
	if smokva.area() != "deck":
		smokva.move_player(smokva.marker("deck_entry"))
	var rect := smokva.deck_rect
	var best := Vector2.ZERO
	var best_run := -1.0
	var y := rect.position.y + 8.0
	while y < rect.end.y - 4.0:
		var x := rect.position.x + 6.0
		while x < rect.end.x - 6.0:
			var spot := Vector2(x, y)
			var run := _open_run(spot, Vector2.RIGHT, 400.0)
			if run > best_run and smokva.tiled_loader.is_walkable_position(spot + Vector2(0, 12)) and smokva.tiled_loader.is_walkable_position(spot - Vector2(0, 12)):
				best_run = run
				best = spot
			x += 8.0
		y += 6.0
	_check(best_run >= room, "the deck has %d px of open floor in a line (needs %d)" % [best_run, room])
	opto.cancel_cast()
	opto.end_shield()
	opto.end_golden_armor()
	opto.global_position = best
	opto.velocity = Vector2.ZERO
	opto.facing = Vector2.RIGHT
	opto.health = opto.max_health
	opto.ball_run_cooldown = 0.0
	opto.ball_roll_cooldown = 0.0
	opto.shield_cooldown = 0.0
	opto.armor_cooldown = 0.0
	smokva.player.global_position = smokva.tiled_loader.nearest_walkable_position(best + Vector2(0, 18))
	for node in get_tree().get_nodes_in_group("opto_ball"):
		node.free()
	return best

## How far the floor is open from `from` along `direction`, up to `limit`:
## walkable, and Opto's body can move along it without hitting the world.
func _open_run(from: Vector2, direction: Vector2, limit: float) -> float:
	var d := 0.0
	var saved := opto.collision_mask
	opto.collision_mask = 1 | 16
	while d < limit:
		var at := from + direction * d
		if not smokva.tiled_loader.is_walkable_position(at + direction * 2.0) or opto.test_move(Transform2D(0.0, at), direction * 2.0):
			break
		d += 2.0
	opto.collision_mask = saved
	return d

func _control_opto(on: bool) -> void:
	var index := smokva.party.companions.find(opto) + 1
	_check(smokva.party.select(index if on else 0), "the player goes into %s" % ("Opto's body" if on else "their own body"))
	ui.cancel_scene()

## A still enemy with a lot of health that stays in the physics world.
func _dummy(at: Vector2) -> Enemy:
	var enemy := Enemy.new()
	enemy.configure("wolf", "res://art/concepts/source/wolf.png", at, "opto_ball_dummy_%d" % randi())
	enemy.definition["armor"] = 0
	enemy.max_health = 1000
	enemy.health = 1000
	enemy.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	smokva.actors_root.add_child(enemy)
	return enemy

## A key press sent through the viewport, as the keyboard sends it.
func _key(code: Key) -> void:
	_key_down(code)
	_key_up(code)

func _key_down(code: Key) -> void:
	_send_key(code, true)

func _key_up(code: Key) -> void:
	_send_key(code, false)

func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	get_viewport().push_input(event)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _ball() -> OptoFighter.ShieldBall:
	for node in get_tree().get_nodes_in_group("opto_ball"):
		if not node.is_queued_for_deletion():
			return node
	return null

# ---------- learning ----------

func _check_learning() -> void:
	_place()
	_check(not OptoFighter.knows_ball("ball_run") and not OptoFighter.knows_ball("ball_roll"), "Opto knows neither ball move at first")
	_check(not opto.ball_run() and not opto.rolling(), "Ball Run is refused before it is learned")
	_check(not opto.ball_roll() and _ball() == null, "Ball Roll is refused before it is learned")
	_check(OptoFighter.ball_moves_text() == "", "the pack lists no ball moves")
	_check(GameState.learn_opto_move("ball_roll") and not GameState.learn_opto_move("ball_roll"), "Ball Roll is learned once")
	_check(OptoFighter.knows_ball("ball_roll") and not OptoFighter.knows_ball("ball_run"), "learning Ball Roll does not teach Ball Run")
	_check(OptoFighter.ball_moves_text() == "Opto: G Ball Roll", "the pack lists G Ball Roll (%s)" % OptoFighter.ball_moves_text())
	_check(GameState.learn_opto_move("ball_run"), "Ball Run is learned")
	_check(OptoFighter.ball_moves_text() == "Opto: hold G Ball Run, let go Ball Roll", "the pack lists both (%s)" % OptoFighter.ball_moves_text())
	_check(not GameState.knows_glitch_move("ball_run") and GameState.glitch_moves_text().find("Ball") < 0, "the MC's glitch moves are untouched")
	ui.open_inventory()
	await get_tree().process_frame
	_check(_find_text(ui, "Opto: hold G Ball Run, let go Ball Roll"), "the open pack shows Opto's ball moves")
	ui.close_modal()
	await get_tree().process_frame

func _find_text(node: Node, text: String) -> bool:
	if node is Label and (node as Label).text.contains(text):
		return true
	for child in node.get_children():
		if _find_text(child, text):
			return true
	return false

# ---------- keys ----------

func _check_keys() -> void:
	_place()
	_key(KEY_G)
	await _frames(1)
	_check(not opto.rolling(), "G in the MC's own body is not Ball Run")
	_control_opto(true)
	_place()
	var echoes := _echo_count()
	_key_down(KEY_G)
	await _frames(12)
	_check(opto.rolling() and _ball() == null, "holding G in Opto's body is Ball Run")
	_key_up(KEY_G)
	await _frames(1)
	_check(not opto.rolling(), "letting go of G ends Ball Run")
	_check(_ball() != null, "letting go of G rolls the ball on without him")
	var share := OptoFighter.BALL_RUN_MIN_COOLDOWN_SHARE * OptoFighter.BALL_RUN_COOLDOWN
	_check(opto.ball_run_cooldown < share + 0.1, "a short hold costs only part of Ball Run's cooldown (%.1f s)" % opto.ball_run_cooldown)
	_check(_echo_count() == echoes, "G in his body makes no Glitching move")
	_place()
	opto.ball_run_cooldown = 3.0
	_key_down(KEY_G)
	await _frames(1)
	_check(not opto.rolling() and _ball() != null, "with Ball Run on cooldown, G rolls the ball at once")
	_key_up(KEY_G)
	await _frames(1)
	_place()
	_key(KEY_Z)
	await _frames(1)
	_check(_ball() == null and not opto.rolling(), "Z does nothing in Opto's body")
	_check(_echo_count() == echoes, "Z does not make the MC's Repeat copy")
	_place()
	_key_down(KEY_G)
	await _frames(2)
	# A full run would reach the deck's rail; skip to its last moment.
	opto.rolling_left = 0.05
	await _frames(6)
	_check(not opto.rolling() and _ball() != null, "when the run's time runs out with G held, the ball rolls on")
	_check(absf(opto.ball_run_cooldown - OptoFighter.BALL_RUN_COOLDOWN) < 0.2, "a full run costs the whole cooldown (%.1f s)" % opto.ball_run_cooldown)
	_key_up(KEY_G)
	await _frames(1)
	_check(_ball_count() == 1, "letting go after that rolls no second ball")
	_place()
	ui.open_inventory()
	await get_tree().process_frame
	_key(KEY_G)
	await _frames(1)
	_check(not opto.rolling(), "G does nothing while the pack is open")
	ui.close_modal()
	await get_tree().process_frame

func _ball_count() -> int:
	return get_tree().get_nodes_in_group("opto_ball").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()

func _echo_count() -> int:
	return get_tree().get_nodes_in_group("glitch_echo").size() + smokva.actors_root.get_children().filter(func(n: Node) -> bool: return n is GlitchEcho).size()

# ---------- Ball Run ----------

func _check_ball_run() -> void:
	var start := _place(150.0)
	var hurt_before := opto.health
	_check(opto.ball_run(Vector2.RIGHT), "Ball Run starts")
	_check(opto.ball_run_cooldown == OptoFighter.BALL_RUN_COOLDOWN, "Ball Run starts its %d s cooldown" % OptoFighter.BALL_RUN_COOLDOWN)
	await _frames(30)
	var moved := opto.global_position.x - start.x
	var expected := OptoFighter.BALL_RUN_SPEED * 0.5
	_check(moved > expected * 0.85 and moved < expected * 1.1, "Ball Run rolls at about %d px/s (%.0f px in 0.5 s)" % [OptoFighter.BALL_RUN_SPEED, moved])
	_check(moved > opto.SPEED_OPTO * 0.5 * 1.5, "faster than his walk (%d px/s)" % opto.SPEED_OPTO)
	opto.take_damage(40, opto.global_position + Vector2(10, 0))
	_check(opto.health == hurt_before, "nothing hurts him inside the ball (%d/%d)" % [opto.health, hurt_before])
	_check(not opto.ring_ready() and not opto.small_ring_ready() and not opto.shield_ready() and not opto.armor_ready() and not opto.ball_roll_ready(), "no other power while rolling")
	var target := _dummy(opto.global_position)
	var swing_before := target.health
	opto._strike(target)
	await _frames(1)
	_check(target.health <= swing_before, "no attack while rolling")
	target.free()
	# Steering: with no key held he keeps the way he started; a key turns him.
	_check(opto.rolling() and opto._roll_direction == Vector2.RIGHT, "with no key held he keeps rolling the way he started")
	var y_before := opto.global_position.y
	Input.action_press("move_down")
	await _frames(6)
	Input.action_release("move_down")
	_check(opto._roll_direction == Vector2.DOWN, "the movement keys steer the ball (%s)" % opto._roll_direction)
	_check(opto.global_position.y > y_before or opto.get_slide_collision_count() > 0, "and he rolls the new way")
	var seconds := 0.0
	while opto.rolling() and seconds < OptoFighter.BALL_RUN_SECONDS + 1.0:
		await get_tree().physics_frame
		seconds += 1.0 / Engine.physics_ticks_per_second
	_check(not opto.rolling(), "Ball Run ends on its own")
	_check(not is_instance_valid(opto._ball_fx), "the ball around him is gone")
	opto.take_damage(10, opto.global_position + Vector2(10, 0))
	_check(opto.health < hurt_before, "he can be hurt again after the run")
	_check(not opto.ball_run(Vector2.RIGHT), "Ball Run waits for its cooldown")
	# Knocked aside: enemies on the line, a little to one side and the other.
	start = _place(150.0)
	var above := _dummy(start + Vector2(50, -4))
	var below := _dummy(start + Vector2(90, 4))
	var above_y := above.global_position.y
	var below_y := below.global_position.y
	opto.ball_run(Vector2.RIGHT)
	await _frames(48)
	_check(above.health == 1000 - OptoFighter.BALL_RUN_DAMAGE and below.health == 1000 - OptoFighter.BALL_RUN_DAMAGE, "each enemy on the way takes %d once (%d, %d)" % [OptoFighter.BALL_RUN_DAMAGE, above.health, below.health])
	_check(above.global_position.y < above_y - 10.0, "the enemy above the line is pushed up (%.0f -> %.0f)" % [above_y, above.global_position.y])
	_check(below.global_position.y > below_y + 10.0, "the enemy below the line is pushed down (%.0f -> %.0f)" % [below_y, below.global_position.y])
	opto.end_ball_run()
	above.free()
	below.free()

# ---------- Ball Roll ----------

func _check_ball_roll() -> void:
	var start := _place(150.0)
	var wall := _open_run(start, Vector2.RIGHT, 400.0)
	var enemy := _dummy(start + Vector2(minf(60.0, wall - 20.0), 0))
	var enemy_x := enemy.global_position.x
	_check(opto.ball_roll(Vector2.RIGHT), "Ball Roll rolls the ball")
	_check(opto.ball_roll_cooldown == OptoFighter.BALL_ROLL_COOLDOWN, "Ball Roll starts its %d s cooldown" % OptoFighter.BALL_ROLL_COOLDOWN)
	_check(not opto.ball_roll(Vector2.RIGHT), "a second ball waits for the cooldown")
	var ball := _ball()
	_check(ball != null and ball.global_position.distance_to(start) < 20.0, "the ball starts beside him")
	if ball == null:
		enemy.free()
		return
	var bounce_x := 0.0
	var saw_bounce := [false, false]
	var frames := 0
	while is_instance_valid(ball) and not ball.is_queued_for_deletion() and frames < 400:
		var before := ball.direction
		await get_tree().physics_frame
		frames += 1
		if not is_instance_valid(ball):
			break
		if ball.bounces >= 1 and not saw_bounce[0]:
			saw_bounce[0] = true
			bounce_x = ball.global_position.x
			_check(before.x > 0.0 and ball.direction.x < 0.0, "the first wall turns the ball back")
		if ball.bounces >= 2:
			saw_bounce[1] = true
	_check(enemy.health == 1000 - OptoFighter.BALL_ROLL_DAMAGE, "the ball hurts the enemy it hits by %d, once although it passes twice (%d)" % [OptoFighter.BALL_ROLL_DAMAGE, enemy.health])
	_check(absf(enemy.global_position.x - enemy_x) > 10.0 or enemy.global_position.y != start.y, "the enemy is pushed (%.0f -> %.0f)" % [enemy_x, enemy.global_position.x])
	_check(saw_bounce[0] and bounce_x > start.x + wall - 30.0, "the ball bounces off the wall %.0f px away (at %.0f)" % [wall, bounce_x - start.x])
	_check(saw_bounce[1] or frames * 1.0 / Engine.physics_ticks_per_second >= OptoFighter.BALL_ROLL_SECONDS - 0.1, "it bounces a second time unless its time runs out first")
	_check(not is_instance_valid(ball) or ball.is_queued_for_deletion(), "then it fades (%d frames)" % frames)
	enemy.free()
	# Two bounces then gone: a ball rolled straight at a wall in a corridor.
	start = _place(60.0)
	var b := OptoFighter.ShieldBall.new()
	b.setup(opto, start, Vector2.RIGHT)
	smokva.actors_root.add_child(b)
	var bounces := 0
	frames = 0
	while is_instance_valid(b) and not b.is_queued_for_deletion() and frames < 600:
		await get_tree().physics_frame
		frames += 1
		if is_instance_valid(b):
			bounces = b.bounces
	_check(bounces <= OptoFighter.BALL_ROLL_BOUNCES, "a ball never bounces more than %d times (%d)" % [OptoFighter.BALL_ROLL_BOUNCES, bounces])
	_check(frames <= int(OptoFighter.BALL_ROLL_SECONDS * Engine.physics_ticks_per_second) + 2, "and is gone within %.1f s" % OptoFighter.BALL_ROLL_SECONDS)

# ---------- rules ----------

func _check_rules() -> void:
	_place()
	_check(opto.armor_ready() and opto.golden_armor(), "the Golden Armor goes up")
	_check(opto.ball_run(Vector2.RIGHT) and opto.golden_left <= 0.0, "Ball Run ends the Golden Armor (the shield and the armor are never up together)")
	opto.end_ball_run()
	_place()
	_check(opto.shield_ready() and opto.raise_shield(), "the moving shield goes up")
	_check(not opto.ball_run(Vector2.RIGHT) and not opto.rolling(), "Ball Run waits while he is still raising the shield")
	await _frames(int((OptoFighter.SHIELD_WARN_SECONDS + 0.1) * Engine.physics_ticks_per_second))
	_check(opto.shield_up(), "the moving shield is up")
	_check(opto.ball_run(Vector2.RIGHT) and not opto.shield_up(), "Ball Run closes the moving shield into the ball")
	_check(not opto.shield_ready() and not opto.armor_ready(), "neither shield nor armor can go up while rolling")
	opto.end_ball_run()
	_place()
	opto.ball_roll(Vector2.RIGHT)
	_check(opto.ball_run_ready(), "Ball Roll and Ball Run have separate cooldowns")
	opto.ball_run(Vector2.RIGHT)
	opto.knock_down()
	await _frames(1)
	_check(not opto.rolling() and not is_instance_valid(opto._ball_fx), "being downed ends Ball Run")
	opto.revive(opto.max_health)

# ---------- his AI ----------

func _check_ai() -> void:
	_control_opto(false)
	var start := _place(150.0)
	opto.ball_roll_cooldown = 0.0
	opto.small_ring_cooldown = 99.0
	opto.ring_cooldown = 99.0
	opto.armor_cooldown = 99.0
	opto.shield_cooldown = 99.0
	var first := _dummy(start + Vector2(60, 0))
	var second := _dummy(start + Vector2(110, 6))
	opto._ai_ball()
	_check(_ball() != null and opto.ball_roll_cooldown > 0.0, "on his own he rolls the ball at two enemies in a line")
	first.free()
	second.free()
	_place(150.0)
	var lone := _dummy(start + Vector2(60, 0))
	opto.ball_roll_cooldown = 0.0
	opto._ai_ball()
	_check(_ball() == null, "not at a single enemy")
	lone.free()
	# Catching up with the player's body.
	start = _place(150.0)
	opto.set_order("follow")
	smokva.player.global_position = smokva.tiled_loader.nearest_walkable_position(start + Vector2(OptoFighter.BALL_RUN_CATCH_UP + 30.0, 0))
	if opto.global_position.distance_to(smokva.player.global_position) > OptoFighter.BALL_RUN_CATCH_UP:
		opto._ai_ball()
		_check(not opto.rolling(), "with no enemy near the player he walks instead")
		var near := _dummy(smokva.player.global_position + Vector2(0, -20))
		opto._ai_ball()
		near.free()
		_check(opto.rolling() and opto._roll_direction.dot((smokva.player.global_position - opto.global_position).normalized()) > 0.9, "far behind, he rolls after the player")
	else:
		_check(false, "the test could not place the player far enough")
	opto.end_ball_run()
	# Getting away when badly hurt.
	start = _place(150.0)
	opto.ball_run_cooldown = 0.0
	var close := _dummy(start + Vector2(-12, 0))
	close.process_mode = Node.PROCESS_MODE_INHERIT
	close.set_physics_process(false)
	opto.health = int(opto.max_health * 0.2)
	opto._ai_ball()
	_check(opto.rolling() and opto._roll_direction.x > 0.5, "badly hurt with an enemy on him, he rolls away")
	opto.end_ball_run()
	close.free()
	opto.health = opto.max_health

# ---------- save and load ----------

func _check_save_load() -> void:
	_control_opto(false)
	_place()
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving")
	GameState.defeated_persistent_enemies.erase(GameState.OPTO_MOVE_PREFIX + "ball_run")
	GameState.defeated_persistent_enemies.erase(GameState.OPTO_MOVE_PREFIX + "ball_roll")
	_check(not OptoFighter.knows_ball("ball_run"), "the flags cleared before loading")
	_check(game._load_saved_game(), "loading")
	await get_tree().process_frame
	ui.cancel_scene()
	_check(OptoFighter.knows_ball("ball_run") and OptoFighter.knows_ball("ball_roll"), "loading keeps both ball moves")
	smokva = game.world as SmokvaWorld
	opto = smokva.party_opto if smokva != null else null
	_check(is_instance_valid(opto) and not opto.rolling() and opto.ball_run_ready(), "after loading Opto is not rolling and Ball Run is ready")

# ---------- Shield Link ----------

func _link_ally() -> RaidSoldier:
	var donat: RaidSoldier = smokva.party_donat
	donat.process_mode = Node.PROCESS_MODE_INHERIT
	donat.global_position = smokva.tiled_loader.nearest_walkable_position(opto.global_position + Vector2(50, 0))
	donat.health = donat.max_health
	donat.velocity = Vector2.ZERO
	donat.process_mode = Node.PROCESS_MODE_DISABLED
	# The MC's body below him, so Donat is the ally in front.
	smokva.player.global_position = smokva.tiled_loader.nearest_walkable_position(opto.global_position + Vector2(0, 24))
	return donat

func _check_link() -> void:
	_place()
	_control_opto(true)
	_place()
	var ally := _link_ally()
	_check(not opto.shield_link(ally) and not opto.linked(), "Shield Link is refused before it is learned")
	_check(GameState.learn_opto_move("shield_link"), "Shield Link is learned")
	_check(OptoFighter.moves_text() == "Opto: hold G Ball Run, let go Ball Roll  Z Shield Link", "the pack lists Shield Link (%s)" % OptoFighter.moves_text())
	var echoes := _echo_count()
	var donat_key: Key = KEY_1 + smokva.party.companions.find(ally) + 1
	var opto_key: Key = KEY_1 + smokva.party.companions.find(opto) + 1
	_key(KEY_Z)
	await _frames(1)
	_check(not opto.linked(), "Z alone links nobody")
	_key_down(KEY_Z)
	_key(opto_key)
	await _frames(1)
	_check(not opto.linked() and smokva.party.controlled == smokva.party.companions.find(opto) + 1, "Z with his own number links nobody and keeps the player in his body")
	_key(donat_key)
	_key_up(KEY_Z)
	await _frames(1)
	_check(opto.linked() and opto.link.ally == ally, "Z held with Donat's number links Donat")
	_check(smokva.party.controlled == smokva.party.companions.find(opto) + 1, "the number does not switch bodies while Z is held")
	_check(_echo_count() == echoes, "Z makes no Repeat copy while he links")
	_check(absf(opto.link_cooldown - OptoFighter.LINK_COOLDOWN) < 0.1, "Shield Link starts its %d s cooldown" % OptoFighter.LINK_COOLDOWN)
	var before := ally.health
	ally.take_damage(25, ally.global_position + Vector2(10, 0))
	_check(ally.health == before and opto.link.hp_left == OptoFighter.LINK_HP - 25, "the link takes the ally's hit (%d left)" % opto.link.hp_left)
	ally.take_damage(50, ally.global_position + Vector2(10, 0))
	await _frames(1)
	_check(ally.health < before and not opto.linked(), "a hit bigger than what is left gets through in part and breaks the link (%d/%d)" % [ally.health, before])
	var expected := before - GameData.armored_damage(50 - (OptoFighter.LINK_HP - 25), ally.armor)
	_check(ally.health == expected, "only the rest of the hit reaches the ally (%d, expected %d)" % [ally.health, expected])
	await _frames(15)
	# Too far away.
	opto.link_cooldown = 0.0
	ally = _link_ally()
	_check(opto.shield_link(ally), "linked again")
	ally.global_position = opto.global_position + Vector2(OptoFighter.LINK_BREAK + 20.0, 0)
	await _frames(2)
	_check(not opto.linked(), "the link breaks when the ally is further than %d px" % OptoFighter.LINK_BREAK)
	opto.link_cooldown = 0.0
	_key_down(KEY_Z)
	_key(donat_key)
	_key_up(KEY_Z)
	await _frames(1)
	_check(not opto.linked(), "an ally out of range cannot be linked")
	await _frames(15)
	# An enemy steps onto the line.
	opto.link_cooldown = 0.0
	ally = _link_ally()
	_check(opto.shield_link(ally), "linked once more")
	var wolf := _dummy((opto.global_position + ally.global_position) * 0.5)
	await _frames(2)
	_check(not opto.linked(), "an enemy on the line cuts it")
	wolf.free()
	await _frames(15)
	# Time runs out; Z ends it early.
	opto.link_cooldown = 0.0
	ally = _link_ally()
	_check(opto.shield_link(ally), "linked for the time check")
	opto.link.time_left = 0.05
	await _frames(6)
	_check(not opto.linked(), "the link breaks after its time")
	await _frames(15)
	opto.link_cooldown = 0.0
	_check(opto.shield_link(ally) and opto.linked(), "linked for Z")
	_key(KEY_Z)
	await _frames(15)
	_check(not opto.linked(), "Z again ends the link")
	# The MC's body is linked like any ally, through Player.take_damage.
	opto.link_cooldown = 0.0
	smokva.player.global_position = smokva.tiled_loader.nearest_walkable_position(opto.global_position + Vector2(-30, 0))
	GameState.restore_health()
	_check(opto.shield_link(smokva.player), "Opto links the MC's body")
	var mc_before := GameState.health
	smokva.player.take_damage(20, smokva.player.global_position + Vector2(10, 0))
	_check(GameState.health == mc_before and opto.link.hp_left == OptoFighter.LINK_HP - 20, "the link takes the MC's hit (%d/%d)" % [GameState.health, mc_before])
	opto.link.end()
	await _frames(15)
	_control_opto(false)
	# On his own: a hurt ally with an enemy close.
	_place()
	opto.link_cooldown = 0.0
	ally = _link_ally()
	ally.health = int(ally.max_health * 0.3)
	var close := _dummy(ally.global_position + Vector2(16, 0))
	# With the shield ready he raises it for a hurt ally close by first.
	opto.shield_cooldown = 30.0
	opto._ai_powers()
	_check(opto.linked() and opto.link.ally == ally, "on his own he links a hurt ally with an enemy close")
	close.free()
	if opto.linked():
		opto.link.end()
	await _frames(15)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Opto ball smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
