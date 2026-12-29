class_name PauseMenu
extends CanvasLayer
## The menu Esc opens while the game is paused: Resume, audio, Back to title screen
## and Quit. Leaving for the title screen asks once more, because anything not
## saved with F5 is lost.

const PIXEL_FONT := preload("res://assets/fonts/PixelifySans.ttf")
const INK := Color("11111d")
const CREAM := Color("f7f1dd")
const MUTED := Color("b6adbf")
const GOLD := Color("f5c34c")
const PAPRIKA_RED := Color("d8452f")
const PANEL := Color("1b1828")

signal resume_requested
signal title_requested

var title_button: Button
var warning: Label
var _confirming := false

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var font := FontVariation.new()
	font.base_font = PIXEL_FONT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 450}
	var bold := font.duplicate() as FontVariation
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.55)
	dim.position = Vector2.ZERO
	dim.size = Vector2(4000, 4000)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "PausePanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PANEL, 0.95)
	style.border_color = Color(GOLD, 0.5)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 10
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	var heading := _label("PAUSED", 18, GOLD, bold)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.3)
	rule.custom_minimum_size = Vector2(0, 1)
	column.add_child(rule)
	var resume := _button("Resume", func() -> void: resume_requested.emit(), font)
	resume.name = "ResumeButton"
	column.add_child(resume)
	for channel in [GameAudio.MUSIC, GameAudio.EFFECTS]:
		var option := _button("", Callable(), font)
		GameAudio.bind_option(option, channel)
		column.add_child(option)
	title_button = _button("Back to title screen", _on_title_pressed, font)
	title_button.name = "TitleButton"
	column.add_child(title_button)
	var quit := _button("Quit game", func() -> void: get_tree().quit(), font)
	quit.name = "QuitButton"
	column.add_child(quit)
	warning = _label("Progress since your last save (F5) will be lost.", 8, Color(MUTED, 0.9), font)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.custom_minimum_size = Vector2(190, 0)
	warning.visible = false
	column.add_child(warning)
	panel.reset_size()
	var view := get_viewport().get_visible_rect().size
	panel.position = ((view - panel.size) * 0.5).floor()
	resume.grab_focus.call_deferred()

func _on_title_pressed() -> void:
	if not _confirming:
		_confirming = true
		title_button.text = "Yes, back to title screen"
		title_button.add_theme_color_override("font_color", PAPRIKA_RED)
		warning.visible = true
		return
	title_requested.emit()

func _button(text_value: String, action: Callable, font: Font) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(190, 24)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var rest := StyleBoxFlat.new()
	rest.bg_color = Color.TRANSPARENT
	rest.set_corner_radius_all(3)
	rest.content_margin_left = 10
	rest.content_margin_top = 3
	rest.content_margin_bottom = 3
	var lit := rest.duplicate() as StyleBoxFlat
	lit.bg_color = Color(GOLD, 0.16)
	lit.border_color = GOLD
	lit.border_width_left = 3
	lit.content_margin_left = 16
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, rest)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if action.is_valid():
		button.pressed.connect(func() -> void: GameAudio.play("click"))
		button.pressed.connect(action)
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(func() -> void:
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, lit))
	button.focus_exited.connect(func() -> void:
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, rest))
	return button

func _label(text_value: String, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", INK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label
