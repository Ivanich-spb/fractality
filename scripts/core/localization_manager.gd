class_name LocalizationManagerNode
extends Node

## Минимальный runtime-слой локализации.
## Загружает CSV, регистрирует Translation resources и хранит выбранный язык.

signal locale_changed(locale: String)

const DEFAULT_LOCALE := "en"
const SUPPORTED_LOCALES := ["en", "ru"]
const TRANSLATION_CSV_PATH := "res://assets/i18n/ui.csv"
const IMPORTED_TRANSLATION_PATH := "res://assets/i18n/ui.%s.translation"

var settings_path: String = "user://settings.cfg"
var translation_csv_path: String = TRANSLATION_CSV_PATH
var _locale: String = DEFAULT_LOCALE
var _translations_loaded: bool = false


func _ready() -> void:
	initialize()


func initialize() -> void:
	_load_translations()
	var saved_locale := DEFAULT_LOCALE if _should_force_default_locale() else _load_saved_locale()
	if not is_supported_locale(saved_locale):
		saved_locale = DEFAULT_LOCALE
	_apply_locale(saved_locale, false)


func set_locale(locale: String) -> bool:
	if not is_supported_locale(locale):
		return false
	if locale == _locale:
		_save_locale(locale)
		return true

	_apply_locale(locale, true)
	_save_locale(locale)
	return true


func get_locale() -> String:
	return _locale


func is_supported_locale(locale: String) -> bool:
	return SUPPORTED_LOCALES.has(locale)


func get_supported_locales() -> Array:
	return SUPPORTED_LOCALES.duplicate()


func _apply_locale(locale: String, emit_change: bool) -> void:
	_locale = locale
	TranslationServer.set_locale(locale)
	if emit_change:
		locale_changed.emit(locale)


func _save_locale(locale: String) -> void:
	var config := ConfigFile.new()
	config.set_value("ui", "locale", locale)
	config.save(settings_path)


func _load_saved_locale() -> String:
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return DEFAULT_LOCALE
	return str(config.get_value("ui", "locale", DEFAULT_LOCALE))


func _should_force_default_locale() -> bool:
	return settings_path == "user://settings.cfg" and OS.is_debug_build()


func _load_translations() -> void:
	if _translations_loaded:
		return

	var file := FileAccess.open(translation_csv_path, FileAccess.READ)
	if file == null:
		if _load_imported_translations():
			_translations_loaded = true
			return
		push_warning("Localization CSV not found: %s" % translation_csv_path)
		return

	var header := file.get_csv_line()
	var locale_columns: Dictionary = {}
	for i: int in range(1, header.size()):
		var locale := header[i].strip_edges()
		if is_supported_locale(locale):
			locale_columns[locale] = i

	var translations: Dictionary = {}
	for locale: String in SUPPORTED_LOCALES:
		var translation := Translation.new()
		translation.locale = locale
		translations[locale] = translation

	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.is_empty() or row[0].strip_edges().is_empty():
			continue

		var key := row[0].strip_edges()
		for locale: String in locale_columns.keys():
			var column_idx: int = locale_columns[locale]
			if column_idx < row.size():
				translations[locale].add_message(key, row[column_idx])

	for locale: String in SUPPORTED_LOCALES:
		TranslationServer.add_translation(translations[locale])

	_translations_loaded = true


func _load_imported_translations() -> bool:
	var loaded_any := false
	for locale: String in SUPPORTED_LOCALES:
		var path := IMPORTED_TRANSLATION_PATH % locale
		if not ResourceLoader.exists(path):
			continue

		var translation := load(path)
		if translation is Translation:
			TranslationServer.add_translation(translation)
			loaded_any = true

	return loaded_any
