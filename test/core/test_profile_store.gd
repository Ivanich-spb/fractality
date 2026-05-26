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


func test_profile_store_recovers_from_corrupt_file() -> void:
	# Невалидное value-выражение — ConfigFile.load возвращает ERR_PARSE_ERROR.
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("[section]\nkey=Vector2(broken,\n")
	f.close()

	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

	# ConfigFile логирует engine-error при парсе — это ожидаемая часть recovery.
	assert_engine_error("ConfigFile parse error",
		"Битый cfg порождает engine-error, ожидаемо")
	assert_eq(store.get_value("stats", "matches_played", 0), 0,
		"Битый файл → дефолты, не краш")
	assert_eq(store.get_version(), 1,
		"После recovery версия = CURRENT_VERSION")
	assert_eq(store.last_corrupt_backup_path, TEST_PATH + ".corrupt.bak",
		"Битый файл сохраняется в .corrupt.bak для постмортема")
	assert_true(FileAccess.file_exists(TEST_PATH + ".corrupt.bak"),
		"Бекап реально лежит на диске")
	store.free()


func test_profile_store_missing_file_does_not_create_backup() -> void:
	# Чистый первый запуск: нет cfg, нет backup, нет ошибок.
	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

	assert_eq(store.last_corrupt_backup_path, "",
		"Отсутствие файла — это норма, не корраптация")
	assert_false(FileAccess.file_exists(TEST_PATH + ".corrupt.bak"),
		"Бекап создаётся только для битого файла")
	store.free()


func test_profile_store_emits_profile_changed_on_set() -> void:
	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)
	watch_signals(store)

	store.set_value("stats", "matches_played", 4)

	assert_signal_emitted(store, "profile_changed",
		"set_value эмитит profile_changed")
	# GUT-сигнатура: (object, signal_name, parameters_array, index). Без message.
	assert_signal_emitted_with_parameters(store, "profile_changed",
		["stats", "matches_played", 4])
	store.free()


func test_profile_store_emits_profile_loaded_after_load() -> void:
	# Готовим валидный файл, чтобы load прочитал реальные данные.
	var prep := ConfigFile.new()
	prep.set_value("meta", "version", 1)
	prep.set_value("stats", "matches_played", 9)
	prep.save(TEST_PATH)

	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)
	watch_signals(store)

	store.load_profile()

	assert_signal_emitted(store, "profile_loaded",
		"load_profile эмитит profile_loaded после успешной загрузки")
	store.free()


func test_profile_store_reset_clears_values_and_emits() -> void:
	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)
	store.set_value("stats", "matches_played", 12)
	watch_signals(store)

	store.reset()

	assert_eq(store.get_value("stats", "matches_played", 0), 0,
		"reset обнуляет данные до дефолтов")
	assert_signal_emitted(store, "profile_reset", "reset эмитит profile_reset")
	assert_eq(store.get_version(), 1, "После reset версия = CURRENT_VERSION")

	# Reset должен персиститься: новая инстанция тоже видит дефолты.
	store.free()
	var reread: Node = ProfileStoreScript.new()
	reread.settings_path = TEST_PATH
	add_child(reread)
	assert_eq(reread.get_value("stats", "matches_played", 0), 0,
		"reset сохраняется на диск, не только в памяти")
	reread.free()


func test_profile_store_is_registered_as_autoload() -> void:
	var autoload := get_node_or_null("/root/ProfileStore")
	assert_not_null(autoload, "ProfileStore должен быть зарегистрирован как autoload")
	assert_eq(autoload.get_version(), 1,
		"Autoload стартует с CURRENT_VERSION даже при отсутствии user://profile.cfg")


func _remove_temp(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
