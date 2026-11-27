extends Node

## Phoenix is walkable: with the story open (ridge raised, checkpoint turned), a flood
## with the player's real body (CharacterBody2D.test_move against WorldCollision) from
## the player's start reaches every Spot_* point, every marker the chapters walk to and
## the ends of the main roads. Each room is flooded from its first "_at" marker, because
## rooms are entered by a door, not by walking from the street.

const ChettoSmoke := preload("res://tests/phoenix_ghetto_smoke.gd")
const STEP := 2
## How far from a point the flood may be and still count as reaching it.
const SPOT_REACH := 30.0
const STAND_REACH := 12.0
## Markers the chapters walk the party or the MC to, besides the "_at" and "walk_" ones.
const CHAPTER_MARKERS := ["arrival", "respawn", "veki_post", "malko_post", "party_pad", "eternal_flame", "field_centre",
		"cell_mc", "shack_cot", "shack_drawing", "shack_stove", "wall_of_names", "tent_school", "shack_entrance", "soup_kitchen",
		"ridge_west", "ridge_east", "bank_path", "checkpoint_0", "checkpoint_1", "square_malko", "square_party"]
const STAND_PREFIXES := ["walk_", "parade_", "honour_guard_", "hall_", "upper_", "bridge_party", "bridge_malko", "bridge_crew_", "keeper_"]
## Ends and bends of the roads drawn on the ground (tools/create_phoenix_concept.py STREETS),
## at points where the road is open ground and not under a building.
const ROAD_POINTS := {
	"avenue south end": Vector2(620, 962), "avenue north end": Vector2(900, 470), "palace road west": Vector2(560, 330),
	"palace road east": Vector2(1300, 330), "arena road south": Vector2(590, 700), "old town road west": Vector2(40, 720),
	"north-west lane": Vector2(40, 500), "trade square east road": Vector2(1190, 782), "great bridge road": Vector2(745, 900),
	"ghetto road west": Vector2(1300, 1092), "lower lane west": Vector2(880, 1080), "lower lane west south": Vector2(862, 1264),
	"lower lane east": Vector2(1050, 1120), "lower lane east south": Vector2(1012, 1264), "port lane": Vector2(720, 1100),
	"port lane south": Vector2(758, 1264), "west road north": Vector2(630, 60), "east road north": Vector2(1170, 60),
	"diagonal road north end": Vector2(1032, 590), "diagonal road south end": Vector2(1186, 778),
	"ghetto south lane": Vector2(1404, 1262), "ghetto east lane": Vector2(1640, 1262), "ghetto east road": Vector2(1780, 1130),
	"ghetto side lane north": Vector2(1520, 1044), "ghetto east lane north": Vector2(1720, 1056),
}

var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the reachability test requires an isolated save directory")
		_finish()
		return
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ChettoSmoke.set_story_flags()
	for flag: String in ["checkpoint_turned", "ridge_raised"]:
		GameState.defeated_persistent_enemies.append("phoenix_" + flag)
	game._on_story_travel_requested("phoenix")
	for i in 30:
		await get_tree().process_frame
	game.game_ui._end_scene(Callable())
	var world := game.world as PhoenixWorld
	_check(world != null, "the test starts in Phoenix")
	if world == null:
		_finish()
		return
	var loader := world.tiled_loader
	var player: CharacterBody2D = world.player
	# Only the player's body counts: other bodies would hide a wall behind a moving obstacle.
	for body in _all(world):
		if body is CharacterBody2D and body != player:
			(body as CharacterBody2D).collision_layer = 0
	await get_tree().physics_frame

	var start := player.global_position
	_check(start.distance_to(world.marker("arrival")) < 40.0, "the player starts at the arrival point")
	var w := int(loader.map_size.x) / STEP
	var h := int(loader.map_size.y) / STEP
	var seen := PackedByteArray()
	seen.resize(w * h)
	var queue: Array[Vector2i] = []
	var seeds: Dictionary = {"city": start}
	var room_keys: Array = world.markers.keys()
	room_keys.sort()
	for key in room_keys:
		var id := String(key)
		if id.ends_with("_at"):
			var at := world.marker(id)
			var where := world.area(at)
			if where != "city" and not seeds.has(where):
				seeds[where] = at
	for where in seeds:
		_push(queue, seen, w, h, seeds[where])
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		var from := Vector2(c * STEP) + Vector2(STEP, STEP) * 0.5
		for d: Vector2i in dirs:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen[n.y * w + n.x] != 0:
				continue
			if not player.test_move(Transform2D(0, from), Vector2(d * STEP)):
				seen[n.y * w + n.x] = 1
				queue.append(n)
	_check(queue.size() > 100000, "the flood from the start covers the city (%d cells)" % queue.size())
	if OS.get_environment("PHOENIX_REACH_PNG") != "":
		_save_picture(loader, seen, w, h, OS.get_environment("PHOENIX_REACH_PNG"))

	# Every Spot_* (the reach for using one is 30 px).
	var spots := 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Node2D and String(n.name).begins_with("Spot_"):
			spots += 1
			var at := (n as Node2D).global_position
			_check(_reached(seen, w, h, at, SPOT_REACH), "%s at %s (%s) can be reached" % [n.name, at, world.area(at)])
	_check(spots == PhoenixWorld.SPOTS.size(), "all %d spots are in the world (found %d)" % [PhoenixWorld.SPOTS.size(), spots])

	# Markers the chapters walk to.
	var stands: Array[String] = []
	for key in room_keys:
		var id := String(key)
		if id.begins_with("crowd_") or id.ends_with("_rect_origin") or id.ends_with("_rect_end"):
			continue
		var wanted := id.ends_with("_at") or CHAPTER_MARKERS.has(id)
		for prefix in STAND_PREFIXES:
			wanted = wanted or id.begins_with(prefix)
		if wanted and id != "balcony_gregorio":
			stands.append(id)
	for id in stands:
		var at := world.marker(id)
		_check(_reached(seen, w, h, at, STAND_REACH), "marker %s at %s (%s) can be reached" % [id, at, world.area(at)])

	# The ends of the main roads.
	for label: String in ROAD_POINTS:
		var at: Vector2 = ROAD_POINTS[label]
		_check(_reached(seen, w, h, at, STAND_REACH), "the %s at %s can be reached" % [label, at])
	print("Phoenix reachability: %d spots, %d markers, %d road points" % [spots, stands.size(), ROAD_POINTS.size()])
	_finish()

func _push(queue: Array[Vector2i], seen: PackedByteArray, w: int, h: int, at: Vector2) -> void:
	var c := Vector2i(int(at.x) / STEP, int(at.y) / STEP)
	if c.x >= 0 and c.y >= 0 and c.x < w and c.y < h and seen[c.y * w + c.x] == 0:
		seen[c.y * w + c.x] = 1
		queue.append(c)

func _reached(seen: PackedByteArray, w: int, h: int, at: Vector2, reach: float) -> bool:
	var r := int(reach)
	for dy in range(-r, r + 1, STEP):
		for dx in range(-r, r + 1, STEP):
			if Vector2(dx, dy).length() > reach:
				continue
			var p := at + Vector2(dx, dy)
			var c := Vector2i(int(p.x) / STEP, int(p.y) / STEP)
			if p.x >= 0 and p.y >= 0 and c.x < w and c.y < h and seen[c.y * w + c.x] == 1:
				return true
	return false

func _save_picture(loader: Node, seen: PackedByteArray, w: int, h: int, path: String) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			if seen[y * w + x] == 1:
				img.set_pixel(x, y, Color(0, 1, 0, 1))
			elif loader.is_walkable_position(Vector2(x * STEP + 1, y * STEP + 1)):
				img.set_pixel(x, y, Color(1, 0, 0, 1))
	img.save_png(path)

func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Phoenix reachability smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
