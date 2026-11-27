extends Node

## Phoenix after Krpa (PhoenixHomecoming): Veki flies the children home from
## Krpa, Malko meets them on the pad, the speech on the palace steps with the
## arrow from the crowd that misses when the MC drops the ground under the
## archer, the offers in the great hall, and Malko's offer of the Needle to
## Veki on the pad. Saves load back into each step.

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
		_check(false, "the homecoming test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	set_story_flags()

	# Off Krpa: Veki flies the children home.
	game._on_story_travel_requested("transfer_station")
	await _frames(3)
	var krpa := game.world as TransferStationWorld
	_check(krpa != null, "the test starts on Krpa after the escape")
	if krpa == null:
		_finish()
		return
	_check(krpa.story_status_text().contains("fly them home to Phoenix"), "Krpa's status says to fly home")
	ui._end_scene(Callable())
	krpa.talk_to_veki()
	_check(_scene_texts().contains("Phoenix, then"), "Veki says they fly to Phoenix")
	ui._end_scene(Callable())
	await _frames(3)
	world = game.world as PhoenixWorld
	_check(world != null and GameState.current_planet == "phoenix", "the Lasta lands at Phoenix")
	if world == null:
		_finish()
		return
	var home := world.homecoming
	_check(home.active() and home.saved_children() == 23, "the homecoming is on, with 23 of 24 children saved")
	_check(world.party_olgra != null and world.party_opto != null and world.party_donat == null, "the party is the MC, Opto and Olgra")

	# 1. Malko meets them on the pad.
	_check(await _until(func() -> bool: return _scene_texts().contains("honour guard is waiting"), 30), "the homecoming plays on landing")
	_check(_scene_texts().contains("23! All 23 of them"), "Malko counts the children who came home")
	_check(world.story_status_text().contains("Malko is waiting on the pad"), "the status before the parade")
	_check(world.malko.visible and world.malko.global_position == world.marker("malko_post"), "Malko waits on the pad")
	_check(world.honour_guard.all(func(s: StationStaff) -> bool: return s.visible), "with the honour guard")
	_check(home.kids.all(func(k: Node2D) -> bool: return k.visible and world.area(k.global_position) == "city" and k.global_position.distance_to(PhoenixHomecoming.PAD_KIDS) < 60.0), "the children stand below the Lasta's ramp")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("kids_home"), "the children are home")
	_check(world.party_olgra == null and world.party.companions.size() == 1 and world.party.companions[0] == world.party_opto, "Olgra leaves the party once the children are home")
	_check(world.guests["olgra"].visible and world.guests["olgra"].global_position.distance_to(PhoenixHomecoming.STEPS_PARTY) < 40.0, "Olgra stands on the palace steps for the speech")
	_check(_scene_texts().contains("People of Phoenix"), "the speech follows straight on")
	_check(home.speech_on() and world.balcony_gregorio.visible and not world.gregorio.visible, "Gregorio speaks from the balcony")
	_check(home.kids.filter(func(k: Node2D) -> bool: return k.visible).size() == PhoenixHomecoming.STEP_KIDS, "the children stand on the steps")
	_check(home.square_crowd.size() > 30 and home.square_crowd.all(func(p: Node2D) -> bool: return p.visible), "the square is full")
	_check(home.student.visible and home.student.rotation == 0.0, "the young Lenovijan is in the crowd")
	_check(world.player.global_position.distance_to(PhoenixHomecoming.STEPS_PARTY) < 16.0, "the party stands on the palace steps")
	_check(_scene_texts().contains("23 children"), "Gregorio names the number")

	# 2. The arrow: a save in the middle of the speech plays it again.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load during the speech")
	await _frames(3)
	world = game.world as PhoenixWorld
	home = world.homecoming
	_check(await _until(func() -> bool: return _scene_texts().contains("People of Phoenix"), 30), "a load during the speech plays it again")
	ui._end_scene(Callable())
	await _frames(1)
	_check(_scene_texts().contains("drops a hand's width") and _scene_texts().contains("arrow goes wide"), "the MC drops the ground under him and the arrow misses")
	_check(home.arrow.visible and home.flash.visible and home.flash.global_position == PhoenixHomecoming.STUDENT_AT, "the arrow and the glitch under his feet are drawn")
	var hit: Vector2 = home.arrow.points[1]
	var miss := hit.distance_to(world.marker("balcony_gregorio"))
	_check(miss > 20.0 and miss < 80.0, "the arrow sticks beside Gregorio, not in him")
	ui._end_scene(Callable())
	await _frames(1)
	_check(not home.flash.visible and is_equal_approx(home.student.rotation, PI / 2.0), "the young man falls")
	_check(world.guards.filter(func(g: StationStaff) -> bool: return g.global_position.distance_to(PhoenixHomecoming.STUDENT_AT) < 20.0).size() == 2, "two guards stand over him")
	_check(_scene_texts().contains("what the Lenovijans are") and _scene_texts().contains("saved my life") and _scene_texts().contains("faded green stop cheering"), "Gregorio blames the Lenovijans and the refugees go quiet")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("speech_done") and world.area() == "great_hall", "inside to the great hall")
	_check(world.guests["olgra"].visible and world.guests["olgra"].global_position == world.marker("hall_olgra"), "Olgra is in the great hall after the speech")
	_check(not home.arrow.visible and not home.student.visible and home.square_crowd.all(func(p: Node2D) -> bool: return not p.visible), "the square is empty afterwards")
	_check(world.guards.all(func(g: StationStaff) -> bool: return g.global_position.distance_to(PhoenixHomecoming.STUDENT_AT) > 20.0), "the guards are back at their posts")
	_check(world.honour_guard.all(func(s: StationStaff) -> bool: return not s.visible), "the honour guard has gone")

	# 3. The offers in the great hall.
	_check(_scene_texts().contains("A house in the upper town") and _scene_texts().contains("I'll teach you how") and _scene_texts().contains("something for her"), "Gregorio's offers to Opto and the MC, and Malko's for Veki")
	_check(world.gregorio.visible and world.gregorio.global_position == world.marker("hall_gregorio"), "Gregorio is in the great hall")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("offers_made") and world.story_status_text().contains("something for Veki"), "the offers are made; Malko waits for Veki")
	_check(home.needle.visible, "the Needle stands on the pad")
	_check(world.malko.global_position.distance_to(PhoenixHomecoming.NEEDLE_MALKO) < 16.0, "Malko waits beside it")
	world.talk_to_opto()
	_check(_scene_texts().contains("door") or _scene_texts().contains("take it") or _scene_texts().contains("name"), "Opto talks about the house")
	ui._end_scene(Callable())

	# A save after the offers loads with Malko at the Needle.
	world.capture_player_position()
	_check(GameState.save_game() and game._load_saved_game(), "save and load after the offers")
	await _frames(3)
	world = game.world as PhoenixWorld
	home = world.homecoming
	await _frames(2)
	_check(not ui.scene_playing(), "no scene replays after the offers")
	_check(home.needle.visible and world.malko.global_position.distance_to(PhoenixHomecoming.NEEDLE_MALKO) < 16.0, "the Needle and Malko are on the pad after a load")

	# Veki and the Needle.
	world.talk_to_veki()
	_check(_scene_texts().contains("The Needle") and _scene_texts().contains("if you fly for us") and _scene_texts().contains("go away, I'm busy"), "Malko offers Veki the Needle and she gives no answer")
	ui._end_scene(Callable())
	await _frames(1)
	_check(world.has_flag("veki_offered"), "the offer is made")
	_check(world.veki.global_position.distance_to(PhoenixHomecoming.NEEDLE_VEKI) < 16.0, "Veki works at the Needle's engines")
	# The next morning Opto's chapter (PhoenixOptoLeaves) comes before the ghetto.
	_check(ui.scene_playing() and _scene_texts().contains("a place in the new KinderYouth home"), "breakfast with Gregorio follows the offer")
	_check(world.area() == "palace_upper" and world.story_status_text().contains("breakfast"), "the MC is in the council room, and the status names the breakfast")
	_check(not world.ghetto.active() and not world.tiled_loader.is_walkable_position(Vector2(1188, 1068)), "the ghetto is not open yet, and its bridge is shut")
	_finish()

## The story up to the escape from Krpa, with one child lost there; the play
## scene uses it too.
static func set_story_flags() -> void:
	var flags: Array = [GameState.PASSAGE_FLAG]
	flags.append_array(SkoljkaWorld.FLAGS)
	flags.append_array([GameState.OTPORNIK_UNLOCK_FLAG, GameState.ROCK_UNLOCK_FLAG, "otpornik_arrival", GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG,
		"smokva_parrots_beaten", "smokva_donat_joined", GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG,
		"smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news", "skamp_opto_joined", "skamp_farewell", "skamp_flight_started",
		"smokva_dvornik_beaten", GameState.AMBAR_UNLOCK_FLAG, "rock77_done"])
	for flag: String in ["julius_met", "market_won", "eastgate_won", "farm_won", "luster_won", "yard_won", "palace_entered", "hall_won", "pjeskers_won",
			"cena_won", "ballroom_met", "ballroom_won", "nikola_thrown", "nikola_half", "nikola_beaten", "julius_erased", "dream_done"]:
		flags.append("ambar_" + flag)
	for flag: String in ["greeted", "arrived", "parade_done", "gregorio_met", "dinner_done", "kids_asked", "donat_left", "training_done",
			"lasta_refitted", "mission_briefed"]:
		flags.append("phoenix_" + flag)
	for drill: String in PhoenixPreparation.DRILLS:
		flags.append("phoenix_drill_" + drill)
	for flag: String in ["hulk_known", "hulk_entered", "found", "bombard", "out", "sokoli_fled", "dvornik_dead", "escaped", "lost_3"]:
		flags.append("krpa_" + flag)
	for flag: String in flags:
		if not GameState.defeated_persistent_enemies.has(flag):
			GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.restore_health()

func _scene_texts() -> String:
	var texts := ""
	for line: Dictionary in ui._scene_lines:
		texts += String(line["text"]) + "\n"
	return texts

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _finish() -> void:
	print("Phoenix homecoming smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
