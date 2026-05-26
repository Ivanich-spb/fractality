class_name ProfileStoreNode
extends Node

## Локальный versioned-профиль игрока. Хранится в user://profile.cfg.
## Phase 0 — только фундамент: get/set/save/load + дефолты.
## Конкретные ключи (stats/streaks/unlocks) добавляются в Phase 1+.

const CURRENT_VERSION := 1
const META_SECTION := "meta"
const VERSION_KEY := "version"

var settings_path: String = "user://profile.cfg"

var _data: Dictionary = {}


func _ready() -> void:
	load_profile()


func load_profile() -> void:
	_data.clear()
	var config := ConfigFile.new()
	var result := config.load(settings_path)
	if result != OK:
		return
	for section: String in config.get_sections():
		var section_data: Dictionary = {}
		for key: String in config.get_section_keys(section):
			section_data[key] = config.get_value(section, key)
		_data[section] = section_data


func save() -> void:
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
