extends GutTest

## Юнит-тесты AbilitySystem без UI и без мутации BoardLogic API.

var AbilitySystem = load("res://scripts/core/ability_system.gd")
var CharacterData = load("res://scripts/characters/character_data.gd")

const PLAYER1 := 1
const PLAYER2 := 2
const FREE_CHOICE := -1

var board: BoardLogic
var abilities


func before_each() -> void:
	board = BoardLogic.new()
	abilities = AbilitySystem.new()
	abilities.setup_characters(_make_character(PLAYER1, "redirect_target_board"),
		_make_character(PLAYER2, "freeze_board"))


func test_ability_can_only_be_used_once_per_player() -> void:
	assert_true(abilities.use_ability(PLAYER1, 4, board), "Первое использование проходит")
	assert_false(abilities.use_ability(PLAYER1, 5, board), "Повторное использование запрещено")
	assert_false(abilities.can_use_ability(PLAYER1), "После использования ability недоступна")


func test_freeze_blocks_only_opponents_next_move() -> void:
	assert_true(abilities.use_ability(PLAYER2, 3, board))

	assert_true(abilities.is_board_frozen_for_player(PLAYER1, 3))
	assert_false(abilities.is_board_frozen_for_player(PLAYER2, 3))
	assert_true(abilities.is_board_frozen(3))
	assert_eq(abilities.get_frozen_boards(), [3])
	assert_eq(abilities.get_frozen_boards_for_player(PLAYER1), [3])
	assert_eq(abilities.get_frozen_boards_for_player(PLAYER2), [])


func test_freeze_rejects_victims_next_move_and_clears_after_valid_move() -> void:
	abilities.use_ability(PLAYER2, 3, board)

	assert_false(abilities.can_player_move_to_board(PLAYER1, 3), "Замороженная доска запрещена жертве")
	assert_false(abilities.can_player_move_to_board(PLAYER2, 3),
		"Визуально замороженная доска не принимает ходы до снятия эффекта")
	assert_true(abilities.can_player_move_to_board(PLAYER1, 4), "Другая доска доступна")
	assert_eq(abilities.get_pending_freeze_for_test(PLAYER1), 3)

	abilities.after_valid_move(PLAYER1, board)

	assert_false(abilities.is_board_frozen(3),
		"Freeze снимается после следующего валидного хода жертвы")
	assert_eq(abilities.get_pending_freeze_for_test(PLAYER1), -1)


func test_freeze_forces_free_choice_when_active_board_is_frozen() -> void:
	board.active_board = 3

	abilities.use_ability(PLAYER2, 3, board)

	assert_eq(board.active_board, FREE_CHOICE,
		"Если целевая active board заморожена для следующего игрока, ход становится свободным")


func test_freeze_gives_caster_free_choice_for_regular_move() -> void:
	board.current_player = PLAYER2
	board.active_board = 5

	assert_true(abilities.use_ability(PLAYER2, 3, board))

	assert_eq(board.active_board, FREE_CHOICE,
		"После Freeze применивший игрок делает обычный ход в любую доступную доску")
	assert_false(abilities.can_player_move_to_board(PLAYER2, 3),
		"Замороженная доска остаётся недоступной даже для применившего игрока")
	assert_true(abilities.can_player_move_to_board(PLAYER2, 4),
		"Применивший игрок может выбрать любую другую доступную доску")


func test_redirect_overrides_active_board_after_users_next_move() -> void:
	abilities.use_ability(PLAYER1, 4, board)

	board.make_move(0, 0)
	abilities.after_valid_move(PLAYER1, board)

	assert_eq(board.active_board, 4, "Redirect переопределяет active board после обычного хода")
	assert_false(abilities.has_pending_redirect(PLAYER1), "Pending redirect расходуется")


func test_lightning_line_clears_global_horizontal_row() -> void:
	abilities.setup_characters(_make_character(PLAYER1, "clear_horizontal_line"),
		_make_character(PLAYER2, "freeze_board"))
	board.small_boards[3][3] = PLAYER1
	board.small_boards[3][4] = PLAYER2
	board.small_boards[4][5] = PLAYER1
	board.small_boards[5][3] = PLAYER2
	board.small_boards[0][3] = PLAYER1
	board.board_winners[5] = PLAYER2

	assert_true(abilities.use_ability(PLAYER1, 4, board, 4))

	assert_eq(board.small_boards[3][3], BoardLogic.EMPTY)
	assert_eq(board.small_boards[3][4], BoardLogic.EMPTY)
	assert_eq(board.small_boards[4][5], BoardLogic.EMPTY)
	assert_eq(board.small_boards[5][3], PLAYER2,
		"Закрытые малые доски не очищаются")
	assert_eq(board.small_boards[0][3], PLAYER1,
		"Другие глобальные ряды не очищаются")
	assert_eq(abilities.get_last_affected_cells().size(), 3)
	assert_false(abilities.can_use_ability(PLAYER1))


func test_lightning_line_does_not_spend_on_empty_row() -> void:
	abilities.setup_characters(_make_character(PLAYER1, "clear_horizontal_line"),
		_make_character(PLAYER2, "freeze_board"))

	assert_false(abilities.use_ability(PLAYER1, 4, board, 4))
	assert_true(abilities.can_use_ability(PLAYER1),
		"Пустая цель не тратит одноразовую способность")


func test_soul_erase_removes_enemy_occupied_open_cell() -> void:
	abilities.setup_characters(_make_character(PLAYER1, "redirect_target_board"),
		_make_character(PLAYER2, "erase_symbol"))
	board.small_boards[4][7] = PLAYER1

	assert_true(abilities.use_ability(PLAYER2, 4, board, 7))

	assert_eq(board.small_boards[4][7], BoardLogic.EMPTY)
	assert_eq(abilities.get_last_affected_cells(), [Vector2i(4, 7)])
	assert_false(abilities.can_use_ability(PLAYER2))


func test_soul_erase_rejects_empty_or_closed_cell_without_spending() -> void:
	abilities.setup_characters(_make_character(PLAYER1, "redirect_target_board"),
		_make_character(PLAYER2, "erase_symbol"))

	assert_false(abilities.use_ability(PLAYER2, 4, board, 7))
	assert_true(abilities.can_use_ability(PLAYER2))

	board.board_winners[4] = BoardLogic.EMPTY
	board.small_boards[4][7] = PLAYER2

	assert_false(abilities.use_ability(PLAYER2, 4, board, 7))
	assert_true(abilities.can_use_ability(PLAYER2),
		"Свои символы Soul Erase не удаляет и ability не тратит")

	board.small_boards[4][7] = PLAYER1
	board.board_winners[4] = PLAYER1

	assert_false(abilities.use_ability(PLAYER2, 4, board, 7))
	assert_true(abilities.can_use_ability(PLAYER2))


func test_reset_clears_usage_redirects_and_freezes() -> void:
	abilities.use_ability(PLAYER1, 4, board)
	abilities.use_ability(PLAYER2, 3, board)

	abilities.reset()

	assert_true(abilities.can_use_ability(PLAYER1))
	assert_true(abilities.can_use_ability(PLAYER2))
	assert_false(abilities.has_pending_redirect(PLAYER1))
	assert_false(abilities.is_board_frozen_for_player(PLAYER1, 3))
	assert_eq(abilities.get_pending_freeze_for_test(PLAYER1), -1)


func _make_character(player: int, ability_id: String):
	var character = CharacterData.new()
	character.player = player
	character.ability_id = ability_id
	return character
