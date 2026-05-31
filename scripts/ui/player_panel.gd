class_name PlayerPanel
extends PanelContainer

## Боковая панель игрока: крупный portrait/sprite, имя и кнопка способности.

signal ability_requested()

const SpriteStripPlayerScript := preload("res://scripts/ui/sprite_strip_player.gd")
const PLAYER_STRIP_FPS := 2.0
## Нормализация портрета: видимый кот приводится к единой высоте/baseline,
## чтобы спрайты с разным масштабом внутри кадра не «прыгали» по размеру.
const PORTRAIT_AREA := 148.0
const TARGET_CAT_HEIGHT := 130.0
const PORTRAIT_BASELINE_PAD := 6.0
var _symbol_label: Label
var _portrait_texture: TextureRect
var _portrait_strip
var _portrait_label: Label
var _name_label: Label
var _ability_button: Button
var _portrait_frame: PanelContainer
var _impact_overlay: ColorRect
var _last_character = null
var _last_active: bool = false
var _last_can_use_ability: bool = true
var _last_targeting: bool = false
var _last_ability_interactive: bool = false
var _last_ai_controlled: bool = false
var _last_match_ended: bool = false
var _last_is_winner: bool = false
var _last_draw: bool = false
var _last_menu_preview: bool = false
var _finisher_role: String = ""
var _finisher_kind: String = ""
var _accent_color: Color = Color("#f7f1de")
var _state_text: String = ""
var _motion_tween: Tween = null
## Правый игрок (символ O) зеркалится, чтобы смотреть к центру/доске.
var _sprite_flipped: bool = false


func _ready() -> void:
	_ensure_layout()
	_refresh_texts()
	_refresh_style()


func set_character(character, player_symbol: String) -> void:
	_ensure_layout()
	_last_character = character
	_symbol_label.text = player_symbol
	_portrait_label.text = player_symbol
	# O — правая сторона versus-layout: зеркалим, чтобы боец смотрел к доске.
	_sprite_flipped = player_symbol == "O"
	_apply_sprite_flip()

	if character == null:
		_name_label.text = tr("UI_FIGHTER_UNKNOWN")
		_ability_button.text = tr("UI_ABILITY")
		_accent_color = Color("#f7f1de")
		_set_portrait_texture("")
	else:
		_name_label.text = character.display_name
		_accent_color = character.color

	_refresh_texts()
	_refresh_style()
	_refresh_sprite_state()


func set_active(active: bool) -> void:
	_ensure_layout()
	_last_active = active
	_refresh_style()
	_refresh_sprite_state()


func set_ability_state(can_use: bool, targeting: bool) -> void:
	_ensure_layout()
	_last_can_use_ability = can_use
	_last_targeting = targeting
	_refresh_texts()
	_refresh_style()
	_refresh_sprite_state()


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
	_refresh_sprite_state()


func set_draw_state(is_draw: bool) -> void:
	_ensure_layout()
	_last_draw = is_draw
	_refresh_texts()
	_refresh_style()
	_refresh_sprite_state()


func set_menu_preview_mode(enabled: bool) -> void:
	_ensure_layout()
	_last_menu_preview = enabled
	_refresh_style()
	_refresh_sprite_state()


func set_finisher_state(role: String, kind: String) -> void:
	_ensure_layout()
	_finisher_role = role
	_finisher_kind = kind
	_refresh_texts()
	_refresh_style()
	_refresh_sprite_state()
	_play_finisher_motion()


func clear_finisher_state() -> void:
	_ensure_layout()
	_kill_motion_tween()
	_finisher_role = ""
	_finisher_kind = ""
	rotation = 0.0
	scale = Vector2.ONE
	if _portrait_frame != null:
		_portrait_frame.rotation = 0.0
		_portrait_frame.scale = Vector2.ONE
	if _impact_overlay != null:
		_impact_overlay.color.a = 0.0
	_refresh_texts()
	_refresh_style()
	_refresh_sprite_state()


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
	return _state_text


func get_ability_button_text() -> String:
	_ensure_layout()
	return _ability_button.text


func is_ability_button_enabled() -> bool:
	_ensure_layout()
	return not _ability_button.disabled


func get_ability_tooltip_text() -> String:
	_ensure_layout()
	return _ability_button.tooltip_text


func get_ability_button_font_color_for_test() -> Color:
	_ensure_layout()
	return _ability_button.get_theme_color("font_disabled_color") \
		if _ability_button.disabled else _ability_button.get_theme_color("font_color")


func is_symbol_visible_for_test() -> bool:
	_ensure_layout()
	return _symbol_label.visible


func is_state_label_visible_for_test() -> bool:
	return false


func is_role_label_visible_for_test() -> bool:
	return false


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


func has_animated_sprite() -> bool:
	_ensure_layout()
	return _portrait_strip != null and _portrait_strip.is_using_strip()


func get_sprite_state_key_for_test() -> String:
	return _sprite_state_key()


func get_active_sprite_path_for_test() -> String:
	_ensure_layout()
	return _portrait_strip.strip_path if has_animated_sprite() else ""


func get_active_sprite_fps_for_test() -> float:
	_ensure_layout()
	return _portrait_strip.get_fps_for_test() if has_animated_sprite() else 0.0


func is_result_winner() -> bool:
	return _last_match_ended and _last_is_winner


func is_fractality_victim() -> bool:
	return _finisher_role == "loser" and _finisher_kind != "plain"


func get_finisher_state_text() -> String:
	_ensure_layout()
	return _state_text


func refresh_texts() -> void:
	_ensure_layout()
	_refresh_texts()


func _ensure_layout() -> void:
	if _name_label != null:
		return

	custom_minimum_size = Vector2(154, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 5)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_right", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 7)
	margin.add_child(stack)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(148, 148)
	_portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_portrait_frame)

	var portrait_margin := MarginContainer.new()
	portrait_margin.add_theme_constant_override("margin_left", 0)
	portrait_margin.add_theme_constant_override("margin_top", 0)
	portrait_margin.add_theme_constant_override("margin_right", 0)
	portrait_margin.add_theme_constant_override("margin_bottom", 0)
	_portrait_frame.add_child(portrait_margin)

	var portrait_stack := Control.new()
	portrait_stack.custom_minimum_size = Vector2(148, 148)
	# Нормализованный спрайт может выходить за рамку портрета — обрезаем лишнее.
	portrait_stack.clip_contents = true
	portrait_margin.add_child(portrait_stack)

	_portrait_texture = TextureRect.new()
	_portrait_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_texture.visible = false
	portrait_stack.add_child(_portrait_texture)

	_portrait_strip = SpriteStripPlayerScript.new()
	_portrait_strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_strip.visible = false
	portrait_stack.add_child(_portrait_strip)

	_portrait_label = Label.new()
	_portrait_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_label.add_theme_font_size_override("font_size", 34)
	portrait_stack.add_child(_portrait_label)

	_impact_overlay = ColorRect.new()
	_impact_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_impact_overlay.color = Color(1, 1, 1, 0.0)
	_impact_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_stack.add_child(_impact_overlay)

	_symbol_label = _make_label("?")
	_symbol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_symbol_label.add_theme_font_size_override("font_size", 20)
	_symbol_label.visible = false
	stack.add_child(_symbol_label)

	_name_label = _make_label(tr("UI_FIGHTER_UNKNOWN"))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.add_theme_font_size_override("font_size", 15)
	stack.add_child(_name_label)

	_ability_button = Button.new()
	_ability_button.focus_mode = Control.FOCUS_NONE
	_ability_button.custom_minimum_size = Vector2(112, 30)
	_ability_button.add_theme_font_size_override("font_size", 14)
	_ability_button.pressed.connect(_on_ability_pressed)
	stack.add_child(_ability_button)


func _make_label(label_text: String) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#f7f1de"))
	return label


func _refresh_texts() -> void:
	if _last_character == null:
		_name_label.text = tr("UI_FIGHTER_UNKNOWN")
		_ability_button.text = tr("UI_ABILITY")
		_ability_button.tooltip_text = ""
	else:
		_name_label.text = _last_character.display_name
		_ability_button.text = _ability_label_for(_last_character.ability_id)
		_ability_button.tooltip_text = _ability_tooltip(_last_character.ability_id)
	_ability_button.disabled = _last_match_ended or _last_targeting \
		or not _last_can_use_ability or not _last_ability_interactive
	_refresh_ability_button_style()

	if _finisher_role == "winner" and _finisher_kind != "plain":
		_state_text = tr("UI_RESULT_FRACTALITY")
	elif _finisher_role == "loser":
		match _finisher_kind:
			"freeze":
				_state_text = tr("UI_FINISHER_FROZEN_SLIP")
			"spear":
				_state_text = tr("UI_FINISHER_HOOKED")
			"lightning":
				_state_text = tr("UI_FINISHER_SHOCKED")
			"soul":
				_state_text = tr("UI_FINISHER_SOUL_DRAINED")
			_:
				_state_text = tr("UI_FINISHER_SAD")
	elif _last_match_ended:
		_state_text = tr("UI_RESULT_WINNER") if _last_is_winner else tr("UI_RESULT_ENDED")
	elif _last_targeting:
		_state_text = tr("UI_CHOOSE_BOARD")
	elif _last_can_use_ability:
		_state_text = tr("UI_ABILITY_READY")
	else:
		_state_text = tr("UI_ABILITY_USED")


func _refresh_style() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#181d29") if _last_active else Color("#0d1017")
	if _finisher_role == "loser" and _finisher_kind == "freeze":
		panel_style.bg_color = Color("#0b2630")
	elif _finisher_role == "loser" and _finisher_kind == "spear":
		panel_style.bg_color = Color("#2a140d")
	elif _finisher_role == "loser" and _finisher_kind == "lightning":
		panel_style.bg_color = Color("#182126")
	elif _finisher_role == "loser" and _finisher_kind == "soul":
		panel_style.bg_color = Color("#102019")
	elif _finisher_role == "loser" and _finisher_kind == "plain":
		panel_style.bg_color = Color("#11141c")
	if _last_match_ended and _last_is_winner:
		panel_style.bg_color = Color("#10141d")
	panel_style.border_color = Color("#252b38")
	panel_style.set_border_width_all(0)
	panel_style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", panel_style)

	if _portrait_frame != null:
		var portrait_style := StyleBoxFlat.new()
		portrait_style.bg_color = Color.TRANSPARENT
		portrait_style.border_color = Color.TRANSPARENT
		portrait_style.set_border_width_all(0)
		portrait_style.set_corner_radius_all(0)
		_portrait_frame.add_theme_stylebox_override("panel", portrait_style)

	var alpha := 1.0 if _last_menu_preview or _last_active or _last_is_winner \
		or not _finisher_role.is_empty() else 0.58
	modulate = Color(1, 1, 1, alpha)
	_portrait_label.add_theme_color_override("font_color", _accent_color)
	_symbol_label.add_theme_color_override("font_color", _accent_color)
	_name_label.add_theme_color_override("font_color", Color("#f7f1de"))
	_refresh_ability_button_style()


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
		"clear_horizontal_line":
			return tr("ABILITY_LIGHTNING")
		"erase_symbol":
			return tr("ABILITY_SOUL_ERASE")
		_:
			return tr("UI_ABILITY")


func _ability_tooltip(ability_id: String) -> String:
	match ability_id:
		"redirect_target_board":
			return tr("UI_ABILITY_SPEAR_TOOLTIP")
		"freeze_board":
			return tr("UI_ABILITY_FREEZE_TOOLTIP")
		"clear_horizontal_line":
			return tr("UI_ABILITY_LIGHTNING_TOOLTIP")
		"erase_symbol":
			return tr("UI_ABILITY_SOUL_TOOLTIP")
		_:
			return ""


func _refresh_ability_button_style() -> void:
	if _ability_button == null:
		return
	var ready_color := _accent_color
	var spent_color := Color("#6e7480")
	var text_color := ready_color if _last_can_use_ability and not _last_match_ended else spent_color

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color.TRANSPARENT
	normal.border_color = Color.TRANSPARENT
	normal.set_border_width_all(0)
	normal.set_corner_radius_all(0)

	var hover := normal.duplicate()
	hover.bg_color = Color(ready_color.r, ready_color.g, ready_color.b, 0.12)

	var pressed := normal.duplicate()
	pressed.bg_color = Color(ready_color.r, ready_color.g, ready_color.b, 0.18)

	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color.TRANSPARENT
	disabled.border_color = Color.TRANSPARENT
	disabled.set_border_width_all(0)
	disabled.set_corner_radius_all(0)

	_ability_button.add_theme_stylebox_override("normal", normal)
	_ability_button.add_theme_stylebox_override("hover", hover)
	_ability_button.add_theme_stylebox_override("pressed", pressed)
	_ability_button.add_theme_stylebox_override("disabled", disabled)
	_ability_button.add_theme_color_override("font_color", text_color)
	_ability_button.add_theme_color_override("font_hover_color", ready_color.lightened(0.22))
	_ability_button.add_theme_color_override("font_pressed_color", ready_color.darkened(0.12))
	_ability_button.add_theme_color_override("font_disabled_color", text_color)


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


func get_sprite_flip_for_test() -> bool:
	_ensure_layout()
	return _portrait_strip.flip_h


## Зеркалит спрайт/портрет по стороне игрока (flip_h сохраняется при load_strip).
func _apply_sprite_flip() -> void:
	if _portrait_strip != null:
		_portrait_strip.flip_h = _sprite_flipped
	if _portrait_texture != null:
		_portrait_texture.flip_h = _sprite_flipped


func _refresh_sprite_state() -> void:
	_ensure_layout()
	_apply_sprite_flip()
	if _last_character == null:
		_portrait_strip.clear_strip()
		_set_portrait_texture("")
		return

	for state_key: String in _sprite_state_candidates():
		var path := str(_last_character.sprite_refs.get(state_key, ""))
		if _portrait_strip.load_strip(path, Vector2i(96, 96), 4, PLAYER_STRIP_FPS, true):
			_portrait_texture.visible = false
			_portrait_label.visible = false
			_normalize_portrait_strip()
			return

	_portrait_strip.clear_strip()
	_set_portrait_texture(str(_last_character.sprite_refs.get("portrait", "")))


## Подгоняет геометрию strip так, чтобы видимый кот имел единую высоту и стоял
## на одном baseline — независимо от того, как крупно он нарисован в кадре.
## По X центрируем по центру кадра (симметрично), чтобы flip_h не сдвигал кота.
func _normalize_portrait_strip() -> void:
	var content: Rect2i = _portrait_strip.get_first_frame_content_rect()
	var frame_h := float(_portrait_strip.frame_size.y)
	if frame_h <= 0.0 or content.size.y <= 0:
		_portrait_strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var scale_px := TARGET_CAT_HEIGHT * frame_h / float(content.size.y)
	var bottom_in_frame := float(content.position.y + content.size.y)
	_portrait_strip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_portrait_strip.size = Vector2(scale_px, scale_px)
	_portrait_strip.position = Vector2(
		(PORTRAIT_AREA - scale_px) / 2.0,
		(PORTRAIT_AREA - PORTRAIT_BASELINE_PAD) - (bottom_in_frame / frame_h) * scale_px)


func get_visible_cat_height_for_test() -> float:
	_ensure_layout()
	var content: Rect2i = _portrait_strip.get_first_frame_content_rect()
	var frame_h := float(_portrait_strip.frame_size.y)
	if frame_h <= 0.0:
		return 0.0
	return (float(content.size.y) / frame_h) * _portrait_strip.size.y


func _sprite_state_key() -> String:
	if _finisher_role == "winner":
		return "win_fractality" if _finisher_kind != "plain" else "win_plain"
	if _last_draw:
		return "draw"
	if _last_menu_preview:
		return "menu_preview"
	if _finisher_role == "loser" or (_last_match_ended and not _last_is_winner):
		if _finisher_kind == "spear":
			return "status_pulled"
		if _finisher_kind == "freeze":
			return "status_frozen"
		if _finisher_kind == "lightning":
			return "status_shocked"
		if _finisher_kind == "soul":
			return "status_soul_drained"
		return "lose_plain"
	if _last_match_ended and _last_is_winner:
		return "win_plain"
	if _last_targeting:
		return "ability_start"
	if _last_active:
		return "active_turn"
	return "idle"


func _sprite_state_candidates() -> Array[String]:
	var primary := _sprite_state_key()
	var result: Array[String] = []
	match primary:
		"menu_preview":
			result = ["menu_preview", "select_preview", "active_turn", "idle"]
		"win_fractality":
			result = ["win_fractality", "win_plain", "active_turn", "idle"]
		"status_burned":
			result = ["status_burned", "lose_fractality_victim", "hurt", "lose_plain", "idle"]
		"status_pulled":
			result = ["status_pulled", "status_burned", "lose_fractality_victim", "hurt", "lose_plain", "idle"]
		"status_frozen":
			result = ["status_frozen", "lose_fractality_victim", "hurt", "lose_plain", "idle"]
		"status_shocked":
			result = ["status_shocked", "lose_fractality_victim", "hurt", "lose_plain", "idle"]
		"status_soul_drained":
			result = ["status_soul_drained", "lose_fractality_victim", "hurt", "lose_plain", "idle"]
		"draw":
			result = ["draw", "idle"]
		_:
			if primary != "idle":
				result = [primary, "idle"]
			else:
				result = ["idle"]
	return result


## Многофазная in-panel расправа (~3 с): винер кастует в своей панели, жертва
## получает эффект в своей. Рамку/панель не вращаем: действие должно читаться
## через dedicated sprite-state, а не через поломанный layout.
func _play_finisher_motion() -> void:
	_kill_motion_tween()
	if not is_inside_tree():
		return
	_reset_finisher_transforms()
	if _finisher_role == "winner":
		_play_winner_motion()
	elif _finisher_role == "loser":
		_play_loser_motion()


func _reset_finisher_transforms() -> void:
	pivot_offset = size * 0.5
	scale = Vector2.ONE
	rotation = 0.0
	if _portrait_frame != null:
		_portrait_frame.pivot_offset = _portrait_frame.size * 0.5
		_portrait_frame.rotation = 0.0
		_portrait_frame.scale = Vector2.ONE
	if _impact_overlay != null:
		_impact_overlay.color.a = 0.0


func _play_winner_motion() -> void:
	_motion_tween = create_tween()
	if _finisher_kind == "plain":
		# Скромное торжество для обычной победы (провал Fractality).
		_motion_tween.tween_property(self, "scale", Vector2(1.05, 1.05), 0.14)
		_motion_tween.tween_property(self, "scale", Vector2.ONE, 0.2)
		return
	if _portrait_frame == null:
		return
	# Замах → каст-вспышка лапы → удержание.
	_motion_tween.tween_property(_portrait_frame, "scale", Vector2(1.05, 1.05), 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_motion_tween.parallel().tween_property(self, "scale", Vector2(1.03, 1.03), 0.5)
	_motion_tween.tween_property(_portrait_frame, "scale", Vector2(1.1, 1.1), 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _impact_overlay != null:
		_impact_overlay.color = Color(1, 1, 1, 0.0)
		_motion_tween.parallel().tween_property(_impact_overlay, "color:a", 0.85, 0.12)
		_motion_tween.tween_property(_impact_overlay, "color:a", 0.0, 0.45)
	_motion_tween.tween_property(_portrait_frame, "scale", Vector2(1.02, 1.02), 0.35) \
		.set_trans(Tween.TRANS_SINE)
	_motion_tween.tween_interval(2.0)


func _play_loser_motion() -> void:
	_motion_tween = create_tween()
	if _portrait_frame == null:
		return
	if _finisher_kind == "plain":
		# «Грустно умывается»: лёгкий pulse без поворота карточки.
		_motion_tween.tween_property(_portrait_frame, "scale", Vector2(0.96, 0.96), 0.45) \
			.set_trans(Tween.TRANS_SINE)
		_motion_tween.tween_property(_portrait_frame, "scale", Vector2.ONE, 0.45)
		return
	# Фаза 1 — brace. Без rotation: визуал жертвы должен идти из sprite-state.
	_motion_tween.tween_property(_portrait_frame, "scale", Vector2(0.98, 0.98), 0.35)
	# Фаза 2 — impact: локальная вспышка под тип финишера.
	var flash := _finisher_flash_color()
	if _impact_overlay != null:
		_impact_overlay.color = Color(flash.r, flash.g, flash.b, 0.0)
		_motion_tween.parallel().tween_property(_impact_overlay, "color:a", 0.7, 0.12)
	if _impact_overlay != null:
		_motion_tween.tween_property(_impact_overlay, "color:a", 0.25, 0.25)
	# Фаза 3 — удержание victim-state.
	_motion_tween.tween_property(_portrait_frame, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_SINE)
	_motion_tween.tween_interval(1.55)


func _finisher_flash_color() -> Color:
	match _finisher_kind:
		"freeze":
			return Color("#6ad9ff")
		"lightning":
			return Color("#ffe760")
		"soul":
			return Color("#39ff9b")
		_:
			return Color("#ff7820")


func has_finisher_motion_for_test() -> bool:
	return _motion_tween != null and is_instance_valid(_motion_tween)


func _kill_motion_tween() -> void:
	if _motion_tween != null and is_instance_valid(_motion_tween):
		_motion_tween.kill()
	_motion_tween = null
