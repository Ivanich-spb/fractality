class_name ResultOverlay
extends PanelContainer

signal restart_requested()
signal menu_requested()
signal tournament_continue_requested()
signal tournament_quit_requested()

const EMPTY := 0

var profile_store: Node  # nullable; если null — автолоад /root/ProfileStore.
var show_pve_stats: bool = false

var tournament_label_key: String = ""
var tournament_label_values: Dictionary = {}
var tournament_action_continue_key: String = ""
var tournament_action_quit_key: String = ""

var _title_label: Label
var _body_label: Label
var _wins_inline_label: Label
var _restart_button: Button
var _menu_button: Button
var _game_state: Node
var _fractality_success: bool = false


func _ready() -> void:
	_ensure_layout()
	hide_result()


func show_result(game_state: Node, fractality_success: bool) -> void:
	_ensure_layout()
	_game_state = game_state
	_fractality_success = fractality_success
	visible = true
	refresh_texts()


func hide_result() -> void:
	_ensure_layout()
	visible = false


func refresh_texts() -> void:
	_ensure_layout()
	var in_tournament: bool = not tournament_label_key.is_empty()
	if in_tournament:
		_restart_button.text = tr(tournament_action_continue_key)
		_menu_button.text = tr(tournament_action_quit_key)
	else:
		_restart_button.text = tr("UI_RESTART")
		_menu_button.text = tr("UI_MENU")
	_body_label.text = "" if in_tournament else tr("UI_RESULT_NEXT_ACTION")
	if _game_state == null:
		_title_label.text = "" if not in_tournament else _format_translation(
			tournament_label_key, tournament_label_values)
		_refresh_wins_inline()
		return

	if in_tournament:
		_title_label.text = _format_translation(tournament_label_key,
			tournament_label_values)
	elif _game_state.game_won_by != EMPTY:
		var character = _game_state.get_character_for_player(_game_state.game_won_by)
		var key := "UI_FRACTALITY_PAYOFF" if _fractality_success else "UI_FRACTALITY_PLAIN_WIN"
		_title_label.text = _format_translation(key, {
			"name": _character_display_name(character),
		})
	else:
		_title_label.text = tr("UI_RESULT_CONTINUE")

	_refresh_wins_inline()


func is_showing() -> bool:
	return visible


func get_title_for_test() -> String:
	_ensure_layout()
	return _title_label.text


func request_restart_for_test() -> void:
	_ensure_layout()
	_restart_button.pressed.emit()


func request_menu_for_test() -> void:
	_ensure_layout()
	_menu_button.pressed.emit()


func _ensure_layout() -> void:
	if _title_label != null:
		return

	visible = false
	z_index = 1000
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var overlay_style := StyleBoxFlat.new()
	# Лёгкое затемнение: боковые котики-бойцы остаются видны рядом с меню.
	overlay_style.bg_color = Color(0.02, 0.025, 0.035, 0.40)
	overlay_style.border_color = Color("#f6c453")
	overlay_style.set_border_width_all(0)
	overlay_style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", overlay_style)

	var center := CenterContainer.new()
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(330, 132)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#10131b")
	panel_style.border_color = Color("#f6c453")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 8)
	margin.add_child(stack)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	stack.add_child(_title_label)

	_body_label = Label.new()
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_label.add_theme_font_size_override("font_size", 11)
	_body_label.add_theme_color_override("font_color", Color("#b9c0d0"))
	stack.add_child(_body_label)

	_wins_inline_label = Label.new()
	_wins_inline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wins_inline_label.add_theme_font_size_override("font_size", 12)
	_wins_inline_label.add_theme_color_override("font_color", Color("#f6c453"))
	_wins_inline_label.visible = false
	stack.add_child(_wins_inline_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 8)
	stack.add_child(actions)

	_restart_button = Button.new()
	_restart_button.focus_mode = Control.FOCUS_NONE
	_restart_button.custom_minimum_size = Vector2(86, 28)
	_restart_button.pressed.connect(func() -> void:
		if tournament_label_key.is_empty():
			restart_requested.emit()
		else:
			tournament_continue_requested.emit()
	)
	actions.add_child(_restart_button)

	_menu_button = Button.new()
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.custom_minimum_size = Vector2(72, 28)
	_menu_button.pressed.connect(func() -> void:
		if tournament_label_key.is_empty():
			menu_requested.emit()
		else:
			tournament_quit_requested.emit()
	)
	actions.add_child(_menu_button)


func get_wins_inline_for_test() -> String:
	_ensure_layout()
	return _wins_inline_label.text


func _refresh_wins_inline() -> void:
	if _wins_inline_label == null:
		return
	if not show_pve_stats:
		_wins_inline_label.text = ""
		_wins_inline_label.visible = false
		return
	var store: Node = profile_store
	if store == null:
		store = get_node_or_null("/root/ProfileStore")
	if store == null:
		_wins_inline_label.text = ""
		_wins_inline_label.visible = false
		return
	var wins: int = int(store.get_value("stats", "wins", 0))
	_wins_inline_label.visible = true
	_wins_inline_label.text = _format_translation("STATS_RESULT_WINS_INLINE",
		{"wins": wins})


func _character_display_name(character) -> String:
	return "?" if character == null else character.display_name


func _format_translation(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text


func get_continue_button_text_for_test() -> String:
	_ensure_layout()
	return _restart_button.text


func get_quit_button_text_for_test() -> String:
	_ensure_layout()
	return _menu_button.text


func request_tournament_continue_for_test() -> void:
	_ensure_layout()
	_restart_button.pressed.emit()


func request_tournament_quit_for_test() -> void:
	_ensure_layout()
	_menu_button.pressed.emit()
