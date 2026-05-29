# Fractality Visual Timer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the Fractality text countdown with a 9-step visual timer that fills the leftmost and rightmost global board columns bottom-up, excluding those columns from clickable Fractality targets.

**Architecture:** `FractalityFlow` switches from a float `remaining` countdown to a discrete `filled_steps` (0→9) model: a 1.0s repeating `Timer` advances one step; a wrong click advances one step immediately (penalty = 1 cell). The 18 edge-column cells render as bright "timer" cells through the existing `MetaBoard → Board → Cell` fractality path; target generation excludes them. The HUD text countdown is removed.

**Tech Stack:** Godot 4.6.2 / GDScript, GUT test framework. Tests live in `test/ui/` and extend `res://test/ui/ui_test_base.gd`.

**Spec:** `docs/superpowers/specs/2026-05-29-fractality-visual-timer-design.md`

---

## Conventions for every task

- **Run all tests:** `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .`
- **Run one file:** add `-gtest=res://test/ui/<file>.gd` to the command above (GUT still reports per-file).
- Indent GDScript with **tabs**. Comments in **Russian** (repo convention).
- All git commands run from the repo root (`/Users/ivanich/Documents/fractality/.claude/worktrees/sad-maxwell-b390c4`), on branch `claude/sad-maxwell-b390c4`.
- Geometry helpers used throughout: for a target `Vector2i(board_idx, cell_idx)`,
  `global_col = (board_idx % 3) * 3 + (cell_idx % 3)` and
  `global_row = (board_idx / 3) * 3 + (cell_idx / 3)` (integer division).

## File Structure

- `scripts/ui/fractality_flow.gd` — timing model + target generation + fill-order math (most changes).
- `scripts/ui/cell.gd` — new `timer_filled` visual state; edge-column cells non-clickable in fractality mode.
- `scripts/ui/board.gd` — propagate `timer_cells` to its cells.
- `scripts/ui/meta_board.gd` — propagate `timer_cells` to its boards.
- `scripts/ui/game_screen.gd` — rewire `fill_advanced` signal + handler; last-3-steps tick sound; remove `_last_timer_second`.
- `scripts/ui/game_screen_presenter.gd` — static hint without `{time}`; pass `filled_timer_cells()` in refresh.
- `assets/i18n/ui.csv` — add static AI hint key; drop obsolete `{time}` / `-2s` rows.
- `test/ui/test_fractality_flow.gd` — NEW unit tests for flow logic.
- `test/ui/test_playable_board_ui.gd` — adapt existing fractality tests.

---

## Task 1: FractalityFlow — exclude edge columns from generated targets

**Files:**
- Create: `test/ui/test_fractality_flow.gd`
- Modify: `scripts/ui/fractality_flow.gd` (`_generate_targets`, lines 227-237)

- [ ] **Step 1: Write the failing test**

Create `test/ui/test_fractality_flow.gd`:

```gdscript
extends "res://test/ui/ui_test_base.gd"

## Юнит-тесты FractalityFlow: исключение крайних столбцов из целей,
## порядок заполнения визуального таймера, дискретная step-модель.

var FractalityFlow = load("res://scripts/ui/fractality_flow.gd")


func test_generated_targets_exclude_edge_global_columns() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.start(PLAYER1, FractalityFlow.CONTROL_HUMAN, 0)
	var targets: Array = flow.get_targets_for_test()
	flow.cancel()

	assert_gt(targets.size(), 0, "Цели должны генерироваться")
	for point: Vector2i in targets:
		var global_col := (point.x % 3) * 3 + (point.y % 3)
		assert_ne(global_col, 0, "Левый крайний столбец исключён из целей")
		assert_ne(global_col, 8, "Правый крайний столбец исключён из целей")
```

- [ ] **Step 2: Run test to verify it fails**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_fractality_flow.gd`
Expected: FAIL — current `_generate_targets` includes edge-column cells, so some target has `global_col` 0 or 8.

- [ ] **Step 3: Write minimal implementation**

In `scripts/ui/fractality_flow.gd`, replace `_generate_targets` (lines 227-237) with:

```gdscript
func _generate_targets() -> Array[Vector2i]:
	var available: Array[int] = []
	for flat_idx: int in 81:
		var board_idx := int(flat_idx / 9)
		var cell_idx := flat_idx % 9
		# Крайние глобальные столбцы заняты визуальным таймером — исключаем из целей.
		if _is_edge_timer_column(board_idx, cell_idx):
			continue
		available.append(flat_idx)
	available.shuffle()

	var generated: Array[Vector2i] = []
	for i: int in min(TARGET_COUNT, available.size()):
		var flat_idx: int = available[i]
		generated.append(Vector2i(int(flat_idx / 9), flat_idx % 9))
	return generated


## Крайние глобальные столбцы поля 9×9 (global_col 0 — левый, 8 — правый).
static func _is_edge_timer_column(board_idx: int, cell_idx: int) -> bool:
	var global_col := (board_idx % 3) * 3 + (cell_idx % 3)
	return global_col == 0 or global_col == 8
```

- [ ] **Step 4: Run test to verify it passes**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_fractality_flow.gd`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add test/ui/test_fractality_flow.gd scripts/ui/fractality_flow.gd
git commit -m "$(cat <<'EOF'
feat(ui): exclude edge board columns from Fractality targets

Крайние столбцы поля резервируются под визуальный таймер, поэтому
_generate_targets больше не выбирает клетки с global_col 0 или 8.

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
EOF
)"
```

---

## Task 2: FractalityFlow — bottom-up fill-order helper

**Files:**
- Modify: `scripts/ui/fractality_flow.gd` (add `TIMER_STEPS` const + static `timer_cells_for_steps`)
- Test: `test/ui/test_fractality_flow.gd`

- [ ] **Step 1: Write the failing test**

Append to `test/ui/test_fractality_flow.gd`:

```gdscript
func test_timer_cells_for_steps_fills_bottom_up_both_edge_columns() -> void:
	# Шаг 1 заполняет нижнюю строку обоих крайних столбцов.
	var step1: Array = FractalityFlow.timer_cells_for_steps(1)
	assert_eq(step1.size(), 2, "Каждый шаг заполняет 2 клетки (левый + правый столбец)")
	assert_true(step1.has(Vector2i(6, 6)), "Шаг 1, левый столбец — нижняя клетка (6,6)")
	assert_true(step1.has(Vector2i(8, 8)), "Шаг 1, правый столбец — нижняя клетка (8,8)")


func test_timer_cells_for_steps_full_nine_steps() -> void:
	var full: Array = FractalityFlow.timer_cells_for_steps(9)
	assert_eq(full.size(), 18, "9 шагов = 18 клеток (по 9 в каждом крайнем столбце)")
	assert_true(full.has(Vector2i(0, 0)), "Верхняя клетка левого столбца — (0,0)")
	assert_true(full.has(Vector2i(2, 2)), "Верхняя клетка правого столбца — (2,2)")
	for point: Vector2i in full:
		var global_col := (point.x % 3) * 3 + (point.y % 3)
		assert_true(global_col == 0 or global_col == 8,
			"Таймер заполняет только крайние столбцы")
```

- [ ] **Step 2: Run test to verify it fails**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_fractality_flow.gd`
Expected: FAIL — `timer_cells_for_steps` and `TIMER_STEPS` do not exist yet (parser/runtime error or missing-method failure).

- [ ] **Step 3: Write minimal implementation**

In `scripts/ui/fractality_flow.gd`, add a constant next to the other consts (after `const REVEAL_INTERVAL := 0.07` on line 17):

```gdscript
## Дискретный таймер Fractality: 9 шагов = 9 «секунд» заполнения крайних столбцов.
const TIMER_STEPS := 9
```

Then add the helper near the other private helpers (e.g. directly after `_is_edge_timer_column` from Task 1):

```gdscript
## Чистый порядок заполнения визуального таймера: по 2 клетки за шаг
## (левый global_col 0 + правый global_col 8), снизу (global_row 8) вверх (0).
static func timer_cells_for_steps(steps: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var capped := clampi(steps, 0, TIMER_STEPS)
	for s: int in range(1, capped + 1):
		var gr := TIMER_STEPS - s
		# co = 0 — левый столбец, co = 2 — правый.
		for co: int in [0, 2]:
			var board_idx := int(gr / 3) * 3 + co
			var cell_idx := (gr % 3) * 3 + co
			cells.append(Vector2i(board_idx, cell_idx))
	return cells
```

- [ ] **Step 4: Run test to verify it passes**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_fractality_flow.gd`
Expected: PASS (all three tests in the file).

- [ ] **Step 5: Commit**

```bash
git add test/ui/test_fractality_flow.gd scripts/ui/fractality_flow.gd
git commit -m "$(cat <<'EOF'
feat(ui): add bottom-up fill-order helper for Fractality timer

timer_cells_for_steps(s) отдаёт 2*s клеток крайних столбцов снизу-вверх;
основа для визуального таймера вместо текстового отсчёта.

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
EOF
)"
```

---

## Task 3: Cell — timer-filled visual state + non-clickable edge columns

**Files:**
- Modify: `scripts/ui/cell.gd`
- Test: `test/ui/test_playable_board_ui.gd` (append two tests)

- [ ] **Step 1: Write the failing tests**

Append to `test/ui/test_playable_board_ui.gd`:

```gdscript
func test_fractality_timer_filled_cell_is_bright_without_symbol() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(6, 6)  # левый нижний край (global_col 0)
	cell.set_fractality_state(false, false, PLAYER1, null, true)

	assert_eq(cell.get_mark_style_for_test(), "",
		"Таймерная клетка без символа X/O")
	assert_true(cell.is_timer_filled_for_test(),
		"Клетка помечена как заполненная таймером")


func test_fractality_edge_column_cell_is_not_clickable() -> void:
	var cell: Button = Cell.new()
	_track_child(cell)
	cell.setup(6, 6)  # global_col 0 — крайний столбец
	cell.set_fractality_state(false, false, PLAYER1, null, false)
	watch_signals(cell)

	var accepted: bool = cell.try_select()

	assert_false(accepted, "Крайний столбец в fractality-режиме не кликается")
	assert_signal_not_emitted(cell, "cell_selected",
		"Клик по таймерной колонке не эмитит выбор")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_playable_board_ui.gd`
Expected: FAIL — `set_fractality_state` has no 5th param, `is_timer_filled_for_test` is missing, and edge cells currently emit on select.

- [ ] **Step 3: Write minimal implementation**

In `scripts/ui/cell.gd`:

(a) Add the state var after `var _fractality_marked: bool = false` (line 21):

```gdscript
	var _timer_filled: bool = false
```

(b) In `reset_cell` (after `_fractality_marked = false`, line 46) and in `set_cell_owner` (after `_fractality_marked = false`, line 64), add:

```gdscript
	_timer_filled = false
```

(c) Replace `set_fractality_state` (lines 85-97) with:

```gdscript
func set_fractality_state(targeted: bool, marked: bool, player: int, character = null,
		timer_filled := false) -> void:
	_ensure_mark_view()
	_fractality_mode = true
	_fractality_targeted = targeted
	_fractality_marked = marked
	_timer_filled = timer_filled
	disabled = false
	text = ""
	if marked:
		_mark_view.configure(player, character, "X" if player == PLAYER1 else "O")
		_mark_view.visible = true
	else:
		_mark_view.visible = false
	_refresh_visual()
```

(d) In `clear_fractality_state` (lines 100-104), add `_timer_filled = false` after `_fractality_marked = false`.

(e) Replace `try_select` (lines 174-185) with:

```gdscript
func try_select() -> bool:
	if _fractality_mode:
		# Крайние столбцы — визуальный таймер, не кликаются как цели Fractality.
		if _is_edge_timer_column():
			return false
		cell_selected.emit(board_idx, cell_idx)
		return true
	if _ability_targeted:
		cell_selected.emit(board_idx, cell_idx)
		return true
	if disabled or cell_owner != EMPTY:
		return false

	cell_selected.emit(board_idx, cell_idx)
	return true
```

(f) Add a test getter and the edge helper (e.g. after `get_ability_target_kind_for_test`, line 172):

```gdscript
func is_timer_filled_for_test() -> bool:
	return _timer_filled


## Левый (global_col 0) или правый (global_col 8) крайний столбец поля 9×9.
func _is_edge_timer_column() -> bool:
	var global_col := (board_idx % 3) * 3 + (cell_idx % 3)
	return global_col == 0 or global_col == 8
```

(g) In `_normal_bg_color` (lines 247-262), add as the FIRST branch (before the `_ability_feedback_kind == "lightning"` check):

```gdscript
	if _timer_filled:
		return Color("#ff7a3d")
```

(h) In `_normal_border_color` (lines 265-280), add as the FIRST branch:

```gdscript
	if _timer_filled:
		return Color("#ffd9a0")
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_playable_board_ui.gd`
Expected: PASS (new tests pass; all existing Cell tests still pass — the 5th param is optional and defaults to false).

- [ ] **Step 5: Commit**

```bash
git add scripts/ui/cell.gd test/ui/test_playable_board_ui.gd
git commit -m "$(cat <<'EOF'
feat(ui): add bright timer-filled cell state, block edge-column clicks

Клетка в fractality-режиме поддерживает timer_filled (яркая заливка без
символа), а крайние столбцы не эмитят выбор (это визуальный таймер).

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
EOF
)"
```

---

## Task 4: Board + MetaBoard — propagate timer cells in fractality mode

**Files:**
- Modify: `scripts/ui/board.gd` (`set_fractality_mode`, lines 130-147)
- Modify: `scripts/ui/meta_board.gd` (`refresh_fractality_challenge`, lines 56-65)
- Test: `test/ui/test_playable_board_ui.gd` (append one test)

- [ ] **Step 1: Write the failing test**

Append to `test/ui/test_playable_board_ui.gd`:

```gdscript
func test_metaboard_marks_filled_timer_cells_in_fractality_mode() -> void:
	var meta = MetaBoard.new()
	_track_child(meta)
	await wait_process_frames(1)

	meta.refresh_fractality_challenge([Vector2i(1, 1)], [], PLAYER1, null,
		[Vector2i(6, 6), Vector2i(8, 8)])

	var left_cell: Button = meta.get_board(6).get_cell(6)
	var right_cell: Button = meta.get_board(8).get_cell(8)
	assert_true(left_cell.is_timer_filled_for_test(),
		"Левая нижняя таймерная клетка заполнена")
	assert_true(right_cell.is_timer_filled_for_test(),
		"Правая нижняя таймерная клетка заполнена")
```

- [ ] **Step 2: Run test to verify it fails**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_playable_board_ui.gd`
Expected: FAIL — `refresh_fractality_challenge` takes no `filled_timer_cells` arg yet, so the extra argument errors (or timer cells are never marked).

- [ ] **Step 3: Write minimal implementation**

In `scripts/ui/board.gd`, replace `set_fractality_mode` (lines 130-147) with:

```gdscript
func set_fractality_mode(enabled: bool, targets: Array = [], clicked: Array = [],
		player: int = EMPTY, character = null, timer_cells: Array = []) -> void:
	_ensure_layout()
	_fractality_mode = enabled
	_ability_target_kind = ""
	_ability_target_cells.clear()
	_line_overlay_layer.visible = false
	_winner_badge.visible = false
	_winner_overlay.visible = false
	set_fractality_selectable(false)
	for cell_idx: int in cells.size():
		var point := Vector2i(board_idx, cell_idx)
		if enabled:
			cells[cell_idx].set_fractality_state(targets.has(point), clicked.has(point),
				player, character, timer_cells.has(point))
		else:
			cells[cell_idx].clear_fractality_state()
	_refresh_style()
```

In `scripts/ui/meta_board.gd`, replace `refresh_fractality_challenge` (lines 56-65) with:

```gdscript
func refresh_fractality_challenge(target_cells: Array, clicked_cells: Array,
		player: int, character = null, filled_timer_cells: Array = []) -> void:
	_ensure_boards()
	for board_idx: int in 9:
		var board: PanelContainer = boards[board_idx]
		board.mark_winner(EMPTY)
		board.set_active_highlight(false)
		board.set_access_state("normal")
		board.set_fractality_mode(true, target_cells, clicked_cells, player, character,
			filled_timer_cells)
```

- [ ] **Step 4: Run test to verify it passes**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_playable_board_ui.gd`
Expected: PASS (new test passes; existing callers pass 5 args, the 6th defaults to `[]`).

- [ ] **Step 5: Commit**

```bash
git add scripts/ui/board.gd scripts/ui/meta_board.gd test/ui/test_playable_board_ui.gd
git commit -m "$(cat <<'EOF'
feat(ui): propagate filled timer cells through board fractality render

MetaBoard.refresh_fractality_challenge и Board.set_fractality_mode
прокидывают filled_timer_cells в клетки крайних столбцов.

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
EOF
)"
```

---

## Task 5: Discrete step timing model + rewire signal + remove text countdown

This task is intentionally larger: removing `remaining` forces simultaneous updates to `FractalityFlow`, `GameScreen`, `GameScreenPresenter`, the i18n table, and the existing tests so the project parses and all tests pass in one commit.

**Files:**
- Modify: `scripts/ui/fractality_flow.gd` (timing model + signal rename)
- Modify: `scripts/ui/game_screen.gd` (signal wiring, handler, remove `_last_timer_second`)
- Modify: `scripts/ui/game_screen_presenter.gd` (hint without `{time}`, pass `filled_timer_cells()`)
- Modify: `assets/i18n/ui.csv`
- Test: `test/ui/test_fractality_flow.gd` (append timing tests)
- Test: `test/ui/test_playable_board_ui.gd` (adapt 3 existing tests)

- [ ] **Step 1: Write the failing tests**

(a) Append to `test/ui/test_fractality_flow.gd`:

```gdscript
func test_miss_advances_timer_one_step() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.start(PLAYER1, FractalityFlow.CONTROL_HUMAN, 0)
	watch_signals(flow)

	# Кликаем заведомо не-целевую клетку (центр поля никогда не таймерный столбец).
	var miss := _first_non_fractality_target(flow.get_targets_for_test())
	flow.handle_cell_selected(miss.x, miss.y)

	assert_eq(flow.misses, 1, "Промах засчитан")
	assert_eq(flow.filled_steps, 1, "Промах двигает таймер на 1 клетку (пенальти = 1 cell)")
	assert_signal_emitted(flow, "target_missed")
	flow.cancel()


func test_filled_timer_cells_track_filled_steps() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.filled_steps = 2
	var cells: Array = flow.filled_timer_cells()
	flow.cancel()

	assert_eq(cells.size(), 4, "2 шага = 4 клетки (2 на столбец)")
	assert_true(cells.has(Vector2i(6, 6)), "Шаг 1 левый — (6,6)")
	assert_true(cells.has(Vector2i(6, 3)), "Шаг 2 левый — (6,3)")


func test_nine_steps_finish_as_timeout() -> void:
	var flow = FractalityFlow.new()
	_track_child(flow)
	flow.start(PLAYER1, FractalityFlow.CONTROL_HUMAN, 0)
	watch_signals(flow)

	# Девять промахов заполняют таймер до конца и завершают челлендж.
	for _i: int in 9:
		var miss := _first_non_fractality_target(flow.get_targets_for_test())
		flow.handle_cell_selected(miss.x, miss.y)

	assert_false(flow.is_active(), "9 шагов = время вышло, челлендж завершён")
	assert_signal_emitted_with_parameters(flow, "finished", [false, "UI_FRACTALITY_TIMEOUT"])
```

(b) In `test/ui/test_playable_board_ui.gd`, change line 1229 inside
`test_game_screen_fractality_wrong_cell_is_a_miss_not_instant_loss` from:

```gdscript
	assert_lt(screen.fractality_flow.remaining, 10.0,
		"Промах списывает время вместо мгновенного провала")
```

to:

```gdscript
	assert_eq(screen.fractality_flow.filled_steps, 1,
		"Промах двигает визуальный таймер на 1 клетку вместо мгновенного провала")
```

(c) In `test/ui/test_playable_board_ui.gd`, change line 1161 inside
`test_game_screen_result_hint_and_locale_switch` from:

```gdscript
	assert_eq(screen.hud.get_status_text(), "Finish the pattern: 10.0s")
```

to:

```gdscript
	assert_eq(screen.hud.get_status_text(), "Finish the pattern")
```

and change lines 1169-1171 from:

```gdscript
	assert_true(screen.hud.get_status_text().begins_with("Заверши паттерн: "),
		"Locale switch сохраняет Fractality countdown на русском")
	assert_true(screen.hud.get_status_text().ends_with("с"))
```

to:

```gdscript
	assert_eq(screen.hud.get_status_text(), "Заверши паттерн",
		"Locale switch сохраняет статичный Fractality hint на русском")
```

(d) In `test/ui/test_playable_board_ui.gd`, replace the body of
`test_game_screen_fractality_timer_plays_last_second_sound` (lines 1691-1717) with:

```gdscript
func test_game_screen_fractality_timer_plays_last_second_sound() -> void:
	var screen: Control = GameScreen.new()
	screen.win_beat_delay = 0.0
	_track_child(screen)
	await wait_process_frames(1)

	screen._on_game_won(PLAYER1)
	assert_true(screen.is_fractality_active(), "Победа запускает Fractality timer")
	assert_eq(_audio_manager().last_key, "fractality_prompt")

	# Ранние шаги заполнения (filled < TIMER_STEPS - 3 = 6) не тикают.
	screen._on_fractality_fill_advanced(3)
	assert_eq(_audio_manager().last_key, "fractality_prompt",
		"Вне последних 3 шагов timer-тик не звучит")

	# Последние 3 шага (6,7,8) играют timer_last_second.
	_audio_manager().reset_debug_state()
	screen._on_fractality_fill_advanced(6)
	assert_eq(_audio_manager().last_scope, "ui")
	assert_eq(_audio_manager().last_key, "timer_last_second",
		"Последние 3 шага играют timer_last_second")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_fractality_flow.gd`
and: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path . -gtest=res://test/ui/test_playable_board_ui.gd`
Expected: FAIL — `filled_steps`, `filled_timer_cells`, `_on_fractality_fill_advanced`, and static hint don't exist yet; `remaining`-based assertions and `_on_fractality_timer_changed` calls break.

- [ ] **Step 3a: Rewrite FractalityFlow timing model**

In `scripts/ui/fractality_flow.gd`:

> **Note on line numbers:** Tasks 1-2 already edited this file, so line numbers below are from the *original* file and may be slightly off. Match by content — use the Edit tool with the quoted old text.

Replace the signal declaration (`signal timer_changed(remaining: float)`) with:

```gdscript
signal fill_advanced(filled: int)
```

Delete these three now-unused const declarations entirely (lines vary):

```gdscript
const TIME_LIMIT := 10.0
const MISS_PENALTY := 2.0
const REVEAL_INTERVAL := 0.07
```

Also delete their associated `##` comment lines (the `Штраф времени...` comment above `MISS_PENALTY` and the `Шаг постепенного появления...` comment above `REVEAL_INTERVAL`). **Keep `const TARGET_COUNT := 8`** (still used by `_generate_targets`) and **keep `const TIMER_STEPS := 9`** (added in Task 2). Add the tick cadence + warning window consts next to `TIMER_STEPS`:

```gdscript
## Интервал заполнения одной клетки таймера.
const TICK_SECONDS := 1.0
## Последние N шагов сопровождаются звуковым тиком.
const LAST_STEPS_WARN := 3
```

Replace the entire state-var block — the original declares `winner`, `control_mode`, `targets`, `clicked`, `remaining`, `misses`, `_active`, `_started_msec`, `_timer`, `_run_id`, `_forced_ai_result`, `_penalty_seconds`, `_revealed_count` (plus `ai_click_delay` above them). The new block drops `remaining`, `_started_msec`, `_penalty_seconds`, `_revealed_count` and adds `filled_steps`:

```gdscript
var ai_click_delay: float = 0.3

var winner: int = BoardLogic.EMPTY
var control_mode: String = CONTROL_HUMAN
var targets: Array[Vector2i] = []
var clicked: Array[Vector2i] = []
var filled_steps: int = 0
var misses: int = 0

var _active: bool = false
var _timer: Timer
var _run_id: int = 0
var _forced_ai_result: int = -1
```

Replace `start` (lines 37-51) with:

```gdscript
func start(new_winner: int, new_control_mode: String, difficulty: int) -> void:
	cancel()
	winner = new_winner
	control_mode = new_control_mode
	targets = _generate_targets()
	clicked.clear()
	filled_steps = 0
	_active = true
	_run_id += 1
	var run_id := _run_id
	started.emit()
	fill_advanced.emit(filled_steps)
	_start_timer()
	if control_mode == CONTROL_AI_AUTO:
		call_deferred("_run_ai_auto", run_id, difficulty)
```

Replace `cancel` (lines 54-65) with:

```gdscript
func cancel() -> void:
	_run_id += 1
	_stop_timer()
	_active = false
	winner = BoardLogic.EMPTY
	control_mode = CONTROL_HUMAN
	targets.clear()
	clicked.clear()
	filled_steps = 0
	misses = 0
```

Replace `revealed_targets` (lines 72-74) with (no more stagger — all targets visible):

```gdscript
## Все цели показываются сразу при старте (таймер теперь визуальный, без stagger).
func revealed_targets() -> Array[Vector2i]:
	return targets.duplicate()
```

Replace `handle_cell_selected` (lines 77-86) — only the AI-auto branch changes from `timer_changed`:

```gdscript
func handle_cell_selected(board_idx: int, cell_idx: int) -> bool:
	if not _active:
		return false
	if control_mode == CONTROL_AI_AUTO:
		fill_advanced.emit(filled_steps)
		return false
	if board_idx < 0 or board_idx > 8 or cell_idx < 0 or cell_idx > 8:
		return false

	return _accept_target(Vector2i(board_idx, cell_idx))
```

Replace `finish_timeout_for_test` (lines 89-91) — unchanged logic, kept for clarity:

```gdscript
func finish_timeout_for_test() -> void:
	if _active:
		_finish(false, "UI_FRACTALITY_TIMEOUT")
```

Replace `_accept_target` (lines 110-121) with (no `timer_changed` emit on accept; the marked-cell render is handled by `target_marked`):

```gdscript
func _accept_target(point: Vector2i) -> bool:
	if not targets.has(point) or clicked.has(point):
		_register_miss(point)
		return false

	clicked.append(point)
	target_marked.emit(point)
	if clicked.size() >= targets.size():
		_finish(true, "UI_FRACTALITY_SUCCESS")
	return true
```

Replace `_register_miss` and `_recompute_remaining` (lines 124-140) with:

```gdscript
## Неверный клик не завершает Fractality мгновенно: «съедает» одну клетку таймера.
func _register_miss(point: Vector2i) -> void:
	if not _active:
		return
	misses += 1
	target_missed.emit(point)
	_advance_fill(true)


## Двигает визуальный таймер на одну клетку. Промах перезапускает интервал,
## чтобы следующий естественный тик был через полную «секунду».
func _advance_fill(restart_interval: bool = false) -> void:
	if not _active:
		return
	filled_steps += 1
	if filled_steps >= TIMER_STEPS:
		filled_steps = TIMER_STEPS
		_finish(false, "UI_FRACTALITY_TIMEOUT")
		return
	if restart_interval and _timer != null and is_instance_valid(_timer):
		_timer.start()
	fill_advanced.emit(filled_steps)
```

Add a test getter near the other `_for_test` getters (e.g. after `get_clicked_for_test`, lines 106-108):

```gdscript
func get_filled_steps_for_test() -> int:
	return filled_steps


## Клетки таймера, заполненные к текущему filled_steps.
func filled_timer_cells() -> Array[Vector2i]:
	return timer_cells_for_steps(filled_steps)
```

Replace `_start_timer` and `_stop_timer` (lines 152-171) with:

```gdscript
func _start_timer() -> void:
	if not is_inside_tree():
		return
	_stop_timer()
	_timer = Timer.new()
	_timer.wait_time = TICK_SECONDS
	_timer.one_shot = false
	_timer.timeout.connect(_on_timer_tick)
	add_child(_timer)
	_timer.start()


func _stop_timer() -> void:
	if _timer != null:
		if is_instance_valid(_timer):
			_timer.stop()
			_timer.queue_free()
		_timer = null
```

Replace `_on_timer_tick` (lines 173-182) with:

```gdscript
func _on_timer_tick() -> void:
	if not _active:
		_stop_timer()
		return
	_advance_fill(false)
```

(`_finish`, `_run_ai_auto`, `_is_run_active`, `_should_ai_succeed` are unchanged. Note `_run_ai_auto` calls `_accept_target`, which still works.)

- [ ] **Step 3b: Rewire GameScreen**

In `scripts/ui/game_screen.gd`:

Remove the `_last_timer_second` declaration (line 59):

```gdscript
var _last_timer_second: int = -1
```

Change the connect line (line 270) from:

```gdscript
	fractality_flow.timer_changed.connect(_on_fractality_timer_changed)
```

to:

```gdscript
	fractality_flow.fill_advanced.connect(_on_fractality_fill_advanced)
```

In `_on_fractality_started` (lines 355-361), remove the line `_last_timer_second = -1` (line 357).

Replace `_on_fractality_timer_changed` (lines 388-397) with:

```gdscript
func _on_fractality_fill_advanced(filled: int) -> void:
	if not is_fractality_active():
		return
	# Звуковой тик на последних шагах заполнения таймера.
	if filled >= FractalityFlowScript.TIMER_STEPS - FractalityFlowScript.LAST_STEPS_WARN \
			and filled < FractalityFlowScript.TIMER_STEPS:
		_audio.play_ui(self, "timer_last_second")
	meta_board.refresh_fractality_challenge(
		fractality_flow.revealed_targets(), fractality_flow.clicked,
		_fractality_winner, game_state.get_character_for_player(_fractality_winner),
		fractality_flow.filled_timer_cells())
	GameScreenPresenterScript.show_fractality_hint(self)
```

- [ ] **Step 3c: Rewire GameScreenPresenter**

In `scripts/ui/game_screen_presenter.gd`:

In `refresh` (lines 8-11), add the timer cells to the fractality refresh call:

```gdscript
	if screen.is_fractality_active():
		screen.meta_board.refresh_fractality_challenge(screen.fractality_flow.revealed_targets(),
			screen.fractality_flow.clicked, screen._fractality_winner,
			screen.game_state.get_character_for_player(screen._fractality_winner),
			screen.fractality_flow.filled_timer_cells())
```

Replace `show_fractality_hint` (lines 79-90) with:

```gdscript
static func show_fractality_hint(screen) -> void:
	var flow = screen.fractality_flow
	if flow.is_ai_auto():
		screen.hud.show_hint("UI_FRACTALITY_AI_RUNNING")
	else:
		screen.hud.show_hint("UI_FRACTALITY_FINISH")
```

- [ ] **Step 3d: Update i18n table**

In `assets/i18n/ui.csv`:

Add a new row (after the existing `UI_FRACTALITY_AI_TIMER` line, or anywhere in the `UI_FRACTALITY_*` block):

```
UI_FRACTALITY_AI_RUNNING,AI performs Fractality,AI делает Фракталити
```

Delete these now-unused rows (verified unreferenced after the presenter change):

```
UI_FRACTALITY_FINISH_TIMER,Finish the pattern: {time}s,Заверши паттерн: {time}с
UI_FRACTALITY_AI_TIMER,AI performs Fractality: {time}s,AI делает Фракталити: {time}с
UI_FRACTALITY_FINISH_TIMER_URGENT,Hurry! {time}s,Скорее! {time}с
UI_FRACTALITY_MISS,Wrong cell! -2s,Не та клетка! -2с
```

(Keep `UI_FRACTALITY_FINISH,Finish the pattern,Заверши паттерн` — it is now the human hint.)

Then regenerate the imported translations (used by the Web export; the `.translation` files are not committed):

Run: `./Godot.app/Contents/MacOS/Godot --headless --import --path .`

- [ ] **Step 4: Run the full suite to verify it passes**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .`
Expected: PASS — full suite green (new timing tests pass; adapted fractality tests pass; no references to `remaining`/`timer_changed`/`_last_timer_second` remain).

- [ ] **Step 5: Commit**

```bash
git add scripts/ui/fractality_flow.gd scripts/ui/game_screen.gd scripts/ui/game_screen_presenter.gd assets/i18n/ui.csv test/ui/test_fractality_flow.gd test/ui/test_playable_board_ui.gd
git commit -m "$(cat <<'EOF'
feat(ui): replace Fractality countdown with discrete visual fill timer

FractalityFlow переходит на дискретную модель filled_steps (0..9): тик 1с
двигает заполнение крайних столбцов, промах = +1 клетка. Текстовый отсчёт
убран, hint статичный; GameScreen/Presenter рендерят таймерные клетки.

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
EOF
)"
```

---

## Task 6: Final verification + branch hygiene

**Files:** none (verification only).

- [ ] **Step 1: Full test suite**

Run: `./Godot.app/Contents/MacOS/Godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json --path .`
Expected: PASS, with test count increased by the new `test_fractality_flow.gd` tests + the 3 new tests in `test_playable_board_ui.gd`.

- [ ] **Step 2: Grep for dead references**

Run: `grep -rn "timer_changed\|_on_fractality_timer_changed\|_last_timer_second\|\.remaining\|TIME_LIMIT\|MISS_PENALTY\|REVEAL_INTERVAL\|UI_FRACTALITY_FINISH_TIMER\|UI_FRACTALITY_AI_TIMER\|UI_FRACTALITY_MISS" scripts/ test/`
Expected: no matches (all old timer API removed).

- [ ] **Step 3: Confirm clean tree**

Run: `git status --short`
Expected: clean (the `assets/i18n/ui.en.translation` / `ui.ru.translation` regenerated files are gitignored and should not appear; if they do, do NOT commit them).

---

## Spec coverage check

- 9-second timer → `TIMER_STEPS = 9` + 1.0s `TICK_SECONDS` (Tasks 2, 5). ✓
- Bottom-up fill of left + right global columns → `timer_cells_for_steps` (Task 2). ✓
- Filled cell = bright color, no symbol → `_timer_filled` render `#ff7a3d`/`#ffd9a0`, `_mark_view` hidden (Task 3). ✓
- Edge columns not clickable as targets → `try_select` edge guard (Task 3). ✓
- Targets exclude edge columns → `_generate_targets` filter (Task 1). ✓
- Miss penalty = 1 cell → `_register_miss` → `_advance_fill(true)` (Task 5). ✓
- HUD text countdown removed → static `UI_FRACTALITY_FINISH` / `UI_FRACTALITY_AI_RUNNING` hints, i18n `{time}` rows dropped (Task 5). ✓
- Last-3-steps tick sound preserved → `filled >= TIMER_STEPS - 3` (Task 5). ✓
- `BoardLogic` untouched, no rule changes → confirmed (no edits there). ✓
