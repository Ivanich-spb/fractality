extends GutTest

## Тесты для GameState — RED фаза TDD
## GameState оборачивает BoardLogic, управляет режимами игры и эмитит сигналы

var GameState = load("res://scripts/core/game_state.gd")
var CharacterData = load("res://scripts/characters/character_data.gd")
var state: Node

const EMPTY   := 0
const PLAYER1 := 1
const PLAYER2 := 2


func before_each() -> void:
	state = GameState.new()
	add_child(state)


func after_each() -> void:
	state.free()


# --- Начальное состояние ---

func test_initial_mode_is_pvp() -> void:
	assert_eq(state.mode, GameState.Mode.PVP, "По умолчанию режим PVP")

func test_initial_state_is_waiting() -> void:
	assert_eq(state.game_active, false, "Игра не начата по умолчанию")

func test_start_game_sets_active() -> void:
	state.start_game()
	assert_true(state.game_active, "После start_game игра активна")

func test_start_game_resets_board() -> void:
	state.start_game()
	state.make_move(0, 0)
	state.start_game()
	assert_eq(state.current_player, PLAYER1, "После повторного start_game ход снова у P1")


func test_start_game_accepts_selected_characters() -> void:
	var raithunder = _make_character(PLAYER1, "raiden", "Raithunder", "clear_horizontal_line")
	var shawmancer = _make_character(PLAYER2, "shang_tsung", "Shawmancer", "erase_symbol")

	state.start_game(GameState.Mode.PVE, raithunder, shawmancer)

	assert_eq(state.get_character_for_player(PLAYER1).display_name, "Raithunder")
	assert_eq(state.get_character_for_player(PLAYER2).display_name, "Shawmancer")
	assert_eq(state.ability_system.get_ability_id(PLAYER1), "clear_horizontal_line")
	assert_eq(state.ability_system.get_ability_id(PLAYER2), "erase_symbol")


# --- Ходы и переключение хода ---

func test_make_move_switches_turn() -> void:
	state.start_game()
	state.make_move(0, 0)
	assert_eq(state.current_player, PLAYER2, "После хода P1 ходит P2")

func test_make_move_invalid_does_not_switch_turn() -> void:
	state.start_game()
	state.make_move(0, 0)   # P1 → active_board = 0
	state.make_move(5, 0)   # P2 пытается ходить на неактивную доску 5
	assert_eq(state.current_player, PLAYER2, "Невалидный ход не переключает ход")

func test_cannot_move_when_game_not_active() -> void:
	var result: bool = state.make_move(0, 0)
	assert_false(result, "Нельзя ходить если игра не начата")


# --- Сигналы ---

func test_signal_move_made_emitted_on_valid_move() -> void:
	state.start_game()
	watch_signals(state)
	state.make_move(0, 0)
	assert_signal_emitted(state, "move_made", "Сигнал move_made эмитируется при валидном ходе")

func test_signal_move_made_not_emitted_on_invalid_move() -> void:
	state.start_game()
	state.make_move(0, 0)   # P1 → active_board = 0
	watch_signals(state)
	state.make_move(5, 5)   # P2 на неактивную доску
	assert_signal_not_emitted(state, "move_made", "Сигнал move_made не эмитируется при невалидном ходе")

func test_signal_move_rejected_emitted_for_wrong_board() -> void:
	state.start_game()
	state.make_move(0, 0)
	watch_signals(state)

	state.make_move(5, 0)

	assert_signal_emitted_with_parameters(state, "move_rejected", ["wrong_board", 5, 0])
	assert_eq(state.current_player, PLAYER2, "Отклонённый ход не меняет игрока")

func test_signal_move_rejected_emitted_for_occupied_cell() -> void:
	state.start_game()
	state.make_move(0, 0)
	watch_signals(state)

	state.make_move(0, 0)

	assert_signal_emitted_with_parameters(state, "move_rejected", ["occupied_cell", 0, 0])
	assert_eq(state.current_player, PLAYER2, "Занятая клетка не меняет ход")

func test_signal_move_rejected_emitted_for_frozen_board() -> void:
	state.start_game()
	state.board.current_player = PLAYER2
	state.use_ability(3)
	state.board.current_player = PLAYER1
	state.board.active_board = BoardLogic.FREE_CHOICE
	watch_signals(state)

	state.make_move(3, 0)

	assert_signal_emitted_with_parameters(state, "move_rejected", ["frozen_board", 3, 0])
	assert_eq(state.current_player, PLAYER1, "Frozen board не меняет ход")

	state.board.current_player = PLAYER2

	assert_false(state.make_move(3, 1),
		"Замороженная доска не принимает ход даже от игрока, который применил Freeze")
	assert_true(state.make_move(4, 1),
		"Игрок, применивший Freeze, может сходить в другую доступную доску")

	assert_eq(state.current_player, PLAYER1, "Валидный ход после Freeze передаёт ход сопернику")

func test_signal_move_rejected_emitted_when_game_inactive() -> void:
	watch_signals(state)

	state.make_move(0, 0)

	assert_signal_emitted_with_parameters(state, "move_rejected", ["inactive_game", 0, 0])

func test_signal_move_made_has_correct_args() -> void:
	state.start_game()
	watch_signals(state)
	state.make_move(0, 4)
	assert_signal_emitted_with_parameters(state, "move_made", [0, 4, PLAYER1])

func test_signal_board_won_emitted_when_small_board_won() -> void:
	state.start_game()
	watch_signals(state)
	_make_player1_win_board(state, 0)
	assert_signal_emitted(state, "board_won", "Сигнал board_won эмитируется при победе на малой доске")

func test_signal_turn_changed_emitted_after_move() -> void:
	state.start_game()
	watch_signals(state)
	state.make_move(0, 0)
	assert_signal_emitted(state, "turn_changed", "Сигнал turn_changed эмитируется после хода")

func test_signal_turn_changed_has_correct_player() -> void:
	state.start_game()
	watch_signals(state)
	state.make_move(0, 0)
	assert_signal_emitted_with_parameters(state, "turn_changed", [PLAYER2])

func test_signal_active_board_changed_emitted() -> void:
	state.start_game()
	watch_signals(state)
	state.make_move(0, 3)
	assert_signal_emitted(state, "active_board_changed",
		"Сигнал active_board_changed эмитируется после хода")

func test_signal_game_won_emitted() -> void:
	state.start_game()
	watch_signals(state)
	_make_player1_win_meta(state)
	assert_signal_emitted(state, "game_won", "Сигнал game_won эмитируется при победе в партии")

func test_signal_game_won_has_correct_player() -> void:
	state.start_game()
	watch_signals(state)
	_make_player1_win_meta(state)
	assert_signal_emitted_with_parameters(state, "game_won", [PLAYER1])

func test_signal_game_draw_emitted_when_no_moves_left() -> void:
	state.start_game()
	_prepare_final_draw_move(state)
	watch_signals(state)

	state.make_move(8, 8)

	assert_false(state.game_active, "После полной мета-доски партия завершается")
	assert_signal_emitted(state, "game_draw", "Сигнал game_draw эмитируется при ничьей")


# --- Доступ к состоянию ---

func test_active_board_matches_board_logic() -> void:
	state.start_game()
	state.make_move(0, 5)
	assert_eq(state.active_board, 5, "active_board отражает состояние BoardLogic")

func test_new_game_clears_game_won() -> void:
	state.start_game()
	_make_player1_win_meta(state)
	state.start_game()
	assert_false(state.game_active == false and state.game_won_by != EMPTY,
		"После новой игры победитель сброшен")


# --- Способности ---

func test_current_player_can_use_ability_at_match_start() -> void:
	state.start_game()
	assert_true(state.can_current_player_use_ability(), "Игрок может использовать ability в начале матча")

func test_ability_cannot_be_used_twice() -> void:
	state.start_game()

	assert_true(state.use_ability(4), "Первое использование ability проходит")
	assert_false(state.can_current_player_use_ability(), "Повторное использование ability запрещено")
	assert_false(state.use_ability(5), "Повторный вызов use_ability возвращает false")

func test_freeze_blocks_victims_next_move_and_clears_after_valid_move() -> void:
	state.start_game()
	state.board.current_player = PLAYER2
	state.use_ability(3)
	state.board.current_player = PLAYER1
	state.board.active_board = BoardLogic.FREE_CHOICE

	assert_true(state.is_board_frozen_for_player(PLAYER1, 3))
	assert_false(state.is_board_frozen_for_player(PLAYER2, 3))
	assert_true(state.is_board_frozen(3))
	assert_false(state.make_move(3, 0), "Нельзя сходить на замороженную доску")

	assert_true(state.make_move(4, 0), "Валидный ход на другую доску проходит")
	assert_false(state.is_board_frozen(3),
		"Freeze снимается после следующего валидного хода жертвы")

	state.board.active_board = BoardLogic.FREE_CHOICE
	state.board.current_player = PLAYER2
	assert_true(state.make_move(3, 1),
		"После снятия Freeze доска снова доступна")


func test_freeze_gives_caster_free_choice_for_regular_move() -> void:
	state.start_game()
	state.board.current_player = PLAYER2
	state.board.active_board = 5

	assert_true(state.use_ability(3))

	assert_eq(state.active_board, BoardLogic.FREE_CHOICE,
		"После Freeze применивший игрок не зажат прежней active board")
	assert_false(state.make_move(3, 0),
		"Применивший игрок не может поставить знак в замороженную доску")
	assert_true(state.make_move(4, 0),
		"Применивший игрок может ходить в любую другую открытую доску")


func test_redirect_overrides_active_board_after_move() -> void:
	state.start_game()
	state.use_ability(4)

	state.make_move(0, 0)

	assert_eq(state.active_board, 4, "Redirect меняет доску для противника после обычного хода")

func test_start_game_resets_ability_state() -> void:
	state.start_game()
	state.use_ability(4)
	state.start_game()

	assert_true(state.can_current_player_use_ability(), "Новая партия возвращает ability")

func test_signal_ability_used_emitted() -> void:
	state.start_game()
	watch_signals(state)

	state.use_ability(4)

	assert_signal_emitted_with_parameters(state, "ability_used",
		[PLAYER1, "redirect_target_board", 4])


func test_signal_ability_resolved_emitted_with_affected_cells() -> void:
	var raithunder = _make_character(PLAYER1, "raiden", "Raithunder", "clear_horizontal_line")
	state.start_game(GameState.Mode.PVP, raithunder, null)
	state.board.small_boards[3][3] = PLAYER1
	watch_signals(state)

	assert_true(state.use_ability(4, 4))

	assert_signal_emitted_with_parameters(state, "ability_resolved",
		[PLAYER1, "clear_horizontal_line", 4, 4, [Vector2i(3, 3)]])


# --- Вспомогательные ---

## Игрок 1 выигрывает малую доску 0: ходы по строке 0-1-2
## Чередование: P1 (0,0) P2 (0,x) P1 (0,1) P2 (0,x) P1 (0,2)
func _make_player1_win_board(s: Node, board_idx: int) -> void:
	# P1 ставит в клетки 0,1,2 — P2 отправляется в клетки 0,1,2 тех же досок
	# Проще напрямую патчить через board и затем сделать ход
	s.board.small_boards[board_idx][0] = PLAYER1
	s.board.small_boards[board_idx][1] = PLAYER1
	# Делаем финальный ход через make_move чтобы сработали сигналы
	s.board.active_board = board_idx
	s.board.current_player = PLAYER1
	s.make_move(board_idx, 2)

## Игрок 1 выигрывает мета-доску: выигрывает доски 0,1,2 (верхняя строка)
func _make_player1_win_meta(s: Node) -> void:
	# Патчим board_winners напрямую, затем делаем финальный ход
	s.board.board_winners[0] = PLAYER1
	s.board.board_winners[1] = PLAYER1
	# Выигрываем доску 2 через make_move чтобы сработали сигналы
	s.board.small_boards[2][0] = PLAYER1
	s.board.small_boards[2][1] = PLAYER1
	s.board.active_board = 2
	s.board.current_player = PLAYER1
	s.make_move(2, 2)

func _prepare_final_draw_move(s: Node) -> void:
	var draw_state: Array = [PLAYER1, PLAYER2, PLAYER1,
							 PLAYER1, PLAYER2, PLAYER2,
							 PLAYER2, PLAYER1, PLAYER1]
	for board_idx: int in 8:
		for cell_idx: int in 9:
			s.board.small_boards[board_idx][cell_idx] = draw_state[cell_idx]

	var almost_draw: Array = [PLAYER1, PLAYER2, PLAYER1,
							  PLAYER1, PLAYER2, PLAYER2,
							  PLAYER2, PLAYER1, EMPTY]
	for cell_idx: int in 9:
		s.board.small_boards[8][cell_idx] = almost_draw[cell_idx]

	s.board.active_board = 8
	s.board.current_player = PLAYER1


func _make_character(player: int, internal_id: String, display_name: String,
		ability_id: String):
	var character = CharacterData.new()
	character.player = player
	character.internal_id = internal_id
	character.display_name = display_name
	character.ability_id = ability_id
	return character
