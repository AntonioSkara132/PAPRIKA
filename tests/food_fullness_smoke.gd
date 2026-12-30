extends Node

## Fullness: food past GameState.FULLNESS_CAP is refused and not
## used up, and the bag's Eat button reads Full until there is room, fullness drains over time so the MC can eat again, it does not
## drain while the tree is paused, and companions/recruits have their own.

var checks := 0
var failures := 0
var notices: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var home := OS.get_environment("XDG_DATA_HOME")
	if home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(home + "/"):
		_check(false, "isolated saves required")
		_finish()
		return
	GameState.start_new_game()
	GameState.notification_requested.connect(func(m: String) -> void: notices.append(m))
	# Low max health: ćevapi (32) is past the 40% cap of 50, but an empty
	# stomach still takes it; then even bread is refused.
	GameState.max_health = 50
	GameState.health = 5
	GameState.add_item("cevapi", 1)
	GameState.add_item("bread", 2)
	_check(GameState.use_food("cevapi") and GameState.health == 37, "low max: an empty stomach takes a big meal")
	notices.clear()
	var breads := int(GameState.inventory.get("bread", 0))
	_check(not GameState.use_food("bread") and int(GameState.inventory.get("bread", 0)) == breads, "low max: bread at once is refused and kept")
	_check(notices.is_empty(), "the refusal is silent; the bag shows it")
	_check(not InputMap.has_action("use_food"), "no key eats food")
	var ui: GameUI = load("res://scripts/ui/game_ui.gd").new()
	add_child(ui)
	var bag: InventoryView = ui.inventory_panel
	ui.open_inventory()
	bag._select("bread")
	var full := _bag_button(bag, "Full")
	_check(full != null and full.disabled, "the bag's Eat button is grey and reads Full")
	get_tree().paused = true
	await get_tree().create_timer(2.0, true).timeout
	get_tree().paused = false
	_check(GameState.fullness_of("mc") > GameState.FULLNESS_CAP - 0.01, "fullness does not drain while paused")
	var bread := int(GameData.item("bread").get("heal", 0))
	var wait := (float(bread) / 50.0) / GameState.FULLNESS_DRAIN + 0.5
	await get_tree().create_timer(wait).timeout
	var eat := _bag_button(bag, "Eat")
	_check(eat != null and not eat.disabled, "the button turns back to Eat while the bag stays open")
	_check(GameState.use_food("bread"), "low max: after %.1f s he can eat bread again" % wait)

	# High max health: the cap is 40% of 300 = 120, so three ćevapi (96)
	# fit and a fourth does not.
	GameState.start_new_game()
	GameState.max_health = 300
	GameState.health = 10
	GameState.inventory.erase("cevapi")
	GameState.add_item("cevapi", 4)
	var eaten := 0
	for i in 4:
		if GameState.use_food("cevapi"):
			eaten += 1
	_check(eaten == 3 and int(GameState.inventory.get("cevapi", 0)) == 1, "high max: three ćevapi fit, the fourth is refused (ate %d)" % eaten)
	var before := GameState.fullness_of("mc")
	await get_tree().create_timer(1.0).timeout
	_check(absf(before - GameState.fullness_of("mc") - GameState.FULLNESS_DRAIN) < 0.005, "high max: the stomach drains 2% of max health a second")

	GameState.squad_recruits.append("v1")
	GameState.squad_members["v1"] = {"health": 1, "max_health": 200, "recover_until": 0.0, "weapon": "militia_club", "armor": ""}
	GameState.add_item("bread", 1)
	await get_tree().process_frame
	bag._select("bread")
	var give := _bag_button(bag, "Give to Recruit 1 1/200")
	_check(give != null and not give.disabled, "the bag feeds a hurt recruit")
	if give != null:
		give.pressed.emit()
	_check(true and int(GameState.squad_members["v1"]["health"]) > 1, "a recruit has his own stomach")
	_finish()

func _bag_button(bag: InventoryView, text: String) -> Button:
	for child in bag._detail.get_children():
		if child is Button and (child as Button).text == text and not child.is_queued_for_deletion():
			return child
	return null

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print("%s %s" % ["PASS" if condition else "FAIL", label])

func _finish() -> void:
	print("Food fullness: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
