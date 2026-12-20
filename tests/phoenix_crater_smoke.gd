extends Node

## The crater floors of the KinderYouth school (PhoenixCrater, KyHackers): the
## edge rule, the vents, each hacker's special, then every fight played for
## real by a bot (the MC with the move keys and the sword, Donat and Olgra on
## their own; Opto against Štipki with the move keys and his powers), with
## the times and the lowest health printed for tuning, and a load in Opto's part.

const Storm := preload("res://tests/phoenix_storm_smoke.gd")
const TeachersFights := preload("res://tests/ky_teachers_night_fights.gd")
const DormsFights := preload("res://tests/ky_dorms_night_fights.gd")
const FIGHT_LIMIT := 60 * 240

var game: Node
var world: PhoenixWorld
var crater: PhoenixCrater
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the crater test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Storm.set_story_flags()
	for flag: String in ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for move: String in ["ball_run", "ball_roll", "shield_link"]:
		GameState.learn_opto_move(move)
	# CRATER_FROM=teachers runs only the teachers' floor, from the flag of Olgra's
	# floor clear, so it can be run while the floors before it change.
	var from_teachers := OS.get_environment("CRATER_FROM") == "teachers"
	if from_teachers:
		for flag: String in ["storm_split", "storm_floor_dorms", KyDormsNight.OLGRA_DONE]:
			GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the test starts on Phoenix")
	if world == null:
		_finish()
		return
	crater = world.storm.crater
	if from_teachers:
		for i in 8:
			if ui.scene_playing():
				ui._end_scene(Callable())
			await _frames(2)
		var stairs := world._walkable(world.marker("kclr_near_stairs_at") + Vector2(0, -16))
		world.move_player(stairs)
		world.party_donat.place(world._walkable(stairs + Vector2(-14, 6)))
		await _frames(3)
		await _teachers_floor(["kclr_near_stairs"])
		_finish()
		return
	world.move_player(world._walkable(world.marker("kyard_dorms_at")))
	await _frames(2)
	if ui.scene_playing():
		ui._end_scene(Callable())
	await _frames(2)
	await _edge_rule()
	await _specials()
	await _dorms_hall_fight()
	await _dorms_night_fights()
	await _teachers_floor(["kclr_near_stairs"])
	await _opto_fight()
	await _after_stipki()
	await _rooms()
	await _dorm_rooms()
	await _great_hall_rooms()
	await _load_in_opto_part()
	_finish()

# ---------- the rules ----------

func _edge_rule() -> void:
	var centre := PhoenixCrater.crater_centre("ky_classes")
	var radii := PhoenixCrater.crater_radii("ky_classes")
	var rim := crater._room_world("ky_classes", centre + Vector2(0, radii.y + 6))
	_check(crater.pushed_off("ky_classes", rim, Vector2.UP), "a push into the shaft at the rim knocks a body off")
	_check(not crater.pushed_off("ky_classes", rim, Vector2.DOWN), "a push away from the shaft does not")
	var wall := crater._room_world("ky_classes", centre + Vector2(0, 128))
	_check(not crater.pushed_off("ky_classes", wall, Vector2.UP), "a push at the wall, away from the rim, does not")
	var bridge := crater._room_world("ky_classes", centre)
	_check(crater.pushed_off("ky_classes", bridge, Vector2.DOWN) and not crater.pushed_off("ky_classes", bridge, Vector2.RIGHT), "on a bridge a push off its side knocks a body off, a push along it does not")
	_check(not crater.pushed_off("ky_hall", crater._room_world("ky_hall", Vector2(20, 150)), Vector2.RIGHT), "far from the shaft nothing falls")
	# Donat, hit at the rim of the teachers' floor from outside, falls to the dormitory floor.
	var donat := world.party_donat
	var start := world._walkable(rim)
	donat.place(start)
	donat.set_order("hold")
	var before := donat.health
	donat.take_damage(10, start + Vector2(0, 30))
	await _frames(2)
	_check(world.area(donat.global_position) == "ky_dorms" and donat.health < before - 5, "a hit at the rim knocks Donat to the floor below (%s)" % world.area(donat.global_position))
	_check(world.tiled_loader.is_walkable_position(donat.global_position), "he lands on open floor")
	# A hacker who falls is out of the fight, and comes back up the near stairs.
	var dorms_rim := PhoenixCrater.crater_centre("ky_dorms") - Vector2(0, PhoenixCrater.crater_radii("ky_dorms").y + 8)
	var foe := crater._spawn_hacker("csikos", world._walkable(crater._room_world("ky_dorms", dorms_rim)), false)
	foe.take_damage(5, foe.global_position + Vector2(0, -30))
	await _frames(2)
	_check(not foe.visible and foe.fallen_left > 0.0, "a hacker knocked off the edge is out of the fight")
	await _frames(int(60 * PhoenixCrater.HACKER_CLIMB_SECONDS) + 4)
	_check(foe.visible and world.area(foe.global_position) == "ky_dorms" and foe.global_position.distance_to(world.marker("kdmh_near_stairs_at")) < 40.0, "he climbs back up the near stairs")
	crater.clear_fight()
	# A vent blows: whoever stands on it is hit, as a hit from the vent.
	var vent: PhoenixStorm.Vent = crater.vents["ky_hall"][0]
	world.move_player(world._walkable(vent.global_position + Vector2(0, 4)))
	world.player.set_meta(GameState.HIT_FROM_META, Vector2.ZERO)
	world.player.remove_meta(GameState.HIT_FROM_META)
	vent.clock = PhoenixStorm.VENT_SPIT_AT - vent.phase - 0.05
	vent.burned = false
	var health := GameState.health
	await _frames(8)
	_check(GameState.health < health, "a gallery vent blows hot air on whoever stands on it (%d -> %d)" % [health, GameState.health])
	GameState.restore_health()
	world.move_player(world._walkable(world.marker("kyard_dorms_at")))
	donat.set_order("follow")
	await _frames(2)

func _specials() -> void:
	var room := "ky_hall"
	var mc := world.player
	world.move_player(world._walkable(crater._room_world(room, Vector2(60, 190))))
	await _frames(2)
	# Sukman's song: hackers near her hit SING_SHARE as hard; a big hit stops it.
	var sukman := crater._spawn_hacker("sukman", world._walkable(crater._room_world(room, Vector2(60, 100)))) as KyHackers.Sukman
	var hutsul := crater._spawn_hacker("hutsul", world._walkable(crater._room_world(room, Vector2(80, 100))), false)
	sukman._special_wait = 0.0
	await _frames(int(60 * 3.5))
	_check(sukman.singing(), "Sukman sings")
	_check(is_equal_approx(hutsul.boost(), KyHackers.SING_SHARE) and hutsul.hit(10) == 14, "a hacker near her hits 1.4 times as hard")
	sukman.take_damage(KyHackers.SING_BREAK + 10, sukman.global_position)
	_check(not sukman.singing(), "a hard hit stops the song")
	crater.clear_fight()
	# Csikós's whip holds the MC where they stand.
	var whip_at := world._walkable(crater._room_world(room, Vector2(44, 174)))
	var csikos := crater._spawn_hacker("csikos", whip_at + Vector2(24, 0))
	world.move_player(whip_at)
	csikos._special_wait = 0.0
	var stunned: Node2D = null
	for i in 180:
		await _frames(1)
		for body in get_tree().get_nodes_in_group("party_target"):
			if KyHackers.Stun.stunned(body):
				stunned = body
		if stunned != null:
			break
	_check(stunned != null, "Csikós's whip stuns whoever it catches")
	if stunned == mc:
		var held := mc.global_position
		_press(Vector2.UP)
		await _frames(20)
		_press(Vector2.ZERO)
		_check(mc.global_position.distance_to(held) < 2.0, "a stunned MC cannot walk")
	crater.clear_fight()
	await _frames(int(60 * KyHackers.WHIP_STUN))
	# Ie's crook drags the MC to her.
	var ie := crater._spawn_hacker("ie", world._walkable(crater._room_world(room, Vector2(60, 100))))
	world.move_player(world._walkable(crater._room_world(room, Vector2(60, 160))))
	ie._special_wait = 0.0
	var start := mc.global_position
	var hooked := false
	for i in 150:
		await _frames(1)
		if mc.global_position.distance_to(ie.global_position) < 26.0 and mc.global_position.distance_to(start) > 30.0:
			hooked = true
			break
	_check(hooked, "Ie's crook drags the MC to her feet")
	crater.clear_fight()
	# Kapa's knife splits into three.
	var kapa := crater._spawn_hacker("kapa", world._walkable(crater._room_world(room, Vector2(60, 100))))
	world.move_player(world._walkable(crater._room_world(room, Vector2(60, 180))))
	kapa._special_wait = 0.0
	var most := 0
	for i in 90:
		await _frames(1)
		most = maxi(most, _hostile_projectiles())
	_check(most >= 3, "Kapa's knife glitches into three (%d at once)" % most)
	crater.clear_fight()
	# Hutsul's axe goes out and comes back.
	var axe_man := crater._spawn_hacker("hutsul", world._walkable(crater._room_world(room, Vector2(60, 100))))
	world.move_player(world._walkable(crater._room_world(room, Vector2(60, 160))))
	axe_man._special_wait = 0.0
	var saw_axe := false
	var axe_back := false
	for i in 240:
		await _frames(1)
		var axe := (axe_man as KyHackers.Hutsul)._axe
		if is_instance_valid(axe):
			saw_axe = true
		elif saw_axe:
			axe_back = true
			break
	_check(saw_axe and axe_back, "Hutsul's axe flies out and comes back to his hand")
	crater.clear_fight()
	# Valach's leap lands in its ring and hits whoever is inside.
	world.move_player(world._walkable(crater._room_world(room, Vector2(60, 190))))
	var valach := crater._spawn_hacker("valach", world._walkable(crater._room_world(room, Vector2(60, 100)))) as KyHackers.Valach
	var health := GameState.health
	valach.leap_to(mc.global_position)
	await _frames(int(60 * (KyHackers.LEAP_CROUCH + KyHackers.LEAP_AIR)) + 4)
	_check(valach.global_position.distance_to(mc.global_position) < KyHackers.LEAP_RADIUS and GameState.health < health, "Valach's leap lands in its ring and hits (%d -> %d)" % [health, GameState.health])
	crater.clear_fight()
	GameState.restore_health()
	world.move_player(world._walkable(world.marker("kyard_dorms_at")))
	await _frames(int(60 * 1.0))

func _hostile_projectiles() -> int:
	var count := 0
	for node in world.actors_root.get_children():
		if node is Projectile and not (node as Projectile).from_player:
			count += 1
	return count

# ---------- the real fights ----------

## Through `spots` onto `room` and the fight with its pair, played by the bot.
## Up from the yard, round through the linen store and the cooler; at its
## door the squad splits, and Olgra alone fights Hutsul and Csikós with the
## door guards in the hall, played by her bot (ky_dorms_night_fights).
func _dorms_hall_fight() -> void:
	GameState.restore_health()
	var dorms := crater.dorms
	for spot: String in ["kyard_dorms", "kdmr_near_stairs", "kdm_near_stairs_linen", "kdm_linen_cooler", "kdmr_cooler"]:
		world._on_spot(spot)
		await _frames(3)
		if ui.scene_playing() and not _texts().contains("mine to get out"):
			ui._end_scene(Callable())
			await _frames(3)
	_check(world.area() == "ky_dorms" and world.has_flag("storm_cooler_out") and ui.scene_playing() and _texts().contains("mine to get out"), "ky_dorms: round through the cooler; at its door the squad splits")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.controlled_actor() == world.party_olgra and crater.solo == "olgra", "ky_dorms: the player is Olgra, alone")
	_check(ui.scene_playing() and _texts().contains("Hutsul") and _texts().contains("out of the cooler") and dorms.guards_left() == KyDormsNight.GUARDS.size(), "ky_dorms: the pair and the door guards come at Olgra at once (%d)" % dorms.guards_left())
	ui._end_scene(Callable())
	await _frames(2)
	var r: Dictionary = await DormsFights.olgra_fight(get_tree(), world, ui, func() -> Array: return _night_foes([]),
		func() -> bool: return world.has_flag("storm_floor_dorms") and dorms.guards_left() == 0)
	_check(r["won"] and world.has_flag("storm_floor_dorms") and dorms.guards_left() == 0, "ky_dorms: Olgra alone beats the pair and the door guards (%s)" % [r])
	print("Olgra's hall fight: %s" % [r])
	if ui.scene_playing():
		ui._end_scene(Callable())
	await _frames(3)

## The hackers standing, this night's guards (KyDormsNight.alerted) and `extra`.
func _night_foes(extra: Array) -> Array:
	var out: Array = []
	out.append_array(KyHackers.standing(get_tree()))
	for enemy in crater.dorms.alerted + extra:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.health > 0 and not out.has(enemy):
			out.append(enemy)
	return out

## The rest of Olgra's floor, for real, as Olgra alone: the wash room's post,
## the boot room's post, the matron's keys (knocked quietly), then
## dormitories A, B and C; with the children out the player is the MC at the
## top of the near stairs. The matron's scream is tuned in ky_dorms_night_fights
## (DORMS_ONLY=scream), since screaming and the keys exclude each other.
func _dorms_night_fights() -> void:
	var dorms := crater.dorms
	for post: Array in [["kdmh_wash", "dorms_wash", "ky_dm_wash"], ["kdm_far_stairs_boots", "dorms_boots", "ky_dm_boots"]]:
		var spot := String(post[0])
		if spot == "kdm_far_stairs_boots":
			world._on_spot("kdmh_far_stairs")
			await _frames(3)
		crater.move_solo(world.marker(spot + "_at"))
		await _frames(2)
		world._on_spot(spot)
		await _frames(3)
		var guards: Array = crater.post_guards.get(String(post[1]), []).duplicate()
		_check(world.area() == String(post[2]) and guards.size() == 2 and guards.all(func(e: Enemy) -> bool: return e.process_mode != Node.PROCESS_MODE_DISABLED), "%s: the post's two guards come as soon as Olgra is in (%d)" % [post[2], guards.size()])
		var r: Dictionary = await DormsFights.olgra_fight(get_tree(), world, ui, func() -> Array: return _night_foes(guards))
		_check(r["won"] and world.has_flag("kyguard_%s_0" % post[1]) and world.has_flag("kyguard_%s_1" % post[1]), "%s: Olgra alone beats the post (%s)" % [post[2], r])
		print("Olgra at %s: %s" % [post[2], r])
		if ui.scene_playing():
			ui._end_scene(Callable())
			await _frames(2)
		var back := "kdmr_wash" if spot == "kdmh_wash" else "kdm_boots_far_stairs"
		crater.move_solo(world.marker(back + "_at"))
		world._on_spot(back)
		await _frames(3)
		if back == "kdm_boots_far_stairs":
			world._on_spot("kdmr_far_stairs")
			await _frames(3)
	_check(world.area() == "ky_dorms", "Olgra is back in the hall")
	# The matron, knocked quietly: her keys.
	crater.move_solo(world.marker("kdmh_matron_at"))
	await _frames(2)
	world._on_spot("kdmh_matron")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("two slow") and ui._scene_choices.size() == 2, "Olgra knocks on the matron's door")
	if not ui._scene_choices.is_empty():
		_check(String(ui._scene_choices[1]["label"]).contains("rush"), "one choice is to rush in")
		ui._end_scene(ui._scene_choices[0]["action"])
	else:
		ui._end_scene(Callable())
	await _frames(2)
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	_check(world.has_flag("storm_matron_keys") and not world.has_flag("storm_matron_screamed"), "in quietly, the matron gives Olgra her keys")
	crater.move_solo(world.marker("kdmr_matron_at"))
	world._on_spot("kdmr_matron")
	await _frames(2)
	for id: String in ["kdorm_a", "kdorm_b", "kdorm_c"]:
		crater.move_solo(world.marker(id + "_at"))
		world._on_spot(id)
		await _frames(2)
		if id == "kdorm_c":
			_check(ui.scene_playing() and _texts().contains("I know that walk"), "at C's lock, Bojko on the far stairs")
			ui._end_scene(Callable())
			await _frames(3)
			var him := dorms.bojko
			var r: Dictionary = await DormsFights.olgra_fight(get_tree(), world, ui, func() -> Array: return [him] if is_instance_valid(him) and not him.escaping() else [],
				func() -> bool: return is_instance_valid(him) and him.escaping())
			_check(r["won"] and is_instance_valid(him) and him.escaping(), "Olgra alone drives Bojko down to half; he escapes on the wings (%s)" % [r])
			print("Olgra against Bojko: %s" % [r])
			for i in 600:
				await _frames(1)
				if ui.scene_playing() and _texts().contains("top of the mountain"):
					ui._end_scene(Callable())
					await _frames(3)
					break
		_check(ui.scene_playing() and world.has_flag("storm_dorm_" + id.right(1)), "Olgra opens %s" % id)
		ui._end_scene(Callable())
		await _frames(2)
	_check(ui.scene_playing() and _texts().contains("We wait here, together"), "with the children out they wait with Olgra")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.has_flag(KyDormsNight.OLGRA_DONE) and world.controlled_actor() == world.player and world.area() == "ky_cl_near_stairs", "the player is the MC again, at the top of the near stairs (%s)" % world.area())

## After Štipki: no Valach and Sukman here. The player is the MC with Donat,
## Opto waits on the dormitory bridge and Olgra in the hall.
func _after_stipki() -> void:
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	_check(not crater.fighting() and KyHackers.standing(get_tree()).is_empty(), "after Štipki no fight starts")
	_check(world.controlled_actor() == world.player and crater.solo == "mc" and crater.opto_waiting(), "the player is the MC, with Donat; Opto waits")
	_check(world.area(world.party_olgra.global_position) == "ky_dorms" and not world.party.playable(world.party_olgra), "Olgra still waits in the dormitory hall")

## The MC fights the hackers standing on `room`, the night's guards
## (KyDormsNight.alerted) and `extra`: walks to the nearest, swings, climbs
## back after a fall. Returns a line of numbers for tuning.
func _mc_fight(room: String, extra: Array = []) -> String:
	var mc := world.player
	var frames := 0
	var lowest := GameState.health
	var falls := 0
	var was := room
	var defeats := 0
	var dorms := crater.dorms
	var alive := func(e) -> bool: return is_instance_valid(e) and not e.is_queued_for_deletion() and e.health > 0
	while (crater.fighting() or dorms.guards_left() > 0 or extra.any(alive)) and frames < FIGHT_LIMIT:
		frames += 1
		await get_tree().physics_frame
		if ui.scene_playing():
			break
		lowest = mini(lowest, GameState.health)
		if GameState.health <= 0 or world.area() == "city":
			defeats += 1
			break
		var here := world.area()
		if here != was and here != room:
			falls += 1
		was = here
		if frames % 1200 == 0:
			var path: Array = world.tiled_loader.get_walk_path(mc.global_position, KyHackers.standing(get_tree())[0].global_position) if not KyHackers.standing(get_tree()).is_empty() else []
			var near: Array = []
			for node in world.actors_root.get_children():
				if node is Node2D and node != mc and (node as Node2D).global_position.distance_to(mc.global_position) < 24.0:
					near.append("%s %s" % [node.name, ((node as Node2D).global_position - mc.global_position).round()])
			var hit := mc.get_last_slide_collision()
			if hit:
				var body := hit.get_collider() as Node
				for shape in body.get_children():
					if shape is CollisionShape2D and (shape as CollisionShape2D).global_position.distance_to(mc.global_position) < 40.0:
						print("  shape ", (shape as CollisionShape2D).global_position, " size ", ((shape as CollisionShape2D).shape as RectangleShape2D).size if (shape as CollisionShape2D).shape is RectangleShape2D else (shape as CollisionShape2D).shape, " tile at ", (shape as CollisionShape2D).global_position / 8.0)
			print("  near ", near, " mc at ", mc.global_position, " collides ", hit.get_collider() if hit else null, " normal ", hit.get_normal() if hit else Vector2.ZERO, " pressing ", Input.get_vector("move_left", "move_right", "move_up", "move_down"), " path ", path.slice(0, 5))
			print("  area() ", world.area(), " controlled ", world.controlled_actor(), " mc ", mc, " stunned ", KyHackers.Stun.stunned(mc), " party.controlled ", world.party.controlled, " order ", world.party.player_order, " ui ", mc._ui_is_open(), " factor ", world.movement_factor(mc.global_position, mc), " vel ", mc.velocity, " proc ", mc.process_mode, " path ", path.size(), " walkable here ", world.tiled_loader.is_walkable_position(mc.global_position), " first ", path.slice(0, 3))
		if frames % 300 == 0:
			print("  %s t=%d hackers %s mc %d in %s, donat %d in %s (%s), olgra %d in %s (%s)" % [room, frames / 60, KyHackers.standing(get_tree()).map(func(f): return "%s %d at %s" % [f.enemy_id, f.health, ((f.global_position - (world.area_rects[room] as Rect2).position) / PhoenixStorm.ROOM_SCALE).round()]), GameState.health, str(((mc.global_position - (world.area_rects[room] as Rect2).position) / PhoenixStorm.ROOM_SCALE).round()) + " " + world.area(mc.global_position), world.party_donat.health, world.area(world.party_donat.global_position), world.party_donat.order, world.party_olgra.health, world.area(world.party_olgra.global_position), world.party_olgra.order])
		if here != room:
			# Back up the near stairs after a fall.
			var up := {"ky_yard": "kyard_dorms", "ky_dorms": "kdmh_near_stairs", "ky_cl_near_stairs": "kclr_near_stairs",
				"ky_dm_near_stairs": "kdmr_near_stairs" if room == "ky_dorms" else "kdorm_up_w"}
			if up.has(here):
				var at := world.marker(String(up[here]) + "_at")
				if mc.global_position.distance_to(at) < 12.0:
					_press(Vector2.ZERO)
					world._on_spot(up[here])
				else:
					_press(_toward(mc.global_position, at))
			continue
		var target: Enemy = null
		var foes: Array = []
		foes.append_array(KyHackers.standing(get_tree()))
		for enemy in dorms.alerted + extra:
			if alive.call(enemy):
				foes.append(enemy)
		for foe: Enemy in foes:
			if foe.visible and (target == null or mc.global_position.distance_to(foe.global_position) < mc.global_position.distance_to(target.global_position)):
				target = foe
		if target == null:
			_press(Vector2.ZERO)
			continue
		if mc.global_position.distance_to(target.global_position) > 20.0:
			_press(_unstuck(mc, _toward(mc.global_position, target.global_position)))
		else:
			_press(Vector2.ZERO)
			mc._attack(target)
	_press(Vector2.ZERO)
	var line := "%.1f s, MC lowest %d of %d, falls %d, Donat %d, Olgra %d%s" % [frames / 60.0, lowest, GameState.max_health, falls, world.party_donat.health, world.party_olgra.health, ", MC DEFEATED" if defeats > 0 else ""]
	print("fight on %s: %s" % [room, line])
	return line

var _last_at := Vector2.INF
var _still := 0
var _nudge := 0
var _side := Vector2.ZERO
var _nudges := 0

## A player stuck on a wall's corner steps sideways for a moment: after 20
## frames without moving, 12 frames across the way it was going, alternately
## left and right. The paths along the crater's rim pass wall corners the 8 px
## body catches on.
func _unstuck(mc: Node2D, direction: Vector2) -> Vector2:
	_still = _still + 1 if mc.global_position.distance_to(_last_at) < 0.3 else 0
	_last_at = mc.global_position
	if _still > 20 and _nudge <= 0:
		_nudges += 1
		_side = direction.orthogonal() * (1.0 if _nudges % 2 == 0 else -1.0)
		_nudge = 12
		_still = 0
	if _nudge > 0:
		_nudge -= 1
		return (_side + direction * 0.3).normalized()
	return direction

## The direction to the next path cell. The path is planned for the feet and
## the body's box is 8x6, 3 px above them, so on a cell next to a wall the box
## touches it: the feet aim 3 px below the cell's centre, and 2 px away from
## each solid neighbour.
func _toward(from: Vector2, to: Vector2) -> Vector2:
	var step := to - from
	for point in world.tiled_loader.get_walk_path(from, to):
		if point.distance_to(from) > 10.0:
			var aim := point + Vector2(0, 3)
			for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if not world.tiled_loader.is_walkable_position(point + side * 8.0):
					aim -= side * 2.0
			step = aim - from
			break
	return step.normalized()

## The teachers' floor (KyTeachersNight), up the near stairs through `spots`, its
## fights played by the bot of ky_teachers_night_fights: Donat alone against Ie,
## Kapa and the squad at the far stairs, then the MC alone: the store's plank and
## wire (the wire calls the records room's guards), the records room's wire cut
## and the password, the drill instructor, Ječerma, and the map room with Opanak
## found early by his shimmer, out to Donat at the far stairs door.
func _teachers_floor(spots: Array) -> void:
	var floor := crater.teachers_night
	GameState.restore_health()
	for spot: String in spots:
		if ui.scene_playing():
			ui._end_scene(Callable())
			await _frames(2)
		world._on_spot(spot)
		await _frames(3)
	await _frames(2)
	_check(world.area() == "ky_classes" and ui.scene_playing() and _texts().contains("Leave those to me"), "teachers' floor: Ie, Kapa and the squad at the far stairs; Donat goes alone")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.controlled_actor() == world.party_donat and crater.fight_floor == "ky_classes", "the player is Donat, alone")
	var r: Dictionary = await TeachersFights.fight(get_tree(), world, ui, func() -> Array:
		return KyTeachersNight._standing(floor.far_hackers) + KyTeachersNight._standing(floor.squad), FIGHT_LIMIT,
		func() -> bool: return world.has_flag("storm_floor_classes"))
	print("Donat alone at the far stairs: ", r, " restarts ", floor.far_restarts)
	_check(r["won"] and world.has_flag("storm_floor_classes"), "Donat beats Ie, Kapa and the squad")
	_check(ui.scene_playing() and _texts().contains("hostage"), "the Junior Teacher begs to come along")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.controlled_actor() == world.player and world.has_flag("storm_cl_guide") and floor.guide.visible, "back in the MC's body, and the Junior Teacher comes along")
	# The store: the plank burns, and the wire rings for the records room's guards.
	GameState.restore_health()
	crater.move_solo(world.marker("kclh_store_at"))
	world._on_spot("kclh_store")
	await _frames(2)
	var plank: KyTeachersNight.Plank = floor.planks["store"]
	var before := GameState.health
	world.player.global_position = plank.rect.get_center()
	await _frames(3)
	_check(world.area() == "ky_cl_store" and plank.burns > 0 and GameState.health < before, "the loose plank in the store burns the MC (%d to %d)" % [before, GameState.health])
	var wire: KyTeachersNight.Wire = floor.wires["store"]
	_check(wire.visible and wire.is_in_group("interactable"), "the store's wire is there to see, and to cut")
	world.player.global_position = world._walkable(crater._room_world("ky_cl_store", Vector2(70, 90)))
	await _frames(2)
	for i in 40:
		_press(Vector2.UP)
		await get_tree().physics_frame
		if world.has_flag("storm_cl_wire_store"):
			break
	_press(Vector2.ZERO)
	var called: Array = crater.post_guards["classes_records"].filter(func(g: Node) -> bool: return is_instance_valid(g) and g.process_mode != Node.PROCESS_MODE_DISABLED and world.area((g as Node2D).global_position) == "ky_cl_store")
	_check(world.has_flag("storm_cl_wire_store") and not wire.visible and called.size() == 2, "crossing the wire rings the bell, and the records room's guards come into the store")
	var guards := func() -> Array:
		var out: Array = []
		for post: String in ["classes_store", "classes_records"]:
			for g in crater.post_guards[post]:
				if is_instance_valid(g) and g.health > 0:
					out.append(g)
		return out
	r = await TeachersFights.fight(get_tree(), world, ui, guards, FIGHT_LIMIT)
	print("store and records guards: ", r)
	_check(r["won"], "the MC beats the store's guards and the records room's")
	# The records room: the wire cut, the password.
	world._on_spot("kclr_store")
	await _frames(2)
	crater.move_solo(world.marker("kclh_records_at"))
	world._on_spot("kclh_records")
	await _frames(2)
	var records_wire: KyTeachersNight.Wire = floor.wires["records"]
	world.player.global_position = world._walkable(records_wire.get_interaction_position() + Vector2(0, 10))
	_check(records_wire.get_interaction_text() == "Cut the wire" and records_wire.get_interaction_position().distance_to(world.player.global_position) < 31.0, "the records room's wire can be cut where the MC stands")
	records_wire.interact(world.player)
	await _frames(2)
	_check(world.has_flag("storm_cl_wire_records") and not records_wire.visible, "the wire is cut and the bell laid down")
	world._on_spot("kcl_records")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("THE FLAME NEVER SLEEPS"), "the night password is in the records room")
	ui._end_scene(Callable())
	await _frames(2)
	# The drill instructor.
	world._on_spot("kclr_records")
	await _frames(2)
	GameState.restore_health()
	crater.move_solo(world.marker("kclh_instructors_at"))
	world._on_spot("kclh_instructors")
	await _frames(3)
	r = await TeachersFights.fight(get_tree(), world, ui, func() -> Array: return [floor.instructor] if is_instance_valid(floor.instructor) and floor.instructor.health > 0 else [], FIGHT_LIMIT)
	print("drill instructor: ", r)
	_check(r["won"] and world.has_flag("storm_cl_instructor"), "the MC beats the drill instructor")
	world._on_spot("kclr_instructors")
	await _frames(2)
	# The library: the password, Ječerma.
	GameState.restore_health()
	crater.move_solo(world.marker("kclh_library_at"))
	world._on_spot("kclh_library")
	await _frames(2)
	floor.talk_librarian()
	await _frames(2)
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("storm_cl_library") and ui.scene_playing() and _texts().contains("Ječerma"), "the librarian opens the back stacks, and the Junior Teacher is Ječerma")
	ui._end_scene(Callable())
	await _frames(2)
	r = await TeachersFights.fight(get_tree(), world, ui, func() -> Array: return [floor.jecerma] if floor.jecerma_fight() else [], FIGHT_LIMIT, func() -> bool: return world.has_flag("storm_cl_jecerma"))
	print("Ječerma: ", r)
	_check(r["won"] and world.has_flag("storm_cl_jecerma"), "the MC beats Ječerma")
	if ui.scene_playing():
		ui._end_scene(Callable())
	await _frames(2)
	# Classroom 2, the map room with Opanak's shimmer, the far stairs room.
	GameState.restore_health()
	world._on_spot("kcld_library_class2")
	await _frames(2)
	world._on_spot("kcld_class2_maps")
	await _frames(2)
	_check(world.area() == "ky_cl_maps" and floor.opanak.in_wall and not floor.opanak.visible and is_instance_valid(floor.shimmer), "the map room, and the shimmer on the back wall")
	world.player.global_position = world._walkable(floor.shimmer.global_position + Vector2(0, 16))
	world.player.facing = Vector2.UP
	world.player._attack_cooldown = 0.0
	world.player._attack()
	await _frames(2)
	_check(floor.opanak_fight() and floor.opanak.visible and not is_instance_valid(floor.shimmer), "a blow on the shimmer brings Opanak out early")
	var maps := func() -> Array:
		var out: Array = []
		if floor.opanak_fight():
			out.append(floor.opanak)
		for g in crater.post_guards["classes_maps"]:
			if is_instance_valid(g) and g.health > 0:
				out.append(g)
		return out
	r = await TeachersFights.fight(get_tree(), world, ui, maps, FIGHT_LIMIT)
	print("Opanak found early, with the map room's guards (the MC alone): ", r)
	_check(r["won"] and world.has_flag("storm_cl_opanak"), "the MC beats Opanak and the map room's guards")
	world._on_spot("kcl_maps")
	await _frames(2)
	_check(ui.scene_playing() and _texts().contains("LENOVIJA") and not _texts().contains("Shh"), "with Opanak down the map is only a map")
	ui._end_scene(Callable())
	world._on_spot("kcld_maps_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_cl_far_stairs" and world.area(world.party_donat.global_position) == "ky_classes", "the MC alone in the far stairs room")
	# Out to Donat.
	world._on_spot("kclr_far_stairs")
	await _frames(2)
	_check(world.area() == "ky_classes" and ui.scene_playing() and _texts().contains("You took your time"), "out of the far stairs door to Donat")
	ui._end_scene(Callable())
	await _frames(2)
	_check(world.has_flag("storm_cl_met") and ui.scene_playing() and _texts().contains("a ball"), "together again: Opto's crash")
	ui._end_scene(Callable())
	await _frames(3)

## Opto's part: the bot walks him down the far side and fights Štipki with the
## Ball Roll, the rings and the boat hook.
func _opto_fight() -> void:
	_check(world.has_flag("storm_opto_out"), "Opto breaks out")
	if ui.scene_playing():
		ui._end_scene(Callable())
	await _frames(2)
	var opto := world.party_opto
	_check(world.controlled_actor() == opto, "the player is Opto")
	await _opto_down_far_side(true)
	var bridge_end := crater._room_world("ky_classes", PhoenixCrater.bridge_far_end() + Vector2(14, 0))
	await _walk_opto(world._walkable(bridge_end), 60 * 20)
	_check(ui.scene_playing() and _texts().contains("Štipki"), "Opto walks to Štipki on the bridge")
	ui._end_scene(Callable())
	await _frames(2)
	var stipki := crater.stipki
	var frames := 0
	var lowest := opto.health
	var falls := 0
	var downs := 0
	var was := "ky_classes"
	var moves := {}
	var last_move := ""
	var hurt := {}
	var last_health := opto.health
	while world.has_flag("storm_opto_out") and not world.has_flag("storm_stipki") and frames < FIGHT_LIMIT:
		frames += 1
		await get_tree().physics_frame
		if ui.scene_playing():
			if _texts().contains("From the start"):
				downs += 1
			ui._end_scene(Callable())
			await _frames(2)
			opto = world.party_opto
			stipki = crater.stipki
			if not is_instance_valid(stipki):
				# His part started again from his room: back down to the bridge.
				await _opto_down_far_side(downs == 1)
				await _walk_opto(world._walkable(bridge_end), 60 * 20)
				continue
			continue
		if not is_instance_valid(stipki) or not is_instance_valid(opto):
			continue
		lowest = mini(lowest, opto.health)
		if stipki.special != last_move and stipki.special != "":
			moves[stipki.special] = int(moves.get(stipki.special, 0)) + 1
		last_move = stipki.special
		if opto.health < last_health:
			var key := "rolling" if opto.rolling() else "on foot"
			hurt[key] = int(hurt.get(key, 0)) + last_health - opto.health
		last_health = opto.health
		var here := world.area()
		if here != was and here == "ky_dorms":
			falls += 1
		was = here
		if frames % 300 == 0:
			print("  opto t=%d stipki %d opto %d" % [frames / 60, stipki.health, opto.health])
		var climb := {"ky_dorms": "kdmh_far_stairs", "ky_dm_far_stairs": "kdorm_up_e", "ky_cl_far_stairs": "kclr_far_stairs"}
		if climb.has(here):
			var at := world.marker(String(climb[here]) + "_at")
			if opto.global_position.distance_to(at) < 12.0:
				_press(Vector2.ZERO)
				world._on_spot(climb[here])
			else:
				_press(_toward(opto.global_position, at))
			continue
		var to := stipki.global_position - opto.global_position
		var distance := to.length()
		if distance < 170.0 and opto.ball_roll_ready():
			opto.ball_roll(to.normalized())
		elif distance < OptoFighter.RING_RADIUS - 6.0 and opto.ring_ready():
			opto.ring_attack()
		elif distance < OptoFighter.SMALL_RING_RADIUS - 4.0 and opto.small_ring_ready():
			opto.small_ring_attack()
		elif distance < 22.0:
			world.attack_as(opto)
		if distance > 18.0:
			_press(_toward(opto.global_position, stipki.global_position))
		else:
			_press(Vector2.ZERO)
	_press(Vector2.ZERO)
	var line := "%.1f s, Opto lowest %d of %d, falls %d, downs %d" % [frames / 60.0, lowest, OptoFighter.full_health(), falls, downs]
	print("Opto against Štipki: ", line, "; Štipki's moves ", moves, "; damage to Opto ", hurt)
	_check(world.has_flag("storm_stipki"), "Opto drives Štipki off (%s)" % line)
	if not world.has_flag("storm_stipki"):
		# The bot lost: the failure above stands, and the test knocks Štipki down
		# the way the storm test does, so the checks after his fight still run.
		var tries := 0
		while not world.has_flag("storm_stipki") and tries < 600:
			tries += 1
			if ui.scene_playing():
				ui._end_scene(Callable())
				await _frames(2)
				continue
			stipki = crater.stipki
			if not is_instance_valid(stipki):
				# Opto's part started again from his room: walk him back to the bridge.
				world._on_spot("opto_room_door")
				await _frames(2)
				world._on_spot("kghh_dining")
				await _frames(3)
				# The dining hall's soldiers get up again; knock them down, the sergeant stays in the kitchen.
				if ui.scene_playing():
					ui._end_scene(Callable())
					await _frames(2)
				for foe: Enemy in KyGreatHallNight._standing(crater.night.dining_fighters):
					foe.take_damage(99999, foe.global_position)
				crater.night._kitchen_left = 0.0
				await _frames(2)
				world._on_spot("kghd_dining_far_stairs")
				await _frames(2)
				world._on_spot("kyh_down_e")
				await _frames(2)
				world._on_spot("kclr_far_stairs")
				await _frames(2)
				world.party_opto.place(world._walkable(bridge_end))
				await _frames(3)
				continue
			stipki.take_damage(400, stipki.global_position)
			await _frames(1)
		print("Štipki knocked down by the test after the bot lost: ", world.has_flag("storm_stipki"))
	await _frames(3)

## From his room to the teachers' floor the way the great hall floor lets him
## (KyGreatHallNight): two guards hold the far stairs door, so along the crater's
## edge out of their reach to the dining hall, where the bot fights the soldiers
## at their soup (and the sergeant from the kitchen), through the barred door into
## the far stairs room and down. `checks` adds the checks of the first walk, or of
## the first walk after a new start.
func _opto_down_far_side(checks: bool) -> void:
	var night := crater.night
	if checks:
		_check(KyGreatHallNight._standing(night.door_guards).size() == 2 and not night.bell_rung and not night.dining_alarm and KyGreatHallNight._standing(night.dining_fighters).size() == KyGreatHallNight.DINING_GUARDS.size() and not night.cucha_awake(), "the door's guards stand, the dining hall's sit, Cucha sleeps")
	world._on_spot("opto_room_door")
	await _frames(2)
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	# Along the crater's edge, out of the door guards' reach (ky_hall pixels).
	for p: Vector2 in [Vector2(366, 136), Vector2(364, 174), Vector2(366, 212)]:
		await _walk_opto(world._walkable(crater._room_world("ky_hall", p)), 60 * 10)
	world._on_spot("kghh_far_stairs")
	await _frames(2)
	if checks:
		_check(world.area() == "ky_hall" and ui.scene_playing() and _texts().contains("raise every floor") and not night.bell_rung, "Opto keeps out of the far stairs door guards' reach and does not take them on")
	if ui.scene_playing():
		ui._end_scene(Callable())
		await _frames(2)
	await _walk_opto(world.marker("kghh_dining_at"), 60 * 20)
	world._on_spot("kghh_dining")
	await _frames(3)
	if checks:
		_check(world.area() == "ky_gh_dining" and ui.scene_playing() and ui._scene_choices.size() == 3 and not night.bell_rung, "in the dining hall the soldiers get up from their soup")
	if ui.scene_playing():
		ui._end_scene((ui._scene_choices[0] as Dictionary)["action"] if ui._scene_choices.size() == 3 else Callable())
		await _frames(2)
	# The fight: the bot's Ball Roll, rings and boat hook at the nearest soldier, until the sergeant is down too.
	var frames := 0
	var low := world.party_opto.health
	while frames < 60 * 90:
		frames += 1
		await get_tree().physics_frame
		if ui.scene_playing():
			_press(Vector2.ZERO)
			return
		var foes := KyGreatHallNight._standing(night.dining_fighters)
		if foes.is_empty() and night._kitchen_left <= 0.0:
			break
		var opto := world.party_opto
		low = mini(low, opto.health)
		if foes.is_empty():
			_press(Vector2.ZERO)
			continue
		var foe: Enemy = foes[0]
		for other: Enemy in foes:
			if other.global_position.distance_to(opto.global_position) < foe.global_position.distance_to(opto.global_position):
				foe = other
		var to := foe.global_position - opto.global_position
		var distance := to.length()
		if distance < 170.0 and opto.ball_roll_ready():
			opto.ball_roll(to.normalized())
		elif distance < OptoFighter.RING_RADIUS - 6.0 and opto.ring_ready():
			opto.ring_attack()
		elif distance < OptoFighter.SMALL_RING_RADIUS - 4.0 and opto.small_ring_ready():
			opto.small_ring_attack()
		elif distance < 22.0:
			world.attack_as(opto)
		_press(_toward(opto.global_position, foe.global_position) if distance > 18.0 else Vector2.ZERO)
	_press(Vector2.ZERO)
	if checks:
		_check(KyGreatHallNight._standing(night.dining_fighters).is_empty() and night.sergeant_out, "Opto beats the dining hall's soldiers and the sergeant from the kitchen (%.1f s, Opto lowest %d of %d)" % [frames / 60.0, low, OptoFighter.full_health()])
	await _walk_opto(world.marker("kghd_dining_far_stairs_at"), 60 * 10)
	world._on_spot("kghd_dining_far_stairs")
	await _frames(2)
	if checks:
		_check(world.area() == "ky_gh_far_stairs" and world.has_flag("kbolt_great_hall_3_open"), "through the dining hall's barred door into the far stairs room")
		_check(not night.cucha_awake() and not world.has_flag(KyGreatHallNight.CUCHA_FLAG), "the fight in the dining hall leaves Cucha asleep")
	await _walk_opto(world.marker("kyh_down_e_at"), 60 * 20)
	world._on_spot("kyh_down_e")
	await _frames(2)
	world._on_spot("kclr_far_stairs")
	await _frames(2)

func _walk_opto(goal: Vector2, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		if ui.scene_playing():
			_press(Vector2.ZERO)
			return true
		var body := world.controlled_actor()
		if body.global_position.distance_to(goal) < 10.0:
			_press(Vector2.ZERO)
			return true
		_press(_toward(body.global_position, goal))
	_press(Vector2.ZERO)
	print("Opto's walk stopped at ", world.controlled_actor().global_position, " goal ", goal)
	return false

## Every door of the teachers' hall leads into its room and back out, and the
## guards and teachers stand inside the areas they belong to.
func _rooms() -> void:
	for id: String in world.AREAS:
		if not id.begins_with("ky_cl_"):
			continue
		var door := "kclh_" + id.trim_prefix("ky_cl_")
		world.move_player(world.marker(door + "_at"))
		world._on_spot(door)
		await _frames(2)
		_check(world.area() == id and world.tiled_loader.is_walkable_position(world.player.global_position), "%s leads into %s" % [door, id])
		world._on_spot("kclr_" + id.trim_prefix("ky_cl_"))
		await _frames(2)
		_check(world.area() == "ky_classes", "and its door back out to the hall")
	for post: String in crater.post_guards:
		for enemy in crater.post_guards[post]:
			if is_instance_valid(enemy):
				_check(world.area(enemy.global_position) == String(crater.POSTS[post][0]), "the guard at %s stands in %s" % [post, crater.POSTS[post][0]])
	for id: String in crater.teachers:
		var row: Array = []
		for entry: Array in PhoenixCrater.TEACHERS:
			if entry[0] == id:
				row = entry
		_check(world.area(crater.teachers[id].global_position) == String(row[1]), "the %s stands in %s" % [id, row[1]])

## The great hall floor's doors lead into their rooms and back out, the rooms'
## doors to each other lead where they say, and the bolted doors open from
## their bolt side only (PhoenixCrater.AREA_BOLTS).
func _great_hall_rooms() -> void:
	# [spot, the area it should lead to, or "" when the door stays shut]
	var walk := [
		["kghh_near_stairs", "ky_gh_near_stairs"], ["kghd_near_stairs_trophies", ""],
		["kghd_near_stairs_chapel", "ky_gh_chapel"], ["kghd_chapel_kitchen", ""], ["kghr_chapel", "ky_hall"],
		["kghh_kitchen", ""], ["kghh_dining", "ky_gh_dining"], ["kghd_dining_kitchen", "ky_gh_kitchen"],
		["kghr_kitchen", ""], ["kghd_kitchen_chapel", "ky_gh_chapel"], ["kghd_chapel_kitchen", "ky_gh_kitchen"],
		["kghd_kitchen_dining", "ky_gh_dining"], ["kghd_dining_far_stairs", "ky_gh_far_stairs"],
		["kghd_far_stairs_dining", "ky_gh_dining"], ["kghr_dining", "ky_hall"],
		["kghh_far_stairs", "ky_gh_far_stairs"], ["kghr_far_stairs", "ky_hall"], ["kghh_headmaster", ""],
		["kghh_great", "ky_gh_great"], ["kghd_great_headmaster", "ky_gh_headmaster"],
		["kghd_headmaster_trophies", "ky_gh_trophies"], ["kghd_trophies_near_stairs", ""],
		["kghd_trophies_headmaster", "ky_gh_headmaster"], ["kghr_headmaster", "ky_hall"],
		["kghh_headmaster", "ky_gh_headmaster"], ["kghd_headmaster_great", "ky_gh_great"], ["kghr_great", "ky_hall"],
		["kghh_seniors", "ky_gh_seniors"], ["kghr_seniors", "ky_hall"],
		["kyh_opto", "ky_opto"], ["opto_room_door", "ky_hall"],
	]
	world.move_player(world.marker("kghh_near_stairs_at"))
	await _frames(2)
	for step: Array in walk:
		var id := String(step[0])
		var from := world.area()
		world.move_player(world.marker(id + "_at"))
		world._on_spot(id)
		await _frames(2)
		var shut := String(step[1]) == ""
		var to := from if shut else String(step[1])
		_check(world.area() == to and world.tiled_loader.is_walkable_position(world.player.global_position) and ui.scene_playing() == shut,
			"%s %s (in %s)" % [id, "stays shut" if shut else "leads into " + to, world.area()])
		if ui.scene_playing():
			ui._end_scene(Callable())
			await _frames(2)
	_check(world.has_flag("kbolt_great_hall_1_open") and world.has_flag("kbolt_great_hall_2_open") and world.has_flag("kbolt_great_hall_3_open"),
		"the three great hall doors bolted on one side stay open")
	for down: String in ["kyh_down_w", "kyh_down_e"]:
		world.move_player(world.marker(down + "_at"))
		world._on_spot(down)
		await _frames(2)
		_check(world.area() == "ky_classes" or world.area().begins_with("ky_cl_"), "%s goes down to the teachers' floor (in %s)" % [down, world.area()])
	# A fall from the great hall's gallery lands on open floor on the teachers' floor.
	for angle: float in [0.0, 1.2, 2.4, 3.6, 4.8]:
		var at := crater._room_world("ky_hall", PhoenixCrater.crater_centre("ky_hall") + Vector2(cos(angle), sin(angle)) * PhoenixCrater.crater_radii("ky_hall") * 1.08)
		var to := world._walkable(crater.below_point("ky_hall", at))
		_check(world.area(to) == "ky_classes" and world.tiled_loader.is_walkable_position(to), "a fall from the great hall at angle %.1f lands on the teachers' floor" % angle)

## The dormitory hall's doors lead into their rooms and back out, the boot room
## and the linen store open off the stairwells, and the bolted doors open from
## their bolt side only (PhoenixCrater.AREA_BOLTS).
func _dorm_rooms() -> void:
	# [spot, the area it should lead to, or "" when the door stays shut]
	var walk := [
		["kdmh_near_stairs", "ky_dm_near_stairs"], ["kdm_near_stairs_linen", "ky_dm_linen"],
		["kdm_linen_cooler", "ky_dm_cooler"], ["kdmr_cooler", ""], ["kdm_cooler_linen", "ky_dm_linen"],
		["kdm_linen_cooler", "ky_dm_cooler"], ["kdm_cooler_linen", "ky_dm_linen"],
		["kdm_linen_near_stairs", "ky_dm_near_stairs"], ["kdm_near_stairs_matron", ""], ["kdmr_near_stairs", "ky_dorms"],
		["kdmh_cooler", ""], ["kdmh_wash", "ky_dm_wash"], ["kdm_wash_matron", "ky_dm_matron"],
		["kdm_matron_near_stairs", ""], ["kdmr_matron", "ky_dorms"], ["kdmh_matron", "ky_dm_matron"],
		["kdm_matron_wash", "ky_dm_wash"], ["kdmr_wash", "ky_dorms"],
		["kdmh_far_stairs", "ky_dm_far_stairs"], ["kdm_far_stairs_boots", "ky_dm_boots"],
		["kdm_boots_far_stairs", "ky_dm_far_stairs"], ["kdmr_far_stairs", "ky_dorms"],
	]
	world.move_player(world.marker("kdmh_near_stairs_at"))
	await _frames(2)
	for step: Array in walk:
		var id := String(step[0])
		var from := world.area()
		world.move_player(world.marker(id + "_at"))
		world._on_spot(id)
		await _frames(2)
		var shut := String(step[1]) == ""
		var to := from if shut else String(step[1])
		_check(world.area() == to and world.tiled_loader.is_walkable_position(world.player.global_position) and ui.scene_playing() == shut,
			"%s %s (in %s)" % [id, "stays shut" if shut else "leads into " + to, world.area()])
		if ui.scene_playing():
			ui._end_scene(Callable())
			await _frames(2)
	_check(world.has_flag("kbolt_dorms_1_open") and world.has_flag("kbolt_dorms_2_open"), "the two doors bolted on one side stay open")
	for letter: String in ["a", "b", "c"]:
		world.move_player(world.marker("kdmr_dorm_%s_at" % letter))
		await _frames(2)
		_check(world.area() == "ky_dm_dorm_" + letter, "dormitory %s is its own room" % letter.to_upper())
		world._on_spot("kdmr_dorm_" + letter)
		await _frames(2)
		_check(world.area() == "ky_dorms", "and its door leads out to the hall")

## A load during Opto's part puts the player back in Opto, in his room.
func _load_in_opto_part() -> void:
	for flag: String in ["storm_opto", "storm_stipki"]:
		GameState.defeated_persistent_enemies.erase("phoenix_" + flag)
	GameState.remember_player_position(world.marker(PhoenixCrater.HALL_WAIT))
	_check(GameState.save_game() and game._load_saved_game(), "save and load in Opto's part")
	await _frames(8)
	world = game.world as PhoenixWorld
	crater = world.storm.crater
	_check(crater.opto_part() and world.controlled_actor() == world.party_opto and world.area() == "ky_opto", "the load puts the player in Opto, in his room")
	_check(world.area(world.player.global_position) == "ky_classes", "the MC waits on the teachers' floor")

# ---------- helpers ----------

func _texts() -> String:
	var parts: Array[String] = []
	for line: Dictionary in ui._scene_lines:
		parts.append("%s: %s" % [line.get("speaker", ""), line.get("text", "")])
	return "\n".join(parts)

func _press(direction: Vector2) -> void:
	for pair: Array in [["move_left", maxf(-direction.x, 0.0)], ["move_right", maxf(direction.x, 0.0)], ["move_up", maxf(-direction.y, 0.0)], ["move_down", maxf(direction.y, 0.0)]]:
		if float(pair[1]) > 0.01:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Phoenix crater smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
