class_name GregorioSummitFighter
extends GregorioFighter

## Gregorio against the MC, Donat and Opto on the volcano top (the Oath
## Terrace above KinderYouth), the last fight of the Breecia chapter. He goes
## for the nearest of them (going_for); the Banishing sword only for the MC. He uses his whole kit
## here (user, 2026-11-29). The fight controller (KySummit) calls set_stage(2)
## below half health and set_stage(3) at about a quarter; health_share() and
## health_share_changed tell it where he is.
##
## Every stage:
## - Halberd sweep: a faint red half circle fills for SWEEP_WINDUP seconds,
##   then the halberd sweeps it for SWEEP_DAMAGE. Then SWEEP_OPEN seconds open.
## - Halberd thrust and Golden Boots, as in GregorioFighter and with the same
##   damage (THRUST_DAMAGE, SLAM_DAMAGE); after each, THRUST_OPEN or LAND_OPEN.
## - Ground Wave (Glitching III, red and white): a dashed red line runs from
##   him through the MC for WAVE_WARN seconds, then a crack runs along it
##   through the floor, under walls and props, and hits once for WAVE_DAMAGE.
## - Ground Wall: a red outline shows WALL_CELLS tiles just behind the MC for
##   WALL_WARN seconds, then the floor lifts there (GroundGlitch.wall) for
##   WALL_SECONDS, so the MC cannot back away from the halberd.
## Stage 2 and later:
## - Fireball rod: he raises the rod, three red rings mark where the
##   fireballs will land (on the MC, where the MC is going, and beside him),
##   then three fireballs are lobbed at them one after another. Each hits whoever
##   is in its ring for FIREBALL_DAMAGE and leaves a burning patch for
##   BURN_SECONDS that hurts BURN_DAMAGE every BURN_TICK.
## - drive_rod(point): the scene's moment: he flies to the pulpit and drives
##   the Glitching Rod into it.
## Stage 3 (the scene calls these in order):
## - draw_banishing_sword(): the sword replaces the halberd. Its swing has a
##   long lavender wind-up (BANISH_WINDUP). When it lands on the MC, nothing
##   happens to him, because he is a Brine; `banishing_landed` is emitted and
##   Gregorio stands and stares at the sword (waiting_for_scene) until the
##   scene calls draw_brine_cutter() or hold_for_scene(false).
## - draw_brine_cutter(): the Bottomless Pocket gag once more (a wrong item
##   first, put back with dignity), then the Brine Cutter. Its slash
##   (CUTTER_REACH, CUTTER_DAMAGE) takes CUTTER_DRAIN_SHARE of the MC's glitch
##   meter maximum and halves the meter's refill for CUTTER_SLOW_SECONDS; a new
##   hit restarts that time (Player.drain_glitch, Player.slow_glitch_refill).
##
## Istrator armor prototype, the obsidian plate with red seams he wears under
## his mantle the whole fight (SUMMIT_ART; elsewhere in the game he wears no
## armour): outside his
## openings the plate turns most of a blow and he takes guard_share() of it,
## with a gold flash, as Dvornik's plate does. His openings: the SWEEP_OPEN,
## THRUST_OPEN, LAND_OPEN, WAVE_OPEN, WALL_OPEN, FIREBALL_OPEN, CUTTER_OPEN
## and BANISH_OPEN pauses after his moves, the Banishing sword's wind-up, the
## wrong items from the pocket, and the pause after a plate cracks. While open
## he is dimmed. A Phase Strike (GameData.phased_blow) goes through the plate.
## At each quarter of his health a plate cracks off (an obsidian piece falls to
## the floor and one plate edge at his shoulders or hem goes), he stops for CRACK_PAUSE, and
## the plate turns a little less from then on (GUARD_SHARES).
##
## Glitching evade, on in every stage: he reads each blow with read_chance
## (SUMMIT_READ_CHANCE, lower than the 0.85 of his training bout) and,
## if read, phases for EVADE_SECONDS, with EVADE_COOLDOWN between evades and
## one roll per attack (READ_HOLD). Blows with a wind-up he reads EVADE_LEAD
## seconds ahead, as in training; the MC's sword and arrows have none, so he
## reads them as they arrive. As in training he cannot evade while he draws
## from the pocket or flies.
## A Ground Trap holds him only GLITCH.trap_boss_seconds, as it does the
## other bosses.
##
## At 0 health he goes down on one knee and `beaten` is emitted.
## hold_for_scene(true) stops him for a scene; clear_effects() takes the
## warnings, fireballs and burning patches away.
## stamp_oath_seal(body) is the Oath Seal from the pocket (OathSeal).

signal stage_changed(stage: int)
signal health_share_changed(share: float)
signal plate_cracked(cracks: int)
signal banishing_landed(on: Node2D)
signal rod_driven(at: Vector2)
signal item_drawn(item: String)
signal beaten

## Lower than Dvornik (1400) and Nikola (1200) although he is the strongest
## fighter so far: his glitch evade reads 60% of attacks and the plate lets
## through 20-50% outside his openings, so 900 health lasts longer than it
## looks. It is spread over three stages.
const SUMMIT_HEALTH := 900
## The share of blows his glitch evade reads on the summit. The squad of four
## could not get him below half with the 0.85 of his training bout.
const SUMMIT_READ_CHANCE := 0.6
## On the summit the halberd sweep is 45 and the thrust is 75. The Golden
## Boots stay at the 70 damage they use in his training bout. The halberd
## sweep's warning is as long as a KUD fighter's melee warning.
const SUMMIT_SWEEP_DAMAGE := 45
const SUMMIT_THRUST_DAMAGE := 75
const SWEEP_WINDUP := 0.3
## How long each opening after a move lasts.
const SWEEP_OPEN := 0.5
const THRUST_OPEN := 0.7
const LAND_OPEN := 0.8
const WAVE_OPEN := 0.6
const WALL_OPEN := 0.4
const FIREBALL_OPEN := 0.8
const CUTTER_OPEN := 0.45
const BANISH_OPEN := 1.2
## His Ground Wave: as wide and as fast as the MC's (GLITCH.wave_half_width,
## wave_speed), 210 px long so it crosses the terrace without reaching the
## lower tiers. 46 damage: above the line and leap attacks of earlier bosses
## (Bojko's charge 40, Nikola's swoop 38, Malko's jump 43).
const WAVE_DAMAGE := 46
const WAVE_LENGTH := 210.0
const WAVE_WARN := 0.5
const WAVE_MIN := 50.0
## The MC's own cooldowns for the same moves (GameData.GLITCH).
const WAVE_COOLDOWN := 6.0
const WALL_COOLDOWN := 9.0
## His wall is wider and shorter-lived than the MC's (3 tiles, 4 s): it is
## there to cut off a retreat, not to hide behind.
const WALL_CELLS := 5
const WALL_SECONDS := 3.5
const WALL_WARN := 0.35
## The wall's middle stands this far behind the MC, seen from Gregorio.
const WALL_BEHIND := 22.0
const WALL_MIN := 40.0
const WALL_MAX := 120.0
## Fireballs: three per lob, after the rod is raised for FIREBALL_WINDUP, one
## every FIREBALL_GAP, each FIREBALL_FLIGHT in the air.
const FIREBALL_COUNT := 3
const FIREBALL_WINDUP := 0.6
const FIREBALL_GAP := 0.2
const FIREBALL_FLIGHT := 0.8
const FIREBALL_RADIUS := 16.0
## 48 damage each: above Nikola's thrown stall (44), below Malko's thrown trees
## (67), the lobbed blows of earlier bosses with a mark where they land.
const FIREBALL_DAMAGE := 48
const FIREBALL_COOLDOWN := 7.5
const FIREBALL_MIN := 60.0
const FIREBALL_MAX := 220.0
## The side fireball lands this far beside the MC.
const FIREBALL_SIDE := 34.0
## The burning patch: 8 every half second for 2 seconds, at most 32 to one
## who stands in it the whole time.
const BURN_SECONDS := 2.0
const BURN_RADIUS := 15.0
const BURN_TICK := 0.5
const BURN_DAMAGE := 8
## The Banishing sword: a long blade, a long wind-up.
const BANISH_REACH := 52.0
const BANISH_WINDUP := 1.5
## The Brine Cutter stays at 60 damage even though the summit halberd sweep
## is 45. It is shorter than the halberd and a little faster.
const CUTTER_REACH := 38.0
const CUTTER_DAMAGE := 60
const CUTTER_WINDUP := 0.25
const CUTTER_COOLDOWN := 0.7
## What a Brine Cutter hit does to the MC's glitch meter (user, 2026-11-29):
## a quarter of its maximum, and half the refill for 6 s.
const CUTTER_DRAIN_SHARE := 0.25
const CUTTER_REFILL_SHARE := 0.5
const CUTTER_SLOW_SECONDS := 6.0
## He looks again for the nearest of the MC's side every TARGET_RECHECK
## seconds, and turns to another only when it is TARGET_SWITCH px nearer,
## so he does not turn back and forth between two at the same distance.
const TARGET_RECHECK := 0.5
const TARGET_SWITCH := 24.0
## The share of a blow he takes outside his openings, by plates cracked off
## (0 to 3): Dvornik's 0.2 at first, a little more after each crack.
const GUARD_SHARES := [0.2, 0.3, 0.4, 0.5]
const CRACK_PAUSE := 0.7
const CRACK_LINES := ["A prototype. It was never meant to last.", "Plates can be replaced. You cannot.", "Lighter. Good."]
## Where the plate pieces fall from: the hem, the right
## shoulder, the left shoulder, in the order they crack off.
const PLATE_SPOTS := [Vector2(-3, -5), Vector2(4, -13), Vector2(-7, -13)]
const PLATE_LIE_SECONDS := 8.0
## His summit sprite and the colours of its obsidian plate, from
## tools/create_gregorio_summit_armour.py (option E of
## art/concepts/gregorio_armour_concept.png, picked 2026-12-13). Same size as
## GregorioFighter.ART, so the sprite offset and the weapons stay where they were.
const SUMMIT_ART := "res://assets/art/phoenix/gregorio_summit.png"
const SUMMIT_PLATE_ART := "res://assets/art/phoenix/gregorio_summit_plate.png"
const PLATE_OBSIDIAN := Color("362e40")
const PLATE_SHEEN := Color("605684")
const PLATE_SEAM := Color("c4282c")
const OPEN_TINT := Color(0.72, 0.72, 0.86)
const LAVENDER := Color(0.77, 0.66, 1.0)
const WARN_RED := Color(1.0, 0.3, 0.25)
const ITEM_ART := {
	"banishing_sword": "res://assets/art/phoenix/banishing_sword.png",
	"brine_cutter": "res://assets/art/phoenix/ks_brine_cutter.png",
	"fireball_rod": "res://assets/art/phoenix/fireball_rod.png",
	"glitching_rod": "res://assets/art/phoenix/glitching_rod.png",
	"oath_seal": OathSeal.ART,
}
## The weapons a pocket draw can end with; anything else is an item he uses
## and puts away (the Oath Seal).
const WEAPONS := ["halberd", "banishing_sword", "brine_cutter"]
const NOTHING_HAPPENS := "...nothing happens."

## 1, 2 or 3 (set_stage).
var stage := 1
## Whom fight() was given (the MC, or Donat or Opto while the MC is away);
## he fights it and everyone in fighters(). Gregorio fights the MC
## and whoever stands with him ("party_target": Donat and Opto on the
## volcano top) and goes for the nearest of them (going_for).
var foe: Node2D
## The one he goes for now. The Banishing sword goes only for the MC.
var going_for: Node2D
var _retarget_left := 0.0
## The weapon in his hand: "", "halberd", "banishing_sword" or "brine_cutter".
var weapon_out := ""
## Plates cracked off so far: 0 to 3.
var cracks := 0
## Blows the plate has turned.
var guarded_hits := 0
## True after the Banishing sword has landed on the MC.
var banishing_tried := false
## True while he stands and waits for a scene (hold_for_scene, or the stare
## after the Banishing sword).
var waiting_for_scene := false
## Counts for the smoke test.
var waves := 0
var walls := 0
var lobs := 0
var cutter_hits := 0
var last_wall: GroundGlitch
## The move under way: "", "sweep", "cutter", "banish", "wave", "wall",
## "fireballs" or "crack"; and the seconds left of its warning.
var _move := ""
var _move_left := 0.0
var _move_aim := Vector2.RIGHT
var _move_spot := Vector2.ZERO
var _open_left := 0.0
var _crack_pending := false
var _wave_wait := 2.0
var _wall_wait := 4.0
var _fireball_wait := 2.0
var _trapped_for := 0.0
var _scripted := false
var _warning: Node2D
var _fireball_spots: Array[Vector2] = []
var _fireballs_left := 0
var _weapon_sprite: Sprite2D
var _item_view: Sprite2D
var _pocket_final := "halberd"
var _plate_edges: PlateEdges
var _effects: Array[Node] = []

func setup(position_in_world: Vector2, world: GameWorld) -> void:
	super.setup(position_in_world, world)
	_sprite.texture = load(SUMMIT_ART) as Texture2D
	max_health = SUMMIT_HEALTH
	health = SUMMIT_HEALTH
	_full_max_health = SUMMIT_HEALTH
	read_chance = SUMMIT_READ_CHANCE
	strike_damage = SUMMIT_SWEEP_DAMAGE
	# Like an enemy: the MC's arrows hit him (layer 8) and he walks into walls.
	collision_layer = 8
	collision_mask = 1 | 16
	_plate_edges = PlateEdges.new()
	_plate_edges.z_index = 1
	add_child(_plate_edges)
	_weapon_sprite = Sprite2D.new()
	_weapon_sprite.name = "SummitWeapon"
	_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_sprite.z_index = 2
	_weapon_sprite.visible = false
	add_child(_weapon_sprite)
	_refresh_health_bar()

func _ready() -> void:
	super._ready()
	# The MC's blows, arrows and Glitching III find their targets in
	# "damageable"; the hackers look for theirs in "party_target".
	remove_from_group("party_target")
	remove_from_group("raid_soldier")
	add_to_group("damageable")
	add_to_group("gregorio_summit")

## Starts the fight against `target` (the MC).
func fight(target: Node2D) -> void:
	foe = target
	_scripted = false
	waiting_for_scene = false

## Sets the stage (1, 2 or 3) and what he fights with in it.
func set_stage(n: int) -> void:
	n = clampi(n, 1, 3)
	if n == stage:
		return
	stage = n
	if stage >= 2:
		# The rod comes out soon after the stage starts.
		_fireball_wait = minf(_fireball_wait, 1.5)
	stage_changed.emit(stage)

## His health as a share of the full: 1.0 down to 0.0.
func health_share() -> float:
	return float(health) / float(max_health)

## The share of a blow he takes while the plate covers him.
func guard_share() -> float:
	return float(GUARD_SHARES[clampi(cracks, 0, GUARD_SHARES.size() - 1)])

## True in his openings, when blows land on him in full.
func is_open() -> bool:
	if down:
		return false
	if _open_left > 0.0 or _move == "crack" or _move == "banish":
		return true
	return drawing() and pocket_item() in POCKET_ITEMS

## Stops him (true) for a scene, or lets him fight again (false). A move in
## its warning is called off; a flight already under way lands.
func hold_for_scene(on: bool) -> void:
	_scripted = on
	waiting_for_scene = on
	if on:
		_cancel_move()
		velocity = Vector2.ZERO

# ---------- the Bottomless Pocket ----------

func pocket_draw(with_wrong := true) -> void:
	pocket_draw_item("halberd", with_wrong)

## Reaches into the pocket for `item` ("halberd", "banishing_sword",
## "brine_cutter", "oath_seal", ...). With `with_wrong` a wrong item comes out
## first (pocket_queue, or one at random) and is put back with dignity.
## item_drawn(item) is emitted when it is out.
func pocket_draw_item(item: String, with_wrong := true) -> void:
	if drawing() or down:
		return
	_cancel_move()
	_pocket_items.clear()
	if with_wrong:
		if pocket_queue.is_empty():
			_pocket_items.append(POCKET_ITEMS[_rng.randi_range(0, POCKET_ITEMS.size() - 1)])
		else:
			_pocket_items.append_array(pocket_queue)
			pocket_queue.clear()
	_pocket_items.append(item)
	_pocket_final = item
	if item in WEAPONS:
		_equip("")
	velocity = Vector2.ZERO
	_next_pocket_item()

func _next_pocket_item() -> void:
	if is_instance_valid(_pocket_view):
		_pocket_view.queue_free()
	if is_instance_valid(_item_view):
		_item_view.queue_free()
	if _pocket_items.is_empty():
		_pocket_left = 0.0
		_pocket_showing = ""
		if _pocket_final in WEAPONS:
			_equip(_pocket_final)
		pocket_done.emit()
		item_drawn.emit(_pocket_final)
		return
	_pocket_showing = _pocket_items.pop_front()
	if ITEM_ART.has(_pocket_showing):
		_item_view = Sprite2D.new()
		_item_view.texture = load(String(ITEM_ART[_pocket_showing])) as Texture2D
		_item_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_item_view.position = Vector2(10, -28)
		_item_view.z_index = 5
		add_child(_item_view)
	else:
		_pocket_view = PocketItem.new()
		_pocket_view.item = _pocket_showing
		_pocket_view.position = Vector2(10, -24)
		_pocket_view.z_index = 5
		add_child(_pocket_view)
	if _pocket_showing in POCKET_ITEMS:
		_pocket_left = POCKET_ITEM_SECONDS
		shout(String(POCKET_LINES.get(_pocket_showing, "")))
	else:
		_pocket_left = POCKET_HALBERD_SECONDS

## Puts `item` in his hand ("" for none) without a draw.
func _equip(item: String) -> void:
	weapon_out = item
	halberd_out = item != ""
	_gear.visible = item == "halberd"
	_weapon_sprite.visible = ITEM_ART.has(item)
	if _weapon_sprite.visible:
		_weapon_sprite.texture = load(String(ITEM_ART[item])) as Texture2D
		_rest_weapon()

func _rest_weapon() -> void:
	_weapon_sprite.position = Vector2(10, -16)
	_weapon_sprite.rotation = 0.35

## Stage 3: the Banishing sword in place of the halberd (no wrong item).
func draw_banishing_sword() -> void:
	waiting_for_scene = false
	_scripted = false
	pocket_draw_item("banishing_sword", false)

## Stage 3: the pocket gag once more, then the Brine Cutter. Awaitable: it
## returns when the Cutter is in his hand, and he fights on with it.
func draw_brine_cutter(with_wrong := true) -> void:
	waiting_for_scene = false
	_scripted = true
	pocket_draw_item("brine_cutter", with_wrong)
	if drawing():
		await item_drawn
	_scripted = false

## The Oath Seal from the pocket, stamped at `body`'s feet: returns the seal,
## which holds `body` until release(). Awaitable.
func stamp_oath_seal(body: Node2D) -> OathSeal:
	var before := weapon_out
	var was_scripted := _scripted
	_scripted = true
	facing = (body.global_position - global_position).normalized()
	pocket_draw_item("oath_seal", false)
	if drawing():
		await item_drawn
	# The seal flies from his hand to the feet.
	var flying_seal := Sprite2D.new()
	flying_seal.texture = load(String(ITEM_ART["oath_seal"])) as Texture2D
	flying_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flying_seal.z_index = 960
	get_parent().add_child(flying_seal)
	flying_seal.global_position = global_position + Vector2(10, -24)
	var tween := flying_seal.create_tween()
	tween.tween_property(flying_seal, "global_position", body.global_position + OathSeal.SEAL_OFFSET + Vector2(0, -OathSeal.STAMP_HEIGHT), 0.3)
	await tween.finished
	flying_seal.queue_free()
	var seal := OathSeal.stamp(get_parent(), body)
	_equip(before)
	_scripted = was_scripted
	return seal

# ---------- the Glitching Rod ----------

## Flies to `point` (the pulpit) and drives the Glitching Rod into it. Returns
## the planted rod. Awaitable; rod_driven is emitted as it goes in.
func drive_rod(point: Vector2) -> Node2D:
	_scripted = true
	_cancel_move()
	if global_position.distance_to(point) > 16.0 and _take_off(point + Vector2(-10, 8)):
		while flying():
			await get_tree().physics_frame
	facing = (point - global_position).normalized() if global_position.distance_to(point) > 1.0 else Vector2.RIGHT
	var rod := Sprite2D.new()
	rod.name = "GlitchingRod"
	rod.texture = load(String(ITEM_ART["glitching_rod"])) as Texture2D
	rod.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rod.centered = false
	rod.offset = Vector2(-3, -25)
	get_parent().add_child(rod)
	rod.global_position = global_position + Vector2(8, -18)
	rod.z_index = z_index + 2
	# Raised high, then down into the stone.
	var tween := rod.create_tween()
	tween.tween_property(rod, "global_position", global_position + Vector2(8, -34), 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.25)
	tween.tween_property(rod, "global_position", point + Vector2(0, 6), 0.12).set_ease(Tween.EASE_IN)
	await tween.finished
	rod.z_index = 100 + int(point.y) + 6
	_burst(point, 18)
	rod_driven.emit(point)
	_scripted = false
	return rod

# ---------- each frame ----------

func _physics_process(delta: float) -> void:
	_thrust_cooldown = maxf(0.0, _thrust_cooldown - delta)
	_flight_cooldown = maxf(0.0, _flight_cooldown - delta)
	_evade_cooldown = maxf(0.0, _evade_cooldown - delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	_wave_wait = maxf(0.0, _wave_wait - delta)
	_wall_wait = maxf(0.0, _wall_wait - delta)
	_fireball_wait = maxf(0.0, _fireball_wait - delta)
	_read_hold = maxf(0.0, _read_hold - delta)
	if evading():
		_evade_left -= delta
		if _evade_left <= 0.0:
			_end_evade()
	if down:
		velocity = Vector2.ZERO
		return
	z_index = 100 + int(global_position.y) + (40 if flying() else 0)
	_break_trap(delta)
	_read_threats()
	if drawing():
		velocity = Vector2.ZERO
		_pocket_left -= delta
		if _pocket_left <= 0.0:
			_next_pocket_item()
		return
	if flying():
		_step_flight(delta)
		return
	if thrusting():
		_step_thrust(delta)
		if not thrusting():
			_open(THRUST_OPEN)
		return
	if _scripted or waiting_for_scene:
		velocity = Vector2.ZERO
		return
	if _move != "":
		_step_move(delta)
		return
	if _open_left > 0.0:
		velocity = Vector2.ZERO
		_open_left -= delta
		if _open_left <= 0.0:
			_close()
		return
	if _crack_pending:
		_start_crack()
		return
	_retarget_left -= delta
	var target := _mc() if weapon_out == "banishing_sword" else _pick_target()
	if target == null:
		velocity = Vector2.ZERO
		return
	if weapon_out == "":
		facing = (target.global_position - global_position).normalized()
		pocket_draw_item("halberd", draw_on_first_enemy)
		draw_on_first_enemy = false
		return
	_choose_move(target)

## The MC (the world's player, or fight()'s foe when it is a Player), while
## he can be fought. The Banishing sword goes for him alone, whoever fight()
## was last given.
func _mc() -> Node2D:
	var mc: Node2D = _world.player if _world != null else null
	if (mc == null or not is_instance_valid(mc)) and foe is Player:
		mc = foe
	if not _can_fight(mc):
		return null
	return mc

## Those he fights, while they can be fought: the MC, fight()'s foe, and
## everyone in "party_target" (Donat and Opto).
func fighters() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node in [_mc(), foe]:
		if node != null and _can_fight(node) and not found.has(node):
			found.append(node)
	for node in get_tree().get_nodes_in_group("party_target"):
		if not found.has(node) and _can_fight(node):
			found.append(node)
	return found

func _can_fight(node: Variant) -> bool:
	if node == null or not is_instance_valid(node) or node == self or not node is Node2D or not (node as Node2D).is_visible_in_tree():
		return false
	if not node.has_method("take_damage") or node.get("down") == true or OathSeal.holds(node):
		return false
	return not (node is Player and GameState.health <= 0)

## The nearest of fighters(), keeping going_for unless another is
## TARGET_SWITCH px nearer.
func _pick_target() -> Node2D:
	if _can_fight(going_for) and not OathSeal.holds(going_for) and _retarget_left > 0.0:
		return going_for
	_retarget_left = TARGET_RECHECK
	var best: Node2D
	var best_distance := INF
	for node in fighters():
		var distance := global_position.distance_to(node.global_position)
		if distance < best_distance:
			best = node
			best_distance = distance
	if _can_fight(going_for) and best != going_for and global_position.distance_to(going_for.global_position) - best_distance < TARGET_SWITCH:
		return going_for
	going_for = best
	return going_for

func _choose_move(target: Node2D) -> void:
	var offset := target.global_position - global_position
	var distance := offset.length()
	if distance > 0.5:
		facing = offset.normalized()
	if weapon_out == "banishing_sword":
		if distance <= BANISH_REACH - 6.0:
			_begin_move("banish", BANISH_WINDUP)
			return
		if _flight_cooldown <= 0.0 and distance > FLIGHT_MIN and distance <= FLIGHT_SIGHT:
			_take_off(target.global_position - facing * FLIGHT_LAND_SHORT)
			return
		_approach(target, BANISH_REACH)
		return
	var reach := CUTTER_REACH if weapon_out == "brine_cutter" else SWEEP_REACH
	if distance <= reach - 4.0 and _cooldown <= 0.0:
		if weapon_out == "brine_cutter":
			_begin_move("cutter", CUTTER_WINDUP)
		else:
			_begin_move("sweep", SWEEP_WINDUP)
		return
	if stage >= 2 and _fireball_wait <= 0.0 and distance >= FIREBALL_MIN and distance <= FIREBALL_MAX:
		_start_fireballs(target)
		return
	if _wave_wait <= 0.0 and distance >= WAVE_MIN and distance <= WAVE_LENGTH - 10.0:
		start_wave(target.global_position)
		return
	if _wall_wait <= 0.0 and distance >= WALL_MIN and distance <= WALL_MAX:
		start_wall(target.global_position)
		return
	if weapon_out == "halberd" and _thrust_cooldown <= 0.0 and distance >= THRUST_MIN and distance <= THRUST_REACH - 6.0 and _clear_to(target.global_position):
		_start_thrust(facing)
		return
	if _flight_cooldown <= 0.0 and distance > FLIGHT_MIN and distance <= FLIGHT_SIGHT:
		_take_off(target.global_position - facing * FLIGHT_LAND_SHORT)
		return
	_approach(target, reach)

func _approach(target: Node2D, reach: float) -> void:
	if global_position.distance_to(target.global_position) <= reach * 0.75:
		velocity = Vector2.ZERO
		return
	if _world != null and _world.tiled_loader != null:
		_walk_to(target.global_position, speed)
	else:
		velocity = (target.global_position - global_position).normalized() * speed
		move_and_slide()

# ---------- openings ----------

func _open(seconds: float) -> void:
	_clear_warning()
	_move = ""
	_open_left = maxf(_open_left, seconds)
	velocity = Vector2.ZERO
	_sprite.self_modulate = OPEN_TINT

func _close() -> void:
	_open_left = 0.0
	_sprite.self_modulate = Color.WHITE

# ---------- moves with a warning ----------

func _begin_move(kind: String, seconds: float) -> void:
	_move = kind
	_move_left = seconds
	_move_aim = facing
	velocity = Vector2.ZERO
	_clear_warning()
	match kind:
		"sweep":
			_warning = Wedge.make(self, facing, SWEEP_REACH, WARN_RED, seconds)
		"cutter":
			_warning = Wedge.make(self, facing, CUTTER_REACH, WARN_RED, seconds)
			_swing_pose(-0.9)
		"banish":
			_warning = Wedge.make(self, facing, BANISH_REACH, LAVENDER, seconds)
			_swing_pose(-1.6)
			shout("Banished.")
		"crack":
			_sprite.self_modulate = OPEN_TINT

func _step_move(delta: float) -> void:
	velocity = Vector2.ZERO
	_move_left -= delta
	if _move == "banish" and _weapon_sprite.visible:
		# The blade glows brighter as the swing comes.
		var t := 1.0 - clampf(_move_left / BANISH_WINDUP, 0.0, 1.0)
		_weapon_sprite.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.4, 2.0), t)
	if _move == "fireballs":
		_step_fireballs()
		return
	if _move_left > 0.0:
		return
	var kind := _move
	_move = ""
	_clear_warning()
	match kind:
		"sweep":
			_land_sweep(SWEEP_REACH, SUMMIT_SWEEP_DAMAGE, false)
			_cooldown = SWEEP_COOLDOWN
			_open(SWEEP_OPEN)
		"cutter":
			_land_sweep(CUTTER_REACH, CUTTER_DAMAGE, true)
			_cooldown = CUTTER_COOLDOWN
			_rest_weapon()
			_open(CUTTER_OPEN)
		"banish":
			_land_banish()
		"wave":
			_loose_wave()
			_open(WAVE_OPEN)
		"wall":
			_raise_wall()
			_open(WALL_OPEN)
		"crack":
			_close()

func _cancel_move() -> void:
	_clear_warning()
	_move = ""
	_fireballs_left = 0
	if _weapon_sprite != null and _weapon_sprite.visible:
		_rest_weapon()
		_weapon_sprite.modulate = Color.WHITE
	if is_instance_valid(_thrust_line):
		_thrust_line.queue_free()
	_thrust_windup = 0.0
	_thrust_out = 0.0

func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null

func _swing_pose(angle: float) -> void:
	if _weapon_sprite.visible:
		_weapon_sprite.position = Vector2(6, -22)
		_weapon_sprite.rotation = angle

## Bodies he fights that stand where `test(point)` is true. A body held by an
## Oath Seal is out of the fight.
func _foes_where(test: Callable) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node in fighters():
		if test.call(node.global_position):
			found.append(node)
	return found

## Hits `node` for `amount` from `from`; true when the blow cost it health.
func _hit(node: Node2D, amount: int, from: Vector2) -> bool:
	if node is Player:
		var before := GameState.health + GameState.potion_health
		node.take_damage(amount, from)
		return GameState.health + GameState.potion_health < before
	var health_before: Variant = node.get("health")
	node.take_damage(amount, from)
	return health_before == null or node.get("health") != health_before

func _land_sweep(reach: float, amount: int, cutter: bool) -> void:
	var at := global_position
	var arc := SlashArc.swing(get_parent(), at, _move_aim, reach, _left_first)
	if cutter and arc != null:
		arc.modulate = Color(0.8, 1.0, 0.95)
	_left_first = not _left_first
	for node in _foes_where(func(point: Vector2) -> bool: return SlashArc.hits(at, _move_aim, reach, point)):
		if _hit(node, amount, at) and cutter and node is Player:
			_cut_glitch(node as Player)

## A Brine Cutter hit: the meter loses a quarter of its maximum and refills at
## half speed for CUTTER_SLOW_SECONDS.
func _cut_glitch(player: Player) -> void:
	cutter_hits += 1
	player.drain_glitch(player.glitch_meter_max() * CUTTER_DRAIN_SHARE)
	player.slow_glitch_refill(CUTTER_REFILL_SHARE, CUTTER_SLOW_SECONDS)
	_burst(player.global_position + Vector2(0, -10), 8, [GroundGlitch.RED, Color(0.85, 1.0, 0.95)])

func _land_banish() -> void:
	var at := global_position
	var arc := SlashArc.swing(get_parent(), at, _move_aim, BANISH_REACH, _left_first)
	if arc != null:
		arc.modulate = LAVENDER
	_weapon_sprite.modulate = Color.WHITE
	_rest_weapon()
	var landed: Node2D = null
	# Aimed at the MC alone: it does nothing to anyone else in the swing.
	var mc := _mc()
	if mc is Player and not (mc as Player).is_phasing() and SlashArc.hits(at, _move_aim, BANISH_REACH, mc.global_position):
		landed = mc
	_open(BANISH_OPEN)
	if landed == null:
		return
	if not GameState.is_brine():
		# Banishing erases whoever it lands on; only a Brine is out of its reach.
		(landed as Player).take_banishing_hit()
		return
	banishing_tried = true
	_nothing_happens(landed)
	waiting_for_scene = true
	banishing_landed.emit(landed)

## The Banishing blade passes through the MC: a lavender flicker on him and
## the words over his head.
func _nothing_happens(body: Node2D) -> void:
	_burst(body.global_position + Vector2(0, -12), 10, [LAVENDER, Color(0.95, 0.92, 1.0)])
	var label := Label.new()
	label.text = NOTHING_HAPPENS
	label.size = Vector2(120, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", LAVENDER)
	label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.z_index = 980
	get_parent().add_child(label)
	label.global_position = body.global_position + Vector2(-60, -44)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 10.0, 1.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.6).set_delay(0.8)
	tween.tween_callback(label.queue_free)

# ---------- Glitching III: Ground Wave and Ground Wall ----------

## A red Ground Wave from him through `at`, after WAVE_WARN.
func start_wave(at: Vector2) -> void:
	var line := at - global_position
	_move_aim = line.normalized() if line.length() > 1.0 else facing
	facing = _move_aim
	_begin_move("wave", WAVE_WARN)
	_warning = DashedLine.make(self, Vector2(0, 0), _move_aim * WAVE_LENGTH)
	_wave_wait = WAVE_COOLDOWN

func _loose_wave() -> void:
	var wave := RedWave.new()
	wave.by = self
	wave.direction = _move_aim
	wave.length = WAVE_LENGTH
	wave.damage = WAVE_DAMAGE
	get_parent().add_child(wave)
	wave.global_position = global_position + _move_aim * 8.0
	_keep_effect(wave)
	waves += 1
	GlitchFx.phase(self, _sprite, 0.25, GlitchFx.BREECIA)

## A Ground Wall just behind `at` (seen from him), after WALL_WARN.
func start_wall(at: Vector2) -> void:
	var away := _cardinal(at - global_position)
	_move_aim = away
	facing = away
	_move_spot = at - away * (float(GameData.GLITCH.wall_distance) - WALL_BEHIND)
	_begin_move("wall", WALL_WARN)
	var tile := Vector2(_world.tiled_loader.tile_size) if _world != null and _world.tiled_loader != null else Vector2(16, 16)
	var cells := GroundGlitch.wall_cells_at(_move_spot, away, tile, WALL_CELLS)
	var outline := CellOutline.new()
	outline.cells = cells
	outline.tile = tile
	outline.z_index = 950
	get_parent().add_child(outline)
	_warning = outline
	_wall_wait = WALL_COOLDOWN

func _raise_wall() -> void:
	var loader: TiledLoader = _world.tiled_loader if _world != null else null
	last_wall = GroundGlitch.wall(get_parent(), _move_spot, _move_aim, loader, self, WALL_SECONDS, WALL_CELLS)
	_keep_effect(last_wall)
	walls += 1
	var rect := last_wall.wall_rect()
	for k in 3:
		_burst(rect.position + rect.size * Vector2(randf(), randf()), 6)
	GlitchFx.phase(self, _sprite, 0.25, GlitchFx.BREECIA)

func _cardinal(v: Vector2) -> Vector2:
	if v.length() < 0.5:
		return facing.round().normalized() if facing.round() != Vector2.ZERO else Vector2.RIGHT
	return Vector2(signf(v.x), 0) if absf(v.x) >= absf(v.y) else Vector2(0, signf(v.y))

# ---------- the fireball rod ----------

func _start_fireballs(target: Node2D) -> void:
	_move = "fireballs"
	_move_left = FIREBALL_WINDUP
	velocity = Vector2.ZERO
	_fireball_wait = FIREBALL_COOLDOWN
	lobs += 1
	var at := target.global_position
	var going := Vector2.ZERO
	if target is CharacterBody2D:
		going = (target as CharacterBody2D).velocity
	var side := (at - global_position).normalized().orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
	var ahead := at + going * 0.9 if going.length() > 10.0 else at - side * FIREBALL_SIDE
	_fireball_spots = [at, ahead, at + side * FIREBALL_SIDE]
	for i in _fireball_spots.size():
		_fireball_spots[i] = _floor_near(_fireball_spots[i])
	_fireballs_left = FIREBALL_COUNT
	# The rod is raised, and the rings show at once where the three will land.
	_equip_rod(true)
	for i in _fireball_spots.size():
		var spot := FireSpot.new()
		spot.by = self
		spot.wait = FIREBALL_WINDUP + i * FIREBALL_GAP
		spot.flight = FIREBALL_FLIGHT
		get_parent().add_child(spot)
		spot.global_position = _fireball_spots[i]
		spot.launch_from = global_position + Vector2(8, -30)
		_keep_effect(spot)

func _step_fireballs() -> void:
	if _move_left > 0.0:
		return
	_fireballs_left -= 1
	if _fireballs_left > 0:
		_move_left = FIREBALL_GAP
		return
	_move = ""
	_equip_rod(false)
	_open(FIREBALL_OPEN)

func _equip_rod(on: bool) -> void:
	var rod := get_node_or_null("FireballRod") as Sprite2D
	if on and rod == null:
		rod = Sprite2D.new()
		rod.name = "FireballRod"
		rod.texture = load(String(ITEM_ART["fireball_rod"])) as Texture2D
		rod.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rod.position = Vector2(-9, -30)
		rod.z_index = 3
		add_child(rod)
	elif not on and rod != null:
		rod.queue_free()

func _floor_near(point: Vector2) -> Vector2:
	if _world == null or _world.tiled_loader == null or _world.tiled_loader.is_walkable_position(point):
		return point
	var near := _world.tiled_loader.nearest_walkable_position(point)
	return near if near.is_finite() else point

## Where a fireball landed: hits whoever is in its ring.
func fireball_landed(at: Vector2) -> void:
	for node in _foes_where(func(point: Vector2) -> bool: return point.distance_to(at) <= FIREBALL_RADIUS):
		_hit(node, FIREBALL_DAMAGE, at)

## A tick of a burning patch at `at`.
func burn(at: Vector2) -> void:
	for node in _foes_where(func(point: Vector2) -> bool: return point.distance_to(at) <= BURN_RADIUS):
		_hit(node, BURN_DAMAGE, at)

# ---------- the halberd and the boots against the MC ----------

func _thrust_hits() -> void:
	var from := global_position
	var to := from + _thrust_direction * THRUST_REACH
	for node in _foes_where(func(point: Vector2) -> bool: return Geometry2D.get_closest_point_to_segment(point, from, to).distance_to(point) <= THRUST_WIDTH):
		_hit(node, SUMMIT_THRUST_DAMAGE, from)

func _land() -> void:
	_sprite.position = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height() + 2)
	_gear.position = Vector2.ZERO
	collision_layer = 8
	collision_mask = 1 | 16
	if is_instance_valid(_flight_shadow):
		_flight_shadow.queue_free()
	_flight_cooldown = FLIGHT_COOLDOWN
	_path_goal = Vector2.INF
	var ring := SlamRing.new()
	ring.global_position = global_position
	ring.radius = SLAM_RADIUS
	if get_parent() != null:
		get_parent().add_child(ring)
	if _scripted:
		return
	var at := global_position
	for node in _foes_where(func(point: Vector2) -> bool: return point.distance_to(at) <= SLAM_RADIUS):
		_hit(node, SLAM_DAMAGE, at)
	_open(LAND_OPEN)

func _strike(_target: Node2D) -> void:
	pass

## Seconds until a blow of his lands on `target`, INF if none is coming: what
## Donat's dodge reads of him (GameWorld.PARTY_FOE). Only blows under way
## count: the sweep, Cutter or Banishing wind-up when `target` is in the
## half circle, the thrust, the landing of a flight, a Ground Wave whose line
## runs through `target`, and a fireball whose ring `target` stands in.
func seconds_until_hit(target: Node2D) -> float:
	if target == null or down:
		return INF
	var soonest := INF
	var point := target.global_position
	if _move in ["sweep", "cutter", "banish"]:
		var reach := SWEEP_REACH if _move == "sweep" else (CUTTER_REACH if _move == "cutter" else BANISH_REACH)
		if SlashArc.hits(global_position, _move_aim, reach, point) and (_move != "banish" or target == _mc()):
			soonest = maxf(0.0, _move_left)
	if _thrust_windup > 0.0:
		var to := global_position + _thrust_direction * THRUST_REACH
		if Geometry2D.get_closest_point_to_segment(point, global_position, to).distance_to(point) <= THRUST_WIDTH:
			soonest = minf(soonest, _thrust_windup)
	if flying() and _flight_to.distance_to(point) <= SLAM_RADIUS:
		soonest = minf(soonest, _flight_left)
	if _move == "wave":
		var along := (point - global_position).dot(_move_aim)
		if along >= 0.0 and along <= WAVE_LENGTH and absf((point - global_position).dot(_move_aim.orthogonal())) <= float(GameData.GLITCH.wave_half_width) + GroundGlitch.BODY_RADIUS:
			soonest = minf(soonest, maxf(0.0, _move_left) + along / float(GameData.GLITCH.wave_speed))
	for node in _effects:
		if is_instance_valid(node) and node is FireSpot and not (node as FireSpot).landed and (node as FireSpot).global_position.distance_to(point) <= FIREBALL_RADIUS:
			var spot := node as FireSpot
			soonest = minf(soonest, maxf(0.0, spot.wait + spot.flight - spot._age))
	return soonest

# ---------- the plate, the evade and the trap ----------

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if down or amount <= 0 or flying() or evading():
		return
	var phased := GameData.phased_blow
	if _read_blow():
		return
	if not is_open() and not phased:
		amount = maxi(1, roundi(amount * guard_share()))
		_clang()
		guarded_hits += 1
	var before := health
	super.take_damage(amount, source_position)
	if health != before:
		health_share_changed.emit(health_share())
	if health > 0:
		_check_cracks()

## Seconds until the next blow he can see coming lands on him: an enemy's,
## as in training, or one from Donat or Opto when the computer moves them
## (RaidSoldier.seconds_until_hit). The player's own blows, in any body, he
## reads as they arrive (_read_blow).
func seconds_to_next_hit() -> float:
	var soonest := super.seconds_to_next_hit()
	for node in fighters():
		if node is RaidSoldier and not (node as RaidSoldier).controlled and global_position.distance_to(node.global_position) <= EVADE_SIGHT:
			soonest = minf(soonest, (node as RaidSoldier).seconds_until_hit(self))
	return soonest

## The training bout's read, for a blow that arrives with no warning: one
## roll per attack (READ_HOLD), and an evade when it is read and ready.
func _read_blow() -> bool:
	if evading() or flying() or drawing() or _evade_cooldown > 0.0:
		return false
	if _read_hold <= 0.0:
		_read_seen = _rng.randf() < read_chance
		_read_hold = READ_HOLD
	return _read_seen and glitch_evade()

func _end_evade() -> void:
	_evade_left = 0.0
	_evade_cooldown = EVADE_COOLDOWN
	if not down and not flying():
		collision_layer = 8

## A gold flash where a blow glances off the plate.
func _clang() -> void:
	if get_parent() == null:
		return
	var flash := Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(0, -4), Vector2(1, -1), Vector2(4, 0), Vector2(1, 1), Vector2(0, 4), Vector2(-1, 1), Vector2(-4, 0), Vector2(-1, -1)])
	flash.color = Color(1.0, 0.95, 0.6)
	flash.global_position = global_position + Vector2(_rng.randf_range(-5, 5), _rng.randf_range(-20, -8))
	flash.z_index = 950
	get_parent().add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.2)
	tween.tween_callback(flash.queue_free)

func _check_cracks() -> void:
	var now := 3 if health <= max_health / 4 else (2 if health <= max_health / 2 else (1 if health <= max_health * 3 / 4 else 0))
	while cracks < now:
		cracks += 1
		_drop_plate(cracks - 1)
		_plate_edges.left = 3 - cracks
		_plate_edges.queue_redraw()
		plate_cracked.emit(cracks)
		_crack_pending = true

## A plate piece falls off him and lies on the floor a while.
func _drop_plate(index: int) -> void:
	if get_parent() == null:
		return
	var from: Vector2 = global_position + PLATE_SPOTS[index % PLATE_SPOTS.size()]
	var plate := Sprite2D.new()
	plate.name = "KizaruPlate"
	plate.texture = load(SUMMIT_PLATE_ART) as Texture2D
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.add_to_group("kizaru_plate")
	get_parent().add_child(plate)
	plate.global_position = from
	var land := global_position + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(3, 9))
	plate.z_index = 99 + int(land.y)
	var tween := plate.create_tween()
	tween.tween_property(plate, "global_position", Vector2(lerpf(from.x, land.x, 0.5), from.y - 8.0), 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(plate, "global_position", land, 0.25).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(plate, "rotation", _rng.randf_range(-2.5, 2.5), 0.25)
	tween.tween_property(plate, "global_position", land + Vector2(0, -2), 0.06)
	tween.tween_property(plate, "global_position", land, 0.06)
	tween.tween_interval(PLATE_LIE_SECONDS)
	tween.tween_property(plate, "modulate:a", 0.0, 0.6)
	tween.tween_callback(plate.queue_free)
	_burst(from, 6, [PLATE_OBSIDIAN, PLATE_SHEEN, PLATE_SEAM])

func _start_crack() -> void:
	_crack_pending = false
	_cancel_move()
	_begin_move("crack", CRACK_PAUSE)
	shout(String(CRACK_LINES[clampi(cracks - 1, 0, CRACK_LINES.size() - 1)]))

## A Ground Trap holds him as long as it holds the other bosses.
func _break_trap(delta: float) -> void:
	if not is_in_group("ground_trapped"):
		_trapped_for = 0.0
		return
	_trapped_for += delta
	if _trapped_for < float(GameData.GLITCH.trap_boss_seconds):
		return
	_trapped_for = 0.0
	for node in get_tree().get_nodes_in_group("ground_trap"):
		var trap := node as GroundGlitch
		if trap != null and trap.holds(self):
			trap._release(get_instance_id())
	GlitchFx.phase(self, _sprite, 0.3, GlitchFx.BREECIA)

## At 0 health he goes down on one knee; the scene takes it from there.
func _fall() -> void:
	down = true
	velocity = Vector2.ZERO
	_cancel_move()
	_open_left = 0.0
	_sprite.self_modulate = Color(0.7, 0.7, 0.8)
	_sprite.position.y += 4.0
	_gear.visible = false
	beaten.emit()

## Notes an effect of his for clear_effects and seconds_until_hit, and
## drops the ones already gone.
func _keep_effect(node: Node) -> void:
	for i in range(_effects.size() - 1, -1, -1):
		if not is_instance_valid(_effects[i]):
			_effects.remove_at(i)
	_effects.append(node)

## Takes his warnings, fireballs and burning patches away (and a wall of his
## still standing).
func clear_effects() -> void:
	_cancel_move()
	for node in _effects:
		if is_instance_valid(node):
			if node is GroundGlitch and (node as GroundGlitch).standing():
				(node as GroundGlitch).crumble()
			elif not node is GroundGlitch:
				node.queue_free()
	_effects.clear()

## Red and white bits that spring out at `at` and fade.
func _burst(at: Vector2, count: int, colors: Array = [GroundGlitch.RED, GroundGlitch.WHITE]) -> void:
	if get_parent() == null:
		return
	for k in count:
		var bit := Polygon2D.new()
		bit.polygon = PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)])
		bit.color = colors[k % colors.size()]
		bit.z_index = 960
		get_parent().add_child(bit)
		bit.global_position = at
		var to := at + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-12, 6))
		var tween := bit.create_tween()
		tween.tween_property(bit, "global_position", to, 0.3).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(bit, "modulate:a", 0.0, 0.3).set_delay(0.1)
		tween.tween_callback(bit.queue_free)


## The plate edges that show at his shoulders and hem, one fewer per crack.
class PlateEdges extends Node2D:
	var left := 3

	func _draw() -> void:
		var sheen := GregorioSummitFighter.PLATE_SHEEN
		var seam := GregorioSummitFighter.PLATE_SEAM
		# Cracked off in order: the hem, the right shoulder, the left shoulder.
		if left >= 3:
			draw_rect(Rect2(-8, -14, 3, 2), sheen)
			draw_rect(Rect2(-8, -14, 1, 1), seam)
		if left >= 2:
			draw_rect(Rect2(5, -14, 3, 2), sheen)
			draw_rect(Rect2(7, -14, 1, 1), seam)
		if left >= 1:
			draw_rect(Rect2(-3, -5, 6, 1), sheen)


## A half circle in front of him that fills over `seconds`: the warning for a
## sweep, a Cutter slash or the Banishing swing.
class Wedge extends Node2D:
	var facing := Vector2.RIGHT
	var reach := 40.0
	var color := Color.RED
	var seconds := 0.3
	var _age := 0.0

	static func make(holder: Node2D, toward: Vector2, slash_reach: float, tint: Color, warn_seconds: float) -> Wedge:
		var wedge := Wedge.new()
		wedge.facing = toward.normalized() if toward.length() > 0.01 else Vector2.RIGHT
		wedge.reach = slash_reach
		wedge.color = tint
		wedge.seconds = maxf(warn_seconds, 0.01)
		wedge.z_index = -1
		holder.add_child(wedge)
		return wedge

	func _process(delta: float) -> void:
		_age += delta
		queue_redraw()

	func _points(radius: float) -> PackedVector2Array:
		var points := PackedVector2Array([Vector2.ZERO])
		var base := facing.angle()
		for k in 17:
			var angle := base - PI * 0.5 + PI * k / 16.0
			points.append(Vector2(cos(angle), sin(angle) * SlashArc.FLATTEN) * radius)
		return points

	func _draw() -> void:
		var t := clampf(_age / seconds, 0.0, 1.0)
		draw_colored_polygon(_points(reach), Color(color, 0.16))
		draw_colored_polygon(_points(reach * t), Color(color, 0.3))
		var edge := _points(reach)
		edge.remove_at(0)
		draw_polyline(edge, Color(color, 0.6), 1.0)


## The Ground Wave's warning: a dashed red and white line along its way.
class DashedLine extends Node2D:
	var to := Vector2.RIGHT

	static func make(holder: Node2D, from: Vector2, end: Vector2) -> DashedLine:
		var line := DashedLine.new()
		line.position = from
		line.to = end - from
		line.z_index = -1
		holder.add_child(line)
		return line

	func _draw() -> void:
		var length := to.length()
		var along := to / maxf(length, 0.01)
		var at := 0.0
		var k := 0
		while at < length:
			var color := GroundGlitch.RED if k % 2 == 0 else GroundGlitch.WHITE
			draw_line(along * at, along * minf(at + 5.0, length), Color(color, 0.7), 2.0)
			at += 8.0
			k += 1


## The tiles a wall of his will rise on, outlined in red.
class CellOutline extends Node2D:
	var cells: Array[Vector2i] = []
	var tile := Vector2(16, 16)
	var _age := 0.0

	func _process(delta: float) -> void:
		_age += delta
		queue_redraw()

	func _draw() -> void:
		var alpha := 0.5 + 0.4 * sin(_age * 30.0)
		for cell in cells:
			draw_rect(Rect2(Vector2(cell) * tile, tile), Color(GroundGlitch.RED, 0.18))
			draw_rect(Rect2(Vector2(cell) * tile, tile), Color(GroundGlitch.RED, alpha), false, 1.0)


## Gregorio's Ground Wave: a crack in red and white that runs along the floor
## from where he stands, under walls and props, and hits each body he fights
## once (GroundGlitch's wave hits only the MC's enemies).
class RedWave extends Node2D:
	var by: GregorioSummitFighter
	var direction := Vector2.RIGHT
	var length := 200.0
	var damage := 40
	var _head := 0.0
	var _hit := {}
	var _fading := 0.0
	var _flicker := 0.0

	func _ready() -> void:
		name = "RedWave"
		z_index = 60
		add_to_group("gregorio_wave")

	func _physics_process(delta: float) -> void:
		if _fading > 0.0:
			_fading -= delta
			modulate.a = clampf(_fading / GroundGlitch.CRUMBLE_SECONDS, 0.0, 1.0)
			if _fading <= 0.0:
				queue_free()
			return
		var before := _head
		_head = minf(length, _head + float(GameData.GLITCH.wave_speed) * delta)
		var half := float(GameData.GLITCH.wave_half_width) + GroundGlitch.BODY_RADIUS
		if is_instance_valid(by):
			var origin := global_position
			var way := direction
			var head := _head
			var bodies := by._foes_where(func(point: Vector2) -> bool:
				var offset := point - origin
				var along := offset.dot(way)
				return along >= before - GroundGlitch.BODY_RADIUS and along <= head + GroundGlitch.BODY_RADIUS and absf(offset.dot(way.orthogonal())) <= half)
			for node in bodies:
				var id := node.get_instance_id()
				if _hit.has(id):
					continue
				_hit[id] = true
				by._hit(node, damage, node.global_position - direction * 8.0)
		if _head >= length:
			_fading = GroundGlitch.CRUMBLE_SECONDS

	## The bodies this wave has hit.
	func hit_count() -> int:
		return _hit.size()

	func _process(delta: float) -> void:
		_flicker -= delta
		if _flicker <= 0.0:
			_flicker = 0.06
			queue_redraw()

	func _draw() -> void:
		var across := direction.orthogonal()
		var half := float(GameData.GLITCH.wave_half_width)
		for k in int(_head / 5.0):
			var at := direction * (k * 5.0 + randf_range(0.0, 3.0))
			var wobble := across * randf_range(-half * 0.5, half * 0.5)
			draw_rect(Rect2((at + wobble).round(), Vector2(3, 2)), GroundGlitch.RED if k % 2 else GroundGlitch.WHITE)
			if randf() < 0.4:
				draw_rect(Rect2((at - wobble * 0.6).round(), Vector2(2, 2)), Color(GroundGlitch.RED, 0.7))
		var head := direction * _head
		for k in 6:
			draw_rect(Rect2((head + across * randf_range(-half, half) + direction * randf_range(-4, 2)).round(), Vector2(3, 3)), GroundGlitch.WHITE if k % 2 else GroundGlitch.RED)
		draw_line(Vector2.ZERO, head, Color(GroundGlitch.RED, 0.35), 2.0)


## One fireball: a red ring where it will land, the ball lobbed there along an
## arc after `wait`, and then a burning patch for BURN_SECONDS.
class FireSpot extends Node2D:
	var by: GregorioSummitFighter
	var wait := 0.6
	var flight := 0.8
	var launch_from := Vector2.ZERO
	var _age := 0.0
	var _burning := 0.0
	var _tick := 0.0
	var landed := false

	func _ready() -> void:
		name = "FireSpot"
		add_to_group("gregorio_fire")
		z_index = 59

	func burning() -> bool:
		return landed and _burning > 0.0

	func _physics_process(delta: float) -> void:
		_age += delta
		if not landed:
			if _age >= wait + flight:
				landed = true
				_burning = GregorioSummitFighter.BURN_SECONDS
				_tick = GregorioSummitFighter.BURN_TICK
				if is_instance_valid(by):
					by.fireball_landed(global_position)
			queue_redraw()
			return
		_burning -= delta
		if _burning <= 0.0:
			queue_free()
			return
		_tick -= delta
		if _tick <= 0.0:
			_tick = GregorioSummitFighter.BURN_TICK
			if is_instance_valid(by):
				by.burn(global_position)
		queue_redraw()

	func _draw() -> void:
		var radius := GregorioSummitFighter.FIREBALL_RADIUS
		if not landed:
			# The warning ring, and the ball once it is in the air.
			var pulse := 0.55 + 0.35 * sin(_age * 18.0)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.3, 0.2, pulse), 1.0)
			_ellipse(Vector2(radius, radius * 0.6), Color(1.0, 0.3, 0.2, 0.15))
			if _age >= wait:
				var t := clampf((_age - wait) / flight, 0.0, 1.0)
				var from := launch_from - global_position
				var at := from.lerp(Vector2.ZERO, t) + Vector2(0, -sin(t * PI) * 40.0)
				draw_circle(at, 3.5, Color(1.0, 0.45, 0.15))
				draw_circle(at + Vector2(-1, -1), 1.5, Color(1.0, 0.85, 0.4))
			return
		var fade := clampf(_burning / 0.5, 0.0, 1.0)
		var burn := GregorioSummitFighter.BURN_RADIUS
		_ellipse(Vector2(burn, burn * 0.6), Color(0.45, 0.12, 0.05, 0.55 * fade))
		for k in 10:
			var angle := randf() * TAU
			var at := Vector2(cos(angle) * burn, sin(angle) * burn * 0.6) * sqrt(randf())
			var flame := Color(1.0, 0.55, 0.15) if k % 3 else Color(1.0, 0.9, 0.45)
			draw_rect(Rect2(at.round() + Vector2(0, -randf_range(1, 4)), Vector2(2, randi_range(2, 4))), Color(flame, 0.9 * fade))

	func _ellipse(half: Vector2, color: Color) -> void:
		var points := PackedVector2Array()
		for k in 20:
			var angle := TAU * k / 20.0
			points.append(Vector2(cos(angle) * half.x, sin(angle) * half.y))
		draw_colored_polygon(points, color)
