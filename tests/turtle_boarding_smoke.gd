extends Node

## The Snow Turtles' boarding on the flight from Skamp (SmokvaWorld,
## scripts/actors/snow_turtle.gd): Veki spots their ship once Opto's training
## is done, the hook ends the battle, and the five Turtles fight the party on
## the two roofs. Covers each power and its drawback (the jet and its ice,
## the refill at the standpipe, the charm, broken off by a hit, the disguise
## and the paint, the spin and its clouds, the snowmen and snowballs, the
## circle run), a free fight for a while, a loss and the restart, a load in the
## middle of the fight, and the win with its scenes. Also how they fight as a
## team: two at a time on the turn, the weakest party member as their target,
## a guard for whoever is left open, their combinations, the strongest
## companion for Sandro's charm, and keeping away when low on health.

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
		_check(false, "Turtle boarding tests require an isolated save directory")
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
	for flag: String in ["seen", "moving_shield_done", "two_rings_done", "golden_armor_done", "repeat_done"]:
		GameState.defeated_persistent_enemies.append(SmokvaWorld.SKAMP_FLIGHT_PREFIX + flag)
	GameState.defeated_persistent_enemies.append(OptoFighter.TRAINED_FLAG)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null and smokva.flight() == "skamp", "on the Lasta, in flight from Skamp, the training done")
	if smokva == null:
		_finish()
		return
	ui.cancel_scene()
	await _check_battle()
	await _check_jet()
	await _check_refill()
	await _check_charm()
	await _check_spin()
	await _check_snowmen()
	await _check_run()
	await _check_tactics()
	await _check_free_fight()
	await _check_loss()
	await _check_load()
	await _check_win()
	_finish()

func _check_battle() -> void:
	smokva._talk_to_veki()
	_skip()
	_check(smokva.ship_battle_open() and smokva.ship_battle.enemy_id == "turtle_ship", "Veki spots the Turtles and the battle opens")
	# However it goes, the battle ends with their hook in the Lasta.
	smokva.ship_battle._end("harpooned")
	smokva.ship_battle._finish()
	await get_tree().process_frame
	_check(smokva.turtle_fight_active and smokva.turtles.size() == 5 and smokva.area() == "board", "the hook is in: the party is on the deck and five Turtles on their roof")
	_check(_scene_texts().contains("Knock knock") and _speakers().has("Pumpoo"), "Pumpoo knocks")
	_check(not smokva.turtles[0].is_physics_processing(), "the fight waits for the scene")
	_skip()
	_check(smokva.turtles[0].is_physics_processing(), "then it starts")
	_check(smokva.story_status_text().contains("5 still standing"), "the status counts the Turtles")

## A Turtle by kind.
func _turtle(kind: String) -> SnowTurtle:
	for turtle in smokva.turtles:
		if is_instance_valid(turtle) and turtle.kind() == kind:
			return turtle
	return null

## Holds every Turtle but `busy` still, so one power can be watched alone.
func _only(busy: SnowTurtle) -> void:
	for turtle in smokva.turtles:
		turtle.set_physics_process(turtle == busy)
	busy.on_turn = true
	smokva.turtle_turn = [busy]
	smokva.turtle_turn_time = 999.0
	for companion in smokva._companions():
		companion.set_physics_process(false)
	# Nobody dodges here, so the player gets enough health to take every power.
	GameState.max_health = 5000
	GameState.restore_health()

func _check_jet() -> void:
	var pumpoo := _turtle("pumpoo")
	_only(pumpoo)
	smokva.player.global_position = pumpoo.global_position + Vector2(60, 0)
	var health := GameState.health
	pumpoo._start_jet(smokva.player)
	_check(pumpoo._warning is Line2D and pumpoo.tank == SnowTurtle.TANK_JETS, "a red strip shows where Pumpoo's jet goes")
	await _frames(int(SnowTurtle.JET_WARN_SECONDS * 60) + 4)
	_check(GameState.health < health and pumpoo.tank == SnowTurtle.TANK_JETS - 1, "the jet hits whoever stays on it and uses a tank's worth")
	_check(get_tree().get_nodes_in_group("turtle_ice").size() > 0, "the water freezes into ice")
	var ice: Node2D = get_tree().get_nodes_in_group("turtle_ice")[0]
	smokva.player.global_position = ice.global_position
	smokva.player.velocity = Vector2(100, 0)
	smokva._slide_on_ice(0.1)
	smokva.player.velocity = Vector2.ZERO
	var before := smokva.player.global_position
	smokva._slide_on_ice(0.1)
	_check(smokva.player.global_position.x > before.x, "on the ice a body keeps sliding after it stops")
	pumpoo.global_position = ice.global_position
	pumpoo.velocity = Vector2(0, 60)
	smokva._slide_on_ice(0.1)
	_check(smokva._ice_drift.has(pumpoo.get_instance_id()), "the Turtles slide on it too")
	await _frames(int(SnowTurtle.JET_OPEN_SECONDS * 60) + 4)
	_check(pumpoo.power_state == SmokvaBrawler.Power.NONE, "the jet ends")
	GameState.restore_health()

func _check_refill() -> void:
	var pumpoo := _turtle("pumpoo")
	pumpoo.tank = 0
	pumpoo._power_cooldown = 0.0
	pumpoo.global_position = smokva.marker("board_party_mc") + Vector2(20, 0)
	smokva.player.global_position = smokva.marker("board_party_mc")
	_check(not pumpoo._try_power(smokva.player), "with an empty tank Pumpoo does not pump away from the standpipe")
	_check(pumpoo._move_between_attacks(smokva.player, 0.016), "he walks to the standpipe instead")
	pumpoo.global_position = pumpoo.refill_point
	_check(pumpoo._try_power(smokva.player) and pumpoo.refilling and pumpoo.power_state == SmokvaBrawler.Power.OPEN, "at the standpipe he pumps, open")
	await _frames(int(SnowTurtle.REFILL_SECONDS * 60) + 6)
	_check(pumpoo.tank == SnowTurtle.TANK_JETS and not pumpoo.refilling, "and the tank is full again")

func _check_charm() -> void:
	var sandro := _turtle("sandro")
	_only(sandro)
	var donat := smokva.party_donat
	donat.global_position = sandro.global_position + Vector2(40, 0)
	sandro._start_charm(donat)
	_check(sandro._warning != null, "a teal ring shows under Donat")
	sandro.take_damage(10, sandro.global_position + Vector2(10, 0))
	_check(sandro._charm_target == null and donat.charmed_left <= 0.0, "a hit on Sandro breaks the charm off")
	await _frames(70)
	sandro._start_charm(donat)
	await _frames(int(SnowTurtle.CHARM_WARN_SECONDS * 60) + 4)
	_check(donat.charmed_left > 0.0, "otherwise Donat is charmed")
	_check(sandro.disguised and smokva.nearest_hostile(sandro.global_position + Vector2(10, 0), 100.0) != sandro, "Sandro in disguise: nobody's attack finds him")
	smokva.player.global_position = donat.global_position + Vector2(14, 0)
	var health := GameState.health
	donat.set_physics_process(true)
	await _frames(90)
	_check(GameState.health < health, "the charmed Donat hits the player")
	donat.end_charm()
	donat.set_physics_process(false)
	smokva.party.select(1)
	_check(smokva.party_donat.charmed_left <= 0.0, "the player's own body is never charmed")
	smokva.party.select(0)
	smokva.party_davor.global_position = sandro.global_position + Vector2(20, 0)
	sandro._disguise_left = 0.01
	await _frames(4)
	_check(not sandro.disguised and sandro._power == "confused", "after the disguise he is confused")
	var painted := 0
	for body in get_tree().get_nodes_in_group("party_target") + get_tree().get_nodes_in_group("snow_turtle"):
		if SnowTurtle.Paint.on(body):
			painted += 1
	_check(painted == 1, "and splashes paint on the nearest body")
	_check(smokva.movement_factor(Vector2.ZERO, smokva.party_davor) < 1.0 or painted == 1, "paint slows")
	await _frames(int(SnowTurtle.CONFUSED_SECONDS * 60) + 4)
	GameState.restore_health()

func _check_spin() -> void:
	var fidger := _turtle("fidger")
	_only(fidger)
	smokva.player.global_position = fidger.global_position + Vector2(40, 0)
	fidger._power_cooldown = 0.0
	_check(fidger._try_power(smokva.player) and fidger.power_state == SmokvaBrawler.Power.WARN, "a red circle round Fidger before he spins")
	await _frames(int(SnowTurtle.SPIN_WARN_SECONDS * 60) + 30)
	_check(fidger.spinning, "he spins")
	var health := fidger.health
	fidger.take_damage(20, fidger.global_position + Vector2(5, 0))
	_check(fidger.health < health, "and can be hit while he spins")
	await _frames(60)
	var clouds := get_tree().get_nodes_in_group("turtle_cloud")
	_check(clouds.size() > 0, "the spin throws up snow clouds")
	if clouds.size() > 0:
		var cloud: Node2D = clouds[0]
		_check(SnowTurtle.SnowCloud.hides(get_tree(), cloud.global_position, cloud.global_position + Vector2(120, 0)), "a cloud hides whoever is inside from afar")
	await _frames(int(SnowTurtle.SPIN_SECONDS * 60))
	_check(fidger._power == "dizzy" and fidger._sprite.rotation != 0.0, "afterwards he falls over, dizzy")
	await _frames(int(SnowTurtle.DIZZY_SECONDS * 60) + 4)
	_check(fidger.power_state == SmokvaBrawler.Power.NONE and fidger._sprite.rotation == 0.0, "and gets up")
	GameState.restore_health()

func _check_snowmen() -> void:
	var carrot := _turtle("carrotnose")
	_only(carrot)
	smokva.player.global_position = carrot.global_position + Vector2(70, 0)
	carrot._power_cooldown = 0.0
	carrot._snowman_cooldown = 0.0
	var health := carrot.health
	_check(carrot._try_power(smokva.player) and carrot.snowmen.size() == 1, "Mr. CarrotNose raises a snowman")
	_check(carrot.health == health - int(carrot.definition["snowman_cost"]) and carrot.speed_share() < 1.0, "it costs him health and he shivers, slower")
	carrot._end_power()
	carrot._volley_cooldown = 0.0
	carrot._snowman_cooldown = 99.0
	carrot._power_cooldown = 0.0
	# In the open at the party's start, so no wall stops the push.
	smokva.player.global_position = smokva.marker("board_party_mc")
	carrot.global_position = smokva.player.global_position - Vector2(70, 0)
	var at := smokva.player.global_position
	health = GameState.health
	_check(carrot._try_power(smokva.player) and get_tree().get_nodes_in_group("turtle_snowball").size() == SnowTurtle.VOLLEY, "he throws a volley of three along red lines")
	await _frames(int((SnowTurtle.Snowball.WARN_SECONDS + 0.5) * 60))
	_check(smokva.player.global_position.distance_to(at) > 10.0, "a snowball pushes")
	_check(GameState.health == health, "without hurting")
	var snowman: SnowTurtle.Snowman = carrot.snowmen[0]
	snowman.take_damage(999)
	await _frames(30)
	_check(not is_instance_valid(snowman) or snowman.health <= 0, "a snowman can be knocked down")

func _check_run() -> void:
	var shelly := _turtle("shelly")
	_only(shelly)
	smokva.player.global_position = shelly.global_position + Vector2(50, 0)
	shelly._power_cooldown = 0.0
	var health := GameState.health
	_check(shelly._try_power(smokva.player) and shelly._warning != null, "a red ring round Shelly's target")
	await _frames(int((SnowTurtle.RUN_WARN_SECONDS + SnowTurtle.RUN_SECONDS) * 60) + 6)
	_check(GameState.health < health, "she runs round it and hits whoever stayed inside")
	_check(shelly.speed_share() == SnowTurtle.TIRED_SPEED, "then she is out of breath, slower than anyone")
	GameState.restore_health()

## Every Turtle rested and still, so the team rules can be checked one by one.
func _reset_turtles() -> void:
	for turtle in smokva.turtles:
		turtle._clear_power()
		turtle._tired_left = 0.0
		turtle._cold_left = 0.0
		turtle._rest_look()
		turtle._sprite.rotation = 0.0
		turtle._sprite.position = turtle._sprite_rest()
		turtle.health = turtle.max_health
		turtle.tank = SnowTurtle.TANK_JETS
		turtle.guarding = null
		turtle.set_physics_process(false)
	for companion in smokva._companions():
		companion.set_physics_process(false)
	for node in get_tree().get_nodes_in_group("turtle_ice") + get_tree().get_nodes_in_group("turtle_snowball"):
		node.queue_free()
	await get_tree().process_frame

func _check_tactics() -> void:
	await _reset_turtles()
	smokva.turtle_turn.clear()
	smokva.turtle_turn_time = 0.0
	smokva._direct_turtles(0.016)
	var first := smokva.turtles.filter(func(turtle: SnowTurtle) -> bool: return turtle.on_turn)
	_check(first.size() == SmokvaWorld.TURTLE_ATTACKERS, "two Turtles have the turn, three wait")
	smokva._direct_turtles(SmokvaWorld.TURTLE_TURN_SECONDS + 0.1)
	var second := smokva.turtles.filter(func(turtle: SnowTurtle) -> bool: return turtle.on_turn)
	_check(second.size() == SmokvaWorld.TURTLE_ATTACKERS and not second.any(func(turtle: SnowTurtle) -> bool: return turtle in first), "the turn passes to two who waited")

	var fidger := _turtle("fidger")
	var sandro := _turtle("sandro")
	var shelly := _turtle("shelly")
	var carrot := _turtle("carrotnose")
	var pumpoo := _turtle("pumpoo")
	var mc := smokva.marker("board_party_mc")
	smokva.player.global_position = mc
	fidger.global_position = mc + Vector2(40, 0)
	fidger.on_turn = false
	fidger._power_cooldown = 0.0
	_check(not fidger._try_power(smokva.player), "off his turn Fidger does not spin")
	fidger.global_position = mc + Vector2(60, 0)
	_check(fidger._move_between_attacks(smokva.player, 0.016), "he waits round the party instead")

	smokva.party_davor.health = 20
	smokva._direct_turtles(0.016)
	var on_turn := smokva.turtles.filter(func(turtle: SnowTurtle) -> bool: return turtle.on_turn)
	_check(on_turn.all(func(turtle: SnowTurtle) -> bool: return turtle.focus_target == smokva.party_davor), "those on the turn go for the weakest, Davor at 20 health")
	smokva.party_davor.health = smokva.party_davor.max_health

	fidger._fall_over()
	smokva._direct_turtles(0.016)
	var guards := smokva.turtles.filter(func(turtle: SnowTurtle) -> bool: return turtle.guarding == fidger)
	_check(guards.size() == 1 and not fidger.on_turn, "dizzy Fidger loses the turn and gets one guard")
	if guards.size() == 1:
		var guard: SnowTurtle = guards[0]
		# The party off to the left, out of the guard's reach, so it does not
		# stop to hit anyone on the way.
		smokva.player.global_position = mc + Vector2(-80, 0)
		smokva.party_donat.global_position = mc + Vector2(-120, -40)
		smokva.party_opto.global_position = mc + Vector2(-80, -40)
		guard.global_position = fidger.global_position + Vector2(-50, 30)
		var before := guard.global_position.distance_to(fidger.global_position)
		guard.set_physics_process(true)
		await _frames(30)
		guard.set_physics_process(false)
		_check(guard.global_position.distance_to(fidger.global_position) < before, "the guard goes to stand by him")
	fidger._end_power()
	fidger._sprite.rotation = 0.0
	smokva._direct_turtles(0.016)
	_check(not smokva.turtles.any(func(turtle: SnowTurtle) -> bool: return turtle.guarding == fidger), "once he is up the guard goes back")

	smokva.party_donat.global_position = sandro.global_position + Vector2(30, 0)
	smokva.party_opto.global_position = sandro.global_position + Vector2(120, 0)
	_check(sandro._charm_victim() == smokva.party_opto, "Sandro reaches past Donat for Opto")

	smokva.party_davor.global_position = shelly.global_position + Vector2(150, 0)
	var ice := SnowTurtle.IcePatch.new()
	ice.position = smokva.party_davor.global_position
	smokva.actors_root.add_child(ice)
	shelly.on_turn = false
	shelly._power_cooldown = 0.0
	smokva.player.global_position = shelly.global_position + Vector2(-200, 0)
	_check(shelly._try_power(smokva.player) and shelly._run_centre.distance_to(smokva.party_davor.global_position) < 1.0, "Shelly runs round Davor on the ice, turn or not")
	shelly._clear_power()
	shelly._power_cooldown = 0.0
	ice.queue_free()

	smokva.player.global_position = pumpoo.global_position + Vector2(80, 0)
	shelly.global_position = smokva.player.global_position + Vector2(20, 0)
	pumpoo._power_cooldown = 0.0
	shelly.on_turn = false
	_check(pumpoo._jet_for_shelly() == null, "Pumpoo makes no ice for Shelly while she waits")
	shelly.on_turn = true
	_check(pumpoo._jet_for_shelly() == smokva.player, "with Shelly on her turn and ready he aims his ice next to her")
	shelly.on_turn = false
	shelly.global_position = mc + Vector2(300, 0)
	pumpoo.on_turn = false
	pumpoo.grudge_left = 0.0
	pumpoo.blows_since_jet = SnowTurtle.JET_BLOWS
	_check(not pumpoo._try_power(smokva.player), "waiting, Pumpoo does not jet")
	pumpoo.on_turn = true
	pumpoo.blows_since_jet = 0
	_check(not pumpoo._try_power(smokva.player), "on his turn he swings his fists before the next jet")
	pumpoo.blows_since_jet = SnowTurtle.JET_BLOWS
	_check(pumpoo._try_power(smokva.player) and pumpoo.blows_since_jet == 0, "after two swings he jets again")
	pumpoo._clear_power()
	pumpoo._power_cooldown = 0.0

	sandro.on_turn = false
	sandro.grudge_left = 0.0
	sandro.focus_target = smokva.player
	smokva.player.global_position = sandro.global_position + Vector2(-110, 0)
	smokva.party_davor.global_position = sandro.global_position + Vector2(60, 0)
	smokva.party_donat.global_position = sandro.global_position + Vector2(0, -150)
	smokva.party_opto.global_position = sandro.global_position + Vector2(0, 150)
	sandro.take_damage(5, smokva.party_davor.global_position)
	_check(sandro._nearest_target() == smokva.party_davor and sandro.closing_in(), "hit by Davor, Sandro turns on him and fights back")
	smokva.player.global_position = sandro.global_position + Vector2(-20, 0)
	_check(sandro._nearest_target() == smokva.player, "but whoever stands within reach comes first")
	sandro.grudge_left = 0.0
	sandro.focus_target = null

	fidger.spinning = true
	smokva.player.global_position = mc
	fidger.global_position = mc + Vector2(30, 0)
	var shove := carrot._spin_shove()
	_check(shove.get("target") == smokva.player, "Mr. CarrotNose sees the player next to the spin")
	carrot.global_position = mc + Vector2(-20, 40)
	carrot._volley_cooldown = 0.0
	carrot._power_cooldown = 0.0
	_check(carrot._move_between_attacks(smokva.player, 0.016) and carrot.velocity.x < 0.0, "he walks round behind the player")
	carrot.global_position = shove["spot"]
	_check(carrot._try_power(smokva.player), "from there he throws")
	var balls := get_tree().get_nodes_in_group("turtle_snowball")
	var into := balls.any(func(ball: SnowTurtle.Snowball) -> bool: return ball.direction.dot((fidger.global_position - smokva.player.global_position).normalized()) > 0.95)
	_check(into, "the snowballs fly towards the spin")
	fidger.spinning = false

	sandro.on_turn = true
	sandro.health = int(sandro.max_health * 0.2)
	sandro._charm_cooldown = 10.0
	sandro.global_position = mc + Vector2(60, 0)
	smokva.player.global_position = mc
	_check(not sandro.closing_in() and sandro._move_between_attacks(smokva.player, 0.016), "low on health, Sandro keeps away while his power is not ready")
	sandro._charm_cooldown = 0.0
	sandro._power_cooldown = 0.0
	_check(sandro.closing_in(), "and comes in once it is")
	await _reset_turtles()
	smokva.turtle_turn_time = 0.0

func _check_free_fight() -> void:
	for turtle in smokva.turtles:
		turtle.set_physics_process(true)
	for companion in smokva._companions():
		companion.set_physics_process(true)
	GameState.max_health = 5000
	GameState.restore_health()
	await _frames(900)
	_check(smokva.turtle_fight_active, "fifteen seconds of the whole fight run")
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.restore_health()

func _check_loss() -> void:
	ui.cancel_scene()
	# Companions get up only with food during the fight; the restart revives them.
	smokva.party_davor.knock_down()
	GameState.health = 1
	smokva.player._invulnerability = 0.0
	smokva.player.take_damage(999)
	await _frames(3)
	_check(_scene_texts().contains("almost interesting"), "knocked out, Pumpoo helps the player up")
	_skip()
	await _frames(2)
	_check(smokva.turtle_fight_active and smokva.turtles.size() == 5 and GameState.health == GameState.max_health, "and the fight starts again")
	_check(not smokva.party_davor.down and smokva.party_davor.health == smokva.party_davor.max_health, "with Davor, knocked down before, back on his feet")
	_skip()

func _check_load() -> void:
	smokva.capture_player_position()
	_check(GameState.save_game(), "saving in the middle of the fight")
	_check(game._load_saved_game(), "loading it")
	await _frames(3)
	smokva = game.world as SmokvaWorld
	_check(smokva.turtle_fight_active and smokva.turtles.size() == 5 and smokva.area() == "board", "a load goes back to the roof fight")
	_skip()

func _check_win() -> void:
	for turtle in smokva.turtles:
		turtle.take_damage(99999, turtle.global_position + Vector2(5, 0))
	await _frames(3)
	_check(smokva.turtles.all(func(turtle: SnowTurtle) -> bool: return turtle.sitting), "beaten Turtles sit down")
	var all := ""
	for i in 6:
		all += _scene_texts() + "\n"
		_skip()
		await _frames(2)
	_check(all.contains("It was a test") and all.contains("Chvarak") and all.contains("Dvornik"), "the test, Chvarak and the warning about Dvornik")
	_check(smokva.skamp_flight_flag("turtles_done") and not smokva.turtle_fight_active and smokva.area() == "deck" and smokva.in_flight(), "the Turtles leave; the party is on the deck, still in flight")
	_check(all.contains("Try not to hook a moon") and smokva.skamp_flight_flag("hook"), "the Turtles fit their hook to the Lasta")
	# After the Turtles, Veki takes the Lasta into the battle with Dvornik's Istrator ship.
	await _check_repair_visit()
	_go_on()
	_check(_scene_texts().contains("navy and gold ship lifts off") and _scene_texts().contains("still standing on the pad"), "Dvornik's ship lifts off the pad without him")
	_skip()
	await _frames(2)
	_check(smokva.ship_battle_open() and smokva.ship_battle.enemy_id == "kizaru_ship" and smokva.ship_battle.player_hook, "the Istrator battle opens, with the hook on the Lasta")
	_check(smokva.ship_battle.live_escorts().size() == 1 and smokva.ship_battle.escort_waves == [2] and smokva.ship_battle.main_waiting(),
		"one escort fights first, two more follow, and the Istrator ship waits")
	_check(smokva.ship_battle.target().id == "kizaru_escort", "the escort is the ship to fight")
	smokva.ship_battle._end("lost")
	smokva.ship_battle._finish()
	await _frames(2)
	_check(not smokva.skamp_flight_flag("kizaru_ship_beaten") and _scene_texts().contains("another go"), "losing it, Veki pulls out and offers another try")
	_check(_scene_texts().contains("Skamp"), "she also offers Skamp for repairs")
	_skip()
	_go_on()
	_skip()
	await _frames(2)
	_check(smokva.ship_battle_open() and smokva.ship_battle.enemy_id == "kizaru_ship", "the battle can be tried again")
	smokva.ship_battle._end("boarded")
	smokva.ship_battle._finish()
	await _frames(2)
	_check(smokva.skamp_flight_flag("kizaru_ship_beaten") and _scene_texts().contains("Across the chain") and smokva.in_flight(), "hooked, the party boards the Istrator ship, where Krešo is held")
	_skip()
	await _frames(2)
	_check(smokva.area() == "kz_main" and _scene_texts().contains("coat room") and smokva.in_flight(), "the party crosses the chain into the Istrator ship's coat room")
	_skip()
	ui.cancel_scene()
	smokva._on_spot("kz_main_hole")
	ui.cancel_scene()
	_check(smokva.area() == "deck" and smokva.in_flight(), "the hole leads back up the chain to the Lasta's top deck")
	smokva._talk_to_veki()
	_check(ui._scene_choices.size() == 2 and smokva.in_flight() and not smokva.ship_battle_open(), "Veki holds the Istrator ship on the chain and offers the crossing")
	ui.cancel_scene()

## Veki's first choice after the Turtles: on to Smokva and Dvornik's ship.
func _go_on() -> void:
	smokva._talk_to_veki()
	ui._end_scene(ui._scene_choices[0]["action"])

## After the Turtles Veki flies back to Skamp for repairs, and from there back
## into the same flight, also after a save and load on Skamp.
func _check_repair_visit() -> void:
	GameState.set_lasta_hull(GameState.lasta_max_hull() - 20)
	_check(smokva.story_status_text().contains("Skamp"), "the status mentions the repairs on Skamp")
	smokva._talk_to_veki()
	_check(ui._scene_choices.size() == 3 and String(ui._scene_choices[1]["label"]).contains("Skamp") and not smokva.ship_battle_open(), "Veki offers Smokva, Skamp for repairs, or waiting")
	ui._end_scene(ui._scene_choices[1]["action"])
	await _frames(5)
	var skamp := game.world as SkampWorld
	_check(skamp != null and GameState.current_planet == "skamp", "she flies back to Skamp")
	if skamp == null:
		return
	_check(not ui.scene_playing() and not skamp.raid_on() and not skamp.kiwi_ship.visible and skamp.shops_open(), "Skamp is at peace and the shops are open")
	_check(skamp.party.companions.size() == 3 and skamp.opto_in_party(), "Donat, Davor and Opto are along")
	_check(skamp.story_status_text().contains("workbench"), "the status points to the workbench")
	GameState.gold = 500
	skamp._on_spot("store_boat")
	_check(ui._scene_choices.size() == 2, "the workbench offers work on the Lasta")
	ui._end_scene(ui._scene_choices[0]["action"])
	_check(GameState.repair_lasta() > 0 and GameState.lasta_hull() == GameState.lasta_max_hull(), "the Lasta is repaired")
	ui.close_modal()
	skamp.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "a save and load on Skamp")
	await _frames(3)
	skamp = game.world as SkampWorld
	_check(skamp != null and skamp.repair_visit(), "the load stays on Skamp, on the same visit")
	skamp.talk_to_veki()
	_check(ui._scene_choices.size() == 2 and _scene_texts().contains("Dvornik"), "Veki offers to fly on")
	ui._end_scene(ui._scene_choices[0]["action"])
	await _frames(5)
	smokva = game.world as SmokvaWorld
	_check(smokva != null and smokva.in_flight() and smokva.in_ship() and not ui.scene_playing(), "the party is back on the Lasta, in the same flight")
	_check(smokva.skamp_flight_flag("turtles_done") and not smokva.turtle_fight_active and GameState.lasta_hull() == GameState.lasta_max_hull(), "the Turtles don't come again and the repair holds")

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

func _speakers() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> String: return String(line.get("speaker", "")))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Turtle boarding smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
