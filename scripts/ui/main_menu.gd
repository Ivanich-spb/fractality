class_name MainMenu
extends Control

## Стартовый экран выбора режима. Запускает текущий GameScreen с нужным режимом.

const GameStateScript := preload("res://scripts/core/game_state.gd")
const AIPlayerScript := preload("res://scripts/core/ai_player.gd")
const GameScreenScene := preload("res://scenes/game/game_screen.tscn")
const PlayerPanelScene := preload("res://scenes/ui/player_panel.tscn")
const PLAYER1_CHARACTER := preload("res://resources/characters/scorpion.tres")
const PLAYER2_CHARACTER := preload("res://resources/characters/sub_zero.tres")
const RAITHUNDER_CHARACTER := preload("res://resources/characters/raiden.tres")
const SHAWMANCER_CHARACTER := preload("res://resources/characters/shang_tsung.tres")
const MatchAudioBridgeScript := preload("res://scripts/ui/match_audio_bridge.gd")
const StatsPanelScript := preload("res://scripts/ui/stats_panel.gd")
const TournamentControllerScript := preload("res://scripts/ui/tournament_controller.gd")
const DestinySelectScreenScript := preload("res://scripts/ui/destiny_select_screen.gd")
const TournamentRunScript := preload("res://scripts/ui/tournament_run.gd")
const X_CHARACTERS := [PLAYER1_CHARACTER, RAITHUNDER_CHARACTER]
const O_CHARACTERS := [PLAYER2_CHARACTER, SHAWMANCER_CHARACTER]

var launched_game_screen: Control
var selected_ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var selected_mode: int = GameStateScript.Mode.PVE
var selected_player1_index: int = 0
var selected_player2_index: int = 0

var _menu_root: HBoxContainer
var _menu_layer: VBoxContainer
var _title_label: Label
var _mode_label: Label
var _pvp_button: Button
var _pve_button: Button
var _difficulty_label: Label
var _difficulty_select: OptionButton
var _language_select: OptionButton
var _start_button: Button
var _music_button: Button
var _stats_button: Button
var _stats_panel: PanelContainer
var _tournament_button: Button
## Заглушка будущего режима Quest: неактивная кнопка с тултипом-названием.
var _quest_button: Button
var _quest_tooltip_host: Control
var _destiny_screen: Control
var _tournament_controller: Control
var _tournament_game_screen: Control
var _tournament_pending_won: bool = false
var _left_preview: PanelContainer
var _right_preview: PanelContainer
var _left_prev_button: Button
var _left_next_button: Button
var _right_prev_button: Button
var _right_next_button: Button
var _audio = MatchAudioBridgeScript.new()


func _ready() -> void:
	_ensure_layout()
	_connect_locale_signal()
	_refresh_texts()
	# Меню и матч делят один и тот же background-loop; play_music идемпотентен,
	# поэтому переход меню → GameScreen бесшовный (нет рестарта трека).
	_audio.play_music(self, "battle_loop")
	_update_music_button()


func start_pvp_for_test() -> Control:
	return _start_mode(GameStateScript.Mode.PVP)


func start_pve_for_test() -> Control:
	return _start_mode(GameStateScript.Mode.PVE)


func select_ai_difficulty_for_test(difficulty: int) -> void:
	_select_ai_difficulty(difficulty)


func get_selected_ai_difficulty_for_test() -> int:
	return selected_ai_difficulty


func get_selected_mode_for_test() -> int:
	return selected_mode


func get_selected_player1_character_id_for_test() -> String:
	return _selected_player1_character().internal_id


func get_selected_player2_character_id_for_test() -> String:
	return _selected_player2_character().internal_id


func select_next_player1_character_for_test() -> void:
	_select_player1_delta(1)


func select_next_player2_character_for_test() -> void:
	_select_player2_delta(1)


func get_difficulty_text_for_test() -> String:
	_ensure_layout()
	return _difficulty_select.get_item_text(_difficulty_select.selected)


func get_start_text_for_test() -> String:
	_ensure_layout()
	return _start_button.text


func select_mode_for_test(mode: int) -> void:
	_select_mode(mode)


func start_selected_for_test() -> Control:
	return _start_mode(selected_mode)


func request_music_toggle_for_test() -> void:
	_ensure_layout()
	_on_music_toggle_pressed()


func get_music_button_text_for_test() -> String:
	_ensure_layout()
	return "" if _music_button == null else _music_button.text


func get_quest_button_text_for_test() -> String:
	_ensure_layout()
	return "" if _quest_button == null else _quest_button.text


func is_quest_button_enabled_for_test() -> bool:
	_ensure_layout()
	return _quest_button != null and not _quest_button.disabled


func get_quest_tooltip_for_test() -> String:
	_ensure_layout()
	return "" if _quest_tooltip_host == null else _quest_tooltip_host.tooltip_text


func get_tournament_menu_index_for_test() -> int:
	_ensure_layout()
	return _tournament_button.get_parent().get_index()


func get_quest_menu_index_for_test() -> int:
	_ensure_layout()
	return _quest_tooltip_host.get_parent().get_index()


func get_difficulty_menu_index_for_test() -> int:
	_ensure_layout()
	return _difficulty_select.get_parent().get_index()


func select_language(locale: String) -> bool:
	if not _set_locale(locale):
		return false
	_refresh_language_options(locale)
	_refresh_texts()
	return true


func get_title_text() -> String:
	_ensure_layout()
	return _title_label.text


func get_left_preview_sprite_path_for_test() -> String:
	_ensure_layout()
	return _left_preview.get_active_sprite_path_for_test()


func get_right_preview_sprite_path_for_test() -> String:
	_ensure_layout()
	return _right_preview.get_active_sprite_path_for_test()


func _ensure_layout() -> void:
	if _menu_layer != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color("#0b0e14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 24)
	root_margin.add_theme_constant_override("margin_top", 24)
	root_margin.add_theme_constant_override("margin_right", 24)
	root_margin.add_theme_constant_override("margin_bottom", 24)
	add_child(root_margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_margin.add_child(center)

	_menu_root = HBoxContainer.new()
	_menu_root.add_theme_constant_override("separation", 18)
	center.add_child(_menu_root)

	var left_selector := _make_character_selector(true)
	_menu_root.add_child(left_selector)

	_menu_layer = VBoxContainer.new()
	_menu_layer.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_layer.add_theme_constant_override("separation", 10)
	_menu_root.add_child(_menu_layer)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	_menu_layer.add_child(_title_label)

	_mode_label = Label.new()
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_label.add_theme_font_size_override("font_size", 12)
	_mode_label.add_theme_color_override("font_color", Color("#b9c0d0"))
	_menu_layer.add_child(_mode_label)

	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 8)
	_menu_layer.add_child(mode_row)

	_pvp_button = _make_button()
	_pvp_button.toggle_mode = true
	_pvp_button.pressed.connect(_on_pvp_pressed)
	mode_row.add_child(_pvp_button)

	_pve_button = _make_button()
	_pve_button.toggle_mode = true
	_pve_button.pressed.connect(_on_pve_pressed)
	mode_row.add_child(_pve_button)

	# Tournament и Quest — это «что играть», поэтому стоят рядом с выбором mode;
	# AI difficulty и прочие настройки идут ниже.
	var tournament_center := CenterContainer.new()
	_menu_layer.add_child(tournament_center)
	_tournament_button = _make_button()
	_tournament_button.custom_minimum_size = Vector2(180, 32)
	_tournament_button.pressed.connect(_on_tournament_pressed)
	tournament_center.add_child(_tournament_button)

	# Quest — заглушка: disabled-кнопка не показывает тултип, поэтому ловим
	# наведение host-контролом, а сквозь кнопку (mouse ignore) мышь проходит к нему.
	var quest_center := CenterContainer.new()
	_menu_layer.add_child(quest_center)
	_quest_tooltip_host = Control.new()
	_quest_tooltip_host.custom_minimum_size = Vector2(180, 32)
	_quest_tooltip_host.mouse_filter = Control.MOUSE_FILTER_STOP
	quest_center.add_child(_quest_tooltip_host)
	_quest_button = _make_button()
	_quest_button.custom_minimum_size = Vector2(180, 32)
	_quest_button.disabled = true
	_quest_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quest_tooltip_host.add_child(_quest_button)

	_difficulty_label = Label.new()
	_difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_difficulty_label.add_theme_font_size_override("font_size", 12)
	_difficulty_label.add_theme_color_override("font_color", Color("#b9c0d0"))
	_menu_layer.add_child(_difficulty_label)

	var difficulty_center := CenterContainer.new()
	_menu_layer.add_child(difficulty_center)

	_difficulty_select = OptionButton.new()
	_difficulty_select.custom_minimum_size = Vector2(180, 32)
	_difficulty_select.focus_mode = Control.FOCUS_NONE
	_difficulty_select.add_item(tr("DIFFICULTY_EASY"))
	_difficulty_select.set_item_metadata(0, AIPlayerScript.Difficulty.EASY)
	_difficulty_select.add_item(tr("DIFFICULTY_MEDIUM"))
	_difficulty_select.set_item_metadata(1, AIPlayerScript.Difficulty.MEDIUM)
	_difficulty_select.add_item(tr("DIFFICULTY_HARD"))
	_difficulty_select.set_item_metadata(2, AIPlayerScript.Difficulty.HARD)
	_difficulty_select.add_item(tr("DIFFICULTY_EXTRA_HARD"))
	_difficulty_select.set_item_metadata(3, AIPlayerScript.Difficulty.EXTRA_HARD)
	_difficulty_select.item_selected.connect(_on_difficulty_item_selected)
	difficulty_center.add_child(_difficulty_select)
	_refresh_difficulty_options()

	var language_center := CenterContainer.new()
	_menu_layer.add_child(language_center)

	_language_select = OptionButton.new()
	_language_select.focus_mode = Control.FOCUS_NONE
	_language_select.custom_minimum_size = Vector2(180, 32)
	_language_select.add_item(tr("LANG_EN"))
	_language_select.set_item_metadata(0, "en")
	_language_select.add_item(tr("LANG_RU"))
	_language_select.set_item_metadata(1, "ru")
	_language_select.item_selected.connect(_on_language_item_selected)
	language_center.add_child(_language_select)

	var music_center := CenterContainer.new()
	_menu_layer.add_child(music_center)
	_music_button = _make_button()
	_music_button.custom_minimum_size = Vector2(180, 32)
	_music_button.pressed.connect(_on_music_toggle_pressed)
	music_center.add_child(_music_button)

	var stats_center := CenterContainer.new()
	_menu_layer.add_child(stats_center)
	_stats_button = _make_button()
	_stats_button.custom_minimum_size = Vector2(180, 32)
	_stats_button.pressed.connect(_on_stats_pressed)
	stats_center.add_child(_stats_button)

	_start_button = _make_button()
	_start_button.custom_minimum_size = Vector2(180, 36)
	_start_button.pressed.connect(_on_start_pressed)
	_menu_layer.add_child(_start_button)

	var right_selector := _make_character_selector(false)
	_menu_root.add_child(right_selector)
	_refresh_character_previews()
	_refresh_mode_buttons()


func _make_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(160, 34)
	button.focus_mode = Control.FOCUS_NONE
	return button


func _make_character_selector(left_side: bool) -> VBoxContainer:
	var selector := VBoxContainer.new()
	selector.alignment = BoxContainer.ALIGNMENT_CENTER
	selector.add_theme_constant_override("separation", 6)

	var up_button := Button.new()
	up_button.text = "^"
	up_button.focus_mode = Control.FOCUS_NONE
	up_button.custom_minimum_size = Vector2(52, 26)
	selector.add_child(up_button)

	var preview = PlayerPanelScene.instantiate()
	preview.set_menu_preview_mode(true)
	preview.set_active(true)
	selector.add_child(preview)

	var down_button := Button.new()
	down_button.text = "v"
	down_button.focus_mode = Control.FOCUS_NONE
	down_button.custom_minimum_size = Vector2(52, 26)
	selector.add_child(down_button)

	if left_side:
		_left_prev_button = up_button
		_left_next_button = down_button
		_left_preview = preview
		_left_prev_button.pressed.connect(_on_left_prev_pressed)
		_left_next_button.pressed.connect(_on_left_next_pressed)
	else:
		_right_prev_button = up_button
		_right_next_button = down_button
		_right_preview = preview
		_right_prev_button.pressed.connect(_on_right_prev_pressed)
		_right_next_button.pressed.connect(_on_right_next_pressed)
	return selector


func _refresh_texts() -> void:
	_ensure_layout()
	_title_label.text = tr("MENU_CHOOSE_MODE")
	_mode_label.text = tr("MENU_MODE_LABEL")
	_pvp_button.text = tr("MENU_PVP")
	_pve_button.text = tr("MENU_PVE")
	_difficulty_label.text = tr("DIFFICULTY_LABEL")
	_difficulty_select.set_item_text(0, tr("DIFFICULTY_EASY"))
	_difficulty_select.set_item_text(1, tr("DIFFICULTY_MEDIUM"))
	_difficulty_select.set_item_text(2, tr("DIFFICULTY_HARD"))
	_difficulty_select.set_item_text(3, tr("DIFFICULTY_EXTRA_HARD"))
	_language_select.set_item_text(0, tr("LANG_EN"))
	_language_select.set_item_text(1, tr("LANG_RU"))
	_start_button.text = tr("MENU_START")
	if _stats_button != null:
		_stats_button.text = tr("STATS_OPEN_BUTTON")
	if _tournament_button != null:
		_tournament_button.text = tr("TOURNAMENT_OPEN_BUTTON")
	if _quest_button != null:
		_quest_button.text = tr("QUEST_OPEN_BUTTON")
	if _quest_tooltip_host != null:
		_quest_tooltip_host.tooltip_text = tr("QUEST_TOOLTIP")
	_update_music_button()
	_refresh_mode_buttons()
	if _left_preview != null:
		_left_preview.refresh_texts()
	if _right_preview != null:
		_right_preview.refresh_texts()
	_refresh_character_previews()


func _refresh_language_options(locale: String) -> void:
	_ensure_layout()
	var target_idx := 0
	for i: int in _language_select.item_count:
		if _language_select.get_item_metadata(i) == locale:
			target_idx = i
			break
	_language_select.select(target_idx)


func _start_mode(mode: int) -> Control:
	_ensure_layout()
	_menu_root.visible = false

	if launched_game_screen != null and is_instance_valid(launched_game_screen):
		launched_game_screen.queue_free()

	launched_game_screen = GameScreenScene.instantiate()
	launched_game_screen.initial_mode = mode
	launched_game_screen.initial_ai_difficulty = selected_ai_difficulty
	launched_game_screen.initial_player1_character = _selected_player1_character()
	launched_game_screen.initial_player2_character = _selected_player2_character()
	launched_game_screen.menu_requested.connect(_show_menu)
	add_child(launched_game_screen)
	return launched_game_screen


func _show_menu() -> void:
	if launched_game_screen != null and is_instance_valid(launched_game_screen):
		launched_game_screen.queue_free()
	launched_game_screen = null
	_menu_root.visible = true
	_refresh_difficulty_options()
	_refresh_mode_buttons()


func _connect_locale_signal() -> void:
	var localization_manager := get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("locale_changed"):
		if not localization_manager.locale_changed.is_connected(_on_locale_changed):
			localization_manager.locale_changed.connect(_on_locale_changed)
		if localization_manager.has_method("get_locale"):
			_refresh_language_options(localization_manager.get_locale())


func _set_locale(locale: String) -> bool:
	var manager := get_node_or_null("/root/LocalizationManager")
	if manager != null and manager.has_method("set_locale"):
		return manager.set_locale(locale)

	if not ["en", "ru"].has(locale):
		return false
	TranslationServer.set_locale(locale)
	return true


func _on_pvp_pressed() -> void:
	_audio.play_ui(self, "click")
	_select_mode(GameStateScript.Mode.PVP)


func _on_pve_pressed() -> void:
	_audio.play_ui(self, "click")
	_select_mode(GameStateScript.Mode.PVE)


func _on_music_toggle_pressed() -> void:
	_audio.set_music_enabled(self, not _audio.is_music_enabled(self))
	_update_music_button()


func _update_music_button() -> void:
	if _music_button == null:
		return
	_music_button.text = tr("UI_MUSIC_ON") if _audio.is_music_enabled(self) else tr("UI_MUSIC_OFF")


func _on_start_pressed() -> void:
	_audio.play_ui(self, "match_start")
	_start_mode(selected_mode)


func _on_left_prev_pressed() -> void:
	_audio.play_ui(self, "click")
	_select_player1_delta(-1)


func _on_left_next_pressed() -> void:
	_audio.play_ui(self, "click")
	_select_player1_delta(1)


func _on_right_prev_pressed() -> void:
	_audio.play_ui(self, "click")
	_select_player2_delta(-1)


func _on_right_next_pressed() -> void:
	_audio.play_ui(self, "click")
	_select_player2_delta(1)


func _on_difficulty_item_selected(index: int) -> void:
	_audio.play_ui(self, "click")
	selected_ai_difficulty = int(_difficulty_select.get_item_metadata(index))


func _on_language_item_selected(index: int) -> void:
	_audio.play_ui(self, "click")
	select_language(str(_language_select.get_item_metadata(index)))


func _on_locale_changed(locale: String) -> void:
	_refresh_language_options(locale)
	_refresh_texts()


func _select_ai_difficulty(difficulty: int) -> void:
	selected_ai_difficulty = difficulty
	_refresh_difficulty_options()


func _select_mode(mode: int) -> void:
	if mode != GameStateScript.Mode.PVP and mode != GameStateScript.Mode.PVE:
		return
	selected_mode = mode
	_refresh_mode_buttons()


func _select_player1_delta(delta: int) -> void:
	selected_player1_index = wrapi(selected_player1_index + delta, 0, X_CHARACTERS.size())
	_refresh_character_previews()


func _select_player2_delta(delta: int) -> void:
	selected_player2_index = wrapi(selected_player2_index + delta, 0, O_CHARACTERS.size())
	_refresh_character_previews()


func _refresh_difficulty_options() -> void:
	if _difficulty_select == null:
		return
	var target_idx := 1
	for i: int in _difficulty_select.item_count:
		if int(_difficulty_select.get_item_metadata(i)) == selected_ai_difficulty:
			target_idx = i
			break
	_difficulty_select.select(target_idx)


func _refresh_mode_buttons() -> void:
	if _pvp_button == null or _pve_button == null:
		return
	_pvp_button.button_pressed = selected_mode == GameStateScript.Mode.PVP
	_pve_button.button_pressed = selected_mode == GameStateScript.Mode.PVE
	_left_preview.set_active(selected_mode == GameStateScript.Mode.PVP)
	_right_preview.set_active(selected_mode == GameStateScript.Mode.PVE)


func _refresh_character_previews() -> void:
	if _left_preview != null:
		_left_preview.set_character(_selected_player1_character(), "X")
		_left_preview.set_active(selected_mode == GameStateScript.Mode.PVP)
		_left_preview.set_ability_interactive(false)
	if _right_preview != null:
		_right_preview.set_character(_selected_player2_character(), "O")
		_right_preview.set_active(selected_mode == GameStateScript.Mode.PVE)
		_right_preview.set_ability_interactive(false)


func _selected_player1_character():
	return X_CHARACTERS[selected_player1_index]


func _selected_player2_character():
	return O_CHARACTERS[selected_player2_index]


func _on_stats_pressed() -> void:
	_open_stats_panel()


func _open_stats_panel() -> void:
	if _stats_panel != null and is_instance_valid(_stats_panel):
		return
	_stats_panel = StatsPanelScript.new()
	add_child(_stats_panel)
	_stats_panel.close_requested.connect(_close_stats_panel)
	_stats_panel.refresh()


func _close_stats_panel() -> void:
	if _stats_panel == null or not is_instance_valid(_stats_panel):
		return
	_stats_panel.queue_free()
	_stats_panel = null


func is_stats_panel_open_for_test() -> bool:
	return _stats_panel != null and is_instance_valid(_stats_panel)


func request_open_stats_for_test() -> void:
	_ensure_layout()
	_on_stats_pressed()


func request_close_stats_for_test() -> void:
	_close_stats_panel()


func _on_tournament_pressed() -> void:
	_open_destiny_screen()


func _open_destiny_screen() -> void:
	if _destiny_screen != null and is_instance_valid(_destiny_screen):
		return
	_menu_root.visible = false
	_destiny_screen = DestinySelectScreenScript.new()
	_destiny_screen.x_characters = X_CHARACTERS
	_destiny_screen.o_characters = O_CHARACTERS
	_destiny_screen.fighter_selected.connect(_on_destiny_fighter_selected)
	_destiny_screen.closed.connect(_on_destiny_closed)
	add_child(_destiny_screen)


func _on_destiny_fighter_selected(character, side: String) -> void:
	_close_destiny_screen()
	_start_tournament(character, side)


## Возврат из выбора бойца в главное меню без старта турнира.
func _on_destiny_closed() -> void:
	_close_destiny_screen()
	if _menu_root != null:
		_menu_root.visible = true


func _close_destiny_screen() -> void:
	if _destiny_screen == null or not is_instance_valid(_destiny_screen):
		return
	_destiny_screen.queue_free()
	_destiny_screen = null


func _start_tournament(fighter, side: String) -> void:
	var opponents := O_CHARACTERS.duplicate() if side == TournamentRunScript.SIDE_X \
		else X_CHARACTERS.duplicate()

	_tournament_controller = TournamentControllerScript.new()
	_tournament_controller.profile_store = get_node_or_null("/root/ProfileStore")
	_tournament_controller.match_changed.connect(_on_tournament_match_changed)
	_tournament_controller.run_finished.connect(_on_tournament_run_finished)
	add_child(_tournament_controller)
	_tournament_controller.start(side, fighter, opponents)

	_launch_tournament_match()


func _launch_tournament_match() -> void:
	if _tournament_controller == null:
		return
	_dispose_tournament_game_screen()

	var fighter = _tournament_controller.get_player_character()
	var opponent = _tournament_controller.get_current_opponent()
	var side: String = _tournament_controller.get_side()
	var difficulty: int = _tournament_controller.get_current_ai_difficulty()

	_tournament_game_screen = GameScreenScene.instantiate()
	_tournament_game_screen.initial_mode = GameStateScript.Mode.PVE
	_tournament_game_screen.initial_ai_difficulty = difficulty
	# В PVE человек хардкодом = PLAYER1, AI = PLAYER2 (см. AITurnController).
	# Поэтому fighter всегда идёт на P1 (играем им), opponent — на P2 (AI).
	# side влияет только на список противников (противоположная фракция),
	# а не на расстановку игроков по слотам.
	_tournament_game_screen.initial_player1_character = fighter
	_tournament_game_screen.initial_player2_character = opponent
	# В Tournament кнопка Menu (в HUD или после поражения/победы) полностью выходит из турнира.
	_tournament_game_screen.menu_requested.connect(_on_tournament_quit)
	add_child(_tournament_game_screen)
	# Слушаем напрямую game_state когда он будет готов (game_state
	# создаётся в GameScreen._ready, потому call_deferred достаточно).
	_tournament_game_screen.call_deferred("_tournament_attach_listeners", self)


func _on_tournament_game_won(player: int) -> void:
	_configure_tournament_overlay_after_match(player, false)


func _on_tournament_game_draw() -> void:
	# В Tournament ничья считается проигрышем (по умолчанию мягкое правило).
	_configure_tournament_overlay_after_match(0, true)


func _configure_tournament_overlay_after_match(winner_player: int, was_draw: bool) -> void:
	if _tournament_controller == null or _tournament_game_screen == null:
		return
	var overlay = _tournament_game_screen.result_overlay
	if overlay == null:
		return

	# Человек всегда PLAYER1 в Tournament-PVE (см. _launch_tournament_match).
	var human_won: bool = not was_draw and winner_player == BoardLogic.PLAYER1

	overlay.tournament_action_continue_key = "TOURNAMENT_CONTINUE"
	overlay.tournament_action_quit_key = "TOURNAMENT_QUIT"
	if not overlay.tournament_continue_requested.is_connected(_on_tournament_overlay_continue):
		overlay.tournament_continue_requested.connect(_on_tournament_overlay_continue)
	if not overlay.tournament_quit_requested.is_connected(_on_tournament_overlay_quit):
		overlay.tournament_quit_requested.connect(_on_tournament_overlay_quit)

	_tournament_pending_won = human_won

	if not human_won:
		var opp = _tournament_controller.get_current_opponent()
		overlay.tournament_label_key = "TOURNAMENT_DEFEAT"
		overlay.tournament_label_values = {
			"name": opp.display_name if opp != null else "?",
		}
		return

	var run = _tournament_controller.run
	var would_be_last: bool = run.current_match_index() + 1 >= run.total_matches()
	if would_be_last:
		overlay.tournament_label_key = "TOURNAMENT_VICTORY"
		overlay.tournament_label_values = {}
	else:
		var next_opp = run.opponents[run.current_match_index() + 1]
		overlay.tournament_label_key = "TOURNAMENT_NEXT_OPPONENT"
		overlay.tournament_label_values = {
			"name": next_opp.display_name if next_opp != null else "?",
		}


func _on_tournament_overlay_continue() -> void:
	if _tournament_controller == null:
		return
	if _tournament_pending_won:
		_tournament_controller.on_match_won()
	else:
		_tournament_controller.on_match_lost()


func _on_tournament_overlay_quit() -> void:
	_on_tournament_quit()


func _on_tournament_quit() -> void:
	# Игрок прерывает турнир — записи о победе не пишутся.
	_dispose_tournament_game_screen()
	_dispose_tournament_controller()
	_menu_root.visible = true


func _on_tournament_match_changed() -> void:
	_launch_tournament_match()


func _on_tournament_run_finished(_was_lost: bool, _undefeated: bool) -> void:
	_dispose_tournament_game_screen()
	_dispose_tournament_controller()
	_menu_root.visible = true


func _dispose_tournament_game_screen() -> void:
	if _tournament_game_screen != null and is_instance_valid(_tournament_game_screen):
		_tournament_game_screen.queue_free()
	_tournament_game_screen = null


func _dispose_tournament_controller() -> void:
	if _tournament_controller != null and is_instance_valid(_tournament_controller):
		_tournament_controller.queue_free()
	_tournament_controller = null


func is_destiny_screen_open_for_test() -> bool:
	return _destiny_screen != null and is_instance_valid(_destiny_screen)


func get_destiny_screen_for_test() -> Control:
	return _destiny_screen


func is_menu_visible_for_test() -> bool:
	return _menu_root != null and _menu_root.visible


func is_tournament_active_for_test() -> bool:
	return _tournament_controller != null and is_instance_valid(_tournament_controller)


func get_tournament_game_screen_for_test() -> Control:
	return _tournament_game_screen


func get_tournament_controller_for_test() -> Control:
	return _tournament_controller


func request_open_tournament_for_test() -> void:
	_ensure_layout()
	_on_tournament_pressed()


func select_tournament_fighter_for_test(fighter, side: String,
		opponent_list: Array) -> void:
	# Прямой вход в tournament — bypass DestinySelectScreen, как в тестах.
	_close_destiny_screen()
	_dispose_tournament_controller()
	_tournament_controller = TournamentControllerScript.new()
	_tournament_controller.profile_store = get_node_or_null("/root/ProfileStore")
	_tournament_controller.match_changed.connect(_on_tournament_match_changed)
	_tournament_controller.run_finished.connect(_on_tournament_run_finished)
	add_child(_tournament_controller)
	_tournament_controller.start(side, fighter, opponent_list)
	_launch_tournament_match()
