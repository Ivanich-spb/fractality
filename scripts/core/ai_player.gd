class_name AIPlayer
extends RefCounted

## Minimax AI с alpha-beta pruning для Ultimate Tic-Tac-Toe.
## Работает на копии BoardLogic — оригинальное состояние не мутирует.

enum Difficulty { EASY, MEDIUM, HARD, EXTRA_HARD }

## Максимальная глубина поиска по уровням сложности
const DEPTH_BY_DIFFICULTY := {
	Difficulty.EASY:       1,
	Difficulty.MEDIUM:     3,
	Difficulty.HARD:       5,
	Difficulty.EXTRA_HARD: 7,
}

## Вероятность случайного хода для Easy (0.0 - 1.0)
const EASY_RANDOM_CHANCE := 0.80

const INVALID_MOVE := Vector2i(-1, -1)
const WIN_SCORE    := 1000
const LOSE_SCORE   := -1000


## Возвращает лучший ход для текущего игрока в board.
## Если ходов нет — возвращает INVALID_MOVE.
func get_move(board: BoardLogic, difficulty: Difficulty) -> Vector2i:
	var moves: Array = board.get_valid_moves()
	if moves.is_empty():
		return INVALID_MOVE

	# Easy: с вероятностью EASY_RANDOM_CHANCE делаем случайный ход
	if difficulty == Difficulty.EASY and randf() < EASY_RANDOM_CHANCE:
		return moves[randi() % moves.size()]

	if _is_empty_opening(board):
		var center := Vector2i(4, 4)
		return center if moves.has(center) else moves[0]

	var depth: int = DEPTH_BY_DIFFICULTY[difficulty]
	var ai_player: int = board.current_player

	var best_move: Vector2i = moves[0]
	var best_score: int = LOSE_SCORE - 1

	for move: Vector2i in moves:
		var copy: BoardLogic = board.clone()
		copy.make_move(move.x, move.y)
		var score: int = _minimax(copy, depth - 1, LOSE_SCORE, WIN_SCORE, false, ai_player)
		if score > best_score:
			best_score = score
			best_move = move

	return best_move


# --- Minimax с alpha-beta pruning ---

func _minimax(board: BoardLogic, depth: int, alpha: int, beta: int,
			  is_maximizing: bool, ai_player: int) -> int:

	# Терминальные состояния
	var winner: int = board.check_meta_win()
	if winner == ai_player:
		return WIN_SCORE + depth  # быстрая победа ценнее
	if winner != BoardLogic.EMPTY:
		return LOSE_SCORE - depth  # быстрое поражение хуже

	var moves: Array = board.get_valid_moves()
	if moves.is_empty() or depth == 0:
		return _evaluate(board, ai_player)

	if is_maximizing:
		var best: int = LOSE_SCORE - 1
		for move: Vector2i in moves:
			var copy: BoardLogic = board.clone()
			copy.make_move(move.x, move.y)
			var score: int = _minimax(copy, depth - 1, alpha, beta, false, ai_player)
			best = max(best, score)
			alpha = max(alpha, best)
			if beta <= alpha:
				break  # beta отсечение
		return best
	else:
		var best: int = WIN_SCORE + 1
		for move: Vector2i in moves:
			var copy: BoardLogic = board.clone()
			copy.make_move(move.x, move.y)
			var score: int = _minimax(copy, depth - 1, alpha, beta, true, ai_player)
			best = min(best, score)
			beta = min(beta, best)
			if beta <= alpha:
				break  # alpha отсечение
		return best


## Эвристическая оценка позиции для AI игрока.
## Считает выигранные доски, 2-в-ряд угрозы, потенциальные линии.
func _evaluate(board: BoardLogic, ai_player: int) -> int:
	var opponent: int = BoardLogic.PLAYER2 if ai_player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
	var score: int = 0

	# Очки за захваченные малые доски
	for b: int in 9:
		var winner: int = board.board_winners[b]
		if winner == ai_player:
			score += 10
		elif winner == opponent:
			score -= 10

	# Штраф/бонус за 2-в-ряд на малых досках (важно для тактики)
	for b: int in 9:
		if board.board_winners[b] != BoardLogic.EMPTY:
			continue  # доска уже завершена
		score += _count_two_in_row(board.small_boards[b], ai_player) * 4
		score -= _count_two_in_row(board.small_boards[b], opponent) * 4

	# Очки за потенциальные линии на мета-доске
	score += _count_potential_lines(board.board_winners, ai_player) * 3
	score -= _count_potential_lines(board.board_winners, opponent) * 3

	return score


## Считает количество линий где у игрока ровно 2 фигуры и третья клетка пуста.
func _count_two_in_row(cells: Array, player: int) -> int:
	var count: int = 0
	for line: Array in BoardLogic.WIN_LINES:
		var player_count: int = 0
		var empty_count: int = 0
		for idx: int in line:
			if cells[idx] == player:
				player_count += 1
			elif cells[idx] == BoardLogic.EMPTY:
				empty_count += 1
		if player_count == 2 and empty_count == 1:
			count += 1
	return count


## Считает линии где есть хотя бы одна фигура и нет чужих.
func _count_potential_lines(cells: Array, player: int) -> int:
	var count: int = 0
	for line: Array in BoardLogic.WIN_LINES:
		var has_player: bool = false
		var blocked: bool = false
		for idx: int in line:
			var cell: int = cells[idx]
			if cell == player:
				has_player = true
			elif cell != BoardLogic.EMPTY:
				blocked = true
				break
		if has_player and not blocked:
			count += 1
	return count


func _is_empty_opening(board: BoardLogic) -> bool:
	if board.active_board != BoardLogic.FREE_CHOICE:
		return false
	for winner: int in board.board_winners:
		if winner != BoardLogic.EMPTY:
			return false
	for small_board: Array in board.small_boards:
		for cell: int in small_board:
			if cell != BoardLogic.EMPTY:
				return false
	return true
