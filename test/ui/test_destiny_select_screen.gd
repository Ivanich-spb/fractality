extends GutTest

var DestinySelectScreenScript = load("res://scripts/ui/destiny_select_screen.gd")
var TournamentRunScript = load("res://scripts/ui/tournament_run.gd")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var RaidenCharacter = load("res://resources/characters/raiden.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")

const TEST_SETTINGS_PATH := "user://test_destiny_screen.cfg"

var _loc: Node


func before_each() -> void:
	_loc = get_node_or_null("/root/LocalizationManager")
	if _loc == null:
		_loc = LocalizationManagerScript.new()
		add_child(_loc)
	_loc.settings_path = TEST_SETTINGS_PATH
	_loc.set_locale("en")
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("reset_debug_state"):
		audio.reset_debug_state()


func after_each() -> void:
	TranslationServer.set_locale("en")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func test_destiny_screen_shows_localized_title() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)

	assert_eq(screen.get_title_for_test(), "Choose your destiny",
		"Заголовок берётся из DESTINY_TITLE")
	screen.free()


func test_destiny_screen_plays_announcer_on_ready() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	assert_not_null(audio, "AudioManager autoload нужен")

	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)

	assert_eq(audio.last_scope, "announcer")
	assert_eq(audio.last_key, "choose_your_destiny",
		"Экран триггерит announcer-линию choose_your_destiny")
	screen.free()


func test_destiny_screen_emits_fighter_selected_for_x_side() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)
	watch_signals(screen)

	screen.select_fighter_for_test(ScorpionCharacter, TournamentRunScript.SIDE_X)

	assert_signal_emitted(screen, "fighter_selected")
	assert_signal_emitted_with_parameters(screen, "fighter_selected",
		[ScorpionCharacter, TournamentRunScript.SIDE_X])
	screen.free()


func test_destiny_screen_lists_all_four_fighters() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)

	var names: Array = screen.get_displayed_names_for_test()
	assert_true(names.has("Scorched Paw"), "Scorched Paw в списке")
	assert_true(names.has("Raithunder"), "Raithunder в списке")
	assert_true(names.has("Sub-Furro"), "Sub-Furro в списке")
	assert_true(names.has("Shawmancer"), "Shawmancer в списке")
	screen.free()


func test_destiny_screen_back_button_emits_closed() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)
	watch_signals(screen)

	assert_eq(screen.get_back_button_text_for_test(), "Back to menu",
		"Кнопка возврата подписана из DESTINY_BACK")

	screen.press_back_for_test()

	assert_signal_emitted(screen, "closed",
		"Кнопка Back эмитит closed для возврата в меню")
	screen.free()
