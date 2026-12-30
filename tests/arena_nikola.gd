extends Node

## Plays the two Nikola fights that can be lost, with a bot as the MC, and
## prints how they go. NIKOLA_PART: "market" (the MC and Davor until Nikola is
## at half) or "air" (the MC alone, flying, from half to the end).
## NIKOLA_ROUNDS: fights in one run (default 3). NIKOLA_LIMIT: game seconds
## a fight may last before it counts as unfinished (default 150).
## The MC is as he comes to Ambar: graduated, Brine, Dalibor's thanks, Davor's
## drills, Glitching I and II, Iron Sword.
## Run headless with --fixed-fps 60 and an isolated XDG_DATA_HOME.

## The bot (NikolaBot) sees a red line or ring REACTION_SECONDS after it shows,
## then walks out of it the shortest way; it Evades a hit it sees coming
## within EVADE_LEAD; it strikes Nikola whenever he can be hit and is in reach,
## and otherwise keeps HOVER_KEEP away from his shadow.
class NikolaBot extends ArenaMcAi:
	const HOVER_KEEP := 46.0
	var _shown := {}

	func step(mc: Player, world: GameWorld, delta: float) -> void:
		_clock += delta
		if GameState.health <= 0:
			mc.velocity = Vector2.ZERO
			return
		var nikola := (world as AmbarWorld)._nikola()
		if nikola == null:
			mc.velocity = Vector2.ZERO
			return
		var danger := _danger(mc, nikola)
		var next_hit: float = danger[0]
		_next_hit = next_hit
		if not mc.is_phasing() and GameState.knows_glitch_move("evade") and mc.glitch_meter >= float(GameData.GLITCH.evade_cost) and next_hit <= EVADE_LEAD:
			mc.glitch_evade()
		var out: Vector2 = danger[1]
		if out != Vector2.ZERO:
			_go(mc, world, mc.global_position + out * 30.0)
			return
		var can_hit := nikola.air_duel or not nikola.airborne()
		var offset := nikola.global_position - mc.global_position
		var reach := float(GameState.weapon_definition().get("reach", 24.0))
		if can_hit and offset.length() <= reach * 0.9:
			mc.facing = mc._cardinal(offset)
			mc.velocity = Vector2.ZERO
			if not mc.is_comboing() and mc._attack_cooldown <= 0.0:
				_strike(mc, nikola)
			return
		if can_hit and nikola.step in ["open", "brawl", "hover", "rise"]:
			_go(mc, world, nikola.global_position)
			return
		# He is up and out of reach: keep a little way off his shadow.
		var away := -offset.normalized() if offset.length() > 1.0 else Vector2.LEFT
		if offset.length() < HOVER_KEEP:
			_go(mc, world, mc.global_position + away * 24.0)
		else:
			mc.velocity = Vector2.ZERO

	func _go(mc: Player, world: GameWorld, at: Vector2) -> void:
		if mc.has_meta("flying_mask"):
			var direction := (at - mc.global_position).normalized()
			var speed := Player.SPEED * GameState.move_speed_scale()
			if mc.is_phasing():
				speed *= float(GameData.GLITCH.evade_speed_share)
			mc.velocity = direction * speed
			if direction.length_squared() > 0.01:
				mc.facing = mc._cardinal(direction)
			mc.move_and_slide()
		else:
			_walk(mc, world, at)

	## [seconds to the soonest seen hit, way out of a seen warning or ZERO].
	func _danger(mc: Player, n: NikolaBoss) -> Array:
		var at := mc.global_position
		var key := n.step
		var seconds := INF
		var out := Vector2.ZERO
		match n.step:
			"swoop_warn", "swoop":
				var closest := Geometry2D.get_closest_point_to_segment(at, n.global_position if n.step == "swoop" else n._from, n._to)
				if closest.distance_to(at) <= NikolaBoss.SWOOP_WIDTH + 8.0:
					var side := at - closest
					out = side.normalized() if side.length() > 0.5 else (n._to - n._from).normalized().orthogonal()
					seconds = (n._left if n.step == "swoop_warn" else 0.0) + closest.distance_to(n.global_position) / NikolaBoss.SWOOP_SPEED
			"dive_warn", "dive":
				var radius := n.smash_radius if n._smashing else NikolaBoss.DIVE_RADIUS
				if NikolaBoss._in_ring(at, n._to, maxf(NikolaBoss.LAND_RADIUS, radius + 24.0) + 6.0):
					var side := at - n._to
					out = side.normalized() if side.length() > 0.5 else Vector2.RIGHT
					seconds = (n._left + NikolaBoss.DIVE_SECONDS) if n.step == "dive_warn" else n._left
			"aim", "hurl":
				var house := String(n._prop.get("kind", "")) == "house"
				var zone := false
				var side := Vector2.ZERO
				if house:
					zone = NikolaBoss._in_ring(at, n._aim, NikolaBoss.HOUSE_RADIUS + 30.0)
					side = at - n._aim
				else:
					var c := Geometry2D.get_closest_point_to_segment(at, n.global_position, n._aim)
					zone = c.distance_to(at) <= NikolaBoss.STALL_WIDTH + 8.0 or NikolaBoss._in_ring(at, n._aim, 26.0)
					side = at - c if c.distance_to(at) > 0.5 else (n._aim - n.global_position).normalized().orthogonal()
				if zone:
					out = side.normalized() if side.length() > 0.5 else Vector2.RIGHT
					seconds = (n._left if n.step == "aim" else 0.0) + NikolaBoss.HURL_SECONDS
			"brawl":
				if n._punch_left > 0.0 and at.distance_to(n.global_position) <= NikolaBoss.PUNCH_REACH + 6.0:
					seconds = n._punch_left
					key = "punch%d" % n._blows
		# A warning counts only once it has been showing for REACTION_SECONDS.
		if seconds == INF and out == Vector2.ZERO:
			_shown.clear()
			return [INF, Vector2.ZERO]
		if not _shown.has(key):
			_shown = {key: _clock}
		if _clock - float(_shown[key]) < REACTION_SECONDS:
			return [INF, Vector2.ZERO]
		return [seconds, out]

var game: Node
var world: AmbarWorld
var ui: GameUI

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		push_error("needs an isolated XDG_DATA_HOME")
		get_tree().quit(1)
		return
	var part := OS.get_environment("NIKOLA_PART")
	part = "market" if part.is_empty() else part
	var rounds := int(OS.get_environment("NIKOLA_ROUNDS")) if not OS.get_environment("NIKOLA_ROUNDS").is_empty() else 3
	var limit := float(OS.get_environment("NIKOLA_LIMIT")) if not OS.get_environment("NIKOLA_LIMIT").is_empty() else 150.0
	randomize()
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	GameState.defeated_persistent_enemies.append(GameState.PASSAGE_FLAG)
	for flag: String in SkoljkaWorld.FLAGS:
		GameState.defeated_persistent_enemies.append(flag)
	var flags := [GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
			"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
			"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
			"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG]
	for flag: String in flags:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH
	GameState.become_brine()
	GameState.give_skamp_thanks()
	GameState.complete_davor_drills()
	GameState.learn_glitch(1)
	GameState.learn_glitch(2)
	GameState.inventory["iron_sword"] = 1
	GameState.equipment["weapon"] = "iron_sword"
	GameState.restore_health()
	game._on_story_travel_requested("ambar")
	for i in 3:
		await get_tree().process_frame
	world = game.world as AmbarWorld
	var story := ["julius_met", "market_won", "palace_entered", "ballroom_met", "ballroom_won", "nikola_thrown"]
	if part == "air":
		story += ["nikola_half", "davor_killed"]
	for flag: String in story:
		world.set_flag(flag)
	world._sync_story()
	world.fight_ai = NikolaBot.new()
	var fight_id := "nikola_air" if part == "air" else "nikola_market"
	print("SETUP part=%s mc_max=%d glitch=%d" % [part, GameState.max_health, GameState.glitch_level()])
	for round in rounds:
		var result := await _one(fight_id, limit)
		print("ROUND %s %d %s" % [part, round, JSON.stringify(result)])
		# Back to just before this fight.
		world._end_fight()
		world._fight_ending = false
		world._fight_held = false
		world._davor_last = -1.0
		for flag: String in ["nikola_half", "nikola_beaten", "davor_killed"]:
			if not part == "air" or flag == "nikola_beaten":
				GameState.defeated_persistent_enemies.erase(flag)
		if part == "air":
			world._set_mc_flying(false)
		world.party.select(0)
		world.player.set_physics_process(true)
		world.player.remove_from_group("trapped")
		world._clear_gold()
		if is_instance_valid(world._julius_figure):
			world._julius_figure.queue_free()
		world._sync_story()
		GameState.restore_health()
		for i in 5:
			await get_tree().physics_frame
	get_tree().quit(0)

func _one(fight_id: String, limit: float) -> Dictionary:
	var waited := 0
	while world.fight != fight_id and waited < 1200:
		ui._end_scene(Callable())
		await get_tree().physics_frame
		waited += 1
	if world.fight != fight_id:
		return {"error": "fight did not start (%s)" % world.fight}
	var seconds := 0.0
	var losses := 0
	var low := 1.0
	var davor_low := 1.0
	var nikola: NikolaBoss = null
	var start_hp := 0
	var on_mc := 0
	var frames := 0
	var won := false
	while seconds < limit:
		if world._scene_playing():
			ui._end_scene(Callable())
		await get_tree().physics_frame
		if nikola == null or not is_instance_valid(nikola) or nikola.is_queued_for_deletion():
			nikola = world._nikola()
			if nikola != null and start_hp == 0:
				start_hp = nikola.health
		if world._fight_ending:
			# The fight is over: won when Nikola is down to his floor, else the MC
			# is down and the fight starts again after the lines.
			if nikola != null and is_instance_valid(nikola) and nikola.health <= nikola.floor_health:
				won = true
				break
			losses += 1
			while world._fight_ending and seconds < limit:
				if world._scene_playing():
					ui._end_scene(Callable())
				await get_tree().physics_frame
			nikola = null
			continue
		if world._fight_held or world.fight != fight_id:
			continue
		seconds += 1.0 / 60.0
		low = minf(low, float(GameState.health) / float(GameState.max_health))
		if is_instance_valid(world.party_davor) and fight_id == "nikola_market":
			davor_low = minf(davor_low, float(world.party_davor.health) / float(maxi(1, world.party_davor.max_health)))
		if nikola != null:
			on_mc += int(nikola._target() == world.player)
			frames += 1
	return {"won": won, "seconds": snappedf(seconds, 0.1), "losses": losses, "mc_end": snappedf(float(GameState.health) / float(GameState.max_health), 0.01),
			"mc_low": snappedf(low, 0.01), "davor_low": snappedf(davor_low, 0.01),
			"nikola_end": nikola.health if nikola != null and is_instance_valid(nikola) else -1, "nikola_start": start_hp, "on_mc": snappedf(float(on_mc) / maxf(1, frames), 0.01)}
