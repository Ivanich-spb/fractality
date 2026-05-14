class_name MetaBoard
extends GridContainer

## Визуальная мета-доска 3x3 из девяти малых досок.

signal cell_selected(board_idx: int, cell_idx: int)

const EMPTY := 0
const FREE_CHOICE := -1
const BoardScene := preload("res://scenes/game/board.tscn")

var boards: Array[PanelContainer] = []


func _ready() -> void:
	columns = 3
	add_theme_constant_override("h_separation", 8)
	add_theme_constant_override("v_separation", 8)
	_ensure_boards()


func reset_meta_board() -> void:
	_ensure_boards()
	for board: PanelContainer in boards:
		board.reset_board()


func refresh_from_game_state(game_state: Node, ability_targeting: bool = false,
		fractality_targets: Array = [], onboarding_boards: Array = [],
		ghost_targeting: bool = false) -> void:
	_ensure_boards()
	var logic = game_state.board
	for board_idx: int in 9:
		var board: PanelContainer = boards[board_idx]
		board.set_fractality_mode(false)
		for cell_idx: int in 9:
			var owner: int = logic.small_boards[board_idx][cell_idx]
			board.set_cell_owner(cell_idx, owner, game_state.get_character_for_player(owner))
		var winner: int = logic.board_winners[board_idx]
		var access_state := _get_access_state(game_state, board_idx,
			ability_targeting, fractality_targets, onboarding_boards, ghost_targeting)
		board.mark_winner(winner, game_state.get_character_for_player(winner))
		board.set_active_highlight(not ability_targeting
			and access_state != "frozen"
			and _should_highlight_board(logic, board_idx, game_state.game_active))
		board.set_access_state(access_state)
		board.set_fractality_selectable(fractality_targets.has(board_idx))


func refresh_fractality_challenge(target_cells: Array, clicked_cells: Array,
		player: int, character = null) -> void:
	_ensure_boards()
	for board_idx: int in 9:
		var board: PanelContainer = boards[board_idx]
		board.mark_winner(EMPTY)
		board.set_active_highlight(false)
		board.set_access_state("normal")
		board.set_fractality_mode(true, target_cells, clicked_cells, player, character)


func clear_fractality_challenge() -> void:
	_ensure_boards()
	for board: PanelContainer in boards:
		board.set_fractality_mode(false)


func update_cell(board_idx: int, cell_idx: int, player: int) -> void:
	_ensure_boards()
	boards[board_idx].set_cell_owner(cell_idx, player)


func mark_board_winner(board_idx: int, player: int) -> void:
	_ensure_boards()
	boards[board_idx].mark_winner(player)


func get_board(board_idx: int) -> PanelContainer:
	_ensure_boards()
	return boards[board_idx]


func has_fractality_mode_for_test() -> bool:
	_ensure_boards()
	for board: PanelContainer in boards:
		if board.is_fractality_mode_for_test():
			return true
	return false


func _ensure_boards() -> void:
	if boards.size() == 9:
		return

	for i: int in 9:
		var board: PanelContainer = BoardScene.instantiate()
		board.setup(i)
		board.cell_selected.connect(_on_board_cell_selected)
		boards.append(board)
		add_child(board)


func _on_board_cell_selected(board_idx: int, cell_idx: int) -> void:
	cell_selected.emit(board_idx, cell_idx)


func _should_highlight_board(logic, board_idx: int, game_active: bool) -> bool:
	if not game_active:
		return false
	if logic.active_board == FREE_CHOICE:
		return not _is_board_finished(logic, board_idx)
	return logic.active_board == board_idx


func _is_board_finished(logic, board_idx: int) -> bool:
	if logic.board_winners[board_idx] != EMPTY:
		return true
	return logic.is_board_full(board_idx)


func _get_access_state(game_state: Node, board_idx: int, ability_targeting: bool,
		fractality_targets: Array = [], onboarding_boards: Array = [],
		ghost_targeting: bool = false) -> String:
	var logic = game_state.board
	if fractality_targets.has(board_idx):
		return "targetable"
	if ghost_targeting and onboarding_boards.has(board_idx):
		return "ghost_target"
	if game_state.has_method("is_board_frozen") and game_state.is_board_frozen(board_idx):
		return "frozen"
	if not game_state.game_active:
		return "normal"
	if _is_board_finished(logic, board_idx):
		return "dimmed"
	if ability_targeting:
		return "targetable"
	if onboarding_boards.has(board_idx):
		return "targetable"
	if logic.active_board != FREE_CHOICE and logic.active_board != board_idx:
		return "dimmed"
	return "normal"
