class_name FirstMatchOnboarding
extends Node

signal changed()

const DURATION_SECONDS := 30.0
const FREE_CHOICE := -1

static var has_started_in_session: bool = false

var active: bool = false
var highlight_boards: Array[int] = []
var ghost_targeting: bool = false
var hint_key: String = ""
var hint_values: Dictionary = {}

var _first_move_seen: bool = false
var _ability_hint_seen: bool = false
var _timer: Timer


func start_match(game_state: Node) -> void:
	if has_started_in_session:
		cancel()
		return

	has_started_in_session = true
	active = true
	_first_move_seen = false
	_ability_hint_seen = false
	ghost_targeting = false
	highlight_boards = _available_boards(game_state)
	_set_hint("UI_ONBOARD_ANYWHERE")
	_start_timer()
	changed.emit()


func cancel() -> void:
	_stop_timer()
	active = false
	highlight_boards.clear()
	ghost_targeting = false
	hint_key = ""
	hint_values = {}
	changed.emit()


func on_move_made(game_state: Node) -> void:
	if not active:
		return
	ghost_targeting = false
	if not _first_move_seen:
		_first_move_seen = true
		if game_state.active_board == FREE_CHOICE:
			highlight_boards = _available_boards(game_state)
			_set_hint("UI_ONBOARD_ANYWHERE")
		else:
			highlight_boards = [game_state.active_board]
			_set_hint("UI_ONBOARD_FORCED_BOARD", {
				"board": str(game_state.active_board + 1),
			})
		changed.emit()


func on_wrong_board(game_state: Node) -> void:
	if not active or game_state.active_board == FREE_CHOICE:
		return
	highlight_boards = [game_state.active_board]
	_set_hint("UI_ONBOARD_WRONG_BOARD", {
		"board": str(game_state.active_board + 1),
	})
	changed.emit()


func on_ability_targeting_started(game_state: Node) -> void:
	if not active or _ability_hint_seen:
		return
	_ability_hint_seen = true
	ghost_targeting = true
	highlight_boards = _available_boards(game_state)
	_set_hint("UI_ONBOARD_ABILITY_GHOST")
	changed.emit()


func on_ability_targeting_finished() -> void:
	if not active:
		return
	ghost_targeting = false
	changed.emit()


static func set_seen_for_test(seen: bool) -> void:
	has_started_in_session = seen


func reset_session_for_test() -> void:
	has_started_in_session = false


func _set_hint(key: String, values: Dictionary = {}) -> void:
	hint_key = key
	hint_values = values.duplicate()


func _available_boards(game_state: Node) -> Array[int]:
	var result: Array[int] = []
	if game_state == null:
		return result
	for board_idx: int in 9:
		if game_state.board.board_winners[board_idx] == BoardLogic.EMPTY \
				and not game_state.board.is_board_full(board_idx):
			if game_state.has_method("is_board_frozen_for_player") \
					and game_state.is_board_frozen_for_player(game_state.current_player, board_idx):
				continue
			result.append(board_idx)
	return result


func _start_timer() -> void:
	if not is_inside_tree():
		return
	_stop_timer()
	_timer = Timer.new()
	_timer.wait_time = DURATION_SECONDS
	_timer.one_shot = true
	_timer.timeout.connect(cancel)
	add_child(_timer)
	_timer.start()


func _stop_timer() -> void:
	if _timer != null:
		if is_instance_valid(_timer):
			_timer.stop()
			_timer.queue_free()
		_timer = null
