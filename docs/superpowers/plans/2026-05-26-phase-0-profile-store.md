# Phase 0 — ProfileStore Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Положить фундамент локального персистенса — versioned `ProfileStore` autoload в `user://profile.cfg` с безопасными дефолтами, устойчивостью к битому/отсутствующему файлу, миграцией-заглушкой и сигналами. Без бизнес-логики stats/streaks/unlocks (она появится в Phase 1+).

**Architecture:** Один файл `scripts/core/profile_store.gd` (autoload), повторяющий проверенный паттерн `AudioManager`/`LocalizationManager`: in-memory `_data: Dictionary`, write-through `save()` через `ConfigFile`, injectable `settings_path` для изоляции тестов, версия схемы в `[meta] version`, миграция через перегружаемую функцию `_migrate(data, from_version)`. Битый cfg переименовывается в `.corrupt.bak` и заменяется дефолтами — Web IndexedDB могут очистить, поэтому потеря данных не должна крашить игру.

**Tech Stack:** Godot 4.6 / GDScript / `ConfigFile` / `FileAccess` / `DirAccess` / GUT 9.

**Self-review:** Дизайн-спека покрыта (`docs/superpowers/specs/2026-05-23-retention-design.md` Phase 0 + раздел «Архитектурный фундамент» абзац про ProfileStore). API минимален и согласован между задачами (имена `settings_path`, `load_profile`, `save`, `get_value`, `set_value`, `reset`, сигналы `profile_changed`/`profile_loaded`/`profile_reset`). Все шаги содержат конкретный код, пути и команды.

---

## Files

- **Create:** `scripts/core/profile_store.gd` — новый autoload-класс.
- **Create:** `test/core/test_profile_store.gd` — GUT-тесты ядра.
- **Modify:** `project.godot` — регистрация autoload-а в секции `[autoload]`.

Никаких других файлов трогать не нужно: Phase 0 — только фундамент.

---

### Task 1: Round-trip save/load с дефолтами

**Files:**
- Create: `scripts/core/profile_store.gd`
- Create: `test/core/test_profile_store.gd`

- [ ] **Step 1: Написать failing-тест на дефолты и round-trip**

Создать `test/core/test_profile_store.gd`:

```gdscript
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
```

- [ ] **Step 2: Запустить тест и убедиться, что он падает**

Запустить:

```sh
./Godot.app/Contents/MacOS/Godot --headless --import
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: ошибка «Cannot load script `res://scripts/core/profile_store.gd`» / file does not exist.

- [ ] **Step 3: Написать минимальный `ProfileStore`**

Создать `scripts/core/profile_store.gd`:

```gdscript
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
```

- [ ] **Step 4: Запустить тест и убедиться, что прошёл**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 2/2 passed, 0 failures, 0 orphans.

- [ ] **Step 5: Коммит**

```sh
git add scripts/core/profile_store.gd test/core/test_profile_store.gd
git commit -m "feat(core): add ProfileStore skeleton with round-trip persistence"
```

---

### Task 2: Schema-version + миграция-заглушка

**Files:**
- Modify: `scripts/core/profile_store.gd`
- Modify: `test/core/test_profile_store.gd`

- [ ] **Step 1: Добавить failing-тесты на версию и миграцию**

Добавить в `test/core/test_profile_store.gd` после существующих тестов:

```gdscript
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
```

- [ ] **Step 2: Запустить тесты, убедиться что новые падают**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 4 новых теста падают (нет `get_version`, нет `last_migrated_from`, версия не пишется).

- [ ] **Step 3: Реализовать версию и стаб миграции**

Изменить `scripts/core/profile_store.gd`:

- Добавить поле `last_migrated_from` рядом с `settings_path`:

```gdscript
var settings_path: String = "user://profile.cfg"
var last_migrated_from: int = -1

var _data: Dictionary = {}
var _version: int = CURRENT_VERSION
```

- Заменить `load_profile()` на версию с обработкой `[meta] version`:

```gdscript
func load_profile() -> void:
	_data.clear()
	_version = CURRENT_VERSION
	last_migrated_from = -1

	var config := ConfigFile.new()
	var result := config.load(settings_path)
	if result != OK:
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
```

- Заменить `save()` так, чтобы он всегда писал текущую `meta.version` (кроме случая «файл из будущего» — там `_version` уже > current и мы его не трогаем):

```gdscript
func save() -> void:
	_set_meta_version(_version)
	var config := ConfigFile.new()
	for section: String in _data.keys():
		var section_data: Dictionary = _data[section]
		for key: String in section_data.keys():
			config.set_value(section, key, section_data[key])
	config.save(settings_path)
```

- Добавить хелперы и публичный `get_version()`:

```gdscript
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
```

Важно: при первом `set_value` на пустом файле `_version` уже = `CURRENT_VERSION` (инициализация поля), поэтому save запишет `meta.version = 1` без дополнительных условий.

- [ ] **Step 4: Запустить тесты, убедиться что все 6 проходят**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 6/6 passed.

- [ ] **Step 5: Коммит**

```sh
git add scripts/core/profile_store.gd test/core/test_profile_store.gd
git commit -m "feat(core): add schema versioning and migration stub to ProfileStore"
```

---

### Task 3: Устойчивость к битому файлу и отсутствующему файлу

**Files:**
- Modify: `scripts/core/profile_store.gd`
- Modify: `test/core/test_profile_store.gd`

- [ ] **Step 1: Добавить failing-тест на битый cfg**

Добавить в `test/core/test_profile_store.gd`:

```gdscript
func test_profile_store_recovers_from_corrupt_file() -> void:
	# Записываем заведомо невалидный для ConfigFile контент.
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("this is not a valid cfg!!!\n[unterminated\n")
	f.close()

	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)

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
```

- [ ] **Step 2: Запустить и убедиться, что новые тесты падают**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 2 новых теста падают (нет поля `last_corrupt_backup_path`, нет логики бекапа).

- [ ] **Step 3: Добавить recovery-логику в `load_profile`**

Изменить `scripts/core/profile_store.gd`:

- Добавить поле к остальным debug-аксессорам:

```gdscript
var last_migrated_from: int = -1
var last_corrupt_backup_path: String = ""
```

- Полностью заменить `load_profile()`:

```gdscript
func load_profile() -> void:
	_data.clear()
	_version = CURRENT_VERSION
	last_migrated_from = -1
	last_corrupt_backup_path = ""

	if not FileAccess.file_exists(settings_path):
		return

	var config := ConfigFile.new()
	var result := config.load(settings_path)
	if result != OK:
		_backup_corrupt_file()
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
```

- Добавить приватный хелпер бекапа в конец файла:

```gdscript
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
```

- [ ] **Step 4: Запустить тесты, убедиться, что все 8 проходят**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 8/8 passed.

- [ ] **Step 5: Коммит**

```sh
git add scripts/core/profile_store.gd test/core/test_profile_store.gd
git commit -m "feat(core): recover ProfileStore from corrupt file with .corrupt.bak"
```

---

### Task 4: Сигналы и `reset()`

**Files:**
- Modify: `scripts/core/profile_store.gd`
- Modify: `test/core/test_profile_store.gd`

- [ ] **Step 1: Добавить failing-тесты на сигналы и reset**

Добавить в `test/core/test_profile_store.gd`:

```gdscript
func test_profile_store_emits_profile_changed_on_set() -> void:
	var store: Node = ProfileStoreScript.new()
	store.settings_path = TEST_PATH
	add_child(store)
	watch_signals(store)

	store.set_value("stats", "matches_played", 4)

	assert_signal_emitted(store, "profile_changed",
		"set_value эмитит profile_changed")
	assert_signal_emitted_with_parameters(store, "profile_changed",
		["stats", "matches_played", 4],
		"Сигнал отдаёт section/key/value")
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
```

- [ ] **Step 2: Запустить и убедиться, что новые тесты падают**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 3 новых теста падают (нет сигналов, нет `reset`).

- [ ] **Step 3: Добавить сигналы и `reset()`**

Изменить `scripts/core/profile_store.gd`:

- В начало файла, под `extends Node`, добавить блок сигналов:

```gdscript
signal profile_changed(section: String, key: String, value: Variant)
signal profile_loaded
signal profile_reset
```

- В `load_profile()` добавить эмит **в самом конце** (после возможного `save()` при миграции):

```gdscript
	profile_loaded.emit()
```

И не эмитить раньше при ранних `return` — `load_profile` должен сообщать «загрузка завершена» только когда состояние действительно установлено. Поэтому переписать ранние выходы так, чтобы они тоже эмитили в конце. Финальный вид метода:

```gdscript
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
```

- В `set_value()` добавить эмит после save:

```gdscript
func set_value(section: String, key: String, value: Variant) -> void:
	if not _data.has(section):
		_data[section] = {}
	var section_data: Dictionary = _data[section]
	section_data[key] = value
	save()
	profile_changed.emit(section, key, value)
```

- Добавить публичный `reset()` рядом с `get_version()`:

```gdscript
func reset() -> void:
	_data.clear()
	_version = CURRENT_VERSION
	last_migrated_from = -1
	last_corrupt_backup_path = ""
	save()
	profile_reset.emit()
```

- [ ] **Step 4: Запустить тесты, убедиться, что все 11 проходят**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 11/11 passed, 0 orphans.

- [ ] **Step 5: Коммит**

```sh
git add scripts/core/profile_store.gd test/core/test_profile_store.gd
git commit -m "feat(core): add ProfileStore signals and reset"
```

---

### Task 5: Регистрация autoload и smoke-проверка

**Files:**
- Modify: `project.godot:18-21`
- Modify: `test/core/test_profile_store.gd`

- [ ] **Step 1: Написать failing-тест на присутствие autoload**

Добавить в конец `test/core/test_profile_store.gd`:

```gdscript
func test_profile_store_is_registered_as_autoload() -> void:
	var autoload := get_node_or_null("/root/ProfileStore")
	assert_not_null(autoload, "ProfileStore должен быть зарегистрирован как autoload")
	assert_eq(autoload.get_version(), 1,
		"Autoload стартует с CURRENT_VERSION даже при отсутствии user://profile.cfg")
```

- [ ] **Step 2: Запустить тест, убедиться что он падает**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: новый тест падает с `/root/ProfileStore` is null.

- [ ] **Step 3: Зарегистрировать autoload в `project.godot`**

Открыть `project.godot`. В секции `[autoload]` (строки 18-22) добавить третью строку:

Старое:

```ini
[autoload]

AudioManager="*res://scripts/core/audio_manager.gd"
LocalizationManager="*res://scripts/core/localization_manager.gd"
```

Новое:

```ini
[autoload]

AudioManager="*res://scripts/core/audio_manager.gd"
LocalizationManager="*res://scripts/core/localization_manager.gd"
ProfileStore="*res://scripts/core/profile_store.gd"
```

Звёздочка `*` обязательна (как у соседних autoload'ов) — она включает singleton-режим, чтобы скрипт стал нодой `/root/ProfileStore`.

- [ ] **Step 4: Запустить тест — проверить, что autoload поднимается**

```sh
./Godot.app/Contents/MacOS/Godot --headless --import
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/core/test_profile_store.gd
```

Ожидаемо: 12/12 passed.

Важная оговорка про загрязнение реального `user://profile.cfg`: autoload `_ready()` стартует с дефолтным `settings_path = "user://profile.cfg"`. Поскольку Phase 0 ничего туда не пишет (set_value никем не вызывается), файл создан не будет. Все unit-тесты используют `ProfileStoreScript.new()` с temp-путём — реальный профиль не трогается.

- [ ] **Step 5: Прогнать полный GUT-suite, проверить отсутствие регрессий**

```sh
./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json
```

Ожидаемо: все тесты зелёные, 0 failures, 0 orphans, число выросло на 12 относительно baseline. Если падает что-то не связанное с ProfileStore — может быть уже известный флак (`test_game_screen_frozen_board_rejects_while_pending_and_flashes`); прогнать ещё раз, чтобы убедиться.

- [ ] **Step 6: Коммит**

```sh
git add project.godot test/core/test_profile_store.gd
git commit -m "feat(core): register ProfileStore as autoload"
```

---

## Финальная верификация (после всех 5 задач)

- [ ] `./Godot.app/Contents/MacOS/Godot --headless --import` — без ошибок.
- [ ] `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json` — все тесты зелёные, новых orphans нет.
- [ ] `git log --oneline -5` показывает 5 атомарных коммитов по этой фазе.
- [ ] `git status` чистый (никаких неучтённых `*.cfg` или `.corrupt.bak` не должно быть — тесты сами чистят за собой в `after_each`).

## Вне объёма Phase 0

- Конкретные ключи статов/стриков/анлоков (Phase 1+).
- Бизнес-сигналы вроде `streak_extended` / `achievement_unlocked` (Phase 1/3).
- Hooks в `GameScreen` / `FractalityFlow` / `MainMenu` — никаких изменений в игровом коде.
- Реальная миграция между схемами — добавляется только когда появится Phase v2.
- Сжатие, шифрование, чексумма cfg — YAGNI для оффлайн-игры.
- UI-экран сброса/просмотра профиля — задача отдельной фазы (часть Settings/Stats).
