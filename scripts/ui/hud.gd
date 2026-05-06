class_name GameHUD
extends PanelContainer

## Компактный HUD партии: ход, активная доска, статус и restart.

signal restart_requested()
signal ability_requested()

const PLAYER1 := 1
const PLAYER2 := 2
const FREE_CHOICE := -1

var _turn_label: Label
var _fighter_label: Label
var _active_board_label: Label
var _status_label: Label
var _ability_button: Button
var _ability_status_label: Label
var _restart_button: Button


func _ready() -> void:
	_ensure_layout()
	reset_status()


func update_turn(player: int) -> void:
	_ensure_layout()
	_turn_label.text = "Ход: %s" % _player_label(player)


func update_character(character) -> void:
	_ensure_layout()
	if character == null:
		_fighter_label.text = "Боец: ?"
		return

	_fighter_label.text = "Боец: %s" % character.display_name
	_fighter_label.add_theme_color_override("font_color", character.color)


func update_active_board(active_board: int) -> void:
	_ensure_layout()
	if active_board == FREE_CHOICE:
		_active_board_label.text = "Доска: любая"
	else:
		_active_board_label.text = "Доска: %d" % (active_board + 1)


func update_ability(character, can_use: bool, targeting: bool) -> void:
	_ensure_layout()
	var ability_label := "Ability"
	if character != null:
		ability_label = _ability_label(character.ability_id)

	_ability_button.text = ability_label
	_ability_button.disabled = not can_use or targeting

	if targeting:
		_ability_status_label.text = "Выбери доску"
	elif can_use:
		_ability_status_label.text = "Ability готова"
	else:
		_ability_status_label.text = "Ability использована"


func show_ability_result(message: String) -> void:
	_ensure_layout()
	_ability_status_label.text = message


func show_winner(player: int) -> void:
	_ensure_layout()
	_status_label.text = "Победа %s" % _player_label(player)


func show_draw() -> void:
	_ensure_layout()
	_status_label.text = "Ничья"


func reset_status() -> void:
	_ensure_layout()
	_status_label.text = "Игра идёт"


func _ensure_layout() -> void:
	if _turn_label != null:
		return

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#10131b")
	style.border_color = Color("#2d3342")
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 5)
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)

	_turn_label = _make_label("Ход: X")
	row.add_child(_turn_label)

	_fighter_label = _make_label("Боец: ?")
	row.add_child(_fighter_label)

	_active_board_label = _make_label("Доска: любая")
	row.add_child(_active_board_label)

	_status_label = _make_label("Игра идёт")
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status_label)

	_ability_status_label = _make_label("Ability готова")
	row.add_child(_ability_status_label)

	_ability_button = Button.new()
	_ability_button.text = "Ability"
	_ability_button.focus_mode = Control.FOCUS_NONE
	_ability_button.pressed.connect(_on_ability_pressed)
	row.add_child(_ability_button)

	_restart_button = Button.new()
	_restart_button.text = "Restart"
	_restart_button.focus_mode = Control.FOCUS_NONE
	_restart_button.pressed.connect(_on_restart_pressed)
	row.add_child(_restart_button)


func _make_label(label_text: String) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("#f7f1de"))
	return label


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_ability_pressed() -> void:
	ability_requested.emit()


func _player_label(player: int) -> String:
	match player:
		PLAYER1:
			return "X"
		PLAYER2:
			return "O"
		_:
			return "?"


func _ability_label(ability_id: String) -> String:
	match ability_id:
		"redirect_target_board":
			return "Spear"
		"freeze_board":
			return "Freeze"
		_:
			return "Ability"
