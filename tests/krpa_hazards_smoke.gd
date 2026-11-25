extends Node

## The Krpa bombardment hazards on their own, in a small world on the Rock 77
## map (TestWorld: the map, the player, nothing else):
## - SevinaSpears: a spear line hurts the player standing on it and not a body
##   standing off it; a spear inside Opto's shield breaks and hurts nobody; a
##   ring hits inside and not outside; rain drops spears; a wall blocks its walk
##   cells and opens them again after its time.
## - DockCamera: sees a point in its cone and not one outside it or too far;
##   the MC's sword finds it and an arrow breaks it; a broken camera sees
##   nothing; restore() breaks by id without the signal.
## - SevinaBarrage: aims shells at the body a camera sees, fires only blind
##   shells away from it when no camera sees it, and its shells land.
## - BreachWind: pulls a body toward the hole, stops while plugged, the plug
##   breaks after its hold time and the wind comes back, and a child that
##   reaches the hole is lost.
## Run with an isolated XDG_DATA_HOME.

class TestWorld extends GameWorld:
	func _ready() -> void:
		add_to_group("game_world")
		actors_root = Node2D.new()
		actors_root.name = "Actors"
		add_child(actors_root)
		tiled_loader = TiledLoader.new()
		tiled_loader.name = "TiledWorld"
		add_child(tiled_loader)
		if not tiled_loader.load_map("res://maps/rock77.tmj"):
			push_error("Rock 77 map could not be loaded.")
			return
		move_child(tiled_loader, 0)
		_spawn_player(GameState.ROCK77_ARRIVAL, "res://art/concepts/source/player.png")

## A body of the party that only counts the damage it takes.
class Dummy extends Node2D:
	var taken := 0
	func _ready() -> void:
		add_to_group("party_target")
	func take_damage(amount: int, _from: Vector2 = Vector2.ZERO) -> void:
		taken += amount

## Stands in for Opto's shield bubble (group "opto_shield", covers()).
class FakeShield extends Node2D:
	var radius := 20.0
	func _ready() -> void:
		add_to_group("opto_shield")
	func covers(at: Vector2) -> bool:
		return at.distance_to(global_position) <= radius

## Stands in for Opto holding his shield up.
class FakeOpto extends Node2D:
	var up := true
	func shield_up() -> bool:
		return up

var world: TestWorld
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Krpa hazard tests require an isolated save directory")
		_finish()
		return
	# The input actions main.gd normally adds (the player reads them).
	var main_node: Node = (load("res://scripts/main.gd") as GDScript).new()
	main_node.call("_ensure_input_actions")
	main_node.free()
	world = TestWorld.new()
	world.name = "TestWorld"
	add_child(world)
	await _frames(2)
	_check(world.tiled_loader.map_loaded and world.player != null, "the test world loads the Rock 77 map with the player")
	GameState.max_health = 500
	GameState.restore_health()
	await _check_spears()
	await _check_wall()
	await _check_camera()
	await _check_barrage()
	await _check_breach()
	_finish()

func _open_spot(near: Vector2) -> Vector2:
	return world.tiled_loader.nearest_walkable_position(near)

func _check_spears() -> void:
	var spears := SevinaSpears.new()
	world.actors_root.add_child(spears)
	spears.setup(world.tiled_loader, 14)
	spears.warning = 0.5
	var areas: Array = []
	spears.on_hit_area = func(at: Vector2, radius: float, amount: int) -> void: areas.append([at, radius, amount])
	var player := world.player
	var start := player.global_position + Vector2(-60, 0)
	var off := Dummy.new()
	off.position = player.global_position + Vector2(0, 30)
	world.actors_root.add_child(off)
	var on := Dummy.new()
	on.position = player.global_position + Vector2(-30, 0)
	world.actors_root.add_child(on)
	var health := GameState.health
	var seconds := spears.line(start, player.global_position)
	await _frames(3)
	_check(GameState.health == health and on.taken == 0, "nothing is hit during the line's warning")
	_check(spears.get_children().any(func(n: Node) -> bool: return n is SevinaSpears.CrackMark), "the line shows a crack first")
	await _wait(seconds + 0.2)
	_check(GameState.health < health, "a spear line hurts the player standing on it")
	_check(on.taken >= 14, "and a body on the line is hit")
	_check(off.taken == 0, "but not a body standing off the line")
	_check(not areas.is_empty() and int(areas[0][2]) == 14, "on_hit_area is called for each spear")
	_check(spears.get_children().any(func(n: Node) -> bool: return n is Sprite2D), "the spears stand out of the ground")
	await _wait(SevinaSpears.STAY_SECONDS + SevinaSpears.SINK_SECONDS + 0.3)
	_check(not spears.get_children().any(func(n: Node) -> bool: return n is Sprite2D), "spent spears sink away")

	# A spear that comes out inside Opto's shield breaks.
	var shield := FakeShield.new()
	shield.position = on.position
	world.actors_root.add_child(shield)
	var broken := [0]
	spears.spear_broken.connect(func(_at: Vector2) -> void: broken[0] += 1)
	on.taken = 0
	seconds = spears.line(on.position + Vector2(-40, 0), on.position, 0.0)
	await _wait(seconds + 0.2)
	_check(on.taken == 0 and broken[0] > 0, "spears inside Opto's shield break on it and hurt nobody")
	shield.queue_free()
	await _frames(1)

	# The ring stabs everyone inside it; outside is safe.
	on.taken = 0
	off.taken = 0
	off.position = on.position + Vector2(60, 0)
	seconds = spears.ring(on.position + Vector2(10, 0), 36.0)
	await _wait(seconds + 0.2)
	_check(on.taken == 14 and off.taken == 0, "the ring hits inside it and not outside")

	# The rain.
	on.taken = 0
	seconds = spears.rain([on.position, on.position + Vector2(40, 20)])
	await _wait(seconds + 0.2)
	_check(on.taken == 14, "a spear dropped from the air hits the body under it")
	await _wait(1.5)
	spears.clear()
	on.queue_free()
	off.queue_free()
	spears.queue_free()
	await _frames(2)
	GameState.restore_health()

func _check_wall() -> void:
	var loader := world.tiled_loader
	var spears := SevinaSpears.new()
	world.actors_root.add_child(spears)
	spears.setup(loader, 10)
	spears.warning = 0.3
	# A row of open ground near the player.
	var from := Vector2.INF
	var to := Vector2.INF
	for dy in range(-240, 240, 8):
		for dx in range(-240, 240, 16):
			var a := world.player.global_position + Vector2(dx - 24, dy)
			var b := world.player.global_position + Vector2(dx + 24, dy)
			var open := true
			for k in 13:
				for row in [-16, 0, 16]:
					if not loader.is_walkable_position(a.lerp(b, k / 12.0) + Vector2(0, row)):
						open = false
			if open:
				from = a
				to = b
				break
		if from != Vector2.INF:
			break
	_check(from != Vector2.INF, "found open ground for the wall")
	if from == Vector2.INF:
		return
	var raised := []
	var lowered := []
	spears.wall_raised.connect(func(id: String) -> void: raised.append(id))
	spears.wall_lowered.connect(func(id: String) -> void: lowered.append(id))
	var id := spears.wall(from, to, 0.8, "test_wall")
	_check(id == "test_wall" and spears.wall_up(id), "the wall is on its way")
	await _until(func() -> bool: return not raised.is_empty(), 4.0)
	var cells := spears.wall_cells(id)
	_check(raised == ["test_wall"] and cells.size() >= 6, "the wall comes up across its row")
	var blocked := cells.all(func(cell: Vector2i) -> bool: return not loader.is_walkable_position(Vector2(cell * loader.tile_size) + Vector2(loader.tile_size) * 0.5))
	_check(blocked and loader.has_group(id), "the wall blocks its walk cells")
	var middle := from.lerp(to, 0.5)
	var across := loader.get_walk_path(middle + Vector2(0, -12), middle + Vector2(0, 12))
	_check(across.is_empty() or across.size() > 4, "a path across the wall has to go round it")
	await _until(func() -> bool: return not lowered.is_empty(), 4.0)
	var open_again := cells.all(func(cell: Vector2i) -> bool: return loader.is_walkable_position(Vector2(cell * loader.tile_size) + Vector2(loader.tile_size) * 0.5))
	_check(lowered == ["test_wall"] and open_again and not spears.wall_up(id), "after its time the wall sinks and the cells open again")
	spears.queue_free()
	await _frames(2)
	GameState.restore_health()

func _check_camera() -> void:
	var player := world.player
	var at := player.global_position + Vector2(-20, 0)
	var camera := DockCamera.new()
	camera.setup("cam_t", at, at + Vector2(100, 0), 150.0, 40.0)
	world.actors_root.add_child(camera)
	var signals := []
	camera.broken.connect(func(id: String) -> void: signals.append(id))
	await _frames(1)
	_check(camera.sees(at + Vector2(120, 10)), "the camera sees a point in its cone")
	_check(not camera.sees(at + Vector2(0, 80)), "and not one beside it")
	_check(not camera.sees(at + Vector2(-60, 0)), "and not one behind it")
	_check(not camera.sees(at + Vector2(170, 0)), "and not one past its reach")
	_check(camera.is_in_group("damageable") and camera.is_in_group("interactable") and camera.get_interaction_text() == "Smash the camera", "the camera can be struck and smashed")
	_check(Player.nearest_damageable(get_tree(), player.global_position, Vector2.LEFT, 24.0) == camera, "the MC's sword finds the camera")
	_check(world.nearest_hostile(player.global_position, 60.0) == null, "companions do not pick it as an enemy")
	# An arrow from further away.
	player.global_position = at + Vector2(60, 0)
	player.facing = Vector2.LEFT
	var arrow := Projectile.new()
	world.actors_root.add_child(arrow)
	arrow.configure(player.global_position + Vector2(-10, -7), Vector2.LEFT, 5, 190.0, 120.0, true)
	await _until(func() -> bool: return camera.is_broken(), 2.0)
	_check(camera.is_broken() and signals == ["cam_t"], "an arrow breaks the camera")
	_check(not camera.sees(at + Vector2(120, 10)), "a broken camera sees nothing")
	_check(not camera.is_in_group("damageable") and camera.get_interaction_text().is_empty(), "and cannot be struck again")
	_check(DockCamera.broken_ids([camera]) == ["cam_t"], "its id goes into the save")
	player.global_position = at + Vector2(20, 0)
	var other := DockCamera.new()
	other.setup("cam_u", at + Vector2(0, 40), at + Vector2(100, 40))
	world.actors_root.add_child(other)
	var other_signals := []
	other.broken.connect(func(id: String) -> void: other_signals.append(id))
	other.restore(["cam_x"])
	_check(not other.is_broken(), "restore leaves a camera whose id is not listed")
	other.restore(["cam_t", "cam_u"])
	_check(other.is_broken() and other_signals.is_empty(), "restore breaks a listed camera without the signal")
	var smashed := DockCamera.new()
	smashed.setup("cam_v", at + Vector2(0, -40), at + Vector2(100, -40))
	world.actors_root.add_child(smashed)
	smashed.interact(player)
	_check(smashed.is_broken(), "smashing breaks a camera")
	for node: Node in [camera, other, smashed]:
		node.queue_free()
	await _frames(2)

func _check_barrage() -> void:
	var player := world.player
	var body := player.global_position
	var camera := DockCamera.new()
	camera.setup("cam_b", body + Vector2(-80, 0), body, 160.0, 50.0)
	world.actors_root.add_child(camera)
	var barrage := SevinaBarrage.new()
	world.actors_root.add_child(barrage)
	barrage.setup(world, [camera])
	barrage.seed_rng(5)
	barrage.spear_share = 0.0
	barrage.shell_warning = 0.6
	var struck := []
	barrage.struck.connect(func(at: Vector2) -> void: struck.append(at))
	await _frames(2)
	_check(barrage.target_body() == player and barrage.seen_target() == player, "the barrage finds the player's body in a camera's view")
	var kind := barrage.attack_now()
	_check(kind == "shells" and barrage.last_aim.distance_to(player.global_position) < 20.0, "it aims shells at the body a camera sees")
	var health := GameState.health
	await _until(func() -> bool: return not struck.is_empty(), 3.0)
	_check(not struck.is_empty() and GameState.health < health, "the shell lands and hurts the player under it")
	_check(barrage.get_children().any(func(n: Node) -> bool: return n.name.begins_with("Scorch")), "and leaves a scorch")
	await _wait(1.0)
	GameState.restore_health()
	# Spears through the cameras.
	var spears := SevinaSpears.new()
	world.actors_root.add_child(spears)
	barrage.spears = spears
	barrage.spear_share = 1.0
	kind = barrage.attack_now()
	_check(kind in ["line", "ring"] and spears.busy(), "with spears it runs a spear attack at the body")
	spears.clear()
	barrage.spear_share = 0.0
	camera.break_camera()
	barrage.blind_chance = 1.0
	kind = barrage.attack_now()
	_check(kind == "blind" and barrage.last_aim.distance_to(player.global_position) >= barrage.blind_near.x - 1.0, "with no camera seeing, only a blind shell away from the body")
	barrage.blind_chance = 0.0
	_check(barrage.attack_now() == "", "and sometimes nothing")
	barrage.interval = 0.2
	barrage.blind_chance = 1.0
	barrage.start(0.05)
	await _wait(0.5)
	_check(barrage.last_kind == "blind", "running, it keeps firing")
	barrage.set_paused(true)
	var before := barrage.get_children().filter(func(n: Node) -> bool: return n is ArtilleryShell).size()
	barrage.stop()
	await _frames(2)
	_check(barrage.get_children().filter(func(n: Node) -> bool: return n is ArtilleryShell).is_empty() and before >= 0, "stop removes the shells on their way")
	barrage.queue_free()
	spears.queue_free()
	camera.queue_free()
	await _frames(2)
	GameState.restore_health()

func _check_breach() -> void:
	# Far from the player so the player is out of the wind.
	var hole := world.player.global_position + Vector2(300, 0)
	var breach := BreachWind.new()
	world.actors_root.add_child(breach)
	breach.setup(hole, Rect2(hole + Vector2(-160, -60), Vector2(170, 120)), hole + Vector2(-14, 0), world.player.global_position)
	breach.hold_seconds = 1.0
	var kid := Node2D.new()
	kid.position = hole + Vector2(-120, 20)
	world.actors_root.add_child(kid)
	breach.register_child(kid)
	var lost := []
	breach.on_child_lost = func(child: Node2D) -> void: lost.append(child)
	var start := kid.position.distance_to(hole)
	await _wait(0.5)
	var pulled := kid.position.distance_to(hole)
	_check(pulled < start - 5.0, "the wind pulls a body toward the hole (%.1f -> %.1f)" % [start, pulled])
	_check(breach.pull_at(hole + Vector2(-20, 0)) > breach.pull_at(hole + Vector2(-140, 0)), "the pull is stronger near the hole")
	_check(not world.player.global_position.distance_to(hole) < 250.0, "the player stays out of it")

	var opto := FakeOpto.new()
	opto.position = hole + Vector2(-14, 0)
	world.actors_root.add_child(opto)
	var events := []
	breach.plugged.connect(func() -> void: events.append("plugged"))
	breach.plug_cracked.connect(func(share: float) -> void: events.append("cracked"))
	breach.plug_broken.connect(func() -> void: events.append("broken"))
	breach.plug(opto)
	await _frames(2)
	_check(breach.is_plugged() and not breach.wind_on() and events.has("plugged"), "Opto with his shield up at the plug point stops the wind")
	var held := kid.position
	await _wait(0.4)
	_check(kid.position == held, "nothing is pulled while the hole is plugged")
	_check(breach.plug_share() > 0.2 and events.has("cracked"), "the shield cracks as he holds")
	await _until(func() -> bool: return events.has("broken"), 3.0)
	_check(events.has("broken") and not breach.is_plugged() and breach.wind_on(), "after the hold time the shield breaks and the wind comes back")
	await _wait(0.3)
	_check(kid.position.distance_to(hole) < held.distance_to(hole), "and the pull starts again")
	# A new plug held by the world's script, away from the plug point.
	breach.plug(opto)
	opto.up = false
	opto.position = hole + Vector2(-80, 0)
	await _frames(2)
	_check(not breach.is_plugged(), "Opto away from the plug point with no shield does not plug it")
	breach.set_holding(true)
	await _frames(2)
	_check(breach.is_plugged(), "the world's forced hold plugs it")
	breach.unplug()
	await _frames(2)
	_check(not breach.is_plugged() and breach.wind_on(), "unplug lets the wind back")
	await _until(func() -> bool: return not lost.is_empty(), 6.0)
	_check(lost == [kid] and breach.lost_count() == 1, "a child pulled into the hole is lost")
	# A party body that reaches the hole is thrown back and hurt.
	var dummy := Dummy.new()
	dummy.position = hole + Vector2(-breach.lose_radius + 2, 0)
	world.actors_root.add_child(dummy)
	await _frames(3)
	_check(dummy.taken == breach.lost_damage and dummy.global_position.distance_to(world.player.global_position) < 20.0, "a party body at the hole is hurt and put back at the respawn point")
	breach.queue_free()
	dummy.queue_free()
	kid.queue_free()
	opto.queue_free()
	await _frames(2)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout

func _until(condition: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		if condition.call():
			return true
		await get_tree().physics_frame
		left -= 1.0 / float(Engine.physics_ticks_per_second)
	return bool(condition.call())

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Krpa hazards smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
