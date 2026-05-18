class_name BoardLogic
extends RefCounted

## Чистая логика Ultimate Tic-Tac-Toe (без Node).
## Используется как GameState, так и AI для симуляции ходов.
##
## Поле: 9 малых досок (small_boards), каждая — 9 клеток.
## Клетки: 0=пусто, 1=игрок1 (X), 2=игрок2 (O).
## Правило: куда поставил фигуру внутри малой доски → туда противник идёт на мета-доске.

const EMPTY    := 0
const PLAYER1  := 1
const PLAYER2  := 2
const FREE_CHOICE := -1

## Победные комбинации для доски 3×3
const WIN_LINES := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],  # горизонтали
	[0, 3, 6], [1, 4, 7], [2, 5, 8],  # вертикали
	[0, 4, 8], [2, 4, 6],             # диагонали
]

## small_boards[i][j] — клетка j на малой доске i
var small_boards: Array = []

## Победитель каждой малой доски (0 = нет победителя / ничья-без-победителя)
var board_winners: Array = []

## Текущий активный игрок (1 или 2)
var current_player: int = PLAYER1

## Индекс активной малой доски (-1 = свободный выбор)
var active_board: int = FREE_CHOICE

## Стек записей для отмены ходов (используется AI-симуляцией)
var _undo_stack: Array = []


func _init() -> void:
	_reset()


## Сбрасывает состояние в начало игры
func reset() -> void:
	_reset()


## Выполняет ход: board_idx — малая доска, cell_idx — клетка (0-8).
## Возвращает true если ход валиден и выполнен.
func make_move(board_idx: int, cell_idx: int) -> bool:
	if not _is_valid_move(board_idx, cell_idx):
		return false

	# Запись для отмены хода: фиксируем всё, что меняет make_move
	_undo_stack.append({
		"board_idx": board_idx,
		"cell_idx": cell_idx,
		"prev_board_winner": board_winners[board_idx],
		"prev_active_board": active_board,
		"prev_current_player": current_player,
	})

	small_boards[board_idx][cell_idx] = current_player

	# Обновляем победителя малой доски
	var winner := check_small_win(board_idx)
	if winner != EMPTY:
		board_winners[board_idx] = winner
	elif is_board_full(board_idx):
		board_winners[board_idx] = EMPTY  # явная ничья

	# Следующая активная доска = индекс только что поставленной клетки
	var next_board := cell_idx
	if _is_board_finished(next_board):
		active_board = FREE_CHOICE
	else:
		active_board = next_board

	# Передаём ход другому игроку
	current_player = PLAYER2 if current_player == PLAYER1 else PLAYER1

	return true


## Отменяет последний выполненный ход (для AI-симуляции).
## Возвращает false если отменять нечего.
func undo_move() -> bool:
	if _undo_stack.is_empty():
		return false

	var record: Dictionary = _undo_stack.pop_back()
	var board_idx: int = record["board_idx"]
	var cell_idx: int = record["cell_idx"]

	small_boards[board_idx][cell_idx] = EMPTY
	board_winners[board_idx] = record["prev_board_winner"]
	active_board = record["prev_active_board"]
	current_player = record["prev_current_player"]
	return true


## Возвращает список валидных ходов как Array[Vector2i].
## Vector2i(board_idx, cell_idx)
func get_valid_moves() -> Array:
	var moves: Array = []

	if active_board == FREE_CHOICE:
		# Можно ходить на любую незаконченную доску
		for b in 9:
			if not _is_board_finished(b):
				for c in 9:
					if small_boards[b][c] == EMPTY:
						moves.append(Vector2i(b, c))
	else:
		# Только на активную доску
		for c in 9:
			if small_boards[active_board][c] == EMPTY:
				moves.append(Vector2i(active_board, c))

	return moves


## Проверяет победителя малой доски board_idx.
## Возвращает PLAYER1, PLAYER2 или EMPTY (нет победителя).
func check_small_win(board_idx: int) -> int:
	var cells: Array = small_boards[board_idx]
	return _check_win_in_cells(cells)


## Проверяет победителя мета-доски (доска из board_winners).
## Возвращает PLAYER1, PLAYER2 или EMPTY.
func check_meta_win() -> int:
	return _check_win_in_cells(board_winners)


## Возвращает true если все клетки доски заняты
func is_board_full(board_idx: int) -> bool:
	for cell in small_boards[board_idx]:
		if cell == EMPTY:
			return false
	return true


## Создаёт глубокую копию состояния (для AI симуляции)
func clone() -> BoardLogic:
	var copy := BoardLogic.new()
	copy.current_player = current_player
	copy.active_board = active_board
	copy.board_winners = board_winners.duplicate(true)
	copy.small_boards = []
	for b in 9:
		copy.small_boards.append(small_boards[b].duplicate())
	return copy


# --- Приватные методы ---

func _reset() -> void:
	current_player = PLAYER1
	active_board = FREE_CHOICE
	board_winners = []
	small_boards = []
	_undo_stack = []
	for _b in 9:
		board_winners.append(EMPTY)
		small_boards.append([EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY])


func _is_valid_move(board_idx: int, cell_idx: int) -> bool:
	# Неверный диапазон
	if board_idx < 0 or board_idx > 8:
		return false
	if cell_idx < 0 or cell_idx > 8:
		return false

	# Неверная активная доска
	if active_board != FREE_CHOICE and active_board != board_idx:
		return false

	# Доска уже завершена (выиграна или полная)
	if _is_board_finished(board_idx):
		return false

	# Клетка занята
	if small_boards[board_idx][cell_idx] != EMPTY:
		return false

	return true


## Доска завершена если у неё есть победитель или она полностью заполнена
func _is_board_finished(board_idx: int) -> bool:
	if board_winners[board_idx] != EMPTY:
		return true
	# Проверяем ничью: победителя нет, но доска полная
	# Используем is_board_full только если победителя нет
	return is_board_full(board_idx)


func _check_win_in_cells(cells: Array) -> int:
	for line in WIN_LINES:
		var a: int = cells[line[0]]
		var b: int = cells[line[1]]
		var c: int = cells[line[2]]
		if a != EMPTY and a == b and b == c:
			return a
	return EMPTY
