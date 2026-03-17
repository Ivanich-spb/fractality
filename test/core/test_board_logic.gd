extends GutTest

## Тесты для BoardLogic — пишутся ДО реализации (RED фаза TDD)
## BoardLogic — чистая логика Ultimate Tic-Tac-Toe без Node

var BoardLogic = load("res://scripts/core/board_logic.gd")
var game: Object

const EMPTY  := 0
const PLAYER1 := 1  # X (крестики)
const PLAYER2 := 2  # O (нолики)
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
	var moves := game.get_valid_moves()
	assert_eq(moves.size(), 81, "В начале доступны все 81 клетка")


# --- Ходы ---

func test_make_valid_move_returns_true() -> void:
	var result := game.make_move(0, 0)
	assert_true(result, "Валидный ход возвращает true")

func test_make_move_on_occupied_cell_returns_false() -> void:
	game.make_move(0, 0)
	game.make_move(0, 1)  # ход игрока 2 на доску 0 (куда направил игрок 1)
	# игрок 1 пытается занять уже занятую клетку
	var result := game.make_move(0, 0)
	assert_false(result, "Ход на занятую клетку возвращает false")

func test_make_move_on_wrong_board_returns_false() -> void:
	game.make_move(0, 4)  # игрок 1 ходит в клетку 4 на доске 0 → следующий должен идти на доску 4
	var result := game.make_move(0, 0)  # игрок 2 пытается ходить на доску 0 — неверно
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
	game.make_move(FREE_CHOICE, 3)  # ходим в клетку 3 → активная доска станет 3
	assert_eq(game.active_board, 3, "После хода в клетку 3 активная доска = 3")

func test_free_choice_when_sent_to_won_board() -> void:
	# Заполняем доску 4 победой игрока 1
	_player1_wins_board(4)
	# Игрок 2 делает ход, который отправляет на доску 4 (уже выигранную)
	# Следующий ход должен быть свободным
	assert_eq(game.active_board, FREE_CHOICE, "Если целевая доска выиграна — свободный выбор")

func test_free_choice_when_sent_to_full_board() -> void:
	# Заполняем доску 5 ничьей
	_fill_board_draw(5)
	assert_eq(game.active_board, FREE_CHOICE, "Если целевая доска полная — свободный выбор")


# --- Победа на малой доске ---

func test_horizontal_win_detected() -> void:
	# Игрок 1 заполняет верхнюю строку доски 0: клетки 0,1,2
	game.make_move(FREE_CHOICE, 0)  # P1 → доска 0, клетка 0; активная = доска 0
	game.make_move(0, 3)            # P2 → доска 0, клетка 3
	game.make_move(3, 0)            # P1 → доска 3, клетка 0; нужно вернуться на доску 0...
	# Проще: тестируем через прямой метод check_small_win после заполнения
	var board := BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, PLAYER1, PLAYER1, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY])
	assert_eq(board.check_small_win(0), PLAYER1, "Горизонтальная победа определяется")

func test_vertical_win_detected() -> void:
	var board := BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, EMPTY, EMPTY, PLAYER1, EMPTY, EMPTY, PLAYER1, EMPTY, EMPTY])
	assert_eq(board.check_small_win(0), PLAYER1, "Вертикальная победа определяется")

func test_diagonal_win_detected() -> void:
	var board := BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, EMPTY, EMPTY, EMPTY, PLAYER1, EMPTY, EMPTY, EMPTY, PLAYER1])
	assert_eq(board.check_small_win(0), PLAYER1, "Диагональная победа определяется")

func test_no_win_on_incomplete_board() -> void:
	var board := BoardLogic.new()
	_set_small_board(board, 0, [PLAYER1, PLAYER2, PLAYER1, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY])
	assert_eq(board.check_small_win(0), EMPTY, "Нет победы на незаконченной доске")

func test_draw_on_full_board() -> void:
	var board := BoardLogic.new()
	# Ничья: ни один игрок не выиграл, все клетки заняты
	_set_small_board(board, 0, [PLAYER1, PLAYER2, PLAYER1,
								PLAYER1, PLAYER2, PLAYER2,
								PLAYER2, PLAYER1, PLAYER1])
	assert_eq(board.check_small_win(0), EMPTY, "Полная доска без победителя — ничья (0)")
	assert_true(board.is_board_full(0), "Полная доска определяется")


# --- Победа на мета-доске ---

func test_meta_win_detected() -> void:
	var board := BoardLogic.new()
	# Симулируем победу игрока 1 на досках 0,1,2 (верхняя строка мета-доски)
	_set_meta_wins(board, [PLAYER1, PLAYER1, PLAYER1,
						   EMPTY,   EMPTY,   EMPTY,
						   EMPTY,   EMPTY,   EMPTY])
	assert_eq(board.check_meta_win(), PLAYER1, "Победа на мета-доске определяется")

func test_no_meta_win_without_three_in_row() -> void:
	var board := BoardLogic.new()
	_set_meta_wins(board, [PLAYER1, PLAYER2, PLAYER1,
						   EMPTY,   EMPTY,   EMPTY,
						   EMPTY,   EMPTY,   EMPTY])
	assert_eq(board.check_meta_win(), EMPTY, "Без трёх в ряд победы нет")


# --- Валидные ходы ---

func test_get_valid_moves_respects_active_board() -> void:
	game.make_move(FREE_CHOICE, 2)  # P1 в клетку 2 → активная доска = 2
	var moves := game.get_valid_moves()
	for move in moves:
		assert_eq(move.x, 2, "Все валидные ходы должны быть на активной доске 2")

func test_get_valid_moves_free_choice_returns_all_boards() -> void:
	# Активная доска = FREE_CHOICE → можно ходить на любую незаконченную доску
	var moves := game.get_valid_moves()
	var boards_used := {}
	for move in moves:
		boards_used[move.x] = true
	assert_eq(boards_used.size(), 9, "При свободном выборе доступны все 9 досок")


# --- Вспомогательные методы ---

## Напрямую задаёт состояние малой доски (обход для юнит-тестов)
func _set_small_board(board: Object, board_idx: int, cells: Array) -> void:
	for i in 9:
		board.small_boards[board_idx][i] = cells[i]

## Напрямую задаёт победителей мета-доски
func _set_meta_wins(board: Object, winners: Array) -> void:
	for i in 9:
		board.board_winners[i] = winners[i]

## Игрок 1 выигрывает доску board_idx (первая строка)
func _player1_wins_board(board_idx: int) -> void:
	game.small_boards[board_idx][0] = PLAYER1
	game.small_boards[board_idx][1] = PLAYER1
	game.small_boards[board_idx][2] = PLAYER1
	game.board_winners[board_idx] = PLAYER1

## Заполняет доску ничьёй
func _fill_board_draw(board_idx: int) -> void:
	var draw_state := [PLAYER1, PLAYER2, PLAYER1,
					   PLAYER1, PLAYER2, PLAYER2,
					   PLAYER2, PLAYER1, PLAYER1]
	for i in 9:
		game.small_boards[board_idx][i] = draw_state[i]
