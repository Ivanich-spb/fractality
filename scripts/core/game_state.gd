class_name GameState
extends Node

## Управляет состоянием партии, делегирует логику BoardLogic.
## Эмитит сигналы для UI и визуальных компонентов.

enum Mode { PVP, PVE, CAMPAIGN }

# --- Сигналы ---
signal move_made(board_idx: int, cell_idx: int, player: int)
signal board_won(board_idx: int, player: int)
signal game_won(player: int)
signal game_draw()
signal active_board_changed(board_idx: int)
signal turn_changed(player: int)

# --- Состояние ---
var board: BoardLogic = BoardLogic.new()
var mode: Mode = Mode.PVP
var game_active: bool = false
var game_won_by: int = BoardLogic.EMPTY

# --- Прокси-свойства для удобства ---
var current_player: int:
	get: return board.current_player

var active_board: int:
	get: return board.active_board


## Начинает новую партию
func start_game(game_mode: Mode = Mode.PVP) -> void:
	mode = game_mode
	game_won_by = BoardLogic.EMPTY
	board.reset()
	game_active = true


## Выполняет ход. Возвращает false если игра неактивна или ход невалиден.
func make_move(board_idx: int, cell_idx: int) -> bool:
	if not game_active:
		return false

	var prev_active: int = board.active_board

	if not board.make_move(board_idx, cell_idx):
		return false

	emit_signal("move_made", board_idx, cell_idx, _other_player(board.current_player))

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
	game_active = false
	game_won_by = BoardLogic.EMPTY


# --- Приватные ---

func _other_player(player: int) -> int:
	return BoardLogic.PLAYER2 if player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
