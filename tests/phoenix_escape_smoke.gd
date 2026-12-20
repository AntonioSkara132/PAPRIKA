extends Node

## The MC's escape from the cell (PhoenixEscape): Olgra at the bars, the open
## door, the guards' cones, being caught, the walk to the ridge, the end, saves
## and loads, and Skrapa sending the story back to the cell.

const Confrontation := preload("res://tests/phoenix_confrontation_smoke.gd")

var game: Node
var world: PhoenixWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the escape test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	Confrontation.set_story_flags()
	for flag: String in ["skrapa_arrived", "skrapa_flown"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.defeated_persistent_enemies.append("phoenix_jailed")
	game._on_story_travel_requested("phoenix")
	await _frames(4)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the test starts on Phoenix")
	if world == null:
		_finish()
		return
	await _begin()
	await _guards()
	await _caught()
	await _walk()
	await _end()
	await _saves()
	_no_guns()
	_finish()

func _texts() -> String:
	var all := ""
	for line: Dictionary in ui._scene_lines:
		all += String(line.get("speaker", "")) + ": " + String(line.get("text", "")) + "\n"
	return all

func _begin() -> void:
	var esc := world.escape
	await _frames(6)
	_check(esc.pending() and not esc.cell_open(), "after Veki's flight the escape is pending, the cell still shut")
	_check(ui.scene_playing() and _texts().contains("Gregorio: Is the blanket") and _texts().contains("Velvet Pups") and _texts().contains("Opto"), "Gregorio gloats at the bars first: the Velvet Pups, the Brine, Opto")
	var gregorio := world.gregorio as Node2D
	_check(gregorio.visible and world.area(gregorio.global_position) == "under_arena", "Gregorio stands at the bars")
	_check(not (world.guests["olgra"] as Node2D).visible, "Olgra is not there yet")
	ui._end_scene(Callable())
	await _frames(3)
	_check(not gregorio.visible or world.area(gregorio.global_position) != "under_arena", "Gregorio goes")
	_check(ui.scene_playing() and _texts().contains("Hours pass") and not _texts().contains("watch his head"), "the night passes in the dark before Olgra comes")
	var black: ColorRect = null
	for child in esc.get_children():
		if child is CanvasLayer:
			black = child.get_child(0) as ColorRect
	_check(black != null and black.get_parent().layer < ui.layer, "a black overlay sits under the dialogue")
	await _frames(90)
	_check(black.modulate.a > 0.99, "the screen is fully black while the night passes")
	ui._end_scene(Callable())
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("Olgra") and _texts().contains("watch his head") and _texts().contains("through the floor"), "then Olgra's scene plays")
	_check(world.area() == "under_arena" and world.player.global_position.distance_to(world.marker("cell_mc")) < 24.0, "the MC is in the cell")
	await _frames(150)
	_check(not is_instance_valid(black), "the overlay lifts and goes")
	var olgra := world.guests["olgra"] as Node2D
	_check(olgra.visible and world.area(olgra.global_position) == "under_arena", "Olgra stands at the bars")
	_check(world.confrontation.bars.visible, "the bars are shut until she opens them")
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("cell_open") and _saved("phoenix_cell_open"), "'cell_open' is a flag, saved")
	_check(not world.confrontation.bars.visible and world.tiled_loader.group_cells("phoenix_cell_door").is_empty(), "the bars are gone and the door is open")
	_check(esc.running(), "the walk is on")
	var out := world.tiled_loader.get_walk_path(world.player.global_position, world.marker("tunnel_door_at"))
	_check(not out.is_empty() and out[out.size() - 1].distance_to(world.marker("tunnel_door_at")) < 40.0, "the MC can walk to the tunnel door")
	_check(world.story_status_text().contains("Follow her"), "the status says to follow Olgra")

func _guards() -> void:
	var esc := world.escape
	_check(esc.guards.size() == 4, "four soldiers stand watch")
	for guard in esc.guards:
		var snapped := world.tiled_loader.nearest_walkable_position(guard.global_position)
		_check(snapped.distance_to(guard.global_position) < 8.0, "%s stands on open ground" % guard.name)
		_check(not guard.is_in_group("interactable"), "%s is not talkable" % guard.name)
	for i in PhoenixEscape.WAYPOINTS.size():
		var at: Vector2 = PhoenixEscape.WAYPOINTS[i]
		_check(world.tiled_loader.nearest_walkable_position(at).distance_to(at) < 8.0, "waypoint %d is open ground" % i)
	var loader := world.tiled_loader
	for i in range(PhoenixEscape.WAYPOINTS.size() - 1):
		if i == PhoenixEscape.LINK_AFTER:
			continue
		var from: Vector2 = PhoenixEscape.WAYPOINTS[i]
		var to: Vector2 = PhoenixEscape.WAYPOINTS[i + 1]
		var path := loader.get_walk_path(from, to)
		_check(not path.is_empty() and path[path.size() - 1].distance_to(to) < 12.0, "a walkable way from waypoint %d to %d" % [i, i + 1])
	var g: PhoenixEscape.EscapeGuard = esc.guards[0]
	g._clock = 0.0
	g.facing = g.facing_at(0.0)
	var in_front := g.eye() + g.facing * 40.0
	_check(esc.guard_sees(g, in_front), "a guard sees a point in front of him")
	_check(not esc.guard_sees(g, g.eye() - g.facing * 40.0), "and not one behind him")
	_check(not esc.guard_sees(g, g.eye() + g.facing * (g.reach + 20.0)), "and not one beyond his reach")
	_check(absf(g.facing_at(g.cycle_seconds() * 3.0).angle_to(g.facing_at(0.0))) < 0.01, "his timetable repeats")

func _caught() -> void:
	var esc := world.escape
	var g: PhoenixEscape.EscapeGuard = esc.guards[0]
	esc._grace = 0.0
	g._clock = 0.0
	g.facing = g.facing_at(0.0)
	var spot := world._walkable(g.eye() + g.facing * 40.0 - PhoenixEscape.EYE)
	world.player.global_position = spot
	var before := esc.times_caught
	for i in 90:
		await get_tree().physics_frame
		if ui.scene_playing():
			break
	_check(esc.times_caught == before + 1, "standing in a cone gets the MC caught")
	_check(ui.scene_playing() and _texts().contains("Watch his head"), "Olgra pulls them back")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.player.global_position.distance_to(PhoenixEscape.WAYPOINTS[0]) < 30.0, "back at the last waypoint")
	_check(esc._grace > 0.0 and esc.suspicion == 0.0, "nobody sees them for a moment")
	_check(GameState.health == GameState.max_health, "no damage")
	# Out of every cone, suspicion wears off and nobody is caught.
	world.player.global_position = world._walkable(Vector2(406, 1900))
	esc._grace = 0.0
	esc.suspicion = 0.4
	await _frames(60)
	_check(esc.suspicion < 0.4 and not ui.scene_playing(), "suspicion wears off out of sight")

## The bot walks after Olgra and only steps where no cone would catch it.
func _walk() -> void:
	var esc := world.escape
	var mc := world.player
	esc.times_caught = 0
	var frames := 0
	var saw_door := false
	var saw_daylight := false
	while not world.has_flag("mc_out") and frames < 60 * 240:
		frames += 1
		await get_tree().physics_frame
		if ui.scene_playing():
			_press(Vector2.ZERO)
			var text := _texts()
			if text.contains("Watch his head") or text.contains("Count with me"):
				print("caught at ", mc.global_position, " index ", esc._index, " frame ", frames, " guards ", esc.guards.map(func(g): return [g.name, g.global_position, g.facing, g._clock]))
			if text.contains("market"):
				saw_daylight = true
			if text.contains("Great Bridge"):
				saw_door = true
			if esc._finishing:
				break
			ui._end_scene(Callable())
			continue
		var olgra: Vector2 = world.guests["olgra"].global_position
		var door := world.marker("tunnel_door")
		var goal := olgra
		if esc._index == PhoenixEscape.LINK_AFTER:
			goal = door
			if mc.global_position.distance_to(door) < 32.0:
				_press(Vector2.ZERO)
				world._on_spot("tunnel_door")
				await _frames(2)
				continue
		var to := goal - mc.global_position
		if to.length() < 28.0 and goal == olgra:
			_press(Vector2.ZERO)
			continue
		var route := world.tiled_loader.get_walk_path(mc.global_position, goal)
		for point in route:
			if point.distance_to(mc.global_position) > 18.0:
				to = point - mc.global_position
				break
		# The ridge is two cells wide and the MC's body is wider than a cell: cross it on its lower row.
		if mc.global_position.x > 1150.0 and mc.global_position.x < 1240.0 and mc.global_position.y > 1200.0:
			to = Vector2(maxf(to.x, 6.0), 1243.0 - mc.global_position.y)
		if to.length() < 0.5:
			_press(Vector2.ZERO)
			continue
		var step := to.normalized() * 1.3
		var ahead := world._walkable(mc.global_position + step * 8.0)
		var safe := true
		for guard in esc.guards:
			var facing := guard.facing
			for later in [0.0, 0.3, 0.6, 0.9, 1.2, 1.5]:
				guard.facing = guard.facing_at(guard._clock + later)
				if esc.guard_sees(guard, ahead + PhoenixEscape.EYE) or esc.guard_sees(guard, mc.global_position + PhoenixEscape.EYE):
					safe = false
			guard.facing = facing
		_press(to.normalized() if safe else Vector2.ZERO)
	print("bot: index ", esc._index, " mc ", mc.global_position, " olgra ", world.guests["olgra"].global_position, " caught ", esc.times_caught, " area ", world.area())
	_press(Vector2.ZERO)
	_check(esc._index >= PhoenixEscape.WAYPOINTS.size() - 1 or world.has_flag("mc_out"), "Olgra led the MC to the shack (took %.0f s)" % (frames / 60.0))
	_check(esc.times_caught == 0, "the careful bot was never caught")
	_check(saw_daylight and saw_door, "Olgra spoke in the street and at the bridge")
	_check(ui.scene_playing() and _texts().contains("bringing a friend"), "at the shack door Olgra says they wait for a friend")
	ui._end_scene(Callable())
	await _frames(3)
	_check(world.area() == "family_shack" and (world.guests["olgra"] as Node2D).visible and world.area(world.guests["olgra"].global_position) == "family_shack", "they go inside the family's shack")
	_check(ui.scene_playing() and _texts().contains("steps in past him") and not esc.donat.visible, "Donat is not there until the door opens")
	ui._end_scene(Callable())
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("Are you Donat"), "a hooded stranger brings Donat to the door")
	_check(esc.donat.visible and esc.donat.global_position.distance_to(world.marker("shack_door_at")) < 24.0, "Donat stands in the doorway while the stranger speaks")
	ui._end_scene(Callable())
	await _frames(3)
	_check(esc.donat.visible and world.area(esc.donat.global_position) == "family_shack", "Donat stands in the shack")
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("You are back") and _texts().contains("something wrong with him"), "the MC and Donat meet")
	ui._end_scene(Callable())
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("Old Republic") and _texts().contains("hammer and the anvil") and _texts().contains("Julius") and not _texts().contains("Karlo"), "Olgra tells the history of Breecia and Lenovija")
	ui._end_scene(Callable())
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("nineteen") and _texts().contains("three") and _texts().contains("KinderYouth") and _texts().contains("never saw my mother"), "then Olgra tells how Gregorio took her")

func _end() -> void:
	ui._end_scene(Callable())
	await _frames(4)
	_check(world.has_flag("mc_out") and _saved("phoenix_mc_out"), "'mc_out' is a flag, saved")
	_check(world.area() == "family_shack", "the MC is in the shack")
	_check(not world.escape.running() and world.escape.guards[0].cone.visible == false, "the soldiers and the cones are gone")
	_check(world.story_status_text().contains("last shack"), "the status says where they are")
	var olgra := world.guests["olgra"] as Node2D
	_check(olgra.visible and world.area(olgra.global_position) == "family_shack", "Olgra waits in the shack")
	world.talk_to_olgra()
	_check(ui.scene_playing() and _texts().contains("two short and one long"), "after the telling, talking to her starts the storm with a knock (PhoenixStorm)")
	ui._end_scene(Callable())
	await _frames(3)
	_check(ui.scene_playing() and _texts().contains("adit") and world.storm._shack_fighters[0].visible, "then the fighters are in the shack and Olgra lays out the plan")

func _saves() -> void:
	_check(GameState.save_game() and game._load_saved_game(), "save and load after the escape")
	await _frames(5)
	world = game.world as PhoenixWorld
	_check(world.has_flag("mc_out") and not ui.scene_playing(), "the load keeps the MC out, with no scene")
	_check(not world.escape.pending() and not world.escape.running(), "nothing restarts")
	# A save in the middle of the walk goes on from the waypoint nearest the MC.
	GameState.defeated_persistent_enemies.erase("phoenix_mc_out")
	GameState.remember_player_position(PhoenixEscape.WAYPOINTS[7])
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the middle of the walk")
	await _frames(8)
	world = game.world as PhoenixWorld
	_check(world.escape.running() and world.escape._index == 7, "Olgra waits at the nearest waypoint")
	_check((world.guests["olgra"] as Node2D).global_position.distance_to(PhoenixEscape.WAYPOINTS[7]) < 16.0, "and stands there")
	# A save in the cell, with the door shut, plays Olgra's scene again.
	GameState.defeated_persistent_enemies.erase("phoenix_cell_open")
	GameState.remember_player_position(world.marker("cell_mc"))
	_check(GameState.save_game() and game._load_saved_game(), "save and load in the shut cell")
	await _frames(8)
	world = game.world as PhoenixWorld
	_check(ui.scene_playing() and _texts().contains("Velvet Pups") and world.confrontation.bars.visible, "the load replays the night in the cell")

func _no_guns() -> void:
	for path in ["res://scripts/world/phoenix_escape.gd"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		_check(not text.contains("gun"), "no guns in " + path)

func _saved(flag: String) -> bool:
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	return file.get_as_text().contains(flag)

## Walks the MC with the real move actions, so walls and the body's width count.
func _press(direction: Vector2) -> void:
	for pair: Array in [["move_left", maxf(-direction.x, 0.0)], ["move_right", maxf(direction.x, 0.0)], ["move_up", maxf(-direction.y, 0.0)], ["move_down", maxf(direction.y, 0.0)]]:
		if float(pair[1]) > 0.01:
			Input.action_press(pair[0], float(pair[1]))
		else:
			Input.action_release(pair[0])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Phoenix escape smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
