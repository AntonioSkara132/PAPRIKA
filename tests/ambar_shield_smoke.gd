extends Node

## Opto's bubble in the Ambar fights: nobody of the party inside it (Opto, the
## MC, Donat, Davor, the Turtles) takes damage from any enemy attack, and the
## same attacks hurt them in full outside it.
##
## For each fight (the market, with the Turtles and the hackers; the ballroom,
## with Flasta, Pjeskers and Cena; the market against Nikola) Opto raises his
## real shield, the allies stand in it, and then:
##   - every damage path is called directly, from outside the ArenaTeams slots
##     as tweens and timers do it: a melee blow, Flasta's echo, Nikola's
##     house, his landing blow and a wall slam, and a hostile shot;
##   - the enemies' own AI fights them for FIGHT_SECONDS, everyone kept in the
##     bubble.
## Then the bubble is taken away and the same direct paths and the AI must
## hurt them. Run headless with an isolated XDG_DATA_HOME and --fixed-fps 60.

const FIGHT_SECONDS := 8.0
const BLOW := 40

var game: Node
var world: AmbarWorld
var ui: GameUI
var checks := 0
var _allies_now: Array[Node2D] = []
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the shield test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	for flag: String in [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
			"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("ambar")
	for i in 3:
		await get_tree().process_frame
	world = game.world as AmbarWorld
	_check(world != null and world.party_opto != null, "on Ambar with Opto")
	if world == null:
		_finish()
		return
	await _fight("market")
	await _fight("ballroom")
	await _fight("nikola_market")
	_finish()

func _fight(id: String) -> void:
	world.start_fight(id)
	for i in 8:
		ui._end_scene(Callable())
		await _frames(3)
	_check(world.fight == id, "%s: the fight is on" % id)
	if world.fight != id:
		return
	var opto := world.party_opto
	if world.teams.entry_of(opto).is_empty():
		# Opto stays in the palace for the Nikola market fight; he joins here
		# so the market's attacks meet his bubble.
		opto.visible = true
		world._join_team(opto)
	var allies := _allies()
	_allies_now = allies
	var names := []
	for body in allies:
		names.append(String(body.name))
	print("%s: party %s, foes %s" % [id, ", ".join(names), ", ".join(world.foes.filter(func(f): return is_instance_valid(f)).map(func(f): return String(f.name)))])
	var nikola := _foe_of(NikolaBoss)
	if nikola != null:
		# Opto, joined from the palace, comes out to the market with them.
		opto.place(world._walkable((nikola as Node2D).global_position + Vector2(0, 60)))
	var spot := world._walkable(opto.global_position)
	print("%s: Opto down %s returning %s rolling %s health %d/%d visible %s; held %s" % [id, opto.down, opto.returning, opto.rolling(), opto.health, opto.max_health, opto.visible, str(world.get("_fight_held"))])
	_place(allies, spot)
	# The real shield, raised by Opto.
	_no_new_shield = false
	opto.shield_cooldown = 0.0
	opto.casting = ""
	_check(opto.raise_shield(), "%s: Opto raises his shield" % id)
	var bubble: OptoFighter.OptoShield = null
	for i in int(OptoFighter.SHIELD_WARN_SECONDS * 60) + 20:
		await _frames(1)
		_place(allies, spot)
		bubble = _bubble()
		if bubble != null:
			break
	_check(bubble != null, "%s: the bubble stands" % id)
	if bubble == null:
		return
	bubble.left = 10000.0
	for body in allies:
		_check(OptoFighter.shielded(body), "%s: %s is in the bubble" % [id, body.name])
	await _direct_paths(id, allies, true)
	await _ai_fight(id, allies, spot, true)
	# Without the bubble the same attacks hurt. He would raise the next one as soon as he can.
	_no_new_shield = true
	bubble.left = 0.0
	await _frames(3)
	if is_instance_valid(bubble):
		bubble.queue_free()
	if is_instance_valid(opto.moving_shield):
		opto.moving_shield.queue_free()
	await _frames(2)
	_heal(allies)
	_place(allies, spot)
	for body in allies:
		_check(not OptoFighter.shielded(body), "%s: %s is out of any bubble" % [id, body.name])
	await _direct_paths(id, allies, false)
	await _ai_fight(id, allies, spot, false)

## Team 0 fighters in the fight, the MC among them when he fights.
func _allies() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for entry in world.teams.fighters:
		var node = entry["node"]
		if int(entry["team"]) == 0 and is_instance_valid(node) and not world._away.has(node) and not world._benched.has(node) and node is Node2D and (node as CanvasItem).visible and not world.teams.is_beaten(node):
			out.append(node)
	if world.player.visible and not out.has(world.player) and not world.mc_away():
		out.append(world.player)
	# In the ballroom the MC is out in the city (AmbarWorld.mc_away).
	if world.mc_away() or world.fight == "ballroom":
		out.erase(world.player)
	return out

func _bubble() -> OptoFighter.OptoShield:
	for node in world.actors_root.get_children():
		if node is OptoFighter.OptoShield and not node.is_queued_for_deletion():
			return node
	return null

## Everyone close round Opto, well inside the bubble.
func _place(allies: Array[Node2D], spot: Vector2) -> void:
	var k := 0
	for body in allies:
		var at := spot if body == world.party_opto else spot + Vector2.from_angle(k * 1.3) * 12.0
		k += 1
		if body is RaidSoldier:
			(body as RaidSoldier).place(at)
		else:
			body.global_position = at
		if body is CharacterBody2D:
			(body as CharacterBody2D).velocity = Vector2.ZERO
		# The Turtles' own moves (Shelly's spin, the snowmen that cost
		# Mr. CarrotNose health) would carry them out of the bubble or cost
		# health without any attack; they stand still and are only targets.
		if body is Enemy:
			body.set_physics_process(false)

## True while Opto may not raise a shield on his own: healing him also readies his powers.
var _no_new_shield := false

func _heal(allies: Array[Node2D]) -> void:
	GameState.restore_health()
	for body in allies:
		if body is RaidSoldier:
			(body as RaidSoldier).revive((body as RaidSoldier).max_health)
			if body is OptoFighter and _no_new_shield:
				(body as OptoFighter).shield_cooldown = 10000.0
		elif body is Enemy:
			(body as Enemy).health = (body as Enemy).max_health

func _health(body: Node2D) -> int:
	if body is Player:
		return GameState.health
	return int(body.get("health"))

## Full health, no short invulnerability after a hit, and no armour of Opto's
## that his own AI brings out after a blow, so each path is measured alone.
func _ready_to_hit(body: Node2D) -> void:
	_heal(_allies_now)
	if body is Player:
		(body as Player)._invulnerability = 0.0
	# Davor's AI leaps, and a leap passes over blows.
	if body is RaidSoldier and (body as RaidSoldier).leaping():
		(body as RaidSoldier)._end_leap(false)
	# Donat's own AI evades and dashes through blows on its own.
	if body is DonatFighter:
		(body as DonatFighter).cancel_glitch()
	if body is OptoFighter:
		var opto := body as OptoFighter
		opto.golden_left = 0.0
		if opto.shapes != null:
			opto.shapes.reset()

func _party_health() -> int:
	var total := 0
	for body in _allies_now:
		total += _health(body)
	return total

func _foe_of(type) -> Node2D:
	for foe in world.foes:
		if is_instance_valid(foe) and is_instance_of(foe, type):
			return foe
	return null

## Calls each damage path on each ally; inside the bubble none may cost health,
## outside every one must.
func _direct_paths(id: String, allies: Array[Node2D], inside: bool) -> void:
	var where := "inside" if inside else "outside"
	var foe: Node2D = null
	for f in world.foes:
		if is_instance_valid(f):
			foe = f
			break
	var flasta := _foe_of(FlastaBoss) as FlastaBoss
	var nikola := _foe_of(NikolaBoss) as NikolaBoss
	var spot := world.party_opto.global_position
	# The foes stand still here, so only the path under test costs health;
	# their own attacks come in _ai_fight.
	for f in world.foes:
		if is_instance_valid(f):
			f.set_physics_process(false)
	# The party's own AI (Davor's leaps, Donat's evades) is off too, so a shot
	# measures the bubble and not a dodge.
	for body in allies:
		body.set_physics_process(false)
	for body in allies:
		var paths := {}
		# A hostile shot from 70 px away, straight at them. They stand close
		# together, so whoever of them it reaches first counts.
		_ready_to_hit(body)
		var shot_before := _party_health()
		# Outside, a shot that a stall or rubble on its way stops is tried again
		# from the next side.
		for side in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var from: Vector2 = body.global_position - side * 70.0
			if inside and not (world.tiled_loader.is_walkable_position(from) and world.tiled_loader.is_walkable_position(body.global_position - side * 35.0)):
				continue
			var shot := Projectile.new()
			world.actors_root.add_child(shot)
			# Inside, it starts out of the bubble and must stop at its edge;
			# outside it starts close, so nothing else takes it.
			shot.configure(body.global_position - side * (70.0 if inside else 16.0) + Vector2(0, -8), side, BLOW, 220.0, 140.0, false)
			# A shot of team 1, as the foes' shots are; ArenaTeams sets its mask.
			world.teams.helper_team[shot.get_instance_id()] = 1
			shot.collision_mask = (shot.collision_mask & ArenaTeams.WALLS) | ArenaTeams.TEAM_LAYERS[0]
			await _frames(40)
			if is_instance_valid(shot):
				shot.queue_free()
			if inside or _party_health() < shot_before:
				break
		paths["hostile shot"] = shot_before - _party_health()
		# A blow, called from outside the slots.
		_ready_to_hit(body)
		var before := _health(body)
		body.take_damage(BLOW, foe.global_position if foe != null else body.global_position + Vector2(20, 0))
		paths["blow"] = before - _health(body)
		if flasta != null:
			_ready_to_hit(body)
			before = _health(body)
			flasta._echo(body.global_position, BLOW, 0.05)
			await _frames(12)
			paths["Flasta's echo"] = before - _health(body)
		if nikola != null:
			nikola.spare_mc = false
			_ready_to_hit(body)
			before = _health(body)
			nikola._prop_lands("house", nikola.global_position, body.global_position, null)
			await _frames(2)
			paths["Nikola's house"] = before - _health(body)
			# The house leaves rubble (blocked cells) round them, which would
			# stop the next shots; it is cleared as a new market fight does.
			for group_id in world._market_rubble:
				world.tiled_loader.set_group_blocked(group_id, false)
			world._market_rubble.clear()
			for node in get_tree().get_nodes_in_group("market_smash"):
				node.queue_free()
			_place(allies, spot)
			_ready_to_hit(body)
			before = _health(body)
			nikola._hit(body, NikolaBoss.LAND_DAMAGE)
			paths["Nikola's landing blow"] = before - _health(body)
			# Outside, his blows throw them (AmbarWorld.throw_body); the throw
			# runs its course before they are put back.
			await _frames(30)
			for b in allies:
				b.set_physics_process(false)
			_place(allies, spot)
		if body is CharacterBody2D:
			_ready_to_hit(body)
			before = _health(body)
			world._wall_slam(body as CharacterBody2D, body.global_position, Vector2(12, 0))
			paths["wall slam"] = before - _health(body)
		for path: String in paths:
			var lost := int(paths[path])
			if inside:
				_check(lost == 0, "%s: %s %s the bubble takes nothing from %s (lost %d)" % [id, body.name, where, path, lost])
			else:
				_check(lost > 0, "%s: %s %s the bubble is hurt by %s (lost %d)" % [id, body.name, where, path, lost])
		# Let any throw (AmbarWorld.throw_body) end before the next one.
		await _frames(30)
		for b in allies:
			b.set_physics_process(false)
		_heal(allies)
		_place(allies, spot)
	for body in allies:
		if not body is Enemy:
			body.set_physics_process(true)

## The enemies' own AI for FIGHT_SECONDS, everyone held where they stand.
func _ai_fight(id: String, allies: Array[Node2D], spot: Vector2, inside: bool) -> void:
	_heal(allies)
	# The foes start close by, so they attack within the time.
	var k := 0
	for foe in world.foes:
		if not is_instance_valid(foe):
			continue
		# The market's hackers wait for the player to come near.
		foe.set_physics_process(true)
		if foe is Node2D and not foe is NikolaBoss:
			(foe as Node2D).global_position = world._walkable(spot + Vector2.from_angle(k * 1.7) * 36.0)
			k += 1
	var lost := {}
	for body in allies:
		lost[body] = 0
	var last := {}
	for body in allies:
		last[body] = _health(body)
	# Nikola spends much of his time in the air, out of reach.
	var seconds := FIGHT_SECONDS * (2.0 if _foe_of(NikolaBoss) != null or id == "ballroom" else 1.0)
	for i in int(seconds * 60):
		await _frames(1)
		_place(allies, spot)
		# The party hits back; the foes stay up so the attacks keep coming.
		for foe in world.foes:
			if is_instance_valid(foe) and foe.health < foe.max_health * 3 / 4:
				foe.health = foe.max_health
		for body in allies:
			var now := _health(body)
			if now < int(last[body]):
				lost[body] = int(lost[body]) + int(last[body]) - now
			last[body] = now
			# Keep them standing, so the foes keep coming.
			if now < 60:
				if body is Player:
					GameState.restore_health()
				elif body is RaidSoldier:
					(body as RaidSoldier).health = (body as RaidSoldier).max_health
				elif body is Enemy:
					(body as Enemy).health = (body as Enemy).max_health
				last[body] = _health(body)
	var nikola := _foe_of(NikolaBoss) as NikolaBoss
	if nikola != null:
		print("%s: Nikola at %s state %s airborne %s; held %s scene %s" % [id, nikola.global_position.round(), str(nikola.get("state")), nikola.airborne(), str(world.get("_fight_held")), world._scene_playing()])
	if not inside:
		for foe in world.foes:
			if is_instance_valid(foe):
				print("  foe %s at %s (spot %s) pp %s state %s" % [foe.get("enemy_id"), foe.global_position.round(), spot.round(), foe.is_physics_processing(), str(foe.get("state"))])
	var total := 0
	var parts := []
	for body in allies:
		total += int(lost[body])
		parts.append("%s %d" % [body.name, int(lost[body])])
	if inside:
		_check(total == 0, "%s: %.0f s of the enemies' attacks in the bubble cost nothing (%s)" % [id, seconds, ", ".join(parts)])
	else:
		_check(total > 0, "%s: %.0f s of the same attacks out of it hurt (%s)" % [id, seconds, ", ".join(parts)])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)
	else:
		print("ok   " + message)

func _finish() -> void:
	print("Ambar shield smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
