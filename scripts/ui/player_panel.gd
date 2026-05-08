class_name PlayerPanel
extends PanelContainer

## Боковая панель игрока: портрет-placeholder, персонаж, символ и способность.

const PLAYER1 := 1
const PLAYER2 := 2

var _symbol_label: Label
var _portrait_label: Label
var _name_label: Label
var _role_label: Label
var _ability_label: Label
var _state_label: Label
var _last_character = null
var _last_symbol: String = "?"
var _last_active: bool = false
var _last_can_use_ability: bool = true
var _last_targeting: bool = false
var _last_ai_controlled: bool = false
var _accent_color: Color = Color("#f7f1de")


func _ready() -> void:
	_ensure_layout()
	_refresh_texts()
	_refresh_style()


func set_character(character, player_symbol: String) -> void:
	_ensure_layout()
	_last_character = character
	_last_symbol = player_symbol
	_symbol_label.text = player_symbol
	_portrait_label.text = player_symbol

	if character == null:
		_name_label.text = tr("UI_FIGHTER_UNKNOWN")
		_ability_label.text = tr("UI_ABILITY")
		_accent_color = Color("#f7f1de")
	else:
		_name_label.text = character.display_name
		_ability_label.text = _ability_label_for(character.ability_id)
		_accent_color = character.color

	_refresh_texts()
	_refresh_style()


func set_active(active: bool) -> void:
	_ensure_layout()
	_last_active = active
	_refresh_style()


func set_ability_state(can_use: bool, targeting: bool) -> void:
	_ensure_layout()
	_last_can_use_ability = can_use
	_last_targeting = targeting
	_refresh_texts()
	_refresh_style()


func set_ai_controlled(is_ai: bool) -> void:
	_ensure_layout()
	_last_ai_controlled = is_ai
	_refresh_texts()


func is_active_highlighted() -> bool:
	return _last_active


func is_ai_controlled() -> bool:
	return _last_ai_controlled


func get_ability_state_text() -> String:
	_ensure_layout()
	return _state_label.text


func get_character_text() -> String:
	_ensure_layout()
	return _name_label.text


func get_symbol_text() -> String:
	_ensure_layout()
	return _symbol_label.text


func get_accent_color() -> Color:
	return _accent_color


func refresh_texts() -> void:
	_ensure_layout()
	_refresh_texts()


func _ensure_layout() -> void:
	if _symbol_label != null:
		return

	custom_minimum_size = Vector2(96, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	margin.add_child(stack)

	_role_label = _make_label("")
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_role_label)

	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(64, 72)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(portrait)

	var portrait_margin := MarginContainer.new()
	portrait_margin.add_theme_constant_override("margin_left", 4)
	portrait_margin.add_theme_constant_override("margin_top", 4)
	portrait_margin.add_theme_constant_override("margin_right", 4)
	portrait_margin.add_theme_constant_override("margin_bottom", 4)
	portrait.add_child(portrait_margin)

	_portrait_label = Label.new()
	_portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_label.add_theme_font_size_override("font_size", 34)
	portrait_margin.add_child(_portrait_label)

	_symbol_label = _make_label("?")
	_symbol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_symbol_label.add_theme_font_size_override("font_size", 20)
	stack.add_child(_symbol_label)

	_name_label = _make_label(tr("UI_FIGHTER_UNKNOWN"))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_name_label)

	_ability_label = _make_label(tr("UI_ABILITY"))
	_ability_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_ability_label)

	_state_label = _make_label(tr("UI_ABILITY_READY"))
	_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state_label.add_theme_font_size_override("font_size", 10)
	stack.add_child(_state_label)


func _make_label(label_text: String) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#f7f1de"))
	return label


func _refresh_texts() -> void:
	_role_label.text = tr("UI_AI_PLAYER") if _last_ai_controlled else tr("UI_HUMAN_PLAYER")
	if _last_character == null:
		_name_label.text = tr("UI_FIGHTER_UNKNOWN")
		_ability_label.text = tr("UI_ABILITY")
	else:
		_name_label.text = _last_character.display_name
		_ability_label.text = _ability_label_for(_last_character.ability_id)

	if _last_targeting:
		_state_label.text = tr("UI_CHOOSE_BOARD")
	elif _last_can_use_ability:
		_state_label.text = tr("UI_ABILITY_READY")
	else:
		_state_label.text = tr("UI_ABILITY_USED")


func _refresh_style() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#151923") if _last_active else Color("#0d1017")
	panel_style.border_color = _accent_color if _last_active else Color("#252b38")
	panel_style.set_border_width_all(3 if _last_active else 1)
	panel_style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", panel_style)

	var portrait_parent := _portrait_label.get_parent().get_parent() as PanelContainer
	if portrait_parent != null:
		var portrait_style := StyleBoxFlat.new()
		portrait_style.bg_color = _accent_color.darkened(0.78)
		portrait_style.border_color = _accent_color
		portrait_style.set_border_width_all(2)
		portrait_style.set_corner_radius_all(0)
		portrait_parent.add_theme_stylebox_override("panel", portrait_style)

	var alpha := 1.0 if _last_active else 0.56
	modulate = Color(1, 1, 1, alpha)
	_portrait_label.add_theme_color_override("font_color", _accent_color)
	_symbol_label.add_theme_color_override("font_color", _accent_color)
	_name_label.add_theme_color_override("font_color", Color("#f7f1de"))
	_ability_label.add_theme_color_override("font_color", _accent_color)
	_state_label.add_theme_color_override("font_color", Color("#f7f1de"))


func _ability_label_for(ability_id: String) -> String:
	match ability_id:
		"redirect_target_board":
			return tr("ABILITY_SPEAR")
		"freeze_board":
			return tr("ABILITY_FREEZE")
		_:
			return tr("UI_ABILITY")
