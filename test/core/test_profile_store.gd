extends GutTest

var ProfileStoreScript = load("res://scripts/core/profile_store.gd")

const TEST_PATH := "user://test_profile_store.cfg"


func before_each() -> void:
	_remove_temp(TEST_PATH)
	_remove_temp(TEST_PATH + ".corrupt.bak")


func after_each() -> void:
	_remove_temp(TEST_PATH)
	_remove_temp(TEST_PATH + ".corrupt.bak")


func test_profile_store_returns_default_when_file_missing() -> void:
	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

	assert_eq(store.get_value("stats", "matches_played", 0), 0,
		"Отсутствующий файл → дефолт возвращается без ошибки")
	assert_eq(store.get_value("stats", "missing_key", "fallback"), "fallback",
		"Отсутствующий ключ → возвращается переданный default")
	store.free()


func test_profile_store_round_trips_value_to_disk() -> void:
	var writer: Node = ProfileStoreScript.new()
	writer.settings_path = TEST_PATH
	add_child(writer)
	writer.set_value("stats", "matches_played", 3)
	writer.free()

	var reader: Node = ProfileStoreScript.new()
	reader.settings_path = TEST_PATH
	add_child(reader)
	assert_eq(reader.get_value("stats", "matches_played", 0), 3,
		"Значение, записанное set_value, читается новой инстанцией")
	reader.free()


func test_profile_store_writes_current_version_on_first_save() -> void:
	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)
	store.set_value("stats", "matches_played", 1)
	store.free()

	var config := ConfigFile.new()
	assert_eq(config.load(TEST_PATH), OK, "Файл должен существовать после set_value")
	assert_eq(int(config.get_value("meta", "version", -1)), 1,
		"Первое сохранение пишет CURRENT_VERSION в [meta] version")


func test_profile_store_treats_unversioned_file_as_current() -> void:
	# Файл без секции [meta] — считаем версией 1, миграцию не вызываем.
	var prep := ConfigFile.new()
	prep.set_value("stats", "matches_played", 7)
	prep.save(TEST_PATH)

	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

	assert_eq(store.get_version(), 1, "Файл без version → текущая схема")
	assert_eq(store.last_migrated_from, -1,
		"Миграция не должна срабатывать на файле без [meta]")
	assert_eq(store.get_value("stats", "matches_played", 0), 7,
		"Данные читаются как обычно")
	store.free()


func test_profile_store_calls_migrate_for_older_version() -> void:
	var prep := ConfigFile.new()
	prep.set_value("meta", "version", 0)
	prep.set_value("stats", "matches_played", 5)
	prep.save(TEST_PATH)

	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

	assert_eq(store.last_migrated_from, 0,
		"Старый version → _migrate вызывается с from_version=0")
	assert_eq(store.get_version(), 1,
		"После миграции версия становится CURRENT_VERSION")
	store.free()


func test_profile_store_preserves_future_version_file() -> void:
	# Файл из будущей версии не должен затираться: миграция не запускается,
	# get_version возвращает то, что лежит в файле.
	var prep := ConfigFile.new()
	prep.set_value("meta", "version", 99)
	prep.set_value("stats", "matches_played", 11)
	prep.save(TEST_PATH)

	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

	assert_eq(store.get_version(), 99,
		"Будущая версия читается как есть, без перезаписи")
	assert_eq(store.last_migrated_from, -1,
		"Миграция вверх по версии не выполняется")
	assert_eq(store.get_value("stats", "matches_played", 0), 11,
		"Данные сохраняются нетронутыми")
	store.free()


func _remove_temp(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
