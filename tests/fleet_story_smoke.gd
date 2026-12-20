extends Node

## The fleet's return to Phoenix after Kalafat and the fleet battle, run for
## real from a save made on Kalafat right after Bojko yielded
## ("kalafat_fleet_launched"):
##  - on Kalafat the Lasta's ramp can be used only after fleet_launched, and
##    takes the party into the Lasta's control room for Phoenix, with Veki,
##    Donat and Opto aboard and Olgra and Malko not; a save made aboard loads
##    on Kalafat at the ramp;
##  - talking to Veki flies to Phoenix with no battle on the way, and the scene
##    at the spaceport plays with the user's lines, the speakers standing
##    there in their own art; nothing is saved before it ends;
##  - when it ends phoenix_fleet_home is saved and the fleet battle opens with
##    Sevina's and Olgra's words on the radio, the flagships named, and the
##    story's lines for its events;
##  - a lost battle loads the save made before it and the battle opens again,
##    with no scene replayed;
##  - a won battle sets phoenix_fleet_battle_won and saves; the status says
##    the next part is not built; a load afterwards plays nothing, opens no
##    battle, and the Lasta's door no longer flies to Kalafat.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

const Story := preload("res://tests/kalafat_story_smoke.gd")

var game: Node
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	_run.call_deferred()

## The flags of a save made on Kalafat when the scene after Bojko's defeat has
## ended: every chapter up to the war news, the flight and Kalafat to the end.
static func set_fleet_launched_flags() -> void:
	Story.set_war_news_flags()
	GameState.complete_phoenix_training()
	for flag: String in [BattleShip.REFIT_FLAG, ShipBattle.HOOK_FLAG, "phoenix_kalafat_flight", "phoenix_icevanillas_beaten", "kalafat_arrived",
			"kalafat_square_met", "kalafat_duel_lost", "kalafat_second_choice_mc", "kalafat_second_won_mc", "kalafat_fleet_launched"]:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_fleet_launched_flags()
	GameState.remember_player_position(Vector2.ZERO)
	game._on_story_travel_requested("kalafat")
	await _frames(6)
	var kalafat := game.world as KalafatWorld
	if kalafat == null:
		_check(false, "Kalafat loads")
		_finish()
		return
	# Bojko's place where he knelt, as the save after the second fight has it.
	var at := kalafat._walkable(kalafat.marker("duel_east")).round()
	kalafat.set_flag(KalafatWorld.SECOND_AT + "%d_%d" % [at.x, at.y])
	kalafat.move_player(kalafat._walkable(kalafat.marker("sq_mc")))
	kalafat.sync()
	kalafat.capture_player_position()
	GameState.save_game(false)
	await _load()
	await _kalafat()
	if not await _flight():
		_finish()
		return
	await _arrival()
	await _battle()
	_finish()

# ---------- Kalafat ----------

func _kalafat() -> void:
	var kalafat := game.world as KalafatWorld
	await _frames(20)
	_check(kalafat != null and not ui.scene_playing(), "a load on Kalafat after fleet_launched plays nothing")
	_check(kalafat.status().contains("Board the Lasta"), "the status says to board the Lasta: %s" % kalafat.status())
	var board := kalafat.spot(KalafatWorld.BOARD_SPOT)
	_check(board != null and board.is_in_group("interactable") and board.global_position == kalafat.marker("lasta_ramp"), "the Lasta's ramp can be used")
	# Before fleet_launched the ramp is closed.
	GameState.defeated_persistent_enemies.erase("kalafat_fleet_launched")
	kalafat.sync()
	_check(not board.is_in_group("interactable"), "before fleet_launched the ramp cannot be used")
	kalafat.board_lasta()
	await _frames(2)
	_check(not ui.scene_playing() and game.world == kalafat, "and boarding does nothing")
	GameState.defeated_persistent_enemies.append("kalafat_fleet_launched")
	kalafat.sync()
	_check(board.is_in_group("interactable"), "with fleet_launched the ramp opens again")

## Boards on Kalafat, checks the control room, loads a save made aboard, boards
## again. Returns true with the party in the control room.
func _flight() -> bool:
	var flight := await _board()
	if flight == null:
		return false
	_check(flight.home and flight.step == "home" and GameState.current_planet == "kalafat", "the flight back is a Kalafat save, step \"home\"")
	_check(flight.crew.keys() == ["veki", "donat", "opto"], "Veki, Donat and Opto are aboard, Olgra and Malko are not (%s)" % [flight.crew.keys()])
	_check(flight.location_title().contains("PHOENIX") and flight.story_status_text().contains("Talk to Veki"), "the title and status: %s / %s" % [flight.location_title(), flight.story_status_text()])
	flight.talk_to("donat")
	await _frames(1)
	_check(ui.scene_playing() and _said() == [["Donat", LastaFlightWorld.HOME_LINES["donat"]]] and ui._scene_lines[0]["focus"] == flight.crew["donat"], "Donat has a line for the flight back")
	ui._end_scene(Callable())
	# A save made aboard loads on Kalafat at the ramp.
	flight.capture_player_position()
	GameState.save_game(false)
	await _load()
	var kalafat := game.world as KalafatWorld
	_check(kalafat != null and kalafat.player.global_position.distance_to(kalafat.marker("lasta_ramp")) < 40.0 and not ui.scene_playing(),
		"a save made aboard loads on Kalafat by the Lasta's ramp")
	flight = await _board()
	if flight == null:
		return false
	flight.talk_to("veki")
	await _frames(1)
	_check(ui.scene_playing() and _said() == LastaFlightWorld.HOME_SET_OFF, "Veki sets off for Phoenix")
	_check(not flight.ship_battle_open(), "no battle on the flight back")
	ui._end_scene(Callable())
	await _frames(8)
	var phoenix := game.world as PhoenixWorld
	_check(phoenix != null and GameState.current_planet == "phoenix", "the Lasta lands in Phoenix")
	return phoenix != null

func _board() -> LastaFlightWorld:
	var kalafat := game.world as KalafatWorld
	if kalafat == null:
		_check(false, "on Kalafat to board")
		return null
	kalafat.move_player(kalafat._walkable(kalafat.marker("lasta_ramp") + Vector2(0, 16)))
	await _frames(2)
	kalafat._on_spot(KalafatWorld.BOARD_SPOT)
	await _frames(1)
	_check(ui.scene_playing() and String(ui._scene_lines[0]["text"]).contains("Olgra and Malko go aboard the flagship"), "boarding plays its line")
	ui._end_scene(Callable())
	await _frames(6)
	var flight := game.world as LastaFlightWorld
	_check(flight != null, "the party is in the Lasta's control room")
	return flight

# ---------- Phoenix ----------

func _arrival() -> void:
	var phoenix := game.world as PhoenixWorld
	await _frames(2)
	_check(ui.scene_playing() and _said() == PhoenixFleetHome.ARRIVAL_LINES, "the scene at the spaceport plays with the user's lines")
	var home := phoenix.fleet_home
	for pair: Array in [["Zuckrov", "zuckrov", "res://assets/art/phoenix/council_zuckrov.png"], ["Bojko", "bojko", "res://assets/art/kalafat/people/bojko_kizaru.png"],
			["Olgra", "olgra", "res://assets/art/phoenix/olgra.png"], ["Malko", "malko", "res://assets/art/phoenix/malko.png"]]:
		var line := _line_of(String(pair[0]))
		var figure: Node2D = home.figures[pair[1]]
		_check(not line.is_empty() and line["focus"] == figure and figure.visible and (figure.get_child(0) as Sprite2D).texture.resource_path == pair[2]
			and figure.global_position.distance_to(phoenix.marker("party_pad")) < 140.0, "%s stands at the spaceport in their own art, and the camera goes to them" % pair[0])
	var donat := _line_of("Donat")
	_check(not donat.is_empty() and donat["focus"] != null and (donat["focus"] as Node2D).visible, "Donat is there for his line")
	_check(phoenix.area() == "city" and phoenix.player.global_position.distance_to(phoenix.marker("party_pad")) < 30.0, "the MC is on the pad")
	_check(not phoenix.has_flag(PhoenixFleetHome.HOME_FLAG) and not _saved("phoenix_fleet_home"), "nothing is saved before the scene ends")
	_check(not phoenix.story_status_text().contains("council") and not phoenix.story_status_text().contains("Kalafat to bring back"), "the status is not the council's: %s" % phoenix.story_status_text())
	await _end_scenes()

func _battle() -> void:
	var phoenix := game.world as PhoenixWorld
	await _frames(2)
	_check(phoenix.has_flag(PhoenixFleetHome.HOME_FLAG) and _saved("phoenix_fleet_home"), "when the scene ends phoenix_fleet_home is set and saved")
	var battle := phoenix.fleet_battle
	_check_battle(battle, "after the scene")
	if battle == null:
		return
	await _frames(2)
	_check(battle.radio_line == PhoenixFleetHome.RADIO_START[0] and battle.radio_time > FleetBattle.RADIO_SECONDS, "Sevina speaks first, and her long line stays up longer (%.1f s)" % battle.radio_time)
	_check(battle.speaker_sides.get("Sevina") == FleetBattle.REPUBLIC and battle.speaker_sides.get("Olgra") == FleetBattle.BREECIA and battle.speaker_sides.get("Bojko") == FleetBattle.BREECIA,
		"Sevina speaks in the Republic's colour, Olgra and Bojko in Breecia's")
	# Every radio line of the start shows in turn.
	var heard: Array = [battle.radio_line]
	for i in 60 * 30:
		await get_tree().process_frame
		if not is_instance_valid(battle):
			break
		if not battle.radio_line.is_empty() and battle.radio_line != heard[-1]:
			heard.append(battle.radio_line)
		if heard.size() >= PhoenixFleetHome.RADIO_START.size():
			break
	_check(heard == PhoenixFleetHome.RADIO_START, "the radio plays Sevina, Olgra, Sevina and Veki in order")
	# The Breecian flagship below half its hull: Bojko's line.
	battle._radio_queue.clear()
	var ours: FleetBattle.Unit = battle.flagships[FleetBattle.BREECIA]
	battle.damage_unit(ours, int(ours.ship.hull - ours.ship.max_hull * 0.45))
	_check(battle._radio_queue.has(["Bojko", "She's holding. Gregorio built her to hold."]), "Bojko's line when the flagship is hit hard")
	# A loss: the save made before the battle loads, and the battle opens again.
	battle.damage_unit(battle.player, 999999)
	await _frames(int(FleetBattle.END_SECONDS * 60.0) + 20)
	phoenix = game.world as PhoenixWorld
	var again := phoenix.fleet_battle if phoenix != null else null
	_check(again != null and again != battle and not ui.scene_playing(), "a lost battle loads the save before it and opens the battle again, with no scene")
	_check_battle(again, "a loss")
	_check(not phoenix.has_flag(PhoenixFleetHome.WON_FLAG), "the loss sets no win")
	# A load with the battle open: the battle again.
	await _load()
	phoenix = game.world as PhoenixWorld
	_check(phoenix.fleet_battle != null and phoenix.fleet_battle != again and not ui.scene_playing(), "a load opens the battle again, with no scene")
	# The win.
	battle = phoenix.fleet_battle
	var theirs: FleetBattle.Unit = battle.flagships[FleetBattle.REPUBLIC]
	battle.damage_unit(theirs, 999999)
	await _frames(int(FleetBattle.END_SECONDS * 60.0) + 20)
	_check(phoenix.has_flag(PhoenixFleetHome.WON_FLAG) and _saved("phoenix_fleet_battle_won"), "the win sets phoenix_fleet_battle_won and saves")
	_check(not phoenix.ship_battle_open() and not ui.scene_playing(), "no battle and no scene after the win")
	_check(phoenix.story_status_text().contains("not built yet"), "the status says the next part is not built: %s" % phoenix.story_status_text())
	await _load()
	await _frames(30)
	phoenix = game.world as PhoenixWorld
	_check(phoenix != null and not phoenix.ship_battle_open() and not ui.scene_playing() and phoenix.has_flag(PhoenixFleetHome.WON_FLAG),
		"a load after the win plays nothing and opens no battle")
	for id: String in phoenix.fleet_home.figures:
		_check(not (phoenix.fleet_home.figures[id] as Node2D).visible, "%s is not at the spaceport after the win" % id)
	_check(not phoenix.council.active() and not ui.scene_playing(), "the council's morning does not play again")
	phoenix.move_player(phoenix._walkable(phoenix.marker("lasta_door")))
	await _frames(2)
	phoenix._on_spot("lasta_door")
	await _frames(8)
	_check(game.world == phoenix and GameState.current_planet == "phoenix" and not ui.scene_playing(), "the Lasta's door no longer flies to Kalafat")

func _check_battle(battle: FleetBattle, how: String) -> void:
	_check(battle != null and is_instance_valid(battle) and battle.state == "fight", "the fleet battle is open after %s" % how)
	if battle == null or not is_instance_valid(battle):
		return
	_check(battle.lines["start"] == PhoenixFleetHome.RADIO_START and battle.lines["flagship_half_0"] == PhoenixFleetHome.RADIO_EVENTS["flagship_half_0"],
		"%s: the battle has the story's radio lines" % how)
	_check(battle.flagship_names == PhoenixFleetHome.FLAGSHIP_NAMES, "%s: the flagships are named %s" % [how, battle.flagship_names])

# ---------- helpers ----------

func _line_of(speaker: String) -> Dictionary:
	for line: Dictionary in ui._scene_lines:
		if line["speaker"] == speaker:
			return line
	return {}

func _end_scenes() -> void:
	for i in 12:
		if not ui.scene_playing():
			return
		ui._end_scene(Callable())
		await _frames(2)

func _load() -> void:
	game._load_saved_game()
	await _frames(8)

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _saved(key: String) -> bool:
	return FileAccess.get_file_as_string(GameState.SAVE_PATH).contains(key)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func _finish() -> void:
	print("fleet story: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
