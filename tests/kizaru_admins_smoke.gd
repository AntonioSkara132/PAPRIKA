extends Node

## The two Istrator Admins, Zvonko and Mladen (scripts/actors/kizaru_admin.gd),
## fighting the party on the Snow Turtles' roof in SmokvaWorld's "board" area,
## with Krešo chained in the middle of it. Covers Zvonko's throw (the red line,
## the bounce, the way back, the bow and the score), Mladen's seal (the ring,
## dodging it, no powers for four seconds) and his rule book (the stop, the
## article, the cooldown), and the pair: covering each other's pauses, the
## combo on a sealed body, Krešo's bonk with both Admins stopped, the solo show
## and the emergency regulations, sitting down when beaten, holding and
## clearing the fight. Then several free fights of the whole party with the
## companions' AI and the MC driven by ArenaMcAi, reported as they ran.
##
## Run with an isolated save directory, and with --fixed-fps 60 so the free
## fights run faster than real time:
##   d=$(mktemp -d -p /dev/shm); XDG_DATA_HOME=$d godot --headless --path . --fixed-fps 60 tests/kizaru_admins_smoke.tscn
## With KZ_TRACE=1 in the environment each free fight prints a line for every
## change to the MC's health, with what both Admins were doing.

const FIGHTS := 8
const FIGHT_LIMIT_SECONDS := 240.0
## Places on the Turtles' roof (board area).
const ZVONKO_AT := Vector2(344, 3112)
const MLADEN_AT := Vector2(504, 3112)
const KRESO_AT := Vector2(424, 3136)
## Where the player stands for Zvonko's throws: in reach, clear of Krešo and the pillars.
const THROW_SPOT := Vector2(424, 3096)
const PARTY_AT := {"mc": Vector2(424, 3192), "donat": Vector2(456, 3184), "davor": Vector2(392, 3184), "opto": Vector2(424, 3208)}

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var failures := 0
var checks := 0
var zvonko: KizaruAdmin
var mladen: KizaruAdmin
var kreso: KizaruAdmin.Hostage
var beaten_seen: Array = []
var bot: ArenaMcAi
var _mc_down := false
## The MC's max health after the setup: graduated, plus Brine's bonus.
var _mc_max_health := 0
var _traced_health := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Istrator Admin tests require an isolated save directory")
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
	# Donat taught the MC Evade and Combo on the Lasta before Bavarin.
	GameState.defeated_persistent_enemies.append(GameState.GLITCH_FLAG_PREFIX + "1")
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.restore_health()
	_mc_max_health = GameState.max_health
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	_check(smokva != null and is_instance_valid(smokva.party_opto) and is_instance_valid(smokva.party_donat) and is_instance_valid(smokva.party_davor), "on the Lasta with Donat, Davor and Opto")
	if smokva == null:
		_finish()
		return
	ui.cancel_scene()
	# A defeat reloads the last save when there is one; these tests count a
	# defeat themselves and keep the world they are in.
	if FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	GameState.health_changed.connect(func(health: int, _max_health: int) -> void:
		if health <= 0:
			_mc_down = true)
	await _check_setup()
	await _check_throw()
	await _check_bow()
	await _check_blows()
	await _check_seal()
	await _check_rule_book()
	await _check_cover_bow()
	await _check_cover_read()
	await _check_combo()
	await _check_kreso()
	await _check_hold_and_clear()
	await _check_beaten_zvonko_alone()
	await _check_mladen_alone()
	await _free_fights()
	_finish()

# ---------- setting the fight up ----------

## Fresh Admins and Krešo on the roof, the party in front of them at full health.
func _spawn() -> void:
	KizaruAdmin.clear_effects(smokva.actors_root)
	for node in smokva.actors_root.get_children():
		if node is KizaruAdmin or node is KizaruAdmin.Hostage:
			smokva.actors_root.remove_child(node)
			node.queue_free()
	for body in [smokva.player, smokva.party_donat, smokva.party_davor, smokva.party_opto]:
		KizaruSeal.lift(body)
	await get_tree().process_frame
	zvonko = KizaruAdmin.create("zvonko", ZVONKO_AT)
	mladen = KizaruAdmin.create("mladen", MLADEN_AT)
	kreso = KizaruAdmin.create_kreso(KRESO_AT)
	smokva.actors_root.add_child(kreso)
	smokva.actors_root.add_child(zvonko)
	smokva.actors_root.add_child(mladen)
	KizaruAdmin.pair(zvonko, mladen, KRESO_AT, kreso)
	for admin in [zvonko, mladen]:
		admin.beaten.connect(func(who: KizaruAdmin) -> void: beaten_seen.append(who.kind()))
	GameState.max_health = _mc_max_health
	GameState.restore_health()
	_mc_down = false
	smokva.party.select(0)
	smokva.move_player(PARTY_AT["mc"])
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	var spots := {smokva.party_donat: "donat", smokva.party_davor: "davor", smokva.party_opto: "opto"}
	for companion: RaidSoldier in smokva._companions():
		companion.revive(companion.max_health)
		companion.global_position = PARTY_AT[spots[companion]]
		companion.velocity = Vector2.ZERO
		companion.set_order("attack")
		companion.set_physics_process(true)
	smokva.party_donat.glitch_meter = float(GameData.GLITCH["meter_max"])
	await get_tree().physics_frame

## Only the Admins named in `running` move; the companions stand still. The
## player gets enough health to take every power that is watched.
func _only(running: Array) -> void:
	for admin in [zvonko, mladen]:
		admin.set_physics_process(admin in running)
		admin.velocity = Vector2.ZERO
	# The companions wait on the Lasta's deck, out of the clubs' way, unless a
	# check puts one somewhere.
	var parking := Vector2(300, 2800)
	for companion in smokva._companions():
		companion.set_physics_process(false)
		companion.velocity = Vector2.ZERO
		companion.global_position = parking
		parking.x += 40.0
	GameState.max_health = 5000
	GameState.restore_health()

func _check_setup() -> void:
	await _spawn()
	_check(zvonko.health == 700 and mladen.health == 700 and int(zvonko.definition.get("level", 0)) == 11 and int(mladen.definition.get("level", 0)) == 11, "both Admins are level 11 with 700 health")
	_check(zvonko.partner == mladen and mladen.partner == zvonko and zvonko.kreso_point == KRESO_AT, "pair() makes them partners and tells them where Krešo is")
	_check(zvonko.clubs_in_hand == 2 and mladen.clubs_in_hand == 0, "Zvonko holds Mirko and Slavko")
	_check(KizaruAdmin.KINDS == ["zvonko", "mladen"] and zvonko.kind() == "zvonko" and mladen.kind() == "mladen", "the kinds")
	_check(smokva.area(zvonko.global_position) == "board" and smokva.area(smokva.player.global_position) == "board", "the fight is on the board area")

# ---------- Zvonko ----------

func _check_throw() -> void:
	_only([zvonko])
	zvonko.global_position = ZVONKO_AT
	# Straight at the west wall: the club's way bends once off it.
	var path := zvonko.plan_path(Vector2.LEFT)
	_check(path.size() == 3 and path[1].x < ZVONKO_AT.x and path[2].x > path[1].x, "a throw at a wall plans one bounce off it")
	var length := 0.0
	for i in path.size() - 1:
		length += path[i].distance_to(path[i + 1])
	_check(length <= KizaruAdmin.THROW_RANGE + 1.0 or path[1].distance_to(path[2]) <= KizaruAdmin.BOUNCE_MIN + 1.0, "and the bounce takes the club no further than its range")
	smokva.player.global_position = ZVONKO_AT + Vector2(0, 140)
	zvonko._throw_lines([Vector2.LEFT], false)
	var club: KizaruAdmin.Club = zvonko.clubs[0]
	await get_tree().physics_frame
	_check(club.phase == "warn" and club._line is Line2D and club._line.points.size() == 3, "first a red line shows the club's way, bounce included")
	_check(zvonko.clubs_in_hand == 1 and zvonko.power() == "throw", "one club left his hand")
	await _frames(int(KizaruAdmin.THROW_WARN_SECONDS * 60) + 2)
	_check(club.phase == "out" and not is_instance_valid(club._line), "then the club flies and the line goes")
	await _until(func() -> bool: return club.bounced, 3.0)
	_check(club.bounced, "it bounces off the wall")
	zvonko._throw_cooldown = 99.0
	await _until(func() -> bool: return zvonko.clubs.is_empty(), 4.0)
	_check(zvonko.clubs.is_empty() and zvonko.clubs_in_hand == 2, "and comes back to his hand")
	_check(zvonko.score == 0 and zvonko.power() == "", "a miss scores nothing and he does not bow")
	# Zvonko throws by himself at a target in reach whose line keeps off Krešo.
	smokva.player.global_position = THROW_SPOT
	zvonko.global_position = ZVONKO_AT
	zvonko._throw_cooldown = 0.0
	_check(zvonko._try_throw() and zvonko.clubs.size() == 1, "with a clear line he throws at a target in reach")
	await _until(func() -> bool: return zvonko.clubs.is_empty() and zvonko.power() == "", 6.0)
	zvonko.score = 0

func _check_bow() -> void:
	_only([zvonko])
	zvonko.global_position = ZVONKO_AT
	zvonko._throw_cooldown = 0.0
	smokva.player.global_position = THROW_SPOT
	var health := GameState.health
	_check(zvonko._try_throw(), "he throws at the player")
	zvonko._throw_cooldown = 99.0
	await _until(func() -> bool: return zvonko.power() == "bow", 3.0)
	_check(GameState.health < health, "the club hits the player (%d damage)" % (health - GameState.health))
	_check(zvonko.power() == "bow" and zvonko.is_open(), "after a hit he bows")
	_check(zvonko.score == 10 and _shout(zvonko).length() > 0 and (_shout(zvonko).contains("points") or _shout(zvonko).contains("scores") or _shout(zvonko).contains("money") or _shout(zvonko).contains("crowd")), "and shouts the score: \"%s\"" % _shout(zvonko))
	var before := zvonko.health
	zvonko.take_damage(30, smokva.player.global_position)
	_check(zvonko.health < before and zvonko.power() == "bow", "he can be hit freely while he bows")
	await _frames(int((KizaruAdmin.BOW_SECONDS - 0.3) * 60))
	_check(zvonko.power() == "bow", "the bow lasts about a second and a half")
	await _frames(30)
	_check(zvonko.power() != "bow", "then it ends")
	await _until(func() -> bool: return zvonko.clubs.is_empty(), 4.0)
	zvonko.health = zvonko.max_health

func _club_damage_to_player() -> float:
	return float(zvonko.definition.get("club_damage", 20))

func _check_blows() -> void:
	_only([zvonko])
	smokva.player.global_position = ZVONKO_AT + Vector2(70, 0)
	_check(zvonko._move_between_attacks(smokva.player, 0.016), "with a club in hand he keeps his distance")
	zvonko.clubs_in_hand = 0
	_check(not zvonko._move_between_attacks(smokva.player, 0.016) and not zvonko._try_throw(), "with both clubs out he does not throw and closes in for ordinary blows")
	smokva.player.global_position = zvonko.global_position + Vector2(18, 0)
	var health := GameState.health
	await _until(func() -> bool: return GameState.health < health, 4.0)
	_check(GameState.health < health, "and lands one")
	zvonko.clubs_in_hand = 2
	zvonko.state = Enemy.State.CHASE
	zvonko.global_position = ZVONKO_AT

# ---------- Mladen ----------

func _check_seal() -> void:
	_only([mladen])
	mladen._seal_cooldown = 99.0
	smokva.player.global_position = MLADEN_AT + Vector2(0, 80)
	mladen._start_seal([smokva.player])
	var rings := get_tree().get_nodes_in_group("kizaru_seal_ring")
	_check(rings.size() == 1 and (rings[0] as Node2D).global_position == smokva.player.global_position, "a navy and gold ring shows under the target first")
	_check(not KizaruSeal.on(smokva.player), "and nothing is sealed yet")
	await _frames(int(KizaruAdmin.SEAL_WARN_SECONDS * 60) + 3)
	_check(KizaruSeal.on(smokva.player) and smokva.player.get_node_or_null(KizaruSeal.NODE_NAME) != null, "then the player is sealed, with the stamp over his head")
	var meter: float = smokva.player.glitch_meter
	_check(not smokva.player.glitch_evade() and not smokva.player.is_phasing() and smokva.player.glitch_meter == meter, "sealed, Evade does not start and costs nothing")
	_check(not smokva.player.glitch_combo(), "nor does Combo")
	# Every party member asks the same check.
	KizaruSeal.apply(smokva.party_opto)
	KizaruSeal.apply(smokva.party_donat)
	KizaruSeal.apply(smokva.party_davor)
	smokva.party_davor.can_leap = true
	_check(not smokva.party_opto.ring_ready() and not smokva.party_opto.shield_ready() and not smokva.party_opto.small_ring_ready() and not smokva.party_opto.armor_ready(), "a sealed Opto has no ring, shield or Golden Armor")
	_check(not smokva.party_donat.glitch_evade() and not smokva.party_donat._can_glitch(0.0), "a sealed Donat cannot Evade, Combo or Dash")
	_check(not smokva.party_davor.controlled_leap(), "a sealed Davor cannot leap")
	await _frames(int((KizaruSeal.SECONDS - 0.4) * 60))
	_check(KizaruSeal.on(smokva.player), "the seal lasts four seconds")
	await _frames(40)
	_check(not KizaruSeal.on(smokva.player) and smokva.player.glitch_evade(), "then it goes and the powers come back")
	await _frames(40)
	_check(smokva.party_opto.ring_ready() or smokva.party_opto.shield_ready(), "for Opto too")
	# Stepping out of the ring dodges it.
	mladen._end_power()
	mladen._read_cooldown = 99.0
	smokva.player.global_position = MLADEN_AT + Vector2(0, 80)
	mladen._start_seal([smokva.player])
	await _frames(20)
	smokva.player.global_position += Vector2(40, 0)
	await _frames(int(KizaruAdmin.SEAL_WARN_SECONDS * 60))
	_check(not KizaruSeal.on(smokva.player), "stepping out of the ring dodges the seal")
	await _until(func() -> bool: return mladen.power_state == SmokvaBrawler.Power.NONE, 2.0)
	# So does an Evade timed on the stamp; Mladen tells the bot and Donat when it comes.
	smokva.player.global_position = MLADEN_AT + Vector2(0, 80)
	mladen._start_seal([smokva.player])
	await _frames(int(KizaruAdmin.SEAL_WARN_SECONDS * 60) - 10)
	_check(mladen.seconds_until_hit(smokva.player) < 0.2, "the ring's stamp counts as a hit coming (%.2f s)" % mladen.seconds_until_hit(smokva.player))
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	smokva.player.glitch_evade()
	await _frames(14)
	_check(not KizaruSeal.on(smokva.player), "an Evade running when the stamp comes down dodges the seal")
	await _until(func() -> bool: return mladen.power_state == SmokvaBrawler.Power.NONE, 2.0)
	mladen._read_cooldown = 0.0
	_lift_all()

func _check_rule_book() -> void:
	_only([mladen])
	mladen._seal_cooldown = 99.0
	mladen._read_cooldown = 0.0
	mladen.reads = 0
	smokva.player.global_position = MLADEN_AT + Vector2(-60, 60)
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	_check(smokva.player.glitch_evade(), "the player Evades near Mladen")
	_check(mladen.power() == "read" and mladen.is_open() and mladen.reads == 1, "Mladen stops to look the rule up (%s, %d reads)" % [mladen.power(), mladen.reads])
	_check(_shout(mladen).begins_with("Article 31"), "and shouts the article: \"%s\"" % _shout(mladen))
	_check(is_instance_valid(mladen._book), "with his rule book out")
	var before := mladen.health
	mladen.take_damage(30, smokva.player.global_position)
	_check(mladen.health < before and mladen.power() == "read", "he can be hit while he reads")
	await _frames(int((KizaruAdmin.READ_SECONDS - 0.3) * 60))
	_check(mladen.power() == "read", "reading takes about two seconds")
	await _frames(30)
	_check(mladen.power() == "", "then he puts the book away")
	await _frames(40)
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	_check(smokva.player.glitch_evade() and mladen.power() == "" and mladen.reads == 1, "a second power soon after does not stop him again: the rule book has a cooldown")
	mladen._read_cooldown = 0.0
	smokva.player.global_position = MLADEN_AT + Vector2(-300, 0)
	await _frames(40)
	KizaruSeal.power_used(smokva.player, "evade")
	_check(mladen.power() == "" and mladen.reads == 1, "a power out of his sight does not stop him")
	KizaruSeal.power_used(smokva.party_opto, "ring")
	smokva.party_opto.global_position = MLADEN_AT + Vector2(0, 60)
	KizaruSeal.power_used(smokva.party_opto, "ring")
	_check(mladen.power() == "read" and _shout(mladen).begins_with("Article 40"), "Opto's ring is in the book too: \"%s\"" % _shout(mladen))
	await _until(func() -> bool: return mladen.power() == "", 3.0)
	mladen.health = mladen.max_health
	smokva.party_opto.global_position = Vector2(380, 2800)

# ---------- the pair ----------

func _check_cover_bow() -> void:
	_only([zvonko, mladen])
	_lift_all()
	zvonko.global_position = ZVONKO_AT
	mladen.global_position = MLADEN_AT
	mladen._seal_cooldown = 99.0
	mladen._cover_seal_gap = 0.0
	mladen._read_cooldown = 99.0
	zvonko._throw_cooldown = 99.0
	smokva.player.global_position = MLADEN_AT + Vector2(80, 60)
	smokva.party_donat.global_position = ZVONKO_AT + Vector2(20, 10)
	zvonko._start_bow()
	_check(zvonko.power() == "bow" and mladen._cover_target == smokva.party_donat, "while Zvonko bows Mladen picks whoever is attacking him")
	await _frames(3)
	_check(mladen.power() == "seal" and mladen.covers == 1, "and seals him, though his own seal is not ready (%s, %d)" % [mladen.power(), mladen.covers])
	await _frames(int(KizaruAdmin.SEAL_WARN_SECONDS * 60) + 2)
	_check(KizaruSeal.on(smokva.party_donat), "Donat, by the bowing Zvonko, is sealed")
	await _until(func() -> bool: return zvonko.power() != "bow" and mladen.power_state == SmokvaBrawler.Power.NONE, 3.0)
	await _until(func() -> bool: return zvonko.clubs.is_empty() and zvonko.power() == "", 6.0)
	_lift_all()
	smokva.party_donat.global_position = Vector2(340, 2800)

func _check_cover_read() -> void:
	_only([zvonko, mladen])
	zvonko._combo_target = null
	zvonko.clubs_in_hand = 2
	zvonko._throw_cooldown = 99.0
	mladen._seal_cooldown = 99.0
	mladen._read_cooldown = 0.0
	zvonko.global_position = ZVONKO_AT + Vector2(0, -8)
	smokva.player.global_position = MLADEN_AT + Vector2(14, 30)
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	smokva.player.glitch_evade()
	_check(mladen.power() == "read" and zvonko._cover_target == smokva.player, "while Mladen reads Zvonko picks whoever is next to him")
	await _frames(2)
	_check(zvonko.power() == "throw" and zvonko.covers == 1 and zvonko.clubs.size() == 1, "and throws at him, though his own throw is not ready")
	var club: KizaruAdmin.Club = zvonko.clubs[0]
	var aim: Vector2 = club.path[1] - club.path[0]
	_check(aim.angle_to(smokva.player.global_position - ZVONKO_AT) < 0.5, "at the player by Mladen")
	await _until(func() -> bool: return zvonko.clubs.is_empty() and zvonko.power() == "" and mladen.power() == "", 6.0)

func _check_combo() -> void:
	_only([zvonko, mladen])
	_lift_all()
	zvonko._throw_cooldown = 99.0
	zvonko.clubs_in_hand = 2
	mladen._read_cooldown = 99.0
	mladen._seal_cooldown = 99.0
	zvonko.global_position = ZVONKO_AT
	smokva.player.global_position = THROW_SPOT
	var health := GameState.health
	mladen._start_seal([smokva.player])
	await _frames(int(KizaruAdmin.SEAL_WARN_SECONDS * 60) + 3)
	_check(KizaruSeal.on(smokva.player), "Mladen seals the player")
	_check(zvonko.power() == "throw" and zvonko.combos == 1 and zvonko.clubs.size() == 2, "and Zvonko throws both clubs at him at once (%s, %d combos, %d clubs)" % [zvonko.power(), zvonko.combos, zvonko.clubs.size()])
	var clubs := zvonko.clubs.duplicate()
	_check(clubs.size() == 2 and clubs[1].wait > clubs[0].wait, "the second a little after the first")
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	await _frames(int(KizaruAdmin.THROW_WARN_SECONDS * 60) - 6)
	_check(not smokva.player.glitch_evade() and not smokva.player.is_phasing(), "the sealed player cannot Evade them")
	await _until(func() -> bool: return GameState.health <= health - 2 * int(_club_damage_to_player()) + 10 or zvonko.clubs.is_empty(), 4.0)
	_check(health - GameState.health >= 2 * int(_club_damage_to_player()) - 10, "both clubs land (%d damage)" % (health - GameState.health))
	await _until(func() -> bool: return zvonko.clubs.is_empty() and zvonko.power() == "" and mladen.power_state == SmokvaBrawler.Power.NONE, 8.0)
	_lift_all()

func _check_kreso() -> void:
	_only([zvonko, mladen])
	zvonko._throw_cooldown = 0.0
	zvonko.clubs_in_hand = 2
	mladen._read_cooldown = 99.0
	mladen._seal_cooldown = 99.0
	zvonko.global_position = ZVONKO_AT
	# Krešo stands right between Zvonko and the player.
	var through := KRESO_AT + (KRESO_AT - ZVONKO_AT).normalized() * 40.0
	smokva.player.global_position = through
	for body in [smokva.party_donat, smokva.party_davor, smokva.party_opto]:
		body.global_position = Vector2(560, 3176)
	_check(not zvonko._try_throw() and zvonko.clubs.is_empty(), "Zvonko does not throw with Krešo on his line")
	_check(zvonko._reposition > 0.0, "he walks round instead")
	for body in [smokva.party_donat, smokva.party_davor, smokva.party_opto]:
		body.global_position = Vector2(300, 2800)
	# A throw that does pass him, as a cover throw or a combo can.
	var health_before := kreso.bonks
	zvonko.kreso_hits = 0
	zvonko._throw_lines([(KRESO_AT - ZVONKO_AT).normalized()], false)
	await _until(func() -> bool: return zvonko.kreso_hits > 0, 3.0)
	_check(zvonko.kreso_hits == 1 and kreso.bonks == health_before + 1 and kreso.last_shout().length() > 0, "the club bonks Krešo, who shouts: \"%s\" (%d hits, %d bonks)" % [kreso.last_shout(), zvonko.kreso_hits, kreso.bonks - health_before])
	_check(not kreso.is_in_group("damageable") and not kreso.is_in_group("party_target"), "and takes no damage")
	_check(zvonko.power() == "argue" and mladen.power() == "write_up" and zvonko.is_open() and mladen.is_open(), "Mladen writes Zvonko up and Zvonko argues: both are open (%s, %s)" % [zvonko.power(), mladen.power()])
	_check(_shout(mladen).begins_with("Article 12"), "\"%s\"" % _shout(mladen))
	await _frames(int((KizaruAdmin.KRESO_PAUSE_SECONDS - 0.3) * 60))
	_check(zvonko.power() == "argue" and mladen.power() == "write_up", "for about two seconds")
	await _frames(30)
	_check(zvonko.power() != "argue" and mladen.power() != "write_up", "then they go on")
	await _until(func() -> bool: return zvonko.clubs.is_empty(), 4.0)

func _check_hold_and_clear() -> void:
	_only([zvonko, mladen])
	zvonko._throw_cooldown = 0.0
	zvonko.clubs_in_hand = 2
	smokva.player.global_position = THROW_SPOT
	zvonko._end_power()
	zvonko.global_position = ZVONKO_AT
	_check(zvonko._try_throw(), "a throw for the hold check")
	mladen._seal_cooldown = 99.0
	mladen._start_seal([smokva.party_opto])
	KizaruSeal.apply(smokva.party_donat)
	var seal := smokva.party_donat.get_node(KizaruSeal.NODE_NAME) as KizaruSeal
	KizaruAdmin.hold(smokva.actors_root, true)
	var club: KizaruAdmin.Club = zvonko.clubs[0]
	var wait := club.wait
	var left := seal.left
	await _frames(30)
	_check(club.wait == wait and seal.left == left and not zvonko.is_physics_processing() and not mladen.is_physics_processing(), "hold() stops the Admins, their clubs and the seals")
	KizaruAdmin.hold(smokva.actors_root, false)
	await _frames(2)
	_check(club.wait < wait and seal.left < left, "and starts them again")
	KizaruAdmin.clear_effects(smokva.actors_root)
	await _frames(2)
	_check(get_tree().get_nodes_in_group("kizaru_club").is_empty() and get_tree().get_nodes_in_group("kizaru_seal_ring").is_empty() and get_tree().get_nodes_in_group("kizaru_seal").is_empty(), "clear_effects() takes clubs, rings and seals away")
	_check(zvonko.clubs_in_hand == 2 and zvonko.power() == "" and mladen.power() == "", "and gives Zvonko his clubs back")

func _check_beaten_zvonko_alone() -> void:
	_only([zvonko, mladen])
	beaten_seen.clear()
	mladen.take_damage(5000, smokva.player.global_position)
	_check(mladen.sitting and beaten_seen == ["mladen"], "a beaten Admin sits down and beaten is emitted")
	_check(not mladen.is_in_group("damageable") and mladen.collision_layer == 0 and mladen.out_of_reach(), "out of the fight: nobody can hit him")
	var health := mladen.health
	mladen.take_damage(50)
	_check(mladen.health == health and smokva.nearest_hostile(mladen.global_position, 10.0) != mladen, "and he takes no more damage")
	_check(zvonko.alone() and _shout(zvonko).contains("Solo show"), "Zvonko starts his solo show: \"%s\"" % _shout(zvonko))
	zvonko._throw_cooldown = 0.0
	zvonko.clubs_in_hand = 2
	zvonko._end_power()
	smokva.player.global_position = THROW_SPOT
	_check(zvonko._try_throw() and zvonko.clubs.size() == 2, "alone he throws both clubs at once")
	var a: Vector2 = zvonko.clubs[0].path[1] - zvonko.clubs[0].path[0]
	var b: Vector2 = zvonko.clubs[1].path[1] - zvonko.clubs[1].path[0]
	_check(is_equal_approx(zvonko.clubs[0].wait, zvonko.clubs[1].wait) and absf(rad_to_deg(a.angle_to(b))) > 6.0, "side by side, a little apart")
	await _until(func() -> bool: return zvonko.power() == "bow", 3.0)
	_check(zvonko.power() == "bow", "a hit and he bows")
	var bow_frames := 0
	while zvonko.power() == "bow" and bow_frames < 200:
		bow_frames += 1
		await get_tree().physics_frame
	_check(absf(bow_frames / 60.0 - KizaruAdmin.SOLO_BOW_SECONDS) < 0.1, "but the solo bow is shorter (%.2f s)" % (bow_frames / 60.0))
	await _until(func() -> bool: return zvonko.clubs.is_empty(), 4.0)
	zvonko.take_damage(5000, smokva.player.global_position)
	_check(zvonko.sitting and beaten_seen == ["mladen", "zvonko"], "beaten, Zvonko sits down too")
	await _frames(30)
	_check(get_tree().get_nodes_in_group("kizaru_club").is_empty(), "and his clubs drop")

func _check_mladen_alone() -> void:
	await _spawn()
	_only([zvonko, mladen])
	zvonko.take_damage(5000, smokva.player.global_position)
	_check(zvonko.sitting and mladen.alone() and _shout(mladen).contains("Emergency"), "with Zvonko down Mladen declares emergency regulations: \"%s\"" % _shout(mladen))
	smokva.player.global_position = MLADEN_AT + Vector2(-40, 60)
	smokva.party_opto.global_position = MLADEN_AT + Vector2(40, 60)
	smokva.party_donat.global_position = MLADEN_AT + Vector2(0, 120)
	smokva.party_davor.global_position = MLADEN_AT + Vector2(-20, 130)
	mladen._seal_cooldown = 0.0
	mladen._end_power()
	await _until(func() -> bool: return mladen.power() == "seal", 2.0)
	_check(mladen.seal_rings().size() == 2, "he seals two at once")
	await _frames(int(KizaruAdmin.SEAL_WARN_SECONDS * 60) + 3)
	var sealed := 0
	for body in [smokva.player, smokva.party_opto, smokva.party_donat, smokva.party_davor]:
		if KizaruSeal.on(body):
			sealed += 1
	_check(sealed == 2, "two party members are sealed (%d)" % sealed)
	_lift_all()
	await _until(func() -> bool: return mladen.power_state == SmokvaBrawler.Power.NONE, 2.0)
	mladen._read_cooldown = 0.0
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	smokva.player.glitch_evade()
	_check(mladen.power() != "read" and mladen.reads == 0, "and no longer stops to read")
	_check(mladen._seal_cooldown <= KizaruAdmin.EMERGENCY_SEAL_COOLDOWN, "his seal comes round sooner")

# ---------- free fights ----------

## Whole fights: both Admins, Krešo, the companions on "attack" with their AI,
## the MC driven by ArenaMcAi. A fight is won when both Admins sit, lost when
## the MC goes down, and stops at FIGHT_LIMIT_SECONDS.
func _free_fights() -> void:
	var wins := 0
	var durations: Array = []
	for i in FIGHTS:
		await _spawn()
		bot = ArenaMcAi.new()
		bot.rng.seed = 1000 + i
		var seconds := 0.0
		var outcome := "time"
		var first_down := ""
		var companions_down := {}
		while seconds < FIGHT_LIMIT_SECONDS:
			await get_tree().physics_frame
			seconds += 1.0 / Engine.physics_ticks_per_second
			for companion in smokva._companions():
				if not companion.is_in_group("party_target"):
					companions_down[companion.name] = true
			if first_down.is_empty():
				if zvonko.sitting:
					first_down = "Zvonko %.0fs" % seconds
				elif mladen.sitting:
					first_down = "Mladen %.0fs" % seconds
			if zvonko.sitting and mladen.sitting:
				outcome = "party"
				break
			if _mc_down:
				outcome = "admins"
				break
			if OS.get_environment("KZ_TRACE") != "" and GameState.health != _traced_health:
				var near := []
				for club in get_tree().get_nodes_in_group("kizaru_club"):
					near.append("%s %.0f" % [club.club_name, (club as KizaruAdmin.Club).at.distance_to(smokva.player.global_position)])
				print("TRACE %.2f MC %d -> %d; Z %s %s d=%.0f; M %s %s d=%.0f; clubs %s; sealed %s" % [seconds, _traced_health, GameState.health,
					zvonko.power(), Enemy.State.keys()[zvonko.state], zvonko.global_position.distance_to(smokva.player.global_position),
					mladen.power(), Enemy.State.keys()[mladen.state], mladen.global_position.distance_to(smokva.player.global_position), near, KizaruSeal.on(smokva.player)])
				_traced_health = GameState.health
		bot = null
		if outcome == "party":
			wins += 1
		durations.append(snappedf(seconds, 0.1))
		print("FIGHT %d: winner %s after %.1f s; first Admin down: %s; Zvonko %d hp, Mladen %d hp; MC %d/%d hp; companions down: %s; seals %d, reads %d, combos %d, covers %d+%d, club score %d, Krešo bonked %d" % [
			i + 1, outcome, seconds, first_down if not first_down.is_empty() else "none", zvonko.health, mladen.health,
			GameState.health, GameState.max_health, ", ".join(companions_down.keys()) if not companions_down.is_empty() else "none",
			mladen.seals_landed, mladen.reads, zvonko.combos, zvonko.covers, mladen.covers, zvonko.score, zvonko.kreso_hits])
	print("FIGHTS: party won %d of %d; durations %s" % [wins, FIGHTS, str(durations)])
	_check(true, "free fights ran")

func _physics_process(delta: float) -> void:
	if bot != null and smokva != null and is_instance_valid(smokva.player) and not _mc_down:
		bot.step(smokva.player, smokva, delta)

# ---------- helpers ----------

func _lift_all() -> void:
	for body in [smokva.player, smokva.party_donat, smokva.party_davor, smokva.party_opto]:
		KizaruSeal.lift(body)

func _shout(admin: SmokvaBrawler) -> String:
	return admin._shout.text if is_instance_valid(admin._shout) else ""

func _until(condition: Callable, seconds: float) -> void:
	var frames := int(seconds * 60)
	for i in frames:
		if condition.call():
			return
		await get_tree().physics_frame

func _frames(count: int) -> void:
	for i in maxi(0, count):
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)
		print("FAIL: ", message)

func _finish() -> void:
	print("Istrator Admins smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
