class_name GameScreenFeedback
extends RefCounted

## Реакции UI на события GameState: способности, invalid move, release active board.

const Presenter := preload("res://scripts/ui/game_screen_presenter.gd")


static func on_ability_used(screen, player: int, ability_id: String, target_board_idx: int) -> void:
	var ability_character = screen.game_state.get_character_for_player(player)
	screen._audio.play_character(screen, ability_character, "ability_start")
	# Импакт способности — чуть позже каста (cast -> hit). Захватываем сам
	# AudioManager (autoload), а не screen: таймер может сработать после
	# освобождения экрана (в тестах), и freed-capture ругался бы ошибкой.
	var audio_node = screen.get_node_or_null("/root/AudioManager")
	if audio_node != null and audio_node.has_method("play_character"):
		var hit_timer = screen.get_tree().create_timer(0.25)
		hit_timer.timeout.connect(func() -> void:
			if is_instance_valid(audio_node):
				audio_node.play_character(ability_character, "ability_hit"))
	if screen.ability_targeting:
		screen._ui_state = "normal"
	var feedback_kind := _feedback_kind(ability_id)
	if ability_id == "freeze_board":
		screen._last_freeze_user_player = player
		screen._last_freeze_board_idx = target_board_idx
		var character = screen.game_state.get_character_for_player(player)
		var values := {
			"name": Presenter.character_display_name(character),
			"board": str(target_board_idx + 1),
		}
		screen._set_sticky_hint("UI_ABILITY_FREEZE_EVENT", values)
		screen._refresh_ui()
		screen.meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)
		screen.hud.show_hint("UI_ABILITY_FREEZE_EVENT", values)
		screen._show_center_banner("UI_ABILITY_FREEZE_EVENT", values, 3.0)
	else:
		screen.hud.show_ability_result(ability_id, target_board_idx)
		screen.meta_board.get_board(target_board_idx).play_access_feedback(feedback_kind)


static func _feedback_kind(ability_id: String) -> String:
	match ability_id:
		"freeze_board":
			return "freeze"
		"clear_horizontal_line":
			return "lightning"
		"erase_symbol":
			return "soul"
		_:
			return "spear"


static func on_ability_resolved(screen, _player: int, ability_id: String,
		target_board_idx: int, target_cell_idx: int, affected_cells: Array) -> void:
	match ability_id:
		"clear_horizontal_line":
			# ability_system.last_affected_cells содержит только клетки, в которых был
			# символ. Для VFX нам нужны все 9 клеток глобального ряда (3 board × 3 cell).
			var row_cells := _global_row_cells(target_board_idx, target_cell_idx)
			if row_cells.is_empty():
				return
			_play_cell_feedback(screen, row_cells, "lightning")
			_play_board_feedback(screen, row_cells, "lightning")
			# Процедурный разряд поверх всего глобального ряда.
			var global_row: int = int(target_board_idx / 3) * 3 + int(target_cell_idx / 3)
			screen.meta_board.play_lightning_row(global_row)
		"erase_symbol":
			if affected_cells.is_empty():
				return
			_play_cell_feedback(screen, affected_cells, "soul")
			_play_board_feedback(screen, affected_cells, "soul")
		_:
			if affected_cells.is_empty():
				return
			if target_board_idx >= 0 and target_board_idx < 9:
				screen.meta_board.get_board(target_board_idx).play_access_feedback(_feedback_kind(ability_id))


static func _global_row_cells(target_board_idx: int, target_cell_idx: int) -> Array:
	if target_board_idx < 0 or target_board_idx > 8:
		return []
	if target_cell_idx < 0 or target_cell_idx > 8:
		return []
	# Глобальный ряд (0..8) вычисляется так же, как в ability_system._clear_horizontal_line.
	var global_row: int = int(target_board_idx / 3) * 3 + int(target_cell_idx / 3)
	var meta_row: int = int(global_row / 3)
	var local_row: int = global_row % 3
	var cells: Array = []
	for board_col in 3:
		var board_idx: int = meta_row * 3 + board_col
		for local_col in 3:
			var cell_idx: int = local_row * 3 + local_col
			cells.append(Vector2i(board_idx, cell_idx))
	return cells


static func _play_cell_feedback(screen, affected_cells: Array, kind: String) -> void:
	for point in affected_cells:
		if not (point is Vector2i):
			continue
		if point.x < 0 or point.x > 8 or point.y < 0 or point.y > 8:
			continue
		screen.meta_board.get_board(point.x).get_cell(point.y).play_ability_feedback(kind)


static func _play_board_feedback(screen, affected_cells: Array, kind: String) -> void:
	var seen_boards := {}
	for point in affected_cells:
		if not (point is Vector2i):
			continue
		if point.x < 0 or point.x > 8:
			continue
		seen_boards[point.x] = true
	for board_idx in seen_boards.keys():
		screen.meta_board.get_board(board_idx).play_access_feedback(kind)


static func on_active_board_released(screen, reason: String, board_idx: int, _player: int) -> void:
	if reason != "frozen_board":
		return

	if screen._last_freeze_user_player != BoardLogic.EMPTY and screen._last_freeze_board_idx == board_idx:
		var character = screen.game_state.get_character_for_player(screen._last_freeze_user_player)
		var values := {
			"name": Presenter.character_display_name(character),
			"board": str(board_idx + 1),
		}
		screen._set_sticky_hint("UI_ABILITY_FREEZE_EVENT_ANY", values)
		screen.hud.show_hint("UI_ABILITY_FREEZE_EVENT_ANY", values)
	else:
		screen._set_sticky_hint("UI_HINT_FROZEN_ANY")
		screen.hud.show_hint("UI_HINT_FROZEN_ANY")
	if board_idx >= 0 and board_idx < 9:
		screen.meta_board.get_board(board_idx).play_access_feedback("freeze")


static func on_move_rejected(screen, reason: String, board_idx: int, _cell_idx: int) -> void:
	screen._audio.play_ui(screen, "invalid")
	match reason:
		"wrong_board":
			screen.onboarding.on_wrong_board(screen.game_state)
			var values := {
				"board": str(screen.game_state.active_board + 1),
			}
			if screen.onboarding.active and not screen.onboarding.hint_key.is_empty():
				screen.hud.show_hint(screen.onboarding.hint_key, screen.onboarding.hint_values)
			else:
				screen.hud.show_hint("UI_HINT_WRONG_BOARD", values)
			if screen.game_state.active_board >= 0 and screen.game_state.active_board < 9:
				screen.meta_board.get_board(screen.game_state.active_board).play_access_feedback("attention")
		"occupied_cell":
			screen.hud.show_hint("UI_HINT_OCCUPIED")
		"frozen_board":
			screen.hud.show_hint("UI_HINT_FROZEN")
			screen._show_center_banner("UI_HINT_FROZEN", {}, 1.5)
			if board_idx >= 0 and board_idx < 9:
				screen.meta_board.get_board(board_idx).play_access_feedback("freeze")
		"inactive_game":
			screen.hud.show_hint("UI_HINT_INACTIVE")
		_:
			screen.hud.show_hint("UI_HINT_INVALID")
