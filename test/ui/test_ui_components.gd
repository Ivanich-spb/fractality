extends GutTest

## Контракт-тесты структурных UI-компонентов без полного GameScreen:
## ResultOverlay, CenterBanner, MatchAudioBridge, GameScreenPresenter.

var ResultOverlay = load("res://scripts/ui/result_overlay.gd")
var CenterBanner = load("res://scripts/ui/center_banner.gd")
var MatchAudioBridge = load("res://scripts/ui/match_audio_bridge.gd")
var GameScreenPresenter = load("res://scripts/ui/game_screen_presenter.gd")
var CharacterData = load("res://scripts/characters/character_data.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")

const PLAYER1 := 1
const TEST_SETTINGS_PATH := "user://test_ui_components_settings.cfg"

var created_nodes: Array[Node] = []
var localization_manager: Node


class FakeResultGameState:
	extends Node

	var game_won_by: int = 0
	var character

	func get_character_for_player(_player: int):
		return character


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

	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("reset_debug_state"):
		audio.reset_debug_state()
	if audio != null:
		audio.music_enabled = true
	await wait_process_frames(1)


func after_each() -> void:
	for node: Node in created_nodes:
		if is_instance_valid(node):
			node.free()
	created_nodes.clear()
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	TranslationServer.set_locale("en")


# --- ResultOverlay ---

func test_result_overlay_formats_win_titles() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, true)
	assert_true(overlay.is_showing(), "show_result показывает overlay")
	assert_eq(overlay.get_title_for_test(), "Scorched Paw wins! Fractality!",
		"Успешная Fractality даёт payoff-заголовок")

	overlay.show_result(state, false)
	assert_eq(overlay.get_title_for_test(), "Scorched Paw wins!",
		"Без Fractality — plain-win заголовок")


func test_result_overlay_draw_and_hide() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = 0

	overlay.show_result(state, false)
	assert_eq(overlay.get_title_for_test(), "Continue?",
		"Ничья (нет победителя) показывает нейтральный заголовок")

	overlay.hide_result()
	assert_false(overlay.is_showing(), "hide_result прячет overlay")


func test_result_overlay_buttons_emit_signals() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	watch_signals(overlay)

	overlay.request_restart_for_test()
	assert_signal_emitted(overlay, "restart_requested")

	overlay.request_menu_for_test()
	assert_signal_emitted(overlay, "menu_requested")


# --- CenterBanner ---

func test_center_banner_show_and_hide() -> void:
	var banner: PanelContainer = CenterBanner.new()
	_track_child(banner)

	banner.show_banner("UI_HINT_FROZEN")
	assert_true(banner.is_showing(), "show_banner делает баннер видимым")
	assert_eq(banner.get_text_for_test(), "Board is frozen",
		"Баннер показывает локализованный текст ключа")

	banner.hide_banner()
	assert_false(banner.is_showing(), "hide_banner скрывает баннер")
	assert_eq(banner.get_text_for_test(), "", "Скрытый баннер не отдаёт текст")


# --- MatchAudioBridge ---

func test_match_audio_bridge_delegates_to_audio_manager() -> void:
	var bridge = MatchAudioBridge.new()
	var owner := Node.new()
	_track_child(owner)
	var audio = _audio_manager()

	bridge.play_ui(owner, "click")
	assert_eq(audio.last_scope, "ui")
	assert_eq(audio.last_key, "click")

	bridge.play_character(owner, ScorpionCharacter, "mark_place")
	assert_eq(audio.last_scope, "character")
	assert_eq(audio.last_key, "mark_place")

	bridge.play_finisher(owner, ScorpionCharacter, "finisher_impact")
	assert_eq(audio.last_scope, "finisher")
	assert_eq(audio.last_key, "finisher_impact")

	bridge.play_draw(owner, "milk_sip_loop")
	assert_eq(audio.last_scope, "draw")
	assert_eq(audio.last_key, "milk_sip_loop")

	bridge.play_announcer(owner, "finish_him")
	assert_eq(audio.last_scope, "announcer")
	assert_eq(audio.last_key, "finish_him")

	bridge.play_music(owner, "menu_loop")
	assert_eq(audio.last_scope, "music")
	assert_eq(audio.last_key, "menu_loop")

	audio.music_enabled = false
	assert_false(bridge.is_music_enabled(owner),
		"is_music_enabled отражает состояние AudioManager")
	audio.music_enabled = true
	assert_true(bridge.is_music_enabled(owner))


# --- GameScreenPresenter ---

func test_presenter_character_display_name() -> void:
	assert_eq(GameScreenPresenter.character_display_name(ScorpionCharacter), "Scorched Paw",
		"Имя берётся из CharacterData")

	var nameless = CharacterData.new()
	nameless.display_name = ""
	assert_eq(GameScreenPresenter.character_display_name(nameless), "",
		"Пустое имя пробрасывается как есть")

	assert_eq(GameScreenPresenter.character_display_name(null), "?",
		"null-персонаж даёт безопасный fallback")


func test_result_overlay_tournament_mode_shows_continue_actions() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	overlay.tournament_label_key = "TOURNAMENT_NEXT_OPPONENT"
	overlay.tournament_label_values = {"name": "Shawmancer"}
	overlay.tournament_action_continue_key = "TOURNAMENT_CONTINUE"
	overlay.tournament_action_quit_key = "TOURNAMENT_QUIT"

	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, false)

	assert_eq(overlay.get_title_for_test(), "Next opponent: Shawmancer",
		"Tournament-режим показывает локализованный заголовок с {name}")
	assert_eq(overlay.get_continue_button_text_for_test(), "Continue")
	assert_eq(overlay.get_quit_button_text_for_test(), "Quit tournament")


func test_result_overlay_tournament_actions_emit_dedicated_signals() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	overlay.tournament_label_key = "TOURNAMENT_VICTORY"
	overlay.tournament_action_continue_key = "TOURNAMENT_CONTINUE"
	overlay.tournament_action_quit_key = "TOURNAMENT_QUIT"

	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, false)
	watch_signals(overlay)

	overlay.request_tournament_continue_for_test()
	assert_signal_emitted(overlay, "tournament_continue_requested")

	overlay.request_tournament_quit_for_test()
	assert_signal_emitted(overlay, "tournament_quit_requested")


func test_result_overlay_shows_pve_wins_inline_tickup() -> void:
	var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
	var fake_profile: Node = ProfileStoreScript.new()
	fake_profile.settings_path = "user://test_overlay_profile.cfg"
	if FileAccess.file_exists(fake_profile.settings_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(fake_profile.settings_path))
	add_child(fake_profile)
	fake_profile.set_value("stats", "wins", 4)

	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	overlay.profile_store = fake_profile
	overlay.show_pve_stats = true

	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, true)
	assert_eq(overlay.get_wins_inline_for_test(), "Wins: 4",
		"PVE result overlay показывает текущее значение wins inline")

	# Tick-up: при следующем show wins выросло на 1.
	fake_profile.set_value("stats", "wins", 5)
	overlay.show_result(state, false)
	assert_eq(overlay.get_wins_inline_for_test(), "Wins: 5",
		"Inline-строка обновляется на новый wins после повторного show")

	fake_profile.free()
	if FileAccess.file_exists("user://test_overlay_profile.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_overlay_profile.cfg"))


func test_result_overlay_hides_pve_wins_when_disabled() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	overlay.show_pve_stats = false  # PVP-режим

	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, true)
	assert_eq(overlay.get_wins_inline_for_test(), "",
		"В PVP-режиме wins-inline не показывается")


func _track_child(node: Node) -> void:
	add_child(node)
	created_nodes.append(node)


func _audio_manager():
	var audio = get_node_or_null("/root/AudioManager")
	assert_not_null(audio, "AudioManager autoload должен быть доступен в UI-тестах")
	return audio
