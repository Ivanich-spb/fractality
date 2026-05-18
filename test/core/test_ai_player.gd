extends GutTest

## Тесты для AIPlayer — RED фаза TDD
## AIPlayer принимает BoardLogic и возвращает лучший ход

var ai: AIPlayer
var board: BoardLogic

const EMPTY   := 0
const PLAYER1 := 1  # X — ходит первым (человек)
const PLAYER2 := 2  # O — AI


func before_each() -> void:
	ai = AIPlayer.new()
	board = BoardLogic.new()


# --- Базовое поведение ---

func test_get_move_returns_valid_vector2i() -> void:
	var move: Vector2i = ai.get_move(board, AIPlayer.Difficulty.EASY)
	var valid: Array = board.get_valid_moves()
	assert_true(valid.has(move), "AI возвращает валидный ход")

func test_get_move_on_full_board_returns_invalid() -> void:
	_fill_board_completely()
	var move: Vector2i = ai.get_move(board, AIPlayer.Difficulty.EASY)
	assert_eq(move, Vector2i(-1, -1), "На заполненном поле AI возвращает (-1,-1)")

func test_get_move_respects_active_board() -> void:
	# P1 ходит на доску 0, клетку 3 → активная доска = 3
	board.make_move(0, 3)
	var move: Vector2i = ai.get_move(board, AIPlayer.Difficulty.MEDIUM, [], 400)
	assert_eq(move.x, 3, "AI ходит на активную доску")


# --- Тактика: берёт выигрышный ход ---

func test_ai_takes_winning_move_on_small_board() -> void:
	# P2 (AI) имеет два в ряд на доске 0, клетки 0 и 1 — должен взять клетку 2
	board.small_boards[0][0] = PLAYER2
	board.small_boards[0][1] = PLAYER2
	board.active_board = 0
	board.current_player = PLAYER2
	var move: Vector2i = ai.get_move(board, AIPlayer.Difficulty.HARD, [], 400)
	assert_eq(move, Vector2i(0, 2), "AI берёт выигрышный ход на малой доске")

func test_ai_blocks_opponent_win_on_small_board() -> void:
	# P1 имеет два в ряд на доске 0, клетки 3 и 4 — AI должен заблокировать клетку 5
	board.small_boards[0][3] = PLAYER1
	board.small_boards[0][4] = PLAYER1
	board.active_board = 0
	board.current_player = PLAYER2
	var move: Vector2i = ai.get_move(board, AIPlayer.Difficulty.HARD, [], 400)
	assert_eq(move, Vector2i(0, 5), "AI блокирует победный ход противника")


# --- Уровни сложности ---

func test_easy_ai_sometimes_makes_random_move() -> void:
	# Easy AI имеет 80% случайных ходов — запускаем много раз, ожидаем разброс
	var moves_set: Dictionary = {}
	for _i: int in 50:
		var b: BoardLogic = BoardLogic.new()
		var move: Vector2i = ai.get_move(b, AIPlayer.Difficulty.EASY)
		moves_set[move] = true
	# При 81 возможном ходе Easy должен выбирать разные
	assert_true(moves_set.size() > 1, "Easy AI делает разные ходы (не всегда одинаковый)")

func test_hard_ai_is_deterministic_on_simple_position() -> void:
	# На позиции с очевидным выигрышным ходом Hard AI всегда его выбирает
	board.small_boards[0][0] = PLAYER2
	board.small_boards[0][1] = PLAYER2
	board.active_board = 0
	board.current_player = PLAYER2
	var move1: Vector2i = ai.get_move(board, AIPlayer.Difficulty.HARD, [], 400)
	var move2: Vector2i = ai.get_move(board, AIPlayer.Difficulty.HARD, [], 400)
	assert_eq(move1, move2, "Hard AI детерминирован на очевидной позиции")


# --- Производительность и тайм-бюджет (для Web) ---

func test_ai_move_completes_in_time() -> void:
	# С явным малым бюджетом ход AI завершается быстро (страховка от фриза Web)
	board.small_boards[1][0] = PLAYER1  # не пустой дебют → реальный поиск
	board.current_player = PLAYER2
	var start: int = Time.get_ticks_msec()
	ai.get_move(board, AIPlayer.Difficulty.HARD, [], 400)
	var elapsed: int = Time.get_ticks_msec() - start
	assert_true(elapsed < 1500, str("AI думает ", elapsed, "ms — должен быть < 1500ms"))

func test_ai_respects_explicit_time_budget() -> void:
	# Явный бюджет 300ms ограничивает даже Extra Hard
	board.small_boards[1][0] = PLAYER1
	board.current_player = PLAYER2
	var start: int = Time.get_ticks_msec()
	ai.get_move(board, AIPlayer.Difficulty.EXTRA_HARD, [], 300)
	var elapsed: int = Time.get_ticks_msec() - start
	assert_true(elapsed < 900, str("Extra Hard с бюджетом 300ms думал ", elapsed, "ms"))

func test_ai_avoids_blocked_board() -> void:
	# blocked_boards исключает доски из поиска (учёт активного freeze соперника)
	board.small_boards[0][0] = PLAYER1  # не пустой дебют
	board.current_player = PLAYER2
	var move: Vector2i = ai.get_move(board, AIPlayer.Difficulty.MEDIUM,
		[0, 1, 2, 3, 4, 5, 6, 7], 400)
	assert_eq(move.x, 8, "AI не ходит в заблокированные доски, остаётся доска 8")

func test_get_move_async_returns_valid_move() -> void:
	# Асинхронный поиск (дробление по кадрам) возвращает валидный ход
	board.small_boards[1][0] = PLAYER1  # не пустой дебют → реальный поиск
	board.current_player = PLAYER2
	var move: Vector2i = await ai.get_move_async(
		board, AIPlayer.Difficulty.MEDIUM, get_tree(), [], 200)
	assert_true(board.get_valid_moves().has(move), "async AI возвращает валидный ход")


# --- Вспомогательные ---

func _fill_board_completely() -> void:
	# Заполняем всё поле (не считая логику побед — просто все клетки)
	for b: int in 9:
		for c: int in 9:
			board.small_boards[b][c] = PLAYER1 if (b + c) % 2 == 0 else PLAYER2
		# Помечаем все доски как завершённые
		board.board_winners[b] = PLAYER1
