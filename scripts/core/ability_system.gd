class_name AbilitySystem
extends RefCounted

## Тестируемое ядро способностей поверх BoardLogic.
## BoardLogic не знает о персонажах и эффектах.

const ABILITY_FREEZE_BOARD := "freeze_board"
const ABILITY_REDIRECT_TARGET_BOARD := "redirect_target_board"

var characters_by_player: Dictionary = {}
var used_abilities: Dictionary = {}
var pending_freeze_by_player: Dictionary = {}
var pending_redirect_by_player: Dictionary = {}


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
	if ability_id == ABILITY_FREEZE_BOARD and is_board_frozen_for_player(_other_player(player), target_board_idx):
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
	return not is_board_frozen_for_player(player, board_idx)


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
	if board.current_player == victim and board.active_board == target_board_idx:
		board.active_board = BoardLogic.FREE_CHOICE


func _is_board_finished(board: BoardLogic, board_idx: int) -> bool:
	if board.board_winners[board_idx] != BoardLogic.EMPTY:
		return true
	return board.is_board_full(board_idx)


func _other_player(player: int) -> int:
	return BoardLogic.PLAYER2 if player == BoardLogic.PLAYER1 else BoardLogic.PLAYER1
