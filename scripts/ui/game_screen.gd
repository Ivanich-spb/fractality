class_name GameScreen
extends Control

## Главный экран Phase 1.
## Держит локальный GameState и связывает его сигналы с UI.

signal menu_requested()

const GameStateScript := preload("res://scripts/core/game_state.gd")
const AIPlayerScript := preload("res://scripts/core/ai_player.gd")
const MetaBoardScene := preload("res://scenes/game/meta_board.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")
const PlayerPanelScene := preload("res://scenes/ui/player_panel.tscn")

var initial_mode: int = GameStateScript.Mode.PVP
var initial_ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var game_state: Node
var meta_board: GridContainer
var hud: PanelContainer
var player1_panel: PanelContainer
var player2_panel: PanelContainer
var ability_targeting: bool = false
var current_mode: int = GameStateScript.Mode.PVP
var ai_difficulty: int = AIPlayerScript.Difficulty.MEDIUM
var ai_thinking: bool = false
var _sticky_hint_key: String = ""
var _sticky_hint_values: Dictionary = {}

var _ai_player = AIPlayerScript.new()


func _ready() -> void:
	current_mode = initial_mode
	ai_difficulty = initial_ai_difficulty
	_ensure_layout()
	_ensure_game_state()
	_connect_game_state_signals()
	start_new_game(current_mode)


func start_new_game(game_mode: int = -1) -> void:
	_ensure_game_state()
	if game_mode == -1:
		game_mode = current_mode
	current_mode = game_mode
	ability_targeting = false
	ai_thinking = false
	_clear_sticky_hint()
	game_state.start_game(current_mode)
	_refresh_ui()


func restart_game() -> void:
	start_new_game(current_mode)


func handle_cell_selected(board_idx: int, cell_idx: int) -> bool:
	_ensure_game_state()
	if _is_waiting_for_ai():
		hud.show_hint("UI_HINT_AI_THINKING")
		return false

	if ability_targeting:
		var character = game_state.get_current_character()
		var ability_id: String = "" if character == null else character.ability_id
		var ability_accepted: bool = game_state.use_ability(board_idx)
		if ability_accepted:
			ability_targeting = false
			_refresh_ui()
			hud.reset_status()
			hud.show_ability_result(ability_id, board_idx)
		else:
			hud.show_hint("UI_HINT_TARGET_BLOCKED")
		return ability_accepted

	var accepted: bool = game_state.make_move(board_idx, cell_idx)
	if accepted:
		_clear_sticky_hint()
		_queue_ai_turn_if_needed()
	return accepted


func enter_ability_targeting() -> bool:
	_ensure_game_state()
	if _is_waiting_for_ai():
		hud.show_hint("UI_HINT_AI_THINKING")
		return false

	if not game_state.can_current_player_use_ability():
		return false

	ability_targeting = true
	_refresh_ui()
	hud.show_hint("UI_HINT_PICK_TARGET")
	return true


func is_ability_targeting() -> bool:
	return ability_targeting


func refresh_for_test() -> void:
	_refresh_ui()


func force_ai_turn_for_test() -> void:
	ai_thinking = true
	_refresh_ui()
	hud.show_hint("UI_HINT_AI_THINKING")


func _ensure_layout() -> void:
	if meta_board != null:
		return

	anchors_preset = Control.PRESET_FULL_RECT
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 12)
	root_margin.add_theme_constant_override("margin_top", 6)
	root_margin.add_theme_constant_override("margin_right", 12)
	root_margin.add_theme_constant_override("margin_bottom", 6)
	add_child(root_margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	root_margin.add_child(layout)

	var versus_row := HBoxContainer.new()
	versus_row.add_theme_constant_override("separation", 8)
	versus_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(versus_row)

	player1_panel = PlayerPanelScene.instantiate()
	versus_row.add_child(player1_panel)

	var board_wrap := CenterContainer.new()
	board_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	versus_row.add_child(board_wrap)

	meta_board = MetaBoardScene.instantiate()
	meta_board.cell_selected.connect(handle_cell_selected)
	board_wrap.add_child(meta_board)

	player2_panel = PlayerPanelScene.instantiate()
	versus_row.add_child(player2_panel)

	hud = HUDScene.instantiate()
	hud.restart_requested.connect(restart_game)
	hud.menu_requested.connect(_on_menu_requested)
	hud.ability_requested.connect(enter_ability_targeting)
	hud.language_selected.connect(_on_language_selected)
	layout.add_child(hud)


func _ensure_game_state() -> void:
	if game_state != null:
		return

	game_state = GameStateScript.new()
	add_child(game_state)


func _connect_game_state_signals() -> void:
	if not game_state.move_made.is_connected(_on_move_made):
		game_state.move_made.connect(_on_move_made)
	if not game_state.board_won.is_connected(_on_board_won):
		game_state.board_won.connect(_on_board_won)
	if not game_state.game_won.is_connected(_on_game_won):
		game_state.game_won.connect(_on_game_won)
	if not game_state.game_draw.is_connected(_on_game_draw):
		game_state.game_draw.connect(_on_game_draw)
	if not game_state.active_board_changed.is_connected(_on_active_board_changed):
		game_state.active_board_changed.connect(_on_active_board_changed)
	if not game_state.turn_changed.is_connected(_on_turn_changed):
		game_state.turn_changed.connect(_on_turn_changed)
	if not game_state.ability_used.is_connected(_on_ability_used):
		game_state.ability_used.connect(_on_ability_used)
	if not game_state.ability_state_changed.is_connected(_on_ability_state_changed):
		game_state.ability_state_changed.connect(_on_ability_state_changed)
	if not game_state.move_rejected.is_connected(_on_move_rejected):
		game_state.move_rejected.connect(_on_move_rejected)
	if not game_state.active_board_released.is_connected(_on_active_board_released):
		game_state.active_board_released.connect(_on_active_board_released)

	var localization_manager := get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("locale_changed"):
		if not localization_manager.locale_changed.is_connected(_on_locale_changed):
			localization_manager.locale_changed.connect(_on_locale_changed)


func _refresh_ui() -> void:
	meta_board.refresh_from_game_state(game_state, ability_targeting)
	_refresh_player_panels()
	hud.update_turn(game_state.current_player)
	hud.update_character(game_state.get_current_character())
	hud.update_active_board(game_state.active_board)
	hud.update_ability(game_state.get_current_character(),
		game_state.can_current_player_use_ability() and not _is_waiting_for_ai(), ability_targeting)
	if game_state.game_active:
		if _is_waiting_for_ai():
			hud.show_hint("UI_HINT_AI_THINKING")
		elif ability_targeting:
			hud.show_hint("UI_HINT_PICK_TARGET")
		elif not _sticky_hint_key.is_empty():
			hud.show_hint(_sticky_hint_key, _sticky_hint_values)
		else:
			hud.reset_status()
	elif game_state.game_won_by != BoardLogic.EMPTY:
		hud.show_winner(game_state.game_won_by)


func get_active_player_panel_for_test() -> PanelContainer:
	return player1_panel if game_state.current_player == BoardLogic.PLAYER1 else player2_panel


func _refresh_player_panels() -> void:
	player1_panel.set_character(game_state.get_character_for_player(BoardLogic.PLAYER1), "X")
	player2_panel.set_character(game_state.get_character_for_player(BoardLogic.PLAYER2), "O")

	player1_panel.set_ai_controlled(false)
	player2_panel.set_ai_controlled(game_state.mode == GameStateScript.Mode.PVE)

	var active_player: int = game_state.current_player
	player1_panel.set_active(game_state.game_active and active_player == BoardLogic.PLAYER1)
	player2_panel.set_active(game_state.game_active and active_player == BoardLogic.PLAYER2)
	player1_panel.set_result_state(game_state.game_won_by == BoardLogic.PLAYER1, not game_state.game_active)
	player2_panel.set_result_state(game_state.game_won_by == BoardLogic.PLAYER2, not game_state.game_active)

	player1_panel.set_ability_state(game_state.game_active
		and game_state.ability_system.can_use_ability(BoardLogic.PLAYER1),
		ability_targeting and active_player == BoardLogic.PLAYER1)
	player2_panel.set_ability_state(game_state.game_active
		and game_state.ability_system.can_use_ability(BoardLogic.PLAYER2),
		ability_targeting and active_player == BoardLogic.PLAYER2)


func _queue_ai_turn_if_needed() -> void:
	if game_state.mode != GameStateScript.Mode.PVE:
		return
	if not game_state.game_active:
		return
	if game_state.current_player != BoardLogic.PLAYER2:
		return
	if ai_thinking:
		return

	ai_thinking = true
	_refresh_ui()
	player2_panel.play_turn_pulse()
	call_deferred("_make_ai_move")


func _make_ai_move() -> void:
	if game_state == null or not game_state.game_active:
		ai_thinking = false
		_refresh_ui()
		return

	if game_state.mode != GameStateScript.Mode.PVE or game_state.current_player != BoardLogic.PLAYER2:
		ai_thinking = false
		_refresh_ui()
		return

	await get_tree().create_timer(0.35).timeout
	if game_state == null or not game_state.game_active:
		ai_thinking = false
		_refresh_ui()
		return
	if game_state.mode != GameStateScript.Mode.PVE or game_state.current_player != BoardLogic.PLAYER2:
		ai_thinking = false
		_refresh_ui()
		return

	var move: Vector2i = _ai_player.get_move(game_state.board, ai_difficulty)
	if move == AIPlayerScript.INVALID_MOVE:
		ai_thinking = false
		_refresh_ui()
		return

	_use_ai_ability_if_ready(move)
	game_state.make_move(move.x, move.y)
	ai_thinking = false
	_refresh_ui()


func _is_waiting_for_ai() -> bool:
	if game_state == null:
		return false
	return ai_thinking or (
		game_state.mode == GameStateScript.Mode.PVE
		and game_state.game_active
		and game_state.current_player == BoardLogic.PLAYER2
	)


func _use_ai_ability_if_ready(planned_move: Vector2i) -> void:
	if not game_state.can_current_player_use_ability():
		return

	var target_board_idx := planned_move.y
	if not _is_open_board(target_board_idx):
		target_board_idx = _first_open_board()
	if target_board_idx == -1:
		return

	game_state.use_ability(target_board_idx)


func _is_open_board(board_idx: int) -> bool:
	if board_idx < 0 or board_idx > 8:
		return false
	if game_state.board.board_winners[board_idx] != BoardLogic.EMPTY:
		return false
	return not game_state.board.is_board_full(board_idx)


func _first_open_board() -> int:
	for board_idx: int in 9:
		if _is_open_board(board_idx):
			return board_idx
	return -1


func _set_sticky_hint(key: String, values: Dictionary = {}) -> void:
	_sticky_hint_key = key
	_sticky_hint_values = values.duplicate()


func _clear_sticky_hint() -> void:
	_sticky_hint_key = ""
	_sticky_hint_values = {}


func _on_move_made(board_idx: int, cell_idx: int, _player: int) -> void:
	_refresh_ui()
	meta_board.get_board(board_idx).get_cell(cell_idx).play_mark_feedback()
	if game_state.game_active and game_state.active_board != BoardLogic.FREE_CHOICE:
		meta_board.get_board(game_state.active_board).play_access_feedback("active")


func _on_board_won(_board_idx: int, _player: int) -> void:
	_refresh_ui()


func _on_game_won(player: int) -> void:
	ability_targeting = false
	_clear_sticky_hint()
	game_state.game_active = false
	game_state.game_won_by = player
	_refresh_ui()
	hud.show_winner(player)


func _on_game_draw() -> void:
	ability_targeting = false
	_clear_sticky_hint()
	game_state.game_active = false
	_refresh_ui()
	hud.show_draw()


func _on_active_board_changed(_board_idx: int) -> void:
	_refresh_ui()
	if game_state.game_active and game_state.active_board != BoardLogic.FREE_CHOICE:
		meta_board.get_board(game_state.active_board).play_access_feedback("active")


func _on_turn_changed(_player: int) -> void:
	_refresh_ui()
	get_active_player_panel_for_test().play_turn_pulse()


func _on_ability_used(_player: int, ability_id: String, target_board_idx: int) -> void:
	hud.show_ability_result(ability_id, target_board_idx)
	var feedback_kind := "freeze" if ability_id == "freeze_board" else "spear"
	meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)


func _on_ability_state_changed() -> void:
	_refresh_ui()


func _on_language_selected(_locale: String) -> void:
	_refresh_ui()


func _on_locale_changed(locale: String) -> void:
	hud.refresh_language_options(locale)
	_refresh_ui()


func _on_menu_requested() -> void:
	menu_requested.emit()


func _on_active_board_released(reason: String, _board_idx: int, _player: int) -> void:
	if reason == "frozen_board":
		_set_sticky_hint("UI_HINT_FROZEN_ANY")
		hud.show_hint("UI_HINT_FROZEN_ANY")
		if _board_idx >= 0 and _board_idx < 9:
			meta_board.get_board(_board_idx).play_access_feedback("freeze")


func _on_move_rejected(reason: String, _board_idx: int, _cell_idx: int) -> void:
	match reason:
		"wrong_board":
			hud.show_hint("UI_HINT_WRONG_BOARD", {
				"board": str(game_state.active_board + 1),
			})
		"occupied_cell":
			hud.show_hint("UI_HINT_OCCUPIED")
		"frozen_board":
			hud.show_hint("UI_HINT_FROZEN")
		"inactive_game":
			hud.show_hint("UI_HINT_INACTIVE")
		_:
			hud.show_hint("UI_HINT_INVALID")
