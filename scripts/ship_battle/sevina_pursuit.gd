class_name SevinaPursuit
extends ShipBattle

## The existing broadside and hook controls, with separate external targets.
## The marked passenger compartment cannot be damaged. Shots into it are refused
## and reported, rather than secretly injuring children. Disable the exposed
## drive and one gun, then catch the external service collar with the old hook.
var external_health := {"drive": 52, "port_gun": 26, "starboard_gun": 26}
var protected_shots := 0
const PART_OFFSETS := {"drive": Vector2(-42, 0), "port_gun": Vector2(0, -38), "starboard_gun": Vector2(0, 38)}
const HOSTAGE_OFFSET := Vector2(20, 0)
const PART_RADIUS := 11.0
var spear_wait := 2.0
var spear_warning := 0.0
var spear_aims: Dictionary = {}

func start(_ship_id: String = "sevina_ship") -> void:
	super.start("sevina_ship")
	external_health = {"drive": 52, "port_gun": 26, "starboard_gun": 26}
	player.position = Vector2(420, 650)
	player.heading = -0.15
	player.speed = player.max_speed
	enemy.position = Vector2(700, 550)
	enemy.heading = -0.15
	enemy.speed = enemy.max_speed
	current_strength = 0.0
	enemy.max_hull = 104
	enemy.hull = 104
	_follow_camera()

func part_position(id: String) -> Vector2:
	return enemy.position + Vector2(PART_OFFSETS[id]).rotated(enemy.heading)

func hostage_position() -> Vector2:
	return enemy.position + HOSTAGE_OFFSET.rotated(enemy.heading)

func ready_to_board() -> bool:
	return external_health["drive"] <= 0 and (external_health["port_gun"] <= 0 or external_health["starboard_gun"] <= 0)

func boarded_by_hook() -> bool:
	return ready_to_board()

func _hook_targets() -> Array[BattleShip]:
	# No free tow before disabling the drive. The hook still flies straight.
	var result: Array[BattleShip] = []
	if ready_to_board():
		result.append(enemy)
	return result

func fire_hook() -> bool:
	if not ready_to_board():
		_radio_queue.append(["Veki", "Drive and one gun first. The hook won't hold at this speed."])
	return super.fire_hook()

func _damage(ship: BattleShip, amount: int) -> void:
	if ship == player:
		super._damage(ship, amount)
	# Enemy hull is not a target in this rescue; only external modules are.

func _tick_tnt(delta: float) -> void:
	for barrel: Dictionary in tnt.duplicate():
		barrel["pos"] += barrel["vel"] * delta
		barrel["vel"] *= maxf(0.0, 1.0 - TNT_DRAG * delta)
		barrel["fuse"] -= delta
		barrel["angle"] += barrel["spin"] * delta
		var touch := false
		for id: String in PART_OFFSETS:
			if external_health[id] > 0 and part_position(id).distance_to(barrel["pos"]) < PART_RADIUS + 3.0:
				touch = true
		if hostage_position().distance_to(barrel["pos"]) < 15.0:
			touch = true
		if touch or barrel["fuse"] <= 0.0:
			_burst(barrel)
			tnt.erase(barrel)

func _burst(barrel: Dictionary) -> void:
	var at: Vector2 = barrel["pos"]
	if at.distance_to(hostage_position()) <= 22.0:
		protected_shots += 1
		if protected_shots == 1 or protected_shots % 6 == 0:
			_radio_queue.append(["Veki", "No shot there! Red compartment. Aim outside the hull."])
		return
	bursts.append({"pos": at, "time": 0.0, "size": TNT_BURST + 6.0})
	for id: String in PART_OFFSETS:
		if at.distance_to(part_position(id)) < PART_RADIUS + TNT_BURST and external_health[id] > 0:
			external_health[id] = maxi(0, int(external_health[id]) - int(barrel["damage"]))
			if external_health[id] == 0:
				_radio_queue.append(["Veki", "%s disabled." % id.replace("_", " ")])
	enemy.hull = maxi(1,int(external_health["drive"])+int(external_health["port_gun"])+int(external_health["starboard_gun"]))
	if ready_to_board():
		_say("hook_ready")

func _enemy_turn(delta: float) -> void:
	# A broad loop keeps the chase playable without a hidden escape timer.
	var destination := Vector2(1280, 260) if enemy.position.x < 1200 and enemy.position.y > 320 else Vector2(300, 750)
	if enemy.position.x < 380:
		destination = Vector2(1280, 260)
	var desired := (destination - enemy.position).angle()
	enemy.max_speed = 28.0 if external_health["drive"] <= 0 else 72.0
	enemy.speed = minf(enemy.speed, enemy.max_speed)
	enemy.steer_and_move(clampf(angle_difference(enemy.heading, desired) * 1.8, -1.0, 1.0), 1.0, Vector2.ZERO, delta)
	_keep_in_arena(enemy)
	if spear_warning > 0.0:
		spear_warning -= delta
		if spear_warning <= 0.0:
			for id: String in spear_aims:
				if external_health[id] <= 0: continue
				var at := part_position(id)
				bolts.append({"pos":at,"vel":Vector2(spear_aims[id])*155.0,"life":2.4,"turn":0.0,"damage":4,"owner":enemy})
			spear_aims.clear()
	else:
		spear_wait -= delta
		if spear_wait <= 0.0:
			spear_wait = 2.4
			for id: String in ["port_gun","starboard_gun"]:
				if external_health[id] > 0 and part_position(id).distance_to(player.position) < 320.0:
					spear_aims[id] = (player.position-part_position(id)).normalized()
			if not spear_aims.is_empty(): spear_warning = 0.7

func _draw() -> void:
	var drawn_bolts := bolts
	bolts = []
	super._draw()
	bolts = drawn_bolts
	if enemy == null:
		return
	for id: String in PART_OFFSETS:
		var at := part_position(id) - camera
		var colour := Color("6dd9c4") if external_health[id] > 0 else Color("6b7078")
		draw_circle(at, PART_RADIUS, Color("25343d"))
		draw_arc(at, PART_RADIUS, 0, TAU, 20, colour, 1.5)
		_text(at + Vector2(-16, -16), id.replace("_gun", "").to_upper(), colour, 8)
	var protected_at := hostage_position() - camera
	draw_rect(Rect2(protected_at - Vector2(13, 10), Vector2(26, 20)), Color("f08c86"), false, 2)
	_text(protected_at + Vector2(-18, 24), "CHILDREN", Color("f08c86"), 8)
	for bolt: Dictionary in bolts:
		_draw_spear(Vector2(bolt["pos"])-camera,Vector2(bolt["vel"]).normalized())
	for id: String in spear_aims:
		var at := part_position(id)-camera
		draw_line(at,at+Vector2(spear_aims[id])*160.0,Color(1.0,0.7,0.3,0.45),1)
	_panel(Rect2(160, 65, 320, 30), GOLD)
	_text(Vector2(168, 78), "R HOOK: READY" if ready_to_board() else "Disable teal DRIVE + one GUN. Red = no fire.", GOLD, 10)
	_text(Vector2(168, 90), "WASD steer / Q,E broadside / Shift turbo", CREAM, 9)

func _draw_spear(at: Vector2, direction: Vector2) -> void:
	draw_line(at-direction*10.0,at+direction*6.0,Color("d0b064"),2)
	draw_colored_polygon(PackedVector2Array([at+direction*10.0,at+direction*3.0+direction.orthogonal()*3.0,at+direction*3.0-direction.orthogonal()*3.0]),GOLD)
