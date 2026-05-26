# Phase 2 — Tournament «Choose your destiny» Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Добавить аркадный режим «Tournament»: новая кнопка в главном меню, отдельный экран «Choose your destiny» с announcer-озвучкой, цепочка матчей против всех соперников противоположной фракции с нарастающим AI, запись `tournament.{side}_completed/_undefeated` флагов в `ProfileStore`. Core (`BoardLogic`/`GameState`/`AbilitySystem`) и Phase 0/1 не трогаем.

**Architecture:**
- `TournamentRun` — чистый `RefCounted` state-machine: side (X/O), выбранный fighter, очередь соперников, индекс текущего матча, история результатов. Тестируется без сцены.
- `TournamentController` (`Control`) — оркестратор: владеет `TournamentRun` и `GameScreen`-ом, слушает `game_state.game_won` / `game_state.game_draw`, по окончании матча инстанцирует следующего соперника или эмитит `tournament_exited`. Пишет records в `ProfileStore` через injected store. Тестируется с фейковым GameState-сигналом.
- `DestinySelectScreen` (`Control`) — UI выбора бойца: 2 кото-портрета на сторону X и 2 на сторону O, клик → emits `fighter_selected(character, side)`. На `_ready` играет announcer-линию `choose_your_destiny`.
- `ResultOverlay` получает tournament-aware режим: вместо `Restart`/`Menu` — `Continue`/`Quit` с локализованными подписями «Next opponent» / «Tournament complete!».
- `MainMenu`: новая кнопка **Tournament** запускает `DestinySelectScreen` → на выбор fighter инстанцирует `TournamentController`.

**Ладдер:** противоположная фракция целиком. С текущим ростером (2 fighter в каждой фракции) ладдер = 2 матча. AI-кривая для 2 матчей: **HARD → EXTRA_HARD**. Когда ростер расширят, ладдер автоматически удлинится; AI-кривая остаётся «последние два — HARD/EXTRA_HARD, остальное — MEDIUM».

**Out of scope:** best-time records (только `completed` + `undefeated` флаги в Phase 2; время добавим в Phase 3/4). Богатые анлоки за прохождение — после Phase 3 (UnlockRegistry). Production-арт portrait'ов для destiny screen — placeholder через существующие `PlayerPanel`-style portraits до отдельного art-pass.

**Tech Stack:** Godot 4.6 / GDScript / GUT 9 / `ProfileStore` autoload / `AudioManager` autoload / i18n CSV.

**Self-review:**
- Спека Phase 2 (design 2026-05-23-retention-design.md):
  - Mode-select хаб в `main_menu.gd` без слома character/difficulty/locale/music ✓ (Task 5)
  - Экран «Choose your destiny» с портретами + кнопкой fighter ✓ (Task 2)
  - Announcer-аудио `choose_your_destiny` в `ANNOUNCER_REFS` ✓ (Task 2)
  - Геймплей: побеждаешь всех противоположной фракции с нарастающим AI ✓ (Task 1 + Task 3)
  - Личный record в `ProfileStore` ✓ (Task 3 — completed/undefeated flags)
  - Каркас match-flow и mode-select переиспользуют Daily (Phase 4) и Quest (Phase 5) ✓ (TournamentController = переиспользуемый orchestrator)
- Имена согласованы: `TournamentRun`, `TournamentController`, `DestinySelectScreen`, `tournament.{side}_completed`, `tournament.{side}_undefeated`, `choose_your_destiny`, `TOURNAMENT_*` / `DESTINY_*` i18n ключи.
- Никаких placeholders: каждый шаг с кодом/командами/ожидаемым выходом.

---

## Files

- **Create:** `scripts/ui/tournament_run.gd` — pure RefCounted state machine.
- **Create:** `scripts/ui/tournament_controller.gd` — Control, оркестратор run + GameScreen + ProfileStore records.
- **Create:** `scripts/ui/destiny_select_screen.gd` — Control, UI выбора fighter.
- **Create:** `test/ui/test_tournament_run.gd`.
- **Create:** `test/ui/test_tournament_controller.gd`.
- **Create:** `test/ui/test_destiny_select_screen.gd`.
- **Modify:** `scripts/core/audio_manager.gd:38-41` — добавить `choose_your_destiny`.
- **Modify:** `scripts/ui/result_overlay.gd` — tournament-aware кнопки.
- **Modify:** `scripts/ui/main_menu.gd` — кнопка Tournament + flow.
- **Modify:** `assets/i18n/ui.csv` — `DESTINY_*` / `TOURNAMENT_*` ключи.
- **Modify:** `test/ui/test_ui_components.gd` — тесты tournament-mode result overlay.
- **Modify:** `test/ui/test_playable_board_ui.gd` — main menu Tournament integration.

---

### Task 1: `TournamentRun` — pure state machine

**Files:**
- Create: `scripts/ui/tournament_run.gd`
- Create: `test/ui/test_tournament_run.gd`

- [ ] **Step 1: Failing-тесты**

Создать `test/ui/test_tournament_run.gd`:

```gdscript
extends GutTest

var TournamentRunScript = load("res://scripts/ui/tournament_run.gd")
var AIPlayer = load("res://scripts/core/ai_player.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var RaidenCharacter = load("res://resources/characters/raiden.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")


func test_run_starts_with_first_opponent_and_hard_ai() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	assert_eq(run.side, TournamentRunScript.SIDE_X, "Сторона = X")
	assert_eq(run.player_character, ScorpionCharacter)
	assert_eq(run.current_opponent(), SubZeroCharacter,
		"Первый opponent — голова списка")
	assert_eq(run.current_match_index(), 0)
	assert_eq(run.total_matches(), 2)
	assert_false(run.is_complete())
	assert_false(run.was_lost())


func test_run_advance_on_win_moves_to_next_opponent() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	run.advance(true)

	assert_eq(run.current_opponent(), ShangTsungCharacter,
		"После победы — следующий opponent")
	assert_eq(run.current_match_index(), 1)
	assert_false(run.is_complete())


func test_run_completes_when_last_match_won() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])
	run.advance(true)
	run.advance(true)

	assert_true(run.is_complete())
	assert_false(run.was_lost())
	assert_true(run.is_undefeated())


func test_run_loss_ends_tournament_and_marks_defeat() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	run.advance(false)

	assert_true(run.is_complete(), "Поражение завершает турнир сразу")
	assert_true(run.was_lost())
	assert_false(run.is_undefeated())


func test_run_difficulty_ramp_last_two_hard_extra_hard() -> void:
	var two_opponents = [SubZeroCharacter, ShangTsungCharacter]
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter, two_opponents)

	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.HARD,
		"Предпоследний матч идёт на HARD")
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.EXTRA_HARD,
		"Финальный матч — EXTRA_HARD")


func test_run_difficulty_for_long_ladder_ramps_to_extra_hard() -> void:
	# Гипотетический ростер на 4 соперника: первые два — MEDIUM,
	# затем HARD, затем EXTRA_HARD.
	var four = [SubZeroCharacter, ShangTsungCharacter,
		SubZeroCharacter, ShangTsungCharacter]
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_X, ScorpionCharacter, four)

	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.MEDIUM)
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.MEDIUM)
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.HARD)
	run.advance(true)
	assert_eq(run.current_ai_difficulty(), AIPlayer.Difficulty.EXTRA_HARD)


func test_run_side_o_advances_through_x_opponents() -> void:
	var run = TournamentRunScript.new()
	run.start(TournamentRunScript.SIDE_O, SubZeroCharacter,
		[ScorpionCharacter, RaidenCharacter])

	assert_eq(run.side, TournamentRunScript.SIDE_O)
	assert_eq(run.current_opponent(), ScorpionCharacter)
	run.advance(true)
	assert_eq(run.current_opponent(), RaidenCharacter)
```

- [ ] **Step 2: Тесты падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_tournament_run.gd --path .
```

Ожидаемо: 7 тестов падают (`TournamentRunScript` не существует).

- [ ] **Step 3: Реализация**

Создать `scripts/ui/tournament_run.gd`:

```gdscript
class_name TournamentRun
extends RefCounted

## Чистый state-machine турнирной лестницы.
## Не Node, не привязан к UI. Принимает упорядоченный список соперников;
## AI-кривая: последние два матча — HARD/EXTRA_HARD, всё до них — MEDIUM.

const AIPlayerScript := preload("res://scripts/core/ai_player.gd")

const SIDE_X := "x"
const SIDE_O := "o"

var side: String = SIDE_X
var player_character = null
var opponents: Array = []

var _index: int = 0
var _losses: int = 0
var _complete: bool = false


func start(player_side: String, fighter, opponent_list: Array) -> void:
	side = player_side
	player_character = fighter
	opponents = opponent_list.duplicate()
	_index = 0
	_losses = 0
	_complete = opponents.is_empty()


func current_opponent():
	if _complete or _index >= opponents.size():
		return null
	return opponents[_index]


func current_match_index() -> int:
	return _index


func total_matches() -> int:
	return opponents.size()


func current_ai_difficulty() -> int:
	# Финальный матч — EXTRA_HARD, предпоследний — HARD, остальное — MEDIUM.
	var remaining := opponents.size() - _index
	if remaining <= 1:
		return AIPlayerScript.Difficulty.EXTRA_HARD
	if remaining == 2:
		return AIPlayerScript.Difficulty.HARD
	return AIPlayerScript.Difficulty.MEDIUM


func advance(won: bool) -> void:
	if _complete:
		return
	if not won:
		_losses += 1
		_complete = true
		return
	_index += 1
	if _index >= opponents.size():
		_complete = true


func is_complete() -> bool:
	return _complete


func was_lost() -> bool:
	return _losses > 0


func is_undefeated() -> bool:
	return _complete and _losses == 0
```

- [ ] **Step 4: Тесты зелёные**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_tournament_run.gd --path .
```

Ожидаемо: 7/7 passed.

- [ ] **Step 5: Коммит**

```sh
git add scripts/ui/tournament_run.gd scripts/ui/tournament_run.gd.uid test/ui/test_tournament_run.gd test/ui/test_tournament_run.gd.uid
git commit -m "feat(ui): add TournamentRun state machine"
```

---

### Task 2: `DestinySelectScreen` UI + announcer key + i18n

**Files:**
- Create: `scripts/ui/destiny_select_screen.gd`
- Create: `test/ui/test_destiny_select_screen.gd`
- Modify: `scripts/core/audio_manager.gd`
- Modify: `assets/i18n/ui.csv`

- [ ] **Step 1: Добавить announcer-ключ в `AudioManager`**

В `scripts/core/audio_manager.gd:38-41` заменить:

```gdscript
const ANNOUNCER_REFS := {
	"fractality_title": "res://assets/audio/announcer/fractality_title.ogg",
	"finish_him": "res://assets/audio/announcer/finish_him.ogg",
}
```

на:

```gdscript
const ANNOUNCER_REFS := {
	"fractality_title": "res://assets/audio/announcer/fractality_title.ogg",
	"finish_him": "res://assets/audio/announcer/finish_him.ogg",
	"choose_your_destiny": "res://assets/audio/announcer/choose_your_destiny.ogg",
}
```

Файл `.ogg` ещё не существует — это нормально. `_audio_path_exists` вернёт false, `play_announcer` запишет request в `last_*` и тихо проигнорирует, тесты на это рассчитывают. **Производство файла идёт отдельным manual-шагом** через `tools/elevenlabs_audio` (см. конец плана).

- [ ] **Step 2: Добавить i18n-ключи**

В конец `assets/i18n/ui.csv` добавить:

```csv
DESTINY_TITLE,Choose your destiny,Выбери судьбу
DESTINY_SIDE_X,Side X,Сторона X
DESTINY_SIDE_O,Side O,Сторона O
DESTINY_HINT,Pick your fighter,Выбери бойца
TOURNAMENT_OPEN_BUTTON,Tournament,Турнир
TOURNAMENT_NEXT_OPPONENT,Next opponent: {name},Следующий: {name}
TOURNAMENT_VICTORY,Tournament complete!,Турнир пройден!
TOURNAMENT_DEFEAT,Defeated by {name},Поражение от {name}
TOURNAMENT_UNDEFEATED,Undefeated!,Без поражений!
TOURNAMENT_CONTINUE,Continue,Дальше
TOURNAMENT_QUIT,Quit tournament,Выйти из турнира
```

Пересобрать импорт:

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .
```

- [ ] **Step 3: Failing-тесты для экрана**

Создать `test/ui/test_destiny_select_screen.gd`:

```gdscript
extends GutTest

var DestinySelectScreenScript = load("res://scripts/ui/destiny_select_screen.gd")
var TournamentRunScript = load("res://scripts/ui/tournament_run.gd")
var LocalizationManagerScript = load("res://scripts/core/localization_manager.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var RaidenCharacter = load("res://resources/characters/raiden.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")

const TEST_SETTINGS_PATH := "user://test_destiny_screen.cfg"

var _loc: Node


func before_each() -> void:
	_loc = get_node_or_null("/root/LocalizationManager")
	if _loc == null:
		_loc = LocalizationManagerScript.new()
		add_child(_loc)
	_loc.settings_path = TEST_SETTINGS_PATH
	_loc.set_locale("en")
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("reset_debug_state"):
		audio.reset_debug_state()


func after_each() -> void:
	TranslationServer.set_locale("en")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func test_destiny_screen_shows_localized_title() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)

	assert_eq(screen.get_title_for_test(), "Choose your destiny",
		"Заголовок берётся из DESTINY_TITLE")
	screen.free()


func test_destiny_screen_plays_announcer_on_ready() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	assert_not_null(audio, "AudioManager autoload нужен")

	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)

	assert_eq(audio.last_scope, "announcer")
	assert_eq(audio.last_key, "choose_your_destiny",
		"Экран триггерит announcer-линию choose_your_destiny")
	screen.free()


func test_destiny_screen_emits_fighter_selected_for_x_side() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)
	watch_signals(screen)

	screen.select_fighter_for_test(ScorpionCharacter, TournamentRunScript.SIDE_X)

	assert_signal_emitted(screen, "fighter_selected")
	assert_signal_emitted_with_parameters(screen, "fighter_selected",
		[ScorpionCharacter, TournamentRunScript.SIDE_X])
	screen.free()


func test_destiny_screen_lists_all_four_fighters() -> void:
	var screen = DestinySelectScreenScript.new()
	screen.x_characters = [ScorpionCharacter, RaidenCharacter]
	screen.o_characters = [SubZeroCharacter, ShangTsungCharacter]
	add_child(screen)
	await wait_process_frames(1)

	var names: Array = screen.get_displayed_names_for_test()
	assert_true(names.has("Scorched Paw"), "Scorched Paw в списке")
	assert_true(names.has("Raithunder"), "Raithunder в списке")
	assert_true(names.has("Sub-Furro"), "Sub-Furro в списке")
	assert_true(names.has("Shawmancer"), "Shawmancer в списке")
	screen.free()
```

- [ ] **Step 4: Тесты падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_destiny_select_screen.gd --path .
```

Ожидаемо: 4 теста падают.

- [ ] **Step 5: Реализация `DestinySelectScreen`**

Создать `scripts/ui/destiny_select_screen.gd`:

```gdscript
class_name DestinySelectScreen
extends Control

## Экран выбора бойца перед Tournament. Эмитит fighter_selected
## с character и стороной (TournamentRun.SIDE_X / SIDE_O).
## На _ready играет announcer-линию choose_your_destiny.

signal fighter_selected(character, side: String)
signal closed

const TournamentRunScript := preload("res://scripts/ui/tournament_run.gd")

var x_characters: Array = []
var o_characters: Array = []

var _title_label: Label
var _x_side_label: Label
var _o_side_label: Label
var _fighter_buttons: Array[Button] = []


func _ready() -> void:
	_ensure_layout()
	_refresh_texts()
	_announce_destiny()


func _refresh_texts() -> void:
	if _title_label != null:
		_title_label.text = tr("DESTINY_TITLE")
	if _x_side_label != null:
		_x_side_label.text = tr("DESTINY_SIDE_X")
	if _o_side_label != null:
		_o_side_label.text = tr("DESTINY_SIDE_O")


func get_title_for_test() -> String:
	_ensure_layout()
	return _title_label.text


func get_displayed_names_for_test() -> Array:
	_ensure_layout()
	var result: Array = []
	for button in _fighter_buttons:
		result.append(button.text)
	return result


func select_fighter_for_test(character, side: String) -> void:
	fighter_selected.emit(character, side)


func _announce_destiny() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_announcer"):
		audio.play_announcer("choose_your_destiny")


func _ensure_layout() -> void:
	if _title_label != null:
		return

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stack)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", Color("#f7f1de"))
	stack.add_child(_title_label)

	_x_side_label = Label.new()
	_x_side_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_x_side_label.add_theme_font_size_override("font_size", 14)
	_x_side_label.add_theme_color_override("font_color", Color("#f6c453"))
	stack.add_child(_x_side_label)

	var x_row := HBoxContainer.new()
	x_row.alignment = BoxContainer.ALIGNMENT_CENTER
	x_row.add_theme_constant_override("separation", 10)
	stack.add_child(x_row)
	for character in x_characters:
		x_row.add_child(_make_fighter_button(character, TournamentRunScript.SIDE_X))

	_o_side_label = Label.new()
	_o_side_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_o_side_label.add_theme_font_size_override("font_size", 14)
	_o_side_label.add_theme_color_override("font_color", Color("#88d6ff"))
	stack.add_child(_o_side_label)

	var o_row := HBoxContainer.new()
	o_row.alignment = BoxContainer.ALIGNMENT_CENTER
	o_row.add_theme_constant_override("separation", 10)
	stack.add_child(o_row)
	for character in o_characters:
		o_row.add_child(_make_fighter_button(character, TournamentRunScript.SIDE_O))


func _make_fighter_button(character, side: String) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150, 56)
	button.text = character.display_name if character != null else "?"
	button.pressed.connect(func() -> void:
		fighter_selected.emit(character, side)
	)
	_fighter_buttons.append(button)
	return button
```

- [ ] **Step 6: Тесты зелёные**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_destiny_select_screen.gd --path .
```

Ожидаемо: 4/4 passed.

- [ ] **Step 7: Коммит**

```sh
git add scripts/core/audio_manager.gd assets/i18n/ui.csv scripts/ui/destiny_select_screen.gd scripts/ui/destiny_select_screen.gd.uid test/ui/test_destiny_select_screen.gd test/ui/test_destiny_select_screen.gd.uid
git commit -m "feat(ui): add DestinySelectScreen with choose_your_destiny announcer"
```

---

### Task 3: `TournamentController` — orchestrator + ProfileStore records

**Files:**
- Create: `scripts/ui/tournament_controller.gd`
- Create: `test/ui/test_tournament_controller.gd`

- [ ] **Step 1: Failing-тесты**

Создать `test/ui/test_tournament_controller.gd`:

```gdscript
extends GutTest

var TournamentControllerScript = load("res://scripts/ui/tournament_controller.gd")
var TournamentRunScript = load("res://scripts/ui/tournament_run.gd")
var ProfileStoreScript = load("res://scripts/core/profile_store.gd")
var ScorpionCharacter = load("res://resources/characters/scorpion.tres")
var SubZeroCharacter = load("res://resources/characters/sub_zero.tres")
var ShangTsungCharacter = load("res://resources/characters/shang_tsung.tres")

const TEST_PROFILE := "user://test_tournament_controller.cfg"

var _profile: Node


func before_each() -> void:
	_remove_temp()
	_profile = ProfileStoreScript.new()
	_profile.settings_path = TEST_PROFILE
	add_child(_profile)


func after_each() -> void:
	if _profile != null and is_instance_valid(_profile):
		_profile.free()
	_remove_temp()


func test_controller_exposes_current_opponent_and_difficulty() -> void:
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	assert_eq(controller.get_current_opponent(), SubZeroCharacter)
	assert_false(controller.is_run_complete())
	controller.free()


func test_controller_records_completed_undefeated_run() -> void:
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	controller.on_match_won()
	controller.on_match_won()

	assert_true(controller.is_run_complete())
	assert_true(_profile.get_value("tournament", "x_completed", false))
	assert_true(_profile.get_value("tournament", "x_undefeated", false))
	controller.free()


func test_controller_records_defeat_clears_undefeated() -> void:
	# Симулируем: 1 победа (потом проигрыш) — тур не считается завершённым.
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	controller.on_match_lost()

	assert_true(controller.is_run_complete())
	assert_false(_profile.get_value("tournament", "x_completed", false),
		"Проигрыш не выставляет completed=true")
	assert_false(_profile.get_value("tournament", "x_undefeated", false))
	controller.free()


func test_controller_keeps_completed_flag_sticky_across_runs() -> void:
	# Первый прогон — победа, флаг ставится.
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])
	controller.on_match_won()
	controller.on_match_won()
	assert_true(_profile.get_value("tournament", "x_completed", false))
	controller.free()

	# Второй прогон — проиграл; флаг completed остаётся true.
	var controller2 = TournamentControllerScript.new()
	controller2.profile_store = _profile
	add_child(controller2)
	controller2.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])
	controller2.on_match_lost()
	assert_true(_profile.get_value("tournament", "x_completed", false),
		"Прошлая completed-награда не теряется при неудачной попытке")
	controller2.free()


func test_controller_emits_completed_signal() -> void:
	var controller = TournamentControllerScript.new()
	controller.profile_store = _profile
	add_child(controller)
	watch_signals(controller)
	controller.start(TournamentRunScript.SIDE_X, ScorpionCharacter,
		[SubZeroCharacter, ShangTsungCharacter])

	controller.on_match_won()
	controller.on_match_won()

	assert_signal_emitted(controller, "run_finished")
	controller.free()


func _remove_temp() -> void:
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
	if FileAccess.file_exists(TEST_PROFILE + ".corrupt.bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE + ".corrupt.bak"))
```

- [ ] **Step 2: Тесты падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_tournament_controller.gd --path .
```

Ожидаемо: 5 тестов падают.

- [ ] **Step 3: Реализация**

Создать `scripts/ui/tournament_controller.gd`:

```gdscript
class_name TournamentController
extends Control

## Оркестрирует Tournament-прогон: владеет TournamentRun и (опционально) GameScreen,
## принимает on_match_won/on_match_lost из вызывающего слоя, пишет records в ProfileStore.
##
## Сигналы:
## - match_changed: после успешного advance — текущий opponent сменился.
## - run_finished(was_lost, undefeated): прогон закончился (winning streak или поражение).

signal match_changed
signal run_finished(was_lost: bool, undefeated: bool)

const TournamentRunScript := preload("res://scripts/ui/tournament_run.gd")

var profile_store: Node  # nullable; если null — records не пишутся.
var run: TournamentRun


func start(side: String, fighter, opponents: Array) -> void:
	run = TournamentRunScript.new()
	run.start(side, fighter, opponents)


func get_current_opponent():
	return run.current_opponent() if run != null else null


func get_current_ai_difficulty() -> int:
	if run == null:
		return 0
	return run.current_ai_difficulty()


func get_player_character():
	return run.player_character if run != null else null


func get_side() -> String:
	return run.side if run != null else ""


func is_run_complete() -> bool:
	return run != null and run.is_complete()


func on_match_won() -> void:
	if run == null or run.is_complete():
		return
	run.advance(true)
	if run.is_complete():
		_finish()
	else:
		match_changed.emit()


func on_match_lost() -> void:
	if run == null or run.is_complete():
		return
	run.advance(false)
	_finish()


func _finish() -> void:
	if not run.was_lost():
		_write_completion_records()
	run_finished.emit(run.was_lost(), run.is_undefeated())


func _write_completion_records() -> void:
	if profile_store == null or run == null:
		return
	var prefix := run.side
	profile_store.set_value("tournament", "%s_completed" % prefix, true)
	if run.is_undefeated():
		profile_store.set_value("tournament", "%s_undefeated" % prefix, true)
```

- [ ] **Step 4: Тесты зелёные**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless --import --path .
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_tournament_controller.gd --path .
```

Ожидаемо: 5/5 passed.

- [ ] **Step 5: Коммит**

```sh
git add scripts/ui/tournament_controller.gd scripts/ui/tournament_controller.gd.uid test/ui/test_tournament_controller.gd test/ui/test_tournament_controller.gd.uid
git commit -m "feat(ui): add TournamentController orchestrator with ProfileStore records"
```

---

### Task 4: `ResultOverlay` tournament-aware actions

**Files:**
- Modify: `scripts/ui/result_overlay.gd`
- Modify: `test/ui/test_ui_components.gd`

Цель: ResultOverlay должен уметь показывать «Continue» / «Quit tournament» вместо «Restart» / «Menu», а заголовок — «Next opponent: {name}» либо «Tournament complete!». Tournament-режим включается флагом `tournament_label_key` (если непуст — overlay в tournament-режиме).

- [ ] **Step 1: Failing-тесты**

В `test/ui/test_ui_components.gd` добавить (рядом с другими `test_result_overlay_*`):

```gdscript
func test_result_overlay_tournament_mode_shows_continue_actions() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	overlay.tournament_label_key = "TOURNAMENT_NEXT_OPPONENT"
	overlay.tournament_label_values = {"name": "Shawmancer"}
	overlay.tournament_action_continue_key = "TOURNAMENT_CONTINUE"
	overlay.tournament_action_quit_key = "TOURNAMENT_QUIT"

	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, false)

	assert_eq(overlay.get_title_for_test(), "Next opponent: Shawmancer",
		"Tournament-режим показывает локализованный заголовок с {name}")
	assert_eq(overlay.get_continue_button_text_for_test(), "Continue")
	assert_eq(overlay.get_quit_button_text_for_test(), "Quit tournament")


func test_result_overlay_tournament_actions_emit_dedicated_signals() -> void:
	var overlay: PanelContainer = ResultOverlay.new()
	_track_child(overlay)
	overlay.tournament_label_key = "TOURNAMENT_VICTORY"
	overlay.tournament_action_continue_key = "TOURNAMENT_CONTINUE"
	overlay.tournament_action_quit_key = "TOURNAMENT_QUIT"

	var state := FakeResultGameState.new()
	autofree(state)
	state.game_won_by = PLAYER1
	state.character = ScorpionCharacter

	overlay.show_result(state, false)
	watch_signals(overlay)

	overlay.request_tournament_continue_for_test()
	assert_signal_emitted(overlay, "tournament_continue_requested")

	overlay.request_tournament_quit_for_test()
	assert_signal_emitted(overlay, "tournament_quit_requested")
```

- [ ] **Step 2: Тесты падают**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_ui_components.gd --path .
```

Ожидаемо: 2 теста падают (полей/методов нет).

- [ ] **Step 3: Расширить ResultOverlay**

В `scripts/ui/result_overlay.gd` рядом с `signal restart_requested()` / `signal menu_requested()` добавить:

```gdscript
signal tournament_continue_requested()
signal tournament_quit_requested()
```

В блок переменных рядом с `var show_pve_stats: bool = false` добавить:

```gdscript
var tournament_label_key: String = ""
var tournament_label_values: Dictionary = {}
var tournament_action_continue_key: String = ""
var tournament_action_quit_key: String = ""
```

В `refresh_texts` целиком заменить тело на (сохраняя существующую логику):

```gdscript
func refresh_texts() -> void:
	_ensure_layout()
	var in_tournament: bool = not tournament_label_key.is_empty()
	if in_tournament:
		_restart_button.text = tr(tournament_action_continue_key)
		_menu_button.text = tr(tournament_action_quit_key)
	else:
		_restart_button.text = tr("UI_RESTART")
		_menu_button.text = tr("UI_MENU")
	_body_label.text = "" if in_tournament else tr("UI_RESULT_NEXT_ACTION")
	if _game_state == null:
		_title_label.text = "" if not in_tournament else _format_translation(
			tournament_label_key, tournament_label_values)
		_refresh_wins_inline()
		return

	if in_tournament:
		_title_label.text = _format_translation(tournament_label_key,
			tournament_label_values)
	elif _game_state.game_won_by != EMPTY:
		var character = _game_state.get_character_for_player(_game_state.game_won_by)
		var key := "UI_FRACTALITY_PAYOFF" if _fractality_success else "UI_FRACTALITY_PLAIN_WIN"
		_title_label.text = _format_translation(key, {
			"name": _character_display_name(character),
		})
	else:
		_title_label.text = tr("UI_RESULT_CONTINUE")

	_refresh_wins_inline()
```

В `_ensure_layout` после установки `_menu_button.pressed.connect(...)` (где сейчас:

```gdscript
_menu_button.pressed.connect(func() -> void: menu_requested.emit())
```

) ничего менять не нужно — кнопки те же, мы только меняем подписи и signal routing. Routing идёт ниже через тестовые request-методы; UI-кнопки в tournament-режиме эмитят dedicated signals тоже. Заменить:

```gdscript
_restart_button.pressed.connect(func() -> void: restart_requested.emit())
```

на:

```gdscript
_restart_button.pressed.connect(func() -> void:
	if tournament_label_key.is_empty():
		restart_requested.emit()
	else:
		tournament_continue_requested.emit()
)
```

И аналогично для menu_button:

```gdscript
_menu_button.pressed.connect(func() -> void:
	if tournament_label_key.is_empty():
		menu_requested.emit()
	else:
		tournament_quit_requested.emit()
)
```

В конец файла добавить тестовые аксессоры:

```gdscript
func get_continue_button_text_for_test() -> String:
	_ensure_layout()
	return _restart_button.text


func get_quit_button_text_for_test() -> String:
	_ensure_layout()
	return _menu_button.text


func request_tournament_continue_for_test() -> void:
	_ensure_layout()
	_restart_button.pressed.emit()


func request_tournament_quit_for_test() -> void:
	_ensure_layout()
	_menu_button.pressed.emit()
```

- [ ] **Step 4: Прогнать тесты, убедиться что зелёные**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_ui_components.gd --path .
```

Ожидаемо: все тесты overlay'я зелёные (включая существующие из Phase 1 — мы не сломали PVP/PVE логику).

- [ ] **Step 5: Полный suite**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .
```

Ожидаемо: все тесты зелёные.

- [ ] **Step 6: Коммит**

```sh
git add scripts/ui/result_overlay.gd test/ui/test_ui_components.gd
git commit -m "feat(ui): make ResultOverlay tournament-aware"
```

---

### Task 5: `MainMenu` Tournament button + integration

**Files:**
- Modify: `scripts/ui/main_menu.gd`
- Modify: `test/ui/test_playable_board_ui.gd`

Цель: новая кнопка **Tournament** в `MainMenu`, по клику — `DestinySelectScreen` поверх; по `fighter_selected` — инстанцируем `TournamentController` + первый матч (GameScreen с выбранным fighter против `current_opponent()` на нужной difficulty). `TournamentController.run_finished` возвращает в меню. Win/loss матча сейчас подключаем по простой схеме: MainMenu слушает `screen.game_state.game_won` / `game_draw` → вызывает `controller.on_match_won()` / `on_match_lost()`; на сменe opponent текущий screen уничтожается и стартует новый.

- [ ] **Step 1: Failing-integration-тест**

В `test/ui/test_playable_board_ui.gd` рядом с `test_main_menu_stats_button_opens_panel`:

```gdscript
func test_main_menu_tournament_button_opens_destiny_screen() -> void:
	var menu: Control = MainMenu.new()
	_track_child(menu)
	await wait_process_frames(1)

	assert_false(menu.is_destiny_screen_open_for_test())

	menu.request_open_tournament_for_test()
	await wait_process_frames(1)
	assert_true(menu.is_destiny_screen_open_for_test(),
		"Кнопка Tournament открывает DestinySelectScreen")

	# Закрываем (имитация выбора, который ведёт к TournamentController + GameScreen)
	menu.select_tournament_fighter_for_test(
		ScorpionCharacter, "x", [SubZeroCharacter, ShangTsungCharacter])
	await wait_process_frames(2)

	assert_false(menu.is_destiny_screen_open_for_test(),
		"После выбора fighter destiny screen закрыт")
	assert_true(menu.is_tournament_active_for_test(),
		"TournamentController активен с матчем")
```

(`ShangTsungCharacter` уже доступен в `ui_test_base.gd`.)

- [ ] **Step 2: Тест падает**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_playable_board_ui.gd --path .
```

Ожидаемо: новый тест падает.

- [ ] **Step 3: Добавить Tournament-кнопку и flow в MainMenu**

В `scripts/ui/main_menu.gd` рядом с другими preload'ами добавить:

```gdscript
const TournamentControllerScript := preload("res://scripts/ui/tournament_controller.gd")
const DestinySelectScreenScript := preload("res://scripts/ui/destiny_select_screen.gd")
const TournamentRunScript := preload("res://scripts/ui/tournament_run.gd")
```

Рядом с `var _stats_button: Button` / `_stats_panel: PanelContainer` добавить:

```gdscript
var _tournament_button: Button
var _destiny_screen: Control
var _tournament_controller: Control
var _tournament_game_screen: Control
```

В `_ensure_layout`, сразу **после блока создания stats_center** (где сейчас `stats_center.add_child(_stats_button)`), добавить кнопку Tournament в ту же колонку:

```gdscript
	var tournament_center := CenterContainer.new()
	_menu_layer.add_child(tournament_center)
	_tournament_button = _make_button()
	_tournament_button.custom_minimum_size = Vector2(180, 32)
	_tournament_button.pressed.connect(_on_tournament_pressed)
	tournament_center.add_child(_tournament_button)
```

В `_refresh_texts` после `_stats_button.text = tr("STATS_OPEN_BUTTON")` добавить:

```gdscript
	if _tournament_button != null:
		_tournament_button.text = tr("TOURNAMENT_OPEN_BUTTON")
```

В конец файла добавить методы:

```gdscript
func _on_tournament_pressed() -> void:
	_open_destiny_screen()


func _open_destiny_screen() -> void:
	if _destiny_screen != null and is_instance_valid(_destiny_screen):
		return
	_menu_root.visible = false
	_destiny_screen = DestinySelectScreenScript.new()
	_destiny_screen.x_characters = X_CHARACTERS
	_destiny_screen.o_characters = O_CHARACTERS
	_destiny_screen.fighter_selected.connect(_on_destiny_fighter_selected)
	add_child(_destiny_screen)


func _on_destiny_fighter_selected(character, side: String) -> void:
	_close_destiny_screen()
	_start_tournament(character, side)


func _close_destiny_screen() -> void:
	if _destiny_screen == null or not is_instance_valid(_destiny_screen):
		return
	_destiny_screen.queue_free()
	_destiny_screen = null


func _start_tournament(fighter, side: String) -> void:
	var opponents := O_CHARACTERS.duplicate() if side == TournamentRunScript.SIDE_X \
		else X_CHARACTERS.duplicate()

	_tournament_controller = TournamentControllerScript.new()
	_tournament_controller.profile_store = get_node_or_null("/root/ProfileStore")
	_tournament_controller.match_changed.connect(_on_tournament_match_changed)
	_tournament_controller.run_finished.connect(_on_tournament_run_finished)
	add_child(_tournament_controller)
	_tournament_controller.start(side, fighter, opponents)

	_launch_tournament_match()


func _launch_tournament_match() -> void:
	if _tournament_controller == null:
		return
	_dispose_tournament_game_screen()

	var fighter = _tournament_controller.get_player_character()
	var opponent = _tournament_controller.get_current_opponent()
	var side: String = _tournament_controller.get_side()
	var difficulty: int = _tournament_controller.get_current_ai_difficulty()

	_tournament_game_screen = GameScreenScene.instantiate()
	_tournament_game_screen.initial_mode = GameStateScript.Mode.PVE
	_tournament_game_screen.initial_ai_difficulty = difficulty
	if side == TournamentRunScript.SIDE_X:
		_tournament_game_screen.initial_player1_character = fighter
		_tournament_game_screen.initial_player2_character = opponent
	else:
		_tournament_game_screen.initial_player1_character = opponent
		_tournament_game_screen.initial_player2_character = fighter
	add_child(_tournament_game_screen)
	# Слушаем напрямую game_state когда он будет готов (game_state
	# создаётся в GameScreen._ready, потому call_deferred достаточно).
	_tournament_game_screen.call_deferred("_tournament_attach_listeners", self)


func _on_tournament_game_won(player: int) -> void:
	# Победил, если человек был на нужной стороне.
	var side: String = _tournament_controller.get_side()
	var human_won := (side == TournamentRunScript.SIDE_X and player == BoardLogic.PLAYER1) \
		or (side == TournamentRunScript.SIDE_O and player == BoardLogic.PLAYER2)
	if human_won:
		_tournament_controller.on_match_won()
	else:
		_tournament_controller.on_match_lost()


func _on_tournament_game_draw() -> void:
	# В Tournament ничья считается проигрышем (по умолчанию мягкое правило).
	_tournament_controller.on_match_lost()


func _on_tournament_match_changed() -> void:
	_launch_tournament_match()


func _on_tournament_run_finished(_was_lost: bool, _undefeated: bool) -> void:
	_dispose_tournament_game_screen()
	_dispose_tournament_controller()
	_menu_root.visible = true


func _dispose_tournament_game_screen() -> void:
	if _tournament_game_screen != null and is_instance_valid(_tournament_game_screen):
		_tournament_game_screen.queue_free()
	_tournament_game_screen = null


func _dispose_tournament_controller() -> void:
	if _tournament_controller != null and is_instance_valid(_tournament_controller):
		_tournament_controller.queue_free()
	_tournament_controller = null


func is_destiny_screen_open_for_test() -> bool:
	return _destiny_screen != null and is_instance_valid(_destiny_screen)


func is_tournament_active_for_test() -> bool:
	return _tournament_controller != null and is_instance_valid(_tournament_controller)


func request_open_tournament_for_test() -> void:
	_ensure_layout()
	_on_tournament_pressed()


func select_tournament_fighter_for_test(fighter, side: String,
		opponent_list: Array) -> void:
	# Прямой вход в tournament — bypass DestinySelectScreen, как в тестах.
	_close_destiny_screen()
	_dispose_tournament_controller()
	_tournament_controller = TournamentControllerScript.new()
	_tournament_controller.profile_store = get_node_or_null("/root/ProfileStore")
	_tournament_controller.match_changed.connect(_on_tournament_match_changed)
	_tournament_controller.run_finished.connect(_on_tournament_run_finished)
	add_child(_tournament_controller)
	_tournament_controller.start(side, fighter, opponent_list)
	_launch_tournament_match()
```

И в `GameScreen` добавить production-хук, через который MainMenu подключается к game_state-сигналам уже после того, как `_ready()` инициализировал state. В `scripts/ui/game_screen.gd` рядом с другими публичными методами:

```gdscript
func _tournament_attach_listeners(menu) -> void:
	if game_state == null:
		return
	if not game_state.game_won.is_connected(menu._on_tournament_game_won):
		game_state.game_won.connect(menu._on_tournament_game_won)
	if not game_state.game_draw.is_connected(menu._on_tournament_game_draw):
		game_state.game_draw.connect(menu._on_tournament_game_draw)
```

- [ ] **Step 4: Прогнать integration-тест**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/ui/test_playable_board_ui.gd --path .
```

Ожидаемо: тест Tournament-кнопки зелёный.

- [ ] **Step 5: Полный suite**

```sh
/Users/ivanich/Documents/fractality/Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .
```

Ожидаемо: все тесты зелёные. Baseline после Phase 1 был 226; добавили ~17 тестов через Phase 2 (7 + 4 + 5 + 2 + 1 = 19) → ожидаем ~245.

- [ ] **Step 6: Коммит**

```sh
git add scripts/ui/main_menu.gd scripts/ui/game_screen.gd test/ui/test_playable_board_ui.gd
git commit -m "feat(ui): wire Tournament button → destiny screen → controller flow"
```

---

## Финальная верификация

- [ ] `git log --oneline -7` — 5 атомарных feat-коммитов + plan doc commit.
- [ ] `git status` чистый.
- [ ] Полный suite зелёный дважды подряд (детект flake'ов в новых tournament-тестах).
- [ ] Web-export опционально проверить вручную (не блокер плана): убедиться, что новая кнопка Tournament работает и DestinySelectScreen открывается с placeholder portraits.

## Manual audio asset followup (вне TDD-цикла)

После того как код прошёл, сгенерировать `assets/audio/announcer/choose_your_destiny.ogg` через ElevenLabs:

```sh
cd tools/elevenlabs_audio
# отредактировать manifest, добавив запись для choose_your_destiny
python3 generate_audio.py --dry-run
# проверить, что credits-план OK; затем:
python3 generate_audio.py
```

Источник записи (voice_id, prompt) — добавить в `assets/audio/source_notes.md`. Раннтайм проверить в Web-export'е.

## Вне объёма Phase 2

- Best-time records (только completed/undefeated flags в этой фазе).
- Production-арт portrait'ов на DestinySelectScreen — placeholder Button.text = display_name, до отдельного art-pass.
- Inter-match overlay «Next opponent: {name}» — Phase 2 использует уже tournament-aware ResultOverlay, который показывается между матчами с правильным заголовком; отдельный анимированный transition — стретч-цель.
- Анлок персонажей за прохождение — Phase 3 (UnlockRegistry).
- Daily Duel (Phase 4) и Quest (Phase 5) переиспользуют каркас, но не входят в эту фазу.
- Любые изменения в `BoardLogic`/`GameState`/`AbilitySystem` — Phase 2 строго UI-layer + ProfileStore writes.
