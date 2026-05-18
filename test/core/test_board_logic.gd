extends GutTest

## Тесты для BoardLogic — пишутся ДО реализации (RED фаза TDD)
## BoardLogic — чистая логика Ultimate Tic-Tac-Toe без Node

var game: BoardLogic

const EMPTY      := 0
const PLAYER1    := 1  # X (крестики)
const PLAYER2    := 2  # O (нолики)
const FREE_CHOICE := -1


func before_each() -> void:
	game = BoardLogic.new()


# --- Начальное состояние ---

func test_empty_board_has_no_winner() -> void:
	assert_eq(game.check_meta_win(), EMPTY, "Новая игра — победителя нет")

func test_initial_active_board_is_free_choice() -> void:
	assert_eq(game.active_board, FREE_CHOICE, "В начале игры можно ходить на любую доску")

func test_initial_current_player_is_player1() -> void:
	assert_eq(game.current_player, PLAYER1, "Первым ходит игрок 1")

func test_all_cells_empty_at_start() -> void:
	var moves: Array = game.get_valid_moves()
	assert_eq(moves.size(), 81, "В начале доступны все 81 клетка")


# --- Ходы ---

func test_make_valid_move_returns_true() -> void:
	var result: bool = game.make_move(0, 0)
	assert_true(result, "Валидный ход возвращает true")

func test_make_move_on_occupied_cell_returns_false() -> void:
	game.make_move(0, 0)
	game.make_move(0, 1)  # ход игрока 2 на доску 0 (куда направил игрок 1)
	# игрок 1 пытается занять уже занятую клетку
	var result: bool = game.make_move(0, 0)
	assert_false(result, "Ход на занятую клетку возвращает false")

func test_make_move_on_wrong_board_returns_false() -> void:
	game.make_move(0, 4)  # игрок 1 ходит в клетку 4 на доске 0 → следующий должен идти на доску 4
	var result: bool = game.make_move(0, 0)  # игрок 2 пытается ходить на доску 0 — неверно
	assert_false(result, "Ход на неактивную доску возвращает false")

func test_turn_switches_after_valid_move() -> void:
	game.make_move(0, 0)
	assert_eq(game.current_player, PLAYER2, "После хода игрока 1 ходит игрок 2")

func test_turn_does_not_switch_after_invalid_move() -> void:
	game.make_move(0, 0)
	game.make_move(0, 0)  # невалидный — занято
	assert_eq(game.current_player, PLAYER2, "После невалидного хода ход не переходит")


# --- Активная доска ---

func test_active_board_changes_after_move() -> void:
	game.make_move(0, 3)  # P1 на доску 0, клетку 3 → active_board станет 3
	assert_eq(game.active_board, 3, "После хода в клетку 3 активная доска = 3")

func test_free_choice_when_sent_to_won_board() -> void:
	_player1_wins_board(4)
	assert_eq(game.active_board, FREE_CHOICE, "Если целевая доска выиграна — свободный выбор")

func test_free_choice_when_sent_to_full_board() -> void:
	_fill_board_draw(5)
	assert_eq(game.active_board, FREE_CHOICE, "Если целевая доска полная — свободный выбор")


# --- Победа на малой доске ---

func test_horizontal_win_detected() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, PLAYER1, PLAYER1, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY])
	assert_eq(board.check_small_win(0), PLAYER1, "Горизонтальная победа определяется")

func test_vertical_win_detected() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, EMPTY, EMPTY, PLAYER1, EMPTY, EMPTY, PLAYER1, EMPTY, EMPTY])
	assert_eq(board.check_small_win(0), PLAYER1, "Вертикальная победа определяется")

func test_diagonal_win_detected() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, EMPTY, EMPTY, EMPTY, PLAYER1, EMPTY, EMPTY, EMPTY, PLAYER1])
	assert_eq(board.check_small_win(0), PLAYER1, "Диагональная победа определяется")

func test_no_win_on_incomplete_board() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, PLAYER2, PLAYER1, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY])
	assert_eq(board.check_small_win(0), EMPTY, "Нет победы на незаконченной доске")

func test_draw_on_full_board() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, PLAYER2, PLAYER1,
								PLAYER1, PLAYER2, PLAYER2,
								PLAYER2, PLAYER1, PLAYER1])
	assert_eq(board.check_small_win(0), EMPTY, "Полная доска без победителя — ничья (0)")
	assert_true(board.is_board_full(0), "Полная доска определяется")


# --- Победа на мета-доске ---

func test_meta_win_detected() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_meta_wins(board, [PLAYER1, PLAYER1, PLAYER1,
						   EMPTY,   EMPTY,   EMPTY,
						   EMPTY,   EMPTY,   EMPTY])
	assert_eq(board.check_meta_win(), PLAYER1, "Победа на мета-доске определяется")

func test_no_meta_win_without_three_in_row() -> void:
	var board: BoardLogic = BoardLogic.new()
	_set_meta_wins(board, [PLAYER1, PLAYER2, PLAYER1,
						   EMPTY,   EMPTY,   EMPTY,
						   EMPTY,   EMPTY,   EMPTY])
	assert_eq(board.check_meta_win(), EMPTY, "Без трёх в ряд победы нет")


# --- Валидные ходы ---

func test_get_valid_moves_respects_active_board() -> void:
	game.make_move(0, 2)  # P1 на доску 0, клетку 2 → active_board станет 2
	var moves: Array = game.get_valid_moves()
	for move: Vector2i in moves:
		assert_eq(move.x, 2, "Все валидные ходы должны быть на активной доске 2")

func test_get_valid_moves_free_choice_returns_all_boards() -> void:
	var moves: Array = game.get_valid_moves()
	var boards_used: Dictionary = {}
	for move: Vector2i in moves:
		boards_used[move.x] = true
	assert_eq(boards_used.size(), 9, "При свободном выборе доступны все 9 досок")


# --- Отмена хода (make/undo для AI-симуляции) ---

func test_undo_move_restores_cell() -> void:
	game.make_move(0, 0)
	game.undo_move()
	assert_eq(game.small_boards[0][0], EMPTY, "undo очищает занятую клетку")

func test_undo_move_restores_current_player() -> void:
	game.make_move(0, 0)  # ход переходит к PLAYER2
	game.undo_move()
	assert_eq(game.current_player, PLAYER1, "undo возвращает ход прежнему игроку")

func test_undo_move_restores_active_board() -> void:
	game.make_move(0, 3)  # активная доска становится 3
	game.undo_move()
	assert_eq(game.active_board, FREE_CHOICE, "undo восстанавливает прежнюю активную доску")

func test_undo_move_restores_board_winner() -> void:
	# PLAYER1 завершает доску 0 победным ходом
	game.small_boards[0][0] = PLAYER1
	game.small_boards[0][1] = PLAYER1
	game.active_board = 0
	game.current_player = PLAYER1
	game.make_move(0, 2)
	assert_eq(game.board_winners[0], PLAYER1, "победный ход проставляет победителя доски")
	game.undo_move()
	assert_eq(game.board_winners[0], EMPTY, "undo снимает победителя доски")

func test_undo_on_empty_stack_returns_false() -> void:
	assert_false(game.undo_move(), "undo без ходов возвращает false")

func test_make_undo_roundtrip_equals_original() -> void:
	# Серия валидных ходов, затем полная отмена — состояние как у новой игры
	game.make_move(0, 0)
	game.make_move(0, 1)
	game.make_move(1, 4)
	game.undo_move()
	game.undo_move()
	game.undo_move()
	var fresh: BoardLogic = BoardLogic.new()
	assert_eq(game.small_boards, fresh.small_boards, "клетки совпадают с новой игрой")
	assert_eq(game.board_winners, fresh.board_winners, "победители досок совпадают")
	assert_eq(game.active_board, fresh.active_board, "активная доска совпадает")
	assert_eq(game.current_player, fresh.current_player, "текущий игрок совпадает")
	assert_false(game.undo_move(), "стек отмены пуст после полного roundtrip")


# --- Вспомогательные методы ---

## Напрямую задаёт состояние малой доски (обход для юнит-тестов)
func _set_small_board(board: BoardLogic, board_idx: int, cells: Array) -> void:
	for i: int in 9:
		board.small_boards[board_idx][i] = cells[i]

## Напрямую задаёт победителей мета-доски
func _set_meta_wins(board: BoardLogic, winners: Array) -> void:
	for i: int in 9:
		board.board_winners[i] = winners[i]

## Игрок 1 выигрывает доску board_idx (первая строка)
func _player1_wins_board(board_idx: int) -> void:
	game.small_boards[board_idx][0] = PLAYER1
	game.small_boards[board_idx][1] = PLAYER1
	game.small_boards[board_idx][2] = PLAYER1
	game.board_winners[board_idx] = PLAYER1

## Заполняет доску ничьёй
func _fill_board_draw(board_idx: int) -> void:
	var draw_state: Array = [PLAYER1, PLAYER2, PLAYER1,
							 PLAYER1, PLAYER2, PLAYER2,
							 PLAYER2, PLAYER1, PLAYER1]
	for i: int in 9:
		game.small_boards[board_idx][i] = draw_state[i]
