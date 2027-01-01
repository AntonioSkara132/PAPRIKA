class_name GrainTunnels
extends Node2D

## The way through the grain tunnels under Touch, from the well to the barges under the quay
## (TouchWorld, area "tunnels"). The MC and Opto take the last townspeople out in three groups.
##
## - The people walk in a line behind whoever the player controls, and stop when he stops.
## - Locusts gnaw through at the holes north and south of the rooms. Dust falls at a hole for
##   WARN_SECONDS before a swarm comes out of it. A swarm goes for the nearest of the people.
##   A Ground Wall holds it until it has gnawed through, Opto's shield keeps it off everybody
##   inside until enough of them have gnawed at it, and three blows disperse it. After SWARM_SECONDS it gives up and leaves.
## - The one the player is not in does his own work: Opto walks with the people and raises his
##   shield when a swarm is close, the MC raises a wall at a hole when dust falls (not in the race).
## - A swarm that stays on somebody for BITE_SECONDS takes the group back to the last lamp it lit.
##   Nobody dies.
## - Group 3 gets as far as the long bin. Then Žeravica comes down the bakery hatch with her last
##   torch, lights the flour and falls unconscious, and the fire runs down the tunnels after the
##   group (TunnelFire). It is faster than they are, and here the one the player is not in uses no
##   power by himself: the player has to put a Ground Wall in its way. That holds it for a few
##   seconds; Opto's shield holds it for a moment, and only where he stands. The ceiling has come down by the silo, so the way is round by the rope store.
##   Fire that reaches somebody takes the group back to the lamp in the long bin.
##
## The flags decide which group is next (stage), so a save opens at the start of that group.
## After groups 1 and 2 the story cuts to Donat on the great silo (SiloRoof).
## What follows the last barge is ShipQuay.

const GROUP_FLAGS := ["", "touch_tunnel_group_1", "touch_tunnel_group_2", "touch_tunnel_fire", "touch_tunnels_out"]
## Set when everybody is out and the MC and Opto are up on the quay.
const OUT_FLAG := "touch_tunnels_out"
## The scenes with Donat between the groups are over (SiloRoof).
const SILO_CLIMB_FLAG := "touch_silo_climb"
const SILO_DUEL_FLAG := "touch_silo_duel"

const WARN_SECONDS := 1.6
const SWARM_SECONDS := 20.0
const BITE_SECONDS := 1.15
const WALL_SECONDS := 10.0
## A gnawing swarm wears a wall down this many times faster, and so does the fire.
const GNAW := 2.2
const BURN := 1.6
## Opto's shield bursts after this long in the fire, and he needs this long before the next one.
const SHIELD_FIRE_SECONDS := 2.5
## Opto raises the shield by himself when a swarm is this near to one of the people.
const OPTO_SEES := 24.0
const SHIELD_BURST_COOLDOWN := 7.0
## One swarm at the shield bursts it after this long, two in half the time.
const SHIELD_SWARM_SECONDS := 7.0
const FIRE_SPEED := 122.0
## How long the people have before the flour room is alight.
const FIRE_WAIT := 2.6
const CATCH_UP := 150.0
const PEOPLE_SPEED := 86.0
const TIRED_SPEED := 72.0
const LAMP_REACH := 52.0

## Who goes in which group (a picture of TouchWorld.PEOPLE, "#" and a tint), what waits for them where, and the lamps on the way (the first one is
## where they start, the last where they are going). An event starts when the first of the group or
## the one leading it comes within its distance of the place; the last event always has to happen.
## The fourth part of an event is a second wave, SECOND_WAVE_SECONDS after the first.
const SECOND_WAVE_SECONDS := 6.0
const GROUPS := {
	1: {"people": ["old_man", "boy", "widow", "clerk"], "lamps": ["lamp_threshing", "lamp_crossing"],
		"events": [["stores", 66.0, {"stores": 1}], ["old_bins", 66.0, {"old_bins": 1}], ["crossing", 96.0, {"crossing_n": 1, "crossing_s": 1}]]},
	2: {"people": ["baker", "neighbour", "miller", "guest"], "lamps": ["lamp_crossing", "lamp_flour", "lamp_bin"],
		"events": [["crossing_way", 44.0, {"crossing_n": 1}], ["sieve", 70.0, {"sieve": 2}], ["long_bin", 118.0, {"long_bin_n": 1, "long_bin_s": 1}, {"long_bin_n": 2}]]},
	3: {"people": ["innkeeper", "carter", "boy#d8b0ff", "fencer", "widow#ffd090"], "lamps": ["lamp_threshing", "lamp_crossing", "lamp_flour", "lamp_bin_west"],
		"events": [["stores", 66.0, {"stores": 2}], ["old_bins", 66.0, {"old_bins": 2}], ["sieve", 70.0, {"sieve": 2}], ["crossing", 96.0, {"crossing_n": 1, "crossing_s": 1}, {"crossing_s": 1}]]},
	4: {"people": ["innkeeper", "carter", "boy#d8b0ff", "fencer", "widow#ffd090"], "lamps": ["lamp_bin_west"], "events": []},
}

## The room each group has to reach, and how far from its middle counts as in it.
const GOALS := {1: ["crossing", 85.0], 2: ["long_bin", 112.0], 3: ["long_bin", 112.0]}

const DOWN_LINES := [
	["", "It is dry down here, and warm, and it smells of two hundred years of flour. The last thirteen people of the town sit along the walls with whatever they could carry."],
	["Smith", "They've hauled grain through here since before the quay was built. It comes out under the harbour, where the barges are. Three barges."],
	["Smith", "The big swarm's too big for it. But the small ones gnaw. They've come through in two places already, and I can't hit all of them with a hammer."],
	["Opto", "So we walk in the middle."],
	["Sergeant", "I'll load. I've got one good knee and a very loud voice. Send them to me."],
	["", "The people follow whoever you are playing, and stop when you stop. When dust falls from a hole, locusts are coming through it."],
	["", "The MC's Ground Wall (B) closes a passage until they gnaw through it. Opto's shield (tap Shift) keeps them off everybody inside, but they gnaw at that too, and then it bursts. Three blows scatter a swarm. Keys 1 and 3 change who you are; the other one does his own work."],
]
const STARTS := {
	1: [["Old man", "I'm not running. I haven't run since the Old Republic."], ["Boy", "I'll pull him."]],
	2: [["Baker", "We're the bread people. Me, the mill, and Mrs. Jela, who won't leave her poker."],
		["Neighbour", "The oven's still hot. I've left a loaf in it for him. If you see him before I do, tell him."],
		["Smith", "The flour room and the long bin. After that it's brick, and the sergeant."]],
	3: [["Innkeeper", "That's everybody. I counted twice. I locked the inn. I don't know why I locked the inn."],
		["Carter", "All the way in one go, then. The last barge is ours."],
		["Opto", "It's gone quiet up there. I don't like it when it goes quiet."]],
}
const ENDS := {
	1: [["Old man", "Well. I ran."], ["Smith", "I'll take them on from here. It's all brick to the barges, and they've pulled back to lick their wounds. Get the next ones."]],
	2: [["Miller", "They were in my long bin. In my LONG BIN."], ["Smith", "Leave it, Bora. Down to the barge. (To you.) One more group. Then nobody's left up there but the cats."]],
}
const FIRE_LINES := [
	["", "Behind them, in the flour room, something falls down the ladder from the bakery. It lands on its feet, more or less."],
	["Žeravica", "(She is soaked to the skin. She takes a last torch out of her boot, a short one, and blows on it until it glows.) He put it out. He put ALL of it out."],
	["Žeravica", "Do you know what this is? In the air? It's flour. (She breathes in.) It's all just... waiting."],
	["Opto", "Don't. There are children down here. Žeravica! DON'T!"],
	["Žeravica", "(Very quietly, to the torch.) One more."],
]
const BLAST_LINES := [
	["", "She throws it. For a moment nothing happens at all. Then the whole room is green."],
	["", "Žeravica sits down in the middle of it, smiles, and falls over on her side, unconscious. Her own fire goes round her, the way a cat goes round a chair it knows."],
	["", "The rest of it comes down the tunnel. By the silo the ceiling cracks, and the short way to the barges is gone under bricks."],
	["Carter", "The rope store! Round by the rope store! RUN!"],
	["Opto", "It's faster than they are! Put a wall in its way, behind the last of them!"],
]
const LOST_LINES := [
	[["", "The swarm closes over them. You drag them out of it by the sleeves, one by one, back to the last lamp. Everybody is here. Everybody is bitten."]],
	[["Opto", "Back! Back to the lamp! ...Count them. All there. All right. Again."]],
]
const BURNT_LINES := [
	[["", "The green is all round them. Opto throws himself on it, you pull, and somehow all of you are back in the long bin, with your eyebrows smoking."], ["Opto", "We can't outrun it. It needs a wall in front of it, in the narrow part, once all of them are through."]],
	[["Innkeeper", "My coat's on fire. (It is put out.) Again. And this time, wall it off behind us!"]],
]
const BARGE_LINES := [
	["", "The fire comes as far as the brick, and there is nothing there for it to eat. It stands in the mouth of the tunnel for a while, and looks at the water, and goes down."],
	["Sergeant", "Eleven, twelve, thirteen... and the cat. That's all of them. That's the whole town."],
	["Boy", "Are you not coming?"],
	["You", "We've left somebody up there."],
	["Sergeant", "The poster said you were terrorists. I'm going to write to somebody about that poster. (She pushes off with her good leg.)"],
	["", "The last barge slides out under the quay. On the far side of the wall, something very large breathes in."],
]

var world: TouchWorld
var group := 0
var people: Array[Walker] = []
var swarms: Array[Swarm] = []
var fire: TunnelFire
## Dust falling: {hole, left, count}.
var warnings: Array[Dictionary] = []
var lamp := 0
## Bodies' order in the tunnels: Opto walks with the people until the player gives an order.
var opto_free := true
var restarts := 0
var _fired: Array[int] = []
var _fired_at_lamp: Array[int] = []
var _figures: Array[Node2D] = []
var _barges: Array[Sprite2D] = []
var _lamps: Dictionary = {}
var _her: Node2D
var _busy := false
var _post_wait := 0.0
var _bite_wait := 0.0
var _t := 0.0
var _shield_heat := 0.0
## The body the hint for the race was last written for.
var _hint_body := 0
var _ceiling_down := false

func setup(touch: TouchWorld) -> void:
	world = touch
	name = "GrainTunnels"
	z_index = 70
	GameState.health_changed.connect(_on_health_changed)
	for id: String in world.markers:
		if id.begins_with("tunnels_lamp_"):
			var post := Sprite2D.new()
			post.texture = load(TouchWorld.PROPS % "lamp")
			post.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			post.position = at(id.trim_prefix("tunnels_").trim_suffix("_at")) + Vector2(0, -16)
			post.z_index = 100 + int(post.position.y) + 10
			world.actors_root.add_child(post)
			_lamps[id.trim_prefix("tunnels_").trim_suffix("_at")] = false
	for i in 3:
		var barge := Sprite2D.new()
		barge.texture = load(TouchWorld.PROPS % "barge")
		barge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		barge.centered = false
		barge.position = _barge_place(i)
		barge.z_index = 99
		world.actors_root.add_child(barge)
		_barges.append(barge)

func at(id: String) -> Vector2:
	return world.marker("tunnels_%s_at" % id)

func _barge_place(i: int) -> Vector2:
	return Vector2(world.marker("tunnels_rect_origin").x + 1303.0 * TouchWorld.K, at("barge_%d" % (i + 1)).y - 20.0)

## The group to take next: 1 to 3, 4 for the race with group 3, 0 when everybody is out.
func stage() -> int:
	for i in range(1, 5):
		if not world.has_flag(GROUP_FLAGS[i]):
			return i
	return 0

func running() -> bool:
	return group > 0

func status() -> String:
	match stage():
		1: return "The grain tunnels, group 1: lead them to the lamp at the crossing. Dust means locusts. B wall, Shift Opto's shield."
		2: return "The grain tunnels, group 2: from the crossing through the flour room to the far lamp in the long bin."
		3: return "The grain tunnels, the last group: from the well to the long bin."
		4:
			var wall := "Hold B" if world.party.controlled == 0 else "1: the MC, then hold B"
			return "You can't outrun the fire! %s and steer a Ground Wall into the passage behind the last of them. Then the rope store, south, the last barge." % wall
	return "Everybody is out of the tunnels."

## Starts the group the flags call for, from its first lamp.
func open() -> void:
	clear()
	var next := stage()
	if next == 0:
		return
	group = next
	world._use_area("tunnels")
	_set_ceiling(next == 4)
	for i in 3:
		_barges[i].visible = i >= mini(next, 3) - 1
		_barges[i].position = _barge_place(i)
		for child in _barges[i].get_children():
			child.queue_free()
	_figure("sergeant", "sergeant")
	_figure("smith", {1: "meet_5", 2: "rope_way", 3: "smith", 4: "smith"}[next])
	if next < 3:
		# The next group waits in the threshing room.
		var waiting: Array = GROUPS[3]["people"] + (GROUPS[2]["people"] if next == 1 else [])
		for i in waiting.size():
			_figure(waiting[i], "wait_%d" % (i + 1))
	_place(0)
	if next == 4:
		_start_fire()
	world.sync()
	world._refresh_status()

func clear() -> void:
	if is_instance_valid(world.party_opto):
		world.party_opto.saves_shield = false
	group = 0
	_busy = false
	_clear_people()
	_clear_danger()
	for figure in _figures:
		if is_instance_valid(figure):
			figure.queue_free()
	_figures.clear()
	if is_instance_valid(_her):
		_her.queue_free()
	_her = null
	_set_ceiling(false)

func _clear_people() -> void:
	for walker in people:
		if is_instance_valid(walker):
			walker.queue_free()
	people.clear()

func _clear_danger() -> void:
	for swarm in swarms:
		if is_instance_valid(swarm):
			swarm.queue_free()
	swarms.clear()
	warnings.clear()
	if is_instance_valid(fire):
		fire.queue_free()
	fire = null
	_shield_heat = 0.0
	for wall in get_tree().get_nodes_in_group("ground_wall"):
		(wall as GroundGlitch).crumble()

## Puts the MC, Opto and the group at lamp `index`, everybody whole again.
func _place(index: int) -> void:
	lamp = index
	var lamps: Array = GROUPS[group]["lamps"]
	for id: String in _lamps:
		_lamps[id] = false
	for i in index + 1:
		_lamps[lamps[i]] = true
	_clear_people()
	if world.with_opto():
		world.party_opto.revive(world.party_opto.max_health)
		world.party_opto.cancel_cast()
		world.party_opto.end_shield()
		world.party_opto.shield_cooldown = 0.0
		# Here _step_companion raises it, when the people need it.
		world.party_opto.saves_shield = true
		world.party_opto.set_order("follow")
	world.player.glitch_meter = world.player.glitch_meter_max()
	world.player._ground_cooldowns["ground_wall"] = 0.0
	opto_free = true
	var start := at(lamps[index])
	if group != 4 and index == 0:
		start = at("threshing" if group != 2 else "crossing")
	world.move_player(world._walkable(start))
	for i in GROUPS[group]["people"].size():
		var walker := Walker.new()
		walker.setup(world, GROUPS[group]["people"][i], world._walkable(start + Vector2(-24 - 13 * (i % 3), -12 + 15 * int(i / 3.0) + 5 * (i % 2))), i)
		walker.speed = TIRED_SPEED if group == 4 else PEOPLE_SPEED
		world.actors_root.add_child(walker)
		people.append(walker)

func _figure(art: String, marker_id: String) -> Node2D:
	var walker := Walker.new()
	walker.setup(world, art, world._walkable(at(marker_id)), _figures.size() + 3)
	world.actors_root.add_child(walker)
	_figures.append(walker)
	return walker

## Who a line in the tunnels belongs to, for the mark over the speaker's head.
func speaker(who: String) -> Node2D:
	if who == "Žeravica":
		return _her if is_instance_valid(_her) else null
	var art := who.to_lower().replace(" ", "_")
	for figure: Node2D in people + _figures:
		if is_instance_valid(figure) and (figure as Walker).art == art:
			return figure
	return null

## The player's orders to Opto: with "follow" he goes back to walking with the people.
func ordered(event: InputEvent) -> void:
	for order: String in TravelParty.ORDERS:
		if event.is_action_pressed("order_" + order):
			opto_free = order == "follow"

func say(pairs: Array, then: Callable = Callable()) -> void:
	world._play(pairs, then)

# ---------- one step ----------

func _process(delta: float) -> void:
	_t += delta
	visible = world.area == "tunnels"
	if visible:
		queue_redraw()

func _physics_process(delta: float) -> void:
	if group == 0 or world.area != "tunnels" or world._scene_on or _busy or get_tree().paused:
		return
	_step_people(delta)
	_step_warnings(delta)
	_step_swarms(delta)
	_step_shield(delta)
	if group == 4 and _hint_body != world.party.controlled:
		_hint_body = world.party.controlled
		world._refresh_status()
	_step_walls(delta)
	if is_instance_valid(fire):
		_step_fire(delta)
	_step_companion(delta)
	if _busy:
		return
	_step_lamps()
	_step_events()
	_step_goal()

func _step_people(delta: float) -> void:
	var ahead: Vector2 = world.party_leader().global_position
	var gap := 24.0
	for walker in people:
		if walker.boarded:
			continue
		if walker.boarding:
			walker.go_to(at("barge_3"), 4.0, delta)
			if walker.global_position.distance_to(at("barge_3")) < 14.0:
				_board(walker)
			continue
		walker.go_to(ahead, gap, delta)
		ahead = walker.global_position
		gap = 15.0
		walker.fear = maxf(0.0, walker.fear - delta * 0.5)

func _step_warnings(delta: float) -> void:
	for warning in warnings.duplicate():
		var before: float = warning["left"]
		warning["left"] -= delta
		if before > WARN_SECONDS and warning["left"] <= WARN_SECONDS:
			GameAudio.play("hull", 250)
			world.shake_camera(0.25, 1.5)
		if warning["left"] > 0.0:
			continue
		warnings.erase(warning)
		for i in int(warning["count"]):
			_swarm(warning["hole"], i)

func warn(hole: String, count: int, later: float = 0.0) -> void:
	warnings.append({"hole": hole, "left": WARN_SECONDS + later, "count": count})
	if later > 0.0:
		return
	GameAudio.play("hull", 250)
	world.shake_camera(0.25, 1.5)

func _swarm(hole: String, i: int) -> Swarm:
	var swarm := Swarm.new()
	var inwards := (at("mouth_" + hole) - at("hole_" + hole)).normalized()
	swarm.setup(self, hole, at("hole_" + hole).move_toward(at("mouth_" + hole), 6.0) - inwards * 18.0 * i)
	world.actors_root.add_child(swarm)
	swarms.append(swarm)
	return swarm

func shields() -> Array[Node]:
	return get_tree().get_nodes_in_group("opto_shield")

func covered(place: Vector2) -> bool:
	return shields().any(func(s: Node) -> bool: return not s.is_queued_for_deletion() and s.covers(place))

## The nearest of the people a swarm can go for, or null.
func prey(from: Vector2) -> Walker:
	var best: Walker = null
	for walker in people:
		if not walker.boarded and (best == null or from.distance_squared_to(walker.global_position) < from.distance_squared_to(best.global_position)):
			best = walker
	return best

func _step_swarms(delta: float) -> void:
	_bite_wait -= delta
	var bitten := false
	for swarm in swarms.duplicate():
		if not is_instance_valid(swarm) or swarm.gone:
			swarms.erase(swarm)
			continue
		if swarm.fleeing:
			continue
		for walker in people:
			if not walker.boarded and swarm.global_position.distance_to(walker.global_position) < 15.0 and not covered(walker.global_position):
				walker.fear += delta * 1.5
				bitten = bitten or walker.fear >= BITE_SECONDS
		if _bite_wait <= 0.0:
			for body: Node2D in [world.player, world.party_opto]:
				if is_instance_valid(body) and body.visible and swarm.global_position.distance_to(body.global_position) < 15.0 and not covered(body.global_position):
					_bite_wait = 0.8
					body.take_damage(6, swarm.global_position)
	if bitten:
		_fail(LOST_LINES)

## Locusts at the shield wear it down, and in the race the fire does. Then it bursts, and Opto needs a
## moment. Each new shield starts whole.
func _step_shield(delta: float) -> void:
	var opto := world.party_opto
	if opto == null or not opto.shield_up():
		_shield_heat = 0.0
		return
	var gnawing := 0
	for shield in shields():
		for swarm in swarms:
			if is_instance_valid(swarm) and not swarm.fleeing and not swarm.gone and swarm.global_position.distance_to(shield.global_position) < float(shield.radius) + 16.0:
				gnawing += 1
	_shield_heat += delta * gnawing / SHIELD_SWARM_SECONDS
	if is_instance_valid(fire) and fire.at_shield:
		_shield_heat += delta / SHIELD_FIRE_SECONDS
	if _shield_heat >= 1.0:
		_shield_heat = 0.0
		opto.end_shield()
		opto.shield_cooldown = SHIELD_BURST_COOLDOWN
		world.shake_camera(0.3, 3.0)
		GameState.notify("The shield bursts. Opto needs a moment.")

## Walls stand WALL_SECONDS here and close a passage from side to side; gnawing locusts and fire
## wear them down faster.
func wall_shape(middle: Vector2, facing: Vector2) -> Dictionary:
	var across := Vector2(absf(facing.y), absf(facing.x)).normalized().round() * 8.0
	var widest := 0
	for side in [-1.0, 1.0]:
		var n := 0
		while n < 5 and world.tiled_loader.is_walkable_position(middle + across * side * (n + 1)):
			n += 1
		widest = maxi(widest, n)
	# One tile more at each end, so that the ends stand in the sides of the passage.
	return {"cells": clampi(widest * 2 + 3, 3, 11), "seconds": WALL_SECONDS}

func _step_walls(delta: float) -> void:
	for wall: GroundGlitch in get_tree().get_nodes_in_group("ground_wall"):
		var around := wall.wall_rect().grow(11.0)
		for swarm in swarms:
			if is_instance_valid(swarm) and swarm.gnawing == wall and around.has_point(swarm.global_position):
				wall._left -= delta * GNAW
		if is_instance_valid(fire) and fire.touches(wall):
			wall._left -= delta * BURN

# ---------- the one the player is not in ----------

func _step_companion(delta: float) -> void:
	_post_wait -= delta
	var opto := world.party_opto
	if opto == null or people.is_empty():
		return
	if not opto.controlled and opto_free and not opto.down:
		if _post_wait <= 0.0:
			_post_wait = 0.3
			var middle := Vector2.ZERO
			var walking := people.filter(func(w: Walker) -> bool: return not w.boarded)
			for walker: Walker in walking:
				middle += walker.global_position / walking.size()
			if not walking.is_empty():
				# In the race he runs behind them, where the fire is.
				var post: Vector2 = walking[-1].global_position if is_instance_valid(fire) else middle
				opto.hold_at(world._walkable(post), "hold")
		if is_instance_valid(fire) and not opto.shield_up():
			_run_after(opto, delta)
		if not is_instance_valid(fire) and opto.shield_ready() and _shield_needed(opto):
			opto.raise_shield()
	if world.party.controlled != 0 and is_instance_valid(fire):
		_run_after(world.player, delta)
	if world.party.controlled != 0 and not is_instance_valid(fire) and float(world.player._ground_cooldowns["ground_wall"]) <= 0.0 \
			and world.player.glitch_meter >= float(GameData.GLITCH.wall_cost) and GameState.knows_glitch_move("ground_wall"):
		_mc_wall()

## In the race the one the player is not in falls behind: Opto stands still behind his shield, and
## the MC follows at a walk. He runs after the people, faster than the fire.
func _run_after(body: CharacterBody2D, delta: float) -> void:
	var last := people.filter(func(w: Walker) -> bool: return not w.boarded)
	var goal: Vector2 = last[-1].global_position if not last.is_empty() else world.party_leader().global_position
	if body.global_position.distance_to(goal) < 34.0:
		return
	var path := world.tiled_loader.get_walk_path(body.global_position, goal)
	if path.size() > 2:
		body.global_position = body.global_position.move_toward(path[2], CATCH_UP * delta)

func _shield_needed(opto: OptoFighter) -> bool:
	var near := people.filter(func(w: Walker) -> bool: return not w.boarded and w.global_position.distance_to(opto.global_position) < 38.0)
	if near.is_empty():
		return false
	if is_instance_valid(fire) and fire.distance_to(opto.global_position) < 44.0:
		return true
	for walker: Walker in near:
		for swarm in swarms:
			if is_instance_valid(swarm) and not swarm.fleeing and swarm.global_position.distance_to(walker.global_position) < OPTO_SEES:
				return true
	return false

func _mc_wall() -> void:
	var mc := world.player
	var place := Vector2.INF
	var toward := Vector2.ZERO
	if is_instance_valid(fire):
		var last := people.filter(func(w: Walker) -> bool: return not w.boarded)
		if last.is_empty():
			return
		var from: Vector2 = last[-1].global_position
		var front := fire.nearest(from)
		if not front.is_finite() or front.distance_to(from) > 110.0 or front.distance_to(from) < 26.0:
			return
		# In a passage, where it reaches from side to side; in the open room fire goes round it.
		toward = world._cardinal(front - from)
		for step in world.tiled_loader.get_walk_path(from, front):
			if step.distance_to(from) > 16.0 and step.distance_to(front) > 10.0 and int(wall_shape(step, toward)["cells"]) <= 9:
				place = step
				break
	else:
		for warning in warnings:
			if warning["left"] > WARN_SECONDS:
				continue
			var mouth := at("mouth_" + warning["hole"])
			if mouth.distance_to(mc.global_position) < 170.0:
				place = mouth.move_toward(at("hole_" + warning["hole"]), 14.0)
				toward = world._cardinal(at("hole_" + warning["hole"]) - mouth)
				if warning["count"] > 1:
					break
	if not place.is_finite() or people.any(func(w: Walker) -> bool: return w.global_position.distance_to(place) < 14.0):
		return
	mc.facing = toward
	mc.glitch_ground("ground_wall", place)

# ---------- lamps, events, the goal ----------

func _here(place: Vector2, reach: float) -> bool:
	return people.all(func(w: Walker) -> bool: return w.boarded or w.global_position.distance_to(place) < reach)

func _step_lamps() -> void:
	var lamps: Array = GROUPS[group]["lamps"]
	for i in range(lamp + 1, lamps.size() - 1):
		var place := at(lamps[i])
		if world.party_leader().global_position.distance_to(place) < LAMP_REACH and _here(place, 120.0) and quiet():
			lamp = i
			_lamps[lamps[i]] = true
			_fired_at_lamp = _fired.duplicate()
			GameAudio.play("click")
			GameState.notify("A lamp lit. If a swarm gets them, you start again from here.")

func quiet() -> bool:
	return warnings.is_empty() and swarms.all(func(s: Swarm) -> bool: return not is_instance_valid(s) or s.fleeing or s.gone)

func _step_events() -> void:
	var events: Array = GROUPS[group]["events"]
	for i in events.size():
		if _fired.has(i):
			continue
		var place := at(events[i][0])
		if world.party_leader().global_position.distance_to(place) < float(events[i][1]) or people[0].global_position.distance_to(place) < float(events[i][1]):
			_fired.append(i)
			for hole: String in events[i][2]:
				warn(hole, int(events[i][2][hole]))
			if events[i].size() > 3:
				for hole: String in events[i][3]:
					warn(hole, int(events[i][3][hole]), SECOND_WAVE_SECONDS)

func _step_goal() -> void:
	if group == 4:
		for walker in people:
			if not walker.boarding and walker.global_position.x > at("quay_steps").x - 24.0:
				walker.boarding = true
		if people.all(func(w: Walker) -> bool: return w.boarded):
			_out()
		return
	# Anywhere in the room will do, once the locusts are gone and everybody is in.
	var room := at(GOALS[group][0])
	var reach: float = GOALS[group][1]
	if quiet() and _fired.has(GROUPS[group]["events"].size() - 1) and _here(room, reach + 40.0) and world.party_leader().global_position.distance_to(room) < reach:
		_lamps[(GROUPS[group]["lamps"] as Array)[-1]] = true
		_group_done()

func _group_done() -> void:
	_busy = true
	if group == 3:
		_zeravica()
		return
	var flag: String = GROUP_FLAGS[group]
	var done := group
	say(ENDS[done], func() -> void: world._cut(func() -> void:
		world.set_flag(flag)
		clear()
		if world.silo.pending() != "":
			world.silo.enter(), func() -> void:
		if world.silo.active != "":
			world._save()
			world.silo.play()
		else:
			begin()))

## Opens the next group with its first lines, and saves. Donat's scene on the silo comes first when
## it has not been played.
func begin() -> void:
	if world.silo.pending() != "":
		clear()
		world.silo.begin()
		return
	_fired.clear()
	_fired_at_lamp.clear()
	open()
	world._save()
	if STARTS.has(group):
		say(STARTS[group])

func _fail(lines: Array) -> void:
	if _busy:
		return
	_busy = true
	restarts += 1
	var pick: Array = lines[(restarts - 1) % lines.size()]
	world._cut(func() -> void:
		_clear_danger()
		_fired = _fired_at_lamp.duplicate()
		GameState.restore_health()
		_place(lamp), func() -> void:
		say(pick, func() -> void:
			_busy = false
			if group == 4:
				_start_fire()))

func _on_health_changed(health: int, max_health: int) -> void:
	if health > 0 or group == 0 or _busy:
		return
	GameState.health = 1
	GameState.health_changed.emit.call_deferred(1, max_health)
	_fail.call_deferred(BURNT_LINES if group == 4 else LOST_LINES)

# ---------- the fire ----------

func _zeravica() -> void:
	_her = Node2D.new()
	_her.position = at("bakery_hatch") + Vector2(6, 6)
	_her.z_index = 100 + int(_her.position.y)
	var picture := Sprite2D.new()
	picture.name = "Picture"
	picture.texture = load(TouchWorld.CREW % "zeravica")
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.position = Vector2(0, -picture.texture.get_height() * 0.5 + 2)
	picture.modulate = Color(0.72, 0.82, 0.95)       # soaked through
	_her.add_child(picture)
	world.actors_root.add_child(_her)
	world._camera_on(_her)
	say(FIRE_LINES, func() -> void:
		_throw(func() -> void:
			say(BLAST_LINES, func() -> void:
				world._camera_on(world.party_leader())
				world.set_flag(GROUP_FLAGS[3])
				begin())))

## The torch goes up in an arc and comes down in the flour.
func _throw(then: Callable) -> void:
	world._scene_on = true
	var torch := Polygon2D.new()
	torch.polygon = PackedVector2Array([Vector2(-2, 2), Vector2(0, -5), Vector2(2, 2)])
	torch.color = TunnelFire.GREEN
	torch.z_index = _her.z_index + 40
	torch.position = _her.position + Vector2(6, -14)
	world.actors_root.add_child(torch)
	var tween := create_tween()
	tween.tween_property(torch, "position", _her.position + Vector2(22, -34), 0.35).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(torch, "rotation", TAU * 1.5, 0.8)
	tween.tween_property(torch, "position", _her.position + Vector2(40, 22), 0.4).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		torch.queue_free()
		_lay_her()
		_light(0.35)
		_set_ceiling(true)
		GameAudio.play("blast")
		world.shake_camera(0.9, 7.0))
	tween.tween_interval(0.7)
	tween.tween_callback(func() -> void:
		world._scene_on = false
		then.call())

func _lay_her() -> void:
	var picture := _her.get_node("Picture") as Sprite2D
	picture.rotation = PI * 0.5
	picture.position = Vector2(0, -4)

func _light(seconds: float) -> void:
	if is_instance_valid(fire):
		fire.queue_free()
	fire = TunnelFire.new()
	fire.setup(self, at("flour"))
	world.actors_root.add_child(fire)
	fire.run(seconds)

## The fire is still in the flour room when the group starts to run. Locusts come out of the walls
## ahead of it.
func _start_fire() -> void:
	if not is_instance_valid(_her):
		_her = Node2D.new()
		_her.position = at("bakery_hatch") + Vector2(6, 6)
		_her.z_index = 100 + int(_her.position.y)
		var picture := Sprite2D.new()
		picture.name = "Picture"
		picture.texture = load(TouchWorld.CREW % "zeravica")
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_her.add_child(picture)
		world.actors_root.add_child(_her)
	_lay_her()
	_light(-FIRE_WAIT)
	for i in 5:
		var swarm := _swarm(["long_bin_n", "long_bin_s", "long_bin_n", "long_bin_s", "long_bin_n"][i], 0)
		swarm.position = world._walkable(at("long_bin") + Vector2.from_angle(TAU * i / 5.0) * Vector2(46, 26))
		swarm.flee(at("barge_1"))

func _step_fire(delta: float) -> void:
	fire.run(delta)
	for walker in people:
		if not walker.boarded and fire.burns(walker.global_position):
			_fail(BURNT_LINES)
			return
	_bite_wait -= delta
	var leader := world.party_leader()
	if _bite_wait <= 0.0 and fire.burns(leader.global_position):
		_bite_wait = 0.5
		leader.take_damage(18, fire.nearest(leader.global_position))

## The bricks by the silo, solid while the ceiling is down.
func _set_ceiling(down: bool) -> void:
	if down == _ceiling_down:
		return
	_ceiling_down = down
	if not down:
		world.tiled_loader.remove_runtime_group("tunnel_ceiling")
		return
	var cells: Array[Vector2i] = []
	var middle := at("ceiling")
	for y in range(-5, 6):
		for x in range(-3, 4):
			var place := middle + Vector2(x, y) * 8.0
			if world.tiled_loader.is_walkable_position(place):
				cells.append(Vector2i((place / 8.0).floor()))
	world.tiled_loader.add_runtime_group("tunnel_ceiling", cells)

func _board(walker: Walker) -> void:
	walker.boarded = true
	walker.visible = false
	var picture := Sprite2D.new()
	picture.texture = walker.picture.texture
	picture.modulate = walker.tint
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.position = Vector2(20 + 11 * _barges[2].get_child_count(), 8)
	_barges[2].add_child(picture)

func _out() -> void:
	_busy = true
	if is_instance_valid(fire):
		fire.dying = true
	say(BARGE_LINES, func() -> void:
		world._scene_on = true
		var tween := create_tween()
		tween.tween_property(_barges[2], "position:x", _barges[2].position.x + 150.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void:
			world._scene_on = false
			world._cut(func() -> void:
				world.set_flag(OUT_FLAG)
				clear()
				world.quay.enter(), world.quay.play)))

# ---------- drawing ----------

func _draw() -> void:
	for id: String in _lamps:
		var place := at(id)
		if _lamps[id]:
			var beat := 1.0 + 0.05 * sin(_t * 7.0 + place.x)
			for ring in [[46.0, 0.07], [31.0, 0.09], [18.0, 0.14]]:
				draw_set_transform(place + Vector2(0, -4), 0.0, Vector2(1.0, 0.7))
				draw_circle(Vector2.ZERO, ring[0] * beat, Color(1.0, 0.82, 0.42, ring[1]))
			draw_set_transform(Vector2.ZERO)
	for warning in warnings:
		if warning["left"] > WARN_SECONDS:
			continue
		_dust(at("mouth_" + warning["hole"]), at("hole_" + warning["hole"]), 1.0 - float(warning["left"]) / WARN_SECONDS)
	if _ceiling_down:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		for i in 46:
			var place := (at("ceiling") + Vector2(rng.randfn(0, 11), -20 + i * 0.95 + rng.randfn(0, 2))).round()
			var size := Vector2(rng.randi_range(7, 14), rng.randi_range(5, 9))
			draw_rect(Rect2(place - size / 2.0 - Vector2.ONE, size + Vector2(2, 2)), Color("2a2430"))
			draw_rect(Rect2(place - size / 2.0, size), [Color("96563e"), Color("744030"), Color("58443c")][rng.randi() % 3])
			draw_rect(Rect2(place - size / 2.0, Vector2(size.x, 1)), Color(1, 0.9, 0.8, 0.25))

## Dust and crumbs come down over the last stretch of a hole, thicker towards the end.
func _dust(mouth: Vector2, hole: Vector2, share: float) -> void:
	var count := int(26 + share * 70)
	for i in count:
		var along := fmod(i * 0.618, 1.0) * 0.7
		var fall := fmod(_t * (0.9 + 0.5 * fmod(i * 0.37, 1.0)) + i * 0.21, 1.0)
		var side := (fmod(i * 0.381, 1.0) - 0.5) * 32.0
		var place := (mouth.lerp(hole, along) + Vector2(side, -26.0 + fall * 32.0)).round()
		draw_rect(Rect2(place, Vector2(2, 2) if i % 4 == 0 else Vector2(1, 2)), Color(0.93, 0.84, 0.68, (1.0 - fall * 0.6) * (0.5 + share * 0.5)))
	for i in 3:
		var puff := mouth.lerp(hole, 0.1 + i * 0.22) + Vector2(sin(_t * 3.0 + i) * 4.0, 2.0)
		draw_set_transform(puff, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 9.0 + share * 8.0, Color(0.9, 0.8, 0.64, 0.12 + share * 0.2))
	draw_set_transform(Vector2.ZERO)


## One of the townspeople: walks after whoever is in front, along the walking grid.
class Walker extends Node2D:
	const ANIM := 9.0
	var world: TouchWorld
	var art := ""
	var tint := Color.WHITE
	var picture: Sprite2D
	var speed := 86.0
	var fear := 0.0
	var boarding := false
	var boarded := false
	var _path := PackedVector2Array()
	var _index := 0
	var _repath := 0.0
	var _step := 0.0
	var _seed := 0

	func setup(touch: TouchWorld, who: String, place: Vector2, i: int) -> void:
		world = touch
		art = who.get_slice("#", 0)
		tint = Color(who.get_slice("#", 1)) if who.contains("#") else Color.WHITE
		name = "Tunnel_%s" % art
		_seed = i
		position = place
		picture = Sprite2D.new()
		picture.texture = load(TouchWorld.PEOPLE % art)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = Vector2(0, -picture.texture.get_height() * 0.5 + 2)
		add_child(picture)
		z_index = 100 + int(place.y)

	## Walks to within `gap` of `goal`. When the way there is much longer than the distance (a wall
	## has come up in between), stays and waits.
	func go_to(goal: Vector2, gap: float, delta: float) -> void:
		var moving := global_position.distance_to(goal) > gap
		if moving:
			_repath -= delta
			if _repath <= 0.0 or _index >= _path.size():
				_repath = 0.3 + 0.03 * _seed
				_path = world.tiled_loader.get_walk_path(global_position, goal)
				_index = 1 if _path.size() > 1 else 0
				if _path.size() * 8.0 > global_position.distance_to(goal) * 2.2 + 90.0:
					_path = PackedVector2Array()
			while _index < _path.size() - 1 and global_position.distance_to(_path[_index]) < 4.0:
				_index += 1
			moving = _index < _path.size()
			if moving:
				var next := global_position.move_toward(_path[_index], speed * (1.0 if global_position.distance_to(goal) < gap + 30.0 else 1.12) * delta)
				if world.tiled_loader.is_walkable_position(next) or not world.tiled_loader.is_walkable_position(global_position):
					picture.flip_h = next.x < global_position.x if absf(next.x - global_position.x) > 0.05 else picture.flip_h
					global_position = next
				else:
					moving = false
		_step = _step + delta * ANIM if moving else 0.0
		picture.position.y = -picture.texture.get_height() * 0.5 + 2 - absf(sin(_step)) * 2.0
		z_index = 100 + int(global_position.y)

	func _process(_delta: float) -> void:
		# Bitten: crouched, dark with locusts, arms going.
		var share := clampf(fear / GrainTunnels.BITE_SECONDS, 0.0, 1.0)
		picture.modulate = tint.lerp(Color(0.55, 0.5, 0.42), share)
		picture.offset.x = roundf(sin(Time.get_ticks_msec() * 0.05)) * (1.0 if share > 0.05 else 0.0)
		queue_redraw()

	func _draw() -> void:
		if fear <= 0.05:
			return
		draw_rect(Rect2(-9, -34, 18, 3), Color("2a2430"))
		draw_rect(Rect2(-8, -33, 16.0 * clampf(1.0 - fear / GrainTunnels.BITE_SECONDS, 0.0, 1.0), 1), Color("ff8a5a"))


## A small swarm. Any blow that reaches it scatters part of it; three disperse it. Group
## "locust_swarm" lets Opto's hammer and hand hit it (OptoShapes), "party_foe" lets the party's
## own fighting pick it.
class Swarm extends Node2D:
	const SPEED := 76.0
	const FLEE_SPEED := 150.0
	const HP := 90
	const COUNT := 46
	var tunnels: GrainTunnels
	var hole := ""
	var health := HP
	var left := GrainTunnels.SWARM_SECONDS
	var fleeing := false
	var gone := false
	var gnawing: GroundGlitch
	var _goal := Vector2.ZERO
	var _path := PackedVector2Array()
	var _index := 0
	var _repath := 0.0
	var _push := Vector2.ZERO
	var _t := randf() * 9.0
	static var _locust: Texture2D

	func setup(owner_tunnels: GrainTunnels, from_hole: String, place: Vector2) -> void:
		tunnels = owner_tunnels
		hole = from_hole
		name = "Swarm_" + from_hole
		position = place
		if _locust == null:
			_locust = load(PartyFight.LOCUST)
		for id in ["damageable", "party_foe", "locust_swarm"]:
			add_to_group(id)

	func take_damage(amount: int, source: Vector2 = Vector2.ZERO) -> void:
		if gone or fleeing or amount <= 0:
			return
		health -= clampi(amount, 30, HP)
		_push = (global_position - source).normalized() * 150.0
		GameAudio.play("hit", 200)
		if health <= 0:
			_scatter()

	func knock_back(source: Vector2, push: float) -> void:
		_push = (global_position - source).normalized() * push * 6.0

	func _scatter() -> void:
		gone = true
		_leave_groups()
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.5)
		tween.tween_callback(queue_free)

	func _leave_groups() -> void:
		for id in ["damageable", "party_foe", "locust_swarm"]:
			if is_in_group(id):
				remove_from_group(id)

	## Away, to `goal`, and gone there.
	func flee(goal: Vector2) -> void:
		fleeing = true
		_goal = goal
		_path = PackedVector2Array()
		_repath = 0.0
		gnawing = null
		_leave_groups()

	func _physics_process(delta: float) -> void:
		_t += delta
		z_index = 104 + int(global_position.y)
		queue_redraw()
		if gone or tunnels.world._scene_on or tunnels._busy or get_tree().paused:
			return
		if GroundGlitch.trapped(self):
			return
		left -= delta
		if not fleeing and left <= 0.0:
			flee(tunnels.at("hole_" + hole))
		var loader := tunnels.world.tiled_loader
		if _push.length() > 4.0:
			var pushed := global_position + _push * delta
			if loader.is_walkable_position(pushed):
				global_position = pushed
			_push = _push.move_toward(Vector2.ZERO, 420.0 * delta)
			return
		if not fleeing:
			var target := tunnels.prey(global_position)
			if target == null:
				flee(tunnels.at("hole_" + hole))
				return
			_goal = target.global_position
		elif global_position.distance_to(_goal) < 18.0 or left < -12.0:
			_scatter()
			return
		_repath -= delta
		if _repath <= 0.0:
			_repath = 0.35
			_look(loader)
		var next := global_position
		var pace := (FLEE_SPEED if fleeing else SPEED) * delta
		if is_instance_valid(gnawing):
			var rect := gnawing.wall_rect().grow(5.0)
			next = global_position.move_toward(global_position.clamp(rect.position, rect.end), pace)
		elif global_position.distance_to(_goal) < 26.0:
			next = global_position.move_toward(_goal, pace)
		elif not _path.is_empty():
			while _index < _path.size() - 1 and global_position.distance_to(_path[_index]) < 5.0:
				_index += 1
			next = global_position.move_toward(_path[_index], pace)
		if not fleeing:
			next = _outside_shields(next, pace)
		if next == global_position or loader.is_walkable_position(next) or not loader.is_walkable_position(global_position):
			global_position = next

	## The way to the prey, or the wall in the way of it.
	func _look(loader: TiledLoader) -> void:
		gnawing = null
		_path = loader.get_walk_path(global_position, _goal)
		_index = 1 if _path.size() > 1 else 0
		if fleeing or _path.size() * 8.0 <= global_position.distance_to(_goal) * 1.8 + 60.0 and not _path.is_empty():
			return
		var best := INF
		for wall: GroundGlitch in get_tree().get_nodes_in_group("ground_wall"):
			var far := global_position.distance_to(wall.wall_rect().get_center())
			if far < 130.0 and far < best:
				best = far
				gnawing = wall

	## Nothing gets into the shield; what was inside when it went up is pushed out.
	func _outside_shields(next: Vector2, pace: float) -> Vector2:
		for shield in tunnels.shields():
			if shield.is_queued_for_deletion():
				continue
			var middle: Vector2 = shield.global_position
			var offset := next - middle
			offset.y /= 0.75
			var keep: float = shield.radius + 8.0
			if offset.length() < keep:
				var out := offset.normalized() if offset.length() > 1.0 else Vector2.UP
				# It slides round the bubble instead of standing still.
				out = out.rotated(sin(_t * 2.0) * 0.05)
				var edge := middle + Vector2(out.x, out.y * 0.75) * keep
				return global_position.move_toward(edge, pace * 2.4)
		return next

	func _draw() -> void:
		var spread := Vector2(17, 11) * (1.0 if not gone else 2.4)
		draw_set_transform(Vector2(0, -8), 0.0, Vector2(1.0, 0.65))
		draw_circle(Vector2.ZERO, spread.x * 0.95, Color(0.12, 0.1, 0.14, 0.26))
		draw_set_transform(Vector2.ZERO)
		var shown := int(COUNT * (0.4 + 0.6 * maxi(health, 0) / float(HP)))
		for i in shown:
			var a := i * 2.39996
			var far := sqrt(float(i + 1) / COUNT)
			var place := Vector2(cos(a + _t * (2.2 + sin(i))) * spread.x * far, sin(a * 1.3 + _t * (2.6 + cos(i))) * spread.y * far - 9.0) + Vector2(sin(_t * 9.0 + i), cos(_t * 11.0 + i)) * 2.0
			place = place.round()
			draw_rect(Rect2(place, Vector2(3, 1) if i % 3 == 0 else Vector2(2, 1)), Color("2a2430"))
			if int(_t * 18.0 + i) % 2:
				draw_rect(Rect2(place + Vector2(0, -1), Vector2(2, 1)), Color(0.75, 0.88, 0.5, 0.85))
		for i in 3:
			var a := _t * (3.0 + i * 0.7) + i * 2.1
			var place := (Vector2(cos(a) * spread.x * 0.7, sin(a * 1.4) * spread.y * 0.7 - 11.0)).round()
			var flip := -sin(a) < 0.0
			draw_set_transform(place, 0.0, Vector2(-0.5 if flip else 0.5, 0.5))
			draw_texture(_locust, -_locust.get_size() / 2.0)
		draw_set_transform(Vector2.ZERO)


## Žeravica's fire. It spreads over the floor of the tunnels from cell to cell of the walking grid,
## so a wall holds it, a shield holds it, and it goes round by every passage that is open. The
## stone floor of the dock has nothing for it to burn.
class TunnelFire extends Node2D:
	const GREEN := Color("5dff6a")
	const PALE := Color("e6ffb0")
	const DARK := Color("1f8a3a")
	const CELL := 8.0
	const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	var tunnels: GrainTunnels
	var clock := 0.0
	var at_shield := false
	var dying := false
	var burning: Dictionary = {}         # cell -> when it caught
	var front: Dictionary = {}           # cell -> when it will catch
	var _limit := 0.0
	var _t := 0.0

	func setup(owner_tunnels: GrainTunnels, from: Vector2) -> void:
		tunnels = owner_tunnels
		name = "TunnelFire"
		z_index = 90
		_limit = tunnels.at("quay_steps").x - 44.0
		front[cell_of(from)] = 0.0

	static func cell_of(place: Vector2) -> Vector2i:
		return Vector2i((place / CELL).floor())

	static func middle(cell: Vector2i) -> Vector2:
		return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL

	func run(seconds: float) -> void:
		if dying:
			return
		clock += seconds
		at_shield = false
		var shields := tunnels.shields()
		var loader := tunnels.world.tiled_loader
		# A long first step is made in several rounds: a cell that catches adds its neighbours.
		for round_number in 60:
			var caught := 0
			for cell: Vector2i in front.keys():
				if front[cell] > clock:
					continue
				var place := middle(cell)
				if not loader.is_walkable_position(place):
					front[cell] = clock + 0.1
					continue
				if shields.any(func(s: Node) -> bool: return not s.is_queued_for_deletion() and s.covers(place)):
					at_shield = true
					front[cell] = clock + 0.02
					continue
				var when: float = front[cell]
				front.erase(cell)
				burning[cell] = when
				caught += 1
				for step in STEPS:
					var next: Vector2i = cell + step
					if burning.has(next) or middle(next).x > _limit:
						continue
					# Nothing slips between two blocked cells that touch at a corner.
					if step.x != 0 and step.y != 0 and not (loader.is_walkable_position(middle(cell + Vector2i(step.x, 0))) and loader.is_walkable_position(middle(cell + Vector2i(0, step.y)))):
						continue
					if not _floor(loader, middle(next)):
						continue
					var arrive := when + CELL * Vector2(step).length() / GrainTunnels.FIRE_SPEED
					if not front.has(next) or front[next] > arrive:
						front[next] = arrive
			if caught == 0:
				break

	## Open floor, or floor under a wall that will fall again.
	func _floor(loader: TiledLoader, place: Vector2) -> bool:
		if loader.is_walkable_position(place):
			return true
		for wall: GroundGlitch in get_tree().get_nodes_in_group("ground_wall"):
			if wall.wall_rect().has_point(place):
				return true
		return false

	func burns(place: Vector2) -> bool:
		return burning.has(cell_of(place)) and not tunnels.covered(place)

	func touches(wall: GroundGlitch) -> bool:
		var rect := wall.wall_rect().grow(CELL)
		for y in range(int(rect.position.y / CELL), int(rect.end.y / CELL) + 1):
			for x in range(int(rect.position.x / CELL), int(rect.end.x / CELL) + 1):
				if burning.has(Vector2i(x, y)):
					return true
		return false

	## The nearest of the cells that caught in the last moments, or Vector2.INF.
	func nearest(place: Vector2) -> Vector2:
		var best := Vector2.INF
		for cell: Vector2i in front:
			var there := middle(cell)
			if best == Vector2.INF or place.distance_squared_to(there) < place.distance_squared_to(best):
				best = there
		return best

	func distance_to(place: Vector2) -> float:
		var there := nearest(place)
		return place.distance_to(there) if there.is_finite() else INF

	func _process(delta: float) -> void:
		_t += delta
		if dying:
			modulate.a = maxf(0.0, modulate.a - delta * 0.35)
		queue_redraw()

	func _draw() -> void:
		var camera := tunnels.world._camera
		if camera == null:
			return
		var view := get_viewport_rect().size / camera.zoom
		var shown := Rect2(camera.get_screen_center_position() - view / 2.0, view).grow(24.0)
		var tongues: Array[Vector3] = []
		for cell: Vector2i in burning:
			var place := middle(cell)
			if not shown.has_point(place):
				continue
			var age: float = clock - burning[cell]
			draw_rect(Rect2(place - Vector2(4, 4), Vector2(8, 8)), Color(0.36, 1.0, 0.42, 0.34) if age < 1.6 else Color(0.1, 0.2, 0.1, 0.4))
			var pick := posmod(cell.x * 7 + cell.y * 13, 10)
			if pick < (6 if age < 1.6 else 2):
				tongues.append(Vector3(place.x + pick - 3.0, place.y + 4.0, (17.0 if age < 1.6 else 9.0) * (0.75 + 0.05 * pick)))
		tongues.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
		for tongue in tongues:
			var foot := Vector2(tongue.x, tongue.y)
			var tall := tongue.z * (0.82 + 0.26 * sin(_t * 13.0 + tongue.x * 1.7 + tongue.y))
			var lean := (sin(_t * 9.0 + tongue.x) * 0.14 + 0.05) * tall
			for part in [[1.0, DARK], [0.68, GREEN], [0.36, PALE]]:
				var h: float = tall * part[0]
				var w: float = tall * part[0] * 0.42
				draw_primitive(PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(-w * 0.7, -h * 0.45), foot + Vector2(w * 0.7, -h * 0.4), foot + Vector2(w, 0)]), PackedColorArray([part[1], part[1], part[1], part[1]]), PackedVector2Array())
				draw_primitive(PackedVector2Array([foot + Vector2(-w * 0.7, -h * 0.45), foot + Vector2(lean * part[0], -h), foot + Vector2(w * 0.7, -h * 0.4)]), PackedColorArray([part[1], part[1], part[1]]), PackedVector2Array())
