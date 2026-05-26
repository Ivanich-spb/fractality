extends GutTest

var StatsRecorderScript = load("res://scripts/ui/stats_recorder.gd")
var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")

const TEST_PATH := "user://test_stats_recorder.cfg"
const MODE_PVE := 1  # GameState.Mode.PVE
const MODE_PVP := 0  # GameState.Mode.PVP
const PLAYER1 := 1
const PLAYER2 := 2

var _store: Node


func before_each() -> void:
	_remove_temp()
	_store = ProfileStoreScript.new()
	_store.settings_path = TEST_PATH
	add_child(_store)


func after_each() -> void:
	if _store != null and is_instance_valid(_store):
		_store.free()
	_remove_temp()


func test_recorder_increments_pve_win_counters() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_won(MODE_PVE, PLAYER1, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "matches_played", 0), 1)
	assert_eq(_store.get_value("stats", "wins", 0), 1)
	assert_eq(_store.get_value("stats", "losses", 0), 0)
	assert_eq(_store.get_value("stats", "current_streak", 0), 1)
	assert_eq(_store.get_value("stats", "best_streak", 0), 1)


func test_recorder_increments_pve_loss_resets_streak() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store
	_store.set_value("stats", "current_streak", 3)
	_store.set_value("stats", "best_streak", 3)

	rec.record_match_won(MODE_PVE, PLAYER2, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "losses", 0), 1)
	assert_eq(_store.get_value("stats", "current_streak", -1), 0,
		"PVE-проигрыш обнуляет current_streak")
	assert_eq(_store.get_value("stats", "best_streak", 0), 3,
		"best_streak не уменьшается при loss")


func test_recorder_pve_draw_resets_streak_and_counts_draw() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store
	_store.set_value("stats", "current_streak", 2)

	rec.record_match_draw(MODE_PVE, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "draws", 0), 1)
	assert_eq(_store.get_value("stats", "matches_played", 0), 1)
	assert_eq(_store.get_value("stats", "current_streak", -1), 0,
		"PVE-ничья обнуляет current_streak")


func test_recorder_pvp_does_not_change_wins_or_streak() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_won(MODE_PVP, PLAYER1, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "matches_played", 0), 1,
		"PVP всё равно считает matches_played")
	assert_eq(_store.get_value("stats", "wins", 0), 0,
		"PVP не пишет wins (нет понятия 'вы')")
	assert_eq(_store.get_value("stats", "current_streak", 0), 0,
		"PVP не трогает streak")


func test_recorder_per_character_counters_both_modes() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_won(MODE_PVE, PLAYER1, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats_by_character", "scorpion_matches", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_matches", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "scorpion_wins", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_wins", 0), 0)

	# PVP: оба character получают matches++, выигравший — wins++.
	rec.record_match_won(MODE_PVP, PLAYER2, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats_by_character", "scorpion_matches", 0), 2)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_matches", 0), 2)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_wins", 0), 1)


func test_recorder_draw_increments_per_character_matches_only() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_draw(MODE_PVE, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats_by_character", "scorpion_matches", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "scorpion_wins", 0), 0)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_wins", 0), 0)


func test_recorder_fractality_success_increments_counter() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_fractality_success(MODE_PVE)

	assert_eq(_store.get_value("stats", "fractality_count", 0), 1,
		"Успешная Fractality инкрементит fractality_count")
	assert_eq(_store.get_value("stats", "matches_played", 0), 0,
		"fractality_success не должна трогать matches_played")


func test_recorder_no_op_when_profile_store_null() -> void:
	# Robustness: если autoload не доступен (например в edge-сценарии), recorder молча проходит.
	var rec = StatsRecorderScript.new()
	rec.profile_store = null

	rec.record_match_won(MODE_PVE, PLAYER1, ScorpionCharacter, SubZeroCharacter)
	rec.record_match_draw(MODE_PVE, ScorpionCharacter, SubZeroCharacter)
	rec.record_fractality_success(MODE_PVE)

	# Не должно быть крашей; тест проходит уже фактом, что мы здесь.
	pass_test("Recorder без profile_store не падает")


func _remove_temp() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	if FileAccess.file_exists(TEST_PATH + ".corrupt.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH + ".corrupt.bak"))
