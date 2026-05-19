class_name AbilitySystem
extends RefCounted

## Тестируемое ядро способностей поверх BoardLogic.
## BoardLogic не знает о персонажах и эффектах.

const ABILITY_FREEZE_BOARD := "freeze_board"
const ABILITY_REDIRECT_TARGET_BOARD := "redirect_target_board"
const ABILITY_CLEAR_HORIZONTAL_LINE := "clear_horizontal_line"
const ABILITY_ERASE_SYMBOL := "erase_symbol"

var characters_by_player: Dictionary = {}
var used_abilities: Dictionary = {}
var pending_freeze_by_player: Dictionary = {}
var pending_redirect_by_player: Dictionary = {}
var last_affected_cells: Array[Vector2i] = []


func setup_characters(player1_character, player2_character) -> void:
	characters_by_player = {
		BoardLogic.PLAYER1: player1_character,
		BoardLogic.PLAYER2: player2_character,
	}
	reset()


func reset() -> void:
	used_abilities.clear()
	pending_freeze_by_player.clear()
	pending_redirect_by_player.clear()
	last_affected_cells.clear()


func get_character_for_player(player: int):
	return characters_by_player.get(player)


func get_ability_id(player: int) -> String:
	var character = get_character_for_player(player)
	if character == null:
		return ""
	return character.ability_id


func can_use_ability(player: int) -> bool:
	return get_ability_id(player) != "" and not used_abilities.get(player, false)


func use_ability(player: int, target_board_idx: int, board: BoardLogic,
		target_cell_idx: int = -1) -> bool:
	last_affected_cells.clear()
	if target_board_idx < 0 or target_board_idx > 8:
		return false
	if not can_use_ability(player):
		return false

	var ability_id: String = get_ability_id(player)
	match ability_id:
		ABILITY_FREEZE_BOARD:
			if _is_board_finished(board, target_board_idx):
				return false
			if is_board_frozen_for_player(_other_player(player), target_board_idx):
				return false
			_freeze_board_for_opponent(player, target_board_idx, board)
		ABILITY_REDIRECT_TARGET_BOARD:
			if _is_board_finished(board, target_board_idx):
				return false
			pending_redirect_by_player[player] = target_board_idx
		ABILITY_CLEAR_HORIZONTAL_LINE:
			if target_cell_idx < 0 or target_cell_idx > 8:
				return false
			if not _clear_horizontal_line(board, target_board_idx, target_cell_idx):
				return false
		ABILITY_ERASE_SYMBOL:
			if target_cell_idx < 0 or target_cell_idx > 8:
				return false
			if not _erase_symbol(player, board, target_board_idx, target_cell_idx):
				return false
		_:
			return false

	used_abilities[player] = true
	return true


func get_last_affected_cells() -> Array[Vector2i]:
	return last_affected_cells.duplicate()


func can_player_move_to_board(player: int, board_idx: int) -> bool:
	return not is_board_frozen(board_idx)


func is_board_frozen_for_player(player: int, board_idx: int) -> bool:
	return int(pending_freeze_by_player.get(player, -1)) == board_idx


func is_board_frozen(board_idx: int) -> bool:
	for frozen_board_idx in pending_freeze_by_player.values():
		if int(frozen_board_idx) == board_idx:
			return true
	return false


func get_frozen_boards() -> Array:
	var result: Array = []
	for board_idx in pending_freeze_by_player.values():
		var normalized := int(board_idx)
		if not result.has(normalized):
			result.append(normalized)
	return result


func get_frozen_boards_for_player(player: int) -> Array:
	var board_idx := int(pending_freeze_by_player.get(player, -1))
	return [] if board_idx == -1 else [board_idx]


func get_pending_freeze_for_test(player: int) -> int:
	return int(pending_freeze_by_player.get(player, -1))


func has_pending_redirect(player: int) -> bool:
	return pending_redirect_by_player.has(player)


func after_valid_move(player: int, board: BoardLogic) -> void:
	if pending_redirect_by_player.has(player):
		var target_board_idx: int = pending_redirect_by_player[player]
		pending_redirect_by_player.erase(player)
		if not _is_board_finished(board, target_board_idx):
			board.active_board = target_board_idx

	if pending_freeze_by_player.has(player):
		pending_freeze_by_player.erase(player)


func _freeze_board_for_opponent(player: int, target_board_idx: int, board: BoardLogic) -> void:
	var victim := _other_player(player)
	pending_freeze_by_player[victim] = target_board_idx
	if board.current_player == player:
		board.active_board = BoardLogic.FREE_CHOICE
	elif board.current_player == victim and board.active_board == target_board_idx:
		board.active_board = BoardLogic.FREE_CHOICE


func _clear_horizontal_line(board: BoardLogic, target_board_idx: int,
		target_cell_idx: int) -> bool:
	var global_row := int(target_board_idx / 3) * 3 + int(target_cell_idx / 3)
	var meta_row := int(global_row / 3)
	var local_row := global_row % 3
	for board_col: int in 3:
		var board_idx := meta_row * 3 + board_col
		if _is_board_finished(board, board_idx):
			continue
		for local_col: int in 3:
			var cell_idx := local_row * 3 + local_col
			if board.small_boards[board_idx][cell_idx] != BoardLogic.EMPTY:
				board.small_boards[board_idx][cell_idx] = BoardLogic.EMPTY
				last_affected_cells.append(Vector2i(board_idx, cell_idx))
	return not last_affected_cells.is_empty()


func _erase_symbol(player: int, board: BoardLogic, target_board_idx: int,
		target_cell_idx: int) -> bool:
	if _is_board_finished(board, target_board_idx):
		return false
	if board.small_boards[target_board_idx][target_cell_idx] != _other_player(player):
		return false
	board.small_boards[target_board_idx][target_cell_idx] = BoardLogic.EMPTY
	last_affected_cells.append(Vector2i(target_board_idx, target_cell_idx))
	return true


func _is_board_finished(board: BoardLogic, board_idx: int) -> bool:
	if board.board_winners[board_idx] != BoardLogic.EMPTY:
		return true
	return board.is_board_full(board_idx)


func _other_player(player: int) -> int:
	return BoardLogic.PLAYER2 if player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
