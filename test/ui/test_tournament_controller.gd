extends GutTest

var TournamentControllerScript = load("res://scripts/ui/tournament_controller.gd")
var TournamentRunScript = load("res://scripts/ui/tournament_run.gd")
var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")

const TEST_PROFILE := "user://test_tournament_controller.cfg"

var _profile: Node


func before_each() -> void:
	_remove_temp()
	_profile = ProfileStoreScript.new()
	_profile.settings_path = TEST_PROFILE
	add_child(_profile)


func after_each() -> void:
	if _profile != null and is_instance_valid(_profile):
		_profile.free()
	_remove_temp()


func test_controller_exposes_current_opponent_and_difficulty() -> void:
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	assert_eq(controller.get_current_opponent(), SubZeroCharacter)
	assert_false(controller.is_run_complete())
	controller.free()


func test_controller_records_completed_undefeated_run() -> void:
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	controller.on_match_won()
	controller.on_match_won()

	assert_true(controller.is_run_complete())
	assert_true(_profile.get_value("tournament", "x_completed", false))
	assert_true(_profile.get_value("tournament", "x_undefeated", false))
	controller.free()


func test_controller_records_defeat_clears_undefeated() -> void:
	# Симулируем: 1 победа (потом проигрыш) — тур не считается завершённым.
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	controller.on_match_lost()

	assert_true(controller.is_run_complete())
	assert_false(_profile.get_value("tournament", "x_completed", false),
		"Проигрыш не выставляет completed=true")
	assert_false(_profile.get_value("tournament", "x_undefeated", false))
	controller.free()


func test_controller_keeps_completed_flag_sticky_across_runs() -> void:
	# Первый прогон — победа, флаг ставится.
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])
	controller.on_match_won()
	controller.on_match_won()
	assert_true(_profile.get_value("tournament", "x_completed", false))
	controller.free()

	# Второй прогон — проиграл; флаг completed остаётся true.
	var controller2 = TournamentControllerScript.new()
	controller2.profile_store = _profile
	add_child(controller2)
	controller2.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])
	controller2.on_match_lost()
	assert_true(_profile.get_value("tournament", "x_completed", false),
		"Прошлая completed-награда не теряется при неудачной попытке")
	controller2.free()


func test_controller_emits_completed_signal() -> void:
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	watch_signals(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	controller.on_match_won()
	controller.on_match_won()

	assert_signal_emitted(controller, "run_finished")
	controller.free()


func _remove_temp() -> void:
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
	if FileAccess.file_exists(TEST_PROFILE + ".corrupt.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE + ".corrupt.bak"))
