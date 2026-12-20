extends Node

## A quick pass over the summit on the top of the volcano (KySummit), with no
## fighting by a bot: the areas, the links and the walk masks of each stage,
## then the climb from the Phoenix Chapel, with health values set by the test
## to move the fight from the arrival through the KUD, the duel, stage 2,
## stage 3 and the Brine Cutter, to the ending and "summit_done". A load
## between steps restarts the summit from the foot of the Oath Stair. Run
## headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")
const STORM_FLAGS := ["storm_planned", "storm_dusk", "storm_in_adit", "storm_tube_done", "storm_yard_won",
	"storm_cooler_boy", "storm_cooler_out", "storm_split", "storm_dorms_barricade", "storm_floor_dorms", "storm_matron_keys",
	"storm_floor_classes", "storm_cl_valach", "storm_stipki", "storm_opto", "storm_opto_out",
	"storm_dorm_a", "storm_dorm_b", "storm_dorm_c", "storm_done"]

var game: Node
var world: PhoenixWorld
var summit: KySummit
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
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
	Confrontation.set_story_flags()
	for flag: String in [OptoFighter.TRAINED_FLAG, GameState.PHOENIX_TRAINING_REWARD_FLAG, "skrapa_arrived", "skrapa_flown"]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	for flag: String in ["jailed", "cell_open", "shack_inside", "donat_at_shack", "mc_out"] + STORM_FLAGS:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	for i in KyDormsNight.GUARDS.size():
		GameState.defeated_persistent_enemies.append("phoenix_storm_dorms_guard_%d_down" % i)
	for flag: String in [KyDormsNight.BOJKO_MET, KyDormsNight.BOJKO_FLED, KyDormsNight.OLGRA_DONE]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("phoenix")
	await _frames(6)
	world = game.world as PhoenixWorld
	await _end_scenes()
	summit = world.storm.summit
	_check(summit != null and not summit.data.is_empty(), "the summit controller is there with its data")
	_map()
	_reach()
	_masks()
	await _climb()
	await _kud()
	await _reload_restarts()
	await _duel()
	await _finish_fight()
	_finish()

func _map() -> void:
	for area: String in ["ky_summit", "ky_summit_robing"]:
		_check(world.area_rects.has(area) and PhoenixWorld.AREAS.has(area), "the area %s is on the map and named" % area)
	for id: String in ["kghr_oath_stair", "ks_stair", "ksh_robing", "ksr_robing", "ksr_up", "ks_hatch", "ks_ladder_top", "ks_ladder_low"]:
		var to := String(PhoenixWorld.LINKS.get(id, ""))
		_check(world.markers.has(id) and world.markers.has(to) and world.tiled_loader.is_walkable_position(world._walkable(world.marker(to))), "the link %s goes to %s" % [id, to])
	_check(world.area(world.marker("kghr_oath_stair")) == "ky_gh_chapel", "the Oath Stair is in the Phoenix Chapel")
	for id: String in ["ks_party_0", "ks_olgra", "ks_malko", "ks_bojko", "ks_stipki", "ks_wait_0", "ks_wait_1", "ks_crown_mc", "ks_crown_gregorio", "ks_ring_north", "ks_kids_knoll", "ks_ramp", "ksr_kids"]:
		_check(world.tiled_loader.is_walkable_position(world.marker(id)), "%s stands on open ground" % id)

## A body 16 px wide (2 by 2 cells) walks from ks_party_0 to every KUD
## fighter's place and the places they step aside to, Gregorio's place on the
## ring and the MC's place below the Crown, and a band 3 cells (24 px) wide
## reaches each of them too (the steps between the tiers, the ring by Bell
## Knoll, the way up to the Crown).
func _reach() -> void:
	var targets: Array[String] = ["ks_malko", "ks_bojko", "ks_stipki", "ks_ring_north", "ks_crown_mc"]
	for id: String in KySummit.ASIDE.values():
		if not targets.has(id):
			targets.append(id)
	for size: int in [2, 3]:
		var covered := _block_flood(world.marker("ks_party_0"), size)
		for id: String in targets:
			var at := world.marker(id)
			var cell := Vector2i(floori(at.x / 8.0), floori(at.y / 8.0))
			var near := covered.has(cell)
			if size == 3:
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					near = near or covered.has(cell + d)
			_check(near, "a body %d px wide walks from ks_party_0 to %s" % [size * 8, id])

## The cells covered by `size` by `size` blocks of open cells on the terrace
## that join, block to block, the block at `from`.
func _block_flood(from: Vector2, size: int) -> Dictionary:
	var tiles := world.tiled_loader
	var rect := world.area_rects["ky_summit"] as Rect2
	var open := func(c: Vector2i) -> bool:
		var at := Vector2(c.x * 8 + 4, c.y * 8 + 4)
		return rect.has_point(at) and tiles.is_walkable_position(at)
	var fits := func(c: Vector2i) -> bool:
		for a in size:
			for b in size:
				if not open.call(c + Vector2i(a, b)):
					return false
		return true
	var home := Vector2i(floori(from.x / 8.0), floori(from.y / 8.0))
	var start := Vector2i(-1, -1)
	for a in size:
		for b in size:
			if start.x < 0 and fits.call(home - Vector2i(a, b)):
				start = home - Vector2i(a, b)
	var covered := {}
	if start.x < 0:
		return covered
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for a in size:
			for b in size:
				covered[c + Vector2i(a, b)] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if not seen.has(n) and fits.call(n):
				seen[n] = true
				queue.append(n)
	return covered

func _masks() -> void:
	var tiles := world.tiled_loader
	var shut2: Array = summit.data["shut"]["2"]
	var shut3: Array = summit.data["shut"]["3"]
	var cell2 := _cell_point(shut2[shut2.size() / 2])
	var cell3 := Vector2.ZERO
	for cell: Array in shut3:
		var at := _cell_point(cell)
		if not shut2.has(cell):
			cell3 = at
			break
	var gap := _cell_point(summit.data["mast_gap"][0])
	_check(tiles.is_walkable_position(cell2) and tiles.is_walkable_position(cell3), "stage 1: the ring and the tiers are open")
	_check(not tiles.is_walkable_position(gap), "the mast's gap over the Saddle is shut while the mast stands")
	var olgra_spot := world.marker("ks_olgra")
	summit._set_stage(2)
	_check(tiles.is_walkable_position(olgra_spot) and not summit.lava_at(olgra_spot), "stage 2: Olgra's spot on the rim walk is out of the lava")
	_check(not tiles.is_walkable_position(cell2) and tiles.is_walkable_position(cell3) and summit._overlays[2].visible, "stage 2: the ring is lava, the upper tiers are open")
	summit._set_stage(3)
	_check(tiles.is_walkable_position(olgra_spot) and not summit.lava_at(olgra_spot), "stage 3: Olgra's spot on the rim walk is out of the lava")
	for id: String in KySummit.ASIDE.values() + ["ks_wait_0", "ks_wait_1", "ks_stair_at"]:
		_check(tiles.is_walkable_position(world.marker(id)) and not summit.lava_at(world.marker(id)), "stage 3: %s is out of the lava" % id)
	_check(not tiles.is_walkable_position(cell2) and not tiles.is_walkable_position(cell3) and summit._overlays[3].visible and not summit._overlays[2].visible, "stage 3: the lava is up to the Notch's sill")
	_check(tiles.is_walkable_position(world.marker("ks_crown_mc")) and tiles.is_walkable_position(world.marker("ks_kids_knoll")), "stage 3: the Crown and the knoll's top are open")
	summit.cut_mast()
	var mast_ok := true
	for cell: Array in summit.data["mast"]:
		mast_ok = mast_ok and tiles.is_walkable_position(_cell_point(cell))
	_check(mast_ok and tiles.is_walkable_position(gap), "after the cut the fallen mast's cells are open over the lava")
	summit._clear()
	_check(summit.stage == 1 and not summit.mast_cut and tiles.is_walkable_position(cell2) and not tiles.is_walkable_position(gap), "clearing puts stage 1 and the standing mast back")

## The full squad fights Gregorio's first stage: all companions are playable,
## on the attack order, and their AI picks Gregorio.
func _party_fights(gregorio: GregorioSummitFighter) -> void:
	var party := world.party
	var donat := world.party_donat
	var opto := world.party_opto
	var olgra := world.party_olgra
	for companion: RaidSoldier in [donat, opto, olgra]:
		_check(companion.fights and party.playable(companion) and companion.order == "attack", "%s fights Gregorio (order %s, playable %s)" % [companion.soldier_name, companion.order, party.playable(companion)])
	_check(gregorio.is_in_group(GameWorld.PARTY_FOE) and world.nearest_foe(donat.global_position, INF) == gregorio, "Gregorio is the party's foe (GameWorld.nearest_foe)")
	var other := world.nearest_hostile(donat.global_position, INF)
	_check(other == null or world.area(other.global_position) != "ky_summit", "no Enemy is left to fight on the terrace (nearest_hostile: %s in %s)" % [other.name if other != null else "none", world.area(other.global_position) if other != null else "-"])
	donat.place(world._walkable(gregorio.global_position + Vector2(-20, 4)))
	opto.place(world._walkable(gregorio.global_position + Vector2(20, 4)))
	_check(donat._choose_target(donat._reach()) == gregorio and opto._choose_target(opto._reach()) == gregorio and olgra._choose_target(olgra._reach()) == gregorio, "the full squad's AI chooses Gregorio as its target")
	var landed := false
	for i in 12:
		var before := gregorio.health
		var guarded := gregorio.guarded_hits
		donat.place(world._walkable(gregorio.global_position + Vector2(-14, 0)))
		donat.facing = Vector2.RIGHT
		donat._slash(10)
		if gregorio.health < before or gregorio.guarded_hits > guarded:
			landed = true
			break
		await _frames(20)
	_check(landed, "Donat's slash lands on Gregorio")
	var opto_index := party.companions.find(opto) + 1
	var donat_index := party.companions.find(donat) + 1
	_check(party.select(donat_index) and world.controlled_actor() == donat, "1 to 3: the player can switch into Donat")
	await _frames(3)
	_check(party.player_order == "attack", "the MC's own body attacks while the player is in Donat (%s)" % party.player_order)
	_check(party.select(opto_index) and world.controlled_actor() == opto, "and into Opto")
	await _frames(3)
	_check(donat.order == "attack", "Donat, left by the player, keeps attacking (%s)" % donat.order)
	_check(party.select(0) and world.controlled_actor() == world.player, "and back into the MC")
	await _frames(3)
	_check(opto.order == "attack", "Opto, left by the player, keeps attacking (%s)" % opto.order)

## A hit that would push Olgra towards the throat, the lava or off the rim
## walk: the seal keeps her on her spot, she does not fall and is still held.
func _push_olgra(when: String) -> void:
	var olgra := world.party_olgra
	var spot := olgra.global_position
	var throat := Vector2(summit.data["throat"]["c"][0], summit.data["throat"]["c"][1])
	for from: Vector2 in [spot - (throat - spot).normalized() * 20.0, spot + Vector2(0, -20), spot + Vector2(-20, 0)]:
		olgra.set_meta(GameState.HIT_FROM_META, from)
		await _frames(3)
	_check(olgra.global_position.distance_to(spot) < 1.0 and OathSeal.holds(olgra) and world.area(olgra.global_position) == "ky_summit" and olgra.visible,
		"%s: pushes do not move Olgra off her spot while the seal holds her" % when)
	_check(olgra.global_position.distance_to(world.marker("ks_olgra")) < 20.0 and not summit.lava_at(olgra.global_position), "%s: Olgra is held on the rim walk, out of the lava" % when)
	olgra.remove_meta(GameState.HIT_FROM_META)

func _cell_point(cell: Array) -> Vector2:
	return Vector2(int(cell[0]) * 8 + 4, int(cell[1]) * 8 + 4)

func _climb() -> void:
	world.move_player(world.marker("kghr_oath_stair_at"))
	await _frames(2)
	world._on_spot("kghr_oath_stair")
	await _frames(2)
	_check(world.has_flag("summit_stair") and _saved("phoenix_summit_stair"), "the climb sets 'summit_stair' and saves at the foot")
	_check(summit.step == "arrival" and world.area(world.player.global_position) == "ky_summit", "the party is on the Oath Terrace for the arrival")
	await _until(func() -> bool: return summit.step != "arrival" and not summit._scene_on)
	_check(summit.step == "kud", "the arrival ends and the 3 vs 3 starts (%s)" % summit.step)
	_check(OathSeal.holds(world.party_olgra) and not world.party_olgra.is_in_group("party_target"), "the Oath Seal holds Olgra, out of the fight")
	await _push_olgra("the 3 vs 3")
	_check(summit.kud.size() == 3 and not summit.gregorio.is_in_group("damageable"), "Malko, Bojko and Štipki fight; Gregorio watches and cannot be hit")
	var ids := []
	for id: String in summit.kud:
		ids.append((summit.kud[id] as KudFighter).enemy_id)
	_check(ids == ["kud_malko", "kud_bojko", "storm_stipki"], "the KUD are %s" % str(ids))

func _kud() -> void:
	_check(not world.party_opto.return_point.is_finite(), "on the summit a downed companion is not carried back and revived")
	var left := {}
	for id: String in ["malko", "bojko", "stipki"]:
		var fighter := summit.kud[id] as KudFighter
		if id == "stipki":
			# The KUD leave the party wounded; Gregorio's opening restores all four.
			GameState.health = int(GameState.max_health * 0.6)
			world.party_donat.health = int(world.party_donat.max_health * 0.5)
			world.party_opto.health = int(world.party_opto.max_health * 0.4)
			world.party_olgra.health = int(world.party_olgra.max_health * 0.3)
			left = {"mc": GameState.health, "donat": world.party_donat.health, "opto": world.party_opto.health, "olgra": world.party_olgra.health}
		fighter.health = fighter.floor_health()
		await _until(func() -> bool: return summit.surrendered.has(id) and not ui.scene_playing() and not summit._scene_on, 30.0, id != "stipki")
		_check(summit.surrendered.has(id) and not fighter.is_in_group("damageable"), "%s gives up and takes no more blows" % id)
		if id != "stipki":
			_check(summit.step == "kud", "the 3 vs 3 goes on after %s" % id)
	var now := {"mc": GameState.health, "donat": world.party_donat.health, "opto": world.party_opto.health, "olgra": world.party_olgra.health}
	var restored: bool = now["mc"] == GameState.max_health
	for companion: RaidSoldier in [world.party_donat, world.party_opto, world.party_olgra]:
		restored = restored and companion.health == companion.max_health and not companion.down
	_check(summit.step == "duel" and restored and not OathSeal.holds(world.party_olgra), "after the KUD, Gregorio releases Olgra and restores the full squad (%s, was %s)" % [str(now), str(left)])

func _reload_restarts() -> void:
	_check(world.has_flag("summit_kud") and summit.step == "duel", "after the last KUD Admin the duel begins")
	_check(game._load_saved_game(), "a load during the duel (as after a defeat)")
	await _frames(8)
	world = game.world as PhoenixWorld
	summit = world.storm.summit
	await _until(func() -> bool: return summit.step == "duel" and not summit._scene_on)
	_check(summit.surrendered.size() == 3 and _saved("phoenix_summit_kud"), "reloading keeps all three KUD beaten")
	_check(is_instance_valid(summit.gregorio) and summit.stage == 1 and summit.gregorio.health == summit.gregorio.max_health, "Gregorio restarts at full health in stage one")

func _duel() -> void:
	var gregorio := summit.gregorio
	_check(summit.step == "duel" and gregorio.is_in_group("damageable") and gregorio.foe == world.player, "Gregorio fights the MC")
	await _party_fights(gregorio)
	gregorio.health = int(gregorio.max_health * 0.45)
	await _until(func() -> bool: return summit.stage == 2 and not summit._scene_on)
	_check(summit.stage == 2 and gregorio.stage == 2 and summit._overlays[2].visible, "below half his health: stage 2")
	_check(world.party_olgra.order == "hold" and not world.party_olgra.fights and world.party_olgra.global_position.distance_to(world.marker("ks_kids_knoll")) < 64.0, "at stage 2 Olgra guards the children on the knoll")
	_check(summit._kids[0].global_position.distance_to(world.marker("ks_kids_knoll")) < 60.0, "the children are on the knoll's top")
	gregorio.health = int(gregorio.max_health * 0.2)
	await _until(func() -> bool: return summit.stage == 3 and not summit._scene_on)
	_check(summit.stage == 3 and gregorio.stage == 3 and summit._overlays[3].visible, "at a quarter: the low point and stage 3")
	_check(world.player.global_position.distance_to(world.marker("ks_crown_mc")) < 24.0, "the MC is on the Crown")
	for companion: RaidSoldier in [world.party_donat, world.party_opto]:
		_check(companion.visible and companion.global_position.distance_to(world.marker("ks_crown_mc")) < 48.0 and companion.order == "attack" and companion.fights,
			"after the low point %s is back on the Crown, fighting" % companion.soldier_name)
	gregorio.banishing_landed.emit(world.player)
	await _until(func() -> bool: return summit._brine_done and not summit._scene_on)
	_check(summit._brine_done and gregorio.weapon_out == "brine_cutter" and gregorio.stage == 3, "the Banishing sword fails; he fights stage 3 with the Brine Cutter (%s, stage %d)" % [gregorio.weapon_out, gregorio.stage])
	_check(not gregorio.waiting_for_scene and gregorio.foe == world.player, "after the Brine Cutter scene he fights the MC again")

func _finish_fight() -> void:
	var gregorio := summit.gregorio
	gregorio.health = 1
	gregorio._fall()
	await _until(func() -> bool: return summit.step == "done", 60.0)
	_check(world.has_flag("summit_won") and world.has_flag("summit_done") and _saved("phoenix_summit_done"), "the ending plays, 'summit_done' is set and saved")
	_check(summit.mast_cut and not OathSeal.holds(world.party_olgra), "the mast is cut and the seal is broken")
	_check(is_instance_valid(gregorio) and absf(gregorio.rotation) > 1.0, "Malko has killed Gregorio: he lies on his side")
	await _end_scenes()
	_check(world.player.visible and world.area(world.player.global_position) == "great_hall" and world.has_flag("council_morning") and _saved("phoenix_council_morning"),
		"after the ending the party wakes in the great hall (PhoenixCouncil), and that is saved")
	_check(game._load_saved_game(), "a load after the ending")
	await _frames(8)
	world = game.world as PhoenixWorld
	summit = world.storm.summit
	await _end_scenes()
	_check(summit.step == "done" and summit.stage == 3 and summit.mast_cut and not ui.scene_playing(), "the load keeps the terrace as the ending left it")
	_check(world.area(world.player.global_position) == "great_hall", "the load puts the party in the great hall")

func _saved(key: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	return parsed is Dictionary and str(parsed).contains(key)

## Ends every scene that plays and steps the frames until `done` is true, for
## at most `seconds` of game time.
func _until(done: Callable, seconds: float = 30.0, keep_up: bool = true) -> void:
	for i in int(seconds * 60.0 / 4.0):
		if done.call():
			return
		if not keep_up:
			if ui.scene_playing():
				ui._end_scene(Callable())
			await _frames(4)
			continue
		# Nobody plays the party here: keep them standing so no defeat reloads the save.
		GameState.health = GameState.max_health
		for companion in world.party.companions if world.party != null else []:
			if is_instance_valid(companion) and not companion.down:
				companion.health = companion.max_health
		if ui.scene_playing():
			ui._end_scene(Callable())
		await _frames(4)

func _end_scenes() -> void:
	for i in 8:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("ky_summit_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
