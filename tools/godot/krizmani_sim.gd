extends Node
## Simulates the Krizmani's ambush on the rock with bots on both sides (the MC
## played by ArenaMcAi) from the save in the (isolated) save directory, and
## prints how it goes. Run headless with --fixed-fps 60; SIM_SEED picks the trial.
const LIMIT := 300.0
var game: Node
var ui: GameUI
var world: KrizmaniRockWorld

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(int(OS.get_environment("SIM_SEED")) if OS.get_environment("SIM_SEED") != "" else 1)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	game._load_saved_game()
	await _frames(10)
	for flag in [CoyoteRaidWorld.JOURNEY_FLAG, CoyoteRaidWorld.BOARDED_FLAG, CoyoteRaidWorld.DONE_FLAG, KrizmaniRockWorld.LANDED_FLAG, KrizmaniRockWorld.AMBUSH_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + flag)
	game._switch_world("phoenix", false, Vector2.ZERO, "krizmani_rock")
	await _frames(6)
	world = game.world as KrizmaniRockWorld
	await _skip()
	world.bot = ArenaMcAi.new()
	print("SIM start: them=%d MC hp %d/%d gear %s" % [world.foes.size(), GameState.health, GameState.max_health, str(GameState.equipment)])
	var t := 0.0
	var losses := 0
	var next_log := 0.0
	while t < LIMIT and not world.has_flag(KrizmaniRockWorld.DONE_FLAG):
		if ui.scene_playing():
			if ui._scene_lines.size() > 0 and ui._scene_lines[0]["text"] == KrizmaniRockWorld.LOST_LINES[0][1]:
				losses += 1
				print("SIM %5.1fs: the MC is knocked out; the fight starts again" % t)
			ui._end_scene(Callable())
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if t >= next_log:
			next_log += 15.0
			_log(t)
	print("SIM end: %s after %.0fs, %d knockouts" % ["WON" if world.has_flag(KrizmaniRockWorld.DONE_FLAG) else "NOT WON", t, losses])
	get_tree().quit()

func _log(t: float) -> void:
	var ours := ["MC %d" % GameState.health]
	for c in [world.party_donat, world.party_opto]:
		ours.append("%s %s" % [c.name.trim_prefix("Party"), "banished" if world.banished.has(c) else ("down" if c.down else str(c.health))])
	var theirs := []
	for f in world.foes:
		if is_instance_valid(f) and f.health > 0 and not (f as Krizman).has_escaped:
			theirs.append("%s %d" % [String(f.definition.get("name", f.enemy_id)), f.health])
	print("SIM %5.1fs | us: %s | them (%d): %s" % [t, ", ".join(ours), theirs.size(), ", ".join(theirs)])

func _skip() -> void:
	for i in 20:
		if ui.scene_playing():
			ui._end_scene(Callable())
		await _frames(3)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
