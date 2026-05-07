extends GutTest

## UI smoke-тесты Phase 1.
## Проверяют контракт контроллеров без визуального pixel-perfect сравнения.

var Cell = load("res://scripts/ui/cell.gd")
var Board = load("res://scripts/ui/board.gd")
var GameScreen = load("res://scripts/ui/game_screen.gd")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")

const PLAYER1 := 1
const PLAYER2 := 2
const FREE_CHOICE := -1

var created_nodes: Array[Node] = []
var localization_manager: Node

const TEST_SETTINGS_PATH := "user://test_playable_ui_settings.cfg"


func before_each() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))

	localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager == null:
		localization_manager = LocalizationManagerScript.new()
		add_child(localization_manager)
		created_nodes.append(localization_manager)

	localization_manager.settings_path = TEST_SETTINGS_PATH
	localization_manager.set_locale("en")
	await wait_process_frames(1)


func after_each() -> void:
	for node: Node in created_nodes:
		if is_instance_valid(node):
			node.free()
	created_nodes.clear()
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	TranslationServer.set_locale("en")


func test_cell_click_emits_board_and_cell_indices() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(2, 7)
	watch_signals(cell)

	var accepted: bool = cell.try_select()

	assert_true(accepted, "Пустая клетка принимает выбор")
	assert_signal_emitted_with_parameters(cell, "cell_selected", [2, 7])


func test_occupied_cell_blocks_click() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(0, 4)
	cell.set_cell_owner(PLAYER1)
	watch_signals(cell)

	var accepted: bool = cell.try_select()

	assert_false(accepted, "Занятая клетка не принимает повторный выбор")
	assert_signal_not_emitted(cell, "cell_selected")
	assert_true(cell.disabled, "Занятая клетка выключается для ввода")


func test_board_active_highlight_can_be_toggled() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.set_active_highlight(true)
	assert_true(board.is_active_highlighted(), "Активная доска подсвечена")

	board.set_active_highlight(false)
	assert_false(board.is_active_highlighted(), "Неактивная доска без подсветки")

func test_board_access_state_can_be_toggled() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(4)

	board.set_access_state("targetable")
	assert_eq(board.get_access_state(), "targetable", "Ability target board получает отдельное состояние")

	board.set_access_state("dimmed")
	assert_eq(board.get_access_state(), "dimmed", "Недоступная доска приглушается")

	board.set_access_state("frozen")
	assert_eq(board.get_access_state(), "frozen", "Frozen board получает отдельное состояние")


func test_won_board_marks_winner() -> void:
	var board: Control = Board.new()
	_track_child(board)
	board.setup(1)

	board.mark_winner(PLAYER2)

	assert_eq(board.winner_player, PLAYER2, "Доска хранит победителя")
	assert_true(board.has_winner_badge(), "Победитель виден в бейдже доски")


func test_game_screen_cell_click_makes_move() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	var accepted: bool = screen.handle_cell_selected(0, 0)

	assert_true(accepted, "GameScreen прокидывает клик в GameState")
	assert_eq(screen.game_state.board.small_boards[0][0], PLAYER1, "Клетка занята игроком 1")
	assert_eq(screen.game_state.current_player, PLAYER2, "После хода очередь переходит к игроку 2")


func test_game_screen_restart_resets_match() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.handle_cell_selected(0, 0)
	screen.handle_cell_selected(0, 0)

	screen.restart_game()

	assert_eq(screen.game_state.current_player, PLAYER1, "Restart возвращает ход игроку 1")
	assert_eq(screen.game_state.board.small_boards[0][0], 0, "Restart очищает клетки")
	assert_true(screen.game_state.game_active, "После restart партия сразу активна")
	assert_eq(screen.hud.get_status_text(), "Place a mark", "Restart возвращает стартовый hint")

func test_game_screen_invalid_move_updates_hud_hint() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.handle_cell_selected(0, 0)
	var accepted: bool = screen.handle_cell_selected(5, 0)

	assert_false(accepted, "Wrong board отклоняется")
	assert_eq(screen.hud.get_status_text(), "Board 1 only")
	assert_eq(screen.game_state.current_player, PLAYER2, "Невалидный клик не меняет ход")


func test_game_screen_ability_mode_targets_board_without_making_move() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.enter_ability_targeting()
	var accepted: bool = screen.handle_cell_selected(4, 7)

	assert_true(accepted, "Клик в ability mode применяет способность")
	assert_eq(screen.game_state.board.small_boards[4][7], 0,
		"Ability targeting не ставит символ в клетку")
	assert_eq(screen.game_state.current_player, PLAYER1,
		"После выбора цели ability игрок всё ещё делает обычный ход")
	assert_false(screen.is_ability_targeting(), "После успешного выбора цель ability mode выключается")
	assert_eq(screen.hud.get_status_text(), "Place a mark")

func test_game_screen_ability_targeting_marks_all_available_boards() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.enter_ability_targeting()

	assert_eq(screen.meta_board.get_board(4).get_access_state(), "targetable")
	assert_eq(screen.hud.get_status_text(), "Pick target")

func test_game_screen_marks_forced_unavailable_boards_as_dimmed() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	screen.handle_cell_selected(0, 0)

	assert_eq(screen.meta_board.get_board(0).get_access_state(), "normal")
	assert_eq(screen.meta_board.get_board(1).get_access_state(), "dimmed")

func test_game_screen_marks_current_players_frozen_board() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)
	screen.game_state.board.current_player = PLAYER2
	screen.game_state.use_ability(3)
	screen.game_state.board.current_player = PLAYER1
	screen.game_state.board.active_board = FREE_CHOICE

	screen.refresh_for_test()

	assert_eq(screen.meta_board.get_board(3).get_access_state(), "frozen")


func test_game_screen_updates_hud_after_language_switch() -> void:
	var screen: Control = GameScreen.new()
	_track_child(screen)
	await wait_process_frames(1)

	assert_eq(screen.hud.get_restart_text(), "Restart")

	screen.hud.select_language("ru")
	await wait_process_frames(1)

	assert_eq(screen.hud.get_restart_text(), "Заново")
	assert_eq(screen.hud.get_language_code(), "ru")
	assert_eq(screen.hud.get_status_text(), "Поставь")


func _track_child(node: Node) -> void:
	add_child(node)
	created_nodes.append(node)
