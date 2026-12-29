class_name KizaruObstacles
extends Node

## What stands between the party and the bridge of Dvornik's Istrator ship
## (SmokvaWorld). Each part is passed with one companion's own power, so the
## player has to switch into his body (2 Donat, 3 Davor, 4 Opto; Shift is the
## power):
##
## - The bridge door is held by two gold bolts worked from elsewhere, and stays
##   shut until both are drawn (SmokvaWorld._sync_kizaru_doors asks
##   bridge_bolted()).
## - One is a lever on the Radio Room's north wall (upper deck). The Lasta's
##   shot broke the floor in front of it: Davor leaps the hole
##   (RaidSoldier.controlled_leap), pulls the lever and drops a loose plank
##   across it ("kz_lever_pulled").
## - The other is a bolt inside the Armoury's weapon cage (main deck), locked,
##   with the key nowhere. Donat's Glitch Dash takes him through the bars
##   (DonatFighter.glitch_dash); he draws the bolt and opens the cage from the
##   inside ("kz_cage_bolt").
## - A bolt thrower by the bridge door in the Records Office shoots at the
##   party. Its bolts stop at Opto's shield (OptoFighter.raise_shield), so the
##   party crosses inside it and breaks the thrower ("kz_thrower_broken").
##
## Each companion has a line the first time the party comes near his part
## ("kz_hint_<id>"), and the door has one too. The hole and the bars are the
## walkable cells round a small pocket of floor, closed as door groups added to
## the walking grid at run time (TiledLoader.add_runtime_group) and drawn here.

## The pockets, as cell offsets from a map marker: [marker, first cell, last cell].
const LEVER_POCKET := ["kz_upper_microphone", Vector2i(-7, -5), Vector2i(-5, -4)]
const CAGE_POCKET := ["kz_main_armoury", Vector2i(0, -2), Vector2i(2, -2)]
## The bolt thrower, by the bridge door in the Records Office (room 11), in plan pixels.
const THROWER_AT := Vector2(454, 150)
const THROWER_RANGE := 230.0
const THROWER_RELOAD := 0.45
const THROWER_DAMAGE := 20
const THROWER_HEALTH := 160
const RECORDS_ROOM := 11

var world: SmokvaWorld
var thrower: BoltThrower
var lever_cells: Array[Vector2i] = []
var cage_cells: Array[Vector2i] = []
var _hole_art: RingArt
var _cage_art: RingArt
var _spots: Dictionary = {}
var _grouped := false

func _init(smokva: SmokvaWorld) -> void:
	world = smokva
	name = "KizaruObstacles"
	# Before the actors: a Glitch Dash into the bars can last a single frame.
	process_physics_priority = -1

static func flag(id: String) -> String:
	return "kz_" + id

func plan_to_world(deck: String, at: Vector2) -> Vector2:
	return (world.kz_rects["kz_" + deck] as Rect2).position + at * 2.0

func _tile() -> Vector2:
	return Vector2(world.tiled_loader.tile_size)

func _cell_centre(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * _tile()

## The pocket's cells.
func _pocket(spec: Array) -> Array[Vector2i]:
	var base := Vector2i((world.marker(spec[0]) / _tile()).floor())
	var cells: Array[Vector2i] = []
	for y in range(spec[1].y, spec[2].y + 1):
		for x in range(spec[1].x, spec[2].x + 1):
			cells.append(base + Vector2i(x, y))
	return cells

## The walkable cells round `pocket`, which close it off.
func _ring(pocket: Array[Vector2i]) -> Array[Vector2i]:
	var ring: Array[Vector2i] = []
	for cell in pocket:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var next := cell + Vector2i(dx, dy)
				if not pocket.has(next) and not ring.has(next) and world.tiled_loader.is_walkable_position(_cell_centre(next)):
					ring.append(next)
	return ring

func pocket_centre(cells: Array[Vector2i]) -> Vector2:
	var sum := Vector2.ZERO
	for cell in cells:
		sum += _cell_centre(cell)
	return sum / cells.size()

## True while the bridge door is still held by a bolt not yet drawn.
func bridge_bolted() -> bool:
	return world.kizaru_admins_waiting() and not (world.skamp_flight_flag(flag("lever_pulled")) and world.skamp_flight_flag(flag("cage_bolt")))

## Puts every part in the state its flags say. Called on a load.
func reset() -> void:
	if world.tiled_loader == null:
		return
	if not _grouped:
		_grouped = true
		lever_cells = _pocket(LEVER_POCKET)
		cage_cells = _pocket(CAGE_POCKET)
		var hole := _ring(lever_cells)
		var bars := _ring(cage_cells)
		world.tiled_loader.add_runtime_group("kz_hole", hole)
		world.tiled_loader.add_runtime_group("kz_cage", bars)
		_hole_art = RingArt.new()
		_hole_art.setup("hole", hole, lever_cells, _tile())
		world.actors_root.add_child(_hole_art)
		_cage_art = RingArt.new()
		_cage_art.setup("cage", bars, cage_cells, _tile())
		world.actors_root.add_child(_cage_art)
		_add_spot("lever", pocket_centre(lever_cells) + Vector2(0, -_tile().y * 0.5))
		_add_spot("cage_bolt", pocket_centre(cage_cells) + Vector2(0, -4))
		_add_spot("cage", pocket_centre(cage_cells) + Vector2(0, _tile().y * 2.0))
	reset_doors()
	if is_instance_valid(thrower):
		thrower.get_parent().remove_child(thrower)
		thrower.queue_free()
	thrower = null
	if world.kizaru_admins_waiting() and not world.skamp_flight_flag(flag("thrower_broken")):
		thrower = BoltThrower.new()
		thrower.setup(self, world._walkable(plan_to_world("main", THROWER_AT)))
		world.actors_root.add_child(thrower)
		thrower.name = "BoltThrower"
		thrower.defeated.connect(func(_id: String) -> void:
			world.set_skamp_flight_flag(flag("thrower_broken"))
			thrower = null
			GameState.notify("The bolt thrower falls over with a twang and a cloud of gold polish. The way to the bridge door is clear."))

## Opens or shuts the hole, the cage and the bridge door to match the flags.
func reset_doors() -> void:
	var pulled := world.skamp_flight_flag(flag("lever_pulled"))
	world.tiled_loader.set_group_blocked("kz_hole", not pulled)
	_hole_art.open = pulled
	_hole_art.queue_redraw()
	var drawn := world.skamp_flight_flag(flag("cage_bolt"))
	world.tiled_loader.set_group_blocked("kz_cage", not drawn)
	_cage_art.open = drawn
	_cage_art.queue_redraw()
	world._sync_kizaru_doors()

func _add_spot(id: String, at: Vector2) -> void:
	var spot := Spot.new()
	spot.name = "Spot_kz_obstacle_" + id
	spot.obstacles = self
	spot.spot_id = id
	spot.global_position = at
	world.actors_root.add_child(spot)
	_spots[id] = spot

## The text the interact key shows at spot `id`, or "" when there is nothing to do.
func spot_text(id: String) -> String:
	if not world.in_kizaru() or not world.kizaru_admins_waiting():
		return ""
	match id:
		"lever":
			return "" if world.skamp_flight_flag(flag("lever_pulled")) else "Pull the lever"
		"cage_bolt":
			return "" if world.skamp_flight_flag(flag("cage_bolt")) else "Draw the bolt"
		"cage":
			return "" if world.skamp_flight_flag(flag("cage_bolt")) else "Look at the cage"
	return ""

func use_spot(id: String) -> void:
	match id:
		"lever":
			world.set_skamp_flight_flag(flag("lever_pulled"))
			reset_doors()
			world._tell("Davor", "Pulled. Something went clunk a deck down. And here's a loose plank off the wall for the rest of you, so nobody else has to jump. My knees did that so yours wouldn't.")
		"cage_bolt":
			world.set_skamp_flight_flag(flag("cage_bolt"))
			reset_doors()
			world._tell("Donat", "Bolt's back. And the cage opens from the inside, look. Locked in, I'm a genius; locked out, they're idiots.")
		"cage":
			world._tell("", "A weapon cage, locked, painted gold. Inside, by the back wall, a big bolt on a rod that runs along the ceiling towards the bridge. The key isn't anywhere.")
	_bolts_line()

## Once both bolts are drawn, a line about the door.
func _bolts_line() -> void:
	if bridge_bolted() or world.skamp_flight_flag(flag("hint_bolts_drawn")):
		return
	world.set_skamp_flight_flag(flag("hint_bolts_drawn"))
	GameState.notify("Both bolts on the bridge door are drawn.")

func _physics_process(_delta: float) -> void:
	if not _grouped or world.player == null or not world.in_kizaru() or get_tree().paused or not world.kizaru_admins_waiting():
		return
	var actor := world.controlled_actor()
	if actor == null:
		return
	var deck := world.area().trim_prefix("kz_")
	if deck == "upper" and not world.skamp_flight_flag(flag("lever_pulled")):
		_hint("lever", actor.global_position.distance_to(pocket_centre(lever_cells)) < 70.0)
	if deck == "main":
		if not world.skamp_flight_flag(flag("cage_bolt")):
			_hint("cage", actor.global_position.distance_to(pocket_centre(cage_cells)) < 60.0)
			_glitch_through_bars(actor)
		if bridge_bolted():
			_hint("door", actor.global_position.distance_to(world.marker("kz_main_bridge_door")) < 50.0)
		if is_instance_valid(thrower):
			var fog = world.kizaru_fog.get("main")
			var in_room: bool = fog != null and fog.room_at(actor.global_position) - 9 == RECORDS_ROOM
			thrower.active = in_room
			_hint("thrower", in_room and actor.global_position.distance_to(thrower.global_position) < THROWER_RANGE + 40.0)

## The line about a part, the first time the party comes near.
func _hint(id: String, near: bool) -> void:
	var ui := world._ui()
	if not near or (ui != null and ui.scene_playing()) or world.skamp_flight_flag(flag("hint_" + id)):
		return
	match id:
		"lever":
			if not is_instance_valid(world.party_davor):
				return
			world._tell("Davor", "A lever on the wall, a rod off it through the floor, and no floor in front of it. That's the Lasta's shot; I was proud of it until now. I can jump that, knees permitting. Put me in front (%s) and I'll go over with Shift." % _key(world.party_davor))
		"cage":
			if not is_instance_valid(world.party_donat):
				return
			world._tell("Donat", "A locked cage with a bolt inside. Adorable. Put me in front (%s), face the bars and press Shift. A Glitch Dash doesn't care about bars." % _key(world.party_donat))
		"door":
			world._tell("", "The bridge door is held by two big gold bolts. Their rods run off through the wall: one up through the ceiling, one along it towards the Armoury.")
		"thrower":
			if not is_instance_valid(world.party_opto):
				return
			world._tell("Opto", "That's a bolt thrower. I could try the shield? It moves with me now. I think. Mostly. Put me in front (%s), Shift, and everyone stay very close to me." % _key(world.party_opto))
	world.set_skamp_flight_flag(flag("hint_" + id))

func _key(companion: RaidSoldier) -> String:
	return str(world.party.companions.find(companion) + 2) if world.party != null else "?"

## Donat in a Glitch Dash at the cage's bars comes out on their other side.
func _glitch_through_bars(actor: CharacterBody2D) -> void:
	if not actor is DonatFighter or not (actor as DonatFighter).dashing():
		return
	var donat := actor as DonatFighter
	var centre := pocket_centre(cage_cells)
	var offset := donat.global_position - centre
	if offset.length() > 44.0:
		return
	var inside := cage_cells.has(Vector2i((donat.global_position / _tile()).floor()))
	var heading := donat.facing.normalized()
	var to := Vector2.INF
	if not inside and heading.dot(-offset.normalized()) > 0.5:
		to = centre
	elif inside and heading.length() > 0.1:
		var step := 2.0
		while step <= 4.0 and not to.is_finite():
			var out := donat.global_position + heading * _tile().x * step
			if world.tiled_loader.is_walkable_position(out):
				to = out
			step += 0.5
	if not to.is_finite():
		return
	donat.cancel_glitch()
	donat.global_position = to
	donat.velocity = Vector2.ZERO
	world.screen_flash(Color(0.55, 1.0, 0.9, 0.35), 0.3)

## A place to use with the interact key.
class Spot extends Node2D:
	var obstacles: KizaruObstacles
	var spot_id := ""

	func _ready() -> void:
		add_to_group("interactable")

	func get_interaction_text() -> String:
		return obstacles.spot_text(spot_id)

	func interact(_actor: Node) -> void:
		if not obstacles.spot_text(spot_id).is_empty():
			obstacles.use_spot(spot_id)

## The cells round a pocket, drawn as broken floor ("hole") or gold-painted
## bars ("cage"), with the lever or the bolt in the pocket. Open, the hole has
## a plank across its front and the cage door stands open.
class RingArt extends Node2D:
	var kind := "hole"
	var cells: Array[Vector2i] = []
	var pocket: Array[Vector2i] = []
	var tile := Vector2(16, 16)
	var open := false

	func setup(art_kind: String, ring: Array[Vector2i], inside: Array[Vector2i], tile_size: Vector2) -> void:
		kind = art_kind
		cells = ring
		pocket = inside
		tile = tile_size
		var bottom := 0.0
		for cell in ring:
			bottom = maxf(bottom, (cell.y + 1) * tile.y)
		if kind == "hole":
			# On the floor: under everyone standing on the deck.
			z_index = 60
		else:
			z_index = 100 + int(bottom)
		z_as_relative = false

	func _draw() -> void:
		var ink := Color("1c1730")
		var gold := Color("f6c840")
		var wood := Color("966840")
		var wood_dark := Color("68462a")
		var front := 0
		for cell in cells:
			front = maxi(front, cell.y)
		if kind == "hole":
			for cell in cells:
				var r := Rect2(Vector2(cell) * tile, tile)
				draw_rect(r.grow(-1), Color("100e1c"))
				draw_rect(r.grow(-4), Color("33405e"))
				draw_line(r.position + Vector2(2, 1), r.position + Vector2(6, 5), wood_dark, 3.0)
				draw_line(r.end - Vector2(3, 1), r.end - Vector2(8, 5), wood_dark, 3.0)
				draw_rect(r.grow(-1), ink, false, 1.0)
		else:
			for cell in cells:
				var r := Rect2(Vector2(cell) * tile, tile)
				if open and cell.y == front:
					continue
				var x := r.position.x + 2.0
				while x < r.end.x:
					draw_line(Vector2(x, r.position.y - 10), Vector2(x, r.end.y - 2), Color("4a4858"), 2.0)
					draw_circle(Vector2(x, r.position.y - 10), 1.5, gold)
					x += 5.0
				draw_line(Vector2(r.position.x, r.position.y - 3), Vector2(r.end.x, r.position.y - 3), gold, 2.0)
		# The lever or the bolt, against the back wall of the pocket.
		var top := pocket[0].y
		var left := pocket[0].x
		var right := pocket[0].x
		for cell in pocket:
			top = mini(top, cell.y)
			left = mini(left, cell.x)
			right = maxi(right, cell.x)
		var mid := Vector2((left + right + 1) * 0.5 * tile.x, top * tile.y + 4)
		if kind == "hole":
			draw_rect(Rect2(mid + Vector2(-5, -6), Vector2(10, 8)), Color("2c345c"))
			draw_rect(Rect2(mid + Vector2(-5, -6), Vector2(10, 8)), ink, false, 1.0)
			var tip := mid + (Vector2(6, 6) if open else Vector2(6, -10))
			draw_line(mid, tip, ink, 2.0)
			draw_circle(tip, 2.0, gold)
		else:
			draw_line(mid + Vector2(-14, -8), mid + Vector2(14, -8), gold, 2.0)
			var knob := mid + (Vector2(-10, -8) if open else Vector2(4, -8))
			draw_rect(Rect2(knob - Vector2(2, 3), Vector2(4, 6)), gold)
			draw_rect(Rect2(knob - Vector2(2, 3), Vector2(4, 6)), ink, false, 1.0)
		if kind == "hole" and open:
			var x0 := 1e9
			var x1 := -1e9
			for cell in cells:
				if cell.y == front:
					x0 = minf(x0, cell.x * tile.x)
					x1 = maxf(x1, (cell.x + 1) * tile.x)
			var plank := Rect2(Vector2((x0 + x1) * 0.5 - 6, front * tile.y - 4), Vector2(12, tile.y + 8))
			draw_rect(plank, wood)
			draw_line(plank.position + Vector2(4, 0), plank.position + Vector2(4, plank.size.y), wood_dark, 1.0)
			draw_line(plank.position + Vector2(8, 0), plank.position + Vector2(8, plank.size.y), wood_dark, 1.0)
			draw_rect(plank, ink, false, 1.0)

## A mounted crossbow on a navy stand with gold arms. It shoots at the nearest
## of the party within THROWER_RANGE while the controlled body is in the
## Records Office; its bolts stop at Opto's shield. It breaks like an enemy.
class BoltThrower extends Enemy:
	var obstacles: KizaruObstacles
	var active := false
	var _reload := 1.0
	var _aim := Vector2.LEFT

	func setup(owner_node: KizaruObstacles, at: Vector2) -> void:
		obstacles = owner_node
		configure("republic_archer", "res://assets/art/artichoke/objects/republic_soldier.png", at, "story_kz_bolt_thrower")
		definition["name"] = "Bolt Thrower"
		definition["level"] = 10
		definition["armor"] = 3
		definition["reward"] = 20
		max_health = THROWER_HEALTH
		health = max_health
		_sprite.visible = false
		if is_instance_valid(_weapon_visual):
			_weapon_visual.queue_free()
		_label.text = "Bolt Thrower  Lv.10"

	func _physics_process(delta: float) -> void:
		if health <= 0:
			return
		velocity = Vector2.ZERO
		z_index = 100 + int(global_position.y)
		_reload -= delta
		var target := _nearest_party_target()
		if not active or target == null or global_position.distance_to(target.global_position) > THROWER_RANGE:
			return
		_aim = (target.global_position - global_position).normalized()
		queue_redraw()
		if _reload <= 0.0:
			_reload = THROWER_RELOAD
			var bolt := Projectile.new()
			get_parent().add_child(bolt)
			var origin := global_position + Vector2(0, -10) + _aim * 10.0
			bolt.configure(origin, (target.global_position + Vector2(0, -3) - origin).normalized(), THROWER_DAMAGE, 260.0, THROWER_RANGE + 30.0, false)

	func _draw() -> void:
		var ink := Color("1c1730")
		var navy := Color("2c345c")
		var gold := Color("f6c840")
		var wood := Color("966840")
		draw_rect(Rect2(Vector2(-7, -6), Vector2(14, 7)), navy)
		draw_rect(Rect2(Vector2(-7, -6), Vector2(14, 7)), ink, false, 1.0)
		draw_line(Vector2(0, -6), Vector2(0, -11), ink, 2.0)
		var pivot := Vector2(0, -11)
		var tip := pivot + _aim * 12.0
		var side := _aim.orthogonal() * 8.0
		draw_line(pivot - _aim * 4.0, tip, wood, 3.0)
		draw_line(pivot + _aim * 4.0 + side, pivot + _aim * 4.0 - side, gold, 2.0)
		draw_line(pivot + _aim * 4.0 + side, pivot - _aim * 2.0, Color("f7f1dd"), 1.0)
		draw_line(pivot + _aim * 4.0 - side, pivot - _aim * 2.0, Color("f7f1dd"), 1.0)
