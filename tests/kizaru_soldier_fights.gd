extends Node

## Real fights with the Republic soldiers on the Istrator ship (KizaruSoldiers):
## for each group, the whole party walks in by the group's doorway, the MC driven
## by ArenaMcAi, Donat, Davor and Opto following him as in the story. Prints who
## won, how long it took and how much health the MC and the companions had left.
## KZ_ROUNDS sets the fights per group (3), KZ_GROUPS a comma list of group ids.
## Run with --fixed-fps 60 and an isolated XDG_DATA_HOME.

const LIMIT_SECONDS := 120.0

var game: Node
var smokva: SmokvaWorld
var ui: GameUI
var bot: ArenaMcAi
var knocked_out := false
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Istrator soldier fights require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	KizaruSoldiersSetup.flags()
	game._on_story_travel_requested("smokva")
	await get_tree().process_frame
	smokva = game.world as SmokvaWorld
	ui.cancel_scene()
	smokva.cross_to_kizaru()
	await get_tree().physics_frame
	ui.cancel_scene()
	smokva.player.respawned.connect(func() -> void: knocked_out = true)
	var rounds := int(OS.get_environment("KZ_ROUNDS")) if OS.get_environment("KZ_ROUNDS") != "" else 3
	var only := OS.get_environment("KZ_GROUPS").split(",", false)
	var summary := []
	for group: Dictionary in KizaruSoldiers.GROUPS:
		if group["id"] == "cupboard" or (not only.is_empty() and not only.has(group["id"])):
			continue
		var wins := 0
		var lines := []
		for i in rounds:
			var result: Dictionary = await _fight(group, i)
			if result["won"]:
				wins += 1
			lines.append("%.0fs MC %d%% comp %s" % [result["seconds"], result["mc"], result["companions"]])
		summary.append("%-10s %d soldiers: party won %d of %d; %s" % [group["id"], result_size(group), wins, rounds, "; ".join(lines)])
	for line: String in summary:
		print(line)
	_finish()

func result_size(group: Dictionary) -> int:
	return (group["soldiers"] as Array).size() + (1 if group["id"] == "boot" else 0)

func _fight(group: Dictionary, seed: int) -> Dictionary:
	for g: Dictionary in KizaruSoldiers.GROUPS:
		for n in (g["soldiers"] as Array).size():
			GameState.defeated_persistent_enemies.erase(SmokvaWorld.SKAMP_FLIGHT_PREFIX + KizaruSoldiers.flag("%s_%d" % [g["id"], n + 1]))
	for node in smokva.actors_root.get_children():
		if node is Projectile:
			node.queue_free()
	GameState.restore_health()
	for companion: RaidSoldier in smokva._companions():
		companion.revive(companion.max_health)
		companion.set_order("follow")
	smokva.party.select(0)
	smokva.kizaru_soldiers.reset()
	smokva.move_player(smokva.kizaru_soldiers.plan_point(group["deck"], Vector2(group["enter"][0], group["enter"][1])))
	await get_tree().physics_frame
	smokva.player.glitch_meter = smokva.player.glitch_meter_max()
	knocked_out = false
	bot = ArenaMcAi.new()
	bot.rng.seed = 500 + seed
	var seconds := 0.0
	var won := false
	while seconds < LIMIT_SECONDS:
		await get_tree().physics_frame
		seconds += 1.0 / Engine.physics_ticks_per_second
		if ui.scene_playing():
			ui.cancel_scene()
		if knocked_out:
			break
		var awake := smokva.kizaru_soldiers.soldiers.values().filter(func(e) -> bool: return is_instance_valid(e) and e.process_mode != Node.PROCESS_MODE_DISABLED)
		if awake.is_empty() and smokva.kizaru_soldiers.group_awake(group["id"]):
			won = true
			break
	bot = null
	var companions := []
	for companion: RaidSoldier in smokva._companions():
		companions.append("%s %d" % [companion.soldier_name.substr(0, 2), companion.health])
	var mc := 0 if knocked_out else roundi(100.0 * GameState.health / GameState.max_health)
	print("FIGHT %s %d: %s after %.1f s; MC %d%%; %s" % [group["id"], seed + 1, "party" if won else ("knockout" if knocked_out else "time"), seconds, mc, ", ".join(companions)])
	return {"won": won, "seconds": seconds, "mc": mc, "companions": "/".join(companions)}

func _physics_process(delta: float) -> void:
	if bot != null and smokva != null and is_instance_valid(smokva.player):
		bot.step(smokva.player, smokva, delta)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Istrator soldier fights: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
