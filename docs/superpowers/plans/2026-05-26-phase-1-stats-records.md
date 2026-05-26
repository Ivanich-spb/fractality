# Phase 1 — Stats & Records Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Записывать локальные статы партий (matches/wins/losses/draws, win-streak, Fractality count, разбивка по персонажам), показать `StatsPanel` из главного меню и tick-up на экране результата. Всё через `ProfileStore` из Phase 0, без изменения core (`BoardLogic`/`GameState`).

**Architecture:**
- `StatsRecorder` — чистый `RefCounted`-логгер: принимает `profile_store` через свойство, методы `record_match_won` / `record_match_draw` / `record_fractality_success`. Тестируется изолированно.
- Хуки в `GameScreen._on_game_won` / `_on_game_draw` / `_on_fractality_finished` — единственное место, где UI обращается к ProfileStore (через recorder).
- `StatsPanel` — самостоятельный `Control`, читает `ProfileStore` и рисует i18n-метки; вызывается из `MainMenu` новой кнопкой Stats; кнопка закрытия возвращает в меню.
- `ResultOverlay` показывает один tick-up: "Wins: N" с коротким tween от старого значения к новому (только PVE — для PVP «вы» не определён).

**Семантика статов (PVE-центрированная):**
- В PVE человек = `PLAYER1` (см. CLAUDE.md). PVE-победа `PLAYER1` → wins++, current_streak++, best_streak = max. PVE-победа `PLAYER2` → losses++, current_streak = 0. PVE draw → draws++, current_streak = 0.
- PVP: только matches_played++ (без wins/losses/streak — нет «вас»). Per-character counters инкрементятся в обоих режимах.
- Per-character: ключи `{internal_id}_matches` и `{internal_id}_wins` в секции `stats_by_character`. Оба игрока получают `_matches++` на каждом завершении; победивший character получает `_wins++`. На draw — только `_matches++`.
- Fractality count — отдельный счётчик `fractality_count` (только при `success == true`), увеличивается в любом режиме.

**Tech Stack:** Godot 4.6 / GDScript / GUT 9 / `ProfileStore` autoload из Phase 0 / `assets/i18n/ui.csv` (en+ru).

**Self-review:**
- Спека Phase 1 (design doc 2026-05-23-retention-design.md): counters ✓, streaks ✓, fractality ✓, разбивка по персонажам ✓, Stats panel через i18n ✓, tick-up на result ✓, хуки в `_on_game_won`/`_on_game_draw`/fractality completion ✓, UI-only ядро не трогаем ✓.
- Никаких placeholders: каждый шаг содержит код/команду/ожидаемый выход.
- Имена согласованы: `record_match_won`, `record_match_draw`, `record_fractality_success`, `profile_store`, `StatsPanel`, `STATS_*` ключи — везде одинаково.

---

## Files

- **Create:** `scripts/ui/stats_recorder.gd` — чистая логика записи статов.
- **Create:** `scripts/ui/stats_panel.gd` — `Control`-панель отображения статов.
- **Create:** `test/ui/test_stats_recorder.gd` — unit-тесты recorder'а.
- **Create:** `test/ui/test_stats_panel.gd` — i18n+display-тесты панели.
- **Modify:** `scripts/ui/game_screen.gd` — инстанцирование recorder'а, вызовы в `_on_game_won` / `_on_game_draw` / `_on_fractality_finished`.
- **Modify:** `scripts/ui/main_menu.gd` — кнопка Stats и показ панели.
- **Modify:** `scripts/ui/result_overlay.gd` — небольшой блок «Wins: N» с tick-up (PVE only).
- **Modify:** `assets/i18n/ui.csv` — ключи `STATS_*` (en+ru).
- **Modify:** `test/ui/test_playable_board_ui.gd` — добавить persistence guard для `ProfileStore.settings_path` (как уже сделано для AudioManager), плюс integration-тест Recorder↔GameScreen.

Между задачами все коммиты атомарные. Каждая задача проходит RED → GREEN → COMMIT.

---

### Task 1: `StatsRecorder` — чистая логика записи статов

**Files:**
- Create: `scripts/ui/stats_recorder.gd`
- Create: `test/ui/test_stats_recorder.gd`

- [ ] **Step 1: Написать failing-тесты**

Создать `test/ui/test_stats_recorder.gd`:

```gdscript
extends GutTest

var StatsRecorderScript = load("res://scripts/ui/stats_recorder.gd")
var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")

const TEST_PATH := "user://test_stats_recorder.cfg"
const MODE_PVE := 1  # GameState.Mode.PVE
const MODE_PVP := 0  # GameState.Mode.PVP
const PLAYER1 := 1
const PLAYER2 := 2

var _store: Node


func before_each() -> void:
	_remove_temp()
	_store = ProfileStoreScript.new()
	_store.settings_path = TEST_PATH
	add_child(_store)


func after_each() -> void:
	if _store != null and is_instance_valid(_store):
		_store.free()
	_remove_temp()


func test_recorder_increments_pve_win_counters() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_won(MODE_PVE, PLAYER1, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "matches_played", 0), 1)
	assert_eq(_store.get_value("stats", "wins", 0), 1)
	assert_eq(_store.get_value("stats", "losses", 0), 0)
	assert_eq(_store.get_value("stats", "current_streak", 0), 1)
	assert_eq(_store.get_value("stats", "best_streak", 0), 1)


func test_recorder_increments_pve_loss_resets_streak() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store
	_store.set_value("stats", "current_streak", 3)
	_store.set_value("stats", "best_streak", 3)

	rec.record_match_won(MODE_PVE, PLAYER2, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "losses", 0), 1)
	assert_eq(_store.get_value("stats", "current_streak", -1), 0,
		"PVE-проигрыш обнуляет current_streak")
	assert_eq(_store.get_value("stats", "best_streak", 0), 3,
		"best_streak не уменьшается при loss")


func test_recorder_pve_draw_resets_streak_and_counts_draw() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store
	_store.set_value("stats", "current_streak", 2)

	rec.record_match_draw(MODE_PVE, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "draws", 0), 1)
	assert_eq(_store.get_value("stats", "matches_played", 0), 1)
	assert_eq(_store.get_value("stats", "current_streak", -1), 0,
		"PVE-ничья обнуляет current_streak")


func test_recorder_pvp_does_not_change_wins_or_streak() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_won(MODE_PVP, PLAYER1, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats", "matches_played", 0), 1,
		"PVP всё равно считает matches_played")
	assert_eq(_store.get_value("stats", "wins", 0), 0,
		"PVP не пишет wins (нет понятия 'вы')")
	assert_eq(_store.get_value("stats", "current_streak", -1), 0,
		"PVP не трогает streak")


func test_recorder_per_character_counters_both_modes() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_won(MODE_PVE, PLAYER1, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats_by_character", "scorpion_matches", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_matches", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "scorpion_wins", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_wins", 0), 0)

	# PVP: оба character получают matches++, выигравший — wins++.
	rec.record_match_won(MODE_PVP, PLAYER2, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats_by_character", "scorpion_matches", 0), 2)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_matches", 0), 2)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_wins", 0), 1)


func test_recorder_draw_increments_per_character_matches_only() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_match_draw(MODE_PVE, ScorpionCharacter, SubZeroCharacter)

	assert_eq(_store.get_value("stats_by_character", "scorpion_matches", 0), 1)
	assert_eq(_store.get_value("stats_by_character", "scorpion_wins", -1), 0)
	assert_eq(_store.get_value("stats_by_character", "sub_zero_wins", -1), 0)


func test_recorder_fractality_success_increments_counter() -> void:
	var rec = StatsRecorderScript.new()
	rec.profile_store = _store

	rec.record_fractality_success(MODE_PVE)

	assert_eq(_store.get_value("stats", "fractality_count", 0), 1,
		"Успешная Fractality инкрементит fractality_count")
	assert_eq(_store.get_value("stats", "matches_played", -1), 0,
		"fractality_success не должна трогать matches_played")


func test_recorder_no_op_when_profile_store_null() -> void:
	# Robustness: если autoload не доступен (например в edge-сценарии), recorder молча проходит.
	var rec = StatsRecorderScript.new()
	rec.profile_store = null

	rec.record_match_won(MODE_PVE, PLAYER1, ScorpionCharacter, SubZeroCharacter)
	rec.record_match_draw(MODE_PVE, ScorpionCharacter, SubZeroCharacter)
	rec.record_fractality_success(MODE_PVE)

	# Не должно быть крашей; тест проходит уже фактом, что мы здесь.
	pass_test("Recorder без profile_store не падает")


func _remove_temp() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	if FileAccess.file_exists(TEST_PATH + ".corrupt.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH + ".corrupt.bak"))
```

- [ ] **Step 2: Запустить тесты, убедиться что падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_stats_recorder.gd --path .
```

Ожидаемо: все падают (нет `StatsRecorderScript`).

- [ ] **Step 3: Реализовать `StatsRecorder`**

Создать `scripts/ui/stats_recorder.gd`:

```gdscript
class_name StatsRecorder
extends RefCounted

## Чистый логгер статов. Не Node — живёт как поле в GameScreen,
## безопасен без сцены. profile_store инжектится извне; при null — no-op.

const MODE_PVP := 0  # GameState.Mode.PVP
const MODE_PVE := 1  # GameState.Mode.PVE
const PLAYER1 := 1  # BoardLogic.PLAYER1
const PLAYER2 := 2  # BoardLogic.PLAYER2

const STATS_SECTION := "stats"
const PER_CHAR_SECTION := "stats_by_character"

var profile_store: Node  # ProfileStoreNode; nullable.


func record_match_won(mode: int, winner_player: int, p1_character, p2_character) -> void:
	if profile_store == null:
		return
	_increment(STATS_SECTION, "matches_played", 1)
	_record_per_character_match(p1_character, p2_character, winner_player)

	if mode != MODE_PVE:
		return

	if winner_player == PLAYER1:
		_increment(STATS_SECTION, "wins", 1)
		var new_streak: int = int(profile_store.get_value(STATS_SECTION, "current_streak", 0)) + 1
		profile_store.set_value(STATS_SECTION, "current_streak", new_streak)
		var best: int = int(profile_store.get_value(STATS_SECTION, "best_streak", 0))
		if new_streak > best:
			profile_store.set_value(STATS_SECTION, "best_streak", new_streak)
	else:
		_increment(STATS_SECTION, "losses", 1)
		profile_store.set_value(STATS_SECTION, "current_streak", 0)


func record_match_draw(mode: int, p1_character, p2_character) -> void:
	if profile_store == null:
		return
	_increment(STATS_SECTION, "matches_played", 1)
	_record_per_character_match(p1_character, p2_character, 0)
	if mode == MODE_PVE:
		_increment(STATS_SECTION, "draws", 1)
		profile_store.set_value(STATS_SECTION, "current_streak", 0)


func record_fractality_success(_mode: int) -> void:
	if profile_store == null:
		return
	_increment(STATS_SECTION, "fractality_count", 1)


func _record_per_character_match(p1_character, p2_character, winner_player: int) -> void:
	var p1_id := _character_id(p1_character)
	var p2_id := _character_id(p2_character)
	if not p1_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_matches" % p1_id, 1)
	if not p2_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_matches" % p2_id, 1)
	if winner_player == PLAYER1 and not p1_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_wins" % p1_id, 1)
	elif winner_player == PLAYER2 and not p2_id.is_empty():
		_increment(PER_CHAR_SECTION, "%s_wins" % p2_id, 1)


func _increment(section: String, key: String, delta: int) -> void:
	var current: int = int(profile_store.get_value(section, key, 0))
	profile_store.set_value(section, key, current + delta)


func _character_id(character) -> String:
	if character == null:
		return ""
	if "internal_id" in character:
		return str(character.internal_id)
	return ""
```

- [ ] **Step 4: Запустить тесты, убедиться что зелёные**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_stats_recorder.gd --path .
```

Ожидаемо: 8/8 passed по recorder; полный suite — тоже зелёный (увеличился на 8).

- [ ] **Step 5: Коммит**

```sh
git add scripts/ui/stats_recorder.gd scripts/ui/stats_recorder.gd.uid test/ui/test_stats_recorder.gd test/ui/test_stats_recorder.gd.uid
git commit -m "feat(ui): add StatsRecorder for local match stats persistence"
```

(`.uid` файлы должны появиться после `--import`; если нет — `git add` лишних не пишет.)

---

### Task 2: Подключить `StatsRecorder` в `GameScreen`

**Files:**
- Modify: `scripts/ui/game_screen.gd`
- Modify: `test/ui/test_playable_board_ui.gd`

- [ ] **Step 1: Добавить persistence-guard для ProfileStore в test harness**

Открыть `test/ui/test_playable_board_ui.gd`. Рядом с `TEST_AUDIO_SETTINGS_PATH` добавить:

```gdscript
const TEST_PROFILE_SETTINGS_PATH := "user://test_playable_ui_profile.cfg"

var _profile_settings_path_backup := "user://profile.cfg"
```

В `before_each` (после блока, где переадресуется `audio.settings_path`), добавить аналогичный блок для ProfileStore:

```gdscript
var profile := get_node_or_null("/root/ProfileStore")
if profile != null and "settings_path" in profile:
	_profile_settings_path_backup = profile.settings_path
	profile.settings_path = TEST_PROFILE_SETTINGS_PATH
	if FileAccess.file_exists(TEST_PROFILE_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE_SETTINGS_PATH))
	if profile.has_method("reset"):
		profile.reset()
```

В `after_each` (аналогично разделу аудио), восстановить путь и удалить временный файл:

```gdscript
var profile := get_node_or_null("/root/ProfileStore")
if profile != null and "settings_path" in profile:
	if profile.has_method("reset"):
		profile.reset()
	profile.settings_path = _profile_settings_path_backup
if FileAccess.file_exists(TEST_PROFILE_SETTINGS_PATH):
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE_SETTINGS_PATH))
```

- [ ] **Step 2: Добавить failing integration-тесты**

В `test/ui/test_playable_board_ui.gd`, рядом с другими `test_game_screen_*` функциями, добавить:

```gdscript
func test_game_screen_records_pve_win_via_stats_recorder() -> void:
	var screen := _make_pve_screen()
	screen.win_beat_delay = 0.0
	await wait_process_frames(1)

	screen._on_game_won(BoardLogic.PLAYER1)
	await wait_process_frames(1)

	var profile := get_node_or_null("/root/ProfileStore")
	assert_not_null(profile, "ProfileStore autoload должен быть доступен")
	assert_eq(profile.get_value("stats", "matches_played", 0), 1)
	assert_eq(profile.get_value("stats", "wins", 0), 1)
	assert_eq(profile.get_value("stats", "current_streak", 0), 1)


func test_game_screen_records_pve_draw_via_stats_recorder() -> void:
	var screen := _make_pve_screen()
	await wait_process_frames(1)

	screen._on_game_draw()
	await wait_process_frames(1)

	var profile := get_node_or_null("/root/ProfileStore")
	assert_eq(profile.get_value("stats", "matches_played", 0), 1)
	assert_eq(profile.get_value("stats", "draws", 0), 1)


func test_game_screen_records_fractality_success() -> void:
	var screen := _make_pve_screen()
	screen.win_beat_delay = 0.0
	await wait_process_frames(1)

	screen._on_game_won(BoardLogic.PLAYER1)
	await wait_process_frames(1)
	screen._on_fractality_finished(true, "")
	await wait_process_frames(1)

	var profile := get_node_or_null("/root/ProfileStore")
	assert_eq(profile.get_value("stats", "fractality_count", 0), 1,
		"Успешный Fractality инкрементит fractality_count")
```

Хелпер `_make_pve_screen` уже есть в файле (используется в других тестах) — повторно не определять. Если по какой-то причине его нет, использовать существующий `_make_screen` с принудительным `initial_mode = GameStateScript.Mode.PVE`.

- [ ] **Step 3: Запустить тесты, убедиться что падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_playable_board_ui.gd --path .
```

Ожидаемо: 3 новых теста падают (`matches_played` = 0, recorder не подключён).

- [ ] **Step 4: Подключить recorder в `GameScreen`**

Открыть `scripts/ui/game_screen.gd`. Рядом с уже существующим `const FractalityFlowScript := preload("res://scripts/ui/fractality_flow.gd")` добавить:

```gdscript
const StatsRecorderScript := preload("res://scripts/ui/stats_recorder.gd")
```

В блок переменных-полей (рядом с `var fractality_flow`) добавить:

```gdscript
var _stats_recorder: RefCounted
```

В конце функции, где впервые конструируется матч (ищите место, где создаётся `fractality_flow = FractalityFlowScript.new()` — это `_setup_fractality_flow` или похожая), добавить после неё:

```gdscript
	if _stats_recorder == null:
		_stats_recorder = StatsRecorderScript.new()
		_stats_recorder.profile_store = get_node_or_null("/root/ProfileStore")
```

(Если такого места нет рядом — добавить в `start_new_game` сразу после `_cancel_fractality()`.)

В `_on_game_won` (строка ~572) **перед** `_play_win_beat(player)` добавить:

```gdscript
	if _stats_recorder != null:
		_stats_recorder.record_match_won(
			current_mode, player,
			game_state.get_character_for_player(BoardLogic.PLAYER1),
			game_state.get_character_for_player(BoardLogic.PLAYER2))
```

В `_on_game_draw` (строка ~622) **перед** `MatchEndControllerScript.handle_draw(self)` добавить:

```gdscript
	if _stats_recorder != null:
		_stats_recorder.record_match_draw(
			current_mode,
			game_state.get_character_for_player(BoardLogic.PLAYER1),
			game_state.get_character_for_player(BoardLogic.PLAYER2))
```

В `_on_fractality_finished(success, _reason_key)` (строка ~394) **перед** `if success:` добавить:

```gdscript
	if success and _stats_recorder != null:
		_stats_recorder.record_fractality_success(current_mode)
```

- [ ] **Step 5: Запустить full GUT — убедиться, что новые тесты зелёные и regression нет**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .
```

Ожидаемо: все тесты зелёные, +3 относительно baseline после Task 1. Известный flake `test_game_screen_frozen_board_rejects_while_pending_and_flashes` может всё ещё дёргаться — это не наша регрессия.

- [ ] **Step 6: Коммит**

```sh
git add scripts/ui/game_screen.gd test/ui/test_playable_board_ui.gd
git commit -m "feat(ui): wire StatsRecorder into GameScreen win/draw/fractality hooks"
```

---

### Task 3: `StatsPanel` UI компонент + i18n

**Files:**
- Create: `scripts/ui/stats_panel.gd`
- Create: `test/ui/test_stats_panel.gd`
- Modify: `assets/i18n/ui.csv`

- [ ] **Step 1: Добавить i18n-ключи**

Открыть `assets/i18n/ui.csv` и добавить в конец (не в середину; формат `key,en,ru`):

```csv
STATS_TITLE,Stats,Статистика
STATS_OPEN_BUTTON,Stats,Статистика
STATS_CLOSE,Close,Закрыть
STATS_MATCHES_PLAYED,Matches: {matches},Матчей: {matches}
STATS_WINS,Wins: {wins},Побед: {wins}
STATS_LOSSES,Losses: {losses},Поражений: {losses}
STATS_DRAWS,Draws: {draws},Ничьих: {draws}
STATS_CURRENT_STREAK,Current streak: {streak},Текущий стрик: {streak}
STATS_BEST_STREAK,Best streak: {best},Лучший стрик: {best}
STATS_FRACTALITIES,Fractalities: {count},Фракталити: {count}
STATS_BY_CHARACTER_HEADER,By character,По бойцам
STATS_CHARACTER_LINE,{name}: {matches} matches • {wins} wins,{name}: {matches} матчей • {wins} побед
STATS_RESULT_WINS_INLINE,Wins: {wins},Побед: {wins}
```

Импортировать заново чтобы Godot пересобрал translation resources:

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .
```

- [ ] **Step 2: Написать failing-тесты панели**

Создать `test/ui/test_stats_panel.gd`:

```gdscript
extends GutTest

var StatsPanelScript = load("res://scripts/ui/stats_panel.gd")
var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")

const TEST_PROFILE := "user://test_stats_panel_profile.cfg"

var _profile: Node
var _loc: Node


func before_each() -> void:
	_remove_temp()
	_profile = ProfileStoreScript.new()
	_profile.settings_path = TEST_PROFILE
	add_child(_profile)

	_loc = get_node_or_null("/root/LocalizationManager")
	if _loc == null:
		_loc = LocalizationManagerScript.new()
		add_child(_loc)
	_loc.set_locale("en")


func after_each() -> void:
	if _profile != null and is_instance_valid(_profile):
		_profile.free()
	TranslationServer.set_locale("en")
	_remove_temp()


func test_stats_panel_shows_localized_counters() -> void:
	_profile.set_value("stats", "matches_played", 5)
	_profile.set_value("stats", "wins", 3)
	_profile.set_value("stats", "losses", 2)
	_profile.set_value("stats", "draws", 0)
	_profile.set_value("stats", "current_streak", 1)
	_profile.set_value("stats", "best_streak", 4)
	_profile.set_value("stats", "fractality_count", 2)

	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	add_child(panel)
	panel.refresh()

	var text := panel.get_summary_text_for_test()
	assert_true(text.find("Matches: 5") != -1, "Matches line present")
	assert_true(text.find("Wins: 3") != -1, "Wins line present")
	assert_true(text.find("Losses: 2") != -1, "Losses line present")
	assert_true(text.find("Draws: 0") != -1, "Draws line present")
	assert_true(text.find("Current streak: 1") != -1, "Current streak line")
	assert_true(text.find("Best streak: 4") != -1, "Best streak line")
	assert_true(text.find("Fractalities: 2") != -1, "Fractalities line")

	panel.free()


func test_stats_panel_lists_per_character_breakdown() -> void:
	_profile.set_value("stats_by_character", "scorpion_matches", 3)
	_profile.set_value("stats_by_character", "scorpion_wins", 2)
	_profile.set_value("stats_by_character", "sub_zero_matches", 3)
	_profile.set_value("stats_by_character", "sub_zero_wins", 1)

	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	panel.character_resources = [ScorpionCharacter, SubZeroCharacter]
	add_child(panel)
	panel.refresh()

	var text := panel.get_summary_text_for_test()
	assert_true(text.find("By character") != -1, "Header present")
	# Использует display_name из CharacterData ("Scorched Paw" и "Sub-Furro").
	assert_true(text.find("Scorched Paw: 3 matches") != -1,
		"Per-character line for Scorched Paw")
	assert_true(text.find("2 wins") != -1, "Wins count rendered")
	panel.free()


func test_stats_panel_close_button_emits_signal() -> void:
	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	add_child(panel)
	watch_signals(panel)

	panel.request_close_for_test()

	assert_signal_emitted(panel, "close_requested")
	panel.free()


func test_stats_panel_relocalizes_on_locale_change() -> void:
	_profile.set_value("stats", "wins", 7)
	var panel = StatsPanelScript.new()
	panel.profile_store = _profile
	add_child(panel)
	panel.refresh()
	assert_true(panel.get_summary_text_for_test().find("Wins: 7") != -1,
		"EN: Wins line in English")

	_loc.set_locale("ru")
	panel.refresh()
	assert_true(panel.get_summary_text_for_test().find("Побед: 7") != -1,
		"RU: Wins line in Russian")
	panel.free()


func _remove_temp() -> void:
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
	if FileAccess.file_exists(TEST_PROFILE + ".corrupt.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE + ".corrupt.bak"))
```

- [ ] **Step 3: Запустить тесты, убедиться что падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_stats_panel.gd --path .
```

Ожидаемо: 4 теста падают (нет `StatsPanelScript`).

- [ ] **Step 4: Реализовать `StatsPanel`**

Создать `scripts/ui/stats_panel.gd`:

```gdscript
class_name StatsPanel
extends PanelContainer

## Простой оверлей со статами игрока. Читает ProfileStore (autoload или injected),
## рендерит i18n-метки. Полу-прозрачный фон, кнопка Close.

signal close_requested

const PLAYER1_CHARACTER := preload("res://resources/characters/scorpion.tres")
const PLAYER2_CHARACTER := preload("res://resources/characters/sub_zero.tres")
const RAITHUNDER_CHARACTER := preload("res://resources/characters/raiden.tres")
const SHAWMANCER_CHARACTER := preload("res://resources/characters/shang_tsung.tres")

var profile_store: Node  # nullable; если null — используется /root/ProfileStore.
var character_resources: Array = [
	PLAYER1_CHARACTER, PLAYER2_CHARACTER, RAITHUNDER_CHARACTER, SHAWMANCER_CHARACTER
]

var _summary_label: Label
var _close_button: Button
var _title_label: Label


func _ready() -> void:
	_ensure_layout()
	refresh()


func refresh() -> void:
	_ensure_layout()
	var store := _resolve_store()
	if store == null:
		_summary_label.text = ""
		return

	_title_label.text = tr("STATS_TITLE")
	_close_button.text = tr("STATS_CLOSE")

	var lines: Array[String] = []
	lines.append(_format("STATS_MATCHES_PLAYED",
		{"matches": int(store.get_value("stats", "matches_played", 0))}))
	lines.append(_format("STATS_WINS",
		{"wins": int(store.get_value("stats", "wins", 0))}))
	lines.append(_format("STATS_LOSSES",
		{"losses": int(store.get_value("stats", "losses", 0))}))
	lines.append(_format("STATS_DRAWS",
		{"draws": int(store.get_value("stats", "draws", 0))}))
	lines.append(_format("STATS_CURRENT_STREAK",
		{"streak": int(store.get_value("stats", "current_streak", 0))}))
	lines.append(_format("STATS_BEST_STREAK",
		{"best": int(store.get_value("stats", "best_streak", 0))}))
	lines.append(_format("STATS_FRACTALITIES",
		{"count": int(store.get_value("stats", "fractality_count", 0))}))

	lines.append("")
	lines.append(tr("STATS_BY_CHARACTER_HEADER"))
	for character in character_resources:
		if character == null:
			continue
		var id: String = str(character.internal_id)
		var matches: int = int(store.get_value("stats_by_character", "%s_matches" % id, 0))
		var wins: int = int(store.get_value("stats_by_character", "%s_wins" % id, 0))
		if matches == 0:
			continue
		lines.append(_format("STATS_CHARACTER_LINE", {
			"name": character.display_name,
			"matches": matches,
			"wins": wins,
		}))

	_summary_label.text = "\n".join(lines)


func get_summary_text_for_test() -> String:
	_ensure_layout()
	return "\n".join([_title_label.text, _summary_label.text])


func request_close_for_test() -> void:
	_ensure_layout()
	_close_button.pressed.emit()


func _resolve_store() -> Node:
	if profile_store != null:
		return profile_store
	return get_node_or_null("/root/ProfileStore")


func _format(key: String, values: Dictionary) -> String:
	var text := tr(key)
	for placeholder: String in values.keys():
		text = text.replace("{%s}" % placeholder, str(values[placeholder]))
	return text


func _ensure_layout() -> void:
	if _summary_label != null:
		return

	z_index = 1000
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = Color(0.02, 0.025, 0.035, 0.55)
	add_theme_stylebox_override("panel", overlay_style)

	var center := CenterContainer.new()
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 360)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#10131b")
	panel_style.border_color = Color("#f6c453")
	panel_style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_BEGIN
	stack.add_theme_constant_override("separation", 6)
	margin.add_child(stack)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	stack.add_child(_title_label)

	_summary_label = Label.new()
	_summary_label.add_theme_font_size_override("font_size", 12)
	_summary_label.add_theme_color_override("font_color", Color("#b9c0d0"))
	stack.add_child(_summary_label)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(actions)

	_close_button = Button.new()
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.custom_minimum_size = Vector2(96, 28)
	_close_button.pressed.connect(func() -> void: close_requested.emit())
	actions.add_child(_close_button)
```

- [ ] **Step 5: Запустить тесты, убедиться, что все 4 проходят**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_stats_panel.gd --path .
```

Ожидаемо: 4/4 passed.

- [ ] **Step 6: Коммит**

```sh
git add scripts/ui/stats_panel.gd scripts/ui/stats_panel.gd.uid test/ui/test_stats_panel.gd test/ui/test_stats_panel.gd.uid assets/i18n/ui.csv assets/i18n/ui.en.translation assets/i18n/ui.ru.translation
git commit -m "feat(ui): add StatsPanel with i18n stats summary"
```

(Translation файлы пересобраны импортом — их `.import` уже коммитятся; добавлять только если автоматически появились в `git status`.)

---

### Task 4: Кнопка Stats в `MainMenu`

**Files:**
- Modify: `scripts/ui/main_menu.gd`
- Modify: `test/ui/test_playable_board_ui.gd`

- [ ] **Step 1: Добавить failing-тест**

В `test/ui/test_playable_board_ui.gd` рядом с другими `test_main_menu_*`:

```gdscript
func test_main_menu_stats_button_opens_panel() -> void:
	var menu := _make_main_menu()
	await wait_process_frames(1)

	assert_false(menu.is_stats_panel_open_for_test(),
		"По умолчанию панель Stats скрыта")

	menu.request_open_stats_for_test()
	await wait_process_frames(1)
	assert_true(menu.is_stats_panel_open_for_test(),
		"После клика по Stats — панель открыта")

	menu.request_close_stats_for_test()
	await wait_process_frames(1)
	assert_false(menu.is_stats_panel_open_for_test(),
		"После Close — снова скрыта")
```

(`_make_main_menu` уже определён в файле для других menu-тестов.)

- [ ] **Step 2: Запустить, убедиться что падает**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_playable_board_ui.gd --path .
```

Ожидаемо: новый тест падает (`is_stats_panel_open_for_test` нет).

- [ ] **Step 3: Добавить Stats-кнопку в `MainMenu`**

Открыть `scripts/ui/main_menu.gd`. Добавить preload рядом с другими в верхней части файла:

```gdscript
const StatsPanelScript := preload("res://scripts/ui/stats_panel.gd")
```

Рядом с `var _music_button: Button` добавить:

```gdscript
var _stats_button: Button
var _stats_panel: PanelContainer
```

В `_ensure_layout`, сразу **после** строки `music_center.add_child(_music_button)` (где собирается панель с music-кнопкой), добавить кнопку Stats в ту же колонку:

```gdscript
	var stats_center := CenterContainer.new()
	_menu_layer.add_child(stats_center)
	_stats_button = _make_button()
	_stats_button.custom_minimum_size = Vector2(180, 32)
	_stats_button.pressed.connect(_on_stats_pressed)
	stats_center.add_child(_stats_button)
```

В `_refresh_texts` (после строки, где задаётся `_music_button.text = ...`) добавить:

```gdscript
	if _stats_button != null:
		_stats_button.text = tr("STATS_OPEN_BUTTON")
```

В конец файла добавить методы:

```gdscript
func _on_stats_pressed() -> void:
	_open_stats_panel()


func _open_stats_panel() -> void:
	if _stats_panel != null and is_instance_valid(_stats_panel):
		return
	_stats_panel = StatsPanelScript.new()
	add_child(_stats_panel)
	_stats_panel.close_requested.connect(_close_stats_panel)
	_stats_panel.refresh()


func _close_stats_panel() -> void:
	if _stats_panel == null or not is_instance_valid(_stats_panel):
		return
	_stats_panel.queue_free()
	_stats_panel = null


func is_stats_panel_open_for_test() -> bool:
	return _stats_panel != null and is_instance_valid(_stats_panel)


func request_open_stats_for_test() -> void:
	_ensure_layout()
	_on_stats_pressed()


func request_close_stats_for_test() -> void:
	_close_stats_panel()
```

- [ ] **Step 4: Запустить тесты, убедиться что зелёные**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_playable_board_ui.gd --path .
```

Ожидаемо: новый тест проходит; остальные не сломались.

- [ ] **Step 5: Коммит**

```sh
git add scripts/ui/main_menu.gd test/ui/test_playable_board_ui.gd
git commit -m "feat(ui): add Stats button to main menu opening StatsPanel"
```

---

### Task 5: Tick-up в `ResultOverlay` (PVE only)

**Files:**
- Modify: `scripts/ui/result_overlay.gd`
- Modify: `test/ui/test_ui_components.gd`

- [ ] **Step 1: Failing-тест на tick-up**

В `test/ui/test_ui_components.gd` добавить:

```gdscript
func test_result_overlay_shows_pve_wins_inline_tickup() -> void:
	# Готовим фейковое PVE-состояние и stat-источник.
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
```

- [ ] **Step 2: Запустить тесты, убедиться, что падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_ui_components.gd --path .
```

Ожидаемо: 2 теста падают (нет `show_pve_stats`, `profile_store`, `get_wins_inline_for_test`).

- [ ] **Step 3: Добавить tick-up в `ResultOverlay`**

Открыть `scripts/ui/result_overlay.gd`. В блок переменных рядом с `_fractality_success` добавить:

```gdscript
var profile_store: Node  # nullable; если null — автолоад /root/ProfileStore.
var show_pve_stats: bool = false

var _wins_inline_label: Label
```

В `_ensure_layout`, **после** строки `stack.add_child(_body_label)` (т.е. между body_label и actions HBox), вставить:

```gdscript
	_wins_inline_label = Label.new()
	_wins_inline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wins_inline_label.add_theme_font_size_override("font_size", 12)
	_wins_inline_label.add_theme_color_override("font_color", Color("#f6c453"))
	stack.add_child(_wins_inline_label)
```

В `refresh_texts` после блока, где выставляется `_title_label.text`, добавить:

```gdscript
	_refresh_wins_inline()
```

Добавить новый метод:

```gdscript
func _refresh_wins_inline() -> void:
	if _wins_inline_label == null:
		return
	if not show_pve_stats:
		_wins_inline_label.text = ""
		_wins_inline_label.visible = false
		return
	var store := profile_store
	if store == null:
		store = get_node_or_null("/root/ProfileStore")
	if store == null:
		_wins_inline_label.text = ""
		_wins_inline_label.visible = false
		return
	var wins: int = int(store.get_value("stats", "wins", 0))
	_wins_inline_label.visible = true
	_wins_inline_label.text = _format_translation("STATS_RESULT_WINS_INLINE",
		{"wins": wins})
```

И тестовый аксессор:

```gdscript
func get_wins_inline_for_test() -> String:
	_ensure_layout()
	return _wins_inline_label.text
```

- [ ] **Step 4: Прокинуть `show_pve_stats` и `profile_store` из `GameScreen`**

Открыть `scripts/ui/game_screen.gd`. Найти место, где создаётся / настраивается `result_overlay` (поиск по `result_overlay.show_result` или `result_overlay` инициализации). В точке, где конструируется overlay (часто в `_setup_*` или `_ensure_*`), сразу после создания добавить:

```gdscript
	result_overlay.profile_store = get_node_or_null("/root/ProfileStore")
```

Перед каждым `result_overlay.show_result(...)` (их обычно несколько — _schedule_plain_win, _schedule_draw, _schedule_fractality_result) **в одной общей точке**: добавить в `_show_result_overlay()` (или аналог) первой строкой:

```gdscript
	if result_overlay != null:
		result_overlay.show_pve_stats = (current_mode == GameStateScript.Mode.PVE)
```

Если `_show_result_overlay` использует разные пути для draw / win — обновить `show_pve_stats` в КАЖДОЙ точке прямо перед `show_result(...)`. Цель: к моменту показа overlay'а флаг отражает текущий режим.

- [ ] **Step 5: Прогнать full GUT и убедиться, что всё зелёное**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .
```

Ожидаемо: все тесты зелёные. Известный flake `test_game_screen_frozen_board_rejects_while_pending_and_flashes` не должен ухудшиться.

- [ ] **Step 6: Коммит**

```sh
git add scripts/ui/result_overlay.gd scripts/ui/game_screen.gd test/ui/test_ui_components.gd
git commit -m "feat(ui): show wins tick-up on ResultOverlay (PVE only)"
```

---

## Финальная верификация (после всех 5 задач)

- [ ] `/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .` — без ошибок.
- [ ] `/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .` — все зелёные; число тестов выросло на ~18 относительно Phase 0 baseline (208 → ~226).
- [ ] `git log --oneline -6` — 5 атомарных feat-коммитов по Phase 1.
- [ ] `git status` чистый, никаких неучтённых cfg.
- [ ] Прогнать suite дважды подряд — убедиться, что persistence-guard (Task 2 Step 1) не оставляет artifacts в реальном `user://profile.cfg`.

## Вне объёма Phase 1

- Daily Duel / streak дня (Phase 4).
- Tournament-режим и mode-select hub (Phase 2).
- Ачивки и UnlockRegistry (Phase 3).
- Per-character Fractality breakdown — спека не требует, YAGNI.
- Полноценная анимация tick-up с tween — для MVP достаточно мгновенного обновления значения.
- Любые изменения в `BoardLogic` / `GameState` / `AbilitySystem` — Phase 1 строго UI-only.
