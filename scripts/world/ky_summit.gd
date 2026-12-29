class_name KySummit
extends Node2D

## The fight on top of the KinderYouth volcano, on the Oath Terrace (concept
## art/concepts/ky_summit_concept.png and ky_summit_concept_levels.png; the
## terrace and its data come from tools/create_phoenix_ky_summit.py through
## tools/build_phoenix_world.py). The last part of the Breecia chapter.
##
## After the storm ("storm_done") the Oath Stair in the Phoenix Chapel, on the
## great hall floor, is open. Climbing it starts the summit. The steps are flags
## with PhoenixWorld.FLAG_PREFIX:
##  - "summit_stair": set and saved at the foot of the stair, before the party
##    goes up. A defeat anywhere on the summit loads that save, and the fight
##    starts again from the arrival when the player climbs again.
##  - the arrival (KySummitScenes.arrival): Gregorio stamps the Oath Seal at
##    Olgra's feet (OathSeal). She is held, out of the party and out of reach,
##    until the ending.
##  - the KUD: the MC, Donat and Opto against Malko, Bojko and Štipki on the
##    Oath Ring (1 to 3 switch bodies as usual). Each Admin who is beaten down
##    to his floor health gives up: he stops, takes no more blows and steps
##    aside, and KySummitScenes.kud_surrender plays. Gregorio watches from the
##    pulpit and cannot be hit. "summit_kud" when the last one gives up.
##  - Gregorio stage 1: after the KUD give up, Gregorio breaks Olgra's seal and
##    KySummitScenes.gregorio_steps_in restores the MC, Donat, Opto and Olgra.
##    The Voice catches a telegraphed hit on the MC with Evade when the meter
##    can pay, in all three stages (it pauses only during the stage-two
##    scene). It lets one hit in five through (VOICE_MISS_CHANCE); the player still chooses every offensive power and its target.
##    Gregorio is in GameWorld.PARTY_FOE
##    while he fights, so the party's AI (GameWorld.nearest_foe) goes for him
##    although he is not an Enemy, and the body the player leaves keeps the
##    attack order. If the MC falls, the save at the foot of the Oath Stair is
##    loaded (main.gd: the MC has one life, as in every party fight); a
##    companion who is down stays down.
##    Below STAGE_TWO_AT of his health: KySummitScenes.stage_two, he drives the
##    Glitching Rod into the pulpit, the lava fills the Oath Ring and the throat
##    (stage 2: its overlay and walk mask) and the children go up from the
##    Robing Room to the top of the knoll.
##    At STAGE_THREE_AT: KySummitScenes.low_point (the escorts, the soldiers on
##    the Oath Stair, Veki in the Needle), then the lava rises to the Notch's
##    sill (stage 3), the MC and Gregorio stand on the top tier, and Gregorio
##    draws the Banishing sword. When it lands on the MC nothing happens:
##    KySummitScenes.brine_cutter, and he fights on with the Brine Cutter.
##  - "summit_won": the MC has beaten him (GregorioSummitFighter.beaten).
##    KySummitScenes.ending: the seal breaks, the children board the Needle,
##    the MC cuts the mast (cut_mast) and the party crosses to the ramp and goes
##    aboard.
##  - "summit_done": after the ending; saved.
##
## On the terrace while it is fought on (the WIRING in
## tools/create_phoenix_ky_summit.py):
##  - Falls: a hit that pushes a body towards ground lower by more than the
##    data's fall_min drops it there (PhoenixCrater.FALL_DAMAGE). In stage 1 a
##    push into the throat drops it to the great hall floor below; the MC walks
##    back up by the chapel and the Oath Stair, anyone else climbs back after
##    CLIMB_SECONDS. A push into the Notch slides the body down to the Quarry
##    Ledge. Štipki and Gregorio never fall.
##  - Lava: from stage 2 a push into the lava, or a step onto it, burns for the
##    data's lava_damage and puts the body back on the nearest safe ground.
##  - The oath stones on the ring block walking and arrows until they are
##    broken (STONE_HITS blows).
##  - The bell on the knoll's top can be cut loose: it rolls down along the
##    bell path into the throat and knocks over whoever it touches.
##  - The Phoenix Fire on the Crown can be tipped over: it rolls down the
##    pulpit stair and leaves burning coals on the tiers.
##  - The doors (the Robing Room, the hatch, the stair down) are shut during
##    the fights; the Oath Stair up from the chapel stays open for a body that
##    fell down the throat, and only that body goes up.
##
## This node is also `ctx` for KySummitScenes: point(id), actor(id), kids(),
## cut_mast() and `world`. The scenes add their sprites to the Fight child,
## which a load frees together with any scene still waiting.

## Gregorio's health shares where stage 2 and stage 3 begin.
const STAGE_TWO_AT := 0.5
const STAGE_THREE_AT := 0.25
const DATA := "res://maps/phoenix_summit.json"
const ART := PhoenixWorld.ART
## The KUD: id, script, start point, game_data kind. The strongest existing
## versions: kud_malko and kud_bojko from the council room (floor 0.1), and
## storm_stipki (the balance approved for the storm, 616 HP, an arrow every 1.3 s).
const KUD := [
	["malko", "ks_malko", ""],
	["bojko", "ks_bojko", "kud_bojko"],
	["stipki", "ks_stipki", "storm_stipki"],
]
## Where each KUD Admin steps aside to when he gives up, off the ring.
const ASIDE := {"malko": "ks_malko", "bojko": "ks_aside_bojko", "stipki": "ks_stipki"}
## Seconds before someone who fell down the throat is back up the Oath Stair.
const CLIMB_SECONDS := 6.0
## How close to the Notch's point a push has to end to slide down it.
const NOTCH_REACH := 26.0
const STONE_HITS := 5
const BELL_SECONDS := 2.6
const BELL_REACH := 16.0
const BELL_DAMAGE := 60
const FIRE_SECONDS := 1.6
const COAL_SECONDS := 14.0
const COAL_REACH := 14.0
const COAL_DAMAGE := 6
const COAL_TICK := 0.5
## The children, the same as in the storm (PhoenixStorm.KIDS); the first is Luka.
const KID_COUNT := 8
const SCALE := 2.0
## Where a companion's return point waits while the summit runs (see _begin).
const RETURN_META := "summit_return_point"
## The Voice waits until the red warning is almost over, leaving Evade to the
## player unless it would otherwise be too late.
const VOICE_EVADE_LEAD := 0.14
## The share of Gregorio's hits the Voice lets through without an Evade. It is
## rolled once per hit, when the hit comes into the last VOICE_EVADE_LEAD.
const VOICE_MISS_CHANCE := 0.2

## The scenes' ctx: everything a scene makes is its child, so freeing it (a
## load, _clear) drops the scene's sprites and any coroutine still waiting.
class Fight extends Node2D:
	var summit: KySummit
	var world: PhoenixWorld

	func point(id: String) -> Vector2:
		return summit.point(id)

	func actor(id: String) -> Node2D:
		return summit.actor(id)

	func kids() -> Array:
		return summit.kids()

	func cut_mast() -> void:
		summit.cut_mast()

## An oath stone on the ring: it blocks its cells (a TiledLoader runtime
## group, which stops arrows as well) until STONE_HITS blows break it.
class OathStone extends Node2D:
	var summit: KySummit
	var group := ""
	var hits := 0
	var sprite: Sprite2D

	func take_damage(_amount: int, _source_position: Vector2 = Vector2.ZERO) -> void:
		if hits >= KySummit.STONE_HITS:
			return
		hits += 1
		sprite.modulate = Color(1.4, 1.2, 1.2)
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
		if hits >= KySummit.STONE_HITS:
			summit.break_stone(self)

	func standing() -> bool:
		return hits < KySummit.STONE_HITS

var world: PhoenixWorld
## "" (no fight on the map), "arrival", "kud", "duel", "ending", "done".
var step := ""
var stage := 1
var fight: Fight
var kud := {}
var surrendered := {}
var gregorio: GregorioSummitFighter
var seal: OathSeal
var mast_cut := false
var bell_used := false
var fire_used := false
var data: Dictionary = {}
var _cells := Rect2i()
var _origin := Vector2.ZERO
var _kids: Array[StationStaff] = []
var _overlays := {}
var _props := {}
var _stones: Array[OathStone] = []
var _coals: Array[Node2D] = []
var _coal_tick := 0.0
var _fallen := {}
var _scene_on := false
var _gen := 0
var _gregorio_waits := false
## TravelParty.controlled when _keep_party_attacking last looked.
var _controlled_before := 0
var _voice_defense := false
## "" while no hit is inside the Voice's window; "evade" or "miss" once the
## roll for the hit in the window is made.
var _voice_roll := ""
var _brine_done := false
var _bell_tween: Tween

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world
	name = "Summit"
	# Before PhoenixCrater, which also reads and clears the hit meta on the party.
	process_physics_priority = -10

func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if parsed is Dictionary:
		data = parsed
	if data.is_empty():
		push_error("KySummit: %s could not be read." % DATA)
		return
	var c: Array = data["cells"]
	_cells = Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3]))
	_origin = Vector2(data["origin"][0], data["origin"][1])
	for n: int in [2, 3]:
		var overlay := Sprite2D.new()
		overlay.name = "Stage%d" % n
		overlay.texture = load(ART + "summit_stage%d.png" % n) as Texture2D
		overlay.centered = false
		overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		overlay.scale = Vector2(SCALE, SCALE)
		overlay.position = _origin
		# Over the ground pictures (ground_backdrop, -10), under everyone.
		overlay.z_index = -9
		overlay.visible = false
		add_child(overlay)
		_overlays[n] = overlay
	_props["bell"] = _prop("bell", point("ks_bell"))
	_props["fire"] = _prop("fire", point("ks_fire"))
	_props["mast"] = _prop("mast", point("ks_mast_cut"))
	_props["mast_fallen"] = _prop("mast_fallen", point("ks_mast_cut"), -8)
	for n in 7:
		if world.markers.has("ks_stone_%d" % n):
			_stones.append(_stone(n))
	for k in KID_COUNT:
		var art: String = PhoenixStorm.KIDS[(k + 7) % PhoenixStorm.KIDS.size()]
		var kid := StationStaff.new()
		kid.name = "SummitKid%d" % k
		kid.configure("phoenix:summit_kid_%d" % k, "Luka" if k == 0 else "Child", art, point("ksr_kids"))
		if k == 0:
			kid.scale = Vector2(0.85, 0.85)
		world.actors_root.add_child(kid)
		world._show(kid, false)
		kid.service_requested.connect(func(_id: String, _title: String) -> void: _talk_kid(k))
		_kids.append(kid)
	_new_fight()
	_set_mast_standing()
	sync()

func _prop(id: String, at: Vector2, z: int = 0) -> Sprite2D:
	var info: Dictionary = data["props"][id]
	var sprite := Sprite2D.new()
	sprite.name = "Prop_" + id
	sprite.texture = load(ART + String(info["art"])) as Texture2D
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(SCALE, SCALE)
	sprite.offset = -Vector2(info["foot"][0], info["foot"][1])
	sprite.position = at
	sprite.z_index = z if z != 0 else 100 + int(at.y)
	add_child(sprite)
	return sprite

func _stone(n: int) -> OathStone:
	var stone := OathStone.new()
	stone.name = "OathStone%d" % n
	stone.summit = self
	stone.group = "summit_stone_%d" % n
	stone.position = point("ks_stone_%d" % n)
	stone.z_index = 100 + int(stone.position.y)
	stone.sprite = Sprite2D.new()
	stone.add_child(stone.sprite)
	add_child(stone)
	_raise_stone(stone)
	return stone

# ---------- what the scenes read (ctx) ----------

## A marker on the terrace or in the Robing Room, in world pixels.
func point(id: String) -> Vector2:
	return world.marker(id)

func actor(id: String) -> Node2D:
	match id:
		"mc":
			return world.player
		"donat":
			return world.party_donat if is_instance_valid(world.party_donat) else null
		"opto":
			return world.party_opto if is_instance_valid(world.party_opto) else null
		"olgra":
			return world.party_olgra if is_instance_valid(world.party_olgra) else null
		"gregorio":
			return gregorio if is_instance_valid(gregorio) else null
	var foe: Variant = kud.get(id)
	return foe as Node2D if is_instance_valid(foe) else null

func kids() -> Array:
	return _kids.filter(func(kid: StationStaff) -> bool: return kid.visible)

## The mast on the Crown's west edge falls across the Saddle onto the knoll:
## the bridge's cells open, and the lava no longer shuts them.
func cut_mast() -> void:
	mast_cut = true
	_set_mast_standing()
	var fallen := _props["mast_fallen"] as Sprite2D
	fallen.visible = true
	fallen.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(fallen, "modulate:a", 1.0, 0.25)
	_apply_lava()

# ---------- the state ----------

## The Oath Stair is open from the end of the storm.
func open() -> bool:
	return world.storm.active() and world.has_flag("storm_done")

## True while the fight runs on the map (from the arrival to the ending).
func fighting() -> bool:
	return step in ["arrival", "kud", "duel", "ending"]

func status() -> String:
	if world.has_flag("summit_done"):
		return "The children are away in the Needle with Veki, and the party with them. What comes next is not built yet."
	match step:
		"arrival", "kud":
			return "On the Oath Terrace at the top of the volcano. Beat Malko, Bojko and Štipki; Olgra is held by the Oath Seal."
		"duel":
			return "Gregorio on the Oath Terrace, against the full squad. The Voice watches the final moment of each warning and Evades for the MC when it can."
		"ending":
			return "Gregorio is down."
	if world.has_flag("summit_stair"):
		return "At the foot of the Oath Stair in the Phoenix Chapel, on the great hall floor. Gregorio is at the top. Climb it when you are ready."
	return "The children are out and Opto is with you. Gregorio has gone up to the top of the volcano: the Oath Stair goes up from the Phoenix Chapel, on the great hall floor."

# ---------- starting, clearing, loading ----------

## The Oath Stair in the chapel, used for the first time or after a defeat:
## the save at its foot, then the arrival at the top.
func climb() -> void:
	world.set_flag("summit_stair")
	world.capture_player_position()
	GameState.save_game(false)
	_begin()

func _begin(after_kud := false) -> void:
	_clear()
	world._sync_party()
	step = "arrival"
	# Nobody is healed on the summit: the party goes into the duel with what
	# the 3 vs 3 left them. A companion who is down stays down, so the
	# RaidSoldier rule that carries one left far behind back to its return point
	# at a quarter of its health is off until the summit is cleared or over.
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id) as RaidSoldier
		if companion != null and companion.return_point.is_finite():
			companion.set_meta(RETURN_META, companion.return_point)
			companion.return_point = Vector2.INF
	_set_stage(1)
	world.move_player(point("ks_party_0"))
	var olgra := actor("olgra")
	for pair: Array in [["donat", "ks_party_1"], ["opto", "ks_party_2"]]:
		var companion := actor(String(pair[0])) as RaidSoldier
		if companion != null:
			companion.place(point(String(pair[1])))
			companion.set_order("follow")
	if olgra != null:
		(olgra as RaidSoldier).place(point("ks_olgra"))
		(olgra as RaidSoldier).hold_at(point("ks_olgra"), "hold")
	for entry: Array in KUD:
		var id := String(entry[0])
		var fighter: KudFighter
		match id:
			"malko":
				fighter = KudMalko.create(point(String(entry[1])))
			"bojko":
				fighter = KudBojko.create(point(String(entry[1])), String(entry[2]))
			"stipki":
				fighter = KudStipki.create(point(String(entry[1])), String(entry[2]))
		world.actors_root.add_child(fighter)
		kud[id] = fighter
	gregorio = GregorioSummitFighter.new()
	gregorio.name = "SummitGregorio"
	gregorio.setup(point("ks_gregorio"), world)
	world.actors_root.add_child(gregorio)
	_gregorio_watches(true)
	for k in _kids.size():
		var kid := _kids[k]
		world._show(kid, true)
		kid.global_position = world._walkable(point("ksr_kids") + Vector2((k % 4) * 14 - 21, (k / 4) * 12))
		kid.z_index = 100 + int(kid.global_position.y)
	_hold_all(true)
	var gen := _gen
	if after_kud:
		for id: String in kud:
			var beaten := kud[id] as KudFighter
			beaten.health = beaten.floor_health()
			_mark_surrendered(id)
			beaten.global_position = world._walkable(point(String(ASIDE[id])))
			beaten.z_index = 100 + int(beaten.global_position.y)
		_seal_olgra()
		_start_gregorio(false)
		return
	await KySummitScenes.arrival(fight)
	if gen != _gen:
		return
	_seal_olgra()
	step = "kud"
	_hold_all(false)
	GameState.notify(status())

## Puts the summit back as it is before anyone climbs: no fighters, no lava,
## the mast standing, the stones up, the party whole. A load that keeps this
## world (main.gd) calls it through resume().
func _clear() -> void:
	_gen += 1
	_scene_on = false
	_gregorio_waits = false
	_brine_done = false
	_voice_defense = false
	step = ""
	for id: String in kud:
		var fighter: Variant = kud[id]
		if is_instance_valid(fighter):
			(fighter as KudFighter).cancel_special()
			(fighter as Node).queue_free()
	kud.clear()
	surrendered.clear()
	KudFighter.reset_shared()
	if is_instance_valid(gregorio):
		gregorio.clear_effects()
		gregorio.queue_free()
	gregorio = null
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group("oath_seal"):
			(node as Node).queue_free()
	seal = null
	_free_olgra()
	_release_companions()
	_fallen.clear()
	for coal in _coals:
		if is_instance_valid(coal):
			coal.queue_free()
	_coals.clear()
	if _bell_tween != null:
		_bell_tween.kill()
	bell_used = false
	fire_used = false
	(_props["bell"] as Sprite2D).position = point("ks_bell")
	(_props["bell"] as Sprite2D).visible = true
	(_props["fire"] as Sprite2D).position = point("ks_fire")
	(_props["fire"] as Sprite2D).visible = true
	mast_cut = false
	_set_mast_standing()
	for stone in _stones:
		stone.hits = 0
		_raise_stone(stone)
	for kid in _kids:
		world._show(kid, false)
	_set_stage(1)
	_new_fight()

func _new_fight() -> void:
	if is_instance_valid(fight):
		fight.queue_free()
	fight = Fight.new()
	fight.name = "Fight"
	fight.summit = self
	fight.world = world
	add_child(fight)

## Before the last surrender, defeat returns to the chapel. After it, replay
## Gregorio's opening with a fresh stage-one fight.
func resume() -> void:
	if world.has_flag("summit_done"):
		_clear()
		_after_ending()
	elif world.has_flag("summit_kud"):
		_begin(true)
	else:
		_clear()

## Puts the summit's people where the story has them (PhoenixStorm.sync).
func sync() -> void:
	if step == "" and world.has_flag("summit_done"):
		_after_ending()

## The terrace after the ending: stage 3, the mast down, the party on the knoll by the ramp.
func _after_ending() -> void:
	step = "done"
	_set_stage(3)
	mast_cut = true
	_set_mast_standing()
	(_props["mast_fallen"] as Sprite2D).visible = true
	(_props["mast_fallen"] as Sprite2D).modulate.a = 1.0
	(_props["fire"] as Sprite2D).visible = false
	(_props["bell"] as Sprite2D).visible = false
	_apply_lava()

# ---------- the people ----------

## Gregorio on the pulpit while the KUD fight (true): held, no blows land on
## him and the party's AI does not look for him. False: he fights.
func _gregorio_watches(on: bool) -> void:
	if not is_instance_valid(gregorio):
		return
	gregorio.hold_for_scene(on)
	if on:
		gregorio.collision_layer = 0
		gregorio.remove_from_group("damageable")
		gregorio.remove_from_group(GameWorld.PARTY_FOE)
	else:
		gregorio.collision_layer = 8
		gregorio.add_to_group("damageable")
		gregorio.add_to_group(GameWorld.PARTY_FOE)

func _seal_olgra() -> void:
	var olgra := actor("olgra") as RaidSoldier
	if olgra == null:
		return
	if not OathSeal.holds(olgra):
		seal = OathSeal.stamp(fight, olgra)
	else:
		for node in get_tree().get_nodes_in_group("oath_seal"):
			if (node as OathSeal).body == olgra:
				seal = node as OathSeal
	# Out of the fight: no one aims at her and she cannot be taken over.
	olgra.remove_from_group("party_target")
	olgra.fights = false
	olgra.collision_layer = 0
	if world.party != null:
		world.party.set_playable(olgra, false)

func _free_olgra() -> void:
	var olgra := actor("olgra") as RaidSoldier
	if olgra == null:
		return
	olgra.fights = true
	if not olgra.down:
		olgra.collision_layer = 4 | 64
		olgra.add_to_group("party_target")
	olgra.set_physics_process(true)
	if world.party != null:
		world.party.set_playable(olgra, true)

## The scenes move people with tweens; meanwhile nobody's own AI runs.
func _hold_all(on: bool) -> void:
	_scene_on = on
	for id: String in kud:
		var fighter := kud[id] as KudFighter
		if not is_instance_valid(fighter):
			continue
		if on:
			fighter.freeze()
		elif not surrendered.has(id):
			fighter.frozen = false
	if is_instance_valid(gregorio):
		gregorio.hold_for_scene(on or step in ["arrival", "kud"] or _gregorio_waits)
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id) as RaidSoldier
		if companion != null:
			companion.velocity = Vector2.ZERO
			companion.set_physics_process(not on)
	world.player.velocity = Vector2.ZERO

## The full squad fights Gregorio's first stage: playable, on the attack order,
## and the MC's own body attacks too while the player is in someone else's.
func _party_attacks() -> void:
	var party := world.party
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id) as RaidSoldier
		if companion == null or (id == "olgra" and stage != 1):
			continue
		companion.fights = true
		if party != null:
			party.set_playable(companion, true)
		if not companion.controlled:
			companion.set_order("attack")
	if party != null:
		party.player_playable = true
		if party.controlled != 0:
			party.player_order = "attack"
		_controlled_before = party.controlled

## TravelParty leaves the body the player switches out of on "follow"; in the
## duel it goes on attacking Gregorio instead. Q, R and T still give orders.
func _keep_party_attacking() -> void:
	var party := world.party
	if party == null or party.controlled == _controlled_before:
		return
	var left := _controlled_before
	_controlled_before = party.controlled
	if left == 0:
		party.player_order = "attack"
	elif left <= party.companions.size():
		var companion := party.companions[left - 1]
		if is_instance_valid(companion) and companion.order == "follow":
			companion.set_order("attack")

func _release_companions() -> void:
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id) as RaidSoldier
		if companion != null and companion.has_meta(RETURN_META):
			companion.return_point = companion.get_meta(RETURN_META)
			companion.remove_meta(RETURN_META)
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id) as RaidSoldier
		if companion == null:
			continue
		companion.fights = true
		companion.visible = true
		companion.set_physics_process(true)
		if not companion.controlled:
			companion.set_order("follow")
		if world.party != null:
			world.party.set_playable(companion, true)
	if world.party != null:
		world.party.player_order = "follow"

func _talk_kid(k: int) -> void:
	if k == 0:
		world._tell("Luka", "Is Mama down there? Are we going home in the ship?" if stage >= 3 else "Is Mama at the shack? Why are we going up?")
		return
	world._tell("Child", world.next_line("summit_child", [
		"He said everyone on the terrace swears to Breecia. I swore it every year.",
		"Is the whole mountain going to burn?",
		"Olgra said to keep our heads down. I am.",
	]))

# ---------- the steps ----------

func _physics_process(delta: float) -> void:
	if not fighting() or _scene_on:
		return
	var ui := world._ui()
	if ui != null and ui.scene_playing():
		return
	_step_hits()
	_step_lava()
	_step_fallen(delta)
	_step_coals(delta)
	match step:
		"kud":
			_check_kud()
		"duel":
			_voice_defend()
			_check_gregorio()

## The KUD fight is over before Gregorio starts: the seal is gone, the full
## squad stands back up, and the MC's meter is ready for the Voice's defence.
func _restore_first_stage_squad() -> void:
	_free_olgra()
	GameState.restore_health()
	world.player.glitch_meter = world.player.glitch_meter_max()
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id) as RaidSoldier
		if companion != null:
			companion.revive(companion.max_health)

## The Voice only spends the MC's own meter on Evade at the last moment. It
## never aims or starts an offensive Glitching move for the player.
func _voice_defend() -> void:
	if not _voice_defense or not is_instance_valid(gregorio):
		return
	var left := gregorio.seconds_until_hit(world.player)
	if left < 0.0 or left > VOICE_EVADE_LEAD:
		_voice_roll = ""
		return
	if _voice_roll == "":
		_voice_roll = "miss" if randf() < VOICE_MISS_CHANCE else "evade"
	# On "evade" it tries every frame of the window, in case the meter or a
	# Heavy Lance stops the first try.
	if _voice_roll == "evade":
		world.player.glitch_evade()

func _check_kud() -> void:
	for id: String in kud:
		var fighter := kud[id] as KudFighter
		if is_instance_valid(fighter) and not surrendered.has(id) and not _fallen.has(fighter.get_instance_id()) and fighter.health <= fighter.floor_health():
			_surrender(id)
			return

## A KUD Admin gives up: he stops, no blow lands on him any more, and he steps aside.
func _mark_surrendered(id: String) -> void:
	var fighter := kud[id] as KudFighter
	surrendered[id] = true
	fighter.freeze()
	fighter.remove_from_group("damageable")
	fighter.collision_layer = 0
	fighter.modulate = Color(0.82, 0.82, 0.88)

func _surrender(id: String) -> void:
	_mark_surrendered(id)
	var fighter := kud[id] as KudFighter
	_hold_all(true)
	var gen := _gen
	var aside := create_tween()
	aside.tween_property(fighter, "global_position", world._walkable(point(String(ASIDE[id]))), 0.6)
	await aside.finished
	if gen != _gen:
		return
	fighter.z_index = 100 + int(fighter.global_position.y)
	await KySummitScenes.kud_surrender(fight, fighter)
	if gen != _gen:
		return
	if surrendered.size() < KUD.size():
		_hold_all(false)
		return
	world.set_flag("summit_kud")
	_start_gregorio(true)

func _start_gregorio(save_checkpoint: bool) -> void:
	var gen := _gen
	step = "duel"
	_hold_all(true)
	_restore_first_stage_squad()
	if save_checkpoint:
		world.capture_player_position()
		if not GameState.save_game(false):
			GameState.notify("Could not save the Gregorio checkpoint.")
	await KySummitScenes.gregorio_steps_in(fight)
	if gen != _gen:
		return
	_gregorio_watches(false)
	_party_attacks()
	_voice_defense = true
	if gregorio.weapon_out == "":
		gregorio.pocket_draw_item("halberd", false)
	gregorio.fight(world.player)
	if not gregorio.beaten.is_connected(_on_gregorio_beaten):
		gregorio.beaten.connect(_on_gregorio_beaten)
		gregorio.banishing_landed.connect(_on_banishing_landed)
		gregorio.health_share_changed.connect(_on_share)
	_hold_all(false)
	GameState.notify(status())

func _check_gregorio() -> void:
	if not is_instance_valid(gregorio) or gregorio.down:
		return
	_keep_party_attacking()
	# He fights the MC, or while the MC is down the throat whoever of the party
	# is still on the terrace; with nobody up there he waits.
	var foe := _terrace_foe()
	var waits := foe == null
	if waits != _gregorio_waits:
		_gregorio_waits = waits
		gregorio.hold_for_scene(waits)
	if not waits and not _on_terrace(gregorio.foe):
		gregorio.fight(foe)
	var share := gregorio.health_share()
	if stage == 1 and share <= STAGE_TWO_AT:
		_stage_two()
	elif stage == 2 and share <= STAGE_THREE_AT:
		_low_point()

func _on_terrace(body: Variant) -> bool:
	if not is_instance_valid(body) or not (body as Node2D).visible or _fallen.has((body as Node2D).get_instance_id()):
		return false
	if body is RaidSoldier and (body as RaidSoldier).down:
		return false
	return world.area((body as Node2D).global_position) == "ky_summit"

## The MC if he is on the terrace, else Donat or Opto if one of them is.
func _terrace_foe() -> Node2D:
	for id: String in ["mc", "donat", "opto"]:
		var body := actor(id)
		if _on_terrace(body):
			return body
	return null

## Until stage 3 he cannot be beaten: his health stops at STAGE_THREE_AT.
## TODO(gregorio-kit): a health floor inside GregorioSummitFighter would also
## catch a blow that takes him from above a quarter to 0 at once. With 900
## health a quarter is 225 and the hardest blows he takes are about 85, so
## that cannot happen now.
func _on_share(share: float) -> void:
	if stage < 3 and share < STAGE_THREE_AT and is_instance_valid(gregorio) and not gregorio.down:
		gregorio.health = ceili(gregorio.max_health * STAGE_THREE_AT)

func _stage_two() -> void:
	_hold_all(true)
	_voice_defense = false
	gregorio.clear_effects()
	var gen := _gen
	await KySummitScenes.stage_two(fight)
	if gen != _gen:
		return
	await gregorio.drive_rod(point("ks_pulpit"))
	if gen != _gen:
		return
	_set_stage(2)
	# Up the Robing Room's back stair to the top of the knoll.
	for k in _kids.size():
		var kid := _kids[k]
		kid.global_position = world._walkable(point("ks_kids_knoll") + Vector2((k % 4) * 14 - 21, (k / 4) * 12 - 6))
		kid.z_index = 100 + int(kid.global_position.y)
	gregorio.set_stage(2)
	# Olgra stays with the children once the lava reaches the ring.
	var olgra := actor("olgra") as RaidSoldier
	if olgra != null:
		olgra.place(_safe_near(point("ks_kids_knoll") + Vector2(28, 10)))
		olgra.fights = false
		olgra.hold_at(olgra.global_position, "guard children")
		if world.party != null:
			world.party.set_playable(olgra, false)
	_voice_defense = true
	gregorio.fight(world.player)
	_hold_all(false)

func _low_point() -> void:
	_hold_all(true)
	gregorio.clear_effects()
	var gen := _gen
	await KySummitScenes.low_point(fight)
	if gen != _gen:
		return
	_set_stage(3)
	# The scene sent Donat and Opto to the stair and the knoll: the three of
	# them come back together on the Crown and fight on.
	world.player.global_position = point("ks_crown_mc")
	for pair: Array in [["donat", Vector2(-26, 12)], ["opto", Vector2(-10, 26)]]:
		var companion := actor(String(pair[0])) as RaidSoldier
		if companion != null:
			companion.visible = true
			companion.place(_safe_near(point("ks_crown_mc") + (pair[1] as Vector2)))
	_party_attacks()
	world.refresh_camera()
	gregorio.global_position = point("ks_crown_gregorio")
	gregorio.set_stage(3)
	gregorio.fight(world.player)
	gregorio.draw_banishing_sword()
	_hold_all(false)

## The Banishing sword has gone through the MC and done nothing.
func _on_banishing_landed(_on: Node2D) -> void:
	if _brine_done or step != "duel":
		return
	_brine_done = true
	_hold_all(true)
	var gen := _gen
	await KySummitScenes.brine_cutter(fight)
	if gen != _gen:
		return
	# The scene played the pocket gag already. He fights the rest of stage 3
	# with the Brine Cutter, whose hits drain the MC's glitch meter.
	await gregorio.draw_brine_cutter(false)
	if gen != _gen:
		return
	gregorio.set_stage(3)
	gregorio.fight(world.player)
	_hold_all(false)

func _on_gregorio_beaten() -> void:
	if step != "duel":
		return
	step = "ending"
	world.set_flag("summit_won")
	_hold_all(true)
	gregorio.clear_effects()
	for coal in _coals:
		if is_instance_valid(coal):
			coal.queue_free()
	_coals.clear()
	var gen := _gen
	# The ending has Malko kill Gregorio when he tries to kill Olgra
	# (KySummitScenes._gregorio_dies).
	await KySummitScenes.ending(fight)
	if gen != _gen:
		return
	if world.has_method("_look_back"):
		world._look_back()
	_scene_on = false
	_free_olgra()
	_release_companions()
	if seal != null and is_instance_valid(seal) and seal.holding():
		seal.release()
	for kid in _kids:
		world._show(kid, false)
	world.set_flag("summit_done")
	step = "done"
	# The ending hides everyone aboard the Needle; they come back in the palace
	# the next morning (PhoenixCouncil.begin, which saves).
	world.player.visible = true
	world.move_player(world._walkable(point("ks_ramp")))
	for id: String in ["donat", "opto", "olgra"]:
		var companion := actor(id)
		if companion != null:
			companion.visible = true
	world._sync_story()
	world.capture_player_position()
	if world.get("council") != null:
		world.council.begin()
	else:
		GameState.save_game(false)
		GameState.notify(status())

# ---------- the terrace: stages and lava ----------

func _set_stage(n: int) -> void:
	stage = n
	for k: int in _overlays:
		(_overlays[k] as Sprite2D).visible = k == n
	_apply_lava()

## Shuts the cells the lava covers at this stage (except the fallen mast's)
## and the mast's own cells while it stands, and moves everyone off them.
func _apply_lava() -> void:
	var tiles := world.tiled_loader
	tiles.remove_runtime_group("summit_lava")
	if stage >= 2:
		var mast := {}
		if mast_cut:
			for cell: Array in data["mast"]:
				mast[Vector2i(int(cell[0]), int(cell[1]))] = true
		var cells: Array[Vector2i] = []
		for cell: Array in data["shut"][str(stage)]:
			var at := Vector2i(int(cell[0]), int(cell[1]))
			if not mast.has(at):
				cells.append(at)
		tiles.add_runtime_group("summit_lava", cells)
	if fighting():
		for body in _bodies(true):
			if not tiles.is_walkable_position(body.global_position):
				_put_on_safe(body)

func _set_mast_standing() -> void:
	(_props["mast"] as Sprite2D).visible = not mast_cut
	(_props["mast_fallen"] as Sprite2D).visible = mast_cut
	var tiles := world.tiled_loader
	if mast_cut:
		tiles.remove_runtime_group("summit_mast")
	elif not tiles.has_group("summit_mast"):
		var cells: Array[Vector2i] = []
		for cell: Array in data["mast_gap"]:
			cells.append(Vector2i(int(cell[0]), int(cell[1])))
		tiles.add_runtime_group("summit_mast", cells)

func _cell(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / 8.0), floori(at.y / 8.0))

func _index(at: Vector2) -> int:
	var cell := _cell(at) - _cells.position
	if cell.x < 0 or cell.y < 0 or cell.x >= _cells.size.x or cell.y >= _cells.size.y:
		return -1
	return cell.y * _cells.size.x + cell.x

## The ground's height at `at` (0 where there is no ground to stand on).
func height_at(at: Vector2) -> int:
	var i := _index(at)
	return int(data["height"][i]) if i >= 0 else 0

## True where the lava is at this stage (the fallen mast bridges it).
func lava_at(at: Vector2) -> bool:
	var i := _index(at)
	if i < 0 or stage < 2:
		return false
	var level := int(data["lava"][i])
	if level == 0 or level > stage:
		return false
	if mast_cut:
		var cell := _cell(at)
		for c: Array in data["mast"]:
			if int(c[0]) == cell.x and int(c[1]) == cell.y:
				return false
	return true

func in_throat(at: Vector2) -> bool:
	var c := Vector2(data["throat"]["c"][0], data["throat"]["c"][1])
	var r := Vector2(data["throat"]["r"][0], data["throat"]["r"][1])
	return ((at - c) / r).length() < 1.0

## Everyone the terrace acts on: the MC's body, the companions in the fight,
## the KUD still fighting and Gregorio (with `all`, the surrendered and Olgra too).
func _bodies(all: bool = false) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var candidates: Array = [world.player, actor("donat"), actor("opto")]
	if all:
		candidates.append(actor("olgra"))
	for id: String in kud:
		if all or not surrendered.has(id):
			candidates.append(kud[id])
	candidates.append(gregorio)
	for body: Variant in candidates:
		if is_instance_valid(body) and (body as Node2D).visible and world.area((body as Node2D).global_position) == "ky_summit" and not _fallen.has((body as Node2D).get_instance_id()):
			out.append(body as Node2D)
	return out

func _never_falls(body: Node2D) -> bool:
	return body is KudStipki or body == gregorio or (body is RaidSoldier and OathSeal.holds(body))

## Reads the hit meta (GameState.note_hit) and drops, slides or burns whoever
## a hit pushed off their ground.
func _step_hits() -> void:
	for body in _bodies():
		if not body.has_meta(GameState.HIT_FROM_META):
			continue
		var from: Vector2 = body.get_meta(GameState.HIT_FROM_META)
		body.remove_meta(GameState.HIT_FROM_META)
		var push := body.global_position - from
		if push.length() < 0.5 or _never_falls(body):
			continue
		var to := body.global_position + push.normalized() * float(data["push_reach"])
		if lava_at(to):
			_burn(body)
		elif stage == 1 and in_throat(to):
			_down_the_throat(body)
		elif stage < 3 and to.distance_to(point("ks_notch")) < NOTCH_REACH:
			_land(body, world._walkable(point("ks_notch_land")), "Down the Notch, onto the Quarry Ledge.")
		else:
			var here := height_at(body.global_position)
			var there := height_at(to)
			if here > 0 and there > 0 and here - there > int(data["fall_min"]) and world.tiled_loader.is_walkable_position(to):
				_land(body, to, "Off the edge, down a tier.")

## Anyone standing on the lava (a flight or a leap can end there) burns and is put back on safe ground.
func _step_lava() -> void:
	if stage < 2:
		return
	for body in _bodies(true):
		if body.has_method("flying") and body.call("flying"):
			continue
		if body is RaidSoldier and (body as RaidSoldier).leaping():
			continue
		if lava_at(body.global_position):
			_burn(body)

func _burn(body: Node2D) -> void:
	_put_on_safe(body)
	if body.has_method("take_damage") and not (body is KudFighter and surrendered.has(_kud_id(body))):
		body.call("take_damage", int(data["lava_damage"]), Vector2.ZERO)
	if body == world.controlled_actor():
		GameState.notify("The lava! Back onto the stone.")

func _kud_id(body: Node2D) -> String:
	for id: String in kud:
		if kud[id] == body:
			return id
	return ""

func _put_on_safe(body: Node2D) -> void:
	var to := _safe_near(body.global_position)
	if body is RaidSoldier:
		(body as RaidSoldier).place(to)
	else:
		body.global_position = to
	if body is CharacterBody2D:
		(body as CharacterBody2D).velocity = Vector2.ZERO

## The nearest open, lava-free cell to `at`.
func _safe_near(at: Vector2) -> Vector2:
	var tiles := world.tiled_loader
	var near := tiles.nearest_walkable_position(at)
	if near.is_finite() and not lava_at(near):
		return near
	var best := point("ks_stair_at")
	var best_d := INF
	var cols := _cells.size.x
	var heights: Array = data["height"]
	for i in heights.size():
		if int(heights[i]) == 0:
			continue
		var p := Vector2((_cells.position.x + i % cols) * 8 + 4, (_cells.position.y + i / cols) * 8 + 4)
		var d := p.distance_squared_to(at)
		if d < best_d and tiles.is_walkable_position(p) and not lava_at(p):
			best = p
			best_d = d
	return best

func _land(body: Node2D, to: Vector2, notice: String) -> void:
	if body is RaidSoldier:
		(body as RaidSoldier).place(to)
	else:
		body.global_position = to
	if body is CharacterBody2D:
		(body as CharacterBody2D).velocity = Vector2.ZERO
	if body == world.controlled_actor():
		GameState.notify(notice)
	if body.has_method("take_damage"):
		body.call("take_damage", PhoenixCrater.FALL_DAMAGE, Vector2.ZERO)

## Down the throat to the great hall floor, at the same place relative to its
## crater. The body the player is in walks back up; anyone else is back at the
## top of the Oath Stair after CLIMB_SECONDS.
func _down_the_throat(body: Node2D) -> void:
	var c := Vector2(data["throat"]["c"][0], data["throat"]["c"][1])
	var r := Vector2(data["throat"]["r"][0], data["throat"]["r"][1])
	var off := (body.global_position - c) / r
	var hall := world.area_rects["ky_hall"] as Rect2
	var to := world._walkable(hall.position + (PhoenixCrater.crater_centre("ky_hall") + off * PhoenixCrater.crater_radii("ky_hall")) * PhoenixStorm.ROOM_SCALE)
	if body == world.controlled_actor():
		_land(body, to, "Down the throat, onto the great hall floor. Back up through the chapel and the Oath Stair.")
		world.refresh_camera()
		var ui := world._ui()
		if ui != null:
			ui.refresh_location()
		return
	_fallen[body.get_instance_id()] = [body, CLIMB_SECONDS, (body as CollisionObject2D).collision_layer if body is CollisionObject2D else 0]
	body.visible = false
	if body is CollisionObject2D:
		(body as CollisionObject2D).collision_layer = 0
	body.remove_from_group("damageable")
	body.remove_from_group("party_target")
	body.set_physics_process(false)
	if body.has_method("take_damage"):
		body.call("take_damage", PhoenixCrater.FALL_DAMAGE, Vector2.ZERO)

func _step_fallen(delta: float) -> void:
	for key: int in _fallen.keys():
		var entry: Array = _fallen[key]
		var body: Variant = entry[0]
		if not is_instance_valid(body):
			_fallen.erase(key)
			continue
		entry[1] = float(entry[1]) - delta
		if float(entry[1]) > 0.0:
			continue
		_fallen.erase(key)
		var who := body as Node2D
		who.visible = true
		who.set_physics_process(not _scene_on)
		if who is CollisionObject2D:
			(who as CollisionObject2D).collision_layer = int(entry[2])
		if who is KudFighter:
			who.add_to_group("damageable")
		elif who is RaidSoldier and not (who as RaidSoldier).down:
			who.add_to_group("party_target")
		var at := world._walkable(point("ks_stair_at"))
		if who is RaidSoldier:
			(who as RaidSoldier).place(at)
		else:
			who.global_position = at

# ---------- the stones, the bell and the fire ----------

func _raise_stone(stone: OathStone) -> void:
	var info: Dictionary = data["props"]["stone"]
	stone.sprite.texture = load(ART + String(info["art"])) as Texture2D
	stone.sprite.centered = false
	stone.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stone.sprite.scale = Vector2(SCALE, SCALE)
	stone.sprite.offset = -Vector2(info["foot"][0], info["foot"][1])
	if not stone.is_in_group("damageable"):
		stone.add_to_group("damageable")
	var cells: Array[Vector2i] = []
	var foot := _cell(stone.position)
	for dx in [-1, 0, 1]:
		cells.append(foot + Vector2i(dx, 0))
	world.tiled_loader.remove_runtime_group(stone.group)
	world.tiled_loader.add_runtime_group(stone.group, cells)

func break_stone(stone: OathStone) -> void:
	var info: Dictionary = data["props"]["stone_broken"]
	stone.sprite.texture = load(ART + String(info["art"])) as Texture2D
	stone.sprite.offset = -Vector2(info["foot"][0], info["foot"][1])
	stone.remove_from_group("damageable")
	stone.z_index = -8
	world.tiled_loader.remove_runtime_group(stone.group)

## The bell on the knoll's top, cut loose: it rolls down the knoll and across
## the ring into the throat, and knocks over whoever it meets.
func cut_bell() -> void:
	if bell_used:
		return
	bell_used = true
	var bell := _props["bell"] as Sprite2D
	var path: Array = data["bell_path"]
	var hit := {}
	_bell_tween = create_tween()
	var rolling := create_tween()
	rolling.tween_method(func(_t: float) -> void: _bell_rolls(bell, hit), 0.0, 1.0, BELL_SECONDS)
	var legs := path.size() - 1
	for k in range(1, path.size()):
		_bell_tween.tween_property(bell, "position", Vector2(path[k][0], path[k][1]), BELL_SECONDS / legs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if k == 1 else Tween.EASE_IN_OUT)
	_bell_tween.tween_property(bell, "scale", Vector2(0.2, 0.2), 0.4)
	_bell_tween.parallel().tween_property(bell, "modulate:a", 0.0, 0.4)
	_bell_tween.tween_callback(func() -> void: bell.visible = false)

func _bell_rolls(bell: Sprite2D, hit: Dictionary) -> void:
	bell.z_index = 100 + int(bell.position.y)
	bell.rotation += 0.25
	for body in _bodies():
		if hit.has(body.get_instance_id()) or body.global_position.distance_to(bell.position) > BELL_REACH:
			continue
		hit[body.get_instance_id()] = true
		if body.has_method("take_damage"):
			body.call("take_damage", BELL_DAMAGE, bell.position - Vector2(0, 4))

## The Phoenix Fire tipped off its stand: it rolls down the pulpit stair and
## leaves burning coals on the tiers.
func tip_fire() -> void:
	if fire_used:
		return
	fire_used = true
	var fire := _props["fire"] as Sprite2D
	var pulpit := point("ks_pulpit")
	var stops: Array[Vector2] = [pulpit + Vector2(0, 30), pulpit + Vector2(-14, 80), pulpit + Vector2(10, 130)]
	var tween := create_tween()
	for k in stops.size():
		var at := world._walkable(stops[k])
		tween.tween_property(fire, "position", at, FIRE_SECONDS / stops.size()).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void: _coal(at))
	tween.tween_property(fire, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func() -> void: fire.visible = false)

func _coal(at: Vector2) -> void:
	var coal := _prop("coals", at, -8)
	coal.set_meta("left", COAL_SECONDS)
	_coals.append(coal)

func _step_coals(delta: float) -> void:
	if _coals.is_empty():
		return
	_coal_tick -= delta
	var burn := _coal_tick <= 0.0
	if burn:
		_coal_tick = COAL_TICK
	for coal in _coals.duplicate():
		var left := float(coal.get_meta("left")) - delta
		coal.set_meta("left", left)
		coal.modulate.a = clampf(left / 2.0, 0.0, 1.0)
		if left <= 0.0:
			_coals.erase(coal)
			coal.queue_free()
			continue
		if burn:
			for body in _bodies():
				if body.global_position.distance_to(coal.position) <= COAL_REACH and body.has_method("take_damage"):
					body.call("take_damage", COAL_DAMAGE, Vector2.ZERO)

# ---------- the places ----------

## Handles a spot of the summit (PhoenixWorld.SPOTS). True when it did something.
func use_spot(id: String) -> bool:
	match id:
		"kghr_oath_stair":
			if not open() and not world.has_flag("summit_stair"):
				world._tell("", "A narrow stair into the wall behind the altar, closed with a grille. Through it, a long way up, the glow of the sky.")
				return true
			if fighting():
				# Back up after a fall down the throat: only the body the player is in.
				_move_solo(point("ks_stair_at"))
				return true
			if not world.has_flag("summit_done"):
				climb()
				return true
			return false
		"ks_stair", "ksh_robing", "ksr_robing", "ksr_up", "ks_hatch":
			if fighting():
				GameState.notify("Not now: the fight is on the terrace." if id == "ks_stair" else "Not now.")
				return true
			return false
		"ks_ladder_top", "ks_ladder_low":
			if fighting():
				_move_solo(point(String(PhoenixWorld.LINKS[id])))
				return true
			return false
		"ks_bell":
			if bell_used:
				world._tell("", "The bell's empty frame. The bell is somewhere down the throat.")
			elif fighting() and step != "arrival":
				cut_bell()
			else:
				world._tell("", "The school bell, hung in its frame on the knoll's top. It rang them up the stair every oath day.")
			return true
		"ks_fire":
			if fire_used:
				world._tell("", "The Phoenix Fire's stand, empty and scorched.")
			elif fighting() and step != "arrival":
				tip_fire()
			else:
				world._tell("", "The Phoenix Fire, the school's flame, in its iron basket on the Crown.")
			return true
	return false

## Through a link during the fight only the body the player is in goes.
func _move_solo(to: Vector2) -> void:
	var body := world.controlled_actor()
	var at := world._walkable(to)
	if body is RaidSoldier:
		(body as RaidSoldier).place(at)
	else:
		body.global_position = at
		GameState.remember_player_position(at)
	body.velocity = Vector2.ZERO
	world.refresh_camera()
	var ui := world._ui()
	if ui != null:
		ui.refresh_location()

## Who to look at while `speaker` talks (PhoenixWorld._line).
func focus(speaker: String) -> Node2D:
	match speaker:
		"Gregorio":
			return actor("gregorio")
		"Malko", "Bojko", "Štipki":
			return actor(speaker.to_lower().replace("š", "s"))
		"Luka":
			return _kids[0] if _kids[0].visible else null
	return null
