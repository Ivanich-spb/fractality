extends GutTest

var StatsPanelScript = load("res://scripts/ui/stats_panel.gd")
var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")

const TEST_PROFILE := "user://test_stats_panel_profile.cfg"

var _profile: Node
var _loc: Node


func before_each() -> void:
	_remove_temp()
	_profile = ProfileStoreScript.new()
	_profile.settings_path = TEST_PROFILE
	add_child(_profile)

	_loc = get_node_or_null("/root/LocalizationManager")
	if _loc == null:
		_loc = LocalizationManagerScript.new()
		add_child(_loc)
	_loc.set_locale("en")


func after_each() -> void:
	if _profile != null and is_instance_valid(_profile):
		_profile.free()
	TranslationServer.set_locale("en")
	_remove_temp()


func test_stats_panel_shows_localized_counters() -> void:
	_profile.set_value("stats", "matches_played", 5)
	_profile.set_value("stats", "wins", 3)
	_profile.set_value("stats", "losses", 2)
	_profile.set_value("stats", "draws", 0)
	_profile.set_value("stats", "current_streak", 1)
	_profile.set_value("stats", "best_streak", 4)
	_profile.set_value("stats", "fractality_count", 2)

	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	add_child(panel)
	panel.refresh()

	var text: String = panel.get_summary_text_for_test()
	assert_true(text.find("Matches: 5") != -1, "Matches line present")
	assert_true(text.find("Wins: 3") != -1, "Wins line present")
	assert_true(text.find("Losses: 2") != -1, "Losses line present")
	assert_true(text.find("Draws: 0") != -1, "Draws line present")
	assert_true(text.find("Current streak: 1") != -1, "Current streak line")
	assert_true(text.find("Best streak: 4") != -1, "Best streak line")
	assert_true(text.find("Fractalities: 2") != -1, "Fractalities line")

	panel.free()


func test_stats_panel_lists_per_character_breakdown() -> void:
	_profile.set_value("stats_by_character", "scorpion_matches", 3)
	_profile.set_value("stats_by_character", "scorpion_wins", 2)
	_profile.set_value("stats_by_character", "sub_zero_matches", 3)
	_profile.set_value("stats_by_character", "sub_zero_wins", 1)

	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	panel.character_resources = [ScorpionCharacter, SubZeroCharacter]
	add_child(panel)
	panel.refresh()

	var text: String = panel.get_summary_text_for_test()
	assert_true(text.find("By character") != -1, "Header present")
	# Использует display_name из CharacterData ("Scorched Paw" и "Sub-Furro").
	assert_true(text.find("Scorched Paw: 3 matches") != -1,
		"Per-character line for Scorched Paw")
	assert_true(text.find("2 wins") != -1, "Wins count rendered")
	panel.free()


func test_stats_panel_close_button_emits_signal() -> void:
	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	add_child(panel)
	watch_signals(panel)

	panel.request_close_for_test()

	assert_signal_emitted(panel, "close_requested")
	panel.free()


func test_stats_panel_relocalizes_on_locale_change() -> void:
	_profile.set_value("stats", "wins", 7)
	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	add_child(panel)
	panel.refresh()
	assert_true(panel.get_summary_text_for_test().find("Wins: 7") != -1,
		"EN: Wins line in English")

	_loc.set_locale("ru")
	panel.refresh()
	assert_true(panel.get_summary_text_for_test().find("Побед: 7") != -1,
		"RU: Wins line in Russian")
	panel.free()


func _remove_temp() -> void:
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
	if FileAccess.file_exists(TEST_PROFILE + ".corrupt.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE + ".corrupt.bak"))
