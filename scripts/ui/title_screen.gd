class_name TitleScreen
extends CanvasLayer
## The start screen: New Game, Load (every save file in user://), the Arena and a Wiki
## with the Planets map and the People & Creatures pages. Behind the menu runs
## a slideshow of screenshots from the game's worlds (made by
## tools/title/capture_title_scenes.gd).

const PlanetMapScript = preload("res://scripts/ui/planet_map.gd")
const Atlas = preload("res://scripts/data/planet_atlas.gd")
const SCENES := ["paprika", "brudet", "artichoke", "iskra", "smokva", "bavarin", "skamp", "ambar", "dijkhaven", "touch"]
const SCENE_NAMES := {"paprika": "Paprika", "brudet": "Brudet", "artichoke": "Artichoke", "iskra": "Iskra", "smokva": "Smokva", "bavarin": "Bavarin", "skamp": "Skamp", "ambar": "Ambar", "dijkhaven": "Dijkhaven", "touch": "Touch"}
const PhoneSaves := preload("res://scripts/ui/phone_saves.gd")
const AMBAR_SAVE := "user://paprika_save.Ambar_End_-_Bjelko_Flashback.json"
# Only replace the original, unequipped checkpoint. Keep player edits.
const ORIGINAL_AMBAR_SHA256 := "c7f65f5b63a48e38836b67698cfd84f3e886de6228f7a7cd13292f9a0fed9f97"
const BEFORE_AMBAR := "user://paprika_save.Before_Ambar_Flashback.json"
const SLIDE_SECONDS := 6.0
const FADE_SECONDS := 1.4
## How far each picture drifts while shown, as a share of its width and height.
const DRIFT := Vector2(0.06, 0.03)
## The project snaps node positions to whole pixels, so the drift is done in
## the shader: a texture offset is not snapped, and linear sampling lets the
## picture move by fractions of a pixel.
const PAN_SHADER := """
shader_type canvas_item;
uniform sampler2D picture : filter_linear, repeat_disable;
uniform vec2 offset = vec2(0.0);
uniform float zoom = 0.9;
void fragment() {
	COLOR = texture(picture, UV * zoom + offset);
}
"""
const INK := Color("11111d")
const CREAM := Color("f7f1dd")
const MUTED := Color("b6adbf")
const GOLD := Color("f5c34c")
const PAPRIKA_RED := Color("d8452f")
const PANEL := Color("1b1828")
const PIXEL_FONT := preload("res://assets/fonts/PixelifySans.ttf")
const ICON := preload("res://icon.png")
## The dark panel on the left that holds the logo and the menu.
const SIDE_WIDTH := 222.0

signal new_game_requested
signal load_requested(path: String)
signal arena_requested

var slides: Array[TextureRect] = []
var slide_index := 0
var slide_front := 0
var slide_timer := 0.0
var place_label: Label
var menu: VBoxContainer
var page: PanelContainer
var page_content: VBoxContainer
var page_scroll: ScrollContainer
var page_title: Label
var subtitle: Label
var planet_map: Control
var _back: Callable = Callable()
var font_regular: FontVariation
var font_bold: FontVariation

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.name = "TitleRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	font_regular = _pixel_font(450)
	font_bold = _pixel_font(700)
	_build_background(root)
	_build_title(root)
	_build_menu(root)
	_build_page(root)
	planet_map = PlanetMapScript.new()
	planet_map.name = "WikiPlanetMap"
	planet_map.position = Vector2(10, 10)
	planet_map.visible = false
	root.add_child(planet_map)
	planet_map.close_requested.connect(_show_wiki)
	planet_map.close_button.text = "Back  [Esc]"
	(menu.get_child(0) as Button).grab_focus.call_deferred()
	_play_intro()

func _process(delta: float) -> void:
	if slides.is_empty():
		return
	slide_timer += delta
	# Every visible picture keeps drifting on its own clock, so the outgoing
	# one is still moving while the next fades in over it.
	for rect: TextureRect in slides:
		if rect.modulate.a <= 0.0:
			continue
		var age: float = rect.get_meta("age") + delta
		rect.set_meta("age", age)
		var t := smoothstep(0.0, 1.0, clampf(age / (SLIDE_SECONDS + 2.0 * FADE_SECONDS), 0.0, 1.0))
		(rect.material as ShaderMaterial).set_shader_parameter("offset", DRIFT * t)
	if slide_timer >= SLIDE_SECONDS:
		_next_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if planet_map.visible:
			_show_wiki()
		elif _back.is_valid():
			_back.call()
		get_viewport().set_input_as_handled()

# --- background ----------------------------------------------------------

func _build_background(root: Control) -> void:
	var base := ColorRect.new()
	base.color = INK
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(base)
	var holder := Control.new()
	holder.name = "Slides"
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(holder)
	var pan_shader := Shader.new()
	pan_shader.code = PAN_SHADER
	var order := SCENES.duplicate()
	order.shuffle()
	for id: String in order:
		var texture := load("res://assets/art/title/%s.png" % id) as Texture2D
		if texture == null:
			continue
		var rect := TextureRect.new()
		rect.name = "Slide_" + id
		rect.texture = texture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size = Vector2(640, 360)
		var material := ShaderMaterial.new()
		material.shader = pan_shader
		material.set_shader_parameter("picture", texture)
		rect.material = material
		rect.set_meta("age", 0.0)
		rect.modulate.a = 0.0
		rect.set_meta("place", SCENE_NAMES.get(id, id))
		holder.add_child(rect)
		slides.append(rect)
	# Dark on the left behind the menu, lighter on the right where the world shows.
	var shade := TextureRect.new()
	shade.name = "Shade"
	var gradient := Gradient.new()
	gradient.set_color(0, Color(INK, 0.9))
	gradient.set_color(1, Color(INK, 0.0))
	gradient.add_point(SIDE_WIDTH / 640.0, Color(INK, 0.78))
	gradient.add_point(SIDE_WIDTH / 640.0 + 0.002, Color(INK, 0.42))
	gradient.add_point(0.75, Color(INK, 0.08))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.width = 64
	gradient_texture.height = 4
	gradient_texture.fill_to = Vector2(1, 0)
	shade.texture = gradient_texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	# A thin gold edge on the side panel, fading out at both ends.
	var line_gradient := Gradient.new()
	line_gradient.set_color(0, Color(GOLD, 0.0))
	line_gradient.set_color(1, Color(GOLD, 0.0))
	line_gradient.add_point(0.5, Color(GOLD, 0.55))
	var line_texture := GradientTexture2D.new()
	line_texture.gradient = line_gradient
	line_texture.width = 1
	line_texture.height = 64
	line_texture.fill_to = Vector2(0, 1)
	var side_line := TextureRect.new()
	side_line.name = "SideLine"
	side_line.texture = line_texture
	side_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side_line.stretch_mode = TextureRect.STRETCH_SCALE
	side_line.position = Vector2(SIDE_WIDTH, 0)
	side_line.size = Vector2(1, 360)
	root.add_child(side_line)
	place_label = _pixel_label("", 10, Color(CREAM, 0.85), font_regular)
	place_label.position = Vector2(470, 340)
	place_label.size = Vector2(160, 14)
	place_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(place_label)
	if not slides.is_empty():
		slides[0].modulate.a = 1.0
		place_label.text = String(slides[0].get_meta("place"))

func _next_slide() -> void:
	slide_timer = 0.0
	var old := slides[slide_front]
	slide_index = (slide_index + 1) % slides.size()
	slide_front = slide_index
	var fresh := slides[slide_front]
	fresh.set_meta("age", 0.0)
	(fresh.material as ShaderMaterial).set_shader_parameter("offset", Vector2.ZERO)
	# Slides live in their own holder, so this only reorders the pictures.
	fresh.move_to_front()
	fresh.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(fresh, "modulate:a", 1.0, FADE_SECONDS)
	tween.tween_callback(func() -> void: old.modulate.a = 0.0)
	place_label.text = String(fresh.get_meta("place"))

# --- title and menu -------------------------------------------------------

func _build_title(root: Control) -> void:
	var icon := TextureRect.new()
	icon.name = "Logo"
	icon.texture = ICON
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.position = Vector2(26, 28)
	icon.size = Vector2(40, 40)
	root.add_child(icon)
	var bob := create_tween().set_loops()
	bob.tween_property(icon, "position:y", 25.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(icon, "position:y", 28.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var title := _pixel_label("PAPRIKA", 38, PAPRIKA_RED, font_bold)
	title.name = "Title"
	title.position = Vector2(72, 22)
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_shadow_color", Color("6e1b14"))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 3)
	root.add_child(title)
	var divider_gradient := Gradient.new()
	divider_gradient.set_color(0, Color(GOLD, 0.9))
	divider_gradient.set_color(1, Color(GOLD, 0.0))
	var divider_texture := GradientTexture2D.new()
	divider_texture.gradient = divider_gradient
	divider_texture.width = 64
	divider_texture.height = 1
	var divider := TextureRect.new()
	divider.name = "TitleDivider"
	divider.texture = divider_texture
	divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	divider.stretch_mode = TextureRect.STRETCH_SCALE
	divider.position = Vector2(28, 76)
	divider.size = Vector2(180, 1)
	root.add_child(divider)
	subtitle = _pixel_label("A tale of hackers, Admins\nand one small planet", 10, Color(GOLD, 0.9), font_regular)
	subtitle.name = "Subtitle"
	subtitle.position = Vector2(28, 81)
	root.add_child(subtitle)

func _build_menu(root: Control) -> void:
	PhoneSaves.install()
	menu = VBoxContainer.new()
	menu.name = "Menu"
	menu.position = Vector2(20, 132)
	menu.add_theme_constant_override("separation", 3)
	root.add_child(menu)
	_menu_button("New Game", func() -> void: new_game_requested.emit())
	var load_button := _menu_button("Load Game", _show_saves)
	load_button.disabled = save_files().is_empty()
	# The arena is played from the keyboard only, so a phone does not get it.
	if not OS.has_feature("mobile"):
		_menu_button("Arena", func() -> void: arena_requested.emit())
	_menu_button("Wiki", _show_wiki)
	_menu_button("Options", _show_options)
	_menu_button("Quit", func() -> void: get_tree().quit())

func _menu_button(text_value: String, action: Callable) -> Button:
	var button := _button(text_value, action, Vector2(186, 28), 16, font_regular)
	button.name = text_value.replace(" ", "") + "Button"
	menu.add_child(button)
	return button

# --- pages (load list and wiki) --------------------------------------------

func _build_page(root: Control) -> void:
	page = PanelContainer.new()
	page.name = "Page"
	page.position = Vector2(238, 20)
	page.size = Vector2(384, 316)
	var page_style := _style(Color(PANEL, 0.93), Color(GOLD, 0.4), 10)
	page_style.set_corner_radius_all(6)
	page_style.shadow_color = Color(0, 0, 0, 0.45)
	page_style.shadow_size = 10
	page_style.shadow_offset = Vector2(0, 3)
	page.add_theme_stylebox_override("panel", page_style)
	page.visible = false
	root.add_child(page)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	page.add_child(column)
	page_title = _pixel_label("", 17, GOLD, font_bold)
	column.add_child(page_title)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.3)
	rule.custom_minimum_size = Vector2(0, 1)
	column.add_child(rule)
	page_scroll = ScrollContainer.new()
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(page_scroll)
	page_content = VBoxContainer.new()
	page_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation", 4)
	page_scroll.add_child(page_content)

func _open_page(title: String, back: Callable) -> void:
	planet_map.visible = false
	menu.visible = true
	page.visible = true
	subtitle.visible = false
	page_title.text = title
	_back = back
	page.modulate.a = 0.0
	page.position.x = 250.0
	var appear := create_tween().set_parallel()
	appear.tween_property(page, "modulate:a", 1.0, 0.16)
	appear.tween_property(page, "position:x", 238.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for child in page_content.get_children():
		page_content.remove_child(child)
		child.queue_free()
	page_scroll.scroll_vertical = 0

func _close_page() -> void:
	page.visible = false
	planet_map.visible = false
	menu.visible = true
	subtitle.visible = true
	_back = Callable()
	(menu.get_child(0) as Button).grab_focus()

func _page_text(text_value: String, color: Color = CREAM) -> Label:
	var label := _label(text_value, 10, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(360, 0)
	page_content.add_child(label)
	return label

func _page_button(text_value: String, action: Callable) -> Button:
	var button := _button(text_value, action, Vector2(356, 24), 12, font_regular, true)
	page_content.add_child(button)
	return button

func _focus_first() -> void:
	for child in page_content.get_children():
		if child is Button:
			(child as Button).grab_focus()
			return

## Every save in user://: the main save, the backup and named copies
## (paprika_save.<name>.json), newest first.
static func save_files() -> Array[Dictionary]:
	if not FileAccess.file_exists(AMBAR_SAVE) or FileAccess.get_sha256(AMBAR_SAVE) == ORIGINAL_AMBAR_SHA256:
		var checkpoint := FileAccess.get_file_as_string("res://assets/saves/ambar_flashback.json")
		if not checkpoint.is_empty():
			var file := FileAccess.open(AMBAR_SAVE, FileAccess.WRITE)
			if file != null:
				file.store_string(checkpoint)
				file.close()
	var found: Array[Dictionary] = []
	var dir := DirAccess.open("user://")
	if dir == null:
		return found
	for file_name in dir.get_files():
		if not (file_name.begins_with("paprika_save") and file_name.ends_with(".json")):
			continue
		var path := "user://" + file_name
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			continue
		var label := file_name.trim_prefix("paprika_save").trim_suffix(".json").trim_prefix(".")
		if label == "":
			label = "Quick save (F5)"
		found.append({
			"path": path,
			"label": label.replace("_", " "),
			"planet": String(data.get("current_planet", "?")).capitalize(),
			"gold": int(data.get("gold", 0)),
			"modified": FileAccess.get_modified_time(path),
		})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["modified"]) > int(b["modified"]))
	return found

func _show_saves() -> void:
	_open_page("Load Game", _close_page)
	for save: Dictionary in save_files():
		var when := Time.get_datetime_string_from_unix_time(int(save["modified"]) + _utc_offset(), true)
		var path: String = save["path"]
		var button := _page_button("%s\n      %s  ·  %d gold  ·  %s" % [save["label"], save["planet"], save["gold"], when.substr(0, 16)], func() -> void:
			PhoneSaves.keep_progress(path)
			if path == AMBAR_SAVE and FileAccess.file_exists(GameState.SAVE_PATH) and not FileAccess.file_exists(BEFORE_AMBAR):
				DirAccess.copy_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH), ProjectSettings.globalize_path(BEFORE_AMBAR))
			load_requested.emit(path))
		button.custom_minimum_size.y = 36
		button.set_meta("save_path", path)
	_page_button("‹ Back  [Esc]", _close_page)
	_focus_first()

func _utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60

func _show_options() -> void:
	_open_page("Options", _close_page)
	for channel in [GameAudio.MUSIC, GameAudio.EFFECTS]:
		GameAudio.bind_option(_page_button("", Callable()), channel)
	_page_button("‹ Back  [Esc]", _close_page)
	_focus_first()

func _show_wiki() -> void:
	_open_page("Wiki", _close_page)
	_page_text("The library of the Confederation: the worlds on the chart and the people you meet.", MUTED)
	_page_button("Planets", _show_planets)
	_page_button("People & Creatures", _show_people)
	_page_button("‹ Back  [Esc]", _close_page)
	_focus_first()

func _show_planets() -> void:
	page.visible = false
	menu.visible = false
	planet_map.visible = true
	planet_map.call("show_map", "paprika")
	# Before a game starts nobody is anywhere, so no YOU ARE HERE mark.
	planet_map.current_planet_id = ""
	planet_map.select_planet("paprika")
	planet_map.queue_redraw()
	planet_map.location_label.text = "%d worlds in the library census" % Atlas.world_count()

func _show_people() -> void:
	_open_page("People & Creatures", _show_wiki)
	for category: String in NpcEncyclopedia.CATEGORIES:
		var chosen := category
		_page_button(category, func() -> void: _show_category(chosen))
	_page_button("‹ Wiki", _show_wiki)
	_focus_first()

func _show_category(category: String) -> void:
	var subgroups := NpcEncyclopedia.subgroups(category)
	if subgroups.size() == 1:
		_show_subgroup(category, subgroups[0], _show_people)
		return
	_open_page(category, _show_people)
	for subgroup in subgroups:
		var chosen := subgroup
		_page_button(subgroup, func() -> void: _show_subgroup(category, chosen, func() -> void: _show_category(category)))
	_page_button("‹ All groups", _show_people)
	_focus_first()

func _show_subgroup(category: String, subgroup: String, back: Callable) -> void:
	_open_page(subgroup if category == subgroup else "%s — %s" % [category, subgroup], back)
	for entry: Dictionary in NpcEncyclopedia.entries():
		if entry["category"] == category and entry["subgroup"] == subgroup:
			var selected := entry
			_page_button("%s  —  %s" % [entry["name"], entry["location"]], func() -> void: _show_person(selected, func() -> void: _show_subgroup(category, subgroup, back)))
	_page_button("‹ Back", back)
	_focus_first()

func _show_person(entry: Dictionary, back: Callable) -> void:
	_open_page(String(entry["name"]), back)
	var texture := load(String(entry["image"])) as Texture2D
	if texture != null:
		var picture := TextureRect.new()
		picture.name = "EntryImage"
		picture.texture = texture
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(360, 80)
		page_content.add_child(picture)
	_page_text("Found in: %s" % entry["location"], MUTED)
	_page_text(String(entry["intro"]))
	_page_text("At a glance", GOLD)
	_page_text(NpcEncyclopedia.stats(entry))
	_page_button("‹ Back  [Esc]", back)
	_focus_first()

# --- styling --------------------------------------------------------------

## A menu entry: plain text at rest; when chosen (mouse or keys) it gets a
## gold bar on the left, a light gold wash and slides a few pixels right.
func _button(text_value: String, action: Callable, min_size: Vector2, font_size: int, font: Font, row: bool = false) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = min_size
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(MUTED, 0.4))
	button.add_theme_color_override("font_outline_color", INK)
	button.add_theme_constant_override("outline_size", 3)
	var rest := StyleBoxFlat.new()
	rest.bg_color = Color(1, 1, 1, 0.045) if row else Color.TRANSPARENT
	rest.set_corner_radius_all(3)
	rest.content_margin_left = 10
	rest.content_margin_right = 8
	rest.content_margin_top = 3
	rest.content_margin_bottom = 3
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, rest)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.set_meta("rest", rest)
	if action.is_valid():
		button.pressed.connect(func() -> void: GameAudio.play("click"))
		button.pressed.connect(action)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	button.focus_entered.connect(func() -> void: _highlight(button, true))
	button.focus_exited.connect(func() -> void: _highlight(button, false))
	return button

func _highlight(button: Button, on: bool) -> void:
	var style: StyleBoxFlat = (button.get_meta("rest") as StyleBoxFlat).duplicate()
	if on:
		style.bg_color = Color(GOLD, 0.16)
		style.border_color = GOLD
		style.border_width_left = 3
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, style)
	var slide := button.create_tween()
	slide.tween_property(style, "content_margin_left", 18.0 if on else 10.0, 0.12).from(10.0 if on else 18.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_callback(button.update_minimum_size)

func _pixel_font(weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = PIXEL_FONT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font

func _pixel_label(text_value: String, font_size: int, color: Color, font: Font) -> Label:
	var label := _label(text_value, font_size, color)
	label.add_theme_font_override("font", font)
	return label

## The logo and the menu entries fade in one after another.
func _play_intro() -> void:
	var items: Array[CanvasItem] = []
	for node_name in ["Logo", "Title", "TitleDivider", "Subtitle"]:
		items.append(get_node("TitleRoot/" + node_name))
	for child in menu.get_children():
		items.append(child)
	var delay := 0.0
	for item in items:
		item.modulate.a = 0.0
		create_tween().tween_property(item, "modulate:a", 1.0, 0.35).set_delay(delay)
		delay += 0.07

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size + 2)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", INK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

func _style(background: Color, border: Color, margin: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = margin + 4
	style.content_margin_right = margin + 4
	style.content_margin_top = margin - 2
	style.content_margin_bottom = margin - 2
	return style
