extends GutTest

var TournamentRunScript = load("res://scripts/ui/tournament_run.gd")
var AIPlayer = load("res://scripts/core/ai_player.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var RaidenCharacter = load("res://resources/characters/raiden.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")


func test_run_starts_with_first_opponent_and_hard_ai() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	assert_eq(run.side, TournamentRunScript.SIDE_X, "Сторона = X")
	assert_eq(run.player_character, ScorpionCharacter)
	assert_eq(run.current_opponent(), SubZeroCharacter,
		"Первый opponent — голова списка")
	assert_eq(run.current_match_index(), 0)
	assert_eq(run.total_matches(), 2)
	assert_false(run.is_complete())
	assert_false(run.was_lost())


func test_run_advance_on_win_moves_to_next_opponent() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	run.advance(true)

	assert_eq(run.current_opponent(), ShangTsungCharacter,
		"После победы — следующий opponent")
	assert_eq(run.current_match_index(), 1)
	assert_false(run.is_complete())


func test_run_completes_when_last_match_won() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])
	run.advance(true)
	run.advance(true)

	assert_true(run.is_complete())
	assert_false(run.was_lost())
	assert_true(run.is_undefeated())


func test_run_loss_ends_tournament_and_marks_defeat() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	run.advance(false)

	assert_true(run.is_complete(), "Поражение завершает турнир сразу")
	assert_true(run.was_lost())
	assert_false(run.is_undefeated())


func test_run_difficulty_ramp_last_two_hard_extra_hard() -> void:
	var two_opponents = [SubZeroCharacter, ShangTsungCharacter]
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter, two_opponents)

	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.HARD,
		"Предпоследний матч идёт на HARD")
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.EXTRA_HARD,
		"Финальный матч — EXTRA_HARD")


func test_run_difficulty_for_long_ladder_ramps_to_extra_hard() -> void:
	# Гипотетический ростер на 4 соперника: первые два — MEDIUM,
	# затем HARD, затем EXTRA_HARD.
	var four = [SubZeroCharacter, ShangTsungCharacter,
		SubZeroCharacter, ShangTsungCharacter]
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter, four)

	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.MEDIUM)
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.MEDIUM)
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.HARD)
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.EXTRA_HARD)


func test_run_side_o_advances_through_x_opponents() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_O, SubZeroCharacter,
		[ScorpionCharacter, RaidenCharacter])

	assert_eq(run.side, TournamentRunScript.SIDE_O)
	assert_eq(run.current_opponent(), ScorpionCharacter)
	run.advance(true)
	assert_eq(run.current_opponent(), RaidenCharacter)
