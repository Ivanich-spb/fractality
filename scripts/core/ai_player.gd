class_name AIPlayer
extends RefCounted

## Minimax AI с alpha-beta pruning, iterative deepening и тайм-бюджетом.
## Работает на самой BoardLogic через make/undo — состояние не клонируется
## на каждом узле дерева. Жёсткий wall-clock deadline гарантирует, что поиск
## не зафризит однопоточный Web-WASM.

enum Difficulty { EASY, MEDIUM, HARD, EXTRA_HARD }

## Потолок глубины iterative deepening (реальный ограничитель — время)
const MAX_DEPTH_BY_DIFFICULTY := {
	Difficulty.EASY:       2,
	Difficulty.MEDIUM:     6,
	Difficulty.HARD:       9,
	Difficulty.EXTRA_HARD: 12,
}

## Тайм-бюджет «обдумывания» в миллисекундах по уровням сложности
const TIME_BUDGET_MS_BY_DIFFICULTY := {
	Difficulty.EASY:       400,
	Difficulty.MEDIUM:     1000,
	Difficulty.HARD:       2000,
	Difficulty.EXTRA_HARD: 3000,
}

## Вероятность случайного хода для Easy (0.0 - 1.0)
const EASY_RANDOM_CHANCE := 0.80

## Сколько корневых ходов обсчитывать между кадрами в async-режиме
const ROOT_MOVES_PER_FRAME := 1

const INVALID_MOVE := Vector2i(-1, -1)
const WIN_SCORE    := 1000
const LOSE_SCORE   := -1000
## Заведомо шире любой возможной оценки — для начального окна alpha-beta
const SCORE_INF    := 1000000

# --- Состояние текущего поиска ---
var _deadline_ms: int = 0
var _aborted: bool = false
var _ai_player_side: int = BoardLogic.PLAYER2


## Синхронный выбор хода — используется тестами и как fallback.
## blocked_boards — доски, недоступные AI (активный freeze соперника).
## time_budget_ms = -1 → бюджет по сложности; иначе явный override.
func get_move(board: BoardLogic, difficulty: Difficulty,
		blocked_boards: Array = [], time_budget_ms: int = -1) -> Vector2i:
	var moves: Array = _root_moves(board, blocked_boards)
	if moves.is_empty():
		return INVALID_MOVE

	var shortcut := _shortcut_move(board, difficulty, moves)
	if shortcut != INVALID_MOVE:
		return shortcut

	_begin_search(board, difficulty, time_budget_ms)
	var best_move: Vector2i = moves[0]
	var max_depth: int = MAX_DEPTH_BY_DIFFICULTY[difficulty]
	for depth in range(1, max_depth + 1):
		if _time_up():
			break
		var result := _search_root(board, moves, depth)
		if not result["completed"]:
			break
		best_move = result["move"]
		moves = _promote(moves, best_move)
	return best_move


## Асинхронный выбор хода: дробит поиск по кадрам, не фризит UI.
## scene_tree нужен для await между корневыми ходами; может быть null.
func get_move_async(board: BoardLogic, difficulty: Difficulty, scene_tree: SceneTree,
		blocked_boards: Array = [], time_budget_ms: int = -1) -> Vector2i:
	var moves: Array = _root_moves(board, blocked_boards)
	if moves.is_empty():
		return INVALID_MOVE

	var shortcut := _shortcut_move(board, difficulty, moves)
	if shortcut != INVALID_MOVE:
		return shortcut

	_begin_search(board, difficulty, time_budget_ms)
	var best_move: Vector2i = moves[0]
	var max_depth: int = MAX_DEPTH_BY_DIFFICULTY[difficulty]
	for depth in range(1, max_depth + 1):
		if _time_up():
			break
		var result: Dictionary = await _search_root_async(board, moves, depth, scene_tree)
		if not result["completed"]:
			break
		best_move = result["move"]
		moves = _promote(moves, best_move)
	return best_move


# --- Подготовка поиска ---

func _begin_search(board: BoardLogic, difficulty: Difficulty, time_budget_ms: int) -> void:
	var budget: int = time_budget_ms
	if budget < 0:
		budget = TIME_BUDGET_MS_BY_DIFFICULTY[difficulty]
	_deadline_ms = Time.get_ticks_msec() + budget
	_aborted = false
	_ai_player_side = board.current_player


func _time_up() -> bool:
	return Time.get_ticks_msec() >= _deadline_ms


## Корневые ходы: валидные, отфильтрованные по blocked_boards и упорядоченные.
func _root_moves(board: BoardLogic, blocked_boards: Array) -> Array:
	var moves: Array = board.get_valid_moves()
	if not blocked_boards.is_empty():
		var filtered: Array = []
		for move: Vector2i in moves:
			if not blocked_boards.has(move.x):
				filtered.append(move)
		# safety: если фильтр опустошает список — играем без него
		if not filtered.is_empty():
			moves = filtered
	return _order_moves(board, moves, board.current_player)


## Быстрые ходы без полного поиска: случайный для Easy, центр в пустом дебюте.
func _shortcut_move(board: BoardLogic, difficulty: Difficulty, moves: Array) -> Vector2i:
	if difficulty == Difficulty.EASY and randf() < EASY_RANDOM_CHANCE:
		return moves[randi() % moves.size()]
	if _is_empty_opening(board):
		var center := Vector2i(4, 4)
		return center if moves.has(center) else moves[0]
	return INVALID_MOVE


## Ставит ход move в начало списка (principal variation для следующей глубины).
func _promote(moves: Array, move: Vector2i) -> Array:
	if moves.is_empty() or moves[0] == move:
		return moves
	var ordered: Array = [move]
	for other: Vector2i in moves:
		if other != move:
			ordered.append(other)
	return ordered


# --- Корневой перебор ---

func _search_root(board: BoardLogic, moves: Array, depth: int) -> Dictionary:
	var best_score: int = -SCORE_INF
	var best_move: Vector2i = moves[0]
	var alpha: int = -SCORE_INF
	for move: Vector2i in moves:
		board.make_move(move.x, move.y)
		var score: int = _minimax(board, depth - 1, alpha, SCORE_INF, false)
		board.undo_move()
		if _aborted:
			return {"completed": false, "move": best_move}
		if score > best_score:
			best_score = score
			best_move = move
		alpha = max(alpha, best_score)
	return {"completed": true, "move": best_move}


func _search_root_async(board: BoardLogic, moves: Array, depth: int,
		scene_tree: SceneTree) -> Dictionary:
	var best_score: int = -SCORE_INF
	var best_move: Vector2i = moves[0]
	var alpha: int = -SCORE_INF
	var processed: int = 0
	for move: Vector2i in moves:
		board.make_move(move.x, move.y)
		var score: int = _minimax(board, depth - 1, alpha, SCORE_INF, false)
		board.undo_move()
		if _aborted:
			return {"completed": false, "move": best_move}
		if score > best_score:
			best_score = score
			best_move = move
		alpha = max(alpha, best_score)
		processed += 1
		# Отдаём кадр UI — поиск не фризит вкладку даже на бюджете 2-3 с
		if scene_tree != null and processed % ROOT_MOVES_PER_FRAME == 0:
			await scene_tree.process_frame
	return {"completed": true, "move": best_move}


# --- Minimax с alpha-beta pruning ---

func _minimax(board: BoardLogic, depth: int, alpha: int, beta: int,
			  is_maximizing: bool) -> int:
	# Тайм-гард: при истечении бюджета поиск прерывается, результат отбросится
	if _aborted or Time.get_ticks_msec() >= _deadline_ms:
		_aborted = true
		return 0

	var winner: int = board.check_meta_win()
	if winner == _ai_player_side:
		return WIN_SCORE + depth  # быстрая победа ценнее
	if winner != BoardLogic.EMPTY:
		return LOSE_SCORE - depth  # быстрое поражение хуже

	var moves: Array = board.get_valid_moves()
	if moves.is_empty():
		return 0  # ничья — нейтральный исход
	if depth == 0:
		return _evaluate(board)

	moves = _order_moves(board, moves, board.current_player)

	if is_maximizing:
		var best: int = -SCORE_INF
		for move: Vector2i in moves:
			board.make_move(move.x, move.y)
			var score: int = _minimax(board, depth - 1, alpha, beta, false)
			board.undo_move()
			if _aborted:
				return best
			best = max(best, score)
			alpha = max(alpha, best)
			if beta <= alpha:
				break  # beta отсечение
		return best
	else:
		var best: int = SCORE_INF
		for move: Vector2i in moves:
			board.make_move(move.x, move.y)
			var score: int = _minimax(board, depth - 1, alpha, beta, true)
			board.undo_move()
			if _aborted:
				return best
			best = min(best, score)
			beta = min(beta, best)
			if beta <= alpha:
				break  # alpha отсечение
		return best


# --- Move ordering ---

## Дешёвая статическая сортировка: завершающие доску ходы → блокирующие → прочие.
## Ускоряет alpha-beta отсечения. Без аллокаций словарей и sort_custom.
func _order_moves(board: BoardLogic, moves: Array, player: int) -> Array:
	var opponent: int = _other(player)
	var winning: Array = []
	var blocking: Array = []
	var rest: Array = []
	for move: Vector2i in moves:
		var cells: Array = board.small_boards[move.x]
		if _completes_line(cells, move.y, player):
			winning.append(move)
		elif _completes_line(cells, move.y, opponent):
			blocking.append(move)
		else:
			rest.append(move)
	return winning + blocking + rest


## Завершит ли постановка player в cell_idx линию на доске cells.
func _completes_line(cells: Array, cell_idx: int, player: int) -> bool:
	for line: Array in BoardLogic.WIN_LINES:
		if not line.has(cell_idx):
			continue
		var player_count: int = 0
		var blocked: bool = false
		for idx: int in line:
			if idx == cell_idx:
				continue
			if cells[idx] == player:
				player_count += 1
			else:
				blocked = true
				break
		if not blocked and player_count == 2:
			return true
	return false


# --- Эвристика ---

## Эвристическая оценка позиции с точки зрения AI-игрока (_ai_player_side).
func _evaluate(board: BoardLogic) -> int:
	var ai_side: int = _ai_player_side
	var opponent: int = _other(ai_side)
	var score: int = 0

	# Очки за захваченные малые доски
	for b: int in 9:
		var winner: int = board.board_winners[b]
		if winner == ai_side:
			score += 10
		elif winner == opponent:
			score -= 10

	# 2-в-ряд на незавершённых малых досках (тактика)
	for b: int in 9:
		if board.board_winners[b] != BoardLogic.EMPTY:
			continue
		score += _count_two_in_row(board.small_boards[b], ai_side) * 4
		score -= _count_two_in_row(board.small_boards[b], opponent) * 4

	# 2-в-ряд на мета-доске — близкая победа партии, высокий вес
	score += _count_two_in_row(board.board_winners, ai_side) * 8
	score -= _count_two_in_row(board.board_winners, opponent) * 8

	# Потенциальные линии на мета-доске
	score += _count_potential_lines(board.board_winners, ai_side) * 3
	score -= _count_potential_lines(board.board_winners, opponent) * 3

	return score


## Считает линии где у игрока ровно 2 фигуры и третья клетка пуста.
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


## Считает линии где есть хотя бы одна фигура игрока и нет чужих.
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


func _other(player: int) -> int:
	return BoardLogic.PLAYER2 if player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
