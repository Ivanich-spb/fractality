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


func _remove_temp(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
