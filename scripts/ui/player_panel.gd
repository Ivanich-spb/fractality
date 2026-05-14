class_name PlayerPanel
extends PanelContainer

## Боковая панель игрока: портрет-placeholder, персонаж, символ и способность.

signal ability_requested()

const PLAYER1 := 1
const PLAYER2 := 2

var _symbol_label: Label
var _portrait_texture: TextureRect
var _portrait_label: Label
var _name_label: Label
var _role_label: Label
var _ability_label: Label
var _ability_button: Button
var _state_label: Label
var _portrait_frame: PanelContainer
var _last_character = null
var _last_symbol: String = "?"
var _last_active: bool = false
var _last_can_use_ability: bool = true
var _last_targeting: bool = false
var _last_ability_interactive: bool = false
var _last_ai_controlled: bool = false
var _last_match_ended: bool = false
var _last_is_winner: bool = false
var _finisher_role: String = ""
var _finisher_kind: String = ""
var _accent_color: Color = Color("#f7f1de")
var _motion_tween: Tween = null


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
		_set_portrait_texture("")
	else:
		_name_label.text = character.display_name
		_ability_label.text = _ability_label_for(character.ability_id)
		_accent_color = character.color
		_set_portrait_texture(str(character.sprite_refs.get("portrait", "")))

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


func set_ability_interactive(enabled: bool) -> void:
	_ensure_layout()
	_last_ability_interactive = enabled
	_refresh_texts()


func set_result_state(is_winner: bool, match_ended: bool) -> void:
	_ensure_layout()
	_last_is_winner = is_winner
	_last_match_ended = match_ended
	_refresh_texts()
	_refresh_style()


func set_finisher_state(role: String, kind: String) -> void:
	_ensure_layout()
	_finisher_role = role
	_finisher_kind = kind
	_refresh_texts()
	_refresh_style()
	_play_finisher_motion()


func clear_finisher_state() -> void:
	_ensure_layout()
	_kill_motion_tween()
	_finisher_role = ""
	_finisher_kind = ""
	rotation = 0.0
	scale = Vector2.ONE
	_refresh_texts()
	_refresh_style()


func play_turn_pulse() -> void:
	_ensure_layout()
	if not is_inside_tree():
		return
	pivot_offset = size * 0.5
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.04, 1.04), 0.08)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12)


func is_active_highlighted() -> bool:
	return _last_active


func is_ai_controlled() -> bool:
	return _last_ai_controlled


func get_ability_state_text() -> String:
	_ensure_layout()
	return _state_label.text


func get_ability_button_text() -> String:
	_ensure_layout()
	return _ability_button.text


func is_ability_button_enabled() -> bool:
	_ensure_layout()
	return not _ability_button.disabled


func get_ability_tooltip_text() -> String:
	_ensure_layout()
	return _ability_button.tooltip_text


func request_ability_for_test() -> void:
	_on_ability_pressed()


func get_character_text() -> String:
	_ensure_layout()
	return _name_label.text


func get_symbol_text() -> String:
	_ensure_layout()
	return _symbol_label.text


func get_accent_color() -> Color:
	return _accent_color


func has_portrait_texture() -> bool:
	_ensure_layout()
	return _portrait_texture.texture != null and _portrait_texture.visible


func is_result_winner() -> bool:
	return _last_match_ended and _last_is_winner


func is_fractality_victim() -> bool:
	return _finisher_role == "loser" and _finisher_kind != "plain"


func get_finisher_state_text() -> String:
	_ensure_layout()
	return _state_label.text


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

	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(64, 72)
	_portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_portrait_frame)

	var portrait_margin := MarginContainer.new()
	portrait_margin.add_theme_constant_override("margin_left", 4)
	portrait_margin.add_theme_constant_override("margin_top", 4)
	portrait_margin.add_theme_constant_override("margin_right", 4)
	portrait_margin.add_theme_constant_override("margin_bottom", 4)
	_portrait_frame.add_child(portrait_margin)

	var portrait_stack := Control.new()
	portrait_stack.custom_minimum_size = Vector2(56, 64)
	portrait_margin.add_child(portrait_stack)

	_portrait_texture = TextureRect.new()
	_portrait_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_texture.visible = false
	portrait_stack.add_child(_portrait_texture)

	_portrait_label = Label.new()
	_portrait_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_label.add_theme_font_size_override("font_size", 34)
	portrait_stack.add_child(_portrait_label)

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

	_ability_button = Button.new()
	_ability_button.focus_mode = Control.FOCUS_NONE
	_ability_button.custom_minimum_size = Vector2(78, 22)
	_ability_button.add_theme_font_size_override("font_size", 9)
	_ability_button.pressed.connect(_on_ability_pressed)
	stack.add_child(_ability_button)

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
		_ability_button.text = tr("UI_ABILITY")
		_ability_button.tooltip_text = ""
	else:
		_name_label.text = _last_character.display_name
		_ability_label.text = _ability_label_for(_last_character.ability_id)
		_ability_button.text = _use_ability_label(_last_character.ability_id)
		_ability_button.tooltip_text = _ability_tooltip(_last_character.ability_id)
	_ability_button.disabled = _last_match_ended or _last_targeting \
		or not _last_can_use_ability or not _last_ability_interactive

	if _finisher_role == "winner" and _finisher_kind != "plain":
		_state_label.text = tr("UI_RESULT_FRACTALITY")
	elif _finisher_role == "loser":
		match _finisher_kind:
			"freeze":
				_state_label.text = tr("UI_FINISHER_FROZEN_SLIP")
			"spear":
				_state_label.text = tr("UI_FINISHER_HOOKED")
			_:
				_state_label.text = tr("UI_FINISHER_SAD")
	elif _last_match_ended:
		_state_label.text = tr("UI_RESULT_WINNER") if _last_is_winner else tr("UI_RESULT_ENDED")
	elif _last_targeting:
		_state_label.text = tr("UI_CHOOSE_BOARD")
	elif _last_can_use_ability:
		_state_label.text = tr("UI_ABILITY_READY")
	else:
		_state_label.text = tr("UI_ABILITY_USED")


func _refresh_style() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#181d29") if _last_active else Color("#0d1017")
	if _finisher_role == "loser" and _finisher_kind == "freeze":
		panel_style.bg_color = Color("#0b2630")
	elif _finisher_role == "loser" and _finisher_kind == "spear":
		panel_style.bg_color = Color("#2a140d")
	elif _finisher_role == "loser" and _finisher_kind == "plain":
		panel_style.bg_color = Color("#11141c")
	if _last_match_ended and _last_is_winner:
		panel_style.bg_color = _accent_color.darkened(0.82)
	panel_style.border_color = _accent_color if _last_active or _last_is_winner else Color("#252b38")
	panel_style.set_border_width_all(4 if _last_active or _last_is_winner else 1)
	panel_style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", panel_style)

	if _portrait_frame != null:
		var portrait_style := StyleBoxFlat.new()
		portrait_style.bg_color = _accent_color.darkened(0.78)
		portrait_style.border_color = _accent_color
		portrait_style.set_border_width_all(2)
		portrait_style.set_corner_radius_all(0)
		_portrait_frame.add_theme_stylebox_override("panel", portrait_style)

	var alpha := 1.0 if _last_active or _last_is_winner or not _finisher_role.is_empty() else 0.56
	modulate = Color(1, 1, 1, alpha)
	_portrait_label.add_theme_color_override("font_color", _accent_color)
	_symbol_label.add_theme_color_override("font_color", _accent_color)
	_name_label.add_theme_color_override("font_color", Color("#f7f1de"))
	_ability_label.add_theme_color_override("font_color", _accent_color)
	_state_label.add_theme_color_override("font_color", Color("#f7f1de"))


func _on_ability_pressed() -> void:
	if _ability_button.disabled:
		return
	ability_requested.emit()


func _ability_label_for(ability_id: String) -> String:
	match ability_id:
		"redirect_target_board":
			return tr("ABILITY_SPEAR")
		"freeze_board":
			return tr("ABILITY_FREEZE")
		_:
			return tr("UI_ABILITY")


func _use_ability_label(ability_id: String) -> String:
	return _format_translation("UI_USE_ABILITY", {
		"ability": _ability_label_for(ability_id),
	})


func _ability_tooltip(ability_id: String) -> String:
	match ability_id:
		"redirect_target_board":
			return tr("UI_ABILITY_SPEAR_TOOLTIP")
		"freeze_board":
			return tr("UI_ABILITY_FREEZE_TOOLTIP")
		_:
			return ""


func _format_translation(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text


func _set_portrait_texture(path: String) -> void:
	if path.is_empty() or (not ResourceLoader.exists(path) and not FileAccess.file_exists(path)):
		_portrait_texture.texture = null
		_portrait_texture.visible = false
		_portrait_label.visible = true
		return

	var texture := load(path) as Texture2D
	_portrait_texture.texture = texture
	_portrait_texture.visible = texture != null
	_portrait_label.visible = texture == null


func _play_finisher_motion() -> void:
	_kill_motion_tween()
	if not is_inside_tree():
		return
	pivot_offset = size * 0.5
	if _finisher_role == "winner" and _finisher_kind != "plain":
		_motion_tween = create_tween()
		_motion_tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.12)
		_motion_tween.tween_property(self, "scale", Vector2.ONE, 0.18)
	elif _finisher_role == "loser" and _finisher_kind == "freeze":
		_motion_tween = create_tween()
		_motion_tween.tween_property(self, "rotation", deg_to_rad(-5.0), 0.10)
		_motion_tween.tween_property(self, "rotation", deg_to_rad(7.0), 0.12)
		_motion_tween.tween_property(self, "rotation", deg_to_rad(-9.0), 0.12)
	elif _finisher_role == "loser" and _finisher_kind == "spear":
		_motion_tween = create_tween()
		_motion_tween.tween_property(self, "rotation", deg_to_rad(-3.0), 0.08)
		_motion_tween.parallel().tween_property(self, "scale", Vector2(1.03, 1.03), 0.08)
		_motion_tween.tween_property(self, "rotation", deg_to_rad(2.5), 0.10)
		_motion_tween.parallel().tween_property(self, "scale", Vector2(0.98, 0.98), 0.10)
		_motion_tween.tween_property(self, "rotation", 0.0, 0.10)
		_motion_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.10)


func _kill_motion_tween() -> void:
	if _motion_tween != null and is_instance_valid(_motion_tween):
		_motion_tween.kill()
	_motion_tween = null
