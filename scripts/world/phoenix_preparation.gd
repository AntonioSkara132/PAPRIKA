class_name PhoenixPreparation
extends Node

## Preparation ends at the briefing; Veki then flies the party to Krpa.
var world: PhoenixWorld
var dummy: TrainingDummy
var engineers: Array[StationStaff] = []
var training := false
var hits := 0
var elapsed := 0.0
var linked_seconds := 0.0
const DRILLS := ["timing", "trap", "wall", "ball_run", "ball_roll", "link"]
var drill := ""
var held_seconds := 0.0
var practice_line: Line2D

func _init(owner_world: PhoenixWorld = null) -> void:
	world = owner_world

func active() -> bool:
	return world.has_flag("kids_asked")

func status() -> String:
	if not world.has_flag("donat_left"):
		return "Meet Veki by the Lasta. Donat wants to leave."
	if not training_complete():
		return "Meet Gregorio on the arena field. 1: MC, 2: Opto. " + (drill_instruction() if training else "Veki and the engineers are working on the Lasta.")
	if not world.has_flag("lasta_refitted"):
		return "Return to Veki at the Lasta to inspect the refit."
	if not world.has_flag("mission_briefed"):
		return "Meet Gregorio in his study for the mission briefing."
	return "Ready to stop the handover. Olgra has joined. 1: MC, 2: Opto, 3: Olgra. Talk to Veki to fly to Krpa, the dock where the Sokoli hand the children over."

func sync() -> void:
	stop_training()
	if engineers.is_empty():
		for i in 2:
			var engineer := StationStaff.new()
			engineer.configure("phoenix:engineer_%d" % i, "Breecian engineer", "res://assets/art/iskra/npcs/dock_mechanic.png", world._walkable(world.marker("veki_post") + Vector2(24 + i * 18, 16)))
			world.actors_root.add_child(engineer)
			engineer.service_requested.connect(func(_id: String, _title: String) -> void:
				world._tell("Breecian engineer", "Veki checks every mounting herself. Stronger cannons, extra hull plating, and a short-burst turbo. Her ship, her rules.", [
					{"label": "Repair the Lasta", "action": func() -> void:
						var ui: GameUI = world._ui()
						if ui != null:
							ui.open_service("shipyard_phoenix", String(GameData.LASTA_YARDS["phoenix"]["title"]))},
					{"label": "Never mind", "action": Callable()},
				] if GameState.owns_lasta() else []))
			engineers.append(engineer)
	for engineer in engineers:
		world._show(engineer, world.has_flag("donat_left"))
	if world.has_flag("donat_left") and not training_complete():
		world.gregorio.global_position = world._walkable(world.FIELD_CENTRE + Vector2(48, -30))
		world.gregorio.z_index = 100 + int(world.gregorio.global_position.y)

func talk_veki() -> bool:
	if not active():
		return false
	if not world.has_flag("donat_left"):
		farewell()
	elif not training_complete():
		world._tell("Veki", "Go and train. I'll be here with the engineers. Nobody drills a hole in my ship without asking.")
	elif not world.has_flag("lasta_refitted"):
		refit_scene()
	elif world.has_flag("mission_briefed"):
		world._scene(world._lines([["Veki", "The private berth booking is for Krpa, a cheap independent dock on a rock. Ready?"], ["Olgra", "We find the children before the handover."]]), func() -> void:
			world.story_travel_requested.emit("transfer_station"))
	else:
		world._tell("Veki", "Cannons checked. Hull reinforced. Shift for a short turbo burst, then let it cool. We're ready when you are.")
	return true

func talk_gregorio() -> bool:
	if not active() or not world.has_flag("donat_left"):
		return false
	if not training_complete():
		start_training()
	elif not world.has_flag("lasta_refitted"):
		world._tell("Gregorio", "Go and see Veki. The engineers should have finished. Then come to my study.")
	elif not world.has_flag("mission_briefed"):
		briefing()
	else:
		world._tell("Gregorio", "Follow the payment, find the children, and stop the handover. Olgra will go with you.")
	return true

func farewell() -> void:
	world.party.select(0)
	world.move_player(world._walkable(world.marker("veki_post") + Vector2(0, 28)))
	world._scene(world._lines([
		["", "Donat waits beside the Lasta with his belongings. Veki comes down the ramp."],
		["Veki", "We've come so far together. Why are you quitting on us now?"],
		["Donat", "I'm nobody's dog. Gregorio points, everyone runs. I'm not doing it."],
		["Opto", "We're going for the children. Not for him."],
		["Donat", "Then go for them. But don't ask me to pretend I trust the person sending you."],
		["MC", "If you want to go, you're free to go. I'm thankful for everything you've done for us."],
		["Veki", "I still think you should stay."],
		["Donat", "Look after yourselves. All of you."],
		["", "Donat shoulders his belongings and leaves the landing pad. This time, he doesn't follow you."],
		["Veki", "The Breecian engineers are waiting. I'll work with them on the Lasta. You two go and train with Gregorio."],
	]), func() -> void:
		world.set_flag("donat_left")
		world._sync_party()
		world._sync_story()
		GameState.notify(status()))

func training_complete() -> bool:
	return world.has_flag("training_done") and DRILLS.all(func(id: String) -> bool: return world.has_flag("drill_" + id))

func drill_instruction() -> String:
	match drill:
		"timing": return "MC: strike the dummy while it glows, three times (%d/3)." % hits
		"trap": return "MC: hold F, move the marker with the movement keys, release F under the moving dummy. Hold it for one second."
		"wall": return "MC: hold B, move the outline with the movement keys, release B across the gold line. Stop the practice shot before it reaches the dummy."
		"ball_run": return "Press 2 for Opto. Hold G and steer into the dummy with the movement keys."
		"ball_roll": return "Opto: hold G, aim your run toward the dummy, then release G before reaching it. The empty ball must hit it."
		"link": return "Opto: hold Z and press 1 to choose MC. Keep Shield Link for three seconds."
	return "Speak to Gregorio to begin."

func start_training() -> void:
	if world._ui().scene_playing():
		return
	stop_training()
	world.party.select(0)
	world.move_player(world._walkable(world.FIELD_CENTRE + Vector2(-30, 24)))
	world._scene(world._lines([
		["Gregorio", "Sevina wants you angry and moving without thinking. First, timing. Strike the dummy only when it glows. Three clean openings."],
		["Gregorio", "Then catch the moving dummy with Ground Trap. Choose the ground beneath it yourself. Raise a Ground Wall across my practice shot next."],
		["Gregorio", "Opto, use your shield ball to strike it. First while you're inside it, then release the ball and let it continue without you."],
		["Gregorio", "Finish by linking your shield to your companion. Keep it there. Veki can worry about the ship."],
		["", "Each completed exercise is saved. The status text gives the current controls. Speak to Gregorio to restart the unfinished exercise. Ground Wave is not part of this training."],
	]), begin_drills)

func begin_drills() -> void:
	stop_training()
	training = true
	_next_drill()

func _clear_drill() -> void:
	world.player.cancel_ground_aims()
	if is_instance_valid(dummy):
		dummy.queue_free()
	dummy = null
	if is_instance_valid(practice_line):
		practice_line.queue_free()
	practice_line = null
	for group: String in ["ground_trap", "ground_wall", "opto_ball"]:
		for effect in get_tree().get_nodes_in_group(group):
			if effect is GroundGlitch and effect.by == world.player:
				if effect.kind == GroundGlitch.Kind.WALL:
					effect.crumble()
				else:
					effect.queue_free()
			elif effect is OptoFighter.ShieldBall and effect.owner_opto == world.party_opto:
				effect.queue_free()
	if is_instance_valid(world.party_opto):
		world.party_opto.end_ball_run()
		world.party_opto.end_link()
		world.party_opto.set_order("hold" if training else "follow")

func _next_drill() -> void:
	if not training:
		return
	_clear_drill()
	drill = ""
	for id: String in DRILLS:
		if not world.has_flag("drill_" + id):
			drill = id
			break
	if drill == "":
		finish_training()
		return
	hits = 0
	elapsed = 0.0
	linked_seconds = 0.0
	held_seconds = 0.0
	world.player.glitch_meter = world.player.glitch_meter_max()
	world.player._ground_cooldowns["ground_trap"] = 0.0
	world.player._ground_cooldowns["ground_wall"] = 0.0
	world.party_opto.ball_run_cooldown = 0.0
	world.party_opto.ball_roll_cooldown = 0.0
	world.party_opto.link_cooldown = 0.0
	match drill:
		"trap": GameState.learn_glitch_move("ground_trap")
		"wall": GameState.learn_glitch_move("ground_wall")
		"ball_run", "ball_roll":
			GameState.learn_opto_move("ball_run")
			GameState.learn_opto_move("ball_roll")
		"link": GameState.learn_opto_move("shield_link")
	world.party.select(0)
	world.move_player(world._walkable(world.FIELD_CENTRE + Vector2(-64, 24)))
	world.party_opto.set_order("hold")
	if drill in ["ball_run", "ball_roll", "link"]:
		world.party.select(1)
		world.party_opto.global_position = world._walkable(world.FIELD_CENTRE + Vector2(-64, 0))
		world.party_opto.facing = Vector2.RIGHT
	if drill != "link":
		dummy = PracticeDummy.new()
		dummy.global_position = world._walkable(world.FIELD_CENTRE + Vector2(20 if drill != "wall" else 64, 0))
		(dummy as PracticeDummy).origin = dummy.global_position
		(dummy as PracticeDummy).moving = drill == "trap"
		world.actors_root.add_child(dummy)
		dummy.hit.connect(_dummy_hit)
	if drill == "wall":
		practice_line = Line2D.new()
		practice_line.width = 1.0
		practice_line.default_color = Color("ffd23c")
		practice_line.points = PackedVector2Array([world.FIELD_CENTRE + Vector2(-64, 0), dummy.global_position])
		practice_line.z_index = 70
		world.add_child(practice_line)
	GameState.notify(drill_instruction())

func _pass_drill() -> void:
	if drill == "" or world.has_flag("drill_" + drill):
		return
	world.set_flag("drill_" + drill)
	_next_drill.call_deferred()

func _dummy_hit(_damage: int) -> void:
	if not training:
		return
	match drill:
		"timing":
			if world.controlled_actor() != world.player or hits >= 3:
				return
			if dummy.is_open():
				hits += 1
				dummy.set_open(false)
				elapsed = 0.0
				GameState.notify(drill_instruction())
				if hits == 3:
					_pass_drill()
			else:
				GameState.notify("Too soon. Watch for the gold glow.")
		"ball_run":
			if world.controlled_actor() == world.party_opto and world.party_opto.rolling() and world.party_opto._run_hit.has(dummy):
				_pass_drill()
		"ball_roll":
			if world.controlled_actor() != world.party_opto:
				return
			for ball in get_tree().get_nodes_in_group("opto_ball"):
				if ball.owner_opto == world.party_opto and ball.hit.has(dummy):
					_pass_drill()

func _process(delta: float) -> void:
	if not training:
		return
	if world.area() != "field":
		stop_training()
		return
	if world._ui().scene_playing():
		return
	elapsed += delta
	if drill == "timing" and is_instance_valid(dummy):
		dummy.set_open(hits < 3 and fmod(elapsed, 2.0) >= 1.2)
	elif drill == "trap" and is_instance_valid(dummy):
		var held := false
		for trap in get_tree().get_nodes_in_group("ground_trap"):
			if trap.by == world.player and trap.holds(dummy):
				held = true
		held_seconds = held_seconds + delta if held else 0.0
		if held_seconds >= 1.0:
			_pass_drill()
	elif drill == "link":
		if world.controlled_actor() == world.party_opto and world.party_opto.linked() and world.party_opto.link.ally == world.player:
			linked_seconds += delta
		else:
			linked_seconds = 0.0
		if linked_seconds >= 3.0:
			_pass_drill()

func _physics_process(_delta: float) -> void:
	if not training or drill != "wall" or not is_instance_valid(dummy) or world._ui().scene_playing():
		return
	# A harmless test shot uses the same solid collision layer as arrows.
	# A wall elsewhere cannot pass: it must interrupt this marked shot line.
	var query := PhysicsRayQueryParameters2D.create(world.FIELD_CENTRE + Vector2(-64, 0), dummy.global_position, 1)
	var collision := world.get_world_2d().direct_space_state.intersect_ray(query)
	if collision.is_empty():
		return
	var body: Node = collision["collider"]
	if not body.is_in_group("ground_wall_body"):
		return
	var wall := body.get_parent() as GroundGlitch
	if wall != null and wall.by == world.player and wall.cells.all(func(cell: Vector2i) -> bool:
		return not world.tiled_loader.is_walkable_position(Vector2(cell * world.tiled_loader.tile_size) + Vector2.ONE * 4.0)):
		_pass_drill()

func stop_training() -> void:
	training = false
	drill = ""
	_clear_drill()

class PracticeDummy extends TrainingDummy:
	var origin := Vector2.ZERO
	var moving := false
	var clock := 0.0

	func _physics_process(delta: float) -> void:
		if moving:
			clock += delta
			global_position = origin + Vector2(sin(clock * 1.2) * 20.0, 0)

func finish_training() -> void:
	stop_training()
	world.party.select(0)
	world._scene(world._lines([
		["Gregorio", "Better. Wait for an opening, and keep each other protected. Neither of you has to do everything alone."],
		["Opto", "We'll keep practising."],
		["", "Training completed: MC gains 30 maximum health; Opto gains 30 while controlled (60 while autonomous). This reward is given once."],
		["Gregorio", "Good. Go to Veki, then meet me in the study. Olgra will be joining us."],
	]), func() -> void:
		world.set_flag("training_done")
		GameState.complete_phoenix_training()
		world._sync_story()
		GameState.notify(status()))

func refit_scene() -> void:
	var now := GameState.lasta_stats()
	var refit := "Lasta refit: hull %d → %d; cannon damage %d → %d. In ship battles, Shift activates the turbo. You keep steering." % [
		now["hull"], now["hull"] + BattleShip.REFIT_HULL_BONUS, now["tnt_damage"], now["tnt_damage"] + BattleShip.REFIT_DAMAGE_BONUS]
	world._scene(world._lines([
		["", "Veki and the Breecian engineers finish checking the Lasta's reinforced cannon mounts and hull plates."],
		["Veki", "Harder-hitting cannons. Extra plating. And a turbo. Short bursts."],
		["Opto", "What happens if we keep it on?"],
		["Veki", "You get out and push."],
		["Breecian engineer", "The cut-off handles that. Two seconds of extra thrust, eight seconds cooling afterward."],
		["Veki", "Good. I prefer having an engine. Go see Gregorio; I'll finish the checks."],
		["", refit],
	]), func() -> void:
		world.set_flag("lasta_refitted")
		GameState.notify(status()))

func briefing() -> void:
	world.move_player(world._walkable(world.marker("upper_gregorio") + Vector2(0, 40)))
	world._place(world.guests["olgra"], "upper_gregorio")
	world.guests["olgra"].global_position += Vector2(30, 0)
	world._scene(world._lines([
		["Gregorio", "The Republic promised a second payment. Its arrangements are our lead, whether Sevina intends to pay or not. We need to find the meeting place before the children change hands."],
		["Olgra", "The Republic wants hackers dead. The children, the Sokoli, us. The Sokoli think the money makes them an exception. It doesn’t."],
		["Gregorio", "Olgra is coming with you. Her powers could be useful."],
		["Olgra", "I hear people speaking where I shouldn't. Through walls. Farther away than a voice should carry."],
		["Opto", "Their thoughts?"],
		["Olgra", "No. Their words. If nobody speaks, I hear nothing. And a voice doesn't tell me where it is. We'll have to listen for clues."],
		["Gregorio", "She is also one of my strongest fighters. You won't be protecting her while you do all the work."],
		["Olgra", "Get us near the transfer. A guard giving an order, a child calling to another child. Anything could help us find them."],
		["MC", "Then we find them together."],
	]), func() -> void:
		world.set_flag("mission_briefed")
		world._sync_party()
		world._sync_story()
		GameState.notify(status()))
