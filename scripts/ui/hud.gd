class_name GameHUD
extends PanelContainer

## Нижняя панель партии: короткий статус и основные действия.

signal restart_requested()
signal ability_requested()
signal language_selected(locale: String)
signal menu_requested()

const PLAYER1 := 1
const PLAYER2 := 2
const FREE_CHOICE := -1
const MatchAudioBridgeScript := preload("res://scripts/ui/match_audio_bridge.gd")

var _status_label: Label
var _language_select: OptionButton
var _menu_button: Button
var _restart_button: Button
var _music_button: Button
var _action_bar: HBoxContainer
var _audio = MatchAudioBridgeScript.new()
var _last_player: int = PLAYER1
var _last_character = null
var _last_active_board: int = FREE_CHOICE
var _last_can_use_ability: bool = true
var _last_targeting: bool = false
var _last_status_key: String = "UI_HINT_PLACE_MARK"
var _last_status_values: Dictionary = {}
var _last_status_player: int = 0
var _last_ability_result_id: String = ""
var _last_ability_result_board: int = -1


func _ready() -> void:
	_ensure_layout()
	refresh_language_options("en")
	reset_status()
	_update_music_button()


func _on_music_toggle_pressed() -> void:
	_audio.set_music_enabled(self, not _audio.is_music_enabled(self))
	_update_music_button()


func _update_music_button() -> void:
	if _music_button == null:
		return
	_music_button.text = tr("UI_MUSIC_ON") if _audio.is_music_enabled(self) else tr("UI_MUSIC_OFF")


func update_turn(player: int) -> void:
	_last_player = player


func update_character(character) -> void:
	_ensure_layout()
	_last_character = character


func update_active_board(active_board: int) -> void:
	_last_active_board = active_board


func update_ability(character, can_use: bool, targeting: bool) -> void:
	_ensure_layout()
	_last_character = character
	_last_can_use_ability = can_use
	_last_targeting = targeting


func show_ability_result(ability_id: String, target_board_idx: int) -> void:
	_ensure_layout()
	_last_ability_result_id = ability_id
	_last_ability_result_board = target_board_idx
	var key := "UI_ABILITY_RESULT"
	if ability_id == "redirect_target_board":
		key = "UI_ABILITY_SPEAR_RESULT"
	elif ability_id == "clear_horizontal_line":
		key = "UI_ABILITY_LIGHTNING_RESULT"
	elif ability_id == "erase_symbol":
		key = "UI_ABILITY_SOUL_RESULT"
	show_hint(key, {
		"ability": _ability_label(ability_id),
		"board": str(target_board_idx + 1),
	})


func show_winner(player: int) -> void:
	_ensure_layout()
	_last_status_key = "UI_WIN_RESULT"
	_last_status_values = {"player": _player_label(player)}
	_last_status_player = player
	_status_label.text = _format_translation("UI_WIN_RESULT", {"player": _player_label(player)})


func show_draw() -> void:
	_ensure_layout()
	_last_status_key = "UI_DRAW_SCENE_MILK"
	_last_status_values = {}
	_last_status_player = 0
	_status_label.text = tr("UI_DRAW_SCENE_MILK")


func reset_status() -> void:
	show_hint("UI_HINT_PLACE_MARK")


func show_hint(key: String, values: Dictionary = {}) -> void:
	_ensure_layout()
	_last_status_key = key
	_last_status_values = values.duplicate()
	_last_status_player = 0
	_status_label.text = _format_translation(key, values)


func refresh_texts() -> void:
	_menu_button.text = tr("UI_MENU")
	_restart_button.text = tr("UI_RESTART")
	_update_music_button()
	_language_select.set_item_text(0, tr("LANG_EN"))
	_language_select.set_item_text(1, tr("LANG_RU"))

	if _last_ability_result_board >= 0:
		show_ability_result(_last_ability_result_id, _last_ability_result_board)
	else:
		update_ability(_last_character, _last_can_use_ability, _last_targeting)

	match _last_status_key:
		"UI_WIN_RESULT":
			show_winner(_last_status_player)
		"UI_DRAW_SCENE_MILK":
			show_draw()
		_:
			show_hint(_last_status_key, _last_status_values)


func refresh_language_options(locale: String) -> void:
	_ensure_layout()
	var target_idx := 0
	for i: int in _language_select.item_count:
		if _language_select.get_item_metadata(i) == locale:
			target_idx = i
			break
	_language_select.select(target_idx)


func select_language(locale: String) -> bool:
	_ensure_layout()
	if not _set_locale(locale):
		return false
	refresh_language_options(locale)
	refresh_texts()
	language_selected.emit(locale)
	return true


func get_restart_text() -> String:
	_ensure_layout()
	return _restart_button.text


func get_menu_text() -> String:
	_ensure_layout()
	return _menu_button.text


func get_language_code() -> String:
	_ensure_layout()
	return str(_language_select.get_selected_metadata())


func get_status_text() -> String:
	_ensure_layout()
	return _status_label.text


func get_ability_status_text() -> String:
	_ensure_layout()
	return _status_label.text


func get_ability_button_text() -> String:
	return ""


func get_ability_tooltip_text() -> String:
	return ""


func has_ability_button_for_test() -> bool:
	return false


func has_bottom_action_bar() -> bool:
	return _action_bar != null and _action_bar.name == "BottomActionBar"


func request_menu_for_test() -> void:
	_on_menu_pressed()


func request_music_toggle_for_test() -> void:
	_on_music_toggle_pressed()


func get_music_button_text_for_test() -> String:
	_ensure_layout()
	return "" if _music_button == null else _music_button.text


func request_ability_for_test() -> void:
	pass


func _ensure_layout() -> void:
	if _status_label != null:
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

	_action_bar = HBoxContainer.new()
	_action_bar.name = "BottomActionBar"
	_action_bar.add_theme_constant_override("separation", 8)
	margin.add_child(_action_bar)

	_status_label = _make_label(tr("UI_HINT_PLACE_MARK"))
	_status_label.name = "MatchStatus"
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_bar.add_child(_status_label)

	_language_select = OptionButton.new()
	_language_select.focus_mode = Control.FOCUS_NONE
	_language_select.custom_minimum_size = Vector2(58, 30)
	_language_select.add_theme_font_size_override("font_size", 12)
	_language_select.add_item(tr("LANG_EN"))
	_language_select.set_item_metadata(0, "en")
	_language_select.add_item(tr("LANG_RU"))
	_language_select.set_item_metadata(1, "ru")
	_language_select.item_selected.connect(_on_language_item_selected)
	_action_bar.add_child(_language_select)

	_menu_button = Button.new()
	_menu_button.text = tr("UI_MENU")
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.custom_minimum_size = Vector2(62, 30)
	_menu_button.add_theme_font_size_override("font_size", 12)
	_menu_button.pressed.connect(_on_menu_pressed)
	_action_bar.add_child(_menu_button)

	_restart_button = Button.new()
	_restart_button.text = tr("UI_RESTART")
	_restart_button.focus_mode = Control.FOCUS_NONE
	_restart_button.custom_minimum_size = Vector2(76, 30)
	_restart_button.add_theme_font_size_override("font_size", 12)
	_restart_button.pressed.connect(_on_restart_pressed)
	_action_bar.add_child(_restart_button)

	_music_button = Button.new()
	_music_button.focus_mode = Control.FOCUS_NONE
	_music_button.custom_minimum_size = Vector2(64, 30)
	_music_button.add_theme_font_size_override("font_size", 12)
	_music_button.pressed.connect(_on_music_toggle_pressed)
	_action_bar.add_child(_music_button)


func _make_label(label_text: String) -> Label:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("#f7f1de"))
	return label


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()


func _on_language_item_selected(index: int) -> void:
	select_language(str(_language_select.get_item_metadata(index)))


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
			return tr("ABILITY_SPEAR")
		"freeze_board":
			return tr("ABILITY_FREEZE")
		"clear_horizontal_line":
			return tr("ABILITY_LIGHTNING")
		"erase_symbol":
			return tr("ABILITY_SOUL_ERASE")
		_:
			return tr("UI_ABILITY")


func _format_translation(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text


func _set_locale(locale: String) -> bool:
	var manager := get_node_or_null("/root/LocalizationManager")
	if manager != null and manager.has_method("set_locale"):
		return manager.set_locale(locale)

	if not ["en", "ru"].has(locale):
		return false
	TranslationServer.set_locale(locale)
	return true
