extends GutTest

## Тесты базового EN/RU слоя локализации.

var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")
var manager: Node

const TEST_SETTINGS_PATH := "user://test_localization_settings.cfg"


func before_each() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))

	manager = LocalizationManagerScript.new()
	manager.settings_path = TEST_SETTINGS_PATH
	add_child(manager)
	await wait_process_frames(1)


func after_each() -> void:
	if is_instance_valid(manager):
		manager.free()
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	TranslationServer.set_locale("en")


func test_default_locale_is_english() -> void:
	assert_eq(manager.get_locale(), "en", "English используется по умолчанию")
	assert_eq(TranslationServer.get_locale(), "en")


func test_set_locale_to_russian_changes_translation_server() -> void:
	var accepted: bool = manager.set_locale("ru")

	assert_true(accepted, "Russian locale поддерживается")
	assert_eq(manager.get_locale(), "ru")
	assert_eq(TranslationServer.get_locale(), "ru")


func test_unsupported_locale_is_rejected() -> void:
	manager.set_locale("ru")

	var accepted: bool = manager.set_locale("de")

	assert_false(accepted, "Unsupported locale отклоняется")
	assert_eq(manager.get_locale(), "ru", "Текущий locale не меняется")


func test_locale_choice_is_saved_and_loaded() -> void:
	manager.set_locale("ru")
	manager.free()

	manager = LocalizationManagerScript.new()
	manager.settings_path = TEST_SETTINGS_PATH
	add_child(manager)
	await wait_process_frames(1)

	assert_eq(manager.get_locale(), "ru", "Locale загружается из settings файла")


func test_translation_messages_are_registered() -> void:
	manager.set_locale("ru")
	assert_eq(tr("UI_RESTART"), "Заново")

	manager.set_locale("en")
	assert_eq(tr("UI_RESTART"), "Restart")


func test_imported_translation_resources_can_be_loaded_for_web_export() -> void:
	assert_true(ResourceLoader.exists("res://assets/i18n/ui.en.translation"),
		"Godot import должен создать English translation resource для Web export")
	assert_true(ResourceLoader.exists("res://assets/i18n/ui.ru.translation"),
		"Godot import должен создать Russian translation resource для Web export")
	assert_true(manager._load_imported_translations(),
		"LocalizationManager должен уметь загрузить импортированные translations без raw CSV")
