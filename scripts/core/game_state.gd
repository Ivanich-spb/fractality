class_name GameState
extends Node

## Управляет состоянием партии, делегирует логику BoardLogic.
## Эмитит сигналы для UI и визуальных компонентов.

enum Mode { PVP, PVE, CAMPAIGN }

const AbilitySystemScript := preload("res://scripts/core/ability_system.gd")
const PLAYER1_CHARACTER := preload("res://resources/characters/scorpion.tres")
const PLAYER2_CHARACTER := preload("res://resources/characters/sub_zero.tres")

# --- Сигналы ---
signal move_made(board_idx: int, cell_idx: int, player: int)
signal board_won(board_idx: int, player: int)
signal game_won(player: int)
signal game_draw()
signal active_board_changed(board_idx: int)
signal turn_changed(player: int)
signal ability_used(player: int, ability_id: String, target_board_idx: int)
signal ability_resolved(player: int, ability_id: String, target_board_idx: int,
	target_cell_idx: int, affected_cells: Array)
signal ability_state_changed()
signal move_rejected(reason: String, board_idx: int, cell_idx: int)
signal active_board_released(reason: String, board_idx: int, player: int)

# --- Состояние ---
var board: BoardLogic = BoardLogic.new()
var ability_system = AbilitySystemScript.new()
var mode: Mode = Mode.PVP
var game_active: bool = false
var game_won_by: int = BoardLogic.EMPTY
var player1_character = PLAYER1_CHARACTER
var player2_character = PLAYER2_CHARACTER

# --- Прокси-свойства для удобства ---
var current_player: int:
	get: return board.current_player

var active_board: int:
	get: return board.active_board


## Начинает новую партию
func start_game(game_mode: Mode = Mode.PVP, new_player1_character = null,
		new_player2_character = null) -> void:
	mode = game_mode
	game_won_by = BoardLogic.EMPTY
	if new_player1_character != null:
		player1_character = new_player1_character
	if new_player2_character != null:
		player2_character = new_player2_character
	board.reset()
	_setup_abilities()
	game_active = true
	emit_signal("ability_state_changed")


## Выполняет ход. Возвращает false если игра неактивна или ход невалиден.
func make_move(board_idx: int, cell_idx: int) -> bool:
	if not game_active:
		_reject_move("inactive_game", board_idx, cell_idx)
		return false

	var prev_active: int = board.active_board
	var moving_player: int = board.current_player

	if not ability_system.can_player_move_to_board(moving_player, board_idx):
		_reject_move("frozen_board", board_idx, cell_idx)
		return false

	var rejection_reason := _get_move_rejection_reason(board_idx, cell_idx)
	if not rejection_reason.is_empty():
		_reject_move(rejection_reason, board_idx, cell_idx)
		return false

	if not board.make_move(board_idx, cell_idx):
		_reject_move("invalid_move", board_idx, cell_idx)
		return false

	ability_system.after_valid_move(moving_player, board)
	_release_frozen_active_board_for_current_player()

	emit_signal("move_made", board_idx, cell_idx, moving_player)
	emit_signal("ability_state_changed")

	# Проверяем победу на малой доске
	var small_winner: int = board.board_winners[board_idx]
	if small_winner != BoardLogic.EMPTY:
		var meta_winner: int = board.check_meta_win()
		if meta_winner != BoardLogic.EMPTY:
			# Победа в партии
			game_active = false
			game_won_by = meta_winner
			emit_signal("board_won", board_idx, small_winner)
			emit_signal("game_won", meta_winner)
			return true
		else:
			emit_signal("board_won", board_idx, small_winner)

	# Сигнал смены активной доски (если изменилась)
	if board.active_board != prev_active:
		emit_signal("active_board_changed", board.active_board)

	if board.get_valid_moves().is_empty():
		game_active = false
		emit_signal("game_draw")
		return true

	emit_signal("turn_changed", board.current_player)

	return true


## Сбрасывает до начального состояния без старта
func reset() -> void:
	board.reset()
	_setup_abilities()
	game_active = false
	game_won_by = BoardLogic.EMPTY


func use_ability(target_board_idx: int, target_cell_idx: int = -1) -> bool:
	if not game_active:
		return false

	var player: int = board.current_player
	var ability_id: String = ability_system.get_ability_id(player)
	var prev_active: int = board.active_board

	if not ability_system.use_ability(player, target_board_idx, board, target_cell_idx):
		return false

	var affected_cells := ability_system.get_last_affected_cells()
	emit_signal("ability_used", player, ability_id, target_board_idx)
	emit_signal("ability_resolved", player, ability_id, target_board_idx, target_cell_idx,
		affected_cells)
	emit_signal("ability_state_changed")
	if board.active_board != prev_active:
		if ability_id == AbilitySystemScript.ABILITY_FREEZE_BOARD \
				and ability_system.is_board_frozen_for_player(board.current_player, prev_active):
			emit_signal("active_board_released", "frozen_board", prev_active, board.current_player)
		emit_signal("active_board_changed", board.active_board)
	return true


func can_current_player_use_ability() -> bool:
	return game_active and ability_system.can_use_ability(board.current_player)


func is_board_frozen_for_player(player: int, board_idx: int) -> bool:
	return ability_system.is_board_frozen_for_player(player, board_idx)


func is_board_frozen(board_idx: int) -> bool:
	return ability_system.is_board_frozen(board_idx)


func get_current_character():
	return ability_system.get_character_for_player(board.current_player)


func get_character_for_player(player: int):
	return ability_system.get_character_for_player(player)


# --- Приватные ---

func _other_player(player: int) -> int:
	return BoardLogic.PLAYER2 if player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1


func _setup_abilities() -> void:
	ability_system.setup_characters(player1_character, player2_character)


func _get_move_rejection_reason(board_idx: int, cell_idx: int) -> String:
	if board_idx < 0 or board_idx > 8 or cell_idx < 0 or cell_idx > 8:
		return "invalid_move"
	if board.active_board != BoardLogic.FREE_CHOICE and board.active_board != board_idx:
		return "wrong_board"
	if _is_board_finished(board_idx):
		return "finished_board"
	if board.small_boards[board_idx][cell_idx] != BoardLogic.EMPTY:
		return "occupied_cell"
	return ""


func _is_board_finished(board_idx: int) -> bool:
	if board.board_winners[board_idx] != BoardLogic.EMPTY:
		return true
	return board.is_board_full(board_idx)


func _reject_move(reason: String, board_idx: int, cell_idx: int) -> void:
	emit_signal("move_rejected", reason, board_idx, cell_idx)


func _release_frozen_active_board_for_current_player() -> void:
	if board.active_board == BoardLogic.FREE_CHOICE:
		return
	if ability_system.is_board_frozen_for_player(board.current_player, board.active_board):
		var released_board_idx := board.active_board
		var released_player := board.current_player
		board.active_board = BoardLogic.FREE_CHOICE
		emit_signal("active_board_released", "frozen_board", released_board_idx, released_player)
