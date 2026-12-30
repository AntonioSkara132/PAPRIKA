extends Node

## The Lasta's hull and parts: the damage she keeps after a battle, saves with and without them,
## repairs by the point, Veki's free patch, another try after a lost battle, what each part costs
## and does, the other ships, the yard pages, and the people who open them in each world.
## Run with --fixed-fps 60 and XDG_DATA_HOME set to a test directory.

const STEP := 1.0 / 60.0
## The part's price and the Lasta's numbers with it alone (plating II with plating I).
const PARTS := {
	"plating_1": [800, {"hull": 120, "tnt_damage": 9, "reload": 3.6, "hook_cooldown": 15.0}],
	"plating_2": [1800, {"hull": 145, "tnt_damage": 9, "reload": 3.6, "hook_cooldown": 15.0}],
	"loaders": [1000, {"hull": 100, "tnt_damage": 9, "reload": 3.0, "hook_cooldown": 15.0}],
	"tnt": [1200, {"hull": 100, "tnt_damage": 11, "reload": 3.6, "hook_cooldown": 15.0}],
	"winch": [900, {"hull": 100, "tnt_damage": 9, "reload": 3.6, "hook_cooldown": 11.0}],
}

var game: Node
var ui: GameUI
var layer: CanvasLayer
var checks := 0
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		check(false, "the test requires an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await _frames(2)
	ui = game.game_ui
	layer = CanvasLayer.new()
	add_child(layer)
	_not_owned()
	_damage_and_patch()
	_saves()
	_repairs()
	_parts()
	_other_ships()
	_yard_pages()
	await _sellers()
	_finish()

func _finish() -> void:
	print("Ship parts smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame

## A new game in which the MC has bought the Lasta.
func _own(gold: int = 0, flags: Array = []) -> void:
	GameState.start_new_game()
	GameState.defeated_persistent_enemies.append(GameState.ROCK_UNLOCK_FLAG)
	for flag: String in flags:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.gold = gold

func _battle(enemy_id: String = "parrot_ship", player_id: String = "lasta") -> ShipBattle:
	var battle := ShipBattle.new()
	battle.enemy_id = enemy_id
	battle.player_id = player_id
	layer.add_child(battle)
	battle.set_process(false)
	return battle

## Ends the battle with `hull` left and `result`, through the end banner.
func _end(battle: ShipBattle, hull: int, result: String) -> void:
	var results: Array = []
	battle.finished.connect(func(value: String) -> void: results.append(value))
	battle.player.hull = hull
	battle._end(result)
	for i in int((ShipBattle.END_SECONDS + 0.2) / STEP):
		if results.is_empty():
			battle.step(STEP)
	check(results == [result], "the battle ends \"%s\"" % result)

func _not_owned() -> void:
	GameState.start_new_game()
	GameState.gold = 9000
	for id: String in GameData.LASTA_PARTS:
		check(not GameState.buy_lasta_part(id), "no %s before the MC owns the Lasta" % id)
	check(GameState.repair_lasta() == 0 and GameState.gold == 9000, "no repair before the MC owns the Lasta, and no gold taken")
	ui.open_service("shipyard_otpornik", "Yard")
	check(_buttons().all(func(button: Button) -> bool: return not button.text.contains("gold")), "a yard offers nothing before the MC owns the Lasta")
	ui.close_modal()

func _damage_and_patch() -> void:
	_own()
	check(GameState.lasta_hull() == 100 and GameState.lasta_max_hull() == 100, "the Lasta is bought with a whole hull")
	for result: String in ["won", "harpooned", "boarded"]:
		_own()
		_end(_battle(), 73, result)
		check(GameState.lasta_hull() == 73, "after \"%s\" the hull stays at what was left" % result)
	var next := _battle()
	check(next.player.hull == 73 and next.player.max_hull == 100, "the next battle starts with that hull")
	check(not _radio_has(next, ShipBattle.PATCH_LINE), "Veki has nothing to patch above half")
	_end(next, 12, "won")
	next = _battle()
	check(next.player.hull == 50 and GameState.lasta_hull() == 50, "Veki patches her to half before the next battle")
	check(_radio_has(next, ShipBattle.PATCH_LINE), "Veki says so on the radio")
	_end(next, 0, "lost")
	check(GameState.lasta_hull() == 50, "a lost battle leaves the hull it started with")
	next = _battle()
	check(next.player.hull == 50, "another try starts with the same hull")
	next.free()
	GameState.set_lasta_hull(73)
	next = _battle()
	_end(next, 0, "lost")
	next = _battle()
	check(next.player.hull == 73, "also when that was more than half")
	next.free()
	_own(0, [BattleShip.REFIT_FLAG])
	GameState.set_lasta_hull(1)
	next = _battle()
	check(next.player.hull == 68 and next.player.max_hull == 135, "half of the refitted hull is 68 of 135")
	next.free()

func _radio_has(battle: ShipBattle, text: String) -> bool:
	return ([battle.radio_line] + battle._radio_queue).any(func(line: Array) -> bool: return line.size() > 1 and line[1] == text)

func _saves() -> void:
	_own(5000)
	GameState.buy_lasta_part("plating_1")
	GameState.buy_lasta_part("tnt")
	GameState.set_lasta_hull(81)
	check(GameState.save_game(false), "the game saves")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	GameState.start_new_game()
	check(GameState.lasta_damage == 0 and GameState.lasta_parts.is_empty(), "a new game has no damage and no parts")
	check(GameState.load_game() and GameState.lasta_hull() == 81 and GameState.lasta_max_hull() == 120 and GameState.lasta_parts == ["plating_1", "tnt"], "the hull and the parts load back")
	var old := data.duplicate(true)
	old.erase("lasta_damage")
	old.erase("lasta_parts")
	_write(old)
	check(GameState.load_game() and GameState.lasta_hull() == 100 and GameState.lasta_max_hull() == 100 and GameState.lasta_parts.is_empty(), "a save from before this loads with a whole hull and no parts")
	for bad: Array in [["lasta_damage", -4], ["lasta_damage", "much"], ["lasta_parts", ["cannon"]], ["lasta_parts", ["tnt", "tnt"]], ["lasta_parts", 3]]:
		var broken := data.duplicate(true)
		broken[bad[0]] = bad[1]
		check(not GameState._valid_save(broken), "%s %s is not a valid save" % bad)

func _write(data: Dictionary) -> void:
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func _repairs() -> void:
	_own(103)
	GameState.set_lasta_hull(60)
	check(GameState.lasta_repair_points() == 20 and GameState.repair_lasta() == 20, "103 gold pays for 20 points")
	check(GameState.lasta_hull() == 80 and GameState.gold == 3, "a partial repair costs 5 gold a point")
	check(GameState.repair_lasta() == 0 and GameState.gold == 3, "3 gold repairs nothing")
	GameState.gold = 1000
	check(GameState.repair_lasta() == 20 and GameState.lasta_hull() == 100 and GameState.gold == 900, "a full repair costs what is missing")
	check(GameState.repair_lasta() == 0 and GameState.gold == 900, "a whole hull costs nothing")

func _parts() -> void:
	for id: String in PARTS:
		var price: int = PARTS[id][0]
		var expected: Dictionary = PARTS[id][1]
		_own(price - 1, [ShipBattle.HOOK_FLAG])
		if id == "plating_2":
			GameState.gold = price
			check(not GameState.buy_lasta_part(id) and GameState.gold == price, "plating II needs plating I")
			GameState.lasta_parts.append("plating_1")
			GameState.gold = price - 1
		check(not GameState.buy_lasta_part(id), "%s can't be bought with %d gold" % [id, price - 1])
		GameState.gold = price * 2
		GameState.set_lasta_hull(GameState.lasta_max_hull() - 20)
		var hull := GameState.lasta_hull()
		check(GameState.buy_lasta_part(id) and GameState.gold == price, "%s costs %d gold" % [id, price])
		check(not GameState.buy_lasta_part(id) and GameState.gold == price, "%s is bought once" % id)
		check(GameState.lasta_hull() == hull + int(GameData.LASTA_PARTS[id]["adds"].get("hull", 0)), "%s comes with whole plates and repairs nothing else" % id)
		GameState.lasta_damage = 0
		var battle := _battle()
		check(battle.player.max_hull == int(expected["hull"]) and battle.player.hull == battle.player.max_hull and battle.player.tnt_damage == int(expected["tnt_damage"])
				and is_equal_approx(battle.player.reload_seconds, expected["reload"]) and is_equal_approx(battle.hook_cooldown, expected["hook_cooldown"]), "%s works in a battle" % id)
		battle.fire("left")
		check(is_equal_approx(battle.player.reload["left"], expected["reload"]) and int(battle.tnt[0]["damage"]) == int(expected["tnt_damage"]), "a broadside with %s" % id)
		check(battle.fire_hook() and is_equal_approx(battle.hook_wait, expected["hook_cooldown"]), "a hook shot with %s" % id)
		battle.free()
	_own(9000)
	check(not GameState.buy_lasta_part("winch"), "no winch before she has the hook")
	_own(9000, [BattleShip.REFIT_FLAG, ShipBattle.HOOK_FLAG])
	for id: String in ["plating_1", "plating_2", "loaders", "tnt", "winch"]:
		GameState.buy_lasta_part(id)
	var all := _battle()
	check(all.player.max_hull == 180 and all.player.tnt_damage == 15 and all.player.turbo_installed, "the Phoenix refit and all the parts add up")
	all.free()

func _other_ships() -> void:
	_own(9000, [ShipBattle.HOOK_FLAG])
	for id: String in ["plating_1", "loaders", "tnt", "winch"]:
		GameState.buy_lasta_part(id)
	GameState.set_lasta_hull(70)
	for id: String in ["diplomatic_ship", "needle", "stolen_escort"]:
		var ship := GameData.ship(id)
		var battle := _battle("hacker_ship", id)
		check(battle.player.hull == int(ship["hull"]) and battle.player.max_hull == int(ship["hull"]) and battle.player.tnt_damage == int(ship.get("tnt_damage", 0))
				and is_equal_approx(battle.hook_cooldown, ShipBattle.HOOK_COOLDOWN), "%s flies with its own numbers" % id)
		_end(battle, 5, "won")
		check(GameState.lasta_hull() == 70, "damage to %s is not the Lasta's" % id)
	var in_fleet := BattleShip.new("lasta", Vector2.ZERO, 0.0)
	check(in_fleet.hull == 100 and in_fleet.max_hull == 100 and in_fleet.tnt_damage == 9, "in the fleet battle the Lasta flies whole and without the parts")

func _buttons() -> Array:
	return ui.modal_content.get_children().filter(func(child: Node) -> bool: return child is Button and not child.is_queued_for_deletion())

func _button(text: String) -> Button:
	for button: Button in _buttons():
		if button.text.contains(text):
			return button
	return null

func _page() -> String:
	var texts := PackedStringArray()
	for child in ui.modal_content.get_children():
		if not child.is_queued_for_deletion() and (child is Label or child is Button):
			texts.append(child.text)
	return "\n".join(texts)

func _yard_pages() -> void:
	_own(150)
	GameState.set_lasta_hull(60)
	ui.open_service("shipyard_otpornik", "Yard")
	check(_page().contains("The Lasta's hull: 60 of 100") and _page().contains("The whole hull costs 200 gold. You have 150."), "the yard shows the hull and the price")
	check(_page().contains("100 → 120 hull"), "the yard shows what plating does")
	check(_button("Hull plating I ").disabled, "plating is greyed out without the gold")
	_button("Repair 30 points").pressed.emit()
	check(GameState.lasta_hull() == 90 and GameState.gold == 0 and _page().contains("90 of 100"), "the button repairs what the gold pays for and the page follows")
	check(_button("Repair").disabled, "no repair without gold")
	GameState.gold = 2000
	ui._reopen_service()
	_button("Repair all 10 points").pressed.emit()
	check(_page().contains("Every plate is whole.") and _button("Repair") == null, "a whole ship needs no repair")
	_button("Hull plating I ").pressed.emit()
	check(GameState.lasta_parts == ["plating_1"] and _button("Hull plating I — fitted") != null, "the button buys the plating and shows it fitted")
	ui.close_modal()
	ui.open_service("shipyard_smokva_plug", "Plug")
	check(_page().contains("3.6 → 3.0 s between broadsides"), "the loaders show both times")
	ui.close_modal()
	ui.open_service("shipyard_smokva_fivecap", "Fivecap")
	check(_page().contains("9 → 11 damage a barrel") and _button("Repair") == null, "Fivecap sells the TNT and repairs nothing")
	ui.close_modal()
	ui.open_service("shipyard_skamp", "Skamp")
	check(not _page().contains("winch"), "no winch on Skamp before the hook")
	ui.close_modal()
	GameState.defeated_persistent_enemies.append(ShipBattle.HOOK_FLAG)
	for id in ["skamp", "phoenix", "dijkhaven"]:
		ui.open_service("shipyard_" + id, id)
		check(_page().contains("15 → 11 s between hook shots"), "the winch on " + id)
		ui.close_modal()
	_own(9000)
	ui.open_service("shipyard_dijkhaven", "Works")
	check(_page().contains("Needs Hull plating I first.") and _button("Hull plating II ").disabled and not _button("Hull plating I ").disabled, "Dijkhaven sells plating I to who missed it, then plating II")
	ui.close_modal()

# ---------- who opens the yards ----------

func _sellers() -> void:
	_own(0, [GameState.PASSAGE_FLAG, GameState.OTPORNIK_UNLOCK_FLAG, "otpornik_arrival", "otpornik_lasta_bought"] + SkoljkaWorld.FLAGS)
	game._on_story_travel_requested("otpornik")
	await _opens("otpornik", func(world: Node) -> void: world._foreman())
	for flag: String in [GameState.DAVOR_TAKEN_FLAG, GameState.SMOKVA_UNLOCK_FLAG, "smokva_parrots_beaten", "smokva_donat_joined"]:
		GameState.defeated_persistent_enemies.append(flag)
	game._on_story_travel_requested("smokva")
	await _opens("smokva_plug", func(world: Node) -> void: world.talk_to_hacker(SmokvaWorld.WELDER))
	await _opens("smokva_fivecap", func(world: Node) -> void: world.talk_to_hacker(SmokvaWorld.ARMS_DEALER))
	for flag: String in [GameState.BAVARIN_UNLOCK_FLAG, "bavarin_martin_beaten", GameState.SKAMP_UNLOCK_FLAG, "smokva_flight_seen", "smokva_flight_done", "smokva_back_seen", "smokva_kizaru_news"]:
		GameState.defeated_persistent_enemies.append(flag)
	game._on_story_travel_requested("skamp")
	await _opens("skamp", func(world: Node) -> void: world._on_spot("store_boat"))
	load("res://tests/masnica_smoke.gd").set_flags()
	GameState.current_area = "exterior"
	game._switch_world("phoenix", false, Vector2.ZERO)
	await _opens("phoenix", func(world: Node) -> void:
		if world.preparation.engineers.is_empty():
			world.preparation.sync()
		world.preparation.engineers[0].service_requested.emit("", ""))
	game._on_story_travel_requested("kalafat")
	await _opens("kalafat", func(world: Node) -> void: world.talk_to(KalafatWorld.SHIPWRIGHT))
	GameState.dijkhaven_position = [148, 1950]
	game._switch_world("phoenix", false, Vector2.ZERO, "dijkhaven")
	await _opens("dijkhaven", func(world: Node) -> void: world.talk_to("engineer"))
	GameState.defeated_persistent_enemies.append(PhoenixWorld.FLAG_PREFIX + TouchWorld.JOURNEY_FLAG)
	TouchWorld.story = false
	game._switch_world("phoenix", false, Vector2.ZERO, "touch")
	await _opens("touch", func(world: Node) -> void: world.talk_to("smith"))
	TouchWorld.story = true

## Talks with `talk` and takes the first choice that opens the yard `yard_id`.
func _opens(yard_id: String, talk: Callable) -> void:
	await _frames(8)
	ui.cancel_scene()
	if game.world.get("_scene_on") != null:
		game.world._scene_on = false
	talk.call(game.world)
	await _frames(2)
	var found := false
	for choice: Dictionary in ui._scene_choices.duplicate():
		if not (choice["action"] as Callable).is_valid():
			continue
		if String(choice["label"]).contains("arrows"):
			continue
		ui._end_scene(choice["action"])
		found = ui._active_service_id == "shipyard_" + yard_id
		break
	check(found, "the yard %s opens from a talk in %s" % [yard_id, game.world.get_script().resource_path.get_file()])
	ui.close_modal()
	await _frames(1)
