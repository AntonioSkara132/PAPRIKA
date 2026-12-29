extends Node

## The ultimatum and the brig of Greblo's cruiser (CruiserBrig), from Greblo's ultimatum on:
##  - refusing bombards the city and offers the ultimatum again; surrendering cuts to the cell;
##  - the cell door holds; MC's talk with its questions and three answers;
##  - run 1: MC says nothing, keeps Donat's life, refuses, and stands by Opto: Opto stays;
##  - a reload in the middle keeps the place in the story;
##  - run 2: MC tells, agrees to the peaceful death, joins, tells Opto to do what is best: Opto
##    hears all of it, says yes and leaves; Greblo tells MC the offer was a lie;
##  - both runs: Opto's talk is watched with the listening edges, Donat is taken out and says
##    no, and BugBeard's ship hits the cruiser just in time;
##  - no banned words.
## Run headless with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

var game: Node
var ui: GameUI
var world: DijkhavenWorld
var brig: CruiserBrig
var failures := 0
var checks := 0

func _ready() -> void:
	get_tree().create_timer(300.0).timeout.connect(func() -> void:
		print("FAIL: the test did not finish")
		_finish())
	_run.call_deferred()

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
	load("res://tests/masnica_smoke.gd").set_flags()
	for id in [MasnicaGame.NIGHT_FLAG, MasnicaGame.DONE_FLAG, DijkhavenJobs.COIL_TAKEN_FLAG, DijkhavenJobs.COIL_INSTALLED_FLAG, DijkhavenJobs.BLOCKADE_FLAG]:
		GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + id)
	GameState.max_health = 400
	GameState.restore_health()
	GameState.current_planet = "phoenix"
	GameState.current_area = "exterior"
	GameState.dijkhaven_position = []
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _frames(8)
	_take_world()
	await _ultimatum()
	await _first_run()
	await _second_run()
	_banned_words()
	_finish()

func _take_world() -> void:
	world = game.world as DijkhavenWorld
	brig = world.brig

func _ultimatum() -> void:
	_check(ui.scene_playing() and _said() == CruiserBrig.ULTIMATUM, "a load after the blast opens on Greblo's ultimatum")
	_check(world.coil_greblo != null and world.coil_greblo.visible and not world.veki.visible, "Greblo is at the landing; Veki is gone")
	_check(world.story_status_text().contains("surrender"), "HUD: surrender or the bombardment")
	await _pick("Refuse")
	await _to_choice()
	_check(_said() == CruiserBrig.REFUSE_LINES, "refusing plays the bombardment")
	await _frames(100)
	_check(brig._fire.color.a > 0.4, "the city burns on screen")
	_check(_labels() == ["Back to Greblo's ultimatum"], "and the only way on is back to the ultimatum")
	await _shot("bombardment")
	await _pick("Back to")
	_check(_said() == CruiserBrig.ULTIMATUM and brig._fire.color.a == 0.0, "the ultimatum again, the fire gone")
	await _pick("Surrender")
	_check(_said() == CruiserBrig.SURRENDER_LINES, "surrender: weapons, Anti-Hacker Handcuffs, the cruiser")
	await _advance_all()
	await _wait_scene()
	_check(world.area == "brig" and world.has_flag(CruiserBrig.SURRENDER_FLAG), "cut to the brig, surrender saved")
	_check(world.location_title() == "GREBLO'S CRUISER" and world.only_walk_and_talk(), "the cruiser's title; cuffed, only walking and talking")
	_check(_said() == CruiserBrig.ARRIVE_LINES, "the cell's first lines")
	_check(ui.equipment_label.text.contains("YOUR GEAR: taken |") and not world.party_opto._gear.visible and not world.party_donat._gear.visible, "the weapons are gone: from the HUD and from Opto's and Donat's hands")
	_check(brig.sevina.visible and brig.greblo.visible and not world.coil_greblo, "Sevina and Greblo wait in the interrogation room")
	var cell := Rect2(world.marker("brig_rect_origin") + Vector2(16, 64), Vector2(212, 122))
	_check(cell.has_point(world.player.global_position) and cell.has_point(world.party_opto.global_position) and cell.has_point(world.party_donat.global_position), "all three are in the cell")
	var door := world.marker("brig_rect_origin") + Vector2(CruiserBrig.CELL_FRONT.get_center().x, CruiserBrig.CELL_FRONT.position.y - 6)
	var check := Transform2D(0.0, door)
	_check(world.player.test_move(check, Vector2(0, 40)), "the cell door is shut")
	await _shot("cell")

func _first_run() -> void:
	await _advance_all()
	await _wait_scene()
	_check(world.player.global_position.distance_to(world.marker("brig_seat_at")) < 12.0, "MC is sat at Sevina's table")
	_check(_said() == CruiserBrig.MC_OPENING, "Sevina's offer: the Army, the last Brine, the Voice, Donat's peaceful death")
	await _advance_all()
	await _wait_scene()
	await _to_choice()
	_check(_labels().size() == CruiserBrig.QUESTIONS.size() + 1, "every question can be asked")
	await _shot("mc_talk")
	await _pick("Who was the last Brine?")
	_check(_said().any(func(line: Array) -> bool: return line[1].contains("Greblo looks at the floor")), "Greblo gives away the lie")
	await _advance_all()
	await _wait_scene()
	await _to_choice()
	_check(_labels().size() == CruiserBrig.QUESTIONS.size(), "an asked question is gone")
	await _pick("I've asked enough")
	await _pick("Say nothing")
	await _to_choice()
	await _pick("isn't yours to trade")
	await _to_choice()
	await _pick("Refuse")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserBrig.MC_TALK_FLAG) and not world.has_flag(CruiserBrig.TOLD_FLAG) and not world.has_flag(CruiserBrig.PEACEFUL_FLAG) and not world.has_flag(CruiserBrig.JOINED_FLAG), "MC's three answers are saved")
	_check(world.story_status_text().contains("Talk to Opto"), "HUD: talk to Opto")
	await _reload()
	_check(world.area == "brig" and not ui.scene_playing() and world.story_status_text().contains("Talk to Opto"), "a reload keeps the cell, waiting for Opto")
	world.party_opto.interact(world.player)
	await _frames(1)
	await _to_choice()
	_check(_said().has(["You", "A place in the Army, for me. I told her no."]) and _labels().size() == 3, "Opto is afraid; three answers")
	await _pick("together")
	_check(_said().has(CruiserBrig.CELL_LISTEN[1]), "Opto asks MC to listen; the Voice can, the cuffs are for hackers")
	await _advance_all()
	await _wait_scene()
	_check(brig._listen.visible and world.party_opto.global_position.distance_to(world.marker("brig_seat_at")) < 12.0, "Opto at the table, MC listening")
	_check(world.player.global_position.y < world.marker("brig_cell_door_at").y, "MC stays in the cell")
	var heard := _said()
	_check(heard.has(CruiserBrig.OPTO_HEARS_NOTHING[0]) and heard.has(CruiserBrig.OPTO_HEARS_DONAT_KEPT[0]) and not heard.has(CruiserBrig.OPTO_HEARS_TOLD[0]), "Sevina has nothing on MC")
	_check(heard.any(func(line: Array) -> bool: return line[1].contains("Istrator")) and heard.any(func(line: Array) -> bool: return line[1].contains("Dalibor")), "she offers Dvornik's place and Dalibor's safety")
	await _shot("listening")
	await _advance_all()
	await _wait_scene()
	_check(not brig._listen.visible and not brig.sevina.visible, "the listening ends and Sevina has gone")
	_check(_said() == CruiserBrig.OPTO_SAYS_NO, "one bad thing out of three: Opto says no")
	await _advance_all()
	await _wait_scene()
	_check(_said() == CruiserBrig.DONAT_OUT, "Donat is sent for")
	await _advance_all()
	await _wait_scene()
	_check(_said().has(["Opto", "What do you think she's offering him?"]) and _said().has(CruiserBrig.DONAT_BACK[3]), "off screen; back, he said no")
	await _advance_all()
	await _wait_scene()
	_check(_said().has(CruiserBrig.GREBLO_REFUSED[0]), "Greblo comes for MC anyway")
	await _attack()
	_check(not brig.opto_gone() and world.party_opto.visible, "Opto is still with them")

func _second_run() -> void:
	for flag in [CruiserBrig.MC_TALK_FLAG, CruiserBrig.CELL_FLAG, CruiserBrig.TOGETHER_FLAG, CruiserBrig.OPTO_DONE_FLAG, CruiserBrig.DONAT_FLAG, CruiserBrig.DONE_FLAG]:
		GameState.defeated_persistent_enemies.erase(PhoenixWorld.FLAG_PREFIX + flag)
	await _reload()
	await _wait_scene()
	_check(_said() == CruiserBrig.MC_OPENING, "a load before MC's talk starts it")
	await _to_choice()
	await _pick("I've asked enough")
	await _pick("Tell her")
	await _to_choice()
	await _pick("peaceful")
	await _to_choice()
	await _pick("Accept")
	await _advance_all()
	await _wait_quiet()
	_check(world.has_flag(CruiserBrig.TOLD_FLAG) and world.has_flag(CruiserBrig.PEACEFUL_FLAG) and world.has_flag(CruiserBrig.JOINED_FLAG), "all three answers saved")
	world.party_opto.interact(world.player)
	await _frames(1)
	await _to_choice()
	_check(_said().has(CruiserBrig.CELL_JOINED[0]), "MC tells Opto he said yes")
	await _pick("best")
	await _advance_all()
	await _wait_scene()
	var heard := _said()
	_check(heard.has(CruiserBrig.OPTO_HEARS_TOLD[0]) and heard.has(CruiserBrig.OPTO_HEARS_JOINED[0]) and heard.has(CruiserBrig.OPTO_HEARS_PEACEFUL[0]), "Sevina uses all of it")
	await _advance_all()
	await _wait_scene()
	_check(_said() == CruiserBrig.OPTO_SAYS_YES, "Opto says yes")
	await _advance_all()
	await _wait_scene()
	_check(brig.opto_gone() and not world.party_opto.visible, "Opto has gone with the Republic")
	await _advance_all()
	await _wait_scene()
	_check(not _said().has(["Opto", "What do you think she's offering him?"]), "Donat comes back to MC alone")
	await _advance_all()
	await _wait_scene()
	_check(_said().has(CruiserBrig.GREBLO_JOINED[1]), "Greblo: did you really believe her?")
	await _attack()
	await _reload()
	_check(world.area == "brig" and brig.opto_gone() and world.party_opto.visible and _said().has(CruiserEscape.OPTO_MEETS[1]), "Opto returns to the brig to help")

func _attack() -> void:
	for i in 40:
		if _said().size() > 0 and _said()[ui._scene_index][1].contains("lurches"):
			break
		ui.advance_scene()
		await _frames(1)
	_check(is_instance_valid(world.find_child("BugBeardHit", true, false)), "BugBeard's ship hits the cruiser")
	await _frames(10)
	await _shot("bugbeard")
	await _advance_all()
	await _wait_scene()
	_check(world.has_flag(CruiserBrig.DONE_FLAG) and _said().has(CruiserEscape.BREAK_START[0]), "the attack is saved; the break-out starts (CruiserEscape)")
	_check(not brig.greblo.visible and brig.guards.all(func(guard: Node2D) -> bool: return not guard.visible), "Greblo and all the guards have run to the guns")
	await _advance_all()
	await _wait_quiet()
	_check(world.escape.key.visible and world.story_status_text().contains("Shield Key"), "HUD: form a key")

# ---------- helpers ----------

func _said() -> Array:
	return ui._scene_lines.map(func(line: Dictionary) -> Array: return [line["speaker"], line["text"]])

func _labels() -> Array:
	var out: Array = []
	for button in ui.scene_buttons.get_children():
		if not button.is_queued_for_deletion():
			out.append(String((button as Button).text))
	return out

## Advances to the last line of the playing scene, where its choices are.
func _to_choice() -> void:
	for i in 60:
		if not ui.scene_playing() or ui.scene_lines_left() == 0:
			return
		ui.advance_scene()
		await _frames(1)

## Plays the scene to its end, then waits for whatever comes next.
func _advance_all() -> void:
	await _to_choice()
	if ui.scene_playing() and _labels().size() == 1 and _labels()[0].begins_with("Close"):
		ui.advance_scene()
	await _frames(2)

## Plays on, closing scenes without choices, until a choice containing `part`, and picks it.
func _pick(part: String) -> void:
	for attempt in 12:
		await _to_choice()
		for button in ui.scene_buttons.get_children():
			if (button as Button).text.contains(part):
				(button as Button).pressed.emit()
				await _wait_scene()
				return
		if ui.scene_playing() and _labels().size() == 1 and _labels()[0].begins_with("Close"):
			ui.advance_scene()
			await _wait_scene()
		else:
			break
	_check(false, "no choice '%s' among %s" % [part, _labels()])

func _wait_scene() -> void:
	for i in 180:
		await _frames(1)
		if ui.scene_playing() and not brig._busy:
			return

func _wait_quiet() -> void:
	for i in 180:
		await _frames(1)
		if not ui.scene_playing() and not brig._busy:
			return

func _reload() -> void:
	world._save()
	_check(game._load_saved_game(), "the save loads")
	await _frames(8)
	_take_world()

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME") + "/%s.png" % name)

func _banned_words() -> void:
	var found: Array = []
	for path in ["res://scripts/world/cruiser_brig.gd", "res://scripts/world/dijkhaven_jobs.gd", "res://scripts/world/cruiser_escape.gd", "res://scripts/actors/raja_tiger.gd"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["killers", "execute", "execution"]:
			if text.contains(word):
				found.append("%s in %s" % [word, path])
	_check(found.is_empty(), "no banned words %s" % [found])

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)

func _finish() -> void:
	print("cruiser_brig_smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
