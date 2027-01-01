extends Node

## Touch, from Veki's helm to the well: the landing, the wheat, the gate, the town, the split,
## Donat against Hank with the Fencing Master and Davor's Cut, the MC against Raja, Opto against
## Žeravica, the regroup, and saves on the way; then without Opto.
## Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory (rendered: screenshots).

const Before := preload("res://tests/heemob_smoke.gd")

var game: Node
var ui: GameUI
var world: TouchWorld
var failures := 0
var checks := 0

func _ready() -> void:
	get_tree().create_timer(380.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		_finish())
	_run.call_deferred()

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG, CruiserBrig.TOGETHER_FLAG, CruiserEscape.ESCAPED_FLAG] \
			+ Before.BRIG_FLAGS + Before.ESCAPE_FLAGS + Before.FLIGHT_FLAGS + Before.HEEMOB_FLAGS:
		_flag(id)
	GameState.max_health = 260
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = [148, 1950]
	GameState.inventory["iron_armor"] = 1
	GameState.equipment["armor"] = "iron_armor"
	GameState.inventory["iron_sword"] = 1
	GameState.equipment["weapon"] = "iron_sword"
	TouchWorld.story = false
	await _walk_only()
	TouchWorld.story = true
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(8)
	ui.cancel_scene()
	var ship := game.world as DijkhavenWorld
	ship._scene_on = false
	ship.enter("escort", "escort_mc_at")
	ship.use_spot("escort_veki")
	await _frames(3)
	_check(ui.scene_playing(), "Veki asks whether to land")
	await _choose("Take us down")
	await _until(func() -> bool: return game.world is TouchWorld)
	_check(game.world is TouchWorld, "the escort goes on to Touch")
	if not game.world is TouchWorld:
		_finish()
		return
	await _story(true)
	for id in [TouchWorld.LANDED_FLAG, TouchWorld.WHEAT_FLAG, TouchWorld.GATE_FLAG, TouchWorld.SCHOOL_FLAG, TouchWorld.MASTER_FLAG, TouchWorld.BOOK_FLAG, "touch_donat_home",
			TouchWorld.GATE_FLAG + "_seen", TouchWorld.SPLIT_FLAG, TouchWorld.HALL_SEEN_FLAG, TouchWorld.HANK_ROUND_FLAG, TouchWorld.RAJA_FLAG, TouchWorld.ZERAVICA_FLAG, TouchWorld.REGROUP_FLAG] + GrainTunnels.GROUP_FLAGS:
		GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + id)
	_flag(CruiserBrig.OPTO_JOINED_FLAG)
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _story(false)
	_words()
	_finish()

## The map alone: every place can be walked to, every door opens, and nothing happens on the way.
func _walk_only() -> void:
	_flag(TouchWorld.JOURNEY_FLAG)
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _frames(8)
	world = game.world
	var flags := GameState.defeated_persistent_enemies.size()
	for id: String in world.markers:
		if not id.begins_with("touch_") or id.contains("_rect_"):
			continue
		var to: Vector2 = world._walkable(world.marker(id))
		var path: PackedVector2Array = world.tiled_loader.get_walk_path(world.marker("touch_mc_at"), to)
		_check(path.is_empty() == false and path[-1].distance_to(to) < 26.0 or to.distance_to(world.marker("touch_mc_at")) < 26.0, "a way to " + id)
		world.move_player(to)
		await _frames(3)
		_check(not ui.scene_playing() and not world.fight.running() and world.player.global_position.distance_to(to) < 20.0, "nothing happens at " + id)
	for id: String in ["school"] + TouchWorld.DOORS.keys():
		world.use_spot(id)
		await _frames(2)
		_check(not ui.scene_playing(), "a door only: " + id)
	for id: String in world.folk:
		_check(not world.folk[id].visible and not world.folk[id].is_in_group("interactable"), "nobody there: " + id)
	_check(GameState.defeated_persistent_enemies.size() == flags, "no story flags are set")
	world.enter("touch", "touch_well_at")
	var at: Vector2 = world.player.global_position
	await _reload()
	_check(world.player.global_position.distance_to(at) < 4.0, "a save keeps the place")
	GameState.touch_position = []
	GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + TouchWorld.JOURNEY_FLAG)

func _story(opto: bool) -> void:
	world = game.world
	var route := "with Opto" if opto else "without Opto"
	await _wait_scene()
	_check(world.with_opto() == opto and ui.scene_playing(), "the landing, " + route)
	await _shot("landing_%s" % opto)
	await _talk_through()
	_check(world.has_flag(TouchWorld.LANDED_FLAG), "landed")
	await _reload()
	_check(world.area == "touch" and world.concept(world.player.global_position).y > 780, "a save opens at the escort")
	# Not round the back, before the gate.
	_check(world.closed(world.marker("touch_hatch_at")) == "landing", "the school is closed before the gate")
	# The walk is possible: from the escort to the gate, and the wheat has to be crossed.
	for stop in ["touch_wheat_edge_at", "touch_wheat_at", "touch_gate_at", "touch_well_at", "touch_school_at", "touch_donat_home_at", "touch_davor_home_at", "touch_mill_at", "touch_pond_at"]:
		var path: PackedVector2Array = world.tiled_loader.get_walk_path(world.marker("touch_mc_at"), world.marker(stop))
		_check(path.size() > 1 and path[-1].distance_to(world.marker(stop)) < 26.0, "a way from the escort to " + stop)
	world.move_player(world._walkable(world.marker("touch_wheat_edge_at")))
	await _frames(6)
	await _shot("wheat_edge_%s" % opto)
	world.move_player(world._walkable(world.marker("touch_wheat_at")))
	await _frames(4)
	_check(ui.scene_playing(), "the wheat goes quiet")
	await _talk_through()
	_check(world.fight.fight == "wheat" and world.fight.standing() == 7, "locusts in the wheat")
	var spread := Rect2(world.fight.foes[0].global_position, Vector2.ZERO)
	for foe in world.fight.foes:
		spread = spread.expand(foe.global_position)
	_check(spread.size.x > 220.0 and spread.size.y > 180.0, "the locusts are spread through the wheat: %s" % spread.size)
	await _frames(70)
	await _shot("wheat_fight_%s" % opto)
	await _win(TouchWorld.WHEAT_FLAG)
	# The gate: the soldiers run, and the party fights the swarm that comes down on them.
	world.move_player(world._walkable(world.marker("touch_gate_at") + Vector2(16, 0)))
	await _frames(4)
	_check(ui.scene_playing() and not world.has_flag(TouchWorld.GATE_FLAG), "the soldiers see them")
	_check(world.folk["sergeant"].visible and world.folk["guard_1"].visible and world.folk["guard_2"].visible, "the sergeant and her soldiers stand at the carts")
	await _shot("gate_%s" % opto)
	await _talk_through()
	_check(world.fight.fight == "gate" and world.fight.standing() == 9 and not world.folk["sergeant"].visible, "nine locusts at the gate, and no soldiers")
	for foe in world.fight.foes:
		_check(foe.enemy_id == "dijk_locust", "only locusts at the gate")
		break
	await _frames(100)
	await _shot("gate_fight_%s" % opto)
	if opto:
		GameState.health = 0
		GameState.health_changed.emit(0, GameState.max_health)
		await _wait_scene()
		await _talk_through()
		_check(world.fight.fight == "gate" and world.fight.standing() == 9 and GameState.health == GameState.max_health and game.world == world, "a lost fight starts again, without a reload: %s %d %d/%d" % [world.fight.fight, world.fight.standing(), GameState.health, GameState.max_health])
	await _win(TouchWorld.GATE_FLAG)
	_check(world.folk["sergeant"].visible and not world.folk["guard_1"].visible and not world.fight.running(), "only the sergeant is left")
	world.talk_to("sergeant")
	await _frames(2)
	_check(ui.scene_playing(), "and talks")
	await _talk_through()
	if opto:
		await _town()
	# The closed parts.
	for shut: Array in [["harbour", Vector2(1000, 430)], ["barns", Vector2(940, 190)], ["farm", Vector2(925, 706)]]:
		world.move_player(world._walkable(world.marker("touch_road_end_at")))
		await _frames(4)
		# Two steps on the open road, so that the way back is a short one, as it is on foot.
		world.move_player(world._walkable(world.marker("touch_road_end_at") + Vector2(-24, 0)))
		await _frames(4)
		var open: Vector2 = world.player.global_position
		world.player.global_position = world.marker("touch_rect_origin") + Vector2(shut[1]) * TouchWorld.K
		_check(world.closed(world.player.global_position) == shut[0], "closed: " + String(shut[0]))
		await _frames(4)
		_check(ui.scene_playing() and world.player.global_position.distance_to(open) < 40.0, "turned back from the " + String(shut[0]))
		await _talk_through()
	world.move_player(world._walkable(world.marker("touch_ship_look_at")))
	await _frames(40)
	await _shot("harbour_%s" % opto)
	_check(not ui.scene_playing(), "the harbour can be seen from the road")
	world.move_player(world._walkable(world.marker("touch_school_at") + Vector2(0, 10)))
	await _frames(10)
	world.use_spot("school")
	await _frames(3)
	_check(world.area == "touch" and ui.scene_playing(), "the school is barred before the square")
	await _talk_through()
	# The square: three things at once, and they split up.
	world.move_player(world._walkable(world.marker("touch_well_at") + Vector2(0, 14)))
	await _frames(4)
	_check(ui.scene_playing(), "fireworks, a tiger and green smoke")
	await _shot("split_%s" % opto)
	await _talk_through()
	await _until(func() -> bool: return world.has_flag(TouchWorld.SPLIT_FLAG) and not world._scene_on)
	await _frames(4)
	_check(world.area == "touch" and world.duelist() == world.party_donat and not world.player.visible and world.party_donat.visible and world.party.controlled_actor() == world.party_donat, "Donat alone at the square, and played")
	if opto:
		_check(not world.party_opto.visible, "Opto is away")
	await _reload()
	_check(world.area == "touch" and world.party.controlled_actor() == world.party_donat and world.party_donat.global_position.distance_to(world.marker("touch_well_at")) < 120.0, "a save keeps Donat at the square")
	# He walks to the school; the path is there.
	var path: PackedVector2Array = world.tiled_loader.get_walk_path(world.party_donat.global_position, world.marker("touch_school_at"))
	_check(path.size() > 1 and path[-1].distance_to(world.marker("touch_school_at")) < 26.0, "Donat can walk to the school")
	world.move_player(world._walkable(world.marker("touch_school_at") + Vector2(0, 10)))
	await _frames(6)
	world.use_spot("school")
	await _frames(3)
	_check(world.area == "hall" and ui.scene_playing(), "the hall, and the Master on the floor")
	await _shot("hall_%s" % opto)
	await _talk_through()
	_check(world.has_flag(TouchWorld.HALL_SEEN_FLAG) and not world.fight.running(), "nothing starts until he goes up")
	world.use_spot("hall_stairs")
	await _frames(3)
	_check(world.area == "gallery" and ui.scene_playing(), "up the stairs to Hank")
	_check(is_instance_valid(world._boss_picture) and world._speaker("Hank") == world._boss_picture, "Hank stands there while he talks")
	await _reload(true)
	await _wait_scene()
	_check(world.area == "gallery" and ui.scene_playing() and not world.player.visible, "a save on the gallery starts the round again")
	await _talk_through()
	await _until(func() -> bool: return world.fight.running())
	_check(world.fight.fight == "hank_round" and world.area == "gallery" and world._hank() != null, "Hank on the gallery")
	await _frames(90)
	await _shot("gallery_%s" % opto)
	# Hank sidesteps ordinary blows; after a few of them a rocket knocks Donat down.
	var hank: HankBoss = world._hank()
	var hp := hank.health
	for i in TouchWorld.HANK_DODGES + 4:
		if hank.dodges >= TouchWorld.HANK_DODGES:
			break
		hank.take_damage(30, world.party_donat.global_position)
		await _frames(35)
	_check(hank.dodges >= TouchWorld.HANK_DODGES and hank.health > hp - 120, "Hank sidesteps most blows: %d dodges, %d -> %d" % [hank.dodges, hp, hank.health])
	await _wait_scene()
	await _talk_through()
	await _until(func() -> bool: return world.has_flag(TouchWorld.HANK_ROUND_FLAG) and not world._scene_on)
	await _frames(4)
	_check(world.area == "hall" and not world.fight.running() and world.spots["master"].visible, "Donat lands in the hall, by the Master")
	await _master()
	await _book()
	await _talk_until(func() -> bool: return world.fight.fight == "hank")
	_check(world.fight.fight == "hank" and world.area == "hall", "Hank comes down to the hall")
	await _shot("hank_hall_%s" % opto)
	await _cut_test()
	await _hank_slip_test()
	await _win(TouchWorld.SCHOOL_FLAG, true)
	await _talk_until(func() -> bool: return world.has_flag(TouchWorld.MASTER_FLAG))
	_check(world.has_flag(TouchWorld.MASTER_FLAG) and not world.folk["master"].visible, "the Fencing Master is carried to the tunnels")
	# The MC and Raja.
	await _talk_until(func() -> bool: return is_instance_valid(world._boss_picture) or world.fight.fight == "raja")
	_check(is_instance_valid(world._boss_picture) and world._boss_picture.visible and ui.scene_playing(), "Raja stands at the pond while he talks")
	await _talk_until(func() -> bool: return world.fight.fight == "raja")
	_check(not is_instance_valid(world._boss_picture) or world._boss_picture.is_queued_for_deletion(), "and the picture goes when the fight starts")
	_check(world.fight.fight == "raja" and world.player.visible and not world.party_donat.visible and world.party.controlled_actor() == world.player, "the MC alone at the pond")
	var raja: Enemy = world.fight.foes[0]
	world.player.set_physics_process(false)
	await _frames(240)
	world.player.set_physics_process(true)
	_check(raja.health == raja.max_health, "nobody away hits Raja: %d/%d" % [raja.health, raja.max_health])
	await _shot("raja_%s" % opto)
	await _win(TouchWorld.RAJA_FLAG)
	if opto:
		await _talk_until(func() -> bool: return world.fight.fight == "zeravica")
		_check(world.fight.fight == "zeravica" and world.party_opto.visible and not world.player.visible and world.party.controlled_actor() == world.party_opto, "Opto alone at the farm")
		await _reload(true)
		await _wait_scene()
		await _talk_through()
		await _talk_until(func() -> bool: return world.fight.fight == "zeravica")
		_check(world.fight.fight == "zeravica" and not world.player.visible, "a save at the farm starts there again")
		await _frames(90)
		await _shot("zeravica")
		await _win(TouchWorld.ZERAVICA_FLAG)
		_check(world.get_tree().get_nodes_in_group("hammer_puts_out").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "her fires go out with her")
	await _until(func() -> bool: return world.has_flag(TouchWorld.REGROUP_FLAG) or ui.scene_playing())
	if opto:
		# Donat does not come to the well. The two others go down into the grain tunnels
		# (touch_tunnels_smoke plays them).
		_check(not world.party_donat.visible and world.player.visible and world.party_opto.visible, "the MC and Opto at the well")
		await _talk_until(func() -> bool: return world.tunnels.running() and not world._scene_on)
		_check(world.has_flag(TouchWorld.REGROUP_FLAG) and world.area == "tunnels" and world.tunnels.group == 1 and world.duelist() == null, "down into the tunnels with group 1")
		await _shot("regroup_true")
		await _reload()
		_check(world.area == "tunnels" and world.tunnels.group == 1 and not world.party_donat.visible and world.party.controlled_actor() == world.player and GameState.knows_davor_cut(), "and so after a load")
		await _talk_through()
	else:
		await _talk_through()
		await _talk_until(func() -> bool: return world.has_flag(TouchWorld.REGROUP_FLAG))
		_check(world.has_flag(TouchWorld.REGROUP_FLAG) and world.player.visible and world.party_donat.visible and world.duelist() == null, "together again at the well")
		await _shot("regroup_false")
		await _reload()
		_check(world.player.visible and world.party_donat.visible and world.party.controlled_actor() == world.player and GameState.knows_davor_cut(), "and so after a load")
	if opto:
		for room in ["gallery", "inn", "donat_home", "davor_home"]:
			world.enter(room, room + "_mc_at")
			await _frames(8)
			_check(world.area == room and world.area_rect.has_point(world.player.global_position), "inside: " + room)
			await _shot(room)

func _master() -> void:
	world.move_player(world._walkable(world.marker("hall_master_at") + Vector2(20, 6)))
	await _frames(12)
	_check(world.spots["master"].visible, "the Fencing Master can be talked to")
	world.use_spot("master")
	await _frames(3)
	var table := false
	for line: Dictionary in ui._scene_lines:
		table = table or String(line["text"]).contains("Under the table")
	_check(table == not world.has_flag(TouchWorld.BOOK_FLAG), "he sends them to the table only when the book is still there")
	await _shot("master_%s" % world.with_opto())
	await _talk_through()

func _book() -> void:
	_check(not GameState.knows_davor_cut() and not world.party_donat.davor_cut(), "no cut before the book")
	world.move_player(world._walkable(world.marker("hall_table_at") + Vector2(0, 6)))
	await _frames(12)
	_check(world.spots["table"].visible, "the table can be looked under")
	world.use_spot("table")
	await _frames(3)
	await _shot("book_%s" % world.with_opto())
	await _talk_through()
	_check(GameState.knows_davor_cut() and world.spots["table"].text.begins_with("Read"), "the book teaches Davor's Cut")

## Each of the town's people and doors: in reach with E, and with something to say.
func _town() -> void:
	for id: String in TouchWorld.FOLK:
		if id == "sergeant":
			continue
		world.talk_to(id)
		await _frames(2)
		_check(ui.scene_playing(), id + " talks")
		ui._end_scene(Callable())
		await _frames(1)
	for id: String in TouchWorld.SPOTS.keys() + TouchWorld.LOOKS.keys():
		var spot: Node2D = world.spots[id]
		var stand: Vector2 = world._walkable(spot.global_position)
		_check(stand.distance_to(spot.global_position) < 20.0, "%s can be reached" % id)
	for id in ["bakery", "tax", "mill", "star", "hatch", "inn", "donat_home", "davor_home", "pond"]:
		var key: String = id if TouchWorld.SPOTS.has(id) else "touch_" + String(id)
		world.player.global_position = world._walkable(world.spots[key].global_position + Vector2(0, 8))
		world.player._update_nearest_interactable()
		_check(world.player._current_interactable == world.spots[key], "E at " + key)
	world.use_spot("bakery")
	await _frames(3)
	_check(ui.modal_overlay.visible, "the bakery sells")
	await _shot("bakery")
	ui.close_modal()
	world.enter("inn", "inn_mc_at")
	world.talk_to("keeper")
	await _frames(3)
	_check(ui.modal_overlay.visible, "the inn sells")
	ui.close_modal()
	world.enter("touch", "touch_donat_home_at")
	await _frames(20)
	await _shot("donat_yard")
	world.use_spot("donat_home")
	await _frames(3)
	_check(world.area == "donat_home" and ui.scene_playing(), "the neighbour in Donat's house")
	await _talk_through()
	world.use_spot("donat_door")
	await _frames(3)
	_check(world.area == "touch" and not ui.scene_playing(), "and out again")
	world.enter("touch", "touch_davor_home_at")
	await _frames(20)
	_check(not ui.scene_playing(), "Davor's house is not in the closed part")
	await _shot("davor_yard")

## Hank sidesteps Donat's ordinary blows, but not the Cut.
func _cut_test() -> void:
	await _frames(30)
	var hank: HankBoss = world._hank()
	var donat := world.party_donat
	world.fight.hold(true)
	hank.global_position = donat.global_position + Vector2(30, 0)
	donat.facing = Vector2.RIGHT
	donat.cut_cooldown = 0.0
	var hp := hank.health
	var dodges := hank.dodges
	var press := InputEventAction.new()
	press.action = "davor_cut"
	press.pressed = true
	world.player._unhandled_input(press)
	_check(hank.health < hp and hank.dodges == dodges, "K: the Cut hits Hank and he can't sidestep it: %d -> %d" % [hp, hank.health])
	await _frames(2)
	await _shot("cut")
	_check(donat.cut_cooldown > 3.0 and not donat.davor_cut(), "then it has to wait")
	world.fight.hold(false)

func _hank_slip_test() -> void:
	var hank := world._hank()
	var donat := world.party_donat
	var hp := hank.health
	var at := hank.global_position
	_check(hank._start_slip(donat.global_position), "Hank starts Hitbox Slip in the hall")
	if not is_instance_valid(hank._hurtbox):
		return
	_check(not world.teams.is_targetable(hank) and world.teams.is_targetable(hank._hurtbox), "attackers target the copy, not Hank's body")
	hank.take_damage(30, donat.global_position)
	_check(hank.health == hp, "hitting the body does nothing while the copy is out")
	hank.attack = "stars"
	hank._attack_in = 0.0
	await _frames(18)
	_check(hank._hurtbox.global_position.distance_to(at) > 30.0, "the hitbox moves away from where it started")
	_check(hank.attack == "" and hank._attack_in > 0.0, "Hank still fires while the hitbox is away")
	hank._hurtbox.take_damage(30, donat.global_position)
	_check(hank.health < hp, "hitting the copy hurts Hank")
	# Step the end directly to check the destination before his normal AI walks again.
	var destination := hank._hurtbox.global_position
	var before_dash := hank.global_position
	hank._slip_left = HankBoss.SLIP_DASH
	hank._step_slip(HankBoss.SLIP_DASH / 2.0, donat)
	_check(hank._joining and hank.global_position.distance_to(destination) < before_dash.distance_to(destination), "Hank visibly moves towards his hitbox")
	var donat_hp := donat.health
	hank._step_slip(HankBoss.SLIP_DASH, donat)
	_check(hank.global_position.distance_to(destination) < 0.1 and donat.health == donat_hp, "his body reaches the hitbox without dealing dash damage")
	_check(not is_instance_valid(hank._hurtbox) and world.teams.is_targetable(hank) and hank.collision_layer != 0, "Hank can be hit at the new position")
	_check(hank._evade_ready == 1.0, "he cannot sidestep for one second after arriving")

func _win(flag: String, cut: bool = false) -> void:
	DonatFighter.cutting = cut
	for foe in world.fight.foes.duplicate():
		if is_instance_valid(foe):
			foe.take_damage(99999, world.player.global_position)
	DonatFighter.cutting = false
	await _wait_scene()
	await _talk_through()
	await _until(func() -> bool: return world.has_flag(flag))
	_check(world.has_flag(flag) and not world.fight.running(), "won: " + flag)

func _reload(in_scene: bool = false) -> void:
	if not in_scene:
		_check(not ui.scene_playing(), "no scene is running before a save")
	ui.cancel_scene()
	world._save()
	game._load_saved_game()
	await _frames(6)
	world = game.world as TouchWorld
	_check(world != null, "the save opens on Touch")

func _words() -> void:
	var text := FileAccess.get_file_as_string("res://scripts/world/touch_world.gd").to_lower()
	for word in ["killer", "execut"]:
		_check(not text.contains(word), "no '%s' in the text" % word)

func _choose(label: String) -> void:
	for i in 40:
		for button in ui.scene_panel.find_children("*", "Button", true, false):
			if (button as Button).is_visible_in_tree() and (button as Button).text.contains(label):
				(button as Button).pressed.emit()
				return
		ui.advance_scene()
		await _frames(1)
	_check(false, "no choice " + label)

func _talk_through() -> void:
	for i in 80:
		if not ui.scene_playing():
			break
		ui.advance_scene()
		await _frames(1)
	await _frames(2)

## Plays the scenes on the way until `done`.
func _talk_until(done: Callable) -> void:
	for i in 600:
		if done.call():
			return
		if ui.scene_playing():
			ui.advance_scene()
		await _frames(1)

func _wait_scene() -> void:
	await _until(func() -> bool: return ui.scene_playing())

func _until(done: Callable) -> void:
	for i in 400:
		if done.call():
			return
		await get_tree().process_frame

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func _flag(id: String) -> void:
	if not GameState.defeated_persistent_enemies.has(PhoenixWorld.FLAG_PREFIX + id):
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)

func _shot(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://touch_%s.png" % id)

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)

func _finish() -> void:
	print("touch_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
