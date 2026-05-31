class_name DestinySelectScreen
extends Control

## Экран выбора бойца перед Tournament. Эмитит fighter_selected
## с character и стороной (TournamentRun.SIDE_X / SIDE_O).
## На _ready играет announcer-линию choose_your_destiny.

signal fighter_selected(character, side: String)
signal closed

const TournamentRunScript := preload("res://scripts/ui/tournament_run.gd")

var x_characters: Array = []
var o_characters: Array = []

var _title_label: Label
var _x_side_label: Label
var _o_side_label: Label
var _back_button: Button
var _fighter_buttons: Array[Button] = []


func _ready() -> void:
	_ensure_layout()
	_refresh_texts()
	_announce_destiny()


func _refresh_texts() -> void:
	if _title_label != null:
		_title_label.text = tr("DESTINY_TITLE")
	if _x_side_label != null:
		_x_side_label.text = tr("DESTINY_SIDE_X")
	if _o_side_label != null:
		_o_side_label.text = tr("DESTINY_SIDE_O")
	if _back_button != null:
		_back_button.text = tr("DESTINY_BACK")


func get_title_for_test() -> String:
	_ensure_layout()
	return _title_label.text


func get_displayed_names_for_test() -> Array:
	_ensure_layout()
	var result: Array = []
	for button in _fighter_buttons:
		result.append(button.text)
	return result


func select_fighter_for_test(character, side: String) -> void:
	fighter_selected.emit(character, side)


func get_back_button_text_for_test() -> String:
	_ensure_layout()
	return _back_button.text


func press_back_for_test() -> void:
	_ensure_layout()
	_back_button.pressed.emit()


func _announce_destiny() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_announcer"):
		audio.play_announcer("choose_your_destiny")


func _ensure_layout() -> void:
	if _title_label != null:
		return

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stack)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	stack.add_child(_title_label)

	_x_side_label = Label.new()
	_x_side_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_x_side_label.add_theme_font_size_override("font_size", 14)
	_x_side_label.add_theme_color_override("font_color", Color("#f6c453"))
	stack.add_child(_x_side_label)

	var x_row := HBoxContainer.new()
	x_row.alignment = BoxContainer.ALIGNMENT_CENTER
	x_row.add_theme_constant_override("separation", 10)
	stack.add_child(x_row)
	for character in x_characters:
		x_row.add_child(_make_fighter_button(character, TournamentRunScript.SIDE_X))

	_o_side_label = Label.new()
	_o_side_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_o_side_label.add_theme_font_size_override("font_size", 14)
	_o_side_label.add_theme_color_override("font_color", Color("#88d6ff"))
	stack.add_child(_o_side_label)

	var o_row := HBoxContainer.new()
	o_row.alignment = BoxContainer.ALIGNMENT_CENTER
	o_row.add_theme_constant_override("separation", 10)
	stack.add_child(o_row)
	for character in o_characters:
		o_row.add_child(_make_fighter_button(character, TournamentRunScript.SIDE_O))

	# Кнопка возврата в главное меню: турнирный выбор бойца не должен быть тупиком.
	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(back_row)
	_back_button = Button.new()
	_back_button.focus_mode = Control.FOCUS_NONE
	_back_button.custom_minimum_size = Vector2(150, 40)
	_back_button.pressed.connect(func() -> void:
		closed.emit()
	)
	back_row.add_child(_back_button)


func _make_fighter_button(character, side: String) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150, 56)
	button.text = character.display_name if character != null else "?"
	button.pressed.connect(func() -> void:
		fighter_selected.emit(character, side)
	)
	_fighter_buttons.append(button)
	return button
