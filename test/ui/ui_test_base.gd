extends GutTest

## Общая база для UI-тестов: загрузки сцен/ресурсов, общие константы,
## изоляция before_each/after_each (locale + audio settings), хелперы и
## FakeAIPlayer. Файл намеренно без префикса test_, чтобы GUT не собирал его
## как набор тестов; конкретные наборы наследуются через extends.

var Cell = load("res://scripts/ui/cell.gd")
var Board = load("res://scripts/ui/board.gd")
var GameScreen = load("res://scripts/ui/game_screen.gd")
var MainMenu = load("res://scripts/ui/main_menu.gd")
var StartupSplash = load("res://scripts/ui/startup_splash.gd")
var PlayerPanel = load("res://scripts/ui/player_panel.gd")
var FinisherScene = load("res://scripts/ui/finisher_scene.gd")
var DrawScene = load("res://scripts/ui/draw_scene.gd")
var CatEyeBlink = load("res://scripts/ui/cat_eye_blink.gd")
var FirstMatchOnboarding = load("res://scripts/ui/first_match_onboarding.gd")
var SpriteStripPlayer = load("res://scripts/ui/sprite_strip_player.gd")
var CharacterData = load("res://scripts/characters/character_data.gd")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var RaidenCharacter = load("res://resources/characters/raiden.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")

const PLAYER1 := 1
const PLAYER2 := 2
const FREE_CHOICE := -1

var created_nodes: Array[Node] = []
var localization_manager: Node

const TEST_SETTINGS_PATH := "user://test_playable_ui_settings.cfg"
const TEST_AUDIO_SETTINGS_PATH := "user://test_playable_ui_audio.cfg"
const TEST_PROFILE_SETTINGS_PATH := "user://test_playable_ui_profile.cfg"
var _audio_settings_path_backup := "user://settings.cfg"
var _profile_settings_path_backup := "user://profile.cfg"


class FakeAIPlayer:
	extends RefCounted

	var last_difficulty: int = -1

	func get_move(board: BoardLogic, difficulty: int, _blocked_boards: Array = [],
			_time_budget_ms: int = -1) -> Vector2i:
		last_difficulty = difficulty
		return board.get_valid_moves()[0]

	func get_move_async(board: BoardLogic, difficulty: int, _scene_tree: SceneTree,
			blocked_boards: Array = [], _time_budget_ms: int = -1) -> Vector2i:
		last_difficulty = difficulty
		for move: Vector2i in board.get_valid_moves():
			if not blocked_boards.has(move.x):
				return move
		return board.get_valid_moves()[0]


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
	FirstMatchOnboarding.set_seen_for_test(true)
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("reset_debug_state"):
		audio.reset_debug_state()
	# Тесты музыки вызывают set_music_enabled, который персистит в settings_path.
	# Перенаправляем autoload на временный файл, чтобы не трогать реальный
	# user://settings.cfg (иначе можно молча выключить музыку сплэша).
	if audio != null and "settings_path" in audio:
		_audio_settings_path_backup = audio.settings_path
		audio.settings_path = TEST_AUDIO_SETTINGS_PATH
		audio.music_enabled = true
		if FileAccess.file_exists(TEST_AUDIO_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_AUDIO_SETTINGS_PATH))

	# Тоже изолируем ProfileStore: stats-тесты пишут wins/streak в settings_path.
	# Без переадресации каждый прогон будет молча мутировать реальный user://profile.cfg.
	var profile := get_node_or_null("/root/ProfileStore")
	if profile != null and "settings_path" in profile:
		_profile_settings_path_backup = profile.settings_path
		profile.settings_path = TEST_PROFILE_SETTINGS_PATH
		if FileAccess.file_exists(TEST_PROFILE_SETTINGS_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE_SETTINGS_PATH))
		if profile.has_method("reset"):
			profile.reset()
	await wait_process_frames(1)


func after_each() -> void:
	for node: Node in created_nodes:
		if is_instance_valid(node):
			node.free()
	created_nodes.clear()
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and "settings_path" in audio:
		audio.music_enabled = true
		audio.settings_path = _audio_settings_path_backup
	if FileAccess.file_exists(TEST_AUDIO_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_AUDIO_SETTINGS_PATH))

	var profile := get_node_or_null("/root/ProfileStore")
	if profile != null and "settings_path" in profile:
		if profile.has_method("reset"):
			profile.reset()
		profile.settings_path = _profile_settings_path_backup
	if FileAccess.file_exists(TEST_PROFILE_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE_SETTINGS_PATH))
	TranslationServer.set_locale("en")


func _track_child(node: Node) -> void:
	add_child(node)
	created_nodes.append(node)


func _count_marks(board: BoardLogic, player: int) -> int:
	var count := 0
	for small_board: Array in board.small_boards:
		for cell: int in small_board:
			if cell == player:
				count += 1
	return count


func _first_available_human_move(board: BoardLogic, frozen_boards: Array) -> Vector2i:
	for move: Vector2i in board.get_valid_moves():
		if not frozen_boards.has(move.x):
			return move
	return board.get_valid_moves()[0]


func _first_non_fractality_target(targets: Array) -> Vector2i:
	for board_idx: int in 9:
		for cell_idx: int in 9:
			var point := Vector2i(board_idx, cell_idx)
			if not targets.has(point):
				return point
	return Vector2i(0, 0)


func _audio_manager():
	var audio = get_node_or_null("/root/AudioManager")
	assert_not_null(audio, "AudioManager autoload должен быть доступен в UI-тестах")
	return audio
