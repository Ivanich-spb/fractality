class_name AITurnController
extends Node

signal thinking_started()
signal thinking_finished()

const THINK_DELAY := 0.35

var ai_player = AIPlayer.new()
var thinking: bool = false

var _run_id: int = 0


func set_ai_player_for_test(new_ai_player) -> void:
	ai_player = new_ai_player


func queue_turn(game_state: Node, difficulty: int) -> void:
	if thinking:
		return
	if not _should_queue(game_state):
		return

	thinking = true
	_run_id += 1
	var run_id := _run_id
	thinking_started.emit()
	call_deferred("_run_turn", run_id, game_state, difficulty)


func cancel() -> void:
	_run_id += 1
	if thinking:
		thinking = false
		thinking_finished.emit()


func _run_turn(run_id: int, game_state: Node, difficulty: int) -> void:
	if not _is_run_active(run_id, game_state):
		_finish_if_current(run_id)
		return

	await get_tree().create_timer(THINK_DELAY).timeout
	if not _is_run_active(run_id, game_state):
		_finish_if_current(run_id)
		return

	# Поиск дробится по кадрам — UI не фризит даже при бюджете 2-3 с
	var move: Vector2i = await ai_player.get_move_async(
		game_state.board, difficulty, get_tree(), _blocked_boards_for_ai(game_state))
	# За время поиска матч мог завершиться или ход смениться
	if not _is_run_active(run_id, game_state):
		_finish_if_current(run_id)
		return

	move = _valid_ai_move_or_fallback(game_state, move)
	if move == AIPlayer.INVALID_MOVE:
		_finish_if_current(run_id)
		return

	_use_ai_ability_if_ready(game_state, move)
	game_state.make_move(move.x, move.y)
	_finish_if_current(run_id)


func _finish_if_current(run_id: int) -> void:
	if run_id != _run_id:
		return
	thinking = false
	thinking_finished.emit()


func _is_run_active(run_id: int, game_state: Node) -> bool:
	if run_id != _run_id:
		return false
	if game_state == null or not game_state.game_active:
		return false
	return _should_queue(game_state)


func _should_queue(game_state: Node) -> bool:
	return game_state != null \
		and game_state.mode == GameState.Mode.PVE \
		and game_state.game_active \
		and game_state.current_player == BoardLogic.PLAYER2


func _use_ai_ability_if_ready(game_state: Node, planned_move: Vector2i) -> void:
	if not game_state.can_current_player_use_ability():
		return

	var ability_id: String = game_state.ability_system.get_ability_id(BoardLogic.PLAYER2)
	if ability_id == AbilitySystem.ABILITY_FREEZE_BOARD:
		var target_board_idx := _choose_ai_freeze_target(game_state, planned_move)
		if target_board_idx != -1:
			game_state.use_ability(target_board_idx)
	elif ability_id == AbilitySystem.ABILITY_ERASE_SYMBOL:
		var target := _choose_ai_erase_target(game_state)
		if target != AIPlayer.INVALID_MOVE:
			game_state.use_ability(target.x, target.y)


func _choose_ai_freeze_target(game_state: Node, planned_move: Vector2i) -> int:
	if _can_ai_freeze_target(game_state, planned_move.y, planned_move.x) \
			and _board_has_immediate_threat(game_state, planned_move.y, BoardLogic.PLAYER1):
		return planned_move.y

	if game_state.board.active_board == BoardLogic.FREE_CHOICE:
		return _first_player_threat_board(game_state, planned_move.x)

	return -1


func _first_player_threat_board(game_state: Node, excluded_board_idx: int = -1) -> int:
	for board_idx: int in 9:
		if _can_ai_freeze_target(game_state, board_idx, excluded_board_idx) \
				and _board_has_immediate_threat(game_state, board_idx, BoardLogic.PLAYER1):
			return board_idx
	return -1


func _choose_ai_erase_target(game_state: Node) -> Vector2i:
	for board_idx: int in 9:
		if not _is_open_board(game_state, board_idx):
			continue
		var cells: Array = game_state.board.small_boards[board_idx]
		for line: Array in BoardLogic.WIN_LINES:
			var player_cells: Array[int] = []
			var empty_count := 0
			for cell_idx: int in line:
				if cells[cell_idx] == BoardLogic.PLAYER1:
					player_cells.append(cell_idx)
				elif cells[cell_idx] == BoardLogic.EMPTY:
					empty_count += 1
			if player_cells.size() == 2 and empty_count == 1:
				return Vector2i(board_idx, player_cells[0])
	return AIPlayer.INVALID_MOVE


func _can_ai_freeze_target(game_state: Node, target_board_idx: int,
		planned_move_board_idx: int) -> bool:
	if target_board_idx == planned_move_board_idx:
		return false
	if not _is_open_board(game_state, target_board_idx):
		return false
	return not game_state.is_board_frozen_for_player(BoardLogic.PLAYER1, target_board_idx)


## Доски, недоступные AI из-за активного freeze соперника (лёгкий учёт способностей).
func _blocked_boards_for_ai(game_state: Node) -> Array:
	var blocked: Array = []
	for board_idx: int in 9:
		if not game_state.ability_system.can_player_move_to_board(BoardLogic.PLAYER2, board_idx):
			blocked.append(board_idx)
	return blocked


func _valid_ai_move_or_fallback(game_state: Node, move: Vector2i) -> Vector2i:
	if move != AIPlayer.INVALID_MOVE \
			and game_state.ability_system.can_player_move_to_board(BoardLogic.PLAYER2, move.x):
		return move
	for candidate: Vector2i in game_state.board.get_valid_moves():
		if game_state.ability_system.can_player_move_to_board(BoardLogic.PLAYER2, candidate.x):
			return candidate
	return AIPlayer.INVALID_MOVE


func _board_has_immediate_threat(game_state: Node, board_idx: int, player: int) -> bool:
	if not _is_open_board(game_state, board_idx):
		return false
	var cells: Array = game_state.board.small_boards[board_idx]
	for line: Array in BoardLogic.WIN_LINES:
		var player_count := 0
		var empty_count := 0
		for cell_idx: int in line:
			if cells[cell_idx] == player:
				player_count += 1
			elif cells[cell_idx] == BoardLogic.EMPTY:
				empty_count += 1
		if player_count == 2 and empty_count == 1:
			return true
	return false


func _is_open_board(game_state: Node, board_idx: int) -> bool:
	if board_idx < 0 or board_idx > 8:
		return false
	if game_state.board.board_winners[board_idx] != BoardLogic.EMPTY:
		return false
	return not game_state.board.is_board_full(board_idx)
