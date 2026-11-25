extends Node

## The two optional clues in the Ambar palace: Julius's office behind the green
## door in the gallery, with the ledger on the desk, and the empty cell behind
## the low door in the kitchen pantry. Both open after the Sokoli fights in
## the kitchen and gallery and shut once the ballroom meeting has happened.

var game: Node
var world: AmbarWorld
var ui: GameUI
var failures := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "Ambar tests require an isolated save directory")
		_finish()
		return
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	ui = game.game_ui
	for flag: String in [GameState.AMBAR_UNLOCK_FLAG, "ambar_julius_met", "ambar_palace_entered", "ambar_yard_won", "ambar_hall_won"]:
		GameState.defeated_persistent_enemies.append(flag)
	GameState.max_health = GameState.GRADUATED_MAX_HEALTH + GameState.BRINE_MAX_HEALTH_BONUS
	GameState.become_brine()
	GameState.restore_health()
	game._on_story_travel_requested("ambar")
	for i in 3:
		await get_tree().process_frame
	world = game.world as AmbarWorld
	_check(world != null and world.tiled_loader.map_loaded, "on Ambar")
	if world == null:
		_finish()
		return
	ui.cancel_scene()
	_check_shut_rules()
	world.set_flag("pjeskers_won")
	world.set_flag("cena_won")
	await _check_cell()
	await _check_office()
	await _reload("after the office")
	_check(world.has_flag("ledger_taken") and world.ledger_sprite != null and not world.ledger_sprite.visible, "after a load the ledger stays taken")
	await _check_read_button()
	_finish()

func _check_shut_rules() -> void:
	_check(world._palace_way_shut("kitchen_cell_door") != "", "the low door stays shut until the cook is beaten")
	_check(world._palace_way_shut("gallery_office_door") != "", "the green door stays shut until Cena is gone")
	world.set_flag("pjeskers_won")
	_check(world._palace_way_shut("kitchen_cell_door") == "" and world._palace_way_shut("gallery_office_door") != "", "after the cook the low door opens, the green one not yet")
	world.set_flag("cena_won")
	_check(world._palace_way_shut("gallery_office_door") == "", "after Cena the green door opens")
	world.set_flag("ballroom_met")
	_check(world._palace_way_shut("kitchen_cell_door") != "" and world._palace_way_shut("gallery_office_door") != "", "after the ballroom meeting both are shut")
	for flag: String in ["pjeskers_won", "cena_won", "ballroom_met"]:
		GameState.defeated_persistent_enemies.erase(AmbarWorld.FLAG_PREFIX + flag)

func _check_cell() -> void:
	world.move_player(world._walkable(world.marker("kitchen_cell_door_at")))
	await _frames(2)
	ui.cancel_scene()
	_check(world.area() == "palace_kitchen", "in the kitchen by the pantry")
	world._on_spot("kitchen_cell_door")
	await _frames(3)
	_check(world.area() == "palace_cell" and world.location_title() == "PAJSER · THE PALACE · THE CELL", "through the low door into the cell")
	_check(world.tiled_loader.is_walkable_position(world.player.global_position), "the player stands on open floor in the cell")
	_check(world.has_flag("cell_seen") and _scene_texts().contains("Nobody is here"), "the first look at the empty cell")
	var texts := _scene_texts()
	ui.cancel_scene()
	await _capture("cell")
	for id: String in ["cell_blanket", "cell_horse", "cell_drawings", "cell_hopscotch", "cell_bowls", "cell_bucket", "cell_vent"]:
		_check(world.markers.has(id), "the cell has %s" % id)
		world._on_spot(id)
		texts += "\n" + _scene_texts()
		ui.cancel_scene()
	_check(texts.contains("horse") and texts.contains("tally marks"), "the cell looks describe what was left behind")
	_check(not texts.contains("KY") and not texts.contains("Kinder"), "nothing in the cell says what KY means")
	world._on_spot("cell_door")
	await _frames(2)
	_check(world.area() == "palace_kitchen" and world.tiled_loader.is_walkable_position(world.player.global_position), "back up into the kitchen")
	ui.cancel_scene()

func _check_office() -> void:
	world.move_player(world._walkable(world.marker("gallery_office_door_at")))
	await _frames(2)
	ui.cancel_scene()
	_check(world.area() == "palace_gallery" and world.fight == "", "in the gallery, quiet after Cena")
	world._on_spot("gallery_office_door")
	await _frames(3)
	_check(world.area() == "palace_office" and world.location_title() == "PAJSER · THE PALACE · THE OFFICE", "through the green door into the office")
	_check(world.tiled_loader.is_walkable_position(world.player.global_position), "the player stands on open floor in the office")
	_check(world.has_flag("office_seen") and _scene_texts().contains("counting room"), "the first look at the office")
	ui.cancel_scene()
	_check(world.ledger_sprite != null and world.ledger_sprite.visible and world.area(world.ledger_sprite.position) == "palace_office", "the ledger lies on the desk")
	await _capture("office")
	for id: String in ["office_shelves", "office_cabinet", "office_globe"]:
		world._on_spot(id)
		_check(not _scene_texts().is_empty(), "%s has a look" % id)
		ui.cancel_scene()
	world._on_spot("office_desk")
	await _frames(1)
	var first: Dictionary = ui._scene_lines[0] if not ui._scene_lines.is_empty() else {}
	_check(String(first.get("picture", "")) == AmbarWorld.LEDGER_PAGES and ui.scene_picture.visible, "the ledger pages show over the scene")
	var texts := _scene_texts()
	_check(not texts.contains("KY") and not texts.contains("Kinder") and texts.contains("Phoenix"), "Opto and Donat talk about Phoenix, not about what KY means")
	ui._end_scene(Callable())
	await _frames(1)
	_check(GameState.inventory.get("julius_ledger", 0) == 1 and world.has_flag("ledger_taken"), "the ledger goes into the pack")
	_check(not world.ledger_sprite.visible, "and is gone from the desk")
	world._on_spot("office_desk")
	_check(_scene_texts().contains("where the ledger lay"), "the desk is empty afterwards")
	ui.cancel_scene()
	world._on_spot("office_door")
	await _frames(2)
	_check(world.area() == "palace_gallery", "back into the gallery")
	ui.cancel_scene()

func _check_read_button() -> void:
	ui.open_inventory()
	await _frames(1)
	var pack := ui.inventory_panel
	pack._select("julius_ledger")
	var read: Button = null
	for child in pack._detail.get_children():
		if child is Button and child.text == "Read":
			read = child
	_check(read != null, "the ledger has a Read button in the pack")
	if read == null:
		return
	read.pressed.emit()
	_check(ui.scene_panel.visible and ui.scene_picture.visible and ui._scene_lines.size() == 1 and String(ui._scene_lines[0].get("picture", "")) == AmbarWorld.LEDGER_PAGES, "Read shows the ledger pages again")
	var picture_bottom := ui.scene_picture.position.y + ui.scene_picture.size.y * ui.scene_picture.scale.y
	_check(picture_bottom <= ui.scene_panel.position.y + 1.0, "the pages fit above the scene panel")
	await _capture("ledger_read")
	ui.cancel_scene()

func _reload(label: String) -> void:
	ui.cancel_scene()
	world.capture_player_position()
	_check(GameState.save_game(), "saving " + label)
	_check(game._load_saved_game(), "loading the save made " + label)
	world = game.world as AmbarWorld
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world != null, "on Ambar after loading the save made " + label)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

## Saves a screenshot to AMBAR_SCREENSHOT_DIR when set (needs a display).
func _capture(label: String) -> void:
	var directory := OS.get_environment("AMBAR_SCREENSHOT_DIR")
	if directory.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(label + ".png"))

func _scene_texts() -> String:
	var all := []
	for line: Dictionary in ui._scene_lines:
		all.append(String(line["text"]))
	return "\n".join(all)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + message)

func _finish() -> void:
	print("Ambar clues smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
