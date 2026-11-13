class_name LastaTraining
extends Node

## The drills on the Lasta's top deck on the flight from Bavarin to Smokva
## (SmokvaWorld runs the scenes around them; see SmokvaWorld.in_flight). The
## party goes up the ladder from the control room for them.
##
## Donat teaches Glitching (GameData.GLITCH):
## - "evade": Donat walks up and slashes at the player with a red warning
##   first (SlashArc). Evading through the blade (C, Player.glitch_evade)
##   counts; standing in it unglitched costs a little health; stepping out of
##   it does not count. EVADES_NEEDED evades finish it.
## - "combo": a combo (X, Player.glitch_combo) whose every strike lands on the
##   training dummy counts. COMBOS_NEEDED finish it. Swords and bows both work.
## Davor runs his own drills, which give his boost at the end
## (GameState.complete_davor_drills):
## - "footwork": rings light up one after another at deck_ring_0..4; reach
##   each before its time runs out (more time for a farther ring), or the
##   course starts again.
## - "timing": the dummy glows gold for OPEN_SECONDS now and then. A hit while
##   it glows counts; a hit before costs one. TIMING_NEEDED finish it.
##
## On the flight from Skamp, once Davor's drills with Opto are done, Donat
## teaches the MC Repeat (Glitching II, Player.glitch_repeat):
## - "repeat": strike the dummy, press Z, and step away; the copy's blow on
##   the dummy counts if the MC is at least REPEAT_STEP_AWAY from the copy
##   when it lands. REPEATS_NEEDED finish it. Z works during the drill before
##   the move is learned (Player.glitch_practice).
##
## On the flight from Skamp Davor trains Opto (OPTO_DRILLS), with the player
## in Opto's body; these drills only run while the player is in it:
## - "moving_shield": Opto walks Veki from one ring to the other across the
##   deck while Donat fires small bolts at her (DrillBolt, harmless to anyone
##   else). A bolt that reaches her starts the walk again. Opto's shield
##   (Shift) moves with him and stops the bolts.
## - "two_rings": straw dummies pop up round Opto, one close by or three
##   further out. One takes the Small Ring (Space), three the Large Ring (X);
##   the other ring does not count. RINGS_NEEDED right rings finish it.
## - "golden_armor": Davor walks up and slashes at Opto with a red warning
##   first, as Donat does in the Evade drill. Golden Armor (C) switched on
##   during the warning counts; on long before, or not at all, does not, and
##   the blow costs a little health. ARMOR_NEEDED finish it. After the first
##   good one Davor says, once, that Opto's father did the same.
## Another teacher's drills for this flight go in SmokvaWorld.SKAMP_FLIGHT_DRILLS,
## with a step function here.
##
## Apart from the Opto drills, a drill only runs while the player is in their
## own body. Nothing in a drill is saved halfway, so a load starts it again
## from the teacher.

signal drill_finished(drill: String)

const EVADES_NEEDED := 3
const COMBOS_NEEDED := 2
const TIMING_NEEDED := 4
const SLASH_REACH := 34.0
const SLASH_WARN_SECONDS := 0.6
const SLASH_REST_SECONDS := 1.0
const SLASH_DAMAGE := 4
## Donat stops this far from the player before he slashes.
const SLASH_STAND := 22.0
const RING_RADIUS := 12.0
## Seconds per pixel to the next ring, plus a fixed allowance.
const RING_SECONDS_PER_PIXEL := 1.0 / 72.0
const RING_SECONDS_EXTRA := 1.2
const OPEN_SECONDS := 0.45
## An arrow takes a moment to arrive, so a bow gets this much longer.
const OPEN_ARROW_EXTRA := 0.35
const GUARD_SECONDS := Vector2(1.0, 2.2)
## The drills done in Opto's body.
const OPTO_DRILLS := ["moving_shield", "two_rings", "golden_armor"]
## The two ends of Veki's walk across the deck, and where Donat fires from.
const WALK_FROM := Vector2(296, 2296)
const WALK_TO := Vector2(536, 2296)
const BOLT_FROM := Vector2(416, 2376)
const BOLT_SECONDS := 0.7
const BOLT_SPEED := 120.0
## A bolt this close to Veki's middle hits her.
const BOLT_HIT_DISTANCE := 7.0
## Veki keeps this offset from Opto and walks a little faster than him to keep it.
const VEKI_OFFSET := Vector2(-12, 4)
const VEKI_SPEED := 80.0
const RINGS_NEEDED := 4
const ONE_DUMMY_DISTANCE := 20.0
const THREE_DUMMY_DISTANCE := 44.0
const ARMOR_NEEDED := 3
const ARMOR_WARN_SECONDS := 0.8
const ARMOR_REST_SECONDS := 1.2
const ARMOR_DAMAGE := 4
const ARMOR_REACH := 34.0
const ARMOR_STAND := 22.0
const FATHER_FLAG := "skamp_flight_father_said"
const REPEATS_NEEDED := 3
const REPEAT_STEP_AWAY := 16.0

var world: SmokvaWorld
var dummy: TrainingDummy
var drill := ""
var count := 0
var _phase := ""
var _time := 0.0
var _arc: SlashArc
var _slash_dir := Vector2.RIGHT
var _combo_window := -1.0
var _combo_hits := 0
var _ring_index := 0
var _ring: Line2D
var _open_hit := false
var _was_comboing := false
## Opto's drills: Veki's walk, the bolts in flight, the dummies of the current
## wave ("one" or "three") and when the Golden Armor went on.
var _walking := false
var _bolt_time := 0.0
var _bolts: Array[DrillBolt] = []
var _end_rings: Array[Line2D] = []
var _wave := ""
var _wave_dummies: Array[TrainingDummy] = []
var _wave_wait := 0.0
var _armor_on_at := -1.0
var _clock := 0.0
var _veki_last := Vector2.INF
## Bolts Donat has fired since the walk last started.
var bolts_fired := 0

func _init(owner_world: SmokvaWorld = null) -> void:
	name = "LastaTraining"
	world = owner_world

## Puts the dummy up at `at`; it stays for the whole flight.
func place_dummy(at: Vector2) -> void:
	if dummy == null:
		dummy = TrainingDummy.new()
		dummy.name = "TrainingDummy"
		world.actors_root.add_child(dummy)
		dummy.hit.connect(_on_dummy_hit)
	dummy.global_position = at
	dummy.z_index = 100 + int(at.y)

func remove_dummy() -> void:
	if dummy != null:
		dummy.queue_free()
	dummy = null

func running() -> bool:
	return not drill.is_empty()

func start(id: String) -> void:
	stop()
	drill = id
	count = 0
	_time = 0.0
	if world.party != null:
		world.party.select(world.party.companions.find(world.party_opto) + 1 if id in OPTO_DRILLS else 0)
	_was_comboing = false
	if is_instance_valid(world.party_opto):
		world.party_opto.practising = id in OPTO_DRILLS
	match id:
		"evade":
			_phase = "approach"
		"combo":
			_combo_window = -1.0
			_send_to_watch_spots()
		"footwork":
			_ring_index = 0
			_light_ring()
			_send_to_watch_spots()
		"timing":
			_phase = "guard"
			_time = randf_range(GUARD_SECONDS.x, GUARD_SECONDS.y)
			if world.party_davor != null:
				world.party_davor.hold_at(world.tiled_loader.nearest_walkable_position(dummy.global_position + Vector2(-34, 6)), "drill")
		"moving_shield":
			_start_walk()
		"two_rings":
			_send_to_watch_spots()
			# Mid-deck, so the dummies have room round him.
			world.party_opto.global_position = world.tiled_loader.nearest_walkable_position(WALK_FROM.lerp(WALK_TO, 0.5))
			_wave = ""
			_wave_wait = 0.4
		"repeat":
			_send_to_watch_spots()
			world.player.glitch_practice = "repeat"
			if not world.player.repeat_struck.is_connected(_on_repeat_struck):
				world.player.repeat_struck.connect(_on_repeat_struck)
		"golden_armor":
			_phase = "approach"
			if world.party_donat != null:
				world.party_donat.hold_at(world.tiled_loader.nearest_walkable_position(world.marker("deck_donat")), "drill")
	world._refresh_status()

## Combo and Footwork need nobody near the dummy or the rings, so Donat and Davor
## stand at their own spots by the rail and watch.
func _send_to_watch_spots() -> void:
	for pair: Array in [[world.party_donat, "deck_donat"], [world.party_davor, "deck_davor"]]:
		if pair[0] != null and is_instance_valid(pair[0]):
			pair[0].hold_at(world.tiled_loader.nearest_walkable_position(world.marker(pair[1])), "drill")

func stop() -> void:
	var was := drill
	drill = ""
	_phase = ""
	_walking = false
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.queue_free()
	_bolts.clear()
	for line in _end_rings:
		if is_instance_valid(line):
			line.queue_free()
	_end_rings.clear()
	_clear_wave()
	if was == "moving_shield":
		world._sync_veki()
	if was == "repeat" and world.player != null:
		world.player.glitch_practice = ""
	if was in OPTO_DRILLS and is_instance_valid(world.party_opto):
		world.party_opto.end_shield()
		world.party_opto.end_golden_armor()
		world.party_opto.practising = false
	if is_instance_valid(_arc):
		_arc.queue_free()
	_arc = null
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null
	if dummy != null:
		dummy.set_open(false)

## What the HUD says about the drill under way.
func status_text() -> String:
	match drill:
		"evade": return "Donat's drill: press C to glitch through his slash (%d/%d)." % [count, EVADES_NEEDED]
		"combo": return "Donat's drill: press X next to the dummy and land the whole combo (%d/%d)." % [count, COMBOS_NEEDED]
		"footwork": return "Davor's drill: run to the lit ring before it goes out (%d/5)." % _ring_index
		"timing": return "Davor's drill: strike the dummy only while it glows gold (%d/%d)." % [count, TIMING_NEEDED]
		"moving_shield": return "Davor's drill: raise the shield (Shift) and walk Veki to the far ring. Donat's bolts must not touch her."
		"two_rings": return "Davor's drill: one dummy takes the Small Ring (Space), three the Large Ring (X) (%d/%d)." % [count, RINGS_NEEDED]
		"golden_armor": return "Davor's drill: press C for Golden Armor as his red arc shows (%d/%d)." % [count, ARMOR_NEEDED]
		"repeat": return "Donat's drill: hit the dummy, press Z, step away, and let the copy's blow land (%d/%d)." % [count, REPEATS_NEEDED]
	return ""

func _physics_process(delta: float) -> void:
	if drill.is_empty() or world == null or world.player == null:
		return
	if world.player.ui_is_open() or world.get_tree().paused:
		return
	if drill in OPTO_DRILLS and (not is_instance_valid(world.party_opto) or world.controlled_actor() != world.party_opto):
		return
	_clock += delta
	match drill:
		"evade": _step_evade(delta)
		"combo": _step_combo(delta)
		"footwork": _step_footwork(delta)
		"timing": _step_timing(delta)
		"moving_shield": _step_moving_shield(delta)
		"two_rings": _step_two_rings(delta)
		"golden_armor": _step_golden_armor(delta)

# ---------- Donat: Evade ----------

func _step_evade(delta: float) -> void:
	var donat := world.party_donat
	var player := world.player
	if donat == null:
		return
	_time += delta
	match _phase:
		"approach":
			var away := donat.global_position - player.global_position
			var stand := player.global_position + (away.normalized() if away.length() > 1.0 else Vector2.RIGHT) * SLASH_STAND
			donat.hold_at(world.tiled_loader.nearest_walkable_position(stand), "drill")
			if donat.global_position.distance_to(player.global_position) <= SLASH_STAND + 10.0 or _time > 2.5:
				_slash_dir = (player.global_position - donat.global_position).normalized()
				donat.facing = _slash_dir
				donat.hold_at(donat.global_position, "drill")
				_arc = SlashArc.warn(world.actors_root, donat.global_position, _slash_dir, SLASH_REACH)
				_phase = "warn"
				_time = 0.0
		"warn":
			if _time >= SLASH_WARN_SECONDS:
				if is_instance_valid(_arc):
					_arc.queue_free()
				SlashArc.swing(world.actors_root, donat.global_position, _slash_dir, SLASH_REACH, randf() < 0.5)
				_judge_slash(donat)
				_phase = "rest"
				_time = 0.0
		"rest":
			if _time >= SLASH_REST_SECONDS:
				_phase = "approach"
				_time = 0.0

func _judge_slash(donat: DonatFighter) -> void:
	var player := world.player
	if not SlashArc.hits(donat.global_position, _slash_dir, SLASH_REACH, player.global_position):
		world._bark(donat, "Don't run from it. Glitch through it.")
		return
	if player.is_phasing():
		count += 1
		world._bark(donat, ["Not bad.", "Again.", "Fine. You get it."][mini(count - 1, 2)])
		world._refresh_status()
		if count >= EVADES_NEEDED:
			_finish()
		return
	player.take_damage(SLASH_DAMAGE, Vector2.ZERO)
	world._bark(donat, "Too slow. C, when the blade comes.")

# ---------- Donat: Combo ----------

## A combo counts from the moment it starts (Player.is_comboing turns true)
## until its last strike, or its last arrow, has had time to land.
## The first sword strike lands in the same frame the combo starts, before
## _physics_process runs, so the dummy's hit checks this too.
func _check_combo_start() -> void:
	var comboing := world.player.is_comboing()
	if comboing and not _was_comboing:
		_combo_hits = 0
		var steps := int(GameData.GLITCH["combo_hits"])
		_combo_window = float(GameData.GLITCH["combo_step_seconds"]) * steps + (0.6 if bool(GameState.weapon_definition().get("ranged", false)) else 0.25)
	_was_comboing = comboing

func _step_combo(delta: float) -> void:
	_check_combo_start()
	if _combo_window < 0.0:
		return
	_combo_window -= delta
	if _combo_window >= 0.0:
		return
	var needed := int(GameData.GLITCH["combo_hits"])
	var donat := world.party_donat
	if _combo_hits >= needed:
		count += 1
		world._bark(donat, "That's a combo." if count < COMBOS_NEEDED else "Good. Now you hit like half a hacker.")
		world._refresh_status()
		if count >= COMBOS_NEEDED:
			_finish()
	else:
		world._bark(donat, "%d of %d landed. All of them, or it doesn't count." % [_combo_hits, needed])

# ---------- Davor: footwork ----------

func _light_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	var at := world.marker("deck_ring_%d" % _ring_index)
	_ring = Line2D.new()
	_ring.width = 2.0
	_ring.default_color = Color(1.0, 0.85, 0.35, 0.9)
	var points := PackedVector2Array()
	for i in 21:
		var angle := TAU * i / 20.0
		points.append(Vector2(cos(angle) * RING_RADIUS, sin(angle) * RING_RADIUS * 0.6))
	_ring.points = points
	_ring.global_position = at
	_ring.z_index = 90
	world.actors_root.add_child(_ring)
	_ring.create_tween().set_loops().tween_property(_ring, "modulate:a", 0.4, 0.3).from(1.0)
	var from := world.player.global_position
	_time = from.distance_to(at) * RING_SECONDS_PER_PIXEL / GameState.move_speed_scale() + RING_SECONDS_EXTRA

func _step_footwork(delta: float) -> void:
	_time -= delta
	var at := world.marker("deck_ring_%d" % _ring_index)
	if world.player.global_position.distance_to(at) <= RING_RADIUS + 4.0:
		_ring_index += 1
		world._refresh_status()
		if _ring_index >= 5:
			world._bark(world.party_davor, "Quick feet. Good.")
			_finish()
			return
		_light_ring()
	elif _time <= 0.0:
		world._bark(world.party_davor, "Too slow. From the start.")
		_ring_index = 0
		world._refresh_status()
		_light_ring()

# ---------- Davor: timing ----------

func _step_timing(delta: float) -> void:
	_time -= delta
	if _phase == "guard":
		if _time <= 0.0:
			_phase = "open"
			_open_hit = false
			var ranged := bool(GameState.weapon_definition().get("ranged", false))
			_time = OPEN_SECONDS + (OPEN_ARROW_EXTRA if ranged else 0.0)
			dummy.set_open(true)
			world._bark(world.party_davor, "Now!")
	elif _time <= 0.0:
		_phase = "guard"
		dummy.set_open(false)
		_time = randf_range(GUARD_SECONDS.x, GUARD_SECONDS.y)

# ---------- Donat: Repeat ----------

func _on_repeat_struck(target: Node2D, from: Vector2) -> void:
	if drill != "repeat" or world.player == null:
		return
	var donat := world.party_donat
	if target != dummy:
		world._bark(donat, "The copy hit air. Hit the dummy first, then Z.")
		return
	if world.player.global_position.distance_to(from) < REPEAT_STEP_AWAY:
		world._bark(donat, "You're still standing there. Walk off and let the copy work.")
		return
	count += 1
	world._bark(donat, ["See? You're not even there.", "Again. Further this time.", "Two of you. Lord help us."][mini(count - 1, 2)])
	world._refresh_status()
	if count >= REPEATS_NEEDED:
		_finish()

func _on_dummy_hit(_amount: int) -> void:
	match drill:
		"combo":
			_check_combo_start()
			if _combo_window >= 0.0:
				_combo_hits += 1
		"timing":
			if _phase == "open":
				if not _open_hit:
					_open_hit = true
					count += 1
					world._refresh_status()
					if count >= TIMING_NEEDED:
						world._bark(world.party_davor, "There it is.")
						_finish()
			else:
				count = maxi(0, count - 1)
				world._bark(world.party_davor, "Wait for it.")
				world._refresh_status()

# ---------- Davor and Opto: the moving shield ----------

## Opto and Veki at the west ring, a ring at each end.
func _start_walk() -> void:
	_walking = false
	_veki_last = Vector2.INF
	bolts_fired = 0
	_bolt_time = BOLT_SECONDS
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.queue_free()
	_bolts.clear()
	var opto := world.party_opto
	opto.global_position = world.tiled_loader.nearest_walkable_position(WALK_FROM)
	opto.velocity = Vector2.ZERO
	opto.shield_cooldown = 0.0
	opto.end_shield()
	if world.veki != null:
		world.veki.global_position = world.tiled_loader.nearest_walkable_position(WALK_FROM + VEKI_OFFSET)
		world.veki.z_index = 100 + int(world.veki.global_position.y)
	if world.party_donat != null:
		world.party_donat.global_position = world.tiled_loader.nearest_walkable_position(BOLT_FROM)
		world.party_donat.hold_at(world.party_donat.global_position, "drill")
	if world.party_davor != null:
		world.party_davor.hold_at(world.tiled_loader.nearest_walkable_position(world.marker("deck_davor")), "drill")
	if _end_rings.is_empty():
		for at: Vector2 in [WALK_FROM, WALK_TO]:
			var line := _ring_line(14.0)
			line.global_position = world.tiled_loader.nearest_walkable_position(at)
			world.actors_root.add_child(line)
			_end_rings.append(line)

func _ring_line(radius: float) -> Line2D:
	var line := Line2D.new()
	line.width = 2.0
	line.default_color = Color(1.0, 0.85, 0.35, 0.9)
	var points := PackedVector2Array()
	for i in 21:
		var angle := TAU * i / 20.0
		points.append(Vector2(cos(angle) * radius, sin(angle) * radius * 0.6))
	line.points = points
	line.z_index = 90
	return line

func _step_moving_shield(delta: float) -> void:
	var opto := world.party_opto
	var veki := world.veki
	if veki == null:
		return
	# Veki keeps close to Opto.
	var goal := opto.global_position + VEKI_OFFSET
	veki.global_position = veki.global_position.move_toward(goal, VEKI_SPEED * delta)
	veki.z_index = 100 + int(veki.global_position.y)
	var veki_velocity := (veki.global_position - _veki_last) / delta if _veki_last.is_finite() and delta > 0.0 else Vector2.ZERO
	_veki_last = veki.global_position
	var start := world.tiled_loader.nearest_walkable_position(WALK_FROM)
	if not _walking and opto.global_position.distance_to(start) > 16.0:
		_walking = true
		world._bark(world.party_donat, "Here they come!")
	if not _walking:
		return
	_bolt_time -= delta
	if _bolt_time <= 0.0 and world.party_donat != null:
		_bolt_time = BOLT_SECONDS
		var from := world.party_donat.global_position + Vector2(0, -8)
		# Donat aims where Veki will be when the bolt gets there.
		var aim := veki.global_position + Vector2(0, -8)
		aim += veki_velocity * (aim.distance_to(from) / BOLT_SPEED)
		var bolt := DrillBolt.new()
		bolt.configure(from, aim - from, 0, BOLT_SPEED, 320.0, false)
		bolt.collision_mask = 0
		bolt.target = veki
		bolt.hit_target.connect(_on_veki_hit)
		world.actors_root.add_child(bolt)
		_bolts.append(bolt)
		bolts_fired += 1
	_bolts.assign(_bolts.filter(func(bolt: DrillBolt) -> bool: return is_instance_valid(bolt) and not bolt.is_queued_for_deletion()))
	var end := world.tiled_loader.nearest_walkable_position(WALK_TO)
	if opto.global_position.distance_to(end) <= 16.0 and veki.global_position.distance_to(end) <= 30.0:
		count = 1
		world._bark(world.party_davor, "She didn't feel a thing. Good.")
		_finish()

func _on_veki_hit() -> void:
	if drill != "moving_shield":
		return
	world._bark(world.veki, "Ow! That's my good jacket!")
	world._bark(world.party_davor, "She's hit. Back to the start.")
	_start_walk()

# ---------- Davor and Opto: two rings ----------

func _clear_wave() -> void:
	for target in _wave_dummies:
		if is_instance_valid(target):
			target.queue_free()
	_wave_dummies.clear()
	_wave = ""

## One dummy close to Opto, or three further out round him; they alternate,
## starting with one.
func _pop_wave() -> void:
	_clear_wave()
	var opto := world.party_opto
	_wave = "one" if count % 2 == 0 else "three"
	var spots: Array[Vector2] = []
	if _wave == "one":
		spots.append(opto.global_position + Vector2(ONE_DUMMY_DISTANCE, 0))
	else:
		for i in 3:
			var angle := -PI / 2.0 + TAU * i / 3.0
			spots.append(opto.global_position + Vector2(cos(angle), sin(angle) * 0.6) * THREE_DUMMY_DISTANCE)
	for at in spots:
		var target := TrainingDummy.new()
		target.name = "RingDummy"
		world.actors_root.add_child(target)
		target.global_position = at
		target.z_index = 100 + int(at.y)
		target.scale = Vector2(1, 0.1)
		target.create_tween().tween_property(target, "scale", Vector2.ONE, 0.2)
		_wave_dummies.append(target)

func _step_two_rings(delta: float) -> void:
	var opto := world.party_opto
	if not opto.ring_burst.is_connected(_on_ring_burst):
		opto.ring_burst.connect(_on_ring_burst)
	if _wave.is_empty():
		_wave_wait -= delta
		if _wave_wait <= 0.0:
			_pop_wave()

func _on_ring_burst(kind: String, targets: Array) -> void:
	if drill != "two_rings" or _wave.is_empty():
		return
	var davor := world.party_davor
	var caught := _wave_dummies.filter(func(target: TrainingDummy) -> bool: return targets.has(target)).size()
	if _wave == "one" and kind == "ring":
		world._bark(davor, "One straw man and you throw the big ring? Small Ring. Space.")
	elif _wave == "three" and kind == "small_ring":
		world._bark(davor, "Three of them. That's the Large Ring. X.")
	elif caught < _wave_dummies.size():
		world._bark(davor, "Get them all inside it.")
	else:
		count += 1
		world._bark(davor, ["Good.", "That's it.", "Again.", "Right ring, right time."][mini(count - 1, 3)])
		world._refresh_status()
		_clear_wave()
		_wave_wait = 0.6
		if count >= RINGS_NEEDED:
			_finish()

# ---------- Davor and Opto: Golden Armor ----------

func _step_golden_armor(delta: float) -> void:
	var davor := world.party_davor
	var opto := world.party_opto
	if davor == null:
		return
	_time += delta
	match _phase:
		"approach":
			var away := davor.global_position - opto.global_position
			var stand := opto.global_position + (away.normalized() if away.length() > 1.0 else Vector2.RIGHT) * ARMOR_STAND
			davor.hold_at(world.tiled_loader.nearest_walkable_position(stand), "drill")
			if davor.global_position.distance_to(opto.global_position) <= ARMOR_STAND + 10.0 or _time > 2.5:
				_slash_dir = (opto.global_position - davor.global_position).normalized()
				davor.facing = _slash_dir
				davor.hold_at(davor.global_position, "drill")
				_arc = SlashArc.warn(world.actors_root, davor.global_position, _slash_dir, ARMOR_REACH)
				_phase = "warn"
				_time = 0.0
				_armor_on_at = -1.0
				if opto.golden():
					_armor_on_at = -INF
		"warn":
			if opto.golden() and _armor_on_at == -1.0:
				_armor_on_at = _clock
			if _time >= ARMOR_WARN_SECONDS:
				if is_instance_valid(_arc):
					_arc.queue_free()
				SlashArc.swing(world.actors_root, davor.global_position, _slash_dir, ARMOR_REACH, randf() < 0.5)
				_judge_armor(davor, opto)
				_phase = "rest"
				_time = 0.0
		"rest":
			if _time >= ARMOR_REST_SECONDS:
				# A fresh go: the armor comes off and is ready again.
				opto.end_golden_armor()
				opto.armor_cooldown = 0.0
				_phase = "approach"
				_time = 0.0

func _judge_armor(davor: RaidSoldier, opto: OptoFighter) -> void:
	if not SlashArc.hits(davor.global_position, _slash_dir, ARMOR_REACH, opto.global_position):
		world._bark(davor, "Don't step away. Take it on the armor.")
		return
	if opto.golden() and _armor_on_at >= 0.0:
		count += 1
		world._refresh_status()
		if count == 1 and not GameState.defeated_persistent_enemies.has(FATHER_FLAG):
			GameState.defeated_persistent_enemies.append(FATHER_FLAG)
			world._bark(davor, "Your father did the same thing.")
			world.get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if is_instance_valid(opto):
					world._bark(opto, "My father? You knew him?"))
		elif count < ARMOR_NEEDED:
			world._bark(davor, "Again. Armor up.")
		if count >= ARMOR_NEEDED:
			world._bark(davor, "Just before the blade. That's the trick.")
			_finish()
		return
	if opto.golden():
		world._bark(davor, "Too early. It has to go on when the arc shows.")
	else:
		world._bark(davor, "Too slow. C, when the arc shows.")
	opto.take_damage(ARMOR_DAMAGE, davor.global_position)

func _finish() -> void:
	var done := drill
	stop()
	drill_finished.emit(done)

## Donat's bolt in the moving shield drill. It hits nobody (no collision
## mask); it only reports reaching `target` (Veki). Opto's shield stops it like
## any hostile bolt (OptoFighter.OptoShield).
class DrillBolt extends Projectile:
	signal hit_target
	var target: Node2D

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		if is_queued_for_deletion() or not is_instance_valid(target):
			return
		if global_position.distance_to(target.global_position + Vector2(0, -8)) <= LastaTraining.BOLT_HIT_DISTANCE:
			hit_target.emit()
			queue_free()
