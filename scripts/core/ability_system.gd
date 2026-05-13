class_name AbilitySystem
extends RefCounted

## Тестируемое ядро способностей поверх BoardLogic.
## BoardLogic не знает о персонажах и эффектах.

const ABILITY_FREEZE_BOARD := "freeze_board"
const ABILITY_REDIRECT_TARGET_BOARD := "redirect_target_board"

var characters_by_player: Dictionary = {}
var used_abilities: Dictionary = {}
var frozen_boards: Dictionary = {}
var pending_redirect_by_player: Dictionary = {}

const FREEZE_VALID_MOVES := 2


func setup_characters(player1_character, player2_character) -> void:
	characters_by_player = {
		BoardLogic.PLAYER1: player1_character,
		BoardLogic.PLAYER2: player2_character,
	}
	reset()


func reset() -> void:
	used_abilities.clear()
	frozen_boards.clear()
	pending_redirect_by_player.clear()


func get_character_for_player(player: int):
	return characters_by_player.get(player)


func get_ability_id(player: int) -> String:
	var character = get_character_for_player(player)
	if character == null:
		return ""
	return character.ability_id


func can_use_ability(player: int) -> bool:
	return get_ability_id(player) != "" and not used_abilities.get(player, false)


func use_ability(player: int, target_board_idx: int, board: BoardLogic) -> bool:
	if target_board_idx < 0 or target_board_idx > 8:
		return false
	if not can_use_ability(player):
		return false
	if _is_board_finished(board, target_board_idx):
		return false

	var ability_id: String = get_ability_id(player)
	if ability_id == ABILITY_FREEZE_BOARD and is_board_frozen(target_board_idx):
		return false
	match ability_id:
		ABILITY_FREEZE_BOARD:
			_freeze_board_for_opponent(player, target_board_idx, board)
		ABILITY_REDIRECT_TARGET_BOARD:
			pending_redirect_by_player[player] = target_board_idx
		_:
			return false

	used_abilities[player] = true
	return true


func can_player_move_to_board(player: int, board_idx: int) -> bool:
	return not is_board_frozen(board_idx)


func is_board_frozen_for_player(player: int, board_idx: int) -> bool:
	return is_board_frozen(board_idx)


func is_board_frozen(board_idx: int) -> bool:
	var counters: Dictionary = frozen_boards.get(board_idx, {})
	return _remaining_total(counters) > 0


func get_frozen_boards() -> Array:
	var result: Array = []
	for board_idx in frozen_boards.keys():
		if is_board_frozen(int(board_idx)):
			result.append(int(board_idx))
	return result


func get_frozen_boards_for_player(player: int) -> Array:
	return get_frozen_boards()


func get_freeze_rounds_for_test(board_idx: int) -> Dictionary:
	return frozen_boards.get(board_idx, {}).duplicate()


func has_pending_redirect(player: int) -> bool:
	return pending_redirect_by_player.has(player)


func after_valid_move(player: int, board: BoardLogic) -> void:
	if pending_redirect_by_player.has(player):
		var target_board_idx: int = pending_redirect_by_player[player]
		pending_redirect_by_player.erase(player)
		if not _is_board_finished(board, target_board_idx):
			board.active_board = target_board_idx

	_tick_frozen_boards_for_player(player)


func _freeze_board_for_opponent(player: int, target_board_idx: int, board: BoardLogic) -> void:
	frozen_boards[target_board_idx] = {
		BoardLogic.PLAYER1: FREEZE_VALID_MOVES,
		BoardLogic.PLAYER2: FREEZE_VALID_MOVES,
	}

	if board.active_board == target_board_idx:
		board.active_board = BoardLogic.FREE_CHOICE


func _is_board_finished(board: BoardLogic, board_idx: int) -> bool:
	if board.board_winners[board_idx] != BoardLogic.EMPTY:
		return true
	return board.is_board_full(board_idx)


func _other_player(player: int) -> int:
	return BoardLogic.PLAYER2 if player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1


func _tick_frozen_boards_for_player(player: int) -> void:
	if frozen_boards.is_empty():
		return

	for board_idx in frozen_boards.keys():
		var counters: Dictionary = frozen_boards[board_idx]
		var remaining: int = max(0, int(counters.get(player, 0)) - 1)
		counters[player] = remaining
		if _remaining_total(counters) <= 0:
			frozen_boards.erase(board_idx)
		else:
			frozen_boards[board_idx] = counters


func _remaining_total(counters: Dictionary) -> int:
	var total := 0
	for value in counters.values():
		total += int(max(0, int(value)))
	return total
