class_name ProfileStoreNode
extends Node

## Локальный versioned-профиль игрока. Хранится в user://profile.cfg.
## Phase 0 — только фундамент: get/set/save/load + дефолты.
## Конкретные ключи (stats/streaks/unlocks) добавляются в Phase 1+.

signal profile_changed(section: String, key: String, value: Variant)
signal profile_loaded
signal profile_reset

const CURRENT_VERSION := 1
const META_SECTION := "meta"
const VERSION_KEY := "version"

var settings_path: String = "user://profile.cfg"
var last_migrated_from: int = -1
var last_corrupt_backup_path: String = ""

var _data: Dictionary = {}
var _version: int = CURRENT_VERSION


func _ready() -> void:
	load_profile()


func load_profile() -> void:
	_data.clear()
	_version = CURRENT_VERSION
	last_migrated_from = -1
	last_corrupt_backup_path = ""

	if not FileAccess.file_exists(settings_path):
		profile_loaded.emit()
		return

	var config := ConfigFile.new()
	var result := config.load(settings_path)
	if result != OK:
		_backup_corrupt_file()
		profile_loaded.emit()
		return

	for section: String in config.get_sections():
		var section_data: Dictionary = {}
		for key: String in config.get_section_keys(section):
			section_data[key] = config.get_value(section, key)
		_data[section] = section_data

	var meta: Dictionary = _data.get(META_SECTION, {})
	var stored_version := int(meta.get(VERSION_KEY, CURRENT_VERSION))
	_version = stored_version

	if stored_version < CURRENT_VERSION:
		_data = _migrate(_data, stored_version)
		last_migrated_from = stored_version
		_version = CURRENT_VERSION
		_set_meta_version(CURRENT_VERSION)
		save()

	profile_loaded.emit()


func save() -> void:
	_set_meta_version(_version)
	var config := ConfigFile.new()
	for section: String in _data.keys():
		var section_data: Dictionary = _data[section]
		for key: String in section_data.keys():
			config.set_value(section, key, section_data[key])
	config.save(settings_path)


func get_value(section: String, key: String, default_value: Variant = null) -> Variant:
	if not _data.has(section):
		return default_value
	var section_data: Dictionary = _data[section]
	return section_data.get(key, default_value)


func set_value(section: String, key: String, value: Variant) -> void:
	if not _data.has(section):
		_data[section] = {}
	var section_data: Dictionary = _data[section]
	section_data[key] = value
	save()
	profile_changed.emit(section, key, value)


func reset() -> void:
	_data.clear()
	_version = CURRENT_VERSION
	last_migrated_from = -1
	last_corrupt_backup_path = ""
	save()
	profile_reset.emit()


func get_version() -> int:
	return _version


func _set_meta_version(version: int) -> void:
	if not _data.has(META_SECTION):
		_data[META_SECTION] = {}
	var meta: Dictionary = _data[META_SECTION]
	meta[VERSION_KEY] = version


func _migrate(data: Dictionary, from_version: int) -> Dictionary:
	# Phase 0: миграций пока нет — заглушка. При появлении новой схемы
	# здесь будет switch по from_version → последовательные шаги.
	return data


func _backup_corrupt_file() -> void:
	var backup_path := settings_path + ".corrupt.bak"
	# Если предыдущий битый бекап уже лежит — перетираем; нам нужен только последний снимок.
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	var err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(settings_path),
		ProjectSettings.globalize_path(backup_path)
	)
	if err == OK:
		last_corrupt_backup_path = backup_path
	else:
		push_warning("ProfileStore: failed to back up corrupt cfg (%s)" % err)
