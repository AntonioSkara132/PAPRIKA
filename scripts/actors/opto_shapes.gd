extends Node2D

## Opto has SUPPLY shield material. Every shape he has out takes up its share for as long
## as it exists (no refill over time): put it away, or have it broken, and the share is free.
const SUPPLY := 100.0
const COST := {"hammer": 50, "cage": 50, "hand": 50}
const KEYS := {"hammer": "F Hammer", "cage": "B Cage", "hand": "Y Hand"}
const SHIELD_COST := 60
## A shape that is broken (plates smashed, cage torn open) keeps its share for this long.
const BROKEN_LOCK_SECONDS := 4.0
const ACTION := {"hammer": "glitch_trap", "cage": "glitch_wall", "hand": "glitch_wave"}
const GOLD := Color("ffda46")
const LIGHT := Color("fff8ba")
const AMBER := Color("c27319")
const RADIUS := 32.0
const REACH := 92.0
const WIDTH := 16.0
const CAGE_SECONDS := 4.0
## The Shield Cage is taken out for now, in the story and in the arena: with this off
## nobody knows it, even in a save that has its flag (knows). It may come back later.
const CAGE_ON := false
## One blow of the Hammer or the Hand; the next starts after it.
const IMPACT_SECONDS := 0.48
## Once the Hammer or the Hand has shoved an enemy, neither moves it again for this long.
const PUSH_REST := 3.0
## Shield Armour, from the cruiser escape on: plates that stay on and hold ARMOUR_RESERVE
## material. Hits wear the plates down before his health; after ARMOUR_REGROW_DELAY
## seconds without a hit they grow back at ARMOUR_REGROW per second.
const ARMOUR_FLAG := "phoenix_cruiser_cell_open"
const ARMOUR_RESERVE := 40
const ARMOUR_POOL := 40.0
const ARMOUR_STAT := 10
const ARMOUR_REGROW_DELAY := 4.0
const ARMOUR_REGROW := 5.0
const CYAN := Color("7ef2ff")

## True while the Hammer's blow is dealt out: a shellback (BigLocust) cracks only under it.
static var hammering := false

var opto: OptoFighter
## Free material (SUPPLY minus what his shapes take up).
var available: float:
	get:
		return SUPPLY - occupied()
	set(_value):
		pass
## Hammer and Hand while he holds them; his attack swings the last one raised.
var held: Array[String] = []
## The Shield Armour, painted over Opto's 16x24 sprite: {sprite row: pixels}.
## The last piece falls off first.
const ARMOUR_COLORS := {"D": Color("76501a"), "S": Color("c08a2c"), "G": Color("ecc044"), "L": Color("fff0a0"), "C": Color("7ef2ff")}
const ARMOUR_ART: Array[Dictionary] = [
	# Collar and breastplate.
	{9: ".....DSSSSD", 10: ".....LGGGGS", 11: ".....LGCCGS", 12: ".....GGCCGS", 13: ".....SGGGSS", 14: ".....DSGGSD", 15: ".....GGSSGS"},
	# Shoulder plates.
	{9: "...DD......DD", 10: "..DLGD....DGSD", 11: "..DGGD....DGSD", 12: "..DSSD....DSSD"},
	# Belt and thigh plates.
	{16: ".....DDCCDD", 17: ".....LGS.LGS", 18: ".....GSD.GSD"},
	# Gauntlets.
	{13: "...LG......GS", 14: "...GS......GS", 15: "...DD......DD"},
	# Knees and shins.
	{19: "....DLGDDLGD", 20: "....DGSDDGSD", 21: "....DGSDDGSD"},
]
var _armour_pieces: Array[Sprite2D] = []
## Shares still locked by broken shapes: [amount, seconds left].
var locked: Array = []
var aiming := ""
## Seconds until each shoved enemy (by instance id) can be shoved again.
var _braced := {}
var impact := ""
var impact_left := 0.0
var origin := Vector2.ZERO
var aim := Vector2.RIGHT
var cage_left := 0.0
var center := Vector2.ZERO
var caught: Array[Enemy] = []
var cargo := Vector2.INF
var cargo_motion := Vector2.ZERO
var _cart_hits: Array[Enemy] = []
var _hud: Label
var armour_on := false:
	set(value):
		armour_on = value
		if is_instance_valid(opto):
			opto.refresh_armor()
var plates := ARMOUR_POOL
var _since_hit := 99.0

static func armour_known() -> bool:
	return GameState.defeated_persistent_enemies.has(ARMOUR_FLAG)

func occupied() -> float:
	var total := 0.0
	for shape in held:
		total += COST[shape]
	if cage_left > 0.0:
		total += COST["cage"]
	if armour_on:
		total += ARMOUR_RESERVE
	if opto.shield_up() or opto.casting == "shield":
		total += SHIELD_COST
	for lock: Array in locked:
		total += float(lock[0])
	return total

func lock(amount: float) -> void:
	locked.append([amount, BROKEN_LOCK_SECONDS])

func cap() -> float:
	return SUPPLY - occupied() + available_reserve()

func available_reserve() -> float:
	return 0.0

func short_of(cost: float, what: String) -> bool:
	if available >= cost:
		return false
	GameState.notify("%s needs %d free shield material (%d free)." % [what, int(cost), int(available)])
	return true

## C: plates on or off. Off gives the material back; on ends the bubble shield.
func toggle_armour() -> bool:
	if not armour_known() or opto.down or opto.casting == "shield":
		return false
	if armour_on:
		armour_on = false
	else:
		# Armour and the bubble shield are never up together.
		opto.end_shield()
		if short_of(ARMOUR_RESERVE, "Shield Armour"):
			return false
		armour_on = true
	queue_redraw()
	return true

## Takes what the plates can from a hit; returns what is left for his health.
func absorb(amount: int) -> int:
	if not armour_on or amount <= 0 or GameData.phased_blow:
		return amount
	_since_hit = 0.0
	var taken := mini(amount, ceili(plates))
	plates = maxf(plates - taken, 0.0)
	return amount - taken

## Remove broken plates after the hit so their armor stat applies to any damage left over.
func break_spent_plates() -> void:
	if not armour_on or plates > 0.0:
		return
	armour_on = false
	plates = ARMOUR_POOL
	lock(ARMOUR_RESERVE)
	GameState.notify("The Shield Armour breaks.")

static func knows(shape: String) -> bool:
	return (CAGE_ON or shape != "cage") and GameState.defeated_persistent_enemies.has("phoenix_cruiser_" + shape)

func _ready() -> void:
	opto = get_parent() as OptoFighter
	top_level = true
	global_position = Vector2.ZERO
	z_index = 3790
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(9, 321)
	_hud.add_theme_color_override("font_color", GOLD)
	_hud.add_theme_color_override("font_outline_color", Color("181127"))
	_hud.add_theme_constant_override("outline_size", 3)
	_hud.add_theme_font_size_override("font_size", 9)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.hide()
	layer.add_child(_hud)

func _available() -> bool:
	return (opto.controlled or opto.brain != null) and opto.fights and not opto.down and opto.is_physics_processing() \
		and opto._world != null and opto._world.player != null and not opto._world.player.ui_is_open() \
		and not get_tree().paused and not (opto._world.has_method("only_walk_and_talk") and opto._world.call("only_walk_and_talk"))

func handle(event: InputEvent) -> bool:
	if not opto.controlled or not _available():
		aiming = ""
		return false
	if aiming != "" and event.is_action_pressed("pause"):
		aiming = ""
		return true
	for shape: String in ACTION:
		if not knows(shape):
			continue
		if event.is_action_pressed(ACTION[shape]) and shape != "cage":
			toggle_held(shape)
			return true
		if event.is_action_pressed(ACTION[shape]):
			aiming = shape
			return true
		if aiming == shape and event.is_action_released(ACTION[shape]):
			aiming = ""
			cast(shape, opto.facing)
			return true
	return false

## F or Y: takes the Hammer or the Hand out, or puts it away.
func toggle_held(shape: String) -> bool:
	if held.has(shape):
		held.erase(shape)
		queue_redraw()
		return true
	if short_of(COST[shape], "Shield " + shape.capitalize()):
		return false
	held.append(shape)
	queue_redraw()
	return true

## His attack while he holds a shape: it strikes the way he faces.
func swing() -> bool:
	if held.is_empty() or impact_left > 0.0:
		return false
	return cast(held[-1], opto.facing)

func cast(shape: String, direction: Vector2) -> bool:
	if not _available() or not COST.has(shape) or not knows(shape) or direction.is_zero_approx():
		return false
	if impact_left > 0.0 or opto.rolling() or opto.casting != "" or KizaruSeal.stops(opto):
		return false
	if shape == "cage" and cage_left > 0.0:
		GameState.notify("The cage is still up.")
		return false
	if shape == "cage" and short_of(COST[shape], "Shield Cage"):
		return false
	origin = opto.global_position
	aim = direction.normalized()
	var at := origin + aim * (56.0 if shape == "cage" else 38.0)
	if shape != "hand" and not _clear(at):
		GameState.notify("Something is in the way.")
		return false
	impact = shape
	impact_left = IMPACT_SECONDS
	if shape == "cage":
		center = at
		cage_left = CAGE_SECONDS
	elif shape == "hammer":
		opto._world.shake_camera(0.18, 3.0)
		# The Hammer beats out fires (Žeravica's) where it comes down.
		for node in get_tree().get_nodes_in_group("hammer_puts_out"):
			if node is Node2D and node.global_position.distance_to(at) <= RADIUS + 10.0:
				node.put_out()
		# And it breaks the knees of BugBeard's ship (LocustShip), if the foot is held.
		for node in get_tree().get_nodes_in_group("hammer_breaks"):
			node.hammered(at)
	elif cargo.is_finite() and _in_hand(cargo) and _clear(cargo):
		cargo_motion = aim * 125.0
		_cart_hits.clear()
	for swarm in get_tree().get_nodes_in_group("locust_swarm"):
		var there: Vector2 = swarm.global_position
		if shape != "cage" and (_in_hand(there) if shape == "hand" else there.distance_to(at) <= RADIUS):
			swarm.take_damage(OptoFighter.trained_damage(32 if shape == "hammer" else 18), opto.global_position)
	hammering = shape == "hammer"
	for enemy in _foes():
		var p := enemy.global_position
		if not (_in_hand(p) if shape == "hand" else p.distance_to(at) <= RADIUS) or not _clear(p):
			continue
		if shape == "cage":
			caught.append(enemy)
			if enemy is RajaTiger:
				enemy._cancel_attack()
				enemy.shout("Rrr...!")
		else:
			_hit(enemy, 32 if shape == "hammer" else 18, aim, 30.0 if shape == "hammer" else 58.0)
	hammering = false
	KizaruSeal.power_used(opto, shape)
	queue_redraw()
	return true

func _foes() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group("damageable"):
		if node is Enemy and node.visible and node.health > 0 and not node.is_queued_for_deletion():
			result.append(node)
	# The potion prevents picking Greblo as a target. A blow aimed through his position still hits.
	for node in get_tree().get_nodes_in_group("unseen"):
		if node is HangarGreblo and not node.has_escaped and not node in result:
			result.append(node)
	return result

func _clear(p: Vector2) -> bool:
	var floor_map := opto._world.tiled_loader
	return floor_map == null or (floor_map.is_walkable_position(p) and opto._clear_line(p))

func _in_hand(p: Vector2) -> bool:
	var offset := p - origin
	return absf(offset.cross(aim)) <= WIDTH and offset.dot(aim) >= 0 and offset.dot(aim) <= REACH

func _hit(enemy: Enemy, damage: int, direction: Vector2, push: float) -> void:
	enemy.take_damage(OptoFighter.trained_damage(damage), opto.global_position)
	if not is_instance_valid(enemy) or enemy.health <= 0 or enemy.is_queued_for_deletion() or enemy in caught:
		return
	if enemy is GrebloDouble or (enemy is SokolEnemy and enemy.has_escaped):
		return
	# An enemy he has just shoved is braced for a while: blows hurt it but don't move it.
	var id := enemy.get_instance_id()
	if _braced.has(id):
		return
	_braced[id] = PUSH_REST
	opto.shove(enemy, direction, push)

func reset() -> void:
	aiming = ""
	armour_on = false
	held.clear()
	locked.clear()
	impact_left = 0.0
	cage_left = 0.0
	caught.clear()
	_braced.clear()
	cargo = Vector2.INF
	cargo_motion = Vector2.ZERO
	_cart_hits.clear()
	_hud.hide()
	queue_redraw()

func step(delta: float) -> void:
	var active := _available()
	if not active:
		aiming = ""
	_hud.visible = false
	impact_left = maxf(0.0, impact_left - delta)
	for id: int in _braced.keys():
		_braced[id] = float(_braced[id]) - delta
		if float(_braced[id]) <= 0.0:
			_braced.erase(id)
	if cage_left > 0.0:
		_step_cage(delta)
	for lock: Array in locked:
		lock[1] = float(lock[1]) - delta
	locked = locked.filter(func(lock: Array) -> bool: return float(lock[1]) > 0.0)
	_since_hit += delta
	if armour_on and _since_hit >= ARMOUR_REGROW_DELAY:
		plates = minf(ARMOUR_POOL, plates + ARMOUR_REGROW * delta)
	if knows("hand"):
		_step_cart(delta)
	queue_redraw()

func _step_cage(delta: float) -> void:
	cage_left = maxf(0.0, cage_left - delta)
	for enemy in caught:
		if not is_instance_valid(enemy) or enemy.health <= 0 or (enemy is SokolEnemy and enemy.has_escaped):
			continue
		var offset := enemy.global_position - center
		if offset.length() > RADIUS - 7:
			enemy.move_and_collide(offset.limit_length(RADIUS - 7) - offset)
		if enemy is RajaTiger:
			# Three blows from inside buckle the bars. Stop a pounce at the bars too.
			if enemy.attack == "pounce":
				enemy._cancel_attack()
			var elapsed := CAGE_SECONDS - cage_left
			if floori(elapsed / 0.6) > floori((elapsed - delta) / 0.6):
				opto._world.shake_camera(0.12, 2.0)
				if elapsed >= 1.79:
					enemy.shout("RAAAH!")
					cage_left = 0.0
					lock(COST["cage"])
	if cage_left <= 0:
		caught.clear()

func _step_cart(delta: float) -> void:
	# A low wheeled crate can cross the floor without moving Greblo's fixed cover.
	if not cargo.is_finite():
		for node in get_tree().get_nodes_in_group("greblo_double"):
			if not node.is_queued_for_deletion():
				cargo = Vector2(opto._world.call("marker", "deck_rect_origin")) + Vector2(1848, 610)
				break
	if cargo_motion.is_zero_approx():
		return
	var motion := cargo_motion.limit_length(delta * 230)
	for corner in [Vector2(-9,-5), Vector2(9,-5), Vector2(-9,5), Vector2(9,5)]:
		if not opto._world.tiled_loader.is_walkable_position(cargo + motion + corner):
			cargo_motion = Vector2.ZERO
			return
	cargo += motion
	cargo_motion -= motion
	for enemy in _foes():
		if not enemy in _cart_hits and enemy.global_position.distance_to(cargo) < 18.0:
			_cart_hits.append(enemy)
			_hit(enemy, 44, motion.normalized(), 24.0)

func _draw() -> void:
	_show_armour()
	if not opto.visible:
		return
	if not held.is_empty() and impact_left <= 0.0 and not opto.down:
		var hand_at := opto.global_position + Vector2(opto.facing.x * 8.0 if absf(opto.facing.x) > 0.1 else 7.0, -12)
		if held[-1] == "hammer":
			_box(hand_at + Vector2(-1, -12), Vector2(2, 12), AMBER)
			_box(hand_at + Vector2(-5, -17), Vector2(10, 6), GOLD)
		else:
			_box(hand_at + Vector2(-4, -6), Vector2(8, 8), GOLD)
	if aiming != "":
		var p := opto.global_position
		var d := opto.facing.normalized()
		if aiming == "hand":
			draw_line(p, p + d * REACH, Color(GOLD, 0.23), WIDTH*2)
			for edge: float in [-WIDTH, WIDTH]:
				var a := p + d.orthogonal() * edge
				draw_line(a, a + d * REACH, GOLD)
		else:
			var target := p + d * (56 if aiming == "cage" else 38)
			var color := GOLD if _clear(target) else Color("ff6740")
			draw_circle(target, RADIUS, Color(color, 0.2))
			draw_arc(target, RADIUS, 0, TAU, 30, color, 1.5)
			draw_line(p, target, color)
	if cage_left > 0:
		var strain := caught.any(func(e) -> bool: return is_instance_valid(e) and e is RajaTiger)
		var pressure := (CAGE_SECONDS - cage_left) / 1.8 if strain else 0.0
		var bend := pressure * (3.0 + 2.0 * sin(cage_left * 33.0))
		var rim := GOLD.lerp(Color("ff8146"), pressure)
		var roof := center - Vector2(0, 29)
		for v in [center, roof]:
			draw_arc(v, RADIUS, 0, TAU, 24, rim, 2)
		for i in 12:
			var radial := Vector2.RIGHT.rotated(i * TAU / 12)
			var base := center + radial * RADIUS
			var middle := base - Vector2(0, 15) + radial * bend
			draw_line(base, middle, Color(rim, 0.75), 2)
			draw_line(middle, roof + radial * RADIUS, Color(LIGHT, 0.7), 2)
	if impact_left <= 0.0:
		return
	var t := 1.0 - impact_left / IMPACT_SECONDS
	if impact == "hammer":
		var p := origin + aim * 38
		draw_arc(p, lerpf(8, RADIUS, t), 0, TAU, 24, Color(LIGHT, 1.0-t), 3)
		draw_set_transform(p - Vector2(0, 3 + 22 * maxf(0, 1 - 5*t)), aim.angle() + 0.6*t*t)
		_box(Vector2(-36, -2), Vector2(33, 5), AMBER)
		_box(Vector2(-9,-16), Vector2(18,32), GOLD)
		for y in [-18, 14]:
			_box(Vector2(-11, y), Vector2(22,4), AMBER)
	elif impact == "hand":
		var hand := origin + aim * (15.0 + 60.0 * sin(PI*t))
		draw_line(origin, hand, Color(GOLD,0.5), 10)
		draw_set_transform(hand, aim.angle())
		_box(Vector2(-12,-11), Vector2(16,22), GOLD)
		for i in 4:
			_box(Vector2(4, i*5-10), Vector2(13 - absf(i-1)*2, 5), GOLD)
		_box(Vector2(-9, 10), Vector2(15, 5), AMBER)

## Shows the armour on Opto's sprite; one piece falls off for each fifth of the pool that is gone.
func _show_armour() -> void:
	if _armour_pieces.is_empty():
		if not armour_on or opto._sprite == null:
			return
		for rows: Dictionary in ARMOUR_ART:
			var piece := Sprite2D.new()
			piece.texture = _armour_texture(rows)
			piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			piece.centered = false
			opto._sprite.add_child(piece)
			_armour_pieces.append(piece)
	var left := ceili(plates / (ARMOUR_POOL / ARMOUR_ART.size())) if armour_on else 0
	for i in _armour_pieces.size():
		_armour_pieces[i].visible = i < left

static func _armour_texture(rows: Dictionary) -> ImageTexture:
	var image := Image.create_empty(16, 24, false, Image.FORMAT_RGBA8)
	for y: int in rows:
		var row: String = rows[y]
		for x in row.length():
			if ARMOUR_COLORS.has(row[x]):
				image.set_pixel(x, y, ARMOUR_COLORS[row[x]])
	return ImageTexture.create_from_image(image)

func _box(at: Vector2, size: Vector2, fill: Color) -> void:
	draw_rect(Rect2(at, size), fill)
	draw_rect(Rect2(at, size), LIGHT, false)
