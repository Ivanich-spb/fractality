class_name MetaBoard
extends GridContainer

## Визуальная мета-доска 3x3 из девяти малых досок.

signal cell_selected(board_idx: int, cell_idx: int)

const EMPTY := 0
const PLAYER1 := 1
const PLAYER2 := 2
const FREE_CHOICE := -1
const BoardScene := preload("res://scenes/game/board.tscn")
const LightningStrikeScript := preload("res://scripts/ui/lightning_strike.gd")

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
		ghost_targeting: bool = false, spear_target_board: int = -1) -> void:
	_ensure_boards()
	var logic = game_state.board
	for board_idx: int in 9:
		var board: PanelContainer = boards[board_idx]
		board.set_fractality_mode(false)
		board.set_spear_target(board_idx == spear_target_board)
		for cell_idx: int in 9:
			var owner: int = logic.small_boards[board_idx][cell_idx]
			board.set_cell_owner(cell_idx, owner, game_state.get_character_for_player(owner))
		var winner: int = logic.board_winners[board_idx]
		var access_state := _get_access_state(game_state, board_idx,
			ability_targeting, fractality_targets, onboarding_boards, ghost_targeting)
		var ability_target_kind := _get_ability_cell_target_kind(game_state, ability_targeting)
		var ability_target_cells := _get_ability_cell_targets(game_state, board_idx,
			ability_target_kind)
		board.mark_winner(winner, game_state.get_character_for_player(winner))
		board.set_active_highlight(not ability_targeting
			and access_state != "frozen"
			and _should_highlight_board(game_state, board_idx))
		board.set_access_state(access_state)
		board.set_ability_cell_targets(ability_target_kind, ability_target_cells)
		board.set_fractality_selectable(fractality_targets.has(board_idx))


func refresh_fractality_challenge(target_cells: Array, clicked_cells: Array,
		player: int, character = null, filled_timer_cells: Array = []) -> void:
	_ensure_boards()
	for board_idx: int in 9:
		var board: PanelContainer = boards[board_idx]
		board.mark_winner(EMPTY)
		board.set_active_highlight(false)
		board.set_access_state("normal")
		board.set_fractality_mode(true, target_cells, clicked_cells, player, character,
			filled_timer_cells)


func clear_fractality_challenge() -> void:
	_ensure_boards()
	for board: PanelContainer in boards:
		board.set_fractality_mode(false)


## Процедурный разряд-молния по глобальному ряду (0..8): рисуется поверх
## трёх малых досок этого ряда. Геометрия — координаты ряда внутри meta-board.
func play_lightning_row(global_row: int) -> void:
	_ensure_boards()
	if global_row < 0 or global_row > 8:
		return
	var meta_row := int(global_row / 3)
	var local_row := global_row % 3
	var left: Control = boards[meta_row * 3]
	var right: Control = boards[meta_row * 3 + 2]
	var x0 := left.position.x
	var x1 := right.position.x + right.size.x
	var y := left.position.y + left.size.y * (float(local_row) + 0.5) / 3.0
	var bolt := LightningStrikeScript.new()
	# top_level: не попадать в grid-flow, рисуем в координатах meta-board.
	bolt.set_as_top_level(true)
	add_child(bolt)
	bolt.global_position = global_position
	bolt.strike(Vector2(x0, y), Vector2(x1, y))


func has_active_lightning_for_test() -> bool:
	for child: Node in get_children():
		if child.has_method("is_playing_for_test") and child.is_playing_for_test():
			return true
	return false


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


func _should_highlight_board(game_state: Node, board_idx: int) -> bool:
	if not game_state.game_active:
		return false
	var logic = game_state.board
	if _is_board_finished(logic, board_idx):
		return false
	if logic.active_board == FREE_CHOICE:
		if game_state.has_method("is_board_frozen_for_player") \
				and game_state.is_board_frozen_for_player(logic.current_player, board_idx):
			return false
		return true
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
		if _get_ability_cell_target_kind(game_state, ability_targeting) != "":
			return "normal"
		return "targetable"
	if onboarding_boards.has(board_idx):
		return "targetable"
	if logic.active_board != FREE_CHOICE and logic.active_board != board_idx:
		return "dimmed"
	return "normal"


func _get_ability_cell_target_kind(game_state: Node, ability_targeting: bool) -> String:
	if not ability_targeting or not game_state.has_method("get_current_character"):
		return ""
	var character = game_state.get_current_character()
	if character == null:
		return ""
	match character.ability_id:
		"clear_horizontal_line":
			return "line"
		"erase_symbol":
			return "erase"
		_:
			return ""


func _get_ability_cell_targets(game_state: Node, board_idx: int, kind: String) -> Array[int]:
	var result: Array[int] = []
	if kind.is_empty():
		return result
	var logic = game_state.board
	if _is_board_finished(logic, board_idx):
		return result
	match kind:
		"line":
			var meta_row := int(board_idx / 3)
			for local_row: int in 3:
				if _global_row_has_clearable_symbols(logic, meta_row, local_row):
					for local_col: int in 3:
						result.append(local_row * 3 + local_col)
		"erase":
			var enemy := PLAYER2 if logic.current_player == PLAYER1 else PLAYER1
			for cell_idx: int in 9:
				if logic.small_boards[board_idx][cell_idx] == enemy:
					result.append(cell_idx)
	return result


func _global_row_has_clearable_symbols(logic, meta_row: int, local_row: int) -> bool:
	for board_col: int in 3:
		var checked_board_idx := meta_row * 3 + board_col
		if _is_board_finished(logic, checked_board_idx):
			continue
		for local_col: int in 3:
			var cell_idx := local_row * 3 + local_col
			if logic.small_boards[checked_board_idx][cell_idx] != EMPTY:
				return true
	return false
