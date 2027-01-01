class_name GameUI
extends CanvasLayer

const NpcEncyclopedia = preload("res://scripts/data/npc_encyclopedia.gd")
const PlanetMap = preload("res://scripts/ui/planet_map.gd")
const InventoryViewScript = preload("res://scripts/ui/inventory_view.gd")
const TouchControls = preload("res://scripts/ui/touch_controls.gd")

signal travel_requested(destination: String)
signal station_area_requested(area: String)
signal station_action_requested(action: String)
## Actions for the current world's own systems, such as the Artichoke trench raid.
signal world_action_requested(action: String)

const INK := Color("1c1730")
const PANEL := Color(0.07, 0.065, 0.12, 0.94)
const CREAM := Color("f7f1dd")
const GOLD := Color("f5c34c")
## Game speed while the order bar is open, so a battle moves slowly while the player types.
const TYPING_TIME_SCALE := 0.25
const CYAN := Color("5fd6d3")
const RED := Color("d94b4b")
const RECRUIT_PAGE_SIZE := 10
const NORTH_REGION_Y := 352.0
## The game draws at 640x360 and stretches to the window. The HUD keeps the size it
## has in a 1280x720 window (2x) when the window is larger, so fullscreen shows more
## map around the same boxes instead of bigger boxes.
const BASE_SIZE := Vector2(640, 360)
const UI_PIXEL_SCALE := 2.0

var health_bar: ProgressBar
## A thin cyan bar under the health bar: the glitch meter of the body the
## player controls. Shown only for a body that can glitch. It turns red and
## pulses while the meter refills slowly (Player.glitch_refill_slowed, after a
## hit from Gregorio's Brine Cutter), so the player sees why it fills slowly.
var glitch_bar: ProgressBar
## Opto's free shield material, from the cruiser escape on (OptoShapes).
var shield_bar: ProgressBar
var _glitch_fill_slowed := false
var status_label: Label
## What _refresh_status last showed for the controlled body, so _process
## redraws the status only when that body's health changes.
var _shown_body_health: Array = []
var location_label: Label
## Status, location and objective panels along the top; a story scene can hide them to show the whole room.
var _top_panels: Array[Control] = []
## Tab hides the top panels, the squad panel and the key list to clear the view;
## notices, the interaction prompt and story scenes still show. A story scene's
## own choice (set_top_panels_visible) is kept apart and applies again when Tab
## brings the HUD back.
var hud_hidden := false
var _story_shows_top := true
var _controls_label: Label
var _ground_keys_label: Label
var equipment_label: Label
var job_label: Label
var squad_label: Label
var squad_panel: PanelContainer
var notification_label: Label
var prompt_panel: PanelContainer
var prompt_label: Label
var modal_overlay: ColorRect
var modal_panel: PanelContainer
var modal_content: VBoxContainer
var inventory_panel: InventoryView
var planet_map: Control
## Text box for typed squad orders; Enter opens it when the world accepts them.
var order_bar: PanelContainer
var order_input: LineEdit
## Orders sent this session, oldest first; Up and Down step through them.
var order_history: Array[String] = []
var _history_index := 0
## Tab completion: the text before the word being completed, the matches and
## which one is shown. Any other key starts a new completion.
var _completion_base := ""
var _completions: PackedStringArray = []
var _completion_index := -1
var _notification_timer: Timer
## Scene lines shown one at a time at the bottom of the screen.
var scene_panel: PanelContainer
var scene_speaker_label: Label
var scene_text_label: Label
var scene_buttons: HFlowContainer
## A picture shown big above the scene panel while a line with a "picture" is up.
var scene_picture: TextureRect
var _scene_lines: Array = []
var _scene_index := -1
var _scene_finished := Callable()
var _scene_choices: Array = []
var _active_service_id := ""
var _active_service_name := ""
var _recruit_page := 0
var _squad_refresh_elapsed := 0.0
var _text_prompt_active := false
var _text_prompt_input: LineEdit
var _text_prompt_feedback: Label
var _text_prompt_submit := Callable()
var _text_prompt_hint := Callable()
var _text_prompt_was_paused := false
var _text_prompt_old_focus: WeakRef
var _text_prompt_token := 0

func _process(delta: float) -> void:
	_refresh_glitch_bar()
	var body_health := _controlled_health()
	if body_health != _shown_body_health:
		_refresh_status()
	if not GameState.squad_deployed:
		return
	_squad_refresh_elapsed += delta
	if _squad_refresh_elapsed >= 0.5:
		_squad_refresh_elapsed = 0.0
		_refresh_squad()

func _ready() -> void:
	layer = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game_ui")
	_build_hud()
	_build_modal()
	_connect_state()
	_refresh_all()
	get_viewport().size_changed.connect(_fit_to_window)
	_fit_to_window()

func _input(event: InputEvent) -> void:
	# A bar game (darts, table soccer) takes the keys while it is open, Escape included.
	for game in get_tree().get_nodes_in_group("bar_game"):
		if game is CanvasItem and (game as CanvasItem).is_visible_in_tree():
			return
	if _text_prompt_active:
		if event.is_action_pressed("pause"):
			close_modal()
			get_viewport().set_input_as_handled()
		elif event is InputEventAction or event.is_action_pressed("quick_save") or event.is_action_pressed("quick_load") or event.is_action_pressed("debug_gold"):
			get_viewport().set_input_as_handled()
		# Printable keys and navigation belong to LineEdit, not the HUD shortcuts.
		return
	if scene_panel.visible:
		# E advances narration, then selects only an explicit no-action exit.
		# Space and Enter never select a contract or other consequential choice.
		if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("order_type"):
			if _scene_choices.is_empty() or _scene_index < _scene_lines.size() - 1:
				advance_scene()
			elif event.is_action_pressed("interact") and _scene_has_exit():
				_end_scene(Callable())
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("pause"):
			if _scene_index == _scene_lines.size() - 1 and _scene_has_exit():
				_end_scene(Callable())
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("inventory") or event.is_action_pressed("jobs") or event.is_action_pressed("encyclopedia") or event.is_action_pressed("planet_map"):
			get_viewport().set_input_as_handled()
		return
	if order_bar.visible:
		# Keys go to the text box; Escape closes it, Tab completes a word, Up and
		# Down step through earlier orders.
		if event is InputEventKey and event.pressed:
			if event.is_action_pressed("pause", true):
				close_order_bar()
			elif event.is_action_pressed("order_complete", true):
				complete_order_word()
			elif event.is_action_pressed("order_history_prev", true):
				step_order_history(-1)
			elif event.is_action_pressed("order_history_next", true):
				step_order_history(1)
			else:
				_completion_index = -1
				return
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("order_type") and not modal_overlay.visible and not get_tree().paused:
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("accepts_typed_orders") and world.accepts_typed_orders():
			open_order_bar()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("toggle_hud") and not modal_overlay.visible:
		toggle_hud()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		open_inventory()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jobs"):
		open_jobs()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("encyclopedia"):
		open_encyclopedia()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("planet_map"):
		open_planet_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and modal_overlay.visible:
		close_modal()
		get_viewport().set_input_as_handled()

func set_interaction_prompt(text: String) -> void:
	prompt_label.text = "[E] %s" % text if not text.is_empty() else ""
	prompt_panel.visible = not text.is_empty() and not scene_playing() and not modal_overlay.visible

func open_service(service_id: String, display_name: String) -> void:
	if service_id != _active_service_id:
		_recruit_page = 0
	_active_service_id = service_id
	_active_service_name = display_name
	_open_modal(display_name)
	if service_id.begins_with(PomidorWorld.COUNCIL_SERVICE_PREFIX):
		_build_council_member(service_id.trim_prefix(PomidorWorld.COUNCIL_SERVICE_PREFIX))
		_add_close_button()
		return
	if service_id.begins_with(SHIPYARD_PREFIX):
		_build_shipyard(service_id.trim_prefix(SHIPYARD_PREFIX))
		_add_close_button()
		return
	match service_id:
		"food", "north_food": _build_food_shop(service_id == "north_food")
		"skoljka_food": _build_skoljka_food_shop()
		"skoljka_apothecary": _build_skoljka_apothecary()
		"iskra_food": _build_iskra_food_shop()
		"iskra_forge": _build_gear_shop(service_id)
		"forge", "north_forge", "river_forge", "clothing", "north_clothing", "skoljka_clothing": _build_gear_shop(service_id)
		"work_office", "mercenary", "north_mercenary": _build_job_board(service_id)
		"river_market": _build_river_market()
		"travel": _build_travel_agency()
		"river_library": _build_river_library()
		"skoljka_library": _build_skoljka_library()
		"iskra_library": _build_iskra_library()
		"river_town_hall": _build_river_town_hall()
		"military_hq": _build_military_hq()
		"station_ship": _build_station_ship()
		"artichoke_ship": _build_artichoke_ship()
		"artichoke_officer": _build_artichoke_officer()
		"artichoke_arms": _build_artichoke_arms()
		"artichoke_mess": _build_artichoke_mess()
		"pomidor_library": _build_pomidor_library()
		"phoenix_library": _build_phoenix_library()
		"pomidor_market": _build_pomidor_market()
		"beer_hall": _build_beer_hall()
		"pomidor_ship": _build_pomidor_ship()
		"chvarak_ship": _build_chvarak_ship()
		"pomidor_forge", "pomidor_clothing", "bavarin_forge", "bavarin_clothing": _build_gear_shop(service_id)
		"bavarin_food": _build_bavarin_food_shop()
		"skamp_food": _build_skamp_food_shop()
		"skamp_tavern": _build_skamp_tavern()
		"smokva_arms": _build_smokva_arms()
		"skamp_clothing", "dijkhaven_clothing", "dijkhaven_forge", "elektrika_clothing", "elektrika_forge": _build_gear_shop(service_id)
		"dijkhaven_food": _build_dijkhaven_food_shop()
		"touch_inn", "touch_bakery": _build_touch_food_shop(service_id)
		"station_depot": _build_station_depot()
		"station_barracks": _build_station_barracks()
		"station_canteen": _build_station_canteen()
		"station_track", "station_spar", "station_squad_spar", "station_range", "station_cannon_start", "station_tnt_pile", "station_cannon", "station_trap_pad": _build_station_training(service_id)
		"player_bed", "player_chest", "recruit_bed", "recruit_chest", "barracks_exit": _build_barracks_fixture(service_id)
		_: _add_body("This service is not available yet.")
	_add_close_button()

func open_planet_map() -> void:
	if scene_panel.visible or order_bar.visible:
		return
	if modal_overlay.visible and _active_service_id == "planet_map":
		close_modal()
		return
	_active_service_id = "planet_map"
	_active_service_name = "Planet Map"
	modal_overlay.visible = true
	modal_panel.visible = false
	inventory_panel.visible = false
	# Dijkhaven's saves belong to Phoenix, but the map shows where the party really is.
	var here := get_tree().get_first_node_in_group("game_world")
	planet_map.show_map("dijkhaven" if here is DijkhavenWorld else ("touch" if here is TouchWorld else GameState.current_planet))

func open_encyclopedia() -> void:
	if modal_overlay.visible and _active_service_id.begins_with("encyclopedia"):
		close_modal()
		return
	_show_encyclopedia_categories()

func _show_encyclopedia_categories() -> void:
	_active_service_id = "encyclopedia_categories"
	_open_modal("People & Creatures")
	_add_body("Everyone listed here can be encountered in the playable game. Choose a group to browse its entries.")
	for category in NpcEncyclopedia.CATEGORIES:
		_add_action_button(category, func() -> void: _show_encyclopedia_list(category))
	_add_close_button()

func _show_encyclopedia_list(category: String) -> void:
	var subgroups := NpcEncyclopedia.subgroups(category)
	if subgroups.size() == 1:
		_show_encyclopedia_subgroup(category, subgroups[0])
		return
	_active_service_id = "encyclopedia_list"
	_open_modal(category)
	for subgroup in subgroups:
		_add_action_button(subgroup, func() -> void: _show_encyclopedia_subgroup(category, subgroup))
	_add_action_button("← All groups", _show_encyclopedia_categories)
	_add_close_button()

func _show_encyclopedia_subgroup(category: String, subgroup: String) -> void:
	_active_service_id = "encyclopedia_list"
	_open_modal("%s — %s" % [category, subgroup] if category != subgroup else category)
	for entry in NpcEncyclopedia.entries():
		if entry["category"] == category and entry["subgroup"] == subgroup:
			var selected: Dictionary = entry
			_add_action_button("%s  —  %s" % [entry["name"], entry["location"]], func() -> void: _show_encyclopedia_entry(selected))
	if NpcEncyclopedia.subgroups(category).size() > 1:
		_add_action_button("← %s" % category, func() -> void: _show_encyclopedia_list(category))
	_add_action_button("← All groups", _show_encyclopedia_categories)
	_add_close_button()

func _show_encyclopedia_entry(entry: Dictionary) -> void:
	_active_service_id = "encyclopedia_entry"
	_open_modal(String(entry["name"]))
	var texture := load(String(entry["image"])) as Texture2D
	if texture != null:
		var picture := TextureRect.new()
		picture.name = "EntryImage"
		picture.texture = texture
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(380, 80)
		modal_content.add_child(picture)
	_add_body("Found in: %s" % entry["location"])
	_add_body(String(entry["intro"]))
	_add_heading("At a glance")
	_add_body(NpcEncyclopedia.stats(entry))
	var category: String = entry["category"]
	var subgroup: String = entry["subgroup"]
	_add_action_button("← %s" % subgroup, func() -> void: _show_encyclopedia_subgroup(category, subgroup))
	_add_close_button()

func open_inventory() -> void:
	if modal_overlay.visible and _active_service_id == "inventory":
		close_modal()
		return
	_end_text_prompt()
	_active_service_id = "inventory"
	_active_service_name = "Inventory & Equipment"
	planet_map.visible = false
	modal_panel.visible = false
	modal_overlay.visible = true
	inventory_panel.open()

func open_jobs() -> void:
	if modal_overlay.visible and _active_service_id == "jobs_detail":
		close_modal()
		return
	_active_service_id = "jobs_detail"
	_active_service_name = "Current Jobs"
	_open_modal(_active_service_name)
	if GameState.current_planet == "station":
		_add_heading("Military training")
		_add_body(_station_stage_title())
		_add_body("Where: %s" % _station_stage_hint())
		_add_body("Civilian jobs remain saved and can be continued after returning to Brudet.")
	if GameState.active_jobs.is_empty():
		if GameState.current_planet == "artichoke":
			_add_body("No front orders yet. Civilian jobs remain saved for your return to Brudet.")
		elif GameState.current_planet != "station":
			_add_body("You have no active jobs. Visit the market or Town Hall." if GameState.current_planet == "brudet" else "You have no active jobs. Visit the WORK office or mercenary center.")
	else:
		var job_ids := GameState.active_jobs.keys()
		job_ids.sort()
		for job_id: String in job_ids:
			var definition := GameData.job(job_id)
			var tracked := job_id == GameState.tracked_job_id
			_add_heading("%s%s" % [definition.get("name", job_id), " [tracked]" if tracked else ""])
			_add_body(String(definition.get("description", "")))
			var hint := String(definition.get("location_hint", ""))
			if not hint.is_empty():
				_add_body("Where: %s" % hint)
			_add_body("Progress: %d / %d%s   Reward: %d gold\nReturn to: %s" % [int(GameState.active_jobs[job_id]), int(definition.get("target", 1)), " — ready" if GameState.active_job_ready(job_id) else "", int(definition.get("reward", 0)), String(definition.get("issuer", "work_office")).replace("_", " ").capitalize()])
			if not tracked:
				_add_action_button("Track %s" % definition.get("name", job_id), func() -> void: GameState.track_job(job_id); _refresh_jobs_panel())
			if job_id == GameState.team_job_id:
				var issuer := "northern mercenary center" if job_id == GameState.CAMP_JOB else ("first-village mercenary center" if job_id == GameState.ROAD_JOB else "Brudet Town Hall")
				_add_body("The squad mission cannot be abandoned after deployment." if GameState.squad_deployed else "Recruit two villagers at the %s before deploying." % issuer)
				if GameState.squad_deployed:
					_add_team_roster(false)
			if job_id != GameState.team_job_id or not GameState.squad_deployed:
				_add_action_button("Abandon %s" % definition.get("name", job_id), func() -> void: GameState.abandon_job(job_id); _refresh_jobs_panel())
	_add_close_button()

func close_modal() -> void:
	_end_text_prompt()
	modal_overlay.visible = false
	planet_map.visible = false
	inventory_panel.visible = false
	modal_panel.visible = true
	_active_service_id = ""
	_active_service_name = ""

func text_prompt_open() -> bool:
	return _text_prompt_active

func open_text_prompt(title: String, body: String, submit: Callable, hint: Callable = Callable(), placeholder: String = "") -> void:
	_end_text_prompt()
	cancel_scene()
	if order_bar.visible:
		close_order_bar()
	var old_focus := get_viewport().gui_get_focus_owner()
	_open_modal(title)
	_active_service_id = "text_prompt"
	_text_prompt_active = true
	_text_prompt_token += 1
	_text_prompt_submit = submit
	_text_prompt_hint = hint
	_text_prompt_was_paused = get_tree().paused
	_text_prompt_old_focus = weakref(old_focus) if old_focus != null else null
	get_tree().paused = true
	_add_body(body)
	_text_prompt_input = LineEdit.new()
	_text_prompt_input.name = "NameAnswer"
	_text_prompt_input.placeholder_text = placeholder
	_text_prompt_input.max_length = 64
	_text_prompt_input.keep_editing_on_text_submit = true
	_text_prompt_input.custom_minimum_size = Vector2(380, 30)
	_text_prompt_input.add_theme_font_size_override("font_size", 14)
	_text_prompt_input.add_theme_color_override("font_color", CREAM)
	_text_prompt_input.text_submitted.connect(_submit_text_prompt)
	modal_content.add_child(_text_prompt_input)
	_text_prompt_feedback = _label("", 10, CREAM)
	_text_prompt_feedback.name = "AnswerFeedback"
	_text_prompt_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_prompt_feedback.custom_minimum_size = Vector2(380, 20)
	modal_content.add_child(_text_prompt_feedback)
	_add_action_button("Submit  [Enter]", func() -> void: _submit_text_prompt(_text_prompt_input.text))
	if hint.is_valid():
		_add_action_button("Ask Davor for a hint", _show_text_prompt_hint)
	_add_action_button("Keep thinking  [Esc]", close_modal)
	set_interaction_prompt("")
	_focus_text_prompt.call_deferred()

func _focus_text_prompt() -> void:
	if _text_prompt_active and is_instance_valid(_text_prompt_input):
		_text_prompt_input.grab_focus()

func _submit_text_prompt(answer: String) -> void:
	if not _text_prompt_active or not _text_prompt_submit.is_valid():
		return
	var token := _text_prompt_token
	var response: Variant = _text_prompt_submit.call(answer.left(64))
	if not _text_prompt_active or token != _text_prompt_token:
		return
	if response is Dictionary and response.get("accepted", false) == true:
		close_modal()
	else:
		_text_prompt_feedback.text = str(response.get("message", "Try another name, or ask for a hint.")) if response is Dictionary else "Try another name, or ask for a hint."
		_focus_text_prompt()

func _show_text_prompt_hint() -> void:
	if _text_prompt_active and _text_prompt_hint.is_valid():
		_text_prompt_feedback.text = str(_text_prompt_hint.call())
		_focus_text_prompt()

func _end_text_prompt() -> void:
	if not _text_prompt_active:
		return
	_text_prompt_active = false
	_text_prompt_token += 1
	get_tree().paused = _text_prompt_was_paused
	_text_prompt_submit = Callable()
	_text_prompt_hint = Callable()
	if is_instance_valid(_text_prompt_input):
		_text_prompt_input.release_focus()
	_text_prompt_input = null
	_text_prompt_feedback = null
	var old_focus := _text_prompt_old_focus
	_text_prompt_old_focus = null
	_restore_prompt_focus.call_deferred(old_focus)

func _restore_prompt_focus(reference: WeakRef) -> void:
	if _text_prompt_active or reference == null:
		return
	var previous: Control = reference.get_ref() as Control
	if is_instance_valid(previous) and not previous.is_queued_for_deletion() and previous.is_visible_in_tree():
		previous.grab_focus()

func _build_hud() -> void:
	var root := Control.new()
	root.name = "HUD"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var status_panel := _panel_at(Vector2(8, 7), Vector2(198, 62))
	root.add_child(status_panel)
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 1)
	status_panel.add_child(status_box)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(176, 10)
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", _style(Color("342536"), Color("11101b")))
	health_bar.add_theme_stylebox_override("fill", _style(RED, RED))
	status_box.add_child(health_bar)
	glitch_bar = ProgressBar.new()
	glitch_bar.name = "GlitchBar"
	glitch_bar.custom_minimum_size = Vector2(176, 3)
	glitch_bar.show_percentage = false
	glitch_bar.add_theme_stylebox_override("background", _bar_style(Color("1b2a33")))
	glitch_bar.add_theme_stylebox_override("fill", _bar_style(CYAN))
	glitch_bar.visible = false
	status_box.add_child(glitch_bar)
	shield_bar = ProgressBar.new()
	shield_bar.name = "ShieldBar"
	shield_bar.custom_minimum_size = Vector2(176, 3)
	shield_bar.show_percentage = false
	shield_bar.add_theme_stylebox_override("background", _bar_style(Color("33291b")))
	shield_bar.add_theme_stylebox_override("fill", _bar_style(GOLD))
	shield_bar.visible = false
	status_box.add_child(shield_bar)
	status_label = _label("", 10, CREAM)
	status_box.add_child(status_label)
	equipment_label = _label("", 8, GOLD)
	status_box.add_child(equipment_label)

	var title_panel := _panel_at(Vector2(246, 7), Vector2(148, 24), GOLD)
	root.add_child(title_panel)
	location_label = _label("", 11, CREAM)
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_panel.add_child(location_label)

	var job_panel := _panel_at(Vector2(404, 7), Vector2(228, 62))
	root.add_child(job_panel)
	_top_panels = [status_panel, title_panel, job_panel]
	job_label = _label("", 9, CREAM)
	job_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	job_panel.add_child(job_label)

	var notice_panel := _panel_at(Vector2(80, 75), Vector2(480, 52), CYAN)
	notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(notice_panel)
	var notice_box := VBoxContainer.new()
	notice_panel.add_child(notice_box)
	notification_label = _label("", 10, CREAM)
	notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notification_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notification_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notification_label.custom_minimum_size = Vector2(460, 36)
	notice_box.add_child(notification_label)
	notice_panel.visible = false
	notification_label.set_meta("panel", notice_panel)
	_notification_timer = Timer.new()
	_notification_timer.one_shot = true
	_notification_timer.timeout.connect(_hide_notice)
	add_child(_notification_timer)

	_build_scene_panel(root)

	prompt_panel = _panel_at(Vector2(177, 326), Vector2(286, 26), CREAM)
	root.add_child(prompt_panel)
	prompt_label = _label("", 10, CREAM)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_panel.add_child(prompt_label)
	prompt_panel.visible = false

	squad_panel = _panel_at(Vector2(8, 290), Vector2(624, 33), CYAN)
	squad_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if TouchControls.wanted():
		# Between the joystick and the touch buttons, growing upward as the text wraps.
		var band := TouchControls.free_band()
		squad_panel.position = Vector2(band.x, 290)
		squad_panel.size = Vector2(band.y - band.x, 33)
		squad_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(squad_panel)
	squad_label = _label("", 9, CREAM)
	squad_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	squad_panel.add_child(squad_label)
	squad_panel.visible = false

	order_bar = _panel_at(Vector2(100, 296), Vector2(440, 26), GOLD)
	order_bar.name = "OrderBar"
	order_bar.add_to_group("ui_modal")
	root.add_child(order_bar)
	var order_row := HBoxContainer.new()
	order_bar.add_child(order_row)
	order_row.add_child(_label("Order:", 10, GOLD))
	order_input = LineEdit.new()
	order_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_input.max_length = 300
	order_input.placeholder_text = "bowmen to the west ramp · Tab completes · ↑ last order · Esc closes"
	order_input.add_theme_font_size_override("font_size", 12)
	order_input.text_submitted.connect(_on_order_text_submitted)
	order_row.add_child(order_input)
	order_bar.visible = false

	var controls := _label("WASD move  E interact  SPACE attack/mine  V weapon  I pack  J jobs  N people  M planets  1/2/3 party  Q/R/T orders  TAB hide HUD  F5/F9 save/load", 6, Color(0.92, 0.88, 0.78, 0.92))
	_controls_label = controls
	# On a touch screen the keys are on the touch buttons and in their drawer.
	controls.visible = not TouchControls.wanted()
	controls.position = Vector2(8, 349)
	controls.size = Vector2(624, 10)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(controls)
	# The Glitching III keys get a line of their own in the bottom left corner,
	# clear of the prompt box; the help line is already as wide as the screen.
	_ground_keys_label = _label("", 6, Color(0.55, 0.72, 1.0, 0.95))
	_ground_keys_label.name = "GroundKeys"
	_ground_keys_label.position = Vector2(8, 336)
	_ground_keys_label.size = Vector2(160, 10)
	_ground_keys_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ground_keys_label.visible = false
	root.add_child(_ground_keys_label)

func _build_modal() -> void:
	modal_overlay = ColorRect.new()
	modal_overlay.name = "ModalOverlay"
	modal_overlay.position = Vector2.ZERO
	modal_overlay.size = Vector2(640, 360)
	modal_overlay.color = Color(0.02, 0.015, 0.04, 0.64)
	modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	modal_overlay.add_to_group("ui_modal")
	add_child(modal_overlay)
	modal_panel = _panel_at(Vector2(105, 35), Vector2(430, 292), GOLD)
	modal_overlay.add_child(modal_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	modal_panel.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	modal_content = VBoxContainer.new()
	modal_content.custom_minimum_size = Vector2(390, 0)
	modal_content.add_theme_constant_override("separation", 4)
	scroll.add_child(modal_content)
	inventory_panel = InventoryViewScript.new()
	inventory_panel.setup(self)
	modal_overlay.add_child(inventory_panel)
	planet_map = PlanetMap.new()
	planet_map.name = "PlanetMap"
	planet_map.position = Vector2(10, 10)
	planet_map.size = PlanetMap.VIEW_SIZE
	planet_map.close_requested.connect(close_modal)
	modal_overlay.add_child(planet_map)
	planet_map.visible = false
	modal_overlay.visible = false

func _connect_state() -> void:
	GameState.health_changed.connect(func(_current: int, _maximum: int) -> void: _refresh_status())
	GameState.gold_changed.connect(func(_amount: int) -> void: _refresh_status())
	GameState.inventory_changed.connect(_refresh_status)
	GameState.equipment_changed.connect(_refresh_status)
	GameState.job_changed.connect(_refresh_job)
	GameState.military_changed.connect(_refresh_job)
	GameState.squad_changed.connect(_refresh_squad)
	GameState.notification_requested.connect(_show_notification)

func _refresh_all() -> void:
	refresh_location()
	_refresh_status()
	_refresh_job()
	_refresh_squad()

func set_top_panels_visible(shown: bool) -> void:
	_story_shows_top = shown
	_apply_hud_visibility()

func top_panels_visible() -> bool:
	return _top_panels.is_empty() or _story_shows_top

func toggle_hud() -> void:
	hud_hidden = not hud_hidden
	_apply_hud_visibility()
	if hud_hidden:
		GameState.notify("HUD hidden. Tab shows it again.")

func _apply_hud_visibility() -> void:
	for panel in _top_panels:
		panel.visible = _story_shows_top and not hud_hidden
	if _controls_label != null:
		_controls_label.visible = not hud_hidden and not TouchControls.wanted()
	squad_panel.visible = GameState.squad_deployed and not hud_hidden

func refresh_location() -> void:
	var titled_world := get_tree().get_first_node_in_group("game_world")
	if titled_world != null and titled_world.has_method("location_title"):
		location_label.text = titled_world.location_title()
		_refresh_job()
		# The gear line and the key hints can change with the place (gear_line, only_walk_and_talk).
		_refresh_status()
		return
	match GameState.current_planet:
		"brudet": location_label.text = "BRUDET RIVER CITY"
		"station": location_label.text = "MILITARY BARRACKS" if GameState.current_area == "barracks" else "TRAINING STATION"
		"artichoke": location_label.text = "ARTICHOKE FRONT"
		"pomidor": location_label.text = "COUNCIL CHAMBER" if _in_council_chamber() else "POMIDOR"
		_: location_label.text = "PAPRIKA VILLAGE"
	_refresh_job()

func _in_council_chamber() -> bool:
	var world := get_tree().get_first_node_in_group("game_world")
	return world is PomidorWorld and world.in_council_chamber()

## The body the player controls, if it has a glitch meter: the MC once he has
## learned Glitching, or another body with a meter of its own, such as Donat.
func _glitch_body() -> Node:
	var world := get_tree().get_first_node_in_group("game_world")
	if world == null or not world.has_method("controlled_actor"):
		return null
	var body: Node = world.controlled_actor()
	if not is_instance_valid(body) or not body.has_method("glitch_meter_max") or body.get("glitch_meter") == null:
		return null
	if body is Player and GameState.glitch_level() <= 0:
		return null
	return body

func _refresh_glitch_bar() -> void:
	if glitch_bar == null:
		return
	if shield_bar != null:
		var world := get_tree().get_first_node_in_group("game_world")
		var active: Node = world.controlled_actor() if world != null and world.has_method("controlled_actor") else null
		var shapes: Variant = active.get("shapes") if is_instance_valid(active) and active is OptoFighter else null
		shield_bar.visible = shapes != null and (shapes.armour_known() or shapes.knows("hammer"))
		if shield_bar.visible:
			shield_bar.max_value = shapes.SUPPLY
			shield_bar.value = shapes.available
	var body := _glitch_body()
	_refresh_controls(body)
	glitch_bar.visible = body != null
	if body != null:
		glitch_bar.max_value = float(body.glitch_meter_max())
		glitch_bar.value = float(body.get("glitch_meter"))
	var slowed := body != null and body.has_method("glitch_refill_slowed") and bool(body.glitch_refill_slowed())
	if slowed != _glitch_fill_slowed:
		_glitch_fill_slowed = slowed
		glitch_bar.add_theme_stylebox_override("fill", _bar_style(RED if slowed else CYAN))
		if not slowed:
			glitch_bar.modulate = Color.WHITE
	if slowed:
		glitch_bar.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 1.3, 1.3), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))

## The line above the help line: while the player is in the MC's body, the
## Glitching III keys he knows, since no other help names them.
func _refresh_controls(body: Node) -> void:
	if _ground_keys_label == null:
		return
	var ground := []
	var world := get_tree().get_first_node_in_group("game_world")
	var cuffed := world != null and world.has_method("only_walk_and_talk") and bool(world.call("only_walk_and_talk"))
	if body is Player and not cuffed:
		for pair: Array in [["ground_trap", "hold F ground trap"], ["ground_wave", "Y ground wave (hold to steer)"], ["ground_wall", "B ground wall"]]:
			if GameState.knows_glitch_move(String(pair[0])):
				ground.append(pair[1])
	if body is DonatFighter and not cuffed and GameState.knows_davor_cut():
		ground.append("K Davor's Cut")
	_ground_keys_label.text = "  ".join(ground)
	_ground_keys_label.visible = not ground.is_empty() and not hud_hidden and not TouchControls.wanted()

## The name and health of the companion or squad member the player controls,
## as [name, health, max_health, down], or [] while the player is in their own
## body. The HUD health bar follows the controlled body, because that is the
## one the enemies are hitting.
func _controlled_health() -> Array:
	var world := get_tree().get_first_node_in_group("game_world") if is_inside_tree() else null
	if world == null or not world.has_method("controlled_actor"):
		return []
	var body: Node = world.controlled_actor()
	if body == null or body == world.get("player"):
		return []
	if body is RaidSoldier:
		var soldier := body as RaidSoldier
		return [soldier.soldier_name, soldier.health, soldier.max_health, soldier.down]
	if body is Villager:
		var villager := body as Villager
		var member: Dictionary = GameState.squad_members.get(villager.villager_id, {})
		return [villager.villager_name, int(member.get("health", 0)), int(member.get("max_health", 24)), false]
	return []

func _refresh_status() -> void:
	var body := _controlled_health()
	_shown_body_health = body
	var potion := " +%d potion" % GameState.potion_health if GameState.potion_health > 0 else ""
	if body.is_empty():
		health_bar.max_value = GameState.max_health
		health_bar.value = GameState.health
		status_label.text = "YOU HP %d/%d%s    GOLD %d" % [GameState.health, GameState.max_health, potion, GameState.gold]
	else:
		health_bar.max_value = maxi(1, int(body[2]))
		health_bar.value = 0 if bool(body[3]) else int(body[1])
		var body_hp := "DOWN" if bool(body[3]) else "HP %d/%d" % [int(body[1]), int(body[2])]
		status_label.text = "%s %s    GOLD %d" % [String(body[0]).to_upper(), body_hp, GameState.gold]
		# The gear line belongs to the player's own body, which is not the one
		# fighting, so it gives that body's health instead. A world where the
		# player's own body is not on the planet at all gives its own line.
		var world := get_tree().get_first_node_in_group("game_world")
		if world != null and world.has_method("own_body_line"):
			equipment_label.text = String(world.own_body_line())
		else:
			equipment_label.text = "YOUR OWN BODY: HP %d/%d%s" % [GameState.health, GameState.max_health, potion]
		return
	# A world can replace the gear line, as when the weapons have been taken.
	var world_now := get_tree().get_first_node_in_group("game_world")
	if world_now != null and world_now.has_method("gear_line") and not String(world_now.call("gear_line")).is_empty():
		equipment_label.text = String(world_now.call("gear_line"))
		return
	var weapon_id := String(GameState.equipment.get("weapon", ""))
	var weapon: String = GameData.item(weapon_id).get("name", "Unarmed") if not weapon_id.is_empty() else "Unarmed"
	var armor_id := String(GameState.equipment.get("armor", ""))
	var armor: String = GameData.item(armor_id).get("name", "No armor") if not armor_id.is_empty() else "No armor"
	equipment_label.text = "YOUR GEAR: %s | %s" % [weapon, armor]
	if bool(GameData.item(weapon_id).get("ranged", false)):
		var arrows := GameState.selected_arrows
		equipment_label.text += " | %s" % ("Basic ∞" if arrows == GameState.BASIC_ARROW else "%s ×%d" % [{"bronze_arrow": "Bronze", "iron_arrow": "Iron", "fire_arrow": "Fire"}.get(arrows, "?"), int(GameState.inventory.get(arrows, 0))])

func _refresh_job() -> void:
	_refresh_squad()
	if GameState.current_planet == "station":
		job_label.text = "TRAINING — J TO VIEW\n%s\n%s" % [_station_stage_title(), _station_stage_hint()]
		return
	if GameState.current_planet == "artichoke":
		var world := get_tree().get_first_node_in_group("game_world")
		job_label.text = world.front_status_text() if world != null and world.has_method("front_status_text") else "ARTICHOKE FRONT\nCauliflower Base holds the high ground\nThe flagship returns to the station"
		return
	var story_world := get_tree().get_first_node_in_group("game_world")
	if story_world != null and story_world.has_method("story_status_text"):
		job_label.text = story_world.story_status_text()
		_shrink_job_panel.call_deferred()
		return
	if GameState.active_jobs.is_empty():
		job_label.text = "JOBS\nNo active jobs — visit Town Hall or market" if GameState.current_planet == "brudet" else "JOBS\nNo active jobs — visit WORK"
		return
	var job_id := GameState.tracked_job_id
	var definition := GameData.job(job_id)
	var ready := " — CLAIM" if GameState.active_job_ready(job_id) else ""
	job_label.text = "JOBS (%d) — J TO VIEW\n%s\n%d / %d%s" % [GameState.active_jobs.size(), definition.get("name", job_id), int(GameState.active_jobs[job_id]), int(definition.get("target", 1)), ready]

## A long text makes the panel grow; a shorter one after it takes the room back.
func _shrink_job_panel() -> void:
	(job_label.get_parent() as Control).size = Vector2(228, 62)

func _refresh_squad() -> void:
	squad_panel.visible = GameState.squad_deployed and not hud_hidden
	if not GameState.squad_deployed:
		return
	var active_name := _member_name(GameState.controlled_member_id)
	var summaries: Array[String] = []
	if GameState.controlled_member_id != "player":
		summaries.append("[1] You %d/%d %s" % [GameState.health, GameState.max_health, GameState.player_order])
	for index in GameState.squad_recruits.size():
		var villager_id: String = GameState.squad_recruits[index]
		var member: Dictionary = GameState.squad_members.get(villager_id, {})
		var health := "%d/%d" % [int(member.get("health", 0)), int(member.get("max_health", 24))]
		var order := "direct control" if villager_id == GameState.controlled_member_id else String(member.get("order", "follow"))
		if GameState.recruit_recovering(villager_id):
			order = "recovering %ds" % ceili(float(member["recover_until"]) - GameState.play_seconds)
		summaries.append("[%d] %s %s %s" % [index + 2, _member_name(villager_id), health, order])
	# A phone has the orders button instead of the keys.
	var keys := "" if TouchControls.wanted() else "  |  Q Follow  R Hold  T Attack"
	squad_label.text = "SQUAD  Active: %s (direct control)%s\n%s" % [active_name, keys, "    |    ".join(summaries)]

func _show_notification(message: String) -> void:
	var panel := notification_label.get_meta("panel") as Control
	notification_label.text = message
	panel.visible = true
	panel.reset_size()
	_notification_timer.start(3.6)

func _hide_notice() -> void:
	(notification_label.get_meta("panel") as Control).visible = false

func _build_scene_panel(root: Control) -> void:
	scene_panel = _panel_at(Vector2(56, 252), Vector2(528, 96), GOLD)
	scene_panel.name = "ScenePanel"
	scene_panel.add_to_group("ui_modal")
	scene_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(scene_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	scene_panel.add_child(box)
	scene_speaker_label = _label("", 10, GOLD)
	box.add_child(scene_speaker_label)
	scene_text_label = _label("", 10, CREAM)
	scene_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_text_label.custom_minimum_size = Vector2(508, 40)
	box.add_child(scene_text_label)
	scene_buttons = HFlowContainer.new()
	scene_buttons.alignment = FlowContainer.ALIGNMENT_END
	scene_buttons.add_theme_constant_override("h_separation", 6)
	scene_buttons.add_theme_constant_override("v_separation", 4)
	scene_panel.resized.connect(_position_scene_panel)
	box.add_child(scene_buttons)
	scene_panel.visible = false
	scene_picture = TextureRect.new()
	scene_picture.name = "ScenePicture"
	scene_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scene_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_picture.visible = false
	root.add_child(scene_picture)

## Shows the picture of a scene line at the largest whole-number scale that
## fits above the scene panel, centred; hides it when the line has none. A
## picture larger than that space is scaled down to fit, smoothly.
func _show_scene_picture(path: String) -> void:
	var texture := load(path) as Texture2D if not path.is_empty() else null
	scene_picture.visible = texture != null
	if texture == null:
		return
	# The same screen size the scene panel is placed in; the panel sits at the bottom.
	var screen := BASE_SIZE / scale.x
	var room := Vector2(screen.x - 32.0, screen.y - 12.0 - 96.0 - 16.0)
	var fit := minf(room.x / texture.get_width(), room.y / texture.get_height())
	var times := floorf(fit) if fit >= 1.0 else fit
	scene_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if fit >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	scene_picture.texture = texture
	scene_picture.size = texture.get_size()
	scene_picture.scale = Vector2(times, times)
	scene_picture.position = Vector2((screen.x - texture.get_width() * times) / 2.0, 8.0 + (room.y - texture.get_height() * times) / 2.0)

## Shows `lines` one at a time. Each line is {speaker, text} with an optional
## `focus` node, which gets a small gold marker over its head while it speaks,
## and an optional `picture` (a texture path) shown big above the panel.
## `choices` are {label, action} buttons on the last line; picking one ends the
## scene and calls its action. `finished` runs when the scene ends either way.
func play_scene(lines: Array, finished: Callable = Callable(), choices: Array = []) -> void:
	if lines.is_empty():
		if finished.is_valid():
			finished.call()
		return
	close_modal()
	if order_bar.visible:
		close_order_bar()
	_scene_lines = lines
	_scene_finished = finished
	_scene_choices = choices
	_scene_index = -1
	_hide_notice()
	scene_panel.visible = true
	set_interaction_prompt("")
	advance_scene()

func scene_playing() -> bool:
	return scene_panel.visible

## Lines left after the current one; 0 on the last line.
func scene_lines_left() -> int:
	return maxi(0, _scene_lines.size() - 1 - _scene_index) if scene_panel.visible else 0

func advance_scene() -> void:
	if not scene_panel.visible:
		return
	_scene_index += 1
	if _scene_index >= _scene_lines.size():
		_end_scene(Callable())
		return
	var line: Dictionary = _scene_lines[_scene_index]
	scene_speaker_label.text = String(line.get("speaker", ""))
	scene_speaker_label.visible = not scene_speaker_label.text.is_empty()
	scene_text_label.text = String(line.get("text", ""))
	_mark_speaker(line.get("focus", null))
	_show_scene_picture(String(line.get("picture", "")))
	# A line may change the world as it shows (a statue gone from its plinth, say).
	var on_show: Callable = line.get("on_show", Callable())
	if on_show.is_valid():
		on_show.call()
	for child in scene_buttons.get_children():
		scene_buttons.remove_child(child)
		child.queue_free()
	var last := _scene_index == _scene_lines.size() - 1
	if last and not _scene_choices.is_empty():
		for choice: Dictionary in _scene_choices:
			var action: Callable = choice.get("action", Callable())
			var caption := String(choice["label"])
			if not action.is_valid():
				caption += "  [E / Esc]"
			scene_buttons.add_child(_scene_button(caption, func() -> void: _end_scene(action)))
	else:
		scene_buttons.add_child(_scene_button("Continue  [E]" if not last else "Close  [E]", advance_scene))
	_resize_scene_panel.call_deferred()

func _scene_has_exit() -> bool:
	for choice: Dictionary in _scene_choices:
		var action: Callable = choice.get("action", Callable())
		if not action.is_valid():
			return true
	return false

func _resize_scene_panel() -> void:
	# Container minimum sizes include wrapped text and every row of choices.
	scene_panel.size = Vector2(528, 96)
	_position_scene_panel()

func _position_scene_panel() -> void:
	var screen := BASE_SIZE / scale.x
	scene_panel.position = Vector2((screen.x - scene_panel.size.x) * 0.5, screen.y - 12.0 - scene_panel.size.y)

## Ends a scene without running its actions, for when the world it belongs to
## is replaced by a load or a journey.
func cancel_scene() -> void:
	if not scene_panel.visible:
		return
	scene_panel.visible = false
	scene_picture.visible = false
	_mark_speaker(null)
	_scene_lines = []
	_scene_choices = []
	_scene_index = -1
	_scene_finished = Callable()

func _end_scene(action: Callable) -> void:
	scene_panel.visible = false
	scene_picture.visible = false
	_mark_speaker(null)
	var finished := _scene_finished
	_scene_lines = []
	_scene_choices = []
	_scene_index = -1
	_scene_finished = Callable()
	if action.is_valid():
		action.call()
	if finished.is_valid():
		finished.call()

func _scene_button(text_value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 20)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_stylebox_override("normal", _style(Color("29253b"), Color("57506d")))
	button.add_theme_stylebox_override("hover", _style(GOLD, GOLD))
	button.add_theme_stylebox_override("pressed", _style(CYAN, CYAN))
	button.pressed.connect(action)
	return button

func _mark_speaker(node: Variant) -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	if world != null and world.has_method("mark_speaker"):
		world.mark_speaker(node if is_instance_valid(node) and node is Node2D else null)

func _open_modal(title: String) -> void:
	_end_text_prompt()
	planet_map.visible = false
	inventory_panel.visible = false
	modal_panel.visible = true
	for child in modal_content.get_children():
		child.queue_free()
	modal_overlay.visible = true
	_add_heading(title)

## The lockers on the Lasta's lower deck, opened from the ship on Otpornik or Smokva.
## Each stack can be moved one at a time or all at once; the list is rebuilt after
## every move.
func open_lasta_storage() -> void:
	_active_service_id = "lasta_storage"
	_open_modal("The Lasta — lockers")
	_add_body("Store spare belongings here. Keys, equipped gear and anything your squad carries stay with you. The lockers are saved with the game.")
	_add_heading("In your pack")
	var any := false
	for item_id: String in GameState.inventory:
		var count := GameState.free_item_count(item_id)
		if count <= 0 or not GameState.can_store_on_lasta(item_id):
			continue
		any = true
		var item_name: String = GameData.item(item_id)["name"]
		_add_action_button("Store %s × %d" % [item_name, count], func() -> void: GameState.store_on_lasta(item_id, count); open_lasta_storage())
		if count > 1:
			_add_action_button("Store 1 %s" % item_name, func() -> void: GameState.store_on_lasta(item_id, 1); open_lasta_storage())
	if not any:
		_add_body("Nothing to store.")
	_add_heading("In the lockers")
	if GameState.lasta_storage.is_empty():
		_add_body("Empty")
	for item_id: String in GameState.lasta_storage:
		var count := int(GameState.lasta_storage[item_id])
		var item_name: String = GameData.item(item_id)["name"]
		_add_action_button("Take %s × %d" % [item_name, count], func() -> void: GameState.take_from_lasta(item_id, count); open_lasta_storage())
		if count > 1:
			_add_action_button("Take 1 %s" % item_name, func() -> void: GameState.take_from_lasta(item_id, 1); open_lasta_storage())
	_add_close_button()

func _build_food_shop(northern: bool = false) -> void:
	_add_body("Fresh food and produce trading. Food restores health.")
	_add_heading("Buy")
	for item_id in (["rye_bread", "berry_pie", "smoked_fish"] if northern else ["bread", "stew"]):
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold" % [definition["name"], definition["buy"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell produce")
	for item_id in ["potato", "carrot", "tomato", "grape", "rabbit_meat"]:
		_add_food_sell_buttons(item_id)

func _build_iskra_food_shop() -> void:
	_add_body("Bread from the food works, salad from the automated greenhouse towers, and hot meals for the dock crews. Food restores health.")
	_add_heading("Buy")
	for item_id in ["bread", "greenhouse_salad", "stew", "smoked_fish", "dock_dumplings", "copper_pot_roast"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold (restores %d)" % [definition["name"], definition["buy"], definition["heal"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell food")
	for item_id in ["bread", "greenhouse_salad", "stew", "smoked_fish", "dock_dumplings", "copper_pot_roast"]:
		_add_food_sell_buttons(item_id)

func _build_skoljka_apothecary() -> void:
	_add_body("\"The Secret to Long Life,\" reads the painted board, \"made by the scientists of Skoljka.\" The apothecary brews it in the research labs below the plaza from deep-water kelp and medicine the city keeps to itself.")
	_add_body("One Life Potion gives %d extra health on top of your own. Wounds use it up first and food cannot restore it. Its strength is lost if you are defeated, but unopened bottles keep. One dose works at a time." % GameData.LIFE_POTION_HEALTH)
	_add_heading("Buy")
	var definition := GameData.item("life_potion")
	_add_action_button("%s — %d gold" % [definition["name"], definition["buy"]], func() -> void: GameState.buy_item("life_potion"); _reopen_service())
	_add_heading("Sell")
	_add_food_sell_buttons("life_potion")

func _build_bavarin_food_shop() -> void:
	_add_body("Bread and stew for the village, citrus from the oasis, and dates that nobody buys because everyone has their own. Food restores health.")
	_add_heading("Buy")
	for item_id in ["bread", "stew", "smoked_fish", "citrus"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold (restores %d)" % [definition["name"], definition["buy"], definition["heal"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell food")
	for item_id in ["bread", "stew", "smoked_fish", "citrus"]:
		_add_food_sell_buttons(item_id)

func _build_skamp_food_shop() -> void:
	_add_body("Mare sells the morning's catch at the end of the fish market and grills langoustines on vine cuttings for anyone who can't wait. The figs are her mother's, dried on the roof. Food restores health.")
	_add_heading("Buy")
	for item_id in ["grilled_langoustines", "smoked_fish", "fish_stew", "olive_bread", "dried_figs"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold (restores %d)" % [definition["name"], definition["buy"], definition["heal"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell food and catches")
	for item_id: String in ["river_fish", "sardines", "sea_bream", "octopus", "grilled_langoustines", "smoked_fish", "fish_stew", "olive_bread", "dried_figs"]:
		_add_food_sell_buttons(item_id)

func _build_skamp_tavern() -> void:
	_add_body("Tonka cooks what the boats bring in: rice black with cuttlefish ink, gregada of fish and potatoes, and fritule, small fried doughnuts, for whoever still has room. She buys fresh fish too. Food restores health.")
	_add_heading("Order")
	for item_id: String in ["black_risotto", "gregada", "fritule"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold (restores %d)" % [definition["name"], definition["buy"], definition["heal"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell fresh fish")
	for item_id: String in ["sardines", "sea_bream", "octopus", "river_fish"]:
		_add_food_sell_buttons(item_id)

func _build_dijkhaven_food_shop() -> void:
	_add_body("The covered market smells of cheese, brine and hot syrup. Everything is weighed twice, and the scales are the Republic's. Food restores health.")
	var goods := ["dijkhaven_cheese", "pickled_herring", "syrup_waffle", "pea_soup", "rye_bread"]
	_add_heading("Buy")
	for item_id: String in goods:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold (restores %d)" % [definition["name"], definition["buy"], definition["heal"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell food and catches")
	for item_id: String in ["river_fish"] + goods:
		_add_food_sell_buttons(item_id)

func _build_touch_food_shop(service_id: String) -> void:
	var goods := ["stew", "pea_soup", "berry_pie"]
	if service_id == "touch_bakery":
		goods = ["bread", "rye_bread", "berry_pie"]
		_add_body("The oven is the only thing in town the locusts won't go near. The baker charges what he charged last week, siege or no siege. Food restores health.")
	else:
		_add_body("The Last Sheaf serves whatever was in the cellar when the locusts came. The innkeeper says there is enough for nine days, and that it was ten yesterday. Food restores health.")
	_add_heading("Buy")
	for item_id: String in goods:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold (restores %d)" % [definition["name"], definition["buy"], definition["heal"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell food")
	for item_id: String in goods:
		_add_food_sell_buttons(item_id)

func _build_skoljka_food_shop() -> void:
	_add_body("Tala serves hot kelp broth and shellfish stew at the plaza. Food restores health. The company ordered meals for a night repair shift before anyone reported a leak.")
	_add_heading("Buy")
	for item_id in ["kelp_broth", "shellfish_stew", "smoked_fish"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold" % [definition["name"], definition["buy"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell food and catches")
	for item_id in ["river_fish", "smoked_fish", "kelp_broth", "shellfish_stew"]:
		_add_food_sell_buttons(item_id)

func _add_food_sell_buttons(item_id: String) -> void:
	var definition := GameData.item(item_id)
	var available := maxi(0, int(GameState.inventory.get(item_id, 0)) - GameState.reserved_item_count(item_id))
	var price := int(definition.get("sell", 0))
	var single := _add_action_button("Sell 1 %s — %d gold (owned: %d)" % [definition["name"], price, available], func() -> void: GameState.sell_item(item_id); _reopen_service())
	single.disabled = available <= 0
	if available > 1:
		_add_action_button("Sell all %s x%d — %d gold" % [definition["name"], available, price * available], func() -> void: GameState.sell_all_items(item_id); _reopen_service())

func _build_gear_shop(service_id: String) -> void:
	var sections: Dictionary
	match service_id:
		"clothing":
			_add_body("Southern clothes and wooden armor for forest travel.")
			sections = {"Clothing": ["red_tunic", "blue_tunic", "green_tunic"], "Armor": ["wood_armor"]}
		"north_clothing":
			_add_body("Northern tailoring and bronze armor for forest travel.")
			sections = {"Clothing": ["purple_tunic"], "Armor": ["bronze_armor"]}
		"north_forge":
			_add_body("Bronze swords, spears, bows, and armor.")
			sections = {"Swords": ["bronze_sword"], "Spears": ["bronze_spear"], "Bows": ["bronze_bow"], "Armor": ["bronze_armor"]}
		"bavarin_clothing":
			_add_body("Light beige cloth for the desert: it keeps the sun off and hides the sand. Half the village wears it, and so do the soldiers on their days off.")
			sections = {"Clothing": ["beige_tunic"]}
		"bavarin_forge":
			_add_body("The village smith mends the base's gear and sells iron to anyone with gold. Tvrdium goes to Martin's own guards and is not for sale.")
			sections = {"Swords": ["iron_sword"], "Spears": ["iron_spear"], "Bows": ["iron_bow"], "Armor": ["iron_armor"]}
		"river_forge", "pomidor_forge":
			_add_body("Brudet's iron swords, spears, bows, and armor." if service_id == "river_forge" else "Pomidor's smiths work iron for the Council guard and anyone who can pay.")
			sections = {"Swords": ["iron_sword"], "Spears": ["iron_spear"], "Bows": ["iron_bow"], "Armor": ["iron_armor"]}
		"pomidor_clothing":
			_add_body("Pomidor's clothier dyes cloth orange, this season's color on Pomidor. Nobody else sells it.")
			sections = {"Clothing": ["orange_tunic", "red_tunic", "purple_tunic"]}
		"iskra_forge":
			_add_body("The navy has reserved this month's Tvrdium production. Iron weapons and armor are available to visitors.")
			sections = {"Swords": ["iron_sword"], "Spears": ["iron_spear"], "Bows": ["iron_bow"], "Armor": ["iron_armor"]}
		"skamp_clothing":
			_add_body("Nedo dyes his cloth with what Skamp has: rust from the roof tiles and the autumn leaves, and pine green from the trees on the headland. Fishermen wear them because they hide tar and fish scales.")
			sections = {"Clothing": ["russet_tunic", "pine_tunic"]}
		"dijkhaven_clothing":
			_add_body("The Republic's outfitter. Navy and gold for people who want to be left alone by the police, and tulip yellow for people from Dijkhaven, who don't care.")
			sections = {"Clothing": ["navy_gold_tunic", "tulip_tunic"]}
		"elektrika_clothing":
			_add_body("The tailor dyes the cloth with leaves and berries from the greenhouses.")
			sections = {"Clothing": ["green_tunic", "purple_tunic", "blue_tunic", "orange_tunic"]}
		"elektrika_forge":
			_add_body("The river drives the hammer. The smith finishes each blade by hand.")
			sections = {"Swords": ["iron_sword"], "Spears": ["iron_spear"], "Bows": ["iron_bow"], "Armor": ["iron_armor"]}
		"dijkhaven_forge":
			_add_body("The smith does the engine works' small iron all week and blades on Saturdays. Tvrdium needs a paper from the capital, and nobody here has seen one.")
			sections = {"Swords": ["iron_sword"], "Spears": ["iron_spear"], "Bows": ["iron_bow"], "Armor": ["iron_armor"]}
		"skoljka_clothing":
			_add_body("Lumi makes sea-glass and coral clothes for life below the waves. Workers need colors that look like home, not company overalls.")
			sections = {"Clothing": ["sea_glass_tunic", "coral_tunic"]}
		_:
			_add_body("Wooden swords, spears, bows, and armor.")
			sections = {"Swords": ["wood_sword"], "Spears": ["wood_spear"], "Bows": ["wood_bow"], "Armor": ["wood_armor"]}
	for section: String in sections:
		_add_heading(section)
		for item_id: String in sections[section]:
			var definition := GameData.item(item_id)
			var owned := int(GameState.inventory.get(item_id, 0))
			var equipped := GameState.equipment.values().has(item_id)
			var available := owned - GameState.reserved_item_count(item_id)
			var equip_text := "Equipped %s" % definition["name"] if equipped else "Equip %s (%d available)" % [definition["name"], available]
			var equip_button := _add_action_button(equip_text, func() -> void: GameState.equip_item(item_id); _reopen_service())
			equip_button.disabled = equipped or available <= 0
			_add_action_button("Buy another %s — %d gold" % [definition["name"], int(definition["buy"])], func() -> void: GameState.buy_item(item_id); _reopen_service())
	if service_id in ["north_forge", "river_forge", "pomidor_forge", "iskra_forge", "bavarin_forge", "dijkhaven_forge", "elektrika_forge"]:
		var arrow_id := "bronze_arrow" if service_id == "north_forge" else "iron_arrow"
		var arrows := GameData.item(arrow_id)
		_add_heading("Arrows")
		_add_action_button("Buy %d %s — %d gold" % [int(arrows["bundle_count"]), arrows["name"], int(arrows["bundle_price"])], func() -> void: GameState.buy_arrow_bundle(arrow_id); _reopen_service())
	if service_id in ["north_clothing", "pomidor_clothing", "skoljka_clothing"]:
		_add_heading("Cloth trading")
		var cloth_id := "purple_cloth" if service_id == "north_clothing" else ("orange_cloth" if service_id == "pomidor_clothing" else "sea_glass_cloth")
		var cloth := GameData.item(cloth_id)
		_add_action_button("Buy %s — %d gold" % [cloth["name"], cloth["buy"]], func() -> void: GameState.buy_item(cloth_id); _reopen_service())
		var owned := int(GameState.inventory.get(cloth_id, 0))
		var sell_button := _add_action_button("Sell %s x%d — %d gold" % [cloth["name"], owned, cloth["sell"]], func() -> void: GameState.sell_item(cloth_id); _reopen_service())
		sell_button.disabled = owned <= 0

## Fivecap's arms trade at Smokva: bronze and iron arrows in bundles of ten,
## and Fire Bolts, which nobody else sells.
func _build_smokva_arms() -> void:
	_add_body("Fivecap opens his coat. Arrows in the lining, sorted by cap colour. \"Project number five. Don't ask where they come from; they come from a forge.\"")
	_add_heading("Arrows")
	for arrow_id: String in ["bronze_arrow", "iron_arrow", "fire_arrow"]:
		if arrow_id == "fire_arrow":
			_add_body("He taps a bundle wrapped in red cloth. \"Fire Bolts. They burst where they hit. That shit is firin'.\"")
		var arrows := GameData.item(arrow_id)
		var owned := int(GameState.inventory.get(arrow_id, 0))
		var button := _add_action_button("Buy %d %s — %d gold (you have %d)" % [int(arrows["bundle_count"]), arrows["name"], int(arrows["bundle_price"]), owned], func() -> void: GameState.buy_arrow_bundle(arrow_id); _reopen_service())
		button.disabled = GameState.gold < int(arrows["bundle_price"])

const SHIPYARD_PREFIX := "shipyard_"
## How the Lasta's numbers read in a yard.
const SHIP_STATS := {"hull": "hull", "tnt_damage": "damage a barrel", "reload": "s between broadsides", "hook_cooldown": "s between hook shots"}

## A yard from GameData.LASTA_YARDS: the Lasta's hull, repairs by the point, and the yard's parts.
func _build_shipyard(yard_id: String) -> void:
	var yard: Dictionary = GameData.LASTA_YARDS[yard_id]
	_add_body(String(yard["about"]))
	if not GameState.owns_lasta():
		_add_body("You have no ship to work on.")
		return
	_add_heading("The Lasta's hull: %d of %d" % [GameState.lasta_hull(), GameState.lasta_max_hull()])
	if yard.get("repair", true):
		var missing := GameState.lasta_max_hull() - GameState.lasta_hull()
		if missing == 0:
			_add_body("Every plate is whole.")
		else:
			var points := GameState.lasta_repair_points()
			_add_body("A repair costs %d gold a point. Before a battle Veki patches her to half for nothing." % GameData.LASTA_REPAIR_GOLD)
			if points < missing:
				_add_body("The whole hull costs %d gold. You have %d." % [missing * GameData.LASTA_REPAIR_GOLD, GameState.gold])
			var button := _add_action_button("Repair %s — %d gold" % ["all %d points" % missing if points == missing else "%d points" % maxi(1, points), maxi(1, points) * GameData.LASTA_REPAIR_GOLD], func() -> void: GameState.repair_lasta(); _reopen_service())
			button.disabled = points <= 0
	var parts: Array = Array(yard["parts"]).filter(func(part_id: String) -> bool: return GameState.lasta_part_offered(part_id))
	if parts.is_empty():
		return
	_add_heading("Parts")
	for part_id: String in parts:
		var part: Dictionary = GameData.LASTA_PARTS[part_id]
		if GameState.lasta_parts.has(part_id):
			_add_action_button("%s — fitted" % part["name"], func() -> void: pass).disabled = true
			continue
		var now := GameState.lasta_stats()
		var then := GameState.lasta_stats(part_id)
		var changes := PackedStringArray()
		for stat: String in part["adds"]:
			# Whole numbers read as whole numbers; only the reload has a tenth.
			var digits := 1 if stat == "reload" else 0
			changes.append("%.*f → %.*f %s" % [digits, now[stat], digits, then[stat], SHIP_STATS[stat]])
		_add_body("%s %s." % [part["about"], ", ".join(changes)])
		var needs := String(part.get("needs", ""))
		if not needs.is_empty() and not GameState.lasta_parts.has(needs):
			_add_body("Needs %s first." % GameData.LASTA_PARTS[needs]["name"])
		_add_action_button("%s — %d gold" % [part["name"], part["price"]], func() -> void: GameState.buy_lasta_part(part_id); _reopen_service()).disabled = not GameState.can_buy_lasta_part(part_id) or GameState.gold < int(part["price"])

func _build_job_board(service_id: String) -> void:
	_add_body("Accept several jobs at once. Return here to claim jobs issued here.")
	match service_id:
		"work_office":
			_add_heading("Village work")
			for job_id in ["field_work", "rabbit_catch"]:
				_add_job_button(job_id)
		"mercenary":
			_add_heading("Southern mercenary jobs")
			for job_id in ["forest_patrol", "bandit_bounty", GameState.ROAD_JOB, "hacker_bounty"]:
				_add_job_button(job_id)
			if GameState.team_job_id == GameState.ROAD_JOB:
				_add_team_roster(true)
		"north_mercenary":
			_add_heading("Northern mercenary mission")
			_add_body("The bandit camp lies west of the middle forest road. Claim the southern road cleanup reward first, then recruit two northern villagers.")
			_add_job_button(GameState.CAMP_JOB)
			if GameState.team_job_id == GameState.CAMP_JOB:
				_add_team_roster(true)

func _build_river_market() -> void:
	_add_body("Fresh catches, river food, and fishing supplies.")
	_add_heading("Buy")
	for item_id in ["fishing_rod", "fish_stew", "olive_bread", "citrus"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold" % [definition["name"], definition["buy"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell")
	for item_id in ["river_fish", "potato", "carrot", "tomato", "grape"]:
		_add_food_sell_buttons(item_id)
	_add_heading("Fishing work")
	_add_job_button("fishing_work")

func _build_travel_agency() -> void:
	if GameState.current_planet == "brudet":
		_add_body("Return to Paprika for %d gold. Your Paprika position is saved for the return trip." % GameState.travel_fare("paprika"))
		_add_action_button("Return to Paprika — %d gold" % GameState.travel_fare("paprika"), func() -> void: travel_requested.emit("paprika"))
	else:
		_add_body("Visit Brudet, another Cauliflower Confederation planet. Each journey costs %d gold." % GameState.travel_fare("brudet"))
		_add_action_button("Visit Brudet — %d gold" % GameState.travel_fare("brudet"), func() -> void: travel_requested.emit("brudet"))
	_add_body("Dismiss undeployed recruits or finish a deployed squad mission before traveling.")

func _build_river_library() -> void:
	_add_heading("Craft and its history")
	_add_body("Craft is a game people play while hibernating aboard an interstellar voyage. Its roughly fifty flat planets have breathable space between them.")
	_add_body("The New Republic holds twenty-four planets and has its capital on Blockovia. Breece holds seven, Engineeria five, the Cauliflower Confederation six, Saint Confederation five, and two worlds are independent.")
	_add_body("The former unified Republic split after the self-modification machine Block was destroyed. Paprika and Brudet belong to the Cauliflower Confederation, which is why ships travel between them.")
	_add_heading("Field guide")
	_add_body("The bridges cross the main river. Water cannot be walked across elsewhere. A fishing rod from the market lets you catch fish at ponds; wait before casting again.")
	_add_body("Buy food or sell a catch at the market; Brudet's forge sells iron equipment. Town Hall offers civilian cleanup jobs outside town. The Military Headquarters offers enlistment at the playable training station and has an arrow target for practice. Save with F5 and load with F9.")

func _build_skoljka_library() -> void:
	_add_heading("After the Destruction of Block")
	_add_body("When Block was destroyed, most of the engineers from Blockovia fled to Otpornik. Its prominent school of engineering gave them a place to work together after the war.")
	_add_body("They rebuilt Otpornik's damaged cities. Their work won public support for a self-governing nation led by the world's foremost engineers: Engineeria.")
	_add_heading("A city beneath the sea")
	_add_body("Engineeria's engineers built Skoljka's underwater city on a sparsely inhabited ocean planet. They opened it as a refuge for immigrants from other nations.")
	_add_body("Elektrika joined next. Its people faced economic shortages and lacked protection against hackers and the Republic. Otpornik, Skoljka and Elektrika were Engineeria's first three planets.")
	_add_heading("The artificial capital")
	_add_body("With more immigrants arriving, the engineers used their national resources to build Iskra, a man-made planet in space. It became Engineeria's fourth planet, soon surpassed the others in population, and became the capital. Rudnik joined later, bringing Engineeria to five planets.")
	_add_heading("How Engineeria is governed")
	_add_body("The Engineering Board elects short-term Heads of Technology, Architecture, Navy, Demographics, Finance and Defense. The Head of Nation coordinates their work.")
	_add_body("The current Heads are Zvonimir Dom (Nation), Nikola Struja (Technology), Vedrana Luk (Architecture), Kresimir Sidro (Navy), Ljerka Popis (Demographics), Dubravka Riznic (Finance) and Branko Stit (Defense). They meet in the Board chamber at the top of the Tower of Engineering in Iskra.")

func _build_iskra_library() -> void:
	_add_heading("YellowSand Engineering")
	_add_body("YellowSand Engineering lets engineers transmit electrical current and energy over a distance, so a machine needs no wire running back to the person controlling it. In Iskra it powers whole neighborhoods, from the lamps above a footpath to the pumps of the automated farms.")
	_add_heading("Iskra: the automated city")
	_add_body("Iskra is a fully automated city. The main City Computer coordinates transport, lighting, communications and other city services. Engineers still maintain the machinery: automation does not repair a worn pump or inspect a damaged device.")
	_add_heading("HMS Schotsky")
	_add_body("The cruiser HMS Schotsky is a marvel of Engineeria technology. Almost the entire ship is controlled by computer, so a small crew can run it. It lies along the eastern docks, closed to visitors while the crew prepares for patrol.")
	_add_heading("Landmarks: the Tower of Engineering")
	_add_body("The Tower of Engineering stands in the north of Iskra. It houses both the Engineering Board, which governs Engineeria, and the City Computer. Visitors seeking an official audience report to the Tower staff.")
	_add_heading("Landmarks: the Automated Farms")
	_add_body("The greenhouse towers grow vegetables under artificial light, with water and nutrients circulating through the growing trays. Automated carts take the harvest to the markets. The farms feed a crowded city that has no fields around it.")
	_add_heading("Landmarks: Nature Park")
	_add_body("West of the central canal, Nature Park has real soil, grass and trees brought from Engineeria's other planets. Gardeners tend the paths and benches between the planted ground.")
	_add_heading("Landmarks: Punk Park")
	_add_body("Punk Park lies in the southeast. Its music, painted walls and colored lamps stand out from the copper buildings elsewhere in the city. Its landing pad makes it a common meeting place for hired pilots.")
	_add_heading("Landmarks: the docks and ship canals")
	_add_body("Visitors arrive at the passenger dock, and cargo moves through the freight piers. Ship canals separate the neighborhoods, with bridges for people on foot.")
	_add_heading("Landmarks: the Tvrdium factory")
	_add_body("Iskra's Tvrdium factory makes the city's strongest metalwork, including Tvrdium armor. The navy has reserved this month's production, so forges rarely have a suit for sale.")
	_add_heading("Landmarks: markets, workshops and Hotel Kinova")
	_add_body("The Food Works and Textiles buildings stand in the manufacturing districts, beside the workshops that keep the city's machines running. Hotel Kinova, west of Punk Park, offers rooms and meals to visitors. Air taxis connect the passenger dock, the Tower, the market, Punk Park and the cruiser gangway.")
	_add_heading("History of Engineeria")
	_build_skoljka_library()

func _build_river_town_hall() -> void:
	_add_body("Welcome to Brudet's river city. The market sells food and fishing rods; the nearby library has local advice and Craft history.")
	_add_body("Cross the river using the stone bridges; river monsters can swim across open water. Town Hall pays for patrols and missions outside the city.")
	_add_heading("Solo work")
	_add_job_button("river_patrol")
	_add_job_button(GameState.BRUDET_SOLO_HACKER_JOB)
	_add_heading("Three-person cleanup squads")
	_add_body("Choose one team job, recruit two local residents, equip them, and deploy. Each job has its own marked targets; finish the job before traveling.")
	for job_id in ["brudet_monster_team", "brudet_bandit_team"]:
		_add_job_button(job_id)
	if GameState.team_job_id == "brudet_hacker_team":
		_add_heading("Existing hacker squad mission")
		_add_job_button(GameState.team_job_id)
	if GameState.BRUDET_TEAM_IDS.has(GameState.team_job_id):
		_add_team_roster(true)

func _build_military_hq() -> void:
	_add_body("The Cauliflower Confederation is recruiting during the war with the Republic. Enlist at the training station before any battlefield assignment.")
	_add_body("Joining takes you straight to the station beside a regular ship. The depot issues a uniform; your bunk and footlocker are in the barracks. Dismiss civilian recruits or finish a deployed squad mission before leaving.")
	_add_body("Practice at the arrow target beside headquarters. Civilian cleanup work remains at Town Hall.")
	_add_action_button("Return to the training station" if GameState.military_stage != "none" else "Join the Military", func() -> void: travel_requested.emit("station"))

func _build_station_ship() -> void:
	var graduated := GameState.military_stage == "graduated"
	_add_body("This regular Confederation ship brought you from Brudet. Your earlier position there is saved.")
	_add_body("Complete the station drills and sleep in your bunk before taking the return trip." if not graduated else "Basic training is complete. Your return to Brudet is free; belongings left in your footlocker remain there until you collect them.")
	var button := _add_action_button("Return to Brudet — free", func() -> void: travel_requested.emit("brudet"))
	button.disabled = not graduated
	_add_body("Graduates are also posted to Cauliflower Base on Artichoke, a frozen planet where the Confederation holds the high ground against the New Republic.")
	var front_button := _add_action_button("Deploy to Artichoke — free", func() -> void: travel_requested.emit("artichoke"))
	front_button.disabled = not graduated

func _build_artichoke_ship() -> void:
	_add_body("The Confederation flagship stands on cleared ground beside Cauliflower Base. It carries soldiers back to the training station.")
	_add_body("Your position on Artichoke is saved for your next deployment.")
	_add_action_button("Return to the training station — free", func() -> void: travel_requested.emit("station"))
	if GameState.defeated_persistent_enemies.has(GameState.POMIDOR_UNLOCK_FLAG):
		_add_body("General Hickey has cleared you to fly to Pomidor, where the Council meets.")
		_add_action_button("Fly to Pomidor — free", func() -> void: travel_requested.emit("pomidor"))

func _build_artichoke_officer() -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	if world == null or not world.has_method("story_stage"):
		_add_body("The officer has no orders for you here.")
		return
	var stage: String = world.story_stage()
	match stage:
		"report":
			world.report_to_officer()
			_add_body("\"Where have you been soldier, taking a piss huh? Go take your bow and spear at the Arms building right now, you are on mine placing duty.\"")
			_add_body("The Arms building stands east of the barracks, past the east stairs. The Mess beside it serves a hot meal between missions.")
		"kit":
			_add_body("\"Still here? Arms building, east of the barracks. Bow, spear, mines. Move, soldier.\"")
		"mines":
			_build_artichoke_mine_duty(world)
		"assault":
			_build_artichoke_assault(world)
		"raid":
			_add_body("\"I am starting to think you are one of the best soldiers. I am promoting you to Officer.\"")
			_build_artichoke_raid(world)
		"defense":
			_build_artichoke_defense(world)
		"ships":
			_build_artichoke_ships(world)
		"debrief":
			world.promote_to_captain()
			_add_body("\"Every warship on that airfield is burning. Captain Vela ran when it got hard; you held the trenches, took their guns and now you have finished their fleet. That is bravery, and the Confederation does not forget it.\"")
			_add_body("\"From today you are Captain. You earned the rank on this front, not in an office.\"")
			_add_body("\"With no guns and no ships left here, the Republic will keep quiet for a while. Go to Pomidor, where the Council of all our planets meets, and tell them what was done on Artichoke. They should hear it from the one who did it.\"")
		"done":
			_add_body("\"Still here, Captain? The front is quiet. The Council on Pomidor is waiting for your report.\"")

func _build_artichoke_mine_duty(world: Node) -> void:
	_add_body("\"No man's land below the cliffs needs mines before their infantry tries it again. Three spots are marked with yellow rings. Ready a mine from your pack (I) and plant it on each ring with Space.\"")
	_add_body("\"Their battery has the range. When you hear the guns, keep moving. The last soldier on this duty stood still.\"")
	if world.mine_duty_active:
		_add_body("Mine duty under way: %d of %d spots laid." % [world.mine_spots.size() - world.open_mine_spots().size(), world.mine_spots.size()])
		_add_action_button("Come back in", func() -> void: world_action_requested.emit("mines_cancel"))
	else:
		_add_action_button("Go out on mine duty", func() -> void: world_action_requested.emit("mines_start"))

func _build_artichoke_assault(world: Node) -> void:
	_add_body("\"Huh, you survived. You are tougher than the last one. Prepare for the assault, we are storming the trenches now.\"")
	_add_body("\"The Republic dug a forward trench west of the occupied village. Six of ours go with you. One of their soldiers there is marked; bring him down and the rest will run.\"")
	_add_body("Orders in the field: Q follow, R hold position, T attack. The assault fails if you fall or all six are down.")
	if world.assault_active:
		_add_body("Assault under way: %d Republic soldiers in the trench, %d of ours standing." % [world.assault_units().size(), world.standing_raid_soldiers()])
		_add_action_button("Call off the assault", func() -> void: world_action_requested.emit("assault_cancel"))
	else:
		_add_action_button("Join the assault", func() -> void: world_action_requested.emit("assault_start"))

func _build_artichoke_raid(world: Node) -> void:
	_add_body("\"The Republic battery in the southwest shells our trenches day and night. Two cannons, dug in behind a trench line held by archers, spearmen and swordsmen, about eight in all.\"")
	_add_body("\"Take six of ours across no man's land. Keep clear of the red marks, they are minefields, and the wire will slow you. Plant a charge on each cannon (E) and get clear before it blows.\"")
	_add_body("Orders in the field: Q follow, R hold position, T attack. Soldiers in trenches are hard to hit with arrows; close in with spear and sword. The raid fails if you fall or all six are down.")
	if world.raid_active:
		_add_body("Raid under way: %d of 2 cannons standing, %d raiders standing." % [world.intact_cannon_count(), world.standing_raid_soldiers()])
		_add_action_button("Call off the raid", func() -> void: world_action_requested.emit("raid_cancel"))
	else:
		_add_action_button("Lead the trench raid with six soldiers", func() -> void: world_action_requested.emit("raid_start"))

func _build_artichoke_defense(world: Node) -> void:
	_add_body("\"With their cannons gone, the Republic sends its infantry: four waves of swordsmen, spearmen and archers from the airfield. The first takes one ramp; the others split between the west ramp and the east stairs, and the lookouts will call where. After the third wave I send fresh soldiers for anyone who falls.\"")
	_add_body("\"Take the same six, meet each wave in the trenches and bury your mines on its path. Our cannons will shell them on the way. If three reach the top of the ramps, the line is lost.\"")
	_add_body("Q follow, R hold, T attack. The trench parapet stops Republic arrows too. The defense fails if you fall, all six are down, or three attackers break through.")
	_add_body("Or press Enter and type an order for the bowmen, spearmen or swordsmen: \"bowmen to the centre trench\", \"spearmen patrol the west ramp and the east stairs\", \"swordsmen follow me\", \"bowmen attack\", \"spearmen attack at the east stairs\". Type \"mark here as tower\" to name the spot where you stand, then send soldiers to the tower; \"forget tower\" removes it. Typed orders need the order service (tools/sandbox_order_service.py); marking places works without it.")
	if world.defense_active:
		_add_body("Defense under way: wave %d of %d, %d breaches, %d defenders standing." % [maxi(1, world.current_wave()), world.DEFENSE_WAVES.size(), world.breaches(), world.standing_raid_soldiers()])
		_add_action_button("Pull the defenders back", func() -> void: world_action_requested.emit("defense_cancel"))
	else:
		_add_action_button("Hold the trenches with six soldiers", func() -> void: world_action_requested.emit("defense_start"))
	_add_body("Draw six field mines at the Arms building and bury them on the ramps before the first wave. If the line falls, the quartermaster replaces only the mines that went off; the rest stay in the ground.")

func _build_artichoke_ships(world: Node) -> void:
	_add_body("\"I am General Hickey. Captain Vela deserted during the trench attacks, which leaves you the highest-ranked soldier here, Officer.\"")
	_add_body("\"Until now the Republic has been repairing their broken warships at the airfield so they can bombard this base. The only way to stop them is to destroy the warships first.\"")
	_add_body("\"Take eight soldiers and Sapper Vuk to the airfield. Vuk plants the mines, fifteen seconds each: one finishes an escort, the flagship needs three. He carries no weapon, so keep him alive. Draw six mines at the Arms building.\"")
	_add_body("\"Once the first ship burns, or if you dawdle, the airfield will call for help: armored guardsmen and more soldiers from their base. Be quick.\"")
	_add_body("Q follow, R hold, T attack. The strike fails if you fall, Vuk falls or all eight soldiers are down, and the Republic repairs every ship it lost.")
	if world.ships_active:
		_add_body("Strike under way: %d of %d warships standing, %d soldiers standing." % [world.intact_ship_count(), world.warships().size(), world.standing_raid_soldiers()])
		_add_action_button("Call off the strike", func() -> void: world_action_requested.emit("ships_cancel"))
	else:
		_add_action_button("Lead the strike with eight soldiers and Vuk", func() -> void: world_action_requested.emit("ships_start"))

func _build_artichoke_arms() -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	if world == null or not world.has_method("story_stage"):
		_add_body("The quartermaster has nothing for you here.")
		return
	var stage: String = world.story_stage()
	if stage == "report":
		_add_body("\"Report to Captain Vela first, soldier. Nobody gets kit without orders.\"")
		return
	if stage == "kit":
		_add_body("\"New one, huh? Here: a service bow, an iron spear, wooden armor, %d field mines and %d bandages. Sign here.\"" % [world.KIT_MINES, world.KIT_BANDAGES])
		_add_action_button("Draw your kit", func() -> void: world_action_requested.emit("arms_kit"))
		return
	_add_body("\"Lost something? I keep count, so do not make a habit of it.\"")
	var weapons := _add_action_button("Replace a lost bow, spear or armor", func() -> void: world_action_requested.emit("arms_weapons"))
	weapons.disabled = world.KIT_GEAR.all(func(item_id: String) -> bool: return GameState.inventory.has(item_id))
	if stage in ["ships", "done"]:
		_add_body("\"Going after the fleet? Their guardsmen hit hard. Take bronze.\"")
		var bronze := _add_action_button("Draw bronze armor for the strike", func() -> void: world_action_requested.emit("arms_bronze"))
		bronze.disabled = GameState.equipment.get("armor", "") == world.STRIKE_ARMOR or int(GameData.item(String(GameState.equipment.get("armor", ""))).get("protection", 0)) >= 2
	var allowance: int = world.mine_allowance()
	if stage in ["assault", "raid"]:
		_add_body("\"No mines for the assault teams. You get six when the Republic comes for our trenches.\"")
	elif stage == "defense" and world.buried_defense_mines() > 0:
		_add_body("\"%d of your six mines are still in the ground. I only replace the ones that went off.\"" % world.buried_defense_mines())
	if allowance > 0:
		var mines := _add_action_button("Field mines (carry up to %d)" % allowance, func() -> void: world_action_requested.emit("arms_mines"))
		mines.disabled = int(GameState.inventory.get("field_mine", 0)) >= allowance or world.mission_active()
	var bandages := _add_action_button("Bandages (up to %d)" % world.KIT_BANDAGES, func() -> void: world_action_requested.emit("arms_bandages"))
	bandages.disabled = int(GameState.inventory.get("bandage", 0)) >= world.KIT_BANDAGES

func _build_pomidor_library() -> void:
	_add_heading("The Founding Alliance")
	_add_body("In year 83 after Block Founding, Paprika, Pomidor, Brudet and Cichvarda joined as an alliance of free planets. The alliance became the Cauliflower Confederation. Each planet governs itself, and the Council of all the planets meets on Pomidor.")
	_add_heading("The Later Members")
	_add_body("Chvarak joined the Confederation later. Artichoke was a Republic planet. Its people rebelled against the Republic's high draft rates and for national independence, led by their national identity movements. Right after the rebellion Artichoke joined the Confederation, and the Republic has fought to take it back ever since.")
	_add_heading("The Council")
	_add_body("The Big Council has twelve members, two from each planet: Chvarak, Cichvarda, Artichoke, Paprika, Brudet and Pomidor. It holds the highest power in the Confederation.")
	_add_body("The Big Council chooses the Small Council, whose six Secretaries can be any resident of the Confederation. Each governs one area:")
	_add_body("The Secretary of the Army commands the soldiers. The Secretary of Gold collects taxes, approves spending and holds the common treasury. The Secretary of Law keeps the laws the Big Council passes. The Secretary of the Economy runs the markets and supervises the use of natural resources. The Secretary of Diplomacy speaks for the Confederation to other powers. The Secretary of the Navy and Transport runs the warships and the transports between the planets.")
	_add_heading("Why Pomidor")
	_add_body("Pomidor lies between the founding planets, so no member has to fly far to reach the Council. It belongs to no single planet's army, and its people are proud to host everyone.")
	_add_heading("Building without physics")
	_add_body("Craft was never built to obey ordinary physics. Houses on Pomidor do not need to stand on wide foundations, so the rich build them in any form they like: a spiral on one thin stem, a tomato, a pepper, even a pear that floats above its garden.")
	_add_heading("Today")
	_add_body("It is year 97 after Block Founding. The Confederation is at war with the New Republic, which wants Artichoke back.")

func _build_phoenix_library() -> void:
	_add_body("By the President's own decree, this library is open to every citizen, free of charge. Handle the books with clean hands.")
	_add_heading("The Dark Years")
	_add_body("Before the Fall, Breecia was ruled from a far-off capital by the Old Republic. Our language was not taught in our schools, our songs were not sung at our feasts, and our sons were sent to die in other people's wars.")
	_add_heading("The Return")
	_add_body("When the Old Republic fell, its Order of Admins fell into disorder. Most of the Admins went off to serve new masters in the New Republic. One man chose his people. Gregorio, a son of Breecia, left the Order, and four loyal Admins followed him home.")
	_add_heading("The Founding")
	_add_body("On the steps of this very palace, Gregorio proclaimed the Independent State of Breecia: one people, one language, one homeland. That night the eternal flame was lit on the palace square, and it has never gone out.")
	_add_heading("Our Great President")
	_add_body("President Gregorio, the Flame of Breecia, has led Breecia from its first day. He rebuilt Phoenix in red stone and obsidian, raised the Great Bridge in a single summer and built a fleet no enemy dares to meet. He works through the night so that every Breecian may sleep in peace.")
	_add_heading("The Titles of the President")
	_add_body("By the will of the people, President Gregorio is known as: the Flame of Breecia; the Volcano of Thought; the Father of the Nation; the First Hussar of the Six Planets; the Genius of the Lava Fields. Citizens are reminded that the titles are used in full on public occasions.")
	_add_heading("The War of Defence")
	_add_body("The Republic has never forgiven Breecia for being free. For twenty years it has sent fleets and spies to destroy us, and for twenty years Breecian soldiers have stood on six planets and given back every blow.")
	_add_heading("The Liberated Lands")
	_add_body("Under the President's wise leadership, the lands once called Lenovija were freed from the Republic and returned to the Breecian homeland. Their former inhabitants are generously cared for in Phoenix.")
	_add_heading("The KinderYouth")
	_add_body("Gifted children from every corner of the State are welcomed into the President's personal care. In the KinderYouth they receive food, schooling, discipline and the great honour of serving their homeland.")
	_add_heading("Long live the President!")
	_add_body("LONG LIVE PRESIDENT GREGORIO! LONG LIVE FREE BREECIA!")

func _build_pomidor_market() -> void:
	_add_body("Every planet's produce comes through Pomidor's market. The Secretary of the Economy's clerks check the scales.")
	_add_heading("Buy")
	for item_id in ["tomato_soup", "stuffed_peppers", "olive_bread", "citrus"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold" % [definition["name"], definition["buy"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Sell")
	for item_id in ["river_fish", "potato", "carrot", "tomato", "grape", "rabbit_meat"]:
		_add_food_sell_buttons(item_id)

func _build_beer_hall() -> void:
	_add_body("Clerks, guards and traders from every planet drink here after the Council closes for the day. Most of the town's news starts at these tables.")
	_add_heading("Order")
	for item_id in ["ale", "tomato_soup", "stuffed_peppers"]:
		var definition := GameData.item(item_id)
		_add_action_button("%s — %d gold" % [definition["name"], definition["buy"]], func() -> void: GameState.buy_item(item_id); _reopen_service())
	_add_heading("Heard at the tables")
	var rumors := [
		"\"The Secretary of Gold turned down the Navy's new ships again. Not enough in the common treasury, she says.\"",
		"\"The two Artichoke councillors want more soldiers on the front. The Brudet pair want the money for bridges.\"",
		"\"A Captain from Artichoke is in town. Burned the whole Republic fleet, they say.\"",
		"\"Borrow from the Organisation and you pay it back twice. Borrow and don't pay, and the collectors come.\"",
		"\"The Organisation pays the hacker gangs between the planets. Every ship they stop, Julius takes his share.\"",
		"\"Julius keeps his own hackers, the Sokoli. The gangs work for money. The Sokoli work only for him.\"",
	]
	_add_body(rumors[int(GameState.play_seconds / 20.0) % rumors.size()])

func _build_pomidor_ship() -> void:
	_add_body("A Confederation transport waits on the landing ground. It flies to the Artichoke front and to Brudet.")
	if GameState.defeated_persistent_enemies.has(PomidorWorld.EMBASSY_FLAG) and not GameState.defeated_persistent_enemies.has(PomidorWorld.DEPARTED_FLAG):
		_add_action_button("Fly to Chvarak with the diplomats — free", func() -> void: travel_requested.emit("chvarak"))
	_add_action_button("Fly to Artichoke — free", func() -> void: travel_requested.emit("artichoke"))
	_add_action_button("Fly to Brudet — free", func() -> void: travel_requested.emit("brudet"))

func _build_chvarak_ship() -> void:
	_add_body("The Confederation transport that brought you waits on the west pad. It flies back to Pomidor.")
	_add_action_button("Fly to Pomidor — free", func() -> void: travel_requested.emit("pomidor"))

func _report_to_council(key: String) -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	if world != null and world.has_method("report_to_council"):
		world.report_to_council()
	open_service(PomidorWorld.COUNCIL_SERVICE_PREFIX + key, String(PomidorWorld.COUNCIL[key]["name"]))

func _build_council_member(key: String) -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	var seat: Dictionary = PomidorWorld.COUNCIL.get(key, {})
	if seat.is_empty():
		_add_body("Nobody sits here.")
		return
	var reported: bool = world != null and world.has_method("reported_to_council") and world.reported_to_council()
	var stage: String = world.story_stage() if world != null and world.has_method("story_stage") else "report"
	if seat.has("planet"):
		var planet := String(seat["planet"])
		_add_body("%s speaks for %s in the Big Council, one of its two members." % [seat["name"], planet])
		match planet:
			"Artichoke":
				_add_body("\"Artichoke chose freedom, and Artichoke pays for it every day. Thank you for what you did on the front, Captain.\"" if reported else "\"You came from Artichoke? Then go to the Secretary of the Army first. The Council must hear your report.\"")
			"Paprika":
				_add_body("\"Paprika was one of the four founders in year 83. We feed half the Confederation, and we send our children to the front.\"")
			"Brudet":
				_add_body("\"Brudet was a founder too. We would rather spend the treasury on bridges than on warships, but the Republic does not let us choose.\"")
			"Pomidor":
				_add_body("\"Welcome to Pomidor. We host the Council, not rule it. Every planet has the same two seats at this table.\"")
			_:
				_add_body("\"%s has two seats here, like every planet. The Big Council decides together, and nothing passes without a majority.\"" % planet)
		return
	_add_body("%s is one of the six Secretaries of the Small Council, chosen by the Big Council." % seat["name"])
	match String(seat["office"]):
		"army":
			if not reported:
				_add_body("\"General Hickey wrote that you destroyed the Republic warships on Artichoke. Tell me yourself, Captain.\"")
				_add_action_button("Report what was done on Artichoke", _report_to_council.bind(key))
			elif stage == "wait":
				_add_body("\"The Council has your report. We meet once today's petitions are heard. Look around the town; the bell will ring when we sit.\"")
			else:
				_add_body("\"The Council has your report. Artichoke is quiet for now, but the Republic will rebuild. When it does, I will send for you.\"")
		"gold":
			_add_body("\"I collect the taxes, approve every spending request and keep the common treasury. Every planet wants more from it than it puts in.\"")
		"law":
			_add_body("\"The Big Council passes the laws; I see that they are kept, on every planet, the same for all.\"")
			if stage not in ["report", "wait"]:
				_add_body("\"Julius's organisation lends, smuggles and runs houses nobody names. Pomidor's guard is a few dozen men. His people are on every planet, in the Republic too.\"")
		"economy":
			_add_body("\"I run the markets and watch how much timber, stone and ore each planet takes. A war eats resources faster than a mine can dig them.\"")
		"diplomacy":
			match stage:
				"request":
					_add_body("\"Have you thought about it, Captain? Three diplomats, the Council's letters, and the way through Chvarak to Engineeria.\"")
					_add_action_button("Agree to guard the diplomats", func() -> void:
						close_modal()
						world.accept_embassy())
				"embassy":
					_add_body("\"Petar, Nada and Oto are waiting at the landing ground. Keep them alive, Captain.\"")
				_:
					_add_body("\"I speak for the Confederation to the other powers: Breece, Engineeria, Saint Confederation. The Republic does not answer letters.\"")
		"navy":
			_add_body("\"I run the warships and the transports between the planets. The ship on the landing ground flies to Artichoke and Brudet whenever you need it.\"")
			if world != null and world.has_method("story_stage") and GameState.defeated_persistent_enemies.has(PomidorWorld.SMUGGLERS_FLAG):
				_add_body("\"Crates on the landing ground? Cargo goes missing between the ships and the warehouses every week. My cargo masters swear they counted it. Someone pays them to count wrong.\"")

func _build_artichoke_mess() -> void:
	var world := get_tree().get_first_node_in_group("game_world")
	_add_body("Hot stew, black bread and tea that has been on the stove since the war started. A meal heals every wound.")
	if world != null and world.has_method("mission_active") and world.mission_active():
		_add_body("\"Not now, the squad is out. Finish the job first.\"")
		return
	var meal := _add_action_button("Eat a hot meal — free", func() -> void: world_action_requested.emit("mess_meal"))
	meal.disabled = GameState.health >= GameState.max_health

func open_order_bar() -> void:
	order_input.clear()
	_history_index = order_history.size()
	_completion_index = -1
	order_bar.visible = true
	order_input.grab_focus()
	Engine.time_scale = TYPING_TIME_SCALE

func close_order_bar() -> void:
	order_input.release_focus()
	order_bar.visible = false
	Engine.time_scale = 1.0

func _exit_tree() -> void:
	if order_bar != null and order_bar.visible:
		Engine.time_scale = 1.0

func _on_order_text_submitted(text: String) -> void:
	close_order_bar()
	var entry := text.strip_edges()
	if not entry.is_empty() and (order_history.is_empty() or order_history[-1] != entry):
		order_history.append(entry)
	var world := get_tree().get_first_node_in_group("game_world")
	if not text.strip_edges().is_empty() and world != null and world.has_method("submit_squad_text"):
		world.submit_squad_text(text)

## Replaces the order text with an earlier (-1) or later (+1) order; stepping
## past the newest one leaves the bar empty.
func step_order_history(step: int) -> void:
	if order_history.is_empty():
		return
	_history_index = clampi(_history_index + step, 0, order_history.size())
	order_input.text = order_history[_history_index] if _history_index < order_history.size() else ""
	order_input.caret_column = order_input.text.length()
	_completion_index = -1

## Completes the last word of the order. A match may cover the last two or three
## words, so "west r" completes to "west ramp". Pressing Tab again shows the next match.
func complete_order_word() -> void:
	if _completion_index >= 0 and _completions.size() > 1:
		_completion_index = (_completion_index + 1) % _completions.size()
	else:
		var world := get_tree().get_first_node_in_group("game_world")
		if world == null or not world.has_method("order_completions"):
			return
		var words: PackedStringArray = world.order_completions()
		var text := order_input.text
		var tokens := text.split(" ")
		_completions = []
		for count in range(mini(3, tokens.size()), 0, -1):
			var tail := " ".join(tokens.slice(tokens.size() - count)).to_lower()
			if tail.is_empty():
				continue
			for word in words:
				if word.begins_with(tail) and word != tail and not _completions.has(word):
					_completions.append(word)
			if not _completions.is_empty():
				_completion_base = text.substr(0, text.length() - tail.length())
				break
		if _completions.is_empty():
			return
		_completion_index = 0
	order_input.text = _completion_base + _completions[_completion_index] + " "
	order_input.caret_column = order_input.text.length()

## Redraws the Artichoke front panel after the raid or battery changes.
func refresh_front_status() -> void:
	_refresh_job()

func _build_station_depot() -> void:
	_add_body("Report here for your military-green uniform. Put your civilian belongings in your assigned barracks footlocker before training.")
	_add_action_button("Receive your military uniform", func() -> void: station_action_requested.emit("station_depot"))

func _build_station_barracks() -> void:
	_add_body("Your bunk and footlocker are inside. The other nine beds belong to fellow recruits.")
	_add_action_button("Enter the barracks", func() -> void: station_area_requested.emit("barracks"))

func _build_station_canteen() -> void:
	_add_body("The canteen serves a meal after each completed training drill.")
	_add_body("Meals earned: %d" % int(GameState.military_meal_credits))
	var button := _add_action_button("Collect a meal", func() -> void: station_action_requested.emit("station_canteen"))
	button.disabled = int(GameState.military_meal_credits) <= 0

func _build_station_training(service_id: String) -> void:
	var instructions := {
		"station_track": "Run the marked circuit. Hold Shift to sprint during the timed section.",
		"station_spar": "Spar with a partner. Training hits are nonlethal.",
		"station_squad_spar": "Fight alongside two recruits against three cadets. Order allies with Q, R and T.",
		"station_range": "Use the issued training bow to hit moving targets.",
		"station_cannon_start": "Start the round here. Then press E at the supply pile to take a game-only charge, at the cannon to load it, and again to fire.",
		"station_tnt_pile": "During an active round, press E here to take one game-only charge to the cannon.",
		"station_cannon": "During an active round, press E to load a charge or fire at the marked range target.",
		"station_trap_pad": "Start practice, use I to equip the toy practice mine, then press Space on the dummy's lane.",
	}
	_add_body(String(instructions.get(service_id, "Follow the instructor's directions.")))
	_add_body("Current objective: %s" % _station_stage_title())
	var stage := String(GameState.military_stage)
	var needed := {
		"station_track": "run", "station_spar": "spar", "station_squad_spar": "squad",
		"station_range": "range", "station_cannon_start": "cannon", "station_tnt_pile": "cannon", "station_cannon": "cannon", "station_trap_pad": "trap",
	}
	if service_id == "station_trap_pad" and GameState.military_trap_round_active:
		var restart_button := _add_action_button("Restart practice", func() -> void: station_action_requested.emit("station_trap_restart"))
		restart_button.disabled = stage != "trap"
		return
	var cannon_active := service_id == "station_cannon_start" and GameState.military_cannon_round_active
	var button_text := "Cannon round already active" if cannon_active else "Use training station"
	var button := _add_action_button(button_text, func() -> void: station_action_requested.emit(service_id))
	button.disabled = stage != String(needed.get(service_id, "")) or cannon_active

func _build_barracks_fixture(service_id: String) -> void:
	match service_id:
		"barracks_exit":
			_add_action_button("Leave the barracks", func() -> void: station_area_requested.emit("exterior"))
		"player_chest":
			_add_body("This is your assigned footlocker. Your personal gear stays here during training, with its original counts preserved.")
			var stage := String(GameState.military_stage)
			if stage == "barracks":
				_add_action_button("Store personal belongings", func() -> void: station_action_requested.emit("player_chest"))
			elif stage == "graduated":
				if GameState.military_storage.is_empty():
					_add_body("Your footlocker is empty.")
				else:
					_add_action_button("Retrieve stored belongings", func() -> void: station_action_requested.emit("player_chest"))
			else:
				_add_body("You can retrieve your belongings after completing training and sleeping.")
		"player_bed":
			var stage := String(GameState.military_stage)
			_add_body("Finish every drill before sleeping." if stage not in ["sleep", "graduated"] else "Rest after a long day of training.")
			var button := _add_action_button("Sleep in your bunk", func() -> void: station_action_requested.emit("player_bed"))
			button.disabled = stage not in ["sleep", "graduated"]
		"recruit_bed", "recruit_chest":
			_add_body("This bunk belongs to another recruit. Your bed and footlocker are marked nearby.")

func _station_stage_title() -> String:
	var stage := String(GameState.military_stage)
	var titles := {
		"depot": "Get your uniform at the depot",
		"barracks": "Store your belongings in the barracks",
		"run": "Run the training-field circuit",
		"spar": "Spar with a partner",
		"squad": "Train in a three-on-three squad bout",
		"range": "Shoot the moving targets",
		"cannon": "Practice at the cannon range",
		"trap": "Equip the toy practice mine and place it in the dummy's lane",
		"sleep": "Sleep in your barracks bed",
		"graduated": "Basic training complete",
	}
	return String(titles.get(stage, "Report to the station instructor"))

func _station_stage_hint() -> String:
	var hints := {
		"depot": "Depot east of the landing pad",
		"barracks": "Your footlocker inside the barracks, west of the depot",
		"run": "Running field south of the landing pad",
		"spar": "Sparring ring south of the courtyard",
		"squad": "Squad ring east of the sparring ring",
		"range": "Moving-target range in the eastern training grounds",
		"cannon": "Cannon range flag, supply pile and cannon in the southeast range",
		"trap": "Trap practice pad south of the squad ring; use I and Space",
		"sleep": "Your bed inside the barracks",
		"graduated": "Regular ship by the landing pad for a free return",
	}
	return String(hints.get(GameState.military_stage, "Military Headquarters on Brudet"))

func _add_job_button(job_id: String) -> void:
	var definition := GameData.job(job_id)
	var active := GameState.active_jobs.has(job_id)
	var complete := not bool(definition.get("repeatable", false)) and GameState.completed_unique_jobs.has(job_id)
	var camp_locked := job_id == GameState.CAMP_JOB and not GameState.camp_unlocked and not active
	var hacker_locked := job_id == "hacker_bounty" and not GameState.completed_unique_jobs.has(GameState.CAMP_JOB) and not active
	var team_conflict := bool(definition.get("team", false)) and not GameState.team_job_id.is_empty() and GameState.team_job_id != job_id
	var solo_conflict := (job_id == GameState.BRUDET_SOLO_HACKER_JOB and not GameState.team_job_id.is_empty()) or (bool(definition.get("team", false)) and GameState.active_jobs.has(GameState.BRUDET_SOLO_HACKER_JOB))
	var text_value := "%s — %d gold" % [definition["name"], definition["reward"]]
	if active:
		text_value += " — CLAIM" if GameState.active_job_ready(job_id) else " — %d/%d" % [int(GameState.active_jobs[job_id]), int(definition["target"])]
	elif complete:
		text_value += " — completed"
	elif camp_locked:
		text_value += " — locked: claim road cleanup"
	elif hacker_locked:
		text_value += " — locked: clear the bandit camp"
	elif team_conflict or solo_conflict:
		text_value += " — finish current mission"
	var button := _add_action_button(text_value, func() -> void: _job_action(job_id))
	button.tooltip_text = String(definition.get("description", ""))
	button.disabled = complete or camp_locked or hacker_locked or team_conflict or (solo_conflict and not active)
	if active and not String(definition.get("location_hint", "")).is_empty():
		_add_body("Where: %s" % definition["location_hint"])

func _job_action(job_id: String) -> void:
	if GameState.active_jobs.has(job_id):
		if GameState.active_job_ready(job_id):
			GameState.claim_job(_active_service_id, job_id)
		else:
			GameState.track_job(job_id)
	else:
		GameState.accept_job(job_id)
	_reopen_service()

func _add_team_roster(at_issuer: bool) -> void:
	var job_id := GameState.team_job_id
	if job_id.is_empty():
		return
	_add_heading("Three-person squad — %s" % GameData.job(job_id).get("name", job_id))
	if GameState.squad_deployed:
		if job_id == GameState.CAMP_JOB:
			_add_body("Defeat all three bandits at the forest camp. Camp: %d/3. Return here to claim the reward when all three fall." % GameState.camp_defeated_ids.size())
		else:
			var target_ids: Array = GameState.ROAD_IDS if job_id == GameState.ROAD_JOB else GameState.BRUDET_TEAM_IDS[job_id]
			_add_body("Clear the marked targets: %d/%d. Return to %s for your reward." % [GameState.team_defeated_ids.size(), target_ids.size(), "this mercenary center" if job_id == GameState.ROAD_JOB else "Town Hall"])
	else:
		_add_body("Choose exactly two villagers below, equip them from your pack, then deploy. The mission cannot be abandoned after deployment.")
	for index in GameState.squad_recruits.size():
		var villager_id: String = GameState.squad_recruits[index]
		var member: Dictionary = GameState.squad_members.get(villager_id, {})
		var state := ""
		if GameState.squad_deployed:
			state = "  HP %d/%d  %s" % [int(member.get("health", 0)), int(member.get("max_health", 24)), String(member.get("order", "follow"))]
			if GameState.recruit_recovering(villager_id):
				state += "  recovering (%ds)" % maxi(0, ceili(float(member.get("recover_until", 0.0)) - GameState.play_seconds))
		_add_body("[%d] %s (%s)%s" % [index + 2, _member_name(villager_id), villager_id, state])
		_add_body("Weapon: %s  |  Armor: %s" % [_gear_name(String(member.get("weapon", "militia_club"))), _gear_name(String(member.get("armor", "")))])
		if at_issuer:
			if not GameState.squad_deployed:
				_add_action_button("Dismiss %s" % _member_name(villager_id), func() -> void: GameState.dismiss_recruit(villager_id); _reopen_service())
			_add_recruit_gear_buttons(villager_id, "weapon")
			_add_recruit_gear_buttons(villager_id, "armor")
	if not at_issuer:
		return
	if GameState.squad_deployed:
		return
	if GameState.squad_recruits.size() == 2:
		var destination := "forest camp" if job_id == GameState.CAMP_JOB else ("road targets" if job_id == GameState.ROAD_JOB else "marked cleanup targets")
		_add_action_button("Deploy squad — lead them to the %s" % destination, func() -> void: GameState.deploy_squad(); _reopen_service())
		return
	_add_heading("Available villagers (%d/2 recruited)" % GameState.squad_recruits.size())
	var world := _world()
	if world == null or world.actors_root == null:
		_add_body("Villagers are unavailable. Return after the world loads.")
		return
	var villagers: Array[Villager] = []
	var region := GameState.team_recruit_region(job_id)
	for actor in world.actors_root.get_children():
		if actor is Villager and not GameState.squad_recruits.has(actor.villager_id):
			var resident := actor as Villager
			if GameState.current_planet == "brudet" or (resident.home_position.y < NORTH_REGION_Y) == (region == "north"):
				villagers.append(resident)
	villagers.sort_custom(func(a: Villager, b: Villager) -> bool: return a.villager_id < b.villager_id)
	var page_count := maxi(1, ceili(float(villagers.size()) / RECRUIT_PAGE_SIZE))
	_recruit_page = clampi(_recruit_page, 0, page_count - 1)
	_add_body("%s villagers — page %d/%d" % [region.capitalize(), _recruit_page + 1, page_count])
	for index in range(_recruit_page * RECRUIT_PAGE_SIZE, mini((_recruit_page + 1) * RECRUIT_PAGE_SIZE, villagers.size())):
		var villager := villagers[index]
		var villager_id := villager.villager_id
		_add_action_button("Recruit %s (%s)" % [villager.villager_name, villager_id], func() -> void: _recruit(villager_id))
	if _recruit_page > 0:
		_add_action_button("Previous villagers", func() -> void: _turn_recruit_page(-1))
	if _recruit_page + 1 < page_count:
		_add_action_button("Next villagers", func() -> void: _turn_recruit_page(1))

func _turn_recruit_page(direction: int) -> void:
	_recruit_page += direction
	_reopen_service()

func _add_recruit_gear_buttons(villager_id: String, slot: String) -> void:
	var member: Dictionary = GameState.squad_members.get(villager_id, {})
	var current_id := String(member.get(slot, ""))
	var default_id := "militia_club" if slot == "weapon" else ""
	if current_id != default_id:
		_add_action_button("%s: %s (remove)" % [slot.capitalize(), _gear_name(current_id)], func() -> void: _equip_recruit(villager_id, slot, default_id))
	var item_ids := GameState.inventory.keys()
	item_ids.sort()
	for item_id_value in item_ids:
		var item_id := String(item_id_value)
		if String(GameData.item(item_id).get("kind", "")) != slot or item_id == current_id:
			continue
		var available := int(GameState.inventory[item_id]) - GameState.reserved_item_count(item_id)
		var from_player: bool = available <= 0 and GameState.equipment.get(slot, "") == item_id
		var label := "%s: %s (take from you)" % [slot.capitalize(), _gear_name(item_id)] if from_player else "%s: %s (%d available)" % [slot.capitalize(), _gear_name(item_id), available]
		var button := _add_action_button(label, func() -> void: _equip_recruit(villager_id, slot, item_id))
		button.disabled = available <= 0 and not from_player

func _world() -> GameWorld:
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	if world == null:
		world = get_parent().get_node_or_null("PaprikaWorld") as GameWorld
	return world

func _member_name(member_id: String) -> String:
	if member_id == "player":
		return "You"
	var world := _world()
	if world != null:
		var villager := world.find_villager(member_id)
		if villager != null:
			return villager.villager_name
	return member_id

func _gear_name(item_id: String) -> String:
	return String(GameData.item(item_id).get("name", "None")) if not item_id.is_empty() else "None"

func _recruit(villager_id: String) -> void:
	var world := _world()
	if world != null and world.recruit(villager_id):
		GameState.notify("%s joined your squad." % _member_name(villager_id))
	_reopen_service()

func _equip_recruit(villager_id: String, slot: String, item_id: String) -> void:
	var was_equipped_by_player: bool = GameState.equipment.get(slot, "") == item_id
	if GameState.equip_recruit(villager_id, slot, item_id):
		var message := "%s equipped: %s." % [_member_name(villager_id), _gear_name(item_id)]
		if was_equipped_by_player and GameState.equipment.get(slot, "") != item_id:
			message += " You no longer have that %s equipped." % slot
		GameState.notify(message)
	_reopen_service()

func _reopen_service() -> void:
	if _active_service_id in ["iskra_food", "iskra_forge", "food", "north_food", "skoljka_food", "skoljka_apothecary", "skoljka_clothing", "forge", "north_forge", "river_forge", "clothing", "north_clothing", "work_office", "mercenary", "north_mercenary", "military_hq", "river_market", "river_library", "river_town_hall", "travel", "pomidor_forge", "pomidor_clothing", "pomidor_market", "beer_hall", "pomidor_library", "phoenix_library", "bavarin_forge", "bavarin_food", "bavarin_clothing", "skamp_food", "skamp_tavern", "skamp_clothing", "dijkhaven_food", "dijkhaven_clothing", "dijkhaven_forge", "elektrika_clothing", "elektrika_forge", "touch_inn", "touch_bakery"] or _active_service_id.begins_with(SHIPYARD_PREFIX):
		open_service(_active_service_id, _active_service_name)
	elif _active_service_id == "inventory":
		_refresh_inventory_panel()

func _refresh_inventory_panel() -> void:
	inventory_panel.refresh()

func _refresh_jobs_panel() -> void:
	_active_service_id = ""
	open_jobs()

func _add_heading(text_value: String) -> void:
	var heading := _label(text_value, 13, GOLD)
	heading.custom_minimum_size = Vector2(0, 20)
	modal_content.add_child(heading)

func _add_body(text_value: String) -> void:
	var body := _label(text_value, 10, CREAM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(380, 18)
	modal_content.add_child(body)

func _add_action_button(text_value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(380, 24)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_stylebox_override("normal", _style(Color("29253b"), Color("57506d")))
	button.add_theme_stylebox_override("hover", _style(GOLD, GOLD))
	button.add_theme_stylebox_override("pressed", _style(CYAN, CYAN))
	button.pressed.connect(action)
	modal_content.add_child(button)
	return button

func _add_close_button() -> void:
	_add_action_button("Close  [Esc]", close_modal)

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size + 2)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", INK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

func _fit_to_window() -> void:
	var window := Vector2(get_window().size)
	var stretch := minf(window.x / BASE_SIZE.x, window.y / BASE_SIZE.y)
	# A phone screen is small however many pixels it has: keep the UI at full size there.
	if TouchControls.wanted():
		stretch = minf(stretch, UI_PIXEL_SCALE)
	apply_ui_scale(minf(1.0, UI_PIXEL_SCALE / stretch) if stretch > 0.0 else 1.0)
	# A wrapping label briefly asks for a tall box while the window resizes, and a
	# box never shrinks back by itself, so the boxes are placed again a frame later.
	_settle_layout.call_deferred()

func _settle_layout() -> void:
	await get_tree().process_frame
	apply_ui_scale(scale.x)

## Shrinks the UI layer by `ui_scale` and places each box again in the larger
## logical screen: a box keeps its distance to the nearest edge, a centered box
## stays centered, and a box as wide as the screen keeps spanning it.
func apply_ui_scale(ui_scale: float) -> void:
	scale = Vector2.ONE * ui_scale
	var screen := BASE_SIZE / ui_scale
	for holder in get_children():
		if not holder is Control:
			continue
		holder.position = Vector2.ZERO
		holder.size = screen
		for box in holder.get_children():
			if box is Control and not box.top_level:
				_place_box(box, screen)

func _place_box(box: Control, screen: Vector2) -> void:
	if box == scene_panel:
		_resize_scene_panel()
		return
	if box == planet_map:
		box.size = PlanetMap.VIEW_SIZE
		box.position = (screen - box.size) * 0.5
		return
	if not box.has_meta("base_rect"):
		box.set_meta("base_rect", Rect2(box.position, box.size))
	var base: Rect2 = box.get_meta("base_rect")
	var extra := screen - BASE_SIZE
	var position := base.position
	var size := base.size
	for axis in 2:
		var center := base.position[axis] + base.size[axis] * 0.5
		if base.size[axis] >= BASE_SIZE[axis] * 0.9:
			size[axis] += extra[axis]
		elif absf(center - BASE_SIZE[axis] * 0.5) < BASE_SIZE[axis] * 0.08:
			position[axis] += extra[axis] * 0.5
		elif center > BASE_SIZE[axis] * 0.5:
			position[axis] += extra[axis]
	box.position = position
	box.size = size

func _panel_at(panel_position: Vector2, panel_size: Vector2, border: Color = Color("57506d")) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = panel_position
	panel.size = panel_size
	# _place_box lays boxes out from this rectangle. Stored now, because a box
	# with wrapping text can already be much taller by the time it is first
	# placed, and that height would then be kept for good.
	panel.set_meta("base_rect", Rect2(panel_position, panel_size))
	panel.add_theme_stylebox_override("panel", _style(PANEL, border))
	return panel

## A flat box with no margins, for bars thinner than _style's margins allow.
func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style

func _style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style
